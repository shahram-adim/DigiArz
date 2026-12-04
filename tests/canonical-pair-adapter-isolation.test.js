'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {create,validatePairId}=require('../src/canonical-pair-trading.js');
const pair='11111111-1111-4111-8111-111111111111';
const order='22222222-2222-4222-8222-222222222222';
function client(){
 const calls=[];
 return {calls,from(){throw new Error('unexpected query')},auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async(name,args)=>{calls.push({name,args});return {data:{success:true,order_id:order},error:null}}};
}
test('canonical order adapter always sends pair_id, not a ticker',async()=>{
 const c=client(),api=create(c);
 await api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1.25'});
 await api.placeLimitOrder({pair_id:pair,side:'sell',amount:'2',limit_price:'3.5'});
 await api.placeConditionalExit({pair_id:pair,order_kind:'take_profit',amount:'1',trigger_price:'4'});
 await api.placeStopLimitOrder({pair_id:pair,side:'buy',amount:'1',trigger_price:'4',limit_price:'4.1'});
 assert.deepEqual(c.calls.map(x=>x.name),['place_canonical_market_order','place_canonical_limit_order','place_canonical_conditional_exit','place_canonical_stop_limit_order']);
 assert.ok(c.calls.every(x=>x.args.p_pair_id===pair));
});
test('symbol-only and malformed pair identity are rejected before RPC',()=>{
 const api=create(client());
 assert.throws(()=>api.placeMarketOrder({symbol:'ABCUSDT',side:'buy',amount:'1'}),/pair_id UUID/);
 assert.throws(()=>api.placeLimitOrder({pair_id:'ABCUSDT',side:'buy',amount:'1',limit_price:'2'}),/pair_id UUID/);
 assert.throws(()=>validatePairId('ABCUSDT'),/pair_id UUID/);
});
test('invalid decimal notation, non-string amounts and unsupported order variants fail closed',()=>{
 const api=create(client());
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1e-8'}),/positive decimal string/);
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:0.1}),/positive decimal string/);
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'short',amount:'1'}),/Order side must be buy or sell/);
 assert.throws(()=>api.placeLimitOrder({pair_id:pair,side:'hold',amount:'1',limit_price:'2'}),/Order side must be buy or sell/);
 assert.throws(()=>api.placeConditionalExit({pair_id:pair,order_kind:'trailing',amount:'1',trigger_price:'2'}),/Unsupported conditional/);
 assert.throws(()=>api.placeStopLimitOrder({pair_id:pair,side:'short',amount:'1',trigger_price:'2',limit_price:'1'}),/Stop-Limit side/);
});

test('RPC errors and unconfirmed responses never count as successful orders',async()=>{
 const denied={from(){throw new Error('unexpected query')},auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async()=>({data:{success:false,message:'reservation rejected'},error:null})};
 const api=create(denied);
 await assert.rejects(api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1'}),/reservation rejected/);
 const transport={...denied,rpc:async()=>({data:null,error:new Error('network failure')})};
 await assert.rejects(create(transport).placeLimitOrder({pair_id:pair,side:'sell',amount:'1',limit_price:'2'}),/network failure/);
});
test('cancellation rejects malformed IDs and unsupported order types before RPC',()=>{
 const c=client(),api=create(c);
 assert.throws(()=>api.cancelOrder({order_id:'not-a-uuid',order_type:'limit'}),/canonical order UUID/);
 assert.throws(()=>api.cancelOrder({order_id:order,order_type:'market'}),/cannot be cancelled/);
 assert.equal(c.calls.length,0);
});


test('live market bridge loads canonical pair identities and fails closed on legacy order paths',()=>{
 const fs=require('node:fs');
 const path=require('node:path');
 const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');
 assert.ok(html.includes('<script src="./src/canonical-pair-trading.js"></script>'));
 assert.ok(html.includes('function attachCanonicalPairIdentity('));
 assert.ok(html.includes('function assertCanonicalPairOrderPath('));
 assert.ok(html.includes('DigiArzCanonicalTrading.create(supabaseClient).listEnabledPairs()'));
 for(const marker of ['async function trade(side)','async function placeLimitOrder()','async function placeConditionalExitOrder()','async function placeStopLimitOrder()']){
  const start=html.indexOf(marker);
  assert.ok(start>=0,'missing entrypoint '+marker);
  const next=html.indexOf(String.fromCharCode(10)+'async function ',start+1);
  const body=html.slice(start,next<0?undefined:next);
  assert.ok(body.includes('assertCanonicalPairOrderPath(marketEntry)'), 'entrypoint lacks canonical pair guard: '+marker);
 }
 assert.ok(html.includes('canonical_tradable===true'),'chart actions must require a fresh canonical tradable pair');
});
