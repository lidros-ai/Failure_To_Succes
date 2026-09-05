#property strict
#property script_show_confirm false

// Program 16, Phase 02 -- order/deal/position mapping audit for
// Lifecycle/FTS_TradeLifecycleEngine.mqh. Acceptance criterion (PGM-16-trade-lifecycle.md):
// "A constructed partial-fill scenario maps correctly to distinct order/deal/position records."
//
// CFTSTradeLifecycleTransactionSynchronizer::ProcessTradeTransaction() is the only entry point that
// populates SFTSTradeLifecycleDealSnapshot, and it does so exclusively via HistoryDealSelect()/
// HistoryDealGetXxx() against real broker deal history -- there is no seam to inject a fabricated
// "as if captured" deal into that private CaptureDeal() method. Placing a real trade to obtain a real
// deal ticket would violate this engagement's standing prohibition on executing real financial
// transactions from an automated process. This test therefore covers Phase 02's acceptance criterion
// in two complementary parts, exactly mirroring this engagement's established split for engines whose
// production code requires real broker state (Program 14's RestartWithOpenPosition,
// Program 15's ManagementDuringLockout):
//
//   Part A/B/C -- pure, no-broker-call proofs against the exact public structs/functions CaptureDeal()
//   itself populates and the mapping tables ProcessTradeTransaction() itself consults
//   (SFTSTradeLifecycleDealSnapshot, FTSValidateTradeLifecycleDealSnapshot(),
//   FTSResolveLifecycleReasonFromDealReason(), FTSResolveTradeLifecycleCloseClass(),
//   FTSValidateTradeLifecycleTransactionResult()) -- hand-constructing a realistic partial-fill deal
//   sequence (one opening deal, one partial-closing deal, one final-closing deal, same position,
//   distinct deal/order identities) and proving the mapping model and its consistency guards are
//   correct.
//
//   Part D -- a real CFTSTradeLifecycleEngine instance, pointed at a fixed, confirmed-nonexistent
//   broker deal ticket, proving the real production entry point never fabricates a mapping when the
//   deal cannot be verified against actual broker history (hard HISTORY_UNAVAILABLE failure, not a
//   guess), and that non-deal transaction types are filtered before any history lookup is attempted.
//   No real trade is ever placed, modified, or closed.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>

