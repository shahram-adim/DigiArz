import test from "node:test";
import assert from "node:assert/strict";
import { assessExecutionGate } from "./size-specific-execution-gate.mjs";
const policy = { maxSpreadBps: "250", maxSlippageBps: "300", quoteFeeBps: "10", quoteFeeAsset: "quote" };
const book = { active:true, identityValid:true, timestampAgeMs:1000, bids:[["99","10"]], asks:[["101","10"]] };
test("fails closed without explicit owner policy",()=>assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"1" }).reason,"no-complete-owner-policy"));
test("passes when requested buy size fits depth and limits",()=>assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },policy).status,"pass"));
test("blocks insufficient requested-size depth",()=>assert.equal(assessExecutionGate({ ...book, asks:[["101","0.5"]], side:"buy", sizeBase:"1" },policy).reason,"insufficient-size-specific-depth"));
test("blocks spread beyond explicit policy",()=>assert.equal(assessExecutionGate({ ...book, bids:[["90","10"]], asks:[["110","10"]], side:"buy", sizeBase:"1" },policy).reason,"spread-limit-exceeded"));
test("blocks slippage beyond explicit policy",()=>assert.equal(assessExecutionGate({ ...book, asks:[["101","0.1"],["110","10"]], side:"buy", sizeBase:"1" },policy).reason,"slippage-limit-exceeded"));
test("blocks stale book",()=>assert.equal(assessExecutionGate({ ...book, timestampAgeMs:60001, side:"buy", sizeBase:"1" },policy).reason,"stale-or-unknown-book"));
test("blocks invalid identity and inactive market",()=>assert.equal(assessExecutionGate({ ...book, identityValid:false, side:"buy", sizeBase:"1" },policy).reason,"inactive-or-invalid-identity"));
test("supports sell-side depth and VWAP",()=>assert.equal(assessExecutionGate({ ...book, side:"sell", sizeBase:"1" },policy).status,"pass"));
test("uses exact decimal strings for tiny sizes",()=>assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"0.000000000000000001" },policy).status,"pass"));
test("blocks crossed order books",()=>assert.equal(assessExecutionGate({ ...book, bids:[["102","10"]], asks:[["101","10"]], side:"buy", sizeBase:"1" },policy).reason,"invalid-crossed-book"));
test("blocks malformed decimal policy values",()=>assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },{ maxSpreadBps:"2.5bps", maxSlippageBps:"300", quoteFeeBps:"10", quoteFeeAsset:"quote" }).reason,"invalid-size-or-policy"));
test("blocks malformed order-book levels instead of silently skipping them",()=>assert.equal(assessExecutionGate({ ...book, asks:[["101","10"],["bad","2"]], side:"buy", sizeBase:"1" },policy).reason,"invalid-orderbook-level"));
test("blocks unordered asks before computing size-specific VWAP",()=>assert.equal(assessExecutionGate({ ...book, asks:[["101","0.5"],["100","10"]], side:"buy", sizeBase:"1" },policy).reason,"unordered-ask-book"));
test("blocks locked books as non-executable",()=>assert.equal(assessExecutionGate({ ...book, bids:[["101","10"]], asks:[["101","10"]], side:"buy", sizeBase:"1" },policy).reason,"invalid-crossed-book"));

test("rounds buy quote cost upward at fixed-point precision boundaries",()=>{
 const result=assessExecutionGate({
  ...book, side:"buy", sizeBase:"0.5",
  bids:[["1.000000000000000001","2"]],
  asks:[["1.000000000000000003","2"]]
 },{maxSpreadBps:"10000",maxSlippageBps:"10000",quoteFeeBps:"10",quoteFeeAsset:"quote"});
 assert.equal(result.status,"pass");
 assert.equal(result.quoteAmount,"0.500000000000000002");
});
test("rounds sell quote proceeds downward at fixed-point precision boundaries",()=>{
 const result=assessExecutionGate({
  ...book, side:"sell", sizeBase:"0.5",
  bids:[["1.000000000000000001","2"]],
  asks:[["1.000000000000000003","2"]]
 },{maxSpreadBps:"10000",maxSlippageBps:"10000",quoteFeeBps:"0",quoteFeeAsset:"quote"});
 assert.equal(result.status,"pass");
 assert.equal(result.quoteAmount,"0.5");
});

test("blocks when quote-denominated fee policy is missing",()=>{
 const { quoteFeeBps, quoteFeeAsset, ...withoutFee } = policy;
 assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },withoutFee).reason,"quote-fee-policy-missing-or-unsupported");
});
test("includes rounded-up quote fee in buy debit",()=>{
 const result=assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },policy);
 assert.equal(result.status,"pass");
 assert.equal(result.quoteAmount,"101");
 assert.equal(result.quoteFeeAmount,"0.101");
 assert.equal(result.netQuoteAmount,"101.101");
 assert.equal(result.quoteFeeAsset,"quote");
});
test("deducts quote fee from sell proceeds",()=>{
 const result=assessExecutionGate({ ...book, side:"sell", sizeBase:"1" },policy);
 assert.equal(result.status,"pass");
 assert.equal(result.quoteAmount,"99");
 assert.equal(result.quoteFeeAmount,"0.099");
 assert.equal(result.netQuoteAmount,"98.901");
});
test("requires quote-denominated fee policy and rejects unsupported fee assets",()=>{
 assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },{...policy,quoteFeeAsset:"base"}).reason,"quote-fee-policy-missing-or-unsupported");
});
test("blocks fee rates above 100 percent",()=>{
 assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },{...policy,quoteFeeBps:"10000.0001"}).reason,"invalid-quote-fee-policy");
});
test("accepts an explicit zero quote fee",()=>{
 const result=assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },{...policy,quoteFeeBps:"0"});
 assert.equal(result.status,"pass");
 assert.equal(result.quoteFeeAmount,"0");
 assert.equal(result.netQuoteAmount,"101");
});

test("rejects spread and slippage policy limits above 100 percent",()=>{
 assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },{...policy,maxSpreadBps:"10000.0001"}).reason,"invalid-spread-or-slippage-policy");
 assert.equal(assessExecutionGate({ ...book, side:"buy", sizeBase:"1" },{...policy,maxSlippageBps:"10000.0001"}).reason,"invalid-spread-or-slippage-policy");
});
