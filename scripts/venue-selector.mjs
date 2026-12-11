/**
 * Pure, offline venue selector. A complete owner-supplied policy is mandatory.
 * No defaults, provider preference, network, database, credentials, or order hooks.
 * Metrics are compared as exact decimal strings via BigInt.
 */
function decimalUnits(value, label) {
  const raw = typeof value === "number" && Number.isFinite(value) ? String(value) : value;
  if (typeof raw !== "string" || !/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(raw)) throw new TypeError(label + " must be a non-negative decimal with at most 18 fractional digits");
  const [whole, fraction = ""] = raw.split(".");
  return BigInt(whole) * (10n ** 18n) + BigInt((fraction + "0".repeat(18)).slice(0, 18));
}
function compareText(a, b) {
  const left = String(a).trim().toLowerCase(), right = String(b).trim().toLowerCase();
  return left < right ? -1 : left > right ? 1 : 0;
}
function blocked(reason) { return { status: "blocked", reason, selected: null }; }
function validatePolicy(policy) {
  if (!policy || typeof policy !== "object") return "no-policy";
  if (policy.maxSpreadBps == null || policy.maxSlippageBps == null || !Array.isArray(policy.ranking) || !policy.ranking.length || !Array.isArray(policy.tieBreakers) || !policy.tieBreakers.length) return "incomplete-policy";
  try { decimalUnits(policy.maxSpreadBps, "maxSpreadBps"); decimalUnits(policy.maxSlippageBps, "maxSlippageBps"); }
  catch { return "invalid-policy-limits"; }
  const allowedRanking = new Set(["spread_bps", "slippage_bps"]);
  if (policy.ranking.some(x => !allowedRanking.has(x)) || new Set(policy.ranking).size !== policy.ranking.length) return "invalid-policy-ranking";
  const allowedTieFields = new Set(["provider", "venue_symbol"]);
  if (policy.tieBreakers.some(x => !x || !allowedTieFields.has(x.field) || !["asc", "desc"].includes(x.direction)) || new Set(policy.tieBreakers.map(x => x.field)).size !== policy.tieBreakers.length) return "invalid-policy-tie-breakers";
  return null;
}
/**
 * Candidate: provider, venue_symbol, preflight_pass, execution_gate_pass,
 * active_market, identity_valid, fresh, sufficient_depth, spread_bps, slippage_bps.
 * Policy: maxSpreadBps, maxSlippageBps, ranking, tieBreakers.
 */
export function selectVenue(candidates, policy) {
  const policyError = validatePolicy(policy);
  if (policyError) return blocked(policyError);
  if (!Array.isArray(candidates)) return blocked("invalid-candidates");
  const maxSpread = decimalUnits(policy.maxSpreadBps, "maxSpreadBps");
  const maxSlippage = decimalUnits(policy.maxSlippageBps, "maxSlippageBps");
  const eligible = [];
  for (const candidate of candidates) {
    if (!candidate || candidate.preflight_pass !== true || candidate.execution_gate_pass !== true || candidate.active_market !== true || candidate.identity_valid !== true || candidate.fresh !== true || candidate.sufficient_depth !== true) continue;
    if (typeof candidate.provider !== "string" || !candidate.provider.trim() || typeof candidate.venue_symbol !== "string" || !candidate.venue_symbol.trim()) continue;
    try {
      const spread = decimalUnits(candidate.spread_bps, "spread_bps");
      const slippage = decimalUnits(candidate.slippage_bps, "slippage_bps");
      if (spread <= maxSpread && slippage <= maxSlippage) eligible.push({ candidate, spread, slippage });
    } catch { /* malformed candidate metrics are ineligible */ }
  }
  if (!eligible.length) return blocked("no-eligible-candidate");
  const compare = (a, b) => {
    for (const key of policy.ranking) {
      const av = key === "spread_bps" ? a.spread : a.slippage;
      const bv = key === "spread_bps" ? b.spread : b.slippage;
      if (av !== bv) return av < bv ? -1 : 1;
    }
    for (const rule of policy.tieBreakers) {
      const result = compareText(a.candidate[rule.field], b.candidate[rule.field]);
      if (result) return rule.direction === "asc" ? result : -result;
    }
    return 0;
  };
  eligible.sort(compare);
  if (eligible.length > 1 && compare(eligible[0], eligible[1]) === 0) return blocked("unresolved-tie");
  return { status: "selected", reason: null, selected: eligible[0].candidate };
}
