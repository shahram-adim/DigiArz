import test from "node:test";
import assert from "node:assert/strict";
import { buildVenuePreflight } from "../scripts/kifpool-venue-preflight.mjs";

function response(data) {
  return { ok: true, status: 200, json: async () => data };
}
function buildWithFixtureEvidence(candidates, options) {
  return buildVenuePreflight(candidates.map(row => row?.chain && row?.contract_address
    ? { ...row, identity_source_type: "official_project_token_registry",
        identity_source_url: "https://docs.arbitrum.foundation/deployment-addresses", identity_verified_at: "2026-12-11" }
    : row), options);
}
test("matches exact active USDT markets and requires fresh two-sided order books", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([
      { id: "ABC_USDT", base: "ABC", quote: "USDT", trade_status: "tradable", min_base_amount: "0.1", min_quote_amount: "5", amount_precision: 4, precision: 4 },
    ]);
    if (u.pathname === "/api/v4/spot/tickers") return response([{ currency_pair: "ABC_USDT", highest_bid: "1.00", lowest_ask: "1.01", last: "1.005" }]);
    if (u.pathname === "/api/v4/spot/order_book") {
      assert.equal(u.searchParams.get("with_id"), "true");
      return response({
        id: 123456,
        update: Math.floor(Date.now() / 1000),
        bids: [["1.00", "10"]], asks: [["1.01", "12"]],
      });
    }
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{ coingecko_id: "abc-id", base_symbol: "ABC", chain: "test", contract_address: "abc-contract" }], { fetchImpl });
  assert.equal(report.counts.exact_active_usdt_markets, 1);
  assert.equal(report.counts.two_sided_books, 1);
  assert.equal(report.counts.preflight_passes, 0);
  assert.equal(report.markets[0].venue_symbol, "ABC_USDT");
  assert.equal(report.markets[0].market_rules.quantity_step, "0.0001");
  assert.equal(report.markets[0].market_rules.price_step, "0.0001");
  assert.equal(report.markets[0].checks.execution_increments_known, true);
  assert.equal(report.markets[0].checks.canonical_identity_complete, true);
  assert.equal(report.markets[0].checks.venue_instrument_identity_verified, false);
  assert.equal(report.markets[0].orderbook.spread_pct > 0, true);
  assert.equal(report.markets[0].orderbook.order_book_id, 123456);
  assert.deepEqual(report.markets[0].orderbook.bids, [["1.00", "10"]]);
  assert.deepEqual(report.markets[0].orderbook.asks, [["1.01", "12"]]);
});

test("rejects ambiguous base symbols and refuses to call ticker freshness an order-book timestamp", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([
    { coingecko_id: "one", base_symbol: "DUP" },
    { coingecko_id: "two", base_symbol: "DUP" },
    { coingecko_id: "", base_symbol: "X" },
  ], { fetchImpl });
  assert.equal(report.counts.rejected_ambiguous_or_invalid, 2);
  assert.equal(report.counts.preflight_passes, 0);
  assert.equal(report.rejected.some(x => x.reason === "ambiguous_base_symbol"), true);
});

test("uses KuCoin public Level-2 endpoint and provider event time", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [
      { symbol: "XYZ-USDT", baseCurrency: "XYZ", quoteCurrency: "USDT", enableTrading: true,
        baseMinSize: "0.01", quoteMinSize: "1", baseIncrement: "0.001", quoteIncrement: "0.0001", priceIncrement: "0.0001", minFunds: "1" },
    ] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [
      { symbol: "XYZ-USDT", buy: "2.00", sell: "2.01", last: "2.005", time: Date.now() },
    ] } });
    if (u.pathname === "/api/v1/market/orderbook/level2_20") return response({ code: "200000", data: {
      time: Date.now(), bids: [["2.00", "20"]], asks: [["2.01", "30"]],
    } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{ coingecko_id: "xyz-id", base_symbol: "XYZ", chain: "test", contract_address: "xyz-contract" }], { fetchImpl });
  assert.equal(report.counts.exact_active_usdt_markets, 1);
  assert.equal(report.counts.two_sided_books, 1);
  assert.equal(report.counts.preflight_passes, 0);
  assert.equal(report.markets[0].provider, "KuCoin");
  assert.equal(report.markets[0].market_rules.quantity_step, "0.001");
  assert.equal(report.markets[0].market_rules.price_step, "0.0001");
  assert.equal(report.markets[0].market_rules.quote_increment, "0.0001");
  assert.equal(report.markets[0].checks.execution_increments_known, true);
});

