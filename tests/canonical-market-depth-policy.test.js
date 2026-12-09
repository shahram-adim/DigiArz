'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { evaluateMarketDepth } = require('../src/canonical-market-depth-policy');

const now = Date.parse('2026-12-09T14:00:00.000Z');
const base = {
  pair_id: '11111111-1111-4111-8111-111111111111',
  side: 'buy',
  amount: '1',
  mapping: {
    pair_id: '11111111-1111-4111-8111-111111111111',
    provider_key: 'test-provider',
    provider_asset_id: 'btc-usdt',
    status: 'verified',
    reviewed_at: '2026-12-09T13:00:00.000Z'
  },
  quote: {
    pair_id: '11111111-1111-4111-8111-111111111111',
    provider: 'test-provider',
    provider_asset_id: 'btc-usdt',
    observed_at: '2026-12-09T13:59:50.000Z',
    bids: [{ price: '99', quantity: '5' }],
    asks: [{ price: '100', quantity: '1' }, { price: '100.4', quantity: '1' }]
  },
  classification: {
    reviewed: true, is_low_depth: false, source: 'synthetic-reviewed-rule-v1',
    threshold: 'synthetic-depth-threshold', reviewed_at: '2026-12-09T13:00:00.000Z'
  }
};
const evaluate = (overrides = {}) => evaluateMarketDepth({
  ...base, ...overrides,
  quote: { ...base.quote, ...(overrides.quote || {}) },
  mapping: { ...base.mapping, ...(overrides.mapping || {}) },
  classification: overrides.classification === null ? null : { ...base.classification, ...(overrides.classification || {}) }
}, { now });

test('accepts fresh BUY depth within the 50 bps general cap as policy review only', () => {
  const result = evaluate();
  assert.equal(result.status, 'accepted_for_policy_review');
  assert.equal(result.slippage_cap_bps, 50);
  assert.equal(result.depth_vwap, '100');
});

test('accepts fresh SELL depth within the general cap', () => {
  const result = evaluate({
    side: 'sell',
    quote: { bids: [{ price: '99.8', quantity: '1' }, { price: '99', quantity: '1' }] }
  });
  assert.equal(result.status, 'accepted_for_policy_review');
  assert.equal(result.depth_vwap, '99.8');
});

test('applies the stricter 30 bps low-depth cap', () => {
  const result = evaluate({
    quote: { asks: [{ price: '100', quantity: '0.5' }, { price: '100.8', quantity: '0.5' }] },
    classification: { is_low_depth: true }
  });
  assert.equal(result.reason, 'slippage_limit_exceeded');
  assert.equal(result.cap_bps, 30);
});

test('rejects a BUY book beyond the 50 bps cap', () => {
  const result = evaluate({
    quote: { asks: [{ price: '100', quantity: '0.5' }, { price: '101.1', quantity: '0.5' }] }
  });
  assert.equal(result.reason, 'slippage_limit_exceeded');
  assert.equal(result.cap_bps, 50);
});

test('rejects stale and future-dated quotes', () => {
  assert.equal(evaluate({ quote: { observed_at: '2026-12-09T13:59:29.999Z' } }).reason, 'quote_stale_or_invalid_timestamp');
  assert.equal(evaluate({ quote: { observed_at: '2026-12-09T14:00:00.001Z' } }).reason, 'quote_stale_or_invalid_timestamp');
});

test('rejects mismatched pair and unverified provider mapping', () => {
  assert.equal(evaluate({ quote: { pair_id: '22222222-2222-4222-8222-222222222222' } }).reason, 'pair_mismatch');
  assert.equal(evaluate({ mapping: { status: 'pending' } }).reason, 'provider_mapping_unverified_or_mismatched');
});

test('rejects missing depth and insufficient quantity', () => {
  assert.equal(evaluate({ quote: { asks: [] } }).reason, 'order_book_depth_missing');
  assert.equal(evaluate({ quote: { asks: [{ price: '100', quantity: '0.5' }] } }).reason, 'insufficient_depth');
});

test('rejects unsorted and crossed books', () => {
  assert.equal(evaluate({ quote: { asks: [{ price: '100.5', quantity: '1' }, { price: '100', quantity: '1' }] } }).reason, 'order_book_not_sorted');
  assert.equal(evaluate({ quote: { bids: [{ price: '101', quantity: '1' }] } }).reason, 'crossed_or_locked_order_book');
});

test('fails closed without reviewed low-depth classification evidence', () => {
  assert.equal(evaluate({ classification: null }).reason, 'low_depth_classification_unverified');
  assert.equal(evaluate({ classification: { reviewed: false } }).reason, 'low_depth_classification_unverified');
});

test('uses exact decimal strings and never returns an execution/fill instruction', () => {
  const result = evaluate({ amount: '0.000000000000000000000001' });
  assert.equal(result.status, 'accepted_for_policy_review');
  assert.equal('execute' in result, false);
  assert.equal('fill' in result, false);
});
