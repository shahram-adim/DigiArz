# گسترش پوشش صرافی‌های ایرانی — ۲۹ نوامبر ۲۰۲۶

## دامنه
هدف، پوشش بازارهای واقعی و فعال صرافی‌های ایرانی است؛ نه واردکردن همهٔ دارایی‌های کاتالوگ جهانی. هیچ سقف CoinGecko rank یا حداقل حجم دلاری نباید صرفاً به‌خاطر رتبه، دارایی معامله‌شده در صرافی ایرانی را حذف کند. پذیرش همچنان نیازمند هویت معتبر، قیمت تازه و مثبت، واحد quote روشن و مسیر معاملهٔ آزمایشی سالم است.

## فهرست منابع
### منابعی که در Main از قبل در رجیستری sync هستند
Nobitex، Wallex (والکس)، Bitpin، Ramzinex، Tabdeal (تبدیل)، OMPFinex، Exir، AbanTether (آبان‌تتر)، Bit24، Balinex، OK-EX، Tetherland و Kifpool.

### منابع جدید / در حال بررسی
- **Raastin (راستین):** به رجیستری discovery اضافه شده؛ adapter اختصاصی schema و تست واحد دارد.
- **Sarmayex (سرمایکس):** در فهرست هدف است؛ صفحه رسمی قیمت‌ها عمومی و بیش از ۵۳۰ دارایی فعال را اعلام می‌کند، اما API عمومی مستند و پایدار هنوز تأیید نشده؛ وضعیت `pending_official_public_market_feed`.
- **Nipoto (نیپوتو):** وب‌سایت رسمی صفحه `/apidocs/` را به‌عنوان مستندات API معرفی می‌کند؛ بررسی محتوای قرارداد و endpointها در صف است، هنوز به رجیستری اضافه نشده.
- **Excoino (اکسکوینو):** صفحه رسمی داده‌های بازار دارد، اما مستندات API عمومی قابل اتکا در این بررسی پیدا نشد؛ فعلاً candidate.
- **Sarrafex (صرافکس):** مستندات رسمی، endpoint عمومی فهرست بازار `GET Exchanger/query/market` بدون نیاز به توکن و فیلدهای شناسه جفت، نماد، نام فارسی/انگلیسی، قیمت آخر، حجم و قابلیت خرید/فروش را معرفی می‌کند. ریشهٔ کامل API و دسترسی شبکه باید قبل از افزودن به رجیستری تأیید شود؛ فعلاً candidate است، نه منبع فعال.

## اصلاح Bitpin در PR #70
- قرارداد رسمی Bitpin، endpointهای فهرست بازار و تیکر را جدا می‌کند؛ برای discovery باید `GET /api/v1/mkt/markets/` استفاده شود، نه `/tickers/`.
- adapter عمومی از `base`, `quote`, `name` و `tradable` پاسخ بازار استفاده می‌کند؛ بنابراین `tradable=false` دیگر به‌اشتباه active تلقی نمی‌شود.

## راستین — پیاده‌سازی فعلی در PR #70
- Endpoint فهرست بازار عمومی: `GET https://api.raastin.com/api/v1/market/symbols/`.
- schema مستند: `name` = market symbol، `asset` = traded/base asset، `base_asset` = quote asset، `enable` = وضعیت فعال.
- `raastin_adapter.ts` این mapping را صریحاً پیاده می‌کند و تنها وقتی `enable === true` باشد بازار را active علامت می‌زند؛ unknown status و false هرگز active نمی‌شوند.
- `index.ts` رکوردهای دارای سه فیلد `name/asset/base_asset` را پیدا می‌کند و از adapter استفاده می‌کند.
- Quote اصلی حفظ می‌شود: USDT همان USDT و IRT همان IRT است؛ واحد ریال نباید با تومان اشتباه شود.
- فهرست عمومی راستین نام انسانی/فارسی دارایی ارائه نمی‌کند؛ `asset_name` فعلاً عمداً null می‌ماند تا matcher بر اساس ticker تنها هویت را تأیید نکند. بنابراین observation راستین ممکن است تا تأمین نام/alias معتبر در وضعیت pending بماند. endpoint جزئیات بازار و order book در مستندات وجود دارند، اما ingest قیمت و عمق بازار مرحله‌ای جداست و در این PR فعال نشده است.
- تست‌های Deno برای BTC/USDT، USDT/IRT، وضعیت enable و داده ناقص/نماد نامعتبر نوشته شده‌اند.

