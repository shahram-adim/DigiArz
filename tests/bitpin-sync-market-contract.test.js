'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync(
  require('node:path').join(__dirname, '../supabase/functions/sync-iran-exchange-assets/index.ts'),
  'utf8',
);

test('Bitpin catalog sync reads public markets, not ticker statistics', () => {
  assert.match(source, /id: "bitpin", url: "https:\/\/api\.bitpin\.org\/api\/v1\/mkt\/markets\//);
  assert.doesNotMatch(source, /id: "bitpin", url: "https:\/\/api\.bitpin\.ir\/api\/v1\/mkt\/tickers\//);
});

test('Bitpin observations fail closed unless market is explicitly tradable and not suspended', () => {
  assert.match(source, /\["is_active","active","enabled","isEnabled","tradable","status","state"\]/);
  assert.match(source, /\["suspended","is_suspended","isSuspended"\]/);
  assert.match(source, /exchange\.id === "bitpin" \? activeRaw === true && suspendedRaw === false/);
  assert.match(source, /source_payload: o/);
  assert.match(source, /base_symbol: base/);
});
