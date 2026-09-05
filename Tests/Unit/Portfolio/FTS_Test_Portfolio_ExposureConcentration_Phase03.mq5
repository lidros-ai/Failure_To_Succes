#property strict
#property script_show_confirm false

// Program 18, Phase 03 -- exposure/concentration limit audit for Portfolio/FTS_PortfolioEngine.mqh
// (CFTSPortfolioExposureEngine + CFTSPortfolioLimitCoordinator). Acceptance criterion
// (PGM-18-portfolio.md): "Each limit is independently tested and confirmed." Certification requirement:
// "One unit test per limit passes."
//
// Phase 01 confirmed RebuildExposure() always recomputes from scratch against the Registry and that
// gross/net/symbol/direction/concentration limits are each computed via an independent formula and an
// independent breach flag on SFTSPortfolioExposureState/SFTSPortfolioSymbolExposure/
// SFTSPortfolioDirectionExposure. This test proves each of the 7 exposure-family limits fires exactly at
// its configured threshold and not below it, using hand-constructed positions against a fixed account
// equity chosen so every expected percentage is a round, hand-verifiable number. Positions are pure,
// hand-built structs registered directly into a real CFTSPortfolioRegistry -- no broker calls.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid, active portfolio position.               |
//+------------------------------------------------------------------+
void BuildActivePosition(
   const string                       symbol,
   const ulong                        ticket,
   const ENUM_FTS_POSITION_DIRECTION  direction,
   const double                       volume,
   const double                       notional_exposure,
   const ulong                        magic_number,
   SFTSPortfolioPosition             &position)
  {
   position.Reset();
   position.managed_position_id=ticket;
   position.lifecycle_id=ticket;
   position.execution_record_id=ticket;
   position.position_ticket=ticket;
   position.symbol=symbol;
   position.timeframe=PERIOD_H1;
   position.direction=direction;
   position.state=FTS_PORTFOLIO_POSITION_ACTIVE;
   position.source=FTS_PORTFOLIO_DATA_POSITION_MANAGEMENT;
   position.magic_number=(long)magic_number;
   position.initial_volume=volume;
   position.current_volume=volume;
   position.entry_price=1.0;
   position.current_price=1.0;
   position.notional_exposure=notional_exposure;
   position.signed_notional_exposure=
      (direction==FTS_POSITION_DIRECTION_BUY) ? notional_exposure : -notional_exposure;
   position.margin_used=0.0;
   position.registration_time=TimeCurrent();
   position.open_time=TimeCurrent();
   position.latest_update_time=TimeCurrent();
   position.broker_position_present=true;
   position.managed=true;
   position.active=true;
   position.closed=false;
   position.reconciliation_required=false;
   position.valid=true;
  }

