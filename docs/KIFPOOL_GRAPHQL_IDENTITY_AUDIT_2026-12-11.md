# Kifpool GraphQL identity-field audit — 2026-12-11

## Scope and safety
Read-only source audit of the existing Kifpool catalog request and ingestion path. No request was sent to Kifpool, no live credentials were used, and no database, Supabase, Cron, order-engine, or production state was changed.

## Verified request contract in repository source
The existing Edge Function `supabase/functions/sync-iran-exchange-assets/index.ts` defines:
- URL: `https://kifpool.me/api/graphql`
- HTTP method: `POST`
- operationName: `headerCoins`
- variables: `search: ""`, `offset: 0`, `limit: 2000`
- persisted query version: `1`
- persisted query SHA-256: `bb149e99c1d2da2ca162085286128da78a9bd3936198e47e28028e20961f6f3c`
- expected response collection: `data.coinList.coins`

These values are repository-source facts; the opaque persisted-query hash does not disclose the GraphQL selection set.

## Fields actually consumed by the current ingestion code
For Kifpool rows, the current parser:
- reads `symbol` and uses it as both `base_symbol` and `market_symbol`;
- reads `name` / `title` for display;
- stores the entire row as `source_payload`;
- assigns quote symbol `IRT`;
- does not extract or validate a canonical chain/network identifier;
- does not extract or validate a contract address / mint;
- does not prove that the symbol maps to one unique on-chain asset;
- does not prove a venue instrument identifier or executable market rules.

The historical matching migrations use `source_payload.nameId` as a CoinGecko-ID-like key and apply exact-ID/name/symbol checks. This is catalog matching evidence only, not chain/contract proof.

## Historical snapshot recorded in repository
`docs/KIFPOOL_SYNC_FINAL_STATUS_2026-11-15.md` records 1,268 observations: 1,117 matched, 19 ambiguous, 90 pending, and 42 unmatched. It also records that the 90 pending rows lacked a matching local CoinGecko ID. These are historical counts, not a current live snapshot.

## Decision
No Kifpool row can be promoted to a chain-verified, tradable asset solely from the currently documented ingestion fields. Keep unresolved rows pending/ambiguous/unmatched. Do not infer chain or contract from ticker, display name, or `nameId`.

## Evidence required to advance
1. Obtain the actual GraphQL selection set or a first-party schema/response fixture that exposes the complete row fields.
2. Identify a stable provider asset identifier and determine whether it is only a catalog ID or an on-chain identity.
3. For tokenized assets, independently verify network plus contract/mint against the issuer's official source or authoritative chain registry.
4. Obtain the venue's exact instrument identifier and official trading rules separately.
5. Add fixtures for missing, malformed, conflicting, and duplicate identity fields before any ingestion change is considered.

## Next safe step
Acquire a first-party GraphQL schema/response sample through Kifpool's published developer channel. Until then, keep this as a source-code audit only; no endpoint schema or hidden fields are guessed.
