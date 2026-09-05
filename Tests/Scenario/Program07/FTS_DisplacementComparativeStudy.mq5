#property strict
#property script_show_confirm false

// Program 7, Discovery Item D1 support work — bounded comparative study of FVG's and Order Block's
// independent displacement definitions on real historical data.
//
// READ-ONLY, HISTORICAL-DATA-ONLY. This script never calls OrderSend/OrderCheck, never modifies any
// account or trading state, never navigates or alters any chart, and never touches
// FairValueGap/FTS_FairValueGapEngine.mqh or OrderBlock/FTS_OrderBlockEngine.mqh. Both formulas below
// are independent re-implementations, transcribed and verified field-by-field against the real source
// during this program's Phase 01/02 (see docs/displacement-consolidation/progress.md) -- production
// code is not instantiated or modified by this study.
//
// Output: two files under Files/Program07_DisplacementStudy/ (this terminal's MQL5/Files sandbox):
//   DisplacementStudy_Detail.csv    -- one row per evaluated closed bar (the reproducible raw dataset)
//   DisplacementStudy_Summary.txt   -- aggregated statistics, methodology, and the exact formulas used

#define STUDY_SYMBOL_COUNT     3
#define STUDY_TIMEFRAME_COUNT  3
#define STUDY_SESSION_COUNT    4
#define STUDY_REGIME_COUNT     3
#define STUDY_MAX_EXAMPLES     5

// ---- Study configuration (fixed for reproducibility) ----
string   StudySymbols[STUDY_SYMBOL_COUNT]       = {"EURUSD","GBPUSD","USDJPY"};
ENUM_TIMEFRAMES StudyTimeframes[STUDY_TIMEFRAME_COUNT] = {PERIOD_M15,PERIOD_H1,PERIOD_H4};
string   StudyTimeframeNames[STUDY_TIMEFRAME_COUNT]    = {"M15","H1","H4"};
datetime StudyDateFrom = D'2023.01.01 00:00';
datetime StudyDateTo   = D'2024.01.01 00:00';

// FVG parameters (exact defaults transcribed from FairValueGap/FTS_FairValueGapEngine.mqh SetDefaults())
double FvgMinBodyRatio            = 0.0;    // minimum_middle_body_ratio
double FvgMinDisplacementPercent  = 0.0;    // minimum_displacement_percent
bool   FvgRequireAutomaticGate    = true;   // require_middle_candle_displacement
int    FvgThresholdLookbackBars   = 100;    // FTS_FVG_DEFAULT_THRESHOLD_LOOKBACK

// Order Block parameters (exact defaults transcribed from OrderBlock/FTS_OrderBlockEngine.mqh SetDefaults())
int    ObMinDisplacementPoints    = 5;      // FTS_DEFAULT_MIN_DISPLACEMENT_POINTS
double ObMinAtrRatio              = 1.0;    // FTS_DEFAULT_MIN_DISPLACEMENT_ATR_RATIO
double ObMinBodyRatio             = 0.50;   // FTS_DEFAULT_MIN_BODY_RATIO
bool   ObRequireAtrConfirmation   = true;
bool   ObRequireBodyConfirmation  = true;
int    ObOriginSearchBars         = 12;     // FTS_DEFAULT_ORIGIN_SEARCH_BARS

#define ATR_PERIOD 14

//+------------------------------------------------------------------+
//| Per-bar evaluation record (one row of the reproducible dataset). |
//+------------------------------------------------------------------+
struct SObservation
  {
   string   symbol;
   string   timeframe_name;
   datetime bar_time;
   int      session;      // 0=Asian 1=London 2=NewYork 3=Overlap/Other (broker-server-hour based)
   int      regime_vol;   // 0=Low 1=Medium 2=High (tercile of rolling ATR at this bar)
   int      trend_regime; // 0=Ranging 1=TrendingUp 2=TrendingDown (20-bar heuristic)
   double   open,high,low,close;
   double   body,range;
   double   atr_value;
   bool     bull_candle;
   double   fvg_displacement_percent;
   double   fvg_middle_body_ratio;
   double   fvg_automatic_threshold;
   bool     fvg_verdict;
   double   ob_displacement_distance;
   double   ob_displacement_points;
   double   ob_atr_ratio;
   double   ob_body_ratio;
   bool     ob_points_confirmed;
   bool     ob_atr_confirmed;
   bool     ob_body_confirmed;
   bool     ob_verdict;
   string   classification; // BOTH / FVG_ONLY / OB_ONLY / NEITHER
  };

