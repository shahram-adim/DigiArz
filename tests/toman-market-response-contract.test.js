'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

let responsePromise;
const responseContract = () => responsePromise ??= import('../supabase/functions/refresh-toman-market-prices/response.mjs');

test('reports complete price and history success explicitly while preserving legacy fields', async () => {
  const { buildTomanRefreshSuccessResponse } = await responseContract();
  const result = buildTomanRefreshSuccessResponse({
    pricesSaved: 12,
    duplicateRowsDropped: 2,
    historySaved: 12,
    updatedAt: '2026-12-05T10:00:00.000Z',
    sources: { nobitex: { ok: true, count: 12 } },
  });
  assert.equal(result.success, true);
  assert.equal(result.saved, 12);
  assert.equal(result.prices_saved, 12);
  assert.equal(result.history_saved, 12);
  assert.equal(result.history_status, 'saved');
  assert.equal(result.history_complete, true);
  assert.equal(result.duplicate_rows_dropped, 2);
});

test('distinguishes current-price success from history failure', async () => {
  const { buildTomanRefreshSuccessResponse } = await responseContract();
  const result = buildTomanRefreshSuccessResponse({
    pricesSaved: 8,
    historySaved: 0,
    historyWarning: 'history RPC unavailable',
    updatedAt: '2026-12-05T10:00:00.000Z',
    sources: { wallex: { ok: true, count: 8 } },
  });
  assert.equal(result.success, true);
  assert.equal(result.prices_saved, 8);
  assert.equal(result.history_saved, 0);
  assert.equal(result.history_status, 'failed');
  assert.equal(result.history_complete, false);
  assert.equal(result.history_warning, 'history_write_failed');
  assert.equal(JSON.stringify(result).includes('history RPC unavailable'), false);
});

test('marks cache hits as skipped rather than implying a fresh history write', async () => {
  const { buildTomanRefreshSuccessResponse } = await responseContract();
  const result = buildTomanRefreshSuccessResponse({
    cached: true,
    updatedAt: '2026-12-05T10:00:00.000Z',
  });
  assert.equal(result.success, true);
  assert.equal(result.cached, true);
  assert.equal(result.prices_saved, 0);
  assert.equal(result.history_saved, 0);
  assert.equal(result.history_status, 'skipped_cached');
  assert.equal(result.history_complete, false);
});

test('Edge Function uses the explicit contract and keeps current-price upsert fail-closed', () => {
  const source = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/index.ts'), 'utf8');
  const contract = fs.readFileSync(path.join(__dirname, '../supabase/functions/refresh-toman-market-prices/response.mjs'), 'utf8');
  assert.match(source, /buildTomanRefreshSuccessResponse/);
  assert.match(source, /historyWarning/);
  assert.match(contract, /history_status/);
  assert.match(contract, /history_complete/);
  assert.ok(source.includes('if (!writeResponse.ok)'));
  assert.ok(source.includes('return json({ success: false, error:'));
  assert.ok(source.includes('current_price_write_failed'));
  assert.ok(source.includes('market_cache_read_failed'));
  assert.ok(!source.includes('error.message : String(error)'));
  assert.ok(source.includes('return json({ success: false, error: safeError }, 502)'));
});


test('market UI reports history failure and cache skips instead of claiming a complete save', () => {
  const page = fs.readFileSync(path.join(__dirname, '../index.html'), 'utf8');
  assert.match(page, /data\.history_status\s*\|\|\s*'unknown'/);
  assert.match(page, /historyStatus\s*===\s*'failed'/);
  assert.match(page, /historyStatus\s*===\s*'skipped_cached'/);
  assert.match(page, /historyStatus\s*!==\s*'saved'/);
  assert.match(page, /موفقیت کامل تأیید نیست/);
  assert.match(page, /data\.prices_saved/);
  assert.match(page, /data\.history_warning/);
});
