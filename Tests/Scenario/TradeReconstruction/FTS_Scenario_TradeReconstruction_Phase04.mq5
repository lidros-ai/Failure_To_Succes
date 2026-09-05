#property strict
#property script_show_confirm false

// Program 22, Phase 04 -- trade-reconstruction audit for Analytics/FTS_AnalyticsEngine.mqh.
// Acceptance criterion (PGM-22-analytics-diagnostics.md): "A constructed trade's full lifecycle is
// reconstructable from logged diagnostics with no external context." Certification requirement: scenario
// test passes.
//
// This scenario constructs several trades' worth of samples directly against a real
// CFTSAnalyticsSampleCollector, then -- using ONLY CopyTradeSamples()/CopyExecutionSamples() read back
// from the collector, never the original local variables used to build the samples -- reconstructs each
// trade's narrative purely from the identifiers and fields stored in the diagnostics themselves
// (position_ticket/order_ticket/deal_ticket correlation, timestamps, outcome codes, recovered_position
// flag). This is the actual test of "no external context": if reconstruction requires anything the
// collector itself doesn't expose, the assertion fails.
//
// Three scenarios are proven reconstructable end-to-end:
//   A. Executed lifecycle: order submitted -> filled -> position opened -> position closed (WIN).
//   B. Execution-level rejection: order submitted -> broker rejected -> no position/trade ever created.
//   C. Recovered position: a position whose provenance was a Recovery reconciliation pass, not the
//      normal entry pipeline -- provable from the TradeSample's own recovered_position flag alone.
//
// One genuine, evidence-based limit on reconstructability is documented in this file's tail comment
// rather than tested here (a negative cannot be proven by a passing assertion): SFTSAnalyticsRiskSample
// (read in full during Phase 01/04) has NO position_ticket/order_ticket/lifecycle_id field -- it is a
// periodic account-level risk snapshot, not a per-candidate record. A candidate that Risk vetoes BEFORE
// any order is ever submitted therefore leaves no ExecutionSample or TradeSample (both keyed by
// order/position identifiers that don't yet exist) and no RiskSample field to join back to that specific
// candidate. This is not a defect -- Program 22's own stated scope is "Analytics only measures and
// reports on outcomes already produced elsewhere," and the specific per-candidate rejection reason
// already lives in Program 13's own certified ENUM_FTS_RISK_REJECTION_REASON (Phase 01, Section 3) -- but
// it is the one stage of the roadmap's "detected->validated->rejected/approved->executed->closed/
// recovered" chain that Analytics' own diagnostics cannot reconstruct in isolation. Everything from
// "order submitted" onward (rejected, filled, closed, recovered) is proven reconstructable below.
//
// Pure/computational: constructs the collector and hand-built sample structs directly; zero broker
// calls, zero trades.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>

int CountTradeSamplesByPositionTicket(
   SFTSAnalyticsTradeSample &samples[],
   const int count,
   const ulong position_ticket)
  {
   int found=0;
   for(int i=0;i<count;i++)
      if(samples[i].position_ticket==position_ticket)
         found++;
   return(found);
  }

bool FindTradeSampleByDealTicket(
   SFTSAnalyticsTradeSample &samples[],
   const int count,
   const ulong deal_ticket,
   SFTSAnalyticsTradeSample &out)
  {
   for(int i=0;i<count;i++)
      if(samples[i].deal_ticket==deal_ticket)
        {
         out=samples[i];
         return(true);
        }
   return(false);
  }

int CountExecutionSamplesByPositionTicket(
   SFTSAnalyticsExecutionSample &samples[],
   const int count,
   const ulong position_ticket)
  {
   int found=0;
   for(int i=0;i<count;i++)
      if(samples[i].position_ticket==position_ticket)
         found++;
   return(found);
  }

int CountExecutionSamplesByOrderTicket(
   SFTSAnalyticsExecutionSample &samples[],
   const int count,
   const ulong order_ticket)
  {
   int found=0;
   for(int i=0;i<count;i++)
      if(samples[i].order_ticket==order_ticket)
         found++;
   return(found);
  }

