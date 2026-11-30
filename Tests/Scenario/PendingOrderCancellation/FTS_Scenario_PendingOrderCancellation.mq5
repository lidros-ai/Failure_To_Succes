#property strict
#ifndef FTS_PENDING_TEST_EA
#property script_show_confirm false
#endif

// Tester-only Amendment 40 verification -- simulated pending-order cancellation.
//
// ENTRY-ORDER-LIFECYCLE-GAP.md §1-2/§3.5 found no code path anywhere that sends a
// TRADE_ACTION_REMOVE request to cancel a stale pending order -- Amendment 40 built one
// (Execution/FTS_TradeExecutionEngine.mqh, CFTSTradeExecutionEngine::CancelPendingOrder()) and
// wired it into the tick router (Integration/FTS_SystemIntegrationEngine.mqh,
// RefreshStandingCandidates()). This script proves the cancellation primitive itself works
// against a real broker-resting pending order, directly (not via the full candidate-expiration
// wiring, which needs many simulated bars to reproduce quickly) -- the highest-risk new code in
// that amendment, since it sends a real order-removal request.
//
// Scenario 1: places a real BUY LIMIT far below market (so it rests, not fills), cancels it via
// CancelPendingOrder(), confirms OrderSelect() no longer finds it. Scenario 2: proves the
// already-flagged race (ENTRY-ORDER-LIFECYCLE-GAP.md §3.5) is handled safely -- cancelling a
// ticket that is already gone (simulated by cancelling the same ticket twice) returns success
// with already_resolved=true rather than an error, both via the live OrderSelect race path and
// via the duplicate-guard history path.

#include <Trade\Trade.mqh>
#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>

#define TEST_MAGIC 88883456

//+------------------------------------------------------------------+
//| Try candidate symbols until one accepts a real pending BUY LIMIT  |
//| resting well below market (so it does not fill).                  |
//+------------------------------------------------------------------+
string OpenFirstTradeablePendingOrder(CTrade &trade,ulong &out_order_ticket,string &detail)
  {
   if(!MQLInfoInteger(MQL_TESTER)) return("");
   string candidates[]={_Symbol};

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

      const double point=SymbolInfoDouble(symbol,SYMBOL_POINT);
      const int digits=(int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);
      const int stop_level=(int)SymbolInfoInteger(symbol,SYMBOL_TRADE_STOPS_LEVEL);
      const double min_distance=MathMax((double)stop_level,50.0)*point;

      // Rest well below both the minimum broker distance and market, so it never fills.
      const double limit_price=NormalizeDouble(tick.bid-MathMax(min_distance*10.0,tick.bid*0.05),digits);

      trade.SetExpertMagicNumber(TEST_MAGIC);
      trade.SetTypeFilling(ORDER_FILLING_FOK);

      ResetLastError();
      if(trade.BuyLimit(volume,limit_price,symbol,0.0,0.0,ORDER_TIME_GTC,0,
                        "FTS_Scenario_PendingOrderCancellation"))
        {
         out_order_ticket=trade.ResultOrder();
         return(symbol);
        }

      detail=StringFormat("%s BuyLimit rejected: retcode=%d (%s)",symbol,trade.ResultRetcode(),
                           trade.ResultRetcodeDescription());
     }

   return("");
  }

