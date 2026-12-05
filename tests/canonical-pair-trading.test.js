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
 await api.placeStopLimitOrder({pair_id:pair,side:'buy',amount:'1',trigger_price:'4',limit_price:'4.1'});
 await api.cancelOrder({order_id:order,order_type:'limit'});
 await api.cancelOrder({order_id:order,order_type:'conditional'});
 await api.cancelOrder({order_id:order,order_type:'stop_limit'});
 assert.deepEqual(c.calls.map(x=>x.name),[
  'place_canonical_market_order','place_canonical_limit_order','place_canonical_conditional_exit',
  'place_canonical_stop_limit_sell','place_canonical_stop_limit_order','cancel_canonical_limit_order','cancel_canonical_conditional_order','cancel_canonical_stop_limit_order'
 ]);
 assert.ok(c.calls.every(x=>typeof x.args.p_pair_id==='string'||x.args.p_order_id===order));
 assert.equal(c.calls[0].args.p_pair_id,pair);
});
test('rejects symbol-only order requests and malformed pair ids',async()=>{
 const api=create(fakeClient());
 assert.throws(()=>api.placeMarketOrder({symbol:'ABCUSDT',side:'buy',amount:'1'}),/pair_id UUID/);
 assert.throws(()=>api.placeLimitOrder({pair_id:'ABCUSDT',side:'buy',amount:'1',limit_price:'2'}),/pair_id UUID/);
});
test('order adapter rejects JSON numbers, over-scale decimals and invalid market/limit sides',()=>{
 const api=create(fakeClient());
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:0.1}),/positive decimal string/);
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:'0.1234567890123456789'}),/positive decimal string/);
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'short',amount:'1'}),/Order side must be buy or sell/);
 assert.throws(()=>api.placeLimitOrder({pair_id:pair,side:'hold',amount:'1',limit_price:'2'}),/Order side must be buy or sell/);
});
test('rejects invalid quantities, unsafe numeric notation and unsupported exits',async()=>{
 const api=create(fakeClient());
 assert.throws(()=>api.placeMarketOrder({pair_id:pair,side:'buy',amount:'1e-8'}),/positive decimal/);
 assert.throws(()=>api.placeConditionalExit({pair_id:pair,order_kind:'trailing',amount:'1',trigger_price:'2'}),/Unsupported conditional/);
 assert.throws(()=>api.placeStopLimitSell({pair_id:pair,amount:'0',trigger_price:'2',limit_price:'1'}),/positive decimal/);
 assert.throws(()=>api.placeStopLimitOrder({pair_id:pair,side:'short',amount:'1',trigger_price:'2',limit_price:'1'}),/Stop-Limit side/);
});

test('browser loads and offline shell precaches the canonical adapter',()=>{
 const root=path.resolve(__dirname,'..');
 const html=fs.readFileSync(path.join(root,'index.html'),'utf8');
 const sw=fs.readFileSync(path.join(root,'sw.js'),'utf8');
 assert.ok(html.includes('<script src="./src/canonical-pair-trading.js"></script>'));
 assert.ok(sw.includes("'./src/canonical-pair-trading.js'"));
 assert.match(sw,/digiarz-shell-v59/);
});


