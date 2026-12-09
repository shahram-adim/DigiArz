'use strict';

const { createHash } = require('node:crypto');
const DECIMAL = /^(?:0|[1-9][0-9]*)(?:\.[0-9]{1,24})?$/;

function reject(reason) { return Object.freeze({ status: 'rejected', reason }); }
function positiveDecimal(value) {
  return typeof value === 'string' && DECIMAL.test(value) && /[1-9]/.test(value);
}
function decimalUnits(value) {
  const [whole, fraction = ''] = value.split('.');
  return BigInt(whole) * (10n ** 24n) + BigInt((fraction + '0'.repeat(24)).slice(0, 24));
}
function parseProviderMarketObservation(input, options = {}) {
  if (!input || typeof input !== 'object') return reject('invalid_input');
  const {
    provider_key, endpoint_id, origin, tls_valid, redirected, http_status,
    content_type, body, received_at, signature_verified
  } = input;
  const {
    approved_provider_key, approved_endpoint_id, approved_origin, market_id,
    quote_asset, signature_required = false, max_body_bytes = 262144,
    max_age_ms = 30000, max_levels = 100, now = Date.now(), previous_sequence = null,
    previous_body_sha256 = null, require_consecutive_sequence = false
  } = options;

  if (provider_key !== approved_provider_key || endpoint_id !== approved_endpoint_id)
    return reject('provider_or_endpoint_not_approved');
  if (origin !== approved_origin || typeof origin !== 'string' || !origin.startsWith('https://'))
    return reject('origin_not_approved');
  if (tls_valid !== true) return reject('tls_validation_failed');
  if (redirected === true) return reject('redirect_not_permitted');
  if (http_status !== 200) return reject('http_status_not_success');
  if (typeof content_type !== 'string' || !/^application\/(?:json|[^;]+\+json)(?:\s*;|$)/i.test(content_type))
    return reject('unexpected_content_type');
  if (typeof body !== 'string' || Buffer.byteLength(body, 'utf8') > max_body_bytes)
    return reject('body_missing_or_too_large');
  if (signature_required && signature_verified !== true) return reject('provider_signature_not_verified');

  let payload;
  try { payload = JSON.parse(body); } catch { return reject('invalid_json'); }
  if (!payload || typeof payload !== 'object' || Array.isArray(payload))
    return reject('invalid_payload_shape');
  if (payload.marketId !== market_id || payload.quoteAsset !== quote_asset)
    return reject('provider_market_identity_mismatch');
  if (typeof payload.timestamp !== 'string' || !Number.isFinite(Date.parse(payload.timestamp)))
    return reject('provider_timestamp_missing_or_invalid');
  if (typeof payload.sequence !== 'string' || !/^(?:0|[1-9][0-9]*)$/.test(payload.sequence))
    return reject('provider_sequence_missing_or_non_numeric');
  const stamp = Date.parse(payload.timestamp), received = Date.parse(received_at || '');
  if (!Number.isFinite(received) || stamp > received || now - stamp > max_age_ms ||
      now - received > max_age_ms || received > now + 1000)
    return reject('provider_timestamp_stale_or_invalid');
  if (previous_sequence !== null) {
    const prior = String(previous_sequence);
    if (!/^(?:0|[1-9][0-9]*)$/.test(prior) || BigInt(payload.sequence) <= BigInt(prior))
      return reject('provider_sequence_replay_or_regression');
    if (require_consecutive_sequence && BigInt(payload.sequence) !== BigInt(prior) + 1n)
      return reject('provider_sequence_gap');
  }
  const body_sha256 = createHash('sha256').update(body, 'utf8').digest('hex');
  if (previous_body_sha256 && body_sha256 === previous_body_sha256)
    return reject('duplicate_payload_replay');
  if (!Array.isArray(payload.bids) || !Array.isArray(payload.asks) || !payload.bids.length || !payload.asks.length)
    return reject('order_book_missing');
  for (const side of ['bids', 'asks']) {
    if (payload[side].length > max_levels) return reject('order_book_exceeds_level_limit');
    let previous = null;
    for (const level of payload[side]) {
      if (!level || !positiveDecimal(level.price) || !positiveDecimal(level.quantity))
        return reject('invalid_price_or_quantity');
      const price = decimalUnits(level.price);
      if (previous !== null && (side === 'bids' ? price > previous : price < previous))
        return reject('order_book_not_sorted');
      previous = price;
    }
  }
  if (decimalUnits(payload.bids[0].price) >= decimalUnits(payload.asks[0].price))
    return reject('crossed_or_locked_order_book');

  return Object.freeze({
    status: 'accepted_for_private_ingestion_review',
    provider_key,
    endpoint_id,
    provider_market_id: payload.marketId,
    quote_asset: payload.quoteAsset,
    provider_timestamp: payload.timestamp,
    provider_sequence: payload.sequence,
    received_at,
    body_sha256,
    authenticity: signature_verified === true ? 'provider_signature_verified' : 'tls_transport_only',
    bids: Object.freeze(payload.bids.map(x => Object.freeze({ price: x.price, quantity: x.quantity }))),
    asks: Object.freeze(payload.asks.map(x => Object.freeze({ price: x.price, quantity: x.quantity }))),
    note: 'Normalized evidence only; not approved, tradable, or executable.'
  });
}

module.exports = Object.freeze({ parseProviderMarketObservation });