test("accepts explicitly reported no-minimum rules but rejects missing rule metadata", async () => {
  const makeFetch = pair => async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([pair]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return response({
      update: Math.floor(Date.now() / 1000),
      bids: [["1.00", "10"]], asks: [["1.01", "12"]],
    });
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const candidate = [{ coingecko_id: "no-minimum-id", base_symbol: "NOMIN", chain: "test", contract_address: "nomin-contract" }];
  const noMinimum = await buildWithFixtureEvidence(candidate, { fetchImpl: makeFetch({
    id: "NOMIN_USDT", base: "NOMIN", quote: "USDT", trade_status: "tradable",
    min_base_amount: null, min_quote_amount: null, amount_precision: 4, precision: 4,
  }) });
  assert.equal(noMinimum.markets[0].checks.minimum_rules_known, true);
  assert.equal(noMinimum.markets[0].market_rules.min_base_amount, null);
  assert.equal(noMinimum.counts.preflight_passes, 0);

  const missingRules = await buildWithFixtureEvidence(candidate, { fetchImpl: makeFetch({
    id: "NOMIN_USDT", base: "NOMIN", quote: "USDT", trade_status: "tradable",
  }) });
  assert.equal(missingRules.markets[0].checks.minimum_rules_known, false);
  assert.equal(missingRules.counts.preflight_passes, 0);
});

test("rejects one canonical asset mapped to multiple base symbols", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([
    { coingecko_id: "same-canonical-id", base_symbol: "CATE" },
    { coingecko_id: "same-canonical-id", base_symbol: "CATECOIN" },
  ], { fetchImpl });
  assert.equal(report.counts.candidates_unique_unambiguous, 0);
  assert.equal(report.counts.rejected_ambiguous_or_invalid, 2);
  assert.equal(report.rejected.every(x => x.reason === "ambiguous_canonical_identity_symbols"), true);
});

test("preserves exact tiny venue minimum decimals without Number precision loss", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([{
      id: "TINY_USDT", base: "TINY", quote: "USDT", trade_status: "tradable",
      min_base_amount: "0.0000000000000000000000000000000000007",
      min_quote_amount: "0e-30", amount_precision: 18, precision: 8,
    }]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return response({
      update: Math.floor(Date.now() / 1000),
      bids: [["1.00", "10"]], asks: [["1.01", "12"]],
    });
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{ coingecko_id: "tiny-id", base_symbol: "TINY", chain: "test", contract_address: "tiny-contract" }], { fetchImpl });
  assert.equal(report.markets[0].checks.minimum_rules_known, true);
  assert.equal(report.markets[0].market_rules.min_base_amount, "0.0000000000000000000000000000000000007");
  assert.equal(report.markets[0].market_rules.min_quote_amount, null);
});


test("accepts a one-character ticker only when its canonical identity is supplied", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([
      { id: "A_USDT", base: "A", quote: "USDT", trade_status: "tradable",
        min_base_amount: "1", min_quote_amount: "1", amount_precision: 0, precision: 4 },
    ]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return response({
      id: 77, update: Math.floor(Date.now() / 1000),
      bids: [["1.00", "100"]], asks: [["1.01", "100"]],
    });
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{ coingecko_id: "vaulta", base_symbol: "A", chain: "test", contract_address: "vaulta-contract" }], { fetchImpl });
  assert.equal(report.counts.candidates_unique_unambiguous, 1);
  assert.equal(report.counts.rejected_ambiguous_or_invalid, 0);
  assert.equal(report.counts.exact_active_usdt_markets, 1);
  assert.equal(report.counts.preflight_passes, 0);
  assert.equal(report.markets[0].coingecko_id, "vaulta");
});


test("quarantines the known CATE Solana versus CATECOIN BNB identity collision", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([
    { coingecko_id: "catecoin", base_symbol: "CATE" },
    { coingecko_id: "catecoin", base_symbol: "CATECOIN" },
  ], { fetchImpl });
  assert.equal(report.counts.candidates_unique_unambiguous, 0);
  assert.equal(report.counts.rejected_ambiguous_or_invalid, 2);
  assert.deepEqual(
    report.rejected.map(x => [x.coingecko_id, x.base_symbol, x.reason]),
    [
      ["catecoin", "CATE", "ambiguous_canonical_identity_symbols"],
      ["catecoin", "CATECOIN", "ambiguous_canonical_identity_symbols"],
    ],
  );
  assert.equal(report.counts.exact_active_usdt_markets, 0);
  assert.equal(report.counts.preflight_passes, 0);
});