//+------------------------------------------------------------------+
//| Aggregate counters/sums for one classification group.            |
//+------------------------------------------------------------------+
struct SGroupStats
  {
   long   count;
   double sum_body;
   double sum_range;
   double sum_atr_ratio;
   double sum_points;

   void Reset() { count=0; sum_body=0; sum_range=0; sum_atr_ratio=0; sum_points=0; }

   void Add(const SObservation &o)
     {
      count++;
      sum_body+=o.body;
      sum_range+=o.range;
      sum_atr_ratio+=o.ob_atr_ratio;
      sum_points+=o.ob_displacement_points;
     }

   double AvgBody() const     { return(count>0 ? sum_body/count : 0.0); }
   double AvgRange() const    { return(count>0 ? sum_range/count : 0.0); }
   double AvgAtrRatio() const { return(count>0 ? sum_atr_ratio/count : 0.0); }
   double AvgPoints() const   { return(count>0 ? sum_points/count : 0.0); }
  };

//+------------------------------------------------------------------+
//| Full aggregate for one symbol/timeframe pair.                    |
//+------------------------------------------------------------------+
struct SPairAggregate
  {
   string      symbol;
   string      timeframe_name;
   long        total_evaluated;
   SGroupStats both_group;
   SGroupStats fvg_only_group;
   SGroupStats ob_only_group;
   SGroupStats neither_group;
   long        directional_agree;
   long        directional_disagree_count;
   // session[session_index] -> counts per classification
   long        session_both[STUDY_SESSION_COUNT];
   long        session_fvg_only[STUDY_SESSION_COUNT];
   long        session_ob_only[STUDY_SESSION_COUNT];
   long        session_neither[STUDY_SESSION_COUNT];
   long        vol_both[STUDY_REGIME_COUNT];
   long        vol_fvg_only[STUDY_REGIME_COUNT];
   long        vol_ob_only[STUDY_REGIME_COUNT];
   long        vol_neither[STUDY_REGIME_COUNT];
   long        trend_both[STUDY_REGIME_COUNT];
   long        trend_fvg_only[STUDY_REGIME_COUNT];
   long        trend_ob_only[STUDY_REGIME_COUNT];
   long        trend_neither[STUDY_REGIME_COUNT];
   // OrderBlock "natural multi-bar leg" detections (independent count, not part of the per-bar matrix)
   long        ob_natural_leg_detections;
   // representative examples (single most-extreme example captured per category)
   SObservation example_both;
   SObservation example_fvg_only;
   SObservation example_ob_only;
   bool        has_example_both;
   bool        has_example_fvg_only;
   bool        has_example_ob_only;
   double      best_fvg_only_margin;
   double      best_ob_only_margin;

   void Reset()
     {
      total_evaluated=0;
      both_group.Reset(); fvg_only_group.Reset(); ob_only_group.Reset(); neither_group.Reset();
      directional_agree=0; directional_disagree_count=0;
      for(int i=0;i<STUDY_SESSION_COUNT;i++)
        { session_both[i]=0; session_fvg_only[i]=0; session_ob_only[i]=0; session_neither[i]=0; }
      for(int i=0;i<STUDY_REGIME_COUNT;i++)
        {
         vol_both[i]=0; vol_fvg_only[i]=0; vol_ob_only[i]=0; vol_neither[i]=0;
         trend_both[i]=0; trend_fvg_only[i]=0; trend_ob_only[i]=0; trend_neither[i]=0;
        }
      ob_natural_leg_detections=0;
      has_example_both=false; has_example_fvg_only=false; has_example_ob_only=false;
      best_fvg_only_margin=-1.0; best_ob_only_margin=-1.0;
     }
  };

SPairAggregate PairResults[STUDY_SYMBOL_COUNT*STUDY_TIMEFRAME_COUNT];

//+------------------------------------------------------------------+
//| Wilder's ATR, computed independently for full determinism        |
//| (documented gotcha from Program 4: indicator-handle freshness    |
//| timing should not be relied on for a deterministic batch study). |
//| rates[] is series-ordered (index 0 = newest). Returns atr[] in   |
//| the same order; atr[i] is undefined (0) for i >= n-ATR_PERIOD.   |
//+------------------------------------------------------------------+
void ComputeWilderAtr(const MqlRates &rates[],const int n,double &atr[])
  {
   ArrayResize(atr,n);
   for(int i=0;i<n;i++) atr[i]=0.0;

   if(n<=ATR_PERIOD) return;

   // True range, oldest-to-newest accumulation (index n-1 is oldest).
   double tr[];
   ArrayResize(tr,n);
   for(int i=0;i<n;i++)
     {
      if(i==n-1) { tr[i]=rates[i].high-rates[i].low; continue; }
      double hl=rates[i].high-rates[i].low;
      double hc=MathAbs(rates[i].high-rates[i+1].close);
      double lc=MathAbs(rates[i].low-rates[i+1].close);
      tr[i]=MathMax(hl,MathMax(hc,lc));
     }

   // Seed: simple average of the oldest ATR_PERIOD true-range values.
   int seed_index=n-ATR_PERIOD;
   double seed_sum=0.0;
   for(int i=seed_index;i<n;i++) seed_sum+=tr[i];
   atr[seed_index]=seed_sum/ATR_PERIOD;

   // Wilder smoothing forward toward index 0 (newest).
   for(int i=seed_index-1;i>=0;i--)
      atr[i]=((atr[i+1]*(ATR_PERIOD-1))+tr[i])/ATR_PERIOD;
  }

