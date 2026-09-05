#property strict
#property script_show_confirm false

// Program 11, Phase 07 — freshness/mixed-cycle audit.
// Acceptance criterion: "A constructed stale-snapshot scenario is correctly rejected."
// Method: real, direct-execution test of FTSConfirmationEvidenceIsStale() (the free predicate every
// one of the 4 evidence-building adapters calls before accepting event-based evidence) plus
// SFTSConfirmationContextEvidence::Validate()'s own current=false rejection, complementing the
// dealing-range/FVG-direction context checks already covered by Phase 03's Tests F-I. See
// docs/confirmation-certification/Phase07-FreshnessMixedCycleAudit-Report.md for the full code-path
// trace of where each of these plugs into the four adapters and the coordinator's own
// Evaluate.ContextFreshness/Evaluate.ContextOwnership checks.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Confirmation_FreshnessMixedCycle_Phase07");

   SFTSConfirmationEngineConfig default_config;
   default_config.SetDefaults();
   // Defaults exercised: reject_stale_evidence=true, maximum_evidence_age_bars=20.

   //=====================================================================
   // TEST P -- FTSConfirmationEvidenceIsStale(): fresh evidence (age at
   // or below the maximum) is not stale.
   //=====================================================================
   {
      bool stale_at_max = FTSConfirmationEvidenceIsStale(default_config.maximum_evidence_age_bars,default_config);
      assert.IsFalse("P_fresh_at_exact_maximum_not_stale",stale_at_max);

      bool stale_below_max = FTSConfirmationEvidenceIsStale(default_config.maximum_evidence_age_bars-1,default_config);
      assert.IsFalse("P_fresh_below_maximum_not_stale",stale_below_max);
   }

   //=====================================================================
   // TEST Q -- FTSConfirmationEvidenceIsStale(): evidence older than the
   // maximum IS stale, when reject_stale_evidence is enabled (default).
   //=====================================================================
   {
      bool stale = FTSConfirmationEvidenceIsStale(default_config.maximum_evidence_age_bars+1,default_config);
      assert.IsTrue("Q_evidence_beyond_maximum_is_stale",stale);
   }

   //=====================================================================
   // TEST R -- FTSConfirmationEvidenceIsStale(): with reject_stale_evidence
   // disabled, even very old evidence is never flagged stale (the
   // predicate's own config-gating, mirroring every other veto-authority
   // toggle in this engine).
   //=====================================================================
   {
      SFTSConfirmationEngineConfig no_reject_config;
      no_reject_config.SetDefaults();
      no_reject_config.reject_stale_evidence=false;

      bool stale = FTSConfirmationEvidenceIsStale(no_reject_config.maximum_evidence_age_bars*10,no_reject_config);
      assert.IsFalse("R_stale_check_disabled_never_flags",stale);
   }

   //=====================================================================
   // TEST S -- SFTSConfirmationContextEvidence::Validate(): a context
   // explicitly marked not-current (representing a snapshot that is no
   // longer the live closed-bar snapshot for this symbol/timeframe) is
   // correctly rejected, independent of every other field being valid.
   //=====================================================================
   {
      SFTSConfirmationContextEvidence context;
      context.Reset();
      context.analysis_cycle_id=1; context.snapshot_generation=1;
      context.closed_bar_time=TimeCurrent(); context.evidence_time=TimeCurrent();
      context.symbol=_Symbol; context.timeframe=PERIOD_H1; context.context_fingerprint="ctxfp-1";
      context.fvg_snapshot_id=1; context.fvg_snapshot_generation=1; context.fvg_snapshot_fingerprint="fvgfp-1";
      context.fvg_generated_time=TimeCurrent();
      context.fvg_snapshot_committed=true; context.fvg_snapshot_current=true; context.fvg_snapshot_valid=true;
      context.bullish_fvg_count=0; context.bearish_fvg_count=0; context.active_fvg_count=0;
      context.dealing_range_available=false;
      context.committed=true;
      context.current=false; // <-- the field under test
      context.valid=true;

      string context_error="";
      bool ok=context.Validate(context_error);
      assert.IsFalse("S_stale_context_current_false_rejected",ok);
      assert.IsTrue("S_stale_context_error_message_non_empty",StringLen(context_error)>0,context_error);
   }

   //=====================================================================
   // TEST T -- SFTSConfirmationContextEvidence::Validate(): the same
   // fixture with current=true (only that one field flipped) passes --
   // proves S's rejection is genuinely caused by the current flag, not an
   // unrelated fixture mistake (mirrors the Phase 04 harness sanity-check
   // pattern).
   //=====================================================================
   {
      SFTSConfirmationContextEvidence context;
      context.Reset();
      context.analysis_cycle_id=1; context.snapshot_generation=1;
      context.closed_bar_time=TimeCurrent(); context.evidence_time=TimeCurrent();
      context.symbol=_Symbol; context.timeframe=PERIOD_H1; context.context_fingerprint="ctxfp-1";
      context.fvg_snapshot_id=1; context.fvg_snapshot_generation=1; context.fvg_snapshot_fingerprint="fvgfp-1";
      context.fvg_generated_time=TimeCurrent();
      context.fvg_snapshot_committed=true; context.fvg_snapshot_current=true; context.fvg_snapshot_valid=true;
      context.bullish_fvg_count=0; context.bearish_fvg_count=0; context.active_fvg_count=0;
      context.dealing_range_available=false;
      context.committed=true;
      context.current=true; // only this field differs from Test S
      context.valid=true;

      string context_error="";
      bool ok=context.Validate(context_error);
      assert.IsTrue("T_fresh_context_current_true_accepted",ok,context_error);
   }

   //=====================================================================
   // TEST U -- SFTSConfirmationContextEvidence::Validate(): an FVG
   // snapshot explicitly marked not-current is also correctly rejected
   // (the FVG-snapshot-level freshness flag, distinct from the
   // context-level `current` flag tested in S).
   //=====================================================================
   {
      SFTSConfirmationContextEvidence context;
      context.Reset();
      context.analysis_cycle_id=1; context.snapshot_generation=1;
      context.closed_bar_time=TimeCurrent(); context.evidence_time=TimeCurrent();
      context.symbol=_Symbol; context.timeframe=PERIOD_H1; context.context_fingerprint="ctxfp-1";
      context.fvg_snapshot_id=1; context.fvg_snapshot_generation=1; context.fvg_snapshot_fingerprint="fvgfp-1";
      context.fvg_generated_time=TimeCurrent();
      context.fvg_snapshot_committed=true;
      context.fvg_snapshot_current=false; // <-- the field under test
      context.fvg_snapshot_valid=true;
      context.bullish_fvg_count=0; context.bearish_fvg_count=0; context.active_fvg_count=0;
      context.dealing_range_available=false;
      context.committed=true; context.current=true; context.valid=true;

      string context_error="";
      bool ok=context.Validate(context_error);
      assert.IsFalse("U_stale_fvg_snapshot_rejected",ok);
      assert.IsTrue("U_stale_fvg_snapshot_error_message_non_empty",StringLen(context_error)>0,context_error);
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
