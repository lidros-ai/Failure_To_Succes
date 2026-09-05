#property strict
#property script_show_confirm false

// Program 11, Phase 05 — reason-code completeness audit.
// Acceptance criterion: "Every gate's failure path produces a non-empty, specific reason code."
// Method: full grep-map of every ENUM_FTS_CONFIRMATION_REJECTION_REASON member against its
// AppendRejection() use sites (see docs/confirmation-certification/Phase05-ReasonCodeCompletenessAudit-Report.md
// for the full classification), plus this real, direct-execution test proving each of the 14
// confirmed-reachable codes is genuinely producible with a non-empty message.
//
// 3 of the enum's 17 non-NONE members (INVALID_INPUT, STALE_EVIDENCE, UPSTREAM_INVALID) were found
// to have zero AppendRejection() call sites anywhere in the file -- confirmed dead code, not tested
// here (nothing to construct a scenario for). See the report for why this is not classified as a
// defect (nothing is silently swallowed -- STALE_EVIDENCE's underlying feature is real and enforced,
// just via a plain error_message string at the evidence-collection stage, never via this enum member).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>

//+------------------------------------------------------------------+
//| Find a rejection with the given reason in a result's array.      |
//+------------------------------------------------------------------+
bool FindRejection(
   const SFTSConfirmationResult &result,
   const ENUM_FTS_CONFIRMATION_REJECTION_REASON reason,
   string &out_message)
  {
   out_message="";
   for(int i=0;i<result.rejection_count;i++)
     {
      if(result.rejections[i].reason==reason)
        {
         out_message=result.rejections[i].message;
         return(true);
        }
     }
   return(false);
  }

//+------------------------------------------------------------------+
//| Baseline maxed, mutually-consistent, non-contradictory fixtures  |
//| (identical to the Phase 03/04 "maxed" pattern).                  |
//+------------------------------------------------------------------+
void BuildMaxedStructure(const datetime now,SFTSConfirmationStructureEvidence &e,const bool bullish=true)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.trend               = bullish ? FTS_TREND_BULLISH : FTS_TREND_BEARISH;
   e.latest_break_type   = FTS_BREAK_CHOCH;
   e.latest_break_direction = bullish ? FTS_BREAK_DIRECTION_BULLISH : FTS_BREAK_DIRECTION_BEARISH;
   e.evidence_time=now; e.confirmation_bar_time=now; e.break_time=now-100;
   e.broken_level=1.1000; e.confirmation_price=1.1010; e.penetration_distance=0.0005;
   e.evidence_age_bars=1;
   e.bullish=bullish; e.bearish=!bullish; e.range_bound=false;
   e.close_confirmed=true; e.external_structure=true; e.structure_confirmed=true;
   e.hard_veto=false; e.veto_reason=""; e.valid=true;
  }

void BuildMaxedLiquidity(const datetime now,SFTSConfirmationLiquidityEvidence &e,const bool bullish=true)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.liquidity_event_id=1; e.liquidity_pool_id=1;
   e.event_type=FTS_LIQUIDITY_EVENT_GRAB;
   e.swept_side=bullish ? FTS_LIQUIDITY_SELL_SIDE : FTS_LIQUIDITY_BUY_SIDE;
   e.evidence_time=now;
   e.pool_level=1.0990; e.penetration_price=1.0985; e.rejection_close=1.0995; e.penetration_distance=0.0005;
   e.evidence_age_bars=1;
   e.bullish=bullish; e.bearish=!bullish;
   e.rejection_event=true; e.continuation_event=false;
   e.structure_confirmed=true; e.confirmed=true; e.contradictory=false; e.valid=true;
  }

void BuildMaxedOrderBlock(const datetime now,SFTSConfirmationOrderBlockEvidence &e,const bool bullish=true)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.order_block_id=1;
   e.direction=bullish ? FTS_ORDER_BLOCK_BULLISH : FTS_ORDER_BLOCK_BEARISH;
   e.scope=FTS_ORDER_BLOCK_EXTERNAL;
   e.evidence_time=now; e.confirmation_time=now;
   e.zone_low=1.0950; e.zone_high=1.0980; e.midpoint=1.0965;
   e.score=70.0; e.mitigation_percent=0.0; e.distance_from_market=0.0020;
   e.evidence_age_bars=1;
   e.bullish=bullish; e.bearish=!bullish;
   e.structure_confirmed=true; e.liquidity_confirmed=true; e.displacement_confirmed=true;
   e.untouched=true; e.targetable=true; e.terminal=false;
   e.committed=false; e.consumed=false; e.accepted=true; e.contradictory=false; e.valid=true;
  }

