//+------------------------------------------------------------------+
//| HVIL.mq5 — Phase 1 execution engine (Weeks 1–5)                  |
//+------------------------------------------------------------------+
#property copyright "Copyright 2026, HVIL"
#property link      "https://www.mql5.com"
#property version   "1.00"

#include <Trade/Trade.mqh>

#include "Include/HVIL/HVIL_Types.mqh"

input group "VP";
input int               VP_LookbackBars        = 120;
input int               VP_BinCount          = 40;
input double            VP_ValueAreaFrac     = 0.70;
input int               VP_TolerancePoints   = 32;
input double            VP_ZoneExitMultiplier = 2.8;

input group "EMA / RSI / ATR";
input int               EMA_Period           = 14;
input int               RSI_Period           = 14;
input int               ATR_Period           = 14;
input bool              RISK_SL_Use_ATR      = false;

input group "RSI";
input int               RSI_Min_Long       = 32;
input int               RSI_Max_Short      = 68;
input int               RSI_ExtremeOversold   = 24;
input int               RSI_ExtremeOverbought = 76;
input int               RSI_BlockBars        = 2;
input int               RSI_LongRejectAbove  = 999;
input int               RSI_ShortRejectBelow = 0;

input group "RISK";
input ulong             RISK_Magic           = 20260512;
input bool              RISK_UseFixedLot     = true;
input double            RISK_FixedLot        = 0.01;
input double            RISK_RiskPercent      = 0.0;
input int               RISK_SL_Points       = 300;
input double            RISK_SL_ATR_Mult     = 1.5;
input bool              RISK_TP_UseRR        = true;
input double            RISK_TP_RR           = 2.0;
input int               RISK_TP_Points       = 300;
input int               RISK_MaxOpenPositions = 1;
input int               RISK_CooldownBars    = 2;
input double            RISK_MinEquity       = 0.0;

input group "EXEC";
input bool              EXEC_AutoTFSensitivity = true;
input bool              EXEC_SendOrders      = true;
input int               EXEC_MaxSpreadPoints = 50;
input bool              EXEC_AllowOneRetry  = true;
input ENUM_TRADE_PERMISSION EXEC_Permission  = HVIL_PERM_BOTH;

input group "REENTRY";
input bool              EXEC_AllowReentrySameLevel = false;

input group "DEBUG";
input bool              DEBUG_LogSignals     = true;

#include "Include/HVIL/HVIL_Log.mqh"
#include "Include/HVIL/HVIL_Core.mqh"
#include "Include/HVIL/HVIL_VPProfile.mqh"
#include "Include/HVIL/HVIL_Indicators.mqh"
#include "Include/HVIL/HVIL_SymbolValidator.mqh"
#include "Include/HVIL/HVIL_Risk.mqh"
#include "Include/HVIL/HVIL_ExecutionGuard.mqh"
#include "Include/HVIL/HVIL_SignalEngine.mqh"
#include "Include/HVIL/HVIL_Runtime.mqh"
#include "Include/HVIL/HVIL_Execution.mqh"

CTrade                  g_trade;
CHVILNewBar             g_nb;
CHVILIndicators         g_ind;
CHVILRuntime            g_rt;
SHVILVpLevels           g_vp;
bool                    g_had_position = false;

struct SHVILRunParams
  {
   int               ema_period;
   int               vp_lookback;
   int               vp_bins;
   int               vp_tol_pts;
   double            vp_zone_exit_mult;
   int               rsi_min_long;
   int               rsi_max_short;
   int               rsi_ext_os;
   int               rsi_ext_ob;
   int               rsi_block_bars;
   int               cooldown_bars;
  };

SHVILRunParams         g_run;

//+------------------------------------------------------------------+
void HVIL_ClampInt(int &v, const int lo, const int hi)
  {
   if(v < lo) v = lo;
   if(v > hi) v = hi;
  }

