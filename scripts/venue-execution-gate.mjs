/**
 * Pure, isolated venue execution gate. No network, database, secrets, or order-engine hooks.
 * All monetary/quantity inputs are decimal strings and are compared with BigInt arithmetic.
 */
const SCALE = 10n ** 18n;
const BPS = 10_000n;

function units(value, label) {
  if (typeof value !== "string" || !/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(value)) {
    throw new TypeError(label + " must be a non-negative decimal string with at most 18 fractional digits");
  }
  const [whole, fraction = ""] = value.split(".");
  return BigInt(whole) * SCALE + BigInt((fraction + "0".repeat(18)).slice(0, 18));
}
function decimal(value) {
  const whole = value / SCALE;
  const fraction = (value % SCALE).toString().padStart(18, "0").replace(/0+$/, "");
  return fraction ? whole.toString() + "." + fraction : whole.toString();
}
function add(a, b) { return a + b; }
function divCeil(a, b) { return (a + b - 1n) / b; }
function mulCeil(a, b) { return divCeil(a * b, SCALE); }
function sameMarket(a, b) {
  return String(a?.provider ?? "").trim().toLowerCase() === String(b?.provider ?? "").trim().toLowerCase()
    && String(a?.symbol ?? "").trim().toUpperCase() === String(b?.symbol ?? "").trim().toUpperCase();
}
function fail(reason) { return { pass: false, reason }; }

/**
 * snapshot: {provider, symbol, active, eventTimestamp, rules:{...},
 *            book:{provider,symbol,bids:[[price,size]],asks:[[price,size]]}}
 * request: {side:"buy"|"sell", quantity:"decimal"}
 * policy: {now?, maxAgeMs, maxSpreadBps, maxSlippageBps}
 */
