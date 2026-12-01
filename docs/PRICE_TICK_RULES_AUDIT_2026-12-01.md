# ممیزی قواعد Tick Size و حداقل سفارش — ۱ دسامبر ۲۰۲۶

## هدف
بررسی اینکه آیا وجود ۱۱ قیمت در `market_prices` با بیش از ۱۰ رقم اعشار معنادار، به‌تنهایی مستلزم افزایش precision ستون‌های قیمت تومانی یا سفارش است یا خیر.

## شواهد داده‌ای قبلی
- در ممیزی فقط‌خواندنی `market_prices`، ۸۹۹ ردیف مثبت وجود داشت؛ ۱۱ ردیف بیش از ۱۰ رقم اعشار معنادار داشتند.
- نمونه‌های ثبت‌شده: `PITUSDT`، `VINUUSDT`، `BABYDOGEUSDT`، `MILOUSDT` و `VVSUSDT`.
- شش نماد دیگر و نیز venue قطعی هر ردیف در گزارش داده‌ای موجود این بررسی ثبت نشده‌اند؛ بنابراین برای آن‌ها مقدار tick یا حداقل سفارش حدس زده نمی‌شود.

## یافته مهم درباره منبع قیمت
- بررسی سورس‌های ثبت‌شده در main نشان می‌دهد `refresh_market_prices()` از CoinGecko به‌عنوان منبع اصلی و KuCoin و Gate.io به‌عنوان منابع مکمل/جایگزین استفاده می‌کند.
- در یادداشت تحویل پروژه مورخ ۲۰ نوامبر، دو ابهام مستقل ثبت شده است: پاسخ‌های providerها بدون ترتیب قطعی پردازش می‌شوند و ممکن است چند provider برای یک `symbol` بنویسند؛ همچنین CoinGecko mapping می‌تواند برای یک symbol بیش از یک CoinGecko ID داشته باشد.
- بنابراین `market_prices.symbol` به‌تنهایی venue یا قواعد اجرای سفارش را مشخص نمی‌کند. قیمت مرجع تجمیعی/چندمنبعی را نمی‌توان بدون تعیین venue به tick-size یک صرافی خاص مقید کرد.

## قراردادهای رسمی venueها
- Binance: `GET /api/v3/exchangeInfo` اطلاعات قواعد جاری نماد را می‌دهد. `PRICE_FILTER.tickSize` حد گام قیمت، `LOT_SIZE.stepSize/minQty` قواعد مقدار، و `MIN_NOTIONAL/NOTIONAL` حد ارزش سفارش را تعیین می‌کنند. این قواعد مختص نماد و venue هستند.
  - https://github.com/binance/binance-spot-api-docs/blob/master/rest-api.md#exchange-information
  - https://developers.binance.me/en/docs/products/spot/filters
- KuCoin: `GET /api/v2/symbols/{symbol}` و `GET /api/v2/symbols` فیلدهای `priceIncrement`، `baseIncrement`، `baseMinSize` و `minFunds` را می‌دهند. خود مستند تصریح می‌کند گام قیمت باید مضرب صحیح `priceIncrement` باشد و حداقل ارزش سفارش نیز باید رعایت شود.
  - https://www.kucoin.com/docs-new/rest/spot-trading/market-data/get-symbol
  - https://www.kucoin.com/docs-new/rest/spot-trading/market-data/get-all-symbols
- Gate.io: `GET /api/v4/spot/currency_pairs` فیلدهای `precision`، `amount_precision`، `min_base_amount`، `min_quote_amount` و `trade_status` را برمی‌گرداند.
  - https://www.gate.com/docs/developers/apiv4/en/spot/

