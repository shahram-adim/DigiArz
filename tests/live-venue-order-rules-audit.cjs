const assert = require("node:assert/strict");

const pairs = [
  { canonical: "BABYDOGEUSDT", gate: "BABYDOGE_USDT", kucoin: "BABYDOGE-USDT" },
  { canonical: "BTTUSDT", gate: "BTT_USDT", kucoin: "BTT-USDT" },
];

async function getJson(url, label) {
  const response = await fetch(url, {
    headers: { accept: "application/json", "user-agent": "DigiArz-readonly-market-rules-audit/1.0" },
    signal: AbortSignal.timeout(15000),
  });
  assert.equal(response.ok, true, `${label} HTTP ${response.status}`);
  return response.json();
}

(async () => {
  const [gatePayload, kucoinPayload] = await Promise.all([
    getJson("https://api.gateio.ws/api/v4/spot/currency_pairs", "Gate.io spot currency pairs"),
    getJson("https://api.kucoin.com/api/v2/symbols", "KuCoin spot symbols"),
  ]);

  assert.ok(Array.isArray(gatePayload), "Gate.io currency-pairs response must be an array");
  assert.equal(kucoinPayload?.code, "200000", "KuCoin symbols response code must be 200000");
  assert.ok(Array.isArray(kucoinPayload?.data), "KuCoin symbols response data must be an array");

  const gateById = new Map(gatePayload.map((item) => [String(item?.id ?? "").toUpperCase(), item]));
  const kucoinBySymbol = new Map(kucoinPayload.data.map((item) => [String(item?.symbol ?? "").toUpperCase(), item]));

  const report = pairs.map((pair) => {
    const gate = gateById.get(pair.gate);
    const kucoin = kucoinBySymbol.get(pair.kucoin);
    return {
      canonical_pair: pair.canonical,
      gateio: gate ? {
        symbol: gate.id,
        trade_status: gate.trade_status ?? null,
        price_precision: gate.precision ?? null,
        amount_precision: gate.amount_precision ?? null,
        min_base_amount: gate.min_base_amount ?? null,
        min_quote_amount: gate.min_quote_amount ?? null,
      } : { status: "not_listed_under_exact_symbol" },
      kucoin: kucoin ? {
        symbol: kucoin.symbol,
        enable_trading: kucoin.enableTrading ?? null,
        price_increment: kucoin.priceIncrement ?? null,
        base_increment: kucoin.baseIncrement ?? null,
        base_min_size: kucoin.baseMinSize ?? null,
        min_funds: kucoin.minFunds ?? null,
      } : { status: "not_listed_under_exact_symbol" },
    };
  });

  console.log("Read-only live venue rule metadata:");
  console.log(JSON.stringify(report, null, 2));
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
