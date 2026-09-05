#property strict
#property script_show_confirm false

// Program 8, Phase 04 -- invalidation policy audit.
// Acceptance criterion: "Policy decision justified against real Confirmation/Entry consumption
// needs." Certification requirement: "N/A (audit) or compile-clean if revised."
//
// Key finding from the Phase 01 full-engine read: in UpdateZoneLifecycle()'s full-fill branch,
// `zone.active=false` and `zone.state=FTS_FVG_STATE_FILLED` are BOTH set unconditionally, BEFORE the
// `if(m_config.invalidate_on_full_fill)` check that sets `zone.invalidated`/`invalidation_time`/
// `terminal_reason`. Since IsTerminal() already returns true via `state==FILLED` alone, and
// IsActionable() requires `!IsTerminal()`, a fully-filled zone is ALREADY excluded from
// active/actionable classification regardless of invalidate_on_full_fill's value. This test proves
// that finding with real execution: running WarmUp() twice against IDENTICAL real historical data,
// once with invalidate_on_full_fill=true and once with it false, must produce byte-identical
// active/actionable zone counts and fill_percent values, while the `invalidated` flag population
// differs exactly as expected between the two runs.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

bool RunInvalidationVariant(
   CFTSTestAssert &assert,
   const string label,
   const bool invalidate_on_full_fill,
   const datetime closed_bar_time,
   int &zone_count_out,
   int &active_count_out,
   int &fully_filled_count_out,
   int &invalidated_count_out,
   double &fill_percent_checksum_out)
  {
   string err="";

   SFTSFairValueGapConfig config;
   config.SetDefaults();
   config.symbol=_Symbol;
   config.timeframe=_Period;
   config.history_bars=300;
   config.geometry_mode=FTS_FVG_GEOMETRY_WICK_TO_WICK;
   config.overlap_policy=FTS_FVG_OVERLAP_ALLOW;
   config.allow_nested_zones=true;
   config.minimum_gap_points=1;
   config.minimum_middle_body_ratio=0.0;
   config.minimum_displacement_percent=0.0;
   config.minimum_quality_score=0.0;
   config.use_automatic_threshold=false;
   config.require_middle_candle_displacement=false;
   config.expire_old_zones=false;
   config.preserve_terminal_zones=true;
   config.invalidate_on_full_fill=invalidate_on_full_fill;

   CFTSFairValueGapEngine engine;
   bool ok=engine.Configure(config,err);
   assert.IsTrue(label+"_configures",ok,err);
   ok=engine.Initialize(err) && ok;
   ok=engine.Start(err) && ok;
   bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",err);
   assert.IsTrue(label+"_bind_succeeds",bind_ok,err);
   bool warmup_ok=engine.WarmUp(err);
   assert.IsTrue(label+"_warmup_succeeds",warmup_ok,err);

   zone_count_out=engine.ZoneCount();
   active_count_out=0;
   fully_filled_count_out=0;
   invalidated_count_out=0;
   fill_percent_checksum_out=0.0;

   assert.IsTrue(label+"_zones_created_nonvacuous",zone_count_out>0,
                StringFormat("zone_count=%d",zone_count_out));

   for(int i=0;i<zone_count_out;i++)
     {
      SFTSFairValueGap zone;
      string zerr="";
      if(!engine.GetZone(i,zone,zerr))
        {
         assert.IsTrue(label+"_get_zone_"+IntegerToString(i)+"_succeeds",false,zerr);
         continue;
        }

      if(zone.IsActionable())
         active_count_out++;
      if(zone.fully_filled)
         fully_filled_count_out++;
      if(zone.invalidated)
         invalidated_count_out++;

      fill_percent_checksum_out+=zone.fill_percent;
     }

   SFTSFairValueGapSnapshot snapshot;
   string sn_err="";
   bool snap_ok=engine.GetSnapshot(snapshot,sn_err);
   assert.IsTrue(label+"_snapshot_available",snap_ok,sn_err);
   if(snap_ok)
     {
      assert.AreEqualInt(label+"_snapshot_active_count_matches",
                         active_count_out,snapshot.active_count,
                         StringFormat("computed=%d snapshot=%d",active_count_out,snapshot.active_count));
     }

   return(true);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_FairValueGap_InvalidationPolicy_Phase04");

   MqlRates test_rates[];
   ResetLastError();
   const int copied=CopyRates(_Symbol,_Period,1,300,test_rates);
   assert.IsTrue("copy_rates_succeeds",copied>=300,
                StringFormat("copied=%d error=%d",copied,GetLastError()));
   ArraySetAsSeries(test_rates,true);
   const datetime closed_bar_time=test_rates[0].time;
   assert.IsTrue("closed_bar_time_valid",closed_bar_time>0);

   int zone_count_true=0,active_true=0,filled_true=0,invalidated_true=0;
   double checksum_true=0.0;
   RunInvalidationVariant(assert,"invalidate_true",true,closed_bar_time,
                          zone_count_true,active_true,filled_true,invalidated_true,checksum_true);

   int zone_count_false=0,active_false=0,filled_false=0,invalidated_false=0;
   double checksum_false=0.0;
   RunInvalidationVariant(assert,"invalidate_false",false,closed_bar_time,
                          zone_count_false,active_false,filled_false,invalidated_false,checksum_false);

   // Core finding: actionability is unaffected by invalidate_on_full_fill.
   assert.AreEqualInt("zone_count_identical",zone_count_true,zone_count_false,
                      StringFormat("true=%d false=%d",zone_count_true,zone_count_false));
   assert.AreEqualInt("active_count_identical",active_true,active_false,
                      StringFormat("true=%d false=%d",active_true,active_false));
   assert.AreEqualInt("fully_filled_count_identical",filled_true,filled_false,
                      StringFormat("true=%d false=%d",filled_true,filled_false));
   assert.AreEqualDouble("fill_percent_checksum_identical",checksum_true,checksum_false,0.01,
                        StringFormat("true=%.4f false=%.4f",checksum_true,checksum_false));

   // Confirms real fully-filled zones exist in this dataset -- otherwise the
   // invalidated-flag comparison below would be vacuously satisfied.
   assert.IsTrue("fully_filled_zones_exist_nonvacuous",filled_true>0,
                StringFormat("filled_true=%d",filled_true));

   // The ONLY expected difference: invalidated flag tracks fully_filled exactly
   // when the policy is on, and never fires when the policy is off.
   assert.AreEqualInt("invalidated_matches_fully_filled_when_policy_on",
                      filled_true,invalidated_true,
                      StringFormat("filled=%d invalidated=%d",filled_true,invalidated_true));
   assert.AreEqualInt("invalidated_zero_when_policy_off",0,invalidated_false,
                      StringFormat("invalidated_false=%d",invalidated_false));

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
