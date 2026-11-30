type Bit24Page = {
  results: Record<string, unknown>[];
  current_page: number;
  per_page: number;
  total_data: number;
  has_paginate: number;
};

function object(value: unknown): Record<string, unknown> | null {
  return value && typeof value === "object" && !Array.isArray(value) ? value as Record<string, unknown> : null;
}

export function parseBit24Market(value: unknown): Record<string, unknown> | null {
  const row = object(value);
  if (!row) return null;
  const marketId = row.id;
  const baseId = row.base_coin_id;
  const quoteId = row.quote_coin_id;
  const base = typeof row.base_coin_symbol === "string" ? row.base_coin_symbol.trim().toUpperCase() : "";
  const quote = typeof row.quote_coin_symbol === "string" ? row.quote_coin_symbol.trim().toUpperCase() : "";
  const baseNameFa = typeof row.base_coin_fa_name === "string" ? row.base_coin_fa_name.trim() : "";
  const market = base && quote ? base + quote : "";
  if (!(typeof marketId === "number" || typeof marketId === "string") ||
      !(typeof baseId === "number" || typeof baseId === "string") ||
      !(typeof quoteId === "number" || typeof quoteId === "string") ||
      !/^[A-Z0-9]{2,20}$/.test(base) || !/^[A-Z0-9]{2,20}$/.test(quote) ||
      !/^[A-Z0-9]{4,40}$/.test(market)) return null;
  const active = row.is_active === 1 || row.is_active === true;
  return {
    symbol: market,
    baseAsset: base,
    quoteAsset: quote,
    asset_name: baseNameFa.length > 0 ? baseNameFa.slice(0, 120) : null,
    is_active: active,
    provider_market_id: String(marketId),
    provider_base_coin_id: String(baseId),
    provider_quote_coin_id: String(quoteId),
    source_payload: row,
  };
}

function parsePage(payload: unknown, requestedPage: number): Bit24Page {
  const root = object(payload);
  const data = object(root?.data) ?? root;
  if (!data || !Array.isArray(data.results) ||
      !Number.isSafeInteger(data.current_page) || !Number.isSafeInteger(data.per_page) ||
      !Number.isSafeInteger(data.total_data) || !Number.isSafeInteger(data.has_paginate)) {
    throw new Error(`Bit24 page ${requestedPage} response does not match the documented market-list schema`);
  }
  const currentPage = data.current_page as number;
  const perPage = data.per_page as number;
  const total = data.total_data as number;
  const hasPaginate = data.has_paginate as number;
  if (currentPage !== requestedPage || perPage < 1 || total < 0 ||
      ![0, 1].includes(hasPaginate) || data.results.length > perPage) {
    throw new Error(`Bit24 page ${requestedPage} has inconsistent pagination metadata`);
  }
  return {
    results: data.results.filter((x): x is Record<string, unknown> => !!x && typeof x === "object" && !Array.isArray(x)),
    current_page: currentPage,
    per_page: perPage,
    total_data: total,
    has_paginate: hasPaginate,
  };
}

type FetchOptions = {
  url: string;
  timeoutMs?: number;
  maxPages?: number;
  fetcher?: typeof fetch;
};

/** Page through Bit24 markets; reject any incomplete or inconsistent response. */
export async function fetchAllBit24Markets({
  url,
  timeoutMs = 12000,
  maxPages = 1000,
  fetcher = fetch,
}: FetchOptions): Promise<Record<string, unknown>[]> {
  const all: Record<string, unknown>[] = [];
  const pageSignatures = new Set<string>();
  let expectedTotal: number | null = null;
  let expectedPageSize: number | null = null;
  let page = 1;

  while (page <= maxPages) {
    const pageUrl = new URL(url);
    pageUrl.searchParams.set("page", String(page));
    const response = await fetcher(pageUrl.toString(), {
      headers: { accept: "application/json", "user-agent": "DigiArz-market-catalog/1.0" },
      signal: AbortSignal.timeout(timeoutMs),
    });
    if (!response.ok) throw new Error(`Bit24 HTTP ${response.status} at page ${page}`);
    let payload: unknown;
    try { payload = await response.json(); } catch { throw new Error(`Bit24 invalid JSON at page ${page}`); }
    const parsed = parsePage(payload, page);

    if (expectedTotal === null) expectedTotal = parsed.total_data;
    if (expectedPageSize === null) expectedPageSize = parsed.per_page;
    if (parsed.total_data !== expectedTotal || parsed.per_page !== expectedPageSize) {
      throw new Error("Bit24 pagination metadata changed during catalog fetch");
    }
    const signature = JSON.stringify(parsed.results);
    if (parsed.results.length > 0 && pageSignatures.has(signature)) {
      throw new Error(`Bit24 repeated page ${page}; refusing incomplete catalog`);
    }
    pageSignatures.add(signature);
    all.push(...parsed.results);

    const expectedPages = Math.ceil(expectedTotal / expectedPageSize);
    if (parsed.has_paginate === 0 || page >= expectedPages) {
      if (all.length !== expectedTotal) {
        throw new Error(`Bit24 catalog incomplete: expected ${expectedTotal}, received ${all.length}`);
      }
      return all;
    }
    if (parsed.results.length === 0 || parsed.has_paginate !== 1 || page >= expectedPages) {
      throw new Error(`Bit24 pagination stopped unexpectedly at page ${page}`);
    }
    page += 1;
  }
  throw new Error(`Bit24 exceeded maximum page count ${maxPages}`);
}
