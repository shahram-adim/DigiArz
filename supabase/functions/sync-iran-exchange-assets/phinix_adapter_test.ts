import { parsePhinixMarket } from "./phinix_adapter.ts";
import { extractExchangeObservations } from "./provider_extraction.ts";

function assert(condition: unknown, message: string): asserts condition {
  if (!condition) throw new Error(message);
}

Deno.test("parses official Phinix public market identity and Persian base name", () => {
  const parsed = parsePhinixMarket({
    symbol: "BTCTMN", baseAsset: "BTC", quoteAsset: "TMN",
    faBaseAsset: "بیت کوین", faQuoteAsset: "تومان",
    stats: { lastPrice: "1323000001.00000000" },
  });
  assert(parsed !== null, "documented Phinix market should parse");
  assert(parsed.market_symbol === "BTCTMN", "provider market symbol must be preserved");
  assert(parsed.base_symbol === "BTC" && parsed.quote_symbol === "TMN", "base/quote must be preserved");
  assert(parsed.asset_name === "بیت کوین", "Persian base-asset name must be retained");
  assert(parsed.is_active === false, "undocumented/missing active flag must fail closed");
});

Deno.test("only explicit boolean Phinix active flags are accepted", () => {
  const active = parsePhinixMarket({ symbol:"ETHUSDT", baseAsset:"ETH", quoteAsset:"USDT", faBaseAsset:"اتریوم", is_active:true });
  const stringFlag = parsePhinixMarket({ symbol:"SOLUSDT", baseAsset:"SOL", quoteAsset:"USDT", faBaseAsset:"سولانا", is_active:"true" });
  assert(active?.is_active === true, "explicit boolean true should be active");
  assert(stringFlag?.is_active === false, "string true must not be coerced");
});

Deno.test("rejects incomplete or malformed Phinix market identities", () => {
  assert(parsePhinixMarket({ symbol:"BTC", baseAsset:"BTC", quoteAsset:"BTC" }) === null, "same base/quote must be rejected");
  assert(parsePhinixMarket({ symbol:"BTCTMN", baseAsset:"", quoteAsset:"TMN" }) === null, "missing base must be rejected");
});

Deno.test("extracts Phinix observations from the documented result.symbols envelope", () => {
  const rows = extractExchangeObservations(
    { id:"phinix", url:"https://api.phinix.ir/v1/markets", kind:"phinix" },
    { result: { symbols: {
      BTCTMN: { symbol:"BTCTMN", baseAsset:"BTC", quoteAsset:"TMN", faBaseAsset:"بیت کوین", faQuoteAsset:"تومان" },
      ETHUSDT: { symbol:"ETHUSDT", baseAsset:"ETH", quoteAsset:"USDT", faBaseAsset:"اتریوم", isActive:true },
    } } },
  );
  assert(rows.length === 2, "both documented market rows should be staged");
  assert(rows.find(x => x.market_symbol === "BTCTMN")?.quote_symbol === "TMN", "TMN must not be silently converted");
  assert(rows.find(x => x.market_symbol === "ETHUSDT")?.is_active === true, "explicit true should survive extraction");
  assert(rows.find(x => x.market_symbol === "BTCTMN")?.asset_name === "بیت کوین", "Persian name missing");
});
