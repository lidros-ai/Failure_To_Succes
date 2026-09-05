#ifndef __FTS_MOCK_BROKER_ADAPTER_MQH__
#define __FTS_MOCK_BROKER_ADAPTER_MQH__

// Program 2, Phase 08 — mock/controlled substitute for broker-facing operations.
//
// Honest scope limit, confirmed by direct code read during Program 1 (repository audit Finding 1)
// and re-confirmed while building this file: `Position/FTS_PositionManagementEngine.mqh` calls the
// built-in `OrderSend()`/`OrderCheck()` directly, with no injectable seam. This mock cannot be wired
// into that file today -- doing so is Program 14's own scope (Broker Execution Authority
// Consolidation, gated by Discovery Item D4). What this file provides now is the mock mechanism
// itself, proven correct in isolation, ready for Program 14 to route real call sites through once an
// injectable seam exists there. Using it today means writing a test's *own* order-placing code path
// against this mock (as this program's own smoke test does) -- not redirecting existing production
// broker calls, which do not yet have anywhere to be redirected to.

struct SFTSMockBrokerCallRecord
  {
   string   call_type;     // "OrderSend", "OrderCheck", "PositionGetDouble", etc.
   string   symbol;
   double   volume;
   double   price;
   string   comment;
   datetime call_time;
  };

class CFTSMockBrokerAdapter
  {
private:
   SFTSMockBrokerCallRecord m_calls[];

   bool     m_next_order_send_result_set;
   MqlTradeResult m_next_order_send_result;

   bool     m_next_order_check_result_set;
   MqlTradeCheckResult m_next_order_check_result;

   void RecordCall(const string call_type,const MqlTradeRequest &request)
     {
      int index=ArraySize(m_calls);
      ArrayResize(m_calls,index+1);
      m_calls[index].call_type = call_type;
      m_calls[index].symbol    = request.symbol;
      m_calls[index].volume    = request.volume;
      m_calls[index].price     = request.price;
      m_calls[index].comment   = request.comment;
      m_calls[index].call_time = TimeCurrent();
     }

public:
                     CFTSMockBrokerAdapter()
     {
      ArrayResize(m_calls,0);
      m_next_order_send_result_set  = false;
      m_next_order_check_result_set = false;
     }

   void Reset()
     {
      ArrayResize(m_calls,0);
      m_next_order_send_result_set  = false;
      m_next_order_check_result_set = false;
     }

   int CallCount() const { return(ArraySize(m_calls)); }

   bool GetCall(const int index,SFTSMockBrokerCallRecord &out) const
     {
      if(index<0 || index>=ArraySize(m_calls))
         return(false);
      out=m_calls[index];
      return(true);
     }

   // Configure the canned result the next MockOrderSend() call returns, so a test can exercise both
   // a broker-accepts and a broker-rejects path without ever touching a real/demo trade context.
   void SetNextOrderSendResult(const MqlTradeResult &result)
     {
      m_next_order_send_result=result;
      m_next_order_send_result_set=true;
     }

   void SetNextOrderCheckResult(const MqlTradeCheckResult &result)
     {
      m_next_order_check_result=result;
      m_next_order_check_result_set=true;
     }

   // Mirrors OrderSend(const MqlTradeRequest&, MqlTradeResult&)'s call shape. Never calls the real
   // broker. Returns the previously configured canned result, or a zeroed default if none was set.
   bool MockOrderSend(const MqlTradeRequest &request,MqlTradeResult &result)
     {
      RecordCall("OrderSend",request);

      if(m_next_order_send_result_set)
        {
         result=m_next_order_send_result;
         m_next_order_send_result_set=false;
         return(result.retcode==TRADE_RETCODE_DONE);
        }

      ZeroMemory(result);
      result.retcode=TRADE_RETCODE_DONE;
      return(true);
     }

   // Mirrors OrderCheck(const MqlTradeRequest&, MqlTradeCheckResult&)'s call shape. Never calls the
   // real broker.
   bool MockOrderCheck(const MqlTradeRequest &request,MqlTradeCheckResult &result)
     {
      RecordCall("OrderCheck",request);

      if(m_next_order_check_result_set)
        {
         result=m_next_order_check_result;
         m_next_order_check_result_set=false;
         return(result.retcode==0 || result.retcode==TRADE_RETCODE_DONE);
        }

      ZeroMemory(result);
      result.retcode=0;
      return(true);
     }
  };

#endif
