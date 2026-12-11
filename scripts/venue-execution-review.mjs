/**
 * End-to-end offline review pipeline: Stage D -> Stage E -> Stage B.
 * The exact explicit policy object and policyId are carried through one call.
 * No dispatch, network, database, or production integration.
 */
import { assessExecutionGate } from "./size-specific-execution-gate.mjs";
import { adaptExecutionGateResult } from "./venue-gate-adapter.mjs";
import { buildVenueExecutionPlan } from "./venue-order-intent.mjs";

export function buildOfflineVenueExecutionReview({ gateInput, gatePolicy, policyId, selectedCandidate, intent, snapshot, observedAt } = {}) {
  if (!gateInput || !gatePolicy || !selectedCandidate || !intent || !snapshot)
    return { status:"blocked", reason:"missing-review-input", dispatchable:false, submissionEnabled:false, plan:null };
  if (typeof policyId !== "string" || !policyId.trim() || gatePolicy.id !== policyId)
    return { status:"blocked", reason:"policy-id-required", dispatchable:false, submissionEnabled:false, plan:null };
  const eventMs = Date.parse(snapshot.eventTimestamp);
  const observedMs = Date.parse(observedAt);
  if (!Number.isFinite(eventMs) || !Number.isFinite(observedMs) || observedMs < eventMs ||
      observedMs - eventMs !== gateInput.timestampAgeMs)
    return { status:"blocked", reason:"snapshot-timestamp-age-mismatch", dispatchable:false, submissionEnabled:false, plan:null };
  if (JSON.stringify(gateInput.bids) !== JSON.stringify(snapshot.book?.bids) ||
      JSON.stringify(gateInput.asks) !== JSON.stringify(snapshot.book?.asks))
    return { status:"blocked", reason:"gate-snapshot-depth-mismatch", dispatchable:false, submissionEnabled:false, plan:null };
  const evaluated = assessExecutionGate(gateInput, gatePolicy);
  if (evaluated.status !== "pass")
    return { status:"blocked", reason:"execution-gate:"+evaluated.reason, gateResult:evaluated, dispatchable:false, submissionEnabled:false, plan:null };
  const bridged = adaptExecutionGateResult({
    gateResult:evaluated, gateInput, selectedCandidate, intent, snapshot, policyId, gatePolicy
  });
  if (bridged.pass !== true)
    return { status:"blocked", reason:"gate-adapter:"+bridged.reason, gateResult:evaluated, dispatchResult:bridged, dispatchable:false, submissionEnabled:false, plan:null };
  const reviewed = buildVenueExecutionPlan({
    intent, selectedCandidate, snapshot, gateResult:bridged, policyId,
    freshnessPolicy:{now:observedMs,maxAgeMs:60000}
  });
  if (reviewed.status !== "ready_for_review")
    return { status:"blocked", reason:"order-intent:"+reviewed.reason, gateResult:evaluated, dispatchResult:bridged, dispatchable:false, submissionEnabled:false, plan:null };
  return {
    status:"ready_for_review", reason:null, policyId:policyId.trim(),
    policyLimits:{maxSpreadBps:gatePolicy.maxSpreadBps,maxSlippageBps:gatePolicy.maxSlippageBps},
    gateResult:evaluated, dispatchResult:bridged, plan:reviewed.plan,
    dispatchable:false, submissionEnabled:false
  };
}
