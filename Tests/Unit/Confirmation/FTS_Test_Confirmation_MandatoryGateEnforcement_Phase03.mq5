#property strict
#property script_show_confirm false

// Program 11, Phase 03 — mandatory-gate enforcement audit.
// Acceptance criterion: "A constructed high-score, single-failed-gate setup is correctly rejected,
// for every gate." Tests CFTSConfirmationScoringEngine::Evaluate() directly (hand-fed evidence
// fixtures, matching the "engine-isolated fixture" pattern established in Program 13 Phase 03 and
// Program 12 Phase 05), plus SFTSConfirmationContextEvidence's own Validate()/DirectionallyCompatible()
// methods for the narrower entry-zone/structural-range/premium-discount checks Phase 02 identified.
//
// Test design: build a scenario where 3 of the 4 scoring components (Structure/Liquidity/Order
// Block/Timeframe Alignment) are at maximum score, and the 4th is deliberately marked contradictory
// (a "failed gate") while STILL carrying its own maximum underlying evidence quality -- i.e. the
// contradiction is real, but nothing about the evidence itself is weak. This isolates whether the
// veto/penalty mechanism is score-independent (as the roadmap requires) or merely a fixed penalty
// that a sufficiently high aggregate score can outweigh.
//
// REM-P11-001: first run of this test (2026-07-25) found ScoreLiquidity()/ScoreOrderBlock()/
// ScoreTimeframeAlignment() each hard-coded hard_veto=false unconditionally, so tests B/C/D all
// produced CONFIRMED despite a contradictory gate. Fixed same-session by adding
// liquidity_has_veto_authority/order_block_has_veto_authority/timeframe_alignment_has_veto_authority
// config toggles (default true) mirroring Structure's own structure_has_veto_authority pattern.
// Tests B/C/D below assert the POST-FIX behavior (REJECTED regardless of score); Test J confirms the
// authority toggle itself, proving the pre-fix soft-penalty-only behavior is still reachable when a
// caller explicitly disables it.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>

//+------------------------------------------------------------------+
//| Build a maximum-score, non-contradictory, bullish Structure      |
//| evidence fixture (weighted contribution = 35.0 at default weight)|
//+------------------------------------------------------------------+
void BuildMaxedStructure(const datetime now,const bool hard_veto,SFTSConfirmationStructureEvidence &e)
  {
   e.Reset();
   e.symbol                  = _Symbol;
   e.timeframe                = PERIOD_H1;
   e.trend                    = FTS_TREND_BULLISH;
   e.latest_break_type        = FTS_BREAK_CHOCH;
   e.latest_break_direction   = FTS_BREAK_DIRECTION_BULLISH;
   e.evidence_time            = now;
   e.confirmation_bar_time    = now;
   e.break_time               = now-100;
   e.broken_level             = 1.1000;
   e.confirmation_price       = 1.1010;
   e.penetration_distance     = 0.0005;
   e.evidence_age_bars        = 1;
   e.bullish                  = true;
   e.bearish                  = false;
   e.range_bound              = false;
   e.close_confirmed          = true;
   e.external_structure       = true;
   e.structure_confirmed      = true;
   e.hard_veto                = hard_veto;
   e.veto_reason              = hard_veto ? "test-injected hard veto" : "";
   e.valid                    = true;
  }

//+------------------------------------------------------------------+
//| Build a maximum-score, bullish Liquidity evidence fixture        |
//| (weighted contribution = 25.0 at default weight)                 |
//+------------------------------------------------------------------+
void BuildMaxedLiquidity(const datetime now,const bool contradictory,SFTSConfirmationLiquidityEvidence &e)
  {
   e.Reset();
   e.symbol               = _Symbol;
   e.timeframe             = PERIOD_H1;
   e.liquidity_event_id    = 1;
   e.liquidity_pool_id     = 1;
   e.event_type            = FTS_LIQUIDITY_EVENT_GRAB;
   e.swept_side            = FTS_LIQUIDITY_SELL_SIDE;
   e.evidence_time         = now;
   e.pool_level            = 1.0990;
   e.penetration_price     = 1.0985;
   e.rejection_close       = 1.0995;
   e.penetration_distance  = 0.0005;
   e.evidence_age_bars     = 1;
   e.bullish               = true;
   e.bearish               = false;
   e.rejection_event       = true;
   e.continuation_event    = false;
   e.structure_confirmed   = true;
   e.confirmed             = true;
   e.contradictory         = contradictory;
   e.valid                 = true;
  }

