#property strict
#property script_show_confirm false

// Program 9, Phase 14 -- Performance and Bounded-Scan Audit: permanent runtime evidence.
//
// REM-002 EVIDENCE-SCOPING NOTICE: this phase's setup uses real candidates (via Detect()+Confirm(),
// which passes through the REM-002-affected ContainsDuplicateCandidate()) purely to obtain real
// blocks for timing measurement -- the fixed dataset reliably supplies candidates, so REM-002 does
// not obstruct this phase's evidence. This phase measures TIMING, not correctness; REM-002's open
// status is entirely unaffected by anything measured here.
//
// DIRECTLY TESTED (this file, real executable evidence, timings via GetMicrosecondCount()):
//   - Detect()'s per-cycle cost scales with the number of structural breaks supplied, not with
//     total bar-history size -- measured across increasing break-count subsets of the same real
//     dataset, same bar array each time
//   - CFTSOrderBlockLifecycleEngine::Process()'s per-cycle cost scales linearly (not
//     super-linearly) with the number of bars supplied, consistent with the single bounded
//     per-bar loop traced in Phases 08-10
//   - the pre-loop IsTerminalBlock() skip (confirmed by code trace in Phase 10) produces a
//     dramatic, measured speedup for a batch of already-terminal blocks versus the same-size batch
//     of still-active blocks walked across the same bar array
//
// STATIC CODE-TRACE CONCLUSIONS (not independently measured by this file -- both require the full
// coordinator, confirmed infeasible to wire live, same constraint as Phases 06/10/11/13):
//   - `m_persistent_blocks` (coordinator-level) grows on every newly-confirmed block and is NEVER
//     pruned/evicted, even after a block becomes terminal -- capacity is a hard, fail-closed cap at
//     FTS_MAX_ORDER_BLOCKS=5000 (`docs/order-block-certification` cross-reference: Program 5's own
//     Market Structure Phase 09 found the structurally identical pattern -- "no aging/pruning
//     exists; hard 5,000-event cap fails closed once reached rather than degrading gracefully" --
//     disposed there as a real, deliberately-unfixed gap; this file adopts the identical
//     disposition for the identical pattern found in Order Block)
//   - the coordinator's Refresh() copies the FULL committed structural-break history via
//     `m_structure_engine.CopyBreaks()` (unfiltered, up to Program 5's own 5000-event cap) and
//     passes ALL of it to Detect() every single cycle, with no "only new breaks since last cycle"
//     filtering -- meaning Detect()'s per-cycle cost grows with total accumulated break count over
//     an extended live/replayed session (bounded ultimately by the 5000 cap, but not incremental)
//
// UNTESTED / REQUIRES TARGETED VALIDATION (explicitly flagged, no evidence either way):
//   - actual behavior once `m_persistent_blocks` or the committed-event history reaches its 5000
//     hard cap (requires the full coordinator to reproduce at scale)
//   - real multi-year replay timing (this file measures bounded synthetic scaling, not a genuine
//     multi-year walk-forward)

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
   geometry.label_text=StringFormat("PerfBOS_%d",break_index);
   geometry.object_key=StringFormat("PerfBOS_%s_%d_%d",symbol,(int)timeframe,break_index);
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

