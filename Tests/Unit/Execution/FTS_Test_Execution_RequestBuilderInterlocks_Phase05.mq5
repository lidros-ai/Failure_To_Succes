#property strict
#property script_show_confirm false

// PGM-26 Phase 05 (F-007) remainder -- Execution<->Approval interlocks:
//   1. FTSValidateRequestProtectiveLevels(): the request builder's SL/TP
//      fields must equal the Risk-approved plan's protective levels within
//      normalization tolerance (half a tick); dropped or altered levels fail
//      closed BEFORE OrderCheck. Pure-function reject/pass matrix here.
//   2. Intent-bind attach_stop_loss interlock: CFTSExecutionIntentAdapter::
//      Build refuses to bind an entry intent when attach_stop_loss=false
//      while the approved authorization carries a structural stop loss.
//
// Engine-isolated fixtures per the established pattern (self-consistent
// candidate/decision data; no broker calls, no fabricated deals).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid, self-consistent SFTSEntryCandidate.     |
//| (Same fixture pattern as Risk_PositionSizing_Phase02.)           |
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
   candidate.take_profit.targets[0].reward_distance        = reward_distance;
   candidate.take_profit.targets[0].reward_points          = reward_distance/point;
   candidate.take_profit.targets[0].risk_reward_ratio      = 2.0;
   candidate.take_profit.targets[0].close_percentage       = 100.0;
   candidate.take_profit.targets[0].enabled                = true;
   candidate.take_profit.targets[0].structurally_anchored  = true;
   candidate.take_profit.targets[0].normalized             = true;
   candidate.take_profit.targets[0].explanation            = "tp1";
   candidate.take_profit.targets[0].valid                  = true;
   candidate.take_profit.enabled_target_count              = 1;
   candidate.take_profit.valid_target_count                = 1;
   candidate.take_profit.minimum_risk_reward               = 1.0;
   candidate.take_profit.maximum_risk_reward               = 2.0;
   candidate.take_profit.total_close_percentage            = 100.0;
   candidate.take_profit.valid                             = true;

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
   candidate.quality_result.confirmation_component   = 20.0;
   candidate.quality_result.location_component       = 20.0;
   candidate.quality_result.stop_component           = 20.0;
   candidate.quality_result.risk_reward_component    = 20.0;
   candidate.quality_result.freshness_component      = 20.0;
   candidate.quality_result.total_penalty            = 0.0;
   candidate.quality_result.raw_score                = 100.0;
   candidate.quality_result.final_score              = 100.0;
   candidate.quality_result.threshold_passed         = true;
   candidate.quality_result.explanation              = "test quality";
   candidate.quality_result.valid                    = true;

   candidate.candidate_id        = 1;
   candidate.symbol              = symbol;
   candidate.timeframe           = PERIOD_M15;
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
   candidate.valid               = true;
  }