test('canonical pair reader keeps duplicate tickers isolated and fails closed on bad quotes',async()=>{
 const now=Date.parse('2026-12-02T10:00:00Z');
 const pairs=[
  {pair_id:'11111111-1111-4111-8111-111111111111',base_coingecko_id:'asset-one',quote_asset:'USDT',display_symbol:'ABCUSDT',is_enabled:true},
  {pair_id:'22222222-2222-4222-8222-222222222222',base_coingecko_id:'asset-two',quote_asset:'USDT',display_symbol:'ABCUSDT',is_enabled:true},
  {pair_id:'33333333-3333-4333-8333-333333333333',base_coingecko_id:'asset-three',quote_asset:'USDT',display_symbol:'XYZUSDT',is_enabled:true},
  {pair_id:'44444444-4444-4444-8444-444444444444',base_coingecko_id:'asset-four',quote_asset:'USDT',display_symbol:'ZEROUSDT',is_enabled:true},
  {pair_id:'55555555-5555-4555-8555-555555555555',base_coingecko_id:'asset-five',quote_asset:'USDT',display_symbol:'EXPUSDT',is_enabled:true}
 ];
 const quotes=[
  {pair_id:pairs[0].pair_id,price:'1.25',observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',provider_asset_id:'asset-one'},
  {pair_id:pairs[1].pair_id,price:'8.75',observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',provider_asset_id:'asset-two'},
  {pair_id:pairs[2].pair_id,price:'3',observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',provider_asset_id:'wrong-id'},
  {pair_id:pairs[3].pair_id,price:'0',observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',provider_asset_id:'asset-four'},
  {pair_id:pairs[4].pair_id,price:'1e-8',observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',provider_asset_id:'asset-five'}
 ];
 const assets=pairs.map((p,i)=>({coingecko_id:p.base_coingecko_id,symbol:'ABC',name:'Asset '+i,image_url:null}));
 const rows={canonical_demo_pairs:pairs,canonical_market_quotes:quotes,crypto_assets:assets};
 const client={
  from(table){
   let data=rows[table]||[];
   const q={
    select(){return q},eq(){return q},order(){return q},limit(){return q},
    in(){return q},
    then(resolve,reject){return Promise.resolve({data,error:null}).then(resolve,reject)}
   };
   return q;
  },
  rpc:async()=>({data:{success:true},error:null})
 };
 const result=await create(client,{now:()=>now}).listEnabledPairs();
 assert.equal(result.length,5);
 assert.deepEqual(result.slice(0,2).map(x=>x.pair_id),[pairs[0].pair_id,pairs[1].pair_id]);
 assert.deepEqual(result.slice(0,2).map(x=>x.price),['1.25','8.75']);
 assert.deepEqual(result.slice(0,2).map(x=>x.tradable),[true,true]);
 assert.equal(result[2].price,null);
 assert.equal(result[2].tradable,false);
 assert.equal(result[3].price,null);
 assert.equal(result[3].tradable,false);
 assert.equal(result[4].price,null);
 assert.equal(result[4].tradable,false);
});


test('canonical pair reader marks duplicate display symbols non-tradable for ticker-keyed UI',async()=>{
 const now=Date.parse('2026-12-02T10:00:00Z');
 const pairs=[
  {pair_id:'11111111-1111-4111-8111-111111111111',base_coingecko_id:'asset-one',quote_asset:'USDT',display_symbol:'SAMEUSDT',is_enabled:true},
  {pair_id:'22222222-2222-4222-8222-222222222222',base_coingecko_id:'asset-two',quote_asset:'USDT',display_symbol:'SAMEUSDT',is_enabled:true},
  {pair_id:'33333333-3333-4333-8333-333333333333',base_coingecko_id:'asset-three',quote_asset:'USDT',display_symbol:'UNIQUEUSDT',is_enabled:true}
 ];
 const quotes=pairs.map(p=>({pair_id:p.pair_id,price:'2',observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',provider_asset_id:p.base_coingecko_id}));
 const rows={canonical_demo_pairs:pairs,canonical_market_quotes:quotes,crypto_assets:pairs.map(p=>({coingecko_id:p.base_coingecko_id,symbol:'SAME',name:p.base_coingecko_id}))};
 const client={from(table){const data=rows[table]||[];const q={select(){return q},eq(){return q},order(){return q},limit(){return q},in(){return q},then(resolve,reject){return Promise.resolve({data,error:null}).then(resolve,reject)}};return q},rpc:async()=>({data:{success:true},error:null})};
 const result=await create(client,{now:()=>now}).listEnabledPairs();
 assert.deepEqual(result.map(x=>x.identity_ambiguous),[true,true,false]);
 assert.deepEqual(result.map(x=>x.ticker_safe),[false,false,true]);
 assert.deepEqual(result.map(x=>x.tradable),[true,true,true]);
 assert.deepEqual(result.map(x=>x.price),['2','2','2']);
});

test('canonical pair resolver rejects ambiguous tickers but permits explicit pair_id selection',async()=>{
 const now=Date.parse('2026-12-02T10:00:00Z');
 const pairs=[
  {pair_id:'11111111-1111-4111-8111-111111111111',base_coingecko_id:'asset-one',quote_asset:'USDT',display_symbol:'SAMEUSDT',is_enabled:true},
  {pair_id:'22222222-2222-4222-8222-222222222222',base_coingecko_id:'asset-two',quote_asset:'USDT',display_symbol:'SAMEUSDT',is_enabled:true},
  {pair_id:'33333333-3333-4333-8333-333333333333',base_coingecko_id:'asset-three',quote_asset:'USDT',display_symbol:'UNIQUEUSDT',is_enabled:true}
 ];
 const quotes=pairs.map(p=>({pair_id:p.pair_id,price:'2.5',observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',provider_asset_id:p.base_coingecko_id}));
 const rows={canonical_demo_pairs:pairs,canonical_market_quotes:quotes,crypto_assets:pairs.map(p=>({coingecko_id:p.base_coingecko_id,symbol:'SAME',name:p.base_coingecko_id}))};
 const client={from(table){const data=rows[table]||[];const q={select(){return q},eq(){return q},order(){return q},limit(){return q},in(){return q},then(resolve,reject){return Promise.resolve({data,error:null}).then(resolve,reject)}};return q},rpc:async()=>({data:{success:true},error:null})};
 const api=create(client,{now:()=>now});
 await assert.rejects(api.resolveTradablePair('SAMEUSDT'),/ambiguous/);
 const explicit=await api.getTradablePairById(pairs[0].pair_id);
 assert.equal(explicit.pair_id,pairs[0].pair_id);
 assert.equal(explicit.tradable,true);
 assert.equal(explicit.ticker_safe,false);
 const unique=await api.resolveTradablePair('uniqueusdt');
 assert.equal(unique.pair_id,pairs[2].pair_id);
 await assert.rejects(api.getTradablePairById('44444444-4444-4444-8444-444444444444'),/not uniquely enabled/);
});

test('canonical balances expose exact available amounts after open reservations',async()=>{
 const client={
  auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async()=>({data:{success:true},error:null}),
  from(table){
   const data=table==='canonical_asset_balances'?[{coingecko_id:'coin-a',balance:'10.123456789012345678',updated_at:'2026-12-02T10:00:00Z'}]
    :table==='crypto_assets'?[{coingecko_id:'coin-a',symbol:'AAA',name:'Asset A',image_url:null}]
    :table==='canonical_order_reservations'?[
      {reserved_coingecko_id:'coin-a',reserved_asset:'BASE',reserved_amount:'3.000000000000000001',consumed_amount:'1.000000000000000001',released_amount:'0.5',status:'reserved'},
      {reserved_coingecko_id:'coin-a',reserved_asset:'BASE',reserved_amount:'2.25',consumed_amount:'0.25',released_amount:'0.5',status:'reserved'}
     ]:[];
   const q={select(){return q},eq(){return q},order(){return q},in(){return q},then(resolve,reject){return Promise.resolve({data,error:null}).then(resolve,reject)}};
   return q;
  }
 };
 const result=await create(client).listBalances();
 assert.equal(result[0].reserved_balance,'3');
 assert.equal(result[0].available_balance,'7.123456789012345678');
});
test('canonical balances fail closed if reservations exceed balance or are malformed',async()=>{
 const client={
  auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async()=>({data:{success:true},error:null}),
  from(table){
   const data=table==='canonical_asset_balances'?[{coingecko_id:'coin-a',balance:'1'}]
    :table==='canonical_order_reservations'?[{reserved_coingecko_id:'coin-a',reserved_asset:'BASE',reserved_amount:'2',consumed_amount:'0',released_amount:'0',status:'reserved'}]:[];
   const q={select(){return q},eq(){return q},order(){return q},in(){return q},then(resolve,reject){return Promise.resolve({data,error:null}).then(resolve,reject)}};
   return q;
  }
 };
 await assert.rejects(create(client).listBalances(),/reserved balance exceeds/);
});

test('shared wallet summary adapter validates exact total, reserved and available USDT',async()=>{
 const client={from(){throw new Error('No table query expected')},rpc:async(name,args)=>{
  assert.equal(name,'get_my_demo_wallet_summary');assert.deepEqual(args,{});
  return {data:{balance_usdt:'100.000000000000000001',reserved_usdt:'30.000000000000000001',available_usdt:'70',over_reserved:false},error:null};
 }};
 const summary=await create(client).getWalletSummary();
 assert.equal(summary.balance_usdt,'100.000000000000000001');
 assert.equal(summary.reserved_usdt,'30.000000000000000001');
 assert.equal(summary.available_usdt,'70');
});

test('shared wallet summary adapter fails closed on inconsistent or over-reserved totals',async()=>{
 for(const data of [
  {balance_usdt:'100',reserved_usdt:'30',available_usdt:'71',over_reserved:false},
  {balance_usdt:'100',reserved_usdt:'101',available_usdt:'-1',over_reserved:true}
 ]){
  const api=create({from(){throw new Error('No table query expected')},rpc:async()=>({data,error:null})});
  await assert.rejects(api.getWalletSummary(),/reservation invariant|Invalid canonical available USDT decimal/);
 }
});



test('canonical decimal readers reject JSON numbers instead of silently stringifying rounded values',async()=>{
 const walletApi=create({from(){throw new Error('No table query expected')},rpc:async()=>({
  data:{balance_usdt:100,reserved_usdt:0,available_usdt:100,over_reserved:false},error:null
 })});
 await assert.rejects(walletApi.getWalletSummary(),/must be returned as an exact decimal string/);
 const client={
  auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async()=>({data:{success:true},error:null}),
  from(table){
   const data=table==='canonical_asset_balances'?[{coingecko_id:'coin-a',balance:1,updated_at:'2026-12-04T10:00:00Z'}]:[];
   const q={select(){return q},eq(){return q},order(){return q},in(){return q},then(resolve,reject){return Promise.resolve({data,error:null}).then(resolve,reject)}};
   return q;
  }
 };
 await assert.rejects(create(client).listBalances(),/must be returned as an exact decimal string/);
});

test('canonical lifecycle readers return pair-linked orders, conditional exits and Stop-Limit parent/child state',async()=>{
 const parent='22222222-2222-4222-8222-222222222222';
 const child='33333333-3333-4333-8333-333333333333';
 const rows={
  canonical_demo_orders:[
   {id:parent,pair_id:pair,base_coingecko_id:'coin-a',display_symbol:'AAAUSDT',side:'sell',order_type:'stop_limit',amount:'2',price:'4',filled_amount:'0',remaining_amount:'2',status:'pending',created_at:'2026-12-02T10:00:00Z'},
   {id:child,pair_id:pair,base_coingecko_id:'coin-a',display_symbol:'AAAUSDT',side:'sell',order_type:'limit',amount:'2',price:'4',filled_amount:'1',remaining_amount:'1',status:'partially_filled',created_at:'2026-12-02T10:01:00Z'}
  ],
  canonical_conditional_orders:[
   {id:'44444444-4444-4444-8444-444444444444',order_id:parent,user_id:'u1',pair_id:pair,base_coingecko_id:'coin-a',order_kind:'take_profit',side:'sell',trigger_price:'5',amount:'2',status:'pending',execution_order_id:null,created_at:'2026-12-02T10:00:00Z'}
  ],
  canonical_stop_limit_orders:[
   {id:'55555555-5555-4555-8555-555555555555',parent_order_id:parent,user_id:'u1',pair_id:pair,base_coingecko_id:'coin-a',side:'sell',trigger_price:'4.5',limit_price:'4',amount:'2',child_order_id:child,status:'child_pending',created_at:'2026-12-02T10:00:00Z'}
  ]
 };
 const client={
  auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async()=>({data:{success:true},error:null}),
  from(table){
   const data=rows[table]||[];
   const q={select(){return q},eq(){return q},in(){return q},order(){return q},limit(){return q},then(resolve,reject){return Promise.resolve({data,error:null}).then(resolve,reject)}};
   return q;
  }
 };
 const api=create(client);
 const [open,all,conditional,stop]=await Promise.all([
  api.listOpenOrders(),api.listAllOrders(),api.listConditionalOrders(),api.listStopLimitOrders()
 ]);
 assert.equal(open[0].order_type,'stop_limit');
 assert.equal(all.length,2);
 assert.equal(conditional[0].pair_id,pair);
 assert.equal(conditional[0].display_symbol,'AAAUSDT');
 assert.equal(conditional[0].status,'pending');
 assert.equal(stop[0].parent_order.id,parent);
 assert.equal(stop[0].child_order.id,child);
 assert.equal(stop[0].child_order.remaining_amount,'1');
});


test('canonical balance reservation grouping excludes quote-side holds and isolates each asset',async()=>{
 const rows={
  canonical_asset_balances:[{coingecko_id:'coin-a',balance:'8'},{coingecko_id:'coin-b',balance:'5'}],
  crypto_assets:[{coingecko_id:'coin-a',symbol:'AAA',name:'Asset A'},{coingecko_id:'coin-b',symbol:'BBB',name:'Asset B'}],
  canonical_order_reservations:[
   {reserved_coingecko_id:'coin-a',reserved_asset:'BASE',reserved_amount:'3',consumed_amount:'1',released_amount:'0',status:'reserved'},
   {reserved_coingecko_id:'coin-a',reserved_asset:'QUOTE',reserved_amount:'20',consumed_amount:'0',released_amount:'0',status:'reserved'},
   {reserved_coingecko_id:'coin-b',reserved_asset:'BASE',reserved_amount:'2',consumed_amount:'0.5',released_amount:'0.5',status:'reserved'}
  ]
 };
 const client={auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},rpc:async()=>({data:{success:true},error:null}),from(table){const data=rows[table]||[];const q={select(){return q},eq(){return q},order(){return q},in(){return q},then(resolve,reject){return Promise.resolve({data,error:null}).then(resolve,reject)}};return q}};
 const balances=await create(client).listBalances();
 assert.deepEqual(balances.map(x=>[x.coingecko_id,x.reserved_balance,x.available_balance]),[
  ['coin-a','2','6'],['coin-b','1','4']
 ]);
});


test('canonical pair reader paginates beyond the Supabase 1000-row response ceiling',async()=>{
 const now=Date.parse('2026-12-03T10:00:00Z'),count=1205;
 const pairs=Array.from({length:count},(_,i)=>({
  pair_id:'pair-'+String(i).padStart(4,'0'),
  base_coingecko_id:'asset-'+String(i).padStart(4,'0'),
  quote_asset:'USDT',
  display_symbol:'ASSET'+String(i).padStart(4,'0')+'USDT',
  is_enabled:true
 }));
 const quotes=pairs.map(p=>({
  pair_id:p.pair_id,price:String(1000+Number(p.pair_id.slice(-4))),
  observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',
  provider_asset_id:p.base_coingecko_id
 }));
 const assets=pairs.map(p=>({
  coingecko_id:p.base_coingecko_id,symbol:p.display_symbol.replace('USDT',''),
  name:p.base_coingecko_id,image_url:null
 }));
 const tables={canonical_demo_pairs:pairs,canonical_market_quotes:quotes,crypto_assets:assets};
 const client={
  from(table){
   let rows=tables[table]||[];
   const q={
    select(){return q},
    eq(key,value){rows=rows.filter(row=>row[key]===value);return q},
    in(key,values){const set=new Set(values);rows=rows.filter(row=>set.has(row[key]));return q},
    order(key){rows=[...rows].sort((a,b)=>String(a[key]??'').localeCompare(String(b[key]??'')));return q},
    range(start,end){rows=rows.slice(start,end+1);return q},
    then(resolve,reject){return Promise.resolve({data:rows,error:null}).then(resolve,reject)}
   };
   return q;
  },
  rpc:async()=>({data:{success:true},error:null})
 };
 const result=await create(client,{now:()=>now}).listEnabledPairs();
 assert.equal(result.length,count);
 assert.equal(result[0].pair_id,'pair-0000');
 assert.equal(result[count-1].pair_id,'pair-1204');
 assert.equal(result[count-1].tradable,true);
 assert.equal(result[count-1].price,'2204');
 assert.equal(result[count-1].base_coingecko_id,'asset-1204');
});


test('duplicate display symbols split across pagination pages remain ambiguous on both rows',async()=>{
 const now=Date.parse('2026-12-03T10:00:00Z');
 const pairs=Array.from({length:501},(_,i)=>({
  pair_id:'pair-'+String(i).padStart(4,'0'),
  base_coingecko_id:'asset-'+String(i).padStart(4,'0'),
  quote_asset:'USDT',
  display_symbol:i>=499?'ZZZUSDT':'ASSET'+String(i).padStart(4,'0')+'USDT',
  is_enabled:true
 }));
 const quotes=pairs.map(p=>({pair_id:p.pair_id,price:'1.25',observed_at:new Date(now-1000).toISOString(),provider:'CoinGecko',provider_asset_id:p.base_coingecko_id}));
 const assets=pairs.map(p=>({coingecko_id:p.base_coingecko_id,symbol:'ASSET',name:p.base_coingecko_id}));
 const tables={canonical_demo_pairs:pairs,canonical_market_quotes:quotes,crypto_assets:assets};
 const client={
  from(table){
   let rows=tables[table]||[],sorters=[];
   const q={
    select(){return q},
    eq(key,value){rows=rows.filter(row=>row[key]===value);return q},
    in(key,values){const set=new Set(values);rows=rows.filter(row=>set.has(row[key]));return q},
    order(key){sorters.push(key);return q},
    range(start,end){rows=[...rows].sort((a,b)=>{for(const key of sorters){const cmp=String(a[key]??'').localeCompare(String(b[key]??''));if(cmp)return cmp}return 0}).slice(start,end+1);return q},
    then(resolve,reject){return Promise.resolve({data:rows,error:null}).then(resolve,reject)}
   };
   return q;
  },
  rpc:async()=>({data:{success:true},error:null})
 };
 const result=await create(client,{now:()=>now}).listEnabledPairs();
 assert.equal(result.length,501);
 const duplicates=result.filter(row=>row.display_symbol==='ZZZUSDT');
 assert.equal(duplicates.length,2);
 assert.deepEqual(duplicates.map(row=>row.identity_ambiguous),[true,true]);
 assert.deepEqual(duplicates.map(row=>row.ticker_safe),[false,false]);
 assert.deepEqual(duplicates.map(row=>row.tradable),[true,true]);
});


test('canonical balances paginate beyond the Supabase 1000-row response ceiling',async()=>{
 const count=1205;
 const balances=Array.from({length:count},(_,i)=>({user_id:'u1',coingecko_id:'coin-'+String(i).padStart(4,'0'),balance:String(i+1),updated_at:'2026-12-03T10:00:00Z'}));
 const assets=balances.map(row=>({coingecko_id:row.coingecko_id,symbol:'C'+row.coingecko_id.slice(-4),name:row.coingecko_id,image_url:null}));
 const tables={canonical_asset_balances:balances,crypto_assets:assets,canonical_order_reservations:[]};
 const client={
  auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async()=>({data:{success:true},error:null}),
  from(table){
   let rows=tables[table]||[];
   const q={
    select(){return q},
    eq(key,value){rows=rows.filter(row=>row[key]===value);return q},
    in(key,values){const set=new Set(values);rows=rows.filter(row=>set.has(row[key]));return q},
    order(key){rows=[...rows].sort((x,y)=>String(x[key]??'').localeCompare(String(y[key]??'')));return q},
    range(start,end){rows=rows.slice(start,end+1);return q},
    then(resolve,reject){return Promise.resolve({data:rows,error:null}).then(resolve,reject)}
   };
   return q;
  }
 };
 const result=await create(client).listBalances();
 assert.equal(result.length,count);
 assert.equal(result[0].coingecko_id,'coin-0000');
 assert.equal(result[count-1].coingecko_id,'coin-1204');
 assert.equal(result[count-1].available_balance,'1205');
});


test('every canonical order-entry type rejects ticker-only identity before calling Supabase',()=>{
 const api=create(fakeClient());
 assert.throws(()=>api.placeMarketOrder({symbol:'AAAUSDT',side:'buy',amount:'1'}),/pair_id UUID/);
 assert.throws(()=>api.placeLimitOrder({symbol:'AAAUSDT',side:'buy',amount:'1',limit_price:'2'}),/pair_id UUID/);
 assert.throws(()=>api.placeConditionalExit({symbol:'AAAUSDT',order_kind:'take_profit',amount:'1',trigger_price:'2'}),/pair_id UUID/);
 assert.throws(()=>api.placeStopLimitOrder({symbol:'AAAUSDT',side:'buy',amount:'1',trigger_price:'2',limit_price:'2.1'}),/pair_id UUID/);
 assert.throws(()=>api.cancelOrder({order_id:'AAAUSDT',order_type:'limit'}),/canonical order UUID/);
});


test('browser legacy order-entry paths fail closed when a canonical pair_id is present',()=>{
 const root=path.resolve(__dirname,'..');
 const html=fs.readFileSync(path.join(root,'index.html'),'utf8');
 const sections=[
  ['trade(side)','let orderBookTimer',"execute_demo_trade"],
  ['placeLimitOrder()','placeConditionalExitOrder()',"place_limit_order"],
  ['placeConditionalExitOrder()','loadConditionalOrders()',"place_conditional_exit_order"],
  ['placeStopLimitOrder()','loadStopLimitOrders()',"place_stop_limit_order"]
 ];
 for(const [start,end,rpcName] of sections){
  const from=html.indexOf('async function '+start);
  const to=html.indexOf(end,from+1);
  assert.notEqual(from,-1,'missing '+start);
  assert.notEqual(to,-1,'missing section boundary '+end);
  const body=html.slice(from,to);
  const guard=body.indexOf('assertLegacyTickerOrderPath(marketEntry)');
  const rpc=body.indexOf("supabaseClient.rpc('"+rpcName+"'");
  assert.notEqual(guard,-1,'legacy order path must guard canonical pair identity: '+start);
  assert.notEqual(rpc,-1,'missing legacy RPC in '+start);
  assert.ok(guard<rpc,'canonical pair guard must run before legacy RPC: '+start);
 }
 assert.match(html,/function assertLegacyTickerOrderPath\(marketEntry\)/);
});
