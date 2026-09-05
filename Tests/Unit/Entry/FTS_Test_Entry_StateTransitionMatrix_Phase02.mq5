#property strict
#property script_show_confirm false

// Program 12, Phase 02 -- state-transition matrix audit for CFTSEntryCandidateBuilder.
//
// Acceptance criterion (PGM-12-entry-lifecycle.md, Phase 02): "Verify every documented state
// transition is implemented and no undocumented transition exists." Phase 01 established that the
// roadmap's documented 12-state model does not exist anywhere in Entry/FTS_EntryEngine.mqh or its
// one optional dependency, Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh (both read to 100%
// coverage) -- the actual implemented model is the much simpler ENUM_FTS_ENTRY_CANDIDATE_STATE
// (9 members, only 5 ever reachable: CREATED/ACTIVE/REJECTED/EXPIRED plus the transient
// UNINITIALIZED default). This test exercises the ONE state-mutating method that is fully testable
// in isolation with a hand-built fixture -- CFTSEntryCandidateBuilder::RefreshExpiration(), the sole
// post-creation transition (ACTIVE -> EXPIRED) -- against all 5 real expiration triggers the engine
// implements (AGE_BARS, CONFIRMATION_CHANGED, ORDER_BLOCK_INVALIDATED, CONTEXT_CHANGED,
// PRICE_MOVED_AWAY), proves idempotency (an already-EXPIRED candidate is left untouched), and proves
// a genuine architecture finding: RefreshExpiration() itself has NO internal guard against being
// invoked on an already-REJECTED (but not expired) candidate -- it silently overwrites REJECTED with
// EXPIRED if called that way. The only reason this is unreachable in production is that the
// coordinator's own CFTSEntryEngine::RefreshActiveCandidates() filters out
// rejected/expired/duplicate candidates BEFORE calling RefreshExpiration() (confirmed by direct read,
// Entry/FTS_EntryEngine.mqh lines 10837-10840) -- RefreshExpiration() itself relies entirely on
// caller discipline, not self-defense, for this safety property.
//
// CFTSEntryCandidateBuilder::Build()'s own CREATED -> {ACTIVE, REJECTED, EXPIRED} branching (the
// structural-veto / duplicate / expiration / actionable priority chain) is NOT independently
// exercised here: building a valid SFTSConfirmationResult fixture (7 nested Confirmation-engine
// evidence sub-structs, each with its own Validate() contract) is disproportionate to what a
// single-file, engine-isolated Entry test can responsibly stand up. That branching is instead
// documented as Correct by Static Trace in Phase02-StateTransitionMatrix-Report.md, based on a full,
// direct line-by-line read of Build() this phase (Entry/FTS_EntryEngine.mqh lines 8010-8318) --
// matching this engagement's established practice of accepting precise static trace when full live
// wiring is disproportionate (e.g. Program 13 Phase 05's private-method trace).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid, self-consistent ACTIVE SFTSEntryCandidate.|
//+------------------------------------------------------------------+
void BuildActiveCandidate(
   const string     symbol,
   const datetime   creation_time,
   const double     point,
   const int        expiration_bars,
   SFTSEntryCandidate &candidate)
  {
   candidate.Reset();

   const datetime now           = TimeCurrent();
   const double   entry_price   = 1.10000;
   const double   stop_price    = 1.09500;
   const double   risk_distance = MathAbs(entry_price-stop_price);
   const double   reward_distance = risk_distance*2.0;
   const double   target_price  = entry_price+reward_distance;

   candidate.confirmation.Reset();
   candidate.confirmation.confirmation_id                 = 1;
   candidate.confirmation.confirmation_direction          = FTS_CONFIRMATION_BUY;
   candidate.confirmation.confidence                      = FTS_CONFIRMATION_CONFIDENCE_HIGH;
   candidate.confirmation.confirmation_time               = creation_time-500;
   candidate.confirmation.evidence_time                   = creation_time-500;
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
   candidate.confirmation.context_closed_bar_time         = creation_time-600;
   candidate.confirmation.context_fingerprint             = "ctxfp";
   candidate.confirmation.context_committed               = true;
   candidate.confirmation.context_current                 = true;
   candidate.confirmation.fvg_snapshot_id                 = 1;
   candidate.confirmation.fvg_snapshot_generation         = 1;
   candidate.confirmation.fvg_snapshot_fingerprint        = "fvgfp";
   candidate.confirmation.fvg_generated_time              = creation_time-550;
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
   candidate.confirmation.confirmation_valid               = true;
   candidate.confirmation.summary                          = "test confirmation";
   candidate.confirmation.valid                             = true;

   candidate.entry_price.Reset();
   candidate.entry_price.method                = FTS_ENTRY_PRICE_MARKET;
   candidate.entry_price.requested_price       = entry_price;
   candidate.entry_price.calculated_price      = entry_price;
   candidate.entry_price.current_market_price  = entry_price;
   candidate.entry_price.distance_from_market  = 0.0;
   candidate.entry_price.distance_points       = 0.0;
   candidate.entry_price.offset_points         = 0.0;
   candidate.entry_price.market_entry          = true;
   candidate.entry_price.pending_entry         = false;
   candidate.entry_price.normalized            = true;
   candidate.entry_price.explanation           = "market entry";
   candidate.entry_price.valid                 = true;

   candidate.stop_loss.Reset();
   candidate.stop_loss.method                  = FTS_ENTRY_STOP_LOSS_FIXED_POINTS;
   candidate.stop_loss.structural_level        = stop_price;
   candidate.stop_loss.buffer_price            = 0.0;
   candidate.stop_loss.buffer_points           = 0.0;
   candidate.stop_loss.calculated_price        = stop_price;
   candidate.stop_loss.risk_distance           = risk_distance;
   candidate.stop_loss.risk_points             = risk_distance/point;
   candidate.stop_loss.below_entry             = true;
   candidate.stop_loss.above_entry             = false;
   candidate.stop_loss.structurally_anchored   = true;
   candidate.stop_loss.normalized              = true;
   candidate.stop_loss.explanation             = "fixed stop";
   candidate.stop_loss.valid                   = true;

   candidate.take_profit.Reset();
   candidate.take_profit.targets[0].target_index         = 1;
   candidate.take_profit.targets[0].method               = FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;
   candidate.take_profit.targets[0].target_price         = target_price;
   candidate.take_profit.targets[0].reward_distance      = reward_distance;
   candidate.take_profit.targets[0].reward_points        = reward_distance/point;
   candidate.take_profit.targets[0].risk_reward_ratio    = 2.0;
   candidate.take_profit.targets[0].close_percentage     = 100.0;
   candidate.take_profit.targets[0].enabled              = true;
   candidate.take_profit.targets[0].structurally_anchored = true;
   candidate.take_profit.targets[0].normalized           = true;
   candidate.take_profit.targets[0].explanation          = "tp1";
   candidate.take_profit.targets[0].valid                = true;
   candidate.take_profit.enabled_target_count            = 1;
   candidate.take_profit.valid_target_count              = 1;
   candidate.take_profit.minimum_risk_reward             = 1.0;
   candidate.take_profit.maximum_risk_reward             = 2.0;
   candidate.take_profit.total_close_percentage          = 100.0;
   candidate.take_profit.valid                           = true;

   candidate.risk.Reset();
   candidate.risk.entry_price             = entry_price;
   candidate.risk.stop_loss_price         = stop_price;
   candidate.risk.risk_distance           = risk_distance;
   candidate.risk.risk_points             = risk_distance/point;
   candidate.risk.minimum_reward_distance = risk_distance*1.0;
   candidate.risk.maximum_reward_distance = risk_distance*2.0;
   candidate.risk.minimum_risk_reward     = 1.0;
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

   candidate.candidate_id       = 1;
   candidate.symbol             = symbol;
   candidate.timeframe          = PERIOD_H1;
   candidate.direction          = FTS_ENTRY_BUY;
   candidate.order_style        = FTS_ENTRY_ORDER_STYLE_MARKET;
   candidate.state              = FTS_ENTRY_CANDIDATE_ACTIVE;
   candidate.quality            = FTS_ENTRY_QUALITY_HIGH;
   candidate.creation_time      = creation_time;
   candidate.evidence_time      = creation_time-500;
   candidate.activation_time    = creation_time;
   candidate.expiration_bars    = expiration_bars;
   candidate.expiration_time    = FTSResolveEntryExpirationTime(creation_time,PERIOD_H1,expiration_bars);
   candidate.last_update_time   = creation_time;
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
   candidate.summary            = "test candidate";
   candidate.valid              = true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Entry_StateTransitionMatrix_Phase02");
   string err="";

   const string symbol = "EURUSD";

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

   SFTSEntryEngineConfig config;
   config.SetDefaults();

   CFTSEntryCandidateBuilder builder;
   bool init_ok = builder.Initialize(symbol,PERIOD_H1,config,err);
   assert.IsTrue("builder_initialize_succeeds",init_ok,err);

   const int      period_seconds = PeriodSeconds(PERIOD_H1);
   const datetime now            = TimeCurrent();
   const int      expiration_bars = config.expiration_bars;
   const datetime fresh_creation  = now-(datetime)(2*period_seconds);
   const datetime aged_creation   = now-(datetime)((expiration_bars+50)*period_seconds);

   //=====================================================================
   // Scenario A: ACTIVE, fresh, unchanged inputs -- no transition (baseline).
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,fresh_creation,point,expiration_bars,candidate);

      bool ok = builder.RefreshExpiration(
         candidate,now,candidate.entry_price.calculated_price,
         candidate.confirmation.confirmation_id,true,
         candidate.confirmation.context_fingerprint,err);

      assert.IsTrue("scenario_a_refresh_succeeds",ok,err);
      assert.IsTrue("scenario_a_stays_active",candidate.state==FTS_ENTRY_CANDIDATE_ACTIVE,
                    FTSEntryCandidateStateToString(candidate.state));
      assert.IsTrue("scenario_a_not_expired",!candidate.expired,"expired flag set unexpectedly");
   }

   //=====================================================================
   // Scenario B: ACTIVE -> EXPIRED via AGE_BARS (the real, executed transition).
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,aged_creation,point,expiration_bars,candidate);

      bool ok = builder.RefreshExpiration(
         candidate,now,candidate.entry_price.calculated_price,
         candidate.confirmation.confirmation_id,true,
         candidate.confirmation.context_fingerprint,err);

      assert.IsTrue("scenario_b_refresh_succeeds",ok,err);
      assert.IsTrue("scenario_b_becomes_expired",candidate.expired,"expired flag not set");
      assert.IsTrue("scenario_b_state_is_expired",candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED,
                    FTSEntryCandidateStateToString(candidate.state));
      assert.IsTrue("scenario_b_reason_is_age_bars",
                    candidate.expiration_reason==FTS_ENTRY_EXPIRATION_AGE_BARS,
                    EnumToString(candidate.expiration_reason));
      assert.IsTrue("scenario_b_active_cleared",!candidate.active,"active flag not cleared");
      assert.IsTrue("scenario_b_rejected_stays_false",!candidate.rejected,"rejected flag set unexpectedly");
   }

   //=====================================================================
   // Scenario C: idempotency -- an already-EXPIRED candidate is left untouched
   // even though it still meets an expiration condition.
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,aged_creation,point,expiration_bars,candidate);
      candidate.expired           = true;
      candidate.active            = false;
      candidate.state             = FTS_ENTRY_CANDIDATE_EXPIRED;
      candidate.expiration_reason = FTS_ENTRY_EXPIRATION_PRICE_MOVED_AWAY;

      bool ok = builder.RefreshExpiration(
         candidate,now,candidate.entry_price.calculated_price,
         candidate.confirmation.confirmation_id,true,
         candidate.confirmation.context_fingerprint,err);

      assert.IsTrue("scenario_c_refresh_succeeds",ok,err);
      assert.IsTrue("scenario_c_reason_unchanged",
                    candidate.expiration_reason==FTS_ENTRY_EXPIRATION_PRICE_MOVED_AWAY,
                    "idempotent skip did not preserve original expiration reason -- "+
                    EnumToString(candidate.expiration_reason));
      assert.IsTrue("scenario_c_state_unchanged",candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED,
                    FTSEntryCandidateStateToString(candidate.state));
   }

   //=====================================================================
   // Scenario D (the discovery-item proof): RefreshExpiration() has NO
   // internal guard against being called on an already-REJECTED candidate.
   // A rejected candidate that also independently satisfies AGE_BARS is
   // silently flipped to EXPIRED, with `rejected` forced back to false by
   // ApplyExpiration(). This is unreachable in production ONLY because
   // CFTSEntryEngine::RefreshActiveCandidates() filters out rejected
   // candidates before ever calling this method (Entry/FTS_EntryEngine.mqh
   // lines 10837-10840) -- proven here by calling it directly, bypassing
   // that external filter, exactly as a hypothetical future caller could.
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,aged_creation,point,expiration_bars,candidate);
      candidate.state    = FTS_ENTRY_CANDIDATE_REJECTED;
      candidate.rejected = true;
      candidate.active   = false;

      bool ok = builder.RefreshExpiration(
         candidate,now,candidate.entry_price.calculated_price,
         candidate.confirmation.confirmation_id,true,
         candidate.confirmation.context_fingerprint,err);

      assert.IsTrue("scenario_d_refresh_succeeds",ok,err);
      assert.IsTrue("scenario_d_rejected_overwritten_by_expired",
                    candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED,
                    "expected RefreshExpiration() to lack a rejected-state guard and overwrite "+
                    "REJECTED with EXPIRED, but got "+FTSEntryCandidateStateToString(candidate.state));
      assert.IsTrue("scenario_d_rejected_flag_cleared",!candidate.rejected,
                    "ApplyExpiration() did not force rejected=false as expected");
   }

   //=====================================================================
   // Scenario E: ACTIVE -> EXPIRED via CONFIRMATION_CHANGED.
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,fresh_creation,point,expiration_bars,candidate);

      bool ok = builder.RefreshExpiration(
         candidate,now,candidate.entry_price.calculated_price,
         candidate.confirmation.confirmation_id+1,true,
         candidate.confirmation.context_fingerprint,err);

      assert.IsTrue("scenario_e_refresh_succeeds",ok,err);
      assert.IsTrue("scenario_e_reason_is_confirmation_changed",
                    candidate.expiration_reason==FTS_ENTRY_EXPIRATION_CONFIRMATION_CHANGED,
                    EnumToString(candidate.expiration_reason));
      assert.IsTrue("scenario_e_state_is_expired",candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED,
                    FTSEntryCandidateStateToString(candidate.state));
   }

   //=====================================================================
   // Scenario F: ACTIVE -> EXPIRED via ORDER_BLOCK_INVALIDATED.
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,fresh_creation,point,expiration_bars,candidate);

      bool ok = builder.RefreshExpiration(
         candidate,now,candidate.entry_price.calculated_price,
         candidate.confirmation.confirmation_id,false,
         candidate.confirmation.context_fingerprint,err);

      assert.IsTrue("scenario_f_refresh_succeeds",ok,err);
      assert.IsTrue("scenario_f_reason_is_order_block_invalidated",
                    candidate.expiration_reason==FTS_ENTRY_EXPIRATION_ORDER_BLOCK_INVALIDATED,
                    EnumToString(candidate.expiration_reason));
      assert.IsTrue("scenario_f_state_is_expired",candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED,
                    FTSEntryCandidateStateToString(candidate.state));
   }

   //=====================================================================
   // Scenario G: ACTIVE -> EXPIRED via CONTEXT_CHANGED.
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,fresh_creation,point,expiration_bars,candidate);

      bool ok = builder.RefreshExpiration(
         candidate,now,candidate.entry_price.calculated_price,
         candidate.confirmation.confirmation_id,true,
         "different_ctxfp",err);

      assert.IsTrue("scenario_g_refresh_succeeds",ok,err);
      assert.IsTrue("scenario_g_reason_is_context_changed",
                    candidate.expiration_reason==FTS_ENTRY_EXPIRATION_CONTEXT_CHANGED,
                    EnumToString(candidate.expiration_reason));
      assert.IsTrue("scenario_g_state_is_expired",candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED,
                    FTSEntryCandidateStateToString(candidate.state));
   }

   //=====================================================================
   // Scenario H: ACTIVE -> EXPIRED via PRICE_MOVED_AWAY.
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,fresh_creation,point,expiration_bars,candidate);

      const double far_price =
         candidate.entry_price.calculated_price+
         (double)(config.maximum_entry_distance_points+500)*point;

      bool ok = builder.RefreshExpiration(
         candidate,now,far_price,
         candidate.confirmation.confirmation_id,true,
         candidate.confirmation.context_fingerprint,err);

      assert.IsTrue("scenario_h_refresh_succeeds",ok,err);
      assert.IsTrue("scenario_h_reason_is_price_moved_away",
                    candidate.expiration_reason==FTS_ENTRY_EXPIRATION_PRICE_MOVED_AWAY,
                    EnumToString(candidate.expiration_reason));
      assert.IsTrue("scenario_h_state_is_expired",candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED,
                    FTSEntryCandidateStateToString(candidate.state));
   }

   //=====================================================================
   // Scenario I: MANUAL is never assigned by Evaluate()/RefreshExpiration() --
   // regression guard that no candidate exercised above ever lands on MANUAL,
   // VALIDATED, CANCELLED, or ARCHIVED (the 4 confirmed-unreachable-in-this-
   // file ENUM_FTS_ENTRY_CANDIDATE_STATE/ENUM_FTS_ENTRY_EXPIRATION_REASON
   // members from Phase 01's discovery item #3).
   //=====================================================================
   {
      SFTSEntryCandidate candidate;
      BuildActiveCandidate(symbol,aged_creation,point,expiration_bars,candidate);

      builder.RefreshExpiration(
         candidate,now,candidate.entry_price.calculated_price,
         candidate.confirmation.confirmation_id,true,
         candidate.confirmation.context_fingerprint,err);

      assert.IsTrue("scenario_i_reason_not_manual",
                    candidate.expiration_reason!=FTS_ENTRY_EXPIRATION_MANUAL,
                    "MANUAL unexpectedly assigned by RefreshExpiration()");
      assert.IsTrue("scenario_i_state_not_validated",
                    candidate.state!=FTS_ENTRY_CANDIDATE_VALIDATED,
                    "VALIDATED unexpectedly assigned by RefreshExpiration()");
      assert.IsTrue("scenario_i_state_not_cancelled",
                    candidate.state!=FTS_ENTRY_CANDIDATE_CANCELLED,
                    "CANCELLED unexpectedly assigned by RefreshExpiration()");
      assert.IsTrue("scenario_i_state_not_archived",
                    candidate.state!=FTS_ENTRY_CANDIDATE_ARCHIVED,
                    "ARCHIVED unexpectedly assigned by RefreshExpiration()");
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
