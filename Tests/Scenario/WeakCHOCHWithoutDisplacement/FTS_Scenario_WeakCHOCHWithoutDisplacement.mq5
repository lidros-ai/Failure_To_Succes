#property strict
#property script_show_confirm false

// Program 11 — WeakCHOCHWithoutDisplacement scenario.
// Named in PGM-11-confirmation.md's own "Expected test files" list. Narrative: a marginal setup --
// a CHOCH structural break that is not close-confirmed, not external, with no penetration or
// trend-alignment bonus (a "weak" reversal signal), a moderate liquidity sweep, moderate multi-
// timeframe alignment, and an Order Block that is NOT displacement-confirmed. Real, hand-verified
// arithmetic: this setup's aggregate score lands at 59.0, just below the default 60.0 confirmation
// threshold -- REJECTED (SCORE_BELOW_THRESHOLD), not because displacement is a mandatory gate (Phase
// 02/04 already proved it is optional scoring only, never an independent veto), but because losing
// its +0.05 bonus (weighted: 0.05*25=1.25 points) is enough to tip an already-marginal setup below
// the line. The control scenario is byte-identical except displacement_confirmed=true, landing at
// exactly 60.25 -- CONFIRMED. This demonstrates displacement is a real, material scoring contributor
// at the margin, without being a hard gate, exactly as the roadmap's optional-scoring model intends.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>

void BuildWeakStructure(const datetime now,SFTSConfirmationStructureEvidence &e)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.trend=FTS_TREND_RANGE;                              // weak: no trend-alignment bonus (trend != bullish/bearish)
   e.latest_break_type=FTS_BREAK_CHOCH;                 // fresh reversal, not a continuation BOS
   e.latest_break_direction=FTS_BREAK_DIRECTION_BULLISH;
   e.evidence_time=now; e.confirmation_bar_time=now; e.break_time=now-100;
   e.broken_level=1.1000; e.confirmation_price=1.1010;
   e.penetration_distance=0.0;                          // no penetration bonus
   e.evidence_age_bars=1;
   e.bullish=true; e.bearish=false; e.range_bound=false;
   e.close_confirmed=false;                              // weak: not close-confirmed
   e.external_structure=false;                           // weak: internal, not external structure
   e.structure_confirmed=true;
   e.hard_veto=false; e.veto_reason=""; e.valid=true;
   // normalized = 0.40(CHOCH) + 0.10(external=false) + 0.0(trend=RANGE, no alignment bonus) = 0.50
   // -> weighted = 0.50*35 = 17.5
  }

void BuildModerateLiquidity(const datetime now,SFTSConfirmationLiquidityEvidence &e)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.liquidity_event_id=1; e.liquidity_pool_id=1;
   e.event_type=FTS_LIQUIDITY_EVENT_SWEEP;
   e.swept_side=FTS_LIQUIDITY_SELL_SIDE;
   e.evidence_time=now;
   e.pool_level=1.0990; e.penetration_price=1.0985; e.rejection_close=1.0995;
   e.penetration_distance=0.0005; // validator requires > 0 unconditionally
   e.evidence_age_bars=1;
   e.bullish=true; e.bearish=false;
   e.rejection_event=true; e.continuation_event=false; // required by validator for SWEEP
   e.structure_confirmed=false;                          // moderate: no structural confirmation bonus
   e.confirmed=true; e.contradictory=false; e.valid=true;
   // normalized = 0.40(SWEEP) + 0.15(penetration) + 0.15(rejection) = 0.70 -> weighted = 0.70*25 = 17.5
  }

void BuildModerateTimeframeAlignment(SFTSConfirmationTimeframeAlignment &a)
  {
   a.Reset();
   a.alignment=FTS_CONFIRMATION_ALIGNMENT_FULL;
   a.dominant_direction=FTS_CONFIRMATION_EVIDENCE_BULLISH;
   a.configured_count=0; a.available_count=0;
   a.bullish_count=0; a.bearish_count=0; a.neutral_count=0; a.contradiction_count=0;
   a.bullish_weight=0.6; a.bearish_weight=0.0; a.neutral_weight=0.0; a.total_available_weight=0.6;
   a.alignment_score=0.6;
   a.valid=true;
   // weighted = 0.6*15 = 9.0
  }

