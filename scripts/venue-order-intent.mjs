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


/**
 * Bind a simulated fill report to the exact immutable review plan.
 * This is evidence construction only: it cannot submit, settle, or persist an order.
 */
export function buildOfflineVenueFillEvidence({ plan, executionResult } = {}) {
  if (!isRecord(plan) || !isRecord(executionResult) ||
      plan.planStatus !== "review_only" || plan.dispatchable !== false ||
      plan.submissionEnabled !== false || !isRecord(plan.intent) ||
      !isRecord(plan.venue) || !isRecord(plan.snapshotEvidence)) {
    return { status: "blocked", reason: "review_only_plan_and_execution_result_required", evidence: null };
  }
  const provenance = plan.snapshotEvidence;
  const rules = plan.marketSnapshot?.rules;
  if (!isRecord(rules)) {
    return { status: "blocked", reason: "fill_rule_evidence_missing", evidence: null };
  }
  let quantityStep, priceStep;
  try {
    quantityStep = decimal(rules.quantityStep, "quantity_step").units;
    priceStep = decimal(rules.priceStep, "price_step").units;
    if (quantityStep <= 0n || priceStep <= 0n) throw new TypeError("non_positive_step");
  } catch {
    return { status: "blocked", reason: "fill_rule_evidence_invalid", evidence: null };
  }
  if (provenance.hashAlgorithm !== "sha256" ||
      typeof provenance.snapshotPayloadHash !== "string" ||
      !/^[a-f0-9]{64}$/.test(provenance.snapshotPayloadHash)) {
    return { status: "blocked", reason: "snapshot_fingerprint_invalid", evidence: null };
  }
  if (!["filled", "partial"].includes(executionResult.status) ||
      executionResult.provider !== plan.venue.provider ||
      executionResult.venue_symbol !== plan.venue.symbol ||
      executionResult.provider_timestamp !== provenance.providerEventTimestamp ||
      executionResult.side !== plan.intent.side ||
      executionResult.requested_base_quantity !== plan.intent.quantity ||
      (!executionResult.order_book_id && !executionResult.snapshot_hash) ||
      !Array.isArray(executionResult.fills) || executionResult.fills.length === 0) {
    return { status: "blocked", reason: "execution_result_does_not_match_review_plan", evidence: null };
  }
  let filledBase = 0n, quoteTotal = 0n;
  const fills = [];
  try {
    for (const fill of executionResult.fills) {
      const price = decimal(fill.price, "fill_price").units;
      const base = decimal(fill.base_quantity, "fill_base_quantity").units;
      const quote = decimal(fill.quote_quantity, "fill_quote_quantity").units;
      if (price <= 0n || base <= 0n || quote <= 0n ||
          price % priceStep !== 0n || base % quantityStep !== 0n) {
        return { status: "blocked", reason: "fill_level_rule_increment_invalid", evidence: null };
      }
      const quoteProduct = price * base;
      // Reject sub-atomic quote values instead of silently truncating them.
      if (quoteProduct % (10n ** 18n) !== 0n || quoteProduct / (10n ** 18n) !== quote) {
        return { status: "blocked", reason: "fill_level_arithmetic_invalid", evidence: null };
      }
      filledBase += base;
      quoteTotal += quote;
      fills.push({
        fillIndex: fills.length,
        providerEventTimestamp: provenance.providerEventTimestamp,
        providerSnapshotId: executionResult.order_book_id ?? null,
        providerSnapshotHash: executionResult.snapshot_hash ?? null,
        price: fill.price, baseQuantity: fill.base_quantity, quoteQuantity: fill.quote_quantity
      });
    }
    const requestedBase = decimal(executionResult.requested_base_quantity, "requested_base_quantity").units;
    const reportedFilled = decimal(executionResult.filled_base_quantity, "filled_base_quantity").units;
    const remainingBase = decimal(executionResult.remaining_base_quantity, "remaining_base_quantity").units;
    const feeBps = decimal(plan.executionGate?.quoteFeeBps, "planned_quote_fee_bps").units;
    const reportedFee = decimal(executionResult.fee_quote, "fee_quote").units;
    const expectedFee = quoteTotal * feeBps / (10_000n * (10n ** 18n));
    if (reportedFilled !== filledBase || requestedBase !== filledBase + remainingBase ||
        (executionResult.status === "filled" && remainingBase !== 0n) ||
        (executionResult.status === "partial" && remainingBase <= 0n) ||
        decimal(executionResult.quote_quantity, "quote_quantity").units !== quoteTotal ||
        reportedFee < 0n || reportedFee !== expectedFee) {
      return { status: "blocked", reason: "fill_totals_do_not_reconcile", evidence: null };
    }
  } catch {
    return { status: "blocked", reason: "fill_evidence_decimal_invalid", evidence: null };
  }
  const evidencePayload = {
    evidenceVersion: "1",
    evidenceStatus: "offline_simulation_only",
    intentId: plan.intent.intentId,
    idempotencyKey: plan.intent.idempotencyKey,
    canonicalPairId: plan.intent.canonicalPairId,
    side: plan.intent.side,
    venue: { provider: plan.venue.provider, symbol: plan.venue.symbol },
    snapshot: {
      hashAlgorithm: provenance.hashAlgorithm,
      snapshotPayloadHash: provenance.snapshotPayloadHash,
      providerEventTimestamp: provenance.providerEventTimestamp,
      observedAt: provenance.observedAt,
      providerSnapshotId: executionResult.order_book_id ?? null,
      providerSnapshotHash: executionResult.snapshot_hash ?? null
    },
    appliedRules: plan.marketSnapshot.rules,
    execution: {
      status: executionResult.status,
      requestedBaseQuantity: executionResult.requested_base_quantity,
      filledBaseQuantity: executionResult.filled_base_quantity,
      remainingBaseQuantity: executionResult.remaining_base_quantity,
      quoteQuantity: executionResult.quote_quantity,
      feeQuote: executionResult.fee_quote,
      fills
    },
    dispatchable: false,
    submissionEnabled: false
  };
  const evidenceHash = createHash("sha256")
    .update(JSON.stringify(evidencePayload), "utf8").digest("hex");
  return {
    status: "ready_for_offline_audit",
    dispatchable: false,
    submissionEnabled: false,
    evidence: deepFreeze({ ...evidencePayload, evidenceHashAlgorithm: "sha256", evidenceHash })
  };
}
