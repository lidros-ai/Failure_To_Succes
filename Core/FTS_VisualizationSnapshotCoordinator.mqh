//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_VisualizationSnapshotCoordinator.mqh                |
//+------------------------------------------------------------------+
#ifndef FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_MQH
#define FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_VisualizationRenderContext.mqh>

#define FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_VERSION_MAJOR 2
#define FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_VERSION_MINOR 0
#define FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_VERSION_PATCH 0

enum ENUM_FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_STATE
  {
   FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_CREATED=0,
   FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_READY,
   FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_PUBLISHED,
   FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_BLOCKED,
   FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_STOPPED
  };

enum ENUM_FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_RESULT
  {
   FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_NONE=0,
   FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_COMMITTED,
   FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_DUPLICATE,
   FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_REJECTED
  };

struct SFTSVisualizationSnapshotPublicationResult
  {
   ENUM_FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_RESULT result;
   ulong publication_id;
   ulong snapshot_generation;
   ulong analysis_cycle_id;
   datetime operation_time;
   bool successful;
   bool valid;
   string snapshot_fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      result=FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_NONE;
      publication_id=0;
      snapshot_generation=0;
      analysis_cycle_id=0;
      operation_time=0;
      successful=false;
      valid=false;
      snapshot_fingerprint="";
      message="";
      error_message="";
     }
  };

