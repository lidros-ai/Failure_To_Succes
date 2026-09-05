#property strict
#property script_show_confirm false

// Program 11, Phase 04 — optional-scoring independence audit.
// Acceptance criterion: "Scoring code path is provably read-only with respect to gate results."
// Method: code-path trace (see docs/confirmation-certification/Phase04-OptionalScoringIndependenceAudit-Report.md
// for the full field-by-field classification) plus this real, direct-execution test.
//
// Test design: for each of the 4 scoring components, hold that component's own gate-determining
// fields fixed at a PASS state (accepted=true, contradictory=false, hard_veto=false), then run the
// scoring engine twice -- once with every optional/bonus-contributing evidence field at its minimum
// valid value, once at its maximum -- and assert the gate outcome (accepted/contradictory/hard_veto/
// rejected/confirmation_valid) is byte-for-byte identical across both runs, while the component's own
// score/weighted_score differs as expected. This proves score computation cannot leak back into gate
// decisions for any of the 4 wired components, complementing Phase 03's proof that gate decisions
// (post REM-P11-001) are correctly score-independent in the other direction.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>

//+------------------------------------------------------------------+
//| Shared fixed-gate, variable-bonus fixture builders.               |
//| bonus_level: 0=minimum valid bonus contribution, 1=maximum.       |
//+------------------------------------------------------------------+
void BuildStructureFixedGate(const datetime now,const int bonus_level,SFTSConfirmationStructureEvidence &e)
  {
   e.Reset();
   e.symbol                = _Symbol;
   e.timeframe              = PERIOD_H1;
   e.trend                  = FTS_TREND_BULLISH;
   e.latest_break_type      = FTS_BREAK_CHOCH;
   e.latest_break_direction = FTS_BREAK_DIRECTION_BULLISH;
   e.evidence_time          = now;
   e.confirmation_bar_time  = now;
   e.break_time             = now-100;
   e.broken_level           = 1.1000;
   e.confirmation_price     = 1.1010;
   e.evidence_age_bars      = 1;
   e.bullish                = true;
   e.bearish                = false;
   e.range_bound            = false;
   e.structure_confirmed    = true;   // gate field: fixed true in both runs
   e.hard_veto              = false;  // gate field: fixed false in both runs
   e.veto_reason            = "";
   e.valid                  = true;
   // Bonus fields (do not affect accepted/contradictory/hard_veto):
   e.close_confirmed        = (bonus_level==1);
   e.external_structure     = (bonus_level==1);
   e.penetration_distance   = (bonus_level==1) ? 0.0005 : 0.0;
   // trend-alignment bonus requires evidence.bullish==true and trend==BULLISH -- both fixed true
   // above, so this bonus is present in both runs UNLESS we vary trend itself; to keep it a genuine
   // min/max bonus lever we vary trend instead, which is a bonus-only field, not a gate field
   // (accepted/contradictory/hard_veto never read `trend`).
   e.trend                  = (bonus_level==1) ? FTS_TREND_BULLISH : FTS_TREND_BEARISH;
  }

void BuildLiquidityFixedGate(const datetime now,const int bonus_level,SFTSConfirmationLiquidityEvidence &e)
  {
   e.Reset();
   e.symbol              = _Symbol;
   e.timeframe            = PERIOD_H1;
   e.liquidity_event_id   = 1;
   e.liquidity_pool_id    = 1;
   e.evidence_time        = now;
   e.pool_level           = 1.0990;
   e.penetration_price    = 1.0985;
   e.rejection_close      = 1.0995;
   e.penetration_distance = 0.0005; // validator requires > 0 unconditionally, not a free lever
   e.evidence_age_bars    = 1;
   e.bullish               = true;
   e.bearish               = false;
   e.confirmed             = true;   // gate field: fixed true in both runs
   e.contradictory         = false;  // gate field: fixed false in both runs
   e.valid                 = true;
   // Bonus fields (do not affect accepted/contradictory/hard_veto):
   if(bonus_level==1)
     {
      e.event_type          = FTS_LIQUIDITY_EVENT_GRAB;   // 0.45 tier
      e.swept_side           = FTS_LIQUIDITY_SELL_SIDE;
      e.structure_confirmed   = true;                       // +0.25
      e.rejection_event       = true;                        // +0.15 (required for GRAB by validator)
      e.continuation_event    = false;
     }
   else
     {
      e.event_type          = FTS_LIQUIDITY_EVENT_SWEEP;   // 0.40 tier (min available combined with mandatory rejection_event)
      e.swept_side           = FTS_LIQUIDITY_SELL_SIDE;
      e.structure_confirmed   = false;                       // +0.0
      e.rejection_event       = true;                        // required for SWEEP by validator, unavoidable +0.15
      e.continuation_event    = false;
     }
  }

