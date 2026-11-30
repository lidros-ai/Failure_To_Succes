#property strict
#include <Failure_To_Success/Integration/FTS_SystemIntegrationEngine.mqh>
#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
// Controlled candidate fixture; real Risk/ownership/Execution/Position/Lifecycle downstream.
// Orders are restricted to Strategy Tester by OnInit and every submission guard.
void BuildCandidate(
   const string                   symbol,
   const ENUM_FTS_ENTRY_DIRECTION direction,
   const double                   entry_price,
   const double                   stop_price,
   const double                   point,
   SFTSEntryCandidate            &candidate)
  {
   candidate.Reset();

   const datetime now     = TimeCurrent();
   const bool     is_buy  = (direction==FTS_ENTRY_BUY);
   const double   risk_distance = MathAbs(entry_price-stop_price);
   const double   reward_distance = risk_distance*2.0;
   const double   target_price = is_buy ? entry_price+reward_distance : entry_price-reward_distance;

   candidate.confirmation.Reset();
   candidate.confirmation.confirmation_id                 = 1;
   candidate.confirmation.confirmation_direction          = is_buy ? FTS_CONFIRMATION_BUY : FTS_CONFIRMATION_SELL;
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
   candidate.confirmation.valid                           = true;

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
   candidate.stop_loss.below_entry             = is_buy;
   candidate.stop_loss.above_entry             = !is_buy;
   candidate.stop_loss.structurally_anchored   = true;
   candidate.stop_loss.normalized              = true;
   candidate.stop_loss.explanation             = "fixed stop";
   candidate.stop_loss.valid                   = true;

   candidate.take_profit.Reset();
   candidate.take_profit.targets[0].target_index           = 1;
   candidate.take_profit.targets[0].method                 = FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;
   candidate.take_profit.targets[0].target_price           = target_price;
   candidate.take_profit.targets[0].reward_distance        = reward_distance;
   candidate.take_profit.targets[0].reward_points          = reward_distance/point;
   candidate.take_profit.targets[0].risk_reward_ratio      = 2.0;
   candidate.take_profit.targets[0].close_percentage       = 100.0;
   candidate.take_profit.targets[0].enabled                = true;
   candidate.take_profit.targets[0].structurally_anchored  = true;
   candidate.take_profit.targets[0].normalized             = true;
   candidate.take_profit.targets[0].explanation            = "tp1";
   candidate.take_profit.targets[0].valid                  = true;
   candidate.take_profit.enabled_target_count              = 1;
   candidate.take_profit.valid_target_count                = 1;
   candidate.take_profit.minimum_risk_reward               = 1.0;
   candidate.take_profit.maximum_risk_reward               = 2.0;
   candidate.take_profit.total_close_percentage            = 100.0;
   candidate.take_profit.valid                             = true;

   candidate.risk.Reset();
   candidate.risk.entry_price               = entry_price;
   candidate.risk.stop_loss_price           = stop_price;
   candidate.risk.risk_distance             = risk_distance;
   candidate.risk.risk_points               = risk_distance/point;
   candidate.risk.minimum_reward_distance   = risk_distance*1.0;
   candidate.risk.maximum_reward_distance   = risk_distance*2.0;
   candidate.risk.minimum_risk_reward       = 1.0;
   candidate.risk.maximum_risk_reward       = 2.0;
   candidate.risk.risk_positive             = true;
   candidate.risk.minimum_rr_passed         = true;
   candidate.risk.valid                     = true;

   candidate.quality_result.Reset();
   candidate.quality_result.quality                  = FTS_ENTRY_QUALITY_HIGH;
   candidate.quality_result.confirmation_component   = 20.0;
   candidate.quality_result.location_component       = 20.0;
   candidate.quality_result.stop_component           = 20.0;
   candidate.quality_result.risk_reward_component    = 20.0;
   candidate.quality_result.freshness_component      = 20.0;
   candidate.quality_result.total_penalty            = 0.0;
   candidate.quality_result.raw_score                = 100.0;
   candidate.quality_result.final_score              = 100.0;
   candidate.quality_result.threshold_passed         = true;
   candidate.quality_result.explanation              = "test quality";
   candidate.quality_result.valid                    = true;

   candidate.candidate_id        = 1;
   candidate.symbol              = symbol;
   candidate.timeframe           = PERIOD_M15;
   candidate.direction           = direction;
   candidate.order_style         = FTS_ENTRY_ORDER_STYLE_MARKET;
   candidate.state               = FTS_ENTRY_CANDIDATE_ACTIVE;
   candidate.quality             = FTS_ENTRY_QUALITY_HIGH;
   candidate.creation_time       = now-1000;
   candidate.evidence_time       = now-900;
   candidate.activation_time     = now-900;
   candidate.expiration_time     = now+100000;
   candidate.last_update_time    = now-100;
   candidate.creation_bar_shift  = 1;
   candidate.age_bars            = 1;
   candidate.expiration_bars     = 100;
   candidate.rejection_count     = 0;
   candidate.hard_veto_count     = 0;
   candidate.expiration_reason   = FTS_ENTRY_EXPIRATION_NONE;
   candidate.buy_candidate       = is_buy;
   candidate.sell_candidate      = !is_buy;
   candidate.active              = true;
   candidate.actionable          = true;
   candidate.duplicate           = false;
   candidate.expired             = false;
   candidate.rejected            = false;
   candidate.risk_engine_approved = false;
   candidate.summary             = "test candidate";
   candidate.valid               = true;
  }

