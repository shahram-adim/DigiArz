'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');

let providersPromise;
const providers = () => providersPromise ??= import('../supabase/functions/refresh-toman-market-prices/approved-providers.mjs');

test('Bit24 public order-book parser preserves exact decimal strings and rejects unsafe books', async () => {
  const { parseBit24OrderBook, parseJsonNumericTokensAsStrings } = await providers();
  const raw = '{"data":{"buy_orders":[{"price":"22013033278","amount":"0.0957061"},{"price":22007555161,"amount":0.077515}],"sell_orders":[{"price":"22040329769","amount":"0.00000288"},{"price":22042844022,"amount":0.1135061}]}}';
  const parsed = parseBit24OrderBook(parseJsonNumericTokensAsStrings(raw));
  assert.equal(parsed.bestBid.price, '22013033278');
  assert.equal(parsed.bestBid.amount, '0.0957061');
  assert.equal(parsed.bestAsk.price, '22040329769');
  assert.equal(parsed.bestAsk.amount, '0.00000288');
  assert.equal(parsed.bids.length, 2);
  assert.equal(parsed.asks.length, 2);
  assert.equal(parsed.freshnessVerified, false);
  assert.equal(parsed.tickSizeVerified, false);

  for (const invalid of [
    { data: { buy_orders: [], sell_orders: [{ price: '2', amount: '1' }] } },
    { data: { buy_orders: [{ price: '1', amount: '1' }], sell_orders: [] } },
    { data: { buy_orders: [{ price: 'bad', amount: '1' }], sell_orders: [{ price: '2', amount: '1' }] } },
    { data: { buy_orders: [{ price: '1', amount: '0' }], sell_orders: [{ price: '2', amount: '1' }] } },
    { data: { buy_orders: [{ price: '2', amount: '1' }], sell_orders: [{ price: '2', amount: '1' }] } },
    { data: { buy_orders: [{ price: '3', amount: '1' }], sell_orders: [{ price: '2', amount: '1' }] } },
    { data: { buy_orders: [{ price: '1', amount: '1' }, { price: '2', amount: '1' }], sell_orders: [{ price: '3', amount: '1' }] } },
    { data: { buy_orders: [{ price: '1', amount: '1' }], sell_orders: [{ price: '3', amount: '1' }, { price: '2', amount: '1' }] } },
  ]) assert.throws(() => parseBit24OrderBook(invalid));
});

test('Bitpin Toman parser requires an active market, exact fresh ticker, valid tick precision, and a non-crossed two-sided book', async () => {
  const { parseBitpinTomanMarkets } = await providers();
  const now = 1765000000000;
  const catalog = [{ base_symbol: 'BTC', coingecko_id: 'bitcoin', match_status: 'matched', is_active: true }];
  const markets = { status: 200, body: [
    { symbol: 'BTC_IRT', base: 'BTC', quote: 'IRT', tradable: true, suspended: false, price_precision: 0, base_amount_precision: 8 },
    { symbol: 'ETH_IRT', base: 'ETH', quote: 'IRT', tradable: false, suspended: false, price_precision: 0, base_amount_precision: 8 },
    { symbol: 'SOL_USDT', base: 'SOL', quote: 'USDT', tradable: true, suspended: false, price_precision: 2, base_amount_precision: 4 },
  ] };
  const tickers = { status: 200, body: [
    { symbol: 'BTC_IRT', price: '3145737420', high: '3200000000', low: '3100000000', timestamp: now / 1000 },
    { symbol: 'ETH_IRT', price: '100000000', timestamp: now / 1000 },
  ] };
  const books = { BTC_IRT: { status: 200, body: {
    bids: [['3140000000', '0.05']], asks: [['3150000000', '0.01']],
  } } };
  const rows = parseBitpinTomanMarkets(markets, tickers, books, catalog, new Date(now).toISOString(), now);
  assert.equal(rows.length, 1);
  assert.equal(rows[0].exchange, 'bitpin');
  assert.equal(rows[0].asset_symbol, 'BTC');
  assert.equal(rows[0].price_toman, '3145737420');
  assert.equal(rows[0].bid_toman, '3140000000');
  assert.equal(rows[0].ask_toman, '3150000000');
  assert.equal(rows[0].high_24h_toman, '3200000000');
  const duplicateMarkets = { status: 200, body: [
    ...markets.body,
    { ...markets.body[0], price_precision: 1 },
  ] };
  assert.throws(() => parseBitpinTomanMarkets(duplicateMarkets, tickers, books, catalog,
    new Date(now).toISOString(), now), /no fresh, active, two-sided/);
  const duplicateTickers = { status: 200, body: [
    ...tickers.body,
    { ...tickers.body[0], price: '3145737421' },
  ] };
  assert.throws(() => parseBitpinTomanMarkets(markets, duplicateTickers, books, catalog,
    new Date(now).toISOString(), now), /no fresh, active, two-sided/);
  assert.throws(() => parseBitpinTomanMarkets(markets, tickers, books, [
    ...catalog,
    { base_symbol: 'BTC', coingecko_id: 'wrapped-bitcoin', match_status: 'matched', is_active: true },
  ], new Date(now).toISOString(), now), /no fresh, active, two-sided/);
  assert.throws(() => parseBitpinTomanMarkets(markets, tickers, {
    BTC_IRT: { status: 200, body: { bids: [['3150000000', '1']], asks: [['3140000000', '1']] } },
  }, catalog, new Date(now).toISOString(), now), /no fresh, active, two-sided/);
  assert.throws(() => parseBitpinTomanMarkets(markets, tickers, {
    BTC_IRT: { status: 200, body: { bids: [['3140000000', '0']], asks: [['3150000000', '1']] } },
  }, catalog, new Date(now).toISOString(), now), /no fresh, active, two-sided/);
  assert.throws(() => parseBitpinTomanMarkets(markets, tickers, {
    BTC_IRT: { status: 200, body: { bids: [['bad', '1'], ['3140000000', '1']], asks: [['3150000000', '1']] } },
  }, catalog, new Date(now).toISOString(), now), /no fresh, active, two-sided/);
  const stale = { status: 200, body: [{ symbol: 'BTC_IRT', price: '3145737420', timestamp: (now - 121000) / 1000 }] };
  assert.throws(() => parseBitpinTomanMarkets(markets, stale, books, catalog, new Date(now).toISOString(), now), /no fresh, active, two-sided/);
});

