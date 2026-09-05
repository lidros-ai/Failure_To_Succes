#property strict
#property script_show_confirm false

// Program 15, Phase 02 — break-even trigger audit for CFTSBreakEvenEngine.
// Acceptance criterion (PGM-15-position-management.md): "A constructed 'moved N points but no other
// condition met' scenario does not trigger break-even." CFTSBreakEvenEngine::Evaluate() is pure and
// side-effect-free (SFTSManagedPosition in, SFTSPositionActionIntent/SFTSPositionActionRejection out,
// no broker calls) so this test constructs managed positions entirely by hand -- no real symbol, no
// real broker position, no live tick required. Also gathers concrete evidence for Phase 01's Discovery
// Item 1 (does a single RR-threshold trigger satisfy the "more than moved N points" requirement) by
// programmatically confirming: (a) raw points moved alone never triggers break-even, only the RR ratio
// does; (b) the default break_even_offset_points=0 configuration produces a break-even stop exactly at
// entry price, providing zero price-based cushion beyond the RR gate itself.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>

#define TEST_POINT 0.00001

//+------------------------------------------------------------------+
//| Build a minimally-valid, self-consistent SFTSManagedPosition.    |
//+------------------------------------------------------------------+
void BuildPosition(
   const ENUM_FTS_POSITION_DIRECTION direction,
   const double                      entry_price,
   const double                      stop_loss,
   const double                      current_price,
   const double                      current_stop_loss,
   SFTSManagedPosition               &position)
  {
   position.Reset();

   const datetime now = TimeCurrent();
   const double   risk_distance = MathAbs(entry_price-stop_loss);

   position.managed_position_id = 1;
   position.execution_record_id = 1;
   position.execution_id        = 1;
   position.candidate_id        = 1;
   position.risk_decision_id    = 1;

   position.position_ticket        = 999999999;
   position.opening_order_ticket   = 0;
   position.opening_deal_ticket    = 0;

   position.symbol    = "TESTSYM";
   position.timeframe = PERIOD_H1;
   position.direction = direction;
   position.state      = FTS_MANAGED_POSITION_ACTIVE;

   position.initial_volume          = 1.0;
   position.current_volume          = 1.0;
   position.realized_closed_volume  = 0.0;

   position.initial_entry_price          = entry_price;
   position.current_price                = current_price;
   position.initial_stop_loss            = stop_loss;
   position.current_stop_loss            = current_stop_loss;
   position.current_take_profit          = 0.0;
   position.initial_risk_distance_price  = risk_distance;

   const double favorable_move = (direction==FTS_POSITION_DIRECTION_BUY) ?
                                  (current_price-entry_price) : (entry_price-current_price);
   position.current_profit_price = favorable_move;
   position.current_risk_reward  = (risk_distance>0.0) ? favorable_move/risk_distance : 0.0;

   position.break_even_state = FTS_BREAK_EVEN_WAITING;
   position.trailing_state   = FTS_TRAILING_WAITING;

   position.registration_time     = now-1000;
   position.broker_open_time      = now-1000;
   position.last_refresh_time     = now-10;
   position.last_action_time      = 0;
   position.close_time            = 0;

   position.execution_provenance_valid = true;
   position.broker_position_present    = true;
   position.recovered                  = false;
   position.reconciliation_required    = false;
   position.active                     = true;
   position.closed                     = false;

   position.comment = "";
   position.summary = "test position";
   position.valid   = true;
  }

