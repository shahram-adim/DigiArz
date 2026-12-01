import { assertEquals } from "jsr:@std/assert";
import { authorizeSyncRequest } from "./request_authorization.ts";

const supabaseUrl = "https://project.example";
const anonKey = "public-test-key";
const cronSecret = "0123456789abcdef0123456789abcdef";

function request(headers: HeadersInit = {}): Request {
  return new Request("https://function.example/sync", {
    method: "POST",
    headers,
  });
}

Deno.test("rejects a request without bearer or scheduler credentials before calling RPC", async () => {
  let calls = 0;
  const result = await authorizeSyncRequest(request(), {
    supabaseUrl,
    anonKey,
    cronSecret,
    fetcher: async () => {
      calls++;
      return Response.json(true);
    },
  });

  assertEquals(result.authorized, false);
  if (!result.authorized) assertEquals(result.response.status, 401);
  assertEquals(calls, 0);
});

Deno.test("requires a non-empty bearer token", async () => {
  const result = await authorizeSyncRequest(request({ Authorization: "Bearer " }), {
    supabaseUrl,
    anonKey,
    cronSecret,
    fetcher: async () => Response.json(true),
  });

  assertEquals(result.authorized, false);
  if (!result.authorized) assertEquals(result.response.status, 401);
});

Deno.test("accepts only HTTP-success with the literal boolean true from the admin RPC", async () => {
  const rejectedBodies: unknown[] = [false, "true", 1, { success: true }, null];
  for (const body of rejectedBodies) {
    const result = await authorizeSyncRequest(request({ Authorization: "Bearer user-jwt" }), {
      supabaseUrl,
      anonKey,
      cronSecret,
      fetcher: async () => Response.json(body),
    });
    assertEquals(result.authorized, false);
    if (!result.authorized) assertEquals(result.response.status, 403);
  }
});

Deno.test("rejects a true body when the admin RPC returns a non-success HTTP status", async () => {
  const result = await authorizeSyncRequest(request({ Authorization: "Bearer user-jwt" }), {
    supabaseUrl,
    anonKey,
    cronSecret,
    fetcher: async () => Response.json(true, { status: 403 }),
  });

  assertEquals(result.authorized, false);
  if (!result.authorized) assertEquals(result.response.status, 403);
});

Deno.test("calls the exact admin RPC with the caller bearer and publishable anon key", async () => {
  let calledUrl = "";
  let calledInit: RequestInit | undefined;
  const result = await authorizeSyncRequest(request({ Authorization: "Bearer user-jwt" }), {
    supabaseUrl,
    anonKey,
    cronSecret,
    fetcher: async (input, init) => {
      calledUrl = String(input);
      calledInit = init;
      return Response.json(true);
    },
  });

  assertEquals(result, { authorized: true, mode: "super_admin_full_catalog" });
  assertEquals(calledUrl, `${supabaseUrl}/rest/v1/rpc/is_current_user_super_admin`);
  const headers = new Headers(calledInit?.headers);
  assertEquals(calledInit?.method, "POST");
  assertEquals(headers.get("apikey"), anonKey);
  assertEquals(headers.get("Authorization"), "Bearer user-jwt");
  assertEquals(headers.get("Content-Type"), "application/json");
  assertEquals(calledInit?.body, "{}");
});

Deno.test("fails closed with 503 when the authorization RPC cannot be reached", async () => {
  const result = await authorizeSyncRequest(request({ Authorization: "Bearer user-jwt" }), {
    supabaseUrl,
    anonKey,
    cronSecret,
    fetcher: async () => {
      throw new Error("network unavailable");
    },
  });

  assertEquals(result.authorized, false);
  if (!result.authorized) assertEquals(result.response.status, 503);
});

Deno.test("accepts the dedicated scheduler secret without calling the admin RPC", async () => {
  let calls = 0;
  const result = await authorizeSyncRequest(request({ "x-digiarz-cron-secret": cronSecret }), {
    supabaseUrl,
    anonKey,
    cronSecret,
    fetcher: async () => {
      calls++;
      return Response.json(false);
    },
  });

  assertEquals(result, { authorized: true, mode: "scheduled_three_provider" });
  assertEquals(calls, 0);
});

Deno.test("a short configured scheduler secret cannot authorize a request", async () => {
  const result = await authorizeSyncRequest(request({ "x-digiarz-cron-secret": "short-secret" }), {
    supabaseUrl,
    anonKey,
    cronSecret: "short-secret",
    fetcher: async () => Response.json(false),
  });

  assertEquals(result.authorized, false);
  if (!result.authorized) assertEquals(result.response.status, 401);
});
