# وضعیت اجرایی Kifpool، Bit24 و Tabdeal — ۳۰ نوامبر ۲۰۲۶

## مبنا و ایمنی
- مخزن: `shahram-adim/DigiArz`
- PR: #70، شاخه `feature/iran-exchange-expansion-raastin-sarmayex-2026-11-29`
- HEAD بررسی‌شده: `13d74a15a2f47febccbaa4feb5c8308ace24d646`
- PR باز، Draft، ادغام‌نشده و mergeable است.
- این گزارش فقط وضعیت موجود در Production snapshot و کد/تست شاخه را تفکیک می‌کند.
- هیچ API خصوصی، secret، موجودی حساب، سفارش، wallet endpoint، Production write، migration، deploy، sync زنده یا تغییر cron/worker اجرا نشده است.

## Kifpool
### وضعیت داده در Production snapshot
| معیار | تعداد |
|---|---:|
| Observed | 1,272 |
| Active | 1,272 |
| Matched | 1,121 |
| Ambiguous | 19 |
| Pending | 90 |
| Unmatched | 42 |
| DigiArz demo-tradable mapped assets | 359 |

تعریف demo-tradable: دارایی canonical فعال و curated به‌همراه قیمت مثبت و تازه و demo pair فعال در DigiArz؛ این عدد معامله‌پذیری واقعی در Kifpool نیست.

### پیاده‌سازی و آزمون
- صفحه‌بندی offset/limit با page size پیش‌فرض 2,000 موجود است.
- خطای HTTP/GraphQL/JSON، صفحه تکراری، پاسخ ناقص و overflow عددی fail-closed می‌شوند.
- تست آفلاین 4,500 ردیف در سه صفحه و مضرب دقیق 4,000 با صفحه پایانی خالی را پوشش می‌دهد.
- تطبیق aliasهای مستند GNS → `gains-network` و ETNM → `electroneum` در draft SQL و fixture دورریختنی آزموده شده است؛ این اصلاحات هنوز در Production اعمال نشده‌اند.
- 90 مورد Pending فاقد CoinGecko ID متصل معتبرند؛ 19 مورد Ambiguous و 42 مورد Unmatched نیز بدون شاهد هویت/شبکه/قرارداد جدید نباید با ticker-only حدس زده شوند.

نتیجه: صفحه‌بندی Kifpool تکمیل و در CI تأیید شده؛ کار باقیمانده، حل هویت موارد مبهم/بدون شناسه با شواهد معتبر است، نه بازنویسی pagination.

## Bit24
### وضعیت داده در Production snapshot
| معیار | تعداد |
|---|---:|
| Observed | 351 |
| Active | 351 |
| Matched | 291 |
| Ambiguous | 26 |
| Pending | 34 |
| Unmatched | 0 |
| DigiArz demo-tradable mapped assets | 89 |

این شمارش، snapshot موجود Production است و نباید به‌عنوان اجرای موفق Adapter جدید v2 یا تأیید وضعیت Spot تعبیر شود.

### قرارداد و کد فعلی شاخه
- قرارداد رسمی مستند: `GET https://rest.bit24.cash/pro/capi/v2/markets` با هدر `X-BIT24-APIKEY`.
- Parser فعلی nested `base_coin` و `quote_coin`، نام فارسی، شناسه بازار و صفحه‌بندی `data.results[]` را می‌خواند.
- کلید فقط از متغیر محیطی `BIT24_API_KEY` خوانده می‌شود؛ در نبود کلید، پیش از درخواست شبکه fail-closed می‌کند.
- مستند v2 فقط `margin_order_status` و `bot_order_status` را نمونه می‌زند؛ هیچ‌کدام مجوز Spot نیستند. Adapter فقط `is_spot_trading_allowed === true` صریح را فعال می‌شمارد.
- endpoint کیف پول `/asset/capi/v1/wallet/assets` به‌علت بازگرداندن balance/available_balance/in_orders برای discovery یا CI استفاده نمی‌شود.
- fixture آفلاین، صفحه‌بندی، هدر API key، عدم نشت کلید به payload، نگاشت base/quote و fail-closed بودن Spot را پوشش می‌دهد؛ fixture زنده و مجاز Bit24 هنوز وجود ندارد.

