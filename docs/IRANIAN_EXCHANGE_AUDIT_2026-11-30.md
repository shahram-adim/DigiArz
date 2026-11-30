# ممیزی منابع صرافی و شمارش Production — ۳۰ نوامبر ۲۰۲۶

## دامنه و ایمنی
این گزارش از بررسی GitHub، مستندات عمومی قابل دسترس و فقط SELECT روی پروژه DigiArz Production تهیه شده است. زمان snapshot پایگاه داده: `2026-11-30 06:14:07 UTC`.

- PR #70 روی شاخه مستقل باقی می‌ماند؛ Draft و ادغام‌نشده.
- هیچ migration، DDL، db push، deploy، Edge Function، API زنده از کد DigiArz، سفارش، کیف پول، موجودی یا تغییر Cron اجرا نشده است.
- موتور سفارش‌ها و Cronهای موجود دست‌نخورده‌اند.
- شمارش صفر در جدول observations به معنی «هیچ مشاهده‌ای در DigiArz Production» است، نه اثبات اینکه صرافی در وب‌سایت خود بازار ندارد.

## شمارش واقعی observations در Production

| صرافی | Observed markets | Active | Matched | Ambiguous | Pending | Unmatched | DigiArz demo-tradable mapped assets |
|---|---:|---:|---:|---:|---:|---:|---:|
| Sarmayex | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Nipoto | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Excoino | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Raastin | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Ramzinex | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Balinex | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| OK-EX (provider key: okex) | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Tetherland | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

در این snapshot، هشت منبع بالا هیچ ردیفی در `public.exchange_asset_observations` ندارند. بنابراین برای هیچ‌کدام تعداد قابل معاملهٔ تأییدشده از روی Production قابل ادعا نیست.

### خط مبنای منابع دارای observation
| صرافی | Observed | Active | Matched | Ambiguous | Pending | Unmatched | DigiArz demo-tradable mapped assets |
|---|---:|---:|---:|---:|---:|---:|---:|
| AbanTether | 948 | 948 | 733 | 66 | 131 | 18 | 361 |
| Bit24 | 351 | 351 | 291 | 26 | 34 | 0 | 89 |
| Exir | 59 | 59 | 15 | 2 | 42 | 0 | 3 |
| Kifpool | 1,272 | 1,272 | 1,121 | 19 | 90 | 42 | 359 |
| Nobitex | 352 | 352 | 258 | 26 | 41 | 27 | 158 |
| OMPFinex | 482 | 391 | 0 | 0 | 482 | 0 | 0 |
| Tabdeal | 1,138 | 1,138 | 331 | 127 | 658 | 22 | 98 |
| Wallex | 373 | 373 | 279 | 30 | 58 | 6 | 86 |

تعریف ستون آخر: تعداد دارایی‌های canonical یکتا که در همان منبع observation فعال و matched دارند، دارایی canonical فعال و در curated listing است، و برای آن یک demo pair فعال با قیمت مثبت و تازه (حداکثر ۲ دقیقه) وجود دارد. این معیار، «قابل معامله در صرافی بیرونی» نیست؛ فقط آمادگی معاملهٔ آزمایشی در DigiArz را می‌سنجد. عددهای matched نیز تعداد observation هستند، نه تعداد دارایی یکتا.

## وضعیت قرارداد API و fixture

### Sarmayex
- صفحه رسمی `https://sarmayex.com/currencies` فهرست دارایی‌ها و قیمت‌ها را نمایش می‌دهد.
- در بررسی فعلی، قرارداد رسمی API عمومی/پایدار برای فهرست بازار یا feed قیمت تأیید نشد.
- وضعیت: `pending_official_public_market_feed`. صفحه عمومی می‌تواند منبع کمکی کشف نام/نماد باشد، نه مجوز ساخت endpoint حدسی.
- نیاز باقی‌مانده: سند رسمی یا تأیید کتبی feed read-only، قرارداد فیلدها، market ID، واحد quote و fixture واقعی.

### Nipoto
- صفحه رسمی بازار و درگاه مستندات API با نسخه‌ای که در یادداشت PR ثبت شده، شناسایی شده است؛ اما محتوای endpointها و schema پاسخ در دسترس بررسی فعلی قرار نگرفت.
- Nipoto خود را فرامارکتی معرفی می‌کند؛ نمایش قیمت بازارهای دیگر به‌تنهایی اثبات order book یا بازار قابل معامله در خود Nipoto نیست.
- نیاز باقی‌مانده: دریافت متن کامل API 1.0.3، تأیید endpoint عمومی read-only، provenance قیمت، شناسه بازار، market type و fixture واقعی.

### Excoino
- صفحات رسمی `/coins` و `/overview-market` داده‌های قیمت/بازار را نمایش می‌دهند و وب‌سایت، بازار Spot P2P و OTC را جدا می‌کند.
- مستند رسمی API عمومی و پایدار برای feed بازار در این بررسی تأیید نشد.
- نیاز باقی‌مانده: سند رسمی feed، تعیین اینکه هر داده از order book بازار P2P است یا قیمت OTC/نمایش، و fixture واقعی با bid/ask یا شواهد قابل معامله بودن.

### Raastin
- قرارداد رسمی مستندشده: `GET https://api.raastin.com/api/v1/market/symbols/`؛ عمومی و بدون توکن.
- فیلدها: `name` بازار، `asset` دارایی معامله‌شده، `base_asset` دارایی quote، `enable` وضعیت بازار. مستندات همچنین endpoint جزئیات بازار و order book عمومی را معرفی می‌کنند.
- Adapter شاخه PR #70 نگاشت این فیلدها را پیاده کرده و فقط `enable === true` را active می‌شمارد؛ IRT را بدون تبدیل به تومان حفظ می‌کند.
- شکاف نام/alias: schema عمومی symbols نام انسانی/فارسی دارایی ندارد. endpoint جزئیات بازار نیز در نمونه مستندشده نام انسانی canonical ارائه نمی‌کند. بنابراین `asset_name` عمداً null است و ticker تنها برای تطبیق کافی نیست.
- نیاز باقی‌مانده: دریافت فهرست رسمی نام/alias از منبع معتبر (ترجیحاً نام فارسی صرافی‌های ایرانی، سپس منبع رسمی پروژه)، fixture واقعی versioned و آزمون مسیر parser تا matching. هیچ alias حدسی اضافه نشود.

### Ramzinex
- مخزن SDK متعلق به سازمان `ramzinex` به مستندات Postman رسمی پیوند می‌دهد و نمونهٔ پاسخ قیمت/شناسه جفت را نشان می‌دهد.
- endpoint فعلی در کد DigiArz یعنی `https://api.ramzinex.ir/exchange/api/v1.0/exchange/pairs` هنوز با قرارداد رسمی/پاسخ واقعی قابل بازیابی در این ممیزی تطبیق داده نشده است.
- نیاز باقی‌مانده: استخراج collection رسمی Postman، تعیین base URL و auth دقیق endpoint عمومی، fixture واقعی جفت‌ها، وضعیت فعال و order book.

### Balinex
- وب‌سایت رسمی وجود بازارهای معاملاتی را اعلام می‌کند؛ مستند عمومی API قابل اتکا در بررسی فعلی پیدا نشد.
- endpoint فعلی کد `https://datafeed.balinex.com/api/datafeed` تا زمان دریافت سند/fixture رسمی تأییدنشده است.
- نیاز باقی‌مانده: سند API، schema/pagination، market ID، quote و fixture واقعی.

### OK-EX
- وب‌سایت رسمی بازار حرفه‌ای و تبادل سریع را معرفی می‌کند؛ قرارداد رسمی API برای endpoint فعلی تأیید نشده است.
- endpoint فعلی کد `https://azapi.ok-ex.io/api/v1/asset/otc` نامزد بررسی است، نه قرارداد تأییدشده؛ وجود `otc` در مسیر به‌تنهایی order book بودن بازار را ثابت نمی‌کند.
- نیاز باقی‌مانده: سند رسمی و تفکیک OTC از order-book، سپس fixture واقعی.

### Tetherland
- قرارداد رسمی API برای endpoint فعلی `https://service.tetherland.com/api/v5` در این بررسی تأیید نشد.
- نیاز باقی‌مانده: سند رسمی، auth، schema، pagination، market type و fixture واقعی.

## معیار گزارش «واقعاً قابل معامله»
برای هر صرافی باید دو عدد جدا ثبت شود:
1. **بازار فعال صرافی:** فقط پس از اثبات status/enable و قابلیت معامله در قرارداد provider؛ برای بازارهای order-book، وجود bid/ask یا endpoint معتبر order book لازم است. قیمت OTC یا ticker به‌تنهایی کافی نیست.
2. **قابل معامله در DigiArz (Demo):** observation فعال و matched + canonical asset فعال و curated + قیمت مثبت و تازه + demo pair فعال. این معیار به‌هیچ‌وجه معامله واقعی در صرافی بیرونی نیست.

## موانع مشترک و مراحل بعدی
1. دریافت قرارداد رسمی و fixture واقعی Sarmayex/Nipoto/Excoino؛ تا آن زمان هیچ endpoint حدسی اضافه نشود.
2. تأمین alias معتبر Raastin و سپس تست canonical matching؛ بدون نام/alias معتبر در pending بماند.
3. برای Ramzinex/Balinex/OK-EX/Tetherland قرارداد فعلی کد با سند رسمی تطبیق داده و fixture واقعی ثبت شود؛ parser عمومی به‌تنهایی تأیید end-to-end نیست.
4. اجرای fixtureهای provider در تست آفلاین/CI و بازسازی زنجیرهٔ adapter → extraction → PostgREST contract → matcher → curated listing با schema نزدیک Production.
5. پیش از هر پذیرش provider جدید، محدودیت CHECK جدول observations و migration مفقود باید جداگانه بررسی شود؛ هیچ تغییر Production بدون تأیید صریح مالک.

