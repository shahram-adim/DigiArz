(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  if(root)root.DigiArzCanonicalTrading=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  'use strict';
  const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
  const DECIMAL=/^(?:0|[1-9][0-9]*)(?:\.[0-9]{1,24})?$/;
  function requiredClient(client){if(!client||typeof client.from!=='function'||typeof client.rpc!=='function')throw new TypeError('Supabase client is required');}
  function pairId(value){if(typeof value!=='string'||!UUID.test(value))throw new TypeError('A canonical pair_id UUID is required; ticker symbols are not accepted');return value;}
  function idempotencyKey(value){if(typeof value!=='string'||!UUID.test(value))throw new TypeError('A UUID idempotency_key is required for every new order request');return value;}
  function positive(value,label){if(typeof value!=='string'||!DECIMAL.test(value)||!/[1-9]/.test(value))throw new TypeError(label+' must be a positive decimal string with at most 24 fractional digits');return value;}
  function side(value){if(value!=='buy'&&value!=='sell')throw new TypeError('Order side must be buy or sell');return value;}
  const SCALE=10n**24n;
  function scaledDecimal(value,label){
    if(typeof value!=='string')throw new Error('Canonical '+label+' must be returned as an exact decimal string');
    const s=value;
    if(!/^(?:0|[1-9][0-9]*)(?:\.[0-9]{1,24})?$/.test(s))throw new Error('Invalid canonical '+label+' decimal');
    const [whole,fraction='']=s.split('.');
    return BigInt(whole)*SCALE+BigInt((fraction+'0'.repeat(24)).slice(0,24));
  }
  function decimalText(value){
    const whole=value/SCALE,fraction=(value%SCALE).toString().padStart(24,'0').replace(/0+$/,'');
    return fraction?whole.toString()+'.'+fraction:whole.toString();
  }
  async function currentUserId(client){const {data,error}=await client.auth.getUser();if(error)throw error;if(!data?.user?.id)throw new Error('Authentication required');return data.user.id;}
  async function checkedRpc(client,name,args){const {data,error}=await client.rpc(name,args);if(error)throw error;if(!data||data.success!==true)throw new Error(data?.message||data?.error||('RPC '+name+' did not confirm success'));return data;}
  function create(client,options){
    requiredClient(client);
    const now=options?.now||(()=>Date.now());
    const maxQuoteAgeMs=options?.maxQuoteAgeMs??60000;
    async function readAllRows(queryFactory,pageSize=500,maxRows=Infinity){
      const rows=[];
      while(rows.length<maxRows){
        const requested=Math.min(pageSize,maxRows-rows.length);
        const query=queryFactory();
        if(typeof query.range!=='function'){
          const {data,error}=await query;
          if(error)throw error;
          rows.push(...(data||[]).slice(0,maxRows));
          return rows;
        }
        const {data,error}=await query.range(rows.length,rows.length+requested-1);
        if(error)throw error;
        const page=data||[];
        rows.push(...page);
        if(page.length<requested)return rows;
      }
      return rows;
    }
    async function readRowsForIds(table,select,column,ids,orderColumn,maxRowsPerChunk=Infinity){
      const chunks=[];
      for(let i=0;i<ids.length;i+=500)chunks.push(ids.slice(i,i+500));
      const pages=await Promise.all(chunks.map(chunk=>readAllRows(
        ()=>{let query=client.from(table).select(select).in(column,chunk);for(const key of (Array.isArray(orderColumn)?orderColumn:[orderColumn]))query=query.order(key);return query;},
        500,
        maxRowsPerChunk===Infinity?Infinity:Math.max(chunk.length,maxRowsPerChunk)
      )));
      return pages.flat();
    }
    async function listEnabledPairs(){
      const rows=await readAllRows(
        ()=>client.from('canonical_demo_pairs').select('pair_id,base_coingecko_id,quote_asset,display_symbol,is_enabled').eq('is_enabled',true).order('display_symbol').order('pair_id'),
        500
      );
      const ids=[...new Set(rows.map(x=>x.base_coingecko_id).filter(Boolean))],pairIds=rows.map(x=>x.pair_id);
      const [mappingRows,quoteRows,assetRows]=await Promise.all([
        pairIds.length?readRowsForIds('canonical_provider_asset_mappings','mapping_id,pair_id,provider_key,provider_asset_id,network_key,status,reviewed_at','pair_id',pairIds,['pair_id','mapping_id']):Promise.resolve([]),
        pairIds.length?readRowsForIds('canonical_market_quotes','id,mapping_id,pair_id,price,observed_at,provider,provider_asset_id','pair_id',pairIds,['pair_id','observed_at','id'],Infinity):Promise.resolve([]),
        ids.length?readRowsForIds('crypto_assets','coingecko_id,symbol,name,image_url','coingecko_id',ids,'coingecko_id'):Promise.resolve([])
      ]);
      const verifiedMappings=new Map(mappingRows
        .filter(m=>m.status==='verified'&&!!m.reviewed_at)
        .map(m=>[m.mapping_id,m]));
      const quotes=new Map();
      for(const q of quoteRows){
        const mapping=verifiedMappings.get(q.mapping_id);
        const canonicalPair=rows.find(p=>p.pair_id===q.pair_id);
        if(!mapping||!canonicalPair||mapping.pair_id!==q.pair_id||mapping.provider_key!==String(q.provider||'').trim().toLowerCase()||mapping.provider_asset_id!==q.provider_asset_id)continue;
        if(mapping.provider_key==='coingecko'&&mapping.provider_asset_id!==canonicalPair.base_coingecko_id)continue;
        const previous=quotes.get(q.pair_id);
        if(!previous||Date.parse(q.observed_at)>Date.parse(previous.observed_at))quotes.set(q.pair_id,q);
      }
      const assets=new Map(assetRows.map(a=>[a.coingecko_id,a]));
      const symbolCounts=new Map();
      for(const pair of rows){const symbol=String(pair.display_symbol||'').trim().toUpperCase();if(symbol)symbolCounts.set(symbol,(symbolCounts.get(symbol)||0)+1)}
      return rows.map(p=>{
        const q=quotes.get(p.pair_id),a=assets.get(p.base_coingecko_id),stamp=q?.observed_at?Date.parse(q.observed_at):NaN,age=now()-stamp;
        // PostgreSQL numeric values must remain decimal strings here. Number()
        // can round tiny/large prices or accept exponent notation, which is not
        // part of the canonical decimal contract.
        const quotePrice=q?.price;
        const validPrice=typeof quotePrice==='string'&&DECIMAL.test(quotePrice)&&/[1-9]/.test(quotePrice);
        const fresh=!!q&&validPrice&&Number.isFinite(age)&&age>=-60000&&age<=maxQuoteAgeMs;
        const symbol=String(p.display_symbol||'').trim().toUpperCase(),identityAmbiguous=!!symbol&&symbolCounts.get(symbol)>1;
        return {...p,...(a||{}),price:fresh?q.price:null,quote_observed_at:q?.observed_at||null,quote_fresh:fresh,identity_ambiguous:identityAmbiguous,ticker_safe:!identityAmbiguous,tradable:fresh};
      });
    }
    async function getTradablePairById(value){
      const id=pairId(value);
      const rows=await listEnabledPairs();
      const matches=rows.filter(row=>row.pair_id===id);
      if(matches.length!==1)throw new Error('Canonical pair is not uniquely enabled');
      const pair=matches[0];
      if(!pair.tradable)throw new Error('Canonical pair quote is stale or invalid; trading is disabled');
      return pair;
    }
    async function resolveTradablePair(displaySymbol){
      const symbol=String(displaySymbol??'').trim().toUpperCase();
      if(!symbol)throw new TypeError('A display symbol is required');
      const rows=await listEnabledPairs();
      const matches=rows.filter(row=>String(row.display_symbol??'').trim().toUpperCase()===symbol);
      if(matches.length!==1)throw new Error(matches.length?'Display symbol is ambiguous; select a canonical pair_id':'No enabled canonical pair matches this display symbol');
      if(!matches[0].ticker_safe)throw new Error('Display symbol is ambiguous; select a canonical pair_id');
      if(!matches[0].tradable)throw new Error('Canonical pair quote is stale or invalid; trading is disabled');
      return matches[0];
    }
    async function getWalletSummary(){
      const {data,error}=await client.rpc('get_my_demo_wallet_summary',{});
      if(error)throw error;
      if(!data||typeof data!=='object')throw new Error('Wallet summary response is invalid');
      const balance=scaledDecimal(data.balance_usdt,'wallet balance');
      const reserved=scaledDecimal(data.reserved_usdt,'reserved USDT');
      const available=scaledDecimal(data.available_usdt,'available USDT');
      const overReserved=reserved>balance;
      const expectedAvailable=overReserved?0n:balance-reserved;
      if(available!==expectedAvailable||data.over_reserved!==overReserved)
        throw new Error('Shared USDT wallet summary violates the reservation invariant');
      return {...data,balance_usdt:decimalText(balance),reserved_usdt:decimalText(reserved),available_usdt:decimalText(available)};
    }
    async function listBalances(){
      const userId=await currentUserId(client);
      const [rows,reservationRows]=await Promise.all([
        readAllRows(()=>client.from('canonical_asset_balances').select('coingecko_id,balance,updated_at').eq('user_id',userId).order('coingecko_id'),500),
        readAllRows(()=>client.from('canonical_order_reservations').select('reserved_coingecko_id,reserved_asset,reserved_amount,consumed_amount,released_amount,status').eq('user_id',userId).in('status',['reserved','partially_consumed']).order('reserved_coingecko_id'),500)
      ]);
      const ids=[...new Set(rows.map(x=>x.coingecko_id).filter(Boolean))];
      const assetRows=ids.length?await readRowsForIds('crypto_assets','coingecko_id,symbol,name,image_url','coingecko_id',ids,'coingecko_id'): [];
      const assets=new Map(assetRows.map(a=>[a.coingecko_id,a]));
      const reservationsByAsset=new Map();
      for(const reservation of reservationRows){
        if(reservation.reserved_asset!=='BASE'||!reservation.reserved_coingecko_id)continue;
        const bucket=reservationsByAsset.get(reservation.reserved_coingecko_id)||[];
        bucket.push(reservation);
        reservationsByAsset.set(reservation.reserved_coingecko_id,bucket);
      }
      return rows.map(b=>{
        const reservations=reservationsByAsset.get(b.coingecko_id)||[];
        const reserved=reservations.reduce((sum,r)=>{
          const amount=scaledDecimal(r.reserved_amount,'reservation amount');
          const consumed=scaledDecimal(r.consumed_amount,'consumed reservation');
          const released=scaledDecimal(r.released_amount,'released reservation');
          if(consumed+released>amount)throw new Error('Canonical reservation exceeds reserved amount');
          return sum+amount-consumed-released;
        },0n);
        const balance=scaledDecimal(b.balance,'asset balance');
        if(reserved>balance)throw new Error('Canonical reserved balance exceeds asset balance');
        return {...b,...(assets.get(b.coingecko_id)||{}),reservations,reserved_balance:decimalText(reserved),available_balance:decimalText(balance-reserved)};
      });
    }
    async function listOpenOrders(){
      const userId=await currentUserId(client);
      return readAllRows(()=>client.from('canonical_demo_orders').select('id,pair_id,base_coingecko_id,display_symbol,side,order_type,amount,price,filled_amount,remaining_amount,status,created_at,updated_at').eq('user_id',userId).in('status',['pending','partially_filled','triggered']).order('created_at',{ascending:true}).order('id'),500);
    }
    async function listAllOrders(limit){
      const userId=await currentUserId(client),count=Math.max(1,Math.min(Number(limit)||200,500));
      const {data,error}=await client.from('canonical_demo_orders').select('id,pair_id,base_coingecko_id,display_symbol,side,order_type,amount,price,filled_amount,remaining_amount,status,created_at,updated_at').eq('user_id',userId).order('created_at',{ascending:false}).limit(count);
      if(error)throw error;return data||[];
    }
    async function listConditionalOrders(limit){
      const userId=await currentUserId(client),count=Math.max(1,Math.min(Number(limit)||100,250));
      const {data,error}=await client.from('canonical_conditional_orders').select('id,order_id,user_id,pair_id,base_coingecko_id,order_kind,side,trigger_price,amount,status,execution_order_id,attempt_count,last_error,triggered_at,executed_at,created_at,updated_at').eq('user_id',userId).in('status',['pending','triggered']).order('created_at',{ascending:true}).limit(count);
      if(error)throw error;
      const rows=data||[],ids=[...new Set(rows.map(x=>x.order_id).filter(Boolean))];
      const {data:parents,error:parentError}=ids.length?await client.from('canonical_demo_orders').select('id,display_symbol,price,filled_amount,remaining_amount,status').eq('user_id',userId).in('id',ids):{data:[],error:null};
      if(parentError)throw parentError;
      const byId=new Map((parents||[]).map(x=>[x.id,x]));
      return rows.map(x=>({...x,...(byId.get(x.order_id)||{})}));
    }
    async function listStopLimitOrders(limit){
      const userId=await currentUserId(client),count=Math.max(1,Math.min(Number(limit)||100,250));
      const {data,error}=await client.from('canonical_stop_limit_orders').select('id,parent_order_id,user_id,pair_id,base_coingecko_id,side,trigger_price,limit_price,amount,child_order_id,status,attempt_count,last_error,triggered_at,created_at,updated_at').eq('user_id',userId).in('status',['pending','child_pending']).order('created_at',{ascending:true}).limit(count);
      if(error)throw error;
      const rows=data||[],ids=[...new Set(rows.flatMap(x=>[x.parent_order_id,x.child_order_id]).filter(Boolean))];
      const {data:orders,error:ordersError}=ids.length?await client.from('canonical_demo_orders').select('id,display_symbol,price,filled_amount,remaining_amount,status,order_type').eq('user_id',userId).in('id',ids):{data:[],error:null};
      if(ordersError)throw ordersError;
      const byId=new Map((orders||[]).map(x=>[x.id,x]));
      return rows.map(x=>({...x,parent_order:byId.get(x.parent_order_id)||null,child_order:byId.get(x.child_order_id)||null}));
    }
    async function listHistory(limit){
      const userId=await currentUserId(client),count=Math.max(1,Math.min(Number(limit)||100,500));
      const {data,error}=await client.from('canonical_demo_trades').select('id,order_id,pair_id,base_coingecko_id,display_symbol,side,amount,price,fee,quote_amount,created_at').eq('user_id',userId).order('created_at',{ascending:false}).limit(count);
      if(error)throw error;return data||[];
    }
    return Object.freeze({
      listEnabledPairs,resolveTradablePair,getTradablePairById,getWalletSummary,listBalances,listOpenOrders,listAllOrders,listConditionalOrders,listStopLimitOrders,listHistory,
      placeMarketOrder:({pair_id,side:orderSide,amount,idempotency_key})=>checkedRpc(client,'place_canonical_market_order',{p_pair_id:pairId(pair_id),p_side:side(orderSide),p_amount:positive(amount,'amount'),p_idempotency_key:idempotencyKey(idempotency_key)}),
      placeLimitOrder:({pair_id,side:orderSide,amount,limit_price,idempotency_key})=>checkedRpc(client,'place_canonical_limit_order',{p_pair_id:pairId(pair_id),p_side:side(orderSide),p_amount:positive(amount,'amount'),p_limit_price:positive(limit_price,'limit_price'),p_idempotency_key:idempotencyKey(idempotency_key)}),
      placeConditionalExit:({pair_id,order_kind,amount,trigger_price,idempotency_key})=>{
        if(!['take_profit','stop_loss'].includes(order_kind))throw new TypeError('Unsupported conditional order kind');
        return checkedRpc(client,'place_canonical_conditional_exit',{p_pair_id:pairId(pair_id),p_order_kind:order_kind,p_amount:positive(amount,'amount'),p_trigger_price:positive(trigger_price,'trigger_price'),p_idempotency_key:idempotencyKey(idempotency_key)});
      },
      placeStopLimitOrder:({pair_id,side,amount,trigger_price,limit_price,idempotency_key})=>{
        if(!['buy','sell'].includes(side))throw new TypeError('Unsupported Stop-Limit side');
        return checkedRpc(client,'place_canonical_stop_limit_order',{p_pair_id:pairId(pair_id),p_side:side,p_amount:positive(amount,'amount'),p_trigger_price:positive(trigger_price,'trigger_price'),p_limit_price:positive(limit_price,'limit_price'),p_idempotency_key:idempotencyKey(idempotency_key)});
      },
      placeStopLimitSell:({pair_id,amount,trigger_price,limit_price,idempotency_key})=>checkedRpc(client,'place_canonical_stop_limit_sell',{p_pair_id:pairId(pair_id),p_amount:positive(amount,'amount'),p_trigger_price:positive(trigger_price,'trigger_price'),p_limit_price:positive(limit_price,'limit_price'),p_idempotency_key:idempotencyKey(idempotency_key)}),
      cancelOrder:({order_id,order_type})=>{
        if(!UUID.test(String(order_id||'')))throw new TypeError('A canonical order UUID is required');
        const rpc={limit:'cancel_canonical_limit_order',conditional:'cancel_canonical_conditional_order',stop_limit:'cancel_canonical_stop_limit_order'}[order_type];
        if(!rpc)throw new TypeError('This canonical order type cannot be cancelled through this adapter');
        return checkedRpc(client,rpc,{p_order_id:order_id});
      }
    });
  }
  return Object.freeze({create,validatePairId:pairId});
});