## نتیجه و تصمیم مهندسی
1. افزایش precision ستون `market_toman_prices` از `numeric(30,10)` یا تغییر precision سفارش‌ها از `numeric(24,8)` بر اساس تعداد ارقام اعشار قیمت مرجع توجیه نشده است.
2. ابتدا باید برای هر نماد قابل معامله، هویت canonical دارایی، venue مرجع اجرای شبیه‌سازی، quote asset و وضعیت قابل معامله بودن تعیین شود.
3. سپس metadata همان venue به‌صورت read-only دریافت و به قرارداد مستقل شامل `price_tick`، `quantity_step`، `min_quantity`، `min_notional` و وضعیت بازار تبدیل شود؛ مقادیر عددی باید به شکل decimal string نگهداری شوند.
4. اگر DigiArz قصد شبیه‌سازی یک بازار واحد با قیمت مرجع تجمیعی را دارد و نه تقلید اجرای یک venue مشخص، باید سیاست داخلی tick/step/min-notional تعریف شود؛ نباید فیلتر یک صرافی به‌صورت ضمنی به همه نمادها تعمیم یابد.
5. پس از تعیین قرارداد، آزمون‌های مرزی باید روی Market/Limit/Stop-Limit/TP-SL، رزرو، partial fill، fee و P&L اجرا شوند. افزایش precision داده بازار به‌تنهایی نباید دقت ledger یا سفارش را تغییر دهد.

## محدودیت‌های این بررسی
- این مرحله فقط مستندات رسمی و سورس/یادداشت‌های موجود را بررسی کرد؛ هیچ مقدار زنده tick-size یا min-order برای نمادهای خاص ادعا نشده است.
- endpointهای metadata زنده برای ۱۱ ردیف هنوز واکشی و تطبیق داده نشده‌اند؛ ابتدا باید venue واقعی/مقصود هر نماد مشخص باشد.
- هیچ SQL، Supabase Production read/write، migration، cron، deploy، refresh، سفارش یا معامله‌ای اجرا/تغییر داده نشد.
- هیچ Merge انجام نشد؛ این یادداشت فقط در شاخه Draft مربوط به PR #71 ثبت می‌شود.

## تکمیل ممیزی داده‌ای زنده (فقط‌خواندنی)

در ۱ دسامبر ۲۰۲۶، فهرست کامل ۱۱ ردیف از Production فقط با SELECT مجدداً استخراج شد. همهٔ ردیف‌ها از منبع `CoinGecko` هستند؛ این فهرست، نمادهای کامل و precision معنادار را مشخص می‌کند:

| نماد در market_prices | قیمت ثبت‌شده | ارقام اعشار معنادار |
|---|---:|---:|
| BABYDOGEUSDT | 0.000000000250149000 | 15 |
| PITUSDT | 0.000000000119285000 | 15 |
| VINUUSDT | 0.000000000598485000 | 15 |
| BTTUSDT | 0.000000304118000000 | 12 |
| KITEAIUSDT | 0.000000060893000000 | 12 |
| LADYSUSDT | 0.000000004267000000 | 12 |
| MGKLUSDT | 0.000000025885000000 | 12 |
| MILOUSDT | 0.000000001541000000 | 12 |
| PLANETUSDT | 0.000000141384000000 | 12 |
| VVSUSDT | 0.000000654869000000 | 12 |
| WKCUSDT | 0.000000045662000000 | 12 |

تطبیق canonical با `crypto_assets` (فقط‌خواندنی) برای هر ۱۱ نماد یکتا بود:
- BABYDOGE → `baby-doge-coin`
- PIT → `pitbull`
- VINU → `vita-inu`
- BTT → `bittorrent`
- KITEAI → `kiteai`
- LADYS → `milady-meme-coin`
- MGKL → `magikal-ai`
- MILO → `milo-inu`
- PLANET → `planet-token`
- VVS → `vvs-finance`
- WKC → `wiki-cat`

تطبیق موجود در `exchange_asset_observations` نشان می‌دهد این دارایی‌ها در بازارهای محلی هم دیده شده‌اند، اما coverage بین providerها متفاوت است:
- Kifpool: برای هر ۱۱ دارایی observation فعال و matched وجود دارد؛ برای BTT نماد بازار `BTTC` است، نه `BTT`.
- Bit24: در snapshot موجود فقط BABYDOGE با بازارهای `BABYDOGE_IRT` و `BABYDOGE_USDT` مشاهده شد.
- سایر providerها نیز coverage متفاوت دارند؛ بنابراین وجود یک دارایی در فهرست CoinGecko به معنی وجود بازار قابل معامله در تمام صرافی‌ها نیست.

