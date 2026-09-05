#property strict
#property script_show_confirm false

// Amendment 39 verification -- transaction-driven Lifecycle registration gap.
//
// Root cause (found by static code trace, see docs/institutional-roadmap/00-MASTER-ROADMAP.md
// Amendment 39): CFTSTradeLifecycleEngine's own DEAL_ENTRY_IN handler explicitly skips
// registering a lifecycle for an opening deal, deferring to the tick-driven
// ProcessManagedPosition path (comment: "lifecycle registration remains execution-driven").
// That tick-driven path only runs inside if(risk_result.approved) on a FRESH risk-approved
// candidate -- a pending order that fills later via OnTradeTransaction has no such tick, so no
// lifecycle is ever registered. When the position later closes, GetByPositionTicket() finds
// nothing, the close is archived as UNKNOWN_LIFECYCLE with reconciliation_required=true into an
// IMMUTABLE transaction record, and CurrentReconciliationRequired() scans that history forever --
// permanently gating trading from that point on.
//
// This script proves the mechanism directly against the real, unmodified CFTSTradeLifecycleEngine,
// using REAL deal history (HistoryDealSelect is a native call this class cannot be mocked around),
// obtained from two tiny real trades on the current DEMO account. Scenario 1 reproduces the bug
// (open, no registration, close -> UNKNOWN_LIFECYCLE -> permanent reconciliation_required).
// Scenario 2 proves the fix (open, RegisterManagedPosition() called before the close -- exactly
// what Amendment 39 wires into the live transaction-driven path -- close -> normal, no permanent
// block).
//
// Runs as a Script (OnStart), not the Strategy Tester: finishes in seconds, avoids the multi-hour
// backtest process-survival problem entirely. Self-discovers a weekend-tradeable symbol (crypto
// CFDs typically trade when forex is closed) rather than assuming EURUSD is open.

#include <Trade\Trade.mqh>
#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>

#define TEST_MAGIC 88881234

//+------------------------------------------------------------------+
//| Build deterministic top-level engine configuration (mirrors      |
//| FTS_TradeLifecycleEngine_Test.mq5's BuildLifecycleEngineTestConfig). |
//+------------------------------------------------------------------+
SFTSTradeLifecycleEngineConfig BuildEngineConfig(const ulong magic)
  {
   SFTSTradeLifecycleEngineConfig configuration;
   configuration.SetDefaults();

   configuration.lifecycle.magic_number=magic;

   configuration.auto_start=false;
   configuration.require_running_for_registration=true;
   configuration.require_running_for_observation=true;
   configuration.require_running_for_transactions=true;
   configuration.fail_on_analytics_desynchronization=true;
   configuration.fail_on_reconciliation_warning=false;
   configuration.allow_queries_while_stopped=true;
   configuration.minimum_observation_interval_milliseconds=50;
   configuration.minimum_snapshot_interval_milliseconds=50;

   return(configuration);
  }

//+------------------------------------------------------------------+
//| Try candidate symbols until one accepts a real minimal BUY.      |
//| Returns "" if none are tradeable right now.                      |
//+------------------------------------------------------------------+
string OpenFirstTradeableSymbol(CTrade &trade,const ulong magic,ulong &out_order_ticket,
                                 ulong &out_deal_ticket,ulong &out_position_ticket,
                                 double &out_volume,string &detail)
  {
   string candidates[]={"BTCUSD","BTCUSD.","BTCUSDm","BTCUSD#","ETHUSD","ETHUSD.","ETHUSDm",
                        "LTCUSD","XRPUSD","BCHUSD","EURUSD"};

   for(int i=0;i<ArraySize(candidates);i++)
     {
      const string symbol=candidates[i];

      if(!SymbolSelect(symbol,true))
         continue;

      MqlTick tick;
      if(!SymbolInfoTick(symbol,tick) || tick.bid<=0.0 || tick.ask<=0.0)
         continue;

      const long trade_mode=SymbolInfoInteger(symbol,SYMBOL_TRADE_MODE);
      if(trade_mode==SYMBOL_TRADE_MODE_DISABLED || trade_mode==SYMBOL_TRADE_MODE_CLOSEONLY)
         continue;

      const double volume_min=SymbolInfoDouble(symbol,SYMBOL_VOLUME_MIN);
      const double volume=(volume_min>0.0) ? volume_min : 0.01;

      trade.SetExpertMagicNumber(magic);
      trade.SetTypeFilling(ORDER_FILLING_FOK);

      ResetLastError();
      if(trade.Buy(volume,symbol,0.0,0.0,0.0,"FTS_Scenario_LifecycleRegistrationGap"))
        {
         out_order_ticket=trade.ResultOrder();
         out_deal_ticket=trade.ResultDeal();
         out_volume=volume;

         if(!PositionSelect(symbol))
           {
            detail=StringFormat("Buy succeeded on %s but PositionSelect failed after.",symbol);
            return("");
           }

         out_position_ticket=(ulong)PositionGetInteger(POSITION_TICKET);
         return(symbol);
        }

      detail=StringFormat("%s rejected: retcode=%d (%s)",symbol,trade.ResultRetcode(),
                           trade.ResultRetcodeDescription());
     }

   return("");
  }

