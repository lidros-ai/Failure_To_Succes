#property strict
#property script_show_confirm false

// Program 12, Phase 06 -- freshness/mixed-cycle audit for FTSValidateEntryConfirmationEvidence().
//
// Phase 03 already proved the OB-vs-context "mixed analysis-cycle provenance" cross-check
// (order_block_analysis_cycle_id/snapshot_generation must equal context_analysis_cycle_id/
// snapshot_generation) via FTS_Test_Entry_MixedCycleProvenanceValidation_Phase03.mq5. This phase
// covers what that one did not: every individual STALENESS condition the same validator function
// checks (Entry/FTS_EntryEngine.mqh lines 2353-2513), plus a new asymmetry discovered this phase in
// the mixed-cycle coverage itself (Scenario N).
//
// DISCOVERY THIS PHASE (Scenario N, see Phase06-FreshnessMixedCycleAudit-Report.md for full detail):
// the validator cross-checks order_block_analysis_cycle_id/snapshot_generation against
// context_analysis_cycle_id/snapshot_generation (lines 2459-2467, proven in Phase 03), but never
// cross-checks fvg_snapshot_generation against either of them, even though FVG provenance is
// separately validated for non-zero/non-empty/current/committed/valid (lines 2469-2480). This is not
// reachable via the real production adapter (CFTSEntryConfirmationAdapter::BuildEvidence() sources
// ALL FVG fields from the same confirmation.context_evidence object that also supplies
// context_analysis_cycle_id/snapshot_generation, so they can never actually diverge in practice) --
// but the VALIDATOR itself does not defend this invariant, relying entirely on the adapter's own
// sourcing discipline, the same "no internal guard, caller-discipline-only" pattern Phase 02 found in
// CFTSEntryCandidateBuilder::RefreshExpiration().

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>

