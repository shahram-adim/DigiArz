# Views and owned-sequence reconciliation — 2026-12-08

## Views

Both captured views were found in the candidate with normalized definitions matching exactly:
- `public.market_prices_with_toman`
- `public.market_toman_performance`

The two view definitions also carry `security_invoker=true` in the captured metadata; the comparison of the view query text does not certify view ownership, grants, or runtime invoker behavior.

## Owned sequences: omission found and corrected in the candidate

The live catalog snapshot contains four bigint sequences, each owned by the listed table column. The previous candidate omitted all four. This was a real schema-coverage gap.

| Sequence | Owned by | Candidate correction |
|---|---|---|
| `private.market_pair_admin_audit_id_seq` | `private.market_pair_admin_audit.id` | CREATE SEQUENCE + OWNED BY |
| `public.exchange_asset_observations_id_seq` | `public.exchange_asset_observations.id` | CREATE SEQUENCE + OWNED BY |
| `public.market_toman_price_history_id_seq` | `public.market_toman_price_history.id` | CREATE SEQUENCE + OWNED BY |
| `public.market_toman_prices_id_seq` | `public.market_toman_prices.id` | CREATE SEQUENCE + OWNED BY |

Candidate updated in commit `4ca0119ff7be927f29dddf6051cde60fabfef45a`. The updated file was fetched back and all four CREATE SEQUENCE and OWNED BY clauses were verified.

Captured sequence parameters used: bigint, increment 1, minimum 1, maximum 9223372036854775807, start 1, cache 1, no cycle.

**Important limitation:** the catalog snapshot records sequence configuration and ownership, but not the live sequence counter/last_value state. This candidate starts each sequence at 1 and is not a data/state restore. Before a populated restore, sequence values must be reconciled against restored table data and the intended next values.

## Composite row types and event triggers

- The 38 captured `kind=c` composite types are the row types for the 36 tables and 2 views; PostgreSQL creates these automatically from the corresponding relation definitions.
- Six event triggers are Supabase-owned (`supabase_admin`) and intentionally excluded. They are platform-managed; do not recreate or disable them.

## Safety boundary

Candidate remains a draft reconstruction artifact, not an executable deployment plan. No SQL was executed. No Production objects, migration history, roles, grants, Auth, Cron, Worker or order-engine settings were changed. No merge or deploy.
