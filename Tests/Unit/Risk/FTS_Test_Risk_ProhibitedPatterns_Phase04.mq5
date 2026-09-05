#property strict
#property script_show_confirm false

// Program 13, Phase 04 — prohibited-pattern audit (martingale / grid / escalation-after-loss).
// Acceptance criterion: "A constructed attempt at each prohibited pattern is rejected by the code
// itself" -- i.e. structurally impossible, not merely discouraged by a default configuration value.
//
// Martingale / escalation-after-loss: CFTSRiskBudgetCalculator::Calculate() and
// CFTSRiskPositionSizer::Calculate() are re-verified here to take NO parameter derived from trade
// history (m_decisions[], m_statistics, consecutive-loss counters) -- confirmed absent by direct
// code trace during this phase's own re-read. This test demonstrates the *consequence* of that
// absence: approved risk strictly decreases (never escalates) as simulated equity decreases across
// EQUITY_PERCENT/FIXED_MONETARY_RISK methods, and stays exactly constant regardless of equity for
// FIXED_LOT. Since no config field anywhere feeds loss history into sizing, this protection is
// unconditional -- true for every possible configuration, not just the shipped default.
//
// Grid (same-symbol order stacking): CFTSRiskExposureValidator's maximum_symbol_positions is, by
// contrast, an ordinary config field -- prevention is real under the shipped default (1) but
// reconfigurable, so this test also proves the pattern becomes structurally POSSIBLE again once that
// single field is relaxed, honestly documenting prevention here as config-dependent, not
// architecturally hard-coded.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSRiskAccountState fixture.            |
//+------------------------------------------------------------------+
void BuildAccountState(
   const double equity,
   SFTSRiskAccountState &state)
  {
   state.Reset();
   state.login                  = 12345;
   state.currency                = "USD";
   state.balance                 = equity;
   state.equity                  = equity;
   state.margin                  = equity*0.01;
   state.free_margin             = equity*0.98;
   state.margin_level            = 9800.0;
   state.daily_start_balance     = equity;
   state.daily_start_equity      = equity;
   state.peak_balance            = equity;
   state.peak_equity             = equity;
   state.daily_loss_money        = 0.0;
   state.daily_loss_percent      = 0.0;
   state.drawdown_money          = 0.0;
   state.drawdown_percent        = 0.0;
   state.margin_usage_percent    = 1.0;
   state.snapshot_time           = TimeCurrent();
   state.trading_day_start       = TimeCurrent()-3600;
   state.account_trade_allowed   = true;
   state.expert_trade_allowed    = true;
   state.terminal_trade_allowed  = true;
   state.connected               = true;
   state.valid                   = true;
  }

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSRiskExposureState fixture.           |
//+------------------------------------------------------------------+
void BuildExposureState(
   const int    symbol_open_positions,
   const double equity,
   SFTSRiskExposureState &exposure)
  {
   exposure.Reset();
   exposure.total_open_positions      = symbol_open_positions;
   exposure.symbol_open_positions     = symbol_open_positions;
   exposure.correlated_open_positions = 0;
   exposure.total_open_volume         = symbol_open_positions*0.10;
   exposure.symbol_open_volume        = symbol_open_positions*0.10;
   exposure.portfolio_risk_money      = 0.0;
   exposure.portfolio_risk_percent    = 0.0;
   exposure.symbol_risk_money         = 0.0;
   exposure.symbol_risk_percent       = 0.0;
   exposure.gross_long_exposure       = 0.0;
   exposure.gross_short_exposure      = 0.0;
   exposure.net_exposure              = 0.0;
   exposure.snapshot_time             = TimeCurrent();
   exposure.calculated                = true;
   exposure.valid                     = true;
  }

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSRiskPositionSize fixture.            |
//+------------------------------------------------------------------+
void BuildPositionSize(
   const double monetary_risk,
   const double normalized_volume,
   SFTSRiskPositionSize &position_size)
  {
   position_size.Reset();
   position_size.method                 = FTS_POSITION_SIZE_EQUITY_PERCENT;
   position_size.requested_volume       = normalized_volume;
   position_size.calculated_volume      = normalized_volume;
   position_size.normalized_volume      = normalized_volume;
   position_size.monetary_risk          = monetary_risk;
   position_size.risk_per_lot           = monetary_risk/MathMax(normalized_volume,0.0001);
   position_size.stop_distance_price    = 0.0050;
   position_size.stop_distance_points   = 50.0;
   position_size.broker_minimum_volume  = 0.01;
   position_size.broker_maximum_volume  = 100.0;
   position_size.broker_volume_step     = 0.01;
   position_size.volume_valid           = true;
   position_size.explanation            = "test fixture";
   position_size.valid                  = true;
  }

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSEntryCandidate for the FIXED_LOT test.|
//+------------------------------------------------------------------+
void BuildCandidate(
   const string symbol,
   const double entry_price,
   const double stop_price,
   SFTSEntryCandidate &candidate)
  {
   candidate.Reset();

   const datetime now = TimeCurrent();
   const double   risk_distance = MathAbs(entry_price-stop_price);
   const double   reward_distance = risk_distance*2.0;

   candidate.confirmation.Reset();
   candidate.confirmation.confirmation_id                 = 1;
   candidate.confirmation.confirmation_direction          = FTS_CONFIRMATION_BUY;
   candidate.confirmation.confidence                      = FTS_CONFIRMATION_CONFIDENCE_HIGH;
   candidate.confirmation.confirmation_time               = now-500;
   candidate.confirmation.evidence_time                   = now-500;
   candidate.confirmation.confirmation_score              = 80.0;
   candidate.confirmation.confirmation_threshold          = 60.0;
   candidate.confirmation.directional_advantage           = 1.0;
   candidate.confirmation.order_block_id                  = 1;
   candidate.confirmation.order_block_event_id            = 1;
   candidate.confirmation.order_block_analysis_cycle_id   = 1;
   candidate.confirmation.order_block_snapshot_generation = 1;
   candidate.confirmation.order_block_event_fingerprint   = "obfp";
   candidate.confirmation.context_analysis_cycle_id       = 1;
   candidate.confirmation.context_snapshot_generation     = 1;
   candidate.confirmation.context_closed_bar_time         = now-600;
   candidate.confirmation.context_fingerprint             = "ctxfp";
   candidate.confirmation.context_committed               = true;
   candidate.confirmation.context_current                 = true;
   candidate.confirmation.fvg_snapshot_id                 = 1;
   candidate.confirmation.fvg_snapshot_generation         = 1;
   candidate.confirmation.fvg_snapshot_fingerprint        = "fvgfp";
   candidate.confirmation.fvg_generated_time              = now-550;
   candidate.confirmation.fvg_snapshot_committed          = true;
   candidate.confirmation.fvg_snapshot_current            = true;
   candidate.confirmation.fvg_snapshot_valid              = true;
   candidate.confirmation.active_fvg_count                = 0;
   candidate.confirmation.dealing_range_available         = false;
   candidate.confirmation.order_block_committed           = true;
   candidate.confirmation.order_block_terminal            = false;
   candidate.confirmation.order_block_consumed            = false;
   candidate.confirmation.actionable                      = true;
   candidate.confirmation.structural_veto                 = false;
   candidate.confirmation.confirmation_valid              = true;
   candidate.confirmation.summary                         = "test confirmation";
   candidate.confirmation.valid                           = true;

   candidate.entry_price.Reset();
   candidate.entry_price.method               = FTS_ENTRY_PRICE_MARKET;
   candidate.entry_price.requested_price      = entry_price;
   candidate.entry_price.calculated_price     = entry_price;
   candidate.entry_price.current_market_price = entry_price;
   candidate.entry_price.market_entry         = true;
   candidate.entry_price.pending_entry        = false;
   candidate.entry_price.normalized           = true;
   candidate.entry_price.explanation          = "market entry";
   candidate.entry_price.valid                = true;

   candidate.stop_loss.Reset();
   candidate.stop_loss.method                 = FTS_ENTRY_STOP_LOSS_FIXED_POINTS;
   candidate.stop_loss.structural_level       = stop_price;
   candidate.stop_loss.calculated_price       = stop_price;
   candidate.stop_loss.risk_distance          = risk_distance;
   candidate.stop_loss.risk_points            = risk_distance/_Point;
   candidate.stop_loss.below_entry            = true;
   candidate.stop_loss.above_entry            = false;
   candidate.stop_loss.structurally_anchored  = true;
   candidate.stop_loss.normalized             = true;
   candidate.stop_loss.explanation            = "fixed stop";
   candidate.stop_loss.valid                  = true;

   candidate.take_profit.Reset();
   candidate.take_profit.targets[0].target_index         = 1;
   candidate.take_profit.targets[0].method               = FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;
   candidate.take_profit.targets[0].target_price         = entry_price+reward_distance;
   candidate.take_profit.targets[0].reward_distance      = reward_distance;
   candidate.take_profit.targets[0].reward_points        = reward_distance/_Point;
   candidate.take_profit.targets[0].risk_reward_ratio    = 2.0;
   candidate.take_profit.targets[0].close_percentage     = 100.0;
   candidate.take_profit.targets[0].enabled              = true;
   candidate.take_profit.targets[0].structurally_anchored = true;
   candidate.take_profit.targets[0].normalized           = true;
   candidate.take_profit.targets[0].explanation          = "tp1";
   candidate.take_profit.targets[0].valid                = true;
   candidate.take_profit.enabled_target_count            = 1;
   candidate.take_profit.valid_target_count              = 1;
   candidate.take_profit.minimum_risk_reward             = 1.0;
   candidate.take_profit.maximum_risk_reward             = 2.0;
   candidate.take_profit.total_close_percentage          = 100.0;
   candidate.take_profit.valid                           = true;

   candidate.risk.Reset();
   candidate.risk.entry_price             = entry_price;
   candidate.risk.stop_loss_price         = stop_price;
   candidate.risk.risk_distance           = risk_distance;
   candidate.risk.risk_points             = risk_distance/_Point;
   candidate.risk.minimum_reward_distance = risk_distance*1.0;
   candidate.risk.maximum_reward_distance = risk_distance*2.0;
   candidate.risk.minimum_risk_reward     = 1.0;
   candidate.risk.maximum_risk_reward     = 2.0;
   candidate.risk.risk_positive           = true;
   candidate.risk.minimum_rr_passed       = true;
   candidate.risk.valid                   = true;

   candidate.quality_result.Reset();
   candidate.quality_result.quality               = FTS_ENTRY_QUALITY_HIGH;
   candidate.quality_result.confirmation_component = 20.0;
   candidate.quality_result.location_component     = 20.0;
   candidate.quality_result.stop_component         = 20.0;
   candidate.quality_result.risk_reward_component  = 20.0;
   candidate.quality_result.freshness_component    = 20.0;
   candidate.quality_result.raw_score              = 100.0;
   candidate.quality_result.final_score            = 100.0;
   candidate.quality_result.threshold_passed       = true;
   candidate.quality_result.explanation            = "test quality";
   candidate.quality_result.valid                  = true;

   candidate.candidate_id        = 1;
   candidate.symbol              = symbol;
   candidate.timeframe           = PERIOD_H1;
   candidate.direction           = FTS_ENTRY_BUY;
   candidate.order_style         = FTS_ENTRY_ORDER_STYLE_MARKET;
   candidate.state               = FTS_ENTRY_CANDIDATE_ACTIVE;
   candidate.quality             = FTS_ENTRY_QUALITY_HIGH;
   candidate.creation_time       = now-1000;
   candidate.evidence_time       = now-900;
   candidate.activation_time     = now-900;
   candidate.expiration_time     = now+100000;
   candidate.last_update_time    = now-100;
   candidate.creation_bar_shift  = 1;
   candidate.age_bars            = 1;
   candidate.expiration_bars     = 100;
   candidate.expiration_reason   = FTS_ENTRY_EXPIRATION_NONE;
   candidate.buy_candidate       = true;
   candidate.sell_candidate      = false;
   candidate.active              = true;
   candidate.actionable          = true;
   candidate.summary             = "test candidate";
   candidate.valid                = true;
  }

