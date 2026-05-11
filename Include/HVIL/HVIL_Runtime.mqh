//+------------------------------------------------------------------+
//| HVIL_Runtime.mqh — state, cooldown, RSI blocks, zone lock        |
//+------------------------------------------------------------------+
#ifndef __HVIL_RUNTIME_MQH__
#define __HVIL_RUNTIME_MQH__

#include "HVIL_Types.mqh"

int HVIL_CountOurPositions(const string sym, const ulong magic)
  {
   int n = 0;
   for(int i = PositionsTotal() - 1; i >= 0; --i)
     {
      const ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if(!PositionSelectByTicket(ticket))
         continue;
      if(PositionGetString(POSITION_SYMBOL) != sym)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != magic)
         continue;
      ++n;
     }
   return n;
  }

class CHVILRuntime
  {
public:
   ENUM_HVIL_STATE   m_state;
   int               m_cooldown_bars_remain;
   int               m_long_rsi_block_remain;
   int               m_short_rsi_block_remain;
   bool              m_reentry_zone_locked;

                     CHVILRuntime(void) { Reset(); }

   void              Reset(void)
     {
      m_state = HVIL_STATE_FLAT;
      m_cooldown_bars_remain = 0;
      m_long_rsi_block_remain = 0;
      m_short_rsi_block_remain = 0;
      m_reentry_zone_locked = false;
     }

   void              InitFromMarket(const string sym, const ulong magic)
     {
      const int n = HVIL_CountOurPositions(sym, magic);
      if(n > 0)
        {
         m_state = HVIL_STATE_IN_POSITION;
         m_reentry_zone_locked = true;
        }
      else
        {
         m_state = HVIL_STATE_FLAT;
         m_reentry_zone_locked = false;
        }
      m_cooldown_bars_remain = 0;
      m_long_rsi_block_remain = 0;
      m_short_rsi_block_remain = 0;
     }

   void              OnNewBarDecrement(void)
     {
      if(m_long_rsi_block_remain > 0)
         --m_long_rsi_block_remain;
      if(m_short_rsi_block_remain > 0)
         --m_short_rsi_block_remain;

      if(m_state == HVIL_STATE_COOLDOWN && m_cooldown_bars_remain > 0)
        {
         --m_cooldown_bars_remain;
         if(m_cooldown_bars_remain <= 0)
            m_state = HVIL_STATE_FLAT;
        }
     }

   void              FeedRsiExtremes(const double rsi1, const double rsi2,
                                     const int ext_os, const int ext_ob, const int block_bars)
     {
      if(block_bars <= 0)
         return;
      if(rsi2 >= ext_os && rsi1 < ext_os)
         m_long_rsi_block_remain = block_bars;
      if(rsi2 <= ext_ob && rsi1 > ext_ob)
         m_short_rsi_block_remain = block_bars;
     }

   void              FeedZoneClear(const double close1, const SHVILVpLevels &vp,
                                   const double tol_price, const double mult)
     {
      if(!m_reentry_zone_locked || !vp.valid || tol_price <= 0.0 || mult <= 0.0)
         return;
      const double need = mult * tol_price;
      const double d = MathMin(MathAbs(close1 - vp.poc),
                               MathMin(MathAbs(close1 - vp.val), MathAbs(close1 - vp.vah)));
      if(d > need)
         m_reentry_zone_locked = false;
     }

   void              OnOpenedTrade(const bool allow_reentry_same_level)
     {
      m_state = HVIL_STATE_IN_POSITION;
      if(!allow_reentry_same_level)
         m_reentry_zone_locked = true;
     }

   void              OnClosedTrade(const int post_trade_cooldown_bars)
     {
      if(post_trade_cooldown_bars > 0)
        {
         m_state = HVIL_STATE_COOLDOWN;
         m_cooldown_bars_remain = post_trade_cooldown_bars;
        }
      else
        {
         m_state = HVIL_STATE_FLAT;
         m_cooldown_bars_remain = 0;
        }
     }

   bool              BlocksLong(void) const
     {
      return (m_long_rsi_block_remain > 0);
     }

   bool              BlocksShort(void) const
     {
      return (m_short_rsi_block_remain > 0);
     }

   bool              BlocksCooldown(void) const
     {
      return (m_state == HVIL_STATE_COOLDOWN && m_cooldown_bars_remain > 0);
     }

   bool              BlocksReentryZone(void) const
     {
      return m_reentry_zone_locked;
     }
  };

#endif // __HVIL_RUNTIME_MQH__
