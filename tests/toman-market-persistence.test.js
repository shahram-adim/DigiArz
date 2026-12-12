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

test('Wallex quote-only patch is allowlisted and cannot overwrite traded price or trade freshness', async () => {
  const { buildWallexQuoteOnlyPatch } = await persistence();
  const patch = buildWallexQuoteOnlyPatch(' aevo ', {
    lastTradePrice: null,
    tradeStatus: 'no_recent_trade',
    bid: 3994,
    ask: 8999,
  }, '2026-12-06T13:00:00.000Z');
  assert.deepEqual(patch, {
    exchange: 'wallex',
    asset_symbol: 'AEVO',
    quote_currency: 'TOMAN',
    bid_toman: 3994,
    ask_toman: 8999,
    quote_fetched_at: '2026-12-06T13:00:00.000Z',
    trade_status: 'no_recent_trade',
  });
  assert.equal('price_toman' in patch, false);
  assert.equal('fetched_at' in patch, false);
  assert.equal('last_trade_at' in patch, false);
  assert.throws(() => buildWallexQuoteOnlyPatch('AEVO', {
    lastTradePrice: 100,
    tradeStatus: 'last_trade_available',
    bid: 99,
    ask: 101,
  }, '2026-12-06T13:00:00.000Z'), /no-recent-trade/);
  assert.throws(() => buildWallexQuoteOnlyPatch('AEVO', {
    lastTradePrice: null,
    tradeStatus: 'no_recent_trade',
    bid: 99,
    ask: 101,
  }, 'not-a-date'), /valid quote timestamp/);
});

