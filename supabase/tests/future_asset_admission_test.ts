import { extractExchangeObservations } from "../functions/sync-iran-exchange-assets/provider_extraction.ts";
import { upsertExchangeObservations, type ExchangeObservation } from "../functions/sync-iran-exchange-assets/postgrest_upsert.ts";

function assert(ok: unknown, message: string): asserts ok {
  if (!ok) throw new Error(message);
}

const kifpool = { id: "kifpool", url: "https://kifpool.me/api/graphql", kind: "kifpool" as const };
const bit24 = { id: "bit24", url: "https://rest.bit24.cash/pro/capi/v2/markets", kind: "bit24" as const };
const tabdeal = { id: "tabdeal", url: "https://api1.tabdeal.org/r/api/v1/exchangeInfo", kind: "tabdeal" as const };

const nextScheduledSnapshot = {
  kifpool: { data: { coinList: { coins: [
    { symbol: "NOVA", nameId: "nova-token", name: "Nova Token", faName: "نووا" },
  ] } } },
  bit24: [{
    id: 9001, market_name: "NOVA/IRT",
    base_coin: { symbol: "NOVA", name: "Nova Token", fa_name: "نووا" },
    quote_coin: { symbol: "IRT", name: "Toman", fa_name: "تومان" },
  }],
  tabdeal: [{
    symbol: "NOVAIRT", status: "TRADING", baseAsset: "NOVA",
    quoteAsset: "IRT", isSpotTradingAllowed: true,
  }],
};

Deno.test("future asset appearing on a later scheduled snapshot is ingested once across all three providers", async () => {
  const persisted = new Map<string, Record<string, unknown>>();
  let cycle = 0;
  const persistedCount = () => persisted.size;
  const mockPostgrest = async (_url: string | URL | Request, init?: RequestInit) => {
    assert(init?.method === "POST", "observation persistence must use POST upsert");
    const headers = new Headers(init?.headers);
    assert(headers.get("Prefer")?.toLowerCase().includes("resolution=merge-duplicates"), "stable conflict upsert is required");
    const batch = JSON.parse(String(init?.body)) as Record<string, unknown>[];
    for (const row of batch) {
      const key = String(row.exchange) + ":" + String(row.market_symbol);
      persisted.set(key, { ...(persisted.get(key) ?? {}), ...row });
    }
    return new Response(null, { status: 201 });
  };

  async function runScheduledCycle(snapshot: typeof nextScheduledSnapshot | null) {
    cycle += 1;
    if (!snapshot) return;
    const observations: ExchangeObservation[] = [
      ...extractExchangeObservations(kifpool, snapshot.kifpool),
      ...extractExchangeObservations(bit24, snapshot.bit24),
      ...extractExchangeObservations(tabdeal, snapshot.tabdeal),
    ];
    assert(observations.length === 3, "the newly listed canonical asset must be discovered by each provider");
    for (const row of observations) {
      await upsertExchangeObservations({
        supabaseUrl: "https://offline-fixture.supabase.co",
        serviceKey: "offline-only-test-key",
        rows: [row],
        now: () => new Date(Date.UTC(2026, 10, 30, 20, cycle, 0)),
        fetcher: mockPostgrest,
      });
    }
  }

  // The asset does not exist in the previous scheduled catalogue.
  await runScheduledCycle(null);
  assert(persistedCount() === 0, "an absent asset must not be invented from a seed list");

  // It appears in the next provider snapshots and is ingested without code/seed edits.
  await runScheduledCycle(nextScheduledSnapshot);
  assert(persistedCount() === 3, "one observation per provider should be persisted");

  const catalog = persisted.get("kifpool:NOVA");
  const bit24Market = persisted.get("bit24:NOVAIRT");
  const tabdealMarket = persisted.get("tabdeal:NOVAIRT");
  assert(catalog?.quote_symbol === null && catalog.is_active === false, "Kifpool catalogue entry must stay quote-free and inactive");
  assert((catalog?.source_payload as Record<string, unknown>)?.nameId === "nova-token", "Kifpool canonical nameId evidence missing");
  assert(bit24Market?.is_active === false, "Bit24 identity-only observation must not imply Spot");
  assert(((bit24Market?.source_payload as Record<string, unknown>)?.base_coin as Record<string, unknown>)?.name === "Nova Token", "Bit24 canonical English identity missing");
  assert(tabdealMarket?.is_active === true, "Tabdeal explicit TRADING + Spot observation should be active");
  assert(tabdealMarket?.source_payload !== undefined, "Tabdeal raw source evidence missing");

  // The following scheduled cycle sees the same source records again.
  // PostgREST's exchange+market conflict key must update, not duplicate them.
  await runScheduledCycle(nextScheduledSnapshot);
  assert(persisted.size === 3, "repeated snapshots must be idempotent");
  assert([...persisted.values()].every(row => row.exchange && row.market_symbol), "provider identity must remain stable");
  assert(![...persisted.values()].some(row => "demo_trading_pairs" in row || "pair_enabled" in row), "catalog ingestion must not write trading-pair state");
});
