#property strict
#property script_show_confirm false
#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>
void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Execution_ApprovalInterlocks_Phase05");
   string err="";
   SFTSTradeExecutionConfig config;
   config.SetDefaults();
   assert.IsTrue("defaults_validate_clean",config.Validate(err),err);
   assert.IsTrue("defaults_require_order_check",config.run_order_check,"");
   assert.IsTrue("defaults_require_risk_approval",config.require_risk_approval,"");
   config.run_order_check=false;
   assert.IsFalse("ordercheck_bypass_rejected_under_approval",
                  config.Validate(err),"");
   assert.IsTrue("rejection_names_ordercheck",
                 StringFind(err,"run_order_check")>=0,err);
   config.require_risk_approval=false;
   assert.IsTrue("bypass_allowed_without_approval_enforcement",
                 config.Validate(err),err);
   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
