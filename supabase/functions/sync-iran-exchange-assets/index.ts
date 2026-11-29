import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { isSuperAdminRpcAuthorized } from "./authorization.ts";
import { parseRaastinMarket } from "./raastin_adapter.ts";
import { parseSarrafexMarket } from "./sarrafex_adapter.ts";
import { mapWithConcurrency } from "./bounded_concurrency.ts";

const KIFPOOL_BODY = {
  operationName: "headerCoins",
  variables: { search: "", offset: 0, limit: 2000 },
  extensions: {
    persistedQuery: {
      version: 1,
      sha256Hash: "bb149e99c1d2da2ca162085286128da78a9bd3936198e47e28028e20961f6f3c",
    },
  },
};

const EXCHANGES = [
  { id: "nobitex", url: "https://apiv2.nobitex.ir/v2/options", kind: "nobitex" },
  { id: "wallex", url: "https://api.wallex.ir/v1/markets", kind: "markets" },
  { id: "bitpin", url: "https://api.bitpin.ir/api/v1/mkt/markets/", kind: "markets" },
  { id: "ramzinex", url: "https://api.ramzinex.ir/exchange/api/v1.0/exchange/pairs", kind: "markets" },
  { id: "tabdeal", url: "https://api-web.tabdeal.org/r/plots/currencies/dynamic-info/", kind: "markets" },
  { id: "ompfinex", url: "https://api.ompfinex.com/v2/market", kind: "markets" },
  { id: "exir", url: "https://api.exir.io/v2/ticker/all", kind: "markets" },
  { id: "abantether", url: "https://api.abantether.ir/api/v2/manager/coins", kind: "coins" },
  { id: "bit24", url: "https://pro.bit24.cash/api/v3/markets", kind: "markets" },
  { id: "balinex", url: "https://datafeed.balinex.com/api/datafeed", kind: "markets" },
  { id: "okex", url: "https://azapi.ok-ex.io/api/v1/asset/otc", kind: "markets" },
  { id: "tetherland", url: "https://service.tetherland.com/api/v5", kind: "markets" },
  { id: "kifpool", url: "https://kifpool.me/api/graphql", kind: "kifpool" },
  { id: "raastin", url: "https://api.raastin.com/api/v1/market/symbols/", kind: "raastin" },
  { id: "sarrafex", url: "https://api.sarrafex.com/Exchanger/query/market", kind: "sarrafex" },
] as const;

