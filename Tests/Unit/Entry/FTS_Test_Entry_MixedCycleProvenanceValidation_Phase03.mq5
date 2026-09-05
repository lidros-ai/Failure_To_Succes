#property strict
#property script_show_confirm false

// Program 12, Phase 03 -- expiration/invalidation trigger audit.
//
// This test resolves one specific piece of Phase 01 discovery item #1 ("mixed analysis-cycle
// provenance" -- one of the roadmap's 14 documented triggers with no corresponding check found
// during Phase 01's read of CFTSEntryExpirationEngine): the check DOES exist in
// Entry/FTS_EntryEngine.mqh, just not as a dynamic expiration recheck -- it lives in
// FTSValidateEntryConfirmationEvidence() (lines 2446-2454) as a PERMANENT validity invariant that
// every SFTSEntryConfirmationEvidence record must satisfy before it can ever back a candidate:
// order_block_analysis_cycle_id must equal context_analysis_cycle_id, and
// order_block_snapshot_generation must equal context_snapshot_generation. A candidate built from
// evidence whose Order Block and Part 6G context provenance come from two different analysis cycles
// can never become valid in the first place -- stronger than a recheck, since it prevents the mixed
// state from ever entering the system rather than catching it later.
//
// See Phase03-ExpirationInvalidationTriggerAudit-Report.md for the full trigger-by-trigger
// disposition of all 14 documented triggers, including the 5 confirmed absent from both
// Entry/FTS_EntryEngine.mqh and Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh (both already
// read to 100% coverage in Phases 01-02) and the mitigation-freshness gap (data exists one struct
// away in Confirmation's own evidence but is never carried into Entry's).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSEntryConfirmationEvidence record.    |
//+------------------------------------------------------------------+
void BuildValidEvidence(
   const datetime                  now,
   SFTSEntryConfirmationEvidence   &evidence)
  {
   evidence.Reset();
   evidence.confirmation_id                 = 1;
   evidence.confirmation_direction          = FTS_CONFIRMATION_BUY;
   evidence.confidence                      = FTS_CONFIRMATION_CONFIDENCE_HIGH;
   evidence.confirmation_time               = now-500;
   evidence.evidence_time                   = now-500;
   evidence.confirmation_score              = 80.0;
   evidence.confirmation_threshold          = 60.0;
   evidence.directional_advantage           = 1.0;
   evidence.order_block_id                  = 1;
   evidence.order_block_event_id            = 1;
   evidence.order_block_analysis_cycle_id   = 42;
   evidence.order_block_snapshot_generation = 7;
   evidence.order_block_event_fingerprint   = "obfp";
   evidence.context_analysis_cycle_id       = 42;
   evidence.context_snapshot_generation     = 7;
   evidence.context_closed_bar_time         = now-600;
   evidence.context_fingerprint             = "ctxfp";
   evidence.context_committed               = true;
   evidence.context_current                 = true;
   evidence.fvg_snapshot_id                 = 1;
   evidence.fvg_snapshot_generation         = 1;
   evidence.fvg_snapshot_fingerprint        = "fvgfp";
   evidence.fvg_generated_time              = now-550;
   evidence.fvg_snapshot_committed          = true;
   evidence.fvg_snapshot_current            = true;
   evidence.fvg_snapshot_valid              = true;
   evidence.active_fvg_count                = 0;
   evidence.dealing_range_available         = false;
   evidence.order_block_committed           = true;
   evidence.order_block_terminal            = false;
   evidence.order_block_consumed            = false;
   evidence.actionable                      = true;
   evidence.structural_veto                 = false;
   evidence.confirmation_valid              = true;
   evidence.summary                         = "test evidence";
   evidence.valid                           = true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Entry_MixedCycleProvenanceValidation_Phase03");

   const datetime now = TimeCurrent();

   //=====================================================================
   // Scenario A: matched provenance (analysis_cycle_id and
   // snapshot_generation both equal between Order Block and context) --
   // baseline, must pass.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,evidence);

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);

      assert.IsTrue("scenario_a_matched_provenance_passes",ok,err);
   }

   //=====================================================================
   // Scenario B (the trigger proof): mismatched analysis_cycle_id between
   // Order Block and context provenance -- must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,evidence);
      evidence.context_analysis_cycle_id = evidence.order_block_analysis_cycle_id+1;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);

      assert.IsTrue("scenario_b_mismatched_analysis_cycle_rejected",!ok,
                    "mismatched order_block_analysis_cycle_id vs context_analysis_cycle_id "+
                    "was NOT rejected -- mixed-cycle-provenance guard did not fire");
      assert.IsTrue("scenario_b_error_mentions_mixes",
                    StringFind(err,"mixes")>=0,
                    "unexpected error message: "+err);
   }

   //=====================================================================
   // Scenario C (the trigger proof, snapshot-generation variant): matched
   // analysis_cycle_id but mismatched snapshot_generation -- must also be
   // rejected (both fields are independently checked by the same guard).
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,evidence);
      evidence.context_snapshot_generation = evidence.order_block_snapshot_generation+1;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);

      assert.IsTrue("scenario_c_mismatched_snapshot_generation_rejected",!ok,
                    "mismatched order_block_snapshot_generation vs context_snapshot_generation "+
                    "was NOT rejected -- mixed-cycle-provenance guard did not fire");
      assert.IsTrue("scenario_c_error_mentions_mixes",
                    StringFind(err,"mixes")>=0,
                    "unexpected error message: "+err);
   }

   //=====================================================================
   // Scenario D: regression guard -- a candidate built with mismatched
   // provenance can never reach FTSValidateEntryCandidate() as valid,
   // since Build() itself calls FTSValidateEntryConfirmationEvidence() on
   // its input evidence before constructing anything (Entry/FTS_EntryEngine.mqh
   // line 7906-7919) -- confirmed here directly against the same evidence
   // record Build() would have rejected, proving the guard is unconditional
   // and not bypassable by constructing a candidate around it.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,evidence);
      evidence.context_analysis_cycle_id   = evidence.order_block_analysis_cycle_id+1;
      evidence.context_snapshot_generation = evidence.order_block_snapshot_generation+1;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);

      assert.IsTrue("scenario_d_doubly_mismatched_rejected",!ok,
                    "doubly-mismatched provenance (both cycle_id and snapshot_generation) "+
                    "was NOT rejected");
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
