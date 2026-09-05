#property strict
#property script_show_confirm false

// Program 12, Phase 04 -- Retracement-Entry Policy Audit. Tests/Scenario/SetupExpiringBeforeRetracement/,
// named per the repository audit brief's "Expected test files" list for Program 12.
//
// This scenario walks the exact narrative its name describes: a CHOCH-adjacent Order Block setup is
// detected, Entry computes a PENDING (not market) entry price at the zone's retracement level per the
// engine's own SHIPPED DEFAULT configuration, price never comes back to fill it, and the setup
// correctly expires via the ordinary max-age mechanism rather than ever silently converting to an
// immediate market fill or sitting pending forever.
//
// KEY DISCOVERY THIS PHASE (see Phase04-RetracementEntryPolicy-Report.md for full detail): no
// candidate-state-level "RETRACEMENT_PENDING"/"ZONE_TOUCHED" concept exists anywhere in this engine
// (confirmed across Phases 01-03's 100% file coverage) -- the mechanism is architecturally different
// and, on inspection, considerably simpler: SFTSEntryEngineConfig::SetDefaults() ships
// order_style=FTS_ENTRY_ORDER_STYLE_LIMIT and entry_price_method=FTS_ENTRY_PRICE_ORDER_BLOCK_MIDPOINT
// as its DEFAULT (Entry/FTS_EntryEngine.mqh lines 846-850) -- every candidate is, by default, a
// pending limit order sitting at the Order Block's own zone level, not an immediate market fill.
// "Retracement" is enforced by ordinary broker pending-order semantics (the order simply cannot fill
// until price returns to its level), not by Entry tracking a distinct waiting state itself. The
// config's own Validate() (lines 1163-1174) additionally guards against the one way this could be
// misconfigured into nonsense: a MARKET order style can never be paired with a zone-based entry price
// method.
//
// DIRECTLY TESTED (this file, real executable evidence, real CFTSEntryPriceCalculator/
// CFTSEntryStopLossCalculator/CFTSEntryCandidateBuilder classes, not hand-faked results):
//   - with the engine's own default config, a computed entry price at an Order Block zone sitting far
//     from current market price is genuinely the ZONE level, not silently blended toward or replaced
//     by the market price, and is correctly flagged pending (not market)
//   - the paired default stop-loss method anchors at the same zone's own invalidation boundary
//   - a candidate built around that pending, never-yet-filled price correctly expires via the ordinary
//     AGE_BARS mechanism (already proven in Phase 02) when its max age is reached, composing that
//     already-proven piece into this new narrative rather than re-deriving it
//   - the order_style/entry_price_method misconfiguration guard genuinely rejects the nonsensical
//     "market order at a zone price" combination
//
// STATIC CODE-TRACE / NOT RE-TESTED HERE: the take-profit ladder and risk/quality scoring math
// (already independently proven correct in Phase 01's structural read and are not specific to the
// retracement question); the real end-to-end Confirmation->Entry live pipeline (building a fully-valid
// SFTSConfirmationResult fixture -- 7 nested Confirmation-engine evidence sub-structs -- was judged
// disproportionate in Phase 02 for the same reason it is here; this scenario instead calls the real
// CFTSEntryPriceCalculator/CFTSEntryStopLossCalculator/CFTSEntryCandidateBuilder classes directly with
// a minimal SFTSConfirmationResult fixture populated only with the fields those two calculators
// actually read, confirmed by direct code trace, composed with the same hand-built-candidate technique
// already validated in Phase 02's own test).
//
// UNTESTED ASSUMPTION: whether Execution (Program 14, NOT_STARTED) actually places a genuine broker
// pending order and respects these flags when it exists -- outside this program's own scope.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimal SFTSConfirmationResult carrying one valid Order  |
//| Block zone -- only the fields CFTSEntryPriceCalculator and       |
//| CFTSEntryStopLossCalculator actually read (confirmed by direct   |
//| code trace: symbol/timeframe match check, then                  |
//| order_block_evidence.valid/zone_low/zone_high/midpoint only).    |
//+------------------------------------------------------------------+
void BuildConfirmationWithZone(
   const string   symbol,
   const datetime now,
   const double   zone_low,
   const double   zone_high,
   SFTSConfirmationResult &confirmation)
  {
   confirmation.Reset();
   confirmation.symbol    = symbol;
   confirmation.timeframe = PERIOD_H1;

   confirmation.order_block_evidence.Reset();
   confirmation.order_block_evidence.symbol                = symbol;
   confirmation.order_block_evidence.timeframe              = PERIOD_H1;
   confirmation.order_block_evidence.order_block_id         = 1;
   confirmation.order_block_evidence.order_block_event_id   = 1;
   confirmation.order_block_evidence.analysis_cycle_id      = 1;
   confirmation.order_block_evidence.snapshot_generation    = 1;
   confirmation.order_block_evidence.order_block_event_fingerprint = "obfp";
   confirmation.order_block_evidence.evidence_time          = now-500;
   confirmation.order_block_evidence.confirmation_time      = now-500;
   confirmation.order_block_evidence.last_update_time       = now-500;
   confirmation.order_block_evidence.zone_low               = zone_low;
   confirmation.order_block_evidence.zone_high               = zone_high;
   confirmation.order_block_evidence.midpoint                = (zone_low+zone_high)/2.0;
   confirmation.order_block_evidence.score                   = 80.0;
   confirmation.order_block_evidence.mitigation_percent      = 0.0;
   confirmation.order_block_evidence.bullish                 = true;
   confirmation.order_block_evidence.bearish                 = false;
   confirmation.order_block_evidence.targetable               = true;
   confirmation.order_block_evidence.terminal                 = false;
   confirmation.order_block_evidence.committed                = true;
   confirmation.order_block_evidence.consumed                 = false;
   confirmation.order_block_evidence.accepted                 = true;
   confirmation.order_block_evidence.contradictory            = false;
   confirmation.order_block_evidence.valid                    = true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_SetupExpiringBeforeRetracement");
   string err="";

   const string   symbol = "EURUSD";
   const datetime now    = TimeCurrent();

   if(!SymbolSelect(symbol,true))
     {
      assert.Fail("symbol_select",StringFormat("SymbolSelect failed for %s, error=%d",symbol,GetLastError()));
      CFTSTestResultReporter reporter0;
      string report_error0="";
      reporter0.Report(assert,report_error0);
      return;
     }

   const double point = FTSEntrySymbolPoint(symbol);
   assert.IsTrue("symbol_point_positive",point>0.0,StringFormat("point=%.10f",point));

   //=====================================================================
   // Setup: the engine's own SHIPPED DEFAULT configuration -- retracement
   // entry is not an opt-in special case, it is what production ships with.
   //=====================================================================
   SFTSEntryEngineConfig config;
   config.SetDefaults();

   assert.IsTrue("default_order_style_is_limit",
                 config.order_style==FTS_ENTRY_ORDER_STYLE_LIMIT,
                 "shipped default order_style is not LIMIT -- retracement-entry premise has changed");
   assert.IsTrue("default_price_method_is_order_block_midpoint",
                 config.entry_price_method==FTS_ENTRY_PRICE_ORDER_BLOCK_MIDPOINT,
                 "shipped default entry_price_method is not ORDER_BLOCK_MIDPOINT");
   assert.IsTrue("default_stop_method_is_order_block_invalidation",
                 config.stop_loss_method==FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_INVALIDATION,
                 "shipped default stop_loss_method is not ORDER_BLOCK_INVALIDATION");

   // A zone comfortably below current market price, and comfortably within
   // maximum_entry_distance_points so the price calculator's own distance
   // cap does not itself reject this fixture.
   MqlTick tick;
   ZeroMemory(tick);
   bool tick_ok = SymbolInfoTick(symbol,tick) && tick.bid>0.0;
   assert.IsTrue("live_tick_available",tick_ok,"SymbolInfoTick failed or returned non-positive bid");

   const double market_price = tick_ok ? tick.bid : 1.10000;
   const double zone_offset  = MathMin(
      (double)config.maximum_entry_distance_points*0.5,
      500.0)*point;
   const double zone_high = market_price-zone_offset;
   const double zone_low  = zone_high-50.0*point;
   const double zone_mid  = (zone_low+zone_high)/2.0;

   SFTSConfirmationResult confirmation;
   BuildConfirmationWithZone(symbol,now,zone_low,zone_high,confirmation);

   //=====================================================================
   // Step 1: real CFTSEntryPriceCalculator, default config -- the computed
   // entry price must be the ZONE MIDPOINT, not current market price, and
   // must be flagged pending, not market.
   //=====================================================================
   CFTSEntryPriceCalculator price_calc;
   bool price_init_ok = price_calc.Initialize(symbol,PERIOD_H1,config,err);
   assert.IsTrue("price_calculator_initializes",price_init_ok,err);

   SFTSEntryPriceResult price_result;
   bool price_ok = price_calc.Calculate(confirmation,FTS_ENTRY_BUY,market_price,price_result,err);
   assert.IsTrue("price_calculate_succeeds",price_ok,err);

   assert.AreEqualDouble("entry_price_equals_zone_midpoint",
                         zone_mid,price_result.calculated_price,1e-6);
   assert.IsTrue("entry_price_differs_from_market",
                 MathAbs(price_result.calculated_price-market_price)>zone_offset*0.5,
                 StringFormat("entry=%.6f market=%.6f -- entry price was NOT genuinely distinct "+
                              "from market price as retracement entry requires",
                              price_result.calculated_price,market_price));
   assert.IsTrue("entry_marked_pending_not_market",
                 !price_result.market_entry && price_result.pending_entry,
                 StringFormat("market_entry=%s pending_entry=%s",
                              price_result.market_entry?"true":"false",
                              price_result.pending_entry?"true":"false"));

   //=====================================================================
   // Step 2: real CFTSEntryStopLossCalculator, default config -- stop
   // anchored at the same zone's own invalidation boundary (zone_low for
   // a BUY), structurally anchored (not a fixed-points fallback).
   //=====================================================================
   CFTSEntryStopLossCalculator stop_calc;
   bool stop_init_ok = stop_calc.Initialize(symbol,PERIOD_H1,config,err);
   assert.IsTrue("stop_calculator_initializes",stop_init_ok,err);

   SFTSEntryStopLossResult stop_result;
   bool stop_ok = stop_calc.Calculate(confirmation,FTS_ENTRY_BUY,price_result,stop_result,err);
   assert.IsTrue("stop_calculate_succeeds",stop_ok,err);

   assert.IsTrue("stop_structurally_anchored",stop_result.structurally_anchored,
                 "expected the Order-Block-invalidation stop to be structurally anchored");
   assert.IsTrue("stop_at_or_below_zone_low",
                 stop_result.calculated_price<=zone_low+1e-6,
                 StringFormat("stop=%.6f zone_low=%.6f",stop_result.calculated_price,zone_low));
   assert.IsTrue("stop_below_entry",stop_result.below_entry,
                 "BUY stop must be below the pending entry price");

   //=====================================================================
   // Step 3: hand-build the remaining candidate fields (take-profit/risk/
   // quality math is not specific to the retracement question and is
   // already proven correct elsewhere -- Phase 01's structural read),
   // assemble a full ACTIVE candidate around the REAL price/stop results
   // above, with a manufactured aged creation_time simulating "price
   // never came back."
   //=====================================================================
   SFTSEntryCandidate candidate;
   candidate.Reset();

   const double reward_distance = MathAbs(price_result.calculated_price-stop_result.calculated_price)*2.0;

   candidate.confirmation.Reset();
   candidate.confirmation.confirmation_id                 = 1;
   candidate.confirmation.confirmation_direction          = FTS_CONFIRMATION_BUY;
   candidate.confirmation.confidence                      = FTS_CONFIRMATION_CONFIDENCE_HIGH;
   candidate.confirmation.confirmation_time               = now-500;
   candidate.confirmation.evidence_time                   = now-500;
   candidate.confirmation.confirmation_score              = 80.0;
   candidate.confirmation.confirmation_threshold          = 60.0;
   candidate.confirmation.directional_advantage           = 1.0;
   candidate.confirmation.order_block_id                  = 1;
   candidate.confirmation.order_block_event_id            = 1;
   candidate.confirmation.order_block_analysis_cycle_id   = 1;
   candidate.confirmation.order_block_snapshot_generation = 1;
   candidate.confirmation.order_block_event_fingerprint   = "obfp";
   candidate.confirmation.context_analysis_cycle_id       = 1;
   candidate.confirmation.context_snapshot_generation     = 1;
   candidate.confirmation.context_closed_bar_time         = now-600;
   candidate.confirmation.context_fingerprint             = "ctxfp";
   candidate.confirmation.context_committed               = true;
   candidate.confirmation.context_current                 = true;
   candidate.confirmation.fvg_snapshot_id                 = 1;
   candidate.confirmation.fvg_snapshot_generation         = 1;
   candidate.confirmation.fvg_snapshot_fingerprint        = "fvgfp";
   candidate.confirmation.fvg_generated_time              = now-550;
   candidate.confirmation.fvg_snapshot_committed          = true;
   candidate.confirmation.fvg_snapshot_current            = true;
   candidate.confirmation.fvg_snapshot_valid              = true;
   candidate.confirmation.active_fvg_count                = 0;
   candidate.confirmation.dealing_range_available         = false;
   candidate.confirmation.order_block_committed           = true;
   candidate.confirmation.order_block_terminal            = false;
   candidate.confirmation.order_block_consumed            = false;
   candidate.confirmation.actionable                      = true;
   candidate.confirmation.structural_veto                 = false;
   candidate.confirmation.confirmation_valid              = true;
   candidate.confirmation.summary                         = "test confirmation";
   candidate.confirmation.valid                            = true;

   candidate.entry_price = price_result;
   candidate.stop_loss    = stop_result;

   candidate.take_profit.Reset();
   candidate.take_profit.targets[0].target_index          = 1;
   candidate.take_profit.targets[0].method                = FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;
   candidate.take_profit.targets[0].target_price          = price_result.calculated_price+reward_distance;
   candidate.take_profit.targets[0].reward_distance       = reward_distance;
   candidate.take_profit.targets[0].reward_points         = reward_distance/point;
   candidate.take_profit.targets[0].risk_reward_ratio     = 2.0;
   candidate.take_profit.targets[0].close_percentage      = 100.0;
   candidate.take_profit.targets[0].enabled               = true;
   candidate.take_profit.targets[0].structurally_anchored = false;
   candidate.take_profit.targets[0].normalized            = true;
   candidate.take_profit.targets[0].explanation           = "tp1";
   candidate.take_profit.targets[0].valid                 = true;
   candidate.take_profit.enabled_target_count             = 1;
   candidate.take_profit.valid_target_count               = 1;
   candidate.take_profit.minimum_risk_reward              = 1.0;
   candidate.take_profit.maximum_risk_reward              = 2.0;
   candidate.take_profit.total_close_percentage           = 100.0;
   candidate.take_profit.valid                            = true;

   candidate.risk.Reset();
   candidate.risk.entry_price             = price_result.calculated_price;
   candidate.risk.stop_loss_price         = stop_result.calculated_price;
   candidate.risk.risk_distance           = stop_result.risk_distance;
   candidate.risk.risk_points             = stop_result.risk_points;
   candidate.risk.minimum_reward_distance = reward_distance;
   candidate.risk.maximum_reward_distance = reward_distance;
   candidate.risk.minimum_risk_reward     = 2.0;
   candidate.risk.maximum_risk_reward     = 2.0;
   candidate.risk.risk_positive           = true;
   candidate.risk.minimum_rr_passed       = true;
   candidate.risk.valid                   = true;

   candidate.quality_result.Reset();
   candidate.quality_result.quality               = FTS_ENTRY_QUALITY_HIGH;
   candidate.quality_result.confirmation_component = 20.0;
   candidate.quality_result.location_component     = 20.0;
   candidate.quality_result.stop_component         = 20.0;
   candidate.quality_result.risk_reward_component  = 20.0;
   candidate.quality_result.freshness_component    = 20.0;
   candidate.quality_result.total_penalty          = 0.0;
   candidate.quality_result.raw_score              = 100.0;
   candidate.quality_result.final_score            = 100.0;
   candidate.quality_result.threshold_passed       = true;
   candidate.quality_result.explanation            = "test quality";
   candidate.quality_result.valid                  = true;

   const int      period_seconds  = PeriodSeconds(PERIOD_H1);
   const int      expiration_bars = config.expiration_bars;
   const datetime aged_creation   = now-(datetime)((expiration_bars+50)*period_seconds);

   candidate.candidate_id       = 1;
   candidate.symbol             = symbol;
   candidate.timeframe          = PERIOD_H1;
   candidate.direction          = FTS_ENTRY_BUY;
   candidate.order_style        = config.order_style;
   candidate.state              = FTS_ENTRY_CANDIDATE_ACTIVE;
   candidate.quality            = FTS_ENTRY_QUALITY_HIGH;
   candidate.creation_time      = aged_creation;
   candidate.evidence_time      = aged_creation-500;
   candidate.activation_time    = aged_creation;
   candidate.expiration_bars    = expiration_bars;
   candidate.expiration_time    = FTSResolveEntryExpirationTime(aged_creation,PERIOD_H1,expiration_bars);
   candidate.last_update_time   = aged_creation;
   candidate.creation_bar_shift = 0;
   candidate.age_bars           = 0;
   candidate.rejection_count    = 0;
   candidate.hard_veto_count    = 0;
   candidate.expiration_reason  = FTS_ENTRY_EXPIRATION_NONE;
   candidate.buy_candidate      = true;
   candidate.sell_candidate     = false;
   candidate.active             = true;
   candidate.actionable         = true;
   candidate.duplicate          = false;
   candidate.expired            = false;
   candidate.rejected           = false;
   candidate.risk_engine_approved = false;
   candidate.summary            = "test candidate -- pending retracement entry";
   candidate.valid              = true;

   //=====================================================================
   // Step 4: "price never came back" -- real CFTSEntryCandidateBuilder,
   // real RefreshExpiration() (the same class, method, and AGE_BARS
   // mechanism proven in Phase 02) confirms the still-pending setup
   // correctly expires rather than lingering forever or silently filling.
   //=====================================================================
   CFTSEntryCandidateBuilder builder;
   bool builder_init_ok = builder.Initialize(symbol,PERIOD_H1,config,err);
   assert.IsTrue("builder_initializes",builder_init_ok,err);

   assert.IsTrue("pre_refresh_still_pending_active",
                 candidate.state==FTS_ENTRY_CANDIDATE_ACTIVE && !candidate.expired,
                 "candidate must still be an unfilled, pending ACTIVE setup before the refresh");

   bool refresh_ok = builder.RefreshExpiration(
      candidate,now,candidate.entry_price.calculated_price,
      candidate.confirmation.confirmation_id,true,
      candidate.confirmation.context_fingerprint,err);

   assert.IsTrue("refresh_succeeds",refresh_ok,err);
   assert.IsTrue("setup_expires_never_having_filled",
                 candidate.expired && candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED,
                 StringFormat("expired=%s state=%s -- setup did not correctly expire before retracement",
                              candidate.expired?"true":"false",
                              FTSEntryCandidateStateToString(candidate.state)));
   assert.IsTrue("expiration_reason_is_age_bars",
                 candidate.expiration_reason==FTS_ENTRY_EXPIRATION_AGE_BARS,
                 EnumToString(candidate.expiration_reason));
   assert.IsTrue("expired_candidate_never_became_market_entry",
                 candidate.entry_price.pending_entry && !candidate.entry_price.market_entry,
                 "an expired retracement setup must not have silently become a market entry");

   //=====================================================================
   // Step 5: the misconfiguration guard -- MARKET order style can never be
   // paired with a zone-based (retracement) entry-price method.
   //=====================================================================
   {
      SFTSEntryEngineConfig bad_config;
      bad_config.SetDefaults();
      bad_config.order_style        = FTS_ENTRY_ORDER_STYLE_MARKET;
      bad_config.entry_price_method = FTS_ENTRY_PRICE_ORDER_BLOCK_MIDPOINT;

      string validate_err="";
      bool bad_ok = bad_config.Validate(validate_err);

      assert.IsTrue("market_style_with_zone_price_rejected",!bad_ok,
                    "MARKET order style combined with a zone-based entry-price method was NOT rejected");
      assert.IsTrue("rejection_message_mentions_market_order_style",
                    StringFind(validate_err,"Market order style")>=0,
                    "unexpected error message: "+validate_err);
   }

   //=====================================================================
   // Step 6: regression guard -- MARKET style paired with MARKET pricing
   // (a genuinely valid, non-retracement configuration) remains accepted,
   // confirming the guard is precisely scoped and not overly broad.
   //=====================================================================
   {
      SFTSEntryEngineConfig market_config;
      market_config.SetDefaults();
      market_config.order_style        = FTS_ENTRY_ORDER_STYLE_MARKET;
      market_config.entry_price_method = FTS_ENTRY_PRICE_MARKET;

      string validate_err="";
      bool ok = market_config.Validate(validate_err);

      assert.IsTrue("market_style_with_market_price_accepted",ok,validate_err);
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
