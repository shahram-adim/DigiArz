const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {create}=require('../src/canonical-pair-trading.js');
const pair='11111111-1111-4111-8111-111111111111';
const order='22222222-2222-4222-8222-222222222222';
function fakeClient(){
 const calls=[];
 return {calls,from(){throw new Error('Unexpected table query in RPC-only test')},auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},rpc:async(name,args)=>{calls.push({name,args});return {data:{success:true,order_id:order},error:null}}};
}
test('canonical order RPCs always carry pair_id, never ticker identity',async()=>{
 const c=fakeClient(),api=create(c);
 await api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1.25'});
 await api.placeLimitOrder({pair_id:pair,side:'sell',amount:'2',limit_price:'3.5'});
 await api.placeConditionalExit({pair_id:pair,order_kind:'take_profit',amount:'1',trigger_price:'4'});
 await api.placeStopLimitSell({pair_id:pair,amount:'1',trigger_price:'4',limit_price:'3.9'});
 await api.cancelOrder({order_id:order,order_type:'limit'});
 await api.cancelOrder({order_id:order,order_type:'conditional'});
 await api.cancelOrder({order_id:order,order_type:'stop_limit'});
 assert.deepEqual(c.calls.map(x=>x.name),[
  'place_canonical_market_order','place_canonical_limit_order','place_canonical_conditional_exit',
  'place_canonical_stop_limit_sell','cancel_canonical_limit_order','cancel_canonical_conditional_order','cancel_canonical_stop_limit_order'
 ]);
 assert.ok(c.calls.every(x=>typeof x.args.p_pair_id==='string'||x.args.p_order_id===order));
 assert.equal(c.calls[0].args.p_pair_id,pair);
});
test('rejects symbol-only order requests and malformed pair ids',async()=>{
 const api=create(fakeClient());
 assert.throws(()=>api.placeMarketOrder({symbol:'ABCUSDT',side:'buy',amount:'1'}),/pair_id UUID/);
 assert.throws(()=>api.placeLimitOrder({pair_id:'ABCUSDT',side:'buy',amount:'1',limit_price:'2'}),/pair_id UUID/);
});
test('rejects invalid quantities, unsafe numeric notation and unsupported exits',async()=>{
 const api=create(fakeClient());
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1e-8'}),/positive decimal/);
 assert.throws(()=>api.placeConditionalExit({pair_id:pair,order_kind:'trailing',amount:'1',trigger_price:'2'}),/Unsupported conditional/);
 assert.throws(()=>api.placeStopLimitSell({pair_id:pair,amount:'0',trigger_price:'2',limit_price:'1'}),/positive decimal/);
});

test('browser loads and offline shell precaches the canonical adapter',()=>{
 const root=path.resolve(__dirname,'..');
 const html=fs.readFileSync(path.join(root,'index.html'),'utf8');
 const sw=fs.readFileSync(path.join(root,'sw.js'),'utf8');
 assert.match(html,/<script src="\\.\/src\/canonical-pair-trading\\.js"><\\/script>/);
 assert.match(sw,/'\\.\/src\/canonical-pair-trading\\.js'/);
 assert.match(sw,/digiarz-shell-v59/);
});
