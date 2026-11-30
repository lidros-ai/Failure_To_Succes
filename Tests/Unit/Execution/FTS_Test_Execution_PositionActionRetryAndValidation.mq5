#property strict
#property script_show_confirm false

// Program 14, Phase 08 -- Tests/Unit/Execution/ (roadmap-named expected test file: "broker-constraint
// validation, retry policy").
//
// Covers the genuinely new logic Program 14 added that is directly testable without a real broker
// position or trade: retcode classification, transient/retry-policy classification, the retry
// controller's own bounded-attempt/timeout math, and the two new pure validators
// (FTSValidateExecutionPositionActionIntent/FTSValidateExecutionPositionActionRequestRecord). None of
// these require OrderCheck()/OrderSend() or a live position, so this test never touches the broker.
//
// Deliberately out of scope here (see docs/broker-execution-authority-certification/
// Phase08-TestCoverage-Report.md): full CFTSExecutionPositionActionValidator::Validate() coverage
// requires a real open position (it gates on PositionSelectByTicket before ever building a request),
// which is out of reach under this engagement's real-transaction prohibition -- the same limitation
// Phase 07 already recorded as a Program 15 discovery item.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Execution_PositionActionRetryAndValidation");
   assert.IsTrue("successful_zero_code_preflight",FTSExecutionOrderCheckAccepted(true,0));
   assert.IsFalse("false_zero_code_preflight_rejected",FTSExecutionOrderCheckAccepted(false,0));
   assert.IsFalse("failed_preflight_rejected",FTSExecutionOrderCheckAccepted(true,TRADE_RETCODE_INVALID_STOPS));
   assert.IsFalse("failed_boolean_with_send_code_rejected",FTSExecutionOrderCheckAccepted(false,TRADE_RETCODE_DONE));
   assert.IsFalse("zero_code_order_send_not_accepted",FTSExecutionRetcodeAccepted(0));

   //--- FTSExecutionClassifyRetcode(): hand-verified against the function's own source mapping.
   assert.AreEqualInt("classify_requote",
                      (int)FTS_EXECUTION_REJECTION_REQUOTE,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_REQUOTE),"");

   assert.AreEqualInt("classify_price_off_maps_to_price_changed",
                      (int)FTS_EXECUTION_REJECTION_PRICE_CHANGED,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_PRICE_OFF),"");

   assert.AreEqualInt("classify_connection",
                      (int)FTS_EXECUTION_REJECTION_NO_CONNECTION,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_CONNECTION),"");

   assert.AreEqualInt("classify_timeout",
                      (int)FTS_EXECUTION_REJECTION_TIMEOUT,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_TIMEOUT),"");

   assert.AreEqualInt("classify_locked_maps_to_trade_context_busy",
                      (int)FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_LOCKED),"");

   assert.AreEqualInt("classify_no_money_maps_to_insufficient_margin",
                      (int)FTS_EXECUTION_REJECTION_INSUFFICIENT_MARGIN,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_NO_MONEY),"");

   assert.AreEqualInt("classify_frozen_maps_to_invalid_stops",
                      (int)FTS_EXECUTION_REJECTION_INVALID_STOPS,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_FROZEN),"");

   assert.AreEqualInt("classify_market_closed",
                      (int)FTS_EXECUTION_REJECTION_MARKET_CLOSED,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_MARKET_CLOSED),"");

   assert.AreEqualInt("classify_trade_disabled",
                      (int)FTS_EXECUTION_REJECTION_TERMINAL_TRADING_DISABLED,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_TRADE_DISABLED),"");

   assert.AreEqualInt("classify_done_is_none_not_a_failure_reason",
                      (int)FTS_EXECUTION_REJECTION_NONE,
                      (int)FTSExecutionClassifyRetcode(TRADE_RETCODE_DONE),"");

   //--- FTSExecutionReasonIsTransient(): exactly REQUOTE/PRICE_CHANGED/NO_CONNECTION/
   //    TRADE_CONTEXT_BUSY/TIMEOUT are transient; everything else is not.
   assert.IsTrue("transient_requote",
                FTSExecutionReasonIsTransient(FTS_EXECUTION_REJECTION_REQUOTE),"");
   assert.IsTrue("transient_price_changed",
                FTSExecutionReasonIsTransient(FTS_EXECUTION_REJECTION_PRICE_CHANGED),"");
   assert.IsTrue("transient_no_connection",
                FTSExecutionReasonIsTransient(FTS_EXECUTION_REJECTION_NO_CONNECTION),"");
   assert.IsTrue("transient_trade_context_busy",
                FTSExecutionReasonIsTransient(FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY),"");
   assert.IsTrue("transient_timeout",
                FTSExecutionReasonIsTransient(FTS_EXECUTION_REJECTION_TIMEOUT),"");
   assert.IsFalse("not_transient_insufficient_margin",
                 FTSExecutionReasonIsTransient(FTS_EXECUTION_REJECTION_INSUFFICIENT_MARGIN),"");
   assert.IsFalse("not_transient_invalid_stops",
                 FTSExecutionReasonIsTransient(FTS_EXECUTION_REJECTION_INVALID_STOPS),"");
   assert.IsFalse("not_transient_market_closed",
                 FTSExecutionReasonIsTransient(FTS_EXECUTION_REJECTION_MARKET_CLOSED),"");

   //--- FTSExecutionRetryPolicyPermits(): each policy only permits its own named category
   //    (or, for TRANSIENT, the full transient set); NONE permits nothing.
   assert.IsFalse("policy_none_permits_nothing",
                 FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_NONE,FTS_EXECUTION_REJECTION_NO_CONNECTION),"");

   assert.IsTrue("policy_busy_permits_trade_context_busy",
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_BUSY,FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY),"");
   assert.IsFalse("policy_busy_does_not_permit_no_connection",
                 FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_BUSY,FTS_EXECUTION_REJECTION_NO_CONNECTION),"");

   assert.IsTrue("policy_connection_permits_no_connection",
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_CONNECTION,FTS_EXECUTION_REJECTION_NO_CONNECTION),"");
   assert.IsFalse("policy_connection_does_not_permit_busy",
                 FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_CONNECTION,FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY),"");

   assert.IsTrue("policy_requote_permits_requote",
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_REQUOTE,FTS_EXECUTION_REJECTION_REQUOTE),"");
   assert.IsTrue("policy_requote_permits_price_changed",
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_REQUOTE,FTS_EXECUTION_REJECTION_PRICE_CHANGED),"");
   assert.IsFalse("policy_requote_does_not_permit_timeout",
                 FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_REQUOTE,FTS_EXECUTION_REJECTION_TIMEOUT),"");

   assert.IsTrue("policy_transient_permits_all_five_transient_reasons",
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_TRANSIENT,FTS_EXECUTION_REJECTION_REQUOTE) &&
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_TRANSIENT,FTS_EXECUTION_REJECTION_PRICE_CHANGED) &&
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_TRANSIENT,FTS_EXECUTION_REJECTION_NO_CONNECTION) &&
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_TRANSIENT,FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY) &&
                FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_TRANSIENT,FTS_EXECUTION_REJECTION_TIMEOUT),"");
   assert.IsFalse("policy_transient_does_not_permit_insufficient_margin",
                 FTSExecutionRetryPolicyPermits(FTS_EXECUTION_RETRY_TRANSIENT,FTS_EXECUTION_REJECTION_INSUFFICIENT_MARGIN),"");

   //--- CFTSExecutionRetryController::Evaluate(): bounded-attempt and timeout math, no broker call.
   SFTSTradeExecutionConfig retry_config;
   retry_config.SetDefaults();
   retry_config.retry_policy=FTS_EXECUTION_RETRY_TRANSIENT;
   retry_config.maximum_retries=2;
   retry_config.retry_delay_milliseconds=50;
   retry_config.execution_timeout_milliseconds=5000;

   CFTSExecutionRetryController retry_controller;
   string retry_init_error="";
   bool retry_init_ok=retry_controller.Initialize(retry_config,retry_init_error);
   assert.IsTrue("retry_controller_initializes",retry_init_ok,retry_init_error);

   // Attempt 1 of a transient failure, well within timeout: should retry.
   SFTSExecutionRetryDecision decision1;
   decision1.Reset();
   string decision1_error="";
   bool decision1_ok=retry_controller.Evaluate(
      TRADE_RETCODE_REQUOTE,0,1,100000,decision1,decision1_error);
   assert.IsTrue("retry_decision1_evaluates",decision1_ok,decision1_error);
   assert.IsTrue("retry_decision1_should_retry",decision1.should_retry,decision1.explanation);
   assert.IsFalse("retry_decision1_attempt_limit_not_reached",decision1.attempt_limit_reached,"");
   assert.AreEqualInt("retry_decision1_retries_used_is_zero",0,(int)decision1.retries_used,"");
   assert.AreEqualInt("retry_decision1_retries_remaining_is_two",2,(int)decision1.retries_remaining,"");

   // Attempt 3 (2 retries already used, maximum_retries=2): attempt limit reached, no further retry.
   SFTSExecutionRetryDecision decision3;
   decision3.Reset();
   string decision3_error="";
   bool decision3_ok=retry_controller.Evaluate(
      TRADE_RETCODE_REQUOTE,0,3,100000,decision3,decision3_error);
   assert.IsTrue("retry_decision3_evaluates",decision3_ok,decision3_error);
   assert.IsFalse("retry_decision3_should_not_retry_at_attempt_limit",decision3.should_retry,decision3.explanation);
   assert.IsTrue("retry_decision3_attempt_limit_reached",decision3.attempt_limit_reached,"");
   assert.AreEqualInt("retry_decision3_retries_remaining_is_zero",0,(int)decision3.retries_remaining,"");

   // A non-transient failure under the TRANSIENT policy must not retry, regardless of attempt count.
   SFTSExecutionRetryDecision decision_nontransient;
   decision_nontransient.Reset();
   string decision_nontransient_error="";
   bool decision_nontransient_ok=retry_controller.Evaluate(
      TRADE_RETCODE_NO_MONEY,0,1,100000,decision_nontransient,decision_nontransient_error);
   assert.IsTrue("retry_decision_nontransient_evaluates",decision_nontransient_ok,decision_nontransient_error);
   assert.IsFalse("retry_decision_nontransient_should_not_retry",
                 decision_nontransient.should_retry,decision_nontransient.explanation);
   assert.IsFalse("retry_decision_nontransient_not_classified_transient",
                 decision_nontransient.transient_failure,"");

   // Elapsed time already at/over the configured timeout: timeout_reached, no retry, even though the
   // attempt count and reason would otherwise permit one.
   SFTSExecutionRetryDecision decision_timeout;
   decision_timeout.Reset();
   string decision_timeout_error="";
   const ulong timeout_microseconds=(ulong)retry_config.execution_timeout_milliseconds*1000;
   bool decision_timeout_ok=retry_controller.Evaluate(
      TRADE_RETCODE_REQUOTE,0,1,timeout_microseconds,decision_timeout,decision_timeout_error);
   assert.IsTrue("retry_decision_timeout_evaluates",decision_timeout_ok,decision_timeout_error);
   assert.IsTrue("retry_decision_timeout_reached",decision_timeout.timeout_reached,"");
   assert.IsFalse("retry_decision_timeout_should_not_retry",
                 decision_timeout.should_retry,decision_timeout.explanation);

   retry_controller.Shutdown();

   //--- FTSValidateExecutionPositionActionIntent(): pure struct validation, no broker call.
   SFTSExecutionPositionActionIntent valid_modify_intent;
   valid_modify_intent.Reset();
   valid_modify_intent.intent_id=1;
   valid_modify_intent.managed_position_id=1;
   valid_modify_intent.position_action_id=1;
   valid_modify_intent.position_ticket=1;
   valid_modify_intent.symbol=_Symbol;
   valid_modify_intent.action_kind=FTS_EXECUTION_POSITION_ACTION_MODIFY;
   valid_modify_intent.requested_stop_loss=1.0;
   valid_modify_intent.creation_time=TimeCurrent();
   valid_modify_intent.executable=true;
   valid_modify_intent.valid=true;

   string valid_modify_error="";
   bool valid_modify_ok=FTSValidateExecutionPositionActionIntent(valid_modify_intent,valid_modify_error);
   assert.IsTrue("intent_valid_modify_passes",valid_modify_ok,valid_modify_error);

   SFTSExecutionPositionActionIntent modify_no_sl_tp=valid_modify_intent;
   modify_no_sl_tp.requested_stop_loss=0.0;
   modify_no_sl_tp.requested_take_profit=0.0;
   string modify_no_sl_tp_error="";
   bool modify_no_sl_tp_ok=FTSValidateExecutionPositionActionIntent(modify_no_sl_tp,modify_no_sl_tp_error);
   assert.IsFalse("intent_modify_with_no_sl_or_tp_rejected",modify_no_sl_tp_ok,
                 "expected rejection for a modify action requesting neither SL nor TP");

   SFTSExecutionPositionActionIntent close_no_volume=valid_modify_intent;
   close_no_volume.action_kind=FTS_EXECUTION_POSITION_ACTION_CLOSE;
   close_no_volume.requested_close_volume=0.0;
   close_no_volume.reduces_exposure=true;
   string close_no_volume_error="";
   bool close_no_volume_ok=FTSValidateExecutionPositionActionIntent(close_no_volume,close_no_volume_error);
   assert.IsFalse("intent_close_with_zero_volume_rejected",close_no_volume_ok,
                 "expected rejection for a close action with zero requested volume");

   SFTSExecutionPositionActionIntent close_not_reducing=valid_modify_intent;
   close_not_reducing.action_kind=FTS_EXECUTION_POSITION_ACTION_CLOSE;
   close_not_reducing.requested_close_volume=0.01;
   close_not_reducing.reduces_exposure=false;
   string close_not_reducing_error="";
   bool close_not_reducing_ok=FTSValidateExecutionPositionActionIntent(close_not_reducing,close_not_reducing_error);
   assert.IsFalse("intent_close_not_marked_exposure_reducing_rejected",close_not_reducing_ok,
                 "expected rejection for a close action not marked exposure-reducing");

   SFTSExecutionPositionActionIntent zero_ids=valid_modify_intent;
   zero_ids.managed_position_id=0;
   string zero_ids_error="";
   bool zero_ids_ok=FTSValidateExecutionPositionActionIntent(zero_ids,zero_ids_error);
   assert.IsFalse("intent_zero_managed_position_id_rejected",zero_ids_ok,
                 "expected rejection for a zero managed_position_id");

   //--- FTSValidateExecutionPositionActionRequestRecord(): pure struct validation, no broker call.
   SFTSExecutionPositionActionRequestRecord valid_sltp_request;
   valid_sltp_request.Reset();
   valid_sltp_request.intent_id=1;
   valid_sltp_request.managed_position_id=1;
   valid_sltp_request.position_action_id=1;
   valid_sltp_request.build_time=TimeCurrent();
   valid_sltp_request.request.action=TRADE_ACTION_SLTP;
   valid_sltp_request.request.symbol=_Symbol;
   valid_sltp_request.request.sl=1.0;
   valid_sltp_request.normalized_stop_loss=1.0;
   valid_sltp_request.valid=true;

   string valid_sltp_error="";
   bool valid_sltp_ok=FTSValidateExecutionPositionActionRequestRecord(valid_sltp_request,valid_sltp_error);
   assert.IsTrue("request_valid_sltp_passes",valid_sltp_ok,valid_sltp_error);

   SFTSExecutionPositionActionRequestRecord wrong_action_for_sltp=valid_sltp_request;
   wrong_action_for_sltp.request.action=TRADE_ACTION_DEAL;
   string wrong_action_error="";
   bool wrong_action_ok=FTSValidateExecutionPositionActionRequestRecord(wrong_action_for_sltp,wrong_action_error);
   assert.IsFalse("request_sltp_fields_with_deal_action_rejected",wrong_action_ok,
                 "expected rejection: SL/TP populated but request.action is TRADE_ACTION_DEAL, not TRADE_ACTION_SLTP");

   SFTSExecutionPositionActionRequestRecord deal_zero_volume;
   deal_zero_volume.Reset();
   deal_zero_volume.intent_id=1;
   deal_zero_volume.managed_position_id=1;
   deal_zero_volume.position_action_id=1;
   deal_zero_volume.build_time=TimeCurrent();
   deal_zero_volume.request.action=TRADE_ACTION_DEAL;
   deal_zero_volume.request.symbol=_Symbol;
   deal_zero_volume.request.volume=0.0;
   deal_zero_volume.normalized_close_volume=0.0;
   deal_zero_volume.valid=true;

   string deal_zero_volume_error="";
   bool deal_zero_volume_ok=FTSValidateExecutionPositionActionRequestRecord(deal_zero_volume,deal_zero_volume_error);
   assert.IsFalse("request_deal_with_zero_volume_rejected",deal_zero_volume_ok,
                 "expected rejection for a TRADE_ACTION_DEAL request with zero volume");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
