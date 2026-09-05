#property strict
#property script_show_confirm false

// Program 13, Phase 05 — duplicate-approval / stale-plan audit.
// Acceptance criterion: "Re-submission of an already-approved plan is rejected."
//
// Tests CFTSRiskDuplicateApprovalGuard::HasDuplicateApproval() (the "same plan cannot be approved
// twice" mechanism) and FTSIsUsableRiskApproval() (the "stale plan identities are rejected"
// mechanism used by the coordinator's own approval-query accessors) directly, in isolation --
// both are self-contained (no live engine dependency), matching the "engine-isolated fixture"
// pattern established since Phase 02.
//
// CFTSRiskManagementEngine::ValidateAuthoritativeRiskRequest() (the immutable-request re-submission
// guard) is a *private* coordinator method reachable only through the full Evaluate() pipeline,
// which requires a live CFTSRuntimeContext -- confirmed infeasible to wire for an isolated unit test,
// matching this engagement's established coordinator-level testing constraint (the same class of
// limitation documented throughout Program 9 for OrderBlock's full-coordinator paths). Its exact
// re-submission/expiry logic was directly re-read this phase and is reported as Correct by Static
// Trace rather than independently executed.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimal decision fixture for the duplicate-approval guard.
//| Only the fields FTSRiskIsActiveApproval()/HasDuplicateApproval()
//| actually read are populated meaningfully.
//+------------------------------------------------------------------+
void BuildGuardDecision(
   const ulong candidate_id,
   const bool  approved,
   const bool  rejected,
   const bool  vetoed,
   const bool  consumed,
   SFTSRiskEngineDecision &decision)
  {
   decision.Reset();
   decision.decision_id    = candidate_id+1000;
   decision.candidate_id   = candidate_id;
   decision.symbol         = "EURUSD";
   decision.timeframe      = PERIOD_H1;
   decision.entry_direction = FTS_ENTRY_BUY;
   decision.evaluation_time = TimeCurrent();
   decision.candidate_time  = TimeCurrent()-100;
   decision.approved        = approved;
   decision.rejected        = rejected;
   decision.vetoed          = vetoed;
   decision.consumed        = consumed;
   decision.executable_by_risk = approved && !consumed;
   decision.summary         = "guard test fixture";
   decision.valid           = true;

   if(approved)
     {
      decision.decision = FTS_RISK_DECISION_APPROVED;
      decision.state    = consumed ? FTS_RISK_DECISION_STATE_CONSUMED : FTS_RISK_DECISION_STATE_APPROVED;
     }
   else if(vetoed)
     {
      decision.decision = FTS_RISK_DECISION_VETOED;
      decision.state    = FTS_RISK_DECISION_STATE_VETOED;
      decision.hard_veto_count = 1;
     }
   else if(rejected)
     {
      decision.decision = FTS_RISK_DECISION_REJECTED;
      decision.state    = FTS_RISK_DECISION_STATE_REJECTED;
      decision.rejection_count = 1;
     }
  }

