# طرح آماده‌سازی معاملات آزمایشی بازار تومان و دلار

تاریخ: 2026-12-24
وضعیت: طرح فنی؛ هنوز قابل استقرار یا فعال‌سازی نیست.

## هدف
دارایی‌هایی که هم قیمت معتبر USDT و هم قیمت معتبر تومان دارند، در نهایت بتوانند در هر دو بازار خریدوفروش آزمایشی شوند. قیمت نمایشی به‌تنهایی مجوز معامله نیست.

## شواهد فعلی
- مسیر فعلی `execute_demo_trade` فقط نمادهای `BASEUSDT` را می‌پذیرد، جفت فعال را از `demo_trading_pairs` می‌خواهد و قیمت تسویه را از `market_prices` تازه می‌خواند.
- مسیر `place_limit_order` و پردازش Limit نیز نماد و دارایی رزرو را بر مبنای USDT فرض می‌کنند.
- `market_toman_prices` منبع قیمت مرجع تومان است؛ کامنت جدول در Production آن را indicative/read-only معرفی می‌کند. نباید مستقیماً به‌عنوان منبع تسویه سفارش استفاده شود.
- در بررسی خواندنی قبلی Production، 331 دارایی مشترک بین جفت‌های فعال USDT و قیمت‌های تازه تومان دیده شد؛ این عدد، تعداد دارایی‌های واجد شرایط اولیه است، نه تعداد بازارهای تومانی قابل معامله.

## معماری پیشنهادی
1. مدل بازار را صریح کنیم: `base_asset` + `quote_asset` با quote مجاز `USDT` یا `IRT/TOMAN`. نماد USDT/USDT هرگز ساخته نشود.
2. قیمت‌های قابل تسویه تومان از فید مرجع جدا شوند: قیمت مرجع فقط ورودی کاندید است؛ منبع authoritative بازار تومان باید مستقل، مثبت، دارای زمان دریافت، شناسه منبع و سیاست freshness باشد. در نبود قیمت معتبر، معامله fail-closed شود.
3. کیف پول و رزرو quote به‌صورت دارایی‌محور پیاده شوند؛ خرید، فروش، کارمزد، رزرو، آزادسازی، partial fill، لغو و تسویه باید برای هر دو quote اتمیک باشند.
4. Market، Limit، Stop-Limit و TP/SL باید یک قرارداد نماد/quote مشترک و کنترل دسترسی یکسان داشته باشند. workerهای موجود بدون توقف یا کاهش زمان‌بندی حفظ شوند.
5. تاریخچه سفارش و معامله، موجودی‌ها، تراکنش‌ها، ارزش‌گذاری داشبورد و رابط کاربری باید quote صحیح را نمایش دهند؛ فرانت‌اند هرگز منبع قیمت یا مجوز معامله را تعیین نکند.
6. عرضه مرحله‌ای: ابتدا تست‌های disposable و حساب‌های آزمایشی؛ سپس فعال‌سازی محدود دارایی‌های دارای هر دو منبع تازه؛ در پایان گسترش تدریجی به فهرست کامل واجد شرایط.

## موانع پیش از نوشتن migration اجرایی
- تعریف authoritative تمام ستون‌ها، نوع داده‌ها، constraintها، triggerها، helperها، grants و RLSهای Production برای wallets/orders/reservations/trades/transactions و جداول بازار باید از migration history کامل بازیابی شود.
- باید قرارداد دقیق موجودی تومان مشخص شود: `balance_irr` در کیف پول موجود است، اما واحد ذخیره‌سازی، تبدیل تومان/ریال، سازگاری آن با سایر ledgerها و helper کارمزد باید با DDL و توابع زنده تطبیق داده شود.
- ساختار فعلی order/transaction ممکن است quote را به USDT محدود کرده باشد؛ پیش از تغییر باید همه خواننده‌ها، workerها، گزارش‌ها و قیود وابسته inventory شوند.
- fixture تست باید از schema و RPCهای واقعی مشتق شود؛ تست صرفاً source-contract یا mock به‌تنهایی برای مجوز فعال‌سازی مالی کافی نیست.

## دروازه‌های پذیرش
- تست مثبت و منفی برای هر دو quote، حساب غیرفعال، نماد/جفت غیرفعال، قیمت قدیمی/صفر، موجودی ناکافی، کارمزد، گردکردن، رزرو تکراری و race هم‌زمان.
- تست چرخه کامل Market و Limit شامل partial fill، cancel، release و reconciliation دفترکل.
- آزمون عدم امکان استفاده از قیمت نمایشی `market_toman_prices` به‌عنوان قیمت تسویه بدون اعتبارسنجی مستقل.
- مقایسه مجموع تغییر موجودی، رزرو، سفارش، معامله و تراکنش در هر مسیر؛ هیچ اختلافی مجاز نیست.
- بررسی مجوزهای RPC و RLS و اجرای advisors روی schema آزمایشی.
- فقط پس از عبور همه دروازه‌ها، migration برای بازبینی آماده شود. اعمال Production، تغییر Cron/Worker و انتشار نیازمند تأیید جداگانه کاربر است.

## محدودیت ایمنی
این شاخه فقط طرح فنی را ثبت می‌کند. هیچ migration روی Production اعمال نشده، هیچ RPC/جدول/داده مالی تغییر نکرده، و هیچ worker یا Cron دست‌کاری نشده است. رابط کاربری نیز نباید تا تکمیل موتور مالی، خریدوفروش تومان را فعال نشان دهد.


