#!/usr/bin/env node
/**
 * Replays 1000-USDT quote-target orders against captured round-3 public books.
 * Offline only: no API, credentials, Supabase, production, or order-engine access.
 */
import fs from "node:fs";
import { createHash } from "node:crypto";
import { decimal, formatDecimal, sizeForQuoteTarget, simulateMarketOrder, simulateQuoteBudgetBuy } from "./isolated-venue-execution-sim.mjs";

const SCALE=10n**18n;
const add=(a,b)=>a+b, sub=(a,b)=>a-b;
const mul=(a,b)=>a*b/SCALE;
const div=(a,b)=>{if(b===0n)throw new RangeError("division by zero");return a*SCALE/b;};
const floorStep=(v,s)=>v/s*s;
const ceilStep=(v,s)=>(v+s-1n)/s*s;
const TARGET=decimal("1000");
const FEE=decimal("0.001");
const keyOf=m=>m.provider+"|"+m.venue_symbol;
function best(m,side){const levels=m.orderbook[side==="buy"?"asks":"bids"];if(!levels?.length)throw new Error("missing book side");return decimal(levels[0][0]);}
function spreadBps(m){const bid=best(m,"sell"),ask=best(m,"buy"),mid=(bid+ask)/2n;return div(mul(sub(ask,bid),decimal("10000")),mid);}
function depthForQuote(m,side){
 const levels=m.orderbook[side==="buy"?"asks":"bids"],step=decimal(m.market_rules.quantity_step);
 let remaining=TARGET,base=0n,quote=0n;
 for(const [pText,qText] of levels){
  const p=decimal(pText),available=floorStep(decimal(qText),step);
  if(p<=0n||available<0n)throw new Error("invalid captured depth");
  const needed=ceilStep(div(remaining,p),step),take=needed<available?needed:available;
  if(take<=0n)continue;
  base=add(base,take);const notional=mul(p,take);quote=add(quote,notional);remaining=sub(TARGET,quote);
  if(remaining<=0n)break;
 }
 if(remaining>0n)return null;
 const vwap=div(quote,base),reference=best(m,side);
 const slip=side==="buy"?div(mul(sub(vwap,reference),decimal("10000")),reference):div(mul(sub(reference,vwap),decimal("10000")),reference);
 return {base,quote,vwap,slippageBps:slip};
}
function load(path){return JSON.parse(fs.readFileSync(path,"utf8"));}
const paths=process.argv.slice(2,5);
if(paths.length!==3)throw new Error("usage: node scripts/kifpool-venue-execution-replay.mjs round1.json round2.json round3.json [output.json]");
const rounds=paths.map(p=>new Map(load(p).markets.filter(m=>m.tradability_preflight_pass).map(m=>[keyOf(m),m])));
const stable=[...rounds[0].keys()].filter(k=>rounds[1].has(k)&&rounds[2].has(k)).sort();
const round3=rounds[2], candidates=[], ruleFailures=[];
let depthRows=0;
for(const key of stable){
 const m=round3.get(key), spread=spreadBps(m);
 const buyDepth=depthForQuote(m,"buy"),sellDepth=depthForQuote(m,"sell");
 if(buyDepth&&sellDepth)depthRows++;
 for(const side of ["buy","sell"]){
  try{sizeForQuoteTarget({quoteTarget:"1000",referencePrice:formatDecimal(best(m,side)),rules:m.market_rules});}
  catch(e){if(!ruleFailures.some(x=>x.key===key))ruleFailures.push({key,provider:m.provider,symbol:m.venue_symbol,error:e.message});}
 }
 if(!buyDepth||!sellDepth||spread>decimal("25")||buyDepth.slippageBps>decimal("50")||sellDepth.slippageBps>decimal("50"))continue;
 const timestamp=m.orderbook.provider_timestamp, captured=Date.parse(timestamp);
 if(!Number.isFinite(captured))throw new Error("invalid captured provider timestamp: "+key);
 const snapshotPayload={provider:m.provider,venue_symbol:m.venue_symbol,provider_timestamp:timestamp,bids:m.orderbook.bids,asks:m.orderbook.asks,market_rules:m.market_rules};
 const snapshotHash=createHash("sha256").update(JSON.stringify(snapshotPayload)).digest("hex");
 const snapshot={provider:m.provider,venue_symbol:m.venue_symbol,order_book_id:m.orderbook.order_book_id??null,snapshot_hash:m.orderbook.snapshot_hash??snapshotHash,provider_timestamp:timestamp,bids:m.orderbook.bids,asks:m.orderbook.asks};
 const executions={};
 for(const side of ["buy","sell"]){
  let sized, result;
  if(side==="buy"){
   sized={quote_budget:"1000",budget_cap_enforced:true};
   result=simulateQuoteBudgetBuy({snapshot,quoteBudget:"1000",rules:m.market_rules,feeRate:"0.001",nowMs:captured+30000,maxAgeMs:60000,allowPartial:false});
  }else{
   sized=sizeForQuoteTarget({quoteTarget:"1000",referencePrice:formatDecimal(best(m,side)),rules:m.market_rules});
   result=simulateMarketOrder({snapshot,side,requestedBaseQuantity:sized.requested_base_quantity,rules:m.market_rules,feeRate:"0.001",nowMs:captured+30000,maxAgeMs:60000,allowPartial:false});
  }
  if(result.status!=="filled")throw new Error("non-full execution in shortlisted candidate: "+key+" "+side);
  if(side==="buy"&&decimal(result.quote_quantity)>decimal("1000"))throw new Error("buy quote budget exceeded: "+key);
  executions[side]={sizing:sized,execution:result};
 }
 candidates.push({provider:m.provider,venue_symbol:m.venue_symbol,base_symbol:m.base_symbol,coingecko_id:m.coingecko_id,spread_bps:formatDecimal(spreadBps(m)),depth_gate:{buy_slippage_bps:formatDecimal(buyDepth.slippageBps),sell_slippage_bps:formatDecimal(sellDepth.slippageBps),buy_depth_quote:formatDecimal(buyDepth.quote),sell_depth_quote:formatDecimal(sellDepth.quote)},snapshot:{order_book_id:snapshot.order_book_id,provider_timestamp:timestamp,depth_levels:m.orderbook.depth_levels},executions});
}
const assetSymbols=[...new Set(candidates.map(x=>x.base_symbol))].sort();
const buyExec=candidates.map(x=>x.executions.buy.execution),sellExec=candidates.map(x=>x.executions.sell.execution);
const minOf=xs=>xs.reduce((a,b)=>a<b?a:b),maxOf=xs=>xs.reduce((a,b)=>a>b?a:b),sumOf=xs=>xs.reduce((a,b)=>a+b,0n);
const buyQuotes=buyExec.map(x=>decimal(x.quote_quantity)),sellQuotes=sellExec.map(x=>decimal(x.quote_quantity));
const summary={stable_market_rows:stable.length,both_sides_1000usdt_depth_rows:depthRows,candidate_market_rows:candidates.length,candidate_assets:assetSymbols.length,candidate_venues:Object.fromEntries([...new Set(candidates.map(x=>x.provider))].sort().map(v=>[v,candidates.filter(x=>x.provider===v).length])),simulated_side_orders:candidates.length*2,full_fills:candidates.length*2,fee_rate:"0.001",buy_quote_range_usdt:[formatDecimal(minOf(buyQuotes)),formatDecimal(maxOf(buyQuotes))],buy_unspent_budget_max_usdt:formatDecimal(maxOf(buyExec.map(x=>decimal(x.remaining_quote_budget)))),sell_proceeds_range_usdt:[formatDecimal(minOf(sellQuotes)),formatDecimal(maxOf(sellQuotes))],aggregate_buy_fee_usdt:formatDecimal(sumOf(buyExec.map(x=>decimal(x.fee_quote)))),aggregate_sell_fee_usdt:formatDecimal(sumOf(sellExec.map(x=>decimal(x.fee_quote)))),rule_sizing_failures:ruleFailures};
if(summary.stable_market_rows!==454||summary.both_sides_1000usdt_depth_rows!==349||summary.candidate_market_rows!==111||summary.candidate_assets!==78)throw new Error("captured fixture count mismatch: "+JSON.stringify(summary));
if(ruleFailures.length!==1||ruleFailures[0].symbol!=="SATS-USDT")throw new Error("unexpected venue rule exceptions: "+JSON.stringify(ruleFailures));
const output={summary,candidate_symbols:assetSymbols,markets:candidates};
const out=process.argv[5]||"kifpool-78-execution-replay.json";
fs.writeFileSync(out,JSON.stringify(output,null,2)+"\n");
console.log(JSON.stringify(summary,null,2));
