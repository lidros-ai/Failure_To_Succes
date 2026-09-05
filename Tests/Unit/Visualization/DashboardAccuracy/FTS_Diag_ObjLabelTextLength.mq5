#property strict
#property script_show_confirm false

// Diagnostic (not a permanent test): isolate whether raw MT5 OBJ_LABEL OBJPROP_TEXT truncates a long
// string, independent of CFTSVisualizationEngine entirely -- bypasses the engine's own code path to
// determine if a suspected 63-character cutoff observed during Program 21 Phase 05 is an MT5 platform
// behavior or something in the engine's own code.

void OnStart()
  {
   const long chart_id=ChartID();
   const string object_name="FTS_DIAG_LABEL_LENGTH_TEST";

   ObjectDelete(chart_id,object_name);
   ResetLastError();

   const bool created=
      ObjectCreate(chart_id,object_name,OBJ_LABEL,0,0,0);

   PrintFormat("[DIAG] ObjectCreate result=%s error=%d",
      created ? "true" : "false",GetLastError());

   const string test_text=
      "CONF CONFMARK_9F3 | ENTRY ENTRYMARK_7B1 | RISK RISKMARK_2C8 | EXEC EXECMARK_5A4";

   PrintFormat("[DIAG] test_text length=%d",StringLen(test_text));

   ObjectSetInteger(chart_id,object_name,OBJPROP_XDISTANCE,50);
   ObjectSetInteger(chart_id,object_name,OBJPROP_YDISTANCE,50);
   ObjectSetInteger(chart_id,object_name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(chart_id,object_name,OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
   ObjectSetInteger(chart_id,object_name,OBJPROP_FONTSIZE,9);
   ObjectSetString(chart_id,object_name,OBJPROP_FONT,"Consolas");

   ResetLastError();
   const bool set_ok=
      ObjectSetString(chart_id,object_name,OBJPROP_TEXT,test_text);

   PrintFormat("[DIAG] ObjectSetString(OBJPROP_TEXT) result=%s error=%d",
      set_ok ? "true" : "false",GetLastError());

   const string read_back=
      ObjectGetString(chart_id,object_name,OBJPROP_TEXT);

   PrintFormat("[DIAG] read_back length=%d text=\"%s\"",
      StringLen(read_back),read_back);

   PrintFormat("[DIAG] round_trip_matches=%s",
      (read_back==test_text) ? "true" : "false");

   ObjectDelete(chart_id,object_name);
   ChartRedraw(chart_id);
  }
