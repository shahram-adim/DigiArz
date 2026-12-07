# Gate.io stale 143-market independent recheck — 2026-12-07 18:51 UTC

## Capture

Independent public-venue capture completed successfully in GitHub Actions run 47895448976 on commit `edb677d351f2b5db7b7f2ddbd5db9ca7859522d0`.
Artifact: `gateio-stale-143-recheck-report`, ID `16093162949`, generated at `2026-12-07T18:51:16.481Z`.

The exact 143 symbols previously classified as stale Gate.io markets were rechecked. Candidate identity results: 143 inputs, 143 unique/unambiguous, zero rejected. No provider errors. All 143 Gate.io markets remained active with positive two-sided books.

## Results

- Gate.io: 143 markets; 41 timestamp-fresh/pass; 102 timestamp-stale/non-pass.
- KuCoin: 14 matching markets found; all 14 timestamp-fresh/pass.
- Combined: 157 venue market rows; 55 passing venue rows.
- 49 of 143 candidate symbols have at least one passing venue (41 Gate.io passes plus 8 KuCoin-only passes).
- 94 candidate symbols have no passing venue in this capture and remain blocked.
- The eight KuCoin-only candidates are BDX, DIN, HOLD, LINGO, MTV, SPA, STREAM, and SUKU.

## Gate.io stale timestamp profile

For the 102 still-stale Gate.io books, timestamp age ranged from 62.760 seconds to 98,390.644 seconds; median 239.485 seconds. 79 exceeded 120 seconds, 45 exceeded 5 minutes, 34 exceeded 15 minutes, and 15 exceeded one hour.

The unchanged 60-second threshold was enforced. The 41 refreshed Gate.io books and 14 KuCoin books passed only their venue-level preflight; this does not authorize pair activation. The 94 symbols without any venue pass remain blocked. No market was promoted or activated.

## Safety

Read-only public endpoints only. No Supabase/Production writes, migrations, deployment, merge, pair activation, Cron change, or order-engine modification.
