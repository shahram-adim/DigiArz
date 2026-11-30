import { parseRaastinMarket } from "./raastin_adapter.ts";
import { parseSarrafexMarket } from "./sarrafex_adapter.ts";
import { parseOkexSpotPair } from "./okex_adapter.ts";
import { parsePhinixMarket } from "./phinix_adapter.ts";
import { extractArzinjaMarkets, parseArzinjaMarket } from "./arzinja_adapter.ts";
import { parseTabdealMarket, extractTabdealMarkets } from "./tabdeal_adapter.ts";
import { parseBit24Market } from "./bit24_adapter.ts";
import type { KifpoolGraphqlPayload } from "./kifpool_pagination.ts";
import type { ExchangeObservation } from "./postgrest_upsert.ts";

export type ExchangeConfig = { id: string; url: string; kind: "nobitex" | "markets" | "coins" | "tabdeal" | "bit24" | "kifpool" | "raastin" | "sarrafex" | "okex" | "phinix" | "arzinja" };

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
export function extractExchangeObservations(exchange: ExchangeConfig, payload: unknown): ExchangeObservation[] {
  // Kifpool headerCoins is a catalog, not a market feed. Persist catalog-only
  // observations with no quote and is_active=false; never synthesize pairs.
  if (exchange.kind === "kifpool") {
    const root = payload as KifpoolGraphqlPayload;
    const coins = root?.data?.coinList?.coins;
    if (!Array.isArray(coins)) throw new Error("Kifpool catalog payload is malformed");
    const seen = new Set<string>();
    const rows: ExchangeObservation[] = [];
    for (const value of coins) {
      if (!value || typeof value !== "object" || Array.isArray(value)) throw new Error("Kifpool catalog contains malformed coin row");
      const coin = value as Record<string, unknown>;
      const base = typeof coin.symbol === "string" ? coin.symbol.trim().toUpperCase() : "";
      if (!/^[A-Z0-9][A-Z0-9()_.-]{0,39}$/.test(base)) throw new Error("Kifpool catalog contains invalid coin symbol");
      if (seen.has(base)) throw new Error("Kifpool catalog contains duplicate symbol " + base);
      seen.add(base);
      const name = typeof coin.name === "string" && coin.name.trim() ? coin.name.trim().slice(0, 120)
        : typeof coin.title === "string" && coin.title.trim() ? coin.title.trim().slice(0, 120) : null;
      rows.push({
        exchange: exchange.id, market_symbol: base, base_symbol: base, quote_symbol: null,
        asset_name: name, source_url: exchange.url, source_payload: coin, is_active: false,
      });
    }
    return rows;
  }

  const out = new Map<string, ExchangeObservation>();
  const conflictedMarkets = new Set<string>();
  const sourceRecords = exchange.kind === "tabdeal" ? extractTabdealMarkets(payload) : exchange.kind === "arzinja" ? extractArzinjaMarkets(payload) : Array.isArray(payload) && exchange.kind === "bit24" ? payload as Record<string, unknown>[] : records(payload);
  for (const source of sourceRecords) {
    const bit24 = exchange.kind === "bit24" ? parseBit24Market(source) : null;
    const tabdeal = exchange.kind === "tabdeal" ? parseTabdealMarket(source) : null;
    // Provider-specific adapters normalize their payload before the shared
    // identity/status pipeline. Keep the original row separately for audit.
    const o = (bit24 ?? tabdeal ?? source) as Record<string, unknown>;
    const baseRaw = get(o, ["baseAsset","base_asset","baseCurrency","base_currency","base_symbol","base","currency","coin","asset","code"]);
    const quoteRaw = get(o, ["quoteAsset","quote_asset","quoteCurrency","quote_currency","quote_symbol","quote"]);
    const marketRaw = get(o, ["symbol","market","pair","marketSymbol","market_symbol","name"]);
    let base = norm(baseRaw);
    let quote = norm(quoteRaw);
    let market = typeof marketRaw === "string" ? marketRaw.trim().toUpperCase().replace(/[\s_]/g, "") : null;
    const raastin = exchange.kind === "raastin" ? parseRaastinMarket(source) : null;
    const sarrafex = exchange.kind === "sarrafex" ? parseSarrafexMarket(source) : null;
    const okex = exchange.kind === "okex" ? parseOkexSpotPair(source) : null;
    const phinix = exchange.kind === "phinix" ? parsePhinixMarket(source) : null;
    const arzinja = exchange.kind === "arzinja" ? parseArzinjaMarket(source) : null;
    if (exchange.kind === "arzinja") {
      if (!arzinja) throw new Error("Arzinja returned a malformed P2P market row; refusing partial catalog");
      base = arzinja.base_symbol;
      quote = arzinja.quote_symbol;
      market = arzinja.market_symbol;
    }
    if (exchange.kind === "phinix") {
      if (!phinix) continue;
      base = phinix.base_symbol;
      quote = phinix.quote_symbol;
      market = phinix.market_symbol;
    }
    if (exchange.kind === "sarrafex") {
      base = sarrafex?.base_symbol ?? null;
      quote = sarrafex?.quote_symbol ?? null;
      market = sarrafex?.market_symbol ?? null;
    }
    if (exchange.kind === "okex") {
      base = okex?.base_symbol ?? null;
      quote = okex?.quote_symbol ?? null;
      market = okex?.market_symbol ?? null;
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
    if (!base && market) {
      const m = market.replace(/[-_/]/g, "");
      const q = ["IRT","IRR","USDT","USDC","BTC","ETH"].find(x => m.endsWith(x) && m.length > x.length);
      if (q) { base = norm(m.slice(0, -q.length)); quote = q; }
    }
    if (!base || !market || market.length > 40) continue;
    const validMarket = /^[A-Z0-9_-]{2,40}$/.test(market);
    if (!validMarket) continue;
    const activeRaw = get(o, ["is_active","active","enabled","isEnabled","enable","tradable","status","state"]);
    // Unknown provider status is not evidence that a market is tradable.
    // Only explicit affirmative values may enter the active matching path.
    const isExplicitlyActive = activeRaw === true || activeRaw === 1 ||
      (typeof activeRaw === "string" && ["1","true","active","enabled","listed","trading","tradable","online"].includes(activeRaw.trim().toLowerCase()));
    const name = exchange.kind === "raastin" || exchange.kind === "okex" ? null : exchange.kind === "sarrafex" ? sarrafex?.asset_name ?? null : exchange.kind === "phinix" ? phinix?.asset_name ?? null : exchange.kind === "arzinja" ? arzinja?.asset_name ?? null : get(o, ["asset_name","name","title","fullName","full_name"]);
    const isActive = exchange.kind === "raastin" ? raastin?.is_active === true : exchange.kind === "sarrafex" ? sarrafex?.is_active === true : exchange.kind === "okex" ? okex?.is_active === true : exchange.kind === "phinix" ? phinix?.is_active === true : exchange.kind === "arzinja" ? arzinja?.is_active === true : isExplicitlyActive;
    if (conflictedMarkets.has(market)) continue;
    const existing = out.get(market);
    if (existing) {
      if (existing.base_symbol !== base || existing.quote_symbol !== quote) {
        // A provider response that assigns one market key to multiple identities
        // is unsafe to persist. Exclude it for this entire response (fail closed).
        out.delete(market);
        conflictedMarkets.add(market);
        continue;
      }
      // Duplicate identical market identities are collapsed conservatively:
      // any inactive duplicate keeps the market inactive; conflicting names
      // are cleared so they cannot influence canonical matching.
      if (existing.asset_name !== (typeof name === "string" ? name.slice(0,120) : null)) {
        existing.asset_name = null;
      }
      existing.is_active = existing.is_active === true && isActive;
      continue;
    }
    out.set(market, {
      exchange: exchange.id, market_symbol: market, base_symbol: base,
      quote_symbol: quote, asset_name: typeof name === "string" ? name.slice(0,120) : null,
      source_url: exchange.url, source_payload: source, is_active: isActive,
    });
  }
  return [...out.values()];
}
