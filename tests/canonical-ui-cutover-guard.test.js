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
  assert.match(source,new RegExp("rpc\\(['\"]"+rpc+"['\"]"),fn+' must remain on its currently paired legacy lifecycle');
  assert.doesNotMatch(source,/rpc\(['"]place_canonical_|rpc\(['"]cancel_canonical_/,fn+' must not be partially switched to canonical RPC');
 }
});

test('canonical order UI is not enabled while wallet and open-order views still read legacy ledgers',()=>{
 const wallet=functionSource('loadWallet');
 const openOrders=functionSource('loadOpenOrders');
 assert.match(wallet,/from\(['"]wallets['"]\)\.select\(['"]balance_usdt/);
 assert.match(openOrders,/from\(['"]orders['"]\)/);
 assert.match(openOrders,/get_my_order_reservations/);
 assert.doesNotMatch(wallet,/canonical_asset_balances|canonical_wallet/);
 assert.doesNotMatch(openOrders,/canonical_demo_orders|canonical_order_reservations/);
});

test('canonical and legacy reservations cannot share the same wallet until one cross-ledger availability gate exists',()=>{
 const canonicalEntry=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_canonical_demo_order_entry_v1.sql'),'utf8');
 const canonicalWorker=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_canonical_limit_worker_v1.sql'),'utf8');
 const liveSnapshot=fs.readFileSync(path.join(__dirname,'..','supabase','tests','fixtures','live_production_function_snapshot_2026-12-02.sql'),'utf8');
 assert.match(canonicalEntry,/canonical_order_reservations/,'canonical entry must use its own reservation ledger');
 assert.match(canonicalEntry,/wallets[\s\S]{0,500}balance_usdt|balance_usdt[\s\S]{0,500}wallets/,'canonical entry must be checked against the shared USDT wallet');
 assert.match(canonicalWorker,/canonical_order_reservations/,'canonical worker must consume canonical reservations');
 assert.match(canonicalWorker,/UPDATE public\.wallets[\s\S]{0,300}balance_usdt/,'canonical worker debits the same USDT wallet');
 assert.match(liveSnapshot,/public\.order_reservations/,'legacy order engine keeps its separate reservation ledger');
 assert.match(liveSnapshot,/UPDATE public\.wallets[\s\S]{0,300}balance_usdt/,'legacy worker debits the same USDT wallet');
});


test('canonical UI cutover also waits for legacy cancellation and history views',()=>{
 const cancelPaths=[
  ['cancelLimitOrder','cancel_limit_order'],
  ['cancelConditionalExitOrder','cancel_conditional_exit_order'],
  ['cancelStopLimitOrder','cancel_stop_limit_order']
 ];
 for(const [fn,rpc] of cancelPaths){
  const source=functionSource(fn);
  assert.match(source,new RegExp("rpc\\(['\"]"+rpc+"['\"]"),fn+' must remain paired with its current legacy reservation lifecycle');
  assert.doesNotMatch(source,/rpc\(['"]cancel_canonical_/,fn+' must not switch cancellation independently');
 }
 const history=functionSource('loadHistory');
 const allOrders=functionSource('loadAllOrders');
 assert.match(history,/from\(['"]trades['"]\)/,'history still reads the legacy trades ledger');
 assert.doesNotMatch(history,/canonical_demo_trades/,'canonical trades must not appear before atomic UI cutover');
 assert.match(allOrders,/from\(['"]orders['"]\)/,'order history still reads legacy orders');
 assert.doesNotMatch(allOrders,/canonical_demo_orders/,'canonical orders must not appear before atomic UI cutover');
});
