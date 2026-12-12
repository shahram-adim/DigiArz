# 2026-12-12 foreign-key index candidate sizing review

Read-only test-project inspection only (`zrriqwyolcjhbappocuw`).

| Table | Estimated rows | Total size | Relevant existing indexes | Finding |
|---|---:|---:|---|---|
| `public.exchange_asset_observations` | 4,960 | 8,680 kB | unique(exchange, market_symbol); partial(match_status); btree(upper(base_symbol)); PK(id) | No index covers FK column `coingecko_id`; plausible narrow candidate, but workload/joins and write cost still need measurement. |
| `public.order_reservations` | estimate unavailable (-1) | 64 kB | unique(order_id); btree(user_id,status); PK(id) | Advisor flags composite FK `(order_id,user_id)`; table is currently tiny, so defer index pending growth and workload evidence. |

No index was created, altered, or removed. This review is not a production sizing estimate. The 19 unused-index notices remain untouched, especially those associated with order processing.