export function evaluateVenueExecutionGate(snapshot, request, {
  now = Date.now(), maxAgeMs = 60_000, maxSpreadBps, maxSlippageBps,
} = {}) {
  try {
    if (!snapshot || !snapshot.book || !snapshot.rules) return fail("missing_snapshot_book_or_rules");
    if (!sameMarket(snapshot, snapshot.book)) return fail("venue_market_identity_mismatch");
    if (snapshot.active !== true) return fail("market_not_active");
    const eventMs = Date.parse(snapshot.eventTimestamp);
    if (!Number.isFinite(eventMs) || eventMs > now || now - eventMs > maxAgeMs) return fail("provider_timestamp_missing_future_or_stale");
    if (request?.side !== "buy" && request?.side !== "sell") return fail("invalid_order_side");
    const quantity = units(request.quantity, "quantity");
    if (quantity <= 0n) return fail("quantity_must_be_positive");
    if (!snapshot.rules.known) return fail("venue_rules_unknown");

    const rules = snapshot.rules;
    // A known-rules flag is insufficient if the executable increments are absent.
    // Fail closed instead of silently accepting arbitrary quantity or price ticks.
    if (rules.quantityStep == null || rules.priceStep == null) return fail("venue_increments_unknown");
    const minQty = rules.minQuantity == null ? null : units(rules.minQuantity, "minQuantity");
    const maxQty = rules.maxQuantity == null ? null : units(rules.maxQuantity, "maxQuantity");
    const qtyStep = rules.quantityStep == null ? null : units(rules.quantityStep, "quantityStep");
    const minFunds = rules.minFunds == null ? null : units(rules.minFunds, "minFunds");
    const maxFunds = rules.maxFunds == null ? null : units(rules.maxFunds, "maxFunds");
    if (minQty != null && quantity < minQty) return fail("below_minimum_quantity");
    if (maxQty != null && quantity > maxQty) return fail("above_maximum_quantity");
    if (qtyStep != null && (qtyStep <= 0n || quantity % qtyStep !== 0n)) return fail("quantity_increment_violation");
    if (maxSpreadBps == null || maxSlippageBps == null) return fail("spread_or_slippage_policy_missing");
    if (!Number.isSafeInteger(maxSpreadBps) || !Number.isSafeInteger(maxSlippageBps)) return fail("invalid_spread_or_slippage_policy");
    const spreadLimit = BigInt(maxSpreadBps), slippageLimit = BigInt(maxSlippageBps);
    if (spreadLimit < 0n || slippageLimit < 0n) return fail("invalid_spread_or_slippage_policy");

    const bids = snapshot.book.bids ?? [], asks = snapshot.book.asks ?? [];
    if (!bids.length || !asks.length) return fail("empty_order_book_side");
    const parseLevels = (levels, name) => levels.map((level, i) => {
      if (!Array.isArray(level) || level.length < 2) throw new TypeError(name + " level " + i + " malformed");
      const price = units(level[0], name + " price"), size = units(level[1], name + " size");
      if (price <= 0n || size <= 0n) throw new TypeError(name + " level " + i + " non-positive");
      return { price, size };
    });
    const bidLevels = parseLevels(bids, "bid"), askLevels = parseLevels(asks, "ask");
    for (let i = 1; i < bidLevels.length; i++) {
      if (bidLevels[i].price > bidLevels[i - 1].price) return fail("unordered_bid_book");
    }
    for (let i = 1; i < askLevels.length; i++) {
      if (askLevels[i].price < askLevels[i - 1].price) return fail("unordered_ask_book");
    }
    const bestBid = bidLevels[0].price, bestAsk = askLevels[0].price;
    if (bestBid >= bestAsk) return fail("crossed_or_locked_order_book");
    const spreadNumerator = (bestAsk - bestBid) * BPS;
    const spreadDenominator = bestAsk + bestBid;
    if (spreadNumerator * 2n > spreadLimit * spreadDenominator) return fail("spread_limit_exceeded");

    const selected = request.side === "buy" ? askLevels : bidLevels;
    const best = selected[0].price;
    let remaining = quantity, worst = best, funds = 0n, levelsConsumed = 0;
    const consumedPrices = [];
    for (const level of selected) {
      if (remaining <= 0n) break;
      const take = level.size < remaining ? level.size : remaining;
      funds = add(funds, mulCeil(level.price, take));
      remaining -= take;
      worst = level.price;
      levelsConsumed += 1;
      consumedPrices.push(level.price);
    }
    if (remaining > 0n) return fail("insufficient_order_book_depth");

    // Slippage is depth-weighted VWAP impact versus the best executable quote,
    // not the worst consumed level. Keep the comparison entirely in fixed-point
    // integer arithmetic so thin tail levels do not overstate the whole order.
    const bestNotional = mulCeil(best, quantity);
    const adverseFunds = request.side === "buy" ? funds - bestNotional : bestNotional - funds;
    if (adverseFunds < 0n || adverseFunds * BPS > bestNotional * slippageLimit) {
      return fail("slippage_limit_exceeded");
    }
    if (minFunds != null && funds < minFunds) return fail("below_minimum_order_funds");
    if (maxFunds != null && funds > maxFunds) return fail("above_maximum_order_funds");
    const priceStep = rules.priceStep == null ? null : units(rules.priceStep, "priceStep");
    if (priceStep != null && (priceStep <= 0n || consumedPrices.some(price => price % priceStep !== 0n))) {
      return fail("price_increment_violation");
    }
    return {
      pass: true,
      provider: snapshot.provider,
      symbol: snapshot.symbol,
      side: request.side,
      quantity: request.quantity,
      bestExecutablePrice: decimal(best),
      worstConsumedPrice: decimal(worst),
      levelsConsumed,
      quoteFunds: decimal(funds),
      // Numeric metrics are emitted for deterministic downstream venue ranking.
      spreadBps: Number((spreadNumerator * 2n * SCALE) / spreadDenominator) / Number(SCALE),
      slippageBps: Number((adverseFunds * BPS * SCALE) / bestNotional) / Number(SCALE),
    };
  } catch (error) {
    return fail("invalid_snapshot_or_decimal: " + String(error?.message ?? error));
  }
}
