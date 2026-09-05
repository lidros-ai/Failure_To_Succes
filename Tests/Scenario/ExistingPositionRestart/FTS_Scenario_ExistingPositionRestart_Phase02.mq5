#property strict
#property script_show_confirm false

// Program 19, Phase 02 -- broker-state discovery audit for Recovery/FTS_RecoveryEngine.mqh's
// CFTSRecoveryBrokerDiscovery. Acceptance criterion (PGM-19-recovery.md): "Discovery matches actual
// broker state in a constructed restart test."
//
// Part A (deterministic, injected): proves CFTSRecoveryBrokerDiscovery::DiscoverInjected() classifies
// ownership correctly by magic number alone (FTS-owned / manual / foreign-EA), correctly excludes
// manual and foreign positions under the default configuration, correctly includes them when the
// configuration opts in, and correctly rejects a duplicate broker ticket.
//
// Part B (real execution, read-only): proves CFTSRecoveryBrokerDiscovery::DiscoverFromBroker() -- the
// real PositionsTotal()/PositionGetTicket()/PositionGet*() query path used on an actual restart --
// completes against the live connected terminal and its aggregate counts are internally consistent with
// whatever positions genuinely exist. This test never places, modifies, or closes any position; it only
// reads existing account/broker state.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Recovery/FTS_RecoveryEngine.mqh>

