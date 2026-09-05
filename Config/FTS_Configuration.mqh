#ifndef FTS_CONFIGURATION_MQH
#define FTS_CONFIGURATION_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Domain/FTS_Domain.mqh>

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_Configuration.mqh                                   |
//+------------------------------------------------------------------+

enum ENUM_FTS_CONFIG_ISSUE_SEVERITY
  {
   FTS_CONFIG_INFO    = 0,
   FTS_CONFIG_WARNING = 1,
   FTS_CONFIG_ERROR   = 2
  };

enum ENUM_FTS_PROCESSING_MODE
  {
   FTS_PROCESS_ON_NEW_BAR = 0,
   FTS_PROCESS_EVERY_TICK = 1,
   FTS_PROCESS_ON_TIMER   = 2
  };

enum ENUM_FTS_EXECUTION_MODE
  {
   FTS_EXECUTION_DISABLED    = 0,
   FTS_EXECUTION_SIGNAL_ONLY = 1,
   FTS_EXECUTION_AUTOMATIC   = 2
  };

//+------------------------------------------------------------------+
//| Validation issue.                                                |
//+------------------------------------------------------------------+
struct SFTSConfigIssue
  {
   ENUM_FTS_CONFIG_ISSUE_SEVERITY severity;
   string                         section;
   string                         field;
   string                         message;

   void Reset()
     {
      severity = FTS_CONFIG_INFO;
      section  = "";
      field    = "";
      message  = "";
     }
  };

//+------------------------------------------------------------------+
//| Validation report.                                               |
//+------------------------------------------------------------------+
struct SFTSConfigValidationReport
  {
   SFTSConfigIssue issues[];
   int              error_count;
   int              warning_count;
   int              info_count;

   void Reset()
     {
      ArrayResize(issues,0);
      error_count   = 0;
      warning_count = 0;
      info_count    = 0;
     }

   void Add(const ENUM_FTS_CONFIG_ISSUE_SEVERITY severity,
            const string                         section,
            const string                         field,
            const string                         message)
     {
      const int index=ArraySize(issues);
      ArrayResize(issues,index+1);

      issues[index].severity=severity;
      issues[index].section =section;
      issues[index].field   =field;
      issues[index].message =message;

      if(severity==FTS_CONFIG_ERROR)
         error_count++;
      else if(severity==FTS_CONFIG_WARNING)
         warning_count++;
      else
         info_count++;
     }

   bool IsValid()
     {
      return(error_count==0);
     }

   int TotalIssues()
     {
      return(ArraySize(issues));
     }

   string SeverityToString(const ENUM_FTS_CONFIG_ISSUE_SEVERITY severity)
     {
      switch(severity)
        {
         case FTS_CONFIG_INFO:
            return("INFO");

         case FTS_CONFIG_WARNING:
            return("WARNING");

         case FTS_CONFIG_ERROR:
            return("ERROR");
        }

      return("UNKNOWN");
     }

   void PrintReport()
     {
      PrintFormat("[FTS][CONFIG] Validation complete: errors=%d warnings=%d info=%d",
                  error_count,
                  warning_count,
                  info_count);

      const int count=ArraySize(issues);

      for(int i=0;i<count;i++)
        {
         PrintFormat("[FTS][CONFIG][%s][%s.%s] %s",
                     SeverityToString(issues[i].severity),
                     issues[i].section,
                     issues[i].field,
                     issues[i].message);
        }
     }
  };

//+------------------------------------------------------------------+
//| Core runtime configuration.                                      |
//+------------------------------------------------------------------+
struct SFTSCoreConfig
  {
   string                   project_name;
   long                     magic_number;
   ENUM_FTS_PROCESSING_MODE processing_mode;
   int                      timer_interval_seconds;
   bool                     require_symbol_synchronization;
   bool                     require_terminal_connection;
   bool                     require_trade_permission;
   bool                     allow_buy_signals;
   bool                     allow_sell_signals;

   void SetDefaults()
     {
      project_name                   ="Failure_To_Success";
      magic_number                   =26071001;
      processing_mode                =FTS_PROCESS_ON_NEW_BAR;
      timer_interval_seconds         =1;
      require_symbol_synchronization =true;
      require_terminal_connection    =true;
      require_trade_permission       =false;
      allow_buy_signals              =true;
      allow_sell_signals             =true;
     }
  };

