#property strict
#property script_show_confirm false

// Program 3, Phase 05 — boundary-condition tests for Domain/FTS_Domain.mqh's canonical types.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Domain/FTS_Domain.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Domain_Validation");

   // SFTSTradeLevels: correctly-ordered BUY levels are valid.
   {
      SFTSTradeLevels levels;
      levels.Reset();
      levels.direction=FTS_DIRECTION_BUY;
      levels.entry_price=1.1000;
      levels.stop_loss=1.0950;
      levels.take_profit=1.1100;
      assert.IsTrue("buy_levels_correctly_ordered_are_valid",levels.IsValid());
      assert.AreEqualDouble("buy_reward_risk_ratio",2.0,levels.RewardRiskRatio(),1e-6);
   }

   // SFTSTradeLevels: inverted BUY levels (stop above entry) must be rejected.
   {
      SFTSTradeLevels levels;
      levels.Reset();
      levels.direction=FTS_DIRECTION_BUY;
      levels.entry_price=1.1000;
      levels.stop_loss=1.1050;
      levels.take_profit=1.1100;
      assert.IsFalse("buy_levels_with_stop_above_entry_rejected",levels.IsValid());
   }

   // SFTSTradeLevels: correctly-ordered SELL levels are valid.
   {
      SFTSTradeLevels levels;
      levels.Reset();
      levels.direction=FTS_DIRECTION_SELL;
      levels.entry_price=1.1000;
      levels.stop_loss=1.1050;
      levels.take_profit=1.0900;
      assert.IsTrue("sell_levels_correctly_ordered_are_valid",levels.IsValid());
   }

   // SFTSRiskDecision: APPROVED must have veto_reason NONE and positive volume/risk.
   {
      SFTSRiskDecision decision;
      decision.Reset();
      decision.decision=FTS_RISK_APPROVED;
      decision.veto_reason=FTS_RISK_VETO_NONE;
      decision.approved_risk_percent=1.0;
      decision.approved_volume=0.10;
      assert.IsTrue("approved_decision_with_volume_is_consistent",decision.IsConsistent());
      assert.IsTrue("approved_decision_reports_approved",decision.IsApproved());
   }

   // SFTSRiskDecision: APPROVED with zero volume must be rejected as inconsistent.
   {
      SFTSRiskDecision decision;
      decision.Reset();
      decision.decision=FTS_RISK_APPROVED;
      decision.veto_reason=FTS_RISK_VETO_NONE;
      decision.approved_risk_percent=1.0;
      decision.approved_volume=0.0;
      assert.IsFalse("approved_decision_with_zero_volume_is_inconsistent",decision.IsConsistent());
   }

   // SFTSRiskDecision: REJECTED must carry a real veto reason.
   {
      SFTSRiskDecision decision;
      decision.Reset();
      decision.decision=FTS_RISK_REJECTED;
      decision.veto_reason=FTS_RISK_VETO_NONE;
      assert.IsFalse("rejected_decision_without_veto_reason_is_inconsistent",decision.IsConsistent());
   }

   // SFTSScoreComponent / SFTSConfluenceScore: weighted aggregation is correct.
   {
      SFTSScoreComponent components[2];
      components[0].Reset();
      components[0].name="A";
      components[0].score=80.0;
      components[0].weight=1.0;
      components[0].required=true;
      components[0].passed=true;

      components[1].Reset();
      components[1].name="B";
      components[1].score=60.0;
      components[1].weight=1.0;
      components[1].required=false;
      components[1].passed=false;

      SFTSConfluenceScore confluence;
      bool calculated=confluence.Calculate(components);
      assert.IsTrue("confluence_calculation_succeeds",calculated);
      assert.AreEqualDouble("confluence_final_score_is_average",70.0,confluence.final_score,1e-6);
      assert.IsTrue("confluence_all_required_passed",confluence.AllRequiredConditionsPassed());
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
