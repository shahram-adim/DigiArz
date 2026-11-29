import { upsertExchangeObservations } from "./postgrest_upsert.ts";

function assert(condition: unknown, message: string): asserts condition {
  if (!condition) throw new Error(message);
}

const row = {
  exchange: "sarrafex",
  market_symbol: "ADAUSDT",
  base_symbol: "ADA",
  quote_symbol: "USDT",
  asset_name: "Cardano",
  source_url: "https://api.sarrafex.com/Exchanger/query/market",
  source_payload: { symbol: "ADAUSDT", canBuy: true, canSell: true },
  is_active: true,
};

Deno.test("PostgREST upsert uses stable provider/market conflict identity and preserves source evidence", async () => {
  let capturedUrl = "";
  let capturedInit: RequestInit | undefined;
  const count = await upsertExchangeObservations({
    supabaseUrl: "https://example.supabase.co/",
    serviceKey: "test-service-role",
    rows: [row],
    now: () => new Date("2026-11-29T20:00:00.000Z"),
    fetcher: async (url, init) => {
      capturedUrl = String(url);
      capturedInit = init;
      return new Response(null, { status: 201 });
    },
  });

  assert(count === 1, "one observation should be reported as persisted");
  assert(capturedUrl === "https://example.supabase.co/rest/v1/exchange_asset_observations?on_conflict=exchange,market_symbol", "wrong PostgREST endpoint/conflict target");
  assert(capturedInit?.method === "POST", "upsert must use POST");
  const headers = new Headers(capturedInit?.headers);
  assert(headers.get("Prefer") === "resolution=merge-duplicates,return=minimal", "upsert must be idempotent on conflict");
  assert(headers.get("apikey") === "test-service-role", "service role key must be supplied as apikey");
  assert(headers.get("Authorization") === "Bearer test-service-role", "service role bearer must be supplied");
  const body = JSON.parse(String(capturedInit?.body));
  assert(body.length === 1, "expected exactly one row");
  assert(body[0].exchange === "sarrafex" && body[0].market_symbol === "ADAUSDT", "provider identity was lost");
  assert(body[0].source_payload.symbol === "ADAUSDT", "raw provider payload was not retained");
  assert(body[0].last_seen_at === "2026-11-29T20:00:00.000Z", "deterministic observation timestamp missing");
});

Deno.test("empty provider result performs no network request", async () => {
  let called = false;
  const count = await upsertExchangeObservations({
    supabaseUrl: "https://example.supabase.co",
    serviceKey: "test",
    rows: [],
    fetcher: async () => { called = true; return new Response(null, { status: 201 }); },
  });
  assert(count === 0 && !called, "empty provider result must not issue a database request");
});

Deno.test("PostgREST failures are surfaced and not reported as successful persistence", async () => {
  let threw = false;
  try {
    await upsertExchangeObservations({
      supabaseUrl: "https://example.supabase.co",
      serviceKey: "test",
      rows: [row],
      fetcher: async () => new Response("constraint violation", { status: 409 }),
    });
  } catch (error) {
    threw = String(error).includes("409") && String(error).includes("constraint violation");
  }
  assert(threw, "database errors must be propagated with status and response detail");
});

Deno.test("rejects insecure database URLs before issuing a request", async () => {
  let called = false;
  let threw = false;
  try {
    await upsertExchangeObservations({
      supabaseUrl: "http://example.supabase.co",
      serviceKey: "test",
      rows: [row],
      fetcher: async () => { called = true; return new Response(null, { status: 201 }); },
    });
  } catch (error) {
    threw = String(error).includes("HTTPS");
  }
  assert(threw && !called, "non-HTTPS URL must fail before network access");
});
