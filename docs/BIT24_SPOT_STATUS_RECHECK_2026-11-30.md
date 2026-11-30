# بازبینی وضعیت Spot بیت۲۴ — ۳۰ نوامبر ۲۰۲۶

## نتیجهٔ بررسی مستند رسمی
مستند رسمی جاری Bit24 دو سطح دادهٔ متفاوت را نشان می‌دهد:

1. فهرست بازار حرفه‌ای:
   - `GET /pro/capi/v2/markets`
   - نیازمند هدر `X-BIT24-APIKEY` است.
   - پاسخ شامل هویت جفت، نام فارسی، قیمت/حجم ۲۴ساعته و وضعیت‌های جداگانهٔ `margin_order_status` و `bot_order_status` است.
   - در schema مستند این endpoint فیلد صریح `is_spot_trading_allowed` یا `is_active` برای خود بازار تعریف نشده است.
2. اطلاعات دارایی/کیف پول:
   - `GET /asset/capi/v1/wallet/assets`
   - نیازمند همان API token است و نمونهٔ پاسخ آن شامل اطلاعات حساب مانند balance، available_balance و in_orders است.
   - درون هر دارایی، آرایهٔ `markets[]` دارای `base_coin_symbol`, `quote_coin_symbol`, `is_active` است.

## تصمیم ایمنی
- endpoint دوم به‌دلیل بازگرداندن اطلاعات موجودی/حساب، برای discovery عمومی بازارها یا snapshot CI استفاده نمی‌شود؛ حتی اگر فیلد `markets[].is_active` بتواند وضعیت یک جفت را نشان دهد.
- نباید بدون تأیید رسمی Bit24 فرض کرد که `markets[].is_active` در endpoint کیف پول معادل وضعیت قابل معامله بودن Spot در کاتالوگ عمومی است.
- فیلدهای `margin_order_status` و `bot_order_status` نیز جایگزین وضعیت Spot نیستند.
- Adapter فعلی فقط کاتالوگ مستند v2 را با API key از محیط محرمانه می‌خواند و تا زمان دریافت قرارداد/fixture مجاز و مستقل برای وضعیت Spot، observation را inactive نگه می‌دارد.
- هیچ credential، endpoint حسابی، balance، سفارش یا دادهٔ شخصی خوانده نشده است. هیچ API زنده از این بررسی فراخوانی نشده است.

## گام بعدی
از پشتیبانی/تیم فنی Bit24 باید کتبی پرسیده شود آیا فیلد `is_active` در `markets[]` پاسخ wallet/assets دقیقاً وضعیت Spot است و آیا راهی read-only با حداقل داده (بدون balance/account data) برای دریافت همان وضعیت وجود دارد. تا زمان پاسخ، هیچ بازار Bit24 به‌علت status مبهم فعال نمی‌شود.

## منابع
- مستند رسمی Bit24: https://docs.bit24.cash/
- بخش «لیست بازارها»: `GET /pro/capi/v2/markets` و schema پاسخ.
- بخش «اطلاعات دارایی»: `GET /asset/capi/v1/wallet/assets` و schema `markets[].is_active`.
## بازبینی مستقیم مستند رسمی و سخت‌گیری parser — تکمیل ۳۰ نوامبر ۲۰۲۶
- مستند رسمی جاری در https://docs.bit24.cash/ endpoint فهرست بازار را دقیقاً `GET /pro/capi/v2/markets` معرفی می‌کند؛ درخواست به هدر `X-BIT24-APIKEY` نیاز دارد، بدون کلید اختصاصی است و محدودیت مستند آن ۲۵۰ درخواست در دقیقه است.
- قرارداد صفحه‌بندی شامل `current_page`, `per_page`, `total_data`, `last_page`, `has_paginate` و `results` است. پارامتر `only_margin_markets=0` همهٔ بازارها و `1` فقط بازارهای مارجین را فیلتر می‌کند.
- schema رسمی market row شامل `market_name`, `base_coin`, `quote_coin`, `margin_order_status`, `bot_order_status` و `market_24h_information` است؛ فیلد Spot status در schema رسمی فهرست بازار وجود ندارد.
- مستند رسمی یک endpoint مجزای Order Book با مسیر `GET /pro/capi/v2/markets/order-books` نیز نشان می‌دهد و برای ثبت Spot order نیز مسیر مجزا دارد؛ وجود این endpointها به‌تنهایی مجوز یا وضعیت Spot هر ردیف را اثبات نمی‌کند.
- endpoint `GET /asset/capi/v1/wallet/assets` شامل balance/available_balance/in_orders و اطلاعات حساب است. هرچند نمونهٔ آن `markets[].is_active` دارد، برای market discovery عمومی یا CI استفاده نمی‌شود تا دادهٔ حساب خوانده نشود و معنای Spot status بدون تأیید مستقل فرض نشود.
- اصلاح امنیتی parser: چون `is_spot_trading_allowed` در schema رسمی مستند نیست، حتی اگر این فیلد به‌صورت extension در payload ظاهر شود نادیده گرفته می‌شود؛ adapter اکنون تمام observationهای Bit24 را inactive نگه می‌دارد تا سیگنال Spot جداگانه و مستند تأیید شود. تست regression نیز ورودی synthetic با `is_spot_trading_allowed=true` را رد می‌کند.
- هیچ توکن Bit24 استفاده یا درخواست زنده‌ای اجرا نشده است. مسیر ingestion همچنان فقط از secret محیطی `BIT24_API_KEY` استفاده می‌کند؛ هیچ credential در log یا source payload ذخیره نمی‌شود.

## وضعیت
- این نتیجه صرفاً ممیزی قرارداد رسمی و تست آفلاین است؛ نه تأیید بازار زنده و نه فعال‌سازی observationها.
- برای فعال‌سازی بعدی، باید از Bit24 یک فیلد/endpoint رسمی read-only برای وضعیت Spot دریافت شود یا با مجوز owner، یک روش تأییدشدهٔ جداگانه با fixture قابل انتساب طراحی شود. استفاده از wallet/assets به‌عنوان جایگزین خودکار پذیرفته نیست.