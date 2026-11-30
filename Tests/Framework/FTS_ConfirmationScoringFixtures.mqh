#ifndef FTS_CONFIRMATION_SCORING_FIXTURES_MQH
#define FTS_CONFIRMATION_SCORING_FIXTURES_MQH
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>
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


#endif