## بازبینی مستقیم کد منبع (2026-12-24)

فایل مرجع فعلی: `supabase/migrations/20261113161641_enforce_active_accounts_in_demo_trade_and_limit_engine.sql`.

موارد تأییدشده در بدنهٔ `execute_demo_trade`:
- نماد باید با الگوی `BASEUSDT` منطبق باشد؛ بنابراین `USDTIRT` و هر نماد تومانی در ورودی رد می‌شود.
- جفت باید در `demo_trading_pairs` فعال و `quote_asset='USDT'` داشته باشد.
- قیمت اجرا از `market_prices` سمت سرور خوانده می‌شود و فقط تا یک دقیقه تازگی پذیرفته می‌شود؛ پارامتر قیمت ارسالی کلاینت مرجع تسویه نیست.
- دارایی پایهٔ `USDT` به‌عنوان base رد می‌شود؛ پس نباید برای نمایش USDT یک جفت مصنوعی `USDTUSDT` ایجاد کرد.

نتیجهٔ اجرایی: افزودن صرفِ ردیف به جدول جفت‌ها یا تغییر regex رابط کاربری، بازار تومان را فعال نمی‌کند. توسعه باید هم‌زمان قرارداد quote، منبع قیمت تسویه، محاسبه و رزرو quote، ثبت transaction، workerهای Market/Limit/Stop-Limit/TP-SL و نمایش تاریخچه را پوشش دهد. به‌دلیل نبود قرارداد اثبات‌شدهٔ کامل برای واحد و دفترکل تومان در این بازبینی، migration اجرایی عمداً نوشته یا اعمال نشد.

## وضعیت این بازبینی
- [x] بازبینی مستقیم PR و تأیید باز/Draft/ادغام‌نشده بودن آن.
- [x] بازبینی migration واقعی Market و محدودیت quote=USDT.
- [x] بازبینی مسیرهای Limit و Stop-Limit و وابستگی آن‌ها به موتور فعلی.
- [ ] تکمیل inventory همهٔ جداول مالی، triggerها، helperها، RLS و workerها برای quote تومانی.
- [ ] ساخت تست integration وابسته به schema واقعی و چرخه کامل رزرو/partial fill/cancel/reconciliation.
- [ ] نوشتن migration اجرایی فقط پس از عبور از موارد بالا.

## تطبیق با schema زندهٔ Production (فقط خواندنی، 2026-12-24)

بازبینی از طریق فهرست جدول‌ها و کاتالوگ PostgreSQL انجام شد؛ هیچ DDL/DML اجرا نشد.

### یافته‌های قطعی
- `wallets` فعلاً `balance_usdt` و `balance_irr` دارد. مقدار پیش‌فرض `balance_irr=500000000` معادل 50,000,000 تومان است؛ پس ستون از نظر نام ریال است و UI تبدیل واحد انجام می‌دهد. RPC جدید نباید تومان را مستقیم داخل این ستون بنویسد؛ ضریب 10 و قرارداد ledger باید صریح و یکدست باشد.
- `orders` و `trades` فعلاً ستون مستقل `quote_asset` ندارند؛ نماد و شرح تراکنش تنها راه تشخیص quote در مسیر فعلی‌اند. افزودن بازار تومان بدون quote صریح، گزارش و تسویه را مبهم می‌کند.
- `order_reservations.asset` دارایی رزروشده را مشخص می‌کند و باید برای خرید تومانی دارایی quote و برای فروش دارایی پایه را رزرو کند؛ مسیر مصرف/آزادسازی فعلی به USDT وابسته است.
- `transactions.currency` متنی است و می‌تواند quote را ثبت کند، اما واحد تومان/ریال باید در تمام ورودی‌ها و گزارش‌ها یکسان بماند.
- `conditional_orders.symbol` و جفت‌های فعال، الگوی `BASEUSDT` را enforce می‌کنند؛ بنابراین سفارش‌های شرطی و Stop-Limit هم باید قرارداد quote جدید بگیرند.
- `demo_trading_fees` از قبل کلید quote دارد، ولی وجود ردیف فعال و سیاست کارمزد TOMAN باید در تست/پیش‌راه‌اندازی اثبات شود.
- `market_toman_prices` دادهٔ چند صرافی و وضعیت آخرین معامله/quote دارد، اما comment آن صریحاً read-only است؛ این داده بدون انتخاب منبع، کنترل اختلاف قیمت، تازگی و bid/ask معتبر، قیمت اجرای واحد نیست.

### تصمیم طراحی لازم پیش از migration اجرایی
1. قرارداد داخلی واحد پول: quote داخلی با کد یکتای `IRT` (تومان) ذخیره شود و تبدیل به ستون قدیمی `balance_irr` فقط با ضریب 10 در لایه سازگاری انجام شود؛ یا ستون تازه `balance_irt` با backfill/dual-read اضافه شود. این دو راه باید با داده و تمام کلاینت‌های قدیمی مقایسه و یکی انتخاب شود.
2. افزودن `quote_asset` به orders/trades/conditional_orders و قیود سازگار؛ نماد canonical به شکل `BASEIRT` برای بازار تومان و `BASEUSDT` برای دلار.
3. ایجاد جدول قیمت اجرایی مستقل و محافظت‌شده برای TOMAN/IRT، با منبع/بازار مشخص، bid و ask، زمان quote، زمان معامله و کنترل spread/deviation؛ هیچ worker فعلی نباید قیمت نمایشی را اجرا کند.
4. گسترش اتمیک تمام RPCها و workerهای Market/Limit/TP-SL/Stop-Limit، cancellation، reservation consumption، partial fill، transaction و reconciliation. Workerهای فعلی تا تکمیل مسیر جدید دست‌نخورده می‌مانند.
5. فقط جفت‌هایی که شواهد فعال‌بودن معامله در منبع منتخب و قیمت اجرایی تازه دارند وارد فهرست کاندید می‌شوند؛ صرف اشتراک قیمت کافی نیست.

