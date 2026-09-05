#property strict
#property script_show_confirm false

// Program 7, Phase 06 — before/after zone-identity snapshot for FVG's displacement migration.
// Engine-isolated (no Integration coordinator), matching Program 2's established pattern. Run once
// BEFORE the migration and once AFTER; the two output files must be byte-identical except for the
// snapshot label itself.
//
// Progress is checkpointed to a file (not Print/PrintFormat): scripts launched via the /config
// StartUp mechanism never flush Journal output to Logs\*.log in this environment, so Print-based
// diagnostics are invisible here. File-based checkpointing is the only observable channel.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

#define SnapshotLabel "phase07recheck2"

CFTSFairValueGapEngine g_engine;

int g_checkpoint_handle=INVALID_HANDLE;

void Checkpoint(const string text)
  {
   if(g_checkpoint_handle==INVALID_HANDLE)
      return;
   FileWrite(g_checkpoint_handle,text);
   FileFlush(g_checkpoint_handle);
  }

void OnStart()
  {
   string checkpoint_filename=StringFormat("Program07_FVG_Snapshot_Checkpoints_%s.csv",SnapshotLabel);
   g_checkpoint_handle=FileOpen(checkpoint_filename,FILE_WRITE|FILE_CSV|FILE_ANSI,';');

   Checkpoint("1_ENTERED_ONSTART");

   SFTSFairValueGapConfig config;
   config.SetDefaults();
   config.symbol="EURUSD";
   config.timeframe=PERIOD_H4;
   config.history_bars=2000;
   Checkpoint("2_CONFIG_READY");

   string error_message="";
   bool configured=g_engine.Configure(config,error_message);
   Checkpoint(StringFormat("3_CONFIGURE_RESULT=%s error=%s",configured?"TRUE":"FALSE",error_message));
   if(!configured)
     {
      FileClose(g_checkpoint_handle);
      return;
     }

   // The terminal has just connected live; EURUSD H4 history may not be synchronized yet.
   // Force a subscription and wait, bounded, rather than touching the production engine's
   // own synchronization check in FTS_FairValueGapEngine.mqh.
   SymbolSelect(config.symbol,true);
   long synchronized=0;
   int sync_attempts=0;
   const int max_sync_attempts=30;
   while(sync_attempts<max_sync_attempts)
     {
      MqlRates warmup_rates[];
      CopyRates(config.symbol,config.timeframe,0,10,warmup_rates);
      if(SeriesInfoInteger(config.symbol,config.timeframe,SERIES_SYNCHRONIZED,synchronized) && synchronized!=0)
         break;
      sync_attempts++;
      Sleep(1000);
     }
   Checkpoint(StringFormat("3b_SYNC_WAIT attempts=%d synchronized=%d",sync_attempts,(int)synchronized));

   bool initialized=g_engine.Initialize(error_message);
   Checkpoint(StringFormat("4_INITIALIZE_RESULT=%s error=%s",initialized?"TRUE":"FALSE",error_message));
   if(!initialized)
     {
      FileClose(g_checkpoint_handle);
      return;
     }

   bool started=g_engine.Start(error_message);
   Checkpoint(StringFormat("5_START_RESULT=%s error=%s",started?"TRUE":"FALSE",error_message));
   if(!started)
     {
      FileClose(g_checkpoint_handle);
      return;
     }

   // FVG's Refresh() requires bound Market Structure / Liquidity provenance (Phase 27.5).
   // BindClosedBarCycle() is a pure bookkeeping gate -- it does not validate against live
   // Market Structure/Liquidity engine state, only that the fields are non-empty and the
   // closed-bar time matches what Refresh() will itself compute. A fixed synthetic binding,
   // identical across the before/after snapshot runs, does not affect FVG's own zone math
   // and is sufficient for a pure internal-refactor regression comparison.
   datetime closed_bar_time=iTime(config.symbol,config.timeframe,1);
   bool bound=g_engine.BindClosedBarCycle(1,1,closed_bar_time,1,"SNAPSHOT_STUB_STRUCTURE",
                                           1,"SNAPSHOT_STUB_LIQUIDITY",error_message);
   Checkpoint(StringFormat("5b_BIND_RESULT=%s closed_bar_time=%s error=%s",
              bound?"TRUE":"FALSE",TimeToString(closed_bar_time,TIME_DATE|TIME_MINUTES),error_message));
   if(!bound)
     {
      FileClose(g_checkpoint_handle);
      return;
     }

   // WarmUp() replays the full configured history_bars window bar-by-bar to reconstruct
   // committed zone state. Refresh() only advances a single live bar per call and produced
   // zone_count=0 on an otherwise-empty engine, since this snapshot is not run bar-by-bar
   // in real time -- WarmUp() is the correct batch-reconstruction API for this purpose.
   bool refreshed=g_engine.WarmUp(error_message);
   Checkpoint(StringFormat("6_WARMUP_RESULT=%s error=%s",refreshed?"TRUE":"FALSE",error_message));
   if(!refreshed)
     {
      FileClose(g_checkpoint_handle);
      return;
     }

   int count=g_engine.ZoneCount();
   Checkpoint(StringFormat("7_ZONE_COUNT=%d",count));

   string filename=StringFormat("Program07_FVG_ZoneSnapshot_%s.csv",SnapshotLabel);
   int handle=FileOpen(filename,FILE_WRITE|FILE_CSV|FILE_ANSI,';');
   if(handle==INVALID_HANDLE)
     {
      Checkpoint(StringFormat("8_ERROR unable to open %s, error=%d",filename,GetLastError()));
      FileClose(g_checkpoint_handle);
      return;
     }

   FileWrite(handle,"index","fingerprint","direction","zone_low","zone_high","creation_time",
             "displacement_percent","middle_body_ratio","directional_efficiency","threshold_percent",
             "state","valid");

   for(int i=0;i<count;i++)
     {
      SFTSFairValueGap zone;
      if(!g_engine.GetZone(i,zone,error_message))
         continue;

      FileWrite(handle,i,zone.fingerprint,(int)zone.direction,
                DoubleToString(zone.zone_low,_Digits),DoubleToString(zone.zone_high,_Digits),
                TimeToString(zone.creation_time,TIME_DATE|TIME_MINUTES),
                DoubleToString(zone.displacement_percent,8),DoubleToString(zone.middle_body_ratio,8),
                DoubleToString(zone.directional_efficiency,8),DoubleToString(zone.threshold_percent,8),
                (int)zone.state,(zone.valid?"TRUE":"FALSE"));
     }

   FileFlush(handle);
   FileClose(handle);

   Checkpoint(StringFormat("9_COMPLETE label=%s zone_count=%d file=%s",SnapshotLabel,count,filename));
   FileClose(g_checkpoint_handle);

   g_engine.Shutdown();
  }
