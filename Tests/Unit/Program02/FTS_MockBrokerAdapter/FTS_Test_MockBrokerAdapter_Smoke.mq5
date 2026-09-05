#property strict
#property script_show_confirm false

// Program 2, Phase 08 — mock broker adapter smoke test.
// Demonstrates the mock mechanism against a small, test-owned "order-placing code path" -- not a real
// production call site, since no production file currently accepts an injected broker adapter (see
// FTS_MockBrokerAdapter.mqh's header comment; that seam is Program 14's future scope).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Tests/Framework/FTS_MockBrokerAdapter.mqh>

// A minimal stand-in for "some future injectable order-placing code path" -- takes the mock adapter
// as an explicit dependency, exactly the pattern Program 14 would need to introduce in real
// production files for this mock to become useful there.
bool DemoPlaceMarketOrder(CFTSMockBrokerAdapter &broker,const string symbol,const double volume)
  {
   MqlTradeRequest request;
   ZeroMemory(request);
   request.action = TRADE_ACTION_DEAL;
   request.symbol = symbol;
   request.volume = volume;
   request.price  = 1.0;
   request.comment= "FTS_Test_MockBrokerAdapter_Smoke";

   MqlTradeResult result;
   return(broker.MockOrderSend(request,result));
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MockBrokerAdapter_Smoke");

   CFTSMockBrokerAdapter broker;

   bool accepted=DemoPlaceMarketOrder(broker,"EURUSD",0.10);
   assert.IsTrue("demo_order_accepted_by_default_canned_result",accepted);
   assert.AreEqualInt("one_call_recorded",1,broker.CallCount());

   SFTSMockBrokerCallRecord record;
   bool got_record=broker.GetCall(0,record);
   assert.IsTrue("call_record_is_readable",got_record);
   assert.AreEqualString("recorded_call_type_is_order_send","OrderSend",record.call_type);
   assert.AreEqualString("recorded_symbol_matches_request","EURUSD",record.symbol);
   assert.AreEqualDouble("recorded_volume_matches_request",0.10,record.volume);

   // Configure a rejection and prove the mock returns it instead of always succeeding.
   MqlTradeResult rejection;
   ZeroMemory(rejection);
   rejection.retcode=TRADE_RETCODE_INVALID_VOLUME;
   broker.SetNextOrderSendResult(rejection);

   bool second_accepted=DemoPlaceMarketOrder(broker,"EURUSD",999999.0);
   assert.IsFalse("demo_order_rejected_when_mock_configured_to_reject",second_accepted);
   assert.AreEqualInt("two_calls_recorded_total",2,broker.CallCount());

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
