#property strict
#property script_show_confirm false
// PGM-26 Phase 03 remainder (F-004): compile+logic smoke for the
// reconciliation resolution sidecar journal.
#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_ReconciliationResolutionJournal.mqh>

#define TEST_DIR  "Failure_To_Success\\TestReconJournal"
#define TEST_FILE "FTS_TestReconResolutions.csv"

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_ReconResolutionJournal_Phase03");
   if(FileIsExist(TEST_DIR+"\\"+TEST_FILE,0))
      FileDelete(TEST_DIR+"\\"+TEST_FILE,0);

   CFTSReconciliationResolutionJournal journal;
   string error="";
   assert.IsTrue("configure",
                 journal.Configure(TEST_DIR,TEST_FILE,111,error),error);
   assert.IsTrue("load_fresh",journal.Load(error),error);

   assert.IsFalse("unresolved_key_not_suppressed",
                  journal.IsResolved(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,"ARCH-1"));

   assert.IsFalse("resolve_rejects_bad_token",
                  journal.Resolve(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                                  "ARCH-1","WRONG","evidence text here",error));
   assert.IsFalse("resolve_rejects_inout",
                  journal.Resolve(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                                  "INOUT:something","FTS_OPERATOR_RESOLVE",
                                  "evidence text here",error));
   assert.IsFalse("resolve_rejects_short_evidence",
                  journal.Resolve(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                                  "ARCH-1","FTS_OPERATOR_RESOLVE","tiny",error));

   assert.IsTrue("resolve_accepts_valid",
                 journal.Resolve(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                                 "ARCH-1","FTS_OPERATOR_RESOLVE",
                                 "operator-reviewed broker history match",error),error);

   assert.IsTrue("resolved_key_now_suppressed",
                 journal.IsResolved(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,"ARCH-1"));

   // Persistence across instances (same process, fresh object = reload).
   CFTSReconciliationResolutionJournal second;
   assert.IsTrue("second_configure",second.Configure(TEST_DIR,TEST_FILE,111,error),error);
   assert.IsTrue("second_load",second.Load(error),error);
   assert.IsTrue("resolution_survives_reload",
                 second.IsResolved(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,"ARCH-1"));
   assert.AreEqualInt("sequence_advanced",2,(long)second.NextSequence());

   if(FileIsExist(TEST_DIR+"\\"+TEST_FILE,0))
      FileDelete(TEST_DIR+"\\"+TEST_FILE,0);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
