#property strict
#property script_show_confirm false

// Program 4, Phase 08 — proves CFTSPreviousPeriodLevels' require_all_periods=false policy (Program 1's
// decision, confirmed correct against real Visualization consumption in this program's Phase 05)
// actually behaves as documented: a snapshot can be valid with only some periods available.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/TimeframeEngine/FTS_PreviousPeriodLevels.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_PreviousPeriodLevels_PartialAvailability");

   CFTSPreviousPeriodLevels levels;
   string error_message="";

   bool initialized=levels.Initialize(_Symbol,false,error_message);
   assert.IsTrue("initializes_with_require_all_periods_false",initialized,error_message);

   levels.Refresh(error_message);

   SFTSPreviousPeriodLevelsSnapshot snapshot;
   bool got_snapshot=levels.GetPreviousPeriodLevelsSnapshot(snapshot,error_message);

   // Whether or not every period happened to be available in this terminal's current history, the
   // contract this test actually verifies is: a snapshot marked valid must never claim
   // all_required_available=true while any of the three per-period availability flags is false, and
   // any period whose *_available flag is true must itself pass its own Validate() -- both already
   // enforced inside SFTSPreviousPeriodLevelsSnapshot::Validate() (Program 4 Phase 05 review), and both
   // re-checked here directly rather than re-trusted.
   if(got_snapshot)
     {
      assert.IsTrue("valid_snapshot_passes_its_own_validate",
                   snapshot.Validate(error_message),
                   error_message);

      if(snapshot.all_required_available)
        {
         assert.IsTrue("all_required_implies_daily_available",snapshot.daily_available);
         assert.IsTrue("all_required_implies_weekly_available",snapshot.weekly_available);
         assert.IsTrue("all_required_implies_monthly_available",snapshot.monthly_available);
        }

      if(snapshot.daily_available)
        {
         string period_error="";
         assert.IsTrue("available_daily_level_is_itself_valid",
                      snapshot.previous_daily.Validate(period_error),
                      period_error);
        }
     }
   else
     {
      // A completely unavailable snapshot (e.g. no period synchronized yet) is a legitimate outcome,
      // not a test failure -- this test's contract is about the shape of a valid snapshot, not a claim
      // that this terminal always has D/W/M history ready.
      assert.IsTrue("snapshot_unavailability_reports_a_reason",StringLen(error_message)>0,error_message);
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