### مانع قطعی
دو مورد باید از Bit24 به‌صورت رسمی روشن شود:
1. آیا فیلد `markets[].is_active` در پاسخ wallet/assets دقیقاً وضعیت فعال بودن Spot است؟
2. آیا endpoint مستقل read-only برای وضعیت Spot بازارها وجود دارد که بدون برگرداندن اطلاعات موجودی/حساب قابل استفاده باشد؟

تا دریافت پاسخ، API key جدیدی ساخته/درج نمی‌شود و هیچ endpoint حسابی فراخوانی نمی‌شود. کلید نباید در چت یا سورس مخزن ارسال شود.

## Tabdeal
### وضعیت داده در Production snapshot
| معیار | تعداد |
|---|---:|
| Observed | 1,138 |
| Active | 1,138 |
| Matched | 331 |
| Ambiguous | 127 |
| Pending | 658 |
| Unmatched | 22 |
| DigiArz demo-tradable mapped assets | 98 |

این اعداد snapshot Production هستند، نه شمارش تازه از endpoint در این بررسی.

### قرارداد و کد
- مسیر عمومی مستند/SDK: `https://api1.tabdeal.org/r/api/v1/exchangeInfo`.
- قرارداد رسمی `exchangeInfo` پاسخ آرایه top-level و فیلدهای `symbol`, `status`, `baseAsset`, `quoteAsset`, `isSpotTradingAllowed` را تعریف می‌کند.
- Adapter فقط آرایه top-level را می‌پذیرد؛ wrapperهای حدسی را رد می‌کند.
- بازار تنها وقتی active است که `status === "TRADING"` و `isSpotTradingAllowed === true` باشد.
- تست‌های parser، هویت جفت، بازار متوقف، بازار غیر Spot، داده ناقص و رد wrapperهای تأییدنشده را پوشش می‌دهند.
- تلاش برای بازکردن مستقیم endpoint از ابزار مرورگر در این بررسی قابل بازیابی نبود؛ بنابراین snapshot زنده/fixture ضبط‌شده ادعا نمی‌شود.

## CI روی HEAD بررسی‌شده
- Iranian exchange matching integration: run `46443414893` — success؛ تست adapterهای Bit24/Kifpool/Tabdeal، extraction، PostgREST mock، harness و PostgreSQL دورریختنی اجرا شدند.
- Exact decimal tests: run `46443414850` — success؛ type-check تابع sync، تست pagination Kifpool، Bit24 و Tabdeal و تمام regressionهای مالی اجرا شدند.
- Iranian exchange live read-only snapshot: run `46443414790` — success؛ این workflow فقط snapshot عمومی Arzinja P2P را اجرا می‌کند، نه Kifpool/Bit24/Tabdeal.
- تست‌ها آفلاین/با fixture مصنوعی هستند مگر workflow صریحاً منبع زنده را ذکر کند.

## گام‌های باقیمانده
1. Kifpool: فقط پرونده‌های Pending/Ambiguous/Unmatched با CoinGecko ID، قرارداد/شبکه یا نام‌گذاری معتبر بررسی شوند؛ pagination بازنویسی نشود.
2. Bit24: پاسخ رسمی درباره Spot status و endpoint کم‌داده read-only گرفته شود؛ پس از آن، فقط با secret موجود و مجاز، fixture زندهٔ فاقد اطلاعات حساب تهیه شود.
3. Tabdeal: پس از فراهم‌شدن دسترسی شبکه به endpoint عمومی، یک snapshot GET-only نسخه‌دار تهیه و تعداد بازارهای TRADING + Spot با Production snapshot مقایسه شود؛ تا آن زمان قرارداد و parser مستند/آزموده‌اند، اما live snapshot تأیید نشده است.
4. سپس fixture آفلاین/CI تا مرحله matcher و curated listing برای Tabdeal گسترش یابد، بدون فعال‌سازی demo pair خودکار.

## خط قرمز
این مرحله هیچ Migration، db push، Merge، Deploy، Production write، کیف پول/موجودی، سفارش، Cron/worker یا موتور سفارش را تغییر نمی‌دهد. PR #70 باید Draft باقی بماند.


