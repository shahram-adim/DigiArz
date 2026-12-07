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

1. The 12 one-character candidates now pass the generic symbol-length check only when a canonical CoinGecko ID is supplied; this is validation of input identity, not proof of the token/venue instrument mapping. Keep that mapping subject to normal venue and canonical identity checks.
2. Keep CATE/CATECOIN blocked until authoritative metadata resolves why one canonical ID is paired with two base symbols. Do not select either representation by guesswork.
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

## Rejected-identity triage detail

The latest artifact's 14 rejects are enumerated below so they can be reconciled against authoritative venue/project metadata without guessing or silently rewriting symbols:

| Candidate base symbol | Candidate CoinGecko ID | Disposition |
|---|---|---|
| A | vaulta | Held: one-character symbol validation |
| B | build-on | Held: one-character symbol validation |
| C | chainbase | Held: one-character symbol validation |
| F | synfutures | Held: one-character symbol validation |
| G | g-token | Held: one-character symbol validation |
| H | humanity | Held: one-character symbol validation |
| M | memecore | Held: one-character symbol validation |
| O | o1-exchange | Held: one-character symbol validation |
| Q | quack-ai | Held: one-character symbol validation |
| S | sonic-3 | Held: one-character symbol validation |
| T | threshold-network-token | Held: one-character symbol validation |
| W | wormhole | Held: one-character symbol validation |
| CATE | catecoin | Held: conflicts with CATECOIN representation |
| CATECOIN | catecoin | Held: conflicts with CATE representation |

No symbol was normalized, no alias was selected, and none of these candidates was admitted to a tradability list. A one-character ticker may be legitimate; it must be confirmed from an authoritative project or venue record and then supported by explicit canonical-identity tests before any validation policy is changed.

## Latest post-fix capture on commit `10184ebc5e37fc7c2857ad693c10bb33f00501c8`

Generated at `2026-12-07T17:34:29.796Z` by successful exact-decimal workflow run `47879948529` (31/31 steps successful). The one-character canonical-ticker validation fix is reflected in this capture.

| Check | Latest result |
|---|---:|
| Candidate rows supplied | 727 |
| Unique, unambiguous canonical candidates | 725 |
| Rejected ambiguous identities | 2 |
| Exact active USDT venue markets | 913 |
| Positive two-sided order books | 913 |
| Fresh provider timestamps (<= 60 seconds) | 769 |
| Known minimum/order rules | 914 |
| Preflight passes | 769 |
| Provider errors | 0 |

The previously rejected 12 one-character candidates are no longer rejected by the generic symbol-length validator; canonical candidate identity is still required. The only remaining rejects are CATE and CATECOIN, both mapping to `catecoin` while venue rows expose conflicting base symbols. No alias was guessed. The new `A/USDT` canonical-identity regression is covered by the passing workflow.

The passing count increased from 741 to 769 in this capture. Freshness remains snapshot-dependent: 144 of 913 two-sided books did not meet the <=60-second timestamp requirement. A preflight pass is not proof of continuous liquidity, depth for arbitrary order sizes, region/account eligibility, fee parity, or authorization to activate a pair.

All four workflows on the PR head completed successfully: exact-decimal tests (run `47879948529`), offline Kifpool audit tests (`47879948484`), offline venue simulator tests (`47879948477`), and reservation lifecycle tests (`47879948599`). PR #82 remains open, Draft, and unmerged.


## Disposition correction after canonical one-character validation fix

The earlier 14-row rejection list is historical and is superseded by the post-fix capture on `10184ebc5e37fc7c2857ad693c10bb33f00501c8`. The 12 single-character candidates (A, B, C, F, G, H, M, O, Q, S, T, W) are no longer rejected solely for symbol length when their canonical CoinGecko IDs are present. This does not independently verify each exchange's instrument mapping.

The only candidate-index rejects in the post-fix capture are:
- `catecoin` with base symbol `CATE`
- `catecoin` with base symbol `CATECOIN`

Both remain quarantined because the source candidate file assigns one canonical ID to two different base symbols. No authoritative venue/project evidence in the current candidate record chooses between them. The fail-closed behavior and regression test are retained. The next safe step is to enrich the candidate source with separately verified canonical symbol evidence (including source URL and retrieval date) before changing either representation; do not relax the collision check.

This is a documentation-only correction to the historical triage; it does not change candidate data, trading eligibility, Supabase, or Production.


## External identity evidence: CATE is not the same asset as CATECOIN

A source review on 2026-12-07 found that the two symbols represent distinct assets, not merely two ticker spellings for one canonical token:

- CoinGecko's `catecoin` entry identifies the legacy BNB Chain CateCoin, ticker CATE, contract `0xe4fae3faa8300810c835970b9187c268f55d998f`. CoinDesk's separate CATECOIN page records the same BNB token and explains that CATECOIN is used as an alternative ticker for clarity. Sources: https://www.coingecko.com/en/coins/catecoin and https://www.coindesk.com/price/catecoin
- A different Solana token also uses ticker CATE, with mint `Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump`. KuCoin's official Alpha listing announcement identifies CATE/USDT on Solana and publishes this mint. Source: https://www.kucoin.com/announcement/in-kucoin-alpha-new-listed-token-catecoin-cate
- Current market-index evidence also distinguishes Gate's CATE and CATECOIN instruments; the ticker alone is not a canonical identity. Source: https://www.coindesk.com/price/cate

