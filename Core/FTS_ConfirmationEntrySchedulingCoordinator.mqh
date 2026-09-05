//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ConfirmationEntrySchedulingCoordinator.mqh          |
//| Phase:   26 - System Integration                                 |
//| Part:    6H-A - Confirmation and Entry Scheduling                |
//| Purpose: Single-use closed-bar permits for Confirmation/Entry.   |
//| Safety:  Scheduling only; no Risk approval or broker operation.  |
//+------------------------------------------------------------------+
#ifndef FTS_CONFIRMATION_ENTRY_SCHEDULING_COORDINATOR_MQH
#define FTS_CONFIRMATION_ENTRY_SCHEDULING_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>

#define FTS_SCHEDULER_VERSION                  "1.00"
#define FTS_SCHEDULER_MAX_PERMITS              256
#define FTS_SCHEDULER_DEFAULT_TTL_SECONDS      300
#define FTS_SCHEDULER_MAX_TTL_SECONDS        86400

//+------------------------------------------------------------------+
//| Coordinator lifecycle.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_SCHEDULER_STATE
  {
   FTS_SCHEDULER_UNCONFIGURED=0,
   FTS_SCHEDULER_CONFIGURED,
   FTS_SCHEDULER_INITIALIZED,
   FTS_SCHEDULER_RUNNING,
   FTS_SCHEDULER_STOPPED,
   FTS_SCHEDULER_FAILED,
   FTS_SCHEDULER_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Permit lifecycle.                                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_SCHEDULE_PERMIT_STATE
  {
   FTS_SCHEDULE_PERMIT_NONE=0,
   FTS_SCHEDULE_PERMIT_ISSUED,
   FTS_SCHEDULE_PERMIT_RESERVED,
   FTS_SCHEDULE_PERMIT_CONSUMED,
   FTS_SCHEDULE_PERMIT_REJECTED,
   FTS_SCHEDULE_PERMIT_EXPIRED,
   FTS_SCHEDULE_PERMIT_FAILED
  };

//+------------------------------------------------------------------+
//| Scheduler decision.                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_SCHEDULE_DECISION
  {
   FTS_SCHEDULE_DECISION_NONE=0,
   FTS_SCHEDULE_DECISION_PERMIT_ISSUED,
   FTS_SCHEDULE_DECISION_NO_ACTION,
   FTS_SCHEDULE_DECISION_REJECTED,
   FTS_SCHEDULE_DECISION_DUPLICATE,
   FTS_SCHEDULE_DECISION_EXPIRED
  };

//+------------------------------------------------------------------+
//| Scheduler rejection reason.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_SCHEDULE_REJECTION_REASON
  {
   FTS_SCHEDULE_REJECTION_NONE=0,
   FTS_SCHEDULE_REJECTION_NOT_READY,
   FTS_SCHEDULE_REJECTION_INVALID_ARGUMENT,
   FTS_SCHEDULE_REJECTION_FORMING_BAR,
   FTS_SCHEDULE_REJECTION_UPSTREAM_UNCOMMITTED,
   FTS_SCHEDULE_REJECTION_CONTEXT_UNCOMMITTED,
   FTS_SCHEDULE_REJECTION_ORDER_BLOCK_UNCOMMITTED,
   FTS_SCHEDULE_REJECTION_CONFIRMATION_UNCOMMITTED,
   FTS_SCHEDULE_REJECTION_CONFIRMATION_NON_ACTIONABLE,
   FTS_SCHEDULE_REJECTION_STRUCTURAL_VETO,
   FTS_SCHEDULE_REJECTION_CYCLE_MISMATCH,
   FTS_SCHEDULE_REJECTION_SNAPSHOT_MISMATCH,
   FTS_SCHEDULE_REJECTION_BAR_TIME_MISMATCH,
   FTS_SCHEDULE_REJECTION_SYMBOL_MISMATCH,
   FTS_SCHEDULE_REJECTION_TIMEFRAME_MISMATCH,
   FTS_SCHEDULE_REJECTION_FINGERPRINT_MISMATCH,
   FTS_SCHEDULE_REJECTION_PERMIT_CONSUMED,
   FTS_SCHEDULE_REJECTION_PERMIT_EXPIRED,
   FTS_SCHEDULE_REJECTION_DUPLICATE,
   FTS_SCHEDULE_REJECTION_INTERNAL
  };

//+------------------------------------------------------------------+
//| Scheduler configuration.                                         |
//+------------------------------------------------------------------+
struct SFTSConfirmationEntrySchedulerConfig
  {
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   int permit_ttl_seconds;
   bool require_context_commit;
   bool require_order_block_commit;
   bool require_actionable_confirmation;
   bool reject_structural_veto;
   bool retain_terminal_permits;

   void SetDefaults()
     {
      symbol=_Symbol;
      timeframe=(ENUM_TIMEFRAMES)_Period;
      permit_ttl_seconds=FTS_SCHEDULER_DEFAULT_TTL_SECONDS;
      require_context_commit=true;
      require_order_block_commit=true;
      require_actionable_confirmation=true;
      reject_structural_veto=true;
      retain_terminal_permits=true;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(StringLen(symbol)==0)
        {
         error_message="Scheduler symbol cannot be empty.";
         return(false);
        }

      if(timeframe==PERIOD_CURRENT || PeriodSeconds(timeframe)<=0)
        {
         error_message="Scheduler timeframe must be explicit and valid.";
         return(false);
        }

      if(permit_ttl_seconds<1 ||
         permit_ttl_seconds>FTS_SCHEDULER_MAX_TTL_SECONDS)
        {
         error_message="Scheduler permit TTL is outside the permitted range.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Immutable cycle identity shared by permits.                       |
//+------------------------------------------------------------------+
struct SFTSSchedulingCycleIdentity
  {
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime closed_bar_time;
   bool closed_bar_confirmed;
   bool immutable;
   bool valid;
   string fingerprint;

   void Reset()
     {
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      closed_bar_confirmed=false;
      immutable=false;
      valid=false;
      fingerprint="";
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 ||
         !closed_bar_confirmed ||
         !immutable ||
         StringLen(fingerprint)==0)
        {
         error_message="Scheduling cycle identity is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Upstream commit receipt required for Confirmation scheduling.    |
//+------------------------------------------------------------------+
struct SFTSConfirmationUpstreamCommit
  {
   SFTSSchedulingCycleIdentity cycle;

   bool market_data_committed;
   bool timeframe_committed;
   bool indicators_committed;
   bool structure_committed;
   bool liquidity_committed;
   bool order_blocks_committed;
   bool context_committed;

   string upstream_commit_fingerprint;
   string context_fingerprint;
   string order_block_fingerprint;
   string fvg_snapshot_fingerprint;

   bool valid;
   string error_message;

   void Reset()
     {
      cycle.Reset();
      market_data_committed=false;
      timeframe_committed=false;
      indicators_committed=false;
      structure_committed=false;
      liquidity_committed=false;
      order_blocks_committed=false;
      context_committed=false;
      upstream_commit_fingerprint="";
      context_fingerprint="";
      order_block_fingerprint="";
      fvg_snapshot_fingerprint="";
      valid=false;
      error_message="";
     }

   bool Validate(const bool require_context,
                 const bool require_order_block,
                 string &validation_error) const
     {
      validation_error="";

      string cycle_error="";
      if(!cycle.Validate(cycle_error))
        {
         validation_error="Invalid Confirmation upstream cycle: "+cycle_error;
         return(false);
        }

      if(!valid ||
         !market_data_committed ||
         !timeframe_committed ||
         !indicators_committed ||
         !structure_committed ||
         !liquidity_committed ||
         StringLen(upstream_commit_fingerprint)==0)
        {
         validation_error="Required upstream stages are not fully committed.";
         return(false);
        }

      if(require_order_block &&
         (!order_blocks_committed ||
          StringLen(order_block_fingerprint)==0 ||
         StringLen(fvg_snapshot_fingerprint)==0 ||
          StringLen(fvg_snapshot_fingerprint)==0))
        {
         validation_error="Committed Order Block provenance is required.";
         return(false);
        }

      if(require_context &&
         (!context_committed ||
          StringLen(context_fingerprint)==0))
        {
         validation_error="Committed Part 6G context provenance is required.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Confirmation scheduling permit.                                  |
//+------------------------------------------------------------------+
struct SFTSConfirmationSchedulePermit
  {
   ulong permit_id;
   SFTSSchedulingCycleIdentity cycle;

   datetime issued_time;
   datetime expiry_time;
   datetime reserved_time;
   datetime consumed_time;

   string upstream_commit_fingerprint;
   string context_fingerprint;
   string order_block_fingerprint;
   string fvg_snapshot_fingerprint;
   string permit_fingerprint;

   bool market_data_committed;
   bool timeframe_committed;
   bool indicators_committed;
   bool structure_committed;
   bool liquidity_committed;
   bool order_blocks_committed;
   bool context_committed;

   ENUM_FTS_SCHEDULE_PERMIT_STATE state;
   bool single_use;
   bool valid;

   string rejection_message;
   string error_message;

   void Reset()
     {
      permit_id=0;
      cycle.Reset();
      issued_time=0;
      expiry_time=0;
      reserved_time=0;
      consumed_time=0;
      upstream_commit_fingerprint="";
      context_fingerprint="";
      order_block_fingerprint="";
      fvg_snapshot_fingerprint="";
      permit_fingerprint="";
      market_data_committed=false;
      timeframe_committed=false;
      indicators_committed=false;
      structure_committed=false;
      liquidity_committed=false;
      order_blocks_committed=false;
      context_committed=false;
      state=FTS_SCHEDULE_PERMIT_NONE;
      single_use=true;
      valid=false;
      rejection_message="";
      error_message="";
     }

   bool IsTerminal() const
     {
      return(state==FTS_SCHEDULE_PERMIT_CONSUMED ||
             state==FTS_SCHEDULE_PERMIT_REJECTED ||
             state==FTS_SCHEDULE_PERMIT_EXPIRED ||
             state==FTS_SCHEDULE_PERMIT_FAILED);
     }

   bool IsExpired(const datetime now) const
     {
      return(expiry_time>0 && now>expiry_time);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      string cycle_error="";
      if(!cycle.Validate(cycle_error))
        {
         validation_error="Confirmation permit cycle is invalid: "+cycle_error;
         return(false);
        }

      if(!valid ||
         permit_id==0 ||
         issued_time<=0 ||
         expiry_time<=issued_time ||
         StringLen(upstream_commit_fingerprint)==0 ||
         StringLen(context_fingerprint)==0 ||
         StringLen(order_block_fingerprint)==0 ||
         StringLen(fvg_snapshot_fingerprint)==0 ||
         StringLen(permit_fingerprint)==0 ||
         !single_use ||
         state==FTS_SCHEDULE_PERMIT_NONE)
        {
         validation_error="Confirmation permit contract is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Committed Confirmation output used to schedule Entry.            |
//+------------------------------------------------------------------+
struct SFTSCommittedConfirmationScheduleInput
  {
   SFTSSchedulingCycleIdentity cycle;

   ulong confirmation_id;
   datetime confirmation_time;
   string confirmation_fingerprint;
   string context_fingerprint;
   string order_block_fingerprint;
   string fvg_snapshot_fingerprint;

   bool confirmation_committed;
   bool confirmation_actionable;
   bool structural_veto_present;
   bool valid;

   string error_message;

   void Reset()
     {
      cycle.Reset();
      confirmation_id=0;
      confirmation_time=0;
      confirmation_fingerprint="";
      context_fingerprint="";
      order_block_fingerprint="";
      fvg_snapshot_fingerprint="";
      confirmation_committed=false;
      confirmation_actionable=false;
      structural_veto_present=false;
      valid=false;
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      string cycle_error="";
      if(!cycle.Validate(cycle_error))
        {
         validation_error="Committed Confirmation cycle is invalid: "+cycle_error;
         return(false);
        }

      if(!valid ||
         confirmation_id==0 ||
         confirmation_time<=0 ||
         StringLen(confirmation_fingerprint)==0 ||
         StringLen(context_fingerprint)==0 ||
         StringLen(order_block_fingerprint)==0 ||
         StringLen(fvg_snapshot_fingerprint)==0)
        {
         validation_error="Committed Confirmation schedule input is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Entry scheduling permit.                                         |
//+------------------------------------------------------------------+
struct SFTSEntrySchedulePermit
  {
   ulong permit_id;
   SFTSSchedulingCycleIdentity cycle;
   ulong confirmation_id;

   datetime confirmation_time;
   datetime issued_time;
   datetime expiry_time;
   datetime reserved_time;
   datetime consumed_time;

   string confirmation_fingerprint;
   string context_fingerprint;
   string order_block_fingerprint;
   string fvg_snapshot_fingerprint;
   string permit_fingerprint;

   bool confirmation_committed;
   bool confirmation_actionable;
   bool structural_veto_present;

   ENUM_FTS_SCHEDULE_PERMIT_STATE state;
   bool single_use;
   bool valid;

   string rejection_message;
   string error_message;

   void Reset()
     {
      permit_id=0;
      cycle.Reset();
      confirmation_id=0;
      confirmation_time=0;
      issued_time=0;
      expiry_time=0;
      reserved_time=0;
      consumed_time=0;
      confirmation_fingerprint="";
      context_fingerprint="";
      order_block_fingerprint="";
      fvg_snapshot_fingerprint="";
      permit_fingerprint="";
      confirmation_committed=false;
      confirmation_actionable=false;
      structural_veto_present=false;
      state=FTS_SCHEDULE_PERMIT_NONE;
      single_use=true;
      valid=false;
      rejection_message="";
      error_message="";
     }

   bool IsTerminal() const
     {
      return(state==FTS_SCHEDULE_PERMIT_CONSUMED ||
             state==FTS_SCHEDULE_PERMIT_REJECTED ||
             state==FTS_SCHEDULE_PERMIT_EXPIRED ||
             state==FTS_SCHEDULE_PERMIT_FAILED);
     }

   bool IsExpired(const datetime now) const
     {
      return(expiry_time>0 && now>expiry_time);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      string cycle_error="";
      if(!cycle.Validate(cycle_error))
        {
         validation_error="Entry permit cycle is invalid: "+cycle_error;
         return(false);
        }

      if(!valid ||
         permit_id==0 ||
         confirmation_id==0 ||
         confirmation_time<=0 ||
         issued_time<=0 ||
         expiry_time<=issued_time ||
         StringLen(confirmation_fingerprint)==0 ||
         StringLen(context_fingerprint)==0 ||
         StringLen(order_block_fingerprint)==0 ||
         StringLen(fvg_snapshot_fingerprint)==0 ||
         StringLen(permit_fingerprint)==0 ||
         !single_use ||
         state==FTS_SCHEDULE_PERMIT_NONE)
        {
         validation_error="Entry permit contract is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Generic scheduler operation result.                              |
//+------------------------------------------------------------------+
struct SFTSSchedulingResult
  {
   ENUM_FTS_SCHEDULE_DECISION decision;
   ENUM_FTS_SCHEDULE_REJECTION_REASON rejection_reason;
   ulong permit_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   datetime operation_time;
   bool risk_approval_created;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool successful;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      decision=FTS_SCHEDULE_DECISION_NONE;
      rejection_reason=FTS_SCHEDULE_REJECTION_NONE;
      permit_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      operation_time=0;
      risk_approval_created=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Scheduler statistics.                                            |
//+------------------------------------------------------------------+
struct SFTSSchedulingStatistics
  {
   ulong confirmation_issue_attempts;
   ulong confirmation_permits_issued;
   ulong confirmation_permits_reserved;
   ulong confirmation_permits_consumed;
   ulong confirmation_permits_rejected;
   ulong confirmation_duplicates;
   ulong entry_issue_attempts;
   ulong entry_permits_issued;
   ulong entry_permits_reserved;
   ulong entry_permits_consumed;
   ulong entry_permits_rejected;
   ulong entry_duplicates;
   ulong expired_permits;
   ulong failed_operations;
   datetime last_operation_time;
   string last_error;

   void Reset()
     {
      confirmation_issue_attempts=0;
      confirmation_permits_issued=0;
      confirmation_permits_reserved=0;
      confirmation_permits_consumed=0;
      confirmation_permits_rejected=0;
      confirmation_duplicates=0;
      entry_issue_attempts=0;
      entry_permits_issued=0;
      entry_permits_reserved=0;
      entry_permits_consumed=0;
      entry_permits_rejected=0;
      entry_duplicates=0;
      expired_permits=0;
      failed_operations=0;
      last_operation_time=0;
      last_error="";
     }
  };

//+------------------------------------------------------------------+
//| Deterministic fingerprints.                                      |
//+------------------------------------------------------------------+
string FTSBuildSchedulingCycleFingerprint(
   const ulong analysis_cycle_id,
   const ulong snapshot_generation,
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const datetime closed_bar_time)
  {
   return(StringFormat(
      "%I64u|%I64u|%s|%d|%I64d",
      analysis_cycle_id,
      snapshot_generation,
      symbol,
      (int)timeframe,
      (long)closed_bar_time));
  }

string FTSBuildConfirmationPermitFingerprint(
   const ulong permit_id,
   const string cycle_fingerprint,
   const string upstream_commit_fingerprint,
   const string context_fingerprint,
   const string order_block_fingerprint,
   const string fvg_snapshot_fingerprint)
  {
   return(StringFormat(
      "CONF|%I64u|%s|%s|%s|%s|%s",
      permit_id,
      cycle_fingerprint,
      upstream_commit_fingerprint,
      context_fingerprint,
      order_block_fingerprint,
      fvg_snapshot_fingerprint));
  }

string FTSBuildEntryPermitFingerprint(
   const ulong permit_id,
   const string cycle_fingerprint,
   const ulong confirmation_id,
   const string confirmation_fingerprint,
   const string context_fingerprint,
   const string order_block_fingerprint,
   const string fvg_snapshot_fingerprint)
  {
   return(StringFormat(
      "ENTRY|%I64u|%s|%I64u|%s|%s|%s|%s",
      permit_id,
      cycle_fingerprint,
      confirmation_id,
      confirmation_fingerprint,
      context_fingerprint,
      order_block_fingerprint,
      fvg_snapshot_fingerprint));
  }

//+------------------------------------------------------------------+
//| Confirmation and Entry scheduling coordinator.                   |
//+------------------------------------------------------------------+
class CFTSConfirmationEntrySchedulingCoordinator
  {
private:
   SFTSConfirmationEntrySchedulerConfig m_config;
   ENUM_FTS_SCHEDULER_STATE              m_state;

   SFTSConfirmationSchedulePermit        m_confirmation_permits[];
   SFTSEntrySchedulePermit               m_entry_permits[];

   SFTSSchedulingStatistics              m_statistics;

   ulong                                 m_next_confirmation_permit_id;
   ulong                                 m_next_entry_permit_id;

   ulong                                 m_last_confirmation_cycle_id;
   ulong                                 m_last_confirmation_snapshot_generation;
   ulong                                 m_last_entry_cycle_id;
   ulong                                 m_last_entry_confirmation_id;

   bool IsOperational() const
     {
      return(m_state==FTS_SCHEDULER_INITIALIZED ||
             m_state==FTS_SCHEDULER_RUNNING ||
             m_state==FTS_SCHEDULER_STOPPED);
     }

   void SetFailure(const string message)
     {
      m_statistics.failed_operations++;
      m_statistics.last_error=message;
      m_statistics.last_operation_time=TimeCurrent();
     }

   bool ValidateCycleAgainstConfig(
      const SFTSSchedulingCycleIdentity &cycle,
      ENUM_FTS_SCHEDULE_REJECTION_REASON &reason,
      string &error_message) const
     {
      reason=FTS_SCHEDULE_REJECTION_NONE;
      error_message="";

      string cycle_error="";
      if(!cycle.Validate(cycle_error))
        {
         reason=FTS_SCHEDULE_REJECTION_INVALID_ARGUMENT;
         error_message=cycle_error;
         return(false);
        }

      if(cycle.symbol!=m_config.symbol)
        {
         reason=FTS_SCHEDULE_REJECTION_SYMBOL_MISMATCH;
         error_message="Scheduling cycle symbol is mismatched.";
         return(false);
        }

      if(cycle.timeframe!=m_config.timeframe)
        {
         reason=FTS_SCHEDULE_REJECTION_TIMEFRAME_MISMATCH;
         error_message="Scheduling cycle timeframe is mismatched.";
         return(false);
        }

      if(!cycle.closed_bar_confirmed)
        {
         reason=FTS_SCHEDULE_REJECTION_FORMING_BAR;
         error_message="Scheduling cycle does not represent a confirmed closed bar.";
         return(false);
        }

      return(true);
     }

   bool AppendConfirmationPermit(
      const SFTSConfirmationSchedulePermit &permit,
      string &error_message)
     {
      error_message="";

      if(ArraySize(m_confirmation_permits)>=FTS_SCHEDULER_MAX_PERMITS)
        {
         int removal_index=-1;

         for(int index=0;
             index<ArraySize(m_confirmation_permits);
             index++)
           {
            if(m_confirmation_permits[index].IsTerminal())
              {
               removal_index=index;
               break;
              }
           }

         if(removal_index<0)
           {
            error_message="Confirmation permit capacity is exhausted.";
            return(false);
           }

         for(int index=removal_index+1;
             index<ArraySize(m_confirmation_permits);
             index++)
            m_confirmation_permits[index-1]=
               m_confirmation_permits[index];

         ArrayResize(
            m_confirmation_permits,
            ArraySize(m_confirmation_permits)-1);
        }

      const int new_size=
         ArraySize(m_confirmation_permits)+1;

      if(ArrayResize(m_confirmation_permits,new_size)!=new_size)
        {
         error_message="Unable to allocate Confirmation permit storage.";
         return(false);
        }

      m_confirmation_permits[new_size-1]=permit;
      return(true);
     }

   bool AppendEntryPermit(
      const SFTSEntrySchedulePermit &permit,
      string &error_message)
     {
      error_message="";

      if(ArraySize(m_entry_permits)>=FTS_SCHEDULER_MAX_PERMITS)
        {
         int removal_index=-1;

         for(int index=0;
             index<ArraySize(m_entry_permits);
             index++)
           {
            if(m_entry_permits[index].IsTerminal())
              {
               removal_index=index;
               break;
              }
           }

         if(removal_index<0)
           {
            error_message="Entry permit capacity is exhausted.";
            return(false);
           }

         for(int index=removal_index+1;
             index<ArraySize(m_entry_permits);
             index++)
            m_entry_permits[index-1]=m_entry_permits[index];

         ArrayResize(
            m_entry_permits,
            ArraySize(m_entry_permits)-1);
        }

      const int new_size=ArraySize(m_entry_permits)+1;

      if(ArrayResize(m_entry_permits,new_size)!=new_size)
        {
         error_message="Unable to allocate Entry permit storage.";
         return(false);
        }

      m_entry_permits[new_size-1]=permit;
      return(true);
     }

   int FindConfirmationPermitIndex(const ulong permit_id) const
     {
      for(int index=0;
          index<ArraySize(m_confirmation_permits);
          index++)
        {
         if(m_confirmation_permits[index].permit_id==permit_id)
            return(index);
        }

      return(-1);
     }

   int FindEntryPermitIndex(const ulong permit_id) const
     {
      for(int index=0;
          index<ArraySize(m_entry_permits);
          index++)
        {
         if(m_entry_permits[index].permit_id==permit_id)
            return(index);
        }

      return(-1);
     }

   bool ConfirmationDuplicateExists(
      const SFTSSchedulingCycleIdentity &cycle) const
     {
      for(int index=0;
          index<ArraySize(m_confirmation_permits);
          index++)
        {
         const SFTSConfirmationSchedulePermit permit=
            m_confirmation_permits[index];

         if(permit.cycle.analysis_cycle_id==cycle.analysis_cycle_id &&
            permit.cycle.snapshot_generation==cycle.snapshot_generation &&
            permit.cycle.closed_bar_time==cycle.closed_bar_time &&
            permit.state!=FTS_SCHEDULE_PERMIT_REJECTED &&
            permit.state!=FTS_SCHEDULE_PERMIT_FAILED)
            return(true);
        }

      return(false);
     }

   bool EntryDuplicateExists(
      const SFTSSchedulingCycleIdentity &cycle,
      const ulong confirmation_id) const
     {
      for(int index=0;
          index<ArraySize(m_entry_permits);
          index++)
        {
         const SFTSEntrySchedulePermit permit=
            m_entry_permits[index];

         if(permit.cycle.analysis_cycle_id==cycle.analysis_cycle_id &&
            permit.cycle.snapshot_generation==cycle.snapshot_generation &&
            permit.confirmation_id==confirmation_id &&
            permit.state!=FTS_SCHEDULE_PERMIT_REJECTED &&
            permit.state!=FTS_SCHEDULE_PERMIT_FAILED)
            return(true);
        }

      return(false);
     }

   void BuildResult(
      const ENUM_FTS_SCHEDULE_DECISION decision,
      const ENUM_FTS_SCHEDULE_REJECTION_REASON rejection_reason,
      const ulong permit_id,
      const SFTSSchedulingCycleIdentity &cycle,
      const datetime operation_time,
      const bool successful,
      const string message,
      SFTSSchedulingResult &result) const
     {
      result.Reset();
      result.decision=decision;
      result.rejection_reason=rejection_reason;
      result.permit_id=permit_id;
      result.analysis_cycle_id=cycle.analysis_cycle_id;
      result.snapshot_generation=cycle.snapshot_generation;
      result.operation_time=operation_time;
      result.risk_approval_created=false;
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;
      result.successful=successful;
      result.valid=true;
      result.message=message;
     }

public:
   CFTSConfirmationEntrySchedulingCoordinator()
     {
      m_config.SetDefaults();
      m_state=FTS_SCHEDULER_UNCONFIGURED;
      ArrayResize(m_confirmation_permits,0);
      ArrayResize(m_entry_permits,0);
      m_statistics.Reset();
      m_next_confirmation_permit_id=1;
      m_next_entry_permit_id=1;
      m_last_confirmation_cycle_id=0;
      m_last_confirmation_snapshot_generation=0;
      m_last_entry_cycle_id=0;
      m_last_entry_confirmation_id=0;
     }

   bool Configure(
      const SFTSConfirmationEntrySchedulerConfig &config,
      string &error_message)
     {
      error_message="";

      if(m_state==FTS_SCHEDULER_RUNNING)
        {
         error_message="Cannot configure scheduler while running.";
         return(false);
        }

      string validation_error="";
      if(!config.Validate(validation_error))
        {
         error_message=validation_error;
         m_state=FTS_SCHEDULER_FAILED;
         return(false);
        }

      m_config=config;
      m_state=FTS_SCHEDULER_CONFIGURED;
      return(true);
     }

   bool Initialize(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_SCHEDULER_CONFIGURED &&
         m_state!=FTS_SCHEDULER_STOPPED)
        {
         error_message="Scheduler is not configured.";
         return(false);
        }

      m_state=FTS_SCHEDULER_INITIALIZED;
      return(true);
     }

   bool Start(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_SCHEDULER_INITIALIZED &&
         m_state!=FTS_SCHEDULER_STOPPED)
        {
         error_message="Scheduler is not initialized.";
         return(false);
        }

      m_state=FTS_SCHEDULER_RUNNING;
      return(true);
     }

   bool Stop(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_SCHEDULER_RUNNING &&
         m_state!=FTS_SCHEDULER_INITIALIZED)
        {
         error_message="Scheduler is not active.";
         return(false);
        }

      m_state=FTS_SCHEDULER_STOPPED;
      return(true);
     }

   void Shutdown()
     {
      ArrayResize(m_confirmation_permits,0);
      ArrayResize(m_entry_permits,0);
      m_last_confirmation_cycle_id=0;
      m_last_confirmation_snapshot_generation=0;
      m_last_entry_cycle_id=0;
      m_last_entry_confirmation_id=0;
      m_state=FTS_SCHEDULER_SHUTDOWN;
     }

   bool IssueConfirmationPermit(
      const SFTSConfirmationUpstreamCommit &upstream,
      const datetime issue_time,
      SFTSConfirmationSchedulePermit &permit,
      SFTSSchedulingResult &result,
      string &error_message)
     {
      permit.Reset();
      result.Reset();
      error_message="";
      m_statistics.confirmation_issue_attempts++;
      m_statistics.last_operation_time=issue_time;

      if(m_state!=FTS_SCHEDULER_RUNNING)
        {
         error_message="Scheduler is not running.";
         SetFailure(error_message);
         return(false);
        }

      if(issue_time<=0)
        {
         error_message="Confirmation permit issue time is invalid.";
         SetFailure(error_message);
         return(false);
        }

      ENUM_FTS_SCHEDULE_REJECTION_REASON reason=
         FTS_SCHEDULE_REJECTION_NONE;

      if(!ValidateCycleAgainstConfig(
            upstream.cycle,
            reason,
            error_message))
        {
         m_statistics.confirmation_permits_rejected++;
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            reason,
            0,
            upstream.cycle,
            issue_time,
            false,
            error_message,
            result);
         return(true);
        }

      string upstream_error="";
      if(!upstream.Validate(
            m_config.require_context_commit,
            m_config.require_order_block_commit,
            upstream_error))
        {
         m_statistics.confirmation_permits_rejected++;
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            FTS_SCHEDULE_REJECTION_UPSTREAM_UNCOMMITTED,
            0,
            upstream.cycle,
            issue_time,
            false,
            upstream_error,
            result);
         return(true);
        }

      if(ConfirmationDuplicateExists(upstream.cycle))
        {
         m_statistics.confirmation_duplicates++;
         BuildResult(
            FTS_SCHEDULE_DECISION_DUPLICATE,
            FTS_SCHEDULE_REJECTION_DUPLICATE,
            0,
            upstream.cycle,
            issue_time,
            false,
            "Confirmation already scheduled for this committed cycle.",
            result);
         return(true);
        }

      permit.permit_id=m_next_confirmation_permit_id++;
      permit.cycle=upstream.cycle;
      permit.issued_time=issue_time;
      permit.expiry_time=
         issue_time+m_config.permit_ttl_seconds;
      permit.upstream_commit_fingerprint=
         upstream.upstream_commit_fingerprint;
      permit.context_fingerprint=
         upstream.context_fingerprint;
      permit.order_block_fingerprint=
         upstream.order_block_fingerprint;
      permit.fvg_snapshot_fingerprint=
         upstream.fvg_snapshot_fingerprint;
      permit.market_data_committed=
         upstream.market_data_committed;
      permit.timeframe_committed=
         upstream.timeframe_committed;
      permit.indicators_committed=
         upstream.indicators_committed;
      permit.structure_committed=
         upstream.structure_committed;
      permit.liquidity_committed=
         upstream.liquidity_committed;
      permit.order_blocks_committed=
         upstream.order_blocks_committed;
      permit.context_committed=
         upstream.context_committed;
      permit.state=FTS_SCHEDULE_PERMIT_ISSUED;
      permit.single_use=true;
      permit.valid=true;
      permit.permit_fingerprint=
         FTSBuildConfirmationPermitFingerprint(
            permit.permit_id,
            permit.cycle.fingerprint,
            permit.upstream_commit_fingerprint,
            permit.context_fingerprint,
            permit.order_block_fingerprint,
            permit.fvg_snapshot_fingerprint);

      string permit_error="";
      if(!permit.Validate(permit_error))
        {
         error_message=permit_error;
         SetFailure(error_message);
         return(false);
        }

      if(!AppendConfirmationPermit(permit,error_message))
        {
         SetFailure(error_message);
         return(false);
        }

      m_statistics.confirmation_permits_issued++;
      m_last_confirmation_cycle_id=
         permit.cycle.analysis_cycle_id;
      m_last_confirmation_snapshot_generation=
         permit.cycle.snapshot_generation;

      BuildResult(
         FTS_SCHEDULE_DECISION_PERMIT_ISSUED,
         FTS_SCHEDULE_REJECTION_NONE,
         permit.permit_id,
         permit.cycle,
         issue_time,
         true,
         "Confirmation scheduling permit issued.",
         result);

      return(true);
     }

   bool ReserveConfirmationPermit(
      const ulong permit_id,
      const datetime reservation_time,
      SFTSConfirmationSchedulePermit &permit,
      SFTSSchedulingResult &result,
      string &error_message)
     {
      permit.Reset();
      result.Reset();
      error_message="";

      if(m_state!=FTS_SCHEDULER_RUNNING)
        {
         error_message="Scheduler is not running.";
         SetFailure(error_message);
         return(false);
        }

      const int index=FindConfirmationPermitIndex(permit_id);
      if(index<0)
        {
         error_message="Confirmation permit was not found.";
         SetFailure(error_message);
         return(false);
        }

      SFTSConfirmationSchedulePermit current=
         m_confirmation_permits[index];

      if(current.IsExpired(reservation_time))
        {
         current.state=FTS_SCHEDULE_PERMIT_EXPIRED;
         current.rejection_message="Confirmation permit expired.";
         m_confirmation_permits[index]=current;
         m_statistics.expired_permits++;

         BuildResult(
            FTS_SCHEDULE_DECISION_EXPIRED,
            FTS_SCHEDULE_REJECTION_PERMIT_EXPIRED,
            current.permit_id,
            current.cycle,
            reservation_time,
            false,
            current.rejection_message,
            result);
         permit=current;
         return(true);
        }

      if(current.state!=FTS_SCHEDULE_PERMIT_ISSUED)
        {
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            current.state==FTS_SCHEDULE_PERMIT_CONSUMED ?
            FTS_SCHEDULE_REJECTION_PERMIT_CONSUMED :
            FTS_SCHEDULE_REJECTION_DUPLICATE,
            current.permit_id,
            current.cycle,
            reservation_time,
            false,
            "Confirmation permit is not reservable.",
            result);
         permit=current;
         return(true);
        }

      current.state=FTS_SCHEDULE_PERMIT_RESERVED;
      current.reserved_time=reservation_time;

      // Reservation establishes an execution lease. The original issue
      // deadline controls whether reservation may begin; once reserved,
      // the engine receives one full TTL window to complete evaluation
      // and atomically consume the permit.
      current.expiry_time=
         reservation_time+m_config.permit_ttl_seconds;

      m_confirmation_permits[index]=current;
      m_statistics.confirmation_permits_reserved++;

      BuildResult(
         FTS_SCHEDULE_DECISION_PERMIT_ISSUED,
         FTS_SCHEDULE_REJECTION_NONE,
         current.permit_id,
         current.cycle,
         reservation_time,
         true,
         "Confirmation permit reserved.",
         result);

      permit=current;
      return(true);
     }

   bool ConsumeConfirmationPermit(
      const ulong permit_id,
      const datetime consumption_time,
      const bool evaluation_succeeded,
      SFTSConfirmationSchedulePermit &permit,
      SFTSSchedulingResult &result,
      string &error_message)
     {
      permit.Reset();
      result.Reset();
      error_message="";

      const int index=FindConfirmationPermitIndex(permit_id);
      if(index<0)
        {
         error_message="Confirmation permit was not found.";
         SetFailure(error_message);
         return(false);
        }

      SFTSConfirmationSchedulePermit current=
         m_confirmation_permits[index];

      if(current.IsExpired(consumption_time))
        {
         current.state=FTS_SCHEDULE_PERMIT_EXPIRED;
         current.rejection_message="Confirmation permit expired before consumption.";
         m_confirmation_permits[index]=current;
         m_statistics.expired_permits++;

         BuildResult(
            FTS_SCHEDULE_DECISION_EXPIRED,
            FTS_SCHEDULE_REJECTION_PERMIT_EXPIRED,
            current.permit_id,
            current.cycle,
            consumption_time,
            false,
            current.rejection_message,
            result);
         permit=current;
         return(true);
        }

      if(current.state!=FTS_SCHEDULE_PERMIT_RESERVED)
        {
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            current.state==FTS_SCHEDULE_PERMIT_CONSUMED ?
            FTS_SCHEDULE_REJECTION_PERMIT_CONSUMED :
            FTS_SCHEDULE_REJECTION_NOT_READY,
            current.permit_id,
            current.cycle,
            consumption_time,
            false,
            "Confirmation permit must be reserved before consumption.",
            result);
         permit=current;
         return(true);
        }

      current.consumed_time=consumption_time;
      current.state=
         evaluation_succeeded ?
         FTS_SCHEDULE_PERMIT_CONSUMED :
         FTS_SCHEDULE_PERMIT_FAILED;

      if(!evaluation_succeeded)
         current.rejection_message=
            "Confirmation evaluation failed after reservation.";

      m_confirmation_permits[index]=current;

      if(evaluation_succeeded)
         m_statistics.confirmation_permits_consumed++;
      else
         m_statistics.failed_operations++;

      BuildResult(
         evaluation_succeeded ?
         FTS_SCHEDULE_DECISION_PERMIT_ISSUED :
         FTS_SCHEDULE_DECISION_REJECTED,
         evaluation_succeeded ?
         FTS_SCHEDULE_REJECTION_NONE :
         FTS_SCHEDULE_REJECTION_INTERNAL,
         current.permit_id,
         current.cycle,
         consumption_time,
         evaluation_succeeded,
         evaluation_succeeded ?
         "Confirmation permit consumed." :
         current.rejection_message,
         result);

      permit=current;
      return(true);
     }

   bool IssueEntryPermit(
      const SFTSCommittedConfirmationScheduleInput &confirmation,
      const datetime issue_time,
      SFTSEntrySchedulePermit &permit,
      SFTSSchedulingResult &result,
      string &error_message)
     {
      permit.Reset();
      result.Reset();
      error_message="";
      m_statistics.entry_issue_attempts++;
      m_statistics.last_operation_time=issue_time;

      if(m_state!=FTS_SCHEDULER_RUNNING)
        {
         error_message="Scheduler is not running.";
         SetFailure(error_message);
         return(false);
        }

      ENUM_FTS_SCHEDULE_REJECTION_REASON reason=
         FTS_SCHEDULE_REJECTION_NONE;

      if(!ValidateCycleAgainstConfig(
            confirmation.cycle,
            reason,
            error_message))
        {
         m_statistics.entry_permits_rejected++;
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            reason,
            0,
            confirmation.cycle,
            issue_time,
            false,
            error_message,
            result);
         return(true);
        }

      string confirmation_error="";
      if(!confirmation.Validate(confirmation_error))
        {
         m_statistics.entry_permits_rejected++;
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            FTS_SCHEDULE_REJECTION_INVALID_ARGUMENT,
            0,
            confirmation.cycle,
            issue_time,
            false,
            confirmation_error,
            result);
         return(true);
        }

      if(!confirmation.confirmation_committed)
        {
         m_statistics.entry_permits_rejected++;
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            FTS_SCHEDULE_REJECTION_CONFIRMATION_UNCOMMITTED,
            0,
            confirmation.cycle,
            issue_time,
            false,
            "Entry cannot be scheduled from provisional Confirmation output.",
            result);
         return(true);
        }

      if(m_config.reject_structural_veto &&
         confirmation.structural_veto_present)
        {
         m_statistics.entry_permits_rejected++;
         BuildResult(
            FTS_SCHEDULE_DECISION_NO_ACTION,
            FTS_SCHEDULE_REJECTION_STRUCTURAL_VETO,
            0,
            confirmation.cycle,
            issue_time,
            false,
            "Structural veto prevented Entry scheduling.",
            result);
         return(true);
        }

      if(m_config.require_actionable_confirmation &&
         !confirmation.confirmation_actionable)
        {
         m_statistics.entry_permits_rejected++;
         BuildResult(
            FTS_SCHEDULE_DECISION_NO_ACTION,
            FTS_SCHEDULE_REJECTION_CONFIRMATION_NON_ACTIONABLE,
            0,
            confirmation.cycle,
            issue_time,
            false,
            "Committed Confirmation is non-actionable; no Entry permit issued.",
            result);
         return(true);
        }

      if(EntryDuplicateExists(
            confirmation.cycle,
            confirmation.confirmation_id))
        {
         m_statistics.entry_duplicates++;
         BuildResult(
            FTS_SCHEDULE_DECISION_DUPLICATE,
            FTS_SCHEDULE_REJECTION_DUPLICATE,
            0,
            confirmation.cycle,
            issue_time,
            false,
            "Entry already scheduled for this cycle and Confirmation identity.",
            result);
         return(true);
        }

      permit.permit_id=m_next_entry_permit_id++;
      permit.cycle=confirmation.cycle;
      permit.confirmation_id=confirmation.confirmation_id;
      permit.confirmation_time=confirmation.confirmation_time;
      permit.issued_time=issue_time;
      permit.expiry_time=
         issue_time+m_config.permit_ttl_seconds;
      permit.confirmation_fingerprint=
         confirmation.confirmation_fingerprint;
      permit.context_fingerprint=
         confirmation.context_fingerprint;
      permit.order_block_fingerprint=
         confirmation.order_block_fingerprint;
      permit.fvg_snapshot_fingerprint=
         confirmation.fvg_snapshot_fingerprint;
      permit.confirmation_committed=
         confirmation.confirmation_committed;
      permit.confirmation_actionable=
         confirmation.confirmation_actionable;
      permit.structural_veto_present=
         confirmation.structural_veto_present;
      permit.state=FTS_SCHEDULE_PERMIT_ISSUED;
      permit.single_use=true;
      permit.valid=true;
      permit.permit_fingerprint=
         FTSBuildEntryPermitFingerprint(
            permit.permit_id,
            permit.cycle.fingerprint,
            permit.confirmation_id,
            permit.confirmation_fingerprint,
            permit.context_fingerprint,
            permit.order_block_fingerprint,
            permit.fvg_snapshot_fingerprint);

      string permit_error="";
      if(!permit.Validate(permit_error))
        {
         error_message=permit_error;
         SetFailure(error_message);
         return(false);
        }

      if(!AppendEntryPermit(permit,error_message))
        {
         SetFailure(error_message);
         return(false);
        }

      m_statistics.entry_permits_issued++;
      m_last_entry_cycle_id=
         permit.cycle.analysis_cycle_id;
      m_last_entry_confirmation_id=
         permit.confirmation_id;

      BuildResult(
         FTS_SCHEDULE_DECISION_PERMIT_ISSUED,
         FTS_SCHEDULE_REJECTION_NONE,
         permit.permit_id,
         permit.cycle,
         issue_time,
         true,
         "Entry scheduling permit issued.",
         result);

      return(true);
     }

   bool ReserveEntryPermit(
      const ulong permit_id,
      const datetime reservation_time,
      SFTSEntrySchedulePermit &permit,
      SFTSSchedulingResult &result,
      string &error_message)
     {
      permit.Reset();
      result.Reset();
      error_message="";

      if(m_state!=FTS_SCHEDULER_RUNNING)
        {
         error_message="Scheduler is not running.";
         SetFailure(error_message);
         return(false);
        }

      const int index=FindEntryPermitIndex(permit_id);
      if(index<0)
        {
         error_message="Entry permit was not found.";
         SetFailure(error_message);
         return(false);
        }

      SFTSEntrySchedulePermit current=
         m_entry_permits[index];

      if(current.IsExpired(reservation_time))
        {
         current.state=FTS_SCHEDULE_PERMIT_EXPIRED;
         current.rejection_message="Entry permit expired.";
         m_entry_permits[index]=current;
         m_statistics.expired_permits++;

         BuildResult(
            FTS_SCHEDULE_DECISION_EXPIRED,
            FTS_SCHEDULE_REJECTION_PERMIT_EXPIRED,
            current.permit_id,
            current.cycle,
            reservation_time,
            false,
            current.rejection_message,
            result);
         permit=current;
         return(true);
        }

      if(current.state!=FTS_SCHEDULE_PERMIT_ISSUED)
        {
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            current.state==FTS_SCHEDULE_PERMIT_CONSUMED ?
            FTS_SCHEDULE_REJECTION_PERMIT_CONSUMED :
            FTS_SCHEDULE_REJECTION_DUPLICATE,
            current.permit_id,
            current.cycle,
            reservation_time,
            false,
            "Entry permit is not reservable.",
            result);
         permit=current;
         return(true);
        }

      current.state=FTS_SCHEDULE_PERMIT_RESERVED;
      current.reserved_time=reservation_time;

      // Reservation establishes an execution lease. The original issue
      // deadline controls whether reservation may begin; once reserved,
      // the engine receives one full TTL window to complete evaluation
      // and atomically consume the permit.
      current.expiry_time=
         reservation_time+m_config.permit_ttl_seconds;

      m_entry_permits[index]=current;
      m_statistics.entry_permits_reserved++;

      BuildResult(
         FTS_SCHEDULE_DECISION_PERMIT_ISSUED,
         FTS_SCHEDULE_REJECTION_NONE,
         current.permit_id,
         current.cycle,
         reservation_time,
         true,
         "Entry permit reserved.",
         result);

      permit=current;
      return(true);
     }

   bool ConsumeEntryPermit(
      const ulong permit_id,
      const datetime consumption_time,
      const bool evaluation_succeeded,
      SFTSEntrySchedulePermit &permit,
      SFTSSchedulingResult &result,
      string &error_message)
     {
      permit.Reset();
      result.Reset();
      error_message="";

      const int index=FindEntryPermitIndex(permit_id);
      if(index<0)
        {
         error_message="Entry permit was not found.";
         SetFailure(error_message);
         return(false);
        }

      SFTSEntrySchedulePermit current=m_entry_permits[index];

      if(current.IsExpired(consumption_time))
        {
         current.state=FTS_SCHEDULE_PERMIT_EXPIRED;
         current.rejection_message="Entry permit expired before consumption.";
         m_entry_permits[index]=current;
         m_statistics.expired_permits++;

         BuildResult(
            FTS_SCHEDULE_DECISION_EXPIRED,
            FTS_SCHEDULE_REJECTION_PERMIT_EXPIRED,
            current.permit_id,
            current.cycle,
            consumption_time,
            false,
            current.rejection_message,
            result);
         permit=current;
         return(true);
        }

      if(current.state!=FTS_SCHEDULE_PERMIT_RESERVED)
        {
         BuildResult(
            FTS_SCHEDULE_DECISION_REJECTED,
            current.state==FTS_SCHEDULE_PERMIT_CONSUMED ?
            FTS_SCHEDULE_REJECTION_PERMIT_CONSUMED :
            FTS_SCHEDULE_REJECTION_NOT_READY,
            current.permit_id,
            current.cycle,
            consumption_time,
            false,
            "Entry permit must be reserved before consumption.",
            result);
         permit=current;
         return(true);
        }

      current.consumed_time=consumption_time;
      current.state=
         evaluation_succeeded ?
         FTS_SCHEDULE_PERMIT_CONSUMED :
         FTS_SCHEDULE_PERMIT_FAILED;

      if(!evaluation_succeeded)
         current.rejection_message=
            "Entry evaluation failed after reservation.";

      m_entry_permits[index]=current;

      if(evaluation_succeeded)
         m_statistics.entry_permits_consumed++;
      else
         m_statistics.failed_operations++;

      BuildResult(
         evaluation_succeeded ?
         FTS_SCHEDULE_DECISION_PERMIT_ISSUED :
         FTS_SCHEDULE_DECISION_REJECTED,
         evaluation_succeeded ?
         FTS_SCHEDULE_REJECTION_NONE :
         FTS_SCHEDULE_REJECTION_INTERNAL,
         current.permit_id,
         current.cycle,
         consumption_time,
         evaluation_succeeded,
         evaluation_succeeded ?
         "Entry permit consumed." :
         current.rejection_message,
         result);

      permit=current;
      return(true);
     }

   bool GetConfirmationPermit(
      const ulong permit_id,
      SFTSConfirmationSchedulePermit &permit,
      string &error_message) const
     {
      permit.Reset();
      error_message="";

      const int index=FindConfirmationPermitIndex(permit_id);
      if(index<0)
        {
         error_message="Confirmation permit was not found.";
         return(false);
        }

      permit=m_confirmation_permits[index];
      return(true);
     }

   bool GetEntryPermit(
      const ulong permit_id,
      SFTSEntrySchedulePermit &permit,
      string &error_message) const
     {
      permit.Reset();
      error_message="";

      const int index=FindEntryPermitIndex(permit_id);
      if(index<0)
        {
         error_message="Entry permit was not found.";
         return(false);
        }

      permit=m_entry_permits[index];
      return(true);
     }

   int ConfirmationPermitCount() const
     {
      return(ArraySize(m_confirmation_permits));
     }

   int EntryPermitCount() const
     {
      return(ArraySize(m_entry_permits));
     }

   ENUM_FTS_SCHEDULER_STATE State() const
     {
      return(m_state);
     }

   bool IsRunning() const
     {
      return(m_state==FTS_SCHEDULER_RUNNING);
     }

   SFTSSchedulingStatistics Statistics() const
     {
      return(m_statistics);
     }

   string Describe() const
     {
      return(StringFormat(
         "ConfirmationEntryScheduler{version=%s,state=%d,symbol=%s,timeframe=%d,confirmation_permits=%d,entry_permits=%d,last_confirmation_cycle=%I64u,last_entry_cycle=%I64u}",
         FTS_SCHEDULER_VERSION,
         (int)m_state,
         m_config.symbol,
         (int)m_config.timeframe,
         ArraySize(m_confirmation_permits),
         ArraySize(m_entry_permits),
         m_last_confirmation_cycle_id,
         m_last_entry_cycle_id));
     }
  };

#endif
