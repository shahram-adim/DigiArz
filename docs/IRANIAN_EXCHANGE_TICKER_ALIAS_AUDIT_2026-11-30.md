# Verified Iranian-exchange ticker aliases — 2026-11-30

## Read-only Production findings

- `crypto_assets` already contains canonical Electroneum as `coingecko_id=electroneum, symbol=ETN, name=Electroneum`.
- Kifpool observation `ETNM/IRT` is named Electroneum and its payload `nameId=electroneum`. This is a source ticker alias, not a second asset. CoinGecko's current Electroneum page identifies the canonical ticker as ETN and API ID as electroneum. [CoinGecko Electroneum](https://www.coingecko.com/en/coins/electroneum)
- Production contains two distinct canonical assets with the displayed ticker `GAINS`: `coingecko_id=gains` and `coingecko_id=gains-network`. They are not interchangeable.
- `gains-network` is the Gains Network asset; CoinGecko's current page reports the Gains Network → Gains (GAINS) rebrand and uses API ID `gains-network`. [CoinGecko Gains](https://www.coingecko.com/en/coins/gains-2)
- AbanTether and Kifpool both report old market ticker `GNS` with source name `Gains Network`. Kifpool additionally reports `nameId=gains-network-gns`. These two independent source observations support mapping the old ticker to canonical `gains-network` by source + exact identity evidence, not by ticker alone.
- OMPFinex also has GNS markets but its observation has no asset name. It remains deliberately unlinked until it carries stronger identity evidence.

## Draft implementation

- `supabase/drafts/2026-11-30_verified_exchange_ticker_aliases_gns_etnm.sql` is a draft copy of the read-only current Production matcher with narrowly scoped aliases:
  - Kifpool `ETNM` → `electroneum` only when source `nameId` and exact name agree.
  - AbanTether/Kifpool `GNS` → `gains-network` only when exact source identity/name evidence agrees.
- The matching path explicitly selects `coingecko_id=gains-network` rather than the unrelated `coingecko_id=gains` record with the same ticker.
- No `crypto_assets` row is inserted; both canonical assets already exist. This change only resolves source observations to existing canonical identities.
- No Production writes, migrations, function replacement, cron changes, syncs or deployments were performed. Draft application requires owner approval.


## Arzinja slug identity resolution
- Snapshot زندهٔ P2P شامل ۲۳ بازار فعال و ۲۳ base asset بود؛ تمام آن‌ها در کاتالوگ Production از قبل وجود داشتند.
- هفده slug مستقیماً با CoinGecko ID برابرند؛ شش مورد نیازمند alias صریح هستند: avalanche→avalanche-2 (AVAX), binance-coin→binancecoin (BNB), near-protocol→near (NEAR), pe-pe→pepe (PEPE), pol→polygon-ecosystem-token (POL), shiba→shiba-inu (SHIB).
- Draft matcher اکنون Arzinja را بر اساس source_payload[market_symbol].baseAssetSlug و نماد پایهٔ مورد انتظار به CoinGecko ID دقیق متصل می‌کند؛ ordinary ticker matching برای observationهای Arzinja که slug معتبر دارند کنار گذاشته می‌شود.
- Draft auto-list exception فقط وقتی مجاز است که ID مستقیماً با slug یا alias مشخص منطبق باشد؛ قفل duplicate-ticker در curated listings و قفل demo-pair collision همچنان فعال می‌مانند.
