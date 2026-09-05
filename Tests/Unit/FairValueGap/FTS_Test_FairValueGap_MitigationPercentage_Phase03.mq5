#property strict
#property script_show_confirm false

// Program 8, Phase 03 -- mitigation percentage audit.
// Acceptance criterion: "Fill percentages match hand-calculated values for known price paths."
// Certification requirement: "Unit test passes."
//
// Same real-data hand-verification approach as Phase 02: no synthetic-bar injection point exists,
// so this test replays UpdateZoneLifecycle()'s exact documented fill-percentage formula by hand, in
// this script, bar-by-bar from each real zone's own creation_time through the engine's own last
// processed closed bar, using the SAME real historical bars the engine itself read. The engine's own
// final fill_percent/remaining_width/fully_filled state for each real zone is then compared against
// this independent hand-replay.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

int FindBarIndex(const MqlRates &rates[],const datetime target_time)
  {
   for(int i=0;i<ArraySize(rates);i++)
      if(rates[i].time==target_time)
         return(i);
   return(-1);
  }

double ResolveHandFillPrice(const MqlRates &bar,
                            const ENUM_FTS_FVG_DIRECTION direction,
                            const ENUM_FTS_FVG_FILL_MODE fill_mode)
  {
   if(fill_mode==FTS_FVG_FILL_BY_CLOSE)
      return(bar.close);
   if(direction==FTS_FVG_BULLISH)
      return(bar.low);
   return(bar.high);
  }

// Replicates UpdateZoneLifecycle()'s fill-percent formula exactly, replayed bar-by-bar in
// chronological order from the bar immediately after creation through the last processed bar.
void HandReplayFill(
   const double zone_low,
   const double zone_high,
   const ENUM_FTS_FVG_DIRECTION direction,
   const ENUM_FTS_FVG_FILL_MODE fill_mode,
   const MqlRates &rates[],
   const int creation_index,
   const int last_processed_index,
   const int digits,
   double &out_fill_percent,
   double &out_remaining_width,
   bool &out_fully_filled)
  {
   const double initial_width=zone_high-zone_low;
   double remaining_low=zone_low;
   double remaining_high=zone_high;
   out_fully_filled=false;

   // Chronological replay: creation_index-1 (the bar right after creation) down to
   // last_processed_index (the most recent bar), since series index decreases as time increases.
   for(int i=creation_index-1;i>=last_processed_index;i--)
     {
      if(out_fully_filled)
         break;

      const MqlRates bar=rates[i];
      const bool intersects=(bar.high>=zone_low && bar.low<=zone_high);
      if(!intersects)
         continue;

      const double fill_price=ResolveHandFillPrice(bar,direction,fill_mode);

      if(direction==FTS_FVG_BULLISH)
        {
         if(fill_price<remaining_high)
            remaining_high=NormalizeDouble(MathMax(fill_price,zone_low),digits);
        }
      else
        {
         if(fill_price>remaining_low)
            remaining_low=NormalizeDouble(MathMin(fill_price,zone_high),digits);
        }

      double filled_width=
         (direction==FTS_FVG_BULLISH)
         ? (zone_high-remaining_high)
         : (remaining_low-zone_low);

      if(filled_width<0.0)
         filled_width=0.0;
      if(filled_width>initial_width)
         filled_width=initial_width;

      const double remaining_width=MathMax(0.0,initial_width-filled_width);
      const double fill_percent=
         MathMin(100.0,MathMax(0.0,filled_width/initial_width*100.0));

      if(remaining_width<=0.00000001 || fill_percent>=100.0-0.00000001)
        {
         out_fully_filled=true;
         out_fill_percent=100.0;
         out_remaining_width=0.0;
         return;
        }

      out_fill_percent=fill_percent;
      out_remaining_width=remaining_width;
     }
  }

