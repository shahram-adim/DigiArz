(function(root,factory){
  const api=factory();
  if(typeof module==='object'&&module.exports)module.exports=api;
  if(root)root.DigiArzCanonicalDepth=api;
})(typeof globalThis!=='undefined'?globalThis:this,function(){
  'use strict';
  const SCALE=10n**24n;
  const DECIMAL=/^(?:0|[1-9][0-9]*)(?:\.[0-9]{1,24})?$/;

  function toScaled(value,label){
    if(typeof value!=='string'||!DECIMAL.test(value)||!/[1-9]/.test(value))
      throw new TypeError(label+' must be a positive exact decimal string with at most 24 fractional digits');
    const [whole,fraction='']=value.split('.');
    return BigInt(whole)*SCALE+BigInt((fraction+'0'.repeat(24)).slice(0,24));
  }

  function fromScaled(value){
    const whole=value/SCALE;
    const fraction=(value%SCALE).toString().padStart(24,'0').replace(/0+$/,'');
    return fraction?whole.toString()+'.'+fraction:whole.toString();
  }

  function normalizeLevels(source,label){
    if(!Array.isArray(source)||source.length===0)throw new TypeError('A non-empty two-sided book is required');
    return source.map((level,index)=>{
      if(!level||typeof level!=='object')throw new TypeError('Invalid '+label+' level at index '+index);
      return {
        price:toScaled(level.price,label+' price'),
        quantity:toScaled(level.quantity,label+' quantity'),
        index
      };
    });
  }

  function depthWalk({side,amount,asks,bids}={}){
    if(side!=='buy'&&side!=='sell')throw new TypeError('Depth-walk side must be buy or sell');
    const requested=toScaled(amount,'amount');
    // Require and validate both sides before calculating either execution path.
    const normalizedAsks=normalizeLevels(asks,'ask');
    const normalizedBids=normalizeLevels(bids,'bid');
    const levels=(side==='buy'?normalizedAsks:normalizedBids).slice();
    levels.sort((a,b)=>{
      if(a.price===b.price)return a.index-b.index;
      const comparison=a.price<b.price?-1:1;
      return side==='buy'?comparison:-comparison;
    });

    let remaining=requested,filled=0n,grossQuoteScaled48=0n;
    const consumed=[];
    for(const level of levels){
      if(remaining===0n)break;
      const quantity=remaining<level.quantity?remaining:level.quantity;
      const quoteScaled48=level.price*quantity;
      remaining-=quantity;
      filled+=quantity;
      grossQuoteScaled48+=quoteScaled48;
      consumed.push({
        price:fromScaled(level.price),
        base_quantity:fromScaled(quantity),
        quote_scaled_48:quoteScaled48.toString()
      });
    }
    return Object.freeze({
      status:remaining===0n?'depth_sufficient':'insufficient_depth',
      requested_base:fromScaled(requested),
      filled_base:fromScaled(filled),
      remaining_base:fromScaled(remaining),
      // Exact numerator at scale 48; no settlement rounding or fill is performed here.
      gross_quote_scaled_48:grossQuoteScaled48.toString(),
      vwap_ratio:filled===0n?null:Object.freeze({
        numerator_scaled_48:grossQuoteScaled48.toString(),
        denominator_scaled_24:filled.toString()
      }),
      consumed_levels:Object.freeze(consumed)
    });
  }

  return Object.freeze({depthWalk});
});
