#property strict
#property script_show_confirm false

// Program 2, Phase 10 — permanent regression test for a real defect found during Program 1:
// CFTSEventBus::PublishCommittedContextEvent() (Core/FTS_EventBus.mqh) dedups purely on the
// `fingerprint` string parameter -- it never inspects `event_type`. A zone's fingerprint is built from
// immutable geometry and stays constant across its lifecycle, so passing it unmodified for a FILLED or
// INVALIDATED event after COMMITTED already used it is silently swallowed as a false "duplicate".
//
// The production fix (FairValueGap/FTS_FairValueGapEngine.mqh's PublishZoneEvent()) does not change
// this shared EventBus method -- it changes what FVG passes to it, combining the zone's fingerprint
// with the event type into a composite key (StringFormat("%s|%d", zone.fingerprint, (int)event_type)).
// This test proves both halves of that fact directly against the real, unmodified EventBus method:
// (1) the raw defect is still genuinely present at the primitive layer -- a bare fingerprint reused
//     across two event types IS incorrectly suppressed as a duplicate; and
// (2) the documented composite-key workaround pattern reliably avoids it.
//
// This is the correct regression boundary for this defect: PublishZoneEvent() itself is a private
// method and cannot be called directly from a test, so this test protects the underlying contract
// every future publisher of this pattern (this project's own "no placeholders, one owner per concept"
// discipline extends to test coverage too) must rely on, rather than re-deriving FVG's own internals.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Regression_EventBusDedupByFingerprintOnly");

   CFTSEventBus bus;
   SFTSEventBusConfig bus_config;
   bus_config.SetDefaults();

   string error_message="";
   bool bus_initialized=bus.Initialize(bus_config,NULL,NULL,NULL,error_message);
   assert.IsTrue("event_bus_initializes",bus_initialized,error_message);

   const string bare_fingerprint="FTS_TEST_FIXTURE_REGRESSION_BARE_FINGERPRINT";

   SFTSEvent committed_event;
   committed_event.Reset();
   committed_event.source="FTS_Test_Regression_EventBusDedupByFingerprintOnly";
   bool duplicate_suppressed_1=false;
   bool published_1=bus.PublishCommittedContextEvent(
      bare_fingerprint,FTS_EVENT_FVG_COMMITTED,committed_event,duplicate_suppressed_1,error_message);
   assert.IsTrue("first_publish_with_bare_fingerprint_succeeds",published_1,error_message);
   assert.IsFalse("first_publish_with_bare_fingerprint_not_flagged_duplicate",duplicate_suppressed_1);

   SFTSEvent filled_event;
   filled_event.Reset();
   filled_event.source="FTS_Test_Regression_EventBusDedupByFingerprintOnly";
   bool duplicate_suppressed_2=false;
   bool published_2=bus.PublishCommittedContextEvent(
      bare_fingerprint,FTS_EVENT_FVG_FILLED,filled_event,duplicate_suppressed_2,error_message);
   assert.IsTrue("second_publish_with_same_bare_fingerprint_still_returns_true",published_2,error_message);

   // THIS is the defect this test exists to document and guard: reusing a bare fingerprint across two
   // different event types is incorrectly swallowed as a duplicate by the raw EventBus method. If this
   // assertion ever starts failing, it means the underlying EventBus dedup behavior changed -- which
   // would be worth knowing, since every production caller's composite-key workaround (below) was
   // written assuming this exact primitive behavior.
   assert.IsTrue("raw_eventbus_still_dedups_by_fingerprint_only_confirming_why_the_workaround_is_needed",
                duplicate_suppressed_2,
                "If this fails, CFTSEventBus::PublishCommittedContextEvent()'s dedup key changed -- "+
                "re-verify every production caller's composite-key pattern is still necessary.");

   // Now prove the actual production workaround pattern -- composite key -- avoids the collision.
   const string composite_key_committed=StringFormat("%s|%d",bare_fingerprint,(int)FTS_EVENT_FVG_COMMITTED);
   const string composite_key_filled=StringFormat("%s|%d",bare_fingerprint,(int)FTS_EVENT_FVG_FILLED);

   SFTSEvent composite_committed_event;
   composite_committed_event.Reset();
   composite_committed_event.source="FTS_Test_Regression_EventBusDedupByFingerprintOnly";
   bool composite_duplicate_1=false;
   bus.PublishCommittedContextEvent(
      composite_key_committed,FTS_EVENT_FVG_COMMITTED,composite_committed_event,composite_duplicate_1,error_message);

   SFTSEvent composite_filled_event;
   composite_filled_event.Reset();
   composite_filled_event.source="FTS_Test_Regression_EventBusDedupByFingerprintOnly";
   bool composite_duplicate_2=false;
   bool composite_published_2=bus.PublishCommittedContextEvent(
      composite_key_filled,FTS_EVENT_FVG_FILLED,composite_filled_event,composite_duplicate_2,error_message);

   assert.IsTrue("composite_key_publish_succeeds",composite_published_2,error_message);
   assert.IsFalse("composite_key_pattern_avoids_the_false_duplicate",composite_duplicate_2);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
