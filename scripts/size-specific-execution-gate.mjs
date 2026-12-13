/**
 * Isolated, deterministic size-specific order-book execution gate.
 * Offline only: no network, credentials, database, or order submission.
 * All prices/sizes/limits are decimal strings; calculations use BigInt fixed scale.
 */
const SCALE = 10n ** 18n;
function units(v, name) {
  if (typeof v !== "string" || !/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(v)) throw new TypeError(name + "_invalid_decimal");
  const [w, f = ""] = v.split(".");
  return BigInt(w) * SCALE + BigInt((f + "0".repeat(18)).slice(0, 18));
}
function fmt(v) {
  const whole = v / SCALE, frac = (v % SCALE).toString().padStart(18, "0").replace(/0+$/, "");
  return frac ? whole + "." + frac : whole.toString();
}
function blocked(reason, extra = {}) { return { status: "blocked", reason, ...extra }; }
function ceilDiv(numerator, denominator) { return (numerator + denominator - 1n) / denominator; }
function consume(levels, requested, side) {
  let remaining = requested, base = 0n, quote = 0n;
  for (const level of levels) {
    if (!Array.isArray(level) || level.length < 2) continue;
    let price, size;
    try { price = units(String(level[0]), "level_price"); size = units(String(level[1]), "level_size"); } catch { continue; }
    if (price <= 0n || size <= 0n) continue;
    const take = size < remaining ? size : remaining;
    base += take;
    const notionalNumerator = price * take;
    // Conservative fixed-scale rounding: never understate buy cost or overstate sell proceeds.
    quote += side === "buy" ? ceilDiv(notionalNumerator, SCALE) : notionalNumerator / SCALE;
    remaining -= take;
    if (remaining === 0n) break;
  }
  if (remaining > 0n) return { sufficient: false, base, quote, remaining };
  return { sufficient: true, base, quote, remaining: 0n, vwap: side === "buy" ? ceilDiv(quote * SCALE, base) : (quote * SCALE) / base };
}
/**
 * input: {side:"buy"|"sell", sizeBase:"...", bids:[[price,size]], asks:[[price,size]],
 *         active:true, identityValid:true, timestampAgeMs: integer}
 * policy must explicitly provide maxSpreadBps and maxSlippageBps as decimal strings.
 */
export function assessExecutionGate(input, policy) {
  if (!policy || typeof policy !== "object" || policy.maxSpreadBps == null || policy.maxSlippageBps == null)
    return blocked("no-complete-owner-policy");
  if (!input || !["buy", "sell"].includes(input.side)) return blocked("invalid-side");
  if (input.active !== true || input.identityValid !== true) return blocked("inactive-or-invalid-identity");
  if (!Number.isSafeInteger(input.timestampAgeMs) || input.timestampAgeMs < 0 || input.timestampAgeMs > 60000)
    return blocked("stale-or-unknown-book");
  let size, maxSpread, maxSlip, quoteFeeBps;
  try {
    size = units(input.sizeBase, "sizeBase");
    maxSpread = units(String(policy.maxSpreadBps), "maxSpreadBps");
    maxSlip = units(String(policy.maxSlippageBps), "maxSlippageBps");
  } catch (e) { return blocked("invalid-size-or-policy"); }
  if (policy.quoteFeeBps == null || policy.quoteFeeAsset !== "quote")
    return blocked("quote-fee-policy-missing-or-unsupported");
  try { quoteFeeBps = units(String(policy.quoteFeeBps), "quoteFeeBps"); }
  catch { return blocked("invalid-quote-fee-policy"); }
  if (quoteFeeBps > 10000n * SCALE) return blocked("invalid-quote-fee-policy");
  if (maxSpread > 10000n * SCALE || maxSlip > 10000n * SCALE)
    return blocked("invalid-spread-or-slippage-policy");
  if (size <= 0n) return blocked("non-positive-size");
  let bids = input.bids, asks = input.asks;
  if (!Array.isArray(bids) || !Array.isArray(asks) || !bids.length || !asks.length) return blocked("missing-orderbook");
  let parsedBids, parsedAsks;
  try {
    const parseSide = (levels, side) => levels.map((level, index) => {
      if (!Array.isArray(level) || level.length !== 2) throw new TypeError("malformed-level");
      const price = units(String(level[0]), side + "_price");
      const quantity = units(String(level[1]), side + "_size");
      if (price <= 0n || quantity <= 0n) throw new TypeError("non-positive-level");
      return { price, quantity };
    });
    parsedBids = parseSide(bids, "bid");
    parsedAsks = parseSide(asks, "ask");
  } catch { return blocked("invalid-orderbook-level"); }
  for (let i = 1; i < parsedBids.length; i++)
    if (parsedBids[i].price > parsedBids[i - 1].price) return blocked("unordered-bid-book");
  for (let i = 1; i < parsedAsks.length; i++)
    if (parsedAsks[i].price < parsedAsks[i - 1].price) return blocked("unordered-ask-book");
  const bid = parsedBids[0].price, ask = parsedAsks[0].price;
  if (bid <= 0n || ask <= bid) return blocked("invalid-crossed-book");
  const mid = (bid + ask) / 2n;
  if (mid <= 0n) return blocked("invalid-mid-price");
  const spreadBps = ((ask - bid) * 10000n * SCALE) / mid;
  if (spreadBps > maxSpread) return blocked("spread-limit-exceeded", { spreadBps: fmt(spreadBps) });
  const fills = consume(input.side === "buy" ? asks : bids, size, input.side);
  if (!fills.sufficient) return blocked("insufficient-size-specific-depth", { remainingBase: fmt(fills.remaining), spreadBps: fmt(spreadBps) });
  const adverse = input.side === "buy" ? fills.vwap - mid : mid - fills.vwap;
  const slippageBps = (adverse > 0n ? adverse : 0n) * 10000n * SCALE / mid;
  if (slippageBps > maxSlip) return blocked("slippage-limit-exceeded", { spreadBps: fmt(spreadBps), slippageBps: fmt(slippageBps), vwap: fmt(fills.vwap) });
  const quoteFeeAmount = ceilDiv(fills.quote * quoteFeeBps, 10000n * SCALE);
  const netQuoteAmount = input.side === "buy" ? fills.quote + quoteFeeAmount : fills.quote - quoteFeeAmount;
  if (netQuoteAmount < 0n) return blocked("quote-fee-exceeds-sell-proceeds");
  return {
    status: "pass", reason: null, side: input.side, sizeBase: input.sizeBase,
    spreadBps: fmt(spreadBps), slippageBps: fmt(slippageBps),
    vwap: fmt(fills.vwap), quoteAmount: fmt(fills.quote),
    quoteFeeAsset: "quote", quoteFeeBps: fmt(quoteFeeBps),
    quoteFeeAmount: fmt(quoteFeeAmount), netQuoteAmount: fmt(netQuoteAmount),
    depthBase: fmt(fills.base), timestampAgeMs: input.timestampAgeMs,
    note: "Offline size-specific gate only; not order authorization."
  };
}
