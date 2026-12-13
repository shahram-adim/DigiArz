# Kifpool venue preflight refresh — 2026-12-07 18:30 UTC

## Scope and safety
- Read-only public Gate.io and KuCoin market/order-book discovery.
- No Supabase access or writes, pair activation, migration, deployment, Cron/order-engine changes, or Production changes.
- A preflight pass is not authorization to enable a DigiArz trading pair.
- The strict provider timestamp freshness gate remains **60 seconds**.

## Refreshed result
Artifact: `kifpool-venue-preflight`, generated at `2026-12-07T18:30:47.779Z`.
Workflow run: https://github.com/shahram-adim/DigiArz/actions/runs/47891026231

| Metric | Result |
|---|---:|
| Candidate identities | 727 |
| Rejected ambiguous/invalid identities | 0 |
| Exact active USDT market rows | 915 |
| Rows with positive two-sided books | 915 |
| Rows with known/fresh timestamps | 774 |
| Rows with minimum rules known | 916 |
| Preflight passes | 774 |
| Provider errors | 0 |

## Provider breakdown
| Provider | Rows | Pass | Fail |
|---|---:|---:|---:|
| Gate.io | 645 | 503 | 142 |
| KuCoin | 271 | 271 | 0 |

## Non-passing rows
- 141 active Gate.io rows have a two-sided book but fail the 60-second timestamp freshness gate.
- 46 of those stale rows are between 60 and 120 seconds old.
- 15 are older than one hour; one is older than 24 hours.
- One additional Gate.io row, `ACE_USDT`, is inactive and has no two-sided book. It is not counted as a stale active book.
- No provider errors were reported.

## Comparison with previous preflight
The previous artifact recorded 776 passes and 139 active stale Gate.io books, plus the inactive ACE row. This refresh records 774 passes and 141 active stale Gate.io books, plus the same inactive ACE row. Thus the fresh-pass count is lower by 2 and the active stale count is higher by 2 in this snapshot. These are point-in-time observations, not proof of persistent venue state.

## Decision
Keep all 142 non-passing rows out of any activation consideration. Preserve the 60-second freshness gate. Re-run read-only preflight when a new snapshot is needed; independently review identity, venue rules, execution increments, minimum notional, and engine compatibility before any future activation proposal.
