import { fetchAllBit24Markets, parseBit24Market } from "./bit24_adapter.ts";

function assert(ok: unknown, message: string): asserts ok { if (!ok) throw new Error(message); }
function market(id: number, active = false) {
  return {
    id,
    market_name: "BTC/IRT",
    base_coin: { symbol: "BTC", name: "Bitcoin", fa_name: "بیت کوین", coin_type: 0 },
    quote_coin: { symbol: "IRT", name: "Toman", fa_name: "تومان", coin_type: 1 },
    margin_order_status: { index: 1, name: "فعال" },
    bot_order_status: { index: 1, name: "فعال" },
    ...(active ? { is_spot_trading_allowed: true } : {}),
  };
}
function page(results: unknown[], current_page: number, total_data: number, per_page: number) {
  const last_page = Math.max(1, Math.ceil(total_data / per_page));
  return { success: true, status_code: 200, error: null, data: {
    message: "", has_paginate: current_page < last_page ? 1 : 0,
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
  assert(parseBit24Market(market(8, true))?.is_active === true, "explicit Spot permission not preserved");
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
