//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_OrphanTransactionHandlingCoordinator.mqh            |
//| Phase:   26 - System Integration                                 |
//| Purpose: Fail closed when an authoritative broker transaction     |
//|          cannot be matched to known execution, lifecycle,         |
//|          persistence, portfolio, or action provenance.            |
//| Safety:  No broker mutation and no gate-opening authority.        |
//+------------------------------------------------------------------+
#ifndef FTS_ORPHAN_TRANSACTION_HANDLING_COORDINATOR_MQH
#define FTS_ORPHAN_TRANSACTION_HANDLING_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_TradeTransactionAuthoritativeRouter.mqh>

#define FTS_ORPHAN_TX_SCHEMA_VERSION 26058
#define FTS_ORPHAN_TX_DEFAULT_CAPACITY 256
#define FTS_ORPHAN_TX_MAX_TEXT 256

//+------------------------------------------------------------------+
//| Coordinator lifecycle state.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORPHAN_TX_STATE
  {
   FTS_ORPHAN_TX_STATE_CREATED=0,
   FTS_ORPHAN_TX_STATE_CONFIGURED,
   FTS_ORPHAN_TX_STATE_RUNNING,
   FTS_ORPHAN_TX_STATE_BLOCKING,
   FTS_ORPHAN_TX_STATE_RESOLVED,
   FTS_ORPHAN_TX_STATE_INVALIDATED,
   FTS_ORPHAN_TX_STATE_REJECTED,
   FTS_ORPHAN_TX_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Typed issue classification.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORPHAN_TX_ISSUE
  {
   FTS_ORPHAN_TX_ISSUE_NONE=0,
   FTS_ORPHAN_TX_ISSUE_NOT_CONFIGURED,
   FTS_ORPHAN_TX_ISSUE_NOT_RUNNING,
   FTS_ORPHAN_TX_ISSUE_INVALID_POLICY,
   FTS_ORPHAN_TX_ISSUE_INVALID_EVENT,
   FTS_ORPHAN_TX_ISSUE_EVENT_NOT_UNEXPECTED,
   FTS_ORPHAN_TX_ISSUE_INVALID_OWNERSHIP_EVIDENCE,
   FTS_ORPHAN_TX_ISSUE_DUPLICATE_INCIDENT,
   FTS_ORPHAN_TX_ISSUE_INCIDENT_CAPACITY_EXCEEDED,
   FTS_ORPHAN_TX_ISSUE_INCIDENT_NOT_FOUND,
   FTS_ORPHAN_TX_ISSUE_INVALID_RESOLUTION,
   FTS_ORPHAN_TX_ISSUE_ALREADY_RESOLVED,
   FTS_ORPHAN_TX_ISSUE_UNRESOLVED_INCIDENTS,
   FTS_ORPHAN_TX_ISSUE_EXPLICIT_INVALIDATION,
   FTS_ORPHAN_TX_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| Orphan transaction classification.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORPHAN_TX_CLASS
  {
   FTS_ORPHAN_TX_CLASS_NONE=0,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_ORDER,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_DEAL,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_POSITION,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_PARTIAL_CLOSE,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_FINAL_CLOSE,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_STOP_MODIFICATION,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_TP_MODIFICATION,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_ORDER_CANCELLATION,
   FTS_ORPHAN_TX_CLASS_UNKNOWN_REJECTION,
   FTS_ORPHAN_TX_CLASS_OWNERSHIP_CONFLICT,
   FTS_ORPHAN_TX_CLASS_PERSISTENCE_MISSING,
   FTS_ORPHAN_TX_CLASS_LIFECYCLE_MISSING,
   FTS_ORPHAN_TX_CLASS_PORTFOLIO_MISSING,
   FTS_ORPHAN_TX_CLASS_EXECUTION_RECORD_MISSING,
   FTS_ORPHAN_TX_CLASS_DUPLICATE_UNVERIFIED,
   FTS_ORPHAN_TX_CLASS_OUT_OF_ORDER_TRANSACTION,
   FTS_ORPHAN_TX_CLASS_EXTERNAL_MANUAL_ACTIVITY,
   FTS_ORPHAN_TX_CLASS_BROKER_INTERVENTION
  };

//+------------------------------------------------------------------+
//| Explicit resolution outcome.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORPHAN_RESOLUTION
  {
   FTS_ORPHAN_RESOLUTION_UNRESOLVED=0,
   FTS_ORPHAN_RESOLUTION_MATCHED_TO_EXISTING_RECORD,
   FTS_ORPHAN_RESOLUTION_RECOVERED_FROM_PERSISTENCE,
   FTS_ORPHAN_RESOLUTION_REGISTERED_AS_EXTERNAL_POSITION,
   FTS_ORPHAN_RESOLUTION_CONFIRMED_NON_FTS_ACTIVITY,
   FTS_ORPHAN_RESOLUTION_BROKER_INTERVENTION_RECONCILED,
   FTS_ORPHAN_RESOLUTION_DUPLICATE_SUPPRESSED,
   FTS_ORPHAN_RESOLUTION_OPERATOR_ACKNOWLEDGED
  };

string FTSOrphanTxStateToString(const ENUM_FTS_ORPHAN_TX_STATE value)
  {
   switch(value)
     {
      case FTS_ORPHAN_TX_STATE_CREATED:     return("CREATED");
      case FTS_ORPHAN_TX_STATE_CONFIGURED:  return("CONFIGURED");
      case FTS_ORPHAN_TX_STATE_RUNNING:     return("RUNNING");
      case FTS_ORPHAN_TX_STATE_BLOCKING:    return("BLOCKING");
      case FTS_ORPHAN_TX_STATE_RESOLVED:    return("RESOLVED");
      case FTS_ORPHAN_TX_STATE_INVALIDATED: return("INVALIDATED");
      case FTS_ORPHAN_TX_STATE_REJECTED:    return("REJECTED");
      case FTS_ORPHAN_TX_STATE_FAILED:      return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSOrphanTxIssueToString(const ENUM_FTS_ORPHAN_TX_ISSUE value)
  {
   switch(value)
     {
      case FTS_ORPHAN_TX_ISSUE_NONE:                       return("NONE");
      case FTS_ORPHAN_TX_ISSUE_NOT_CONFIGURED:             return("NOT_CONFIGURED");
      case FTS_ORPHAN_TX_ISSUE_NOT_RUNNING:                return("NOT_RUNNING");
      case FTS_ORPHAN_TX_ISSUE_INVALID_POLICY:             return("INVALID_POLICY");
      case FTS_ORPHAN_TX_ISSUE_INVALID_EVENT:              return("INVALID_EVENT");
      case FTS_ORPHAN_TX_ISSUE_EVENT_NOT_UNEXPECTED:       return("EVENT_NOT_UNEXPECTED");
      case FTS_ORPHAN_TX_ISSUE_INVALID_OWNERSHIP_EVIDENCE: return("INVALID_OWNERSHIP_EVIDENCE");
      case FTS_ORPHAN_TX_ISSUE_DUPLICATE_INCIDENT:         return("DUPLICATE_INCIDENT");
      case FTS_ORPHAN_TX_ISSUE_INCIDENT_CAPACITY_EXCEEDED: return("INCIDENT_CAPACITY_EXCEEDED");
      case FTS_ORPHAN_TX_ISSUE_INCIDENT_NOT_FOUND:         return("INCIDENT_NOT_FOUND");
      case FTS_ORPHAN_TX_ISSUE_INVALID_RESOLUTION:         return("INVALID_RESOLUTION");
      case FTS_ORPHAN_TX_ISSUE_ALREADY_RESOLVED:           return("ALREADY_RESOLVED");
      case FTS_ORPHAN_TX_ISSUE_UNRESOLVED_INCIDENTS:       return("UNRESOLVED_INCIDENTS");
      case FTS_ORPHAN_TX_ISSUE_EXPLICIT_INVALIDATION:      return("EXPLICIT_INVALIDATION");
      case FTS_ORPHAN_TX_ISSUE_INTERNAL_FAILURE:           return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

string FTSOrphanTxClassToString(const ENUM_FTS_ORPHAN_TX_CLASS value)
  {
   switch(value)
     {
      case FTS_ORPHAN_TX_CLASS_NONE:                       return("NONE");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_ORDER:              return("UNKNOWN_ORDER");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_DEAL:               return("UNKNOWN_DEAL");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_POSITION:           return("UNKNOWN_POSITION");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_PARTIAL_CLOSE:      return("UNKNOWN_PARTIAL_CLOSE");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_FINAL_CLOSE:        return("UNKNOWN_FINAL_CLOSE");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_STOP_MODIFICATION:  return("UNKNOWN_STOP_MODIFICATION");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_TP_MODIFICATION:    return("UNKNOWN_TP_MODIFICATION");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_ORDER_CANCELLATION: return("UNKNOWN_ORDER_CANCELLATION");
      case FTS_ORPHAN_TX_CLASS_UNKNOWN_REJECTION:          return("UNKNOWN_REJECTION");
      case FTS_ORPHAN_TX_CLASS_OWNERSHIP_CONFLICT:         return("OWNERSHIP_CONFLICT");
      case FTS_ORPHAN_TX_CLASS_PERSISTENCE_MISSING:        return("PERSISTENCE_MISSING");
      case FTS_ORPHAN_TX_CLASS_LIFECYCLE_MISSING:          return("LIFECYCLE_MISSING");
      case FTS_ORPHAN_TX_CLASS_PORTFOLIO_MISSING:          return("PORTFOLIO_MISSING");
      case FTS_ORPHAN_TX_CLASS_EXECUTION_RECORD_MISSING:   return("EXECUTION_RECORD_MISSING");
      case FTS_ORPHAN_TX_CLASS_DUPLICATE_UNVERIFIED:       return("DUPLICATE_UNVERIFIED");
      case FTS_ORPHAN_TX_CLASS_OUT_OF_ORDER_TRANSACTION:   return("OUT_OF_ORDER_TRANSACTION");
      case FTS_ORPHAN_TX_CLASS_EXTERNAL_MANUAL_ACTIVITY:   return("EXTERNAL_MANUAL_ACTIVITY");
      case FTS_ORPHAN_TX_CLASS_BROKER_INTERVENTION:        return("BROKER_INTERVENTION");
     }
   return("UNKNOWN");
  }

string FTSOrphanResolutionToString(const ENUM_FTS_ORPHAN_RESOLUTION value)
  {
   switch(value)
     {
      case FTS_ORPHAN_RESOLUTION_UNRESOLVED:                    return("UNRESOLVED");
      case FTS_ORPHAN_RESOLUTION_MATCHED_TO_EXISTING_RECORD:     return("MATCHED_TO_EXISTING_RECORD");
      case FTS_ORPHAN_RESOLUTION_RECOVERED_FROM_PERSISTENCE:     return("RECOVERED_FROM_PERSISTENCE");
      case FTS_ORPHAN_RESOLUTION_REGISTERED_AS_EXTERNAL_POSITION:return("REGISTERED_AS_EXTERNAL_POSITION");
      case FTS_ORPHAN_RESOLUTION_CONFIRMED_NON_FTS_ACTIVITY:     return("CONFIRMED_NON_FTS_ACTIVITY");
      case FTS_ORPHAN_RESOLUTION_BROKER_INTERVENTION_RECONCILED: return("BROKER_INTERVENTION_RECONCILED");
      case FTS_ORPHAN_RESOLUTION_DUPLICATE_SUPPRESSED:           return("DUPLICATE_SUPPRESSED");
      case FTS_ORPHAN_RESOLUTION_OPERATOR_ACKNOWLEDGED:          return("OPERATOR_ACKNOWLEDGED");
     }
   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Policy.                                                          |
//+------------------------------------------------------------------+
struct SFTSOrphanTransactionPolicy
  {
   int maximum_incident_count;
   ulong strategy_magic_number;

   bool require_authoritative_router_event;
   bool require_fail_closed_block;
   bool require_recovery_request;
   bool require_portfolio_reconciliation;
   bool require_lifecycle_reconciliation;
   bool prohibit_synthetic_provenance;
   bool prohibit_broker_mutation;
   bool prohibit_gate_opening;
   bool retain_resolved_incidents;
   bool valid;

   void Reset()
     {
      maximum_incident_count=FTS_ORPHAN_TX_DEFAULT_CAPACITY;
      strategy_magic_number=0;
      require_authoritative_router_event=true;
      require_fail_closed_block=true;
      require_recovery_request=true;
      require_portfolio_reconciliation=true;
      require_lifecycle_reconciliation=true;
      prohibit_synthetic_provenance=true;
      prohibit_broker_mutation=true;
      prohibit_gate_opening=true;
      retain_resolved_incidents=true;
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
         validation_error="Orphan-transaction policy is not marked valid.";
         return(false);
        }

      if(maximum_incident_count<16 ||
         maximum_incident_count>4096 ||
         strategy_magic_number==0)
        {
         validation_error="Orphan-transaction policy numeric values are invalid.";
         return(false);
        }

      if(!require_authoritative_router_event ||
         !require_fail_closed_block ||
         !require_recovery_request ||
         !require_portfolio_reconciliation ||
         !require_lifecycle_reconciliation ||
         !prohibit_synthetic_provenance ||
         !prohibit_broker_mutation ||
         !prohibit_gate_opening ||
         !retain_resolved_incidents)
        {
         validation_error="Orphan-transaction policy weakens mandatory controls.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Bounded ownership search result supplied by the integration root. |
//+------------------------------------------------------------------+
struct SFTSOrphanOwnershipEvidence
  {
   ulong execution_intent_id;
   ulong approved_plan_id;
   ulong execution_record_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong persistence_record_id;
   ulong portfolio_position_id;
   ulong pending_action_id;

   bool execution_intent_found;
   bool approved_plan_found;
   bool execution_record_found;
   bool managed_position_found;
   bool lifecycle_found;
   bool persistence_found;
   bool portfolio_found;
   bool pending_action_found;

   bool magic_number_matches;
   bool order_ticket_matches;
   bool deal_ticket_matches;
   bool position_ticket_matches;
   bool position_identifier_matches;
   bool symbol_matches;

   bool external_activity_confirmed;
   bool broker_intervention_confirmed;
   bool duplicate_verified;
   bool search_complete;
   bool valid;

   string summary;
   string error_message;

   void Reset()
     {
      execution_intent_id=0;
      approved_plan_id=0;
      execution_record_id=0;
      managed_position_id=0;
      lifecycle_id=0;
      persistence_record_id=0;
      portfolio_position_id=0;
      pending_action_id=0;
      execution_intent_found=false;
      approved_plan_found=false;
      execution_record_found=false;
      managed_position_found=false;
      lifecycle_found=false;
      persistence_found=false;
      portfolio_found=false;
      pending_action_found=false;
      magic_number_matches=false;
      order_ticket_matches=false;
      deal_ticket_matches=false;
      position_ticket_matches=false;
      position_identifier_matches=false;
      symbol_matches=false;
      external_activity_confirmed=false;
      broker_intervention_confirmed=false;
      duplicate_verified=false;
      search_complete=false;
      valid=false;
      summary="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || !search_complete)
        {
         validation_error="Ownership search is incomplete or invalid.";
         return(false);
        }

      if(execution_intent_found && execution_intent_id==0)
        {
         validation_error="Execution intent was found without an ID.";
         return(false);
        }

      if(approved_plan_found && approved_plan_id==0)
        {
         validation_error="Approved plan was found without an ID.";
         return(false);
        }

      if(execution_record_found && execution_record_id==0)
        {
         validation_error="Execution record was found without an ID.";
         return(false);
        }

      if(managed_position_found && managed_position_id==0)
        {
         validation_error="Managed position was found without an ID.";
         return(false);
        }

      if(lifecycle_found && lifecycle_id==0)
        {
         validation_error="Lifecycle was found without an ID.";
         return(false);
        }

      if(persistence_found && persistence_record_id==0)
        {
         validation_error="Persistence record was found without an ID.";
         return(false);
        }

      if(portfolio_found && portfolio_position_id==0)
        {
         validation_error="Portfolio position was found without an ID.";
         return(false);
        }

      return(true);
     }

   bool HasCompleteKnownProvenance() const
     {
      return(valid && search_complete &&
             execution_record_found &&
             managed_position_found &&
             lifecycle_found &&
             persistence_found &&
             portfolio_found &&
             position_ticket_matches &&
             symbol_matches);
     }
  };

//+------------------------------------------------------------------+
//| Immutable incident.                                              |
//+------------------------------------------------------------------+
struct SFTSOrphanTransactionIncident
  {
   int schema_version;
   ulong incident_id;
   ulong runtime_id;
   ulong transaction_sequence;
   ulong request_id;
   ulong order_ticket;
   ulong deal_ticket;
   ulong position_ticket;
   ulong position_identifier;

   ENUM_TRADE_TRANSACTION_TYPE transaction_type;
   ENUM_FTS_TRADE_TX_EVENT_TYPE routed_event_type;
   ENUM_FTS_ORPHAN_TX_CLASS orphan_class;
   ENUM_FTS_ORPHAN_RESOLUTION resolution;

   datetime broker_event_time;
   datetime detected_time;
   datetime resolved_time;

   string symbol;
   ulong observed_magic_number;

   bool unresolved;
   bool trading_authority_blocked;
   bool entry_authority_blocked;
   bool execution_authority_blocked;
   bool recovery_required;
   bool portfolio_reconciliation_required;
   bool lifecycle_reconciliation_required;
   bool health_degraded;
   bool broker_operation_performed;
   bool synthetic_provenance_created;
   bool valid;

   SFTSTradeTransactionEvent transaction_event;
   SFTSOrphanOwnershipEvidence ownership;

   string fingerprint;
   string detection_message;
   string resolution_message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_ORPHAN_TX_SCHEMA_VERSION;
      incident_id=0;
      runtime_id=0;
      transaction_sequence=0;
      request_id=0;
      order_ticket=0;
      deal_ticket=0;
      position_ticket=0;
      position_identifier=0;
      transaction_type=TRADE_TRANSACTION_REQUEST;
      routed_event_type=FTS_TRADE_TX_EVENT_NONE;
      orphan_class=FTS_ORPHAN_TX_CLASS_NONE;
      resolution=FTS_ORPHAN_RESOLUTION_UNRESOLVED;
      broker_event_time=0;
      detected_time=0;
      resolved_time=0;
      symbol="";
      observed_magic_number=0;
      unresolved=true;
      trading_authority_blocked=true;
      entry_authority_blocked=true;
      execution_authority_blocked=true;
      recovery_required=true;
      portfolio_reconciliation_required=true;
      lifecycle_reconciliation_required=true;
      health_degraded=true;
      broker_operation_performed=false;
      synthetic_provenance_created=false;
      valid=false;
      transaction_event.Reset();
      ownership.Reset();
      fingerprint="";
      detection_message="";
      resolution_message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Orphan incident is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_ORPHAN_TX_SCHEMA_VERSION ||
         incident_id==0 || runtime_id==0 ||
         transaction_sequence==0 || detected_time<=0 ||
         StringLen(symbol)==0 || StringLen(fingerprint)==0 ||
         orphan_class==FTS_ORPHAN_TX_CLASS_NONE)
        {
         validation_error="Orphan incident identity is invalid.";
         return(false);
        }

      if(broker_operation_performed || synthetic_provenance_created)
        {
         validation_error="Orphan incident violated non-mutation controls.";
         return(false);
        }

      if(unresolved)
        {
         if(!trading_authority_blocked ||
            !entry_authority_blocked ||
            !execution_authority_blocked ||
            !recovery_required ||
            !portfolio_reconciliation_required ||
            !lifecycle_reconciliation_required ||
            !health_degraded ||
            resolution!=FTS_ORPHAN_RESOLUTION_UNRESOLVED)
           {
            validation_error="Unresolved incident is not fail closed.";
            return(false);
           }
        }
      else
        {
         if(resolution==FTS_ORPHAN_RESOLUTION_UNRESOLVED ||
            resolved_time<=0)
           {
            validation_error="Resolved incident lacks resolution evidence.";
            return(false);
           }
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Recovery request emitted for an unresolved incident.             |
//+------------------------------------------------------------------+
struct SFTSOrphanRecoveryRequest
  {
   ulong request_id;
   ulong runtime_id;
   ulong incident_id;
   ulong transaction_sequence;
   ulong order_ticket;
   ulong deal_ticket;
   ulong position_ticket;
   ulong position_identifier;
   datetime request_time;
   string symbol;
   ENUM_FTS_ORPHAN_TX_CLASS orphan_class;

   bool broker_inventory_refresh_required;
   bool execution_repository_scan_required;
   bool persistence_repository_scan_required;
   bool lifecycle_reconciliation_required;
   bool portfolio_reconciliation_required;
   bool trading_gate_must_remain_closed;
   bool valid;

   string reason;

   void Reset()
     {
      request_id=0;
      runtime_id=0;
      incident_id=0;
      transaction_sequence=0;
      order_ticket=0;
      deal_ticket=0;
      position_ticket=0;
      position_identifier=0;
      request_time=0;
      symbol="";
      orphan_class=FTS_ORPHAN_TX_CLASS_NONE;
      broker_inventory_refresh_required=true;
      execution_repository_scan_required=true;
      persistence_repository_scan_required=true;
      lifecycle_reconciliation_required=true;
      portfolio_reconciliation_required=true;
      trading_gate_must_remain_closed=true;
      valid=false;
      reason="";
     }
  };

//+------------------------------------------------------------------+
//| Explicit resolution receipt.                                     |
//+------------------------------------------------------------------+
struct SFTSOrphanResolutionReceipt
  {
   ulong resolution_id;
   ulong runtime_id;
   ulong incident_id;
   ulong recovery_cycle_id;
   ENUM_FTS_ORPHAN_RESOLUTION resolution;
   datetime resolution_time;

   ulong matched_execution_record_id;
   ulong matched_managed_position_id;
   ulong matched_lifecycle_id;
   ulong matched_persistence_record_id;
   ulong matched_portfolio_position_id;

   bool persistence_consistent;
   bool lifecycle_consistent;
   bool portfolio_consistent;
   bool broker_inventory_consistent;
   bool recovery_reconciliation_complete;
   bool gate_opening_authorized;
   bool valid;

   string resolver;
   string message;
   string error_message;

   void Reset()
     {
      resolution_id=0;
      runtime_id=0;
      incident_id=0;
      recovery_cycle_id=0;
      resolution=FTS_ORPHAN_RESOLUTION_UNRESOLVED;
      resolution_time=0;
      matched_execution_record_id=0;
      matched_managed_position_id=0;
      matched_lifecycle_id=0;
      matched_persistence_record_id=0;
      matched_portfolio_position_id=0;
      persistence_consistent=false;
      lifecycle_consistent=false;
      portfolio_consistent=false;
      broker_inventory_consistent=false;
      recovery_reconciliation_complete=false;
      gate_opening_authorized=false;
      valid=false;
      resolver="";
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || resolution_id==0 || runtime_id==0 ||
         incident_id==0 || recovery_cycle_id==0 ||
         resolution==FTS_ORPHAN_RESOLUTION_UNRESOLVED ||
         resolution_time<=0 || StringLen(resolver)==0)
        {
         validation_error="Orphan resolution receipt identity is invalid.";
         return(false);
        }

      if(!persistence_consistent ||
         !lifecycle_consistent ||
         !portfolio_consistent ||
         !broker_inventory_consistent ||
         !recovery_reconciliation_complete)
        {
         validation_error="Orphan resolution has incomplete reconciliation.";
         return(false);
        }

      if(gate_opening_authorized)
        {
         validation_error="Orphan handler cannot authorize gate opening.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Operation result.                                                |
//+------------------------------------------------------------------+
struct SFTSOrphanTransactionResult
  {
   int schema_version;
   ulong operation_id;
   ulong runtime_id;
   ENUM_FTS_ORPHAN_TX_STATE state;
   ENUM_FTS_ORPHAN_TX_ISSUE issue;
   datetime operation_time;

   bool accepted;
   bool incident_created;
   bool incident_resolved;
   bool trading_authority_blocked;
   bool recovery_required;
   bool broker_operation_performed;
   bool gate_opening_authorized;
   bool valid;

   string message;
   string error_message;

   SFTSOrphanTransactionIncident incident;
   SFTSOrphanRecoveryRequest recovery_request;
   SFTSOrphanResolutionReceipt resolution_receipt;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_ORPHAN_TX_SCHEMA_VERSION;
      operation_id=0;
      runtime_id=0;
      state=FTS_ORPHAN_TX_STATE_CREATED;
      issue=FTS_ORPHAN_TX_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      incident_created=false;
      incident_resolved=false;
      trading_authority_blocked=true;
      recovery_required=true;
      broker_operation_performed=false;
      gate_opening_authorized=false;
      valid=false;
      message="";
      error_message="";
      incident.Reset();
      recovery_request.Reset();
      resolution_receipt.Reset();
      operation_result.Reset();
     }
  };

//+------------------------------------------------------------------+
//| Coordinator.                                                     |
//+------------------------------------------------------------------+
class CFTSOrphanTransactionHandlingCoordinator
  {
private:
   SFTSOrphanTransactionPolicy m_policy;
   ENUM_FTS_ORPHAN_TX_STATE m_state;

   ulong m_runtime_id;
   ulong m_next_operation_id;
   ulong m_next_incident_id;
   ulong m_next_recovery_request_id;
   ulong m_next_resolution_id;

   SFTSOrphanTransactionIncident m_incidents[];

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

   ulong NextIncidentId()
     {
      if(m_next_incident_id==0) m_next_incident_id=1;
      const ulong value=m_next_incident_id++;
      if(m_next_incident_id==0) m_next_incident_id=1;
      return(value);
     }

   ulong NextRecoveryRequestId()
     {
      if(m_next_recovery_request_id==0) m_next_recovery_request_id=1;
      const ulong value=m_next_recovery_request_id++;
      if(m_next_recovery_request_id==0) m_next_recovery_request_id=1;
      return(value);
     }

   ulong NextResolutionId()
     {
      if(m_next_resolution_id==0) m_next_resolution_id=1;
      const ulong value=m_next_resolution_id++;
      if(m_next_resolution_id==0) m_next_resolution_id=1;
      return(value);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_ORPHAN_TX_ISSUE issue,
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
         "orphan_transaction_handling",
         message,operation_result,local_error);

      if(!built) error_message=local_error;
      return(built);
     }

   bool Reject(const datetime operation_time,
               const ENUM_FTS_ORPHAN_TX_ISSUE issue,
               const string message,
               SFTSOrphanTransactionResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_ORPHAN_TX_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.runtime_id=(m_runtime_id==0 ? 1 : m_runtime_id);
      result.state=FTS_ORPHAN_TX_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time>0 ? operation_time : TimeLocal());
      result.message=message;
      result.error_message=FTSOrphanTxIssueToString(issue);
      result.trading_authority_blocked=true;
      result.recovery_required=true;
      result.broker_operation_performed=false;
      result.gate_opening_authorized=false;

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   string BuildIncidentFingerprint(
      const SFTSTradeTransactionEvent &event) const
     {
      return(StringFormat(
         "%I64u|%d|%I64u|%I64u|%I64u|%I64u|%I64d",
         event.identity.sequence_number,
         (int)event.identity.transaction_type,
         event.identity.order_ticket,
         event.identity.deal_ticket,
         event.identity.position_ticket,
         event.identity.position_identifier,
         (long)event.identity.event_time));
     }

   int FindIncidentByFingerprint(const string fingerprint) const
     {
      for(int index=0;index<ArraySize(m_incidents);index++)
         if(m_incidents[index].fingerprint==fingerprint)
            return(index);
      return(-1);
     }

   int FindIncidentById(const ulong incident_id) const
     {
      for(int index=0;index<ArraySize(m_incidents);index++)
         if(m_incidents[index].incident_id==incident_id)
            return(index);
      return(-1);
     }

   ENUM_FTS_ORPHAN_TX_CLASS Classify(
      const SFTSTradeTransactionEvent &event,
      const SFTSOrphanOwnershipEvidence &ownership) const
     {
      if(ownership.duplicate_verified)
         return(FTS_ORPHAN_TX_CLASS_DUPLICATE_UNVERIFIED);

      if(ownership.broker_intervention_confirmed)
         return(FTS_ORPHAN_TX_CLASS_BROKER_INTERVENTION);

      if(ownership.external_activity_confirmed ||
         (!ownership.magic_number_matches &&
          event.evidence.magic_number!=m_policy.strategy_magic_number))
         return(FTS_ORPHAN_TX_CLASS_EXTERNAL_MANUAL_ACTIVITY);

      if(ownership.execution_record_found &&
         !ownership.lifecycle_found)
         return(FTS_ORPHAN_TX_CLASS_LIFECYCLE_MISSING);

      if(ownership.execution_record_found &&
         !ownership.persistence_found)
         return(FTS_ORPHAN_TX_CLASS_PERSISTENCE_MISSING);

      if(ownership.lifecycle_found &&
         !ownership.portfolio_found)
         return(FTS_ORPHAN_TX_CLASS_PORTFOLIO_MISSING);

      if((ownership.execution_intent_found ||
          ownership.approved_plan_found ||
          ownership.magic_number_matches) &&
         !ownership.execution_record_found)
         return(FTS_ORPHAN_TX_CLASS_EXECUTION_RECORD_MISSING);

      switch(event.event_type)
        {
         case FTS_TRADE_TX_EVENT_ORDER_ACCEPTED:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_ORDER);

         case FTS_TRADE_TX_EVENT_ORDER_REJECTED:
         case FTS_TRADE_TX_EVENT_MODIFICATION_REJECTED:
         case FTS_TRADE_TX_EVENT_CLOSE_REJECTED:
         case FTS_TRADE_TX_EVENT_CANCEL_REJECTED:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_REJECTION);

         case FTS_TRADE_TX_EVENT_ORDER_CANCELLED:
         case FTS_TRADE_TX_EVENT_ORDER_EXPIRED:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_ORDER_CANCELLATION);

         case FTS_TRADE_TX_EVENT_DEAL_EXECUTED:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_DEAL);

         case FTS_TRADE_TX_EVENT_POSITION_OPENED:
         case FTS_TRADE_TX_EVENT_POSITION_UPDATED:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_POSITION);

         case FTS_TRADE_TX_EVENT_POSITION_PARTIALLY_CLOSED:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_PARTIAL_CLOSE);

         case FTS_TRADE_TX_EVENT_POSITION_CLOSED:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_FINAL_CLOSE);

         case FTS_TRADE_TX_EVENT_BREAK_EVEN_CONFIRMED:
         case FTS_TRADE_TX_EVENT_TRAILING_STOP_CONFIRMED:
         case FTS_TRADE_TX_EVENT_STOP_LOSS_MODIFIED:
         case FTS_TRADE_TX_EVENT_EXTERNAL_STOP_MODIFICATION:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_STOP_MODIFICATION);

         case FTS_TRADE_TX_EVENT_TAKE_PROFIT_MODIFIED:
         case FTS_TRADE_TX_EVENT_EXTERNAL_TP_MODIFICATION:
            return(FTS_ORPHAN_TX_CLASS_UNKNOWN_TP_MODIFICATION);

         case FTS_TRADE_TX_EVENT_UNKNOWN_CONFIRMED:
            return(FTS_ORPHAN_TX_CLASS_OUT_OF_ORDER_TRANSACTION);

         default:
            return(FTS_ORPHAN_TX_CLASS_OWNERSHIP_CONFLICT);
        }
     }

   bool AppendIncident(const SFTSOrphanTransactionIncident &incident,
                       string &error_message)
     {
      error_message="";
      const int current_size=ArraySize(m_incidents);

      if(current_size>=m_policy.maximum_incident_count)
        {
         error_message="Orphan incident capacity has been reached.";
         return(false);
        }

      const int new_size=current_size+1;
      if(ArrayResize(m_incidents,new_size)!=new_size)
        {
         error_message="Unable to allocate orphan incident registry.";
         return(false);
        }

      m_incidents[new_size-1]=incident;
      return(true);
     }

public:
   CFTSOrphanTransactionHandlingCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_state=FTS_ORPHAN_TX_STATE_CREATED;
      m_runtime_id=0;
      m_next_operation_id=1;
      m_next_incident_id=1;
      m_next_recovery_request_id=1;
      m_next_resolution_id=1;
      ArrayResize(m_incidents,0);
      m_configured=false;
      m_running=false;
      m_invalidated=false;
     }

   bool Configure(const SFTSOrphanTransactionPolicy &policy,
                  string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_ORPHAN_TX_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      m_policy=policy;
      ArrayResize(m_incidents,0);
      m_configured=true;
      m_running=false;
      m_invalidated=false;
      m_state=FTS_ORPHAN_TX_STATE_CONFIGURED;
      return(true);
     }

   bool BeginRuntime(const ulong runtime_id,
                     const datetime start_time,
                     SFTSOrphanTransactionResult &result,
                     string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(start_time,
                       FTS_ORPHAN_TX_ISSUE_NOT_CONFIGURED,
                       "Orphan transaction coordinator is not configured.",
                       result,error_message));

      if(runtime_id==0 || start_time<=0)
         return(Reject(start_time,
                       FTS_ORPHAN_TX_ISSUE_INVALID_POLICY,
                       "Orphan transaction runtime identity is invalid.",
                       result,error_message));

      m_runtime_id=runtime_id;
      m_running=true;
      m_invalidated=false;
      m_state=FTS_ORPHAN_TX_STATE_RUNNING;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.state=FTS_ORPHAN_TX_STATE_RUNNING;
      result.issue=FTS_ORPHAN_TX_ISSUE_NONE;
      result.operation_time=start_time;
      result.accepted=true;
      result.trading_authority_blocked=
         HasUnresolvedIncidents();
      result.recovery_required=
         HasUnresolvedIncidents();
      result.message="Orphan transaction handling runtime started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool HandleUnexpectedTransaction(
      const SFTSTradeTransactionRoutingResult &routing_result,
      const SFTSOrphanOwnershipEvidence &ownership,
      const datetime detection_time,
      SFTSOrphanTransactionResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(detection_time,
                       FTS_ORPHAN_TX_ISSUE_NOT_CONFIGURED,
                       "Orphan transaction coordinator is not configured.",
                       result,error_message));

      if(!m_running || m_invalidated)
         return(Reject(detection_time,
                       FTS_ORPHAN_TX_ISSUE_NOT_RUNNING,
                       "Orphan transaction coordinator is not running.",
                       result,error_message));

      if(!routing_result.valid ||
         !routing_result.event.valid ||
         !routing_result.event.authoritative ||
         routing_result.event.identity.sequence_number==0)
         return(Reject(detection_time,
                       FTS_ORPHAN_TX_ISSUE_INVALID_EVENT,
                       "Routing result does not contain an authoritative event.",
                       result,error_message));

      string validation_error="";
      if(!ownership.Validate(validation_error))
         return(Reject(detection_time,
                       FTS_ORPHAN_TX_ISSUE_INVALID_OWNERSHIP_EVIDENCE,
                       validation_error,result,error_message));

      if(ownership.HasCompleteKnownProvenance() &&
         routing_result.event.primary_route!=FTS_TRADE_TX_ROUTE_RECOVERY)
         return(Reject(detection_time,
                       FTS_ORPHAN_TX_ISSUE_EVENT_NOT_UNEXPECTED,
                       "Transaction has complete known provenance and normal routing.",
                       result,error_message));

      const string fingerprint=
         BuildIncidentFingerprint(routing_result.event);

      const int duplicate_index=FindIncidentByFingerprint(fingerprint);
      if(duplicate_index>=0)
        {
         result.operation_id=NextOperationId();
         result.runtime_id=m_runtime_id;
         result.state=FTS_ORPHAN_TX_STATE_BLOCKING;
         result.issue=FTS_ORPHAN_TX_ISSUE_DUPLICATE_INCIDENT;
         result.operation_time=detection_time;
         result.accepted=true;
         result.incident_created=false;
         result.incident_resolved=
            !m_incidents[duplicate_index].unresolved;
         result.trading_authority_blocked=
            HasUnresolvedIncidents();
         result.recovery_required=
            HasUnresolvedIncidents();
         result.incident=m_incidents[duplicate_index];
         result.message="Duplicate orphan incident suppressed.";

         if(!BuildOperation(result.operation_id,true,result.issue,
                            detection_time,result.message,
                            result.operation_result,error_message))
            return(false);

         result.valid=true;
         return(true);
        }

      SFTSOrphanTransactionIncident incident;
      incident.Reset();
      incident.incident_id=NextIncidentId();
      incident.runtime_id=m_runtime_id;
      incident.transaction_sequence=
         routing_result.event.identity.sequence_number;
      incident.request_id=
         routing_result.event.identity.request_id;
      incident.order_ticket=
         routing_result.event.identity.order_ticket;
      incident.deal_ticket=
         routing_result.event.identity.deal_ticket;
      incident.position_ticket=
         routing_result.event.identity.position_ticket;
      incident.position_identifier=
         routing_result.event.identity.position_identifier;
      incident.transaction_type=
         routing_result.event.identity.transaction_type;
      incident.routed_event_type=
         routing_result.event.event_type;
      incident.orphan_class=
         Classify(routing_result.event,ownership);
      incident.resolution=
         FTS_ORPHAN_RESOLUTION_UNRESOLVED;
      incident.broker_event_time=
         routing_result.event.identity.event_time;
      incident.detected_time=detection_time;
      incident.symbol=routing_result.event.evidence.symbol;
      incident.observed_magic_number=
         routing_result.event.evidence.magic_number;
      incident.unresolved=true;
      incident.trading_authority_blocked=true;
      incident.entry_authority_blocked=true;
      incident.execution_authority_blocked=true;
      incident.recovery_required=true;
      incident.portfolio_reconciliation_required=true;
      incident.lifecycle_reconciliation_required=true;
      incident.health_degraded=true;
      incident.broker_operation_performed=false;
      incident.synthetic_provenance_created=false;
      incident.transaction_event=routing_result.event;
      incident.ownership=ownership;
      incident.fingerprint=fingerprint;
      incident.detection_message=StringFormat(
         "Unexpected transaction classified as %s; Recovery required.",
         FTSOrphanTxClassToString(incident.orphan_class));
      incident.valid=true;

      if(!incident.Validate(validation_error))
         return(Reject(detection_time,
                       FTS_ORPHAN_TX_ISSUE_INTERNAL_FAILURE,
                       "Built orphan incident is invalid: "+validation_error,
                       result,error_message));

      if(!AppendIncident(incident,validation_error))
         return(Reject(detection_time,
                       FTS_ORPHAN_TX_ISSUE_INCIDENT_CAPACITY_EXCEEDED,
                       validation_error,result,error_message));

      SFTSOrphanRecoveryRequest recovery_request;
      recovery_request.Reset();
      recovery_request.request_id=NextRecoveryRequestId();
      recovery_request.runtime_id=m_runtime_id;
      recovery_request.incident_id=incident.incident_id;
      recovery_request.transaction_sequence=
         incident.transaction_sequence;
      recovery_request.order_ticket=incident.order_ticket;
      recovery_request.deal_ticket=incident.deal_ticket;
      recovery_request.position_ticket=incident.position_ticket;
      recovery_request.position_identifier=
         incident.position_identifier;
      recovery_request.request_time=detection_time;
      recovery_request.symbol=incident.symbol;
      recovery_request.orphan_class=incident.orphan_class;
      recovery_request.broker_inventory_refresh_required=true;
      recovery_request.execution_repository_scan_required=true;
      recovery_request.persistence_repository_scan_required=true;
      recovery_request.lifecycle_reconciliation_required=true;
      recovery_request.portfolio_reconciliation_required=true;
      recovery_request.trading_gate_must_remain_closed=true;
      recovery_request.valid=true;
      recovery_request.reason=incident.detection_message;

      m_state=FTS_ORPHAN_TX_STATE_BLOCKING;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.state=FTS_ORPHAN_TX_STATE_BLOCKING;
      result.issue=FTS_ORPHAN_TX_ISSUE_NONE;
      result.operation_time=detection_time;
      result.accepted=true;
      result.incident_created=true;
      result.incident_resolved=false;
      result.trading_authority_blocked=true;
      result.recovery_required=true;
      result.broker_operation_performed=false;
      result.gate_opening_authorized=false;
      result.incident=incident;
      result.recovery_request=recovery_request;
      result.message=incident.detection_message;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         detection_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool RegisterResolution(
      const SFTSOrphanResolutionReceipt &resolution_receipt,
      SFTSOrphanTransactionResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(resolution_receipt.resolution_time,
                       FTS_ORPHAN_TX_ISSUE_NOT_CONFIGURED,
                       "Orphan transaction coordinator is not configured.",
                       result,error_message));

      if(!m_running || m_invalidated)
         return(Reject(resolution_receipt.resolution_time,
                       FTS_ORPHAN_TX_ISSUE_NOT_RUNNING,
                       "Orphan transaction coordinator is not running.",
                       result,error_message));

      string validation_error="";
      if(!resolution_receipt.Validate(validation_error))
         return(Reject(resolution_receipt.resolution_time,
                       FTS_ORPHAN_TX_ISSUE_INVALID_RESOLUTION,
                       validation_error,result,error_message));

      const int incident_index=
         FindIncidentById(resolution_receipt.incident_id);

      if(incident_index<0)
         return(Reject(resolution_receipt.resolution_time,
                       FTS_ORPHAN_TX_ISSUE_INCIDENT_NOT_FOUND,
                       "Orphan incident was not found.",
                       result,error_message));

      if(!m_incidents[incident_index].unresolved)
         return(Reject(resolution_receipt.resolution_time,
                       FTS_ORPHAN_TX_ISSUE_ALREADY_RESOLVED,
                       "Orphan incident was already resolved.",
                       result,error_message));

      m_incidents[incident_index].unresolved=false;
      m_incidents[incident_index].resolution=
         resolution_receipt.resolution;
      m_incidents[incident_index].resolved_time=
         resolution_receipt.resolution_time;
      m_incidents[incident_index].resolution_message=
         resolution_receipt.message;
      m_incidents[incident_index].recovery_required=false;
      m_incidents[incident_index].portfolio_reconciliation_required=false;
      m_incidents[incident_index].lifecycle_reconciliation_required=false;
      m_incidents[incident_index].health_degraded=false;

      const bool unresolved_remaining=HasUnresolvedIncidents();
      m_incidents[incident_index].trading_authority_blocked=
         unresolved_remaining;
      m_incidents[incident_index].entry_authority_blocked=
         unresolved_remaining;
      m_incidents[incident_index].execution_authority_blocked=
         unresolved_remaining;

      if(!m_incidents[incident_index].Validate(validation_error))
         return(Reject(resolution_receipt.resolution_time,
                       FTS_ORPHAN_TX_ISSUE_INTERNAL_FAILURE,
                       "Resolved incident failed validation: "+validation_error,
                       result,error_message));

      m_state=unresolved_remaining ?
         FTS_ORPHAN_TX_STATE_BLOCKING :
         FTS_ORPHAN_TX_STATE_RESOLVED;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.state=m_state;
      result.issue=FTS_ORPHAN_TX_ISSUE_NONE;
      result.operation_time=resolution_receipt.resolution_time;
      result.accepted=true;
      result.incident_created=false;
      result.incident_resolved=true;
      result.trading_authority_blocked=unresolved_remaining;
      result.recovery_required=unresolved_remaining;
      result.broker_operation_performed=false;
      result.gate_opening_authorized=false;
      result.incident=m_incidents[incident_index];
      result.resolution_receipt=resolution_receipt;
      result.message=unresolved_remaining ?
         "Orphan incident resolved; other incidents remain blocking." :
         "All orphan incidents resolved; gate recommit remains external.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         result.operation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool GetIncident(const ulong incident_id,
                    SFTSOrphanTransactionIncident &incident,
                    string &error_message) const
     {
      incident.Reset();
      error_message="";

      const int index=FindIncidentById(incident_id);
      if(index<0)
        {
         error_message="Orphan incident was not found.";
         return(false);
        }

      incident=m_incidents[index];
      return(true);
     }

   bool InvalidateRuntime(const ulong runtime_id,
                          const datetime invalidation_time,
                          const string reason,
                          SFTSOrphanTransactionResult &result,
                          string &error_message)
     {
      result.Reset();
      error_message="";

      if(runtime_id==0 || runtime_id!=m_runtime_id)
         return(Reject(invalidation_time,
                       FTS_ORPHAN_TX_ISSUE_INVALID_POLICY,
                       "Invalidation references another orphan runtime.",
                       result,error_message));

      m_invalidated=true;
      m_running=false;
      m_state=FTS_ORPHAN_TX_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.state=FTS_ORPHAN_TX_STATE_INVALIDATED;
      result.issue=FTS_ORPHAN_TX_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.trading_authority_blocked=true;
      result.recovery_required=true;
      result.broker_operation_performed=false;
      result.gate_opening_authorized=false;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="Orphan transaction runtime invalidated.";

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool IsRunning() const { return(m_running && !m_invalidated); }

   int IncidentCount() const
     {
      return(ArraySize(m_incidents));
     }

   int UnresolvedIncidentCount() const
     {
      int count=0;
      for(int index=0;index<ArraySize(m_incidents);index++)
         if(m_incidents[index].unresolved)
            count++;
      return(count);
     }

   bool HasUnresolvedIncidents() const
     {
      return(UnresolvedIncidentCount()>0);
     }

   bool TradingAuthorityBlocked() const
     {
      return(HasUnresolvedIncidents() || m_invalidated);
     }

   ENUM_FTS_ORPHAN_TX_STATE State() const
     {
      return(m_state);
     }
  };

#endif // FTS_ORPHAN_TRANSACTION_HANDLING_COORDINATOR_MQH
