'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync(
  'supabase/functions/sync-iran-exchange-assets/index.ts',
  'utf8'
);

test('catalog sync currently checks HTTP status but does not validate RPC boolean body', () => {
  const guardStart = source.indexOf('const adminCheck = await fetch(');
  const exchangeLoop = source.indexOf('for (const ex of EXCHANGES)', guardStart);
  assert.ok(guardStart >= 0 && exchangeLoop > guardStart, 'admin RPC precedes provider loop');

  const guard = source.slice(guardStart, exchangeLoop);
  assert.match(guard, /if\s*\(!adminCheck\.ok\)/, 'HTTP errors are rejected');
  assert.doesNotMatch(guard, /await adminCheck\.json\(\)/, 'current code does not parse the RPC body');
  assert.doesNotMatch(guard, /adminResult\s*!==\s*true/, 'current code does not require exact true');
});

test('future fail-closed regression requirement: only exact boolean true may reach provider iteration', {
  todo: 'Pending explicit approval for the Edge Function security-code fix'
}, () => {
  const guardStart = source.indexOf('const adminCheck = await fetch(');
  const exchangeLoop = source.indexOf('for (const ex of EXCHANGES)', guardStart);
  assert.ok(guardStart >= 0 && exchangeLoop > guardStart, 'admin RPC precedes provider loop');

  const guard = source.slice(guardStart, exchangeLoop);
  assert.match(guard, /await adminCheck\.json\(\)/, 'RPC response body is parsed');
  assert.match(guard, /adminResult\s*!==\s*true/, 'only exact boolean true is authorized');
  assert.match(guard, /status:\s*403/, 'all non-true results fail closed with 403');
});
