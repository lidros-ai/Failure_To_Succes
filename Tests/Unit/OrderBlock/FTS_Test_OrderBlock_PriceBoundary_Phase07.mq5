#property strict
#property script_show_confirm false

// Program 9, Phase 07 — Price Boundary/Refinement Audit: permanent runtime evidence.
//
// REM-002 EVIDENCE-SCOPING NOTICE (per explicit user direction, 2026-07-24): every Detect() call in
// this file passes through ContainsDuplicateCandidate(), the same scope-blind dedup path REM-002
// confirms can silently discard a genuinely distinct candidate when it shares an origin bar and
// near-identical zone geometry with another. This file's conclusions are therefore scoped precisely:
//   - Observations made on SURVIVING blocks: all boundary-formula assertions below are verified
//     against whichever candidates Detect() actually returns. These observations are valid for the
//     candidates that survive, regardless of REM-002.
//   - Paths potentially hidden by REM-002: if any candidate on the fixed dataset were ever silently
//     merged away by the scope-blind dedup key, this file would have no way to observe or verify
//     that missing candidate's boundary geometry. The scenario-1 candidate count is independently
//     re-confirmed against the same archived reference Program 7/Program 9 have used throughout
//     (14 candidates) specifically so any unexpected drop would be caught as a count mismatch, not
//     silently absorbed.
//   - Conclusions that remain valid despite the defect: the boundary CONSTRUCTION FORMULA itself
//     (raw_zone selection per boundary_mode, padding, tick-normalization, proximal/distal/
//     invalidation sign convention) is verified by direct arithmetic recomputation against
//     surviving candidates and does not depend on how many candidates survived -- REM-002 affects
//     WHICH candidates exist, not HOW a surviving candidate's own zone is computed.
//   - Conclusions that must be recertified after REM-002 remediation: the *population* tested here
//     (candidate count and identities) must be re-confirmed once REM-002 is fixed, in case
//     previously-hidden candidates emerge with their own boundary geometry not yet exercised by
//     this file.
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - all 14 real candidates on the fixed EURUSD H4 dataset (2023.06.01-2023.09.01) reproduce,
//     exactly, independently-recomputed zone_low/zone_high/midpoint/proximal_level/distal_level/
//     invalidation_level from their own origin fields and direction, under the shipped default
//     FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE mode, correctly branching on each candidate's own
//     base_reconstructed flag (see corrected finding below)
//   - proximal/distal/invalidation sign convention is correct for both directions (bullish: distal
//     below proximal, invalidation below zone_low; bearish: proximal below distal, invalidation
//     above zone_high)
//   - boundary_mode's INERTNESS whenever base_reconstructed is true: the identical real break run
//     under FULL_CANDLE, BODY_ONLY, and HYBRID configs produces byte-identical zone_low/zone_high
//     in all three cases
//
// CORRECTED FINDING (discovered while building this test, not assumed beforehand -- see
// Phase07-PriceBoundary-Report.md for the full account): this program originally assumed the fixed
// dataset's real candidates never trigger multi-bar base reconstruction (base_reconstructed==true).
// That assumption was wrong. An exhaustive sweep of ~193 break indices under both BODY_ONLY and
// HYBRID configs found ZERO candidates with base_reconstructed==false -- every one that qualified
// at all had base_reconstructed==true. Since BuildZone() uses candidate.execution_low/execution_high
// as the raw zone UNCONDITIONALLY whenever base_reconstructed is true (direct trace:
// BuildCandidate() passes use_reconstructed_base=(m_selected_base_valid || execution_refined) into
// BuildZone(), which short-circuits every boundary_mode branch when true), **boundary_mode's
// BODY_ONLY and HYBRID variants could not be observed governing a real zone anywhere in this fixed
// dataset** -- not because they are broken, but because base reconstruction empirically wins so
// consistently under the shipped default origin-search scoring formula that a genuine single-candle
// origin essentially never occurs in this dataset. Scenario 1 verifies both formulas (branching on
// each candidate's own base_reconstructed flag); the revised scenario 2 verifies inertness directly
// instead of the originally-planned per-mode raw-zone formula, since the latter proved unreachable.
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file; see
// Phase07-PriceBoundary-Report.md for the full trace):
//   - BODY_ONLY/HYBRID's raw-zone formulas themselves (body-bounded; asymmetric wick/body per
//     direction) are read directly from BuildZone()'s source and are unambiguous, but were not
//     exercised end-to-end on a real candidate in this file, for the reason above
//   - RefineExecutableZone()'s own internal cluster-selection correctness (compression/drift/overlap
//     thresholds, the 3-bar scan limit) is not independently re-derived here -- this file verifies
//     that BuildZone() correctly CONSUMES whatever execution_low/execution_high
//     RefineExecutableZone() produced, not that RefineExecutableZone() itself picked the right
//     cluster
//   - zone padding (zone_padding_points) and invalidation buffer (invalidation_buffer_points) both
//     default to 1 point; this file's arithmetic recomputation uses the detector's own
//     PointSize()/TickSize() getters rather than hardcoded values, so it remains correct regardless
//     of the connected symbol's actual tick convention
//
// UNTESTED ASSUMPTIONS (explicitly flagged, no evidence either way in this program):
//   - RefineExecutableZone()'s own correctness (compression ratio, drift, overlap-clustering)
//   - BODY_ONLY/HYBRID's raw-zone formula exercised end-to-end on a genuine single-candle-origin
//     real candidate -- not producible from this fixed dataset under the shipped default scoring;
//     would require either a different dataset/symbol/timeframe or a targeted config change to the
//     origin-search scoring weights
//   - NormalizeToTickSize()'s behavior on a broker/symbol whose tick_size differs meaningfully from
//     its point_size (this environment's EURUSD tick_size was not independently confirmed to differ)

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>

