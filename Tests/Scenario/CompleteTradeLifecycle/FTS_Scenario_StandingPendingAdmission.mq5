// Reuse only tester-guarded setup and candidate fixtures; replace the tick driver.
#define OnTick FTSUnusedLifecycleTick
#include <Failure_To_Success/Tests/Scenario/CompleteTradeLifecycle/FTS_Scenario_CompleteTradeLifecycle.mq5>
#undef OnTick

bool PendingPlan(const int index,SFTSRiskRuntimeResult &risk)
  {
   MqlTick tick; SymbolInfoTick(_Symbol,tick);
   double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   double entry=NormalizeDouble(tick.bid-index*100*point,digits);
   SFTSEntryCandidate candidate;
   PrepareLifecycleCandidate(index,true,entry,500*point,candidate);
   candidate.order_style=FTS_ENTRY_ORDER_STYLE_LIMIT;
   candidate.entry_price.market_entry=false;
   candidate.entry_price.pending_entry=true;
   candidate.entry_price.distance_from_market=tick.ask-entry;
   candidate.entry_price.distance_points=(tick.ask-entry)/point;
   string err="";
   if(!Check("pending_risk_evaluates",g_risk_runtime.ProcessCandidate(candidate,index,true,true,true,true,true,risk,err),err)) return(false);
   return(Check("pending_risk_approved",risk.approved && risk.approved_plan_built,risk.message+" "+risk.decision.summary));
  }
bool CancelTestOrder(const ulong ticket,const ulong candidate)
  {
   if(!MQLInfoInteger(MQL_TESTER)) return(false);
   SFTSExecutionCancelIntent intent; intent.Reset();
   intent.intent_id=candidate; intent.candidate_id=candidate; intent.order_ticket=ticket;
   intent.symbol=_Symbol; intent.creation_time=TimeCurrent(); intent.valid=true;
   SFTSExecutionCancelResult result; string err="";
   return(Check("pending_cancelled",g_execution.CancelPendingOrder(intent,result,err) && result.cancelled,err));
  }
void OnTick()
  {
   if(g_finished || !MQLInfoInteger(MQL_TESTER)) return;
   MqlDateTime clock; TimeToStruct(TimeCurrent(),clock); if(clock.hour<6) return;
   if(!InitializeEngines()) { Finish(); return; }
   SFTSRiskRuntimeResult first,second; string err="";
   if(!PendingPlan(1,first)) { Finish(); return; }
   SFTSExecutionRuntimeResult placed;
   if(!Check("first_pending_placed",g_execution_runtime.ProcessApprovedPlan(first.approved_plan,true,placed,err) && placed.pending_placed,err)) { Finish(); return; }
   ulong first_ticket=placed.execution_record.execution_result.order_ticket;
   Check("one_standing_order",OrdersTotal()==1 && OrderSelect(first_ticket));
   if(!PendingPlan(2,second)) { Finish(); return; }
   SFTSExecutionRuntimeResult blocked;
   Check("second_plan_deferred",g_execution_runtime.ProcessApprovedPlan(second.approved_plan,true,blocked,err) && blocked.no_execution_required && !blocked.execution_attempted,err);
   Check("deferred_approval_unconsumed",second.approved_plan.IsExecutable(TimeCurrent()) && !blocked.ownership_bound && !blocked.risk_approval_consumed);
   Check("first_ticket_not_replaced",OrdersTotal()==1 && OrderSelect(first_ticket));
   CFTSExecutionRuntimeCoordinator restarted;
   Check("fresh_coordinator_configures",restarted.Configure(GetPointer(g_execution),err),err);
   SFTSApprovedTradePlan tampered=second.approved_plan; tampered.stop_loss_price+=_Point;
   SFTSExecutionRuntimeResult invalid;
   Check("pending_does_not_mask_invalid_plan",!restarted.ProcessApprovedPlan(tampered,true,invalid,err) && StringLen(err)>0,err);
   SFTSExecutionRuntimeResult fresh_block;
   Check("fresh_coordinator_sees_broker_pending",restarted.ProcessApprovedPlan(second.approved_plan,true,fresh_block,err) && fresh_block.no_execution_required && !fresh_block.execution_attempted,err);
   Check("no_duplicate_after_coordinator_restart",OrdersTotal()==1 && OrderSelect(first_ticket));
   if(!CancelTestOrder(first_ticket,1)) { Finish(); return; }
   SFTSExecutionRuntimeResult admitted;
   if(!Check("deferred_plan_admitted_after_cancel",restarted.ProcessApprovedPlan(second.approved_plan,true,admitted,err) && admitted.pending_placed,err)) { Finish(); return; }
   ulong second_ticket=admitted.execution_record.execution_result.order_ticket;
   Check("new_ticket_is_distinct",second_ticket!=first_ticket && OrdersTotal()==1 && OrderSelect(second_ticket));
   CancelTestOrder(second_ticket,2);
   Check("no_remaining_pending_or_positions",OrdersTotal()==0 && PositionsTotal()==0);
   Finish();
  }
