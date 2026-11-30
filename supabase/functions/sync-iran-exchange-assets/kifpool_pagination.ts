export type KifpoolGraphqlPayload = {
  data?: {
    coinList?: {
      coins?: unknown[];
      [key: string]: unknown;
    };
    [key: string]: unknown;
  };
  errors?: unknown[];
  [key: string]: unknown;
};

type FetchKifpoolOptions = {
  url: string;
  headers: Record<string, string>;
  body: {
    operationName: string;
    variables: Record<string, unknown>;
    extensions: Record<string, unknown>;
  };
  pageSize?: number;
  timeoutMs?: number;
  fetcher?: typeof fetch;
};

/**
 * Fetch every Kifpool coinList page using the offset/limit variables already
 * defined by its persisted GraphQL operation. A repeated full page is treated
 * as a provider pagination failure rather than silently accepting <= 2,000 rows.
 * The caller receives a combined payload only after every page succeeds.
 */
export async function fetchAllKifpoolCoins({
  url,
  headers,
  body,
  pageSize = 2000,
  timeoutMs = 15000,
  fetcher = fetch,
}: FetchKifpoolOptions): Promise<KifpoolGraphqlPayload> {
  if (!Number.isSafeInteger(pageSize) || pageSize < 1) {
    throw new Error("Kifpool page size must be a positive safe integer");
  }

  let firstPayload: KifpoolGraphqlPayload | null = null;
  const allCoins: unknown[] = [];
  const pageSignatures = new Set<string>();
  let offset = 0;

  while (true) {
    const response = await fetcher(url, {
      method: "POST",
      headers,
      body: JSON.stringify({
        ...body,
        variables: { ...body.variables, offset, limit: pageSize },
      }),
      signal: AbortSignal.timeout(timeoutMs),
    });
    if (!response.ok) throw new Error(`Kifpool HTTP ${response.status} at offset ${offset}`);

    let payload: KifpoolGraphqlPayload;
    try {
      payload = await response.json() as KifpoolGraphqlPayload;
    } catch {
      throw new Error(`Kifpool returned invalid JSON at offset ${offset}`);
    }

    if (Array.isArray(payload.errors) && payload.errors.length > 0) {
      throw new Error(`Kifpool GraphQL errors at offset ${offset}`);
    }
    const coins = payload.data?.coinList?.coins;
    if (!Array.isArray(coins)) {
      throw new Error(`Kifpool coinList.coins is missing or malformed at offset ${offset}`);
    }
    if (coins.length > pageSize) {
      throw new Error(`Kifpool exceeded requested page size at offset ${offset}`);
    }
    if (!firstPayload) firstPayload = payload;

    if (coins.length > 0) {
      const signature = JSON.stringify(coins);
      if (pageSignatures.has(signature)) {
        throw new Error(`Kifpool repeated a page at offset ${offset}; refusing incomplete catalog`);
      }
      pageSignatures.add(signature);
      allCoins.push(...coins);
    }

    if (coins.length < pageSize) break;
    offset += coins.length;
    if (!Number.isSafeInteger(offset)) {
      throw new Error("Kifpool pagination offset exceeded the safe integer range");
    }
  }

  if (!firstPayload) throw new Error("Kifpool returned no catalog response");
  return {
    ...firstPayload,
    data: {
      ...firstPayload.data,
      coinList: {
        ...firstPayload.data?.coinList,
        coins: allCoins,
      },
    },
  };
}
