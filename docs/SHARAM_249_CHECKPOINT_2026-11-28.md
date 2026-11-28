# شهرام ۲۴۹ — ممیزی تاریخچهٔ Git برای Migrationهای مفقود
تاریخ: ۲۰۲۶-۱۱-۲۸

## وضعیت شروع و پایان
- PR #67 در `shahram-adim/DigiArz` باز، Draft و ادغام‌نشده باقی ماند.
- شاخه: `plan/all-catalog-assets-tradable-2026-11-27`.
- HEAD نهایی: `164515dc0ac4d911fe755069dd79c85cc9115e76`.
- مقایسه با `main`: 348 جلوتر، 8 عقب‌تر، diverged.
- برای HEAD فعلی هیچ اجرای PR workflow و هیچ combined status ثبت نشده است.

## ممیزی جدید Git history
- تاریخچهٔ GitHub برای مسیر `supabase/migrations` در شاخهٔ پیش‌فرض `main` برگشت 44 commit مرتبط داد.
- قدیمی‌ترین commit مسیر در این فهرست:
  - SHA: `71e162128844551b2a801a1df15c6215a8688040`
  - تاریخ: 2026-11-13 16:16:58 UTC
  - پیام: `Track active-account enforcement database migration`
- 14 مورد نخست فهرست Migrationهای فاقد SQL، بین 2026-11-13 15:38 و 15:49 UTC هستند؛ یعنی پیش از قدیمی‌ترین commit ثبت‌شده برای مسیر migration در تاریخچهٔ فعلی `main`.
- 3 مورد افزوده‌شدهٔ بعدی مربوط به 2026-11-21 هستند و در inventory تاریخچهٔ مسیر فعلی فایل متناظر ندارند.
- این مشاهده توضیح می‌دهد چرا جست‌وجوی history مسیر فعلی آن فایل‌ها را برنگردانده است؛ اما نبودن آن‌ها در همهٔ refها، forkها، backupها یا artifacts را ثابت نمی‌کند.
- GitHub code search برای پنج نام منتخب فقط ارجاع‌های موجود در `supabase/MIGRATION_RECONCILIATION.md` و `IMPLEMENTATION_STATUS.md` را پیدا کرد؛ هیچ بدنهٔ SQL بازیابی نشد. این جست‌وجو به index شاخهٔ پیش‌فرض محدود است.
- سابقهٔ مسیر 44 commit شامل برخی اصلاح نام/timestamp و حذف فایل تکراری است؛ بنابراین صرفاً حضور فایل در یک commit تاریخی نیز بدون مقایسهٔ blob/checksum، اثبات برابر بودن آن با SQL اعمال‌شده نیست.

## نتیجهٔ بازیابی
- شمار مانع‌ها بدون تغییر: 17 منبع Migration اعمال‌شده فاقد SQL محلی، 20 اختلاف timestamp، 2 فایل local-only.
- منبع اصلی 14 مورد اول به احتمال زیاد باید از artifact/backup/نسخهٔ اولیهٔ خارج از تاریخچهٔ فعلی مسیر دریافت شود؛ اما این یک مسیر بازیابی محتمل است، نه اثبات محل وجود فایل.
- سه مورد 2026-11-21 نیز به artifact یا backup معتبر همان deployment نیاز دارند.
- هیچ SQL بازسازی، حدس، rename، migration ledger edit یا replay انجام نشد.

## ورودی لازم برای عبور از gate
یکی از این منابع باید از مالک/محیط نگهداری نسخه دریافت شود:
1. bundle یا archive اصلی `supabase/migrations` مربوط به deploymentهای 2026-11-13 و 2026-11-21؛
2. backup/release artifact حاوی فایل‌های SQL اصلی؛
3. نسخهٔ کنترل‌شدهٔ repository/commit/tag/fork که blobهای اصلی را نگه داشته باشد.

برای هر فایل باید provenance، timestamp نسخه، checksum و تطبیق با ledger و تعریف فعلی Production ثبت شود؛ سپس کل مجموعه در PostgreSQL موقت rehearsal شود.

## ایمنی
هیچ اتصال یا query به Supabase/Production انجام نشد. هیچ database, schema, migration, db push, cron, worker, edge function, RLS/grant, Actions setting, merge, deployment, APK/Pages publication یا هزینه‌ای تغییر نکرد.
