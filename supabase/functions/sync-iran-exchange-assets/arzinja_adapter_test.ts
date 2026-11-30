import { fetchAllArzinjaMarkets, parseArzinjaMarket } from "./arzinja_adapter.ts";
import { extractExchangeObservations } from "./provider_extraction.ts";

function assert(condition: unknown, message: string): asserts condition { if (!condition) throw new Error(message); }

Deno.test("parses official Arzinja P2P market with matcher-safe English name and explicit three-part status", () => {
  const parsed = parseArzinjaMarket({ BTCIRT: {
    pair:"BTCIRT", baseAsset:"BTC", quoteAsset:"IRT", faBaseAsset:"بیت کوین", enBaseAsset:"Bitcoin", baseAssetSlug:"bitcoin",
    faQuoteAsset:"تومان", buyStatus:1, sellStatus:1, exchangeStatus:1,
  }});
  assert(parsed !== null, "official sample market should parse");
  assert(parsed.market_symbol === "BTCIRT" && parsed.base_symbol === "BTC" && parsed.quote_symbol === "IRT", "pair identity changed");
  assert(parsed.asset_name === "Bitcoin", "English canonical matcher name missing");
  assert(parsed.asset_slug === "bitcoin", "CoinGecko-compatible base asset slug missing");
  assert(parsed.is_active, "all three affirmative P2P status fields should activate");
});

Deno.test("Arzinja P2P market requires all explicit status fields", () => {
  const missing = parseArzinjaMarket({ ETHIRT: { pair:"ETHIRT",baseAsset:"ETH",quoteAsset:"IRT",buyStatus:1,sellStatus:1 } });
  const otcOnly = parseArzinjaMarket({ SOLIRT: { pair:"SOLIRT",baseAsset:"SOL",quoteAsset:"IRT",buyStatus:1,sellStatus:1,exchangeStatus:0 } });
  assert(missing?.is_active === false, "missing status must fail closed");
  assert(otcOnly?.is_active === false, "non-active exchangeStatus must fail closed");
});

Deno.test("Arzinja rejects malformed pair wrappers and inconsistent identities", () => {
  assert(parseArzinjaMarket({ BTCIRT: { pair:"ETHIRT",baseAsset:"BTC",quoteAsset:"IRT" } }) === null, "wrapper/pair mismatch must reject");
  assert(parseArzinjaMarket({ BTCIRT: { pair:"BTCIRT",baseAsset:"BTC",quoteAsset:"BTC" } }) === null, "same base/quote must reject");
});

Deno.test("Arzinja pagination fetches every P2P page and preserves provider_type", async () => {
  const seen: string[] = [];
  const fetcher: typeof fetch = async (input) => {
    const url = String(input); seen.push(url);
    const page = Number(new URL(url).searchParams.get("page"));
    const rows = page === 1
      ? [{BTCIRT:{pair:"BTCIRT",baseAsset:"BTC",quoteAsset:"IRT",buyStatus:1,sellStatus:1,exchangeStatus:1}}]
      : [{ETHIRT:{pair:"ETHIRT",baseAsset:"ETH",quoteAsset:"IRT",buyStatus:1,sellStatus:1,exchangeStatus:1}}];
    return Response.json({success:true,result:rows,pagination:{total:2,count:1,per_page:1,current_page:page,total_pages:2}});
  };
  const rows = await fetchAllArzinjaMarkets({url:"https://api-v2.arzinja.app/api/v1/services/market/all-market",perPage:1,fetcher});
  assert(rows.length === 2, "both pages must be returned");
  assert(seen.every(url => new URL(url).searchParams.get("provider_type") === "p2p"), "every request must explicitly select P2P");
  assert(seen.length === 2, "exactly two pages should be fetched");
});

Deno.test("Arzinja pagination rejects incomplete or changing catalogs", async () => {
  let calls = 0;
  const fetcher: typeof fetch = async () => {
    calls++;
    return Response.json({success:true,result:[{BTCIRT:{pair:"BTCIRT",baseAsset:"BTC",quoteAsset:"IRT"}}],pagination:{total:2,count:1,per_page:1,current_page:calls,total_pages:2}});
  };
  let failed = false;
  try { await fetchAllArzinjaMarkets({url:"https://api-v2.arzinja.app/api/v1/services/market/all-market",perPage:1,fetcher}); }
  catch { failed = true; }
  assert(failed, "changing/incomplete page metadata must fail closed");
});

Deno.test("extracts Arzinja's result array into P2P observations", () => {
  const rows = extractExchangeObservations(
    {id:"arzinja",url:"https://api-v2.arzinja.app/api/v1/services/market/all-market",kind:"arzinja"},
    {success:true,result:[
      {BTCIRT:{pair:"BTCIRT",baseAsset:"BTC",quoteAsset:"IRT",faBaseAsset:"بیت کوین",enBaseAsset:"Bitcoin",buyStatus:1,sellStatus:1,exchangeStatus:1}},
      {ETHIRT:{pair:"ETHIRT",baseAsset:"ETH",quoteAsset:"IRT",faBaseAsset:"اتریوم",enBaseAsset:"Ethereum",buyStatus:1,sellStatus:0,exchangeStatus:1}},
    ]},
  );
  assert(rows.length === 2, "both markets should be observed");
  assert(rows.find(x=>x.market_symbol==="BTCIRT")?.is_active === true, "active P2P market lost");
  assert(rows.find(x=>x.market_symbol==="ETHIRT")?.is_active === false, "one-sided market must remain inactive");
  const btc = rows.find(x=>x.market_symbol==="BTCIRT");
  assert(btc?.asset_name === "Bitcoin", "matcher-safe English name missing");
  assert(((btc?.source_payload as Record<string, unknown>).BTCIRT as Record<string, unknown>).faBaseAsset === "بیت کوین", "Persian source name must remain auditable");
});
