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
