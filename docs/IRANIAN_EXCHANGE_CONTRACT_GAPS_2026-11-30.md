# ممیزی تکمیلی قرارداد Bit24 و Tabdeal — ۳۰ نوامبر ۲۰۲۶

## دامنه و ایمنی
این یادداشت فقط مستندات رسمی و کد موجود در شاخه PR #70 را با هم تطبیق می‌دهد. هیچ API زنده‌ای از DigiArz فراخوانی نشده است. هیچ parser، adapter، registry، fixture عملیاتی، migration، deploy، Production write، cron، worker یا موتور سفارش تغییر نکرده است.

## Bit24 — قرارداد رسمی پیدا شد، اما با endpoint فعلی PR یکی نیست

### قرارداد رسمی مستند
درگاه رسمی توسعه‌دهندگان Bit24 در https://docs.bit24.cash/ در بخش «لیست بازارها» این قرارداد را منتشر می‌کند:
- درخواست: `GET /pro/capi/v2/markets`
- host نمونه: `https://rest.bit24.cash`
- پارامترهای صفحه‌بندی: `page` و `per_page` (پیش‌فرض per_page برابر 40)
- metadata: `has_paginate`, `total_data`, `current_page`, `last_page`, `per_page`
- پاسخ در `data.results[]`
- هویت بازار: `market_name`، `base_coin.symbol` و `quote_coin.symbol`
- اطلاعات نام و لوگو: `base_coin.name`, `base_coin.fa_name`, `base_coin.logo`
- وضعیت‌ها و داده ۲۴ساعته در ساختارهای مجزا؛ نمونه رسمی قیمت و حجم ۲۴ساعته را نیز نشان می‌دهد.
- مستند رسمی صریحاً می‌گوید برای این endpoint ارسال `X-BIT24-APIKEY` لازم است؛ محدودیت مستندشده ۲۵۰ درخواست در دقیقه است.

منبع رسمی: https://docs.bit24.cash/ (بخش «لیست بازارها»، نمونه و پارامترهای پاسخ).

### قرارداد رسمی مستند (تکمیل بررسی ۳۰ نوامبر)
در مستند رسمی جاری، مسیر و schema دقیق به این صورت است:
- درخواست: `GET https://rest.bit24.cash/pro/capi/v2/markets`
- احراز هویت: هدر `X-BIT24-APIKEY` الزامی است؛ کلید اختصاصی برای این GET لازم نیست.
- محدودیت نرخ مستندشده: ۲۵۰ درخواست در دقیقه.
- پارامترهای صفحه‌بندی: `page` (پیش‌فرض ۱) و `per_page` (پیش‌فرض ۴۰).
- فیلترهای اختیاری: `base_coin_symbol`، `quote_coin_symbol`، `search_keyword` و `only_margin_markets`.
- envelope: `success`, `status_code`, `error`, `data`; درون `data` فیلدهای `has_paginate`, `total_data`, `current_page`, `last_page`, `per_page`, `results[]`.
- هویت جفت: `results[].market_name` و نمادها در `base_coin.symbol` و `quote_coin.symbol`.
- نام‌ها: `base_coin.name` و `base_coin.fa_name`؛ برای quote نیز همین ساختار وجود دارد.
- نمونهٔ رسمی، `quote_coin.symbol=IRT` و `quote_coin.name=Toman` و `quote_coin.coin_type=1` را نشان می‌دهد؛ این مدرک رسمی برای همین فیلد quote است، نه مجوز تبدیل همهٔ IRTهای سایر providerها به تومان.
- وضعیت بازار در نمونه، به‌صورت `margin_order_status` و `bot_order_status` جداگانه ارائه شده است؛ این دو فیلد به‌تنهایی معادل مجوز Spot trading نیستند و باید سیاست فعال‌بودن Spot با provider روشن شود.

منبع: مستند رسمی https://docs.bit24.cash/، بخش «لیست بازارها» و «پارامترهای پاسخ(data)».

### اختلاف با کد فعلی PR #70
کد فعلی DigiArz از `https://pro.bit24.cash/api/v3/markets?page=1` بدون API key درخواست می‌فرستد و adapter فعلی ساختار متفاوتی را انتظار دارد:
- `data.results[]` یا `results[]`
- `base_coin_id`, `quote_coin_id`
- `base_coin_symbol`, `quote_coin_symbol`
- `base_coin_fa_name`, `is_active`

در مقابل، قرارداد رسمی v2 فیلدهای nested `base_coin` و `quote_coin` را تعریف می‌کند و برای فراخوانی token لازم دارد. endpoint نسخه v3 وب‌سایت با endpoint رسمی v2 یکی نیست؛ ابزار بازیابی وب نیز نتوانست پاسخ زنده endpoint v3 را باز کند. بنابراین:
- schema رسمی v2 را نباید به‌زور روی endpoint v3 اعمال کرد.
- adapter فعلی را نیز نباید «قرارداد رسمی تأییدشده» نامید.
- تا دریافت fixture قابل انتساب برای v3 یا تعیین مسیر مجاز/مناسب برای دسترسی رسمی، Bit24 از نظر live contract همچنان unresolved است.
- به‌کارگیری API key شخصی/مالک در تابع عمومی یا کد مخزن بدون طراحی محرمانه و مجوز روشن انجام نشود.

## Tabdeal — مسیر عمومی رسمی تأیید شد؛ schema زنده همچنان باز است
SDK رسمی Tabdeal در مخزن https://github.com/Tabdeal-Exchange/tabdeal-python، متد `exchange_info` را به‌عنوان endpoint عمومی بدون نیاز به احراز هویت معرفی می‌کند. در کد رسمی، `base_read_url` برابر `https://api1.tabdeal.org/r/api/v1/` و مسیر `exchangeInfo` است؛ بنابراین host/path فعلی PR با SDK رسمی سازگار است.

