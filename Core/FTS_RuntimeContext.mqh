#ifndef FTS_RUNTIME_CONTEXT_MQH
#define FTS_RUNTIME_CONTEXT_MQH

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RuntimeContext.mqh                                  |
//+------------------------------------------------------------------+


#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>

//+------------------------------------------------------------------+
//| Runtime Context configuration.                                   |
//+------------------------------------------------------------------+
struct SFTSRuntimeContextConfig
  {
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   bool require_terminal_connection;
   bool require_symbol_synchronization;
   bool require_valid_tick;
   bool require_trade_permission;

   bool refresh_symbol_properties_every_cycle;
   bool refresh_account_every_cycle;
   bool refresh_exposure_every_cycle;

   bool publish_tick_events;
   bool publish_new_bar_events;
   bool publish_health_warnings;

   int  minimum_required_bars;
   int  stale_tick_seconds;

   void SetDefaults()
     {
      symbol                                  = _Symbol;
      timeframe                               = (ENUM_TIMEFRAMES)_Period;
      require_terminal_connection             = true;
      require_symbol_synchronization          = true;
      require_valid_tick                      = true;
      require_trade_permission                = false;
      refresh_symbol_properties_every_cycle   = false;
      refresh_account_every_cycle             = true;
      refresh_exposure_every_cycle            = true;
      publish_tick_events                     = false;
      publish_new_bar_events                  = true;
      publish_health_warnings                 = true;
      minimum_required_bars                   = 10;
      stale_tick_seconds                      = 60;
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if(StringLen(symbol) == 0)
        {
         error_message = "Runtime Context symbol cannot be empty.";
         return(false);
        }

      if(minimum_required_bars < 1 ||
         minimum_required_bars > 1000000)
        {
         error_message =
            "Minimum required bars must be between 1 and 1000000.";

         return(false);
        }

      if(stale_tick_seconds < 1 ||
         stale_tick_seconds > 86400)
        {
         error_message =
            "Stale-tick threshold must be between 1 and 86400 seconds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Cached symbol and tick state.                                    |
//+------------------------------------------------------------------+
struct SFTSSymbolContext
  {
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   int             digits;
   double          point;
   double          tick_size;
   double          tick_value;
   double          tick_value_profit;
   double          tick_value_loss;
   double          contract_size;

   double          volume_min;
   double          volume_max;
   double          volume_step;
   double          volume_limit;

   int             stops_level_points;
   int             freeze_level_points;
   int             spread_points_reported;

   long            trade_mode;
   long            filling_mode;
   long            order_mode;

   bool            selected;
   bool            synchronized;
   bool            properties_valid;

   MqlTick         tick;

   double          bid;
   double          ask;
   double          last;
   double          spread_price;
   double          spread_points;

   datetime        tick_time;
   long            tick_time_milliseconds;

   datetime        current_bar_time;
   datetime        previous_bar_time;

   bool            tick_valid;
   bool            new_tick;
   bool            new_bar;
   bool            tick_stale;

   int             available_bars;

   void Reset()
     {
      symbol                   = "";
      timeframe                = PERIOD_CURRENT;
      digits                   = 0;
      point                    = 0.0;
      tick_size                = 0.0;
      tick_value               = 0.0;
      tick_value_profit        = 0.0;
      tick_value_loss          = 0.0;
      contract_size            = 0.0;
      volume_min               = 0.0;
      volume_max               = 0.0;
      volume_step              = 0.0;
      volume_limit             = 0.0;
      stops_level_points       = 0;
      freeze_level_points      = 0;
      spread_points_reported   = 0;
      trade_mode               = 0;
      filling_mode             = 0;
      order_mode               = 0;
      selected                 = false;
      synchronized             = false;
      properties_valid         = false;

      ZeroMemory(tick);

      bid                      = 0.0;
      ask                      = 0.0;
      last                     = 0.0;
      spread_price             = 0.0;
      spread_points            = 0.0;
      tick_time                = 0;
      tick_time_milliseconds   = 0;
      current_bar_time         = 0;
      previous_bar_time        = 0;
      tick_valid               = false;
      new_tick                 = false;
      new_bar                  = false;
      tick_stale               = false;
      available_bars           = 0;
     }

   bool IsValid()
     {
      if(StringLen(symbol) == 0)
         return(false);

      if(!properties_valid)
         return(false);

      if(point <= 0.0 ||
         tick_size <= 0.0)
         return(false);

      if(!tick_valid)
         return(false);

      if(bid <= 0.0 ||
         ask <= 0.0 ||
         ask < bid)
         return(false);

      if(current_bar_time <= 0)
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Cached account state.                                            |
//+------------------------------------------------------------------+
struct SFTSAccountContext
  {
   long   login;
   string name;
   string server;
   string company;
   string currency;

   double balance;
   double equity;
   double profit;
   double credit;
   double margin;
   double free_margin;
   double margin_level;

   long   leverage;
   long   margin_mode;
   long   stopout_mode;

   double stopout_call_level;
   double stopout_stop_level;

   bool   trade_allowed;
   bool   expert_trade_allowed;
   bool   fifo_close;
   bool   hedge_allowed;
   bool   valid;

   void Reset()
     {
      login                 = 0;
      name                  = "";
      server                = "";
      company               = "";
      currency              = "";
      balance               = 0.0;
      equity                = 0.0;
      profit                = 0.0;
      credit                = 0.0;
      margin                = 0.0;
      free_margin           = 0.0;
      margin_level          = 0.0;
      leverage              = 0;
      margin_mode           = 0;
      stopout_mode          = 0;
      stopout_call_level    = 0.0;
      stopout_stop_level    = 0.0;
      trade_allowed         = false;
      expert_trade_allowed  = false;
      fifo_close            = false;
      hedge_allowed         = false;
      valid                 = false;
     }
  };

//+------------------------------------------------------------------+
//| Cached terminal state.                                           |
//+------------------------------------------------------------------+
struct SFTSTerminalContext
  {
   bool connected;
   bool trade_allowed;
   bool dlls_allowed;
   bool email_enabled;
   bool notifications_enabled;
   bool vps;
   bool tester;
   bool optimization;
   bool visual_mode;

   long ping_last_microseconds;
   int  build;

   string terminal_name;
   string terminal_company;
   string terminal_path;
   string data_path;

   bool valid;

   void Reset()
     {
      connected                 = false;
      trade_allowed             = false;
      dlls_allowed              = false;
      email_enabled             = false;
      notifications_enabled     = false;
      vps                       = false;
      tester                    = false;
      optimization              = false;
      visual_mode               = false;
      ping_last_microseconds    = 0;
      build                     = 0;
      terminal_name             = "";
      terminal_company          = "";
      terminal_path             = "";
      data_path                 = "";
      valid                     = false;
     }
  };

//+------------------------------------------------------------------+
//| Cached exposure state.                                           |
//+------------------------------------------------------------------+
struct SFTSExposureContext
  {
   int total_positions;
   int symbol_positions;
   int symbol_buy_positions;
   int symbol_sell_positions;

   int total_pending_orders;
   int symbol_pending_orders;
   int symbol_buy_pending_orders;
   int symbol_sell_pending_orders;

   double symbol_position_volume;
   double symbol_buy_volume;
   double symbol_sell_volume;
   double symbol_floating_profit;

   bool valid;

   void Reset()
     {
      total_positions            = 0;
      symbol_positions           = 0;
      symbol_buy_positions       = 0;
      symbol_sell_positions      = 0;
      total_pending_orders       = 0;
      symbol_pending_orders      = 0;
      symbol_buy_pending_orders  = 0;
      symbol_sell_pending_orders = 0;
      symbol_position_volume     = 0.0;
      symbol_buy_volume          = 0.0;
      symbol_sell_volume         = 0.0;
      symbol_floating_profit     = 0.0;
      valid                      = false;
     }
  };

//+------------------------------------------------------------------+
//| Complete Runtime Context snapshot.                               |
//+------------------------------------------------------------------+
struct SFTSRuntimeContextSnapshot
  {
   SFTSSymbolContext   symbol;
   SFTSAccountContext  account;
   SFTSTerminalContext terminal;
   SFTSExposureContext exposure;

   datetime refresh_time;
   ulong    refresh_sequence;
   bool     valid;

   void Reset()
     {
      symbol.Reset();
      account.Reset();
      terminal.Reset();
      exposure.Reset();
      refresh_time     = 0;
      refresh_sequence = 0;
      valid            = false;
     }
  };

//+------------------------------------------------------------------+
//| Runtime Context statistics.                                      |
//+------------------------------------------------------------------+
struct SFTSRuntimeContextStatistics
  {
   ulong refresh_attempts;
   ulong successful_refreshes;
   ulong failed_refreshes;

   ulong tick_refreshes;
   ulong symbol_property_refreshes;
   ulong account_refreshes;
   ulong exposure_refreshes;
   ulong terminal_refreshes;

   ulong new_tick_events;
   ulong new_bar_events;
   ulong stale_tick_events;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_refresh_time;
   datetime last_success_time;
   datetime last_failure_time;

   string last_error;

   void Reset()
     {
      refresh_attempts           = 0;
      successful_refreshes       = 0;
      failed_refreshes           = 0;
      tick_refreshes             = 0;
      symbol_property_refreshes  = 0;
      account_refreshes          = 0;
      exposure_refreshes         = 0;
      terminal_refreshes         = 0;
      new_tick_events            = 0;
      new_bar_events             = 0;
      stale_tick_events          = 0;
      publication_failures       = 0;
      initialization_time        = 0;
      last_refresh_time          = 0;
      last_success_time          = 0;
      last_failure_time          = 0;
      last_error                 = "";
     }
     
   double SuccessRatePercent() const
     {
       if(refresh_attempts == 0)
          return(0.0);

       return((double)successful_refreshes /
              (double)refresh_attempts *
              100.0);
     }

  };

//+------------------------------------------------------------------+
//| Authoritative Runtime Context module.                            |
//+------------------------------------------------------------------+
class CFTSRuntimeContext : public CFTSModule
  {
private:
   SFTSRuntimeContextConfig     m_config;
   SFTSRuntimeContextSnapshot   m_snapshot;
   SFTSRuntimeContextStatistics m_statistics;

   CFTSLogger             *m_logger;
   CFTSErrorHandler       *m_error_handler;
   CFTSPerformanceMonitor *m_performance_monitor;
   CFTSEventBus           *m_event_bus;

   bool m_initialized;
   bool m_running;
   bool m_symbol_properties_loaded;

   // Parameter-change restart hardening.
   // Once shutdown starts, refresh and event publication are prohibited.
   bool m_shutdown_in_progress;
   bool m_refresh_active;

   ulong m_refresh_sequence;

   datetime SafeCurrentTime()
     {
      datetime current_time = TimeCurrent();

      if(current_time <= 0)
         current_time = TimeLocal();

      return(current_time);
     }

   bool ReportFailure(const string operation,
                      const string message,
                      const int    error_code)
     {
      m_statistics.last_error       = message;
      m_statistics.last_failure_time= SafeCurrentTime();

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "RuntimeContext",
            StringFormat(
               "%s failed: %s",
               operation,
               message),
            error_code);
        }

      if(m_error_handler != NULL)
        {
         SFTSErrorContext context;
         context.Reset();

         context.module         = "RuntimeContext";
         context.operation      = operation;
         context.symbol         = m_config.symbol;
         context.timeframe      = m_config.timeframe;
         context.source         = FTS_ERROR_SOURCE_RUNTIME;
         context.timestamp      = SafeCurrentTime();
         context.attempt_number = 0;
         context.details        = message;

         SFTSErrorRecord record;

         int supplied_code = error_code;

         if(supplied_code == 0)
            supplied_code = 1;

         m_error_handler.ProcessError(
            supplied_code,
            message,
            context,
            record);
        }

      if(!m_shutdown_in_progress &&
         m_config.publish_health_warnings)
         PublishHealthWarning(operation,message,error_code);

      return(false);
     }

   bool PublishHealthWarning(const string operation,
                             const string message,
                             const int    error_code)
     {
      if(m_shutdown_in_progress ||
         !m_initialized ||
         m_event_bus == NULL)
         return(false);

      SFTSEvent event;
      event.Reset();

      event.type          = FTS_EVENT_HEALTH_WARNING;
      event.priority      = FTS_EVENT_PRIORITY_HIGH;
      event.dispatch_mode = FTS_EVENT_DISPATCH_SYNCHRONOUS;
      event.source        = "RuntimeContext";
      event.symbol        = m_config.symbol;
      event.timeframe     = m_config.timeframe;
      event.integer_value_1 = error_code;
      event.text_value_1    = operation;
      event.text_value_2    = message;

      string publish_error = "";

      const bool published =
         m_event_bus.Publish(
            event,
            publish_error);

      if(!published)
        {
         m_statistics.publication_failures++;
         return(false);
        }

      return(true);
     }

   bool PublishTickEvent()
     {
      if(m_shutdown_in_progress ||
         !m_initialized)
         return(true);

      if(!m_config.publish_tick_events ||
         m_event_bus == NULL)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type          = FTS_EVENT_NEW_TICK;
      event.priority      = FTS_EVENT_PRIORITY_NORMAL;
      event.dispatch_mode = FTS_EVENT_DISPATCH_SYNCHRONOUS;
      event.source        = "RuntimeContext";
      event.symbol        = m_config.symbol;
      event.timeframe     = m_config.timeframe;
      event.double_value_1= m_snapshot.symbol.bid;
      event.double_value_2= m_snapshot.symbol.ask;
      event.integer_value_1 =
         (long)m_snapshot.symbol.tick_time_milliseconds;
      event.datetime_value_1 =
         m_snapshot.symbol.tick_time;

      string publish_error = "";

      const bool published =
         m_event_bus.Publish(
            event,
            publish_error);

      if(!published)
        {
         m_statistics.publication_failures++;
         return(false);
        }

      m_statistics.new_tick_events++;
      return(true);
     }

   bool PublishNewBarEvent()
     {
      if(m_shutdown_in_progress ||
         !m_initialized)
         return(true);

      if(!m_config.publish_new_bar_events ||
         m_event_bus == NULL)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type          = FTS_EVENT_NEW_BAR;
      event.priority      = FTS_EVENT_PRIORITY_HIGH;
      event.dispatch_mode = FTS_EVENT_DISPATCH_SYNCHRONOUS;
      event.source        = "RuntimeContext";
      event.symbol        = m_config.symbol;
      event.timeframe     = m_config.timeframe;
      event.datetime_value_1 =
         m_snapshot.symbol.current_bar_time;
      event.datetime_value_2 =
         m_snapshot.symbol.previous_bar_time;
      event.double_value_1 =
         m_snapshot.symbol.bid;
      event.double_value_2 =
         m_snapshot.symbol.ask;

      string publish_error = "";

      const bool published =
         m_event_bus.Publish(
            event,
            publish_error);

      if(!published)
        {
         m_statistics.publication_failures++;
         return(false);
        }

      m_statistics.new_bar_events++;
      return(true);
     }

   bool RefreshTerminal(string &error_message)
     {
      error_message = "";

      m_snapshot.terminal.Reset();

      m_snapshot.terminal.connected =
         (bool)TerminalInfoInteger(
            TERMINAL_CONNECTED);

      m_snapshot.terminal.trade_allowed =
         (bool)TerminalInfoInteger(
            TERMINAL_TRADE_ALLOWED);

      m_snapshot.terminal.dlls_allowed =
         (bool)TerminalInfoInteger(
            TERMINAL_DLLS_ALLOWED);

      m_snapshot.terminal.email_enabled =
         (bool)TerminalInfoInteger(
            TERMINAL_EMAIL_ENABLED);

      m_snapshot.terminal.notifications_enabled =
         (bool)TerminalInfoInteger(
            TERMINAL_NOTIFICATIONS_ENABLED);

      m_snapshot.terminal.vps =
         (bool)TerminalInfoInteger(
            TERMINAL_VPS);

      m_snapshot.terminal.tester =
         (bool)MQLInfoInteger(
            MQL_TESTER);

      m_snapshot.terminal.optimization =
         (bool)MQLInfoInteger(
            MQL_OPTIMIZATION);

      m_snapshot.terminal.visual_mode =
         (bool)MQLInfoInteger(
            MQL_VISUAL_MODE);

      m_snapshot.terminal.ping_last_microseconds =
         TerminalInfoInteger(
            TERMINAL_PING_LAST);

      m_snapshot.terminal.build =
         (int)TerminalInfoInteger(
            TERMINAL_BUILD);

      m_snapshot.terminal.terminal_name =
         TerminalInfoString(
            TERMINAL_NAME);

      m_snapshot.terminal.terminal_company =
         TerminalInfoString(
            TERMINAL_COMPANY);

      m_snapshot.terminal.terminal_path =
         TerminalInfoString(
            TERMINAL_PATH);

      m_snapshot.terminal.data_path =
         TerminalInfoString(
            TERMINAL_DATA_PATH);

      if(m_config.require_terminal_connection &&
         !m_snapshot.terminal.connected &&
         !m_snapshot.terminal.tester)
        {
         error_message =
            "Terminal is not connected.";
         return(false);
        }

      if(m_config.require_trade_permission &&
         (!m_snapshot.terminal.trade_allowed ||
          !MQLInfoInteger(MQL_TRADE_ALLOWED)))
        {
         error_message =
            "Automated trading permission is unavailable.";
         return(false);
        }

      m_snapshot.terminal.valid = true;
      m_statistics.terminal_refreshes++;

      return(true);
     }

   bool RefreshSymbolProperties(string &error_message)
     {
      error_message = "";

      ResetLastError();

      if(!SymbolSelect(
            m_config.symbol,
            true))
        {
         error_message =
            StringFormat(
               "SymbolSelect failed for %s. Error=%d.",
               m_config.symbol,
               GetLastError());

         return(false);
        }

      m_snapshot.symbol.symbol =
         m_config.symbol;

      m_snapshot.symbol.timeframe =
         m_config.timeframe;

      m_snapshot.symbol.selected =
         (bool)SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_SELECT);

      m_snapshot.symbol.synchronized =
         SymbolIsSynchronized(
            m_config.symbol);

      if(m_config.require_symbol_synchronization &&
         !m_snapshot.symbol.synchronized)
        {
         error_message =
            StringFormat(
               "Symbol %s is not synchronized.",
               m_config.symbol);

         return(false);
        }

      m_snapshot.symbol.digits =
         (int)SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_DIGITS);

      m_snapshot.symbol.point =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_POINT);

      m_snapshot.symbol.tick_size =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_TRADE_TICK_SIZE);

      m_snapshot.symbol.tick_value =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_TRADE_TICK_VALUE);

      m_snapshot.symbol.tick_value_profit =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_TRADE_TICK_VALUE_PROFIT);

      m_snapshot.symbol.tick_value_loss =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_TRADE_TICK_VALUE_LOSS);

      m_snapshot.symbol.contract_size =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_TRADE_CONTRACT_SIZE);

      m_snapshot.symbol.volume_min =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_VOLUME_MIN);

      m_snapshot.symbol.volume_max =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_VOLUME_MAX);

      m_snapshot.symbol.volume_step =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_VOLUME_STEP);

      m_snapshot.symbol.volume_limit =
         SymbolInfoDouble(
            m_config.symbol,
            SYMBOL_VOLUME_LIMIT);

      m_snapshot.symbol.stops_level_points =
         (int)SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_TRADE_STOPS_LEVEL);

      m_snapshot.symbol.freeze_level_points =
         (int)SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_TRADE_FREEZE_LEVEL);

      m_snapshot.symbol.spread_points_reported =
         (int)SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_SPREAD);

      m_snapshot.symbol.trade_mode =
         SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_TRADE_MODE);

      m_snapshot.symbol.filling_mode =
         SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_FILLING_MODE);

      m_snapshot.symbol.order_mode =
         SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_ORDER_MODE);

      m_snapshot.symbol.available_bars =
         Bars(
            m_config.symbol,
            m_config.timeframe);

      if(m_snapshot.symbol.available_bars <
         m_config.minimum_required_bars)
        {
         error_message =
            StringFormat(
               "Insufficient bars for %s %s. Available=%d Required=%d.",
               m_config.symbol,
               EnumToString(m_config.timeframe),
               m_snapshot.symbol.available_bars,
               m_config.minimum_required_bars);

         return(false);
        }

      if(m_snapshot.symbol.point <= 0.0 ||
         m_snapshot.symbol.tick_size <= 0.0)
        {
         error_message =
            "Invalid symbol point or tick size.";
         return(false);
        }

      m_snapshot.symbol.properties_valid =
         true;

      m_symbol_properties_loaded = true;
      m_statistics.symbol_property_refreshes++;

      return(true);
     }

   bool RefreshTick(string &error_message)
     {
      error_message = "";

      MqlTick current_tick;
      ZeroMemory(current_tick);

      ResetLastError();

      if(!SymbolInfoTick(
            m_config.symbol,
            current_tick))
        {
         error_message =
            StringFormat(
               "SymbolInfoTick failed for %s. Error=%d.",
               m_config.symbol,
               GetLastError());

         return(false);
        }

      if(m_config.require_valid_tick &&
         (current_tick.bid <= 0.0 ||
          current_tick.ask <= 0.0 ||
          current_tick.ask < current_tick.bid))
        {
         error_message =
            "Received invalid Bid/Ask values.";
         return(false);
        }

      const long previous_time_msc =
         m_snapshot.symbol.tick_time_milliseconds;

      m_snapshot.symbol.tick =
         current_tick;

      m_snapshot.symbol.bid =
         current_tick.bid;

      m_snapshot.symbol.ask =
         current_tick.ask;

      m_snapshot.symbol.last =
         current_tick.last;

      m_snapshot.symbol.tick_time =
         current_tick.time;

      m_snapshot.symbol.tick_time_milliseconds =
         current_tick.time_msc;

      m_snapshot.symbol.spread_price =
         current_tick.ask -
         current_tick.bid;

      if(m_snapshot.symbol.point > 0.0)
        {
         m_snapshot.symbol.spread_points =
            m_snapshot.symbol.spread_price /
            m_snapshot.symbol.point;
        }
      else
        {
         m_snapshot.symbol.spread_points = 0.0;
        }

      m_snapshot.symbol.new_tick =
         (previous_time_msc == 0 ||
          current_tick.time_msc !=
             previous_time_msc);

      const datetime now =
         SafeCurrentTime();

      m_snapshot.symbol.tick_stale = false;

      if(current_tick.time > 0 &&
         now >= current_tick.time &&
         now - current_tick.time >
            m_config.stale_tick_seconds)
        {
         m_snapshot.symbol.tick_stale = true;
         m_statistics.stale_tick_events++;
        }

      m_snapshot.symbol.tick_valid =
         (current_tick.bid > 0.0 &&
          current_tick.ask > 0.0 &&
          current_tick.ask >=
             current_tick.bid);

      m_statistics.tick_refreshes++;

      return(true);
     }

   bool RefreshBarState(string &error_message)
     {
      error_message = "";

      ResetLastError();

      const datetime bar_time =
         iTime(
            m_config.symbol,
            m_config.timeframe,
            0);

      if(bar_time <= 0)
        {
         error_message =
            StringFormat(
               "Unable to read current bar time. Error=%d.",
               GetLastError());

         return(false);
        }

      m_snapshot.symbol.new_bar = false;

      if(m_snapshot.symbol.current_bar_time == 0)
        {
         m_snapshot.symbol.current_bar_time =
            bar_time;

         m_snapshot.symbol.previous_bar_time =
            0;

         return(true);
        }

      if(bar_time !=
         m_snapshot.symbol.current_bar_time)
        {
         m_snapshot.symbol.previous_bar_time =
            m_snapshot.symbol.current_bar_time;

         m_snapshot.symbol.current_bar_time =
            bar_time;

         m_snapshot.symbol.new_bar = true;
        }

      return(true);
     }

   bool RefreshAccount(string &error_message)
     {
      error_message = "";

      m_snapshot.account.Reset();

      m_snapshot.account.login =
         AccountInfoInteger(
            ACCOUNT_LOGIN);

      m_snapshot.account.name =
         AccountInfoString(
            ACCOUNT_NAME);

      m_snapshot.account.server =
         AccountInfoString(
            ACCOUNT_SERVER);

      m_snapshot.account.company =
         AccountInfoString(
            ACCOUNT_COMPANY);

      m_snapshot.account.currency =
         AccountInfoString(
            ACCOUNT_CURRENCY);

      m_snapshot.account.balance =
         AccountInfoDouble(
            ACCOUNT_BALANCE);

      m_snapshot.account.equity =
         AccountInfoDouble(
            ACCOUNT_EQUITY);

      m_snapshot.account.profit =
         AccountInfoDouble(
            ACCOUNT_PROFIT);

      m_snapshot.account.credit =
         AccountInfoDouble(
            ACCOUNT_CREDIT);

      m_snapshot.account.margin =
         AccountInfoDouble(
            ACCOUNT_MARGIN);

      m_snapshot.account.free_margin =
         AccountInfoDouble(
            ACCOUNT_MARGIN_FREE);

      m_snapshot.account.margin_level =
         AccountInfoDouble(
            ACCOUNT_MARGIN_LEVEL);

      m_snapshot.account.leverage =
         AccountInfoInteger(
            ACCOUNT_LEVERAGE);

      m_snapshot.account.margin_mode =
         AccountInfoInteger(
            ACCOUNT_MARGIN_MODE);

      m_snapshot.account.stopout_mode =
         AccountInfoInteger(
            ACCOUNT_MARGIN_SO_MODE);

      m_snapshot.account.stopout_call_level =
         AccountInfoDouble(
            ACCOUNT_MARGIN_SO_CALL);

      m_snapshot.account.stopout_stop_level =
         AccountInfoDouble(
            ACCOUNT_MARGIN_SO_SO);

      m_snapshot.account.trade_allowed =
         (bool)AccountInfoInteger(
            ACCOUNT_TRADE_ALLOWED);

      m_snapshot.account.expert_trade_allowed =
         (bool)AccountInfoInteger(
            ACCOUNT_TRADE_EXPERT);

      m_snapshot.account.fifo_close =
         (bool)AccountInfoInteger(
            ACCOUNT_FIFO_CLOSE);

      m_snapshot.account.hedge_allowed =
         (bool)AccountInfoInteger(
            ACCOUNT_HEDGE_ALLOWED);

      if(m_snapshot.account.login <= 0 &&
         !m_snapshot.terminal.tester)
        {
         error_message =
            "Invalid account login.";
         return(false);
        }

      if(!MathIsValidNumber(
            m_snapshot.account.balance) ||
         !MathIsValidNumber(
            m_snapshot.account.equity) ||
         !MathIsValidNumber(
            m_snapshot.account.free_margin))
        {
         error_message =
            "Account values contain invalid numbers.";
         return(false);
        }

      m_snapshot.account.valid = true;
      m_statistics.account_refreshes++;

      return(true);
     }

   bool RefreshExposure(string &error_message)
     {
      error_message = "";

      m_snapshot.exposure.Reset();

      const int total_positions =
         PositionsTotal();

      m_snapshot.exposure.total_positions =
         total_positions;

      for(int i = 0;
          i < total_positions;
          i++)
        {
         const ulong ticket =
            PositionGetTicket(i);

         if(ticket == 0)
            continue;

         if(!PositionSelectByTicket(ticket))
            continue;

         const string position_symbol =
            PositionGetString(
               POSITION_SYMBOL);

         if(position_symbol !=
            m_config.symbol)
            continue;

         const long position_type =
            PositionGetInteger(
               POSITION_TYPE);

         const double volume =
            PositionGetDouble(
               POSITION_VOLUME);

         const double profit =
            PositionGetDouble(
               POSITION_PROFIT);

         m_snapshot.exposure.symbol_positions++;

         m_snapshot.exposure
            .symbol_position_volume +=
               volume;

         m_snapshot.exposure
            .symbol_floating_profit +=
               profit;

         if(position_type ==
            POSITION_TYPE_BUY)
           {
            m_snapshot.exposure
               .symbol_buy_positions++;

            m_snapshot.exposure
               .symbol_buy_volume +=
                  volume;
           }
         else if(position_type ==
                 POSITION_TYPE_SELL)
           {
            m_snapshot.exposure
               .symbol_sell_positions++;

            m_snapshot.exposure
               .symbol_sell_volume +=
                  volume;
           }
        }

      const int total_orders =
         OrdersTotal();

      m_snapshot.exposure.total_pending_orders =
         total_orders;

      for(int i = 0;
          i < total_orders;
          i++)
        {
         const ulong ticket =
            OrderGetTicket(i);

         if(ticket == 0)
            continue;

         if(!OrderSelect(ticket))
            continue;

         const string order_symbol =
            OrderGetString(
               ORDER_SYMBOL);

         if(order_symbol !=
            m_config.symbol)
            continue;

         const long order_type =
            OrderGetInteger(
               ORDER_TYPE);

         m_snapshot.exposure
            .symbol_pending_orders++;

         if(order_type ==
               ORDER_TYPE_BUY_LIMIT ||
            order_type ==
               ORDER_TYPE_BUY_STOP ||
            order_type ==
               ORDER_TYPE_BUY_STOP_LIMIT)
           {
            m_snapshot.exposure
               .symbol_buy_pending_orders++;
           }
         else if(order_type ==
                    ORDER_TYPE_SELL_LIMIT ||
                 order_type ==
                    ORDER_TYPE_SELL_STOP ||
                 order_type ==
                    ORDER_TYPE_SELL_STOP_LIMIT)
           {
            m_snapshot.exposure
               .symbol_sell_pending_orders++;
           }
        }

      m_snapshot.exposure.valid = true;
      m_statistics.exposure_refreshes++;

      return(true);
     }

   bool BuildSnapshotValidity()
     {
      m_snapshot.valid =
         m_snapshot.symbol.IsValid() &&
         m_snapshot.account.valid &&
         m_snapshot.terminal.valid &&
         m_snapshot.exposure.valid;

      return(m_snapshot.valid);
     }

