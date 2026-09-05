#property strict
#property script_show_confirm false

// Program 7, Phase 07 — before/after candidate-level parity snapshot for Order Block's
// displacement migration. Engine-isolated at the CFTSOrderBlockCandidateDetector level (not the
// full CFTSOrderBlockEngine coordinator): BuildDisplacement() lives here, and this is the exact
// code path exercised both for candidate scoring and the final committed displacement. Testing at
// this level directly and precisely exercises the migrated code without requiring a live Market
// Structure/Liquidity engine (whose full dependency wiring Program 5's own dedicated test file
// documents as infeasible in this project's current state -- see
// Tests/Unit/MarketStructure/FTS_Test_MarketStructure_Validation.mq5's own header comment).
//
// Structure-break events are synthetically generated (NOT a Market Structure engine reproduction)
// from real historical price data at deterministic, real bar positions, purely to drive many
// origin/break candidate searches across genuine price action. The same synthetic break set is
// used for both the "before" and "after" runs, making this a controlled, fair, apples-to-apples
// comparison of BuildDisplacement()'s own arithmetic -- not a claim of real market-structure
// accuracy.
//
// Progress is checkpointed to a file (not Print/PrintFormat): scripts launched via the /config
// StartUp mechanism never flush Journal output to Logs\*.log in this environment (Phase 06 finding).

#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>

#define SnapshotLabel "after"

#define STUDY_PAIR_COUNT 9
string   g_symbols[STUDY_PAIR_COUNT]     = {"EURUSD","EURUSD","EURUSD","GBPUSD","GBPUSD","GBPUSD","USDJPY","USDJPY","USDJPY"};
ENUM_TIMEFRAMES g_timeframes[STUDY_PAIR_COUNT] = {PERIOD_M15,PERIOD_H1,PERIOD_H4,PERIOD_M15,PERIOD_H1,PERIOD_H4,PERIOD_M15,PERIOD_H1,PERIOD_H4};

#define STUDY_BAR_COUNT 300
#define STUDY_ATR_PERIOD 14

int g_checkpoint_handle=INVALID_HANDLE;

void Checkpoint(const string text)
  {
   if(g_checkpoint_handle==INVALID_HANDLE)
      return;
   FileWrite(g_checkpoint_handle,text);
   FileFlush(g_checkpoint_handle);
  }

