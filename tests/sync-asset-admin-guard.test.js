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