void BuildInjectedPosition(const ulong ticket,const string symbol,const long magic,
                            const double volume,const double price,
                            SFTSRecoveryBrokerPosition &position)
  {
   position.Reset();
   position.position_ticket=ticket;
   position.identifier=ticket;
   position.symbol=symbol;
   position.broker_position_type=POSITION_TYPE_BUY;
   position.direction=FTS_POSITION_DIRECTION_BUY;
   position.magic_number=magic;
   position.volume=volume;
   position.price_open=price;
   position.price_current=price;
   position.stop_loss=0.0;
   position.take_profit=0.0;
   position.profit=0.0;
   position.swap=0.0;
   position.open_time=TimeCurrent()-3600;
   position.update_time=TimeCurrent()-3600;
   position.selected_from_broker=true;
   position.valid=true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_ExistingPositionRestart_Phase02");
   string err="";

   //=====================================================================
   // Part A -- deterministic injected classification and inclusion.
   //=====================================================================
   SFTSRecoveryConfig config;
   config.SetDefaults();
   // Default: magic_number=21000001, include_manual_positions=false,
   // include_foreign_ea_positions=false -- kept at shipped defaults deliberately.

   CFTSRecoveryRegistry registry_default;
   registry_default.Initialize(config,err);

   CFTSRecoveryBrokerDiscovery discovery_default;
   discovery_default.Initialize(config,err);

   SFTSRecoveryBrokerPosition injected[3];
   BuildInjectedPosition(500001,"EURUSD",21000001,0.10,1.10000,injected[0]); // FTS-owned
   BuildInjectedPosition(500002,"GBPUSD",0,0.20,1.25000,injected[1]);        // manual (magic=0)
   BuildInjectedPosition(500003,"USDJPY",77777,0.30,150.000,injected[2]);    // foreign EA

   SFTSRecoveryDiscoveryResult result_default;
   const bool discover_default_ok=
      discovery_default.DiscoverInjected(injected,3,registry_default,result_default,err);

   assert.IsTrue("default_config_discovery_completes",discover_default_ok,
                "DiscoverInjected must succeed for three valid, non-duplicate positions. err="+err);
   assert.AreEqualInt("default_config_discovered_count",3,result_default.discovered_count,
                      "All three injected positions must be individually discovered.");
   assert.AreEqualInt("default_config_registered_count_only_fts_owned",1,result_default.registered_count,
                      "Only the FTS-owned position (magic=21000001) may register under default config.");
   assert.AreEqualInt("default_config_excluded_manual_count",1,result_default.excluded_manual_count,
                      "The magic=0 position must be classified and excluded as manual.");
   assert.AreEqualInt("default_config_excluded_foreign_count",1,result_default.excluded_foreign_count,
                      "The magic=77777 position must be classified and excluded as foreign-EA.");
   assert.AreEqualInt("default_config_duplicate_count_zero",0,result_default.duplicate_count,
                      "Three distinct tickets must not be flagged as duplicates.");
   assert.AreEqualInt("default_config_invalid_count_zero",0,result_default.invalid_count,
                      "All three injected positions are individually valid.");
   assert.IsTrue("default_config_result_is_completed_with_exclusions",
                result_default.result==FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED_WITH_EXCLUSIONS,
                "Registered positions plus exclusions must classify as COMPLETED_WITH_EXCLUSIONS.");
   assert.AreEqualInt("default_config_registry_broker_count",1,registry_default.BrokerCount(),
                      "The Registry must hold exactly the one included (FTS-owned) position.");

   SFTSRecoveryBrokerPosition copied_default[];
   int copied_default_count=0;
   registry_default.CopyBrokerPositions(copied_default,copied_default_count,err);
   assert.AreEqualInt("default_config_copied_count",1,copied_default_count,
                      "Exactly one broker position must be copyable from the Registry.");
   if(copied_default_count==1)
     {
      assert.AreEqualInt("default_config_registered_ticket_is_fts_owned",(long)500001,
                         (long)copied_default[0].position_ticket,
                         "The single registered position must be ticket 500001 (the FTS-owned one).");
      assert.IsTrue("default_config_registered_position_fts_owned_flag",
                   copied_default[0].fts_owned,
                   "The registered position must carry fts_owned=true.");
      assert.IsFalse("default_config_registered_position_not_manual",
                    copied_default[0].manual_position,"fts_owned position must not also be manual.");
      assert.IsFalse("default_config_registered_position_not_foreign",
                    copied_default[0].foreign_ea_position,"fts_owned position must not also be foreign.");
     }

   //=====================================================================
   // Part A2 -- same three positions, opt-in config includes manual and
   // foreign-EA positions too.
   //=====================================================================
   SFTSRecoveryConfig config_inclusive;
   config_inclusive.SetDefaults();
   config_inclusive.include_manual_positions=true;
   config_inclusive.include_foreign_ea_positions=true;

   CFTSRecoveryRegistry registry_inclusive;
   registry_inclusive.Initialize(config_inclusive,err);

   CFTSRecoveryBrokerDiscovery discovery_inclusive;
   discovery_inclusive.Initialize(config_inclusive,err);

   SFTSRecoveryBrokerPosition injected_inclusive[3];
   BuildInjectedPosition(500001,"EURUSD",21000001,0.10,1.10000,injected_inclusive[0]);
   BuildInjectedPosition(500002,"GBPUSD",0,0.20,1.25000,injected_inclusive[1]);
   BuildInjectedPosition(500003,"USDJPY",77777,0.30,150.000,injected_inclusive[2]);

   SFTSRecoveryDiscoveryResult result_inclusive;
   const bool discover_inclusive_ok=
      discovery_inclusive.DiscoverInjected(injected_inclusive,3,registry_inclusive,result_inclusive,err);

   assert.IsTrue("inclusive_config_discovery_completes",discover_inclusive_ok,
                "DiscoverInjected must succeed when opting in to manual/foreign inclusion. err="+err);
   assert.AreEqualInt("inclusive_config_registered_count_all_three",3,result_inclusive.registered_count,
                      "With both inclusion flags enabled, all three positions must register.");
   assert.AreEqualInt("inclusive_config_excluded_manual_zero",0,result_inclusive.excluded_manual_count,
                      "No manual exclusion once include_manual_positions=true.");
   assert.AreEqualInt("inclusive_config_excluded_foreign_zero",0,result_inclusive.excluded_foreign_count,
                      "No foreign-EA exclusion once include_foreign_ea_positions=true.");
   assert.IsTrue("inclusive_config_result_is_completed",
                result_inclusive.result==FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED,
                "With zero exclusions, the result must classify as plain COMPLETED.");

   //=====================================================================
   // Part A3 -- duplicate broker ticket is rejected, not silently merged.
   //=====================================================================
   SFTSRecoveryConfig config_dup;
   config_dup.SetDefaults();

   CFTSRecoveryRegistry registry_dup;
   registry_dup.Initialize(config_dup,err);

   CFTSRecoveryBrokerDiscovery discovery_dup;
   discovery_dup.Initialize(config_dup,err);

   SFTSRecoveryBrokerPosition injected_dup[2];
   BuildInjectedPosition(600001,"EURUSD",21000001,0.10,1.10000,injected_dup[0]);
   BuildInjectedPosition(600001,"EURUSD",21000001,0.10,1.10000,injected_dup[1]); // same ticket

   SFTSRecoveryDiscoveryResult result_dup;
   const bool discover_dup_ok=
      discovery_dup.DiscoverInjected(injected_dup,2,registry_dup,result_dup,err);

   assert.IsFalse("duplicate_ticket_discovery_fails",discover_dup_ok,
                 "DiscoverInjected must fail (return false) when the same ticket appears twice.");
   assert.IsTrue("duplicate_ticket_result_classification",
                result_dup.result==FTS_RECOVERY_DISCOVERY_RESULT_DUPLICATE_TICKET,
                "The failure must be specifically classified as DUPLICATE_TICKET.");
   assert.IsTrue("duplicate_ticket_capital_safety_veto",result_dup.capital_safety_veto,
                "A duplicate-ticket discovery failure must assert the capital-safety veto.");
   assert.AreEqualInt("duplicate_ticket_first_still_registered",1,result_dup.registered_count,
                      "The first occurrence must have registered before the duplicate was detected.");

   //=====================================================================
   // Part B -- real execution against the live, connected terminal.
   // Read-only: PositionsTotal()/PositionGetTicket()/PositionGet*() only.
   // No position is placed, modified, or closed.
   //=====================================================================
   SFTSRecoveryConfig config_real;
   config_real.SetDefaults();

   CFTSRecoveryRegistry registry_real;
   registry_real.Initialize(config_real,err);

   CFTSRecoveryBrokerDiscovery discovery_real;
   discovery_real.Initialize(config_real,err);

   const int real_positions_total_before=PositionsTotal();

   SFTSRecoveryDiscoveryResult result_real;
   const bool discover_real_ok=
      discovery_real.DiscoverFromBroker(registry_real,result_real,err);

   assert.IsTrue("real_discovery_completes",discover_real_ok,
                "DiscoverFromBroker must succeed against a connected terminal (whatever the real position count is). err="+err);
   assert.IsTrue("real_discovery_broker_backed",result_real.broker_backed,
                "A real discovery must report broker_backed=true.");
   assert.IsFalse("real_discovery_not_injected",result_real.injected,
                 "A real discovery must report injected=false.");
   assert.IsTrue("real_discovery_connected",result_real.connected,
                "A real discovery on a connected terminal must report connected=true.");
   assert.AreEqualInt("real_discovery_source_count_matches_positions_total",
                      real_positions_total_before,result_real.source_position_count,
                      "source_position_count must equal PositionsTotal() observed at call time.");

   const int real_accounted_for=
      result_real.registered_count+result_real.excluded_manual_count+
      result_real.excluded_foreign_count+result_real.invalid_count;

   assert.AreEqualInt("real_discovery_counts_are_internally_consistent",
                      result_real.discovered_count,real_accounted_for,
                      "Every discovered real position must be accounted for exactly once as registered, excluded-manual, excluded-foreign, or invalid.");
   assert.IsTrue("real_discovery_discovered_not_exceeding_source",
                result_real.discovered_count<=result_real.source_position_count,
                "discovered_count can never exceed the real PositionsTotal() source count.");
   assert.AreEqualInt("real_discovery_registry_matches_registered_count",
                      result_real.registered_count,registry_real.BrokerCount(),
                      "The Registry's own BrokerCount() must equal the discovery result's registered_count.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
