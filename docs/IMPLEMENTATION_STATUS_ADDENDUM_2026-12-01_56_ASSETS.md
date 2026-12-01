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


## تأیید نهایی CI تست کاتالوگ و RLS — ۱ دسامبر ۲۰۲۶
- [x] CI run #2986 با شناسه `46728355029` روی HEAD برابر `15f34112d9637f2dd757342c1259dd26b4cb716d` با نتیجه `success` تکمیل شد.
- [x] تنها job این اجرا، `exact-decimal`، با نتیجه موفق پایان یافت؛ تست کاتالوگ canonical و RLS/grants در PostgreSQL 17 دورریختنی اجرا شد.
- [x] لاگ job با exit موفق پایان یافت؛ پیام‌های ERROR داخل لاگ مربوط به تست‌های منفی/آزمون‌های عمداً ناموفق برای بررسی rollback هستند و نتیجه نهایی job شکست نیست.
- [!] این موفقیت فقط صحت تست‌های ایزوله روی فایل‌های Draft را نشان می‌دهد؛ جداول Draft در Production ایجاد نشده‌اند و ۵۶ دارایی هنوز در UI زنده قابل مشاهده نیستند.
- [ ] گام بعدی: پیاده‌سازی read path کاتالوگ مستقل از ticker و طراحی writer/refresh قیمت canonical، سپس تست مستقل نمایش چند دارایی هم‌نماد؛ پس از آن بررسی پیوستگی شناسه در کل چرخه سفارش/رزرو/worker. Migration ledger hard stop پابرجاست.
- [x] PR #73 همچنان Open/Draft/Unmerged است؛ هیچ Production write، migration، db push، merge، deploy، pair activation یا تغییر موتور سفارش انجام نشد.


## پیاده‌سازی read adapter کاتالوگ canonical و مجوز writer — ۱ دسامبر ۲۰۲۶
- [x] در Draft SQL تابع `get_canonical_market_catalog()` اضافه شد؛ خروجی یک ردیف برای هر `coingecko_id` است، حتی در صورت ticker مشترک.
- [x] تابع فقط quoteهای حداکثر ۲ دقیقه‌ای را برمی‌گرداند؛ برای quote قدیمی یا غایب مقدار قیمت NULL است و قیمت از ticker یا منبع دیگر حدس زده نمی‌شود.
- [x] مجوز خواندن RPC برای anon/authenticated و مجوز نوشتن محدود به service_role برای catalog/alias/quote اضافه شد؛ sequence شناسه alias نیز برای service_role مجاز شد. نقش‌های مرورگر همچنان read-only هستند.
- [x] تست PostgreSQL 17 گسترش یافت: دو دارایی با نماد AAA باید دو ردیف مستقل بدهند؛ quote تازه نمایش داده شود و quote پنج‌دقیقه‌ای NULL بماند؛ دسترسی نوشتن client رد و دسترسی writer server بررسی شود.
- [!] این‌ها فقط در فایل Draft و تست CI هستند؛ نه Migration و نه Production. UI هنوز به این RPC متصل نشده، چون تابع در دیتابیس زنده وجود ندارد.
- [ ] گام بعدی: اجرای CI روی HEAD جدید؛ سپس افزودن client read adapter/UI با feature flag خاموش تا زمان وجود backend، و طراحی canonical quote ingestion از observationهای منبع‌دار. هیچ pair یا worker مالی نباید تا تکمیل stable pair identity فعال شود.
- [x] هیچ Production write، migration، db push، merge، deploy، pair activation یا تغییر موتور سفارش انجام نشد.


## نتیجهٔ CI و وضعیت read path کاتالوگ — ۱ دسامبر ۲۰۲۶
- [x] CI run #2991 با شناسه `46729804768` روی HEAD `b02133cf3ab76d64ba2d0455aec7cf1147a0ac9d` با نتیجهٔ `success` تکمیل شد؛ تست‌های Draft کاتالوگ، duplicate ticker، quote freshness و مجوزهای RLS/grants در PostgreSQL 17 دورریختنی سبز هستند.
- [x] PR #73 همچنان Open/Draft/Unmerged است و mergeable گزارش شده؛ این وضعیت مجوز merge نیست.
- [!] بررسی مجدد UI نشان داد `loadFeaturedMarketAssets()` و `renderMarkets()` هنوز ردیف‌ها را با `symbol` یکتا می‌کنند و chart/sparkline/favorite نیز ticker-based است. اتصال مستقیم canonical rows به این renderer می‌تواند دو دارایی مستقل با نماد یکسان را اشتباه یکی کند یا نمودار/قیمت اشتباه نشان دهد.
- [!] بنابراین read path UI تا زمان طراحی و تست renderer مبتنی بر `coingecko_id` و دریافت canonical quote مستقل، به Production متصل نمی‌شود؛ catalog-only rows نباید به chart یا معامله ticker-based هدایت شوند.
- [x] وضعیت تعدادها: ۳۱۰ دارایی قبلی در catalog/listing ثبت شده‌اند؛ ۵۶ دارایی در ۲۸ گروه ticker collision هنوز به فهرست زنده افزوده نشده‌اند. Draft canonical seed برای پذیرش مستقل بر اساس `coingecko_id` آماده است، اما تا رفع Migration ledger hard stop در Production قابل مشاهده نیست.
- [ ] گام بعدی: ساخت renderer مجزای canonical با کلید `coingecko_id`، تست تکرار ticker و غیرفعال بودن chart/trade برای catalog-only، سپس canonical quote ingestion. Migration ledger (۱۷ منبع SQL مفقود، ۲۰ timestamp mismatch و دو migration محلی متعارض) همچنان مانع هرگونه merge/deploy/db push است.
- [x] هیچ Production write، Migration، merge، deploy، pair activation یا تغییر موتور سفارش انجام نشد.


