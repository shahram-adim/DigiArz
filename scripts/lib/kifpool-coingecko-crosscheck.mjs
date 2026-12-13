export function buildCrosscheckReport(candidates, coinList, generatedAt = new Date().toISOString()) {
  if (!Array.isArray(candidates) || !Array.isArray(coinList)) throw new TypeError('Expected candidate and CoinGecko arrays');
  const byId = new Map();
  for (const coin of coinList) {
    if (!coin || typeof coin.id !== 'string' || byId.has(coin.id)) continue;
    byId.set(coin.id, coin);
  }
  const results = candidates.map((candidate, candidate_index) => {
    const id = typeof candidate.coingecko_id === 'string' ? candidate.coingecko_id.trim() : '';
    const coin = id ? byId.get(id) : null;
    const platforms = coin?.platforms && typeof coin.platforms === 'object'
      ? Object.entries(coin.platforms)
          .filter(([platform, address]) => typeof platform === 'string' && platform && typeof address === 'string' && address.trim())
          .map(([platform_id, contract_or_mint]) => ({ platform_id, contract_or_mint: contract_or_mint.trim() }))
          .sort((a, b) => a.platform_id.localeCompare(b.platform_id))
      : [];
    const review_flags = [];
    if (!id) review_flags.push('missing_coingecko_id');
    if (id && !coin) review_flags.push('coingecko_id_not_found');
    if (coin && String(coin.symbol ?? '').toUpperCase() !== String(candidate.base_symbol ?? '').trim().toUpperCase()) review_flags.push('symbol_mismatch_do_not_auto_match');
    if (platforms.length === 0) review_flags.push('no_secondary_contract_data');
    if (platforms.length > 1) review_flags.push('multiple_deployments_official_selection_required');
    return {
      candidate_index,
      base_symbol: String(candidate.base_symbol ?? '').trim().toUpperCase(),
      coingecko_id: id || null,
      coingecko_match: Boolean(coin),
      coingecko_name: coin?.name ?? null,
      coingecko_symbol: coin?.symbol?.toUpperCase?.() ?? null,
      symbol_match: Boolean(coin && String(coin.symbol ?? '').toUpperCase() === String(candidate.base_symbol ?? '').trim().toUpperCase()),
      secondary_platform_contracts: platforms,
      review_flags,
      identity_status: platforms.length ? 'secondary_crosscheck_only_official_review_required' : coin ? 'no_platform_contract_in_secondary_source' : 'coingecko_id_not_found',
      activation_status: 'not_eligible_pending_official_source_verification',
    };
  });
  const pending = results.filter(row => row.identity_status !== 'not_applicable');
  return {
    generated_at: generatedAt,
    source: 'CoinGecko public coins/list?include_platform=true',
    source_url: 'https://api.coingecko.com/api/v3/coins/list?include_platform=true',
    source_role: 'secondary_cross-check only; not official project or issuer evidence',
    total_candidates: candidates.length,
    candidates_with_coingecko_id: candidates.filter(row => typeof row.coingecko_id === 'string' && row.coingecko_id.trim()).length,
    matched_by_id: results.filter(row => row.coingecko_match).length,
    symbol_mismatches: results.filter(row => row.coingecko_match && !row.symbol_match).length,
    with_platform_contracts: results.filter(row => row.secondary_platform_contracts.length > 0).length,
    with_multiple_platforms: results.filter(row => row.secondary_platform_contracts.length > 1).length,
    platform_contract_entries: results.reduce((sum, row) => sum + row.secondary_platform_contracts.length, 0),
    without_platform_contracts: results.filter(row => row.secondary_platform_contracts.length === 0).length,
    policy: 'CoinGecko platform identifiers and contract values are secondary evidence only. Never select one deployment by ticker, never merge deployments, and never approve or activate a trading pair from this report. Each non-empty candidate still requires official source URL and verification date.',
    candidates: results,
  };
}