int CountTradeSamplesByOrderTicket(
   SFTSAnalyticsTradeSample &samples[],
   const int count,
   const ulong order_ticket)
  {
   int found=0;
   for(int i=0;i<count;i++)
      if(samples[i].order_ticket==order_ticket)
         found++;
   return(found);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_TradeReconstruction_Phase04");
   string err="";

   CFTSAnalyticsSampleCollector collector;
   SFTSAnalyticsConfig config;
   config.SetDefaults();

   assert.IsTrue("collector_initializes",collector.Initialize(config,err),"err="+err);

   const datetime t0=TimeCurrent()-3600;
   const datetime t1=TimeCurrent()-3000;
   const datetime t2=TimeCurrent()-1800;
   const datetime t3=TimeCurrent()-1200;

//+------------------------------------------------------------------+
//| Scenario A: executed lifecycle -- entry fill, position opened,   |
//| exit fill, position closed WIN. position_ticket=9001.            |
//+------------------------------------------------------------------+
   const ulong pos_a=9001;
   const ulong entry_order_a=8001;
   const ulong entry_deal_a=7001;
   const ulong exit_order_a=8002;
   const ulong exit_deal_a=7002;

     {
      SFTSAnalyticsExecutionSample entry_exec;
      entry_exec.Reset();
      entry_exec.sample_id=1;
      entry_exec.request_id=1;
      entry_exec.order_ticket=entry_order_a;
      entry_exec.deal_ticket=entry_deal_a;
      entry_exec.position_ticket=pos_a;
      entry_exec.symbol="EURUSD";
      entry_exec.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      entry_exec.outcome=FTS_ANALYTICS_EXECUTION_OUTCOME_FILLED;
      entry_exec.requested_volume=0.10;
      entry_exec.filled_volume=0.10;
      entry_exec.requested_price=1.10000;
      entry_exec.fill_price=1.10010;
      entry_exec.request_time=t0;
      entry_exec.completion_time=t1;
      entry_exec.sample_time=t1;
      entry_exec.completed=true;
      entry_exec.successful=true;
      entry_exec.valid=true;

      SFTSAnalyticsRegistryOperationResult exec_result;
      exec_result.Reset();
      assert.IsTrue("scenario_a_entry_execution_added",
                    collector.AddExecutionSample(entry_exec,exec_result,err),"err="+err);

      SFTSAnalyticsTradeSample open_trade;
      open_trade.Reset();
      open_trade.sample_id=101;
      open_trade.position_ticket=pos_a;
      open_trade.order_ticket=entry_order_a;
      open_trade.deal_ticket=entry_deal_a;
      open_trade.symbol="EURUSD";
      open_trade.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      open_trade.direction=FTS_ANALYTICS_DIRECTION_BUY;
      open_trade.outcome=FTS_ANALYTICS_TRADE_OUTCOME_OPEN;
      open_trade.initial_volume=0.10;
      open_trade.closed_volume=0.0;
      open_trade.entry_price=entry_exec.fill_price;
      open_trade.open_time=t1;
      open_trade.sample_time=t1;
      open_trade.closed=false;
      open_trade.valid=true;

      SFTSAnalyticsRegistryOperationResult open_result;
      open_result.Reset();
      assert.IsTrue("scenario_a_open_trade_sample_added",
                    collector.AddTradeSample(open_trade,open_result,err),"err="+err);

      SFTSAnalyticsExecutionSample exit_exec;
      exit_exec.Reset();
      exit_exec.sample_id=2;
      exit_exec.request_id=2;
      exit_exec.order_ticket=exit_order_a;
      exit_exec.deal_ticket=exit_deal_a;
      exit_exec.position_ticket=pos_a;
      exit_exec.symbol="EURUSD";
      exit_exec.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      exit_exec.outcome=FTS_ANALYTICS_EXECUTION_OUTCOME_FILLED;
      exit_exec.requested_volume=0.10;
      exit_exec.filled_volume=0.10;
      exit_exec.requested_price=1.10500;
      exit_exec.fill_price=1.10490;
      exit_exec.request_time=t2;
      exit_exec.completion_time=t3;
      exit_exec.sample_time=t3;
      exit_exec.completed=true;
      exit_exec.successful=true;
      exit_exec.valid=true;

      SFTSAnalyticsRegistryOperationResult exit_exec_result;
      exit_exec_result.Reset();
      assert.IsTrue("scenario_a_exit_execution_added",
                    collector.AddExecutionSample(exit_exec,exit_exec_result,err),"err="+err);

      SFTSAnalyticsTradeSample closed_trade;
      closed_trade.Reset();
      closed_trade.sample_id=102;
      closed_trade.position_ticket=pos_a;
      closed_trade.order_ticket=exit_order_a;
      closed_trade.deal_ticket=exit_deal_a;
      closed_trade.symbol="EURUSD";
      closed_trade.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      closed_trade.direction=FTS_ANALYTICS_DIRECTION_BUY;
      closed_trade.outcome=FTS_ANALYTICS_TRADE_OUTCOME_WIN;
      closed_trade.initial_volume=0.10;
      closed_trade.closed_volume=0.10;
      closed_trade.entry_price=entry_exec.fill_price;
      closed_trade.exit_price=exit_exec.fill_price;
      closed_trade.net_profit=48.0;
      closed_trade.open_time=t1;
      closed_trade.close_time=t3;
      closed_trade.sample_time=t3;
      closed_trade.holding_time_seconds=(ulong)(t3-t1);
      closed_trade.closed=true;
      closed_trade.valid=true;

      SFTSAnalyticsRegistryOperationResult closed_result;
      closed_result.Reset();
      assert.IsTrue("scenario_a_closed_trade_sample_added",
                    collector.AddTradeSample(closed_trade,closed_result,err),"err="+err);
     }

//+------------------------------------------------------------------+
//| Scenario B: execution-level rejection -- order submitted, broker |
//| rejected, no position/trade ever created. order_ticket=8101.     |
//+------------------------------------------------------------------+
   const ulong rejected_order_b=8101;

     {
      SFTSAnalyticsExecutionSample rejected_exec;
      rejected_exec.Reset();
      rejected_exec.sample_id=3;
      rejected_exec.request_id=3;
      rejected_exec.order_ticket=rejected_order_b;
      rejected_exec.deal_ticket=0;
      rejected_exec.position_ticket=0;
      rejected_exec.symbol="EURUSD";
      rejected_exec.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      rejected_exec.outcome=FTS_ANALYTICS_EXECUTION_OUTCOME_REJECTED;
      rejected_exec.requested_volume=0.10;
      rejected_exec.filled_volume=0.0;
      rejected_exec.requested_price=1.10000;
      rejected_exec.fill_price=0.0;
      rejected_exec.request_time=t0;
      rejected_exec.completion_time=t0+5;
      rejected_exec.sample_time=t0+5;
      rejected_exec.completed=true;
      rejected_exec.successful=false;
      rejected_exec.broker_message="Not enough money.";
      rejected_exec.valid=true;

      SFTSAnalyticsRegistryOperationResult rejected_result;
      rejected_result.Reset();
      assert.IsTrue("scenario_b_rejected_execution_added",
                    collector.AddExecutionSample(rejected_exec,rejected_result,err),"err="+err);
     }

//+------------------------------------------------------------------+
//| Scenario C: recovered position -- provenance provable purely     |
//| from the TradeSample's own recovered_position flag, no join to   |
//| any RecoverySample required. position_ticket=9003.                |
//+------------------------------------------------------------------+
   const ulong pos_c=9003;

     {
      SFTSAnalyticsTradeSample recovered_trade;
      recovered_trade.Reset();
      recovered_trade.sample_id=103;
      recovered_trade.position_ticket=pos_c;
      recovered_trade.order_ticket=0;
      recovered_trade.deal_ticket=0;
      recovered_trade.lifecycle_id=5001;
      recovered_trade.symbol="EURUSD";
      recovered_trade.source=FTS_ANALYTICS_SOURCE_INJECTED_TEST;
      recovered_trade.direction=FTS_ANALYTICS_DIRECTION_SELL;
      recovered_trade.outcome=FTS_ANALYTICS_TRADE_OUTCOME_OPEN;
      recovered_trade.initial_volume=0.20;
      recovered_trade.entry_price=1.20000;
      recovered_trade.open_time=t0;
      recovered_trade.sample_time=t1;
      recovered_trade.closed=false;
      recovered_trade.recovered_position=true;
      recovered_trade.valid=true;

      SFTSAnalyticsRegistryOperationResult recovered_result;
      recovered_result.Reset();
      assert.IsTrue("scenario_c_recovered_trade_sample_added",
                    collector.AddTradeSample(recovered_trade,recovered_result,err),"err="+err);
     }

//+------------------------------------------------------------------+
//| Reconstruction: read back ONLY from the collector (CopyTradeSamples/ |
//| CopyExecutionSamples), never the local variables above, and rebuild  |
//| each scenario's narrative purely from stored identifiers/fields.     |
//+------------------------------------------------------------------+
   SFTSAnalyticsTradeSample all_trades[];
   int trade_count=0;
   string copy_err="";
   assert.IsTrue("reconstruction_copy_trade_samples",
                 collector.CopyTradeSamples(all_trades,trade_count,copy_err),"err="+copy_err);

   SFTSAnalyticsExecutionSample all_executions[];
   int execution_count=0;
   assert.IsTrue("reconstruction_copy_execution_samples",
                 collector.CopyExecutionSamples(all_executions,execution_count,copy_err),"err="+copy_err);

   assert.AreEqualInt("reconstruction_total_trade_samples",3,trade_count,"");
   assert.AreEqualInt("reconstruction_total_execution_samples",3,execution_count,"");

// --- Scenario A reconstruction ---
   assert.AreEqualInt("THE_CORE_PROOF_scenario_a_trade_rows_for_position",
                      2,
                      CountTradeSamplesByPositionTicket(all_trades,trade_count,pos_a),
                      "Exactly the open+closed TradeSample rows for position_ticket=9001, no more, "+
                      "no fewer -- pure position_ticket correlation, no external state used.");

   assert.AreEqualInt("THE_CORE_PROOF_scenario_a_execution_rows_for_position",
                      2,
                      CountExecutionSamplesByPositionTicket(all_executions,execution_count,pos_a),
                      "Exactly the entry+exit ExecutionSample rows for position_ticket=9001.");

   SFTSAnalyticsTradeSample reconstructed_open;
   const bool found_open=FindTradeSampleByDealTicket(all_trades,trade_count,entry_deal_a,reconstructed_open);
   assert.IsTrue("scenario_a_open_trade_found_by_deal_ticket",found_open,"");
   assert.IsFalse("scenario_a_reconstructed_open_not_closed",reconstructed_open.closed,"");
   assert.AreEqualInt("scenario_a_reconstructed_open_outcome",
                      (int)FTS_ANALYTICS_TRADE_OUTCOME_OPEN,(int)reconstructed_open.outcome,"");

   SFTSAnalyticsTradeSample reconstructed_closed;
   const bool found_closed=FindTradeSampleByDealTicket(all_trades,trade_count,exit_deal_a,reconstructed_closed);
   assert.IsTrue("scenario_a_closed_trade_found_by_deal_ticket",found_closed,"");
   assert.IsTrue("THE_CORE_PROOF_scenario_a_reconstructed_closed_is_closed",reconstructed_closed.closed,"");
   assert.AreEqualInt("scenario_a_reconstructed_outcome_win",
                      (int)FTS_ANALYTICS_TRADE_OUTCOME_WIN,(int)reconstructed_closed.outcome,"");
   assert.AreEqualDouble("scenario_a_reconstructed_entry_price",1.10010,reconstructed_open.entry_price,0.00001,"");
   assert.AreEqualDouble("scenario_a_reconstructed_exit_price",1.10490,reconstructed_closed.exit_price,0.00001,"");
   assert.AreEqualInt("scenario_a_reconstructed_holding_seconds",
                      (int)(t3-t1),(int)reconstructed_closed.holding_time_seconds,"");

// --- Scenario B reconstruction ---
   assert.AreEqualInt("THE_CORE_PROOF_scenario_b_execution_rows_for_order",
                      1,
                      CountExecutionSamplesByOrderTicket(all_executions,execution_count,rejected_order_b),
                      "Exactly one ExecutionSample for the rejected order_ticket=8101.");

   assert.AreEqualInt("THE_CORE_PROOF_scenario_b_no_trade_rows_for_order",
                      0,
                      CountTradeSamplesByOrderTicket(all_trades,trade_count,rejected_order_b),
                      "Zero TradeSample rows correlate to the rejected order -- the diagnostics "+
                      "correctly show 'submitted and rejected' with no subsequent position/trade, "+
                      "reconstructable purely by the absence of a correlating TradeSample.");

// --- Scenario C reconstruction ---
   SFTSAnalyticsTradeSample reconstructed_recovered;
   bool found_recovered=false;
   for(int i=0;i<trade_count;i++)
      if(all_trades[i].position_ticket==pos_c)
        {
         reconstructed_recovered=all_trades[i];
         found_recovered=true;
         break;
        }

   assert.IsTrue("scenario_c_recovered_trade_found",found_recovered,"");
   assert.IsTrue("THE_CORE_PROOF_scenario_c_recovered_flag_reconstructed",
                 reconstructed_recovered.recovered_position,
                 "A recovered position's provenance must be reconstructable purely from the "+
                 "TradeSample's own recovered_position flag, with no join to any RecoverySample "+
                 "required (RecoverySample carries no position_ticket to join by).");
   assert.IsTrue("scenario_c_recovered_order_ticket_is_zero",
                 reconstructed_recovered.order_ticket==0,
                 "Consistent with real recovery provenance: a recovered position was never opened "+
                 "through this session's own order-submission pipeline.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
