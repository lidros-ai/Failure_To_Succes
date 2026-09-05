#property strict
#property script_show_confirm false

// Program 13, Phase 02 — hand-computed position-sizing verification for CFTSRiskPositionSizer.
// Acceptance criterion: "Sizing matches hand-calculated values for at least two symbols with
// different tick values." Uses two live, real symbols (EURUSD, USDJPY) whose tick economics
// genuinely differ (USDJPY's quote currency requires JPY->account-currency conversion, EURUSD's
// does not), both directions each, so 4 scenarios total. All broker constraint data is captured
// live via CFTSRiskBrokerConstraintsProvider (never mocked), matching this engagement's standing
// evidence policy. The Entry Candidate fixture is plain, self-consistent data with no live
// Entry/OrderBlock/Confirmation engine calls, matching the "engine-isolated fixture" pattern
// already established for Order Block Phase 02 (CFTSOrderBlockCandidateDetector tested directly).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid, self-consistent SFTSEntryCandidate.     |
//+------------------------------------------------------------------+
void BuildCandidate(
   const string                   symbol,
   const ENUM_FTS_ENTRY_DIRECTION direction,
   const double                   entry_price,
   const double                   stop_price,
   const double                   point,
   SFTSEntryCandidate            &candidate)
  {
   candidate.Reset();

   const datetime now     = TimeCurrent();
   const bool     is_buy  = (direction==FTS_ENTRY_BUY);
   const double   risk_distance = MathAbs(entry_price-stop_price);
   const double   reward_distance = risk_distance*2.0;
   const double   target_price = is_buy ? entry_price+reward_distance : entry_price-reward_distance;

   candidate.confirmation.Reset();
   candidate.confirmation.confirmation_id                 = 1;
   candidate.confirmation.confirmation_direction          = is_buy ? FTS_CONFIRMATION_BUY : FTS_CONFIRMATION_SELL;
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
   candidate.confirmation.fvg_snapshot_current             = true;
   candidate.confirmation.fvg_snapshot_valid               = true;
   candidate.confirmation.active_fvg_count                = 0;
   candidate.confirmation.dealing_range_available          = false;
   candidate.confirmation.order_block_committed            = true;
   candidate.confirmation.order_block_terminal             = false;
   candidate.confirmation.order_block_consumed              = false;
   candidate.confirmation.actionable                       = true;
   candidate.confirmation.structural_veto                  = false;
   candidate.confirmation.confirmation_valid                = true;
   candidate.confirmation.summary                          = "test confirmation";
   candidate.confirmation.valid                             = true;

   candidate.entry_price.Reset();
   candidate.entry_price.method                = FTS_ENTRY_PRICE_MARKET;
   candidate.entry_price.requested_price       = entry_price;
   candidate.entry_price.calculated_price      = entry_price;
   candidate.entry_price.current_market_price  = entry_price;
   candidate.entry_price.distance_from_market  = 0.0;
   candidate.entry_price.distance_points       = 0.0;
   candidate.entry_price.offset_points         = 0.0;
   candidate.entry_price.market_entry          = true;
   candidate.entry_price.pending_entry         = false;
   candidate.entry_price.normalized            = true;
   candidate.entry_price.explanation           = "market entry";
   candidate.entry_price.valid                 = true;

   candidate.stop_loss.Reset();
   candidate.stop_loss.method                  = FTS_ENTRY_STOP_LOSS_FIXED_POINTS;
   candidate.stop_loss.structural_level        = stop_price;
   candidate.stop_loss.buffer_price            = 0.0;
   candidate.stop_loss.buffer_points           = 0.0;
   candidate.stop_loss.calculated_price        = stop_price;
   candidate.stop_loss.risk_distance           = risk_distance;
   candidate.stop_loss.risk_points             = risk_distance/point;
   candidate.stop_loss.below_entry             = is_buy;
   candidate.stop_loss.above_entry             = !is_buy;
   candidate.stop_loss.structurally_anchored   = true;
   candidate.stop_loss.normalized              = true;
   candidate.stop_loss.explanation             = "fixed stop";
   candidate.stop_loss.valid                   = true;

   candidate.take_profit.Reset();
   candidate.take_profit.targets[0].target_index           = 1;
   candidate.take_profit.targets[0].method                 = FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;
   candidate.take_profit.targets[0].target_price           = target_price;
   candidate.take_profit.targets[0].reward_distance         = reward_distance;
   candidate.take_profit.targets[0].reward_points           = reward_distance/point;
   candidate.take_profit.targets[0].risk_reward_ratio       = 2.0;
   candidate.take_profit.targets[0].close_percentage        = 100.0;
   candidate.take_profit.targets[0].enabled                 = true;
   candidate.take_profit.targets[0].structurally_anchored   = true;
   candidate.take_profit.targets[0].normalized              = true;
   candidate.take_profit.targets[0].explanation             = "tp1";
   candidate.take_profit.targets[0].valid                   = true;
   candidate.take_profit.enabled_target_count               = 1;
   candidate.take_profit.valid_target_count                 = 1;
   candidate.take_profit.minimum_risk_reward                = 1.0;
   candidate.take_profit.maximum_risk_reward                = 2.0;
   candidate.take_profit.total_close_percentage             = 100.0;
   candidate.take_profit.valid                              = true;

   candidate.risk.Reset();
   candidate.risk.entry_price               = entry_price;
   candidate.risk.stop_loss_price           = stop_price;
   candidate.risk.risk_distance             = risk_distance;
   candidate.risk.risk_points               = risk_distance/point;
   candidate.risk.minimum_reward_distance   = risk_distance*1.0;
   candidate.risk.maximum_reward_distance   = risk_distance*2.0;
   candidate.risk.minimum_risk_reward       = 1.0;
   candidate.risk.maximum_risk_reward       = 2.0;
   candidate.risk.risk_positive             = true;
   candidate.risk.minimum_rr_passed         = true;
   candidate.risk.valid                     = true;

   candidate.quality_result.Reset();
   candidate.quality_result.quality                  = FTS_ENTRY_QUALITY_HIGH;
   candidate.quality_result.confirmation_component    = 20.0;
   candidate.quality_result.location_component        = 20.0;
   candidate.quality_result.stop_component            = 20.0;
   candidate.quality_result.risk_reward_component     = 20.0;
   candidate.quality_result.freshness_component       = 20.0;
   candidate.quality_result.total_penalty             = 0.0;
   candidate.quality_result.raw_score                 = 100.0;
   candidate.quality_result.final_score               = 100.0;
   candidate.quality_result.threshold_passed          = true;
   candidate.quality_result.explanation                = "test quality";
   candidate.quality_result.valid                      = true;

   candidate.candidate_id        = 1;
   candidate.symbol              = symbol;
   candidate.timeframe           = PERIOD_H1;
   candidate.direction           = direction;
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
   candidate.rejection_count     = 0;
   candidate.hard_veto_count     = 0;
   candidate.expiration_reason   = FTS_ENTRY_EXPIRATION_NONE;
   candidate.buy_candidate       = is_buy;
   candidate.sell_candidate      = !is_buy;
   candidate.active              = true;
   candidate.actionable          = true;
   candidate.duplicate           = false;
   candidate.expired             = false;
   candidate.rejected            = false;
   candidate.risk_engine_approved = false;
   candidate.summary             = "test candidate";
   candidate.valid                = true;
  }

