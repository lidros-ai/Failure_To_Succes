#property strict
#property script_show_confirm false

// Program 8, Phase 02 -- zone creation/geometry audit.
// Acceptance criterion: "Created zones match manually-verified imbalances on a fixed historical
// dataset." Certification requirement: "Regression comparison."
//
// FTS_FairValueGapEngine has no synthetic-bar injection point -- WarmUp()/Refresh() always pull
// real closed-bar history via CopyRates() internally. This test therefore uses the same approach
// established for Program 9 (Order Block): copy the SAME real historical bars the engine itself
// will read, replicate the documented three-candle geometry formula by hand in this script, and
// assert the engine's own real detected zones match the hand computation exactly, per geometry mode.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

double NormPx(const double price,const int digits)
  {
   return(NormalizeDouble(price,digits));
  }

void ResolveBodyBounds(const MqlRates &bar,double &body_low,double &body_high)
  {
   body_low=MathMin(bar.open,bar.close);
   body_high=MathMax(bar.open,bar.close);
  }

// Replicates ResolveCandidateGeometry() exactly, for hand-verification.
bool HandComputeGeometry(
   const ENUM_FTS_FVG_GEOMETRY_MODE geometry_mode,
   const ENUM_FTS_FVG_DIRECTION direction,
   const MqlRates &older_bar,
   const MqlRates &newer_bar,
   const int digits,
   double &zone_low,
   double &zone_high)
  {
   double older_body_low=0.0,older_body_high=0.0;
   double newer_body_low=0.0,newer_body_high=0.0;
   ResolveBodyBounds(older_bar,older_body_low,older_body_high);
   ResolveBodyBounds(newer_bar,newer_body_low,newer_body_high);

   if(direction==FTS_FVG_BULLISH)
     {
      if(geometry_mode==FTS_FVG_GEOMETRY_WICK_TO_WICK)
        { zone_low=older_bar.high; zone_high=newer_bar.low; }
      else if(geometry_mode==FTS_FVG_GEOMETRY_BODY_TO_BODY)
        { zone_low=older_body_high; zone_high=newer_body_low; }
      else
        { zone_low=MathMax(older_bar.high,older_body_high); zone_high=MathMin(newer_bar.low,newer_body_low); }
     }
   else
     {
      if(geometry_mode==FTS_FVG_GEOMETRY_WICK_TO_WICK)
        { zone_low=newer_bar.high; zone_high=older_bar.low; }
      else if(geometry_mode==FTS_FVG_GEOMETRY_BODY_TO_BODY)
        { zone_low=newer_body_high; zone_high=older_body_low; }
      else
        { zone_low=MathMax(newer_bar.high,newer_body_high); zone_high=MathMin(older_bar.low,older_body_low); }
     }

   zone_low=NormPx(zone_low,digits);
   zone_high=NormPx(zone_high,digits);
   return(zone_high>zone_low);
  }

// Finds the exact bar index in test_rates[] (series-ordered) matching a given time.
int FindBarIndex(const MqlRates &test_rates[],const datetime target_time)
  {
   for(int i=0;i<ArraySize(test_rates);i++)
      if(test_rates[i].time==target_time)
         return(i);
   return(-1);
  }

