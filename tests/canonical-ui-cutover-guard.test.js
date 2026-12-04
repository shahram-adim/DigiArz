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


test('canonical order UI stays fail-closed until shared USDT escrow is implemented end-to-end',()=>{
 const entry=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_canonical_demo_order_entry_v1.sql'),'utf8');
 const worker=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_canonical_limit_worker_v1.sql'),'utf8');
 const stop=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_canonical_stop_limit_buy_v2.sql'),'utf8');
 const market=entry.slice(entry.indexOf('CREATE OR REPLACE FUNCTION public.place_canonical_market_order'),entry.indexOf('CREATE OR REPLACE FUNCTION public.place_canonical_limit_order'));
 const limit=entry.slice(entry.indexOf('CREATE OR REPLACE FUNCTION public.place_canonical_limit_order'),entry.indexOf('CREATE OR REPLACE FUNCTION public.cancel_canonical_limit_order'));
 const cancel=entry.slice(entry.indexOf('CREATE OR REPLACE FUNCTION public.cancel_canonical_limit_order'));
 const buyWorker=worker.slice(worker.indexOf("IF v_order.side='buy' THEN"),worker.indexOf('ELSE',worker.indexOf("IF v_order.side='buy' THEN")));
 const stopPlace=stop.slice(stop.indexOf('CREATE OR REPLACE FUNCTION public.place_canonical_stop_limit_order'),stop.indexOf('-- Backward-compatible sell-only entry point'));
 const stopWorker=stop.slice(stop.indexOf('CREATE OR REPLACE FUNCTION public.process_canonical_stop_limit_orders'));
 const escrowReady=
  /FROM public\.order_reservations/.test(market)&&
  /FROM public\.order_reservations/.test(limit)&&
  /balance_usdt\s*=\s*balance_usdt\s*-\s*v_required/.test(limit)&&
  /balance_usdt\s*=\s*balance_usdt\s*\+/.test(cancel)&&
  !/UPDATE public\.wallets\s+SET balance_usdt=balance_usdt-v_quote_delta/.test(buyWorker)&&
  /balance_usdt\s*=\s*balance_usdt\s*-\s*v_required/.test(stopPlace)&&
  /FROM public\.order_reservations/.test(stopPlace);
 const orderEntryFunctions=['trade','placeLimitOrder','placeConditionalExitOrder','placeStopLimitOrder'];
 if(!escrowReady){
  for(const fn of orderEntryFunctions){
   const source=functionSource(fn);
   assert.doesNotMatch(source,/rpc\(['"]place_canonical_|rpc\(['"]cancel_canonical_/,fn+' must not activate canonical trading before the shared USDT escrow gate passes');
  }
  assert.match(stopWorker,/UPDATE public\.canonical_order_reservations/,'Stop-Limit worker must retain reservation state while cutover is blocked');
 }
});

test('shared wallet summary is authenticated-only and reports both reservation ledgers',()=>{
 const sql=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_shared_usdt_escrow_legacy_compat_v1.sql'),'utf8');
 const integration=fs.readFileSync(path.join(__dirname,'..','supabase','tests','shared_usdt_escrow_legacy_integration.sql'),'utf8');
 const summary=sql.slice(sql.indexOf('CREATE OR REPLACE FUNCTION public.get_my_demo_wallet_summary'));
 assert.match(summary,/private\.demo_usdt_outstanding_reservations\(v_uid\)/);
 assert.match(summary,/balance_usdt/);
 assert.match(summary,/reserved_usdt/);
 assert.match(summary,/available_usdt/);
 assert.match(summary,/over_reserved/);
 assert.match(summary,/REVOKE ALL ON FUNCTION public\.get_my_demo_wallet_summary\(\) FROM PUBLIC, anon/);
 assert.match(summary,/GRANT EXECUTE ON FUNCTION public\.get_my_demo_wallet_summary\(\) TO authenticated/);
 assert.doesNotMatch(summary,/GRANT EXECUTE ON FUNCTION private\.demo_usdt_outstanding_reservations/);
 assert.match(integration,/wallet_summary_acl/);
 assert.match(integration,/over-reserved wallet/);
});


test('pair identity remains fail-closed for duplicate tickers and stale canonical quotes',()=>{
 const market=html.slice(html.indexOf('function attachCanonicalPairIdentity('),html.indexOf('async function loadMarkets('));
 assert.match(market,/matches\.length!==1/,'a ticker must never select an arbitrary canonical pair');
 assert.match(market,/canonical_pair_id:ambiguous\?null:pair\.pair_id/,'ambiguous identities must not expose a pair id');
 assert.match(market,/canonical_quote_fresh:fresh&&!ambiguous/,'stale quotes must not be marked tradable');
 assert.match(market,/canonical_tradable:fresh&&!ambiguous/,'stale quotes must fail closed');
 const chart=html.slice(html.indexOf('function openChart('),html.indexOf('\nasync function fetchBinanceResponse'));
 assert.match(chart,/function openChart\(symbol\)/,'the live chart is still ticker-addressed and must be included in the eventual atomic cutover');
 assert.match(chart,/chartPairRows.length===1/,'chart trade buttons must require exactly one market row for the ticker');
 assert.match(chart,/!chartPairRows\[0\]\.identity_ambiguous/,'chart trade buttons must stay disabled for ambiguous canonical identity');
 assert.doesNotMatch(chart,/pair_id/,'do not claim chart identity is migrated while it is still ticker-only');
 assert.match(chart,/atomicCanonicalTradingCutoverReady=false/,'chart order entry must remain disabled until the atomic wallet/order/history cutover is approved and complete');
 assert.match(chart,/atomicCanonicalTradingCutoverReady&&chartPairRows.length===1&&!!chartPairRows\[0\]\.canonical_pair_id/,'chart entry must require a unique canonical pair identity after cutover');
});

test('canonical adapter exposes pair_id-only trading and explicit canonical lifecycle reads',()=>{
 const adapter=fs.readFileSync(path.join(__dirname,'..','src','canonical-pair-trading.js'),'utf8');
 assert.match(adapter,/function pairId\(value\)[\s\S]{0,180}canonical pair_id UUID is required/);
 for(const rpc of ['place_canonical_market_order','place_canonical_limit_order','place_canonical_conditional_exit','place_canonical_stop_limit_order']){
  assert.ok(adapter.includes("'"+rpc+"'"),'missing canonical RPC adapter '+rpc);
 }
 for(const read of ['listEnabledPairs','getWalletSummary','listBalances','listOpenOrders','listHistory','cancelOrder']){
  assert.match(adapter,new RegExp('\\b'+read+'\\b'),'missing canonical lifecycle adapter '+read);
 }
 assert.match(adapter,/get_my_demo_wallet_summary/);
 assert.match(adapter,/canonical_demo_orders/);
 assert.match(adapter,/canonical_demo_trades/);
});


test('canonical sell cutover remains blocked until legacy ticker balances and reservations are identity-reconciled',()=>{
 const entry=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_canonical_demo_order_entry_v1.sql'),'utf8');
 const worker=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_canonical_limit_worker_v1.sql'),'utf8');
 const stop=fs.readFileSync(path.join(__dirname,'..','supabase','drafts','2026-12-02_canonical_conditional_stoplimit_v1.sql'),'utf8');
 const legacy=fs.readFileSync(path.join(__dirname,'..','supabase','tests','fixtures','live_production_function_snapshot_2026-12-02.sql'),'utf8');

 // The legacy ledger identifies base holdings by ticker text; canonical sells
 // identify them by CoinGecko ID. No safe join exists for collisions or
 // unverified historical aliases, so a canonical-only balance check is not
 // sufficient to authorize a sell-side UI cutover.
 // This artifact is a function-body snapshot, not a table-DDL dump. Assert the
 // actual legacy write/read contract it captures: balances and reservations
 // are keyed by the free-form asset ticker column.
 assert.match(legacy,/INSERT INTO public\.asset_balances\s*\([\s\S]{0,120}?\buser_id\s*,\s*asset\s*,/);
 assert.match(legacy,/INSERT INTO public\.order_reservations\s*\([\s\S]{0,120}?\border_id\s*,\s*user_id\s*,\s*asset\s*,/);
 assert.match(legacy,/ab\.asset\s*=\s*v_asset/);
 assert.match(legacy,/r\.asset\s*=\s*v_asset/);

 assert.doesNotMatch(entry,/FROM public\.asset_balances/);
 assert.doesNotMatch(worker,/FROM public\.asset_balances/);
 assert.doesNotMatch(stop,/FROM public\.asset_balances/);
 assert.doesNotMatch(entry,/demo_base_asset_outstanding_reservations/);
 assert.doesNotMatch(worker,/demo_base_asset_outstanding_reservations/);

 // Until an explicit, collision-safe identity reconciliation and shared
 // reservation gate exists, all user-facing order entry stays on legacy RPCs.
 for(const [fn,rpc] of [
  ['trade','execute_demo_trade'],
  ['placeLimitOrder','place_limit_order'],
  ['placeConditionalExitOrder','place_conditional_exit_order'],
  ['placeStopLimitOrder','place_stop_limit_order']
 ]){
  const source=functionSource(fn);
  assert.match(source,new RegExp("rpc\\(['\\\"]"+rpc+"['\\\"]"),fn+' must remain fail-closed before base-asset ledger cutover');
  assert.doesNotMatch(source,/rpc\(['"]place_canonical_|rpc\(['"]cancel_canonical_/,fn+' must not activate canonical trading with unreconciled legacy base balances');
 }
});

test('legacy ticker order entry fails closed even when canonical schema is unavailable or a pair is valid',()=>{
 const guard=html.slice(html.indexOf('function assertLegacyTickerOrderPath('),html.indexOf('\nasync function trade('));
 assert.match(guard,/!marketEntry\?\.canonical_pair_id/,'missing canonical pair identity must block legacy order entry');
 assert.match(guard,/canonical_tradable!==true\|\|marketEntry\.canonical_quote_fresh!==true/,'stale or invalid canonical quotes must block order entry');
 assert.match(guard,/مسیر ثبت سفارش قدیمی فقط نماد می‌پذیرد/,'even a valid pair must not pass through a ticker-only legacy RPC');
 for(const fn of ['trade','placeLimitOrder','placeConditionalExitOrder','placeStopLimitOrder']){
  assert.match(functionSource(fn),/assertLegacyTickerOrderPath\(marketEntry\)/,fn+' must invoke the fail-closed guard');
 }
});
