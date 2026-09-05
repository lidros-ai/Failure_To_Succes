//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_TradeTransactionAuthoritativeRouter.mqh             |
//| Purpose: Normalize, enrich, classify, sequence, and deduplicate  |
//|          broker trade transactions without mutating broker state.|
//+------------------------------------------------------------------+
#ifndef FTS_TRADE_TRANSACTION_AUTHORITATIVE_ROUTER_MQH
#define FTS_TRADE_TRANSACTION_AUTHORITATIVE_ROUTER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>

#define FTS_TX_ROUTER_SCHEMA_VERSION 26057
#define FTS_TX_ROUTER_DEFAULT_CACHE  512
#define FTS_TX_ROUTER_MAX_TEXT       256
#define FTS_TX_ROUTER_VOLUME_EPSILON 0.00000001
#define FTS_TX_ROUTER_PRICE_EPSILON  0.00000001

//+------------------------------------------------------------------+
//| Router lifecycle state.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_TX_ROUTER_STATE
  {
   FTS_TRADE_TX_ROUTER_STATE_CREATED=0,
   FTS_TRADE_TX_ROUTER_STATE_CONFIGURED,
   FTS_TRADE_TX_ROUTER_STATE_RUNNING,
   FTS_TRADE_TX_ROUTER_STATE_INVALIDATED,
   FTS_TRADE_TX_ROUTER_STATE_REJECTED,
   FTS_TRADE_TX_ROUTER_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Typed event classification.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_TX_EVENT_TYPE
  {
   FTS_TRADE_TX_EVENT_NONE=0,
   FTS_TRADE_TX_EVENT_ORDER_ACCEPTED,
   FTS_TRADE_TX_EVENT_ORDER_REJECTED,
   FTS_TRADE_TX_EVENT_ORDER_CANCELLED,
   FTS_TRADE_TX_EVENT_ORDER_EXPIRED,
   FTS_TRADE_TX_EVENT_DEAL_EXECUTED,
   FTS_TRADE_TX_EVENT_POSITION_OPENED,
   FTS_TRADE_TX_EVENT_POSITION_PARTIALLY_CLOSED,
   FTS_TRADE_TX_EVENT_POSITION_CLOSED,
   FTS_TRADE_TX_EVENT_BREAK_EVEN_CONFIRMED,
   FTS_TRADE_TX_EVENT_TRAILING_STOP_CONFIRMED,
   FTS_TRADE_TX_EVENT_STOP_LOSS_MODIFIED,
   FTS_TRADE_TX_EVENT_TAKE_PROFIT_MODIFIED,
   FTS_TRADE_TX_EVENT_EXTERNAL_STOP_MODIFICATION,
   FTS_TRADE_TX_EVENT_EXTERNAL_TP_MODIFICATION,
   FTS_TRADE_TX_EVENT_MODIFICATION_REJECTED,
   FTS_TRADE_TX_EVENT_CLOSE_REJECTED,
   FTS_TRADE_TX_EVENT_CANCEL_REJECTED,
   FTS_TRADE_TX_EVENT_POSITION_UPDATED,
   FTS_TRADE_TX_EVENT_UNKNOWN_CONFIRMED
  };

//+------------------------------------------------------------------+
//| Router issue classification.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_TX_ROUTER_ISSUE
  {
   FTS_TRADE_TX_ROUTER_ISSUE_NONE=0,
   FTS_TRADE_TX_ROUTER_ISSUE_NOT_CONFIGURED,
   FTS_TRADE_TX_ROUTER_ISSUE_NOT_RUNNING,
   FTS_TRADE_TX_ROUTER_ISSUE_INVALID_POLICY,
   FTS_TRADE_TX_ROUTER_ISSUE_INVALID_TIME,
   FTS_TRADE_TX_ROUTER_ISSUE_SYMBOL_UNRESOLVED,
   FTS_TRADE_TX_ROUTER_ISSUE_HISTORY_UNAVAILABLE,
   FTS_TRADE_TX_ROUTER_ISSUE_POSITION_LOOKUP_FAILED,
   FTS_TRADE_TX_ROUTER_ISSUE_OWNERSHIP_UNCONFIRMED,
   FTS_TRADE_TX_ROUTER_ISSUE_DUPLICATE_SUPPRESSED,
   FTS_TRADE_TX_ROUTER_ISSUE_CLASSIFICATION_FAILED,
   FTS_TRADE_TX_ROUTER_ISSUE_CACHE_ALLOCATION_FAILED,
   FTS_TRADE_TX_ROUTER_ISSUE_EXPLICIT_INVALIDATION,
   FTS_TRADE_TX_ROUTER_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| Action provenance for SL/TP modification correlation.            |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_TX_ACTION_KIND
  {
   FTS_TRADE_TX_ACTION_NONE=0,
   FTS_TRADE_TX_ACTION_BREAK_EVEN,
   FTS_TRADE_TX_ACTION_TRAILING_STOP,
   FTS_TRADE_TX_ACTION_STOP_LOSS,
   FTS_TRADE_TX_ACTION_TAKE_PROFIT,
   FTS_TRADE_TX_ACTION_PARTIAL_CLOSE,
   FTS_TRADE_TX_ACTION_FULL_CLOSE,
   FTS_TRADE_TX_ACTION_CANCEL_ORDER
  };

//+------------------------------------------------------------------+
//| Primary downstream owner.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_TX_ROUTE_TARGET
  {
   FTS_TRADE_TX_ROUTE_NONE=0,
   FTS_TRADE_TX_ROUTE_EXECUTION,
   FTS_TRADE_TX_ROUTE_POSITION_REGISTRATION,
   FTS_TRADE_TX_ROUTE_PARTIAL_CLOSE,
   FTS_TRADE_TX_ROUTE_BREAK_EVEN,
   FTS_TRADE_TX_ROUTE_TRAILING_STOP,
   FTS_TRADE_TX_ROUTE_STOP_MODIFICATION,
   FTS_TRADE_TX_ROUTE_FINAL_CLOSURE,
   FTS_TRADE_TX_ROUTE_RECOVERY
  };

string FTSTradeTxEventToString(const ENUM_FTS_TRADE_TX_EVENT_TYPE value)
  {
   switch(value)
     {
      case FTS_TRADE_TX_EVENT_NONE:                      return("NONE");
      case FTS_TRADE_TX_EVENT_ORDER_ACCEPTED:            return("ORDER_ACCEPTED");
      case FTS_TRADE_TX_EVENT_ORDER_REJECTED:            return("ORDER_REJECTED");
      case FTS_TRADE_TX_EVENT_ORDER_CANCELLED:           return("ORDER_CANCELLED");
      case FTS_TRADE_TX_EVENT_ORDER_EXPIRED:             return("ORDER_EXPIRED");
      case FTS_TRADE_TX_EVENT_DEAL_EXECUTED:              return("DEAL_EXECUTED");
      case FTS_TRADE_TX_EVENT_POSITION_OPENED:            return("POSITION_OPENED");
      case FTS_TRADE_TX_EVENT_POSITION_PARTIALLY_CLOSED:  return("POSITION_PARTIALLY_CLOSED");
      case FTS_TRADE_TX_EVENT_POSITION_CLOSED:            return("POSITION_CLOSED");
      case FTS_TRADE_TX_EVENT_BREAK_EVEN_CONFIRMED:       return("BREAK_EVEN_CONFIRMED");
      case FTS_TRADE_TX_EVENT_TRAILING_STOP_CONFIRMED:    return("TRAILING_STOP_CONFIRMED");
      case FTS_TRADE_TX_EVENT_STOP_LOSS_MODIFIED:         return("STOP_LOSS_MODIFIED");
      case FTS_TRADE_TX_EVENT_TAKE_PROFIT_MODIFIED:       return("TAKE_PROFIT_MODIFIED");
      case FTS_TRADE_TX_EVENT_EXTERNAL_STOP_MODIFICATION:return("EXTERNAL_STOP_MODIFICATION");
      case FTS_TRADE_TX_EVENT_EXTERNAL_TP_MODIFICATION:  return("EXTERNAL_TP_MODIFICATION");
      case FTS_TRADE_TX_EVENT_MODIFICATION_REJECTED:      return("MODIFICATION_REJECTED");
      case FTS_TRADE_TX_EVENT_CLOSE_REJECTED:             return("CLOSE_REJECTED");
      case FTS_TRADE_TX_EVENT_CANCEL_REJECTED:            return("CANCEL_REJECTED");
      case FTS_TRADE_TX_EVENT_POSITION_UPDATED:           return("POSITION_UPDATED");
      case FTS_TRADE_TX_EVENT_UNKNOWN_CONFIRMED:          return("UNKNOWN_CONFIRMED");
     }
   return("UNKNOWN");
  }

string FTSTradeTxRouterIssueToString(const ENUM_FTS_TRADE_TX_ROUTER_ISSUE value)
  {
   switch(value)
     {
      case FTS_TRADE_TX_ROUTER_ISSUE_NONE:                    return("NONE");
      case FTS_TRADE_TX_ROUTER_ISSUE_NOT_CONFIGURED:          return("NOT_CONFIGURED");
      case FTS_TRADE_TX_ROUTER_ISSUE_NOT_RUNNING:             return("NOT_RUNNING");
      case FTS_TRADE_TX_ROUTER_ISSUE_INVALID_POLICY:          return("INVALID_POLICY");
      case FTS_TRADE_TX_ROUTER_ISSUE_INVALID_TIME:            return("INVALID_TIME");
      case FTS_TRADE_TX_ROUTER_ISSUE_SYMBOL_UNRESOLVED:       return("SYMBOL_UNRESOLVED");
      case FTS_TRADE_TX_ROUTER_ISSUE_HISTORY_UNAVAILABLE:     return("HISTORY_UNAVAILABLE");
      case FTS_TRADE_TX_ROUTER_ISSUE_POSITION_LOOKUP_FAILED:  return("POSITION_LOOKUP_FAILED");
      case FTS_TRADE_TX_ROUTER_ISSUE_OWNERSHIP_UNCONFIRMED:   return("OWNERSHIP_UNCONFIRMED");
      case FTS_TRADE_TX_ROUTER_ISSUE_DUPLICATE_SUPPRESSED:    return("DUPLICATE_SUPPRESSED");
      case FTS_TRADE_TX_ROUTER_ISSUE_CLASSIFICATION_FAILED:   return("CLASSIFICATION_FAILED");
      case FTS_TRADE_TX_ROUTER_ISSUE_CACHE_ALLOCATION_FAILED: return("CACHE_ALLOCATION_FAILED");
      case FTS_TRADE_TX_ROUTER_ISSUE_EXPLICIT_INVALIDATION:   return("EXPLICIT_INVALIDATION");
      case FTS_TRADE_TX_ROUTER_ISSUE_INTERNAL_FAILURE:        return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

string FTSTradeTxRouteToString(const ENUM_FTS_TRADE_TX_ROUTE_TARGET value)
  {
   switch(value)
     {
      case FTS_TRADE_TX_ROUTE_NONE:                  return("NONE");
      case FTS_TRADE_TX_ROUTE_EXECUTION:             return("EXECUTION");
      case FTS_TRADE_TX_ROUTE_POSITION_REGISTRATION: return("POSITION_REGISTRATION");
      case FTS_TRADE_TX_ROUTE_PARTIAL_CLOSE:         return("PARTIAL_CLOSE");
      case FTS_TRADE_TX_ROUTE_BREAK_EVEN:            return("BREAK_EVEN");
      case FTS_TRADE_TX_ROUTE_TRAILING_STOP:         return("TRAILING_STOP");
      case FTS_TRADE_TX_ROUTE_STOP_MODIFICATION:     return("STOP_MODIFICATION");
      case FTS_TRADE_TX_ROUTE_FINAL_CLOSURE:         return("FINAL_CLOSURE");
      case FTS_TRADE_TX_ROUTE_RECOVERY:              return("RECOVERY");
     }
   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Router configuration.                                            |
//+------------------------------------------------------------------+
struct SFTSTradeTransactionPolicy
  {
   ulong strategy_magic_number;
   int processed_cache_capacity;
   uint maximum_event_age_seconds;
   double volume_tolerance;
   double price_tolerance;

   bool require_strategy_ownership;
   bool require_deal_history;
   bool require_order_history;
   bool enrich_position_state;
   bool suppress_duplicates;
   bool classify_external_mutations;
   bool fail_closed_on_unresolved_identity;
   bool valid;

   void Reset()
     {
      strategy_magic_number=0;
      processed_cache_capacity=FTS_TX_ROUTER_DEFAULT_CACHE;
      maximum_event_age_seconds=120;
      volume_tolerance=FTS_TX_ROUTER_VOLUME_EPSILON;
      price_tolerance=FTS_TX_ROUTER_PRICE_EPSILON;
      require_strategy_ownership=true;
      require_deal_history=true;
      require_order_history=false;
      enrich_position_state=true;
      suppress_duplicates=true;
      classify_external_mutations=true;
      fail_closed_on_unresolved_identity=true;
      valid=false;
     }

   void SetDefaults(const ulong magic_number)
     {
      Reset();
      strategy_magic_number=magic_number;
      valid=true;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Trade-transaction policy is not marked valid.";
         return(false);
        }

      if(strategy_magic_number==0 ||
         processed_cache_capacity<16 ||
         processed_cache_capacity>8192 ||
         maximum_event_age_seconds==0 ||
         volume_tolerance<0.0 ||
         price_tolerance<0.0)
        {
         validation_error="Trade-transaction policy values are invalid.";
         return(false);
        }

      if(!require_strategy_ownership ||
         !require_deal_history ||
         !enrich_position_state ||
         !suppress_duplicates ||
         !classify_external_mutations ||
         !fail_closed_on_unresolved_identity)
        {
         validation_error="Trade-transaction policy weakens mandatory controls.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Pending action correlation record.                               |
//+------------------------------------------------------------------+
struct SFTSTradeTransactionActionCorrelation
  {
   ulong action_id;
   ulong request_id;
   ulong order_ticket;
   ulong position_ticket;
   ulong position_identifier;
   string symbol;
   ENUM_FTS_TRADE_TX_ACTION_KIND action_kind;
   double requested_stop_loss;
   double requested_take_profit;
   double requested_volume;
   datetime request_time;
   bool active;
   bool valid;

   void Reset()
     {
      action_id=0;
      request_id=0;
      order_ticket=0;
      position_ticket=0;
      position_identifier=0;
      symbol="";
      action_kind=FTS_TRADE_TX_ACTION_NONE;
      requested_stop_loss=0.0;
      requested_take_profit=0.0;
      requested_volume=0.0;
      request_time=0;
      active=false;
      valid=false;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || !active || action_id==0 ||
         action_kind==FTS_TRADE_TX_ACTION_NONE ||
         StringLen(symbol)==0 || request_time<=0)
        {
         validation_error="Transaction action correlation is invalid.";
         return(false);
        }

      if(position_ticket==0 && order_ticket==0 && request_id==0)
        {
         validation_error="Transaction action correlation has no broker identity.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Canonical transaction identity.                                  |
//+------------------------------------------------------------------+
struct SFTSTradeTransactionIdentity
  {
   ulong sequence_number;
   ulong request_id;
   ulong order_ticket;
   ulong deal_ticket;
   ulong position_ticket;
   ulong position_identifier;
   ENUM_TRADE_TRANSACTION_TYPE transaction_type;
   datetime event_time;
   string fingerprint;
   bool valid;

   void Reset()
     {
      sequence_number=0;
      request_id=0;
      order_ticket=0;
      deal_ticket=0;
      position_ticket=0;
      position_identifier=0;
      transaction_type=TRADE_TRANSACTION_REQUEST;
      event_time=0;
      fingerprint="";
      valid=false;
     }
  };

//+------------------------------------------------------------------+
//| Enriched broker evidence.                                        |
//+------------------------------------------------------------------+
struct SFTSTradeTransactionEvidence
  {
   string symbol;
   ulong magic_number;

   ENUM_ORDER_TYPE order_type;
   ENUM_ORDER_STATE order_state;
   ENUM_DEAL_TYPE deal_type;
   ENUM_DEAL_ENTRY deal_entry;
   ENUM_DEAL_REASON deal_reason;

   double transaction_volume;
   double transaction_price;
   double requested_volume;
   double requested_price;
   double requested_stop_loss;
   double requested_take_profit;
   double result_volume;
   double result_price;

   double deal_profit;
   double deal_commission;
   double deal_swap;
   double deal_fee;

   bool order_history_selected;
   bool deal_history_selected;
   bool position_selected;
   bool position_exists;

   double position_volume;
   double position_open_price;
   double position_current_price;
   double position_stop_loss;
   double position_take_profit;
   long position_type;
   long position_magic;

   uint broker_retcode;
   uint broker_external_retcode;
   string broker_comment;

   bool ownership_confirmed;
   bool action_correlated;
   ulong correlated_action_id;
   ENUM_FTS_TRADE_TX_ACTION_KIND correlated_action_kind;

   datetime callback_time;
   datetime broker_event_time;
   bool valid;

   void Reset()
     {
      symbol="";
      magic_number=0;
      order_type=ORDER_TYPE_BUY;
      order_state=ORDER_STATE_STARTED;
      deal_type=DEAL_TYPE_BUY;
      deal_entry=DEAL_ENTRY_IN;
      deal_reason=DEAL_REASON_CLIENT;
      transaction_volume=0.0;
      transaction_price=0.0;
      requested_volume=0.0;
      requested_price=0.0;
      requested_stop_loss=0.0;
      requested_take_profit=0.0;
      result_volume=0.0;
      result_price=0.0;
      deal_profit=0.0;
      deal_commission=0.0;
      deal_swap=0.0;
      deal_fee=0.0;
      order_history_selected=false;
      deal_history_selected=false;
      position_selected=false;
      position_exists=false;
      position_volume=0.0;
      position_open_price=0.0;
      position_current_price=0.0;
      position_stop_loss=0.0;
      position_take_profit=0.0;
      position_type=-1;
      position_magic=0;
      broker_retcode=0;
      broker_external_retcode=0;
      broker_comment="";
      ownership_confirmed=false;
      action_correlated=false;
      correlated_action_id=0;
      correlated_action_kind=FTS_TRADE_TX_ACTION_NONE;
      callback_time=0;
      broker_event_time=0;
      valid=false;
     }
  };

//+------------------------------------------------------------------+
//| Immutable classified event.                                      |
//+------------------------------------------------------------------+
struct SFTSTradeTransactionEvent
  {
   int schema_version;
   SFTSTradeTransactionIdentity identity;
   SFTSTradeTransactionEvidence evidence;

   ENUM_FTS_TRADE_TX_EVENT_TYPE event_type;
   ENUM_FTS_TRADE_TX_ROUTE_TARGET primary_route;

   bool authoritative;
   bool duplicate_suppressed;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool recovery_required;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_TX_ROUTER_SCHEMA_VERSION;
      identity.Reset();
      evidence.Reset();
      event_type=FTS_TRADE_TX_EVENT_NONE;
      primary_route=FTS_TRADE_TX_ROUTE_NONE;
      authoritative=false;
      duplicate_suppressed=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      recovery_required=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Routing result.                                                  |
//+------------------------------------------------------------------+
struct SFTSTradeTransactionRoutingResult
  {
   int schema_version;
   ulong operation_id;
   ulong runtime_id;
   ENUM_FTS_TRADE_TX_ROUTER_STATE state;
   ENUM_FTS_TRADE_TX_ROUTER_ISSUE issue;
   datetime operation_time;

   bool accepted;
   bool event_published;
   bool duplicate_suppressed;
   bool recovery_required;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;

   string message;
   string error_message;

   SFTSTradeTransactionEvent event;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_TX_ROUTER_SCHEMA_VERSION;
      operation_id=0;
      runtime_id=0;
      state=FTS_TRADE_TX_ROUTER_STATE_CREATED;
      issue=FTS_TRADE_TX_ROUTER_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      event_published=false;
      duplicate_suppressed=false;
      recovery_required=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      valid=false;
      message="";
      error_message="";
      event.Reset();
      operation_result.Reset();
     }

   bool HasAuthoritativeEvent() const
     {
      return(valid && accepted && event_published &&
             !duplicate_suppressed && event.authoritative &&
             event.valid && !broker_operation_performed &&
             !trading_authority_enabled);
     }
  };

//+------------------------------------------------------------------+
//| Authoritative router.                                            |
//+------------------------------------------------------------------+
class CFTSTradeTransactionAuthoritativeRouter
  {
private:
   SFTSTradeTransactionPolicy m_policy;
   ENUM_FTS_TRADE_TX_ROUTER_STATE m_state;

   ulong m_runtime_id;
   ulong m_next_operation_id;
   ulong m_next_sequence_number;
   ulong m_processed_count;
   ulong m_suppressed_count;

   string m_processed_fingerprints[];
   SFTSTradeTransactionActionCorrelation m_correlations[];

   bool m_configured;
   bool m_running;
   bool m_invalidated;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0) m_next_operation_id=1;
      const ulong value=m_next_operation_id++;
      if(m_next_operation_id==0) m_next_operation_id=1;
      return(value);
     }

   ulong NextSequenceNumber()
     {
      if(m_next_sequence_number==0) m_next_sequence_number=1;
      const ulong value=m_next_sequence_number++;
      if(m_next_sequence_number==0) m_next_sequence_number=1;
      return(value);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_TRADE_TX_ROUTER_ISSUE issue,
                       const datetime operation_time,
                       const string message,
                       SFTSOperationResult &operation_result,
                       string &error_message)
     {
      operation_result.Reset();
      error_message="";
      string local_error="";

      if(success)
        {
         const bool built=FTSBuildCoreCommittedResult(
            operation_id,m_runtime_id,0,m_runtime_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,0,message,operation_result,local_error);
         if(!built) error_message=local_error;
         return(built);
        }

      const bool built=FTSBuildSafetyRejectionResult(
         operation_id,m_runtime_id,0,m_runtime_id,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         operation_time,0,(int)issue,
         "trade_transaction_router",
         message,operation_result,local_error);

      if(!built) error_message=local_error;
      return(built);
     }

   bool Reject(const datetime operation_time,
               const ENUM_FTS_TRADE_TX_ROUTER_ISSUE issue,
               const string message,
               SFTSTradeTransactionRoutingResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_TRADE_TX_ROUTER_STATE_REJECTED;

      result.operation_id=NextOperationId();
      result.runtime_id=(m_runtime_id==0 ? 1 : m_runtime_id);
      result.state=FTS_TRADE_TX_ROUTER_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time>0 ? operation_time : TimeLocal());
      result.message=message;
      result.error_message=FTSTradeTxRouterIssueToString(issue);
      result.recovery_required=
         issue==FTS_TRADE_TX_ROUTER_ISSUE_OWNERSHIP_UNCONFIRMED ||
         issue==FTS_TRADE_TX_ROUTER_ISSUE_CLASSIFICATION_FAILED;

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool RetcodeAccepted(const uint retcode) const
     {
      return(retcode==TRADE_RETCODE_DONE ||
             retcode==TRADE_RETCODE_DONE_PARTIAL ||
             retcode==TRADE_RETCODE_PLACED ||
             retcode==TRADE_RETCODE_NO_CHANGES);
     }

   bool RetcodeRejected(const uint retcode) const
     {
      if(retcode==0)
         return(false);
      return(!RetcodeAccepted(retcode));
     }

   bool IsClosingDeal(const ENUM_DEAL_ENTRY entry) const
     {
      return(entry==DEAL_ENTRY_OUT || entry==DEAL_ENTRY_OUT_BY);
     }

   bool IsOpeningDeal(const ENUM_DEAL_ENTRY entry) const
     {
      return(entry==DEAL_ENTRY_IN || entry==DEAL_ENTRY_INOUT);
     }

   bool IsOrderTerminalCancelled(const ENUM_ORDER_STATE state) const
     {
      return(state==ORDER_STATE_CANCELED ||
             state==ORDER_STATE_REJECTED);
     }

   bool IsOrderExpired(const ENUM_ORDER_STATE state) const
     {
      return(state==ORDER_STATE_EXPIRED);
     }

   string ResolveSymbol(const MqlTradeTransaction &transaction,
                        const MqlTradeRequest &request) const
     {
      if(StringLen(transaction.symbol)>0)
         return(transaction.symbol);
      if(StringLen(request.symbol)>0)
         return(request.symbol);

      if(transaction.deal>0 && HistoryDealSelect(transaction.deal))
        {
         const string deal_symbol=
            HistoryDealGetString(transaction.deal,DEAL_SYMBOL);
         if(StringLen(deal_symbol)>0)
            return(deal_symbol);
        }

      if(transaction.order>0 && HistoryOrderSelect(transaction.order))
        {
         const string order_symbol=
            HistoryOrderGetString(transaction.order,ORDER_SYMBOL);
         if(StringLen(order_symbol)>0)
            return(order_symbol);
        }

      return("");
     }

   ulong ResolvePositionIdentifier(const ulong position_ticket,
                                   const ulong deal_ticket) const
     {
      if(position_ticket>0 && PositionSelectByTicket(position_ticket))
         return((ulong)PositionGetInteger(POSITION_IDENTIFIER));

      if(deal_ticket>0 && HistoryDealSelect(deal_ticket))
         return((ulong)HistoryDealGetInteger(
            deal_ticket,DEAL_POSITION_ID));

      return(0);
     }

   bool SelectPositionByIdentity(const ulong position_ticket,
                                 const ulong position_identifier,
                                 const string symbol)
     {
      if(position_ticket>0 && PositionSelectByTicket(position_ticket))
         return(true);

      const int count=PositionsTotal();
      for(int index=0;index<count;index++)
        {
         const ulong ticket=PositionGetTicket(index);
         if(ticket==0 || !PositionSelectByTicket(ticket))
            continue;

         const ulong identifier=
            (ulong)PositionGetInteger(POSITION_IDENTIFIER);
         const string position_symbol=
            PositionGetString(POSITION_SYMBOL);

         if(position_identifier>0 && identifier==position_identifier)
            return(true);

         if(position_ticket==0 && position_identifier==0 &&
            StringLen(symbol)>0 && position_symbol==symbol &&
            (ulong)PositionGetInteger(POSITION_MAGIC)==
            m_policy.strategy_magic_number)
            return(true);
        }

      return(false);
     }

   int FindCorrelation(const ulong request_id,
                       const ulong order_ticket,
                       const ulong position_ticket,
                       const ulong position_identifier,
                       const string symbol) const
     {
      for(int index=ArraySize(m_correlations)-1;index>=0;index--)
        {
         if(!m_correlations[index].valid ||
            !m_correlations[index].active)
            continue;

         if(request_id>0 &&
            m_correlations[index].request_id==request_id)
            return(index);

         if(order_ticket>0 &&
            m_correlations[index].order_ticket==order_ticket)
            return(index);

         if(position_ticket>0 &&
            m_correlations[index].position_ticket==position_ticket)
            return(index);

         if(position_identifier>0 &&
            m_correlations[index].position_identifier==
            position_identifier)
            return(index);

         if(StringLen(symbol)>0 &&
            m_correlations[index].symbol==symbol &&
            m_correlations[index].position_ticket==0 &&
            m_correlations[index].order_ticket==0)
            return(index);
        }

      return(-1);
     }

   string BuildFingerprint(
      const MqlTradeTransaction &transaction,
      const MqlTradeResult &trade_result,
      const string symbol,
      const ulong position_identifier,
      const datetime event_time) const
     {
      return(StringFormat(
         "%d|%I64u|%I64u|%I64u|%I64u|%I64u|%s|%.8f|%.10f|%I64d",
         (int)transaction.type,
         transaction.order,
         transaction.deal,
         transaction.position,
         position_identifier,
         (ulong)trade_result.request_id,
         symbol,
         transaction.volume,
         transaction.price,
         (long)event_time));
     }

   bool FingerprintProcessed(const string fingerprint) const
     {
      for(int index=0;index<ArraySize(m_processed_fingerprints);index++)
         if(m_processed_fingerprints[index]==fingerprint)
            return(true);
      return(false);
     }

   bool RememberFingerprint(const string fingerprint)
     {
      int size=ArraySize(m_processed_fingerprints);

      if(size<m_policy.processed_cache_capacity)
        {
         const int new_size=size+1;
         if(ArrayResize(m_processed_fingerprints,new_size)!=new_size)
            return(false);
         m_processed_fingerprints[new_size-1]=fingerprint;
         return(true);
        }

      for(int index=1;index<size;index++)
         m_processed_fingerprints[index-1]=
            m_processed_fingerprints[index];

      m_processed_fingerprints[size-1]=fingerprint;
      return(true);
     }

   bool EnrichEvidence(const MqlTradeTransaction &transaction,
                       const MqlTradeRequest &request,
                       const MqlTradeResult &trade_result,
                       const string symbol,
                       const ulong position_identifier,
                       const datetime callback_time,
                       SFTSTradeTransactionEvidence &evidence,
                       string &error_message)
     {
      evidence.Reset();
      error_message="";

      evidence.symbol=symbol;
      evidence.transaction_volume=transaction.volume;
      evidence.transaction_price=transaction.price;
      evidence.requested_volume=request.volume;
      evidence.requested_price=request.price;
      evidence.requested_stop_loss=request.sl;
      evidence.requested_take_profit=request.tp;
      evidence.result_volume=trade_result.volume;
      evidence.result_price=trade_result.price;
      evidence.broker_retcode=trade_result.retcode;
      evidence.broker_external_retcode=trade_result.retcode_external;
      evidence.broker_comment=trade_result.comment;
      evidence.callback_time=callback_time;
      evidence.broker_event_time=callback_time;
      evidence.order_type=transaction.order_type;
      evidence.order_state=transaction.order_state;
      evidence.deal_type=transaction.deal_type;

      if(transaction.order>0)
        {
         evidence.order_history_selected=HistoryOrderSelect(transaction.order);

         if(evidence.order_history_selected)
           {
            evidence.order_type=(ENUM_ORDER_TYPE)HistoryOrderGetInteger(
               transaction.order,ORDER_TYPE);
            evidence.order_state=(ENUM_ORDER_STATE)HistoryOrderGetInteger(
               transaction.order,ORDER_STATE);
            evidence.magic_number=(ulong)HistoryOrderGetInteger(
               transaction.order,ORDER_MAGIC);

            const long setup_msc=HistoryOrderGetInteger(
               transaction.order,ORDER_TIME_SETUP_MSC);
            if(setup_msc>0)
               evidence.broker_event_time=(datetime)(setup_msc/1000);
           }
        }

      if(transaction.deal>0)
        {
         evidence.deal_history_selected=HistoryDealSelect(transaction.deal);

         if(!evidence.deal_history_selected &&
            m_policy.require_deal_history)
           {
            error_message="Deal ticket is unavailable in broker history.";
            return(false);
           }

         if(evidence.deal_history_selected)
           {
            evidence.deal_type=(ENUM_DEAL_TYPE)HistoryDealGetInteger(
               transaction.deal,DEAL_TYPE);
            evidence.deal_entry=(ENUM_DEAL_ENTRY)HistoryDealGetInteger(
               transaction.deal,DEAL_ENTRY);
            evidence.deal_reason=(ENUM_DEAL_REASON)HistoryDealGetInteger(
               transaction.deal,DEAL_REASON);
            evidence.magic_number=(ulong)HistoryDealGetInteger(
               transaction.deal,DEAL_MAGIC);
            evidence.deal_profit=HistoryDealGetDouble(
               transaction.deal,DEAL_PROFIT);
            evidence.deal_commission=HistoryDealGetDouble(
               transaction.deal,DEAL_COMMISSION);
            evidence.deal_swap=HistoryDealGetDouble(
               transaction.deal,DEAL_SWAP);
            evidence.deal_fee=HistoryDealGetDouble(
               transaction.deal,DEAL_FEE);

            const long deal_msc=HistoryDealGetInteger(
               transaction.deal,DEAL_TIME_MSC);
            if(deal_msc>0)
               evidence.broker_event_time=(datetime)(deal_msc/1000);
           }
        }

      if(m_policy.enrich_position_state)
        {
         evidence.position_selected=SelectPositionByIdentity(
            transaction.position,
            position_identifier,
            symbol);
         evidence.position_exists=evidence.position_selected;

         if(evidence.position_selected)
           {
            evidence.position_volume=PositionGetDouble(POSITION_VOLUME);
            evidence.position_open_price=PositionGetDouble(POSITION_PRICE_OPEN);
            evidence.position_current_price=PositionGetDouble(POSITION_PRICE_CURRENT);
            evidence.position_stop_loss=PositionGetDouble(POSITION_SL);
            evidence.position_take_profit=PositionGetDouble(POSITION_TP);
            evidence.position_type=PositionGetInteger(POSITION_TYPE);
            evidence.position_magic=PositionGetInteger(POSITION_MAGIC);
           }
        }

      const ulong request_magic=(ulong)request.magic;
      evidence.ownership_confirmed=
         evidence.magic_number==m_policy.strategy_magic_number ||
         (ulong)evidence.position_magic==m_policy.strategy_magic_number ||
         request_magic==m_policy.strategy_magic_number;

      const int correlation_index=FindCorrelation(
         (ulong)trade_result.request_id,
         transaction.order,
         transaction.position,
         position_identifier,
         symbol);

      if(correlation_index>=0)
        {
         evidence.action_correlated=true;
         evidence.correlated_action_id=
            m_correlations[correlation_index].action_id;
         evidence.correlated_action_kind=
            m_correlations[correlation_index].action_kind;
         evidence.ownership_confirmed=true;
        }

      evidence.valid=true;
      return(true);
     }

   ENUM_FTS_TRADE_TX_ROUTE_TARGET RouteForEvent(
      const ENUM_FTS_TRADE_TX_EVENT_TYPE event_type) const
     {
      switch(event_type)
        {
         case FTS_TRADE_TX_EVENT_ORDER_ACCEPTED:
         case FTS_TRADE_TX_EVENT_ORDER_REJECTED:
         case FTS_TRADE_TX_EVENT_ORDER_CANCELLED:
         case FTS_TRADE_TX_EVENT_ORDER_EXPIRED:
         case FTS_TRADE_TX_EVENT_DEAL_EXECUTED:
         case FTS_TRADE_TX_EVENT_MODIFICATION_REJECTED:
         case FTS_TRADE_TX_EVENT_CLOSE_REJECTED:
         case FTS_TRADE_TX_EVENT_CANCEL_REJECTED:
            return(FTS_TRADE_TX_ROUTE_EXECUTION);

         case FTS_TRADE_TX_EVENT_POSITION_OPENED:
            return(FTS_TRADE_TX_ROUTE_POSITION_REGISTRATION);

         case FTS_TRADE_TX_EVENT_POSITION_PARTIALLY_CLOSED:
            return(FTS_TRADE_TX_ROUTE_PARTIAL_CLOSE);

         case FTS_TRADE_TX_EVENT_BREAK_EVEN_CONFIRMED:
            return(FTS_TRADE_TX_ROUTE_BREAK_EVEN);

         case FTS_TRADE_TX_EVENT_TRAILING_STOP_CONFIRMED:
            return(FTS_TRADE_TX_ROUTE_TRAILING_STOP);

         case FTS_TRADE_TX_EVENT_STOP_LOSS_MODIFIED:
         case FTS_TRADE_TX_EVENT_TAKE_PROFIT_MODIFIED:
            return(FTS_TRADE_TX_ROUTE_STOP_MODIFICATION);

         case FTS_TRADE_TX_EVENT_POSITION_CLOSED:
            return(FTS_TRADE_TX_ROUTE_FINAL_CLOSURE);

         case FTS_TRADE_TX_EVENT_EXTERNAL_STOP_MODIFICATION:
         case FTS_TRADE_TX_EVENT_EXTERNAL_TP_MODIFICATION:
         case FTS_TRADE_TX_EVENT_POSITION_UPDATED:
         case FTS_TRADE_TX_EVENT_UNKNOWN_CONFIRMED:
            return(FTS_TRADE_TX_ROUTE_RECOVERY);

         default:
            return(FTS_TRADE_TX_ROUTE_NONE);
        }
     }

   ENUM_FTS_TRADE_TX_EVENT_TYPE Classify(
      const MqlTradeTransaction &transaction,
      const MqlTradeRequest &request,
      const MqlTradeResult &trade_result,
      const SFTSTradeTransactionEvidence &evidence) const
     {
      if(transaction.type==TRADE_TRANSACTION_REQUEST)
        {
         if(RetcodeRejected(trade_result.retcode))
           {
            if(request.action==TRADE_ACTION_SLTP)
               return(FTS_TRADE_TX_EVENT_MODIFICATION_REJECTED);

            if(request.action==TRADE_ACTION_REMOVE)
               return(FTS_TRADE_TX_EVENT_CANCEL_REJECTED);

            if(request.action==TRADE_ACTION_DEAL &&
               request.position>0)
               return(FTS_TRADE_TX_EVENT_CLOSE_REJECTED);

            return(FTS_TRADE_TX_EVENT_ORDER_REJECTED);
           }

         if(RetcodeAccepted(trade_result.retcode))
            return(FTS_TRADE_TX_EVENT_ORDER_ACCEPTED);
        }

      if(transaction.type==TRADE_TRANSACTION_ORDER_ADD)
         return(FTS_TRADE_TX_EVENT_ORDER_ACCEPTED);

      if(transaction.type==TRADE_TRANSACTION_ORDER_DELETE ||
         transaction.type==TRADE_TRANSACTION_HISTORY_ADD)
        {
         if(IsOrderExpired(evidence.order_state))
            return(FTS_TRADE_TX_EVENT_ORDER_EXPIRED);

         if(IsOrderTerminalCancelled(evidence.order_state))
            return(FTS_TRADE_TX_EVENT_ORDER_CANCELLED);
        }

      if(transaction.type==TRADE_TRANSACTION_DEAL_ADD)
        {
         if(IsOpeningDeal(evidence.deal_entry))
           {
            if(evidence.position_exists &&
               evidence.position_volume>m_policy.volume_tolerance)
               return(FTS_TRADE_TX_EVENT_POSITION_OPENED);

            return(FTS_TRADE_TX_EVENT_DEAL_EXECUTED);
           }

         if(IsClosingDeal(evidence.deal_entry))
           {
            if(evidence.position_exists &&
               evidence.position_volume>m_policy.volume_tolerance)
               return(FTS_TRADE_TX_EVENT_POSITION_PARTIALLY_CLOSED);

            return(FTS_TRADE_TX_EVENT_POSITION_CLOSED);
           }

         return(FTS_TRADE_TX_EVENT_DEAL_EXECUTED);
        }

      if(transaction.type==TRADE_TRANSACTION_POSITION)
        {
         if(evidence.action_correlated)
           {
            switch(evidence.correlated_action_kind)
              {
               case FTS_TRADE_TX_ACTION_BREAK_EVEN:
                  return(FTS_TRADE_TX_EVENT_BREAK_EVEN_CONFIRMED);
               case FTS_TRADE_TX_ACTION_TRAILING_STOP:
                  return(FTS_TRADE_TX_EVENT_TRAILING_STOP_CONFIRMED);
               case FTS_TRADE_TX_ACTION_STOP_LOSS:
                  return(FTS_TRADE_TX_EVENT_STOP_LOSS_MODIFIED);
               case FTS_TRADE_TX_ACTION_TAKE_PROFIT:
                  return(FTS_TRADE_TX_EVENT_TAKE_PROFIT_MODIFIED);
               case FTS_TRADE_TX_ACTION_PARTIAL_CLOSE:
                  if(evidence.position_exists &&
                     evidence.position_volume>m_policy.volume_tolerance)
                     return(FTS_TRADE_TX_EVENT_POSITION_PARTIALLY_CLOSED);
                  return(FTS_TRADE_TX_EVENT_POSITION_CLOSED);
               case FTS_TRADE_TX_ACTION_FULL_CLOSE:
                  if(!evidence.position_exists ||
                     evidence.position_volume<=m_policy.volume_tolerance)
                     return(FTS_TRADE_TX_EVENT_POSITION_CLOSED);
                  return(FTS_TRADE_TX_EVENT_POSITION_UPDATED);
               default:
                  break;
              }
           }

         if(m_policy.classify_external_mutations)
           {
            if(transaction.price_sl>0.0)
               return(FTS_TRADE_TX_EVENT_EXTERNAL_STOP_MODIFICATION);

            if(transaction.price_tp>0.0)
               return(FTS_TRADE_TX_EVENT_EXTERNAL_TP_MODIFICATION);
           }

         return(FTS_TRADE_TX_EVENT_POSITION_UPDATED);
        }

      if(transaction.type==TRADE_TRANSACTION_ORDER_UPDATE ||
         transaction.type==TRADE_TRANSACTION_HISTORY_UPDATE ||
         transaction.type==TRADE_TRANSACTION_DEAL_UPDATE)
         return(FTS_TRADE_TX_EVENT_UNKNOWN_CONFIRMED);

      return(FTS_TRADE_TX_EVENT_NONE);
     }

public:
   CFTSTradeTransactionAuthoritativeRouter()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_state=FTS_TRADE_TX_ROUTER_STATE_CREATED;
      m_runtime_id=0;
      m_next_operation_id=1;
      m_next_sequence_number=1;
      m_processed_count=0;
      m_suppressed_count=0;
      ArrayResize(m_processed_fingerprints,0);
      ArrayResize(m_correlations,0);
      m_configured=false;
      m_running=false;
      m_invalidated=false;
     }

   bool Configure(const SFTSTradeTransactionPolicy &policy,
                  string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_TRADE_TX_ROUTER_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      m_policy=policy;
      ArrayResize(m_processed_fingerprints,0);
      ArrayResize(m_correlations,0);
      m_configured=true;
      m_running=false;
      m_invalidated=false;
      m_state=FTS_TRADE_TX_ROUTER_STATE_CONFIGURED;
      return(true);
     }

   bool BeginRuntime(const ulong runtime_id,
                     const datetime start_time,
                     SFTSTradeTransactionRoutingResult &result,
                     string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(start_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_NOT_CONFIGURED,
                       "Trade-transaction router is not configured.",
                       result,error_message));

      if(runtime_id==0 || start_time<=0)
         return(Reject(start_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_INVALID_TIME,
                       "Trade-transaction runtime identity is invalid.",
                       result,error_message));

      m_runtime_id=runtime_id;
      m_running=true;
      m_invalidated=false;
      m_state=FTS_TRADE_TX_ROUTER_STATE_RUNNING;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.state=FTS_TRADE_TX_ROUTER_STATE_RUNNING;
      result.issue=FTS_TRADE_TX_ROUTER_ISSUE_NONE;
      result.operation_time=start_time;
      result.accepted=true;
      result.message="Trade-transaction authoritative router started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool RegisterActionCorrelation(
      const SFTSTradeTransactionActionCorrelation &correlation,
      string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!m_configured)
        {
         error_message="Trade-transaction router is not configured.";
         return(false);
        }

      if(!correlation.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      const int existing=FindCorrelation(
         correlation.request_id,
         correlation.order_ticket,
         correlation.position_ticket,
         correlation.position_identifier,
         correlation.symbol);

      if(existing>=0)
        {
         m_correlations[existing]=correlation;
         return(true);
        }

      const int size=ArraySize(m_correlations)+1;
      if(ArrayResize(m_correlations,size)!=size)
        {
         error_message="Unable to allocate action-correlation registry.";
         return(false);
        }

      m_correlations[size-1]=correlation;
      return(true);
     }

   bool RetireActionCorrelation(const ulong action_id,
                                string &error_message)
     {
      error_message="";

      if(action_id==0)
        {
         error_message="Action ID is invalid.";
         return(false);
        }

      for(int index=0;index<ArraySize(m_correlations);index++)
        {
         if(m_correlations[index].action_id==action_id)
           {
            m_correlations[index].active=false;
            return(true);
           }
        }

      error_message="Action correlation was not found.";
      return(false);
     }

   bool RouteTransaction(
      const MqlTradeTransaction &transaction,
      const MqlTradeRequest &request,
      const MqlTradeResult &trade_result,
      const datetime callback_time,
      SFTSTradeTransactionRoutingResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(callback_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_NOT_CONFIGURED,
                       "Trade-transaction router is not configured.",
                       result,error_message));

      if(!m_running || m_invalidated)
         return(Reject(callback_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_NOT_RUNNING,
                       "Trade-transaction router is not running.",
                       result,error_message));

      if(callback_time<=0)
         return(Reject(callback_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_INVALID_TIME,
                       "Trade-transaction callback time is invalid.",
                       result,error_message));

      const string symbol=ResolveSymbol(transaction,request);
      if(StringLen(symbol)==0)
         return(Reject(callback_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_SYMBOL_UNRESOLVED,
                       "Unable to resolve transaction symbol.",
                       result,error_message));

      const ulong position_identifier=ResolvePositionIdentifier(
         transaction.position,transaction.deal);

      SFTSTradeTransactionEvidence evidence;
      evidence.Reset();
      string evidence_error="";

      if(!EnrichEvidence(transaction,request,trade_result,
                         symbol,position_identifier,callback_time,
                         evidence,evidence_error))
         return(Reject(callback_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_HISTORY_UNAVAILABLE,
                       evidence_error,result,error_message));

      if(m_policy.require_strategy_ownership &&
         !evidence.ownership_confirmed)
        {
         if(transaction.type==TRADE_TRANSACTION_POSITION &&
            m_policy.classify_external_mutations)
           {
            // External position mutations are authoritative and must be
            // routed to Recovery even without FTS ownership correlation.
           }
         else
           {
            return(Reject(callback_time,
                          FTS_TRADE_TX_ROUTER_ISSUE_OWNERSHIP_UNCONFIRMED,
                          "Transaction ownership could not be confirmed.",
                          result,error_message));
           }
        }

      const datetime identity_time=
         evidence.broker_event_time>0 ?
         evidence.broker_event_time : callback_time;

      const string fingerprint=BuildFingerprint(
         transaction,trade_result,symbol,
         position_identifier,identity_time);

      if(m_policy.suppress_duplicates &&
         FingerprintProcessed(fingerprint))
        {
         m_suppressed_count++;

         result.operation_id=NextOperationId();
         result.runtime_id=m_runtime_id;
         result.state=FTS_TRADE_TX_ROUTER_STATE_RUNNING;
         result.issue=FTS_TRADE_TX_ROUTER_ISSUE_DUPLICATE_SUPPRESSED;
         result.operation_time=callback_time;
         result.accepted=true;
         result.event_published=false;
         result.duplicate_suppressed=true;
         result.message="Duplicate trade transaction suppressed.";
         result.event.duplicate_suppressed=true;
         result.event.identity.fingerprint=fingerprint;
         result.event.identity.valid=true;

         if(!BuildOperation(result.operation_id,true,result.issue,
                            callback_time,result.message,
                            result.operation_result,error_message))
            return(false);

         result.valid=true;
         return(true);
        }

      const ENUM_FTS_TRADE_TX_EVENT_TYPE event_type=
         Classify(transaction,request,trade_result,evidence);

      if(event_type==FTS_TRADE_TX_EVENT_NONE)
         return(Reject(callback_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_CLASSIFICATION_FAILED,
                       "Trade transaction could not be classified.",
                       result,error_message));

      if(!RememberFingerprint(fingerprint))
         return(Reject(callback_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_CACHE_ALLOCATION_FAILED,
                       "Unable to update processed-transaction cache.",
                       result,error_message));

      m_processed_count++;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.state=FTS_TRADE_TX_ROUTER_STATE_RUNNING;
      result.issue=FTS_TRADE_TX_ROUTER_ISSUE_NONE;
      result.operation_time=callback_time;
      result.accepted=true;
      result.event_published=true;
      result.duplicate_suppressed=false;

      result.event.Reset();
      result.event.identity.sequence_number=NextSequenceNumber();
      result.event.identity.request_id=(ulong)trade_result.request_id;
      result.event.identity.order_ticket=transaction.order;
      result.event.identity.deal_ticket=transaction.deal;
      result.event.identity.position_ticket=transaction.position;
      result.event.identity.position_identifier=position_identifier;
      result.event.identity.transaction_type=transaction.type;
      result.event.identity.event_time=identity_time;
      result.event.identity.fingerprint=fingerprint;
      result.event.identity.valid=true;

      result.event.evidence=evidence;
      result.event.event_type=event_type;
      result.event.primary_route=RouteForEvent(event_type);
      result.event.authoritative=true;
      result.event.duplicate_suppressed=false;
      result.event.broker_operation_performed=false;
      result.event.trading_authority_enabled=false;
      result.event.recovery_required=
         result.event.primary_route==FTS_TRADE_TX_ROUTE_RECOVERY;
      result.event.valid=true;
      result.event.message=StringFormat(
         "Transaction sequence %I64u classified as %s and routed to %s.",
         result.event.identity.sequence_number,
         FTSTradeTxEventToString(event_type),
         FTSTradeTxRouteToString(result.event.primary_route));

      result.recovery_required=result.event.recovery_required;
      result.message=result.event.message;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         callback_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool InvalidateRuntime(const ulong runtime_id,
                          const datetime invalidation_time,
                          const string reason,
                          SFTSTradeTransactionRoutingResult &result,
                          string &error_message)
     {
      result.Reset();
      error_message="";

      if(runtime_id==0 || runtime_id!=m_runtime_id)
         return(Reject(invalidation_time,
                       FTS_TRADE_TX_ROUTER_ISSUE_INVALID_TIME,
                       "Invalidation references another router runtime.",
                       result,error_message));

      m_invalidated=true;
      m_running=false;
      m_state=FTS_TRADE_TX_ROUTER_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.state=FTS_TRADE_TX_ROUTER_STATE_INVALIDATED;
      result.issue=FTS_TRADE_TX_ROUTER_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.recovery_required=true;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="Trade-transaction router runtime invalidated.";

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool IsRunning() const { return(m_running && !m_invalidated); }
   ulong LastSequenceNumber() const
     {
      return(m_next_sequence_number>1 ? m_next_sequence_number-1 : 0);
     }
   ulong ProcessedTransactionCount() const { return(m_processed_count); }
   ulong SuppressedTransactionCount() const { return(m_suppressed_count); }
   ENUM_FTS_TRADE_TX_ROUTER_STATE State() const { return(m_state); }
  };

#endif // FTS_TRADE_TRANSACTION_AUTHORITATIVE_ROUTER_MQH
