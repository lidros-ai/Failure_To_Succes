#property strict

// Program 2, Phase 10 — permanent regression fixture for a real defect caught (before compiling, by
// direct code review) during Program 1: an edit assumed SFTSVisualizationMarketAnalysis
// (Core/FTS_VisualizationRenderContext.mqh) had a `previous_levels` field. It does not -- that field
// (`SFTSPreviousPeriodLevelsSnapshot previous_levels`) belongs to SFTSVisualizationPart6GContext
// (Visualization/FTS_VisualizationEngine.mqh) instead.
//
// This file's only job is to fail to compile, permanently, proving MQL5's own static member-existence
// checking would reject this exact defect if it were ever reintroduced -- even though the original
// instance of this bug was caught by review before a compile was even attempted, the protection this
// regression fixture proves is real: had it not been caught by review, the compiler would have caught
// it anyway. Named *_ExpectFail.mq5; excluded from the normal "everything must compile clean" sweep
// (see Tests/Framework/Invoke-FTSTestRunner.ps1's ExpectFail handling).

#include <Failure_To_Success/Visualization/FTS_VisualizationEngine.mqh>

void OnStart()
  {
   SFTSVisualizationMarketAnalysis market_analysis;
   market_analysis.Reset();

   // Deliberately wrong: `previous_levels` does not exist on SFTSVisualizationMarketAnalysis. This
   // must not compile. It belongs on SFTSVisualizationPart6GContext instead.
   bool has_levels=market_analysis.previous_levels.valid;
   Print(has_levels);
  }
