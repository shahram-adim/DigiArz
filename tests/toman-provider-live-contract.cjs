const assert = require("node:assert/strict");

async function request(url, init, label) {
  const response = await fetch(url, { ...init, signal: AbortSignal.timeout(20000) });
  const body = await response.text();
  if (!response.ok) {
    throw new Error(`${label} HTTP ${response.status}: ${body.slice(0, 500)}`);
  }
  let payload;
  try { payload = JSON.parse(body); }
  catch { throw new Error(`${label} returned non-JSON response: ${body.slice(0, 300)}`); }
  return payload;
}

(async () => {
  if (process.env.BIT24_API_KEY) {
    const authHeaders = {
      "X-BIT24-APIKEY": process.env.BIT24_API_KEY,
      accept: "application/json"
    };
    const assets = await request("https://rest.bit24.cash/asset/capi/v1/wallet/assets", {
      headers: authHeaders
    }, "Bit24 authenticated wallet assets");
    assert.equal(assets?.success, true, "Bit24 authenticated wallet-assets success flag is false");
    assert.ok(Array.isArray(assets?.data?.asset), "Bit24 authenticated data.asset[] response missing");
    const activeIrt = new Set(assets.data.asset.flatMap(asset =>
      Array.isArray(asset?.markets) ? asset.markets : []
    ).filter(market =>
      String(market?.quote_coin_symbol ?? "").trim().toUpperCase() === "IRT"
      && (market?.is_active === 1 || market?.is_active === "1" || market?.is_active === true)
    ).map(market => String(market?.base_coin_symbol ?? "").trim().toUpperCase()));

    const endpoint = "https://rest.bit24.cash/pro/capi/v2/markets?quote_coin_symbol=IRT&per_page=40";
    const first = await request(endpoint + "&page=1", { headers: authHeaders }, "Bit24 authenticated IRT markets page 1");
    assert.equal(first?.success, true, "Bit24 authenticated markets success flag is false");
    assert.ok(Array.isArray(first?.data?.results), "Bit24 authenticated market results missing");
    const lastPage = Number.parseInt(String(first.data.last_page ?? ""), 10);
    const totalRows = Number.parseInt(String(first.data.total_data ?? ""), 10);
    assert.ok(Number.isInteger(lastPage) && lastPage >= 1 && lastPage <= 20, "Bit24 last_page metadata invalid");
    const remainingPages = await Promise.all(Array.from({ length: lastPage - 1 }, async (_, index) => {
      const pageNumber = index + 2;
      const page = await request(endpoint + "&page=" + pageNumber, { headers: authHeaders },
        "Bit24 authenticated IRT markets page " + pageNumber);
      assert.equal(page?.success, true, "Bit24 page " + pageNumber + " success flag is false");
      assert.ok(Array.isArray(page?.data?.results)
        && Number.parseInt(String(page?.data?.current_page ?? ""), 10) === pageNumber,
        "Bit24 authenticated page " + pageNumber + " pagination contract mismatch");
      return page.data.results;
    }));
    const allMarkets = [...first.data.results, ...remainingPages.flat()];
    assert.equal(allMarkets.length, totalRows, "Bit24 authenticated all-page result count differs from total_data");
    const activePriced = allMarkets.filter(market =>
      String(market?.quote_coin?.symbol ?? "").trim().toUpperCase() === "IRT"
      && activeIrt.has(String(market?.base_coin?.symbol ?? "").trim().toUpperCase())
      && /^[0-9]+(?:[.][0-9]+)?$/.test(String(market?.each_price ?? ""))
      && /[1-9]/.test(String(market?.each_price ?? ""))
    );
    assert.ok(activePriced.length > 0, "Bit24 has no priced markets confirmed active by wallet-assets metadata");
    const bit24Scales = activePriced.map(market => String(market.each_price ?? market.last_price ?? market.market_24h_information?.last_price ?? "").split(".")[1]?.length ?? 0);
    console.log(`Bit24 price precision audit: max_fractional_digits=${Math.max(...bit24Scales)}; over_numeric_30_10=${bit24Scales.filter(scale => scale > 10).length}; sampled_active_prices=${bit24Scales.length}`);
    console.log(`Bit24 official authenticated contract PASS: pages=${lastPage}; total=${allMarkets.length}; active IRT priced markets=${activePriced.length}`);
  } else {
    console.log("Bit24 official authenticated contract SKIPPED: BIT24_API_KEY is not configured in CI");
  }

  const kifpool = await request(
    "https://kifpool.me/api/graphql",
    {
      method: "POST",
      headers: {
        accept: "application/json",
        "content-type": "application/json",
        origin: "https://kifpool.me",
        referer: "https://kifpool.me/markets",
        "user-agent": "DigiArz-readonly-contract-check/1.0"
      },
      body: JSON.stringify({
        operationName: "headerCoins",
        variables: { search: "", offset: 0, limit: 2000 },
        extensions: {
          persistedQuery: {
            version: 1,
            sha256Hash: "bb149e99c1d2da2ca162085286128da78a9bd3936198e47e28028e20961f6f3c"
          }
        }
      })
    },
    "Kifpool headerCoins GraphQL"
  );
  assert.ok(!Array.isArray(kifpool?.errors) || kifpool.errors.length === 0,
    `Kifpool GraphQL errors: ${JSON.stringify(kifpool?.errors ?? []).slice(0, 500)}`);
  console.log("Kifpool live fields:", JSON.stringify({ topLevelKeys: Object.keys(kifpool || {}), dataKeys: Object.keys(kifpool?.data || {}), coinListKeys: Object.keys(kifpool?.data?.coinList || {}), errors: kifpool?.errors }));
  const coins = kifpool?.data?.coinList?.coins;
  assert.ok(Array.isArray(coins) && coins.length > 0, "Kifpool data.coinList.coins is missing or empty");
  const priced = coins.filter((coin) => /^\d+(?:\.\d+)?$/.test(String(coin?.priceSellIRT ?? "")));
  assert.ok(priced.length > 0, "Kifpool coins do not expose decimal-string priceSellIRT");
  const kifpoolDecimals = priced.map(coin => ({ symbol: String(coin?.symbol ?? ""), value: String(coin.priceSellIRT), fraction: String(coin.priceSellIRT).split(".")[1] ?? "" }));
  const kifpoolScales = kifpoolDecimals.map(item => item.fraction.length);
  const significantScales = kifpoolDecimals.map(item => item.fraction.replace(/0+$/, "").length);
  const overScaleSamples = kifpoolDecimals.filter(item => item.fraction.length > 10).slice(0, 12).map(({ symbol, value }) => ({ symbol, value }));
  console.log(`Kifpool price precision audit: max_fractional_digits=${Math.max(...kifpoolScales)}; raw_over_10=${kifpoolScales.filter(scale => scale > 10).length}; max_nontrailing_fractional_digits=${Math.max(...significantScales)}; significant_over_10=${significantScales.filter(scale => scale > 10).length}; sampled_prices=${kifpoolScales.length}`);
  console.log("Kifpool >10-digit raw price samples:", JSON.stringify(overScaleSamples));
  console.log(`Kifpool live contract PASS: ${coins.length} coins; ${priced.length} with priceSellIRT`);
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
