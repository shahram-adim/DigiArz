'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {depthWalk}=require('../src/canonical-market-depth.js');
const {evaluateMarketProtection}=require('../src/canonical-market-protection.js');

function walk(side,amount,asks,bids){
  return depthWalk({side,amount,asks,bids});
}
const book={bookObservedAtMs:100000,nowMs:130000};

test('accepts BUY exactly at the 50 bps adverse-impact boundary',()=>{
  const depth=walk('buy','1',[{price:'100.5',quantity:'1'}],[{price:'100',quantity:'1'}]);
  assert.equal(evaluateMarketProtection({side:'buy',bestPrice:'100',depthResult:depth,...book}).status,'accepted_for_policy_review');
});
test('rejects BUY just beyond 50 bps',()=>{
  const depth=walk('buy','1',[{price:'100.500000000000000000000001',quantity:'1'}],[{price:'100',quantity:'1'}]);
  assert.equal(evaluateMarketProtection({side:'buy',bestPrice:'100',depthResult:depth,...book}).reason,'slippage_exceeded');
});
test('low-depth books use the stricter 30 bps cap',()=>{
  const depth=walk('buy','1',[{price:'100.31',quantity:'1'}],[{price:'100',quantity:'1'}]);
  assert.equal(evaluateMarketProtection({side:'buy',bestPrice:'100',depthResult:depth,lowDepth:true,...book}).reason,'slippage_exceeded');
});
test('SELL uses adverse impact relative to best bid',()=>{
  const depth=walk('sell','1',[{price:'101',quantity:'1'}],[{price:'99.49',quantity:'1'}]);
  assert.equal(evaluateMarketProtection({side:'sell',bestPrice:'100',depthResult:depth,...book}).reason,'slippage_exceeded');
});
test('rejects stale and future-dated books',()=>{
  const depth=walk('buy','1',[{price:'100',quantity:'1'}],[{price:'99',quantity:'1'}]);
  assert.equal(evaluateMarketProtection({side:'buy',bestPrice:'100',depthResult:depth,bookObservedAtMs:99999,nowMs:130001}).reason,'stale_book');
  assert.equal(evaluateMarketProtection({side:'buy',bestPrice:'100',depthResult:depth,bookObservedAtMs:130001,nowMs:130000}).reason,'future_book');
});
test('rejects insufficient depth without representing a fill',()=>{
  const depth=walk('buy','2',[{price:'100',quantity:'1'}],[{price:'99',quantity:'1'}]);
  assert.equal(evaluateMarketProtection({side:'buy',bestPrice:'100',depthResult:depth,...book}).reason,'insufficient_depth');
});
test('Limit BUY never pays above limit and Limit SELL never receives below limit',()=>{
  const buy=walk('buy','1',[{price:'100.01',quantity:'1'}],[{price:'100',quantity:'1'}]);
  const sell=walk('sell','1',[{price:'101',quantity:'1'}],[{price:'99.99',quantity:'1'}]);
  assert.equal(evaluateMarketProtection({side:'buy',bestPrice:'100',depthResult:buy,limitPrice:'100',...book}).reason,'limit_price_breached');
  assert.equal(evaluateMarketProtection({side:'sell',bestPrice:'100',depthResult:sell,limitPrice:'100',...book}).reason,'limit_price_breached');
});
test('exact decimal boundary and timestamps fail closed on malformed input',()=>{
  const depth=walk('buy','1',[{price:'100',quantity:'1'}],[{price:'99',quantity:'1'}]);
  assert.throws(()=>evaluateMarketProtection({side:'buy',bestPrice:'1e2',depthResult:depth,...book}),/positive exact decimal/);
  assert.throws(()=>evaluateMarketProtection({side:'buy',bestPrice:'100',depthResult:depth,bookObservedAtMs:'100000',nowMs:130000}),/safe integer/);
});

test('Limit rejects a violating consumed level even when average VWAP is within limit',()=>{
  const buy=walk('buy','2',[{price:'99.9',quantity:'1'},{price:'100.1',quantity:'1'}],[{price:'99',quantity:'2'}]);
  const sell=walk('sell','2',[{price:'101',quantity:'2'}],[{price:'100.1',quantity:'1'},{price:'99.9',quantity:'1'}]);
  assert.equal(evaluateMarketProtection({side:'buy',bestPrice:'99.9',depthResult:buy,limitPrice:'100',...book}).reason,'limit_price_breached');
  assert.equal(evaluateMarketProtection({side:'sell',bestPrice:'100.1',depthResult:sell,limitPrice:'100',...book}).reason,'limit_price_breached');
});
