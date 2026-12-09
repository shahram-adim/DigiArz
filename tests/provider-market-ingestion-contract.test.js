'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { parseProviderMarketObservation } = require('../src/provider-market-ingestion-contract');

const now = Date.parse('2026-12-09T15:00:00.000Z');
const body = JSON.stringify({
  marketId: 'BTC-USDT', quoteAsset: 'USDT',
  timestamp: '2026-12-09T14:59:50.000Z', sequence: '105',
  bids: [{ price: '99.9', quantity: '2' }, { price: '99.5', quantity: '3' }],
  asks: [{ price: '100', quantity: '1' }, { price: '100.4', quantity: '2' }]
});
const base = {
  provider_key: 'fixture-exchange', endpoint_id: 'public-orderbook-v1',
  origin: 'https://api.fixture.invalid', tls_valid: true, redirected: false,
  http_status: 200, content_type: 'application/json; charset=utf-8',
  body, received_at: '2026-12-09T14:59:51.000Z', signature_verified: false
};
const options = {
  approved_provider_key: 'fixture-exchange', approved_endpoint_id: 'public-orderbook-v1',
  approved_origin: 'https://api.fixture.invalid', market_id: 'BTC-USDT',
  quote_asset: 'USDT', now
};
const parse = (input = {}, opts = {}) => parseProviderMarketObservation({ ...base, ...input }, { ...options, ...opts });

test('normalizes an approved synthetic market book without claiming provider signature', () => {
  const result = parse();
  assert.equal(result.status, 'accepted_for_private_ingestion_review');
  assert.equal(result.authenticity, 'tls_transport_only');
  assert.equal(result.provider_sequence, '105');
  assert.match(result.body_sha256, /^[a-f0-9]{64}$/);
  assert.equal(result.note.includes('not approved'), true);
});

test('rejects unknown provider, endpoint, origin, TLS failure and redirects', () => {
  assert.equal(parse({ provider_key: 'unknown' }).reason, 'provider_or_endpoint_not_approved');
  assert.equal(parse({ endpoint_id: 'other' }).reason, 'provider_or_endpoint_not_approved');
  assert.equal(parse({ origin: 'https://evil.invalid' }).reason, 'origin_not_approved');
  assert.equal(parse({ tls_valid: false }).reason, 'tls_validation_failed');
  assert.equal(parse({ redirected: true }).reason, 'redirect_not_permitted');
});

test('rejects unsuccessful HTTP, wrong content type, oversized body and invalid JSON', () => {
  assert.equal(parse({ http_status: 429 }).reason, 'http_status_not_success');
  assert.equal(parse({ content_type: 'text/html' }).reason, 'unexpected_content_type');
  assert.equal(parse({}, { max_body_bytes: 10 }).reason, 'body_missing_or_too_large');
  assert.equal(parse({ body: '{bad json' }).reason, 'invalid_json');
});

test('rejects missing signature when provider policy requires it', () => {
  assert.equal(parse({}, { signature_required: true }).reason, 'provider_signature_not_verified');
  assert.equal(parse({ signature_verified: true }).authenticity, 'provider_signature_verified');
});

test('rejects market identity, timestamp, sequence, stale and future evidence', () => {
  const wrongMarket = JSON.stringify({ ...JSON.parse(body), marketId: 'ETH-USDT' });
  assert.equal(parse({ body: wrongMarket }).reason, 'provider_market_identity_mismatch');
  const noSequence = JSON.stringify({ ...JSON.parse(body), sequence: '' });
  assert.equal(parse({ body: noSequence }).reason, 'provider_sequence_missing_or_non_numeric');
  const stale = JSON.stringify({ ...JSON.parse(body), timestamp: '2026-12-09T14:59:29.000Z' });
  assert.equal(parse({ body: stale }).reason, 'provider_timestamp_stale_or_invalid');
  const future = JSON.stringify({ ...JSON.parse(body), timestamp: '2026-12-09T15:00:01.000Z' });
  assert.equal(parse({ body: future }).reason, 'provider_timestamp_stale_or_invalid');
});

test('rejects sequence regression and exact body replay', () => {
  assert.equal(parse({}, { previous_sequence: '105' }).reason, 'provider_sequence_replay_or_regression');
  const result = parse();
  assert.equal(parse({}, { previous_body_sha256: result.body_sha256 }).reason, 'duplicate_payload_replay');
});

test('compares numeric sequences rather than lexicographic strings', () => {
  const next = JSON.stringify({ ...JSON.parse(body), sequence: '10' });
  assert.equal(parse({ body: next }, { previous_sequence: '9' }).status, 'accepted_for_private_ingestion_review');
  const regression = JSON.stringify({ ...JSON.parse(body), sequence: '9' });
  assert.equal(parse({ body: regression }, { previous_sequence: '10' }).reason, 'provider_sequence_replay_or_regression');
  const opaque = JSON.stringify({ ...JSON.parse(body), sequence: 'cursor-10' });
  assert.equal(parse({ body: opaque }).reason, 'provider_sequence_missing_or_non_numeric');
});

test('optionally rejects missing sequence numbers in delta streams', () => {
  const next = JSON.stringify({ ...JSON.parse(body), sequence: '107' });
  assert.equal(parse({ body: next }, { previous_sequence: '105', require_consecutive_sequence: true }).reason,
    'provider_sequence_gap');
  assert.equal(parse({ body: next }, { previous_sequence: '105' }).status,
    'accepted_for_private_ingestion_review');
});

test('rejects an old server receipt time even if provider timestamp is otherwise valid', () => {
  assert.equal(parse({ received_at: '2026-12-09T14:59:00.000Z' }).reason, 'provider_timestamp_stale_or_invalid');
});

test('rejects invalid decimal values, unsorted and crossed books', () => {
  const invalid = JSON.stringify({ ...JSON.parse(body), bids: [{ price: '0', quantity: '1' }] });
  assert.equal(parse({ body: invalid }).reason, 'invalid_price_or_quantity');
  const unsorted = JSON.stringify({ ...JSON.parse(body), asks: [{ price: '101', quantity: '1' }, { price: '100', quantity: '1' }] });
  assert.equal(parse({ body: unsorted }).reason, 'order_book_not_sorted');
  const crossed = JSON.stringify({ ...JSON.parse(body), bids: [{ price: '100', quantity: '1' }] });
  assert.equal(parse({ body: crossed }).reason, 'crossed_or_locked_order_book');
});

test('compares high-precision decimal prices exactly and enforces level bounds', () => {
  const highPrecision = JSON.stringify({
    ...JSON.parse(body),
    bids: [{ price: '99.000000000000000000000002', quantity: '1' },
      { price: '99.000000000000000000000001', quantity: '1' }],
    asks: [{ price: '100.000000000000000000000001', quantity: '1' }]
  });
  assert.equal(parse({ body: highPrecision }).status, 'accepted_for_private_ingestion_review');
  assert.equal(parse({}, { max_levels: 1 }).reason, 'order_book_exceeds_level_limit');
});

test('rejects malformed or missing book sides and received timestamp', () => {
  const empty = JSON.stringify({ ...JSON.parse(body), asks: [] });
  assert.equal(parse({ body: empty }).reason, 'order_book_missing');
  assert.equal(parse({ received_at: 'not-a-time' }).reason, 'provider_timestamp_stale_or_invalid');
});