//+------------------------------------------------------------------+
//| Market-data configuration.                                       |
//+------------------------------------------------------------------+
struct SFTSConfigMarketDataConfig
  {
   string          symbol;
   ENUM_TIMEFRAMES primary_timeframe;
   int             history_bars;
   int             minimum_required_bars;
   int             maximum_spread_points;
   int             minimum_spread_points;
   bool            use_real_volume_when_available;
   bool            reject_incomplete_bars;
   bool            preload_history;

   void SetDefaults()
     {
      symbol                         =_Symbol;
      primary_timeframe              =(ENUM_TIMEFRAMES)_Period;
      history_bars                   =2000;
      minimum_required_bars          =300;
      maximum_spread_points          =40;
      minimum_spread_points          =0;
      use_real_volume_when_available =true;
      reject_incomplete_bars         =true;
      preload_history                =true;
     }
  };

//+------------------------------------------------------------------+
//| Session configuration.                                           |
//+------------------------------------------------------------------+
struct SFTSSessionConfig
  {
   bool use_session_filter;
   int  session_start_hour;
   int  session_start_minute;
   int  session_end_hour;
   int  session_end_minute;
   bool allow_monday;
   bool allow_tuesday;
   bool allow_wednesday;
   bool allow_thursday;
   bool allow_friday;
   bool allow_saturday;
   bool allow_sunday;
   bool use_kill_zone_filter;
   int  kill_zone_start_hour;
   int  kill_zone_start_minute;
   int  kill_zone_end_hour;
   int  kill_zone_end_minute;

   void SetDefaults()
     {
      use_session_filter      =true;
      session_start_hour      =7;
      session_start_minute    =0;
      session_end_hour        =17;
      session_end_minute      =0;
      allow_monday            =true;
      allow_tuesday           =true;
      allow_wednesday         =true;
      allow_thursday          =true;
      allow_friday            =true;
      allow_saturday          =false;
      allow_sunday            =false;
      use_kill_zone_filter    =false;
      kill_zone_start_hour    =7;
      kill_zone_start_minute  =0;
      kill_zone_end_hour      =10;
      kill_zone_end_minute    =0;
     }

   int SessionStartMinuteOfDay()
     {
      return(session_start_hour*60+session_start_minute);
     }

   int SessionEndMinuteOfDay()
     {
      return(session_end_hour*60+session_end_minute);
     }

   int KillZoneStartMinuteOfDay()
     {
      return(kill_zone_start_hour*60+kill_zone_start_minute);
     }

   int KillZoneEndMinuteOfDay()
     {
      return(kill_zone_end_hour*60+kill_zone_end_minute);
     }
  };

//+------------------------------------------------------------------+
//| Signal policy configuration.                                     |
//+------------------------------------------------------------------+
struct SFTSSignalPolicyConfig
  {
   double minimum_trade_score;
   double minimum_confidence_score;
   double minimum_reward_risk_ratio;
   int    maximum_signal_age_bars;
   bool   require_higher_timeframe_bias;
   bool   require_market_structure;
   bool   require_liquidity_event;
   bool   require_entry_zone;
   bool   require_momentum_confirmation;
   bool   require_volume_confirmation;
   bool   require_volatility_confirmation;
   bool   reject_conflicting_signals;
   int    maximum_entry_distance_points;
   double maximum_entry_distance_atr_multiple;

   void SetDefaults()
     {
      minimum_trade_score              =75.0;
      minimum_confidence_score         =70.0;
      minimum_reward_risk_ratio        =2.0;
      maximum_signal_age_bars          =3;
      require_higher_timeframe_bias    =true;
      require_market_structure         =true;
      require_liquidity_event          =true;
      require_entry_zone               =true;
      require_momentum_confirmation    =false;
      require_volume_confirmation      =false;
      require_volatility_confirmation  =true;
      reject_conflicting_signals       =true;
      // Operator-tunable cap on how far (in points) a pending entry level may sit from current
      // market price before the Entry engine rejects it. Default mirrors the Entry engine's own
      // FTS_DEFAULT_ENTRY_MAX_DISTANCE_POINTS (250). Threaded to the Entry engine config in the
      // Integration engine's InitializeEntrySubsystem().
      maximum_entry_distance_points    =250;
      // Timeframe-robust cap: effective max distance = multiple x ATR(runtime TF).
      // Default 11.0 calibrated from the empirical M15 setup distribution (entries sit
      // ~7.5-10.5x ATR from price on M15, which follows H4/H1 top-down analysis). The
      // points value above is the ATR-unavailable fallback. Multiple <=0 disables ATR.
      maximum_entry_distance_atr_multiple =11.0;
     }
  };

