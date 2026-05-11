# HVIL Phase 1 — Roadmap (Execution Engine Only)

This roadmap builds the **automated execution engine** described in `concept.md`: single chart/symbol/timeframe, VP + EMA + RSI signals, market orders, basic risk, guards, and logging. It is **not** a strategy-research or feature-expansion plan.

---

## Completion criteria (Phase 1 “done”)

- One EA attaches to the chart, compiles cleanly, runs in **Strategy Tester** and **demo** without crashes.
- **New-bar** signal evaluation matches the rules in `concept.md` (long/short, permissions, closed bar only).
- **Order path**: validate symbol → size position → compute SL/TP → send market order → track magic; optional trailing only if the toggle exists and defaults off.
- **Risk**: fixed lot and/or risk percent, max spread, max positions, cooldown, equity/balance checks, `ExecutionGuard` for broker errors (log + safe skip; at most one retry on transient errors).
- **Recovery**: on `OnInit`, reconcile open positions/orders by magic and restore internal state; no reliance on memory alone across restarts.
- **Logging**: signal / reject / order / fill / error lines sufficient to debug a tester run.

---

## Explicitly out of scope (do not implement in Phase 1)

- Multi-symbol scanning, portfolio allocation, correlation, cross-chart sync.
- Session filters, news filters, AI/ML, adaptive optimization, parameter auto-tuning.
- Advanced trade management (partial fills, complex scale-in/out grids, bracket ecosystems beyond SL/TP + optional simple trail).
- Separate “centralized portfolio engine” or strategy router.
- Session-based volume profiles (rolling VP only per `concept.md`).
- Intra-bar entries, multiple concurrent independent setups.

If it is not required to **evaluate the signal once per closed bar** and **execute or manage one position context per spec**, it waits for a later phase.

---

## Guardrails (avoid overengineering)

- **One vertical slice per week**: every week ends with **one** main `.mq5` EA and its `#include` / project files in a state where you **compile once** (F7), then attach or run tester. No “Week 3 only compiles if you comment out half the tree.”
- **Stubs are allowed early**: empty or return-default implementations must compile and link; replace internals week by week—do not add parallel experimental EAs per feature.
- **Prefer files over frameworks**: small modules (`VP`, `Signal`, `Execution`, `Risk`, `SymbolValidator`, `ExecutionGuard`, `Log`) with clear functions—not generic plugin registries or heavy inheritance hierarchies.
- **No speculative `FILTER_*` logic** beyond what is already spelled out (RSI/EMA/VP + cooldown + spread). Reserve the prefix for inputs; leave unused inputs out or inert.
- **Trailing stop**: implement only after core entry/exit path is stable; ship behind `EXEC_UseTrailingStop = false` by default.

---

## Weekly implementation (scaffold → completion)

Each week: merge work into the **same** EA project, fix includes, **compile once**, then test. Do not start the next week on a branch that does not compile.

### Week 1 — Scaffolding and compile baseline