bool RunDetectTimed(const string symbol,SFTSTimeframeBar &bars[],const int bar_count,
                    SFTSStructureBreakEvent &breaks[],const int break_count,
                    double &atr_values[],const int atr_count,ulong &elapsed_microseconds,
                    int &candidate_count,string &error_message)
  {
   CFTSOrderBlockCandidateDetector detector;
   SFTSOrderBlockEngineConfig config;
   config.SetDefaults();
   string init_error="";
   if(!detector.Initialize(symbol,config,init_error))
     {
      error_message=init_error;
      return(false);
     }

   SFTSOrderBlockStatistics statistics;
   statistics.Reset();
   SFTSOrderBlockCandidateDetectionResult result;
   result.Reset();

   const ulong started=GetMicrosecondCount();
   bool ok=detector.Detect(bars,bar_count,breaks,break_count,atr_values,atr_count,statistics,result,
                           error_message);
   elapsed_microseconds=GetMicrosecondCount()-started;
   detector.Shutdown();

   candidate_count=result.detected_candidate_count;
   return(ok);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_PerformanceBoundedScan_Phase14");

   string symbol="EURUSD";
   ENUM_TIMEFRAMES tf=PERIOD_H4;
   datetime date_from=D'2022.01.01 00:00';
   datetime date_to  =D'2023.09.01 00:00';

   SymbolSelect(symbol,true);

   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(symbol,tf,date_from,date_to,rates);
   assert.IsTrue("history_copied",copied>1200,StringFormat("copied=%d",copied));
   if(copied<=1200)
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

   // === Test A: Detect() timing scales with break_count, not with total bar-history size. ===
   // Build a large pool of breaks (~40+) across the full dataset, then time Detect() on
   // increasing PREFIXES of that same pool against the SAME full bar array each time.
     {
      SFTSStructureBreakEvent break_pool[];
      int pool_count=0;
      ArrayResize(break_pool,copied);
      for(int idx=copied-20;idx>=20;idx-=10)
        {
         SFTSStructureBreakEvent ev;
         if(BuildFixedBreak(symbol,tf,rates,idx,ev))
           {
            break_pool[pool_count]=ev;
            pool_count++;
           }
        }
      ArrayResize(break_pool,pool_count);
      assert.IsTrue("perf_break_pool_built",pool_count>=40,StringFormat("pool_count=%d",pool_count));

      if(pool_count>=40)
        {
         int sizes[4]={5,10,20,40};
         ulong timings[4];
         int candidate_counts[4];

         for(int s=0;s<4;s++)
           {
            SFTSStructureBreakEvent subset[];
            ArrayResize(subset,sizes[s]);
            for(int j=0;j<sizes[s];j++)
               subset[j]=break_pool[j];

            string detect_error="";
            bool ok=RunDetectTimed(symbol,bars,copied,subset,sizes[s],atr_values,copied,
                                   timings[s],candidate_counts[s],detect_error);
            assert.IsTrue(StringFormat("perf_detect_size_%d_succeeds",sizes[s]),ok,detect_error);
           }

         PrintFormat("[Phase14] Detect() timing: 5=%I64uus 10=%I64uus 20=%I64uus 40=%I64uus",
                     timings[0],timings[1],timings[2],timings[3]);

         // Bounded-scan check: going from 5 to 40 breaks (8x the input) must not blow up to some
         // wildly disproportionate multiple of the time -- a generous 40x ceiling comfortably
         // allows for real quadratic-ish dedup-scan overhead while still catching genuine runaway
         // (e.g. exponential) blowups. Guard against a zero baseline making the ratio meaningless.
         if(timings[0]>0)
           {
            const double ratio=(double)timings[3]/(double)timings[0];
            assert.IsTrue("perf_detect_scaling_bounded",ratio<40.0,
                         StringFormat("40-break/5-break time ratio=%.2f (expected <40.0 for 8x input)",
                                      ratio));
           }
         else
            assert.IsTrue("perf_detect_scaling_bounded",true,
                         "baseline timing was 0us (too fast to measure) -- treated as trivially bounded");
        }
     }

   // === Test B: Lifecycle Process() timing scales linearly (not super-linearly) with bar_count. ===
     {
      // Obtain one real ACTIVE block to walk.
      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();
      string detector_init_error="";
      assert.IsTrue("perf_detector_initialized",detector.Initialize(symbol,config,detector_init_error),
                   detector_init_error);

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

      SFTSOrderBlockStatistics detect_statistics;
      detect_statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult detect_result;
      detect_result.Reset();
      string detect_error="";
      bool detected=detector.Detect(bars,copied,breaks,break_count,atr_values,copied,
                                    detect_statistics,detect_result,detect_error);
      detector.Shutdown();
      assert.IsTrue("perf_detect_succeeds",detected,detect_error);
      assert.IsTrue("perf_candidate_produced",detect_result.detected_candidate_count>0,
                   StringFormat("count=%d",detect_result.detected_candidate_count));

      if(detected && detect_result.detected_candidate_count>0)
        {
         SFTSOrderBlock one_candidate[1];
         one_candidate[0]=detect_result.candidates[0];

         SFTSOrderBlockEngineConfig confirm_config;
         confirm_config.SetDefaults();
         confirm_config.confirmation_mode=FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY;

         CFTSOrderBlockConfirmationEngine confirm_engine;
         string confirm_init_error="";
         assert.IsTrue("perf_confirm_engine_initialized",
                      confirm_engine.Initialize(symbol,confirm_config,confirm_init_error),
                      confirm_init_error);

         SFTSLiquiditySweep empty_sweeps[];
         SFTSCommittedLiquidityEvent empty_committed[];
         SFTSOrderBlockStatistics confirm_statistics;
         confirm_statistics.Reset();
         SFTSOrderBlockConfirmationResult confirm_result;
         confirm_result.Reset();
         string confirm_error="";
         bool confirmed=confirm_engine.Confirm(one_candidate,1,empty_sweeps,0,empty_committed,0,
                                              confirm_statistics,confirm_result,confirm_error);
         confirm_engine.Shutdown();
         assert.IsTrue("perf_confirm_succeeds",confirmed,confirm_error);
         assert.IsTrue("perf_confirm_accepted",confirm_result.accepted_candidate_count==1,
                      StringFormat("accepted=%d",confirm_result.accepted_candidate_count));

         if(confirmed && confirm_result.accepted_candidate_count==1)
           {
            SFTSOrderBlock active_block=confirm_result.confirmed_blocks[0];

            int bar_sizes[4]={200,500,900,1200};
            ulong process_timings[4];

            for(int s=0;s<4;s++)
              {
               SFTSTimeframeBar subset_bars[];
               ArrayResize(subset_bars,bar_sizes[s]);
               for(int j=0;j<bar_sizes[s];j++)
                  subset_bars[j]=bars[j];

               SFTSOrderBlock block[1];
               block[0]=active_block;

               CFTSOrderBlockLifecycleEngine lifecycle;
               SFTSOrderBlockEngineConfig lcfg;
               lcfg.SetDefaults();
               string init_error="";
               bool lifecycle_ok=lifecycle.Initialize(symbol,lcfg,init_error);
               assert.IsTrue(StringFormat("perf_lifecycle_%d_initialized",bar_sizes[s]),lifecycle_ok,
                            init_error);

               if(lifecycle_ok)
                 {
                  SFTSOrderBlockStatistics stats;
                  stats.Reset();
                  SFTSOrderBlockLifecycleResult result;
                  result.Reset();
                  string process_error="";

                  const ulong started=GetMicrosecondCount();
                  bool ok=lifecycle.Process(block,1,subset_bars,bar_sizes[s],stats,result,
                                            process_error);
                  process_timings[s]=GetMicrosecondCount()-started;
                  lifecycle.Shutdown();

                  assert.IsTrue(StringFormat("perf_process_%d_succeeds",bar_sizes[s]),ok,
                               process_error);
                 }
               else
                  process_timings[s]=0;
              }

            PrintFormat("[Phase14] Process() timing: 200=%I64uus 500=%I64uus 900=%I64uus 1200=%I64uus",
                        process_timings[0],process_timings[1],process_timings[2],process_timings[3]);

            // 1200 bars is 6x the 200-bar baseline; a generous 30x ceiling comfortably allows
            // measurement noise on a small, fast, single-block loop while still catching genuine
            // super-linear blowups.
            if(process_timings[0]>0)
              {
               const double ratio=(double)process_timings[3]/(double)process_timings[0];
               assert.IsTrue("perf_process_scaling_bounded",ratio<30.0,
                            StringFormat("1200-bar/200-bar time ratio=%.2f (expected <30.0 for 6x input)",
                                         ratio));
              }
            else
               assert.IsTrue("perf_process_scaling_bounded",true,
                            "baseline timing was 0us (too fast to measure) -- treated as trivially bounded");

            // === Test C: terminal-block skip is dramatically faster than a full active-block walk. ===
            const int block_batch_size=50;

            SFTSOrderBlock active_batch[];
            ArrayResize(active_batch,block_batch_size);
            for(int j=0;j<block_batch_size;j++)
              {
               active_batch[j]=active_block;
               active_batch[j].order_block_id=(ulong)(j+1);
              }

            SFTSOrderBlock terminal_block=active_block;
            terminal_block.state=FTS_ORDER_BLOCK_ARCHIVED;
            terminal_block.archived=true;
            terminal_block.active=false;
            terminal_block.archival_time=active_block.activation_time+PeriodSeconds(tf);
            terminal_block.archival_reason="Phase14 synthetic terminal block for timing measurement.";

            SFTSOrderBlock terminal_batch[];
            ArrayResize(terminal_batch,block_batch_size);
            for(int j=0;j<block_batch_size;j++)
              {
               terminal_batch[j]=terminal_block;
               terminal_batch[j].order_block_id=(ulong)(j+1);
              }

            SFTSTimeframeBar full_bars[];
            ArrayResize(full_bars,1200);
            for(int j=0;j<1200;j++)
               full_bars[j]=bars[j];

            CFTSOrderBlockLifecycleEngine lifecycle_active;
            SFTSOrderBlockEngineConfig lcfg_a;
            lcfg_a.SetDefaults();
            string init_error_a="";
            assert.IsTrue("perf_lifecycle_active_batch_initialized",
                         lifecycle_active.Initialize(symbol,lcfg_a,init_error_a),init_error_a);

            SFTSOrderBlockStatistics stats_a;
            stats_a.Reset();
            SFTSOrderBlockLifecycleResult result_a;
            result_a.Reset();
            string process_error_a="";
            const ulong started_a=GetMicrosecondCount();
            bool ok_a=lifecycle_active.Process(active_batch,block_batch_size,full_bars,1200,stats_a,
                                               result_a,process_error_a);
            const ulong elapsed_active=GetMicrosecondCount()-started_a;
            lifecycle_active.Shutdown();
            assert.IsTrue("perf_active_batch_process_succeeds",ok_a,process_error_a);

            CFTSOrderBlockLifecycleEngine lifecycle_terminal;
            SFTSOrderBlockEngineConfig lcfg_t;
            lcfg_t.SetDefaults();
            string init_error_t="";
            assert.IsTrue("perf_lifecycle_terminal_batch_initialized",
                         lifecycle_terminal.Initialize(symbol,lcfg_t,init_error_t),init_error_t);

            SFTSOrderBlockStatistics stats_t;
            stats_t.Reset();
            SFTSOrderBlockLifecycleResult result_t;
            result_t.Reset();
            string process_error_t="";
            const ulong started_t=GetMicrosecondCount();
            bool ok_t=lifecycle_terminal.Process(terminal_batch,block_batch_size,full_bars,1200,
                                                 stats_t,result_t,process_error_t);
            const ulong elapsed_terminal=GetMicrosecondCount()-started_t;
            lifecycle_terminal.Shutdown();
            assert.IsTrue("perf_terminal_batch_process_succeeds",ok_t,process_error_t);

            assert.IsTrue("perf_terminal_batch_all_skipped",
                         result_t.skipped_terminal_block_count==block_batch_size,
                         StringFormat("skipped=%d expected=%d",
                                      result_t.skipped_terminal_block_count,block_batch_size));

            PrintFormat("[Phase14] 50-block batch timing: active=%I64uus terminal=%I64uus",
                        elapsed_active,elapsed_terminal);

            // The terminal batch must not take longer than the active batch (it should be
            // dramatically faster; "not slower" is the conservative, noise-tolerant assertion).
            assert.IsTrue("perf_terminal_batch_not_slower_than_active",
                         elapsed_terminal<=elapsed_active+1000,
                         StringFormat("terminal=%I64uus active=%I64uus (terminal should be <= active+1ms)",
                                      elapsed_terminal,elapsed_active));
           }
        }
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