## صرافکس — پیاده‌سازی فعلی در PR #70
- Base URL رسمی: \`https://api.sarrafex.com\`.
- endpoint عمومی بازار: \`GET /Exchanger/query/market\`؛ طبق مستندات نیاز به توکن ندارد.
- پاسخ در \`value[]\` شامل \`assetPairId\`، \`pair\`، \`symbol\`، \`faName\`، \`enName\`، \`baseAssetId\`، \`counterAssetId\`، \`latestRate\`، \`canBuy\` و \`canSell\` است.
- adapter، \`counterAssetId\` را base/traded asset و \`baseAssetId\` را quote در نظر می‌گیرد؛ این نگاشت با نمونه ADA/USDT در مستندات منطبق است.
- فقط بازارهایی که هر دو قابلیت \`canBuy=true\` و \`canSell=true\` دارند active می‌شوند؛ بازار یک‌طرفه به‌اشتباه برای خریدوفروش دوطرفه فعال نمی‌شود.
- تست Deno برای نگاشت ADA/USDT، وضعیت یک‌طرفه و داده نامعتبر اضافه شده است.

## مسیر داده و پردازش
Edge Function پس از استخراج، observationها را مستقیماً در `exchange_asset_observations` upsert می‌کند. تابع SQL موجود در Main در CTE ورودی net/http هفت منبع را فهرست می‌کند؛ با این حال مرحلهٔ matching پایین‌تر روی observationهای عمومی جدول اجرا می‌شود. برای اطمینان از اینکه Raastin پس از upsert واقعاً وارد matching، canonical identity و pair provisioning می‌شود، تست یکپارچهٔ disposable PostgreSQL لازم است. هیچ‌یک از این‌ها را نباید با «قابل معامله شدن قطعی» یکی گرفت.

## شکاف‌های پردازشگر و بازار
- تابع `process_iran_exchange_asset_sync()` در migration `20261116195814_deduplicate_iran_exchange_sync_rows.sql` فقط هفت منبع Nobitex، Wallex، Tabdeal، OMPFinex، Exir، AbanTether و Kifpool را در CTE دریافت net/http پردازش می‌کند. این تفاوت باید در تست integration روشن شود؛ مسیر مستقیم Edge Function برای Raastin جداست.
- مسیر Bit24 در SQL جداگانه است.
- برای Bitpin، Ramzinex، Balinex، OK-EX و Tetherland باید مشخص شود که ingestion واقعی از کدام مسیر انجام می‌شود و آیا processor متناظر وجود دارد؛ تعریف endpoint به‌تنهایی کافی نیست.
- canonical matching و pair provisioning باید مستقل از ticker-only matching باشند؛ هویت مبهم نباید خودکار فعال شود.
- market type باید تفکیک شود: order-book واقعی در برابر OTC/instant quote. نبود bid/ask یا volume به‌تنهایی نباید جعل نقدشوندگی کند.
- IRT/IRR باید با quote اصلی ذخیره شود؛ تبدیل فقط با FX تازه و معتبر و ثبت provenance مجاز است.
- تا زمان reconciliation تاریخچه migration، هیچ migration یا DB push جدیدی اجرا نمی‌شود.

## سرمایکس و صرافکس
- صفحه رسمی قیمت‌های سرمایکس `https://sarmayex.com/currencies` عمومی است و در نسخه بررسی‌شده، بیش از ۵۳۰ دارایی فعال را اعلام می‌کند؛ بااین‌حال مستندات API عمومی یا قرارداد پایدار feed از سوی خود صرافی در دسترس نبود. host `api.sarmayex.com` در یک منبع ثالث دیده می‌شود، اما این به‌تنهایی endpoint یا مجوز اتصال را ثابت نمی‌کند. فعلاً از صفحه رسمی فقط به‌عنوان مرجع کشف نام/نماد استفاده می‌کنیم؛ برای قیمت‌گیری خودکار و tradable شدن، API رسمی/مجاز و نوع بازار باید تأیید شود.
- Sarrafex در PR #70 با host رسمی و مسیر عمومی مستندشده اضافه شده است؛ هنوز دریافت fixture واقعی و تست integration از مسیر داده تا canonical/pair لازم است.
- Nipoto و Excoino در فهرست گسترش بعدی ثبت شده‌اند؛ تا زمانی که قرارداد رسمی قابل parse یا feed پایدار در دسترس نباشد، endpoint حدسی وارد کد نمی‌شود.

## دروازه‌های پذیرش هر صرافی
1. مستندات رسمی یا اجازه دسترسی عمومی read-only و fixture واقعی versioned.
2. parser اختصاصی با pagination، فعال/غیرفعال، provider market ID، base/quote، unit و market type.
3. گزارش تعداد observed / active / matched / ambiguous / unmatched.
4. تطبیق canonical بر اساس شناسه و شواهد معتبر، نه ticker تنها.
5. قیمت تازه و مثبت با منبع و زمان مشاهده.
6. pair provisioning و آزمون‌های Market/Limit/TP-SL/Stop-Limit/OCO در محیط تست.
7. تأیید دستی موارد مبهم؛ هیچ دارایی فقط با نام مشابه فعال نشود.

