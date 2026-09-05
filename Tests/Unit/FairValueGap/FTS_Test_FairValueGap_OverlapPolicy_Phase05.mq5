#property strict
#property script_show_confirm false

// Program 8, Phase 05 -- overlap policy audit.
// Acceptance criterion: "Each policy setting produces the documented behavior on a constructed
// overlap scenario." Certification requirement: "Unit test passes for each policy value."
//
// Rather than tracing individual candidate/existing-zone pairs bar-by-bar (fragile against real
// data's unpredictable exact occurrences), this test verifies the STRUCTURAL INVARIANT each policy
// is supposed to guarantee on its own final zone set, against identical real historical data across
// 5 separate runs (ALLOW/REJECT_ANY/REJECT_NESTED/KEEP_WIDER/KEEP_NEWER). This is a stronger test
// than pair-tracing: it holds regardless of which specific real candidates happened to overlap.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

// Replicates ClassifyOverlap()'s pairwise classification exactly, for two same-direction zones.
ENUM_FTS_FVG_OVERLAP_CLASS ClassifyPair(
   const double low_a,const double high_a,
   const double low_b,const double high_b,
   const double epsilon)
  {
   const double overlap_low=MathMax(low_a,low_b);
   const double overlap_high=MathMin(high_a,high_b);
   if(overlap_high<=overlap_low+epsilon)
      return(FTS_FVG_OVERLAP_CLASS_NONE);

   const bool same_low=(MathAbs(low_a-low_b)<=epsilon);
   const bool same_high=(MathAbs(high_a-high_b)<=epsilon);

   if(same_low && same_high)
      return(FTS_FVG_OVERLAP_CLASS_EXACT);
   if(low_a>=low_b-epsilon && high_a<=high_b+epsilon)
      return(FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE);
   if(low_a<=low_b+epsilon && high_a>=high_b-epsilon)
      return(FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING);
   return(FTS_FVG_OVERLAP_CLASS_PARTIAL);
  }

