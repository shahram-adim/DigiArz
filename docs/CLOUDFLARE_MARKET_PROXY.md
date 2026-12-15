# DigiArz market-data Cloudflare Worker proxy

## Purpose
The browser currently invokes Supabase Edge Function `market-data` directly. When the device cannot reach `gfoaubfilhttnwjykaox.supabase.co` (for example, on a network where VPN is required), market data stops even though the deployed function and its Binance/Bybit/OKX server-side fallback remain active.

This Worker provides a same-origin-independent HTTPS relay on DigiArz's own Cloudflare zone. It forwards only `POST /market-data` to the fixed Supabase function URL. It does not call Binance from the device and does not bypass Supabase JWT verification.

## Deployment (not performed)
1. Create a Cloudflare Worker named `digiarz-market-proxy` on the existing Free plan.
2. Upload `worker.js`.
3. Add a DNS record/Worker custom domain for `market-api.digiarz-market.ir` using Cloudflare's Workers Domains setup.
4. Smoke-test OPTIONS and an authenticated POST from the deployed DigiArz origin.
5. Only after successful tests, set the frontend gateway URL to `https://market-api.digiarz-market.ir/market-data`.

No DNS, Worker, Supabase, Production, Cron, or order-engine changes are made by this repository commit.

## Security properties
- Fixed upstream host and path; no open proxy / SSRF parameter.
- Only POST and OPTIONS accepted; JSON body limited to 16 KiB.
- Only known DigiArz web origins are allowed by CORS.
- Requires the caller's existing Supabase Authorization bearer and publishable `apikey`; both are forwarded unchanged.
- Supabase Edge Function `verify_jwt` remains enabled. No service-role key or secret is stored in this Worker.
- No response caching; upstream status/body are preserved.
- This is a network-path workaround, not a guarantee against blocking of the DigiArz domain itself.

## Verification
Run `node --test tests/cloudflare-market-proxy.test.mjs`.