//+------------------------------------------------------------------+
//| Session classification from broker-server bar-open hour.         |
//+------------------------------------------------------------------+
int ClassifySession(const datetime bar_time)
  {
   MqlDateTime dt;
   TimeToStruct(bar_time,dt);
   int h=dt.hour;
   if(h>=0 && h<7)   return(0); // Asian
   if(h>=7 && h<13)  return(1); // London
   if(h>=13 && h<17) return(3); // London/NY overlap
   if(h>=17 && h<21) return(2); // New York
   return(3);                   // Late/other -> bucketed with overlap
  }

//+------------------------------------------------------------------+
//| Volatility regime: tercile of this bar's ATR against the whole   |
//| symbol/timeframe series' ATR distribution (computed by caller).  |
//+------------------------------------------------------------------+
int ClassifyVolatilityRegime(const double atr_value,const double low_cut,const double high_cut)
  {
   if(atr_value<=low_cut)  return(0);
   if(atr_value>=high_cut) return(2);
   return(1);
  }

//+------------------------------------------------------------------+
//| Simple 20-bar directional-move heuristic (documented as a bounded|
//| proxy, not a re-implementation of Market Structure's own BOS/    |
//| CHOCH-based regime classification, which is out of this study's  |
//| scope).                                                          |
//+------------------------------------------------------------------+
int ClassifyTrendRegime(const MqlRates &rates[],const int n,const int i)
  {
   int window=20;
   int end=i+window;
   if(end>=n) end=n-1;
   if(end<=i) return(0);

   double net_move=rates[i].close-rates[end].close;
   double cumulative_range=0.0;
   for(int k=i;k<end;k++) cumulative_range+=(rates[k].high-rates[k].low);
   if(cumulative_range<=0.0) return(0);

   double ratio=net_move/cumulative_range;
   if(ratio>0.35)  return(1); // trending up
   if(ratio<-0.35) return(2); // trending down
   return(0);                 // ranging
  }

//+------------------------------------------------------------------+
//| FVG displacement classification -- exact re-implementation of    |
//| CalculateDisplacementMetrics()/ValidateDisplacementQuality()/     |
//| CalculateAutomaticThreshold() from FairValueGap/FTS_FairValueGapEngine.mqh. |
//+------------------------------------------------------------------+
void EvaluateFvgDisplacement(const MqlRates &rates[],const int n,const int i,SObservation &o)
  {
   o.body=MathAbs(rates[i].close-rates[i].open);
   o.range=rates[i].high-rates[i].low;

   if(o.range<=0.00000001 || rates[i].open<=0.0)
     {
      o.fvg_displacement_percent=0.0;
      o.fvg_middle_body_ratio=0.0;
      o.fvg_verdict=false;
      return;
     }

   o.fvg_displacement_percent=o.body/rates[i].open*100.0;
   double ratio=o.body/o.range;
   if(ratio<0.0) ratio=0.0;
   if(ratio>1.0) ratio=1.0;
   o.fvg_middle_body_ratio=ratio;

   // CalculateAutomaticThreshold(): average body-percent over [i, i+lookback) -- forward in this
   // series-ordered (newest-first) array means "the lookback window starting at this bar going
   // toward older bars", exactly matching the real function's own newer_shift-based window.
   int start=i;
   int finish=start+FvgThresholdLookbackBars;
   if(finish>n) finish=n;
   double sum=0.0;
   int count=0;
   for(int k=start;k<finish;k++)
     {
      if(rates[k].open<=0.0) continue;
      double bp=MathAbs(rates[k].close-rates[k].open)/rates[k].open*100.0;
      sum+=bp;
      count++;
     }
   o.fvg_automatic_threshold=(count>0 ? sum/count : 0.0);

   bool body_ok = (o.fvg_middle_body_ratio+0.00000001>=FvgMinBodyRatio);
   bool percent_ok = (o.fvg_displacement_percent+0.00000001>=FvgMinDisplacementPercent);
   bool threshold_ok = (!FvgRequireAutomaticGate) ||
                        (o.fvg_displacement_percent+0.00000001>=o.fvg_automatic_threshold);

   o.fvg_verdict = body_ok && percent_ok && threshold_ok;
  }