//+------------------------------------------------------------------+
//| Risk policy configuration.                                       |
//+------------------------------------------------------------------+
struct SFTSRiskPolicyConfig
  {
   bool   enforce_risk_veto;
   double risk_per_trade_percent;
   double maximum_risk_per_trade_percent;
   double maximum_daily_loss_percent;
   double maximum_total_drawdown_percent;
   int    maximum_open_positions;
   int    maximum_positions_per_symbol;
   int    maximum_trades_per_day;
   double minimum_stop_distance_points;
   double maximum_stop_distance_points;
   bool   block_duplicate_direction;
   bool   enforce_correlation_limit;
   double maximum_correlation;
   bool   use_news_filter;
   int    news_block_minutes_before;
   int    news_block_minutes_after;

   void SetDefaults()
     {
      enforce_risk_veto                  =true;
      risk_per_trade_percent             =1.0;
      maximum_risk_per_trade_percent     =2.0;
      maximum_daily_loss_percent         =4.0;
      maximum_total_drawdown_percent     =10.0;
      maximum_open_positions             =3;
      maximum_positions_per_symbol       =1;
      maximum_trades_per_day             =5;
      minimum_stop_distance_points       =50.0;
      maximum_stop_distance_points       =5000.0;
      block_duplicate_direction          =true;
      enforce_correlation_limit          =false;
      maximum_correlation                =0.80;
      use_news_filter                    =false;
      news_block_minutes_before          =30;
      news_block_minutes_after           =30;
     }
  };

//+------------------------------------------------------------------+
//| Execution policy configuration.                                  |
//+------------------------------------------------------------------+
struct SFTSExecutionPolicyConfig
  {
   ENUM_FTS_EXECUTION_MODE mode;
   bool                    allow_market_orders;
   bool                    allow_limit_orders;
   bool                    allow_stop_orders;
   int                     maximum_deviation_points;
   int                     order_retry_count;
   int                     order_retry_delay_milliseconds;
   bool                    require_fresh_tick;
   bool                    reject_if_spread_expands;
   bool                    attach_stop_loss_immediately;
   bool                    attach_take_profit_immediately;

   void SetDefaults()
     {
      mode                               =FTS_EXECUTION_SIGNAL_ONLY;
      allow_market_orders                =true;
      allow_limit_orders                 =true;
      allow_stop_orders                  =false;
      maximum_deviation_points           =20;
      order_retry_count                  =2;
      order_retry_delay_milliseconds     =250;
      require_fresh_tick                 =true;
      reject_if_spread_expands           =true;
      attach_stop_loss_immediately       =true;
      attach_take_profit_immediately     =true;
     }
  };

//+------------------------------------------------------------------+
//| Visualization configuration.                                     |
//+------------------------------------------------------------------+
struct SFTSConfigVisualizationConfig
  {
   bool show_dashboard;
   bool show_signal_arrows;
   bool show_entry_line;
   bool show_stop_loss_line;
   bool show_take_profit_line;
   bool show_risk_zone;
   bool show_reward_zone;
   bool show_signal_labels;
   bool show_historical_signals;
   int  maximum_historical_signals;
   bool delete_objects_on_shutdown;

   void SetDefaults()
     {
      show_dashboard               =true;
      show_signal_arrows           =true;
      show_entry_line              =true;
      show_stop_loss_line          =true;
      show_take_profit_line        =true;
      show_risk_zone               =true;
      show_reward_zone             =true;
      show_signal_labels           =true;
      show_historical_signals      =true;
      maximum_historical_signals   =100;
      delete_objects_on_shutdown   =true;
     }
  };

//+------------------------------------------------------------------+
//| Diagnostics configuration.                                       |
//+------------------------------------------------------------------+
struct SFTSDiagnosticsConfig
  {
   bool               enable_logging;
   ENUM_FTS_LOG_LEVEL minimum_log_level;
   bool               enable_performance_monitoring;
   bool               enable_configuration_report;
   bool               enable_runtime_health_log;
   int                runtime_health_interval_seconds;
   bool               enable_debug_assertions;
   bool               write_journal_file;

   void SetDefaults()
     {
      enable_logging                      =true;
      minimum_log_level                   =FTS_LOG_INFO;
      enable_performance_monitoring       =true;
      enable_configuration_report         =true;
      enable_runtime_health_log           =false;
      runtime_health_interval_seconds     =60;
      enable_debug_assertions             =false;
      write_journal_file                  =false;
     }
  };

