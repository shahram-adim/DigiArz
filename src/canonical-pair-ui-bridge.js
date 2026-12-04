(function(root,factory){
 const api=factory();
 if(typeof module==='object'&&module.exports)module.exports=api;
 if(root)root.DigiArzCanonicalPairUI=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
 'use strict';
 const UUID=/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
 const REQUIRED=['pairIdOrders','reservations','assetBalances','cancellation','openOrders','history','sharedUsdtEscrow'];
 function attach(marketRows,canonicalPairs){
  const bySymbol=new Map();
  for(const pair of canonicalPairs||[]){
   const key=String(pair.display_symbol||'').trim().toUpperCase();
   if(!key)continue;
   const rows=bySymbol.get(key)||[];rows.push(pair);bySymbol.set(key,rows);
  }
  return (marketRows||[]).map(row=>{
   const key=String(row.symbol||'').trim().toUpperCase(),matches=bySymbol.get(key)||[];
   if(matches.length!==1)return {...row,canonical_pair_id:null,canonical_tradable:false,canonical_quote_fresh:false,canonical_identity_ambiguous:matches.length>1};
   const pair=matches[0],validPairId=typeof pair.pair_id==='string'&&UUID.test(pair.pair_id),validPrice=typeof pair.price==='string'&&/^(?:0|[1-9][0-9]*)(?:\.[0-9]{1,18})?$/.test(pair.price)&&/[1-9]/.test(pair.price),unambiguous=pair.identity_ambiguous!==true,fresh=validPairId&&unambiguous&&pair.quote_fresh===true&&pair.tradable===true&&validPrice;
   return {...row,canonical_pair_id:validPairId?pair.pair_id:null,canonical_base_coingecko_id:pair.base_coingecko_id||null,canonical_quote_price:fresh?pair.price:null,canonical_quote_fresh:fresh,canonical_tradable:fresh,canonical_identity_ambiguous:!unambiguous};
  });
 }
 function assertOrderLifecycleReady(entry,readiness){
  if(!entry||typeof entry.canonical_pair_id!=='string'||!UUID.test(entry.canonical_pair_id))throw new Error('A unique canonical pair_id is required');
  if(entry.canonical_tradable!==true||entry.canonical_quote_fresh!==true||entry.canonical_identity_ambiguous===true)throw new Error('A fresh, unambiguous canonical quote is required');
  const missing=REQUIRED.filter(key=>readiness?.[key]!==true);
  if(missing.length)throw new Error('Canonical order lifecycle is not complete: '+missing.join(', '));
  return entry.canonical_pair_id;
 }
 return Object.freeze({attach,assertOrderLifecycleReady,requiredLifecycle:Object.freeze([...REQUIRED])});
});