## Verification refresh — HEAD `843c78461040218cbdcac498ee53aa3d97c41f1a`
- PR #70 was re-read after the report commit: open, Draft, unmerged, mergeable=true; current changed-file count 49.
- Matching integration run `46444473687`: completed success.
- Exact decimal run `46444474070`: completed success. All 35 numbered test steps completed successfully, including Kifpool pagination, Bit24 pagination, Tabdeal exchangeInfo parser, provider extraction regressions, isolated order lifecycle and race tests, and atomic Toman history writer.
- Live read-only snapshot run `46444473685`: completed success, but this workflow only runs the Arzinja public P2P snapshot. It is not evidence of live Kifpool, Bit24 or Tabdeal API responses.
- Therefore Kifpool pagination and Bit24/Tabdeal adapter contract tests are CI-verified on this HEAD; Bit24 Spot semantics and fresh live snapshots for these three providers remain unresolved.
- No production endpoint was called from this verification, no account data or credentials were read, and no production write/migration/deploy/merge occurred.

## به‌روزرسانی snapshot عمومی Tabdeal — ۳۰ نوامبر ۲۰۲۶
- قرارداد عمومی رسمی Tabdeal از مسیر GET https://api1.tabdeal.org/r/api/v1/exchangeInfo در یک job مستقل GET-only اضافه شد.
- اسکریپت supabase/tests/tabdeal_live_snapshot.ts فقط endpoint عمومی exchangeInfo را می‌خواند؛ هیچ token، API key، حساب، wallet یا داده سفارش استفاده نمی‌شود.
- Parser موجود بدون تغییر استفاده می‌شود: پاسخ باید آرایه top-level معتبر باشد و فقط status=TRADING به‌همراه isSpotTradingAllowed=true به‌عنوان Spot فعال شمرده می‌شود.
- خروجی snapshot فقط زمان دریافت، تعداد ردیف‌ها، تعداد دارایی‌های پایه، شمارش quoteها و نمادهای Spot فعال را گزارش می‌کند؛ payload کامل provider ذخیره/چاپ نمی‌شود.
- Workflow فقط مجوز شبکه api1.tabdeal.org را برای job Tabdeal می‌دهد و job Arzinja را مستقل نگه می‌دارد.
- این تغییر روی شاخه Draft است؛ نتیجه live Tabdeal تا پایان job تازه هنوز تأیید نشده و نباید شمارش یا موفقیت فرض شود.
- روی HEAD پیش از این تغییر، run 46444904542 برای Arzinja snapshot موفق بود، Matching run 46444904316 موفق بود و Exact Decimal run 46444904349 هنگام ثبت این یادداشت هنوز در مرحله ۳۰ از ۳۵ (Stop-Limit race) در حال اجرا بود.
- هیچ API زندهٔ Bit24 یا Kifpool فراخوانی نشده؛ Kifpool GraphQL همچنان فقط قرارداد POST موجود و تست pagination آفلاین دارد. Bit24 نیز به‌علت ابهام Spot و نیاز به credential از این snapshot حذف است.
- هیچ Production write، migration، db push، deploy، sync عملیاتی، cron/worker یا تغییر موتور سفارش انجام نشده است.