## ایمنی
- تغییرات فقط روی شاخه مستقل PR #70 هستند.
- هیچ Edge Function اجرا یا deploy نشده و هیچ API زنده‌ای از کد DigiArz فراخوانی نشده است.
- هیچ Production/Supabase write، migration، db push، cron/worker، سفارش واقعی، کیف پول یا موجودی تغییر نکرده است.
- PR #67 و PR #69 دست‌نخورده، و PR #70 همچنان Draft و ادغام‌نشده است.

## منابع رسمی
- Raastin API: https://docs.raastin.com/
- Sarrafex API Base URL and auth: https://apidocs.sarrafex.com/Beginners/Authentication/
- Sarrafex public market list: https://apidocs.sarrafex.com/Exchange/MarketConfig/
- Nipoto API docs landing: https://nipoto.com/apidocs/
- Excoino public market overview: https://www.excoino.com/overview-market
- Sarrafex market API docs: https://apidocs.sarrafex.com/Exchange/MarketConfig/
- Wallex API docs: https://api-docs.wallex.ir/
- AbanTether API docs: https://docs.abantether.com/#api
- Bitpin API spec: https://github.com/bitpin-dev/bitpin-sdk/blob/main/spec/bitpin.yaml


### مسیر matching تا curated listing — تست ایزوله، ۲۹ نوامبر ۲۰۲۶
- [x] fixture PostgreSQL گسترش یافت تا رفتار تابع بازیابی‌شدهٔ `private.auto_list_verified_exchange_asset()` را پس از تطبیق matcher بررسی کند.
- [x] سناریوی ADA/Sarrafex: تطبیق یکتای Cardano با قیمت/metadata تازه باید فقط وارد `admin_market_listings` شود.
- [x] سناریوی BTC/Raastin بدون نام معتبر: `pending` باقی می‌ماند و نباید وارد curated listing شود.
- [x] سناریوی SOL با دو هویت canonical: `ambiguous` باقی می‌ماند و هیچ‌یک نباید وارد curated listing شود.
- [x] fixture تأیید می‌کند observation matching به‌تنهایی demo trading pair را فعال نمی‌کند؛ فعال‌سازی جفت‌ارز همچنان از مسیر مجاز admin و شروط قیمت/حجم/تازگی انجام می‌شود.
- [!] این fixture یک مدل رفتاری از بدنهٔ trigger بازیابی‌شده است؛ migration اصلی ایجاد trigger در inventory محلی موجود نیست. بنابراین این تست، برابری کامل schema/trigger/ACL با Production را ادعا نمی‌کند.
- [ ] هنوز باید adapter واقعی → observation upsert → اجرای matcher → trigger/listing در یک تست end-to-end واحد و بدون تماس Production بازسازی شود؛ همچنین مسیر price-feed CoinGecko و فعال‌سازی دستی demo pair جداگانه تست شود.


## مانع انتشار کشف‌شده در schema زنده Production — ۲۹ نوامبر ۲۰۲۶
- تعریف زندهٔ CHECK constraint روی `public.exchange_asset_observations.exchange` فقط این providerها را می‌پذیرد: `nobitex, wallex, bitpin, ramzinex, tabdeal, ompfinex, exir, bit24, balinex, abantether, okex, tetherland, kifpool`.
- شناسه‌های `raastin` و `sarrafex` که در Edge Function شاخهٔ PR #70 اضافه شده‌اند، در این allowlist نیستند؛ بنابراین upsert آن‌ها به جدول فعلی Production با check violation رد می‌شود. تا اصلاح schema، افزودن provider در parser به معنی ingestion موفق نیست.
- CHECK جداگانهٔ `exchange_asset_sync_requests.exchange` فقط هفت منبع processor قدیمی را می‌پذیرد؛ مسیر مستقیم Edge Function فعلاً از این جدول استفاده نمی‌کند، پس این constraint را نباید بی‌دلیل به فهرست ۱۵تایی تغییر داد.
- migration ثبت‌شدهٔ `20261115101709_create_exchange_asset_observations` در Supabase history وجود دارد، اما فایل ایجاد جدول در repository قابل بازیابی نیست. فایل setup فعلی CI نیز CHECK constraint واقعی را حذف کرده؛ به همین دلیل integration CI سبز می‌شود، با اینکه Production دو provider جدید را نمی‌پذیرد.
- بررسی read-only توابع نشان داد `process_iran_exchange_asset_sync()` و `request_iran_exchange_asset_sync()` مالک `postgres`، `SECURITY DEFINER` و `search_path='' ` هستند و EXECUTE آن‌ها به `postgres/service_role` محدود است. wrapper مدیریتی `admin_request_exchange_asset_sync()` برای authenticated/service_role قابل اجراست اما در بدنه super-admin را بررسی می‌کند.
- trigger زندهٔ `trg_auto_list_verified_exchange_asset` پس از تغییر match_status/coingecko_id/is_active اجرا می‌شود؛ تابع private آن فقط postgres را در ACL دارد و ورود به curated listing به تطبیق یکتا، active بودن دارایی canonical، قیمت مثبت و تازه و نبود برخورد نماد وابسته است.
- نتیجه: CI فعلی فقط adapter و matching را در schema ساده‌شده می‌آزماید؛ انتشار providerهای جدید هنوز آماده نیست. قبل از انتشار باید DDL معتبر جدول از migration مفقود یا snapshot schema بازیابی شود، سپس migration محدود و rollback-safe برای allowlist و تست schema-contract تهیه شود.
- در این مرحله هیچ migration یا تغییر Production ساخته/اعمال نشد؛ cronهای موجود نیز دست‌نخورده باقی ماندند.