## آماده‌سازی UI با هویت مستقل canonical — ۱ دسامبر ۲۰۲۶
- [x] در `index.html` renderer جداگانهٔ canonical catalog آماده شد؛ کلید DOM هر ردیف `coingecko_id` است، نام/تصویر از رکورد canonical می‌آید و قیمت فقط از `price_usd` خروجی RPC خوانده می‌شود.
- [x] مسیر canonical از ticker-based chart، sparkline، favorite و معامله جداست؛ ردیف‌ها صریحاً catalog-only هستند و هیچ handler نمودار/سفارش ندارند.
- [x] نمایش این بخش پشت `CANONICAL_CATALOG_UI_ENABLED=false` قفل است؛ تا قبل از تأیید و اعمال Migration امن، UI آن را فعال یا RPC جدید را روی Production صدا نمی‌زند.
- [x] تست منبعی به `tests/index-syntax.test.js` افزوده شد تا feature gate، کلید canonical، منبع قیمت و عدم اتصال به chart/trade را کنترل کند. استخراج و compile اسکریپت فعلی `index.html` با JavaScript parser موفق بود.
- [ ] اجرای CI برای commit `9e910d20926c30c7ed4b7a5471ed127a27c7693c` هنوز در GitHub گزارش نشده؛ تا ثبت نتیجه، این تست CI-verified محسوب نمی‌شود.
- [ ] گام بعد: دریافت نتیجه CI، سپس افزودن fixture مستقل برای ۲۸ collision group و بررسی provenance/نام فارسی برای هر exchange alias. هیچ نام فارسی از روی ticker حدس زده نمی‌شود.
- [x] PR #73 همچنان Draft و Unmerged است؛ هیچ Production write، migration، merge، deploy یا فعال‌سازی جفت‌ارز انجام نشده است.


## بازبینی read-only منابع واقعی ۵۶ دارایی — ۱ دسامبر ۲۰۲۶
- SELECT روی Production تأیید کرد ۵۶ شناسهٔ یکتای canonical هنوز در `admin_market_listings` نیستند؛ این ۵۶ شناسه روی ۳۲ ticker مستقل پخش شده‌اند.
- تفکیک observationهای unlisted: Bit24 = ۸ شناسه / ۱۶ بازار، Kifpool = ۳۲ شناسه / ۳۲ بازار، Tabdeal = ۲۴ شناسه / ۴۷ بازار؛ هم‌پوشانی بین صرافی‌ها وجود دارد، بنابراین مجموع سه عدد تعداد دارایی یکتا نیست.
- از ۵۶ شناسه، ۳۲ شناسه دست‌کم یک نام فارسی قابل استناد در payload صرافی دارند: Bit24 در `source_payload.base_coin.fa_name` و Kifpool در `source_payload.faName`. برای ۲۴ مورد دیگر نام فارسی قابل اتکا در این دو فیلد مشاهده نشد و نباید از روی ticker حدس زده شود.
- Draft RPC `get_canonical_market_catalog()` اکنون `name_fa` را با اولویت Bit24 سپس Kifpool و فقط از observationهای active+matched می‌خواند؛ تست fixture برای هر دو شکل payload اضافه شد. UI نام فارسی را در صورت وجود نمایش می‌دهد و در غیر این صورت نام انگلیسی canonical را نگه می‌دارد.
- CI #2999 / `46731711393` روی HEAD `b8b92238b4e96e17b83a42d4da8d0361ffecc508` در حال اجراست؛ نتیجه نهایی هنوز دریافت نشده است.
- این شمارش‌ها SELECT-only هستند؛ هیچ Production write یا Migration اجرا نشده است.