## نتیجهٔ snapshot زندهٔ Tabdeal — ۳۰ نوامبر ۲۰۲۶
- پس از اجرای GET-only روی endpoint عمومی exchangeInfo، workflow run 46445761027 با نتیجه success تکمیل شد؛ job مستقل Tabdeal و job Arzinja هر دو موفق بودند.
- Snapshot Tabdeal در 2026-11-30T15:03:03Z: تعداد کل/معتبر بازارها 1,015؛ تعداد بازارهای دارای status=TRADING و isSpotTradingAllowed=true برابر 1,015؛ تعداد دارایی‌های پایه یکتا 510؛ quoteها: IRT برابر 506 بازار و USDT برابر 509 بازار.
- اختلاف مجموع quoteها با تعداد کل ردیف‌ها وجود ندارد: 506 + 509 = 1,015.
- کشف مهم parser: 18 ردیف معتبر Tabdeal از نماد پایهٔ تک‌حرفی (مانند F/T/Q/W) استفاده می‌کردند؛ regex قبلی حداقل دو حرف می‌خواست و snapshot را fail-closed متوقف می‌کرد. الگوی asset ticker به حداقل یک کاراکتر اصلاح و تست اختصاصی اضافه شد.
- پس از اصلاح، snapshot کامل 1,015/1,015 ردیف را پذیرفت. این نتیجه شمارش زندهٔ endpoint عمومی است، نه تعداد دارایی‌های canonical یا دارایی‌های آمادهٔ demo trading در DigiArz.
- Arzinja در همان run: 23 ردیف معتبر، 23 بازار فعال و 23 دارایی پایه یکتا؛ این تأیید مجدد snapshot عمومی P2P قبلی است.
- Bit24 و Kifpool همچنان عمداً از live snapshot حذف‌اند: Bit24 به علت ابهام Spot و API key؛ Kifpool به دلیل نیاز به قرارداد POST/GraphQL و عدم راه‌اندازی امن snapshot مستقل در این مرحله.
- هیچ داده حسابی، wallet، سفارش یا secret خوانده نشد؛ هیچ Production write، migration، deploy یا sync عملیاتی انجام نشد.
## Kifpool public catalog snapshot workflow — ۳۰ نوامبر ۲۰۲۶
- یک اسکریپت مستقل برای snapshot کاتالوگ عمومی Kifpool اضافه شد؛ از همان persisted GraphQL query و hash دقیق موجود در Edge Function استفاده می‌کند، نه endpoint یا operation حدسی.
- درخواست به `https://kifpool.me/api/graphql` از نوع POST GraphQL query است (read-only query، نه GET)؛ pagination offset/limit موجود با timeout ۱۵ ثانیه، page size برابر ۲٬۰۰۰ و fail-closed اجرا می‌شود.
- فقط metadata خلاصه شامل تعداد observationها، دارایی پایه یکتا، شمارش وضعیت فعال صریح، تعداد نام‌های موجود، quoteها و نماد بازارها چاپ می‌شود؛ payload خام provider و اطلاعات حسابی چاپ/ذخیره نمی‌شود.
- Workflow به مجوز شبکه محدود `kifpool.me` مجهز شد و jobهای Arzinja و Tabdeal مستقل باقی ماندند.
- اجرای زنده برای HEAD جدید هنوز در انتظار CI است؛ تا پایان job هیچ شمارش تازه‌ای برای Kifpool ادعا نمی‌شود.
- Bit24 همچنان عمداً از snapshot حذف است: ابهام معنای Spot و نیاز به API key. هیچ wallet endpoint یا credential استفاده نمی‌شود.
- CI کامل Exact Decimal روی HEAD قبلی `e48589ebb5d2211361eb7c9d562d60420a893698` با موفقیت تمام ۳۵ مرحله را گذراند؛ Matching run نیز موفق بود.
- این تغییر صرفاً روی شاخه PR Draft است؛ هیچ Production write، migration، db push، deploy، sync عملیاتی، cron/worker، سفارش یا تغییر موتور معامله انجام نشده است.

## تفسیر صحیح snapshot عمومی Kifpool — اصلاح مهم
- پاسخ زندهٔ persisted query با نام `headerCoins` تعداد ۱٬۲۴۱ ردیف کاتالوگ سکه برگرداند؛ فیلدهای مشاهده‌شده شامل `symbol`, `nameId`, `name`, `faName`, قیمت و تصویر بودند.
- این پاسخ هیچ فیلد وضعیت بازار/Spot، جفت معاملاتی یا فعال‌بودن بازار ارائه نمی‌کند. بنابراین شمارش قبلی که از extractor عمومی برای این coin catalog استفاده می‌کرد و quote پیش‌فرض IRT می‌ساخت، نباید به‌عنوان تعداد market pair یا tradable تلقی شود.
- snapshot script اصلاح شد تا فقط coin catalog را با هویت symbol/nameId/name/faName گزارش کند؛ `market_pairs_reported=false` و `spot_tradability_reported=false` به‌صراحت ثبت می‌شوند و هیچ جفت IRT مصنوعی ساخته نمی‌شود.
- در adapter اصلی هم رفتار فعلی fail-closed باقی می‌ماند: چون پاسخ `headerCoins` status صریح ندارد، `is_active` برای همه ردیف‌ها false می‌ماند. برای تشخیص بازار Spot فعال باید قرارداد endpoint دیگری با فیلدهای صریح بازار و وضعیت آن مستند و بررسی شود؛ از query حدسی یا فیلدهای قیمت/نام چنین نتیجه‌ای گرفته نمی‌شود.
- اجرای اصلاح‌شدهٔ snapshot و CI روی commit تازه در انتظار تکمیل است.

