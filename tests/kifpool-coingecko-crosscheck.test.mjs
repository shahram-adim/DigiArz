import test from 'node:test';
import assert from 'node:assert/strict';
import { buildCrosscheckReport } from '../scripts/lib/kifpool-coingecko-crosscheck.mjs';

test('matches by CoinGecko ID and preserves every deployment as secondary evidence', () => {
  const report = buildCrosscheckReport([
    { base_symbol: 'AAA', coingecko_id: 'asset-a' },
    { base_symbol: 'BBB', coingecko_id: 'asset-b' },
  ], [
    { id: 'asset-a', symbol: 'aaa', name: 'Asset A', platforms: { ethereum: '0xAbC', solana: 'MintCase' } },
    { id: 'asset-b', symbol: 'wrong', name: 'Asset B', platforms: { polygon: '' } },
  ], '2026-12-07T00:00:00.000Z');
  assert.equal(report.matched_by_id, 2);
  assert.equal(report.symbol_mismatches, 1);
  assert.equal(report.with_platform_contracts, 1);
  assert.deepEqual(report.candidates[0].secondary_platform_contracts, [
    { platform_id: 'ethereum', contract_or_mint: '0xAbC' },
    { platform_id: 'solana', contract_or_mint: 'MintCase' },
  ]);
  assert.equal(report.candidates[0].activation_status, 'not_eligible_pending_official_source_verification');
  assert.ok(report.candidates[0].review_flags.includes('multiple_deployments_official_selection_required'));
  assert.ok(report.candidates[1].review_flags.includes('symbol_mismatch_do_not_auto_match'));
  assert.equal(report.with_multiple_platforms, 1);
  assert.equal(report.platform_contract_entries, 2);
  assert.equal(report.candidates[1].identity_status, 'no_platform_contract_in_secondary_source');
});

test('does not infer an identity when the CoinGecko ID is missing or absent', () => {
  const report = buildCrosscheckReport([
    { base_symbol: 'DUP' },
    { base_symbol: 'DUP', coingecko_id: 'missing' },
  ], []);
  assert.equal(report.matched_by_id, 0);
  assert.equal(report.with_platform_contracts, 0);
  assert.equal(report.candidates[0].secondary_platform_contracts.length, 0);
  assert.equal(report.candidates[1].identity_status, 'coingecko_id_not_found');
  assert.ok(report.candidates[0].review_flags.includes('missing_coingecko_id'));
  assert.ok(report.candidates[1].review_flags.includes('coingecko_id_not_found'));
});

test('keeps CATE and CATECOIN as separate identities despite the secondary ticker conflict', () => {
  const report = buildCrosscheckReport([
    { base_symbol: 'CATECOIN', coingecko_id: 'catecoin' },
    { base_symbol: 'CATE', coingecko_id: null },
  ], [
    { id: 'catecoin', symbol: 'cate', name: 'CateCoin', platforms: { 'binance-smart-chain': '0xLegacyContract' } },
  ]);
  assert.equal(report.candidates[0].coingecko_id, 'catecoin');
  assert.equal(report.candidates[0].symbol_match, false);
  assert.ok(report.candidates[0].review_flags.includes('symbol_mismatch_do_not_auto_match'));
  assert.equal(report.candidates[1].coingecko_match, false);
  assert.ok(report.candidates[1].review_flags.includes('missing_coingecko_id'));
  assert.notEqual(report.candidates[0].candidate_index, report.candidates[1].candidate_index);
});
