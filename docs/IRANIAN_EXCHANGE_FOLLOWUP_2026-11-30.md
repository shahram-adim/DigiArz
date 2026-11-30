# تکمیل شواهد منابع صرافی — ۳۰ نوامبر ۲۰۲۶

## دامنه و ایمنی
این یادداشت فقط شواهد عمومی وب‌سایت‌ها و مستندات رسمی قابل دسترس را ثبت می‌کند. هیچ API خصوصی یا endpoint حدسی فراخوانی نشده است. هیچ کد اجرایی، parser، adapter، registry، fixture عملیاتی، Supabase/Production، migration، deploy، sync، cron/worker یا موتور سفارش تغییر نکرده است.

## Sarrafex — قرارداد بازار عمومی دقیق‌تر شد
منبع رسمی: https://apidocs.sarrafex.com/Exchange/MarketConfig/

- مسیر مستند: `GET Exchanger/query/market`.
- مستند صریحاً می‌گوید توکن لازم نیست و محدودیت ۶۰ درخواست در ثانیه است.
- envelope پاسخ `value[]` است.
- نمونه رسمی ADA/USDT: `symbol=ADAUSDT`, `counterAssetId=ADA`, `baseAssetId=USDT`؛ بنابراین نگاشت فعلی DigiArz به base=ADA و quote=USDT با نمونه رسمی سازگار است.
- schema هر دو فیلد boolean مستقل `canBuy` و `canSell` را دارد؛ بنابراین شرط فعلی adapter که هر دو باید literal true باشند، محافظه‌کارانه است و از یک‌طرفه‌بودن بازار جلوگیری می‌کند.
- مستندات توضیح فارسی فیلد `canSell` را در جدول به‌صورت «قابلیت خرید» تکرار کرده، اما خود نام فیلد و وجود جداگانه `canBuy` نشان می‌دهد جهت معنایی باید از پشتیبانی/نمونه واقعی بیشتر تأیید شود. شرط هر دو true فعلاً به این ابهام وابسته نیست.
- سند رسمی در همین صفحه، اطلاعات بازار، قیمت آخر، timestamp، انواع سفارش و داده‌های مارجین/تبدیل را هم نشان می‌دهد.
- نتیجه: قرارداد endpoint و هویت جفت از مستند رسمی تأیید است؛ تفسیر دقیق دو پرچم خرید/فروش نیازمند تأیید بیشتر است. هیچ تغییر adapter انجام نشد.

## Sarmayex — وجود بازار حرفه‌ای Spot تأیید شد، API هنوز نه
منابع رسمی:
- https://sarmayex.com/currencies
- https://market.sarmayex.com/trade/USDT_IRT

- وب‌سایت رسمی صفحه مستقل «بازار حرفه‌ای» دارد.
- صفحه عمومی بازار نمونه جفت USDT/IRT را با فرم‌های خرید/فروش، سفارش Limit و Market، موجودی‌های IRT/USDT و جدول قیمت/مقدار نمایش می‌دهد.
- صفحه رسمی ارزها نیز صدها دارایی و قیمت‌های تومانی را فهرست می‌کند.
- این شواهد وجود بازار معاملاتی حرفه‌ای و یک جفت Spot قابل مشاهده را پشتیبانی می‌کنند؛ اما به‌تنهایی قرارداد API عمومی، مجوز feed بدون احراز هویت، pagination، schema یا پرچم فعال‌بودن تمام جفت‌ها را ثابت نمی‌کنند.
- نتیجه: Sarmayex را نباید صرفاً OTC تلقی کرد؛ ولی تا دریافت API/feed رسمی read-only و قرارداد قابل اتکا، هیچ endpoint یا adapter به کد اضافه نمی‌شود.

## Excoino — وجود بازار معاملاتی و OTC تأیید شد، API نامشخص
منابع رسمی:
- https://www.excoino.com/
- https://www.excoino.com/overview-market
- https://excoino.com/market/

- صفحه رسمی اصلی، بازارهای معاملاتی را با دسته‌های Spot و پیشرفته و نیز بخش OTC معرفی می‌کند.
- صفحه رسمی Overview Market فهرست جفت‌ها، قیمت آخر، تغییر روزانه و رتبه رشد/افت را نمایش می‌دهد.
- شرایط رسمی Excoino Market به حساب کاربری و مقررات معامله اشاره دارد؛ بنابراین صفحه بازار را نباید صرفاً یک شاخص قیمت ثالث تلقی کرد.
- با این حال، در منابع رسمی بررسی‌شده قرارداد API عمومی پایدار، مسیر read-only، schema و status دقیق بازارها تأیید نشد.
- نتیجه: Excoino یک candidate واقعی بازار Spot/پیشرفته است، اما برای ingestion هنوز به API/feed رسمی و مستند نیاز دارد. هیچ endpoint حدسی یا scraper شکننده‌ای اضافه نشد.

