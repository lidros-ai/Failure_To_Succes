#ifndef __FTS_TEST_RESULT_REPORTER_MQH__
#define __FTS_TEST_RESULT_REPORTER_MQH__

#include <Failure_To_Success/Tests/Framework/FTS_TestAssert.mqh>

// Program 2, Phase 06 — standard machine-parseable pass/fail result format.
// Every test script writes through this reporter instead of ad hoc Print() calls, so results are
// aggregable by Tests/Framework/Invoke-FTSTestRunner.ps1 and retainable per Phase 11.

struct SFTSTestReporterConfig
  {
   string report_file;
   bool   use_common_files;
   bool   also_print;

   void Reset()
     {
      report_file="FTS_TestResults.csv";
      use_common_files=false;
      also_print=true;
     }
  };

class CFTSTestResultReporter
  {
private:
   SFTSTestReporterConfig m_config;

   int FileFlags() const
     {
      int flags=FILE_READ|FILE_WRITE|FILE_CSV|FILE_ANSI;
      if(m_config.use_common_files)
         flags|=FILE_COMMON;
      return(flags);
     }

public:
                     CFTSTestResultReporter()
     {
      m_config.Reset();
     }

                     CFTSTestResultReporter(const SFTSTestReporterConfig &config)
     {
      m_config=config;
     }

   // Writes one CSV row per recorded assertion, plus a trailing SUMMARY row, to m_config.report_file.
   // Columns: timestamp;subject;kind;name;result;message;pass_count;fail_count;total_count
   bool Report(CFTSTestAssert &assert,string &error_message)
     {
      error_message="";

      ResetLastError();
      int handle=FileOpen(m_config.report_file,FileFlags(),';');
      if(handle==INVALID_HANDLE)
        {
         error_message=StringFormat("Test result report file open failed. Error=%d",GetLastError());
         return(false);
        }

      FileSeek(handle,0,SEEK_END);

      const string timestamp=TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS);

      for(int i=0;i<assert.RecordCount();i++)
        {
         SFTSTestAssertionRecord record;
         if(!assert.GetRecord(i,record))
            continue;

         FileWrite(handle,
                   timestamp,
                   assert.Subject(),
                   "ASSERTION",
                   record.name,
                   record.passed ? "PASS" : "FAIL",
                   record.message,
                   (long)assert.PassCount(),
                   (long)assert.FailCount(),
                   (long)assert.TotalCount());

         if(m_config.also_print)
            PrintFormat("FTS_TEST_ASSERTION subject=%s name=%s result=%s message=%s",
                        assert.Subject(),record.name,record.passed ? "PASS" : "FAIL",record.message);
        }

      FileWrite(handle,
                timestamp,
                assert.Subject(),
                "SUMMARY",
                assert.Subject(),
                assert.AllPassed() ? "PASS" : "FAIL",
                StringFormat("pass=%d fail=%d total=%d",
                             assert.PassCount(),assert.FailCount(),assert.TotalCount()),
                (long)assert.PassCount(),
                (long)assert.FailCount(),
                (long)assert.TotalCount());

      if(m_config.also_print)
         PrintFormat("FTS_TEST_RESULT subject=%s result=%s pass=%d fail=%d total=%d",
                     assert.Subject(),assert.AllPassed() ? "PASS" : "FAIL",
                     assert.PassCount(),assert.FailCount(),assert.TotalCount());

      FileFlush(handle);
      FileClose(handle);
      return(true);
     }
  };

#endif