- Snapshot اصلاح‌شدهٔ Kifpool در run `46447308604` با موفقیت اجرا شد: ۱٬۲۴۹ ردیف coin catalog، ۱٬۲۴۹ نماد یکتا و صفر تکرار. یک نماد غیرمتعارف `OIL(USOON)` نیز حفظ شد و به ticker استاندارد تبدیل نشد.
- پاسخ زنده فقط فیلدهای هویت/نام/قیمت/تصویر داشت؛ market pair و Spot tradability گزارش نمی‌کرد. این snapshot به‌صراحت `market_pairs_reported=false` و `spot_tradability_reported=false` ثبت کرد؛ هیچ IRT pair یا فعال‌بودن معاملاتی از آن استنتاج نشد.
- Snapshot workflow در HEAD `5a9fc0d9dfa6f3136f8a7f2a4c4f8007ec3e8da6` هر سه job Arzinja، Tabdeal و Kifpool را با موفقیت اجرا کرد. Exact Decimal و Matching روی همین HEAD در حال اجرا هستند؛ نتیجهٔ نهایی آن‌ها هنوز ثبت نشده است.

## جمع‌بندی نهایی وضعیت PR #70 در HEAD مربوط به ۳۰ نوامبر
این بخش، یادداشت‌های موقت و قدیمی‌تر همین فایل دربارهٔ در انتظار بودن snapshot یا عدم اجرای Kifpool را به‌روزرسانی می‌کند:
- HEAD بررسی‌شده: `f95576731c50a26c479b59eee17d7bfad86ffa7b`.
- Exact Decimal run `46447434802`: موفق، همهٔ ۳۹ مرحلهٔ تست اصلی و مراحل cleanup با نتیجه نهایی success (۴۰/۴۰ step).
- Matching run `46447434548`: موفق.
- Live snapshot run `46447434782`: هر سه job Arzinja، Tabdeal و Kifpool موفق.
- Kifpool: ۱٬۲۴۹ coin catalog rows، ۱٬۲۴۹ نماد یکتا، بدون duplicate؛ تنها کاتالوگ سکه است و هیچ market pair یا Spot tradability را اثبات نمی‌کند.
- Tabdeal: snapshot عمومی پیشین ۱٬۰۱۵ بازار صریحاً فعال Spot و ۵۱۰ دارایی پایه را نشان داد؛ این شمارش به‌معنای canonical/curated DigiArz نیست.
- Arzinja: snapshot عمومی P2P شامل ۲۳ ردیف معتبر و فعال بود؛ P2P نباید به‌عنوان Spot order book تفسیر شود.
- Bit24 همچنان متوقف بر تأیید رسمی معنای Spot status و مسیر read-only بدون اطلاعات کیف پول است.
- این commit فقط مستندات شاخه است. هیچ Merge، deploy، migration، db push، Production write، تغییر cron/worker، سفارش یا تغییر موتور معاملاتی انجام نشده است.


