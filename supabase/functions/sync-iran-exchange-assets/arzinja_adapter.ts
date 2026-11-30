export type ArzinjaMarket = {
  market_symbol: string;
  base_symbol: string;
  quote_symbol: string;
  asset_name: string | null;
  asset_slug: string | null;
  is_active: boolean;
};

function object(value: unknown): Record<string, unknown> | null {
  return value && typeof value === "object" && !Array.isArray(value) ? value as Record<string, unknown> : null;
}

function clean(value: unknown): string | null {
  if (typeof value !== "string" && typeof value !== "number") return null;
  const normalized = String(value).trim().toUpperCase();
  return /^[A-Z0-9]{2,20}$/.test(normalized) ? normalized : null;
}

/** Validate and unwrap the documented result array (or a fully fetched page array). */
export function extractArzinjaMarkets(payload: unknown): Record<string, unknown>[] {
  if (Array.isArray(payload)) {
    if (payload.some(item => !object(item))) throw new Error("Arzinja page contains a malformed market wrapper");
    return payload as Record<string, unknown>[];
  }
  const root = object(payload);
  if (root?.success !== true || !Array.isArray(root.result) || root.result.some(item => !object(item))) {
    throw new Error("Arzinja response does not contain a successful result[] market list");
  }
  return root.result as Record<string, unknown>[];
}

/** Parse the one-key market object returned by Arzinja's official P2P market list. */
export function parseArzinjaMarket(value: unknown): ArzinjaMarket | null {
  const wrapper = object(value);
  if (!wrapper) return null;
  const keys = Object.keys(wrapper);
  if (keys.length !== 1) return null;
  const key = keys[0].trim().toUpperCase();
  const row = object(wrapper[keys[0]]);
  if (!row) return null;
  const pair = typeof row.pair === "string" ? row.pair.trim().toUpperCase() : "";
  const base = clean(row.baseAsset);
  const quote = clean(row.quoteAsset);
  if (!/^[A-Z0-9_-]{2,40}$/.test(pair) || pair !== key || !base || !quote || base === quote) return null;
  // The current SQL matcher normalizes Latin names; retain Persian faBaseAsset in source_payload.
  const rawName = row.enBaseAsset;
  const rawSlug = row.baseAssetSlug;
  const assetSlug = typeof rawSlug === "string" && /^[a-z0-9][a-z0-9-]{0,119}$/.test(rawSlug.trim()) ? rawSlug.trim() : null;
  const assetName = typeof rawName === "string" && rawName.trim().length > 0 ? rawName.trim().slice(0, 120) : null;
  return {
    market_symbol: pair,
    base_symbol: base,
    quote_symbol: quote,
    asset_name: assetName,
    asset_slug: assetSlug,
    // Official P2P market sample exposes numeric buyStatus/sellStatus/exchangeStatus.
    // Require all three affirmative; do not confuse OTC/convert availability with P2P.
    is_active: row.buyStatus === 1 && row.sellStatus === 1 && row.exchangeStatus === 1,
  };
}

type ArzinjaPage = {
  rows: Record<string, unknown>[];
  currentPage: number;
  perPage: number;
  total: number;
  totalPages: number;
};

function parsePage(payload: unknown, requestedPage: number, requestedPerPage: number): ArzinjaPage {
  const root = object(payload);
  const pagination = object(root?.pagination);
  if (root?.success !== true || !Array.isArray(root.result) || !pagination ||
      !Number.isSafeInteger(pagination.current_page) || !Number.isSafeInteger(pagination.per_page) ||
      !Number.isSafeInteger(pagination.total) || !Number.isSafeInteger(pagination.count) ||
      !Number.isSafeInteger(pagination.total_pages)) {
    throw new Error(`Arzinja page ${requestedPage} response does not match the documented market-list schema`);
  }
  const currentPage = pagination.current_page as number;
  const perPage = pagination.per_page as number;
  const total = pagination.total as number;
  const count = pagination.count as number;
  const totalPages = pagination.total_pages as number;
  if (currentPage !== requestedPage || perPage !== requestedPerPage || total < 0 ||
      count !== root.result.length || count > perPage ||
      totalPages !== (total === 0 ? 0 : Math.ceil(total / perPage))) {
    throw new Error(`Arzinja page ${requestedPage} has inconsistent pagination metadata`);
  }
  return {
    rows: root.result.filter((x): x is Record<string, unknown> => !!x && typeof x === "object" && !Array.isArray(x)),
    currentPage, perPage, total, totalPages,
  };
}

/** Fetch all pages of the official P2P market list; never return a partial catalog. */
export async function fetchAllArzinjaMarkets({
  url,
  timeoutMs = 12000,
  perPage = 100,
  maxPages = 1000,
  fetcher = fetch,
}: {
  url: string;
  timeoutMs?: number;
  perPage?: number;
  maxPages?: number;
  fetcher?: typeof fetch;
}): Promise<Record<string, unknown>[]> {
  if (!Number.isSafeInteger(perPage) || perPage < 1 || perPage > 100) throw new Error("Arzinja per_page must be 1..100");
  const all: Record<string, unknown>[] = [];
  const signatures = new Set<string>();
  let expectedTotal: number | null = null;
  let expectedPages: number | null = null;
  for (let page = 1; page <= maxPages; page++) {
    const requestUrl = new URL(url);
    requestUrl.searchParams.set("provider_type", "p2p");
    requestUrl.searchParams.set("page", String(page));
    requestUrl.searchParams.set("per_page", String(perPage));
    const response = await fetcher(requestUrl.toString(), {
      headers: { accept: "application/json", "user-agent": "DigiArz-market-catalog/1.0" },
      signal: AbortSignal.timeout(timeoutMs),
    });
    if (!response.ok) throw new Error(`Arzinja HTTP ${response.status} at page ${page}`);
    let payload: unknown;
    try { payload = await response.json(); } catch { throw new Error(`Arzinja invalid JSON at page ${page}`); }
    const parsed = parsePage(payload, page, perPage);
    if (expectedTotal === null) { expectedTotal = parsed.total; expectedPages = parsed.totalPages; }
    if (parsed.total !== expectedTotal || parsed.totalPages !== expectedPages) {
      throw new Error("Arzinja pagination metadata changed during catalog fetch");
    }
    const signature = JSON.stringify(parsed.rows);
    if (parsed.rows.length > 0 && signatures.has(signature)) throw new Error(`Arzinja repeated page ${page}`);
    signatures.add(signature);
    all.push(...parsed.rows);
    if (page === parsed.totalPages) {
      if (all.length !== parsed.total) throw new Error(`Arzinja catalog incomplete: expected ${parsed.total}, received ${all.length}`);
      return all;
    }
    if (parsed.totalPages === 0) return [];
    if (parsed.rows.length === 0) throw new Error(`Arzinja unexpectedly empty page ${page}`);
  }
  throw new Error(`Arzinja exceeded maximum page count ${maxPages}`);
}
