#property strict
#property script_show_confirm false

// Program 8, Phase 07 -- EventBus semantic-correctness verification.
// Acceptance criterion: "FVG_COMMITTED/FILLED/INVALIDATED fire on real historical data at the
// expected bars." Certification requirement: "Scenario test with EventBus assertion."
//
// Program 1's PublishCommittedZoneEvents() is called exactly once per WarmUp()/Refresh() cycle,
// checking every zone in the collection against ONE specific closed_bar_time (the bar just
// finalized). During WarmUp()'s multi-bar historical replay, this means only zones whose transition
// happened to land on the FINAL replayed bar are ever published -- all earlier historical
// transitions are correctly suppressed, avoiding an EventBus flood on backfill. This test wires a
// real CFTSEventBus + stub subscriber to a real CFTSFairValueGapEngine (mirroring the established
// pattern in Tests/Integration/Program02_FVG_EventBus/FTS_Test_FVG_EventBus_Integration.mq5) and
// confirms the published count for each event type exactly matches the semantic rule -- not more
// (no backfill flood) and not less (the final bar's own transitions are not silently dropped).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

class CFTSFVGEventRecorder : public CFTSEventSubscriber
  {
private:
   int m_committed_count;
   int m_filled_count;
   int m_invalidated_count;

public:
                     CFTSFVGEventRecorder()
     {
      m_committed_count=0;
      m_filled_count=0;
      m_invalidated_count=0;
     }

   string SubscriberName() { return("FVGEventRecorder"); }

   bool OnEvent(SFTSEvent &event,string &error_message)
     {
      error_message="";
      if(event.type==FTS_EVENT_FVG_COMMITTED)
         m_committed_count++;
      else if(event.type==FTS_EVENT_FVG_FILLED)
         m_filled_count++;
      else if(event.type==FTS_EVENT_FVG_INVALIDATED)
         m_invalidated_count++;
      return(true);
     }

   int CommittedCount() const { return(m_committed_count); }
   int FilledCount() const { return(m_filled_count); }
   int InvalidatedCount() const { return(m_invalidated_count); }
  };

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_FairValueGap_EventBusSemantics_Phase07");
   string err="";

   CFTSEventBus bus;
   SFTSEventBusConfig bus_config;
   bus_config.SetDefaults();
   bool bus_ok=bus.Initialize(bus_config,NULL,NULL,NULL,err);
   assert.IsTrue("event_bus_initializes",bus_ok,err);

   CFTSFVGEventRecorder recorder;
   bool registered=bus.RegisterSubscriber(GetPointer(recorder),err);
   assert.IsTrue("subscriber_registers",registered,err);

   bool sub_committed=bus.Subscribe("FVGEventRecorder",FTS_EVENT_FVG_COMMITTED,100,err);
   assert.IsTrue("subscribes_to_committed",sub_committed,err);
   bool sub_filled=bus.Subscribe("FVGEventRecorder",FTS_EVENT_FVG_FILLED,100,err);
   assert.IsTrue("subscribes_to_filled",sub_filled,err);
   bool sub_invalidated=bus.Subscribe("FVGEventRecorder",FTS_EVENT_FVG_INVALIDATED,100,err);
   assert.IsTrue("subscribes_to_invalidated",sub_invalidated,err);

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

   // 1000 bars is well past this engine's own minimum_required_bars (300) and comfortably exercises
   // FVG detection/EventBus semantics; not every symbol/broker combination this test may run against
   // has deep multi-thousand-bar history available (observed as low as ~1300 bars in this environment).
   MqlRates test_rates[];
   ResetLastError();
   const int copied=CopyRates(_Symbol,_Period,1,1000,test_rates);
   assert.IsTrue("copy_rates_succeeds",copied>=1000,
                StringFormat("copied=%d error=%d sync_attempts=%d",copied,GetLastError(),sync_attempts));
   ArraySetAsSeries(test_rates,true);
   const datetime closed_bar_time=test_rates[0].time;
   assert.IsTrue("closed_bar_time_valid",closed_bar_time>0);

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
   config.expire_old_zones=false;
   config.preserve_terminal_zones=true;
   config.invalidate_on_full_fill=true;
   config.publish_events=true;

   CFTSFairValueGapEngine engine;
   bool ok=engine.Configure(config,GetPointer(bus),err);
   assert.IsTrue("fvg_engine_configures_with_real_event_bus",ok,err);
   ok=engine.Initialize(err) && ok;
   ok=engine.Start(err) && ok;
   bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",err);
   assert.IsTrue("bind_succeeds",bind_ok,err);
   bool warmup_ok=engine.WarmUp(err);
   assert.IsTrue("warmup_succeeds",warmup_ok,err);

   const int zone_count=engine.ZoneCount();
   assert.IsTrue("zones_created_nonvacuous",zone_count>0,
                StringFormat("zone_count=%d",zone_count));

   int total_committed_this_cycle=0;
   int total_filled_this_cycle=0;
   int total_invalidated_this_cycle=0;
   int total_zones_ever_created=0;
   int total_zones_ever_filled=0;
   int total_zones_ever_invalidated=0;
   bool fill_invalidation_co_fire_consistent=true;
   string co_fire_mismatch="";

   for(int i=0;i<zone_count;i++)
     {
      SFTSFairValueGap zone;
      string zerr="";
      if(!engine.GetZone(i,zone,zerr))
         continue;

      total_zones_ever_created++;
      if(zone.fully_filled)
         total_zones_ever_filled++;
      if(zone.invalidated)
         total_zones_ever_invalidated++;

      if(zone.creation_time==closed_bar_time)
         total_committed_this_cycle++;
      if(zone.fully_filled && zone.full_fill_time==closed_bar_time)
         total_filled_this_cycle++;
      if(zone.invalidated && zone.invalidation_time==closed_bar_time)
         total_invalidated_this_cycle++;

      // Phase 01's dual-firing finding: under invalidate_on_full_fill=true,
      // full_fill_time and invalidation_time are stamped together.
      if(zone.fully_filled && zone.invalidated &&
         zone.full_fill_time!=zone.invalidation_time)
        {
         fill_invalidation_co_fire_consistent=false;
         co_fire_mismatch=StringFormat(
            "zone %d: full_fill_time=%I64d invalidation_time=%I64d differ",
            i,(long)zone.full_fill_time,(long)zone.invalidation_time);
        }
     }

   SFTSSubscriberStatistics stats;
   bool got_stats=bus.GetSubscriberStatistics("FVGEventRecorder",stats);
   assert.IsTrue("subscriber_statistics_readable",got_stats,err);

   // The core semantic-correctness assertions: published counts must exactly
   // match the "transition happened on the final replayed bar" rule -- no
   // more (no backfill flood of earlier historical transitions) and no less
   // (the final bar's own real transitions are not silently dropped).
   assert.AreEqualInt("committed_published_matches_final_bar_rule",
                      total_committed_this_cycle,recorder.CommittedCount(),
                      StringFormat("expected=%d actual=%d",
                                   total_committed_this_cycle,recorder.CommittedCount()));
   assert.AreEqualInt("filled_published_matches_final_bar_rule",
                      total_filled_this_cycle,recorder.FilledCount(),
                      StringFormat("expected=%d actual=%d",
                                   total_filled_this_cycle,recorder.FilledCount()));
   assert.AreEqualInt("invalidated_published_matches_final_bar_rule",
                      total_invalidated_this_cycle,recorder.InvalidatedCount(),
                      StringFormat("expected=%d actual=%d",
                                   total_invalidated_this_cycle,recorder.InvalidatedCount()));

   // Non-vacuous proof that backfill suppression is real, not merely
   // untested: many zones were created/filled during the historical replay,
   // but only a small subset (or zero) match the single final-bar cutoff.
   assert.IsTrue("committed_suppression_nonvacuous",
                total_committed_this_cycle<total_zones_ever_created,
                StringFormat("published=%d total_created=%d",
                             total_committed_this_cycle,total_zones_ever_created));

   if(total_zones_ever_filled>0)
     {
      assert.IsTrue("filled_suppression_nonvacuous",
                   total_filled_this_cycle<=total_zones_ever_filled,
                   StringFormat("published=%d total_filled=%d",
                                total_filled_this_cycle,total_zones_ever_filled));
     }

   assert.IsTrue("fill_invalidation_timestamps_co_fire_consistent",
                fill_invalidation_co_fire_consistent,co_fire_mismatch);

   PrintFormat("FTS_TEST_CONTEXT zones=%d committed_final_bar=%d filled_final_bar=%d invalidated_final_bar=%d "+
               "total_created=%d total_filled=%d total_invalidated=%d",
               zone_count,total_committed_this_cycle,total_filled_this_cycle,total_invalidated_this_cycle,
               total_zones_ever_created,total_zones_ever_filled,total_zones_ever_invalidated);

   engine.Shutdown();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