//+------------------------------------------------------------------+
//| Run one hand-verified sizing scenario for one symbol/direction.  |
//+------------------------------------------------------------------+
void RunScenario(
   CFTSTestAssert &assert,
   const string    symbol,
   const ENUM_FTS_ENTRY_DIRECTION direction,
   const double    stop_points,
   const double    approved_risk_money)
  {
   const string tag = symbol+"_"+(direction==FTS_ENTRY_BUY ? "BUY" : "SELL");

   if(!SymbolSelect(symbol,true))
     {
      assert.Fail(tag+"_symbol_select",StringFormat("SymbolSelect failed for %s, error=%d",symbol,GetLastError()));
      return;
     }

   string err="";

   CFTSRiskBrokerConstraintsProvider provider;
   if(!provider.Initialize(symbol,err))
     {
      assert.Fail(tag+"_constraints_provider_init",err);
      return;
     }

   SFTSRiskBrokerConstraints constraints;
   if(!provider.Capture(constraints,err))
     {
      assert.Fail(tag+"_constraints_capture",err);
      return;
     }

   assert.IsTrue(tag+"_tick_value_loss_positive",constraints.tick_value_loss>0.0,
                 StringFormat("tick_value_loss=%.6f",constraints.tick_value_loss));

   MqlTick tick;
   ZeroMemory(tick);
   if(!SymbolInfoTick(symbol,tick) || tick.bid<=0.0)
     {
      assert.Fail(tag+"_tick",StringFormat("SymbolInfoTick failed for %s",symbol));
      return;
     }

   const bool   is_buy      = (direction==FTS_ENTRY_BUY);
   const double entry_price = tick.bid;
   const double stop_distance_price = stop_points*constraints.point;
   const double stop_price  = is_buy ? entry_price-stop_distance_price : entry_price+stop_distance_price;

   SFTSEntryCandidate candidate;
   BuildCandidate(symbol,direction,entry_price,stop_price,constraints.point,candidate);

   SFTSRiskEngineConfig config;
   config.SetDefaults();

   SFTSRiskBudget budget;
   budget.Reset();
   budget.base                    = FTS_RISK_BASE_EQUITY;
   budget.base_amount              = 10000.0;
   budget.requested_risk_percent   = 1.0;
   budget.approved_risk_percent    = 1.0;
   budget.requested_risk_money     = approved_risk_money;
   budget.approved_risk_money      = approved_risk_money;
   budget.capped                   = false;
   budget.explanation               = "test budget";
   budget.valid                     = true;

   CFTSRiskPositionSizer sizer;
   if(!sizer.Initialize(symbol,config,err))
     {
      assert.Fail(tag+"_sizer_init",err);
      return;
     }

   SFTSRiskPositionSize position_size;
   const bool calculated = sizer.Calculate(candidate,constraints,budget,position_size,err);

   assert.IsTrue(tag+"_calculate_succeeds",calculated,err);
   if(!calculated)
      return;

   assert.IsTrue(tag+"_position_size_valid",position_size.valid && position_size.volume_valid,position_size.error_message);

   // --- Hand calculation #1: direct OrderCalcProfit cross-check (wiring correctness). ---
   const ENUM_ORDER_TYPE order_type = is_buy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;

   double direct_one_lot_profit=0.0;
   ResetLastError();
   const bool direct_one_lot_ok = OrderCalcProfit(order_type,symbol,1.0,entry_price,stop_price,direct_one_lot_profit);
   assert.IsTrue(tag+"_direct_ordercalcprofit_one_lot_succeeds",direct_one_lot_ok,StringFormat("error=%d",GetLastError()));

   const double direct_risk_per_lot = MathAbs(direct_one_lot_profit);
   assert.AreEqualDouble(tag+"_risk_per_lot_matches_direct_ordercalcprofit",
                          direct_risk_per_lot,position_size.risk_per_lot,1e-6,
                          "CalculateRiskPerLot() must call OrderCalcProfit with volume=1.0 and the resolved order type");

   // --- Hand calculation #2: raw tick-economics formula (the actual "hand-calculated" check). ---
   const double manual_risk_per_lot = (stop_distance_price/constraints.tick_size)*constraints.tick_value_loss;
   const double risk_per_lot_tolerance = MathMax(0.01,manual_risk_per_lot*0.005); // 0.5% relative tolerance
   assert.AreEqualDouble(tag+"_risk_per_lot_matches_tick_economics_formula",
                          manual_risk_per_lot,position_size.risk_per_lot,risk_per_lot_tolerance,
                          StringFormat("stop_distance_price=%.8f tick_size=%.8f tick_value_loss=%.6f",
                                       stop_distance_price,constraints.tick_size,constraints.tick_value_loss));

   // --- Hand calculation #3: requested volume = approved risk money / risk-per-lot. ---
   const double manual_requested_volume = budget.approved_risk_money/position_size.risk_per_lot;
   assert.AreEqualDouble(tag+"_requested_volume_matches_budget_over_risk_per_lot",
                          manual_requested_volume,position_size.requested_volume,1e-6);

   // --- Hand calculation #4: broker min/max clamp (reimplemented independently in this test). ---
   double manual_bounded_volume = manual_requested_volume;
   if(manual_bounded_volume<constraints.volume_min)
      manual_bounded_volume=constraints.volume_min;
   if(manual_bounded_volume>constraints.volume_max)
      manual_bounded_volume=constraints.volume_max;

   assert.AreEqualDouble(tag+"_calculated_volume_matches_manual_clamp",
                          manual_bounded_volume,position_size.calculated_volume,1e-6,
                          StringFormat("volume_min=%.4f volume_max=%.4f requested=%.6f",
                                       constraints.volume_min,constraints.volume_max,manual_requested_volume));

   // --- Hand calculation #5: floor-to-step normalization (reimplemented independently). ---
   const double manual_step_count = MathFloor((manual_bounded_volume+FTS_RISK_NUMERIC_EPSILON)/constraints.volume_step);
   const double manual_normalized_volume = manual_step_count*constraints.volume_step;

   assert.AreEqualDouble(tag+"_normalized_volume_matches_manual_floor_to_step",
                          manual_normalized_volume,position_size.normalized_volume,
                          MathMax(1e-6,constraints.volume_step*0.001),
                          StringFormat("bounded=%.6f volume_step=%.6f",manual_bounded_volume,constraints.volume_step));

   assert.IsTrue(tag+"_normalized_volume_within_broker_bounds",
                 position_size.normalized_volume>=constraints.volume_min-1e-8 &&
                 position_size.normalized_volume<=constraints.volume_max+1e-8);

   // --- Hand calculation #6: actual monetary risk at the normalized volume. ---
   double direct_normalized_profit=0.0;
   ResetLastError();
   const bool direct_normalized_ok = OrderCalcProfit(order_type,symbol,position_size.normalized_volume,
                                                      entry_price,stop_price,direct_normalized_profit);
   assert.IsTrue(tag+"_direct_ordercalcprofit_normalized_volume_succeeds",direct_normalized_ok,
                 StringFormat("error=%d",GetLastError()));

   const double direct_normalized_risk = MathAbs(direct_normalized_profit);
   assert.AreEqualDouble(tag+"_monetary_risk_matches_direct_ordercalcprofit",
                          direct_normalized_risk,position_size.monetary_risk,1e-6,
                          "CalculateActualRisk() must call OrderCalcProfit with the normalized volume");

   // Linear-extrapolation cross-check: normalized_volume * risk_per_lot should track the true
   // (possibly non-linear) broker-calculated actual risk closely for a vanilla FX instrument.
   const double linear_actual_risk = position_size.normalized_volume*position_size.risk_per_lot;
   const double linear_tolerance = MathMax(0.05,direct_normalized_risk*0.01); // 1% relative tolerance
   assert.AreEqualDouble(tag+"_monetary_risk_tracks_linear_extrapolation",
                          linear_actual_risk,position_size.monetary_risk,linear_tolerance,
                          "normalized_volume * risk_per_lot should approximate the true broker-calculated risk for a linear FX instrument");

   assert.IsTrue(tag+"_monetary_risk_within_approved_budget",
                 position_size.monetary_risk<=budget.approved_risk_money+FTS_RISK_NUMERIC_EPSILON,
                 StringFormat("monetary_risk=%.6f approved=%.6f",position_size.monetary_risk,budget.approved_risk_money));
  }

