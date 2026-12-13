# Kifpool 111-row / 78-asset shortlist — discrepancy reconciliation

**Date:** 2026-12-07  
**Scope:** Reproduction from the original three-round public evidence artifact; no live provider calls.

## Authoritative input and reproducibility

- Source workflow: [47778531761](https://github.com/shahram-adim/DigiArz/actions/runs/47778531761)
- Artifact: `kifpool-452-shortlist-repeat-evidence`, ID `16040972814`
- Round-1 SHA-256: `b24b3c37f628129a1a4cd6e677dd1d2e0556e41ece567746a9dd598418445d39`
- Round-2 SHA-256: `bc2a54ad88ea301334459d732c81a66d51735eb79ead6d03bf16b83bbc814e44`
- Round-3 SHA-256: `12e74d3dfcb8914fb01ea42d1565667b555d1143494c1657243e63d5e0ae19ac`

The audit was independently replayed from these exact JSON snapshots using the committed `scripts/kifpool_execution_audit.py` calculation rules: intersect passing rows by (provider, venue symbol), use round 3 for spread and depth, consume asks/bids with venue quantity-step rounding, and require both sides to fill 1,000 USDT with each side slippage <=50 bps and spread <=25 bps.

## Reconciled result

| Measure | Replayed result |
|---|---:|
| Stable venue-market rows across all 3 rounds | 454 |
| Shortlisted venue-market rows | **111** |
| Distinct canonical CoinGecko IDs in shortlist | **78** |
| Distinct base symbols in shortlist | **78** |
| Gate.io rows | 60 |
| KuCoin rows | 51 |
| 1,000-USDT rule-sizing failures across stable rows | 1 |

The sole 1,000-USDT max-base sizing failure remains KuCoin `SATS-USDT`; it is not eligible as a single 1,000-USDT order under the captured rule metadata.

## Discrepancy disposition

A prior quick recalculation was summarized as 107 rows / 75 assets. That figure is **not reproducible from the authoritative three-round artifact using the committed audit algorithm**. The exact replay returns 111 rows / 78 assets, matching the existing official report. The 107/75 result is therefore superseded and must not be mixed with the official three-round shortlist. Its precise methodological cause was not established, so no unsupported explanation is assigned.

## Safety and decision

This is a historical captured-data reconciliation only. The 78 assets remain a review queue for further isolated testing, not approved or activated trading pairs. No Production access or writes, Supabase migration, RPC invocation, Cron/order-engine change, merge, or deployment occurred. PR #82 remains Draft and unmerged.