test('provider summaries expose stable error codes without raw upstream messages', async () => {
  const { summarizeProviderResults } = await persistence();
  const summary = summarizeProviderResults([
    { status: 'fulfilled', value: [{}, {}] },
    { status: 'rejected', reason: new Error('Wallex HTTP 429 secret=do-not-log') },
    { status: 'rejected', reason: new Error('AbortError: request timed out') },
    { status: 'rejected', reason: new Error('invalid markets response') },
  ], ['nobitex', 'wallex', 'bitpin', 'other']);
  assert.deepEqual(summary, [
    { provider: 'nobitex', ok: true, count: 2 },
    { provider: 'wallex', ok: false, count: 0, error_code: 'http_429' },
    { provider: 'bitpin', ok: false, count: 0, error_code: 'timeout' },
    { provider: 'other', ok: false, count: 0, error_code: 'invalid_or_empty_response' },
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

test('Wallex quote-only patch rejects malformed symbols and nulls non-positive quote values', async () => {
  const { buildWallexQuoteOnlyPatch } = await persistence();
  const noTrade = { lastTradePrice: null, tradeStatus: 'no_recent_trade', bid: -1, ask: 0 };
  assert.throws(() => buildWallexQuoteOnlyPatch('../AEVO', noTrade, '2026-12-06T13:00:00.000Z'), /valid asset symbol/);
  const patch = buildWallexQuoteOnlyPatch('AEVO', noTrade, '2026-12-06T13:00:00.000Z');
  assert.equal(patch.bid_toman, null);
  assert.equal(patch.ask_toman, null);
  assert.deepEqual(Object.keys(patch).sort(), [
    'asset_symbol', 'ask_toman', 'bid_toman', 'exchange',
    'quote_currency', 'quote_fetched_at', 'trade_status',
  ].sort());
});

test('Wallex quote-only update request is a filtered PATCH with a strict quote-only body', async () => {
  const { buildWallexQuoteOnlyUpdateRequest } = await persistence();
  const request = buildWallexQuoteOnlyUpdateRequest('https://example.supabase.co', 'aevo', {
    lastTradePrice: null,
    tradeStatus: 'no_recent_trade',
    bid: 3994,
    ask: 8999,
  }, '2026-12-06T13:00:00.000Z');
  const url = new URL(request.url);
  assert.equal(request.method, 'PATCH');
  assert.equal(url.pathname, '/rest/v1/market_toman_prices');
  assert.equal(url.searchParams.get('exchange'), 'eq.wallex');
  assert.equal(url.searchParams.get('asset_symbol'), 'eq.AEVO');
  assert.equal(url.searchParams.get('quote_currency'), 'eq.TOMAN');
  assert.equal(request.headers.Prefer, 'return=representation');
  assert.deepEqual(JSON.parse(request.body), {
    bid_toman: 3994,
    ask_toman: 8999,
    quote_fetched_at: '2026-12-06T13:00:00.000Z',
    trade_status: 'no_recent_trade',
  });
  for (const forbidden of ['price_toman', 'fetched_at', 'last_trade_at', 'exchange', 'asset_symbol', 'quote_currency']) {
    assert.equal(forbidden in JSON.parse(request.body), false);
  }
  assert.throws(() => buildWallexQuoteOnlyUpdateRequest('https://example.supabase.co', 'AEVO', {
    lastTradePrice: 100,
    tradeStatus: 'last_trade_available',
    bid: 99,
    ask: 101,
  }, '2026-12-06T13:00:00.000Z'), /no-recent-trade/);
});


test('Wallex quote-only status is rendered separately from last-trade freshness in the Toman market UI', () => {
  const source = fs.readFileSync(path.join(__dirname, '../index.html'), 'utf8');
  assert.match(source, /from\('market_toman_prices'\)\.select\('exchange,asset_symbol,trade_status,last_trade_at,quote_fetched_at'\)/);
  assert.match(source, /معامله تازه ثبت نشده/);
  assert.match(source, /آخرین معامله:/);
  assert.match(source, /به‌روزرسانی Bid\/Ask:/);
  assert.match(source, /وضعیت آخرین معامله \/ قیمت‌های خریدوفروش/);
  assert.match(source, /tradeStatus==='no-trade'/);
});

test('Wallex quote-only PATCH requires exactly one updated row and rejects zero-row success', async () => {
  const { assertWallexQuoteOnlyPatchResult } = await persistence();
  const row = { exchange: 'wallex', asset_symbol: 'AEVO' };
  assert.equal(assertWallexQuoteOnlyPatchResult([row]), row);
  assert.throws(() => assertWallexQuoteOnlyPatchResult([]), /matched no existing market row/);
  assert.throws(() => assertWallexQuoteOnlyPatchResult([row, row]), /exactly one existing market row/);
});


test('Wallex quote-only outcome summary separates success, failures, and missing existing rows', async () => {
  const { summarizeWallexQuoteOnlyResults } = await persistence();
  const summary = summarizeWallexQuoteOnlyResults([
    { status: 'fulfilled', value: undefined },
    { status: 'rejected', reason: new Error('Wallex quote-only PATCH matched no existing market row') },
    { status: 'rejected', reason: new Error('Wallex quote-only PATCH must update exactly one existing market row') },
  ]);
  assert.deepEqual(summary, {
    requests: 3,
    succeeded: 1,
    failed: 2,
    noExistingRow: 1,
  });
  assert.deepEqual(summarizeWallexQuoteOnlyResults([]), {
    requests: 0,
    succeeded: 0,
    failed: 0,
    noExistingRow: 0,
  });
  assert.throws(() => summarizeWallexQuoteOnlyResults(null), /must be an array/);
});


test('trade execution time is never fabricated from the market refresh timestamp', () => {
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  const migration = fs.readFileSync(path.join(__dirname, '../supabase/migrations/20261206171426_wallex_quote_only_trade_status_corrective.sql'), 'utf8');
  const draft = fs.readFileSync(path.join(__dirname, '../supabase/drafts/2026-12-06_wallex_quote_only_trade_status.sql'), 'utf8');
  assert.doesNotMatch(source, /last_trade_at:\\s*fetchedAt/);
  assert.ok(source.includes('fetched_at: fetchedAt,'));
  assert.ok(migration.includes("check (trade_status in ('last_trade_available', 'no_recent_trade', 'unknown')) not valid"));
  assert.ok(draft.includes("check (trade_status in ('last_trade_available', 'no_recent_trade', 'unknown')) not valid"));
  for (const sql of [migration, draft]) {
    assert.ok(sql.includes('set last_trade_at = null'));
    assert.ok(sql.includes('where last_trade_at is not null'));
    assert.ok(sql.includes('and last_trade_at = fetched_at;'));
  }
  assert.doesNotMatch(migration, /update public\\.market_toman_prices[\\s\\S]*?set last_trade_at\\s*=\\s*fetched_at/i);
  assert.doesNotMatch(draft, /update public\\.market_toman_prices[\\s\\S]*?set last_trade_at\\s*=\\s*fetched_at/i);
});


test('Toman market UI surfaces failed Wallex quote-only refreshes instead of reporting full success', () => {
  const source = fs.readFileSync(path.join(__dirname, '../index.html'), 'utf8');
  assert.match(source, /wallex_quote_only_failed/);
  assert.match(source, /به‌روزرسانی مظنهٔ بدون معامله/);
  assert.match(source, /به‌روزرسانی مظنهٔ والکس ناموفق بود/);
});


test('scheduler authentication accepts only a configured non-empty token using constant-time comparison', async () => {
  const { isValidSchedulerToken } = await import('../supabase/functions/refresh-toman-market-prices/scheduler-auth.mjs');
  assert.equal(isValidSchedulerToken('cron-secret-value', 'cron-secret-value'), true);
  assert.equal(isValidSchedulerToken('wrong-secret-value', 'cron-secret-value'), false);
  assert.equal(isValidSchedulerToken('cron-secret-value', ''), false);
  assert.equal(isValidSchedulerToken('', 'cron-secret-value'), false);
  assert.equal(isValidSchedulerToken(null, 'cron-secret-value'), false);
  assert.equal(isValidSchedulerToken('short', 'cron-secret-value'), false);
});

test('Toman refresh accepts the dedicated scheduler header without removing normal user-session validation', () => {
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  assert.match(source, /x-digiarz-scheduler-token/);
  assert.match(source, /Deno\.env\.get\("DIGIARZ_CRON_SECRET"\)/);
  assert.match(source, /isValidSchedulerToken/);
  assert.match(source, /if \(!scheduledRequest\)/);
  assert.match(source, /\/auth\/v1\/user/);
});
