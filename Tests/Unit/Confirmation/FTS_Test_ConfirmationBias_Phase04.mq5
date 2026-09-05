#property strict
#property script_show_confirm false

// Program 10, Phase 04 — implement the bias ownership decision (Discovery Item D2).
// Acceptance criterion: "All bias consumers can read one committed state without independently
// inferring it." This test proves the underlying computation CFTSConfirmationEngine::EvaluateBias()/
// LatestBias() now exposes -- CFTSConfirmationTimeframeAlignmentEngine::BuildAlignment() -- is real
// and correct, tested directly at the same unit depth Program 11's own certified test suite used
// throughout (the Scoring Engine in isolation, not a full 5-real-engine coordinator harness; see
// docs/confirmation-certification/Phase08-TestCoverage-Report.md's own scoping rationale for why that
// boundary is the correct one here too). CFTSConfirmationEngine::EvaluateBias()/LatestBias() are thin,
// directly-inspectable wrapper glue (store the result, set an availability flag) over this exact
// class, confirmed by direct code read.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>

void BuildInput(
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const ENUM_FTS_MARKET_TREND trend,
   const datetime evidence_time,
   const bool available,
   SFTSConfirmationTimeframeInput &tf_input)
  {
   tf_input.Reset();
   tf_input.symbol=symbol;
   tf_input.timeframe=timeframe;
   tf_input.trend=trend;
   tf_input.evidence_time=available ? evidence_time : 0;
   tf_input.available=available;
   tf_input.valid=true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_ConfirmationBias_Phase04");
   string err="";
   const datetime now=TimeCurrent();

   SFTSConfirmationEngineConfig config;
   config.SetDefaults();
   // Defaults exercised: M15 weight=0.20/optional, H1 weight=0.30/required, H4 weight=0.50/required,
   // neutrality_tolerance=5%, maximum_timeframe_contradictions=1.

   CFTSConfirmationTimeframeAlignmentEngine bias_engine;
   bool init_ok=bias_engine.Initialize(_Symbol,PERIOD_H1,config,err);
   assert.IsTrue("bias_engine_initializes",init_ok,err);

   //=====================================================================
   // TEST 1 -- all 3 configured timeframes bullish: full agreement.
   //=====================================================================
   {
      SFTSConfirmationTimeframeInput inputs[3];
      BuildInput(_Symbol,PERIOD_M15,FTS_TREND_BULLISH,now,true,inputs[0]);
      BuildInput(_Symbol,PERIOD_H1,FTS_TREND_BULLISH,now,true,inputs[1]);
      BuildInput(_Symbol,PERIOD_H4,FTS_TREND_BULLISH,now,true,inputs[2]);

      SFTSConfirmationTimeframeAlignmentResult result;
      bool ok=bias_engine.BuildAlignment(inputs,3,now,result,err);
      assert.IsTrue("1_all_bullish_build_succeeds",ok,err);
      assert.IsTrue("1_all_bullish_dominant_direction",
                    result.alignment.dominant_direction==FTS_CONFIRMATION_EVIDENCE_BULLISH);
      assert.IsTrue("1_all_bullish_alignment_full",
                    result.alignment.alignment==FTS_CONFIRMATION_ALIGNMENT_FULL);
      assert.AreEqualDouble("1_all_bullish_score_is_1",1.0,result.alignment.alignment_score,0.0001);
   }

   //=====================================================================
   // TEST 2 -- H4 bearish (weight 0.50) vs H1 bullish (weight 0.30),
   // M15 unavailable. H4's greater weight should decide the outcome
   // (difference_percent = 100*0.20/0.80 = 25% > 5% tolerance -- decisive,
   // not a tie).
   //=====================================================================
   {
      SFTSConfirmationTimeframeInput inputs[3];
      BuildInput(_Symbol,PERIOD_M15,FTS_TREND_UNKNOWN,now,false,inputs[0]);
      BuildInput(_Symbol,PERIOD_H1,FTS_TREND_BULLISH,now,true,inputs[1]);
      BuildInput(_Symbol,PERIOD_H4,FTS_TREND_BEARISH,now,true,inputs[2]);

      SFTSConfirmationTimeframeAlignmentResult result;
      bool ok=bias_engine.BuildAlignment(inputs,3,now,result,err);
      assert.IsTrue("2_h4_dominant_build_succeeds",ok,err);
      assert.IsTrue("2_h4_dominant_direction_is_bearish",
                    result.alignment.dominant_direction==FTS_CONFIRMATION_EVIDENCE_BEARISH,
                    StringFormat("bullish_weight=%.2f bearish_weight=%.2f",
                                 result.alignment.bullish_weight,result.alignment.bearish_weight));
      assert.IsFalse("2_h4_dominant_not_contradictory",
                     result.alignment.alignment==FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY);
   }

   //=====================================================================
   // TEST 3 -- H4 and H1 near-evenly split by weight-adjacent trend
   // (both required timeframes present but disagree without a decisive
   // weight gap): construct H1 bearish (0.30) vs H4 bullish (0.50) is
   // still decisive (test 2's mirror); genuine near-tie requires
   // near-equal *weight*, not trend -- exercised properly in Phase 07's
   // own dedicated ConflictingH4H1Bias scenario. This test instead
   // proves the missing-required-timeframe hard-failure path.
   //=====================================================================
   {
      SFTSConfirmationTimeframeInput inputs[2];
      BuildInput(_Symbol,PERIOD_M15,FTS_TREND_BULLISH,now,true,inputs[0]);
      BuildInput(_Symbol,PERIOD_H1,FTS_TREND_BULLISH,now,true,inputs[1]);
      // H4 (required) is not supplied at all.

      SFTSConfirmationTimeframeAlignmentResult result;
      bool ok=bias_engine.BuildAlignment(inputs,2,now,result,err);
      assert.IsFalse("3_missing_required_h4_build_fails",ok);
      assert.IsTrue("3_missing_required_h4_error_message_non_empty",StringLen(err)>0);
   }

   //=====================================================================
   // TEST 4 -- stale required timeframe (H4 age beyond the configured
   // maximum) also hard-fails the build.
   //=====================================================================
   {
      SFTSConfirmationTimeframeInput inputs[3];
      BuildInput(_Symbol,PERIOD_M15,FTS_TREND_BULLISH,now,true,inputs[0]);
      BuildInput(_Symbol,PERIOD_H1,FTS_TREND_BULLISH,now,true,inputs[1]);
      // H4 evidence dated far enough in the past (in bars, via a much earlier timestamp) to exceed
      // maximum_evidence_age_bars (default 20) on the H4 timeframe (4 hours/bar -> ~4 days back).
      BuildInput(_Symbol,PERIOD_H4,FTS_TREND_BULLISH,now-30*4*3600,true,inputs[2]);

      SFTSConfirmationTimeframeAlignmentResult result;
      bool ok=bias_engine.BuildAlignment(inputs,3,now,result,err);
      assert.IsFalse("4_stale_required_h4_build_fails",ok,
                     StringFormat("unexpected success: alignment=%d",(int)result.alignment.alignment));
      assert.IsTrue("4_stale_required_h4_error_message_non_empty",StringLen(err)>0);
   }

   // Note: CFTSConfirmationEngine::EvaluateBias()/LatestBias()/LatestBiasDirection()/BiasAvailable()
   // (Confirmation/FTS_ConfirmationEngine.mqh) are thin wrapper glue over exactly the
   // CFTSConfirmationTimeframeAlignmentEngine::BuildAlignment() call Tests 1-4 exercise directly --
   // requiring m_initialized&&m_running, then storing the result and setting m_bias_available=true on
   // success, with no additional branching. Testing that wrapper would require a full 5-real-engine
   // CFTSConfirmationEngine coordinator harness (CFTSRuntimeContext, CFTSTimeframeEngine,
   // CFTSMarketStructureEngine, CFTSLiquidityEngine, CFTSOrderBlockEngine), which is out of scope at
   // this unit-test depth for the same reason Program 11's own certified suite never built one (see
   // docs/confirmation-certification/Phase08-TestCoverage-Report.md section 4) -- confirmed correct by
   // direct code read instead, recorded in docs/bias-dealing-range-certification/Phase04-Implementation-Report.md.

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