//+------------------------------------------------------------------+
//| Build a maximum-score, bullish Order Block evidence fixture      |
//| (weighted contribution = 25.0 at default weight)                 |
//+------------------------------------------------------------------+
void BuildMaxedOrderBlock(const datetime now,const bool contradictory,SFTSConfirmationOrderBlockEvidence &e)
  {
   e.Reset();
   e.symbol                  = _Symbol;
   e.timeframe                = PERIOD_H1;
   e.order_block_id           = 1;
   e.direction                = FTS_ORDER_BLOCK_BULLISH;
   e.scope                    = FTS_ORDER_BLOCK_EXTERNAL;
   e.evidence_time            = now;
   e.confirmation_time        = now;
   e.zone_low                 = 1.0950;
   e.zone_high                = 1.0980;
   e.midpoint                 = 1.0965;
   e.score                    = 70.0;
   e.mitigation_percent       = 0.0;
   e.distance_from_market     = 0.0020;
   e.evidence_age_bars        = 1;
   e.bullish                  = true;
   e.bearish                  = false;
   e.structure_confirmed      = true;
   e.liquidity_confirmed      = true;
   e.displacement_confirmed   = true;
   e.untouched                = true;
   e.targetable               = true;
   e.terminal                 = false;
   e.committed                = false;
   e.consumed                 = false;
   e.accepted                 = true;
   e.contradictory            = contradictory;
   e.valid                    = true;
  }

//+------------------------------------------------------------------+
//| Build a maximum-score, bullish Timeframe Alignment fixture       |
//| (weighted contribution = 15.0 at default weight)                 |
//+------------------------------------------------------------------+
void BuildMaxedTimeframeAlignment(const bool contradictory,SFTSConfirmationTimeframeAlignment &a)
  {
   a.Reset();
   a.alignment              = contradictory ? FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY : FTS_CONFIRMATION_ALIGNMENT_FULL;
   a.dominant_direction      = FTS_CONFIRMATION_EVIDENCE_BULLISH;
   a.configured_count        = 0;
   a.available_count         = 0;
   a.bullish_count           = 0;
   a.bearish_count           = 0;
   a.neutral_count           = 0;
   a.contradiction_count     = 0;
   a.bullish_weight          = 1.0;
   a.bearish_weight          = 0.0;
   a.neutral_weight          = 0.0;
   a.total_available_weight  = 1.0;
   a.alignment_score         = 1.0;
   a.valid                   = true;
  }

//+------------------------------------------------------------------+
//| Build a minimally-valid, committed Part 6G context fixture.      |
//| No active FVG, no dealing range -- keeps entry-zone/structural-  |
//| range checks trivially satisfied for the scoring-arithmetic      |
//| tests (A-E); dedicated fixtures for those checks are built       |
//| separately (F-I).                                                |
//+------------------------------------------------------------------+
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

