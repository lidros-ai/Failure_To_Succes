#property strict

// Program 2, Phase 09 — Strategy-Tester-based runtime scenario harness: reference template.
//
// Scripts (OnStart) cannot be driven by the Strategy Tester -- only Expert Advisors (OnInit/OnTick/
// OnDeinit) can. This file is the EA-shaped equivalent of Tests/Unit/Program02/FTS_TestAssert/
// FTS_Test_Assert_Smoke.mq5, reusing the exact same assertion calls, so a human operator can attach it
// to a Strategy Tester run and get the first real runtime (not just compile) proof that this
// framework's own assertion/reporting mechanism works end to end.
//
// This file has been compile-verified only. It has NOT been run through the Strategy Tester in this
// environment -- doing so was deliberately deferred (2026-07-22) after asking the user, since it would
// require authenticating to a real broker account programmatically. See
// docs/test-infrastructure/progress.md, Phase 09, for the full record of that decision. A human
// operator can run this manually via the MetaTrader 5 Strategy Tester UI, or via
// FTS_Scenario_Runner_Template.tester.ini.example (in this same folder) with terminal64.exe /config,
// once that is judged appropriate.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>

int OnInit()
  {
   CFTSTestAssert assert("FTS_Scenario_Runner_Template");

   assert.IsTrue("true_is_true",true);
   assert.AreEqualInt("two_plus_two",4,2+2);
   assert.AreEqualDouble("half_plus_half",1.0,0.5+0.5);
   assert.AreEqualString("string_concat","ab","a"+"b");

   // Unlike the script version, this deliberate failure is left out here: a Strategy Tester run's
   // pass/fail is often read by tooling as a single verdict, and an EA template meant to be copied by
   // later programs should default to "all real assertions, all expected to pass" -- the script
   // version already proves the harness detects a genuine failure; this template's job is to prove
   // multi-tick / Tester-driven execution, not to re-demonstrate failure detection.

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);

   return(INIT_SUCCEEDED);
  }

void OnTick()
  {
   // Intentionally empty. This template's assertions run once, in OnInit(), which is sufficient to
   // prove the harness executes under the Strategy Tester at all. A real multi-bar scenario test
   // (e.g., a future Program 1 Phase 07 runtime-verification test observing EventBus publication
   // cadence across several closed bars) would accumulate observations here instead.
  }

void OnDeinit(const int reason)
  {
  }