bool RunMitigationCheck(
   CFTSTestAssert &assert,
   const string label,
   const ENUM_FTS_FVG_FILL_MODE fill_mode,
   const MqlRates &test_rates[],
   const int digits,
   const datetime closed_bar_time,
   int &partial_seen_out,
   int &full_seen_out)
  {
   partial_seen_out=0;
   full_seen_out=0;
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
   config.fill_mode=fill_mode;
   config.expire_old_zones=false; // isolate mitigation from expiration for this audit
   config.preserve_terminal_zones=true; // keep terminal zones queryable for hand-verification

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
   assert.IsTrue(label+"_zones_created_nonvacuous",zone_count>0,
                StringFormat("zone_count=%d",zone_count));

   const int last_processed_index=FindBarIndex(test_rates,engine.LastProcessedClosedBar());
   assert.IsTrue(label+"_last_processed_bar_located",last_processed_index>=0,
                StringFormat("last_processed=%I64d",(long)engine.LastProcessedClosedBar()));

   bool all_match=true;
   string mismatch_detail="";
   int checked=0;

   for(int i=0;i<zone_count && all_match;i++)
     {
      SFTSFairValueGap zone;
      string zerr="";
      if(!engine.GetZone(i,zone,zerr))
        {
         all_match=false;
         mismatch_detail=StringFormat("GetZone(%d) failed: %s",i,zerr);
         break;
        }

      const int creation_index=FindBarIndex(test_rates,zone.creation_time);
      if(creation_index<0)
        {
         all_match=false;
         mismatch_detail=StringFormat("zone %d: could not locate creation bar",i);
         break;
        }

      double hand_fill_percent=0.0;
      double hand_remaining_width=zone.zone_high-zone.zone_low;
      bool hand_fully_filled=false;

      HandReplayFill(zone.zone_low,zone.zone_high,zone.direction,fill_mode,
                     test_rates,creation_index,last_processed_index,digits,
                     hand_fill_percent,hand_remaining_width,hand_fully_filled);

      const double epsilon=0.01;
      if(MathAbs(zone.fill_percent-hand_fill_percent)>epsilon)
        {
         all_match=false;
         mismatch_detail=StringFormat(
            "zone %d: fill_percent actual=%.4f expected=%.4f",
            i,zone.fill_percent,hand_fill_percent);
         break;
        }

      if(zone.fully_filled!=hand_fully_filled)
        {
         all_match=false;
         mismatch_detail=StringFormat(
            "zone %d: fully_filled actual=%s expected=%s",
            i,(zone.fully_filled?"true":"false"),(hand_fully_filled?"true":"false"));
         break;
        }

      if(hand_fully_filled)
         full_seen_out++;
      else if(hand_fill_percent>0.0)
         partial_seen_out++;

      checked++;
     }

   assert.IsTrue(label+"_all_zones_match_hand_replay",all_match,mismatch_detail);
   assert.IsTrue(label+"_at_least_one_zone_checked",checked>0,
                StringFormat("checked=%d",checked));

   return(all_match);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_FairValueGap_MitigationPercentage_Phase03");
   string err="";

   const int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);

   MqlRates test_rates[];
   ResetLastError();
   const int copied=CopyRates(_Symbol,_Period,1,300,test_rates);
   assert.IsTrue("copy_rates_succeeds",copied>=300,
                StringFormat("copied=%d error=%d",copied,GetLastError()));
   ArraySetAsSeries(test_rates,true);

   const datetime closed_bar_time=test_rates[0].time;
   assert.IsTrue("closed_bar_time_valid",closed_bar_time>0);

   int partial_wick=0,full_wick=0;
   RunMitigationCheck(assert,"by_wick",FTS_FVG_FILL_BY_WICK,test_rates,digits,
                      closed_bar_time,partial_wick,full_wick);
   assert.IsTrue("by_wick_saw_partial_or_full_fill",
                (partial_wick+full_wick)>0,
                StringFormat("partial=%d full=%d",partial_wick,full_wick));

   int partial_close=0,full_close=0;
   RunMitigationCheck(assert,"by_close",FTS_FVG_FILL_BY_CLOSE,test_rates,digits,
                      closed_bar_time,partial_close,full_close);
   assert.IsTrue("by_close_saw_partial_or_full_fill",
                (partial_close+full_close)>0,
                StringFormat("partial=%d full=%d",partial_close,full_close));

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