//+------------------------------------------------------------------+
//| Order Block displacement classification (single-candle leg:      |
//| origin=bar i+1, break=bar i) -- exact re-implementation of        |
//| BuildDisplacement()'s formulas from OrderBlock/FTS_OrderBlockEngine.mqh, |
//| specialized to a one-bar leg for a fair, apples-to-apples          |
//| comparison against FVG's own single-candle model.                |
//+------------------------------------------------------------------+
void EvaluateObDisplacementSingleBar(const MqlRates &rates[],const int i,const double point_size,
                                     const double atr_value,SObservation &o)
  {
   double origin_close=rates[i+1].close;
   double highest=MathMax(rates[i+1].high,rates[i].high);
   double lowest=MathMin(rates[i+1].low,rates[i].low);

   double distance;
   if(o.bull_candle)
      distance=highest-origin_close;
   else
      distance=origin_close-lowest;

   if(distance<0.0) distance=0.0;

   o.ob_displacement_distance=distance;
   o.ob_displacement_points=(point_size>0.0 ? distance/point_size : 0.0);
   o.ob_atr_ratio=(atr_value>0.0 ? distance/atr_value : 0.0);
   o.ob_body_ratio=(o.range>0.0 ? o.body/o.range : 0.0);

   o.ob_points_confirmed=(o.ob_displacement_points>=(double)ObMinDisplacementPoints);
   o.ob_atr_confirmed=(atr_value>0.0 && o.ob_atr_ratio>=ObMinAtrRatio);
   o.ob_body_confirmed=(o.ob_body_ratio>=ObMinBodyRatio);

   o.ob_verdict = o.ob_points_confirmed &&
                  (!ObRequireAtrConfirmation || o.ob_atr_confirmed) &&
                  (!ObRequireBodyConfirmation || o.ob_body_confirmed);
  }

//+------------------------------------------------------------------+
//| Order Block "natural" multi-bar leg detection: for break bar i,   |
//| search back up to ObOriginSearchBars for the most favorable       |
//| origin (matching the real engine's aggregation across the whole  |
//| leg), independent of the per-bar matched-pairs comparison above.  |
//+------------------------------------------------------------------+
bool EvaluateObNaturalLeg(const MqlRates &rates[],const int n,const int break_index,
                          const double point_size,const double atr_value,const bool bull_candle)
  {
   double best_distance=0.0;
   double best_body=0.0;
   double best_range=0.0;
   bool   found=false;

   int max_origin=break_index+ObOriginSearchBars;
   if(max_origin>=n) max_origin=n-1;

   double running_high=rates[break_index].high;
   double running_low=rates[break_index].low;
   double running_body=0.0;
   double running_range=0.0;

   for(int origin=break_index+1;origin<=max_origin;origin++)
     {
      running_high=MathMax(running_high,rates[origin].high);
      running_low=MathMin(running_low,rates[origin].low);
      running_body+=MathAbs(rates[origin].close-rates[origin].open);
      running_range+=MathMax(0.0,rates[origin].high-rates[origin].low);

      double origin_close=rates[origin].close;
      double distance=bull_candle ? (running_high-origin_close) : (origin_close-running_low);
      if(distance<0.0) distance=0.0;

      if(distance>best_distance)
        {
         best_distance=distance;
         best_body=running_body;
         best_range=running_range;
         found=true;
        }
     }

   if(!found) return(false);

   double points=(point_size>0.0 ? best_distance/point_size : 0.0);
   double atr_ratio=(atr_value>0.0 ? best_distance/atr_value : 0.0);
   double body_ratio=(best_range>0.0 ? best_body/best_range : 0.0);

   bool points_ok=(points>=(double)ObMinDisplacementPoints);
   bool atr_ok=(atr_value>0.0 && atr_ratio>=ObMinAtrRatio);
   bool body_ok=(body_ratio>=ObMinBodyRatio);

   return(points_ok && (!ObRequireAtrConfirmation || atr_ok) && (!ObRequireBodyConfirmation || body_ok));
  }