//+------------------------------------------------------------------+
void HVIL_BuildRunParams(void)
  {
   const ENUM_TIMEFRAMES tf = (ENUM_TIMEFRAMES)_Period;
   g_run.ema_period         = EMA_Period;
   g_run.vp_lookback        = VP_LookbackBars;
   g_run.vp_bins            = VP_BinCount;
   g_run.vp_tol_pts         = VP_TolerancePoints;
   g_run.vp_zone_exit_mult  = VP_ZoneExitMultiplier;
   g_run.rsi_min_long       = RSI_Min_Long;
   g_run.rsi_max_short      = RSI_Max_Short;
   g_run.rsi_ext_os         = RSI_ExtremeOversold;
   g_run.rsi_ext_ob         = RSI_ExtremeOverbought;
   g_run.rsi_block_bars     = RSI_BlockBars;
   g_run.cooldown_bars      = RISK_CooldownBars;

   if(!EXEC_AutoTFSensitivity)
      return;

   if(tf == PERIOD_M1)
     {
      g_run.ema_period = MathMax(8, EMA_Period - 4);
      g_run.vp_lookback = (int)MathMax(48, MathRound((double)VP_LookbackBars * 0.42));
      g_run.vp_bins = MathMax(24, MathMin(64, (int)MathRound((double)VP_BinCount * 0.85)));
      g_run.vp_tol_pts = (int)MathMax(1, MathMin(120, MathRound((double)VP_TolerancePoints * 1.70)));
      g_run.vp_zone_exit_mult = MathMax(1.2, VP_ZoneExitMultiplier * 0.68);
      g_run.rsi_min_long = MathMax(22, RSI_Min_Long - 10);
      g_run.rsi_max_short = MathMin(78, RSI_Max_Short + 10);
      g_run.rsi_ext_os = MathMax(12, RSI_ExtremeOversold - 6);
      g_run.rsi_ext_ob = MathMin(92, RSI_ExtremeOverbought + 4);
      g_run.rsi_block_bars = MathMax(1, RSI_BlockBars - 1);
      g_run.cooldown_bars = MathMax(1, (int)MathFloor((double)RISK_CooldownBars * 0.45 + 0.5));
     }
   else if(tf == PERIOD_M5)
     {
      g_run.ema_period = MathMax(10, EMA_Period - 2);
      g_run.vp_lookback = (int)MathMax(64, MathRound((double)VP_LookbackBars * 0.58));
      g_run.vp_bins = MathMax(28, MathMin(56, VP_BinCount));
      g_run.vp_tol_pts = (int)MathMax(1, MathMin(90, MathRound((double)VP_TolerancePoints * 1.28)));
      g_run.vp_zone_exit_mult = MathMax(1.4, VP_ZoneExitMultiplier * 0.82);
      g_run.rsi_min_long = MathMax(26, RSI_Min_Long - 6);
      g_run.rsi_max_short = MathMin(76, RSI_Max_Short + 6);
      g_run.rsi_ext_os = MathMax(14, RSI_ExtremeOversold - 4);
      g_run.rsi_ext_ob = MathMin(90, RSI_ExtremeOverbought + 2);
      g_run.rsi_block_bars = MathMax(1, RSI_BlockBars);
      g_run.cooldown_bars = MathMax(1, (int)MathFloor((double)RISK_CooldownBars * 0.70 + 0.5));
     }
   else if(tf == PERIOD_M15)
     {
      g_run.vp_lookback = (int)MathMax(80, MathRound((double)VP_LookbackBars * 0.78));
      g_run.vp_tol_pts = (int)MathMax(1, MathRound((double)VP_TolerancePoints * 1.10));
      g_run.vp_zone_exit_mult = MathMax(1.6, VP_ZoneExitMultiplier * 0.92);
      g_run.rsi_min_long = MathMax(28, RSI_Min_Long - 3);
      g_run.rsi_max_short = MathMin(74, RSI_Max_Short + 3);
     }

   HVIL_ClampInt(g_run.rsi_min_long, 1, 99);
   HVIL_ClampInt(g_run.rsi_max_short, 1, 99);
   HVIL_ClampInt(g_run.rsi_ext_os, 1, 50);
   HVIL_ClampInt(g_run.rsi_ext_ob, 50, 99);
   HVIL_ClampInt(g_run.rsi_block_bars, 1, 50);
  }

//+------------------------------------------------------------------+
int OnInit()
  {
   g_trade.SetExpertMagicNumber((long)RISK_Magic);
   g_nb.Reset();

   HVIL_BuildRunParams();

   if(!g_ind.Init(_Symbol, (ENUM_TIMEFRAMES)_Period, g_run.ema_period, RSI_Period, ATR_Period, RISK_SL_Use_ATR))
     {
      HVIL_LogError("indicator init failed");
      return INIT_FAILED;
     }

   g_rt.InitFromMarket(_Symbol, RISK_Magic);
   g_had_position = (HVIL_CountOurPositions(_Symbol, RISK_Magic) > 0);

   HVIL_Log("CORE", StringFormat("HVIL init ok | TF=%s AutoTF=%s | EXEC_SendOrders=%s | positions=%d",
                                  EnumToString((ENUM_TIMEFRAMES)_Period),
                                  EXEC_AutoTFSensitivity ? "true" : "false",
                                  EXEC_SendOrders ? "true" : "false",
                                  HVIL_CountOurPositions(_Symbol, RISK_Magic)));
   HVIL_Log("CORE", StringFormat("Effective: EMA=%d VP_LB=%d tol_pts=%d zoneX=%.2f RSI long>%d short<%d extOS<%d extOB>%d block=%d cd=%d",
                                 g_run.ema_period, g_run.vp_lookback, g_run.vp_tol_pts, g_run.vp_zone_exit_mult,
                                 g_run.rsi_min_long, g_run.rsi_max_short, g_run.rsi_ext_os, g_run.rsi_ext_ob,
                                 g_run.rsi_block_bars, g_run.cooldown_bars));
   if(!EXEC_SendOrders && MQLInfoInteger(MQL_TESTER))
      HVIL_Log("CORE", "EXEC_SendOrders=false — tester will log signals but open ZERO trades. Set EXEC_SendOrders=true to trade.");
   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   g_ind.Deinit();
   HVIL_Log("CORE", StringFormat("HVIL deinit reason=%d", reason));
  }

