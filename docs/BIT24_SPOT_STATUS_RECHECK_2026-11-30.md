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