CFTSTestAssert g_assert("FTS_Scenario_CompleteTradeLifecycle");
CFTSRuntimeContext g_context;
CFTSRiskManagementEngine g_risk;
CFTSRiskRuntimeCoordinator g_risk_runtime;
CFTSTradeExecutionEngine g_execution;
CFTSExecutionRuntimeCoordinator g_execution_runtime;
CFTSPositionManagementEngine g_position;
CFTSTradeLifecycleEngine g_lifecycle;
SFTSManagedPosition g_managed;
int g_stage=0,g_side=0,g_deals=0;
bool g_ready=false,g_finished=false;
double g_initial_volume=0,g_stop=0,g_target=0;
ulong g_action_id=0;

bool Check(const string name,const bool ok,const string detail="")
  {
   g_assert.IsTrue(name,ok,detail);
   if(!ok) PrintFormat("FTS_LIFECYCLE_FAILURE stage=%d side=%d check=%s detail=%s",g_stage,g_side,name,detail);
   return(ok);
  }
void Finish()
  {
   if(g_finished) return;
   g_finished=true;
   CFTSTestResultReporter reporter; string err="";
   reporter.Report(g_assert,err);
   TesterStop();
  }
int OnInit()
  {
   if(!MQLInfoInteger(MQL_TESTER)) return(INIT_FAILED);
   return(INIT_SUCCEEDED);
  }
bool InitializeEngines()
  {
   string err="";
   SFTSRuntimeContextConfig context_config; context_config.SetDefaults();
   if(!Check("runtime_initialize",g_context.Configure(context_config,NULL,NULL,NULL,NULL,err) && g_context.Initialize(err),err)) return(false);
   SFTSRiskEngineConfig risk_config; risk_config.SetDefaults();
   if(!Check("risk_initialize",g_risk.Configure(_Symbol,_Period,risk_config,GetPointer(g_context),NULL,NULL,NULL,NULL,err) && g_risk.Initialize(err) && g_risk.Start(err),err)) return(false);
   if(!Check("risk_coordinator",g_risk_runtime.Configure(GetPointer(g_risk),err),err)) return(false);
   SFTSTradeExecutionConfig execution_config; execution_config.SetDefaults(); execution_config.magic_number=881101;
   if(!Check("execution_initialize",g_execution.Configure(_Symbol,_Period,execution_config,err) && g_execution.Initialize(err) && g_execution.Start(err),err)) return(false);
   if(!Check("execution_coordinator",g_execution_runtime.Configure(GetPointer(g_execution),err),err)) return(false);
   SFTSPositionManagementConfig position_config; position_config.SetDefaults(); position_config.magic_number=881101;
   if(!Check("position_initialize",g_position.Initialize(_Symbol,_Period,position_config,err) && g_position.Start(err),err)) return(false);
   SFTSTradeLifecycleEngineConfig lifecycle_config; lifecycle_config.SetDefaults(); lifecycle_config.lifecycle.magic_number=881101;
   if(!Check("lifecycle_initialize",g_lifecycle.Initialize(_Symbol,_Period,lifecycle_config,err) && g_lifecycle.Start(err),err)) return(false);
   g_ready=true; return(true);
  }