### وضعیت
این بررسی schema واقعی را دقیق‌تر کرد، اما برای ساخت migration مالی امن هنوز لازم است تمام DDL و triggerها، تمام خواننده‌های موجودی `balance_irr`، writerهای `market_toman_prices` و هر هفت worker/RPC وابسته در یک snapshot تستی منطبق شوند. به همین علت، هیچ migration حدسی یا تغییر نیمه‌کاره‌ای به دیتابیس یا فرانت‌اند اضافه نشد.
## ممیزی تکمیلی منبع قیمت تومانی و شرط شروع معاملات (2026-12-24)

فایل منبع فعلی `supabase/functions/refresh-toman-market-prices/index.ts` و ممیزی ثبت‌شده `docs/TOMAN_MARKET_FEED_AUDIT_2026-11-22.md` بازخوانی شد.

- فهرست منبع‌های مورد تأیید محصول Nobitex، Wallex، Bit24 و Kifpool است؛ کاندید شاخه PR اکنون Nobitex، Wallex، Bitpin، Bit24 و Kifpool را فراخوانی می‌کند. Bitpin منبع اضافی موجود در کد است؛ صحت زنده و قرارداد واحد همه providerها باید جداگانه تأیید شود.
- snapshot ممیزی 22 نوامبر 2026 در `market_toman_prices` و `market_toman_price_history` صفر ردیف داشته و 25 درخواست POST تابع در 24 ساعت همگی HTTP 502 بوده‌اند. این داده‌ها تاریخی‌اند و باید قبل از هر تصمیم، snapshot تازه گرفته شود؛ اما برای اثبات سلامت feed کافی نیستند و بالعکس یک blocker جدی‌اند.
- observationهای sync، قیمت اجرایی محسوب نمی‌شوند؛ بعضی نمادهای Kifpool می‌توانند سهام/دارایی توکنیزه باشند. parser باید با کاتالوگ رمزارزهای مجاز تطبیق دهد و قرارداد واحد/سمت bid-ask را اعتبارسنجی کند.
- کد persistence از upsert بر اساس `(exchange, asset_symbol, quote_currency)` استفاده می‌کند؛ این idempotency به‌تنهایی تضمین‌کننده قیمت اجرایی صحیح یا تازه نیست.
- در نتیجه، پیش از توسعه سفارش تومانی باید feed معتبر، تازه، قابل مانیتور و دارای bid/ask انتخاب‌شده و policy اختلاف قیمت آماده باشد. هیچ worker یا RPC نباید `market_toman_prices` نمایشی را مستقیم به settlement تبدیل کند.

### ترتیب امن تحویل
1. اصلاح و تست providerهای مورد تأیید در یک شاخه؛ اضافه‌کردن structured diagnostics و تفکیک خطای provider از cache/database؛ بدون deploy یا فراخوانی Production.
2. تست fixture برای parserهای هر provider، واحد IRT، bid/ask، نمادهای غیررمزارزی، داده stale و اختلاف قیمت؛ فقط خروجی‌هایی که pass می‌شوند وارد کاندید قیمت می‌شوند.
3. بازیابی schema authoritative کامل و ساخت isolated test DB منطبق با Production، سپس طراحی ledger quote IRT و RPCهای Market/Limit/conditional/Stop-Limit با reservation و partial fill.
4. تست end-to-end و regression بازار USDT؛ پس از تأیید صریح جداگانه، برنامه migration/deploy Production تهیه می‌شود.

### معیار عدم فعال‌سازی
تا وقتی feed منتخب قیمت تازه و معتبر ارائه نکند، هیچ دارایی‌ای در بازار تومان قابل معامله علامت‌گذاری نمی‌شود؛ وجود قیمت FX یا مشاهدهٔ فهرست دارایی به‌تنهایی کافی نیست.

## به‌روزرسانی پیاده‌سازی feed بیت۲۴ (2026-12-24)
- adapter اختیاری Bit24 به Edge Function اضافه شد؛ فقط endpoint رسمی فهرست بازارها با quote تومانی IRT را می‌خواند و فقط دارایی‌های coin_type=0 را می‌پذیرد. طبق مستندات رسمی، API بیت۲۴ به توکن نیاز دارد؛ کلید فقط از متغیر سروری BIT24_API_KEY خوانده می‌شود و در کلاینت قرار نمی‌گیرد.
- parser مستقل و تست‌های fixture برای quote تومانی، حذف ارز بانکی/بازار USDT، نماد نامعتبر و پاسخ خالی اضافه شدند.
- Bit24 در این endpoint bid/ask ارائه نمی‌کند؛ بنابراین این adapter فقط یک منبع قیمت مرجع دیگر است و مجوز settlement یا فعال‌سازی معامله نیست.
- adapter تا زمانی که secret در محیط Edge Function تنظیم و feed در محیط ایزوله راستی‌آزمایی نشود، در عمل داده‌ای از Bit24 نمی‌گیرد. هیچ secret یا تغییری در Supabase انجام نشده است.
- Kifpool parser/adapter آزمایشی در کد باقی است، اما invocation فعال provider با پیام `Kifpool Toman endpoint is unverified` عمداً fail-closed شده است؛ داده GraphQL وارد snapshot یا تاریخچه نمی‌شود تا قرارداد رسمی endpoint و واحد قیمت اثبات شود.
- CI برای commit `db11c577adc9ed61ee595436aaa76fccd350902a` در اجرای 51519876320 با نتیجه `success` پایان یافته است؛ این نتیجه آزمون‌های ایزوله و fixture را تأیید می‌کند، نه صحت زنده providerها یا آمادگی Production.


