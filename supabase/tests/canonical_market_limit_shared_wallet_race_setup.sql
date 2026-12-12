\set ON_ERROR_STOP on
-- Isolated two-owner fixture: each owner has exactly 25 USDT available.
-- Market buy reserves 20.2 USDT (the current 1% provisional buffer); Limit buy reserves 6.
-- Either order fits alone, but both cannot fit together.
INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,display_symbol,is_enabled)
VALUES ('ffffffff-ffff-4fff-8fff-fffffffffff1','market-limit-race-asset','MLRUSDT',true);
INSERT INTO public.canonical_provider_asset_mappings
  (mapping_id,provider_key,provider_asset_id,network_key,pair_id,status,source_reference,reviewed_at)
VALUES ('afffffff-ffff-4fff-8fff-fffffffffff1','coingecko','market-limit-race-asset','',
  'ffffffff-ffff-4fff-8fff-fffffffffff1','verified','fixture:market-limit-race-asset',clock_timestamp());
INSERT INTO public.canonical_market_quotes(mapping_id,pair_id,price,provider,provider_asset_id,observed_at)
VALUES ('afffffff-ffff-4fff-8fff-fffffffffff1','ffffffff-ffff-4fff-8fff-fffffffffff1',
  25,'coingecko','market-limit-race-asset',clock_timestamp());
INSERT INTO public.canonical_demo_wallets(user_id,balance)
VALUES
 ('ffffffff-ffff-4fff-8fff-fffffffffff2',25),
 ('ffffffff-ffff-4fff-8fff-fffffffffff4',25);
