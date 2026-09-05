#property strict
#property script_show_confirm false

// Program 8, Phase 06 -- expiration and cleanup audit.
// Acceptance criterion: "Zone array remains bounded across an extended historical replay."
// Certification requirement: "Performance test with measured bounds."

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_FairValueGap_ExpirationCleanup_Phase06");
   string err="";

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
   MqlRates probe_rates[];
   ResetLastError();
   const int probe_copied=CopyRates(_Symbol,_Period,1,1000,probe_rates);
   assert.IsTrue("copy_rates_succeeds",probe_copied>=1000,
                StringFormat("copied=%d error=%d sync_attempts=%d",probe_copied,GetLastError(),sync_attempts));
   ArraySetAsSeries(probe_rates,true);
   const datetime closed_bar_time=probe_rates[0].time;
   assert.IsTrue("closed_bar_time_valid",closed_bar_time>0);

   //=====================================================================
   // PART 1 -- small maximum_age_bars over a long real replay: confirms
   // the zone array stays bounded (does not grow unboundedly with history
   // length) and that expiration genuinely fires (non-vacuous).
   //=====================================================================
   {
      SFTSFairValueGapConfig config;
      config.SetDefaults();
      config.symbol=_Symbol;
      config.timeframe=_Period;
      config.history_bars=3000;
      config.geometry_mode=FTS_FVG_GEOMETRY_WICK_TO_WICK;
      config.overlap_policy=FTS_FVG_OVERLAP_ALLOW;
      config.allow_nested_zones=true;
      config.minimum_gap_points=1;
      config.minimum_middle_body_ratio=0.0;
      config.minimum_displacement_percent=0.0;
      config.minimum_quality_score=0.0;
      config.use_automatic_threshold=false;
      config.require_middle_candle_displacement=false;
      config.expire_old_zones=true;
      config.maximum_age_bars=50;
      config.preserve_terminal_zones=false;

      CFTSFairValueGapEngine engine;
      bool ok=engine.Configure(config,err);
      assert.IsTrue("bounded_configures",ok,err);
      ok=engine.Initialize(err) && ok;
      ok=engine.Start(err) && ok;
      bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",err);
      assert.IsTrue("bounded_bind_succeeds",bind_ok,err);
      bool warmup_ok=engine.WarmUp(err);
      assert.IsTrue("bounded_warmup_succeeds",warmup_ok,err);

      const int final_zone_count=engine.ZoneCount();

      // A loose but meaningful upper bound: the array must not have grown
      // anywhere near the 3000 processed bars -- confirming cleanup actually
      // bounds it, not merely that it happens to be small by chance.
      assert.IsTrue("bounded_zone_count_far_below_history_length",
                    final_zone_count<300,
                    StringFormat("final_zone_count=%d (history=3000)",final_zone_count));

      SFTSFairValueGapStatistics stats=engine.Statistics();
      assert.IsTrue("bounded_expirations_occurred_nonvacuous",
                    stats.expirations>0,
                    StringFormat("expirations=%d",(int)stats.expirations));

      // With preserve_terminal_zones=false, every zone remaining in the live
      // array must be non-terminal (terminal zones are pruned each cycle).
      bool all_nonterminal=true;
      string mismatch="";
      for(int i=0;i<final_zone_count;i++)
        {
         SFTSFairValueGap zone;
         string zerr="";
         if(engine.GetZone(i,zone,zerr) && zone.IsTerminal())
           {
            all_nonterminal=false;
            mismatch=StringFormat("zone %d is terminal despite preserve_terminal_zones=false",i);
            break;
           }
        }
      assert.IsTrue("bounded_no_terminal_zones_persist",all_nonterminal,mismatch);

      // Every remaining zone's age must not exceed the configured maximum --
      // otherwise it should have already expired and been pruned.
      bool all_within_age=true;
      string age_mismatch="";
      for(int i=0;i<final_zone_count;i++)
        {
         SFTSFairValueGap zone;
         string zerr="";
         if(engine.GetZone(i,zone,zerr) && zone.age_bars>config.maximum_age_bars)
           {
            all_within_age=false;
            age_mismatch=StringFormat("zone %d age_bars=%d exceeds maximum=%d",
                                      i,zone.age_bars,config.maximum_age_bars);
            break;
           }
        }
      assert.IsTrue("bounded_all_remaining_zones_within_max_age",all_within_age,age_mismatch);
   }

   //=====================================================================
   // PART 2 -- FTS_FVG_MAX_ZONES=512 hard cap: permissive acceptance,
   // expiration disabled, terminal zones preserved, over the maximum
   // real history window. Confirms ZoneCount() never exceeds 512
   // regardless of how many candidates were cumulatively accepted.
   //=====================================================================
   {
      SFTSFairValueGapConfig config;
      config.SetDefaults();
      config.symbol=_Symbol;
      config.timeframe=_Period;
      config.history_bars=5000;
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

      CFTSFairValueGapEngine engine;
      bool ok=engine.Configure(config,err);
      assert.IsTrue("maxzones_configures",ok,err);
      ok=engine.Initialize(err) && ok;
      ok=engine.Start(err) && ok;
      bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",err);
      assert.IsTrue("maxzones_bind_succeeds",bind_ok,err);
      bool warmup_ok=engine.WarmUp(err);
      assert.IsTrue("maxzones_warmup_succeeds",warmup_ok,err);

      const int final_zone_count=engine.ZoneCount();
      assert.IsTrue("maxzones_zone_count_never_exceeds_cap",
                    final_zone_count<=512,
                    StringFormat("final_zone_count=%d",final_zone_count));

      SFTSFairValueGapStatistics stats=engine.Statistics();
      const long total_created=(long)stats.bullish_created+(long)stats.bearish_created;
      assert.IsTrue("maxzones_zones_created_nonvacuous",total_created>0,
                   StringFormat("total_created=%d",(int)total_created));

      // If cumulative creation exceeded the cap, the array must have evicted
      // older entries to stay bounded -- direct proof the cap fired for real,
      // not merely that this dataset happened to produce few candidates.
      if(total_created>512)
        {
         assert.IsTrue("maxzones_eviction_confirmed_when_exceeded",
                       final_zone_count<total_created,
                       StringFormat("created=%d final=%d",(int)total_created,final_zone_count));
        }
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