## نتیجه snapshot زنده Production — فقط خواندنی (2026-12-24 08:29 +03:30)

با اجرای query فقط‌خواندنی catalog روی پروژه Production، ساختار و قراردادهای جاری تأیید شد؛ هیچ DDL/DML، تغییر مجوز، Cron یا Worker اجرا نشد.

### یافته‌های قطعی تکمیلی
- demo_trading_pairs فقط 446 جفت فعال با quote_asset='USDT' دارد؛ constraint جدول نیز quote را فقط USDT و نماد را به BASEUSDT محدود می‌کند.
- orders، conditional_orders و مسیرهای Market/Limit/TP-SL/Stop-Limit هیچ quote مستقل قابل اتکایی برای معاملات تومان ندارند؛ conditional_orders.symbol نیز فقط BASEUSDT را می‌پذیرد.
- demo_trading_fees برای IRR نرخ maker/taker برابر 0.25% و برای USDT نرخ maker برابر 0.10% و taker برابر 0.13% دارد. helper واقعی get_demo_trading_fee_rate دقیقاً بر اساس تطبیق quote_asset فعال عمل می‌کند؛ بنابراین TOMAN با ردیف فعلی IRR یکی نیست و باید کد واحد داخلی قبل از طراحی نهایی یکسان شود.
- wallets.balance_irr با default برابر 500,000,000 است و موجودی محصول 50,000,000 تومان را در واحد ریال نگه می‌دارد؛ هر پیاده‌سازی IRT/TOMAN باید تبدیل ×10 را در قرارداد ledger و همه writer/readerها یکپارچه کند.
- market_toman_prices comment صریح «Indicative, read-only Toman quotes; never used by demo trade execution.» دارد. داده جدول فقط منبع مرجع است، نه منبع settlement.
- snapshot providerها: Bit24=172 ردیف و صفر تازه در 5 دقیقه، بدون bid/ask؛ Kifpool=1073 ردیف و صفر تازه در 5 دقیقه، بدون bid/ask؛ Bitpin=597 تازه در 5 دقیقه اما بدون bid/ask؛ Nobitex=237 ردیف، 236 تازه و 236 دارای bid/ask؛ Wallex=168 ردیف، 153 تازه و 168 دارای bid/ask. این شمارش فقط وضعیت لحظه snapshot است و سیاست انتخاب منبع/اختلاف قیمت را جایگزین نمی‌کند.
- جدول‌های مالی و بازار بررسی‌شده RLS فعال دارند؛ FORCE RLS برای آن‌ها فعال نیست. triggerهای زنده guard روی INSERT در orders/trades/transactions و trigger ساخت پروفایل روی auth.users شناسایی شدند.
- Cronهای digiarz-limit-orders، digiarz-stop-limit-orders، digiarz-conditional-orders و digiarz-market-price-refresh هر دقیقه فعال‌اند؛ digiarz-toman-provider-refresh هر 5 دقیقه اجرا می‌شود. هیچ schedule تغییر نکرده است.

### نتیجه و blocker دقیق
اکنون schema زنده و توابع placement واقعی برای جفت‌های USDT بررسی شده‌اند؛ با این حال بازار تومان هنوز قابل فعال‌سازی نیست: جفت‌ها و regexهای سفارش به USDT محدودند، quote در سفارش/معامله مستقل نیست، واحد fee بین IRR و TOMAN ناهمسان است، و providerهای دارای bid/ask هنوز نیازمند انتخاب سیاست settlement، freshness و deviation هستند. همچنین باید body واقعی تمام workerهای اجرایی، cancel/release و reader/writerهای wallet/transactions به snapshot تطبیق داده و در disposable DB با parity کامل تست شوند.

### اقدام انجام‌شده
- فایل supabase/audit/stop_limit_schema_fingerprint.sql گسترش یافت تا ستون‌ها، قیود، indexها، triggerها، policy/grants، توابع مالی، RLS و تمام Cronهای DigiArz را در یک snapshot read-only ثبت کند.
- این query روی Production فقط به‌صورت SELECT/catalog اجرا و نتیجه دریافت شد.
- CI قبلی 4935 موفق بود؛ commit جدید ابزار ممیزی نیازمند اجرای CI جداگانه است.
- هیچ migration مالی، تغییر Production، deploy، merge یا فعال‌سازی بازار تومان انجام نشد.

## بازیابی مستقیم قراردادهای Production و تطبیق دفترکل (فقط خواندنی، 2026-12-24)

در ادامهٔ snapshot قبلی، queryهای catalog و `pg_get_functiondef` مستقیماً روی پروژه Production اجرا شدند. همهٔ queryها SELECT-only بودند.