//+------------------------------------------------------------------+
//| Build a valid config with a chosen trigger RR and offset points. |
//+------------------------------------------------------------------+
void BuildConfig(
   const double                trigger_risk_reward,
   const int                   offset_points,
   SFTSPositionManagementConfig &config)
  {
   config.SetDefaults();
   config.break_even_trigger_risk_reward = trigger_risk_reward;
   config.break_even_offset_points       = offset_points;
   // Keep trailing activation from clashing with the validator's own ordering rule.
   config.trailing_activation_risk_reward = MathMax(config.trailing_activation_risk_reward,trigger_risk_reward);
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Position_BreakEvenTrigger_Phase02");

   const double entry_buy  = 1.10000;
   const double stop_buy   = 1.09000; // risk distance = 1000 * TEST_POINT = 1.0R basis
   const double entry_sell = 1.10000;
   const double stop_sell  = 1.11000;

   string err="";
   SFTSPositionManagementConfig config;
   BuildConfig(1.0,0,config);

   CFTSBreakEvenEngine engine;
   if(!engine.Initialize("TESTSYM",config,err))
     {
      assert.Fail("engine_initializes",err);
      CFTSTestResultReporter reporter0;
      string rep_err0="";
      reporter0.Report(assert,rep_err0);
      return;
     }

   assert.IsTrue("engine_initializes",true);

   // --- 1. Disabled engine rejects regardless of movement. ---
   {
      SFTSPositionManagementConfig disabled_config;
      BuildConfig(1.0,0,disabled_config);
      disabled_config.enable_break_even = false;

      CFTSBreakEvenEngine disabled_engine;
      string dis_err="";
      disabled_engine.Initialize("TESTSYM",disabled_config,dis_err);

      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.12000,0.0,position); // 2.0R move

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = disabled_engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("disabled_engine_rejects_despite_2R_move",triggered);
      assert.AreEqualInt("disabled_engine_reason",
                          (long)FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED,(long)rejection.reason);
      assert.IsFalse("disabled_engine_not_hard_veto",rejection.hard_veto);
   }

   // --- 2. Core acceptance criterion: moved many points, RR below threshold -> no trigger. BUY. ---
   {
      SFTSManagedPosition position;
      // Favorable move = 0.00500 (500 points) but risk distance = 0.01000 (1000 points) => RR=0.5 < 1.0.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.10500,0.0,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("buy_moved_500points_rr_0_5_below_threshold_does_not_trigger",triggered);
      assert.AreEqualInt("buy_below_threshold_reason",
                          (long)FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED,(long)rejection.reason);
      assert.AreEqualDouble("buy_below_threshold_observed_rr",0.5,rejection.observed_value,1e-6);
   }

   // --- 3. Same acceptance criterion, SELL direction. ---
   {
      SFTSManagedPosition position;
      // Favorable move = 0.00500 (price fell from 1.10000 to 1.09500), risk distance 0.01000 => RR=0.5.
      BuildPosition(FTS_POSITION_DIRECTION_SELL,entry_sell,stop_sell,1.09500,0.0,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("sell_moved_500points_rr_0_5_below_threshold_does_not_trigger",triggered);
      assert.AreEqualInt("sell_below_threshold_reason",
                          (long)FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED,(long)rejection.reason);
   }

   // --- 4. Zero movement at all -> no trigger (baseline sanity). ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,entry_buy,0.0,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("buy_zero_movement_does_not_trigger",triggered);
      assert.AreEqualDouble("buy_zero_movement_observed_rr",0.0,rejection.observed_value,1e-6);
   }

   // --- 5. Exactly at threshold (RR=1.0) -> triggers, BUY. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11000,0.0,position); // RR=1.0 exactly

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsTrue("buy_at_threshold_rr_1_0_triggers",triggered,eval_err);
      if(triggered)
        {
         assert.AreEqualInt("buy_at_threshold_action_type",
                             (long)FTS_POSITION_ACTION_MOVE_BREAK_EVEN,(long)intent.action_type);
         assert.IsFalse("buy_at_threshold_reduces_exposure",intent.reduces_exposure);
         assert.IsTrue("buy_at_threshold_improves_protection",intent.improves_protection);
         assert.IsTrue("buy_at_threshold_duplicate_checked",intent.duplicate_checked);
         assert.IsTrue("buy_at_threshold_executable",intent.executable);
         assert.IsTrue("buy_at_threshold_valid",intent.valid);
         // Discovery Item 1 evidence: default offset=0 means the proposed stop equals raw entry price.
         assert.AreEqualDouble("buy_at_threshold_default_offset_zero_stop_equals_entry",
                                entry_buy,intent.requested_stop_loss,1e-9,
                                "break_even_offset_points=0 (project default) yields zero price cushion beyond the RR gate");
        }
   }

   // --- 6. Well above threshold (RR=2.0) -> triggers, SELL. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_SELL,entry_sell,stop_sell,1.08000,0.0,position); // RR=2.0

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsTrue("sell_above_threshold_rr_2_0_triggers",triggered,eval_err);
      if(triggered)
        {
         assert.AreEqualDouble("sell_above_threshold_default_offset_zero_stop_equals_entry",
                                entry_sell,intent.requested_stop_loss,1e-9,
                                "break_even_offset_points=0 (project default) yields zero price cushion beyond the RR gate");
        }
   }

   // --- 7. Nonzero offset moves the stop correctly beyond raw entry (BUY: added; SELL: subtracted). ---
   {
      SFTSPositionManagementConfig offset_config;
      BuildConfig(1.0,20,offset_config); // 20-point cushion

      CFTSBreakEvenEngine offset_engine;
      string off_err="";
      offset_engine.Initialize("TESTSYM",offset_config,off_err);

      SFTSManagedPosition buy_position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11000,0.0,buy_position);

      SFTSPositionActionIntent buy_intent;
      SFTSPositionActionRejection buy_rejection;
      string buy_err="";
      const bool buy_triggered = offset_engine.Evaluate(buy_position,TEST_POINT,buy_intent,buy_rejection,buy_err);

      assert.IsTrue("buy_nonzero_offset_triggers",buy_triggered,buy_err);
      if(buy_triggered)
         assert.AreEqualDouble("buy_nonzero_offset_stop_is_entry_plus_offset",
                                entry_buy+20.0*TEST_POINT,buy_intent.requested_stop_loss,1e-9);

      SFTSManagedPosition sell_position;
      BuildPosition(FTS_POSITION_DIRECTION_SELL,entry_sell,stop_sell,1.09000,0.0,sell_position);

      SFTSPositionActionIntent sell_intent;
      SFTSPositionActionRejection sell_rejection;
      string sell_err="";
      const bool sell_triggered = offset_engine.Evaluate(sell_position,TEST_POINT,sell_intent,sell_rejection,sell_err);

      assert.IsTrue("sell_nonzero_offset_triggers",sell_triggered,sell_err);
      if(sell_triggered)
         assert.AreEqualDouble("sell_nonzero_offset_stop_is_entry_minus_offset",
                                entry_sell-20.0*TEST_POINT,sell_intent.requested_stop_loss,1e-9);
   }

   // --- 8. Already-applied blocks retrigger even when RR still qualifies. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.12000,entry_buy,position); // RR=2.0
      position.break_even_state = FTS_BREAK_EVEN_APPLIED;

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("already_applied_blocks_retrigger_despite_2R",triggered);
      assert.AreEqualInt("already_applied_reason",
                          (long)FTS_POSITION_REJECTION_BREAK_EVEN_ALREADY_APPLIED,(long)rejection.reason);
   }

   // --- 9. Reconciliation-required hard-vetoes regardless of RR. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.12000,0.0,position);
      position.reconciliation_required = true;

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("reconciliation_required_hard_vetoes",triggered);
      assert.AreEqualInt("reconciliation_required_reason",
                          (long)FTS_POSITION_REJECTION_RECOVERY_REQUIRED,(long)rejection.reason);
      assert.IsTrue("reconciliation_required_hard_veto_flag",rejection.hard_veto);
   }

   // --- 10. Inactive position hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.12000,0.0,position);
      position.active = false;
      position.closed  = true;
      position.current_volume = 0.0;

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("inactive_position_hard_vetoes",triggered);
      assert.AreEqualInt("inactive_position_reason",
                          (long)FTS_POSITION_REJECTION_POSITION_NOT_FOUND,(long)rejection.reason);
      assert.IsTrue("inactive_position_hard_veto_flag",rejection.hard_veto);
   }

   // --- 11. Symbol mismatch hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.12000,0.0,position);
      position.symbol = "OTHERSYM";

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("symbol_mismatch_hard_vetoes",triggered);
      assert.AreEqualInt("symbol_mismatch_reason",
                          (long)FTS_POSITION_REJECTION_SYMBOL_MISMATCH,(long)rejection.reason);
      assert.IsTrue("symbol_mismatch_hard_veto_flag",rejection.hard_veto);
   }

   // --- 12. Stop-worsens-protection blocks when trailing already moved the stop further, BUY. ---
   {
      SFTSManagedPosition position;
      // current_stop_loss already at 1.10800, above where break-even (offset=0) would land (1.10000).
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.12000,1.10800,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("buy_stop_worsens_protection_blocks",triggered);
      assert.AreEqualInt("buy_stop_worsens_protection_reason",
                          (long)FTS_POSITION_REJECTION_STOP_WORSENS_PROTECTION,(long)rejection.reason);
      assert.IsFalse("buy_stop_worsens_protection_not_hard_veto",rejection.hard_veto);
   }

   // --- 13. Stop-worsens-protection blocks, SELL. ---
   {
      SFTSManagedPosition position;
      // current_stop_loss already at 1.09200, below where break-even (offset=0) would land (1.10000).
      BuildPosition(FTS_POSITION_DIRECTION_SELL,entry_sell,stop_sell,1.08000,1.09200,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("sell_stop_worsens_protection_blocks",triggered);
      assert.AreEqualInt("sell_stop_worsens_protection_reason",
                          (long)FTS_POSITION_REJECTION_STOP_WORSENS_PROTECTION,(long)rejection.reason);
   }

   // --- 14. Invalid (non-positive) point hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.12000,0.0,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,0.0,intent,rejection,eval_err);

      assert.IsFalse("invalid_point_hard_vetoes",triggered);
      assert.AreEqualInt("invalid_point_reason",
                          (long)FTS_POSITION_REJECTION_INVALID_PRICE,(long)rejection.reason);
      assert.IsTrue("invalid_point_hard_veto_flag",rejection.hard_veto);
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
