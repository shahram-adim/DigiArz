/**
 * Explicit bridge from assessExecutionGate output to venue-order-intent input.
 * Exact book, identity, intent, policy and selector metrics must match.
 * Offline only; this never authorizes or submits an order.
 */
function sameJson(a,b) { return JSON.stringify(a) === JSON.stringify(b); }
export function adaptExecutionGateResult({ gateResult, gateInput, selectedCandidate, intent, snapshot, policyId, gatePolicy } = {}) {
  if (!gateResult || !gateInput || !selectedCandidate || !intent || !snapshot || !gatePolicy)
    return { pass:false, reason:"missing-adapter-input" };
  if (gateResult.status !== "pass") return { pass:false, reason:"execution-gate-not-passed" };
  if (typeof policyId !== "string" || !policyId.trim() || gatePolicy.id !== policyId ||
      typeof gatePolicy.maxSpreadBps !== "string" || typeof gatePolicy.maxSlippageBps !== "string" ||
      typeof gatePolicy.quoteFeeBps !== "string" || gatePolicy.quoteFeeAsset !== "quote")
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
      gateInput.sizeBase !== intent.quantity || gateResult.side !== intent.side ||
      gateResult.sizeBase !== intent.quantity)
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
  if (gateResult.quoteFeeAsset !== "quote" || gateResult.quoteFeeBps !== gatePolicy.quoteFeeBps ||
      typeof gateResult.quoteFeeAmount !== "string" ||
      typeof gateResult.netQuoteAmount !== "string" ||
      !/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(gateResult.quoteFeeAmount) ||
      !/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(gateResult.netQuoteAmount))
    return { pass:false, reason:"quote-fee-result-missing-or-policy-mismatch" };
  if (selectedCandidate.spread_bps !== gateResult.spreadBps ||
      selectedCandidate.slippage_bps !== gateResult.slippageBps)
    return { pass:false, reason:"selector-gate-metrics-mismatch" };
  return {
    pass:true, policyId:policyId.trim(),
    policyLimits:{maxSpreadBps:gatePolicy.maxSpreadBps,maxSlippageBps:gatePolicy.maxSlippageBps,quoteFeeBps:gatePolicy.quoteFeeBps,quoteFeeAsset:"quote"},
    provider, symbol, eventTimestamp:snapshot.eventTimestamp, side:gateResult.side, quantity:gateResult.sizeBase,
    bestExecutablePrice:gateResult.vwap, quoteFunds:gateResult.quoteAmount,
    quoteFeeAsset:"quote", quoteFeeBps:gateResult.quoteFeeBps,
    quoteFeeAmount:gateResult.quoteFeeAmount, netQuoteAmount:gateResult.netQuoteAmount,
    spreadBps:gateResult.spreadBps, slippageBps:gateResult.slippageBps,
    dispatchable:false, submissionEnabled:false
  };
}
