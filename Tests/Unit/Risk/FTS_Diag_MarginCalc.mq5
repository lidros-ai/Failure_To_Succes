#property strict
#property script_show_confirm false

void OnStart()
  {
   string symbols[4] = {"EURUSD","USDJPY","GBPUSD","XAUUSD"};

   int handle=FileOpen("FTS_Diag_MarginCalc.csv",FILE_WRITE|FILE_CSV|FILE_ANSI,';');

   long terminal_trade_allowed = TerminalInfoInteger(TERMINAL_TRADE_ALLOWED);
   long account_trade_allowed  = AccountInfoInteger(ACCOUNT_TRADE_ALLOWED);
   long account_trade_expert   = AccountInfoInteger(ACCOUNT_TRADE_EXPERT);
   bool connected              = (bool)TerminalInfoInteger(TERMINAL_CONNECTED);

   PrintFormat("DIAG_ACCOUNT terminal_trade_allowed=%d account_trade_allowed=%d account_trade_expert=%d connected=%s",
               (int)terminal_trade_allowed,(int)account_trade_allowed,(int)account_trade_expert,connected?"true":"false");

   if(handle!=INVALID_HANDLE)
      FileWrite(handle,"terminal_trade_allowed",(int)terminal_trade_allowed,
                "account_trade_allowed",(int)account_trade_allowed,
                "account_trade_expert",(int)account_trade_expert,
                "connected",connected);

   for(int i=0;i<4;i++)
     {
      const string symbol = symbols[i];
      if(!SymbolSelect(symbol,true))
        {
         PrintFormat("DIAG %s symbol_select_failed error=%d",symbol,GetLastError());
         continue;
        }

      long trade_mode=0; SymbolInfoInteger(symbol,SYMBOL_TRADE_MODE,trade_mode);
      long calc_mode=0;  SymbolInfoInteger(symbol,SYMBOL_TRADE_CALC_MODE,calc_mode);

      MqlTick tick; ZeroMemory(tick);
      bool tick_ok = SymbolInfoTick(symbol,tick);

      double margin=0.0;
      ResetLastError();
      bool ok = OrderCalcMargin(ORDER_TYPE_BUY,symbol,0.10,tick.bid,margin);
      int err = GetLastError();

      PrintFormat("DIAG %s trade_mode=%d calc_mode=%d tick_ok=%s bid=%.5f ask=%.5f ordercalcmargin_ok=%s margin=%.4f error=%d",
                  symbol,(int)trade_mode,(int)calc_mode,
                  tick_ok?"true":"false",tick.bid,tick.ask,ok?"true":"false",margin,err);

      if(handle!=INVALID_HANDLE)
         FileWrite(handle,symbol,"trade_mode",(int)trade_mode,"calc_mode",(int)calc_mode,
                   "tick_ok",tick_ok,"bid",tick.bid,"ask",tick.ask,
                   "ordercalcmargin_ok",ok,"margin",margin,"error",err);
     }

   if(handle!=INVALID_HANDLE)
      FileClose(handle);
  }
