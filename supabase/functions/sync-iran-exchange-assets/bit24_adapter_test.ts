import { fetchAllBit24Markets, parseBit24Market } from "./bit24_adapter.ts";

function assert(ok: unknown, message: string): asserts ok { if (!ok) throw new Error(message); }
function market(id: number) {
  return {
    id, base_coin_id: id + 100, base_coin_name: "Bitcoin", base_coin_fa_name: "بیت کوین",
    base_coin_symbol: "BTC", quote_coin_id: 999, quote_coin_symbol: "IRT",
    quote_coin_name: "Toman", quote_coin_fa_name: "تومان",
    is_active: 1, each_price: "1", quote_coin_volume: "2",
  };
}
function page(results: unknown[], current_page: number, total_data: number, per_page: number) {
  return { data: { message: "ok", has_paginate: current_page < Math.ceil(total_data / per_page) ? 1 : 0,
    total_data, current_page, from: (current_page - 1) * per_page + 1,
    to: (current_page - 1) * per_page + results.length, per_page, results } };
}

Deno.test("Bit24 parser maps provider IDs, Persian name and exact base/quote identity", () => {
  const parsed = parseBit24Market(market(7));
  assert(parsed, "valid Bit24 market rejected");
  assert(parsed.baseAsset === "BTC" && parsed.quoteAsset === "IRT", "base/quote mismatch");
  assert(parsed.asset_name === "بیت کوین", "Persian base asset name missing");
  assert(parsed.is_active === true, "active flag lost");
  assert(parsed.provider_market_id === "7", "provider market id lost");
});

Deno.test("Bit24 pagination retrieves all pages using page query", async () => {
  const rows = Array.from({ length: 2050 }, (_, i) => market(i + 1));
  const requested: number[] = [];
  const all = await fetchAllBit24Markets({
    url: "https://pro.bit24.cash/api/v3/markets",
    fetcher: async (input) => {
      const pageNo = Number(new URL(String(input)).searchParams.get("page"));
      requested.push(pageNo);
      const start = (pageNo - 1) * 1000;
      return Response.json(page(rows.slice(start, start + 1000), pageNo, rows.length, 1000));
    },
  });
  assert(requested.join(",") === "1,2,3", `unexpected pages: ${requested.join(",")}`);
  assert(all.length === 2050, `expected 2,050 rows, got ${all.length}`);
});

Deno.test("Bit24 rejects inconsistent totals, malformed schema and repeated pages", async () => {
  const cases: Array<[string, typeof fetch]> = [
    ["malformed", async () => Response.json({ data: { results: [] } })],
    ["changed total", async (_input, init) => {
      const p = Number(new URL(String(_input)).searchParams.get("page"));
      return Response.json(page([market(p)], p, p === 1 ? 2 : 3, 1));
    }],
    ["repeated", async (_input, init) => Response.json(page([market(1)], Number(new URL(String(_input)).searchParams.get("page")), 2, 1))],
    ["short catalog", async () => Response.json(page([market(1)], 1, 2, 2))],
  ];
  for (const [label, fetcher] of cases) {
    let rejected = false;
    try { await fetchAllBit24Markets({ url: "https://pro.bit24.cash/api/v3/markets", fetcher }); }
    catch { rejected = true; }
    assert(rejected, `expected ${label} to fail closed`);
  }
});
