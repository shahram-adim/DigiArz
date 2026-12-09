# Provider-specific API inquiry drafts — DigiArz (2026-12-09)

Status: DRAFT ONLY — not sent. These messages are prepared for manual submission through each provider's published official contact route. They request read-only public market data only.

## 1) کیف پول من (Kifpool)

**Subject:** درخواست ارجاع به تیم فنی API برای مستندات عمومی Order Book

سلام،

ما در حال ارزیابی اتصال صرفاً خواندنی داده‌های عمومی بازار کیف پول من به DigiArz هستیم؛ DigiArz یک شبیه‌ساز معاملات آزمایشی است و در این مرحله هیچ سفارش واقعی، برداشت، واریز یا دسترسی معاملاتی درخواست نمی‌کند.

لطفاً این درخواست را به مسئول فنی API/Market Data ارجاع دهید و مستندات رسمی و به‌روز موارد زیر را ارسال فرمایید:

1. آدرس و روش دقیق REST برای دریافت snapshot دفتر سفارش هر بازار.
2. آدرس WebSocket و پیام subscription رسمی برای دریافت تغییرات دفتر سفارش.
3. ساختار کامل پاسخ bids/asks، شناسه بازار، واحد قیمت و مقدار، دقت اعشار و محدودیت عمق.
4. روش صحیح همگام‌سازی snapshot با پیام‌های WebSocket؛ مشخص بودن snapshot/delta و رفتار هنگام قطع اتصال.
5. فیلد sequence/update ID، تضمین پیوستگی، تشخیص gap، replay و reset.
6. timestamp سمت صرافی و معنای دقیق آن.
7. محدودیت نرخ درخواست و تعداد اتصال، نیاز یا عدم نیاز به API key و سیاست backoff.
8. endpoint رسمی فهرست بازارها و وضعیت قابل‌معامله بودن هر بازار.
9. مجوز کتبی جمع‌آوری خودکار فقط‌خواندنی و نمایش/بازنشر داده‌های عمومی در DigiArz و الزامات attribution.
10. نمونه sanitized از snapshot و حداقل دو پیام متوالی stream.

لطفاً لینک مستندات canonical، تاریخ آخرین به‌روزرسانی و شماره پیگیری درخواست را اعلام کنید. هیچ کلید یا مجوز معاملاتی لازم نیست.

با سپاس  
تیم DigiArz

**مسیر رسمی ارسال:** https://kifpool.me/support  
**مستندات API:** https://api.kifpool.app/reference

---

## 2) بیت ۲۴ (Bit24)

**Subject:** درخواست مستندات رسمی API عمومی بازار و Order Book برای اتصال Read-only

سلام،

تیم DigiArz در حال بررسی اتصال داده‌های عمومی بازار بیت ۲۴ به یک محیط شبیه‌ساز معاملات آزمایشی است. نیاز ما فقط دریافت و نمایش داده بازار به‌صورت read-only است؛ هیچ دسترسی ثبت/لغو سفارش یا عملیات مالی درخواست نمی‌شود.

خواهشمندیم درخواست را به تیم فنی API/Market Data ارجاع دهید و موارد زیر را به‌صورت رسمی تأیید کنید:

1. REST endpoint عمومی snapshot دفتر سفارش، شامل method، URL و پارامترها.
2. WebSocket endpoint و subscription message رسمی برای depth.
3. schema دقیق snapshot و updateها، ترتیب bids/asks، واحدها و precision.
4. نحوه همگام‌سازی snapshot و stream و تشخیص از دست رفتن پیام‌ها.
5. sequence/update ID و تضمین monotonicity/continuity، replay و reconnect.
6. timestamp رویداد سمت صرافی و دقت آن.
7. نرخ مجاز درخواست‌ها، محدودیت اتصال و نیاز یا عدم نیاز به API key.
8. endpoint فهرست بازارها، وضعیت trading و فیلترهای هر نماد.
9. اجازه کتبی برای دریافت خودکار read-only و نمایش/بازنشر داده عمومی در DigiArz، همراه با شرایط attribution.
10. نمونه sanitized از پاسخ snapshot و چند update متوالی.

لطفاً لینک مستندات رسمی، تاریخ آخرین به‌روزرسانی، محدودیت‌های استفاده و شماره پیگیری را ارسال فرمایید. در این مرحله ایجاد API key یا اعطای مجوز حساب لازم نیست.

با احترام  
تیم DigiArz

**مسیر رسمی ارسال:** Support@bit24.cash  
**مرکز راهنما:** https://bit24.cash/faq/  
**مدیریت API (صرفاً جهت اطلاع؛ فعلاً حساب/کلید ایجاد نشود):** https://bit24.cash/dashboard/api-management/

---

## 3) تبدیل (Tabdeal)

**Subject:** درخواست تأیید فنی REST/WebSocket Order Book و مجوز نمایش داده عمومی

سلام،

ما در DigiArz در حال ارزیابی استفاده از داده‌های عمومی بازار تبدیل برای نمایش قیمت و دفتر سفارش در یک شبیه‌ساز معاملات کاملاً آزمایشی هستیم. اتصال موردنظر فقط read-only است و هیچ سفارش واقعی یا دسترسی معاملاتی لازم ندارد.

با توجه به وجود SDK رسمی، لطفاً مستندات canonical و تأیید مستقیم تیم فنی را درباره موارد زیر ارائه فرمایید:

1. REST endpoint رسمی depth snapshot و پارامترهای مجاز.
2. WebSocket endpoint و subscription رسمی depth.
3. schema پاسخ‌ها و معنای دقیق bids/asks، units، precision و depth limits.
4. آیا stream شامل snapshot کامل است یا delta؟ روش رسمی همگام‌سازی اولیه و ادامه stream چیست؟
5. sequence/update ID، تضمین پیوستگی، gap detection، replay و reconnect.
6. timestamp رویداد و timezone/precision آن.
7. rate limits، connection limits، نیاز یا عدم نیاز به API key و backoff policy.
8. endpoint رسمی exchange info و فیلدهای trading status، tick size، quantity step و minimums.
9. مجوز کتبی دریافت خودکار و نمایش/بازنشر داده عمومی در DigiArz و الزامات ذکر منبع.
10. نمونه sanitized از snapshot و حداقل دو update متوالی.

لطفاً مستندات دقیق، تاریخ آخرین تغییر، محدودیت‌های مجاز استفاده و یک مسیر تماس فنی برای تغییرات schema را اعلام کنید. دسترسی order placement یا کلید معاملاتی درخواست نمی‌شود.

با سپاس  
تیم DigiArz

**مسیر رسمی ارسال:** info@tabdeal.org یا https://tabdeal.org/contact-us  
**SDK رسمی:** https://github.com/Tabdeal-Exchange/tabdeal-python

---

## پیگیری و ثبت پاسخ

- پس از ارسال واقعی، تاریخ، کانال، شماره تیکت و نسخه پیام ثبت شود.
- در صورت نبود acknowledgement پس از ۳ روز کاری، یک پیگیری در همان thread ارسال شود.
- در صورت نبود پاسخ فنی پس از ۵ روز کاری دیگر، یک‌بار از کانال رسمی دیگر escalation شود.
- تا دریافت مستندات معتبر و مجوز کتبی داده، وضعیت هر provider برابر **HOLD** باقی می‌ماند.
- هیچ API زنده، credential، cron، worker، Production، pair activation یا order execution با این پیش‌نویس‌ها فعال نمی‌شود.

**یادآوری:** این فایل فقط متن آماده ارسال است؛ هیچ پیامی ارسال نشده است.
