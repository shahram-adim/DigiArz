/**
 * Offline-only venue execution simulator.
 * Consumes captured public order-book fixtures; never connects to providers,
 * Supabase, credentials, the live order engine, or production.
 * All arithmetic uses fixed-scale BigInt (18 decimal places), never Number.
 */
const SCALE = 10n ** 18n;
const SCALE_DIGITS = 18;

export function decimal(value) {
  const raw = String(value);
  if (!/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(raw)) throw new TypeError(`invalid decimal: ${raw}`);
  const [whole, fraction = ""] = raw.split(".");
  return BigInt(whole) * SCALE + BigInt((fraction + "0".repeat(SCALE_DIGITS)).slice(0, SCALE_DIGITS));
}
export function formatDecimal(value) {
  const negative = value < 0n;
  const abs = negative ? -value : value;
  const whole = abs / SCALE;
  const fraction = (abs % SCALE).toString().padStart(SCALE_DIGITS, "0").replace(/0+$/, "");
  return (negative ? "-" : "") + whole.toString() + (fraction ? "." + fraction : "");
}
const add = (a,b) => a+b;
const sub = (a,b) => a-b;
const mul = (a,b) => a*b/SCALE;
const div = (a,b) => { if (b===0n) throw new RangeError("division by zero"); return a*SCALE/b; };
const min = (a,b) => a < b ? a : b;
const floorStep = (value, step) => value / step * step;
const sum = values => values.reduce(add,0n);

/** Convert a quote-notional target into a venue-valid base quantity, floored to its step. */
export function sizeForQuoteTarget({ quoteTarget, referencePrice, rules }) {
  const target=decimal(quoteTarget), price=decimal(referencePrice), step=decimal(rules.quantity_step);
  if (target<=0n || price<=0n || step<=0n) throw new Error("invalid_quote_target_parameters");
  const requested=floorStep(div(target,price),step);
  if (requested<=0n) throw new Error("quote_target_below_one_quantity_step");
  if (rules.min_base_amount && requested<decimal(rules.min_base_amount)) throw new Error("below_min_base_amount");
  if (rules.max_base_amount && requested>decimal(rules.max_base_amount)) throw new Error("above_max_base_amount");
  const estimatedQuote=mul(requested,price);
  if (rules.min_quote_amount && estimatedQuote<decimal(rules.min_quote_amount)) throw new Error("below_min_quote_amount");
  if (rules.max_quote_amount && estimatedQuote>decimal(rules.max_quote_amount)) throw new Error("above_max_quote_amount");
  return { requested_base_quantity:formatDecimal(requested), estimated_quote_quantity:formatDecimal(estimatedQuote), reference_price:formatDecimal(price), quantity_step:formatDecimal(step) };
}

function assertSnapshot(snapshot, side, nowMs, maxAgeMs) {
  if (!snapshot || !snapshot.provider || !snapshot.venue_symbol) throw new Error("missing venue identity");
  if (!snapshot.order_book_id && !snapshot.snapshot_hash) throw new Error("missing snapshot identity");
  const captured = Date.parse(snapshot.provider_timestamp);
  if (!Number.isFinite(captured) || captured > nowMs || nowMs-captured > maxAgeMs) throw new Error("stale_or_invalid_provider_timestamp");
  const levels = side === "buy" ? snapshot.asks : snapshot.bids;
  if (!Array.isArray(levels) || !levels.length) throw new Error("missing_order_book_side");
  for (const [price, quantity] of levels) {
    if (decimal(price)<=0n || decimal(quantity)<=0n) throw new Error("invalid_order_book_level");
  }
}