test('Wallex markets require positive two-sided prices and nonzero side counts', async () => {
  const { hasWallexTradableMarket, decimalStringOrNull } = await providers();
  const valid = {
    bidPrice: '987654321.12345678901234567890',
    askPrice: '987654322.00000000000000000001',
    bidCount: '3',
    askCount: '2',
  };
  assert.equal(hasWallexTradableMarket(valid), true);
  assert.equal(decimalStringOrNull(valid.bidPrice, { positive: true }), '987654321.12345678901234567890');
  for (const invalid of [
    { ...valid, bidPrice: undefined },
    { ...valid, askPrice: undefined },
    { ...valid, bidPrice: '0' },
    { ...valid, askPrice: '-1' },
    { ...valid, bidPrice: '988000000', askPrice: '987000000' },
    { ...valid, bidPrice: '987654322', askPrice: '987654322' },
    { ...valid, bidCount: undefined },
    { ...valid, askCount: undefined },
    { ...valid, bidCount: '0' },
    { ...valid, askCount: '0' },
    { ...valid, bidCount: '1.5' },
    { ...valid, askCount: 'not-a-count' },
    null,
  ]) assert.equal(hasWallexTradableMarket(invalid), false);
});
 
test('Nobitex market is eligible only with a fresh two-sided public order book', async () => {
  const { hasNobitexTradableOrderBook } = await providers();
  const now = 1765000000000;
  const valid = { status: 'ok', BTCIRT: {
    lastUpdate: String(now - 5000), bids: [['900', '1']], asks: [['901', '2']],
  } };
  assert.equal(hasNobitexTradableOrderBook(valid, 'BTCIRT', now), true);
  assert.equal(hasNobitexTradableOrderBook({ ...valid, BTCIRT: { ...valid.BTCIRT, asks: [] } }, 'BTCIRT', now), false);
  assert.equal(hasNobitexTradableOrderBook({ ...valid, BTCIRT: { ...valid.BTCIRT, bids: [] } }, 'BTCIRT', now), false);
  assert.equal(hasNobitexTradableOrderBook({ ...valid, BTCIRT: { ...valid.BTCIRT, bids: [['0', '1']] } }, 'BTCIRT', now), false);
  assert.equal(hasNobitexTradableOrderBook({ ...valid, BTCIRT: { ...valid.BTCIRT, asks: [['901', '0']] } }, 'BTCIRT', now), false);
  assert.equal(hasNobitexTradableOrderBook({ ...valid, BTCIRT: { ...valid.BTCIRT, bids: [['bad', '1']] } }, 'BTCIRT', now), false);
  assert.equal(hasNobitexTradableOrderBook({ ...valid, BTCIRT: { ...valid.BTCIRT, asks: [['901']] } }, 'BTCIRT', now), false);
  assert.equal(hasNobitexTradableOrderBook({ ...valid, BTCIRT: { ...valid.BTCIRT, lastUpdate: String(now - 121000) } }, 'BTCIRT', now), false);
  assert.equal(hasNobitexTradableOrderBook({ status: 'error', BTCIRT: valid.BTCIRT }, 'BTCIRT', now), false);
  assert.equal(hasNobitexTradableOrderBook(valid, 'BTC-USDT', now), false);
});

