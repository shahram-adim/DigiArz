function positiveNumber(value) {
  if (value === null || value === undefined || value === "") return null;
  const parsed = Number(String(value).replace(/,/g, ""));
  return Number.isFinite(parsed) && parsed > 0 ? parsed : null;
}

/**
 * Keep the last executed trade distinct from the live order-book quote.
 * A bid/ask pair is not a traded price and must never be promoted to one.
 */
export function readWallexObservation(stats = {}) {
  const lastTradePrice = positiveNumber(stats.lastPrice);
  return {
    lastTradePrice,
    bid: positiveNumber(stats.bidPrice),
    ask: positiveNumber(stats.askPrice),
    tradeStatus: lastTradePrice === null ? "no_recent_trade" : "last_trade_available",
  };
}
