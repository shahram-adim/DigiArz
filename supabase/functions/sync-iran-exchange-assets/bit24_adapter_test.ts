import { fetchAllBit24Markets, parseBit24Market } from "./bit24_adapter.ts";

function assert(ok: unknown, message: string): asserts ok { if (!ok) throw new Error(message); }
function market(id: number, extra: Record<string, unknown> = {}) {
  return {
    id,
    market_name: "BTC/IRT",
    base_coin: { symbol: "BTC", name: "Bitcoin", fa_name: "بیت کوین", coin_type: 0 },
    quote_coin: { symbol: "IRT", name: "Toman", fa_name: "تومان", coin_type: 1 },
    margin_order_status: { index: 1, name: "فعال" },
    bot_order_status: { index: 1, name: "فعال" },
    ...extra,
  };
}
function page(results: unknown[], current_page: number, total_data: number, per_page: number) {
  const last_page = Math.max(1, Math.ceil(total_data / per_page));
  return { success: true, status_code: 200, error: null, data: {
    message: "", has_paginate: 1,
    total_data, current_page, from: (current_page - 1) * per_page + 1,
    to: (current_page - 1) * per_page + results.length, last_page, per_page, results,
  } };
}

Deno.test("Bit24 v2 parser maps documented nested identity and Persian name", () => {
  const parsed = parseBit24Market(market(7));
  assert(parsed, "valid documented Bit24 v2 market rejected");
  assert(parsed.baseAsset === "BTC" && parsed.quoteAsset === "IRT", "base/quote mismatch");
  assert(parsed.asset_name === "بیت کوین", "Persian base asset name missing");
  assert(parsed.is_active === false, "margin/bot status must not imply Spot is active");
  assert(parsed.provider_market_id === "7", "provider market id lost");
  assert(parseBit24Market(market(8, { is_spot_trading_allowed: true }))?.is_active === false,
    "undocumented Spot status must not activate a market");
});

Deno.test("Bit24 v2 pagination sends API key and retrieves all pages", async () => {
  const rows = Array.from({ length: 2050 }, (_, i) => ({ ...market(i + 1), market_name: "BTC/IRT" }));
  const requested: number[] = [];
  const all = await fetchAllBit24Markets({
    url: "https://rest.bit24.cash/pro/capi/v2/markets",
    apiKey: "test-only-key",
    perPage: 1000,
    fetcher: async (input, init) => {
      const pageNo = Number(new URL(String(input)).searchParams.get("page"));
      requested.push(pageNo);
      assert(new Headers(init?.headers).get("X-BIT24-APIKEY") === "test-only-key", "API key header missing");
      assert(new URL(String(input)).searchParams.get("per_page") === "1000", "per_page missing");
      const start = (pageNo - 1) * 1000;
      return Response.json(page(rows.slice(start, start + 1000), pageNo, rows.length, 1000));
    },
  });
  assert(requested.join(",") === "1,2,3", `unexpected pages: ${requested.join(",")}`);
  assert(all.length === 2050, `expected 2,050 rows, got ${all.length}`);
});

Deno.test("Bit24 refuses to call without API key and fails closed on malformed pagination", async () => {
  let called = false;
  let missingKeyRejected = false;
  try {
    await fetchAllBit24Markets({ url: "https://rest.bit24.cash/pro/capi/v2/markets", apiKey: "",
      fetcher: async () => { called = true; return Response.json({}); } });
  } catch { missingKeyRejected = true; }
  assert(missingKeyRejected && !called, "missing API key must reject before network call");

  const cases: Array<[string, typeof fetch]> = [
    ["malformed", async () => Response.json({ data: { results: [] } })],
    ["changed total", async (input) => {
      const p = Number(new URL(String(input)).searchParams.get("page"));
      return Response.json(page([market(p)], p, p === 1 ? 2 : 3, 1));
    }],
    ["repeated", async (input) => Response.json(page([market(1)], Number(new URL(String(input)).searchParams.get("page")), 2, 1))],
    ["short catalog", async () => Response.json(page([market(1)], 1, 2, 2))],
  ];
  for (const [label, fetcher] of cases) {
    let rejected = false;
    try {
      await fetchAllBit24Markets({ url: "https://rest.bit24.cash/pro/capi/v2/markets", apiKey: "test-only-key", perPage: 1, fetcher });
    } catch { rejected = true; }
    assert(rejected, `expected ${label} to fail closed`);
  }
});

Deno.test("Bit24 v2 catalog fixture survives adapter → extraction → PostgREST without inventing Spot permission", async () => {
  const { extractExchangeObservations } = await import("./provider_extraction.ts");
  const { upsertExchangeObservations } = await import("./postgrest_upsert.ts");
  let apiKeyHeader = "";
  const catalog = await fetchAllBit24Markets({
    url: "https://rest.bit24.cash/pro/capi/v2/markets",
    apiKey: "integration-test-key",
    perPage: 40,
    fetcher: async (_input, init) => {
      apiKeyHeader = new Headers(init?.headers).get("X-BIT24-APIKEY") ?? "";
      return Response.json(page([market(77)], 1, 1, 40));
    },
  });
  assert(apiKeyHeader === "integration-test-key", "documented API key header was not sent");
  const observations = extractExchangeObservations(
    { id: "bit24", url: "https://rest.bit24.cash/pro/capi/v2/markets", kind: "bit24" },
    catalog,
  );
  assert(observations.length === 1, "expected one normalized Bit24 observation");
  assert(observations[0].market_symbol === "BTCIRT", "market identity changed in extraction");
  assert(observations[0].base_symbol === "BTC" && observations[0].quote_symbol === "IRT", "base/quote changed in extraction");
  assert(observations[0].asset_name === "بیت کوین", "Persian name was lost in extraction");
  assert(observations[0].is_active === false, "margin/bot flags must not activate Spot");
  let postUrl = "";
  let postMethod = "";
  let postPrefer = "";
  let persisted: Record<string, unknown>[] = [];
  const count = await upsertExchangeObservations({
    supabaseUrl: "https://offline-fixture.supabase.co",
    serviceKey: "offline-service-role-test",
    rows: observations,
    fetcher: async (input, init) => {
      postUrl = String(input);
      postMethod = init?.method ?? "";
      postPrefer = new Headers(init?.headers).get("Prefer") ?? "";
      persisted = JSON.parse(String(init?.body));
      return new Response(null, { status: 201 });
    },
  });
  assert(count === 1, "PostgREST upsert did not report one observation");
  assert(postUrl === "https://offline-fixture.supabase.co/rest/v1/exchange_asset_observations?on_conflict=exchange,market_symbol", "unexpected PostgREST target");
  assert(postMethod === "POST", "observation was not staged through POST upsert");
  assert(postPrefer.toLowerCase().includes("resolution=merge-duplicates"), "PostgREST upsert conflict policy missing");
  assert(persisted.length === 1, "unexpected persisted observation count");
  assert(persisted[0].exchange === "bit24" && persisted[0].market_symbol === "BTCIRT", "persisted provider identity mismatch");
  assert(persisted[0].is_active === false, "inactive Bit24 market became active before matching");
  assert((persisted[0].source_payload as Record<string, unknown>).market_name === "BTC/IRT", "raw Bit24 source evidence was not retained");
  assert(!JSON.stringify(persisted).includes("integration-test-key"), "API key leaked into observation payload");
});