class CFTSVisualizationSnapshotCoordinator
  {
private:
   ENUM_FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_STATE m_state;
   SFTSCommittedVisualizationSnapshot m_latest_snapshot;
   ulong m_next_publication_id;
   ulong m_next_snapshot_generation;
   ulong m_publish_count;
   ulong m_reject_count;
   ulong m_duplicate_count;
   string m_latest_source_fingerprint;
   string m_last_error;

   bool Reject(const string reason,
               SFTSVisualizationSnapshotPublicationResult &result)
     {
      result.result=FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_REJECTED;
      result.error_message=reason;
      result.valid=true;
      m_last_error=reason;
      m_reject_count++;
      m_state=FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_BLOCKED;
      return(false);
     }

   bool ValidateSourceProvenance(
      const SFTSVisualizationSnapshotProvenance &source,
      const bool trade_plan_available,
      string &error_message) const
     {
      error_message="";
      if(!source.valid || source.analysis_cycle_id==0 ||
         StringLen(source.symbol)==0 || source.timeframe==PERIOD_CURRENT ||
         source.closed_bar_time<=0)
        {
         error_message="Visualization source provenance identity is invalid.";
         return(false);
        }
      if(!source.market_structure_committed || !source.liquidity_committed ||
         !source.order_block_committed || !source.fvg_committed ||
         StringLen(source.market_structure_fingerprint)==0 ||
         StringLen(source.liquidity_fingerprint)==0 ||
         StringLen(source.order_block_fingerprint)==0 ||
         StringLen(source.fvg_snapshot_fingerprint)==0)
        {
         error_message="Mandatory committed analytical provenance is incomplete.";
         return(false);
        }
      if(source.confirmation_required &&
         (!source.confirmation_committed ||
          source.confirmation_context_fvg_fingerprint!=source.fvg_snapshot_fingerprint))
        {
         error_message="Confirmation provenance does not agree with the committed FVG snapshot.";
         return(false);
        }
      if(source.entry_required &&
         (!source.entry_committed ||
          source.entry_fvg_fingerprint!=source.fvg_snapshot_fingerprint))
        {
         error_message="Entry provenance does not agree with the committed FVG snapshot.";
         return(false);
        }
      if(trade_plan_available &&
         (!source.approved_trade_plan_required ||
          !source.approved_trade_plan_committed ||
          StringLen(source.approved_trade_plan_fingerprint)==0))
        {
         error_message="Approved trade-plan provenance is incomplete.";
         return(false);
        }
      if(source.approved_trade_plan_required && !trade_plan_available)
        {
         error_message="Approved trade-plan provenance requires a trade-plan payload.";
         return(false);
        }
      return(true);
     }

   void BindGeneration(SFTSVisualizationMarketAnalysis &analysis,
                       const ulong generation) const
     {
      for(int index=0;index<analysis.structure_marker_count;index++)
        {
         analysis.structure_markers[index].snapshot_generation=generation;
         analysis.structure_markers[index].analysis_cycle_id=analysis.analysis_id;
        }
      for(int index=0;index<analysis.liquidity_level_count;index++)
        {
         analysis.liquidity_levels[index].snapshot_generation=generation;
         analysis.liquidity_levels[index].analysis_cycle_id=analysis.analysis_id;
        }
      for(int index=0;index<analysis.order_block_count;index++)
        {
         analysis.order_blocks[index].snapshot_generation=generation;
         analysis.order_blocks[index].analysis_cycle_id=analysis.analysis_id;
        }
      for(int index=0;index<analysis.fair_value_gap_count;index++)
        {
         analysis.fair_value_gaps[index].snapshot_generation=generation;
         analysis.fair_value_gaps[index].analysis_cycle_id=analysis.analysis_id;
        }
     }

   bool ValidatePayloadBinding(
      const SFTSVisualizationMarketAnalysis &analysis,
      const SFTSVisualizationSnapshotProvenance &provenance,
      string &error_message) const
     {
      error_message="";
      if(analysis.analysis_id!=provenance.analysis_cycle_id ||
         analysis.symbol!=provenance.symbol ||
         analysis.timeframe!=provenance.timeframe ||
         analysis.closed_bar_time!=provenance.closed_bar_time)
        {
         error_message="Market-analysis identity differs from committed provenance.";
         return(false);
        }
      for(int index=0;index<analysis.structure_marker_count;index++)
        if(analysis.structure_markers[index].analysis_cycle_id!=provenance.analysis_cycle_id ||
           analysis.structure_markers[index].snapshot_generation!=provenance.snapshot_generation ||
           !analysis.structure_markers[index].committed ||
           StringLen(analysis.structure_markers[index].event_fingerprint)==0)
          {
           error_message=StringFormat("Structure marker %d is not bound to the committed snapshot.",index);
           return(false);
          }
      for(int index=0;index<analysis.liquidity_level_count;index++)
        if(analysis.liquidity_levels[index].analysis_cycle_id!=provenance.analysis_cycle_id ||
           analysis.liquidity_levels[index].snapshot_generation!=provenance.snapshot_generation ||
           !analysis.liquidity_levels[index].committed ||
           StringLen(analysis.liquidity_levels[index].event_fingerprint)==0)
          {
           error_message=StringFormat("Liquidity record %d is not bound to the committed snapshot.",index);
           return(false);
          }
      for(int index=0;index<analysis.order_block_count;index++)
        if(analysis.order_blocks[index].analysis_cycle_id!=provenance.analysis_cycle_id ||
           analysis.order_blocks[index].snapshot_generation!=provenance.snapshot_generation ||
           !analysis.order_blocks[index].committed ||
           StringLen(analysis.order_blocks[index].event_fingerprint)==0)
          {
           error_message=StringFormat("Order Block %d is not bound to the committed snapshot.",index);
           return(false);
          }
      for(int index=0;index<analysis.fair_value_gap_count;index++)
        if(analysis.fair_value_gaps[index].analysis_cycle_id!=provenance.analysis_cycle_id ||
           analysis.fair_value_gaps[index].snapshot_generation!=provenance.snapshot_generation ||
           StringLen(analysis.fair_value_gaps[index].event_fingerprint)==0)
          {
           error_message=StringFormat("FVG %d is not bound to the committed snapshot.",index);
           return(false);
          }
      return(true);
     }

public:
   CFTSVisualizationSnapshotCoordinator()
     {
      m_state=FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_CREATED;
      m_latest_snapshot.Reset();
      m_next_publication_id=1;
      m_next_snapshot_generation=1;
      m_publish_count=0;
      m_reject_count=0;
      m_duplicate_count=0;
      m_latest_source_fingerprint="";
      m_last_error="";
     }

   bool Initialize(string &error_message)
     {
      error_message="";
      m_latest_snapshot.Reset();
      m_next_publication_id=1;
      m_next_snapshot_generation=1;
      m_publish_count=0;
      m_reject_count=0;
      m_duplicate_count=0;
      m_latest_source_fingerprint="";
      m_last_error="";
      m_state=FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_READY;
      return(true);
     }

   void Stop() { m_state=FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_STOPPED; }

   bool Publish(const SFTSVisualizationMarketAnalysis &analysis,
                const SFTSVisualizationSnapshotProvenance &source,
                SFTSVisualizationSnapshotPublicationResult &result)
     {
      SFTSVisualizationTradePlan empty_plan;
      empty_plan.Reset();
      return(Publish(analysis,empty_plan,false,source,result));
     }

   bool Publish(const SFTSVisualizationMarketAnalysis &analysis,
                const SFTSVisualizationTradePlan &trade_plan,
                const bool trade_plan_available,
                const SFTSVisualizationSnapshotProvenance &source,
                SFTSVisualizationSnapshotPublicationResult &result)
     {
      result.Reset();
      result.analysis_cycle_id=source.analysis_cycle_id;
      result.operation_time=TimeCurrent();
      result.valid=true;
      if(m_state==FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_CREATED ||
         m_state==FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_STOPPED)
         return(Reject("Visualization Snapshot Coordinator is not operational.",result));

      string validation_error="";
      if(!ValidateSourceProvenance(source,trade_plan_available,validation_error))
         return(Reject(validation_error,result));
      if(trade_plan_available)
        {
         SFTSVisualizationTradePlan plan_copy=trade_plan;
         if(!plan_copy.Validate(validation_error))
            return(Reject("Visualization trade plan is invalid: "+validation_error,result));
        }

      const string source_fingerprint=source.BuildSourceFingerprint();
      if(m_latest_snapshot.valid && source_fingerprint==m_latest_source_fingerprint)
        {
         result.result=FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_DUPLICATE;
         result.publication_id=m_latest_snapshot.publication_id;
         result.snapshot_generation=m_latest_snapshot.provenance.snapshot_generation;
         result.snapshot_fingerprint=m_latest_snapshot.snapshot_fingerprint;
         result.successful=true;
         result.message="Visualization analytical source is already published.";
         m_duplicate_count++;
         return(true);
        }

      SFTSCommittedVisualizationSnapshot candidate;
      candidate.Reset();
      candidate.publication_id=m_next_publication_id;
      candidate.publication_time=result.operation_time;
      candidate.provenance=source;
      candidate.provenance.snapshot_generation=m_next_snapshot_generation;
      candidate.market_analysis=analysis;
      BindGeneration(candidate.market_analysis,m_next_snapshot_generation);
      candidate.trade_plan=trade_plan;
      candidate.trade_plan_available=trade_plan_available;
      candidate.snapshot_fingerprint=candidate.provenance.BuildFingerprint();
      candidate.committed=true;
      candidate.valid=true;
      candidate.message="Authoritative Visualization snapshot committed.";

      SFTSVisualizationMarketAnalysis bound_analysis=candidate.market_analysis;
      if(!bound_analysis.Validate(validation_error))
         return(Reject("Visualization market analysis is invalid: "+validation_error,result));

      if(!ValidatePayloadBinding(candidate.market_analysis,candidate.provenance,validation_error))
         return(Reject(validation_error,result));
      if(!candidate.Validate(validation_error))
         return(Reject("Candidate Visualization snapshot is invalid: "+validation_error,result));

      m_latest_snapshot=candidate;
      m_latest_source_fingerprint=source_fingerprint;
      m_next_publication_id++;
      m_next_snapshot_generation++;
      m_publish_count++;
      m_last_error="";
      m_state=FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_PUBLISHED;
      result.result=FTS_VISUALIZATION_SNAPSHOT_PUBLICATION_COMMITTED;
      result.publication_id=candidate.publication_id;
      result.snapshot_generation=candidate.provenance.snapshot_generation;
      result.snapshot_fingerprint=candidate.snapshot_fingerprint;
      result.successful=true;
      result.message=candidate.message;
      return(true);
     }

   bool GetLatestSnapshot(SFTSCommittedVisualizationSnapshot &snapshot,
                          string &error_message) const
     {
      snapshot.Reset();
      error_message="";
      if(!m_latest_snapshot.valid || !m_latest_snapshot.committed)
        {
         error_message="No committed Visualization snapshot is available.";
         return(false);
        }
      if(!m_latest_snapshot.Validate(error_message)) return(false);
      snapshot=m_latest_snapshot;
      return(true);
     }

   bool GetLatestRenderContext(SFTSVisualizationRenderContext &context,
                               string &error_message) const
     {
      context.Reset();
      SFTSCommittedVisualizationSnapshot snapshot;
      snapshot.Reset();
      if(!GetLatestSnapshot(snapshot,error_message)) return(false);
      snapshot.ToRenderContext(context);
      return(context.Validate(error_message));
     }

   bool HasSnapshot() const { return(m_latest_snapshot.valid && m_latest_snapshot.committed); }
   ENUM_FTS_VISUALIZATION_SNAPSHOT_COORDINATOR_STATE State() const { return(m_state); }
   ulong PublishCount() const { return(m_publish_count); }
   ulong RejectCount() const { return(m_reject_count); }
   ulong DuplicateCount() const { return(m_duplicate_count); }
   ulong NextSnapshotGeneration() const { return(m_next_snapshot_generation); }
   string LastError() const { return(m_last_error); }
  };

#endif
