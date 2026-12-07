# Kifpool venue preflight and execution replay — 2026-12-07 17:23 UTC

## Scope and safety

This is a read-only public-market evidence record for PR #82. It does not authorize demo-pair admission or activation. No credentials, paid APIs, Supabase writes, migrations, production changes, Cron changes, deployments, or order-engine changes were performed.

## Fresh venue preflight

Source: GitHub Actions artifact `kifpool-venue-preflight` (artifact ID `16084633362`), generated at `2026-12-07T17:23:01.153Z`.

| Check | Result |
|---|---:|
| Candidate rows supplied | 727 |
| Unique, unambiguous candidate identities | 713 |
| Rejected candidate identities | 14 |
| Venue market rows inspected | 892 |
| Active USDT markets | 891 |
| Positive two-sided order books | 891 |
| Known minimum/order rules | 892 |
| Known execution increments | 892 |
| Fresh provider timestamps (<= 60 seconds) | 735 |
| Tradability preflight passes | 735 |
| Provider errors | 0 |

The 14 rejected identities comprise 12 single-letter symbols without valid canonical identity input and the two conflicting CATE/CATECOIN symbol representations for the same CoinGecko identity. These remain rejected; no automatic alias choice was made.

The one non-active/non-two-sided venue row is an ACE market entry. The remaining preflight failures are timestamp-freshness failures. A preflight pass is only a snapshot-level screening result; it is not evidence of continuous availability, sufficient depth for a chosen order size, account/region eligibility, fee parity, or permission to activate a pair.

## Execution replay evidence

Source: GitHub Actions artifact `kifpool-78-execution-replay-evidence` (artifact ID `16085871241`).

| Measure | Result |
|---|---:|
| Stable venue-market rows | 454 |
| Rows with both sides covering 1,000 USDT | 349 |
| Shortlisted venue-market rows | 111 |
| Distinct canonical assets | 78 |
| Gate.io / KuCoin rows | 60 / 51 |
| Simulated side-orders | 222 |
| Full simulated fills | 222 |
| Fee assumption | 0.1% |
| Maximum unspent buy budget | 0.61776 USDT |

The replay's single static sizing exception is `KuCoin|SATS-USDT`, rejected with `above_max_base_amount`. It must remain excluded for that tested 1,000-USDT sizing policy unless a separately reviewed sizing rule is implemented and tested. No venue rule was bypassed.

## Required follow-up before any pair admission

1. Resolve the 12 single-letter candidate identities against authoritative source records; do not infer identity from ticker alone.
2. Keep CATE/CATECOIN blocked until the canonical identity conflict is resolved.
3. Re-capture timestamp-stale books and verify repeated freshness before treating those markets as candidates.
4. Keep ACE excluded until active status and a valid two-sided book are both confirmed in a new capture.
5. Keep KuCoin SATS-USDT excluded for the tested order size until max-base sizing is explicitly handled and covered by tests.
6. Re-run the complete venue and execution gates after any change. Pair admission remains a separate, explicitly approved step.

## Workflow verification

For head commit `bfe481d73605d9cf18f948702db4d607a78f7a93`, all four related GitHub Actions workflows completed successfully: reservation ledger lifecycle, venue execution simulator, Kifpool execution audit, and exact decimal tests. The main simulator workflow also completed its post-run cleanup successfully.


## Follow-up capture on the documentation commit

A subsequent CI run on documentation commit `35382115b735a5a5b9383fb337c20728b9a26042` completed all 31 job steps successfully, including container shutdown and artifact upload. Its fresh read-only Kifpool artifact (`kifpool-venue-preflight`, artifact ID `16086113610`) was generated at `2026-12-07T17:28:51.449Z`.

This later capture supersedes the earlier snapshot counts above for current preflight screening:

| Check | Latest result |
|---|---:|
| Candidate rows supplied | 727 |
| Unique, unambiguous candidate identities | 713 |
| Rejected candidate identities | 14 |
| Exact active USDT markets | 891 |
| Two-sided order books | 891 |
| Fresh provider timestamps (<= 60 seconds) | 741 |
| Minimum rules known | 892 |
| Preflight passes | 741 |
| Provider errors | 0 |

The same 14 identity rejects remain: 12 one-character ticker candidates and the CATE/CATECOIN canonical-symbol collision. No guessed identity or alias was introduced. The later snapshot improves the freshness-qualified/preflight-pass count from 735 to 741. These remain snapshot-level screening results only, not continuous-tradability proof or authorization to activate pairs.

Workflow run `47878779135` (Exact decimal tests) completed with success; all four workflows associated with commit `35382115b735a5a5b9383fb337c20728b9a26042` completed successfully. PR #82 remains open, Draft, and unmerged.
