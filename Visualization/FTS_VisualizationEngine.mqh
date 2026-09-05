//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_VisualizationEngine.mqh                             |
//+------------------------------------------------------------------+
#ifndef FTS_VISUALIZATION_ENGINE_MQH
#define FTS_VISUALIZATION_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_VisualizationRenderContext.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>
#include <Failure_To_Success/MarketContext/FTS_MarketContextEngine.mqh>
#include <Failure_To_Success/TimeframeEngine/FTS_PreviousPeriodLevels.mqh>

//+------------------------------------------------------------------+
//| Visualization constants.                                        |
//+------------------------------------------------------------------+
#define FTS_VISUALIZATION_VERSION_MAJOR              1
#define FTS_VISUALIZATION_VERSION_MINOR              0
#define FTS_VISUALIZATION_VERSION_PATCH              8

#define FTS_VISUALIZATION_DEFAULT_PREFIX              "FTS_VIS"
#define FTS_VISUALIZATION_DEFAULT_FONT                "Arial"
#define FTS_VISUALIZATION_DEFAULT_FONT_SIZE           9
#define FTS_VISUALIZATION_DEFAULT_LINE_WIDTH          1
#define FTS_VISUALIZATION_MAX_OBJECTS                 1024
#define FTS_VISUALIZATION_MAX_NAME_LENGTH             63
#define FTS_VISUALIZATION_MAX_PREFIX_LENGTH           20
// Phase 02 (core-foundation-contracts): these six are also defined (guarded)
// in Core/FTS_VisualizationRenderContext.mqh, included above, for the payload
// structs relocated there. Guarded here too so either include order is safe.
#ifndef FTS_VISUALIZATION_MAX_TAKE_PROFITS
#define FTS_VISUALIZATION_MAX_TAKE_PROFITS             3
#endif
#ifndef FTS_VISUALIZATION_MAX_PARTIAL_CLOSES
#define FTS_VISUALIZATION_MAX_PARTIAL_CLOSES            8
#endif
#ifndef FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS
#define FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS        64
#endif
#ifndef FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS
#define FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS         64
#endif
#ifndef FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES
#define FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES        32
#endif
#ifndef FTS_VISUALIZATION_MAX_FVG_ZONES
#define FTS_VISUALIZATION_MAX_FVG_ZONES                32
#endif
#define FTS_VISUALIZATION_DEFAULT_LIQUIDITY_HALF_POINTS 20
#define FTS_VISUALIZATION_MIN_LIQUIDITY_HALF_POINTS      1
#define FTS_VISUALIZATION_MAX_LIQUIDITY_HALF_POINTS    500
#define FTS_VISUALIZATION_DEFAULT_LIQUIDITY_BARS        24
#define FTS_VISUALIZATION_MIN_LIQUIDITY_BARS             1
#define FTS_VISUALIZATION_MAX_LIQUIDITY_BARS           500
#define FTS_VISUALIZATION_DEFAULT_STRUCTURE_LIMIT       24
#define FTS_VISUALIZATION_MIN_STRUCTURE_LIMIT            1
#define FTS_VISUALIZATION_MAX_STRUCTURE_LIMIT           64
#define FTS_VISUALIZATION_DEFAULT_STRUCTURE_BARS         5
#define FTS_VISUALIZATION_MIN_STRUCTURE_BARS             1
#define FTS_VISUALIZATION_MAX_STRUCTURE_BARS            50
#define FTS_VISUALIZATION_RENDERER_GENERATION             2
#define FTS_VISUALIZATION_DASHBOARD_MIN_WIDTH           660
#define FTS_VISUALIZATION_DASHBOARD_MAX_WIDTH           980
#define FTS_VISUALIZATION_DASHBOARD_MIN_HEIGHT          238
#define FTS_VISUALIZATION_DASHBOARD_MAX_HEIGHT          360
#define FTS_VISUALIZATION_DASHBOARD_DEFAULT_PADDING      10
#define FTS_VISUALIZATION_DASHBOARD_DEFAULT_ROW_GAP       4
#define FTS_VISUALIZATION_DASHBOARD_DEFAULT_SECTION_GAP   8
#define FTS_VISUALIZATION_DASHBOARD_FRAMEWORK_GENERATION   4
#define FTS_VISUALIZATION_DASHBOARD_MAX_ROWS              18
#define FTS_VISUALIZATION_DASHBOARD_DEFAULT_VALUE_GAP      8
#define FTS_VISUALIZATION_DASHBOARD_COLUMN_COUNT           3
#define FTS_VISUALIZATION_DASHBOARD_CARD_ROW_COUNT         2
#define FTS_VISUALIZATION_DASHBOARD_HEADER_HEIGHT         44
#define FTS_VISUALIZATION_DASHBOARD_CARD_HEIGHT           70
#define FTS_VISUALIZATION_DASHBOARD_FOOTER_HEIGHT         28
#define FTS_VISUALIZATION_DASHBOARD_CARD_GAP               8
#define FTS_VISUALIZATION_DASHBOARD_INNER_PADDING          8
#define FTS_VISUALIZATION_DASHBOARD_CARD_TITLE_HEIGHT     16
#define FTS_VISUALIZATION_DASHBOARD_CARD_LINE_COUNT        3
#define FTS_VISUALIZATION_DASHBOARD_EXPECTED_BOX_COUNT       9
#define FTS_VISUALIZATION_DASHBOARD_EXPECTED_TITLE_COUNT     8
#define FTS_VISUALIZATION_DASHBOARD_EXPECTED_TEXT_COUNT      20
#define FTS_VISUALIZATION_DASHBOARD_EXPECTED_OBJECT_COUNT    37
#define FTS_VISUALIZATION_MIN_OPACITY_PERCENT             0
#define FTS_VISUALIZATION_MAX_OPACITY_PERCENT           100

