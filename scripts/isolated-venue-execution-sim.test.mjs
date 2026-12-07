import test from "node:test";
import assert from "node:assert/strict";
import { decimal, formatDecimal, simulateMarketOrder, sizeForQuoteTarget, simulateQuoteBudgetBuy, chooseVenue } from "./isolated-venue-execution-sim.mjs";

const now=Date.parse("2026-12-07T10:00:30.000Z");
const selectionPolicy={maxSpreadBps:"20",maxSlippageBps:"15",ranking:["spread_bps","slippage_bps"],tieBreakers:[{field:"provider",direction:"asc"},{field:"venue_symbol",direction:"asc"}]};
const rules={quantity_step:"0.001",min_base_amount:"0.001",min_quote_amount:"1",max_base_amount:"10",max_quote_amount:"100000"};
const snap={
 provider:"Gate.io",venue_symbol:"BTC_USDT",order_book_id:12345,
 provider_timestamp:"2026-12-07T10:00:00.000Z",
 asks:[["100","0.4"],["101","1"]],bids:[["99","0.5"],["98","1"]]
};

test("fixed-scale decimal parsing preserves tiny exact values",()=>{
 assert.equal(formatDecimal(decimal("0.000000000000000001")),"0.000000000000000001");
 assert.equal(formatDecimal(decimal("12.3400")),"12.34");
});
test("buy consumes asks in price order and computes exact VWAP and fee",()=>{
 const r=simulateMarketOrder({snapshot:snap,side:"buy",requestedBaseQuantity:"0.5",rules,feeRate:"0.001",nowMs:now});
 assert.equal(r.status,"filled");
 assert.equal(r.quote_quantity,"50.1");
 assert.equal(r.vwap,"100.2");
 assert.equal(r.fee_quote,"0.0501");
 assert.deepEqual(r.fills.map(x=>x.price),["100","101"]);
});
test("sell consumes bids, not asks",()=>{
 const r=simulateMarketOrder({snapshot:snap,side:"sell",requestedBaseQuantity:"0.6",rules,nowMs:now});
 assert.equal(r.quote_quantity,"59.3");
 assert.equal(r.vwap,"98.833333333333333333");
});
test("rejects stale provider timestamp",()=>{
 assert.throws(()=>simulateMarketOrder({snapshot:{...snap,provider_timestamp:"2026-12-07T09:00:00.000Z"},side:"buy",requestedBaseQuantity:"0.1",rules,nowMs:now}),/stale_or_invalid_provider_timestamp/);
});
test("rejects quantity that violates increment",()=>{
 assert.throws(()=>simulateMarketOrder({snapshot:snap,side:"buy",requestedBaseQuantity:"0.1005",rules,nowMs:now}),/quantity_not_aligned_to_step/);
});
test("rejects max-base violation (SATS-style venue cap)",()=>{
 assert.throws(()=>simulateMarketOrder({snapshot:snap,side:"buy",requestedBaseQuantity:"10.001",rules,nowMs:now}),/above_max_base_amount/);
});
test("partial fill is explicit and opt-in",()=>{
 assert.throws(()=>simulateMarketOrder({snapshot:snap,side:"buy",requestedBaseQuantity:"2",rules,nowMs:now}),/insufficient_depth/);
 const r=simulateMarketOrder({snapshot:snap,side:"buy",requestedBaseQuantity:"2",rules,allowPartial:true,nowMs:now});
 assert.equal(r.status,"partial");
 assert.equal(r.filled_base_quantity,"1.4");
 assert.equal(r.remaining_base_quantity,"0.6");
});
test("rejects missing snapshot provenance",()=>{
 assert.throws(()=>simulateMarketOrder({snapshot:{...snap,order_book_id:null},side:"buy",requestedBaseQuantity:"0.1",rules,nowMs:now}),/missing snapshot identity/);
});
test("venue choice is deterministic and excludes failed preflight rows",()=>{
 const rows=[
  {provider:"KuCoin",venue_symbol:"BTC-USDT",preflight_pass:true,execution_gate_pass:true,active_market:true,identity_valid:true,fresh:true,sufficient_depth:true,spread_bps:12,slippage_bps:5},
  {provider:"Gate.io",venue_symbol:"BTC_USDT",preflight_pass:true,execution_gate_pass:true,active_market:true,identity_valid:true,fresh:true,sufficient_depth:true,spread_bps:10,slippage_bps:8},
  {provider:"Other",venue_symbol:"BTCUSDT",preflight_pass:false,execution_gate_pass:false,spread_bps:1,slippage_bps:1}
 ];
 assert.equal(chooseVenue(rows,selectionPolicy).provider,"Gate.io");
 assert.equal(chooseVenue([{preflight_pass:false,execution_gate_pass:true,active_market:true,identity_valid:true,fresh:true,sufficient_depth:true,provider:"X",venue_symbol:"X",spread_bps:0,slippage_bps:0}],selectionPolicy),null);
});

test("venue choice fails closed when only preflight passed without size-specific execution gate",()=>{
 const rows=[
  {provider:"Gate.io",venue_symbol:"BTC_USDT",preflight_pass:true,spread_bps:1,slippage_bps:1},
  {provider:"KuCoin",venue_symbol:"BTC-USDT",preflight_pass:true,spread_bps:2,slippage_bps:2}
 ];
 assert.equal(chooseVenue(rows,selectionPolicy),null);
});

test("quote target floors quantity to venue step without floating point",()=>{
 const r=sizeForQuoteTarget({quoteTarget:"1000",referencePrice:"100",rules});
 assert.equal(r.requested_base_quantity,"10");
 assert.equal(r.estimated_quote_quantity,"1000");
});
test("quote target rejects venue max-base cap instead of bypassing it",()=>{
 const capped={...rules,max_base_amount:"9"};
 assert.throws(()=>sizeForQuoteTarget({quoteTarget:"1000",referencePrice:"100",rules:capped}),/above_max_base_amount/);
});
test("quote target rejects quantities below venue minimum",()=>{
 const tight={...rules,min_base_amount:"11"};
 assert.throws(()=>sizeForQuoteTarget({quoteTarget:"1000",referencePrice:"100",rules:tight}),/below_min_base_amount/);
});

test("buy quote budget never spends above the requested ceiling",()=>{
 const r=simulateQuoteBudgetBuy({snapshot:snap,quoteBudget:"50",rules,feeRate:"0.001",nowMs:now});
 assert.equal(r.status,"filled");
 assert.ok(decimal(r.quote_quantity)<=decimal("50"));
 assert.equal(r.quote_quantity,"49.999");
 assert.equal(r.remaining_quote_budget,"0.001");
 assert.equal(r.fee_quote,"0.049999");
});
test("quote-budget buy rejects insufficient depth unless partial fills are allowed",()=>{
 const thin={...snap,asks:[["100","0.2"]]};
 assert.throws(()=>simulateQuoteBudgetBuy({snapshot:thin,quoteBudget:"50",rules,nowMs:now}),/insufficient_depth/);
 const r=simulateQuoteBudgetBuy({snapshot:thin,quoteBudget:"50",rules,allowPartial:true,nowMs:now});
 assert.equal(r.status,"partial");
 assert.equal(r.quote_quantity,"20");
});
