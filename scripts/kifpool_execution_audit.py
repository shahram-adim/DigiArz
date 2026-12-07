#!/usr/bin/env python3
"""Offline exact-decimal audit for three captured Kifpool venue snapshots."""
import argparse, json
from decimal import Decimal, ROUND_DOWN
from pathlib import Path
D=Decimal
TARGET=D("1000")
def side_fill(market, side, target=TARGET):
    ob=market["orderbook"]; levels=ob["asks" if side=="buy" else "bids"]
    remaining=target; base=D(0); quote=D(0)
    for price_text,size_text in levels:
        price,size=D(price_text),D(size_text)
        if price<=0 or size<=0: raise ValueError("non-positive book level")
        take=min(size,remaining/price); base+=take; quote+=take*price; remaining=target-quote
        if remaining<=0: break
    if remaining>0: return None
    best=D(str(ob["best_ask" if side=="buy" else "best_bid"])); vwap=quote/base
    slip=(vwap/best-D(1))*D(10000) if side=="buy" else (best-vwap)/best*D(10000)
    return {"base":base,"quote":quote,"vwap":vwap,"slippage_bps":slip}
def spread_bps(m):
    ob=m["orderbook"]; bid=D(str(ob["best_bid"])); ask=D(str(ob["best_ask"]))
    return (ask-bid)/((ask+bid)/D(2))*D(10000)
def size_rule_check(m,side):
    r=m["market_rules"]; ob=m["orderbook"]; p=D(str(ob["best_ask" if side=="buy" else "best_bid"]))
    step=D(str(r["quantity_step"])); qty=(TARGET/p/step).to_integral_value(rounding=ROUND_DOWN)*step; quote=qty*p; failures=[]
    if qty<=0: failures.append("zero_quantity")
    for key,op in (("min_base_amount",lambda a,b:a<b),("max_base_amount",lambda a,b:a>b),("min_quote_amount",lambda a,b:a<b),("max_quote_amount",lambda a,b:a>b)):
        if r.get(key) and op(qty if "base" in key else quote,D(str(r[key]))): failures.append(key)
    return {"quantity":str(qty),"quote":str(quote),"failures":failures}
def audit(paths):
    rounds=[]
    for p in paths:
        data=json.loads(Path(p).read_text())
        rounds.append({(m["provider"],m["venue_symbol"]):m for m in data["markets"] if m.get("tradability_preflight_pass")})
    stable=set(rounds[0])
    for rows in rounds[1:]: stable &= set(rows)
    candidates=[]; sizing_failures=[]; depth=0
    for key in sorted(stable):
        m=rounds[-1][key]; sizing={s:size_rule_check(m,s) for s in ("buy","sell")}
        if any(sizing[s]["failures"] for s in sizing): sizing_failures.append({"provider":key[0],"symbol":key[1],"checks":sizing})
        spread=spread_bps(m); buy=side_fill(m,"buy"); sell=side_fill(m,"sell")
        if buy and sell: depth+=1
        if not (buy and sell and spread<=D(25) and buy["slippage_bps"]<=D(50) and sell["slippage_bps"]<=D(50)): continue
        candidates.append({"provider":key[0],"venue_symbol":key[1],"asset_id":m.get("coingecko_id"),"spread_bps":str(spread),"buy_slippage_bps":str(buy["slippage_bps"]),"sell_slippage_bps":str(sell["slippage_bps"]),"buy_vwap":str(buy["vwap"]),"sell_vwap":str(sell["vwap"]),"rule_checks":sizing})
    return {"stable_market_rows":len(stable),"both_sides_1000usdt_depth_rows":depth,"candidate_market_rows":len(candidates),"candidate_assets":len({x["asset_id"] for x in candidates}),"candidate_venues":{v:sum(x["provider"]==v for x in candidates) for v in sorted({x["provider"] for x in candidates})},"rule_sizing_failures":sizing_failures,"markets":candidates}
def main():
    p=argparse.ArgumentParser(); p.add_argument("rounds",nargs=3); p.add_argument("--output",default="kifpool-execution-audit.json"); a=p.parse_args()
    result=audit(a.rounds); Path(a.output).write_text(json.dumps(result,indent=2)+"\n")
    print(json.dumps({k:v for k,v in result.items() if k!="markets"},indent=2))
if __name__=="__main__": main()