## منابع بررسی‌شده
- Raastin API docs: https://docs.raastin.com/
- Sarmayex official currencies: https://sarmayex.com/currencies
- Nipoto API docs landing: https://docs.nipoto.com/apidocs/
- Excoino official coins: https://www.excoino.com/coins
- Excoino market overview: https://www.excoino.com/overview-market
- Balinex official site: https://www.balinex.com/
- OK-EX official site: https://www.ok-ex.io/
- Ramzinex SDK repository (links to Postman API docs): https://github.com/ramzinex/php-sdk

## وضعیت نهایی ایمنی
این گزارش روی شاخه PR #70 ثبت می‌شود. PR باید Draft و ادغام‌نشده باقی بماند. هیچ Production write، migration، db push، deploy، اجرای Edge Function، تماس API زنده از کد DigiArz، تغییر Cron، موتور سفارش، سفارش واقعی، کیف پول یا موجودی در این مرحله انجام نشده است.


## الحاقیه بررسی تکمیلی — قرارداد راستین و سرنخ رمزینکس

### راستین — جزئیات دقیق‌تر از مستند رسمی
بازخوانی مستند رسمی `https://docs.raastin.com/` موارد زیر را صریحاً تأیید می‌کند:
- `GET /api/v1/market/symbols/` عمومی و بدون احراز هویت است؛ فیلترهای `name`, `asset`, `base_asset` دارد.
- نمونه فهرست بازار شامل `name`, `asset`, `base_asset`, `taker_fee`, `maker_fee`, `tick_size`, `step_size`, `min_trade_quantity`, `max_trade_quantity`, `enable` است.
- جزئیات بازار از `GET /api/v1/market/symbols/{symbol}` عمومی است و نمونه آن `price`, `change`, `change_percent`, `high`, `low`, `volume`, `base_volume` دارد.
- Order Book از `GET /api/v1/market/depth/{symbol}` عمومی است و `bids`, `asks`, `last_trade` را ارائه می‌کند.
- مستند رسمی تصریح می‌کند قیمت بازارهای ریالی به **ریال** است؛ بنابراین IRT هرگز نباید به‌عنوان تومان نمایش داده شود یا بدون تبدیل واحد با تومان مقایسه شود.
- بخش سفارش‌گذاری، برداشت و کیف پول خصوصی/حساس است و خارج از محدوده این پروژه read-only قرار دارد؛ هیچ‌یک فراخوانی نمی‌شود.

**محدودیت نام/alias:** بررسی read-only ساختار Production نشان داد `crypto_assets` فقط `coingecko_id`, `symbol`, `name` و فیلدهای قیمت/وضعیت دارد و ستون نام فارسی ندارد؛ جدول عمومی alias/symbol نیز در جست‌وجوی schema پیدا نشد. پس فعلاً منبع داخلی معتبری برای تولید alias فارسی راستین وجود ندارد. تا دریافت منبع رسمی نام‌گذاری از راستین یا نگاشت معتبر صرافی ایرانی، نام انسانی/فارسی را null نگه می‌داریم و ticker-only matching را تأیید نمی‌کنیم.

### رمزینکس — سرنخ تازه، هنوز غیرقطعی
یک مخزن ثالث GitHub با عنوان Ramzinex MCP، میزبان `https://publicapi.ramzinex.com` را برای market data عمومی معرفی می‌کند و endpoint جفت‌ها، order book و قیمت را فهرست می‌کند. این سرنخ با host فعلی کد DigiArz یعنی `api.ramzinex.ir` متفاوت است؛ اما این مخزن ثالث به‌تنهایی سند رسمی رمزینکس نیست. بنابراین:
- endpoint فعلی یا host پیشنهادی تغییر داده نشد.
- هیچ درخواست زنده‌ای به این APIها از کد DigiArz اجرا نشد.
- قبل از تغییر adapter، باید host و مسیر از مستندات رسمی/collection منتشرشده توسط خود Ramzinex یا پشتیبانی رسمی تأیید شود.
- fixture معتبر باید از پاسخ واقعی endpoint عمومی read-only و با حذف داده حساس تهیه شود.

### نتیجه این الحاقیه
هیچ alias فارسی حدسی اضافه نشد، هیچ endpoint تغییری نکرد، و هیچ Production write/migration/deploy یا اجرای API از کد DigiArz انجام نشد.


## الحاقیه بررسی تکمیلی دوم — پیوند رسمی مستندات رمزینکس و تفکیک fixture — ۳۰ نوامبر ۲۰۲۶

### رمزینکس — مرجع رسمی مستندات دقیق‌تر شد
- README مخزن عمومی سازمانی `ramzinex/php-sdk` مستقیماً به مستندات API در Postman پیوند می‌دهد: `https://documenter.getpostman.com/view/15475713/UyxnD4dH`.
- همان README برای نمونه `getPrice(272)` از توکن و headerهای احراز هویت استفاده می‌کند و نمونه پاسخ شامل `pair_id`, `base_currency_id`, `quote_currency_id`, `base_precision`, `quote_precision`, `buy` و `sell` است. این نمونه برای درک مدل داده مفید است، اما به‌تنهایی endpoint عمومی بدون احراز هویت یا پاسخ واقعی زنده را ثابت نمی‌کند.
- مستندات Postman از لینک مخزن سازمانی باز شد، اما محتوای collection در این بررسی قابل استخراج ماشینی نبود؛ بنابراین مسیرها، host عمومی و schema دقیق هنوز به صورت مستقل از متن collection تأیید نشده‌اند.
- پروژه ثالث `dwin-gharibi/ramzinex-mcp` مسیرهای عمومی روی `publicapi.ramzinex.com` را فهرست می‌کند، اما صریحاً غیررسمی است. این منبع فقط سرنخ است و نباید مبنای تغییر endpoint یا پذیرش fixture در DigiArz قرار گیرد.
- نتیجه: endpoint فعلی DigiArz یعنی `https://api.ramzinex.ir/exchange/api/v1.0/exchange/pairs` بدون تغییر باقی می‌ماند؛ fixture واقعی همچنان دریافت‌نشده است.

### راستین — تفکیک نمونه مستندات از fixture واقعی
- مستند رسمی، schema عمومی فهرست بازار را با `name`, `asset`, `base_asset`, `enable` و فیلدهای محدودیت معامله نشان می‌دهد؛ endpoint جزئیات بازار و order book عمومی نیز مستند شده‌اند.
- نمونه‌های JSON در صفحه مستندات، نمونه‌های قراردادی/آموزشی هستند و پاسخ زندهٔ ضبط‌شده از API محسوب نمی‌شوند. بنابراین در وضعیت فعلی هیچ fixture واقعیِ versioned از endpoint راستین در مخزن ادعا نمی‌شود.
- مستند رسمی تصریح می‌کند قیمت بازارهای ریالی به ریال است. هر ingestion آینده باید واحد IRT را صریحاً حفظ کند و تبدیل ریال/تومان را فقط در لایه نمایش/نرمال‌سازی کنترل‌شده انجام دهد.
- هیچ endpoint سفارش‌گذاری، کیف پول، برداشت یا داده خصوصی برای این ممیزی فراخوانی نمی‌شود.

### وضعیت fixture و تصمیم اجرایی
- برای Sarmayex، Nipoto، Excoino، Raastin، Ramzinex، Balinex، OK-EX و Tetherland هنوز fixture زندهٔ قابل انتساب و versioned که در این بررسی از endpoint رسمی عمومی read-only دریافت شده باشد، ثبت نشده است.
- نمونه‌های مستندات رسمی می‌توانند بعداً با برچسب روشن `documentation_example` برای تست قرارداد parser استفاده شوند؛ هرگز نباید با fixture زنده اشتباه گرفته شوند.
- هیچ API زنده‌ای از کد DigiArz اجرا نشد، هیچ endpoint یا adapter تغییر نکرد، هیچ alias حدسی اضافه نشد، و هیچ Production write/migration/deploy یا تغییر Cron/موتور سفارش انجام نشد.


## الحاقیه بررسی تکمیلی سوم — جزئیات قرارداد دفتر سفارش راستین و Postman رمزینکس — ۳۰ نوامبر ۲۰۲۶

### راستین — قرارداد عمومی و معیار سنجش عمق بازار
بازخوانی مستقیم مستند رسمی API (بخش‌های خطوط 36 تا 144 و 234 تا 235 صفحه مستندات) موارد زیر را روشن می‌کند:
- API عمومی بازارها بدون توکن است و محدودیت اعلام‌شدهٔ کلی ۱۰۰ درخواست در دقیقه دارد.
- فهرست بازار: `GET /api/v1/market/symbols/` با فیلدهای `name`, `asset`, `base_asset`, `enable`, محدودیت‌های مقدار و اندازه گام.
- جزئیات بازار: `GET /api/v1/market/symbols/{symbol}` و فیلدهای قیمت/تغییر/حجم.
- دفتر سفارش عمومی: `GET /api/v1/market/depth/{symbol}` با `last_trade`, `bids[]`, `asks[]`. این endpoint برای بررسی شواهد order-book مناسب است.
- معاملات اخیر عمومی: `GET /api/v1/market/trades/?symbol={symbol}`.
- نکته واحد: مستند رسمی صریحاً می‌گوید قیمت بازارهای ریالی به ریال و قیمت بازارهای تتری به USDT است؛ پس `IRT` باید در ingestion با واحد ریال تفسیر شود و نباید مستقیماً تومان فرض شود.
- مسیرهای ثبت/لغو سفارش، wallet، balance و withdrawal خصوصی هستند؛ در محدوده این کار استفاده نمی‌شوند.

**نتیجه فنی برای DigiArz:** parser فعلی فقط `enable === true` را active می‌کند؛ این برای «فعال طبق فهرست بازار» محافظه‌کارانه و درست است، اما اثبات عمق قابل معامله نیست. گزارش آتی باید سه وضعیت را جدا کند: (۱) enabled در فهرست، (۲) پاسخ معتبر دفتر سفارش با bid/ask قابل قبول، (۳) قابل معامله آزمایشی در DigiArz پس از canonical match و curated/demo pair. در این مرحله adapter و schema تغییر نکرده‌اند و fixture زنده همچنان موجود نیست.