const norm = (v: unknown): string | null => {
  if (typeof v !== "string" && typeof v !== "number") return null;
  const s = String(v).trim().toUpperCase();
  return /^[A-Z0-9]{2,20}$/.test(s) ? s : null;
};
const get = (o: Record<string, unknown>, keys: string[]) => {
  for (const k of keys) if (o[k] !== undefined && o[k] !== null) return o[k];
  return null;
};
function records(root: unknown): Record<string, unknown>[] {
  const out: Record<string, unknown>[] = [];
  const seen = new Set<object>();
  const walk = (v: unknown, depth: number) => {
    if (!v || typeof v !== "object" || depth > 7 || seen.has(v as object)) return;
    seen.add(v as object);
    if (Array.isArray(v)) {
      for (const x of v.slice(0, 10000)) walk(x, depth + 1);
      return;
    }
    const o = v as Record<string, unknown>;
    const keys = Object.keys(o);
    if (keys.some(k => ["symbol","market","pair","baseAsset","base_currency","baseCurrency","currency","coin"].includes(k)) || (keys.includes("name") && keys.includes("asset") && keys.includes("base_asset"))) out.push(o);
    for (const [k, x] of Object.entries(o)) {
      if (["message","description","html"].includes(k)) continue;
      walk(x, depth + 1);
    }
  };
  walk(root, 0);
  return out;
}
function extract(exchange: typeof EXCHANGES[number], payload: unknown) {
  const out = new Map<string, Record<string, unknown>>();
  for (const o of records(payload)) {
    const baseRaw = get(o, ["baseAsset","base_asset","baseCurrency","base_currency","base","currency","coin","asset","code"]);
    const quoteRaw = get(o, ["quoteAsset","quote_asset","quoteCurrency","quote_currency","quote"]);
    const marketRaw = get(o, ["symbol","market","pair","marketSymbol","market_symbol","name"]);
    let base = norm(baseRaw);
    let quote = norm(quoteRaw);
    let market = typeof marketRaw === "string" ? marketRaw.trim().toUpperCase().replace(/[\s_]/g, "") : null;
    const raastin = exchange.kind === "raastin" ? parseRaastinMarket(o) : null;
    const sarrafex = exchange.kind === "sarrafex" ? parseSarrafexMarket(o) : null;
    if (exchange.kind === "sarrafex") {
      base = sarrafex?.base_symbol ?? null;
      quote = sarrafex?.quote_symbol ?? null;
      market = sarrafex?.market_symbol ?? null;
    }
    if (exchange.kind === "raastin") {
      // Raastin schema: name=market symbol, asset=traded/base asset, base_asset=quote.
      base = raastin?.base_symbol ?? null;
      quote = raastin?.quote_symbol ?? null;
      market = raastin?.market_symbol ?? null;
    }
    if (exchange.kind === "nobitex" || exchange.kind === "coins") {
      if (!base) base = norm(get(o, ["code","symbol","currency","coin"]));
      market = base ?? market;
    }
    if (exchange.kind === "kifpool") {
      const rawSymbol = get(o, ["symbol"]);
      const symbol = typeof rawSymbol === "string" ? rawSymbol.trim().toUpperCase() : "";
      if (/^[A-Z][A-Z0-9]{0,19}$/.test(symbol)) {
        base = symbol;
        market = symbol;
      } else {
        base = null;
        market = null;
      }
      quote = "IRT";
    }
    if (!base && market) {
      const m = market.replace(/[-_/]/g, "");
      const q = ["IRT","IRR","USDT","USDC","BTC","ETH"].find(x => m.endsWith(x) && m.length > x.length);
      if (q) { base = norm(m.slice(0, -q.length)); quote = q; }
    }
    if (!base || !market || market.length > 40) continue;
    const validMarket = exchange.kind === "kifpool"
      ? /^[A-Z][A-Z0-9_-]{0,39}$/.test(market)
      : /^[A-Z0-9_-]{2,40}$/.test(market);
    if (!validMarket) continue;
    const activeRaw = get(o, ["is_active","active","enabled","isEnabled","enable","tradable","status","state"]);
    const inactive = activeRaw === false || activeRaw === 0 || ["inactive","disabled","delisted","closed","false"].includes(String(activeRaw).toLowerCase());
    const name = exchange.kind === "raastin" ? null : exchange.kind === "sarrafex" ? sarrafex?.asset_name ?? null : get(o, ["name","title","fullName","full_name"]);
    const isActive = exchange.kind === "raastin" ? raastin?.is_active === true : exchange.kind === "sarrafex" ? sarrafex?.is_active === true : !inactive;
    out.set(market, {
      exchange: exchange.id, market_symbol: market, base_symbol: base,
      quote_symbol: quote, asset_name: typeof name === "string" ? name.slice(0,120) : null,
      source_url: exchange.url, source_payload: o, is_active: isActive,
    });
  }
  return [...out.values()];
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.startsWith("Bearer ")) return Response.json({ error: "Authentication required" }, { status: 401 });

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

  const results: Record<string, unknown>[] = [];
  const providerConcurrency = 4;

  // Provider APIs are independent. Fetch in small bounded batches to avoid
  // serially accumulating 12–15s timeouts across all providers, while keeping
  // database upserts sequential to avoid a burst of writes on the Free project.
  for (let offset = 0; offset < EXCHANGES.length; offset += providerConcurrency) {
    const batch = EXCHANGES.slice(offset, offset + providerConcurrency);
    const fetched = await mapWithConcurrency(batch, providerConcurrency, async (ex) => {
      try {
        const response = ex.kind === "kifpool"
          ? await fetch(ex.url, {
              method: "POST",
              headers: {
                accept: "application/json",
                "content-type": "application/json",
                origin: "https://kifpool.me",
                referer: "https://kifpool.me/markets",
                "user-agent": "Mozilla/5.0 DigiArz-market-catalog/1.0",
              },
              body: JSON.stringify(KIFPOOL_BODY),
              signal: AbortSignal.timeout(15000),
            })
          : await fetch(ex.url, {
              headers: { accept: "application/json", "user-agent": "DigiArz-market-catalog/1.0" },
              signal: AbortSignal.timeout(12000),
            });
        if (!response.ok) throw new Error(`HTTP ${response.status}`);
        const payload = await response.json();
        if (ex.kind === "kifpool" && (!payload?.data?.coinList?.coins || payload?.errors?.length)) {
          throw new Error("Kifpool persisted GraphQL market query failed");
        }
        const rows = extract(ex, payload);
        if (ex.kind === "kifpool" && rows.length < 100) {
          throw new Error(`Kifpool returned an unexpectedly small catalog: ${rows.length}`);
        }
        return { exchange: ex, rows };
      } catch (e) {
        return { exchange: ex, error: String(e).slice(0, 240) };
      }
    });

    // Keep writes serialized: provider fetches benefit from bounded parallelism,
    // but PostgREST writes should not create a burst against the Free database.
    for (const item of fetched) {
      if ("error" in item) {
        results.push({ exchange: item.exchange.id, status: "error", message: item.error });
        continue;
      }
      try {
        if (item.rows.length) {
          const write = await fetch(`${supabaseUrl}/rest/v1/exchange_asset_observations?on_conflict=exchange,market_symbol`, {
            method: "POST",
            headers: { apikey: serviceKey, Authorization: `Bearer ${serviceKey}`, "Content-Type": "application/json", Prefer: "resolution=merge-duplicates,return=minimal" },
            body: JSON.stringify(item.rows.map(row => ({ ...row, last_seen_at: new Date().toISOString() }))),
          });
          if (!write.ok) throw new Error(`Database write failed: ${write.status} ${(await write.text()).slice(0, 180)}`);
        }
        results.push({ exchange: item.exchange.id, status: "ok", observations: item.rows.length });
      } catch (e) {
        results.push({ exchange: item.exchange.id, status: "error", message: String(e).slice(0, 240) });
      }
    }
  }

  return Response.json({ success: results.some(x => x.status === "ok"), results, note: "Observations are staged only; no assets or demo trading pairs are automatically enabled." });
});