test('decimal parsing preserves exact provider strings and rejects invalid or negative prices', async () => {
  const { decimalStringOrNull } = await providers();
  assert.equal(decimalStringOrNull('001234.56007800', { positive: true }), '1234.56007800');
  assert.equal(decimalStringOrNull('0.00000001', { positive: true }), '0.00000001');
  assert.equal(decimalStringOrNull('0', { positive: true }), null);
  assert.equal(decimalStringOrNull('-1.25', { positive: true }), null);
  assert.equal(decimalStringOrNull('1e-8', { positive: true }), null);
  assert.equal(decimalStringOrNull('1,234,567.89', { positive: true }), '1234567.89');
  assert.equal(decimalStringOrNull('1,2', { positive: true }), null);
  assert.equal(decimalStringOrNull('12,34.56', { positive: true }), null);
  assert.equal(decimalStringOrNull('1,,234', { positive: true }), null);
});

test('rial to toman scaling shifts the decimal point exactly without floating point conversion', async () => {
  const { rialToTomanString } = await providers();
  assert.equal(rialToTomanString('123456789012345678.9'), '12345678901234567.89');
  assert.equal(rialToTomanString('12.34'), '1.234');
  assert.equal(rialToTomanString('1'), '0.1');
  assert.equal(rialToTomanString('0'), null);
});

test('Bit24 adapter accepts active IRT markets only and preserves exact each_price strings', async () => {
  const { parseBit24Markets, parseBit24ActiveMarkets, parseBit24PublicMarkets } = await providers();
  const activeMarkets = parseBit24ActiveMarkets({ success: true, data: { asset: [{
    balance: '987654321.123456789',
    available_balance: '123456789.987654321',
    in_orders: '42',
    markets: [
      { base_coin_symbol: 'BTC', quote_coin_symbol: 'IRT', is_active: 1 },
      { base_coin_symbol: 'SOL', quote_coin_symbol: 'IRT', is_active: 0 },
      { base_coin_symbol: 'ETH', quote_coin_symbol: 'USDT', is_active: 1 },
    ],
  }] } });
  assert.deepEqual([...activeMarkets], ['BTC:IRT']);
  assert.equal([...activeMarkets].some(value => /balance|available_balance|in_orders/i.test(value)), false);
  const rows = parseBit24Markets({ success: true, data: { results: [
    { base_coin: { symbol: 'BTC', fa_name: 'بیت‌کوین', name: 'Bitcoin' }, quote_coin: { symbol: 'IRT' }, each_price: '987654321.123456789', margin_order_status: { index: 0 }, bot_order_status: { index: 0 }, market_24h_information: { change_percent: '-1.25', quote_volume: '123456', max_price: '1000000000', min_price: '900000000' } },
    { base_coin: { symbol: 'ETH' }, quote_coin: { symbol: 'USDT' }, each_price: '3000' },
    { base_coin: { symbol: 'SOL' }, quote_coin: { symbol: 'IRT' }, each_price: '20', margin_order_status: { index: 1 }, bot_order_status: { index: 1 } },
  ] } }, '2026-12-01T00:00:00.000Z', activeMarkets);
  assert.equal(rows.length, 1);
  assert.equal(rows[0].exchange, 'bit24');
  assert.equal(rows[0].asset_symbol, 'BTC');
  assert.equal(rows[0].price_toman, '987654321.123456789');
  assert.equal(rows[0].change_24h_pct, '-1.25');
  assert.equal(rows[0].volume_24h_toman, '123456');
  assert.equal(rows[0].high_24h_toman, '1000000000');
  assert.equal(rows[0].low_24h_toman, '900000000');
  assert.equal(rows[0].asset_name_fa, 'بیت‌کوین');
  assert.equal(rows[0].bid_toman, null);
  assert.equal(rows[0].ask_toman, null);
  assert.throws(() => parseBit24Markets({ data: { results: [{ base_coin: { symbol: 'SOL' }, quote_coin: { symbol: 'IRT' }, each_price: '20' }] } }, 'now', new Set()), /no valid active IRT/);
  assert.throws(() => parseBit24ActiveMarkets({ success: true, data: { asset: [{ markets: [{ base_coin_symbol: 'BTC', quote_coin_symbol: 'IRT', is_active: 0 }] }] } }), /no active IRT markets/);
  assert.throws(() => parseBit24ActiveMarkets({ success: true, asset: [{ markets: [{ base_coin_symbol: 'BTC', quote_coin_symbol: 'IRT', is_active: 1 }] }] }), /missing data\.asset/);
});


