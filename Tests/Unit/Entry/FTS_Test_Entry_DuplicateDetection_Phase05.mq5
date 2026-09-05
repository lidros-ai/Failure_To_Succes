#property strict
#property script_show_confirm false

// Program 12, Phase 05 -- duplicate-entry prevention audit for CFTSEntryDuplicateDetector.
//
// CFTSEntryDuplicateDetector::IsDuplicate() (Entry/FTS_EntryEngine.mqh 6967-7075) scans persisted
// candidate history newest-first and flags a duplicate via any ONE of four independent criteria,
// after first requiring the stored candidate be "comparable" (IsComparable(): valid, same
// symbol/timeframe, not CANCELLED/ARCHIVED state, and within duplicate_lookback_bars age of the
// reference time) and same direction as the new candidate:
//   1. matching context_fingerprint (non-empty) + same direction
//   2. matching confirmation_id (non-zero)
//   3. matching order_block_id (non-zero) + materially equal entry price (within half a point)
//   4. matching evidence_time + materially equal entry price
//
// REM-P12-001, DISCOVERED AND FIXED THIS PHASE (see Phase05-DuplicateEntryPreventionAudit-Report.md
// and docs/entry-lifecycle-certification/remediation-register.md for full detail):
// SFTSEntryEngineConfig::Validate() originally enforced duplicate_lookback_bars>=1 and
// expiration_bars>=1 independently, but never cross-validated duplicate_lookback_bars against
// expiration_bars. The shipped default (lookback=20, expiration=5, Entry/FTS_EntryEngine.mqh lines
// 43-44) was safe -- lookback comfortably exceeds expiration, so a candidate could never still be
// ACTIVE once it fell outside the lookback window (it would have already expired first). But nothing
// in the code enforced lookback>=expiration; a misconfiguration (e.g. lookback=3 with expiration=10)
// let a still-ACTIVE, never-expired candidate age past the lookback window while remaining live, at
// which point IsComparable() silently excluded it from duplicate comparison -- an exact duplicate of
// a genuinely still-open setup would then pass through undetected. This was confirmed real and
// reachable by direct construction, then fixed by adding a cross-field check to Validate():
// duplicate_lookback_bars must be >= expiration_bars, or the configuration is now rejected outright.
// Scenario G below now asserts the FIXED behavior (misconfiguration rejected at the Validate() gate,
// which every component calls during its own Initialize()) rather than the pre-fix defect.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSEntryCandidate with the specific     |
//| identity fields IsDuplicate()'s four criteria read.               |
//+------------------------------------------------------------------+
void BuildCandidate(
   const string                    symbol,
   const ENUM_FTS_ENTRY_DIRECTION  direction,
   const datetime                  creation_time,
   const ulong                     confirmation_id,
   const string                    context_fingerprint,
   const ulong                     order_block_id,
   const datetime                  evidence_time,
   const double                    entry_price,
   const double                    point,
   const int                       expiration_bars,
   SFTSEntryCandidate              &candidate)
  {
   candidate.Reset();

   const double stop_price      = direction==FTS_ENTRY_BUY ? entry_price-500.0*point : entry_price+500.0*point;
   const double risk_distance   = MathAbs(entry_price-stop_price);
   const double reward_distance = risk_distance*2.0;
   const double target_price    = direction==FTS_ENTRY_BUY ? entry_price+reward_distance : entry_price-reward_distance;

   candidate.confirmation.Reset();
   candidate.confirmation.confirmation_id                 = confirmation_id;
   candidate.confirmation.confirmation_direction          = direction==FTS_ENTRY_BUY ? FTS_CONFIRMATION_BUY : FTS_CONFIRMATION_SELL;
   candidate.confirmation.confidence                      = FTS_CONFIRMATION_CONFIDENCE_HIGH;
   candidate.confirmation.confirmation_time               = creation_time-500;
   candidate.confirmation.evidence_time                   = evidence_time;
   candidate.confirmation.confirmation_score              = 80.0;
   candidate.confirmation.confirmation_threshold          = 60.0;
   candidate.confirmation.directional_advantage           = 1.0;
   candidate.confirmation.order_block_id                  = order_block_id;
   candidate.confirmation.order_block_event_id            = 1;
   candidate.confirmation.order_block_analysis_cycle_id   = 1;
   candidate.confirmation.order_block_snapshot_generation = 1;
   candidate.confirmation.order_block_event_fingerprint   = "obfp";
   candidate.confirmation.context_analysis_cycle_id       = 1;
   candidate.confirmation.context_snapshot_generation     = 1;
   candidate.confirmation.context_closed_bar_time         = creation_time-600;
   candidate.confirmation.context_fingerprint             = context_fingerprint;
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
   candidate.confirmation.confirmation_valid              = true;
   candidate.confirmation.summary                         = "test confirmation";
   candidate.confirmation.valid                            = true;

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
   candidate.stop_loss.below_entry             = direction==FTS_ENTRY_BUY;
   candidate.stop_loss.above_entry             = direction==FTS_ENTRY_SELL;
   candidate.stop_loss.structurally_anchored   = true;
   candidate.stop_loss.normalized              = true;
   candidate.stop_loss.explanation             = "fixed stop";
   candidate.stop_loss.valid                   = true;

   candidate.take_profit.Reset();
   candidate.take_profit.targets[0].target_index          = 1;
   candidate.take_profit.targets[0].method                = FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;
   candidate.take_profit.targets[0].target_price          = target_price;
   candidate.take_profit.targets[0].reward_distance       = reward_distance;
   candidate.take_profit.targets[0].reward_points         = reward_distance/point;
   candidate.take_profit.targets[0].risk_reward_ratio     = 2.0;
   candidate.take_profit.targets[0].close_percentage      = 100.0;
   candidate.take_profit.targets[0].enabled               = true;
   candidate.take_profit.targets[0].structurally_anchored = true;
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
   candidate.risk.entry_price             = entry_price;
   candidate.risk.stop_loss_price         = stop_price;
   candidate.risk.risk_distance           = risk_distance;
   candidate.risk.risk_points             = risk_distance/point;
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

   candidate.candidate_id       = 1;
   candidate.symbol             = symbol;
   candidate.timeframe          = PERIOD_H1;
   candidate.direction          = direction;
   candidate.order_style        = FTS_ENTRY_ORDER_STYLE_MARKET;
   candidate.state              = FTS_ENTRY_CANDIDATE_ACTIVE;
   candidate.quality            = FTS_ENTRY_QUALITY_HIGH;
   candidate.creation_time      = creation_time;
   candidate.evidence_time      = evidence_time;
   candidate.activation_time    = creation_time;
   candidate.expiration_bars    = expiration_bars;
   candidate.expiration_time    = FTSResolveEntryExpirationTime(creation_time,PERIOD_H1,expiration_bars);
   candidate.last_update_time   = creation_time;
   candidate.creation_bar_shift = 0;
   candidate.age_bars           = 0;
   candidate.rejection_count    = 0;
   candidate.hard_veto_count    = 0;
   candidate.expiration_reason  = FTS_ENTRY_EXPIRATION_NONE;
   candidate.buy_candidate      = direction==FTS_ENTRY_BUY;
   candidate.sell_candidate     = direction==FTS_ENTRY_SELL;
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

   CFTSTestAssert assert("FTS_Test_Entry_DuplicateDetection_Phase05");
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

   const int      period_seconds  = PeriodSeconds(PERIOD_H1);
   const datetime now             = TimeCurrent();
   const datetime fresh_time      = now-(datetime)(2*period_seconds);

   //=====================================================================
   // Default config (F-048 repaired: the authored 20/5 comment and strict
   // '>' expectation predate REM-P12-001, which changed the invariant to
   // lookback >= expiration and raised both defaults in lockstep to 96/96;
   // SFTSEntryEngineConfig::Validate rejects lookback < expiration).
   //=====================================================================
   SFTSEntryEngineConfig default_config;
   default_config.SetDefaults();

   assert.IsTrue("default_lookback_at_least_expiration",
                 default_config.duplicate_lookback_bars>=default_config.expiration_bars,
                 StringFormat("lookback=%d expiration=%d (REM-P12-001 lockstep)",
                              default_config.duplicate_lookback_bars,default_config.expiration_bars));

   string default_config_error="";
   assert.IsTrue("default_config_validates",
                 default_config.Validate(default_config_error),default_config_error);

   CFTSEntryDuplicateDetector detector;
   bool detector_init_ok = detector.Initialize(symbol,PERIOD_H1,default_config,err);
   assert.IsTrue("detector_initializes",detector_init_ok,err);

   //=====================================================================
   // Scenario A: matching confirmation_id -> duplicate (criterion 2).
   //=====================================================================
   {
      SFTSEntryCandidate history[1];
      BuildCandidate(symbol,FTS_ENTRY_BUY,fresh_time,100,"ctxA",1,fresh_time-500,1.10000,point,5,history[0]);

      SFTSEntryCandidate incoming;
      BuildCandidate(symbol,FTS_ENTRY_BUY,now,100,"ctxB",2,now-500,1.20000,point,5,incoming);

      int dup_index=-1;
      bool is_dup = detector.IsDuplicate(incoming,history,1,now,dup_index,err);

      assert.IsTrue("scenario_a_call_succeeds",is_dup || StringLen(err)==0,err);
      assert.IsTrue("scenario_a_confirmation_id_match_is_duplicate",is_dup,"matching confirmation_id not detected");
      assert.IsTrue("scenario_a_duplicate_index_correct",dup_index==0,IntegerToString(dup_index));
   }

   //=====================================================================
   // Scenario B: matching context_fingerprint + same direction -> duplicate
   // (criterion 1), even with different confirmation_id/order_block_id.
   //=====================================================================
   {
      SFTSEntryCandidate history[1];
      BuildCandidate(symbol,FTS_ENTRY_SELL,fresh_time,200,"sharedctx",5,fresh_time-500,1.10000,point,5,history[0]);

      SFTSEntryCandidate incoming;
      BuildCandidate(symbol,FTS_ENTRY_SELL,now,201,"sharedctx",6,now-500,1.20000,point,5,incoming);

      int dup_index=-1;
      bool is_dup = detector.IsDuplicate(incoming,history,1,now,dup_index,err);

      assert.IsTrue("scenario_b_context_fingerprint_match_is_duplicate",is_dup,
                    "matching context_fingerprint (same direction) not detected");
   }

   //=====================================================================
   // Scenario C: matching order_block_id + materially equal price ->
   // duplicate (criterion 3), even with different confirmation_id/context.
   //=====================================================================
   {
      SFTSEntryCandidate history[1];
      BuildCandidate(symbol,FTS_ENTRY_BUY,fresh_time,300,"ctxC1",7,fresh_time-500,1.15000,point,5,history[0]);

      SFTSEntryCandidate incoming;
      BuildCandidate(symbol,FTS_ENTRY_BUY,now,301,"ctxC2",7,now-500,1.15000,point,5,incoming);

      int dup_index=-1;
      bool is_dup = detector.IsDuplicate(incoming,history,1,now,dup_index,err);

      assert.IsTrue("scenario_c_order_block_and_price_match_is_duplicate",is_dup,
                    "matching order_block_id + equal price not detected");
   }

   //=====================================================================
   // Scenario D: matching evidence_time + materially equal price ->
   // duplicate (criterion 4), even with different confirmation_id/context/
   // order_block_id.
   //=====================================================================
   {
      const datetime shared_evidence_time = fresh_time-500;

      SFTSEntryCandidate history[1];
      BuildCandidate(symbol,FTS_ENTRY_BUY,fresh_time,400,"ctxD1",8,shared_evidence_time,1.16000,point,5,history[0]);

      SFTSEntryCandidate incoming;
      BuildCandidate(symbol,FTS_ENTRY_BUY,now,401,"ctxD2",9,shared_evidence_time,1.16000,point,5,incoming);

      int dup_index=-1;
      bool is_dup = detector.IsDuplicate(incoming,history,1,now,dup_index,err);

      assert.IsTrue("scenario_d_evidence_time_and_price_match_is_duplicate",is_dup,
                    "matching evidence_time + equal price not detected");
   }

   //=====================================================================
   // Scenario E: opposite direction, otherwise identical -> NOT a duplicate.
   //=====================================================================
   {
      SFTSEntryCandidate history[1];
      BuildCandidate(symbol,FTS_ENTRY_BUY,fresh_time,500,"ctxE",10,fresh_time-500,1.10000,point,5,history[0]);

      SFTSEntryCandidate incoming;
      BuildCandidate(symbol,FTS_ENTRY_SELL,now,500,"ctxE",10,fresh_time-500,1.10000,point,5,incoming);

      int dup_index=-1;
      bool is_dup = detector.IsDuplicate(incoming,history,1,now,dup_index,err);

      assert.IsTrue("scenario_e_opposite_direction_not_duplicate",!is_dup,
                    "opposite-direction candidate was incorrectly flagged as a duplicate");
   }

   //=====================================================================
   // Scenario F: a candidate near its expiration boundary (age_bars just
   // under expiration_bars=5) remains inside the default 20-bar lookback
   // window -- confirms the shipped default's safety margin concretely,
   // not just by comparing the two constants.
   //=====================================================================
   {
      const datetime near_expiry_time = now-(datetime)(4*period_seconds);

      SFTSEntryCandidate history[1];
      BuildCandidate(symbol,FTS_ENTRY_BUY,near_expiry_time,600,"ctxF1",11,near_expiry_time-500,1.10000,point,5,history[0]);

      SFTSEntryCandidate incoming;
      BuildCandidate(symbol,FTS_ENTRY_BUY,now,600,"ctxF2",12,now-500,1.20000,point,5,incoming);

      int dup_index=-1;
      bool is_dup = detector.IsDuplicate(incoming,history,1,now,dup_index,err);

      assert.IsTrue("scenario_f_near_expiry_still_caught_under_default",is_dup,
                    "a still-live (near-expiry but not yet expired) duplicate was missed under the "+
                    "shipped default configuration -- the lookback safety margin has broken");
   }

   //=====================================================================
   // Scenario G (REM-P12-001, post-fix): a config with duplicate_lookback_bars
   // (3) shorter than expiration_bars (10) -- the exact misconfiguration that
   // previously let a still-ACTIVE duplicate go undetected -- is now REJECTED
   // by Validate() outright, closing the gap at its source. Since every
   // component (including CFTSEntryDuplicateDetector::Initialize() itself)
   // calls configuration.Validate() before accepting a config, this single
   // gate closes the defect everywhere at once.
   //=====================================================================
   {
      SFTSEntryEngineConfig misconfigured;
      misconfigured.SetDefaults();
      misconfigured.duplicate_lookback_bars = 3;
      misconfigured.expiration_bars         = 10;

      string validate_err="";
      bool config_accepted = misconfigured.Validate(validate_err);
      assert.IsTrue("scenario_g_misconfiguration_now_rejected_by_validate",!config_accepted,
                    "expected Validate() to reject duplicate_lookback_bars<expiration_bars after the "+
                    "REM-P12-001 fix, but it was accepted");
      assert.IsTrue("scenario_g_rejection_message_mentions_lookback",
                    StringFind(validate_err,"lookback")>=0,
                    "unexpected error message: "+validate_err);

      CFTSEntryDuplicateDetector bad_detector;
      bool bad_init_ok = bad_detector.Initialize(symbol,PERIOD_H1,misconfigured,err);
      assert.IsTrue("scenario_g_detector_initialize_also_rejects_misconfiguration",!bad_init_ok,
                    "CFTSEntryDuplicateDetector::Initialize() unexpectedly accepted a config that "+
                    "Validate() itself rejects");
   }

   //=====================================================================
   // Scenario G2: boundary case -- lookback exactly equal to expiration
   // (the tightest legal configuration) is correctly ACCEPTED, confirming
   // the fix's ">=" comparison is not overly strict.
   //=====================================================================
   {
      SFTSEntryEngineConfig boundary_config;
      boundary_config.SetDefaults();
      boundary_config.duplicate_lookback_bars = 7;
      boundary_config.expiration_bars         = 7;

      string validate_err="";
      bool ok = boundary_config.Validate(validate_err);
      assert.IsTrue("scenario_g2_equal_lookback_and_expiration_accepted",ok,validate_err);
   }

   //=====================================================================
   // Scenario H: candidate older than the (correctly-configured) lookback
   // window is NOT flagged -- confirms the boundary itself behaves as
   // designed, independent of the misconfiguration question above.
   //=====================================================================
   {
      const datetime too_old_time = now-(datetime)((default_config.duplicate_lookback_bars+5)*period_seconds);

      SFTSEntryCandidate history[1];
      BuildCandidate(symbol,FTS_ENTRY_BUY,too_old_time,800,"ctxH1",15,too_old_time-500,1.10000,point,5,history[0]);
      history[0].expired = true;
      history[0].active  = false;
      history[0].state   = FTS_ENTRY_CANDIDATE_EXPIRED;

      SFTSEntryCandidate incoming;
      BuildCandidate(symbol,FTS_ENTRY_BUY,now,800,"ctxH2",16,now-500,1.20000,point,5,incoming);

      int dup_index=-1;
      bool is_dup = detector.IsDuplicate(incoming,history,1,now,dup_index,err);

      assert.IsTrue("scenario_h_beyond_lookback_not_duplicate",!is_dup,
                    "a candidate correctly outside the lookback window was still flagged as a duplicate");
   }

   //=====================================================================
   // Scenario I: CANCELLED/ARCHIVED-state stored candidates are excluded
   // from comparison by IsComparable() -- defensively coded even though
   // Phase 02 confirmed nothing in this file ever produces those states.
   //=====================================================================
   {
      SFTSEntryCandidate history[1];
      BuildCandidate(symbol,FTS_ENTRY_BUY,fresh_time,900,"ctxI",17,fresh_time-500,1.10000,point,5,history[0]);
      history[0].state = FTS_ENTRY_CANDIDATE_ARCHIVED;

      SFTSEntryCandidate incoming;
      BuildCandidate(symbol,FTS_ENTRY_BUY,now,900,"ctxI",17,fresh_time-500,1.10000,point,5,incoming);

      int dup_index=-1;
      bool is_dup = detector.IsDuplicate(incoming,history,1,now,dup_index,err);

      assert.IsTrue("scenario_i_archived_state_excluded",!is_dup,
                    "an ARCHIVED-state stored candidate was still compared against, contradicting "+
                    "IsComparable()'s own exclusion");
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