//+------------------------------------------------------------------+
void OnTick()
  {
   const string sym = _Symbol;
   const ENUM_TIMEFRAMES tf = (ENUM_TIMEFRAMES)_Period;

   const int pos_count = HVIL_CountOurPositions(sym, RISK_Magic);
   const bool has_pos = (pos_count > 0);

   if(g_had_position && !has_pos)
     {
      g_rt.OnClosedTrade(g_run.cooldown_bars);
      if(g_run.cooldown_bars > 0)
         HVIL_LogCooldown(StringFormat("post-trade cooldown bars=%d", g_run.cooldown_bars));
     }
   if(has_pos)
      g_rt.m_state = HVIL_STATE_IN_POSITION;
   g_had_position = has_pos;

   if(!g_nb.IsNewBar(sym, tf))
      return;

   g_rt.OnNewBarDecrement();

   if(!HVIL_VP_Compute(sym, tf, g_run.vp_lookback, g_run.vp_bins, VP_ValueAreaFrac, g_vp))
     {
      HVIL_LogError("VP compute failed");
      return;
     }

   double ema1 = 0.0, ema2 = 0.0, rsi1 = 0.0, rsi2 = 0.0, atr1 = 0.0;
   if(!g_ind.ReadClosedBar(ema1, ema2, rsi1, rsi2, atr1))
     {
      HVIL_LogError("indicator read failed");
      return;
     }

   g_rt.FeedRsiExtremes(rsi1, rsi2, g_run.rsi_ext_os, g_run.rsi_ext_ob, g_run.rsi_block_bars);

   const double c1 = iClose(sym, tf, 1);
   const double tol_price = (double)g_run.vp_tol_pts * SymbolInfoDouble(sym, SYMBOL_POINT);
   g_rt.FeedZoneClear(c1, g_vp, tol_price, g_run.vp_zone_exit_mult);

   const double o1 = iOpen(sym, tf, 1);
   const double h1 = iHigh(sym, tf, 1);
   const double l1 = iLow(sym, tf, 1);

   SHVILSignalCfg cfg;
   cfg.perm = EXEC_Permission;
   cfg.vp_tolerance_price = tol_price;
   cfg.rsi_min_long = g_run.rsi_min_long;
   cfg.rsi_max_short = g_run.rsi_max_short;
   cfg.rsi_long_reject_above = RSI_LongRejectAbove;
   cfg.rsi_short_reject_below = RSI_ShortRejectBelow;

   SHVILSignalResult sig;
   HVIL_SignalEvaluate(g_vp, ema1, ema2, rsi1, o1, c1, h1, l1, cfg, sig);

   if(DEBUG_LogSignals)
     {
      HVIL_LogSignal(StringFormat("bar side=%d code=%d %s | POC=%.5f VAH=%.5f VAL=%.5f | EMA=%.5f/%.5f RSI=%.2f/%.2f",
                                  (int)sig.side, sig.fail_code, sig.fail_detail,
                                  g_vp.poc, g_vp.vah, g_vp.val, ema1, ema2, rsi1, rsi2));
     }

   if(has_pos)
      return;
   if(pos_count >= RISK_MaxOpenPositions)
      return;
   if(g_rt.BlocksCooldown())
      return;
   if(g_rt.BlocksReentryZone())
     {
      if(DEBUG_LogSignals)
         HVIL_LogReject("reentry blocked until zone clears");
      return;
     }

   if(sig.side == HVIL_SIDE_BUY && g_rt.BlocksLong())
     {
      if(DEBUG_LogSignals)
         HVIL_LogReject("long blocked by RSI extreme cooldown");
      return;
     }
   if(sig.side == HVIL_SIDE_SELL && g_rt.BlocksShort())
     {
      if(DEBUG_LogSignals)
         HVIL_LogReject("short blocked by RSI extreme cooldown");
      return;
     }

   if(sig.side == HVIL_SIDE_NONE)
      return;

   if(RISK_MinEquity > 0.0 && AccountInfoDouble(ACCOUNT_EQUITY) < RISK_MinEquity)
     {
      HVIL_LogReject("equity below RISK_MinEquity");
      return;
     }

   if(!EXEC_SendOrders)
     {
      if(DEBUG_LogSignals && (sig.side == HVIL_SIDE_BUY || sig.side == HVIL_SIDE_SELL))
         HVIL_LogOrder("EXEC_SendOrders=false — dry run only");
      return;
     }

   string err = "";
   const bool ok = HVIL_ExecuteMarket(g_trade, sym, sig.side, RISK_Magic, EXEC_MaxSpreadPoints,
                                      RISK_UseFixedLot, RISK_FixedLot, RISK_RiskPercent,
                                      RISK_SL_Use_ATR, atr1, RISK_SL_ATR_Mult, RISK_SL_Points,
                                      RISK_TP_UseRR, RISK_TP_RR, RISK_TP_Points,
                                      EXEC_AllowOneRetry, "HVIL", err);
   if(!ok)
     {
      HVIL_LogError(err);
      return;
     }

   g_rt.OnOpenedTrade(EXEC_AllowReentrySameLevel);
   g_had_position = true;
  }

//+------------------------------------------------------------------+
