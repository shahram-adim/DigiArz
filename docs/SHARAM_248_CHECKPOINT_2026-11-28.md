# شهرام ۲۴۸ — وضعیت CI و بازیابی منبع Migration
تاریخ: ۲۰۲۶-۱۱-۲۸

## مبنای بررسی
- مخزن: `shahram-adim/DigiArz`
- PR: #67 — `[Draft] Make every DigiArz catalog asset demo-tradable`
- شاخه: `plan/all-catalog-assets-tradable-2026-11-27`
- آخرین HEAD هنگام بررسی: `087147ca0a43deea785570cd89eb6114a85ac514`
- PR باز، Draft و ادغام‌نشده است؛ base برابر `main`.
- مقایسه زنده: 347 commit جلوتر و 8 commit عقب‌تر؛ وضعیت diverged.
- اجرای workflow و combined status برای HEAD فعلی خالی است.

## یافته جدید درباره CI
- فهرست workflow runs مخزن نشان داد آخرین اجرای قابل مشاهده PR #67 در این بررسی، run شماره `46052800147` (run number `2414`) است.
- این اجرا در 2026-11-27 ساعت 18:53:50 UTC روی SHA قدیمی‌تر `8f7925ced4c18716ee07e11890fd9572c4fcacf4` انجام شده و با conclusion=success خاتمه یافته است.
- 30 step گزارش‌شده در job `exact-decimal` موفق بوده‌اند؛ از جمله تست‌های Market/Limit، conditional/Stop-Limit، scheduler و schema fingerprint.
- این موفقیت فقط برای همان SHA است و به HEAD فعلی `087147c` قابل تعمیم نیست.
- برای runهای منتخب `46052800147`, `46052212399`, و `46037695694` هیچ workflow artifact منتشر نشده است.
- فهرست releaseهای قابل مشاهده در صفحه اول شامل APKهای debug است؛ هیچ مدرکی از بسته SQL یا artifact حاوی migrationهای مفقود در این فهرست دیده نشد. این بررسی، اثبات نبودن هر نوع artifact در تمام تاریخچه نیست.

## وضعیت بازیابی migration
- مانع قبلی بدون تغییر باقی است: 17 منبع Migration اعمال‌شده اما فاقد فایل SQL محلی، 20 اختلاف timestamp در نام فایل‌ها، و 2 فایل local-only.
- هیچ SQL مفقودی از روی نام، timestamp، migrationهای مشابه یا snapshot تابع بازسازی نشده است.
- فایل‌های قدیمی local-only که ممکن است نسخه محدودیت‌دار `refresh_market_prices()` را جایگزین کنند، همچنان نباید replay شوند.

## نتیجه و گام بعد
1. برای HEAD فعلی باید اجرای CI جدید روی همان SHA ثبت شود؛ اجرای موفق قدیمی‌تر جایگزین آن نیست.
2. برای بستن recovery gate، منبع اصلی migrationها باید از artifact/backup/repository history معتبر همراه checksum و provenance به دست آید.
3. اگر artifact در دسترس نباشد، ورودی لازم از مالک: dump/backup یا bundle اصلی migrationهای اعمال‌شده، به‌همراه checksum یا مرجع نسخه.
4. پس از دریافت منبع، تطبیق کامل SQL، checksum، وابستگی‌ها و rehearsal روی PostgreSQL موقت انجام می‌شود.

## محدودیت ایمنی
هیچ Production DB، Supabase، Migration، `db push`، Cron، Worker، Edge Function، RLS/Grant، deployment، APK/Pages، تنظیم Actions یا هزینه‌ای تغییر نکرده است. PR همچنان Draft و بدون Merge باقی مانده است.
