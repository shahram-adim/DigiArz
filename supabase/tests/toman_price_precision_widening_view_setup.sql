-- Disposable fixture: this view depends on the numeric columns being widened.
CREATE VIEW public.market_toman_performance WITH (security_invoker=true) AS
SELECT exchange,asset_symbol,price_toman,bid_toman,ask_toman,
       high_24h_toman,low_24h_toman
FROM public.market_toman_prices;
ALTER VIEW public.market_toman_performance OWNER TO postgres;
GRANT ALL ON public.market_toman_performance TO anon,authenticated,service_role;
