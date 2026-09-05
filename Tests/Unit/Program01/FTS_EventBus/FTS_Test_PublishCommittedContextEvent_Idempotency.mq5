#property strict
#property script_show_confirm false

// Program 2, Phase 12 — first real (non-demonstration) test against Program 1's committed code.
// Proves the *intended* idempotency guarantee of CFTSEventBus::PublishCommittedContextEvent(): the
// same fingerprint published twice for the SAME event type is correctly suppressed as a duplicate on
// the second call. This is the positive-path counterpart to
// Tests/Regression/FTS_Test_Regression_EventBusDedupByFingerprintOnly.mq5's negative-path proof (that
// the *same* fingerprint reused across DIFFERENT event types is incorrectly suppressed) -- together
// the two tests fully characterize this method's real dedup behavior: correct within one event type,
// requires a composite key across event types.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_PublishCommittedContextEvent_Idempotency");

   CFTSEventBus bus;
   SFTSEventBusConfig bus_config;
   bus_config.SetDefaults();

   string error_message="";
   bool bus_initialized=bus.Initialize(bus_config,NULL,NULL,NULL,error_message);
   assert.IsTrue("event_bus_initializes",bus_initialized,error_message);

   const string fingerprint="FTS_TEST_FIXTURE_IDEMPOTENCY_FINGERPRINT";

   SFTSEvent first_event;
   first_event.Reset();
   first_event.source="FTS_Test_PublishCommittedContextEvent_Idempotency";
   bool first_duplicate=false;
   bool first_published=bus.PublishCommittedContextEvent(
      fingerprint,FTS_EVENT_FVG_COMMITTED,first_event,first_duplicate,error_message);
   assert.IsTrue("first_publish_of_fingerprint_succeeds",first_published,error_message);
   assert.IsFalse("first_publish_of_fingerprint_not_a_duplicate",first_duplicate);

   SFTSEvent second_event;
   second_event.Reset();
   second_event.source="FTS_Test_PublishCommittedContextEvent_Idempotency";
   bool second_duplicate=false;
   bool second_published=bus.PublishCommittedContextEvent(
      fingerprint,FTS_EVENT_FVG_COMMITTED,second_event,second_duplicate,error_message);
   assert.IsTrue("second_publish_of_same_fingerprint_same_type_still_returns_true",
                second_published,error_message);
   assert.IsTrue("second_publish_of_same_fingerprint_same_type_correctly_flagged_duplicate",
                second_duplicate,
                "This is the intended idempotency guarantee: re-publishing an identical fingerprint "+
                "for the identical event type must be suppressed, not re-delivered to subscribers.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