**Decision:** the existing candidate rows are not safe to auto-collapse to one CoinGecko ID. The current fail-closed rejection remains correct. The legacy BNB asset can be mapped to CoinGecko `catecoin` only after the venue's exact market instrument/contract mapping is confirmed. The Solana CATE cannot be assigned CoinGecko ID `catecoin`; it needs a separate canonical identity source (for example, provider + chain + mint) because CoinGecko's listed `catecoin` is the different BNB token. Do not invent a CoinGecko ID or alias. No candidate file, catalog row, pair, or Production data was changed.

A targeted regression test now pins this exact two-row collision and asserts both records remain rejected until the candidate identity model can represent chain/contract-qualified assets.


## Follow-up implementation: chain + contract-qualified candidate identity

On 2026-12-07, the isolated preflight candidate index was extended to accept both `chain` and `contract_address` together as a canonical identity key. CoinGecko ID remains descriptive metadata and is used as the legacy identity fallback only when neither chain nor contract is supplied. Supplying only one of the chain/contract fields is rejected. EVM hexadecimal addresses are normalized case-insensitively; non-EVM addresses (including Solana base58 mints) retain case because their representation is case-sensitive.

Regression coverage now verifies:
- Two different contracts on Solana and BNB may share a CoinGecko metadata ID without being collapsed, provided their chain-qualified contract identities differ.
- An incomplete chain/contract pair is rejected.
- The original CATE/CATECOIN collision remains rejected when only the erroneous shared CoinGecko ID is supplied.

**Important remaining limitation:** the current candidate export has not yet been enriched with verified chain and contract fields. These tests establish the identity model's behavior, not the correctness of venue-to-contract mappings for every candidate. Until each candidate's chain, contract/mint, and exact venue instrument are independently sourced and reconciled, ambiguous rows stay quarantined. No catalog IDs, pairs, or Production data were changed.

Latest code head for this follow-up: `ecf59bd29bb65461819d51bad9158e1bcdbf7635`. At the time of this audit update, three associated workflows have completed successfully; the exact-decimal workflow is still running. This note does not represent a full green CI result.

## Final read-only capture and CI result on candidate-identity fix

The candidate identity follow-up was committed on `7332d312d5bb6fff2857bd9ee1ed8a70fcbe70be`. It also permits a chain+contract-qualified candidate when CoinGecko ID is absent; the dedicated regression test confirms this path is accepted. The full exact-decimal workflow and all three companion workflows completed successfully on this commit.

Exact-decimal run: `47884347114` — success. Companion runs: offline Kifpool audit `47884347017`, offline venue simulator `47884347016`, and reservation lifecycle `47884347094` — all success. The exact-decimal job completed its two-session Stop-Limit trigger/cancel races, captured Production-function regressions, isolated Stop-Limit and TP-SL lifecycles, atomic Toman history concurrency, disposable SQL reservation-ledger races, and the final read-only venue preflight. No failures were reported.

Artifact `16089316083` (`kifpool-venue-preflight`) was generated at `2026-12-07T17:56:44.746Z`:

| Check | Result |
|---|---:|
| Candidate input | 727 |
| Unique, unambiguous candidates | 725 |
| Rejected ambiguous identities | 2 |
| Exact active USDT markets | 913 |
| Two-sided order books | 913 |
| Fresh provider timestamps (<=60 seconds) | 771 |
| Known minimum/order rules | 914 |
| Preflight passes | 771 |
| Provider errors | 0 |

Venue breakdown: Gate.io 643 market rows, with 500 passing; KuCoin 271 rows, with all 271 passing. Across the 914 market rows, 142 failed only the provider timestamp freshness check; one row failed active-market, two-sided-book, and freshness checks. These are venue-market rows, not unique assets. The pass count is 532 distinct base symbols represented by at least one passing row; venue overlap means this is not a count of approved canonical assets.

The two rejected candidate rows remain CATE and CATECOIN, both tied to the same legacy `catecoin` metadata ID. They remain quarantined pending source-backed chain/contract/venue reconciliation. Although the code now supports chain+contract identity without CoinGecko metadata, the candidate export itself still does not contain verified chain/contract enrichment for the full input set.

The capture is a point-in-time, public-endpoint, read-only screening result. It does not establish continuous liquidity, arbitrary-size executable depth, account/region eligibility, fee parity, or authorization to activate demo pairs. No Supabase, pair, order-engine, or Production data was changed. PR #82 remains open, Draft, and unmerged.
## Candidate identity reconciliation: CATE / CATECOIN

On 2026-12-07 the two previously quarantined rows were enriched in both candidate input copies with separate chain-qualified identities and source metadata:

- `CATE`: Solana mint `Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump`, supported by the KuCoin Alpha listing announcement: https://www.kucoin.com/announcement/in-kucoin-alpha-new-listed-token-catecoin-cate. The erroneous shared CoinGecko ID was removed from this Solana candidate.
- `CATECOIN`: BNB contract `0xe4fae3faa8300810c835970b9187c268f55d998f`, retained with CoinGecko metadata ID `catecoin`: https://www.coingecko.com/en/coins/catecoin.

Both rows now carry `identity_source_url` and `identity_verified_at`. The source-backed identity regression test asserts that these two different chain/contract identities are accepted as two candidates, while the existing collision/quarantine test remains in place for records that still provide only the same CoinGecko ID.

Scope: this resolves the candidate canonical-identity collision only. It does not claim that every venue's ticker maps to the stated contract, does not certify continuous liquidity or executable depth, and does not activate either asset or any trading pair. The read-only venue preflight and all offline CI workflows were triggered again from the updated PR branch; final counts are pending their run artifacts. No Supabase or Production changes were made.