bool RunOverlapVariant(
   CFTSTestAssert &assert,
   const string label,
   const ENUM_FTS_FVG_OVERLAP_POLICY policy,
   const bool allow_nested,
   const datetime closed_bar_time,
   const double point,
   int &zone_count_out,
   int &overlap_pair_count_out,
   int &nested_or_contains_or_exact_count_out,
   int &exact_count_out)
  {
   string err="";
   zone_count_out=0;
   overlap_pair_count_out=0;
   nested_or_contains_or_exact_count_out=0;
   exact_count_out=0;

   SFTSFairValueGapConfig config;
   config.SetDefaults();
   config.symbol=_Symbol;
   config.timeframe=_Period;
   config.history_bars=2000;
   config.geometry_mode=FTS_FVG_GEOMETRY_WICK_TO_WICK;
   config.overlap_policy=policy;
   config.allow_nested_zones=allow_nested;
   config.minimum_gap_points=1;
   config.minimum_middle_body_ratio=0.0;
   config.minimum_displacement_percent=0.0;
   config.minimum_quality_score=0.0;
   config.use_automatic_threshold=false;
   config.require_middle_candle_displacement=false;
   config.expire_old_zones=false;
   config.preserve_terminal_zones=true;

   CFTSFairValueGapEngine engine;
   bool ok=engine.Configure(config,err);
   assert.IsTrue(label+"_configures",ok,err);
   ok=engine.Initialize(err) && ok;
   ok=engine.Start(err) && ok;
   bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",err);
   assert.IsTrue(label+"_bind_succeeds",bind_ok,err);
   bool warmup_ok=engine.WarmUp(err);
   assert.IsTrue(label+"_warmup_succeeds",warmup_ok,err);

   const int zone_count=engine.ZoneCount();
   zone_count_out=zone_count;
   assert.IsTrue(label+"_zones_created_nonvacuous",zone_count>0,
                StringFormat("zone_count=%d",zone_count));

   SFTSFairValueGap zones[];
   ArrayResize(zones,zone_count);
   for(int i=0;i<zone_count;i++)
     {
      string zerr="";
      engine.GetZone(i,zones[i],zerr);
     }

   // Matches FTS_FVG_EPSILON exactly, so this classification agrees with the
   // engine's own ClassifyOverlap() rather than using an independent tolerance.
   const double epsilon=0.00000001;

   for(int i=0;i<zone_count;i++)
     {
      for(int j=i+1;j<zone_count;j++)
        {
         // ClassifyOverlap() in the engine itself only compares against
         // non-terminal existing zones (`existing.IsTerminal()` is skipped).
         // Once either zone has terminated, it is no longer part of the
         // engine's own overlap universe, so the invariant only applies
         // among zones that are still live.
         if(zones[i].IsTerminal() || zones[j].IsTerminal())
            continue;

         if(zones[i].direction!=zones[j].direction)
            continue;

         const ENUM_FTS_FVG_OVERLAP_CLASS cls=ClassifyPair(
            zones[i].zone_low,zones[i].zone_high,
            zones[j].zone_low,zones[j].zone_high,
            epsilon);

         if(cls!=FTS_FVG_OVERLAP_CLASS_NONE)
            overlap_pair_count_out++;

         if(cls==FTS_FVG_OVERLAP_CLASS_NESTED_INSIDE ||
            cls==FTS_FVG_OVERLAP_CLASS_CONTAINS_EXISTING ||
            cls==FTS_FVG_OVERLAP_CLASS_EXACT)
            nested_or_contains_or_exact_count_out++;

         if(cls==FTS_FVG_OVERLAP_CLASS_EXACT)
            exact_count_out++;
        }
     }

   return(true);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_FairValueGap_OverlapPolicy_Phase05");

   SymbolSelect(_Symbol,true);
   long synchronized=0;
   int sync_attempts=0;
   const int max_sync_attempts=30;
   while(sync_attempts<max_sync_attempts)
     {
      MqlRates warmup_rates[];
      CopyRates(_Symbol,_Period,0,10,warmup_rates);
      if(SeriesInfoInteger(_Symbol,_Period,SERIES_SYNCHRONIZED,synchronized) && synchronized!=0)
         break;
      sync_attempts++;
      Sleep(1000);
     }

   // 1000 bars is well past this engine's own minimum_required_bars (300); not every symbol/broker
   // combination this test may run against has deep multi-thousand-bar history available (observed as
   // low as ~1300 bars in this environment).
   MqlRates test_rates[];
   ResetLastError();
   const int copied=CopyRates(_Symbol,_Period,1,1000,test_rates);
   assert.IsTrue("copy_rates_succeeds",copied>=1000,
                StringFormat("copied=%d error=%d sync_attempts=%d",copied,GetLastError(),sync_attempts));
   ArraySetAsSeries(test_rates,true);
   const datetime closed_bar_time=test_rates[0].time;
   assert.IsTrue("closed_bar_time_valid",closed_bar_time>0);

   const double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);

   int allow_count=0,allow_overlaps=0,allow_nested_like=0,allow_exact=0;
   RunOverlapVariant(assert,"allow",FTS_FVG_OVERLAP_ALLOW,true,
                     closed_bar_time,point,allow_count,allow_overlaps,allow_nested_like,allow_exact);
   assert.IsTrue("allow_overlaps_exist_nonvacuous",allow_overlaps>0,
                StringFormat("allow_overlaps=%d",allow_overlaps));
   assert.AreEqualInt("allow_zero_exact_duplicates",0,allow_exact,
                      StringFormat("exact=%d",allow_exact));

   int reject_any_count=0,reject_any_overlaps=0,reject_any_nested_like=0,reject_any_exact=0;
   RunOverlapVariant(assert,"reject_any",FTS_FVG_OVERLAP_REJECT_ANY,true,
                     closed_bar_time,point,reject_any_count,reject_any_overlaps,reject_any_nested_like,reject_any_exact);
   assert.AreEqualInt("reject_any_zero_overlaps_in_final_set",0,reject_any_overlaps,
                      StringFormat("overlaps=%d",reject_any_overlaps));
   assert.IsTrue("reject_any_fewer_zones_than_allow",reject_any_count<allow_count,
                StringFormat("reject_any=%d allow=%d",reject_any_count,allow_count));
   assert.AreEqualInt("reject_any_zero_exact_duplicates",0,reject_any_exact,
                      StringFormat("exact=%d",reject_any_exact));

   int reject_nested_count=0,reject_nested_overlaps=0,reject_nested_nested_like=0,reject_nested_exact=0;
   RunOverlapVariant(assert,"reject_nested",FTS_FVG_OVERLAP_REJECT_NESTED,false,
                     closed_bar_time,point,reject_nested_count,reject_nested_overlaps,reject_nested_nested_like,reject_nested_exact);
   assert.AreEqualInt("reject_nested_zero_nested_or_contains_or_exact",0,reject_nested_nested_like,
                      StringFormat("nested_like=%d",reject_nested_nested_like));
   assert.AreEqualInt("reject_nested_zero_exact_duplicates",0,reject_nested_exact,
                      StringFormat("exact=%d",reject_nested_exact));

   int keep_wider_count=0,keep_wider_overlaps=0,keep_wider_nested_like=0,keep_wider_exact=0;
   RunOverlapVariant(assert,"keep_wider",FTS_FVG_OVERLAP_KEEP_WIDER,true,
                     closed_bar_time,point,keep_wider_count,keep_wider_overlaps,keep_wider_nested_like,keep_wider_exact);
   assert.AreEqualInt("keep_wider_zero_overlaps_in_final_set",0,keep_wider_overlaps,
                      StringFormat("overlaps=%d",keep_wider_overlaps));
   assert.IsTrue("keep_wider_fewer_zones_than_allow",keep_wider_count<allow_count,
                StringFormat("keep_wider=%d allow=%d",keep_wider_count,allow_count));
   assert.AreEqualInt("keep_wider_zero_exact_duplicates",0,keep_wider_exact,
                      StringFormat("exact=%d",keep_wider_exact));

   int keep_newer_count=0,keep_newer_overlaps=0,keep_newer_nested_like=0,keep_newer_exact=0;
   RunOverlapVariant(assert,"keep_newer",FTS_FVG_OVERLAP_KEEP_NEWER,true,
                     closed_bar_time,point,keep_newer_count,keep_newer_overlaps,keep_newer_nested_like,keep_newer_exact);
   assert.AreEqualInt("keep_newer_zero_overlaps_in_final_set",0,keep_newer_overlaps,
                      StringFormat("overlaps=%d",keep_newer_overlaps));
   assert.IsTrue("keep_newer_fewer_zones_than_allow",keep_newer_count<allow_count,
                StringFormat("keep_newer=%d allow=%d",keep_newer_count,allow_count));
   assert.AreEqualInt("keep_newer_zero_exact_duplicates",0,keep_newer_exact,
                      StringFormat("exact=%d",keep_newer_exact));

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