//+------------------------------------------------------------------+
//| Assemble a full scoring scoring_input from the four component fixtures.  |
//+------------------------------------------------------------------+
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
   CFTSTestAssert assert("FTS_Test_Confirmation_MandatoryGateEnforcement_Phase03");
   string err="";

   const datetime now = TimeCurrent();

   SFTSConfirmationEngineConfig config;
   config.SetDefaults();
   // Defaults exercised: structure_weight=35, liquidity_weight=25, order_block_weight=25,
   // timeframe_alignment_weight=15, confirmation_threshold=60, contradiction_penalty=20,
   // structure_has_veto_authority=true.

   CFTSConfirmationScoringEngine engine;
   bool init_ok = engine.Initialize(_Symbol,PERIOD_H1,config,err);
   assert.IsTrue("scoring_engine_initializes",init_ok,err);

   //=====================================================================
   // TEST A (positive control) -- Structure hard veto rejects regardless
   // of every other component being simultaneously maxed to 100.
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,true,structure);   // veto=true
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,false,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,false,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(false,alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

      SFTSConfirmationScoringOperationResult result;
      bool ok = engine.Evaluate(scoring_input,result,err);

      assert.IsTrue("A_structure_veto_evaluate_succeeds",ok,err);
      assert.IsTrue("A_structure_veto_breakdown_hard_veto",result.confirmation.breakdown.structure.hard_veto);
      assert.IsTrue("A_structure_veto_structural_veto_flag",result.confirmation.structural_veto);
      assert.IsTrue("A_structure_veto_rejected_regardless_of_score",result.confirmation.rejected,
                    StringFormat("score=%.2f direction=%d",result.confirmation.score,(int)result.confirmation.direction));
      assert.IsFalse("A_structure_veto_not_confirmation_valid",result.confirmation.confirmation_valid);
   }

   //=====================================================================
   // TEST B -- Liquidity marked contradictory (a "failed" liquidity-event
   // gate) while every component, INCLUDING Liquidity's own underlying
   // evidence quality, is simultaneously maxed. REM-P11-001 FIX: Liquidity
   // now carries independent veto authority (liquidity_has_veto_authority,
   // default true), mirroring Structure's own pattern -- a contradictory
   // liquidity event must reject regardless of the aggregate score.
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,false,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,true,liquidity);    // contradictory=true
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,false,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(false,alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

      SFTSConfirmationScoringOperationResult result;
      bool ok = engine.Evaluate(scoring_input,result,err);

      assert.IsTrue("B_liquidity_contradiction_evaluate_succeeds",ok,err);
      assert.IsTrue("B_liquidity_contradiction_breakdown_contradictory",result.confirmation.breakdown.liquidity.contradictory);
      // REM-P11-001 fix under test: this is now TRUE (was hard-coded false before the fix).
      assert.IsTrue("B_liquidity_contradiction_breakdown_hard_veto",result.confirmation.breakdown.liquidity.hard_veto);
      // Score arithmetic is unchanged by the fix (still computed before the decision branches) --
      // still lands at 60.0 -- but the DECISION no longer depends on it clearing the threshold.
      assert.AreEqualDouble("B_liquidity_contradiction_score_is_60",60.0,result.confirmation.score,0.01,
                            StringFormat("rejected=%s valid=%s",result.confirmation.rejected?"true":"false",
                                         result.confirmation.confirmation_valid?"true":"false"));
      assert.IsTrue("B_liquidity_contradiction_now_correctly_rejects",result.confirmation.rejected,
                    "expected REJECTED regardless of score after REM-P11-001 fix");
      assert.IsFalse("B_liquidity_contradiction_not_confirmation_valid",result.confirmation.confirmation_valid);
   }

   //=====================================================================
   // TEST C -- Order Block marked contradictory, same pattern as B.
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,false,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,false,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,true,order_block); // contradictory=true
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(false,alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

      SFTSConfirmationScoringOperationResult result;
      bool ok = engine.Evaluate(scoring_input,result,err);

      assert.IsTrue("C_order_block_contradiction_evaluate_succeeds",ok,err);
      assert.IsTrue("C_order_block_contradiction_breakdown_contradictory",result.confirmation.breakdown.order_block.contradictory);
      assert.IsTrue("C_order_block_contradiction_breakdown_hard_veto",result.confirmation.breakdown.order_block.hard_veto);
      assert.AreEqualDouble("C_order_block_contradiction_score_is_60",60.0,result.confirmation.score,0.01);
      assert.IsTrue("C_order_block_contradiction_now_correctly_rejects",result.confirmation.rejected,
                    "expected REJECTED regardless of score after REM-P11-001 fix");
      assert.IsFalse("C_order_block_contradiction_not_confirmation_valid",result.confirmation.confirmation_valid);
   }

   //=====================================================================
   // TEST D -- Timeframe Alignment marked CONTRADICTORY, same pattern.
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,false,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,false,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,false,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(true,alignment); // contradictory
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

      SFTSConfirmationScoringOperationResult result;
      bool ok = engine.Evaluate(scoring_input,result,err);

      assert.IsTrue("D_timeframe_alignment_contradiction_evaluate_succeeds",ok,err);
      assert.IsTrue("D_timeframe_alignment_contradiction_breakdown_contradictory",result.confirmation.breakdown.timeframe_alignment.contradictory);
      assert.IsTrue("D_timeframe_alignment_contradiction_breakdown_hard_veto",result.confirmation.breakdown.timeframe_alignment.hard_veto);
      assert.AreEqualDouble("D_timeframe_alignment_contradiction_score_is_60",60.0,result.confirmation.score,0.01);
      assert.IsTrue("D_timeframe_alignment_contradiction_now_correctly_rejects",result.confirmation.rejected,
                    "expected REJECTED regardless of score after REM-P11-001 fix");
      assert.IsFalse("D_timeframe_alignment_contradiction_not_confirmation_valid",result.confirmation.confirmation_valid);
   }

   //=====================================================================
   // TEST J -- veto-authority toggle: with liquidity_has_veto_authority
   // explicitly disabled, the pre-fix (soft-penalty-only) behavior is
   // still reachable for backward compatibility -- mirrors Structure's
   // own structure_has_veto_authority toggle semantics exactly.
   //=====================================================================
   {
      SFTSConfirmationEngineConfig no_veto_config;
      no_veto_config.SetDefaults();
      no_veto_config.liquidity_has_veto_authority = false;

      CFTSConfirmationScoringEngine no_veto_engine;
      string init_err="";
      bool init_ok2 = no_veto_engine.Initialize(_Symbol,PERIOD_H1,no_veto_config,init_err);
      assert.IsTrue("J_no_veto_engine_initializes",init_ok2,init_err);

      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,false,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,true,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,false,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(false,alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

      SFTSConfirmationScoringOperationResult result;
      bool ok = no_veto_engine.Evaluate(scoring_input,result,err);

      assert.IsTrue("J_no_veto_evaluate_succeeds",ok,err);
      assert.IsFalse("J_no_veto_breakdown_hard_veto",result.confirmation.breakdown.liquidity.hard_veto);
      assert.IsTrue("J_no_veto_still_confirms_when_authority_disabled",result.confirmation.confirmation_valid,
                    "with liquidity_has_veto_authority=false, behavior must match pre-fix (soft-penalty-only)");
   }

   //=====================================================================
   // TEST E (sanity baseline) -- all four components maxed, none
   // contradictory. Confirms the fixtures themselves compute the
   // expected weighted contributions (35+25+25+15=100) before trusting
   // tests B/C/D's arithmetic.
   //=====================================================================
   {
      SFTSConfirmationStructureEvidence  structure;  BuildMaxedStructure(now,false,structure);
      SFTSConfirmationLiquidityEvidence  liquidity;  BuildMaxedLiquidity(now,false,liquidity);
      SFTSConfirmationOrderBlockEvidence order_block;BuildMaxedOrderBlock(now,false,order_block);
      SFTSConfirmationTimeframeAlignment alignment;  BuildMaxedTimeframeAlignment(false,alignment);
      SFTSConfirmationContextEvidence    context;    BuildValidContext(now,context);

      SFTSConfirmationScoringInput scoring_input;
      BuildScoringInput(now,structure,liquidity,order_block,alignment,context,scoring_input);

      SFTSConfirmationScoringOperationResult result;
      bool ok = engine.Evaluate(scoring_input,result,err);

      assert.IsTrue("E_baseline_evaluate_succeeds",ok,err);
      assert.AreEqualDouble("E_baseline_score_is_100",100.0,result.confirmation.score,0.01);
      assert.IsTrue("E_baseline_confirms",result.confirmation.confirmation_valid,err);
      assert.IsTrue("E_baseline_buy_confirmed",result.confirmation.buy_confirmed);
   }

   //=====================================================================
   // TEST F -- SFTSConfirmationContextEvidence::Validate() on a fully
   // valid, minimal (no FVG, no dealing range) context.
   //=====================================================================
   {
      SFTSConfirmationContextEvidence context;
      BuildValidContext(now,context);
      string context_error="";
      bool ok = context.Validate(context_error);
      assert.IsTrue("F_valid_minimal_context_passes",ok,context_error);
   }

   //=====================================================================
   // TEST G -- structural-range/premium-discount self-consistency:
   // dealing_range_available=true with equilibrium price outside the
   // range must fail Validate() ("structural range" / "premium/discount
   // location" gate, Phase 02 gate #7/#8).
   //=====================================================================
   {
      SFTSConfirmationContextEvidence context;
      BuildValidContext(now,context);
      context.dealing_range_available = true;
      context.dealing_range_committed = true;
      context.dealing_range_invalidated = false;
      context.dealing_range_id = 1;
      context.dealing_range_low = 1.0900;
      context.dealing_range_high = 1.1000;
      context.equilibrium_price = 1.1500; // deliberately outside [low,high]
      context.market_context_location = FTS_CONTEXT_LOCATION_DISCOUNT;

      string context_error="";
      bool ok = context.Validate(context_error);
      assert.IsFalse("G_inconsistent_dealing_range_fails_validate",ok);
      assert.AreEqualString("G_inconsistent_dealing_range_reason",
                            "Committed premium/discount context is invalid.",context_error);
   }

   {
      // Same gate, the well-formed control: equilibrium correctly inside range must pass.
      SFTSConfirmationContextEvidence context;
      BuildValidContext(now,context);
      context.dealing_range_available = true;
      context.dealing_range_committed = true;
      context.dealing_range_invalidated = false;
      context.dealing_range_id = 1;
      context.dealing_range_low = 1.0900;
      context.dealing_range_high = 1.1000;
      context.equilibrium_price = 1.0950;
      context.market_context_location = FTS_CONTEXT_LOCATION_DISCOUNT;

      string context_error="";
      bool ok = context.Validate(context_error);
      assert.IsTrue("G_consistent_dealing_range_passes",ok,context_error);
   }

   //=====================================================================
   // TEST H/I -- entry-zone gate (DirectionallyCompatible): an active,
   // directionally-committed FVG must match the confirmation direction.
   //=====================================================================
   {
      SFTSConfirmationContextEvidence context;
      BuildValidContext(now,context);
      context.active_fvg_count        = 1;
      context.bullish_fvg_count       = 0;
      context.bearish_fvg_count       = 1;
      context.selected_fvg_id         = 1;
      context.selected_fvg_fingerprint= "fvg-selected-1";
      context.selected_fvg_direction  = FTS_FVG_BEARISH;
      context.selected_fvg_state      = FTS_FVG_STATE_ACTIVE;
      context.selected_fvg_active     = true;
      context.selected_fvg_partially_filled = false;
      context.selected_fvg_invalidated = false;

      assert.IsFalse("H_bearish_fvg_incompatible_with_buy",
                     context.DirectionallyCompatible(FTS_CONFIRMATION_BUY));
      assert.IsTrue("I_bearish_fvg_compatible_with_sell",
                    context.DirectionallyCompatible(FTS_CONFIRMATION_SELL));
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
