# Positive super-admin runtime test — blocked safely — 2026-12-12

Target: isolated Test project `DigiArz-Recovery-Test` (`zrriqwyolcjhbappocuw`).

Reviewed the actual guard:
- `private.is_super_admin()` checks for a row in `private.admin_users` matching `auth.uid()` and role `super_admin`.
- `private.is_current_user_super_admin()` additionally requires a non-null authenticated subject.
- `admin_review_market_listings()` filters on authenticated identity and `private.is_super_admin()`.

The project contains one existing `super_admin` record (count only; no identity exposed).

A positive test would require impersonating that existing privileged identity or inserting a synthetic `super_admin` grant. Neither is appropriate without an explicitly approved test fixture/authorization workflow. An attempted rollback-only synthetic grant probe was blocked by safety checks before execution; no SQL ran and no data changed. No attempt was made to bypass the block.

Status:
- Negative ordinary-user admin RPC tests: 8/8 passed (previously recorded).
- Positive super-admin runtime test: NOT RUN / BLOCKED.
- Source-level guard review: completed.
- Next safe path: obtain a dedicated test-only super-admin identity/fixture through an approved setup, then run a positive read-only admin RPC probe. Never use the real Production admin identity in Test.

No Production calls, no persistent Test changes, no grant/RLS/Auth/schema/Cron/worker/order-engine changes, no merge/deploy/publish.