//+------------------------------------------------------------------+
//| Process one symbol/timeframe pair end to end.                    |
//+------------------------------------------------------------------+
void ProcessPair(const int pair_index,const string symbol,const ENUM_TIMEFRAMES tf,const string tf_name,
                 int &csv_handle)
  {
   SPairAggregate agg;
   agg.Reset();
   agg.symbol=symbol;
   agg.timeframe_name=tf_name;

   if(!SymbolSelect(symbol,true))
     {
      PrintFormat("FTS_STUDY_WARNING symbol=%s could not be selected, skipping.",symbol);
      PairResults[pair_index]=agg;
      return;
     }

   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(symbol,tf,StudyDateFrom,StudyDateTo,rates);
   if(copied<50)
     {
      PrintFormat("FTS_STUDY_WARNING symbol=%s tf=%s insufficient bars copied (%d), skipping.",
                  symbol,tf_name,copied);
      PairResults[pair_index]=agg;
      return;
     }
   ArraySetAsSeries(rates,true);

   double point_size=SymbolInfoDouble(symbol,SYMBOL_POINT);

   double atr[];
   ComputeWilderAtr(rates,copied,atr);

   // First pass: collect ATR distribution (only bars with a defined ATR) to derive tercile cuts.
   double atr_values_sorted[];
   ArrayResize(atr_values_sorted,0);
   for(int i=1;i<copied-1;i++)
     {
      if(atr[i]>0.0)
        {
         int sz=ArraySize(atr_values_sorted);
         ArrayResize(atr_values_sorted,sz+1);
         atr_values_sorted[sz]=atr[i];
        }
     }
   ArraySort(atr_values_sorted);
   double low_cut=0.0, high_cut=0.0;
   int sample_n=ArraySize(atr_values_sorted);
   if(sample_n>=3)
     {
      low_cut=atr_values_sorted[sample_n/3];
      high_cut=atr_values_sorted[(2*sample_n)/3];
     }

   // Second pass: evaluate both models per closed bar, classify, aggregate.
   for(int i=1;i<copied-1;i++)
     {
      if(atr[i]<=0.0) continue; // ATR not yet defined this far back in the window

      SObservation o;
      o.symbol=symbol;
      o.timeframe_name=tf_name;
      o.bar_time=rates[i].time;
      o.open=rates[i].open; o.high=rates[i].high; o.low=rates[i].low; o.close=rates[i].close;
      o.atr_value=atr[i];
      o.bull_candle=(rates[i].close>rates[i].open);
      o.session=ClassifySession(rates[i].time);
      o.regime_vol=ClassifyVolatilityRegime(atr[i],low_cut,high_cut);
      o.trend_regime=ClassifyTrendRegime(rates,copied,i);

      EvaluateFvgDisplacement(rates,copied,i,o);
      EvaluateObDisplacementSingleBar(rates,i,point_size,atr[i],o);

      bool fvg=o.fvg_verdict;
      bool ob=o.ob_verdict;

      if(fvg && ob) { o.classification="BOTH"; agg.both_group.Add(o); }
      else if(fvg && !ob) { o.classification="FVG_ONLY"; agg.fvg_only_group.Add(o); }
      else if(!fvg && ob) { o.classification="OB_ONLY"; agg.ob_only_group.Add(o); }
      else { o.classification="NEITHER"; agg.neither_group.Add(o); }

      agg.total_evaluated++;

      int s=o.session;
      int v=o.regime_vol;
      int t=o.trend_regime;
      if(fvg && ob) { agg.session_both[s]++; agg.vol_both[v]++; agg.trend_both[t]++; }
      else if(fvg) { agg.session_fvg_only[s]++; agg.vol_fvg_only[v]++; agg.trend_fvg_only[t]++; }
      else if(ob)  { agg.session_ob_only[s]++; agg.vol_ob_only[v]++; agg.trend_ob_only[t]++; }
      else { agg.session_neither[s]++; agg.vol_neither[v]++; agg.trend_neither[t]++; }

      if(fvg && ob) agg.directional_agree++;
      else if(fvg!=ob) agg.directional_disagree_count++;

      if(fvg && ob && !agg.has_example_both)
        { agg.example_both=o; agg.has_example_both=true; }

      if(fvg && !ob)
        {
         double margin=o.fvg_displacement_percent-o.fvg_automatic_threshold;
         if(margin>agg.best_fvg_only_margin)
           { agg.best_fvg_only_margin=margin; agg.example_fvg_only=o; agg.has_example_fvg_only=true; }
        }

      if(!fvg && ob)
        {
         double margin=o.ob_atr_ratio-ObMinAtrRatio;
         if(margin>agg.best_ob_only_margin)
           { agg.best_ob_only_margin=margin; agg.example_ob_only=o; agg.has_example_ob_only=true; }
        }

      if(EvaluateObNaturalLeg(rates,copied,i,point_size,atr[i],o.bull_candle))
         agg.ob_natural_leg_detections++;

      FileWrite(csv_handle,
                o.symbol,o.timeframe_name,TimeToString(o.bar_time,TIME_DATE|TIME_MINUTES),
                o.session,o.regime_vol,o.trend_regime,
                DoubleToString(o.open,_Digits),DoubleToString(o.high,_Digits),
                DoubleToString(o.low,_Digits),DoubleToString(o.close,_Digits),
                DoubleToString(o.body,8),DoubleToString(o.range,8),DoubleToString(o.atr_value,8),
                (o.bull_candle?"BULL":"BEAR"),
                DoubleToString(o.fvg_displacement_percent,6),DoubleToString(o.fvg_middle_body_ratio,6),
                DoubleToString(o.fvg_automatic_threshold,6),(o.fvg_verdict?"TRUE":"FALSE"),
                DoubleToString(o.ob_displacement_points,4),DoubleToString(o.ob_atr_ratio,6),
                DoubleToString(o.ob_body_ratio,6),(o.ob_verdict?"TRUE":"FALSE"),
                o.classification);
     }

   PairResults[pair_index]=agg;
   PrintFormat("FTS_STUDY_PAIR_DONE symbol=%s tf=%s evaluated=%d both=%d fvg_only=%d ob_only=%d neither=%d",
               symbol,tf_name,(int)agg.total_evaluated,(int)agg.both_group.count,
               (int)agg.fvg_only_group.count,(int)agg.ob_only_group.count,(int)agg.neither_group.count);
  }

