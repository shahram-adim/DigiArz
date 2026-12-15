'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync('supabase/functions/sync-iran-exchange-assets/index.ts', 'utf8');

test('catalog sync requires exact boolean true from admin RPC before provider iteration', () => {
  const start = source.indexOf('const adminCheck = await fetch(');
  const loop = source.indexOf('for (const ex of EXCHANGES)', start);
  assert.ok(start >= 0 && loop > start);
  const guard = source.slice(start, loop);
  assert.match(guard, /if\\s*\\(!adminCheck\\.ok\\)/);
  assert.match(guard, /await adminCheck\\.json\\(\\)/);
  assert.match(guard, /adminResult\\s*!==\\s*true/);
  assert.match(guard, /catch\\s*\\{[\\s\\S]*status:\\s*403/);
});