- جدول observations در Production مالک postgres، دارای RLS فعال و FORCE RLS خاموش است؛ ACL و role grants فقط postgres و service_role را شامل می‌شوند و دسترسی مستقیم anon/authenticated مشاهده نشد. Edge Function از service_role برای upsert استفاده می‌کند؛ بنابراین مانع فعلی providerهای جدید، CHECK constraint است نه نبود مجوز INSERT برای service_role.
- هر دو CI workflow روی commit کد `7ccd6002` سبز شدند. commitهای بعدی صرفاً مستندات را تغییر داده‌اند و به‌علت path filters اجرای جدید نساخته‌اند؛ CI سبز، مانع CHECK در Production را رفع نمی‌کند.


## تکمیل صفحه‌بندی کیف‌پول‌من — ۳۰ نوامبر ۲۰۲۶

- [x] در شاخه PR #70، دریافت GraphQL کیف‌پول‌من از یک صفحه ثابت ۲۰۰۰تایی به پیمایش offset/limit تبدیل شد؛ صفحات بعدی تا رسیدن به صفحه کوتاه/خالی دریافت می‌شوند.
- [x] اگر پاسخ GraphQL خطا داشته باشد، JSON/schema خراب باشد، HTTP ناموفق باشد، اندازه صفحه نامعتبر باشد یا یک صفحه کامل تکرار شود، کل دریافت fail-closed می‌شود و کاتالوگ ناقص برای upsert تحویل داده نمی‌شود.
- [x] تست‌های آفلاین برای ۴۵۰۰ دارایی (سه صفحه)، مضرب دقیق ۴۰۰۰ و سناریوهای HTTP/GraphQL/JSON خراب و صفحه تکراری اضافه شد و به workflow CI متصل شد.
- commitهای این مرحله: `6fd6aee1` (helper)، `8af59478` (تست‌ها)، `38badce9` (اتصال helper به Edge Function)، `629070cf` (اتصال تست به CI).
- [!] CI برای HEAD `629070cf59ed7faf9f07db78ede39ecd55b600de` هنوز شروع نشده/گزارشی ندارد؛ تست‌ها را سبز اعلام نمی‌کنیم.
- [ ] Bit24: پاسخ endpoint باید با fixture واقعی تأیید شود؛ قرارداد مشاهده‌شدهٔ غیررسمی از `results/current_page/per_page/total_data/has_paginate` و شناسه‌های base/quote و نام فارسی پشتیبانی می‌کند، اما پارامتر دقیق صفحه و schema رسمی هنوز باید تأیید شود.
- [ ] Tabdeal: endpoint فعلی `dynamic-info` هنوز parser و fixture اختصاصی ندارد. SDK رسمی Tabdeal، endpoint عمومی `exchangeInfo` را معرفی می‌کند؛ پیش از تغییر منبع باید تفاوت فهرست بازار و دادهٔ قیمت و سازگاری host/response با fixture تأیید شود.
- [ ] هیچ درخواست زنده‌ای از Edge Function DigiArz اجرا نشده و هیچ Production/Supabase write، migration، db push، deploy، merge یا تغییر مالی انجام نشده است.


## تکمیل adapterهای بیت۲۴ و تبدیل — ۳۰ نوامبر ۲۰۲۶

### تبدیل (Tabdeal)
- [x] endpoint کشف بازار از `dynamic-info` به مسیر read-only مستند SDK رسمی تبدیل تغییر کرد: `https://api1.tabdeal.org/r/api/v1/exchangeInfo`.
- [x] adapter اختصاصی فیلدهای `symbol`, `baseAsset`, `quoteAsset`, `status` و `isSpotTradingAllowed` را می‌خواند.
- [x] فقط `status=TRADING` به‌همراه `isSpotTradingAllowed=true` active می‌شود؛ بازارهای متوقف یا غیر Spot غیرفعال می‌مانند.
- [x] تست‌های parser و integration extraction برای array و `symbols` envelope نوشته و به CI متصل شدند.
- مرجع: SDK رسمی Tabdeal، متد `exchange_info` و مسیر `/r/api/v1/exchangeInfo`: https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/tabdeal/spot.py
- schema فیلدهای بازار: https://github.com/darhelm/go-tabdeal/blob/main/types/marketInformation.go (مرجع تکمیلی غیررسمی؛ برای قرارداد دقیق تولید، پاسخ زنده هنوز لازم است).

