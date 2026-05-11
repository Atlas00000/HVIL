We are building an MT5 Expert Advisor (EA) centred around the following trading concept and system architecture:
[The Volume Profile Stack
Indicators: Volume Profile (VAH, VAL, POC) + EMA (20) + RSI (14)
How it works:
POC (Point of Control) = price level with most traded volume — acts as a magnet
VAH/VAL (Value Area High/Low) = key structural levels where 70% of volume occurred
EMA 20 confirms trend bias
RSI confirms momentum at the level
Entry logic: Price pulls back to POC or VAL → EMA 20 holding above (bullish bias) → RSI not oversold (not falling knife) → Long entry at value
Why it works: Volume Profile shows where the market has agreed on fair value. These levels have the strongest institutional memory. Confluence with trend (EMA) and momentum (RSI) makes the edge robust.
Best on: 30M–Daily | Equities, futures, crypto Weakness: Requires a platform that supports Volume Profile (TradingView, Sierra Chart, NT8); less useful on instruments with unreliable volume data (some forex)

]
Current Development Scope (Phase 1):
The focus right now is strictly on building the automated execution engine based on the selected indicators and signal logic. We are intentionally keeping the system lightweight and modular at this stage.
Important:
Do NOT introduce advanced filtering, AI layers, session filters, portfolio management, adaptive optimisation, or overengineered logic yet.
Do NOT add unnecessary complexity outside the core execution workflow.
The goal is simply to automate trade execution reliably using the selected indicators and trading conditions.
Core Objective:
Build a configurable execution engine capable of:
Reading indicator values and market conditions in real time
Evaluating entry conditions
Executing buy/sell trades automatically
Managing basic trade risk
Providing clean parameter configuration for optimization and future scaling
Execution Engine Requirements:
Configurable indicator inputs
Configurable entry conditions
Buy/sell execution logic
Support for market orders initially
Clean order validation before execution
Low-latency and lightweight processing
Modular architecture for future expansion
Basic Risk Management & Position Sizing:
Include foundational risk and trade management features only, such as the following:
Fixed lot size input
Optional risk-based position sizing (% (risk per trade)
Stop Loss (fixed points/pips or ATR-based if applicable)
Take Profit configuration
Risk-to-reward ratio support
Maximum spread filter
Slippage control
Maximum simultaneous open trades
Basic cooldown between trades
Magic number management
Equity/balance safety checks
Configurable trading permissions (buy only / sell only / both)
One Symbol vs Multi-Symbol
Use:
Single symbol
Single timeframe
Based strictly on the current chart
This is the correct decision for Phase 1.
Benefits:
Simpler execution flow
Easier debugging
Lower CPU usage
Cleaner state management
More reliable order tracking
Avoids synchronization complexity
Architecture assumption:
One EA instance per chart
One symbol context
One timeframe context
Avoid for now:
multi-symbol scanning
centralized portfolio engine
cross-chart communication
symbol routing
correlation logic
Future extensibility:
Your modular structure should still isolate the following:
signal engine
execution engine
risk engine
This makes future multi-symbol expansion possible without rewriting the core.
The EA should:
Be modular and extensible
Use clean separation of concerns
Support future integration of:
filters
session logic
AI optimization
volatility layers
portfolio controls
advanced trade management
multi-strategy routing
Architecture Goals:
Clean and maintainable codebase
Production-style folder structure
Clear module responsibilities
Configurable engine design
Scalable architecture without premature complexity
High execution reliability
Easy debugging and testing
Suggested Focus Areas:
Signal evaluation pipeline
Indicator management system
Trade execution module
Risk management module
Position sizing engine
Configuration/input management
Logging and debugging utilities
State and trade tracking
What I need from you:
Design the execution engine architecture
Define module responsibilities and execution workflow
Recommend an MT5 production-grade folder structure
Suggest industry best practices for EA development
Keep implementation practical, scalable, and efficient
Avoid unnecessary abstraction or feature creep
Prioritize configurability, maintainability, and execution reliability
The current objective is NOT strategy perfection or advanced intelligence.
The objective is building a strong, configurable execution foundation first.



Gaps answered
VP implementation
Use a dedicated custom Volume Profile module/library (CVPProfile) instead of relying on external chart objects.
Profile calculation scope for Phase 1:
Default = rolling lookback window (VP_LookbackBars, e.g. 100–300 bars).
Avoid session-based profiles initially to keep tester behavior deterministic.
Use:
Futures/crypto → real volume if broker provides it.
Forex → tick volume fallback automatically.
Computation model:
Build histogram from candle price ranges distributed across configurable bins.
POC = highest accumulated volume node.
VAH/VAL = 70% value area expansion around POC.
Expose VP levels through:
internal cached struct
optional indicator buffers later
current values:
vp.poc
vp.vah
vp.val
Recalculate VP only on new closed candle to reduce CPU load.
Entry rules (machine-readable)
Long setup:
Trend bias:
Close[1] > EMA20[1]
EMA slope positive:
EMA20[1] > EMA20[2]
Pullback condition:
Candle low touches or enters tolerance zone around POC/VAL:
abs(Low[1] - POC) <= VP_Tolerance
OR
abs(Low[1] - VAL) <= VP_Tolerance
Confirmation:
Candle closes bullish:
Close[1] > Open[1]
RSI filter:
RSI[1] > RSI_Min_Long
Default:
RSI_Min_Long = 40
Optional:
reject if RSI > overbought threshold.
Cooldown after RSI extremes:
If RSI crosses below extreme oversold:
block longs for N candles.
Prevents knife-catching behavior.
Signal evaluation:
Closed candle only (bar shift = 1)
No intra-candle entries in Phase 1.
Exit rules
Phase 1:
SL/TP only.
No partial exits initially.
Optional:
fixed trailing stop module toggle.
Stop loss options:
fixed points
ATR-based distance
TP options:
fixed RR multiple
fixed points
Trade management execution:
Signal logic → new candle only.
Position protection/trailing → every tick.
Keeps entries deterministic while maintaining responsive protection logic.
Short side
Use mirrored sell logic.
Sell conditions:
Close[1] < EMA20[1]
EMA slope negative
Pullback condition (mirror of long):
Candle high touches or enters tolerance zone around POC/VAH:
abs(High[1] - POC) <= VP_Tolerance
OR
abs(High[1] - VAH) <= VP_Tolerance
Confirmation:
Candle closes bearish:
Close[1] < Open[1]
RSI filter:
RSI[1] < RSI_Max_Short
Default:
RSI_Max_Short = 60
Optional:
reject if RSI < oversold threshold (mirror of long overbought reject).
Cooldown after RSI extremes:
If RSI crosses above extreme overbought:
block shorts for N candles.
Trading permissions:
LONG_ONLY
SHORT_ONLY
BOTH
Centralized enum-driven execution permissions.
Symbol mechanics
Create centralized SymbolValidator module before any OrderSend.
Validate:
point size
digits
minimum stops level
freeze level
spread
lot step/min/max lot
filling mode compatibility
trading allowed
margin availability
Normalize:
SL/TP prices
volume precision
deviation/slippage
Prevent duplicated broker-specific handling across modules.
Tester vs live
Volume Profile limitations in MT5 Strategy Tester:
tick volume only for most FX brokers
synthetic modeling quality differences
profile distribution less reliable than centralized futures feeds
Phase 1 acceptance:
acceptable to use simplified rolling VP in tester.
Recommendation:
identical VP logic in live + tester for consistency.
avoid session composites initially.
Visual mode:
optional debug drawing:
POC line
VAH/VAL bands
signal markers
State model
Recommended EA state machine:
STATE_FLAT
STATE_SIGNAL_PENDING
STATE_ORDER_SUBMITTED
STATE_IN_POSITION
STATE_COOLDOWN
Rules:
One active setup at a time.
Ignore duplicate entries at same VP zone until:
cooldown expires
or price leaves the zone by a defined distance:
min distance from POC and from VAL/VAH edges exceeds VP_ZoneExitMultiplier * VP_Tolerance
(configurable; default multiplier e.g. 3–5 so the rule is numeric, not discretionary).
Re-entry control:
configurable:
AllowReentrySameLevel
default = false.
Multiple simultaneous setups:
disabled for Phase 1.
Logging & recovery
Log categories:
signal detection
rejected conditions
order requests
fills
SL/TP modifications
broker errors
cooldown events
Include:
timestamp
symbol
ticket
spread
VP levels
RSI/EMA values
Recovery after restart:
EA rebuilds state from live positions/orders.
Never rely purely on in-memory state.
On init:
scan open positions by magic number.
reconstruct:
in-trade state
cooldown timers if applicable.
Inputs grouping
Use strict grouped naming convention:
VP_*
EMA_*
RSI_*
RISK_*
EXEC_*
FILTER_*
DEBUG_*
Example:
VP_LookbackBars
EMA_Period
RISK_FixedLot
EXEC_MaxSpread
MT5 input grouping:
use labeled sections/comments for optimization clarity.
Match modular folders:
/Indicators
/Signals
/Execution
/Risk
/Core
/Utils
Failure modes
Uniform failure handler module:
ExecutionGuard
Handle:
spread spikes
invalid stops
requotes
no money
market closed
trade context busy
freeze level violations
Behavior:
skip execution safely
log exact reason
optional on-chart alert/comment
Avoid silent failures.
Retry policy:
no aggressive retries in Phase 1.
single retry only for transient errors.
Maintain deterministic behavior over “force execution” logic.