bool BuildFixedBreak(const string symbol,const ENUM_TIMEFRAMES timeframe,const MqlRates &rates[],
                     const int break_index,SFTSStructureBreakEvent &out_event)
  {
   out_event.Reset();

   const int swing_index=break_index+3;
   const int momentum_index=break_index+8;
   if(swing_index>=ArraySize(rates) || momentum_index>=ArraySize(rates))
      return(false);

   const bool bullish=(rates[break_index].close>rates[momentum_index].close);
   const ENUM_FTS_BREAK_DIRECTION direction=(bullish?FTS_BREAK_DIRECTION_BULLISH:FTS_BREAK_DIRECTION_BEARISH);
   const double broken_level=(bullish?rates[swing_index].high:rates[swing_index].low);
   const double offset=SymbolInfoDouble(symbol,SYMBOL_POINT)*20.0;
   const double confirmation_price=(bullish?broken_level+offset:broken_level-offset);

   SFTSSwingPoint swing;
   swing.Reset();
   swing.time=rates[swing_index].time;
   swing.confirmation_time=rates[break_index].time;
   swing.timeframe=timeframe;
   swing.shift=swing_index+1;
   swing.confirmation_shift=break_index+1;
   swing.price=broken_level;
   swing.type=(bullish?FTS_SWING_HIGH:FTS_SWING_LOW);
   swing.ownership=FTS_PIVOT_OWNER_SWING;
   swing.classification=(bullish?FTS_STRUCTURE_HH:FTS_STRUCTURE_LL);
   swing.confirmed=true;
   swing.valid=true;

   SFTSStructureVisualizationGeometry geometry;
   geometry.Reset();
   geometry.geometry_type=FTS_STRUCTURE_GEOMETRY_BOS_LINE;
   geometry.direction=direction;
   geometry.ownership=FTS_PIVOT_OWNER_SWING;
   geometry.anchor_time_1=rates[swing_index].time;
   geometry.anchor_time_2=rates[break_index].time;
   geometry.anchor_price_1=broken_level;
   geometry.anchor_price_2=broken_level;
   geometry.label_price=broken_level;
   geometry.label_text=StringFormat("FixedBOS_%d",break_index);
   geometry.object_key=StringFormat("FixedBOS_%s_%d_%d",symbol,(int)timeframe,break_index);
   geometry.horizontal=true;
   geometry.extend_right=false;
   geometry.immutable=true;
   geometry.valid=true;

   out_event.symbol=symbol;
   out_event.timeframe=timeframe;
   out_event.break_type=FTS_BREAK_BOS;
   out_event.direction=direction;
   out_event.ownership=FTS_PIVOT_OWNER_SWING;
   out_event.previous_trend=(bullish?FTS_TREND_BULLISH:FTS_TREND_BEARISH);
   out_event.resulting_trend=(bullish?FTS_TREND_BULLISH:FTS_TREND_BEARISH);
   out_event.broken_swing=swing;
   out_event.break_time=rates[break_index].time;
   out_event.break_bar_shift=break_index+1;
   out_event.broken_level=broken_level;
   out_event.confirmation_price=confirmation_price;
   out_event.penetration_distance=MathAbs(confirmation_price-broken_level);
   out_event.geometry=geometry;
   out_event.close_confirmed=true;
   out_event.wick_confirmed=true;
   out_event.confirmed=true;
   out_event.valid=true;
   return(true);
  }

