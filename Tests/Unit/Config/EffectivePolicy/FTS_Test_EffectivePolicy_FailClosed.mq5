#property strict
#property script_show_confirm false

// Program 3, Phase 05 — fail-closed boundary tests for CFTSEffectivePolicyBuilder.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_EffectivePolicy.mqh>

bool BuildValidPolicy(CFTSEffectivePolicyBuilder &builder,
                      const bool require_recovery_before_entries,
                      const bool require_critical_health_gate,
                      const bool process_trade_transactions,
                      const bool enable_ai_runtime,
                      SFTSEffectivePolicySnapshot &snapshot,
                      string &error_message)
  {
   return(builder.Build(
      "FTS_Test_EffectivePolicy_FailClosed",
      _Symbol,
      (ENUM_TIMEFRAMES)_Period,
      1,60,60,60,60,
      true,true,true,process_trade_transactions,true,
      true,true,true,true,
      require_recovery_before_entries,true,true,require_critical_health_gate,
      true,false,enable_ai_runtime,
      true,false,true,
      1,26071001,64,
      snapshot,error_message));
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_EffectivePolicy_FailClosed");
   CFTSEffectivePolicyBuilder builder;
   SFTSEffectivePolicySnapshot snapshot;
   string error_message="";

   bool valid_result=BuildValidPolicy(builder,true,true,true,false,snapshot,error_message);
   assert.IsTrue("fully_compliant_policy_builds_successfully",valid_result,error_message);
   assert.IsTrue("successful_build_marks_snapshot_valid",snapshot.valid);

   bool no_recovery_result=BuildValidPolicy(builder,false,true,true,false,snapshot,error_message);
   assert.IsFalse("disabling_recovery_before_entries_is_rejected",no_recovery_result);
   assert.IsFalse("rejected_snapshot_is_not_marked_valid",snapshot.valid);

   bool no_health_gate_result=BuildValidPolicy(builder,true,false,true,false,snapshot,error_message);
   assert.IsFalse("disabling_critical_health_gate_is_rejected",no_health_gate_result);

   bool no_trade_transactions_result=BuildValidPolicy(builder,true,true,false,false,snapshot,error_message);
   assert.IsFalse("disabling_trade_transaction_routing_is_rejected",no_trade_transactions_result);

   bool ai_runtime_result=BuildValidPolicy(builder,true,true,true,true,snapshot,error_message);
   assert.IsFalse("enabling_ai_runtime_is_rejected",ai_runtime_result);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
