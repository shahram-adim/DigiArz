import test from "node:test";
import assert from "node:assert/strict";
import { evaluateVenueExecutionGate } from "../scripts/venue-execution-gate.mjs";

const now = Date.parse("2026-12-06T12:00:30.000Z");
function fixture(overrides = {}) {
  return {
    provider: "Gate.io", symbol: "ABC_USDT", active: true,
    eventTimestamp: "2026-12-06T12:00:00.000Z",
    rules: { known: true, minQuantity: "0.1", maxQuantity: "100", quantityStep: "0.1", priceStep: "0.01", minFunds: "1" },
    book: { provider: "Gate.io", symbol: "ABC_USDT",
      bids: [["10.00", "5"], ["9.99", "10"]],
      asks: [["10.01", "5"], ["10.02", "10"]] },
    ...overrides,
  };
}
const policy = { now, maxAgeMs: 60_000, maxSpreadBps: 20, maxSlippageBps: 20 };

test("allows buy only against same-venue fresh asks with sufficient depth", () => {
  const result = evaluateVenueExecutionGate(fixture(), { side: "buy", quantity: "4.5" }, policy);
  assert.equal(result.pass, true);
  assert.equal(result.provider, "Gate.io");
  assert.equal(result.worstConsumedPrice, "10.01");
  assert.equal(result.bestExecutablePrice, "10.01");
  assert.equal(result.levelsConsumed, 1);
});
test("rejects venue or symbol identity mismatch", () => {
  const s = fixture({ book: { ...fixture().book, provider: "KuCoin" } });
  assert.equal(evaluateVenueExecutionGate(s, { side: "buy", quantity: "1" }, policy).reason, "venue_market_identity_mismatch");
});
test("rejects stale, missing, and future provider event timestamps", () => {
  for (const eventTimestamp of ["2026-12-06T11:58:00.000Z", null, "2026-12-06T12:01:00.000Z"]) {
    assert.equal(evaluateVenueExecutionGate(fixture({ eventTimestamp }), { side: "buy", quantity: "1" }, policy).pass, false);
  }
});
test("rejects disabled markets and unknown trading rules", () => {
  assert.equal(evaluateVenueExecutionGate(fixture({ active: false }), { side: "buy", quantity: "1" }, policy).reason, "market_not_active");
  assert.equal(evaluateVenueExecutionGate(fixture({ rules: { known: false } }), { side: "buy", quantity: "1" }, policy).reason, "venue_rules_unknown");
});
test("rejects crossed, empty, and insufficient-depth books", () => {
  const crossed = fixture({ book: { ...fixture().book, bids: [["10.02", "5"]] } });
  assert.equal(evaluateVenueExecutionGate(crossed, { side: "buy", quantity: "1" }, policy).reason, "crossed_or_locked_order_book");
  const empty = fixture({ book: { ...fixture().book, asks: [] } });
  assert.equal(evaluateVenueExecutionGate(empty, { side: "buy", quantity: "1" }, policy).reason, "empty_order_book_side");
  assert.equal(evaluateVenueExecutionGate(fixture(), { side: "buy", quantity: "50" }, policy).reason, "insufficient_order_book_depth");
});
test("rejects excessive spread and slippage", () => {
  const wide = fixture({ book: { ...fixture().book, asks: [["10.50", "10"]] } });
  assert.equal(evaluateVenueExecutionGate(wide, { side: "buy", quantity: "1" }, { ...policy, maxSpreadBps: 5 }).reason, "spread_limit_exceeded");
  const thin = fixture({ book: { ...fixture().book, asks: [["10.01", "1"], ["10.10", "10"]] } });
  assert.equal(evaluateVenueExecutionGate(thin, { side: "buy", quantity: "2" }, { ...policy, maxSlippageBps: 10 }).reason, "slippage_limit_exceeded");
});
test("measures slippage by depth-weighted VWAP rather than the worst consumed level", () => {
  const thinTail = fixture({
    book: {
      provider: "Gate.io", symbol: "ABC_USDT",
      bids: [["10.00", "5"]],
      asks: [["10.01", "1"], ["10.10", "1"]],
    },
  });
  const result = evaluateVenueExecutionGate(
    thinTail,
    { side: "buy", quantity: "2" },
    { ...policy, maxSlippageBps: 50 },
  );
  assert.equal(result.pass, true);
  assert.equal(result.worstConsumedPrice, "10.1");
  assert.equal(result.quoteFunds, "20.11");
  assert.ok(result.slippageBps > 44 && result.slippageBps < 46);
});

