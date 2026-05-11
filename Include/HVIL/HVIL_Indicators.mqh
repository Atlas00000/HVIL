//+------------------------------------------------------------------+
//| HVIL_Indicators.mqh — EMA / RSI / ATR handles                    |
//+------------------------------------------------------------------+
#ifndef __HVIL_INDICATORS_MQH__
#define __HVIL_INDICATORS_MQH__

class CHVILIndicators
  {
private:
   int               m_ema;
   int               m_rsi;
   int               m_atr;
   bool              m_atr_used;

public:
                     CHVILIndicators(void):
                        m_ema(INVALID_HANDLE), m_rsi(INVALID_HANDLE), m_atr(INVALID_HANDLE), m_atr_used(false)
                    {}

   bool              Init(const string sym, const ENUM_TIMEFRAMES tf,
                          const int ema_period, const int rsi_period, const int atr_period, const bool use_atr)
     {
      Deinit();
      m_atr_used = use_atr;
      m_ema = iMA(sym, tf, ema_period, 0, MODE_EMA, PRICE_CLOSE);
      m_rsi = iRSI(sym, tf, rsi_period, PRICE_CLOSE);
      if(m_atr_used)
         m_atr = iATR(sym, tf, atr_period);
      if(m_ema == INVALID_HANDLE || m_rsi == INVALID_HANDLE)
         return false;
      if(m_atr_used && m_atr == INVALID_HANDLE)
         return false;
      return true;
     }

   void              Deinit(void)
     {
      if(m_ema != INVALID_HANDLE) { IndicatorRelease(m_ema); m_ema = INVALID_HANDLE; }
      if(m_rsi != INVALID_HANDLE) { IndicatorRelease(m_rsi); m_rsi = INVALID_HANDLE; }
      if(m_atr != INVALID_HANDLE) { IndicatorRelease(m_atr); m_atr = INVALID_HANDLE; }
     }

   bool              ReadClosedBar(double &ema1, double &ema2,
                                   double &rsi1, double &rsi2, double &atr1)
     {
      ema1 = ema2 = rsi1 = rsi2 = atr1 = 0.0;
      double b_ema[];
      double b_rsi[];
      double b_atr[];
      ArraySetAsSeries(b_ema, true);
      ArraySetAsSeries(b_rsi, true);
      ArraySetAsSeries(b_atr, true);
      if(CopyBuffer(m_ema, 0, 1, 2, b_ema) != 2)
         return false;
      if(CopyBuffer(m_rsi, 0, 1, 2, b_rsi) != 2)
         return false;
      ema1 = b_ema[0];
      ema2 = b_ema[1];
      rsi1 = b_rsi[0];
      rsi2 = b_rsi[1];
      if(m_atr_used)
        {
         if(CopyBuffer(m_atr, 0, 1, 1, b_atr) != 1)
            return false;
         atr1 = b_atr[0];
        }
      else
         atr1 = 0.0;
      return true;
     }
  };

#endif // __HVIL_INDICATORS_MQH__
