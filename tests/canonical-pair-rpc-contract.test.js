'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {create}=require('../src/canonical-pair-trading.js');

const pair='11111111-1111-4111-8111-111111111111';
const order='22222222-2222-4222-8222-222222222222';
const request='33333333-3333-4333-8333-333333333333';
const request2='44444444-4444-4444-8444-444444444444';
const request3='55555555-5555-4555-8555-555555555555';
const request4='66666666-6666-4666-8666-666666666666';
const request5='77777777-7777-4777-8777-777777777777';

function rpcClient(){
  const calls=[];
  return {
    calls,
    from(){throw new Error('Table access is not expected in this RPC contract test');},
    rpc:async(name,args)=>{
      calls.push({name,args});
      if(name==='get_my_demo_wallet_summary')return {data:{balance_usdt:'200',reserved_usdt:'1.25',available_usdt:'198.75',over_reserved:false},error:null};
      return {data:{success:true,request_id:'isolated-test'},error:null};
    }
  };
}

test('wallet summary RPC contract returns exact decimal strings and enforces conservation',async()=>{
  const client=rpcClient(),api=create(client);
  const wallet=await api.getWalletSummary();
  assert.deepEqual(client.calls,[{name:'get_my_demo_wallet_summary',args:{}}]);
  assert.equal(wallet.balance_usdt,'200');
  assert.equal(wallet.reserved_usdt,'1.25');
  assert.equal(wallet.available_usdt,'198.75');
});

test('market and limit placement RPCs use canonical pair UUID and decimal-string arguments',async()=>{
  const client=rpcClient(),api=create(client);
  await api.placeMarketOrder({pair_id:pair,side:'buy',amount:'0.000000000000000000000001',idempotency_key:request});
  await api.placeLimitOrder({pair_id:pair,side:'sell',amount:'2.5',limit_price:'0.000000000000000000000003',idempotency_key:request2});
  assert.deepEqual(client.calls,[
    {name:'place_canonical_market_order',args:{p_pair_id:pair,p_side:'buy',p_amount:'0.000000000000000000000001',p_idempotency_key:request}},
    {name:'place_canonical_limit_order',args:{p_pair_id:pair,p_side:'sell',p_amount:'2.5',p_limit_price:'0.000000000000000000000003',p_idempotency_key:request2}}
  ]);
});

test('conditional and Stop-Limit write RPCs are not exposed before matching SQL functions exist',()=>{
  const api=create(rpcClient());
  assert.equal(api.placeConditionalExit,undefined);
  assert.equal(api.placeStopLimitOrder,undefined);
  assert.equal(api.placeStopLimitSell,undefined);
});

test('only SQL-prototyped Limit cancellation RPC is exposed',async()=>{
  const client=rpcClient(),api=create(client);
  await api.cancelLimitOrder({order_id:order});
  assert.deepEqual(client.calls,[
    {name:'cancel_canonical_limit_order',args:{p_order_id:order}}
  ]);
  assert.equal(api.cancelOrder,undefined);
});

test('RPC adapter rejects ticker identity, invalid decimals, unsupported sides and cancellation types before RPC',async()=>{
  const client=rpcClient(),api=create(client);
  assert.throws(()=>api.placeMarketOrder({pair_id:'BTCUSDT',side:'buy',amount:'1',idempotency_key:request}),/pair_id UUID/);
  assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1'}),/idempotency_key/);
  assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1',idempotency_key:'not-a-uuid'}),/idempotency_key/);
  assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1e-8'}),/positive decimal string/);
  assert.throws(()=>api.placeLimitOrder({pair_id:pair,side:'hold',amount:'1',limit_price:'2',idempotency_key:request2}),/side/);
  assert.throws(()=>api.placeLimitOrder({pair_id:pair,side:'buy',amount:'1',limit_price:'2'}),/idempotency_key/);
  assert.equal(client.calls.length,0);
});

test('wallet summary RPC rejects a non-conserving reservation response',async()=>{
  const client=rpcClient();
  client.rpc=async(name,args)=>({data:{balance_usdt:'10',reserved_usdt:'4',available_usdt:'7',over_reserved:false},error:null});
  const api=create(client);
  await assert.rejects(api.getWalletSummary(),/reservation invariant/);
});


test('Limit cancellation rejects malformed canonical IDs before RPC',async()=>{
  const client=rpcClient(),api=create(client);
  for(const order_id of ['BTCUSDT','not-a-uuid','']) {
    assert.throws(()=>api.cancelLimitOrder({order_id}),/canonical order UUID/);
  }
  assert.equal(client.calls.length,0);
});

test('write RPC responses that do not explicitly confirm success fail closed',async()=>{
  const client=rpcClient();
  client.rpc=async(name,args)=>({data:{success:false,message:'idempotency conflict'},error:null});
  const api=create(client);
  await assert.rejects(
    api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1',idempotency_key:request}),
    /idempotency conflict/
  );
});