## Nipoto — وضعیت مستندات API حل‌نشده
منبع رسمی معرفی‌شده از وب‌سایت: https://docs.nipoto.com/apidocs/

- وب‌سایت Nipoto به مستندات API نسخه‌دار ارجاع می‌دهد، اما محتوای endpointها و قرارداد بازار از دسترسی فعلی قابل بازیابی/تأیید نبود.
- صفحه بازار و نمایش قیمت به‌تنهایی وجود order book یا معامله‌پذیری در خود Nipoto را ثابت نمی‌کند؛ نقش فرامارکت باید از مستند رسمی مشخص شود.
- نتیجه: هیچ endpoint یا adapter حدسی اضافه نمی‌شود. نیاز به دریافت متن کامل مستندات یا پاسخ کتبی تیم فنی باقی است.

## اقدام بعدی
1. از Sarrafex درباره معنای دقیق `canBuy` و `canSell` و جهت base/counter تأیید کتبی گرفته شود؛ تا آن زمان adapter فقط وقتی هر دو true باشند بازار را active می‌داند.
2. از Sarmayex و Excoino endpoint عمومی read-only، مجوز استفاده، schema، pagination و status واقعی Spot درخواست شود.
3. از Nipoto نسخه کامل OpenAPI/Swagger یا نمونه پاسخ مستند دریافت شود.
4. هیچ provider جدیدی صرفاً به‌دلیل نمایش قیمت یا صفحه بازار وارد ingestion نشود.

## تفکیک تکمیلی محصولات بازار Excoino — بازبینی وب رسمی

بازخوانی تازهٔ صفحات رسمی Excoino نشان می‌دهد باید بین «بازارهای Spot/Advanced» و محصول «Excoino Market» تفکیک دقیق‌تری انجام شود:

- صفحهٔ رسمی اصلی Excoino، بخش Trading Markets را با دسته‌های Spot و Advanced و جفت‌های نمونهٔ IRR/USDT/BTC/ETH معرفی می‌کند و ستون‌های Last Price، Daily Change، High، Low و Trading Volume را نمایش می‌دهد. این شواهد وجود یک بخش بازار معاملاتی/دادهٔ بازار را تقویت می‌کند؛ اما endpoint، قرارداد REST/WebSocket، وضعیت هر جفت و مجوز دسترسی read-only را ثابت نمی‌کند.
- صفحهٔ رسمی Overview Market نیز جدول جفت، آخرین قیمت و تغییر روزانه را منتشر می‌کند؛ این داده برای discovery و مقایسهٔ عمومی مفید است، نه به‌تنهایی اثبات order book یا قابلیت معاملهٔ مستقل هر جفت.
- در مقابل، شرایط رسمی Excoino تصریح می‌کند قیمت‌های «Excoino Market» توسط کاربران ثبت و مدیریت می‌شوند و خود پلتفرم در تعیین آن‌ها نقشی ندارد. بنابراین این محصول P2P/user-posted را نباید با feed بازار Spot/Advanced یکی گرفت.
- FAQ رسمی Excoino برای Excoino Market از سفارش Market، Limit، TP/SL، OCO و Demo Market نام می‌برد؛ این هم مشخصات همان محصول بازار کاربران است و قرارداد فنی feed عمومی را فراهم نمی‌کند.

نتیجهٔ اصلاح‌شده: Excoino را نباید به‌طور کلی فقط یک P2P marketplace دانست؛ وب‌سایت رسمی آن Spot/Advanced markets را نیز معرفی می‌کند. بااین‌حال، تا دریافت قرارداد API/feed رسمی و نمونهٔ پاسخ قابل انتساب، adapter یا endpoint حدسی اضافه نمی‌شود. اگر دادهٔ صفحهٔ Overview در آینده استخراج شود، باید با برچسب منبع قیمت/نوع بازار و بدون ادعای order-book verification نگهداری شود.