void OnStart()
  {
   // Startup scripts can fire before the terminal finishes connecting to the trade server --
   // OrderCalcProfit()/OrderCalcMargin() calls made too early can fail even though the symbol/tick
   // data itself is already available from local cache. Bounded wait, matching the fix already
   // confirmed necessary in Tests/Unit/Risk/FTS_Test_Risk_ExposureLossLimit_Phase03.mq5.
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Risk_ProhibitedPatterns_Phase04");
   string err="";

   //=====================================================================
   // Group 1a: EQUITY_PERCENT budget strictly DECREASES (never escalates)
   // as simulated equity decreases across successive "losses".
   //=====================================================================
   {
      SFTSRiskEngineConfig config;
      config.SetDefaults(); // risk_per_trade_percent=1.00%, EQUITY_PERCENT, max_symbol_risk=2.00%, max_portfolio_risk=5.00%

      CFTSRiskBudgetCalculator calc;
      calc.Initialize(config,err);

      SFTSRiskAccountState state_a; BuildAccountState(10000.0,state_a);
      SFTSRiskBudget budget_a; calc.Calculate(state_a,budget_a,err);
      assert.IsTrue("equity_percent_budget_a_valid",budget_a.valid,err);
      assert.AreEqualDouble("equity_percent_budget_a_equals_one_percent_of_10000",100.0,budget_a.approved_risk_money,1e-6);

      SFTSRiskAccountState state_b; BuildAccountState(9000.0,state_b); // simulated 10% loss
      SFTSRiskBudget budget_b; calc.Calculate(state_b,budget_b,err);
      assert.IsTrue("equity_percent_budget_b_valid",budget_b.valid,err);
      assert.AreEqualDouble("equity_percent_budget_b_equals_one_percent_of_9000",90.0,budget_b.approved_risk_money,1e-6);

      SFTSRiskAccountState state_c; BuildAccountState(1000.0,state_c); // simulated severe 90% loss
      SFTSRiskBudget budget_c; calc.Calculate(state_c,budget_c,err);
      assert.IsTrue("equity_percent_budget_c_valid",budget_c.valid,err);
      assert.AreEqualDouble("equity_percent_budget_c_equals_one_percent_of_1000",10.0,budget_c.approved_risk_money,1e-6);

      assert.IsTrue("equity_percent_budget_strictly_decreases_after_simulated_losses",
                    budget_a.approved_risk_money>budget_b.approved_risk_money &&
                    budget_b.approved_risk_money>budget_c.approved_risk_money,
                    StringFormat("a=%.2f b=%.2f c=%.2f",budget_a.approved_risk_money,budget_b.approved_risk_money,budget_c.approved_risk_money));
   }

   //=====================================================================
   // Group 1b: FIXED_MONETARY_RISK -- the percentage safety cap (Phase 03)
   // further REDUCES risk under severe equity depletion; the fixed-dollar
   // target itself never scales up with (or in response to) losses.
   //=====================================================================
   {
      SFTSRiskEngineConfig config;
      config.SetDefaults();
      config.position_size_method = FTS_POSITION_SIZE_FIXED_MONETARY_RISK;
      config.fixed_monetary_risk   = 50.0;

      CFTSRiskBudgetCalculator calc;
      calc.Initialize(config,err);

      SFTSRiskAccountState state_a; BuildAccountState(10000.0,state_a); // 50/10000=0.5%, uncapped
      SFTSRiskBudget budget_a; calc.Calculate(state_a,budget_a,err);
      assert.IsTrue("fixed_monetary_budget_uncapped_valid",budget_a.valid,err);
      assert.AreEqualDouble("fixed_monetary_budget_uncapped_equals_fixed_target",50.0,budget_a.approved_risk_money,1e-6);
      assert.IsFalse("fixed_monetary_budget_uncapped_not_capped",budget_a.capped);

      SFTSRiskAccountState state_b; BuildAccountState(500.0,state_b); // 50/500=10%, exceeds 2%/5% caps
      SFTSRiskBudget budget_b; calc.Calculate(state_b,budget_b,err);
      assert.IsTrue("fixed_monetary_budget_severe_loss_valid",budget_b.valid,err);
      assert.IsTrue("fixed_monetary_budget_severe_loss_is_capped",budget_b.capped);
      assert.IsTrue("fixed_monetary_budget_severe_loss_reduced_not_escalated",
                    budget_b.approved_risk_money<budget_a.approved_risk_money,
                    StringFormat("uncapped=%.2f severe_loss=%.2f",budget_a.approved_risk_money,budget_b.approved_risk_money));
   }

   //=====================================================================
   // Group 1c: FIXED_LOT position size is exactly constant regardless of
   // the equity-derived budget behind it -- no escalation path exists.
   //=====================================================================
   {
      const string symbol = "EURUSD";
      SymbolSelect(symbol,true);
      MqlTick tick; ZeroMemory(tick);
      if(!SymbolInfoTick(symbol,tick) || tick.bid<=0.0)
        {
         assert.Fail("fixed_lot_tick_available",StringFormat("SymbolInfoTick failed for %s",symbol));
        }
      else
        {
         SFTSRiskEngineConfig config;
         config.SetDefaults();
         config.position_size_method = FTS_POSITION_SIZE_FIXED_LOT;
         config.fixed_lot_size       = 0.05;

         CFTSRiskPositionSizer sizer;
         sizer.Initialize(symbol,config,err);

         SFTSEntryCandidate candidate;
         BuildCandidate(symbol,tick.bid,tick.bid-0.0050,candidate);

         CFTSRiskBrokerConstraintsProvider provider;
         provider.Initialize(symbol,err);
         SFTSRiskBrokerConstraints constraints;
         provider.Capture(constraints,err);

         // Generous budget, matching a "healthy account" scenario.
         SFTSRiskBudget budget_generous;
         budget_generous.Reset();
         budget_generous.base=FTS_RISK_BASE_EQUITY; budget_generous.base_amount=10000.0;
         budget_generous.requested_risk_percent=10.0; budget_generous.approved_risk_percent=10.0;
         budget_generous.requested_risk_money=1000.0; budget_generous.approved_risk_money=1000.0;
         budget_generous.explanation="generous"; budget_generous.valid=true;

         SFTSRiskPositionSize size_generous;
         bool ok_generous = sizer.Calculate(candidate,constraints,budget_generous,size_generous,err);
         assert.IsTrue("fixed_lot_generous_budget_calculate_succeeds",ok_generous,err);

         // Threadbare budget, matching a "severely depleted account" scenario -- still enough to
         // cover the fixed-lot's own real actual risk (confirmed via the generous-budget run above,
         // ~$25 for 0.05 lots at this stop distance), isolating the sizing formula itself from the
         // orthogonal "actual risk must not exceed approved budget" safety backstop.
         SFTSRiskBudget budget_threadbare;
         budget_threadbare.Reset();
         budget_threadbare.base=FTS_RISK_BASE_EQUITY; budget_threadbare.base_amount=100.0;
         budget_threadbare.requested_risk_percent=50.0; budget_threadbare.approved_risk_percent=50.0;
         budget_threadbare.requested_risk_money=50.0; budget_threadbare.approved_risk_money=50.0;
         budget_threadbare.explanation="threadbare"; budget_threadbare.valid=true;

         SFTSRiskPositionSize size_threadbare;
         bool ok_threadbare = sizer.Calculate(candidate,constraints,budget_threadbare,size_threadbare,err);
         assert.IsTrue("fixed_lot_threadbare_budget_calculate_succeeds",ok_threadbare,err);

         if(ok_generous && ok_threadbare)
           {
            assert.AreEqualDouble("fixed_lot_requested_volume_equals_config_regardless_of_budget_generous",
                                  0.05,size_generous.requested_volume,1e-6);
            assert.AreEqualDouble("fixed_lot_requested_volume_equals_config_regardless_of_budget_threadbare",
                                  0.05,size_threadbare.requested_volume,1e-6);
            assert.AreEqualDouble("fixed_lot_volume_identical_across_wildly_different_budgets",
                                  size_generous.requested_volume,size_threadbare.requested_volume,1e-9);
           }
        }
   }

   //=====================================================================
   // Group 2: grid (same-symbol order stacking) -- config-dependent, NOT
   // architecturally hard-coded. Default blocks it; relaxing one field
   // (maximum_symbol_positions) makes it structurally possible again.
   //=====================================================================
   const double equity = 10000.0;
   {
      // Default config: 1 existing same-symbol position + new candidate -> rejected.
      SFTSRiskEngineConfig config; config.SetDefaults(); // maximum_symbol_positions=1
      CFTSRiskExposureValidator validator; validator.Initialize(config,err);

      SFTSRiskAccountState state; BuildAccountState(equity,state);
      SFTSRiskExposureState exposure; BuildExposureState(1,equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(50.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsFalse("grid_default_config_second_same_symbol_position_rejected",ok);
      assert.IsTrue("grid_default_config_rejection_reason_correct",
                    rejection.reason==FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS,
                    StringFormat("reason=%d",(int)rejection.reason));
   }
   {
      // Relaxed config (maximum_symbol_positions=3): the SAME 1-existing-position scenario now
      // PASSES -- proving grid-style stacking is a configuration choice, not an architectural wall.
      SFTSRiskEngineConfig config; config.SetDefaults();
      config.maximum_symbol_positions = 3;
      CFTSRiskExposureValidator validator; validator.Initialize(config,err);

      SFTSRiskAccountState state; BuildAccountState(equity,state);
      SFTSRiskExposureState exposure; BuildExposureState(1,equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(50.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsTrue("grid_relaxed_config_second_same_symbol_position_permitted",ok,err);
   }
   {
      // Same relaxed config, but now at ITS OWN limit (3 existing) -- a 4th is still rejected,
      // proving the mechanism remains sound at whatever value is actually configured.
      SFTSRiskEngineConfig config; config.SetDefaults();
      config.maximum_symbol_positions = 3;
      CFTSRiskExposureValidator validator; validator.Initialize(config,err);

      SFTSRiskAccountState state; BuildAccountState(equity,state);
      SFTSRiskExposureState exposure; BuildExposureState(3,equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(50.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsFalse("grid_relaxed_config_still_enforces_its_own_configured_limit",ok);
      assert.IsTrue("grid_relaxed_config_rejection_reason_correct",
                    rejection.reason==FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS,
                    StringFormat("reason=%d",(int)rejection.reason));
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
