import importlib.util, unittest
spec=importlib.util.spec_from_file_location("audit","scripts/kifpool_execution_audit.py")
audit=importlib.util.module_from_spec(spec); spec.loader.exec_module(audit)
class AuditTests(unittest.TestCase):
 def market(self):
  return {"orderbook":{"best_bid":"99","best_ask":"100","bids":[["99","20"]],"asks":[["100","20"]]},"market_rules":{"quantity_step":"0.001","min_base_amount":"0.001","min_quote_amount":"1","max_base_amount":"100","max_quote_amount":"100000"}}
 def test_exact_quote_depth_and_zero_slippage(self):
  r=audit.side_fill(self.market(),"buy"); self.assertEqual(r["quote"],audit.D("1000")); self.assertEqual(r["slippage_bps"],audit.D(0))
 def test_insufficient_depth_rejected(self):
  m=self.market(); m["orderbook"]["asks"]=[["100","2"]]; self.assertIsNone(audit.side_fill(m,"buy"))
 def test_spread_uses_midpoint_bps(self):
  self.assertEqual(audit.spread_bps(self.market()),audit.D("20000")/audit.D("199"))
 def test_rule_cap_detected(self):
  m=self.market(); m["market_rules"]["max_base_amount"]="9"; self.assertIn("max_base_amount",audit.size_rule_check(m,"buy")["failures"])
if __name__=="__main__": unittest.main()