//+------------------------------------------------------------------+
//| Build one synthetic-but-valid structure-break event from real     |
//| historical bars at a specific series index.                      |
//+------------------------------------------------------------------+
bool BuildSyntheticBreak(const string symbol,const ENUM_TIMEFRAMES timeframe,
                         const MqlRates &rates[],const int break_index,
                         SFTSStructureBreakEvent &out_event,string &error_message)
  {
   out_event.Reset();
   error_message="";

   const int swing_index=break_index+3;
   const int momentum_index=break_index+8;

   if(swing_index>=ArraySize(rates) || momentum_index>=ArraySize(rates))
     {
      error_message="Insufficient bars for synthetic break construction.";
      return(false);
     }

   const bool bullish=(rates[break_index].close>rates[momentum_index].close);
   const ENUM_FTS_BREAK_DIRECTION direction=(bullish?FTS_BREAK_DIRECTION_BULLISH:FTS_BREAK_DIRECTION_BEARISH);
   const ENUM_FTS_STRUCTURE_POINT_TYPE swing_type=(bullish?FTS_SWING_HIGH:FTS_SWING_LOW);
   const ENUM_FTS_MARKET_TREND trend=(bullish?FTS_TREND_BULLISH:FTS_TREND_BEARISH);

   const double broken_level=(bullish?rates[swing_index].high:rates[swing_index].low);
   const double symbol_point=SymbolInfoDouble(symbol,SYMBOL_POINT);
   const double offset=(symbol_point>0.0?symbol_point:0.00001)*20.0;
   // Always pushed further from the broken level itself (not from close), guaranteeing a
   // meaningful, always-positive penetration_distance decoupled from any coincidental price match.
   const double confirmation_price=(bullish?broken_level+offset:broken_level-offset);
   const double penetration_distance=MathAbs(confirmation_price-broken_level);

   SFTSSwingPoint swing;
   swing.Reset();
   swing.time=rates[swing_index].time;
   swing.confirmation_time=rates[break_index].time;
   swing.timeframe=timeframe;
   swing.shift=swing_index+1;
   swing.confirmation_shift=break_index+1;
   swing.price=broken_level;
   swing.type=swing_type;
   swing.ownership=FTS_PIVOT_OWNER_SWING;
   swing.classification=(bullish?FTS_STRUCTURE_HH:FTS_STRUCTURE_LL);
   swing.confirmed=true;
   swing.valid=true;

   SFTSStructureVisualizationGeometry geometry;
   geometry.Reset();
   geometry.geometry_type=(bullish?FTS_STRUCTURE_GEOMETRY_BOS_LINE:FTS_STRUCTURE_GEOMETRY_BOS_LINE);
   geometry.direction=direction;
   geometry.ownership=FTS_PIVOT_OWNER_SWING;
   geometry.anchor_time_1=rates[swing_index].time;
   geometry.anchor_time_2=rates[break_index].time;
   geometry.anchor_price_1=broken_level;
   geometry.anchor_price_2=broken_level;
   geometry.label_price=broken_level;
   geometry.label_text=StringFormat("SyntheticBOS_%d",break_index);
   geometry.object_key=StringFormat("SyntheticBOS_%s_%d_%d",symbol,(int)timeframe,break_index);
   geometry.horizontal=true;
   geometry.extend_right=false;
   geometry.immutable=true;
   geometry.valid=true;

   out_event.symbol=symbol;
   out_event.timeframe=timeframe;
   out_event.break_type=FTS_BREAK_BOS;
   out_event.direction=direction;
   out_event.ownership=FTS_PIVOT_OWNER_SWING;
   out_event.previous_trend=trend;
   out_event.resulting_trend=trend;
   out_event.broken_swing=swing;
   out_event.break_time=rates[break_index].time;
   out_event.break_bar_shift=break_index+1;
   out_event.broken_level=broken_level;
   out_event.confirmation_price=confirmation_price;
   out_event.penetration_distance=penetration_distance;
   out_event.geometry=geometry;
   out_event.close_confirmed=true;
   out_event.wick_confirmed=true;
   out_event.confirmed=true;
   out_event.valid=true;

   return(true);
  }

