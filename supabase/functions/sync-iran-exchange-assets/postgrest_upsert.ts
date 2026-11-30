export type ExchangeObservation = {
  exchange: string;
  market_symbol: string;
  base_symbol: string;
  quote_symbol: string | null;
  asset_name: string | null;
  source_url: string;
  source_payload: Record<string, unknown>;
  is_active: boolean;
};

export type FetchLike = (input: string | URL | Request, init?: RequestInit) => Promise<Response>;

/**
 * Persist one provider's staged observations using the same PostgREST
 * conflict target as the Edge Function. Writes are intentionally one provider
 * at a time; callers must not fan these requests out concurrently.
 */
export async function upsertExchangeObservations(args: {
  supabaseUrl: string;
  serviceKey: string;
  rows: readonly ExchangeObservation[];
  fetcher?: FetchLike;
  now?: () => Date;
}): Promise<number> {
  const { supabaseUrl, serviceKey, rows } = args;
  if (!rows.length) return 0;
  if (!/^https:\/\//.test(supabaseUrl)) throw new TypeError("SUPABASE_URL must use HTTPS");
  if (!serviceKey.trim()) throw new TypeError("serviceKey is required");

  const fetcher = args.fetcher ?? fetch;
  const timestamp = (args.now ?? (() => new Date()))().toISOString();
  const response = await fetcher(
    `${supabaseUrl.replace(/\/$/, "")}/rest/v1/exchange_asset_observations?on_conflict=exchange,market_symbol`,
    {
      method: "POST",
      headers: {
        apikey: serviceKey,
        Authorization: `Bearer ${serviceKey}`,
        "Content-Type": "application/json",
        Prefer: "resolution=merge-duplicates,return=minimal",
      },
      body: JSON.stringify(rows.map(row => ({ ...row, last_seen_at: timestamp }))),
    },
  );
  if (!response.ok) {
    throw new Error(`Database write failed: ${response.status} ${(await response.text()).slice(0, 180)}`);
  }
  return rows.length;
}
