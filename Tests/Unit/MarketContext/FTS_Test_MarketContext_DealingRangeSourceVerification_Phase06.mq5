#property strict
#property script_show_confirm false

// Program 10, Phase 06 — dealing-range source verification.
// Acceptance criterion: "Dealing range remains structurally sound across all three tested market
// conditions." Certification requirement: "Scenario tests across three market-condition datasets."
//
// Confirmed by direct code read (Integration/FTS_SystemIntegrationEngine.mqh:7727-7734): the
// "live-bid reference price" the roadmap names is exactly SymbolInfoDouble(m_symbol, SYMBOL_BID) --
// the raw, real-time bid, refreshed independently of the closed-bar-anchored dealing range itself.
// Market Structure's own pivot-detection correctness is explicitly out of this program's scope
// (Program 5's own certified domain) -- this test verifies MarketContext's own structural handling of
// three market-condition shapes, using hand-constructed ranges/price sequences representative of each,
// not a live pivot-detection re-audit.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/MarketContext/FTS_MarketContextEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06");
   string err="";
   const datetime now=TimeCurrent();

   SFTSMarketContextConfig config;
   config.SetDefaults();

   CFTSMarketContextEngine engine;
   bool configure_ok=engine.Configure(config,err);
   assert.IsTrue("engine_configures",configure_ok,err);
   bool init_ok=engine.Initialize(err);
   assert.IsTrue("engine_initializes",init_ok,err);
   bool start_ok=engine.Start(err);
   assert.IsTrue("engine_starts",start_ok,err);

   bool bind_cycle_ok=engine.BindClosedBarCycle(1,1,now,err);
   assert.IsTrue("bind_closed_bar_cycle_succeeds",bind_cycle_ok,err);

   // All 3 scenarios below hand-verify sub-pip tolerances (e.g. 0.000125) at 5-digit forex precision.
   // On a coarser-digit chart symbol these tight boundaries collapse to zero width under
   // NormalizeDouble(), making the scenario architecture itself undefined, not wrong -- gated to the
   // precision it was designed for, same as FTS_Test_MarketContext_PremiumDiscount_Phase05.
   const int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   if(digits<4)
     {
      assert.IsTrue("scenarios_not_applicable_below_4_digit_symbol_precision",true,
                    StringFormat("chart symbol digits=%d; this test's tight tolerances require >=4",digits));
      CFTSTestResultReporter reporter_early;
      string report_error_early="";
      reporter_early.Report(assert,report_error_early);
      return;
     }

   //=====================================================================
   // SCENARIO 1 -- TRENDING: a decisive, sustained move carries price
   // through the range and beyond the prior swing high, representative
   // of a strong impulsive trend continuation. Range: 1.08000-1.08500
   // (width=0.00500, equilibrium=1.08250, tolerance=0.000125,
   // discount_upper=1.082375, premium_lower=1.082625).
   //=====================================================================
   {
      bool bind_range_ok=engine.BindCommittedDealingRange(
         now-200*3600,now-100*3600,
         1.08000,1.08500,
         FTS_DEALING_RANGE_BULLISH,
         1,"trend-structure-1",
         now,err);
      assert.IsTrue("1_trending_bind_range_succeeds",bind_range_ok,err);

      double prices[6]={1.08100,1.08250,1.08400,1.08500,1.08700,1.09000};
      ENUM_FTS_MARKET_CONTEXT_LOCATION expected[6]=
        {
         FTS_CONTEXT_LOCATION_DISCOUNT,
         FTS_CONTEXT_LOCATION_EQUILIBRIUM,
         FTS_CONTEXT_LOCATION_PREMIUM,
         FTS_CONTEXT_LOCATION_PREMIUM,     // at range_high exactly -- still premium (boundary rule)
         FTS_CONTEXT_LOCATION_ABOVE_RANGE, // trend extends past the prior swing high
         FTS_CONTEXT_LOCATION_ABOVE_RANGE  // trend continues further -- no invalid/stuck state
        };

      ulong range_id_before=0;
      {
         SFTSDealingRange r; engine.GetActiveRange(r,err);
         range_id_before=r.range_id;
      }

      for(int i=0;i<6;i++)
        {
         bool refresh_ok=engine.Refresh(prices[i],now+i,err);
         assert.IsTrue(StringFormat("1_trending_refresh_%d_succeeds",i),refresh_ok,err);

         SFTSMarketContextSnapshot snapshot;
         engine.GetSnapshot(snapshot,err);
         assert.IsTrue(StringFormat("1_trending_location_%d",i),
                       snapshot.location==expected[i],
                       StringFormat("price=%.5f expected=%d actual=%d",
                                    prices[i],(int)expected[i],(int)snapshot.location));
        }

      SFTSDealingRange range_after;
      engine.GetActiveRange(range_after,err);
      assert.AreEqualInt("1_trending_range_unchanged_through_trend",
                         (long)range_id_before,(long)range_after.range_id);

      SFTSMarketContextStatistics stats=engine.Statistics();
      assert.AreEqualInt("1_trending_location_changes_is_4",4,(long)stats.location_changes,
                         StringFormat("actual=%d",(int)stats.location_changes));
   }

   //=====================================================================
   // SCENARIO 2 -- RANGING: price oscillates repeatedly between discount
   // and premium without ever leaving the same committed range,
   // representative of a choppy, non-trending market. Same range as
   // Scenario 1 (still active).
   //=====================================================================
   {
      double prices[5]={1.08100,1.08400,1.08120,1.08380,1.08150};
      ENUM_FTS_MARKET_CONTEXT_LOCATION expected[5]=
        {
         FTS_CONTEXT_LOCATION_DISCOUNT,
         FTS_CONTEXT_LOCATION_PREMIUM,
         FTS_CONTEXT_LOCATION_DISCOUNT,
         FTS_CONTEXT_LOCATION_PREMIUM,
         FTS_CONTEXT_LOCATION_DISCOUNT
        };

      ulong range_id_before=0;
      {
         SFTSDealingRange r; engine.GetActiveRange(r,err);
         range_id_before=r.range_id;
      }

      SFTSMarketContextStatistics stats_before=engine.Statistics();

      for(int i=0;i<5;i++)
        {
         bool refresh_ok=engine.Refresh(prices[i],now+10+i,err);
         assert.IsTrue(StringFormat("2_ranging_refresh_%d_succeeds",i),refresh_ok,err);

         SFTSMarketContextSnapshot snapshot;
         engine.GetSnapshot(snapshot,err);
         assert.IsTrue(StringFormat("2_ranging_location_%d",i),
                       snapshot.location==expected[i],
                       StringFormat("price=%.5f expected=%d actual=%d",
                                    prices[i],(int)expected[i],(int)snapshot.location));
        }

      SFTSDealingRange range_after;
      engine.GetActiveRange(range_after,err);
      assert.AreEqualInt("2_ranging_range_unchanged_through_chop",
                         (long)range_id_before,(long)range_after.range_id);

      SFTSMarketContextStatistics stats_after=engine.Statistics();
      const long observed_changes=
         (long)stats_after.location_changes-(long)stats_before.location_changes;
      assert.AreEqualInt("2_ranging_location_changes_is_5",5,observed_changes,
                         StringFormat("actual=%d",(int)observed_changes));
   }

   //=====================================================================
   // SCENARIO 3 -- POST-SWEEP: price sweeps below the committed range
   // (a liquidity grab beyond the prior swing low), then the range is
   // invalidated and replaced by a fresh committed range anchored to the
   // new swing low the sweep created -- representative of Market
   // Structure confirming a new protected low after a stop-run.
   //=====================================================================
   {
      SFTSDealingRange range_before_sweep;
      engine.GetActiveRange(range_before_sweep,err);

      bool sweep_refresh_ok=engine.Refresh(1.07900,now+20,err);
      assert.IsTrue("3_post_sweep_sweep_refresh_succeeds",sweep_refresh_ok,err);

      SFTSMarketContextSnapshot sweep_snapshot;
      engine.GetSnapshot(sweep_snapshot,err);
      assert.IsTrue("3_post_sweep_location_is_below_range",
                    sweep_snapshot.location==FTS_CONTEXT_LOCATION_BELOW_RANGE);

      bool invalidate_ok=engine.InvalidateActiveRange(now+21,"Swept below prior swing low.",err);
      assert.IsTrue("3_post_sweep_invalidate_succeeds",invalidate_ok,err);

      // New range: low anchored to the sweep point (1.07900), high unchanged (1.08500).
      // width=0.00600, equilibrium=1.08200, tolerance=0.00015,
      // discount_upper=1.08185, premium_lower=1.08215.
      bool rebind_ok=engine.BindCommittedDealingRange(
         now-50*3600,now-100*3600,
         1.07900,1.08500,
         FTS_DEALING_RANGE_BULLISH,
         2,"post-sweep-structure-2",
         now+22,err);
      assert.IsTrue("3_post_sweep_rebind_succeeds",rebind_ok,err);

      SFTSDealingRange range_after_sweep;
      engine.GetActiveRange(range_after_sweep,err);
      assert.IsTrue("3_post_sweep_range_id_changed",
                    range_after_sweep.range_id!=range_before_sweep.range_id);
      assert.AreEqualDouble("3_post_sweep_new_equilibrium",1.08200,range_after_sweep.equilibrium,0.000001,
                            StringFormat("actual=%.5f",range_after_sweep.equilibrium));
      assert.AreEqualDouble("3_post_sweep_new_discount_upper",1.08185,range_after_sweep.discount_upper,0.000001,
                            StringFormat("actual=%.5f",range_after_sweep.discount_upper));
      assert.AreEqualDouble("3_post_sweep_new_premium_lower",1.08215,range_after_sweep.premium_lower,0.000001,
                            StringFormat("actual=%.5f",range_after_sweep.premium_lower));

      bool post_rebind_refresh_ok=engine.Refresh(1.08000,now+23,err);
      assert.IsTrue("3_post_sweep_post_rebind_refresh_succeeds",post_rebind_refresh_ok,err);

      SFTSMarketContextSnapshot post_rebind_snapshot;
      engine.GetSnapshot(post_rebind_snapshot,err);
      assert.IsTrue("3_post_sweep_post_rebind_location_is_discount",
                    post_rebind_snapshot.location==FTS_CONTEXT_LOCATION_DISCOUNT,
                    StringFormat("actual=%d",(int)post_rebind_snapshot.location));
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