### بیت۲۴ (Bit24)
- [x] adapter اختصاصی بر اساس schema مدل `MarketInfo` و `MarketListResponse` اضافه شد: شناسه بازار، شناسه‌های base/quote، نمادها، نام فارسی `base_coin_fa_name` و `is_active`.
- [x] صفحه‌بندی با پارامتر `page` و کنترل `current_page/per_page/total_data/has_paginate` پیاده شد؛ تغییر total/per_page، صفحه تکراری، پاسخ خراب یا تعداد ناقص، دریافت را fail-closed می‌کند.
- [x] تست آفلاین برای ۲۰۵۰ بازار در سه صفحه، نگاشت نام فارسی و شناسه‌ها و پاسخ ناقص/تکراری اضافه شد.
- [!] مرجع SDK ثالث Bit24 مستند می‌کند که متد `get_markets_information(page=...)` صفحه می‌پذیرد و ساختار پاسخ شامل `data`، `results`، `current_page`، `per_page` و `total_data` است: https://amiwrpremium.github.io/python-bit24/reference/clients/client/ و https://github.com/amiwrpremium/python-bit24/blob/master/src/bit24/types/responses/markets_info.py
- [!] URL موجود DigiArz یعنی `https://pro.bit24.cash/api/v3/markets` با host/path نسخه SDK یعنی `https://rest.bit24.cash/pro/capi/v1/markets` یکی نیست. بنابراین پارامتر صفحه و schema در این پیاده‌سازی برای endpoint v3 هنوز با پاسخ واقعی همان endpoint تأیید نشده است؛ تا fixture واقعی دریافت نشود، نباید این provider را end-to-end verified یا tradable اعلام کرد. اگر endpoint v3 قرارداد متفاوتی داشته باشد، helper با خطا متوقف می‌شود و نباید فهرست ناقص را upsert کند.

### ایمنی و CI
- تغییرات فقط روی شاخه Draft مربوط به PR #70 ثبت شده‌اند.
- تست‌های Deno جدید به workflow متصل شده‌اند؛ وضعیت سبز فقط پس از اجرای واقعی GitHub Actions قابل اعلام است.
- هیچ Edge Function اجرا یا deploy نشده؛ هیچ API زنده‌ای از کد DigiArz فراخوانی نشده است.
- هیچ Production/Supabase write، migration، db push، merge، cron/worker یا تغییر دارایی/جفت‌ارز انجام نشده است.
- [ ] مرحله بعد: اجرای CI روی HEAD جدید؛ سپس دریافت fixture عمومی فقط‌خواندنی برای endpoint v3 بیت۲۴ و endpoint exchangeInfo تبدیل در محیط مستقل و تطبیق تعداد کل بازارها، نام‌های فارسی و وضعیت active.

## ممیزی read-only زندهٔ Production — ۳۰ نوامبر ۲۰۲۶

این بخش از queryهای فقط‌خواندنی روی پروژهٔ فعال DigiArz تهیه شده است؛ هیچ ردیفی تغییر نکرده و هیچ تابع sync اجرا نشده است.

### وضعیت واقعی کاتالوگ سه منبع مورد سؤال
| منبع | observation بازار | نماد پایهٔ یکتا | active | matched | ambiguous | pending | unmatched |
|---|---:|---:|---:|---:|---:|---:|---:|
| کیف‌پول‌من (Kifpool) | 1,272 | 1,272 | 1,272 | 1,121 | 19 | 90 | 42 |
| بیت۲۴ (Bit24) | 351 | 176 | 351 | 291 | 26 | 34 | 0 |
| تبدیل (Tabdeal) | 1,138 | 626 | 1,138 | 331 | 127 | 658 | 22 |

- مجموع سه منبع: 2,761 بازار/observation و 1,376 نماد پایهٔ یکتا در اجتماع این سه منبع؛ این عدد تعداد دارایی‌های قابل معامله نیست.
- 1,743 observation از این سه منبع در وضعیت matched هستند. matched بودن فقط تطبیق هویت canonical را نشان می‌دهد، نه داشتن قیمت تازه، ورود به فهرست curated یا فعال بودن جفت‌ارز آزمایشی.
- کل جدول در زمان ممیزی 4,975 observation و 1,614 نماد پایهٔ یکتا داشت؛ 3,028 observation matched و 296 ambiguous بودند.
- در جدول Production هنوز هیچ observation برای raastin یا sarrafex وجود ندارد؛ این با deploy نشدن Edge Function جدید و CHECK فعلی سازگار است.