//+------------------------------------------------------------------+
//| Build a fully-valid SFTSEntryConfirmationEvidence, including a   |
//| non-terminal selected FVG (active_fvg_count=1), so every         |
//| individual field can be independently broken by the caller.      |
//+------------------------------------------------------------------+
void BuildValidEvidence(
   const datetime                  now,
   const ENUM_FTS_CONFIRMATION_DIRECTION direction,
   SFTSEntryConfirmationEvidence   &evidence)
  {
   evidence.Reset();
   evidence.confirmation_id                 = 1;
   evidence.confirmation_direction          = direction;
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
   evidence.order_block_committed           = true;
   evidence.order_block_terminal            = false;
   evidence.order_block_consumed            = false;

   evidence.context_analysis_cycle_id       = 42;
   evidence.context_snapshot_generation     = 7;
   evidence.context_closed_bar_time         = now-600;
   evidence.context_fingerprint             = "ctxfp";
   evidence.context_committed               = true;
   evidence.context_current                 = true;

   evidence.fvg_snapshot_id                 = 1;
   evidence.fvg_snapshot_generation         = 7;
   evidence.fvg_snapshot_fingerprint        = "fvgfp";
   evidence.fvg_generated_time              = now-550;
   evidence.fvg_snapshot_committed          = true;
   evidence.fvg_snapshot_current            = true;
   evidence.fvg_snapshot_valid              = true;

   evidence.active_fvg_count                = 1;
   evidence.selected_fvg_id                 = 1;
   evidence.selected_fvg_fingerprint        = "selfvgfp";
   evidence.selected_fvg_state              = FTS_FVG_STATE_ACTIVE;
   evidence.selected_fvg_active             = true;
   evidence.selected_fvg_invalidated        = false;
   evidence.selected_fvg_direction          = direction==FTS_CONFIRMATION_BUY ? FTS_FVG_BULLISH : FTS_FVG_BEARISH;

   evidence.dealing_range_available         = false;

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

   CFTSTestAssert assert("FTS_Test_Entry_FreshnessMixedCycle_Phase06");

   const datetime now = TimeCurrent();

   //=====================================================================
   // Scenario A: fully-valid baseline (with an active selected FVG) passes.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_a_baseline_passes",ok,err);
   }

   //=====================================================================
   // Scenario B: Order Block terminal -- stale, must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.order_block_terminal = true;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_b_terminal_order_block_rejected",!ok,"terminal Order Block was not rejected");
   }

   //=====================================================================
   // Scenario C: Order Block already consumed -- stale, must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.order_block_consumed = true;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_c_consumed_order_block_rejected",!ok,"consumed Order Block was not rejected");
   }

   //=====================================================================
   // Scenario D: Order Block not committed -- provisional, must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.order_block_committed = false;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_d_uncommitted_order_block_rejected",!ok,"uncommitted Order Block was not rejected");
   }

   //=====================================================================
   // Scenario E: context not current -- stale snapshot, must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.context_current = false;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_e_stale_context_rejected",!ok,"non-current context was not rejected");
   }

   //=====================================================================
   // Scenario F: context not committed -- provisional, must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.context_committed = false;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_f_uncommitted_context_rejected",!ok,"uncommitted context was not rejected");
   }

   //=====================================================================
   // Scenario G: FVG snapshot not current -- stale, must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.fvg_snapshot_current = false;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_g_stale_fvg_snapshot_rejected",!ok,"non-current FVG snapshot was not rejected");
   }

   //=====================================================================
   // Scenario H: FVG snapshot not valid -- must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.fvg_snapshot_valid = false;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_h_invalid_fvg_snapshot_rejected",!ok,"invalid FVG snapshot was not rejected");
   }

   //=====================================================================
   // Scenario I: FVG snapshot not committed -- provisional, must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.fvg_snapshot_committed = false;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_i_uncommitted_fvg_snapshot_rejected",!ok,"uncommitted FVG snapshot was not rejected");
   }

   //=====================================================================
   // Scenario J: selected FVG in a terminal state (FILLED) while
   // active_fvg_count>0 -- must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.selected_fvg_state = FTS_FVG_STATE_FILLED;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_j_terminal_selected_fvg_rejected",!ok,
                    "a FILLED selected FVG was not rejected");
   }

   //=====================================================================
   // Scenario K: selected FVG marked invalidated -- must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.selected_fvg_invalidated = true;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_k_invalidated_selected_fvg_rejected",!ok,
                    "an invalidated selected FVG was not rejected");
   }

   //=====================================================================
   // Scenario L: selected FVG not active -- must be rejected.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.selected_fvg_active = false;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_l_inactive_selected_fvg_rejected",!ok,
                    "an inactive selected FVG was not rejected");
   }

   //=====================================================================
   // Scenario M: BUY direction with a bearish selected FVG -- directional
   // conflict, must be rejected (and the mirrored SELL case).
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.selected_fvg_direction = FTS_FVG_BEARISH;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_m1_buy_with_bearish_fvg_rejected",!ok,
                    "BUY evidence with a bearish selected FVG was not rejected");
   }
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_SELL,evidence);
      evidence.selected_fvg_direction = FTS_FVG_BULLISH;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_m2_sell_with_bullish_fvg_rejected",!ok,
                    "SELL evidence with a bullish selected FVG was not rejected");
   }

   //=====================================================================
   // Scenario N (the discovery-item proof): fvg_snapshot_generation
   // mismatched from context_snapshot_generation, with order_block/context
   // still correctly matched to each other. The validator's mixed-cycle
   // guard (lines 2459-2467) only compares order_block against context --
   // it does not independently compare fvg_snapshot_generation against
   // either. This evidence record is therefore, at the validator level
   // alone, ACCEPTED despite genuinely mixed FVG/context provenance.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.fvg_snapshot_generation = evidence.context_snapshot_generation+1;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_n_fvg_context_cycle_mismatch_not_caught_by_validator",ok,
                    "expected the validator's mixed-cycle guard to NOT cover fvg_snapshot_generation "+
                    "(only order_block vs context), proving the asymmetry -- but this mismatched "+
                    "evidence was rejected: "+err);
   }

   //=====================================================================
   // Scenario O: regression guard -- the already-proven OB-vs-context
   // mixed-cycle guard (Phase 03) is unaffected by this phase's additions.
   //=====================================================================
   {
      SFTSEntryConfirmationEvidence evidence;
      BuildValidEvidence(now,FTS_CONFIRMATION_BUY,evidence);
      evidence.order_block_analysis_cycle_id = evidence.context_analysis_cycle_id+1;

      string err="";
      bool ok = FTSValidateEntryConfirmationEvidence(evidence,err);
      assert.IsTrue("scenario_o_ob_context_mismatch_still_rejected",!ok,
                    "the Phase 03 OB-vs-context mixed-cycle guard regressed");
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