### رمزینکس — پیوند رسمی Postman قابل دسترسی، محتوای collection استخراج‌ناپذیر
- README مخزن سازمانی `ramzinex/php-sdk` مستقیماً به collection رسمی Postman با عنوان «Ramzinex API» در `https://documenter.getpostman.com/view/15475713/UyxnD4dH` پیوند می‌دهد.
- بازکردن پیوند Postman در این بررسی موفق شد، اما صفحه هیچ متن/خط قابل استخراجی برنگرداند؛ بنابراین هنوز نمی‌توان از روی محتوای collection، endpointها، host و auth عمومی را مستقل و قطعی تأیید کرد.
- README SDK نمونهٔ `getPrice(272)` را با token و headerهای `Authorization2` و `x-api-key` نشان می‌دهد؛ این نمونه به‌تنهایی اثبات نمی‌کند که endpoint فهرست جفت‌ها خصوصی است یا عمومی. نباید از آن نتیجه بیش از حد گرفت.
- پروژه ثالث Ramzinex MCP endpointهای market pairs و order book را public/no-auth معرفی می‌کند، اما چون منبع ثالث است، تنها سرنخ باقی می‌ماند و برای تغییر کد DigiArz کافی نیست.
- نتیجه اجرایی: هیچ endpoint تغییر نکرد؛ دریافت متن export شدهٔ collection یا تأیید کتبی تیم Ramzinex و سپس fixture واقعی read-only هنوز لازم است.

### تفکیک معیارهای شمارش بازار
از این پس در گزارش providerها، در صورت وجود داده کافی، این سه شمارش باید جدا ارائه شوند:
1. `provider_enabled`: بازار در پاسخ رسمی provider صریحاً فعال است.
2. `orderbook_verified`: endpoint رسمی order book پاسخ معتبر داده و ساختار bid/ask را با قیمت/مقدار معتبر نشان می‌دهد؛ ticker یا OTC quote به‌تنهایی کافی نیست.
3. `digiarz_demo_tradable`: همان تعریف موجود گزارش؛ canonical match + curated asset + fresh positive price + active demo pair.
این شمارش‌ها جایگزین یکدیگر نیستند و تعداد observation را نباید با تعداد دارایی canonical یکتا یکی گرفت.

### ایمنی و نتیجه
هیچ fixture زنده‌ای ساخته یا جعل نشد؛ هیچ API زنده‌ای از کد DigiArz فراخوانی نشد؛ هیچ endpoint یا adapter تغییر نکرد؛ هیچ alias حدسی اضافه نشد؛ و هیچ Production write، migration، deploy، تغییر Cron یا موتور سفارش انجام نشد.


## الحاقیه بررسی تکمیلی چهارم — تأیید host عمومی رمزینکس از SDK رسمی و اصلاح endpoint — ۳۰ نوامبر ۲۰۲۶

### شواهد رسمی از مخزن سازمانی Ramzinex
- فایل اجرایی `src/RamzinexApi.php` در مخزن رسمی `ramzinex/php-sdk`، commit `03b0d1e29cafea3e1c4c9679aa720405e3dbc671`، مستقیماً این مسیرها را روی host عمومی `https://publicapi.ramzinex.com` فراخوانی می‌کند:
  - `getAllPrice()`: `GET /exchange/api/v1.0/exchange/pairs`
  - `getPrice($pairId)`: `GET /exchange/api/v1.0/exchange/pairs/{pairId}`
  - `getOrderBook($pairId)`: `GET /exchange/api/v1.0/exchange/orderbooks/{pairId}/buys_sells`
- هر سه متد با `execute(...)` پیش‌فرض فراخوانی می‌شوند و آرگومان `$private=true` را نمی‌دهند؛ در همان SDK، هدر Bearer فقط وقتی `$private == true` است به‌صورت خودکار افزوده می‌شود. این شاهد رسمی، host و مسیر عمومی بازارها/دفتر سفارش را بسیار قوی‌تر از سرنخ پروژه ثالث تأیید می‌کند.
- نمونه README برای `getPrice(272)` نیز ساختارهایی چون `pair_id`, `base_currency_id`, `quote_currency_id`, `buy`, `sell` را نشان می‌دهد؛ با این حال این نمونه به‌تنهایی fixture زنده یا schema کامل پاسخ `getAllPrice()` نیست.

### اصلاح محدود در DigiArz
- endpoint رمزینکس در رجیستری provider از host تأییدنشده `api.ramzinex.ir` به host رسمی SDK یعنی `publicapi.ramzinex.com` تغییر کرد؛ path نسخه‌دار `/exchange/api/v1.0/exchange/pairs` بدون تغییر ماند.
- یک source-contract regression اضافه شد تا host و path رسمی در تغییرات بعدی ناخواسته برنگردد.
- parser عمومی، mapping بازار، quote-unit، و منطق فعال/غیرفعال دست‌نخورده ماندند؛ چون هنوز پاسخ زندهٔ API و fixture versioned در این ممیزی ثبت نشده و نباید schema پاسخ را از روی حدس تغییر داد.

### مرز تأیید و ایمنی
- این تغییر فقط در شاخه PR #70 است؛ هیچ deploy یا فراخوانی Edge Function انجام نشده.
- صفحه endpoint مستقیم از طریق مرورگر پژوهشی قابل دریافت نبود؛ بنابراین response payload زنده، تعداد بازارها، quote-unitهای هر بازار و ساختار دقیق همه فیلدهای `getAllPrice()` هنوز تأیید نشده‌اند.
- هیچ سفارش، wallet، balance، deposit یا withdrawal استفاده نشده؛ هیچ Production write/migration/db push، Cron یا موتور سفارش تغییر نکرده است.


## الحاقیه پنجم — نتیجه نهایی CI پس از اصلاح host رمزینکس — ۳۰ نوامبر ۲۰۲۶

- روی commit کد/تست `09068f6053131e99b8d8a92e431d678a20435040`، اجرای Iranian exchange matching integration با run ID `46365897071` با نتیجه نهایی `success` تکمیل شد؛ مرحله‌های بررسی قرارداد schema فعلی، CHECK candidate و pipeline آفلاین همگی موفق شدند.
- روی همان commit، اجرای Exact decimal tests با run ID `46365897125` با نتیجه نهایی `success` تکمیل شد؛ تمام ۳۳ مرحله موفق شدند، از جمله تست‌های adapterهای Raastin/Sarrafex، آزمون‌های دقیق اعشاری، lifecycle سفارش‌های آزمایشی و raceهای دو نشست.
- commit بعدی `397587bacc11db38ade0baf67ac2fedf9cde1710` فقط الحاقیه مستنداتی است؛ برای آن workflow جدیدی ثبت نشده است. بنابراین نتایج CI بالا، کد و تست endpoint رمزینکس را در commit قبلی پوشش می‌دهند؛ خود تغییر مستندات دوباره CI نشده است.
- PR #70 همچنان Draft و باز است؛ merge/deploy انجام نشده و mergeability گزارش‌شده true است.
- هیچ fixture زنده از Ramzinex دریافت نشده؛ schema پاسخ `getAllPrice()` هنوز باید با payload واقعی یا مستند رسمی قابل بازیابی تأیید شود. parser فعلاً به شکل حدسی تغییر داده نشده است.


## الحاقیه ششم — سرنخ‌های ثانویه برای Balinex، OK-EX و Tetherland — ۳۰ نوامبر ۲۰۲۶

این بخش صرفاً یافته‌های یک پیاده‌سازی ثالثِ جامعه‌محور و read-only را ثبت می‌کند؛ این پیاده‌سازی وابسته یا مورد تأیید صرافی‌ها نیست و جایگزین مستند رسمی provider نمی‌شود.

### Balinex
- منبع ثالث iran-crypto-mcp، Balinex را دارای بازار order-book توصیف می‌کند، اما در پیاده‌سازی خود فقط فهرست قیمت و candle را خوانده و می‌گوید دفتر سفارش عمومی از WebSocket قابل دسترسی است؛ همچنین قیمت فهرست‌شده تقریباً هر یک دقیقه refresh می‌شود و نباید آن را last-trade یا bid/ask قابل اجرا فرض کرد.
- این یافته با endpoint فعلی DigiArz یعنی https://datafeed.balinex.com/api/datafeed قرارداد رسمی یا schema را اثبات نمی‌کند. endpoint همچنان تأییدنشده است.
- اقدام بعدی: مستند رسمی WebSocket/market feed، event schema، market identity و fixture نسخه‌دار باید از خود Balinex یا منبع رسمی دریافت شود.

### OK-EX
- همان منبع ثالث OK-EX را در دسته broker/instant-swap قرار می‌دهد و برای آن quote خرید/فروش گزارش می‌کند، نه دفتر سفارش عمومی.
- بنابراین endpoint نامزد فعلی DigiArz با مسیر /api/v1/asset/otc نباید به‌عنوان order-book market یا شواهد عمق بازار تفسیر شود؛ تا زمان سند رسمی، حتی quote آن نیز برای admission بازار order-book کافی نیست.
- اقدام بعدی: تأیید رسمی نوع محصول/بازار و قرارداد عمومی quote؛ در صورت OTC بودن، provider باید با نوع بازار مجزا مدل شود.

### Tetherland
- منبع ثالث، Tetherland را نیز در دسته broker با قیمت نمایشی معرفی می‌کند، نه order-book قابل مشاهده. این موضوع فقط سرنخ معماری است و قرارداد API رسمی Tetherland را اثبات نمی‌کند.
- یک صفحهٔ اطلاعات بازار مستقل، لینک مستندات وب‌سرویس Tetherland را به https://docs.tetherland.com/docs/tetherland معرفی می‌کند؛ اما محتوای این مستندات در این مرحله هنوز استخراج و اعتبارسنجی نشده است.
- endpoint فعلی DigiArz یعنی https://service.tetherland.com/api/v5 همچنان تأییدنشده است. پیش از هر تغییر، باید مستند رسمی، مسیر دقیق، روش احراز هویت، schema، واحد quote و market type بررسی شود.