void PrepareLifecycleCandidate(const int index,const bool buy,const double entry,const double distance,SFTSEntryCandidate &candidate)
  {
   double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   double stop=NormalizeDouble(buy ? entry-distance : entry+distance,digits);
   BuildCandidate(_Symbol,buy ? FTS_ENTRY_BUY : FTS_ENTRY_SELL,entry,stop,point,candidate);
   candidate.candidate_id=index;
   candidate.confirmation.confirmation_id=index;
   candidate.confirmation.context_analysis_cycle_id=index;
   candidate.confirmation.context_snapshot_generation=index;
   candidate.confirmation.order_block_analysis_cycle_id=index;
   candidate.confirmation.order_block_snapshot_generation=index;
   candidate.take_profit.minimum_risk_reward=2.0;
   candidate.risk.minimum_risk_reward=2.0;
   candidate.risk.minimum_reward_distance=distance*2.0;
   for(int i=0;i<3;i++)
     {
      candidate.take_profit.targets[i]=candidate.take_profit.targets[0];
      candidate.take_profit.targets[i].target_index=i+1;
      candidate.take_profit.targets[i].risk_reward_ratio=2.0+i;
      candidate.take_profit.targets[i].reward_distance=distance*(2+i);
      candidate.take_profit.targets[i].reward_points=distance*(2+i)/point;
      candidate.take_profit.targets[i].target_price=NormalizeDouble(buy ? entry+distance*(2+i) : entry-distance*(2+i),digits);
      candidate.take_profit.targets[i].close_percentage=(i==2 ? 40.0 : 30.0);
     }
   candidate.take_profit.enabled_target_count=3;
   candidate.take_profit.valid_target_count=3;
   candidate.take_profit.maximum_risk_reward=4.0;
   candidate.risk.maximum_risk_reward=4.0;
   candidate.risk.maximum_reward_distance=distance*4.0;
   candidate.creation_time=TimeCurrent(); candidate.evidence_time=TimeCurrent();
   candidate.activation_time=TimeCurrent(); candidate.last_update_time=TimeCurrent();
   candidate.confirmation.confirmation_time=TimeCurrent();
   candidate.confirmation.evidence_time=TimeCurrent();
  }
bool OpenTrade()
  {
   if(!MQLInfoInteger(MQL_TESTER)) return(false);
   string err=""; MqlTick tick; SymbolInfoTick(_Symbol,tick);
   double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   bool buy=(g_side==0);
   double entry=buy ? tick.ask : tick.bid;
   double distance=MathMax(500*point,(double)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)*point*4);
   g_stop=NormalizeDouble(buy ? entry-distance : entry+distance,digits);
   g_target=NormalizeDouble(buy ? entry+2*distance : entry-2*distance,digits);
   SFTSEntryCandidate candidate;
   PrepareLifecycleCandidate(g_side+1,buy,entry,distance,candidate);
   SFTSRiskRuntimeResult risk;
   if(!Check("risk_evaluated",g_risk_runtime.ProcessCandidate(candidate,g_side+1,true,true,true,true,true,risk,err),err)) return(false);
   for(int i=0;i<risk.decision.rejection_count;i++) PrintFormat("FTS_LIFECYCLE_RISK_REJECTION %s",risk.decision.rejections[i].message);
   if(!Check("risk_approved",risk.approved && risk.approved_plan_built,risk.message+" "+risk.decision.summary)) return(false);
   SFTSExecutionRuntimeResult execution;
   if(!Check("approved_plan_executed",g_execution_runtime.ProcessApprovedPlan(risk.approved_plan,true,execution,err),err)) return(false);
   if(!Check("broker_fill",execution.execution_record.execution_result.successful,execution.message)) return(false);
   if(!Check("position_registered",g_position.RegisterExecution(execution.execution_record,g_managed,err),err)) return(false);
   SFTSTradeLifecycle lifecycle;
   if(!Check("lifecycle_registered",g_lifecycle.RegisterManagedPosition(g_managed,lifecycle,err),err)) return(false);
#ifdef FTS_TEST_FRESH_RECOVERY
   if(!VerifyFreshRecovery(lifecycle)) return(false);
#endif
   if(!Check("broker_position_exists",PositionSelectByTicket(g_managed.position_ticket))) return(false);
   g_initial_volume=PositionGetDouble(POSITION_VOLUME);
   if(!Check("risk_volume_matches_fill",MathAbs(g_initial_volume-risk.decision.position_size.normalized_volume)<1e-8)) return(false);
   if(!Check("protective_stop_present",MathAbs(PositionGetDouble(POSITION_SL)-g_stop)<point)) return(false);
   if(!Check("protective_target_present",MathAbs(PositionGetDouble(POSITION_TP)-g_target)<point)) return(false);
   SFTSExecutionRuntimeResult replay;
   if(!Check("duplicate_plan_suppressed",g_execution_runtime.ProcessApprovedPlan(risk.approved_plan,true,replay,err) && replay.duplicate_suppressed,err)) return(false);
   return(true);
  }