مستندات رسمی توسعه‌دهندگان Tabdeal در https://docs.tabdeal.org/ اکنون schema نمونهٔ کامل را نیز منتشر می‌کنند: پاسخ `exchangeInfo` یک آرایهٔ top-level است و هر ردیف شامل `symbol`، `tabdealSymbol`، `status`، `baseAsset`، `quoteAsset`، precisionها، `orderTypes`، `isSpotTradingAllowed` و `permissions` است. مستند رسمی صریحاً می‌گوید بدون پارامتر نماد، همهٔ بازارها برگردانده می‌شوند و احراز هویت `NONE` است.

بنابراین adapter فعلی DigiArz از نظر مسیر، envelope آرایه‌ای و فیلدهای لازم با قرارداد رسمی مستندشده منطبق است؛ شرط fail-closed آن (`status=TRADING` و `isSpotTradingAllowed=true`) نیز با هدف کشف Spot سازگار است. این مرحله را می‌توان «schema مستند رسمی تأیید شد» دانست؛ اما تعداد و محتوای پاسخ زنده در تاریخ اجرا هنوز independently snapshot نشده است، پس ادعای شمارش زنده بازارها نمی‌کنیم. تست‌های موفق CI قبلی تکرار نشدند.

مستند رسمی همچنین endpointهای عمومی depth و trades را معرفی می‌کند؛ این‌ها برای فاز بعدی feed بازار قابل استفاده‌اند، اما در این مرحله polling یا adapter قیمت/دفتر سفارش جدیدی اضافه نشده است.

منابع رسمی: https://docs.tabdeal.org/ (بخش «لیست بازارها» و «لیست سفارشات»)؛ https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/tabdeal/spot.py و https://github.com/Tabdeal-Exchange/tabdeal-python/blob/master/tabdeal/client.py

## Kifpool — صفحه‌بندی قبلی بازسازی/تکرار نشد
بازبینی کد موجود نشان می‌دهد helper با offset/limit، خطای HTTP/GraphQL/JSON، صفحه تکراری و overflow عددی fail-closed می‌کند. تست‌های قبلی ۴۵۰۰ دارایی در سه صفحه و مضرب دقیق ۴۰۰۰ را پوشش داده‌اند. در این مرحله هیچ تست موفقی دوباره اجرا نشد و هیچ تغییر در pagination اعمال نشد.

## وضعیت و گام بعد
- Bit24: دریافت fixture واقعی/قابل انتساب از endpoint v3 فعلی یا تصمیم مستند دربارهٔ دسترسی به API رسمی v2؛ بدون استفاده از API key شخصی در مسیر عمومی.
- Tabdeal: fixture واقعی/رسمی پاسخ `exchangeInfo` برای تثبیت envelope، وضعیت Spot و شمارش بازارها.
- Kifpool: پیاده‌سازی و تست صفحه‌بندی موجود است؛ نیازی به بازنویسی نیست.
- PR #70 باید Draft باقی بماند تا قراردادهای زنده و مسیر adapter-to-PostgREST-to-matcher با شواهد کافی تأیید شوند.

هیچ Merge، deploy، migration، db push، Production write، Edge Function invocation، sync زنده یا تغییر در cron/worker/موتور سفارش انجام نشده است.

## به‌روزرسانی پیاده‌سازی Bit24 در شاخه PR #70

پس از تطبیق مجدد مستند رسمی در ۳۰ نوامبر:
- آدرس Adapter از endpoint غیرمستند/حل‌نشده v3 به endpoint مستند رسمی `GET https://rest.bit24.cash/pro/capi/v2/markets` تغییر داده شد.
- درخواست فقط با هدر `X-BIT24-APIKEY` اجرا می‌شود. مقدار فقط از متغیر محیطی `BIT24_API_KEY` خوانده می‌شود؛ اگر خالی باشد، Adapter پیش از هر درخواست شبکه fail-closed می‌کند. هیچ secret در مخزن یا کد قرار نگرفته و هیچ secret جدیدی در Supabase تنظیم نشده است.
- Parser با schema مستند v2 کار می‌کند: `data.results[]`، `market_name`، `base_coin.symbol/fa_name` و `quote_coin.symbol`؛ صفحه‌بندی `page/per_page/current_page/last_page/total_data/has_paginate` نیز کنترل می‌شود.
- تست‌های جدید schema تو‌در‌تو، هویت base/quote، نام فارسی، هدر API key، صفحه‌بندی چندصفحه‌ای، نبود secret و پاسخ ناقص/تکراری را پوشش می‌دهند.
- مستند رسمی فقط `margin_order_status` و `bot_order_status` را در نمونهٔ پاسخ بازار نشان می‌دهد و این‌ها مجوز Spot نیستند. بنابراین Adapter هیچ‌یک را معادل Spot نمی‌گیرد؛ فقط یک فیلد صریح `is_spot_trading_allowed=true` (در صورت ارائهٔ واقعی از سوی provider) می‌تواند active را true کند. تا وقتی این فیلد در پاسخ مستند/زنده تأیید نشده، مشاهده‌ها inactive می‌مانند و وارد مسیر tradable نمی‌شوند.
- هنوز fixture واقعی API و اثبات رفتار زندهٔ Bit24 نداریم. اجرای live API نیازمند secret از قبل تأییدشده و تزریق امن آن در محیط تست/عملیاتی است؛ این مرحله secret نساخته یا تنظیم نکرده است.

این تغییر فقط روی شاخه feature و در وضعیت Draft انجام شده است. هیچ Migration، deploy، Production write، sync زنده، تغییر cron/worker یا موتور سفارش انجام نشده است.