test('Bit24 public market adapter needs no API key and preserves exact IRT ticker strings', async () => {
  const { parseBit24PublicMarkets } = await providers();
  const rows = parseBit24PublicMarkets({ data: { results: [
    { base_coin: { symbol: 'BTC', fa_name: 'بیت‌کوین', name: 'Bitcoin' }, quote_coin: { symbol: 'IRT' }, is_active: 1, each_price: '987654321.123456789', market_24h_information: { change_percent: '-1.25', quote_volume: '123456', max_price: '1000000000', min_price: '900000000' } },
    { base_coin: { symbol: 'ETH' }, quote_coin: { symbol: 'USDT' }, is_active: 1, each_price: '3000' },
    { base_coin: { symbol: 'SOL' }, quote_coin: { symbol: 'IRT' }, is_active: 0, each_price: '20' },
    { base_coin: { symbol: 'DOGE' }, quote_coin: { symbol: 'IRT' }, is_active: 1, each_price: '0' },
    { base_coin: { symbol: 'XRP' }, quote_coin: { symbol: 'IRT' }, each_price: '50000' },
    { base_coin: { symbol: 'BNB' }, quote_coin: { symbol: 'IRT' }, is_active: null, each_price: '90000000' },
    { base_coin: { symbol: 'PI' }, quote_coin: { symbol: 'IRT' }, is_active: '0', each_price: '1000' },
  ] } }, '2026-12-01T00:00:00.000Z', [
    { base_symbol: 'BTC', coingecko_id: 'bitcoin', match_status: 'matched', is_active: true },
    { base_symbol: 'SOL', coingecko_id: 'solana', match_status: 'matched', is_active: true },
    { base_symbol: 'DOGE', coingecko_id: 'dogecoin', match_status: 'matched', is_active: true },
    { base_symbol: 'XRP', coingecko_id: 'ripple', match_status: 'matched', is_active: true },
    { base_symbol: 'BNB', coingecko_id: 'binancecoin', match_status: 'matched', is_active: true },
    { base_symbol: 'PI', coingecko_id: 'pi-network', match_status: 'matched', is_active: true },
  ]);
  assert.equal(rows.length, 1);
  assert.deepEqual(rows.map(row => row.asset_symbol), ['BTC']);
  assert.equal(rows[0].asset_symbol, 'BTC');
  assert.throws(() => parseBit24PublicMarkets({ data: { results: [
    { base_coin: { symbol: 'XRP' }, quote_coin: { symbol: 'IRT' }, each_price: '50000' },
    { base_coin: { symbol: 'BNB' }, quote_coin: { symbol: 'IRT' }, is_active: null, each_price: '90000000' },
    { base_coin: { symbol: 'PI' }, quote_coin: { symbol: 'IRT' }, is_active: '0', each_price: '1000' },
  ] } }, 'now', [
    { base_symbol: 'XRP', coingecko_id: 'ripple', match_status: 'matched', is_active: true },
    { base_symbol: 'BNB', coingecko_id: 'binancecoin', match_status: 'matched', is_active: true },
    { base_symbol: 'PI', coingecko_id: 'pi-network', match_status: 'matched', is_active: true },
  ]), /no uniquely matched active IRT markets/);
  assert.equal(rows[0].price_toman, '987654321.123456789');
  assert.equal(rows[0].asset_name_fa, 'بیت‌کوین');
  assert.equal(rows[0].change_24h_pct, '-1.25');
  assert.equal(rows[0].volume_24h_toman, '123456');
  assert.throws(() => parseBit24PublicMarkets({ data: { results: [] } }, 'now'), /missing data\.results/);
});


