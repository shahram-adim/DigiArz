import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const script = new URL('../scripts/build-kifpool-identity-enrichment-queue.mjs', import.meta.url);
test('queues only candidates without a complete chain and contract identity', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kifpool-identity-'));
  const input = path.join(dir, 'input.json');
  const output = path.join(dir, 'out', 'queue.json');
  fs.writeFileSync(input, JSON.stringify([
    { base_symbol: 'AAA', coingecko_id: 'aaa' },
    { base_symbol: 'BBB', chain: 'solana', contract_address: 'MintCaseSensitive' },
  ]));
  const run = spawnSync(process.execPath, [script.pathname, input, output], { encoding: 'utf8' });
  assert.equal(run.status, 0, run.stderr);
  const report = JSON.parse(fs.readFileSync(output, 'utf8'));
  assert.equal(report.total_candidates, 2);
  assert.equal(report.already_complete, 1);
  assert.equal(report.awaiting_source_review, 1);
  assert.equal(report.candidates[0].base_symbol, 'AAA');
  assert.equal(report.candidates[0].activation_status, 'not_eligible_from_identity_queue');
  fs.rmSync(dir, { recursive: true, force: true });
});

test('fails closed on partial chain/contract metadata and duplicate canonical identities', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kifpool-identity-'));
  const input = path.join(dir, 'input.json');
  const output = path.join(dir, 'queue.json');
  fs.writeFileSync(input, JSON.stringify([{ base_symbol: 'AAA', chain: 'solana' }]));
  const partial = spawnSync(process.execPath, [script.pathname, input, output], { encoding: 'utf8' });
  assert.notEqual(partial.status, 0);
  fs.writeFileSync(input, JSON.stringify([
    { base_symbol: 'AAA', coingecko_id: 'same' },
    { base_symbol: 'BBB', coingecko_id: 'same' },
  ]));
  const duplicate = spawnSync(process.execPath, [script.pathname, input, output], { encoding: 'utf8' });
  assert.notEqual(duplicate.status, 0);
  fs.rmSync(dir, { recursive: true, force: true });
});
