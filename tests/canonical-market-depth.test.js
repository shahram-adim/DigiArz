'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {depthWalk}=require('../src/canonical-market-depth.js');
const Q48=10n**47n;

test('BUY walks asks from lowest price and returns exact unrounded quote ratio',()=>{
  const result=depthWalk({
    side:'buy',amount:'1.5',
    asks:[{price:'11',quantity:'2'},{price:'10',quantity:'1'}],
    bids:[{price:'9',quantity:'10'}]
  });
  assert.equal(result.status,'depth_sufficient');
  assert.equal(result.filled_base,'1.5');
  assert.equal(result.remaining_base,'0');
  assert.equal(result.gross_quote_scaled_48,(155n*Q48).toString());
  assert.deepEqual(result.consumed_levels.map(x=>[x.price,x.base_quantity]),[['10','1'],['11','0.5']]);
  assert.equal(result.vwap_ratio.denominator_scaled_24,(15n*10n**23n).toString());
});

test('SELL walks bids from highest price and preserves exact gross quote numerator',()=>{
  const result=depthWalk({
    side:'sell',amount:'1.5',
    asks:[{price:'13',quantity:'5'}],
    bids:[{price:'11',quantity:'1'},{price:'12',quantity:'1'}]
  });
  assert.equal(result.status,'depth_sufficient');
  assert.equal(result.gross_quote_scaled_48,(175n*Q48).toString());
  assert.deepEqual(result.consumed_levels.map(x=>[x.price,x.base_quantity]),[['12','1'],['11','0.5']]);
});

test('insufficient depth is explicit and reports unfilled quantity without implying a fill',()=>{
  const result=depthWalk({
    side:'buy',amount:'2.5',
    asks:[{price:'10',quantity:'1'},{price:'11',quantity:'1'}],
    bids:[{price:'9',quantity:'2'}]
  });
  assert.equal(result.status,'insufficient_depth');
  assert.equal(result.filled_base,'2');
  assert.equal(result.remaining_base,'0.5');
  assert.equal(result.consumed_levels.length,2);
});

test('tiny 24-place quantities remain exact and are never converted to Number',()=>{
  const result=depthWalk({
    side:'buy',
    amount:'0.000000000000000000000003',
    asks:[{price:'0.000000000000000000000007',quantity:'0.000000000000000000000001'},
          {price:'0.000000000000000000000009',quantity:'0.000000000000000000000002'}],
    bids:[{price:'0.000000000000000000000006',quantity:'1'}]
  });
  assert.equal(result.status,'depth_sufficient');
  assert.equal(result.filled_base,'0.000000000000000000000003');
  assert.equal(result.consumed_levels.length,2);
  assert.equal(result.gross_quote_scaled_48,(25n).toString());
});

test('malformed, zero, exponent and missing-side book inputs fail closed',()=>{
  assert.throws(()=>depthWalk({side:'hold',amount:'1',asks:[],bids:[]}),/side/);
  assert.throws(()=>depthWalk({side:'buy',amount:'1',asks:[],bids:[{price:'1',quantity:'1'}]}),/non-empty/);
  assert.throws(()=>depthWalk({side:'buy',amount:'1',asks:[{price:'1',quantity:'1'}],bids:[]}),/non-empty/);
  assert.throws(()=>depthWalk({side:'buy',amount:'1',asks:[{price:'1',quantity:'1'}],bids:[{price:'1',quantity:'0'}]}),/bid quantity/);
  assert.throws(()=>depthWalk({side:'buy',amount:'1e-8',asks:[{price:'1',quantity:'1'}],bids:[{price:'1',quantity:'1'}]}),/amount/);
  assert.throws(()=>depthWalk({side:'buy',amount:'1',asks:[{price:'0',quantity:'1'}],bids:[{price:'1',quantity:'1'}]}),/ask price/);
  assert.throws(()=>depthWalk({side:'buy',amount:'1',asks:[{price:'1',quantity:'0'}],bids:[{price:'1',quantity:'1'}]}),/ask quantity must be a positive exact decimal string/);
});
