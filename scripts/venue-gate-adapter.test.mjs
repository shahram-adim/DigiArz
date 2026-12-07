import test from "node:test";
import assert from "node:assert/strict";
import { adaptExecutionGateResult } from "./venue-gate-adapter.mjs";
const candidate={provider:"gateio",venue_symbol:"BTC_USDT",execution_gate_pass:true};
const intent={side:"buy",quantity:"0.5"};
const gate={status:"pass",side:"buy",sizeBase:"0.5",vwap:"100",quoteAmount:"50",spreadBps:"10",slippageBps:"2"};
test("maps passing size-specific gate to adapter contract",()=>{
 const r=adaptExecutionGateResult({gateResult:gate,selectedCandidate:candidate,intent});
 assert.equal(r.pass,true); assert.equal(r.provider,"gateio"); assert.equal(r.symbol,"BTC_USDT");
 assert.equal(r.quantity,"0.5"); assert.equal(r.bestExecutablePrice,"100"); assert.equal(r.quoteFunds,"50");
 assert.equal(r.dispatchable,false); assert.equal(r.submissionEnabled,false);
});
test("fails closed when execution gate did not pass",()=>assert.equal(adaptExecutionGateResult({gateResult:{...gate,status:"blocked"},selectedCandidate:candidate,intent}).pass,false));
test("fails closed when size differs from order intent",()=>assert.equal(adaptExecutionGateResult({gateResult:{...gate,sizeBase:"0.4"},selectedCandidate:candidate,intent}).reason,"gate-intent-mismatch"));
test("fails closed when candidate is not fully qualified",()=>assert.equal(adaptExecutionGateResult({gateResult:gate,selectedCandidate:{...candidate,execution_gate_pass:false},intent}).reason,"candidate-not-qualified"));
test("fails closed for malformed gate metrics",()=>assert.equal(adaptExecutionGateResult({gateResult:{...gate,vwap:"NaN"},selectedCandidate:candidate,intent}).reason,"invalid-gate-metric:vwap"));
