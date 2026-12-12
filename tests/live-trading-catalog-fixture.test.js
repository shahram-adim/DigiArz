const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const pathLib=require('node:path');

const snapshot=JSON.parse(fs.readFileSync(pathLib.join(__dirname,'..','supabase','tests','fixtures','live_trading_table_catalog_2026-12-03.json'),'utf8'));
const byName=new Map(snapshot.tables.map(table=>[table.table,table]));
function table(name){const value=byName.get('public.'+name);assert.ok(value,'missing live catalog table '+name);return value}
function column(name,key){const value=table(name).columns.find(item=>item.name===key);assert.ok(value,'missing '+name+'.'+key);return value}

test('live trading catalog fixture is dated, schema-only, and covers the legacy financial core',()=>{
 assert.equal(snapshot.project_ref,'gfoaubfilhttnwjykaox');
 assert.match(snapshot.captured_at,/^2026-12-03T/);
 for(const name of ['profiles','wallets','orders','trades','asset_balances','order_reservations','conditional_orders','market_prices','demo_trading_pairs','transactions','demo_trading_fees'])table(name);
 assert.equal(snapshot.tables.length,11);
});

test('captured production trading identity is explicitly ticker-keyed before cutover',()=>{
 assert.equal(column('orders','symbol').type,'text');
 assert.equal(column('trades','symbol').type,'text');
 assert.equal(column('asset_balances','asset').type,'text');
 assert.equal(column('order_reservations','asset').type,'text');
 assert.equal(column('market_prices','symbol').type,'text');
 assert.equal(column('demo_trading_pairs','pair_symbol').type,'text');
 assert.ok(table('demo_trading_pairs').constraints.some(c=>c.type==='p'&&c.definition.includes('pair_symbol')));
 assert.ok(table('market_prices').constraints.some(c=>c.type==='p'&&c.definition.includes('symbol')));
});

test('user-owned financial tables retain captured RLS and user-scoped policies',()=>{
 for(const name of ['profiles','wallets','orders','trades','asset_balances','order_reservations','conditional_orders','transactions']){
  const t=table(name);
  assert.equal(t.rls_enabled,true,name+' must keep RLS enabled');
  assert.ok(Array.isArray(t.policies)&&t.policies.length>0,name+' must retain at least one captured policy');
 }
});

test('catalog fixture captures constraints, indexes, policies and table ACL metadata',()=>{
 for(const name of ['wallets','orders','trades','asset_balances','order_reservations','conditional_orders','market_prices','demo_trading_pairs']){
  const t=table(name);
  assert.ok(Array.isArray(t.columns)&&t.columns.length>0,name+' columns missing');
  assert.ok(Array.isArray(t.constraints)&&t.constraints.length>0,name+' constraints missing');
  assert.ok(Array.isArray(t.indexes)&&t.indexes.length>0,name+' indexes missing');
  assert.ok(typeof t.acl==='string'&&t.acl.length>0,name+' ACL missing');
  assert.ok(t.rls_enabled,name+' RLS must be enabled');
 }
});
