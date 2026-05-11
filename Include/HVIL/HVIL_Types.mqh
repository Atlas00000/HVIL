//+------------------------------------------------------------------+
//| HVIL_Types.mqh                                                   |
//+------------------------------------------------------------------+
#ifndef __HVIL_TYPES_MQH__
#define __HVIL_TYPES_MQH__

enum ENUM_HVIL_STATE
  {
   HVIL_STATE_FLAT = 0,
   HVIL_STATE_IN_POSITION,
   HVIL_STATE_COOLDOWN
  };

enum ENUM_TRADE_PERMISSION
  {
   HVIL_PERM_LONG_ONLY = 0,
   HVIL_PERM_SHORT_ONLY,
   HVIL_PERM_BOTH
  };

enum ENUM_HVIL_ORDER_SIDE
  {
   HVIL_SIDE_NONE = 0,
   HVIL_SIDE_BUY,
   HVIL_SIDE_SELL
  };

struct SHVILVpLevels
  {
   double            poc;
   double            vah;
   double            val;
   bool              valid;
  };

struct SHVILSignalResult
  {
   ENUM_HVIL_ORDER_SIDE side;
   int               fail_code;
   string            fail_detail;
  };

#endif // __HVIL_TYPES_MQH__