//+------------------------------------------------------------------+
//| Visualization lifecycle state.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_VISUALIZATION_STATE
  {
   FTS_VISUALIZATION_STATE_CREATED = 0,
   FTS_VISUALIZATION_STATE_CONFIGURED,
   FTS_VISUALIZATION_STATE_INITIALIZED,
   FTS_VISUALIZATION_STATE_RUNNING,
   FTS_VISUALIZATION_STATE_STOPPED,
   FTS_VISUALIZATION_STATE_FAILED,
   FTS_VISUALIZATION_STATE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Visualization object role.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_VISUALIZATION_OBJECT_ROLE
  {
   FTS_VISUALIZATION_OBJECT_NONE = 0,
   FTS_VISUALIZATION_OBJECT_DASHBOARD_BACKGROUND,
   FTS_VISUALIZATION_OBJECT_DASHBOARD_TITLE,
   FTS_VISUALIZATION_OBJECT_DASHBOARD_TEXT,
   FTS_VISUALIZATION_OBJECT_ENTRY_LINE,
   FTS_VISUALIZATION_OBJECT_STOP_LOSS_LINE,
   FTS_VISUALIZATION_OBJECT_TAKE_PROFIT_LINE,
   FTS_VISUALIZATION_OBJECT_TRADE_LEVEL_LABEL,
   FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL,
   FTS_VISUALIZATION_OBJECT_POSITION_ENTRY_MARKER,
   FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LINE,
   FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LABEL,
   FTS_VISUALIZATION_OBJECT_POSITION_METRICS_LABEL,
   FTS_VISUALIZATION_OBJECT_POSITION_PARTIAL_MARKER,
   FTS_VISUALIZATION_OBJECT_POSITION_CLOSE_MARKER,
   FTS_VISUALIZATION_OBJECT_SIGNAL_LABEL,
   FTS_VISUALIZATION_OBJECT_STRUCTURE_MARKER,
   FTS_VISUALIZATION_OBJECT_LIQUIDITY_LINE,
   FTS_VISUALIZATION_OBJECT_LIQUIDITY_ZONE,
   FTS_VISUALIZATION_OBJECT_LIQUIDITY_LABEL,
   FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_ZONE,
   FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_LABEL,
   FTS_VISUALIZATION_OBJECT_FVG_ZONE,
   FTS_VISUALIZATION_OBJECT_FVG_LABEL,
   FTS_VISUALIZATION_OBJECT_PREMIUM_ZONE,
   FTS_VISUALIZATION_OBJECT_EQUILIBRIUM_ZONE,
   FTS_VISUALIZATION_OBJECT_DISCOUNT_ZONE,
   FTS_VISUALIZATION_OBJECT_PREVIOUS_DAILY_LEVEL,
   FTS_VISUALIZATION_OBJECT_PREVIOUS_WEEKLY_LEVEL,
   FTS_VISUALIZATION_OBJECT_PREVIOUS_MONTHLY_LEVEL,
   FTS_VISUALIZATION_OBJECT_RISK_ZONE,
   FTS_VISUALIZATION_OBJECT_REWARD_ZONE,
   FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT,
   FTS_VISUALIZATION_OBJECT_GENERIC_LABEL,
   FTS_VISUALIZATION_OBJECT_GENERIC_LINE,
   FTS_VISUALIZATION_OBJECT_GENERIC_RECTANGLE
  };

//+------------------------------------------------------------------+
//| Convert lifecycle state to text.                                 |
//+------------------------------------------------------------------+
string FTSVisualizationStateToString(
   const ENUM_FTS_VISUALIZATION_STATE state)
  {
   switch(state)
     {
      case FTS_VISUALIZATION_STATE_CREATED:
         return("CREATED");
      case FTS_VISUALIZATION_STATE_CONFIGURED:
         return("CONFIGURED");
      case FTS_VISUALIZATION_STATE_INITIALIZED:
         return("INITIALIZED");
      case FTS_VISUALIZATION_STATE_RUNNING:
         return("RUNNING");
      case FTS_VISUALIZATION_STATE_STOPPED:
         return("STOPPED");
      case FTS_VISUALIZATION_STATE_FAILED:
         return("FAILED");
      case FTS_VISUALIZATION_STATE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Return a usable current time.                                    |
//+------------------------------------------------------------------+
datetime FTSVisualizationSafeCurrentTime()
  {
   datetime current_time=TimeCurrent();

   if(current_time<=0)
      current_time=TimeLocal();

   return(current_time);
  }

//+------------------------------------------------------------------+
//| Visualization configuration.                                     |
//+------------------------------------------------------------------+
struct SFTSVisualizationConfig
  {
   long chart_id;
   int  subwindow;

   string object_prefix;
   string font_name;

   int font_size;
   int default_line_width;
   int maximum_objects;

   ENUM_BASE_CORNER dashboard_corner;

   int dashboard_x;
   int dashboard_y;
   int dashboard_width;
   int dashboard_height;

   int dashboard_padding;
   int dashboard_row_gap;
   int dashboard_section_gap;
   int dashboard_min_width;
   int dashboard_max_width;
   int dashboard_min_height;
   int dashboard_max_height;

   int renderer_generation;

   bool delete_objects_on_stop;
   bool delete_objects_on_shutdown;
   bool redraw_after_update;
   bool selectable_objects;
   bool hidden_objects;
   bool background_objects;

   // Institutional structure-display controls.
   bool show_historical_structure;
   bool show_raw_swing_labels;

   int  recent_structure_marker_limit;
   int  recent_structure_break_limit;
   int  structure_segment_bars;
   int  archived_structure_opacity_percent;

   // Market-structure palette.
   color swing_high_color;
   color swing_low_color;
   color higher_high_color;
   color higher_low_color;
   color lower_high_color;
   color lower_low_color;
   color bullish_bos_color;
   color bearish_bos_color;
   color bullish_choch_color;
   color bearish_choch_color;

   // Zone palette.
   color bullish_order_block_color;
   color bearish_order_block_color;
   color bullish_fvg_color;
   color bearish_fvg_color;
   color liquidity_buy_side_color;
   color liquidity_sell_side_color;

   // Trade-plan palette.
   color entry_line_color;
   color stop_loss_line_color;
   color take_profit_1_color;
   color take_profit_2_color;
   color take_profit_3_color;
   color risk_zone_color;
   color reward_zone_color;

   // Opacity is expressed as a percentage from 0 to 100.
   int order_block_opacity_percent;
   int fair_value_gap_opacity_percent;
   int liquidity_opacity_percent;
   int risk_zone_opacity_percent;
   int reward_zone_opacity_percent;

   int liquidity_zone_half_height_points;
   int liquidity_zone_extension_bars;

   bool show_historical_liquidity;
   bool show_swept_liquidity;
   bool show_expired_liquidity;

   int recent_liquidity_zone_limit;
   int equal_liquidity_height_percent;
   int swept_liquidity_opacity_percent;
   int historical_liquidity_opacity_percent;
   int expired_liquidity_opacity_percent;

   bool show_historical_order_blocks;
   bool show_mitigated_order_blocks;
   bool order_block_diagnostic_mode;

   int recent_order_block_limit;
   int mitigated_order_block_opacity_percent;

   bool show_historical_fair_value_gaps;
   bool show_mitigated_fair_value_gaps;

   int recent_fair_value_gap_limit;
   int mitigated_fair_value_gap_opacity_percent;

   bool show_pending_trade_plans;
   bool show_vetoed_trade_plans;
   bool show_trade_plan_metrics;
   bool show_trade_plan_risk_reward_box;
   bool show_trade_plan_timer;

   int trade_plan_extension_bars;
   int trade_plan_label_offset_points;

   bool valid;
   string configuration_name;
   string error_message;

   void Reset()
     {
      chart_id=0;
      subwindow=0;

      object_prefix=FTS_VISUALIZATION_DEFAULT_PREFIX;
      font_name="Consolas";

      font_size=9;
      default_line_width=FTS_VISUALIZATION_DEFAULT_LINE_WIDTH;
      maximum_objects=FTS_VISUALIZATION_MAX_OBJECTS;

      dashboard_corner=CORNER_LEFT_UPPER;

      dashboard_x=8;
      dashboard_y=18;
      dashboard_width=760;
      dashboard_height=266;

      dashboard_padding=8;
      dashboard_row_gap=3;
      dashboard_section_gap=3;
      dashboard_min_width=FTS_VISUALIZATION_DASHBOARD_MIN_WIDTH;
      dashboard_max_width=FTS_VISUALIZATION_DASHBOARD_MAX_WIDTH;
      dashboard_min_height=FTS_VISUALIZATION_DASHBOARD_MIN_HEIGHT;
      dashboard_max_height=FTS_VISUALIZATION_DASHBOARD_MAX_HEIGHT;

      renderer_generation=FTS_VISUALIZATION_RENDERER_GENERATION;

      delete_objects_on_stop=false;
      delete_objects_on_shutdown=true;
      redraw_after_update=true;
      selectable_objects=false;
      hidden_objects=true;
      background_objects=false;

      show_historical_structure=false;
      show_raw_swing_labels=false;

      recent_structure_marker_limit=
         FTS_VISUALIZATION_DEFAULT_STRUCTURE_LIMIT;

      recent_structure_break_limit=8;

      structure_segment_bars=
         FTS_VISUALIZATION_DEFAULT_STRUCTURE_BARS;

      archived_structure_opacity_percent=22;

      swing_high_color=clrTomato;
      swing_low_color=clrLimeGreen;
      higher_high_color=clrDeepSkyBlue;
      higher_low_color=clrLimeGreen;
      lower_high_color=clrOrangeRed;
      lower_low_color=clrTomato;
      bullish_bos_color=clrDeepSkyBlue;
      bearish_bos_color=clrOrangeRed;
      bullish_choch_color=clrDodgerBlue;
      bearish_choch_color=clrOrangeRed;

      bullish_order_block_color=C'32,120,52';
      bearish_order_block_color=C'160,52,52';
      bullish_fvg_color=C'70,105,155';
      bearish_fvg_color=C'120,86,96';
      liquidity_buy_side_color=C'30,110,60';
      liquidity_sell_side_color=C'150,45,45';

      entry_line_color=clrDeepSkyBlue;
      stop_loss_line_color=clrTomato;
      take_profit_1_color=clrLimeGreen;
      take_profit_2_color=clrLimeGreen;
      take_profit_3_color=clrLimeGreen;
      risk_zone_color=C'120,30,30';
      reward_zone_color=C'20,95,45';

      order_block_opacity_percent=34;
      fair_value_gap_opacity_percent=28;
      liquidity_opacity_percent=24;
      risk_zone_opacity_percent=28;
      reward_zone_opacity_percent=24;

      liquidity_zone_half_height_points=
         FTS_VISUALIZATION_DEFAULT_LIQUIDITY_HALF_POINTS;

      liquidity_zone_extension_bars=
         FTS_VISUALIZATION_DEFAULT_LIQUIDITY_BARS;

      show_historical_liquidity=false;
      show_swept_liquidity=false;
      show_expired_liquidity=false;

      recent_liquidity_zone_limit=8;
      equal_liquidity_height_percent=60;
      swept_liquidity_opacity_percent=12;
      historical_liquidity_opacity_percent=15;
      expired_liquidity_opacity_percent=10;

      show_historical_order_blocks=false;
      show_mitigated_order_blocks=true;
      order_block_diagnostic_mode=false;

      recent_order_block_limit=6;
      mitigated_order_block_opacity_percent=16;

      show_historical_fair_value_gaps=false;
      show_mitigated_fair_value_gaps=true;

      recent_fair_value_gap_limit=6;
      mitigated_fair_value_gap_opacity_percent=14;

      show_pending_trade_plans=true;
      show_vetoed_trade_plans=true;
      show_trade_plan_metrics=true;
      show_trade_plan_risk_reward_box=true;
      show_trade_plan_timer=true;

      trade_plan_extension_bars=12;
      trade_plan_label_offset_points=8;

      valid=false;
      configuration_name="";
      error_message="";
     }

   void SetDefaults(
      const long configured_chart_id=0,
      const int configured_subwindow=0)
     {
      Reset();

      chart_id=configured_chart_id;
      subwindow=configured_subwindow;

      configuration_name=
         "Failure_To_Success_Visualization_Default";

      valid=true;
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Visualization configuration is not marked valid.";

         return(false);
        }

      if(chart_id<0)
        {
         validation_error=
            "Visualization chart ID cannot be negative.";

         return(false);
        }

      if(subwindow<0)
        {
         validation_error=
            "Visualization subwindow cannot be negative.";

         return(false);
        }

      if(StringLen(object_prefix)==0 ||
         StringLen(object_prefix)>
            FTS_VISUALIZATION_MAX_PREFIX_LENGTH)
        {
         validation_error=
            "Visualization object prefix is invalid.";

         return(false);
        }

      if(StringLen(font_name)==0)
        {
         validation_error=
            "Visualization font name is required.";

         return(false);
        }

      if(font_size<6 ||
         font_size>40)
        {
         validation_error=
            "Visualization font size must be between 6 and 40.";

         return(false);
        }

      if(default_line_width<1 ||
         default_line_width>5)
        {
         validation_error=
            "Visualization line width must be between 1 and 5.";

         return(false);
        }

      if(maximum_objects<1 ||
         maximum_objects>
            FTS_VISUALIZATION_MAX_OBJECTS)
        {
         validation_error=
            "Visualization maximum object count is invalid.";

         return(false);
        }

      if(dashboard_x<0 ||
         dashboard_y<0 ||
         dashboard_width<50 ||
         dashboard_height<50)
        {
         validation_error=
            "Visualization dashboard geometry is invalid.";

         return(false);
        }

      if(dashboard_padding<0 ||
         dashboard_padding>40 ||
         dashboard_row_gap<0 ||
         dashboard_row_gap>20 ||
         dashboard_section_gap<0 ||
         dashboard_section_gap>30)
        {
         validation_error=
            "Visualization dashboard spacing configuration is invalid.";

         return(false);
        }

      if(dashboard_min_width<FTS_VISUALIZATION_DASHBOARD_MIN_WIDTH ||
         dashboard_max_width>FTS_VISUALIZATION_DASHBOARD_MAX_WIDTH ||
         dashboard_min_width>dashboard_max_width ||
         dashboard_min_height<FTS_VISUALIZATION_DASHBOARD_MIN_HEIGHT ||
         dashboard_max_height>FTS_VISUALIZATION_DASHBOARD_MAX_HEIGHT ||
         dashboard_min_height>dashboard_max_height)
        {
         validation_error=
            "Visualization dashboard size limits are invalid.";

         return(false);
        }

      if(renderer_generation!=FTS_VISUALIZATION_RENDERER_GENERATION)
        {
         validation_error=
            "Visualization renderer generation is incompatible.";

         return(false);
        }

      if(recent_structure_marker_limit<
            FTS_VISUALIZATION_MIN_STRUCTURE_LIMIT ||
         recent_structure_marker_limit>
            FTS_VISUALIZATION_MAX_STRUCTURE_LIMIT)
        {
         validation_error=
            "Visualization recent structure-marker limit is invalid.";

         return(false);
        }

      if(recent_structure_break_limit<
            FTS_VISUALIZATION_MIN_STRUCTURE_LIMIT ||
         recent_structure_break_limit>
            FTS_VISUALIZATION_MAX_STRUCTURE_LIMIT)
        {
         validation_error=
            "Visualization recent structure-break limit is invalid.";

         return(false);
        }

      if(structure_segment_bars<
            FTS_VISUALIZATION_MIN_STRUCTURE_BARS ||
         structure_segment_bars>
            FTS_VISUALIZATION_MAX_STRUCTURE_BARS)
        {
         validation_error=
            "Visualization structure-segment bar length is invalid.";

         return(false);
        }

      if(archived_structure_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         archived_structure_opacity_percent>
            FTS_VISUALIZATION_MAX_OPACITY_PERCENT)
        {
         validation_error=
            "Visualization archived-structure opacity is invalid.";

         return(false);
        }

      if(liquidity_zone_half_height_points<
            FTS_VISUALIZATION_MIN_LIQUIDITY_HALF_POINTS ||
         liquidity_zone_half_height_points>
            FTS_VISUALIZATION_MAX_LIQUIDITY_HALF_POINTS ||
         liquidity_zone_extension_bars<
            FTS_VISUALIZATION_MIN_LIQUIDITY_BARS ||
         liquidity_zone_extension_bars>
            FTS_VISUALIZATION_MAX_LIQUIDITY_BARS)
        {
         validation_error=
            "Visualization Liquidity-zone geometry configuration is invalid.";
         return(false);
        }

      if(recent_liquidity_zone_limit<1 ||
         recent_liquidity_zone_limit>
            FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS)
        {
         validation_error=
            "Visualization recent Liquidity-zone limit is invalid.";

         return(false);
        }

      if(equal_liquidity_height_percent<10 ||
         equal_liquidity_height_percent>100)
        {
         validation_error=
            "Visualization equal-Liquidity height percentage is invalid.";

         return(false);
        }

      if(swept_liquidity_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         swept_liquidity_opacity_percent>
            liquidity_opacity_percent ||
         historical_liquidity_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         historical_liquidity_opacity_percent>
            liquidity_opacity_percent ||
         expired_liquidity_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         expired_liquidity_opacity_percent>
            liquidity_opacity_percent)
        {
         validation_error=
            "Visualization Liquidity lifecycle opacity is invalid.";

         return(false);
        }

      if(recent_order_block_limit<1 ||
         recent_order_block_limit>
            FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES)
        {
         validation_error=
            "Visualization recent Order Block limit is invalid.";

         return(false);
        }

      if(mitigated_order_block_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         mitigated_order_block_opacity_percent>
            order_block_opacity_percent)
        {
         validation_error=
            "Visualization mitigated Order Block opacity is invalid.";

         return(false);
        }

      if(recent_fair_value_gap_limit<1 ||
         recent_fair_value_gap_limit>
            FTS_VISUALIZATION_MAX_FVG_ZONES)
        {
         validation_error=
            "Visualization recent Fair Value Gap limit is invalid.";

         return(false);
        }

      if(mitigated_fair_value_gap_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         mitigated_fair_value_gap_opacity_percent>
            fair_value_gap_opacity_percent)
        {
         validation_error=
            "Visualization mitigated Fair Value Gap opacity is invalid.";

         return(false);
        }

      if(trade_plan_extension_bars<1 ||
         trade_plan_extension_bars>500 ||
         trade_plan_label_offset_points<0 ||
         trade_plan_label_offset_points>500)
        {
         validation_error=
            "Visualization Trade Plan geometry configuration is invalid.";

         return(false);
        }

      if(order_block_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         order_block_opacity_percent>
            FTS_VISUALIZATION_MAX_OPACITY_PERCENT ||
         fair_value_gap_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         fair_value_gap_opacity_percent>
            FTS_VISUALIZATION_MAX_OPACITY_PERCENT ||
         liquidity_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         liquidity_opacity_percent>
            FTS_VISUALIZATION_MAX_OPACITY_PERCENT ||
         risk_zone_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         risk_zone_opacity_percent>
            FTS_VISUALIZATION_MAX_OPACITY_PERCENT ||
         reward_zone_opacity_percent<
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT ||
         reward_zone_opacity_percent>
            FTS_VISUALIZATION_MAX_OPACITY_PERCENT)
        {
         validation_error=
            "Visualization opacity percentage must be between 0 and 100.";

         return(false);
        }

      if(StringLen(configuration_name)==0)
        {
         validation_error=
            "Visualization configuration name is required.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| One registry record for a chart object owned by FTS.             |
//+------------------------------------------------------------------+
struct SFTSVisualizationObjectRecord
  {
   ulong object_id;

   string object_name;
   string logical_key;

   ENUM_OBJECT object_type;
   ENUM_FTS_VISUALIZATION_OBJECT_ROLE role;

   datetime created_time;
   datetime updated_time;

   bool active;
   bool created_by_engine;
   bool valid;

   string error_message;

   void Reset()
     {
      object_id=0;

      object_name="";
      logical_key="";

      object_type=OBJ_TEXT;
      role=FTS_VISUALIZATION_OBJECT_NONE;

      created_time=0;
      updated_time=0;

      active=false;
      created_by_engine=false;
      valid=false;

      error_message="";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Visualization object record is not marked valid.";

         return(false);
        }

      if(object_id==0 ||
         StringLen(object_name)==0 ||
         StringLen(logical_key)==0)
        {
         validation_error=
            "Visualization object identity is invalid.";

         return(false);
        }

      if(role<=FTS_VISUALIZATION_OBJECT_NONE ||
         role>
            FTS_VISUALIZATION_OBJECT_GENERIC_RECTANGLE)
        {
         validation_error=
            "Visualization object role is invalid.";

         return(false);
        }

      if(created_time<=0 ||
         updated_time<=0)
        {
         validation_error=
            "Visualization object timestamps are invalid.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Visualization runtime statistics.                                |
//+------------------------------------------------------------------+
struct SFTSVisualizationStatistics
  {
   ulong configure_attempts;
   ulong initialize_attempts;
   ulong start_attempts;
   ulong stop_attempts;
   ulong shutdown_attempts;

   ulong object_create_attempts;
   ulong objects_created;
   ulong objects_updated;
   ulong objects_unchanged;
   ulong objects_deleted;
   ulong object_failures;
   ulong redraw_requests;
   ulong redraws_suppressed;

   ulong render_transactions;
   ulong position_full_rebuilds;
   ulong position_incremental_updates;
   ulong stale_position_objects_deleted;

   ulong chart_events;

   ulong synchronization_validations;
   ulong synchronization_failures;
   ulong rendering_contract_validations;
   ulong legacy_objects_purged;

   int active_object_count;
   int peak_object_count;

   datetime configuration_time;
   datetime initialization_time;
   datetime start_time;
   datetime stop_time;
   datetime shutdown_time;
   datetime latest_render_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      configure_attempts=0;
      initialize_attempts=0;
      start_attempts=0;
      stop_attempts=0;
      shutdown_attempts=0;

      object_create_attempts=0;
      objects_created=0;
      objects_updated=0;
      objects_unchanged=0;
      objects_deleted=0;
      object_failures=0;
      redraw_requests=0;
      redraws_suppressed=0;

      render_transactions=0;
      position_full_rebuilds=0;
      position_incremental_updates=0;
      stale_position_objects_deleted=0;

      chart_events=0;

      synchronization_validations=0;
      synchronization_failures=0;
      rendering_contract_validations=0;
      legacy_objects_purged=0;

      active_object_count=0;
      peak_object_count=0;

      configuration_time=0;
      initialization_time=0;
      start_time=0;
      stop_time=0;
      shutdown_time=0;
      latest_render_time=0;
      latest_failure_time=0;

      last_error="";
     }
  };

//+------------------------------------------------------------------+
//| Market Structure marker type.                                    |
//+------------------------------------------------------------------+
// Phase 02 (core-foundation-contracts): ENUM_FTS_VISUALIZATION_STRUCTURE_TYPE,
// ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION, ENUM_FTS_VISUALIZATION_LIQUIDITY_TYPE,
// ENUM_FTS_VISUALIZATION_ORDER_BLOCK_TYPE, ENUM_FTS_VISUALIZATION_FVG_TYPE, and
// SFTSVisualizationStructureMarker/LiquidityLevel/OrderBlockZone/FairValueGapZone
// were relocated to Core/FTS_VisualizationRenderContext.mqh (included above) so
// Core no longer has to depend on this Engine-layer file for these types.

//+------------------------------------------------------------------+
//| Committed Part 6G visualization bundle.                          |
//+------------------------------------------------------------------+
struct SFTSVisualizationPart6GContext
  {
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime closed_bar_time;

   SFTSFairValueGap zones[FTS_VISUALIZATION_MAX_FVG_ZONES];
   int zone_count;

   SFTSMarketContextSnapshot market_context;
   SFTSPreviousPeriodLevelsSnapshot previous_levels;

   bool fvg_snapshot_committed;
   bool market_context_committed;
   bool previous_levels_committed;
   bool valid;

   string context_fingerprint;
   string error_message;

   void Reset()
     {
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      zone_count=0;

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_FVG_ZONES;
          index++)
         zones[index].Reset();

      market_context.Reset();
      previous_levels.Reset();

      fvg_snapshot_committed=false;
      market_context_committed=false;
      previous_levels_committed=false;
      valid=false;
      context_fingerprint="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 ||
         zone_count<0 ||
         zone_count>FTS_VISUALIZATION_MAX_FVG_ZONES ||
         !fvg_snapshot_committed ||
         !market_context_committed ||
         !previous_levels_committed ||
         StringLen(context_fingerprint)==0)
        {
         validation_error=
            "Part 6G visualization bundle identity or commit state is invalid.";
         return(false);
        }

      for(int index=0;index<zone_count;index++)
        {
         string zone_error="";
         if(!zones[index].Validate(zone_error))
           {
            validation_error=
               StringFormat(
                  "Part 6G FVG zone %d is invalid: %s",
                  index,
                  zone_error);
            return(false);
           }

         if(zones[index].symbol!=symbol ||
            zones[index].timeframe!=timeframe)
           {
            validation_error=
               "Part 6G FVG symbol or timeframe is mismatched.";
            return(false);
           }
        }

      string context_error="";
      if(!market_context.Validate(context_error))
        {
         validation_error=
            "Part 6G Market Context is invalid: "+context_error;
         return(false);
        }

      string levels_error="";
      if(!previous_levels.Validate(levels_error))
        {
         validation_error=
            "Part 6G previous-period levels are invalid: "+levels_error;
         return(false);
        }

      // VIS-C1-008: match the Market Context snapshot on real bar identity (analysis_cycle_id +
      // closed_bar_time + symbol + timeframe), NOT on snapshot_generation. snapshot_generation is a
      // per-engine counter (the Market Context engine and the visualization snapshot coordinator each
      // increment their own), so it legitimately differs for the same committed cycle/bar; requiring
      // cross-engine equality wrongly failed Part 6G validation every cycle and silently skipped the
      // entire FVG / market-context / previous-levels overlay render. Investigation evidence:
      // p6g_cycle==mc_cycle and p6g bar==mc bar every cycle, only snapshot_generation diverged.
      if(market_context.analysis_cycle_id!=analysis_cycle_id ||
         market_context.closed_bar_time!=closed_bar_time ||
         market_context.symbol!=symbol ||
         market_context.timeframe!=timeframe)
        {
         validation_error=
            "Part 6G Market Context provenance is mismatched.";
         return(false);
        }

      if(previous_levels.symbol!=symbol)
        {
         validation_error=
            "Part 6G previous-period level symbol is mismatched.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Part 6G rendering result.                                        |
//+------------------------------------------------------------------+
struct SFTSVisualizationPart6GResult
  {
   ulong analysis_cycle_id;
   datetime render_time;
   int fvg_zones_rendered;
   int context_zones_rendered;
   int previous_levels_rendered;
   bool successful;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      analysis_cycle_id=0;
      render_time=0;
      fvg_zones_rendered=0;
      context_zones_rendered=0;
      previous_levels_rendered=0;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Complete Market Analysis visualization snapshot.                 |
//+------------------------------------------------------------------+
// Phase 02 (core-foundation-contracts): SFTSVisualizationMarketAnalysis was
// relocated to Core/FTS_VisualizationRenderContext.mqh.

//+------------------------------------------------------------------+
//| Market Analysis render result.                                   |
//+------------------------------------------------------------------+
struct SFTSVisualizationMarketAnalysisResult
  {
   ulong render_id;
   ulong analysis_id;
   datetime render_time;

   int structure_markers_rendered;
   int liquidity_levels_rendered;
   int order_blocks_rendered;
   int fair_value_gaps_rendered;
   int stale_objects_removed;

   bool completed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      render_id=0;
      analysis_id=0;
      render_time=0;
      structure_markers_rendered=0;
      liquidity_levels_rendered=0;
      order_blocks_rendered=0;
      fair_value_gaps_rendered=0;
      stale_objects_removed=0;
      completed=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Visualization trade direction.                                   |
//+------------------------------------------------------------------+
// Phase 02 (core-foundation-contracts): ENUM_FTS_VISUALIZATION_TRADE_DIRECTION,
// SFTSVisualizationTakeProfit, SFTSVisualizationTradePlan,
// SFTSVisualizationPartialCloseRecord, and SFTSVisualizationPositionSnapshot
// were relocated to Core/FTS_VisualizationRenderContext.mqh.

//+------------------------------------------------------------------+
//| Executed-position visualization result.                           |
//+------------------------------------------------------------------+
struct SFTSVisualizationPositionResult
  {
   ulong render_id;
   ulong position_id;
   ulong lifecycle_id;
   datetime render_time;
   int active_levels_rendered;
   int partial_close_markers_rendered;
   bool entry_marker_rendered;
   bool break_even_rendered;
   bool trailing_stop_rendered;
   bool close_marker_rendered;
   bool metrics_rendered;
   bool position_removed;
   bool completed;
   bool successful;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      render_id=0;
      position_id=0;
      lifecycle_id=0;
      render_time=0;
      active_levels_rendered=0;
      partial_close_markers_rendered=0;
      entry_marker_rendered=false;
      break_even_rendered=false;
      trailing_stop_rendered=false;
      close_marker_rendered=false;
      metrics_rendered=false;
      position_removed=false;
      completed=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Trade-plan visualization result.                                  |
//+------------------------------------------------------------------+
struct SFTSVisualizationTradePlanResult
  {
   ulong render_id;
   ulong candidate_id;
   ulong risk_decision_id;

   datetime render_time;

   int take_profit_lines_rendered;

   bool entry_line_rendered;
   bool stop_loss_line_rendered;
   bool signal_label_rendered;
   bool summary_label_rendered;
   bool risk_zone_rendered;
   bool reward_zone_rendered;
   bool metrics_label_rendered;
   bool risk_reward_box_rendered;
   bool timer_rendered;
   bool plan_removed;

   bool completed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      render_id=0;
      candidate_id=0;
      risk_decision_id=0;

      render_time=0;

      take_profit_lines_rendered=0;

      entry_line_rendered=false;
      stop_loss_line_rendered=false;
      signal_label_rendered=false;
      summary_label_rendered=false;
      risk_zone_rendered=false;
      reward_zone_rendered=false;
      metrics_label_rendered=false;
      risk_reward_box_rendered=false;
      timer_rendered=false;
      plan_removed=false;

      completed=false;
      successful=false;
      valid=false;

      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Dashboard health classification.                                 |
//+------------------------------------------------------------------+
// Phase 02 (core-foundation-contracts): ENUM_FTS_VISUALIZATION_HEALTH was
// relocated to Core/FTS_VisualizationRenderContext.mqh.

struct SFTSVisualizationDashboardTheme
  {
   color panel_background;
   color panel_border;
   color header_background;
   color header_text;
   color card_background;
   color card_border;
   color footer_background;
   color section_text;
   color label_text;
   color neutral_value;
   color information_value;
   color healthy_value;
   color warning_value;
   color blocked_value;
   color separator_color;

   int border_width;
   int header_font_size;
   int body_font_size;
   int title_font_size;
   bool valid;

   void Reset()
     {
      panel_background=C'8,11,14';
      panel_border=clrGold;
      header_background=C'18,23,28';
      header_text=clrWhite;
      card_background=C'13,17,21';
      card_border=C'55,61,67';
      footer_background=C'18,23,28';
      section_text=clrGold;
      label_text=clrSilver;
      neutral_value=clrWhite;
      information_value=clrDeepSkyBlue;
      healthy_value=clrLimeGreen;
      warning_value=clrGold;
      blocked_value=clrTomato;
      separator_color=C'75,80,85';

      border_width=1;
      header_font_size=10;
      body_font_size=9;
      title_font_size=10;
      valid=true;
     }

   bool Validate(string &validation_error)
     {
      validation_error="";

      if(!valid ||
         border_width<1 ||
         border_width>4 ||
         header_font_size<7 ||
         header_font_size>18 ||
         body_font_size<7 ||
         body_font_size>16 ||
         title_font_size<7 ||
         title_font_size>18)
        {
         validation_error="Compact institutional dashboard theme is invalid.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSVisualizationDashboardRefreshState
  {
   ulong refresh_sequence;
   datetime last_evaluation_time;
   datetime last_render_time;
   long last_chart_width;
   long last_chart_height;
   ulong last_candidate_id;
   int framework_generation;
   string last_payload_signature;
   bool framework_initialized;
   bool full_rebuild_required;
   bool valid;

   void Reset()
     {
      refresh_sequence=0;
      last_evaluation_time=0;
      last_render_time=0;
      last_chart_width=0;
      last_chart_height=0;
      last_candidate_id=0;
      framework_generation=0;
      last_payload_signature="";
      framework_initialized=false;
      full_rebuild_required=true;
      valid=true;
     }
  };

//+------------------------------------------------------------------+
//| Resolved institutional dashboard geometry.                       |
//+------------------------------------------------------------------+
struct SFTSVisualizationDashboardLayout
  {
   long chart_width_pixels;
   long chart_height_pixels;

   int panel_x;
   int panel_y;
   int panel_width;
   int panel_height;

   int content_x;
   int content_y;
   int content_width;
   int content_height;

   // Compact Pass 7 geometry.
   int header_x;
   int header_y;
   int header_width;
   int header_height;

   int grid_x;
   int grid_y;
   int grid_width;
   int grid_height;

   int column_count;
   int card_row_count;
   int card_width;
   int card_height;
   int card_gap_x;
   int card_gap_y;
   int card_inner_padding;
   int card_title_height;
   int card_line_height;

   int footer_x;
   int footer_y;
   int footer_width;
   int footer_height;

   bool compact_mode;
   bool valid;

   string error_message;

   void Reset()
     {
      chart_width_pixels=0;
      chart_height_pixels=0;

      panel_x=0;
      panel_y=0;
      panel_width=0;
      panel_height=0;

      content_x=0;
      content_y=0;
      content_width=0;
      content_height=0;

      header_x=0;
      header_y=0;
      header_width=0;
      header_height=0;

      grid_x=0;
      grid_y=0;
      grid_width=0;
      grid_height=0;

      column_count=0;
      card_row_count=0;
      card_width=0;
      card_height=0;
      card_gap_x=0;
      card_gap_y=0;
      card_inner_padding=0;
      card_title_height=0;
      card_line_height=0;

      footer_x=0;
      footer_y=0;
      footer_width=0;
      footer_height=0;

      compact_mode=true;
      valid=false;
      error_message="";
     }

   bool Validate(string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Visualization dashboard layout is not marked valid.";
         return(false);
        }

      if(panel_x<0 ||
         panel_y<0 ||
         panel_width<=0 ||
         panel_height<=0 ||
         content_x<panel_x ||
         content_y<panel_y ||
         content_width<=0 ||
         content_height<=0)
        {
         validation_error="Visualization dashboard outer geometry is invalid.";
         return(false);
        }

      if(content_x+content_width>panel_x+panel_width ||
         content_y+content_height>panel_y+panel_height)
        {
         validation_error="Visualization dashboard content exceeds panel boundaries.";
         return(false);
        }

      if(header_x<content_x ||
         header_y<content_y ||
         header_width<=0 ||
         header_height<=0 ||
         header_x+header_width>content_x+content_width)
        {
         validation_error="Visualization dashboard header geometry is invalid.";
         return(false);
        }

      if(column_count!=FTS_VISUALIZATION_DASHBOARD_COLUMN_COUNT ||
         card_row_count!=FTS_VISUALIZATION_DASHBOARD_CARD_ROW_COUNT ||
         card_width<=0 ||
         card_height<=0 ||
         card_gap_x<0 ||
         card_gap_y<0 ||
         card_inner_padding<0 ||
         card_title_height<=0 ||
         card_line_height<=0)
        {
         validation_error="Visualization dashboard card-grid geometry is invalid.";
         return(false);
        }

      if(grid_x<content_x ||
         grid_y<header_y+header_height ||
         grid_width<=0 ||
         grid_height<=0 ||
         grid_x+grid_width>content_x+content_width)
        {
         validation_error="Visualization dashboard grid geometry is invalid.";
         return(false);
        }

      if(footer_x<content_x ||
         footer_y<grid_y+grid_height ||
         footer_width<=0 ||
         footer_height<=0 ||
         footer_x+footer_width>content_x+content_width ||
         footer_y+footer_height>content_y+content_height)
        {
         validation_error="Visualization dashboard footer geometry is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Runtime status rendered by the dashboard.                        |
//+------------------------------------------------------------------+
// Phase 02 (core-foundation-contracts): SFTSVisualizationRuntimeStatus was
// relocated to Core/FTS_VisualizationRenderContext.mqh.

//+------------------------------------------------------------------+
//| One dashboard render result.                                      |
//+------------------------------------------------------------------+
struct SFTSVisualizationDashboardResult
  {
   ulong render_id;

   datetime render_time;

   int labels_rendered;

   bool background_rendered;
   bool title_rendered;
   bool status_rendered;
   bool gates_rendered;
   bool permissions_rendered;
   bool engine_counts_rendered;
   bool diagnostics_rendered;

   bool completed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      render_id=0;
      render_time=0;

      labels_rendered=0;

      background_rendered=false;
      title_rendered=false;
      status_rendered=false;
      gates_rendered=false;
      permissions_rendered=false;
      engine_counts_rendered=false;
      diagnostics_rendered=false;

      completed=false;
      successful=false;
      valid=false;

      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Authoritative committed visualization render context.            |
//|                                                                  |
//| This is the only public analytical input accepted by the         |
//| Visualization Engine. The Snapshot Coordinator is responsible     |
//| for constructing, committing and publishing this immutable        |
//| context. The renderer validates and consumes it without deriving  |
//| trading or analytical state.                                      |
//+------------------------------------------------------------------+
struct SFTSVisualizationRendererRequest
  {
   ulong context_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime closed_bar_time;
   datetime publication_time;

   string context_fingerprint;

   bool snapshot_committed;
   bool market_analysis_available;
   bool part6g_available;
   bool trade_plan_available;
   bool position_available;
   bool dashboard_available;
   bool clear_trade_plan;
   bool clear_market_analysis;
   bool valid;

   SFTSVisualizationMarketAnalysis market_analysis;
   SFTSVisualizationPart6GContext part6g_context;
   SFTSVisualizationTradePlan trade_plan;
   SFTSVisualizationPositionSnapshot position_snapshot;
   SFTSVisualizationRuntimeStatus runtime_status;

   void Reset()
     {
      context_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      publication_time=0;
      context_fingerprint="";

      snapshot_committed=false;
      market_analysis_available=false;
      part6g_available=false;
      trade_plan_available=false;
      position_available=false;
      dashboard_available=false;
      clear_trade_plan=false;
      clear_market_analysis=false;
      valid=false;

      market_analysis.Reset();
      part6g_context.Reset();
      trade_plan.Reset();
      position_snapshot.Reset();
      runtime_status.Reset();
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || !snapshot_committed)
        {
         validation_error=
            "Visualization render context is not valid and committed.";
         return(false);
        }

      if(context_id==0 ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 ||
         publication_time<closed_bar_time ||
         StringLen(context_fingerprint)==0)
        {
         validation_error=
            "Visualization render-context identity or provenance is invalid.";
         return(false);
        }

      if(!market_analysis_available &&
         !part6g_available &&
         !trade_plan_available &&
         !position_available &&
         !dashboard_available &&
         !clear_trade_plan &&
         !clear_market_analysis)
        {
         validation_error=
            "Visualization render context contains no render operation.";
         return(false);
        }

      if(clear_market_analysis && market_analysis_available)
        {
         validation_error=
            "Visualization context cannot clear and render Market Analysis together.";
         return(false);
        }

      if(clear_trade_plan && trade_plan_available)
        {
         validation_error=
            "Visualization context cannot clear and render a Trade Plan together.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Aggregate result for one committed render-context transaction.    |
//+------------------------------------------------------------------+
struct SFTSVisualizationRenderResult
  {
   ulong context_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   datetime render_time;

   bool market_analysis_processed;
   bool part6g_processed;
   bool trade_plan_processed;
   bool position_processed;
   bool dashboard_processed;
   bool market_analysis_cleared;
   bool trade_plan_cleared;

   SFTSVisualizationMarketAnalysisResult market_analysis_result;
   SFTSVisualizationPart6GResult part6g_result;
   SFTSVisualizationTradePlanResult trade_plan_result;
   SFTSVisualizationPositionResult position_result;
   SFTSVisualizationDashboardResult dashboard_result;

   bool completed;
   bool successful;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      context_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      render_time=0;

      market_analysis_processed=false;
      part6g_processed=false;
      trade_plan_processed=false;
      position_processed=false;
      dashboard_processed=false;
      market_analysis_cleared=false;
      trade_plan_cleared=false;

      market_analysis_result.Reset();
      part6g_result.Reset();
      trade_plan_result.Reset();
      position_result.Reset();
      dashboard_result.Reset();

      completed=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Visualization Engine.                                            |
//|                                                                  |
//| Pass 7 provides a transactional compact institutional dashboard. |
//| It does not generate signals, approve risk, or execute trades.    |
//+------------------------------------------------------------------+
class CFTSVisualizationEngine
  {
private:
   SFTSVisualizationConfig                  m_config;
   SFTSVisualizationDashboardTheme         m_dashboard_theme;
   SFTSVisualizationDashboardLayout        m_dashboard_layout;
   SFTSVisualizationDashboardRefreshState  m_dashboard_refresh;
   SFTSVisualizationObjectRecord           m_objects[];
   SFTSVisualizationStatistics      m_statistics;

   ENUM_FTS_VISUALIZATION_STATE  m_state;

   ulong m_next_object_id;
   ulong m_next_dashboard_render_id;
   ulong m_next_trade_plan_render_id;
   ulong m_next_position_render_id;
   ulong m_next_market_analysis_render_id;

   ulong m_displayed_candidate_id;
   ulong m_displayed_position_id;
   ulong m_displayed_lifecycle_id;
   ulong m_displayed_analysis_id;
   string m_rendered_structure_fingerprints[
      FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS];
   int m_rendered_structure_fingerprint_count;

   string m_rendered_liquidity_fingerprints[
      FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS];
   int m_rendered_liquidity_fingerprint_count;

   datetime m_last_position_update_time;
   datetime m_last_market_closed_bar_time;
   datetime m_last_dashboard_evaluation_time;

   int m_object_count;

   bool m_configured;
   bool m_initialized;
   bool m_running;
   bool m_operational;

   string m_last_error;

   bool RecordSynchronizationFailure(const string error_message)
     {
      m_statistics.synchronization_failures++;
      RecordFailure(error_message);
      return(false);
     }

   bool ValidateMarketAnalysisSynchronization(
      SFTSVisualizationMarketAnalysis &analysis,
      string &error_message)
     {
      error_message="";
      m_statistics.synchronization_validations++;

      const long active_chart_id=EffectiveChartId();
      const string active_chart_symbol=ChartSymbol(active_chart_id);
      const ENUM_TIMEFRAMES active_chart_timeframe=
         (ENUM_TIMEFRAMES)ChartPeriod(active_chart_id);

      if(StringLen(active_chart_symbol)==0 ||
         active_chart_timeframe==PERIOD_CURRENT)
        {
         error_message=
            "Unable to resolve active chart identity for Market Analysis synchronization.";
         return(RecordSynchronizationFailure(error_message));
        }

      // Pine-style chart semantics: analytical objects belong to the
      // exact chart symbol and chart timeframe that produced them.
      // Never project an H1/M15/etc. snapshot onto another period.
      if(analysis.symbol!=active_chart_symbol)
        {
         error_message=StringFormat(
            "Market Analysis symbol mismatch: incoming=%s chart=%s.",
            analysis.symbol,
            active_chart_symbol);
         return(RecordSynchronizationFailure(error_message));
        }

      if(analysis.timeframe!=active_chart_timeframe)
        {
         error_message=StringFormat(
            "Market Analysis timeframe mismatch: incoming=%s chart=%s.",
            EnumToString(analysis.timeframe),
            EnumToString(active_chart_timeframe));
         return(RecordSynchronizationFailure(error_message));
        }

      if(m_displayed_analysis_id>0 &&
         analysis.analysis_id<m_displayed_analysis_id)
        {
         error_message=StringFormat(
            "Stale Market Analysis snapshot rejected: incoming=%I64u displayed=%I64u.",
            analysis.analysis_id,
            m_displayed_analysis_id);
         return(RecordSynchronizationFailure(error_message));
        }

      if(m_last_market_closed_bar_time>0 &&
         analysis.closed_bar_time<m_last_market_closed_bar_time)
        {
         error_message=StringFormat(
            "Stale Market Analysis close time rejected: incoming=%s displayed=%s.",
            TimeToString(analysis.closed_bar_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS),
            TimeToString(m_last_market_closed_bar_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS));
         return(RecordSynchronizationFailure(error_message));
        }


      for(int index=0;
          index<analysis.structure_marker_count;
          index++)
        {
         SFTSVisualizationStructureMarker marker=
            analysis.structure_markers[index];

         if((marker.structure_type==
               FTS_VISUALIZATION_STRUCTURE_BOS ||
             marker.structure_type==
               FTS_VISUALIZATION_STRUCTURE_CHOCH) &&
            marker.committed &&
            StructureFingerprintRendered(
               marker.event_fingerprint))
           {
            // Idempotent replay: the renderer may safely keep the existing
            // chart object and skip creating another marker.
            continue;
           }
        }

      return(true);
     }

   bool ValidateTradePlanSynchronization(
      SFTSVisualizationTradePlan &plan,
      string &error_message)
     {
      error_message="";
      m_statistics.synchronization_validations++;

      if(m_displayed_candidate_id>0 &&
         plan.candidate_id>0 &&
         plan.candidate_id<m_displayed_candidate_id)
        {
         error_message=StringFormat(
            "Stale Trade Plan rejected: incoming=%I64u displayed=%I64u.",
            plan.candidate_id,
            m_displayed_candidate_id);
         return(RecordSynchronizationFailure(error_message));
        }

      return(true);
     }

   bool ValidateDashboardSynchronization(
      SFTSVisualizationRuntimeStatus &status,
      string &error_message)
     {
      error_message="";
      m_statistics.synchronization_validations++;

      if(m_last_dashboard_evaluation_time>0 &&
         status.evaluation_time<m_last_dashboard_evaluation_time)
        {
         error_message=StringFormat(
            "Stale dashboard status rejected: incoming=%s displayed=%s.",
            TimeToString(status.evaluation_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS),
            TimeToString(m_last_dashboard_evaluation_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS));
         return(RecordSynchronizationFailure(error_message));
        }

      return(true);
     }


   bool StructureFingerprintRendered(
      const string fingerprint)
     {
      if(StringLen(fingerprint)==0)
         return(false);

      for(int index=0;
          index<m_rendered_structure_fingerprint_count;
          index++)
        {
         if(m_rendered_structure_fingerprints[index]==fingerprint)
            return(true);
        }

      return(false);
     }

   void RememberStructureFingerprint(
      const string fingerprint)
     {
      if(StringLen(fingerprint)==0 ||
         StructureFingerprintRendered(fingerprint))
         return;

      if(m_rendered_structure_fingerprint_count<
         FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS)
        {
         m_rendered_structure_fingerprints[
            m_rendered_structure_fingerprint_count]=fingerprint;
         m_rendered_structure_fingerprint_count++;
         return;
        }

      for(int index=1;
          index<FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS;
          index++)
         m_rendered_structure_fingerprints[index-1]=
            m_rendered_structure_fingerprints[index];

      m_rendered_structure_fingerprints[
         FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS-1]=fingerprint;
     }


   bool LiquidityFingerprintRendered(
      const string fingerprint)
     {
      if(StringLen(fingerprint)==0)
         return(false);

      for(int index=0;
          index<m_rendered_liquidity_fingerprint_count;
          index++)
        {
         if(m_rendered_liquidity_fingerprints[index]==fingerprint)
            return(true);
        }

      return(false);
     }

   void RememberLiquidityFingerprint(
      const string fingerprint)
     {
      if(StringLen(fingerprint)==0 ||
         LiquidityFingerprintRendered(fingerprint))
         return;

      if(m_rendered_liquidity_fingerprint_count<
         FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS)
        {
         m_rendered_liquidity_fingerprints[
            m_rendered_liquidity_fingerprint_count]=fingerprint;
         m_rendered_liquidity_fingerprint_count++;
         return;
        }

      for(int index=1;
          index<FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS;
          index++)
         m_rendered_liquidity_fingerprints[index-1]=
            m_rendered_liquidity_fingerprints[index];

      m_rendered_liquidity_fingerprints[
         FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS-1]=
            fingerprint;
     }

   bool RequiresFiniteSolidSegment(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role)
     {
      return(
         role==FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT ||
         role==FTS_VISUALIZATION_OBJECT_ENTRY_LINE ||
         role==FTS_VISUALIZATION_OBJECT_STOP_LOSS_LINE ||
         role==FTS_VISUALIZATION_OBJECT_TAKE_PROFIT_LINE);
     }

   bool RequiresFilledZone(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role)
     {
      return(
         role==FTS_VISUALIZATION_OBJECT_LIQUIDITY_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_FVG_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_RISK_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_REWARD_ZONE);
     }

   //+------------------------------------------------------------------+
   //| Central chart-object deletion gateway.                          |
   //|                                                                  |
   //| All visualization-owned chart-object deletion is routed here.   |
   //| The caller remains responsible for removing any corresponding   |
   //| registry record because several cleanup paths iterate the        |
   //| registry by index. Missing chart objects are treated as already  |
   //| deleted, preserving idempotent lifecycle cleanup.                |
   //+------------------------------------------------------------------+
   bool DeleteChartObject(
      const long chart_id,
      const string object_name)
     {
      if(StringLen(object_name)==0)
        {
         ResetLastError();
         return(false);
        }

      if(ObjectFind(chart_id,object_name)<0)
         return(true);

      ResetLastError();

      if(!ObjectDelete(chart_id,object_name))
         return(false);

      m_statistics.objects_deleted++;
      return(true);
     }

   bool PurgeForbiddenLegacyRendererObjects(string &error_message)
     {
      error_message="";

      const long chart_id=EffectiveChartId();
      const int total=ObjectsTotal(chart_id,m_config.subwindow,-1);

      for(int index=total-1;index>=0;index--)
        {
         const string object_name=
            ObjectName(chart_id,index,m_config.subwindow,-1);

         if(StringLen(object_name)==0 ||
            StringFind(object_name,m_config.object_prefix)!=0)
            continue;

         const ENUM_OBJECT object_type=
            (ENUM_OBJECT)ObjectGetInteger(chart_id,object_name,OBJPROP_TYPE);

         bool forbidden=false;

         if(object_type==OBJ_HLINE ||
            object_type==OBJ_TRENDBYANGLE)
            forbidden=true;

         if(object_type==OBJ_TREND)
           {
            const ENUM_LINE_STYLE style=
               (ENUM_LINE_STYLE)ObjectGetInteger(
                  chart_id,object_name,OBJPROP_STYLE);

            const bool ray_left=
               (bool)ObjectGetInteger(
                  chart_id,object_name,OBJPROP_RAY_LEFT);

            const bool ray_right=
               (bool)ObjectGetInteger(
                  chart_id,object_name,OBJPROP_RAY_RIGHT);

            if(style!=STYLE_SOLID || ray_left || ray_right)
               forbidden=true;
           }

         if(!forbidden)
            continue;

         const int record_index=FindRecordByName(object_name);

         if(!DeleteChartObject(chart_id,object_name))
           {
            error_message=StringFormat(
               "Unable to purge forbidden legacy object %s. Error=%d.",
               object_name,
               GetLastError());
            return(false);
           }

         if(record_index>=0 && !RemoveRecordAt(record_index))
           {
            error_message=StringFormat(
               "Unable to remove purged legacy registry record %d.",
               record_index);
            return(false);
           }

         m_statistics.legacy_objects_purged++;
        }

      m_statistics.active_object_count=m_object_count;
      return(true);
     }

   bool ValidateRenderedObjectContracts(string &error_message)
     {
      error_message="";
      m_statistics.rendering_contract_validations++;

      const long chart_id=EffectiveChartId();

      for(int index=0;index<m_object_count;index++)
        {
         const string object_name=m_objects[index].object_name;

         const ENUM_OBJECT object_type=
            (ENUM_OBJECT)ObjectGetInteger(chart_id,object_name,OBJPROP_TYPE);

         if(m_objects[index].role==FTS_VISUALIZATION_OBJECT_LIQUIDITY_LINE)
           {
            error_message=StringFormat(
               "Legacy Liquidity-line role remains registered: %s.",
               object_name);
            return(false);
           }

         if(RequiresFiniteSolidSegment(m_objects[index].role))
           {
            if(object_type!=OBJ_TREND ||
               (ENUM_LINE_STYLE)ObjectGetInteger(
                  chart_id,object_name,OBJPROP_STYLE)!=STYLE_SOLID ||
               (bool)ObjectGetInteger(
                  chart_id,object_name,OBJPROP_RAY_LEFT) ||
               (bool)ObjectGetInteger(
                  chart_id,object_name,OBJPROP_RAY_RIGHT))
              {
               error_message=StringFormat(
                  "Finite solid-segment contract failed for %s.",
                  object_name);
               return(false);
              }
           }

         if(RequiresFilledZone(m_objects[index].role))
           {
            if(object_type!=OBJ_RECTANGLE ||
               !(bool)ObjectGetInteger(
                  chart_id,object_name,OBJPROP_FILL))
              {
               error_message=StringFormat(
                  "Filled-zone contract failed for %s.",
                  object_name);
               return(false);
              }
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Record one failure.                                             |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      m_last_error=error_message;

      m_statistics.object_failures++;
      m_statistics.latest_failure_time=
         FTSVisualizationSafeCurrentTime();
      m_statistics.last_error=
         error_message;

      m_operational=false;
      m_state=FTS_VISUALIZATION_STATE_FAILED;
     }

   //+------------------------------------------------------------------+
   //| Return effective chart ID.                                      |
   //+------------------------------------------------------------------+
   long EffectiveChartId()
     {
      if(m_config.chart_id==0)
         return(ChartID());

      return(m_config.chart_id);
     }

   //+------------------------------------------------------------------+
   //| Sanitize a logical key for an MT5 object name.                  |
   //+------------------------------------------------------------------+
   string SanitizeKey(
      const string logical_key)
     {
      string value=logical_key;

      StringReplace(value," ","_");
      StringReplace(value,":","_");
      StringReplace(value,"/","_");
      StringReplace(value,"\\","_");
      StringReplace(value,".","_");
      StringReplace(value,",","_");
      StringReplace(value,";","_");
      StringReplace(value,"|","_");
      StringReplace(value,"[","_");
      StringReplace(value,"]","_");
      StringReplace(value,"(","_");
      StringReplace(value,")","_");

      return(value);
     }

   //+------------------------------------------------------------------+
   //| Build deterministic object name.                               |
   //+------------------------------------------------------------------+
   string BuildObjectName(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key)
     {
      string name=
         StringFormat(
            "%s_%d_%s",
            m_config.object_prefix,
            (int)role,
            SanitizeKey(logical_key));

      if(StringLen(name)>
         FTS_VISUALIZATION_MAX_NAME_LENGTH)
        {
         name=
            StringSubstr(
               name,
               0,
               FTS_VISUALIZATION_MAX_NAME_LENGTH);
        }

      return(name);
     }

   //+------------------------------------------------------------------+
   //| Find record by object name.                                     |
   //+------------------------------------------------------------------+
   int FindRecordByName(
      const string object_name)
     {
      for(int index=0;
          index<m_object_count;
          index++)
        {
         if(m_objects[index].object_name==
            object_name)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find record by logical key and role.                            |
   //+------------------------------------------------------------------+
   int FindRecord(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key)
     {
      for(int index=0;
          index<m_object_count;
          index++)
        {
         if(m_objects[index].role==role &&
            m_objects[index].logical_key==
               logical_key)
            return(index);
        }

      return(-1);
     }

   bool ValidateObjectRegistry(string &error_message)
     {
      error_message="";

      if(m_object_count<0 ||
         m_object_count>m_config.maximum_objects ||
         ArraySize(m_objects)<m_object_count)
        {
         error_message="Visualization object-registry size is inconsistent.";
         return(false);
        }

      const long chart_id=EffectiveChartId();

      for(int index=0;index<m_object_count;index++)
        {
         string record_error="";

         if(!m_objects[index].Validate(record_error))
           {
            error_message=StringFormat(
               "Visualization registry record %d is invalid: %s",
               index,
               record_error);
            return(false);
           }

         if(!m_objects[index].created_by_engine ||
            !m_objects[index].active)
           {
            error_message=StringFormat(
               "Visualization registry record %d is not actively owned.",
               index);
            return(false);
           }

         if(ObjectFind(chart_id,m_objects[index].object_name)<0)
           {
            error_message=StringFormat(
               "Visualization registry object is missing from chart: %s.",
               m_objects[index].object_name);
            return(false);
           }

         for(int other=index+1;other<m_object_count;other++)
           {
            if(m_objects[index].object_name==m_objects[other].object_name)
              {
               error_message=StringFormat(
                  "Duplicate visualization object name: %s.",
                  m_objects[index].object_name);
               return(false);
              }

            if(m_objects[index].role==m_objects[other].role &&
               m_objects[index].logical_key==m_objects[other].logical_key)
              {
               error_message=StringFormat(
                  "Duplicate visualization ownership role=%d key=%s.",
                  (int)m_objects[index].role,
                  m_objects[index].logical_key);
               return(false);
              }
           }
        }

      return(true);
     }

   bool CleanupOrphanedOwnedObjects(string &error_message)
     {
      error_message="";

      const long chart_id=EffectiveChartId();
      const int object_total=ObjectsTotal(chart_id,m_config.subwindow,-1);

      for(int index=object_total-1;index>=0;index--)
        {
         const string object_name=ObjectName(
            chart_id,
            index,
            m_config.subwindow,
            -1);

         if(StringLen(object_name)==0 ||
            StringFind(object_name,m_config.object_prefix)!=0)
            continue;

         if(FindRecordByName(object_name)>=0)
            continue;

         ResetLastError();

         if(!DeleteChartObject(chart_id,object_name))
           {
            error_message=StringFormat(
               "Unable to delete orphaned visualization object %s. Error=%d.",
               object_name,
               GetLastError());
            return(false);
           }

        }

      return(true);
     }

   bool FinalizeObjectRegistry(string &error_message)
     {
      error_message="";

      if(!PurgeForbiddenLegacyRendererObjects(error_message))
         return(false);

      if(!CleanupOrphanedOwnedObjects(error_message))
         return(false);

      if(!ValidateObjectRegistry(error_message))
         return(false);

      if(!ValidateRenderedObjectContracts(error_message))
         return(false);

      if(!ValidateCompactDashboardRegistry(error_message))
         return(false);

      m_statistics.active_object_count=m_object_count;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register or refresh one chart object.                           |
   //+------------------------------------------------------------------+
   bool RegisterObject(
      const string object_name,
      const string logical_key,
      const ENUM_OBJECT object_type,
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      string &error_message)
     {
      error_message="";

      const datetime current_time=
         FTSVisualizationSafeCurrentTime();

      if(current_time<=0)
        {
         error_message=
            "Visualization could not resolve object timestamp.";

         return(false);
        }

      int index=
         FindRecordByName(
            object_name);

      if(index>=0)
        {
         if(m_objects[index].logical_key!=logical_key ||
            m_objects[index].role!=role ||
            m_objects[index].object_type!=object_type)
           {
            error_message=StringFormat(
               "Visualization object ownership mismatch for %s.",
               object_name);
            return(false);
           }

         m_objects[index].updated_time=current_time;
         m_objects[index].active=true;
         m_objects[index].created_by_engine=true;
         m_objects[index].valid=true;
         m_objects[index].error_message="";

         return(true);
        }

      if(m_object_count>=
         m_config.maximum_objects)
        {
         error_message=
            "Visualization object registry capacity reached.";

         return(false);
        }

      if(m_next_object_id==0)
        {
         error_message=
            "Visualization object identifier overflow.";

         return(false);
        }

      const int new_size=
         m_object_count+1;

      if(ArrayResize(
            m_objects,
            new_size)!=new_size)
        {
         error_message=
            "Visualization object registry allocation failed.";

         return(false);
        }

      SFTSVisualizationObjectRecord record;
      record.Reset();

      record.object_id=m_next_object_id;
      m_next_object_id++;

      record.object_name=object_name;
      record.logical_key=logical_key;
      record.object_type=object_type;
      record.role=role;
      record.created_time=current_time;
      record.updated_time=current_time;
      record.active=true;
      record.created_by_engine=true;
      record.valid=true;

      string validation_error="";

      if(!record.Validate(
            validation_error))
        {
         error_message=
            validation_error;

         return(false);
        }

      m_objects[m_object_count]=record;
      m_object_count=new_size;

      m_statistics.objects_created++;
      m_statistics.active_object_count=
         m_object_count;

      if(m_statistics.active_object_count>
         m_statistics.peak_object_count)
        {
         m_statistics.peak_object_count=
            m_statistics.active_object_count;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply common visual properties.                                |
   //+------------------------------------------------------------------+
   bool ApplyCommonProperties(
      const string object_name,
      const color object_color,
      const bool selectable,
      const bool hidden,
      const bool background,
      string &error_message)
     {
      error_message="";

      const long chart_id=
         EffectiveChartId();

      ResetLastError();

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_COLOR,
            object_color))
        {
         error_message=
            StringFormat(
               "Unable to set color on object %s. Error=%d.",
               object_name,
               GetLastError());

         return(false);
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_SELECTABLE,
            selectable))
        {
         error_message=
            StringFormat(
               "Unable to set selectable state on object %s. Error=%d.",
               object_name,
               GetLastError());

         return(false);
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_SELECTED,
            false))
        {
         error_message=
            StringFormat(
               "Unable to clear selected state on object %s. Error=%d.",
               object_name,
               GetLastError());

         return(false);
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_HIDDEN,
            hidden))
        {
         error_message=
            StringFormat(
               "Unable to set hidden state on object %s. Error=%d.",
               object_name,
               GetLastError());

         return(false);
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_BACK,
            background))
        {
         error_message=
            StringFormat(
               "Unable to set background state on object %s. Error=%d.",
               object_name,
               GetLastError());

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return deterministic object-layer priority.                     |
   //+------------------------------------------------------------------+
   long VisualizationZOrder(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role)
     {
      switch(role)
        {
         case FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_ZONE:
         case FTS_VISUALIZATION_OBJECT_FVG_ZONE:
         case FTS_VISUALIZATION_OBJECT_LIQUIDITY_ZONE:
         case FTS_VISUALIZATION_OBJECT_RISK_ZONE:
         case FTS_VISUALIZATION_OBJECT_REWARD_ZONE:
            return(10);

         case FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT:
         case FTS_VISUALIZATION_OBJECT_ENTRY_LINE:
         case FTS_VISUALIZATION_OBJECT_STOP_LOSS_LINE:
         case FTS_VISUALIZATION_OBJECT_TAKE_PROFIT_LINE:
            return(20);

         case FTS_VISUALIZATION_OBJECT_STRUCTURE_MARKER:
         case FTS_VISUALIZATION_OBJECT_LIQUIDITY_LABEL:
         case FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_LABEL:
         case FTS_VISUALIZATION_OBJECT_FVG_LABEL:
         case FTS_VISUALIZATION_OBJECT_SIGNAL_LABEL:
         case FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL:
            return(30);

         default:
            return(40);
        }
     }

   //+------------------------------------------------------------------+
   //| Request chart redraw when configured.                           |
   //+------------------------------------------------------------------+
   void Redraw()
     {
      if(!m_config.redraw_after_update)
        {
         m_statistics.redraws_suppressed++;
         return;
        }

      ChartRedraw(
         EffectiveChartId());

      m_statistics.redraw_requests++;
     }

   //+------------------------------------------------------------------+
   //| Delete object by registry index.                                |
   //+------------------------------------------------------------------+
   //+------------------------------------------------------------------+
   //| Remove a registry record after its chart object was deleted.    |
   //+------------------------------------------------------------------+
   bool RemoveRecordAt(
      const int index)
     {
      if(index<0 ||
         index>=m_object_count)
         return(false);

      for(int shift=index;
          shift<m_object_count-1;
          shift++)
         m_objects[shift]=m_objects[shift+1];

      m_object_count--;

      if(m_object_count<=0)
        {
         ArrayFree(m_objects);
         m_object_count=0;
        }
      else
        {
         if(ArrayResize(m_objects,m_object_count)!=m_object_count)
            return(false);
        }

      m_statistics.active_object_count=m_object_count;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Delete one chart object and remove its registry record.         |
   //+------------------------------------------------------------------+
   bool DeleteRecordAt(
      const int index,
      string &error_message)
     {
      error_message="";

      if(index<0 ||
         index>=m_object_count)
        {
         error_message=
            "Visualization registry index is invalid.";

         return(false);
        }

      const string object_name=
         m_objects[index].object_name;

      const long chart_id=
         EffectiveChartId();

      if(ObjectFind(
            chart_id,
            object_name)>=0)
        {
         ResetLastError();

         if(!DeleteChartObject(
               chart_id,
               object_name))
           {
            error_message=
               StringFormat(
                  "Unable to delete visualization object %s. Error=%d.",
                  object_name,
                  GetLastError());

            return(false);
           }
        }

      for(int shift=index;
          shift<m_object_count-1;
          shift++)
        {
         m_objects[shift]=
            m_objects[shift+1];
        }

      m_object_count--;

      if(m_object_count<=0)
        {
         ArrayFree(m_objects);
         m_object_count=0;
        }
      else
        {
         ArrayResize(
            m_objects,
            m_object_count);
        }

      m_statistics.active_object_count=
         m_object_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clamp an opacity percentage to the supported range.             |
   //+------------------------------------------------------------------+
   int ClampOpacityPercent(
      const int opacity_percent)
     {
      return(
         (int)MathMax(
            FTS_VISUALIZATION_MIN_OPACITY_PERCENT,
            MathMin(
               FTS_VISUALIZATION_MAX_OPACITY_PERCENT,
               opacity_percent)));
     }

   //+------------------------------------------------------------------+
   //| Blend a foreground color over a background color.               |
   //|                                                                  |
   //| Native chart objects do not provide consistent alpha blending   |
   //| across every terminal build and object type. This helper creates |
   //| a deterministic blended color that visually simulates opacity on |
   //| the configured chart background.                                |
   //+------------------------------------------------------------------+
   color BlendColor(
      const color foreground,
      const color background,
      const int opacity_percent)
     {
      const int alpha=
         ClampOpacityPercent(
            opacity_percent);

      const int inverse_alpha=
         100-alpha;

      const int foreground_red=
         ((int)foreground)&255;
      const int foreground_green=
         (((int)foreground)>>8)&255;
      const int foreground_blue=
         (((int)foreground)>>16)&255;

      const int background_red=
         ((int)background)&255;
      const int background_green=
         (((int)background)>>8)&255;
      const int background_blue=
         (((int)background)>>16)&255;

      const int result_red=
         (foreground_red*alpha+
          background_red*inverse_alpha)/100;

      const int result_green=
         (foreground_green*alpha+
          background_green*inverse_alpha)/100;

      const int result_blue=
         (foreground_blue*alpha+
          background_blue*inverse_alpha)/100;

      return(
         (color)(
            result_red |
            (result_green<<8) |
            (result_blue<<16)));
     }

   //+------------------------------------------------------------------+
   //| Resolve the current chart background for deterministic blending.|
   //+------------------------------------------------------------------+
   color ChartBackgroundColor()
     {
      long background_value=0;

      if(ChartGetInteger(
            EffectiveChartId(),
            CHART_COLOR_BACKGROUND,
            m_config.subwindow,
            background_value))
         return((color)background_value);

      return(clrBlack);
     }

   //+------------------------------------------------------------------+
   //| Return a configured zone color with simulated opacity.          |
   //+------------------------------------------------------------------+
   color ZoneDisplayColor(
      const color configured_color,
      const int opacity_percent)
     {
      return(
         BlendColor(
            configured_color,
            ChartBackgroundColor(),
            opacity_percent));
     }

   //+------------------------------------------------------------------+
   //| Convert a displayed direction to dashboard text.                |
   //+------------------------------------------------------------------+
   string RuntimeDirectionText(
      const ENUM_FTS_VISUALIZATION_TRADE_DIRECTION direction)
     {
      if(direction==FTS_VISUALIZATION_DIRECTION_BUY)
         return("BUY");

      if(direction==FTS_VISUALIZATION_DIRECTION_SELL)
         return("SELL");

      return("NONE");
     }

   //+------------------------------------------------------------------+
   //| Return the configured TP color by one-based target index.       |
   //+------------------------------------------------------------------+
   color TakeProfitColor(
      const int target_index)
     {
      if(target_index==1)
         return(m_config.take_profit_1_color);

      if(target_index==2)
         return(m_config.take_profit_2_color);

      if(target_index==3)
         return(m_config.take_profit_3_color);

      return(m_config.take_profit_1_color);
     }

   //+------------------------------------------------------------------+
   //| Convert bool to dashboard text.                                 |
   //+------------------------------------------------------------------+
   string BooleanText(
      const bool value)
     {
      return(
         value ?
         "YES" :
         "NO");
     }

   //+------------------------------------------------------------------+
   //| Convert gate state to dashboard text.                           |
   //+------------------------------------------------------------------+
   string GateText(
      const bool gate_open)
     {
      return(
         gate_open ?
         "OPEN" :
         "CLOSED");
     }

   //+------------------------------------------------------------------+
   //| Return display color for gate state.                            |
   //+------------------------------------------------------------------+
   color GateColor(
      const bool gate_open)
     {
      return(
         gate_open ?
         clrLimeGreen :
         clrTomato);
     }

   //+------------------------------------------------------------------+
   //| Return display color for health classification.                 |
   //+------------------------------------------------------------------+
   color HealthColor(
      const ENUM_FTS_VISUALIZATION_HEALTH health)
     {
      switch(health)
        {
         case FTS_VISUALIZATION_HEALTH_HEALTHY:
            return(clrLimeGreen);

         case FTS_VISUALIZATION_HEALTH_DEGRADED:
            return(clrGold);

         case FTS_VISUALIZATION_HEALTH_UNHEALTHY:
            return(clrTomato);

         default:
            return(clrSilver);
        }
     }

   //+------------------------------------------------------------------+
   //| Convert health classification to text.                          |
   //+------------------------------------------------------------------+
   string HealthText(
      const ENUM_FTS_VISUALIZATION_HEALTH health)
     {
      switch(health)
        {
         case FTS_VISUALIZATION_HEALTH_HEALTHY:
            return("HEALTHY");

         case FTS_VISUALIZATION_HEALTH_DEGRADED:
            return("DEGRADED");

         case FTS_VISUALIZATION_HEALTH_UNHEALTHY:
            return("UNHEALTHY");

         default:
            return("UNKNOWN");
        }
     }

   //+------------------------------------------------------------------+
   //| Convert market bias to dashboard text.                         |
   //+------------------------------------------------------------------+
   string MarketBiasText(
      const ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION bias)
     {
      if(bias==FTS_VISUALIZATION_ANALYSIS_BULLISH)
         return("BULLISH");

      if(bias==FTS_VISUALIZATION_ANALYSIS_BEARISH)
         return("BEARISH");

      if(bias==FTS_VISUALIZATION_ANALYSIS_NEUTRAL)
         return("NEUTRAL");

      return("WAITING");
     }

   //+------------------------------------------------------------------+
   //| Return dashboard color for market bias.                        |
   //+------------------------------------------------------------------+
   color MarketBiasColor(
      const ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION bias)
     {
      if(bias==FTS_VISUALIZATION_ANALYSIS_BULLISH)
         return(clrDodgerBlue);

      if(bias==FTS_VISUALIZATION_ANALYSIS_BEARISH)
         return(clrOrangeRed);

      if(bias==FTS_VISUALIZATION_ANALYSIS_NEUTRAL)
         return(clrSilver);

      return(clrGold);
     }

   //+------------------------------------------------------------------+
   //| Resolve institutional dashboard layout for the active chart.   |
   //+------------------------------------------------------------------+
   bool BuildDashboardLayout(string &error_message)
     {
      error_message="";

      SFTSVisualizationDashboardLayout layout;
      layout.Reset();

      const long chart_id=EffectiveChartId();

      ChartGetInteger(
         chart_id,
         CHART_WIDTH_IN_PIXELS,
         m_config.subwindow,
         layout.chart_width_pixels);

      ChartGetInteger(
         chart_id,
         CHART_HEIGHT_IN_PIXELS,
         m_config.subwindow,
         layout.chart_height_pixels);

      if(layout.chart_width_pixels<=0)
         layout.chart_width_pixels=
            m_config.dashboard_width+
            m_config.dashboard_x+
            20;

      if(layout.chart_height_pixels<=0)
         layout.chart_height_pixels=
            m_config.dashboard_height+
            m_config.dashboard_y+
            35;

      const int available_width=
         (int)MathMax(
            m_config.dashboard_min_width,
            layout.chart_width_pixels-
            m_config.dashboard_x-
            20);

      const int available_height=
         (int)MathMax(
            m_config.dashboard_min_height,
            layout.chart_height_pixels-
            m_config.dashboard_y-
            35);

      layout.panel_x=m_config.dashboard_x;
      layout.panel_y=m_config.dashboard_y;

      layout.panel_width=
         (int)MathMax(
            m_config.dashboard_min_width,
            MathMin(
               m_config.dashboard_max_width,
               MathMin(
                  m_config.dashboard_width,
                  available_width)));

      layout.panel_height=
         (int)MathMax(
            m_config.dashboard_min_height,
            MathMin(
               m_config.dashboard_max_height,
               MathMin(
                  m_config.dashboard_height,
                  available_height)));

      layout.compact_mode=true;

      const int effective_padding=
         (int)MathMax(
            6,
            MathMin(
               16,
               m_config.dashboard_padding));

      layout.content_x=
         layout.panel_x+
         effective_padding;

      layout.content_y=
         layout.panel_y+
         effective_padding;

      layout.content_width=
         layout.panel_width-
         effective_padding*2;

      layout.content_height=
         layout.panel_height-
         effective_padding*2;

      layout.header_x=layout.content_x;
      layout.header_y=layout.content_y;
      layout.header_width=layout.content_width;
      layout.header_height=
         FTS_VISUALIZATION_DASHBOARD_HEADER_HEIGHT;

      layout.column_count=
         FTS_VISUALIZATION_DASHBOARD_COLUMN_COUNT;

      layout.card_row_count=
         FTS_VISUALIZATION_DASHBOARD_CARD_ROW_COUNT;

      layout.card_gap_x=
         FTS_VISUALIZATION_DASHBOARD_CARD_GAP;

      layout.card_gap_y=
         FTS_VISUALIZATION_DASHBOARD_CARD_GAP;

      layout.card_inner_padding=
         FTS_VISUALIZATION_DASHBOARD_INNER_PADDING;

      layout.card_title_height=
         FTS_VISUALIZATION_DASHBOARD_CARD_TITLE_HEIGHT;

      layout.grid_x=layout.content_x;
      layout.grid_y=
         layout.header_y+
         layout.header_height+
         layout.card_gap_y;

      layout.footer_height=
         FTS_VISUALIZATION_DASHBOARD_FOOTER_HEIGHT;

      layout.footer_x=layout.content_x;
      layout.footer_width=layout.content_width;
      layout.footer_y=
         layout.content_y+
         layout.content_height-
         layout.footer_height;

      const int grid_bottom=
         layout.footer_y-
         layout.card_gap_y;

      layout.grid_width=layout.content_width;
      layout.grid_height=
         grid_bottom-
         layout.grid_y;

      layout.card_width=
         (layout.grid_width-
          layout.card_gap_x*
          (layout.column_count-1))/
         layout.column_count;

      layout.card_height=
         (layout.grid_height-
          layout.card_gap_y*
          (layout.card_row_count-1))/
         layout.card_row_count;

      const int card_body_height=
         layout.card_height-
         layout.card_inner_padding*2-
         layout.card_title_height;

      layout.card_line_height=
         (int)MathMax(
            m_dashboard_theme.body_font_size+2,
            card_body_height/
            FTS_VISUALIZATION_DASHBOARD_CARD_LINE_COUNT);

      layout.valid=true;

      string validation_error="";

      if(!layout.Validate(validation_error))
        {
         error_message=
            "Unable to build compact dashboard layout: "+
            validation_error;

         return(false);
        }

      m_dashboard_layout=layout;
      return(true);
     }

   int DashboardPanelX(const int column_index)
     {
      if(column_index<0 ||
         column_index>=m_dashboard_layout.column_count)
         return(m_dashboard_layout.grid_x);

      return(
         m_dashboard_layout.grid_x+
         column_index*
         (m_dashboard_layout.card_width+
          m_dashboard_layout.card_gap_x));
     }

   int DashboardPanelY(const int card_row_index)
     {
      if(card_row_index<0 ||
         card_row_index>=m_dashboard_layout.card_row_count)
         return(m_dashboard_layout.grid_y);

      return(
         m_dashboard_layout.grid_y+
         card_row_index*
         (m_dashboard_layout.card_height+
          m_dashboard_layout.card_gap_y));
     }

   int DashboardPanelWidth(const int column_index)
     {
      if(column_index<0 ||
         column_index>=m_dashboard_layout.column_count)
         return(0);

      if(column_index<
            m_dashboard_layout.column_count-1)
         return(m_dashboard_layout.card_width);

      const int final_x=
         DashboardPanelX(column_index);

      return(
         m_dashboard_layout.grid_x+
         m_dashboard_layout.grid_width-
         final_x);
     }

   int DashboardCardTitleX(const int column_index)
     {
      return(
         DashboardPanelX(column_index)+
         m_dashboard_layout.card_inner_padding);
     }

   int DashboardCardTitleY(const int card_row_index)
     {
      return(
         DashboardPanelY(card_row_index)+
         m_dashboard_layout.card_inner_padding);
     }

   int DashboardCardLineX(const int column_index)
     {
      return(DashboardCardTitleX(column_index));
     }

   int DashboardCardLineY(
      const int card_row_index,
      const int line_index)
     {
      const int bounded_line=
         (int)MathMax(
            0,
            MathMin(
               FTS_VISUALIZATION_DASHBOARD_CARD_LINE_COUNT-1,
               line_index));

      return(
         DashboardPanelY(card_row_index)+
         m_dashboard_layout.card_inner_padding+
         m_dashboard_layout.card_title_height+
         bounded_line*
         m_dashboard_layout.card_line_height);
     }

   int DashboardHeaderLeftX()
     {
      return(
         m_dashboard_layout.header_x+
         m_dashboard_layout.card_inner_padding);
     }

   int DashboardHeaderRightX()
     {
      return(
         m_dashboard_layout.header_x+
         m_dashboard_layout.header_width-
         m_dashboard_layout.card_inner_padding);
     }

   int DashboardHeaderTopY()
     {
      return(
         m_dashboard_layout.header_y+
         m_dashboard_layout.card_inner_padding);
     }

   int DashboardFooterLeftX()
     {
      return(
         m_dashboard_layout.footer_x+
         m_dashboard_layout.card_inner_padding);
     }

   int DashboardFooterRightX()
     {
      return(
         m_dashboard_layout.footer_x+
         m_dashboard_layout.footer_width-
         m_dashboard_layout.card_inner_padding);
     }

   int DashboardFooterTextY()
     {
      return(
         m_dashboard_layout.footer_y+
         (m_dashboard_layout.footer_height-
          m_dashboard_theme.body_font_size)/2-
         1);
     }

   bool IsDashboardRole(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role)
     {
      return(
         role==FTS_VISUALIZATION_OBJECT_DASHBOARD_BACKGROUND ||
         role==FTS_VISUALIZATION_OBJECT_DASHBOARD_TITLE ||
         role==FTS_VISUALIZATION_OBJECT_DASHBOARD_TEXT);
     }

   bool IsLegacyDashboardLogicalKey(
      const string logical_key)
     {
      return(
         StringFind(logical_key,"D3_")==0 ||
         logical_key=="DASHBOARD_PANEL" ||
         logical_key=="DASHBOARD_TITLE");
     }

   void ResetDashboardRendererState(
      const bool require_full_rebuild)
     {
      m_dashboard_layout.Reset();
      m_last_dashboard_evaluation_time=0;
      m_dashboard_refresh.Reset();
      m_dashboard_refresh.full_rebuild_required=require_full_rebuild;
     }

   bool ClearRegisteredDashboardObjects(
      string &error_message)
     {
      error_message="";

      for(int index=m_object_count-1;index>=0;index--)
        {
         if(!IsDashboardRole(m_objects[index].role))
            continue;

         string deletion_error="";

         if(!DeleteRecordAt(index,deletion_error))
           {
            error_message=
               "Unable to clear registered dashboard object: "+
               deletion_error;
            return(false);
           }
        }

      m_statistics.active_object_count=m_object_count;
      return(true);
     }

   bool ValidateCompactDashboardRegistry(
      string &error_message)
     {
      error_message="";

      if(!m_dashboard_refresh.framework_initialized)
         return(true);

      int box_count=0;
      int title_count=0;
      int text_count=0;

      for(int index=0;index<m_object_count;index++)
        {
         if(!IsDashboardRole(m_objects[index].role))
            continue;

         if(IsLegacyDashboardLogicalKey(
               m_objects[index].logical_key))
           {
            error_message=StringFormat(
               "Legacy dashboard object remains registered: role=%d key=%s.",
               (int)m_objects[index].role,
               m_objects[index].logical_key);
            return(false);
           }

         if(StringFind(
               m_objects[index].logical_key,
               "D4_")!=0)
           {
            error_message=StringFormat(
               "Unexpected compact-dashboard key is registered: %s.",
               m_objects[index].logical_key);
            return(false);
           }

         if(m_objects[index].role==
               FTS_VISUALIZATION_OBJECT_DASHBOARD_BACKGROUND)
            box_count++;
         else if(m_objects[index].role==
                    FTS_VISUALIZATION_OBJECT_DASHBOARD_TITLE)
            title_count++;
         else if(m_objects[index].role==
                    FTS_VISUALIZATION_OBJECT_DASHBOARD_TEXT)
            text_count++;
        }

      const int total_count=
         box_count+
         title_count+
         text_count;

      if(box_count!=
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_BOX_COUNT ||
         title_count!=
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_TITLE_COUNT ||
         text_count!=
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_TEXT_COUNT ||
         total_count!=
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_OBJECT_COUNT)
        {
         error_message=StringFormat(
            "Compact dashboard registry count mismatch: boxes=%d/%d titles=%d/%d text=%d/%d total=%d/%d.",
            box_count,
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_BOX_COUNT,
            title_count,
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_TITLE_COUNT,
            text_count,
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_TEXT_COUNT,
            total_count,
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_OBJECT_COUNT);
         return(false);
        }

      return(true);
     }

   bool PrepareDashboardFramework(
      string &error_message)
     {
      error_message="";

      if(!BuildDashboardLayout(error_message))
         return(false);

      const bool chart_size_changed=
         m_dashboard_refresh.last_chart_width!=
            m_dashboard_layout.chart_width_pixels ||
         m_dashboard_refresh.last_chart_height!=
            m_dashboard_layout.chart_height_pixels;

      const bool generation_changed=
         m_dashboard_refresh.framework_generation!=
            FTS_VISUALIZATION_DASHBOARD_FRAMEWORK_GENERATION;

      if(!m_dashboard_refresh.framework_initialized ||
         chart_size_changed ||
         generation_changed)
         m_dashboard_refresh.full_rebuild_required=true;

      m_dashboard_refresh.last_chart_width=
         m_dashboard_layout.chart_width_pixels;
      m_dashboard_refresh.last_chart_height=
         m_dashboard_layout.chart_height_pixels;

      return(true);
     }

   bool UpsertDashboardCell(
      const string logical_key,
      const string cell_text,
      const int x_distance,
      const int y_distance,
      const ENUM_ANCHOR_POINT anchor,
      const color cell_color,
      const int font_size,
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      string &error_message)
     {
      error_message="";

      const string object_name=BuildObjectName(role,logical_key);
      const long chart_id=EffectiveChartId();
      const bool exists=ObjectFind(chart_id,object_name)>=0;

      m_statistics.object_create_attempts++;

      if(!exists &&
         !ObjectCreate(chart_id,object_name,OBJ_LABEL,
            m_config.subwindow,0,0))
        {
         error_message=StringFormat(
            "Unable to create dashboard cell %s. Error=%d.",
            object_name,GetLastError());
         return(false);
        }

      if(!ObjectSetInteger(chart_id,object_name,OBJPROP_CORNER,
            m_config.dashboard_corner) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_ANCHOR,anchor) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_XDISTANCE,x_distance) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_YDISTANCE,y_distance) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_FONTSIZE,font_size) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_BACK,false) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_SELECTABLE,false) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_SELECTED,false) ||
         !ObjectSetString(chart_id,object_name,OBJPROP_FONT,m_config.font_name) ||
         !ObjectSetString(chart_id,object_name,OBJPROP_TEXT,cell_text))
        {
         error_message=StringFormat(
            "Unable to configure dashboard cell %s. Error=%d.",
            object_name,GetLastError());
         return(false);
        }

      string property_error="";
      if(!ApplyCommonProperties(
            object_name,cell_color,false,m_config.hidden_objects,
            false,property_error))
        {
         error_message=property_error;
         return(false);
        }

      if(!RegisterObject(
            object_name,logical_key,OBJ_LABEL,role,error_message))
         return(false);

      if(exists)
         m_statistics.objects_updated++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Entry-line color by direction and Risk state.           |
   //+------------------------------------------------------------------+
   color EntryPlanColor(
      SFTSVisualizationTradePlan &plan)
     {
      if(!plan.risk_approved)
         return(clrGold);

      return(
         plan.direction==
            FTS_VISUALIZATION_DIRECTION_BUY ?
         clrDodgerBlue :
         clrOrangeRed);
     }

   //+------------------------------------------------------------------+
   //| Return direction text.                                         |
   //+------------------------------------------------------------------+
   string TradeDirectionText(
      const ENUM_FTS_VISUALIZATION_TRADE_DIRECTION direction)
     {
      if(direction==FTS_VISUALIZATION_DIRECTION_BUY)
         return("BUY");

      if(direction==FTS_VISUALIZATION_DIRECTION_SELL)
         return("SELL");

      return("NONE");
     }

   //+------------------------------------------------------------------+
   //| Return symbol digits with safe fallback.                       |
   //+------------------------------------------------------------------+
   int ResolveDigits(
      const string symbol)
     {
      long digits=0;

      if(SymbolInfoInteger(
            symbol,
            SYMBOL_DIGITS,
            digits) &&
         digits>=0 &&
         digits<=10)
         return((int)digits);

      return(5);
     }

   //+------------------------------------------------------------------+
   //| Remove all objects belonging to current trade plan.            |
   //+------------------------------------------------------------------+
   bool IsTradePlanRole(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role)
     {
      return(
         role==FTS_VISUALIZATION_OBJECT_ENTRY_LINE ||
         role==FTS_VISUALIZATION_OBJECT_STOP_LOSS_LINE ||
         role==FTS_VISUALIZATION_OBJECT_TAKE_PROFIT_LINE ||
         role==FTS_VISUALIZATION_OBJECT_TRADE_LEVEL_LABEL ||
         role==FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL ||
         role==FTS_VISUALIZATION_OBJECT_SIGNAL_LABEL ||
         role==FTS_VISUALIZATION_OBJECT_RISK_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_REWARD_ZONE);
     }

   bool IsLegacyTradePlanObjectName(
      const string object_name)
     {
      if(StringFind(object_name,m_config.object_prefix)!=0)
         return(false);

      string normalized_name=object_name;
      StringToUpper(normalized_name);

      return(
         StringFind(normalized_name,"ACTIVE_ENTRY")>=0 ||
         StringFind(normalized_name,"ENTRY_LINE")>=0 ||
         StringFind(normalized_name,"STOP_LOSS")>=0 ||
         StringFind(normalized_name,"ACTIVE_STOP")>=0 ||
         StringFind(normalized_name,"ACTIVE_TP")>=0 ||
         StringFind(normalized_name,"TAKE_PROFIT")>=0 ||
         StringFind(normalized_name,"RISK_ZONE")>=0 ||
         StringFind(normalized_name,"REWARD_ZONE")>=0 ||
         StringFind(normalized_name,"TRADE_SUMMARY")>=0 ||
         StringFind(normalized_name,"TRADE_METRICS")>=0 ||
         StringFind(normalized_name,"R_MULTIPLE")>=0 ||
         StringFind(normalized_name,"ACTIVE_SIGNAL")>=0);
     }

   bool ClearRegisteredTradePlanObjects(
      string &error_message)
     {
      error_message="";

      for(int index=m_object_count-1;index>=0;index--)
        {
         if(!IsTradePlanRole(m_objects[index].role))
            continue;

         string deletion_error="";

         if(!DeleteRecordAt(index,deletion_error))
           {
            error_message=deletion_error;
            return(false);
           }
        }

      m_displayed_candidate_id=0;
      m_statistics.active_object_count=m_object_count;
      return(true);
     }

   bool CleanupLegacyTradePlanChartObjects(
      string &error_message)
     {
      error_message="";

      const long chart_id=EffectiveChartId();
      const int total=ObjectsTotal(chart_id,m_config.subwindow,-1);

      for(int index=total-1;index>=0;index--)
        {
         const string object_name=
            ObjectName(chart_id,index,m_config.subwindow,-1);

         if(!IsLegacyTradePlanObjectName(object_name))
            continue;

         const int registry_index=FindRecordByName(object_name);

         if(registry_index>=0 &&
            IsTradePlanRole(m_objects[registry_index].role))
            continue;

         ResetLastError();

         if(!DeleteChartObject(chart_id,object_name))
           {
            error_message=StringFormat(
               "Unable to delete legacy trade-plan object %s. Error=%d.",
               object_name,
               GetLastError());
            return(false);
           }

         if(registry_index>=0 &&
            !RemoveRecordAt(registry_index))
           {
            error_message="Unable to remove legacy trade-plan registry record.";
            return(false);
           }

        }

      m_statistics.active_object_count=m_object_count;
      return(true);
     }

   bool ClearTradePlanObjects(
      string &error_message)
     {
      error_message="";

      if(!ClearRegisteredTradePlanObjects(error_message))
         return(false);

      if(!CleanupLegacyTradePlanChartObjects(error_message))
         return(false);

      Redraw();
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return a normalized structure-marker label.                     |
   //+------------------------------------------------------------------+
   string StructureMarkerText(
      SFTSVisualizationStructureMarker &marker)
     {
      string normalized_label=
         marker.label;

      StringTrimLeft(normalized_label);
      StringTrimRight(normalized_label);
      StringToUpper(normalized_label);

      if(normalized_label=="SH" ||
         normalized_label=="SWING HIGH")
         return("SH");

      if(normalized_label=="SL" ||
         normalized_label=="SWING LOW")
         return("SL");

      if(normalized_label=="HH" ||
         normalized_label=="HIGHER HIGH")
         return("HH");

      if(normalized_label=="HL" ||
         normalized_label=="HIGHER LOW")
         return("HL");

      if(normalized_label=="LH" ||
         normalized_label=="LOWER HIGH")
         return("LH");

      if(normalized_label=="LL" ||
         normalized_label=="LOWER LOW")
         return("LL");

      if(normalized_label=="BOS" ||
         normalized_label=="BREAK OF STRUCTURE")
         return("BOS");

      if(normalized_label=="CHOCH" ||
         normalized_label=="CHANGE OF CHARACTER")
         return("CHOCH");

      if(StringLen(normalized_label)>0)
         return(normalized_label);

      switch(marker.structure_type)
        {
         case FTS_VISUALIZATION_STRUCTURE_SWING_HIGH:
            return("SH");

         case FTS_VISUALIZATION_STRUCTURE_SWING_LOW:
            return("SL");

         case FTS_VISUALIZATION_STRUCTURE_BOS:
            return("BOS");

         case FTS_VISUALIZATION_STRUCTURE_CHOCH:
            return("CHOCH");

         default:
            return("STRUCTURE");
        }
     }

   //+------------------------------------------------------------------+
   //| Return configured color for one structure marker.               |
   //+------------------------------------------------------------------+
   color StructureMarkerColor(
      SFTSVisualizationStructureMarker &marker)
     {
      const string marker_text=
         StructureMarkerText(marker);

      if(marker.structure_type==
            FTS_VISUALIZATION_STRUCTURE_BOS)
        {
         if(marker.direction==
               FTS_VISUALIZATION_ANALYSIS_BEARISH)
            return(m_config.bearish_bos_color);

         return(m_config.bullish_bos_color);
        }

      if(marker.structure_type==
            FTS_VISUALIZATION_STRUCTURE_CHOCH)
        {
         if(marker.direction==
               FTS_VISUALIZATION_ANALYSIS_BEARISH)
            return(m_config.bearish_choch_color);

         return(m_config.bullish_choch_color);
        }

      if(marker_text=="HH")
         return(m_config.higher_high_color);

      if(marker_text=="HL")
         return(m_config.higher_low_color);

      if(marker_text=="LH")
         return(m_config.lower_high_color);

      if(marker_text=="LL")
         return(m_config.lower_low_color);

      if(marker.structure_type==
            FTS_VISUALIZATION_STRUCTURE_SWING_HIGH)
         return(m_config.swing_high_color);

      if(marker.structure_type==
            FTS_VISUALIZATION_STRUCTURE_SWING_LOW)
         return(m_config.swing_low_color);

      if(marker.direction==
            FTS_VISUALIZATION_ANALYSIS_BULLISH)
         return(m_config.bullish_bos_color);

      if(marker.direction==
            FTS_VISUALIZATION_ANALYSIS_BEARISH)
         return(m_config.bearish_bos_color);

      return(clrSilver);
     }

   //+------------------------------------------------------------------+
   //| Return whether one normalized label is a raw swing label.       |
   //+------------------------------------------------------------------+
   bool IsRawSwingLabel(
      const string marker_text)
     {
      return(
         marker_text=="SH" ||
         marker_text=="SL");
     }

   //+------------------------------------------------------------------+
   //| Return whether one normalized label is a significant swing.     |
   //+------------------------------------------------------------------+
   bool IsSignificantSwingLabel(
      const string marker_text)
     {
      return(
         marker_text=="HH" ||
         marker_text=="HL" ||
         marker_text=="LH" ||
         marker_text=="LL");
     }

   //+------------------------------------------------------------------+
   //| Return whether a marker is a structure-break event.             |
   //+------------------------------------------------------------------+
   bool IsStructureBreakMarker(
      SFTSVisualizationStructureMarker &marker)
     {
      return(
         marker.structure_type==
            FTS_VISUALIZATION_STRUCTURE_BOS ||
         marker.structure_type==
            FTS_VISUALIZATION_STRUCTURE_CHOCH);
     }

   //+------------------------------------------------------------------+
   //| Return whether one structure marker is archived for display.    |
   //+------------------------------------------------------------------+
   bool IsArchivedStructureMarker(
      SFTSVisualizationStructureMarker &marker)
     {
      return(
         IsStructureBreakMarker(marker) &&
         marker.valid &&
         marker.confirmed &&
         marker.committed &&
         !marker.active);
     }

   //+------------------------------------------------------------------+
   //| Return whether one structure marker may participate in render.  |
   //+------------------------------------------------------------------+
   bool IsStructureMarkerDisplayable(
      SFTSVisualizationStructureMarker &marker)
     {
      if(!marker.valid)
         return(false);

      if(IsStructureBreakMarker(marker))
        {
         if(!marker.confirmed ||
            !marker.committed)
            return(false);

         if(marker.active)
            return(true);

         return(
            m_config.show_historical_structure &&
            IsArchivedStructureMarker(marker));
        }

      return(marker.active);
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle-aware structure color.                        |
   //+------------------------------------------------------------------+
   color StructureDisplayColor(
      SFTSVisualizationStructureMarker &marker)
     {
      const color configured_color=
         StructureMarkerColor(marker);

      if(!IsArchivedStructureMarker(marker))
         return(configured_color);

      return(
         ZoneDisplayColor(
            configured_color,
            m_config.archived_structure_opacity_percent));
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle-aware structure line width.                   |
   //+------------------------------------------------------------------+
   int StructureDisplayLineWidth(
      SFTSVisualizationStructureMarker &marker)
     {
      return(
         IsArchivedStructureMarker(marker) ?
         1 :
         2);
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle text without deriving analytical state.       |
   //+------------------------------------------------------------------+
   string StructureLifecycleText(
      SFTSVisualizationStructureMarker &marker)
     {
      if(IsArchivedStructureMarker(marker))
         return("ARCHIVED");

      if(marker.active)
         return("ACTIVE");

      return("INACTIVE");
     }

   //+------------------------------------------------------------------+
   //| Count active and valid structure markers in one snapshot.       |
   //+------------------------------------------------------------------+
   int ActiveStructureMarkerCount(
      SFTSVisualizationMarketAnalysis &analysis)
     {
      int active_count=0;

      for(int index=0;
          index<analysis.structure_marker_count;
          index++)
        {
         if(analysis.structure_markers[index].active &&
            analysis.structure_markers[index].valid)
            active_count++;
        }

      return(active_count);
     }

   //+------------------------------------------------------------------+
   //| Return whether one marker is inside the configured recent set.  |
   //|                                                                  |
   //| Marker arrays are not assumed to be sorted. The method counts    |
   //| active markers with a later event timestamp and keeps the newest |
   //| configured number deterministically.                             |
   //+------------------------------------------------------------------+
   bool ShouldRenderStructureMarker(
      const int marker_index,
      SFTSVisualizationMarketAnalysis &analysis)
     {
      if(marker_index<0 ||
         marker_index>=analysis.structure_marker_count)
         return(false);

      SFTSVisualizationStructureMarker marker=
         analysis.structure_markers[marker_index];

      if(!IsStructureMarkerDisplayable(marker))
         return(false);

      const string marker_text=
         StructureMarkerText(marker);

      const bool structure_break=
         IsStructureBreakMarker(marker);

      if(!structure_break &&
         IsRawSwingLabel(marker_text) &&
         !m_config.show_raw_swing_labels)
         return(false);

      if(!structure_break &&
         !IsRawSwingLabel(marker_text) &&
         !IsSignificantSwingLabel(marker_text))
         return(false);

      if(m_config.show_historical_structure)
         return(true);

      int newer_relevant_count=0;

      for(int index=0;
          index<analysis.structure_marker_count;
          index++)
        {
         if(index==marker_index)
            continue;

         SFTSVisualizationStructureMarker candidate=
            analysis.structure_markers[index];

         if(!IsStructureMarkerDisplayable(candidate))
            continue;

         const string candidate_text=
            StructureMarkerText(candidate);

         const bool candidate_break=
            IsStructureBreakMarker(candidate);

         if(structure_break!=candidate_break)
            continue;

         if(!candidate_break &&
            IsRawSwingLabel(candidate_text) &&
            !m_config.show_raw_swing_labels)
            continue;

         if(!candidate_break &&
            !IsRawSwingLabel(candidate_text) &&
            !IsSignificantSwingLabel(candidate_text))
            continue;

         if(candidate.event_time>marker.event_time ||
            (candidate.event_time==marker.event_time &&
             candidate.marker_id>marker.marker_id))
            newer_relevant_count++;
        }

      const int applicable_limit=
         structure_break ?
         m_config.recent_structure_break_limit :
         m_config.recent_structure_marker_limit;

      return(
         newer_relevant_count<
            applicable_limit);
     }

   //+------------------------------------------------------------------+
   //| Resolve authoritative start time for a BOS/CHOCH segment.      |
   //+------------------------------------------------------------------+
   datetime StructureSegmentStartTime(
      SFTSVisualizationStructureMarker &marker,
      const ENUM_TIMEFRAMES timeframe)
     {
      if(marker.segment_start_time>0 &&
         marker.segment_start_time<=marker.event_time)
         return(marker.segment_start_time);

      int period_seconds=PeriodSeconds(timeframe);

      if(period_seconds<=0)
         period_seconds=PeriodSeconds(PERIOD_CURRENT);

      if(period_seconds<=0)
         period_seconds=60;

      const int bounded_segment_bars=
         (int)MathMax(
            FTS_VISUALIZATION_MIN_STRUCTURE_BARS,
            MathMin(
               FTS_VISUALIZATION_MAX_STRUCTURE_BARS,
               m_config.structure_segment_bars));

      return(
         marker.event_time-
         (datetime)(period_seconds*bounded_segment_bars));
     }

   //+------------------------------------------------------------------+
   //| Resolve confirmed break time as finite segment end.             |
   //+------------------------------------------------------------------+
   datetime StructureSegmentEndTime(
      SFTSVisualizationStructureMarker &marker,
      const ENUM_TIMEFRAMES timeframe)
     {
      datetime start_time=
         StructureSegmentStartTime(marker,timeframe);

      if(marker.event_time>start_time)
         return(marker.event_time);

      int period_seconds=PeriodSeconds(timeframe);

      if(period_seconds<=0)
         period_seconds=60;

      return(start_time+(datetime)period_seconds);
     }

   //+------------------------------------------------------------------+
   //| Return midpoint time for the BOS/CHOCH label.                   |
   //+------------------------------------------------------------------+
   datetime StructureSegmentLabelTime(
      const datetime start_time,
      const datetime end_time)
     {
      if(start_time<=0 || end_time<=start_time)
         return(end_time);

      return(
         start_time+
         (datetime)((end_time-start_time)/2));
     }

   //+------------------------------------------------------------------+
   //| Return whether one Liquidity pool is equal-high/equal-low.      |
   //+------------------------------------------------------------------+
   bool IsEqualLiquidity(
      SFTSVisualizationLiquidityLevel &level)
     {
      return(
         level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_EQUAL_HIGH ||
         level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_EQUAL_LOW);
     }

   //+------------------------------------------------------------------+
   //| Return the authoritative visual expiration reference.          |
   //+------------------------------------------------------------------+
   bool IsLiquidityExpired(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      if(level.expiration_time<=0)
         return(false);

      return(
         level.expiration_time<=
            analysis.closed_bar_time);
     }

   //+------------------------------------------------------------------+
   //| Return whether one Liquidity pool is terminal and non-renderable.|
   //+------------------------------------------------------------------+
   bool IsTerminalLiquidityLevel(
      SFTSVisualizationLiquidityLevel &level)
     {
      return(
         level.consumed ||
         level.invalidated);
     }

   //+------------------------------------------------------------------+
   //| Return whether one Liquidity pool is historical.                |
   //+------------------------------------------------------------------+
   bool IsHistoricalLiquidityLevel(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      if(IsTerminalLiquidityLevel(level))
         return(false);

      return(
         !level.active &&
         !level.swept &&
         !IsLiquidityExpired(analysis,level));
     }

   //+------------------------------------------------------------------+
   //| Resolve the committed Liquidity lifecycle state.                |
   //+------------------------------------------------------------------+
   string LiquidityLifecycleText(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      if(level.invalidated)
         return("INVALIDATED");

      if(level.consumed)
         return("CONSUMED");

      if(level.swept)
         return("SWEPT");

      if(IsLiquidityExpired(analysis,level))
         return("EXPIRED");

      if(level.active)
         return("ACTIVE");

      return("HISTORICAL");
     }

   //+------------------------------------------------------------------+
   //| Return whether one pool is eligible for institutional display.  |
   //+------------------------------------------------------------------+
   bool IsLiquidityDisplayable(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      if(!level.valid ||
         !level.committed ||
         IsTerminalLiquidityLevel(level))
         return(false);

      if(level.swept)
         return(m_config.show_swept_liquidity);

      if(IsLiquidityExpired(analysis,level))
         return(m_config.show_expired_liquidity);

      if(level.active)
         return(true);

      return(m_config.show_historical_liquidity);
     }

   //+------------------------------------------------------------------+
   //| Select only the newest configured number of valid pools.       |
   //+------------------------------------------------------------------+
   bool ShouldRenderLiquidityLevel(
      const int level_index,
      SFTSVisualizationMarketAnalysis &analysis)
     {
      if(level_index<0 ||
         level_index>=analysis.liquidity_level_count)
         return(false);

      SFTSVisualizationLiquidityLevel level=
         analysis.liquidity_levels[level_index];

      if(!IsLiquidityDisplayable(
            analysis,
            level))
         return(false);

      if(m_config.show_historical_liquidity)
         return(true);

      int newer_pool_count=0;

      for(int index=0;
          index<analysis.liquidity_level_count;
          index++)
        {
         if(index==level_index)
            continue;

         SFTSVisualizationLiquidityLevel candidate=
            analysis.liquidity_levels[index];

         if(!IsLiquidityDisplayable(
               analysis,
               candidate))
            continue;

         if(candidate.detection_time>
               level.detection_time ||
            (candidate.detection_time==
               level.detection_time &&
             candidate.liquidity_id>
               level.liquidity_id))
            newer_pool_count++;
        }

      return(
         newer_pool_count<
            m_config.recent_liquidity_zone_limit);
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle-aware Liquidity display opacity.              |
   //+------------------------------------------------------------------+
   int LiquidityDisplayOpacity(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      if(level.swept)
         return(m_config.swept_liquidity_opacity_percent);

      if(IsLiquidityExpired(analysis,level))
         return(m_config.expired_liquidity_opacity_percent);

      if(IsHistoricalLiquidityLevel(analysis,level))
         return(m_config.historical_liquidity_opacity_percent);

      int opacity=m_config.liquidity_opacity_percent;

      if(IsEqualLiquidity(level))
         opacity=(int)MathMax(12,opacity-5);

      return(opacity);
     }

   //+------------------------------------------------------------------+
   //| Return configured institutional Liquidity display color.        |
   //+------------------------------------------------------------------+
   color LiquidityColor(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      color configured_color=
         level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_BUY_SIDE ||
         level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_EQUAL_HIGH ?
         m_config.liquidity_buy_side_color :
         m_config.liquidity_sell_side_color;

      if(level.swept)
         configured_color=clrDimGray;
      else if(IsLiquidityExpired(analysis,level))
         configured_color=clrSilver;

      return(
         ZoneDisplayColor(
            configured_color,
            LiquidityDisplayOpacity(analysis,level)));
     }

   //+------------------------------------------------------------------+
   //| Return concise institutional Liquidity label.                   |
   //+------------------------------------------------------------------+
   string LiquidityBaseLabelText(
      SFTSVisualizationLiquidityLevel &level)
     {
      if(level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_EQUAL_HIGH)
         return("EQH");

      if(level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_EQUAL_LOW)
         return("EQL");

      if(level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_BUY_SIDE)
         return("BUY-SIDE LIQUIDITY");

      return("SELL-SIDE LIQUIDITY");
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle-aware Liquidity label.                         |
   //+------------------------------------------------------------------+
   string LiquidityLabelText(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      string label=LiquidityBaseLabelText(level);
      const string lifecycle=LiquidityLifecycleText(analysis,level);

      if(lifecycle!="ACTIVE")
        {
         label+=" | ";
         label+=lifecycle;
        }

      return(label);
     }

   //+------------------------------------------------------------------+
   //| Resolve finite Liquidity-zone end time.                         |
   //+------------------------------------------------------------------+
   datetime LiquidityEndTime(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      if(level.expiration_time>
            level.detection_time)
         return(level.expiration_time);

      int seconds=
         PeriodSeconds(
            analysis.timeframe);

      if(seconds<=0)
         seconds=60;

      return(
         level.detection_time+
         (datetime)(
            seconds*
            m_config.liquidity_zone_extension_bars));
     }

   //+------------------------------------------------------------------+
   //| Resolve visual half-height without changing analysis semantics. |
   //+------------------------------------------------------------------+
   double LiquidityHalfHeight(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      double point=
         SymbolInfoDouble(
            analysis.symbol,
            SYMBOL_POINT);

      if(!MathIsValidNumber(point) ||
         point<=0.0)
         point=0.00001;

      double configured_points=
         (double)m_config.liquidity_zone_half_height_points;

      if(IsEqualLiquidity(level))
         configured_points*=
            (double)m_config.equal_liquidity_height_percent/
            100.0;

      return(
         MathMax(
            point,
            point*
            configured_points));
     }

   //+------------------------------------------------------------------+
   //| Resolve the visible label color independent of zone blending.   |
   //+------------------------------------------------------------------+
   color LiquidityLabelColor(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationLiquidityLevel &level)
     {
      if(level.swept)
         return(clrDimGray);

      if(IsLiquidityExpired(analysis,level) ||
         IsHistoricalLiquidityLevel(analysis,level))
         return(clrSilver);

      if(level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_BUY_SIDE ||
         level.liquidity_type==
            FTS_VISUALIZATION_LIQUIDITY_EQUAL_HIGH)
         return(
            m_config.liquidity_buy_side_color);

      return(
         m_config.liquidity_sell_side_color);
     }

   //+------------------------------------------------------------------+
   //| Return whether one Fair Value Gap is displayable.               |
   //+------------------------------------------------------------------+
   bool IsFairValueGapDisplayable(
      SFTSVisualizationFairValueGapZone &zone)
     {
      if(!zone.valid ||
         !zone.active ||
         zone.invalidated)
         return(false);

      if(zone.mitigated &&
         !m_config.show_mitigated_fair_value_gaps)
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Select only the newest configured number of valid FVGs.        |
   //+------------------------------------------------------------------+
   bool ShouldRenderFairValueGap(
      const int zone_index,
      SFTSVisualizationMarketAnalysis &analysis)
     {
      if(zone_index<0 ||
         zone_index>=analysis.fair_value_gap_count)
         return(false);

      SFTSVisualizationFairValueGapZone zone=
         analysis.fair_value_gaps[zone_index];

      if(!IsFairValueGapDisplayable(zone))
         return(false);

      if(m_config.show_historical_fair_value_gaps)
         return(true);

      int newer_zone_count=0;

      for(int index=0;
          index<analysis.fair_value_gap_count;
          index++)
        {
         if(index==zone_index)
            continue;

         SFTSVisualizationFairValueGapZone candidate=
            analysis.fair_value_gaps[index];

         if(!IsFairValueGapDisplayable(candidate))
            continue;

         if(candidate.start_time>zone.start_time ||
            (candidate.start_time==zone.start_time &&
             candidate.fvg_id>zone.fvg_id))
            newer_zone_count++;
        }

      return(
         newer_zone_count<
            m_config.recent_fair_value_gap_limit);
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle-aware Fair Value Gap display color.           |
   //+------------------------------------------------------------------+
   color FairValueGapColor(
      SFTSVisualizationFairValueGapZone &zone)
     {
      const color configured_color=
         zone.fvg_type==
            FTS_VISUALIZATION_FVG_BULLISH ?
         m_config.bullish_fvg_color :
         m_config.bearish_fvg_color;

      const int opacity=
         zone.mitigated ?
         m_config.mitigated_fair_value_gap_opacity_percent :
         m_config.fair_value_gap_opacity_percent;

      return(
         ZoneDisplayColor(
            configured_color,
            opacity));
     }

   //+------------------------------------------------------------------+
   //| Resolve concise institutional Fair Value Gap label.             |
   //+------------------------------------------------------------------+
   string FairValueGapLabelText(
      SFTSVisualizationFairValueGapZone &zone)
     {
      string label=
         zone.fvg_type==
            FTS_VISUALIZATION_FVG_BULLISH ?
         "BULLISH FVG" :
         "BEARISH FVG";

      if(zone.mitigated)
         label+=" | MITIGATED";

      if(StringLen(zone.label)>0)
        {
         label+=" | ";
         label+=zone.label;
        }

      return(label);
     }

   //+------------------------------------------------------------------+
   //| Resolve visible FVG label color without rectangle blending.     |
   //+------------------------------------------------------------------+
   color FairValueGapLabelColor(
      SFTSVisualizationFairValueGapZone &zone)
     {
      if(zone.mitigated)
         return(clrSilver);

      if(zone.fvg_type==
            FTS_VISUALIZATION_FVG_BULLISH)
         return(
            m_config.bullish_fvg_color);

      return(
         m_config.bearish_fvg_color);
     }

   //+------------------------------------------------------------------+
   //| Return whether one Order Block is displayable.                  |
   //+------------------------------------------------------------------+
   bool IsOrderBlockDisplayable(
      SFTSVisualizationOrderBlockZone &zone)
     {
      if(!zone.valid || !zone.committed)
         return(false);

      if(m_config.order_block_diagnostic_mode)
         return(true);

      if(!zone.active ||
         zone.invalidated ||
         zone.consumed)
         return(false);

      if(zone.mitigated &&
         !m_config.show_mitigated_order_blocks)
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Select only the newest configured number of valid blocks.      |
   //+------------------------------------------------------------------+
   bool ShouldRenderOrderBlock(
      const int zone_index,
      SFTSVisualizationMarketAnalysis &analysis)
     {
      if(zone_index<0 ||
         zone_index>=analysis.order_block_count)
         return(false);

      SFTSVisualizationOrderBlockZone zone=
         analysis.order_blocks[zone_index];

      if(!IsOrderBlockDisplayable(zone))
         return(false);

      if(m_config.show_historical_order_blocks)
         return(true);

      int newer_zone_count=0;

      for(int index=0;
          index<analysis.order_block_count;
          index++)
        {
         if(index==zone_index)
            continue;

         SFTSVisualizationOrderBlockZone candidate=
            analysis.order_blocks[index];

         if(!IsOrderBlockDisplayable(candidate))
            continue;

         if(candidate.start_time>zone.start_time ||
            (candidate.start_time==zone.start_time &&
             candidate.order_block_id>zone.order_block_id))
            newer_zone_count++;
        }

      return(
         newer_zone_count<
            m_config.recent_order_block_limit);
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle-aware Order Block display color.              |
   //+------------------------------------------------------------------+
   color OrderBlockColor(
      SFTSVisualizationOrderBlockZone &zone)
     {
      const color configured_color=
         zone.order_block_type==
            FTS_VISUALIZATION_ORDER_BLOCK_BULLISH ?
         m_config.bullish_order_block_color :
         m_config.bearish_order_block_color;

      color lifecycle_color=configured_color;
      int opacity=m_config.order_block_opacity_percent;

      if(zone.invalidated)
        {
         lifecycle_color=clrTomato;
         opacity=MathMax(12,m_config.mitigated_order_block_opacity_percent);
        }
      else if(zone.consumed)
        {
         lifecycle_color=clrDimGray;
         opacity=MathMax(10,m_config.mitigated_order_block_opacity_percent);
        }
      else if(zone.mitigated)
        {
         lifecycle_color=clrGold;
         opacity=m_config.mitigated_order_block_opacity_percent;
        }

      return(
         ZoneDisplayColor(
            lifecycle_color,
            opacity));
     }

   //+------------------------------------------------------------------+
   //| Resolve concise institutional Order Block label.                |
   //+------------------------------------------------------------------+
   string OrderBlockLabelText(
      SFTSVisualizationOrderBlockZone &zone)
     {
      string label=
         zone.order_block_type==
            FTS_VISUALIZATION_ORDER_BLOCK_BULLISH ?
         "BULLISH OB" :
         "BEARISH OB";

      if(zone.invalidated)
         label+=" | INVALIDATED";
      else if(zone.consumed)
         label+=" | CONSUMED";
      else if(zone.mitigated)
         label+=" | MITIGATED";
      else if(zone.active)
         label+=" | ACTIVE";

      if(m_config.order_block_diagnostic_mode &&
         StringLen(zone.label)>0)
        {
         label+=" | ";
         label+=zone.label;
        }

      return(label);
     }

   //+------------------------------------------------------------------+
   //| Resolve visible label color without rectangle blending.         |
   //+------------------------------------------------------------------+
   color OrderBlockLabelColor(
      SFTSVisualizationOrderBlockZone &zone)
     {
      if(zone.invalidated)
         return(clrTomato);

      if(zone.consumed)
         return(clrSilver);

      if(zone.mitigated)
         return(clrGold);

      if(zone.order_block_type==
            FTS_VISUALIZATION_ORDER_BLOCK_BULLISH)
         return(
            m_config.bullish_order_block_color);

      return(
         m_config.bearish_order_block_color);
     }

   //+------------------------------------------------------------------+
   //| Resolve the visual end time for a trade plan.                   |
   //+------------------------------------------------------------------+
   datetime TradePlanEndTime(
      SFTSVisualizationTradePlan &plan)
     {
      if(plan.expiration_time>
            plan.creation_time)
         return(plan.expiration_time);

      int period_seconds=
         PeriodSeconds(plan.timeframe);

      if(period_seconds<=0)
         period_seconds=
            PeriodSeconds(PERIOD_CURRENT);

      if(period_seconds<=0)
         period_seconds=60;

      return(
         plan.creation_time+
         (datetime)(
            period_seconds*
            m_config.trade_plan_extension_bars));
     }

   //+------------------------------------------------------------------+
   //| Resolve the furthest enabled target in the trade direction.     |
   //+------------------------------------------------------------------+
   bool FurthestEnabledTarget(
      SFTSVisualizationTradePlan &plan,
      double &target_price)
     {
      target_price=0.0;
      bool found=false;

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_TAKE_PROFITS;
          index++)
        {
         SFTSVisualizationTakeProfit target=
            plan.take_profits[index];

         if(!target.enabled ||
            !target.valid ||
            !MathIsValidNumber(target.target_price) ||
            target.target_price<=0.0)
            continue;

         if(!found)
           {
            target_price=
               target.target_price;

            found=true;
            continue;
           }

         if(plan.direction==
               FTS_VISUALIZATION_DIRECTION_BUY &&
            target.target_price>
               target_price)
            target_price=
               target.target_price;

         if(plan.direction==
               FTS_VISUALIZATION_DIRECTION_SELL &&
            target.target_price<
               target_price)
            target_price=
               target.target_price;
        }

      return(found);
     }

   bool IsAnalysisRole(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role)
     {
      return(
         role==FTS_VISUALIZATION_OBJECT_STRUCTURE_MARKER ||
         role==FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT ||
         role==FTS_VISUALIZATION_OBJECT_LIQUIDITY_LINE ||
         role==FTS_VISUALIZATION_OBJECT_LIQUIDITY_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_LIQUIDITY_LABEL ||
         role==FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_LABEL ||
         role==FTS_VISUALIZATION_OBJECT_FVG_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_FVG_LABEL);
     }

   bool KeyExistsInAnalysis(
      const string key,
      SFTSVisualizationMarketAnalysis &analysis)
     {
      for(int i=0;
          i<analysis.structure_marker_count;
          i++)
        {
         if(!ShouldRenderStructureMarker(
               i,
               analysis))
            continue;

         if(key==
            StringFormat(
               "STRUCTURE_%I64u",
               analysis.structure_markers[i].marker_id))
            return(true);
        }

      for(int i=0;
          i<analysis.liquidity_level_count;
          i++)
        {
         if(!ShouldRenderLiquidityLevel(
               i,
               analysis))
            continue;

         if(key==
            StringFormat(
               "LIQUIDITY_%I64u",
               analysis.liquidity_levels[i].liquidity_id))
            return(true);
        }

      for(int i=0;
          i<analysis.order_block_count;
          i++)
        {
         if(!ShouldRenderOrderBlock(
               i,
               analysis))
            continue;

         if(key==
            StringFormat(
               "ORDER_BLOCK_%I64u",
               analysis.order_blocks[i].order_block_id))
            return(true);
        }

      for(int i=0;
          i<analysis.fair_value_gap_count;
          i++)
        {
         if(!ShouldRenderFairValueGap(
               i,
               analysis))
            continue;

         if(key==
            StringFormat(
               "FVG_%I64u",
               analysis.fair_value_gaps[i].fvg_id))
            return(true);
        }

      return(false);
     }

   bool RemoveStaleAnalysisObjects(
      SFTSVisualizationMarketAnalysis &analysis,
      int &removed_count,
      string &error_message)
     {
      removed_count=0;
      error_message="";

      for(int index=m_object_count-1;index>=0;index--)
        {
         if(!IsAnalysisRole(m_objects[index].role))
            continue;

         if(KeyExistsInAnalysis(m_objects[index].logical_key,analysis))
            continue;

         string delete_error="";
         if(!DeleteRecordAt(index,delete_error))
           {
            error_message=delete_error;
            return(false);
           }

         removed_count++;
        }

      return(true);
     }

   bool IsPositionRole(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role)
     {
      return(
         role==FTS_VISUALIZATION_OBJECT_POSITION_ENTRY_MARKER ||
         role==FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LINE ||
         role==FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LABEL ||
         role==FTS_VISUALIZATION_OBJECT_POSITION_METRICS_LABEL ||
         role==FTS_VISUALIZATION_OBJECT_POSITION_PARTIAL_MARKER ||
         role==FTS_VISUALIZATION_OBJECT_POSITION_CLOSE_MARKER);
     }

   bool ClearPositionObjects(string &error_message)
     {
      error_message="";

      for(int index=m_object_count-1;index>=0;index--)
        {
         if(!IsPositionRole(m_objects[index].role))
            continue;

         string deletion_error="";
         if(!DeleteRecordAt(index,deletion_error))
           {
            error_message=deletion_error;
            return(false);
           }
        }

      m_displayed_position_id=0;
      m_displayed_lifecycle_id=0;
      m_last_position_update_time=0;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether one registered position object is still needed. |
   //+------------------------------------------------------------------+
   bool PositionObjectExpected(
      SFTSVisualizationObjectRecord &record,
      SFTSVisualizationPositionSnapshot &snapshot)
     {
      const string key=record.logical_key;

      if(record.role==
            FTS_VISUALIZATION_OBJECT_POSITION_ENTRY_MARKER)
         return(key=="EXECUTED_ENTRY");

      if(record.role==
            FTS_VISUALIZATION_OBJECT_POSITION_METRICS_LABEL)
         return(key=="POSITION_METRICS");

      if(record.role==
            FTS_VISUALIZATION_OBJECT_POSITION_CLOSE_MARKER)
         return(
            snapshot.closed &&
            key=="POSITION_CLOSE");

      if(record.role==
            FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LINE ||
         record.role==
            FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LABEL)
        {
         if(key=="ACTIVE_SL")
            return(snapshot.current_stop_loss>0.0);

         if(key=="ACTIVE_TP_1")
            return(snapshot.take_profit_1>0.0);

         if(key=="ACTIVE_TP_2")
            return(snapshot.take_profit_2>0.0);

         if(key=="ACTIVE_TP_3")
            return(snapshot.take_profit_3>0.0);

         if(key=="BREAK_EVEN")
            return(
               snapshot.break_even_active &&
               snapshot.current_stop_loss>0.0);

         if(key=="TRAILING_STOP")
            return(
               snapshot.trailing_stop_active &&
               snapshot.trailing_stop_price>0.0);

         return(false);
        }

      if(record.role==
            FTS_VISUALIZATION_OBJECT_POSITION_PARTIAL_MARKER)
        {
         for(int index=0;
             index<snapshot.partial_close_count;
             index++)
           {
            const string expected_key=
               StringFormat(
                  "PARTIAL_%I64u",
                  snapshot.partial_closes[index].event_id);

            if(key==expected_key)
               return(true);
           }

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Delete only position objects absent from current snapshot.      |
   //+------------------------------------------------------------------+
   bool PruneStalePositionObjects(
      SFTSVisualizationPositionSnapshot &snapshot,
      string &error_message)
     {
      error_message="";

      for(int index=m_object_count-1;
          index>=0;
          index--)
        {
         if(!IsPositionRole(m_objects[index].role))
            continue;

         if(PositionObjectExpected(
               m_objects[index],
               snapshot))
            continue;

         string deletion_error="";

         if(!DeleteRecordAt(
               index,
               deletion_error))
           {
            error_message=
               deletion_error;

            return(false);
           }

         m_statistics.stale_position_objects_deleted++;
        }

      return(true);
     }

   bool ValidatePositionSynchronization(
      SFTSVisualizationPositionSnapshot &snapshot,
      string &error_message)
     {
      error_message="";
      m_statistics.synchronization_validations++;

      if(m_displayed_position_id>0 &&
         snapshot.position_id!=m_displayed_position_id &&
         snapshot.update_time<=m_last_position_update_time)
        {
         error_message=
            "Older position snapshot cannot replace the displayed position.";
         return(RecordSynchronizationFailure(error_message));
        }

      if(snapshot.position_id==m_displayed_position_id &&
         (snapshot.lifecycle_id<m_displayed_lifecycle_id ||
          snapshot.update_time<m_last_position_update_time))
        {
         error_message="Stale position lifecycle snapshot rejected.";
         return(RecordSynchronizationFailure(error_message));
        }

      return(true);
     }

   datetime PositionDisplayEndTime(
      SFTSVisualizationPositionSnapshot &snapshot)
     {
      if(snapshot.closed && snapshot.close_time>snapshot.open_time)
         return(snapshot.close_time);

      int seconds=PeriodSeconds(snapshot.timeframe);
      if(seconds<=0)
         seconds=60;

      return(snapshot.update_time+
             (datetime)(seconds*m_config.trade_plan_extension_bars));
     }

   bool UpsertPositionLevel(
      const string logical_key,
      const datetime start_time,
      const datetime end_time,
      const double price,
      const string label_text,
      const color line_color,
      string &error_message)
     {
      error_message="";

      if(start_time<=0 || end_time<=start_time ||
         !MathIsValidNumber(price) || price<=0.0)
        {
         error_message="Position-level geometry is invalid.";
         return(false);
        }

      const string object_name=BuildObjectName(
         FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LINE,
         logical_key);

      const long chart_id=EffectiveChartId();
      const bool exists=ObjectFind(chart_id,object_name)>=0;

      if(!exists)
        {
         if(!ObjectCreate(chart_id,object_name,OBJ_TREND,
               m_config.subwindow,start_time,price,end_time,price))
           {
            error_message=StringFormat(
               "Unable to create position level %s. Error=%d.",
               object_name,GetLastError());
            return(false);
           }
        }
      else
        {
         if((ENUM_OBJECT)ObjectGetInteger(
               chart_id,object_name,OBJPROP_TYPE)!=OBJ_TREND ||
            !ObjectMove(chart_id,object_name,0,start_time,price) ||
            !ObjectMove(chart_id,object_name,1,end_time,price))
           {
            error_message=StringFormat(
               "Unable to update position level %s. Error=%d.",
               object_name,GetLastError());
            return(false);
           }
        }

      if(!ObjectSetInteger(chart_id,object_name,OBJPROP_STYLE,STYLE_SOLID) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_RAY_LEFT,false) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_RAY_RIGHT,false) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_COLOR,line_color) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_WIDTH,2))
        {
         error_message=StringFormat(
            "Unable to configure position level %s. Error=%d.",
            object_name,GetLastError());
         return(false);
        }

      string property_error="";
      if(!ApplyCommonProperties(
            object_name,line_color,m_config.selectable_objects,
            m_config.hidden_objects,false,property_error))
        {
         error_message=property_error;
         return(false);
        }

      if(!RegisterObject(
            object_name,logical_key,OBJ_TREND,
            FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LINE,
            error_message))
         return(false);

      return(
         UpsertChartText(
            FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LABEL,
            logical_key,end_time,price,label_text,line_color,
            ANCHOR_RIGHT,error_message));
     }

   bool UpsertPositionMarker(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key,
      const datetime event_time,
      const double event_price,
      const string marker_text,
      const color marker_color,
      const ENUM_ANCHOR_POINT anchor,
      string &error_message)
     {
      return(UpsertChartText(
         role,logical_key,event_time,event_price,marker_text,
         marker_color,anchor,error_message));
     }


   //+------------------------------------------------------------------+
   //| Reset chart-render synchronization state.                      |
   //| This state tracks rendered objects only; it owns no snapshot.   |
   //+------------------------------------------------------------------+
   void ResetMarketRendererSynchronization()
     {
      m_displayed_analysis_id=0;
      m_last_market_closed_bar_time=0;
      m_rendered_structure_fingerprint_count=0;
      m_rendered_liquidity_fingerprint_count=0;

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS;
          index++)
         m_rendered_structure_fingerprints[index]="";

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS;
          index++)
         m_rendered_liquidity_fingerprints[index]="";
     }


   //+------------------------------------------------------------------+
   //| Validate every available payload before any chart mutation.     |
   //|                                                                  |
   //| The Snapshot Coordinator owns construction and commit. The       |
   //| renderer receives one immutable context, validates its complete  |
   //| provenance, then performs presentation-only chart operations.    |
   //+------------------------------------------------------------------+
   bool ValidateCommittedRenderContextPayloads(
      const SFTSVisualizationRendererRequest &context,
      string &error_message)
     {
      error_message="";

      string context_error="";
      if(!context.Validate(context_error))
        {
         error_message=
            "Visualization render context is invalid: "+
            context_error;
         return(false);
        }

      SFTSVisualizationMarketAnalysis market_analysis=
         context.market_analysis;
      SFTSVisualizationPart6GContext part6g_context=
         context.part6g_context;
      SFTSVisualizationTradePlan trade_plan=
         context.trade_plan;
      SFTSVisualizationPositionSnapshot position_snapshot=
         context.position_snapshot;
      SFTSVisualizationRuntimeStatus runtime_status=
         context.runtime_status;

      if(context.market_analysis_available)
        {
         string validation_error="";
         if(!market_analysis.Validate(validation_error))
           {
            error_message=
               "Committed Market Analysis payload is invalid: "+
               validation_error;
            return(false);
           }

         if(market_analysis.symbol!=context.symbol ||
            market_analysis.timeframe!=context.timeframe ||
            market_analysis.closed_bar_time!=context.closed_bar_time)
           {
            error_message=
               "Committed Market Analysis provenance does not match render context.";
            return(false);
           }

         for(int index=0;
             index<market_analysis.structure_marker_count;
             index++)
           {
            SFTSVisualizationStructureMarker marker=
               market_analysis.structure_markers[index];

            if(marker.analysis_cycle_id>0 &&
               marker.analysis_cycle_id!=context.analysis_cycle_id)
              {
               error_message=
                  "Structure-marker analysis cycle does not match render context.";
               return(false);
              }

            if(marker.snapshot_generation>0 &&
               marker.snapshot_generation!=context.snapshot_generation)
              {
               error_message=
                  "Structure-marker generation does not match render context.";
               return(false);
              }
           }

         for(int index=0;
             index<market_analysis.liquidity_level_count;
             index++)
           {
            SFTSVisualizationLiquidityLevel level=
               market_analysis.liquidity_levels[index];

            if(level.analysis_cycle_id!=context.analysis_cycle_id ||
               level.snapshot_generation!=context.snapshot_generation)
              {
               error_message=
                  "Liquidity payload provenance does not match render context.";
               return(false);
              }
           }

         for(int index=0;
             index<market_analysis.order_block_count;
             index++)
           {
            SFTSVisualizationOrderBlockZone zone=
               market_analysis.order_blocks[index];

            if(zone.analysis_cycle_id!=context.analysis_cycle_id ||
               zone.snapshot_generation!=context.snapshot_generation)
              {
               error_message=
                  "Order Block payload provenance does not match render context.";
               return(false);
              }
           }

         for(int index=0;
             index<market_analysis.fair_value_gap_count;
             index++)
           {
            SFTSVisualizationFairValueGapZone zone=
               market_analysis.fair_value_gaps[index];

            if(zone.analysis_cycle_id!=context.analysis_cycle_id ||
               zone.snapshot_generation!=context.snapshot_generation)
              {
               error_message=
                  "Fair Value Gap payload provenance does not match render context.";
               return(false);
              }
           }
        }

      if(context.part6g_available)
        {
         string validation_error="";
         if(!part6g_context.Validate(validation_error))
           {
            error_message=
               "Committed Part 6G payload is invalid: "+
               validation_error;
            return(false);
           }

         if(part6g_context.symbol!=context.symbol ||
            part6g_context.timeframe!=context.timeframe ||
            part6g_context.analysis_cycle_id!=context.analysis_cycle_id ||
            part6g_context.snapshot_generation!=context.snapshot_generation ||
            part6g_context.closed_bar_time!=context.closed_bar_time)
           {
            error_message=
               "Committed Part 6G provenance does not match render context.";
            return(false);
           }
        }

      if(context.trade_plan_available)
        {
         string validation_error="";
         if(!trade_plan.Validate(validation_error))
           {
            error_message=
               "Committed Trade Plan payload is invalid: "+
               validation_error;
            return(false);
           }

         if(trade_plan.symbol!=context.symbol ||
            trade_plan.timeframe!=context.timeframe)
           {
            error_message=
               "Committed Trade Plan provenance does not match render context.";
            return(false);
           }
        }

      if(context.position_available)
        {
         string validation_error="";
         if(!position_snapshot.Validate(validation_error))
           {
            error_message=
               "Committed Position payload is invalid: "+
               validation_error;
            return(false);
           }

         if(position_snapshot.symbol!=context.symbol ||
            position_snapshot.timeframe!=context.timeframe)
           {
            error_message=
               "Committed Position provenance does not match render context.";
            return(false);
           }
        }

      if(context.dashboard_available)
        {
         string validation_error="";
         if(!runtime_status.Validate(validation_error))
           {
            error_message=
               "Committed Dashboard payload is invalid: "+
               validation_error;
            return(false);
           }

         if(runtime_status.symbol!=context.symbol ||
            runtime_status.timeframe!=context.timeframe)
           {
            error_message=
               "Committed Dashboard provenance does not match render context.";
            return(false);
           }
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSVisualizationEngine()
     {
      m_config.Reset();
      m_dashboard_theme.Reset();
      m_dashboard_layout.Reset();
      m_dashboard_refresh.Reset();

      ArrayFree(m_objects);
      m_statistics.Reset();

      m_state=
         FTS_VISUALIZATION_STATE_CREATED;

      m_next_object_id=1;
      m_next_dashboard_render_id=1;
      m_next_trade_plan_render_id=1;
      m_next_position_render_id=1;
      m_next_market_analysis_render_id=1;

      m_displayed_candidate_id=0;
      m_displayed_position_id=0;
      m_displayed_lifecycle_id=0;
      m_displayed_analysis_id=0;
      m_rendered_structure_fingerprint_count=0;
      m_rendered_liquidity_fingerprint_count=0;

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS;
          index++)
         m_rendered_structure_fingerprints[index]="";

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS;
          index++)
         m_rendered_liquidity_fingerprints[index]="";
      m_last_position_update_time=0;
      m_last_market_closed_bar_time=0;
      m_last_dashboard_evaluation_time=0;

      m_object_count=0;

      m_configured=false;
      m_initialized=false;
      m_running=false;
      m_operational=false;

      m_last_error="";
     }

   //+------------------------------------------------------------------+
   //| Configure Visualization Engine.                                |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSVisualizationConfig &configuration,
      string &error_message)
     {
      error_message="";

      m_statistics.configure_attempts++;

      if(m_initialized ||
         m_running)
        {
         error_message=
            "Visualization Engine cannot be reconfigured while active.";

         RecordFailure(error_message);

         return(false);
        }

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Visualization configuration is invalid: "+
            validation_error;

         RecordFailure(error_message);

         return(false);
        }

      m_config=configuration;
      m_dashboard_theme.Reset();
      ResetDashboardRendererState(true);

      string dashboard_theme_error="";
      if(!m_dashboard_theme.Validate(dashboard_theme_error))
        {
         error_message=dashboard_theme_error;
         return(false);
        }

      m_displayed_candidate_id=0;
      m_displayed_position_id=0;
      m_displayed_lifecycle_id=0;
      m_displayed_analysis_id=0;
      m_last_position_update_time=0;
      m_last_market_closed_bar_time=0;
      m_last_dashboard_evaluation_time=0;

      m_configured=true;
      m_state=
         FTS_VISUALIZATION_STATE_CONFIGURED;

      m_statistics.configuration_time=
         FTSVisualizationSafeCurrentTime();

      m_last_error="";
      m_statistics.last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize object registry.                                    |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message="";

      m_statistics.initialize_attempts++;

      if(!m_configured)
        {
         error_message=
            "Visualization Engine is not configured.";

         RecordFailure(error_message);

         return(false);
        }

      if(m_initialized)
         return(true);

      const long chart_id=
         EffectiveChartId();

      if(chart_id<=0)
        {
         error_message=
            "Visualization Engine could not resolve a valid chart ID.";

         RecordFailure(error_message);

         return(false);
        }

      const int window_total=
         (int)ChartGetInteger(
            chart_id,
            CHART_WINDOWS_TOTAL);

      if(m_config.subwindow>=window_total)
        {
         error_message=
            "Visualization subwindow does not exist on the chart.";

         RecordFailure(error_message);

         return(false);
        }

      ArrayFree(m_objects);
      m_object_count=0;
      m_next_object_id=1;
      m_next_dashboard_render_id=1;
      m_next_trade_plan_render_id=1;
      m_next_position_render_id=1;
      m_next_market_analysis_render_id=1;

      m_displayed_candidate_id=0;
      m_displayed_position_id=0;
      m_displayed_lifecycle_id=0;
      m_last_position_update_time=0;

      ResetMarketRendererSynchronization();
      ResetDashboardRendererState(true);

      m_initialized=true;
      m_running=false;
      m_operational=false;
      m_dashboard_refresh.full_rebuild_required=true;

      m_state=
         FTS_VISUALIZATION_STATE_INITIALIZED;

      m_statistics.initialization_time=
         FTSVisualizationSafeCurrentTime();

      m_last_error="";
      m_statistics.last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start visualization runtime.                                   |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message="";

      m_statistics.start_attempts++;

      if(!m_initialized)
        {
         error_message=
            "Visualization Engine is not initialized.";

         RecordFailure(error_message);

         return(false);
        }

      if(m_running)
         return(true);

      m_running=true;
      m_operational=true;

      m_dashboard_refresh.full_rebuild_required=true;

      m_state=
         FTS_VISUALIZATION_STATE_RUNNING;

      m_statistics.start_time=
         FTSVisualizationSafeCurrentTime();

      m_last_error="";
      m_statistics.last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Render one committed visualization context.                     |
   //|                                                                  |
   //| This is the sole public analytical rendering entry point.       |
   //| Existing specialized renderers remain unchanged internally and  |
   //| are dispatched only after the complete context is validated.     |
   //+------------------------------------------------------------------+
   bool Render(
      const SFTSVisualizationRendererRequest &context,
      SFTSVisualizationRenderResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_running || !m_operational)
        {
         error_message="Visualization Engine is not running.";
         result.error_message=error_message;
         return(false);
        }

      string context_error="";
      if(!ValidateCommittedRenderContextPayloads(
            context,
            context_error))
        {
         error_message=context_error;
         result.error_message=error_message;
         return(false);
        }

      const long chart_id=EffectiveChartId();
      const string chart_symbol=ChartSymbol(chart_id);
      const ENUM_TIMEFRAMES chart_timeframe=
         (ENUM_TIMEFRAMES)ChartPeriod(chart_id);

      if(chart_symbol!=context.symbol ||
         chart_timeframe!=context.timeframe)
        {
         error_message=StringFormat(
            "Visualization context/chart mismatch: context=%s/%s chart=%s/%s.",
            context.symbol,
            EnumToString(context.timeframe),
            chart_symbol,
            EnumToString(chart_timeframe));
         result.error_message=error_message;
         return(false);
        }

      result.context_id=context.context_id;
      result.analysis_cycle_id=context.analysis_cycle_id;
      result.snapshot_generation=context.snapshot_generation;
      result.render_time=FTSVisualizationSafeCurrentTime();

      // Transaction-local copies adapt the immutable public context to
      // existing private render helpers. They are never retained.
      SFTSVisualizationMarketAnalysis market_analysis=
         context.market_analysis;
      SFTSVisualizationPart6GContext part6g_context=
         context.part6g_context;
      SFTSVisualizationTradePlan trade_plan=
         context.trade_plan;
      SFTSVisualizationPositionSnapshot position_snapshot=
         context.position_snapshot;
      SFTSVisualizationRuntimeStatus runtime_status=
         context.runtime_status;

      string operation_error="";

      if(context.clear_market_analysis)
        {
         if(!ClearMarketAnalysis(operation_error))
           {
            error_message=
               "Unable to clear Market Analysis visualization: "+
               operation_error;
            result.error_message=error_message;
            return(false);
           }

         result.market_analysis_cleared=true;
        }

      if(context.market_analysis_available)
        {
         if(market_analysis.symbol!=context.symbol ||
            market_analysis.timeframe!=context.timeframe ||
            market_analysis.closed_bar_time!=context.closed_bar_time)
           {
            error_message=
               "Market Analysis payload provenance does not match render context.";
            result.error_message=error_message;
            return(false);
           }

         if(!RenderMarketAnalysis(
               market_analysis,
               result.market_analysis_result,
               operation_error))
           {
            error_message=
               "Market Analysis render failed: "+operation_error;
            result.error_message=error_message;
            return(false);
           }

         result.market_analysis_processed=true;
        }

      if(context.part6g_available)
        {
         if(part6g_context.symbol!=context.symbol ||
            part6g_context.timeframe!=context.timeframe ||
            part6g_context.analysis_cycle_id!=context.analysis_cycle_id ||
            part6g_context.snapshot_generation!=context.snapshot_generation ||
            part6g_context.closed_bar_time!=context.closed_bar_time)
           {
            error_message=
               "Part 6G payload provenance does not match render context.";
            result.error_message=error_message;
            return(false);
           }

         if(!RenderPart6GContext(
               part6g_context,
               result.part6g_result,
               operation_error))
           {
            error_message=
               "Part 6G render failed: "+operation_error;
            result.error_message=error_message;
            return(false);
           }

         result.part6g_processed=true;
        }

      if(context.clear_trade_plan)
        {
         if(!ClearTradePlan(operation_error))
           {
            error_message=
               "Unable to clear Trade Plan visualization: "+
               operation_error;
            result.error_message=error_message;
            return(false);
           }

         result.trade_plan_cleared=true;
        }

      if(context.trade_plan_available)
        {
         if(trade_plan.symbol!=context.symbol ||
            trade_plan.timeframe!=context.timeframe)
           {
            error_message=
               "Trade Plan payload provenance does not match render context.";
            result.error_message=error_message;
            return(false);
           }

         if(!RenderTradePlan(
               trade_plan,
               result.trade_plan_result,
               operation_error))
           {
            error_message=
               "Trade Plan render failed: "+operation_error;
            result.error_message=error_message;
            return(false);
           }

         result.trade_plan_processed=true;
        }

      if(context.position_available)
        {
         if(position_snapshot.symbol!=context.symbol ||
            position_snapshot.timeframe!=context.timeframe)
           {
            error_message=
               "Position payload provenance does not match render context.";
            result.error_message=error_message;
            return(false);
           }

         if(!RenderPositionLifecycle(
               position_snapshot,
               result.position_result,
               operation_error))
           {
            error_message=
               "Position lifecycle render failed: "+operation_error;
            result.error_message=error_message;
            return(false);
           }

         result.position_processed=true;
        }

      if(context.dashboard_available)
        {
         if(runtime_status.symbol!=context.symbol ||
            runtime_status.timeframe!=context.timeframe)
           {
            error_message=
               "Dashboard payload provenance does not match render context.";
            result.error_message=error_message;
            return(false);
           }

         if(!RenderRuntimeDashboard(
               runtime_status,
               result.dashboard_result,
               operation_error))
           {
            error_message=
               "Runtime Dashboard render failed: "+operation_error;
            result.error_message=error_message;
            return(false);
           }

         result.dashboard_processed=true;
        }

      result.completed=true;
      result.successful=true;
      result.valid=true;
      result.message=StringFormat(
         "Committed visualization context rendered | context=%I64u | cycle=%I64u | generation=%I64u.",
         context.context_id,
         context.analysis_cycle_id,
         context.snapshot_generation);
      result.error_message="";

      return(true);
     }

private:
   //+------------------------------------------------------------------+
   //| Create or update a screen label.                               |
   //+------------------------------------------------------------------+
   bool UpsertLabel(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key,
      const string text,
      const int x_distance,
      const int y_distance,
      const color text_color,
      const ENUM_BASE_CORNER corner,
      const ENUM_ANCHOR_POINT anchor,
      string &error_message)
     {
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message=
            "Visualization Engine is not running.";

         return(false);
        }

      if(role==FTS_VISUALIZATION_OBJECT_NONE ||
         StringLen(logical_key)==0)
        {
         error_message=
            "Visualization label identity is invalid.";

         return(false);
        }

      const string object_name=
         BuildObjectName(
            role,
            logical_key);

      const long chart_id=
         EffectiveChartId();

      m_statistics.object_create_attempts++;

      const bool exists=
         ObjectFind(
            chart_id,
            object_name)>=0;

      if(!exists)
        {
         ResetLastError();

         if(!ObjectCreate(
               chart_id,
               object_name,
               OBJ_LABEL,
               m_config.subwindow,
               0,
               0))
           {
            error_message=
               StringFormat(
                  "Unable to create label %s. Error=%d.",
                  object_name,
                  GetLastError());

            RecordFailure(error_message);

            return(false);
           }
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_CORNER,
            corner) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_ANCHOR,
            anchor) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_XDISTANCE,
            x_distance) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_YDISTANCE,
            y_distance) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_FONTSIZE,
            m_config.font_size) ||
         !ObjectSetString(
            chart_id,
            object_name,
            OBJPROP_FONT,
            m_config.font_name) ||
         !ObjectSetString(
            chart_id,
            object_name,
            OBJPROP_TEXT,
            text))
        {
         error_message=
            StringFormat(
               "Unable to configure label %s. Error=%d.",
               object_name,
               GetLastError());

         RecordFailure(error_message);

         return(false);
        }

      string property_error="";

      if(!ApplyCommonProperties(
            object_name,
            text_color,
            m_config.selectable_objects,
            m_config.hidden_objects,
            m_config.background_objects,
            property_error))
        {
         error_message=property_error;

         RecordFailure(error_message);

         return(false);
        }

      if(!RegisterObject(
            object_name,
            logical_key,
            OBJ_LABEL,
            role,
            error_message))
        {
         RecordFailure(error_message);

         return(false);
        }

      if(exists)
         m_statistics.objects_updated++;

      m_statistics.latest_render_time=
         FTSVisualizationSafeCurrentTime();

      Redraw();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Create or update horizontal price line.                        |
   //+------------------------------------------------------------------+
   bool UpsertHorizontalLine(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key,
      const double price,
      const color line_color,
      const ENUM_LINE_STYLE line_style,
      const int line_width,
      const string tooltip,
      string &error_message)
     {
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message=
            "Visualization Engine is not running.";

         return(false);
        }

      if(!MathIsValidNumber(price) ||
         price<=0.0)
        {
         error_message=
            "Visualization horizontal-line price is invalid.";

         return(false);
        }

      const string object_name=
         BuildObjectName(
            role,
            logical_key);

      const long chart_id=
         EffectiveChartId();

      m_statistics.object_create_attempts++;

      const bool exists=
         ObjectFind(
            chart_id,
            object_name)>=0;

      if(!exists)
        {
         ResetLastError();

         if(!ObjectCreate(
               chart_id,
               object_name,
               OBJ_HLINE,
               m_config.subwindow,
               0,
               price))
           {
            error_message=
               StringFormat(
                  "Unable to create horizontal line %s. Error=%d.",
                  object_name,
                  GetLastError());

            RecordFailure(error_message);

            return(false);
           }
        }

      if(!ObjectSetDouble(
            chart_id,
            object_name,
            OBJPROP_PRICE,
            price) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_STYLE,
            line_style) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_WIDTH,
            line_width>0 ?
               line_width :
               m_config.default_line_width) ||
         !ObjectSetString(
            chart_id,
            object_name,
            OBJPROP_TOOLTIP,
            tooltip))
        {
         error_message=
            StringFormat(
               "Unable to configure horizontal line %s. Error=%d.",
               object_name,
               GetLastError());

         RecordFailure(error_message);

         return(false);
        }

      string property_error="";

      if(!ApplyCommonProperties(
            object_name,
            line_color,
            m_config.selectable_objects,
            m_config.hidden_objects,
            m_config.background_objects,
            property_error))
        {
         error_message=property_error;

         RecordFailure(error_message);

         return(false);
        }

      if(!RegisterObject(
            object_name,
            logical_key,
            OBJ_HLINE,
            role,
            error_message))
        {
         RecordFailure(error_message);

         return(false);
        }

      if(exists)
         m_statistics.objects_updated++;

      m_statistics.latest_render_time=
         FTSVisualizationSafeCurrentTime();

      Redraw();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether a chart-object name belongs to legacy structure. |
   //+------------------------------------------------------------------+
   bool IsLegacyStructureObjectName(
      const string object_name)
     {
      if(StringFind(
            object_name,
            m_config.object_prefix)!=0)
         return(false);

      string normalized_name=
         object_name;

      StringToUpper(
         normalized_name);

      return(
         StringFind(normalized_name,"STRUCTURE")>=0 ||
         StringFind(normalized_name,"SWING")>=0 ||
         StringFind(normalized_name,"BOS")>=0 ||
         StringFind(normalized_name,"CHOCH")>=0 ||
         StringFind(normalized_name,"BREAK_OF_STRUCTURE")>=0 ||
         StringFind(normalized_name,"CHANGE_OF_CHARACTER")>=0 ||
         StringFind(normalized_name,"ZIGZAG")>=0 ||
         StringFind(normalized_name,"CONNECTOR")>=0);
     }

   //+------------------------------------------------------------------+
   //| Delete all registry-owned structure objects before rebuilding.  |
   //+------------------------------------------------------------------+
   bool ClearRegisteredStructureObjects(
      string &error_message)
     {
      error_message="";

      for(int index=m_object_count-1;
          index>=0;
          index--)
        {
         const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role=
            m_objects[index].role;

         if(role!=FTS_VISUALIZATION_OBJECT_STRUCTURE_MARKER &&
            role!=FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT)
            continue;

         const string object_name=
            m_objects[index].object_name;

         ResetLastError();

         if(ObjectFind(
               EffectiveChartId(),
               object_name)>=0 &&
            !DeleteChartObject(
               EffectiveChartId(),
               object_name))
           {
            error_message=
               StringFormat(
                  "Unable to delete registered structure object %s. Error=%d.",
                  object_name,
                  GetLastError());

            return(false);
           }

         if(!RemoveRecordAt(
               index))
           {
            error_message=
               StringFormat(
                  "Unable to remove structure registry record %d.",
                  index);

            return(false);
           }

        }

      m_statistics.active_object_count=
         m_object_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Delete orphaned legacy dashed/dotted structure trend objects.   |
   //+------------------------------------------------------------------+
   bool CleanupLegacyStructureChartObjects(
      string &error_message)
     {
      error_message="";

      const long chart_id=
         EffectiveChartId();

      const int object_total=
         ObjectsTotal(
            chart_id,
            m_config.subwindow,
            -1);

      for(int index=object_total-1;
          index>=0;
          index--)
        {
         const string object_name=
            ObjectName(
               chart_id,
               index,
               m_config.subwindow,
               -1);

         if(!IsLegacyStructureObjectName(
               object_name))
            continue;

         const int registry_index=
            FindRecordByName(
               object_name);

         if(registry_index>=0)
           {
            const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role=
               m_objects[registry_index].role;

            if(role==
                  FTS_VISUALIZATION_OBJECT_STRUCTURE_MARKER ||
               role==
                  FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT)
               continue;
           }

         const ENUM_OBJECT object_type=
            (ENUM_OBJECT)ObjectGetInteger(
               chart_id,
               object_name,
               OBJPROP_TYPE);

         bool delete_object=
            object_type==OBJ_TREND ||
            object_type==OBJ_TRENDBYANGLE ||
            object_type==OBJ_HLINE ||
            object_type==OBJ_CHANNEL ||
            object_type==OBJ_STDDEVCHANNEL;

         if(!delete_object)
            continue;

         ResetLastError();

         if(!DeleteChartObject(
               chart_id,
               object_name))
           {
            error_message=
               StringFormat(
                  "Unable to delete legacy structure object %s. Error=%d.",
                  object_name,
                  GetLastError());

            return(false);
           }

         if(registry_index>=0 &&
            !RemoveRecordAt(
               registry_index))
           {
            error_message=
               StringFormat(
                  "Unable to remove legacy structure registry record %d.",
                  registry_index);

            return(false);
           }

        }

      m_statistics.active_object_count=
         m_object_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Rebuild structure ownership from a clean chart state.           |
   //+------------------------------------------------------------------+
   bool PrepareStructureRenderer(
      string &error_message)
     {
      error_message="";

      // Phase 20C: preserve registered structure objects and update them
      // in place. FinalizeObjectRegistry() retires stale records after
      // the render transaction. Only obsolete legacy connectors are
      // removed here, eliminating delete/recreate flicker.
      if(!CleanupLegacyStructureChartObjects(
            error_message))
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Create or update a finite solid horizontal structure segment.   |
   //+------------------------------------------------------------------+
   bool UpsertStructureSegment(
      const string logical_key,
      const datetime start_time,
      const datetime end_time,
      const double price,
      const color line_color,
      const int line_width,
      const string tooltip,
      string &error_message)
     {
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message=
            "Visualization Engine is not running.";

         return(false);
        }

      if(StringLen(logical_key)==0 ||
         start_time<=0 ||
         end_time<=start_time ||
         !MathIsValidNumber(price) ||
         price<=0.0)
        {
         error_message=
            "Visualization structure-segment geometry is invalid.";

         return(false);
        }

      const string object_name=
         BuildObjectName(
            FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT,
            logical_key);

      const long chart_id=
         EffectiveChartId();

      m_statistics.object_create_attempts++;

      const bool exists=
         ObjectFind(
            chart_id,
            object_name)>=0;

      if(!exists)
        {
         ResetLastError();

         if(!ObjectCreate(
               chart_id,
               object_name,
               OBJ_TREND,
               m_config.subwindow,
               start_time,
               price,
               end_time,
               price))
           {
            error_message=
               StringFormat(
                  "Unable to create structure segment %s. Error=%d.",
                  object_name,
                  GetLastError());

            RecordFailure(error_message);

            return(false);
           }

        }
      else
        {
         if(!ObjectMove(
               chart_id,
               object_name,
               0,
               start_time,
               price) ||
            !ObjectMove(
               chart_id,
               object_name,
               1,
               end_time,
               price))
           {
            error_message=
               StringFormat(
                  "Unable to move structure segment %s. Error=%d.",
                  object_name,
                  GetLastError());

            RecordFailure(error_message);

            return(false);
           }
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_RAY_LEFT,
            false) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_RAY_RIGHT,
            false) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_STYLE,
            STYLE_SOLID) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_COLOR,
            line_color) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_WIDTH,
            line_width>0 ?
               line_width :
               m_config.default_line_width) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_ZORDER,
            VisualizationZOrder(
               FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT)) ||
         !ObjectSetString(
            chart_id,
            object_name,
            OBJPROP_TOOLTIP,
            tooltip))
        {
         error_message=
            StringFormat(
               "Unable to configure structure segment %s. Error=%d.",
               object_name,
               GetLastError());

         RecordFailure(error_message);

         return(false);
        }

      string property_error="";

      if(!ApplyCommonProperties(
            object_name,
            line_color,
            m_config.selectable_objects,
            m_config.hidden_objects,
            false,
            property_error))
        {
         error_message=property_error;

         RecordFailure(error_message);

         return(false);
        }

      if((ENUM_LINE_STYLE)ObjectGetInteger(
            chart_id,
            object_name,
            OBJPROP_STYLE)!=STYLE_SOLID ||
         (bool)ObjectGetInteger(
            chart_id,
            object_name,
            OBJPROP_RAY_LEFT) ||
         (bool)ObjectGetInteger(
            chart_id,
            object_name,
            OBJPROP_RAY_RIGHT))
        {
         error_message=
            StringFormat(
               "Structure segment %s failed solid finite-line validation.",
               object_name);

         RecordFailure(error_message);

         return(false);
        }

      if(!RegisterObject(
            object_name,
            logical_key,
            OBJ_TREND,
            FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT,
            error_message))
        {
         RecordFailure(error_message);

         return(false);
        }

      if(exists)
         m_statistics.objects_updated++;

      m_statistics.latest_render_time=
         FTSVisualizationSafeCurrentTime();

      Redraw();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Create or update chart text anchored to time and price.        |
   //+------------------------------------------------------------------+
   bool UpsertChartText(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key,
      const datetime anchor_time,
      const double anchor_price,
      const string text,
      const color text_color,
      const ENUM_ANCHOR_POINT anchor,
      string &error_message)
     {
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message=
            "Visualization Engine is not running.";

         return(false);
        }

      if(anchor_time<=0 ||
         !MathIsValidNumber(anchor_price) ||
         anchor_price<=0.0)
        {
         error_message=
            "Visualization chart-text anchor is invalid.";

         return(false);
        }

      const string object_name=
         BuildObjectName(
            role,
            logical_key);

      const long chart_id=
         EffectiveChartId();

      m_statistics.object_create_attempts++;

      const bool exists=
         ObjectFind(
            chart_id,
            object_name)>=0;

      if(!exists)
        {
         ResetLastError();

         if(!ObjectCreate(
               chart_id,
               object_name,
               OBJ_TEXT,
               m_config.subwindow,
               anchor_time,
               anchor_price))
           {
            error_message=
               StringFormat(
                  "Unable to create chart text %s. Error=%d.",
                  object_name,
                  GetLastError());

            RecordFailure(error_message);

            return(false);
           }
        }
      else
        {
         if(!ObjectMove(
               chart_id,
               object_name,
               0,
               anchor_time,
               anchor_price))
           {
            error_message=
               StringFormat(
                  "Unable to move chart text %s. Error=%d.",
                  object_name,
                  GetLastError());

            RecordFailure(error_message);

            return(false);
           }
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_ANCHOR,
            anchor) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_FONTSIZE,
            m_config.font_size) ||
         !ObjectSetString(
            chart_id,
            object_name,
            OBJPROP_FONT,
            m_config.font_name) ||
         !ObjectSetString(
            chart_id,
            object_name,
            OBJPROP_TEXT,
            text))
        {
         error_message=
            StringFormat(
               "Unable to configure chart text %s. Error=%d.",
               object_name,
               GetLastError());

         RecordFailure(error_message);

         return(false);
        }

      string property_error="";

      if(!ApplyCommonProperties(
            object_name,
            text_color,
            m_config.selectable_objects,
            m_config.hidden_objects,
            m_config.background_objects,
            property_error))
        {
         error_message=property_error;

         RecordFailure(error_message);

         return(false);
        }

      if(!RegisterObject(
            object_name,
            logical_key,
            OBJ_TEXT,
            role,
            error_message))
        {
         RecordFailure(error_message);

         return(false);
        }

      if(exists)
         m_statistics.objects_updated++;

      m_statistics.latest_render_time=
         FTSVisualizationSafeCurrentTime();

      Redraw();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Create or update rectangular chart zone.                       |
   //+------------------------------------------------------------------+
   bool UpsertRectangle(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key,
      const datetime time1,
      const double price1,
      const datetime time2,
      const double price2,
      const color zone_color,
      const bool fill,
      const int line_width,
      string &error_message)
     {
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message=
            "Visualization Engine is not running.";

         return(false);
        }

      if(time1<=0 ||
         time2<=0 ||
         time1==time2 ||
         !MathIsValidNumber(price1) ||
         !MathIsValidNumber(price2) ||
         price1<=0.0 ||
         price2<=0.0 ||
         price1==price2)
        {
         error_message=
            "Visualization rectangle anchors are invalid.";

         return(false);
        }

      const string object_name=
         BuildObjectName(
            role,
            logical_key);

      const long chart_id=
         EffectiveChartId();

      m_statistics.object_create_attempts++;

      const bool exists=
         ObjectFind(
            chart_id,
            object_name)>=0;

      if(!exists)
        {
         ResetLastError();

         if(!ObjectCreate(
               chart_id,
               object_name,
               OBJ_RECTANGLE,
               m_config.subwindow,
               time1,
               price1,
               time2,
               price2))
           {
            error_message=
               StringFormat(
                  "Unable to create rectangle %s. Error=%d.",
                  object_name,
                  GetLastError());

            RecordFailure(error_message);

            return(false);
           }
        }
      else
        {
         if(!ObjectMove(
               chart_id,
               object_name,
               0,
               time1,
               price1) ||
            !ObjectMove(
               chart_id,
               object_name,
               1,
               time2,
               price2))
           {
            error_message=
               StringFormat(
                  "Unable to move rectangle %s. Error=%d.",
                  object_name,
                  GetLastError());

            RecordFailure(error_message);

            return(false);
           }
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_FILL,
            fill) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_STYLE,
            STYLE_SOLID) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_ZORDER,
            VisualizationZOrder(role)) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_WIDTH,
            line_width>0 ?
               line_width :
               m_config.default_line_width))
        {
         error_message=
            StringFormat(
               "Unable to configure rectangle %s. Error=%d.",
               object_name,
               GetLastError());

         RecordFailure(error_message);

         return(false);
        }

      string property_error="";

      const bool render_in_background=
         role==FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_FVG_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_LIQUIDITY_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_RISK_ZONE ||
         role==FTS_VISUALIZATION_OBJECT_REWARD_ZONE ?
         true :
         m_config.background_objects;

      if(!ApplyCommonProperties(
            object_name,
            zone_color,
            m_config.selectable_objects,
            m_config.hidden_objects,
            render_in_background,
            property_error))
        {
         error_message=property_error;

         RecordFailure(error_message);

         return(false);
        }

      if(!RegisterObject(
            object_name,
            logical_key,
            OBJ_RECTANGLE,
            role,
            error_message))
        {
         RecordFailure(error_message);

         return(false);
        }

      if(exists)
         m_statistics.objects_updated++;

      m_statistics.latest_render_time=
         FTSVisualizationSafeCurrentTime();

      Redraw();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Delete one owned object by role and key.                        |
   //+------------------------------------------------------------------+
   bool DeleteObject(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key,
      string &error_message)
     {
      error_message="";

      const int index=
         FindRecord(
            role,
            logical_key);

      if(index<0)
         return(true);

      if(!DeleteRecordAt(
            index,
            error_message))
        {
         RecordFailure(error_message);

         return(false);
        }

      Redraw();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Delete every FTS-owned object.                                 |
   //+------------------------------------------------------------------+
   bool ClearAll(
      string &error_message)
     {
      error_message="";

      bool successful=true;
      string aggregate_error="";

      for(int index=m_object_count-1;
          index>=0;
          index--)
        {
         string deletion_error="";

         if(!DeleteRecordAt(
               index,
               deletion_error))
           {
            successful=false;

            if(StringLen(aggregate_error)>0)
               aggregate_error+=" ";

            aggregate_error+=deletion_error;
           }
        }

      if(!successful)
        {
         error_message=aggregate_error;

         RecordFailure(error_message);

         return(false);
        }

      string orphan_error="";
      if(!CleanupOrphanedOwnedObjects(orphan_error))
        {
         error_message=orphan_error;
         RecordFailure(error_message);
         return(false);
        }

      m_displayed_candidate_id=0;
      m_displayed_position_id=0;
      m_displayed_lifecycle_id=0;
      m_last_position_update_time=0;
      ResetMarketRendererSynchronization();
      ResetDashboardRendererState(true);

      if(m_object_count!=0 ||
         ArraySize(m_objects)!=0)
        {
         error_message="Visualization registry was not empty after ClearAll.";
         RecordFailure(error_message);
         return(false);
        }

      Redraw();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether an object name belongs to legacy Liquidity.      |
   //+------------------------------------------------------------------+
   bool IsLegacyLiquidityObjectName(
      const string object_name)
     {
      if(StringFind(
            object_name,
            m_config.object_prefix)!=0)
         return(false);

      string normalized_name=
         object_name;

      StringToUpper(
         normalized_name);

      return(
         StringFind(normalized_name,"LIQUIDITY_LINE")>=0 ||
         StringFind(normalized_name,"LIQUIDITY_LEVEL")>=0 ||
         StringFind(normalized_name,"BUY_SIDE_LIQUIDITY")>=0 ||
         StringFind(normalized_name,"SELL_SIDE_LIQUIDITY")>=0 ||
         StringFind(normalized_name,"BSL")>=0 ||
         StringFind(normalized_name,"SSL")>=0);
     }

   //+------------------------------------------------------------------+
   //| Remove registry-owned and orphaned legacy Liquidity objects.    |
   //+------------------------------------------------------------------+
   bool ClearLegacyLiquidityObjects(
      string &error_message)
     {
      error_message="";

      const long chart_id=
         EffectiveChartId();

      for(int index=m_object_count-1;
          index>=0;
          index--)
        {
         if(m_objects[index].role!=
               FTS_VISUALIZATION_OBJECT_LIQUIDITY_LINE)
            continue;

         string deletion_error="";

         if(!DeleteRecordAt(
               index,
               deletion_error))
           {
            error_message=
               deletion_error;

            return(false);
           }
        }

      const int total=
         ObjectsTotal(
            chart_id,
            m_config.subwindow,
            -1);

      for(int index=total-1;
          index>=0;
          index--)
        {
         const string object_name=
            ObjectName(
               chart_id,
               index,
               m_config.subwindow,
               -1);

         if(!IsLegacyLiquidityObjectName(
               object_name))
            continue;

         const int registry_index=
            FindRecordByName(
               object_name);

         if(registry_index>=0)
           {
            const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role=
               m_objects[registry_index].role;

            if(role==
                  FTS_VISUALIZATION_OBJECT_LIQUIDITY_ZONE ||
               role==
                  FTS_VISUALIZATION_OBJECT_LIQUIDITY_LABEL)
               continue;
           }

         const ENUM_OBJECT object_type=
            (ENUM_OBJECT)ObjectGetInteger(
               chart_id,
               object_name,
               OBJPROP_TYPE);

         const bool legacy_type=
            object_type==OBJ_HLINE ||
            object_type==OBJ_TREND ||
            object_type==OBJ_TRENDBYANGLE;

         if(!legacy_type)
            continue;

         ResetLastError();

         if(!DeleteChartObject(
               chart_id,
               object_name))
           {
            error_message=
               StringFormat(
                  "Unable to delete legacy Liquidity object %s. Error=%d.",
                  object_name,
                  GetLastError());

            return(false);
           }

         if(registry_index>=0 &&
            !RemoveRecordAt(
               registry_index))
           {
            error_message=
               "Unable to remove legacy Liquidity registry record.";

            return(false);
           }

        }

      m_statistics.active_object_count=
         m_object_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether a name belongs to a legacy Order Block object.   |
   //+------------------------------------------------------------------+
   bool IsLegacyOrderBlockObjectName(
      const string object_name)
     {
      if(StringFind(
            object_name,
            m_config.object_prefix)!=0)
         return(false);

      string normalized_name=
         object_name;

      StringToUpper(
         normalized_name);

      return(
         StringFind(normalized_name,"ORDER_BLOCK_LINE")>=0 ||
         StringFind(normalized_name,"ORDERBLOCK_LINE")>=0 ||
         StringFind(normalized_name,"BULLISH_ORDER_BLOCK")>=0 ||
         StringFind(normalized_name,"BEARISH_ORDER_BLOCK")>=0 ||
         StringFind(normalized_name,"BULLISH_OB_LINE")>=0 ||
         StringFind(normalized_name,"BEARISH_OB_LINE")>=0);
     }

   //+------------------------------------------------------------------+
   //| Remove orphaned legacy Order Block line/ray objects.            |
   //+------------------------------------------------------------------+
   bool ClearLegacyOrderBlockObjects(
      string &error_message)
     {
      error_message="";

      const long chart_id=
         EffectiveChartId();

      const int total=
         ObjectsTotal(
            chart_id,
            m_config.subwindow,
            -1);

      for(int index=total-1;
          index>=0;
          index--)
        {
         const string object_name=
            ObjectName(
               chart_id,
               index,
               m_config.subwindow,
               -1);

         if(!IsLegacyOrderBlockObjectName(
               object_name))
            continue;

         const int registry_index=
            FindRecordByName(
               object_name);

         if(registry_index>=0)
           {
            const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role=
               m_objects[registry_index].role;

            if(role==
                  FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_ZONE ||
               role==
                  FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_LABEL)
               continue;
           }

         const ENUM_OBJECT object_type=
            (ENUM_OBJECT)ObjectGetInteger(
               chart_id,
               object_name,
               OBJPROP_TYPE);

         const bool legacy_type=
            object_type==OBJ_HLINE ||
            object_type==OBJ_TREND ||
            object_type==OBJ_TRENDBYANGLE ||
            object_type==OBJ_CHANNEL ||
            object_type==OBJ_STDDEVCHANNEL;

         if(!legacy_type)
            continue;

         ResetLastError();

         if(!DeleteChartObject(
               chart_id,
               object_name))
           {
            error_message=
               StringFormat(
                  "Unable to delete legacy Order Block object %s. Error=%d.",
                  object_name,
                  GetLastError());

            return(false);
           }

         if(registry_index>=0 &&
            !RemoveRecordAt(
               registry_index))
           {
            error_message=
               "Unable to remove legacy Order Block registry record.";

            return(false);
           }

        }

      m_statistics.active_object_count=
         m_object_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether a name belongs to a legacy FVG object.           |
   //+------------------------------------------------------------------+
   bool IsLegacyFairValueGapObjectName(
      const string object_name)
     {
      if(StringFind(
            object_name,
            m_config.object_prefix)!=0)
         return(false);

      string normalized_name=
         object_name;

      StringToUpper(
         normalized_name);

      return(
         StringFind(normalized_name,"FAIR_VALUE_GAP_LINE")>=0 ||
         StringFind(normalized_name,"FAIRVALUEGAP_LINE")>=0 ||
         StringFind(normalized_name,"BULLISH_FVG_LINE")>=0 ||
         StringFind(normalized_name,"BEARISH_FVG_LINE")>=0 ||
         StringFind(normalized_name,"FVG_LINE")>=0 ||
         StringFind(normalized_name,"IMBALANCE_LINE")>=0);
     }

   //+------------------------------------------------------------------+
   //| Remove orphaned legacy FVG line/ray objects.                    |
   //+------------------------------------------------------------------+
   bool ClearLegacyFairValueGapObjects(
      string &error_message)
     {
      error_message="";

      const long chart_id=
         EffectiveChartId();

      const int total=
         ObjectsTotal(
            chart_id,
            m_config.subwindow,
            -1);

      for(int index=total-1;
          index>=0;
          index--)
        {
         const string object_name=
            ObjectName(
               chart_id,
               index,
               m_config.subwindow,
               -1);

         if(!IsLegacyFairValueGapObjectName(
               object_name))
            continue;

         const int registry_index=
            FindRecordByName(
               object_name);

         if(registry_index>=0)
           {
            const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role=
               m_objects[registry_index].role;

            if(role==
                  FTS_VISUALIZATION_OBJECT_FVG_ZONE ||
               role==
                  FTS_VISUALIZATION_OBJECT_FVG_LABEL)
               continue;
           }

         const ENUM_OBJECT object_type=
            (ENUM_OBJECT)ObjectGetInteger(
               chart_id,
               object_name,
               OBJPROP_TYPE);

         const bool legacy_type=
            object_type==OBJ_HLINE ||
            object_type==OBJ_TREND ||
            object_type==OBJ_TRENDBYANGLE ||
            object_type==OBJ_CHANNEL ||
            object_type==OBJ_STDDEVCHANNEL;

         if(!legacy_type)
            continue;

         ResetLastError();

         if(!DeleteChartObject(
               chart_id,
               object_name))
           {
            error_message=
               StringFormat(
                  "Unable to delete legacy Fair Value Gap object %s. Error=%d.",
                  object_name,
                  GetLastError());

            return(false);
           }

         if(registry_index>=0 &&
            !RemoveRecordAt(
               registry_index))
           {
            error_message=
               "Unable to remove legacy Fair Value Gap registry record.";

            return(false);
           }

        }

      m_statistics.active_object_count=
         m_object_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Render committed Part 6G FVG and contextual price zones.      |
   //+------------------------------------------------------------------+
private:
   // Analytical payload-specific routines are implementation details. The
   // only public analytical entry point is Render(renderer_request,...).
   bool RenderPart6GContext(
      SFTSVisualizationPart6GContext &context,
      SFTSVisualizationPart6GResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_running || !m_operational)
        {
         error_message=
            "Visualization Engine is not running.";
         result.error_message=error_message;
         return(false);
        }

      string validation_error="";
      if(!context.Validate(validation_error))
        {
         error_message=
            "Part 6G visualization context is invalid: "+
            validation_error;
         result.error_message=error_message;
         return(false);
        }

      if(m_last_market_closed_bar_time>0 &&
         context.closed_bar_time<m_last_market_closed_bar_time)
        {
         error_message=
            "Stale Part 6G visualization context was rejected.";
         result.error_message=error_message;
         return(false);
        }

      const bool saved_redraw=m_config.redraw_after_update;
      m_config.redraw_after_update=false;

      string render_error="";
      datetime zone_end=
         context.closed_bar_time+
         (datetime)(PeriodSeconds(context.timeframe)*
                    MathMax(1,m_config.trade_plan_extension_bars));

      for(int index=0;index<context.zone_count;index++)
        {
         SFTSFairValueGap zone=context.zones[index];

         if(!zone.valid)
            continue;

         const bool terminal=zone.IsTerminal();

         if(terminal &&
            !m_config.show_historical_fair_value_gaps)
            continue;

         if(zone.partially_filled &&
            !m_config.show_mitigated_fair_value_gaps)
            continue;

         color zone_color=
            zone.direction==FTS_FVG_BULLISH ?
            m_config.bullish_fvg_color :
            m_config.bearish_fvg_color;

         int opacity=
            zone.partially_filled || terminal ?
            m_config.mitigated_fair_value_gap_opacity_percent :
            m_config.fair_value_gap_opacity_percent;

         zone_color=
            ZoneDisplayColor(zone_color,opacity);

         const string key=
            StringFormat(
               "P6G_FVG_%I64u_%s",
               zone.fvg_id,
               zone.fingerprint);

         if(!UpsertRectangle(
               FTS_VISUALIZATION_OBJECT_FVG_ZONE,
               key,
               zone.creation_time,
               zone.zone_high,
               zone_end,
               zone.zone_low,
               zone_color,
               true,
               1,
               render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=
               "Unable to render committed FVG: "+render_error;
            result.error_message=error_message;
            return(false);
           }

         result.fvg_zones_rendered++;
        }

      if(context.market_context.range_available &&
         context.market_context.range_committed &&
         !context.market_context.range_invalidated)
        {
         const datetime range_start=
            context.market_context.closed_bar_time;
         const datetime range_end=zone_end;

         if(!UpsertRectangle(
               FTS_VISUALIZATION_OBJECT_PREMIUM_ZONE,
               "P6G_PREMIUM",
               range_start,
               context.market_context.range_high,
               range_end,
               context.market_context.premium_lower,
               ZoneDisplayColor(
                  m_config.bearish_fvg_color,
                  m_config.fair_value_gap_opacity_percent),
               true,
               1,
               render_error) ||
            !UpsertRectangle(
               FTS_VISUALIZATION_OBJECT_EQUILIBRIUM_ZONE,
               "P6G_EQUILIBRIUM",
               range_start,
               context.market_context.premium_lower,
               range_end,
               context.market_context.discount_upper,
               ZoneDisplayColor(
                  clrSilver,
                  m_config.mitigated_fair_value_gap_opacity_percent),
               true,
               1,
               render_error) ||
            !UpsertRectangle(
               FTS_VISUALIZATION_OBJECT_DISCOUNT_ZONE,
               "P6G_DISCOUNT",
               range_start,
               context.market_context.discount_upper,
               range_end,
               context.market_context.range_low,
               ZoneDisplayColor(
                  m_config.bullish_fvg_color,
                  m_config.fair_value_gap_opacity_percent),
               true,
               1,
               render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=
               "Unable to render Premium/Discount context: "+
               render_error;
            result.error_message=error_message;
            return(false);
           }

         result.context_zones_rendered=3;
        }
      else
        {
         DeleteObject(
            FTS_VISUALIZATION_OBJECT_PREMIUM_ZONE,
            "P6G_PREMIUM",
            render_error);
         DeleteObject(
            FTS_VISUALIZATION_OBJECT_EQUILIBRIUM_ZONE,
            "P6G_EQUILIBRIUM",
            render_error);
         DeleteObject(
            FTS_VISUALIZATION_OBJECT_DISCOUNT_ZONE,
            "P6G_DISCOUNT",
            render_error);
        }

      if(context.previous_levels.daily_available)
        {
         if(!UpsertHorizontalLine(
               FTS_VISUALIZATION_OBJECT_PREVIOUS_DAILY_LEVEL,
               "P6G_PDH",
               context.previous_levels.previous_daily.high,
               clrDodgerBlue,
               STYLE_SOLID,
               1,
               "Previous Daily High",
               render_error) ||
            !UpsertHorizontalLine(
               FTS_VISUALIZATION_OBJECT_PREVIOUS_DAILY_LEVEL,
               "P6G_PDL",
               context.previous_levels.previous_daily.low,
               clrDodgerBlue,
               STYLE_SOLID,
               1,
               "Previous Daily Low",
               render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=
               "Unable to render previous daily levels: "+
               render_error;
            result.error_message=error_message;
            return(false);
           }

         result.previous_levels_rendered+=2;
        }

      if(context.previous_levels.weekly_available)
        {
         if(!UpsertHorizontalLine(
               FTS_VISUALIZATION_OBJECT_PREVIOUS_WEEKLY_LEVEL,
               "P6G_PWH",
               context.previous_levels.previous_weekly.high,
               clrOrange,
               STYLE_SOLID,
               1,
               "Previous Weekly High",
               render_error) ||
            !UpsertHorizontalLine(
               FTS_VISUALIZATION_OBJECT_PREVIOUS_WEEKLY_LEVEL,
               "P6G_PWL",
               context.previous_levels.previous_weekly.low,
               clrOrange,
               STYLE_SOLID,
               1,
               "Previous Weekly Low",
               render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=
               "Unable to render previous weekly levels: "+
               render_error;
            result.error_message=error_message;
            return(false);
           }

         result.previous_levels_rendered+=2;
        }

      if(context.previous_levels.monthly_available)
        {
         if(!UpsertHorizontalLine(
               FTS_VISUALIZATION_OBJECT_PREVIOUS_MONTHLY_LEVEL,
               "P6G_PMH",
               context.previous_levels.previous_monthly.high,
               clrMagenta,
               STYLE_SOLID,
               1,
               "Previous Monthly High",
               render_error) ||
            !UpsertHorizontalLine(
               FTS_VISUALIZATION_OBJECT_PREVIOUS_MONTHLY_LEVEL,
               "P6G_PML",
               context.previous_levels.previous_monthly.low,
               clrMagenta,
               STYLE_SOLID,
               1,
               "Previous Monthly Low",
               render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=
               "Unable to render previous monthly levels: "+
               render_error;
            result.error_message=error_message;
            return(false);
           }

         result.previous_levels_rendered+=2;
        }

      m_config.redraw_after_update=saved_redraw;

      if(saved_redraw)
         Redraw();

      m_last_market_closed_bar_time=context.closed_bar_time;
      result.analysis_cycle_id=context.analysis_cycle_id;
      result.render_time=FTSVisualizationSafeCurrentTime();
      result.successful=true;
      result.valid=true;
      result.message=
         StringFormat(
            "Part 6G rendered: FVG=%d ContextZones=%d PreviousLevels=%d",
            result.fvg_zones_rendered,
            result.context_zones_rendered,
            result.previous_levels_rendered);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Render Market Structure, Liquidity, OB, and FVG zones.         |
   //+------------------------------------------------------------------+
   bool RenderMarketAnalysis(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationMarketAnalysisResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message="Visualization Engine is not running.";
         return(false);
        }

      string validation_error="";
      if(!analysis.Validate(validation_error))
        {
         error_message="Visualization Market Analysis is invalid: "+validation_error;
         result.error_message=error_message;
         return(false);
        }

      string synchronization_error="";

      if(!ValidateMarketAnalysisSynchronization(
            analysis,
            synchronization_error))
        {
         error_message=synchronization_error;
         result.error_message=error_message;
         return(false);
        }

      if(m_next_market_analysis_render_id==0)
        {
         error_message="Visualization Market Analysis render identifier overflow.";
         return(false);
        }

      result.render_id=m_next_market_analysis_render_id++;
      result.analysis_id=analysis.analysis_id;
      result.render_time=FTSVisualizationSafeCurrentTime();

      const bool saved_redraw=m_config.redraw_after_update;
      m_config.redraw_after_update=false;

      string render_error="";

      if(!PrepareStructureRenderer(
            render_error))
        {
         m_config.redraw_after_update=
            saved_redraw;

         error_message=
            "Unable to prepare clean Market Structure renderer: "+
            render_error;

         result.error_message=
            error_message;

         return(false);
        }

      if(!ClearLegacyLiquidityObjects(render_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message="Unable to clear legacy Liquidity lines: "+render_error;
         result.error_message=error_message;
         return(false);
        }

      if(!ClearLegacyOrderBlockObjects(render_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message="Unable to clear legacy Order Block objects: "+render_error;
         result.error_message=error_message;
         return(false);
        }

      if(!ClearLegacyFairValueGapObjects(render_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message="Unable to clear legacy Fair Value Gap objects: "+render_error;
         result.error_message=error_message;
         return(false);
        }

      for(int i=0;
          i<analysis.structure_marker_count;
          i++)
        {
         if(!ShouldRenderStructureMarker(
               i,
               analysis))
            continue;

         SFTSVisualizationStructureMarker marker=
            analysis.structure_markers[i];

         const string key=
            StringFormat(
               "STRUCTURE_%I64u",
               marker.marker_id);

         double point=
            SymbolInfoDouble(
               analysis.symbol,
               SYMBOL_POINT);

         if(!MathIsValidNumber(point) ||
            point<=0.0)
            point=0.00001;

         const bool marker_is_high=
            marker.structure_type==
               FTS_VISUALIZATION_STRUCTURE_SWING_HIGH ||
            marker.direction==
               FTS_VISUALIZATION_ANALYSIS_BEARISH;

         double label_price=
            marker.price;

         // BOS/CHOCH labels sit above their finite segment. Swing labels
         // sit just outside the swing wick with no connector object.
         if(IsStructureBreakMarker(marker))
           {
            const double structure_label_offset=
               14.0*point;

            if(marker.direction==
                  FTS_VISUALIZATION_ANALYSIS_BEARISH)
               label_price-=structure_label_offset;
            else
               label_price+=structure_label_offset;
           }
         else
           {
            const string marker_text=
               StructureMarkerText(marker);

            const double label_offset_points=
               IsSignificantSwingLabel(marker_text) ?
               14.0 :
               10.0;

            if(marker_is_high)
               label_price+=label_offset_points*point;
            else
               label_price-=label_offset_points*point;
           }

         const color marker_color=
            StructureDisplayColor(marker);

         if(IsStructureBreakMarker(marker))
           {
            const datetime segment_start_time=
               StructureSegmentStartTime(
                  marker,
                  analysis.timeframe);

            const datetime segment_end_time=
               StructureSegmentEndTime(
                  marker,
                  analysis.timeframe);

            const datetime segment_label_time=
               StructureSegmentLabelTime(
                  segment_start_time,
                  segment_end_time);

            const string segment_tooltip=
               StringFormat(
                  "%s | %s | %s | Price %s | Time %s | Fingerprint %s",
                  StructureMarkerText(marker),
                  marker.direction==
                     FTS_VISUALIZATION_ANALYSIS_BULLISH ?
                     "BULLISH" :
                     marker.direction==
                        FTS_VISUALIZATION_ANALYSIS_BEARISH ?
                        "BEARISH" :
                        "NEUTRAL",
                  StructureLifecycleText(marker),
                  DoubleToString(
                     marker.price,
                     ResolveDigits(analysis.symbol)),
                  TimeToString(
                     marker.event_time,
                     TIME_DATE|TIME_MINUTES),
                  marker.event_fingerprint);

            if(!UpsertStructureSegment(
                  key,
                  segment_start_time,
                  segment_end_time,
                  marker.price,
                  marker_color,
                  StructureDisplayLineWidth(marker),
                  segment_tooltip,
                  render_error))
              {
               m_config.redraw_after_update=
                  saved_redraw;

               error_message=
                  render_error;

               result.error_message=
                  error_message;

               return(false);
              }
           }
         else
           {
            // A swing marker must never retain a segment left from an
            // earlier object classification with the same identifier.
            string segment_delete_error="";

            if(!DeleteObject(
                  FTS_VISUALIZATION_OBJECT_STRUCTURE_SEGMENT,
                  key,
                  segment_delete_error))
              {
               m_config.redraw_after_update=
                  saved_redraw;

               error_message=
                  segment_delete_error;

               result.error_message=
                  error_message;

               return(false);
              }
           }

         const ENUM_ANCHOR_POINT text_anchor=
            IsStructureBreakMarker(marker) ?
               (marker.direction==
                  FTS_VISUALIZATION_ANALYSIS_BEARISH ?
                  ANCHOR_UPPER :
                  ANCHOR_LOWER) :
            marker_is_high ?
               ANCHOR_LOWER :
               ANCHOR_UPPER;

         const datetime marker_label_time=
            IsStructureBreakMarker(marker) ?
            StructureSegmentLabelTime(
               StructureSegmentStartTime(marker,analysis.timeframe),
               StructureSegmentEndTime(marker,analysis.timeframe)) :
            marker.event_time;

         if(!UpsertChartText(
               FTS_VISUALIZATION_OBJECT_STRUCTURE_MARKER,
               key,
               marker_label_time,
               label_price,
               StructureMarkerText(marker),
               marker_color,
               text_anchor,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         if(IsStructureBreakMarker(marker) &&
            marker.committed &&
            marker.confirmed)
            RememberStructureFingerprint(
               marker.event_fingerprint);

         result.structure_markers_rendered++;
        }

      for(int i=0;
          i<analysis.liquidity_level_count;
          i++)
        {
         if(!ShouldRenderLiquidityLevel(
               i,
               analysis))
            continue;

         SFTSVisualizationLiquidityLevel level=
            analysis.liquidity_levels[i];

         const string key=
            StringFormat(
               "LIQUIDITY_%I64u",
               level.liquidity_id);


         const double half_height=
            LiquidityHalfHeight(
               analysis,
               level);

         const double point=
            MathMax(
               SymbolInfoDouble(
                  analysis.symbol,
                  SYMBOL_POINT),
               0.00001);

         const double upper_price=
            level.price+
            half_height;

         const double lower_price=
            MathMax(
               point,
               level.price-
               half_height);

         const datetime end_time=
            LiquidityEndTime(
               analysis,
               level);

         if(end_time<=level.detection_time)
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               StringFormat(
                  "Liquidity zone %I64u has invalid time geometry.",
                  level.liquidity_id);

            result.error_message=
               error_message;

            return(false);
           }

         if(!UpsertRectangle(
               FTS_VISUALIZATION_OBJECT_LIQUIDITY_ZONE,
               key,
               level.detection_time,
               upper_price,
               end_time,
               lower_price,
               LiquidityColor(analysis,level),
               true,
               1,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         const string liquidity_tooltip=
            StringFormat(
               "%s | %s | Price %s | Touches %d | Strength %.2f | Detected %s | Fingerprint %s",
               LiquidityBaseLabelText(level),
               LiquidityLifecycleText(analysis,level),
               DoubleToString(level.price,ResolveDigits(analysis.symbol)),
               level.touch_count,
               level.strength,
               TimeToString(level.detection_time,TIME_DATE|TIME_MINUTES),
               level.event_fingerprint);

         const string liquidity_zone_name=
            BuildObjectName(
               FTS_VISUALIZATION_OBJECT_LIQUIDITY_ZONE,
               key);

         ObjectSetString(
            EffectiveChartId(),
            liquidity_zone_name,
            OBJPROP_TOOLTIP,
            liquidity_tooltip);

         const datetime label_time=
            level.detection_time+
            (end_time-level.detection_time)/2;

         const double label_price=
            lower_price+
            (upper_price-lower_price)*0.50;

         if(!UpsertChartText(
               FTS_VISUALIZATION_OBJECT_LIQUIDITY_LABEL,
               key,
               label_time,
               label_price,
               LiquidityLabelText(analysis,level),
               LiquidityLabelColor(analysis,level),
               ANCHOR_CENTER,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         const string liquidity_label_name=
            BuildObjectName(
               FTS_VISUALIZATION_OBJECT_LIQUIDITY_LABEL,
               key);

         ObjectSetString(
            EffectiveChartId(),
            liquidity_label_name,
            OBJPROP_TOOLTIP,
            liquidity_tooltip);

         RememberLiquidityFingerprint(
            level.event_fingerprint);

         result.liquidity_levels_rendered++;
        }

      for(int i=0;
          i<analysis.order_block_count;
          i++)
        {
         if(!ShouldRenderOrderBlock(
               i,
               analysis))
            continue;

         SFTSVisualizationOrderBlockZone zone=
            analysis.order_blocks[i];

         const string key=
            StringFormat(
               "ORDER_BLOCK_%I64u",
               zone.order_block_id);

         if(zone.end_time<=zone.start_time ||
            zone.upper_price<=zone.lower_price)
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               StringFormat(
                  "Order Block %I64u has invalid visualization geometry.",
                  zone.order_block_id);

            result.error_message=
               error_message;

            return(false);
           }

         if(!UpsertRectangle(
               FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_ZONE,
               key,
               zone.start_time,
               zone.upper_price,
               zone.end_time,
               zone.lower_price,
               OrderBlockColor(zone),
               true,
               1,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         const long zone_duration=
            (long)(zone.end_time-zone.start_time);

         const long right_padding_seconds=
            MathMax(
               1,
               zone_duration/12);

         const datetime label_time=
            (datetime)MathMax(
               (long)zone.start_time+1,
               (long)zone.end_time-right_padding_seconds);

         const double label_price=
            zone.lower_price+
            (zone.upper_price-zone.lower_price)*0.50;

         if(!UpsertChartText(
               FTS_VISUALIZATION_OBJECT_ORDER_BLOCK_LABEL,
               key,
               label_time,
               label_price,
               OrderBlockLabelText(zone),
               OrderBlockLabelColor(zone),
               ANCHOR_RIGHT,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         result.order_blocks_rendered++;
        }

      for(int i=0;
          i<analysis.fair_value_gap_count;
          i++)
        {
         if(!ShouldRenderFairValueGap(
               i,
               analysis))
            continue;

         SFTSVisualizationFairValueGapZone zone=
            analysis.fair_value_gaps[i];

         const string key=
            StringFormat(
               "FVG_%I64u",
               zone.fvg_id);

         if(zone.end_time<=zone.start_time ||
            zone.upper_price<=zone.lower_price)
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               StringFormat(
                  "Fair Value Gap %I64u has invalid visualization geometry.",
                  zone.fvg_id);

            result.error_message=
               error_message;

            return(false);
           }

         if(!UpsertRectangle(
               FTS_VISUALIZATION_OBJECT_FVG_ZONE,
               key,
               zone.start_time,
               zone.upper_price,
               zone.end_time,
               zone.lower_price,
               FairValueGapColor(zone),
               true,
               1,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         const datetime label_time=
            zone.end_time;

         const double label_price=
            zone.lower_price+
            (zone.upper_price-zone.lower_price)*0.50;

         if(!UpsertChartText(
               FTS_VISUALIZATION_OBJECT_FVG_LABEL,
               key,
               label_time,
               label_price,
               FairValueGapLabelText(zone),
               FairValueGapLabelColor(zone),
               ANCHOR_RIGHT,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         result.fair_value_gaps_rendered++;
        }

      if(!RemoveStaleAnalysisObjects(
            analysis,
            result.stale_objects_removed,
            render_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message=render_error;
         result.error_message=error_message;
         return(false);
        }

      m_displayed_analysis_id=analysis.analysis_id;

      for(int index=0;
          index<analysis.liquidity_level_count;
          index++)
        {
         if(analysis.liquidity_levels[index].committed)
            RememberLiquidityFingerprint(
               analysis.liquidity_levels[index].event_fingerprint);
        }
      m_last_market_closed_bar_time=analysis.closed_bar_time;

      m_config.redraw_after_update=saved_redraw;
      Redraw();

      m_statistics.latest_render_time=result.render_time;

      string registry_error="";
      if(!FinalizeObjectRegistry(registry_error))
        {
         error_message="Visualization registry finalization failed: "+registry_error;
         result.error_message=error_message;
         return(false);
        }

      result.completed=true;
      result.successful=true;
      result.valid=true;

      result.message=StringFormat(
         "Institutional Market Analysis %I64u rendered: Structure=%d LiquidityZones=%d OrderBlockZones=%d FVGZones=%d Removed=%d.",
         analysis.analysis_id,
         result.structure_markers_rendered,
         result.liquidity_levels_rendered,
         result.order_blocks_rendered,
         result.fair_value_gaps_rendered,
         result.stale_objects_removed);

      return(true);
     }

   bool ClearMarketAnalysis(string &error_message)
     {
      error_message="";

      for(int index=m_object_count-1;index>=0;index--)
        {
         if(!IsAnalysisRole(m_objects[index].role))
            continue;

         string deletion_error="";
         if(!DeleteRecordAt(index,deletion_error))
           {
            error_message=deletion_error;
            return(false);
           }
        }

      m_displayed_analysis_id=0;
      Redraw();

      return(true);
     }

   ulong DisplayedAnalysisId()
     {
      return(m_displayed_analysis_id);
     }

   bool UpsertTradeLevelSegment(
      const ENUM_FTS_VISUALIZATION_OBJECT_ROLE role,
      const string logical_key,
      const datetime start_time,
      const datetime end_time,
      const double price,
      const color line_color,
      const int line_width,
      const string tooltip,
      string &error_message)
     {
      error_message="";

      if(role!=FTS_VISUALIZATION_OBJECT_ENTRY_LINE &&
         role!=FTS_VISUALIZATION_OBJECT_STOP_LOSS_LINE &&
         role!=FTS_VISUALIZATION_OBJECT_TAKE_PROFIT_LINE)
        {
         error_message="Trade-level role is invalid.";
         return(false);
        }

      if(start_time<=0 ||
         end_time<=start_time ||
         !MathIsValidNumber(price) ||
         price<=0.0)
        {
         error_message="Trade-level geometry is invalid.";
         return(false);
        }

      const string object_name=BuildObjectName(role,logical_key);
      const long chart_id=EffectiveChartId();
      bool exists=ObjectFind(chart_id,object_name)>=0;

      if(exists &&
         (ENUM_OBJECT)ObjectGetInteger(chart_id,object_name,OBJPROP_TYPE)!=OBJ_TREND)
        {
         if(!DeleteChartObject(chart_id,object_name))
           {
            error_message=StringFormat(
               "Unable to replace legacy trade object %s. Error=%d.",
               object_name,
               GetLastError());
            return(false);
           }

         const int record_index=FindRecordByName(object_name);
         if(record_index>=0 && !RemoveRecordAt(record_index))
           {
            error_message="Unable to remove replaced trade-object registry record.";
            return(false);
           }

         exists=false;
        }

      if(!exists)
        {
         if(!ObjectCreate(
               chart_id,
               object_name,
               OBJ_TREND,
               m_config.subwindow,
               start_time,
               price,
               end_time,
               price))
           {
            error_message=StringFormat(
               "Unable to create trade-level segment %s. Error=%d.",
               object_name,
               GetLastError());
            return(false);
           }
        }
      else
        {
         if(!ObjectMove(chart_id,object_name,0,start_time,price) ||
            !ObjectMove(chart_id,object_name,1,end_time,price))
           {
            error_message=StringFormat(
               "Unable to move trade-level segment %s. Error=%d.",
               object_name,
               GetLastError());
            return(false);
           }
        }

      if(!ObjectSetInteger(chart_id,object_name,OBJPROP_RAY_LEFT,false) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_RAY_RIGHT,false) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_STYLE,STYLE_SOLID) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_COLOR,line_color) ||
         !ObjectSetInteger(chart_id,object_name,OBJPROP_WIDTH,line_width) ||
         !ObjectSetString(chart_id,object_name,OBJPROP_TOOLTIP,tooltip))
        {
         error_message=StringFormat(
            "Unable to configure trade-level segment %s. Error=%d.",
            object_name,
            GetLastError());
         return(false);
        }

      string property_error="";

      if(!ApplyCommonProperties(
            object_name,
            line_color,
            m_config.selectable_objects,
            m_config.hidden_objects,
            false,
            property_error))
        {
         error_message=property_error;
         return(false);
        }

      if((ENUM_LINE_STYLE)ObjectGetInteger(
            chart_id,object_name,OBJPROP_STYLE)!=STYLE_SOLID ||
         (bool)ObjectGetInteger(chart_id,object_name,OBJPROP_RAY_LEFT) ||
         (bool)ObjectGetInteger(chart_id,object_name,OBJPROP_RAY_RIGHT))
        {
         error_message=StringFormat(
            "Trade-level segment %s failed finite solid-line validation.",
            object_name);
         return(false);
        }

      if(!RegisterObject(
            object_name,
            logical_key,
            OBJ_TREND,
            role,
            error_message))
         return(false);

      if(exists)
         m_statistics.objects_updated++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether an authoritative plan should be displayed.       |
   //+------------------------------------------------------------------+
   bool ShouldRenderTradePlan(
      SFTSVisualizationTradePlan &plan)
     {
      if(!plan.valid ||
         !plan.candidate_valid ||
         plan.expired ||
         plan.cancelled)
         return(false);

      if(plan.risk_vetoed)
         return(m_config.show_vetoed_trade_plans);

      if(plan.risk_approved)
         return(true);

      return(
         m_config.show_pending_trade_plans &&
         plan.display_pending_plan &&
         plan.candidate_active);
     }

   //+------------------------------------------------------------------+
   //| Resolve authoritative Trade Plan lifecycle text.                |
   //+------------------------------------------------------------------+
   string TradePlanLifecycleText(
      SFTSVisualizationTradePlan &plan)
     {
      if(plan.cancelled)
         return("CANCELLED");

      if(plan.expired)
         return("EXPIRED");

      if(plan.consumed)
         return("CONSUMED");

      if(plan.risk_vetoed)
         return("RISK VETOED");

      if(plan.risk_approved)
         return("RISK APPROVED");

      if(plan.risk_evaluated)
         return("RISK EVALUATED");

      return("PENDING RISK");
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle color without changing approval authority.    |
   //+------------------------------------------------------------------+
   color TradePlanLifecycleColor(
      SFTSVisualizationTradePlan &plan)
     {
      if(plan.risk_vetoed ||
         plan.cancelled ||
         plan.expired)
         return(clrTomato);

      if(plan.risk_approved)
         return(clrLimeGreen);

      if(plan.consumed)
         return(clrDeepSkyBlue);

      return(clrGold);
     }

   //+------------------------------------------------------------------+
   //| Derive display-only R-Multiple to furthest enabled target.      |
   //+------------------------------------------------------------------+
   double TradePlanRMultiple(
      SFTSVisualizationTradePlan &plan)
     {
      const double risk_distance=
         MathAbs(
            plan.entry_price-
            plan.stop_loss_price);

      if(!MathIsValidNumber(risk_distance) ||
         risk_distance<=0.0)
         return(0.0);

      double furthest_target=0.0;

      if(!FurthestEnabledTarget(
            plan,
            furthest_target))
         return(0.0);

      const double reward_distance=
         MathAbs(
            furthest_target-
            plan.entry_price);

      if(!MathIsValidNumber(reward_distance) ||
         reward_distance<=0.0)
         return(0.0);

      return(
         reward_distance/
         risk_distance);
     }

   //+------------------------------------------------------------------+
   //| Validate direction-aware trade-plan geometry before rendering.  |
   //+------------------------------------------------------------------+
   bool ValidateTradePlanGeometry(
      SFTSVisualizationTradePlan &plan,
      string &error_message)
     {
      error_message="";

      if(plan.direction==FTS_VISUALIZATION_DIRECTION_BUY &&
         plan.stop_loss_price>=plan.entry_price)
        {
         error_message="BUY Stop Loss must be below Entry.";
         return(false);
        }

      if(plan.direction==FTS_VISUALIZATION_DIRECTION_SELL &&
         plan.stop_loss_price<=plan.entry_price)
        {
         error_message="SELL Stop Loss must be above Entry.";
         return(false);
        }

      for(int index=0;index<FTS_VISUALIZATION_MAX_TAKE_PROFITS;index++)
        {
         SFTSVisualizationTakeProfit target=plan.take_profits[index];

         if(!target.enabled)
            continue;

         if(!target.valid ||
            !MathIsValidNumber(target.target_price) ||
            target.target_price<=0.0)
           {
            error_message=StringFormat("TP%d is invalid.",index+1);
            return(false);
           }

         if(plan.direction==FTS_VISUALIZATION_DIRECTION_BUY &&
            target.target_price<=plan.entry_price)
           {
            error_message=StringFormat("BUY TP%d must be above Entry.",index+1);
            return(false);
           }

         if(plan.direction==FTS_VISUALIZATION_DIRECTION_SELL &&
            target.target_price>=plan.entry_price)
           {
            error_message=StringFormat("SELL TP%d must be below Entry.",index+1);
            return(false);
           }
        }

      return(true);
     }

   bool UpsertTradeLevelLabel(
      const string logical_key,
      const datetime label_time,
      const double price,
      const string label_text,
      const color label_color,
      string &error_message)
     {
      return(
         UpsertChartText(
            FTS_VISUALIZATION_OBJECT_TRADE_LEVEL_LABEL,
            logical_key,
            label_time,
            price,
            label_text,
            label_color,
            ANCHOR_LEFT,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Format a non-negative duration for Trade Plan presentation.     |
   //+------------------------------------------------------------------+
   string FormatTradePlanDuration(const long total_seconds)
     {
      long bounded_seconds=total_seconds;

      if(bounded_seconds<0)
         bounded_seconds=0;

      const long days=bounded_seconds/86400;
      bounded_seconds%=86400;

      const long hours=bounded_seconds/3600;
      bounded_seconds%=3600;

      const long minutes=bounded_seconds/60;
      const long seconds=bounded_seconds%60;

      if(days>0)
         return(StringFormat("%I64ud %02I64u:%02I64u:%02I64u",
            days,hours,minutes,seconds));

      return(StringFormat("%02I64u:%02I64u:%02I64u",
         hours,minutes,seconds));
     }

   //+------------------------------------------------------------------+
   //| Build timer text from committed Trade Plan timestamps.          |
   //| This is presentation-only; expiration authority remains upstream.|
   //+------------------------------------------------------------------+
   string TradePlanTimerText(
      SFTSVisualizationTradePlan &plan,
      const datetime render_time)
     {
      if(plan.expiration_time>0)
        {
         if(render_time>=plan.expiration_time)
            return("EXPIRES IN  00:00:00");

         return(
            "EXPIRES IN  "+
            FormatTradePlanDuration(
               (long)(plan.expiration_time-render_time)));
        }

      if(plan.creation_time>0 && render_time>=plan.creation_time)
         return(
            "PLAN AGE  "+
            FormatTradePlanDuration(
               (long)(render_time-plan.creation_time)));

      return("PLAN TIMER  N/A");
     }

   //+------------------------------------------------------------------+
   //| Resolve timer color without changing plan lifecycle authority.  |
   //+------------------------------------------------------------------+
   color TradePlanTimerColor(
      SFTSVisualizationTradePlan &plan,
      const datetime render_time)
     {
      if(plan.expiration_time<=0)
         return(clrSilver);

      const long remaining_seconds=
         (long)(plan.expiration_time-render_time);

      if(remaining_seconds<=0)
         return(clrTomato);

      int timeframe_seconds=PeriodSeconds(plan.timeframe);

      if(timeframe_seconds<=0)
         timeframe_seconds=60;

      if(remaining_seconds<=timeframe_seconds)
         return(clrTomato);

      if(remaining_seconds<=timeframe_seconds*3)
         return(clrGold);

      return(clrLimeGreen);
     }

   //+------------------------------------------------------------------+
   //| Build the institutional Risk/Reward box label.                  |
   //+------------------------------------------------------------------+
   string TradePlanRiskRewardText(
      SFTSVisualizationTradePlan &plan,
      const double display_r_multiple,
      const int digits)
     {
      double furthest_target=0.0;
      string target_text="N/A";

      if(FurthestEnabledTarget(plan,furthest_target))
         target_text=DoubleToString(furthest_target,digits);

      return(
         StringFormat(
            "R:R  1:%.2f  |  ENTRY %s  |  SL %s  |  TARGET %s",
            display_r_multiple,
            DoubleToString(plan.entry_price,digits),
            DoubleToString(plan.stop_loss_price,digits),
            target_text));
     }

   //+------------------------------------------------------------------+
   //| Render complete institutional Trade Plan.                       |
   //+------------------------------------------------------------------+
   bool RenderTradePlan(
      SFTSVisualizationTradePlan &plan,
      SFTSVisualizationTradePlanResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message=
            "Visualization Engine is not running.";

         return(false);
        }

      if(m_next_trade_plan_render_id==0)
        {
         error_message=
            "Visualization trade-plan render identifier overflow.";

         return(false);
        }

      result.render_id=
         m_next_trade_plan_render_id;

      m_next_trade_plan_render_id++;

      result.candidate_id=
         plan.candidate_id;

      result.risk_decision_id=
         plan.risk_decision_id;

      result.render_time=
         FTSVisualizationSafeCurrentTime();

      string validation_error="";

      if(!plan.Validate(
            validation_error))
        {
         // Phase 20B: an invalid or incomplete setup must never leave a
         // previously rendered Entry/SL/TP/RR plan visible on the chart.
         string cleanup_error="";

         if(!ClearTradePlanObjects(
               cleanup_error))
           {
            error_message=
               "Visualization trade plan is invalid: "+
               validation_error+
               " Cleanup also failed: "+
               cleanup_error;
           }
         else
           {
            error_message=
               "Visualization trade plan is invalid: "+
               validation_error;
           }

         result.plan_removed=true;
         result.error_message=error_message;
         return(false);
        }

      string synchronization_error="";

      if(!ValidateTradePlanSynchronization(
            plan,
            synchronization_error))
        {
         // A stale setup is treated as non-displayable. Retire all prior
         // trade-plan objects before reporting the synchronization fault.
         string cleanup_error="";

         if(!ClearTradePlanObjects(
               cleanup_error))
           {
            error_message=
               synchronization_error+
               " Cleanup also failed: "+
               cleanup_error;
           }
         else
           {
            error_message=
               synchronization_error;
           }

         result.plan_removed=true;
         result.error_message=error_message;
         return(false);
        }

      if(!ShouldRenderTradePlan(plan))
        {
         string clear_error="";

         if(!ClearTradePlanObjects(
               clear_error))
           {
            error_message=
               clear_error;

            result.error_message=
               error_message;

            return(false);
           }

         result.plan_removed=true;
         result.completed=true;
         result.successful=true;
         result.valid=true;
         result.message=
            "Trade plan is not displayable; existing plan objects removed.";

         Redraw();

         return(true);
        }

      string geometry_error="";

      if(!ValidateTradePlanGeometry(plan,geometry_error))
        {
         error_message="Visualization trade-plan geometry is invalid: "+geometry_error;
         result.error_message=error_message;
         return(false);
        }

      string clear_error="";

      if(!ClearTradePlanObjects(clear_error))
        {
         error_message="Unable to prepare clean Trade Plan renderer: "+clear_error;
         result.error_message=error_message;
         return(false);
        }

      const bool saved_redraw=
         m_config.redraw_after_update;

      m_config.redraw_after_update=false;

      string render_error="";

      const int digits=
         ResolveDigits(
            plan.symbol);

      const color entry_color=
         plan.risk_approved ?
         m_config.entry_line_color :
         EntryPlanColor(plan);

      const string direction_text=
         TradeDirectionText(
            plan.direction);

      const string approval_text=
         TradePlanLifecycleText(plan);

      const color lifecycle_color=
         TradePlanLifecycleColor(plan);

      const double display_r_multiple=
         TradePlanRMultiple(plan);

      const datetime plan_start_time=plan.creation_time;
      const datetime plan_end_time=TradePlanEndTime(plan);

      if(!UpsertTradeLevelSegment(
            FTS_VISUALIZATION_OBJECT_ENTRY_LINE,
            "ACTIVE_ENTRY",
            plan_start_time,
            plan_end_time,
            plan.entry_price,
            entry_color,
            2,
            StringFormat(
               "%s Entry %s | Candidate %I64u",
               direction_text,
               DoubleToString(
                  plan.entry_price,
                  digits),
               plan.candidate_id),
            render_error))
        {
         m_config.redraw_after_update=
            saved_redraw;

         error_message=render_error;
         result.error_message=error_message;

         return(false);
        }

      result.entry_line_rendered=true;

      if(!UpsertTradeLevelLabel(
            "ACTIVE_ENTRY_LABEL",
            plan_end_time,
            plan.entry_price,
            StringFormat("ENTRY  %s  |  %s",
               DoubleToString(plan.entry_price,digits),
               direction_text),
            entry_color,
            render_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message=render_error;
         result.error_message=error_message;
         return(false);
        }

      if(!UpsertTradeLevelSegment(
            FTS_VISUALIZATION_OBJECT_STOP_LOSS_LINE,
            "ACTIVE_STOP_LOSS",
            plan_start_time,
            plan_end_time,
            plan.stop_loss_price,
            m_config.stop_loss_line_color,
            2,
            StringFormat(
               "Stop Loss %s",
               DoubleToString(
                  plan.stop_loss_price,
                  digits)),
            render_error))
        {
         m_config.redraw_after_update=
            saved_redraw;

         error_message=render_error;
         result.error_message=error_message;

         return(false);
        }

      result.stop_loss_line_rendered=true;

      if(!UpsertTradeLevelLabel(
            "ACTIVE_STOP_LOSS_LABEL",
            plan_end_time,
            plan.stop_loss_price,
            "STOP  "+DoubleToString(plan.stop_loss_price,digits),
            m_config.stop_loss_line_color,
            render_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message=render_error;
         result.error_message=error_message;
         return(false);
        }

      for(int tp_index=0;
          tp_index<
             FTS_VISUALIZATION_MAX_TAKE_PROFITS;
          tp_index++)
        {
         SFTSVisualizationTakeProfit target=
            plan.take_profits[tp_index];

         const string tp_key=
            StringFormat(
               "ACTIVE_TP_%d",
               tp_index+1);

         if(!target.enabled)
           {
            string delete_error="";

            if(!DeleteObject(
                  FTS_VISUALIZATION_OBJECT_TAKE_PROFIT_LINE,
                  tp_key,
                  delete_error))
              {
               m_config.redraw_after_update=
                  saved_redraw;

               error_message=delete_error;
               result.error_message=error_message;

               return(false);
              }

            string label_delete_error="";

            if(!DeleteObject(
                  FTS_VISUALIZATION_OBJECT_TRADE_LEVEL_LABEL,
                  StringFormat("ACTIVE_TP_%d_LABEL",tp_index+1),
                  label_delete_error))
              {
               m_config.redraw_after_update=saved_redraw;
               error_message=label_delete_error;
               result.error_message=error_message;
               return(false);
              }

            continue;
           }

         if(!UpsertTradeLevelSegment(
               FTS_VISUALIZATION_OBJECT_TAKE_PROFIT_LINE,
               tp_key,
               plan_start_time,
               plan_end_time,
               target.target_price,
               TakeProfitColor(
                  tp_index+1),
               1,
               StringFormat(
                  "TP%d %s | RR %.2f | Close %.1f%%",
                  tp_index+1,
                  DoubleToString(
                     target.target_price,
                     digits),
                  target.risk_reward_ratio,
                  target.close_percentage),
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=render_error;
            result.error_message=error_message;

            return(false);
           }

         if(!UpsertTradeLevelLabel(
               StringFormat("ACTIVE_TP_%d_LABEL",tp_index+1),
               plan_end_time,
               target.target_price,
               StringFormat(
                  "TP%d  %s  |  %.2fR  |  %.0f%%",
                  tp_index+1,
                  DoubleToString(target.target_price,digits),
                  target.risk_reward_ratio,
                  target.close_percentage),
               TakeProfitColor(tp_index+1),
               render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.take_profit_lines_rendered++;
        }

      if(!UpsertRectangle(
            FTS_VISUALIZATION_OBJECT_RISK_ZONE,
            "ACTIVE_RISK_ZONE",
            plan_start_time,
            plan.entry_price,
            plan_end_time,
            plan.stop_loss_price,
            ZoneDisplayColor(
               m_config.risk_zone_color,
               m_config.risk_zone_opacity_percent),
            true,
            1,
            render_error))
        {
         m_config.redraw_after_update=
            saved_redraw;

         error_message=
            render_error;

         result.error_message=
            error_message;

         return(false);
        }

      result.risk_zone_rendered=true;

      double furthest_target_price=0.0;

      if(FurthestEnabledTarget(
            plan,
            furthest_target_price))
        {
         if(!UpsertRectangle(
               FTS_VISUALIZATION_OBJECT_REWARD_ZONE,
               "ACTIVE_REWARD_ZONE",
               plan_start_time,
               plan.entry_price,
               plan_end_time,
               furthest_target_price,
               ZoneDisplayColor(
                  m_config.reward_zone_color,
                  m_config.reward_zone_opacity_percent),
               true,
               1,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         result.reward_zone_rendered=true;
        }
      else
        {
         string reward_delete_error="";

         if(!DeleteObject(
               FTS_VISUALIZATION_OBJECT_REWARD_ZONE,
               "ACTIVE_REWARD_ZONE",
               reward_delete_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               reward_delete_error;

            result.error_message=
               error_message;

            return(false);
           }
        }

      double point=
         SymbolInfoDouble(
            plan.symbol,
            SYMBOL_POINT);

      if(!MathIsValidNumber(point) ||
         point<=0.0)
         point=0.00001;

      const double risk_distance=
         MathAbs(
            plan.entry_price-
            plan.stop_loss_price);

      const double box_label_price=
         plan.direction==
            FTS_VISUALIZATION_DIRECTION_BUY ?
         plan.entry_price+
            MathMax(
               point*m_config.trade_plan_label_offset_points,
               risk_distance*0.12) :
         plan.entry_price-
            MathMax(
               point*m_config.trade_plan_label_offset_points,
               risk_distance*0.12);

      if(m_config.show_trade_plan_risk_reward_box)
        {
         if(!UpsertChartText(
               FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL,
               "ACTIVE_RR_BOX",
               plan_end_time,
               box_label_price,
               TradePlanRiskRewardText(
                  plan,
                  display_r_multiple,
                  digits),
               lifecycle_color,
               plan.direction==
                  FTS_VISUALIZATION_DIRECTION_BUY ?
               ANCHOR_RIGHT_LOWER :
               ANCHOR_RIGHT_UPPER,
               render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.risk_reward_box_rendered=true;
        }
      else
        {
         string rr_delete_error="";

         if(!DeleteObject(
               FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL,
               "ACTIVE_RR_BOX",
               rr_delete_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=rr_delete_error;
            result.error_message=error_message;
            return(false);
           }
        }

      const double timer_price=
         plan.direction==
            FTS_VISUALIZATION_DIRECTION_BUY ?
         box_label_price+
            MathMax(
               point*m_config.trade_plan_label_offset_points,
               risk_distance*0.10) :
         box_label_price-
            MathMax(
               point*m_config.trade_plan_label_offset_points,
               risk_distance*0.10);

      if(m_config.show_trade_plan_timer)
        {
         if(!UpsertChartText(
               FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL,
               "ACTIVE_TRADE_TIMER",
               plan_end_time,
               timer_price,
               TradePlanTimerText(
                  plan,
                  result.render_time),
               TradePlanTimerColor(
                  plan,
                  result.render_time),
               plan.direction==
                  FTS_VISUALIZATION_DIRECTION_BUY ?
               ANCHOR_RIGHT_LOWER :
               ANCHOR_RIGHT_UPPER,
               render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.timer_rendered=true;
        }
      else
        {
         string timer_delete_error="";

         if(!DeleteObject(
               FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL,
               "ACTIVE_TRADE_TIMER",
               timer_delete_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=timer_delete_error;
            result.error_message=error_message;
            return(false);
           }
        }

      const datetime signal_time=
         plan.creation_time>0 ?
         plan.creation_time :
         FTSVisualizationSafeCurrentTime();

      const double signal_price=
         plan.direction==
            FTS_VISUALIZATION_DIRECTION_BUY ?
         plan.entry_price-
            MathAbs(
               plan.entry_price-
               plan.stop_loss_price)*
            0.15 :
         plan.entry_price+
            MathAbs(
               plan.entry_price-
               plan.stop_loss_price)*
            0.15;

      if(!UpsertChartText(
            FTS_VISUALIZATION_OBJECT_SIGNAL_LABEL,
            "ACTIVE_SIGNAL",
            signal_time,
            signal_price,
            StringFormat(
               "%s  %s",
               direction_text,
               approval_text),
            lifecycle_color,
            plan.direction==
               FTS_VISUALIZATION_DIRECTION_BUY ?
            ANCHOR_UPPER :
            ANCHOR_LOWER,
            render_error))
        {
         m_config.redraw_after_update=
            saved_redraw;

         error_message=render_error;
         result.error_message=error_message;

         return(false);
        }

      result.signal_label_rendered=true;

      string summary=
         StringFormat(
            "PLAN %I64u | %s | %s | VOL %s | RISK %s | R:R 1:%.2f",
            plan.candidate_id,
            direction_text,
            approval_text,
            plan.approved_volume>0.0 ?
               DoubleToString(plan.approved_volume,2) :
               "N/A",
            plan.risk_percent>0.0 ?
               DoubleToString(plan.risk_percent,2)+"%" :
               "N/A",
            display_r_multiple);

      if(StringLen(plan.status_text)>0)
        {
         summary+=" | ";
         summary+=plan.status_text;
        }

      if(plan.risk_vetoed &&
         StringLen(plan.veto_reason)>0)
        {
         summary+=" | ";
         summary+=plan.veto_reason;
        }

      if(m_config.show_trade_plan_metrics)
        {
         const double metrics_price=
            plan.direction==
               FTS_VISUALIZATION_DIRECTION_BUY ?
            plan.stop_loss_price-
               point*
               m_config.trade_plan_label_offset_points :
            plan.stop_loss_price+
               point*
               m_config.trade_plan_label_offset_points;

         if(!UpsertChartText(
               FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL,
               "ACTIVE_TRADE_METRICS",
               plan_end_time,
               metrics_price,
               summary,
               lifecycle_color,
               plan.direction==
                  FTS_VISUALIZATION_DIRECTION_BUY ?
               ANCHOR_RIGHT_UPPER :
               ANCHOR_RIGHT_LOWER,
               render_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               render_error;

            result.error_message=
               error_message;

            return(false);
           }

         result.metrics_label_rendered=true;
         result.summary_label_rendered=true;
        }
      else
        {
         string metrics_delete_error="";

         if(!DeleteObject(
               FTS_VISUALIZATION_OBJECT_TRADE_METRICS_LABEL,
               "ACTIVE_TRADE_METRICS",
               metrics_delete_error))
           {
            m_config.redraw_after_update=
               saved_redraw;

            error_message=
               metrics_delete_error;

            result.error_message=
               error_message;

            return(false);
           }
        }

      m_displayed_candidate_id=
         plan.candidate_id;

      m_config.redraw_after_update=
         saved_redraw;

      Redraw();

      m_statistics.latest_render_time=
         result.render_time;

      string registry_error="";
      if(!FinalizeObjectRegistry(registry_error))
        {
         error_message="Visualization registry finalization failed: "+registry_error;
         result.error_message=error_message;
         return(false);
        }

      result.completed=true;
      result.successful=true;
      result.valid=true;
      result.message=
         StringFormat(
            "Trade plan %I64u rendered | TP=%d | RR box=%s | Timer=%s.",
            plan.candidate_id,
            result.take_profit_lines_rendered,
            result.risk_reward_box_rendered ? "YES" : "NO",
            result.timer_rendered ? "YES" : "NO");

      result.error_message="";

      m_last_error="";
      m_statistics.last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Remove Entry/SL/TP visualization explicitly.                   |
   //+------------------------------------------------------------------+
   bool ClearTradePlan(
      string &error_message)
     {
      if(!ClearTradePlanObjects(
            error_message))
         return(false);

      Redraw();

      return(true);
     }

   ulong DisplayedCandidateId()
     {
      return(m_displayed_candidate_id);
     }

   //+------------------------------------------------------------------+
   //| Render runtime dashboard and safety gates.                     |
   //+------------------------------------------------------------------+
   //+------------------------------------------------------------------+
   //| Format one optional price for the runtime dashboard.            |
   //+------------------------------------------------------------------+
   string DashboardPriceText(
      const double price,
      const int digits)
     {
      if(!MathIsValidNumber(price) ||
         price<=0.0)
         return("N/A");

      return(
         DoubleToString(
            price,
            digits));
     }

   //+------------------------------------------------------------------+
   //| Format one optional volume value.                               |
   //+------------------------------------------------------------------+
   string DashboardVolumeText(
      const double volume)
     {
      if(!MathIsValidNumber(volume) ||
         volume<=0.0)
         return("N/A");

      return(
         StringFormat(
            "%.2f lots",
            volume));
     }

   //+------------------------------------------------------------------+
   //| Format one optional percentage value.                           |
   //+------------------------------------------------------------------+
   string DashboardPercentText(
      const double percentage)
     {
      if(!MathIsValidNumber(percentage) ||
         percentage<=0.0)
         return("N/A");

      return(
         StringFormat(
            "%.2f%%",
            percentage));
     }

   //+------------------------------------------------------------------+
   //| Format one optional R-multiple.                                 |
   //+------------------------------------------------------------------+
   string DashboardRMultipleText(
      const double r_multiple)
     {
      if(!MathIsValidNumber(r_multiple) ||
         r_multiple<=0.0)
         return("N/A");

      return(
         StringFormat(
            "%.2f R",
            r_multiple));
     }

   //+------------------------------------------------------------------+
   //| Resolve the dashboard color for a displayed direction.          |
   //+------------------------------------------------------------------+
   color DashboardDirectionColor(
      const ENUM_FTS_VISUALIZATION_TRADE_DIRECTION direction)
     {
      if(direction==
            FTS_VISUALIZATION_DIRECTION_BUY)
         return(clrLimeGreen);

      if(direction==
            FTS_VISUALIZATION_DIRECTION_SELL)
         return(clrOrangeRed);

      return(clrSilver);
     }

   //+------------------------------------------------------------------+
   //| Return a compact dashboard value color for text status.        |
   //+------------------------------------------------------------------+
   color DashboardTextStatusColor(
      const string value)
     {
      string normalized=value;
      StringTrimLeft(normalized);
      StringTrimRight(normalized);
      StringToUpper(normalized);

      if(StringFind(normalized,"ERROR")>=0 ||
         StringFind(normalized,"FAILED")>=0 ||
         StringFind(normalized,"BLOCKED")>=0 ||
         StringFind(normalized,"VETO")>=0 ||
         StringFind(normalized,"CLOSED")>=0 ||
         StringFind(normalized,"UNHEALTHY")>=0 ||
         StringFind(normalized,"DISABLED")>=0)
         return(m_dashboard_theme.blocked_value);

      if(StringFind(normalized,"WAIT")>=0 ||
         StringFind(normalized,"PENDING")>=0 ||
         StringFind(normalized,"DEGRADED")>=0 ||
         StringFind(normalized,"UNKNOWN")>=0 ||
         StringFind(normalized,"N/A")>=0)
         return(m_dashboard_theme.warning_value);

      if(StringFind(normalized,"BUY")>=0 ||
         StringFind(normalized,"BULLISH")>=0 ||
         StringFind(normalized,"ACTIVE")>=0 ||
         StringFind(normalized,"APPROVED")>=0 ||
         StringFind(normalized,"READY")>=0 ||
         StringFind(normalized,"OPEN")>=0 ||
         StringFind(normalized,"RUNNING")>=0 ||
         StringFind(normalized,"HEALTHY")>=0 ||
         StringFind(normalized,"ENABLED")>=0 ||
         StringFind(normalized,"AVAILABLE")>=0)
         return(m_dashboard_theme.healthy_value);

      if(StringFind(normalized,"SELL")>=0 ||
         StringFind(normalized,"BEARISH")>=0)
         return(m_dashboard_theme.blocked_value);

      return(m_dashboard_theme.neutral_value);
     }

   //+------------------------------------------------------------------+
   //| Build a single compact dashboard field line.                    |
   //+------------------------------------------------------------------+
   string DashboardFieldLine(
      const string label_text,
      const string value_text)
     {
      return(label_text+": "+value_text);
     }

   //+------------------------------------------------------------------+
   //| Return explicit timeframe text without PERIOD_CURRENT.          |
   //+------------------------------------------------------------------+
   string DashboardTimeframeText(
      const ENUM_TIMEFRAMES timeframe)
     {
      string value=EnumToString(timeframe);

      if(StringFind(value,"PERIOD_")==0)
         value=StringSubstr(value,7);

      if(StringLen(value)==0)
         value="N/A";

      return(value);
     }

   //+------------------------------------------------------------------+
   //| Return compact engine-health text.                              |
   //+------------------------------------------------------------------+
   string DashboardEngineHealthText(
      SFTSVisualizationRuntimeStatus &status)
     {
      return(
         StringFormat(
            "%d/%d",
            status.healthy_engine_count,
            status.required_engine_count));
     }

   //+------------------------------------------------------------------+
   //| Return compact spread text from the committed runtime status.   |
   //+------------------------------------------------------------------+
   string DashboardSpreadText(
      SFTSVisualizationRuntimeStatus &status)
     {
      if(!status.spread_available)
         return("N/A");

      return(
         StringFormat(
            "%.1f",
            status.current_spread_points));
     }

   //+------------------------------------------------------------------+
   //| Return compact trade-state text.                                |
   //+------------------------------------------------------------------+
   string DashboardTradeStateText(
      SFTSVisualizationRuntimeStatus &status)
     {
      if(status.trade_state_available &&
         StringLen(status.trade_state)>0)
         return(status.trade_state);

      if(status.active_trade_exists)
         return("ACTIVE");

      if(status.active_candidate_id>0)
         return("PLAN READY");

      return("IDLE");
     }

   //+------------------------------------------------------------------+
   //| Return compact candidate identifier text.                       |
   //+------------------------------------------------------------------+
   string DashboardCandidateText(
      SFTSVisualizationRuntimeStatus &status)
     {
      if(status.active_candidate_id==0)
         return("NONE");

      return(
         StringFormat(
            "#%I64u",
            status.active_candidate_id));
     }

   //+------------------------------------------------------------------+
   //| Return configured TP-state text without claiming TP execution.  |
   //+------------------------------------------------------------------+
   string DashboardTakeProfitStateText(
      const int target_index,
      const double target_price,
      const int digits)
     {
      if(!MathIsValidNumber(target_price) ||
         target_price<=0.0)
         return(
            StringFormat(
               "TP%d --",
               target_index));

      return(
         StringFormat(
            "TP%d %s",
            target_index,
            DoubleToString(target_price,digits)));
     }

   //+------------------------------------------------------------------+
   //| Return authoritative market-snapshot availability text.         |
   //+------------------------------------------------------------------+
   string DashboardSnapshotStateText(
      SFTSVisualizationRuntimeStatus &status)
     {
      return(
         status.market_snapshot_available ?
         "AVAILABLE" :
         "WAITING");
     }

   //+------------------------------------------------------------------+
   //| Create or update one compact dashboard rectangle.               |
   //+------------------------------------------------------------------+
   bool UpsertDashboardBox(
      const string logical_key,
      const int x_distance,
      const int y_distance,
      const int box_width,
      const int box_height,
      const color background_color,
      const color border_color,
      string &error_message)
     {
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message="Visualization Engine is not running.";
         return(false);
        }

      if(StringLen(logical_key)==0 ||
         x_distance<0 ||
         y_distance<0 ||
         box_width<=0 ||
         box_height<=0)
        {
         error_message="Compact dashboard box geometry is invalid.";
         return(false);
        }

      const string object_name=
         BuildObjectName(
            FTS_VISUALIZATION_OBJECT_DASHBOARD_BACKGROUND,
            logical_key);

      const long chart_id=EffectiveChartId();
      const bool exists=
         ObjectFind(chart_id,object_name)>=0;

      m_statistics.object_create_attempts++;

      if(!exists)
        {
         ResetLastError();

         if(!ObjectCreate(
               chart_id,
               object_name,
               OBJ_RECTANGLE_LABEL,
               m_config.subwindow,
               0,
               0))
           {
            error_message=
               StringFormat(
                  "Unable to create compact dashboard box %s. Error=%d.",
                  object_name,
                  GetLastError());
            return(false);
           }
        }

      if(!ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_CORNER,
            m_config.dashboard_corner) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_XDISTANCE,
            x_distance) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_YDISTANCE,
            y_distance) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_XSIZE,
            box_width) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_YSIZE,
            box_height) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_BGCOLOR,
            background_color) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_BORDER_TYPE,
            BORDER_FLAT) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_BORDER_COLOR,
            border_color) ||
         !ObjectSetInteger(
            chart_id,
            object_name,
            OBJPROP_ZORDER,
            1))
        {
         error_message=
            StringFormat(
               "Unable to configure compact dashboard box %s. Error=%d.",
               object_name,
               GetLastError());
         return(false);
        }

      string property_error="";

      if(!ApplyCommonProperties(
            object_name,
            border_color,
            false,
            m_config.hidden_objects,
            true,
            property_error))
        {
         error_message=property_error;
         return(false);
        }

      if(!RegisterObject(
            object_name,
            logical_key,
            OBJ_RECTANGLE_LABEL,
            FTS_VISUALIZATION_OBJECT_DASHBOARD_BACKGROUND,
            error_message))
         return(false);

      if(exists)
         m_statistics.objects_updated++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Upsert one compact dashboard title.                             |
   //+------------------------------------------------------------------+
   bool UpsertCompactDashboardTitle(
      const string logical_key,
      const string text,
      const int x_distance,
      const int y_distance,
      const ENUM_ANCHOR_POINT anchor,
      const color text_color,
      string &error_message)
     {
      return(
         UpsertDashboardCell(
            logical_key,
            text,
            x_distance,
            y_distance,
            anchor,
            text_color,
            m_dashboard_theme.title_font_size,
            FTS_VISUALIZATION_OBJECT_DASHBOARD_TITLE,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Upsert one compact dashboard body line.                         |
   //+------------------------------------------------------------------+
   bool UpsertCompactDashboardLine(
      const string logical_key,
      const string text,
      const int x_distance,
      const int y_distance,
      const color text_color,
      string &error_message)
     {
      return(
         UpsertDashboardCell(
            logical_key,
            text,
            x_distance,
            y_distance,
            ANCHOR_LEFT_UPPER,
            text_color,
            m_dashboard_theme.body_font_size,
            FTS_VISUALIZATION_OBJECT_DASHBOARD_TEXT,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Render one compact three-line dashboard card.                   |
   //+------------------------------------------------------------------+
   bool RenderCompactDashboardCard(
      const string logical_key,
      const string title,
      const int column_index,
      const int card_row_index,
      const string line_1,
      const color line_1_color,
      const string line_2,
      const color line_2_color,
      const string line_3,
      const color line_3_color,
      int &label_count,
      string &error_message)
     {
      error_message="";

      const int panel_x=DashboardPanelX(column_index);
      const int panel_y=DashboardPanelY(card_row_index);
      const int panel_width=DashboardPanelWidth(column_index);

      if(panel_width<=0)
        {
         error_message="Compact dashboard card width is invalid.";
         return(false);
        }

      if(!UpsertDashboardBox(
            "D4_CARD_"+logical_key,
            panel_x,
            panel_y,
            panel_width,
            m_dashboard_layout.card_height,
            m_dashboard_theme.card_background,
            m_dashboard_theme.card_border,
            error_message))
         return(false);

      if(!UpsertCompactDashboardTitle(
            "D4_TITLE_"+logical_key,
            title,
            DashboardCardTitleX(column_index),
            DashboardCardTitleY(card_row_index),
            ANCHOR_LEFT_UPPER,
            m_dashboard_theme.section_text,
            error_message))
         return(false);

      label_count++;

      if(!UpsertCompactDashboardLine(
            "D4_LINE1_"+logical_key,
            line_1,
            DashboardCardLineX(column_index),
            DashboardCardLineY(card_row_index,0),
            line_1_color,
            error_message))
         return(false);

      label_count++;

      if(!UpsertCompactDashboardLine(
            "D4_LINE2_"+logical_key,
            line_2,
            DashboardCardLineX(column_index),
            DashboardCardLineY(card_row_index,1),
            line_2_color,
            error_message))
         return(false);

      label_count++;

      if(!UpsertCompactDashboardLine(
            "D4_LINE3_"+logical_key,
            line_3,
            DashboardCardLineX(column_index),
            DashboardCardLineY(card_row_index,2),
            line_3_color,
            error_message))
         return(false);

      label_count++;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Render the compact institutional runtime dashboard.             |
   //+------------------------------------------------------------------+
   //+------------------------------------------------------------------+
   //| Build deterministic compact-dashboard presentation signature.   |
   //+------------------------------------------------------------------+
   string DashboardPayloadSignature(
      SFTSVisualizationRuntimeStatus &status)
     {
      string signature="";

      signature+=status.symbol;
      signature+="|"+IntegerToString((int)status.timeframe);
      signature+="|"+status.system_state;
      signature+="|"+IntegerToString((int)status.health);
      signature+="|"+IntegerToString(status.required_engine_count);
      signature+="|"+IntegerToString(status.healthy_engine_count);
      signature+="|"+IntegerToString(status.degraded_engine_count);
      signature+="|"+IntegerToString(status.unhealthy_engine_count);
      signature+="|"+DoubleToString(status.current_spread_points,2);
      signature+="|"+IntegerToString((int)status.spread_available);
      signature+="|"+IntegerToString((int)status.trend_available);
      signature+="|"+IntegerToString((int)status.market_snapshot_available);
      signature+="|"+IntegerToString((int)status.market_bias);
      signature+="|"+IntegerToString(status.structure_marker_count);
      signature+="|"+IntegerToString(status.order_block_count);
      signature+="|"+IntegerToString(status.liquidity_level_count);
      signature+="|"+IntegerToString((int)status.trade_state_available);
      signature+="|"+status.trade_state;
      signature+="|"+IntegerToString((int)status.displayed_direction);
      signature+="|"+DoubleToString(status.displayed_entry_price,10);
      signature+="|"+DoubleToString(status.displayed_stop_loss_price,10);
      signature+="|"+DoubleToString(status.displayed_take_profit_price,10);
      signature+="|"+DoubleToString(status.displayed_take_profit_2_price,10);
      signature+="|"+DoubleToString(status.displayed_take_profit_3_price,10);
      signature+="|"+DoubleToString(status.displayed_position_volume,8);
      signature+="|"+DoubleToString(status.displayed_risk_percent,4);
      signature+="|"+DoubleToString(status.displayed_r_multiple,4);
      signature+="|"+IntegerToString((int)status.risk_percent_available);
      signature+="|"+IntegerToString((int)status.position_volume_available);
      signature+="|"+IntegerToString((int)status.market_analysis_gate_open);
      signature+="|"+IntegerToString((int)status.active_trade_exists);
      signature+="|"+IntegerToString((int)status.active_candidate_id);
      signature+="|"+status.confirmation_status;
      signature+="|"+status.entry_status;
      signature+="|"+status.risk_status;
      signature+="|"+status.execution_status;
      signature+="|"+IntegerToString(
         FTS_VISUALIZATION_DASHBOARD_FRAMEWORK_GENERATION);

      return(signature);
     }

   //+------------------------------------------------------------------+
   //| Fail one compact-dashboard render transaction closed.           |
   //+------------------------------------------------------------------+
   bool FailDashboardRenderTransaction(
      const bool saved_redraw,
      const string failure_message,
      SFTSVisualizationDashboardResult &result,
      string &error_message)
     {
      string cleanup_error="";

      m_config.redraw_after_update=false;

      const bool cleanup_successful=
         ClearRegisteredDashboardObjects(cleanup_error);

      ResetDashboardRendererState(true);
      m_config.redraw_after_update=saved_redraw;

      if(cleanup_successful)
         error_message=failure_message;
      else
        {
         error_message=
            failure_message+
            " Dashboard rollback cleanup failed: "+
            cleanup_error;

         RecordFailure(error_message);
        }

      result.completed=true;
      result.successful=false;
      result.valid=true;
      result.error_message=error_message;
      result.message=
         "Compact dashboard render transaction failed closed.";

      Redraw();
      return(false);
     }

   bool RenderRuntimeDashboard(
      SFTSVisualizationRuntimeStatus &status,
      SFTSVisualizationDashboardResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_running ||
         !m_operational)
        {
         error_message="Visualization Engine is not running.";
         result.error_message=error_message;
         return(false);
        }

      string validation_error="";

      if(!status.Validate(validation_error))
        {
         error_message=
            "Visualization runtime status is invalid: "+
            validation_error;
         result.error_message=error_message;
         return(false);
        }

      string synchronization_error="";

      if(!ValidateDashboardSynchronization(
            status,
            synchronization_error))
        {
         error_message=synchronization_error;
         result.error_message=error_message;
         return(false);
        }

      if(m_next_dashboard_render_id==0)
        {
         error_message=
            "Visualization dashboard render identifier overflow.";
         result.error_message=error_message;
         return(false);
        }

      result.render_id=m_next_dashboard_render_id++;
      result.render_time=FTSVisualizationSafeCurrentTime();

      const string payload_signature=
         DashboardPayloadSignature(status);

      const bool saved_redraw=
         m_config.redraw_after_update;

      m_config.redraw_after_update=false;

      string render_error="";

      if(!PrepareDashboardFramework(render_error))
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));

      if(!m_dashboard_refresh.full_rebuild_required &&
         m_dashboard_refresh.framework_initialized &&
         m_dashboard_refresh.last_payload_signature==
            payload_signature)
        {
         string unchanged_registry_error="";

         if(!ValidateCompactDashboardRegistry(
               unchanged_registry_error))
            return(
               FailDashboardRenderTransaction(
                  saved_redraw,
                  "Unchanged dashboard registry validation failed: "+
                  unchanged_registry_error,
                  result,
                  error_message));

         m_config.redraw_after_update=saved_redraw;

         m_statistics.objects_unchanged+=
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_OBJECT_COUNT;
         m_statistics.latest_render_time=result.render_time;
         m_last_dashboard_evaluation_time=status.evaluation_time;

         m_dashboard_refresh.refresh_sequence++;
         m_dashboard_refresh.last_evaluation_time=
            status.evaluation_time;
         m_dashboard_refresh.last_render_time=
            result.render_time;
         m_dashboard_refresh.last_candidate_id=
            status.active_candidate_id;

         result.labels_rendered=
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_TITLE_COUNT+
            FTS_VISUALIZATION_DASHBOARD_EXPECTED_TEXT_COUNT;
         result.background_rendered=true;
         result.title_rendered=true;
         result.status_rendered=true;
         result.gates_rendered=true;
         result.permissions_rendered=true;
         result.engine_counts_rendered=true;
         result.diagnostics_rendered=true;
         result.completed=true;
         result.successful=true;
         result.valid=true;
         result.message=
            "Compact institutional runtime dashboard unchanged; object writes skipped.";
         result.error_message="";

         m_last_error="";
         m_statistics.last_error="";
         return(true);
        }

      if(m_dashboard_refresh.full_rebuild_required)
        {
         if(!ClearRegisteredDashboardObjects(render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         if(!BuildDashboardLayout(render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         m_dashboard_refresh.framework_initialized=true;
         m_dashboard_refresh.framework_generation=
            FTS_VISUALIZATION_DASHBOARD_FRAMEWORK_GENERATION;
        }

      if(!UpsertDashboardBox(
            "D4_OUTER_PANEL",
            m_dashboard_layout.panel_x,
            m_dashboard_layout.panel_y,
            m_dashboard_layout.panel_width,
            m_dashboard_layout.panel_height,
            m_dashboard_theme.panel_background,
            m_dashboard_theme.panel_border,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      result.background_rendered=true;

      if(!UpsertDashboardBox(
            "D4_HEADER_BOX",
            m_dashboard_layout.header_x,
            m_dashboard_layout.header_y,
            m_dashboard_layout.header_width,
            m_dashboard_layout.header_height,
            m_dashboard_theme.header_background,
            m_dashboard_theme.separator_color,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      if(!UpsertDashboardBox(
            "D4_FOOTER_BOX",
            m_dashboard_layout.footer_x,
            m_dashboard_layout.footer_y,
            m_dashboard_layout.footer_width,
            m_dashboard_layout.footer_height,
            m_dashboard_theme.footer_background,
            m_dashboard_theme.separator_color,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      const int digits=ResolveDigits(status.symbol);
      const string timeframe_text=
         DashboardTimeframeText(status.timeframe);
      const string health_text=
         HealthText(status.health);
      const string engine_health_text=
         DashboardEngineHealthText(status);
      const string spread_text=
         DashboardSpreadText(status);
      const string trade_state_text=
         DashboardTradeStateText(status);
      const string snapshot_state_text=
         DashboardSnapshotStateText(status);

      const string header_left=
         StringFormat(
            "Failure_To_Success v%d.%d.%d",
            FTS_VISUALIZATION_VERSION_MAJOR,
            FTS_VISUALIZATION_VERSION_MINOR,
            FTS_VISUALIZATION_VERSION_PATCH);

      const string header_right=
         StringFormat(
            "%s | Engines %s | %s %s | Spread %s",
            health_text,
            engine_health_text,
            status.symbol,
            timeframe_text,
            spread_text);

      int label_count=0;

      if(!UpsertCompactDashboardTitle(
            "D4_HEADER_LEFT",
            header_left,
            DashboardHeaderLeftX(),
            DashboardHeaderTopY(),
            ANCHOR_LEFT_UPPER,
            m_dashboard_theme.header_text,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      label_count++;

      if(!UpsertCompactDashboardTitle(
            "D4_HEADER_RIGHT",
            header_right,
            DashboardHeaderRightX(),
            DashboardHeaderTopY(),
            ANCHOR_RIGHT_UPPER,
            HealthColor(status.health),
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      label_count++;
      result.title_rendered=true;

      const string market_line_1=
         DashboardFieldLine(
            "Trend",
            status.trend_available ?
               MarketBiasText(status.market_bias) :
               "WAITING");

      const string market_line_2=
         DashboardFieldLine(
            "Bias",
            status.market_snapshot_available ?
               MarketBiasText(status.market_bias) :
               "WAITING");

      const string market_line_3=
         DashboardFieldLine(
            "Structure",
            StringFormat(
               "%d markers",
               status.structure_marker_count));

      if(!RenderCompactDashboardCard(
            "MARKET",
            "MARKET",
            0,
            0,
            market_line_1,
            MarketBiasColor(status.market_bias),
            market_line_2,
            MarketBiasColor(status.market_bias),
            market_line_3,
            m_dashboard_theme.information_value,
            label_count,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      const string trade_line_1=
         DashboardFieldLine(
            "State",
            StringFormat(
               "%s %s",
               RuntimeDirectionText(status.displayed_direction),
               trade_state_text));

      const string trade_line_2=
         DashboardFieldLine(
            "Entry",
            DashboardPriceText(
               status.displayed_entry_price,
               digits));

      const string trade_line_3=
         DashboardFieldLine(
            "SL",
            DashboardPriceText(
               status.displayed_stop_loss_price,
               digits));

      if(!RenderCompactDashboardCard(
            "TRADE",
            "TRADE",
            1,
            0,
            trade_line_1,
            DashboardTextStatusColor(trade_state_text),
            trade_line_2,
            DashboardDirectionColor(status.displayed_direction),
            trade_line_3,
            m_dashboard_theme.blocked_value,
            label_count,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      const string risk_line_1=
         DashboardFieldLine(
            "Risk",
            status.risk_percent_available ?
               DashboardPercentText(
                  status.displayed_risk_percent) :
               "N/A");

      const string risk_line_2=
         DashboardFieldLine(
            "RR",
            DashboardRMultipleText(
               status.displayed_r_multiple));

      const string risk_line_3=
         DashboardFieldLine(
            "Position",
            status.position_volume_available ?
               DashboardVolumeText(
                  status.displayed_position_volume) :
               "N/A");

      if(!RenderCompactDashboardCard(
            "RISK",
            "RISK",
            2,
            0,
            risk_line_1,
            DashboardTextStatusColor(risk_line_1),
            risk_line_2,
            m_dashboard_theme.information_value,
            risk_line_3,
            m_dashboard_theme.neutral_value,
            label_count,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      const string order_block_line_1=
         DashboardFieldLine(
            "Count",
            IntegerToString(
               status.order_block_count));

      const string order_block_line_2=
         DashboardFieldLine(
            "Snapshot",
            snapshot_state_text);

      const string order_block_line_3=
         DashboardFieldLine(
            "Gate",
            GateText(
               status.market_analysis_gate_open));

      if(!RenderCompactDashboardCard(
            "ORDER_BLOCK",
            "ORDER BLOCK",
            0,
            1,
            order_block_line_1,
            m_dashboard_theme.information_value,
            order_block_line_2,
            DashboardTextStatusColor(snapshot_state_text),
            order_block_line_3,
            GateColor(status.market_analysis_gate_open),
            label_count,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      const string fvg_line_1=
         DashboardFieldLine(
            "Snapshot",
            snapshot_state_text);

      const string fvg_line_2=
         DashboardFieldLine(
            "Source",
            "COMMITTED");

      const string fvg_line_3=
         DashboardFieldLine(
            "Gate",
            GateText(
               status.market_analysis_gate_open));

      if(!RenderCompactDashboardCard(
            "FVG",
            "FAIR VALUE GAP",
            1,
            1,
            fvg_line_1,
            DashboardTextStatusColor(snapshot_state_text),
            fvg_line_2,
            m_dashboard_theme.information_value,
            fvg_line_3,
            GateColor(status.market_analysis_gate_open),
            label_count,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      const string liquidity_line_1=
         DashboardFieldLine(
            "Count",
            IntegerToString(
               status.liquidity_level_count));

      const string liquidity_line_2=
         DashboardFieldLine(
            "Snapshot",
            snapshot_state_text);

      const string liquidity_line_3=
         DashboardFieldLine(
            "Gate",
            GateText(
               status.market_analysis_gate_open));

      if(!RenderCompactDashboardCard(
            "LIQUIDITY",
            "LIQUIDITY",
            2,
            1,
            liquidity_line_1,
            m_dashboard_theme.information_value,
            liquidity_line_2,
            DashboardTextStatusColor(snapshot_state_text),
            liquidity_line_3,
            GateColor(status.market_analysis_gate_open),
            label_count,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      const string footer_left=
         StringFormat(
            "PLAN %s | %s | %s | %s",
            DashboardCandidateText(status),
            DashboardTakeProfitStateText(
               1,
               status.displayed_take_profit_price,
               digits),
            DashboardTakeProfitStateText(
               2,
               status.displayed_take_profit_2_price,
               digits),
            DashboardTakeProfitStateText(
               3,
               status.displayed_take_profit_3_price,
               digits));

      const string footer_right=
         StringFormat(
            "CONF %s | ENTRY %s | RISK %s | EXEC %s",
            status.confirmation_status,
            status.entry_status,
            status.risk_status,
            status.execution_status);

      if(!UpsertCompactDashboardLine(
            "D4_FOOTER_LEFT",
            footer_left,
            DashboardFooterLeftX(),
            DashboardFooterTextY(),
            status.active_candidate_id>0 ?
               m_dashboard_theme.information_value :
               m_dashboard_theme.neutral_value,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      label_count++;

      if(!UpsertDashboardCell(
            "D4_FOOTER_RIGHT",
            footer_right,
            DashboardFooterRightX(),
            DashboardFooterTextY(),
            ANCHOR_RIGHT_UPPER,
            DashboardTextStatusColor(
               status.execution_status),
            m_dashboard_theme.body_font_size,
            FTS_VISUALIZATION_OBJECT_DASHBOARD_TEXT,
            render_error))
        {
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               render_error,
               result,
               error_message));
        }

      label_count++;

      result.labels_rendered=label_count;
      result.status_rendered=true;
      result.gates_rendered=true;
      result.permissions_rendered=true;
      result.engine_counts_rendered=true;
      result.diagnostics_rendered=true;

      m_statistics.latest_render_time=result.render_time;
      m_last_dashboard_evaluation_time=status.evaluation_time;

      m_dashboard_refresh.refresh_sequence++;
      m_dashboard_refresh.last_evaluation_time=
         status.evaluation_time;
      m_dashboard_refresh.last_render_time=
         result.render_time;
      m_dashboard_refresh.last_candidate_id=
         status.active_candidate_id;
      m_dashboard_refresh.full_rebuild_required=false;

      string registry_error="";

      if(!FinalizeObjectRegistry(registry_error))
         return(
            FailDashboardRenderTransaction(
               saved_redraw,
               "Compact dashboard registry finalization failed: "+
               registry_error,
               result,
               error_message));

      m_dashboard_refresh.last_payload_signature=
         payload_signature;

      m_config.redraw_after_update=saved_redraw;
      Redraw();

      result.completed=true;
      result.successful=true;
      result.valid=true;
      result.message=
         "Compact institutional runtime dashboard rendered.";
      result.error_message="";

      m_last_error="";
      m_statistics.last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Render authoritative executed-position lifecycle state.        |
   //+------------------------------------------------------------------+
   bool RenderPositionLifecycle(
      SFTSVisualizationPositionSnapshot &snapshot,
      SFTSVisualizationPositionResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_running || !m_operational)
        {
         error_message="Visualization Engine is not running.";
         return(false);
        }

      string validation_error="";
      if(!snapshot.Validate(validation_error))
        {
         error_message="Position visualization snapshot is invalid: "+
            validation_error;
         result.error_message=error_message;
         return(false);
        }

      const long active_chart_id=
         EffectiveChartId();

      const string active_chart_symbol=
         ChartSymbol(
            active_chart_id);

      const ENUM_TIMEFRAMES active_chart_timeframe=
         (ENUM_TIMEFRAMES)ChartPeriod(
            active_chart_id);

      if(snapshot.symbol!=active_chart_symbol ||
         snapshot.timeframe!=active_chart_timeframe)
        {
         error_message=
            "Position snapshot does not match the configured chart context.";
         result.error_message=error_message;
         return(false);
        }

      string synchronization_error="";
      if(!ValidatePositionSynchronization(snapshot,synchronization_error))
        {
         error_message=synchronization_error;
         result.error_message=error_message;
         return(false);
        }

      if(m_next_position_render_id==0)
        {
         error_message="Position visualization render identifier overflow.";
         return(false);
        }

      result.render_id=m_next_position_render_id++;
      result.position_id=snapshot.position_id;
      result.lifecycle_id=snapshot.lifecycle_id;
      result.render_time=FTSVisualizationSafeCurrentTime();

      const bool position_replacement=
         m_displayed_position_id>0 &&
         snapshot.position_id!=m_displayed_position_id;

      if(position_replacement)
        {
         string clear_error="";

         if(!ClearPositionObjects(clear_error))
           {
            error_message=
               "Unable to replace executed-position renderer: "+
               clear_error;

            result.error_message=error_message;
            return(false);
           }

         m_statistics.position_full_rebuilds++;
        }
      else
         m_statistics.position_incremental_updates++;

      m_statistics.render_transactions++;

      const bool saved_redraw=m_config.redraw_after_update;
      m_config.redraw_after_update=false;

      const datetime end_time=PositionDisplayEndTime(snapshot);
      const int digits=ResolveDigits(snapshot.symbol);
      const color direction_color=
         snapshot.direction==FTS_VISUALIZATION_DIRECTION_BUY ?
         clrLimeGreen : clrTomato;

      string render_error="";

      if(!UpsertPositionMarker(
            FTS_VISUALIZATION_OBJECT_POSITION_ENTRY_MARKER,
            "EXECUTED_ENTRY",
            snapshot.open_time,
            snapshot.open_price,
            StringFormat("%s EXECUTED  %s",
               snapshot.direction==FTS_VISUALIZATION_DIRECTION_BUY ?
               "BUY" : "SELL",
               DoubleToString(snapshot.open_price,digits)),
            direction_color,
            snapshot.direction==FTS_VISUALIZATION_DIRECTION_BUY ?
               ANCHOR_LOWER : ANCHOR_UPPER,
            render_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message=render_error;
         result.error_message=error_message;
         return(false);
        }

      result.entry_marker_rendered=true;

      if(snapshot.current_stop_loss>0.0)
        {
         if(!UpsertPositionLevel(
               "ACTIVE_SL",snapshot.open_time,end_time,
               snapshot.current_stop_loss,
               "ACTIVE SL  "+
                  DoubleToString(snapshot.current_stop_loss,digits),
               m_config.stop_loss_line_color,render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.active_levels_rendered++;
        }

      double targets[3];
      targets[0]=snapshot.take_profit_1;
      targets[1]=snapshot.take_profit_2;
      targets[2]=snapshot.take_profit_3;

      for(int index=0;index<3;index++)
        {
         if(targets[index]<=0.0)
            continue;

         if(!UpsertPositionLevel(
               StringFormat("ACTIVE_TP_%d",index+1),
               snapshot.open_time,end_time,targets[index],
               StringFormat("ACTIVE TP%d  %s",
                  index+1,DoubleToString(targets[index],digits)),
               TakeProfitColor(index+1),render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.active_levels_rendered++;
        }

      if(snapshot.break_even_active && snapshot.current_stop_loss>0.0)
        {
         if(!UpsertPositionMarker(
               FTS_VISUALIZATION_OBJECT_POSITION_LEVEL_LABEL,
               "BREAK_EVEN",end_time,snapshot.current_stop_loss,
               "BE ACTIVE",clrDeepSkyBlue,ANCHOR_RIGHT,render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.break_even_rendered=true;
        }

      if(snapshot.trailing_stop_active)
        {
         if(!UpsertPositionLevel(
               "TRAILING_STOP",snapshot.open_time,end_time,
               snapshot.trailing_stop_price,
               "TRAILING SL  "+
                  DoubleToString(snapshot.trailing_stop_price,digits),
               clrDeepSkyBlue,render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.trailing_stop_rendered=true;
        }

      for(int index=0;index<snapshot.partial_close_count;index++)
        {
         SFTSVisualizationPartialCloseRecord partial=
            snapshot.partial_closes[index];

         if(!UpsertPositionMarker(
               FTS_VISUALIZATION_OBJECT_POSITION_PARTIAL_MARKER,
               StringFormat("PARTIAL_%I64u",partial.event_id),
               partial.execution_time,partial.execution_price,
               StringFormat("PC%d  %.2f lots",
                  index+1,partial.closed_volume),
               clrGold,ANCHOR_CENTER,render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.partial_close_markers_rendered++;
        }

      if(snapshot.closed)
        {
         string close_text="CLOSED";
         if(StringLen(snapshot.close_reason)>0)
           {
            close_text+=" - ";
            close_text+=snapshot.close_reason;
           }

         if(!UpsertPositionMarker(
               FTS_VISUALIZATION_OBJECT_POSITION_CLOSE_MARKER,
               "POSITION_CLOSE",snapshot.close_time,snapshot.close_price,
               close_text,
               snapshot.realized_profit>=0.0 ? clrLimeGreen : clrTomato,
               ANCHOR_CENTER,render_error))
           {
            m_config.redraw_after_update=saved_redraw;
            error_message=render_error;
            result.error_message=error_message;
            return(false);
           }

         result.close_marker_rendered=true;
        }

      string metrics=StringFormat(
         "Position %I64u | %s | Volume %.2f/%.2f | Float %.2f | Realized %.2f",
         snapshot.position_id,
         StringLen(snapshot.lifecycle_state)>0 ?
            snapshot.lifecycle_state :
            (snapshot.closed ? "CLOSED" : "ACTIVE"),
         snapshot.current_volume,snapshot.initial_volume,
         snapshot.floating_profit,snapshot.realized_profit);

      if(snapshot.recovered)
         metrics+=" | RECOVERED";

      if(!UpsertPositionMarker(
            FTS_VISUALIZATION_OBJECT_POSITION_METRICS_LABEL,
            "POSITION_METRICS",end_time,
            snapshot.closed ? snapshot.close_price : snapshot.open_price,
            metrics,
            snapshot.closed ?
               (snapshot.realized_profit>=0.0 ? clrLimeGreen : clrTomato) :
               clrWhite,
            ANCHOR_RIGHT,render_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message=render_error;
         result.error_message=error_message;
         return(false);
        }

      result.metrics_rendered=true;

      string prune_error="";

      if(!PruneStalePositionObjects(
            snapshot,
            prune_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message=
            "Position stale-object pruning failed: "+
            prune_error;
         result.error_message=error_message;
         return(false);
        }

      string registry_error="";
      if(!FinalizeObjectRegistry(registry_error))
        {
         m_config.redraw_after_update=saved_redraw;
         error_message="Position renderer registry finalization failed: "+
            registry_error;
         result.error_message=error_message;
         return(false);
        }

      m_displayed_position_id=snapshot.position_id;
      m_displayed_lifecycle_id=snapshot.lifecycle_id;
      m_last_position_update_time=snapshot.update_time;

      m_config.redraw_after_update=saved_redraw;
      Redraw();

      result.completed=true;
      result.successful=true;
      result.valid=true;
      result.message=StringFormat(
         "Position lifecycle rendered | mode=%s | position=%I64u | lifecycle=%I64u | levels=%d | partials=%d | closed=%s | stale_deleted=%I64u.",
         position_replacement ? "FULL_REBUILD" : "INCREMENTAL",
         snapshot.position_id,snapshot.lifecycle_id,
         result.active_levels_rendered,
         result.partial_close_markers_rendered,
         snapshot.closed ? "true" : "false",
         m_statistics.stale_position_objects_deleted);
      result.error_message="";
      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Receive one chart event.                                       |
   //| Chart changes invalidate presentation geometry only.           |
   //+------------------------------------------------------------------+
public:
   bool ProcessChartEvent(
      const int id,
      const long &lparam,
      const double &dparam,
      const string &sparam,
      string &error_message)
     {
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Visualization Engine is not initialized.";

         return(false);
        }

      m_statistics.chart_events++;

      // Rendering remains snapshot-driven. A chart-size or scale change
      // invalidates only presentation geometry; the next committed
      // dashboard context performs the deterministic rebuild.
      if(id==CHARTEVENT_CHART_CHANGE &&
         m_running)
        {
         m_dashboard_layout.Reset();
         m_dashboard_refresh.last_payload_signature="";
         m_dashboard_refresh.full_rebuild_required=true;
         Redraw();
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop runtime.                                                   |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message="";

      m_statistics.stop_attempts++;

      if(!m_initialized)
         return(true);

      if(!m_running)
         return(true);

      if(m_config.delete_objects_on_stop)
        {
         if(!ClearAll(
               error_message))
            return(false);
        }

      m_running=false;
      m_operational=false;
      m_dashboard_refresh.full_rebuild_required=true;

      m_state=
         FTS_VISUALIZATION_STATE_STOPPED;

      m_statistics.stop_time=
         FTSVisualizationSafeCurrentTime();

      m_last_error="";
      m_statistics.last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown and release owned chart objects.                       |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message="";

      m_statistics.shutdown_attempts++;

      if(m_running)
        {
         string stop_error="";

         if(!Stop(
               stop_error))
           {
            error_message=stop_error;

            return(false);
           }
        }

      if(m_config.delete_objects_on_shutdown)
        {
         if(!ClearAll(
               error_message))
            return(false);
        }

      string final_purge_error="";

      if(!PurgeForbiddenLegacyRendererObjects(
            final_purge_error))
        {
         error_message=final_purge_error;
         return(false);
        }

      ArrayFree(m_objects);
      m_object_count=0;
      m_next_object_id=1;
      m_next_dashboard_render_id=1;
      m_next_trade_plan_render_id=1;
      m_next_position_render_id=1;
      m_next_market_analysis_render_id=1;

      m_displayed_candidate_id=0;
      m_displayed_position_id=0;
      m_displayed_lifecycle_id=0;
      m_last_position_update_time=0;

      ResetMarketRendererSynchronization();
      ResetDashboardRendererState(true);

      m_configured=false;
      m_initialized=false;
      m_running=false;
      m_operational=false;

      m_state=
         FTS_VISUALIZATION_STATE_SHUTDOWN;

      m_statistics.shutdown_time=
         FTSVisualizationSafeCurrentTime();

      m_last_error="";
      m_statistics.last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| State queries.                                                  |
   //+------------------------------------------------------------------+
   bool IsConfigured()
     {
      return(m_configured);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsRunning()
     {
      return(m_running);
     }

   bool IsOperational()
     {
      return(
         m_operational &&
         m_initialized &&
         m_running);
     }

   // Discovery Item D9 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): RecordFailure() -- called
   // from dozens of individual object-draw sites throughout this file -- unconditionally and
   // permanently latches m_operational=false with no recovery path except a full Start(). That is
   // correct for the genuinely fatal call sites (Configure/Initialize/Start prerequisite failures --
   // e.g. no resolvable chart ID), but a single transient per-object draw failure should not
   // permanently disable every future render for the rest of the EA's lifetime. This gives each new
   // render cycle a fresh chance: it only re-arms the engine if it is still genuinely initialized and
   // running (a truly fatal lifecycle failure leaves m_initialized or m_running false, so this cannot
   // revive a fundamentally broken engine) and it was tripped specifically by RecordFailure(), not by
   // never having started at all. Callers should use this in place of IsOperational() wherever the
   // call site is about to attempt a new render, not merely report status.
   bool AttemptRecovery()
     {
      if(!m_operational &&
         m_initialized &&
         m_running &&
         m_state==FTS_VISUALIZATION_STATE_FAILED)
        {
         m_operational=true;
         m_state=FTS_VISUALIZATION_STATE_RUNNING;
        }

      return(IsOperational());
     }

   ENUM_FTS_VISUALIZATION_STATE State()
     {
      return(m_state);
     }

   int ObjectCount()
     {
      return(m_object_count);
     }

   string LastError()
     {
      return(m_last_error);
     }

   SFTSVisualizationConfig Configuration()
     {
      return(m_config);
     }

   SFTSVisualizationStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Copy current registry for diagnostics/tests.                    |
   //+------------------------------------------------------------------+
   bool CopyObjectRegistry(
      SFTSVisualizationObjectRecord &records[],
      int &record_count,
      string &error_message)
     {
      ArrayFree(records);
      record_count=0;
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Visualization Engine is not initialized.";

         return(false);
        }

      if(m_object_count==0)
         return(true);

      if(ArrayResize(
            records,
            m_object_count)!=
         m_object_count)
        {
         error_message=
            "Unable to allocate Visualization registry copy.";

         return(false);
        }

      for(int index=0;
          index<m_object_count;
          index++)
        {
         records[index]=
            m_objects[index];
        }

      record_count=m_object_count;

      return(true);
     }
  };

#endif