void OnStart()
  {
   // This regression is permitted to mutate simulated tester orders only.
   // Refuse chart/script execution even on a demo trading account.
   if(!MQLInfoInteger(MQL_TESTER))
     {
      Print("FTS pending-cancellation regression requires Strategy Tester.");
      return;
     }
   for(int wait_attempt=0;wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED);wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_PendingOrderCancellation");
   CTrade trade;

   ulong order_ticket=0;
   string detail="";

   const string symbol=OpenFirstTradeablePendingOrder(trade,order_ticket,detail);

   assert.IsTrue("PendingOrderPlaced",symbol!="",
                StringFormat("last attempt detail: %s",detail));

   if(symbol=="")
     {
      string report_error="";
      CFTSTestResultReporter reporter;
      reporter.Report(assert,report_error);
      return;
     }

   assert.IsTrue("OrderSelectFindsPendingOrderBeforeCancel",OrderSelect(order_ticket),
                StringFormat("ticket=%I64u",order_ticket));

   SFTSTradeExecutionConfig config;
   config.SetDefaults();
   config.magic_number=TEST_MAGIC;

   CFTSTradeExecutionEngine engine;
   string err="";

   const bool ready=
      engine.Configure(symbol,PERIOD_M15,config,err) &&
      engine.Initialize(err) &&
      engine.Start(err);

   assert.IsTrue("ExecutionEngineStarts",ready,err);

   if(ready)
     {
      //=====================================================================
      // Scenario 1 -- cancel a genuinely live pending order.
      //=====================================================================
      SFTSExecutionCancelIntent intent;
      intent.Reset();
      intent.intent_id=1;
      intent.candidate_id=1;
      intent.order_ticket=order_ticket;
      intent.symbol=symbol;
      intent.creation_time=TimeCurrent();
      intent.expiration_time=0;
      intent.valid=true;

      SFTSExecutionCancelResult result;
      result.Reset();
      err="";

      const bool cancelled=engine.CancelPendingOrder(intent,result,err);
      assert.IsTrue("CancelPendingOrderSucceeds",cancelled,
                   StringFormat("err=%s retcode=%u attempts=%u",err,result.broker_retcode,result.attempts));

      assert.IsTrue("CancelResultReportsCancelled",result.cancelled,
                   StringFormat("already_resolved=%s order_was_pending=%s",
                                result.already_resolved?"true":"false",
                                result.order_was_pending?"true":"false"));

      assert.IsTrue("CancelResultReportsOrderWasPending",result.order_was_pending,"");

      assert.IsFalse("OrderSelectNoLongerFindsCancelledOrder",OrderSelect(order_ticket),
                     StringFormat("ticket=%u still selectable after cancellation",order_ticket));

      //=====================================================================
      // Scenario 2 -- the flagged race: cancelling an already-resolved ticket
      // (duplicate-guard path -- same ticket, second call).
      //=====================================================================
      SFTSExecutionCancelResult duplicate_result;
      duplicate_result.Reset();
      err="";

      const bool duplicate_ok=engine.CancelPendingOrder(intent,duplicate_result,err);
      assert.IsTrue("DuplicateCancelIsSafeNoOp",duplicate_ok,err);
      assert.IsTrue("DuplicateCancelReportsAlreadyResolved",duplicate_result.already_resolved,"");
      assert.IsTrue("DuplicateCancelReportsCancelled",duplicate_result.cancelled,"");

      //=====================================================================
      // Scenario 3 -- the flagged race via the live OrderSelect path (a
      // fabricated ticket that was never live -- simulates the order having
      // filled/been removed by something else before this call ran).
      //=====================================================================
      SFTSExecutionCancelIntent race_intent;
      race_intent.Reset();
      race_intent.intent_id=2;
      race_intent.candidate_id=2;
      race_intent.order_ticket=order_ticket+999999; // never a real, live ticket
      race_intent.symbol=symbol;
      race_intent.creation_time=TimeCurrent();
      race_intent.expiration_time=0;
      race_intent.valid=true;

      SFTSExecutionCancelResult race_result;
      race_result.Reset();
      err="";

      const bool race_ok=engine.CancelPendingOrder(race_intent,race_result,err);
      assert.IsTrue("RaceAgainstNonLiveTicketIsSafe",race_ok,err);
      assert.IsTrue("RaceResultReportsAlreadyResolved",race_result.already_resolved,"");
      assert.IsFalse("RaceResultReportsOrderWasNotPending",race_result.order_was_pending,"");

      err="";
      engine.Shutdown(err);
     }

   string report_error="";
   CFTSTestResultReporter reporter;
   reporter.Report(assert,report_error);

   PrintFormat("FTS_Scenario_PendingOrderCancellation complete. pass=%d fail=%d total=%d",
               assert.PassCount(),assert.FailCount(),assert.TotalCount());
  }
