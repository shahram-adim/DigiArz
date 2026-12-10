import { createHash } from "node:crypto";

/**
 * Offline-only immutable order-intent adapter.
 * Produces a review artifact, never an executable/submittable order.
 * No network, provider client, credentials, database, Supabase, or order-engine imports.
 */
function blocked(reason) {
  return { status: "blocked", reason, dispatchable: false, submissionEnabled: false, plan: null };
}
function isRecord(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}
function decimal(value, label) {
  if (typeof value !== "string" || !/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(value)) {
    throw new TypeError(label + "_must_be_a_plain_decimal_string");
  }
  const [whole, fraction = ""] = value.split(".");
  return { units: BigInt(whole) * (10n ** 18n) + BigInt((fraction + "0".repeat(18)).slice(0, 18)), value };
}
function deepFreeze(value) {
  if (value && typeof value === "object" && !Object.isFrozen(value)) {
    Object.freeze(value);
    for (const child of Object.values(value)) deepFreeze(child);
  }
  return value;
}
function jsonCopy(value) {
  const encoded = JSON.stringify(value);
  if (encoded === undefined) throw new TypeError("non_json_data");
  return JSON.parse(encoded);
}

/**
 * intent: {
 *   intentId, idempotencyKey, canonicalPairId, baseAssetId, quoteAssetId,
 *   side: "buy"|"sell", orderType: "market", quantity: decimal string
 * }
 * selectedCandidate: successful output row from the policy-injected selector.
 * snapshot: adapted preflight snapshot {provider,symbol,active,eventTimestamp,rules,book}.
 * gateResult: successful size-specific evaluateVenueExecutionGate result.
 * policyId: explicit identifier/version for the policy fixture supplied to this offline review.
 */