## حجم کامل کاتالوگ سه صرافی در Production — SELECT-only
- شمارش کامل active+matched از سه صرافی نشان داد ۱٬۱۸۵ شناسهٔ یکتای CoinGecko با ۱٬۱۶۲ ticker در observationها وجود دارد.
- از این تعداد ۱٬۱۲۹ شناسه از قبل در `admin_market_listings` هستند و ۵۶ شناسه هنوز نیستند؛ این ۵۶ مورد همان gap فعلی است.
- Draft seed فعلی همهٔ ۱٬۱۸۵ شناسهٔ active+matched سه صرافی را در جدول canonical جدید وارد می‌کند؛ در نتیجه کاتالوگ canonical کامل سه صرافی را می‌سازد، نه فقط ۵۶ مورد جدید را. ۵۶ مورد، افزایش نسبت به فهرست فعلی است.
- هیچ‌کدام از این اعداد به معنی fresh quote یا demo-tradable بودن نیست؛ canonical catalog فقط هویت و نمایش را پوشش می‌دهد.


## تفاوت نماد بازار صرافی با نماد canonical — بازبینی ۵۶ مورد
- در ۵۶ داراییِ هنوز لیست‌نشده، ۲۸ نماد canonical وجود دارد، اما ۳۲ نماد پایهٔ صرافی در observationها ثبت شده است.
- برای ۴ دارایی، نماد پایهٔ صرافی با نماد canonical فرق دارد (۴ market alias). بنابراین `market_symbol` و `base_symbol` باید به‌عنوان alias منبع حفظ شوند؛ هرگز از روی ticker یا تبدیل سادهٔ suffix، شناسهٔ canonical ساخته نمی‌شود.
- Renderer از `crypto_assets.symbol` برای برچسب canonical و از `coingecko_id` برای هویت ردیف استفاده می‌کند؛ mapping معاملاتی همچنان مسدود است.


## نتیجهٔ نهایی CI و پیشرفت بازیابی Migrationها — ۱ دسامبر ۲۰۲۶
- [x] CI #2999 / run `46731711393` روی commit `b8b92238b4e96e17b83a42d4da8d0361ffecc508` با SUCCESS پایان یافت؛ تمام ۳۴ مرحلهٔ workflow موفق شدند، از جمله Node/browser tests و canonical asset catalog در PostgreSQL 17.
- [x] با خواندن read-only جدول `supabase_migrations.schema_migrations` مشخص شد تمام ۵۵ migration اعمال‌شده دقیقاً یک statement متن SQL در `statements[1]` دارند.
- [x] هر ۵۵ SQL اعمال‌شده در `supabase/recovered_migrations/` بازیابی و commit شد؛ این مسیر فقط evidence archive است و خارج از `supabase/migrations/` نگه داشته شده.
- [x] مقایسهٔ ۲۰ timestamp mismatch نشان داد ۱۶ متن با فایل محلی byte-identical، سه مورد اختلاف صرفاً قالب‌بندی/پایان فایل، و یک مورد اختلاف محتوایی در migration مربوط به Kifpool دارد.
- [x] در ۱۸ فایل دارای timestamp ظاهراً دقیق نیز تفاوت محتوا پیدا شد؛ مورد مهم دیگر migration افزایش دقت قیمت micro-asset است که نسخهٔ ledger با فایل محلی از نظر transaction wrapper و `DROP VIEW` تفاوت دارد. پس timestamp به‌تنهایی کافی نیست.
- [ ] گام بعدی: ساخت migration set canonical دقیقاً مطابق ۵۵ نسخهٔ ledger، خارج‌کردن دو migration محلیِ قدیمیِ KuCoin/Gate.io از مسیر replay، سپس اجرای replay کامل روی PostgreSQL 17 دورریختنی و تطبیق function/cron/grants/RLS.
- [!] hard stop تا پایان replay پابرجاست. هیچ db push، Migration، Production write، merge یا deploy انجام نشده است؛ PR #73 همچنان Draft است.


## وضعیت قیمت ۵۶ داراییِ خارج از فهرست — SELECT-only
- بررسی `crypto_assets.current_price_usd/last_updated` بر اساس ۵۶ شناسهٔ یکتا نشان داد: ۰ قیمت تازه‌تر از ۲ دقیقه، ۵۶ قیمت قدیمی، و ۰ مقدار قیمت خالی.
- قدیمی بودن مقدار به معنی صفر بودن قیمت نیست؛ اما هیچ‌کدام برای نمایش به‌عنوان قیمت زنده یا مبنای معامله معتبر نیستند. Renderer canonical در این حالت `—` نمایش می‌دهد.
- مسیر refresh فعلی به‌صورت ticker-based به دارایی‌های collisionدار وصل نمی‌شود. برای قیمت تازه باید quote source با canonical ID یا alias اثبات‌شده و بدون ambiguity طراحی و در محیط دورریختنی تست شود.
