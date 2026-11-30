#property strict
#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>
#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Entry_TargetRounding");
   string err="";
   SFTSEntryEngineConfig config; config.SetDefaults();
   config.take_profit_method=FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;
   CFTSEntryTakeProfitCalculator targets;
   CFTSEntryRiskCalculator risk;
   assert.IsTrue("targets_initialize",targets.Initialize(_Symbol,_Period,config,err),err);
   assert.IsTrue("risk_initialize",risk.Initialize(_Symbol,_Period,config,err),err);
   double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   double tick=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   int digits=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   int distances[3]={81,80,51};
   for(int side=0;side<2;side++)
      for(int n=0;n<3;n++)
        {
         string tag=StringFormat("side_%d_risk_%d",side,distances[n]);
         ENUM_FTS_ENTRY_DIRECTION direction=(side==0 ? FTS_ENTRY_BUY : FTS_ENTRY_SELL);
         double entry=1.12345;
         SFTSConfirmationResult confirmation; confirmation.Reset(); confirmation.symbol=_Symbol; confirmation.timeframe=_Period;
         SFTSEntryPriceResult price; price.Reset(); price.calculated_price=entry;
         price.current_market_price=entry; price.market_entry=true; price.normalized=true; price.valid=true;
         SFTSEntryStopLossResult stop; stop.Reset();
         stop.risk_distance=distances[n]*point; stop.risk_points=distances[n];
         stop.calculated_price=NormalizeDouble(side==0 ? entry-stop.risk_distance : entry+stop.risk_distance,digits);
         stop.structural_level=stop.calculated_price; stop.below_entry=(side==0); stop.above_entry=(side==1);
         stop.structurally_anchored=true; stop.normalized=true; stop.valid=true;
         SFTSEntryTakeProfitResult ladder;
         bool calculated=targets.Calculate(confirmation,direction,price,stop,ladder,err);
         assert.IsTrue(tag+"_targets_calculate",calculated,err);
         if(!calculated) continue;
         for(int i=0;i<3;i++)
           {
            double raw=side==0 ? entry+stop.risk_distance*config.target_risk_reward[i] : entry-stop.risk_distance*config.target_risk_reward[i];
            double actual=ladder.targets[i].target_price;
            assert.IsTrue(tag+StringFormat("_target_%d_never_rounds_toward_entry",i),side==0 ? actual>=raw-1e-12 : actual<=raw+1e-12);
            assert.IsTrue(tag+StringFormat("_target_%d_on_tick_grid",i),MathAbs(actual/tick-MathRound(actual/tick))<1e-7);
            assert.IsTrue(tag+StringFormat("_target_%d_less_than_one_tick_adjustment",i),MathAbs(actual-raw)<tick+1e-12);
           }
         SFTSEntryRiskResult measured;
         assert.IsTrue(tag+"_minimum_rr_preserved",risk.Calculate(price,stop,ladder,measured,err),err);
         assert.IsTrue(tag+"_minimum_rr_not_lowered",measured.minimum_risk_reward>=config.minimum_risk_reward-1e-8);
        }
   CFTSTestResultReporter reporter; reporter.Report(assert,err);
  }
