'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync(
  'supabase/functions/sync-iran-exchange-assets/index.ts',
  'utf8'
);

test('catalog sync parses the admin RPC body and requires exact boolean true', () => {
  const start = source.indexOf('const adminCheck = await fetch(');
  const loop = source.indexOf('for (const ex of EXCHANGES)', start);
  assert.ok(start >= 0 && loop > start);
  const guard = source.slice(start, loop);
  assert.match(guard, /if\s*\(!adminCheck\.ok\)/);
  assert.match(guard, /await adminCheck\.json\(\)/);
  assert.match(guard, /adminResult\s*!==\s*true/);
  assert.match(guard, /catch\s*\{[\s\S]*status:\s*403/);
  assert.match(guard, /if\s*\(adminResult\s*!==\s*true\)[\s\S]*status:\s*403/);
});

test('authorization completes before provider iteration', () => {
  const start = source.indexOf('const adminCheck = await fetch(');
  const parsed = source.indexOf('await adminCheck.json()', start);
  const exactTrue = source.indexOf('if (adminResult !== true)', parsed);
  const loop = source.indexOf('for (const ex of EXCHANGES)', start);
  assert.ok(start >= 0 && parsed > start && exactTrue > parsed && loop > exactTrue);
});
