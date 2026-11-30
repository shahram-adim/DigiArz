import { fetchAllKifpoolCoins } from "./kifpool_pagination.ts";

function assert(condition: unknown, message: string): asserts condition {
  if (!condition) throw new Error(message);
}
function response(coins: unknown[], status = 200, errors?: unknown[]) {
  return new Response(JSON.stringify({
    data: { coinList: { coins } },
    ...(errors ? { errors } : {}),
  }), { status, headers: { "content-type": "application/json" } });
}
const options = {
  url: "https://kifpool.me/api/graphql",
  headers: { "content-type": "application/json" },
  body: {
    operationName: "headerCoins",
    variables: { search: "", offset: 0, limit: 2000 },
    extensions: { persistedQuery: { version: 1, sha256Hash: "fixture" } },
  },
};

Deno.test("Kifpool pagination collects more than 2,000 coins without truncation", async () => {
  const calls: number[] = [];
  const all = Array.from({ length: 4500 }, (_, i) => ({ id: i + 1, symbol: `C${i + 1}` }));
  const payload = await fetchAllKifpoolCoins({
    ...options,
    fetcher: async (_input, init) => {
      const request = JSON.parse(String(init?.body));
      const offset = request.variables.offset as number;
      const limit = request.variables.limit as number;
      calls.push(offset);
      return response(all.slice(offset, offset + limit));
    },
  });
  const coins = payload.data?.coinList?.coins ?? [];
  assert(calls.join(",") === "0,2000,4000", `unexpected offsets: ${calls.join(",")}`);
  assert(coins.length === 4500, `expected 4,500 coins, got ${coins.length}`);
  assert((coins[0] as { id: number }).id === 1, "first coin was not preserved");
  assert((coins[4499] as { id: number }).id === 4500, "last coin was not preserved");
});

Deno.test("Kifpool exact page multiples are confirmed with a final empty page", async () => {
  const all = Array.from({ length: 4000 }, (_, i) => ({ symbol: `C${i + 1}` }));
  const offsets: number[] = [];
  const payload = await fetchAllKifpoolCoins({
    ...options,
    fetcher: async (_input, init) => {
      const request = JSON.parse(String(init?.body));
      const offset = request.variables.offset as number;
      offsets.push(offset);
      return response(all.slice(offset, offset + 2000));
    },
  });
  assert(offsets.join(",") === "0,2000,4000", "exact multiple must request a terminal page");
  assert(payload.data?.coinList?.coins?.length === 4000, "exact-multiple catalog was truncated");
});

Deno.test("Kifpool pagination fails closed on HTTP, GraphQL, malformed and repeated-page responses", async () => {
  const cases: Array<[string, typeof fetch]> = [
    ["HTTP", async () => response([], 503)],
    ["GraphQL", async () => response([], 200, [{ message: "provider error" }])],
    ["malformed", async () => new Response(JSON.stringify({ data: { coinList: {} } }), { status: 200 })],
    ["repeated", async () => response(Array.from({ length: 2000 }, (_, i) => ({ symbol: `C${i}` })))],
  ];
  for (const [label, fetcher] of cases) {
    let rejected = false;
    try {
      await fetchAllKifpoolCoins({ ...options, fetcher });
    } catch {
      rejected = true;
    }
    assert(rejected, `expected ${label} response to reject`);
  }
});
