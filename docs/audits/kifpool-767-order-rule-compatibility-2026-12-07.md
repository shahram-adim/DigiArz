# Kifpool 767-market order-rule compatibility screen — 2026-12-07

## Source and safety
- Read-only artifact: Actions run 47768035344, artifact 16037660302, generated 2026-12-07T07:01:04.850Z.
- Screened 767 markets that passed active-market, two-sided-book, fresh-provider-timestamp, known-minimum-rules and known-increment preflight.
- Arithmetic uses Python Decimal over the captured decimal strings. This is a snapshot-based compatibility screen, not an order submission or execution test.
- No Supabase, DB writes, migrations, production changes, deployment, cron/worker changes, order-engine changes, pair activation, or merge.

## Method
For each market, test hypothetical quote sizes of 10, 100 and 1,000 USDT:
- Buy: derive base quantity from best ask and requested quote size, then round base quantity down to venue quantity_step.
- Sell: derive base quantity from mid-price and requested quote size, round down to quantity_step, then estimate proceeds at best bid.
- Check min_base_amount, min_quote_amount, min_funds, max_base_amount and max_quote_amount where supplied.
- Check captured best bid and ask are exact multiples of price_step.
- This is not a full market/limit order validator: it does not model every order type, all price levels, fees, balance reservation, min quote-increment semantics for every endpoint, or live execution.

## Results
| Quote size | Buy-side compatible | Sell-side compatible | Markets failing either side |
|---|---:|---:|---:|
| 10 USDT | 767/767 | 767/767 | 0 |
| 100 USDT | 767/767 | 767/767 | 0 |
| 1,000 USDT | 764/767 | 764/767 | 3 |

- All 767 markets had best bid and best ask aligned to the captured price_step.
- The three 1,000 USDT failures were KuCoin markets BRISE, SATS and VINU; the quantity rounded to venue quantity_step exceeded the reported max_base_amount.
- No market failed the 10 or 100 USDT hypothetical size checks using the captured min/max rules.

## Interpretation and blockers
- The 10/100 USDT results establish only that the rounded hypothetical quantities fit the reported static min/max rules at this snapshot. They do not prove executable orders.
- The 1,000 USDT failures must remain blocked at that size for BRISE, SATS and VINU unless a fresh venue rules response and order sizing prove compatibility.
- Fee tier, quote_increment endpoint semantics, balance/reservation behavior, market-order-specific constraints, repeated stability, venue/account eligibility, and actual engine integration remain unverified.
- A fresh repeat snapshot and isolated exact-decimal order-placement/fee/reservation tests are still required before any demo pair can be considered. A preflight pass or this screen is not approval to activate a pair.

## Decision
Keep all 767 candidates non-enabled. Continue isolated tests only; production changes require separate explicit owner approval.
