# Day 13 — owner-approved demo Market price-protection subset

Date: 2026-12-09
Status: owner-directed policy record for the isolated PR #77 draft branch only.
Scope: policy values below may be encoded and tested in disposable fixtures; this is not worker, settlement, Production, merge, or deployment authorization.

## Decision record

The owner instructed the project to proceed with the previously proposed Day 13 price-protection values. Record the following bounded subset as approved for the demo Market path:

| Control | Approved value | Enforcement |
|---|---:|---|
| General Market adverse slippage / price impact | 50 bps (0.50%) maximum | Compare depth-walked execution VWAP with the contemporaneous best executable ask for BUY or bid for SELL; reject if adverse impact exceeds the cap. |
| Thin / low-depth market cap | 30 bps (0.30%) maximum | Apply the stricter cap whenever the configured, versioned depth classification marks the pair/book as low-depth. Do not infer low-depth from a missing book. |
| Market order-book freshness | 30 seconds maximum | Use the provider's authoritative order-book observation timestamp, not a ticker timestamp; reject missing, future-dated, or older books. |
| Limit price protection | Never execute worse than the submitted limit | BUY fill price must be <= limit; SELL fill price must be >= limit. |
| Insufficient executable depth | Fail closed | Do not create a fill or consume reservation when available depth cannot satisfy the executable quantity under the approved price bound. |
| Partial fills | Permitted in principle | A partial fill may be represented, but minimum fill size/notional and residual-reservation release timing remain separate blockers and must not be guessed. |
| Fee separation | Fee is separate from slippage | Do not count fee as slippage or silently widen the slippage cap to include fee. Fee rate, fee asset, and fee rounding remain unapproved. |
| Arithmetic / audit | Exact decimal arithmetic; preserve decision evidence | Persist the policy version and immutable order-book snapshot/provider timestamp used for each future execution decision. |

## Measurement rules

- 1 bp = 0.01%; 50 bps = 0.50%; 30 bps = 0.30%.
- BUY adverse impact = (depth-walked VWAP / best ask - 1) × 10,000 bps.
- SELL adverse impact = (best bid - depth-walked VWAP) / best bid × 10,000 bps.
- Use exact decimal arithmetic; reject invalid/non-positive reference prices and malformed or one-sided books.
- Apply the lower of the general cap and the low-depth cap when low-depth classification is explicitly present.
- The policy governs demo execution only. It is not a promise of execution or a live-money trading guarantee.

## Still blocked — no implicit approval

This decision approves only the price-protection subset above. Before any executable settlement worker can be implemented, the owner must separately decide:
1. Fee rate and fee asset for BUY and SELL.
2. Settlement quantum/scale for quote and base assets, including rounding direction/mode.
3. Minimum partial-fill quantity/notional.
4. Reservation buffer/inclusion of fee and exact reservation sizing.
5. Residual reservation release after partial fill, rejection, retry, and cancellation.
6. Provider outage, retry ceilings, and dead-letter thresholds.
7. Version activation/effective-time and low-depth classification source/threshold.

The prototype's historical 100 bps reservation buffer is not approved by this record and must not be reused as a default.

## Safety boundary

- Draft branch / disposable PostgreSQL tests only.
- No Production SQL, migrations, data, Auth, RLS/ACL, permissions, Cron, worker, or order-engine changes.
- No live UI activation, pair activation, merge, publish, or deployment.
- Keep PR #77 Open and Draft. The adapter remains dormant.
- Passing tests validate only the exact policy calculations and rejection boundaries they exercise; they do not establish worker or Production readiness.