### ساختار زندهٔ جداول مالی
- `wallets`: ستون‌های `balance_usdt numeric DEFAULT 200` و `balance_irr numeric DEFAULT 500000000`؛ یک wallet یکتا برای هر user.
- `orders`: فقط `symbol, side, order_type, amount, price, filled_amount, remaining_amount, status` و شناسه‌های user/order را دارد؛ `quote_asset` ندارد.
- `trades`: فقط `symbol, side, amount, price, order_id` و شناسه‌های user را دارد؛ `quote_asset` و فیلد fee مستقل ندارد.
- `order_reservations`: `asset, reserved_amount, consumed_amount, released_amount, status`؛ قید accounting تضمین می‌کند consumed + released از reserved بیشتر نشود؛ کلید یکتای order دارد.
- `asset_balances`: برای هر user/asset یکتا و balance غیرمنفی.
- `transactions`: `currency text` و `amount numeric` دارد، اما قرارداد صریح تومان/ریال در schema تعریف نشده است.
- `conditional_orders`: نماد با regex فقط BASEUSDT محدود شده و quote مستقل ندارد.
- `demo_trading_pairs`: قید زنده quote را دقیقاً به USDT محدود کرده و نماد BASEUSDT را enforce می‌کند.
- `demo_trading_fees`: کلید اصلی quote_asset است و محدودیت نرخ 0 تا 5 درصد دارد.

### توابع واقعی و helperهای بازیابی‌شده
- `current_account_is_active()` از `profiles.is_active` برای `auth.uid()` مقدار می‌گیرد؛ SECURITY DEFINER و search_path خالی دارد.
- `get_demo_trading_fee_rate(p_quote_asset,p_liquidity_type)` نرخ maker/taker را فقط از ردیف enabled همان quote می‌خواند؛ اگر ردیف وجود نداشته باشد exception می‌دهد. بنابراین اضافه‌کردن جفت IRT بدون ردیف کارمزد IRT اجرای سفارش را fail می‌کند.
- `private.guard_active_account_writes()` ردیف profile را با FOR SHARE قفل می‌کند و درج سفارش/معامله/تراکنش برای حساب غیرفعال را رد می‌کند.
- در `deactivate_my_account()` ابتدا profile غیرفعال می‌شود و سپس سفارش‌ها و رزروهای باز پاک‌سازی می‌شوند؛ هر تست fixture باید همین trigger و ترتیب را حفظ کند.

### کارمزد و سیاست دسترسی زنده
- ردیف فعال IRR: maker=0.25% و taker=0.25%.
- ردیف فعال USDT: maker=0.10% و taker=0.13%.
- هیچ ردیف TOMAN یا IRT در snapshot کارمزد وجود ندارد؛ نباید نرخ IRR را خودکار معادل IRT فرض کرد.
- RLS روی ده جدول مالی/بازار بررسی‌شده فعال است و FORCE RLS غیرفعال است.
- policyهای زنده عمدتاً SELECT مالک‌محور هستند؛ `demo_trading_pairs` خواندن عمومی دارد. سیاست‌های wallet/orders/trades/transactions/asset_balances برای حساب فعال شرط دارند؛ policy رزرو و conditional_orders بر مالکیت user_id متکی است.
- triggerهای فعال-account روی INSERT در orders، trades و transactions متصل‌اند.

### مواردی که هنوز کامل بازیابی نشده‌اند
- snapshot فعلی ستون‌ها، constraints، indexes، policyها، RLS و triggerهای جداول هدف را از catalog ثبت کرده است؛ اما برای parity کامل باید ACL/GRANT/EXECUTE دقیق همهٔ RPCها و workerها، تمام bodyهای worker/cancel/release، triggerهای تمام schemaها و وابستگی‌های بیرونی به fixture منتقل و دوباره fingerprint شوند.
- schema واقعی را نباید با fixtureهای قدیمی `exact_decimal_*_setup.sql` یکی دانست؛ آن فایل‌ها برای سناریوهای مجزا ساخته شده‌اند و بخشی از آن‌ها ساده‌سازی دارند.
- به‌دلیل نبود quote مستقل در orders/trades و نبود fee row برای IRT، هیچ سفارش تومان نباید ساخته یا فعال شود.

### گام بعدی قابل اجرا
ساخت fixture جدید از catalog واقعی (با حفظ انواع، defaults، constraints، indexes، RLS/policies، triggerها و helperهای بالا)، سپس بارگذاری bodyهای واقعی Market/Limit/TP-SL/Stop-Limit و worker/cancelها در PostgreSQL ایزوله و اجرای ماتریس parity. این fixture باید در شاخه PR و فقط در CI disposable استفاده شود؛ هیچ SQL آن نباید به Production اعمال شود.

## تکمیل مرحله‌ای inventory کاتالوگ Production (فقط خواندنی، 2026-12-24)

بازبینی مستقیم ستون‌ها، قیود و triggerهای جداول مالی و بازار انجام شد. این مرحله فقط SELECT از کاتالوگ PostgreSQL بوده و هیچ DDL/DML اجرا نشده است.

