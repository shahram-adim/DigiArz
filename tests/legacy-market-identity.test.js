const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');

const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');
const start=html.indexOf('function attachMarketAssetMetadata(');
const end=html.indexOf('\nasync function loadMarkets',start);
assert.ok(start>=0&&end>start,'market identity adapter must exist');
const adapterSource=html.slice(start,end).replace(/\s*$/,'');
const attach=vm.runInNewContext(adapterSource+'; attachMarketAssetMetadata;');

test('legacy market adapter fails closed when one ticker maps to multiple canonical assets',()=>{
 const rows=attach(
  [{symbol:'ONEUSDT',price:'0.25',source:'legacy',updated_at:'2026-12-02T10:00:00Z'}],
  [
   {pair_symbol:'ONEUSDT',base_coingecko_id:'harmony',is_enabled:true},
   {pair_symbol:'ONEUSDT',base_coingecko_id:'one',is_enabled:true}
  ],
  [
   {coingecko_id:'harmony',name:'Harmony'},
   {coingecko_id:'one',name:'One'}
  ]
 );
 assert.equal(rows.length,1);
 assert.equal(rows[0].identity_ambiguous,true);
 assert.equal(rows[0].coingecko_id,null);
 assert.equal(rows[0].price,null);
 assert.equal(rows[0].source,null);
});

test('legacy market adapter preserves identity for a unique ticker',()=>{
 const rows=attach(
  [{symbol:'BTCUSDT',price:'90000',source:'legacy'}],
  [{pair_symbol:'BTCUSDT',base_coingecko_id:'bitcoin',is_enabled:true}],
  [{coingecko_id:'bitcoin',name:'Bitcoin',image_url:'btc.png'}]
 );
 assert.equal(rows.length,1);
 assert.equal(rows[0].identity_ambiguous,false);
 assert.equal(rows[0].coingecko_id,'bitcoin');
 assert.equal(rows[0].name,'Bitcoin');
});

test('ambiguous market rows never expose a live or stored ticker price',()=>{
 const start=html.indexOf('function getTrustedMarketPrice(');
 const end=html.indexOf('\\nlet marketSparklineObserver',start);
 assert.ok(start>=0&&end>start,'trusted price resolver must exist');
 const source=html.slice(start,end)+'; getTrustedMarketPrice;';
 const resolve=vm.runInNewContext(source);
 assert.equal(resolve({identity_ambiguous:true,price:'123.45'}),null);
});

test('each legacy order-entry function rejects ambiguous ticker identity',()=>{
 const guard='نماد به چند دارایی متفاوت تعلق دارد';
 const names=['trade','placeLimitOrder','placeConditionalExitOrder','placeStopLimitOrder'];
 for(const name of names){
  const start=html.indexOf('async function '+name+'(');
  assert.ok(start>=0,'missing order entry '+name);
  const next=html.indexOf('\\nasync function ',start+20);
  const end=next<0?html.length:next;
  assert.ok(html.slice(start,end).includes(guard),name+' must fail closed on ambiguous ticker');
 }
});