### مسیر واقعی processor و زمان‌بندی
- پروژه در وضعیت ACTIVE_HEALTHY است و migration history شامل 20261115101709_create_exchange_asset_observations است؛ اما فایل SQL متناظر در مسیرهای بررسی‌شدهٔ GitHub با همان نام پیدا نشد. بنابراین history دیتابیس وجود migration را ثابت می‌کند، نه در دسترس بودن متن migration در repository.
- CHECK جدول exchange_asset_observations.exchange هنوز فقط ۱۳ provider قدیمی را می‌پذیرد و raastin/sarrafex را رد می‌کند.
- CHECK جدول exchange_asset_sync_requests.exchange جداست و فقط هفت منبع processor قدیمی را می‌پذیرد. این allowlist نباید صرفاً برای Edge Function مستقیم گسترش داده شود؛ Edge Function جدید این صف را نمی‌نویسد.
- cron زندهٔ job 13 هر ۱۰ دقیقه request_iran_exchange_asset_sync() را اجرا می‌کند و job 14 در دقیقه‌های 1 و 31 هر ساعت process_iran_exchange_asset_sync() را اجرا می‌کند.
- processor SQL در بخش ingestion صف، هفت منبع قدیمی را استخراج می‌کند؛ اما بخش matching پایین‌تر روی observationهای عمومی جدول اجرا می‌شود. بنابراین پس از پذیرش schema و upsert مستقیم provider جدید، matching سراسری در نوبت processor بعدی انجام می‌شود؛ لازم نیست نام provider جدید به CHECK صف قدیمی افزوده شود.
- trigger trg_auto_list_verified_exchange_asset پس از تغییر match status، canonical ID یا active status اجرا می‌شود. بااین‌حال ورود به curated listing همچنان به شروط تابع trigger، از جمله تطبیق یکتا و قیمت مثبت/تازه و نبود برخورد نماد وابسته است.

### تصمیم فنی و کارهای باقی‌مانده
1. [x] محدودیت واقعی CHECK در Production و تفاوت آن با CHECK صف قدیمی، با query زنده تأیید شد.
2. [x] شمارش per-provider برای Kifpool، Bit24 و Tabdeal از دادهٔ Production به دست آمد.
3. [x] ثابت شد CI فعلی به‌تنهایی پذیرش providerهای جدید در schema Production را اثبات نمی‌کند.
4. [ ] پیش از هر انتشار، متن migration مفقود از منبع معتبر بازیابی یا DDL کامل جدول/ایندکس‌ها/ACL/RLS از schema snapshot بازسازی و بازبینی شود.
5. [ ] پس از تأیید مالک برای migration، فقط CHECK جدول observations به‌صورت محدود و rollback-safe به‌روزرسانی شود؛ CHECK صف sync قدیمی بدون نیاز واقعی دست‌نخورده بماند.
6. [ ] schema-contract تست باید هم allowlist فعلی را بازتولید کند و هم پس از migration پیشنهادی، پذیرش دقیق raastin و sarrafex را ثابت کند.
7. [ ] تست یکپارچهٔ adapter → PostgREST contract → matching سراسری → trigger/curated listing با schema نزدیک به Production تکمیل شود.
8. [ ] fixture واقعی و تعداد observed/active/matched/ambiguous/unmatched برای هر provider جدید، قبل از اعلام قابل معامله بودن ثبت شود.

**ایمنی:** این ممیزی فقط SELECT و خواندن GitHub بود. هیچ INSERT/UPDATE/DELETE/ALTER، اجرای processor، migration، db push، deploy، Edge Function، تغییر cron، merge یا Production write انجام نشد.

## تکمیل قرارداد صرافکس — دفتر سفارش عمومی
- Base URL رسمی REST از صفحه Authentication: `https://api.sarrafex.com`.
- سقف عمومی کل API: ۵۰۰ درخواست در دقیقه/IP؛ سقف اختصاصی Market Config، Orderbook و Tradebook هرکدام در مستندات ۶۰ درخواست در ثانیه اعلام شده است. برای پیاده‌سازی باید سقف کلی ۵۰۰/min/IP رعایت شود.
- Market list: `GET /Exchanger/query/market` بدون توکن؛ شامل `assetPairId`, `symbol`, `pair`, `baseAssetId`, `counterAssetId`, `faName`, `enName`, `latestRate`, `volume`, `timestamp`, `canBuy`, `canSell`.
- Orderbook: `GET /Exchanger/query/orderbook` بدون توکن، پارامتر اجباری `CounterAssetId`، خروجی `bids[]/asks[]` با `price/quantity`.
- Tradebook: `GET /Exchanger/query/tradebook` بدون توکن، خروجی `book[]` با `isBuy/price/amount/creationTime`.
- این شواهد رسمی، وجود endpoint orderbook را مستند می‌کند؛ اما هنوز پاسخ زنده/fixture versioned نداریم و adapter فعلی فقط market discovery است. هیچ API زنده‌ای از DigiArz فراخوانی نشده و هیچ orderbook adapter یا status `orderbook_verified` ساخته نشده است.
- واحد quote برای `IRT` از همین صفحات REST صریحاً مشخص نیست؛ تومان فرض نشود.
- منابع: https://apidocs.sarrafex.com/Beginners/Authentication/ ، https://apidocs.sarrafex.com/Exchange/MarketConfig/ ، https://apidocs.sarrafex.com/Exchange/Orderbook/ ، https://apidocs.sarrafex.com/Exchange/Tradebook/