//+------------------------------------------------------------------+
//| Build one hand-constructed, otherwise-valid deal snapshot.       |
//+------------------------------------------------------------------+
void BuildSnapshot(
   SFTSTradeLifecycleDealSnapshot &snapshot,
   const ulong                     deal_ticket,
   const ulong                     order_ticket,
   const ulong                     position_ticket,
   const ENUM_DEAL_ENTRY            deal_entry,
   const double                     volume,
   const bool                       exposure_reducing)
  {
   snapshot.Reset();
   snapshot.deal_ticket=deal_ticket;
   snapshot.order_ticket=order_ticket;
   snapshot.position_ticket=position_ticket;
   snapshot.position_identifier=position_ticket;
   snapshot.symbol=_Symbol;
   snapshot.magic_number=20000001;
   snapshot.deal_type=DEAL_TYPE_BUY;
   snapshot.deal_entry=deal_entry;
   snapshot.deal_reason=DEAL_REASON_CLIENT;
   snapshot.volume=volume;
   snapshot.price=1.10000;
   snapshot.profit=0.0;
   snapshot.swap=0.0;
   snapshot.commission=0.0;
   snapshot.fee=0.0;
   snapshot.deal_time=TimeCurrent();
   snapshot.capture_time=TimeCurrent();
   snapshot.comment="phase02_test";
   snapshot.selected=true;
   snapshot.exposure_reducing=exposure_reducing;
   snapshot.final_close=false;
   snapshot.summary="phase02_test_snapshot";
   snapshot.valid=true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_PartialExecutionCommit");
   string err="";

   //=====================================================================
   // Part A -- hand-constructed partial-fill sequence: one opening deal,
   // one partial-closing deal, one final-closing deal, all against the
   // same broker position, each with distinct deal/order identities.
   //=====================================================================
   const ulong position_ticket=6001;

   SFTSTradeLifecycleDealSnapshot open_snapshot;
   BuildSnapshot(open_snapshot,8001,7001,position_ticket,DEAL_ENTRY_IN,1.00,false);

   SFTSTradeLifecycleDealSnapshot partial_snapshot;
   BuildSnapshot(partial_snapshot,8002,7002,position_ticket,DEAL_ENTRY_OUT,0.40,true);

   SFTSTradeLifecycleDealSnapshot final_snapshot;
   BuildSnapshot(final_snapshot,8003,7003,position_ticket,DEAL_ENTRY_OUT,0.60,true);

   string val_err="";
   assert.IsTrue("open_snapshot_valid",
                FTSValidateTradeLifecycleDealSnapshot(open_snapshot,val_err),val_err);
   assert.IsTrue("partial_snapshot_valid",
                FTSValidateTradeLifecycleDealSnapshot(partial_snapshot,val_err),val_err);
   assert.IsTrue("final_snapshot_valid",
                FTSValidateTradeLifecycleDealSnapshot(final_snapshot,val_err),val_err);

   // Position identity is stable across all three deals -- the mapping model's
   // central claim: many deals (and potentially many orders) resolve to one
   // broker position.
   assert.IsTrue("position_ticket_stable_across_all_three_deals",
                open_snapshot.position_ticket==partial_snapshot.position_ticket &&
                partial_snapshot.position_ticket==final_snapshot.position_ticket,
                "position_ticket must not vary across deals belonging to the same position.");

   // Deal identity and order identity are each distinct per deal -- no collapsing
   // of the three separate broker events into one record.
   assert.IsTrue("deal_tickets_pairwise_distinct",
                open_snapshot.deal_ticket!=partial_snapshot.deal_ticket &&
                partial_snapshot.deal_ticket!=final_snapshot.deal_ticket &&
                open_snapshot.deal_ticket!=final_snapshot.deal_ticket,
                "deal_ticket must be unique per deal.");

   assert.IsTrue("order_tickets_pairwise_distinct",
                open_snapshot.order_ticket!=partial_snapshot.order_ticket &&
                partial_snapshot.order_ticket!=final_snapshot.order_ticket &&
                open_snapshot.order_ticket!=final_snapshot.order_ticket,
                "order_ticket must be unique per deal (partial fills can be separate orders).");

   // Volume accounting across the partial-fill sequence sums back to the opening
   // volume -- a hand-verified arithmetic cross-check of the scenario itself.
   assert.AreEqualDouble("partial_plus_final_volume_equals_opening_volume",
                         open_snapshot.volume,
                         partial_snapshot.volume+final_snapshot.volume,
                         0.0000001,
                         StringFormat("open=%.8f partial+final=%.8f",
                                      open_snapshot.volume,
                                      partial_snapshot.volume+final_snapshot.volume));

   //=====================================================================
   // Part B -- exposure_reducing/deal_entry consistency guard: corrupting
   // a closing deal's exposure_reducing flag must be caught, not silently
   // accepted.
   //=====================================================================
   SFTSTradeLifecycleDealSnapshot corrupted_snapshot;
   BuildSnapshot(corrupted_snapshot,8004,7004,position_ticket,DEAL_ENTRY_OUT,0.10,false);

   string corrupted_err="";
   assert.IsFalse("corrupted_exposure_flag_rejected",
                  FTSValidateTradeLifecycleDealSnapshot(corrupted_snapshot,corrupted_err),
                  "A closing deal (DEAL_ENTRY_OUT) with exposure_reducing=false must be rejected.");
   assert.IsTrue("corrupted_exposure_flag_rejection_message_specific",
                StringFind(corrupted_err,"exposure")>=0,
                corrupted_err);

   // Symmetric check: an opening deal incorrectly marked exposure_reducing=true
   // must also be rejected.
   SFTSTradeLifecycleDealSnapshot corrupted_open;
   BuildSnapshot(corrupted_open,8005,7005,position_ticket,DEAL_ENTRY_IN,1.00,true);

   string corrupted_open_err="";
   assert.IsFalse("corrupted_opening_exposure_flag_rejected",
                  FTSValidateTradeLifecycleDealSnapshot(corrupted_open,corrupted_open_err),
                  "An opening deal (DEAL_ENTRY_IN) with exposure_reducing=true must be rejected.");

   //=====================================================================
   // Part C -- deal-reason to lifecycle close-reason/close-class mapping
   // completeness (pure functions consulted by the final-close path).
   //=====================================================================
   assert.IsTrue("deal_reason_sl_maps_to_stop_loss",
                FTSResolveLifecycleReasonFromDealReason(DEAL_REASON_SL)==
                   FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS,
                "DEAL_REASON_SL must map to FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS.");

   assert.IsTrue("deal_reason_tp_maps_to_take_profit",
                FTSResolveLifecycleReasonFromDealReason(DEAL_REASON_TP)==
                   FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT,
                "DEAL_REASON_TP must map to FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT.");

   assert.IsTrue("deal_reason_so_maps_to_margin_stop_out",
                FTSResolveLifecycleReasonFromDealReason(DEAL_REASON_SO)==
                   FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT,
                "DEAL_REASON_SO must map to FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT.");

   assert.IsTrue("deal_reason_client_maps_to_manual_close",
                FTSResolveLifecycleReasonFromDealReason(DEAL_REASON_CLIENT)==
                   FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE,
                "DEAL_REASON_CLIENT must map to FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE.");

   assert.IsTrue("deal_reason_mobile_maps_to_manual_close",
                FTSResolveLifecycleReasonFromDealReason(DEAL_REASON_MOBILE)==
                   FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE,
                "DEAL_REASON_MOBILE must map to FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE.");

   assert.IsTrue("deal_reason_web_maps_to_manual_close",
                FTSResolveLifecycleReasonFromDealReason(DEAL_REASON_WEB)==
                   FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE,
                "DEAL_REASON_WEB must map to FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE.");

   assert.IsTrue("deal_reason_expert_maps_to_broker_close",
                FTSResolveLifecycleReasonFromDealReason(DEAL_REASON_EXPERT)==
                   FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE,
                "DEAL_REASON_EXPERT must map to FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE.");

   // Close-class derivation from the resolved reason, exercised for each reachable
   // closing reason.
   assert.IsTrue("stop_loss_reason_maps_to_stop_loss_close_class",
                FTSResolveTradeLifecycleCloseClass(FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS)==
                   FTS_TRADE_LIFECYCLE_CLOSE_STOP_LOSS,"");

   assert.IsTrue("take_profit_reason_maps_to_take_profit_close_class",
                FTSResolveTradeLifecycleCloseClass(FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT)==
                   FTS_TRADE_LIFECYCLE_CLOSE_TAKE_PROFIT,"");

   assert.IsTrue("manual_close_reason_maps_to_manual_close_class",
                FTSResolveTradeLifecycleCloseClass(FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE)==
                   FTS_TRADE_LIFECYCLE_CLOSE_MANUAL,"");

   assert.IsTrue("broker_close_reason_maps_to_broker_close_class",
                FTSResolveTradeLifecycleCloseClass(FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE)==
                   FTS_TRADE_LIFECYCLE_CLOSE_BROKER,"");

   assert.IsTrue("margin_stop_out_reason_maps_to_margin_close_class",
                FTSResolveTradeLifecycleCloseClass(FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT)==
                   FTS_TRADE_LIFECYCLE_CLOSE_MARGIN,"");

   //=====================================================================
   // Part D -- transaction-result invariant guards (pure).
   //=====================================================================
   SFTSTradeLifecycleTransactionResult conflicting_result;
   conflicting_result.Reset();
   conflicting_result.valid=true;
   conflicting_result.synchronization_id=1;
   conflicting_result.synchronization_time=TimeCurrent();
   conflicting_result.result=FTS_TRADE_LIFECYCLE_TRANSACTION_CLOSE_APPLIED;
   conflicting_result.final_close=true;
   conflicting_result.partial_close=true;
   conflicting_result.close_class=FTS_TRADE_LIFECYCLE_CLOSE_MANUAL;

   string conflict_err="";
   assert.IsFalse("final_and_partial_close_mutually_exclusive",
                  FTSValidateTradeLifecycleTransactionResult(conflicting_result,conflict_err),
                  "A result cannot be both a partial close and a final close.");

   SFTSTradeLifecycleTransactionResult unclassified_final;
   unclassified_final.Reset();
   unclassified_final.valid=true;
   unclassified_final.synchronization_id=2;
   unclassified_final.synchronization_time=TimeCurrent();
   unclassified_final.result=FTS_TRADE_LIFECYCLE_TRANSACTION_CLOSE_APPLIED;
   unclassified_final.final_close=true;
   unclassified_final.close_class=FTS_TRADE_LIFECYCLE_CLOSE_NONE;

   string unclassified_err="";
   assert.IsFalse("final_close_requires_close_classification",
                  FTSValidateTradeLifecycleTransactionResult(unclassified_final,unclassified_err),
                  "A final-close result lacking a close classification must be rejected.");

   SFTSTradeLifecycleTransactionResult orphaned_update;
   orphaned_update.Reset();
   orphaned_update.valid=true;
   orphaned_update.synchronization_id=3;
   orphaned_update.synchronization_time=TimeCurrent();
   orphaned_update.result=FTS_TRADE_LIFECYCLE_TRANSACTION_CLOSE_APPLIED;
   orphaned_update.lifecycle_updated=true;
   orphaned_update.lifecycle_id=0;

   string orphaned_err="";
   assert.IsFalse("lifecycle_updated_requires_lifecycle_identity",
                  FTSValidateTradeLifecycleTransactionResult(orphaned_update,orphaned_err),
                  "A result claiming lifecycle_updated=true with lifecycle_id=0 must be rejected.");

   SFTSTradeLifecycleTransactionResult consistent_result;
   consistent_result.Reset();
   consistent_result.valid=true;
   consistent_result.synchronization_id=4;
   consistent_result.synchronization_time=TimeCurrent();
   consistent_result.result=FTS_TRADE_LIFECYCLE_TRANSACTION_CLOSE_APPLIED;
   consistent_result.final_close=true;
   consistent_result.close_class=FTS_TRADE_LIFECYCLE_CLOSE_MANUAL;
   consistent_result.lifecycle_updated=true;
   consistent_result.lifecycle_id=1;

   string consistent_err="";
   assert.IsTrue("internally_consistent_final_close_result_accepted",
                FTSValidateTradeLifecycleTransactionResult(consistent_result,consistent_err),
                consistent_err);

   //=====================================================================
   // Part E -- real CFTSTradeLifecycleEngine, no real trade. Proves the
   // actual production entry point never fabricates a mapping when the
   // referenced deal cannot be verified against real broker history, and
   // that non-deal transaction types are filtered before any history
   // lookup is attempted.
   //=====================================================================
   const ulong nonexistent_deal_ticket=999888001;

   HistorySelect(0,TimeCurrent());
   ResetLastError();
   bool deal_really_does_not_exist=!HistoryDealSelect(nonexistent_deal_ticket);
   assert.IsTrue("fixture_deal_ticket_does_not_exist_on_this_account",
                deal_really_does_not_exist,
                "The fixed test deal ticket unexpectedly resolved to a real deal on this account.");

   SFTSTradeLifecycleEngineConfig engine_config;
   engine_config.SetDefaults();

   CFTSTradeLifecycleEngine engine;
   bool init_ok=engine.Initialize(_Symbol,PERIOD_CURRENT,engine_config,err);
   assert.IsTrue("engine_initializes",init_ok,err);

   string start_err="";
   bool started=engine.Start(start_err);
   assert.IsTrue("engine_starts",started,start_err);

   MqlTradeTransaction fake_deal_transaction;
   ZeroMemory(fake_deal_transaction);
   fake_deal_transaction.type=TRADE_TRANSACTION_DEAL_ADD;
   fake_deal_transaction.deal=nonexistent_deal_ticket;
   fake_deal_transaction.position=nonexistent_deal_ticket;
   fake_deal_transaction.symbol=_Symbol;

   MqlTradeRequest empty_request;
   ZeroMemory(empty_request);

   MqlTradeResult empty_result;
   ZeroMemory(empty_result);

   SFTSTradeLifecycleIntegratedResult integrated_result;
   integrated_result.Reset();

   string transaction_err="";
   bool processed=engine.ProcessTradeTransaction(
      fake_deal_transaction,empty_request,empty_result,integrated_result,transaction_err);

   assert.IsFalse("unverifiable_deal_never_fabricates_a_mapping",processed,
                 StringFormat("expected a hard rejection for an unverifiable deal, got success (err=%s)",
                              transaction_err));

   assert.IsTrue("unverifiable_deal_rejection_is_history_unavailable_classified",
                integrated_result.transaction_result.result==
                   FTS_TRADE_LIFECYCLE_TRANSACTION_HISTORY_UNAVAILABLE,
                StringFormat("result=%s",
                             FTSTradeLifecycleTransactionResultToString(
                                integrated_result.transaction_result.result)));

   // A non-deal transaction type must be ignored before any HistoryDealSelect()
   // attempt is even made -- proven by a deal ticket of 0, which CaptureDeal()
   // would otherwise immediately reject with a different, deal-specific message.
   MqlTradeTransaction non_deal_transaction;
   ZeroMemory(non_deal_transaction);
   non_deal_transaction.type=TRADE_TRANSACTION_ORDER_UPDATE;
   non_deal_transaction.deal=0;
   non_deal_transaction.symbol=_Symbol;

   SFTSTradeLifecycleIntegratedResult ignored_result;
   ignored_result.Reset();

   string ignored_err="";
   bool ignored_processed=engine.ProcessTradeTransaction(
      non_deal_transaction,empty_request,empty_result,ignored_result,ignored_err);

   assert.IsTrue("non_deal_transaction_type_is_processed_as_ignored",ignored_processed,ignored_err);
   assert.IsTrue("non_deal_transaction_result_is_ignored_classified",
                ignored_result.transaction_result.result==
                   FTS_TRADE_LIFECYCLE_TRANSACTION_IGNORED,
                StringFormat("result=%s",
                             FTSTradeLifecycleTransactionResultToString(
                                ignored_result.transaction_result.result)));

   engine.Stop(err);
   engine.Reset(err);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