### محدودیت metadata ذخیره‌شده
- payloadهای Kifpool در این جدول شامل قیمت فروش IRT، نام، نماد و اطلاعات نمایش هستند؛ فیلدهای صریح tick-size، quantity-step و minimum-order در payload مشاهده نشدند.
- snapshot ذخیره‌شدهٔ قدیمی Bit24 از `https://pro.bit24.cash/api/v3/markets` برای BABYDOGE شامل `base_coin_decimal`، `quote_coin_decimal`، `each_price` و `total_min` است. این فقط snapshot تاریخی مشاهده‌شده است و نباید به‌عنوان metadata زنده یا برای سایر ۱۰ دارایی تعمیم داده شود.
- در نتیجه، دادهٔ فعلی برای اثبات نیاز به تغییر schema یا تعیین قواعد اجرای شبیه‌سازی کافی نیست. مرحلهٔ بعد باید قراردادهای رسمی بازار برای هر venue منتخب را از endpoint عمومی/مجاز همان venue واکشی کند و تطبیق را با quote و نماد دقیق انجام دهد.

این تکمیل فقط SELECT روی Production انجام داد؛ هیچ داده‌ای تغییر نکرد.


## به‌روزرسانی وضعیت Production و تعیین دامنهٔ واقعی قواعد سفارش — ۱ دسامبر ۲۰۲۶، ۰۸:۳۵ UTC

