'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync(
  'supabase/functions/sync-iran-exchange-assets/index.ts',
  'utf8'
);

test('catalog sync requires the RPC response body to be exactly boolean true', {
  todo: 'Pending the separately approved Edge Function security-code fix'
}, () => {
  const guardStart = source.indexOf('const adminCheck = await fetch(');
  const exchangeLoop = source.indexOf('for (const ex of EXCHANGES)', guardStart);
  assert.ok(guardStart >= 0 && exchangeLoop > guardStart, 'admin RPC precedes provider loop');

  const guard = source.slice(guardStart, exchangeLoop);
  assert.match(guard, /await adminCheck\.json\(\)/, 'RPC response body is parsed');
  assert.match(guard, /adminResult\s*!==\s*true/, 'only exact boolean true is authorized');
  assert.match(guard, /status:\s*403/, 'all non-true results fail closed with 403');
});

test('catalog sync does not start provider fetches before the authorization decision', () => {
  const guardStart = source.indexOf('const adminCheck = await fetch(');
  const exchangeLoop = source.indexOf('for (const ex of EXCHANGES)', guardStart);
  assert.ok(guardStart >= 0 && exchangeLoop > guardStart);
  const beforeLoop = source.slice(guardStart, exchangeLoop);
  assert.match(beforeLoop, /if\s*\(!adminCheck\.ok\)/, 'HTTP errors are rejected');
});