## به‌روزرسانی نهایی پس از بررسی مجدد — ۳۰ نوامبر ۲۰۲۶
- HEAD بررسی‌شده: `b1a22c919fae7b4c1008a96429543b2aa5f9517e`؛ PR #70 باز، Draft، ادغام‌نشده و mergeable=true بود.
- Exact Decimal run `46447838554` روی همین HEAD با نتیجه success تکمیل شد؛ هر ۴۰ مرحله موفق و بدون مرحله شکست‌خورده بود.
- Matching integration run `46447838729` روی همین HEAD با نتیجه success تکمیل شد.
- Live read-only snapshot run `46447838576` روی همین HEAD با نتیجه success تکمیل شد؛ هر سه job مربوط به Tabdeal، Arzinja و Kifpool موفق بودند.
- Kifpool: صفحه رسمی `https://kifpool.me/` در بخش «توسعه‌دهندگان» به مرجع API در `https://api.kifpool.app/reference` پیوند می‌دهد. این پیوند، مرجع رسمی‌تری برای ادامهٔ بررسی قرارداد بازار است؛ اما محتوای قابل خواندن endpoint/schema از مرجع API در این بررسی استخراج نشد. بنابراین هنوز هیچ endpoint بازار/Spot یا فیلد وضعیت جدیدی تأیید نشده است.
- دامنه `docs.kifpool.io` از سایت رسمی Kifpool به‌عنوان مرجع API پیوند نشده است؛ مثال‌های آن نباید به‌عنوان قرارداد رسمی Kifpool وارد adapter شوند.
- تا دریافت قرارداد واقعی از مرجع رسمی یا کد/fixture قابل انتساب، Kifpool `headerCoins` فقط catalog metadata محسوب می‌شود؛ market pairs و Spot tradability همچنان اثبات‌نشده‌اند.
- هیچ Bit24 credential/account/wallet endpoint، هیچ Production write، migration، db push، deploy، merge، sync عملیاتی یا تغییر cron/worker/موتور سفارش انجام نشده است.


## ممیزی اثر Kifpool metadata-only بر کاتالوگ و جفت‌های آزمایشی — ۳۰ نوامبر ۲۰۲۶
این بررسی با SELECT فقط‌خواندنی روی Production انجام شد؛ هیچ رکوردی تغییر نکرد.

### مشاهده‌های موجود
- تعداد مشاهده‌های Kifpool در جدول exchange_asset_observations: ۱٬۲۷۲؛ هر ۱٬۲۷۲ مورد is_active=true هستند و market_symbol=base_symbol با quote برابر IRT دارند. payloadها شامل فیلدهای coin catalog مانند nameId و faName هستند. این شکل داده با pair مصنوعی ساخته‌شده از coin catalog سازگار است، نه شاهد مستقل market/Spot.
- وضعیت تطبیق Kifpool: ۱٬۱۲۱ matched، ۱۹ ambiguous، ۹۰ pending و ۴۲ unmatched.
- از ۱٬۱۲۰ شناسه canonical یکتای matched در query تفکیکی، ۶۱۲ شناسه در حداقل یک exchange دیگر نیز matched هستند؛ ۷۷۴ در curated listing و ۳۶۹ دارای enabled demo pair هستند.
- در مجموعه matchedهایی که exchange دیگری برای همان canonical ID تطبیق موفق ندارد: ۳۶۷ شناسه curated هستند و ۴۸ شناسه enabled demo pair دارند. این دو مجموعه هم‌پوشانی دارند؛ شمارش آن‌ها نباید با هم جمع شود.
- برای ۳۶۷ curated-only، هیچ observation غیر-Kifpool دیگری با همان canonical ID در جدول فعلی وجود نداشت؛ بنابراین این ۳۶۷ مورد نیازمند شواهد مستقل یا بازبینی منشأ هستند، نه حذف خودکار.

### بررسی ۴۸ جفت آزمایشی بدون matched مستقل دیگر
- هر ۴۸ جفت USDT quote دارند و enabled هستند.
- ۲۴ مورد از ۴۸ مورد بر اساس نام canonical در گروه tokenized stock/ETF قرار می‌گیرند؛ ۲۴ مورد دیگر دارایی‌های رمزارزی هستند.
- ۴۷ دارایی قیمت به‌روزشده در ۲۴ ساعت اخیر داشتند؛ یک مورد STONKBROKERUSDT با آخرین به‌روزرسانی قیمت ۲۸ نوامبر ۲۰۲۶ قدیمی‌تر از ۲۴ ساعت بود.
- ۴۶ جفت بیش از ۷ روز قبل ایجاد شده‌اند؛ زمان ایجاد جفت‌ها از ۸ تا ۲۵ نوامبر ۲۰۲۶ است.
- وجود قیمت تازه از منبع قیمت جهانی، به‌تنهایی وجود بازار Spot یا امکان معامله در صرافی ایرانی را اثبات نمی‌کند.
- تاریخ ایجاد و فهرست matched sources نشان می‌دهد هر ۴۸ جفت در داده فعلی فقط به Kifpool به‌عنوان منبع matched متصل‌اند؛ هیچ matched source مستقل دیگری برای آن‌ها دیده نشد.

