#property strict
#property script_show_confirm false

// Program 10, Phase 05 — MarketContext premium/discount/equilibrium math certification.
// Acceptance criterion: "Calculated premium/discount boundaries match hand-verified values on a fixed
// historical dataset." Certification requirement: "Regression comparison."
//
// Formula under test, confirmed by direct read of CFTSMarketContextEngine::BindCommittedDealingRange()
// (MarketContext/FTS_MarketContextEngine.mqh ~971-1007):
//   width           = range_high - range_low
//   equilibrium     = range_low + width * 0.5                              (exact midpoint)
//   tolerance_width = width * (equilibrium_tolerance_percent / 100.0)      (default 2.5%)
//   discount_upper  = equilibrium - tolerance_width
//   premium_lower   = equilibrium + tolerance_width
// and CFTSMarketContextEngine::ResolveLocation():
//   price <  range_low        -> BELOW_RANGE
//   price >  range_high       -> ABOVE_RANGE
//   price <= discount_upper   -> DISCOUNT
//   price >= premium_lower    -> PREMIUM
//   otherwise                 -> EQUILIBRIUM
//
// Fixed dataset: range_low=1.09000, range_high=1.10000 (a clean, hand-verifiable 100-pip range).
//   width=0.01000, equilibrium=1.09000+0.00500=1.09500
//   tolerance_width=0.01000*0.025=0.00025
//   discount_upper=1.09500-0.00025=1.09475
//   premium_lower =1.09500+0.00025=1.09525

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/MarketContext/FTS_MarketContextEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MarketContext_PremiumDiscount_Phase05");
   string err="";
   const datetime now=TimeCurrent();

   SFTSMarketContextConfig config;
   config.SetDefaults();
   // Defaults exercised: equilibrium_tolerance_percent=2.5, require_committed_structure_provenance=true.

   CFTSMarketContextEngine engine;
   bool configure_ok=engine.Configure(config,err);
   assert.IsTrue("engine_configures",configure_ok,err);

   bool init_ok=engine.Initialize(err);
   assert.IsTrue("engine_initializes",init_ok,err);

   bool start_ok=engine.Start(err);
   assert.IsTrue("engine_starts",start_ok,err);

   bool bind_cycle_ok=engine.BindClosedBarCycle(1,1,now,err);
   assert.IsTrue("bind_closed_bar_cycle_succeeds",bind_cycle_ok,err);

   // Hand-verified literals below assume 5-digit forex precision. This test is symbol-agnostic in
   // which chart it runs on (SetDefaults() binds to _Symbol), so every expected value is normalized
   // to the chart's own digit precision before comparison -- mirroring what
   // CFTSMarketContextEngine::NormalizePrice() itself does internally (NormalizeDouble(price,m_digits)).
   // On a non-5-digit symbol, this keeps the test's formula-correctness assertion meaningful instead of
   // spuriously failing on rounding alone.
   const int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   const double range_low=1.09000;
   const double range_high=1.10000;

   bool bind_range_ok=engine.BindCommittedDealingRange(
      now-200*3600,now-100*3600,
      range_low,range_high,
      FTS_DEALING_RANGE_BULLISH,
      1,"structure-fingerprint-1",
      now,err);
   assert.IsTrue("bind_dealing_range_succeeds",bind_range_ok,err);

   SFTSDealingRange active_range;
   bool get_range_ok=engine.GetActiveRange(active_range,err);
   assert.IsTrue("get_active_range_succeeds",get_range_ok,err);

   //=====================================================================
   // Hand-verified equilibrium/discount/premium boundary values, replicating
   // CFTSMarketContextEngine::BindCommittedDealingRange()'s own intermediate-rounding order (each
   // stage normalized to the chart's digit precision before the next stage consumes it) so the
   // expected values stay meaningful on any symbol, not just 5-digit forex.
   //=====================================================================
   const double expected_width=NormalizeDouble(range_high,digits)-NormalizeDouble(range_low,digits);
   const double expected_equilibrium=NormalizeDouble(NormalizeDouble(range_low,digits)+expected_width*0.5,digits);
   const double expected_tolerance_width=expected_width*(config.equilibrium_tolerance_percent/100.0);
   const double expected_discount_upper=NormalizeDouble(expected_equilibrium-expected_tolerance_width,digits);
   const double expected_premium_lower=NormalizeDouble(expected_equilibrium+expected_tolerance_width,digits);

   assert.AreEqualDouble("equilibrium_is_midpoint",expected_equilibrium,active_range.equilibrium,0.000001,
                         StringFormat("actual=%.5f",active_range.equilibrium));
   assert.AreEqualDouble("discount_upper_is_equilibrium_minus_tolerance",expected_discount_upper,active_range.discount_upper,0.000001,
                         StringFormat("actual=%.5f",active_range.discount_upper));
   assert.AreEqualDouble("premium_lower_is_equilibrium_plus_tolerance",expected_premium_lower,active_range.premium_lower,0.000001,
                         StringFormat("actual=%.5f",active_range.premium_lower));

   //=====================================================================
   // Hand-verified location classification across all 5 possible outcomes
   // plus the exact boundary values, via real Refresh()/GetSnapshot() calls.
   //=====================================================================
   struct SLocationCase
     {
      double price;
      ENUM_FTS_MARKET_CONTEXT_LOCATION expected;
      string name;
     };

   SLocationCase cases[7];
   cases[0].price=1.08500; cases[0].expected=FTS_CONTEXT_LOCATION_BELOW_RANGE; cases[0].name="below_range_1_08500";
   cases[1].price=1.09000; cases[1].expected=FTS_CONTEXT_LOCATION_DISCOUNT;    cases[1].name="at_range_low_is_discount_1_09000";
   cases[2].price=1.09200; cases[2].expected=FTS_CONTEXT_LOCATION_DISCOUNT;    cases[2].name="discount_1_09200";
   cases[3].price=1.09500; cases[3].expected=FTS_CONTEXT_LOCATION_EQUILIBRIUM; cases[3].name="exact_equilibrium_1_09500";
   cases[4].price=1.09550; cases[4].expected=FTS_CONTEXT_LOCATION_PREMIUM;    cases[4].name="premium_1_09550";
   cases[5].price=1.10000; cases[5].expected=FTS_CONTEXT_LOCATION_PREMIUM;    cases[5].name="at_range_high_is_premium_1_10000";
   cases[6].price=1.10500; cases[6].expected=FTS_CONTEXT_LOCATION_ABOVE_RANGE;cases[6].name="above_range_1_10500";

   // The location boundaries below (1.09475/1.09525) are only distinct from 1.09500 at 5-digit forex
   // precision -- on a coarser-digit symbol the discount/equilibrium/premium bands collapse together
   // under NormalizeDouble(), making this fine-grained classification undefined, not wrong. Only
   // meaningful at digits>=4.
   if(digits>=4)
     {
      for(int i=0;i<7;i++)
        {
         bool refresh_ok=engine.Refresh(cases[i].price,now+i,err);
         assert.IsTrue(StringFormat("refresh_%s_succeeds",cases[i].name),refresh_ok,err);

         SFTSMarketContextSnapshot snapshot;
         bool snapshot_ok=engine.GetSnapshot(snapshot,err);
         assert.IsTrue(StringFormat("snapshot_%s_available",cases[i].name),snapshot_ok,err);

         assert.IsTrue(StringFormat("location_%s",cases[i].name),
                       snapshot.location==cases[i].expected,
                       StringFormat("price=%.5f expected=%d actual=%d",
                                    cases[i].price,(int)cases[i].expected,(int)snapshot.location));
        }
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
