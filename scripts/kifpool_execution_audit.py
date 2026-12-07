#!/usr/bin/env python3
"""Offline, exact-decimal audit of captured Gate.io/KuCoin order books."""
import argparse, json
from decimal import Decimal, ROUND_DOWN, ROUND_UP, getcontext
from pathlib import Path
getcontext().prec = 60
D = Decimal
TARGET = D("1000")

def best_price(market, side):
    ob = market["orderbook"]
    levels = ob["asks" if side == "buy" else "bids"]
    if not levels: raise ValueError("missing order-book side")
    return D(levels[0][0])

def spread_bps(market):
    bid, ask = best_price(market, "sell"), best_price(market, "buy")
    return (ask - bid) / ((ask + bid) / D(2)) * D(10000)

def floor_step(value, step):
    return (value / step).to_integral_value(rounding=ROUND_DOWN) * step

def ceil_step(value, step):
    return (value / step).to_integral_value(rounding=ROUND_UP) * step

def side_fill(market, side, target=TARGET):
    """Consume depth using venue quantity increments until >= target quote."""
    ob, rules = market["orderbook"], market["market_rules"]
    levels = ob["asks" if side == "buy" else "bids"]
    step = D(rules["quantity_step"])
    remaining, base, quote = target, D(0), D(0)
    fills = []
    for price_text, size_text in levels:
        price, available = D(price_text), D(size_text)
        if price <= 0 or available <= 0: raise ValueError("non-positive book level")
        available = floor_step(available, step)
        need = ceil_step(remaining / price, step)
        take = min(available, need)
        if take <= 0: continue
        fills.append({"price": price_text, "base_quantity": str(take)})
        base += take
        quote += take * price
        remaining = target - quote
        if remaining <= 0: break
    if remaining > 0: return None
    best = best_price(market, side)
    vwap = quote / base
    slippage = (vwap / best - 1) * D(10000) if side == "buy" else (best - vwap) / best * D(10000)
    return {"base": base, "quote": quote, "vwap": vwap, "slippage_bps": slippage, "fills": fills}

def size_rule_check(market, side, target=TARGET):
    """Floor target notional to venue step, then enforce min/max base and quote."""
    rules = market["market_rules"]
    price, step = best_price(market, side), D(rules["quantity_step"])
    qty = floor_step(target / price, step)
    quote = qty * price
    failures = []
    if qty <= 0: failures.append("zero_quantity")
    for key, value in (("min_base_amount", qty), ("max_base_amount", qty),
                       ("min_quote_amount", quote), ("max_quote_amount", quote)):
        limit = rules.get(key)
        if limit is None: continue
        limit = D(str(limit))
        if key.startswith("min") and value < limit: failures.append(key)
        if key.startswith("max") and value > limit: failures.append(key)
    return {"quantity": str(qty), "estimated_quote": str(quote), "failures": failures}

def audit(paths):
    rounds = []
    for path in paths:
        data = json.loads(Path(path).read_text())
        rounds.append({(m["provider"], m["venue_symbol"]): m for m in data["markets"] if m.get("tradability_preflight_pass")})
    stable = set(rounds[0])
    for rows in rounds[1:]: stable &= set(rows)
    candidates, sizing_failures, depth_rows = [], [], 0
    for key in sorted(stable):
        market = rounds[-1][key]
        sizing = {side: size_rule_check(market, side) for side in ("buy", "sell")}
        if any(sizing[side]["failures"] for side in sizing):
            sizing_failures.append({"provider": key[0], "symbol": key[1], "checks": sizing})
        spread = spread_bps(market)
        buy, sell = side_fill(market, "buy"), side_fill(market, "sell")
        if buy and sell: depth_rows += 1
        if not (buy and sell and spread <= D(25) and buy["slippage_bps"] <= D(50) and sell["slippage_bps"] <= D(50)):
            continue
        candidates.append({
            "provider": key[0], "venue_symbol": key[1], "base_symbol": market["base_symbol"],
            "asset_id": market.get("coingecko_id"), "spread_bps": str(spread),
            "buy": {k: str(v) if isinstance(v, Decimal) else v for k, v in buy.items()},
            "sell": {k: str(v) if isinstance(v, Decimal) else v for k, v in sell.items()},
            "rule_checks": sizing,
            "snapshot": {"order_book_id": market["orderbook"].get("order_book_id"),
                         "provider_timestamp": market["orderbook"].get("provider_timestamp"),
                         "depth_levels": market["orderbook"].get("depth_levels")}
        })
    assets = sorted({row["base_symbol"] for row in candidates})
    return {
        "stable_market_rows": len(stable), "both_sides_1000usdt_depth_rows": depth_rows,
        "candidate_market_rows": len(candidates), "candidate_assets": len(assets),
        "candidate_symbols": assets,
        "candidate_venues": {v: sum(row["provider"] == v for row in candidates) for v in sorted({row["provider"] for row in candidates})},
        "rule_sizing_failures": sizing_failures, "markets": candidates
    }

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("rounds", nargs=3)
    parser.add_argument("--output", default="kifpool-execution-audit.json")
    args = parser.parse_args()
    result = audit(args.rounds)
    Path(args.output).write_text(json.dumps(result, indent=2) + "\\n")
    print(json.dumps({k: v for k, v in result.items() if k != "markets"}, indent=2))

if __name__ == "__main__": main()
