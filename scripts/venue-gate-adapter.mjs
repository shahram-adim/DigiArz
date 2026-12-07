/**
 * Explicit bridge from assessExecutionGate output to venue-order-intent input.
 * Offline-only; never authorizes or submits an order.
 */
export function adaptExecutionGateResult({ gateResult, selectedCandidate, intent } = {}) {
  if (!gateResult || !selectedCandidate || !intent) return { pass:false, reason:"missing-adapter-input" };
  if (gateResult.status !== "pass") return { pass:false, reason:"execution-gate-not-passed" };
  if (selectedCandidate.execution_gate_pass !== true ||
      selectedCandidate.provider == null || selectedCandidate.venue_symbol == null) {
    return { pass:false, reason:"candidate-not-qualified" };
  }
  if (!["buy","sell"].includes(intent.side) ||
      typeof intent.quantity !== "string" ||
      gateResult.side !== intent.side ||
      gateResult.sizeBase !== intent.quantity) {
    return { pass:false, reason:"gate-intent-mismatch" };
  }
  for (const key of ["vwap","quoteAmount","spreadBps","slippageBps"]) {
    if (typeof gateResult[key] !== "string" ||
        !/^(?:0|[1-9]\\d*)(?:\\.\\d{1,18})?$/.test(gateResult[key])) {
      return { pass:false, reason:"invalid-gate-metric:"+key };
    }
  }
  return {
    pass:true,
    provider:selectedCandidate.provider,
    symbol:selectedCandidate.venue_symbol,
    side:gateResult.side,
    quantity:gateResult.sizeBase,
    bestExecutablePrice:gateResult.vwap,
    quoteFunds:gateResult.quoteAmount,
    spreadBps:gateResult.spreadBps,
    slippageBps:gateResult.slippageBps,
    sourceStatus:gateResult.status,
    dispatchable:false,
    submissionEnabled:false
  };
}
