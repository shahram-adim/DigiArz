# Kifpool candidate identity coverage audit — 2026-12-07

## Scope and evidence

Read-only review of the CI artifact `kifpool-venue-preflight`, artifact ID `16087698995`, produced at `2026-12-07T18:02:57.230Z` on PR #82 head `aee9cf4851de3e4b60233f47243ba53cf21d0470`.

This audit evaluates candidate identity completeness separately from venue-market discovery. A venue symbol or CoinGecko ID is not a substitute for a verified chain + contract/mint identity. No candidate records, catalog rows, pairs, or Production data were modified.

## Captured venue results

- Candidate input: 727
- Unique/unambiguous candidate rows: 727
- Rejected ambiguous/invalid rows: 0
- Exact active USDT venue markets: 915
- Two-sided order books: 915
- Markets with known/fresh provider timestamps (<=60s): 766
- Markets with minimum/step rules known: 916
- Preflight passes: 766
- Provider errors: 0
- Gate.io: 645 market rows / 495 passes
- KuCoin: 271 market rows / 271 passes

The report contains 916 market rows in total (645 Gate.io + 271 KuCoin); one row did not satisfy the active-market/two-sided-book check, and 150 rows did not satisfy timestamp freshness. The 766 passes represent 526 distinct candidate identities in this capture, not 766 distinct assets.

## Candidate identity coverage

Review of the authoritative candidate input file used by the workflow (`assets/kifpool-candidates-2026-12-06.json`) shows. The repository also contains a mirrored copy at `scripts/data/kifpool-candidates-2026-12-06.json`; a set comparison on this PR head confirmed both files contain the same 727 identity rows (ordering only differs):

- 727 candidate rows total.
- 2 rows have both `chain` and `contract_address` populated, with source metadata: CATE on Solana and CATECOIN on BNB.
- 725 rows have neither chain nor contract/mint populated and therefore rely on the CoinGecko-ID fallback for this preflight.
- 1 candidate (CATE) has no CoinGecko ID, but does have its complete chain + mint identity.
- No candidate has only one of chain/contract populated.

Consequently, the chain+contract identity model is regression-tested and exercised by the two CATE/CATECOIN records, but it is not yet populated for the other 725 candidates. They must not be described as having verified on-chain identities based on this report.

## Required next data-quality work

1. Enrich candidates from source-backed official project/exchange token registries with chain/network and contract/mint address; retain exact source URL and verification date per record.
2. Keep non-EVM addresses case-sensitive; normalize EVM addresses only under chain-aware rules.
3. Quarantine conflicting symbol matches and multi-chain deployments until each deployment is independently identified.
4. Re-run offline identity validation and read-only venue preflight after enrichment.
5. Keep venue discovery separate from pair admission. Passing preflight does not create or enable a `demo_trading_pairs` row.

## Safety

Read-only public venue evidence and PR-branch documentation only. No Supabase access or writes, catalog changes, pair activation, migrations, deployment, merge, Cron changes, or order-engine changes. PR #82 remains Draft and unmerged.