//+------------------------------------------------------------------+
//| Build a hand-constructed MqlTradeTransaction for a deal.          |
//+------------------------------------------------------------------+
void BuildDealTransaction(const ulong deal_ticket,const ulong order_ticket,
                          const ulong position_ticket,const string symbol,
                          MqlTradeTransaction &transaction)
  {
   ZeroMemory(transaction);
   transaction.type=TRADE_TRANSACTION_DEAL_ADD;
   transaction.deal=deal_ticket;
   transaction.order=order_ticket;
   transaction.position=position_ticket;
   transaction.symbol=symbol;
  }

//+------------------------------------------------------------------+
//| Hand-build a valid SFTSManagedPosition from the live position,   |
//| representing a recovery-style registration (no execution         |
//| provenance from the strategy's own Risk/Execution pipeline --     |
//| this test placed the order directly, exactly like a real          |
//| pending-limit fill that arrived with no prior tick-driven          |
//| registration).                                                    |
//+------------------------------------------------------------------+
bool BuildManagedPositionFromLive(const string symbol,const ulong position_ticket,
                                  const ENUM_TIMEFRAMES timeframe,
                                  SFTSManagedPosition &managed_position,string &error_message)
  {
   managed_position.Reset();

   if(!PositionSelectByTicket(position_ticket))
     {
      error_message="PositionSelectByTicket failed for live position.";
      return(false);
     }

   const double entry_price=PositionGetDouble(POSITION_PRICE_OPEN);
   const double volume=PositionGetDouble(POSITION_VOLUME);
   const long position_type=PositionGetInteger(POSITION_TYPE);
   const double point=SymbolInfoDouble(symbol,SYMBOL_POINT);
   const int digits=(int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);
   const double stop_distance=MathMax(point*50.0,entry_price*0.001);

   managed_position.managed_position_id=position_ticket;
   managed_position.execution_record_id=1;
   managed_position.execution_id=1;
   managed_position.candidate_id=1;
   managed_position.risk_decision_id=1;

   managed_position.position_ticket=position_ticket;
   managed_position.opening_order_ticket=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
   managed_position.opening_deal_ticket=0;

   managed_position.symbol=symbol;
   managed_position.timeframe=timeframe;
   managed_position.direction=(position_type==POSITION_TYPE_BUY) ?
      FTS_POSITION_DIRECTION_BUY : FTS_POSITION_DIRECTION_SELL;
   managed_position.state=FTS_MANAGED_POSITION_RECOVERED;

   managed_position.initial_volume=volume;
   managed_position.current_volume=volume;
   managed_position.realized_closed_volume=0.0;

   managed_position.initial_entry_price=NormalizeDouble(entry_price,digits);
   managed_position.current_price=managed_position.initial_entry_price;

   managed_position.initial_stop_loss=(managed_position.direction==FTS_POSITION_DIRECTION_BUY) ?
      NormalizeDouble(entry_price-stop_distance,digits) :
      NormalizeDouble(entry_price+stop_distance,digits);
   managed_position.current_stop_loss=managed_position.initial_stop_loss;

   managed_position.initial_risk_distance_price=MathAbs(
      managed_position.initial_entry_price-managed_position.initial_stop_loss);

   managed_position.registration_time=TimeCurrent();
   managed_position.broker_open_time=(datetime)PositionGetInteger(POSITION_TIME);
   managed_position.last_refresh_time=TimeCurrent();

   managed_position.execution_provenance_valid=false;
   managed_position.broker_position_present=true;
   managed_position.recovered=true;
   managed_position.reconciliation_required=false;
   managed_position.active=true;
   managed_position.closed=false;
   managed_position.valid=true;

   managed_position.comment="FTS_Scenario_LifecycleRegistrationGap synthetic recovery registration";

   return(true);
  }

