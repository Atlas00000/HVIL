//+------------------------------------------------------------------+
//| HVIL_VPProfile.mqh — rolling histogram VP (closed bars only)     |
//+------------------------------------------------------------------+
#ifndef __HVIL_VPPROFILE_MQH__
#define __HVIL_VPPROFILE_MQH__

#include "HVIL_Types.mqh"

bool HVIL_VP_Compute(const string sym, const ENUM_TIMEFRAMES tf,
                     const int lookback_bars, const int bin_count,
                     const double value_area_pct,
                     SHVILVpLevels &out)
  {
   ZeroMemory(out);
   out.valid = false;
   if(lookback_bars < 10 || bin_count < 8)
      return false;

   MqlRates rates[];
   const int copied = CopyRates(sym, tf, 1, lookback_bars, rates);
   if(copied < lookback_bars / 2)
      return false;

   double lo = DBL_MAX;
   double hi = -DBL_MAX;
   for(int i = 0; i < copied; ++i)
     {
      lo = MathMin(lo, rates[i].low);
      hi = MathMax(hi, rates[i].high);
     }

   const double point = SymbolInfoDouble(sym, SYMBOL_POINT);
   if(hi <= lo)
     {
      hi = lo + point;
     }

   const double width = (hi - lo) / (double)bin_count;
   if(width <= 0.0)
      return false;

   double vol_bin[];
   ArrayResize(vol_bin, bin_count);
   ArrayInitialize(vol_bin, 0.0);

   double total_vol = 0.0;
   for(int i = 0; i < copied; ++i)
     {
      const double L = rates[i].low;
      const double H = rates[i].high;
      double v = (double)rates[i].real_volume;
      if(v <= 0.0)
         v = (double)rates[i].tick_volume;
      if(v <= 0.0)
         v = 1.0;
      total_vol += v;

      const int j0 = (int)MathFloor((L - lo) / width);
      const int j1 = (int)MathFloor((H - lo) / width);
      const int ja = MathMax(0, MathMin(bin_count - 1, j0));
      const int jb = MathMax(0, MathMin(bin_count - 1, j1));
      const int span = MathMax(1, jb - ja + 1);
      const double per = v / (double)span;
      for(int j = ja; j <= jb; ++j)
         vol_bin[j] += per;
     }

   if(total_vol <= 0.0)
      return false;

   double hist_total = 0.0;
   for(int j = 0; j < bin_count; ++j)
      hist_total += vol_bin[j];
   if(hist_total <= 0.0)
      return false;

   int poc_idx = 0;
   double vmax = vol_bin[0];
   for(int j = 1; j < bin_count; ++j)
     {
      if(vol_bin[j] > vmax)
        {
         vmax = vol_bin[j];
         poc_idx = j;
        }
     }

   const double target = value_area_pct * hist_total;
   int L = poc_idx;
   int R = poc_idx;
   double acc = vol_bin[poc_idx];

   while(acc < target && (L > 0 || R < bin_count - 1))
     {
      const double left_vol = (L > 0) ? vol_bin[L - 1] : -1.0;
      const double right_vol = (R < bin_count - 1) ? vol_bin[R + 1] : -1.0;
      if(left_vol >= right_vol && L > 0)
        {
         --L;
         acc += vol_bin[L];
        }
      else if(R < bin_count - 1)
        {
         ++R;
         acc += vol_bin[R];
        }
      else if(L > 0)
        {
         --L;
         acc += vol_bin[L];
        }
      else
         break;
     }

   out.val = lo + L * width;
   out.vah = lo + (R + 1) * width;
   out.poc = lo + (poc_idx + 0.5) * width;
   out.valid = true;
   return true;
  }

#endif // __HVIL_VPPROFILE_MQH__
