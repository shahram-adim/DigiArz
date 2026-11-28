# شهرام ۲۵۱ — ممیزی Release assets برای بازیابی Migrationهای مفقود
تاریخ: ۲۰۲۶-۱۱-۲۸

## وضعیت زنده پیش از ثبت
- مخزن: `shahram-adim/DigiArz`
- PR #67 باز، Draft و ادغام‌نشده؛ شاخه `plan/all-catalog-assets-tradable-2026-11-27`.
- HEAD: `0b400d1a0606821a38d18be106761fb5ca788af3`.
- compare با main: 350 ahead / 8 behind / diverged.
- برای HEAD جاری هیچ PR workflow run و هیچ combined status برنگشت.
- checkpoint شهرام ۲۵۰ از raw GitHub خوانده شد.

## بررسی Releaseها
- endpoint رسمی Releaseها با `per_page=100`، تعداد 50 Release برگرداند.
- تمام 50 Release بررسی شدند؛ مجموعاً 50 asset.
- هر 50 asset نام `app-debug.apk` داشتند.
- هیچ asset غیر APK (از جمله SQL، ZIP، TAR، dump یا bundle مهاجرت) در این 50 Release مشاهده نشد.
- Releaseهای قابل مشاهده debug APKهای Android هستند؛ متن Releaseها commit مربوط به build را معرفی می‌کند.
- این نتیجه فقط 50 Release برگشتی از endpoint را پوشش می‌دهد و نبود هرگونه artifact در Actions، backup یا سیستم‌های بیرونی را ثابت نمی‌کند.

## نتیجهٔ بازیابی
- Release assets بررسی‌شده منبعی برای 17 SQL migration مفقود فراهم نکردند.
- نتیجهٔ ممیزی 80 شاخهٔ شهرام 250 همچنان برقرار است: هیچ‌یک از 17 filename/version در مسیر `supabase/migrations/` هیچ شاخهٔ فعلی مخزن یافت نشد.
- وضعیت موانع: 17 SQL source unresolved، 20 timestamp mismatch، 2 local-only migrations.
- SQL از روی نام، توضیحات، schema فعلی یا migration مشابه بازسازی نشده است.

## گام بعدی
- منبع قابل اتکای باقی‌مانده، آرشیو اصلی migrationها، backup/deployment bundle یا محیط نسخه‌نگهداری مالک در زمان اجرای migrationهاست.
- برای هر فایل باید منشأ، timestamp/version، checksum و متن کامل ثبت شود؛ سپس تطبیق با ledger و تعریف فعلی Production و rehearsal در PostgreSQL موقت انجام شود.
- فهرست Releaseهای فعلی فقط APK است؛ بنابراین جست‌وجوی بعدی باید به آرشیو/backup خارج از Releaseها معطوف شود، نه تکرار همین endpoint.

## ایمنی
فقط GitHub PR/commit/status و metadata مربوط به Releaseها خوانده شد. هیچ artifact یا APK منتشر/دانلود نشد. هیچ Supabase/Production connection/query، SQL execution، migration replay، db push، schema/function/ACL/RLS/trigger/cron/worker change، merge، deployment، Actions settings change یا هزینه‌ای انجام نشد.
