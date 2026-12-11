\set ON_ERROR_STOP on
INSERT INTO public.canonical_demo_pairs(pair_id,base_coingecko_id,quote_asset,display_symbol)
VALUES ('11111111-1111-4111-8111-111111111111','asset-alpha','USDT','ALPHA/USDT')
ON CONFLICT (pair_id) DO NOTHING;

INSERT INTO public.canonical_demo_orders(
  id,user_id,pair_id,base_coingecko_id,side,order_type,amount,
  remaining_amount,status,idempotency_key
) VALUES (
  '88888888-8888-4888-8888-888888888881',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  '11111111-1111-4111-8111-111111111111',
  'asset-alpha','buy','market',1,1,'pending',
  '88888888-8888-4888-8888-888888888882'
);
INSERT INTO public.canonical_order_outbox(order_id,user_id,event_key)
VALUES (
  '88888888-8888-4888-8888-888888888881',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  'canonical-market-order:two-session-race'
);