## الحاقیه — قرارداد رسمی OK-EX Spot Public API — ۳۰ نوامبر ۲۰۲۶

مستندات توسعه‌دهندگان که مستقیماً از وب‌سایت OK-EX لینک شده‌اند، قرارداد رسمی REST بازار Spot را معرفی می‌کنند:

- Spot REST base URL: `https://sapi.ok-ex.io`؛ Futures base URL جداگانه `https://fapi.ok-ex.io` است.
- جفت‌های بازار: `GET /api/v1/spot/public/pairs`. نمونهٔ مستندات: `symbol`, `base`, `quote`, `priceTick`, `quantityTick`, `minNotional`, `maxNotional`, `orderTypes`, `isTrade`, `isCancelOrder`.
- همهٔ tickerها: `GET /api/v1/spot/public/tickers`; تیکر یک نماد: `GET /api/v1/spot/public/ticker/{symbol}`. نمونه شامل `lastPrice`, `openPrice`, `highPrice`, `lowPrice`, `volume`, `quoteVolume`, `priceChange`, `priceChangePercent`, `weightedAvgPrice`, `updateTime` است.
- دفتر سفارش: `GET /api/v1/spot/public/books` با `symbol` اجباری و `limit` اختیاری (۵، ۱۰، ۲۰، ۵۰، ۱۰۰؛ پیش‌فرض ۱۰۰). متن مستندات وجود bids/asks را تأیید می‌کند، اما پاسخ نمونه و schema سطح قیمت/مقدار را منتشر نکرده است.
- معاملات اخیر: `GET /api/v1/spot/public/trades` با `symbol` اجباری و `limit` اختیاری (پیش‌فرض ۵۰۰، حداکثر ۱۰۰۰). نمونه دارای `id`, `price`, `qty`, `quoteQty`, `time`, `isBuyerMaker` است.
- کندل: `GET /api/v1/spot/public/candles` با symbol، interval، startTime و endTime اجباری؛ بازه‌های نمونه از 1m تا 1d.
- احراز هویت: مستندات API Key/Secret و HMAC SHA-256 را برای APIهای امضاشده/حساب کاربری الزام می‌کنند. مسیرهای بازار با پیشوند `/public/` مشخص شده‌اند و مجموعهٔ Postman لینک‌شده برای این درخواست‌ها header خالی دارد؛ بااین‌حال در مستند رسمی جملهٔ صریح «بدون احراز هویت» برای هر endpoint درج نشده است.
- محدودیت نرخ درخواست در صفحات بررسی‌شده مستند نشده است؛ rate limit را unknown نگه دارید و تا روشن شدن آن polling تهاجمی اضافه نکنید.
- تفاوت قالب نماد: پاسخ نمونهٔ pairs و متن API، `BTCUSDT` را نشان می‌دهند؛ مجموعهٔ Postman لینک‌شده در نمونهٔ books از `BTC-USDT` استفاده می‌کند. adapter فعلی `symbol` را دقیقاً از pairs حفظ می‌کند و آن را برای endpoint عمق بازار بازنویسی/حدس نمی‌زند.
- نمونهٔ رسمی pairs فقط BTC/USDT را نشان می‌دهد؛ پشتیبانی quote تومانی/ریالی یا تعریف واحد `IRT` از این سند اثبات نمی‌شود.
- مستند WebSocket و SDK در صفحهٔ رسمی در وضعیت «به‌زودی» قرار دارند؛ مسیر فعلی DigiArz از REST pairs استفاده می‌کند.
- endpoint قدیمی `https://azapi.ok-ex.io/api/v1/asset/otc` به‌عنوان spot orderbook contract تأیید نشده بود و از registry discovery حذف شد؛ جایگزین آن endpoint مستند `https://sapi.ok-ex.io/api/v1/spot/public/pairs` است.
- adapter جدید فقط pair identity و `isTrade === true` را می‌خواند؛ هیچ ticker/books/trades API فراخوانی نشده است. دادهٔ خام pair در `source_payload` حفظ می‌شود. وجود orderbook endpoint در مستندات به‌تنهایی به معنی `orderbook_verified` زنده یا `DigiArz demo_tradable` نیست.

منابع:
- مستندات رسمی: https://docs.ok-ex.io/docs/api/getting-started
- Spot market API: https://docs.ok-ex.io/docs/api/market-api
- Authentication: https://docs.ok-ex.io/docs/api/authentication
- Postman collection لینک‌شده از مستندات رسمی: https://github.com/amatisdadepardaz/ok-ex-api-postman


