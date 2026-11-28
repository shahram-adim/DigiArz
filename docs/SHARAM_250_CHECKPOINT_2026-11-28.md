# شهرام ۲۵۰ — ممیزی تمام شاخه‌های GitHub برای SQLهای Migration مفقود
تاریخ: ۲۰۲۶-۱۱-۲۸

## مبنای بررسی زنده
- مخزن: `shahram-adim/DigiArz`
- PR #67، شاخه `plan/all-catalog-assets-tradable-2026-11-27`
- HEAD شروع: `8166cf8b0be692fb5fa2362da84d84d16353b609`
- PR باز، Draft و ادغام‌نشده؛ base=`main`.
- compare در شروع: 349 جلوتر، 8 عقب‌تر، diverged.
- CI و combined status برای HEAD شروع خالی بود.
- checkpoint 249 از raw GitHub خوانده و قابل بازخوانی تأیید شد.

## ممیزی جدید: همهٔ 80 شاخه
- endpoint شاخه‌های مخزن، 80 شاخه را برگرداند.
- درخت Git هر 80 شاخه با `recursive=1` بررسی شد؛ تمام پاسخ‌های این 80 درخت `truncated=false` بودند.
- مسیرهای `supabase/migrations/` برای 17 version زیر در هر درخت جست‌وجو شدند:
  - 20261113153808
  - 20261113154323
  - 20261113154736
  - 20261113154750
  - 20261113154844
  - 20261113154926
  - 20261115101709
  - 20261115102729
  - 20261115102927
  - 20261115103227
  - 20261115103507
  - 20261115105721
  - 20261115105956
  - 20261116201639
  - 20261121045434
  - 20261121045531
  - 20261121050216
- نتیجه: هیچ‌یک از 17 فایل با timestamp/version موردنظر در مسیر `supabase/migrations/` هیچ‌یک از 80 شاخه پیدا نشد.
- این بررسی پوشش درخت‌های تمام شاخه‌های فعلی همین repository را دارد؛ اما عدم وجود در forkهای خارجی، repositoryهای حذف‌شده، release assetهای قدیمی، backupهای بیرونی یا محتوای فایل‌های نامرتبط را اثبات نمی‌کند.
- این بررسی فقط filename/path matching بود؛ SQL مشابه در فایل دیگری به‌عنوان منبع معتبر تلقی نشده است.

## جمع‌بندی بازیابی
- 17 منبع SQL اعمال‌شده همچنان unresolved است.
- 20 اختلاف timestamp و 2 فایل local-only همچنان gateهای جداگانه‌اند.
- تاریخچهٔ مسیر migration در main تعداد 44 commit دارد و قدیمی‌ترین commit آن 2026-11-13 16:16:58 UTC است؛ 14 Migration اول قبل از آن زمان در inventory ثبت شده‌اند.
- بنابراین هیچ نسخهٔ معتبر از 17 فایل در درخت فعلی هیچ شاخهٔ مخزن پیدا نشد؛ مسیر بازیابی بعدی، backup/release/deployment artifact خارج از درخت شاخه‌های فعلی یا archive مالک است.
- فایل SQL از روی نام یا فایل مشابه ساخته نشد.

## گام بعدی دقیق
از مالک/محیط نسخه‌نگهداری، archive اصلی migrationها یا backup/deployment artifact مربوط به 2026-11-13 و 2026-11-21 درخواست شود. برای هر SQL باید provenance و checksum مستقل ثبت شود؛ سپس متن کامل با ledger و تعریف فعلی Production تطبیق و در PostgreSQL موقت rehearsal شود.

## ایمنی
فقط GitHub metadata و درخت‌های repository خوانده شدند. هیچ Supabase/Production connection/query، SQL execution، migration replay، db push، schema/function/ACL/RLS/trigger/cron/worker change، merge، deployment، APK/Pages publication، Actions settings change یا هزینه‌ای انجام نشد.
