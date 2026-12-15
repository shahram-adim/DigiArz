'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/index.ts', 'utf8');

test('catalog sync requires exact boolean true from admin RPC before provider iteration', () => {
  const start = source.indexOf('const adminCheck = await fetch(');
  const parsed = source.indexOf('await adminCheck.json()', start);
  const exactTrue = source.indexOf('if (adminResult !== true)', parsed);
  const loop = source.indexOf('for (const ex of EXCHANGES)', start);
  assert.ok(start >= 0 && parsed > start && exactTrue > parsed && loop > exactTrue);
  const guard = source.slice(start, loop);
  assert.ok(guard.includes('catch {'));
  assert.ok(guard.includes('status: 403'));
});
