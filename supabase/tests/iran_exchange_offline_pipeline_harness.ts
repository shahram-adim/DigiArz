import { parseRaastinMarket } from "../functions/sync-iran-exchange-assets/raastin_adapter.ts";
import { parseSarrafexMarket } from "../functions/sync-iran-exchange-assets/sarrafex_adapter.ts";
import { parsePhinixMarket } from "../functions/sync-iran-exchange-assets/phinix_adapter.ts";
import { parseArzinjaMarket } from "../functions/sync-iran-exchange-assets/arzinja_adapter.ts";
import { extractExchangeObservations } from "../functions/sync-iran-exchange-assets/provider_extraction.ts";
import { upsertExchangeObservations, type ExchangeObservation } from "../functions/sync-iran-exchange-assets/postgrest_upsert.ts";
function assert(ok: unknown, message: string): asserts ok { if (!ok) throw new Error(message); }
const fixtures = [
 { exchange:"sarrafex", source_url:"https://api.sarrafex.com/Exchanger/query/market", payload:{symbol:"ADAUSDT",counterAssetId:"ADA",baseAssetId:"USDT",faName:"کاردانو",enName:"Cardano",canBuy:true,canSell:true} },
 { exchange:"raastin", source_url:"https://api.raastin.com/api/v1/market/symbols/", payload:{name:"BTCUSDT",asset:"BTC",base_asset:"USDT",enable:true} },
 { exchange:"phinix", source_url:"https://api.phinix.ir/v1/markets", payload:{symbol:"BTCTMN",baseAsset:"BTC",quoteAsset:"TMN",faBaseAsset:"بیت کوین",faQuoteAsset:"تومان"} },
 { exchange:"arzinja", source_url:"https://api-v2.arzinja.app/api/v1/market/all-market", payload:{BTCIRT:{pair:"BTCIRT",baseAsset:"BTC",quoteAsset:"IRT",faBaseAsset:"بیت کوین",enBaseAsset:"Bitcoin",baseAssetSlug:"bitcoin",faQuoteAsset:"تومان",buyStatus:1,sellStatus:1,exchangeStatus:1}} },
] as const;
const rows: ExchangeObservation[] = [];
for (const f of fixtures) {
 const parsed = f.exchange === "sarrafex" ? parseSarrafexMarket(f.payload) : f.exchange === "raastin" ? parseRaastinMarket(f.payload) : f.exchange === "phinix" ? parsePhinixMarket(f.payload) : parseArzinjaMarket(f.payload);
 assert(parsed, "fixed provider fixture rejected");
 const assetName = "asset_name" in parsed ? parsed.asset_name : null;
 const row: ExchangeObservation = {exchange:f.exchange,market_symbol:parsed.market_symbol,base_symbol:parsed.base_symbol,quote_symbol:parsed.quote_symbol,asset_name:assetName,source_url:f.source_url,source_payload:f.payload,is_active:parsed.is_active};
 let url="", init:RequestInit|undefined;
 const count=await upsertExchangeObservations({supabaseUrl:"https://offline-fixture.supabase.co",serviceKey:"offline-test-key",rows:[row],fetcher:async(u,i)=>{url=String(u);init=i;return new Response(null,{status:201});}});
 assert(count===1,`mocked PostgREST count mismatch: ${count}`);
 assert(url==="https://offline-fixture.supabase.co/rest/v1/exchange_asset_observations?on_conflict=exchange,market_symbol",`mocked PostgREST URL mismatch: ${url}`);
 assert(init?.method==="POST",`PostgREST method mismatch: ${init?.method}`);
 const prefer=new Headers(init?.headers).get("Prefer");
 const preferDirectives=new Set((prefer??"").split(",").map(value=>value.trim().toLowerCase()));
 assert(preferDirectives.has("resolution=merge-duplicates") && preferDirectives.has("return=minimal"),`PostgREST Prefer directives mismatch: actual=${JSON.stringify(prefer)} expected both resolution=merge-duplicates and return=minimal`);
 const sent=JSON.parse(String(init?.body)); assert(sent.length===1 && sent[0].source_payload,"raw provider payload lost before PostgREST");
 rows.push(row);
}

