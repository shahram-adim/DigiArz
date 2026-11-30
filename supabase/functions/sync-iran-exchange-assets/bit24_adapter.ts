type Bit24Page = {
  results: Record<string, unknown>[];
  current_page: number;
  per_page: number;
  total_data: number;
  last_page: number;
  has_paginate: number;
};

function object(value: unknown): Record<string, unknown> | null {
  return value && typeof value === "object" && !Array.isArray(value) ? value as Record<string, unknown> : null;
}

function positiveId(value: unknown): boolean {
  return (typeof value === "number" && Number.isSafeInteger(value) && value > 0) ||
    (typeof value === "string" && /^[1-9][0-9]*$/.test(value));
}

/** Parse the documented Bit24 v2 market schema. Unknown Spot status stays inactive. */
export function parseBit24Market(value: unknown): Record<string, unknown> | null {
  const row = object(value);
  const baseCoin = object(row?.base_coin);
  const quoteCoin = object(row?.quote_coin);
  if (!row || !baseCoin || !quoteCoin || !positiveId(row.id)) return null;

  const base = typeof baseCoin.symbol === "string" ? baseCoin.symbol.trim().toUpperCase() : "";
  const quote = typeof quoteCoin.symbol === "string" ? quoteCoin.symbol.trim().toUpperCase() : "";
  const marketName = typeof row.market_name === "string" ? row.market_name.trim().toUpperCase() : "";
  const baseNameFa = typeof baseCoin.fa_name === "string" ? baseCoin.fa_name.trim() : "";
  if (!/^[A-Z0-9]{2,20}$/.test(base) || !/^[A-Z0-9]{2,20}$/.test(quote) ||
      marketName !== `${base}/${quote}`) return null;

  // The published v2 schema exposes margin/bot status, not Spot status.
  // Never infer Spot tradability from either of those unrelated flags.
  const spotStatus = object(row.spot_order_status);
  const active = row.is_spot_trading_allowed === true ||
    row.is_active === 1 || row.is_active === true ||
    (spotStatus?.index === 1 && typeof spotStatus.index === "number");

  return {
    symbol: base + quote,
    baseAsset: base,
    quoteAsset: quote,
    asset_name: baseNameFa.length > 0 ? baseNameFa.slice(0, 120) : null,
    is_active: active,
    provider_market_id: String(row.id),
    source_payload: row,
  };
}

function parsePage(payload: unknown, requestedPage: number): Bit24Page {
  const root = object(payload);
  const data = object(root?.data);
  if (root?.success !== true || !data || !Array.isArray(data.results) ||
      !Number.isSafeInteger(data.current_page) || !Number.isSafeInteger(data.per_page) ||
      !Number.isSafeInteger(data.total_data) || !Number.isSafeInteger(data.last_page) ||
      !Number.isSafeInteger(data.has_paginate)) {
    throw new Error(`Bit24 v2 page ${requestedPage} response does not match the documented market-list schema`);
  }
  const currentPage = data.current_page as number;
  const perPage = data.per_page as number;
  const total = data.total_data as number;
  const lastPage = data.last_page as number;
  const hasPaginate = data.has_paginate as number;
  if (currentPage !== requestedPage || perPage < 1 || total < 0 ||
      lastPage !== Math.max(1, Math.ceil(total / perPage)) ||
      ![0, 1].includes(hasPaginate) || data.results.length > perPage ||
      (hasPaginate === 1) !== (currentPage < lastPage)) {
    throw new Error(`Bit24 v2 page ${requestedPage} has inconsistent pagination metadata`);
  }
  if (data.results.some((x) => !object(x))) {
    throw new Error(`Bit24 v2 page ${requestedPage} contains malformed market rows`);
  }
  return {
    results: data.results as Record<string, unknown>[],
    current_page: currentPage,
    per_page: perPage,
    total_data: total,
    last_page: lastPage,
    has_paginate: hasPaginate,
  };
}

type FetchOptions = {
  url: string;
  apiKey: string;
  timeoutMs?: number;
  maxPages?: number;
  perPage?: number;
  fetcher?: typeof fetch;
};

/** Fetch the authenticated, documented Bit24 v2 market catalog read-only. */
export async function fetchAllBit24Markets({
  url,
  apiKey,
  timeoutMs = 12000,
  maxPages = 1000,
  perPage = 40,
  fetcher = fetch,
}: FetchOptions): Promise<Record<string, unknown>[]> {
  if (!apiKey.trim()) throw new Error("Bit24 API key is not configured; refusing unauthenticated/undocumented endpoint fallback");
  if (!Number.isSafeInteger(perPage) || perPage < 1 || perPage > 1000) {
    throw new Error("Bit24 perPage must be an integer between 1 and 1000");
  }

  const all: Record<string, unknown>[] = [];
  const pageSignatures = new Set<string>();
  let expectedTotal: number | null = null;
  let expectedLastPage: number | null = null;
  let page = 1;

  while (page <= maxPages) {
    const pageUrl = new URL(url);
    pageUrl.searchParams.set("page", String(page));
    pageUrl.searchParams.set("per_page", String(perPage));
    const response = await fetcher(pageUrl.toString(), {
      headers: {
        accept: "application/json",
        "user-agent": "DigiArz-market-catalog/1.0",
        "X-BIT24-APIKEY": apiKey,
      },
      signal: AbortSignal.timeout(timeoutMs),
    });
    if (!response.ok) throw new Error(`Bit24 HTTP ${response.status} at page ${page}`);
    let payload: unknown;
    try { payload = await response.json(); } catch { throw new Error(`Bit24 invalid JSON at page ${page}`); }
    const parsed = parsePage(payload, page);

    if (expectedTotal === null) expectedTotal = parsed.total_data;
    if (expectedLastPage === null) expectedLastPage = parsed.last_page;
    if (parsed.total_data !== expectedTotal || parsed.last_page !== expectedLastPage) {
      throw new Error("Bit24 pagination metadata changed during catalog fetch");
    }
    const signature = JSON.stringify(parsed.results);
    if (parsed.results.length > 0 && pageSignatures.has(signature)) {
      throw new Error(`Bit24 repeated page ${page}; refusing incomplete catalog`);
    }
    pageSignatures.add(signature);
    all.push(...parsed.results);

    if (page >= expectedLastPage) {
      if (all.length !== expectedTotal) {
        throw new Error(`Bit24 catalog incomplete: expected ${expectedTotal}, received ${all.length}`);
      }
      return all;
    }
    if (parsed.results.length === 0 || parsed.has_paginate !== 1) {
      throw new Error(`Bit24 pagination stopped unexpectedly at page ${page}`);
    }
    page += 1;
  }
  throw new Error(`Bit24 exceeded maximum page count ${maxPages}`);
}