### یافته‌های تأییدشده
- `wallets.balance_irr` از نوع `numeric(24,0)` و `balance_usdt` از نوع `numeric(24,8)` است؛ قید non-negative روی هر دو برقرار است.
- `orders` و `trades` هیچ ستون quote مستقل ندارند. مقدار قیمت سفارش `numeric(24,8)` است؛ بنابراین ثبت quote تومانی در ساختار فعلی مبهم و ناایمن خواهد بود.
- `transactions.currency` فقط text است و قید/قرارداد واحد پولی در خود جدول اثبات نمی‌کند؛ مبلغ آن `numeric(24,8)` است.
- `order_reservations` دارایی رزرو را در `asset` ثبت می‌کند و consumed/released را جدا نگه می‌دارد؛ قید جمع مصرف و آزادسازی را از مقدار رزرو بیشتر نمی‌گذارد.
- `conditional_orders.symbol` همچنان قید regex مختص `BASEUSDT` دارد؛ این جدول نیز quote مستقل ندارد.
- `demo_trading_pairs` دارای قید `quote_asset='USDT'` و نماد مختص USDT است؛ هر base فقط یک pair دارد.
- `market_toman_prices.bid_toman` و `ask_toman` nullable هستند؛ بنابراین وجود قیمت نمایشی به معنی وجود دو سمت قابل اجرا نیست.
- triggerهای فعال روی orders/trades/transactions، تابع `private.guard_active_account_writes()` را اجرا می‌کنند؛ هر مسیر جدید باید این guard را حفظ کند.

### تصمیم اجرایی این مرحله
هیچ migration یا RPC جدیدی بر اساس حدس نوشته نمی‌شود. قبل از طراحی migration باید inventory وابستگی‌های کامل شامل همه RPCها و توابع private، policyهای RLS/grants، workerهای Market/Limit/Stop-Limit/TP-SL، readerهای تاریخچه/داشبورد و semantics دقیق ledger تکمیل شود. سپس یک fixture یکپارچه از همین schema و توابع واقعی ساخته و در CI اجرا خواهد شد.

**نتیجه:** مانع اصلی اکنون مستند و دقیق‌تر شده است: quote در سفارش/معامله/شرطی ثبت نمی‌شود و جفت‌های تومانی با قیود فعلی رد می‌شوند. این مرحله فقط audit است؛ Production بدون تغییر باقی مانده است.

## تکمیل inventory وابستگی‌های Production (فقط خواندنی، 2026-12-24)

در ادامه بررسی قبلی، فهرست توابع وابسته، RLS، و زمان‌بندی Cron از کاتالوگ زنده Supabase خوانده شد. فقط queryهای SELECT اجرا شدند.

### توابع و مسیرهای وابسته
- مسیرهای سفارش شامل `execute_demo_trade`, `place_limit_order`, `place_stop_limit_order`, `place_conditional_exit_order` و workerهای `process_limit_orders`, `process_stop_limit_orders`, `process_conditional_orders` هستند.
- مسیرهای لغو شامل `cancel_limit_order`, `cancel_stop_limit_order`, `cancel_conditional_exit_order` هستند.
- تابع `get_demo_trading_fee_rate(p_quote_asset,p_liquidity_type)` در مسیر انتخاب کارمزد نقش دارد.
- مسیرهای کیف پول/حساب شامل `admin_adjust_wallet`, `new_user_setup`, `deactivate_my_account` و `get_my_order_reservations` هستند.
- مسیرهای قیمت تومانی شامل `refresh_crypto_assets_toman`, `record_toman_market_price_history`, leaseهای refresh و Edge Function زمان‌بندی‌شده هستند.

### RLS و حفاظت حساب
- RLS روی جداول مالی و بازار بررسی‌شده فعال است.
- خواندن سفارش‌ها، معاملات، تراکنش‌ها و کیف پول به `auth.uid()` و `current_account_is_active()` محدود است.
- خواندن رزرو و سفارش شرطی به مالک محدود شده است.
- `demo_trading_pairs` فقط policy خواندن عمومی دارد؛ `demo_trading_fees` در خروجی policy مستقلی نداشت.
- این policyها صرفاً مسیر خواندن را نشان می‌دهند؛ مجوز نوشتن از طریق RPCهای SECURITY DEFINER و triggerهای حساب فعال باید جداگانه با grants و بدنه کامل توابع ارزیابی شود.

### Cronهای فعال مشاهده‌شده
- refresh قیمت/FX هر دقیقه.
- worker سفارش Limit، Conditional و Stop-Limit هر دقیقه.
- refresh قیمت تومانی از provider هر 5 دقیقه.
- refresh فهرست قیمت‌های تومانی در بازه 10 دقیقه‌ای.
- هیچ Cron، Worker یا Secret در این بررسی تغییر نکرد.

### مرز ایمنی و تصمیم
تا زمانی که قرارداد quote در سفارش، معامله، رزرو، fee و history یکپارچه نشده و رفتار لغو/workerها در fixture واقعی اثبات نشده، فعال‌کردن IRT/تومان در pairهای موجود ناایمن است. مسیر پیشنهادی، طراحی migration additive و نسخه‌بندی‌شده همراه با تست shadow/fixture است؛ نه تغییر محدودیت pairها به‌صورت دستی و نه استفاده از قیمت نمایشی به‌عنوان execution quote.

## تکمیل بررسی بدنه توابع و مجوزهای اجرا (فقط خواندنی، 2026-12-24)

### مجوزها و SECURITY DEFINER
- توابع عملیاتی سفارش و معامله در schema عمومی عمدتاً `SECURITY DEFINER` هستند و برای نقش `authenticated` مجوز EXECUTE دارند؛ workerهای پردازش سفارش برای `service_role` و مالک دیتابیس قابل اجرا هستند.
- توابع لغو، مالک سفارش را با `auth.uid()` تطبیق می‌دهند؛ مسیرهای ثبت سفارش و اجرای فوری نیز احراز هویت و فعال‌بودن حساب را کنترل می‌کنند.
- تابع کارمزد `get_demo_trading_fee_rate` برای quote فاقد fee row خطا می‌دهد؛ بنابراین IRT/تومان بدون قرارداد مستقل fee قابل استفاده نیست.
- جدول‌های مالی بررسی‌شده به نقش authenticated فقط SELECT می‌دهند؛ نوشتن مستقیم از کلاینت مجاز نیست و مسیر نوشتن از توابع/workerهای کنترل‌شده انجام می‌شود.
- برای توابع `SECURITY DEFINER`، تنظیم `search_path` خالی مشاهده شد؛ هر SQL جدید باید ارجاع schema-qualified داشته باشد و نباید search_path باز و قابل دستکاری تعریف کند.

