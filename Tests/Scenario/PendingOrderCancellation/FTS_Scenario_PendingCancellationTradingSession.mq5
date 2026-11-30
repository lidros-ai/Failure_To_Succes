#define FTS_PENDING_TEST_EA
#define OnStart FTSRunPendingCancellation
#include <Failure_To_Success/Tests/Scenario/PendingOrderCancellation/FTS_Scenario_PendingOrderCancellation.mq5>
#undef OnStart
bool g_pending_test_ran=false;
int OnInit()
  {
   if(!MQLInfoInteger(MQL_TESTER)) return(INIT_FAILED);
   return(INIT_SUCCEEDED);
  }
void OnTick()
  {
   if(g_pending_test_ran || !MQLInfoInteger(MQL_TESTER)) return;
   MqlDateTime clock; TimeToStruct(TimeCurrent(),clock);
   if(clock.hour<6) return;
   g_pending_test_ran=true;
   FTSRunPendingCancellation();
   TesterStop();
  }
void OnDeinit(const int reason)
  {
   if(g_pending_test_ran) return;
   CFTSTestAssert assert("FTS_Scenario_PendingOrderCancellation");
   assert.Fail("session_not_reached","Scenario ended before the trading-session test ran.");
   CFTSTestResultReporter reporter; string err=""; reporter.Report(assert,err);
  }
