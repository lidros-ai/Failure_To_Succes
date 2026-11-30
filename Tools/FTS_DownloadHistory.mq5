#property strict

// Read-only broker/history utility. Never attaches the production EA or sends orders.
input string InpSymbols="EURUSD";
input string InpFrom="2026.09.25";
input string InpTo="2026.10.24";
input bool InpDownloadTicks=false;
input string InpReport="FTS_History.csv";

void OnStart()
  {
   int file=FileOpen(InpReport,FILE_WRITE|FILE_CSV|FILE_ANSI,';');
   if(file==INVALID_HANDLE) { Print("FTS_HISTORY FAIL report open error=",GetLastError()); return; }
   FileWrite(file,"kind","symbol","timeframe","count","first","last","status","detail");
   const datetime from=StringToTime(InpFrom);
   const datetime to=StringToTime(InpTo);
   // A socket can be connected before the account properties finish synchronizing.
   for(int i=0;i<60 && !IsStopped();i++)
     {
      if(TerminalInfoInteger(TERMINAL_CONNECTED) &&
         AccountInfoString(ACCOUNT_SERVER)=="HFMarketsGlobal-Demo" &&
         AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_DEMO) break;
      Sleep(1000);
     }
   if(IsStopped() || !TerminalInfoInteger(TERMINAL_CONNECTED) ||
      AccountInfoString(ACCOUNT_SERVER)!="HFMarketsGlobal-Demo" ||
      AccountInfoInteger(ACCOUNT_TRADE_MODE)!=ACCOUNT_TRADE_MODE_DEMO || from<=0 || from>=to)
     {
      FileWrite(file,"SUMMARY","","",0,"","","FAIL",
                StringFormat("Requires connected HFM demo and From < To: connected=%d server=%s mode=%d from=%s to=%s stopped=%d",
                  (int)TerminalInfoInteger(TERMINAL_CONNECTED),AccountInfoString(ACCOUNT_SERVER),
                  (int)AccountInfoInteger(ACCOUNT_TRADE_MODE),TimeToString(from),TimeToString(to),(int)IsStopped()));
      FileClose(file); return;
     }
   FileWrite(file,"ACCOUNT","","",AccountInfoInteger(ACCOUNT_LEVERAGE),"","","PASS",AccountInfoString(ACCOUNT_SERVER));
   // Retain the broker's exact symbol catalog for diagnosing inactive names/suffixes.
   for(int i=0;i<SymbolsTotal(false) && !IsStopped();i++)
     {
      string name=SymbolName(i,false);
      if(StringLen(name)==0) continue;
      string description=SymbolInfoString(name,SYMBOL_PATH)+" | "+SymbolInfoString(name,SYMBOL_DESCRIPTION);
      StringReplace(description,";",",");
      StringReplace(description,"\r"," ");
      StringReplace(description,"\n"," ");
      FileWrite(file,"CATALOG",name,"",SymbolInfoInteger(name,SYMBOL_TRADE_MODE),
                SymbolInfoString(name,SYMBOL_CURRENCY_BASE),SymbolInfoString(name,SYMBOL_CURRENCY_PROFIT),"PASS",
                description);
     }
   FileFlush(file);
   ENUM_TIMEFRAMES frames[]={PERIOD_M1,PERIOD_M5,PERIOD_M15,PERIOD_H1,PERIOD_H4,PERIOD_D1,PERIOD_W1,PERIOD_MN1};
   string symbols[];
   int n=StringSplit(InpSymbols,',',symbols);
   int failures=0;
   for(int s=0;s<n && !IsStopped();s++)
     {
      string symbol=symbols[s]; StringTrimLeft(symbol); StringTrimRight(symbol);
      if(!SymbolSelect(symbol,true))
        {
         FileWrite(file,"SYMBOL",symbol,"",0,"","","FAIL","Unknown broker symbol, use exact Market Watch name");
         failures++; continue;
        }
      FileWrite(file,"SPEC",symbol,"",SymbolInfoInteger(symbol,SYMBOL_DIGITS),"","","PASS",
                StringFormat("point=%g tick_size=%g contract=%g volume_min=%g volume_step=%g stops_level=%d bid=%g ask=%g tick_value_loss=%g trade_mode=%d quote_time=%s server_time=%s",
                  SymbolInfoDouble(symbol,SYMBOL_POINT),SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_SIZE),
                  SymbolInfoDouble(symbol,SYMBOL_TRADE_CONTRACT_SIZE),SymbolInfoDouble(symbol,SYMBOL_VOLUME_MIN),
                  SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP),(int)SymbolInfoInteger(symbol,SYMBOL_TRADE_STOPS_LEVEL),
                  SymbolInfoDouble(symbol,SYMBOL_BID),SymbolInfoDouble(symbol,SYMBOL_ASK),SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_VALUE_LOSS),
                  (int)SymbolInfoInteger(symbol,SYMBOL_TRADE_MODE),TimeToString((datetime)SymbolInfoInteger(symbol,SYMBOL_TIME)),TimeToString(TimeTradeServer())));
      for(int t=0;t<ArraySize(frames) && !IsStopped();t++)
        {
         MqlRates rates[];
         // Weekly/monthly bars open before most short requested windows.
         // Include their containing period instead of treating a missing opening as missing history.
         datetime request_from=from;
         if(frames[t]==PERIOD_W1) request_from=from-7*86400;
         if(frames[t]==PERIOD_MN1) request_from=from-32*86400;
         int copied=-1;
         int error=0;
         // A newly selected secondary symbol may return zero while the first history
         // synchronization is still pending. Allow the primary M1 cache to finish loading.
         const ulong history_deadline=GetTickCount64()+60000;
         const int maximum_attempts=(t==0 ? 60 : 3);
         for(int attempt=0;attempt<maximum_attempts && !IsStopped();attempt++)
           {
            if(attempt>0 && GetTickCount64()>=history_deadline) break;
            ResetLastError();
            copied=CopyRates(symbol,frames[t],request_from,to-1,rates);
            error=GetLastError();
            if(copied>0 && error==0) break;
            Sleep(1000);
           }
         bool ok=copied>0 && error==0;
         if(!ok) failures++;
         FileWrite(file,"BARS",symbol,EnumToString(frames[t]),copied,
                   copied>0 ? TimeToString(rates[0].time,TIME_DATE|TIME_MINUTES) : "",
                   copied>0 ? TimeToString(rates[copied-1].time,TIME_DATE|TIME_MINUTES) : "",
                   ok ? "PASS" : "FAIL",StringFormat("error=%d, availability only, not gap certification",error));
         FileFlush(file);
         if(t==0 && !ok)
           {
            MqlRates probe[];
            ResetLastError();
            int latest=CopyRates(symbol,PERIOD_M1,0,10,probe);
            int probe_error=GetLastError();
            FileWrite(file,"LATEST_PROBE",symbol,"PERIOD_M1",latest,
                      latest>0 ? TimeToString(probe[0].time,TIME_DATE|TIME_MINUTES) : "",
                      latest>0 ? TimeToString(probe[latest-1].time,TIME_DATE|TIME_MINUTES) : "",
                      latest>0 && probe_error==0 ? "PASS" : "FAIL",
                      StringFormat("error=%d, diagnostic only, does not satisfy the requested date range",probe_error));
            FileFlush(file);
           }
        }
      if(InpDownloadTicks)
        {
         // One day at a time bounds memory even for long date ranges.
         for(datetime day=from;day<to && !IsStopped();day+=86400)
           {
            datetime end=(datetime)MathMin((long)(day+86400),(long)to);
            MqlTick ticks[];
            int copied=-1;
            int error=0;
            for(int attempt=0;attempt<3 && !IsStopped();attempt++)
              {
               ResetLastError();
               copied=CopyTicksRange(symbol,ticks,COPY_TICKS_ALL,(ulong)day*1000,(ulong)end*1000-1);
               error=GetLastError();
               if(copied>=0 && error==0) break;
               Sleep(1000);
              }
            bool ok=copied>=0 && error==0;
            if(!ok) failures++;
            FileWrite(file,"TICKS",symbol,"",copied,TimeToString(day,TIME_DATE),TimeToString(end,TIME_DATE),
                      ok ? "PASS" : "FAIL",StringFormat("error=%d, zero may be a closed-market day",error));
            FileFlush(file);
           }
        }
     }
   if(IsStopped() || n<=0) failures++;
   FileWrite(file,"SUMMARY","","",failures,"","",failures==0 ? "PASS" : "FAIL","History requests completed, broker retention and gaps require separate review");
   FileClose(file);
   PrintFormat("FTS_HISTORY result=%s failures=%d report=%s",failures==0 ? "PASS" : "FAIL",failures,InpReport);
  }
