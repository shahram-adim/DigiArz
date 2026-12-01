# Canonical pair lifecycle probe — 2026-12-01

## Scope and environment

- Target: isolated historical restore project `DigiArz-Recovery-Test`, ref `zrriqwyolcjhbappocuw`, PostgreSQL 17.11.0.019.
- This is not Production. Production ref `gfoaubfilhttnwjykaox` was not written to or used for the synthetic test.
- The probe used one explicit PostgreSQL transaction and ended with `ROLLBACK`.
- No network-facing provider or scheduled worker was invoked.

## Source provenance

Read-only `pg_get_functiondef` fingerprints from the recovery project:

| Function | MD5 of recovered definition | Checked-in snapshot match |
|---|---|---|
| `place_limit_order(text,text,numeric,numeric)` | `3eab167c47bf8ff2e1705b9f243380ec` | `stop_limit_production_place_limit_order_snapshot.sql` |
| `cancel_limit_order(uuid)` | `69360684173b6aabebc5ff4e4de2eed9` | `stop_limit_production_cancel_limit_order_snapshot.sql` |
| `cancel_stop_limit_order(uuid)` | `82cedc2c442b0c826a8684044aed5f8d` | `stop_limit_production_cancel_stop_limit_order_snapshot.sql` |
| `process_stop_limit_orders()` | `66357ab4a2247019f22a8b6ab6eac6fe` | `stop_limit_production_worker_snapshot.sql` |

Other recovered source fingerprints recorded for subsequent fixture capture:

- `refresh_crypto_assets()`: `f14765ffd1166380f58e391b34163259`
- `refresh_market_prices()`: `4c45f1aab59eb15194638bd930015e51`
- `process_limit_orders()`: `00ab429596fb99392666632967cde9c0`
- `process_conditional_orders()`: `5cfbf0e2e73474ae64e42643b3feb28a`
- `place_stop_limit_order(...)`: `d6f4ff7478b83fbabbab519c7c711bcd`
- `place_conditional_exit_order(...)`: `e4de4667d89e6663f04d92d47ac4d5cf`

The first four fingerprints match the provenance MD5 values embedded in the checked-in Production snapshot fixtures. The remaining fingerprints are captured from the historical recovery database and still need their own checked-in, provenance-labelled fixtures before being used in CI.

## Transactional lifecycle probe

Synthetic fixture:

- Canonical asset A: `digiarz-audit-canonical-20261201-a`, ticker `DZAUDITAX`.
- Canonical asset B: `digiarz-audit-canonical-20261201-b`, ticker initially `DZAUDITY`.
- Both assets were curated while their tickers were distinct.
- Enabled pairs were created as `DZAUDITAXUSDT` and `DZAUDITYUSDT`.
- Asset B's catalog ticker was then changed to `DZAUDITAX`, matching the recovered catalog upsert's mutable-symbol behavior.

Assertions executed against the recovered database's actual functions and tables:

1. The historical mapping query returned two distinct CoinGecko IDs targeting `DZAUDITAXUSDT`.
2. The actual recovered `place_limit_order` accepted a synthetic sell order for `DZAUDITAXUSDT`.
3. The resulting `orders` row stored the textual `symbol`; its `order_reservations` row stored the textual base ticker `DZAUDITAX`.
4. The historical `orders` table had no `pair_id` column.
5. The actual recovered `cancel_limit_order` cancelled that same order and changed its reservation to `released`.

The transaction was rolled back. A follow-up read confirmed zero remaining synthetic assets, listings, pairs, orders, reservations, profiles, or wallets.

## Interpretation

This is stronger than the earlier schema-only reproduction: it exercised the recovered order-placement and cancellation functions against the restored schema. It confirms that the legacy order/reservation/cancel path still represents pair and base-asset identity with mutable ticker strings, while the catalog/price mapping can produce a duplicate target symbol after a catalog ticker change.

It does **not** prove a Production misroute, does not test a live provider response, and does not yet cover the Limit worker, conditional worker, TP-SL, Stop-Limit child execution, or all concurrent lifecycle paths under the ticker-drift fixture. The existing green CI suite's lifecycle races remain separate evidence; they do not prove canonical identity continuity.

## Migration-source recovery attempt

- The current Production migration ledger was read-only inspected and contains 55 applied entries; latest recorded version is `20261121050216`.
- The repository reconciliation inventory records 17 applied migrations without matching local SQL sources, 20 timestamp-prefix mismatches, and two local-only older `refresh_market_prices()` replacements.
- GitHub Actions artifact lookups for historical backup/restore runs `43848835281` and `44298621534` returned no artifacts.
- GitHub commit searches for `digiarz_backpressure`, `temporarily_throttle_exchange_asset_processors`, and `snapshot_pg_net_unlogged_queue` returned no commits.
- These searches did not recover authoritative SQL for the missing migrations. They do not prove no source exists in every external backup location.

## CI and next steps

- PR #73 CI run `46662400575` completed successfully: all 51 steps passed, including the current disposable PostgreSQL 17 ticker-drift regression.
- Next: capture the two recovered catalog-refresh function bodies as test-only fixtures with source fingerprints; then extend the disposable PostgreSQL 17 harness to run the actual catalog mutation and price-mapping functions, followed by worker/conditional lifecycle assertions. Do not label the harness source-faithful until all required source functions, table constraints, triggers, and helper dependencies are matched to the selected snapshot.
- Migration reconciliation remains a hard stop. No `db push`, merge, deployment, Production migration, cron change, pair activation, or financial-data mutation is authorized by this checkpoint.

## Safety result

No Production SQL writes, migrations, db push, cron/worker changes, RPC/grant/RLS changes, Edge Function deployment, pair activation, wallet/balance/order/trade/reservation changes, or migration-ledger edits occurred. The only synthetic financial-path exercise was inside the isolated historical restore project and was fully rolled back.