void BuildMaxedTimeframeAlignment(SFTSConfirmationTimeframeAlignment &a,const bool bullish=true)
  {
   a.Reset();
   a.alignment=FTS_CONFIRMATION_ALIGNMENT_FULL;
   a.dominant_direction = bullish ? FTS_CONFIRMATION_EVIDENCE_BULLISH : FTS_CONFIRMATION_EVIDENCE_BEARISH;
   a.configured_count=0; a.available_count=0;
   a.bullish_count=0; a.bearish_count=0; a.neutral_count=0; a.contradiction_count=0;
   a.bullish_weight=1.0; a.bearish_weight=0.0; a.neutral_weight=0.0; a.total_available_weight=1.0;
   a.alignment_score=1.0;
   a.valid=true;
  }

void BuildValidContext(const datetime now,SFTSConfirmationContextEvidence &c)
  {
   c.Reset();
   c.analysis_cycle_id=1; c.snapshot_generation=1; c.closed_bar_time=now; c.evidence_time=now;
   c.symbol=_Symbol; c.timeframe=PERIOD_H1; c.context_fingerprint="ctxfp-1";
   c.fvg_snapshot_id=1; c.fvg_snapshot_generation=1; c.fvg_snapshot_fingerprint="fvgfp-1";
   c.fvg_generated_time=now;
   c.fvg_snapshot_committed=true; c.fvg_snapshot_current=true; c.fvg_snapshot_valid=true;
   c.bullish_fvg_count=0; c.bearish_fvg_count=0; c.active_fvg_count=0;
   c.dealing_range_available=false;
   c.committed=true; c.current=true; c.valid=true;
  }

