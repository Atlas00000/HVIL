//+------------------------------------------------------------------+
//| HVIL_Log.mqh                                                     |
//+------------------------------------------------------------------+
#ifndef __HVIL_LOG_MQH__
#define __HVIL_LOG_MQH__

void HVIL_Log(const string cat, const string msg)
  {
   PrintFormat("[HVIL][%s] %s", cat, msg);
  }

void HVIL_LogSignal(const string msg)
  {
   HVIL_Log("SIGNAL", msg);
  }

void HVIL_LogReject(const string msg)
  {
   HVIL_Log("REJECT", msg);
  }

void HVIL_LogOrder(const string msg)
  {
   HVIL_Log("ORDER", msg);
  }

void HVIL_LogError(const string msg)
  {
   HVIL_Log("ERROR", msg);
  }

void HVIL_LogCooldown(const string msg)
  {
   HVIL_Log("COOLDOWN", msg);
  }

#endif // __HVIL_LOG_MQH__
