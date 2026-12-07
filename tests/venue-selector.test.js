import test from "node:test";
import assert from "node:assert/strict";
import { selectVenue } from "../scripts/venue-selector.mjs";
const policy = { maxSpreadBps: "20", maxSlippageBps: "15", ranking: ["spread_bps", "slippage_bps"], tieBreakers: [{ field: "provider", direction: "asc" }, { field: "venue_symbol", direction: "asc" }] };
function candidate(overrides = {}) {
  return { provider: "Gate.io", venue_symbol: "ABC_USDT", preflight_pass: true, execution_gate_pass: true, active_market: true, identity_valid: true, fresh: true, sufficient_depth: true, spread_bps: "2.5", slippage_bps: "1.25", ...overrides };
}
test("blocks with explicit no-policy instead of selecting by hidden defaults", () => assert.deepEqual(selectVenue([candidate()], undefined), { status: "blocked", reason: "no-policy", selected: null }));
test("blocks incomplete or malformed policies", () => {
  assert.equal(selectVenue([candidate()], { ...policy, tieBreakers: [] }).reason, "incomplete-policy");
  assert.equal(selectVenue([candidate()], { ...policy, maxSpreadBps: "NaN" }).reason, "invalid-policy-limits");
});
test("requires explicit ranking and deterministic tie-break rules", () => {
  assert.equal(selectVenue([candidate()], { ...policy, ranking: [] }).reason, "incomplete-policy");
  assert.equal(selectVenue([candidate()], { ...policy, tieBreakers: [{ field: "unknown", direction: "asc" }] }).reason, "invalid-policy-tie-breakers");
});
test("rejects stale, inactive, invalid-identity and insufficient-depth candidates", () => {
  for (const rejected of [{ fresh: false }, { active_market: false }, { identity_valid: false }, { sufficient_depth: false }, { execution_gate_pass: false }, { preflight_pass: false }]) assert.equal(selectVenue([candidate(rejected)], policy).reason, "no-eligible-candidate");
});
test("rejects malformed or missing venue identity", () => {
  assert.equal(selectVenue([candidate({ provider: " " })], policy).reason, "no-eligible-candidate");
  assert.equal(selectVenue([candidate({ venue_symbol: null })], policy).reason, "no-eligible-candidate");
});
test("enforces explicit spread and slippage limits", () => {
  assert.equal(selectVenue([candidate({ spread_bps: "20.0001" })], policy).reason, "no-eligible-candidate");
  assert.equal(selectVenue([candidate({ slippage_bps: "15.0001" })], policy).reason, "no-eligible-candidate");
});
test("ranks only according to supplied policy and tie-breakers", () => {
  const a = candidate({ provider: "Gate.io", spread_bps: "2", slippage_bps: "2" });
  const b = candidate({ provider: "KuCoin", spread_bps: "1", slippage_bps: "9" });
  assert.equal(selectVenue([a, b], policy).selected.provider, "KuCoin");
  assert.equal(selectVenue([a, b], { ...policy, ranking: ["slippage_bps", "spread_bps"] }).selected.provider, "Gate.io");
});
test("uses exact decimal comparisons rather than floating point", () => {
  const slightlyBetter = candidate({ provider: "KuCoin", spread_bps: "0.100000000000000001" });
  const better = candidate({ provider: "Gate.io", spread_bps: "0.1" });
  assert.equal(selectVenue([slightlyBetter, better], policy).selected.provider, "Gate.io");
});
test("uses supplied deterministic tie-breaker and blocks unresolved ties", () => {
  const a = candidate({ provider: "Gate.io", spread_bps: "1", slippage_bps: "1" });
  const b = candidate({ provider: "KuCoin", spread_bps: "1", slippage_bps: "1" });
  assert.equal(selectVenue([b, a], policy).selected.provider, "Gate.io");
  assert.equal(selectVenue([a, candidate({ provider: "Gate.io", spread_bps: "1", slippage_bps: "1" })], { ...policy, tieBreakers: [{ field: "provider", direction: "asc" }] }).reason, "unresolved-tie");
});
test("never mutates candidate input order or candidate records", () => {
  const rows = [candidate({ provider: "KuCoin" }), candidate({ provider: "Gate.io" })], before = JSON.stringify(rows);
  selectVenue(rows, policy);
  assert.equal(JSON.stringify(rows), before);
});