void BuildScoringInput(
   const datetime now,
   SFTSConfirmationStructureEvidence  &structure,  const bool structure_supplied,
   SFTSConfirmationLiquidityEvidence  &liquidity,  const bool liquidity_supplied,
   SFTSConfirmationOrderBlockEvidence &order_block,const bool order_block_supplied,
   SFTSConfirmationTimeframeAlignment &alignment,  const bool alignment_supplied,
   SFTSConfirmationContextEvidence    &context,
   SFTSConfirmationScoringInput       &scoring_input)
  {
   scoring_input.Reset();
   scoring_input.structure=structure; scoring_input.liquidity=liquidity;
   scoring_input.order_block=order_block; scoring_input.timeframe_alignment=alignment;
   scoring_input.context_evidence=context;
   scoring_input.symbol=_Symbol; scoring_input.timeframe=PERIOD_H1; scoring_input.reference_time=now;
   scoring_input.structure_supplied=structure_supplied;
   scoring_input.liquidity_supplied=liquidity_supplied;
   scoring_input.order_block_supplied=order_block_supplied;
   scoring_input.timeframe_alignment_supplied=alignment_supplied;
   scoring_input.context_supplied=true;
   scoring_input.valid=true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Confirmation_ReasonCodeCompleteness_Phase05");
   string err="";
   const datetime now=TimeCurrent();

   SFTSConfirmationEngineConfig config;
   config.SetDefaults();

   CFTSConfirmationScoringEngine engine;
   bool init_ok=engine.Initialize(_Symbol,PERIOD_H1,config,err);
   assert.IsTrue("scoring_engine_initializes",init_ok,err);

   //=====================================================================
   // 1. STRUCTURE_MISSING
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,false,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("01_structure_missing_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("01_structure_missing_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_STRUCTURE_MISSING,msg));
      assert.IsTrue("01_structure_missing_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 2. STRUCTURE_CONTRADICTION (contradictory, not hard-veto)
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      structure.hard_veto=false; structure.error_message="test contradiction, no veto authority triggered";
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("02_structure_contradiction_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("02_structure_contradiction_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_STRUCTURE_CONTRADICTION,msg));
      assert.IsTrue("02_structure_contradiction_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 3. STRUCTURE_VETO
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      structure.hard_veto=true; structure.veto_reason="test hard veto";
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("03_structure_veto_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("03_structure_veto_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_STRUCTURE_VETO,msg));
      assert.IsTrue("03_structure_veto_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 4. LIQUIDITY_MISSING
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,false,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("04_liquidity_missing_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("04_liquidity_missing_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_LIQUIDITY_MISSING,msg));
      assert.IsTrue("04_liquidity_missing_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 5. LIQUIDITY_CONTRADICTION
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      liquidity.contradictory=true;
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("05_liquidity_contradiction_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("05_liquidity_contradiction_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_LIQUIDITY_CONTRADICTION,msg));
      assert.IsTrue("05_liquidity_contradiction_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 6. ORDER_BLOCK_MISSING
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,false,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("06_order_block_missing_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("06_order_block_missing_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_MISSING,msg));
      assert.IsTrue("06_order_block_missing_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 7. ORDER_BLOCK_TERMINAL
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      order_block.terminal=true; order_block.targetable=false; order_block.accepted=false; // validator: terminal cannot be targetable; accepted requires targetable
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("07_order_block_terminal_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("07_order_block_terminal_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_TERMINAL,msg));
      assert.IsTrue("07_order_block_terminal_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 8. ORDER_BLOCK_INVALID (not targetable variant, early branch)
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      order_block.targetable=false; order_block.accepted=false; // validator: accepted requires targetable
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("08_order_block_invalid_early_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("08_order_block_invalid_early_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_INVALID,msg));
      assert.IsTrue("08_order_block_invalid_early_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 9. ORDER_BLOCK_INVALID (contradictory variant, late branch)
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      order_block.contradictory=true;
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("09_order_block_invalid_late_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("09_order_block_invalid_late_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_INVALID,msg));
      assert.IsTrue("09_order_block_invalid_late_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 10. TIMEFRAME_MISALIGNMENT (missing variant)
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,false,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("10_timeframe_missing_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("10_timeframe_missing_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT,msg));
      assert.IsTrue("10_timeframe_missing_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 11. TIMEFRAME_MISALIGNMENT (contradictory variant, contradiction_count
   // at or below the maximum, so the ternary picks MISALIGNMENT not
   // TOO_MANY_CONTRADICTIONS)
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      alignment.alignment=FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY;
      alignment.contradiction_count=0; // <= default maximum_timeframe_contradictions (1)
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("11_timeframe_contradiction_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("11_timeframe_contradiction_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT,msg));
      assert.IsTrue("11_timeframe_contradiction_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 12. TOO_MANY_CONTRADICTIONS (Timeframe Alignment's own contradiction
   // count exceeding the configured maximum, alignment itself not marked
   // CONTRADICTORY, isolating this specific ternary branch)
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment);
      alignment.contradiction_count=2; // > default maximum_timeframe_contradictions (1)
      // Validator requires configured_count==ArraySize(evidence) and available_count<=configured_count
      // and contradiction_count<=available_count -- populate 2 minimal valid per-timeframe entries.
      ArrayResize(alignment.evidence,2);
      for(int tf_i=0; tf_i<2; tf_i++)
        {
         alignment.evidence[tf_i].Reset();
         alignment.evidence[tf_i].timeframe=PERIOD_H1;
         alignment.evidence[tf_i].trend=FTS_TREND_BULLISH;
         alignment.evidence[tf_i].direction=FTS_CONFIRMATION_EVIDENCE_BULLISH;
         alignment.evidence[tf_i].weight=0.5;
         alignment.evidence[tf_i].directional_score=1.0;
         alignment.evidence[tf_i].evidence_time=now;
         alignment.evidence[tf_i].evidence_age_bars=1;
         alignment.evidence[tf_i].required=false;
         alignment.evidence[tf_i].available=true;
         alignment.evidence[tf_i].aligned=true;
         alignment.evidence[tf_i].contradictory=false;
         alignment.evidence[tf_i].valid=true;
        }
      alignment.configured_count=2; alignment.available_count=2;
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("12_too_many_contradictions_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("12_too_many_contradictions_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_TOO_MANY_CONTRADICTIONS,msg));
      assert.IsTrue("12_too_many_contradictions_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 13. DIRECTIONAL_TIE -- bullish (structure+timeframe=50) balanced
   // against bearish (liquidity+order_block=50), well within the default
   // 5% neutrality_tolerance.
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure,true);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity,false);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block,false);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment,true);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("13_directional_tie_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("13_directional_tie_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_DIRECTIONAL_TIE,msg),
                    StringFormat("bullish=%.2f bearish=%.2f score=%.2f",
                                 result.confirmation.bullish_score,result.confirmation.bearish_score,
                                 result.confirmation.score));
      assert.IsTrue("13_directional_tie_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 14. DIRECTIONAL_ADVANTAGE_LOW -- bullish (structure+timeframe=50)
   // vs. bearish (liquidity=25 + reduced order_block=17=42), an 8-point
   // absolute gap (below the default 10.0 minimum) that is nonetheless
   // an 8.7% relative gap (above the default 5% tie tolerance).
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure,true);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity,false);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block,false);
      order_block.score=68.0; order_block.untouched=false; order_block.scope=FTS_ORDER_BLOCK_INTERNAL;
      order_block.structure_confirmed=false; order_block.liquidity_confirmed=false;
      order_block.displacement_confirmed=false; // normalized_score = 0.68 -> weighted = 17.0
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment,true);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("14_directional_advantage_low_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("14_directional_advantage_low_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_DIRECTIONAL_ADVANTAGE_LOW,msg),
                    StringFormat("bullish=%.2f bearish=%.2f advantage=%.2f score=%.2f",
                                 result.confirmation.bullish_score,result.confirmation.bearish_score,
                                 result.confirmation.directional_advantage,result.confirmation.score));
      assert.IsTrue("14_directional_advantage_low_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 15. SCORE_BELOW_THRESHOLD -- all-bullish (directional_advantage
   // comfortably above minimum, no tie), but aggregate score well below
   // the default 60.0 threshold.
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure,true);
      structure.close_confirmed=false; structure.external_structure=false;
      structure.penetration_distance=0.0; // normalized = 0.40(CHOCH)+0.10(external=false)=0.50 -> weighted=17.5
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity,true);
      liquidity.confirmed=false; // normalized = 0.0 -> weighted = 0.0
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block,true);
      order_block.score=0.0; order_block.untouched=false; order_block.scope=FTS_ORDER_BLOCK_INTERNAL;
      order_block.structure_confirmed=false; order_block.liquidity_confirmed=false;
      order_block.displacement_confirmed=false; // normalized = 0.0 -> weighted = 0.0
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment,true);
      alignment.alignment_score=0.0; // weighted = 0.0
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("15_score_below_threshold_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("15_score_below_threshold_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_SCORE_BELOW_THRESHOLD,msg),
                    StringFormat("score=%.2f threshold=%.2f advantage=%.2f",
                                 result.confirmation.score,result.confirmation.threshold,
                                 result.confirmation.directional_advantage));
      assert.IsTrue("15_score_below_threshold_message_non_empty",StringLen(msg)>0);
   }

   //=====================================================================
   // 16. INTERNAL_ERROR -- a high-scoring, unambiguously bullish result
   // with enable_buy_confirmations explicitly disabled by configuration.
   //=====================================================================
   {
      SFTSConfirmationEngineConfig no_buy_config;
      no_buy_config.SetDefaults();
      no_buy_config.enable_buy_confirmations=false;

      CFTSConfirmationScoringEngine no_buy_engine;
      string init_err="";
      bool init_ok2=no_buy_engine.Initialize(_Symbol,PERIOD_H1,no_buy_config,init_err);
      assert.IsTrue("16_no_buy_engine_initializes",init_ok2,init_err);

      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure,true);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity,true);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block,true);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(alignment,true);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,true,liquidity,true,order_block,true,alignment,true,context,scoring_input);
      SFTSConfirmationScoringOperationResult result;
      bool ok=no_buy_engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("16_internal_error_evaluate_succeeds",ok,err);
      string msg="";
      assert.IsTrue("16_internal_error_reason_present",
                    FindRejection(result.confirmation,FTS_CONFIRMATION_REJECTION_INTERNAL_ERROR,msg),
                    StringFormat("score=%.2f bullish=%.2f bearish=%.2f",
                                 result.confirmation.score,result.confirmation.bullish_score,
                                 result.confirmation.bearish_score));
      assert.IsTrue("16_internal_error_message_non_empty",StringLen(msg)>0);
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
