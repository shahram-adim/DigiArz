/**
 * Full offline selection-to-review composition: Stage D -> Stage A -> Stage E -> Stage B.
 * Each venue is gated against its own exact snapshot before it can enter the selector.
 * Explicit selector and execution policies are mandatory; no defaults or dispatch path.
 */
import { assessExecutionGate } from "./size-specific-execution-gate.mjs";
import { selectVenue } from "./venue-selector.mjs";
import { buildOfflineVenueExecutionReview } from "./venue-execution-review.mjs";

const blocked = (reason, extra = {}) => ({
  status: "blocked", reason, selected: null, reviews: [], dispatchable: false, submissionEnabled: false, ...extra
});
const sameJson = (a, b) => JSON.stringify(a) === JSON.stringify(b);

function validTimestampAge(snapshot, observedAt, gateInput) {
  const eventMs = Date.parse(snapshot?.eventTimestamp);
  const observedMs = Date.parse(observedAt);
  return Number.isFinite(eventMs) && Number.isFinite(observedMs) &&
    observedMs >= eventMs && observedMs - eventMs === gateInput?.timestampAgeMs;
}

/**
 * venues: [{candidate, gateInput, snapshot}]
 * candidate carries provider, venue_symbol, preflight_pass, active_market, identity_valid, fresh.
 * gateInput must be the exact book and size/side intended for this candidate.
 */
export function buildOfflineVenueSelectionReview({
  venues, selectorPolicy, gatePolicy, policyId, intent, observedAt
} = {}) {
  if (!Array.isArray(venues) || !venues.length || !selectorPolicy || !gatePolicy ||
      !intent || typeof policyId !== "string" || !policyId.trim())
    return blocked("missing-selection-review-input");
  if (gatePolicy.id !== policyId || selectorPolicy.id !== policyId)
    return blocked("policy-identity-mismatch");
  if (String(selectorPolicy.maxSpreadBps) !== gatePolicy.maxSpreadBps ||
      String(selectorPolicy.maxSlippageBps) !== gatePolicy.maxSlippageBps)
    return blocked("selector-execution-policy-limits-mismatch");

  const identities = new Set();
  for (const entry of venues) {
    const key = entry?.candidate?.provider + "::" + entry?.candidate?.venue_symbol;
    if (!entry?.candidate?.provider || !entry?.candidate?.venue_symbol || identities.has(key))
      return blocked("duplicate-or-missing-venue-identity");
    identities.add(key);
  }

  const eligible = [];
  const rejected = [];
  for (const entry of venues) {
    const { candidate, gateInput, snapshot } = entry || {};
    const provider = candidate?.provider;
    const symbol = candidate?.venue_symbol;
    if (!candidate || !gateInput || !snapshot ||
        typeof provider !== "string" || !provider.trim() ||
        typeof symbol !== "string" || !symbol.trim() ||
        snapshot.provider !== provider || snapshot.symbol !== symbol ||
        snapshot.book?.provider !== provider || snapshot.book?.symbol !== symbol ||
        snapshot.active !== true || candidate.active_market !== true ||
        candidate.identity_valid !== true || candidate.preflight_pass !== true ||
        !sameJson(gateInput.bids, snapshot.book.bids) ||
        !sameJson(gateInput.asks, snapshot.book.asks) ||
        gateInput.active !== snapshot.active ||
        gateInput.identityValid !== candidate.identity_valid ||
        gateInput.side !== intent.side || gateInput.sizeBase !== intent.quantity ||
        !validTimestampAge(snapshot, observedAt, gateInput)) {
      rejected.push({ provider: provider ?? null, symbol: symbol ?? null, reason: "venue-input-identity-or-time-mismatch" });
      continue;
    }
    const gateResult = assessExecutionGate(gateInput, gatePolicy);
    if (gateResult.status !== "pass") {
      rejected.push({ provider, symbol, reason: "execution-gate:" + gateResult.reason });
      continue;
    }
    eligible.push({
      candidate: {
        ...candidate,
        event_timestamp: snapshot.eventTimestamp,
        execution_gate_pass: true,
        sufficient_depth: true,
        fresh: candidate.fresh === true,
        spread_bps: gateResult.spreadBps,
        slippage_bps: gateResult.slippageBps
      },
      gateInput,
      snapshot,
      gateResult
    });
  }

  const selection = selectVenue(eligible.map(x => x.candidate), selectorPolicy);
  if (selection.status !== "selected")
    return blocked("selector:" + selection.reason, { rejected });

  const selected = eligible.find(x =>
    x.candidate.provider === selection.selected.provider &&
    x.candidate.venue_symbol === selection.selected.venue_symbol
  );
  if (!selected) return blocked("selected-envelope-not-found", { rejected });

  const review = buildOfflineVenueExecutionReview({
    gateInput: selected.gateInput,
    gatePolicy,
    policyId,
    selectedCandidate: selected.candidate,
    intent,
    snapshot: selected.snapshot,
    observedAt
  });
  if (review.status !== "ready_for_review")
    return blocked("selected-review:" + review.reason, { rejected, selection });

  return {
    status: "ready_for_review",
    reason: null,
    selected: { provider: selected.candidate.provider, venue_symbol: selected.candidate.venue_symbol },
    rejected,
    selection,
    review,
    dispatchable: false,
    submissionEnabled: false
  };
}