test('Kifpool price feed fails closed until priceSellIRT precision/tick-size is verified', async () => {
  const { parseKifpoolCoins } = await providers();
  assert.throws(() => parseKifpoolCoins({ data: { coinList: { coins: [
    { symbol: 'BTC', priceSellIRT: '123456.123456789', priceChangePercent: '0.25', name: 'Bitcoin' },
  ] } } }, [
    { base_symbol: 'BTC', coingecko_id: 'bitcoin', match_status: 'matched' },
  ], '2026-12-01T00:00:00.000Z'), /precision\/tick-size contract is unverified/);
});

test('Kifpool adapter rejects malformed GraphQL payloads and never falls back to symbol-only matching', async () => {
  const { parseKifpoolCoins } = await providers();
  assert.throws(() => parseKifpoolCoins({ errors: [{ message: 'bad query' }] }, [], 'now'), /invalid persisted GraphQL/);
  assert.throws(() => parseKifpoolCoins({ data: { coinList: { coins: [{ symbol: 'BTC', priceSellIRT: '1' }] } } }, [], 'now'), /no valid prices/);
});

test('Kifpool adapter rejects symbols mapped to multiple canonical asset IDs', async () => {
  const { parseKifpoolCoins } = await providers();
  assert.throws(() => parseKifpoolCoins(
    { data: { coinList: { coins: [{ symbol: 'ABC', priceSellIRT: '1' }] } } },
    [
      { base_symbol: 'ABC', coingecko_id: 'asset-one', match_status: 'matched' },
      { base_symbol: 'ABC', coingecko_id: 'asset-two', match_status: 'matched' },
    ],
    'now',
  ), /no valid prices/);
});

