/**
 * Converts one read-only venue-preflight report row into the isolated execution-gate
 * snapshot shape. This adapter is offline-only and is not wired to the order engine.
 */
function decimalStepFromPrecision(value) {
  if (!Number.isSafeInteger(value) || value < 0 || value > 18) return null;
  return value === 0 ? "1" : "0." + "0".repeat(value - 1) + "1";
}
function decimalOrNull(value) {
  if (value == null) return null;
  const text = String(value);
  return /^(?:0|[1-9]\\d*)(?:\\.\\d{1,18})?$/.test(text) ? text : null;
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
  if (rules.minimum_rules_known !== true) return { ok: false, reason: "venue_rules_unknown" };
  const minQuantity = decimalOrNull(rules.min_base_amount);
  const minFunds = decimalOrNull(rules.min_funds ?? rules.min_quote_amount);
  const quantityStep = decimalOrNull(rules.base_increment) ??
    decimalStepFromPrecision(rules.amount_precision);
  const priceStep = decimalOrNull(rules.quote_increment) ??
    decimalStepFromPrecision(rules.price_precision);
  return {
    ok: true,
    snapshot: {
      provider, symbol, active: row.checks?.active_market === true, eventTimestamp,
      rules: {
        known: true, minQuantity, maxQuantity: null, quantityStep, minFunds, priceStep,
      },
      book: {
        provider, symbol, bids: book.bids, asks: book.asks,
      },
    },
  };
}
