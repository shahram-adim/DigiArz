import test from "node:test";
import assert from "node:assert/strict";
import { buildOfflineVenueExecutionReview } from "./venue-execution-review.mjs";
const policy={id:"owner-policy-fixture-v1",maxSpreadBps:"250",maxSlippageBps:"300"};
const book={provider:"gateio",symbol:"BTC_USDT",bids:[["99","10"]],asks:[["101","10"]]};
const input={side:"buy",sizeBase:"1",bids:book.bids,asks:book.asks,active:true,identityValid:true,timestampAgeMs:1000};
const intent={intentId:"intent-1",idempotencyKey:"idem-1",canonicalPairId:"pair-btc-usdt",baseAssetId:"btc",quoteAssetId:"usdt",side:"buy",orderType:"market",quantity:"1"};
const snapshot={provider:"gateio",symbol:"BTC_USDT",active:true,eventTimestamp:"2026-12-07T10:00:00.000Z",rules:{known:true,quantityStep:"0.001",priceStep:"0.01"},book};
const candidate={provider:"gateio",venue_symbol:"BTC_USDT",preflight_pass:true,execution_gate_pass:true,active_market:true,identity_valid:true,fresh:true,sufficient_depth:true,spread_bps:"200",slippage_bps:"100"};
const run=(overrides={})=>buildOfflineVenueExecutionReview({gateInput:input,gatePolicy:policy,policyId:"owner-policy-fixture-v1",selectedCandidate:candidate,intent,snapshot,...overrides});
test("runs D to E to B as an immutable review-only plan",()=>{
 const r=run(); assert.equal(r.status,"ready_for_review"); assert.equal(r.plan.policyId,"owner-policy-fixture-v1");
 assert.equal(r.plan.executionGate.passed,true); assert.equal(r.dispatchable,false); assert.equal(r.submissionEnabled,false);
});
test("blocks if explicit policy identity is absent",()=>assert.equal(run({policyId:""}).reason,"policy-id-required"));
test("blocks if Gate input size differs from order intent",()=>assert.equal(run({gateInput:{...input,sizeBase:"0.9"}}).reason,"gate-adapter:gate-intent-mismatch"));
test("blocks if selector metrics do not come from this Gate result",()=>assert.equal(run({selectedCandidate:{...candidate,spread_bps:"199"}}).reason,"gate-adapter:selector-gate-metrics-mismatch"));
test("blocks if Gate depth is not the snapshot depth",()=>assert.equal(run({gateInput:{...input,asks:[["101","9"]]}}).reason,"gate-snapshot-depth-mismatch"));
test("blocks stale or over-policy execution without building a plan",()=>assert.equal(run({gateInput:{...input,timestampAgeMs:60001}}).status,"blocked"));
