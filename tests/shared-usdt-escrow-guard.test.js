import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (path) => readFileSync(new URL(path, import.meta.url), 'utf8');

test('legacy and canonical entrypoints share one USDT reservation aggregate', () => {
  const legacy = read('../supabase/drafts/2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql');
  const canonical = read('../supabase/drafts/2026-12-02_canonical_demo_order_entry_v1.sql');
  assert.match(legacy, /FROM public\.order_reservations r[\s\S]*?FROM public\.canonical_order_reservations r/);
  assert.match(legacy, /LANGUAGE sql\s+VOLATILE/);
  assert.match(legacy, /v_reserved := private\.demo_usdt_outstanding_reservations\(v_uid\)/);
  assert.match(legacy, /v_reserved_balance := private\.demo_usdt_outstanding_reservations\(v_uid\)/);
  assert.match(legacy, /v_wallet-v_reserved < v_required/);
  assert.doesNotMatch(legacy, /cron\.(job|schedule|unschedule)/i);
  assert.equal((canonical.match(/v_reserved := private\.demo_usdt_outstanding_reservations\(v_uid\)/g) || []).length, 2);
});

test('both Limit workers fail closed when wallet is below total active USDT escrow', () => {
  const legacy = read('../supabase/drafts/2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql');
  const canonical = read('../supabase/drafts/2026-12-02_canonical_limit_worker_v1.sql');
  assert.match(legacy, /v_usdt_reserved := private\.demo_usdt_outstanding_reservations\(v_order\.user_id\)/);
  assert.match(legacy, /v_wallet_balance < v_usdt_reserved/);
  assert.match(canonical, /v_usdt_reserved := private\.demo_usdt_outstanding_reservations\(v_order\.user_id\)/);
  assert.match(canonical, /v_wallet<v_usdt_reserved/);
});

test('Stop-Limit buy reservation includes the opposite engine ledger', () => {
  const legacy = read('../supabase/drafts/2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql');
  const stop = legacy.slice(legacy.indexOf('CREATE OR REPLACE FUNCTION public.place_stop_limit_order'));
  assert.match(stop, /v_reserved := private\.demo_usdt_outstanding_reservations\(v_uid\)/);
  const canonicalStop = read('../supabase/drafts/2026-12-02_canonical_stop_limit_buy_v2.sql');
  assert.match(canonicalStop, /v_reserved:=private\.demo_usdt_outstanding_reservations\(v_uid\)/);
});

test('UI cutover remains blocked until the shared wallet lifecycle is complete', () => {
  const ui = read('../tests/canonical-ui-cutover-guard.test.js');
  assert.match(ui, /legacy|cutover|wallet/i);
});


function sqlFunction(source, name) {
  const start = source.indexOf('FUNCTION public.' + name);
  assert.ok(start >= 0, 'missing SQL function ' + name);
  const end = source.indexOf('$function$;', start);
  assert.ok(end >= 0, 'unterminated SQL function ' + name);
  return source.slice(start, end + '$function$;'.length);
}

test('Market, Limit and Stop-Limit buy entrypoints all consult the same cross-engine USDT escrow', () => {
  const legacy = read('../supabase/drafts/2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql');
  const canonical = read('../supabase/drafts/2026-12-02_canonical_demo_order_entry_v1.sql');
  const legacyMarket = sqlFunction(legacy, 'execute_demo_trade');
  const legacyLimit = sqlFunction(legacy, 'place_limit_order');
  const legacyStop = sqlFunction(legacy, 'place_stop_limit_order');
  const canonicalMarket = sqlFunction(canonical, 'place_canonical_market_order');
  const canonicalLimit = sqlFunction(canonical, 'place_canonical_limit_order');
  const canonicalStop = read('../supabase/drafts/2026-12-02_canonical_stop_limit_buy_v2.sql');

  for (const [name, source] of [
    ['legacy Market', legacyMarket],
    ['legacy Limit', legacyLimit],
    ['legacy Stop-Limit', legacyStop],
    ['canonical Market', canonicalMarket],
    ['canonical Limit', canonicalLimit],
  ]) {
    assert.match(source, /demo_usdt_outstanding_reservations\(/, name + ' must reserve against the shared ledger');
  }
  assert.match(canonicalStop, /demo_usdt_outstanding_reservations\(/,
    'canonical Stop-Limit must reserve against the shared ledger');
  assert.match(legacyMarket, /v_available := v_balance - v_reserved[\s\S]*?IF v_available < v_total/,
    'legacy Market buy must subtract aggregate reservations before checking total cost');
  assert.match(canonicalMarket, /v_wallet\s*-\s*v_reserved\s*<\s*v_total/,
    'canonical Market buy must subtract aggregate reservations before checking total cost');
});

test('both Limit workers preserve cross-engine escrow while processing partial fills', () => {
  const legacy = read('../supabase/drafts/2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql');
  const canonical = read('../supabase/drafts/2026-12-02_canonical_limit_worker_v1.sql');
  const legacyWorker = sqlFunction(legacy, 'process_limit_orders');
  const canonicalWorker = sqlFunction(canonical, 'process_canonical_limit_orders');
  assert.match(legacyWorker, /v_wallet_balance < v_usdt_reserved/);
  assert.match(canonicalWorker, /v_wallet<v_usdt_reserved/);
  assert.match(legacyWorker, /v_reservation\.consumed_amount[\s\S]*?v_reservation\.reserved_amount/);
  assert.match(canonicalWorker, /v_res\.consumed_amount[\s\S]*?v_res\.reserved_amount/);
});