//+------------------------------------------------------------------+
//| Central project configuration.                                   |
//+------------------------------------------------------------------+
class CFTSConfiguration
  {
private:
   SFTSCoreConfig             m_core;
   SFTSConfigMarketDataConfig       m_market_data;
   SFTSSessionConfig          m_session;
   SFTSSignalPolicyConfig     m_signal;
   SFTSRiskPolicyConfig       m_risk;
   SFTSExecutionPolicyConfig  m_execution;
   SFTSConfigVisualizationConfig    m_visualization;
   SFTSDiagnosticsConfig      m_diagnostics;
   bool                       m_initialized;

   bool IsHourValid(const int hour)
     {
      return(hour>=0 && hour<=23);
     }

   bool IsMinuteValid(const int minute)
     {
      return(minute>=0 && minute<=59);
     }

   bool IsPercentageValid(const double value)
     {
      return(MathIsValidNumber(value) &&
             value>=0.0 &&
             value<=100.0);
     }

   bool IsScoreValid(const double value)
     {
      return(MathIsValidNumber(value) &&
             value>=0.0 &&
             value<=100.0);
     }

   void ValidateCore(SFTSConfigValidationReport &report)
     {
      if(StringLen(m_core.project_name)==0)
         report.Add(FTS_CONFIG_ERROR,
                    "Core",
                    "project_name",
                    "Project name cannot be empty.");

      if(m_core.magic_number<=0)
         report.Add(FTS_CONFIG_ERROR,
                    "Core",
                    "magic_number",
                    "Magic number must be greater than zero.");

      if(m_core.timer_interval_seconds<1 ||
         m_core.timer_interval_seconds>3600)
         report.Add(FTS_CONFIG_ERROR,
                    "Core",
                    "timer_interval_seconds",
                    "Timer interval must be between 1 and 3600 seconds.");

      if(!m_core.allow_buy_signals &&
         !m_core.allow_sell_signals)
         report.Add(FTS_CONFIG_ERROR,
                    "Core",
                    "signal_direction",
                    "At least one signal direction must be enabled.");

      if(m_core.processing_mode==FTS_PROCESS_EVERY_TICK &&
         m_diagnostics.minimum_log_level==FTS_LOG_DEBUG)
         report.Add(FTS_CONFIG_WARNING,
                    "Core",
                    "processing_mode",
                    "Every-tick processing with debug logging may increase latency.");

      if(m_core.processing_mode!=FTS_PROCESS_ON_NEW_BAR &&
         m_core.processing_mode!=FTS_PROCESS_EVERY_TICK &&
         m_core.processing_mode!=FTS_PROCESS_ON_TIMER)
         report.Add(FTS_CONFIG_ERROR,
                    "Core",
                    "processing_mode",
                    "Processing mode is invalid.");
     }

   void ValidateMarketData(SFTSConfigValidationReport &report)
     {
      if(StringLen(m_market_data.symbol)==0)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "symbol",
                    "Symbol cannot be empty.");

      if(m_market_data.primary_timeframe==PERIOD_CURRENT ||
         PeriodSeconds(m_market_data.primary_timeframe)<=0)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "primary_timeframe",
                    "Primary timeframe must be explicit and valid.");

      if(m_market_data.history_bars<100)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "history_bars",
                    "History bars must be at least 100.");

      if(m_market_data.history_bars>1000000)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "history_bars",
                    "History bars exceed the supported safety limit.");

      if(m_market_data.minimum_required_bars<10)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "minimum_required_bars",
                    "Minimum required bars must be at least 10.");

      if(m_market_data.minimum_required_bars>
         m_market_data.history_bars)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "minimum_required_bars",
                    "Minimum required bars cannot exceed history bars.");

      if(m_market_data.minimum_spread_points<0)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "minimum_spread_points",
                    "Minimum spread cannot be negative.");

      if(m_market_data.maximum_spread_points<=0)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "maximum_spread_points",
                    "Maximum spread must be greater than zero.");

      if(m_market_data.minimum_spread_points>
         m_market_data.maximum_spread_points)
         report.Add(FTS_CONFIG_ERROR,
                    "MarketData",
                    "spread_range",
                    "Minimum spread cannot exceed maximum spread.");
     }

   void ValidateSession(SFTSConfigValidationReport &report)
     {
      if(!IsHourValid(m_session.session_start_hour))
         report.Add(FTS_CONFIG_ERROR,
                    "Session",
                    "session_start_hour",
                    "Session start hour must be between 0 and 23.");

      if(!IsHourValid(m_session.session_end_hour))
         report.Add(FTS_CONFIG_ERROR,
                    "Session",
                    "session_end_hour",
                    "Session end hour must be between 0 and 23.");

      if(!IsMinuteValid(m_session.session_start_minute))
         report.Add(FTS_CONFIG_ERROR,
                    "Session",
                    "session_start_minute",
                    "Session start minute must be between 0 and 59.");

      if(!IsMinuteValid(m_session.session_end_minute))
         report.Add(FTS_CONFIG_ERROR,
                    "Session",
                    "session_end_minute",
                    "Session end minute must be between 0 and 59.");

      if(m_session.use_session_filter &&
         m_session.SessionStartMinuteOfDay()==
         m_session.SessionEndMinuteOfDay())
         report.Add(FTS_CONFIG_ERROR,
                    "Session",
                    "session_window",
                    "Session start and end cannot be equal.");

      if(!m_session.allow_monday &&
         !m_session.allow_tuesday &&
         !m_session.allow_wednesday &&
         !m_session.allow_thursday &&
         !m_session.allow_friday &&
         !m_session.allow_saturday &&
         !m_session.allow_sunday)
         report.Add(FTS_CONFIG_ERROR,
                    "Session",
                    "allowed_days",
                    "At least one trading day must be enabled.");

      if(m_session.use_kill_zone_filter)
        {
         if(!IsHourValid(m_session.kill_zone_start_hour) ||
            !IsHourValid(m_session.kill_zone_end_hour))
            report.Add(FTS_CONFIG_ERROR,
                       "Session",
                       "kill_zone_hour",
                       "Kill-zone hours must be between 0 and 23.");

         if(!IsMinuteValid(m_session.kill_zone_start_minute) ||
            !IsMinuteValid(m_session.kill_zone_end_minute))
            report.Add(FTS_CONFIG_ERROR,
                       "Session",
                       "kill_zone_minute",
                       "Kill-zone minutes must be between 0 and 59.");

         if(m_session.KillZoneStartMinuteOfDay()==
            m_session.KillZoneEndMinuteOfDay())
            report.Add(FTS_CONFIG_ERROR,
                       "Session",
                       "kill_zone_window",
                       "Kill-zone start and end cannot be equal.");
        }
     }

   void ValidateSignalPolicy(SFTSConfigValidationReport &report)
     {
      if(!IsScoreValid(m_signal.minimum_trade_score))
         report.Add(FTS_CONFIG_ERROR,
                    "Signal",
                    "minimum_trade_score",
                    "Minimum trade score must be between 0 and 100.");

      if(!IsScoreValid(m_signal.minimum_confidence_score))
         report.Add(FTS_CONFIG_ERROR,
                    "Signal",
                    "minimum_confidence_score",
                    "Minimum confidence score must be between 0 and 100.");

      if(!MathIsValidNumber(m_signal.minimum_reward_risk_ratio) ||
         m_signal.minimum_reward_risk_ratio<=0.0)
         report.Add(FTS_CONFIG_ERROR,
                    "Signal",
                    "minimum_reward_risk_ratio",
                    "Minimum reward-risk ratio must be greater than zero.");

      if(m_signal.minimum_reward_risk_ratio<1.0)
         report.Add(FTS_CONFIG_WARNING,
                    "Signal",
                    "minimum_reward_risk_ratio",
                    "Configured reward-risk ratio is below 1.0.");

      if(m_signal.maximum_signal_age_bars<1 ||
         m_signal.maximum_signal_age_bars>100)
         report.Add(FTS_CONFIG_ERROR,
                    "Signal",
                    "maximum_signal_age_bars",
                    "Maximum signal age must be between 1 and 100 bars.");

      if(m_signal.maximum_entry_distance_points<1)
         report.Add(FTS_CONFIG_ERROR,
                    "Signal",
                    "maximum_entry_distance_points",
                    "Maximum entry distance must be at least one point.");

      if(m_signal.maximum_entry_distance_atr_multiple<0.0)
         report.Add(FTS_CONFIG_ERROR,
                    "Signal",
                    "maximum_entry_distance_atr_multiple",
                    "Maximum entry distance ATR multiple cannot be negative.");

      if(!m_signal.require_higher_timeframe_bias &&
         !m_signal.require_market_structure &&
         !m_signal.require_liquidity_event &&
         !m_signal.require_entry_zone &&
         !m_signal.require_momentum_confirmation &&
         !m_signal.require_volume_confirmation &&
         !m_signal.require_volatility_confirmation)
         report.Add(FTS_CONFIG_ERROR,
                    "Signal",
                    "confirmation_requirements",
                    "At least one confirmation requirement must be enabled.");
     }

   void ValidateRiskPolicy(SFTSConfigValidationReport &report)
     {
      if(!IsPercentageValid(m_risk.risk_per_trade_percent) ||
         m_risk.risk_per_trade_percent<=0.0)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "risk_per_trade_percent",
                    "Risk per trade must be greater than zero and no more than 100.");

      if(!IsPercentageValid(m_risk.maximum_risk_per_trade_percent) ||
         m_risk.maximum_risk_per_trade_percent<=0.0)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_risk_per_trade_percent",
                    "Maximum risk per trade must be greater than zero.");

      if(m_risk.risk_per_trade_percent>
         m_risk.maximum_risk_per_trade_percent)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "risk_per_trade_percent",
                    "Configured risk per trade exceeds the hard maximum.");

      if(!IsPercentageValid(m_risk.maximum_daily_loss_percent) ||
         m_risk.maximum_daily_loss_percent<=0.0)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_daily_loss_percent",
                    "Maximum daily loss must be greater than zero.");

      if(m_risk.maximum_daily_loss_percent<=
         m_risk.risk_per_trade_percent)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_daily_loss_percent",
                    "Daily loss limit must exceed risk per trade.");

      if(!IsPercentageValid(m_risk.maximum_total_drawdown_percent) ||
         m_risk.maximum_total_drawdown_percent<=0.0)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_total_drawdown_percent",
                    "Maximum drawdown must be greater than zero.");

      if(m_risk.maximum_total_drawdown_percent<
         m_risk.maximum_daily_loss_percent)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_total_drawdown_percent",
                    "Maximum drawdown cannot be lower than the daily loss limit.");

      if(m_risk.maximum_open_positions<1)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_open_positions",
                    "Maximum open positions must be at least one.");

      if(m_risk.maximum_positions_per_symbol<1)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_positions_per_symbol",
                    "Maximum positions per symbol must be at least one.");

      if(m_risk.maximum_positions_per_symbol>
         m_risk.maximum_open_positions)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_positions_per_symbol",
                    "Per-symbol position limit cannot exceed the total position limit.");

      if(m_risk.maximum_trades_per_day<1)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_trades_per_day",
                    "Maximum trades per day must be at least one.");

      if(!MathIsValidNumber(m_risk.minimum_stop_distance_points) ||
         m_risk.minimum_stop_distance_points<=0.0)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "minimum_stop_distance_points",
                    "Minimum stop distance must be greater than zero.");

      if(!MathIsValidNumber(m_risk.maximum_stop_distance_points) ||
         m_risk.maximum_stop_distance_points<=0.0)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "maximum_stop_distance_points",
                    "Maximum stop distance must be greater than zero.");

      if(m_risk.minimum_stop_distance_points>=
         m_risk.maximum_stop_distance_points)
         report.Add(FTS_CONFIG_ERROR,
                    "Risk",
                    "stop_distance_range",
                    "Minimum stop distance must be lower than maximum stop distance.");

      if(m_risk.enforce_correlation_limit)
        {
         if(!MathIsValidNumber(m_risk.maximum_correlation) ||
            m_risk.maximum_correlation<0.0 ||
            m_risk.maximum_correlation>1.0)
            report.Add(FTS_CONFIG_ERROR,
                       "Risk",
                       "maximum_correlation",
                       "Maximum correlation must be between 0 and 1.");
        }

      if(m_risk.use_news_filter)
        {
         if(m_risk.news_block_minutes_before<0 ||
            m_risk.news_block_minutes_after<0)
            report.Add(FTS_CONFIG_ERROR,
                       "Risk",
                       "news_block_window",
                       "News blocking periods cannot be negative.");

         report.Add(FTS_CONFIG_WARNING,
                    "Risk",
                    "use_news_filter",
                    "News filtering is configured but remains unavailable until the News Filter module is integrated.");
        }
     }

   void ValidateExecutionPolicy(SFTSConfigValidationReport &report)
     {
      if(m_execution.mode!=FTS_EXECUTION_DISABLED &&
         m_execution.mode!=FTS_EXECUTION_SIGNAL_ONLY &&
         m_execution.mode!=FTS_EXECUTION_AUTOMATIC)
         report.Add(FTS_CONFIG_ERROR,
                    "Execution",
                    "mode",
                    "Execution mode is invalid.");

      if(m_execution.mode==FTS_EXECUTION_AUTOMATIC &&
         !m_risk.enforce_risk_veto)
         report.Add(FTS_CONFIG_ERROR,
                    "Execution",
                    "mode",
                    "Automatic execution requires Risk Engine veto enforcement.");

      if(m_execution.mode!=FTS_EXECUTION_DISABLED &&
         !m_execution.allow_market_orders &&
         !m_execution.allow_limit_orders &&
         !m_execution.allow_stop_orders)
         report.Add(FTS_CONFIG_ERROR,
                    "Execution",
                    "order_types",
                    "At least one order type must be enabled.");

      if(m_execution.maximum_deviation_points<0)
         report.Add(FTS_CONFIG_ERROR,
                    "Execution",
                    "maximum_deviation_points",
                    "Maximum deviation cannot be negative.");

      if(m_execution.order_retry_count<0 ||
         m_execution.order_retry_count>10)
         report.Add(FTS_CONFIG_ERROR,
                    "Execution",
                    "order_retry_count",
                    "Order retry count must be between 0 and 10.");

      if(m_execution.order_retry_delay_milliseconds<0 ||
         m_execution.order_retry_delay_milliseconds>10000)
         report.Add(FTS_CONFIG_ERROR,
                    "Execution",
                    "order_retry_delay_milliseconds",
                    "Order retry delay must be between 0 and 10000 milliseconds.");

      if(m_execution.mode==FTS_EXECUTION_AUTOMATIC &&
         !m_execution.attach_stop_loss_immediately)
         report.Add(FTS_CONFIG_WARNING,
                    "Execution",
                    "attach_stop_loss_immediately",
                    "Automatic execution without immediate stop attachment increases exposure.");
     }

   void ValidateVisualization(SFTSConfigValidationReport &report)
     {
      if(m_visualization.show_historical_signals &&
         (m_visualization.maximum_historical_signals<1 ||
          m_visualization.maximum_historical_signals>5000))
         report.Add(FTS_CONFIG_ERROR,
                    "Visualization",
                    "maximum_historical_signals",
                    "Historical signal limit must be between 1 and 5000.");

      if(!m_visualization.show_dashboard &&
         !m_visualization.show_signal_arrows &&
         !m_visualization.show_signal_labels &&
         m_execution.mode==FTS_EXECUTION_SIGNAL_ONLY)
         report.Add(FTS_CONFIG_WARNING,
                    "Visualization",
                    "signal_visibility",
                    "Signal-only mode is enabled while primary signal visuals are disabled.");
     }

   void ValidateDiagnostics(SFTSConfigValidationReport &report)
     {
      if((int)m_diagnostics.minimum_log_level<(int)FTS_LOG_DEBUG ||
         (int)m_diagnostics.minimum_log_level>(int)FTS_LOG_FATAL)
         report.Add(FTS_CONFIG_ERROR,
                    "Diagnostics",
                    "minimum_log_level",
                    "Minimum log level is invalid.");

      if(m_diagnostics.runtime_health_interval_seconds<1 ||
         m_diagnostics.runtime_health_interval_seconds>86400)
         report.Add(FTS_CONFIG_ERROR,
                    "Diagnostics",
                    "runtime_health_interval_seconds",
                    "Runtime health interval must be between 1 and 86400 seconds.");

      if(!m_diagnostics.enable_logging &&
         m_diagnostics.enable_runtime_health_log)
         report.Add(FTS_CONFIG_WARNING,
                    "Diagnostics",
                    "enable_runtime_health_log",
                    "Runtime health logging is enabled while logging is disabled.");
     }

   ulong HashString(const string value,ulong hash)
     {
      const int length=StringLen(value);

      for(int i=0;i<length;i++)
        {
         hash^=(ulong)StringGetCharacter(value,i);
         hash*=1099511628211;
        }

      return(hash);
     }

