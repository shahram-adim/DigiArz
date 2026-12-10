import test from "node:test";
import assert from "node:assert/strict";
import {createLedger,reserveOrder,applyFill,closeOrder,walletSnapshot} from "./isolated-reservation-ledger.mjs";
test("buy reserves quote plus fee buffer and releases unused remainder",()=>{
 const b=createLedger({USDT:{available:"1000"},BTC:{available:"0"}});
 reserveOrder(b,{orderId:"b1",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"500"});
 assert.deepEqual(walletSnapshot(b).USDT,{available:"499.5",reserved:"500.5"});
 applyFill(b,{orderId:"b1",fillId:"f1",baseQuantity:"0.004",quoteQuantity:"400"});
 assert.equal(walletSnapshot(b).BTC.available,"0.004");
 assert.equal(walletSnapshot(b).USDT.reserved,"100.1");
 closeOrder(b,"b1");
 assert.deepEqual(walletSnapshot(b).USDT,{available:"599.6",reserved:"0"});
 assert.equal(b.orders.b1.status,"cancelled");
});
test("sell reserves base, credits net quote, and releases unfilled base on cancel",()=>{
 const b=createLedger({BTC:{available:"2"},USDT:{available:"0"}});
 reserveOrder(b,{orderId:"s1",side:"sell",baseAsset:"BTC",quoteAsset:"USDT",baseQuantity:"1"});
 applyFill(b,{orderId:"s1",fillId:"sf1",baseQuantity:"0.4",quoteQuantity:"40"});
 assert.equal(walletSnapshot(b).USDT.available,"39.96");
 assert.equal(walletSnapshot(b).BTC.reserved,"0.6");
 closeOrder(b,"s1");
 assert.equal(walletSnapshot(b).BTC.available,"1.6");
 assert.equal(walletSnapshot(b).BTC.reserved,"0");
 assert.equal(b.orders.s1.status,"cancelled");
});
test("duplicate fill is idempotent and cross-order fill ID reuse is rejected",()=>{
 const b=createLedger({USDT:{available:"100"},BTC:{available:"0"}});
 reserveOrder(b,{orderId:"b1",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"50"});
 const f={orderId:"b1",fillId:"same",baseQuantity:"0.1",quoteQuantity:"10"};
 applyFill(b,f);const before=walletSnapshot(b);assert.equal(applyFill(b,f).duplicate,true);assert.deepEqual(walletSnapshot(b),before);
 assert.throws(()=>applyFill(b,{...f,baseQuantity:"0.2"}),/fill_id_conflict/);assert.deepEqual(walletSnapshot(b),before);
 assert.throws(()=>applyFill(b,{...f,quoteQuantity:"11"}),/fill_id_conflict/);assert.deepEqual(walletSnapshot(b),before);
 reserveOrder(b,{orderId:"b2",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"10"});
 assert.throws(()=>applyFill(b,{...f,orderId:"b2"}),/fill_id_conflict/);
});
test("rejects overfill and insufficient reservation without mutating balances",()=>{
 const b=createLedger({USDT:{available:"100"},BTC:{available:"1"}});
 reserveOrder(b,{orderId:"b1",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"20"});
 const before=walletSnapshot(b);
 assert.throws(()=>applyFill(b,{orderId:"b1",fillId:"too-big",baseQuantity:"1",quoteQuantity:"30"}),/buy_fill_exceeds_(?:reserved_quote|quote_budget)/);
 assert.deepEqual(walletSnapshot(b),before);
 reserveOrder(b,{orderId:"s1",side:"sell",baseAsset:"BTC",quoteAsset:"USDT",baseQuantity:"0.5"});
 assert.throws(()=>applyFill(b,{orderId:"s1",fillId:"over",baseQuantity:"0.6",quoteQuantity:"6"}),/sell_fill_exceeds_reserved_base/);
});
test("rejects duplicate order IDs and insufficient balances",()=>{
 const b=createLedger({USDT:{available:"10"},BTC:{available:"0"}});
 assert.throws(()=>reserveOrder(b,{orderId:"b1",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"10"}),/insufficient_available_quote/);
 assert.throws(()=>reserveOrder(b,{orderId:"s1",side:"sell",baseAsset:"BTC",quoteAsset:"USDT",baseQuantity:"1"}),/insufficient_available_base/);
 reserveOrder(b,{orderId:"b2",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"5"});
 assert.throws(()=>reserveOrder(b,{orderId:"b2",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"1"}),/duplicate_order_id/);
});
test("rejects fills after close and close is idempotent",()=>{
 const b=createLedger({USDT:{available:"100"},BTC:{available:"0"}});
 reserveOrder(b,{orderId:"b1",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"10"});
 closeOrder(b,"b1");const before=walletSnapshot(b);closeOrder(b,"b1");assert.deepEqual(walletSnapshot(b),before);
 assert.throws(()=>applyFill(b,{orderId:"b1",fillId:"late",baseQuantity:"0.1",quoteQuantity:"10"}),/order_not_open/);
 assert.throws(()=>applyFill(b,{orderId:"b1",baseQuantity:"0.1",quoteQuantity:"10"}),/missing_fill_id/);
});