//+------------------------------------------------------------------+
//| Build a decision that fully satisfies SFTSRiskEngineDecision::IsApproved(),
//| for the stale-plan (FTSIsUsableRiskApproval) tests.
//+------------------------------------------------------------------+
void BuildFullyApprovedDecision(
   const ulong    candidate_id,
   const datetime expiration_time,
   SFTSRiskEngineDecision &decision)
  {
   decision.Reset();
   decision.decision_id    = candidate_id+1000;
   decision.candidate_id   = candidate_id;
   decision.symbol         = "EURUSD";
   decision.timeframe      = PERIOD_H1;
   decision.entry_direction = FTS_ENTRY_BUY;
   decision.decision        = FTS_RISK_DECISION_APPROVED;
   decision.state           = FTS_RISK_DECISION_STATE_APPROVED;
   decision.evaluation_time = TimeCurrent()-50;
   decision.candidate_time  = TimeCurrent()-100;
   decision.expiration_time = expiration_time;
   decision.entry_price     = 1.10000;
   decision.stop_loss_price = 1.09500;
   decision.minimum_risk_reward = 1.5;
   decision.rejection_count = 0;
   decision.hard_veto_count = 0;
   decision.candidate_valid = true;
   decision.candidate_risk_eligible = true;
   decision.approved        = true;
   decision.rejected        = false;
   decision.vetoed          = false;
   decision.executable_by_risk = true;
   decision.consumed        = false;
   decision.summary         = "fully approved fixture";
   decision.valid           = true;

   decision.position_size.Reset();
   decision.position_size.valid        = true;
   decision.position_size.volume_valid = true;
   decision.position_size.normalized_volume = 0.10;
   decision.position_size.monetary_risk     = 100.0;
   decision.position_size.risk_per_lot      = 1000.0;
   decision.position_size.stop_distance_price  = 0.0050;
   decision.position_size.stop_distance_points = 50.0;
   decision.position_size.broker_minimum_volume = 0.01;
   decision.position_size.broker_maximum_volume = 100.0;
   decision.position_size.broker_volume_step    = 0.01;

   decision.margin_result.Reset();
   decision.margin_result.valid = true;
   decision.margin_result.sufficient_margin = true;
   decision.margin_result.required_margin = 30.0;
   decision.margin_result.free_margin_before = 9000.0;
   decision.margin_result.free_margin_after  = 8970.0;

   decision.loss_limit_result.Reset();
   decision.loss_limit_result.valid = true;
   decision.loss_limit_result.daily_loss_passed = true;
   decision.loss_limit_result.drawdown_passed   = true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Risk_DuplicateApprovalStalePlan_Phase05");
   string err="";

   //=====================================================================
   // Group 1: CFTSRiskDuplicateApprovalGuard -- "the same plan cannot be
   // approved twice."
   //=====================================================================
   CFTSRiskDuplicateApprovalGuard guard;
   guard.Initialize(err);

   // Scenario A: single active approval for candidate 100 -> duplicate detected.
   {
      SFTSRiskEngineDecision history[1];
      BuildGuardDecision(100,true,false,false,false,history[0]);
      int duplicate_index=-1;
      bool has_dup = guard.HasDuplicateApproval(100,history,1,duplicate_index,err);
      assert.IsTrue("active_approval_detected_as_duplicate",has_dup,err);
      assert.AreEqualInt("active_approval_duplicate_index_correct",0,duplicate_index);
   }

   // Scenario B: single CONSUMED approval for candidate 100 -> NOT a duplicate (already executed;
   // the guard's purpose is to prevent double-execution of a not-yet-consumed approval).
   {
      SFTSRiskEngineDecision history[1];
      BuildGuardDecision(100,true,false,false,true,history[0]); // approved=true, consumed=true
      int duplicate_index=-1;
      bool has_dup = guard.HasDuplicateApproval(100,history,1,duplicate_index,err);
      assert.IsFalse("consumed_approval_not_a_duplicate",has_dup);
   }

   // Scenario C: single REJECTED decision for candidate 100 -> not a duplicate.
   {
      SFTSRiskEngineDecision history[1];
      BuildGuardDecision(100,false,true,false,false,history[0]);
      int duplicate_index=-1;
      bool has_dup = guard.HasDuplicateApproval(100,history,1,duplicate_index,err);
      assert.IsFalse("rejected_decision_not_a_duplicate",has_dup);
   }

   // Scenario D: single VETOED decision for candidate 100 -> not a duplicate.
   {
      SFTSRiskEngineDecision history[1];
      BuildGuardDecision(100,false,false,true,false,history[0]);
      int duplicate_index=-1;
      bool has_dup = guard.HasDuplicateApproval(100,history,1,duplicate_index,err);
      assert.IsFalse("vetoed_decision_not_a_duplicate",has_dup);
   }

   // Scenario E: active approval exists, but for a DIFFERENT candidate_id -> no match.
   {
      SFTSRiskEngineDecision history[1];
      BuildGuardDecision(200,true,false,false,false,history[0]);
      int duplicate_index=-1;
      bool has_dup = guard.HasDuplicateApproval(100,history,1,duplicate_index,err);
      assert.IsFalse("mismatched_candidate_id_not_a_duplicate",has_dup);
   }

   // Scenario F: history has an OLDER rejected entry for candidate 100, then a NEWER active
   // approval for the same candidate_id -- newest-first scan must find the active one.
   {
      SFTSRiskEngineDecision history[2];
      BuildGuardDecision(100,false,true,false,false,history[0]); // older: rejected
      BuildGuardDecision(100,true,false,false,false,history[1]); // newer: active approval
      int duplicate_index=-1;
      bool has_dup = guard.HasDuplicateApproval(100,history,2,duplicate_index,err);
      assert.IsTrue("multi_entry_scan_finds_active_approval",has_dup,err);
      assert.AreEqualInt("multi_entry_scan_finds_newest_matching_index",1,duplicate_index);
   }

   // Scenario G: invalid candidate_id (0) is rejected by the guard's own input validation.
   {
      SFTSRiskEngineDecision history[1];
      BuildGuardDecision(100,true,false,false,false,history[0]);
      int duplicate_index=-1;
      bool result = guard.HasDuplicateApproval(0,history,1,duplicate_index,err);
      assert.IsFalse("zero_candidate_id_rejected",result);
      assert.IsTrue("zero_candidate_id_produces_error_message",StringLen(err)>0);
   }

   //=====================================================================
   // Group 2: FTSIsUsableRiskApproval -- "stale plan identities are rejected."
   //=====================================================================
   const datetime now = TimeCurrent();

   // Scenario A: approved, never expires (expiration_time=0) -> usable.
   {
      SFTSRiskEngineDecision decision;
      BuildFullyApprovedDecision(300,0,decision);
      assert.IsTrue("never_expires_decision_is_approved",decision.IsApproved());
      bool usable = FTSIsUsableRiskApproval(decision,now);
      assert.IsTrue("never_expires_decision_is_usable",usable);
   }

   // Scenario B: approved, but expiration_time is in the PAST -> stale, rejected.
   {
      SFTSRiskEngineDecision decision;
      BuildFullyApprovedDecision(300,now-100,decision);
      assert.IsTrue("expired_decision_is_still_marked_approved",decision.IsApproved());
      bool usable = FTSIsUsableRiskApproval(decision,now);
      assert.IsFalse("stale_expired_decision_is_not_usable",usable);
   }

   // Scenario C: approved, expiration_time is in the FUTURE -> still usable.
   {
      SFTSRiskEngineDecision decision;
      BuildFullyApprovedDecision(300,now+100000,decision);
      bool usable = FTSIsUsableRiskApproval(decision,now);
      assert.IsTrue("future_expiry_decision_is_usable",usable,decision.error_message);
   }

   // Scenario D: NOT approved (e.g. rejected) -> never usable regardless of expiration.
   {
      SFTSRiskEngineDecision decision;
      BuildFullyApprovedDecision(300,now+100000,decision);
      decision.approved = false;
      decision.rejected  = true;
      bool usable = FTSIsUsableRiskApproval(decision,now);
      assert.IsFalse("not_approved_decision_never_usable",usable);
   }

   // Scenario E: invalid reference time -> defensively rejected.
   {
      SFTSRiskEngineDecision decision;
      BuildFullyApprovedDecision(300,0,decision);
      bool usable = FTSIsUsableRiskApproval(decision,0);
      assert.IsFalse("invalid_reference_time_rejected",usable);
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
