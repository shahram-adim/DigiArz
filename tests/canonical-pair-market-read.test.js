const test=require('node:test');
const assert=require('node:assert/strict');
const {create}=require('../src/canonical-pair-trading.js');

const now=Date.parse('2026-12-02T12:00:00.000Z');
function queryClient(rows){
  return {
    rpc:async()=>({data:{success:true},error:null}),
    auth:{getUser:async()=>({data:{user:{id:'u1'}},error:null})},
    from(table){
      const query={
        select(){return this;},
        eq(){return this;},
        order(){return this;},
        in(){return this;},
        limit(){return this;},
        then(resolve,reject){
          return Promise.resolve({data:rows[table]||[],error:null}).then(resolve,reject);
        }
      };
      return query;
    }
  };
}

test('canonical market reads keep duplicate display tickers as separate pair identities',async()=>{
  const pairs=[
    {pair_id:'11111111-1111-4111-8111-111111111111',base_coingecko_id:'asset-one',quote_asset:'USDT',display_symbol:'ABCUSDT',is_enabled:true},
    {pair_id:'22222222-2222-4222-8222-222222222222',base_coingecko_id:'asset-two',quote_asset:'USDT',display_symbol:'ABCUSDT',is_enabled:true}
  ];
  const rows=queryClient({
    canonical_demo_pairs:pairs,
    canonical_market_quotes:[
      {pair_id:pairs[0].pair_id,provider:'CoinGecko',provider_asset_id:'asset-one',price:'12.5',observed_at:new Date(now-1000).toISOString()},
      {pair_id:pairs[1].pair_id,provider:'CoinGecko',provider_asset_id:'asset-two',price:'25',observed_at:new Date(now-1000).toISOString()}
    ],
    crypto_assets:[
      {coingecko_id:'asset-one',symbol:'ABC',name:'Asset One'},
      {coingecko_id:'asset-two',symbol:'ABC',name:'Asset Two'}
    ]
  });
  const result=await create(rows,{now:()=>now}).listEnabledPairs();
  assert.equal(result.length,2);
  assert.deepEqual(result.map(x=>x.pair_id),pairs.map(x=>x.pair_id));
  assert.deepEqual(result.map(x=>x.coingecko_id),['asset-one','asset-two']);
  assert.deepEqual(result.map(x=>x.price),['12.5','25']);
  assert.ok(result.every(x=>x.tradable===true&&x.quote_fresh===true));
});

test('canonical market reads fail closed for stale, mismatched, non-finite and non-positive quotes',async()=>{
  const pairs=[
    {pair_id:'11111111-1111-4111-8111-111111111111',base_coingecko_id:'stale',quote_asset:'USDT',display_symbol:'OLDUSDT',is_enabled:true},
    {pair_id:'22222222-2222-4222-8222-222222222222',base_coingecko_id:'wrong-id',quote_asset:'USDT',display_symbol:'WRONGUSDT',is_enabled:true},
    {pair_id:'33333333-3333-4333-8333-333333333333',base_coingecko_id:'infinite',quote_asset:'USDT',display_symbol:'INFUSDT',is_enabled:true},
    {pair_id:'44444444-4444-4444-8444-444444444444',base_coingecko_id:'zero',quote_asset:'USDT',display_symbol:'ZEROUSDT',is_enabled:true}
  ];
  const quotes=[
    {pair_id:pairs[0].pair_id,provider:'CoinGecko',provider_asset_id:'stale',price:'1',observed_at:new Date(now-120001).toISOString()},
    {pair_id:pairs[1].pair_id,provider:'CoinGecko',provider_asset_id:'different-asset',price:'2',observed_at:new Date(now-1000).toISOString()},
    {pair_id:pairs[2].pair_id,provider:'CoinGecko',provider_asset_id:'infinite',price:'Infinity',observed_at:new Date(now-1000).toISOString()},
    {pair_id:pairs[3].pair_id,provider:'CoinGecko',provider_asset_id:'zero',price:'0',observed_at:new Date(now-1000).toISOString()}
  ];
  const client=queryClient({canonical_demo_pairs:pairs,canonical_market_quotes:quotes,crypto_assets:[]});
  const result=await create(client,{now:()=>now}).listEnabledPairs();
  assert.equal(result.length,4);
  assert.ok(result.every(x=>x.tradable===false&&x.quote_fresh===false&&x.price===null));
});