### نتیجه و اقدام ایمن
- در شاخه PR، Kifpool metadata-only از ingestion بازار حذف شده و تست رگرسیون مانع ساخت جفت مصنوعی می‌شود.
- این اصلاح شاخه، رکوردهای تاریخی Production را پاک یا غیرفعال نکرده است.
- برای ۳۶۷ curated-only و ۴۸ enabled demo pair، پیش از هر تصمیم باید منبع ایجاد listing/pair، منطق trigger یا job سازنده و feed قیمت هر دارایی جداگانه بررسی شود.
- هیچ پیشنهاد حذف/غیرفعال‌سازی خودکار از این شمارش‌ها نتیجه نمی‌شود؛ جفت‌های آزمایشی ممکن است از مسیرهای مستقل قبلی یا تصمیم مدیریتی ایجاد شده باشند.
- این بررسی فقط SELECT بود؛ هیچ Production write، تغییر curated listing، غیرفعال‌سازی demo pair، migration، deploy، db push، cron/worker یا تغییر موتور سفارش انجام نشد.


## ریشه‌یابی مسیر curated listing برای Kifpool-only — ۳۰ نوامبر ۲۰۲۶
- Inventory فقط‌خواندنی triggerها نشان داد روی exchange_asset_observations یک trigger به نام trg_auto_list_verified_exchange_asset پس از INSERT و UPDATE اجرا می‌شود و تابع private.auto_list_verified_exchange_asset را صدا می‌زند.
- تعریف تابع در Production فقط این شروط را برای ورود به admin_market_listings بررسی می‌کند: match_status='matched'، is_active=true، coingecko_id غیرتهی، crypto_assets فعال با قیمت مثبت و تازه، یکتایی ticker و نبود تعارض curated/demo pair.
- در تابع فعلی هیچ شرطی برای exchange/provider وجود ندارد؛ بنابراین هر provider که observation آن به‌اشتباه active و matched شود می‌تواند از مسیر trigger به curated listing برسد. Kifpool metadata-only تاریخی نیز با ۱٬۲۷۲ observation فعال این مسیر را واجد شرایط کرده است.
- در بین ۳۶۷ canonical ID curated-only از نظر matched source، هر ۳۶۷ رکورد admin_market_listings مقدار added_by=NULL دارند؛ ۳۵۳ مورد از آن‌ها در فاصلهٔ دو دقیقه‌ای first_seen_at مشاهده Kifpool ساخته شده‌اند. این هم‌زمانی به‌همراه تعریف trigger، شاهد قوی از مسیر auto-listing است، اما برای ۱۴ مورد باقی‌مانده زمان‌بندی به‌تنهایی علت دقیق را اثبات نمی‌کند.
- این یافته علت محتمل ورود بخش عمدهٔ Kifpool-only به curated listings را مشخص می‌کند؛ اما به‌تنهایی اثبات نمی‌کند ۴۸ demo pair را همین trigger ساخته است. در inventory فعلی هیچ trigger روی demo_trading_pairs وجود ندارد؛ منشأ آن جفت‌ها باید جداگانه از migration/seed/job یا عملیات مدیریتی ردیابی شود.
- اقدام پیشنهادی در مرحلهٔ بعد، ساخت fixture دورریختنی برای اصلاح trigger/تابع با allowlist providerهای دارای قرارداد بازار معتبر و تست منفی مخصوص Kifpool metadata-only است؛ این تغییر باید در PR و CI بماند تا قبل از هر Production migration یا function replacement، مالک آن را بررسی کند.
- هیچ تابع، trigger، listing، pair یا داده Production تغییر نکرده است؛ این بخش فقط از pg_get_functiondef و SELECT استفاده کرده است.
