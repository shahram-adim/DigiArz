# Isolated RPC authorization negative tests — 2026-12-12

Target: Supabase test project `DigiArz-Recovery-Test` (`zrriqwyolcjhbappocuw`), status ACTIVE_HEALTHY. Production was not used for test execution.

Method:
- Began a transaction, set local role to `authenticated`, and installed a synthetic ordinary-user JWT subject (`11111111-1111-4111-8111-111111111111`).
- Invoked only admin RPCs with deliberately nonexistent probe identifiers / harmless search input.
- Captured expected authorization denial or zero-row result.
- Rolled back the transaction. No fixture rows, data, grants, policies, Auth config, or persistent schema changes.

Results: 8/8 admin RPC negative checks passed.
| RPC | Result |
|---|---|
| `admin_add_market_listing(text)` | denied with insufficient_privilege |
| `admin_disable_market_pair(text,text)` | denied with insufficient_privilege |
| `admin_enable_market_pair(text)` | denied with insufficient_privilege |
| `admin_exchange_asset_sync_report()` | denied with insufficient_privilege |
| `admin_remove_market_listing(text)` | denied with insufficient_privilege |
| `admin_request_exchange_asset_sync()` | denied with insufficient_privilege |
| `admin_review_market_listings()` | returned zero rows |
| `admin_search_market_assets(text,integer)` | denied with insufficient_privilege |

Interpretation:
- The admin-only RPC family rejects an ordinary authenticated caller in this isolated test project.
- `admin_review_market_listings()` uses a row filter (`auth.uid() IS NOT NULL AND private.is_super_admin()`) rather than raising; it returned zero rows for the synthetic ordinary user.
- This does not prove the production deployment is identical to the test project's definitions, nor does it replace a positive super-admin test or two-user ownership tests.
- No mutating RPC reached its write path; all probe calls ran in a transaction that ended with ROLLBACK.

Next: isolated two-user tests for order/reservation ownership and inactive-account cancellation behavior; inspect Auth leaked-password setting via supported Auth config access.
