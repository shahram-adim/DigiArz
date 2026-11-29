# شهرام ۲۵۲ — ممیزی پوشش صرافی‌های ایرانی برای قابل‌معامله‌شدن ارزها
**تاریخ: ۲۰۲۶-۱۱-۲۹**

## Done
- وضعیت واقعی PR #67 و PR #69 و HEAD شاخه #67 پیش از اقدام بررسی شد.
- کد `supabase/functions/sync-iran-exchange-assets/index.ts` خوانده شد: ۱۳ منبع در مرحله دریافت پیکربندی شده‌اند.
- دو snapshot SQL واقعی موجود در شاخه بررسی شد: `process_iran_exchange_asset_sync()` و `process_bit24_exchange_sync()`.
- ماتریس پوشش ۱۳ منبع و شکاف‌های پردازش در `docs/IRANIAN_EXCHANGE_TRADABLE_COVERAGE_AUDIT_2026-11-29.md` ثبت شد.
- سند ممیزی به‌صورت commit مستقل در شاخه Draft ثبت شد: `c5135be84877798af77ca65c5703197d325a380f`.

## Result
- ۱۳ منبع در Edge Function فهرست‌اند.
- از روی snapshotهای پردازش SQL، ۸ منبع مسیر processor دارند.
- ۵ منبع Bitpin، Ramzinex، Balinex، OK-EX و Tetherland هنوز processor متناظر قابل مشاهده ندارند.
- پردازش فعلی برای همه منابع قرارداد parser اختصاصی و fixture کامل ندارد؛ تطبیق نام/ticker برای اثبات هویت کافی نیست.
- مسیر فعال‌سازی موجود هنوز شروط curated listing، حجم دلاری و rank دارد که باید در provisioning مخصوص دارایی‌های تأییدشدهٔ صرافی‌های ایرانی بازطراحی شوند.
- مدل جفت‌های فعلی USDT-based است؛ برای بازارهای IRT/IRR باید مسیر تبدیل با FX تازه و قابل ردیابی تعریف شود.

## Remaining
1. تأیید API payload واقعی و parser اختصاصی برای پنج منبع فاقد processor.
2. تست fixture برای هر ۱۳ منبع، شامل inactive/delisted، pagination، quote و duplicate market.
3. تطبیق canonical بر اساس شناسه بیرونی و شواهد نام/بازار؛ نه ticker تنها.
4. طراحی admission اتمیک برای asset/pair/price coverage و حذف محدودیت‌های محصولی ناسازگار، بدون حذف کنترل امنیت/قیمت.
5. اتصال canonical pair_id/asset_id به تمام موتورهای Market/Limit/TP-SL/Stop-Limit/OCO و UI/portfolio.
6. گزارش عددی observed/matched/ambiguous/admitted/tradable به تفکیک صرافی.

## Next
- مرحله بعدی، ساخت adapter و fixtureهای پنج منبع جاافتاده در محیط تست و افزودن regression gate برای اینکه هیچ منبعی فقط در Edge Function تعریف شده ولی در SQL processor رها نشده باشد.
- سپس همه ۱۳ منبع از discovery تا canonical admission و قیمت pair-keyed در PostgreSQL 17 disposable end-to-end تست شوند.

## Safety
- این نوبت فقط GitHub source audit و مستندسازی بود؛ API زنده یا SQL function اجرا نشد.
- هیچ Production/Supabase write، migration، db push، pair/price/order/reservation/wallet change، Cron/worker/Edge Function deployment، merge، deploy، APK/Pages release یا هزینه‌ای انجام نشد.
- PR #67 همچنان Draft و ادغام‌نشده است؛ هیچ release gate دور زده نشد.
