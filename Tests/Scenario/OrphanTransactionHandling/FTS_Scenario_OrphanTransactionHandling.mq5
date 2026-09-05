#property strict
#property script_show_confirm false

// Program 17, Phase 06 -- orphan-transaction handling audit for
// Core/FTS_OrphanTransactionHandlingCoordinator.mqh. Acceptance criterion
// (PGM-17-cross-engine-transaction-integrity.md): "A constructed orphaned-transaction scenario is
// correctly detected and resolved."
//
// Phase 01 confirmed this coordinator has ZERO instantiations anywhere in the repository -- it is not
// wired to the live root EA -> Integration engine call chain. Per the user's own "audit anyway, as
// future-facing" decision governing all of Program 17's unreachable-file phases, this test certifies the
// coordinator's own internal logic against its documented contract ("correct if ever wired"), not as a
// claim that it protects live capital today.
//
// The coordinator operates entirely on hand-constructed SFTSTradeTransactionRoutingResult/
// SFTSOrphanOwnershipEvidence/SFTSOrphanResolutionReceipt structs -- no broker calls, no real
// symbol/position/ticket required -- so this scenario is built as a pure, no-mock proof against the
// real, unmodified production class.
//
// Scenario: an authoritative broker transaction arrives with incomplete known provenance (a plausible
// "unexpected transaction" -- e.g. a deal the strategy's own bookkeeping never recorded). The test proves
// the full detect -> block -> duplicate-suppress -> resolve -> unblock lifecycle, plus the coordinator's
// own fail-closed guards (not-configured, not-running, invalid ownership evidence, already-resolved,
// unknown incident, invalidated runtime).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_OrphanTransactionHandlingCoordinator.mqh>

#define TEST_MAGIC 778899

//+------------------------------------------------------------------+
//| Build a minimally-valid, authoritative, "unexpected" event.      |
//+------------------------------------------------------------------+
void BuildUnexpectedRoutingResult(
   const ulong                          sequence_number,
   const datetime                       event_time,
   SFTSTradeTransactionRoutingResult   &routing_result)
  {
   routing_result.Reset();
   routing_result.valid=true;
   routing_result.accepted=true;
   routing_result.event_published=true;
   routing_result.duplicate_suppressed=false;
   routing_result.recovery_required=false;
   routing_result.broker_operation_performed=false;
   routing_result.trading_authority_enabled=false;

   routing_result.event.Reset();
   routing_result.event.identity.sequence_number=sequence_number;
   routing_result.event.identity.request_id=0;
   routing_result.event.identity.order_ticket=0;
   routing_result.event.identity.deal_ticket=555000+sequence_number;
   routing_result.event.identity.position_ticket=0;
   routing_result.event.identity.position_identifier=0;
   routing_result.event.identity.transaction_type=TRADE_TRANSACTION_DEAL_ADD;
   routing_result.event.identity.event_time=event_time;
   routing_result.event.identity.valid=true;

   routing_result.event.evidence.symbol="TESTSYM";
   routing_result.event.evidence.magic_number=TEST_MAGIC;
   routing_result.event.evidence.valid=true;

   routing_result.event.event_type=FTS_TRADE_TX_EVENT_DEAL_EXECUTED;
   routing_result.event.primary_route=FTS_TRADE_TX_ROUTE_EXECUTION;
   routing_result.event.authoritative=true;
   routing_result.event.duplicate_suppressed=false;
   routing_result.event.broker_operation_performed=false;
   routing_result.event.trading_authority_enabled=false;
   routing_result.event.valid=true;
  }

