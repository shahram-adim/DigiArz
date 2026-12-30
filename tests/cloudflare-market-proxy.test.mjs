import test from "node:test";
import assert from "node:assert/strict";
import worker from "../cloudflare/market-proxy/worker.js";

const base = "https://market-api.digiarz-market.ir/market-data";
const headers = {
  Origin: "https://shahram-adim.github.io",
  "Content-Type": "application/json",
  Authorization: "Bearer user-jwt",
  apikey: "sb_publishable_test",
};

test("rejects paths outside the single proxy route", async () => {
  const response = await worker.fetch(new Request("https://proxy.example/other", { method: "POST", headers, body: "{}" }));
  assert.equal(response.status, 404);
});

test("handles browser preflight without contacting upstream", async () => {
  const response = await worker.fetch(new Request(base, { method: "OPTIONS", headers: { Origin: headers.Origin } }));
  assert.equal(response.status, 204);
  assert.equal(response.headers.get("Access-Control-Allow-Origin"), headers.Origin);
});

test("rejects unknown browser origins", async () => {
  const response = await worker.fetch(new Request(base, { method: "POST", headers: { ...headers, Origin: "https://evil.example" }, body: "{}" }));
  assert.equal(response.status, 403);
});

test("requires the existing Supabase session and publishable key", async () => {
  const response = await worker.fetch(new Request(base, { method: "POST", headers: { Origin: headers.Origin, "Content-Type": "application/json" }, body: "{}" }));
  assert.equal(response.status, 401);
});

test("rejects oversized bodies", async () => {
  const response = await worker.fetch(new Request(base, { method: "POST", headers, body: "x".repeat(16 * 1024 + 1) }));
  assert.equal(response.status, 413);
});

test("rejects non-JSON requests", async () => {
  const response = await worker.fetch(new Request(base, { method: "POST", headers: { ...headers, "Content-Type": "text/plain" }, body: "x" }));
  assert.equal(response.status, 415);
});
