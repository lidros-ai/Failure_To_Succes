#property strict

// Program 2, Phase 10 — permanent regression fixture for a real defect found during Program 1:
// CFTSLogger::Warn() was called with 4 arguments (copying Error()'s 4-argument signature:
// category, component, message, error_code), but Warn() only accepts 3 (category, component,
// message) -- there is no 4-argument overload.
//
// This file's only job is to fail to compile, permanently, proving MQL5's own static arity checking
// would reject this exact defect if it were ever reintroduced. It is named *_ExpectFail.mq5 and is
// excluded from the normal "everything must compile clean" sweep by
// Tests/Framework/Invoke-FTSTestRunner.ps1 (see that file's ExpectFail handling) -- its own successful
// outcome IS a compile failure.

#include <Failure_To_Success/Core/FTS_Logger.mqh>

void OnStart()
  {
   CFTSLogger logger;
   // Deliberately wrong: Warn() takes exactly 3 arguments. This must not compile.
   logger.Warn(FTS_CATEGORY_TEST,"Regression","message",1234);
  }
