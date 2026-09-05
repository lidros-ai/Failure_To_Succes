#property strict
#property script_show_confirm false

// Program 15, Phase 03 — trailing-stop calculation audit for CFTSTrailingStopEngine.
// Acceptance criterion (PGM-15-position-management.md): "Trailing stop matches hand-calculated values
// for known price paths." CFTSTrailingStopEngine::Evaluate() is pure and side-effect-free (same shape
// as CFTSBreakEvenEngine), so this test constructs managed positions entirely by hand -- no real
// symbol, broker position, or live tick required, no real-transaction risk.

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

   position.position_ticket = 999999999;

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

   position.execution_provenance_valid = true;
   position.broker_position_present    = true;
   position.active                     = true;
   position.closed                     = false;

   position.comment = "";
   position.summary = "test position";
   position.valid   = true;
  }

void BuildConfig(
   const double                  activation_risk_reward,
   const int                     distance_points,
   const int                     step_points,
   SFTSPositionManagementConfig &config)
  {
   config.SetDefaults();
   config.trailing_activation_risk_reward = activation_risk_reward;
   config.trailing_distance_points        = distance_points;
   config.trailing_step_points            = step_points;
   // break_even_trigger must not exceed trailing_activation per the config validator's own ordering rule.
   config.break_even_trigger_risk_reward = MathMin(config.break_even_trigger_risk_reward,activation_risk_reward);
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Position_TrailingStopCalculation_Phase03");

   const double entry_buy  = 1.10000;
   const double stop_buy   = 1.09000; // risk distance = 0.01000 (1000 points) -> 1.0R basis
   const double entry_sell = 1.10000;
   const double stop_sell  = 1.11000;

   // Defaults: activation=1.5R, distance=200 points, step=50 points.
   string err="";
   SFTSPositionManagementConfig config;
   BuildConfig(1.5,200,50,config);

   CFTSTrailingStopEngine engine;
   if(!engine.Initialize("TESTSYM",config,err))
     {
      assert.Fail("engine_initializes",err);
      CFTSTestResultReporter reporter0;
      string rep_err0="";
      reporter0.Report(assert,rep_err0);
      return;
     }
   assert.IsTrue("engine_initializes",true);

   // --- 1. Below activation threshold (RR=1.4 < 1.5) -> no trigger, BUY. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11400,0.0,position); // RR=1.4

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("buy_below_activation_rr_1_4_does_not_trigger",triggered);
      assert.AreEqualInt("buy_below_activation_reason",
                          (long)FTS_POSITION_REJECTION_TRAILING_NOT_TRIGGERED,(long)rejection.reason);
      assert.AreEqualDouble("buy_below_activation_observed_rr",1.4,rejection.observed_value,1e-6);
   }

   // --- 2. Exactly at activation threshold (RR=1.5) -> triggers, BUY, hand-verified stop. ---
   {
      SFTSManagedPosition position;
      // favorable_move = 1.5 * 0.01000 = 0.01500 -> current_price = 1.11500
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11500,0.0,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsTrue("buy_at_activation_rr_1_5_triggers",triggered,eval_err);
      if(triggered)
        {
         // Hand calculation: proposed_stop = current_price - trailing_distance_points*point
         //                                  = 1.11500 - 200*0.00001 = 1.11500 - 0.00200 = 1.11300
         const double hand_calculated_stop = 1.11500-200.0*TEST_POINT;
         assert.AreEqualDouble("buy_at_activation_stop_matches_hand_calculation",
                                hand_calculated_stop,intent.requested_stop_loss,1e-9,
                                StringFormat("expected 1.11300, formula=current_price(%.5f)-distance(%.5f)",
                                             1.11500,200.0*TEST_POINT));
         assert.AreEqualInt("buy_at_activation_action_type",
                             (long)FTS_POSITION_ACTION_TRAIL_STOP,(long)intent.action_type);
         assert.IsTrue("buy_at_activation_improves_protection",intent.improves_protection);
         assert.IsFalse("buy_at_activation_reduces_exposure",intent.reduces_exposure);
        }
   }

   // --- 3. Well above activation (RR=3.0), SELL, hand-verified stop. ---
   {
      SFTSManagedPosition position;
      // favorable_move = 3.0*0.01000=0.03000 -> current_price = entry(1.10000)-0.03000 = 1.07000
      BuildPosition(FTS_POSITION_DIRECTION_SELL,entry_sell,stop_sell,1.07000,0.0,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsTrue("sell_above_activation_rr_3_0_triggers",triggered,eval_err);
      if(triggered)
        {
         // Hand calculation: proposed_stop = current_price + trailing_distance_points*point
         //                                  = 1.07000 + 0.00200 = 1.07200
         const double hand_calculated_stop = 1.07000+200.0*TEST_POINT;
         assert.AreEqualDouble("sell_above_activation_stop_matches_hand_calculation",
                                hand_calculated_stop,intent.requested_stop_loss,1e-9);
        }
   }

   // --- 4. First trail (current_stop_loss=0) triggers regardless of step-size gate. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11500,0.0,position); // current_stop_loss=0

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsTrue("buy_first_trail_from_zero_stop_triggers_regardless_of_step",triggered,eval_err);
   }

   // --- 5. Step-size gate blocks an insufficient improvement over an existing stop. ---
   {
      SFTSManagedPosition position;
      // Proposed stop would be 1.11300 (as in scenario 2). Existing stop 1.11290 is only 10 points
      // below that -- below the 50-point step requirement.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11500,1.11290,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("buy_step_size_gate_blocks_10point_improvement",triggered);
      assert.AreEqualInt("buy_step_size_gate_reason",
                          (long)FTS_POSITION_REJECTION_STOP_NOT_IMPROVED_ENOUGH,(long)rejection.reason);
      assert.AreEqualDouble("buy_step_size_gate_observed_improvement_points",10.0,rejection.observed_value,1e-3);
      assert.AreEqualDouble("buy_step_size_gate_permitted_step",50.0,rejection.permitted_value,1e-6);
   }

   // --- 6. Step-size gate satisfied -> triggers, hand-verified exact stop. ---
   {
      SFTSManagedPosition position;
      // Existing stop 1.11000, proposed 1.11300 -> improvement = 300 points, well over the 50-point step.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11500,1.11000,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsTrue("buy_step_size_gate_satisfied_triggers",triggered,eval_err);
      if(triggered)
         assert.AreEqualDouble("buy_step_size_gate_satisfied_stop_matches_hand_calculation",
                                1.11300,intent.requested_stop_loss,1e-9);
   }

   // --- 7. Stop-worsens-protection: existing stop already ahead of what a new trail would set. ---
   {
      SFTSManagedPosition position;
      // Proposed stop would be 1.11300; existing stop 1.11400 is already better (higher) for a BUY.
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11500,1.11400,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("buy_stop_worsens_protection_blocks",triggered);
      assert.AreEqualInt("buy_stop_worsens_protection_reason",
                          (long)FTS_POSITION_REJECTION_STOP_WORSENS_PROTECTION,(long)rejection.reason);
   }

   // --- 8. Disabled engine rejects regardless of RR. ---
   {
      SFTSPositionManagementConfig disabled_config;
      BuildConfig(1.5,200,50,disabled_config);
      disabled_config.enable_trailing_stop = false;

      CFTSTrailingStopEngine disabled_engine;
      string dis_err="";
      disabled_engine.Initialize("TESTSYM",disabled_config,dis_err);

      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.13000,0.0,position); // RR=3.0

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = disabled_engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("disabled_engine_rejects_despite_3R_move",triggered);
      assert.AreEqualInt("disabled_engine_reason",
                          (long)FTS_POSITION_REJECTION_TRAILING_NOT_TRIGGERED,(long)rejection.reason);
   }

   // --- 9. Reconciliation-required hard-vetoes regardless of RR. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.13000,0.0,position);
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
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.13000,0.0,position);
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
   }

   // --- 11. Symbol mismatch hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.13000,0.0,position);
      position.symbol = "OTHERSYM";

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsFalse("symbol_mismatch_hard_vetoes",triggered);
      assert.AreEqualInt("symbol_mismatch_reason",
                          (long)FTS_POSITION_REJECTION_SYMBOL_MISMATCH,(long)rejection.reason);
   }

   // --- 12. Invalid (non-positive) point hard-vetoes. ---
   {
      SFTSManagedPosition position;
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.13000,0.0,position);

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = engine.Evaluate(position,0.0,intent,rejection,eval_err);

      assert.IsFalse("invalid_point_hard_vetoes",triggered);
      assert.AreEqualInt("invalid_point_reason",
                          (long)FTS_POSITION_REJECTION_INVALID_PRICE,(long)rejection.reason);
      assert.IsTrue("invalid_point_hard_veto_flag",rejection.hard_veto);
   }

   // --- 13. Different configured distance/step values -> hand-verified with alternate parameters. ---
   {
      SFTSPositionManagementConfig alt_config;
      BuildConfig(1.0,100,25,alt_config); // activation=1.0R, distance=100 points, step=25 points

      CFTSTrailingStopEngine alt_engine;
      string alt_err="";
      alt_engine.Initialize("TESTSYM",alt_config,alt_err);

      SFTSManagedPosition position;
      // RR=1.0 exactly -> current_price = entry+0.01000 = 1.11000
      BuildPosition(FTS_POSITION_DIRECTION_BUY,entry_buy,stop_buy,1.11000,1.10500,position);
      // existing stop 1.10500; proposed = 1.11000-100*0.00001=1.10900; improvement=(1.10900-1.10500)/point=400 points >= 25.

      SFTSPositionActionIntent intent;
      SFTSPositionActionRejection rejection;
      string eval_err="";
      const bool triggered = alt_engine.Evaluate(position,TEST_POINT,intent,rejection,eval_err);

      assert.IsTrue("alt_config_buy_triggers",triggered,eval_err);
      if(triggered)
         assert.AreEqualDouble("alt_config_buy_stop_matches_hand_calculation",
                                1.10900,intent.requested_stop_loss,1e-9,
                                "formula: current_price(1.11000) - distance_points(100)*point");
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
