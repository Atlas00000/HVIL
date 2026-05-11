//+------------------------------------------------------------------+
//| HVIL_Risk.mqh — volume, SL/TP                                   |
//+------------------------------------------------------------------+
#ifndef __HVIL_RISK_MQH__
#define __HVIL_RISK_MQH__

bool HVIL_NormalizeVolume(const string sym, double &lots, string &err)
  {
   const double vmin = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN);
   const double vmax = SymbolInfoDouble(sym, SYMBOL_VOLUME_MAX);
   const double vstep = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   if(vstep <= 0.0)
     {
      err = "invalid volume step";
      return false;
     }
   lots = MathMax(vmin, MathMin(vmax, lots));
   const double steps = MathFloor((lots - vmin) / vstep + 1e-12);
   lots = NormalizeDouble(vmin + steps * vstep, 8);
   if(lots < vmin)
     {
      err = "volume below min after normalize";
      return false;
     }
   return true;
  }

bool HVIL_CalcVolume(const string sym, const ENUM_ORDER_TYPE type,
                     const double entry_price, const double sl_price,
                     const bool use_fixed_lot, const double fixed_lot,
                     const double risk_percent,
                     double &lots, string &err)
  {
   err = "";
   if(use_fixed_lot)
     {
      lots = fixed_lot;
      return HVIL_NormalizeVolume(sym, lots, err);
     }
   if(risk_percent <= 0.0)
     {
      err = "risk percent not set (enable RISK_UseFixedLot or set RISK_RiskPercent)";
      return false;
     }

   const double risk_money = AccountInfoDouble(ACCOUNT_EQUITY) * risk_percent / 100.0;
   if(risk_money <= 0.0)
     {
      err = "risk money <= 0";
      return false;
     }

   const double dist_price = MathAbs(entry_price - sl_price);
   if(dist_price <= 0.0)
     {
      err = "SL distance is zero";
      return false;
     }

   double profit_1lot = 0.0;
   if(!OrderCalcProfit(type, sym, 1.0, entry_price, sl_price, profit_1lot))
     {
      err = "OrderCalcProfit failed";
      return false;
     }

   const double loss_mag = MathAbs(profit_1lot);
   if(loss_mag < 1e-8)
     {
      err = "computed loss per lot too small";
      return false;
     }

   lots = risk_money / loss_mag;
   return HVIL_NormalizeVolume(sym, lots, err);
  }

bool HVIL_ComputeStops(const string sym, const ENUM_ORDER_TYPE type,
                       const double entry,
                       const bool sl_use_atr, const double atr, const double atr_sl_mult,
                       const int sl_points,
                       const bool tp_use_rr, const double tp_rr,
                       const int tp_points,
                       double &sl_out, double &tp_out, string &err)
  {
   err = "";
   const double point = SymbolInfoDouble(sym, SYMBOL_POINT);
   const int digits = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);
   if(point <= 0.0)
     {
      err = "invalid point";
      return false;
     }

   double sl_dist = (double)sl_points * point;
   if(sl_use_atr && atr > 0.0 && atr_sl_mult > 0.0)
      sl_dist = atr * atr_sl_mult;

   if(sl_dist <= 0.0)
     {
      err = "SL distance invalid";
      return false;
     }

   if(type == ORDER_TYPE_BUY)
     {
      sl_out = NormalizeDouble(entry - sl_dist, digits);
      if(tp_use_rr && tp_rr > 0.0)
         tp_out = NormalizeDouble(entry + sl_dist * tp_rr, digits);
      else
         tp_out = NormalizeDouble(entry + (double)tp_points * point, digits);
     }
   else
     {
      sl_out = NormalizeDouble(entry + sl_dist, digits);
      if(tp_use_rr && tp_rr > 0.0)
         tp_out = NormalizeDouble(entry - sl_dist * tp_rr, digits);
      else
         tp_out = NormalizeDouble(entry - (double)tp_points * point, digits);
     }

   return true;
  }

#endif // __HVIL_RISK_MQH__
