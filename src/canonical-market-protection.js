(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  if(root)root.DigiArzMarketProtection=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  'use strict';
  const SCALE=10n**24n;
  const MAX_BOOK_AGE_MS=30000;
  const GENERAL_CAP_BPS=50;
  const LOW_DEPTH_CAP_BPS=30;
  const DECIMAL=/^(?:0|[1-9][0-9]*)(?:\\.[0-9]{1,24})?$/;

  function scaled(value,label){
    if(typeof value!=='string'||!DECIMAL.test(value)||!/[1-9]/.test(value))
      throw new TypeError(label+' must be a positive exact decimal string');
    const [whole,fraction='']=value.split('.');
    return BigInt(whole)*SCALE+BigInt((fraction+'0'.repeat(24)).slice(0,24));
  }

  function evaluateMarketProtection({
    side,bestPrice,bookObservedAtMs,nowMs,depthResult,lowDepth=false,limitPrice=null
  }={}){
    if(side!=='buy'&&side!=='sell')throw new TypeError('side must be buy or sell');
    const reference=scaled(bestPrice,'best executable price');
    if(!Number.isSafeInteger(nowMs)||!Number.isSafeInteger(bookObservedAtMs))
      throw new TypeError('book timestamps must be safe integer milliseconds');
    const age=nowMs-bookObservedAtMs;
    if(age<0)return Object.freeze({status:'rejected',reason:'future_book'});
    if(age>MAX_BOOK_AGE_MS)return Object.freeze({status:'rejected',reason:'stale_book'});
    if(!depthResult||depthResult.status!=='depth_sufficient'||depthResult.remaining_base!=='0')
      return Object.freeze({status:'rejected',reason:'insufficient_depth'});
    if(typeof depthResult.gross_quote_scaled_48!=='string'||
       typeof depthResult.filled_base!=='string')
      throw new TypeError('depth result is malformed');
    const gross=BigInt(depthResult.gross_quote_scaled_48);
    const filled=scaled(depthResult.filled_base,'filled base');
    if(gross<=0n||filled<=0n)throw new TypeError('depth result must contain positive execution values');

    const cap=lowDepth?LOW_DEPTH_CAP_BPS:GENERAL_CAP_BPS;
    const lhs=gross*10000n;
    const base=reference*filled;
    const outside=side==='buy'
      ? lhs>base*BigInt(10000+cap)
      : lhs<base*BigInt(10000-cap);
    if(outside)return Object.freeze({status:'rejected',reason:'slippage_exceeded',cap_bps:cap});

    if(limitPrice!==null){
      const limit=scaled(limitPrice,'limit price');
      const limitViolation=depthResult.consumed_levels.some(level=>{\n        const levelPrice=scaled(level.price,'consumed level price');\n        return side==='buy'?levelPrice>limit:levelPrice<limit;\n      });
      if(limitViolation)return Object.freeze({status:'rejected',reason:'limit_price_breached'});
    }
    return Object.freeze({
      status:'accepted_for_policy_review',
      cap_bps:cap,
      book_age_ms:age,
      // Deliberately no fill/settlement side effect and no rounded VWAP.
      vwap_ratio:Object.freeze({
        numerator_scaled_48:gross.toString(),
        denominator_scaled_24:filled.toString()
      })
    });
  }

  return Object.freeze({evaluateMarketProtection});
});