public:
                     CFTSConfiguration()
     {
      SetDefaults();
     }

   void SetDefaults()
     {
      m_core.SetDefaults();
      m_market_data.SetDefaults();
      m_session.SetDefaults();
      m_signal.SetDefaults();
      m_risk.SetDefaults();
      m_execution.SetDefaults();
      m_visualization.SetDefaults();
      m_diagnostics.SetDefaults();
      m_initialized=true;
     }

   void ConfigureCore(SFTSCoreConfig &config)
     {
      m_core=config;
     }

   void ConfigureMarketData(SFTSConfigMarketDataConfig &config)
     {
      m_market_data=config;
     }

   void ConfigureSession(SFTSSessionConfig &config)
     {
      m_session=config;
     }

   void ConfigureSignalPolicy(SFTSSignalPolicyConfig &config)
     {
      m_signal=config;
     }

   void ConfigureRiskPolicy(SFTSRiskPolicyConfig &config)
     {
      m_risk=config;
     }

   void ConfigureExecutionPolicy(SFTSExecutionPolicyConfig &config)
     {
      m_execution=config;
     }

   void ConfigureVisualization(SFTSConfigVisualizationConfig &config)
     {
      m_visualization=config;
     }

   void ConfigureDiagnostics(SFTSDiagnosticsConfig &config)
     {
      m_diagnostics=config;
     }

   SFTSCoreConfig Core()
     {
      return(m_core);
     }

   SFTSConfigMarketDataConfig MarketData()
     {
      return(m_market_data);
     }

   SFTSSessionConfig Session()
     {
      return(m_session);
     }

   SFTSSignalPolicyConfig SignalPolicy()
     {
      return(m_signal);
     }

   SFTSRiskPolicyConfig RiskPolicy()
     {
      return(m_risk);
     }

   SFTSExecutionPolicyConfig ExecutionPolicy()
     {
      return(m_execution);
     }

   SFTSConfigVisualizationConfig Visualization()
     {
      return(m_visualization);
     }

   SFTSDiagnosticsConfig Diagnostics()
     {
      return(m_diagnostics);
     }

   bool Validate(SFTSConfigValidationReport &report)
     {
      report.Reset();

      if(!m_initialized)
        {
         report.Add(FTS_CONFIG_ERROR,
                    "Configuration",
                    "initialized",
                    "Configuration has not been initialized.");
         return(false);
        }

      ValidateCore(report);
      ValidateMarketData(report);
      ValidateSession(report);
      ValidateSignalPolicy(report);
      ValidateRiskPolicy(report);
      ValidateExecutionPolicy(report);
      ValidateVisualization(report);
      ValidateDiagnostics(report);

      return(report.IsValid());
     }

   ulong Fingerprint()
     {
      ulong hash=1469598103934665603;

      hash=HashString(m_core.project_name,hash);
      hash=HashString((string)m_core.magic_number,hash);
      hash=HashString((string)m_core.processing_mode,hash);
      hash=HashString((string)m_market_data.symbol,hash);
      hash=HashString((string)m_market_data.primary_timeframe,hash);
      hash=HashString((string)m_market_data.history_bars,hash);
      hash=HashString(DoubleToString(m_signal.minimum_trade_score,4),hash);
      hash=HashString(DoubleToString(m_signal.minimum_confidence_score,4),hash);
      hash=HashString(DoubleToString(m_signal.minimum_reward_risk_ratio,4),hash);
      hash=HashString(DoubleToString(m_risk.risk_per_trade_percent,4),hash);
      hash=HashString(DoubleToString(m_risk.maximum_daily_loss_percent,4),hash);
      hash=HashString(DoubleToString(m_risk.maximum_total_drawdown_percent,4),hash);
      hash=HashString((string)m_execution.mode,hash);

      return(hash);
     }

   string Summary()
     {
      return(StringFormat(
         "Project=%s Symbol=%s TF=%s Processing=%d Execution=%d Risk=%.2f%% Score=%.2f Confidence=%.2f RR=%.2f Fingerprint=%I64u",
         m_core.project_name,
         m_market_data.symbol,
         EnumToString(m_market_data.primary_timeframe),
         (int)m_core.processing_mode,
         (int)m_execution.mode,
         m_risk.risk_per_trade_percent,
         m_signal.minimum_trade_score,
         m_signal.minimum_confidence_score,
         m_signal.minimum_reward_risk_ratio,
         Fingerprint()));
     }
  };

#endif