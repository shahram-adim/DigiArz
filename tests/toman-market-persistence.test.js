'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

let persistencePromise;
const persistence = () => persistencePromise ??= import('../supabase/functions/refresh-toman-market-prices/persistence.mjs');

test('deduplicates rows by the live exchange/asset/quote unique key and keeps the first row', async () => {
  const { dedupeTomanPriceRows } = await persistence();
  const first = { exchange: 'Nobitex', asset_symbol: 'btc', quote_currency: 'toman', price_toman: 100 };
  const duplicate = { exchange: 'nobitex', asset_symbol: 'BTC', quote_currency: 'TOMAN', price_toman: 101 };
  const separateExchange = { exchange: 'wallex', asset_symbol: 'BTC', quote_currency: 'TOMAN', price_toman: 102 };
  const separateQuote = { exchange: 'nobitex', asset_symbol: 'BTC', quote_currency: 'USDT', price_toman: 103 };
  const result = dedupeTomanPriceRows([first, duplicate, separateExchange, separateQuote]);
  assert.equal(result.rows.length, 3);
  assert.equal(result.duplicateCount, 1);
  assert.equal(result.rows[0], first);
  assert.equal(result.rows[1], separateExchange);
  assert.equal(result.rows[2], separateQuote);
});

test('rejects rows without a complete unique key instead of silently collapsing them', async () => {
  const { dedupeTomanPriceRows } = await persistence();
  assert.throws(() => dedupeTomanPriceRows([{ exchange: 'nobitex', asset_symbol: 'BTC' }]), /unique key/);
});

test('builds a PostgREST merge-duplicates request matching the current-price unique constraint', async () => {
  const { buildTomanPriceUpsertRequest } = await persistence();
  const rows = [{ exchange: 'nobitex', asset_symbol: 'BTC', quote_currency: 'TOMAN', price_toman: 123 }];
  const request = buildTomanPriceUpsertRequest('https://example.supabase.co', rows);
  const url = new URL(request.url);
  assert.equal(url.pathname, '/rest/v1/market_toman_prices');
  assert.equal(url.searchParams.get('on_conflict'), 'exchange,asset_symbol,quote_currency');
  assert.equal(request.headers.Prefer, 'resolution=merge-duplicates,return=minimal');
  assert.deepEqual(JSON.parse(request.body), rows);
  assert.throws(() => buildTomanPriceUpsertRequest('https://example.supabase.co', []), /At least one/);
});

test('provider summaries expose stable error codes without raw upstream messages', async () => {
  const { summarizeProviderResults } = await persistence();
  const summary = summarizeProviderResults([
    { status: 'fulfilled', value: [{}, {}] },
    { status: 'rejected', reason: new Error('Wallex HTTP 429 secret=do-not-log') },
    { status: 'rejected', reason: new Error('AbortError: request timed out') },
    { status: 'rejected', reason: new Error('invalid markets response') },
    { status: 'rejected', reason: new Error('Bit24 API key not configured') },
  ], ['nobitex', 'wallex', 'bitpin', 'other', 'bit24']);
  assert.deepEqual(summary, [
    { provider: 'nobitex', ok: true, count: 2 },
    { provider: 'wallex', ok: false, count: 0, error_code: 'http_429' },
    { provider: 'bitpin', ok: false, count: 0, error_code: 'timeout' },
    { provider: 'other', ok: false, count: 0, error_code: 'invalid_or_empty_response' },
    { provider: 'bit24', ok: false, count: 0, error_code: 'configuration_missing' },
  ]);
  assert.equal(JSON.stringify(summary).includes('do-not-log'), false);
});

test('the Edge Function handler uses the tested upsert and de-duplication helpers', () => {
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  assert.match(source, /buildTomanPriceUpsertRequest/);
  assert.match(source, /dedupeTomanPriceRows/);
  assert.match(source, /toman_market_provider_results/);
});

test('the refresh handler never deletes current-price rows from a partial provider snapshot', () => {
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  assert.doesNotMatch(source, /\bDELETE\b/i);
  assert.doesNotMatch(source, /current_price_cleanup/);
  assert.match(source, /Retain omitted rows/);
  assert.match(source, /old fetched_at values as stale/);
});


