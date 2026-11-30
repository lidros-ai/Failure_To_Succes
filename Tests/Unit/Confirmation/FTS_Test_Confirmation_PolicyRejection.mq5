#property strict
#property script_show_confirm false
#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Tests/Framework/FTS_ConfirmationScoringFixtures.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Confirmation_PolicyRejection");
   string err="";
   datetime now=TimeCurrent();
   SFTSConfirmationEngineConfig config; config.SetDefaults();
   CFTSConfirmationScoringEngine engine;
   assert.IsTrue("initialize",engine.Initialize(_Symbol,PERIOD_H1,config,err),err);
   SFTSConfirmationStructureEvidence structure; BuildMaxedStructure(now,false,structure);
   SFTSConfirmationLiquidityEvidence liquidity; BuildMaxedLiquidity(now,false,liquidity);
   SFTSConfirmationOrderBlockEvidence block; BuildMaxedOrderBlock(now,false,block);
   SFTSConfirmationTimeframeAlignment alignment; BuildMaxedTimeframeAlignment(false,alignment);
   SFTSConfirmationContextEvidence context; BuildValidContext(now,context);
   SFTSConfirmationScoringInput scoring_input;
   BuildScoringInput(now,structure,liquidity,block,alignment,context,scoring_input);
   SFTSConfirmationScoringOperationResult result;
   assert.IsTrue("fresh_evaluates",engine.Evaluate(scoring_input,result,err),err);
   assert.IsTrue("fresh_actionable",result.confirmation.IsActionable());
   ulong actionable_id=result.confirmation.confirmation_id;
   scoring_input.policy_rejection=FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE;
   scoring_input.policy_message="Required structure exceeds freshness limit";
   assert.IsTrue("stale_evaluates",engine.Evaluate(scoring_input,result,err),err);
   assert.IsTrue("stale_rejected_despite_high_score",result.confirmation.rejected);
   assert.IsFalse("stale_never_actionable",result.confirmation.IsActionable());
   assert.IsTrue("rejection_has_new_identity",result.confirmation.confirmation_id!=actionable_id);
   scoring_input.structure_supplied=false;
   scoring_input.liquidity_supplied=false;
   scoring_input.order_block_supplied=false;
   scoring_input.timeframe_alignment_supplied=false;
   scoring_input.context_evidence.analysis_cycle_id=2;
   scoring_input.context_evidence.snapshot_generation=2;
   scoring_input.context_evidence.context_fingerprint="current-rejection-cycle";
   assert.IsTrue("empty_evidence_rejection_evaluates",engine.Evaluate(scoring_input,result,err),err);
   assert.IsTrue("empty_evidence_rejected",result.confirmation.rejected);
   assert.IsTrue("rejected_result_is_valid",result.confirmation.valid);
   assert.IsFalse("old_structure_not_reused",result.confirmation.structure_evidence.valid);
   assert.IsTrue("stale_reason_retained",result.confirmation.rejections[result.confirmation.rejection_count-1].reason==FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE);
   assert.IsFalse("empty_evidence_not_actionable",result.confirmation.IsActionable());
   assert.IsTrue("current_context_retained",result.confirmation.context_evidence.analysis_cycle_id==2);
   ENUM_FTS_CONFIRMATION_REJECTION_REASON reasons[3];
   reasons[0]=FTS_CONFIRMATION_REJECTION_STRUCTURE_MISSING;
   reasons[1]=FTS_CONFIRMATION_REJECTION_LIQUIDITY_MISSING;
   reasons[2]=FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT;
   for(int i=0;i<3;i++)
     {
      scoring_input.policy_rejection=reasons[i];
      assert.IsTrue(StringFormat("missing_policy_%d_evaluates",i),engine.Evaluate(scoring_input,result,err),err);
      assert.IsTrue(StringFormat("missing_policy_%d_rejects",i),result.confirmation.rejected && !result.confirmation.IsActionable());
     }
   scoring_input.policy_rejection=FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE;
   scoring_input.context_evidence.valid=false;
   assert.IsFalse("invalid_context_remains_fault",engine.Evaluate(scoring_input,result,err));
   scoring_input.context_evidence=context;
   scoring_input.structure_supplied=true;
   scoring_input.structure.valid=false;
   assert.IsFalse("malformed_evidence_remains_fault",engine.Evaluate(scoring_input,result,err));
   scoring_input.structure_supplied=false;
   scoring_input.policy_rejection=FTS_CONFIRMATION_REJECTION_INTERNAL_ERROR;
   assert.IsFalse("internal_error_cannot_be_policy",engine.Evaluate(scoring_input,result,err));
   scoring_input.policy_rejection=FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE;
   scoring_input.policy_message="";
   assert.IsFalse("missing_diagnostic_is_fault",engine.Evaluate(scoring_input,result,err));
   assert.IsFalse("internal_error_not_whitelisted",FTSConfirmationIsPolicyRejection(FTS_CONFIRMATION_REJECTION_INTERNAL_ERROR));
   BuildScoringInput(now,structure,liquidity,block,alignment,context,scoring_input);
   scoring_input.context_evidence.active_fvg_count=1;
   scoring_input.context_evidence.bearish_fvg_count=1;
   scoring_input.context_evidence.selected_fvg_id=1;
   scoring_input.context_evidence.selected_fvg_fingerprint="opposing-active-fvg";
   scoring_input.context_evidence.selected_fvg_direction=FTS_FVG_BEARISH;
   scoring_input.context_evidence.selected_fvg_state=FTS_FVG_STATE_ACTIVE;
   scoring_input.context_evidence.selected_fvg_active=true;
   assert.IsTrue("opposing_valid_fvg_is_completed_decision",engine.Evaluate(scoring_input,result,err),err);
   assert.IsTrue("opposing_fvg_result_valid",result.confirmation.valid);
   assert.IsTrue("opposing_fvg_rejected",result.confirmation.rejected && !result.confirmation.IsActionable());
   assert.IsTrue("opposing_fvg_typed_reason",result.confirmation.rejections[result.confirmation.rejection_count-1].reason==FTS_CONFIRMATION_REJECTION_CONTEXT_CONTRADICTION);
   scoring_input.context_evidence.selected_fvg_direction=FTS_FVG_BULLISH;
   scoring_input.context_evidence.bearish_fvg_count=0;
   scoring_input.context_evidence.bullish_fvg_count=1;
   assert.IsTrue("aligned_fvg_evaluates",engine.Evaluate(scoring_input,result,err),err);
   assert.IsTrue("aligned_fvg_can_be_actionable",result.confirmation.IsActionable());
   scoring_input.context_evidence.selected_fvg_state=FTS_FVG_STATE_INVALIDATED;
   assert.IsFalse("invalid_fvg_remains_fault",engine.Evaluate(scoring_input,result,err));
   assert.IsTrue("invalid_fvg_diagnostic_retained",StringLen(err)>0);
   CFTSTestResultReporter reporter;
   reporter.Report(assert,err);
  }
