//+------------------------------------------------------------------+
//| HVIL_ExecutionGuard.mqh — single retry on transient errors       |
//+------------------------------------------------------------------+
#ifndef __HVIL_EXECUTIONGUARD_MQH__
#define __HVIL_EXECUTIONGUARD_MQH__

#include <Trade/Trade.mqh>
#include "HVIL_Log.mqh"
#include "HVIL_SymbolValidator.mqh"

bool HVIL_IsTransientRetcode(const uint rc)
  {
   return (rc == TRADE_RETCODE_REQUOTE ||
           rc == TRADE_RETCODE_PRICE_CHANGED ||
           rc == TRADE_RETCODE_PRICE_OFF ||
           rc == TRADE_RETCODE_TIMEOUT ||
           rc == TRADE_RETCODE_TOO_MANY_REQUESTS);
  }

bool HVIL_GuardedBuy(CTrade &trade, const string sym, const double vol,
                     const double price, const double sl, const double tp,
                     const string comment, const bool allow_one_retry, string &err)
  {
   trade.SetAsyncMode(false);
   trade.SetDeviationInPoints((ulong)SymbolInfoInteger(sym, SYMBOL_SPREAD));
   trade.SetTypeFilling(HVIL_SelectFilling(sym));

   if(!trade.Buy(vol, sym, price, sl, tp, comment))
     {
      const uint rc = (uint)trade.ResultRetcode();
      err = StringFormat("Buy failed rc=%u %s", rc, trade.ResultRetcodeDescription());
      if(allow_one_retry && HVIL_IsTransientRetcode(rc))
        {
         Sleep(50);
         if(!trade.Buy(vol, sym, price, sl, tp, comment))
           {
            err = StringFormat("Buy retry failed rc=%u %s", (uint)trade.ResultRetcode(), trade.ResultRetcodeDescription());
            return false;
           }
         HVIL_LogOrder(StringFormat("Buy retry OK ticket=%I64u", trade.ResultOrder()));
         return true;
        }
      return false;
     }
   HVIL_LogOrder(StringFormat("Buy OK ticket=%I64u", trade.ResultOrder()));
   return true;
  }

bool HVIL_GuardedSell(CTrade &trade, const string sym, const double vol,
                      const double price, const double sl, const double tp,
                      const string comment, const bool allow_one_retry, string &err)
  {
   trade.SetAsyncMode(false);
   trade.SetDeviationInPoints((ulong)SymbolInfoInteger(sym, SYMBOL_SPREAD));
   trade.SetTypeFilling(HVIL_SelectFilling(sym));

   if(!trade.Sell(vol, sym, price, sl, tp, comment))
     {
      const uint rc = (uint)trade.ResultRetcode();
      err = StringFormat("Sell failed rc=%u %s", rc, trade.ResultRetcodeDescription());
      if(allow_one_retry && HVIL_IsTransientRetcode(rc))
        {
         Sleep(50);
         if(!trade.Sell(vol, sym, price, sl, tp, comment))
           {
            err = StringFormat("Sell retry failed rc=%u %s", (uint)trade.ResultRetcode(), trade.ResultRetcodeDescription());
            return false;
           }
         HVIL_LogOrder(StringFormat("Sell retry OK ticket=%I64u", trade.ResultOrder()));
         return true;
        }
      return false;
     }
   HVIL_LogOrder(StringFormat("Sell OK ticket=%I64u", trade.ResultOrder()));
   return true;
  }

#endif // __HVIL_EXECUTIONGUARD_MQH__