### تصمیم فنی محافظه‌کارانه
- قیمت نمایشی یا quote بروکر معادل order book نیست؛ bid/ask نمایشی بروکر فقط در صورت اثبات قرارداد باید با نوع دادهٔ quote جداگانه نگهداری شود.
- برای Balinex، snapshot قیمت نباید به‌تنهایی orderbook_verified یا digiarz_demo_tradable را فعال کند.
- برای OK-EX و Tetherland، ابتدا باید broker/OTC در برابر exchange/order-book طبقه‌بندی شود؛ این تفکیک باید پیش از نگاشت provider یا هر شمارش «قابل معامله» انجام شود.
- هیچ endpoint، adapter، parser، schema یا Production داده‌ای بر اساس این منابع ثالث تغییر نکرده است.

### منابع این الحاقیه
- منبع ثالث جامعه‌محور: https://github.com/sepehr071/iran-crypto-mcp (بازتاب مستندات نمایشی در https://glama.ai/mcp/servers/sepehr071/iran-crypto-mcp/schema).
- صفحهٔ اطلاعات بازار Tetherland که به مستند وب‌سرویس پیوند می‌دهد: https://english.tgju.org/crypto/exchanges/local/95382/.
- مستندات رسمی معرفی‌شده برای Tetherland، هنوز بررسی‌نشده: https://docs.tetherland.com/docs/tetherland.

### مرز اطمینان و ایمنی
- تمام نکات مربوط به ساختار Balinex/OK-EX/Tetherland در این الحاقیه با برچسب «سرنخ ثالث» ثبت شده‌اند، نه قرارداد تأییدشده provider.
- هیچ API زنده‌ای از کد DigiArz اجرا نشد؛ هیچ endpoint یا adapter تغییر نکرد؛ هیچ Production write، migration، db push، deploy، Edge Function، Cron یا موتور سفارش دستکاری نشد.


## الحاقیه هفتم — بازبینی منابع رسمی OK-EX و صفحات عمومی Balinex و وضعیت مستندات Tetherland — ۳۰ نوامبر ۲۰۲۶

### OK-EX — تفکیک قیمت نمایشی از بازار معاملاتی
- FAQ رسمی OK-EX تصریح می‌کند بخش «قیمت لحظه‌ای» برای مشاهده قیمت بیش از ۸۰۰۰ رمزارز است و صرفاً جنبه اطلاع‌رسانی دارد؛ خریدوفروش در آن بخش انجام نمی‌شود.
- همان FAQ برای مشاهده دارایی‌های قابل معامله و خریدوفروش، کاربر را به دو بخش «تبادل سریع» و «بازار» ارجاع می‌دهد. این سند رسمی، تفکیک قیمت اطلاع‌رسانی از مسیر معاملاتی را تأیید می‌کند، اما به‌تنهایی وجود endpoint عمومی order book یا schema قابل مصرف برای DigiArz را اثبات نمی‌کند.
- بنابراین endpoint نامزد فعلی OTC یعنی `/api/v1/asset/otc` نباید order book تلقی شود. تا زمان دریافت قرارداد رسمی برای بخش «بازار»، OK-EX در این ممیزی همچنان برای admission به‌عنوان order-book provider تأییدنشده است.
- منبع رسمی: https://ok-ex.io/support/faq

### Balinex — صفحه قیمت رسمی و محدودیت شواهد
- صفحه عمومی رسمی قیمت SEI در Balinex زمان به‌روزرسانی قیمت را هر ۳۰ ثانیه نمایش می‌دهد. این فقط cadence نمایش قیمت در همان صفحه را نشان می‌دهد؛ نه API contract، نه last trade، نه bid/ask و نه schema وب‌سوکت.
- مقاله آموزشی رسمی Balinex تعریف مفهومی order book را توضیح می‌دهد، اما مستند API یا WebSocket نیست.
- منبع ثالث جامعه‌محور iran-crypto-mcp همچنان ادعا می‌کند Balinex دفتر سفارش را از WebSocket ارائه می‌کند و snapshot قیمت آن را نباید last trade قابل اجرا دانست؛ این سرنخ مستقل از سوی Balinex تأیید رسمی نشده است.
- در نتیجه endpoint فعلی DigiArz یعنی `https://datafeed.balinex.com/api/datafeed` همچنان تأییدنشده باقی می‌ماند و هیچ parser یا وضعیت orderbook_verified بر مبنای این شواهد فعال نمی‌شود.
- منابع رسمی: https://www.balinex.com/price/sei و https://www.balinex.com/mag/common-terms-of-the-cryptocurrency-market/
- سرنخ ثالث: https://pypi.org/project/iran-crypto-mcp/0.5.2/

### Tetherland — مستند رسمی هنوز غیرقابل بازیابی
- صفحه اطلاعات بازار TGJU لینک وب‌سرویس را به https://docs.tetherland.com/docs/tetherland معرفی می‌کند، اما بازکردن مستقیم این URL در مرورگر پژوهشی خطای دسترسی داد و جست‌وجوی محدود به دامنه نیز endpoint/schema قابل استنادی برنگرداند.
- منبع ثالث iran-crypto-mcp، Tetherland را broker و فاقد order book در پیاده‌سازی خود معرفی می‌کند؛ این یافته رسمی نیست و برای نتیجه‌گیری قطعی درباره همه محصولات Tetherland کافی نیست.
- تا زمان دریافت محتوای قابل بررسی از مستند رسمی یا پاسخ مستندشده از پشتیبانی Tetherland، host/path فعلی `https://service.tetherland.com/api/v5`، روش احراز هویت، واحد قیمت و نوع بازار تأییدنشده می‌ماند.
- منابع: https://docs.tetherland.com/docs/tetherland ؛ https://www.tgju.org/crypto/exchanges/local/95382/advertising ؛ https://pypi.org/project/iran-crypto-mcp/0.5.2/

### تصمیم ممیزی
- «قیمت نمایشی»، «quote خرید/فروش OTC»، «بازار معاملاتی» و «دفتر سفارش bid/ask» چهار مفهوم جدا هستند و نباید در یک نوع provider یا یک وضعیت تأیید ادغام شوند.
- برای OK-EX، فقط بخش قیمت لحظه‌ای به‌صورت رسمی اطلاع‌رسانی است؛ API بازار معاملاتی هنوز مستند نشده.
- برای Balinex، cadence صفحه قیمت ۳۰ ثانیه‌ای، مدرک API یا اجرای سفارش نیست.
- برای Tetherland، به‌دلیل عدم دسترسی به مستند رسمی، هیچ schema یا endpointی تأیید نمی‌شود.
- هیچ fixture زنده‌ای ساخته یا جعل نشد؛ هیچ endpoint، adapter، parser، schema یا Production داده‌ای در این الحاقیه تغییر نکرد.

### وضعیت کنترل‌ها
- بررسی PR #70 در ۳۰ نوامبر ۲۰۲۶: باز، Draft، ادغام‌نشده؛ head همان commit `c899200be3881ebc79b2af5bf08801e23da70184` و base همان `124cc85e53e867056169c9697359939bdad4e2b6`.
- هنگام ثبت این الحاقیه، workflow مربوط به Iranian exchange matching integration موفق بود و Exact decimal tests هنوز `in_progress` گزارش می‌شد؛ نتیجه نهایی آن نباید پیشاپیش موفق تلقی شود.
- هیچ merge، deploy، db push، migration، Production write، اجرای Edge Function، تغییر Cron یا دستکاری موتور سفارش انجام نشد.


## الحاقیه هشتم — اصلاح طبقه‌بندی Tetherland و شواهد رسمی بازارهای Balinex — ۳۰ نوامبر ۲۰۲۶

این الحاقیه یافته‌های تازه را ثبت می‌کند و در موارد تعارض، برچسب‌گذاری قبلی را دقیق‌تر می‌سازد؛ به‌ویژه نباید تمام محصولات Tetherland را OTC فرض کرد.

### Tetherland — تفکیک دو مسیر محصول
- صفحه رسمی عمومی Tetherland در `/currencies/` دو مسیر جداگانه با عناوین «معامله آسان» و «بازار تترلند» را نشان می‌دهد؛ بنابراین خود وب‌سایت رسمی وجود دو مسیر محصول را تأیید می‌کند.
- صفحه مستقل TGJU برای Tetherland نوع بازار/معامله را `spot, OTC` ثبت کرده و quote/base پولی را «ریال، تتر» ذکر می‌کند. این داده، منبع ثالث است و باید در همین سطح اعتبار نگهداری شود؛ اما با وجود صفحه رسمی «بازار تترلند»، فرض قبلی «Tetherland فقط broker/OTC است» بیش از حد کلی است.
- اصلاح نتیجه ممیزی: Tetherland باید به‌عنوان provider با مسیرهای محصول مجزا بررسی شود: (الف) معامله آسان/OTC، (ب) بازار Spot. هیچ‌یک از این دو مسیر تا وقتی API contract رسمی آن بررسی نشود، به معنی تأیید order-book endpoint نیست.
- صفحه رسمی قیمت‌ها شامل فهرست گسترده قیمت‌های دارایی‌هاست؛ نمایش قیمت به‌تنهایی دفتر سفارش یا bid/ask را ثابت نمی‌کند. صفحه TGJU نمونه قیمت‌ها را با واحد ریال نمایش می‌دهد؛ نباید این quoteها به تومان تبدیل/برچسب‌گذاری شوند مگر اینکه قرارداد رسمی واحد تأیید شود.
- مستند رسمی `https://docs.tetherland.com/docs/tetherland` همچنان از طریق ابزار مرور پژوهشی قابل دریافت نبود. host/path فعلی DigiArz یعنی `https://service.tetherland.com/api/v5`، auth، schema، quote unit و مسیر مستقل Spot همچنان تأییدنشده‌اند.
- منابع: https://tetherland.com/currencies/ ؛ https://english.tgju.org/crypto/exchanges/local/95382/ ؛ https://docs.tetherland.com/docs/tetherland