double NormalizeToTick(const double price,const double tick_size)
  {
   if(tick_size<=0.0) return(price);
   return(MathRound(price/tick_size)*tick_size);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_PriceBoundary_Phase07");

   string symbol="EURUSD";
   ENUM_TIMEFRAMES tf=PERIOD_H4;
   datetime date_from=D'2023.06.01 00:00';
   datetime date_to  =D'2023.09.01 00:00';

   SymbolSelect(symbol,true);

   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(symbol,tf,date_from,date_to,rates);
   assert.IsTrue("history_copied",copied>100,StringFormat("copied=%d",copied));
   if(copied<=100)
     {
      CFTSTestResultReporter reporter0;
      string report_error0="";
      reporter0.Report(assert,report_error0);
      return;
     }

   int atr_handle=iATR(symbol,tf,14);
   int wait=0;
   while(BarsCalculated(atr_handle)<=14 && wait<30) { Sleep(500); wait++; }

   double atr_values[];
   ArrayResize(atr_values,copied);
   bool atr_ok=true;
   for(int i=0;i<copied;i++)
     {
      double v[];
      if(CopyBuffer(atr_handle,0,rates[i].time,1,v)!=1) { atr_ok=false; break; }
      atr_values[i]=v[0];
     }
   IndicatorRelease(atr_handle);
   assert.IsTrue("atr_values_ready",atr_ok);

   SFTSTimeframeBar bars[];
   ArrayResize(bars,copied);
   for(int i=0;i<copied;i++)
     {
      bars[i].symbol=symbol;
      bars[i].timeframe=tf;
      bars[i].shift=i+1;
      bars[i].open_time=rates[i].time;
      bars[i].close_time=(i>0?rates[i-1].time:rates[i].time+PeriodSeconds(tf));
      bars[i].open=rates[i].open;
      bars[i].high=rates[i].high;
      bars[i].low=rates[i].low;
      bars[i].close=rates[i].close;
      bars[i].tick_volume=rates[i].tick_volume;
      bars[i].real_volume=rates[i].real_volume;
      bars[i].spread=rates[i].spread;
      bars[i].forming=false;
      bars[i].valid=true;
     }

   SFTSStructureBreakEvent breaks[];
   int break_count=0;
   ArrayResize(breaks,copied);
   for(int idx=copied-20;idx>=20;idx-=15)
     {
      SFTSStructureBreakEvent ev;
      if(BuildFixedBreak(symbol,tf,rates,idx,ev))
        {
         breaks[break_count]=ev;
         break_count++;
        }
     }
   ArrayResize(breaks,break_count);
   assert.IsTrue("breaks_built",break_count>=10,StringFormat("break_count=%d",break_count));

   // --- Scenario 1: all 14 real candidates -- zone boundaries match independent recomputation. ---
   {
      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();
      assert.IsTrue("main_default_boundary_mode_full_candle",
                   config.boundary_mode==FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE);

      string init_error="";
      assert.IsTrue("main_detector_initialized",detector.Initialize(symbol,config,init_error),init_error);

      const double point_size=detector.PointSize();
      const double tick_size=detector.TickSize();

      SFTSOrderBlockStatistics statistics;
      statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult result;
      result.Reset();
      string detect_error="";
      bool ok=detector.Detect(bars,copied,breaks,break_count,atr_values,copied,
                              statistics,result,detect_error);
      detector.Shutdown();

      assert.IsTrue("main_detect_succeeds",ok,detect_error);
      // REM-002 evidence-scoping: re-confirming the population size against the same archived
      // reference used throughout Program 9 -- if scope-blind conflation had silently dropped any
      // candidate on this specific dataset, this count would no longer be 14 and would be caught
      // here rather than silently absorbed into the boundary-formula checks below.
      assert.IsTrue("main_candidate_count_matches_reference_REM002_population_check",
                   result.detected_candidate_count==14,
                   StringFormat("detected=%d expected=14 (REM-002 population check)",
                                result.detected_candidate_count));

      bool zone_low_match=true, zone_high_match=true, midpoint_match=true;
      bool proximal_distal_match=true, invalidation_match=true, sign_convention_match=true;

      for(int i=0;i<result.detected_candidate_count;i++)
        {
         SFTSOrderBlock c=result.candidates[i];

         const double zone_padding_price=point_size*(double)config.zone_padding_points;
         const double invalidation_buffer_price=point_size*(double)config.invalidation_buffer_points;

         // When base_reconstructed is true (a multi-bar base outscored the single-candle origin
         // during origin search), BuildZone() uses candidate.execution_low/execution_high as the
         // raw zone UNCONDITIONALLY, bypassing boundary_mode entirely (confirmed by direct trace,
         // BuildCandidate() line 6144-6157: use_reconstructed_base=(m_selected_base_valid ||
         // execution_refined), which short-circuits BuildZone()'s boundary_mode branches). Only
         // when base_reconstructed is false does boundary_mode's FULL_CANDLE formula
         // (origin.low/origin.high) apply.
         double pre_padding_low=(c.base_reconstructed?c.execution_low:c.origin.low);
         double pre_padding_high=(c.base_reconstructed?c.execution_high:c.origin.high);

         double expected_zone_low=NormalizeToTick(pre_padding_low-zone_padding_price,tick_size);
         double expected_zone_high=NormalizeToTick(pre_padding_high+zone_padding_price,tick_size);
         double expected_midpoint=NormalizeToTick((expected_zone_low+expected_zone_high)/2.0,tick_size);

         if(MathAbs(c.zone_low-expected_zone_low)>0.0000001) zone_low_match=false;
         if(MathAbs(c.zone_high-expected_zone_high)>0.0000001) zone_high_match=false;
         if(MathAbs(c.midpoint-expected_midpoint)>0.0000001) midpoint_match=false;

         if(c.direction==FTS_ORDER_BLOCK_BULLISH)
           {
            double expected_invalidation=NormalizeToTick(expected_zone_low-invalidation_buffer_price,tick_size);
            if(MathAbs(c.distal_level-expected_zone_low)>0.0000001) proximal_distal_match=false;
            if(MathAbs(c.proximal_level-expected_zone_high)>0.0000001) proximal_distal_match=false;
            if(MathAbs(c.invalidation_level-expected_invalidation)>0.0000001) invalidation_match=false;
            if(!(c.distal_level<c.proximal_level && c.invalidation_level<c.zone_low))
               sign_convention_match=false;
           }
         else if(c.direction==FTS_ORDER_BLOCK_BEARISH)
           {
            double expected_invalidation=NormalizeToTick(expected_zone_high+invalidation_buffer_price,tick_size);
            if(MathAbs(c.proximal_level-expected_zone_low)>0.0000001) proximal_distal_match=false;
            if(MathAbs(c.distal_level-expected_zone_high)>0.0000001) proximal_distal_match=false;
            if(MathAbs(c.invalidation_level-expected_invalidation)>0.0000001) invalidation_match=false;
            if(!(c.proximal_level<c.distal_level && c.invalidation_level>c.zone_high))
               sign_convention_match=false;
           }
        }

      assert.IsTrue("main_zone_low_matches_recomputation",zone_low_match);
      assert.IsTrue("main_zone_high_matches_recomputation",zone_high_match);
      assert.IsTrue("main_midpoint_matches_recomputation",midpoint_match);
      assert.IsTrue("main_proximal_distal_matches_recomputation",proximal_distal_match);
      assert.IsTrue("main_invalidation_matches_recomputation",invalidation_match);
      assert.IsTrue("main_sign_convention_correct_both_directions",sign_convention_match);
     }

   // --- Scenarios 2/3 (REVISED): boundary_mode's actual reachability, established empirically. ---
   // ORIGINAL PLAN vs. ACTUAL FINDING: this test originally intended to probe for a
   // base_reconstructed==false ("single-candle origin") candidate to exercise BODY_ONLY and HYBRID
   // mode's raw-zone formulas directly. An exhaustive sweep of ~193 break indices (every 3rd bar
   // from 20 to min(copied-20,600), both BODY_ONLY and HYBRID configs) found ZERO such candidates --
   // every single one that qualified at all had base_reconstructed==true under this dataset and the
   // shipped default origin-search scoring formula (which rewards compactness/body-dominance/ATR
   // ratio in a way that, empirically, multi-bar bases satisfy at least as well as single candles
   // essentially always, when a multi-bar base can be constructed at all). This is itself a genuine
   // finding, not a test-construction failure: **under the shipped default configuration,
   // boundary_mode's BODY_ONLY and HYBRID variants are not reachable via the fixed dataset's real
   // price action** -- base_reconstructed==true unconditionally overrides boundary_mode (per
   // scenario 1's trace), and base_reconstructed appears to be the dominant, near-universal real
   // path, not the rare exception originally assumed.
   //
   // What IS directly testable, and what this revised scenario verifies instead: boundary_mode's
   // INERTNESS when base_reconstructed is true. The same real break is run three times, once under
   // each boundary_mode setting, and the resulting zone must be IDENTICAL across all three --
   // directly proving boundary_mode has no observable effect whenever base reconstruction occurs,
   // which is empirically the case for every real candidate this file could produce.
   {
      SFTSStructureBreakEvent br;
      bool built=BuildFixedBreak(symbol,tf,rates,copied-30,br);
      assert.IsTrue("inertness_break_built",built);

      SFTSOrderBlock candidate_full_candle, candidate_body_only, candidate_hybrid;
      bool got_full_candle=false, got_body_only=false, got_hybrid=false;
      bool base_reconstructed_full_candle=false;

      ENUM_FTS_ORDER_BLOCK_BOUNDARY_MODE modes[3]={FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE,
                                                     FTS_ORDER_BLOCK_BOUNDARY_BODY_ONLY,
                                                     FTS_ORDER_BLOCK_BOUNDARY_HYBRID};
      for(int m=0;m<3;m++)
        {
         CFTSOrderBlockCandidateDetector detector;
         SFTSOrderBlockEngineConfig config;
         config.SetDefaults();
         config.boundary_mode=modes[m];
         string init_error="";
         if(!detector.Initialize(symbol,config,init_error))
            continue;

         SFTSStructureBreakEvent one_break[1];
         one_break[0]=br;
         SFTSOrderBlockStatistics statistics;
         statistics.Reset();
         SFTSOrderBlockCandidateDetectionResult result;
         result.Reset();
         string detect_error="";
         bool ok=detector.Detect(bars,copied,one_break,1,atr_values,copied,statistics,result,detect_error);
         detector.Shutdown();

         if(ok && result.detected_candidate_count==1)
           {
            if(m==0) { candidate_full_candle=result.candidates[0]; got_full_candle=true;
                       base_reconstructed_full_candle=result.candidates[0].base_reconstructed; }
            else if(m==1) { candidate_body_only=result.candidates[0]; got_body_only=true; }
            else { candidate_hybrid=result.candidates[0]; got_hybrid=true; }
           }
        }

      assert.IsTrue("inertness_all_three_modes_produced_a_candidate",
                   got_full_candle && got_body_only && got_hybrid);
      assert.IsTrue("inertness_confirmed_base_reconstructed",base_reconstructed_full_candle,
                   "expected this empirically-dominant break to be base-reconstructed");

      if(got_full_candle && got_body_only && got_hybrid)
        {
         assert.IsTrue("inertness_zone_identical_full_candle_vs_body_only",
                      MathAbs(candidate_full_candle.zone_low-candidate_body_only.zone_low)<=0.0000001 &&
                      MathAbs(candidate_full_candle.zone_high-candidate_body_only.zone_high)<=0.0000001,
                      StringFormat("full=[%.8f,%.8f] body_only=[%.8f,%.8f]",
                                   candidate_full_candle.zone_low,candidate_full_candle.zone_high,
                                   candidate_body_only.zone_low,candidate_body_only.zone_high));
         assert.IsTrue("inertness_zone_identical_full_candle_vs_hybrid",
                      MathAbs(candidate_full_candle.zone_low-candidate_hybrid.zone_low)<=0.0000001 &&
                      MathAbs(candidate_full_candle.zone_high-candidate_hybrid.zone_high)<=0.0000001,
                      StringFormat("full=[%.8f,%.8f] hybrid=[%.8f,%.8f]",
                                   candidate_full_candle.zone_low,candidate_full_candle.zone_high,
                                   candidate_hybrid.zone_low,candidate_hybrid.zone_high));
        }
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
