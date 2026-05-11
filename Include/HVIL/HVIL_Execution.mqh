//+------------------------------------------------------------------+
//| HVIL_Execution.mqh — market entry orchestration                  |
//+------------------------------------------------------------------+
#ifndef __HVIL_EXECUTION_MQH__
#define __HVIL_EXECUTION_MQH__

#include <Trade/Trade.mqh>
#include "HVIL_Types.mqh"
#include "HVIL_Log.mqh"
#include "HVIL_SymbolValidator.mqh"
#include "HVIL_Risk.mqh"
#include "HVIL_ExecutionGuard.mqh"

bool HVIL_ExecuteMarket(CTrade &trade,
                        const string sym,
                        const ENUM_HVIL_ORDER_SIDE side,
                        const ulong magic,
                        const int max_spread_points,
                        const bool use_fixed_lot,
                        const double fixed_lot,
                        const double risk_percent,
                        const bool sl_use_atr,
                        const double atr,
                        const double atr_sl_mult,
                        const int sl_points,
                        const bool tp_use_rr,
                        const double tp_rr,
                        const int tp_points,
                        const bool allow_retry,
                        const string comment,
                        string &err)
  {
   err = "";
   trade.SetExpertMagicNumber((long)magic);

   const ENUM_ORDER_TYPE otype = (side == HVIL_SIDE_BUY) ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   double price = 0.0;
   if(side == HVIL_SIDE_BUY)
      price = SymbolInfoDouble(sym, SYMBOL_ASK);
   else
      price = SymbolInfoDouble(sym, SYMBOL_BID);

   double sl = 0.0, tp = 0.0;
   if(!HVIL_ComputeStops(sym, otype, price, sl_use_atr, atr, atr_sl_mult, sl_points,
                         tp_use_rr, tp_rr, tp_points, sl, tp, err))
      return false;

   double lots = 0.0;
   if(!HVIL_CalcVolume(sym, otype, price, sl, use_fixed_lot, fixed_lot, risk_percent, lots, err))
      return false;

   SHVILValidationResult vr;
   if(!HVIL_ValidatePreOrder(sym, otype, lots, price, sl, tp, max_spread_points, vr))
     {
      err = vr.reason;
      HVIL_LogReject(StringFormat("pre-order: %s", err));
      return false;
     }

   if(side == HVIL_SIDE_BUY)
      return HVIL_GuardedBuy(trade, sym, lots, price, sl, tp, comment, allow_retry, err);

   return HVIL_GuardedSell(trade, sym, lots, price, sl, tp, comment, allow_retry, err);
  }

#endif // __HVIL_EXECUTION_MQH__