### Balinex — وجود بازارهای معاملاتی رسمی، ولی نبود قرارداد API
- صفحه اصلی رسمی Balinex اعلام می‌کند بیش از ۱۰۰ رمزارز و ۱۹۹ بازار معاملاتی دارد و بازارهای تومان و تتر را به‌صورت جداگانه نشان می‌دهد.
- صفحه رسمی آموزش/اطلاعات SEI می‌گوید معامله SEI در بخش «بازار» انجام می‌شود و بازارهای تومانی و تتری در دسترس‌اند؛ صفحه قیمت SEI زمان refresh نمایشی ۳۰ ثانیه را نشان می‌دهد.
- این شواهد رسمی وجود بازار spot/market product را تقویت می‌کنند، اما هیچ endpoint REST یا WebSocket، عمق order book، فیلدهای bid/ask، شناسه بازار، واحد quote در payload یا rate limit را مستند نمی‌کنند.
- پیوند «بازارهای دیگر» به اپلیکیشن `app.balinex.com` هدایت شد، اما ابزار پژوهشی نتوانست صفحه برنامه را بازیابی کند. بنابراین از این مسیر نیز schema API استخراج نشد.
- نتیجه: Balinex را نباید صرفاً feed قیمت نمایشی تلقی کرد؛ وجود بازار معاملاتی رسمی روشن است. اما endpoint فعلی DigiArz `https://datafeed.balinex.com/api/datafeed` هنوز قرارداد API تأییدشده ندارد و تا دریافت مستند رسمی/fixture معتبر، هیچ parser یا `orderbook_verified` فعال نمی‌شود.
- منابع رسمی: https://www.balinex.com/ ؛ https://www.balinex.com/price/sei ؛ https://app.balinex.com/v2/dashboard/markets?filter=MOST_VOLUME

### وضعیت CI و PR — اصلاح snapshot قبلی
- PR #70 هنگام بررسی مجدد همچنان باز، Draft و ادغام‌نشده است؛ head در زمان ثبت این الحاقیه `1e763c14f44f0dcecf418ab4fcb8777d21188917` و base `124cc85e53e867056169c9697359939bdad4e2b6` بود؛ `mergeable=true`.
- ابزار GitHub در آخرین snapshot، دو workflow با نام‌های Exact decimal tests و Iranian exchange matching integration را برای commit فعلی در وضعیت `in_progress` نشان داد؛ combined status نیز هیچ status check مستقلی برنگرداند. پس نتیجه نهایی این دو run هنوز قطعی نیست.
- این وضعیت، snapshot قبلی الحاقیه هفتم که run matching را موفق ثبت کرده بود، برای head جدیدتر supersede می‌کند؛ نباید موفقیت run مربوط به commit قدیمی را به commit فعلی تعمیم داد.

### مرز ایمنی
- هیچ API زنده‌ای از کد DigiArz اجرا نشد و هیچ payload یا fixture ساختگی تولید نشد.
- هیچ adapter، parser، schema یا Production data تغییر نکرد.
- هیچ migration، db push، deploy، Edge Function، Cron، موتور سفارش یا wallet دستکاری نشد.


## الحاقیه نهم — تفکیک دقیق مسیر بازار OK-EX از قیمت لحظه‌ای و تبادل سریع — ۳۰ نوامبر ۲۰۲۶

این الحاقیه نتیجه قبلی درباره OK-EX را دقیق‌تر می‌کند؛ صفحه رسمی FAQ تفاوت میان سه بخش محصول را صریحاً توضیح می‌دهد.

### شواهد رسمی و اصلاح طبقه‌بندی
- FAQ رسمی OK-EX می‌گوید بخش «قیمت لحظه‌ای» صرفاً اطلاع‌رسانی است و برای خریدوفروش باید به «تبادل سریع» یا «بازار» مراجعه کرد.
- همان FAQ مسیر «بازار» را معامله Spot مبتنی بر USDT توصیف می‌کند: سفارش کاربر پس از ثبت قیمت/مقدار/مجموع وارد فهرست سفارش‌های موجود خریداران یا فروشندگان می‌شود و در صورت وجود سفارش مقابل، تکمیل می‌شود. این توصیف با بازار مبتنی بر فهرست سفارش‌ها سازگار است و با OTC/instant-swap یکی نیست.
- FAQ تصریح می‌کند امکان معامله تومانی در این بخش فقط برای USDT فعال است؛ سایر دارایی‌ها بر مبنای USDT معامله می‌شوند.
- روش‌های ثبت سفارش Spot شامل قیمت ثابت (Limit) و گزینه‌های دیگر در همان بخش بازار است. بخش «تبادل سریع» نیز مسیر جداگانه‌ای است و نباید endpoint OTC نامزد آن به‌عنوان API دفتر سفارش بازار معرفی شود.
- بنابراین طبقه‌بندی قبلی «OK-EX صرفاً قیمت لحظه‌ای/OTC» بیش از حد کلی بود: دست‌کم سه مسیر باید جداگانه مدل شوند: (الف) قیمت لحظه‌ای اطلاع‌رسانی، (ب) تبادل سریع، (ج) بازار Spot مبتنی بر سفارش‌های خریدار/فروشنده.
- این شواهد وجود محصول بازار و مدل فهرست سفارش را تأیید می‌کند، اما API عمومی، REST/WebSocket endpoint، schema bid/ask/depth، شناسه بازار، قرارداد احراز هویت یا rate limit را اثبات نمی‌کند. endpoint نامزد فعلی DigiArz برای OTC همچنان برای بازار Spot معتبر تلقی نمی‌شود و parser/orderbook_verified نباید بدون قرارداد رسمی یا fixture واقعی فعال شود.
- منبع رسمی: https://ok-ex.io/support/faq/ (بخش‌های «قیمت لحظه‌ای»، «تفاوت قیمت لحظه‌ای و بخش معاملاتی»، «چگونه یک معامله باز کنم؟» و «چه روش‌هایی برای ثبت معامله در اسپات»).

### نتیجه ممیزی
- OK-EX دیگر نباید به‌صورت کلی «broker-only» یا «صرفاً قیمت‌نمایشی» طبقه‌بندی شود؛ محصول بازار Spot مبتنی بر سفارش‌ها مستند شده است.
- تأیید وجود محصول بازار ≠ تأیید API قابل‌مصرف؛ وضعیت API و order-book ingestion همچنان نامشخص و fail-closed باقی می‌ماند.
- هیچ endpoint یا payload حدسی به کد اضافه نشده و هیچ parser/adapter/schema/Production data تغییر نکرده است.

### وضعیت PR و CI هنگام ثبت این الحاقیه
- PR #70 روی شاخه `feature/iran-exchange-expansion-raastin-sarmayex-2026-11-29` باز، Draft و ادغام‌نشده باقی می‌ماند؛ این الحاقیه صرفاً مستندات ممیزی است.
- در بررسی ۳۰ نوامبر ۲۰۲۶، Iranian exchange matching integration روی head `4594292fb0e01523f04aaf3acabfebed7419ee6a` با نتیجه success تمام شده بود. Exact decimal tests run `46366808769` هنوز در حال اجرا بود؛ مرحله ۱۸ از ۳۳ در حال اجرا و مراحل ۱ تا ۱۷ موفق بودند. نتیجه نهایی Exact decimal نباید پیشاپیش فرض شود.
- هیچ merge، deploy، db push، migration، Production write، اجرای Edge Function، تغییر Cron یا دستکاری موتور سفارش انجام نشد.


## الحاقیه تکمیلی — قرارداد رسمی Order Book صرافکس — ۳۰ نوامبر ۲۰۲۶

بازخوانی مستقیم مستندات رسمی صرافکس، شواهد API بازار را دقیق‌تر کرد:

- Base URL رسمی REST: `https://api.sarrafex.com`.
- سقف کلی APIهای عمومی: ۵۰۰ درخواست در دقیقه به‌ازای هر IP؛ هر endpoint ممکن است سقف اختصاصی پایین‌تری داشته باشد.
- فهرست بازار: `GET /Exchanger/query/market`، بدون توکن، سقف endpoint اعلام‌شده ۶۰ درخواست در ثانیه. نمونه پاسخ `value[]` شامل `assetPairId`، `pair`، `symbol`، `baseAssetId`، `counterAssetId`، `faName`، `enName`، `latestRate`، `volume`، `timestamp`، `canBuy` و `canSell` است. نمونه رسمی ADA/USDT، `baseAssetId=USDT` و `counterAssetId=ADA` را نشان می‌دهد.
- دفتر سفارش: `GET /Exchanger/query/orderbook`، بدون توکن، سقف endpoint اعلام‌شده ۶۰ درخواست در ثانیه؛ پارامتر اجباری `CounterAssetId`. پاسخ `value[]` دارای `assetPairId`، `pair`، `bids[]` و `asks[]` است و هر سطح قیمت `price` و `quantity` دارد. این یک قرارداد مستند برای order book است، نه صرفاً ticker/OTC quote.
- معاملات اخیر: `GET /Exchanger/query/tradebook`، بدون توکن، با `book[]` و فیلدهای `isBuy`، `price`، `amount` و `creationTime`.
- نرخ محدودیت عملیاتی باید محافظه‌کارانه از سقف کلی ۵۰۰ درخواست در دقیقه/IP پیروی کند؛ سقف ۶۰ درخواست در ثانیهٔ endpoint به معنی مجاز بودن ۶۰ درخواست/ثانیه به‌صورت پایدار نیست.
- مستندات نمونهٔ بازار و orderbook دارای timestampهای سال ۲۰۲۴ هستند؛ این نمونه‌ها قرارداد/شکل پاسخ مستندشده را نشان می‌دهند و fixture زندهٔ ثبت‌شده از endpoint نیستند.
- مستندات حاضر واحد quote مربوط به `IRT` را به‌صورت صریح در بخش REST تعریف نمی‌کنند. وجود نمونه `USDC/IRT` در مستند WebSocket به‌تنهایی مجوز فرض تومان یا تبدیل ریال/تومان نیست؛ quote unit تا دریافت سند صریح یا fixture معتبر، unresolved باقی می‌ماند.
- adapter فعلی DigiArz همچنان فقط discovery بازار را انجام می‌دهد؛ هیچ درخواست orderbook/tradebook به کد اضافه نشده و هیچ API زنده‌ای فراخوانی نشده است. بنابراین برای Sarrafex می‌توان `official_orderbook_endpoint_documented` را ثبت کرد، اما `orderbook_verified` زنده یا `DigiArz demo_tradable` را هنوز اعلام نمی‌کنیم.
- فیلدهای `canBuy` و `canSell` در پاسخ بازار هر دو حفظ/بررسی می‌شوند؛ adapter فعلی تنها وقتی هر دو مقدار boolean دقیقاً `true` باشند بازار را active علامت می‌زند.

