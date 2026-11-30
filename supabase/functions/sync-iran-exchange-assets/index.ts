import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { isSuperAdminRpcAuthorized } from "./authorization.ts";
import { isCronSecretAuthorized } from "./cron_authorization.ts";
import { selectScheduledExchanges } from "./scheduled_providers.ts";
import { mapWithConcurrency } from "./bounded_concurrency.ts";
import { upsertExchangeObservations } from "./postgrest_upsert.ts";
import { fetchAllBit24Markets } from "./bit24_adapter.ts";
import { fetchAllKifpoolCoins } from "./kifpool_pagination.ts";
import { fetchAllArzinjaMarkets } from "./arzinja_adapter.ts";
import { extractExchangeObservations } from "./provider_extraction.ts";

const EXCHANGES = [
  { id: "nobitex", url: "https://apiv2.nobitex.ir/v2/options", kind: "nobitex" },
  { id: "wallex", url: "https://api.wallex.ir/v1/markets", kind: "markets" },
  { id: "bitpin", url: "https://api.bitpin.ir/api/v1/mkt/markets/", kind: "markets" },
  { id: "ramzinex", url: "https://publicapi.ramzinex.com/exchange/api/v1.0/exchange/pairs", kind: "markets" },
  { id: "tabdeal", url: "https://api1.tabdeal.org/r/api/v1/exchangeInfo", kind: "tabdeal" },
  { id: "ompfinex", url: "https://api.ompfinex.com/v2/market", kind: "markets" },
  { id: "exir", url: "https://api.exir.io/v2/ticker/all", kind: "markets" },
  { id: "abantether", url: "https://api.abantether.ir/api/v2/manager/coins", kind: "coins" },
  { id: "bit24", url: "https://rest.bit24.cash/pro/capi/v2/markets", kind: "bit24" },
  { id: "balinex", url: "https://datafeed.balinex.com/api/datafeed", kind: "markets" },
  { id: "okex", url: "https://sapi.ok-ex.io/api/v1/spot/public/pairs", kind: "okex" },
  { id: "tetherland", url: "https://service.tetherland.com/api/v5", kind: "markets" },
  { id: "kifpool", url: "https://kifpool.me/api/graphql", kind: "kifpool" },
  { id: "raastin", url: "https://api.raastin.com/api/v1/market/symbols/", kind: "raastin" },
  { id: "sarrafex", url: "https://api.sarrafex.com/Exchanger/query/market", kind: "sarrafex" },
  { id: "phinix", url: "https://api.phinix.ir/v1/markets", kind: "phinix" },
  { id: "arzinja", url: "https://api-v2.arzinja.app/api/v1/market/all-market", kind: "arzinja" },
] as const;


Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  // Scheduler requests use a dedicated secret and are restricted to the three
  // providers whose legacy SQL ingestion must be retired in the paired draft.
  // All other invocations retain the existing super-admin RPC authorization.
  const cronAuthorized = isCronSecretAuthorized(
    req.headers.get("x-digiarz-cron-secret"),
    Deno.env.get("DIGIARZ_EXCHANGE_SYNC_CRON_SECRET") ?? "",
  );

  if (!cronAuthorized) {
    const auth = req.headers.get("Authorization") ?? "";
    if (!auth.startsWith("Bearer ")) {
      return Response.json({ error: "Authentication required" }, { status: 401 });
    }

    const adminCheck = await fetch(`${supabaseUrl}/rest/v1/rpc/is_current_user_super_admin`, {
      method: "POST",
      headers: { apikey: anonKey, Authorization: auth, "Content-Type": "application/json" },
      body: JSON.stringify({}),
    });
    let adminCheckBody: unknown = null;
    try {
      adminCheckBody = await adminCheck.json();
    } catch {
      // Invalid/empty RPC responses fail closed.
    }
    if (!isSuperAdminRpcAuthorized(adminCheck.ok, adminCheckBody)) {
      return Response.json({ error: "Super administrator access required" }, { status: 403 });
    }
  }

  const selectedExchanges = cronAuthorized
    ? selectScheduledExchanges(EXCHANGES)
    : EXCHANGES;
  const results: Record<string, unknown>[] = [];
  const providerConcurrency = 4;

  // Provider APIs are independent. Fetch in small bounded batches to avoid
  // serially accumulating 12–15s timeouts across all providers, while keeping
  // database upserts sequential to avoid a burst of writes on the Free project.
  // PostgREST writes should not create a burst against the Free project.
  for (let offset = 0; offset < selectedExchanges.length; offset += providerConcurrency) {
    const batch = selectedExchanges.slice(offset, offset + providerConcurrency);
    const fetched = await mapWithConcurrency(batch, providerConcurrency, async (ex) => {
      try {
        let payload: unknown;
        if (ex.kind === "bit24") {
          payload = await fetchAllBit24Markets({
            url: ex.url,
            apiKey: Deno.env.get("BIT24_API_KEY") ?? "",
            timeoutMs: 12000,
          });
        } else if (ex.kind === "kifpool") {
          payload = await fetchAllKifpoolCoins({
            url: ex.url,
            headers: {
              accept: "application/json",
              "content-type": "application/json",
              origin: "https://kifpool.me",
              referer: "https://kifpool.me/markets",
              "user-agent": "Mozilla/5.0 DigiArz-market-catalog/1.0",
            },
            body: {
              operationName: "headerCoins",
              variables: { search: "", offset: 0, limit: 2000 },
              extensions: {
                persistedQuery: {
                  version: 1,
                  sha256Hash: "bb149e99c1d2da2ca162085286128da78a9bd3936198e47e28028e20961f6f3c",
                },
              },
            },
            pageSize: 2000,
            timeoutMs: 12000,
          });
        } else if (ex.kind === "arzinja") {
          payload = await fetchAllArzinjaMarkets({ url: ex.url, timeoutMs: 12000 });
        } else {
          const response = await fetch(ex.url, {
            headers: { accept: "application/json", "user-agent": "DigiArz-market-catalog/1.0" },
            signal: AbortSignal.timeout(12000),
          });
          if (!response.ok) throw new Error(`HTTP ${response.status}`);
          payload = await response.json();
        }
        const rows = extractExchangeObservations(ex, payload);
        return { exchange: ex, rows };
      } catch (e) {
        return { exchange: ex, error: String(e).slice(0, 240) };
      }
    });

    for (const item of fetched) {
      if ("error" in item) {
        results.push({ exchange: item.exchange.id, status: "error", message: item.error });
        continue;
      }
      try {
        const persisted = await upsertExchangeObservations({
          supabaseUrl,
          serviceKey,
          rows: item.rows,
        });
        results.push({ exchange: item.exchange.id, status: "ok", observations: persisted });
      } catch (e) {
        results.push({ exchange: item.exchange.id, status: "error", message: String(e).slice(0, 240) });
      }
    }
  }

  return Response.json({
    success: results.some(x => x.status === "ok"),
    run_mode: cronAuthorized ? "scheduled_three_provider" : "super_admin_full_catalog",
    results,
    note: "Observations are staged only; no assets or demo trading pairs are automatically enabled.",
  });
});
