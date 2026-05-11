//+------------------------------------------------------------------+
//| HVIL_Core.mqh — new bar detection                                |
//+------------------------------------------------------------------+
#ifndef __HVIL_CORE_MQH__
#define __HVIL_CORE_MQH__

class CHVILNewBar
  {
private:
   datetime          m_last_bar_time;

public:
                     CHVILNewBar(void): m_last_bar_time(0) {}

   void              Reset(void) { m_last_bar_time = 0; }

   bool              IsNewBar(const string sym, const ENUM_TIMEFRAMES tf)
     {
      const datetime t = iTime(sym, tf, 0);
      if(t == 0)
         return false;
      if(t != m_last_bar_time)
        {
         m_last_bar_time = t;
         return true;
        }
      return false;
     }
  };

#endif // __HVIL_CORE_MQH__
