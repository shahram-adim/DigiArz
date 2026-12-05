\set ON_ERROR_STOP on
INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,display_symbol,is_enabled)
VALUES ('ffffffff-ffff-4fff-8fff-fffffffffff1','market-race-asset','RACEUSDT',true);
INSERT INTO public.canonical_provider_asset_mappings
  (mapping_id,provider_key,provider_asset_id,network_key,pair_id,status,source_reference,reviewed_at)
VALUES ('afffffff-ffff-4fff-8fff-fffffffffff1','coingecko','market-race-asset','',
  'ffffffff-ffff-4fff-8fff-fffffffffff1','verified','fixture:market-race-asset',clock_timestamp());
INSERT INTO public.canonical_market_quotes(mapping_id,pair_id,price,provider,provider_asset_id,observed_at)
VALUES ('afffffff-ffff-4fff-8fff-fffffffffff1','ffffffff-ffff-4fff-8fff-fffffffffff1',25,'coingecko','market-race-asset',clock_timestamp());
INSERT INTO public.canonical_demo_wallets(user_id,balance)
VALUES ('ffffffff-ffff-4fff-8fff-fffffffffff2',100);