منابع رسمی:
- Authentication/Base URL/rate limit: https://apidocs.sarrafex.com/Beginners/Authentication/
- Market config: https://apidocs.sarrafex.com/Exchange/MarketConfig/
- Order book: https://apidocs.sarrafex.com/Exchange/Orderbook/
- Trade book: https://apidocs.sarrafex.com/Exchange/Tradebook/
- WebSocket market snapshot: https://apidocs.sarrafex.com/Websocket/MarketSnapshot/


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


## الحاقیه دهم — بازبینی زندهٔ SDK رمزینکس و وضعیت فعلی Balinex/Tetherland — ۳۰ نوامبر ۲۰۲۶

### Ramzinex — تأیید مستقیم host و endpoint از SDK رسمی
- فایل `src/RamzinexApi.php` در مخزن سازمانی `ramzinex/php-sdk` مستقیماً بازبینی شد؛ این بررسی از README یا مخزن ثالث فراتر می‌رود.
- متد `getAllPrice()` دقیقاً به `GET https://publicapi.ramzinex.com/exchange/api/v1.0/exchange/pairs` وصل می‌شود؛ بنابراین host و مسیر فعلی discovery در رجیستری DigiArz با کد SDK رسمی تطبیق دارد.
- متد `getOrderBook($pairId)` مسیر `GET https://publicapi.ramzinex.com/exchange/api/v1.0/exchange/orderbooks/{pairId}/buys_sells` را به‌کار می‌برد. در فراخوانی SDK، این متد با private flag پیش‌فرض false اجرا می‌شود؛ بااین‌حال SDK اجازه می‌دهد headerهای سفارشی constructor نیز به درخواست‌ها اضافه شوند، پس نباید از این مورد یک تضمین مطلق درباره تمام سیاست‌های دسترسی استنتاج کرد.
- متد `getPrice($pairId)` نیز از همین host و مسیر `/exchange/api/v1.0/exchange/pairs/{pairId}` استفاده می‌کند. نمونهٔ README برای pair 272 فیلدهای `sell`, `buy`, `pair_id`, `base_currency_id`, `quote_currency_id`, precisionها و metadata را نشان می‌دهد؛ این نمونه، پاسخ زنده یا schema کامل فهرست همه بازارها نیست.
- نتیجه: host/path فهرست بازار و endpoint مستند orderbook از منبع رسمی تأیید شدند. اما schema واقعی `getAllPrice()`، قالب نماد، وضعیت فعال، واحد quote، rate limit و سطوح bids/asks هنوز از fixture زنده یا schema رسمی قابل اتکا استخراج نشده‌اند.
- کد DigiArz همچنان از extractor عمومی `kind: markets` استفاده می‌کند؛ بنابراین تأیید host/path به معنی تأیید parser یا end-to-end matching نیست. هیچ parser یا orderbook adapter در این مرحله تغییر نکرد.
- منبع: https://github.com/ramzinex/php-sdk (فایل `src/RamzinexApi.php` و README؛ README به Postman رسمی پیوند می‌دهد).

### Balinex — محصول بازار تأیید؛ قرارداد API هنوز نامعلوم
- وب‌سایت رسمی Balinex وجود بیش از ۱۰۰ رمزارز و ۱۹۹ بازار معاملاتی را اعلام می‌کند و بازارهای تومان و تتر را جداگانه نمایش می‌دهد.
- راهنمای رسمی خریدوفروش، بازار معاملاتی و سفارش Market و Limit را توضیح می‌دهد؛ پس Balinex را نباید صرفاً صفحه قیمت یا OTC فرض کرد.
- با وجود این شواهد محصولی، در صفحات رسمی بررسی‌شده هیچ سند REST/WebSocket قابل استفاده، schema پاسخ، market ID، pagination، orderbook depth، quote unit در payload یا rate limit پیدا نشد.
- endpoint فعلی DigiArz یعنی `https://datafeed.balinex.com/api/datafeed` همچنان تأییدنشده است؛ هیچ تغییری در endpoint یا parser انجام نشود تا سند رسمی یا fixture قابل انتساب دریافت شود.
- منابع رسمی: https://www.balinex.com/ و https://www.balinex.com/buy-sell

### Tetherland — درگاه API رسمی پیدا شد، اما مستندات فعلاً 404 است
- وب‌سایت رسمی فعلی `https://tetherland.ir/` در بخش مستندات، پیوند «مستندات API» را به `https://docs.tetherland.ir/docs/tetherland` ارائه می‌کند.
- بازکردن مستقیم همین URL در زمان بررسی پاسخ `404 Not Found` داد؛ بنابراین وجود درگاه مستندات از وب‌سایت رسمی تأیید است، اما متن قرارداد API قابل بازیابی نیست.
- وب‌سایت رسمی، «معامله آسان» و «بازار تترلند» را جدا می‌کند؛ در بخش بازار، سفارش عادی با قیمت دلخواه و سفارش آنی را توضیح می‌دهد. بنابراین مسیر Spot/market را نباید با quote سادهٔ معامله آسان یکی دانست.
- host/path فعلی DigiArz یعنی `https://service.tetherland.com/api/v5`، روش auth، schema، market ID، pagination، واحد quote و تفکیک endpointهای بازار/معامله آسان هنوز تأیید نشده‌اند. هیچ endpoint یا parser حدسی اضافه نشود.
- منابع رسمی: https://tetherland.ir/ و پیوند مستندات API از همان صفحه به https://docs.tetherland.ir/docs/tetherland (در زمان بررسی 404).

### جمع‌بندی و اقدام بعدی
- Ramzinex: host/path فهرست بازار و endpoint orderbook در SDK رسمی تأیید شد؛ fixture واقعی و schema پاسخ بازار هنوز لازم است.
- Balinex: وجود بازار معاملاتی و سفارش Market/Limit در سایت رسمی تأیید شد؛ قرارداد API هنوز نامعلوم است.
- Tetherland: پیوند رسمی مستندات API شناسایی شد اما مقصد 404 است؛ تفکیک محصول Market از Easy Trade روشن است، ولی endpoint/schema هنوز نامعلوم است.
- هیچ API زنده‌ای از کد DigiArz فراخوانی نشد؛ هیچ fixture ساختگی، تغییر parser/adapter، migration، deploy، db push، Production write، تغییر Cron یا موتور سفارش انجام نشد.


## الحاقیه یازدهم — سرنخ‌های فنی غیررسمی Balinex و Tetherland و بررسی مجوز — ۳۰ نوامبر ۲۰۲۶

### منبع بررسی‌شده و محدودیت حقوقی
- بستهٔ PyPI با نام `iran-crypto-mcp` نسخهٔ 0.5.2 و مخزن منبع اعلام‌شدهٔ آن `https://github.com/sepehr071/iran-crypto-mcp` بررسی شد. صفحهٔ PyPI صریحاً پروژه را unofficial و read-only معرفی می‌کند؛ همچنین مجوز نسخهٔ فعلی را `PolyForm-Noncommercial-1.0.0` اعلام می‌کند.
- چون DigiArz محصولی با قابلیت اشتراک/پرداخت است، کد این پروژه یا adapterهای آن نباید کپی، vendoring یا اقتباس شوند بدون اخذ مجوز تجاری مناسب از صاحب اثر. این ممیزی صرفاً به خواندن سرنخ‌های endpoint/رفتار و ثبت آن‌ها به‌عنوان شواهد غیررسمی محدود شد.
- منبع: https://pypi.org/project/iran-crypto-mcp/ (نسخه 0.5.2، مجوز و disclaimer؛ انتشار ۱۸ نوامبر ۲۰۲۶) و https://github.com/sepehr071/iran-crypto-mcp.

### Balinex — endpoint جدید به‌عنوان سرنخ، نه قرارداد رسمی
- کد adapter غیررسمی مذکور از `POST https://api.balinex.com/landing/v3/markets/{page}/500` با body شامل `sortMarkets`, `filterLabels`, `search`, `favorite`, `sort`, `populate`, `query` استفاده می‌کند؛ پاسخ مورد انتظار `result.items` و `result.total` است.
- همان پیاده‌سازی، فیلدهای `baseCurrency`, `quoteCurrency`, `_id`, `price`, `enabled`, `highPrice24h`, `lowPrice24h`, `percentChange24h`, `volume` و `volume24h` را می‌خواند و قیمت را snapshot می‌داند، نه last trade. این‌ها صرفاً schema استنباط‌شده از کد ثالث‌اند؛ هیچ سند رسمی Balinex یا fixture مستقیم/مستقل در این بررسی به‌دست نیامد.
- endpoint نمودار در همان کد `https://datafeed.balinex.com/api/datafeed/history` با الگوی UDF معرفی شده است؛ این صرفاً سرنخ است و با endpoint قبلی `/api/datafeed` به‌تنهایی قرارداد قابل اتکا ایجاد نمی‌کند.
- نویسندهٔ آن پروژه ادعا می‌کند دفتر سفارش عمومی Balinex فقط از WebSocket قابل دریافت است و REST آن به ورود نیاز دارد؛ معاملات اخیر عمومی ارائه نمی‌شود. چون هیچ سند رسمی WebSocket، event name، subscription payload یا fixture در دست نیست، این ادعا را تأییدشده تلقی نکنید.
- نتیجه: endpoint فعلی DigiArz `https://datafeed.balinex.com/api/datafeed` هنوز تأیید نشده است؛ endpoint جدید `api.balinex.com/landing/v3/markets` هم تا زمان تأیید از وب‌سایت رسمی/fixture مستقل نباید در registry یا parser قرار گیرد. orderbook و trades نیز verified نیستند.

