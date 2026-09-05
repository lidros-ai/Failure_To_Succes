#property strict
#property script_show_confirm false

// Program 2, Phase 12 — standard test template. Copy this file into the appropriate category
// subfolder for your program (Tests/Unit/ProgramNN/<EngineOrClass>/, Tests/Integration/<Concept>/, or
// Tests/Regression/), rename it FTS_Test_<Subject>.mq5, and adapt the marked sections below. Do not
// change the overall shape (CFTSTestAssert -> assertions -> CFTSTestResultReporter) -- every test in
// this project follows it so results stay machine-parseable and aggregable by
// Tests/Framework/Invoke-FTSTestRunner.ps1.
//
// Naming/placement rules, evidence retention, and the engine-isolated/integration/scenario/regression
// pattern distinctions are documented in Tests/README.md -- read that first if this is your first test
// in this project.
//
// If your test needs the Strategy Tester (multi-bar, runtime-observed behavior), copy
// Tests/Scenario/Program02/FTS_Scenario_Runner_Template.mq5 instead -- Scripts (this shape, OnStart)
// cannot be driven by the Strategy Tester, only Expert Advisors can.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>

// TODO: include the production header(s) your test exercises, e.g.:
// #include <Failure_To_Success/SomeEngine/FTS_SomeEngine.mqh>

void OnStart()
  {
   // TODO: rename the subject to exactly match this file's own name (minus the .mq5 extension).
   CFTSTestAssert assert("FTS_Test_Template");

   // TODO: replace with real assertions against real production code. Examples of every assertion
   // this project's shared library (Tests/Framework/FTS_TestAssert.mqh) provides:
   assert.IsTrue("example_true_assertion",true);
   assert.IsFalse("example_false_assertion",false);
   assert.AreEqualInt("example_int_equality",42,42);
   assert.AreEqualDouble("example_double_equality_with_tolerance",1.0,1.0,1e-8);
   assert.AreEqualString("example_string_equality","expected","expected");
   assert.IsNull("example_null_check",true);
   assert.IsNotNull("example_not_null_check",false);
   // assert.Fail("example_unconditional_failure","use this for an unreachable-path assertion");

   // TODO: if your test uses fixtures, pull them from Tests/Framework/FTS_TestFixtures.mqh rather than
   // inventing new magic numbers/dates:
   // SFTSTestFixtureWindow window = FTS_Fixture_ReferenceWindow_2020_01();

   // TODO: if your test exercises a broker-facing code path you own (not an existing production call
   // site -- those do not yet have an injectable seam; see Tests/Framework/FTS_MockBrokerAdapter.mqh's
   // header comment), use CFTSMockBrokerAdapter instead of a real OrderSend/OrderCheck call.

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
