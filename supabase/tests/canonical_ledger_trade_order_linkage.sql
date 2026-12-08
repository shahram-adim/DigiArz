\set ON_ERROR_STOP on
DO $$
DECLARE
  v_trade_unique boolean;
  v_ledger_trade_order_fk boolean;
  v_trade_order_check boolean;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM pg_constraint c
    WHERE c.conrelid='public.canonical_demo_trades'::regclass
      AND c.contype='u'
      AND pg_get_constraintdef(c.oid) LIKE 'UNIQUE (id, order_id, user_id)%'
  ) INTO v_trade_unique;

  SELECT EXISTS (
    SELECT 1 FROM pg_constraint c
    WHERE c.conrelid='public.canonical_demo_ledger_entries'::regclass
      AND c.contype='f'
      AND pg_get_constraintdef(c.oid) LIKE 'FOREIGN KEY (trade_id, order_id, user_id)%'
  ) INTO v_ledger_trade_order_fk;

  SELECT EXISTS (
    SELECT 1 FROM pg_constraint c
    WHERE c.conrelid='public.canonical_demo_ledger_entries'::regclass
      AND c.contype='c'
      AND pg_get_constraintdef(c.oid) LIKE '%trade_id IS NULL OR order_id IS NOT NULL%'
  ) INTO v_trade_order_check;

  IF NOT v_trade_unique OR NOT v_ledger_trade_order_fk OR NOT v_trade_order_check THEN
    RAISE EXCEPTION 'Ledger trade/order linkage guard missing: unique %, composite FK %, null guard %',
      v_trade_unique, v_ledger_trade_order_fk, v_trade_order_check;
  END IF;
END $$;
SELECT 'canonical ledger trade/order linkage constraints: PASS' AS result;