### پیامد برای طراحی موتور تومانی
- نباید صرفاً به authenticated مجوز INSERT/UPDATE روی جداول مالی داده شود.
- مسیر جدید باید توابع محدود با بررسی `auth.uid()`، مالکیت، `current_account_is_active()`، رزرو اتمیک و idempotency لغو داشته باشد.
- worker تومانی باید service-role-only و جدا از workerهای USDT بماند؛ هیچ‌یک از Cronهای موجود نباید تغییر کند.
- قبل از هر migration، تعریف کامل ledger/transaction currency، quote snapshot با bid/ask معتبر و freshness، ثبت quote در order/trade/history، و قرارداد کارمزد باید به‌صورت یکپارچه تثبیت شود.

این مرحله فقط catalog/function/ACL را خوانده است؛ هیچ grant، function، policy، جدول، Cron یا داده‌ای تغییر نکرده است.

## بازبینی کاندید Edge Function قیمت تومانی در PR (فقط کد، 2026-12-24)

فایل `supabase/functions/refresh-toman-market-prices/index.ts` روی همین شاخه بازبینی شد؛ این بررسی درباره کد PR است، نه نسخه مستقر Production.

- providerهای فعال در مسیر refresh کاندید: Nobitex، Wallex، Bitpin و Bit24؛ فراخوانی Bit24 به وجود `BIT24_API_KEY` وابسته است.
- کد parser و adapter آزمایشی Kifpool در شاخه باقی مانده، اما فراخوانی فعال آن عمداً با خطای کنترل‌شده رد می‌شود؛ GraphQL اثبات‌نشده به feed وارد نمی‌شود. bid/ask نیز تا تأیید قرارداد null می‌ماند.
- Bit24 فقط در صورت وجود `BIT24_API_KEY` کار می‌کند؛ در نبود Secret، provider به‌صورت configuration-missing شکست می‌خورد. وجود Secret در GitHub یا Supabase از این بررسی کد قابل اثبات نیست و هیچ Secretی خوانده یا تغییر داده نشد.
- کاندید، bid/ask را در ردیف‌های قیمت نگه می‌دارد، upsert را با کلید یکتای واقعی انجام می‌دهد و برای snapshot ناقص ردیف‌های حذف‌شده را prune نمی‌کند؛ timestamp قدیمی باید stale تلقی شود.
- handler برای خواندن/نوشتن cache از service role استفاده می‌کند و session کاربر را قبل از refresh اعتبارسنجی می‌کند. نوشتن‌های این تابع محدود به جداول قیمت تومانی و تاریخچه است؛ این مسیر موتور سفارش یا settlement نیست.
- تست‌های persistence موجود dedupe، conflict-target upsert، خلاصه خطای provider، نبود DELETE و مسیر atomic history RPC را بررسی می‌کنند؛ این‌ها تست helper/fixture هستند، نه اثبات اجرای زنده providerها یا صحت bid/ask آن‌ها.

### دروازه‌های باقی‌مانده
1. اعتبارسنجی read-only زنده Kifpool و اثبات قرارداد واحد/نماد `priceSellIRT`؛ fixture به‌تنهایی کافی نیست.
2. تأیید قرارداد واحد/معنای bid و ask هر provider و آزمون spread، صفر/منفی، پاسخ ناقص و stale؛ Bit24 و Kifpool در حال حاضر bid/ask معتبر ندارند.
3. اثبات تنظیم امن Secret مربوط به Bit24 در محیط هدف، بدون افشای مقدار آن.
4. تست integration کامل در محیط ایزوله با fixtureهای Production-parity.
5. تأیید صریح جداگانه پیش از هر deploy یا refresh روی Production.

تا عبور از این دروازه‌ها، قیمت‌های تومانی فقط مرجع نمایشی باقی می‌مانند و نباید برای اجرای Market/Limit/Stop-Limit/TP-SL یا تغییر موجودی استفاده شوند.

## پیاده‌سازی آزمایشی adapter قیمت Kifpool در شاخه PR (2026-12-24)

- adapter از GraphQL persisted query با نام `headerCoins` استفاده می‌کند که در همگام‌سازی کاتالوگ موجود پروژه ثبت شده است.
- پیش از پذیرش نماد، آن را با نمادهای موجود در کاتالوگ قیمت تومانی فعلی تطبیق می‌دهد؛ بنابراین نمادهای ناشناخته Kifpool (از جمله نمونه سهامی AALON) وارد نمی‌شوند.
- فقط `priceSellIRT` به‌عنوان قیمت مرجع ذخیره می‌شود. به دلیل تأیید نشدن معنای دقیق فیلدهای خرید/فروش، bid/ask عمداً null هستند و داده برای اجرای سفارش مناسب نیست.
- تست fixture برای allowlist، نماد سهامی، قیمت نامعتبر و پاسخ/allowlist نامعتبر اضافه شده است.
- این تغییر فقط در شاخه PR است؛ هیچ Edge Function یا refresh روی Supabase Production اجرا یا deploy نشده است.

