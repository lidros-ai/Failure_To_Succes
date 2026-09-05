#property strict
#property script_show_confirm false

// Program 7, Phase 05 — regression test proving the shared measurement framework reproduces the
// real comparative study's own recorded values (docs/displacement-consolidation/evidence/
// DisplacementStudy_Summary.txt), computed on the same real historical bars, using the same fixed,
// reproducible date range the study used. This is the "unit test against the comparative study's own
// dataset" requirement from the approved architecture design.
//
// Reference (from the study's real, executed output -- EURUSD M15, "example BOTH"):
//   bar=2023.12.29 22:00  fvg_pct=0.0770  fvg_thr=0.0307  ob_pts=90.00  ob_atr=1.0249

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Domain/FTS_DisplacementMeasurement.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_DisplacementMeasurement_StudyRegression");
   string error_message="";

   string symbol="EURUSD";
   ENUM_TIMEFRAMES tf=PERIOD_M15;
   datetime date_from=D'2023.01.01 00:00';
   datetime date_to  =D'2024.01.01 00:00';
   datetime target_time=D'2023.12.29 22:00';

   if(!SymbolSelect(symbol,true))
     {
      assert.Fail("symbol_select","Unable to select "+symbol);
      CFTSTestResultReporter reporter1;
      string report_error1="";
      reporter1.Report(assert,report_error1);
      return;
     }

   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(symbol,tf,date_from,date_to,rates);
   assert.IsTrue("history_copied",copied>200,StringFormat("copied=%d",copied));
   if(copied<=200)
     {
      CFTSTestResultReporter reporter2;
      string report_error2="";
      reporter2.Report(assert,report_error2);
      return;
     }
   ArraySetAsSeries(rates,true);

   int target_index=-1;
   for(int i=0;i<copied;i++)
     {
      if(rates[i].time==target_time)
        {
         target_index=i;
         break;
        }
     }

   assert.IsTrue("target_bar_found",target_index>=1 && target_index<copied-1,
                StringFormat("target_index=%d copied=%d",target_index,copied));

   if(target_index<1 || target_index>=copied-1)
     {
      CFTSTestResultReporter reporter3;
      string report_error3="";
      reporter3.Report(assert,report_error3);
      return;
     }

   double point_size=SymbolInfoDouble(symbol,SYMBOL_POINT);

   double atr[];
   FTSComputeWilderAtr(rates,copied,14,atr);
   assert.IsTrue("atr_defined_at_target",atr[target_index]>0.0);

   // FVG-side reproduction: percent_of_open and the rolling automatic-threshold statistic.
   SFTSDisplacementCandleMetrics candle_metrics;
   bool candle_ok=FTSMeasureCandleDisplacement(rates[target_index],0.0,candle_metrics,error_message);
   assert.IsTrue("candle_measurement_succeeds",candle_ok,error_message);
   assert.AreEqualDouble("reproduces_fvg_percent_of_open",0.0770,candle_metrics.percent_of_open,0.001);

   double automatic_threshold=FTSComputeRollingAveragePercentOfOpen(rates,copied,target_index,100);
   assert.AreEqualDouble("reproduces_fvg_automatic_threshold",0.0307,automatic_threshold,0.001);

   // Order-Block-side reproduction: single-bar leg (origin=target+1, break=target).
   bool bull_candle=(rates[target_index].close>rates[target_index].open);
   ENUM_FTS_DIRECTION direction=(bull_candle ? FTS_DIRECTION_BUY : FTS_DIRECTION_SELL);

   SFTSDisplacementLegMetrics leg_metrics;
   bool leg_ok=FTSMeasureLegDisplacement(rates,copied,target_index+1,target_index,direction,
                                         point_size,atr[target_index],leg_metrics,error_message);
   assert.IsTrue("leg_measurement_succeeds",leg_ok,error_message);
   assert.AreEqualDouble("reproduces_ob_points",90.00,leg_metrics.points,0.5);
   assert.AreEqualDouble("reproduces_ob_atr_ratio",1.0249,leg_metrics.atr_ratio,0.01);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