## فینیکس (Phinix) — منبع رسمی جدید کشف بازار
- [x] مستندات رسمی فینیکس `https://api-docs.phinix.ir/` endpoint عمومی `GET https://api.phinix.ir/v1/markets` را معرفی می‌کند؛ احراز هویت فقط برای متدهای خصوصی لازم است.
- [x] نمونهٔ رسمی envelope برابر `result.symbols` است و هر market شامل `symbol`, `baseAsset`, `quoteAsset`, `faBaseAsset`, `faQuoteAsset` و `stats` است؛ نمونهٔ مستند `BTCTMN` را با `quoteAsset=TMN` و نام فارسی «بیت کوین»/«تومان» نشان می‌دهد.
- [x] adapter اختصاصی Phinix و تست‌های آفلاین اضافه شدند. نماد بازار و quote دقیقاً حفظ می‌شوند؛ `TMN` به‌صورت خودکار به `IRT` یا `IRR` تبدیل نمی‌شود.
- [!] نمونهٔ رسمی فیلد صریح active/tradable را نشان نمی‌دهد. فقط boolean true در `is_active` یا `isActive` پذیرفته می‌شود؛ در نبود آن observation ثبت‌شده غیرفعال می‌ماند و نباید به curated listing یا pair آزمایشی وارد شود.
- [!] endpoint زنده از این مرحله فراخوانی نشده و تعداد فعلی بازارها ادعا نمی‌شود. adapter فقط بر اساس قرارداد مستند و fixture رسمی CI شده است.
- [ ] دریافت پاسخ نمونهٔ تازه از provider یا مستند تکمیلی وضعیت فعال‌بودن برای فعال‌سازی امن بازارها.


## ارزینجا (Arzinja) — منبع رسمی جدید بازار P2P
- [x] مستندات رسمی `https://arzinja.info/api-docs` آدرس پایه `https://api-v2.arzinja.app/api` و endpoint عمومی فهرست بازار `/v1/services/market/all-market` را معرفی می‌کند؛ بخش Public نیازمند احراز هویت نیست.
- [x] پارامتر `provider_type` مقادیر `otc`, `exchange`, `p2p` دارد؛ adapter صریحاً `provider_type=p2p` را می‌فرستد تا خرید آسان/OTC با بازار P2P مخلوط نشود.
- [x] صفحه‌بندی با `page` و `per_page` (حداکثر ۱۰۰) و metadata شامل `total`, `count`, `current_page`, `total_pages` پیاده شد؛ metadata متغیر، صفحه ناقص/تکراری یا JSON نامعتبر کل دریافت را fail-closed می‌کند.
- [x] پاسخ نمونهٔ رسمی `result[]` از wrapperهای تک‌کلیدی pair مانند `BTCIRT` تشکیل شده و فیلدهای `pair`, `baseAsset`, `quoteAsset`, `faBaseAsset`, `buyStatus`, `sellStatus`, `exchangeStatus` را نشان می‌دهد.
- [x] adapter فقط وقتی هر سه فیلد `buyStatus=1`, `sellStatus=1`, `exchangeStatus=1` باشند بازار را active می‌داند؛ `IRT` بدون تبدیل حفظ می‌شود و نام انگلیسی `enBaseAsset` برای matcher ثبت می‌شود تا با SQL فعلی سازگار باشد؛ نام فارسی `faBaseAsset` در `source_payload` حفظ می‌شود.
- [!] نمونهٔ مستندات شامل داده‌های قدیمی است؛ endpoint زنده در این مرحله فراخوانی نشده و تعداد فعلی بازارها/نمادهای جدید ادعا نمی‌شود.
- [ ] پس از CI موفق و دریافت fixture تازه، فهرست بازارهای P2P و ارزهای واقعاً جدید نسبت به کاتالوگ DigiArz استخراج و به تفکیک نام/نماد بررسی شود.


## Arzinja — مسیر زنده و snapshot P2P
- [x] درخواست read-only زنده ثابت کرد route عملیاتی GET /api/v1/market/all-market است؛ route نمایشی /api/v1/services/market/all-market در همان host پاسخ 404 می‌دهد، هرچند در عنوان endpoint مستندات آمده است.
- [x] با provider_type=p2p تعداد ۲۳ بازار فعال و ۲۳ base symbol در snapshot 2026-11-30 08:32 UTC دریافت شد؛ همه quoteها IRT بودند.
- [x] فیلد baseAssetSlug برای identity resolution استخراج شد. ۱۷ slug مستقیماً CoinGecko ID هستند؛ ۶ alias با جدول allowlist صریح به canonical ID نگاشت می‌شوند.
- [x] تمام ۲۳ نماد از قبل در crypto_assets وجود دارند؛ این مرحله نباید ردیف دارایی تکراری ایجاد کند. مسئلهٔ باقی‌مانده auto-list امن برای ۱۱ نماد دارای ticker collision است.
- [!] live snapshot صرفاً GET عمومی بود؛ هیچ Production sync/upsert/curated listing یا Edge Function اجرا نشد.
