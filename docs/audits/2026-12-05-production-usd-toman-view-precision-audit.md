# Production schema and USD-to-Toman precision audit — 2026-12-05

## Scope and safety
Catalog and aggregate reads only against the existing Supabase Production project. No DDL, DML, view replacement, migration, order, balance, provider, scheduler, or permission change was executed.

## Verified live findings
- The eight Toman amount columns inspected across `market_toman_prices` and `market_toman_price_history` are already `numeric(40,22)` in Production.
- `market_toman_performance` currently reads the Toman price columns directly. Its live definition was inspected; no dependent view/materialized-view object was found in the catalog query.
- The separate `market_prices_with_toman` view still computes `round(p.price * fx.price_toman, 0) AS price_toman`. This rounds the USD-to-Toman fallback to a whole Toman and can turn sufficiently small positive values into zero.
- `market_prices.price` is `numeric(38,18)`; the exposed `market_prices_with_toman.price_toman` expression is an unconstrained numeric result.
- The catalog query found no dependent routines directly recorded against the two Toman base tables.

## Interpretation and caveat
The current Production issue is not a missing widening of the Toman base columns: those columns are already widened. The remaining confirmed precision-loss point is the whole-Toman rounding expression in `market_prices_with_toman`.

A count based on `scale(price_toman) > 10` against the fixed-scale `numeric(40,22)` column is not a valid measure of meaningful source precision: PostgreSQL stores values at the declared scale. Do not use that aggregate as evidence that every row contains 22 meaningful fractional digits.

## Next safe work
1. Trace all consumers of `market_prices_with_toman.price_toman` and determine whether they require whole-Toman display values or precise numeric values.
2. Prepare a separate Draft-only view candidate that preserves fractional Toman values for calculations while leaving display formatting to the UI.
3. Add disposable PostgreSQL regression cases proving a small positive USD price remains positive after conversion, and verify no trading/order path changes.
4. Keep Production unchanged until independent review and explicit owner approval.

## Release gate
No Production migration or view replacement is authorized by this audit. PR remains Draft and unmerged.