/** Execute a buy under a hard quote-spend ceiling, respecting quantity steps. */
export function simulateQuoteBudgetBuy({ snapshot, quoteBudget, rules, feeRate="0", nowMs=Date.now(), maxAgeMs=60_000, allowPartial=false }) {
  assertSnapshot(snapshot,"buy",nowMs,maxAgeMs);
  const budget=decimal(quoteBudget), step=decimal(rules.quantity_step), fee=decimal(feeRate);
  if (budget<=0n || step<=0n || fee<0n || fee>=SCALE) throw new Error("invalid_quote_budget_parameters");
  if (rules.min_quote_amount && budget<decimal(rules.min_quote_amount)) throw new Error("below_min_quote_amount");
  let remaining=budget, filled=0n, quote=0n, budgetSatisfied=false;
  const fills=[];
  for (const [priceText,quantityText] of snapshot.asks) {
    const price=decimal(priceText), available=floorStep(decimal(quantityText),step);
    const affordable=floorStep(div(remaining,price),step);
    const take=min(available,affordable);
    if (take===0n) {
      if (remaining< mul(price,step)) { budgetSatisfied=true; break; }
      continue;
    }
    const nextFilled=add(filled,take);
    if (rules.max_base_amount && nextFilled>decimal(rules.max_base_amount)) throw new Error("above_max_base_amount");
    const levelQuote=mul(price,take);
    fills.push({price:priceText,base_quantity:formatDecimal(take),quote_quantity:formatDecimal(levelQuote)});
    filled=nextFilled; quote=add(quote,levelQuote); remaining=sub(budget,quote);
    if (remaining< mul(price,step)) { budgetSatisfied=true; break; }
  }
  if (filled===0n) throw new Error("no_executable_depth");
  const budgetFilled=budgetSatisfied || remaining===0n;
  if (!budgetFilled && !allowPartial) throw new Error("insufficient_depth");
  if (rules.min_base_amount && filled<decimal(rules.min_base_amount)) throw new Error("below_min_base_amount");
  if (rules.min_quote_amount && quote<decimal(rules.min_quote_amount)) throw new Error("below_min_quote_amount");
  if (rules.max_quote_amount && quote>decimal(rules.max_quote_amount)) throw new Error("above_max_quote_amount");
  const feeQuote=mul(quote,fee), vwap=div(quote,filled);
  return {
    status:budgetFilled?"filled":"partial", provider:snapshot.provider, venue_symbol:snapshot.venue_symbol, side:"buy",
    order_book_id:snapshot.order_book_id??null, snapshot_hash:snapshot.snapshot_hash??null,
    provider_timestamp:snapshot.provider_timestamp, quote_budget:formatDecimal(budget),
    quote_quantity:formatDecimal(quote), remaining_quote_budget:formatDecimal(remaining),
    filled_base_quantity:formatDecimal(filled), vwap:formatDecimal(vwap),
    fee_rate:formatDecimal(fee), fee_quote:formatDecimal(feeQuote), fills,
  };
}

export function simulateMarketOrder({ snapshot, side, requestedBaseQuantity, rules, feeRate="0", nowMs=Date.now(), maxAgeMs=60_000, allowPartial=false }) {
  if (!["buy","sell"].includes(side)) throw new Error("invalid_side");
  assertSnapshot(snapshot,side,nowMs,maxAgeMs);
  const requested=decimal(requestedBaseQuantity);
  const step=decimal(rules.quantity_step);
  const fee=decimal(feeRate);
  if (requested<=0n || step<=0n || fee<0n || fee>=SCALE) throw new Error("invalid_order_parameters");
  if (floorStep(requested,step)!==requested) throw new Error("quantity_not_aligned_to_step");
  if (rules.min_base_amount && requested<decimal(rules.min_base_amount)) throw new Error("below_min_base_amount");
  if (rules.max_base_amount && requested>decimal(rules.max_base_amount)) throw new Error("above_max_base_amount");

  let remaining=requested;
  const fills=[];
  const levels=side==="buy" ? snapshot.asks : snapshot.bids;
  for (const [priceText, quantityText] of levels) {
    if (remaining===0n) break;
    const price=decimal(priceText);
    const available=decimal(quantityText);
    const take=floorStep(min(remaining,available),step);
    if (take===0n) continue;
    fills.push({price:priceText,base_quantity:formatDecimal(take),quote_quantity:formatDecimal(mul(price,take))});
    remaining=sub(remaining,take);
  }
  const filled=sum(fills.map(x=>decimal(x.base_quantity)));
  const quote=sum(fills.map(x=>decimal(x.quote_quantity)));
  if (filled===0n) throw new Error("no_executable_depth");
  if (remaining>0n && !allowPartial) throw new Error("insufficient_depth");
  if (rules.min_quote_amount && quote<decimal(rules.min_quote_amount)) throw new Error("below_min_quote_amount");
  if (rules.max_quote_amount && quote>decimal(rules.max_quote_amount)) throw new Error("above_max_quote_amount");
  const feeQuote=mul(quote,fee);
  const vwap=div(quote,filled);
  return {
    status: remaining===0n ? "filled" : "partial",
    provider:snapshot.provider, venue_symbol:snapshot.venue_symbol, side,
    order_book_id:snapshot.order_book_id ?? null,
    snapshot_hash:snapshot.snapshot_hash ?? null,
    provider_timestamp:snapshot.provider_timestamp,
    requested_base_quantity:formatDecimal(requested),
    filled_base_quantity:formatDecimal(filled),
    remaining_base_quantity:formatDecimal(remaining),
    quote_quantity:formatDecimal(quote),
    vwap:formatDecimal(vwap),
    fee_rate:formatDecimal(fee),
    fee_quote:formatDecimal(feeQuote),
    fills,
  };
}

/** Stable selection: lowest spread bps, then lowest measured slippage bps, then provider/symbol. */
export function chooseVenue(candidates) {
  // A fresh metadata preflight is not an execution approval. Only accept rows
  // that have independently passed the size-specific spread/depth/slippage gate.
  const eligible=candidates.filter(x=>x?.preflight_pass===true && x?.execution_gate_pass===true
    && Number.isFinite(x.spread_bps) && Number.isFinite(x.slippage_bps));
  eligible.sort((a,b)=>a.spread_bps-b.spread_bps || a.slippage_bps-b.slippage_bps ||
    String(a.provider).localeCompare(String(b.provider)) || String(a.venue_symbol).localeCompare(String(b.venue_symbol)));
  return eligible[0] ?? null;
}
