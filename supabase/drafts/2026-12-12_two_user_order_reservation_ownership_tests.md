# Two-user order/reservation ownership tests — 2026-12-12

Target: isolated Supabase test project `DigiArz-Recovery-Test` (`zrriqwyolcjhbappocuw`). No Production execution.

Method:
- Created two synthetic profiles, two pending limit orders, and one reserved balance per user inside one transaction.
- Switched between two synthetic authenticated JWT subjects (A and B).
- Queried both order IDs through `get_my_order_reservations(uuid[])`.
- Tried cancelling A's order as B.
- Deactivated B within the same transaction and tried cancelling B's own order.
- Verified both reservations remained reserved with zero released amount, then ended transaction with ROLLBACK.

Results: 4/4 checks passed.
| Test | Result |
|---|---|
| A reads own reservation only when requesting A+B order IDs | PASS — exactly A row |
| B reads own reservation only when requesting A+B order IDs | PASS — exactly B row |
| B attempts to cancel A's limit order | PASS — denied with “Order not found” |
| Inactive B attempts to cancel own limit order | PASS — denied with “Account is inactive” |

Integrity after probes: both reservation rows remained `reserved`, released amount remained zero; two synthetic order fixtures existed only inside the transaction and were rolled back.

Interpretation:
- Reservation RPC correctly scopes rows to caller identity.
- Cancellation verifies order ownership.
- Current test-project `cancel_limit_order` explicitly blocks inactive accounts. This differs from an older source-review assumption; the live test-project definition is authoritative for this test. If product policy intends inactive users to cancel and release funds, that is a separate design decision and must not be changed without approval.
- Test project only; verify production deployed definitions separately before claiming production runtime parity.

No persistent data, schema, grants, policies, Auth configuration, Cron, worker, or order-engine changes.