test("uses chain and contract as canonical identity when CoinGecko IDs are shared", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([
    { coingecko_id: "shared-id", base_symbol: "CATE", chain: "solana", contract_address: "Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump" },
    { coingecko_id: "shared-id", base_symbol: "CATECOIN", chain: "bnb", contract_address: "0xe4fae3faa8300810c835970b9187c268f55d998f" },
  ], { fetchImpl });
  assert.equal(report.counts.candidates_unique_unambiguous, 2);
  assert.equal(report.counts.rejected_ambiguous_or_invalid, 0);
});

test("rejects incomplete chain-contract identity instead of falling back to CoinGecko ID", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: [] });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([
    { coingecko_id: "shared-id", base_symbol: "CATE", chain: "solana" },
  ], { fetchImpl });
  assert.equal(report.counts.candidates_unique_unambiguous, 0);
  assert.equal(report.rejected[0].reason, "invalid_symbol_or_canonical_identity");
});


test("accepts chain-contract canonical identity without a CoinGecko ID", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([
    { base_symbol: "CATE", chain: "solana", contract_address: "Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump" },
  ], { fetchImpl });
  assert.equal(report.counts.candidates_unique_unambiguous, 1);
  assert.equal(report.counts.rejected_ambiguous_or_invalid, 0);
});

test("keeps Solana CATE distinct from BNB CATECOIN using source-backed contracts", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([
    { base_symbol: "CATE", chain: "solana", contract_address: "Ai66LHZG9MCzg1WKdawwqduVAXpNDUuV8M3uyq5ppump" },
    { coingecko_id: "catecoin", base_symbol: "CATECOIN", chain: "bnb", contract_address: "0xe4fae3faa8300810c835970b9187c268f55d998f" },
  ], { fetchImpl });
  assert.equal(report.counts.candidates_unique_unambiguous, 2);
  assert.equal(report.counts.rejected_ambiguous_or_invalid, 0);
});


test("attaches order-book fetch failures to the matching venue market", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([{
      id: "FAIL_USDT", base: "FAIL", quote: "USDT", trade_status: "tradable",
      min_base_amount: "1", min_quote_amount: "1", amount_precision: 2, precision: 2,
    }]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return { ok: false, status: 503, json: async () => ({}) };
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{ coingecko_id: "fail-id", base_symbol: "FAIL" }], { fetchImpl });
  assert.equal(report.markets.length, 1);
  assert.deepEqual(report.markets[0].errors, ["HTTP 503 for /api/v4/spot/order_book"]);
  assert.equal(report.markets[0].orderbook, null);
  assert.equal(report.markets[0].checks.positive_two_sided_orderbook, false);
  assert.equal(report.markets[0].tradability_preflight_pass, false);
});

test("does not pass venue symbol matches without chain and contract identity", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([{
      id: "LEGACY_USDT", base: "LEGACY", quote: "USDT", trade_status: "tradable",
      min_base_amount: "1", min_quote_amount: "1", amount_precision: 2, precision: 2,
    }]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return response({
      update: Math.floor(Date.now() / 1000), bids: [["1.00", "10"]], asks: [["1.01", "12"]],
    });
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{ coingecko_id: "legacy-id", base_symbol: "LEGACY" }], { fetchImpl });
  assert.equal(report.counts.exact_active_usdt_markets, 1);
  assert.equal(report.markets[0].checks.canonical_identity_complete, false);
  assert.equal(report.counts.preflight_passes, 0);
});

test("fails closed until official source content is independently matched to chain and contract", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([{
      id: "EVIDENCE_USDT", base: "EVIDENCE", quote: "USDT", trade_status: "tradable",
      min_base_amount: "1", min_quote_amount: "1", amount_precision: 2, precision: 2,
    }]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return response({
      update: Math.floor(Date.now() / 1000), bids: [["1.00", "10"]], asks: [["1.01", "12"]],
    });
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const base = { coingecko_id: "evidence-id", base_symbol: "EVIDENCE", chain: "ethereum",
    contract_address: "0x0000000000000000000000000000000000000001" };
  for (const evidence of [
    { identity_source_type: "coingecko_fallback", identity_source_url: "https://www.coingecko.com/en/coins/example", identity_verified_at: "2026-12-11" },
    { identity_source_type: "official_project_token_registry", identity_source_url: "http://project.example/token", identity_verified_at: "2026-12-11" },
    { identity_source_type: "official_project_token_registry", identity_source_url: "https://project.example/token", identity_verified_at: "not-a-date" },
    { identity_source_type: "official_project_token_registry", identity_source_url: "https://project.example/token", identity_verified_at: "2999-01-01" },
  ]) {
    const report = await buildVenuePreflight([{ ...base, ...evidence }], { fetchImpl });
    assert.equal(report.markets[0].checks.official_identity_evidence_metadata_present, false);
    assert.equal(report.counts.preflight_passes, 0);
  }
  const valid = await buildVenuePreflight([{ ...base, identity_source_type: "official_project_token_registry",
    identity_source_url: "https://cate.meme/token", identity_verified_at: "2026-12-11" }], { fetchImpl });
  assert.equal(valid.markets[0].checks.official_identity_evidence_metadata_present, true);
  assert.equal(valid.markets[0].checks.official_identity_source_content_verified, false);
  assert.equal(valid.markets[0].checks.venue_instrument_identity_verified, false);
  assert.equal(valid.counts.preflight_passes, 0);
});