void OnStart()
  {
   for(int wait_attempt=0;wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED);wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_LifecycleRegistrationGap");
   CTrade trade;
   trade.SetTypeFilling(ORDER_FILLING_FOK);

   const ENUM_TIMEFRAMES test_timeframe=PERIOD_M15;

   //=====================================================================
   // Scenario 1 -- reproduce the bug: open, no lifecycle registration,
   // close -> UNKNOWN_LIFECYCLE -> permanent reconciliation_required.
   //=====================================================================
   ulong s1_order=0,s1_deal=0,s1_position=0;
   double s1_volume=0.0;
   string s1_detail="";

   const string s1_symbol=OpenFirstTradeableSymbol(trade,TEST_MAGIC+1,s1_order,s1_deal,s1_position,s1_volume,s1_detail);

   if(s1_symbol=="")
     {
      assert.Fail("Scenario1_SymbolOpen",
                  "No weekend-tradeable symbol accepted a market order. Last attempt: "+s1_detail);

      string report_error="";
      CFTSTestResultReporter reporter;
      reporter.Report(assert,report_error);
      return;
     }

   assert.IsTrue("Scenario1_SymbolOpen",s1_position!=0,
                StringFormat("symbol=%s order=%I64u deal=%I64u position=%I64u",
                             s1_symbol,s1_order,s1_deal,s1_position));

   CFTSTradeLifecycleEngine engine1;
   SFTSTradeLifecycleEngineConfig config1=BuildEngineConfig(TEST_MAGIC+1);
   string err="";

   bool engine1_ready=
      engine1.Configure(config1,err) &&
      engine1.Initialize(s1_symbol,test_timeframe,config1,err) &&
      engine1.Start(err);

   assert.IsTrue("Scenario1_EngineStarts",engine1_ready,err);

   if(engine1_ready)
     {
      MqlTradeTransaction open_tx;
      MqlTradeRequest request; ZeroMemory(request);
      MqlTradeResult broker_result; ZeroMemory(broker_result);
      request.symbol=s1_symbol;
      request.magic=TEST_MAGIC+1;

      BuildDealTransaction(s1_deal,s1_order,s1_position,s1_symbol,open_tx);

      SFTSTradeLifecycleIntegratedResult open_result;
      open_result.Reset();
      err="";

      const bool open_ok=engine1.ProcessTradeTransaction(open_tx,request,broker_result,open_result,err);
      assert.IsTrue("Scenario1_OpenDealProcessed",open_ok,err);

      assert.IsTrue("Scenario1_OpenClassifiedAsObserved",
                    open_result.transaction_result.result==FTS_TRADE_LIFECYCLE_TRANSACTION_OPEN_OBSERVED,
                    StringFormat("actual result=%d",(int)open_result.transaction_result.result));

      ResetLastError();
      const bool closed=trade.PositionClose(s1_symbol);
      assert.IsTrue("Scenario1_PositionCloses",closed,
                    StringFormat("retcode=%d (%s)",trade.ResultRetcode(),trade.ResultRetcodeDescription()));

      if(closed)
        {
         const ulong s1_close_deal=trade.ResultDeal();

         MqlTradeTransaction close_tx;
         BuildDealTransaction(s1_close_deal,s1_order,s1_position,s1_symbol,close_tx);

         SFTSTradeLifecycleIntegratedResult close_result;
         close_result.Reset();
         err="";

         const bool close_ok=engine1.ProcessTradeTransaction(close_tx,request,broker_result,close_result,err);
         assert.IsTrue("Scenario1_CloseDealProcessed",close_ok,err);

         assert.IsTrue("Scenario1_CloseClassifiedUnknownLifecycle",
                       close_result.transaction_result.result==
                          FTS_TRADE_LIFECYCLE_TRANSACTION_UNKNOWN_LIFECYCLE,
                       StringFormat("actual result=%d (expected UNKNOWN_LIFECYCLE) -- this IS the bug reproducing",
                                    (int)close_result.transaction_result.result));

         SFTSTradeLifecycleHealth health1;
         health1.Reset();
         string reconciliation_err="";
         const bool query_ok=engine1.GetHealth(health1,reconciliation_err);

         assert.IsTrue("Scenario1_ReconciliationQueryWorks",query_ok,reconciliation_err);
         assert.IsTrue("Scenario1_PermanentReconciliationRequiredReproduced",health1.reconciliation_required,
                       "This is the exact permanent-block condition that causes trading=closed forever "+
                       "in the live system after Amendment 39's diagnosed gap.");
        }

      err="";
      engine1.Shutdown(err);
     }

   //=====================================================================
   // Scenario 2 -- prove the fix: open, RegisterManagedPosition() called
   // before the close (mirrors Amendment 39's live wiring), close ->
   // normal classification, CurrentReconciliationRequired stays false.
   //=====================================================================
   ulong s2_order=0,s2_deal=0,s2_position=0;
   double s2_volume=0.0;
   string s2_detail="";

   const string s2_symbol=OpenFirstTradeableSymbol(trade,TEST_MAGIC+2,s2_order,s2_deal,s2_position,s2_volume,s2_detail);

   assert.IsTrue("Scenario2_SymbolOpen",s2_symbol!="",
                StringFormat("last attempt detail: %s",s2_detail));

   if(s2_symbol!="")
     {
      CFTSTradeLifecycleEngine engine2;
      SFTSTradeLifecycleEngineConfig config2=BuildEngineConfig(TEST_MAGIC+2);
      err="";

      bool engine2_ready=
         engine2.Configure(config2,err) &&
         engine2.Initialize(s2_symbol,test_timeframe,config2,err) &&
         engine2.Start(err);

      assert.IsTrue("Scenario2_EngineStarts",engine2_ready,err);

      if(engine2_ready)
        {
         MqlTradeTransaction open_tx2;
         MqlTradeRequest request2; ZeroMemory(request2);
         MqlTradeResult broker_result2; ZeroMemory(broker_result2);
         request2.symbol=s2_symbol;
         request2.magic=TEST_MAGIC+2;

         BuildDealTransaction(s2_deal,s2_order,s2_position,s2_symbol,open_tx2);

         SFTSTradeLifecycleIntegratedResult open_result2;
         open_result2.Reset();
         err="";

         const bool open_ok2=engine2.ProcessTradeTransaction(open_tx2,request2,broker_result2,open_result2,err);
         assert.IsTrue("Scenario2_OpenDealProcessed",open_ok2,err);

         SFTSManagedPosition managed_position;
         string build_err="";
         const bool built=BuildManagedPositionFromLive(s2_symbol,s2_position,test_timeframe,
                                                        managed_position,build_err);
         assert.IsTrue("Scenario2_ManagedPositionBuilt",built,build_err);

         if(built)
           {
            SFTSTradeLifecycle registered_lifecycle;
            registered_lifecycle.Reset();
            SFTSTradeLifecycleRegistrationResult registration_result;
            registration_result.Reset();
            err="";

            const bool registered=engine2.RegisterManagedPosition(
               managed_position,registered_lifecycle,registration_result,err);

            assert.IsTrue("Scenario2_FixRegistersLifecycle",registered,
                         StringFormat("err=%s hard_veto=%s",err,
                                      registration_result.hard_veto?"true":"false"));

            ResetLastError();
            const bool closed2=trade.PositionClose(s2_symbol);
            assert.IsTrue("Scenario2_PositionCloses",closed2,
                          StringFormat("retcode=%d (%s)",trade.ResultRetcode(),
                                       trade.ResultRetcodeDescription()));

            if(closed2)
              {
               const ulong s2_close_deal=trade.ResultDeal();

               MqlTradeTransaction close_tx2;
               BuildDealTransaction(s2_close_deal,s2_order,s2_position,s2_symbol,close_tx2);

               SFTSTradeLifecycleIntegratedResult close_result2;
               close_result2.Reset();
               err="";

               const bool close_ok2=engine2.ProcessTradeTransaction(
                  close_tx2,request2,broker_result2,close_result2,err);
               assert.IsTrue("Scenario2_CloseDealProcessed",close_ok2,err);

               assert.IsFalse("Scenario2_CloseNotUnknownLifecycle",
                              close_result2.transaction_result.result==
                                 FTS_TRADE_LIFECYCLE_TRANSACTION_UNKNOWN_LIFECYCLE,
                              StringFormat("actual result=%d -- fix prevents UNKNOWN_LIFECYCLE classification",
                                           (int)close_result2.transaction_result.result));

               SFTSTradeLifecycleHealth health2;
               health2.Reset();
               string reconciliation_err2="";
               const bool query_ok2=engine2.GetHealth(health2,reconciliation_err2);

               assert.IsTrue("Scenario2_ReconciliationQueryWorks",query_ok2,reconciliation_err2);
               assert.IsFalse("Scenario2_FixPreventsPermanentBlock",health2.reconciliation_required,
                             "Proves Amendment 39's fix: registering the lifecycle before the close "+
                             "means the close never becomes an unmatched UNKNOWN_LIFECYCLE incident, "+
                             "so trading is never permanently gated.");
              }
           }

         err="";
         engine2.Shutdown(err);
        }
     }

   string report_error="";
   CFTSTestResultReporter reporter;
   reporter.Report(assert,report_error);

   PrintFormat("FTS_Scenario_LifecycleRegistrationGap complete. pass=%d fail=%d total=%d",
               assert.PassCount(),assert.FailCount(),assert.TotalCount());
  }
