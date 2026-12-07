/**
 * Converts one read-only venue-preflight report row into the isolated execution-gate
 * snapshot shape. Offline-only; never wired to the live order engine.
 */
function decimalStepFromPrecision(value) {
  if (!Number.isSafeInteger(value) || value < 0 || value > 18) return null;
  return value === 0 ? "1" : "0." + "0".repeat(value - 1) + "1";
}
function decimalOrNull(value) {
  if (value == null) return null;
  const match = /^(0|[1-9]\\d*)(?:\\.(\\d+))?(?:[eE]([+-]?\\d+))?$/.exec(String(value));
  if (!match) return null;
  const exponent = match[3] == null ? 0 : Number(match[3]);
  if (!Number.isSafeInteger(exponent) || Math.abs(exponent) > 100) return null;
  const fraction = match[2] ?? "";
  const digits = match[1] + fraction;
  const scale = fraction.length - exponent;
  if (scale > 18) return null;
  let integerPart, fractionPart;
  if (scale <= 0) {
    integerPart = digits + "0".repeat(-scale);
    fractionPart = "";
  } else if (digits.length <= scale) {
    integerPart = "0";
    fractionPart = "0".repeat(scale - digits.length) + digits;
  } else {
    integerPart = digits.slice(0, digits.length - scale);
    fractionPart = digits.slice(digits.length - scale);
  }
  integerPart = integerPart.replace(/^0+(?=\\d)/, "");
  fractionPart = fractionPart.replace(/0+$/, "");
  return fractionPart ? integerPart + "." + fractionPart : integerPart;
}
function compareDecimals(left, right) {
  const [li, lf = ""] = left.split(".");
  const [ri, rf = ""] = right.split(".");
  const scale = Math.max(lf.length, rf.length);
  const a = BigInt(li + lf.padEnd(scale, "0"));
  const b = BigInt(ri + rf.padEnd(scale, "0"));
  return a < b ? -1 : a > b ? 1 : 0;
}
function tighterMaximum(left, right) {
  if (left == null) return right;
  if (right == null) return left;
  return compareDecimals(left, right) <= 0 ? left : right;
}
export function adaptVenuePreflightRow(row) {
  if (!row || typeof row !== "object") throw new TypeError("preflight row must be an object");
  const book = row.orderbook;
  const rules = row.market_rules;
  if (!book || !rules) return { ok: false, reason: "missing_orderbook_or_market_rules" };
  const provider = String(row.provider ?? "").trim();
  const symbol = String(row.venue_symbol ?? "").trim();
  if (!provider || !symbol) return { ok: false, reason: "missing_provider_or_venue_symbol" };
  if (String(book.provider ?? "").trim() !== provider ||
      String(book.venue_symbol ?? "").trim().toUpperCase() !== symbol.toUpperCase()) {
    return { ok: false, reason: "venue_market_identity_mismatch" };
  }
  if (!Array.isArray(book.bids) || !Array.isArray(book.asks)) {
    return { ok: false, reason: "missing_full_orderbook_depth" };
  }
  const eventTimestamp = book.provider_timestamp;
  if (typeof eventTimestamp !== "string" || !Number.isFinite(Date.parse(eventTimestamp))) {
    return { ok: false, reason: "provider_event_timestamp_missing_or_invalid" };
  }
  if (rules.minimum_rules_known !== true || rules.execution_increments_known === false) {
    return { ok: false, reason: "venue_rules_unknown" };
  }
  const minQuantity = decimalOrNull(rules.min_base_amount);
  const maxQuantity = decimalOrNull(rules.max_base_amount);
  const minQuoteAmount = decimalOrNull(rules.min_quote_amount);
  const minFundsAmount = decimalOrNull(rules.min_funds);
  const maxQuoteAmount = decimalOrNull(rules.max_quote_amount);
  if ((rules.min_base_amount != null && minQuantity == null) ||
      (rules.max_base_amount != null && maxQuantity == null) ||
      (rules.min_quote_amount != null && minQuoteAmount == null) ||
      (rules.min_funds != null && minFundsAmount == null) ||
      (rules.max_quote_amount != null && maxQuoteAmount == null)) {
    return { ok: false, reason: "invalid_market_minimum_or_maximum_decimal" };
  }
  const minFunds = minQuoteAmount == null ? minFundsAmount
    : minFundsAmount == null || compareDecimals(minQuoteAmount, minFundsAmount) >= 0
      ? minQuoteAmount : minFundsAmount;
  const quantityRaw = rules.quantity_step ?? rules.base_increment;
  const priceRaw = rules.price_step ?? rules.price_increment;
  const quantityIncrement = decimalOrNull(quantityRaw);
  const priceIncrement = decimalOrNull(priceRaw);
  if ((quantityRaw != null && quantityIncrement == null) ||
      (priceRaw != null && priceIncrement == null)) {
    return { ok: false, reason: "invalid_market_increment_decimal" };
  }
  const quantityStep = quantityIncrement ?? decimalStepFromPrecision(rules.amount_precision);
  const priceStep = priceIncrement ?? decimalStepFromPrecision(rules.price_precision);
  if (quantityStep == null || priceStep == null) {
    return { ok: false, reason: "market_increment_or_precision_unknown" };
  }
  return {
    ok: true,
    snapshot: {
      provider, symbol, active: row.checks?.active_market === true, eventTimestamp,
      rules: {
        known: true, minQuantity, maxQuantity, quantityStep, minFunds,
        maxFunds: maxQuoteAmount, priceStep,
      },
      book: { provider, symbol, bids: book.bids, asks: book.asks },
    },
  };
}