public:
                     CFTSRuntimeContext()
     {
      m_logger              = NULL;
      m_error_handler       = NULL;
      m_performance_monitor = NULL;
      m_event_bus           = NULL;

      m_initialized              = false;
      m_running                  = false;
      m_symbol_properties_loaded = false;
      m_shutdown_in_progress     = false;
      m_refresh_active           = false;
      m_refresh_sequence         = 0;

      m_config.SetDefaults();
      m_snapshot.Reset();
      m_statistics.Reset();
     }

   bool Configure(
      SFTSRuntimeContextConfig &configuration,
      CFTSLogger               *logger,
      CFTSErrorHandler         *error_handler,
      CFTSPerformanceMonitor   *performance_monitor,
      CFTSEventBus             *event_bus,
      string                   &error_message)
     {
      error_message = "";

      if(m_initialized ||
         m_running ||
         m_refresh_active)
        {
         error_message =
            "Runtime Context must be fully stopped before configuration.";

         return(false);
        }

      if(m_shutdown_in_progress)
        {
         error_message =
            "Runtime Context shutdown is still in progress.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      // Configure always begins from a clean, reusable lifecycle baseline.
      m_snapshot.Reset();
      m_statistics.Reset();
      m_symbol_properties_loaded=false;
      m_refresh_sequence=0;

      m_config              = configuration;
      m_logger              = logger;
      m_error_handler       = error_handler;
      m_performance_monitor = performance_monitor;
      m_event_bus           = event_bus;

      return(true);
     }

   virtual string Name()
     {
      return("RuntimeContext");
     }

   virtual bool Initialize(
      string &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Runtime Context is already initialized.";

         return(false);
        }

      if(!m_config.Validate(
            error_message))
         return(false);

      m_snapshot.Reset();
      m_statistics.Reset();

      m_snapshot.symbol.symbol =
         m_config.symbol;

      m_snapshot.symbol.timeframe =
         m_config.timeframe;

      m_refresh_sequence         = 0;
      m_symbol_properties_loaded = false;
      m_running                  = false;
      m_shutdown_in_progress     = false;
      m_refresh_active           = false;

      m_statistics.initialization_time =
         SafeCurrentTime();

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "RuntimeContext.Refresh",
            "RuntimeContext",
            5000);

         m_performance_monitor.RegisterMetric(
            "RuntimeContext.Symbol",
            "RuntimeContext",
            5000);

         m_performance_monitor.RegisterMetric(
            "RuntimeContext.Account",
            "RuntimeContext",
            5000);

         m_performance_monitor.RegisterMetric(
            "RuntimeContext.Exposure",
            "RuntimeContext",
            5000);
        }

      m_initialized = true;

      if(!Refresh(error_message))
        {
         m_initialized = false;
         return(false);
        }

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "RuntimeContext",
            StringFormat(
               "Runtime Context initialized: symbol=%s timeframe=%s.",
               m_config.symbol,
               EnumToString(
                  m_config.timeframe)));
        }

      return(true);
     }

   virtual bool Start(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Runtime Context is not initialized.";

         return(false);
        }

      if(m_shutdown_in_progress)
        {
         error_message =
            "Runtime Context cannot start while shutdown is in progress.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Runtime Context is already running.";

         return(false);
        }

      m_running = true;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "RuntimeContext",
            "Runtime Context started.");
        }

      return(true);
     }

   virtual bool Stop(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
         return(true);

      m_running = false;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "RuntimeContext",
            "Runtime Context stopped.");
        }

      return(true);
     }

   virtual bool Shutdown(
      string &error_message)
     {
      error_message = "";

      // Close runtime authority before any logging or pointer release.
      m_shutdown_in_progress = true;
      m_running = false;

      // MQL5 event handlers are serialized, so this should not normally
      // occur. Treat it as a fail-closed lifecycle violation if it does.
      if(m_refresh_active)
        {
         error_message =
            "Runtime Context shutdown was requested during an active refresh.";

         return(false);
        }

      const bool was_initialized = m_initialized;

      if(was_initialized &&
         m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "RuntimeContext",
            StringFormat(
               "Runtime Context shutdown: %s",
               StatisticsText()));
        }

      // Invalidate runtime state before releasing shared dependencies.
      m_initialized = false;
      m_symbol_properties_loaded = false;
      m_refresh_sequence = 0;

      m_snapshot.Reset();
      m_statistics.Reset();

      // Runtime Context never owns these dependencies. Releasing the
      // references prevents stale publication after parameter restarts.
      m_event_bus           = NULL;
      m_performance_monitor = NULL;
      m_error_handler       = NULL;
      m_logger              = NULL;

      // Restore a constructor-equivalent reusable configuration baseline.
      m_config.SetDefaults();

      m_refresh_active = false;
      m_shutdown_in_progress = false;

      return(true);
     }

   virtual ENUM_FTS_MODULE_HEALTH HealthCheck(
      string &health_message)
     {
      health_message = "";

      if(!m_initialized)
        {
         health_message =
            "Runtime Context is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_snapshot.valid)
        {
         health_message =
            "Runtime Context snapshot is invalid.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_snapshot.symbol.tick_stale)
        {
         health_message =
            "Latest market tick is stale.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(m_config.require_terminal_connection &&
         !m_snapshot.terminal.connected &&
         !m_snapshot.terminal.tester)
        {
         health_message =
            "Terminal connection is unavailable.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_config.require_symbol_synchronization &&
         !m_snapshot.symbol.synchronized)
        {
         health_message =
            "Configured symbol is not synchronized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      health_message =
         "Runtime Context is healthy.";

      return(FTS_MODULE_HEALTH_HEALTHY);
     }

   virtual bool Reset(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Runtime Context is not initialized.";

         return(false);
        }

      const bool was_running =
         m_running;

      m_snapshot.Reset();
      m_statistics.Reset();

      m_snapshot.symbol.symbol =
         m_config.symbol;

      m_snapshot.symbol.timeframe =
         m_config.timeframe;

      m_refresh_sequence         = 0;
      m_symbol_properties_loaded = false;
      m_running                  = was_running;

      m_statistics.initialization_time =
         SafeCurrentTime();

      return(Refresh(error_message));
     }

   bool Refresh(string &error_message)
     {
      error_message="";

      if(m_shutdown_in_progress)
        {
         error_message=
            "Runtime Context refresh is prohibited during shutdown.";

         return(false);
        }

      if(m_refresh_active)
        {
         error_message=
            "Runtime Context refresh is already active.";

         return(false);
        }

      m_refresh_active=true;

      const bool refreshed=
         RefreshInternal(error_message);

      m_refresh_active=false;

      return(refreshed);
     }

private:
   bool RefreshInternal(string &error_message)
     {
      error_message = "";

      if(m_shutdown_in_progress)
        {
         error_message =
            "Runtime Context refresh was cancelled because shutdown started.";

         return(false);
        }

      if(!m_initialized)
        {
         error_message =
            "Runtime Context is not initialized.";

         return(false);
        }

      const ulong refresh_start =
         GetMicrosecondCount();

      m_statistics.refresh_attempts++;
      m_statistics.last_refresh_time =
         SafeCurrentTime();

      m_snapshot.symbol.new_tick = false;
      m_snapshot.symbol.new_bar  = false;

      string local_error = "";

      if(!RefreshTerminal(local_error))
        {
         m_statistics.failed_refreshes++;

         RecordPerformance(
            "RuntimeContext.Refresh",
            refresh_start,
            false);

         error_message = local_error;

         return(ReportFailure(
            "RefreshTerminal",
            local_error,
            GetLastError()));
        }

      if(!m_symbol_properties_loaded ||
         m_config
            .refresh_symbol_properties_every_cycle)
        {
         const ulong symbol_start =
            GetMicrosecondCount();

         if(!RefreshSymbolProperties(
               local_error))
           {
            m_statistics.failed_refreshes++;

            RecordPerformance(
               "RuntimeContext.Symbol",
               symbol_start,
               false);

            RecordPerformance(
               "RuntimeContext.Refresh",
               refresh_start,
               false);

            error_message = local_error;

            return(ReportFailure(
               "RefreshSymbolProperties",
               local_error,
               GetLastError()));
           }

         RecordPerformance(
            "RuntimeContext.Symbol",
            symbol_start,
            true);
        }

      if(!RefreshTick(local_error))
        {
         m_statistics.failed_refreshes++;

         RecordPerformance(
            "RuntimeContext.Refresh",
            refresh_start,
            false);

         error_message = local_error;

         return(ReportFailure(
            "RefreshTick",
            local_error,
            GetLastError()));
        }

      if(!RefreshBarState(local_error))
        {
         m_statistics.failed_refreshes++;

         RecordPerformance(
            "RuntimeContext.Refresh",
            refresh_start,
            false);

         error_message = local_error;

         return(ReportFailure(
            "RefreshBarState",
            local_error,
            GetLastError()));
        }

      if(m_config.refresh_account_every_cycle ||
         !m_snapshot.account.valid)
        {
         const ulong account_start =
            GetMicrosecondCount();

         if(!RefreshAccount(local_error))
           {
            m_statistics.failed_refreshes++;

            RecordPerformance(
               "RuntimeContext.Account",
               account_start,
               false);

            RecordPerformance(
               "RuntimeContext.Refresh",
               refresh_start,
               false);

            error_message = local_error;

            return(ReportFailure(
               "RefreshAccount",
               local_error,
               GetLastError()));
           }

         RecordPerformance(
            "RuntimeContext.Account",
            account_start,
            true);
        }

      if(m_config.refresh_exposure_every_cycle ||
         !m_snapshot.exposure.valid)
        {
         const ulong exposure_start =
            GetMicrosecondCount();

         if(!RefreshExposure(local_error))
           {
            m_statistics.failed_refreshes++;

            RecordPerformance(
               "RuntimeContext.Exposure",
               exposure_start,
               false);

            RecordPerformance(
               "RuntimeContext.Refresh",
               refresh_start,
               false);

            error_message = local_error;

            return(ReportFailure(
               "RefreshExposure",
               local_error,
               GetLastError()));
           }

         RecordPerformance(
            "RuntimeContext.Exposure",
            exposure_start,
            true);
        }

      m_refresh_sequence++;

      m_snapshot.refresh_sequence =
         m_refresh_sequence;

      m_snapshot.refresh_time =
         SafeCurrentTime();

      BuildSnapshotValidity();

      if(!m_snapshot.valid)
        {
         m_statistics.failed_refreshes++;

         RecordPerformance(
            "RuntimeContext.Refresh",
            refresh_start,
            false);

         error_message =
            "Runtime Context snapshot is invalid after refresh.";

         return(ReportFailure(
            "BuildSnapshotValidity",
            error_message,
            1));
        }

      m_statistics.successful_refreshes++;
      m_statistics.last_success_time =
         m_snapshot.refresh_time;

      // A shutdown transition invalidates this refresh result and prohibits
      // every publication, including health, tick, and new-bar events.
      if(m_shutdown_in_progress)
        {
         error_message=
            "Runtime Context refresh was cancelled during shutdown.";

         return(false);
        }

      if(m_snapshot.symbol.new_tick)
         PublishTickEvent();

      if(m_snapshot.symbol.new_bar)
         PublishNewBarEvent();

      RecordPerformance(
         "RuntimeContext.Refresh",
         refresh_start,
         true);

      return(true);
     }

public:
   void RecordPerformance(
      const string metric_name,
      const ulong  start_microseconds,
      const bool   succeeded)
     {
      if(m_performance_monitor == NULL)
         return;

      const ulong elapsed =
         GetMicrosecondCount() -
         start_microseconds;

      m_performance_monitor.Record(
         metric_name,
         elapsed,
         succeeded);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsRunning()
     {
      return(m_running);
     }

   bool IsShutdownInProgress()
     {
      return(m_shutdown_in_progress);
     }

   bool IsRefreshActive()
     {
      return(m_refresh_active);
     }

   bool IsValid()
     {
      return(m_snapshot.valid);
     }

   SFTSRuntimeContextSnapshot Snapshot()
     {
      return(m_snapshot);
     }

   SFTSSymbolContext Symbol()
     {
      return(m_snapshot.symbol);
     }

   SFTSAccountContext Account()
     {
      return(m_snapshot.account);
     }

   SFTSTerminalContext Terminal()
     {
      return(m_snapshot.terminal);
     }

   SFTSExposureContext Exposure()
     {
      return(m_snapshot.exposure);
     }

   SFTSRuntimeContextStatistics Statistics()
     {
      return(m_statistics);
     }

   string SummaryText()
     {
      return(StringFormat(
         "symbol=%s timeframe=%s bid=%.*f ask=%.*f spread_points=%.2f bars=%d connected=%s equity=%.2f free_margin=%.2f positions=%d pending=%d refresh=%I64u valid=%s",
         m_snapshot.symbol.symbol,
         EnumToString(
            m_snapshot.symbol.timeframe),
         m_snapshot.symbol.digits,
         m_snapshot.symbol.bid,
         m_snapshot.symbol.digits,
         m_snapshot.symbol.ask,
         m_snapshot.symbol.spread_points,
         m_snapshot.symbol.available_bars,
         m_snapshot.terminal.connected ?
            "true" : "false",
         m_snapshot.account.equity,
         m_snapshot.account.free_margin,
         m_snapshot.exposure.symbol_positions,
         m_snapshot.exposure.symbol_pending_orders,
         m_snapshot.refresh_sequence,
         m_snapshot.valid ?
            "true" : "false"));
     }

   string StatisticsText()
     {
      return(StringFormat(
         "attempts=%I64u success=%I64u failure=%I64u success_rate=%.2f%% tick=%I64u symbol=%I64u account=%I64u exposure=%I64u terminal=%I64u new_tick_events=%I64u new_bar_events=%I64u stale_ticks=%I64u publication_failures=%I64u last_error=%s",
         m_statistics.refresh_attempts,
         m_statistics.successful_refreshes,
         m_statistics.failed_refreshes,
         m_statistics.SuccessRatePercent(),
         m_statistics.tick_refreshes,
         m_statistics.symbol_property_refreshes,
         m_statistics.account_refreshes,
         m_statistics.exposure_refreshes,
         m_statistics.terminal_refreshes,
         m_statistics.new_tick_events,
         m_statistics.new_bar_events,
         m_statistics.stale_tick_events,
         m_statistics.publication_failures,
         m_statistics.last_error));
     }
  };

#endif