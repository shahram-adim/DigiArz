# Kifpool Gate.io stale-book reclassification — 2026-12-07 18:46 UTC

## Scope and evidence

Read-only public Gate.io and KuCoin market/order-book capture from GitHub Actions run 47894163966 on head `fe689637c70d316d351a5907c50b96199b51db8a`. Artifact: `kifpool-venue-preflight`, ID `16092218965`, generated at `2026-12-07T18:46:29.866Z`.

No Production/Supabase writes, migrations, deployment, merge, pair activation, Cron change, or order-engine change.

## Reconciled counts

- Candidate inputs: 727; unique unambiguous: 727; rejected: 0.
- Market rows: 916, including one inactive ACE row.
- Exact active USDT markets: 915; two-sided books: 915.
- Timestamp-known books fresh within the unchanged 60-second threshold: 772.
- Preflight passes: 772; provider errors: none.
- Gate.io: 645 rows; 501 fresh/pass; 143 active markets with two-sided books but stale provider timestamps; 1 ACE market inactive and without a qualifying two-sided book.
- KuCoin: 271 rows; 271 fresh/pass; no non-fresh rows.

This updates the earlier 18:43 UTC snapshot: the count is now 143 stale Gate.io markets, not 145. The 144 Gate.io non-passes consist of 143 timestamp-stale active books plus the distinct inactive ACE exception. Do not describe ACE as stale.

## Stale timestamp distribution

For the 143 active Gate.io books failing the 60-second policy, quote ages ranged from 60.024 seconds to 98,099.46 seconds; median 169.444 seconds. 89 exceeded 120 seconds, 42 exceeded 5 minutes, 31 exceeded 15 minutes, and 16 exceeded one hour.

The 60-second policy was not relaxed. These markets remain preflight failures; no pair was promoted or activated. A fresh independent capture of this exact 143-symbol subset is still required before deciding whether each timestamp refreshes or remains stale.

## Decision

Keep all 143 markets blocked from preflight approval pending targeted repeat capture. Keep ACE separately classified as inactive/no-book. No operational or Production change was made.
