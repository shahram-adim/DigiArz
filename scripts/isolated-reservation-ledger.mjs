const SCALE=10n**18n;
export function units(value){
 const raw=String(value);
 if(!/^(?:0|[1-9]\d*)(?:\.\d{1,18})?$/.test(raw)) throw new TypeError("invalid_decimal");
 const [w,f=""]=raw.split(".");
 return BigInt(w)*SCALE+BigInt((f+"0".repeat(18)).slice(0,18));
}
export function decimal(value){
 const w=value/SCALE, f=(value%SCALE).toString().padStart(18,"0").replace(/0+$/,"");
 return f?w.toString()+"."+f:w.toString();
}
const add=(a,b)=>a+b, sub=(a,b)=>a-b, mul=(a,b)=>a*b/SCALE;
const ceilMul=(a,b)=>(a*b+SCALE-1n)/SCALE;
function walletFor(book,asset){return book.wallets[asset]??(book.wallets[asset]={available:0n,reserved:0n});}
function positive(n){if(n<=0n)throw new Error("amount_must_be_positive");}
export function createLedger(initial={}){
 const book={wallets:{},orders:{},fills:{}};
 for(const [asset,b] of Object.entries(initial)){book.wallets[asset]={available:units(b.available??"0"),reserved:units(b.reserved??"0")};}
 return book;
}
export function reserveOrder(book,{orderId,side,baseAsset,quoteAsset,quoteBudget,baseQuantity,feeRate="0.001"}){
 if(!orderId||book.orders[orderId])throw new Error("duplicate_order_id");
 if(!["buy","sell"].includes(side))throw new Error("invalid_side");
 const fee=units(feeRate); if(fee<0n||fee>=SCALE)throw new Error("invalid_fee_rate");
 const order={orderId,side,baseAsset,quoteAsset,feeRate:fee,status:"open",filledBase:0n,filledQuote:0n,feePaid:0n,fillIds:[]};
 if(side==="buy"){
  const budget=units(quoteBudget);positive(budget);
  const reserve=budget+ceilMul(budget,fee);
  const w=walletFor(book,quoteAsset);if(w.available<reserve)throw new Error("insufficient_available_quote");
  w.available-=reserve;w.reserved+=reserve;order.quoteBudget=budget;order.reservedRemaining=reserve;
 }else{
  const qty=units(baseQuantity);positive(qty);
  const w=walletFor(book,baseAsset);if(w.available<qty)throw new Error("insufficient_available_base");
  w.available-=qty;w.reserved+=qty;order.baseRemaining=qty;order.reservedRemaining=qty;
 }
 book.orders[orderId]=order;
 return snapshot(order);
}
export function applyFill(book,{orderId,fillId,baseQuantity,quoteQuantity}){
 const o=book.orders[orderId];if(!o)throw new Error("unknown_order");
 if(!fillId)throw new Error("missing_fill_id");
 const base=units(baseQuantity),quote=units(quoteQuantity);
 if(book.fills[fillId]){
  const prior=book.fills[fillId];
  if(prior.orderId!==orderId||prior.base!==base||prior.quote!==quote)throw new Error("fill_id_conflict");
  return {duplicate:true,order:snapshot(o)};
 }
 if(o.status!=="open")throw new Error("order_not_open");
 positive(base);positive(quote);
 const fee=ceilMul(quote,o.feeRate);
 if(o.side==="buy"){
  if(o.filledQuote+quote>o.quoteBudget)throw new Error("buy_fill_exceeds_quote_budget");
  const debit=quote+fee;if(debit>o.reservedRemaining)throw new Error("buy_fill_exceeds_reserved_quote");
  const qw=walletFor(book,o.quoteAsset),bw=walletFor(book,o.baseAsset);
  qw.reserved-=debit;o.reservedRemaining-=debit;bw.available+=base;
 }else{
  if(base>o.baseRemaining)throw new Error("sell_fill_exceeds_reserved_base");
  const bw=walletFor(book,o.baseAsset),qw=walletFor(book,o.quoteAsset);
  bw.reserved-=base;o.baseRemaining-=base;o.reservedRemaining-=base;
  qw.available+=quote-fee;
 }
 o.filledBase+=base;o.filledQuote+=quote;o.feePaid+=fee;o.fillIds.push(fillId);
 book.fills[fillId]={orderId,base,quote};
 return {duplicate:false,order:snapshot(o)};
}
export function closeOrder(book,orderId){
 const o=book.orders[orderId];if(!o)throw new Error("unknown_order");
 if(o.status!=="open")return snapshot(o);
 const asset=o.side==="buy"?o.quoteAsset:o.baseAsset;
 const w=walletFor(book,asset);
 if(o.reservedRemaining>w.reserved)throw new Error("ledger_reservation_invariant");
 const fullyFilled=o.side==="buy"?o.filledQuote>=o.quoteBudget:o.baseRemaining===0n;w.reserved-=o.reservedRemaining;w.available+=o.reservedRemaining;o.reservedRemaining=0n;o.status=fullyFilled?"filled":"cancelled";
 return snapshot(o);
}
export function snapshot(o){
 return Object.fromEntries(Object.entries(o).map(([k,v])=>[k,typeof v==="bigint"?decimal(v):Array.isArray(v)?[...v]:v]));
}
export function walletSnapshot(book){
 return Object.fromEntries(Object.entries(book.wallets).map(([a,w])=>[a,{available:decimal(w.available),reserved:decimal(w.reserved)}]));
}
