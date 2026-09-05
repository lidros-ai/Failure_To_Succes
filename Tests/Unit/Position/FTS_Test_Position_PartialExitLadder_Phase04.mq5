#property strict
#property script_show_confirm false

// Program 15, Phase 04 — partial-close/TP-ladder audit for CFTSPartialExitEngine.
// Acceptance criterion (PGM-15-position-management.md): "Partial-close volumes match hand-calculated
// values." CFTSPartialExitEngine::Evaluate() is pure and side-effect-free (same shape as the break-even
// and trailing engines), so this test constructs managed positions entirely by hand -- no real symbol,
// broker position, or live tick required, no real-transaction risk.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>

#define TEST_POINT 0.00001

//+------------------------------------------------------------------+
//| Build a minimally-valid SFTSManagedPosition with a chosen        |
//| per-level applied/state pattern.                                 |
//+------------------------------------------------------------------+
void BuildPosition(
   const ENUM_FTS_POSITION_DIRECTION direction,
   const double                      entry_price,
   const double                      stop_loss,
   const double                      current_price,
   const double                      initial_volume,
   const double                      current_volume,
   const bool                        level0_applied,
   const bool                        level1_applied,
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

   position.position_ticket = 999999999;

   position.symbol    = "TESTSYM";
   position.timeframe = PERIOD_H1;
   position.direction = direction;
   position.state      = FTS_MANAGED_POSITION_ACTIVE;

   position.initial_volume          = initial_volume;
   position.current_volume          = current_volume;
   position.realized_closed_volume  = MathMax(0.0,initial_volume-current_volume);

   position.initial_entry_price          = entry_price;
   position.current_price                = current_price;
   position.initial_stop_loss            = stop_loss;
   position.current_stop_loss            = 0.0;
   position.current_take_profit          = 0.0;
   position.initial_risk_distance_price  = risk_distance;

   const double favorable_move = (direction==FTS_POSITION_DIRECTION_BUY) ?
                                  (current_price-entry_price) : (entry_price-current_price);
   position.current_profit_price = favorable_move;
   position.current_risk_reward  = (risk_distance>0.0) ? favorable_move/risk_distance : 0.0;

   position.break_even_state = FTS_BREAK_EVEN_WAITING;
   position.trailing_state   = FTS_TRAILING_WAITING;

   for(int i=0;i<FTS_MAX_POSITION_PARTIAL_EXITS;i++)
     {
      position.partial_exits[i].Reset();
      position.partial_exits[i].index = i;
      position.partial_exits[i].valid = true;
      position.partial_exits[i].state = FTS_PARTIAL_EXIT_WAITING;
     }
   if(level0_applied)
     {
      position.partial_exits[0].applied = true;
      position.partial_exits[0].state   = FTS_PARTIAL_EXIT_COMPLETED;
     }
   if(level1_applied)
     {
      position.partial_exits[1].applied = true;
      position.partial_exits[1].state   = FTS_PARTIAL_EXIT_COMPLETED;
     }

   position.registration_time     = now-1000;
   position.broker_open_time      = now-1000;
   position.last_refresh_time     = now-10;

   position.execution_provenance_valid = true;
   position.broker_position_present    = true;
   position.active                     = true;
   position.closed                     = false;

   position.comment = "";
   position.summary = "test position";
   position.valid   = true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Position_PartialExitLadder_Phase04");

   const double entry_buy = 1.10000;
   const double stop_buy  = 1.09000; // risk distance = 0.01000 -> 1.0R basis
   const double volume_min  = 0.01;
   const double volume_step = 0.01;

   // Default 3-level ladder: [0] 1.0R/40%, [1] 2.0R/30%, [2] 3.0R/30%.
   string err="";
   SFTSPositionManagementConfig config;
   config.SetDefaults();

   CFTSPartialExitEngine engine;
   if(!engine.Initialize("TESTSYM",config,err))
     {
      assert.Fail("engine_initializes",err);
      CFTSTestResultReporter reporter0;
      string rep_err0="";
      reporter0.Report(assert,rep_err0);
      return;
     }
   assert.IsTrue("engine_initializes",true);

   // --- A. Sequential ordering: RR=5.0 satisfies all 3 levels, but level 0 not yet applied ---
   //         must trigger level 0 only (never skip ahead to level 1/2).
   {
      SFTSManagedPosition position;
      // favorable_move = 5.0*0.01000=0.05000 -> current_price=1.15000
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.15000,1.00,1.00,false,false,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsTrue("sequential_rr5_triggers_level0_not_later_level",triggered,eval_err);
      if(triggered)
        {
         assert.AreEqualInt("sequential_selects_partial_exit_index_0",0,intent.partial_exit_index);
         assert.AreEqualInt("sequential_action_type_is_partial_close",
                             (long)FTS_POSITION_ACTION_PARTIAL_CLOSE,(long)intent.action_type);
         // Hand calculation: raw = 1.00*40/100 = 0.40, already step-aligned (0.01 step) -> 0.40.
         assert.AreEqualDouble("sequential_level0_close_volume_matches_hand_calculation",
                                0.40,intent.requested_close_volume,1e-9);
         assert.IsTrue("sequential_reduces_exposure",intent.reduces_exposure);
         assert.IsFalse("sequential_improves_protection",intent.improves_protection);
        }
   }

   // --- B. Level 0 already applied, level 1 not -> triggers level 1, hand-calculated 30%. ---
   {
      SFTSManagedPosition position;
      // current_volume already reduced by level0's 40% close: 1.00-0.40=0.60.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.12000,1.00,0.60,true,false,position); // RR=2.0

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsTrue("level0_applied_rr2_triggers_level1",triggered,eval_err);
      if(triggered)
        {
         assert.AreEqualInt("level1_selected_index",1,intent.partial_exit_index);
         // Hand calculation: raw = initial_volume(1.00)*30/100 = 0.30 (close_percent applies to INITIAL volume).
         assert.AreEqualDouble("level1_close_volume_matches_hand_calculation",
                                0.30,intent.requested_close_volume,1e-9);
        }
   }

   // --- C. Levels 0+1 applied, level 2 not -> triggers level 2, closes entire remainder (full close). ---
   {
      SFTSManagedPosition position;
      // current_volume after 40%+30% closed: 1.00-0.70=0.30.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.13000,1.00,0.30,true,true,position); // RR=3.0

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsTrue("levels01_applied_rr3_triggers_level2",triggered,eval_err);
      if(triggered)
        {
         assert.AreEqualInt("level2_selected_index",2,intent.partial_exit_index);
         // Hand calculation: raw = 1.00*30/100=0.30, matches remaining current_volume exactly -> full close.
         assert.AreEqualDouble("level2_close_volume_equals_remaining_volume",
                                0.30,intent.requested_close_volume,1e-9);
         assert.AreEqualInt("level2_action_type_is_full_close",
                             (long)FTS_POSITION_ACTION_FULL_CLOSE,(long)intent.action_type);
        }
   }

   // --- D. All levels applied -> no eligible level, rejected. ---
   {
      SFTSManagedPosition position;
      // Tiny residual volume keeps the position "active" for validation purposes while every
      // configured ladder level is already applied/completed.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.20000,1.00,0.00001,true,true,position);
      position.partial_exits[2].applied = true;
      position.partial_exits[2].state   = FTS_PARTIAL_EXIT_COMPLETED;

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsFalse("all_levels_applied_rejects",triggered);
      assert.AreEqualInt("all_levels_applied_reason",
                          (long)FTS_POSITION_REJECTION_PARTIAL_EXIT_NOT_TRIGGERED,(long)rejection.reason);
   }

   // --- E. RR below level 0's trigger -> rejected, observed RR reported. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.10500,1.00,1.00,false,false,position); // RR=0.5

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsFalse("below_level0_threshold_rejects",triggered);
      assert.AreEqualInt("below_level0_threshold_reason",
                          (long)FTS_POSITION_REJECTION_PARTIAL_EXIT_NOT_TRIGGERED,(long)rejection.reason);
      assert.AreEqualDouble("below_level0_threshold_observed_rr",0.5,rejection.observed_value,1e-6);
   }

   // --- F. Floor-to-step normalization: non-round initial volume forces a real floor operation. ---
   {
      SFTSPositionManagementConfig floor_config;
      floor_config.SetDefaults();
      floor_config.partial_exits[0].close_percent = 40.0;
      floor_config.partial_exits[0].trigger_risk_reward = 1.0;

      CFTSPartialExitEngine floor_engine;
      string floor_err="";
      floor_engine.Initialize("TESTSYM",floor_config,floor_err);

      SFTSManagedPosition position;
      // initial_volume=0.33 -> raw close = 0.33*40/100 = 0.132 -> floor to 0.01 step = 0.13.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11000,0.33,0.33,false,false,position); // RR=1.0

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = floor_engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsTrue("floor_normalization_triggers",triggered,eval_err);
      if(triggered)
         assert.AreEqualDouble("floor_normalization_close_volume_matches_hand_calculation",
                                0.13,intent.requested_close_volume,1e-9,
                                "raw=0.132 (0.33*40%) floored to 0.01 step = 0.13");
   }

   // --- G. Final-level remainder below minimum forces a full close instead of the configured percent.
   //        Level 0 (85%) is already applied; level 1 is disabled; level 2 (15%, the final enabled
   //        level) is evaluated with a 0.02 volume_step so its normalized raw close (0.14, floored
   //        from 0.15) leaves a genuine 0.01 dust remainder below volume_minimum -- the realistic
   //        way this branch is reached (normalization rounding, not a percentage-sum mismatch: the
   //        two enabled levels still sum to exactly 100%, satisfying config validation). ---
   {
      SFTSPositionManagementConfig two_enabled_config;
      two_enabled_config.SetDefaults();
      two_enabled_config.partial_exits[0].close_percent = 85.0;
      two_enabled_config.partial_exits[0].trigger_risk_reward = 1.0;
      two_enabled_config.partial_exits[1].enabled = false;
      two_enabled_config.partial_exits[2].close_percent = 15.0;
      two_enabled_config.partial_exits[2].trigger_risk_reward = 1.2; // must strictly exceed level 0's 1.0

      CFTSPartialExitEngine single_engine;
      string single_err="";
      const bool single_init = single_engine.Initialize("TESTSYM",two_enabled_config,single_err);
      assert.IsTrue("final_level_forces_full_close_engine_initializes",single_init,single_err);

      SFTSManagedPosition position;
      // Level 0's 85% already closed -> current_volume = 1.00-0.85 = 0.15 remaining. RR=1.2 to clear level 2's trigger.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11200,1.00,0.15,true,false,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      // volume_step=0.02: raw close=1.00*15/100=0.15 -> floored to 0.14; remaining=0.15-0.14=0.01 < volume_minimum(0.05).
      const bool triggered = single_engine.Evaluate(position,0.05,0.02,intent,rejection,eval_err);

      assert.IsTrue("final_level_forces_full_close_triggers",triggered,eval_err);
      if(triggered)
        {
         assert.AreEqualInt("final_level_forces_full_close_selects_index_2",2,intent.partial_exit_index);
         assert.AreEqualDouble("final_level_forced_full_close_volume",
                                0.15,intent.requested_close_volume,1e-9,
                                "normalized raw 0.14 would leave 0.01 remaining < volume_minimum(0.05); final enabled level forces full close of the true 0.15 remainder");
         assert.AreEqualInt("final_level_forced_full_close_action_type",
                             (long)FTS_POSITION_ACTION_FULL_CLOSE,(long)intent.action_type);
        }
   }

   // --- H. Same remainder shortfall, but NOT the final enabled level -> rejected, no forced close. ---
   {
      SFTSPositionManagementConfig two_level_config;
      two_level_config.SetDefaults();
      two_level_config.partial_exits[0].close_percent = 95.0;
      two_level_config.partial_exits[0].trigger_risk_reward = 1.0;
      two_level_config.partial_exits[1].close_percent = 5.0;
      two_level_config.partial_exits[1].trigger_risk_reward = 2.0;
      two_level_config.partial_exits[2].enabled = false;

      CFTSPartialExitEngine two_engine;
      string two_err="";
      two_engine.Initialize("TESTSYM",two_level_config,two_err);

      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11000,1.00,1.00,false,false,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = two_engine.Evaluate(position,0.10,volume_step,intent,rejection,eval_err);

      assert.IsFalse("non_final_level_remainder_shortfall_rejects",triggered);
      assert.AreEqualInt("non_final_level_remainder_shortfall_reason",
                          (long)FTS_POSITION_REJECTION_REMAINING_VOLUME_TOO_SMALL,(long)rejection.reason);
   }

   // --- I. allow_full_close=false blocks a calculated exit that would require a full close. ---
   {
      SFTSPositionManagementConfig no_full_close_config;
      no_full_close_config.SetDefaults();
      no_full_close_config.partial_exits[0].close_percent = 100.0;
      no_full_close_config.partial_exits[0].trigger_risk_reward = 1.0;
      no_full_close_config.partial_exits[1].enabled = false;
      no_full_close_config.partial_exits[2].enabled = false;
      no_full_close_config.allow_full_close = false;

      CFTSPartialExitEngine no_full_close_engine;
      string nfc_err="";
      no_full_close_engine.Initialize("TESTSYM",no_full_close_config,nfc_err);

      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11000,1.00,1.00,false,false,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = no_full_close_engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsFalse("allow_full_close_false_blocks_full_close",triggered);
      assert.AreEqualInt("allow_full_close_false_reason",
                          (long)FTS_POSITION_REJECTION_INVALID_ACTION,(long)rejection.reason);
   }

   // --- J. Disabled partial-exit engine rejects regardless of RR. ---
   {
      SFTSPositionManagementConfig disabled_config;
      disabled_config.SetDefaults();
      disabled_config.enable_partial_exits = false;

      CFTSPartialExitEngine disabled_engine;
      string dis_err="";
      disabled_engine.Initialize("TESTSYM",disabled_config,dis_err);

      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.20000,1.00,1.00,false,false,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = disabled_engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsFalse("disabled_engine_rejects",triggered);
      assert.AreEqualInt("disabled_engine_reason",
                          (long)FTS_POSITION_REJECTION_PARTIAL_EXIT_NOT_TRIGGERED,(long)rejection.reason);
   }

   // --- K. Reconciliation-required hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.20000,1.00,1.00,false,false,position);
      position.reconciliation_required = true;

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsFalse("reconciliation_required_hard_vetoes",triggered);
      assert.AreEqualInt("reconciliation_required_reason",
                          (long)FTS_POSITION_REJECTION_RECOVERY_REQUIRED,(long)rejection.reason);
      assert.IsTrue("reconciliation_required_hard_veto_flag",rejection.hard_veto);
   }

   // --- L. Inactive position hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.20000,1.00,1.00,false,false,position);
      position.active = false;
      position.closed  = true;
      position.current_volume = 0.0;

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsFalse("inactive_position_hard_vetoes",triggered);
      assert.AreEqualInt("inactive_position_reason",
                          (long)FTS_POSITION_REJECTION_POSITION_NOT_FOUND,(long)rejection.reason);
   }

   // --- M. Symbol mismatch hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.20000,1.00,1.00,false,false,position);
      position.symbol = "OTHERSYM";

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,volume_min,volume_step,intent,rejection,eval_err);

      assert.IsFalse("symbol_mismatch_hard_vetoes",triggered);
      assert.AreEqualInt("symbol_mismatch_reason",
                          (long)FTS_POSITION_REJECTION_SYMBOL_MISMATCH,(long)rejection.reason);
   }

   // --- N. Invalid broker volume constraints (volume_minimum<=0) hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.20000,1.00,1.00,false,false,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,0.0,volume_step,intent,rejection,eval_err);

      assert.IsFalse("invalid_volume_minimum_hard_vetoes",triggered);
      assert.AreEqualInt("invalid_volume_minimum_reason",
                          (long)FTS_POSITION_REJECTION_INVALID_VOLUME,(long)rejection.reason);
      assert.IsTrue("invalid_volume_minimum_hard_veto_flag",rejection.hard_veto);
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
