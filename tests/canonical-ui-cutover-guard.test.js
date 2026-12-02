const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');

const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');

function functionSource(name){
 const start=html.indexOf('async function '+name+'(');
 assert.ok(start>=0,'missing UI function '+name);
 const next=html.indexOf('\nasync function ',start+1);
 return html.slice(start,next<0?html.length:next);
}

test('canonical UI cutover remains atomic: all order entry paths stay on legacy RPC until wallet lifecycle is migrated',()=>{
 const expected=[
  ['trade','execute_demo_trade'],
  ['placeLimitOrder','place_limit_order'],
  ['placeConditionalExitOrder','place_conditional_exit_order'],
  ['placeStopLimitOrder','place_stop_limit_order']
 ];
 for(const [fn,rpc] of expected){
  const source=functionSource(fn);
  assert.match(source,new RegExp("rpc\\(['\\"]"+rpc+"['\\"]"),fn+' must remain on its currently paired legacy lifecycle');
  assert.doesNotMatch(source,/rpc\\(['\\"]place_canonical_|rpc\\(['\\"]cancel_canonical_/,fn+' must not be partially switched to canonical RPC');
 }
});

test('canonical order UI is not enabled while wallet and open-order views still read legacy ledgers',()=>{
 const wallet=functionSource('loadWallet');
 const openOrders=functionSource('loadOpenOrders');
 assert.match(wallet,/from\\(['\\"]wallets['\\"]\\)\\.select\\(['\\"]balance_usdt/);
 assert.match(openOrders,/from\\(['\\"]orders['\\"]\\)/);
 assert.match(openOrders,/get_my_order_reservations/);
 assert.doesNotMatch(wallet,/canonical_asset_balances|canonical_wallet/);
 assert.doesNotMatch(openOrders,/canonical_demo_orders|canonical_order_reservations/);
});
