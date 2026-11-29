# گسترش پوشش منابع صرافی‌های ایرانی — 2026-11-29

## دامنه درخواستی مالک
پوشش کامل دارایی‌های قابل خریدوفروش در صرافی‌های ایرانی، بدون سقف ثابت تعداد و بدون محدودیت رتبه/حجم دلاری CoinGecko. منابعی که مالک صریحاً خواسته شامل تبدیل (Tabdeal)، آبان‌تتر، والکس، سرمایکس (Sarmayex)، راستین و سایر صرافی‌های مرتبط است.

## وضعیت در کد Main در زمان شروع
این منابع از قبل در `supabase/functions/sync-iran-exchange-assets/index.ts` وجود داشتند و نباید دوباره تعریف شوند:
- `tabdeal` — تبدیل
- `abantether` — آبان‌تتر
- `wallex` — والکس

منابع قبلی دیگر نیز در رجیستری اصلی باقی می‌مانند: Nobitex, Bitpin, Ramzinex, OMPFinex, Exir, Bit24, Balinex, OK-EX, Tetherland و Kifpool.

## اقدام کد در این شاخه
- [x] منبع `raastin` با endpoint عمومی مستندشده `GET https://api.raastin.com/api/v1/market/symbols/` به مرحله discovery اضافه شد.
- [x] کلید وضعیت `enable` در parser به‌عنوان فیلد فعال/غیرفعال بازار شناخته شد؛ بازار `enable=false` نباید فعال تلقی شود.
- [ ] هنوز processor SQL متناظر و پذیرش canonical برای `raastin` در این commit اضافه نشده است؛ بنابراین صرفاً discovery/observation، به معنی قابل معامله شدن نیست.
- [ ] برای `sarmayex` هنوز API عمومی رسمی و مستندشده‌ای که بتوان به‌طور ایمن و پایدار به آن متصل شد، تأیید نشده است. منبع در فهرست نیازمندی‌ها ثبت می‌شود، اما تا دریافت endpoint رسمی/اجازه دسترسی، نباید endpoint حدسی، scraping شکننده یا داده ثالث را به‌عنوان منبع رسمی وارد کنیم.

## نکات فنی راستین از مستندات رسمی
- فهرست بازارها: `GET /api/v1/market/symbols/`، عمومی و بدون توکن.
- فیلدهای نمونه: `name` (نماد بازار)، `asset` (دارایی پایه در نمونه)، `base_asset` (quote در نمونه)، `enable`، `tick_size`، `step_size` و حداقل/حداکثر مقدار معامله.
- جزئیات بازار و قیمت: `GET /api/v1/market/symbols/{symbol}`.
- دفتر سفارش: `GET /api/v1/market/depth/{symbol}`.
- مستندات تصریح می‌کند قیمت بازارهای ریالی بر حسب ریال است؛ واحد quote باید به‌صورت IRR/IRT صحیح و بدون فرض تومان ثبت شود.
- API خصوصی سفارش‌گذاری و لغو سفارش نیز در مستندات وجود دارد، اما DigiArz فقط از داده‌های عمومی برای کشف بازار استفاده می‌کند؛ هیچ توکن خصوصی، ثبت سفارش واقعی، برداشت یا دسترسی حساب کاربر استفاده نمی‌شود.

## منبع سرمایکس
- وجود بازارهای OTC و P2P/Spot و پشتیبانی از صدها دارایی در منابع عمومی ثانویه گزارش شده است؛ این شواهد برای تعریف endpoint یا اتصال خودکار کافی نیست.
- وضعیت فعلی: `pending_official_public_market_feed`.
- مسیر بعدی: دریافت مستندات رسمی یا تأیید کتبی/فنی endpoint عمومی read-only از سرمایکس؛ سپس ثبت fixture واقعی، parser اختصاصی و نوع بازار (order-book در برابر OTC/instant quote).

## دروازه‌های لازم پیش از tradable
1. fixture واقعی و versioned برای هر منبع، شامل بازار فعال/غیرفعال و pagination.
2. ثبت provider market ID، base/quote دقیق، واحد quote، market type و زمان مشاهده.
3. تطبیق canonical بر اساس شناسه و شواهد؛ ticker به‌تنهایی کافی نیست.
4. processor SQL و pair provisioning متناظر؛ نرخ FX معتبر و تازه برای تبدیل IRT/IRR به quote داخلی در صورت نیاز.
5. قیمت مثبت، تازه و قابل ردیابی؛ سپس تست Market/Limit و سایر چرخه‌های آزمایشی.
6. گزارش observed / active / matched / ambiguous / admitted / tradable به تفکیک صرافی.