void OnStart()
  {
   // Startup scripts can fire before the terminal finishes connecting to the trade server --
   // OrderCalcProfit() calls made too early can fail even though tick data itself is already
   // available from local cache (tick_value_loss reads 0, OrderCalcProfit then reports the
   // resulting one-lot risk as invalid). Bounded wait, matching the fix confirmed necessary in
   // Tests/Unit/Risk/FTS_Test_Risk_ExposureLossLimit_Phase03.mq5 and
   // Tests/Unit/Risk/FTS_Test_Risk_ProhibitedPatterns_Phase04.mq5; backfilled here during Phase 07
   // certification after this file (written in Phase 02, before the race was first diagnosed) hit
   // the identical failure signature during the final consolidated test-suite run.
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Risk_PositionSizing_Phase02");

   // EURUSD and USDJPY: genuinely different tick economics (JPY-quoted vs USD-quoted), both
   // available on essentially every MT5 install/demo account, matching this program's own
   // precedent set of symbols used since Program 7.
   RunScenario(assert,"EURUSD",FTS_ENTRY_BUY, 50.0,100.0);
   RunScenario(assert,"EURUSD",FTS_ENTRY_SELL,50.0,100.0);
   RunScenario(assert,"USDJPY",FTS_ENTRY_BUY, 50.0,100.0);
   RunScenario(assert,"USDJPY",FTS_ENTRY_SELL,50.0,100.0);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
