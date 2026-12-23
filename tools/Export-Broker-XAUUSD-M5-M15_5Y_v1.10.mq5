//+------------------------------------------------------------------+
//| Export-Broker-XAUUSD-M5-M15_5Y_v1.10.mq5                          |
//| Exports current MT5 broker XAUUSD M5/M15 closed bars from 2021.  |
//| No external feed, synthetic bars, interpolation or gap filling.  |
//+------------------------------------------------------------------+
#property strict
#property script_show_inputs
#property version   "1.10"
#property description "Export current broker XAUUSD M5/M15 closed bars from 2021 for Elliott Wave diagnostics."

input datetime InpFromTime       = D'2021.01.01 00:00';
input string   InpOutputFolder   = "EWI_Broker_Export_2021_2026";
input bool     InpExportM5       = true;
input bool     InpExportM15      = true;
input int      InpMinimumBarsM5  = 340000;
input int      InpMinimumBarsM15 = 113000;
input int      InpMaxFirstBarDelayDays = 31;

string SafeFilePart(string value)
{
   StringReplace(value, ".", "_");
   StringReplace(value, "/", "_");
   StringReplace(value, "\\", "_");
   StringReplace(value, ":", "_");
   StringReplace(value, "*", "_");
   StringReplace(value, "?", "_");
   StringReplace(value, "\" ", "_");
   StringReplace(value, "<", "_");
   StringReplace(value, ">", "_");
   StringReplace(value, "|", "_");
   return value;
}