### Tetherland — سرنخ قدیمی/غیررسمی درباره فهرست قیمت
- کد همان پروژهٔ غیررسمی از `GET https://service.tetherland.com/api/v5/currencies` استفاده می‌کند و فیلدهای `symbol`, `toman_amount` یا `price`, `changes_24h` را می‌خواند؛ این اطلاعات، قرارداد رسمی یا live verification محسوب نمی‌شوند.
- یک افزونهٔ مستقل WordPress نیز دامنهٔ `api.tetherland.com` را برای فهرست عمومی قیمت‌ها ذکر می‌کند؛ یک افزونهٔ GNOME هم از API قیمت تترلند نام می‌برد. این دو منبع ثالث، hostهای متفاوت را نشان می‌دهند و در نتیجه نمی‌توانند host فعلی DigiArz یا host جدید را قطعی کنند.
- وب‌سایت رسمی Tetherland به `docs.tetherland.ir/docs/tetherland` لینک می‌دهد که هنگام بررسی 404 بود؛ بنابراین schema، auth، quote unit و اینکه این endpoint مربوط به «معامله آسان» است یا «بازار» نامعلوم است.
- نتیجه: `service.tetherland.com/api/v5/currencies` فقط سرنخ غیررسمی قیمت/فهرست ارز است؛ نباید به‌عنوان market discovery، orderbook یا feed قابل معامله استفاده شود تا سند رسمی/fixture قابل انتساب و تطبیق محصولی فراهم شود.

### اقدام فنی بعدی و خط قرمز
- برای Balinex: از پشتیبانی/تیم فنی، OpenAPI یا نمونهٔ رسمی بازار و WebSocket (اگر وجود دارد) درخواست شود؛ سپس فقط GET/POST read-only در محیط تست مجاز با payload تأییدشده بررسی شود. از حدس‌زدن subscription message خودداری شود.
- برای Tetherland: سند رسمی یا تأیید کتبی اینکه `/api/v5/currencies` فهرست قیمت معامله آسان است یا فهرست بازار، همراه با unit و auth، لازم است.
- هیچ کدی از `iran-crypto-mcp` به DigiArz منتقل نشود؛ مجوز نسخهٔ فعلی non-commercial است.
- هیچ API از کد DigiArz فراخوانی نشد؛ هیچ تغییر parser/adapter، fixture ساختگی، Production write، migration، db push، deploy، Cron یا موتور سفارش انجام نشد.


## الحاقیه دوازدهم — رفع تعارض یادداشت‌های قدیمی با قراردادهای به‌روزشده — ۳۰ نوامبر ۲۰۲۶

این الحاقیه، بخش‌های اولیهٔ همین گزارش را که پیش از اصلاحات بعدی نوشته شده‌اند، به‌روزرسانی می‌کند. برای وضعیت endpoint فعلی، این الحاقیه و الحاقیه‌های دهم/OK-EX بر یادداشت‌های قدیمی‌تر مقدم‌اند:

- **Ramzinex:** یادداشت ابتدایی گزارش که endpoint قدیمی `https://api.ramzinex.ir/exchange/api/v1.0/exchange/pairs` را current معرفی می‌کرد، منسوخ است. بررسی مستقیم SDK رسمی سازمان Ramzinex در `src/RamzinexApi.php` نشان می‌دهد `getAllPrice()` از `GET https://publicapi.ramzinex.com/exchange/api/v1.0/exchange/pairs` استفاده می‌کند. registry فعلی DigiArz و source-contract test روی همین host/path قرار دارند. این تأیید endpoint از SDK رسمی است، نه fixture زنده؛ schema کامل پاسخ، active flag، quote unit، rate limit و parser end-to-end همچنان بازند. منبع: https://github.com/ramzinex/php-sdk
- **OK-EX:** یادداشت ابتدایی که `https://azapi.ok-ex.io/api/v1/asset/otc` را candidate فعلی معرفی می‌کرد، منسوخ است. endpoint قدیمی از registry حذف شده و discovery فعلی از `GET https://sapi.ok-ex.io/api/v1/spot/public/pairs` با adapter اختصاصی `okex_adapter.ts` انجام می‌شود. source-contract test وجود endpoint جدید و نبود URL قدیمی را بررسی می‌کند. adapter فقط pair identity و `isTrade === true` را می‌خواند؛ orderbook/ticker/trades از کد DigiArz فراخوانی نشده‌اند. مستند رسمی: https://docs.ok-ex.io/docs/api/market-api
- **Balinex:** هیچ قرارداد رسمی جدیدی برای `https://datafeed.balinex.com/api/datafeed` یا endpoint ثالث `api.balinex.com/landing/v3/markets` تأیید نشده است. هر دو تا زمان دریافت سند رسمی/fixture مستقل unresolved هستند؛ از سرنخ‌های غیررسمی یا کد دارای مجوز non-commercial برای پیاده‌سازی استفاده نشود.
- **Tetherland:** host و schema هنوز unresolved هستند؛ endpoint ثالث `service.tetherland.com/api/v5/currencies` را به‌عنوان market feed یا orderbook تلقی نکنید.
- **وضعیت PR/CI:** PR #70 روی HEAD `feea5e418b48f956da133f8598a9e481646f268f` باز، Draft، ادغام‌نشده و mergeable است. Matching Integration #124 / run `46372351959` با نتیجه success کامل شد. Exact Decimal #2630 / run `46372351970` در آخرین بررسی هنوز در حال اجرا بود؛ موفقیت آن تا ثبت conclusion نهایی ادعا نمی‌شود.
- این اصلاح صرفاً مستنداتی است؛ هیچ API زنده از کد DigiArz فراخوانی نشد و هیچ parser/adapter، registry، migration، Production، db push، deploy، Edge Function، Cron یا موتور سفارش تغییر نکرد.


## الحاقیهٔ رسمی صرافکس: بازار، دفتر سفارش و معاملات — ۳۰ نوامبر ۲۰۲۶

بازخوانی مستندات رسمی API صرافکس در `https://apidocs.sarrafex.com/` شواهد دقیق‌تری نسبت به یادداشت قبلی فراهم کرد:
- بازارها: `GET /Exchanger/query/market`؛ مستند رسمی صریحاً می‌گوید توکن لازم نیست و محدودیت درخواست ۶۰ در ثانیه است. پاسخ در `value[]` شامل `symbol`, `pair`, `baseAssetId`, `counterAssetId`, `enName`, `faName`, `canBuy`, `canSell`, `latestRate`, `timestamp` و سایر مشخصات بازار است. نمونهٔ مستند ADA/USDT مقدار `counterAssetId=ADA` و `baseAssetId=USDT` را نشان می‌دهد.
- دفتر سفارش: `GET /Exchanger/query/orderbook`؛ عمومی و بدون توکن، محدودیت ۶۰ درخواست در ثانیه. مستندات پارامتر اجباری `CounterAssetId` را ذکر می‌کنند و خروجی `value[]` شامل `AssetPairId`, `Pair`, `bids[]`, `asks[]` با فیلدهای `price` و `quantity` است.
- معاملات اخیر: `GET /Exchanger/query/tradebook`؛ عمومی و بدون توکن، محدودیت ۶۰ درخواست در ثانیه. خروجی `value[]` شامل `AssetPairId`, `Pair`, `book[]` و در نمونه `isBuy`, `price`, `amount`, `creationTime` است.
- هر سه endpoint قابلیت OData query را ذکر می‌کنند. نمونه‌های مستندات دارای timestampهای سال ۲۰۲۴ هستند؛ بنابراین قرارداد مستند شده است، اما freshness یا شکل پاسخ زندهٔ امروز را ثابت نمی‌کنند.
- ابهام باقی‌مانده: نام پارامتر `CounterAssetId` در مستند orderbook با توضیح «ارز اصلی» آمده، اما مثال بازار ADA/USDT و نگاشت شناسه‌ها باید با یک fixture واقعی/مورد تأیید provider تطبیق داده شود. تا آن زمان نباید query parameter را حدس زد یا orderbook adapter نوشت.
- Adapter فعلی Sarrafex در PR فقط discovery بازار را parse می‌کند؛ این بررسی هیچ orderbook/tradebook adapter یا polling زنده‌ای اضافه نکرد.
- نتیجه: Sarrafex اکنون از نظر وجود قرارداد رسمی public market + orderbook + tradebook مستند است؛ با این حال، fixture واقعی و end-to-end adapter → extraction → matching هنوز لازم است.

منابع رسمی:
- Market: https://apidocs.sarrafex.com/Exchange/MarketConfig/
- Orderbook: https://apidocs.sarrafex.com/Exchange/Orderbook/
- Tradebook: https://apidocs.sarrafex.com/Exchange/Tradebook/


## بازخوانی تکمیلی schema بازار صرافکس — ۳۰ نوامبر ۲۰۲۶
در جست‌وجوی مجدد مستند رسمی MarketConfig، schema دقیق‌تری از نمونهٔ قبلی بازیابی شد:
- مستند رسمی علاوه بر `enName` و `faName`، فیلد `name` را نیز در schema معرفی می‌کند؛ در نمونه ADA/USDT، `name` و `faName` هر دو «کاردانو» هستند و `enName=Cardano` است. Adapter فعلی `enName` را برای matcher لاتین انتخاب می‌کند و این رفتار با محدودیت matcher فعلی سازگار است؛ فیلدهای فارسی باید در payload اصلی حفظ شوند.
- نمونهٔ بازار صریحاً `baseAssetId=USDT` و `counterAssetId=ADA` دارد. این نمونه نگاشت فعلی parser را برای جفت ADA/USDT تأیید می‌کند؛ اما معنای پارامتر `CounterAssetId` در endpoint دفتر سفارش همچنان به دلیل توضیح متنی مبهم و نبود fixture هم‌زمان، نیازمند تأیید provider است.
- مستند MarketConfig اکنون در خروجی بازیابی‌شده فیلدهای `canBuy` و `canSell` را جداگانه توصیف می‌کند؛ parser فعلی هر دو را برای active شدن لازم می‌داند. این سیاست fail-closed باقی می‌ماند.
- نمونه‌های Market و Orderbook همچنان timestampهای آگوست ۲۰۲۴ دارند؛ schema رسمی قابل استناد است اما دادهٔ تازهٔ زنده محسوب نمی‌شود.


