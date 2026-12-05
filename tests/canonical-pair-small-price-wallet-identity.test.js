'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {create}=require('../src/canonical-pair-trading.js');

const fixedNow=Date.parse('2026-12-04T10:00:00Z');
const pair='11111111-1111-4111-8111-111111111111';

function queryClient(tables){
 const calls=[];
 return {
  calls,
  auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
  rpc:async()=>({data:null,error:null}),
  from(table){
   const filters=[];
   const query={
    select(){return query},
    eq(column,value){filters.push(row=>row[column]===value);return query},
    in(column,values){filters.push(row=>values.includes(row[column]));return query},
    order(){return query},
    range:async(start,end)=>{
     calls.push({table,start,end});
     const rows=(tables[table]||[]).filter(row=>filters.every(fn=>fn(row)));
     return {data:rows.slice(start,end+1),error:null};
    }
   };
   return query;
  }
 };
}

test('canonical quote keeps the smallest supported positive price tradable without Number coercion',async()=>{
 const tiny='0.000000000000000000000001';
 const api=create(queryClient({
  canonical_demo_pairs:[{pair_id:pair,base_coingecko_id:'tiny-coin',quote_asset:'USDT',display_symbol:'TINYUSDT',is_enabled:true}],
  canonical_provider_asset_mappings:[{mapping_id:'tiny-verified-map',pair_id:pair,provider_key:'coingecko',provider_asset_id:'tiny-coin',network_key:'',status:'verified',reviewed_at:'2026-12-04T09:00:00Z'}],
  canonical_market_quotes:[{mapping_id:'tiny-verified-map',pair_id:pair,price:tiny,observed_at:'2026-12-04T09:59:30Z',provider:'CoinGecko',provider_asset_id:'tiny-coin'}],
  crypto_assets:[{coingecko_id:'tiny-coin',symbol:'TINY',name:'Tiny Coin'}]
 }),{now:()=>fixedNow,maxQuoteAgeMs:60000});
 const [row]=await api.listEnabledPairs();
 assert.equal(row.price,tiny);
 assert.equal(row.quote_fresh,true);
 assert.equal(row.tradable,true);
});

test('wallet balances and reservations match by canonical asset ID, never by a colliding ticker',async()=>{
 const api=create(queryClient({
  canonical_asset_balances:[
   {user_id:'u1',coingecko_id:'asset-alpha',balance:'0.000000000000000000000003',updated_at:'2026-12-04T09:00:00Z'},
   {user_id:'u1',coingecko_id:'asset-beta',balance:'2',updated_at:'2026-12-04T09:00:00Z'}
  ],
  canonical_order_reservations:[
   {user_id:'u1',reserved_coingecko_id:'asset-alpha',reserved_asset:'BASE',reserved_amount:'0.000000000000000000000001',consumed_amount:'0',released_amount:'0',status:'reserved'},
   {user_id:'u1',reserved_coingecko_id:'asset-alpha',reserved_asset:'BASE',reserved_amount:'0.000000000000000000000002',consumed_amount:'0.000000000000000000000001',released_amount:'0',status:'partially_consumed'}
  ],
  crypto_assets:[
   {coingecko_id:'asset-alpha',symbol:'DUP',name:'Alpha Asset'},
   {coingecko_id:'asset-beta',symbol:'DUP',name:'Beta Asset'}
  ]
 }));
 const rows=await api.listBalances();
 assert.equal(rows.length,2);
 const alpha=rows.find(row=>row.coingecko_id==='asset-alpha');
 const beta=rows.find(row=>row.coingecko_id==='asset-beta');
 assert.equal(alpha.name,'Alpha Asset');
 assert.equal(alpha.reserved_balance,'0.000000000000000000000002');
 assert.equal(alpha.available_balance,'0.000000000000000000000001');
 assert.equal(beta.name,'Beta Asset');
 assert.equal(beta.reserved_balance,'0');
 assert.equal(beta.available_balance,'2');
});


test('wallet summary safely reports an over-reserved state with zero available balance',async()=>{
 const client=queryClient({});
 client.rpc=async(name)=>({
  data:{
   balance_usdt:'1',
   reserved_usdt:'2',
   available_usdt:'0',
   over_reserved:true
  },
  error:null
 });
 const api=create(client);
 const summary=await api.getWalletSummary();
 assert.equal(summary.balance_usdt,'1');
 assert.equal(summary.reserved_usdt,'2');
 assert.equal(summary.available_usdt,'0');
 assert.equal(summary.over_reserved,true);
});