void OnStart()
  {
   string checkpoint_filename=StringFormat("Program07_OB_Candidates_Checkpoints_%s.csv",SnapshotLabel);
   g_checkpoint_handle=FileOpen(checkpoint_filename,FILE_WRITE|FILE_CSV|FILE_ANSI,';');
   Checkpoint("1_ENTERED_ONSTART");

   string summary_filename=StringFormat("Program07_OB_Candidates_Summary_%s.csv",SnapshotLabel);
   int summary_handle=FileOpen(summary_filename,FILE_WRITE|FILE_CSV|FILE_ANSI,';');
   FileWrite(summary_handle,"pair_index","symbol","timeframe","input_bar_count",
             "input_structure_break_count","detected_candidate_count","bullish_candidate_count",
             "bearish_candidate_count","rejected_origin_count","rejected_displacement_count",
             "duplicate_rejection_count","status","error_message");

   string detail_filename=StringFormat("Program07_OB_Candidates_Detail_%s.csv",SnapshotLabel);
   int detail_handle=FileOpen(detail_filename,FILE_WRITE|FILE_CSV|FILE_ANSI,';');
   FileWrite(detail_handle,"pair_index","symbol","timeframe","candidate_index","direction",
             "start_time","start_shift","end_time","end_shift","bar_count","start_price","end_price",
             "highest_price","lowest_price","displacement_distance","displacement_points",
             "atr_value","atr_ratio","aggregate_body","aggregate_range","aggregate_body_ratio",
             "aggregate_tick_volume","impulsive","atr_confirmed","body_confirmed","displacement_valid",
             "zone_low","zone_high","proximal_level","distal_level");

   for(int pair_index=0;pair_index<STUDY_PAIR_COUNT;pair_index++)
     {
      string symbol=g_symbols[pair_index];
      ENUM_TIMEFRAMES timeframe=g_timeframes[pair_index];

      Checkpoint(StringFormat("2_PAIR_%d_START symbol=%s timeframe=%s",pair_index,symbol,EnumToString(timeframe)));

      SymbolSelect(symbol,true);
      long synchronized=0;
      int sync_attempts=0;
      while(sync_attempts<30)
        {
         MqlRates warmup[];
         CopyRates(symbol,timeframe,0,10,warmup);
         if(SeriesInfoInteger(symbol,timeframe,SERIES_SYNCHRONIZED,synchronized) && synchronized!=0)
            break;
         sync_attempts++;
         Sleep(1000);
        }
      Checkpoint(StringFormat("3_PAIR_%d_SYNC attempts=%d synchronized=%d",pair_index,sync_attempts,(int)synchronized));

      MqlRates rates[];
      ArraySetAsSeries(rates,true);
      int copied=CopyRates(symbol,timeframe,1,STUDY_BAR_COUNT,rates);
      Checkpoint(StringFormat("4_PAIR_%d_COPYRATES copied=%d",pair_index,copied));

      if(copied<100)
        {
         FileWrite(summary_handle,pair_index,symbol,EnumToString(timeframe),copied,
                   0,0,0,0,0,0,0,"FAILED_INSUFFICIENT_BARS","");
         continue;
        }

      int atr_handle=iATR(symbol,timeframe,STUDY_ATR_PERIOD);
      if(atr_handle==INVALID_HANDLE)
        {
         FileWrite(summary_handle,pair_index,symbol,EnumToString(timeframe),copied,
                   0,0,0,0,0,0,0,"FAILED_ATR_HANDLE",StringFormat("error=%d",GetLastError()));
         continue;
        }

      int atr_wait=0;
      while(BarsCalculated(atr_handle)<=STUDY_ATR_PERIOD && atr_wait<30)
        {
         Sleep(500);
         atr_wait++;
        }

      double atr_values[];
      ArrayResize(atr_values,copied);
      bool atr_ok=true;
      for(int i=0;i<copied;i++)
        {
         double v[];
         if(CopyBuffer(atr_handle,0,rates[i].time,1,v)!=1 || !MathIsValidNumber(v[0]) || v[0]<=0.0)
           {
            atr_ok=false;
            break;
           }
         atr_values[i]=v[0];
        }
      IndicatorRelease(atr_handle);

      if(!atr_ok)
        {
         FileWrite(summary_handle,pair_index,symbol,EnumToString(timeframe),copied,
                   0,0,0,0,0,0,0,"FAILED_ATR_VALUES","");
         continue;
        }

      Checkpoint(StringFormat("5_PAIR_%d_ATR_READY",pair_index));

      SFTSTimeframeBar bars[];
      ArrayResize(bars,copied);
      for(int i=0;i<copied;i++)
        {
         bars[i].symbol=symbol;
         bars[i].timeframe=timeframe;
         bars[i].shift=i+1;
         bars[i].open_time=rates[i].time;
         bars[i].close_time=(i>0?rates[i-1].time:rates[i].time+PeriodSeconds(timeframe));
         bars[i].open=rates[i].open;
         bars[i].high=rates[i].high;
         bars[i].low=rates[i].low;
         bars[i].close=rates[i].close;
         bars[i].tick_volume=rates[i].tick_volume;
         bars[i].real_volume=rates[i].real_volume;
         bars[i].spread=rates[i].spread;
         bars[i].forming=false;
         bars[i].valid=true;
        }

      SFTSStructureBreakEvent breaks[];
      int break_count=0;
      ArrayResize(breaks,copied);
      for(int idx=copied-20;idx>=20;idx-=15)
        {
         SFTSStructureBreakEvent ev;
         string build_error="";
         if(BuildSyntheticBreak(symbol,timeframe,rates,idx,ev,build_error))
           {
            breaks[break_count]=ev;
            break_count++;
           }
        }
      ArrayResize(breaks,break_count);

      Checkpoint(StringFormat("6_PAIR_%d_BREAKS_BUILT count=%d",pair_index,break_count));

      if(break_count<1)
        {
         FileWrite(summary_handle,pair_index,symbol,EnumToString(timeframe),copied,
                   0,0,0,0,0,0,0,"FAILED_NO_BREAKS","");
         continue;
        }

      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();

      string init_error="";
      bool initialized=detector.Initialize(symbol,config,init_error);
      Checkpoint(StringFormat("7_PAIR_%d_DETECTOR_INIT=%s error=%s",pair_index,initialized?"TRUE":"FALSE",init_error));

      if(!initialized)
        {
         FileWrite(summary_handle,pair_index,symbol,EnumToString(timeframe),copied,
                   break_count,0,0,0,0,0,0,"FAILED_INIT",init_error);
         continue;
        }

      SFTSOrderBlockStatistics statistics;
      statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult result;
      result.Reset();
      string detect_error="";

      bool detected=detector.Detect(bars,copied,breaks,break_count,atr_values,copied,
                                     statistics,result,detect_error);
      Checkpoint(StringFormat("8_PAIR_%d_DETECT=%s error=%s candidates=%d",
                 pair_index,detected?"TRUE":"FALSE",detect_error,result.detected_candidate_count));

      detector.Shutdown();

      FileWrite(summary_handle,pair_index,symbol,EnumToString(timeframe),copied,
                break_count,result.detected_candidate_count,result.bullish_candidate_count,
                result.bearish_candidate_count,result.rejected_origin_count,
                result.rejected_displacement_count,result.duplicate_rejection_count,
                detected?"OK":"DETECT_FAILED",detect_error);

      int candidate_count=ArraySize(result.candidates);
      for(int c=0;c<candidate_count;c++)
        {
         SFTSOrderBlock block=result.candidates[c];
         FileWrite(detail_handle,pair_index,symbol,EnumToString(timeframe),c,
                   (int)block.displacement.direction,
                   TimeToString(block.displacement.start_time,TIME_DATE|TIME_MINUTES),
                   block.displacement.start_shift,
                   TimeToString(block.displacement.end_time,TIME_DATE|TIME_MINUTES),
                   block.displacement.end_shift,
                   block.displacement.bar_count,
                   DoubleToString(block.displacement.start_price,8),
                   DoubleToString(block.displacement.end_price,8),
                   DoubleToString(block.displacement.highest_price,8),
                   DoubleToString(block.displacement.lowest_price,8),
                   DoubleToString(block.displacement.displacement_distance,8),
                   DoubleToString(block.displacement.displacement_points,8),
                   DoubleToString(block.displacement.atr_value,8),
                   DoubleToString(block.displacement.atr_ratio,8),
                   DoubleToString(block.displacement.aggregate_body,8),
                   DoubleToString(block.displacement.aggregate_range,8),
                   DoubleToString(block.displacement.aggregate_body_ratio,8),
                   block.displacement.aggregate_tick_volume,
                   (block.displacement.impulsive?"TRUE":"FALSE"),
                   (block.displacement.atr_confirmed?"TRUE":"FALSE"),
                   (block.displacement.body_confirmed?"TRUE":"FALSE"),
                   (block.displacement.valid?"TRUE":"FALSE"),
                   DoubleToString(block.zone_low,8),
                   DoubleToString(block.zone_high,8),
                   DoubleToString(block.proximal_level,8),
                   DoubleToString(block.distal_level,8));
        }

      Checkpoint(StringFormat("9_PAIR_%d_COMPLETE candidates_written=%d",pair_index,candidate_count));
     }

   FileFlush(summary_handle);
   FileClose(summary_handle);
   FileFlush(detail_handle);
   FileClose(detail_handle);

   Checkpoint(StringFormat("10_ALL_PAIRS_COMPLETE label=%s",SnapshotLabel));
   FileClose(g_checkpoint_handle);
  }