منابع رسمی:
- https://www.excoino.com/ (بخش Trading Markets و Spot/Advanced)
- https://www.excoino.com/overview-market
- https://www.excoino.com/terms-of-conditions (بند 6-13 درباره قیمت‌های Excoino Market)
- https://www.excoino.com/faq (سؤالات Excoino Market و Demo Market)
## بررسی تکمیلی رسمی Sarmayex و Nipoto و اصلاح طبقه‌بندی Excoino — ۳۰ نوامبر ۲۰۲۶

### Sarmayex
- وب‌سایت رسمی Sarmayex لینک مستقیم به بازار حرفه‌ای در https://market.sarmayex.com/trade/USDT_IRT می‌دهد و بازار حرفه‌ای را P2P معرفی می‌کند.
- صفحهٔ عمومی بازار، جفت USDT/IRT، فیلدهای قیمت/بیشینه/کمینه/حجم، دفتر سفارش با ستون قیمت و مقدار، و انتخاب Market/Limit را در UI نشان می‌دهد.
- صفحهٔ اصلی رسمی نیز وجود بازار حرفه‌ای و معاملهٔ جفت‌ارز با تومان و تتر را تصریح می‌کند.
- این شواهد وجود محصول Spot/P2P و صفحهٔ بازار را تأیید می‌کند؛ اما endpoint عمومی مستند، قرارداد JSON، WebSocket، schema دفتر سفارش و اجازهٔ استفادهٔ ماشینی از داده‌ها هنوز از اسناد قابل‌دسترسی تأیید نشده‌اند. بنابراین هیچ endpoint استخراج‌شده از حدس، هیچ adapter و هیچ provider contract به کد اضافه نمی‌شود.
- برای ادامه، باید از پشتیبانی Sarmayex مستندات read-only رسمی شامل REST/WebSocket، endpoint فهرست نمادها، ticker/orderbook، نرخ محدودیت، pagination و مجوز استفاده دریافت شود.

### Nipoto
- صفحهٔ رسمی مستندات فنی در https://docs.nipoto.com/apidocs/ در دسترس است و نسخهٔ نمایش‌داده‌شده 1.0.3 با تاریخ آخرین به‌روزرسانی 18 May 2025 است.
- محتوای API reference در نمای قابل‌بازیابی این بررسی فقط shell جست‌وجو و گزینهٔ دانلود را نمایش می‌دهد؛ متن endpointها، schema و نمونهٔ پاسخ‌ها از این مسیر قابل استخراج/تأیید نبود.
- در نتیجه، وجود مستندات رسمی تأیید می‌شود، اما وجود endpoint بازار عمومی read-only یا قرارداد فنی آن هنوز تأیید نشده است. هیچ route یا adapter حدسی اضافه نمی‌شود.
- اقدام بعدی: دریافت فایل دانلودی کامل OpenAPI/Swagger یا نمونهٔ رسمی GET برای فهرست بازارها، ticker و orderbook؛ همراه با مجوز استفاده و جزئیات auth/rate-limit.

### اصلاح دقیق طبقه‌بندی Excoino
- صفحهٔ رسمی overview-market داده‌های Market Overview و قیمت/تغییر روزانه را نمایش می‌دهد و در منوی رسمی، Spot (Market) P2P Trading و Demo Spot P2P جداگانه فهرست شده‌اند.
- شرایط رسمی محصول Excoino Market تصریح می‌کند قیمت‌های آن بازار توسط کاربران ثبت و مدیریت می‌شوند؛ این محصول را نباید به‌عنوان feed قیمت صرافی یا orderbook مرکزی در نظر گرفت.
- بنابراین گزارهٔ قبلی دربارهٔ وجود Spot/Advanced feed اختصاصی از صفحهٔ اصلی به‌عنوان قرارداد فنی API قابل استناد نیست. آنچه فعلاً مستند است: وجود صفحات عمومی Market Overview و محصول Spot/Market P2P؛ نه API عمومی تأییدشده، نه orderbook feed قابل استفادهٔ ماشینی.
- هیچ endpoint یا adapter جدیدی برای Excoino اضافه نمی‌شود تا قرارداد رسمی/نمونهٔ پاسخ و مجوز استفاده دریافت شود.

منابع رسمی بررسی‌شده:
- Sarmayex: https://sarmayex.com/ و https://market.sarmayex.com/trade/USDT_IRT
- Nipoto: https://docs.nipoto.com/apidocs/
- Excoino: https://www.excoino.com/overview-market ، https://www.excoino.com/market/exchange ، https://www.excoino.com/market/