export function buildVenueExecutionPlan({ intent, selectedCandidate, snapshot, gateResult, policyId, freshnessPolicy } = {}) {
  if (!isRecord(intent) || !isRecord(selectedCandidate) || !isRecord(snapshot) || !isRecord(gateResult)) {
    return blocked("missing_or_invalid_inputs");
  }
  if (typeof policyId !== "string" || !policyId.trim()) return blocked("policy_id_required");
  if (!isRecord(freshnessPolicy) || !Number.isSafeInteger(freshnessPolicy.now) ||
      !Number.isSafeInteger(freshnessPolicy.maxAgeMs) || freshnessPolicy.maxAgeMs < 0) {
    return blocked("explicit_snapshot_freshness_policy_required");
  }
  if (typeof intent.intentId !== "string" || !intent.intentId.trim() ||
      typeof intent.idempotencyKey !== "string" || !intent.idempotencyKey.trim()) return blocked("intent_or_idempotency_identity_missing");
  if (typeof intent.canonicalPairId !== "string" || !intent.canonicalPairId.trim() ||
      typeof intent.baseAssetId !== "string" || !intent.baseAssetId.trim() ||
      typeof intent.quoteAssetId !== "string" || !intent.quoteAssetId.trim() ||
      intent.baseAssetId === intent.quoteAssetId) return blocked("canonical_pair_identity_invalid");
  if (intent.side !== "buy" && intent.side !== "sell") return blocked("unsupported_order_side");
  if (intent.orderType !== "market") return blocked("unsupported_order_type");
  let quantity;
  try { quantity = decimal(intent.quantity, "quantity"); }
  catch { return blocked("invalid_intent_quantity"); }
  if (quantity.units <= 0n) return blocked("intent_quantity_must_be_positive");

  if (selectedCandidate.preflight_pass !== true || selectedCandidate.execution_gate_pass !== true ||
      selectedCandidate.active_market !== true || selectedCandidate.identity_valid !== true ||
      selectedCandidate.fresh !== true || selectedCandidate.sufficient_depth !== true) {
    return blocked("venue_candidate_not_fully_qualified");
  }
  const provider = selectedCandidate.provider;
  const symbol = selectedCandidate.venue_symbol;
  if (typeof provider !== "string" || !provider.trim() || typeof symbol !== "string" || !symbol.trim()) {
    return blocked("selected_venue_identity_missing");
  }
  if (snapshot.provider !== provider || snapshot.symbol !== symbol ||
      snapshot.active !== true || !snapshot.book || snapshot.book.provider !== provider ||
      snapshot.book.symbol !== symbol) return blocked("snapshot_venue_identity_or_status_mismatch");
  if (snapshot.rules?.known !== true || !snapshot.rules.quantityStep || !snapshot.rules.priceStep ||
      !Array.isArray(snapshot.book.bids) || !snapshot.book.bids.length ||
      !Array.isArray(snapshot.book.asks) || !snapshot.book.asks.length) return blocked("snapshot_rules_or_depth_incomplete");
  const eventMs = Date.parse(snapshot.eventTimestamp);
  if (!Number.isFinite(eventMs)) return blocked("snapshot_timestamp_invalid");
  if (eventMs > freshnessPolicy.now || freshnessPolicy.now - eventMs > freshnessPolicy.maxAgeMs) {
    return blocked("snapshot_timestamp_future_or_stale");
  }
  if (gateResult.pass !== true) return blocked("size_specific_execution_gate_not_passed");
  if (gateResult.provider !== provider || gateResult.symbol !== symbol ||
      gateResult.eventTimestamp !== snapshot.eventTimestamp ||
      selectedCandidate.event_timestamp !== snapshot.eventTimestamp ||
      gateResult.side !== intent.side || gateResult.quantity !== intent.quantity) {
    return blocked("execution_gate_intent_or_venue_mismatch");
  }
  if (gateResult.quoteFeeAsset !== "quote" ||
      typeof gateResult.quoteFeeBps !== "string" ||
      typeof gateResult.quoteFeeAmount !== "string" ||
      typeof gateResult.netQuoteAmount !== "string") {
    return blocked("quote_fee_evidence_missing_or_unsupported");
  }
  for (const [field, label] of [
    [gateResult.quoteFeeBps, "quote_fee_bps"],
    [gateResult.quoteFeeAmount, "quote_fee_amount"],
    [gateResult.netQuoteAmount, "net_quote_amount"],
    [gateResult.bestExecutablePrice, "best_executable_price"],
    [gateResult.quoteFunds, "quote_funds"],
    [gateResult.spreadBps, "spread_bps"],
    [gateResult.slippageBps, "slippage_bps"],
  ]) {
    try {
      if (typeof field === "number") {
        if (!Number.isFinite(field) || field < 0) return blocked(label + "_invalid");
        decimal(String(field), label);
      } else decimal(field, label);
    } catch { return blocked(label + "_invalid"); }
  }
  let frozenSnapshot, frozenCandidate;
  try {
    frozenSnapshot = jsonCopy(snapshot);
    frozenCandidate = jsonCopy(selectedCandidate);
  } catch { return blocked("snapshot_or_candidate_not_json_serializable"); }

  const snapshotJson = JSON.stringify(frozenSnapshot);
  const snapshotHash = createHash("sha256").update(snapshotJson, "utf8").digest("hex");
  const plan = deepFreeze({
    planVersion: "1",
    planStatus: "review_only",
    dispatchable: false,
    submissionEnabled: false,
    policyId: policyId.trim(),
    intent: {
      intentId: intent.intentId.trim(),
      idempotencyKey: intent.idempotencyKey.trim(),
      canonicalPairId: intent.canonicalPairId.trim(),
      baseAssetId: intent.baseAssetId.trim(),
      quoteAssetId: intent.quoteAssetId.trim(),
      side: intent.side,
      orderType: "market",
      quantity: quantity.value,
    },
    venue: { provider, symbol },
    marketSnapshot: frozenSnapshot,
    snapshotEvidence: {
      hashAlgorithm: "sha256",
      snapshotPayloadHash: snapshotHash,
      providerEventTimestamp: snapshot.eventTimestamp,
      observedAt: new Date(freshnessPolicy.now).toISOString(),
      maxAgeMs: freshnessPolicy.maxAgeMs
    },
    selectedCandidate: frozenCandidate,
    executionGate: {
      passed: true,
      side: gateResult.side,
      quantity: gateResult.quantity,
      bestExecutablePrice: typeof gateResult.bestExecutablePrice === "number" ? String(gateResult.bestExecutablePrice) : gateResult.bestExecutablePrice,
      quoteFunds: typeof gateResult.quoteFunds === "number" ? String(gateResult.quoteFunds) : gateResult.quoteFunds,
      quoteFeeAsset: gateResult.quoteFeeAsset,
      quoteFeeBps: gateResult.quoteFeeBps,
      quoteFeeAmount: gateResult.quoteFeeAmount,
      netQuoteAmount: gateResult.netQuoteAmount,
      spreadBps: typeof gateResult.spreadBps === "number" ? String(gateResult.spreadBps) : gateResult.spreadBps,
      slippageBps: typeof gateResult.slippageBps === "number" ? String(gateResult.slippageBps) : gateResult.slippageBps,
    },
    createdFrom: "offline_preflight_and_execution_gate",
  });
  return { status: "ready_for_review", reason: null, dispatchable: false, submissionEnabled: false, plan };
}
