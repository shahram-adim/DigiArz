# Kifpool read-only venue preflight — artifact audit (2026-12-07)

## Source and safety
- GitHub Actions run: 47898876788 (completed successfully).
- Artifact: `kifpool-venue-preflight` (artifact ID 16094483028; SHA-256 `65f7d7b5583e8c6d7c1bb2627dc1287088c247e3bcc7bc34e4b7ba7b047204a5`).
- Report generated: 2026-12-07T19:10:55.953Z.
- Providers: public Gate.io and KuCoin endpoints only.
- This is a historical discovery snapshot, not an execution quote. No database write, pair activation, migration, deployment, merge, or order-engine change is authorized or performed.

## Observed counts
- Candidate input: 727; unique/unambiguous candidate symbols: 727; rejected ambiguous/invalid: 0.
- Candidate symbols with at least one matched venue row: 660 distinct CoinGecko IDs; 67 candidate entries had no matching USDT venue row.
- Matched venue rows: 916 (Gate.io 645; KuCoin 271).
- Active USDT markets: 915; two-sided books: 915; books with provider timestamps known and no older than 60 seconds: 778.
- Preflight passes: 778 venue rows.
- Distinct matched assets with at least one passing venue row: 538; 122 matched assets had no passing venue row.
- Provider errors: none; rejected candidate rows: none.
- Of the 778 passing rows, Gate.io contributed 507 and KuCoin 271.

## Important qualification: pass is deliberately not an execution approval
The preflight pass predicate currently checks only:
1. active market;
2. positive two-sided top-of-book;
3. known provider timestamp no older than 60 seconds;
4. minimum-rule metadata known;
5. positive quantity and price increments known.

It does **not** apply a spread ceiling, size-specific slippage calculation, or requested-order-size depth sufficiency. Spread is recorded for downstream review only. Among the 778 passing rows:
- 376 had spread above 0.5%;
- 220 above 1%;
- 123 above 2%;
- 40 above 5%;
- 16 above 10%.

Largest observed passing spreads included approximately 39.98% (SCIHUB/USDT on Gate.io) and 37.29% (HOLD/USDT on KuCoin). These are examples of why a preflight pass must not be interpreted as permission to route an order.

One additional matched row (ACE/USDT on Gate.io) was inactive and had no positive two-sided book. The other 137 non-passing rows failed the timestamp-freshness check.

## Required downstream gates
- `scripts/venue-selector.mjs` requires an explicitly supplied complete policy; absent/incomplete policy is fail-closed.
- Every selector candidate must separately supply `execution_gate_pass === true`, `sufficient_depth === true`, valid identity, freshness, active-market and preflight flags, plus spread/slippage values within the owner-supplied limits.
- No default spread/slippage thresholds, provider preference, or ranking policy may be invented.
- Before any future pair activation, run a size-specific execution gate with exact decimal arithmetic, min-notional/step-size validation, depth/slippage assessment, identity verification and a separately reviewed owner-approved policy.
- This audit does not authorize pair activation. Keep all candidates inactive and keep this integration isolated from Production.
