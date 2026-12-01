# Implementation status addendum — 2026-12-01 — 56 exchange assets

- Live Production SELECT reconfirmed exactly 56 unlisted canonical IDs in 28 ticker-collision groups across Bit24, Kifpool and Tabdeal.
- Source evidence review is recorded in `docs/EXCHANGE_ASSET_COLLISION_REVIEW_2026-12-01.md`.
- Exchange payload identity quality differs: Kifpool provides asset names/nameId; Bit24 provides base_coin name/fa_name; Tabdeal observations currently provide ticker/pair/price only. A ticker-only Tabdeal match is not enough to select a canonical CoinGecko ID.
- AERO requires special alias/migration treatment: current CoinGecko pages describe the Aero rebrand/migration from Aerodrome Finance; the two IDs should not be treated as two simultaneously tradable assets without contract provenance.
- **No catalog insert for these 56 was made.** The Production trigger prevents duplicate tickers, and the price/order path is still ticker-keyed. Bypassing it or making up alternate tickers could misroute prices.
- No Production writes, migrations, pair activation, price writes, order-engine changes, wallet/balance changes, merge, deployment or db push were performed.
- PR #73 remains Draft. CI run #2976 (`46723155824`) on the pre-documentation HEAD was green.
- Next implementation gate: add canonical asset/pair identity for catalog and price refresh, then propagate stable pair identity through the entire order/reservation/worker/cancel/conditional/Stop-Limit lifecycle; add source-faithful tests. Reconcile missing applied migration sources and timestamp mismatches before any deployable migration.


## اجرای گام اول طراحی کاتالوگ canonical — ۱ دسامبر ۲۰۲۶
- [x] فایل Draft غیرقابل‌اجرا به‌صورت خودکار ساخته شد: `supabase/drafts/2026-12-01_canonical_asset_catalog_identity_v1.sql`.
- [x] طراحی، کاتالوگ نمایشی را با کلید `coingecko_id` از ticker جدا می‌کند؛ بنابراین چند دارایی واقعی با نماد یکسان می‌توانند مستقل نمایش داده شوند.
- [x] جدول alias منبع‌محور برای نماد بازار هر صرافی و جدول quote با کلید canonical ID پیشنهاد شد؛ داده‌های legacy `market_prices` دست‌نخورده می‌مانند.
- [x] Seed پیشنهادی از observationهای active+matched سه صرافی، دارایی‌ها را فقط به کاتالوگ نمایشی وارد می‌کند؛ alias مبهم، قیمت یا pair تولید نمی‌کند.
- [!] این فایل فقط در شاخه Draft ثبت شده است؛ نه روی Production اجرا شده و نه CI/محیط PostgreSQL دورریختنی آن را هنوز اجرا کرده است.
- [!] هنوز تغییر UI برای خواندن catalog جدید و مهاجرت refresh/consumerهای قیمت انجام نشده؛ بنابراین ۵۶ ارز در نسخهٔ زندهٔ برنامه قابل‌مشاهده نشده‌اند.
- [!] PR #73 باید Draft بماند؛ migration ledger hard stop پابرجاست. هیچ Merge/Deploy/db push/Production write، pair activation یا تغییر موتور سفارش انجام نشده است.
- [ ] گام فوری بعد: تست source-faithful این DDL در PostgreSQL 17 دورریختنی، سپس پیاده‌سازی read path کاتالوگ و refresh canonical quote به‌صورت مستقل از ticker.

## افزودن regression test برای Draft کاتالوگ — ۱ دسامبر ۲۰۲۶
- [x] تست `supabase/tests/canonical_asset_catalog_draft.sql` اضافه شد؛ fixture دو دارایی مستقل با ticker یکسان را بررسی می‌کند.
- [x] تست پذیرش distinct canonical IDها از observationهای active+matched سه صرافی را بررسی می‌کند و inactive، ambiguous و exchangeهای خارج از scope را کنار می‌گذارد.
- [x] postconditionها تضمین می‌کنند seed هیچ alias، quote یا demo pair نسازد و کلید اصلی کاتالوگ `coingecko_id` باشد.
- [x] مرحله اجرای تست به `.github/workflows/exact-decimal-tests.yml` اضافه شد و فقط در دیتابیس موقت PostgreSQL 17 اجرا می‌شود.
- [!] این تست در commitهای تازه اضافه شده و نتیجه CI آن هنوز باید از GitHub Actions خوانده شود؛ نتیجهٔ run قبلی را به این تغییرات تعمیم نمی‌دهیم.
- [!] این تست contract/schema seed را پوشش می‌دهد؛ RLS/grants، UI read path، canonical quote refresh و lifecycle سفارش هنوز تکمیل نشده‌اند. Draft همچنان deployable نیست.
- [x] هیچ Production write، Migration، merge، deploy، pair activation یا تغییر سفارش/رزرو/کیف پول انجام نشد.
