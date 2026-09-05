#property strict
#property script_show_confirm false

// Program 13, Phase 03 — exposure/loss-limit/margin veto audit.
// Acceptance criterion: "Each limit is independently tested and confirmed to veto correctly."
// Tests CFTSRiskLossLimitValidator, CFTSRiskExposureValidator, and CFTSRiskMarginValidator each in
// isolation (hand-fed state fixtures, matching the "engine-isolated fixture" pattern established in
// Phase 02), one pass scenario and one fail scenario per limit. Margin scenarios use a real live
// candidate/symbol and real OrderCalcMargin calls (never mocked), matching Phase 02's methodology.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSRiskAccountState fixture.            |
//+------------------------------------------------------------------+
void BuildAccountState(
   const double   equity,
   const double   margin,
   const double   free_margin,
   const double   daily_loss_percent,
   const double   drawdown_percent,
   SFTSRiskAccountState &state)
  {
   state.Reset();
   state.login                  = 12345;
   state.currency                = "USD";
   state.balance                 = equity;
   state.equity                  = equity;
   state.profit                  = 0.0;
   state.credit                  = 0.0;
   state.margin                  = margin;
   state.free_margin             = free_margin;
   state.margin_level            = margin>0.0 ? equity/margin*100.0 : 0.0;
   state.daily_start_balance     = equity;
   state.daily_start_equity      = equity;
   state.peak_balance            = equity;
   state.peak_equity             = equity;
   state.daily_loss_money        = equity*daily_loss_percent/100.0;
   state.daily_loss_percent      = daily_loss_percent;
   state.drawdown_money          = equity*drawdown_percent/100.0;
   state.drawdown_percent        = drawdown_percent;
   state.margin_usage_percent    = equity>0.0 ? margin/equity*100.0 : 0.0;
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
   const int    total_open_positions,
   const int    symbol_open_positions,
   const int    correlated_open_positions,
   const double portfolio_risk_money,
   const double symbol_risk_money,
   const double equity,
   SFTSRiskExposureState &exposure)
  {
   exposure.Reset();
   exposure.total_open_positions      = total_open_positions;
   exposure.symbol_open_positions     = symbol_open_positions;
   exposure.correlated_open_positions = correlated_open_positions;
   exposure.total_open_volume         = total_open_positions*0.10;
   exposure.symbol_open_volume        = symbol_open_positions*0.10;
   exposure.portfolio_risk_money      = portfolio_risk_money;
   exposure.portfolio_risk_percent    = equity>0.0 ? portfolio_risk_money/equity*100.0 : 0.0;
   exposure.symbol_risk_money         = symbol_risk_money;
   exposure.symbol_risk_percent       = equity>0.0 ? symbol_risk_money/equity*100.0 : 0.0;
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
   position_size.minimum_applied        = false;
   position_size.maximum_applied        = false;
   position_size.step_normalized        = false;
   position_size.volume_valid           = true;
   position_size.explanation            = "test fixture";
   position_size.valid                  = true;
  }

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSEntryCandidate (margin scenarios).  |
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
   // OrderCalcMargin() (unlike OrderCalcProfit(), which works off locally cached tick data) requires
   // a live server connection and fails with error 4758 (ERR_TRADE_CALC_FAILED) until it completes.
   // Bounded wait, confirmed necessary by direct diagnostic (Tests/Unit/Risk/FTS_Diag_MarginCalc.mq5).
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Risk_ExposureLossLimit_Phase03");
   string err="";

   SFTSRiskEngineConfig config;
   config.SetDefaults();
   // Defaults exercised: maximum_daily_loss_percent=3.00, maximum_drawdown_percent=10.00,
   // maximum_portfolio_risk_percent=5.00, maximum_symbol_risk_percent=2.00,
   // maximum_open_positions=5, maximum_symbol_positions=1, maximum_correlated_positions=2,
   // minimum_free_margin_percent=150.00, maximum_margin_usage_percent=35.00.

   //=====================================================================
   // CFTSRiskLossLimitValidator
   //=====================================================================
   CFTSRiskLossLimitValidator loss_validator;
   loss_validator.Initialize(config,err);

   {
      SFTSRiskAccountState state;
      BuildAccountState(10000.0,500.0,9000.0,1.0,5.0,state);
      SFTSRiskLossLimitResult result;
      SFTSRiskRejection rejection;
      bool ok = loss_validator.Validate(state,result,rejection,err);
      assert.IsTrue("daily_loss_and_drawdown_pass_below_limits",ok,err);
   }
   {
      SFTSRiskAccountState state;
      BuildAccountState(10000.0,500.0,9000.0,3.5,5.0,state);
      SFTSRiskLossLimitResult result;
      SFTSRiskRejection rejection;
      bool ok = loss_validator.Validate(state,result,rejection,err);
      assert.IsFalse("daily_loss_limit_vetoes_at_or_above_maximum",ok);
      assert.IsTrue("daily_loss_limit_reason_correct",rejection.reason==FTS_RISK_REJECTION_DAILY_LOSS_LIMIT,
                    StringFormat("reason=%d",(int)rejection.reason));
      assert.IsTrue("daily_loss_limit_hard_veto",rejection.hard_veto);
   }
   {
      SFTSRiskAccountState state;
      BuildAccountState(10000.0,500.0,9000.0,1.0,12.0,state);
      SFTSRiskLossLimitResult result;
      SFTSRiskRejection rejection;
      bool ok = loss_validator.Validate(state,result,rejection,err);
      assert.IsFalse("drawdown_limit_vetoes_at_or_above_maximum",ok);
      assert.IsTrue("drawdown_limit_reason_correct",rejection.reason==FTS_RISK_REJECTION_DRAWDOWN_LIMIT,
                    StringFormat("reason=%d",(int)rejection.reason));
      assert.IsTrue("drawdown_limit_hard_veto",rejection.hard_veto);
   }

   //=====================================================================
   // CFTSRiskExposureValidator
   //=====================================================================
   CFTSRiskExposureValidator exposure_validator;
   exposure_validator.Initialize(config,err);

   const double base_equity = 10000.0;

   // max_open_positions: pass (4+1=5<=5) vs fail (5+1=6>5)
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(4,0,0,0.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(100.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsTrue("max_open_positions_pass_at_limit",ok,err);
   }
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(5,0,0,0.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(100.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsFalse("max_open_positions_vetoes_when_exceeded",ok);
      assert.IsTrue("max_open_positions_reason_correct",rejection.reason==FTS_RISK_REJECTION_MAX_POSITIONS,
                    StringFormat("reason=%d",(int)rejection.reason));
   }

   // max_symbol_positions: pass (0+1=1<=1) vs fail (1+1=2>1)
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(1,0,0,0.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(100.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsTrue("max_symbol_positions_pass_at_limit",ok,err);
   }
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(1,1,0,0.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(100.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsFalse("max_symbol_positions_vetoes_when_exceeded",ok);
      assert.IsTrue("max_symbol_positions_reason_correct",rejection.reason==FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS,
                    StringFormat("reason=%d",(int)rejection.reason));
   }

   // max_correlated_positions: pass (1+1=2<=2) vs fail (2+1=3>2)
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(2,0,1,0.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(100.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsTrue("max_correlated_positions_pass_at_limit",ok,err);
   }
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(3,0,2,0.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(100.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsFalse("max_correlated_positions_vetoes_when_exceeded",ok);
      assert.IsTrue("max_correlated_positions_reason_correct",rejection.reason==FTS_RISK_REJECTION_MAX_CORRELATED_POSITIONS,
                    StringFormat("reason=%d",(int)rejection.reason));
   }

   // maximum_portfolio_risk_percent (5.00%): the proposed risk contributes to BOTH portfolio_risk
   // and symbol_risk simultaneously (see CFTSRiskExposureValidator::Validate()), and symbol_risk's
   // own limit (2.00%) is stricter than portfolio's (5.00%) -- so to isolate the PORTFOLIO check's
   // own pass path, existing (other-symbol) portfolio exposure is given a head start that symbol
   // exposure does not share, keeping proposed risk itself small enough to clear the symbol limit too.
   // Pass: existing portfolio-only exposure 350 (3.5%) + proposed 100 (1%) = 4.5% <= 5% portfolio max;
   //       symbol exposure 0 + proposed 100 (1%) <= 2% symbol max (both pass).
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(0,0,0,350.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(100.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsTrue("portfolio_risk_pass_below_limit",ok,err);
   }
   // Fail: existing portfolio-only exposure 480 (4.8%) + proposed 100 (1%) = 5.8% > 5% portfolio max;
   //       symbol exposure 0 + proposed 100 (1%) <= 2% symbol max (isolates the portfolio check).
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(0,0,0,480.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(100.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsFalse("portfolio_risk_vetoes_above_limit",ok);
      assert.IsTrue("portfolio_risk_reason_correct",rejection.reason==FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT,
                    StringFormat("reason=%d",(int)rejection.reason));
   }

   // maximum_symbol_risk_percent (2.00%): pass (existing 0 + proposed 150 = 1.5%) vs fail (proposed 250 = 2.5%)
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(0,0,0,0.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(150.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsTrue("symbol_risk_pass_below_limit",ok,err);
   }
   {
      SFTSRiskAccountState state; BuildAccountState(base_equity,500.0,9000.0,0.0,0.0,state);
      SFTSRiskExposureState exposure; BuildExposureState(0,0,0,0.0,0.0,base_equity,exposure);
      SFTSRiskPositionSize position_size; BuildPositionSize(250.0,0.10,position_size);
      SFTSRiskRejection rejection;
      bool ok = exposure_validator.Validate(state,exposure,position_size,rejection,err);
      assert.IsFalse("symbol_risk_vetoes_above_limit",ok);
      assert.IsTrue("symbol_risk_reason_correct",rejection.reason==FTS_RISK_REJECTION_SYMBOL_RISK_LIMIT,
                    StringFormat("reason=%d",(int)rejection.reason));
   }

   //=====================================================================
   // CFTSRiskMarginValidator (real live symbol, real OrderCalcMargin)
   //=====================================================================
   const string margin_symbol = "EURUSD";
   SymbolSelect(margin_symbol,true);

   MqlTick tick; ZeroMemory(tick);
   if(!SymbolInfoTick(margin_symbol,tick) || tick.bid<=0.0)
     {
      assert.Fail("margin_scenarios_tick_available",StringFormat("SymbolInfoTick failed for %s",margin_symbol));
     }
   else
     {
      const double entry_price = tick.bid;
      const double stop_price  = entry_price-0.0050;
      const double volume      = 0.10;

      SFTSEntryCandidate candidate;
      BuildCandidate(margin_symbol,entry_price,stop_price,candidate);

      // OrderCalcMargin() is documented to occasionally fail transiently (error 4758,
      // ERR_TRADE_CALC_FAILED) with no FTS code involved -- retry a few times before treating it
      // as a real failure, matching the platform's own documented recommendation.
      double real_required_margin=0.0;
      bool margin_calc_ok=false;
      int last_calc_error=0;
      for(int attempt=0; attempt<5 && !margin_calc_ok; attempt++)
        {
         if(attempt>0)
            Sleep(200);
         ResetLastError();
         margin_calc_ok = OrderCalcMargin(ORDER_TYPE_BUY,margin_symbol,volume,entry_price,real_required_margin);
         if(!margin_calc_ok)
            last_calc_error = GetLastError();
        }
      assert.IsTrue("margin_scenarios_ordercalcmargin_succeeds",margin_calc_ok,StringFormat("error=%d",last_calc_error));

      if(margin_calc_ok && real_required_margin>0.0)
        {
         SFTSRiskPositionSize position_size;
         BuildPositionSize(100.0,volume,position_size);

         CFTSRiskMarginValidator margin_validator;
         margin_validator.Initialize(margin_symbol,config,err);

         // Pass: ample free margin, tiny existing margin usage.
         {
            SFTSRiskAccountState state;
            BuildAccountState(10000.0,10.0,9900.0,0.0,0.0,state);
            SFTSRiskMarginResult margin_result;
            SFTSRiskRejection rejection;
            bool ok = margin_validator.Validate(candidate,state,position_size,margin_result,rejection,err);
            assert.IsTrue("margin_pass_ample_free_margin",ok,err);
         }

         // Fail: insufficient margin (free_margin below required_margin).
         {
            const double free_margin = real_required_margin*0.5;
            SFTSRiskAccountState state;
            BuildAccountState(10000.0,10.0,free_margin,0.0,0.0,state);
            SFTSRiskMarginResult margin_result;
            SFTSRiskRejection rejection;
            bool ok = margin_validator.Validate(candidate,state,position_size,margin_result,rejection,err);
            assert.IsFalse("margin_insufficient_vetoes",ok);
            assert.IsTrue("margin_insufficient_reason_correct",
                          rejection.reason==FTS_RISK_REJECTION_INSUFFICIENT_MARGIN,
                          StringFormat("reason=%d free_margin=%.2f required=%.2f",
                                       (int)rejection.reason,free_margin,real_required_margin));
            assert.IsTrue("margin_insufficient_hard_veto",rejection.hard_veto);
         }

         // Fail: free margin level below minimum_free_margin_percent (150%), but not insufficient.
         // total_margin_after = equity (10000) -> margin_level_after = 100% (<150%).
         {
            const double equity = 10000.0;
            const double existing_margin = equity-real_required_margin;
            const double free_margin = real_required_margin; // free_margin_after = 0 (still sufficient)
            SFTSRiskAccountState state;
            BuildAccountState(equity,existing_margin,free_margin,0.0,0.0,state);
            SFTSRiskMarginResult margin_result;
            SFTSRiskRejection rejection;
            bool ok = margin_validator.Validate(candidate,state,position_size,margin_result,rejection,err);
            assert.IsFalse("margin_free_margin_low_vetoes",ok);
            assert.IsTrue("margin_free_margin_low_reason_correct",
                          rejection.reason==FTS_RISK_REJECTION_FREE_MARGIN_LOW,
                          StringFormat("reason=%d level_after=%.2f",(int)rejection.reason,margin_result.margin_level_after));
         }

         // Fail: margin usage above maximum_margin_usage_percent (35%), while level stays >=150%.
         // total_margin_after = 5000 -> margin_level_after=200% (pass), margin_usage_after=50% (fail).
         {
            const double equity = 10000.0;
            const double target_total_margin_after = 5000.0;
            const double existing_margin = target_total_margin_after-real_required_margin;
            const double free_margin = equity-existing_margin;
            SFTSRiskAccountState state;
            BuildAccountState(equity,existing_margin,free_margin,0.0,0.0,state);
            SFTSRiskMarginResult margin_result;
            SFTSRiskRejection rejection;
            bool ok = margin_validator.Validate(candidate,state,position_size,margin_result,rejection,err);
            assert.IsFalse("margin_usage_high_vetoes",ok);
            assert.IsTrue("margin_usage_high_reason_correct",
                          rejection.reason==FTS_RISK_REJECTION_MARGIN_USAGE_HIGH,
                          StringFormat("reason=%d level_after=%.2f usage_after=%.2f",
                                       (int)rejection.reason,margin_result.margin_level_after,margin_result.margin_usage_after_percent));
         }
        }
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