test('PostgreSQL fixture reproduces the deployed plain-insert 23505 and verifies the idempotent upsert path', () => {
  const sql = fs.readFileSync(path.join(__dirname, '../supabase/tests/toman_market_upsert_idempotency.sql'), 'utf8');
  assert.match(sql, /CONSTRAINT market_toman_prices_exchange_asset_symbol_quote_currency_key\s+UNIQUE \(exchange, asset_symbol, quote_currency\)/);
  assert.match(sql, /EXCEPTION WHEN unique_violation/);
  assert.match(sql, /RETURNED_SQLSTATE/);
  assert.match(sql, /v_sqlstate <> '23505'/);
  assert.match(sql, /ON CONFLICT \(exchange, asset_symbol, quote_currency\)/);
  assert.match(sql, /ROLLBACK;/);
});


test('history snapshots use the atomic service-role RPC instead of a read-then-insert pre-check', () => {
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  const candidate = fs.readFileSync(path.join(__dirname, '../supabase/drafts/2026-11-30_atomic_toman_history_writer.sql'), 'utf8');
  assert.match(source, /\/rest\/v1\/rpc\/record_toman_market_price_history/);
  assert.match(source, /p_rows:\s*historyRows/);
  assert.match(source, /p_recorded_at:\s*fetchedAt/);
  assert.doesNotMatch(source, /market_toman_price_history\?select=exchange,asset_symbol,recorded_at/);
  assert.match(source, /Number\.isSafeInteger\(historyInserted\)/);
  assert.match(candidate, /pg_advisory_xact_lock/);
  assert.match(candidate, /ORDER BY 1, 2/);
  assert.match(candidate, /recorded_at >= v_recorded_at - INTERVAL '6 hours'/);
  assert.match(candidate, /REVOKE ALL ON FUNCTION public\.record_toman_market_price_history\(jsonb, timestamptz\) FROM PUBLIC, anon, authenticated;/);
  assert.match(candidate, /GRANT EXECUTE ON FUNCTION public\.record_toman_market_price_history\(jsonb, timestamptz\) TO service_role;/);
});

test('workflow runs the two-session Toman history race against disposable PostgreSQL', () => {
  const workflow = fs.readFileSync(path.join(__dirname, '../.github/workflows/exact-decimal-tests.yml'), 'utf8');
  assert.match(workflow, /Run atomic Toman history writer concurrency regression/);
  assert.match(workflow, /toman_market_history_atomicity\.sh/);
});


test('history writer expands JSON arrays with PostgreSQL-compatible ordinality syntax', () => {
  const candidate = fs.readFileSync(path.join(__dirname, '../supabase/drafts/2026-11-30_atomic_toman_history_writer.sql'), 'utf8');
  assert.ok(candidate.includes('FROM pg_catalog.jsonb_array_elements(p_rows) WITH ORDINALITY AS item(value, ordinality)'));
  assert.ok(candidate.includes('CROSS JOIN LATERAL pg_catalog.jsonb_to_record(item.value) AS r('));
  assert.ok(candidate.includes('item.ordinality'));
  assert.equal(candidate.includes('jsonb_to_recordset(p_rows) WITH ORDINALITY'), false);
});


test('Bit24 parser accepts only crypto assets quoted in IRT and normalizes the documented Toman quote', async () => {
  const { parseBit24TomanMarkets } = await persistence();
  const fetchedAt = '2026-12-24T00:00:00.000Z';
  const rows = parseBit24TomanMarkets({
    success: true,
    data: { results: [
      { base_coin: { symbol: 'BTC', name: 'Bitcoin', fa_name: 'بیت‌کوین', coin_type: 0 }, quote_coin: { symbol: 'IRT', name: 'Toman', coin_type: 1 }, each_price: '9000000000', market_24h_information: { last_price: '9000000001', max_price: '9100000000', min_price: '8900000000', change_percent: '1.2', quote_volume: '12345' } },
      { base_coin: { symbol: 'USD', coin_type: 1 }, quote_coin: { symbol: 'IRT' }, each_price: '1' },
      { base_coin: { symbol: 'BTC', coin_type: 0 }, quote_coin: { symbol: 'USDT' }, each_price: '90000' },
      { base_coin: { symbol: 'BAD SYMBOL', coin_type: 0 }, quote_coin: { symbol: 'IRT' }, each_price: '100' },
    ] }
  }, fetchedAt);
  assert.equal(rows.length, 1);
  assert.equal(rows[0].exchange, 'bit24');
  assert.equal(rows[0].asset_symbol, 'BTC');
  assert.equal(rows[0].quote_currency, 'TOMAN');
  assert.equal(rows[0].price_toman, 9000000001);
  assert.equal(rows[0].bid_toman, null);
  assert.equal(rows[0].ask_toman, null);
  assert.equal(rows[0].fetched_at, fetchedAt);
});