test("measures sell-side slippage from depth-weighted VWAP against best bid", () => {
  const thinTail = fixture({
    book: {
      provider: "Gate.io", symbol: "ABC_USDT",
      bids: [["10.00", "1"], ["9.90", "1"]],
      asks: [["10.01", "5"]],
    },
  });
  const result = evaluateVenueExecutionGate(
    thinTail,
    { side: "sell", quantity: "2" },
    { ...policy, maxSlippageBps: 50 },
  );
  assert.equal(result.pass, true);
  assert.equal(result.bestExecutablePrice, "10");
  assert.equal(result.worstConsumedPrice, "9.9");
  assert.equal(result.quoteFunds, "19.9");
  assert.equal(result.slippageBps, 50);
});

test("enforces exact quantity and price increments and minimums", () => {
  assert.equal(evaluateVenueExecutionGate(fixture(), { side: "buy", quantity: "0.05" }, policy).reason, "below_minimum_quantity");
  assert.equal(evaluateVenueExecutionGate(fixture(), { side: "buy", quantity: "0.15" }, policy).reason, "quantity_increment_violation");
  const badTick = fixture({ book: { ...fixture().book, asks: [["10.015", "5"]] } });
  assert.equal(evaluateVenueExecutionGate(badTick, { side: "buy", quantity: "1" }, policy).reason, "price_increment_violation");
});
test("fails closed when quantity or price increments are missing", () => {
  for (const rules of [
    { ...fixture().rules, quantityStep: null },
    { ...fixture().rules, priceStep: null },
  ]) {
    assert.equal(evaluateVenueExecutionGate(fixture({ rules }), { side: "buy", quantity: "1" }, policy).reason, "venue_increments_unknown");
  }
});

test("requires explicit spread and slippage policy", () => {
  assert.equal(evaluateVenueExecutionGate(fixture(), { side: "buy", quantity: "1" }, { now }).reason, "spread_or_slippage_policy_missing");
});
test("uses bid side for sells and rejects malformed decimal input", () => {
  const result = evaluateVenueExecutionGate(fixture(), { side: "sell", quantity: "1" }, policy);
  assert.equal(result.pass, true);
  assert.equal(result.worstConsumedPrice, "10");
  assert.equal(evaluateVenueExecutionGate(fixture(), { side: "buy", quantity: "1e-8" }, policy).pass, false);
});
test("rejects unsorted books and preserves fractional prices without truncation", () => {
  const unsorted = fixture({ book: { ...fixture().book, asks: [["10.02", "1"], ["10.01", "5"]] } });
  assert.equal(evaluateVenueExecutionGate(unsorted, { side: "buy", quantity: "1" }, policy).reason, "unordered_ask_book");
  const fractional = fixture({ book: { ...fixture().book, bids: [["10.005", "5"]], asks: [["10.015", "5"]] },
    rules: { known: true, minQuantity: "0.1", quantityStep: "0.1", priceStep: "0.001", minFunds: "1" } });
  const result = evaluateVenueExecutionGate(fractional, { side: "buy", quantity: "1" }, policy);
  assert.equal(result.pass, true);
  assert.equal(result.bestExecutablePrice, "10.015");
  assert.equal(result.quoteFunds, "10.015");
});