## تفکیک قرارداد دارایی و بازار در صرافکس — ۳۰ نوامبر ۲۰۲۶
- مستند رسمی `GET /Exchanger/query/asset` یک فهرست مستقل دارایی‌ها معرفی می‌کند؛ فیلدهایی مانند `id`, `name`, `faName`, `isEnabled` و `canTrade` در سطح دارایی قرار دارند.
- مستند رسمی `GET /Exchanger/query/market` فیلدهای بازار/جفت‌ارز مانند `assetPairId`, `pair`, `symbol`, `canBuy`, `canSell`, `baseAssetId`, `counterAssetId`, `acceptedOrderTypes` و قیمت/حجم را جداگانه تعریف می‌کند.
- بنابراین `canTrade` در AssetConfig نباید به‌تنهایی برای فعال‌سازی یک market pair استفاده شود؛ تصمیم فعال بودن بازار باید بر اساس وضعیت خود بازار و semantics تأییدشدهٔ provider باشد. Adapter فعلی همچنان fail-closed است و هر دو `canBuy=true` و `canSell=true` را لازم می‌داند.
- مستند Orderbook همچنان `CounterAssetId` را پارامتر اجباری می‌داند، اما مثال درخواست/مقدار دقیق و معنای فیلتر را نشان نمی‌دهد؛ query واقعی یا adapter دفتر سفارش تا دریافت fixture/تأیید provider مسدود می‌ماند.
- هیچ endpoint زنده فراخوانی نشده و هیچ کد/adapter/registry تغییر نکرده است.

منبع رسمی AssetConfig: https://apidocs.sarrafex.com/Exchange/AssetConfig/


## تفکیک بازار حرفه‌ای و خرید آسان سرمایکس و دسترسی مستندات Nipoto — ۳۰ نوامبر ۲۰۲۶

### Sarmayex
- بازخوانی صفحه رسمی `https://sarmayex.com/currencies` نشان می‌دهد ناوبری سایت، «بازار حرفه‌ای» را به `market.sarmayex.com` و «خرید و فروش آسان» را به مسیر جداگانه ارجاع می‌دهد.
- همان صفحه، جدول دارایی‌ها/قیمت‌ها را در بخش عمومی نمایش می‌دهد و در توضیحات رسمی نیز خرید آسان (OTC) را از بازار معامله حرفه‌ای (P2P) جدا می‌کند.
- نتیجهٔ فنی: قیمت‌ها و نمادهای صفحهٔ عمومی می‌توانند فقط منبع کمکی discovery باشند؛ تا زمانی که feed رسمی بازار حرفه‌ای یا قرارداد API عمومی read-only تأیید نشود، نباید قیمت خرید آسان/OTC به‌عنوان bid/ask یا آخرین معاملهٔ P2P ثبت شود.
- API/OpenAPI و fixture پایدار همچنان تأیید نشده‌اند؛ هیچ endpoint حدسی اضافه نشد.

### Nipoto
- URL رسمی مستندات `https://docs.nipoto.com/apidocs/` در بررسی فعلی از طریق ابزار بازیابی قابل دسترسی نبود (خطای دسترسی داخلی).
- این خطا به معنی نبود API نیست؛ صرفاً یعنی محتوای endpoint/schema در این بررسی قابل تأیید نشد. مسیر endpoint یا auth حدس زده نمی‌شود.
- نیاز باقی‌مانده: نسخهٔ کامل مستندات 1.0.3 یا پاسخ نمونه/fixture قابل انتساب به provider و تأیید عمومی بودن read-only.

منابع:
- Sarmayex official currencies/market navigation: https://sarmayex.com/currencies
- Nipoto official API docs landing: https://docs.nipoto.com/apidocs/


## بازبینی تکمیلی سرمایکس و اکسکوینو — ۳۰ نوامبر ۲۰۲۶

### Sarmayex
- صفحه رسمی عمومی سرمایکس قبلاً بازار حرفه‌ای را از خرید آسان/OTC جدا می‌کرد؛ جست‌وجوی تازه نیز سند API/OpenAPI رسمی قابل بازیابی برای feed عمومی بازار حرفه‌ای پیدا نکرد.
- نتایج ثالث دربارهٔ امکان API از طریق درخواست پشتیبانی وجود دارند، اما سند provider محسوب نمی‌شوند و قرارداد endpoint/auth/schema را اثبات نمی‌کنند؛ بنابراین هیچ مسیر API یا adapter حدسی اضافه نشد.
- نتیجه: Sarmayex همچنان برای ingest مستقیم بازار حرفه‌ای unresolved است؛ در صورت دریافت سند رسمی یا fixture مورد تأیید provider، ابتدا parser آفلاین و قرارداد read-only بررسی می‌شود.

### Excoino
- صفحه رسمی بازار https://excoino.com/market/ در بازیابی متنی فقط پوستهٔ JavaScript/iframe را نشان داد؛ schema یا endpoint عمومی قابل استناد از آن استخراج نشد.
- شرایط رسمی Excoino Market (نتیجه جست‌وجوی صفحه رسمی) بازار را به‌عنوان فضای خریدوفروش بین کاربران توصیف می‌کند؛ همچنین صریحاً می‌گوید قیمت‌های درج‌شده توسط کاربران ثبت و مدیریت می‌شوند و Excoino در تعیین آن‌ها نقشی ندارد. سند همچنین به محدودیت معامله/انتقال دارایی‌های BSC در همان محصول اشاره می‌کند.
- بنابراین نباید داده‌های user-posted marketplace را بدون تفکیک نوع سفارش/منبع، معادل feed متمرکز اسپات یا آخرین معامله تلقی کرد. قرارداد REST/WebSocket عمومی و پایدار همچنان تأیید نشده است.
- هیچ endpoint، parser یا adapter جدیدی اضافه نشد و هیچ API زنده فراخوانی نشد.

منابع:
- Excoino official market page: https://excoino.com/market/
- Excoino official Market terms surfaced at https://excoino.com/ (نتیجه رسمی شرایط و مقررات اکسکوینو مارکت)
- Sarmayex official currencies/market navigation: https://sarmayex.com/currencies


## ممیزی قرارداد رسمی ارزینجا — ۳۰ نوامبر ۲۰۲۶
- مستندات رسمی ارزینجا آدرس پایه `https://api-v2.arzinja.app/api` را معرفی می‌کند و Public endpoints را بدون احراز هویت قابل استفاده می‌داند.
- فهرست بازارها از `GET /v1/services/market/all-market` ارائه می‌شود؛ پارامتر `provider_type` بین `otc`, `exchange`, `p2p` تمایز می‌گذارد. DigiArz فقط `p2p` را برای این منبع درخواست می‌کند تا جفت‌های خرید آسان به‌عنوان بازار حرفه‌ای تفسیر نشوند.
- پاسخ نمونهٔ رسمی `result[]` شامل wrapper pair و فیلدهای هویت base/quote و نام فارسی است. status بازار از `buyStatus`, `sellStatus`, `exchangeStatus` می‌آید؛ adapter هر سه مقدار عددی ۱ را برای active لازم می‌داند. نام انگلیسی `enBaseAsset` برای matcher و نام فارسی `faBaseAsset` در payload ممیزی نگهداری می‌شود.
- pagination مستند با `page`, `per_page` و `pagination.total/count/current_page/total_pages` انجام می‌شود. helper تمام صفحات را کنترل می‌کند و در صورت تغییر metadata، صفحهٔ تکراری یا دریافت ناقص هیچ کاتالوگ ناقصی را برای upsert برنمی‌گرداند.
- endpoint عمومی read-only است؛ هیچ API زنده‌ای در این مرحله فراخوانی نشده و هیچ fixture تازه/شمارش زنده ثبت نشده است.
- منابع رسمی: https://arzinja.info/api-docs (بخش Public services و Markets Pair List).


## Snapshot زندهٔ عمومی Arzinja P2P — ۳۰ نوامبر ۲۰۲۶، 08:32 UTC
- [x] درخواست read-only با GET https://api-v2.arzinja.app/api/v1/market/all-market?provider_type=p2p&page=1&per_page=100 موفق شد؛ ۲۳ ردیف بازار، همگی active، با quote IRT و ۲۳ نماد پایه دریافت شد.
- مسیر /api/v1/services/market/all-market که عنوان endpoint در مستندات است در درخواست زنده HTTP 404 برگرداند؛ مسیر کوتاه /api/v1/market/all-market که در pagination link مستندات آمده، HTTP 200 برگرداند. adapter به مسیر زندهٔ تأییدشده اصلاح شد.
- نمادها و baseAssetSlug زنده: ADA/cardano, ATOM/cosmos, AVAX/avalanche, BNB/binance-coin, BTC/bitcoin, DOGE/dogecoin, DOT/polkadot, ETH/ethereum, LINK/chainlink, LTC/litecoin, NEAR/near-protocol, NOT/notcoin, PAXG/pax-gold, PEPE/pe-pe, POL/pol, SHIB/shiba, SOL/solana, TRX/tron, UNI/uniswap, XAUT/tether-gold, XRP/ripple, ZEC/zcash, ZRO/layerzero.
- هر ۲۳ نماد حداقل یک رکورد در crypto_assets دارد؛ درج ردیف دارایی جدید لازم نیست. در snapshot فعلی ۱۲ نماد curated هستند و ۱۱ مورد به دلیل تکرار ticker/ابهام هویت از auto-list guard عبور نکرده‌اند.
- ۱۷ slug مستقیماً با CoinGecko ID برابرند. شش alias دقیق منبع به IDهای canonical موجود نگاشت شدند: avalanche→avalanche-2, binance-coin→binancecoin, near-protocol→near, pe-pe→pepe, pol→polygon-ecosystem-token, shiba→shiba-inu. هر alias علاوه بر slug باید با base symbol مورد انتظار هم منطبق باشد.
- adapter ArzinjaMarket اکنون asset_slug را نیز parse می‌کند؛ raw wrapper همچنان در source_payload حفظ می‌شود تا matcher SQL بتواند slug را به‌صورت دقیق بررسی کند.
- هیچ observation، curated listing یا crypto_assets در Production نوشته نشد؛ snapshot فقط در GitHub Actions خوانده و در log ثبت شد.