### ۱) وضعیت جاری منبع قیمت
در یک خواندن مستقل و فقط‌خواندنی از Production، توزیع فعلی ردیف‌های \`market_prices\` چنین بود:

| source ثبت‌شده | تعداد ردیف | به‌روز در ۵ دقیقهٔ اخیر |
|---|---:|---:|
| CoinGecko | ۴۹۴ | ۲۶۳ |
| Gate.io | ۳۹۰ | ۳۹۰ |
| KuCoin | ۱۵ | ۱۵ |
| **مجموع** | **۸۹۹** | **۶۶۸** |

این اعداد snapshot زمان اجرای query هستند، نه تضمین تازگی در زمان‌های بعدی. ۲۳۱ ردیف CoinGecko در پنجرهٔ ۵ دقیقه‌ای تازه نبودند.

### ۲) اصلاح مهم دربارهٔ ۱۱ قیمت با اعشار زیاد
جدول قبلی ۱۱ ردیف را در snapshot اولیه با \`source='CoinGecko'\` ثبت کرده بود. بازخوانی جدید نشان داد منبع/قیمت این ردیف‌ها تغییر کرده و فقط دو مورد از آن‌ها در \`demo_trading_pairs\` حاضرند:

| نماد | منبع و قیمت در snapshot جدید | زمان ثبت | وضعیت جفت قابل معامله |
|---|---|---|---|
| BABYDOGEUSDT | Gate.io — 0.000000000251800000 | 08:35 UTC | فعال |
| BTTUSDT | Gate.io — 0.000000304700000000 | 08:35 UTC | فعال |
| KITEAIUSDT | CoinGecko — 0.000000060712000000 | 08:35 UTC | در فهرست جفت‌های demo نیست |
| LADYSUSDT | CoinGecko — 0.000000004261000000 | 08:35 UTC | در فهرست جفت‌های demo نیست |
| MGKLUSDT | CoinGecko — 0.000000025901000000 | 08:35 UTC | در فهرست جفت‌های demo نیست |
| MILOUSDT | CoinGecko — 0.000000001541000000 | 08:35 UTC | در فهرست جفت‌های demo نیست |
| PITUSDT | CoinGecko — 0.000000000119285000 | ۱۹ نوامبر 22:56 UTC | در فهرست جفت‌های demo نیست |
| PLANETUSDT | CoinGecko — 0.000000141384000000 | ۱۹ نوامبر 22:56 UTC | در فهرست جفت‌های demo نیست |
| VINUUSDT | CoinGecko — 0.000000000598485000 | ۱۹ نوامبر 22:56 UTC | در فهرست جفت‌های demo نیست |
| VVSUSDT | CoinGecko — 0.000000654869000000 | ۱۹ نوامبر 22:56 UTC | در فهرست جفت‌های demo نیست |
| WKCUSDT | CoinGecko — 0.000000045662000000 | ۱۹ نوامبر 22:56 UTC | در فهرست جفت‌های demo نیست |

نتیجه: از ۱۱ نمونهٔ پر‌دقت، در snapshot جاری فقط BABYDOGEUSDT و BTTUSDT به‌عنوان جفت demo فعال وجود دارند؛ بنابراین بررسی tick/step واقعی این ۱۱ نماد را نباید با دامنهٔ فعلی سفارش‌گذاری یکی دانست.

### ۳) مدل جفت‌های قابل معامله و محدودیت انتساب venue
- شمارش فقط‌خواندنی \`demo_trading_pairs\`: ۴۲۰ جفت، هر ۴۲۰ مورد \`is_enabled=true\`.
- ستون‌های جدول عبارت‌اند از \`pair_symbol\`، \`base_coingecko_id\`، \`quote_asset\`، \`is_enabled\` و زمان‌های ایجاد/به‌روزرسانی؛ فیلد venue/exchange یا execution source وجود ندارد.
- تابع جاری \`refresh_market_prices()\` برای یک \`pair_symbol\` قیمت CoinGecko را می‌نویسد و سپس قیمت‌های KuCoin و Gate.io را نیز در همان \`market_prices\` upsert می‌کند. پردازش پاسخ‌های pending بدون \`ORDER BY\` قطعی است؛ در نتیجه مقدار \`source\` در \`market_prices\` فقط provider آخرین نویسنده در آن snapshot را نشان می‌دهد و قرارداد ثابت venue برای اجرای سفارش نیست.
- RPC اجرای Market قیمت تازه را از \`market_prices\` می‌خواند و قیمت ارسالی مرورگر مبنای اجرا نیست. بنابراین موتور فعلی از قیمت مرجع مشترک استفاده می‌کند، نه از یک venue صریح و متصل به هر جفت.

### ۴) تصمیم فنی پیشنهادی
با ساختار فعلی، نسبت‌دادن قواعد Gate.io یا KuCoin به تمام ۴۲۰ جفت از نظر داده‌ای موجه نیست. تا وقتی محصول venue مشخصی را برای هر جفت انتخاب نکرده، مسیر کم‌ریسک‌تر این است:
1. قیمت مرجع چندمنبعی فعلی را از قواعد اجرای سفارش جدا نگه داریم.
2. یک قرارداد داخلی و نسخه‌دار برای \`price_tick\`، \`quantity_step\`، \`min_quantity\` و \`min_notional\` تعریف کنیم؛ مقادیر decimal به‌صورت رشته دقیق نگهداری شوند.
3. برای هر جفت، قواعد داخلی با تست‌های Market/Limit/Stop-Limit/TP-SL، رزرو، partial fill، fee و P&L اعتبارسنجی شود.
4. اگر بعداً venue مشخصی انتخاب شد، metadata زندهٔ همان venue فقط برای جفت‌هایی اعمال شود که نماد و quote دقیقاً match شده و وضعیت tradable آن‌ها تأیید شده است.

این پیشنهاد هنوز تصمیم اجرایی یا تغییر schema نیست. قبل از هر Migration/Production change باید قرارداد محصول و سازگاری با ledger و موتور سفارش به‌طور مستقل تأیید شود.

### ۵) محدودیت واکشی metadata زنده
مستندات رسمی KuCoin و Gate.io فیلدهای قواعد را تعریف می‌کنند، اما endpointهای دادهٔ زندهٔ نمادهای خاص از این محیط در این مرحله قابل واکشی مستقیم نبودند. بنابراین هیچ \`tickSize\`، \`priceIncrement\`، \`stepSize\` یا حداقل سفارش عددی برای BABYDOGEUSDT و BTTUSDT جعل یا حدس زده نشده است. این مرحله فقط queryهای SELECT و بازبینی سورس/مستندات انجام داد؛ هیچ Production data، schema، RPC، cron، order، trade، wallet یا balance تغییر نکرد.