bool RunGeometryModeCheck(
   CFTSTestAssert &assert,
   const string label,
   const ENUM_FTS_FVG_GEOMETRY_MODE geometry_mode,
   const MqlRates &test_rates[],
   const int digits,
   const double point,
   const datetime closed_bar_time,
   int &zones_found_out)
  {
   zones_found_out=0;
   string err="";

   SFTSFairValueGapConfig config;
   config.SetDefaults();
   config.symbol=_Symbol;
   config.timeframe=_Period;
   config.history_bars=200;
   config.geometry_mode=geometry_mode;
   config.overlap_policy=FTS_FVG_OVERLAP_ALLOW;
   config.allow_nested_zones=true;
   config.minimum_gap_points=1;
   config.minimum_middle_body_ratio=0.0;
   config.minimum_displacement_percent=0.0;
   config.minimum_quality_score=0.0;
   config.use_automatic_threshold=false;
   config.require_middle_candle_displacement=false;
   config.require_directional_close=true;
   config.normalize_geometry_to_symbol_precision=true;

   CFTSFairValueGapEngine engine;
   bool ok=true;
   ok=engine.Configure(config,err) && ok;
   assert.IsTrue(label+"_configures",ok,err);
   ok=engine.Initialize(err) && ok;
   assert.IsTrue(label+"_initializes",ok,err);
   ok=engine.Start(err) && ok;
   assert.IsTrue(label+"_starts",ok,err);

   bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",err);
   assert.IsTrue(label+"_bind_succeeds",bind_ok,err);

   bool warmup_ok=engine.WarmUp(err);
   assert.IsTrue(label+"_warmup_succeeds",warmup_ok,err);

   const int zone_count=engine.ZoneCount();
   zones_found_out=zone_count;
   assert.IsTrue(label+"_zones_created_nonvacuous",zone_count>0,
                StringFormat("zone_count=%d",zone_count));

   bool all_match=true;
   string mismatch_detail="";
   int checked=0;

   for(int i=0;i<zone_count;i++)
     {
      SFTSFairValueGap zone;
      string zerr="";
      if(!engine.GetZone(i,zone,zerr))
        {
         all_match=false;
         mismatch_detail=StringFormat("GetZone(%d) failed: %s",i,zerr);
         break;
        }

      const int older_index=FindBarIndex(test_rates,zone.source.older_time);
      const int newer_index=FindBarIndex(test_rates,zone.source.newer_time);
      if(older_index<0 || newer_index<0)
        {
         all_match=false;
         mismatch_detail=StringFormat("zone %d: could not locate source bars in test_rates",i);
         break;
        }

      double expected_low=0.0,expected_high=0.0;
      const bool geometry_valid=HandComputeGeometry(
         geometry_mode,zone.direction,
         test_rates[older_index],test_rates[newer_index],
         digits,expected_low,expected_high);

      if(!geometry_valid)
        {
         all_match=false;
         mismatch_detail=StringFormat("zone %d: hand-computed geometry is not a valid gap",i);
         break;
        }

      const double epsilon=point*0.01;
      if(MathAbs(zone.zone_low-expected_low)>epsilon ||
         MathAbs(zone.zone_high-expected_high)>epsilon)
        {
         all_match=false;
         mismatch_detail=StringFormat(
            "zone %d: actual=[%.5f,%.5f] expected=[%.5f,%.5f]",
            i,zone.zone_low,zone.zone_high,expected_low,expected_high);
         break;
        }

      const double expected_gap_points=(expected_high-expected_low)/point;
      if(MathAbs(zone.gap_points-expected_gap_points)>0.01)
        {
         all_match=false;
         mismatch_detail=StringFormat(
            "zone %d: gap_points actual=%.4f expected=%.4f",
            i,zone.gap_points,expected_gap_points);
         break;
        }

      // require_directional_close=true is configured; verify the middle candle's
      // close direction independently.
      const int middle_index=FindBarIndex(test_rates,zone.source.middle_time);
      if(middle_index<0)
        {
         all_match=false;
         mismatch_detail=StringFormat("zone %d: could not locate middle bar",i);
         break;
        }
      const MqlRates middle_bar=test_rates[middle_index];
      if(zone.direction==FTS_FVG_BULLISH && middle_bar.close<=middle_bar.open)
        {
         all_match=false;
         mismatch_detail=StringFormat("zone %d: bullish zone but middle candle did not close bullish",i);
         break;
        }
      if(zone.direction==FTS_FVG_BEARISH && middle_bar.close>=middle_bar.open)
        {
         all_match=false;
         mismatch_detail=StringFormat("zone %d: bearish zone but middle candle did not close bearish",i);
         break;
        }

      checked++;
     }

   assert.IsTrue(label+"_all_zones_match_hand_computation",all_match,mismatch_detail);
   assert.IsTrue(label+"_at_least_one_zone_checked",checked>0,
                StringFormat("checked=%d",checked));

   return(all_match && zone_count>0);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_FairValueGap_ZoneGeometry_Phase02");
   string err="";

   const double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   const int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);

   MqlRates test_rates[];
   ResetLastError();
   const int copied=CopyRates(_Symbol,_Period,1,200,test_rates);
   assert.IsTrue("copy_rates_succeeds",copied>=200,
                StringFormat("copied=%d error=%d",copied,GetLastError()));
   ArraySetAsSeries(test_rates,true);

   const datetime closed_bar_time=test_rates[0].time;
   assert.IsTrue("closed_bar_time_valid",closed_bar_time>0);

   int zones_wick=0,zones_body=0,zones_hybrid=0;

   RunGeometryModeCheck(assert,"wick_to_wick",FTS_FVG_GEOMETRY_WICK_TO_WICK,
                        test_rates,digits,point,closed_bar_time,zones_wick);
   RunGeometryModeCheck(assert,"body_to_body",FTS_FVG_GEOMETRY_BODY_TO_BODY,
                        test_rates,digits,point,closed_bar_time,zones_body);
   RunGeometryModeCheck(assert,"hybrid",FTS_FVG_GEOMETRY_HYBRID,
                        test_rates,digits,point,closed_bar_time,zones_hybrid);

   //=====================================================================
   // Minimum-gap-points threshold: an artificially huge minimum should
   // reject every candidate outright, regardless of real geometry.
   //=====================================================================
   {
      SFTSFairValueGapConfig config;
      config.SetDefaults();
      config.symbol=_Symbol;
      config.timeframe=_Period;
      config.history_bars=200;
      config.geometry_mode=FTS_FVG_GEOMETRY_WICK_TO_WICK;
      config.overlap_policy=FTS_FVG_OVERLAP_ALLOW;
      config.minimum_gap_points=1000000;
      config.minimum_middle_body_ratio=0.0;
      config.minimum_displacement_percent=0.0;
      config.minimum_quality_score=0.0;
      config.use_automatic_threshold=false;
      config.require_middle_candle_displacement=false;

      CFTSFairValueGapEngine engine;
      bool ok=engine.Configure(config,err);
      assert.IsTrue("huge_min_gap_configures",ok,err);
      ok=engine.Initialize(err) && ok;
      ok=engine.Start(err) && ok;
      bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",err);
      assert.IsTrue("huge_min_gap_bind_succeeds",bind_ok,err);
      bool warmup_ok=engine.WarmUp(err);
      assert.IsTrue("huge_min_gap_warmup_succeeds",warmup_ok,err);

      assert.AreEqualInt("huge_min_gap_zero_zones",0,engine.ZoneCount(),
                         StringFormat("zone_count=%d",engine.ZoneCount()));

      SFTSFairValueGapStatistics stats=engine.Statistics();
      assert.IsTrue("huge_min_gap_size_rejections_recorded",
                    stats.rejections.gap_size_rejected>0,
                    StringFormat("gap_size_rejected=%d",(int)stats.rejections.gap_size_rejected));
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