### سخت‌سازی allowlist کاندید Kifpool
- allowlist دیگر از قیمت‌های قبلی ساخته نمی‌شود؛ مستقیماً از جدول canonical `crypto_assets` و فقط نمادهای `is_active=true` خوانده می‌شود.
- صفحه‌بندی Range با سقف 25,000 ردیف دارد؛ پاسخ ناقص/نامعتبر یا عبور از سقف باعث fail-closed شدن provider می‌شود.
- این query فقط خواندنی است و در Production اجرا نشده؛ این منطق صرفاً در کد شاخه PR قرار دارد.


## ممیزی خواندنی اجرای زنده Provider در Production (2026-12-24)

این ممیزی فقط لاگ‌های موجود Supabase و کد Edge Function مستقر را خواند؛ هیچ تابعی دستی فراخوانی نشد و هیچ Cron/Secret/داده‌ای از سوی این ممیزی تغییر نکرد.

- نسخه مستقر refresh-toman-market-prices در لحظه بررسی 13 بود. محتوای واقعی Edge Function مستقر فقط سه provider را فراخوانی می‌کند: Nobitex، Wallex و Bitpin؛ کاندید پنج‌منبعی PR هنوز مستقر نیست.
- آخرین اجرای ثبت‌شده در 2026-12-24 ساعت 05:35:04 UTC گزارش کرد: Nobitex برابر 236 ردیف، Wallex برابر 153 ردیف و Bitpin برابر 597 ردیف؛ مجموع 986 ردیف پذیرفته‌شده و صفر ردیف تکراری.
- همان اجرای زمان‌بندی‌شده، upsert قیمت مرجع و RPC تاریخچه را با HTTP 200 ثبت کرده است. این شاهد سلامت مسیر فعلی سه provider و ذخیره قیمت مرجع است، نه اعتبار قیمت اجرایی یا مجوز معامله.
- در نسخه مستقر فعلی هیچ فراخوانی Kifpool یا Bit24 وجود ندارد؛ بنابراین از لاگ‌های Production نمی‌توان زنده‌بودن adapterهای جدید یا تنظیم BIT24_API_KEY را نتیجه گرفت.
- این لاگ‌ها فقط نشان می‌دهند سه منبع موجود کار کرده‌اند؛ تعداد ردیف‌ها به معنی تعداد دارایی‌های قابل معامله در هر دو بازار نیست.

### تصمیم
adapterهای Kifpool و Bit24 در شاخه PR باقی می‌مانند تا قرارداد عمومی/واحد و آزمون read-only مستقل آن‌ها اثبات شود. هیچ deploy، refresh دستی، تغییر Secret یا فعال‌سازی بازار تومانی در این مرحله انجام نشد.


## تطبیق مستندات عمومی Kifpool با adapter شاخه (2026-12-24)

در جست‌وجوی مستندات عمومی، راهنمای توسعه‌دهندگان Kifpool روی دامنه docs.kifpool.io یک REST API عمومی نمونه با endpoint زیر معرفی می‌کند: api.kifpool.io/v2/market/ticker?symbol=BTCUSDT. این قرارداد با درخواست GraphQL persisted query به دامنه kifpool.me و عملیات headerCoins در adapter شاخه یکسان نیست. از این مستندات نمی‌توان endpoint GraphQL یا معنای priceSellIRT را تأیید کرد.

نتیجه: adapter فعلی Kifpool در PR هنوز از نظر قرارداد endpoint/واحد قیمت اثبات‌نشده است؛ نباید آن را منبع معتبر یا زنده اعلام کرد. پیش از پذیرش باید مالکیت/رابطه دو دامنه، schema رسمی GraphQL و واحد/سمت priceSellIRT با پاسخ واقعی read-only و مستند رسمی تطبیق داده شود. مستندات عمومی Bit24 که پیدا شد عمدتاً SDK ثالث است، نه سند رسمی endpoint v2 شاخه؛ بنابراین تأیید رسمی endpoint و دسترسی کلید همچنان باز می‌ماند.

این یادداشت فقط مستندات و کد شاخه را تطبیق می‌دهد؛ هیچ درخواست خصوصی، Secret، deploy یا تغییر Production انجام نشده است.


## به‌روزرسانی نهایی fail-closed و CI (2026-12-24)

- در `supabase/functions/refresh-toman-market-prices/index.ts` فراخوانی فعال `fetchKifpool(...)` با rejection کنترل‌شده جایگزین شده است؛ تا زمان تأیید مستند رسمی API تومان، هیچ پاسخ Kifpool از GraphQL پذیرفته نمی‌شود.
- تست `tests/toman-market-persistence.test.js` صراحتاً نبود فراخوانی فعال Kifpool و وجود guard پیام unverified را بررسی می‌کند.
- CI برای head دقیق `db11c577adc9ed61ee595436aaa76fccd350902a`، run شماره `51519876320`، با وضعیت `completed/success` تمام شده است. مراحل مرورگر واقعی/تم‌ها، اعشار، PostgreSQL disposable، widening rehearsal و ورودی‌های ایزوله Market/Limit موفق بوده‌اند.
- این CI به معنی تکمیل تمام چرخه‌های سفارش یا تأیید بازار تومان نیست؛ اجرای workerها، لغوها، raceها و quote/ledger تومانی در fixture منطبق با Production هنوز دروازه‌های جداگانه دارند.
- PR همچنان open و Draft است؛ هیچ merge، deploy، migration، refresh دستی یا تغییر Production انجام نشده است.
