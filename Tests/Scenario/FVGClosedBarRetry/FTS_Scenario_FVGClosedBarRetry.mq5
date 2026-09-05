#property strict
#property script_show_confirm false

// Amendment 41 verification -- CFTSFairValueGapEngine::BindClosedBarCycle() retry handling.
//
// Root cause (found this session, see docs/institutional-roadmap/00-MASTER-ROADMAP.md Amendment
// 41): Integration only advances its own m_last_processed_closed_bar_time after EVERY downstream
// stage of a closed-bar cycle succeeds (Structure, Liquidity, Order Blocks, FVG, Context, ...). If
// FVG's own bind (and even its Refresh()/WarmUp() commit) succeeds but a LATER stage in that same
// cycle fails, Integration retries the WHOLE pipeline for the identical closed_bar_time with a
// fresh cycle_id -- even though FVG's own state for that bar is already valid and committed. The
// pre-existing guard could not distinguish that legitimate retry from a genuinely malformed call
// and rejected both identically ("Partial FVG provenance overwrite for the bound cycle is
// forbidden"), observed recurring thousands of times across a real M15 backtest.
//
// The fix (Fair Value Gap/FTS_FairValueGapEngine.mqh, BindClosedBarCycle) adds a new branch: a call
// for the CURRENTLY-bound closed_bar_time with a monotonically NEWER analysis_cycle_id is now
// accepted as an update, not rejected -- while a call with an older-or-equal cycle_id for that same
// bar still correctly falls through to the original guard.
//
// This is pure internal state-machine logic with no broker dependency (unlike the Lifecycle
// registration gap verified earlier this session), so this test drives BindClosedBarCycle() directly
// against the real, unmodified production class with hand-constructed provenance values -- no real
// trades needed.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

void OnStart()
  {
   for(int wait_attempt=0;wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED);wait_attempt++)
      Sleep(200);

   // Use the chart's own period rather than a hardcoded timeframe -- a chart already has
   // synchronized history for whatever period it is displaying, avoiding a race against the
   // terminal's background history download for a timeframe nothing has viewed yet. The period is
   // otherwise irrelevant here: BindClosedBarCycle()'s cycle-id/bar-time provenance logic under
   // test does not depend on which timeframe it is configured for.
   long synchronized=0;
   for(int sync_attempt=0;sync_attempt<50;sync_attempt++)
     {
      if(SeriesInfoInteger(_Symbol,_Period,SERIES_SYNCHRONIZED,synchronized) && synchronized!=0)
         break;
      Sleep(200);
     }

   CFTSTestAssert assert("FTS_Scenario_FVGClosedBarRetry");

   CFTSFairValueGapEngine engine;

   SFTSFairValueGapConfig config;
   config.SetDefaults();
   config.symbol=_Symbol;
   config.timeframe=_Period;

   string err="";

   const bool ready=
      engine.Configure(config,err) &&
      engine.Initialize(err) &&
      engine.Start(err);

   assert.IsTrue("EngineStarts",ready,err);

   if(!ready)
     {
      string report_error="";
      CFTSTestResultReporter reporter;
      reporter.Report(assert,report_error);
      return;
     }

   const datetime bar_t1=D'2026.02.02 12:00:00';

   //=====================================================================
   // Step 1 -- first binding for bar T1 succeeds.
   //=====================================================================
   err="";
   const bool first_bind=engine.BindClosedBarCycle(
      1,1,bar_t1,100,"structure_fp_1",200,"liquidity_fp_1",err);
   assert.IsTrue("FirstBindSucceeds",first_bind,err);

   //=====================================================================
   // Step 2 -- the bug reproduced pre-fix: a retry of the SAME bar T1 with
   // a NEWER cycle_id and DIFFERENT (freshly re-resolved) structure/liquidity
   // provenance. Before Amendment 41 this failed with "Partial FVG
   // provenance overwrite for the bound cycle is forbidden".
   //=====================================================================
   err="";
   const bool retry_bind=engine.BindClosedBarCycle(
      2,2,bar_t1,101,"structure_fp_2",201,"liquidity_fp_2",err);
   assert.IsTrue("RetrySameBarNewerCycleSucceeds",retry_bind,err);

   //=====================================================================
   // Step 3 -- state was genuinely updated by the retry, not silently
   // ignored: a call with the SAME cycle_id (2) as the retry but DIFFERENT
   // provenance is neither an identical rebind nor a newer-cycle retry, so
   // it must still be rejected by the original guard. This only rejects
   // correctly if step 2 actually moved m_bound_analysis_cycle_id to 2 --
   // if step 2 had silently no-op'd, this call (cycle_id=2 vs a still-bound
   // cycle_id=1) would incorrectly succeed via the new retry branch instead.
   //=====================================================================
   err="";
   const bool equal_cycle_diff_provenance=engine.BindClosedBarCycle(
      2,2,bar_t1,999,"structure_fp_3",201,"liquidity_fp_2",err);
   assert.IsFalse("EqualCycleWithDifferentProvenanceStillRejected",
                  equal_cycle_diff_provenance,err);
   assert.IsTrue("RejectionMessageMatchesGuard",
                StringFind(err,"Partial FVG provenance overwrite")>=0,err);

   //=====================================================================
   // Step 4 -- an OLDER cycle_id for the same bar T1 is still correctly
   // rejected (the guard's protection against genuinely stale/out-of-order
   // calls is preserved, not just weakened wholesale).
   //=====================================================================
   err="";
   const bool older_cycle=engine.BindClosedBarCycle(
      1,1,bar_t1,100,"structure_fp_1",200,"liquidity_fp_1",err);
   assert.IsFalse("OlderCycleForSameBarStillRejected",older_cycle,err);

   //=====================================================================
   // Step 5 -- the exact retried values from step 2 are idempotent, proving
   // the engine's bound state now genuinely matches what step 2 set (a
   // second identical call is a clean no-op success, not an error).
   //=====================================================================
   err="";
   const bool identical_retry_repeat=engine.BindClosedBarCycle(
      2,2,bar_t1,101,"structure_fp_2",201,"liquidity_fp_2",err);
   assert.IsTrue("IdenticalRepeatOfRetryValuesIsIdempotent",identical_retry_repeat,err);

   string report_error="";
   CFTSTestResultReporter reporter;
   reporter.Report(assert,report_error);

   PrintFormat("FTS_Scenario_FVGClosedBarRetry complete. pass=%d fail=%d total=%d",
               assert.PassCount(),assert.FailCount(),assert.TotalCount());
  }