//+------------------------------------------------------------------+
//| Script entry point.                                              |
//+------------------------------------------------------------------+
void OnStart()
  {
   PrintFormat("FTS_STUDY_START date_from=%s date_to=%s symbols=%d timeframes=%d",
               TimeToString(StudyDateFrom,TIME_DATE),TimeToString(StudyDateTo,TIME_DATE),
               STUDY_SYMBOL_COUNT,STUDY_TIMEFRAME_COUNT);

   string folder="Program07_DisplacementStudy";
   FolderCreate(folder);

   int csv_handle=FileOpen(folder+"\\DisplacementStudy_Detail.csv",
                           FILE_WRITE|FILE_CSV|FILE_ANSI,';');
   if(csv_handle==INVALID_HANDLE)
     {
      PrintFormat("FTS_STUDY_ERROR unable to open detail CSV, error=%d",GetLastError());
      return;
     }

   FileWrite(csv_handle,
             "symbol","timeframe","bar_time","session","vol_regime","trend_regime",
             "open","high","low","close","body","range","atr",
             "candle_direction",
             "fvg_displacement_percent","fvg_middle_body_ratio","fvg_automatic_threshold","fvg_verdict",
             "ob_displacement_points","ob_atr_ratio","ob_body_ratio","ob_verdict",
             "classification");

   int pair_index=0;
   for(int s=0;s<STUDY_SYMBOL_COUNT;s++)
     {
      for(int t=0;t<STUDY_TIMEFRAME_COUNT;t++)
        {
         ProcessPair(pair_index,StudySymbols[s],StudyTimeframes[t],StudyTimeframeNames[t],csv_handle);
         pair_index++;
        }
     }

   FileFlush(csv_handle);
   FileClose(csv_handle);

   WriteSummaryReport(folder);

   PrintFormat("FTS_STUDY_COMPLETE output_folder=%s",folder);
  }

