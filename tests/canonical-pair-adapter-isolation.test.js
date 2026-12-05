'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {create,validatePairId}=require('../src/canonical-pair-trading.js');
const pairUI=require('../src/canonical-pair-ui-bridge.js');
const pair='11111111-1111-4111-8111-111111111111';
const order='22222222-2222-4222-8222-222222222222';
const request='33333333-3333-4333-8333-333333333333';
function client(){
 const calls=[];
 return {calls,from(){throw new Error('unexpected query')},auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async(name,args)=>{calls.push({name,args});return {data:{success:true,order_id:order},error:null}}};
}
test('canonical order adapter always sends pair_id, not a ticker',async()=>{
 const c=client(),api=create(c);
 await api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1.25',idempotency_key:request});
 await api.placeLimitOrder({pair_id:pair,side:'sell',amount:'2',limit_price:'3.5',idempotency_key:'44444444-4444-4444-8444-444444444444'});
 await api.placeConditionalExit({pair_id:pair,order_kind:'take_profit',amount:'1',trigger_price:'4',idempotency_key:'55555555-5555-4555-8555-555555555555'});
 await api.placeStopLimitOrder({pair_id:pair,side:'buy',amount:'1',trigger_price:'4',limit_price:'4.1',idempotency_key:'66666666-6666-4666-8666-666666666666'});
 await api.placeStopLimitSell({pair_id:pair,amount:'1',trigger_price:'4',limit_price:'3.9',idempotency_key:'77777777-7777-4777-8777-777777777777'});
 assert.deepEqual(c.calls.map(x=>x.name),['place_canonical_market_order','place_canonical_limit_order','place_canonical_conditional_exit','place_canonical_stop_limit_order','place_canonical_stop_limit_sell']);
 assert.ok(c.calls.every(x=>x.args.p_pair_id===pair));
 assert.ok(c.calls.every(x=>typeof x.args.p_idempotency_key==='string'));
 assert.equal(new Set(c.calls.map(x=>x.args.p_idempotency_key)).size,c.calls.length);
});

