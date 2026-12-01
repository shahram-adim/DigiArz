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
  const bit24 = await request(
    "https://pro.bit24.cash/api/v3/markets",
    { headers: { accept: "application/json", "user-agent": "DigiArz-readonly-contract-check/1.0" } },
    "Bit24 markets"
  );
  const bit24Rows = Array.isArray(bit24) ? bit24
    : [bit24?.results, bit24?.data?.results, bit24?.data, bit24?.markets].find(Array.isArray) || [];
  assert.ok(bit24Rows.length > 0, `Bit24 payload has no recognized market array; top-level keys=${Object.keys(bit24 || {}).join(",")}; sample=${JSON.stringify(bit24).slice(0, 1200)}`);
  const firstMarket = bit24Rows[0];
  console.log("Bit24 live fields:", JSON.stringify({ keys: Object.keys(firstMarket || {}), base_coin: firstMarket?.base_coin, quote_coin: firstMarket?.quote_coin, market_24h_information: firstMarket?.market_24h_information, margin_order_status: firstMarket?.margin_order_status, bot_order_status: firstMarket?.bot_order_status, is_active: firstMarket?.is_active, status: firstMarket?.status, irt_statuses: bit24Rows.filter(m => String(m?.quote_coin?.symbol ?? "").toUpperCase() === "IRT").slice(0, 8).map(m => ({market_name:m.market_name, each_price:m.each_price, margin_order_status:m.margin_order_status, bot_order_status:m.bot_order_status, is_active:m.is_active, market_status:m.market_status})) }));
  const bit24Irt = bit24Rows.filter((m) =>
    String(m?.quote_coin_symbol ?? m?.quote_coin?.symbol ?? "").trim().toUpperCase() === "IRT"
    && /^\\d+(?:\\.\\d+)?$/.test(String(m?.each_price ?? m?.last_price ?? ""))
    && /[1-9]/.test(String(m?.each_price ?? m?.last_price ?? ""))
  );
  assert.ok(bit24Irt.length > 0, "Bit24 has no positive IRT market with decimal-string price");
  let authenticatedActiveCount = null;
  if (process.env.BIT24_API_KEY) {
    const assets = await request("https://rest.bit24.cash/pro/capi/v1/wallet/assets", {
      headers: { "X-BIT24-APIKEY": process.env.BIT24_API_KEY, "Content-Type": "application/x-www-form-urlencoded" }
    }, "Bit24 authenticated wallet assets");
    assert.ok(Array.isArray(assets?.asset), "Bit24 authenticated asset[] response missing");
    authenticatedActiveCount = assets.asset.flatMap(a => Array.isArray(a?.markets) ? a.markets : [])
      .filter(m => String(m?.quote_coin_symbol ?? "").toUpperCase() === "IRT" && (m?.is_active === 1 || m?.is_active === "1" || m?.is_active === true)).length;
    assert.ok(authenticatedActiveCount > 0, "Bit24 authenticated endpoint returned no active IRT markets");
    console.log("Bit24 authoritative active IRT market metadata PASS:", authenticatedActiveCount);
  } else console.log("Bit24 authenticated active-market contract SKIPPED: BIT24_API_KEY is not configured in CI");
  const lastPage = Number.parseInt(String(bit24?.data?.last_page ?? ""), 10);
  const totalRows = Number.parseInt(String(bit24?.data?.total_data ?? ""), 10);
  assert.ok(Number.isInteger(lastPage) && lastPage >= 1 && lastPage <= 20, "Bit24 last_page metadata invalid");
  const remainingPages = await Promise.all(Array.from({ length: lastPage - 1 }, async (_, index) => {
    const pageNumber = index + 2;
    const page = await request(`https://pro.bit24.cash/api/v3/markets?page=${pageNumber}`,
      { headers: { accept: "application/json", "user-agent": "DigiArz-readonly-contract-check/1.0" } },
      `Bit24 markets page ${pageNumber}`);
    assert.ok(Array.isArray(page?.data?.results) && page.data.current_page === pageNumber,
      `Bit24 page ${pageNumber} pagination contract mismatch`);
    return page.data.results;
  }));
  const allMarkets = [...bit24Rows, ...remainingPages.flat()];
  assert.equal(allMarkets.length, totalRows, "Bit24 all-page result count differs from total_data");
  const allActiveIrt = allMarkets.filter((m) =>
    String(m?.quote_coin?.symbol ?? "").trim().toUpperCase() === "IRT"
    && /^\d+(?:\.\d+)?$/.test(String(m?.each_price ?? ""))
    && /[1-9]/.test(String(m?.each_price ?? ""))
  );
  assert.ok(allActiveIrt.length > 0, "Bit24 has no active positive IRT markets across all pages");
  console.log(`Bit24 public price contract PASS: pages=${lastPage}; total=${allMarkets.length}; positive IRT prices=${allActiveIrt.length}; authenticated active IRT metadata=${authenticatedActiveCount ?? "not checked"}`);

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
  console.log(`Kifpool live contract PASS: ${coins.length} coins; ${priced.length} with priceSellIRT`);
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