**Goal:** Production-style folders under `MQL5\Experts\HVIL\` (and `Include` as needed), single EA skeleton, lifecycle hooks, no live orders.

**Deliverables**

- Main EA file (e.g. `HVIL.mq5`) with `OnInit` / `OnDeinit` / `OnTick` calling thin wrappers into stub modules.
- Stub or minimal implementations: `Log` (e.g. `Print` wrapper), `Core` tick/bar helpers (`IsNewBar`), placeholders for `Signal`, `Execution`, `Risk`, `VP`, `SymbolValidator`, `ExecutionGuard`.
- Inputs grouped per `concept.md` (`VP_*`, `EMA_*`, `RSI_*`, `RISK_*`, `EXEC_*`, `DEBUG_*`); unused inputs may exist but must not trigger behavior beyond logging.

**Compile gate:** F7 succeeds; EA attaches to chart; logs initialization; **no** `OrderSend` / `CTrade` calls yet (or guard macro `EXECUTION_ENABLED` false).

**Test:** Visual attach, confirm one log line per init; CPU quiet.

**Do not:** Add indicator handles, VP math, or order placement this week.

---

### Week 2 — Volume profile and indicator reads

**Goal:** Rolling CVPProfile on **closed bar** + EMA/RSI values available to the EA (handles + release in `OnDeinit`).

**Deliverables**

- `CVPProfile`: histogram, POC, VAH/VAL, real vs tick volume selection per `concept.md`; recalc only on new bar.
- Standard handles for RSI and EMA aligned to chart symbol/period.
- Optional `DEBUG_*` log of `vp.poc`, `vp.vah`, `vp.val`, EMA, RSI when a new bar forms.

**Compile gate:** F7 succeeds; tester or live chart shows stable values (no orders).

**Test:** Strategy Tester, a few days of data, verify VP updates once per bar and levels look plausible.

**Do not:** Signal rules, state machine beyond “new bar fired,” or trading.

---

### Week 3 — Signal engine (dry run)

**Goal:** Full long/short evaluation per `concept.md` (tolerance, EMA slope, RSI thresholds, zone exit multiplier, RSI extreme cooldown counters on bar close only).

**Deliverables**

- `Signal` module: functions returning structured result (e.g. `none` / `long` / `short` + reason codes).
- Cooldown / “block after RSI extreme” as bar-based counters, not tick noise.
- Log every new bar: signal outcome and, if no trade, first failed condition (optional compact code).

**Compile gate:** F7 succeeds; EA still **does not** send orders—only logs “would enter long/short” when rules pass.

**Test:** Visual mode in tester; spot-check bars against manual reading of rules.

**Do not:** `SymbolValidator` beyond what is needed for logging; no order layer.

---

### Week 4 — Risk, validation, and first live execution path

**Goal:** End-to-end **market** buy/sell with SL/TP, sizing, spread cap, magic, max positions, `SymbolValidator` before send, `ExecutionGuard` around `OrderSend`.

**Deliverables**

- `Risk`: fixed lot, optional risk-% sizing, SL (points or ATR), TP (points or RR), normalize prices/volume.
- `SymbolValidator`: stops/freeze, filling mode, lot bounds, trading allowed, margin check (per `concept.md`).
- `Execution`: one place that calls `CTrade` (or order functions); respects `LONG_ONLY` / `SHORT_ONLY` / `BOTH`.
- Wire `Signal` → when dry-run would fire, if guards pass, place **one** order and log ticket.

**Compile gate:** F7 succeeds; **single compile** before demo or tester with “trade enabled” inputs on demo only first.

**Test:** Demo smallest lot; verify SL/TP distances and magic; force spread filter and invalid stops to confirm skip + log.

**Do not:** Trailing, fancy recovery UI, or multi-strategy routing.

---

### Week 5 — State, cooldown-after-fill, recovery, re-entry rules

**Goal:** Deterministic lifecycle: flat → signal → submit → in position → cooldown; init recovery from open positions; duplicate-zone suppression per `concept.md` (including `VP_ZoneExitMultiplier * VP_Tolerance`).

**Deliverables**

- State enum and transitions aligned to `concept.md` (you may collapse `SIGNAL_PENDING` / `ORDER_SUBMITTED` if a single atomic submit simplifies without losing clarity).
- `OnInit`: scan positions/orders by magic; set state and cooldown if needed.
- `AllowReentrySameLevel` default false; zone-exit distance rule implemented numerically.
- Post-fill cooldown bars if specified in inputs.

**Compile gate:** F7 succeeds after integrating state into existing Week 4 path—no second EA variant.

**Test:** Restart EA with open position; restart terminal; confirm no double entries and cooldown respected.

**Do not:** Add new signal types or filters “while we are here.”

---

### Week 6 — Completion: protection tick path, optional trail, polish

**Goal:** Phase 1 closure: trailing **optional** and off by default; SL/TP modifications on tick if trail on; otherwise tick path minimal (spread emergency exit only if you already specified it—if not in spec, skip).

**Deliverables**

- If `EXEC_UseTrailingStop`: modify SL on tick per simple rule; otherwise no tick-time order spam.
- Logging buckets complete enough for audit (signal, reject, order, fill, modify, error, cooldown).
- Input pass: remove dead inputs; document defaults in `concept.md` or code comments only where necessary.
- Final **single compile**; full tester run on symbol/timeframe you intend to trade.

**Compile gate:** F7 succeeds; treat this build as the Phase 1 release candidate.

**Test:** Extended tester run; spreadsheet or journal not required—confirm no runaway orders, no silent failures.

**Do not:** Session VP, multi-symbol, AI, or new “small” features without a new phase document.

---

## Weekly “compile once before testing” rule

At the end of each week:

1. Integrate all changes into the **one** main EA project.
2. Fix include paths and `#property` / version tags.
3. Run **one** full compile (F7).
4. Only then run Strategy Tester or attach to chart.

If mid-week experiments break compile, roll back or finish the integration before counting the week done. This keeps the habit: **working binary every week**, incremental depth, no parallel half-finished architectures.

---

## Reference

- Strategy and numeric rules: `concept.md` (sections *Gaps answered* and above).
- MQL5 layout: keep Experts under `MQL5\Experts\HVIL\`, shared code under `MQL5\Include\HVIL\` (or equivalent) as already assumed in `concept.md`.
