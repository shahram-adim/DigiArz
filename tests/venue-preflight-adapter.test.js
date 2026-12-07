import test from "node:test";
import assert from "node:assert/strict";
import { adaptVenuePreflightRow } from "../scripts/venue-preflight-adapter.mjs";
import { evaluateVenueExecutionGate } from "../scripts/venue-execution-gate.mjs";

function row(overrides = {}) {
  return {
    provider: "KuCoin", venue_symbol: "ABC-USDT",
    checks: { active_market: true },
    market_rules: {
      minimum_rules_known: true, min_base_amount: "0.01", min_quote_amount: "5",
      min_funds: "5", amount_precision: null, price_precision: null,
      base_increment: "0.001", quote_increment: "0.1", price_increment: "0.01",
    },
    orderbook: {
      provider: "KuCoin", venue_symbol: "ABC-USDT",
      provider_timestamp: "2026-12-06T20:00:00.000Z",
      bids: [["9.99", "10"], ["9.98", "20"]],
      asks: [["10.01", "10"], ["10.02", "20"]],
    },
    ...overrides,
  };
}

test("adapts provider event time, exact venue identity, increments and full depth", () => {
  const adapted = adaptVenuePreflightRow(row());
  assert.equal(adapted.ok, true);
  assert.equal(adapted.snapshot.eventTimestamp, "2026-12-06T20:00:00.000Z");
  assert.equal(adapted.snapshot.rules.quantityStep, "0.001");
  assert.equal(adapted.snapshot.rules.priceStep, "0.01");
  assert.deepEqual(adapted.snapshot.book.asks, [["10.01", "10"], ["10.02", "20"]]);
});

test("normalizes scientific-notation minima and enforces the stricter quote minimum", () => {
  const adapted = adaptVenuePreflightRow(row({ market_rules: {
    ...row().market_rules, min_base_amount: 1e-8, min_quote_amount: 8, min_funds: 5,
  } }));
  assert.equal(adapted.ok, true);
  assert.equal(adapted.snapshot.rules.minQuantity, "0.00000001");
  assert.equal(adapted.snapshot.rules.minFunds, "8");
});

test("fails closed when a reported minimum or increment cannot be represented exactly", () => {
  const badMinimum = row({ market_rules: { ...row().market_rules, min_base_amount: 1e-19 } });
  assert.equal(adaptVenuePreflightRow(badMinimum).reason, "invalid_market_minimum_or_maximum_decimal");
  const badIncrement = row({ market_rules: { ...row().market_rules, base_increment: "1e-19" } });
  assert.equal(adaptVenuePreflightRow(badIncrement).reason, "invalid_market_increment_decimal");
  const missingTick = row({ market_rules: { ...row().market_rules, price_precision: null, price_increment: null } });
  assert.equal(adaptVenuePreflightRow(missingTick).reason, "market_increment_or_precision_unknown");
});

test("does not substitute local collection time for a missing provider event timestamp", () => {
  const source = row();
  source.orderbook.provider_timestamp = null;
  assert.deepEqual(adaptVenuePreflightRow(source), {
    ok: false, reason: "provider_event_timestamp_missing_or_invalid",
  });
});

test("rejects mismatched venue identity and unknown market rules", () => {
  const mismatch = row({ orderbook: { ...row().orderbook, venue_symbol: "OTHER-USDT" } });
  assert.equal(adaptVenuePreflightRow(mismatch).reason, "venue_market_identity_mismatch");
  const unknown = row({ market_rules: { ...row().market_rules, minimum_rules_known: false } });
  assert.equal(adaptVenuePreflightRow(unknown).reason, "venue_rules_unknown");
});

test("adapted depth is evaluated by the exact-decimal gate without float conversion", () => {
  const adapted = adaptVenuePreflightRow(row());
  assert.equal(adapted.ok, true);
  const result = evaluateVenueExecutionGate(adapted.snapshot, { side: "buy", quantity: "1.4" }, {
    now: Date.parse("2026-12-06T20:00:30.000Z"),
    maxAgeMs: 60_000, maxSpreadBps: 30, maxSlippageBps: 20,
  });
  assert.equal(result.pass, true);
  assert.equal(result.bestExecutablePrice, "10.01");
  assert.equal(result.worstConsumedPrice, "10.01");
  assert.equal(result.levelsConsumed, 1);
});

test("gate rejects stale provider event time even when the adapter accepts its shape", () => {
  const adapted = adaptVenuePreflightRow(row());
  const result = evaluateVenueExecutionGate(adapted.snapshot, { side: "buy", quantity: "2" }, {
    now: Date.parse("2026-12-06T20:02:00.000Z"),
    maxAgeMs: 60_000, maxSpreadBps: 30, maxSlippageBps: 20,
  });
  assert.equal(result.pass, false);
  assert.equal(result.reason, "provider_timestamp_missing_future_or_stale");
});


test("maps the actual preflight report's quantity steps and venue maximums", () => {
  const source = row({
    market_rules: {
      minimum_rules_known: true,
      execution_increments_known: true,
      min_base_amount: "0.01",
      max_base_amount: "1.5",
      min_quote_amount: "5",
      min_funds: "6",
      max_quote_amount: "12",
      quantity_step: "0.001",
      price_step: "0.01",
      amount_precision: 3,
      price_precision: 2,
    },
  });
  const adapted = adaptVenuePreflightRow(source);
  assert.equal(adapted.ok, true);
  assert.equal(adapted.snapshot.rules.quantityStep, "0.001");
  assert.equal(adapted.snapshot.rules.priceStep, "0.01");
  assert.equal(adapted.snapshot.rules.maxQuantity, "1.5");
  assert.equal(adapted.snapshot.rules.minFunds, "6");
  assert.equal(adapted.snapshot.rules.maxFunds, "12");

  const overMaximumQuantity = evaluateVenueExecutionGate(
    adapted.snapshot, { side: "buy", quantity: "1.501" },
    { now: Date.parse("2026-12-06T20:00:30.000Z"), maxAgeMs: 60_000, maxSpreadBps: 30, maxSlippageBps: 20 },
  );
  assert.equal(overMaximumQuantity.reason, "above_maximum_quantity");

  const overMaximumFunds = evaluateVenueExecutionGate(
    adapted.snapshot, { side: "buy", quantity: "1.4" },
    { now: Date.parse("2026-12-06T20:00:30.000Z"), maxAgeMs: 60_000, maxSpreadBps: 30, maxSlippageBps: 20 },
  );
  assert.equal(overMaximumFunds.reason, "above_maximum_order_funds");
});

test("rejects malformed reported venue maximums rather than dropping the constraint", () => {
  const source = row({
    market_rules: { ...row().market_rules, max_base_amount: "not-a-number" },
  });
  assert.equal(adaptVenuePreflightRow(source).reason, "invalid_market_minimum_or_maximum_decimal");
});