//+------------------------------------------------------------------+
//| Write the aggregated summary/methodology report.                 |
//+------------------------------------------------------------------+
void WriteSummaryReport(const string folder)
  {
   int handle=FileOpen(folder+"\\DisplacementStudy_Summary.txt",FILE_WRITE|FILE_TXT|FILE_ANSI);
   if(handle==INVALID_HANDLE)
     {
      PrintFormat("FTS_STUDY_ERROR unable to open summary file, error=%d",GetLastError());
      return;
     }

   FileWriteString(handle,"FTS Displacement Comparative Study -- Program 7, Discovery Item D1\r\n");
   FileWriteString(handle,StringFormat("Generated: %s (terminal time)\r\n",
                   TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS)));
   FileWriteString(handle,StringFormat("Date range: %s to %s\r\n",
                   TimeToString(StudyDateFrom,TIME_DATE),TimeToString(StudyDateTo,TIME_DATE)));
   FileWriteString(handle,"Symbols: EURUSD, GBPUSD, USDJPY. Timeframes: M15, H1, H4.\r\n");
   FileWriteString(handle,"\r\n--- METHODOLOGY ---\r\n");
   FileWriteString(handle,"Read-only historical study. Both displacement formulas are independent\r\n");
   FileWriteString(handle,"re-implementations transcribed from the real source (FairValueGap/FTS_FairValueGapEngine.mqh,\r\n");
   FileWriteString(handle,"OrderBlock/FTS_OrderBlockEngine.mqh), verified field-by-field. Production files were not\r\n");
   FileWriteString(handle,"read from at runtime, modified, or instantiated by this script.\r\n");
   FileWriteString(handle,"ATR computed independently (Wilder, 14-period) directly from each bar series for full\r\n");
   FileWriteString(handle,"determinism -- not read from an indicator handle.\r\n");
   FileWriteString(handle,"Primary comparison unit: single closed candle (apples-to-apples). Order Block's own\r\n");
   FileWriteString(handle,"'natural multi-bar leg' detection count (its real production usage pattern) is reported\r\n");
   FileWriteString(handle,"separately, not mixed into the per-bar matched-pairs matrix.\r\n");
   FileWriteString(handle,"\r\n--- EXACT FORMULAS USED ---\r\n");
   FileWriteString(handle,"FVG: displacement_percent = |close-open|/open*100\r\n");
   FileWriteString(handle,"     middle_body_ratio = clamp(|close-open|/(high-low), 0, 1)\r\n");
   FileWriteString(handle,"     automatic_threshold = mean(displacement_percent) over the next lookback_bars=100 bars\r\n");
   FileWriteString(handle,"     fvg_verdict = (middle_body_ratio>=0.0) AND (displacement_percent>=0.0) AND\r\n");
   FileWriteString(handle,"                   (displacement_percent >= automatic_threshold)\r\n");
   FileWriteString(handle,"     [minimum_middle_body_ratio and minimum_displacement_percent are both 0.0 by shipped\r\n");
   FileWriteString(handle,"      default, so FVG's real default behavior reduces entirely to the automatic-threshold test]\r\n");
   FileWriteString(handle,"OB:  displacement_distance = max(high[break],high[origin])-close[origin]  (bullish)\r\n");
   FileWriteString(handle,"                          or close[origin]-min(low[break],low[origin])    (bearish)\r\n");
   FileWriteString(handle,"     displacement_points = displacement_distance / symbol_point_size\r\n");
   FileWriteString(handle,"     atr_ratio = displacement_distance / ATR(14)\r\n");
   FileWriteString(handle,"     body_ratio = |close[break]-open[break]| / (high[break]-low[break])  [single-bar leg]\r\n");
   FileWriteString(handle,"     ob_verdict = (points>=5) AND (atr_ratio>=1.0) AND (body_ratio>=0.50)\r\n");
   FileWriteString(handle,"\r\n--- PER-SYMBOL/TIMEFRAME RESULTS ---\r\n");

   long total_evaluated=0, total_both=0, total_fvg_only=0, total_ob_only=0, total_neither=0;
   long total_ob_natural=0;

   for(int p=0;p<STUDY_SYMBOL_COUNT*STUDY_TIMEFRAME_COUNT;p++)
     {
      SPairAggregate a=PairResults[p];
      if(a.total_evaluated<=0) continue;

      total_evaluated+=a.total_evaluated;
      total_both+=a.both_group.count;
      total_fvg_only+=a.fvg_only_group.count;
      total_ob_only+=a.ob_only_group.count;
      total_neither+=a.neither_group.count;
      total_ob_natural+=a.ob_natural_leg_detections;

      double disagreement_rate=(a.total_evaluated>0 ?
         100.0*(double)(a.fvg_only_group.count+a.ob_only_group.count)/(double)a.total_evaluated : 0.0);

      FileWriteString(handle,StringFormat("\r\n[%s %s]\r\n",a.symbol,a.timeframe_name));
      FileWriteString(handle,StringFormat("  bars_evaluated=%d\r\n",(int)a.total_evaluated));
      FileWriteString(handle,StringFormat("  both=%d (%.2f%%) fvg_only=%d (%.2f%%) ob_only=%d (%.2f%%) neither=%d (%.2f%%)\r\n",
         (int)a.both_group.count,100.0*a.both_group.count/(double)a.total_evaluated,
         (int)a.fvg_only_group.count,100.0*a.fvg_only_group.count/(double)a.total_evaluated,
         (int)a.ob_only_group.count,100.0*a.ob_only_group.count/(double)a.total_evaluated,
         (int)a.neither_group.count,100.0*a.neither_group.count/(double)a.total_evaluated));
      FileWriteString(handle,StringFormat("  disagreement_rate=%.2f%% (fvg_only+ob_only)/total\r\n",disagreement_rate));
      FileWriteString(handle,StringFormat("  ob_natural_multibar_leg_detections=%d\r\n",(int)a.ob_natural_leg_detections));
      FileWriteString(handle,StringFormat("  avg_body: both=%.6f fvg_only=%.6f ob_only=%.6f\r\n",
         a.both_group.AvgBody(),a.fvg_only_group.AvgBody(),a.ob_only_group.AvgBody()));
      FileWriteString(handle,StringFormat("  avg_range: both=%.6f fvg_only=%.6f ob_only=%.6f\r\n",
         a.both_group.AvgRange(),a.fvg_only_group.AvgRange(),a.ob_only_group.AvgRange()));
      FileWriteString(handle,StringFormat("  avg_atr_ratio: both=%.4f fvg_only=%.4f ob_only=%.4f\r\n",
         a.both_group.AvgAtrRatio(),a.fvg_only_group.AvgAtrRatio(),a.ob_only_group.AvgAtrRatio()));
      FileWriteString(handle,StringFormat("  avg_points: both=%.2f fvg_only=%.2f ob_only=%.2f\r\n",
         a.both_group.AvgPoints(),a.fvg_only_group.AvgPoints(),a.ob_only_group.AvgPoints()));

      FileWriteString(handle,"  session breakdown (Asian/London/NY/Overlap) [both,fvg_only,ob_only,neither]:\r\n");
      string session_names[STUDY_SESSION_COUNT]={"Asian","London","NewYork","Overlap"};
      for(int se=0;se<STUDY_SESSION_COUNT;se++)
         FileWriteString(handle,StringFormat("    %s: [%d,%d,%d,%d]\r\n",session_names[se],
            (int)a.session_both[se],(int)a.session_fvg_only[se],(int)a.session_ob_only[se],(int)a.session_neither[se]));

      FileWriteString(handle,"  volatility regime (Low/Med/High) [both,fvg_only,ob_only,neither]:\r\n");
      string vol_names[STUDY_REGIME_COUNT]={"Low","Medium","High"};
      for(int v=0;v<STUDY_REGIME_COUNT;v++)
         FileWriteString(handle,StringFormat("    %s: [%d,%d,%d,%d]\r\n",vol_names[v],
            (int)a.vol_both[v],(int)a.vol_fvg_only[v],(int)a.vol_ob_only[v],(int)a.vol_neither[v]));

      FileWriteString(handle,"  trend regime (Ranging/Up/Down) [both,fvg_only,ob_only,neither]:\r\n");
      string trend_names[STUDY_REGIME_COUNT]={"Ranging","TrendingUp","TrendingDown"};
      for(int tr=0;tr<STUDY_REGIME_COUNT;tr++)
         FileWriteString(handle,StringFormat("    %s: [%d,%d,%d,%d]\r\n",trend_names[tr],
            (int)a.trend_both[tr],(int)a.trend_fvg_only[tr],(int)a.trend_ob_only[tr],(int)a.trend_neither[tr]));

      if(a.has_example_both)
         FileWriteString(handle,StringFormat("  example BOTH: %s bar=%s body=%.6f range=%.6f fvg_pct=%.4f fvg_thr=%.4f ob_pts=%.2f ob_atr=%.4f\r\n",
            a.symbol,TimeToString(a.example_both.bar_time,TIME_DATE|TIME_MINUTES),
            a.example_both.body,a.example_both.range,a.example_both.fvg_displacement_percent,
            a.example_both.fvg_automatic_threshold,a.example_both.ob_displacement_points,a.example_both.ob_atr_ratio));
      if(a.has_example_fvg_only)
         FileWriteString(handle,StringFormat("  example FVG_ONLY (largest margin): %s bar=%s fvg_pct=%.4f fvg_thr=%.4f ob_pts=%.2f ob_atr=%.4f ob_body=%.4f\r\n",
            a.symbol,TimeToString(a.example_fvg_only.bar_time,TIME_DATE|TIME_MINUTES),
            a.example_fvg_only.fvg_displacement_percent,a.example_fvg_only.fvg_automatic_threshold,
            a.example_fvg_only.ob_displacement_points,a.example_fvg_only.ob_atr_ratio,a.example_fvg_only.ob_body_ratio));
      if(a.has_example_ob_only)
         FileWriteString(handle,StringFormat("  example OB_ONLY (largest margin): %s bar=%s fvg_pct=%.4f fvg_thr=%.4f ob_pts=%.2f ob_atr=%.4f ob_body=%.4f\r\n",
            a.symbol,TimeToString(a.example_ob_only.bar_time,TIME_DATE|TIME_MINUTES),
            a.example_ob_only.fvg_displacement_percent,a.example_ob_only.fvg_automatic_threshold,
            a.example_ob_only.ob_displacement_points,a.example_ob_only.ob_atr_ratio,a.example_ob_only.ob_body_ratio));
     }

   FileWriteString(handle,"\r\n--- AGGREGATE ACROSS ALL SYMBOLS/TIMEFRAMES ---\r\n");
   FileWriteString(handle,StringFormat("total_bars_evaluated=%d\r\n",(int)total_evaluated));
   if(total_evaluated>0)
     {
      FileWriteString(handle,StringFormat("both=%d (%.2f%%) fvg_only=%d (%.2f%%) ob_only=%d (%.2f%%) neither=%d (%.2f%%)\r\n",
         (int)total_both,100.0*total_both/(double)total_evaluated,
         (int)total_fvg_only,100.0*total_fvg_only/(double)total_evaluated,
         (int)total_ob_only,100.0*total_ob_only/(double)total_evaluated,
         (int)total_neither,100.0*total_neither/(double)total_evaluated));
      FileWriteString(handle,StringFormat("overall_disagreement_rate=%.2f%%\r\n",
         100.0*(double)(total_fvg_only+total_ob_only)/(double)total_evaluated));
     }
   FileWriteString(handle,StringFormat("ob_natural_multibar_leg_detections_total=%d (independent count, not part of the matrix above)\r\n",
      (int)total_ob_natural));

   FileWriteString(handle,"\r\n--- PARAMETER SENSITIVITY NOTE ---\r\n");
   FileWriteString(handle,"This run uses each engine's shipped default thresholds (see EXACT FORMULAS above).\r\n");
   FileWriteString(handle,"A parameter-sensitivity sweep (varying FvgMinDisplacementPercent and ObMinAtrRatio) is a\r\n");
   FileWriteString(handle,"separate, deferred pass -- see docs/displacement-consolidation/progress.md for the plan.\r\n");

   FileWriteString(handle,"\r\n--- STATISTICAL CAVEATS ---\r\n");
   FileWriteString(handle,"All figures above are descriptive statistics (counts, rates, means) computed directly from\r\n");
   FileWriteString(handle,"this run; no formal significance test (e.g. chi-square p-value) was computed, since this\r\n");
   FileWriteString(handle,"MQL5 script has no statistics library available and hand-deriving one was judged out of\r\n");
   FileWriteString(handle,"proportion to this bounded study. Subgroup breakdowns (session/regime) with small bar counts\r\n");
   FileWriteString(handle,"should be read as directional signal, not confirmed effects.\r\n");

   FileFlush(handle);
   FileClose(handle);
  }