void BuildOrderBlock(const datetime now,const bool displacement_confirmed,SFTSConfirmationOrderBlockEvidence &e)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.order_block_id=1;
   e.direction=FTS_ORDER_BLOCK_BULLISH;
   e.scope=FTS_ORDER_BLOCK_INTERNAL;
   e.evidence_time=now; e.confirmation_time=now;
   e.zone_low=1.0950; e.zone_high=1.0980; e.midpoint=1.0965;
   e.score=60.0; e.mitigation_percent=0.0; e.distance_from_market=0.0020;
   e.evidence_age_bars=1;
   e.bullish=true; e.bearish=false;
   e.structure_confirmed=false; e.liquidity_confirmed=false;
   e.displacement_confirmed=displacement_confirmed; // <-- the scenario variable
   e.untouched=false;
   e.targetable=true; e.terminal=false;
   e.committed=false; e.consumed=false; e.accepted=true; e.contradictory=false; e.valid=true;
   // normalized = 0.60(score/100) + (displacement_confirmed?0.05:0.0)
   // -> weighted = 0.60*25=15.0, or (0.60+0.05)*25=16.25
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
   SFTSConfirmationStructureEvidence  &structure,
   SFTSConfirmationLiquidityEvidence  &liquidity,
   SFTSConfirmationOrderBlockEvidence &order_block,
   SFTSConfirmationTimeframeAlignment &alignment,
   SFTSConfirmationContextEvidence    &context,
   SFTSConfirmationScoringInput       &scoring_input)
  {
   scoring_input.Reset();
   scoring_input.structure=structure; scoring_input.liquidity=liquidity;
   scoring_input.order_block=order_block; scoring_input.timeframe_alignment=alignment;
   scoring_input.context_evidence=context;
   scoring_input.symbol=_Symbol; scoring_input.timeframe=PERIOD_H1; scoring_input.reference_time=now;
   scoring_input.structure_supplied=true; scoring_input.liquidity_supplied=true;
   scoring_input.order_block_supplied=true; scoring_input.timeframe_alignment_supplied=true;
   scoring_input.context_supplied=true;
   scoring_input.valid=true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_WeakCHOCHWithoutDisplacement");
   string err="";
   const datetime now=TimeCurrent();

   SFTSConfirmationEngineConfig config;
   config.SetDefaults();

   CFTSConfirmationScoringEngine engine;
   bool init_ok=engine.Initialize(_Symbol,PERIOD_H1,config,err);
   assert.IsTrue("engine_initializes",init_ok,err);

   //=====================================================================
   // Narrative 1 -- weak CHOCH, moderate liquidity/alignment, Order Block
   // WITHOUT displacement confirmation. Real production classes
   // (CFTSConfirmationScoringEngine) composed with hand-verified,
   // marginal evidence -- not a synthetic maxed/zeroed extreme.
   //=====================================================================
   SFTSConfirmationResult without_displacement;
   {
      SFTSConfirmationStructureEvidence  structure;  BuildWeakStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildModerateLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildOrderBlock(now,false,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildModerateTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("without_displacement_evaluate_succeeds",ok,err);
      without_displacement=result.confirmation;

      assert.AreEqualDouble("without_displacement_score_is_59",59.0,without_displacement.score,0.01,
                            StringFormat("rejected=%s valid=%s",
                                         without_displacement.rejected?"true":"false",
                                         without_displacement.confirmation_valid?"true":"false"));
      assert.IsTrue("without_displacement_rejected",without_displacement.rejected);
      assert.IsFalse("without_displacement_not_confirmed",without_displacement.confirmation_valid);

      string msg="";
      bool found_score_reason=false;
      for(int i=0;i<without_displacement.rejection_count;i++)
         if(without_displacement.rejections[i].reason==FTS_CONFIRMATION_REJECTION_SCORE_BELOW_THRESHOLD)
           { found_score_reason=true; msg=without_displacement.rejections[i].message; break; }
      assert.IsTrue("without_displacement_score_below_threshold_reason",found_score_reason);
      // Confirms the rejection is purely score-driven, not a hard veto -- consistent with Phase 02/04's
      // finding that displacement is optional scoring, never an independent mandatory gate.
      assert.IsFalse("without_displacement_no_hard_veto",without_displacement.structural_veto);
   }

   //=====================================================================
   // Narrative 2 (control) -- byte-identical setup, only
   // displacement_confirmed flipped true.
   //=====================================================================
   SFTSConfirmationResult with_displacement;
   {
      SFTSConfirmationStructureEvidence  structure;  BuildWeakStructure(now,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildModerateLiquidity(now,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildOrderBlock(now,true,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildModerateTimeframeAlignment(alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);
      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

      SFTSConfirmationScoringOperationResult result;
      bool ok=engine.Evaluate(scoring_input,result,err);
      assert.IsTrue("with_displacement_evaluate_succeeds",ok,err);
      with_displacement=result.confirmation;

      assert.AreEqualDouble("with_displacement_score_is_60_25",60.25,with_displacement.score,0.01,
                            StringFormat("rejected=%s valid=%s",
                                         with_displacement.rejected?"true":"false",
                                         with_displacement.confirmation_valid?"true":"false"));
      assert.IsFalse("with_displacement_not_rejected",with_displacement.rejected);
      assert.IsTrue("with_displacement_confirmed",with_displacement.confirmation_valid);
      assert.IsTrue("with_displacement_buy_confirmed",with_displacement.buy_confirmed);
   }

   //=====================================================================
   // Delta check -- the exact 1.25-point gap (0.05 bonus * order_block_weight=25)
   // is the entire difference between REJECTED and CONFIRMED in this
   // marginal scenario.
   //=====================================================================
   {
      double delta=with_displacement.score-without_displacement.score;
      assert.AreEqualDouble("displacement_bonus_delta_is_1_25",1.25,delta,0.01,
                            StringFormat("without=%.4f with=%.4f",without_displacement.score,with_displacement.score));
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