test("verifies Gate.io instrument identity against the public currency chain and contract registry", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([{
      id: "ABC_USDT", base: "ABC", quote: "USDT", trade_status: "tradable",
      min_base_amount: "0.1", min_quote_amount: "5", amount_precision: 4, precision: 4,
    }]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return response({
      id: 7, update: Math.floor(Date.now() / 1000),
      bids: [["1.00", "10"]], asks: [["1.01", "10"]],
    });
    if (u.pathname === "/api/v4/spot/currencies/ABC") return response({
      currency: "ABC", chains: [{ name: "ETH", addr: "0xabcdefabcdefabcdefabcdefabcdefabcdefabcd" }],
    });
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{
    coingecko_id: "abc-id", base_symbol: "ABC", chain: "ethereum",
    contract_address: "0xABCDEFabcdefABCDEFabcdefABCDEFabcdefABCD",
  }], { fetchImpl });
  assert.equal(report.markets[0].checks.venue_instrument_identity_verified, true);
  assert.equal(report.markets[0].venue_identity_evidence.matched, true);
  // Matching exchange metadata alone cannot replace independent issuer-source verification.
  assert.equal(report.markets[0].checks.official_identity_source_content_verified, false);
  assert.equal(report.counts.preflight_passes, 0);
});

test("verifies KuCoin instrument identity against its public currency chain and contract registry", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [{
      symbol: "XYZ-USDT", baseCurrency: "XYZ", quoteCurrency: "USDT", enableTrading: true,
      baseMinSize: "0.01", quoteMinSize: "1", baseIncrement: "0.001",
      quoteIncrement: "0.0001", priceIncrement: "0.0001", minFunds: "1",
    }] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    if (u.pathname === "/api/v1/market/orderbook/level2_20") return response({
      code: "200000", data: { time: Date.now(), bids: [["2.00", "20"]], asks: [["2.01", "20"]] },
    });
    if (u.pathname === "/api/v3/currencies/XYZ") return response({
      code: "200000", data: { currency: "XYZ", chains: [{
        chainId: "eth", contractAddress: "0xabcdefabcdefabcdefabcdefabcdefabcdefabcd",
      }] },
    });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{
    coingecko_id: "xyz-id", base_symbol: "XYZ", chain: "ethereum",
    contract_address: "0xabcdefabcdefabcdefabcdefabcdefabcdefabcd",
  }], { fetchImpl });
  assert.equal(report.markets[0].checks.venue_instrument_identity_verified, true);
  assert.equal(report.markets[0].venue_identity_evidence.matched, true);
  assert.equal(report.markets[0].checks.official_identity_source_content_verified, false);
  assert.equal(report.counts.preflight_passes, 0);
});

test("rejects an exchange currency registry whose contract differs from the candidate", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([{
      id: "BAD_USDT", base: "BAD", quote: "USDT", trade_status: "tradable",
      min_base_amount: "1", min_quote_amount: "1", amount_precision: 4, precision: 4,
    }]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return response({
      id: 9, update: Math.floor(Date.now() / 1000),
      bids: [["1.00", "10"]], asks: [["1.01", "10"]],
    });
    if (u.pathname === "/api/v4/spot/currencies/BAD") return response({
      currency: "BAD", chains: [{ name: "ETH", addr: "0x1111111111111111111111111111111111111111" }],
    });
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildWithFixtureEvidence([{
    coingecko_id: "bad-id", base_symbol: "BAD", chain: "ethereum",
    contract_address: "0x2222222222222222222222222222222222222222",
  }], { fetchImpl });
  assert.equal(report.markets[0].checks.venue_instrument_identity_verified, false);
  assert.equal(report.counts.preflight_passes, 0);
});