test('every canonical order placement requires a UUID idempotency key before RPC',()=>{
 const c=client(),api=create(c);
 const placements=[
  ()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1'}),
  ()=>api.placeLimitOrder({pair_id:pair,side:'buy',amount:'1',limit_price:'2'}),
  ()=>api.placeConditionalExit({pair_id:pair,order_kind:'take_profit',amount:'1',trigger_price:'2'}),
  ()=>api.placeStopLimitOrder({pair_id:pair,side:'buy',amount:'1',trigger_price:'2',limit_price:'2.1'}),
  ()=>api.placeStopLimitSell({pair_id:pair,amount:'1',trigger_price:'2',limit_price:'1.9'})
 ];
 for(const place of placements)assert.throws(place,/UUID idempotency_key/);
 assert.equal(c.calls.length,0);
 assert.throws(()=>api.placeLimitOrder({pair_id:pair,side:'buy',amount:'1',limit_price:'2',idempotency_key:'not-a-uuid'}),/UUID idempotency_key/);
 assert.equal(c.calls.length,0);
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
 await assert.rejects(api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1',idempotency_key:request}),/reservation rejected/);
 const transport={...denied,rpc:async()=>({data:null,error:new Error('network failure')})};
 await assert.rejects(create(transport).placeLimitOrder({pair_id:pair,side:'sell',amount:'1',limit_price:'2',idempotency_key:'44444444-4444-4444-8444-444444444444'}),/network failure/);
});
test('wallet summary refuses JSON numbers that may have lost PostgreSQL numeric precision',async()=>{
 const numericClient={...client(),rpc:async()=>({data:{balance_usdt:200.12345678901234,reserved_usdt:0,available_usdt:200.12345678901234,over_reserved:false},error:null})};
 await assert.rejects(create(numericClient).getWalletSummary(),/exact decimal string/);
 const exactClient={...client(),rpc:async()=>({data:{balance_usdt:'200.123456789012345678',reserved_usdt:'0',available_usdt:'200.123456789012345678',over_reserved:false},error:null})};
 const summary=await create(exactClient).getWalletSummary();
 assert.equal(summary.balance_usdt,'200.123456789012345678');
 assert.equal(summary.available_usdt,'200.123456789012345678');
});
test('cancellation rejects malformed IDs and unsupported order types before RPC',()=>{
 const c=client(),api=create(c);
 assert.throws(()=>api.cancelOrder({order_id:'not-a-uuid',order_type:'limit'}),/canonical order UUID/);
 assert.throws(()=>api.cancelOrder({order_id:order,order_type:'market'}),/cannot be cancelled/);
 assert.equal(c.calls.length,0);
});



test('live page keeps canonical adapter and bridge dormant until full cutover approval',()=>{
 const fs=require('node:fs'),path=require('node:path');
 const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');
 assert.doesNotMatch(html,/canonical-pair-trading\.js/i);
 assert.doesNotMatch(html,/canonical-pair-ui-bridge\.js/i);
 assert.doesNotMatch(html,/DigiArzCanonicalTrading|DigiArzCanonicalPairUI/);
});
test('canonical UI bridge maps only unique display symbols and preserves exact pair IDs',()=>{
 const rows=pairUI.attach([{symbol:'BTCUSDT'},{symbol:'DUPUSDT'}],[
  {pair_id:pair,display_symbol:'BTCUSDT',base_coingecko_id:'bitcoin',price:'65000.125',quote_fresh:true,tradable:true},
  {pair_id:order,display_symbol:'DUPUSDT',price:'1',quote_fresh:true,tradable:true},
  {pair_id:'33333333-3333-4333-8333-333333333333',display_symbol:'DUPUSDT',price:'1',quote_fresh:true,tradable:true}
 ]);
 assert.equal(rows[0].canonical_pair_id,pair);
 assert.equal(rows[0].canonical_quote_price,'65000.125');
 assert.equal(rows[0].canonical_tradable,true);
 assert.equal(rows[1].canonical_pair_id,null);
 assert.equal(rows[1].canonical_tradable,false);
 assert.equal(rows[1].canonical_identity_ambiguous,true);
});
test('canonical UI bridge fails closed for stale, invalid or missing quotes',()=>{
 const rows=pairUI.attach([{symbol:'STALE'},{symbol:'MISSING'}],[
  {pair_id:pair,display_symbol:'STALE',price:'1',quote_fresh:false,tradable:false},
  {pair_id:order,display_symbol:'MISSING',price:'1e-8',quote_fresh:true,tradable:true}
 ]);
 assert.equal(rows[0].canonical_tradable,false);
 assert.equal(rows[1].canonical_tradable,false);
});
test('order entry requires every shared-ledger and lifecycle integration gate',()=>{
 const entry={canonical_pair_id:pair,canonical_tradable:true,canonical_quote_fresh:true};
 assert.throws(()=>pairUI.assertOrderLifecycleReady(entry,{}),/order lifecycle is not complete/);
 const all=Object.fromEntries(pairUI.requiredLifecycle.map(key=>[key,true]));
 assert.equal(pairUI.assertOrderLifecycleReady(entry,all),pair);
 assert.throws(()=>pairUI.assertOrderLifecycleReady({...entry,canonical_identity_ambiguous:true},all),/fresh, unambiguous/);
});

test('canonical UI bridge rejects invalid pair UUIDs, zero prices and explicitly ambiguous identities',()=>{
 const rows=pairUI.attach([{symbol:'BADID'},{symbol:'ZERO'},{symbol:'AMBIG'}],[
  {pair_id:'not-a-uuid',display_symbol:'BADID',price:'1',quote_fresh:true,tradable:true},
  {pair_id:order,display_symbol:'ZERO',price:'0',quote_fresh:true,tradable:true},
  {pair_id:pair,display_symbol:'AMBIG',price:'1',quote_fresh:true,tradable:true,identity_ambiguous:true}
 ]);
 for(const row of rows)assert.equal(row.canonical_tradable,false);
 assert.equal(rows[0].canonical_pair_id,null);
 assert.equal(rows[2].canonical_identity_ambiguous,true);
});

test('all supported cancellation lifecycles target canonical UUID RPCs only',async()=>{
 const c=client(),api=create(c);
 await api.cancelOrder({order_id:order,order_type:'limit'});
 await api.cancelOrder({order_id:order,order_type:'conditional'});
 await api.cancelOrder({order_id:order,order_type:'stop_limit'});
 assert.deepEqual(c.calls.map(x=>x.name),[
  'cancel_canonical_limit_order',
  'cancel_canonical_conditional_order',
  'cancel_canonical_stop_limit_order'
 ]);
 assert.ok(c.calls.every(x=>x.args.p_order_id===order));
});


function queryClient(tables){
 const calls=[];
 if(!Object.prototype.hasOwnProperty.call(tables,'canonical_provider_asset_mappings')){
  const quotes=tables.canonical_market_quotes||[];
  tables.canonical_provider_asset_mappings=quotes.map((q,i)=>{
   q.mapping_id=q.mapping_id||'fixture-mapping-'+i;
   return {mapping_id:q.mapping_id,pair_id:q.pair_id,provider_key:String(q.provider||'').trim().toLowerCase(),
    provider_asset_id:q.provider_asset_id,network_key:'',status:'verified',reviewed_at:'2026-12-04T00:00:00Z'};
  });
 }
 return {
  calls,
  auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async()=>({data:null,error:null}),
  from(table){
   const state={table,filters:[]};
   const query={
    select(){return query},
    eq(column,value){state.filters.push(row=>row[column]===value);return query},
    in(column,values){state.filters.push(row=>values.includes(row[column]));return query},
    order(){return query},
    range:async(start,end)=>{
     calls.push({table,start,end});
     let rows=(tables[table]||[]).filter(row=>state.filters.every(fn=>fn(row)));
     return {data:rows.slice(start,end+1),error:null};
    }
   };
   return query;
  }
 };
}
test('canonical quote ingestion rejects JSON numbers and preserves exact decimal strings',async()=>{
 const fixedNow=Date.parse('2026-12-04T10:00:00Z');
 const pairRow={pair_id:pair,base_coingecko_id:'bitcoin',quote_asset:'USDT',display_symbol:'BTCUSDT',is_enabled:true};
 const baseTables={
  canonical_demo_pairs:[pairRow],
  crypto_assets:[{coingecko_id:'bitcoin',symbol:'BTC',name:'Bitcoin'}]
 };
 const numeric=create(queryClient({...baseTables,canonical_market_quotes:[{
  pair_id:pair,price:65000.123456789,observed_at:'2026-12-04T09:59:30Z',provider:'CoinGecko',provider_asset_id:'bitcoin'
 }]}),{now:()=>fixedNow});
 const numericRows=await numeric.listEnabledPairs();
 assert.equal(numericRows[0].price,null);
 assert.equal(numericRows[0].tradable,false);
 const exact=create(queryClient({...baseTables,canonical_market_quotes:[{
  pair_id:pair,price:'65000.123456789012345678',observed_at:'2026-12-04T09:59:30Z',provider:'CoinGecko',provider_asset_id:'bitcoin'
 }]}),{now:()=>fixedNow});
 const exactRows=await exact.listEnabledPairs();
 assert.equal(exactRows[0].price,'65000.123456789012345678');
 assert.equal(exactRows[0].tradable,true);
});
test('canonical quote ingestion fails closed for stale, future and mismatched CoinGecko identity',async()=>{
 const fixedNow=Date.parse('2026-12-04T10:00:00Z');
 const pairRow={pair_id:pair,base_coingecko_id:'bitcoin',quote_asset:'USDT',display_symbol:'BTCUSDT',is_enabled:true};
 const cases=[
  {observed_at:'2026-12-04T09:58:00Z',provider:'CoinGecko',provider_asset_id:'bitcoin'},
  {observed_at:'2026-12-04T10:02:00Z',provider:'CoinGecko',provider_asset_id:'bitcoin'},
  {observed_at:'2026-12-04T09:59:30Z',provider:'CoinGecko',provider_asset_id:'not-bitcoin'}
 ];
 for(const quote of cases){
  const api=create(queryClient({
   canonical_demo_pairs:[pairRow],
   canonical_market_quotes:[{pair_id:pair,price:'12.5',...quote}],
   crypto_assets:[{coingecko_id:'bitcoin',symbol:'BTC',name:'Bitcoin'}]
  }),{now:()=>fixedNow,maxQuoteAgeMs:60000});
  const rows=await api.listEnabledPairs();
  assert.equal(rows[0].tradable,false);
  assert.equal(rows[0].price,null);
 }
});


test('canonical quotes require an exact verified provider mapping and support exchange-native IDs',async()=>{
 const fixedNow=Date.parse('2026-12-04T10:00:00Z');
 const pairRow={pair_id:pair,base_coingecko_id:'bitcoin',quote_asset:'USDT',display_symbol:'BTCUSDT',is_enabled:true};
 const quote={mapping_id:'verified-native',pair_id:pair,price:'123.456',observed_at:'2026-12-04T09:59:30Z',provider:'exchange_a',provider_asset_id:'native-42'};
 const mapping={mapping_id:'verified-native',pair_id:pair,provider_key:'exchange_a',provider_asset_id:'native-42',network_key:'network-a',status:'verified',reviewed_at:'2026-12-04T09:00:00Z'};
 const valid=create(queryClient({canonical_demo_pairs:[pairRow],canonical_market_quotes:[quote],canonical_provider_asset_mappings:[mapping],crypto_assets:[{coingecko_id:'bitcoin',symbol:'BTC',name:'Bitcoin'}]}),{now:()=>fixedNow});
 const rows=await valid.listEnabledPairs();
 assert.equal(rows[0].tradable,true);
 assert.equal(rows[0].price,'123.456');
 for(const bad of [
  [],
  [{...mapping,status:'pending',reviewed_at:null}],
  [{...mapping,pair_id:order}],
  [{...mapping,provider_key:'exchange_b'}],
  [{...mapping,provider_asset_id:'other-native'}]
 ]){
  const api=create(queryClient({canonical_demo_pairs:[pairRow],canonical_market_quotes:[quote],canonical_provider_asset_mappings:bad,crypto_assets:[]}),{now:()=>fixedNow});
  const result=await api.listEnabledPairs();
  assert.equal(result[0].tradable,false);
  assert.equal(result[0].price,null);
 }
});

test('canonical decimal transport preserves the full 24-digit precision contract',async()=>{
 const fixedNow=Date.parse('2026-12-04T10:00:00Z');
 const precise='0.123456789012345678901234';
 const pairRow={pair_id:pair,base_coingecko_id:'bitcoin',quote_asset:'USDT',display_symbol:'BTCUSDT',is_enabled:true};
 const api=create(queryClient({
  canonical_demo_pairs:[pairRow],
  canonical_market_quotes:[{pair_id:pair,price:precise,observed_at:'2026-12-04T09:59:30Z',provider:'CoinGecko',provider_asset_id:'bitcoin'}],
  crypto_assets:[{coingecko_id:'bitcoin',symbol:'BTC',name:'Bitcoin'}]
 }),{now:()=>fixedNow});
 const rows=await api.listEnabledPairs();
 assert.equal(rows[0].price,precise);
 assert.equal(rows[0].tradable,true);
 const wallet=create({...client(),rpc:async()=>({data:{
  balance_usdt:precise,reserved_usdt:'0',available_usdt:precise,over_reserved:false
 },error:null})});
 const summary=await wallet.getWalletSummary();
 assert.equal(summary.balance_usdt,precise);
 assert.equal(summary.available_usdt,precise);
 const invalid=create({...client(),rpc:async()=>({data:{
  balance_usdt:'0.1234567890123456789012345',reserved_usdt:'0',available_usdt:'0.1234567890123456789012345',over_reserved:false
 },error:null})});
 await assert.rejects(invalid.getWalletSummary(),/Invalid canonical wallet balance decimal/);
});

test('canonical UI bridge requires every lifecycle gate independently',()=>{
 const entry={canonical_pair_id:pair,canonical_tradable:true,canonical_quote_fresh:true,canonical_identity_ambiguous:false};
 const complete=Object.fromEntries(pairUI.requiredLifecycle.map(key=>[key,true]));
 assert.equal(pairUI.assertOrderLifecycleReady(entry,complete),pair);
 for(const missing of pairUI.requiredLifecycle){
  const readiness={...complete,[missing]:false};
  assert.throws(
   ()=>pairUI.assertOrderLifecycleReady(entry,readiness),
   error=>error.message.includes(missing),
   'must reject when '+missing+' is not ready'
  );
 }
});

test('canonical UI bridge accepts 24 fractional digits and rejects excess precision',()=>{
 const precise='0.123456789012345678901234';
 const tooPrecise='0.1234567890123456789012345';
 const rows=pairUI.attach([{symbol:'PRECISE24'},{symbol:'PRECISE25'}],[
  {pair_id:pair,display_symbol:'PRECISE24',price:precise,quote_fresh:true,tradable:true},
  {pair_id:order,display_symbol:'PRECISE25',price:tooPrecise,quote_fresh:true,tradable:true}
 ]);
 assert.equal(rows[0].canonical_tradable,true);
 assert.equal(rows[0].canonical_quote_price,precise);
 assert.equal(rows[1].canonical_tradable,false);
 assert.equal(rows[1].canonical_quote_price,null);
});


test('canonical catalog pagination and 500-ID quote chunks retain every enabled pair',async()=>{
 const fixedNow=Date.parse('2026-12-04T10:00:00Z');
 const pairs=Array.from({length:501},(_,i)=>{
  const n=String(i+1).padStart(12,'0');
  return {pair_id:'11111111-1111-4111-8111-'+n,base_coingecko_id:'asset-'+n,quote_asset:'USDT',display_symbol:'A'+n,is_enabled:true};
 });
 const quotes=pairs.map(p=>({pair_id:p.pair_id,price:'1.000000000000000000000001',observed_at:'2026-12-04T09:59:30Z',provider:'CoinGecko',provider_asset_id:p.base_coingecko_id}));
 const assets=pairs.map(p=>({coingecko_id:p.base_coingecko_id,symbol:p.display_symbol,name:p.display_symbol}));
 const c=queryClient({canonical_demo_pairs:pairs,canonical_market_quotes:quotes,crypto_assets:assets});
 const api=create(c,{now:()=>fixedNow});
 const rows=await api.listEnabledPairs();
 assert.equal(rows.length,501);
 assert.ok(rows.every(row=>row.tradable===true));
 assert.equal(c.calls.filter(x=>x.table==='canonical_demo_pairs').length,2);
 assert.equal(c.calls.filter(x=>x.table==='canonical_market_quotes').length,3);
 assert.equal(c.calls.filter(x=>x.table==='canonical_provider_asset_mappings').length,3);
 assert.equal(c.calls.filter(x=>x.table==='crypto_assets').length,3);
 assert.deepEqual(c.calls.filter(x=>x.table==='canonical_demo_pairs').map(x=>[x.start,x.end]),[[0,499],[500,999]]);
});



test('quote pagination reads every quote for a pair before selecting the newest verified quote',async()=>{
 const fixedNow=Date.parse('2026-12-04T10:00:00Z');
 const pairRow={pair_id:pair,base_coingecko_id:'bitcoin',quote_asset:'USDT',display_symbol:'BTCUSDT',is_enabled:true};
 const mapping={mapping_id:'single-map',pair_id:pair,provider_key:'exchange_a',provider_asset_id:'native-btc',network_key:'',status:'verified',reviewed_at:'2026-12-04T09:00:00Z'};
 const quotes=Array.from({length:501},(_,i)=>({
  mapping_id:'single-map',pair_id:pair,price:String(i+1),
  observed_at:new Date(Date.parse('2026-12-04T09:50:00Z')+i*1000).toISOString(),
  provider:'exchange_a',provider_asset_id:'native-btc'
 }));
 const c=queryClient({
  canonical_demo_pairs:[pairRow],
  canonical_provider_asset_mappings:[mapping],
  canonical_market_quotes:quotes,
  crypto_assets:[{coingecko_id:'bitcoin',symbol:'BTC',name:'Bitcoin'}]
 });
 const rows=await create(c,{now:()=>fixedNow,maxQuoteAgeMs:15*60*1000}).listEnabledPairs();
 assert.equal(rows[0].price,'501');
 assert.equal(rows[0].tradable,true);
 assert.equal(c.calls.filter(call=>call.table==='canonical_market_quotes').length,2);
});

test('Stop-Limit sell uses its dedicated canonical RPC and exact pair identity',async()=>{
 const c=client(),api=create(c);
 await api.placeStopLimitSell({pair_id:pair,amount:'1.25',trigger_price:'10.5',limit_price:'10.25',idempotency_key:request});
 assert.deepEqual(c.calls,[{
  name:'place_canonical_stop_limit_sell',
  args:{p_pair_id:pair,p_amount:'1.25',p_trigger_price:'10.5',p_limit_price:'10.25',p_idempotency_key:request}
 }]);
 assert.throws(()=>api.placeStopLimitSell({pair_id:'BTCUSDT',amount:'1',trigger_price:'2',limit_price:'1.9'}),/pair_id UUID/);
 assert.equal(c.calls.length,1);
});

test('canonical order RPCs preserve 24 fractional digits and reject excess precision before RPC',async()=>{
 const precise='0.123456789012345678901234';
 const tooPrecise='0.1234567890123456789012345';
 const c=client(),api=create(c);
 await api.placeMarketOrder({pair_id:pair,side:'buy',amount:precise,idempotency_key:request});
 await api.placeLimitOrder({pair_id:pair,side:'sell',amount:precise,limit_price:precise,idempotency_key:'44444444-4444-4444-8444-444444444444'});
 await api.placeConditionalExit({pair_id:pair,order_kind:'take_profit',amount:precise,trigger_price:precise,idempotency_key:'55555555-5555-4555-8555-555555555555'});
 await api.placeStopLimitOrder({pair_id:pair,side:'buy',amount:precise,trigger_price:precise,limit_price:precise,idempotency_key:'66666666-6666-4666-8666-666666666666'});
 assert.deepEqual(c.calls.map(call=>call.args),[
  {p_pair_id:pair,p_side:'buy',p_amount:precise,p_idempotency_key:request},
  {p_pair_id:pair,p_side:'sell',p_amount:precise,p_limit_price:precise,p_idempotency_key:'44444444-4444-4444-8444-444444444444'},
  {p_pair_id:pair,p_order_kind:'take_profit',p_amount:precise,p_trigger_price:precise,p_idempotency_key:'55555555-5555-4555-8555-555555555555'},
  {p_pair_id:pair,p_side:'buy',p_amount:precise,p_trigger_price:precise,p_limit_price:precise,p_idempotency_key:'66666666-6666-4666-8666-666666666666'}
 ]);
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:tooPrecise,idempotency_key:request}),/positive decimal string/);
 assert.throws(()=>api.placeLimitOrder({pair_id:pair,side:'buy',amount:precise,limit_price:tooPrecise,idempotency_key:'44444444-4444-4444-8444-444444444444'}),/positive decimal string/);
 assert.throws(()=>api.placeConditionalExit({pair_id:pair,order_kind:'stop_loss',amount:precise,trigger_price:tooPrecise,idempotency_key:'55555555-5555-4555-8555-555555555555'}),/positive decimal string/);
 assert.throws(()=>api.placeStopLimitOrder({pair_id:pair,side:'sell',amount:precise,trigger_price:precise,limit_price:tooPrecise,idempotency_key:'66666666-6666-4666-8666-666666666666'}),/positive decimal string/);
 assert.equal(c.calls.length,4);
});