## ایمنی
- این تغییر فقط کد discovery در شاخه مستقل GitHub است.
- Edge Function اجرا یا deploy نشده؛ هیچ API زنده‌ای از کد DigiArz فراخوانی نشده است.
- هیچ SQL processor، migration، db push، Production/Supabase write، cron/worker، سفارش واقعی، کیف پول، موجودی، merge یا انتشار انجام نشده است.
- شاخه از Main فعلی ساخته شده و PR #67 دست‌نخورده باقی مانده است.

## منابع
- مستندات رسمی راستین: https://docs.raastin.com/ (فهرست بازارها، دفتر سفارش، معاملات و واحد قیمت)
- API رسمی والکس: https://api-docs.wallex.ir/
- API رسمی آبان‌تتر: https://docs.abantether.com/#api
- API بازار بیت‌پین: https://github.com/bitpin-dev/bitpin-sdk/blob/main/spec/bitpin.yaml


## اصلاح parser راستین پس از بازبینی مستندات — 2026-11-29
بازبینی دقیق‌تر نمونه JSON مستندات رسمی نشان داد schema راستین با parser عمومی اولیه سازگار نیست: فیلدهای اصلی آن `name` (نماد بازار)، `asset` (دارایی معامله‌شده) و `base_asset` (دارایی مظنه) هستند. بنابراین parser عمومی اولیه نمی‌توانست رکوردها را به‌درستی شناسایی کند.

اصلاح شد:
- رکوردهای دارای سه کلید `name + asset + base_asset` نیز شناسایی می‌شوند.
- parser مستقل `raastin_adapter.ts` با نگاشت صریح بازار/دارایی پایه/quote اضافه شد.
- تست‌های `raastin_adapter_test.ts` برای BTC/USDT، USDT/IRT، داده ناقص و نماد نامعتبر اضافه شدند.
- تست‌ها بدون وابستگی خارجی و بدون API call هستند.
- فیلد `enable` همچنان در تعیین active/inactive توسط parser اصلی خوانده می‌شود.

این اصلاح فقط schema parsing را پوشش می‌دهد؛ fixture زنده، pagination، processor SQL و canonical tradable admission همچنان باقی است.

## یافته جدید درباره سرمایکس
یک وب‌سایت ثالث در ۲۸ نوامبر ۲۰۲۶ قیمت‌های تعدادی از دارایی‌های سرمایکس را با زمان‌های به‌روزرسانی مختلف نمایش می‌دهد و ۵۵ دارایی در چهار صفحه فهرست کرده است. این منبع فقط نشان می‌دهد یک feed ثالث از قیمت‌های سرمایکس استفاده می‌کند؛ نه API رسمی سرمایکس را اثبات می‌کند و نه کامل‌بودن کل بازار را. بنابراین اتصال مستقیم Sarmayex همچنان pending می‌ماند تا endpoint عمومی رسمی/مجاز و نوع بازار تأیید شود.


## ممیزی پردازشگر SQL در Main فعلی
فایل migration موجود در Main با نام `supabase/migrations/20261116195814_deduplicate_iran_exchange_sync_rows.sql` بازبینی شد. CTE مربوط به `rows` در تابع `public.process_iran_exchange_asset_sync()` فقط این هفت منبع را پردازش می‌کند:
`nobitex`, `wallex`, `tabdeal`, `ompfinex`, `exir`, `abantether`, `kifpool`.
در این نسخه، مسیر SQL برای `raastin` وجود ندارد. بنابراین اضافه‌کردن parser در Edge Function به‌تنهایی observation را تا canonical matching پیش نمی‌برد. همچنین migration history در `supabase/MIGRATION_RECONCILIATION.md` شکاف فایل‌های منبع دارد؛ هر طراحی migration جدید باید ابتدا با وضعیت واقعی Production و فایل‌های گمشده reconcile شود. هیچ migration یا DB تغییر داده نشده است.

## CI تست parser
workflow موجود `.github/workflows/exact-decimal-tests.yml` اکنون یک مرحله نصب Deno و اجرای تست مستقل Raastin دارد:
`deno test supabase/functions/sync-iran-exchange-assets/raastin_adapter_test.ts`.
پس از push آخرین commit، GitHub برای HEAD جدید هنوز run/status جدیدی برنگردانده است؛ بنابراین این تست‌ها هنوز CI-passed محسوب نمی‌شوند. اجرای workflow قبلی مربوط به commit قدیمی‌تر بود و اثبات اجرای تست parser جدید نیست.