//+------------------------------------------------------------------+
//| Fully-approved Risk decision matching the candidate identity.    |
//| (Same fixture pattern as Risk_DuplicateApprovalStalePlan_Phase05.)|
//+------------------------------------------------------------------+
void BuildFullyApprovedDecision(
   const string            symbol,
   const ulong             candidate_id,
   SFTSRiskEngineDecision &decision)
  {
   decision.Reset();
   decision.decision_id    = candidate_id+1000;
   decision.candidate_id   = candidate_id;
   decision.symbol         = symbol;
   decision.timeframe      = PERIOD_M15;
   decision.entry_direction = FTS_ENTRY_BUY;
   decision.decision        = FTS_RISK_DECISION_APPROVED;
   decision.state           = FTS_RISK_DECISION_STATE_APPROVED;
   decision.evaluation_time = TimeCurrent()-50;
   decision.candidate_time  = TimeCurrent()-100;
   decision.expiration_time = TimeCurrent()+100000;
   decision.entry_price     = 2400.00;
   decision.stop_loss_price = 2390.00;
   decision.minimum_risk_reward = 1.5;
   decision.rejection_count = 0;
   decision.hard_veto_count = 0;
   decision.candidate_valid = true;
   decision.candidate_risk_eligible = true;
   decision.approved        = true;
   decision.rejected        = false;
   decision.vetoed          = false;
   decision.executable_by_risk = true;
   decision.consumed        = false;
   decision.summary         = "phase05 interlock fixture";
   decision.valid           = true;

   decision.risk_budget.Reset();
   decision.risk_budget.base                = FTS_RISK_BASE_EQUITY;
   decision.risk_budget.base_amount         = 10000.0;
   decision.risk_budget.requested_risk_percent = 1.0;
   decision.risk_budget.approved_risk_percent  = 1.0;
   decision.risk_budget.requested_risk_money   = 100.0;
   decision.risk_budget.approved_risk_money    = 100.0;
   decision.risk_budget.capped                 = false;
   decision.risk_budget.explanation            = "phase05 fixture budget";
   decision.risk_budget.valid                  = true;

   decision.position_size.Reset();
   decision.position_size.valid        = true;
   decision.position_size.volume_valid = true;
   decision.position_size.normalized_volume = 0.10;
   decision.position_size.monetary_risk     = 100.0;
   decision.position_size.risk_per_lot      = 1000.0;
   decision.position_size.stop_distance_price  = 10.0;
   decision.position_size.stop_distance_points = 1000.0;
   decision.position_size.broker_minimum_volume = 0.01;
   decision.position_size.broker_maximum_volume = 100.0;
   decision.position_size.broker_volume_step    = 0.01;

   decision.margin_result.Reset();
   decision.margin_result.valid = true;
   decision.margin_result.sufficient_margin = true;
   decision.margin_result.required_margin = 30.0;
   decision.margin_result.free_margin_before = 9000.0;
   decision.margin_result.free_margin_after  = 8970.0;

   decision.loss_limit_result.Reset();
   decision.loss_limit_result.valid = true;
   decision.loss_limit_result.daily_loss_passed = true;
   decision.loss_limit_result.drawdown_passed   = true;
   decision.loss_limit_result.daily_loss_percent = 0.0;
   decision.loss_limit_result.drawdown_percent   = 0.0;
   decision.loss_limit_result.maximum_daily_loss_percent = 5.0;
   decision.loss_limit_result.maximum_drawdown_percent   = 10.0;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Execution_RequestBuilderInterlocks_Phase05");
   string err="";

   //===================================================================
   // Group 1: FTSValidateRequestProtectiveLevels() -- pure reject/pass
   // matrix. Tolerance models half-tick normalization drift.
   //===================================================================
   const double tol = 0.005+FTS_EXECUTION_NUMERIC_EPSILON;

   // Aligned pair passes both directions.
   assert.IsTrue("aligned_sl_tp_pass",
                 FTSValidateRequestProtectiveLevels(2390.0,2420.0,2390.0,2420.0,tol,err),err);

   // Half-tick normalization rounding passes (max legit drift).
   assert.IsTrue("sl_half_tick_rounding_pass",
                 FTSValidateRequestProtectiveLevels(2390.064,2420.064,2390.06,2420.06,tol,err),err);

   // Dropped SL while the plan carries one -> fail closed.
   assert.IsFalse("dropped_sl_rejected",
                  FTSValidateRequestProtectiveLevels(2390.0,2420.0,0.0,2420.0,tol,err),"");
   assert.IsTrue("dropped_sl_message_names_stop_loss",
                 StringFind(err,"stop loss")>=0,err);

   // Altered SL beyond normalization tolerance -> fail closed.
   assert.IsFalse("deviated_sl_rejected",
                  FTSValidateRequestProtectiveLevels(2390.0,2420.0,2385.0,2420.0,tol,err),"");
   assert.IsTrue("deviated_sl_message_names_deviation",
                 StringFind(err,"deviates")>=0,err);

   // Dropped TP while the plan carries one -> fail closed.
   assert.IsFalse("dropped_tp_rejected",
                  FTSValidateRequestProtectiveLevels(2390.0,2420.0,2390.0,0.0,tol,err),"");

   // Altered TP beyond tolerance -> fail closed.
   assert.IsFalse("deviated_tp_rejected",
                  FTSValidateRequestProtectiveLevels(2390.0,2420.0,2390.0,2430.0,tol,err),"");
   assert.IsTrue("deviated_tp_message_names_take_profit",
                 StringFind(err,"take profit")>=0,err);

   // Inverse direction: request carries a level the plan never approved.
   assert.IsFalse("naked_sl_request_rejected",
                  FTSValidateRequestProtectiveLevels(0.0,0.0,2390.0,0.0,tol,err),"");
   assert.IsFalse("naked_tp_request_rejected",
                  FTSValidateRequestProtectiveLevels(0.0,0.0,0.0,2420.0,tol,err),"");

   // Plan without protective levels and clean request -> pass.
   assert.IsTrue("level_free_pair_pass",
                 FTSValidateRequestProtectiveLevels(0.0,0.0,0.0,0.0,tol,err),err);

   // Invalid tolerance fails closed (defensive configuration guard).
   assert.IsFalse("invalid_tolerance_rejected",
                  FTSValidateRequestProtectiveLevels(2390.0,2420.0,2390.0,2420.0,0.0,err),"");

   //===================================================================
   // Group 2: intent-bind attach_stop_loss interlock through
   // CFTSExecutionIntentAdapter::Build().
   //===================================================================
   SFTSEntryCandidate candidate;
   BuildCandidate(_Symbol,FTS_ENTRY_BUY,2400.00,2390.00,0.01,candidate);

   SFTSRiskEngineDecision decision;
   BuildFullyApprovedDecision(_Symbol,candidate.candidate_id,decision);

   // Positive control: defaults (attach enabled) bind cleanly and carry the
   // approved plan's structural stop loss into the intent.
   SFTSTradeExecutionConfig config_attach;
   config_attach.SetDefaults();

   CFTSExecutionIntentAdapter adapter_attach;
   assert.IsTrue("adapter_attach_initializes",
                 adapter_attach.Initialize(_Symbol,PERIOD_M15,config_attach,err),err);

   SFTSExecutionIntent intent_attached;
   assert.IsTrue("attach_enabled_binds_intent",
                 adapter_attach.Build(candidate,decision,intent_attached,err),err);
   assert.IsTrue("bound_intent_carries_plan_stop_loss",
                 MathAbs(intent_attached.stop_loss_price-2390.00)<=FTS_EXECUTION_NUMERIC_EPSILON,
                 StringFormat("intent sl=%.10f",intent_attached.stop_loss_price));
   assert.IsTrue("bound_intent_carries_plan_take_profit",
                 intent_attached.take_profit_price>0.0,"");

   // Interlock under test: attach_stop_loss=false must refuse the bind at
   // intent-bind time instead of silently zeroing the approved stop loss.
   SFTSTradeExecutionConfig config_naked;
   config_naked.SetDefaults();
   config_naked.attach_stop_loss=false;

   CFTSExecutionIntentAdapter adapter_naked;
   assert.IsTrue("adapter_naked_initializes",
                 adapter_naked.Initialize(_Symbol,PERIOD_M15,config_naked,err),err);

   SFTSExecutionIntent intent_naked;
   assert.IsFalse("naked_entry_bind_refused",
                  adapter_naked.Build(candidate,decision,intent_naked,err),
                  "expected refusal: attach_stop_loss disabled while the approval carries a structural stop loss");
   assert.IsTrue("refusal_names_attach_flag",
                 StringFind(err,"attach_stop_loss")>=0,err);
   assert.IsTrue("refused_intent_not_valid",
                 !intent_naked.valid,"");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
