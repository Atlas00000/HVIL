//+------------------------------------------------------------------+
//| HVIL_SignalEngine.mqh — closed-bar signal (concept.md)           |
//+------------------------------------------------------------------+
#ifndef __HVIL_SIGNALENGINE_MQH__
#define __HVIL_SIGNALENGINE_MQH__

#include "HVIL_Types.mqh"

struct SHVILSignalCfg
  {
   ENUM_TRADE_PERMISSION perm;
   double            vp_tolerance_price;
   int               rsi_min_long;
   int               rsi_max_short;
   int               rsi_long_reject_above;
   int               rsi_short_reject_below;
  };

void HVIL_Signal_TryLong(const SHVILVpLevels &vp,
                         const double ema1, const double ema2,
                         const double rsi1,
                         const double o1, const double c1, const double l1,
                         const SHVILSignalCfg &cfg,
                         SHVILSignalResult &out)
  {
   out.side = HVIL_SIDE_NONE;
   out.fail_code = 0;
   out.fail_detail = "";

   if(!vp.valid)
     {
      out.fail_code = 1;
      out.fail_detail = "VP invalid";
      return;
     }

   if(!(c1 > ema1))
     {
      out.fail_code = 10;
      out.fail_detail = "long: close<=EMA";
      return;
     }
   if(!(ema1 > ema2))
     {
      out.fail_code = 11;
      out.fail_detail = "long: EMA slope";
      return;
     }
   const bool touch_poc = (MathAbs(l1 - vp.poc) <= cfg.vp_tolerance_price);
   const bool touch_val = (MathAbs(l1 - vp.val) <= cfg.vp_tolerance_price);
   if(!touch_poc && !touch_val)
     {
      out.fail_code = 12;
      out.fail_detail = "long: no POC/VAL touch";
      return;
     }
   if(!(c1 > o1))
     {
      out.fail_code = 13;
      out.fail_detail = "long: candle not bullish";
      return;
     }
   if(!(rsi1 > cfg.rsi_min_long))
     {
      out.fail_code = 14;
      out.fail_detail = "long: RSI min";
      return;
     }
   if(cfg.rsi_long_reject_above < 100 && rsi1 > cfg.rsi_long_reject_above)
     {
      out.fail_code = 15;
      out.fail_detail = "long: RSI overbought reject";
      return;
     }
   out.side = HVIL_SIDE_BUY;
   out.fail_code = 0;
   out.fail_detail = "long OK";
  }

void HVIL_Signal_TryShort(const SHVILVpLevels &vp,
                          const double ema1, const double ema2,
                          const double rsi1,
                          const double o1, const double c1, const double h1,
                          const SHVILSignalCfg &cfg,
                          SHVILSignalResult &out)
  {
   out.side = HVIL_SIDE_NONE;
   out.fail_code = 0;
   out.fail_detail = "";

   if(!vp.valid)
     {
      out.fail_code = 1;
      out.fail_detail = "VP invalid";
      return;
     }

   if(!(c1 < ema1))
     {
      out.fail_code = 20;
      out.fail_detail = "short: close>=EMA";
      return;
     }
   if(!(ema1 < ema2))
     {
      out.fail_code = 21;
      out.fail_detail = "short: EMA slope";
      return;
     }
   const bool touch_poc = (MathAbs(h1 - vp.poc) <= cfg.vp_tolerance_price);
   const bool touch_vah = (MathAbs(h1 - vp.vah) <= cfg.vp_tolerance_price);
   if(!touch_poc && !touch_vah)
     {
      out.fail_code = 22;
      out.fail_detail = "short: no POC/VAH touch";
      return;
     }
   if(!(c1 < o1))
     {
      out.fail_code = 23;
      out.fail_detail = "short: candle not bearish";
      return;
     }
   if(!(rsi1 < cfg.rsi_max_short))
     {
      out.fail_code = 24;
      out.fail_detail = "short: RSI max";
      return;
     }
   if(cfg.rsi_short_reject_below > 0 && rsi1 < cfg.rsi_short_reject_below)
     {
      out.fail_code = 25;
      out.fail_detail = "short: RSI oversold reject";
      return;
     }
   out.side = HVIL_SIDE_SELL;
   out.fail_code = 0;
   out.fail_detail = "short OK";
  }

void HVIL_SignalEvaluate(const SHVILVpLevels &vp,
                         const double ema1, const double ema2,
                         const double rsi1,
                         const double o1, const double c1, const double h1, const double l1,
                         const SHVILSignalCfg &cfg,
                         SHVILSignalResult &out)
  {
   SHVILSignalResult L, S;
   ZeroMemory(L);
   ZeroMemory(S);

   const bool want_long  = (cfg.perm == HVIL_PERM_LONG_ONLY || cfg.perm == HVIL_PERM_BOTH);
   const bool want_short = (cfg.perm == HVIL_PERM_SHORT_ONLY || cfg.perm == HVIL_PERM_BOTH);

   if(want_long)
      HVIL_Signal_TryLong(vp, ema1, ema2, rsi1, o1, c1, l1, cfg, L);
   if(want_short)
      HVIL_Signal_TryShort(vp, ema1, ema2, rsi1, o1, c1, h1, cfg, S);

   if(cfg.perm == HVIL_PERM_LONG_ONLY)
     {
      out = L;
      return;
     }
   if(cfg.perm == HVIL_PERM_SHORT_ONLY)
     {
      out = S;
      return;
     }

   if(L.side == HVIL_SIDE_BUY)
     {
      out = L;
      return;
     }
   if(S.side == HVIL_SIDE_SELL)
     {
      out = S;
      return;
     }

   if(L.fail_code != 0)
      out = L;
   else
      out = S;
  }

#endif // __HVIL_SIGNALENGINE_MQH__
