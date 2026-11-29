import { extractExchangeObservations } from "./provider_extraction.ts";

function assert(condition: unknown, message: string): asserts condition {
  if (!condition) throw new Error(message);
}

const sarrafex = { id: "sarrafex", url: "https://api.sarrafex.com/Exchanger/query/market", kind: "sarrafex" };
const generic = { id: "sample", url: "https://example.test/markets", kind: "markets" };

Deno.test("extracts a single Sarrafex market with explicit base and quote identity", () => {
  const rows = extractExchangeObservations(sarrafex, { value: [
    { symbol: "ADAUSDT", counterAssetId: "ADA", baseAssetId: "USDT", enName: "Cardano", canBuy: true, canSell: true },
  ] });
  assert(rows.length === 1, "expected one Sarrafex observation");
  assert(rows[0].base_symbol === "ADA" && rows[0].quote_symbol === "USDT", "base/quote identity changed");
  assert(rows[0].is_active === true, "two-sided market should be active");
});

Deno.test("drops a market key when duplicate provider rows disagree on base/quote identity", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", is_active: true },
    { symbol: "ABCUSDT", baseAsset: "XYZ", quoteAsset: "USDT", name: "Xyz", is_active: true },
  ]);
  assert(rows.length === 0, "conflicting duplicate market identity must fail closed");
});

Deno.test("identical duplicate identities collapse conservatively to inactive", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", is_active: true },
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", is_active: false },
  ]);
  assert(rows.length === 1, "identical duplicate market identity should be deduplicated");
  assert(rows[0].is_active === false, "an inactive duplicate must prevent active admission");
});

Deno.test("conflicting duplicate names are cleared before canonical matching", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", is_active: true },
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha Token", is_active: true },
  ]);
  assert(rows.length === 1, "same identity duplicate should remain one observation");
  assert(rows[0].asset_name === null, "conflicting names must not influence canonical matching");
});

Deno.test("unknown provider status fails closed instead of being assumed active", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha" },
  ]);
  assert(rows.length === 1, "market identity should still be staged");
  assert(rows[0].is_active === false, "missing status must not be treated as active");
});

Deno.test("explicit listed provider status is recognized as active", () => {
  const rows = extractExchangeObservations(generic, [
    { symbol: "ABCUSDT", baseAsset: "ABC", quoteAsset: "USDT", name: "Alpha", status: "LISTED" },
  ]);
  assert(rows.length === 1, "expected one observation");
  assert(rows[0].is_active === true, "explicit LISTED status should be active");
});
