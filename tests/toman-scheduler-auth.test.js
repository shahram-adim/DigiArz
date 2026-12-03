import test from "node:test";
import assert from "node:assert/strict";
import { isTomanRefreshSchedulerAuthorized } from "../supabase/functions/refresh-toman-market-prices/scheduler-auth.mjs";

test("Toman scheduler auth fails closed when the server secret is absent or too short", async () => {
  assert.equal(await isTomanRefreshSchedulerAuthorized("a".repeat(40), ""), false);
  assert.equal(await isTomanRefreshSchedulerAuthorized("a".repeat(40), "short"), false);
});

test("Toman scheduler auth rejects missing, empty, and incorrect request tokens", async () => {
  const configured = "a".repeat(48);
  assert.equal(await isTomanRefreshSchedulerAuthorized(null, configured), false);
  assert.equal(await isTomanRefreshSchedulerAuthorized("", configured), false);
  assert.equal(await isTomanRefreshSchedulerAuthorized("b".repeat(48), configured), false);
});

test("Toman scheduler auth accepts only an exact high-entropy configured token", async () => {
  const configured = "digiarz-test-scheduler-token-0123456789abcdef";
  assert.equal(await isTomanRefreshSchedulerAuthorized(configured, configured), true);
  assert.equal(await isTomanRefreshSchedulerAuthorized(configured + "x", configured), false);
});
