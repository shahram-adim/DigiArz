\\set ON_ERROR_STOP on
-- Disposable-only canonical sell-side reservation race fixture.
INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,display_symbol,is_enabled)
VALUES ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee01','canonical-sell-race-asset','CSRAUSDT',true);
INSERT INTO public.canonical_provider_asset_mappings
  (mapping_id,provider_key,provider_asset_id,network_key,pair_id,status,source_reference,reviewed_at)
VALUES ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee02','coingecko','canonical-sell-race-asset','',
  'eeeeeeee-eeee-4eee-8eee-eeeeeeeeee01','verified','fixture:canonical-sell-race',clock_timestamp());
INSERT INTO public.canonical_market_quotes(mapping_id,pair_id,price,provider,provider_asset_id,observed_at)
VALUES ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee02','eeeeeeee-eeee-4eee-8eee-eeeeeeeeee01',
  10,'coingecko','canonical-sell-race-asset',clock_timestamp());
INSERT INTO public.canonical_demo_wallets(user_id,balance)
VALUES
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11',100),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee12',100),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee13',100),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee14',100);
INSERT INTO public.canonical_asset_balances(user_id,coingecko_id,balance)
VALUES
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee11','canonical-sell-race-asset',1),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee12','canonical-sell-race-asset',1),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee13','canonical-sell-race-asset',1),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee14','canonical-sell-race-asset',1);
