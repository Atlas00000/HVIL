//+------------------------------------------------------------------+
//| HVIL_SymbolValidator.mqh                                         |
//+------------------------------------------------------------------+
#ifndef __HVIL_SYMBOLVALIDATOR_MQH__
#define __HVIL_SYMBOLVALIDATOR_MQH__

struct SHVILValidationResult
  {
   bool              ok;
   string            reason;
  };

void HVIL_ValidationOk(SHVILValidationResult &r)
  {
   r.ok = true;
   r.reason = "";
  }

void HVIL_ValidationFail(SHVILValidationResult &r, const string why)
  {
   r.ok = false;
   r.reason = why;
  }

bool HVIL_ValidateSpread(const string sym, const int max_spread_points, SHVILValidationResult &r)
  {
   const long sp_pts = SymbolInfoInteger(sym, SYMBOL_SPREAD);
   if(max_spread_points > 0 && sp_pts > max_spread_points)
     {
      HVIL_ValidationFail(r, StringFormat("spread too wide: %I64d pts > %d pts", sp_pts, max_spread_points));
      return false;
     }
   HVIL_ValidationOk(r);
   return true;
  }

bool HVIL_ValidateTradingEnabled(const string sym, SHVILValidationResult &r)
  {
   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))
     {
      HVIL_ValidationFail(r, "terminal trade not allowed");
      return false;
     }
   if(!MQLInfoInteger(MQL_TRADE_ALLOWED))
     {
      HVIL_ValidationFail(r, "EA trade not allowed");
      return false;
     }
   const long mode = SymbolInfoInteger(sym, SYMBOL_TRADE_MODE);
   if(mode == SYMBOL_TRADE_MODE_DISABLED)
     {
      HVIL_ValidationFail(r, "symbol trade disabled");
      return false;
     }
   HVIL_ValidationOk(r);
   return true;
  }

bool HVIL_ValidateVolumeStep(const string sym, const double lots, SHVILValidationResult &r)
  {
   const double vmin = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN);
   const double vmax = SymbolInfoDouble(sym, SYMBOL_VOLUME_MAX);
   const double vstep = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   if(lots < vmin || lots > vmax)
     {
      HVIL_ValidationFail(r, StringFormat("volume out of range: %.4f not in [%.4f, %.4f]", lots, vmin, vmax));
      return false;
     }
   const double steps = (lots - vmin) / vstep;
   if(MathAbs(MathRound(steps) - steps) > 1e-8)
     {
      HVIL_ValidationFail(r, "volume not aligned to step");
      return false;
     }
   HVIL_ValidationOk(r);
   return true;
  }

bool HVIL_ValidateMarginForDeal(const string sym, const ENUM_ORDER_TYPE type, const double lots,
                                const double price, SHVILValidationResult &r)
  {
   double margin_need = 0.0;
   if(!OrderCalcMargin(type, sym, lots, price, margin_need))
     {
      HVIL_ValidationFail(r, "OrderCalcMargin failed");
      return false;
     }
   const double free_margin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   if(free_margin <= 0.0)
     {
      HVIL_ValidationFail(r, "no free margin");
      return false;
     }
   if(margin_need > free_margin)
     {
      HVIL_ValidationFail(r, StringFormat("margin need %.2f > free %.2f", margin_need, free_margin));
      return false;
     }
   HVIL_ValidationOk(r);
   return true;
  }

bool HVIL_ValidateStopsDistance(const string sym, const ENUM_ORDER_TYPE type,
                                const double entry, const double sl, const double tp,
                                SHVILValidationResult &r)
  {
   const int stops = (int)SymbolInfoInteger(sym, SYMBOL_TRADE_STOPS_LEVEL);
   const int freeze = (int)SymbolInfoInteger(sym, SYMBOL_TRADE_FREEZE_LEVEL);
   const double point = SymbolInfoDouble(sym, SYMBOL_POINT);
   if(point <= 0.0)
     {
      HVIL_ValidationFail(r, "invalid point");
      return false;
     }

   if(sl > 0.0)
     {
      const double dist_sl = MathAbs(entry - sl) / point;
      if(dist_sl < stops)
        {
         HVIL_ValidationFail(r, StringFormat("SL inside stops level: %.1f < %d", dist_sl, stops));
         return false;
        }
      if(dist_sl < freeze)
        {
         HVIL_ValidationFail(r, StringFormat("SL inside freeze level: %.1f < %d", dist_sl, freeze));
         return false;
        }
     }

   if(tp > 0.0)
     {
      const double dist_tp = MathAbs(entry - tp) / point;
      if(dist_tp < stops)
        {
         HVIL_ValidationFail(r, StringFormat("TP inside stops level: %.1f < %d", dist_tp, stops));
         return false;
        }
      if(dist_tp < freeze)
        {
         HVIL_ValidationFail(r, StringFormat("TP inside freeze level: %.1f < %d", dist_tp, freeze));
         return false;
        }
     }

   HVIL_ValidationOk(r);
   return true;
  }

ENUM_ORDER_TYPE_FILLING HVIL_SelectFilling(const string sym)
  {
   const long mask = SymbolInfoInteger(sym, SYMBOL_FILLING_MODE);
   if((mask & SYMBOL_FILLING_IOC) == SYMBOL_FILLING_IOC)
      return ORDER_FILLING_IOC;
   if((mask & SYMBOL_FILLING_FOK) == SYMBOL_FILLING_FOK)
      return ORDER_FILLING_FOK;
   return ORDER_FILLING_RETURN;
  }

bool HVIL_ValidatePreOrder(const string sym, const ENUM_ORDER_TYPE type, const double lots,
                           const double price, const double sl, const double tp,
                           const int max_spread_points, SHVILValidationResult &r)
  {
   if(!HVIL_ValidateTradingEnabled(sym, r))
      return false;
   if(!HVIL_ValidateSpread(sym, max_spread_points, r))
      return false;
   if(!HVIL_ValidateVolumeStep(sym, lots, r))
      return false;
   if(!HVIL_ValidateMarginForDeal(sym, type, lots, price, r))
      return false;
   if(!HVIL_ValidateStopsDistance(sym, type, price, sl, tp, r))
      return false;
   HVIL_ValidationOk(r);
   return true;
  }

#endif // __HVIL_SYMBOLVALIDATOR_MQH__
