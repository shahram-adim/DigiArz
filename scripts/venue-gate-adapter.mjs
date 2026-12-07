/**
 * Explicit bridge from assessExecutionGate output to venue-order-intent input.
 * Verifies that the exact book and market identity passed to Stage D match
 * the snapshot/candidate later consumed by Stage B. Offline only.
 */
function sameJson(a,b) { return JSON.stringify(a) === JSON.stringify(b); }
export function adaptExecutionGateResult({ gateResult, gateInput, selectedCandidate, intent, snapshot, policyId, gatePolicy } = {}) {
  if (!gateResult || !gateInput || !selectedCandidate || !intent || !snapshot || !gatePolicy)
    return { pass:false, reason:"missing-adapter-input" };
  if (gateResult.status !== "pass") return { pass:false, reason:"execution-gate-not-passed" };
  if (typeof policyId !== "string" || !policyId.trim() ||
      typeof gatePolicy.maxSpreadBps !== "string" || typeof gatePolicy.maxSlippageBps !== "string")
    return { pass:false, reason:"policy-identity-or-limits-missing" };
  const provider=selectedCandidate.provider, symbol=selectedCandidate.venue_symbol;
  if (selectedCandidate.preflight_pass !== true || selectedCandidate.execution_gate_pass !== true ||
      selectedCandidate.active_market !== true || selectedCandidate.identity_valid !== true ||
      selectedCandidate.fresh !== true || selectedCandidate.sufficient_depth !== true ||
      typeof provider !== "string" || !provider.trim() ||
      typeof symbol !== "string" || !symbol.trim())
    return { pass:false, reason:"candidate-not-qualified" };
  if (snapshot.provider !== provider || snapshot.symbol !== symbol || snapshot.active !== true ||
      snapshot.book?.provider !== provider || snapshot.book?.symbol !== symbol)
    return { pass:false, reason:"snapshot-venue-mismatch" };
  if (!sameJson(gateInput.bids, snapshot.book.bids) ||
      !sameJson(gateInput.asks, snapshot.book.asks) ||
      gateInput.active !== snapshot.active || gateInput.identityValid !== selectedCandidate.identity_valid)
    return { pass:false, reason:"gate-snapshot-mismatch" };
  if (!["buy","sell"].includes(intent.side) || typeof intent.quantity !== "string" ||
      gateResult.side !== intent.side || gateResult.sizeBase !== intent.quantity)
    return { pass:false, reason:"gate-intent-mismatch" };
  if (gateResult.timestampAgeMs !== gateInput.timestampAgeMs ||
      !Number.isSafeInteger(gateResult.timestampAgeMs) || gateResult.timestampAgeMs < 0 ||
      gateResult.timestampAgeMs > 60000)
    return { pass:false, reason:"gate-freshness-mismatch" };
  for (const key of ["vwap","quoteAmount","spreadBps","slippageBps"]) {
    if (typeof gateResult[key] !== "string" ||
        !/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(gateResult[key]))
      return { pass:false, reason:"invalid-gate-metric:"+key };
  }
  return {
    pass:true, provider, symbol, side:gateResult.side, quantity:gateResult.sizeBase,
    bestExecutablePrice:gateResult.vwap, quoteFunds:gateResult.quoteAmount,
    spreadBps:gateResult.spreadBps, slippageBps:gateResult.slippageBps,
    dispatchable:false, submissionEnabled:false
  };
}
