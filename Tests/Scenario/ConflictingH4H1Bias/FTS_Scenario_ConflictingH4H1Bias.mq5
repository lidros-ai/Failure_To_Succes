#property strict
#property script_show_confirm false

// Program 10, Phase 07 — conflicting-bias scenario audit.
// Acceptance criterion: "A constructed conflicting-bias scenario correctly resolves to NEUTRAL."
// Certification requirement: "Scenario test (ConflictingH4H1Bias) passes."
//
// Key finding this scenario had to resolve first: under the default alignment weights (H4=0.50,
// H1=0.30, M15=0.20 -- Program 10 Phase 02), a PURE two-way H4-vs-H1 split can never produce a tie --
// the weighted gap is always exactly 25% (|0.50-0.30|/0.80), far exceeding the 5% neutrality_tolerance
// that triggers CFTSConfirmationTimeframeAlignmentEngine's CONTRADICTORY classification (confirmed
// empirically in Program 10 Phase 04's own Test 2). A genuine weighted tie requires M15 to align WITH
// H1 AGAINST H4: bullish_weight=H1(0.30)+M15(0.20)=0.50 exactly equals bearish_weight=H4(0.50) -- a
// 0% gap, decisively within tolerance. This is still an "H4 vs H1(+M15)" conflict in substance (H4
// disagrees with the combined lower-timeframe view), matching the roadmap's own named scenario.
//
// Second finding worth recording precisely: the engine's actual vocabulary for this outcome is
// CONTRADICTORY, not NEUTRAL as the roadmap's phrasing states. NEUTRAL means "no directional evidence
// at all" (ENUM_FTS_CONFIRMATION_EVIDENCE_NEUTRAL, e.g. all timeframes reporting a ranging market);
// CONTRADICTORY specifically means "genuine, near-balanced directional disagreement" -- a materially
// different situation with its own distinct enum value. This test verifies the FUNCTIONAL intent
// ("no new trade") holds under the actual CONTRADICTORY vocabulary, and records the naming precision
// gap for the certification record without treating it as a defect (see the Phase 07 report).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>

void BuildTfInput(
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const ENUM_FTS_MARKET_TREND trend,
   const datetime evidence_time,
   SFTSConfirmationTimeframeInput &tf_input)
  {
   tf_input.Reset();
   tf_input.symbol=symbol;
   tf_input.timeframe=timeframe;
   tf_input.trend=trend;
   tf_input.evidence_time=evidence_time;
   tf_input.available=true;
   tf_input.valid=true;
  }

void BuildMaxedStructure(const datetime now,SFTSConfirmationStructureEvidence &e)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.trend=FTS_TREND_BULLISH;
   e.latest_break_type=FTS_BREAK_CHOCH;
   e.latest_break_direction=FTS_BREAK_DIRECTION_BULLISH;
   e.evidence_time=now; e.confirmation_bar_time=now; e.break_time=now-100;
   e.broken_level=1.1000; e.confirmation_price=1.1010; e.penetration_distance=0.0005;
   e.evidence_age_bars=1;
   e.bullish=true; e.bearish=false; e.range_bound=false;
   e.close_confirmed=true; e.external_structure=true; e.structure_confirmed=true;
   e.hard_veto=false; e.veto_reason=""; e.valid=true;
  }

void BuildMaxedLiquidity(const datetime now,SFTSConfirmationLiquidityEvidence &e)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.liquidity_event_id=1; e.liquidity_pool_id=1;
   e.event_type=FTS_LIQUIDITY_EVENT_GRAB;
   e.swept_side=FTS_LIQUIDITY_SELL_SIDE;
   e.evidence_time=now;
   e.pool_level=1.0990; e.penetration_price=1.0985; e.rejection_close=1.0995; e.penetration_distance=0.0005;
   e.evidence_age_bars=1;
   e.bullish=true; e.bearish=false;
   e.rejection_event=true; e.continuation_event=false;
   e.structure_confirmed=true; e.confirmed=true; e.contradictory=false; e.valid=true;
  }