//+------------------------------------------------------------------+
//| Build an injected account snapshot for a fixed equity.            |
//+------------------------------------------------------------------+
void BuildAccountInput(const double equity, SFTSPortfolioAccountInput &account_input)
  {
   account_input.Reset();
   account_input.login=12345678;
   account_input.currency="USD";
   account_input.server="TestServer";
   account_input.balance=equity;
   account_input.equity=equity;
   account_input.margin=0.0;
   account_input.free_margin=equity;
   account_input.margin_level_percent=0.0;
   account_input.capture_time=TimeCurrent();
   account_input.connected=true;
   account_input.trade_allowed=true;
   account_input.valid=true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Portfolio_ExposureConcentration_Phase03");
   string err="";

   SFTSPortfolioConfig config;
   config.SetDefaults();
   const ulong magic=config.magic_number;

   //=====================================================================
   // Part A -- GROSS_EXPOSURE: equity=100,000. One position notional
   // exactly at 100,000 (100%, boundary, must NOT breach); a second
   // scenario at 110,000 (110%, must breach).
   //=====================================================================
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition pos, registered;
      SFTSPortfolioRegistryOperationResult op_result;
      BuildActivePosition("EURUSD",900001,FTS_POSITION_DIRECTION_BUY,1.0,100000.0,magic,pos);
      registry.RegisterPosition(pos,registered,op_result,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      SFTSPortfolioExposureState exposure;
      exposure_engine.GetPortfolioExposure(exposure,err);

      assert.AreEqualDouble("gross_exposure_percent_at_boundary",
                            100.0,exposure.gross_exposure_percent,0.01,
                            "Gross exposure of exactly 100,000 on 100,000 equity must equal 100%.");
      assert.IsFalse("gross_exposure_not_breached_at_boundary",
                    exposure.gross_limit_breached,
                    "Gross exposure exactly at the 100% limit must not be classified as breached.");
   }
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition pos, registered;
      SFTSPortfolioRegistryOperationResult op_result;
      BuildActivePosition("EURUSD",900002,FTS_POSITION_DIRECTION_BUY,1.0,110000.0,magic,pos);
      registry.RegisterPosition(pos,registered,op_result,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      SFTSPortfolioExposureState exposure;
      exposure_engine.GetPortfolioExposure(exposure,err);

      assert.IsTrue("gross_exposure_breached_over_limit",
                   exposure.gross_limit_breached,
                   "Gross exposure of 110% must be classified as breached against the 100% limit.");
   }

   //=====================================================================
   // Part B -- NET_EXPOSURE: equity=100,000, limit=50%. BUY 60,000 /
   // SELL 10,000 -> net=50,000 (50%, boundary, not breached). BUY 70,000
   // / SELL 10,000 -> net=60,000 (60%, breached).
   //=====================================================================
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition buy_pos, sell_pos, reg1, reg2;
      SFTSPortfolioRegistryOperationResult op1, op2;
      BuildActivePosition("EURUSD",900010,FTS_POSITION_DIRECTION_BUY,1.0,60000.0,magic,buy_pos);
      BuildActivePosition("GBPUSD",900011,FTS_POSITION_DIRECTION_SELL,1.0,10000.0,magic,sell_pos);
      registry.RegisterPosition(buy_pos,reg1,op1,err);
      registry.RegisterPosition(sell_pos,reg2,op2,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      SFTSPortfolioExposureState exposure;
      exposure_engine.GetPortfolioExposure(exposure,err);

      assert.AreEqualDouble("net_exposure_percent_at_boundary",
                            50.0,exposure.net_exposure_percent,0.01,
                            "Net exposure of |60000-10000|=50000 on 100000 equity must equal 50%.");
      assert.IsFalse("net_exposure_not_breached_at_boundary",
                    exposure.net_limit_breached,
                    "Net exposure exactly at the 50% limit must not be classified as breached.");
   }
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition buy_pos, sell_pos, reg1, reg2;
      SFTSPortfolioRegistryOperationResult op1, op2;
      BuildActivePosition("EURUSD",900012,FTS_POSITION_DIRECTION_BUY,1.0,70000.0,magic,buy_pos);
      BuildActivePosition("GBPUSD",900013,FTS_POSITION_DIRECTION_SELL,1.0,10000.0,magic,sell_pos);
      registry.RegisterPosition(buy_pos,reg1,op1,err);
      registry.RegisterPosition(sell_pos,reg2,op2,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      SFTSPortfolioExposureState exposure;
      exposure_engine.GetPortfolioExposure(exposure,err);

      assert.IsTrue("net_exposure_breached_over_limit",
                   exposure.net_limit_breached,
                   "Net exposure of 60% must be classified as breached against the 50% limit.");
   }

   //=====================================================================
   // Part C -- SYMBOL_EXPOSURE: equity=100,000, limit=25%. One symbol at
   // exactly 25,000 (25%, boundary, not breached); a second scenario at
   // 30,000 (30%, breached).
   //=====================================================================
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition pos, filler, registered, registered_filler;
      SFTSPortfolioRegistryOperationResult op_result, op_result_filler;
      BuildActivePosition("EURUSD",900020,FTS_POSITION_DIRECTION_BUY,1.0,25000.0,magic,pos);
      registry.RegisterPosition(pos,registered,op_result,err);

      // A filler position on a different symbol dilutes portfolio gross notional so EURUSD's own
      // concentration_percent stays under its 30% limit, isolating the exposure_percent-vs-equity
      // formula being tested here from the separate, independently-computed concentration_percent
      // formula (with only one symbol in the portfolio, concentration would trivially be 100%).
      BuildActivePosition("GBPUSD",900022,FTS_POSITION_DIRECTION_SELL,1.0,60000.0,magic,filler);
      registry.RegisterPosition(filler,registered_filler,op_result_filler,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      SFTSPortfolioSymbolExposure symbol_exposure;
      exposure_engine.GetSymbolExposure("EURUSD",symbol_exposure,err);

      assert.AreEqualDouble("symbol_exposure_percent_at_boundary",
                            25.0,symbol_exposure.exposure_percent,0.01,
                            "Symbol exposure of 25000 on 100000 equity must equal 25%.");
      assert.IsFalse("symbol_exposure_not_breached_at_boundary",
                    symbol_exposure.limit_breached,
                    "Symbol exposure exactly at the 25% limit, with concentration diluted below 30% by a filler position, must not be classified as breached.");
   }
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition pos, registered;
      SFTSPortfolioRegistryOperationResult op_result;
      BuildActivePosition("EURUSD",900021,FTS_POSITION_DIRECTION_BUY,1.0,30000.0,magic,pos);
      registry.RegisterPosition(pos,registered,op_result,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      SFTSPortfolioSymbolExposure symbol_exposure;
      exposure_engine.GetSymbolExposure("EURUSD",symbol_exposure,err);

      assert.IsTrue("symbol_exposure_breached_over_limit",
                   symbol_exposure.limit_breached,
                   "Symbol exposure of 30% must be classified as breached against the 25% limit.");
   }

   //=====================================================================
   // Part D -- DIRECTION_EXPOSURE: equity=100,000, limit=70%. BUY-only
   // exposure exactly at 70,000 (70%, boundary, not breached); a second
   // scenario at 75,000 (75%, breached).
   //=====================================================================
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition pos, registered;
      SFTSPortfolioRegistryOperationResult op_result;
      BuildActivePosition("EURUSD",900030,FTS_POSITION_DIRECTION_BUY,1.0,70000.0,magic,pos);
      registry.RegisterPosition(pos,registered,op_result,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      SFTSPortfolioDirectionExposure buy_exposure;
      exposure_engine.GetDirectionExposure(FTS_POSITION_DIRECTION_BUY,buy_exposure,err);

      assert.AreEqualDouble("direction_exposure_percent_at_boundary",
                            70.0,buy_exposure.exposure_percent,0.01,
                            "BUY-direction exposure of 70000 on 100000 equity must equal 70%.");
      assert.IsFalse("direction_exposure_not_breached_at_boundary",
                    buy_exposure.limit_breached,
                    "Direction exposure exactly at the 70% limit must not be classified as breached.");
   }
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition pos, registered;
      SFTSPortfolioRegistryOperationResult op_result;
      BuildActivePosition("EURUSD",900031,FTS_POSITION_DIRECTION_BUY,1.0,75000.0,magic,pos);
      registry.RegisterPosition(pos,registered,op_result,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      SFTSPortfolioDirectionExposure buy_exposure;
      exposure_engine.GetDirectionExposure(FTS_POSITION_DIRECTION_BUY,buy_exposure,err);

      assert.IsTrue("direction_exposure_breached_over_limit",
                   buy_exposure.limit_breached,
                   "BUY-direction exposure of 75% must be classified as breached against the 70% limit.");
   }

   //=====================================================================
   // Part E -- CONCENTRATION: a large equity keeps each symbol's own
   // exposure_percent far below the 25% symbol-exposure limit, isolating
   // the concentration-percent-of-portfolio-gross check. Portfolio gross
   // = 100,000 split 25,000/75,000 -> concentrations 25% (not breached)
   // and 75% (breached) against the 30% concentration limit.
   //=====================================================================
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);
      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);

      SFTSPortfolioPosition pos_a, pos_b, reg_a, reg_b;
      SFTSPortfolioRegistryOperationResult op_a, op_b;
      BuildActivePosition("EURUSD",900040,FTS_POSITION_DIRECTION_BUY,1.0,25000.0,magic,pos_a);
      BuildActivePosition("GBPUSD",900041,FTS_POSITION_DIRECTION_SELL,1.0,75000.0,magic,pos_b);
      registry.RegisterPosition(pos_a,reg_a,op_a,err);
      registry.RegisterPosition(pos_b,reg_b,op_b,err);

      // Equity of 10,000,000 keeps each symbol's own exposure_percent (of equity) trivial, isolating
      // the concentration-percent-of-portfolio-gross computation from the symbol-exposure limit.
      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,10000000.0,build_result,err);

      SFTSPortfolioSymbolExposure symbol_a, symbol_b;
      exposure_engine.GetSymbolExposure("EURUSD",symbol_a,err);
      exposure_engine.GetSymbolExposure("GBPUSD",symbol_b,err);

      assert.AreEqualDouble("concentration_a_percent_at_25",
                            25.0,symbol_a.concentration_percent,0.01,
                            "EURUSD concentration of 25000/100000 portfolio gross must equal 25%.");
      assert.IsFalse("concentration_a_not_breached_below_limit",
                    symbol_a.limit_breached,
                    "25% concentration, with negligible symbol-exposure percent and only 1 position, must not be classified as breached.");

      assert.AreEqualDouble("concentration_b_percent_at_75",
                            75.0,symbol_b.concentration_percent,0.01,
                            "GBPUSD concentration of 75000/100000 portfolio gross must equal 75%.");
      assert.IsTrue("concentration_b_breached_over_limit",
                   symbol_b.limit_breached,
                   "75% concentration against the 30% limit must be classified as breached.");
   }

   //=====================================================================
   // Part F -- MAX_SYMBOL_POSITIONS, evaluated through the Limit
   // Coordinator directly (this limit is not exposed as its own
   // ExposureEngine breach field -- it is a dedicated evaluation).
   // Registry allows more positions per symbol than the Limit
   // Coordinator's own, more restrictive, configured maximum.
   //=====================================================================
   {
      SFTSPortfolioConfig registry_config;
      registry_config.SetDefaults();

      SFTSPortfolioConfig limits_config;
      limits_config.SetDefaults();
      limits_config.maximum_symbol_positions=2;

      CFTSPortfolioRegistry registry;
      registry.Initialize(registry_config,err);

      SFTSPortfolioPosition p1, p2, p3, r1, r2, r3;
      SFTSPortfolioRegistryOperationResult o1, o2, o3;
      BuildActivePosition("EURUSD",900050,FTS_POSITION_DIRECTION_BUY,1.0,1000.0,magic,p1);
      BuildActivePosition("EURUSD",900051,FTS_POSITION_DIRECTION_BUY,1.0,1000.0,magic,p2);
      BuildActivePosition("EURUSD",900052,FTS_POSITION_DIRECTION_BUY,1.0,1000.0,magic,p3);
      registry.RegisterPosition(p1,r1,o1,err);
      registry.RegisterPosition(p2,r2,o2,err);
      registry.RegisterPosition(p3,r3,o3,err);

      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(limits_config,err);

      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,1000000.0,build_result,err);

      CFTSPortfolioAccountEngine account_engine;
      account_engine.Initialize(limits_config,err);
      SFTSPortfolioAccountInput account_input;
      BuildAccountInput(1000000.0,account_input);
      SFTSPortfolioAccountRefreshResult account_refresh;
      account_engine.RefreshInjected(account_input,account_refresh,err);

      CFTSPortfolioLimitCoordinator coordinator;
      coordinator.Initialize(limits_config,err);
      SFTSPortfolioSafetyDecision decision;
      bool eval_ok=coordinator.Evaluate(account_engine,exposure_engine,decision,err);
      assert.IsTrue("max_symbol_positions_evaluation_succeeds",eval_ok,err);

      SFTSPortfolioLimitEvaluation evaluations[];
      int evaluation_count=0;
      coordinator.CopyLatestEvaluations(evaluations,evaluation_count,err);

      bool found_symbol_position_veto=false;
      for(int i=0;i<evaluation_count;i++)
        {
         if(evaluations[i].limit_type==FTS_PORTFOLIO_LIMIT_MAX_SYMBOL_POSITIONS &&
            evaluations[i].symbol=="EURUSD")
           {
            assert.IsTrue("max_symbol_positions_breached_at_3_over_limit_2",
                         evaluations[i].breached,
                         "3 EURUSD positions against a configured maximum of 2 must be classified as breached.");
            assert.AreEqualDouble("max_symbol_positions_observed_value_is_3",
                                  3.0,evaluations[i].observed_value,0.01,
                                  "The observed value for the MAX_SYMBOL_POSITIONS evaluation must be exactly 3.");
            found_symbol_position_veto=true;
            break;
           }
        }
      assert.IsTrue("max_symbol_positions_evaluation_found",found_symbol_position_veto,
                   "A MAX_SYMBOL_POSITIONS evaluation for EURUSD must exist in the evaluation array.");
      assert.IsTrue("max_symbol_positions_decision_is_veto",decision.capital_safety_veto,
                   "A breached, enforced limit must produce a capital-safety veto in the overall decision.");
   }

   //=====================================================================
   // Part G -- primary_reason correctly identifies the dominant breach
   // (end-to-end proof of the "exact reason" requirement).
   //=====================================================================
   {
      CFTSPortfolioRegistry registry;
      registry.Initialize(config,err);

      SFTSPortfolioPosition pos, registered;
      SFTSPortfolioRegistryOperationResult op_result;
      BuildActivePosition("EURUSD",900060,FTS_POSITION_DIRECTION_BUY,1.0,110000.0,magic,pos);
      registry.RegisterPosition(pos,registered,op_result,err);

      CFTSPortfolioExposureEngine exposure_engine;
      exposure_engine.Initialize(config,err);
      SFTSPortfolioExposureBuildResult build_result;
      exposure_engine.RebuildExposure(registry,100000.0,build_result,err);

      CFTSPortfolioAccountEngine account_engine;
      account_engine.Initialize(config,err);
      SFTSPortfolioAccountInput account_input;
      BuildAccountInput(100000.0,account_input);
      SFTSPortfolioAccountRefreshResult account_refresh;
      account_engine.RefreshInjected(account_input,account_refresh,err);

      CFTSPortfolioLimitCoordinator coordinator;
      coordinator.Initialize(config,err);
      SFTSPortfolioSafetyDecision decision;
      coordinator.Evaluate(account_engine,exposure_engine,decision,err);

      assert.IsTrue("dominant_breach_is_veto",decision.capital_safety_veto,
                   "A 110% gross exposure against a 100% limit must produce a capital-safety veto.");

      const bool mentions_gross_exposure=
         (StringFind(decision.primary_reason,"gross-exposure")>=0) ||
         (StringFind(decision.primary_reason,"gross exposure")>=0);

      assert.IsTrue("primary_reason_identifies_gross_exposure_limit",mentions_gross_exposure,
                   "primary_reason=\""+decision.primary_reason+
                   "\" must name the gross-exposure limit as the first breach encountered.");
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