void BuildOrderBlockFixedGate(const datetime now,const int bonus_level,SFTSConfirmationOrderBlockEvidence &e)
  {
   e.Reset();
   e.symbol              = _Symbol;
   e.timeframe            = PERIOD_H1;
   e.order_block_id       = 1;
   e.direction             = FTS_ORDER_BLOCK_BULLISH;
   e.evidence_time         = now;
   e.confirmation_time     = now;
   e.zone_low              = 1.0950;
   e.zone_high             = 1.0980;
   e.midpoint              = 1.0965;
   e.distance_from_market  = 0.0020;
   e.evidence_age_bars     = 1;
   e.bullish                = true;
   e.bearish                = false;
   e.terminal               = false;  // gate field: fixed false in both runs
   e.targetable             = true;   // gate field: fixed true in both runs
   e.accepted               = true;   // gate field (evidence's own): fixed true in both runs
   e.committed              = false;
   e.consumed                = false;
   e.contradictory           = false; // gate field: fixed false in both runs
   e.valid                   = true;
   // Bonus fields (do not affect breakdown.accepted/contradictory/hard_veto):
   if(bonus_level==1)
     {
      e.score               = 70.0;
      e.mitigation_percent  = 0.0;
      e.scope               = FTS_ORDER_BLOCK_EXTERNAL;
      e.untouched            = true;
      e.structure_confirmed   = true;
      e.liquidity_confirmed   = true;
      e.displacement_confirmed= true;
     }
   else
     {
      e.score               = 10.0;
      e.mitigation_percent  = 0.0;
      e.scope               = FTS_ORDER_BLOCK_INTERNAL;
      e.untouched            = false;
      e.structure_confirmed   = false;
      e.liquidity_confirmed   = false;
      e.displacement_confirmed= false;
     }
  }

void BuildTimeframeAlignmentFixedGate(const int bonus_level,SFTSConfirmationTimeframeAlignment &a)
  {
   a.Reset();
   a.alignment              = FTS_CONFIRMATION_ALIGNMENT_FULL; // gate field: fixed, not UNKNOWN/CONTRADICTORY
   a.dominant_direction      = FTS_CONFIRMATION_EVIDENCE_BULLISH;
   a.configured_count        = 0;
   a.available_count         = 0;
   a.bullish_count           = 0;
   a.bearish_count           = 0;
   a.neutral_count           = 0;
   a.contradiction_count     = 0; // gate field: fixed at 0 in both runs
   a.bullish_weight          = (bonus_level==1) ? 1.0 : 0.3;
   a.bearish_weight          = 0.0;
   a.neutral_weight          = 0.0;
   a.total_available_weight  = (bonus_level==1) ? 1.0 : 0.3;
   a.alignment_score         = (bonus_level==1) ? 1.0 : 0.3; // bonus-only field
   a.valid                   = true;
  }

void BuildValidContext(const datetime now,SFTSConfirmationContextEvidence &c)
  {
   c.Reset();
   c.analysis_cycle_id        = 1;
   c.snapshot_generation      = 1;
   c.closed_bar_time          = now;
   c.evidence_time            = now;
   c.symbol                   = _Symbol;
   c.timeframe                = PERIOD_H1;
   c.context_fingerprint      = "ctxfp-1";
   c.fvg_snapshot_id          = 1;
   c.fvg_snapshot_generation  = 1;
   c.fvg_snapshot_fingerprint = "fvgfp-1";
   c.fvg_generated_time       = now;
   c.fvg_snapshot_committed   = true;
   c.fvg_snapshot_current     = true;
   c.fvg_snapshot_valid       = true;
   c.bullish_fvg_count        = 0;
   c.bearish_fvg_count        = 0;
   c.active_fvg_count         = 0;
   c.dealing_range_available  = false;
   c.committed                = true;
   c.current                  = true;
   c.valid                    = true;
  }

