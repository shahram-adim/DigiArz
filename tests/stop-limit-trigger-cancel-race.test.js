'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');

const read = (relativePath) => fs.readFileSync(path.join(__dirname, '..', relativePath), 'utf8');

function extractCancelStopLimit(source) {
  const match = source.match(
    /CREATE OR REPLACE FUNCTION\s+public\.cancel_stop_limit_order\s*\([\s\S]*?\)\s*RETURNS\s+jsonb[\s\S]*?AS\s+\$function\$[\s\S]*?\$function\$/i
  );
  assert.ok(match, 'captured cancel_stop_limit_order() definition not found');
  return match[0] + '\n';
}

const cancelStopSnapshot = read('supabase/tests/stop_limit_production_cancel_stop_limit_order_snapshot.sql');
const workerSnapshot = read('supabase/tests/stop_limit_production_worker_snapshot.sql');
const setup = read('supabase/tests/exact_decimal_stop_limit_trigger_cancel_race_setup.sql');
const raceScript = read('supabase/tests/exact_decimal_stop_limit_trigger_cancel_race.sh');
const verify = read('supabase/tests/exact_decimal_stop_limit_trigger_cancel_race_verify.sql');
const workflow = read('.github/workflows/exact-decimal-tests.yml');

test('captured Production Stop-Limit cancellation function matches the live fingerprint', () => {
  const definition = extractCancelStopLimit(cancelStopSnapshot);
  assert.equal(createHash('md5').update(definition).digest('hex'), '82cedc2c442b0c826a8684044aed5f8d');
  assert.match(definition, /SECURITY DEFINER/i);
  assert.match(definition, /SET search_path TO ''/i);
});

test('two-session trigger/cancel race uses disposable fixtures and captured Production worker', () => {
  assert.match(setup, /Disposable PostgreSQL 17 CI fixture only/);
  assert.match(setup, /pg_sleep\(2\)/);
  assert.match(workerSnapshot, /md5\(pg_get_functiondef\(\.\.\.\)\): 66357ab4a2247019f22a8b6ab6eac6fe/);
  assert.match(raceScript, /digiarz_stop_trigger_worker/);
  assert.match(raceScript, /wait_event_type='Lock'/);
  assert.match(raceScript, /digiarz_stop_cancel_first/);
  assert.match(raceScript, /TRIGGERED_DURING_CANCEL/);
  assert.match(raceScript, /TRIGGERED_AFTER_CANCEL/);
  assert.match(verify, /Worker-first parent reservation was not released exactly once/);
  assert.match(verify, /Cancel-first parent reservation was not released exactly once/);
  assert.match(verify, /without a fill/);
  assert.match(workflow, /Run two-session Stop-Limit trigger-versus-cancel races/);
  assert.match(workflow, /exact_decimal_stop_limit_trigger_cancel_race\.sh/);
});

