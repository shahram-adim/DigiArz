'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const read = (name) => JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'docs', 'schema-baseline', name), 'utf8'));

test('live schema forensic baseline artifacts are complete and internally consistent', () => {
  const tables = read('LIVE_TABLES_POLICIES_TRIGGERS_2026-12-08.json');
  const functions = read('LIVE_FUNCTION_DEFINITIONS_2026-12-08.json');
  const acl = read('LIVE_ACL_DEFAULTS_EXTENSIONS_SEQUENCES_DEPENDENCIES_2026-12-08.json');
  const advanced = read('LIVE_TYPES_VIEWS_EVENT_TRIGGERS_ROUTINE_DEPENDENCIES_2026-12-08.json');
  const grants = read('LIVE_ROLE_MEMBERSHIPS_EXPANDED_GRANTS_2026-12-08.json');

  assert.equal(tables.tables.length, 36);
  assert.equal(tables.policies.length, 21);
  assert.equal(tables.triggers.length, 5);
  assert.equal(functions.functions.length, 56);
  assert.equal(advanced.types.length, 38);
  assert.equal(advanced.views.length, 2);
  assert.equal(advanced.event_triggers.length, 6);
  assert.equal(acl.extensions.length, 7);
  assert.equal(acl.sequences.length, 4);
  assert.equal(grants.roles.length, 15);
  assert.equal(grants.memberships.length, 21);
  assert.equal(grants.expanded_relation_grants.length, 611);
  assert.equal(grants.expanded_function_grants.length, 136);
  assert.equal(grants.expanded_schema_grants.length, 10);
  assert.equal(grants.expanded_type_grants.length, 76);

  const wallet = tables.tables.find((table) => table.schema === 'public' && table.name === 'wallets');
  assert.ok(wallet, 'public.wallets must be present in the captured baseline');
  const columns = Object.fromEntries(wallet.columns.map((column) => [column.name, column]));
  assert.equal(columns.balance_usdt.default, '200');
  assert.equal(columns.balance_irr.default, '500000000');
  assert.equal(columns.balance_irr.type, 'numeric(24,0)');

  assert.ok(advanced.event_triggers.every((trigger) => trigger.owner === 'supabase_admin'));
  assert.ok(advanced.event_triggers.every((trigger) => trigger.enabled !== 'D'));
  assert.ok(functions.functions.every((fn) => typeof fn.definition === 'string' && fn.definition.length > 0));
});