void BuildScoringInput(
   const datetime now,
   SFTSConfirmationStructureEvidence  &structure,
   SFTSConfirmationLiquidityEvidence  &liquidity,
   SFTSConfirmationOrderBlockEvidence &order_block,
   SFTSConfirmationTimeframeAlignment &alignment,
   SFTSConfirmationContextEvidence    &context,
   SFTSConfirmationScoringInput       &scoring_input)
  {
   scoring_input.Reset();
   scoring_input.structure                    = structure;
   scoring_input.liquidity                    = liquidity;
   scoring_input.order_block                  = order_block;
   scoring_input.timeframe_alignment          = alignment;
   scoring_input.context_evidence             = context;
   scoring_input.symbol                       = _Symbol;
   scoring_input.timeframe                    = PERIOD_H1;
   scoring_input.reference_time               = now;
   scoring_input.structure_supplied           = true;
   scoring_input.liquidity_supplied           = true;
   scoring_input.order_block_supplied         = true;
   scoring_input.timeframe_alignment_supplied = true;
   scoring_input.context_supplied             = true;
   scoring_input.valid                        = true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Confirmation_OptionalScoringIndependence_Phase04");
   string err="";

   const datetime now = TimeCurrent();

   SFTSConfirmationEngineConfig config;
   config.SetDefaults();

   CFTSConfirmationScoringEngine engine;
   bool init_ok = engine.Initialize(_Symbol,PERIOD_H1,config,err);
   assert.IsTrue("scoring_engine_initializes",init_ok,err);

   //=====================================================================
   // TEST K -- Structure: gate fields fixed (structure_confirmed=true,
   // hard_veto=false), bonus fields (close_confirmed/external_structure/
   // penetration_distance/trend) varied min vs max.
   //=====================================================================
   {
      SFTSConfirmationResult min_result,max_result;
      for(int bonus_level=0; bonus_level<=1; bonus_level++)
        {
         SFTSConfirmationStructureEvidence  structure;  BuildStructureFixedGate(now,bonus_level,structure);
         SFTSConfirmationLiquidityEvidence  liquidity;  BuildLiquidityFixedGate(now,1,liquidity);
         SFTSConfirmationOrderBlockEvidence order_block;BuildOrderBlockFixedGate(now,1,order_block);
         SFTSConfirmationTimeframeAlignment alignment;  BuildTimeframeAlignmentFixedGate(1,alignment);
         SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

         SFTSConfirmationScoringInput scoring_input;
         BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

         SFTSConfirmationScoringOperationResult result;
         bool ok = engine.Evaluate(scoring_input,result,err);
         assert.IsTrue(StringFormat("K_structure_bonus%d_evaluate_succeeds",bonus_level),ok,err);

         if(bonus_level==0) min_result=result.confirmation;
         else                max_result=result.confirmation;
        }

      assert.IsTrue("K_structure_accepted_identical",
                    min_result.breakdown.structure.accepted==max_result.breakdown.structure.accepted);
      assert.IsTrue("K_structure_contradictory_identical",
                    min_result.breakdown.structure.contradictory==max_result.breakdown.structure.contradictory);
      assert.IsTrue("K_structure_hard_veto_identical",
                    min_result.breakdown.structure.hard_veto==max_result.breakdown.structure.hard_veto);
      assert.IsTrue("K_structure_rejected_identical",min_result.rejected==max_result.rejected);
      assert.IsTrue("K_structure_confirmation_valid_identical",
                    min_result.confirmation_valid==max_result.confirmation_valid);
      assert.IsTrue("K_structure_both_confirm",min_result.confirmation_valid && max_result.confirmation_valid);
      // Score DOES differ -- proves the bonus fields were genuinely exercised, not silently ignored.
      assert.IsTrue("K_structure_score_differs",
                    MathAbs(min_result.score-max_result.score)>1.0,
                    StringFormat("min=%.2f max=%.2f",min_result.score,max_result.score));
   }

   //=====================================================================
   // TEST L -- Liquidity: gate fields fixed (confirmed=true,
   // contradictory=false), bonus fields (event_type/structure_confirmed)
   // varied min vs max.
   //=====================================================================
   {
      SFTSConfirmationResult min_result,max_result;
      for(int bonus_level=0; bonus_level<=1; bonus_level++)
        {
         SFTSConfirmationStructureEvidence  structure;  BuildStructureFixedGate(now,1,structure);
         SFTSConfirmationLiquidityEvidence  liquidity;  BuildLiquidityFixedGate(now,bonus_level,liquidity);
         SFTSConfirmationOrderBlockEvidence order_block;BuildOrderBlockFixedGate(now,1,order_block);
         SFTSConfirmationTimeframeAlignment alignment;  BuildTimeframeAlignmentFixedGate(1,alignment);
         SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

         SFTSConfirmationScoringInput scoring_input;
         BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

         SFTSConfirmationScoringOperationResult result;
         bool ok = engine.Evaluate(scoring_input,result,err);
         assert.IsTrue(StringFormat("L_liquidity_bonus%d_evaluate_succeeds",bonus_level),ok,err);

         if(bonus_level==0) min_result=result.confirmation;
         else                max_result=result.confirmation;
        }

      assert.IsTrue("L_liquidity_accepted_identical",
                    min_result.breakdown.liquidity.accepted==max_result.breakdown.liquidity.accepted);
      assert.IsTrue("L_liquidity_contradictory_identical",
                    min_result.breakdown.liquidity.contradictory==max_result.breakdown.liquidity.contradictory);
      assert.IsTrue("L_liquidity_hard_veto_identical",
                    min_result.breakdown.liquidity.hard_veto==max_result.breakdown.liquidity.hard_veto);
      assert.IsTrue("L_liquidity_rejected_identical",min_result.rejected==max_result.rejected);
      assert.IsTrue("L_liquidity_confirmation_valid_identical",
                    min_result.confirmation_valid==max_result.confirmation_valid);
      assert.IsTrue("L_liquidity_both_confirm",min_result.confirmation_valid && max_result.confirmation_valid);
      assert.IsTrue("L_liquidity_score_differs",
                    MathAbs(min_result.score-max_result.score)>1.0,
                    StringFormat("min=%.2f max=%.2f",min_result.score,max_result.score));
   }

   //=====================================================================
   // TEST M -- Order Block: gate fields fixed (terminal=false,
   // targetable=true, accepted=true, contradictory=false), bonus fields
   // (score/scope/untouched/structure_confirmed/liquidity_confirmed/
   // displacement_confirmed) varied min vs max.
   //=====================================================================
   {
      SFTSConfirmationResult min_result,max_result;
      for(int bonus_level=0; bonus_level<=1; bonus_level++)
        {
         SFTSConfirmationStructureEvidence  structure;  BuildStructureFixedGate(now,1,structure);
         SFTSConfirmationLiquidityEvidence  liquidity;  BuildLiquidityFixedGate(now,1,liquidity);
         SFTSConfirmationOrderBlockEvidence order_block;BuildOrderBlockFixedGate(now,bonus_level,order_block);
         SFTSConfirmationTimeframeAlignment alignment;  BuildTimeframeAlignmentFixedGate(1,alignment);
         SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

         SFTSConfirmationScoringInput scoring_input;
         BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

         SFTSConfirmationScoringOperationResult result;
         bool ok = engine.Evaluate(scoring_input,result,err);
         assert.IsTrue(StringFormat("M_order_block_bonus%d_evaluate_succeeds",bonus_level),ok,err);

         if(bonus_level==0) min_result=result.confirmation;
         else                max_result=result.confirmation;
        }

      assert.IsTrue("M_order_block_accepted_identical",
                    min_result.breakdown.order_block.accepted==max_result.breakdown.order_block.accepted);
      assert.IsTrue("M_order_block_contradictory_identical",
                    min_result.breakdown.order_block.contradictory==max_result.breakdown.order_block.contradictory);
      assert.IsTrue("M_order_block_hard_veto_identical",
                    min_result.breakdown.order_block.hard_veto==max_result.breakdown.order_block.hard_veto);
      assert.IsTrue("M_order_block_rejected_identical",min_result.rejected==max_result.rejected);
      assert.IsTrue("M_order_block_confirmation_valid_identical",
                    min_result.confirmation_valid==max_result.confirmation_valid);
      assert.IsTrue("M_order_block_both_confirm",min_result.confirmation_valid && max_result.confirmation_valid);
      assert.IsTrue("M_order_block_score_differs",
                    MathAbs(min_result.score-max_result.score)>1.0,
                    StringFormat("min=%.2f max=%.2f",min_result.score,max_result.score));
   }

   //=====================================================================
   // TEST N -- Timeframe Alignment: gate fields fixed (alignment=FULL,
   // contradiction_count=0), bonus field (alignment_score) varied min vs
   // max.
   //=====================================================================
   {
      SFTSConfirmationResult min_result,max_result;
      for(int bonus_level=0; bonus_level<=1; bonus_level++)
        {
         SFTSConfirmationStructureEvidence  structure;  BuildStructureFixedGate(now,1,structure);
         SFTSConfirmationLiquidityEvidence  liquidity;  BuildLiquidityFixedGate(now,1,liquidity);
         SFTSConfirmationOrderBlockEvidence order_block;BuildOrderBlockFixedGate(now,1,order_block);
         SFTSConfirmationTimeframeAlignment alignment;  BuildTimeframeAlignmentFixedGate(bonus_level,alignment);
         SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

         SFTSConfirmationScoringInput scoring_input;
         BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

         SFTSConfirmationScoringOperationResult result;
         bool ok = engine.Evaluate(scoring_input,result,err);
         assert.IsTrue(StringFormat("N_timeframe_bonus%d_evaluate_succeeds",bonus_level),ok,err);

         if(bonus_level==0) min_result=result.confirmation;
         else                max_result=result.confirmation;
        }

      assert.IsTrue("N_timeframe_accepted_identical",
                    min_result.breakdown.timeframe_alignment.accepted==max_result.breakdown.timeframe_alignment.accepted);
      assert.IsTrue("N_timeframe_contradictory_identical",
                    min_result.breakdown.timeframe_alignment.contradictory==max_result.breakdown.timeframe_alignment.contradictory);
      assert.IsTrue("N_timeframe_hard_veto_identical",
                    min_result.breakdown.timeframe_alignment.hard_veto==max_result.breakdown.timeframe_alignment.hard_veto);
      assert.IsTrue("N_timeframe_rejected_identical",min_result.rejected==max_result.rejected);
      assert.IsTrue("N_timeframe_confirmation_valid_identical",
                    min_result.confirmation_valid==max_result.confirmation_valid);
      assert.IsTrue("N_timeframe_both_confirm",min_result.confirmation_valid && max_result.confirmation_valid);
      assert.IsTrue("N_timeframe_score_differs",
                    MathAbs(min_result.score-max_result.score)>1.0,
                    StringFormat("min=%.2f max=%.2f",min_result.score,max_result.score));
   }

   //=====================================================================
   // TEST O (reverse direction, cross-check) -- holding EVERY bonus field
   // at its maximum, flip only a gate field (Liquidity's contradictory)
   // and confirm the decision DOES change. Guards against a vacuously
   // passing test harness in K/L/M/N above (e.g. if Evaluate() silently
   // failed and both min/max results were left at their zero-value
   // Reset() state, K-N would trivially "pass" by both being identical).
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildStructureFixedGate(now,1,structure);
      SFTSConfirmationOrderBlockEvidence order_block;BuildOrderBlockFixedGate(now,1,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildTimeframeAlignmentFixedGate(1,alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

      SFTSConfirmationLiquidityEvidence liquidity_pass; BuildLiquidityFixedGate(now,1,liquidity_pass);
      SFTSConfirmationScoringInput scoring_input_pass;
      BuildScoringInput(now,structure,liquidity_pass,order_block,alignment,context,scoring_input_pass);
      SFTSConfirmationScoringOperationResult result_pass;
      bool ok_pass = engine.Evaluate(scoring_input_pass,result_pass,err);
      assert.IsTrue("O_pass_case_evaluate_succeeds",ok_pass,err);

      SFTSConfirmationLiquidityEvidence liquidity_fail; BuildLiquidityFixedGate(now,1,liquidity_fail);
      liquidity_fail.contradictory = true; // flip ONLY the gate field, bonus fields identical to pass case
      SFTSConfirmationScoringInput scoring_input_fail;
      BuildScoringInput(now,structure,liquidity_fail,order_block,alignment,context,scoring_input_fail);
      SFTSConfirmationScoringOperationResult result_fail;
      bool ok_fail = engine.Evaluate(scoring_input_fail,result_fail,err);
      assert.IsTrue("O_fail_case_evaluate_succeeds",ok_fail,err);

      assert.IsTrue("O_pass_case_confirms",result_pass.confirmation.confirmation_valid);
      assert.IsFalse("O_fail_case_rejects",result_fail.confirmation.confirmation_valid);
      assert.IsTrue("O_decision_genuinely_flips",
                    result_pass.confirmation.confirmation_valid!=result_fail.confirmation.confirmation_valid,
                    "test harness sanity check -- gate field change must change the outcome");
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
