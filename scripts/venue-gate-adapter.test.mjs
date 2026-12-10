import test from "node:test";
import assert from "node:assert/strict";
import { adaptExecutionGateResult } from "./venue-gate-adapter.mjs";
const book={provider:"gateio",symbol:"BTC_USDT",bids:[["99","10"]],asks:[["101","10"]]};
const candidate={provider:"gateio",venue_symbol:"BTC_USDT",preflight_pass:true,execution_gate_pass:true,active_market:true,identity_valid:true,fresh:true,sufficient_depth:true,spread_bps:"200",slippage_bps:"100"};
const intent={side:"buy",quantity:"0.5"};
const snapshot={provider:"gateio",symbol:"BTC_USDT",active:true,book};
const gateInput={...book,active:true,identityValid:true,timestampAgeMs:1000,sizeBase:"0.5"};
const gate={status:"pass",side:"buy",sizeBase:"0.5",vwap:"101",quoteAmount:"50.5",spreadBps:"200",slippageBps:"100",timestampAgeMs:1000,quoteFeeAsset:"quote",quoteFeeBps:"10",quoteFeeAmount:"0.0505",netQuoteAmount:"50.5505"};
const run=(overrides={})=>adaptExecutionGateResult({gateResult:gate,gateInput,selectedCandidate:candidate,intent,snapshot,policyId:"owner-policy-v1",gatePolicy:{id:"owner-policy-v1",maxSpreadBps:"250",maxSlippageBps:"300",quoteFeeBps:"10",quoteFeeAsset:"quote"},...overrides});
test("maps passing gate only when exact venue snapshot and intent match",()=>{
 const r=run(); assert.equal(r.pass,true); assert.equal(r.provider,"gateio"); assert.equal(r.symbol,"BTC_USDT");
 assert.equal(r.quantity,"0.5"); assert.equal(r.bestExecutablePrice,"101"); assert.equal(r.quoteFunds,"50.5");
 assert.equal(r.quoteFeeAsset,"quote"); assert.equal(r.quoteFeeAmount,"0.0505"); assert.equal(r.netQuoteAmount,"50.5505");\n assert.equal(r.policyLimits.quoteFeeBps,"10");\n assert.equal(r.dispatchable,false); assert.equal(r.submissionEnabled,false);
});
test("fails closed when execution gate did not pass",()=>assert.equal(run({gateResult:{...gate,status:"blocked"}}).pass,false));
test("fails closed when size differs from order intent",()=>assert.equal(run({gateResult:{...gate,sizeBase:"0.4"}}).reason,"gate-intent-mismatch"));
test("fails closed when candidate is not fully qualified",()=>assert.equal(run({selectedCandidate:{...candidate,sufficient_depth:false}}).reason,"candidate-not-qualified"));
test("fails closed for malformed gate metrics",()=>assert.equal(run({gateResult:{...gate,vwap:"NaN"}}).reason,"invalid-gate-metric:vwap"));
test("fails closed when the book differs from the snapshot",()=>assert.equal(run({gateInput:{...gateInput,asks:[["102","10"]]}}).reason,"gate-snapshot-mismatch"));
test("fails closed when venue identity differs",()=>assert.equal(run({snapshot:{...snapshot,symbol:"ETH_USDT"}}).reason,"snapshot-venue-mismatch"));
test("fails closed when freshness evidence differs",()=>assert.equal(run({gateResult:{...gate,timestampAgeMs:2000}}).reason,"gate-freshness-mismatch"));
\ntest("fails closed when quote fee output is missing",()=>assert.equal(run({gateResult:{...gate,quoteFeeAmount:undefined}}).reason,"quote-fee-result-missing-or-policy-mismatch"));\ntest("fails closed when quote fee policy differs from gate result",()=>assert.equal(run({gateResult:{...gate,quoteFeeBps:"20"}}).reason,"quote-fee-result-missing-or-policy-mismatch"));\n