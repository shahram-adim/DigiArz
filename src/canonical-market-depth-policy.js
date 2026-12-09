'use strict';

// Pure, side-effect-free depth/slippage evaluator.
// This is a candidate gate only: it never places, reserves, fills or settles orders.
// The caller must supply independently verified classification evidence; a browser
// caller cannot make this evidence authoritative. Recompute it server-side before intake.
const SCALE = 10n ** 24n;
const DECIMAL = /^(?:0|[1-9][0-9]*)(?:\\.[0-9]{1,24})?$/;

function units(value, label) {
  if (typeof value !== 'string' || !DECIMAL.test(value)) throw new TypeError(label + ' must be an exact decimal string');
  const [whole, fraction = ''] = value.split('.');
  const result = BigInt(whole) * SCALE + BigInt((fraction + '0'.repeat(24)).slice(0, 24));
  if (result <= 0n) throw new RangeError(label + ' must be positive');
  return result;
}
function decimal(value) {
  const whole = value / SCALE;
  const fraction = (value % SCALE).toString().padStart(24, '0').replace(/0+$/, '');
  return fraction ? whole.toString() + '.' + fraction : whole.toString();
}
function reject(reason, details = {}) {
  return Object.freeze({ status: 'rejected_for_policy_review', reason, ...details });
}
function evaluateMarketDepth(input, options = {}) {
  if (!input || typeof input !== 'object') return reject('invalid_input');
  const { pair_id, side, amount, quote, mapping, classification } = input;
  if (typeof pair_id !== 'string' || !pair_id) return reject('pair_id_required');
  if (side !== 'buy' && side !== 'sell') return reject('invalid_side');
  let target;
  try { target = units(amount, 'amount'); } catch (error) { return reject('invalid_amount', { message: error.message }); }
  if (!quote || typeof quote !== 'object') return reject('quote_evidence_missing');
  if (quote.pair_id !== pair_id) return reject('pair_mismatch');
  if (!mapping || mapping.status !== 'verified' || !mapping.reviewed_at ||
      mapping.provider_key !== quote.provider || mapping.provider_asset_id !== quote.provider_asset_id ||
      mapping.pair_id !== pair_id) return reject('provider_mapping_unverified_or_mismatched');
  const now = typeof options.now === 'number' ? options.now : Date.now();
  const maxAgeMs = typeof options.maxAgeMs === 'number' ? options.maxAgeMs : 30000;
  const stamp = Date.parse(quote.observed_at || '');
  if (!Number.isFinite(stamp) || stamp > now || now - stamp > maxAgeMs) return reject('quote_stale_or_invalid_timestamp');
  if (!Array.isArray(quote.bids) || !Array.isArray(quote.asks) || !quote.bids.length || !quote.asks.length)
    return reject('order_book_depth_missing');
  if (!classification || classification.reviewed !== true ||
      typeof classification.is_low_depth !== 'boolean' ||
      typeof classification.source !== 'string' || !classification.source.trim() ||
      typeof classification.threshold !== 'string' || !classification.threshold.trim() ||
      typeof classification.reviewed_at !== 'string' || !Number.isFinite(Date.parse(classification.reviewed_at)))
    return reject('low_depth_classification_unverified');

  let bestBid, bestAsk, levels;
  try {
    const bids = quote.bids.map((x, i) => ({ p: units(x.price, 'bid price'), q: units(x.quantity, 'bid quantity'), i }));
    const asks = quote.asks.map((x, i) => ({ p: units(x.price, 'ask price'), q: units(x.quantity, 'ask quantity'), i }));
    for (let i = 1; i < bids.length; i++) if (bids[i].p > bids[i - 1].p) return reject('order_book_not_sorted');
    for (let i = 1; i < asks.length; i++) if (asks[i].p < asks[i - 1].p) return reject('order_book_not_sorted');
    bestBid = bids[0].p; bestAsk = asks[0].p;
    if (bestBid >= bestAsk) return reject('crossed_or_locked_order_book');
    levels = side === 'buy' ? asks : bids;
  } catch (error) { return reject('invalid_order_book_decimal', { message: error.message }); }

  let remaining = target, notional = 0n;
  for (const level of levels) {
    if (remaining === 0n) break;
    const take = level.q < remaining ? level.q : remaining;
    notional += level.p * take;
    remaining -= take;
  }
  if (remaining > 0n) return reject('insufficient_depth', { unfilled_amount: decimal(remaining) });

  const benchmark = (side === 'buy' ? bestAsk : bestBid) * target;
  const adverse = side === 'buy' ? notional - benchmark : benchmark - notional;
  if (adverse < 0n) return reject('invalid_depth_vwap');
  const capBps = classification.is_low_depth ? 30 : 50;
  if (adverse * 10000n > benchmark * BigInt(capBps))
    return reject('slippage_limit_exceeded', { cap_bps: capBps });

  return Object.freeze({
    status: 'accepted_for_policy_review',
    side,
    pair_id,
    amount: decimal(target),
    best_bid: decimal(bestBid),
    best_ask: decimal(bestAsk),
    depth_vwap: decimal(notional / target),
    slippage_cap_bps: capBps,
    classification_source: classification.source,
    classification_threshold: classification.threshold,
    quote_observed_at: quote.observed_at,
    note: 'Candidate only; server-side evidence verification and separate approval are required.'
  });
}

module.exports = Object.freeze({ evaluateMarketDepth });
