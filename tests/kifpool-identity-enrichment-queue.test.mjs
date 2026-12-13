import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const script = new URL('../scripts/build-kifpool-identity-enrichment-queue.mjs', import.meta.url);
test('requires a non-CoinGecko HTTPS source and valid date for complete identity', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kifpool-identity-'));
  const input = path.join(dir, 'input.json');
  const output = path.join(dir, 'out', 'queue.json');
  fs.writeFileSync(input, JSON.stringify([
    { base_symbol: 'AAA', coingecko_id: 'aaa' },
    { base_symbol: 'BBB', chain: 'solana', contract_address: 'MintCaseSensitive' },
    { base_symbol: 'CCC', chain: 'bnb', contract_address: '0x123', identity_source_url: 'https://www.coingecko.com/en/coins/ccc', identity_verified_at: '2026-12-07' },
    { base_symbol: 'DDD', chain: 'solana', contract_address: 'MintOfficial', identity_source_url: 'https://www.kucoin.com/announcement/token-ddd', identity_source_type: 'official_exchange_asset_network_registry', identity_verified_at: '2026-12-07' },
    { base_symbol: 'EEE', chain: 'ethereum', contract_address: '0xeee', identity_source_url: 'https://issuer.example/tokens/eee', identity_source_type: 'official_issuer_documentation', identity_verified_at: '2026-02-31' },
  ]));
  const run = spawnSync(process.execPath, [script.pathname, input, output], { encoding: 'utf8' });
  assert.equal(run.status, 0, run.stderr);
  const report = JSON.parse(fs.readFileSync(output, 'utf8'));
  assert.equal(report.total_candidates, 5);
  assert.equal(report.already_complete, 1);
  assert.equal(report.awaiting_source_review, 4);
  assert.deepEqual(report.candidates.map(row => row.base_symbol), ['AAA', 'BBB', 'CCC', 'EEE']);
  assert.ok(report.candidates[3].review_reasons.includes('missing_or_invalid_verified_at_utc_date'));
  assert.ok(report.candidates[2].review_reasons.includes('secondary_source_cannot_verify_identity'));
  assert.ok(report.candidates[2].required_evidence.includes('official_source_type'));
  assert.equal(report.candidates[2].activation_status, 'not_eligible_from_identity_queue');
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