bool WriteMeta(const string path,
               const string symbol,
               const ENUM_TIMEFRAMES timeframe,
               const int digits,
               const double point,
               const int rows,
               const datetime firstTime,
               const datetime lastTime,
               const datetime currentBarTime)
{
   int handle = FileOpen(path, FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(handle == INVALID_HANDLE)
   {
      PrintFormat("EXPORT_FAIL meta FileOpen error=%d path=%s", GetLastError(), path);
      return false;
   }

   FileWriteString(handle, "export_status=PASS\r\n");
   FileWriteString(handle, "source=MT5_CURRENT_BROKER\r\n");
   FileWriteString(handle, "symbol=" + symbol + "\r\n");
   FileWriteString(handle, "timeframe=" + EnumToString(timeframe) + "\r\n");
   FileWriteString(handle, "digits=" + IntegerToString(digits) + "\r\n");
   FileWriteString(handle, "point=" + DoubleToString(point, 10) + "\r\n");
   FileWriteString(handle, "rows=" + IntegerToString(rows) + "\r\n");
   FileWriteString(handle, "first_bar_server_time=" + TimeToString(firstTime, TIME_DATE | TIME_MINUTES) + "\r\n");
   FileWriteString(handle, "last_closed_bar_server_time=" + TimeToString(lastTime, TIME_DATE | TIME_MINUTES) + "\r\n");
   FileWriteString(handle, "current_bar_open_server_time_excluded=" + TimeToString(currentBarTime, TIME_DATE | TIME_MINUTES) + "\r\n");
   FileWriteString(handle, "time_basis=raw MT5 MqlRates.time in broker trade-server clock; no UTC conversion\r\n");
   FileWriteString(handle, "price_basis=broker chart BID OHLC; no synthetic bars; no interpolation; no missing-session fill\r\n");
   FileWriteString(handle, "spread_available=true; spread stored in CSV points\r\n");
   FileWriteString(handle, "volume_column=tick_volume; real_volume and spread preserved\r\n");
   FileWriteString(handle, "minimum_rows_M5=" + IntegerToString(InpMinimumBarsM5) + "\r\n");
   FileWriteString(handle, "minimum_rows_M15=" + IntegerToString(InpMinimumBarsM15) + "\r\n");
   FileClose(handle);
   return true;
}

bool ExportTimeframe(const string symbol,
                     const ENUM_TIMEFRAMES timeframe,
                     const int digits,
                     const double point,
                     const datetime nowServer,
                     const string safeSymbol)
{
   MqlRates rates[];
   ArraySetAsSeries(rates, false);
   ResetLastError();
   int copied = CopyRates(symbol, timeframe, InpFromTime, nowServer, rates);
   if(copied <= 0)
   {
      PrintFormat("EXPORT_FAIL symbol=%s timeframe=%s CopyRates=%d error=%d. Ensure broker history is available in MT5.",
                  symbol, EnumToString(timeframe), copied, GetLastError());
      return false;
   }

   datetime currentBarTime = iTime(symbol, timeframe, 0);
   int usable = copied;
   if(currentBarTime > 0 && rates[usable - 1].time == currentBarTime)
      --usable;

   int minimumBars = (timeframe == PERIOD_M5 ? InpMinimumBarsM5 : InpMinimumBarsM15);
   if(usable < minimumBars)
   {
      PrintFormat("EXPORT_FAIL symbol=%s timeframe=%s closedBars=%d requiredMinimum=%d. This is not a five-year-complete export; load more broker history and rerun.",
                  symbol, EnumToString(timeframe), usable, minimumBars);
      return false;
   }

   long firstDelaySeconds = (long)rates[0].time - (long)InpFromTime;
   if(firstDelaySeconds > (long)InpMaxFirstBarDelayDays * 86400)
   {
      PrintFormat("EXPORT_FAIL symbol=%s timeframe=%s first actual bar=%s is %d days after requested start=%s; broker history is incomplete at the beginning.",
                  symbol, EnumToString(timeframe),
                  TimeToString(rates[0].time, TIME_DATE | TIME_MINUTES),
                  (int)(firstDelaySeconds / 86400),
                  TimeToString(InpFromTime, TIME_DATE | TIME_MINUTES));
      return false;
   }

   for(int i = 1; i < usable; ++i)
   {
      if(rates[i].time <= rates[i - 1].time)
      {
         PrintFormat("EXPORT_FAIL non-increasing broker timestamps at row=%d timeframe=%s", i, EnumToString(timeframe));
         return false;
      }
   }

   string tfName = (timeframe == PERIOD_M5 ? "M5" : "M15");
   string baseName = safeSymbol + "_" + tfName + "_BROKER_" +
                     TimeToString(InpFromTime, TIME_DATE);
   StringReplace(baseName, ".", "");
   StringReplace(baseName, "-", "");
   string csvPath = InpOutputFolder + "\\" + baseName + ".csv";
   string metaPath = InpOutputFolder + "\\" + baseName + ".meta.txt";

   int handle = FileOpen(csvPath, FILE_WRITE | FILE_CSV | FILE_ANSI, ',');
   if(handle == INVALID_HANDLE)
   {
      PrintFormat("EXPORT_FAIL CSV FileOpen error=%d path=%s", GetLastError(), csvPath);
      return false;
   }

   FileWrite(handle, "timestamp", "open", "high", "low", "close", "volume", "spread", "real_volume");
   for(int i = 0; i < usable; ++i)
   {
      long timestampMs = ((long)rates[i].time) * 1000;
      uint written = FileWrite(handle,
                               LongToString(timestampMs),
                               DoubleToString(rates[i].open, digits),
                               DoubleToString(rates[i].high, digits),
                               DoubleToString(rates[i].low, digits),
                               DoubleToString(rates[i].close, digits),
                               LongToString((long)rates[i].tick_volume),
                               IntegerToString((int)rates[i].spread),
                               LongToString((long)rates[i].real_volume));
      if(written == 0)
      {
         PrintFormat("EXPORT_FAIL CSV write error=%d row=%d path=%s", GetLastError(), i, csvPath);
         FileClose(handle);
         return false;
      }
   }
   FileFlush(handle);
   FileClose(handle);

   if(!WriteMeta(metaPath, symbol, timeframe, digits, point, usable,
                 rates[0].time, rates[usable - 1].time, currentBarTime))
      return false;

   PrintFormat("EXPORT_PASS source=MT5_CURRENT_BROKER symbol=%s timeframe=%s rows=%d digits=%d point=%s firstServerTime=%s lastClosedServerTime=%s csv=%s meta=%s",
               symbol, tfName, usable, digits, DoubleToString(point, 10),
               TimeToString(rates[0].time, TIME_DATE | TIME_MINUTES),
               TimeToString(rates[usable - 1].time, TIME_DATE | TIME_MINUTES),
               csvPath, metaPath);
   return true;
}

void OnStart()
{
   string symbol = _Symbol;
   if(symbol == "")
   {
      Print("EXPORT_FAIL no chart symbol. Open the broker's XAUUSD chart and run this script there.");
      return;
   }

   int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
   double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
   if(digits < 0 || point <= 0.0)
   {
      PrintFormat("EXPORT_FAIL invalid broker symbol metadata symbol=%s digits=%d point=%s",
                  symbol, digits, DoubleToString(point, 10));
      return;
   }

   datetime nowServer = TimeTradeServer();
   if(nowServer <= 0) nowServer = TimeCurrent();
   if(nowServer <= InpFromTime)
   {
      Print("EXPORT_FAIL invalid time range; check InpFromTime and broker server clock.");
      return;
   }
   if(InpMinimumBarsM5 < 500 || InpMinimumBarsM15 < 500 || InpMaxFirstBarDelayDays < 0)
   {
      Print("EXPORT_FAIL minimum bars must be >=500 and maximum first-bar delay must be >=0.");
      return;
   }

   if(!FolderCreate(InpOutputFolder)) ResetLastError();
   string safeSymbol = SafeFilePart(symbol);
   bool allOk = true;
   int attempts = 0;

   if(InpExportM5)
   {
      ++attempts;
      if(!ExportTimeframe(symbol, PERIOD_M5, digits, point, nowServer, safeSymbol)) allOk = false;
   }
   if(InpExportM15)
   {
      ++attempts;
      if(!ExportTimeframe(symbol, PERIOD_M15, digits, point, nowServer, safeSymbol)) allOk = false;
   }
   if(attempts == 0)
   {
      Print("EXPORT_FAIL both timeframe switches are disabled.");
      return;
   }

   if(allOk)
      PrintFormat("BROKER_EXPORT_COMPLETE symbol=%s folder=%s timeframes=%d source=MT5_CURRENT_BROKER requestedFrom=%s lastServerTime=%s noSyntheticBars=1 noGapFill=1",
                  symbol, InpOutputFolder, attempts,
                  TimeToString(InpFromTime, TIME_DATE | TIME_MINUTES),
                  TimeToString(nowServer, TIME_DATE | TIME_MINUTES));
   else
      PrintFormat("BROKER_EXPORT_INCOMPLETE symbol=%s folder=%s. Review EXPORT_FAIL lines in Experts log.", symbol, InpOutputFolder);
}