test('Edge Function queries only matched Kifpool assets and paginates the full mapping catalog', () => {
  const fs = require('node:fs');
  const path = require('node:path');
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  assert.match(source, /match_status", "eq\.matched"/);
  assert.match(source, /coingecko_id", "not\.is\.null"/);
  assert.match(source, /Range: `\$\{offset\}-\$\{offset \+ 999\}`/);
  assert.ok(source.includes('Bit24 provider blocked: public feed lacks verified two-sided order book and exact tick-size contract'));
  assert.doesNotMatch(source, /fetchBit24\(fetchedAt, supabaseUrl, serviceHeaders\)/);
  assert.ok(source.includes('https://pro.bit24.cash/api/v3/markets'));
  assert.doesNotMatch(source, /BIT24_API_KEY|rest\.bit24\.cash\/asset\/capi/);
  assert.ok(source.includes('endpoint + "?per_page=100&page=1"'));
  assert.ok(source.includes("remainingPages.flat()"));
  assert.match(source, /fetchKifpool\(fetchedAt, supabaseUrl, serviceHeaders\)/);
  assert.match(source, /fetchBitpin\(fetchedAt, supabaseUrl, serviceHeaders\)/);
  assert.match(source, /\["nobitex", "wallex", "bitpin", "bit24", "kifpool"\]/);
  assert.match(source, /Bitpin matched-asset catalog is empty/);
  assert.match(source, /at least three independently valid matched IRT order books/);
  assert.doesNotMatch(source, /Number\(|Number\.isFinite/);
  assert.ok(source.includes('parseKifpoolGraphQLText(rawBody)'));
  assert.ok(source.includes('parseJsonNumericTokensAsStrings(await response.text())'));
  assert.ok(source.includes('https://apiv2.nobitex.ir/v3/orderbook/all'));
  assert.ok(source.includes('stats?.isClosed !== false'));
  assert.ok(source.includes('hasNobitexTradableOrderBook(orderbooks, asset + "IRT")'));
});

test('Toman market UI displays the four owner-approved providers and prioritizes their Persian asset names', () => {
  const fs = require('node:fs');
  const path = require('node:path');
  const html = fs.readFileSync(path.join(__dirname, '../index.html'), 'utf8');
  assert.ok(html.includes('منابع پایش قیمت این بخش: نوبیتکس، والکس، بیت‌۲۴ و کیف پول من.'));
  assert.ok(html.includes('کیف پول من فعلاً فقط منبع قیمت است'));
  assert.ok(html.includes('منبع معامله‌پذیر محسوب نمی‌شود'));
  assert.ok(html.includes('const namePriority={nobitex:1,wallex:2,bit24:3,kifpool:4};'));
  assert.ok(html.includes("const priority=namePriority[String(r.exchange||'').toLowerCase()]||0;"));
  assert.doesNotMatch(html, /قیمت‌ها از فیدهای عمومی نوبیتکس، والکس و بیت‌پین دریافت می‌شوند/);
  assert.doesNotMatch(html, /const priority=r\.exchange==='bitpin'/);
});


test('super-admin RPC authorization fails closed for ordinary users, errors, and malformed payloads', async () => {
  const { isSuperAdminRpcResult } = await providers();
  assert.equal(isSuperAdminRpcResult(true, true), true);
  assert.equal(isSuperAdminRpcResult(true, false), false);
  assert.equal(isSuperAdminRpcResult(true, null), false);
  assert.equal(isSuperAdminRpcResult(false, true), false);
  assert.equal(isSuperAdminRpcResult(false, false), false);
});

test('Toman refresh checks canonical super-admin authorization before any provider fan-out', () => {
  const fs = require('node:fs');
  const path = require('node:path');
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  const guard = source.indexOf('/rpc/is_current_user_super_admin');
  const deny = source.indexOf('Super administrator access required');
  const fanout = source.indexOf('Promise.allSettled([');
  assert.ok(guard >= 0 && deny > guard && fanout > deny, 'admin guard must run before provider fan-out');
  assert.match(source, /isSuperAdminRpcResult\(adminCheck\.ok, adminCheckPayload\)/);
});


test('Kifpool raw JSON parser preserves the exact numeric token for priceSellIRT', async () => {
  const { parseKifpoolGraphQLText, decimalStringOrNull } = await providers();
  const raw = '{"data":{"coinList":{"coins":[{"symbol":"BTC","priceSellIRT":3.483840000000000312345678901234567890},{"symbol":"ETH","priceSellIRT":"0.12345678901234567890"},{"symbol":"X","priceSellIRT":1e-8}]}},"note":"priceSellIRT is mentioned in text only"}';
  const parsed = parseKifpoolGraphQLText(raw);
  const coins = parsed.data.coinList.coins;
  assert.equal(coins[0].priceSellIRT, '3.483840000000000312345678901234567890');
  assert.equal(coins[1].priceSellIRT, '0.12345678901234567890');
  assert.equal(coins[2].priceSellIRT, '1e-8');
  assert.equal(decimalStringOrNull(coins[0].priceSellIRT, { positive: true }), '3.483840000000000312345678901234567890');
  assert.equal(decimalStringOrNull(coins[2].priceSellIRT, { positive: true }), null);
  assert.throws(() => parseKifpoolGraphQLText('{"priceSellIRT":1,}'), SyntaxError);
});


test('all provider JSON numeric tokens are preserved as decimal strings without altering quoted text', async () => {
  const { parseJsonNumericTokensAsStrings, decimalStringOrNull } = await providers();
  const raw = '{"lastPrice":123456789.12345678901234567890,"quoteVolume":1e-8,"active":1,"note":"price 123456789.12345678901234567890 and \\\"quoted\\\""}';
  const parsed = parseJsonNumericTokensAsStrings(raw);
  assert.equal(parsed.lastPrice, '123456789.12345678901234567890');
  assert.equal(parsed.quoteVolume, '1e-8');
  assert.equal(parsed.active, '1');
  assert.equal(parsed.note, 'price 123456789.12345678901234567890 and "quoted"');
  assert.equal(decimalStringOrNull(parsed.lastPrice, { positive: true }), '123456789.12345678901234567890');
  assert.equal(decimalStringOrNull(parsed.quoteVolume, { positive: true }), null);
  assert.throws(() => parseJsonNumericTokensAsStrings('{"price":01}'), SyntaxError);
});


test('Toman refresh rows never blanket-label an execution without verified trade evidence', () => {
  const fs = require('node:fs');
  const path = require('node:path');
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  const makeRow = source.match(/function makeRow\\([\\s\\S]*?\\n}\\n/);
  assert.ok(makeRow, 'makeRow helper must remain inspectable');
  assert.doesNotMatch(makeRow[0], /trade_status|last_trade_at|last_trade_available/,
    'price snapshot creation must not fabricate execution status or trade timestamps');
  assert.doesNotMatch(source, /trade_status\\s*:\\s*["']last_trade_available["']/,
    'provider refresh must not blanket-label every price row as recently traded');
});