test("fully filled buy closes as filled and releases fee-buffer remainder",()=>{
 const b=createLedger({USDT:{available:"1000"},BTC:{available:"0"}});
 reserveOrder(b,{orderId:"full-buy",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"500"});
 applyFill(b,{orderId:"full-buy",fillId:"full-fill",baseQuantity:"0.005",quoteQuantity:"500"});
 closeOrder(b,"full-buy");
 assert.equal(b.orders["full-buy"].status,"filled");
 assert.deepEqual(walletSnapshot(b).USDT,{available:"499.5",reserved:"0"});
});
test("fully filled sell closes as filled without returning consumed base",()=>{
 const b=createLedger({BTC:{available:"1"},USDT:{available:"0"}});
 reserveOrder(b,{orderId:"full-sell",side:"sell",baseAsset:"BTC",quoteAsset:"USDT",baseQuantity:"1"});
 applyFill(b,{orderId:"full-sell",fillId:"full-sell-fill",baseQuantity:"1",quoteQuantity:"100"});
 closeOrder(b,"full-sell");
 assert.equal(b.orders["full-sell"].status,"filled");
 assert.deepEqual(walletSnapshot(b).BTC,{available:"0",reserved:"0"});
 assert.equal(walletSnapshot(b).USDT.available,"99.9");
});

test("cumulative partial buy fills cannot exceed the declared quote budget",()=>{
 const b=createLedger({USDT:{available:"1000"},BTC:{available:"0"}});
 reserveOrder(b,{orderId:"budget-buy",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"100"});
 applyFill(b,{orderId:"budget-buy",fillId:"budget-1",baseQuantity:"0.4",quoteQuantity:"40"});
 applyFill(b,{orderId:"budget-buy",fillId:"budget-2",baseQuantity:"0.5",quoteQuantity:"50"});
 const before=walletSnapshot(b);
 assert.throws(()=>applyFill(b,{orderId:"budget-buy",fillId:"budget-3",baseQuantity:"0.11",quoteQuantity:"11"}),/buy_fill_exceeds_quote_budget/);
 assert.deepEqual(walletSnapshot(b),before);
 assert.equal(b.orders["budget-buy"].filledQuote,unitsForTest("90"));
});
function unitsForTest(value) {
 const [w,f=""]=value.split(".");
 return BigInt(w)*10n**18n+BigInt((f+"0".repeat(18)).slice(0,18));
}
test("rounds quote-denominated fill fees upward at fixed-point precision, matching the execution gate",()=>{
 const buy=createLedger({USDT:{available:"0.000000000000000002"},BTC:{available:"0"}});
 reserveOrder(buy,{orderId:"round-buy",side:"buy",baseAsset:"BTC",quoteAsset:"USDT",quoteBudget:"0.000000000000000001",feeRate:"0.001"});
 applyFill(buy,{orderId:"round-buy",fillId:"round-buy-fill",baseQuantity:"1",quoteQuantity:"0.000000000000000001"});
 assert.equal(buy.orders["round-buy"].feePaid,unitsForTest("0.000000000000000001"));
 assert.deepEqual(walletSnapshot(buy).USDT,{available:"0",reserved:"0"});
 const sell=createLedger({BTC:{available:"1"},USDT:{available:"0"}});
 reserveOrder(sell,{orderId:"round-sell",side:"sell",baseAsset:"BTC",quoteAsset:"USDT",baseQuantity:"1",feeRate:"0.001"});
 applyFill(sell,{orderId:"round-sell",fillId:"round-sell-fill",baseQuantity:"1",quoteQuantity:"0.000000000000000001"});
 assert.equal(sell.orders["round-sell"].feePaid,unitsForTest("0.000000000000000001"));
 assert.equal(walletSnapshot(sell).USDT.available,"0");
});