const bit24Source = {
  id: 77,
  market_name: "BTC/IRT",
  base_coin: { symbol: "BTC", name: "Bitcoin", fa_name: "بیت کوین", coin_type: 0 },
  quote_coin: { symbol: "IRT", name: "Toman", fa_name: "تومان", coin_type: 1 },
  margin_order_status: { index: 1, name: "فعال" },
  bot_order_status: { index: 1, name: "فعال" },
};
const bit24Rows = extractExchangeObservations(
  { id: "bit24", url: "https://rest.bit24.cash/pro/capi/v2/markets", kind: "bit24" },
  [bit24Source],
);
assert(bit24Rows.length === 1, "Bit24 fixture did not pass adapter-to-extraction");
assert(bit24Rows[0].market_symbol === "BTCIRT" && bit24Rows[0].base_symbol === "BTC" && bit24Rows[0].quote_symbol === "IRT", "Bit24 market identity mismatch");
assert(bit24Rows[0].asset_name === "بیت کوین", "Bit24 Persian name missing");
assert(bit24Rows[0].is_active === false, "Bit24 margin/bot flags must not imply Spot permission");
let bit24PostUrl = "", bit24Method = "";
let bit24Body: Record<string, unknown>[] = [];
const bit24Count = await upsertExchangeObservations({
  supabaseUrl: "https://offline-fixture.supabase.co",
  serviceKey: "offline-test-key",
  rows: bit24Rows,
  fetcher: async (url, init) => {
    bit24PostUrl = String(url);
    bit24Method = init?.method ?? "";
    bit24Body = JSON.parse(String(init?.body));
    return new Response(null, { status: 201 });
  },
});
assert(bit24Count === 1 && bit24Method === "POST", "Bit24 PostgREST staging failed");
assert(bit24PostUrl.endsWith("/rest/v1/exchange_asset_observations?on_conflict=exchange,market_symbol"), "Bit24 PostgREST conflict target mismatch");
assert(bit24Body.length === 1 && bit24Body[0].exchange === "bit24" && bit24Body[0].is_active === false, "Bit24 observation payload mismatch");
assert((bit24Body[0].source_payload as Record<string, unknown>).market_name === "BTC/IRT", "Bit24 source evidence was not preserved");
rows.push(...bit24Rows);


const futureKifpoolRows = extractExchangeObservations(
  { id: "kifpool", url: "https://kifpool.me/api/graphql", kind: "kifpool" },
  { data: { coinList: { coins: [
    { symbol: "NOVA", nameId: "nova-token", name: "Nova Token", faName: "نووا" },
  ] } } },
);
const futureBit24Rows = extractExchangeObservations(
  { id: "bit24", url: "https://rest.bit24.cash/pro/capi/v2/markets", kind: "bit24" },
  [{
    id: 9001, market_name: "NOVA/IRT",
    base_coin: { symbol: "NOVA", name: "Nova Token", fa_name: "نووا" },
    quote_coin: { symbol: "IRT", name: "Toman", fa_name: "تومان" },
  }],
);
const futureTabdealRows = extractExchangeObservations(
  { id: "tabdeal", url: "https://api1.tabdeal.org/r/api/v1/exchangeInfo", kind: "tabdeal" },
  [{
    symbol: "NOVAIRT", status: "TRADING", baseAsset: "NOVA",
    quoteAsset: "IRT", isSpotTradingAllowed: true,
  }],
);
const futureRows = [...futureKifpoolRows, ...futureBit24Rows, ...futureTabdealRows];
assert(futureRows.length === 3, "future NOVA listing should be discovered from all three provider fixtures");
for (const futureRow of futureRows) {
  let requestUrl = "";
  let requestBody: Record<string, unknown>[] = [];
  const persist = async () => upsertExchangeObservations({
    supabaseUrl: "https://offline-fixture.supabase.co",
    serviceKey: "offline-test-key",
    rows: [futureRow],
    fetcher: async (url, init) => {
      requestUrl = String(url);
      requestBody = JSON.parse(String(init?.body));
      return new Response(null, { status: 201 });
    },
  });
  assert(await persist() === 1, "future provider observation was not staged");
  assert(await persist() === 1, "repeated scheduled snapshot was not accepted idempotently");
  assert(requestUrl.endsWith("/exchange_asset_observations?on_conflict=exchange,market_symbol"), "future observation lost stable upsert conflict identity");
  assert(requestBody.length === 1 && requestBody[0].exchange === futureRow.exchange, "future source evidence changed during upsert");
}
rows.push(...futureRows);

const q=(v:string|null)=>v===null?"NULL":"\x27"+v.replaceAll("\x27","\x27\x27")+"\x27";
for(const r of rows) console.log("INSERT INTO public.exchange_asset_observations(exchange,market_symbol,base_symbol,quote_symbol,asset_name,source_url,source_payload,is_active) VALUES ("+[r.exchange,r.market_symbol,r.base_symbol,r.quote_symbol,r.asset_name,r.source_url].map(q).join(",") + "," + q(JSON.stringify(r.source_payload)) + "::jsonb," + (r.is_active?"TRUE":"FALSE") + ");");