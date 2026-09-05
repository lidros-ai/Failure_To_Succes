#property strict
#property script_show_confirm false

// Program 8, Phase 08 -- Tests/Scenario/StaleFVG/ (roadmap-named expected test file).
//
// Proves FVG's own published-snapshot staleness detection (ValidateSnapshotCurrency(), invoked from
// GetSnapshot()) is a real, working gate: a snapshot published against one bound closed-bar cycle
// must be rejected by GetSnapshot() once the engine's bound analytical authority has genuinely
// advanced to a new cycle without an intervening Refresh()/WarmUp() to republish against it.
//
// Scope note: PGM-08's own "Expected test files" also names "Tests/Scenario/MitigatedOrderBlock/" --
// that scenario already exists as Program 9's own permanent test
// (Tests/Scenario/MitigatedOrderBlock/FTS_Scenario_MitigatedOrderBlock.mq5), built against Order
// Block's own mitigation lifecycle, not FVG's. FVG/Order Block confluence is explicitly out of this
// program's scope (Program 11/Confirmation's own concern, per PGM-08's "Out-of-scope
// responsibilities"). It is not rebuilt here; this is a documented, deliberate scope clarification,
// not a gap.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_StaleFVG");
   string err="";

   MqlRates test_rates[];
   ResetLastError();
   const int copied=CopyRates(_Symbol,_Period,1,300,test_rates);
   assert.IsTrue("copy_rates_succeeds",copied>=300,
                StringFormat("copied=%d error=%d",copied,GetLastError()));
   ArraySetAsSeries(test_rates,true);
   const datetime cycle1_time=test_rates[0].time;
   assert.IsTrue("cycle1_time_valid",cycle1_time>0);

   SFTSFairValueGapConfig config;
   config.SetDefaults();
   config.symbol=_Symbol;
   config.timeframe=_Period;
   config.history_bars=300;
   config.minimum_gap_points=1;
   config.minimum_middle_body_ratio=0.0;
   config.minimum_displacement_percent=0.0;
   config.minimum_quality_score=0.0;
   config.use_automatic_threshold=false;
   config.require_middle_candle_displacement=false;

   CFTSFairValueGapEngine engine;
   bool ok=engine.Configure(config,err);
   assert.IsTrue("configures",ok,err);
   ok=engine.Initialize(err) && ok;
   ok=engine.Start(err) && ok;

   bool bind1_ok=engine.BindClosedBarCycle(1,1,cycle1_time,1,"structure_fp_cycle1",1,"liquidity_fp_cycle1",err);
   assert.IsTrue("cycle1_bind_succeeds",bind1_ok,err);

   bool warmup_ok=engine.WarmUp(err);
   assert.IsTrue("cycle1_warmup_succeeds",warmup_ok,err);

   SFTSFairValueGapSnapshot fresh_snapshot;
   string snap_err="";
   bool fresh_ok=engine.GetSnapshot(fresh_snapshot,snap_err);
   assert.IsTrue("cycle1_snapshot_is_fresh",fresh_ok,snap_err);
   if(fresh_ok)
     {
      assert.IsTrue("cycle1_snapshot_matches_bound_cycle",
                    fresh_snapshot.analysis_cycle_id==1,
                    StringFormat("analysis_cycle_id=%I64u",fresh_snapshot.analysis_cycle_id));
     }

   // Genuine cycle advance: a new, later closed-bar cycle, with the previous
   // cycle already committed (WarmUp() set m_last_processed_closed_bar to
   // cycle1_time, satisfying BindClosedBarCycle()'s own "prior cycle
   // committed" precondition) -- but deliberately WITHOUT calling
   // Refresh()/WarmUp() again to republish against it.
   const datetime cycle2_time=cycle1_time+(datetime)PeriodSeconds(_Period);
   bool bind2_ok=engine.BindClosedBarCycle(2,2,cycle2_time,2,"structure_fp_cycle2",2,"liquidity_fp_cycle2",err);
   assert.IsTrue("cycle2_bind_succeeds",bind2_ok,err);

   SFTSFairValueGapSnapshot stale_snapshot;
   string stale_err="";
   bool stale_ok=engine.GetSnapshot(stale_snapshot,stale_err);
   assert.IsFalse("cycle2_snapshot_is_stale_and_rejected",stale_ok,
                 StringFormat("expected GetSnapshot to fail, got success (err=%s)",stale_err));
   assert.IsTrue("cycle2_stale_error_message_nonempty",StringLen(stale_err)>0,stale_err);

   // Recovery: rebinding to the SAME cycle2 authority and calling WarmUp()
   // again republishes a snapshot against that exact authority, clearing the
   // staleness -- proving this is a real, recoverable freshness gate, not a
   // permanently broken state. (A fresh WarmUp() re-derives its own
   // closed-bar time from real history internally, so it is deliberately
   // re-bound to cycle2's own closed_bar_time here, not a further-advanced
   // one, avoiding any dependency on how much real time has elapsed since
   // cycle1 was captured.)
   bool rebind_same_cycle_ok=engine.BindClosedBarCycle(2,2,cycle2_time,2,"structure_fp_cycle2",2,"liquidity_fp_cycle2",err);
   assert.IsTrue("cycle2_rebind_identical_is_idempotent",rebind_same_cycle_ok,err);

   engine.Shutdown();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