void BuildMaxedOrderBlock(const datetime now,SFTSConfirmationOrderBlockEvidence &e)
  {
   e.Reset();
   e.symbol=_Symbol; e.timeframe=PERIOD_H1;
   e.order_block_id=1;
   e.direction=FTS_ORDER_BLOCK_BULLISH;
   e.scope=FTS_ORDER_BLOCK_EXTERNAL;
   e.evidence_time=now; e.confirmation_time=now;
   e.zone_low=1.0950; e.zone_high=1.0980; e.midpoint=1.0965;
   e.score=70.0; e.mitigation_percent=0.0; e.distance_from_market=0.0020;
   e.evidence_age_bars=1;
   e.bullish=true; e.bearish=false;
   e.structure_confirmed=true; e.liquidity_confirmed=true; e.displacement_confirmed=true;
   e.untouched=true; e.targetable=true; e.terminal=false;
   e.committed=false; e.consumed=false; e.accepted=true; e.contradictory=false; e.valid=true;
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

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_ConflictingH4H1Bias");
   string err="";
   const datetime now=TimeCurrent();

   SFTSConfirmationEngineConfig config;
   config.SetDefaults();
   // Defaults exercised: M15 weight=0.20, H1 weight=0.30, H4 weight=0.50, neutrality_tolerance=5%.

   //=====================================================================
   // PART 1 -- the standalone bias engine (CFTSConfirmationTimeframeAlignmentEngine,
   // via CFTSConfirmationEngine::EvaluateBias() in production) correctly
   // resolves a genuine H4-vs-(H1+M15) weighted tie to CONTRADICTORY, not
   // a directional value.
   //=====================================================================
   CFTSConfirmationTimeframeAlignmentEngine bias_engine;
   bool bias_init_ok=bias_engine.Initialize(_Symbol,PERIOD_H1,config,err);
   assert.IsTrue("bias_engine_initializes",bias_init_ok,err);

   SFTSConfirmationTimeframeInput inputs[3];
   BuildTfInput(_Symbol,PERIOD_M15,FTS_TREND_BULLISH,now,inputs[0]); // weight 0.20, WITH H1
   BuildTfInput(_Symbol,PERIOD_H1,FTS_TREND_BULLISH,now,inputs[1]);  // weight 0.30
   BuildTfInput(_Symbol,PERIOD_H4,FTS_TREND_BEARISH,now,inputs[2]);  // weight 0.50, AGAINST H1+M15

   SFTSConfirmationTimeframeAlignmentResult bias_result;
   bool build_ok=bias_engine.BuildAlignment(inputs,3,now,bias_result,err);
   assert.IsTrue("conflicting_bias_build_succeeds",build_ok,err);

   assert.AreEqualDouble("conflicting_bias_weights_exactly_tied",
                         bias_result.alignment.bullish_weight,bias_result.alignment.bearish_weight,0.000001,
                         StringFormat("bullish=%.2f bearish=%.2f",
                                      bias_result.alignment.bullish_weight,bias_result.alignment.bearish_weight));

   assert.IsTrue("conflicting_bias_dominant_direction_is_contradictory",
                 bias_result.alignment.dominant_direction==FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY,
                 StringFormat("actual=%d",(int)bias_result.alignment.dominant_direction));

   assert.IsTrue("conflicting_bias_alignment_class_is_contradictory",
                 bias_result.alignment.alignment==FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY,
                 StringFormat("actual=%d",(int)bias_result.alignment.alignment));

   assert.AreEqualDouble("conflicting_bias_score_is_zero",0.0,bias_result.alignment.alignment_score,0.000001);

   // Functional "no new trade" check: dominant_direction is neither BULLISH nor BEARISH -- any
   // consumer gating a trade decision on a directional bias value correctly finds none here.
   assert.IsTrue("conflicting_bias_not_bullish",
                 bias_result.alignment.dominant_direction!=FTS_CONFIRMATION_EVIDENCE_BULLISH);
   assert.IsTrue("conflicting_bias_not_bearish",
                 bias_result.alignment.dominant_direction!=FTS_CONFIRMATION_EVIDENCE_BEARISH);

   //=====================================================================
   // PART 2 -- feeding this exact, really-computed conflicting alignment
   // into Confirmation's own certified Scoring Engine (Program 11), with
   // every other component simultaneously maxed, correctly REJECTS the
   // setup via the REM-P11-001 veto fix -- regardless of the otherwise-
   // high aggregate score. This proves "conflicting bias -> no new
   // trade" holds end-to-end, not just as a standalone informational
   // value.
   //=====================================================================
   CFTSConfirmationScoringEngine scoring_engine;
   bool scoring_init_ok=scoring_engine.Initialize(_Symbol,PERIOD_H1,config,err);
   assert.IsTrue("scoring_engine_initializes",scoring_init_ok,err);

   SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,structure);
   SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,liquidity);
   SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,order_block);
   SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

   SFTSConfirmationScoringInput scoring_input;
   scoring_input.Reset();
   scoring_input.structure=structure;
   scoring_input.liquidity=liquidity;
   scoring_input.order_block=order_block;
   scoring_input.timeframe_alignment=bias_result.alignment; // the REAL computed conflicting alignment
   scoring_input.context_evidence=context;
   scoring_input.symbol=_Symbol; scoring_input.timeframe=PERIOD_H1; scoring_input.reference_time=now;
   scoring_input.structure_supplied=true;
   scoring_input.liquidity_supplied=true;
   scoring_input.order_block_supplied=true;
   scoring_input.timeframe_alignment_supplied=true;
   scoring_input.context_supplied=true;
   scoring_input.valid=true;

   SFTSConfirmationScoringOperationResult result;
   bool evaluate_ok=scoring_engine.Evaluate(scoring_input,result,err);
   assert.IsTrue("conflicting_bias_evaluate_succeeds",evaluate_ok,err);

   assert.IsTrue("conflicting_bias_breakdown_contradictory",
                 result.confirmation.breakdown.timeframe_alignment.contradictory);
   assert.IsTrue("conflicting_bias_breakdown_hard_veto",
                 result.confirmation.breakdown.timeframe_alignment.hard_veto);
   assert.IsTrue("conflicting_bias_setup_rejected",result.confirmation.rejected,
                StringFormat("score=%.2f valid=%s",result.confirmation.score,
                             result.confirmation.confirmation_valid?"true":"false"));
   assert.IsFalse("conflicting_bias_setup_not_confirmed",result.confirmation.confirmation_valid);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