//+------------------------------------------------------------------+
//| Build ownership evidence with incomplete known provenance --     |
//| the strategy's own bookkeeping never recorded an execution       |
//| record for this deal, which is what makes it "unexpected."       |
//+------------------------------------------------------------------+
void BuildIncompleteProvenanceEvidence(SFTSOrphanOwnershipEvidence &ownership)
  {
   ownership.Reset();
   ownership.valid=true;
   ownership.search_complete=true;
   ownership.execution_record_found=false;
   ownership.managed_position_found=false;
   ownership.lifecycle_found=false;
   ownership.persistence_found=false;
   ownership.portfolio_found=false;
   ownership.position_ticket_matches=false;
   ownership.symbol_matches=true;
   // magic_number_matches reflects whether the search correlated this deal to a KNOWN
   // execution-intent/plan's magic number -- deliberately false here (no correlation found at
   // all), which is what routes Classify() to the plain "unknown deal" branch instead of the
   // more specific EXECUTION_RECORD_MISSING branch (that branch requires an intent/plan/magic
   // correlation signal to already exist). evidence.magic_number below is still set to the
   // strategy's own magic number so this is not misclassified as EXTERNAL_MANUAL_ACTIVITY either.
   ownership.magic_number_matches=false;
   ownership.external_activity_confirmed=false;
   ownership.broker_intervention_confirmed=false;
   ownership.duplicate_verified=false;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_OrphanTransactionHandling");
   string err="";

   //=====================================================================
   // Part A -- fail-closed guards before the runtime is usable.
   //=====================================================================
   CFTSOrphanTransactionHandlingCoordinator coordinator;

   SFTSTradeTransactionRoutingResult routing_result;
   SFTSOrphanOwnershipEvidence ownership;
   SFTSOrphanTransactionResult detect_before_configure;

   BuildUnexpectedRoutingResult(1,TimeCurrent(),routing_result);
   BuildIncompleteProvenanceEvidence(ownership);

   coordinator.HandleUnexpectedTransaction(
      routing_result,ownership,TimeCurrent(),detect_before_configure,err);

   assert.IsFalse("detect_rejected_before_configure",
                 detect_before_configure.accepted,
                 "HandleUnexpectedTransaction must be rejected before Configure().");

   SFTSOrphanTransactionPolicy policy;
   policy.SetDefaults(TEST_MAGIC);

   bool configured=coordinator.Configure(policy,err);
   assert.IsTrue("coordinator_configures",configured,err);

   SFTSOrphanTransactionResult detect_before_runtime;
   coordinator.HandleUnexpectedTransaction(
      routing_result,ownership,TimeCurrent(),detect_before_runtime,err);

   assert.IsFalse("detect_rejected_before_begin_runtime",
                 detect_before_runtime.accepted,
                 "HandleUnexpectedTransaction must be rejected before BeginRuntime().");

   SFTSOrphanTransactionResult begin_result;
   bool begin_ok=coordinator.BeginRuntime(9001,TimeCurrent(),begin_result,err);
   assert.IsTrue("begin_runtime_succeeds",begin_ok,err);
   assert.IsTrue("begin_runtime_accepted",begin_result.accepted,"BeginRuntime must be accepted with a valid identity.");
   assert.IsTrue("coordinator_running_after_begin",coordinator.IsRunning(),"Coordinator must report running after BeginRuntime().");
   assert.IsFalse("no_authority_block_before_any_incident",
                 coordinator.TradingAuthorityBlocked(),
                 "Trading authority must not be blocked before any incident is detected.");

   //=====================================================================
   // Part B -- invalid ownership evidence is rejected before an
   // incident is ever created.
   //=====================================================================
   SFTSOrphanOwnershipEvidence incomplete_search;
   incomplete_search.Reset();
   incomplete_search.valid=true;
   incomplete_search.search_complete=false;

   SFTSOrphanTransactionResult detect_invalid_evidence;
   coordinator.HandleUnexpectedTransaction(
      routing_result,incomplete_search,TimeCurrent(),detect_invalid_evidence,err);

   assert.IsFalse("detect_rejects_incomplete_ownership_search",
                 detect_invalid_evidence.accepted,
                 "HandleUnexpectedTransaction must reject an ownership search that is not marked complete.");

   //=====================================================================
   // Part C -- detection: an authoritative, unexpected transaction with
   // incomplete known provenance is correctly detected and blocks
   // trading authority.
   //=====================================================================
   SFTSOrphanTransactionResult detect_result;
   bool detect_ok=coordinator.HandleUnexpectedTransaction(
      routing_result,ownership,TimeCurrent(),detect_result,err);

   assert.IsTrue("detect_processes_without_internal_error",detect_ok,err);
   assert.IsTrue("detect_accepted",detect_result.accepted,"An unexpected transaction with incomplete provenance must be accepted as a new incident.");
   assert.IsTrue("detect_incident_created",detect_result.incident_created,"A new orphan incident must be created.");
   assert.IsFalse("detect_incident_not_resolved",detect_result.incident_resolved,"A freshly detected incident must not be marked resolved.");
   assert.IsTrue("detect_blocks_trading_authority",detect_result.trading_authority_blocked,"Detection must block trading authority.");
   assert.IsTrue("detect_requires_recovery",detect_result.recovery_required,"Detection must require recovery.");
   assert.IsFalse("detect_never_performs_broker_operation",detect_result.broker_operation_performed,"The orphan coordinator must never perform a broker operation.");
   assert.IsFalse("detect_never_authorizes_gate_opening",detect_result.gate_opening_authorized,"The orphan coordinator must never authorize gate opening.");
   assert.AreEqualInt("detect_incident_class_unknown_deal",
                      (int)FTS_ORPHAN_TX_CLASS_UNKNOWN_DEAL,
                      (int)detect_result.incident.orphan_class,
                      "An unmatched DEAL_EXECUTED event with no execution-intent/plan/magic-match signal classifies as UNKNOWN_DEAL.");
   assert.IsTrue("coordinator_authority_blocked_after_detection",
                coordinator.TradingAuthorityBlocked(),
                "TradingAuthorityBlocked() must reflect the unresolved incident.");
   assert.IsTrue("coordinator_has_unresolved_incidents",
                coordinator.HasUnresolvedIncidents(),
                "HasUnresolvedIncidents() must be true after detection.");

   const ulong incident_id=detect_result.incident.incident_id;

   //=====================================================================
   // Part D -- duplicate suppression: the identical transaction
   // reported a second time must not create a second incident.
   //=====================================================================
   SFTSOrphanTransactionResult duplicate_result;
   coordinator.HandleUnexpectedTransaction(
      routing_result,ownership,TimeCurrent(),duplicate_result,err);

   assert.IsTrue("duplicate_accepted",duplicate_result.accepted,"A duplicate report of an already-known incident must be accepted (suppressed), not rejected.");
   assert.IsFalse("duplicate_does_not_create_new_incident",duplicate_result.incident_created,"A duplicate report must not create a second incident.");
   assert.AreEqualInt("incident_count_still_one_after_duplicate",
                      1,coordinator.IncidentCount(),
                      "IncidentCount() must remain 1 after a duplicate report of the same transaction.");

   //=====================================================================
   // Part E -- resolution: a valid, fully-reconciled resolution
   // receipt correctly resolves the incident and unblocks trading
   // authority (recommit itself remains an external authority).
   //=====================================================================
   SFTSOrphanResolutionReceipt bad_receipt;
   bad_receipt.Reset();
   bad_receipt.valid=true;
   bad_receipt.resolution_id=1;
   bad_receipt.runtime_id=9001;
   bad_receipt.incident_id=incident_id;
   bad_receipt.recovery_cycle_id=1;
   bad_receipt.resolution=FTS_ORPHAN_RESOLUTION_MATCHED_TO_EXISTING_RECORD;
   bad_receipt.resolution_time=TimeCurrent();
   bad_receipt.resolver="phase06_test";
   // Deliberately leave reconciliation flags false to prove the coordinator
   // itself refuses an incompletely-reconciled resolution.
   bad_receipt.persistence_consistent=false;

   SFTSOrphanTransactionResult resolve_incomplete_result;
   coordinator.RegisterResolution(bad_receipt,resolve_incomplete_result,err);

   assert.IsFalse("resolution_rejected_when_reconciliation_incomplete",
                 resolve_incomplete_result.accepted,
                 "RegisterResolution must reject a receipt with incomplete reconciliation.");
   assert.IsTrue("incident_still_unresolved_after_bad_receipt",
                coordinator.HasUnresolvedIncidents(),
                "The incident must remain unresolved after a rejected resolution attempt.");

   SFTSOrphanResolutionReceipt good_receipt;
   good_receipt.Reset();
   good_receipt.valid=true;
   good_receipt.resolution_id=2;
   good_receipt.runtime_id=9001;
   good_receipt.incident_id=incident_id;
   good_receipt.recovery_cycle_id=1;
   good_receipt.resolution=FTS_ORPHAN_RESOLUTION_MATCHED_TO_EXISTING_RECORD;
   good_receipt.resolution_time=TimeCurrent();
   good_receipt.resolver="phase06_test";
   good_receipt.persistence_consistent=true;
   good_receipt.lifecycle_consistent=true;
   good_receipt.portfolio_consistent=true;
   good_receipt.broker_inventory_consistent=true;
   good_receipt.recovery_reconciliation_complete=true;
   good_receipt.gate_opening_authorized=false;

   SFTSOrphanTransactionResult resolve_result;
   bool resolve_ok=coordinator.RegisterResolution(good_receipt,resolve_result,err);

   assert.IsTrue("resolve_processes_without_internal_error",resolve_ok,err);
   assert.IsTrue("resolve_accepted",resolve_result.accepted,"A complete, valid resolution receipt must be accepted.");
   assert.IsTrue("resolve_incident_resolved",resolve_result.incident_resolved,"RegisterResolution must mark the incident resolved.");
   assert.IsFalse("resolve_unblocks_trading_authority",
                 resolve_result.trading_authority_blocked,
                 "With no other unresolved incidents, resolution must unblock trading authority.");
   assert.IsFalse("resolve_never_authorizes_gate_opening",
                 resolve_result.gate_opening_authorized,
                 "The orphan coordinator itself must never authorize gate opening -- recommit remains an external authority even after full resolution.");
   assert.IsFalse("coordinator_no_longer_blocked_after_resolution",
                 coordinator.TradingAuthorityBlocked(),
                 "TradingAuthorityBlocked() must be false once the only incident is resolved.");
   assert.IsFalse("coordinator_no_unresolved_incidents_after_resolution",
                 coordinator.HasUnresolvedIncidents(),
                 "HasUnresolvedIncidents() must be false once the only incident is resolved.");

   //=====================================================================
   // Part F -- an already-resolved incident cannot be resolved again,
   // and an unknown incident ID is correctly rejected.
   //=====================================================================
   SFTSOrphanTransactionResult resolve_again_result;
   coordinator.RegisterResolution(good_receipt,resolve_again_result,err);

   assert.IsFalse("resolve_again_rejected_already_resolved",
                 resolve_again_result.accepted,
                 "RegisterResolution must reject re-resolving an already-resolved incident.");

   SFTSOrphanResolutionReceipt unknown_receipt=good_receipt;
   unknown_receipt.incident_id=999999;

   SFTSOrphanTransactionResult resolve_unknown_result;
   coordinator.RegisterResolution(unknown_receipt,resolve_unknown_result,err);

   assert.IsFalse("resolve_rejected_unknown_incident",
                 resolve_unknown_result.accepted,
                 "RegisterResolution must reject a receipt referencing an unknown incident ID.");

   //=====================================================================
   // Part G -- GetIncident() returns the correct, now-resolved record.
   //=====================================================================
   SFTSOrphanTransactionIncident fetched_incident;
   bool fetched=coordinator.GetIncident(incident_id,fetched_incident,err);
   assert.IsTrue("get_incident_finds_resolved_incident",fetched,err);
   assert.IsFalse("fetched_incident_unresolved_flag_cleared",fetched_incident.unresolved,"The fetched incident must no longer be marked unresolved.");
   assert.IsFalse("fetched_incident_broker_operation_never_performed",fetched_incident.broker_operation_performed,"A resolved incident must still show no broker operation was ever performed by this coordinator.");
   assert.IsFalse("fetched_incident_no_synthetic_provenance",fetched_incident.synthetic_provenance_created,"A resolved incident must still show no synthetic provenance was ever fabricated by this coordinator.");

   //=====================================================================
   // Part H -- a second, distinct unexpected transaction after
   // InvalidateRuntime() is correctly refused.
   //=====================================================================
   SFTSOrphanTransactionResult invalidate_result;
   bool invalidate_ok=coordinator.InvalidateRuntime(9001,TimeCurrent(),"phase06_test_invalidate",invalidate_result,err);
   assert.IsTrue("invalidate_processes_without_internal_error",invalidate_ok,err);
   assert.IsTrue("invalidate_accepted",invalidate_result.accepted,"InvalidateRuntime must be accepted for the correct runtime identity.");
   assert.IsFalse("coordinator_not_running_after_invalidate",coordinator.IsRunning(),"IsRunning() must be false after InvalidateRuntime().");

   SFTSTradeTransactionRoutingResult second_routing_result;
   BuildUnexpectedRoutingResult(2,TimeCurrent(),second_routing_result);

   SFTSOrphanTransactionResult detect_after_invalidate;
   coordinator.HandleUnexpectedTransaction(
      second_routing_result,ownership,TimeCurrent(),detect_after_invalidate,err);

   assert.IsFalse("detect_rejected_after_invalidate",
                 detect_after_invalidate.accepted,
                 "HandleUnexpectedTransaction must be rejected once the runtime has been invalidated.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