test('Bit24 parser rejects malformed responses but accepts a valid empty pagination page', async () => {
  const { parseBit24TomanMarkets } = await persistence();
  assert.throws(() => parseBit24TomanMarkets({ success: false }, new Date().toISOString()), /invalid markets response/);
  assert.deepEqual(parseBit24TomanMarkets({ success: true, data: { results: [] } }, new Date().toISOString()), []);
});


test('Bit24 feed requires a server-side API key and is not wired to public client credentials', () => {
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  assert.match(source, /Deno\.env\.get\("BIT24_API_KEY"\)/);
  assert.match(source, /"X-BIT24-APIKEY": apiKey/);
  assert.match(source, /quote_coin_symbol", "IRT"/);
  assert.match(source, /fetchBit24\(fetchedAt, bit24ApiKey\)/);
});


test('Kifpool parser accepts only allowlisted crypto symbols and keeps unverified bid/ask empty', async () => {
  const { parseKifpoolTomanCoins } = await persistence();
  const payload = { data: { coinList: { coins: [
    { symbol: 'btc', priceSellIRT: '6500000000', priceBuyIRT: '6490000000', priceChangePercent: '1.25', name: 'بیت‌کوین', title: 'Bitcoin' },
    { symbol: 'ETH', priceSellIRT: 200000000, priceChangePercent: '-0.5' },
    { symbol: 'AALON', priceSellIRT: 120000, name: 'AALON stock' },
    { symbol: 'BTC', priceSellIRT: 0 },
  ] } } };
  const rows = parseKifpoolTomanCoins(payload, '2026-12-24T00:00:00.000Z', new Set(['BTC', 'ETH']));
  assert.equal(rows.length, 2);
  assert.equal(rows[0].price_toman, 6500000000);
  assert.equal(rows[0].bid_toman, null);
  assert.equal(rows[0].ask_toman, null);
  assert.equal(rows[0].quote_currency, 'TOMAN');
  assert.equal(rows[1].change_24h_pct, -0.5);
});

test('Kifpool parser fails closed on malformed payloads or an empty crypto allowlist', async () => {
  const { parseKifpoolTomanCoins } = await persistence();
  assert.throws(() => parseKifpoolTomanCoins({ errors: [{ message: 'bad query' }] }, '2026-12-24T00:00:00.000Z', new Set(['BTC'])), /invalid/);
  assert.throws(() => parseKifpoolTomanCoins({ data: { coinList: { coins: [] } } }, '2026-12-24T00:00:00.000Z', new Set()), /allowlist is empty/);
});


test('Kifpool refresh uses the canonical active crypto catalog and is isolated as a read-only price provider', () => {
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  assert.match(source, /async function fetchKifpool/);
  assert.match(source, /\/rest\/v1\/crypto_assets\?select=symbol&is_active=eq\.true/);
  assert.match(source, /parseKifpoolTomanCoins/);
  assert.doesNotMatch(source, /fetchKifpool\(fetchedAt, supabaseUrl, serviceHeaders\)/);
  assert.match(source, /Kifpool Toman endpoint is unverified/);
  assert.match(source, /"kifpool"\]/);
  const persistence = fs.readFileSync(path.join(__dirname, "../supabase/functions/refresh-toman-market-prices/persistence.mjs"), "utf8");
  assert.match(persistence, /bid_toman:\s*null/);
  assert.match(persistence, /ask_toman:\s*null/);
});