#ifdef FTS_TEST_FRESH_RECOVERY
bool VerifyFreshRecovery(SFTSTradeLifecycle &lifecycle)
  {
   string err="";
   SFTSRecoveryConfig config; config.SetDefaults(); config.magic_number=881101;
   SFTSRecoveryExpectedPosition expected[]; ArrayResize(expected,1); expected[0].Reset();
   expected[0].expected_id=g_managed.managed_position_id;
   expected[0].managed_position_id=g_managed.managed_position_id;
   expected[0].lifecycle_id=lifecycle.lifecycle_id;
   expected[0].execution_record_id=g_managed.execution_record_id;
   expected[0].position_ticket=g_managed.position_ticket;
   expected[0].symbol=_Symbol; expected[0].direction=g_managed.direction;
   expected[0].source=FTS_RECOVERY_DATA_TRADE_LIFECYCLE; expected[0].magic_number=881101;
   expected[0].initial_volume=g_managed.initial_volume; expected[0].expected_volume=g_managed.current_volume;
   expected[0].entry_price=g_managed.initial_entry_price;
   expected[0].stop_loss=g_managed.current_stop_loss; expected[0].take_profit=g_managed.current_take_profit;
   expected[0].open_time=g_managed.broker_open_time;
   expected[0].capture_time=TimeCurrent(); expected[0].latest_update_time=TimeCurrent();
   expected[0].expected_active=true; expected[0].broker_confirmation_expected=true; expected[0].valid=true;
   CFTSRecoveryEngine restored;
   if(!Check("fresh_recovery_starts",restored.Initialize(config,err) && restored.Start(err),err)) return(false);
   SFTSRecoveryRegistryOperationResult loaded;
   if(!Check("expected_checkpoint_loaded",restored.LoadExpectedPositions(expected,1,loaded,err),err)) return(false);
   SFTSRecoveryRunResult run;
   if(!Check("fresh_recovery_reads_actual_position",restored.RecoverFromBroker(run,err,false),err)) return(false);
   if(!Check("matched_recovery_no_veto",!run.capital_safety_veto && !run.reconciliation_required,run.message)) return(false);
   SFTSRecoveryBrokerPosition discovered[];
   int count=0;
   if(!Check("broker_inventory_copied",restored.CopyBrokerPositions(discovered,count,err),err)) return(false);
   if(!Check("actual_recovered_ticket",count==1 && discovered[0].position_ticket==g_managed.position_ticket)) return(false);
   CFTSRecoveryEngine orphan;
   if(!Check("fresh_orphan_engine_starts",orphan.Initialize(config,err) && orphan.Start(err),err)) return(false);
   SFTSRecoveryRunResult orphan_run;
   if(!Check("orphan_scan_completes",orphan.RecoverFromBroker(orphan_run,err,false),err)) return(false);
   if(!Check("lost_checkpoint_fails_closed",orphan_run.capital_safety_veto && orphan_run.reconciliation_required,orphan_run.message)) return(false);
   if(!Check("recovery_does_not_duplicate_position",PositionsTotal()==1 && PositionSelectByTicket(g_managed.position_ticket))) return(false);
   return(true);
  }
#endif
bool Action(const bool close,const double volume,const double stop,const bool replay_check)
  {
   if(!MQLInfoInteger(MQL_TESTER)) return(false);
   string err="";
   SFTSExecutionPositionActionIntent intent; intent.Reset();
   intent.intent_id=++g_action_id; intent.managed_position_id=g_managed.managed_position_id;
   intent.position_action_id=g_action_id; intent.position_ticket=g_managed.position_ticket; intent.symbol=_Symbol;
   intent.action_kind=close ? FTS_EXECUTION_POSITION_ACTION_CLOSE : FTS_EXECUTION_POSITION_ACTION_MODIFY;
   intent.requested_close_volume=volume; intent.requested_stop_loss=stop; intent.requested_take_profit=g_target;
   intent.creation_time=TimeCurrent(); intent.reduces_exposure=close; intent.improves_protection=!close;
   intent.executable=true; intent.valid=true;
   SFTSExecutionPositionActionAuthorization auth; auth.Reset();
   auth.binding_token=g_action_id; auth.ownership_cycle_id=g_action_id;
   auth.managed_position_id=g_managed.managed_position_id; auth.position_action_id=g_action_id;
   auth.binding_time=TimeCurrent(); auth.bound=true; auth.valid=true;
   SFTSExecutionPositionActionRecord record;
   if(!Check(close ? "close_action_executes" : "modify_action_executes",g_execution.ExecuteAuthorizedPositionAction(intent,auth,record,err),err)) return(false);
   if(replay_check)
     {
      SFTSExecutionPositionActionRecord replay;
      bool duplicate=g_execution.ExecuteAuthorizedPositionAction(intent,auth,replay,err);
      if(!Check("duplicate_action_rejected",!duplicate && StringFind(err,"already present")>=0,err)) return(false);
     }
   return(true);
  }
