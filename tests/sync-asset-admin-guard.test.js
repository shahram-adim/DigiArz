'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync(
  'supabase/functions/sync-iran-exchange-assets/index.ts',
  'utf8'
);

test('catalog sync parses the admin RPC body and requires exact boolean true', () => {
  const guardStart = source.indexOf('const adminCheck = await fetch(');
  const exchangeLoop = source.indexOf('for (const ex of EXCHANGES)', guardStart);
  assert.ok(guardStart >= 0 && exchangeLoop > guardStart, 'admin RPC precedes provider loop');

  const guard = source.slice(guardStart, exchangeLoop);
  assert.match(guard, /if\s*\(!adminCheck\.ok\)/, 'HTTP errors are rejected');
  assert.match(guard, /await adminCheck\.json\(\)/, 'RPC response body is parsed');
  assert.match(guard, /adminResult\s*!==\s*true/, 'only exact boolean true is authorized');
  assert.match(guard, /catch\s*\{[\s\S]*status:\s*403/, 'malformed response fails closed');
  assert.match(guard, /if\s*\(adminResult\s*!==\s*true\)[\s\S]*status:\s*403/, 'false and non-true values return 403');
});

test('catalog sync completes authorization before any provider iteration', () => {
  const guardStart = source.indexOf('const adminCheck = await fetch(');
  const parseBody = source.indexOf('await adminCheck.json()', guardStart);
  const exactTrueGuard = source.indexOf('if (adminResult !== true)', parseBody);
  const exchangeLoop = source.indexOf('for (const ex of EXCHANGES)', guardStart);
  assert.ok(guardStart >= 0 && parseBody > guardStart);
  assert.ok(exactTrueGuard > parseBody);
  assert.ok(exchangeLoop > exactTrueGuard, 'provider iteration follows exact-true authorization');
});


test('admin authorization guard executes fail-closed behavior for real response cases', async () => {
  const guardStart = source.indexOf('const adminCheck = await fetch(');
  const guardEnd = source.indexOf('const results:', guardStart);
  assert.ok(guardStart >= 0 && guardEnd > guardStart, 'authorization guard boundaries exist');
  const guardSource = source.slice(guardStart, guardEnd).replace('let adminResult: unknown;', 'let adminResult;');

  const runGuard = async (response) => {
    let authorizationCalls = 0;
    let providerCalls = 0;
    let databaseWrites = 0;
    const fetchMock = async (url, options) => {
      authorizationCalls += 1;
      assert.ok(url.endsWith('/rest/v1/rpc/is_current_user_super_admin'), 'calls only the admin authorization RPC');
      assert.equal(options.method, 'POST');
      assert.equal(options.headers.Authorization, 'Bearer test-user-token');
      return response;
    };
    class MockResponse {
      static json(body, init) { return { status: init.status, body }; }
    }
    const execute = new Function('fetch', 'Response', 'supabaseUrl', 'anonKey', 'auth', 'provider', 'write',
      'return (async () => {' + guardSource + '\nawait provider(); await write(); return { status: 200, authorized: true }; })();');
    const result = await execute(
      fetchMock,
      MockResponse,
      'https://example.supabase.co',
      'anon-key',
      'Bearer test-user-token',
      async () => { providerCalls += 1; },
      async () => { databaseWrites += 1; }
    );
    assert.equal(authorizationCalls, 1, 'exactly one authorization RPC call is made');
    return { result, providerCalls, databaseWrites };
  };

  for (const [label, response] of [
    ['HTTP failure', { ok: false, json: async () => true }],
    ['malformed JSON', { ok: true, json: async () => { throw new Error('bad JSON'); } }],
    ['false', { ok: true, json: async () => false }],
    ['null', { ok: true, json: async () => null }],
    ['string true', { ok: true, json: async () => 'true' }],
  ]) {
    const denied = await runGuard(response);
    assert.equal(denied.result.status, 403, label + ' denies access');
    assert.equal(denied.providerCalls, 0, label + ' makes zero provider calls');
    assert.equal(denied.databaseWrites, 0, label + ' makes zero database writes');
  }

  const allowed = await runGuard({ ok: true, json: async () => true });
  assert.deepEqual(allowed.result, { status: 200, authorized: true }, 'only boolean true authorizes access');
  assert.equal(allowed.providerCalls, 1, 'authorized path may proceed to provider work');
  assert.equal(allowed.databaseWrites, 1, 'authorized path may proceed to database writes');
});

test('catalog sync keeps caller authorization separate from service-role writes', () => {
  const guardStart = source.indexOf('const adminCheck = await fetch(');
  const parseBody = source.indexOf('await adminCheck.json()', guardStart);
  const exactTrueGuard = source.indexOf('if (adminResult !== true)', parseBody);
  const exchangeLoop = source.indexOf('for (const ex of EXCHANGES)', exactTrueGuard);
  const privilegedWrite = source.indexOf('/rest/v1/exchange_asset_observations', exchangeLoop);

  assert.ok(guardStart >= 0 && parseBody > guardStart && exactTrueGuard > parseBody);
  assert.match(source.slice(guardStart, parseBody), /apikey:\s*anonKey/);
  assert.match(source.slice(guardStart, parseBody), /Authorization:\s*auth/);
  assert.ok(exchangeLoop > exactTrueGuard, 'provider iteration follows authorization');
  assert.ok(privilegedWrite > exactTrueGuard, 'service-role table writes follow authorization');
  assert.match(source.slice(privilegedWrite - 500, privilegedWrite + 500), /Authorization:\s*`Bearer \$\{serviceKey\}`/);
});