test("verifies exact chain and contract from an allowlisted official source response", async () => {
  const base = { coingecko_id: "verified-id", base_symbol: "VERIFY", chain: "ethereum",
    contract_address: "0xabcdefabcdefabcdefabcdefabcdefabcdefabcd" };
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.hostname === "docs.arbitrum.foundation") return {
      ok: true, status: 200,
      text: async () => "Ethereum mainnet token contract: 0xABCDEFabcdefABCDEFabcdefABCDEFabcdefABCD",
      json: async () => ({}),
    };
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([{
      id: "VERIFY_USDT", base: "VERIFY", quote: "USDT", trade_status: "tradable",
      min_base_amount: "1", min_quote_amount: "1", amount_precision: 2, precision: 2,
    }]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v4/spot/order_book") return response({
      update: Math.floor(Date.now() / 1000), bids: [["1.00", "10"]], asks: [["1.01", "12"]],
    });
    if (u.pathname === "/api/v4/spot/currencies/VERIFY") return response({
      currency: "VERIFY", chains: [{ name: "ETH", addr: base.contract_address }],
    });
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildVenuePreflight([{
    ...base, identity_source_type: "official_issuer_documentation",
    identity_source_url: "https://docs.arbitrum.foundation/deployment-addresses",
    identity_verified_at: "2026-12-13",
  }], { fetchImpl });
  assert.equal(report.markets[0].checks.official_identity_source_content_verified, true);
  assert.equal(report.markets[0].official_identity_source_evidence.reason, "exact_chain_and_contract_found");
  assert.equal(report.markets[0].checks.venue_instrument_identity_verified, true);
  assert.equal(report.counts.preflight_passes, 1);
});

test("refuses redirects when retrieving official identity evidence", async () => {
  let sourceFetchOptions = null;
  const fetchImpl = async (url, options = {}) => {
    const u = new URL(url);
    if (u.hostname === "docs.arbitrum.foundation") {
      sourceFetchOptions = options;
      return { ok: true, status: 200, text: async () =>
        "Ethereum mainnet contract: 0xabcdefabcdefabcdefabcdefabcdefabcdefabcd" };
    }
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildVenuePreflight([{
    coingecko_id: "redirect-id", base_symbol: "REDIRECT", chain: "ethereum",
    contract_address: "0xabcdefabcdefabcdefabcdefabcdefabcdefabcd",
    identity_source_type: "official_issuer_documentation",
    identity_source_url: "https://docs.arbitrum.foundation/deployment-addresses",
    identity_verified_at: "2026-12-13",
  }], { fetchImpl });
  assert.equal(sourceFetchOptions?.redirect, "error");
  assert.equal(report.counts.official_identity_source_content_verified, 1);
});
test("rejects source content with the wrong contract or chain", async () => {
  const base = { coingecko_id: "wrong-id", base_symbol: "WRONG", chain: "ethereum",
    contract_address: "0xabcdefabcdefabcdefabcdefabcdefabcdefabcd",
    identity_source_type: "official_issuer_documentation",
    identity_source_url: "https://docs.arbitrum.foundation/deployment-addresses",
    identity_verified_at: "2026-12-13" };
  const fetchImpl = async url => {
    if (new URL(url).hostname === "docs.arbitrum.foundation") return {
      ok: true, status: 200, text: async () => "Solana mint: 0x1111111111111111111111111111111111111111",
    };
    if (new URL(url).pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (new URL(url).pathname === "/api/v4/spot/tickers") return response([]);
    if (new URL(url).pathname === "/api/v2/symbols") return response({ data: [] });
    if (new URL(url).pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildVenuePreflight([base], { fetchImpl });
  assert.equal(report.markets.length, 0);
  assert.equal(report.counts.official_identity_source_content_verified, 0);
});

test("rejects an unapproved source hostname even when metadata otherwise looks valid", async () => {
  const fetchImpl = async url => {
    const u = new URL(url);
    if (u.pathname === "/api/v4/spot/currency_pairs") return response([]);
    if (u.pathname === "/api/v4/spot/tickers") return response([]);
    if (u.pathname === "/api/v2/symbols") return response({ data: [] });
    if (u.pathname === "/api/v1/market/allTickers") return response({ code: "200000", data: { ticker: [] } });
    throw new Error("unexpected URL " + url);
  };
  const report = await buildVenuePreflight([{
    coingecko_id: "untrusted-id", base_symbol: "UNTRUSTED", chain: "ethereum",
    contract_address: "0xabcdefabcdefabcdefabcdefabcdefabcdefabcd",
    identity_source_type: "official_project_token_registry",
    identity_source_url: "https://project.example/token", identity_verified_at: "2026-12-13",
  }], { fetchImpl });
  assert.equal(report.counts.preflight_passes, 0);
  assert.equal(report.markets.length, 0);
});