void OnTick()
  {
   if(g_finished) return;
   MqlDateTime clock; TimeToStruct(TimeCurrent(),clock);
   if(clock.hour<6) return;
   if(!g_ready && !InitializeEngines()) { Finish(); return; }
   double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   if(g_stage==0)
     { if(!OpenTrade()) { Finish(); return; } g_stage=1; return; }
   if(g_stage==1)
     {
      double entry=g_managed.initial_entry_price;
      g_stop=NormalizeDouble(entry+(g_stop-entry)*0.5,digits);
      if(!Action(false,0,g_stop,true)) { Finish(); return; }
      Check("modified_stop_matches_broker",PositionSelectByTicket(g_managed.position_ticket) && MathAbs(PositionGetDouble(POSITION_SL)-g_stop)<point);
      g_stage=2; return;
     }
   if(g_stage==2)
     {
      double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
      double volume=MathFloor(g_initial_volume/2/step)*step;
      if(!Check("partial_volume_tradeable",volume>=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))) { Finish(); return; }
      if(!Action(true,volume,0,false)) { Finish(); return; }
      Check("partial_close_reduces_volume",PositionSelectByTicket(g_managed.position_ticket) && MathAbs(PositionGetDouble(POSITION_VOLUME)-(g_initial_volume-volume))<1e-8);
      g_stage=3; return;
     }
   if(g_stage==3)
     {
      if(!Check("position_exists_before_final_close",PositionSelectByTicket(g_managed.position_ticket))) { Finish(); return; }
      if(!Action(true,PositionGetDouble(POSITION_VOLUME),0,false)) { Finish(); return; }
      g_stage=4; return;
     }
   if(g_stage==4)
     {
      Check("broker_position_closed",!PositionSelectByTicket(g_managed.position_ticket));
      string err=""; SFTSTradeLifecycle lifecycle;
      Check("lifecycle_query",g_lifecycle.GetLifecycleByPositionTicket(g_managed.position_ticket,lifecycle,err),err);
      Check("lifecycle_closed",lifecycle.closed);
      Check("lifecycle_volume_conserved",MathAbs(lifecycle.closed_volume-g_initial_volume)<1e-8);
      SFTSTradeLifecycleHealth health; health.Reset();
      Check("lifecycle_health_query",g_lifecycle.GetHealth(health,err),err);
      Check("no_reconciliation_block",!health.reconciliation_required);
      if(g_side==0) { g_side=1; g_stage=0; return; }
      Check("real_deal_callbacks_received",g_deals>=6);
      Check("no_remaining_positions",PositionsTotal()==0);
      Finish();
     }
  }
void OnTradeTransaction(const MqlTradeTransaction &transaction,const MqlTradeRequest &request,const MqlTradeResult &result)
  {
   if(!g_ready || g_finished || transaction.type!=TRADE_TRANSACTION_DEAL_ADD) return;
   g_deals++;
   string err="";
   SFTSPositionTransactionEvent position_event;
   Check("position_deal_callback",g_position.ProcessTradeTransaction(transaction,request,result,position_event,err),err);
   SFTSTradeLifecycleIntegratedResult lifecycle_result;
   Check("lifecycle_deal_callback",g_lifecycle.ProcessTradeTransaction(transaction,request,result,lifecycle_result,err),err);
  }
void OnDeinit(const int reason)
  {
   if(!g_finished)
     {
      g_assert.Fail("scenario_incomplete",StringFormat("stage=%d side=%d reason=%d",g_stage,g_side,reason));
      CFTSTestResultReporter reporter; string err=""; reporter.Report(g_assert,err);
     }
  }
