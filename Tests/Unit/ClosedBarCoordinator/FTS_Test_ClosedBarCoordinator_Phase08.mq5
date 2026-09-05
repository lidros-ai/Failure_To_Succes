#property strict
#property script_show_confirm false

// Program 17, Phase 08 -- cross-file idempotency audit. Acceptance criterion
// (PGM-17-cross-engine-transaction-integrity.md): "Repeated cycle execution produces identical state."
// Certification requirement: "Regression comparison."
//
// The roadmap's own Phase 08 objective names the scenario verbatim: "verify re-running the same
// closed-bar/transaction cycle never double-applies across this whole cluster." Rather than re-deriving
// evidence Phases 02/03/06 already gathered by real execution (gate-commit duplicate-rejection,
// binding-coordinator dedup-registry-append, orphan-incident duplicate-suppression -- all cited below),
// this phase builds one new, direct regression-comparison test against
// CFTSClosedBarCoordinator (Core/FTS_ClosedBarCoordinator.mqh) -- the one file in this 26-file cluster
// whose entire purpose is exactly this acceptance criterion's literal subject matter, and whose API
// (Observe/BeginAttempt/CommitSuccess/CommitFailure) is self-contained (no cross-referenced trade-plan
// struct family), making a precise counter-based regression comparison practical.
//
// The proof pattern: snapshot the coordinator's own internal counters (committed_bars,
// duplicates_suppressed, failed_attempts, retries_started) immediately after a bar's cycle completes,
// then re-run the *same* closed-bar observation a second time and prove: (a) it is classified as a
// duplicate (ALREADY_COMMITTED/ALREADY_PENDING, never re-accepted), (b) duplicates_suppressed increases,
// and (c) committed_bars -- the one counter that would reveal a double-application -- does NOT change.
// This is a true "before vs after redundant re-run" regression comparison, not just a single assertion.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_ClosedBarCoordinator.mqh>

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_ClosedBarCoordinator_Phase08");
   string err="";

   CFTSClosedBarCoordinator coordinator;
   SFTSClosedBarCoordinatorConfig config;
   config.SetDefaults();

   bool configured=coordinator.Configure(config,err);
   assert.IsTrue("coordinator_configures",configured,err);

   const datetime bar_1=D'2026.01.05 00:00:00';
   const datetime bar_2=D'2026.01.05 01:00:00';

   //=====================================================================
   // Part A -- a duplicate observation of a still-PENDING bar (the callback
   // fires twice for the same bar close before processing has completed)
   // is suppressed, not re-accepted, and does not disturb the pending state.
   //=====================================================================
   ENUM_FTS_CLOSED_BAR_OBSERVATION observation;
   SFTSOperationResult op_result;

   bool observe1_ok=coordinator.Observe(bar_1,observation,op_result,err);
   assert.IsTrue("observe_bar1_first_time_succeeds",observe1_ok,err);
   assert.AreEqualInt("observe_bar1_first_time_accepted",
                      (int)FTS_CLOSED_BAR_OBSERVATION_ACCEPTED,(int)observation,
                      "The first observation of a new bar must be classified ACCEPTED.");

   ENUM_FTS_CLOSED_BAR_OBSERVATION duplicate_pending_observation;
   coordinator.Observe(bar_1,duplicate_pending_observation,op_result,err);
   assert.AreEqualInt("duplicate_pending_observation_suppressed",
                      (int)FTS_CLOSED_BAR_OBSERVATION_ALREADY_PENDING,(int)duplicate_pending_observation,
                      "Re-observing the same still-pending bar must be classified ALREADY_PENDING, not re-accepted.");

   SFTSClosedBarCoordinatorSnapshot after_duplicate_pending;
   coordinator.Snapshot(after_duplicate_pending,err);
   assert.AreEqualInt("duplicate_pending_did_not_change_pending_bar",
                      (int)bar_1,(int)after_duplicate_pending.pending_bar_time,
                      "The duplicate pending observation must not alter which bar is pending.");
   assert.AreEqualInt("duplicate_pending_incremented_suppressed_counter",
                      1,(int)after_duplicate_pending.duplicates_suppressed,
                      "The duplicate pending observation must increment duplicates_suppressed exactly once.");

   //=====================================================================
   // Part B -- process and commit bar_1 once; capture the post-commit
   // counters as the regression baseline.
   //=====================================================================
   datetime attempted_bar_time;
   bool begin_ok=coordinator.BeginAttempt(attempted_bar_time,op_result,err);
   assert.IsTrue("begin_attempt_bar1_succeeds",begin_ok,err);
   assert.AreEqualInt("begin_attempt_returns_pending_bar",
                      (int)bar_1,(int)attempted_bar_time,
                      "BeginAttempt must hand back the pending bar it started processing.");

   bool commit1_ok=coordinator.CommitSuccess(bar_1,op_result,err);
   assert.IsTrue("commit_success_bar1_succeeds",commit1_ok,err);

   SFTSClosedBarCoordinatorSnapshot baseline;
   coordinator.Snapshot(baseline,err);
   assert.AreEqualInt("baseline_committed_bars_is_one",1,(int)baseline.committed_bars,"Exactly one bar must be committed after a single successful cycle.");
   assert.IsFalse("baseline_not_pending",baseline.pending,"No bar should remain pending after a successful commit.");

   //=====================================================================
   // Part C -- THE REGRESSION COMPARISON. Re-observe the identical,
   // already-committed bar a second time (a duplicated closed-bar
   // callback firing after the cycle has already completed) and prove
   // the committed-bar count is byte-for-byte unchanged from baseline --
   // the one counter that would reveal a double-application.
   //=====================================================================
   ENUM_FTS_CLOSED_BAR_OBSERVATION duplicate_committed_observation;
   coordinator.Observe(bar_1,duplicate_committed_observation,op_result,err);
   assert.AreEqualInt("duplicate_committed_observation_suppressed",
                      (int)FTS_CLOSED_BAR_OBSERVATION_ALREADY_COMMITTED,(int)duplicate_committed_observation,
                      "Re-observing an already-committed bar must be classified ALREADY_COMMITTED, never re-accepted.");

   SFTSClosedBarCoordinatorSnapshot after_duplicate_committed;
   coordinator.Snapshot(after_duplicate_committed,err);
   assert.AreEqualInt("regression_committed_bars_unchanged_after_duplicate_replay",
                      (int)baseline.committed_bars,(int)after_duplicate_committed.committed_bars,
                      "REGRESSION: committed_bars must be identical before and after replaying an already-committed bar -- any increase would mean the cycle double-applied.");
   assert.IsFalse("regression_no_pending_bar_created_by_duplicate_replay",
                 after_duplicate_committed.pending,
                 "Replaying an already-committed bar must not create a new pending cycle.");
   assert.AreEqualInt("regression_duplicates_suppressed_incremented_by_replay",
                      2,(int)after_duplicate_committed.duplicates_suppressed,
                      "duplicates_suppressed must increase by exactly one for the second-bar-1 replay (1 from Part A's pending-duplicate, 1 from this committed-duplicate).");

   //=====================================================================
   // Part D -- a failed attempt followed by a successful retry commits
   // exactly once, not once per attempt (the multi-attempt equivalent of
   // the same "never double-applies" guarantee).
   //=====================================================================
   ENUM_FTS_CLOSED_BAR_OBSERVATION observe_bar2_observation;
   coordinator.Observe(bar_2,observe_bar2_observation,op_result,err);
   assert.AreEqualInt("observe_bar2_accepted",
                      (int)FTS_CLOSED_BAR_OBSERVATION_ACCEPTED,(int)observe_bar2_observation,
                      "bar_2 (newer than the committed watermark) must be accepted as a new pending cycle.");

   datetime attempt1_bar_time;
   coordinator.BeginAttempt(attempt1_bar_time,op_result,err);

   bool fail1_ok=coordinator.CommitFailure(bar_2,5001,"phase08_test_simulated_failure",op_result,err);
   assert.IsTrue("commit_failure_bar2_processes_without_internal_error",fail1_ok,err);

   SFTSClosedBarCoordinatorSnapshot after_failure;
   coordinator.Snapshot(after_failure,err);
   assert.AreEqualInt("committed_bars_unchanged_after_failure",
                      (int)baseline.committed_bars,(int)after_failure.committed_bars,
                      "A failed attempt must never increment committed_bars.");
   assert.IsTrue("retry_due_after_failure",after_failure.retry_due,"A failed attempt within retry capacity must leave the bar pending for retry.");
   assert.AreEqualInt("pending_bar_still_bar2_after_failure",
                      (int)bar_2,(int)after_failure.pending_bar_time,
                      "The failed bar must remain the pending bar, not be dropped or replaced.");

   datetime attempt2_bar_time;
   coordinator.BeginAttempt(attempt2_bar_time,op_result,err);
   assert.AreEqualInt("retry_attempt_returns_same_bar",
                      (int)bar_2,(int)attempt2_bar_time,
                      "The retry attempt must process the same bar_2, not a different one.");

   bool commit2_ok=coordinator.CommitSuccess(bar_2,op_result,err);
   assert.IsTrue("commit_success_bar2_after_retry_succeeds",commit2_ok,err);

   SFTSClosedBarCoordinatorSnapshot after_bar2_commit;
   coordinator.Snapshot(after_bar2_commit,err);
   assert.AreEqualInt("committed_bars_exactly_two_after_retry_success",
                      2,(int)after_bar2_commit.committed_bars,
                      "REGRESSION: after one failed attempt and one successful retry, bar_2 must be committed exactly once (total 2 with bar_1), not twice.");
   assert.AreEqualInt("retries_started_counted_exactly_once",
                      1,(int)after_bar2_commit.retries_started,
                      "Exactly one retry must be recorded for bar_2's single failed-then-succeeded cycle.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
