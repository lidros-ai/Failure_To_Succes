// The production source is included unchanged; only the tester duration is bounded.
#define OnInit FTSProductionOnInit
#define OnTick FTSProductionOnTick
#include <Failure_To_Success/Failure_To_Success.mq5>
#undef OnInit
#undef OnTick

input int InpSmokeBars=2;
datetime g_fts_smoke_bar=0;
int g_fts_smoke_closed_bars=0;

int OnInit()
  {
   if(!MQLInfoInteger(MQL_TESTER) || InpSmokeBars<1) return(INIT_PARAMETERS_INCORRECT);
   int result=FTSProductionOnInit();
   // Establish the baseline on the first simulated tick, not pre-tick cached history.
   if(result==INIT_SUCCEEDED) g_fts_smoke_bar=0;
   return(result);
  }

void OnTick()
  {
   FTSProductionOnTick();
   datetime bar=iTime(_Symbol,_Period,0);
   if(bar>g_fts_smoke_bar && g_fts_smoke_bar>0)
     {
      g_fts_smoke_closed_bars++;
      if(g_fts_smoke_closed_bars>=InpSmokeBars)
        {
         PrintFormat("FTS_SMOKE result=COMPLETE closed_bars=%d duration_limit_reached=true",g_fts_smoke_closed_bars);
         TesterStop();
        }
     }
   g_fts_smoke_bar=bar;
  }
