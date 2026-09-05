#property strict
#property script_show_confirm false

// Program 2, Phases 02+03 — smoke test proving the assertion library and the compile-test harness
// both work end to end, against a genuine passing case and a genuine failing case.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Assert_Smoke");

   assert.IsTrue("true_is_true",true);
   assert.AreEqualInt("two_plus_two",4,2+2);
   assert.AreEqualDouble("half_plus_half",1.0,0.5+0.5);
   assert.AreEqualString("string_concat","ab","a"+"b");

   // Deliberately failing assertion, kept active on purpose: this smoke test's own PASS/FAIL count
   // is not meant to be all-green. It exists to prove the harness correctly reports a real failure,
   // not just real passes. See Tests/Regression/FTS_Regression_Registry.md for how this is
   // distinguished from an actual defect in CI-style consumption.
   assert.AreEqualInt("deliberate_failure_demonstration",1,2);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
