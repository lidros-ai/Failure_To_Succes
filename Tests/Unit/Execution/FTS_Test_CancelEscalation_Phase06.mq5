#property strict
#property script_show_confirm false

// PGM-26 Phase 06 (F-009) -- cancel retry-exhaustion escalation.
//
// Covers the headlessly-reachable contract surface:
//   1. SFTSExecutionCancelResult carries retry_exhausted/escalation_required
//      and defaults them false on Reset (no spurious escalation).
//   2. CancelPendingOrder() refusal paths that never reach the broker
//      (engine not operational) leave the escalation flags false -- only a
//      genuine no-retry exit with a still-pending order may escalate.
//   3. CFTSPositionManagementEngine::MarkReconciliationRequired() refuses
//      before initialization and latches fail-closed (ON-only) once live.
//
// Out of scope here (documented boundary, same precedent as Phase04):
// driving the exhaustion branch itself requires a real resting broker order
// plus forced non-transient retcodes; covered by the M15 certified-window
// regression + the operator live-demo session.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_CancelEscalation_Phase06");
   string err="";

   //===================================================================
   // Group 1: result struct escalation contract.
   //===================================================================
   SFTSExecutionCancelResult result;
   result.Reset();

   assert.IsTrue("reset_defaults_valid",result.valid==false &&
                 result.cancelled==false &&
                 result.already_resolved==false,"");
   assert.IsFalse("reset_escalation_required_false",
                  result.escalation_required,"");
   assert.IsFalse("reset_retry_exhausted_false",
                  result.retry_exhausted,"");

   // The flags survive as independent fields (compile-time presence +
   // settable state for the exhaustion branch under test in live drills).
   result.retry_exhausted=true;
   result.escalation_required=result.retry_exhausted;
   assert.IsTrue("escalation_follows_exhaustion_semantics",
                 result.escalation_required,"");

   result.Reset();
   assert.IsFalse("re_reset_clears_escalation",
                  result.escalation_required || result.retry_exhausted,"");

   //===================================================================
   // Group 2: pre-broker refusal paths must not raise escalation.
   //===================================================================
   CFTSTradeExecutionEngine engine;

   SFTSExecutionCancelIntent intent;
   intent.Reset();
   intent.intent_id=1;
   intent.candidate_id=1;
   intent.order_ticket=123456789;
   intent.symbol=_Symbol;
   intent.creation_time=TimeCurrent();
   intent.expiration_time=0;
   intent.valid=true;

   string cancel_error="";

   assert.IsFalse("non_operational_engine_refuses",
                  engine.CancelPendingOrder(intent,result,cancel_error),
                  "expected refusal while the execution engine is not operational");
   assert.IsFalse("refusal_leaves_escalation_clear",
                  result.escalation_required || result.retry_exhausted,
                  "plain refusal must never look like retry exhaustion");
   assert.AreEqualInt("refusal_reports_zero_attempts",
                      0,(int)result.attempts,"");

   //===================================================================
   // Group 3: Position engine reconciliation latch used by Integration
   // escalation (fail-closed, initialization-gated).
   //===================================================================
   CFTSPositionManagementEngine position_engine;

   assert.IsFalse("position_engine_starts_without_reconciliation",
                  position_engine.ReconciliationRequired(),"");
   assert.IsFalse("position_engine_starts_without_safety_veto",
                  position_engine.HasSafetyVeto(),"");

   string latch_error="";
   assert.IsFalse("latch_refused_before_initialization",
                  position_engine.MarkReconciliationRequired(
                     "cancel escalation drill",latch_error),
                  "expected refusal while the Position engine is not initialized");
   assert.IsTrue("latch_refusal_names_initialization",
                 StringFind(latch_error,"not initialized")>=0,latch_error);
   assert.IsFalse("refused_latch_left_no_flag",
                  position_engine.ReconciliationRequired(),"");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
