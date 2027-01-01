# DigiArz — وضعیت اجرای پروژه
آخرین به‌روزرسانی: 2027-01-01
شاخه: `main`
مخزن: https://github.com/shahram-adim/DigiArz

## مرحله انجام‌شده: زیرساخت اولیه PWA
- [x] افزودن manifest وب‌اپ فارسی و RTL
- [x] افزودن نشان‌های SVG در اندازه‌های 192 و 512
- [x] افزودن ثبت Service Worker با شرط HTTPS یا localhost
- [x] ذخیره پوسته HTML و فایل‌های نصب در Cache Storage
- [x] راهبرد شبکه‌اول برای درخواست‌های ناوبری و fallback به پوسته ذخیره‌شده
- [x] عدم رهگیری درخواست‌های خارجی Supabase و APIهای بازار توسط Service Worker
- [x] حفظ فایل‌های قبلی و نسخه‌های پشتیبان
- [x] بازخوانی فایل‌های ثبت‌شده از GitHub و تأیید وجود تغییرات

## فایل‌های اضافه/تغییریافته
- `index.html` — manifest، متاتگ‌های موبایل و ثبت Service Worker
- `manifest.webmanifest` — مشخصات نصب و آیکون‌ها
- `sw.js` — پوسته آفلاین
- `icon.svg`، `icon-192.svg`، `icon-512.svg` — نشان برنامه

## محدودیت‌های تأییدنشده
- نصب‌پذیری نهایی وابسته به میزبانی HTTPS و پشتیبانی مرورگر است.
- اجرای واقعی روی Android، Lighthouse و سناریوی قطع اینترنت هنوز تست نشده است.
- آفلاین بودن فقط پوسته برنامه را پوشش می‌دهد؛ قیمت زنده، ورود، دیتابیس و معاملات به اینترنت نیاز دارند.
- وجود آیکون SVG به‌تنهایی تضمین سازگاری همه نصب‌کننده‌ها یا بسته‌بندی APK نیست؛ در مرحله بسته‌بندی ممکن است PNG لازم شود.

## موانع مهم بعدی
1. اتصال مستقیم Supabase اکنون برقرار است؛ تعریف کامل `public.new_user_setup()` در 2026-11-13 بررسی شد و تا پایان طراحی تغییرات ثبت‌نام/کیف پول، دست‌نخورده می‌ماند.
2. منطق معاملات فرانت‌اند در `index.html`، قیمت را از جدول می‌خواند و به RPC ارسال می‌کند؛ باید اطمینان حاصل شود RPC قیمت را مستقل و معتبر از منبع سرور کنترل می‌کند و به قیمت ارسالی مرورگر اعتماد نمی‌کند.
3. موتور Limit و Stop-Limit باید به رابط کاربری متصل و سناریوهای رزرو/لغو/اجرای جزئی تست شوند.
4. بررسی stale بودن قیمت‌ها و همگام‌سازی کاتالوگ بازار باز است.

## دستور مرحله بعد
- تأیید نشانی میزبانی فعلی برنامه (GitHub Pages یا دامنه/میزبان دیگر) و اجرای تست نصب PWA روی Android.
- سپس بررسی و تکمیل UI سفارش‌های Market/Limit/Stop-Limit بدون تغییر بی‌دلیل در داده‌های موجود.
- هرگونه تغییر دیتابیس مالی فقط پس از بررسی تابع ثبت‌نام، مجوزها، قیود و امکان rollback.

## به‌روزرسانی ممیزی ۱۶ نوامبر ۲۰۲۶ — پیش‌بررسی دقت اعشاری
- [x] وضعیت پروژه Supabase با شناسه `gfoaubfilhttnwjykaox` بررسی شد؛ پروژه `DigiArz` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL 17.11 است.
- [x] پیش‌بررسی فقط‌خواندنی حدود پیشنهادی numeric(34,18) و numeric(38,18) روی ستون‌های سفارش، معامله، موجودی، رزرو و سفارش شرطی اجرا شد؛ هیچ مقدار نامعتبر گزارش نشد.
- [x] شمارش رکوردها نیز انجام شد: `orders`, `trades`, `asset_balances`, `order_reservations` و `conditional_orders` هرکدام فعلاً صفر رکورد دارند.
- [!] بنابراین صفر بودن تخلف‌ها به معنی اثبات سازگاری داده‌های واقعی نیست؛ این جداول خالی‌اند و آزمون داده‌ای روی Production هنوز پوشش واقعی ندارد. قبل از rollout باید دوباره پیش‌بررسی شود و پس از ایجاد داده‌های آزمایشی نیز سناریوها در دیتابیس ایزوله پوشش داده شوند.
- [x] فایل منفی CI اصلاح شد تا سفارش fixture همه فیلدهای اجباری (`user_id`, `symbol`, `side`, `order_type`, `amount`, `remaining_amount`) را داشته باشد و به preflight عددی برسد.
- [ ] اجرای CI برای commit اصلاح‌شده هنوز از ابزار در دسترس این نشست قابل تأیید نیست؛ helper موجود فقط اجراهای pull-request را برمی‌گرداند و status خالی به‌تنهایی اثبات اجرای موفق نیست.
- [x] فایل draft افزایش دقت همچنان در `supabase/drafts` است و به مسیر migrations منتقل نشده؛ هیچ تغییر schema یا داده‌ای در Production اعمال نشد.
- [x] اختلاف نسخهٔ ثبت‌شدهٔ migration مربوط به bounded retry با نام فایل موجود در GitHub همچنان باز است و نباید با rename یا اجرای کورکورانهٔ migration حل شود.

## بررسی ساختار فعلی ستون‌های مالی — ۱۶ نوامبر ۲۰۲۶
- [x] نوع ستون‌ها از `information_schema.columns` فقط‌خواندنی خوانده شد.
- [x] `orders.amount` و `orders.price` و نیز `trades.amount` و `trades.price` در حال حاضر `numeric(24,8)` هستند.
- [x] `asset_balances.balance` در حال حاضر `numeric(28,8)` است.
- [x] `orders.filled_amount`, `orders.remaining_amount`، ستون‌های عددی `order_reservations` و چهار ستون عددی `conditional_orders` از نوع `numeric` بدون precision/scale محدود گزارش شدند.
- [!] این تفاوت مهم است: draft افزایش دقت برای ستون‌های بدون محدودیت نیز precision/scale مشخص می‌کند؛ بنابراین فقط تست نمونه‌های فعلی کافی نیست و باید قرارداد دامنه مقادیر، توابع RPC و محاسبات رزرو/تسویه برای هر ستون جداگانه تطبیق داده شود. مخصوصاً تبدیل numeric نامحدود به numeric(34,18) یا numeric(38,18) باید با آزمون overflow و round-trip پوشش داده شود.
- [x] تعریف زنده `public.process_stop_limit_orders()` دوباره خوانده شد و branch محدودیت ۱۰ تلاش و ثبت `manual review required` در تابع فعال است.

## گام بعد
1. دستیابی به وضعیت اجرای push workflow و رفع هر شکست با لاگ دقیق.
2. تطبیق تاریخچه migration مربوط به Stop-Limit با وضعیت واقعی تابع زنده و فایل‌های GitHub؛ بدون دست‌کاری جدول تاریخچه تا روشن‌شدن منشأ اختلاف.
3. تکمیل تست‌های ایزولهٔ RPCهای Market/Limit/Stop-Limit و آزمون‌های حسابداری رزرو/لغو/اجرای جزئی.
4. بازبینی دامنه عددی هر ستون و زنجیره RPC قبل از نهایی‌کردن draft افزایش دقت؛ هیچ rollout روی Production در این مرحله انجام نشود.

## تفکیک دقت دارایی پایه از تسویه USDT — ۱۶ نوامبر ۲۰۲۶
- [x] بررسی تمام ستون‌های عددی عمومی نشان داد `wallets.balance_usdt` و `transactions.amount` هر دو `numeric(24,8)` هستند؛ این‌ها مقادیر تسویه/دفترکل USDT هستند و نباید بدون طراحی مستقل به ۱۸ رقم اعشار تغییر کنند.
- [x] `market_prices.price` از قبل `numeric(38,18)` است؛ قیمت مرجع بازار، دقت ۱۸ رقم را پشتیبانی می‌کند.
- [x] `orders.amount/price` و `trades.amount/price` اکنون `numeric(24,8)` هستند و برای مقدار دارایی پایه/قیمت نیازمند افزایش دقت بررسی‌شده‌اند؛ `asset_balances.balance` نیز `numeric(28,8)` است.
- [x] تعریف `execute_demo_trade` نشان می‌دهد مبلغ ناخالص و کارمزد USDT صریحاً با `round(...,8)` محاسبه می‌شوند؛ این رفتار باید برای حفظ واحد تسویه ۸ رقمی باقی بماند، درحالی‌که `p_amount` دارایی پایه نباید ناخواسته به ۸ رقم گرد شود.
- [!] تعریف `process_limit_orders` در حال حاضر محاسبه `v_gross` و `v_fee` را بدون round صریح انجام می‌دهد و نتیجه را در ستون‌های ۸ رقمی کیف پول/تراکنش ثبت می‌کند. این تفاوت باید با آزمون حسابداری دقیق و بررسی گردکردن نهایی USDT پوشش داده شود؛ هنوز تغییری در تابع اعمال نشده است.
- [x] هیچ‌یک از این بررسی‌ها تابع، schema، موجودی یا سفارش Production را تغییر نداده‌اند.



## ادامه اجرای دقت اعشاری و تطبیق Migration — ۱۶ نوامبر ۲۰۲۶
- [x] منشأ اختلاف نام Migration پیدا شد: commit اصلی `3cba43bda2c18e7c7e2a45790a1a3bf9be681763` فایل bounded retry را با نسخهٔ `20261115143827` ثبت کرده بود؛ فایل در commit بعدی با نام اشتباه `20261115153000` اضافه شده بود، درحالی‌که Supabase نسخهٔ `20261115143827` را ثبت کرده است.
- [x] فایل در GitHub به مسیر `supabase/migrations/20261115143827_bound_stop_limit_invalid_reservation_retries.sql` منتقل و فایل تکراری `20261115153000...` حذف شد. تاریخچهٔ Supabase تغییر نکرد.
- [x] تابع زندهٔ `process_stop_limit_orders()` فقط‌خواندنی بررسی شد؛ عبارت manual review، شرط سقف ۱۰ تلاش و پیام خطای مورد انتظار وجود دارند.
- [x] اجرای کامل workflow مربوط به دقت اعشاری برای commit `db5c2ab2736f9c5d60e8faa05eae2f7488d667e8` موفق شد: همهٔ ۲۰ مرحله/گام گزارش‌شده موفق هستند.
- [x] آزمون‌های PostgreSQL 17 شامل arithmetic regression، اجرای rehearsal برای widening، رد preflight نامعتبر به‌صورت atomic، lock timeout پنج‌ثانیه‌ای، rollback پس از شکست میانی DDL، entrypointهای Market/Limit و Stop-Limit/TP-SL، worker سفارش Limit، لغو سفارش، چرخه parent-child در Stop-Limit و خروجی‌های شرطی TP/SL همگی موفق شدند.
- [x] کاندیدهای RPC و worker در `supabase/drafts` باقی مانده‌اند؛ تست‌ها آن‌ها را فقط در دیتابیس‌های موقت اجرا کرده‌اند.
- [!] موفقیت CI به معنی تأیید rollout روی Supabase اصلی نیست. هیچ Migration افزایش دقت یا جایگزینی تابع مالی روی Production اجرا نشده است.
- [!] قبل از rollout همچنان باید بازبینی نهایی توابع candidate، grants/RLS، قفل‌گذاری و تطبیق قرارداد عددی انجام شود؛ سپس یک برنامهٔ انتشار با backup/rollback و preflight تازه تهیه شود.

## گام بعد از CI سبز
1. بازبینی دقیق کاندیدهای `execute_demo_trade`, `place_limit_order`, `place_stop_limit_order`, `place_conditional_exit_order` و `process_limit_orders` در کنار تعریف زنده و grants آن‌ها.
2. افزودن آزمون‌های مرزی حسابداری برای گردکردن کارمزد و gross/net در مرز ۸ رقم USDT، مخصوصاً مقادیر نیمه‌راه و dust.
3. تنها پس از تکمیل این بازبینی، آماده‌سازی migration نهایی در مسیر migrations؛ Production همچنان بدون تغییر تا اخذ تأیید انتشار.


## آزمون تکمیلی حسابداری Limit — ۱۶ نوامبر ۲۰۲۶
- [x] در commit `91fb191b40bb93b60f50856c1637917271cfa0af` تست worker سفارش Limit تقویت شد: fixture قیمت بازار و سفارش‌ها دارای ۱۸ رقم اعشار شد؛ آزمون حفظ قیمت دقیق در هر چهار trade خرید/فروش و تطبیق دفترکل USDT اضافه شد.
- [x] CI برای همین commit با موفقیت کامل شد: run `43806364073`، نتیجه `success`. تست JavaScript/browser، arithmetic regression، widening rehearsal، preflight نامعتبر atomic، lock timeout، rollback میانی DDL، Market/Limit، Stop-Limit/TP-SL، Limit worker، cancellation و چرخه‌های parent-child/conditional exit همگی موفق شدند.
- [x] آزمون جدید خرید: چهار fill با قیمت `10.000000000000000001`، مجموع تسویه و transaction برابر `10.01 USDT` و مقدار پایه `1.000000000000000001` را بررسی می‌کند.
- [x] آزمون جدید فروش: چهار fill، مجموع خالص و transaction برابر `9.99 USDT`، مقدار پایه و قیمت ۱۸ رقمی را بررسی می‌کند.
- [!] این CI در PostgreSQL 17 موقت اجرا شده است؛ تغییر schema و worker هنوز روی Supabase اصلی اعمال نشده است.
- [ ] گام بعدی: بازبینی end-to-end برای Stop-Limit و TP/SL شامل قیمت/مقدار ۱۸ رقمی، تسویه ۸ رقمی، رزرو/آزادسازی و idempotency؛ سپس طراحی انتشار کنترل‌شده، نه اجرای خودکار روی Production.


## آزمون‌های تکمیلی Stop-Limit و TP/SL — ۱۶ نوامبر ۲۰۲۶
- [x] در commit `390c4427eeba78ec15151a9c239bab0a3fb35f30` آزمون چرخهٔ Stop-Limit تقویت شد: قیمت مرجع، trigger/limit child، قیمت trade، مقدار دارایی پایه، تسویه ۸ رقمی USDT، رزرو والد/فرزند و اجرای مجدد worker بدون ثبت تکراری بررسی می‌شوند.
- [x] اجرای CI مربوط به Stop-Limit با موفقیت کامل شد: run `43806624476`، نتیجهٔ نهایی `success`.
- [x] در commit `62d80f55d4dc1c273e8ee095b41ccb8fcc826dda` آزمون TP/SL تقویت شد: قیمت دقیق trade و executed_price، تعداد و مقدار trade rowهای execution child، رزرو مصرف‌شده، تسویه و دفترکل USDT و اجرای مجدد worker بدون duplicate بررسی می‌شوند.
- [x] اجرای CI مربوط به TP/SL با موفقیت کامل شد: run `43806628559`، نتیجهٔ نهایی `success`.
- [!] این تست‌ها در PostgreSQL موقت CI اجرا شده‌اند؛ هیچ تغییر schema یا تابعی روی Supabase Production انجام نشده است.
- [ ] اجرای Pages برای commit مربوط به Stop-Limit هنوز در زمان ثبت این یادداشت در حال اجرا بود و نتیجهٔ نهایی آن باید جداگانه بررسی شود.
- [ ] گام بعدی: بازبینی کاندیدهای RPC/worker و تطبیق کامل قرارداد تسویه، رزرو و قفل‌گذاری؛ سپس آماده‌سازی برنامهٔ rollout با preflight و rollback. افزایش precision در Production همچنان متوقف است تا بررسی و تأیید انتشار انجام شود.

## آزمون واقعی هم‌زمانی لغو و اجرای سفارش Limit — ۱۶ نوامبر ۲۰۲۶
- [x] دو سناریوی رقابت واقعی با دو نشست مستقل PostgreSQL به workflow اضافه شد؛ اجرای Worker و لغو سفارش از دو اتصال جداگانه انجام می‌شود.
- [x] سناریوی اول: Worker ابتدا قفل سفارش را می‌گیرد و هنگام درج trade مکث کنترل‌شده دارد؛ درخواست لغو واقعاً پشت قفل سفارش منتظر می‌ماند. پس از پایان Worker، لغو ادامه می‌یابد و نتیجه نهایی باید یک fill جزئی، وضعیت cancelled، مصرف رزرو ۲٫۵۰۲۵ USDT، آزادسازی ۷٫۵۰۷۵ USDT و مانده کیف پول ۹۷٫۴۹۷۵ USDT باشد.
- [x] سناریوی دوم: تراکنش لغو ابتدا قفل سفارش را می‌گیرد و آن را تا پایان مکث کنترل‌شده نگه می‌دارد؛ Worker هم‌زمان اجرا می‌شود و به‌واسطهٔ FOR UPDATE SKIP LOCKED نباید سفارش را اجرا کند. نتیجه باید سفارش cancelled بدون fill، رزرو کاملاً آزاد و بدون تغییر کیف پول باشد.
- [x] اجرای اولیه تست، ایراد جداسازی fixtureها را آشکار کرد؛ سفارش سناریوی دوم در دور اول Worker هم واجد شرایط بود و زودتر fill جزئی گرفت. fixture اصلاح شد تا حساب دوم در دور اول غیرفعال و فقط پیش از سناریوی دوم فعال شود.
- [x] اجرای نهایی CI برای commit 3b27908ddc68a4651d1ce2d346f20f1e8c2f48d9 موفق شد: run 43807599281. هر دو سناریوی هم‌زمانی، تست‌های قبلی دقت اعشاری، cancellation، Stop-Limit و TP/SL موفق شدند.
- [x] GitHub Pages برای همین commit با run 43807599017 با موفقیت Build و Deploy شد.
- [!] این تست‌ها فقط در PostgreSQL موقت GitHub Actions اجرا شدند؛ هیچ تابع، schema، سفارش، رزرو یا موجودی در Supabase Production تغییر نکرده است.
- [x] توضیح نادرست wallet-first lock order در draft Worker اصلاح شد؛ ترتیب واقعی کاندید Worker برابر order row → reservation row → wallet row است و با پیشوند قفل‌گذاری تابع لغو (order row → reservation row) سازگار است.
- [ ] گام بعد: بازبینی تطبیقی ترتیب قفل در سایر RPCهای ثبت سفارش/Stop-Limit/TP-SL و بررسی idempotency لغو/اجرای parent-child؛ سپس تهیه برنامه rollout جداگانه برای تغییر precision و Worker. هنوز هیچ rollout مالی روی Production مجاز یا انجام‌شده نیست.


## تکمیل آزمون‌های هم‌زمانی و آماده‌سازی انتقال — ۱۶ نوامبر ۲۰۲۶
- [x] CI کامل برای commit `afcf0b32ce288b87f307b4a1a7b9a6e92ffe82d8` موفق شد: run `43809106406`. تست واقعی دو نشست برای رقابت اجرای فرزند Stop-Limit و لغو والد، همراه با کنترل وضعیت والد/فرزند، رزرو، کیف پول، دارایی و دفترکل اضافه شد.
- [x] CI کامل برای commit `168787637b26654f4f980c371f11c2d648883aa9` موفق شد: run `43809379144`. تست واقعی دو نشست TP/SL برای اجرای شرطی در برابر لغو، در هر دو ترتیب قفل، موفق شد.
- [x] کاندید Worker همگام‌سازی Stop-Limit اصلاح شد تا در مسیر sync، ردیف child نیز همراه conditional و parent با `FOR UPDATE ... SKIP LOCKED` قفل شود؛ تست رقابت child fill و parent sync اضافه شد.
- [x] CI کامل برای commit `ed3075bdcc56425fdac11be74e8da32434a5e7a2` موفق شد: run `43809559272`. تست‌های child/parent sync race، Stop-Limit cancellation race، TP/SL cancellation race و کل ۲۰ مرحلهٔ قبلی موفق شدند.
- [x] یک ریسک مرزی در تطبیق رزرو USDT با گردکردن چند fill شناسایی شد: مجموع gross/feeهای ۴ fill می‌تواند تا چند واحد ۱e-8 از reserve گرد‌شدهٔ یک‌باره بیشتر شود. کاندیدهای ثبت Limit و Stop-Limit و target reserve در Worker با حاشیهٔ بسیار کوچک `0.0000001 USDT` به‌روزرسانی شدند؛ این حاشیه تا زمان باقی‌بودن سفارش حفظ و پس از fill کامل آزاد می‌شود.
- [x] تست رگرسیون مستقل برای مقدار/قیمت ۱۸ رقمی و چهار fill، تطبیق مصرف رزرو با دفترکل و آزادسازی باقیمانده اضافه شد؛ نتیجهٔ نهایی آن در CI جدید باید تأیید شود.
- [!] **مانع انتقال دیتابیس:** تاریخچهٔ Supabase شامل ۴۶ migration اعمال‌شده است، اما مخزن فقط ۳۳ فایل migration دارد؛ ۱۳ فایل منبع در مخزن موجود نیست و ۱۹ فایل timestamp متفاوتی با نسخهٔ ثبت‌شده در Supabase دارند. گزارش کامل در `supabase/MIGRATION_RECONCILIATION.md` ثبت شد.
- [!] تا رفع این اختلاف، `supabase db push` نباید اجرا شود؛ ممکن است migrationهای اعمال‌شده دوباره به‌عنوان pending تشخیص داده شوند. تاریخچهٔ Supabase نیز نباید دستی دست‌کاری شود.
- [x] هیچ تغییر schema، تابع مالی، رزرو، سفارش یا موجودی در Supabase Production انجام نشده است.

## شرط ورود به مرحلهٔ انتقال
1. CI آخرین commit شامل رگرسیون rounding buffer باید success شود.
2. تاریخچه و فایل‌های migration باید بدون حدس و با منبع معتبر تطبیق داده شوند؛ نسخه‌های مفقود یا باید بازیابی شوند یا روش انتشار مستقیم و کنترل‌شده برای Migration جدید مستند شود.
3. کاندیدهای widening و توابع مالی باید در یک بستهٔ atomic با preflight، محدودیت lock/statement timeout، حفظ grants، rollback و post-check نهایی جمع شوند.
4. پس از تکمیل این موارد، فقط آمادهٔ اجرای انتقال خواهیم بود؛ اجرای Production منوط به دستور صریح کاربر است.


## تأیید بستهٔ یکپارچهٔ انتقال — ۱۶ نوامبر ۲۰۲۶
- [x] کاندید واحد `supabase/drafts/2026-11-16_exact_decimal_rollout_candidate.sql` ساخته شد؛ شامل preflight، widening، توابع Market/Limit/Stop-Limit/TP-SL، دو Worker، grants و postflight در یک تراکنش.
- [x] بستهٔ واحد روی PostgreSQL 17 موقت با سه مسیر مجزا rehearsal شد: مرز گردکردن و چهار fill، رقابت اجرای فرزند/لغو Stop-Limit و رقابت اجرای TP/SL/لغو. همه موفق شدند.
- [x] CI کامل commit `acfc058a4da5f1901773554bbd95c3249333df23` با run `43810949526` موفق شد؛ GitHub Pages run `43810949798` نیز موفق شد.
- [x] regression گردکردن تجمعی: رزرو خرید با حاشیهٔ `0.0000001 USDT` ثبت می‌شود؛ Worker همین حاشیه را تا زمان باقی‌بودن مقدار سفارش در reserve target حفظ می‌کند و پس از fill کامل آن را آزاد می‌کند. چهار fill، trade rows، مصرف رزرو، دفترکل USDT و موجودی دارایی همگی تطبیق داده شدند.
- [x] فایل راهنمای انتقال و rollback در `supabase/EXACT_DECIMAL_ROLLOUT.md` ثبت شد.
- [!] هنوز Migration روی Supabase Production اعمال نشده است. گام بعدی در صورت دستور صریح «انتقال به دیتابیس»، اجرای preflight تازه، تأیید backup/PITR و سپس یک `apply_migration` واحد با همین SQL است؛ `supabase db push` تا زمان تطبیق تاریخچهٔ قدیمی استفاده نمی‌شود.


## آخرین کنترل پیش از انتقال — ۱۶ نوامبر ۲۰۲۶
- [x] تست‌های نگهبان جدید، باقی‌ماندن بستهٔ rollout در پوشهٔ drafts و فقط‌خواندنی بودن فایل preflight را کنترل می‌کنند.
- [x] CI نهایی commit `01e7f20795318eab47d7d075bc340372797b35e1` موفق شد: run `43811390095`; GitHub Pages run `43811390709` نیز موفق شد.
- [x] preflight فقط‌خواندنی روی Supabase Production در این نوبت: تعداد ردیف‌های orders/trades/asset_balances/order_reservations/conditional_orders همگی صفر؛ شمار رکوردهای نامعتبر در هر پنج جدول صفر؛ نام Migration جدید تکراری نیست؛ وابستگی view/materialized view برای ستون‌های هدف در بررسی قبلی صفر بود.
- [!] این نتیجه فقط snapshot زمان بررسی است؛ همان preflight باید بلافاصله پیش از انتقال دوباره اجرا شود.
- [x] مسیر انتقال کنترل‌شده آماده است: اجرای یک `apply_migration` واحد با SQL بستهٔ کاندید و ثبت نسخهٔ برگشتی در مخزن. اجرای `supabase db push` همچنان تا رفع drift تاریخچه ممنوع است.

## تکمیل مسیر قیمت‌های بازار تومانی — ۱۶ نوامبر ۲۰۲۶
- [x] علت خالی‌بودن صفحه بازار تومانی مشخص شد: رابط کاربری تابع `refresh-toman-market-prices` را فراخوانی می‌کرد، اما این Edge Function در پروژه فعال Supabase وجود نداشت.
- [x] تابع `supabase/functions/refresh-toman-market-prices/index.ts` به مخزن اضافه و در پروژه `gfoaubfilhttnwjykaox` با نسخه ۱ و `verify_jwt=true` مستقر شد.
- [x] منبع‌های عمومی Nobitex، Wallex و Bitpin به تابع اضافه شدند. قیمت‌های Nobitex از ریال به تومان تبدیل می‌شوند؛ منابع دیگر فقط جفت‌های IRT/TMN را می‌پذیرند.
- [x] نوشتن قیمت‌ها در `market_toman_prices` و snapshotهای تاریخچه با فاصله حداقل ۶ ساعت در `market_toman_price_history` پیاده‌سازی شد. درخواست‌های تکراری در بازه ۴۵ ثانیه از cache پاسخ می‌گیرند.
- [x] رابط صفحه بازار تومانی با منبع‌های واقعی پیاده‌سازی‌شده هماهنگ شد؛ برچسب بیت‌پین افزوده شد.
- [!] آزمون runtime پس از استقرار هنوز انجام نشده است؛ اولین اجرای دکمه «دریافت قیمت‌های تازه» باید با کنترل شمار ردیف‌های هر دو جدول و خروجی منابع بررسی شود.
- [!] تا زمان تأیید اجرای واقعی، نباید ادعا شود قیمت‌های تومانی یا تاریخچه اکنون پر شده‌اند. این تغییر هیچ schema، کیف پول، سفارش یا معامله‌ای را تغییر نداده است.
- [x] آزمون syntax یک خطای قدیمی در دو پیام وضعیت دفتر سفارش و معاملات اخیر را آشکار کرد: نویسهٔ نامرئی U+200B باعث نامعتبرشدن JavaScript اصلی صفحه شده بود. هر دو خط اصلاح شدند و هر سه بلوک JavaScript در بررسی ایستا بدون خطا parse شدند.
- [!] نسخه APK نهایی باید از commit اصلاح‌شده `01189bed` ساخته شود؛ APK قبلی این اصلاح نحوی را ندارد.
- [x] برای جلوگیری از رشد بی‌رویهٔ جدول جاری قیمت‌ها، تابع به نسخه ۲ ارتقا یافت: پس از درج موفق snapshot تازه، رکوردهای قدیمی سه منبع فعال از جدول جاری پاک می‌شوند؛ تاریخچهٔ بلندمدت در `market_toman_price_history` جداگانه حفظ می‌شود. نسخه ۲ با موفقیت در Supabase مستقر شد.
- [x] در نسخه ۳ تابع، پاک‌سازی جدول جاری فقط برای صرافی‌هایی انجام می‌شود که در همان نوبت واقعاً دادهٔ تازه داده‌اند؛ دادهٔ آخرین منبعی که موقتاً قطع شده حذف نمی‌شود و وضعیت stale آن قابل مشاهده می‌ماند. نسخه ۳ فعال است.
- [x] آزمون کامل Exact decimal در commit `01189bed` با نتیجه SUCCESS تمام شد؛ تمام تست‌های JavaScript، PostgreSQL، Market/Limit، Stop-Limit و TP/SL موفق بودند.
- [x] ساخت APK اندروید از همان commit `01189bed` با نتیجه SUCCESS تمام شد؛ Artifact با شناسه `14255993475` دریافت و APK امضاشده از آرشیو استخراج شد. SHA-256: `ab37a050212a45ca9e9c8ed1e64685ca2a313ec4dce75da4dbcf165c2bf91f8a`.
- [!] این APK شامل اصلاحات صفحه و بازار تومانی تا commit `01189bed` است. نسخه ۳ Edge Function بازار تومانی بعداً فقط در backend مستقر شد و به ساخت APK جدید نیاز ندارد.


## تضمین کیفیت شبانه و تطبیق تازهٔ Supabase — ۱۷ نوامبر ۲۰۲۶
- [x] وضعیت تازهٔ شاخه `main` بررسی شد؛ HEAD پیش از مستندسازی این نوبت `f99a1cc588ce90446fe49f5060ccf2a4c4e1f298` بود. تغییرات جدید نسبت به گزارش قبلی شامل اصلاح پاسخ‌های فشردهٔ همگام‌سازی صرافی‌های ایرانی، حذف ردیف‌های تکراری، فهرست‌کردن دارایی‌های unmatched، فعال‌سازی جفت‌های تأییدشده، محدودکردن batch اصلی CoinGecko به ۵۱۵ شناسه و زمان‌بندی staggered است.
- [x] GitHub Actions برای HEAD بررسی شد: workflow «Exact decimal tests» با run `43954662389` و Pages با run `43954660654` هر دو `success` هستند.
- [x] آخرین ساخت Android APK با run `43952314873` روی commit `aa8a8b9` موفق بوده است. SHA محتوای `index.html` در HEAD فعلی و همان commit دقیقاً یکسان است؛ پس از ساخت APK تغییر فرانت‌اندی در این فایل ثبت نشده و تغییرات بعدی این بازه عمدتاً migration/backend بوده‌اند.
- [x] Supabase با شناسه `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ تاریخچهٔ Migration اکنون ۵۲ نسخهٔ اعمال‌شده دارد.
- [!] شمارش تازه نشان داد گزارش قبلی Migration drift قدیمی شده بود: مخزن ۴۰ فایل migration دارد؛ ۱۴ نسخهٔ اعمال‌شده منبع محلی ندارند؛ ۲۰ فایل محلی timestamp متفاوت از نسخهٔ اعمال‌شده دارند؛ و دو فایل محلی اصلاً در تاریخچهٔ Production ثبت نشده‌اند. فایل `supabase/MIGRATION_RECONCILIATION.md` با فهرست دقیق جدید به‌روزرسانی شد.
- [!] دو فایل pending عبارت‌اند از `20261116203000_add_kucoin_to_scheduled_market_price_refresh.sql` و `20261116203100_add_gateio_to_scheduled_market_price_refresh.sql`. هر دو تابع `refresh_market_prices()` را با نسخهٔ قدیمی‌تر جایگزین می‌کنند؛ نسخهٔ دوم Gate.io را دارد اما سقف ۵۱۵ شناسه را ندارد. چون Migration بعدیِ سقف ۵۱۵ قبلاً در Production ثبت شده، اجرای `supabase db push` می‌تواند تابع زنده را به نسخهٔ بدون سقف برگرداند. **تا رفع این مورد، اجرای db push ممنوع است.**
- [x] بررسی فقط‌خواندنی تابع زنده تأیید کرد که اکنون CoinGecko، KuCoin، Gate.io و محدودیت ۵۱۵ شناسه فعال‌اند. cronهای Production نیز فعال و مطابق برنامه‌اند: job 13 هر ۱۰ دقیقه، job 14 هر دقیقه، job 17 از دقیقهٔ ۵ و سپس هر ۱۰ دقیقه.
- [!] فایل زمان‌بندی محلی `20261117130000_stagger_market_price_overflow_and_refresh_exchange_discovery.sql` با نسخهٔ ثبت‌شدهٔ `20261116205451` تطبیق محتوایی دارد، اما timestamp آن متفاوت است؛ اجرای دوبارهٔ آن لازم نیست.
- [x] Advisorهای تازه: Health بدون یافته؛ Security شامل ۱۵ جدول RLS-enabled بدون policy، دو تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ تابع قابل اجرا برای authenticated و غیرفعال‌بودن leaked-password protection؛ Performance شامل ۹ FK بدون ایندکس پوششی، ۱۱ هشدار RLS initplan و ۹ ایندکس استفاده‌نشده. این موارد نیازمند بازبینی هدفمندند و صرف هشدار به معنی آسیب‌پذیری قطعی نیست.
- [x] هیچ migration، تغییر مجوز، cron، Edge Function، سفارش، معامله، رزرو، کیف پول، موجودی یا سابقهٔ مالی در Supabase Production در این نوبت اجرا یا تغییر داده نشد؛ تمام پرس‌وجوهای دیتابیس فقط‌خواندنی بودند.

### گام بعدی اولویت‌دار
1. از منبع معتبر، ۱۴ فایل SQL مفقود را بازیابی یا برای هرکدام سند بازسازی با checksum و تعریف زنده تهیه کن؛ جست‌وجوی تاریخچهٔ GitHub برای مسیر canonical هر ۱۴ فایل در این نوبت commitی برنگرداند.
2. دو migration محلی KuCoin/Gate.io را با تاریخچهٔ Production تطبیق بده و فقط پس از review مشخص کن چگونه از مسیر `supabase/migrations/` خارج/به‌عنوان superseded ثبت شوند؛ فایل‌ها را کورکورانه حذف یا اجرا نکن.
3. ۲۰ timestamp mismatch را یکی‌یکی با محتوای SQL مقایسه کن؛ هیچ تاریخچه‌ای را دستی تغییر نده.
4. پس از reconciliation، کل مجموعه را روی PostgreSQL 17 دورریختنی replay کن و وجود سقف ۵۱۵، سه provider و cron schedule نهایی را در post-check اثبات کن.
5. افزایش precision مالی Production همچنان منوط به دستور صریح انتقال و preflight تازه است.


## اجرای مستقل روزانه — ۱۷ نوامبر ۲۰۲۶ (PWA و آزمون‌های ایزوله)

- [x] وضعیت واقعی `main` و درخت فایل‌ها دوباره خوانده شد؛ HEAD پیش از این اجرا `47210d019f3008db772fdb88faaadaa13f0e7b4e` بود. پس از اصلاحات این اجرا، تغییر Service Worker در `348ebd4a222401023549a3cb484806b1e772db65` و آزمون‌ها در `bfc6d9b30bc9e109daf7df2a35b0d0efc33cec5c` ثبت شدند.
- [x] `sw.js` از v53 به v54 ارتقا یافت. کش runtime دیگر پاسخ‌های دلخواه same-origin را ذخیره نمی‌کند؛ فقط app shell از پیش تعیین‌شده cache-first است و navigation ریشه/صفحه اصلی network-first با fallback آفلاین باقی می‌ماند.
- [x] آیکون‌های `icon-192.svg` و `icon-512.svg` نیز به app shell افزوده شدند تا فایل‌های معرفی‌شده در manifest در نصب/راه‌اندازی آفلاین موجود باشند.
- [x] فایل `tests/service-worker.test.js` با ۷ آزمون اضافه شد: manifest فارسی RTL و standalone، precache پوسته و آیکون‌ها، bypass درخواست خارجی Supabase و متدهای غیر GET، عدم ذخیره پاسخ‌های same-origin خارج از پوسته، به‌روزرسانی index در navigation، fallback آفلاین و پاک‌سازی cache قدیمی.
- [x] آزمون محلی Node 22 برای فایل جدید: ۷ از ۷ موفق.
- [x] GitHub Actions روی main: run `44068551988` برای commit `bfc6d9b30bc9e109daf7df2a35b0d0efc33cec5c` با نتیجه `success`؛ تمام مراحل workflow، از جمله تست Node/browser و آزمون‌های PostgreSQL 17 برای Market/Limit، Stop-Limit، TP/SL و رقابت‌های دو نشست، موفق شدند.
- [x] GitHub Pages run `44068551980` برای همان commit با نتیجه `success`.
- [x] ساخت Android APK run `44068495018` روی commit کد `348ebd4a222401023549a3cb484806b1e772db65` با نتیجه `success`؛ artifact با نام `DigiArz-Android-debug-APK` و شناسه `14320943624` تولید شد. commit بعدی فقط آزمون اضافه کرد و فایل UI را تغییر نداد.
- [x] گزارش QA در `docs/STOP_LIMIT_QA_MATRIX.md` به‌روزرسانی شد؛ commit آن `565f7e9e4b6bdc03c537c8a21af3d07a85436413` است.
- [x] Supabase project `gfoaubfilhttnwjykaox` در ابزار پروژه با وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` مشاهده شد. فهرست development branchها خالی بود؛ پس branch ایزوله Supabase در دسترس نیست.
- [!] تلاش‌های بعدی برای خواندن فهرست جدول‌ها و اجرای SELECTهای catalog به connection timeout خورد؛ بنابراین شمارش تازهٔ ردیف‌ها و دریافت کامل تعریف زندهٔ تابع در این اجرا تأیید نشد. هیچ ادعای تازه‌ای دربارهٔ شمارش سفارش‌ها/رزروها یا بدنهٔ توابع Production ثبت نمی‌شود.
- [!] PR شماره ۸ با عنوان `fix(db): prevent Iran exchange sync queue race` همچنان Draft و باز است؛ شاخه‌اش ۳۱ commit جلوتر از main است و CI شماره ۳۲۲ موفق شده، اما تطبیق کامل بدنه و ACL تابع زندهٔ Production هنوز gate باز است. PR ادغام نشد و هیچ Migration/SQL Production اجرا نشد.
- [!] گزارش تطبیق Migration همچنان معتبر است: ۱۴ نسخهٔ اعمال‌شده بدون SQL محلی، ۲۰ timestamp mismatch و دو فایل local-only؛ دو فایل local-only بازنویسی قدیمی `refresh_market_prices()` دارند. اجرای `supabase db push` همچنان ممنوع است.
- [x] هیچ سفارش، معامله، رزرو، کیف پول، موجودی، تراکنش، تابع، مجوز، cron یا Migration در Supabase Production تغییر نکرد.

### صفحات/قابلیت‌های تکمیل‌شده و باقی‌مانده
- [x] زیرساخت PWA: manifest فارسی RTL، app shell آفلاین، cache boundary محدود و آزمون‌های Service Worker.
- [x] ساخت APK در CI برای نسخه دارای Service Worker v54 موفق شد.
- [ ] نصب و اجرای واقعی PWA/APK روی گوشی Android، قطع اینترنت و نمایش آیکون‌ها هنوز دستی تأیید نشده است.
- [ ] چرخه Stop-Limit در CI/PostgreSQL دورریختنی موفق است؛ آزمون روی Supabase branch ایزوله در دسترس نیست و سازگاری کامل تابع زنده Production همچنان جداگانه نیازمند بررسی است.
- [ ] بازبینی کامل و در صورت تأیید، آماده‌سازی PR شماره ۸؛ تا زمان رفع gate بدنه/ACL نباید Merge یا deploy شود.
- [ ] تطبیق ۱۴ migration مفقود، ۲۰ timestamp mismatch و دو فایل local-only پیش از هر `db push`.

### گام بعدی
1. آزمون نصب و حالت آفلاین APK/PWA روی Android و ثبت نتیجه واقعی.
2. پس از بازیابی اتصال پایدار Supabase، فقط خواندن تعریف کامل تابع `process_iran_exchange_asset_sync()` و ACL برای بستن یا رد gate PR شماره ۸.
3. ادامهٔ reconciliation مهاجرت‌ها؛ بدون `db push` و بدون تغییر Production تا رفع کامل اختلاف‌ها و اخذ مجوز لازم.

## اجرای مستقل روزانه — ۱۷ نوامبر ۲۰۲۶ (دکمه نصب PWA اندروید)

### اقدام ملموس روی رابط کاربری
- [x] در index.html یک نوار نصب فارسی و واکنش‌گرا اضافه شد. نوار فقط زمانی ظاهر می‌شود که مرورگر رویداد استاندارد beforeinstallprompt را ارسال کند؛ در مرورگرهای فاقد این قابلیت، دکمهٔ غیرواقعی نمایش داده نمی‌شود.
- [x] کنترل نصب در فایل مستقل src/pwa-install.js پیاده‌سازی شد: prompt فقط یک بار مصرف می‌شود، هنگام بازشدن prompt دکمه غیرفعال است و پس از انتخاب کاربر یا رویداد appinstalled نوار بسته می‌شود.
- [x] Service Worker به v55 ارتقا یافت و فایل کنترل نصب به فهرست صریح app shell افزوده شد.
- [x] workflow ساخت وب Capacitor از قبل کل پوشه src را کپی می‌کند؛ بنابراین فایل جدید در خروجی وب/APK نیز قرار می‌گیرد. ساخت APK جدید پس از این تغییر هنوز باید با CI تأیید شود.

### فایل‌ها و Commitها
- src/pwa-install.js — 23359ab6cbe54fdcdd5dfc22766cf54c54ea677c
- index.html — 68e9c6d86a2a7c7f57e70fd9655e34560b16d29a
- sw.js — 05197c1ae2f955e3aa1d53d570513022e80c338a
- tests/service-worker.test.js — 3f9358fbb07fb57621c1774a0187581d933bc6d1
- tests/pwa-install.test.js — b7ad171c2f1a038d21040bfe63043deb140533b2
- Commit کد و آزمون کنترل نصب: b7ad171c2f1a038d21040bfe63043deb140533b2

### آزمون‌ها
- [x] اجرای محلی Node 22 با دستور node --test tests/*.test.js: تعداد ۱۲ از ۱۲ موفق (۵ آزمون کنترل نصب و ۷ آزمون Service Worker).
- [x] بازخوانی GitHub پس از commitها: وجود نوار نصب، دکمه، اسکریپت defer و قانون واکنش‌گرا تأیید شد؛ مسیر خطای prompt نیز در آزمون جداگانه پوشش داده شد.
- [x] بازخوانی Service Worker: نسخه v55 و precache فایل src/pwa-install.js تأیید شد.
- [ ] اجرای GitHub Actions برای HEAD جدید از ابزار خواندن workflow در این اجرا قابل تأیید نبود؛ CI را موفق اعلام نکن.
- [ ] نصب واقعی APK/PWA، نمایش prompt و اجرای آفلاین روی گوشی Android هنوز تست فیزیکی نشده است.

### Supabase و مرز ایمنی
- [x] پروژه gfoaubfilhttnwjykaox همچنان ACTIVE_HEALTHY و PostgreSQL 17.11 گزارش شد؛ یک SELECT سبک برای تأیید اتصال و زمان سرور موفق بود.
- [!] خواندن فهرست جدول‌ها، Migrationها و یک snapshot کاتالوگ بزرگ‌تر با timeout اتصال مواجه شد؛ شمارش تازه یا تعریف زندهٔ توابع مالی از این اجرا ادعا نمی‌شود.
- [x] فهرست Development Branchها خالی بود؛ محیط Supabase ایزوله از طریق branch در دسترس نیست.
- [x] هیچ SQL، migration، function، grant، cron، سفارش، معامله، رزرو، کیف پول، موجودی یا سابقه مالی در Production تغییر نکرد.

### وضعیت صفحات و گام بعدی
- [x] صفحه ورود/پوسته اصلی: نوار نصب شرطی و RTL اضافه شد.
- [x] زیرساخت PWA: کنترل نصب در app shell و Cache v55 قرار گرفت.
- [ ] آزمون واقعی Android و تأیید APK جدید در CI باقی است.
- [ ] Stop-Limit: آزمون‌های PostgreSQL دورریختنی CI در checkpoint قبلی سبز بوده‌اند؛ سازگاری با تابع زنده Production و branch ایزوله هنوز gate جداگانه دارد.
- [ ] Migration drift، PR شماره ۸ و ACL تابع process_iran_exchange_asset_sync() همچنان نیازمند بازبینی فقط‌خواندنی و reconciliation هستند.

### گام اجرایی بعد
1. تأیید CI و تولید artifact جدید APK برای HEAD شامل install controller.
2. آزمون نصب و حالت آفلاین روی گوشی Android.
3. پس از پایداری اتصال Supabase، بازخوانی فقط‌خواندنی جدول‌ها، Migrationها، تابع sync و ACL؛ بدون db push یا تغییر Production.

## پیگیری وضعیت شاخه اصلی و بسته اندروید — ۱۷ نوامبر ۲۰۲۶، ۱۴:۱۱ به وقت محلی

- [x] HEAD شاخه `main` در شروع بررسی برابر `8cf54011e0c618589a4564da78e2ea1581faab68` بود؛ تغییرات جدید PWA شامل کنترل نصب مرورگر، مدیریت رد/خطای prompt و precache اسکریپت نصب در Service Worker v55 هستند.
- [x] پنج سناریوی کنترل نصب در `tests/pwa-install.test.js` و هفت سناریوی Service Worker در `tests/service-worker.test.js` در گزارش اجرای محلی Node 22 با نتیجه ۱۲ از ۱۲ ثبت شده‌اند.
- [x] فایل workflow ساخت APK بررسی شد: تغییرات `src/**`، `index.html` و `sw.js` روی main باید workflow اندروید را فعال کنند؛ خروجی مورد انتظار artifact با نام `DigiArz-Android-debug-APK` است.
- [!] در این بررسی، اجرای GitHub Actions برای commitهای جدید کنترل نصب از طریق ابزار قابل مشاهده تأیید نشد؛ بنابراین APK شامل کنترل نصب را هنوز موفق/منتشرشده اعلام نمی‌کنیم. آخرین APK قطعی ثبت‌شده مربوط به commit قدیمی‌تر پیش از افزودن کنترل نصب است.
- [x] PR شماره ۸ دوباره با GitHub بررسی شد: باز، Draft، ادغام‌نشده؛ مقایسهٔ فعلی `main...fix/iran-exchange-sync-response-race` برابر ۳۱ commit جلو و ۱۴ commit عقب و وضعیت compare برابر `diverged` است؛ GitHub مقدار `mergeable=false` برگرداند.
- [!] به دلیل divergence، PR شماره ۸ نباید Merge یا Ready شود. اصلاح صف صرافی‌ها باید پس از همگام‌سازی کنترل‌شده با main و اجرای مجدد CI بازبینی شود؛ هیچ rebase، merge یا force-push در این بررسی انجام نشد.
- [x] بازبینی کد کنترل نصب و Service Worker انجام شد؛ prompt فقط در صورت دریافت رویداد `beforeinstallprompt` نمایش داده می‌شود و پس از accepted/dismissed/error یا `appinstalled` بسته می‌شود. این مسیر در Capacitor WebView الزاماً prompt بومی PWA ندارد و مخفی ماندن نوار در آن محیط رفتار مورد انتظار است.
- [!] نصب واقعی روی گوشی Android، اجرای آفلاین APK، و تأیید artifact تازه همچنان نیازمند تست دستگاه هستند.
- [x] هیچ تغییر Supabase Production، Migration، تابع، مجوز، cron، داده مالی یا وضعیت PR انجام نشد.

### گام بعدی
1. یافتن و تأیید اجرای APK workflow روی commitهای پس از `b7ad171c`؛ در صورت نبود artifact تازه، اجرای workflow از GitHub Actions و سپس بررسی artifact.
2. آزمون نصب PWA در Chrome Android و آزمون نصب APK در Capacitor جداگانه؛ این دو مسیر نصب متفاوت‌اند.
3. پس از تثبیت main، بازسازی شاخه اصلاح race از روی HEAD جدید و اجرای مجدد CI؛ PR قدیمی را تا رفع divergence ادغام نکن.
4. ادامهٔ migration reconciliation؛ `supabase db push` همچنان ممنوع تا رفع کامل drift و تأیید صریح انتشار.

### اصلاح وضعیت اجرای APK و اختلاف PR — ۱۷ نوامبر ۲۰۲۶

- [x] HEAD فعلی `main` در زمان این ثبت برابر `1c19ad19e321e4e461008cc37b324aca9683d911` است؛ commit با پیام `ci(android): include APK build provenance and checksum` فقط workflow اندروید را تغییر داده است.
- [x] فایل `.github/workflows/android-apk.yml` از روی `main` بازخوانی شد. فیلتر push شامل خود فایل workflow است؛ بنابراین تغییر workflow روی `main` واجد شرایط trigger است. مرحلهٔ `Record APK build provenance` فایل `BUILD-INFO.txt` را کنار APK تولید می‌کند و SHA-256 APK را ثبت می‌کند.
- [!] وضعیت commit در combined status خالی است و wrapper موجود برای فهرست workflowهای یک commit فقط runهای مربوط به pull_request را برمی‌گرداند؛ خروجی خالی آن اثبات نمی‌کند که run مربوط به push وجود ندارد. شناسهٔ run و artifact جدید از مسیر ابزار فعلی قابل تأیید نشد؛ ساخت APK را موفق اعلام نکن.
- [x] مقایسهٔ تازهٔ `main...fix/iran-exchange-sync-response-race` برابر `diverged`، با ۳۱ commit جلو و ۱۶ commit عقب است؛ `mergeable=false`. این عدد جایگزین گزارش قدیمی ۱۴ commit عقب در یادداشت پیشین است.
- [x] PR شماره ۸ همچنان open، Draft، ادغام‌نشده و دارای head `82bf2cc70643a5c747f4ff097c8d4a7444995032` است. فقط متن توضیحات PR برای ثبت عدد ۱۶ به‌روزرسانی شد؛ شاخه، کد و وضعیت Draft دست‌نخورده ماند.
- [!] تا زمانی که run تازه و artifact دارای `BUILD-INFO.txt` بررسی نشده‌اند، APK جدید تأییدشده نیست. نصب و تست آفلاین واقعی روی گوشی نیز همچنان انجام‌نشده است.
- [x] هیچ Migration، SQL، داده، تابع، ACL، cron، سفارش یا دارایی Production تغییر نکرد؛ هیچ merge، rebase یا force-push انجام نشد.


## ممیزی شبانهٔ عملیاتی و بررسی صف همگام‌سازی — ۱۸ نوامبر ۲۰۲۶، ساعت ۰۲:۳۸ تهران

### وضعیت تازهٔ GitHub و CI
- [x] HEAD شاخه `main` پیش از این ثبت برابر `1514668bc76dc697fa26b22edb2ebfd80b2199b8` بود. چهار commit اخیر پس از checkpoint قبلی فقط فایل `PROJECT_HANDOFF.md` را تغییر داده‌اند؛ کد برنامه یا Migration جدیدی روی main اضافه نشده است.
- [x] GitHub Actions روی HEAD فعلی main: آزمون Exact decimal با run `44184330023` و Pages با run `44184326443` هر دو `success` هستند.
- [x] PR شماره ۱۱ هنوز Open و Draft است؛ head برابر `32a5aefa8ea2df190c004a417d258770d96250e4` و base قدیمی آن `a74e4c35111f94a8142771a59d7882587d110bdc` است. مقایسه با main فعلی `diverged` و برابر ۴۷ commit جلو / ۷ commit عقب است؛ Merge یا rebase انجام نشد.
- [x] دو check روی head فعلی PR شماره ۱۱ هر دو موفق‌اند: matcher fixture run `44184273727` و exact-decimal run `44184273886`. لاگ matcher صریحاً موفقیت آزمون‌های recovery، interleaving و concurrent-worker را گزارش می‌کند. این آزمون‌ها در PostgreSQL موقت CI اجرا شده‌اند و به معنی تأیید Production یا مجوز ادغام PR نیستند.

### شواهد تازه از worker زندهٔ همگام‌سازی
- [x] پروژه Supabase همچنان `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است. تعریف زندهٔ `public.process_iran_exchange_asset_sync()` فقط‌خواندنی بازخوانی شد؛ تابع `SECURITY DEFINER`، مالک `postgres` و دارای `search_path` خالی است.
- [x] زمان‌بندی زنده تأیید شد: job 13 درخواست sync هر ۱۰ دقیقه، job 14 اجرای worker هر دقیقه، و job 17 دریافت overflow در دقیقه‌های ۵،۱۵،۲۵،۳۵،۴۵،۵۵. هیچ cron تغییر نکرد.
- [!] snapshot دوازده‌ساعتهٔ `cron.job_run_details` برای job 14 شامل ۴۲۲ اجرای failed، ۳۳۵ اجرای succeeded و یک اجرای running بود. برای failedها: میانهٔ زمان ۲۷٫۰۲۸ ثانیه، صدک ۹۵ برابر ۱۸۱٫۲۴۴ ثانیه و بیشینه ۳۲۳٫۸۸۹ ثانیه. برای succeededها: میانه ۲٫۰۶۹ ثانیه، صدک ۹۵ برابر ۱۰٫۱۸۵ ثانیه و بیشینه ۱۰۸٫۴۴۱ ثانیه.
- [!] دسته‌های خطای پرتکرار در runهای ناموفق: ۲۳۶ مورد `job startup timeout`، ۱۲۰ مورد `statement timeout` در upsert ورودی تابع (خط ۴)، ۵۹ مورد timeout در matcher update (خط ۴۴) و ۲ مورد در پاک‌سازی unmatched (خط ۱۵۷). چند شکست دیگر در parsing/به‌روزرسانی درخواست‌ها نیز ثبت شده‌اند.
- [!] در لاگ‌های PostgreSQL طی ۱۷ نوامبر ۲۰۲۶ از ۱۱:۱۰ تا ۲۳:۱۰ UTC، تعداد ۳۷۹ رویداد SQLSTATE `57014` مشاهده شد؛ آخرین مورد در ۲۰:۵۰ UTC بود. این شمارش کل رویدادهای cancellation پروژه است و نباید همهٔ آن‌ها را بدون context به job 14 نسبت داد.
- [x] در بخش پایانی همین بازه، runهای موفق متوالی job 14 با زمان‌های حدود ۳ تا ۱۰ ثانیه دیده شدند؛ آخرین snapshot یک اجرای جدید را در حال اجرا نشان می‌داد. بنابراین وضعیت اخیر بهتر شده، اما سابقهٔ شکست‌های متعدد هنوز یک ریسک عملیاتی واقعی است.
- [x] آمار تجمعی PostgreSQL (نه فقط ۱۲ ساعت اخیر): `crypto_assets` حدود ۱۸٬۸۷۵ ردیف زنده، ۵۹۴٬۸۰۰ sequential scan و ۱۱٬۲۱۸٬۵۹۳٬۱۳۰ sequential tuple read؛ `exchange_asset_observations` حدود ۴٬۹۶۰ ردیف زنده و ۷٬۱۴۴٬۰۴۶ update ثبت‌شده دارد. این counters cumulative هستند و علت دقیق هر scan/update را به‌تنهایی مشخص نمی‌کنند.
- [x] شاخص `crypto_assets_symbol_idx` فقط ۲۶ بار استفاده ثبت کرده است؛ matcher زنده روی `upper(ca.symbol)=upper(o.base_symbol)` تطبیق می‌کند و شاخص موجود `lower(symbol)` با این expression یکسان نیست. این مشاهده به‌تنهایی مجوز ساخت شاخص Production نیست.
- [!] آزمایش پنج‌تکراری PR شماره ۱۱ روی fixture مصنوعی، median دستهٔ ۱۰۰تایی را از ۶٫۱۸۸ به ۰٫۱۷۰ میلی‌ثانیه و join کامل ۴٬۹۶۰ مشاهده را از ۱۰٫۵۴۹ به ۷٫۴۲۲ میلی‌ثانیه نشان داده است؛ اما fixture هنوز رفتار نمادهای تکراری/مبهم، اولویت منبع، هزینهٔ نگهداری شاخص و رفتار سخت‌افزار Production را کامل مدل نمی‌کند. این نتایج فقط شواهد آزمایشگاهی‌اند.

### Migration و Advisor
- [x] تطبیق تازه همچنان ۵۲ Migration اعمال‌شده در Supabase در برابر ۴۰ فایل محلی را نشان می‌دهد: ۱۴ منبع SQL مفقود، ۲۰ timestamp mismatch، دو فایل محلی ثبت‌نشده و فقط چهار تطبیق دقیق. جزئیات در `supabase/MIGRATION_RECONCILIATION.md` باقی است.
- [!] دو فایل محلی KuCoin/Gate.io هنوز در مسیر migrations ثبت‌نشده‌اند و نسخهٔ قدیمی تابع قیمت بازار را جایگزین می‌کنند؛ اجرای `supabase db push` همچنان ممنوع است.
- [x] Advisor تازه: Health بدون lint؛ Security شامل ۱۵ جدول RLS-enabled بدون policy (INFO)، دو تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ تابع قابل اجرا برای authenticated و هشدار leaked-password protection؛ Performance شامل ۹ FK بدون index پوششی، ۱۱ هشدار RLS initplan و ۷ index استفاده‌نشده. هشدارها نیازمند بررسی هدفمندند و به‌تنهایی اثبات آسیب‌پذیری نیستند.

### تصمیم ایمنی و اقدام بعدی
- [x] هیچ schema، تابع، grant، cron، Migration، index، سفارش، معامله، رزرو، کیف پول، موجودی یا سابقهٔ مالی در Supabase Production تغییر نکرد. هیچ worker/RPC روی کاربران واقعی به‌عنوان تست اجرا نشد.
- [!] به‌دلیل خطاهای startup/statement timeout، تغییر cron یا جایگزینی تابع زنده در این نوبت ایمن تشخیص داده نشد. همچنین آزمایش index در PR #11 هنوز برای تصمیم Production کافی نیست.
- [ ] گام بعدی: PR #11 را فقط پس از همگام‌سازی کنترل‌شده با main فعلی و اجرای دوبارهٔ CI بررسی کن؛ fixture طرح اجرا را با نمادهای تکراری/مبهم، aliasها، اولویت منبع، write amplification و هزینهٔ index maintenance تکمیل کن. سپس فقط در محیط PostgreSQL دورریختنی یا staging ایزوله plan و timing را مقایسه کن.
- [ ] هم‌زمان job 14 را با پنجرهٔ زمانی جدید پایش کن و startup timeoutها را از statement timeoutهای خط ۴ و خط ۴۴ جدا نگه دار. تا زمان اثبات ریشهٔ مشکل، Production index/function/cron را تغییر نده.


## اصلاح نمایش دارایی‌های واقعی و فیلتر جفت‌ارزهای USDT/IRT — ۱۸ نوامبر ۲۰۲۶

### اقدام فرانت‌اند
- [x] بررسی آخرین main پیش از تغییر: `413268e89dda132fa5c29a4ded61669a7454e79a`؛ تغییرات این نوبت روی همان شاخه و بدون merge یا rebase ثبت شدند.
- [x] فایل مستقل `src/market-holdings.js` اضافه شد تا تشخیص دارایی‌های واقعاً متعلق به کاربر در صفحه کیف پول و دسته «ارزهای من» یکسان باشد.
- [x] دارایی‌های غیر USDT فقط از ردیف‌های مثبت `asset_balances` خوانده می‌شوند؛ USDT فقط از `wallets.balance_usdt` به فهرست اضافه می‌شود. ردیف احتمالی USDT در `asset_balances` برای جلوگیری از دوباره‌شماری نادیده گرفته می‌شود.
- [x] شمارنده دارایی داشبورد و صفحه کیف پول از همان فهرست یکپارچه محاسبه می‌شود؛ موجودی صفر، منفی یا نامعتبر نمایش داده نمی‌شود.
- [x] فیلتر «ارزهای من» نماد پایه را برای هر دو پسوند مظنه `USDT` و `IRT` تشخیص می‌دهد؛ برای مثال دارایی BTC می‌تواند هر دو جفت `BTCUSDT` و `BTCIRT` را در این دسته نشان دهد.
- [x] Service Worker به `digiarz-shell-v56` ارتقا یافت و ماژول جدید به پوسته آفلاین صریح اضافه شد. ساخت Capacitor از قبل کل پوشه `src` را کپی می‌کند؛ workflow ساخت وب/APK نیازمند تغییر جداگانه نبود.

### آزمون و بررسی
- [x] آزمون‌های مستقل `tests/market-holdings.test.js`: پنج سناریو برای USDT مرجع، صفر/منفی/نامعتبر، مقادیر علمی، استخراج base asset و فیلتر جفت‌های USDT/IRT.
- [x] اجرای محلی Node.js 22 برای پنج آزمون holdings و هفت آزمون Service Worker: مجموع ۱۲ از ۱۲ موفق.
- [x] سه اسکریپت inline موجود در `index.html` پس از تغییر با بررسی نحوی V8 کامپایل شدند؛ فایل helper نیز با `node --check` معتبر است.
- [x] بازخوانی GitHub پس از commitها وجود helper، استفاده آن در صفحه دارایی و بازار، Cache v56 و به‌روزرسانی آزمون پاک‌سازی cache را تأیید کرد.
- [!] combined status برای commit نهایی helper از ابزار GitHub هیچ status entry برنگرداند؛ بنابراین CI مربوط به HEAD جدید را موفق اعلام نمی‌کنیم. آزمون محلی جایگزین تأیید CI یا تست دستگاه نیست.
- [ ] آزمون بصری واقعی در Chrome Android و بررسی داده واقعی حساب پس از ورود همچنان باقی است.

### فایل‌ها و commitها
- `src/market-holdings.js`: افزودن `dd4651a24256ed04f552bbdc1f283f55f51ac308`؛ اصلاح نهایی regex در `d30b5bdaadccac687e906560b80e0a9a75bbb6ce`.
- `tests/market-holdings.test.js`: `f239d2234981a2e7f1d8b955e88b86790417962d`.
- `sw.js`: `24017b3d9d1da44b2e98d16df8d56f85dcd7cfc2`.
- `tests/service-worker.test.js`: `c3934d857b41ab56a6239b55ec1f09932e13241d`.
- `index.html`: `f7aa8bd5afd477df10f4a4d74e4b62c9f11600d6`.

### وضعیت Supabase در همین نوبت — فقط خواندنی
- [x] پروژه `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` گزارش شد.
- [x] فهرست public tables با موفقیت خوانده شد؛ ۲۲ جدول گزارش شدند. شمارنده‌ها: `profiles=1`، `wallets=1` و `orders/trades/transactions/asset_balances/order_reservations/conditional_orders=0`.
- [x] فهرست Migrationها با موفقیت خوانده شد: ۵۲ نسخه اعمال‌شده، آخرین نسخه `20261116205451`. در این نوبت هیچ Migration یا SQL اجرا نشد.
- [x] فهرست Development Branchها خالی است؛ محیط Supabase ایزوله از نوع branch در دسترس نیست.
- [x] فهرست Edge Functionها هشت تابع فعال نشان داد.
- [x] هیچ جدول، داده، تابع، مجوز، زمان‌بندی یا سابقه مالی Production تغییر نکرد؛ هیچ سفارش/معامله/رزرو/موجودی برای تست ایجاد نشد.

### گام بعد
1. تأیید اجرای CI برای HEAD جدید و اجرای کامل `node --test tests/*.test.js` در GitHub Actions.
2. آزمایش بصری «ارزهای من» با یک حساب تست مجاز و بدون تغییر موجودی Production؛ صرفاً مشاهده داده موجود.
3. ادامه QA سفارش‌های Stop-Limit در PostgreSQL دورریختنی CI؛ تا ایجاد محیط ایزوله Supabase، هیچ چرخه مالی روی Production اجرا نشود.


## ساخت APK اندروید — ۱۸ نوامبر ۲۰۲۶، ساعت ۱۱:۵۹ UTC
- [x] اجرای workflow اندروید برای commit `d30b5bdaadccac687e906560b80e0a9a75bbb6ce` با run `44289193772` در تلاش دوم (run_attempt=2) با نتیجه `success` کامل شد.
- [x] ساخت Gradle با پیام `BUILD SUCCESSFUL` و ۸۲ task موفق انجام شد؛ مرحلهٔ ثبت provenance و بارگذاری artifact نیز موفق بود.
- [x] artifact با نام `DigiArz-Android-debug-APK` و شناسهٔ `14424998502`، حجم ۳٬۴۹۸٬۳۳۷ بایت و مهلت نگهداری تا ۲۰۲۶-۱۲-۰۲T11:59:47Z ثبت شد. شامل APK و `BUILD-INFO.txt` است.
- [x] BUILD-INFO: نسخهٔ برنامه `1.0.0`، commit `d30b5bdaadccac687e906560b80e0a9a75bbb6ce`، run `44289193772`، زمان ساخت `2026-11-18T11:59:47Z`، SHA-256 APK برابر `c8a0743f38080190b1d0b45c5050a95e5a3da1859174158144fa2e8560143e04`.
- [!] این خروجی Debug برای نصب/آزمایش است؛ امضای انتشار، انتشار Play Store و تست نصب/اجرای واقعی روی گوشی هنوز تأیید نشده‌اند.
- [x] artifact از مسیر GitHub Actions قابل دریافت است: https://github.com/shahram-adim/DigiArz/actions/runs/44289193772
- [x] هیچ تغییر Supabase Production یا merge کردن PRها در این مرحله انجام نشد.

### گام بعد
1. نصب APK روی Android و تست بازشدن برنامه، ورود، بازار، دارایی‌ها و اتصال شبکه؛ ثبت هر خطا با تصویر/پیام دقیق.
2. ادامهٔ QA باقی‌مانده در CI/محیط ایزوله؛ PRهای ۸ تا ۱۲ همچنان Draft و ادغام‌نشده‌اند و هیچ‌کدام بدون بازبینی/تأیید صریح Merge نشوند.
3. پس از تست دستگاه، طراحی workflow امضای Release و مدیریت امن keystore؛ هیچ کلید امضایی در چت یا مخزن قرار نگیرد.


## بررسی دوبارهٔ PR شماره ۱۲ — ۱۸ نوامبر ۲۰۲۶
- [x] PR `#12` با عنوان `feat: add demo futures and margin trading foundation` همچنان Open و Draft است؛ شاخه `feat/demo-derivatives-trading`، commit سرشاخه `66f7175bf1b923c3d5aaa86512f5372f3c8394eb`.
- [x] check با نام `exact-decimal` برای همین commit در run `44295856332` موفق است؛ job `134772566597` با نتیجه `success` تکمیل شد.
- [x] فهرست فایل‌های PR نشان می‌دهد بخش مشتقات شامل محاسبات BigInt، تست‌های Node، طرح‌ها/قراردادهای طراحی، SQLهای صرفاً draft و تست‌های PostgreSQL است.
- [!] وضعیت PR از GitHub در این بررسی `mergeable=false` گزارش شد؛ علت آن هنوز بررسی نشده است. PR را Merge یا از Draft خارج نکن.
- [!] سبز بودن این check، تأیید کامل سامانه معاملات مشتقه یا مجوز Production نیست؛ هیچ migration، RPC، schema، grant، cron یا معامله مشتقه‌ای در Production اعمال نشده است.
- [ ] ادامه: بازبینی مستقل چرخه کامل مشتقات (ثبت/رزرو/مارک‌پرایس/لیکوییدیشن/کاهش فقط/تسویه/دفترکل/هم‌زمانی و RLS) در دیتابیس ایزوله و بررسی علت `mergeable=false` پیش از هر تصمیم درباره PR.


## بازبینی مستقل PR مشتقات و وضعیت همگرایی — ۱۸ نوامبر ۲۰۲۶
- [x] بررسی مستقیم GitHub Actions run `44295856332` برای HEAD برابر `66f7175bf1b923c3d5aaa86512f5372f3c8394eb`: نتیجه نهایی `success`.
- [x] لاگ Node TAP همین run: `63 tests`، `63 pass`، `0 fail`، `0 skipped`. Job همچنین تست‌های PostgreSQL 17 و fixtureهای schema/ledger را اجرا کرد؛ پیام‌های ERROR در تست‌های منفی عمدی و assertion‌شده بودند.
- [x] مقایسهٔ دقیق HEAD این PR با main فعلی (پس از ثبت وضعیت‌های اخیر): `diverged`، شاخهٔ PR دارای ۱۸۱ commit جلوتر و ۱۱ commit عقب‌تر از main است؛ merge base برابر `9d115c0320786e5c430865605a7775a188cb2518`.
- [!] این فاصلهٔ ۱۱ commitی و divergence، نیازمند بررسی/reconcile کنترل‌شده است. PR را merge یا rebase خودکار نکن؛ پیش از هر همگرایی باید تغییرات main در ۱۱ commit اخیر و تداخل احتمالی بررسی و یک مسیر ایمن انتخاب شود.
- [!] پاسخ قبلی API با `mergeable=false` قطعی نبود؛ فیلد بعدی API `mergeable=null` و `mergeable_state=unknown` برگرداند. بنابراین conflict قطعی اعلام نمی‌کنیم؛ علت دقیق هنوز نامشخص است.
- [x] بازبینی طرح مشتقات نشان داد خود طرح صریحاً Phase 0 تطبیق کامل Migrationهای Production، Phase 1 تست‌های کامل وام/بهره/funding/liquidation و raceها، Phase 2 RPCها/RLS و worker، Phase 3 UI، و Phase 4 تست دستگاه را ناتمام می‌داند. این PR صرفاً foundation است، نه موتور معاملات کامل.
- [x] محدودیت ایمنی در طرح حفظ شده: منبع قیمت فعلی بازار برای لیکوییدیشن کافی نیست؛ تا تکمیل oracle چندمنبعی، ریسک‌تیِر، مدل insurance/deficit و تست هم‌زمانی، لیکوییدیشن خودکار نباید فعال شود.
- [x] هیچ merge/rebase، تغییر Supabase Production، migration، RPC، cron، سفارش یا تغییر موجودی انجام نشد.
- [ ] گام بعد: بررسی اختلاف ۱۱ commit main نسبت به شاخه PR و تعیین دقیق تداخل‌ها، بدون تغییر شاخه تا مشخص شدن طرح همگرایی؛ سپس تکمیل تست‌های SQL برای reservation/cancel/partial-fill/reduce-only concurrency و ادامهٔ backend فقط در branch.

## بررسی دقیق اختلاف PR شماره ۱۲ با main — ۱۸ نوامبر ۲۰۲۶
- [x] وضعیت زنده هنگام بررسی: main برابر `5bc1996a1412a138c42887dff68207d76436d0a3` و head شاخه PR برابر `66f7175bf1b923c3d5aaa86512f5372f3c8394eb`.
- [x] مقایسهٔ `66f7175...main` نشان داد main نسبت به شاخه PR دارای ۱۲ commit و شاخه PR نسبت به main دارای ۱۸۱ commit است؛ وضعیت `diverged` و merge base برابر `1514668bc76dc697fa26b22edb2ebfd80b2199b8` است. عدد قبلی ۱۱ عقب‌ماندگی با وضعیت تازه جایگزین شد.
- [x] ۱۲ commit موجود فقط در main:
  - `413268e` — ثبت ممیزی قابلیت اطمینان worker همگام‌سازی.
  - `dd4651a`, `f239d22`, `24017b3`, `c3934d8`, `f7aa8bd`, `d30b5bd` — پیاده‌سازی و تست اصلاح «ارزهای من»، موجودی مرجع USDT، جفت‌های USDT/IRT و cache آفلاین v56.
  - `532187e` — ثبت وضعیت اصلاح بازار.
  - `20f0286` — ثبت تمرین بازیابی دیتابیس ایزوله.
  - `5fff07c` — ثبت ساخت موفق APK آزمایشی.
  - `9d115c0` و `5bc1996` — ثبت وضعیت و اعتبارسنجی PR12.
- [x] فایل‌های تغییرکرده در سمت main: `IMPLEMENTATION_STATUS.md`, `docs/DATABASE_BACKUP_RECOVERY.md`, `index.html`, `src/market-holdings.js`, `sw.js`, `tests/market-holdings.test.js`, `tests/service-worker.test.js`.
- [x] اشتراک فهرست فایل‌های تغییرکردهٔ دو شاخه فقط `IMPLEMENTATION_STATUS.md` است. main فایل‌های بازار/دارایی و Service Worker را اضافه کرده که در head فعلی PR وجود ندارند؛ وارد کردن main این اصلاحات را به شاخه مشتقات می‌آورد.
- [!] هر دو شاخه `IMPLEMENTATION_STATUS.md` را از نقطهٔ مشترک به‌صورت append توسعه داده‌اند؛ بنابراین ادغام مستقیم احتمالاً در همین فایل تعارض متنی می‌سازد. این تعارض را نباید با حذف یا جایگزینی تاریخچهٔ وضعیت حل کرد؛ بخش‌های هر دو شاخه باید حفظ و به‌ترتیب زمانی ترکیب شوند.
- [x] فایل‌های اصلی مشتقات، SQL draftها و تست‌های مشتقه در فهرست تغییرات main نیستند؛ در مقایسهٔ فایل‌ها تعارض مستقیم دیگری مشاهده نشد. این نتیجه صرفاً تحلیل تغییرات فایل است و جایگزین اجرای merge آزمایشی و CI نیست.
- [!] مسیر پیشنهادی در صورت اجازهٔ کاربر: merge commit از main به شاخه feature (نه rebase و نه force-push)، حل دستی تعارض فقط در `IMPLEMENTATION_STATUS.md` با حفظ هر دو مجموعهٔ یادداشت، سپس اجرای کامل workflow و بازبینی diff نهایی. تا پیش از تأیید صریح، شاخه PR تغییر نمی‌کند.
- [x] در این بررسی هیچ merge، rebase، force-push، تغییر PR، Supabase یا Production انجام نشد.

### گام بعدی
1. پس از تأیید کاربر، همگام‌سازی کنترل‌شدهٔ main به شاخه PR12 با merge commit و حل تعارض مستندات.
2. اجرای کامل CI روی head همگام‌شده و بررسی دوبارهٔ mergeability؛ PR همچنان Draft بماند.
3. سپس ادامهٔ تکمیل تست‌های SQL مشتقات و کارهای باقی‌ماندهٔ backend؛ هیچ DDL یا RPC در Production اجرا نشود.

## تکمیل یکپارچه‌سازی طراحی رابط کاربری — ۱۸ نوامبر ۲۰۲۶
- [x] وضعیت شاخه اصلی و آخرین نسخه فایل‌های رابط کاربری پیش از تغییر بررسی شد؛ مخزن صحیح `shahram-adim/DigiArz` و شاخه `main` است.
- [x] صفحات اصلی موجود در `index.html` شناسایی شدند: ورود، داشبورد، بازار رمزارزها، بازار تومانی، جزئیات/نمودار ارز، خریدوفروش، دارایی‌ها، سفارش‌ها، تاریخچه، تنظیمات و مدیریت.
- [x] فونت فارسی Vazirmatn به‌صورت بارگذاری وب با fallback امن به Tahoma/Arial اضافه شد؛ اعداد و قیمت‌ها همچنان با جهت و نمایش عددی تعریف‌شده در اجزای فعلی حفظ می‌شوند.
- [x] دسترسی مستقیم «سفارش‌ها» به نوار ناوبری پایین موبایل افزوده شد تا کاربر برای مشاهده سفارش‌ها مجبور به عبور از داشبورد نباشد.
- [x] لایه نهایی یکپارچه‌سازی رابط کاربری اضافه شد: هماهنگی فونت در کنترل‌ها، focus قابل مشاهده، جلوگیری از بیرون‌زدگی افقی صفحات، یکسان‌سازی فاصله‌گذاری موبایل و سازگاری نوار پایین با تعداد آیتم‌های قابل نمایش.
- [x] حالت روشن/تاریک، شناسه‌های DOM، رویدادهای معاملاتی، اتصال Supabase و منطق مالی در این تغییر دست‌نخورده باقی ماندند.
- [x] تغییر در commit `03d79dff1b238fb550b97a9703824853d4569522` روی `main` ثبت شد.
- [ ] آزمون دیداری نهایی روی اندازه‌های واقعی اندروید، بررسی اسکرول افقی/عمودی تمام صفحات، کنترل حالت روشن و تاریک و تأیید فونت پس از بارگذاری شبکه هنوز انجام نشده است؛ بنابراین مرحله طراحی از نظر کدنویسی یکپارچه‌سازی شده، اما تأیید نهایی روی دستگاه کاربر باز است.
- [ ] پس از تأیید دیداری، هر ایراد ظاهری باقی‌مانده در صفحات به‌صورت محدود و بدون بازنویسی بخش‌های سالم اصلاح شود.



## نوبت تضمین کیفیت شبانه — ۱۹ نوامبر ۲۰۲۶، ساعت ۰۲:۱۶ به وقت تهران (معادل ۱۸ نوامبر ۲۰۲۶، ۲۲:۴۶ UTC)

### وضعیت تازه GitHub و تغییرات پس از نوبت قبلی
- [x] HEAD شاخه `main` هنگام شروع بررسی: `0a1bf7b1c189be6ca92d0e3e2840e64d1cd9c4aa`؛ آخرین دو commit: `03d79dff` برای یکپارچه‌سازی فونت فارسی و ناوبری موبایل، و `0a1bf7b1` برای ثبت checkpoint طراحی.
- [x] تغییرات قبلی از آخرین بررسی شامل اصلاح فهرست دارایی‌های واقعی (USDT مرجع از `wallets.balance_usdt`، حذف دوباره‌شماری USDT در `asset_balances`، تشخیص جفت‌های USDT/IRT)، helper مستقل `src/market-holdings.js` و cache پوسته PWA نسخه ۵۶ هستند؛ این کارها در این نوبت تکرار نشدند.
- [x] فایل‌های جاری خوانده شدند: `index.html` blob SHA برابر `d34c2d041d2d7378b5fc04fdf035346d95aadeb3`؛ `sw.js` blob SHA برابر `a603939e9e223ca6372f86ef7ee8e201f50552ac`.
- [x] `IMPLEMENTATION_STATUS.md` پیش از این ثبت، blob SHA برابر `58d8361c3915d4e46f61d9576d46d05a6edbc067` داشت.

### CI، انتشار وب و APK
- [x] Exact decimal workflow برای HEAD اصلی، run `44375569642`، job `exact-decimal`: موفق. فایل workflow موجود از قبل `node --test tests/*.test.js` را اجرا می‌کند و سپس مجموعه آزمون‌های PostgreSQL 17 دورریختنی، مهاجرت دقت اعشاری، تست‌های منفی/rollback/lock-timeout و سناریوهای هم‌زمانی سفارش را اجرا می‌کند؛ بنابراین workflow تکراری Node ساخته نشد.
- [x] GitHub Pages run `44375569554`: مراحل build، گزارش وضعیت و deploy همگی موفق.
- [!] Android APK run `44375514855` در تلاش اول به‌علت پاسخ HTTP 429 از Maven Central هنگام دریافت وابستگی‌های Gradle شکست خورد؛ مراحل checkout، Node، Java، نصب Capacitor، آماده‌سازی وب و sync Android موفق بودند و شکست فقط در resolve وابستگی‌های Gradle رخ داد. این خطا با محدودیت موقت نرخ درخواست مخزن Maven سازگار است، نه خطای قطعی کد برنامه.
- [x] فقط job ناموفق APK با run attempt دوم مجدداً اجرا شد؛ در آخرین snapshot ساعت `22:47:16Z` وضعیت `in_progress` بود. نتیجه نهایی هنوز تأیید نشده و باید در نوبت بعد بررسی شود.
- [!] ساخت Debug APK قبلی برای commit `d30b5bdaadccac687e906560b80e0a9a75bbb6ce` موفق بوده، اما APK جدید حاوی تغییرات فونت/ناوبری هنوز تا پایان retry تأیید نشده است. تست نصب و اجرای واقعی روی دستگاه Android نیز انجام نشده است.

### وضعیت Pull Requestها
- [x] PR `#12`، شاخه `feat/demo-derivatives-trading`، head `224baa70c70e62c57f523e963e168a21fb2965b0`: Open و Draft؛ GitHub گزارش `mergeable=true` و `mergeable_state=clean`؛ مقایسه با main فعلی ۳۰۷ commit جلو و صفر عقب. با وجود clean بودن، به‌علت Draft بودن و ماهیت foundation مشتقات، merge انجام نشد.
- [x] PR `#11`، شاخه `perf/iran-exchange-matcher-design`، head `32a5aefa8ea2df190c004a417d258770d96250e4`: Open و Draft؛ ۴۷ commit جلو و ۲۲ commit عقب از main؛ mergeability فعلی clean گزارش شد، ولی هیچ همگرایی یا merge انجام نشد.
- [x] PRهای `#8` تا `#10` نیز Open و Draft هستند؛ هیچ PR از Draft خارج یا merge نشد.

### وضعیت زنده Supabase — فقط خواندنی
- [x] پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`؛ PostgreSQL `17.11.0.018`.
- [x] ۵۲ Migration ثبت‌شده؛ آخرین نسخه `20261116205451` با نام `stagger_market_price_overflow_and_refresh_exchange_discovery`. در این نوبت هیچ Migration یا DDL اجرا نشد.
- [x] Health Advisor بدون یافته.
- [!] Security Advisor: ۱۵ مورد RLS فعال بدون Policy (سطح INFO)، دو تابع SECURITY DEFINER قابل اجرا برای `anon`، ۲۳ تابع SECURITY DEFINER قابل اجرا برای `authenticated` و یک هشدار غیرفعال بودن حفاظت رمزهای افشاشده. این هشدارها نیازمند بررسی موردی‌اند؛ هیچ grant یا تنظیم Auth تغییر نکرد.
- [!] Performance Advisor: ۹ کلید خارجی بدون ایندکس پوششی، ۱۱ هشدار RLS Initialization Plan و ۷ ایندکس استفاده‌نشده. هیچ ایندکس یا policy در Production تغییر نکرد.

### پایش jobهای بازار در ۲۴ ساعت منتهی به حدود ۲۲:۴۷ UTC
- [x] پرس‌وجوها فقط روی `cron.job` و `cron.job_run_details` و صرفاً SELECT بودند. هر سه job فعال‌اند: job 13 هر ۱۰ دقیقه، job 14 هر دقیقه، job 17 از دقیقه ۵ و سپس هر ۱۰ دقیقه.
- [!] job 13: تعداد ۶۳ شکست از نوع startup timeout و ۸۱ موفقیت؛ آخرین شکست `20:50:00Z` و آخرین موفقیت `22:40:00Z`.
- [!] job 14: تعداد ۵۳۹ شکست (۳۷۶ startup timeout و ۱۶۳ statement timeout) و ۹۰۱ موفقیت؛ آخرین شکست `20:51:49Z` و آخرین موفقیت `22:47:00Z`. میانهٔ زمان اجرای موفق ۱۸٫۲۲ ثانیه و صدک ۹۵ آن ۲۱٫۳۹ ثانیه بود؛ شکست‌ها میانهٔ ۱۴٫۵۸ ثانیه و صدک ۹۵ برابر ۲۱۹٫۳۳ ثانیه داشتند.
- [!] job 17: تعداد ۶۱ شکست startup timeout و ۸۳ موفقیت؛ آخرین شکست `20:45:02Z` و آخرین موفقیت `22:45:00Z`.
- [x] در snapshot اخیر، از حدود `20:51:49Z` به بعد شکست جدیدی برای این سه job دیده نشد و اجرای موفق تا `22:47Z` ادامه داشت؛ این نشانهٔ بازیابی موقت است، نه اثبات رفع ریشه‌ای مشکل. تفکیک خطاها نشان می‌دهد job 14 هم startup timeout و هم statement timeout داشته است؛ این دو علت نباید با یکدیگر ادغام شوند.
- [!] به‌دلیل بهبود اخیر و نبود علت ریشه‌ای اثبات‌شده، هیچ تابع، شاخص، cron schedule یا timeout در Production تغییر نکرد. بررسی plan و بهینه‌سازی باید ابتدا در PostgreSQL دورریختنی انجام شود.

### اقدام این نوبت، تست و محدودیت
- [x] job ناموفق Android فقط retry شد؛ اجرای آن در آخرین snapshot همچنان در حال انجام بود.
- [x] workflow موجودِ exact-decimal به‌عنوان پوشش کامل Node و PostgreSQL بررسی شد؛ CI روی HEAD اصلی و Pages موفق بودند.
- [x] آمار cron، وضعیت پروژه، Migrationها و Advisorها فقط خوانده شدند.
- [x] این نوبت فقط مستندات را به‌روز می‌کند؛ هیچ سفارش، معامله، رزرو، موجودی، کیف پول، سابقه مالی، worker یا RPC روی کاربران Production برای تست اجرا نشد.
- [!] آزمون بصری Chrome Android، نصب APK جدید، و مشاهدهٔ رابط با حساب تست مجاز هنوز انجام نشده است.

### گام‌های بعدی
1. نتیجهٔ attempt دوم Android run `44375514855` را بررسی کن؛ اگر دوباره HTTP 429 شد، retry محدود و کنترل‌شده یا backoff برای resolve وابستگی‌ها را ارزیابی کن، نه تغییر نسخهٔ بی‌دلیل Gradle.
2. برای jobهای 13/14/17 یک پنجرهٔ ۲۴ساعتهٔ جدید ثبت کن و نرخ شکست پس از `20:51Z` را با همان تفکیک startup و statement timeout بسنج.
3. SQL و planهای بخش‌های کند worker را در PostgreSQL ایزوله بازسازی کن؛ هیچ worker/RPC یا دادهٔ مالی در Production برای تست اجرا نشود.
4. بازبینی دقیق توابع SECURITY DEFINER و ۱۵ جدول RLS بدون Policy را بر اساس حساسیت داده و intended access ادامه بده؛ هیچ grant یا policy حساس بدون تأیید و تحلیل اثر تغییر نکند.
5. تست بصری فونت Vazirmatn، نوار ناوبری موبایل، حالت روشن/تاریک و اسکرول تمام صفحات در Android واقعی را پس از دسترسی به دستگاه انجام بده.



### تکمیل نتیجهٔ retry اندروید — ۱۸ نوامبر ۲۰۲۶، ۲۲:۴۸ UTC
- [x] اجرای دوم job اندروید با run `44375514855` و attempt شماره ۲ با نتیجه `success` تمام شد؛ Gradle پیام `BUILD SUCCESSFUL` و ۸۲ task موفق ثبت کرد.
- [x] APK آزمایشی برای commit `03d79dff1b238fb550b97a9703824853d4569522` و نسخه `1.0.0` ساخته شد. SHA-256 خود APK: `a25a0871fb6147db79b400ed18c60920023aee0f31347fe655db4b6bc3a48d94`.
- [x] artifact شناسه `14478567720`، حجم ۳٬۴۹۹٬۵۱۹ بایت، digest آرشیو `153c381d98517ca1e405d6ed712b3919e2acc72b32240bed6d55a943ce355f4f` و انقضا `2026-12-02T22:48:17Z`: https://github.com/shahram-adim/DigiArz/actions/runs/44375514855/artifacts/14478567720
- [!] این APK همچنان Debug است؛ نصب و اجرای واقعی روی دستگاه Android انجام نشده است.
- [!] پس از commit مستندات این نوبت، Exact decimal run `44415120810` و Pages run `44415120636` برای HEAD `7aa319c0e223edf567bb3c8fbe64aedf57e31ee7` در snapshot ساعت `22:48:59Z` هنوز در حال اجرا بودند؛ نتیجهٔ نهایی آن‌ها در این ثبت ادعا نمی‌شود.

## اصلاح لوگوهای ارز و رتبه‌بندی نوسان بازار — ۱۹ نوامبر ۲۰۲۶
- شاخهٔ کاری: `fix/market-logo-and-ranking-consistency`؛ بر پایهٔ `main` با commit `ad8d52bf49027b20756242259b1de867c04d5ab9`.
- [x] علت قطعی مسیر لوگو بررسی شد: Edge Function فعال `app-assets` فقط مجموعهٔ SpotHQ را درخواست می‌کرد و برای نمادهای فاقد فایل، 404 می‌داد.
- [x] `index.html`: لوگو ابتدا از `image_url` معتبر HTTPS کاتالوگ (در صورت وجود) استفاده می‌کند؛ سپس به مسیر `app-assets` و بعد منبع مستقل CoinCap fallback می‌کند؛ در پایان fallback متنی حفظ شده است.
- [x] `index.html`: helper واحد `getMarketChange24h` و مرتب‌ساز پایدار `sortMarketRowsByChange` اضافه شد. فهرست بازار، ۵ صعودی، ۵ نزولی و خلاصهٔ نوسان از منبع درصد و comparator مشترک استفاده می‌کنند؛ دادهٔ ذخیره‌شده فقط در صورت تازه‌بودن پذیرفته می‌شود و مقدارهای نامعتبر/کهن در انتهای مرتب‌سازی قرار نمی‌گیرند یا از رتبه‌بندی حذف می‌شوند.
- [x] انتخاب «بیشترین افزایش» فقط از درصدهای مثبت و «بیشترین کاهش» فقط از درصدهای منفی انجام می‌شود؛ تساوی درصدها با نماد مرتب می‌شود.
- [x] منبع فعلی Edge Function در GitHub به مسیر `supabase/functions/app-assets/index.ts` اضافه شد و fallback مستقل CoinCap برای لوگوها در آن پیاده‌سازی شد.
- [x] تست‌های `tests/index-syntax.test.js` برای ترتیب صعودی/نزولی، حذف دادهٔ کهنه، یکسان‌بودن مسیرهای رتبه‌بندی و fallback لوگو اضافه شدند.
- [x] بررسی محلیِ این نشست با V8: هر ۳ بلوک JavaScript درون‌صفحه بدون خطای parse؛ آزمون عملی helperها ترتیب صعودی و نزولی مورد انتظار را تولید کرد؛ درصد کهنه `null` و fallback تازه `2.25` برگرداند.
- [!] اجرای کامل `node --test tests/*.test.js` در GitHub Actions هنوز باید روی PR تأیید شود.
- [!] Edge Function کدبندی‌شده در GitHub هنوز روی Supabase Production deploy نشده است؛ نسخهٔ فعال Supabase در این مرحله تغییر نکرده است.
- [!] آزمون بصری واقعی روی Android و آزمون زندهٔ همهٔ لوگوهای نمادهای فاقد آیکون هنوز انجام نشده است.
- [x] هیچ جدول، migration، موجودی، کیف پول، سفارش، معامله، cron یا RPC مالی Supabase تغییر نکرد.
- گام بعد: Draft PR بساز، نتیجهٔ workflow را بررسی کن، هر شکست را رفع کن؛ سپس برای تأیید نهایی و تصمیم جداگانهٔ deploy به Supabase آماده کن.

### PR #13 opened — ۱۹ نوامبر ۲۰۲۶
- [x] Draft PR شمارهٔ ۱۳ ایجاد شد: https://github.com/shahram-adim/DigiArz/pull/13
- شاخهٔ PR: `fix/market-logo-and-ranking-consistency`؛ مقصد `main`.
- [x] بازبینی تکمیلی نشان داد پیش‌نمایش بازار داشبورد نیز مرتب‌سازی مستقل داشت؛ آن بخش هم به helper و comparator مشترک ۲۴ساعته متصل شد و تست رگرسیون آن اضافه شد.
- [x] GitHub Actions run `44475074226` برای آخرین commit `693a598a0d51076e6c1981728725413074e57a6a`: مرحلهٔ `node --test tests/*.test.js` با موفقیت تمام شد.
- [!] ادامهٔ مراحل PostgreSQL در همان workflow هنوز در حال اجراست؛ نتیجهٔ کامل workflow هنوز تأیید نشده است.
- [!] PR عمداً Draft است و merge نشده؛ Edge Function فعال Supabase نیز deploy نشده است.
- گام بعد: تکمیل بررسی نتیجهٔ workflow و سپس بازبینی نهایی PR؛ هرگونه merge یا deploy Production مرحله‌ای جداگانه خواهد بود.


## تکمیل CI اصلاح لوگو و رتبه‌بندی بازار — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای کامل GitHub Actions exact-decimal روی HEAD شاخه با run شناسه `44475236966` با نتیجهٔ نهایی `success` تمام شد.
- [x] تمام ۴۳ مرحلهٔ job موفق شدند؛ از جمله تست‌های JavaScript/browser، arithmetic regression، widening rehearsal و preflight/rollback، Market/Limit، رزرو و گردکردن تجمعی USDT، Stop-Limit و TP/SL، چرخه‌های لغو و آزمون‌های رقابت واقعی دو نشست PostgreSQL.
- [x] مرحلهٔ `node --test tests/*.test.js` نیز در همین workflow موفق بود.
- [!] این تست‌ها در محیط CI و PostgreSQL ایزوله اجرا شده‌اند؛ هیچ migration یا تغییر مالی روی Supabase Production اعمال نشده است.
- [!] PR شمارهٔ ۱۳ همچنان Draft و باز است؛ هنوز merge نشده و شاخهٔ `main` تغییر نکرده است.
- [!] منبع جدید Edge Function لوگو هنوز روی Supabase deploy نشده و تست بصری Android و smoke test زندهٔ نمادهای فاقد لوگو همچنان باقی است.
- گام بعد: بازبینی نهایی PR و سپس تصمیم جداگانه با تأیید کاربر برای merge/deploy؛ پیش از آن، آزمون بصری روی Android لازم است.


## تأیید نهایی اجرای دوم CI — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای GitHub Actions با شناسه `44475656448` روی commit مستندات `33eb1e5b94d5fb2a2019294e3be12a5afcc4cc58` با نتیجهٔ نهایی `success` تمام شد.
- [x] تمام ۴۳ مرحله موفق شدند؛ از جمله Node/browser، PostgreSQL arithmetic، widening rehearsal، preflight، lock-timeout، rollback، Market/Limit، Stop-Limit، TP/SL، lifecycle، rounding و raceهای دو نشست.
- [!] این اجرا نیز CI ایزوله است؛ هیچ deploy یا تغییر Production در Supabase انجام نشده است.
- [!] PR #13 هنوز Draft و باز است؛ main بدون تغییر مانده است.
- [!] تست بصری Android و live logo smoke test همچنان لازم است؛ Edge Function جدید deploy نشده.
- گام بعد: آزمون بصری/زنده پس از تصمیم مستقل دربارهٔ merge و deploy؛ هیچ‌یک خودکار انجام نشود.


## انتشار اصلاح لوگوها در Supabase Production — ۱۹ نوامبر ۲۰۲۶
- [x] PR #13 با تأیید کاربر در commit ادغام `d062f4f6d9fed77bae2c1d122fb0cada0801462e` وارد شاخهٔ `main` شد.
- [x] Edge Function `app-assets` در پروژهٔ `gfoaubfilhttnwjykaox` با موفقیت به نسخهٔ ۲ deploy شد.
- [x] وضعیت پس از deploy از Supabase خوانده شد: `ACTIVE`، نسخهٔ `2`، `verify_jwt=false` (مطابق تنظیم قبلی Production) و SHA-256 برابر `1fe0c818ffd91d057fea77406dc6a6df4eb3a2daa20c73b2553a355c037cdb4f`.
- [x] محتوای نسخهٔ فعال شامل fallback مستقل SpotHQ و CoinCap و اعتبارسنجی Content-Type تصویر است.
- [!] درخواست smoke test مستقیم از محیط اجرا به endpoint عمومی به علت مشکل DNS/دسترسی شبکه انجام نشد؛ بنابراین دریافت واقعی تصویر از upstream و نمایش بصری روی Android هنوز تأیید نشده است.
- [x] هیچ migration، schema، RPC، cron یا دادهٔ مالی تغییر نکرد.
- گام بعد: کاربر برنامه را refresh کند؛ نمادهای قبلاً بدون لوگو و ترتیب صعودی/نزولی را بررسی و در صورت ایراد تصویر ارسال کند.

 
## عیب‌یابی تکمیلی لوگو و رتبه‌بندی بازار — ۱۹ نوامبر ۲۰۲۶
- [x] بررسی لاگ‌های زنده Supabase نشان داد در ۲۴ ساعت اخیر درخواست‌های لوگوی ثبت‌شده از Android شامل ۱٬۱۶۶ پاسخ 404 و ۱۰۳ پاسخ 200 بوده‌اند؛ پس fallback نسخه ۲ پوشش کافی برای نمادهای بازار ندارد.
- [x] بررسی فقط‌خواندنی Production نشان داد هر ۳۹۸ جفت‌ارز فعال در `demo_trading_pairs` از طریق `base_coingecko_id` دقیقاً به رکورد `crypto_assets` دارای `image_url` متصل هستند؛ اما `loadMarkets()` فقط `market_prices` را می‌خواند و metadata را به `marketRows` اضافه نمی‌کند.
- [x] علت دوم درصدها در مسیر داده پیدا شد: `fetchBinance24hrTickerRows()` از `Promise.all` استفاده می‌کرد؛ شکست یک batch کل پاسخ‌های batchهای موفق را دور می‌ریخت. همچنین شرط اجرای fallback فقط ۱۲ نماد اول را ارزیابی می‌کرد، نه کل ۳۹۸ جفت‌ارز فعال.
- [x] شاخه اصلاحی `fix/market-logo-metadata-and-partial-ticker-batches` از main فعلی ساخته شد.
- [x] `loadMarkets()` اکنون metadata ارزها را با شناسه یکتای CoinGecko و در دسته‌های ۱۰۰تایی می‌خواند؛ نام، تصویر و زمان واقعی metadata به ردیف بازار افزوده می‌شود. زمان metadata از زمان قیمت جدا نگه داشته می‌شود تا درصد کهنه به‌عنوان داده تازه پذیرفته نشود.
- [x] دریافت batchهای ticker به `Promise.allSettled` و تجمیع پاسخ‌های موفق تغییر کرد؛ شکست یک batch دیگر داده batchهای دیگر را حذف نمی‌کند.
- [x] آستانه fallback اکنون پوشش کل جفت‌ارزهای فعال را می‌سنجد و مقدار null را درصد معتبر صفر حساب نمی‌کند.
- [x] تست‌های رگرسیون برای اتصال metadata با `base_coingecko_id`، رد درصد کهنه، حفظ batchهای موفق و آستانه پوشش کامل اضافه شدند.
- [!] هنوز CI این شاخه و تست بصری Android اجرا/تأیید نشده است. هیچ تغییر Production، deploy تابع، migration، schema، RPC، cron یا داده مالی انجام نشده است.
- گام بعد: اجرای CI روی PR آزمایشی؛ پس از موفقیت، بررسی خروجی روی Android و سپس تصمیم مستقل برای merge. هیچ merge یا deploy خودکار انجام نشود.

## وضعیت PR اصلاحات بازار — ۱۹ نوامبر ۲۰۲۶
- [x] PR شمارهٔ ۱۴ برای اصلاح اتصال metadata لوگوها و بازیابی batchهای ticker ایجاد و برای بررسی آماده شد: https://github.com/shahram-adim/DigiArz/pull/14
- شاخه: `fix/market-logo-metadata-and-partial-ticker-batches`؛ آخرین commit کد و تست: `be3b9c3841c7acf69bb122f7e103fd8b1c4d7613`؛ فایل‌های ثبت وضعیت در همین شاخه قرار دارند.
- [!] GitHub Actions run `44479513790` (run 822) در حال اجراست؛ نتیجه نهایی هنوز دریافت نشده است.
- [!] PR باز و merge نشده؛ هیچ deploy جدید یا تغییر Supabase Production انجام نشده است. merge و deploy همچنان نیازمند اجازه جداگانه کاربر است.

## اصلاح نتیجهٔ CI برای PR #14 — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای نخست run `44479513790` در مرحلهٔ parse اسکریپت درون‌صفحه شکست خورد؛ علت دقیق یک `]` اضافه در انتهای بارگذاری metadata بازار بود.
- [x] خطای نحوی در commit `6d9b4be45a4706ef7d292eee60d3440f3bf1cee1` اصلاح شد.
- [x] در اجرای بعدی run `44479671283`، مرحلهٔ `Run exact decimal and browser integration tests` با موفقیت گذشت؛ وضعیت کامل workflow هنوز در حال اجرا و آزمون‌های PostgreSQL در صف/اجرا هستند.
- [!] تا دریافت نتیجهٔ نهایی workflow، CI کلی موفق اعلام نشود. PR #14 باز است و merge نشده؛ Production تغییر نکرده است.

## نتیجه نهایی CI برای اصلاحات بازار — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای مجدد GitHub Actions با run `44479671283` (run number 824) با نتیجهٔ نهایی `success` تکمیل شد.
- [x] تمام ۴۳ مرحلهٔ job موفق شدند؛ شامل تست‌های مرورگر و منطق بازار، تست‌های PostgreSQL، آزمون‌های هم‌زمانی واقعی دو نشست برای Limit، TP-SL و Stop-Limit و تست‌های lifecycle مربوطه.
- [x] خطای نحوی run قبلی در commit `6d9b4be45a4706ef7d292eee60d3440f3bf1cee1` اصلاح شده و run جدید سبز است.
- [!] این موفقیت CI، آزمایش بصری روی گوشی و اثبات دریافت زنده تصاویر upstream را جایگزین نمی‌کند. PR #14 هنوز ادغام نشده و هیچ Production deploy انجام نشده است.

## اصلاح تکمیلی لوگوهای بازار — ۱۹ نوامبر ۲۰۲۶
- [x] بررسی لاگ زنده Android پس از انتشار قبلی نشان داد درخواست‌های fallback تابع `app-assets` برای نمادهایی مانند ZRO، ICNT، ZKC، ASTER و MANTA همچنان 404 می‌گیرند.
- [x] بررسی فقط‌خواندنی Production تأیید کرد رکوردهای `crypto_assets` برای این نمادها `image_url` معتبر CoinGecko دارند؛ مسیر فعلی در صورت شکست بارگذاری مستقیم، آن URL کاتالوگ را به proxy سمت سرور منتقل نمی‌کرد.
- [x] شاخه `fix/market-logo-proxy-fallback` از main فعلی ساخته شد. `coinLogo` اکنون URL تصویر کاتالوگ را برای fallback حفظ می‌کند و مسیر بازار و پیش‌نمایش داشبورد آن را صریحاً به renderer می‌دهند.
- [x] Edge Function منبع `app-assets` اکنون می‌تواند URL تصویر را فقط از دامنه‌های مجاز CoinGecko دریافت و با اعتبارسنجی Content-Type و مقصد نهایی proxy کند؛ سپس در صورت شکست، به منابع نمادمحور قبلی می‌رود.
- [x] تست رگرسیون برای انتقال URL تصویر، مسیر بازار/داشبورد و allowlist سرور به‌روزرسانی شد.
- [!] این اصلاح هنوز فقط روی شاخه کاری است؛ PR/CI و تست بصری Android باید انجام شوند. هیچ merge به main و هیچ deploy به Supabase Production انجام نشده است.
- گام بعد: اجرای تست‌ها و ساخت PR؛ merge و deploy نیازمند تأیید جداگانه‌اند.

## انتشار اصلاح proxy لوگوها در Supabase Production — ۱۹ نوامبر ۲۰۲۶
- [x] با تأیید صریح کاربر، منبع تابع `app-assets` از شاخهٔ `main` مخزن دریافت و روی پروژهٔ `gfoaubfilhttnwjykaox` منتشر شد.
- [x] نسخهٔ فعال تابع از ۲ به ۳ ارتقا یافت؛ وضعیت `ACTIVE` و `verify_jwt=false` حفظ شد.
- [x] پس از انتشار، `get_edge_function` محتوای فعال را دوباره خواند و وجود منطق دریافت `image_url` همراه allowlist دامنه‌های CoinGecko را تأیید کرد.
- [x] SHA-256 نسخهٔ فعال: `30e3d08801c9bfc651d88cfa867aeee4943a8b8cb359c16c6ae9cf6b3154ad17`؛ blob منبع main: `5a6d2c8dd1beac78cb51a45f368c02c9ff50be68`.
- [!] درخواست HTTP زنده برای دریافت تصویر و بررسی بصری روی Android در این مرحله اجرا/تأیید نشد؛ بنابراین موفقیت نمایش لوگوها هنوز قطعی اعلام نمی‌شود.
- [x] هیچ migration، schema، RPC، cron یا دادهٔ مالی تغییر نکرد.
- گام بعد: کاربر برنامه را کامل refresh کند و نمادهای قبلاً بدون لوگو (مانند ZRO، ICNT، ZKC، ASTER و MANTA) را بررسی کند؛ در صورت باقی‌ماندن مشکل، screenshot و نام نمادها ثبت شود.


## عیب‌یابی پس از انتشار proxy لوگو — ۱۹ نوامبر ۲۰۲۶
- [x] لاگ‌های Supabase پس از فعال‌شدن `app-assets` نسخهٔ ۳ بررسی شدند. در ساعت 08:00 UTC، ۱۱۲ درخواست نمادمحور ثبت شد: ۱۰۸ پاسخ 404 و ۴ پاسخ 200؛ نمونهٔ درخواست‌ها فقط `asset=logo&symbol=...` دارند و هیچ `imageUrl/image_url` ارسال نشده است.
- [x] این شواهد نشان می‌دهد تابع نسخهٔ ۳ فعال است اما کلاینتی که در آن زمان روی Android اجرا می‌شد هنوز URL تصویر کاتالوگ را به fallback نمی‌فرستاده؛ بنابراین deploy تابع به‌تنهایی مشکل را حل نکرده است.
- [x] GitHub Pages build/deploy برای merge commit `1e5d7ee5bcc6571003bfebf6eeca57c7973d2269` با موفقیت کامل شد (run `44483387814`).
- [x] APK جدید از همان commit ساخته و artifact آن با موفقیت بارگذاری شد (run `44483387973`, artifact `14509018848`). Build info تأیید می‌کند commit دقیقاً `1e5d7ee5bcc6571003bfebf6eeca57c7973d2269` است؛ SHA-256 APK: `8d2481a4eb1582f7806aa65173ae8ecb463c466ea5fab57fc417fc550cb7c686`.
- [x] Exact-decimal CI روی merge commit با run `44483387900` و تمام ۴۳ مرحله با نتیجهٔ `success` تکمیل شد.
- [!] هنوز نصب و اجرای APK جدید روی گوشی کاربر تأیید نشده است؛ تا آن زمان نمایش لوگوها را حل‌شده اعلام نکن.
- گام بعد: نصب APK ساخته‌شده از commit merge؛ سپس بررسی لاگ‌های جدید برای وجود `imageUrl` در درخواست‌های app-assets و پاسخ موفق تصویر.


## اصلاح چیدمان و خوانایی ردیف‌های بازار — ۱۹ نوامبر ۲۰۲۶
- [x] بازبینی کد index.html در شاخه main نشان داد renderer هر ردیف بازار پنج فرزند تولید می‌کند (ستاره، هویت ارز، sparkline، تغییر ۲۴ساعته، قیمت) اما چندین override متناقض CSS در انتهای فایل تعداد/ترتیب ستون‌ها را به ۲، ۳ یا ۴ ستون تغییر داده‌اند؛ علت ساختاری به‌هم‌ریختگی ردیف‌ها.
- [x] شاخه کاری fix/market-row-layout-readability از main ساخته شد؛ هیچ تغییری روی main یا Production انجام نشده است.
- [x] یک override نهایی و محدود به #tab-markets .market-board-v34 اضافه شد: پنج ستون هم‌راستا در نمایش عریض و چیدمان دو ردیفهٔ کنترل‌شده در موبایل؛ sparkline در موبایل پنهان می‌شود تا اجزای ضروری فشرده و جابه‌جا نشوند.
- [x] لوگوی فهرست بازار روی ۴۰×۴۰ پیکسل تثبیت شد؛ حاشیه/پس‌زمینهٔ کادری ستاره علاقه‌مندی حذف شد؛ کنتراست متن فارسی، نماد انگلیسی، قیمت، درصد و اطلاعات تازگی افزایش یافت.
- [x] نمایش نام فارسی در DOM صریحاً حفظ شد و در صورت وجود از item.name_fa استفاده می‌کند؛ در غیر این صورت تابع واژگان فارسی فعلی (persianCoinName) منبع نام است. نام فارسی ساختگی تولید نمی‌شود.
- [x] تست رگرسیون در tests/index-syntax.test.js برای پنج‌ستونه بودن، لوگوی ۴۰ پیکسلی، ستاره بدون کادر، نام فارسی و layout موبایل اضافه شد.
- [!] تست کامل CI، بازبینی PR و بررسی بصری Android هنوز انجام/تأیید نشده است. PR پس از ثبت این checkpoint ایجاد می‌شود؛ merge به main و انتشار APK/Pages بدون اجازهٔ صریح کاربر انجام نخواهد شد.
- گام بعد: اجرای CI، رفع هر شکست، سپس ارائهٔ PR برای بازبینی و درخواست تست بصری کاربر.


## انتشار اصلاحات چیدمان بازار — ۱۹ نوامبر ۲۰۲۶
- [x] PR #16 با اجازه صریح کاربر merge شد: https://github.com/shahram-adim/DigiArz/pull/16
- [x] merge commit روی main: 0ee8c9dbeb0c8229b2181acc2e9cb52544e6868b
- [x] CI مربوط به PR پیش از merge موفق بود.
- [ ] پس از merge، workflow آزمون‌های Exact decimal با run ID 44486985269 در حال اجرا است.
- [ ] ساخت APK جدید با run ID 44486985383 آغاز شده؛ مرحله Gradle assembleDebug هنوز در حال اجراست و artifact هنوز منتشر نشده است.
- تغییرات Supabase/DB و داده‌های مالی انجام نشده‌اند.


## اجرای ۱۹ نوامبر ۲۰۲۶ — همسان‌سازی صفحه ورود با تم منتخب
- [x] آخرین HEAD پیش از تغییر: `685e1eef2b530e0c565a09a8cfc0962a4a6a01fe`؛ آخرین Commit شامل بازطراحی آبی/روشن صفحه ورود بود.
- [x] ساختار واقعی `#authView`، کنترل‌های ورود/ثبت‌نام/بازیابی و اسکریپت‌های آزمون بازخوانی شدند؛ شناسه‌های عملکردی فرم حفظ می‌شوند.
- [x] رنگ‌بندی scoped صفحه ورود به طرح منتخب DigiArz (پس‌زمینه مشکی/ذغالی، تأکید زرد Binance، ورودی‌های تیره و دکمه اصلی زرد) برگردانده شد؛ چیدمان واکنش‌گرای موبایل و prefers-reduced-motion حفظ شد.
- [x] آزمون رگرسیون صفحه ورود از انتظار آبی/سفید به انتظار مشکی/زرد تغییر کرد و کنترل‌های نام، ایمیل، رمز، ورود، ثبت‌نام و بازیابی را پوشش می‌دهد.
- [x] GitHub Actions برای Commit کد `84e6201cc8283bdf46ad1127ba2ce66bceac29f3` تأیید شد: `build`، `deploy`، `exact-decimal` و `build-debug-apk` همگی موفق شدند.
- [x] آزمون‌های isolated PostgreSQL شامل arithmetic regression، rehearsal افزایش دقت، Market/Limit، لغو و رقابت هم‌زمان، Stop-Limit parent-child و TP/SL در workflow مربوط به Exact Decimal با موفقیت تکمیل شدند؛ این آزمون‌ها در محیط‌های موقت CI اجرا شدند، نه روی Supabase Production.
- [x] APK آزمایشی Android برای همین Commit ساخته شد؛ artifact برابر `DigiArz-Android-debug-APK`، شناسه `14520927619`، حجم 3,503,817 بایت و اعتبار تا 2026-12-03 است.
- [x] بررسی خواندنی Supabase در 2026-11-19: پروژه `ACTIVE_HEALTHY`، PostgreSQL 17.11، شمارش سادهٔ `information_schema` برابر ۲۲ جدول عمومی، ۵۲ migration (آخرین `20261116205451`)، هشت Edge Function فعال و بدون Development Branch.
- [!] درخواست جزئیات کامل ستون‌های جدول‌ها در همان نوبت با connection timeout مواجه شد؛ شمارش سادهٔ جداول موفق بود. هیچ DDL، RPC مالی، Worker یا تغییر داده‌ای در Production انجام نشد.
- [ ] نمایش بصری روی Android واقعی هنوز تأیید نشده است.
- [x] فقط فایل‌های رابط و آزمون و این مستند تغییر می‌کنند؛ هیچ RPC مالی، Worker یا داده Supabase Production اجرا یا تغییر داده نشده است.
- گام بعدی: بررسی check-runهای Commit جدید و سپس آزمون بصری ورود/ثبت‌نام/بازیابی در عرض‌های 360px، 390px و دسکتاپ.


## تأیید نهایی workflow و APK — ۱۹ نوامبر ۲۰۲۶
- [x] پس از به‌روزرسانی قبلی، workflow آزمون‌های Exact Decimal با run ID `44486985269` برای merge commit `0ee8c9dbeb0c8229b2181acc2e9cb52544e6868b` با نتیجه `success` تکمیل شد.
- [x] workflow ساخت APK با run ID `44486985383` برای همان merge commit با نتیجه `success` تکمیل شد.
- [x] artifact با نام `DigiArz-Android-debug-APK` منتشر شده؛ حجم 3,502,401 بایت و زمان انقضا 2026-12-03T08:23:36Z است.
- [x] check-runهای commit مستندسازی `1347ecc8a08179e8658a1961bce87563a057e9f8` شامل `build`، `deploy`، `exact-decimal` و `report-build-status` همگی موفق‌اند.
- [!] این موفقیت‌ها تست CI و ساخت artifact را تأیید می‌کنند؛ نصب و نمایش واقعی روی گوشی Android هنوز از طرف کاربر/دستگاه تأیید نشده است.
- [ ] گام بعدی: کاربر APK را از workflow بالا دریافت و نصب کند؛ سپس اسکرین‌شات صفحه ورود، ثبت‌نام و داشبورد را برای بررسی بصری ارسال کند. در صورت امکان عرض‌های 360px و 390px نیز بررسی شوند.
- [x] هیچ تغییری در Supabase Production، RPCهای مالی، Worker یا داده‌های مالی انجام نشد.


## بازگردانی رنگ‌بندی صفحه ورود — ۱۹ نوامبر ۲۰۲۶
- [x] کاربر تأیید کرد فعلاً فقط صفحه ورود/ثبت‌نام با رنگ‌بندی آبی، سفید و طلایی تغییر کند؛ سایر صفحات دست‌نخورده بمانند.
- [x] شاخه کاری مستقل `fix/login-blue-white-gold` از HEAD فعلی `6702a6f5106a7ac9f5e48a85e61da6018f32e8ae` ساخته شد.
- [x] بلوک CSS صفحه ورود از commit تأییدشده `685e1eef2b530e0c565a09a8cfc0962a4a6a01fe` بازیابی می‌شود؛ فقط selectorهای `#authView` و اجزای وابسته را هدف می‌گیرد.
- [x] آزمون رگرسیون صفحه ورود به طرح روشن آبی/سفید/طلایی برمی‌گردد و شناسه کنترل‌های ورود، ثبت‌نام و بازیابی حفظ می‌شوند.
- [x] PR شماره ۱۹ باز است؛ CI مربوط به commit `c57f60cce10f70c646196fb79484e9745ddea328` با نتیجه `success` تکمیل شد.
- [x] در ادامه، پیش‌نمایش موبایلی بازار به‌صورت scoped به `#authView` اضافه شد: کندل‌های BTC از Edge Function موجود `market-data`، قیمت‌های چند ارز از همان gateway، و نوار سه‌ارزی چرخشی.
- [ ] آزمون‌های جدید پیش‌نمایش زنده و بازبینی diff commit تازه باید تکمیل شوند.
- [x] ترتیب راه‌اندازی اصلاح شد: پیش‌نمایش بازار بعد از ساخت `supabaseClient` شروع می‌شود تا درخواست‌های کندل و قیمت از ابتدا قابل اجرا باشند.
- [ ] تبلیغ ثابت معرفی و تبلیغ روزانه قابل مدیریت هنوز پیاده‌سازی نشده‌اند؛ خواندن schema دیتابیس در این نوبت timeout شد، بنابراین هیچ جدول یا دسترسی مدیریتی حدس زده یا ساخته نشده است.
- [ ] پس از ادغام مجاز، APK تازه باید ساخته و ZIP artifact استخراج و SHA-256 آن کنترل شود؛ نصب واقعی روی Android هنوز تأیید نشده است.
- [!] هیچ تغییر Supabase، RPC، Worker، migration یا داده مالی انجام نشده است.


## پیش‌نمایش زنده بازار در موبایل صفحه ورود — ۱۹ نوامبر ۲۰۲۶
- [x] قاب موبایل و نمودار کندل‌استیک کوچک داخل بخش تصویری صفحه ورود اضافه شد؛ داده‌ها از مسیر امن Edge Function موجود `market-data` درخواست می‌شوند.
- [x] نوار سه‌ارزی با چرخش خودکار BTC، ETH، SOL، BNB، XRP و ADA اضافه شد؛ قیمت‌ها از gateway موجود گرفته می‌شوند و داده ساختگی به‌عنوان قیمت واقعی نمایش داده نمی‌شود.
- [x] حالت تاریک برای فرم ورود نیز با selectorهای محدود به `#authView` اضافه شد؛ حالت روشن فعلی حفظ شده است.
- [ ] CI پس از این commit، بررسی بصری موبایل و تأیید عملکرد واقعی gateway در حالت خروج‌کرده هنوز لازم است.
- [ ] بنر ثابت و تبلیغ روزانه مدیرمحور معطل دسترسی خواندنی موفق به schema دیتابیس است؛ در این مرحله هیچ تغییری در Supabase Production انجام نشد.


## ادغام صفحه ورود آبی/سفید/طلایی و آغاز ساخت APK — ۱۹ نوامبر ۲۰۲۶
- [x] با تأیید صریح کاربر، PR شمارهٔ ۱۹ با روش squash ادغام شد: https://github.com/shahram-adim/DigiArz/pull/19
- [x] merge commit شاخهٔ main: `8d1bed4956c5ad3fd34eb572136d0237bf099343`؛ HEAD شاخهٔ main با همین SHA تطبیق داده شد.
- [x] CI پیش از ادغام برای شاخهٔ PR با run `44527138539` و نتیجهٔ `success` تکمیل شد.
- [x] با push به main، workflow ساخت APK با run `44527922677` آغاز شد؛ نتیجهٔ نهایی و artifact هنوز در انتظار است.
- [ ] workflow آزمون‌های Exact Decimal با run `44527922734` و GitHub Pages با run `44527921394` نیز هنگام ثبت این یادداشت در حال اجرا هستند.
- [!] صفحه ورود شامل تم آبی/سفید/طلایی و پیش‌نمایش زنده بازار است؛ سایر صفحات خارج از دامنه این تغییر باقی مانده‌اند.
- [!] بنر معرفی ثابت و تبلیغ روزانه قابل مدیریت از پنل مدیر هنوز پیاده‌سازی نشده‌اند؛ تلاش خواندن schema Supabase مجدداً با connection timeout مواجه شد. هیچ جدول، RLS، RPC، migration یا داده مالی در Production تغییر نکرده است.
- [ ] پس از اتمام build، artifact باید دریافت و محتویات APK و BUILD-INFO و SHA-256 بررسی شود؛ نصب و نمایش واقعی روی گوشی کاربر هنوز تأیید نشده است.


## نتیجه ساخت APK و انتشار وب پس از ادغام PR #19 — ۱۹ نوامبر ۲۰۲۶
- [x] workflow ساخت APK با run `44527922677` برای merge commit `8d1bed4956c5ad3fd34eb572136d0237bf099343` با نتیجهٔ `success` تکمیل شد.
- [x] artifact با نام `DigiArz-Android-debug-APK`، شناسهٔ `14532551419`، حجم ZIP برابر 3,506,268 بایت و انقضای 2026-12-03T12:53:35Z منتشر شد.
- [x] artifact دریافت و استخراج شد؛ شامل `app-debug.apk` با حجم 3,887,508 بایت و `BUILD-INFO.txt` است. صحت ساختار ZIP داخلی APK تأیید شد.
- [x] Build info commit را با merge commit main تطبیق می‌دهد؛ نسخه 1.0.0، run ID 44527922677 و SHA-256 APK برابر `43a40c5dcfb354ff39e7dc1e36cf35ff67d1dfb8b59b8d9cb128f627f7c49717` است.
- [x] Exact Decimal CI برای merge commit با run `44527922734` و نتیجهٔ `success` تکمیل شد.
- [x] اجرای Pages اولیه روی merge commit با run `44527921394` به علت اجرای انتشار بعدی لغو شد؛ اجرای جدید Pages برای commit مستندسازی `35103a53659ae5a74f28d873c3bcf1c26d319ae7` با run `44527984373` و نتیجهٔ `success` تکمیل شد. Exact Decimal CI برای همین commit مستندسازی نیز با run `44527985088` موفق شد.
- [!] بررسی ZIP و Build Info انجام شد؛ امضای Android و نصب/اجرای واقعی روی گوشی کاربر در این محیط تأیید نشده است.
- [ ] گام بعد: کاربر APK را روی Android نصب و صفحه ورود را بررسی کند؛ در صورت خطا screenshot یا متن خطا ارسال شود.
- [!] تبلیغات ثابت و روزانهٔ مدیرمحور همچنان باقی است و به خواندن schema و الگوی مجوزهای Supabase نیاز دارد؛ هیچ تغییر Production دیتابیس در این مرحله انجام نشده است.

## بازطراحی واقعی چیدمان صفحه ورود — ۱۹ نوامبر ۲۰۲۶
- [x] وضعیت واقعی main پیش از تغییر بررسی شد: HEAD برابر `fd275acbff1a1c57583bc9562cd62b24f3a3fbb0`؛ PR باز دیگری برای بازطراحی ورود وجود نداشت.
- [x] شاخهٔ مستقل `feat/login-screen-premium-layout` از همین HEAD ساخته شد؛ main تغییر نکرده است.
- [x] به صفحه ورود یک نوار معرفی برند و بازار زنده، سه شاخص کوتاه پلتفرم، و نوار کنترل تم روشن/تاریک اضافه شد.
- [x] چیدمان دسکتاپ و موبایل صفحه ورود بازآرایی شد؛ بخش بازار زنده، مزایا و فرم ورود در یک ترکیب بصری منسجم قرار گرفتند.
- [x] دکمهٔ تغییر تم در خود صفحه ورود به `applyTheme()` متصل شد و برچسب/آیکون آن با تم فعال هماهنگ می‌شود.
- [x] تمام تغییرات CSS جدید به صفحه ورود محدودند؛ شناسه‌های فرم ورود، ثبت‌نام، بازیابی رمز و پیش‌نمایش بازار حفظ شدند.
- [ ] آزمون CI، بررسی diff و ساخت APK هنوز باید انجام شوند؛ هیچ تغییری روی main یا Supabase Production اعمال نشده است.
- [!] تبلیغ روزانهٔ قابل مدیریت از پنل مدیر هنوز جداگانه نیازمند طراحی/تأیید ساختار داده و مجوزهاست؛ این تغییر UI هیچ جدول، RLS یا RPC جدیدی ایجاد نکرده است.
- گام بعد: اجرای CI و بازبینی PR؛ پس از تأیید، انتشار APK جدید و تست واقعی روی Android.


## ثبت وضعیت واقعی ادغام و ساخت APK — ۱۹ نوامبر ۲۰۲۶
- [x] وضعیت زندهٔ مخزن تأیید شد: شاخهٔ پیش‌فرض `main` و آخرین کامیت کد پیش از این ثبت وضعیت `9f80be997621ab5c60487fb7f29a0e18042441ab` است.
- [x] PR شمارهٔ ۲۰ با وضعیت `closed` و `merged=true` تأیید شد؛ merge commit برابر `9f80be997621ab5c60487fb7f29a0e18042441ab` است.
- [x] اجرای ساخت APK با run ID `44532653703` برای همین merge commit با نتیجهٔ `success` تکمیل شد؛ تمام گام‌های job از جمله `Build installable debug APK` و `Upload APK artifact` موفق‌اند.
- [x] Artifact با نام `DigiArz-Android-debug-APK`، شناسهٔ `14534407684`، اندازهٔ ZIP برابر 3,509,230 بایت و digest ثبت‌شدهٔ GitHub برابر `sha256:1929ed0569a478aa3a4be601bb33bec15ec30e198be2560e9a0d50bb6995feca` است؛ انقضا `2026-12-03T13:23:00Z`.
- [x] اجرای آزمون‌های Exact Decimal با run ID `44532653712` با نتیجهٔ `success` تکمیل شد؛ تمام گام‌های job از جمله آزمون‌های PostgreSQL موقت، Market/Limit، Stop-Limit، TP-SL و رقابت‌های هم‌زمان موفق‌اند.
- [!] این نتایج ساخت و CI را تأیید می‌کنند، نه نصب و اجرای APK روی گوشی کاربر؛ آزمایش واقعی Android هنوز منتظر بازخورد/تصویر کاربر است.
- [ ] گام بعد: نصب همین APK روی Android و بررسی بصری صفحهٔ ورود، ثبت‌نام و بازیابی رمز؛ در صورت بروز ایراد، ثبت تصویر یا متن خطا و اصلاح محدود به همان مورد.
- [!] در این مرحله هیچ تغییری در Supabase Production، schema، RPC مالی، Worker، migration یا داده‌های مالی انجام نشده است.
- [!] این ثبت وضعیت، یادداشت‌های قدیمی‌تر انتهای فایل را که PR #20 را ادغام‌نشده یا ساخت APK را در انتظار نشان می‌دادند، با نتیجهٔ واقعی و نهایی تکمیل می‌کند.


## طراحی و پیاده‌سازی تبلیغ روزانه تصویری — ۱۹ نوامبر ۲۰۲۶
- [x] وضعیت مبنا پیش از تغییر بررسی شد: آخرین commit ثبت‌شده روی main برابر `c11f4a7b342ebb452f81a02fc3b4fbe97255480a` است؛ تغییرات فقط روی شاخه مستقل `feat/admin-daily-image-ad` انجام می‌شوند.
- [x] نیازمندی کاربر ثبت شد: تبلیغ روزانه شامل عنوان، متن و تصویر باشد؛ هیچ لینک یا رفتار کلیکی نداشته باشد.
- [x] UI نمایش تبلیغ برای صفحه ورود و داشبورد اضافه شد؛ تصویر و متن با DOM امن نمایش داده می‌شوند و عنصر تبلیغ لینک نیست.
- [x] پنل مدیر ارشد برای بارگذاری تصویر JPG/PNG/WebP تا ۳ مگابایت، ثبت تبلیغ ۲۴ ساعته، فعال/غیرفعال‌سازی و حذف تبلیغ اضافه شد.
- [x] ماژول `src/daily-ads.js` و آزمون syntax/رفتار غیرقابل‌کلیک به `tests/index-syntax.test.js` اضافه شدند.
- [x] Service Worker به cache نسخه v57 ارتقا یافت و فایل جدید در پوسته آفلاین precache می‌شود.
- [x] بررسی فقط‌خواندنی Supabase در این مرحله: ۲۲ جدول عمومی؛ جدول `daily_ads` وجود ندارد؛ هیچ Storage bucket فعالی در فهرست `storage.buckets` برنگشت. تابع عمومی `public.is_current_user_super_admin()` برای نقش authenticated قابل اجراست و در طرح RLS استفاده می‌شود.
- [x] فایل طرح SQL در `supabase/drafts/daily_ads_and_storage.sql` ثبت شد: جدول، RLS، مجوزهای صریح Data API، bucket عمومی تصاویر و محدودیت upload/delete به مدیر ارشد.
- [!] به‌دلیل تغییر Supabase در ۲۰۲۶، جدول جدید در public نباید با فرض auto-exposure ساخته شود؛ طرح SQL مجوزهای Data API را صریحاً تعریف می‌کند.
- [!] فایل SQL عمداً در `supabase/drafts` باقی مانده است؛ هیچ migration، جدول، policy، bucket یا داده‌ای روی Supabase Production اعمال نشده است.
- [ ] اجرای CI، بازبینی diff و تأیید اینکه build وب/APK با ماژول جدید موفق است، در انتظار است.
- [ ] پس از CI و بازبینی، اجرای SQL روی Supabase Production فقط با تأیید جداگانه کاربر انجام می‌شود؛ سپس تبلیغ از پنل مدیر قابل استفاده خواهد بود.
- [!] بنر معرفی ثابت فعلی صفحه ورود (`auth-top-banner`) و اعلان بازار داشبورد موجودند و در این شاخه تغییر داده نشده‌اند؛ این PR فقط قابلیت تبلیغ روزانه تصویری را اضافه می‌کند.


### اصلاح پس از اولین اجرای CI — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای اول workflow شماره `44541310349` بررسی شد: ۵۰ تست از ۵۲ تست موفق بود؛ دو شکست هر دو از آزمون قدیمی Service Worker بودند که هنوز تعداد فایل‌های پوسته را ۹ و cache قبلی را تا v55 انتظار داشت.
- [x] آزمون Service Worker با نسخه v57 هماهنگ شد: تعداد فایل‌ها ۱۰، precache ماژول `src/daily-ads.js` و حذف cache قدیمی v56 نیز بررسی می‌شود.
- [x] اجرای مجدد CI پس از این اصلاح با run `44541617563` موفق شد؛ جزئیات نتیجه در بخش «نتیجه CI و بازبینی PR تبلیغ روزانه» ثبت شده است.

### نتیجه CI و بازبینی PR تبلیغ روزانه — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای مجدد workflow با run ID `44541617563` روی آخرین commit شاخه، `f15ad7d90367ffbe831ba74b2d67f5fe76182278`، با نتیجهٔ `success` تکمیل شد.
- [x] هر ۴۳ مرحلهٔ job با موفقیت پایان یافت؛ مرحلهٔ اجرای `node --test tests/*.test.js` و مراحل PostgreSQL موقت/ایزوله نیز موفق بودند.
- [x] دو انتظار قدیمی Service Worker در تست‌ها اصلاح شده‌اند: تعداد فایل‌های precache برابر ۱۰، حضور `src/daily-ads.js` و پاک‌سازی cache نسخهٔ v56.
- [x] مقایسهٔ شاخه با `main` نشان داد ۹ commit جلوتر و صفر commit عقب‌تر است؛ تغییرات به ۷ فایل محدودند: وضعیت پروژه، index، ماژول تبلیغ، طرح SQL در drafts، Service Worker و دو فایل آزمون.
- [x] بازبینی کد تبلیغ و طرح SQL انجام شد: نمایش عمومی فقط تبلیغ فعال در بازهٔ زمانی؛ مدیریت ردیف‌ها و بارگذاری/حذف تصویر محدود به super-admin از طریق RLS؛ تصویر عمومی و بدون anchor یا href در UI.
- [x] هیچ review thread یا review ثبت‌شده‌ای برای PR وجود ندارد.
- [!] workflow موفق، آزمون‌های CI را تأیید می‌کند؛ build/deploy وب یا APK و نصب واقعی Android از این اجرای PR نتیجه‌گیری نمی‌شود.
- [!] PR شمارهٔ ۲۱ همچنان Draft و ادغام‌نشده است. هیچ SQL، جدول، policy، bucket یا داده‌ای روی Supabase Production اعمال نشده است.
- [ ] گام بعدی: تصمیم جداگانهٔ کاربر برای آماده‌کردن PR جهت ادغام؛ اجرای SQL روی Supabase Production نیز فقط با مجوز صریح و رعایت شرط پشتیبان کامل و قابل‌بازیابی انجام می‌شود.


## نتیجهٔ ادغام تبلیغ روزانه — ۱۹ نوامبر ۲۰۲۶
- [x] با تأیید صریح کاربر، PR شمارهٔ ۲۱ با روش squash در شاخهٔ `main` ادغام شد: https://github.com/shahram-adim/DigiArz/pull/21
- [x] GitHub ادغام موفق را گزارش کرد؛ SHA کامیت squash برابر `56e4569692345d0a8f18f7bec4b8a4e3858b06bf` است.
- [x] CI روی head پیش از ادغام، `97df5f51bc9a0fb9030ef17862ec67c3e6b9e591`، با run ID `44542093572` و نتیجهٔ `success` تکمیل شد؛ هر ۴۳ مرحله موفق بودند.
- [x] PR پیش از ادغام Ready for review بود؛ هیچ review یا review thread ثبت نشده بود و مقایسهٔ شاخه با main برابر ۱۱ commit جلوتر و صفر عقب‌تر بود.
- [!] این ادغام فقط کد برنامه و فایل draft SQL را وارد main کرد؛ SQL روی Supabase Production اجرا نشده و جدول `daily_ads` و Storage bucket هنوز ایجاد نشده‌اند.
- [!] CI موفق به معنی deploy نهایی، ساخت APK جدید، یا نصب و آزمایش روی Android نیست.
- [ ] گام بعدی: بررسی CI و ساخت APK پس از ادغام؛ سپس برای اجرای SQL و ایجاد جدول/bucket در Supabase Production، تأیید جداگانهٔ کاربر اخذ شود.


## تأیید نهایی پس از ادغام تبلیغ روزانه و بررسی مانع بکاپ — ۱۹ نوامبر ۲۰۲۶
- [x] HEAD شاخه main بررسی شد: `3d250b8579a5b68809b12bc49d5eb322e600de55`.
- [x] اجرای ساخت APK پس از ادغام PR #21 با run `44542611200` و نتیجه success تأیید شد.
- [x] Artifact با نام `DigiArz-Android-debug-APK`، شناسه `14538493781`، حجم ZIP برابر 3,513,866 بایت و SHA-256 برابر `029baa0b03c25fe10f9e380bd87914244b9c98cba6f0dfc59157ca7d972a9598` ثبت شد؛ انقضا 2026-12-03T14:21:38Z.
- [x] آزمون Exact Decimal پس از ادغام با run `44542670717` و نتیجه success تأیید شد.
- [x] انتشار GitHub Pages پس از ادغام با run `44542670453` و نتیجه success تأیید شد.
- [x] طرح SQL تبلیغات و ماژول `src/daily-ads.js` در main بازخوانی شدند؛ مسیر فایل تصویر در کد با bucket و قید مسیر SQL تطبیق دارد.
- [!] ابزارهای متصل Supabase در این نشست endpoint مدیریت بکاپ را ارائه نمی‌کنند؛ هیچ بکاپ کامل/قابل‌بازیابی از طریق ابزارها ایجاد یا تأیید نشد. مستندات رسمی Supabase وجود Management API برای فهرست‌کردن بکاپ‌ها را تأیید می‌کند، اما دسترسی لازم و ابزار فراخوانی آن در اتصال فعلی حاضر نیست.
- [!] هیچ SQL، migration، جدول، policy یا bucket روی Supabase Production اجرا نشد. کد تبلیغات در main است، اما تا تأیید بکاپ امن، قابلیت تبلیغ در محیط اصلی فعال‌شدنی نیست.
- [!] موفقیت Build/CI/Pages به معنی نصب یا آزمایش APK روی گوشی Android کاربر نیست.
- گام بعد: پس از فراهم‌شدن بکاپ دیتابیس قابل‌بازیابی و حفاظت جداگانه از اشیای Storage، اجرای migration تبلیغات و آزمون مجوزهای super-admin و نمایش عمومی.


## پیاده‌سازی واقعی سه تم DigiArz — ۱۹ نوامبر ۲۰۲۶
- [x] پیش از تغییر، وضعیت main، PRهای #22 و #23، شاخه‌های موجود و کد واقعی پوسته بررسی شدند؛ تغییر فقط روی شاخه مستقل feat/three-theme-system انجام شده است.
- [x] سه گزینه واقعی «روشن»، «تاریک» و «لوکس شیشه‌ای» به تنظیمات پوسته اضافه شدند؛ کنترل بالای صفحه و کنترل صفحه ورود نیز با چرخه سه‌حالته کار می‌کنند.
- [x] انتخاب هر تم در localStorage با کلید digiArzTheme ذخیره و در بارگذاری بعدی بازیابی می‌شود؛ مقدارهای قدیمی light و dark بدون مهاجرت یا reset حفظ می‌شوند.
- [x] تم لوکس با پالت سرمه‌ای/آبی نفتی، آبی فیروزه‌ای، طلایی شامپاینی، پنل‌های شیشه مات، مرزهای ظریف و سایه‌های نرم در صفحه ورود و اجزای اصلی برنامه اعمال شده است.
- [x] برای نمودارهای موجود رنگ پس‌زمینه، متن و grid متناسب با هر سه تم تنظیم می‌شود؛ مسیر قیمت زنده و منطق معاملات تغییر نکرده‌اند.
- [x] fallback برای مرورگر فاقد backdrop-filter و رعایت prefers-reduced-motion اضافه شد؛ چیدمان انتخاب تم در موبایل واکنش‌گراست.
- [x] تست رگرسیون برای سه گزینه، کلاس تم لوکس، ذخیره‌سازی، سازگاری مقادیر قدیمی، fallback شیشه‌ای و کاهش حرکت اضافه شد.
- [!] تغییر فقط در شاخه مستقل است؛ هنوز CI و بازبینی نهایی GitHub اجرا/تأیید نشده و هیچ ادغامی در main انجام نشده است.
- [!] هیچ فایل migration، schema، RPC، تنظیم Auth یا داده‌ای در Supabase Production تغییر نکرده است.
- گام بعد: اجرای CI روی PR، رفع هر شکست و بررسی diff؛ ادغام فقط پس از تأیید صریح کاربر.


## نتیجهٔ ادغام تم سوم لوکس — ۱۹ نوامبر ۲۰۲۶
- [x] با تأیید صریح کاربر، PR شمارهٔ ۲۴ با روش squash در شاخهٔ main ادغام شد: https://github.com/shahram-adim/DigiArz/pull/24
- [x] GitHub ادغام موفق را گزارش کرد؛ PR بسته و merged است. SHA کامیت ادغام: f4458ac1a31109794b5e5d8dab8a0a046111569f.
- [x] آخرین head پیش از ادغام برابر 8735c2494ad5a3b153595d4544f7022b3795ca83 بود؛ PR قابل ادغام و غیر Draft بود.
- [x] اجرای CI روی آخرین head پیش از ادغام، run شمارهٔ 44552009871، با نتیجهٔ success تکمیل شد.
- [x] فایل index، تست‌های رگرسیون سه تم و این فایل وضعیت در PR تغییر کرده بودند؛ تغییرات Production در Supabase صفر است.
- [!] موفقیت CI روی PR به‌تنهایی اثبات ساخت APK جدید، انتشار وب یا نصب/آزمایش روی گوشی Android نیست.
- گام بعد: بررسی اجرای workflowهای پس از ادغام روی main و در صورت وجود، تأیید build و انتشار؛ هیچ تغییری در Supabase Production بدون تأیید جداگانه انجام نشود.

- [x] پس از ادغام، GitHub Pages روی commit ثبت وضعیت `09ecd7753749fb10f61d5f3ed85c7902ec56b78e` با run شمارهٔ `44552530581` و نتیجهٔ success build و deploy شد.
- [x] آزمون‌های Exact Decimal روی commit ادغام `f4458ac1a31109794b5e5d8dab8a0a046111569f` با run شمارهٔ `44552473905` و نتیجهٔ success تکمیل شدند؛ آزمون‌های browser integration، PostgreSQL arithmetic، Market/Limit، Stop-Limit، TP-SL و رقابت‌های هم‌زمان موفق بودند.
- [!] ساخت APK پس از ادغام با run شمارهٔ `44552473513` آغاز شده است؛ مراحل آماده‌سازی Capacitor و Android موفق‌اند، اما مرحلهٔ Gradle build هنوز در حال اجراست و artifact هنوز منتشر نشده است. این مورد تا تأیید نتیجهٔ نهایی باز می‌ماند.
- [!] اجرای مجدد Exact Decimal روی commit مستندسازی `09ecd7753749fb10f61d5f3ed85c7902ec56b78e` با run شمارهٔ `44552531392` هنگام ثبت این یادداشت هنوز در حال اجرا بود.

- [x] نتیجهٔ نهایی APK پس از ادغام: workflow شمارهٔ `44552473513` روی main و commit ادغام `f4458ac1a31109794b5e5d8dab8a0a046111569f` با conclusion برابر success پایان یافت؛ همهٔ ۱۴ مرحله از جمله Gradle build، ثبت provenance و upload artifact موفق شدند.
- [x] Artifact با نام `DigiArz-Android-debug-APK` و شناسهٔ `14543883204` ساخته شد؛ حجم ZIP برابر 3,516,563 بایت، SHA-256 برابر `1b771edb0ee5e7a5e188f2aa7bcffe11df96bd16d5e6276439f2983c81688583` و انقضا `2026-12-03T15:15:44Z` است.
- [x] محتوای ZIP بررسی شد: فایل `app-debug.apk` با حجم 3,897,200 بایت و `BUILD-INFO.txt` وجود دارند. SHA-256 فایل APK برابر `50ccfcac17653cbfcb47b4fca99864c1c87f216c0ab523fdb2f88d48aab80897` است. مشخصات build: package version 1.0.0، ref برابر main.
- [x] اجرای دوم Exact Decimal روی commit ثبت وضعیت `09ecd7753749fb10f61d5f3ed85c7902ec56b78e` با run شمارهٔ `44552531392` نیز success شد.
- [!] APK با موفقیت ساخته و artifact آن دانلود و محتویاتش بررسی شده است؛ هنوز روی گوشی Android کاربر نصب یا آزمایش نشده است.


## بازطراحی صحنه سه‌بعدی صفحه ورود — ۱۹ نوامبر ۲۰۲۶
- [x] وضعیت مبنا پیش از تغییر بررسی شد: شاخه `main` روی commit `b873fb22be5a5a6db2ca6a4fe0e38372f9f238f4` بود؛ تغییرات فقط در شاخه مستقل `feat/login-hero-premium-visual` انجام می‌شوند.
- [x] صحنه صفحه ورود بازطراحی شد: کره زمین SVG با گرادیان، سایه کروی، خطوط طول و عرض و حلقه‌های مداری مستقل از موبایل قرار گرفت تا پشت بدنه گوشی پنهان نشود.
- [x] قاب موبایل با فریم فلزی، لبه‌های جانبی، شیشه تیره، عمق و سایه طبیعی اضافه شد؛ چیدمان موبایل واکنش‌گراست.
- [x] سکه‌های شناور BTC/ETH/BNB و ردیف دارایی‌های متحرک از لوگوهای تصویری CoinCap استفاده می‌کنند؛ fallback متنی فقط در صورت شکست بارگذاری تصویر نمایش داده می‌شود.
- [x] نمودار کوچک صفحه ورود از وابستگی مستقیم به Lightweight Charts جدا شد و کندل‌های واقعی ۵ دقیقه‌ای را با SVG بومی رسم می‌کند؛ در صورت نبود داده، پیام وضعیت به‌جای پنل خالی نمایش داده می‌شود.
- [x] منبع کندل و قیمت همچنان دروازه بازار DigiArz از Supabase است؛ هیچ تغییری در مسیر قیمت‌گذاری معاملات یا منطق مالی ایجاد نشده است.
- [x] نسخه cache پوسته Service Worker به v58 ارتقا یافت تا فایل صفحه ورود به‌روزرسانی‌شده روی دستگاه‌های دارای cache قدیمی نمایش داده شود.
- [x] آزمون‌های رگرسیون برای صحنه، لوگوهای تصویری و نمودار SVG افزوده/به‌روزرسانی شدند.
- [!] تغییرات هنوز روی شاخه مستقل‌اند؛ تا پایان اجرای CI، بازبینی diff و ساخت APK جدید، ادغام در main انجام نمی‌شود.
- [!] هیچ تغییر دیتابیس، RPC، migration، Storage، تنظیمات Auth یا داده‌ای در Supabase Production انجام نشده است.
- گام بعد: اجرای کامل `node --test tests/*.test.js`، workflowهای CI، بازبینی PR و ساخت APK؛ سپس ارائه نتیجه و درخواست تأیید جداگانه برای ادغام.


### اصلاح آزمون cache پس از اجرای اول CI — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای PR #26 نشان داد ۵۴ تست موفق و فقط آزمون activation مربوط به Service Worker ناموفق بود؛ علت این بود که فهرست cacheهای قدیمی در harness تست هنوز v57 را شبیه‌سازی نمی‌کرد، با اینکه انتظار پاک‌سازی v57 به‌روزرسانی شده بود.
- [x] فهرست cacheهای harness به v57 هم گسترش یافت؛ منطق Service Worker و کد برنامه تغییری نکرد.
- [ ] اجرای مجدد CI برای تأیید اصلاح در انتظار است.


### نتیجه اجرای مجدد CI برای PR #26 — ۱۹ نوامبر ۲۰۲۶
- [x] پس از اصلاح fixture کش، workflow با run ID `44589241911` روی commit `e2fae7db30729339e64032aebc796ec7948ac133` با نتیجهٔ `success` پایان یافت.
- [x] تمام مراحل ۲۴گانه موفق شدند؛ از جمله `node --test tests/*.test.js)، PostgreSQL arithmetic، rehearsal افزایش دقت، تست‌های RPC/worker و رقابت‌های هم‌زمان Limit، TP-SL و Stop-Limit.
- [x] خطای اجرای اول صرفاً از fixture آزمون cache بود؛ در کد Service Worker و برنامه نیازی به اصلاح اضافی نبود.
- [!] PR #26 هنوز Draft و ادغام‌نشده است؛ تغییرات روی main و نسخه منتشرشده قرار نگرفته‌اند.
- [ ] گام بعد: دریافت تأیید صریح کاربر برای آماده‌سازی/ادغام PR؛ پس از ادغام، workflow ساخت APK و انتشار وب را جداگانه بررسی و نتیجه را ثبت کن.



## نتیجه ادغام صحنه سه‌بعدی صفحه ورود — ۱۹ نوامبر ۲۰۲۶
- [x] با تأیید صریح کاربر، PR شمارهٔ ۲۶ با روش squash در شاخهٔ `main` ادغام شد: https://github.com/shahram-adim/DigiArz/pull/26
- [x] GitHub ادغام موفق را تأیید کرد؛ commit نهایی `b3a4f7eb0a0c854eea0627678f4b209d0aeb4a67` است و HEAD شاخهٔ main نیز همین commit شد.
- [x] PR بسته و merged است؛ تغییرات شامل صحنه کره زمین مستقل، قاب موبایل فلزی، لوگوهای تصویری BTC/ETH/BNB، نمودار زنده SVG و cache نسخهٔ v58 هستند.
- [x] CI روی شاخهٔ PR پس از اصلاح fixture با run شمارهٔ `44589241911` و نتیجهٔ success تکمیل شد؛ تمام ۲۴ مرحله موفق بودند. Exact Decimal روی head نهایی PR نیز با run شمارهٔ `44589595709` موفق شد.
- [x] workflowهای پس از ادغام روی main آغاز شدند: Android APK با run `44589924278`، Exact Decimal با run `44589924247` و GitHub Pages با run `44589923555`.
- [!] هنگام ثبت این یادداشت، build APK و Exact Decimal در حال اجرا و Pages در صف انتظار هستند؛ نتیجهٔ نهایی و artifact APK هنوز تأیید نشده‌اند.
- [!] هیچ schema، migration، RPC، Auth، کیف پول یا داده‌ای در Supabase Production تغییر نکرده است.
- [ ] گام بعد: بررسی نتیجهٔ نهایی هر سه workflow روی main؛ در صورت موفقیت APK، دریافت شناسه و مشخصات artifact و ثبت نتیجه در همین فایل. نصب و آزمایش واقعی روی گوشی Android همچنان نیازمند کاربر است.



## نتیجه نهایی انتشار APK پس از ادغام PR #26 — ۱۹ نوامبر ۲۰۲۶
- [x] workflow اندروید روی commit ادغام‌شده `b3a4f7eb0a0c854eea0627678f4b209d0aeb4a67` با run شمارهٔ `44589924278` با نتیجهٔ success تکمیل شد.
- [x] فایل APK با موفقیت ساخته و به‌عنوان Artifact بارگذاری شد: `DigiArz-Android-debug-APK`، حجم 3,520,541 بایت (حدود 3.52 MB).
- [x] شناسهٔ Artifact: `14563841548`؛ SHA-256: `da073c5f35392764e7d175345961e2e5641a40e27d0aa74013eea89e1f7587b4`؛ زمان انقضای Artifact: `2026-12-03T18:39:53Z`.
- [x] آزمون‌های Exact Decimal روی commit ادغام‌شده با run شمارهٔ `44589924247` موفق شدند.
- [x] انتشار GitHub Pages روی commit ادغام‌شده با run شمارهٔ `44589923555` موفق شد.
- [!] APK از نوع Debug است؛ هنوز نصب و اجرای واقعی روی دستگاه Android کاربر تأیید نشده است. این Artifact از صفحهٔ run مربوط به APK قابل دریافت است.
- [ ] گام بعد: کاربر APK را از GitHub Actions دریافت و روی گوشی نصب کند؛ سپس ورود، نمایش کره و موبایل، لوگوها و نمودار بازار بررسی شوند. هر ایراد مشاهده‌شده جداگانه ثبت و اصلاح شود.


## بازسازی وفادار صفحه ورود بر اساس تصویر مرجع — ۱۹ نوامبر ۲۰۲۶
- [x] مشکل گزارش‌شده از کاربر: کره زمین به‌تنهایی ناپدید می‌شد؛ طرح قبلی نیز با تصویر مرجع تطابق نداشت.
- [x] تصویر مرجع واقعی approved-login-design.jpg دوباره بررسی شد؛ ترکیب هدف شامل لوگوی طلایی DA و DigiArz، نشان بازار زنده، تیتر سمت چپ، فهرست BTC/ETH/USDT/SOL، کره نورانی، موبایل مورب، سکه‌های طلایی، فرم ورود پایین صفحه و بنر روزانه است.
- [x] شاخهٔ مستقل feat/login-reference-faithful-rebuild از main ساخته شد؛ هیچ تغییری هنوز وارد main نشده است.
- [x] بخش معرفی صفحه ورود و CSS آن در index.html بازسازی شد: طرح تمام‌عرض عمودی، چیدمان دو ستونه معرفی/صحنه، کره SVG بزرگ با visibility و opacity ثابت و بدون انیمیشن شناور، موبایل مورب، سکه‌های فلزی، چهار ردیف رمزارز و فرم سرمه‌ای/طلایی.
- [x] فهرست سمت چپ از دادهٔ ticker زنده برای BTC/ETH/SOL استفاده می‌کند؛ USDT به‌عنوان دارایی پایدار با تغییر ۰٫۰٪ نمایش داده می‌شود. نمودار زنده و قیمت‌های داخل موبایل از منطق قبلی حفظ شده‌اند.
- [x] کنترل‌های ورود، ثبت‌نام، بازیابی رمز عبور و شناسه‌های DOM موجود حفظ شده‌اند؛ هیچ منطق Supabase، کیف پول، سفارش یا معاملات تغییر نکرد.
- [ ] هنوز build/CI و بررسی بصری روی viewport واقعی Android اجرا/تأیید نشده‌اند؛ نتیجه نباید به‌عنوان طرح نهایی تأییدشده تلقی شود.
- [ ] گام بعد: اجرای آزمون‌ها و workflowهای Android/Pages؛ سپس نمایش پیش‌نمایش/نسخه آزمایشی به کاربر برای بررسی روی گوشی. فقط پس از تأیید صریح کاربر PR به main ادغام شود و APK تازه ساخته شود.


### هماهنگ‌سازی آزمون‌های رگرسیون با طرح مرجع جدید — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای PR #27 نشان داد ۵۳ تست از ۵۵ تست موفق‌اند؛ دو شکست صرفاً از matcherهای قدیمی در `tests/index-syntax.test.js` بود که به کلاس‌های حذف‌شدهٔ طرح قبلی (`auth-quick-stats` و `auth-scene` مستقل) وابسته بودند.
- [x] آزمون‌های هدر/بازار به نشان زنده و فهرست چهار دارایی طرح مرجع تغییر کردند؛ آزمون صحنه نیز کره، گوشی و سکه‌های ساختار جدید را مستقیماً بررسی می‌کند.
- [x] اصلاح فقط در فایل تست و روی شاخهٔ مستقل `feat/login-reference-faithful-rebuild` ثبت شد؛ commit: `02e6ba0a921fb0b128b11c847badffca0cb86abc`.
- [ ] اجرای مجدد CI برای تأیید اصلاح هنوز در انتظار نتیجه است؛ تا موفقیت کامل، ساخت APK و ادغام انجام نشود.
- [!] هیچ تغییری در `main`، منطق برنامه، Supabase، ورود، کیف پول یا معاملات ایجاد نشده است.


### نتیجه نهایی اجرای CI پس از اصلاح آزمون‌ها — ۱۹ نوامبر ۲۰۲۶
- [x] اجرای GitHub Actions با شمارهٔ `44594127811` / Run #914 برای commit `577da09fb157307440c85a08b1f55308bb262e84` با نتیجهٔ نهایی `success` تمام شد.
- [x] آزمون‌های exact-decimal و browser integration، PostgreSQL arithmetic، preflight و rollback/lock-timeout، Market/Limit، Stop-Limit، TP-SL، چرخهٔ لغو سفارش و تست‌های race واقعی دو نشست همگی موفق شدند.
- [x] اصلاح دو matcher قدیمی آزمون‌های صفحه ورود اکنون در CI سبز تأیید شد.
- [ ] هنوز build اختصاصی Android/Pages برای این PR و بررسی ظاهری روی دستگاه واقعی کاربر تأیید نشده است؛ این نتیجهٔ CI به‌تنهایی APK یا تطابق پیکسلی با تصویر مرجع را اثبات نمی‌کند.
- [ ] PR #27 همچنان باز است؛ ادغام در main فقط پس از تأیید صریح کاربر مجاز است.


## نتیجه ادغام بازسازی وفادار صفحه ورود — ۱۹ نوامبر ۲۰۲۶
- [x] با تأیید صریح کاربر، PR شمارهٔ ۲۷ با روش squash در شاخهٔ `main` ادغام شد: https://github.com/shahram-adim/DigiArz/pull/27
- [x] GitHub ادغام موفق را تأیید کرد؛ SHA کامیت ادغام: `c627cde5fa5298fd57d5ead7baf3cd4a069db4f3`. PR بسته و merged است.
- [x] آخرین head پیش از ادغام `1b746f81d06f54b5cbc779de9e31c74ac7591ce0` بود. CI کامل Run #914 روی commit کد `577da09fb157307440c85a08b1f55308bb262e84` با نتیجهٔ success تمام شد؛ commit نهایی پیش از ادغام صرفاً ثبت همین نتیجه در فایل وضعیت بود.
- [x] Run #915 با نتیجهٔ success روی commit مستندسازی نهایی اجرا شد.
- [x] تغییرات شامل بازسازی صفحه ورود مطابق تصویر مرجع، کرهٔ SVG پایدار، موبایل مورب، سکه‌ها، فهرست BTC/ETH/USDT/SOL و حفظ کنترل‌های ورود/ثبت‌نام/بازیابی است.
- [!] ساخت APK جدید پس از این ادغام هنوز تأیید نشده است؛ موفقیت CI قبلی به معنی ساخت APK یا تست بصری روی گوشی نیست.
- [!] بررسی بصری روی دستگاه Android کاربر همچنان باز است؛ تطابق پیکسلی با تصویر مرجع ادعا نمی‌شود.
- [x] هیچ migration، schema، RPC، تنظیم Auth، کیف پول یا داده‌ای در Supabase Production تغییر نکرده است.
- گام بعد: بررسی اجرای workflowهای پس از ادغام روی main؛ در صورت موفقیت، ثبت artifact APK و ارائه مسیر دریافت. سپس کاربر نسخه را روی Android نصب و نمایش کره، موبایل، سکه‌ها و فرم ورود را بررسی کند.


## نتیجه نهایی ساخت APK پس از ادغام PR #27 — ۱۹ نوامبر ۲۰۲۶
- [x] workflow اندروید Run #66 با شناسهٔ `44594707273` روی commit ادغام `c627cde5fa5298fd57d5ead7baf3cd4a069db4f3` با نتیجهٔ `success` تکمیل شد.
- [x] تمام مراحل job ساخت اندروید موفق شدند؛ از جمله نصب وابستگی‌ها، آماده‌سازی assets وب، تولید و همگام‌سازی پروژه Android، ساخت Gradle، ثبت provenance و بارگذاری artifact.
- [x] Artifact با نام `DigiArz-Android-debug-APK` و شناسهٔ `14564697948` بارگذاری شد؛ حجم ZIP برابر 3,523,702 بایت و SHA-256 آرشیو برابر `7a16596d2fb6cd3c9d689e4a34b8ce34da734826b50b6d56fae21c5c964a9c3e` است.
- [x] لینک دریافت artifact: https://github.com/shahram-adim/DigiArz/actions/runs/44594707273 (اعتبار تا 2026-12-03T19:07:04Z).
- [!] فایل APK از نوع Debug است؛ هنوز نصب و اجرای واقعی روی دستگاه Android کاربر و بررسی بصری کره، موبایل، سکه‌ها و فرم ورود تأیید نشده است.
- [x] هیچ تغییر تازه‌ای در Supabase Production انجام نشد.
- [ ] گام بعد: کاربر artifact را از صفحهٔ اجرای workflow دانلود، ZIP را استخراج و `app-debug.apk` را نصب کند؛ سپس نتیجهٔ نصب و تصویر صفحه ورود را برای بررسی ظاهری گزارش دهد.


## انتشار لینک مستقیم APK — ۱۹ نوامبر ۲۰۲۶
- [x] workflow اندروید Run #67 با شناسهٔ `44596189517` روی commit `0b640b8538283ff3bf899d52257a5b4655a7b6a5` با نتیجهٔ نهایی `success` تکمیل شد.
- [x] تمام مراحل ساخت موفق شدند: Gradle build، ثبت provenance، بارگذاری artifact و انتشار مستقیم APK در GitHub Releases.
- [x] Release با تگ `android-debug-67` و عنوان `DigiArz Android Debug APK (Build 67)` ایجاد شد: https://github.com/shahram-adim/DigiArz/releases/tag/android-debug-67
- [x] فایل مستقیم `app-debug.apk` با حجم 3,905,016 بایت و نوع `application/vnd.android.package-archive` منتشر شد.
- [x] لینک مستقیم تأییدشده: https://github.com/shahram-adim/DigiArz/releases/download/android-debug-67/app-debug.apk
- [!] این APK از نوع Debug/test است و هنوز نصب و اجرای واقعی آن روی گوشی Android کاربر تأیید نشده است.
- [x] هیچ تغییری در Supabase Production انجام نشد.
- [ ] گام بعد: نصب APK روی Android و بررسی بازشدن برنامه، ورود و نمایش صحیح صحنهٔ صفحه ورود؛ هر ایراد مشاهده‌شده جداگانه ثبت شود.


## پایش شبانهٔ Auth/pg_cron و تطبیق schedule زنده — ۲۰ نوامبر ۲۰۲۶
- [x] وضعیت تازهٔ GitHub بررسی شد: HEAD پیش از این ثبت `b59a85370ffff91447629d4bbfaf77ada5797b96` بود. Exact Decimal روی main با run `44596513481` و GitHub Pages با run `44596512278` هر دو success هستند.
- [x] APK آزمایشی مستقیم Build 67 با run `44596189517` موفق شد؛ Release `android-debug-67` و لینک مستقیم آن ثبت شده‌اند. این فایل Debug است و نصب واقعی روی Android هنوز تأیید نشده است.
- [x] PR #30 با عنوان بازطراحی یکپارچهٔ UI همچنان Draft و ادغام‌نشده است؛ head برابر `30dac3a0271148a9cb6103188b35bbfb5bc9bd13`، 18 commit جلو، 7 فایل تغییرکرده، 580 addition و 5 deletion. Exact Decimal برای head آن با run `44617266637` موفق است؛ اجرای Android/Pages برای همین head در snapshot حاضر دیده نشد. هیچ ادغامی انجام نشد.
- [x] Supabase همچنان `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است. Health Advisor بدون یافته؛ Security: 15 جدول RLS فعال بدون policy، 2 تابع SECURITY DEFINER قابل اجرا برای anon، 23 برای authenticated و 1 هشدار حفاظت رمزهای افشاشده؛ Performance: 9 FK بدون ایندکس پوششی، 11 هشدار RLS initplan و 7 ایندکس استفاده‌نشده.
- [!] snapshot 24 ساعتهٔ `cron.job_run_details` (حدود 2026-11-19 23:05 UTC):
  - job 13: 67 موفق، 73 ناموفق؛ تمام 73 مورد startup timeout؛ آخرین موفقیت 23:00:00Z و آخرین شکست 22:31:27Z.
  - job 14: 563 موفق، 136 ناموفق؛ 106 startup timeout و 30 statement timeout؛ median اجرای موفق 19.66 ثانیه؛ آخرین موفقیت 23:01:16Z و آخرین شکست 22:31:41Z.
  - job 17: 74 موفق، 67 ناموفق؛ تمام 67 مورد startup timeout؛ آخرین موفقیت 23:05:00Z و آخرین شکست 21:55:10Z.
- [!] در unified logs همان بازهٔ 24 ساعته، 640 رویداد `could not accept SSL connection: Connection reset by peer`، تعداد 106 رویداد `EOF detected`، تعداد 226 رویداد `canceling statement due to statement timeout` و 23 رویداد PgBouncer `connect timeout` دیده شد. startup timeout هم‌زمان در چند job دیگر (از جمله 2، 3، 4، 8، 9، 11، 12، 15، 16 و 18) نیز ثبت شده است. این‌ها شمارش رویدادهای log هستند و لزوماً معادل اجرای یکتای cron نیستند.
- [!] خطاهای SSL و startup در چند job مستقل، فرضیهٔ اختلال گسترده‌تر در اتصال/پاسخ‌گویی PostgreSQL را تقویت می‌کنند؛ اما علت host-level یا resource bottleneck اثبات نشده است. timeoutهای providerهای بازار نیز جداگانه ثبت شده‌اند و نباید بدون شواهد به Auth نسبت داده شوند.
- [x] snapshot لحظه‌ای `pg_stat_activity` فقط 7 backend (2 active، 4 idle و 1 با state تهی) از سقف `max_connections=60` نشان داد؛ این snapshot کوتاه‌مدت، فشار گذرای ساعاتی قبل را رد نمی‌کند.
- [!] زمان‌بندی زنده با منبع local تفاوت دارد: job 14 اکنون `1-59/10 * * * *` است، ولی migration محلی `20261117130000...` مقدار `* * * * *` را ثبت می‌کند. همچنین remote version `20261116205451` است و source file با همین نسخه در migrations محلی موجود نیست. جزئیات در `supabase/MIGRATION_RECONCILIATION.md` ثبت شد.
- [!] inventory مهاجرت هنوز 52 نسخهٔ اعمال‌شده در Supabase در برابر 40 فایل محلی، 14 source مفقود، 20 timestamp متفاوت و 2 فایل local-only را نشان می‌دهد. اجرای `supabase db push` همچنان ممنوع است.
- [x] هیچ migration، تابع، grant، policy، cron schedule، index، سفارش، معامله، رزرو، موجودی، کیف پول یا سابقهٔ مالی در Production تغییر نکرد. تمام پرس‌وجوهای Supabase فقط‌خواندنی بودند.
- [ ] گام بعد: منشأ تغییر schedule job 14 را از audit/deployment record معتبر بازیابی کن؛ سپس drift را فقط در منبع و PostgreSQL 17 دورریختنی reconciliate کن. هم‌زمان شواهد SSL reset و startup timeout را با Supabase Support و resource metrics تطبیق بده؛ تا اثبات علت، تابع/timeout/cron Production را تغییر نده.

## بازبینی مجوز دو RPC عمومی بازار — ۲۰ نوامبر ۲۰۲۶

- [x] آخرین وضعیت واقعی main پیش از این بررسی خوانده شد: `af0022d2ee887fe101a2403b9d7d2c8f0b1fad4b`؛ فایل وضعیت، ماتریس QA، ساختار UI و وضعیت Supabase بازخوانی شدند.
- [x] Supabase در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ ۲۲ جدول عمومی، ۵۲ migration ثبت‌شده، ۸ Edge Function فعال و صفر Development Branch مشاهده شد.
- [x] Security Advisor snapshot در `2026-11-20T10:58:49Z`: ۱۵ جدول RLS-enabled بدون policy، دو تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ تابع قابل اجرا برای authenticated و هشدار غیرفعال‌بودن leaked-password protection.
- [x] بدنه و ACL زندهٔ `get_admin_market_listings()` و `get_exchange_discovered_market_assets()` با `pg_get_functiondef` و `has_function_privilege` بررسی شد. هر دو `STABLE SECURITY DEFINER` با `search_path` خالی و مالک postgres هستند؛ شمارش catalog با Advisor هم‌خوان بود.
- [x] هر دو تابع فقط metadata عمومی بازار/کشف دارایی را می‌خوانند؛ هیچ جدول کاربر، کیف پول، سفارش، معامله یا تراکنشی در بدنه آن‌ها دیده نشد. migrationهای متناظر صریحاً PUBLIC را revoke و anon/authenticated را grant می‌کنند.
- [x] محل فراخوانی در `index.html` بررسی شد: صفحه عمومی بازار از `loadFeaturedMarketAssets()` هر دو RPC را درخواست می‌کند؛ خروجی کشف‌شده با `catalogOnly: true` صرفاً نمایشی است و جفت معاملاتی ایجاد نمی‌کند. بنابراین anon برای این دو مسیر فعلی UI یک دسترسی عمومیِ موردنیاز است؛ revoke کورکورانه می‌تواند صفحه بازار را خراب کند.
- [x] گزارش تفصیلی در `docs/SECURITY_REVIEW_2026-11-20.md` با commit `5a5756b5228993ca04b521a55168e8f608a82b70` ثبت شد.
- [!] این بررسی فقط دو تابع anon را پوشش می‌دهد؛ ۲۳ تابع SECURITY DEFINER قابل اجرا برای authenticated و ۱۵ جدول RLS بدون policy هنوز به بررسی هدفمند نیاز دارند. هشدارها به‌تنهایی اثبات آسیب‌پذیری نیستند.
- [!] هیچ grant، policy، تابع، migration، Edge Function، cron، داده مالی، سفارش، معامله، رزرو، کیف پول یا موجودی در Production تغییر نکرد. هیچ درخواست runtime ناشناس یا worker مالی اجرا نشد؛ آزمون چرخه مالی به علت نبود Supabase branch ایزوله انجام نشد.
- [x] تغییر امروز مستندسازی/ممیزی فقط‌خواندنی است؛ آزمون اجرایی کد لازم نبود و اجرا نشد.
- [ ] گام بعد: گروه‌بندی و بازبینی ۲۳ تابع authenticated، با اولویت توابع admin و هر تابع دارای اثر نوشتن؛ سپس افزودن تست رگرسیون ایستا برای قرارداد دو RPC عمومی، بدون تغییر مجوز تا آماده‌شدن جایگزین سازگار با UI و تأیید انتشار.

### تکمیل ثبت QA Stop-Limit — ۲۰ نوامبر ۲۰۲۶
- [x] ماتریس `docs/STOP_LIMIT_QA_MATRIX.md` با آخرین نتیجهٔ ایزولهٔ CI ثبت‌شده در ۱۹ نوامبر (run `44594127811`, Run #914) و snapshot فقط‌خواندنی Production به‌روز شد؛ commit: `6171e3fc5febee5705aa6c3e76dad1a7fde80eb2`.
- [x] مرز آزمون روشن شد: CI روی PostgreSQL 17 دورریختنی موفق بوده، اما Development Branch مستقل Supabase وجود ندارد؛ صفر بودن ردیف‌های مالی Production جایگزین آزمون چرخه کامل نیست.
- [!] هیچ سفارش/معامله/رزرو/موجودی آزمایشی در Production ایجاد نشد و هیچ Worker/RPC مالی روی کاربران واقعی اجرا نشد.


## ادامهٔ ممیزی امنیتی RPC و RLS — ۲۰ نوامبر ۲۰۲۶
- [x] بازبینی هدفمند ۸ تابع مدیریتی از میان ۲۳ تابع `SECURITY DEFINER` قابل اجرا برای `authenticated`: همه به کنترل `super_admin` متکی هستند؛ دو تابع گزارش/درخواست همگام‌سازی از helperای استفاده می‌کنند که `auth.uid()` تهی را رد می‌کند.
- [x] مسیرهای اصلی سفارش/معامله از هویت `auth.uid()` استفاده می‌کنند؛ مسیرهای ثبت سفارش و معاملهٔ شرطی حساب فعال را نیز کنترل می‌کنند؛ لغو سفارش به مالکیت همان کاربر محدود است.
- [x] `get_my_order_reservations` به شناسهٔ کاربر جاری محدود است؛ `get_demo_trading_fee_rate` فقط نرخ کارمزد را می‌خواند.
- [x] جدول‌های RLS-enabled بدون policy با ACL زنده تطبیق داده شدند: چهار جدول public فاقد مجوز مستقیم DML برای anon/authenticated هستند؛ جدول‌های private برای anon غیرقابل‌استفاده‌اند و مجوز مستقیم DML برای authenticated مشاهده نشد؛ جدول‌های auth نیز مجوز مستقیم DML برای نقش‌های اپلیکیشن ندارند.
- [x] گزارش تفصیلی به `docs/SECURITY_REVIEW_2026-11-20.md` افزوده شد؛ commit گزارش: `43088049037644a38538e41cf9a0c2e911bffd2e`.
- [!] این مرحله بازبینی هدفمند catalog/بدنه بود؛ آزمون runtime منفی با JWTهای anon/authenticated و بررسی عمیق همه شاخه‌های مالی هنوز انجام نشده است.
- [!] هیچ grant، policy، تابع، migration، سفارش، معامله، رزرو، کیف پول یا موجودی در Production تغییر نکرد.
- [ ] گام بعد: بررسی عمیق بدنهٔ RPCهای مالی و ترتیب قفل/مالکیت رکوردها، سپس آزمون منفی در محیط ایزوله؛ پیگیری تنظیم leaked-password protection نیز باقی است.


## بهینه‌سازی به‌روزرسانی قیمت بازار — ۲۰ نوامبر ۲۰۲۶
- [x] با تأیید کاربر، بررسی بهینه‌سازی تابع `public.refresh_market_prices()` ادامه یافت؛ cadence یک‌دقیقه‌ای باید حفظ شود.
- [x] HEAD زندهٔ main برابر `96866f6e023458f857734e30d8aff6a4051cc785` بود. PR #33 مربوط به `refresh_crypto_assets()` است و جایگزین بهینه‌سازی تابع `refresh_market_prices()` نیست؛ PR #33 همچنان Draft است.
- [x] تعریف migration اعمال‌شدهٔ محدودیت ۵۱۵ شناسه بررسی شد: هر سه provider یعنی CoinGecko، KuCoin و Gate.io، قفل advisory، صف درخواست و پاک‌سازی صف حفظ شده‌اند؛ پردازش CoinGecko در حلقه با upsert جداگانه برای هر mapping انجام می‌شود.
- [x] snapshot فقط‌خواندنی: ۳۹۸ جفت فعال، ۸۹۱ فهرست منتخب، ۳ درخواست در صف و صفر درخواست قدیمی‌تر از دو دقیقه. مشاهدات اخیر cron برای تابع قیمت حدود ۴۳٫۷ ثانیه میانگین و ۹۸٫۵ ثانیه بیشینه ثبت کرده‌اند.
- [x] Issue #34 برای طراحی upsert گروهی، تعیین قطعی تعارض نمادها و fixture رگرسیون PostgreSQL 17 ساخته شد: https://github.com/shahram-adim/DigiArz/issues/34
- [!] آخرین پرس‌وجوی فقط‌خواندنی برای تعارض نمادها به timeout خورد؛ semantics نمادهای تکراری هنوز اثبات نشده و پیاده‌سازی bulk upsert نباید حدس زده شود.
- [x] هیچ تابع، index، cron schedule، migration history، قیمت، سفارش، معامله، کیف پول یا موجودی Production تغییر نکرد. اجرای `supabase db push` به‌علت مغایرت migrationها همچنان ممنوع است.
- [ ] گام بعد: روی شاخهٔ ایزوله، پس از بازیابی تعریف دقیق تابع زنده و اثبات رفتار نمادهای تکراری، پیاده‌سازی و آزمون PostgreSQL 17 انجام شود؛ سپس CI، برابری رفتاری و benchmark بررسی شود.


## ادامهٔ بررسی upsert گروهی قیمت بازار — ۲۰ نوامبر ۲۰۲۶
- [x] پرس‌وجوی محدود فقط‌خواندنی برای تعارض نمادها بین جفت‌های فعال و فهرست دارایی‌های منتخب اجرا شد؛ هیچ نمادی با بیش از یک CoinGecko ID در snapshot فعلی پیدا نشد. این فقط نتیجهٔ لحظه‌ای است.
- [!] بازیابی دوبارهٔ تعریف کامل تابع زندهٔ `refresh_market_prices()` به timeout اتصال خورد؛ بنابراین بازنویسی تابع شروع نشد.
- [x] شاخهٔ ایزوله `perf/market-price-bulk-upsert-draft` و PR پیش‌نویس #35 ایجاد شد: https://github.com/shahram-adim/DigiArz/pull/35. تنها فایل مستندات طراحی و ماتریس تست افزوده شده؛ هیچ SQL یا migration اضافه نشده است.
- [ ] گام بعد: دریافت تعریف دقیق تابع زنده، مقایسهٔ رفتار providerها و سپس نوشتن fixture PostgreSQL 17 و پیاده‌سازی فقط در همین شاخه.
- [x] cadence یک‌دقیقه‌ای، cron، دیتابیس Production، سفارش‌ها و معاملات بدون تغییر باقی ماندند.


## ممیزی عمیق RPCهای مالی — ۲۰ نوامبر ۲۰۲۶
- [x] وضعیت Supabase زنده دوباره بررسی شد: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`.
- [x] بدنهٔ زنده و ACL توابع Market، Limit، لغو Limit، Conditional، Stop-Limit، workerها و helper مدیریتی کیف پول بازبینی شد.
- [x] قیمت معامله Market از جدول سرور خوانده می‌شود و باید حداکثر یک دقیقه تازه باشد؛ قیمت ارسالی مرورگر مبنای اجرا نیست.
- [x] workerهای پردازش سفارش به `service_role` محدودند؛ کنترل مالکیت، رزرو، قیمت تازه، جفت فعال و قفل ردیف‌ها در مسیرهای بررسی‌شده وجود دارد.
- [x] هفت کنترل تجمیعی یکپارچگی داده همگی صفر مغایرت گزارش کردند: موجودی منفی، رزرو نامعتبر/یتیم، سفارش باز بدون رزرو، معامله یتیم و مقادیر نامعتبر سفارش.
- [!] جداول orders/trades/order_reservations/asset_balances در snapshot خالی‌اند؛ صفر مغایرت اثبات آزمون runtime نیست.
- [!] comment زندهٔ `process_limit_orders` از wallet-first می‌گوید، اما ترتیب واقعی قفل order → reservation → wallet است. deadlock اثبات نشده؛ اصلاح comment و تطبیق ماتریس قفل‌ها باید فقط در شاخهٔ ایزوله انجام شود.
- [!] آزمون منفی runtime با JWTهای anon/authenticated و بررسی کامل همهٔ ۲۳ تابع authenticated هنوز انجام نشده؛ Security Advisor فعلی نیز به read timeout خورد.
- [x] گزارش جزئیات در `docs/FINANCIAL_RPC_AUDIT_2026-11-20.md` ثبت شد.
- [x] هیچ تغییر Production، Migration، cron، grant، policy، سفارش، معامله، رزرو، موجودی یا کیف پول انجام نشد.
- [ ] گام بعد: تکمیل ماتریس ترتیب قفل تمام RPCها/workerها و تست هم‌زمانی و دسترسی منفی در PostgreSQL 17 ایزوله؛ سپس بازبینی باقی توابع authenticated. اجرای `supabase db push` همچنان ممنوع است.


## ادامهٔ ممیزی قفل‌ها و TP/SL — ۲۰ نوامبر ۲۰۲۶
- [x] تعریف زندهٔ ۱۰ RPC/worker مالی از Supabase Production دوباره خط‌به‌خط بررسی شد: Market، Limit، لغو Limit، Stop-Limit، TP/SL و لغوهای متناظر.
- [x] تصحیح ثبت قبلی: در `process_limit_orders` ترتیب واقعی قفل‌ها order → reservation → wallet است و کیف پول پیش از تغییر `asset_balances` قفل می‌شود؛ comment «wallet-first» به ترتیب منابع مالی اشاره دارد. ناسازگاری قبلی comment پس گرفته شد؛ وارونگی قطعی wallet/asset در مسیرهای بررسی‌شده اثبات نشد.
- [!] یافته جدید در `process_conditional_orders()`: شاخهٔ اعتبارسنجی رزرو نامعتبر فقط `attempt_count` و `last_error` را به‌روز می‌کند و بدون سقف تلاش `CONTINUE` می‌زند. سقف ۱۰ تلاش فقط در بلوک exception است و این شاخه را پوشش نمی‌دهد؛ با cron هر دقیقه، سفارش معیوب می‌تواند نامحدود pending بماند.
- [x] cron زندهٔ job 9 با نام `digiarz-conditional-orders` فعال و دارای schedule یک‌دقیقه‌ای تأیید شد.
- [x] snapshot فقط‌خواندنی: ۰ سفارش شرطی pending، ۰ سفارش pending با رزرو نامعتبر و ۰ سفارش pending با ۱۰ تلاش یا بیشتر.
- [x] تابع `deactivate_my_account()` نیز بررسی شد؛ مسیرهای Limit و conditional pending را لغو و رزروهای معتبرشان را آزاد می‌کند و وضعیت Stop-Limit triggered را با child sync می‌کند.
- [!] پیشنهاد اصلاح فقط در شاخهٔ ایزوله: bounded retry برای شاخهٔ reservation-validation در TP/SL؛ پس از ۱۰ بار parent/conditional به rejected/manual review بروند، ولی رزرو نامعتبر خودکار تغییر نکند. تست PostgreSQL 17 برای missing/released/wrong-asset/invalid arithmetic و تکرار worker لازم است.
- [x] گزارش `docs/FINANCIAL_RPC_AUDIT_2026-11-20.md` با تصحیح و یافته جدید به‌روزرسانی شد.
- [x] هیچ تابع، migration، grant، policy، cron، سفارش، معامله، رزرو، کیف پول یا موجودی Production تغییر نکرد؛ cadence یک‌دقیقه‌ای حفظ شد.
- [ ] گام بعد: ساخت تست منفی و bounded-retry regression در PostgreSQL 17 ایزوله و بازبینی باقی توابع authenticated؛ Production تا تأیید تست و مجوز انتشار دست‌نخورده بماند.


## آزمون ایزولهٔ bounded retry برای TP/SL — ۲۰ نوامبر ۲۰۲۶
- [x] شاخهٔ ایزوله `security/tp-sl-bounded-reservation-retry-2026-11-20` و PR پیش‌نویس #36 ساخته شد: https://github.com/shahram-adim/DigiArz/pull/36.
- [x] کاندید CI پس از ۱۰ شکست اعتبارسنجی رزرو، parent و conditional را `rejected` با پیام `manual review required` می‌کند؛ رزرو مفقود/نامعتبر را خودکار آزاد یا بازنویسی نمی‌کند.
- [x] regression در PostgreSQL 17 برای چهار حالت missing/released/wrong-asset/undersized reservation، مرز تلاش ۹ و ۱۰ و عدم retry بعد از rejection افزوده شد.
- [x] اجرای نخست CI #1172 به‌علت دو parent order_id اشتباه در fixture تست fail شد؛ شناسه‌ها اصلاح شدند و اجرای کامل مجدد #1173 با نتیجهٔ success و هر ۲۲ گام موفق پایان یافت: https://github.com/shahram-adim/DigiArz/actions/runs/44786496205.
- [!] محدودیت مهم: فایل SQL در `supabase/drafts/` از fixture موجود CI بر پایهٔ snapshot ۱۵ نوامبر اقتباس شده و drop-in replacement تعریف کامل Production در ۲۰ نوامبر نیست. پیش از هر migration باید فقط شاخهٔ bounded-retry روی تعریف دقیق و کامل زنده port شود، تفاوت‌های بین نسخه‌ها بررسی شوند و CI دوباره اجرا شود.
- [x] PR #36 پیش‌نویس و ادغام‌نشده باقی مانده؛ هیچ migration یا تغییر تابع/cron/grant/policy/رزرو/موجودی در Production انجام نشد.
- [x] cadence یک‌دقیقه‌ای بازار و worker بدون تغییر است.
- [ ] گام بعد: بازیابی و نگهداری snapshot کامل تابع زندهٔ ۲۰ نوامبر، port حداقلی bounded-retry به همان بدنه، تست regression و بررسی diff دقیق پیش از هر تصمیم انتشار.


### نتیجهٔ نهایی کاندید بر پایهٔ تابع زنده — ۲۰ نوامبر ۲۰۲۶
- [x] تعریف کامل زندهٔ `public.process_conditional_orders()` دوباره با `pg_get_functiondef` بازیابی شد؛ کاندید PR #36 اکنون از همین snapshot دقیق ۲۰ نوامبر ساخته شده و فقط شاخهٔ invalid-reservation retry را تغییر می‌دهد.
- [x] مرحلهٔ regression در workflow از اجرای worker fixture قدیمی حذف شد؛ تست مستقیماً تعریف زندهٔ ۲۰ نوامبر را با patch محدود در دیتابیس موقت اجرا می‌کند.
- [x] اجرای نهایی full CI، run #1177، روی head `d0da205cce649faa23e9bcc50d2c840f0bf1fe6f` با نتیجهٔ success تکمیل شد؛ هر ۲۲ گام از جمله bounded retry regression موفق شدند: https://github.com/shahram-adim/DigiArz/actions/runs/44787061755.
- [!] run #1173 (نسخهٔ fixture-based) superseded است؛ نتیجهٔ مرجع برای کاندید دقیق، run #1177 است. run #1172 شکست fixture-ID داشت و پس از اصلاح superseded شد.
- [x] PR #36 همچنان Draft و ادغام‌نشده است. کاندید فقط در `supabase/drafts/` قرار دارد؛ هیچ Migration، RPC، Cron، grant، policy یا داده‌ای در Production تغییر نکرد.
- [ ] گام بعد: بررسی نهایی diff و طرح migration قابل rollback؛ قبل از هر rollout، تأیید صریح انتشار لازم است.


## نوبت تضمین کیفیت شبانه — ۲۱ نوامبر ۲۰۲۶

- HEAD واقعی main پیش از ثبت این نوبت: acafbfbedc297a8c42fc1bb54140c8dadba839e4. کامیت‌های جدید از checkpoint قبلی عمدتاً مستندات source-recovery، backup و PR #38 هستند؛ در این نوبت هیچ کد برنامه یا migration تغییر نکرد.
- PR #38 با head a6849671727fce10fe852bda607fd65b3fc2a351 همچنان open/Draft و ادغام‌نشده است. Exact-decimal run 44811642137 موفق شد؛ بااین‌حال fixture فقط interleaving primitive را مدل می‌کند و چهار RPC واقعی Market/Limit/TP-SL/Stop-Limit را اجرا نمی‌کند.
- پروژهٔ Production با get_project برابر ACTIVE_HEALTHY و PostgreSQL 17.11.0.018 است؛ ۵۲ migration ثبت‌شده باقی است. schedule زنده: job 13 هر ۱۰ دقیقه، job 14 در دقیقه‌های ۱،۱۱،۲۱،۳۱،۴۱،۵۱ و job 17 در دقیقه‌های ۵،۱۵،۲۵،۳۵،۴۵،۵۵. پرس‌وجوی تازهٔ cron.job_run_details با connection timeout شکست خورد؛ آمار success/failure تازه ادعا نمی‌شود.
- unified logs برای 2026-11-19 22:48:46Z تا 2026-11-20 22:48:46Z: تعداد ۵۷۵ SSL connection reset، ۹۳ EOF، ۱۵۲ statement timeout؛ startup-timeout رویدادها در jobهای 8/9/12/2/3 به‌ترتیب 455/455/452/450/444 و در jobهای 11/17/5/16/14/13/18/4/15 به‌ترتیب 87/52/48/46/46/46/43/41/18 ثبت شدند. این‌ها شمارش log event هستند، نه شمارش قطعی اجرای یکتای cron.
- direct read-only execute_sql و list_tables روی Production هر دو connection timeout دادند؛ Security Advisor نیز read timeout داد. Health Advisor بدون یافته بود. Performance Advisor در observed_at برابر 2026-11-20T22:59:05.512Z شامل ۹ FK بدون ایندکس پوششی، ۱۱ هشدار RLS initplan و ۷ unused index بود. هیچ grant/policy/index تغییر نکرد.
- پروژهٔ جداگانهٔ DigiArz-Recovery-Test با ref zrriqwyolcjhbappocuw ACTIVE_HEALTHY و PostgreSQL 17.11.0.019 است؛ restore run 44298621534 موفق. فقط catalog metadata خوانده شد: ۳۲ جدول، ۲۳۹ ستون، ۱۱۶ قید، ۶۳ ایندکس، ۵ trigger غیرسیستمی و ۲۱ policy. سه account-guard trigger روی INSERT orders/trades/transactions به private.guard_active_account_writes() وصل‌اند.
- fingerprintهای helper در recovery snapshot: current_account_is_active=d932cd1d0da21bb96bdc0a381f7dcbc3؛ get_demo_trading_fee_rate=546d80d7105228ed97da26c5ed0c7b7f؛ deactivate_my_account=2081e024a2b815aa2c6ebf6470fa2bce؛ guard_active_account_writes=29b8e23c1de8eb4762a8cf1a9c9343ce. این‌ها فقط snapshot Nov 18 هستند و parity با Production اثبات نشده.
- recovery-drill.yml از pg_restore --no-owner --no-acl استفاده می‌کند؛ ACLهای پروژهٔ recovery برای اثبات grantهای Production معتبر نیستند. پروژهٔ recovery دارای دادهٔ backup است؛ محتوای ردیف‌ها خوانده نشد و هیچ داده‌ای برای تست استفاده نشد. محیط آزمون بعدی باید PostgreSQL 17 تازه با schema-only DDL و دادهٔ مصنوعی باشد.
- artifact پشتیبان ID 14217201032 هنوز expired=false است و در 2026-11-23T10:26:46Z منقضی می‌شود. GitHub API digest صحیح ۶۴ کاراکتری sha256:555c1f7ebcad947e573dad659084bbcf94dc88d55fc0bc1a3b7de9606db8e4e5 است؛ digest ۶۱ کاراکتری قبلی در سه سند اصلاح شد. این artifact فاقد migration ledger است.
- اسناد به‌روز شدند: bootstrap plan commit 6ccfa3c68c47e00518508e930dc97428231c4019؛ handoff commit 8e6047f4dc357916b619581746e8c2b5419c13f5؛ financial audit commit acafbfbedc297a8c42fc1bb54140c8dadba839e4. هر فایل پس از commit مجدداً fetch و SHA/content تأیید شد.
- محدودیت اجرا: در این نوبت تست PostgreSQL جدید اجرا نشد؛ فقط CI موجود PR #38 با نتیجه success مشاهده شد و queryهای catalog روی Recovery-Test فقط خواندنی بودند. Production و Recovery-Test هیچ داده/ساختار/ACL/cron تغییر ندادند.
### گام بعد
۱. پس از رفع connection timeout، metadata schema/function/triggers/policies Production را با snapshot Recovery-Test مقایسه کن؛ اختلافات Nov 18 تا Nov 21 را مشخص کن.
۲. ACLها را از migrationهای منبع و catalog زنده بازیابی کن؛ ACLهای recovery به علت --no-acl کنار گذاشته شوند.
۳. فقط پس از اثبات schema parity، bootstrap تازه PostgreSQL 17 بدون داده backup بساز و source-faithful race test را اجرا کن؛ PR #38 را تا آن زمان primitive-only نگه دار.
۴. migration drift و اختلاف job 14 را جداگانه بررسی کن؛ supabase db push، merge، deploy و هر تغییر Production همچنان ممنوع است.

## نوبت تضمین کیفیت شبانه — ۲۱ نوامبر ۲۰۲۶ (تطبیق دقیق Recovery)

- HEAD واقعی پیش از این ثبت: `e251c6925615a1641e5267e4b339cf6bbd923f7b`. آخرین commitهای main از نوبت قبلی عمدتاً source-recovery/backup documentation بوده‌اند؛ commit برنامه یا migration تازه‌ای در top commits مشاهده نشد.
- Production با `get_project` برابر `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ فهرست Migrationها ۵۲ نسخه دارد و آخرین نسخه `20261116205451` است. پرس‌وجوی catalog موفق شد؛ query شمارش اجرای cron در ۲۴ ساعت به خطای داخلی ابزار خورد، بنابراین آمار success/failure جدید گزارش نمی‌شود.
- زمان‌بندی زندهٔ `cron.job` دوباره تأیید شد: job 13=`*/10 * * * *`، job 14=`1-59/10 * * * *`، job 17=`5-59/10 * * * *`؛ هر سه active هستند. فایل محلی job 14 هنوز cadence هر دقیقه را ثبت می‌کند؛ منبع تغییر زنده هنوز پیدا نشده و `supabase db push` ممنوع می‌ماند.
- یک مقایسهٔ فقط‌خواندنی catalog بین Production و پروژهٔ `DigiArz-Recovery-Test` (ref `zrriqwyolcjhbappocuw`, هر دو PostgreSQL 17 و ACTIVE_HEALTHY) انجام شد؛ هیچ ردیف کاربری یا محتوای backup خوانده نشد. در scopeهای public/private:
  - Production: ۳۲ جدول، ۲۴۰ ستون، ۱۳۱ قید، ۶۳ ایندکس، ۵ trigger غیرسیستمی و ۲۱ policy.
  - Recovery-Test: ۳۲ جدول، ۲۳۹ ستون، ۱۱۶ قید، ۶۳ ایندکس، ۵ trigger و ۲۱ policy.
  - یک ستون فقط در Production وجود دارد: `private.market_price_sync_requests.provider text NOT NULL DEFAULT 'CoinGecko'`.
  - ۱۵ قید فقط در Production وجود دارد و همگی FK به `auth.users(id)` هستند: `admin_users_granted_by_fkey`, `admin_users_user_id_fkey`, `admin_wallet_adjustments_admin_user_id_fkey`, `admin_wallet_adjustments_target_user_id_fkey`, `market_pair_admin_audit_admin_user_id_fkey`, `admin_market_listings_added_by_fkey`, `asset_balances_user_id_fkey`, `coin_review_reports_reporter_user_id_fkey`, `coin_reviews_user_id_fkey`, `conditional_orders_user_id_fkey`, `orders_user_id_fkey`, `profiles_id_fkey`, `trades_user_id_fkey`, `transactions_user_id_fkey`, `wallets_user_id_fkey`. هیچ قید اضافی در Recovery-Test نسبت به Production دیده نشد.
- تعریف هر ۵ trigger و هر ۲۱ policy در دو پروژه دقیقاً یکسان بود. fingerprint بدنهٔ چهار helper حساس نیز برابر بود: `current_account_is_active=d932cd1d0da21bb96bdc0a381f7dcbc3`, `get_demo_trading_fee_rate=546d80d7105228ed97da26c5ed0c7b7f`, `deactivate_my_account=2081e024a2b815aa2c6ebf6470fa2bce`, `guard_active_account_writes=29b8e23c1de8eb4762a8cf1a9c9343ce`. این parity فقط همین چهار تابع را پوشش می‌دهد، نه تمام RPCها.
- ACL تابع‌ها در Recovery-Test برابر NULL/default است، درحالی‌که Production grantهای صریح دارد؛ این با اجرای `pg_restore --no-acl` سازگار است. پس Recovery-Test برای اثبات grant/permission Production معتبر نیست، حتی با برابری بدنهٔ چهار تابع، triggerها و policyها.
- PR #38 head برابر `a6849671727fce10fe852bda607fd65b3fc2a351` است و نسبت به main فعلی ۳ commit جلو و ۲۰ commit عقب است (diverged). diff فقط workflow و دو fixture تست race را تغییر می‌دهد. اسکریپت عمداً الگوی TOCTOU را با توابع fixture مدل می‌کند؛ RPCهای واقعی `deactivate_my_account` و سفارش‌گذاری Production را اجرا نمی‌کند. run موفق ثبت‌شده برای آن، primitive fixture را تأیید می‌کند نه source-faithful RPC parity؛ PR ادغام نشود.
- Health Advisor بدون یافته بود؛ Performance Advisor شامل ۹ FK بدون ایندکس پوششی، ۱۱ هشدار RLS initplan و ۷ unused index بود. Security Advisor دوباره به connection timeout خورد؛ بنابراین وضعیت امنیتی تازه از Advisor قابل تأیید نشد. هیچ grant/policy/index تغییر نکرد.
- محدودیت این نوبت: queryهای catalog فقط metadata بودند؛ هیچ SQL write، migration، worker/RPC، backup row، order، trade، reservation، balance یا wallet اجرا/تغییر نشد. تست PostgreSQL جدید در این نوبت اجرا نشد.

### گام بعد
1. علت اختلاف Recovery-Test را ریشه‌یابی کن: چرا ۱۵ FK به `auth.users` و ستون `provider` در restore موجود نیستند؛ مسیر dump/restore و schema source را بررسی کن، نه اینکه این اشیا را کورکورانه اضافه کنی.
2. ACLهای Production را از migration/source معتبر بازسازی و جدا از Recovery-Test نگهداری کن؛ `--no-acl` برای آزمون مجوزها کافی نیست.
3. یک PostgreSQL 17 کاملاً تازه با schema-only DDL و synthetic auth/users ایجاد کن؛ تمام FKها، triggerها، policyها و ACLهای منبع را صریحاً provision کن و سپس source-faithful race test را به RPCهای واقعی متصل کن.
4. PR #38 را تا همگام‌سازی با main، تکمیل پوشش RPC واقعی و اثبات CI نگه دار؛ merge/deploy بدون تأیید صریح انجام نشود.
5. migration drift و cadence job 14 را جداگانه حل کن؛ `supabase db push` و هر تغییر Production همچنان ممنوع است.


## اصلاح هماهنگی هویت بصری صفحه ورود — ۲۱ نوامبر ۲۰۲۶

- HEAD زنده پیش از این تغییر: `6b31da97f36be8c7f9e3c2f3e63728c759322c09`. آخرین تغییر محصولی پیش از این نوبت، merge شدن PR #42 با commit `f8fda32c35a529f4719681a91fe800d056514db0` بود؛ ثبت نام و نام خانوادگی از فرم حذف شده و signup فقط email/password می‌فرستد. login، recovery و schema حساب دست‌نخورده مانده‌اند.
- بازبینی CSS نهایی نشان داد آخرین override صفحه ورود هنوز پس‌زمینه navy/آبی داشت و با انتخاب ثبت‌شدهٔ کاربر (ظاهر شبیه Binance، مشکی و زرد) کاملاً هماهنگ نبود.
- `index.html`: فقط رنگ‌های لایهٔ نهایی صفحه ورود به charcoal/black و زرد `#f0b90b` تغییر کرد؛ چیدمان، فرم email/password، شناسه‌های کنترل، منطق login/signup/recovery، پیش‌نمایش بازار و breakpointهای موبایل تغییر نکردند.
- `tests/index-syntax.test.js`: آزمون قدیمیِ انتظاردهندهٔ رنگ‌بندی آبی با آزمون palette نهایی مشکی/زرد جایگزین شد؛ حفظ کنترل‌های ورود/ثبت‌نام/بازیابی، حذف فیلد نام، و ارسال email/password-only همچنان assert می‌شود.
- اجرای CI برای commitهای تازه در لحظهٔ ثبت هنوز از status endpoint قابل تأیید نبود؛ نتیجهٔ تست موفق ادعا نمی‌شود تا workflow run متناظر با HEAD جدید دیده شود.
- بررسی فقط‌خواندنی Supabase در 2026-11-21 حدود 10:36 UTC: پروژه `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`؛ هشت Edge Function فعال؛ Development Branch خالی؛ سه migration تازهٔ ثبت‌شده شامل `20261121045434`, `20261121045531`, `20261121050216`. هیچ migration یا داده‌ای اعمال/تغییر نشد.
- snapshot جداول عمومی: دادهٔ مالی `orders/trades/transactions/asset_balances/order_reservations/conditional_orders` در شمارش connector صفر گزارش شد؛ این snapshot به‌تنهایی اثبات تست runtime نیست. قیمت بازار 898 ردیف، دارایی‌های بازار 18,911 ردیف و مشاهدات فهرست صرافی 4,962 ردیف گزارش شدند.
- Security Advisor در این snapshot: 2 هشدار RPC نوع SECURITY DEFINER قابل اجرا برای anon، 23 هشدار برای authenticated، 15 جدول RLS-enabled بدون policy (عمدتاً schema خصوصی/صف/کنترل)، و leaked-password protection غیرفعال. Health Advisor بدون lint؛ Performance Advisor شامل 9 FK بدون index پوششی، 11 هشدار RLS initplan، 15 unused index و 2 جدول backup بدون primary key. هیچ grant، policy، index، Auth setting یا RPC تغییر نکرد.
- محدودیت: Development Branch ایزولهٔ Supabase در پروژهٔ اصلی موجود نیست. آزمون کامل Stop-Limit همچنان باید در PostgreSQL 17 تازه با DDL و دادهٔ مصنوعی، پس از اثبات parity منبع، انجام شود. PR #38 و recovery snapshot به‌تنهایی اثبات source-faithful parity نیستند.
- هیچ سفارش، معامله، رزرو، کیف پول، موجودی، سابقه مالی، Worker، cron، RPC مالی یا Migration در Production برای تست اجرا/تغییر نشد.

### گام بعد
1. تأیید GitHub Actions برای HEAD جدید و بررسی اجرای آزمون palette و regression کامل.
2. پس از تأیید CI، بررسی بصری فرم ورود/ثبت‌نام در Android و اطمینان از حفظ نام‌نویسی email/password-only.
3. ادامهٔ QA Stop-Limit فقط روی PostgreSQL 17 تازه و synthetic؛ Production و Recovery-Test دارای backup data دست‌نخورده بمانند.


### اصلاح matcher قدیمی آزمون رنگ‌بندی — ۲۱ نوامبر ۲۰۲۶
- پس از commit آزمون جدید، بازخوانی فایل تست نشان داد یک assertion قدیمی در تست «reference login» هنوز پس‌زمینهٔ navy قبلی را انتظار می‌کشید؛ این assertion با بررسی ترتیب cascade و وجود override نهایی مشکی/زرد جایگزین شد.
- این اصلاح فقط test expectation است؛ هیچ HTML، منطق Auth، schema یا داده‌ای تغییر نکرد.
- Commit هم‌زمان دیگری روی main با SHA `e5bd65b3460ec7ed85857fa51b092cd681322409` فقط workflow دستیِ artifact-only برای APK بازبینی Android را ثبت کرده است؛ طبق handoff، PR #45 همچنان Draft و ادغام‌نشده است و این نوبت آن را اجرا/merge نکرد.
- Run شمارهٔ 1446 با ID `44895500537` برای commit `e5bd65b3460ec7ed85857fa51b092cd681322409` هنگام بررسی در حال اجرا بود؛ نتیجهٔ نهایی هنوز قابل اعلام نیست. پس از اصلاح assertion، اجرای جدید main باید جداگانه بررسی شود.


### CI regression test correction — ۲۱ نوامبر ۲۰۲۶
- اجرای main Run #1447 با ID `44895566312` مشخص کرد test جدید به‌علت escape اضافی در regex literal حتی parse نمی‌شود؛ 29 تست دیگر در آن job موفق بودند و فایل `tests/index-syntax.test.js` به‌عنوان یک فایل test fail شد. این یک شکست واقعی CI است و موفقیت اعلام نمی‌شود.
- Run #1446 (ID `44895500537`) نیز روی نسخهٔ قبل از اصلاح assertion قدیمی fail شده بود.
- تست palette با assertionهای رشته‌ای مستقیم بازنویسی شد تا از regex escape شکننده جلوگیری شود؛ کنترل‌های Auth، ثبت‌نام email/password-only و حفظ چیدمان موبایل همچنان بررسی می‌شوند.
- Commit اصلاح جدید: `2f67a54b0cb7416aaa01f13e959248b59b701ac7`. اجرای CI جدید باید روی همین commit یا descendant آن بررسی شود؛ نتیجه هنوز نامشخص است.


### جلوگیری از انتشار خودکار APK — ۲۱ نوامبر ۲۰۲۶
- بررسی workflow زندهٔ `.github/workflows/android-apk.yml` نشان داد push به `index.html` علاوه بر artifact، مرحلهٔ `softprops/action-gh-release` را نیز اجرا می‌کند؛ بنابراین commit رابط کاربری `87c171a77958b6c1ba2605813525ea61d15a20a4` باعث ساخت و انتشار خودکار GitHub Release شد.
- شواهد GitHub: Android workflow run `44895476010` / Build 187 با نتیجهٔ success؛ artifact ID `14704305123`، digest `sha256:811b75a73d90bb0f2cfb402ea38c3594853a6c325bfb6a5886caf072e019444e`؛ Release `android-debug-187` با asset `app-debug.apk`، SHA-256 `083706dec8319975f9ed6863e1944e0ed235ec5c5f45397a637d57f637979585`. این یک debug/test APK است و امضای production ندارد؛ نصب فیزیکی روی گوشی تأیید نشده.
- این انتشار خودکار با مرز «عدم انتشار نسخه بدون تأیید صریح» سازگار نبود. هیچ حذف/ویرایش Release یا asset انجام نشد تا بدون اجازه عملیات برگشت‌ناپذیر صورت نگیرد.
- برای جلوگیری از تکرار، workflow به‌صورت محافظتی اصلاح شد: مجوز contents به read محدود و مرحلهٔ GitHub Release حذف شد؛ buildهای بعدی فقط artifact ۱۴روزه تولید می‌کنند و tag/release عمومی نمی‌سازند. workflow هنوز روی تغییرات main می‌تواند APK artifact بسازد.
- Commit محافظتی workflow: `e227a4235b92a1e87a99cb62b648faa319b98620`. این تغییر به معنی حذف Release قبلی نیست؛ Release قبلی دست‌نخورده باقی مانده است.
- CI کامل اصلاحات Auth در Run #1449 و #1450 در زمان این ثبت هنوز در حال اجرا بود؛ test step در هر دو success شده بود، اما نتیجهٔ تمام مراحل PostgreSQL/Stop-Limit هنوز قطعی نبود.

### گام بعد
1. تأیید نهایی CI کامل Run #1450 و artifact-only Android build ناشی از تغییر workflow.
2. آزمایش APK روی گوشی Android؛ فقط پس از نصب واقعی می‌توان سازگاری device را تأیید کرد.
3. از این پس هیچ Release/tag جدیدی بدون اجازهٔ جداگانه ساخته نشود؛ ساخت artifact برای QA به‌تنهایی کافی است.

## نتیجهٔ نهایی اجرای روزانه — ۲۱ نوامبر ۲۰۲۶

### وضعیت GitHub و رابط کاربری
- HEAD پیش از این ثبت: 31ebb934b55d7c3610950081df0ed4483de2e672.
- صفحه ورود در index.html به رنگ‌بندی منتخب کاربر، مشکی/ذغالی و زرد Binance-inspired، هماهنگ شد. فرم ثبت‌نام همچنان فقط ایمیل/رمز دارد؛ login، recovery، شناسه‌های کنترل، نمایش بازار و breakpointهای موبایل تغییر رفتاری نکردند.
- Commit رابط: 87c171a77958b6c1ba2605813525ea61d15a20a4؛ آزمون palette در 2f67a54b0cb7416aaa01f13e959248b59b701ac7 با اصلاح matcherهای قدیمی ثبت شد.
- Full CI Run #1454، ID 44895814215، روی HEAD 31ebb934 با نتیجهٔ SUCCESS پایان یافت؛ همهٔ مراحل Node/browser و PostgreSQL 17، از جمله Market/Limit/Stop-Limit/TP-SL، workerها، لغو هم‌زمان و parent-child lifecycle موفق شدند.
- اجرای اولیهٔ آزمون palette به‌دلیل matcherهای قدیمی/escape اضافی fail شد (Runهای #1444–#1448). علت پیدا و اصلاح شد؛ Run #1454 سبز است. این شکست‌ها پنهان یا به‌عنوان موفقیت ثبت نمی‌شوند.

### Android/APK و مرز انتشار
- Android Build #188، run ID 44895810345، روی workflow artifact-only با نتیجهٔ SUCCESS پایان یافت؛ artifact ID 14703574136، digest sha256:4cb617cb85e7a8b849bd69332159e5511c139a676e89429f700b121db5f7aed4، انقضا 2026-12-05T10:46:43Z. این APK debug است؛ نصب فیزیکی روی گوشی هنوز تأیید نشده.
- workflow .github/workflows/android-apk.yml در commit e227a4235b92a1e87a99cb62b648faa319b98620 اصلاح شد: مجوز contents به read محدود و مرحلهٔ auto GitHub Release حذف شد. buildهای بعدی فقط artifact آپلود می‌کنند.
- رویداد ناخواستهٔ قابل‌توجه: پیش از این محافظ، اجرای Android Build #187 (run 44895476010) به‌طور خودکار Release android-debug-187 را منتشر کرد؛ asset debug APK SHA-256 برابر 083706dec8319975f9ed6863e1944e0ed235ec5c5f45397a637d57f637979585. این release دست‌نخورده باقی ماند؛ هیچ حذف یا تغییر برگشت‌ناپذیری انجام نشد. این build production-signed نیست.
- PR #45 با عنوان [Draft] Indigo Glass design + APK-only biometric unlock هنوز Draft/open و merge نشده است. workflow review run #4 (44895774772) موفق شد و artifact ID 14704480013 با انقضای 2026-12-05 تولید کرد؛ این candidate شامل Indigo Glass و biometric APK-only است و با انتخاب فعلی مشکی/زرد از نظر طراحی متفاوت است. بدون تأیید جداگانه merge نمی‌شود.
- هیچ Release/tag جدیدی در Build #188 ایجاد نشد.

### Supabase Production — فقط‌خواندنی
- پروژه gfoaubfilhttnwjykaox: ACTIVE_HEALTHY، PostgreSQL 17.11.0.018.
- Migration ledger: 55 نسخه؛ آخرین نسخه 20261121050216 (temporarily_throttle_exchange_asset_processors_20261121).
- هشت Edge Function فعال؛ Development Branchها: صفر.
- شمارش connector برای جداول مالی orders/trades/transactions/asset_balances/order_reservations/conditional_orders صفر بود؛ این snapshot، آزمون runtime نیست.
- Security Advisor: 2 SECURITY DEFINER RPC برای anon، 23 برای authenticated، 15 جدول RLS-enabled بدون policy و leaked-password protection خاموش. دو RPC عمومی anon یعنی get_admin_market_listings() و get_exchange_discovered_market_assets() با pg_get_functiondef بررسی شدند: هر دو STABLE/SQL/SECURITY DEFINER با search_path خالی و SELECT-only روی متادیتای عمومی بازار هستند؛ هیچ دادهٔ خصوصی/مالی کاربر برنمی‌گردانند. ACL فعلی anon/authenticated/service_role را مجاز می‌کند؛ مجوزها در این نوبت تغییر نکردند.
- Health Advisor بدون یافته؛ Performance Advisor: 9 FK بدون index پوششی، 11 هشدار RLS initplan، 15 unused index و 2 جدول backup بدون PK. هیچ index/RLS/grant/Auth setting تغییر نکرد.
- فقط خواندن catalog/metadata و تعریف دو RPC انجام شد؛ هیچ worker/RPC مالی اجرا نشد و هیچ سفارش، معامله، رزرو، کیف پول، موجودی، سابقه مالی، cron، migration یا schema Production تغییر نکرد.

### گام بعد
1. بررسی بصری APK artifact-only Build #188 روی گوشی Android؛ هیچ تست دستگاهی هنوز انجام نشده.
2. اگر biometric مدنظر باقی است، تغییرات biometric PR #45 را از طرح Indigo Glass جدا و فقط با حفظ تم مشکی/زرد بازبینی کن؛ PR فعلی Draft بماند.
3. ادامهٔ QA منبع‌وفادار Stop-Limit در PostgreSQL 17 تازه با schema/ACL دقیق؛ Supabase Production و Recovery-Test دارای backup data دست‌نخورده بمانند.

## نوبت تضمین کیفیت شبانه — ۲۲ نوامبر ۲۰۲۶

### GitHub و وضعیت UI
- HEAD شاخه `main` پیش از ثبت این نوبت: `b4fa332532f3b19e4fdb42bc84eecfc970113310`؛ جدیدترین تغییرات main عمدتاً handoff و مستندات بازبینی Sky Blue Glass/APK بودند.
- Exact decimal CI روی همین HEAD با run `44903225604` موفق شد. اجرای تازهٔ Pages برای همین HEAD در فهرست runهای بررسی‌شده مشاهده نشد؛ موفقیت Pages برای این HEAD ادعا نمی‌شود.
- PR #47 هنوز Draft و ادغام‌نشده است. candidate head `d6a8773af4b6efb0e2afc283d11822c8eaae0931` با Android review run `44902932362` موفق شد: تست biometric storage، تست‌های visual/application، نصب وابستگی‌ها و signature check، ساخت APK و بررسی `USE_BIOMETRIC` همگی موفق بودند. Artifact ID `14706801177`، SHA-256 `6f0adea22f1e9f645e161c21a10419b85284c08a8d7f30a1bc6e78ea3406450c`؛ APK فقط Debug review است و نصب فیزیکی/ثبت اثرانگشت/ورود و relock روی گوشی هنوز تأیید نشده.
- اجرای قبلی review APK با run `44901688326` روی commit قدیمی‌تر `5ff57bf` در مرحلهٔ visual/application regression شکست خورد و build را متوقف کرد؛ این شکست پنهان نشده است. اجرای بعدی روی candidate اصلاح‌شدهٔ `d6a8773` موفق شد.
- PR #48 (Pale Blue/Lavender Glass) و PR #50 (Pure-white Glass theme 2) همچنان Draft هستند؛ PR #50 بر پایهٔ شاخهٔ PR #48 است. هیچ‌کدام در main ادغام نشده‌اند؛ بنابراین نباید ظاهر آن‌ها را وضعیت live برنامه معرفی کرد.

### Supabase Production — فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox` در `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است.
- Migration ledger اکنون ۵۵ نسخه دارد؛ آخرین نسخه `20261121050216`. در `main` فقط ۴۰ فایل SQL در `supabase/migrations/` موجود است و سه Migration جدید ۲۱ نوامبر SQL متناظر ندارند؛ inventory قبلی ۱۴ منبع مفقود داشت و شمار شناخته‌شده اکنون ۱۷ است. جزئیات و محدودیت شمارش در `supabase/MIGRATION_RECONCILIATION.md` ثبت شد.
- زمان‌بندی زنده: job 13 هر ۱۰ دقیقه؛ job 14 در دقیقه‌های ۱ و ۳۱ هر ساعت (هر ۳۰ دقیقه)؛ job 17 از دقیقهٔ ۵ و سپس هر ۱۰ دقیقه. فایل محلی migration `20261117130000` هنوز job 14 را هر دقیقه تعریف می‌کند؛ اختلاف منبع پابرجاست.
- در پنجرهٔ ۶ساعتهٔ `16:34–22:33 UTC`، job 14 دوازده اجرای موفق و صفر شکست داشت (median `21.392s`)، و jobهای 13 و 17 هرکدام ۳۶ اجرای موفق و صفر شکست داشتند. آمار ۲۴ساعتهٔ job 14 شامل ۴۰ شکست قدیمی و ۳۴ موفقیت است؛ آخرین شکست `05:31 UTC` بود.
- صف درخواست همگام‌سازی ۲٬۳۷۰ ردیف تاریخی، صفر pending و صفر pending قدیمی‌تر از ۳۰ دقیقه داشت؛ هر هفت exchange در snapshot بدون pending بودند.
- Health Advisor بدون یافته؛ Security Advisor: ۱۵ جدول RLS-enabled بدون policy (INFO)، دو SECURITY DEFINER قابل اجرا برای anon و ۲۳ برای authenticated (WARN)، و leaked-password protection خاموش (WARN). Performance Advisor: ۹ FK بدون index پوششی، ۱۱ RLS initplan، ۲ جدول backup بدون PK و ۱۴ unused index.

### تست، اقدام و مرز ایمنی
- این نوبت هیچ تست runtime یا SQL تغییردهنده‌ای روی Production اجرا نکرد؛ بررسی‌های Supabase فقط SELECT/catalog/Advisor بودند. نتایج CI فوق از GitHub Actions خوانده شدند، نه اینکه در این نشست دوباره اجرا شوند.
- تنها اقدام نوشتنی این نوبت، ثبت مستندات در `supabase/MIGRATION_RECONCILIATION.md` و همین فایل وضعیت است. هیچ Migration، cron، function، grant، policy، index، سفارش، معامله، رزرو، موجودی، کیف پول یا سابقهٔ مالی تغییر نکرد.
- `supabase db push` همچنان ممنوع است تا ۱۷ منبع Migration و ۲۰ timestamp mismatch با منبع معتبر حل و replay در PostgreSQL 17 دورریختنی موفق شود.

### گام بعد
1. بازیابی SQL سه Migration جدید از artifact/deployment record معتبر؛ از روی نام یا تعریف فعلی تابع SQL بازسازی حدسی نشود.
2. تعیین رابطهٔ Migration `20261121050216` با schedule زندهٔ job 14 و ثبت منبع canonical آن.
3. replay کامل migration set بازسازی‌شده در PostgreSQL 17 ایزوله و بررسی نهایی schedule، worker، ACL و RLS.
4. ادامهٔ QA candidateهای UI/APK فقط در PRهای Draft؛ تست فیزیکی Android هنوز لازم است و merge یا انتشار بدون تأیید صریح انجام نشود.

## ممیزی مسیر قیمت‌های تومانی — ۲۲ نوامبر ۲۰۲۶

- [x] آخرین main پیش از این ثبت: `91eb6f8cef2731f51135b09965e740d3576958c8`.
- [x] ساختار `index.html` بررسی شد: ۲۴۴ شناسه HTML یکتا و بدون تکرار؛ ۹ تب اصلی (داشبورد، بازار، بازار تومانی، خریدوفروش، سفارش‌ها، دارایی‌ها، تاریخچه، تنظیمات و مدیریت) به‌علاوه بخش‌های توکار جزئیات ارز، نمودار و اخبار.
- [x] مسیر بازار تومانی در UI بررسی شد: `loadTomanMarket()` از `market_toman_performance` می‌خواند؛ در صورت نبود ردیف تازه `refresh-toman-market-prices` را invoke می‌کند و هنگام بازبودن تب هر پنج دقیقه refresh خودکار دارد.
- [!] اختلاف قطعی منبع قیمت: تابع GitHub و تابع مستقر Supabase نسخه ۳ فقط `fetchNobitex()`, `fetchWallex()`, `fetchBitpin()` را اجرا می‌کنند. دو منبع موردتأیید کاربر یعنی Bit24 و Kifpool در مسیر قیمت تومانی نیستند؛ Bitpin منبع اضافی فعلی است. متن وضعیت UI نیز همین سه منبع را اعلام می‌کند.
- [x] شمارنده‌های فقط‌خواندنی: `market_prices=899`, `market_fx_rates=1`, `market_toman_prices=0`, `market_toman_price_history=0`, `exchange_asset_observations=4967`, `exchange_asset_sync_requests=2538`, `bit24_exchange_sync_requests=784`.
- [!] در بازه ۲۴ ساعته تا `2026-11-22 10:34 UTC`، ۲۵ درخواست OPTIONS با HTTP 200 و ۲۵ درخواست POST با HTTP 502 برای Edge Function ثبت شد. آخرین POST ناموفق `09:20:59 UTC` بود. لاگ gateway بدنه خطا را ندارد؛ علت دقیق ۵۰۲ (providerها در برابر cache/write) هنوز اثبات نشده است.
- [!] جدول‌های قیمت تومانی خالی‌اند؛ observationهای کشف فهرست بازار قیمت قابل اتکا محسوب نمی‌شوند. نمونه‌های Kifpool شامل `priceSellIRT` و `priceChangePercent` هستند، اما همچنین نمادهای سهامی مانند AALON/ACNON دیده شدند؛ تطبیق با کاتالوگ رمزارز و تأیید واحد/معنای bid/ask پیش از استفاده لازم است.
- [x] گزارش تفصیلی در `docs/TOMAN_MARKET_FEED_AUDIT_2026-11-22.md` ثبت شد.
- [x] این نوبت فقط خواندن GitHub/Supabase، بررسی schema و لاگ و مستندسازی بود. هیچ Edge Function deploy، RPC مالی، Migration، cron یا تغییر داده‌ای در Production انجام نشد.
- [ ] گام بعد: قرارداد و fixtureهای Bit24 و Kifpool را بررسی؛ adapterهای چهار منبع و آزمون‌های واحد/stale/timeout/partial failure را در CI آماده کن؛ logging ساختاریافته برای تفکیک علت ۵۰۲ اضافه کن. استقرار Production فقط پس از تأیید صریح کاربر.


## اصلاح مسیر ذخیره قیمت تومانی و علت تکرار 502 — ۲۳ نوامبر ۲۰۲۶
- [x] وضعیت Production فقط‌خواندنی بررسی شد: جدول `market_toman_prices` قید یکتای `(exchange, asset_symbol, quote_currency)` دارد؛ تابع قبلی هر بار POST ساده بدون `on_conflict` و بدون `resolution=merge-duplicates` ارسال می‌کرد.
- [x] snapshot فعلی: ۳۷۳ ردیف قیمت جاری و ۳۷۳ ردیف تاریخچه؛ آخرین زمان هر دو `2026-11-17 22:04:26 UTC`. داده‌های فعلی چند روز stale هستند.
- [x] در ۲۴ ساعت منتهی به `2026-11-22 23:14 UTC` تعداد ۲۱ POST با HTTP 502 و ۲۱ OPTIONS موفق برای Edge Function ثبت شد. POSTها `EDGE_FUNCTION_ERROR` داشتند؛ زمان اجرا حدود ۲٫۸ تا ۷٫۳ ثانیه بود. log داخلی قبلی علت providerها را تفکیک نمی‌کرد.
- [!] قید یکتا در کنار POST ساده، مسیر شکست قطعی هنگام تکرار کلیدهای موجود ایجاد می‌کند؛ این توضیح قوی برای stale ماندن قیمت‌هاست، هرچند خطاهای مستقل provider نیز ممکن است وجود داشته باشند.
- [x] اصلاح GitHub: upsert با `on_conflict=exchange,asset_symbol,quote_currency` و `Prefer: resolution=merge-duplicates,return=minimal`؛ حذف duplicateهای داخل batch بر اساس همان کلید؛ logging ساختاریافته و بدون پیام خام upstream/اطلاعات احراز هویت.
- [x] آزمون‌های Node برای dedupe، درخواست upsert و خلاصه امن خطاها اضافه شد؛ fixture PostgreSQL 17 با درج تکراری و rollback به CI افزوده شد.
- [!] اصلاح فقط در GitHub است؛ تابع Production هنوز نسخه ۳ است. هیچ deploy، refresh واقعی، یا نوشتن/حذف داده در Production انجام نشده است.
- [x] اجرای نهایی CI شماره `45082751825` موفق شد. [ ] گام بعد: Bit24/Kifpool را فقط پس از تأیید قرارداد API و سپس استقرار تابع فقط با تأیید صریح کاربر ادامه بده.


### نتیجه نهایی CI اصلاح upsert قیمت تومانی — ۲۳ نوامبر ۲۰۲۶
- [x] اجرای اول `45082686169` روی commit `c452d1e` یک خطای تست واقعی در دسته‌بندی HTTP نشان داد: regex به‌صورت double-escaped ذخیره شده بود و `HTTP 429` به `provider_error` تبدیل می‌شد.
- [x] اصلاح regex در commit `fe151109a9fd46c38a317f305785f0eb95449ee0` ثبت و فایل از `main` دوباره دریافت و تأیید شد.
- [x] اجرای نهایی `45082751825` روی commit `fe151109` با نتیجه `success` کامل شد؛ آزمون‌های Node/browser، آزمون PostgreSQL 17 برای upsert تکراری، تمام آزمون‌های widening، Market/Limit/Stop-Limit و آزمون‌های race همگی موفق شدند.
- [!] CI فقط کد مخزن و PostgreSQL دورریختنی را آزمود؛ Edge Function Production هنوز نسخه ۳ است و deploy/refresh واقعی انجام نشده است.

## گزارش اجرای روزانه — ۲۰۲۶-۱۱-۲۳: اصلاح نمایش تازگی بازار تومانی

### تغییر رابط و آزمون رگرسیون
- [x] HEAD مبنا در شروع این اقدام: `968010d37a175b947616167ed265953a2ed6b62c`.
- [x] Commit کد و آزمون: `83f0e3ceedaf7ce69129790a930e3916f5103e35` (`fix(market-ui): report observed Toman source freshness`).
- [x] `index.html`: شمار منبع اکنون از کلیدهای یکتای `exchange` در ردیف‌های واقعاً برگشتی محاسبه می‌شود؛ تعداد ردیف/منبع تازه و بیشترین `fetched_at` نمایش داده می‌شود. زمان خواندن مرورگر دیگر به‌جای زمان دریافت بازار معرفی نمی‌شود.
- [x] `tests/index-syntax.test.js`: آزمون مستقل helper برای تکرار منبع، تفاوت حروف بزرگ/کوچک، ردیف stale و timestamp واقعی اضافه شد.
- [x] اجرای Exact Decimal Run #1677، شناسه `45165054735`، روی همین commit شروع شد؛ مرحله Node/browser regression موفق است. در زمان ثبت این گزارش، مرحله PostgreSQL 17 و ادامه آزمون‌های مالی هنوز در حال اجرا بود؛ نتیجه کامل CI تا پایان آن ادعا نمی‌شود.
- [x] Android Build #193، شناسه `45165054765`، روی همین commit با نتیجه SUCCESS پایان یافت. Artifact: `14812559044`، حجم 3,524,865 bytes، SHA-256 `d0ad577bf805bc5b95b4037fdbad5efb5509a6f8465af9b18c12ab83706ed9ce`، انقضا `2026-12-07T11:26:38Z`. APK debug است؛ نصب فیزیکی روی Android هنوز آزمایش نشده است.

### Supabase Production — بررسی فقط‌خواندنی در ۲۳ نوامبر
- [x] پروژه `gfoaubfilhttnwjykaox` در `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018`؛ Migration ledger برابر ۵۵ و آخرین نسخه `20261121050216`.
- [x] Edge Function `refresh-toman-market-prices` در Production هنوز نسخه ۳ است. بدنه زنده هنوز POST ساده به `market_toman_prices` می‌فرستد و helperهای upsert/dedupe موجود در main را ندارد.
- [x] لاگ ۲۴ ساعت اخیر برای این تابع: ۲۳ درخواست POST با HTTP 502 و ۲۳ درخواست OPTIONS با HTTP 200. بنابراین ۲۰۰ها موفقیت refresh نیستند؛ فقط preflight هستند.
- [x] شمارش فقط‌خواندنی `market_toman_prices`: نوبیتکس ۲۲۱ ردیف و والکس ۱۵۲ ردیف؛ آخرین `fetched_at` برای هر دو `2026-11-17 22:04:26.622 UTC` و سن حدود ۸۰۰۰ دقیقه. در جدول قیمت جاری ردیفی از Bit24 یا Kifpool وجود ندارد.
- [x] Health Advisor بدون یافته بود. هشدارهای Security/Performance همچنان نیازمند بازبینی برنامه‌ریزی‌شده‌اند؛ هیچ grant، policy، index، Auth setting یا تابع Production تغییر نکرد.
- [!] کد اصلاح upsert در GitHub و تست PostgreSQL دورریختنی موجود است، اما تا استقرار صریحاً تأیید نشود، داده زنده همچنان تحت تأثیر تابع نسخه ۳ است.
- [x] هیچ refresh، worker، RPC مالی، Migration یا نوشتن/حذف داده‌ای در Production اجرا نشد؛ هیچ سفارش، معامله، رزرو، کیف پول، موجودی یا سابقه مالی تغییر نکرد.

### گام بعد
1. نتیجه نهایی Run #1677 را بررسی و فقط پس از پایان همه jobهای PostgreSQL/Stop-Limit وضعیت CI را SUCCESS اعلام کن.
2. قرارداد API رسمی Bit24 و Kifpool، معنای bid/ask، واحد تومان/ریال، نرخ‌محدودیت و مجوز استفاده از endpoint را مستند و fixture تهیه کن؛ تا پیش از آن adapter یا endpoint حدسی اضافه نشود.
3. اصلاح upsert تابع Production فقط پس از تأیید صریح کاربر deploy شود؛ سپس refresh واقعی صرفاً در چارچوب تأیید جداگانه و بدون اجرای هیچ RPC مالی انجام شود.


## گزارش تضمین کیفیت شبانه — ۲۰۲۶-۱۱-۲۴

### وضعیت تازه در آغاز نوبت
- HEAD شاخه `main` در شروع: `c7b024fc56a5e5004f8b1fbb49c71ad2fd8cab39`. آخرین تغییرات از checkpoint قبلی شامل اصلاح نمایش تازگی بازار در `83f0e3c` و ثبت گزارش آن در `c7b024f` بود؛ این نوبت آن تغییر را تکرار نکرد.
- Supabase Production `gfoaubfilhttnwjykaox`: وضعیت `ACTIVE_HEALTHY`، PostgreSQL 17.11.0.018؛ ۵۵ Migration و آخرین نسخه `20261121050216`.
- زمان‌بندی زنده بازار: job 13 هر ۱۰ دقیقه؛ job 14 در دقیقه‌های ۱ و ۳۱؛ job 17 از دقیقه ۵ و سپس هر ۱۰ دقیقه.
- Edge Function `refresh-toman-market-prices` همچنان نسخه ۳ است؛ بدنه مستقر هنوز POST ساده دارد و helper upsert/dedupe موجود در main را ندارد.
- در پنجره ۲۴ساعته لاگ تابع، ۱۰ درخواست POST با HTTP 502 و ۱۰ درخواست OPTIONS با HTTP 200 ثبت شد؛ آخرین POST در `2026-11-23T14:39:39Z` بود. پاسخ OPTIONS موفقیت دریافت قیمت نیست.
- جدول قیمت جاری ۳۷۳ ردیف دارد: Nobitex تعداد ۲۲۱ و Wallex تعداد ۱۵۲؛ آخرین `fetched_at` برای هر دو `2026-11-17 22:04:26.622 UTC` است. تاریخچه نیز ۳۷۳ ردیف و آخرین ثبت هم‌زمان دارد. تعریف زنده view، داده غیر `iran_market` را پس از ۵ دقیقه stale می‌کند؛ بنابراین قیمت‌های موجود در این snapshot قدیمی‌اند.
- Migration ledger و زمان‌بندی زنده از Production به‌صورت فقط‌خواندنی خوانده شدند؛ هیچ Migration یا تاریخچه‌ای تغییر نکرد.

### اقدام این نوبت: مقاوم‌سازی خطای خواندن بازار تومانی
- [x] در `index.html`، شکست خواندن view بازار دیگر به‌صورت promise ردشده و spinner باقی‌مانده رها نمی‌شود؛ پیام خطای فارسی امن و وضعیت خطا نمایش داده می‌شود و تابع `false` برمی‌گرداند.
- [x] `refreshTomanMarket()` اکنون بین موفقیت ذخیره و شکست بازخوانی جدول تمایز می‌گذارد و در صورت شکست خواندن، پیام موفقیت کاذب نشان نمی‌دهد.
- [x] فقط `is_stale === false` به‌عنوان داده تازه شمرده می‌شود؛ مقدار null/ناموجود با برچسب «وضعیت نامشخص» نمایش داده می‌شود و تازه تلقی نمی‌شود.
- [x] آزمون‌های رگرسیون برای خطای Supabase، جلوگیری از نشت متن خطای داخلی، تازگی نامشخص و تفاوت موفقیت نوشتن/شکست بازخوانی اضافه شد.
- [x] Commit کد: `17e8898eae8ad0ec6a57d54f50e08e7302f3aad2`.
- [x] Commit آزمون: `940cfc2514b59e328c1a87cc66c0d1bc8f94e57c`.
- [x] پس از هر commit فایل مربوطه دوباره از main دریافت و markerهای تغییر تأیید شدند.
- [!] نتیجه CI مربوط به push این نوبت باید از Actions خوانده شود؛ تا پیش از مشاهده نتیجه نهایی، موفقیت CI ادعا نشود.

### محدودیت و ایمنی
- هیچ Edge Function مستقر نشد و هیچ refresh یا worker روی Production اجرا نشد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول، تراکنش یا سابقه مالی ایجاد یا تغییر نکرد.
- هیچ Migration، Cron، Grant، Policy، تنظیم Auth یا ایندکسی تغییر نکرد.
- ریسک عملیاتی اصلی پابرجاست: داده تومانی stale است و نسخه ۳ تابع مستقر هنوز 502 می‌دهد. استقرار اصلاح upsert همچنان نیازمند تأیید صریح کاربر است.

### گام بعد
1. وضعیت Actions برای commit آزمون را بررسی کن و هر شکست را فقط در محیط CI دورریختنی اصلاح کن.
2. پیش از هر استقرار، diff کامل نسخه main با تابع مستقر، وابستگی‌ها، verify_jwt و secret usage را بازبینی کن؛ deploy بدون تأیید صریح ممنوع است.
3. پس از تأیید استقرار، ابتدا فقط version و logs را بررسی کن؛ اجرای refresh واقعی جداگانه و با مجوز مستقل انجام شود.
4. بازیابی منابع Migration مفقود و حل اختلاف timestamp پیش از هر db push ادامه یابد.


## گزارش QA و ممیزی schema موتور Stop-Limit — ۲۰۲۶-۱۱-۲۴

### وضعیت مخزن و CI
- [x] HEAD نهایی پیش از ثبت این گزارش: `e782b54e6d9bc953dfbd94127c6aba4a4367401d`.
- [x] Commit `cc4f700269bd2c87cbd592e4c8122e420c9c5988`: افزودن fingerprint فقط‌خواندنی Production و آزمون ایمنی آن، به‌روزرسانی `docs/STOP_LIMIT_QA_MATRIX.md`.
- [x] Commit `e782b54e6d9bc953dfbd94127c6aba4a4367401d`: اصلاح escaping در تست Node fingerprint.
- [x] Exact-decimal Run #1843 (`45377434232`) روی `e782b54` با نتیجه `success` تمام شد؛ تمام مراحل Node/browser و PostgreSQL 17 دورریختنی، از جمله Stop-Limit child execution/cancel race، parent-child lifecycle و TP/SL lifecycle موفق شدند.
- [x] Run #1841 (`45377323145`) روی commit اولیهٔ artifact در مرحلهٔ Node/browser شکست خورد؛ علت، escaping نادرست regex در تست تازه بود. اصلاح در `e782b54` ثبت و Run #1843 سبز شد. شکست اولیه پنهان یا به‌عنوان موفقیت گزارش نشده است.
- [x] Exact-decimal Run #1753 (`45285146268`) روی HEAD قبلی `e5d4af7` نیز موفق بود.

### اقدام اجرایی
- [x] `supabase/audit/stop_limit_schema_fingerprint.sql` اضافه شد. یک query واحد و فقط‌خواندنی است که نسخه PostgreSQL، ستون‌ها، constraints، indexes، triggers، RLS policies، table grants، تعریف و ACL توابع مالی مرتبط، و زمان‌بندی cron را از catalog می‌گیرد.
- [x] `tests/stop-limit-production-audit.test.js` اضافه شد؛ آزمون تضمین می‌کند فایل فقط یک query خواندنی باشد، مستقیماً جدول‌های مالی را scan نکند و تمام اجزای لازم برای fingerprint را پوشش دهد.
- [x] همان query با موفقیت روی Supabase Production اجرا شد؛ فقط metadata و تعریف اشیا خوانده شد، نه ردیف‌های سفارش/معامله/کیف پول.

### وضعیت Supabase Production
- [x] پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`.
- [x] Migration ledger: 55 مورد؛ آخرین نسخه `20261121050216`.
- [x] Development Branchها: فهرست خالی؛ هیچ branch یا پروژهٔ جدیدی ایجاد نشد.
- [x] cron job 8، `digiarz-limit-orders` و job 12، `digiarz-stop-limit-orders` هر دو هر دقیقه زمان‌بندی شده‌اند؛ هیچ‌کدام تغییر یا دستی اجرا نشد.
- [x] `place_stop_limit_order`، `cancel_stop_limit_order` و RPCهای ثبت/لغو TP-SL از نوع SECURITY DEFINER، با owner برابر postgres و search_path خالی‌اند؛ EXECUTE برای authenticated و service_role دارند، نه anon.
- [x] Workerهای `process_stop_limit_orders`، `process_limit_orders` و `process_conditional_orders` فقط برای service_role قابل اجرا هستند؛ anon و authenticated اجازه اجرا ندارند.
- [x] RLS روی orders، conditional_orders، order_reservations، trades، asset_balances، wallets و market_prices فعال است. policyهای جداول مالی کاربرمحور فقط ردیف‌های متعلق به همان کاربر را برای خواندن می‌دهند؛ market_prices خواندن عمومی دارد.
- [x] دو trigger پیش از INSERT روی orders و trades، تابع `private.guard_active_account_writes()` را اجرا می‌کنند.
- [x] Health Advisor بدون یافته است.
- [!] Security Advisor: 15 مورد RLS enabled/no policy، دو SECURITY DEFINER قابل اجرا برای anon، 23 مورد قابل اجرا برای authenticated و محافظت رمزهای افشاشدهٔ غیرفعال. این موارد هشدار/یافتهٔ advisor هستند و به‌تنهایی اثبات سوءاستفاده نیستند؛ هیچ grant، policy یا Auth setting تغییر نکرد.
- [!] Performance Advisor: 9 foreign key بدون index پوشاننده، 11 مورد auth_rls_initplan، دو جدول بدون primary key و 13 index بدون استفاده. هیچ index یا policy تغییر نکرد.

### بازبینی ساختار رابط کاربری
- [x] `index.html` شاخه main از نظر ساختار ایستا بررسی شد: 244 شناسه یکتا و بدون تکرار؛ 9 مقدار مسیر صفحه شامل dashboard، markets، toman، trade، orders، assets، history، settings و admin.
- [x] PR #60 با عنوان Phase 1 independent UI layer در حالت Draft باز است؛ شاخه `redesign/phase1-clean-2026`، آزمون CI شماره 1840 موفق. این تغییرات UI هنوز merge نشده و هیچ merge یا انتشار انجام نشد.

### دروازه‌های باز و گام بعد
1. fingerprint فعلی فقط snapshot metadata است؛ هنوز harness کامل PostgreSQL 17 با DDL/ACL دقیق Production ساخته نشده است. گام بعد: تولید fixture ایزوله از fingerprint و تطبیق با migration/source قبل از اجرای source-faithful Stop-Limit.
2. چرخهٔ parent Stop-Limit → child Limit باید در harness منطبق با Production با partial/full fill، لغو، مصرف/آزادسازی reservation، idempotency و race هم‌زمان دوباره اجرا شود.
3. Development Branch Supabase در دسترس نیست؛ ایجاد branch/project جدید و هزینه احتمالی بدون تأیید انجام نمی‌شود.
4. UI PR #60 پس از آزمون بصری WebView/Android بازبینی شود؛ تا قبل از تأیید و QA بصری، merge نشود.

### مرز ایمنی
- هیچ سفارش، معامله، reservation، wallet، balance، transaction یا سابقهٔ مالی Production ایجاد یا تغییر نکرد.
- هیچ worker یا RPC مالی روی کاربر واقعی اجرا نشد.
- هیچ migration، deploy، cron، grant، policy، Auth setting یا انتشار APK انجام نشد.


## Nightly QA — protect Toman current-price rows from partial provider snapshots — 2026-11-25

### Fresh starting state
- [x] Re-read `main`, the latest commits, `IMPLEMENTATION_STATUS.md`, tests, and the live Supabase project before making changes. Starting HEAD: `394c4dd9922cb2cdfa3d14e1a354a09c38840999`.
- [x] The latest completed work from 2026-11-24 was the Stop-Limit production schema fingerprint and its read-only safety test. That work was not repeated.
- [x] Production project `gfoaubfilhttnwjykaox` is `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.018`; migration ledger contains 55 entries and latest version is `20261121050216`.
- [x] `refresh-toman-market-prices` is still deployed at version 3 with `verify_jwt=true`. Its deployed source still uses the older plain POST and destructive current-price cleanup. The main-branch source already uses upsert, but still contained the same cleanup block before this fix.
- [x] The live `market_toman_performance` view selects the latest row per exchange/asset and marks non-`iran_market` data stale after five minutes. Retaining older rows therefore preserves a truthful stale marker instead of presenting them as fresh.
- [x] Security Advisor: 15 RLS-enabled/no-policy findings, 2 anon-executable SECURITY DEFINER functions (`get_admin_market_listings`, `get_exchange_discovered_market_assets`), 23 authenticated-executable SECURITY DEFINER findings, and leaked-password protection disabled. Health Advisor returned no findings. Performance Advisor reported 9 unindexed foreign keys, 11 RLS initplan warnings, 2 backup tables without primary keys, and 13 unused indexes.
- [x] The 2 anon-executable functions remain a separate security-review item; no grants or function privileges were changed.

### Priority gap and correction
- [x] Found a destructive path in `refresh-toman-market-prices/index.ts`: after accepting any non-empty set of fulfilled provider rows, the function deleted every older current-price row for each exchange represented in that batch.
- [!] Because provider calls use `Promise.allSettled` and individual source responses can be partial/truncated while still non-empty, the returned rows do not prove a complete exchange snapshot. The cleanup could therefore delete valid symbols omitted from a partial response.
- [x] Removed automatic DELETE cleanup from the GitHub source. Omitted rows are retained and the existing performance view marks old `fetched_at` values stale. A separate reviewed retention policy can be designed later if table growth warrants it.
- [x] Added a regression test that rejects the destructive DELETE path and confirms the handler retains omitted rows.
- [!] This is a repository-only correction. Production Edge Function version 3 has not been deployed or changed.

### Files and commits
- `supabase/functions/refresh-toman-market-prices/index.ts` — remove automatic stale-row deletion.
- `tests/toman-market-persistence.test.js` — guard against reintroducing DELETE cleanup.
- Commits are recorded in the GitHub commit history for this section; file contents and blob SHAs were re-fetched after each commit.

### Verification and safety
- [x] The exact `market_toman_performance` view definition was read-only inspected; it marks non-Iran-market rows stale after five minutes.
- [x] The Stop-Limit production fingerprint SQL was executed as a read-only catalog query; it reads schema metadata and cron metadata, not order/trade/wallet/reservation rows.
- [x] GitHub Actions Run #1964 (`45503827911`) on final code/test commit `0baf402c211bc8165057bdd1323cd17c52d9f797` completed with `success`; all 25 steps passed, including Node/browser, PostgreSQL 17, Toman upsert, exact-decimal widening, Market/Limit, Stop-Limit/TP-SL lifecycle and two-session race tests.
- [ ] Deno type-check / deployed-function parity has not been run in this turn.
- [x] No Supabase migration, function deployment, refresh invocation, worker/RPC, cron, grant, policy, Auth setting, or financial row was changed.
- [x] No order, trade, reservation, wallet, balance, transaction, or financial-history data was created, updated, or deleted.

### Next steps
1. Review the two anon-executable SECURITY DEFINER functions and verify they expose only intentionally public market metadata; do not change grants until owner approval.
2. Add an explicit bounded-retention design only if stale-row growth becomes material; it must never prune based on a non-empty partial provider response.
3. Deploy the corrected Edge Function only after explicit user approval; then separately authorize any real refresh operation.
4. Continue reconstructing the missing migration sources and exact Production-to-test PostgreSQL 17 parity before full source-faithful Stop-Limit lifecycle testing.


### Regression-guard correction — 2026-11-25
- [x] Re-read the newly committed test and tightened its source guard to match the SQL/HTTP verb token `DELETE` directly, avoiding an over-escaped whitespace pattern.
- [x] Test file re-fetched after commit and exact content verified.
- [x] Final GitHub Actions Run #1964 (`45503827911`) completed with `success` on `0baf402`; the tightened `DELETE` regression guard passed in the Node/browser step and all remaining PostgreSQL lifecycle steps passed.


## Daily execution report — 2026-11-25 — Stop-Limit Production-source QA

### Verified starting state
- Re-read GitHub `main`, `IMPLEMENTATION_STATUS.md`, `docs/STOP_LIMIT_QA_MATRIX.md`, workflow, migrations, tests, and UI structure. Starting `main` HEAD was `ebaa65e69c0c981f9af08180ec789abcf84330f1`; no prior chat note was treated as current state.
- The exact-decimal CI Run #1964 (`45503827911`) was independently rechecked as successful on `0baf402`.
- UI static inventory: `index.html` is 492,996 bytes with 244 unique IDs, 9 navigation routes (`dashboard`, `markets`, `toman`, `trade`, `orders`, `assets`, `history`, `settings`, `admin`), RTL direction, and viewport metadata. `src/` contains `daily-ads.js`, `decimal.js`, `market-holdings.js`, and `pwa-install.js`. No UI file was changed in this Stop-Limit-focused run.
- Supabase `gfoaubfilhttnwjykaox` remains `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.018`; ledger 55, local migration files 40, no Development Branch. Reconciliation still reports 17 applied SQL sources missing locally, 20 timestamp mismatches, and two local-only older market-price function replacements; `db push` remains unsafe.
- Live jobs 8 (`digiarz-limit-orders`) and 12 (`digiarz-stop-limit-orders`) remain active every minute. No worker was manually invoked.
- Aggregate-only Production counts: orders 0, trades 0, reservations 0, conditional orders 0. No financial row was read.
- Current Stop-Limit ACL snapshot: placement/cancel RPCs are executable by `authenticated` and `service_role`, not `anon`; `process_stop_limit_orders` is executable by `service_role` only. Active-account INSERT triggers remain on `orders` and `trades`.

### Work completed
- Captured the live `process_stop_limit_orders()` definition as a test-only SQL snapshot. The read-only catalog fingerprint recorded in Production is `66357ab4a2247019f22a8b6ab6eac6fe`; the snapshot is not a migration and was never applied to Production.
- Added a fail-fast `place_limit_order` sentinel and a disposable PostgreSQL regression for the Production worker's invalid-reservation branch. Ten separate autocommit calls must reject the parent and conditional order after attempt 10, retain the manual-review reason, create no child order, and leave invalid reservation arithmetic untouched.
- Added a Node source-parity test that verifies the captured worker contract, equality of the draft worker and current CI fixture, and explicitly distinguishes their child-row lock scope from Production.
- Added a dedicated PostgreSQL 17 disposable CI step and updated `docs/STOP_LIMIT_QA_MATRIX.md` with the live evidence and remaining gates.

### Important source-parity finding
- Production's synchronization query locks `conditional_orders` and the parent `orders` row (`FOR UPDATE OF c,parent SKIP LOCKED`); it reads but does not include the child row in that lock list.
- The draft and CI fixture use `FOR UPDATE OF c,parent,child SKIP LOCKED`. Their normalized bodies match each other, but not this Production lock scope. This is a concurrency-semantic difference requiring review; it is not being labeled a defect or deployed automatically.
- The new Production snapshot regression covers the fail-closed invalid-reservation branch only. Full valid trigger → child Limit execution still uses the draft candidate because the authoritative `place_limit_order` source and complete base DDL are not yet locally recoverable.

### CI result and commit trail
- Exact-decimal workflow Run #1974 (`45602256035`) completed with `success` on `e9339bdc662a35612b54b78dda5d7168dbcdf4b8`. Node/browser tests, existing PostgreSQL 17 arithmetic/lifecycle/race steps, and the new captured-Production invalid-reservation regression all passed.
- Initial runs #1970–#1973 exposed test-harness regex/SQL-terminator/fingerprint-extraction issues; these were corrected before Run #1974. Do not treat those failed attempts as successful evidence.
- Main commits for this work include `dd55b71` (Production worker snapshot), `7907411` (retry-exhaustion regression SQL), `1a3285e` (source-parity test), `42b769a` (fail-fast sentinel), `772985c` (workflow step), `22e84a7` / `f43f4f4` / `47ff5f1` / `e9339bd` (test corrections), and `b11b752` (QA matrix update).

### Other current blocker — Toman market
- Production Edge Function `refresh-toman-market-prices` is still deployed at version 3. Its live source still contains a DELETE cleanup path and uses Nobitex, Wallex, and Bitpin; Bit24 and Kifpool are not connected in this function.
- `market_toman_prices` and history each contain 373 rows, but the newest current-price `fetched_at` is 2026-11-17 and none are fresh within five minutes. In the last 24-hour log window, the function had 37 POST 502 responses and 37 OPTIONS 200 preflights.
- The safer no-prune/upsert source on GitHub is not deployed. No deployment or refresh was attempted because Production deployment requires explicit approval.

### Safety and next steps
- No Production order, trade, reservation, wallet, balance, transaction, migration, grant, RLS policy, function, cron job, or Edge Function was changed. Only aggregate counts and catalog metadata were read; all new financial-path tests ran in disposable GitHub Actions PostgreSQL 17.
1. Recover the authoritative missing `place_limit_order` and base-schema SQL from a trusted deployment artifact/backup; do not reconstruct from names or draft files.
2. Build a complete disposable PostgreSQL 17 schema/ACL parity harness, then test the exact Production worker's valid trigger, child Limit placement, partial/full fills, cancellation, idempotency, and two-session races.
3. Review the Production-versus-candidate child-row lock difference before proposing any migration.
4. Keep `supabase db push`, function deployment, grant/policy changes, and all Production financial writes blocked pending explicit approval.
5. After the Stop-Limit gate, return to the Toman market page/provider work and the four approved Iranian sources; do not report stale prices as live.


## گزارش تضمین کیفیت شبانه — ۲۰۲۶-۱۱-۲۶ — ثبت منبع واقعی RPCهای Limit

### وضعیت آغاز
- HEAD شاخه `main` در شروع این نوبت: `16913f81808c022351c05fa12c69e649db552b39`.
- آخرین کار تکمیل‌شده، آزمون شاخه fail-closed مربوط به worker واقعی Stop-Limit و ثبت تفاوت lock scope بین worker Production و candidate بود؛ تکرار نشد.
- Supabase `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ ledger برابر ۵۵ Migration و آخرین نسخه `20261121050216`.
- CI Run #1974 (`45602256035`) روی commit `e9339bd` دوباره خوانده شد؛ هر ۲۲ مرحله اصلی و cleanup موفق‌اند.
- Worker زنده `process_stop_limit_orders()` همچنان fingerprint برابر `66357ab4a2247019f22a8b6ab6eac6fe` دارد؛ بنابراین snapshot ثبت‌شده در نوبت قبل هنوز با تعریف زنده منطبق است.
- Cron job 8 و 12 فعال‌اند و هر دو هر دقیقه زمان‌بندی شده‌اند؛ هیچ‌کدام دستی اجرا نشدند.

### شکاف اولویت‌دار
- آزمون جدید Production-source قبلی فقط بدنه واقعی `process_stop_limit_orders()` و شاخه invalid-reservation را پوشش می‌داد.
- دو entrypoint واقعی که worker/لغو Stop-Limit به آن‌ها وابسته‌اند، یعنی `place_limit_order()` و `cancel_limit_order()`، هنوز snapshot منبع Production و guard مستقل در CI نداشتند. در نتیجه lifecycle کامل candidate به‌تنهایی parity واقعی این دو RPC را اثبات نمی‌کرد.

### اقدام انجام‌شده در GitHub
- [x] تعریف زنده هر دو RPC با یک SELECT از `pg_proc` و `pg_get_functiondef` خوانده شد؛ هیچ جدول سفارش، معامله، رزرو، موجودی یا کیف پول خوانده نشد.
- [x] fingerprintهای زنده ثبت شدند: `place_limit_order=3eab167c47bf8ff2e1705b9f243380ec` و `cancel_limit_order=69360684173b6aabebc5ff4e4de2eed9`.
- [x] مالک هر دو `postgres`، نوع هر دو `SECURITY DEFINER` و `search_path` خالی تأیید شد.
- [x] ACL هر دو: `anon=false`، `authenticated=true`، `service_role=true`.
- [x] دو snapshot صرفاً آزمایشی در `supabase/tests/stop_limit_production_place_limit_order_snapshot.sql` و `supabase/tests/stop_limit_production_cancel_limit_order_snapshot.sql` اضافه شد. هر دو header صریح دارند که migration نیستند و نباید روی Production اجرا شوند.
- [x] آزمون Node جدید برای fingerprint دقیق و قراردادهای امنیت/حسابداری مهم اضافه شد: احراز هویت از `auth.uid()`، فعال بودن حساب، pair مجاز، قفل ردیف wallet/asset، محاسبه رزروهای فعال، درج atomic سفارش و رزرو، لغو user-scoped و آزادسازی دقیق مانده رزرو.
- [x] workflow موجود از طریق `node --test tests/*.test.js` آزمون جدید را خودکار کشف می‌کند؛ workflow تغییر نکرد.
- [!] نتیجه CI کامیت‌های این نوبت تا زمان بازخوانی run جدید تأیید نشده و موفقیت آن ادعا نمی‌شود.

### فایل‌ها
- `supabase/tests/stop_limit_production_place_limit_order_snapshot.sql`
- `supabase/tests/stop_limit_production_cancel_limit_order_snapshot.sql`
- `tests/stop-limit-production-entrypoint-source.test.js`
- `docs/STOP_LIMIT_QA_MATRIX.md`
- `IMPLEMENTATION_STATUS.md`

### محدودیت‌ها و ایمنی
- این تغییر منبع دو RPC را برای QA قابل بازبینی می‌کند؛ جایگزین base DDL مفقود و harness کامل PostgreSQL 17 با schema/ACL دقیق Production نیست.
- ۱۷ منبع Migration اعمال‌شده هنوز در main فایل SQL ندارند، ۲۰ اختلاف timestamp و دو فایل local-only پرریسک همچنان باز هستند؛ `supabase db push` ایمن نیست.
- هیچ RPC/worker روی Production اجرا نشد؛ هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد.
- هیچ Migration، تابع، grant، policy، cron، Edge Function یا تنظیم Auth تغییر نکرد.

### گام بعد
1. CI اجراشده روی commit جدید را از GitHub Actions بازخوانی کن؛ در صورت شکست فقط آزمون source-contract را اصلاح کن.
2. منبع معتبر DDL جداول `orders`, `order_reservations`, `wallets`, `asset_balances`, `conditional_orders` و trigger/constraintهای وابسته را از artifact یا migration معتبر بازیابی کن.
3. پس از بازیابی schema، snapshotهای واقعی `place_limit_order`, `cancel_limit_order` و worker را در PostgreSQL 17 دورریختنی اجرا کن؛ سپس partial/full fill، cancel/trigger race و idempotency را روی همان source اجرا کن.
4. اختلاف قفل child row در worker Production (`c,parent`) با candidate (`c,parent,child`) را جداگانه تحلیل کن؛ بدون تأیید، Production را تغییر نده.
5. `db push`، deploy تابع و هر تغییر مجوز حساس همچنان مسدود بماند.


### پس‌آزمون محلی و بازبینی نهایی — ۲۰۲۶-۱۱-۲۶
- [x] محتوای سه فایل جدید از main دریافت شد و با نسخه‌های محلی آزمون از طریق Git blob SHA تطبیق byte-for-byte داشت: test `2cadc6bc7773a15a458b648557c4d15efc249bd2`، snapshot ثبت Limit `9e9d619196bc9ce4104d6208aed7cbe853465d18`، snapshot لغو Limit `18c363097173939429756f56fe9773e554937f39`.
- [x] `node --check` با Node.js `v22.16.0` روی همان محتوای دقیق آزمون موفق شد.
- [x] `node --test` برای `stop-limit-production-entrypoint-source.test.js` اجرا شد: ۵ آزمون، ۵ موفق، صفر شکست.
- [x] تطبیق مستقیم snapshotهای GitHub با خروجی تازه `pg_get_functiondef` در Production نیز byte-for-byte موفق شد؛ fingerprintها و ACLهای ثبت‌شده با وضعیت زنده برابرند.
- [!] GitHub Combined Status برای کامیت نهایی در این اتصال خالی برگشت و ابزار workflow فقط اجراهای pull-request را نمایش می‌دهد؛ بنابراین نتیجهٔ push-triggered CI برای کامیت‌های جدید هنوز قابل تأیید نیست. CI قبلی Run #1974 روی commit `e9339bd` موفق بود، اما آن را به این commitهای جدید تعمیم نمی‌دهیم.


## تکمیل منبع‌وفاداری Worker سفارش Limit برای QA Stop-Limit — ۲۰۲۶-۱۱-۲۶

### وضعیت مبنا و اقدام
- HEAD شاخه `main` پیش از این اقدام: `9855d6ea6cd188a5621c4e2c28c55e4cfb4d2587`.
- Supabase `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018`؛ ledger برابر ۵۵ Migration و آخرین نسخه `20261121050216`.
- تعریف زنده `public.process_limit_orders()` فقط از کاتالوگ PostgreSQL خوانده شد؛ fingerprint برابر `00ab429596fb99392666632967cde9c0`.
- مالک `postgres`، `SECURITY DEFINER`، `search_path=""` و ACL تأیید شد: `anon=false`، `authenticated=false`، `service_role=true`.
- [x] snapshot صرفاً آزمایشی در `supabase/tests/stop_limit_production_process_limit_orders_snapshot.sql` ثبت شد.
- [x] آزمون source-contract در `tests/stop-limit-production-limit-worker-source.test.js` اضافه شد: fingerprint، قفل advisory و ردیف سفارش، حساب فعال، جفت فعال، تازگی قیمت، اعتبار رزرو، قفل کیف پول، fill حداکثر ۲۵٪، و ثبت order/reservation/trade/transaction را بررسی می‌کند.
- [x] آزمون عمداً شکاف فعلی quantization تسویه USDT را نیز ثبت می‌کند: `v_gross` و `v_fee` بدون round صریح هشت‌رقمی محاسبه می‌شوند. این مورد هنوز اصلاح نشده و باید پیش از rollout مالی بازبینی شود.
- [x] Exact-decimal Run #2062 (`45717025545`) روی HEAD قبلی `9855d6e` موفق بود؛ نتیجه آن به commit جدید تعمیم داده نمی‌شود.

### محدودیت و ایمنی
- این snapshot برای QA است، migration نیست و روی Production اجرا نشده است.
- هیچ worker/RPC مالی اجرا نشد و هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی خوانده/تغییر داده نشد.
- هیچ schema، migration، grant، RLS، cron، Edge Function یا تنظیم Auth تغییر نکرد.
- هنوز ۱۷ منبع SQL از ۵۵ Migration اعمال‌شده در مخزن موجود نیست و ۲۰ اختلاف timestamp باز است؛ Development Branch ایزوله نیز در پروژه فعلی موجود نیست. ساخت محیط کامل source-faithful همچنان مسدود به بازیابی DDL معتبر است.

### نتیجه و گام بعد
- نتیجه CI برای آزمون تازه پس از push باید جداگانه بررسی شود.
- سپس DDL پایه جداول مالی و trigger/constraintهای وابسته از منبع معتبر بازیابی و harness PostgreSQL 17 دورریختنی ساخته شود.
- اجرای جزئی/کامل، لغو، idempotency و raceهای parent-child فقط در همان محیط ایزوله انجام شود.
- پیش از هر انتشار، محاسبه و quantization هشت‌رقمی USDT در worker بازبینی و با آزمون حسابداری مستقل اثبات شود.


### نتیجه CI و بازبینی داده بازار — ۲۰۲۶-۱۱-۲۶
- [x] Exact-decimal Run #2111 (`45811382494`) روی commit `882591331c8d303c4d4eeb95ebc7f99e2efeb731` با نتیجه `success` پایان یافت. مرحله Node/browser و تمام ۲۲ مرحله اصلی PostgreSQL 17، شامل Limit worker، لغو، raceهای دو نشست، Stop-Limit parent/child، regression شاخه invalid-reservation و TP/SL موفق شدند؛ cleanup نیز موفق بود.
- [x] آزمون source-contract تازهٔ `process_limit_orders()` در مرحله Node/browser اجرا شد؛ این آزمون فقط snapshot منبع را بررسی می‌کند و Worker زنده را اجرا نمی‌کند.
- [!] همهٔ سناریوهای چرخه کامل در PostgreSQL دورریختنی GitHub Actions اجرا شده‌اند؛ این نتیجه جایگزین محیط Supabase ایزوله با schema/ACL دقیق Production نیست.
- [!] شکاف quantization تسویه USDT در تابع زنده `process_limit_orders()` همچنان باز است: gross و fee بدون round صریح ۸ رقمی محاسبه می‌شوند. هیچ اصلاحی روی Production انجام نشده است.
- [x] بازبینی فقط‌خواندنی بازار تومانی: `market_toman_prices` شامل ۳۷۳ ردیف است (نوبیتکس ۲۲۱، والکس ۱۵۲)؛ آخرین `fetched_at` برابر `2026-11-17 22:04:26 UTC` و تعداد ردیف تازه در ۵ دقیقه صفر است.
- [x] لاگ ۲۴ ساعت اخیر تابع Production `refresh-toman-market-prices` نسخه ۳: تعداد ۱۵ درخواست POST با 502 و ۱۶ درخواست OPTIONS با 200. پاسخ OPTIONS موفقیت دریافت/ذخیره قیمت را ثابت نمی‌کند.
- [!] تابع Production هنوز سه provider نوبیتکس/والکس/بیت‌پین و مسیر DELETE دارد؛ نسخه main از upsert بدون prune استفاده می‌کند، اما هنوز بیت‌۲۴ و کیف پول من در این تابع متصل نشده‌اند. هیچ Deploy یا refresh دستی انجام نشد.

### گام بعد
1. بازیابی DDL معتبر جداول مالی و trigger/constraintهای پایه؛ سپس ساخت harness PostgreSQL 17 با تطبیق schema/ACL.
2. بررسی و طراحی اصلاح quantization تسویه USDT برای Worker واقعی، با آزمون‌های مرزی gross/fee/net و رزرو؛ بدون تغییر Production.
3. پس از دروازه Stop-Limit، بازگشت به اتصال چهار منبع قیمت تومانی و اصلاح مسیر UI؛ داده کهنه نباید زنده نمایش داده شود.


## ممیزی حسابداری تسویه Limit و وضعیت زنده بازار — ۲۰۲۶-۱۱-۲۷

### مبنای تازه
- [x] HEAD شاخه `main` هنگام بررسی: `6916b940f63877f0f2589ad1652791b85e01d823`؛ آخرین تغییر قبل از این ممیزی ثبت نتیجه CI برای Worker بود.
- [x] Supabase `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ ledger زنده ۵۵ Migration دارد و آخرین نسخه `20261121050216` است.
- [x] منبع زنده `public.process_limit_orders()` دوباره با `pg_get_functiondef` خوانده شد؛ MD5 همچنان `00ab429596fb99392666632967cde9c0` است. مالک `postgres`، `SECURITY DEFINER`، `search_path=""` و ACL برابر `anon=false`، `authenticated=false`، `service_role=true` تأیید شد.
- [x] نوع ستون‌ها از `information_schema.columns` فقط‌خواندنی بررسی شد: `wallets.balance_usdt numeric(24,8)`، `transactions.amount numeric(24,8)`؛ سه ستون `order_reservations.reserved_amount/consumed_amount/released_amount` از نوع `numeric` بدون typmod هستند.
- [x] یک محاسبهٔ فقط‌خواندنی با ثابت‌های ساختگی و بدون خواندن هیچ ردیف کاربر اجرا شد. با موجودی شروع `100.00000000` و fill برابر `0.000000005`، ذخیرهٔ موجودی پس از تفریق و cast به `numeric(24,8)` برابر `100.00000000` باقی می‌ماند (کاهش ثبت‌شده صفر)، مقدار تراکنش cast‌شده `0.00000001` می‌شود و رزرو می‌تواند مقدار دقیق `0.000000005` را مصرف‌شده ثبت کند. این مثال اختلاف مقیاس ذخیره‌سازی را اثبات می‌کند؛ وقوع آن در معاملات واقعی یا وجود چنین سفارش‌هایی ادعا نمی‌شود.
- [!] در Worker زنده، `v_gross := v_qty * v_market_price` و `v_fee := v_gross * v_fee_rate` بدون quantization صریح هشت‌رقمی هستند؛ سپس مقدار مصرف رزرو با دقت نامحدود محاسبه می‌شود، درحالی‌که موجودی و دفتر تراکنش فقط هشت رقم اعشار ذخیره می‌کنند. این یک دروازهٔ صحت حسابداری پیش از rollout است، نه مجوز تغییر Worker زنده.
- [x] Candidate آزمایشی `supabase/drafts/2026-11-15_exact_decimal_process_limit_orders.sql` هر fill را به ۸ رقم USDT گرد می‌کند، gross صفرشده را رد می‌کند و رزرو باقی‌مانده را بر مبنای همان مقیاس محاسبه می‌کند. Candidate همچنان Draft است.
- [x] GitHub Actions Exact-decimal Run #2111 (`45811382494`) با نتیجه `success` و ۲۲ مرحله اصلی PostgreSQL 17/Node و cleanup موفق روی commit `882591331c8d303c4d4eeb95ebc7f99e2efeb731` اجرا شده است؛ تست چرخهٔ چهار fill و تطبیق wallet/reservation/transaction روی Candidate موفق بود. این اجرا به HEAD مستندات بعدی تعمیم داده نمی‌شود؛ Combined Status برای HEAD فعلی `6916b94` خالی است.
- [x] وضعیت قیمت تومانی با query فقط‌خواندنی تازه شد: ۳۷۳ ردیف جاری (Nobitex=221، Wallex=152)، آخرین دریافت `2026-11-17 22:04:26.622 UTC` و صفر ردیف تازه در پنج دقیقه. تاریخچه نیز ۳۷۳ ردیف دارد و جدیدترین زمان آن همان timestamp است.
- [x] لاگ‌های ۲۴ ساعت اخیر Edge Function زنده `refresh-toman-market-prices` نسخه ۳: تعداد ۲۲ درخواست POST با 502 و ۲۳ درخواست OPTIONS با 200؛ بازهٔ درخواست‌های ثبت‌شده `2026-11-26 06:43:19 UTC` تا `2026-11-26 19:17:16 UTC`. پاسخ OPTIONS موفقیت refresh را ثابت نمی‌کند. نسخهٔ زنده instrumentation مرحله‌ای نسخهٔ main را ندارد؛ علت دقیق 502 از لاگ‌های فعلی قابل اثبات نشد.
- [x] نسخهٔ main تابع Toman از helperهای dedupe/upsert و بدون DELETE استفاده می‌کند؛ Production هنوز نسخهٔ ۳ قدیمی با مسیر DELETE است. هیچ deploy یا refresh دستی انجام نشد.

### تصمیم QA و گام اجرایی بعد
1. Candidate Worker را فقط در PostgreSQL 17 دورریختنی با schema/constraints/triggers/ACL منطبق با منبع معتبر اجرا کن؛ DDL مفقود Production هنوز باید از backup یا artifact معتبر بازیابی شود.
2. آزمون‌های Buy و Sell را با چند fill، مقدار gross/fee کمتر از ۸ رقم، rounding مرزی، notional صفرشده، dust remainder، overflow و رقابت Worker/Cancellation اجرا کن. برای هر fill باید کاهش واقعی wallet، مقدار transaction و افزایش consumed reservation دقیقاً از یک مبلغ quantize‌شدهٔ مشترک پیروی کنند؛ جمع ledger و رزرو در پایان باید reconcile شود.
3. fingerprint و ACL تابع Candidate را با تابع زنده مقایسه کن و تفاوت‌ها را مستند کن. تا تکمیل این دروازه، هیچ Migration، RPC/Worker Production یا انتشار مالی تغییر نکند.
4. برای Toman، خطاهای 502 را پس از استقرار مجاز نسخهٔ دارای stage logging در محیط تأییدشده ریشه‌یابی کن؛ اتصال Bit24/Kifpool و حذف prune از Production تنها در برنامهٔ انتشار جداگانه و با تأیید مالک انجام شود.

### ایمنی این ممیزی
- [x] هیچ ردیف سفارش، معامله، رزرو، موجودی، کیف پول یا تراکنش کاربر برای تست خوانده یا تغییر داده نشد.
- [x] هیچ Worker یا RPC مالی اجرا نشد؛ SQL محاسباتی فقط روی ثابت‌های ساختگی بود.
- [x] هیچ Migration، Grant، Policy، Cron، Edge Function یا تنظیم Auth تغییر نکرد؛ هیچ داده‌ای حذف نشد و هیچ نسخه‌ای منتشر نشد.


## Limit settlement precision audit and live market status — 2026-11-27

- [x] Fresh main HEAD at review: `6916b940f63877f0f2589ad1652791b85e01d823`.
- [x] Supabase remains `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.018`, 55 migrations, latest `20261121050216`.
- [x] Re-read live `public.process_limit_orders()`: MD5 `00ab429596fb99392666632967cde9c0`; owner postgres, SECURITY DEFINER, empty search_path, EXECUTE denied to anon/authenticated and granted to service_role.
- [x] Read-only column metadata: wallet balance and transaction amount are `numeric(24,8)`; reservation amounts are unconstrained `numeric`.
- [x] A constant-only arithmetic probe (no user rows) demonstrated the scale mismatch: starting wallet 100.00000000 minus a 0.000000005 fill persists as 100.00000000 (zero wallet delta), while a transaction cast to numeric(24,8) is 0.00000001 and the reservation may record 0.000000005 consumed. This demonstrates a possible accounting divergence, not evidence that a real user's order experienced it.
- [!] The live worker computes gross and fee without explicit eight-place quantization before writing to differently scaled wallet, transaction, and reservation columns. Treat this as a financial release gate.
- [x] The draft candidate `supabase/drafts/2026-11-15_exact_decimal_process_limit_orders.sql` rounds each fill's USDT gross/fee and remaining reserve to eight places. Exact-decimal Run #2111 (`45811382494`) passed all 22 substantive PostgreSQL 17/Node steps and cleanup on source commit `882591331c8d303c4d4eeb95ebc7f99e2efeb731`; the four-fill wallet/reservation/transaction reconciliation passed in disposable PostgreSQL. It is not Production evidence.
- [x] Current-price table: 373 rows (Nobitex 221, Wallex 152), newest fetched_at `2026-11-17 22:04:26.622 UTC`, zero fresh within five minutes; history also has 373 rows.
- [x] Production Toman function v3 had 22 POST/502 and 23 OPTIONS/200 in the available 24-hour log window. OPTIONS is not a successful refresh. Exact 502 root cause remains unproven because the deployed v3 lacks the staged diagnostics in main.
- [!] Main Toman source has safe upsert/deduplication and no DELETE; Production v3 still has the old DELETE path. No deploy or manual refresh was attempted.

### Next actions
1. Recover authoritative base DDL and run the draft Limit worker in a disposable PostgreSQL 17 harness with schema/constraint/trigger/ACL parity.
2. Cover Buy/Sell multi-fill, sub-eight-place gross/fee, rounding boundaries, zero-notional, dust, overflow, and worker/cancellation races; assert wallet delta, transaction amount, and consumed reservation all use the same quantized per-fill amount.
3. Compare candidate fingerprint and grants with live metadata. Do not alter Production until the financial gate and explicit owner approval are satisfied.
4. Diagnose Toman 502s using staged logs only after an approved deployment; keep provider expansion and the old Production prune path behind a separate release approval.

- [x] No user financial rows were read or changed for testing; no financial worker/RPC was executed. Only catalog metadata and constant-only arithmetic were queried.
- [x] No migration, grant, policy, cron, Edge Function, Auth setting, deletion, or release was performed.


## اثبات ریشه خطای 502 بازار تومانی و Regression CI — 2026-11-27

### مبنای زنده در ابتدای این نوبت
- HEAD واقعی `main`: `df0a9927451f3b8092997b6d573e62fda235b84d`؛ Check Run مربوط به workflow `exact-decimal` روی همین SHA در `2026-11-26 22:42:21 UTC` با نتیجه `success` پایان یافته است.
- Supabase `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، ۵۵ Migration تا `20261121050216` و بدون Development Branch.
- Edge Function `refresh-toman-market-prices` در Production نسخه ۳ است؛ SHA-256 فایل مستقر `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391`.
- جدول `market_toman_prices` یک unique index روی `(exchange, asset_symbol, quote_currency)` دارد.

### علت 502 اکنون با لاگ PostgreSQL تأیید شد
- در ۲۴ ساعت لاگ قابل‌دسترسی همین Function: ۹ POST با 502 و ۹ OPTIONS با 200.
- در همان بازه ۹ خطای PostgreSQL با SQLSTATE `23505` برای قید `market_toman_prices_exchange_asset_symbol_quote_currency_key` ثبت شد.
- نمونه خطای دقیق: `Key (exchange, asset_symbol, quote_currency)=(nobitex, BTC, TOMAN) already exists.`
- خطای PostgreSQL در `2026-11-26 19:17:15.959 UTC` و POST 502 متناظر در `19:17:16.012 UTC` ثبت شده است.
- SQL ثبت‌شده از PostgREST یک INSERT ساده بدون `ON CONFLICT` است؛ این با منبع مستقر v3 که POST بدون conflict resolution می‌فرستد، منطبق است.

**نتیجه:** علت خطاهای 502 مشاهده‌شده در این بازه، درج تکراری کلید یکتا توسط Function v3 است؛ دیگر صرفاً فرضیه نیست. خطاهای مستقل provider/network در آینده همچنان ممکن‌اند.

### اقدام ملموس این نوبت
- [x] آزمون SQL `supabase/tests/toman_market_upsert_idempotency.sql` گسترش یافت: درج ساده تکراری را روی TEMP TABLE با همان نام قید Production بازتولید می‌کند و SQLSTATE `23505` را assert می‌کند؛ سپس upsert و حفظ یک ردیف/آخرین قیمت/زمان را اثبات می‌کند.
- [x] آزمون Node `tests/toman-market-persistence.test.js` guard جدیدی برای قید، SQLSTATE، conflict target و ROLLBACK دارد.
- [x] Workflow موجود این SQL را در PostgreSQL 17 دورریختنی اجرا می‌کند؛ workflow جدید یا هزینه‌زا ایجاد نشد.
- [x] گزارش ممیزی `docs/TOMAN_MARKET_FEED_AUDIT_2026-11-22.md` با شواهد مستقیم و مرز اطمینان به‌روز شد.
- [x] Commitهای این نوبت: SQL regression `a45c1e3d7f99fe7549e78470e98463c10d4e5cd6`، Node guard `9f1794b592121eec19ccffb43b480758bec367eb`، گزارش ممیزی `4cd457c1a51c7a0765356ff2f50a9e79378cebf6`.

### وضعیت داده بازار و UI
- [x] ۳۷۳ ردیف قیمت جاری فقط برای Nobitex=221 و Wallex=152 موجود است؛ آخرین دریافت `2026-11-17 22:04:26.622 UTC` و صفر ردیف تازه در پنج دقیقه.
- [x] ساختار `index.html` دوباره شمرده شد: ۲۴۴ شناسه یکتا و بدون تکرار؛ ۹ مسیر اصلی `dashboard, markets, toman, trade, orders, assets, history, settings, admin`؛ manifest و Service Worker موجودند؛ `dir=rtl` و رنگ منتخب مشکی/زرد دیده می‌شود.
- [!] Bit24 و Kifpool هنوز در تابع قیمت تومانی مستقر نیستند؛ قرارداد قیمت/واحد و parser معتبر آن‌ها باید پیش از اتصال جداگانه بررسی شود.

### گام بعد
1. پس از تأیید صریح مالک، استقرار کنترل‌شده تابع main برای رفع INSERT/23505؛ پیش از آن، تفاوت مسیر DELETE قدیمی با سیاست بدون prune در main و اثر آن بر داده‌های فعلی بازبینی شود.
2. افزودن Bit24 و Kifpool فقط پس از تأیید قرارداد API، واحد قیمت، نماد و طبقه‌بندی دارایی؛ آزمون fixture برای سهام/توکن‌شده‌ها و پاسخ ناقص.
3. ادامه QA حسابداری Limit/Stop-Limit: بازیابی DDL پایه معتبر، schema/ACL parity و آزمون quantization هشت‌رقمی USDT. CI دورریختنی به‌تنهایی اثبات محیط Supabase ایزوله Production-parity نیست.

### ایمنی این نوبت
- [x] همه بررسی‌های Supabase فقط‌خواندنی بودند؛ هیچ ردیف مالی یا داده کاربر برای تست خوانده یا تغییر داده نشد.
- [x] هیچ Worker/RPC مالی اجرا نشد.
- [x] هیچ Migration، Grant، Policy، Cron، Edge Function Deploy، refresh دستی، حذف داده یا انتشار APK انجام نشد.


## ممیزی رقابت هم‌زمان ثبت تاریخچه قیمت تومانی — 2026-11-28

### وضعیت تازه مخزن و سرویس‌ها
- HEAD زنده `main`: `fbfb5e974e754088a32c9fdcd76fc2ca9ab0f98b`؛ چهار commit بعد از checkpoint قبلی `df0a992` ثبت شده‌اند: بازتولید خطای 23505، guard تست Node، گزارش علت خطا و ثبت وضعیت نهایی.
- فایل وضعیت پیش از این ثبت با blob SHA برابر `43f105aa574ac08f9086e9ee5090dfcca9f0e880` از `main` خوانده شد.
- Supabase `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ ۵۵ migration تا `20261121050216` ثبت شده و Development Branch وجود ندارد.
- Edge Function زنده `refresh-toman-market-prices` هنوز نسخه ۳ با SHA-256 برابر `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` است.
- منبع `main` از helper مشترک برای dedupe و PostgREST upsert با conflict target `exchange,asset_symbol,quote_currency` استفاده می‌کند و مسیر DELETE خودکار را حذف کرده است؛ نسخه مستقر v3 هنوز INSERT ساده و cleanup قدیمی دارد. بنابراین اصلاح 23505 در GitHub موجود است ولی در Production فعال نشده است.
- جدول قیمت جاری: ۳۷۳ ردیف (Nobitex=221، Wallex=152)، آخرین `fetched_at` برابر `2026-11-17 22:04:26.622 UTC` و صفر ردیف تازه در پنج دقیقه. جدول تاریخچه نیز ۳۷۳ ردیف دارد و آخرین snapshot همین زمان است.

### شکاف تازه: race در ثبت تاریخچه قیمت
- تعریف زنده `public.market_toman_price_history` فقط Primary Key روی `id` دارد؛ ایندکس `market_toman_history_lookup_idx` روی `(exchange, asset_symbol, recorded_at DESC)` غیر یکتا است. هیچ Unique Constraint/Index برای کلید منطقی snapshot وجود ندارد.
- کد فعلی Edge Function در `main` ابتدا تاریخچه شش ساعت اخیر را SELECT می‌کند، در حافظه مجموعه `exchange:asset_symbol` می‌سازد و سپس ردیف‌های دیده‌نشده را با INSERT جداگانه می‌نویسد؛ بین SELECT و INSERT قفل یا قید یکتای پایگاه داده وجود ندارد.
- در دو فراخوانی هم‌زمان، هر دو درخواست می‌توانند پیش از درج دیگری همان کلید را «ندیده» تشخیص دهند و snapshot تکراری بسازند. این یک race قابل استنتاج از کد و DDL است، نه رخداد مشاهده‌شده.
- بررسی داده موجود فقط‌خواندنی بود: ۳۷۳ ردیف، ۳۷۳ کلید دقیق `(exchange,asset_symbol,recorded_at)` متمایز و صفر تکرار در bucketهای شش‌ساعته. پس فعلاً تکرار مشاهده نشده است؛ ریسک مربوط به هم‌زمانی آینده است.
- در مقابل، جدول جاری `market_toman_prices` قید یکتای `(exchange,asset_symbol,quote_currency)` دارد و upsert شاخه main برای آن idempotent است.

### اقدام این نوبت
- [x] بررسی فقط‌خواندنی DDL، ایندکس‌ها، constraints و aggregateهای جدول تاریخچه انجام شد؛ هیچ ردیف شخصی/مالی خوانده نشد.
- [x] نسخه و SHA دقیق Edge Function مستقر با فایل شاخه main مقایسه شد.
- [x] نبودن قید یکتای تاریخچه و مسیر read-before-write به‌عنوان ریسک هم‌زمانی ثبت شد.
- [x] هیچ کد runtime، schema، مجوز، داده یا Function مستقر تغییر نکرد؛ این مورد برای اصلاح امن به طراحی atomicity در سطح دیتابیس نیاز دارد.
- [!] برای HEAD فعلی `fbfb5e9`، Combined Status خالی بود و ابزار workflow فقط runهای PR-triggered را برمی‌گرداند؛ اجرای CI روی این SHA از اتصال فعلی قابل تأیید نشد.

### دستور اجرایی دقیق بعدی
1. در محیط PostgreSQL 17 دورریختنی، یک Candidate فقط در `supabase/drafts` طراحی شود که ثبت snapshot را اتمیک کند؛ گزینه ترجیحی، RPC محدود به `service_role` با قفل تراکنشی و شرط «حداکثر یک snapshot برای هر exchange/asset در پنجره شش‌ساعته» است. از تغییر مستقیم Production یا افزودن قید بدون preflight خودداری شود.
2. آزمون دو نشست هم‌زمان اضافه شود: هر دو نشست باید هم‌زمان تلاش کنند برای یک exchange/asset snapshot ثبت کنند؛ پس از commit فقط یک snapshot باید باقی بماند و هر دو پاسخ باید رفتار موفق/قابل‌پیش‌بینی داشته باشند.
3. آزمون‌های rollback، تکرار درخواست، شکست میانی، دسترسی anon/authenticated/service_role و search_path خالی برای RPC Candidate اجرا شوند؛ مجوزهای حساس فقط در محیط ایزوله بررسی شوند.
4. پس از تأیید parity و بازبینی انسانی، Migration و Edge Function به‌صورت دو تغییر مستقل برای تأیید مالک آماده شوند. استقرار Function فعلی نیز تا تأیید صریح مالک متوقف بماند؛ فرمان استقرار پس از تأیید و preflight:
   `supabase functions deploy refresh-toman-market-prices --project-ref gfoaubfilhttnwjykaox`
5. پس از استقرار مجاز، فقط health/metrics و timestampهای aggregate قیمت بازار بررسی شوند؛ هیچ Worker یا RPC مالی اجرا نشود.

### ایمنی
- [x] تمام queryهای Supabase در این نوبت فقط‌خواندنی و محدود به metadata یا aggregate بازار بودند.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی کاربر خوانده یا تغییر داده نشد.
- [x] هیچ Worker/RPC مالی، Migration، Grant، Policy، Cron، Edge Function Deploy، refresh دستی، حذف داده یا انتشار APK اجرا نشد.


## به‌روزرسانی QA موتور Stop-Limit — ۲۸ نوامبر ۲۰۲۶

### وضعیت زنده در شروع این اقدام
- [x] HEAD شاخه `main` پیش از این اقدام: `95793332330f3fe3e1ffa802a527331e4efedf96`.
- [x] پروژه Supabase با ref `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ ۵۵ migration تا نسخه `20261121050216` ثبت شده است.
- [x] فهرست Development Branch خالی است؛ محیط Supabase ایزوله در اتصال فعلی در دسترس نیست.
- [x] fingerprint تابع زنده `public.process_stop_limit_orders()` برابر `66357ab4a2247019f22a8b6ab6eac6fe` است؛ مالک postgres، از نوع SECURITY DEFINER، با search_path خالی و EXECUTE فقط برای service_role.
- [x] cron شماره ۸ (`digiarz-limit-orders`) و شماره ۱۲ (`digiarz-stop-limit-orders`) فعال و هر دو با فاصله یک دقیقه‌اند. هیچ‌کدام دستی اجرا نشدند.

### اقدام ملموس این نوبت
- [x] در `tests/stop-limit-worker-source-parity.test.js` آزمون جدیدی اضافه شد که بدنه Worker را از Migration پایه `20261113181827` استخراج می‌کند، patch دقیق `v_old/v_new` از Migration `20261115143827` را اعمال می‌کند و خروجی را پس از حذف commentهای SQL و نرمال‌سازی فاصله‌ها با snapshot تابع Production مقایسه می‌کند.
- [x] بازسازی مستقل همین زنجیره در این اجرا موفق بود؛ patch دقیقاً در بدنه Migration پایه پیدا شد و بدنه بازسازی‌شده با snapshot Production برابر شد.
- [x] Commit آزمون: `f0a24d1a68c03e8744d112ed4c3ca623f3bd3b0f`.
- [x] GitHub Actions Run #2417 روی همین commit آغاز شد؛ مرحله Node/browser شامل آزمون جدید موفق شد. در زمان ثبت این یادداشت، مراحل PostgreSQL و race هنوز در حال اجرا بودند؛ موفقیت کامل Workflow تا دریافت conclusion نهایی اعلام نمی‌شود.
- [x] گزارش QA در `docs/STOP_LIMIT_QA_MATRIX.md` به‌روزرسانی شد.

### ریسک/محدودیت باقی‌مانده
- [!] تابع Production و Migrationهای اعمال‌شده از `FOR UPDATE OF c,parent SKIP LOCKED` استفاده می‌کنند؛ child در قفل همگام‌سازی parent/child نیست.
- [!] Draft candidate از `FOR UPDATE OF c,parent,child SKIP LOCKED` استفاده می‌کند؛ تست race کاندید به‌تنهایی رفتار Production را ثابت نمی‌کند. این تفاوت باید به‌عنوان تصمیم اصلاحی مستقل بررسی شود.
- [!] آزمون جدید parity منبع تابع را پوشش می‌دهد، اما جایگزین harness کامل schema/ACL نیست. DDL پایه معتبر و بعضی artifactهای migration همچنان باید از منبع قابل اعتماد بازیابی شوند.
- [!] هیچ Development Branch ایزوله Supabase موجود نیست؛ تست چرخه کامل فقط در PostgreSQL دورریختنی GitHub Actions انجام می‌شود و معادل Supabase Production-parity نیست.

### صفحات و رابط کاربری
- [x] ساختار صفحات و مسیرهای SPA، فایل `index.html`، manifest، Service Worker و جهت RTL در این نوبت بازبینی شد.
- [ ] در این اقدام فایل UI تغییر نکرد؛ تمرکز این نوبت روی دروازه QA موتور Stop-Limit بود. تکمیل تست Android و اتصال دقیق‌تر وضعیت سفارش والد/فرزند در رابط همچنان باقی است.

### گام اجرایی بعد
1. بازیابی DDL پایه معتبر و ساخت harness PostgreSQL 17 با تطبیق schema/constraints/triggers/RLS/ACL.
2. اجرای lifecycle واقعی Stop-Limit با Migrationهای authoritative، شامل trigger، child Limit، fill جزئی/کامل، لغو، retry، reservation و رقابت دو نشست.
3. بررسی مستقل قفل child در Production source و طراحی اصلاح فقط در Draft/CI؛ هیچ تغییر زنده بدون تأیید.
4. پس از بسته‌شدن QA مالی، ادامه تکمیل صفحه معامله و سفارش‌های باز در UI و آزمون Android.

### ایمنی
- [x] هیچ سفارش، معامله، رزرو، کیف پول، موجودی یا سابقه مالی کاربر خوانده یا تغییر داده نشد.
- [x] هیچ Worker/RPC مالی، Migration، Grant، Policy، Cron، Edge Function، انتشار APK یا عملیات برگشت‌ناپذیر اجرا نشد.
- [x] هیچ پروژه/branch جدید یا هزینه‌ای ایجاد نشد.


### نتیجه نهایی CI برای QA Stop-Limit — ۲۸ نوامبر ۲۰۲۶
- [x] Exact-decimal Run #2419 با شناسه `46139853183` روی commit `67570844c8b0301695ff5f8ce4fe987c57e1056e` با نتیجه نهایی `success` پایان یافت.
- [x] هر ۲۲ مرحله اصلی PostgreSQL/Node و cleanup موفق شدند؛ شامل آزمون جدید تطبیق زنجیره Migration با snapshot Production، تست‌های Market/Limit، چرخه Stop-Limit و TP/SL، رقابت دو نشست Worker/Cancellation و آزمون fail-closed ده‌تلاشی.
- [!] این شواهد مربوط به PostgreSQL 17 دورریختنی GitHub Actions است؛ جایگزین محیط Supabase ایزوله با schema/ACL parity کامل نیست.


## بازبینی ساختار رابط کاربری — ۲۸ نوامبر ۲۰۲۶
- [x] فایل واقعی `index.html` از `main` خوانده شد؛ اندازه محتوای HTML برابر ۴۹۲٬۹۹۶ بایت/کاراکتر در پاسخ GitHub بود.
- [x] سند با `lang="fa"` و `dir="rtl"` شروع می‌شود؛ ۲۴۴ شناسه HTML یکتا و بدون تکرار وجود دارد.
- [x] ده مسیر/تب ناوبری واقعی در DOM شناسایی شد: `dashboard`, `markets`, `toman`, `chart`, `trade`, `assets`, `orders`, `history`, `admin`, `settings`.
- [x] فرم Stop-Limit دارای ورودی‌های side/symbol/amount/stop/limit، پیام اعتبارسنجی، دکمه ثبت و فهرست سفارش‌های خود کاربر است؛ مسیرهای `place_stop_limit_order`, `cancel_stop_limit_order` و `get_my_order_reservations` در کد رابط وجود دارند.
- [x] manifest و ثبت Service Worker در رابط وجود دارند.
- [!] این بررسی ساختاری است؛ تست بصری واقعی Android، لمس‌پذیری کنترل‌ها و سناریوهای responsive هنوز اجرا نشده‌اند. در این نوبت هیچ فایل UI تغییر نکرد.
- [ ] پس از بستن دروازه QA مالی، تست Android باید ده تب را در عرض‌های موبایل بررسی کند و صفحه سفارش‌ها را برای همگام‌سازی parent/child و نمایش رزرو تأییدنشده پوشش دهد.


## ممیزی دسترس‌پذیری فرم‌ها و CI اندروید — 2026-11-29

### مبنای زنده
- HEAD شاخه `main` پیش از ثبت این گزارش: `d0056ac36fd100d15b05c06472f366e0207ead31`.
- آخرین وضعیت مخزن و فایل `IMPLEMENTATION_STATUS.md` مستقیماً از GitHub دریافت شد؛ blob قبلی وضعیت: `abb4fa099c81ed98da87d4c40ac0fd27ad1afa10`.
- آخرین commitهای قبل از این اصلاح شامل تطبیق زنجیره Migration موتور Stop-Limit با snapshot Production و ثبت inventory مسیرها/RTL بودند؛ آن کارها تکرار نشدند.
- Supabase `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`، ۵۵ migration تا `20261121050216` و بدون Development Branch است.

### شکاف واقعی دسترس‌پذیری
- اسکن ساختاری HTML تعداد ۴۸ کنترل `input/select/textarea` را یافت.
- ۱۴ کنترل فاقد نام برنامه‌ای معتبر بودند: جست‌وجو/مرتب‌سازی بازار، جست‌وجوی بازار تومانی و کاتالوگ مدیریت، رمز فعال‌سازی مجدد، فیلدهای مبلغ/دلیل اعتبار مدیر، ورودی‌های خرید/فروش و نظر ارز.
- placeholder و متن label مجاور بدون `for`، نام برنامه‌ای قابل اتکا برای صفحه‌خوان ایجاد نمی‌کنند.
- پس از اصلاح، بازاسکن با همان الگوریتم روی هر ۴۸ کنترل، صفر کنترل بدون نام برنامه‌ای گزارش کرد.

### اقدام کد
- [x] به `index.html` هفت `aria-label` برای جست‌وجو، مرتب‌سازی، رمز فعال‌سازی و فیلدهای اعتبار مدیر اضافه شد.
- [x] شش label قابل‌مشاهده با `for` به ورودی متناظر خرید/فروش متصل شدند.
- [x] برای textarea نظر ارز، `aria-label` صریح اضافه شد.
- [x] فایل جدید `tests/form-accessibility.test.js` دو Regression test اضافه می‌کند: نام برنامه‌ای تمام کنترل‌ها و نام صریح فیلدهای پویا در پنل اعتبار مدیر.
- SHA نهایی `index.html`: `3297d4a746b61f132b63ac93c2e6a32f410c7041`.
- SHA نهایی `tests/form-accessibility.test.js`: `675a8b499a7c65775b531984cdc15e57629b9fae`.

### کامیت‌ها و اصلاح روند تست
- `d67b5606dfcd8db75f40f454c54ef861ca4c2e3a` — افزودن نام‌های اولیه و آزمون دسترس‌پذیری.
- `b8593e5d726dd30347a6fa619c86b6b24e998fef` — اصلاح quoting در matcher آزمون؛ اجرای قبلی به علت SyntaxError متوقف شده بود.
- `d0056ac36fd100d15b05c06472f366e0207ead31` — اتصال labelهای قابل‌مشاهده و تکمیل پوشش؛ اجرای قبلی matcher هفت کنترل دیگر را بدون ارتباط برنامه‌ای آشکار کرد و این کنترل‌ها نیز اصلاح شدند.

### تست‌های واقعی
- [x] `node --check` برای فایل آزمون دسترس‌پذیری در محیط محلی موفق شد.
- [x] GitHub Actions Exact decimal run `46198358431` روی commit `d0056ac` با نتیجه `success` پایان یافت.
- [x] مرحله Node/browser: ۸۶ تست، ۸۶ موفق، صفر ناموفق؛ هر دو تست جدید دسترس‌پذیری موفق شدند.
- [x] همه مراحل workflow PostgreSQL 17 دورریختنی، شامل arithmetic، upsert بازار تومانی، widening preflight/rollback، Limit/Stop-Limit/TP-SL و رقابت دو نشست موفق شدند.
- [x] Android APK run `46198358458` روی همان commit با نتیجه `success` پایان یافت؛ artifact با نام `DigiArz-Android-debug-APK` ساخته و بارگذاری شد.
- [!] APK فقط build آزمایشی CI است؛ نصب و لمس واقعی روی دستگاه Android و آزمون بصری ده مسیر هنوز اجرا نشده است.

### وضعیت بازار تومانی در Production
- [x] aggregate فقط‌خواندنی: `market_toman_prices` برابر ۳۷۳ ردیف؛ `market_toman_price_history` نیز ۳۷۳ ردیف.
- [x] آخرین timestamp هر دو جدول: `2026-11-17 22:04:26.622 UTC`؛ در پنج دقیقه و یک ساعت اخیر هیچ ردیف تازه‌ای ثبت نشده است.
- [x] تاریخچه: ۳۷۳ کلید دقیق snapshot متمایز؛ در داده موجود تکرار exact snapshot مشاهده نشد.
- [!] Edge Function مستقر `refresh-toman-market-prices` همچنان نسخه ۳ با SHA-256 `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` است. نسخه مستقر هنوز plain POST و cleanup قدیمی دارد؛ نسخه `main` از helper مشترک dedupe/upsert با conflict target `exchange,asset_symbol,quote_currency` استفاده می‌کند و DELETE خودکار ندارد. اصلاح هنوز در Production فعال نیست.
- [!] query لاگ‌های Edge برای نام این تابع در بازه پیش‌فرض، نتیجه‌ای برنگرداند؛ این به معنی اثبات نبود خطا نیست.

### Advisor و ریسک‌ها
- Security: ۱۵ جدول RLS-enabled بدون policy، دو SECURITY DEFINER قابل اجرا برای anon، ۲۳ مورد برای authenticated و حفاظت رمزهای افشاشده غیرفعال.
- Performance: ۹ FK بدون ایندکس پوششی، ۱۱ هشدار RLS initplan، دو جدول backup بدون PK و ۱۲ ایندکس استفاده‌نشده.
- Health Advisor: بدون یافته.
- هشدارهای SECURITY DEFINER باید با بررسی بدنه/ACL هر تابع و هدف محصول ارزیابی شوند؛ در این نوبت هیچ مجوز یا Policy تغییر نکرد.

### دستور اجرایی بعدی
1. آزمون نصب/اجرای واقعی Android روی حداقل یک دستگاه یا Emulator و عرض‌های موبایل برای هر ۱۰ مسیر؛ ثبت screenshot/نتیجه overflow، لمس‌پذیری و focus/keyboard.
2. طراحی RPC اتمیک ثبت تاریخچه قیمت در PostgreSQL 17 دورریختنی و آزمون دو نشست هم‌زمان، idempotency، rollback و ACL؛ هیچ Migration یا RPC روی Production اجرا نشود.
3. آماده‌سازی انتشار مستقل Edge Function بازار تومانی با preflight و rollback؛ Deploy/refresh فقط پس از تأیید صریح مالک.
4. بررسی موردبه‌مورد توابع SECURITY DEFINER دارای هشدار anon/authenticated؛ هیچ Grant/Revoke خودکار انجام نشود.

### ایمنی
- [x] تمام queryهای Supabase در این نوبت فقط‌خواندنی و محدود به metadata/aggregate بازار بودند.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی کاربر خوانده یا تغییر داده نشد.
- [x] هیچ Worker/RPC مالی اجرا نشد.
- [x] هیچ Migration، Grant، Policy، Cron، Edge Function Deploy، refresh دستی، حذف داده، Merge یا انتشار نسخه Production انجام نشد.


## اقدام روزانه QA موتور Stop-Limit — ۲۹ نوامبر ۲۰۲۶

### مبنای واقعی این اجرا
- HEAD شاخه main پیش از تغییر: be3eeb05d27816b81d5e780806f8f7284d992621؛ آخرین commit با پیام docs(qa): record form accessibility and Android CI results در 2026-11-28 ثبت شده بود.
- فایل IMPLEMENTATION_STATUS.md، ماتریس QA، فایل‌های race، Migrationها، workflow و ساختار فایل‌های UI مستقیماً از main خوانده شدند.
- Supabase gfoaubfilhttnwjykaox در وضعیت ACTIVE_HEALTHY و PostgreSQL 17.11.0.018 است؛ ۵۵ migration تا 20261121050216 ثبت شده و فهرست Development Branch خالی است.
- fingerprint زنده process_stop_limit_orders برابر 66357ab4a2247019f22a8b6ab6eac6fe است؛ owner=postgres، SECURITY DEFINER، search_path خالی و EXECUTE فقط برای service_role.
- fingerprintهای زنده place_limit_order و cancel_limit_order به‌ترتیب 3eab167c47bf8ff2e1705b9f243380ec و 69360684173b6aabebc5ff4e4de2eed9 هستند؛ cancel_stop_limit_order برابر 82cedc2c442b0c826a8684044aed5f8d است. هر سه تابع مالک postgres و SECURITY DEFINER با search_path خالی‌اند.
- cron شماره ۸ و ۱۲ فعال و هر دو یک‌دقیقه‌ای هستند؛ پنج اجرای اخیر Stop-Limit در 2026-11-29 بین 11:04 و 11:08 UTC موفق ثبت شده‌اند. این فقط موفقیت invocation است، نه اثبات اجرای چرخه سفارش.
- index.html در این commit تغییر نکرده است؛ ساختار ۱۰ تب و فرم Stop-Limit موجود از بررسی قبلی حفظ شده‌اند. این اقدام عمداً روی دروازه QA موتور متمرکز است.

### شکاف مشخص
- تست دو‌نشستی قبلی، رقابت child Limit worker با لغو والد و همگام‌سازی parent/child را پوشش می‌داد؛ اما interleaving مستقل «لغو سفارش شرطی pending در برابر trigger worker که همان conditional/parent را قفل می‌کند» به‌صورت مستقیم در harness وجود نداشت.
- موفقیت race فرزند، به‌تنهایی serialization بین trigger و cancellation پیش از ایجاد فرزند را ثابت نمی‌کند.

### اقدام اجرایی
- [x] snapshot تابع cancel_stop_limit_order با fingerprint خوانده‌شده از Production به مجموعه snapshotهای QA افزوده شد.
- [x] fixture جدید دو کاربر مجازی مستقل، قیمت تازه BTCUSDT، سفارش شرطی pending و رزرو معتبر را فقط در PostgreSQL دورریختنی آماده می‌کند.
- [x] سناریوی worker-first: trigger worker هنگام INSERT فرزند مکث می‌کند؛ لغو باید روی قفل conditional/parent منتظر بماند و پس از trigger، همان فرزند یگانه را لغو کند.
- [x] سناریوی cancel-first: تراکنش لغو قفل‌ها را نگه می‌دارد؛ trigger worker باید SKIP LOCKED کند، صفر سفارش triggerشده گزارش دهد و در چرخه بعدی نیز فرزند نسازد.
- [x] verify SQL وضعیت parent/conditional/child، تعداد فرزند، رزرو والد/فرزند، موجودی مجازی و نبود trade/transaction بدون fill را کنترل می‌کند.
- [x] workflow Exact-decimal برای اجرای دو نشست در PostgreSQL 17 دورریختنی به‌روزرسانی شد.
- [x] آزمون Node برای اتصال فایل‌ها به workflow و تطبیق fingerprint snapshot افزوده شد.
- [x] Exact-decimal Run 46256620883 روی commit f6e17585dcdd4935736958687ac1210d3c1ed002 با نتیجه success پایان یافت؛ Node/browser: 88/88 و تمام مراحل PostgreSQL 17 دورریختنی موفق شدند.
- [x] لاگ workflow نتیجه صریح two-session pending Stop-Limit trigger/cancellation race: PASS را ثبت کرده است.
- [!] این موفقیت فقط در PostgreSQL 17 دورریختنی GitHub Actions است؛ محیط Supabase ایزوله با schema/ACL parity هنوز در دسترس نیست.

### فایل‌های تغییرکرده
- Commit harness اولیه: 832b8feea2142e8efafc993af7adf48038f1e889؛ اصلاح snapshot canonical: f6e17585dcdd4935736958687ac1210d3c1ed002.
- supabase/tests/stop_limit_production_cancel_stop_limit_order_snapshot.sql (جدید)
- supabase/tests/exact_decimal_stop_limit_trigger_cancel_race_setup.sql (جدید)
- supabase/tests/exact_decimal_stop_limit_trigger_cancel_race.sh (جدید)
- supabase/tests/exact_decimal_stop_limit_trigger_cancel_race_verify.sql (جدید)
- tests/stop-limit-trigger-cancel-race.test.js (جدید)
- .github/workflows/exact-decimal-tests.yml
- docs/STOP_LIMIT_QA_MATRIX.md
- IMPLEMENTATION_STATUS.md

### تست و ایمنی
- [x] Exact-decimal Run 46256620883 روی commit f6e17585dcdd4935736958687ac1210d3c1ed002 سبز شد: ۸۸ تست Node/browser موفق، صفر ناموفق، و race جدید trigger/cancel در PostgreSQL 17 دورریختنی با پیام PASS.
- بررسی Supabase فقط metadata تابع‌ها، ACL مؤثر، cron schedule/history و migration history بود.
- هیچ سفارش، معامله، رزرو، کیف پول، موجودی، دارایی، trade، transaction یا سابقه مالی Production خوانده یا تغییر داده نشد.
- هیچ Worker/RPC مالی، Migration، Grant، Policy، Cron، Edge Function، deploy، refresh، APK release، Merge یا عملیات برگشت‌ناپذیر اجرا نشد.
- هیچ پروژه یا branch جدید و هیچ هزینه‌ای ایجاد نشد.

### ریسک و گام بعد
1. CI روی commit f6e17585dcdd4935736958687ac1210d3c1ed002 سبز شد؛ نتیجه در Run 46256620883 ثبت است.
2. محیط Supabase ایزوله با schema/ACL parity فقط در صورت وجود منبع و مجوز بررسی شود؛ پروژه/branch پولی بدون تأیید ساخته نشود.
3. اختلاف قفل child در loop همگام‌سازی Production با candidate جداگانه بررسی شود؛ این تست جدید آن ریسک را رفع نمی‌کند.
4. پس از بستن دروازه QA مالی، کار UI صفحه سفارش‌ها و آزمون بصری Android ادامه یابد.


### اصلاح آزمون اولیه snapshot — 2026-11-29
- [x] Exact-decimal Run 46256394182 روی commit 832b8fe با نتیجه failure پایان یافت؛ مرحله Node/browser گزارش ۸۷ موفق و ۱ ناموفق داشت و مراحل PostgreSQL به علت fail-fast اجرا نشدند.
- [x] علت دقیق: snapshot جدید cancel_stop_limit_order از قالب‌بندی فایل Migration کپی شده بود، نه متن canonical خروجی pg_get_functiondef؛ fingerprint آزمون با مقدار زنده برابر نبود. این خطا در خود تست آشکار شد و پنهان نشد.
- [x] snapshot از خروجی مستقیم و فقط‌خواندنی pg_get_functiondef پروژه Production بازتولید شد؛ fingerprint مورد انتظار 82cedc2c442b0c826a8684044aed5f8d است.
- [x] اجرای مجدد CI در Run 46256620883 روی commit f6e17585dcdd4935736958687ac1210d3c1ed002 با نتیجه success پایان یافت؛ ۸۸ تست Node/browser موفق، صفر ناموفق، و مرحله جدید دو‌نشستی trigger/cancel با پیام PASS تکمیل شد.
- [!] Run 46256394182 روی commit قبلی به علت fingerprint-format mismatch شکست خورد؛ علت اصلاح و تاریخچه شکست حفظ شد.


## نوبت QA شبانه — ثبت اتمیک تاریخچه قیمت تومانی — ۳۰ نوامبر ۲۰۲۶

### مبنای تازه و وضعیت واقعی
- [x] جدیدترین commitهای main مستقیماً از GitHub خوانده شدند؛ HEAD پیش از این اقدام fc6c335a49f82ce9212df203b9de2a93b60f0e43 بود. چهار commit اخیر پیش از این اقدام، تست رقابت Stop-Limit بین trigger و cancellation را تکمیل و مستند کرده بودند؛ این کار تکرار نشد.
- [x] فایل جاری IMPLEMENTATION_STATUS.md، کد Edge Function، helperهای persistence، تست‌های Toman و workflow از شاخه main خوانده شدند.
- [x] Supabase gfoaubfilhttnwjykaox در وضعیت ACTIVE_HEALTHY و PostgreSQL 17.11.0.018 است؛ ۵۵ migration تا 20261121050216 ثبت شده و Development Branch موجود نیست.
- [x] aggregate فقط‌خواندنی بازار: market_toman_prices و market_toman_price_history هرکدام ۳۷۳ ردیف دارند؛ آخرین timestamp هر دو 2026-11-17 22:04:26.622 UTC است و در پنج دقیقه اخیر هیچ ردیف تازه‌ای وجود ندارد.
- [x] جدول تاریخچه فقط PK روی id و ایندکس lookup روی (exchange, asset_symbol, recorded_at DESC) دارد؛ Unique Constraint منطقی برای کلید exchange/asset/window وجود ندارد. تابع RPC هم‌نامی در schema عمومی پیدا نشد.
- [x] Edge Function مستقر refresh-toman-market-prices هنوز نسخه ۳ با SHA-256 bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391 است؛ source مستقر هنوز read-then-insert تاریخچه و plain POST برای قیمت جاری دارد. نسخه main پیش از این اقدام برای قیمت جاری upsert و عدم حذف خودکار را پیاده کرده بود، اما Production هنوز به‌روز نشده است.
- [x] در پنجره لاگ بررسی‌شده، منابع قابل مشاهده فقط pgbouncer_logs (۳ ردیف) و postgres_logs (۴۰۹ ردیف) بودند؛ Edge Function logs در خروجی این اتصال ظاهر نشدند و از این رو علت runtime خطاها از لاگ قابل تعیین نیست.
- [x] Advisor آخرین مشاهده‌شده: Security شامل ۱۵ مورد RLS بدون Policy، ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ مورد برای authenticated و یک هشدار حفاظت رمز افشاشده؛ Performance شامل ۹ FK بدون ایندکس پوششی، ۱۱ RLS initplan، دو جدول backup بدون PK و ۱۲ ایندکس unused؛ Health بدون یافته.

### شکاف اولویت‌دار
- [x] کد main قبلی ابتدا شش ساعت تاریخچه را GET می‌کرد، سپس در حافظه exchange:asset_symbol را فیلتر و در درخواست جداگانه INSERT می‌کرد. دو refresh هم‌زمان می‌توانستند هر دو pre-check را قبل از INSERT دیگری انجام دهند و برای یک ارز در یک پنجره شش‌ساعته دو snapshot بسازند.
- [x] داده موجود تا این لحظه duplicate دقیق نشان نمی‌داد؛ بنابراین این یک race قابل بازتولید از الگوی کد و نبود قید یکتا بود، نه ادعای وقوع قطعی در Production.

### اصلاح کد و Candidate
- [x] Candidate جدید supabase/drafts/2026-11-30_atomic_toman_history_writer.sql اضافه شد. تابع public.record_toman_market_price_history(jsonb, timestamptz) برای هر exchange/asset قفل advisory تراکنشی می‌گیرد، قفل‌ها را با ترتیب ثابت می‌گیرد، payload تکراری را dedupe می‌کند و حداکثر یک snapshot در پنجره لغزان شش‌ساعته ثبت می‌کند.
- [x] تابع Candidate با SECURITY DEFINER، مالک postgres و search_path خالی طراحی شده و EXECUTE فقط به service_role داده می‌شود؛ PUBLIC، anon و authenticated صریحاً revoke می‌شوند.
- [x] supabase/functions/refresh-toman-market-prices/index.ts از read-then-insert به فراخوانی RPC اتمیک تغییر کرد؛ پاسخ عددی RPC اعتبارسنجی می‌شود و خطای تاریخچه همچنان به‌صورت warning گزارش می‌شود، بدون آنکه موفقیت upsert قیمت جاری به‌اشتباه شکست بخورد.
- [x] tests/toman-market-persistence.test.js تست‌های ساختاری برای استفاده از RPC، حذف pre-check و ACL Candidate دریافت کرد.
- [x] supabase/tests/toman_market_history_atomicity.sh اضافه شد: دو نشست واقعی PostgreSQL 17 را هم‌زمان اجرا می‌کند، انتظار نشست دوم روی advisory lock را اثبات می‌کند، سپس نتیجه ۱ درج و ۰ درج را کنترل می‌کند؛ مرز شش‌ساعته، dedupe ورودی و ACL نیز بررسی می‌شوند.
- [x] workflow .github/workflows/exact-decimal-tests.yml اجرای harness جدید را در دیتابیس جداگانه و دورریختنی PostgreSQL اضافه کرد.

### Commitهای این نوبت
- 32b3a5afe0f64a6bf648c6502112dde460c2edb2 — افزودن Candidate RPC اتمیک.
- a1a97c3904f3f2c2eba17532aed4a4020dcdf6c1 — افزودن harness رقابت دو نشست.
- 9b26cb02df2346c0a0b0ff4c4804520bc937b0b5 — اتصال Edge Function به RPC.
- 0603529423269bcf21ce579c0df696cbcd82090b — تست‌های Regression برای handler و Candidate.
- e8d059a311bc570d63cda83c8d315675b6221d25 — افزودن مرحله CI در PostgreSQL 17.

### تست و ایمنی
- [x] تست قبلی Stop-Limit trigger/cancel روی commit f6e17585dcdd4935736958687ac1210d3c1ed002 در Run 46256620883 موفق بود: ۸۸/۸۸ تست Node/browser و race دو‌نشستی PASS؛ این نتیجه مربوط به commit قبلی است، نه تغییرات امروز.
- [!] CI مربوط به Candidate جدید در زمان ثبت این گزارش هنوز از اتصال موجود قابل تأیید نبود؛ تا دریافت نتیجه GitHub Actions، موفقیت تست جدید ادعا نمی‌شود.
- [x] هیچ Migration در Supabase Production اجرا نشد؛ هیچ Edge Function deploy یا refresh دستی انجام نشد؛ هیچ داده، سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی کاربر خوانده یا تغییر داده نشد.
- [x] Candidate در supabase/drafts باقی ماند و workflow فقط از دیتابیس دورریختنی PostgreSQL 17 استفاده می‌کند. هیچ پروژه/branch جدید و هزینه‌ای ساخته نشد.

### ریسک و گام بعد
1. نتیجه CI جدید را روی آخرین commit بررسی کن؛ اگر SQL race یا ACL شکست خورد، لاگ همان مرحله را اصلاح کن و تست را دوباره اجرا کن.
2. پیش از هر انتشار، Candidate RPC را در محیط ایزوله با schema/ACL parity اجرا کن. Development Branch فعلاً وجود ندارد؛ پروژه/branch پولی بدون موافقت مالک ساخته نشود.
3. ترتیب rollout در صورت تأیید مالک: ابتدا migration افزایشی RPC و تأیید ACL، سپس deploy نسخه Edge Function؛ deploy قبل از وجود RPC باعث history_warning می‌شود، هرچند upsert قیمت جاری جداگانه ادامه می‌یابد.
4. پس از رفع مانع مجاز استقرار، تازگی بازار تومانی و تاریخچه را فقط با aggregateهای غیرشخصی پایش کن.



## اصلاح CI نویسنده اتمیک تاریخچه قیمت تومانی — ۳۰ نوامبر ۲۰۲۶

### وضعیت واقعی مبنا
- [x] آخرین HEAD خوانده‌شده از GitHub main پیش از اصلاح: `124cc85e53e867056169c9697359939bdad4e2b6`.
- [x] آخرین CI روی این HEAD، Run #46319430789، نتیجه failure داشت؛ مراحل ۱ تا ۲۳ موفق و مرحله ۲۴ با خطای SQL در Candidate جدید تاریخچه تومان ناموفق شد.
- [x] خطای دقیق PostgreSQL 17: استفاده از `WITH ORDINALITY` همراه `jsonb_to_recordset` و column definition list معتبر نیست. خطا پیش از ورود writer اول به trigger مکث کنترل‌شده رخ داد؛ بنابراین هنوز هیچ نتیجه‌ای درباره صحت رقابت advisory-lock از این Run نمی‌توان گرفت.
- [x] Supabase `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ ۵۵ migration تا `20261121050216` ثبت شده و فهرست Development Branch خالی است.

### اصلاح کد در مخزن
- [x] Candidate `supabase/drafts/2026-11-30_atomic_toman_history_writer.sql` اصلاح شد: آرایه JSON با `jsonb_array_elements ... WITH ORDINALITY` باز می‌شود و هر عنصر با `jsonb_to_record(item.value)` به ستون‌های typed تبدیل می‌شود.
- [x] ترتیب اصلی ورودی از `item.ordinality` حفظ می‌شود تا dedupe اولین ردیف هر exchange/asset را انتخاب کند.
- [x] تست ساختاری در `tests/toman-market-persistence.test.js` افزوده شد تا syntax نامعتبر قبلی دوباره وارد Candidate نشود.
- [x] `docs/STOP_LIMIT_QA_MATRIX.md` علت شکست، اصلاح و مرز تست را ثبت کرد.
- [ ] CI روی commit اصلاحی هنوز باید کامل شود؛ تا مشاهده نتیجه سبز، تست دو‌نشستی تاریخچه تومان PASS اعلام نمی‌شود.

### بررسی Supabase و بازار تومانی — فقط خواندنی
- [x] پروژه Production سالم است؛ هیچ Development Branch وجود ندارد.
- [x] aggregate جدول‌های قیمت تومانی نشان داد: `market_toman_prices` شامل ۲۲۱ ردیف Nobitex و ۱۵۲ ردیف Wallex است؛ آخرین timestamp هر دو منبع `2026-11-17 22:04:26.622 UTC` است.
- [x] `market_toman_price_history` نیز ۲۲۱ ردیف Nobitex و ۱۵۲ ردیف Wallex دارد و آخرین timestamp همان زمان است؛ داده تازه در این دو جدول دیده نشد.
- [x] فهرست Edge Functionها نسخه ۳ تابع `refresh-toman-market-prices` را با SHA فعلی `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` نشان می‌دهد. این نسخه با Candidate جدید main یکسان نیست و deploy نشده است.
- [!] منبع فعلی Edge Function در main، Nobitex، Wallex و Bitpin را فراخوانی می‌کند؛ این با فهرست چهار منبع موردتأیید مالک (Nobitex، Wallex، Bit24 و Kifpool) منطبق نیست. Bit24 و Kifpool در این مسیر Toman فعلاً پوشش داده نشده‌اند؛ نباید Bitpin را جایگزین آن دو معرفی کرد.
- [!] بنابراین قیمت تومانی در Production stale است و پوشش چهارمنبعی تأیید نشده؛ Candidate اتمیک فقط زیرساخت تاریخچه را اصلاح می‌کند و به‌تنهایی تازگی داده را برنمی‌گرداند.

### رابط کاربری و گام بعد
- [x] ساختار فعلی شامل `index.html` تک‌صفحه‌ای و پوشه‌های `src`, `tests`, `supabase` است؛ صفحه سفارش Stop-Limit داده والد و رزرو را می‌خواند.
- [ ] گام UI بعدی: دریافت مستقل `execution_order_id` از جدول `orders` و نمایش وضعیت/Fill/remaining سفارش Limit فرزند کنار وضعیت parent؛ این تغییر در این نوبت انجام نشده است.
- [ ] پس از CI سبز، بررسی parity و ACL Candidate در محیط PostgreSQL ایزوله ادامه یابد. Production بدون تغییر می‌ماند؛ هیچ Migration، Grant، Policy، Edge Function، سفارش، معامله، رزرو، کیف پول، موجودی یا دفترکل کاربر تغییر داده نشده است.


### اصلاح دوم در regression guard — ۳۰ نوامبر ۲۰۲۶
- [x] Run #46404156871 روی commit `ce239c8a03d595f471433572f8ce1ecb0afc95d8` در مرحله Node/browser شکست خورد: ۸۱ تست موفق؛ یک خطای parse در regex تازه‌افزوده‌شده به‌دلیل escape بیش‌ازحد.
- [x] چون fail-fast فعال بود، مراحل PostgreSQL از جمله race harness این Run اجرا نشدند؛ بنابراین این اجرا هیچ نتیجه‌ای درباره SQL Candidate نمی‌دهد.
- [x] تست ساختاری به چهار بررسی literal `includes` تغییر کرد؛ Candidate SQL بدون تغییر باقی ماند.
- [ ] نتیجه PostgreSQL 17 CI بعدی هنوز لازم است تا اصلاح SQL و رقابت دو نشست تأیید شود.


### نتیجه نهایی CI اصلاح تاریخچه تومانی — ۳۰ نوامبر ۲۰۲۶
- [x] Commit کد/تست اصلاحی: `c2466f577d279abc750c495b4b5288b09584359d`.
- [x] GitHub Actions Run `46404320769` با نتیجه `success` پایان یافت: ۲۸ مرحله موفق، صفر ناموفق.
- [x] تست Node/browser: ۹۱ موفق، صفر ناموفق.
- [x] مرحله ۲۴ (atomic Toman history writer concurrency regression) در PostgreSQL 17 دورریختنی موفق شد؛ خروجی نهایی harness شامل race دو نشست، مرز شش‌ساعته، deduplication و ACL برابر PASS است.
- [x] تمام تست‌های Stop-Limit و TP/SL موجود در workflow نیز در همین اجرا موفق شدند.
- [!] این CI، Candidate را در دیتابیس موقت PostgreSQL 17 تأیید می‌کند؛ هنوز Supabase Production parity کامل یا Development Branch وجود ندارد. Candidate در `supabase/drafts` باقی می‌ماند.
- [x] هیچ تغییر مالی/ساختاری در Production، deploy تابع Edge یا فراخوانی worker/RPC انجام نشد.

### گام بعدی
1. [x] UI سفارش Stop-Limit: واکشی امن child از `orders` با scope همان user و نمایش وضعیت/filled/remaining child در کنار parent؛ تکمیل شد در ۱ دسامبر ۲۰۲۶.
2. سپس تکمیل منبع‌وفاداری بازار تومانی: دو منبع واقعی موجود در Production stale هستند و مسیر فعلی main هنوز Bitpin را به‌جای Bit24/Kifpool فراخوانی می‌کند؛ قبل از deploy باید API قرارداد هر چهار منبع بررسی و تست شود.
3. بررسی هشدارهای امنیتی Advisor (به‌ویژه دو SECURITY DEFINER قابل اجرا برای anon و Leaked Password Protection خاموش) فقط در مسیر ممیزی؛ هیچ Grant/Policy حساس بدون تأیید تغییر نکند.


## نوبت QA شبانه — نمایش وضعیت سفارش فرزند Stop-Limit — ۱ دسامبر ۲۰۲۶

### مبنای تازه و وضعیت واقعی
- [x] HEAD شاخه `main` مستقیماً از GitHub خوانده شد: `3534abac8207a91d623261fb6b06becf810b79bc`. آخرین commitهای جدید شامل اصلاح سازگاری ordinality در Candidate تاریخچه تومان، اصلاح regression guard و ثبت نتیجه CI بودند؛ این کارها تکرار نشدند.
- [x] اجرای GitHub Actions Run `46404320769` روی commit `c2466f577d279abc750c495b4b5288b09584359d` با نتیجه `success` تأیید شد: job موفق، ۲۴ مرحله اصلی موفق، ۹۱ تست Node/browser و مرحله ۲۴ رقابت دو نشست تاریخچه تومان در PostgreSQL 17 دورریختنی PASS.
- [x] Supabase `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ ۵۵ migration تا `20261121050216` ثبت شده و Development Branch خالی است.
- [x] فهرست Edge Function زنده نشان می‌دهد `refresh-toman-market-prices` هنوز نسخه ۳ با SHA-256 `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` است؛ Candidate جدید main مستقر نشده است.
- [x] aggregate فقط‌خواندنی بازار: `market_toman_prices` تعداد ۳۷۳ ردیف (۲۲۱ Nobitex و ۱۵۲ Wallex) و `market_toman_price_history` نیز ۳۷۳ ردیف دارد؛ آخرین `fetched_at/recorded_at` هر دو `2026-11-17 22:04:26.622 UTC` است. داده بازار تومانی همچنان stale است.
- [!] Edge Function فعلی main از Nobitex، Wallex و Bitpin استفاده می‌کند؛ این با فهرست منبع موردتأیید پروژه (Nobitex، Wallex، Bit24 و Kifpool) منطبق نیست. تا بررسی قرارداد API و تست providerها، deploy انجام نشود.
- [x] Supabase Advisor: دو SECURITY DEFINER برای anon، ۲۳ مورد برای authenticated و هشدار Leaked Password Protection خاموش؛ Performance یک گروه RLS initplan با ۱۱ مورد؛ Health بدون هشدار گزارش‌شده. هیچ مجوز یا تنظیم Auth تغییر نکرد.

### شکاف اولویت‌دار UI
- [x] `loadStopLimitOrders()` اطلاعات سفارش والد را از `orders` می‌خواند، اما برای سفارش‌های Triggered فقط شناسه `execution_order_id` را نشان می‌داد؛ وضعیت واقعی Limit فرزند، مقدار پرشده و مانده فرزند در فهرست Stop-Limit قابل مشاهده نبود.
- [x] برای شناسه‌های فرزند فقط سفارش‌های Triggered، واکشی جداگانه از `orders` افزوده شد؛ query با `user_id` نشست فعلی و `order_type='limit'` محدود است.
- [x] وضعیت فارسی، مقدار filled، remaining و قیمت Limit فرزند نمایش داده می‌شود. خطای query یا نبود child به پیام روشن نیازمند بررسی تبدیل می‌شود و کارت سفارش والد همچنان قابل مشاهده می‌ماند.
- [x] هیچ RPC مالی، worker، سفارش یا رزروی اجرا نشد؛ این تغییر فقط مسیر خواندن UI را توسعه می‌دهد.

### Commitهای این نوبت
- `b1e795d76936a9808983dd43946673a73cfbb271` — اصلاح UI و افزودن تست Regression.
- `c3892421d593077cf5c85ff247c83da51b597db8` — اصلاح مرز تست پس از مشاهده شکست CI.

### فایل‌های تغییر‌یافته
- `index.html` — واکشی محدود و نمایش وضعیت سفارش Limit فرزند.
- `tests/index-syntax.test.js` — Regression guard برای scope کاربر، نوع Limit، نمایش fill/remaining و مدیریت خطای child.
- `IMPLEMENTATION_STATUS.md` — ثبت این نوبت و شواهد تازه.

### تست و ایمنی
- [x] CI پایه Candidate تاریخچه تومان: Run `46404320769` موفق؛ ۹۱ تست Node/browser و ۲۴ مرحله اصلی موفق.
- [!] بازبینی بلافاصله پس از push نشان داد مرز انتهایی تست ساختاری، newline را با escape بیش‌ازحد جست‌وجو می‌کرد؛ این فقط خطای test guard بود، نه منطق UI. مرز تست به token مستقیم `async function cancelStopLimitOrder` تغییر کرد.
- [!] اجرای اولیه Run `46536072641` روی `b1e795d` به‌علت مرز newline بیش‌ازحد escapeشده در Regression guard شکست خورد؛ مرحله Node/browser متوقف شد و مراحل PostgreSQL skip شدند. این شکست از منطق UI نبود و در commit بعدی فقط مرز تست اصلاح شد.
- [x] commit اصلاح‌کننده تست: `c3892421d593077cf5c85ff247c83da51b597db8`؛ GitHub Actions Run `46536147687` روی همین SHA با نتیجه `success` پایان یافت: ۲۸/۲۸ مراحل موفق، ۹۲/۹۲ تست Node/browser، صفر شکست؛ مرحله رقابت دو‌نشستی تاریخچه تومان و تست‌های Market/Limit/Stop-Limit/TP-SL نیز PASS شدند.
- [x] ساخت Android Debug APK روی commit کد `b1e795d76936a9808983dd43946673a73cfbb271` در Run `46536072588` موفق شد؛ Artifact `DigiArz-Android-debug-APK` با اندازه ۳٬۵۲۵٬۳۷۰ بایت بارگذاری شد. نصب روی دستگاه واقعی/Emulator هنوز تأیید نشده است.
- [x] هیچ Migration، DDL، Grant، Policy، Edge Function deploy، Cron یا تنظیم Auth روی Production انجام نشد.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی کاربر خوانده/ایجاد/تغییر داده نشد.

### گام بعد
1. [x] نتیجه CI تغییر UI بررسی شد؛ شکست اولیه Regression guard از لاگ مشخص و اصلاح شد؛ اجرای نهایی Run `46536147687` سبز است.
2. منبع‌وفاداری بازار تومانی را برای Nobitex، Wallex، Bit24 و Kifpool با قراردادهای API و fixtureهای مستقل تکمیل کن؛ Bitpin را بدون تأیید مالک جایگزین نکن.
3. Candidate اتمیک تاریخچه را فقط پس از parity/ACL ایزوله و تأیید مالک به rollout نزدیک کن؛ ترتیب صحیح در صورت مجوز: Migration RPC، بررسی ACL، سپس deploy Edge Function.
4. هشدارهای SECURITY DEFINER و Leaked Password Protection فقط با ممیزی موردی و تأیید مالک تغییر کنند.


## اجرای روزانه — شفاف‌سازی پوشش و تازگی چهار منبع بازار تومانی — ۱ دسامبر ۲۰۲۶

### مبنای واقعی این اجرا
- [x] آخرین HEAD شاخه main از GitHub: 7cef32e80fa9d5ee1479f3e458717f028f35e3cf (commit ثبت تکمیل UI فرزند Stop-Limit؛ تاریخ ۳۰ نوامبر ۲۳:۲۵ UTC).
- [x] IMPLEMENTATION_STATUS.md، docs/STOP_LIMIT_QA_MATRIX.md، docs/TOMAN_MARKET_FEED_AUDIT_2026-11-22.md، ساختار root/src/tests/supabase و کد index.html خوانده شدند.
- [x] Supabase gfoaubfilhttnwjykaox برابر ACTIVE_HEALTHY و PostgreSQL 17.11.0.018 است؛ ۵۵ migration تا 20261121050216 ثبت است؛ Development Branch موجود نیست.
- [x] فهرست Edge Function زنده: refresh-toman-market-prices نسخه ۳ با SHA bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391.
- [x] aggregate فقط‌خواندنی market_toman_prices: Nobitex=221 و Wallex=152؛ آخرین fetched_at هر دو 2026-11-17 22:04:26.622 UTC و هر ۳۷۳ ردیف قدیمی‌تر از ۱۰ دقیقه است. Bit24/Kifpool در این جدول ردیف ندارند.
- [x] کد main و تابع مستقر فقط Nobitex/Wallex/Bitpin را فراخوانی می‌کنند؛ Bitpin جایگزین منابع تأییدشده Bit24 و Kifpool نیست. هیچ provider جدیدی بدون قرارداد و fixture معتبر حدس زده نشد.

### اقدام ملموس روی صفحه بازار تومانی
- [x] افزودن کارت‌های مستقل پوشش چهار منبع تأییدشده در index.html.
- [x] هر کارت تعداد ردیف snapshot، تعداد ردیف تازه، آخرین زمان ثبت و یکی از وضعیت‌های تازه/ترکیبی/قدیمی/نامشخص/داده ثبت‌نشده را نشان می‌دهد.
- [x] خطای خواندن Supabase از نبود داده یک provider جدا شده است.
- [x] منابع خارج از فهرست (مانند Bitpin) در بخش legacy مجزا نشان داده می‌شوند؛ متن صفحه دیگر Bitpin را به‌عنوان یکی از منابع موردتأیید معرفی نمی‌کند.
- [x] انتخاب نام فارسی دارایی از providerهای موردتأیید بر منبع legacy اولویت می‌گیرد.
- [x] محدودیت نمایش صریح است: کارت‌ها snapshot جدول market_toman_performance را می‌خوانند و probe زنده API نیستند.

### فایل‌ها
- index.html — UI پوشش/تازگی چهار منبع بازار تومانی و متن شفاف منابع.
- tests/toman-source-health.test.js — آزمون کارت‌ها، stale/fresh/missing، خطای read و escaping.
- docs/TOMAN_MARKET_FEED_AUDIT_2026-11-22.md — ثبت پیگیری ۱ دسامبر و محدودیت‌ها.
- IMPLEMENTATION_STATUS.md — همین گزارش، فایل‌ها، آزمون‌ها و گام بعد.

### آزمون و نتیجه
- [x] پیش‌بررسی ساختاری patch: anchorهای CSS/HTML/JS هرکدام دقیقاً یک بار یافت شدند؛ آزمون جدید روی node --test tests/*.test.js در workflow موجود اجرا خواهد شد.
- [ ] نتیجه GitHub Actions این commit هنوز در لحظه ثبت patch در دسترس نیست؛ تا مشاهده run سبز، موفقیت CI ادعا نمی‌شود.
- [ ] اجرای Node محلی در این نشست در دسترس نبود؛ CI مخزن مرجع تأیید نهایی است.

### مرز ایمنی و ریسک
- [x] فقط SELECT/metadata و خواندن source انجام شد؛ هیچ refresh function یا worker فراخوانی نشد.
- [x] هیچ سفارش، معامله، رزرو، کیف پول، موجودی یا سابقه مالی خوانده/تغییر داده نشد.
- [x] هیچ Migration، Grant، Policy، Edge Function deploy، cron change، APK release یا Production write انجام نشد.
- [!] مهم‌ترین مانع همچنان adapter واقعی Bit24/Kifpool، تازگی داده‌ها و parity نسخه مستقر با main است.

### گام بعدی
1. قرارداد پاسخ عمومی Bit24/Kifpool را با نمونه واقعی و fixtureهای پاک‌سازی‌شده بررسی کن؛ واحد قیمت و فیلتر دارایی رمزارزی باید اثبات شود.
2. adapterهای مستقل و آزمون‌های provider failure/partial success/timeout/unit normalization را در main اضافه و در CI دورریختنی اجرا کن.
3. هیچ deploy یا refresh در Production بدون تأیید صریح مالک انجام نشود.


### اصلاح رگرسیون تست UI منبع بازار — ۱ دسامبر ۲۰۲۶
- [x] اجرای اول push برای commit 9cb20a32798e932ec07aeeb0bf26dfe54670835e در Run #2879 شکست خورد: ۹۵ تست موفق و یک تست قدیمی loader ناموفق بود.
- [x] علت دقیق: تست vm برای loadTomanMarket تابع تازه‌افزوده renderTomanSourceHealth را در context شبیه‌سازی نکرده بود؛ خود چهار تست جدید source-health همگی PASS شدند.
- [x] تست قدیمی اصلاح شد تا callback جدید را stub کند و فراخوانی خطای خواندن با آرگومان‌های ([], true) را صریحاً assert کند.
- [ ] اجرای CI روی commit اصلاحی در انتظار نتیجه است؛ تا پایان سبز، CI موفق اعلام نمی‌شود.


### اصلاح دوم harness پس از CI — ۱ دسامبر ۲۰۲۶
- [x] Run #2880 روی commit 3887ade022e7d60ad995790519ada02aea7df0b9 دوباره در همان تست loader شکست خورد؛ ۹۵/۹۶ تست موفق بودند.
- [x] علت دقیق این بار تفاوت prototype آرایه خالی ساخته‌شده در VM با آرایه Node host بود؛ مقدارها یکسان بودند اما deepStrictEqual به‌درستی آن‌ها را cross-realm برابر نمی‌دانست.
- [x] assertion به بررسی مستقیم readFailed و طول آرایه تغییر کرد؛ رفتار برنامه تغییر نکرد.
- [ ] CI سوم روی commit اصلاحی در انتظار نتیجه است.


### نتیجه نهایی CI و مرور candidateها — ۱ دسامبر ۲۰۲۶، ۱۱:۲۶ UTC
- [x] Run #2881 روی commit b9ab4d66175c6d8ad4e9ace71fddbc671c5cf7ae با نتیجه SUCCESS تمام شد: ۲۸/۲۸ step موفق.
- [x] Node/browser: ۹۶ تست از ۹۶ تست موفق، ۰ شکست، ۰ skipped؛ چهار تست جدید source-health نیز PASS شدند.
- [x] آزمون‌های PostgreSQL دورریختنی و ایزوله شامل arithmetic/upsert، widening preflight، lock-timeout، DDL rollback، Market/Limit، Stop-Limit parent-child، trigger/cancel و TP-SL race و atomic Toman history همگی در همین run موفق شدند.
- [x] خطاهای دو run قبلی فقط test harness بودند و هر دو با اصلاح تست رفع شدند؛ منطق مالی یا Production تغییر نکرد.
- [x] Android workflow #340 روی commit 9cb20a32798e932ec07aeeb0bf26dfe54670835e موفق شد و artifact دیباگ DigiArz-Android-debug-APK با اندازه 3,527,160 بایت و وضعیت non-expired ایجاد شد: https://github.com/shahram-adim/DigiArz/actions/runs/46635876389
- [x] PR #71 با عنوان Add approved Bit24 and Kifpool Toman price providers همچنان Open/Draft و ادغام‌نشده است. CI آن در Run #2878 موفق بود (۹۹/۹۹ تست)؛ Kifpool live read-only contract تعداد ۱۲۴۶ coin و ۱۲۴۵ قیمت priceSellIRT را تأیید کرد.
- [!] آزمون زنده Bit24 در PR #71 اجرا نشد، چون GitHub Secret به نام BIT24_API_KEY در CI تنظیم نیست؛ مرحله به‌صراحت SKIPPED گزارش شد. بنابراین قرارداد زنده Bit24 هنوز تأیید نشده است.
- [!] PR #71 از base قدیمی 7cef32e شروع شده و هم‌زمان index.html و انتهای IMPLEMENTATION_STATUS.md را تغییر می‌دهد؛ قبل از هر Merge باید با دو commit جدید main rebase/reconcile و تغییرات هم‌پوشان حل شوند. Merge انجام نشد.
- [!] کد Production و main هنوز تابع قدیمی Nobitex/Wallex/Bitpin را دارند؛ PR #71 هنوز به main نرسیده است. هیچ deploy یا refresh انجام نشد.
- [!] snapshot زنده view market_toman_performance: Nobitex=221/221 stale، Wallex=152/152 stale، Bit24=0، Kifpool=0؛ آخرین fetched_at هر دو منبع موجود 2026-11-17 22:04:26.622 UTC.
- [!] تم کلی صفحه اصلی هنوز در CSS نهایی آبی/سفید است (متغیر --yellow روی #0878ee override شده) و با خواسته مشکی/زرد شبیه Binance فاصله دارد؛ این اجرا فقط پنل پوشش منابع بازار تومانی را با متغیرهای فعلی هماهنگ کرد.

### دستور اجرایی بعد
1. PR #71 را فقط read/review کن؛ ابتدا وضعیت secret Bit24 را با مالکیت و دسترسی امن بررسی کن یا قرارداد عمومی جایگزین را ثابت کن؛ سپس branch را با main جدید rebase و تست کامل را تکرار کن.
2. هیچ Merge، deploy، migration، cron refresh یا Production write بدون تأیید صریح انجام نشود.
3. پس از تثبیت providerها، UI تم مشکی/زرد و صفحه جزئیات/سفارش‌ها را مرحله‌ای تکمیل کن.


## نوبت دوم تضمین کیفیت — علت‌یابی فید قیمت تومانی و زمان‌بندی — ۲ دسامبر ۲۰۲۶

### مبنای تازه GitHub و جلوگیری از دوباره‌کاری
- [x] HEAD زنده شاخه `main` پیش از این ثبت: `e5da5a008057a34b77ee97e9c6c35dff8a7c1fbe`؛ فایل جاری `IMPLEMENTATION_STATUS.md` با SHA blob `17a5ccb8dc605cd3e2207132b39a7559e48051c5` دریافت شد.
- [x] نسبت به نقطه بررسی قبلی `7cef32e80fa9d5ee1479f3e458717f028f35e3cf` چهار commit جدید در main وجود دارد: افزودن UI پوشش/تازگی چهار منبع، دو اصلاح test harness مربوط به loader، و ثبت نتیجه CI. این کارها تکرار نشدند.
- [x] CI روی HEAD فعلی `e5da5a008057a34b77ee97e9c6c35dff8a7c1fbe`، Run `46636808016`، رویداد push، با نتیجه `success` پایان یافت؛ job اصلی و ۲۸ مرحله workflow موفق بودند، از جمله Node/browser و آزمون‌های PostgreSQL 17 دورریختنی و رقابت دو نشست تاریخچه تومانی.
- [x] Android Debug APK workflow `46635876389` روی commit کد `9cb20a32798e932ec07aeeb0bf26dfe54670835e` موفق است؛ این نتیجه ساخت APK است و نصب روی دستگاه واقعی را اثبات نمی‌کند.
- [x] PR #71 همچنان Draft/Open و از base قدیمی `7cef32e` است؛ head فعلی `1f6b9cd40c5cfbbe0db6c8527b675e4e869cc505`، وضعیت mergeability برابر `dirty` و برای HEAD فعلی check-run ثبت نشده است. ادغام یا rebase انجام نشد.
- [x] PR #73 درباره canonical pair/ticker guard همچنان Draft/Open، بر مبنای main فعلی و mergeable/clean است؛ کار آن تکرار نشد.

### یافته اولویت‌دار: فید قیمت تومانی زمان‌بندی سروری ندارد
- [x] فهرست زنده `cron.job` خوانده شد. job فعال `refresh-crypto-assets-toman` با زمان‌بندی `7-59/10 * * * *` فقط `SELECT public.refresh_crypto_assets_toman()` را اجرا می‌کند.
- [x] تعریف واقعی `refresh_crypto_assets_toman()` خوانده شد: فقط `crypto_assets.price_toman` را از `current_price_usd × market_fx_rates.price_toman` با شرط FX تازه به‌روزرسانی می‌کند؛ هیچ نوشتنی در `market_toman_prices` یا `market_toman_price_history` ندارد.
- [x] در فهرست کامل Cron هیچ job برای فراخوانی Edge Function `refresh-toman-market-prices` یا به‌روزرسانی feed جدول‌های `market_toman_*` وجود ندارد. job یک‌دقیقه‌ای `digiarz-market-price-refresh` نیز تابع مستقل `refresh_market_prices()` برای قیمت‌های مرجع بازار را اجرا می‌کند، نه feed تومانی صرافی‌ها.
- [x] کد UI فعلی `index.html` بررسی شد: `refreshTomanMarket()` هنگام ورود نشست کاربر فراخوانی می‌شود و هنگام بازبودن تب بازار تومانی، هر ۵ دقیقه تکرار می‌شود؛ با خروج از تب، timer پاک می‌شود. بنابراین مسیر فعلی browser/session-driven است، نه background scheduler مستقل.
- [x] Edge Function مستقر `refresh-toman-market-prices` همچنان نسخه ۳ با SHA-256 `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` و `verify_jwt=true` است؛ handler نیز نشست کاربر معتبر را بررسی می‌کند.
- [x] aggregate فقط‌خواندنی view `market_toman_performance`: Nobitex برابر ۲۲۱ ردیف و Wallex برابر ۱۵۲ ردیف؛ تعداد ردیف تازه در پنجره ۱۰ دقیقه صفر است. آخرین timestamp هر دو `2026-11-17 22:04:26.622+00 UTC` است.
- [x] `market_toman_prices` و `market_toman_price_history` هرکدام ۳۷۳ ردیف دارند: ۲۲۱ Nobitex و ۱۵۲ Wallex؛ آخرین زمان ثبت همان ۱۷ نوامبر است. Bit24 و Kifpool در داده Production هنوز ردیف ندارند.
- [!] نتیجه: علت ساختاریِ نبود به‌روزرسانی مستقل در زمان عدم حضور کاربر مشخص شد: Cron فعلی فقط قیمت تومانی مشتق‌شده در `crypto_assets` را تازه می‌کند و feed صرافی‌های تومانی را زمان‌بندی نمی‌کند. علت دقیق عدم موفقیت فراخوانی‌های browser از ۱۷ نوامبر هنوز قطعی نیست؛ لاگ Edge Function در خروجی قابل‌دسترسی این بررسی ارائه نشد.

### اقدام و مرز ایمنی
- [x] این نوبت فقط read-only SQL، خواندن کد/metadata و CI انجام داد؛ هیچ Cron، Worker، Edge Function، RPC مالی یا refresh بازار اجرا نشد.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول، دفترکل یا داده شخصی کاربر خوانده یا تغییر داده نشد.
- [x] هیچ Migration، DDL، Grant، Policy، Auth setting، Secret، Deploy یا تغییر Production انجام نشد.
- [!] شاخه `main` در GitHub هنوز protected نیست و required status checks خاموش‌اند؛ این مورد فقط ثبت شد و تنظیمات حفاظتی تغییر نکرد.

### گام اجرایی بعدی
1. در یک محیط ایزوله، طرح server-to-server برای اجرای زمان‌بندی‌شده feed تومانی طراحی شود؛ مسیر فعلی که `/auth/v1/user` را الزام می‌کند نباید با ارسال کورکورانه service-role token دور زده شود.
2. برای scheduler، احراز هویت داخلی مستقل و محرمانه، نگهداری secret در Vault، timeout، محدودیت نرخ، قفل/هم‌زمانی، idempotent upsert و سیاست partial-provider failure طراحی و تست شود.
3. چهار provider موردتأیید (Nobitex، Wallex، Bit24، Kifpool) فقط پس از تثبیت PR #71 و تأیید قراردادها در Candidate پوشش داده شوند؛ Bit24 live contract هنوز به Secret نیاز دارد و PR #71 با main فعلی dirty است.
4. پس از CI ایزوله و تأیید صریح مالک، برنامه استقرار به ترتیب Migration/RPC لازم، Edge Function، سپس Cron تهیه شود. تا آن زمان Production و زمان‌بندی فعلی دست‌نخورده بمانند.


## اجرای روزانه — شفاف‌سازی زمان‌بندی واقعی بازار تومانی و بازبینی Stop-Limit — ۲ دسامبر ۲۰۲۶، ۱۴:۴۲ تهران

### مبنای واقعی مخزن و CI
- [x] HEAD زنده شاخه `main` پیش از این تغییر: `0fb5b7e012f8c2b9fccb18263490eabace70daee`؛ commit قبلی با پیام `docs(qa): record Toman feed scheduler root-cause`.
- [x] اجرای Push workflow برای همین HEAD: Run `46764560665`، نتیجه `success`.
- [x] فایل‌های `index.html`، `tests/toman-source-health.test.js`، `docs/STOP_LIMIT_QA_MATRIX.md` و همین فایل وضعیت بازخوانی شدند. چهار منبع موردتأیید در UI از قبل تفکیک شده‌اند؛ تغییر امروز تکرار کارت‌ها یا تست‌های موجود نیست.
- [x] PR #75 با عنوان `Canonical pair identity and exchange inventory rollout (1,182 eligible assets)` همچنان Draft/Open و ادغام‌نشده است؛ هیچ PR یا شاخه کاری دیگری ادغام نشد.

### یافته تازه از Supabase Production — فقط خواندنی
- [x] پروژه `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ Development Branch وجود ندارد.
- [x] فهرست Cron دوباره خوانده شد: `digiarz-stop-limit-orders` (job 12) و `digiarz-limit-orders` (job 8) هر دو فعال و هر دقیقه اجرا می‌شوند. این فقط فعال‌بودن زمان‌بندی را ثابت می‌کند و چرخه سفارش را آزمایش نمی‌کند.
- [x] job بازار تومانی `refresh-crypto-assets-toman` هر ۱۰ دقیقه فقط `public.refresh_crypto_assets_toman()` را اجرا می‌کند؛ این تابع صرفاً `crypto_assets.price_toman` را از قیمت USD و FX تازه محاسبه می‌کند و فید `market_toman_prices` را به‌روزرسانی نمی‌کند. هیچ Cron مستقل برای Edge Function `refresh-toman-market-prices` در فهرست فعال وجود ندارد.
- [x] Edge Function `refresh-toman-market-prices` فعال، نسخه ۳ و `verify_jwt=true` است؛ SHA آن `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` است.
- [x] Snapshot فقط‌خواندنی `market_toman_performance`: نوبیتکس ۲۲۱ ردیف و والکس ۱۵۲ ردیف؛ برای هر دو منبع تعداد ردیف تازه در ۱۰ دقیقه صفر و آخرین دریافت `2026-11-17 22:04:26.622+00 UTC` است. Bit24 و Kifpool هیچ ردیفی ندارند.
- [x] اثرانگشت تابع زنده `process_stop_limit_orders()` برابر `66357ab4a2247019f22a8b6ab6eac6fe` و با snapshot ثبت‌شده در QA برابر است. تابع فعال در حلقه همگام‌سازی والد/فرزند از `FOR UPDATE OF c,parent SKIP LOCKED` استفاده می‌کند؛ draft candidate قفل `child` را هم اضافه می‌کند. این تفاوت همچنان بازبینی‌نشده است و candidate روی Production اعمال نشده است.
- [x] Migration ledger همچنان تا نسخه `20261121050216` پیش می‌رود؛ هیچ Migration اجرا نشد.

### اقدام ملموس روی صفحه بازار تومانی
- [x] متن زیر کارت‌های منبع در `index.html` دقیق شد: بازخوانی خودکار به نشست کاربر وابسته است: هنگام ورود یا بازکردن تب بازار تومانی و سپس هر ۵ دقیقه تا وقتی این تب باز است؛ زمان‌بندی مستقل سمت سرور برای این فید فعال نیست.
- [x] این متن با وضعیت واقعی کد مرورگر (timer پنج‌دقیقه‌ای محدود به تب) و Cronهای Production تطبیق دارد؛ از برداشت اشتباه «فید همیشه‌فعال و پس‌زمینه» جلوگیری می‌کند.
- [x] یک Regression test در `tests/toman-source-health.test.js` اضافه شد تا افشای محدوده refresh و نبود scheduler سمت سرور از UI حذف نشود.
- [x] commit `596e2249fc6932bc4c2e6527f1b9ec5e54b07e0f` در Run `46870271347` با نتیجه `success` پایان یافت: ۲۸/۲۸ مرحله موفق، از جمله آزمون‌های دو‌نشستی Stop-Limit trigger/cancel، child execution/cancel، parent-child lifecycle و retry رزرو نامعتبر.
- [x] ساخت Android Debug APK در Run `46870271296` موفق شد؛ Artifact `DigiArz-Android-debug-APK` با حجم ۳٬۵۲۷٬۲۵۲ بایت و SHA-256 `9acd3f3949e2ab7e87e2076416744ab4aa963a815e8c6fb9ab91c042df9dc619` ساخته شد. نصب روی دستگاه واقعی آزمایش نشده است.
- [!] commit نهاییِ اصلاح دقت متن `a3e738df046184c36bac05e38273a8e4ca999eb1` در زمان ثبت این گزارش HEAD فعلی است؛ Run `46870580541` (Exact decimal tests) و Run `46870580534` (Android APK) هنوز `in_progress` هستند. نتیجه سبز برای این SHA تا پایان این دو Run ادعا نمی‌شود.

### وضعیت QA موتور Stop-Limit
- [x] آزمون‌های PostgreSQL 17 دورریختنی GitHub Actions و تست دو‌نشستی trigger/cancel طبق ماتریس QA در commitهای قبلی موفق بوده‌اند.
- [x] fingerprint تابع Production با snapshot برابر است و cron فعال است؛ هیچ‌کدام اثبات تست کامل Supabase یا اجرای موفق چرخه کاربر نیست.
- [!] مانع اصلی همچنان نبود Supabase Development Branch/پروژه تست ایزوله در دسترس است. به‌دلیل هزینه احتمالی و ترجیح Free plan، branch/project جدید ساخته نشد.
- [!] تفاوت قفل‌گذاری ردیف child بین تابع Production و candidate باید با آزمون دو‌نشستی اختصاصی child-fill/parent-sync بررسی شود؛ تا آن زمان هیچ candidate جایگزین تابع فعال نمی‌شود.

### فایل‌های تغییرکرده در این نوبت
- `index.html` — شفاف‌سازی محدوده بازخوانی بازار تومانی.
- `tests/toman-source-health.test.js` — Regression test برای متن شفافیت زمان‌بندی.
- `IMPLEMENTATION_STATUS.md` — ثبت وضعیت واقعی، شواهد Supabase و محدودیت QA.

### مرز ایمنی
- [x] فقط SELECT/metadata و خواندن فایل‌ها انجام شد؛ هیچ worker، RPC مالی، Edge Function refresh یا Cron اجرا نشد.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول، دفترکل یا تاریخچه مالی خوانده/ایجاد/تغییر داده نشد.
- [x] هیچ Migration، DDL، Grant، Policy، Auth setting، Secret، Deploy، Merge یا Release انجام نشد.

### گام اجرایی بعدی
1. پس از CI سبز این تغییر UI، یک تست دو‌نشستی مستقل برای رقابت child Limit fill با parent/child sync روی snapshot دقیق Production بساز؛ نتیجه باید وضعیت میانی و همگرایی چرخه بعد را ثبت کند.
2. سپس اختلاف قفل `child` را از نظر اثر روی تأخیر/همگام‌سازی بررسی و candidate را فقط در PostgreSQL ایزوله ارزیابی کن.
3. برای بازار تومانی، قراردادهای Bit24/Kifpool و طرح server-to-server scheduler را در محیط آزمایشی تکمیل کن؛ هیچ deploy یا Cron Production بدون تأیید صریح انجام نشود.


### ثبت نهایی اجرای امروز — وضعیت CI پس از اصلاح متن
- [x] تغییر UI اولیه در commit `596e2249fc6932bc4c2e6527f1b9ec5e54b07e0f` و تست Regression آن روی main ثبت شد.
- [x] CI همان commit: Run `46870271347` با ۲۸ مرحله موفق و صفر شکست؛ تمام مراحل اختصاصی Stop-Limit در آن Run موفق شدند.
- [x] APK دیباگ همان commit در Run `46870271296` ساخته و به‌عنوان Artifact بارگذاری شد؛ این مدرک ساخت است، نه آزمون نصب.
- [x] متن در commit بعدی `a3e738df046184c36bac05e38273a8e4ca999eb1` دقیق‌تر شد تا refresh هنگام ورود/بازکردن تب و timer پنج‌دقیقه‌ایِ زمان بازبودن تب را جداگانه توصیف کند.
- [!] دو workflow مربوط به SHA نهایی `a3e738d` در آخرین مشاهده هنوز در حال اجرا بودند؛ برای تأیید نهایی باید همان SHA و همان Runها بررسی شوند.


### نتیجه نهایی workflowهای کد UI — ۲ دسامبر ۲۰۲۶
- [x] commit کد نهایی `a3e738df046184c36bac05e38273a8e4ca999eb1`: Exact decimal Run `46870580541` با نتیجه `success` و Android APK Run `46870580534` با نتیجه `success`.
- [x] اجرای Exact decimal شامل ۲۸ مرحله PostgreSQL/Node و آزمون‌های Stop-Limit/TP-SL بود؛ نتیجه هر دو workflow برای SHA کد `a3e738d` سبز است.
- [x] Artifact دیباگ APK برای همین SHA در Run `46870580534` ساخته شد؛ این صرفاً build artifact است و نصب روی گوشی هنوز آزمایش نشده است.
- [!] commit مستندسازی بعدی `9548587373d9595de009354004032359dcae658d` فقط `IMPLEMENTATION_STATUS.md` را تغییر داده؛ Push workflow آن در آخرین مشاهده در حال اجرا بود و نتیجه‌اش جداگانه بررسی شود.


## نوبت دوم تضمین کیفیت — راستی‌آزمایی شکاف استقرار فید تومانی — ۳ دسامبر ۲۰۲۶

### مبنای تازه
- [x] آخرین commitهای main خوانده شدند؛ HEAD پیش از ثبت این گزارش: `be7db951938c34de58ef2395fe29f6e966f30dea` با پیام `docs(status): confirm Toman UI workflow results`.
- [x] فایل جاری IMPLEMENTATION_STATUS.md پیش از تغییر مجدداً از main دریافت شد؛ blob SHA: `48fc724641b55aefc9075d5ae602dcc8fd72fc0e`.
- [x] Push workflow روی HEAD بالا، Run `46870948744`، با نتیجه SUCCESS و وضعیت completed ثبت شده است. این Run شامل Exact decimal tests است؛ Combined Status endpoint فهرست statusهای جداگانه‌ای برنگرداند.
- [x] تغییرات روز قبل در UI پوشش منابع، شفاف‌سازی زمان‌بندی و نتیجه workflowها شناسایی شد و تکرار نشد.

### یافته بحرانی تازه: کد main به RPCای وابسته است که در Production وجود ندارد
- [x] فایل `supabase/functions/refresh-toman-market-prices/index.ts` در main با SHA blob `3bc012c1eb59df11a17267d589ddc126a3b5f961` خوانده شد. نسخه main پس از upsert قیمت جاری، به `/rest/v1/rpc/record_toman_market_price_history` درخواست می‌فرستد و انتظار دارد RPC عدد صحیح تعداد ردیف‌های درج‌شده را برگرداند.
- [x] تابع مستقر Supabase با نسخه ۳ و SHA-256 `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` بازخوانی شد؛ بدنه زنده قدیمی است و تاریخچه را با REST insert مستقیم ثبت می‌کند، نه RPC اتمیک main.
- [x] فهرست migrationهای Production تا `20261121050216` خوانده شد. همچنین `to_regprocedure('public.record_toman_market_price_history(jsonb,timestamp with time zone)')` مقدار NULL برگرداند؛ بنابراین RPC موردنیاز کد main در Production وجود ندارد.
- [!] این یک شکاف واقعی استقرار/سازگاری است: استقرار Edge Function فعلی main پیش از نصب Migration/RPC متناظر، مرحله تاریخچه را با Warning از دست می‌دهد؛ قیمت جاری ممکن است جداگانه upsert شود. هیچ استقرار یا Migration انجام نشد.

### وضعیت داده و زمان‌بندی، فقط خواندنی
- [x] جدول `market_toman_prices`: نوبیتکس ۲۲۱ و والکس ۱۵۲ ردیف؛ آخرین `fetched_at` هر دو `2026-11-17 22:04:26.622+00`.
- [x] جدول `market_toman_price_history`: نوبیتکس ۲۲۱ و والکس ۱۵۲ ردیف؛ آخرین `recorded_at` همان زمان است.
- [x] ستون زمانی واقعی جدول جاری `fetched_at` و ستون تاریخچه `recorded_at` است؛ تلاش اولیه با نام ستون نادرست `updated_at/created_at` خطای 42703 داد و هیچ داده‌ای تغییر نکرد.
- [x] Cron فعال Production اکنون ۱۴ job دارد. jobهای `digiarz-bit24-request/process` و `digiarz-iran-exchange-request/process` مربوط به کشف/همگام‌سازی دارایی‌های صرافی هستند، نه دریافت قیمت‌های تومانی. `refresh-crypto-assets-toman` فقط `refresh_crypto_assets_toman()` را اجرا می‌کند.
- [x] آخرین سوابق cron خوانده‌شده برای درخواست/پردازش sync و refresh مشتق‌شده عمدتاً succeeded هستند؛ این موفقیت‌ها تازگی جدول‌های `market_toman_prices` را اثبات نمی‌کنند.
- [x] پروژه Supabase `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است؛ migration ledger همان ۵۵ نسخه تا `20261121050216` را نشان می‌دهد.

### اقدام و مرز ایمنی
- [x] اقدام این نوبت ثبت این یافته تازه در همین فایل وضعیت است؛ هیچ کد اجرایی یا SQL Production تغییر نکرد.
- [x] همه Queryهای Supabase فقط SELECT/metadata بودند؛ هیچ Edge Function، Worker، RPC مالی، Cron یا refresh اجرا نشد.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول، دفترکل یا داده شخصی کاربر خوانده/ایجاد/تغییر داده نشد.
- [x] هیچ Migration، DDL، Grant، Policy، Secret، Auth setting، Deploy، Merge یا Release انجام نشد.

### گام اجرایی بعدی
1. Candidate Migration مربوط به RPC اتمیک را در GitHub با تابع زنده، امضای دقیق PostgREST و ACL مقایسه کن؛ نبود آن در migration ledger را با یک migration افزایشیِ مستقل و نام‌گذاری صحیح حل کن، نه با تغییر تاریخچه migration.
2. تست ایزوله باید نبود/وجود RPC، پاسخ عدد صحیح، ACL برای service role، رد anon/authenticated، idempotency شش‌ساعته و رقابت دو نشست را پوشش دهد.
3. تنها پس از موفقیت CI و تأیید صریح مالک، ابتدا Migration/RPC و سپس Edge Function مستقر شوند؛ ترتیب معکوس ممنوع است.
4. PR #71 و قرارداد زنده Bit24/Kifpool همچنان جداگانه نیازمند reconcile و شواهد provider هستند؛ وجود cron asset-sync موفق، اثبات feed قیمت نیست.


## ممیزی روزانه — شکاف RPC تاریخچه قیمت تومانی و آمادگی QA ایزوله — ۳ دسامبر ۲۰۲۶

### وضعیت مبنا از مخزن و سرویس زنده
- [x] آخرین commit شاخه main هنگام این ممیزی `bec431e38f3720d2422c1cc3f0c1db9c5b7a4cdb` با پیام `docs(qa): record production Toman RPC deployment gap` است.
- [x] اجرای Push workflow روی همین commit با Run `46994125076`، شماره `3388`، نتیجه `success` و وضعیت `completed` تأیید شد.
- [x] Supabase پروژه `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است.
- [x] Migration ledger زنده تا `20261121050216` ادامه دارد؛ هیچ Development Branch در حال حاضر وجود ندارد.
- [x] شمارش فقط‌خواندنی جداول مالی/شرطی: `orders=0`، `conditional_orders=0` و `order_reservations=0`. این شمارش، آزمون چرخه مالی نیست و جایگزین محیط تست ایزوله نمی‌شود.

### یافته کد/استقرار — عدم هم‌نسخه بودن Edge Function
- [x] نسخه main در `supabase/functions/refresh-toman-market-prices/index.ts` از RPC با امضای `public.record_toman_market_price_history(jsonb,timestamptz)` از طریق PostgREST استفاده می‌کند؛ پاسخ را عدد صحیح تعداد ردیف‌های درج‌شده انتظار دارد.
- [x] نسخه مستقر `refresh-toman-market-prices` هنوز version `3` با SHA-256 `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` است و بدنه آن به‌جای RPC از خواندن/نوشتن مستقیم REST در جدول تاریخچه استفاده می‌کند.
- [x] در Migration ledger زنده، نسخه‌ای برای RPC مذکور مشاهده نشد؛ یادداشت قبلی نیز `to_regprocedure(...)` را NULL ثبت کرده است. بنابراین انتشار Edge Function فعلی main بدون migration افزایشی متناظر، می‌تواند نوشتن تاریخچه را با Warning از دست بدهد.
- [!] کد main و تابع مستقر از نظر persistence هم‌قرارداد نیستند. این اختلاف با اجرای تست روی Production حل نمی‌شود و هیچ‌کدام از آن‌ها در این نوبت مستقر/اجرا نشدند.

### گام امن بعدی و معیار پذیرش
1. فایل migration کاندید RPC و تست‌های آن را از GitHub بازیابی و signature، search_path، idempotency و ACL را خط‌به‌خط با تابع زنده تطبیق بده.
2. تست مستقل PostgreSQL 17 باید پاسخ integer، درج صفر/چندردیفی، تکرار idempotent، رقابت دو نشست، و رد نقش‌های anon/authenticated را پوشش دهد؛ فقط service_role مجاز به اجرای RPC نوشتنی باشد.
3. در این لحظه هیچ Supabase Development Branch وجود ندارد؛ ایجاد آن ممکن است هزینه داشته باشد و در این اجرا انجام نشد. تا فراهم شدن محیط ایزوله، تست چرخه کامل روی Production ممنوع باقی می‌ماند.
4. پس از CI سبز و تأیید صریح مالک برای انتشار، migration افزایشی ابتدا و Edge Function بعد از آن deploy شود؛ هیچ تغییر تاریخچه migration یا پاک‌سازی داده انجام نشود.

### مرز ایمنی و اقدام این نوبت
- [x] فقط خواندن GitHub، migration ledger، وضعیت پروژه، تعریف/نسخه Edge Function و شمارش aggregate جداول انجام شد.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول، تراکنش یا سابقه مالی ایجاد/تغییر نشد؛ Worker، RPC مالی، Cron یا refresh اجرا نشد.
- [x] هیچ Migration، DDL، Grant، Policy، Secret، Deploy، Merge یا Release انجام نشد.
- [x] اقدام این نوبت: تکمیل این ممیزی قابل بازبینی در همین سند وضعیت، بدون تکرار اصلاح UI روز قبل.


## ممیزی شبانه — بازبینی مجدد RPC تاریخچه تومانی پس از تغییرات Production — ۴ دسامبر ۲۰۲۶

### وضعیت تازه و اصلاح برداشت قبلی
- [x] HEAD فعلی main در شروع این نوبت: `25b1edb28b267ea1d3390c9d9b7a655308c3bfb4`؛ آخرین کامیت پیش از این اجرا `docs(qa): record live Toman RPC compatibility audit` است.
- [x] Push workflow همین SHA با Run `47095101446`، شماره `3462`، وضعیت completed/success بررسی شد. job شامل ۲۴ مرحله اصلی؛ از جمله «Run atomic Toman history writer concurrency regression» موفق بود.
- [x] وضعیت Supabase: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`.
- [!] وضعیت ثبت‌شده در بخش ۳ دسامبر اکنون منسوخ است: Migration ledger زنده دو نسخه جدید `20261203213113` و `20261203213116` را نشان می‌دهد؛ تابع `public.record_toman_market_price_history(jsonb,timestamptz)` دیگر NULL نیست و در Production موجود است.
- [!] این دو نسخه Migration پس از آخرین commit فعلی main در ledger دیده می‌شوند؛ منشأ و تطبیق دقیق فایل‌های migration با main هنوز باید reconcile شود. جست‌وجوی فایل‌ها با دو نام حدس‌زده‌شده در مسیر migrations، 404 داد؛ بنابراین مسیر یا نام فایل منبع را تأییدشده فرض نکنید.

### وضعیت RPC و دسترسی‌ها — فقط خواندنی
- [x] تابع تاریخچه: مالک postgres، SECURITY DEFINER، `search_path='' `، خروجی integer.
- [x] ACL تابع تاریخچه فقط postgres و service_role را مجاز نشان می‌دهد؛ anon و authenticated مجوز EXECUTE ندارند.
- [x] تابع `try_acquire_toman_market_refresh_lease(uuid,integer)` و `release_toman_market_refresh_lease(uuid)` نیز موجودند؛ هر دو SECURITY DEFINER با مالک postgres و ACL محدود به postgres/service_role.
- [x] جدول `public.toman_market_refresh_lease` وجود دارد.
- [!] هیچ Cron اختصاصی برای `refresh-toman-market-prices` در ۱۴ job فعال دیده نشد؛ وجود lease به‌تنهایی زمان‌بندی ایجاد نمی‌کند.
- [!] Edge Function Production همچنان version 3 با SHA-256 `bd85141a8dbe59329235b5266ee391c6953865e97e91253f3e3e3946b155b391` است و بدنه مستقر از مسیر مستقیم REST برای history استفاده می‌کند؛ main به RPC اتمیک تکیه دارد. پس کد Edge هنوز هم‌نسخه نیست.
- [!] تابع فعلی main هنوز Providerهای Nobitex، Wallex و Bitpin را فراخوانی می‌کند؛ منبع Bitpin با الزام تأییدشده Bit24/Kifpool سازگار نیست و باید پیش از انتشار رفع شود.

### تازگی داده
- [x] فقط‌خواندنی: `market_toman_prices` برابر ۳۷۳ ردیف و آخرین `fetched_at=2026-11-17 22:04:26.622+00`.
- [x] `market_toman_price_history` برابر ۳۷۳ ردیف و آخرین `recorded_at=2026-11-17 22:04:26.622+00`.
- [!] داده‌های بازار همچنان بیش از دو هفته قدیمی‌اند؛ هیچ refresh یا worker برای آزمودن آن اجرا نشد.

### اقدام، تست و محدودیت
- [x] این نوبت فقط GitHub، Migration ledger، فهرست Edge Functions، تعریف/ACL توابع، جدول lease، Cron و aggregate timestamp/count بازار را خواند.
- [x] CI واقعی روی SHA فعلی main موفق است: Run `47095101446`؛ همه ۲۴ مرحله اصلی شامل تست رقابت تاریخچه اتمیک موفق.
- [x] فایل Edge مستقر با فایل main مقایسه شد؛ اختلاف نسخه و روش persistence تأیید شد.
- [x] هیچ تست یا RPC نوشتنی روی Supabase Production اجرا نشد.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول، دفترکل یا داده کاربر ایجاد/تغییر داده نشد؛ هیچ Worker مالی اجرا نشد.
- [x] هیچ Migration، DDL، Cron، Grant، Policy، Secret، Deploy، Merge یا Release در این نوبت انجام نشد.

### گام بعدی دقیق
1. فایل‌های Migration مربوط به دو نسخه `20261203213113` و `20261203213116` را در GitHub tree/تاریخچه پیدا و SHA/محتوای آن‌ها را با تعریف زنده و ledger تطبیق بده؛ هر drift را با migration افزایشی و بدون دستکاری تاریخچه حل کن.
2. بررسی کن تابع lease واقعاً در Edge Function Candidate فراخوانی می‌شود و در همه مسیرهای موفق/خطا با token خودش آزاد می‌شود؛ timeout/expiry و رقابت دو اجرا را فقط در PostgreSQL ایزوله تست کن.
3. قرارداد Provider را به Nobitex، Wallex، Bit24 و Kifpool محدود و Fixtureهای مستقل هر چهار منبع را سبز کن؛ Bitpin را بدون تأیید جایگزین منابع مصوب نکن.
4. پس از سازگاری migration، CI و تأیید صریح مالک برای انتشار، ابتدا اطمینان از وجود RPC/lease و سپس Edge Function و در آخر Cron انجام شود. تا آن زمان Production دست‌نخورده بماند.


## ممیزی اجرایی مستقل — تطبیق واقعی فید تومانی و Stop-Limit — ۴ دسامبر ۲۰۲۶، ۱۴:۰۹ تهران

### مبنای واقعی مخزن و CI
- HEAD شاخه main در شروع اجرا: `0e16e40c2ab27a41522e902bad68eda939adc05f`، پیام `docs(qa): reconcile live Toman RPC and refresh lease state`.
- Push workflow روی همین SHA: Run `47226014123`، شماره `3479`، وضعیت completed/success.
- فایل `IMPLEMENTATION_STATUS.md` در main هنوز آخرین تاریخ‌گذاری قبلی را داشت؛ این یادداشت برای ثبت snapshot تازه افزوده شد.

### اختلاف مهم main با Supabase مستقر
- فایل main در `supabase/functions/refresh-toman-market-prices/index.ts` هنوز Providerهای Nobitex، Wallex و Bitpin را فراخوانی می‌کند؛ Bitpin با فهرست چهار منبع مصوب (Nobitex، Wallex، Bit24 و Kifpool) منطبق نیست.
- Edge Function زنده `refresh-toman-market-prices` اکنون ACTIVE، نسخه ۴ و SHA-256 برابر `736004b2f894d7a3599dfeb79dbf7bf2e61f789e768bda689c2abb3afcbe1579` است. محتوای مستقر چهار Provider مصوب را فراخوانی می‌کند و lease را با `try_acquire_toman_market_refresh_lease` می‌گیرد و در finally با token همان اجرا آزاد می‌کند.
- Cron زنده `digiarz-toman-provider-refresh` فعال و هر ۵ دقیقه است؛ درخواست با سه secret ذخیره‌شده در Vault ارسال می‌شود. بنابراین یادداشت قبلی مبنی بر نبود Cron اختصاصی اکنون منسوخ است.
- Migration ledger زنده علاوه بر دو نسخه تاریخچه/lease، این دو نسخه را نیز دارد: `20261204085216` (`widen_toman_price_precision_preserve_view`) و `20261204085510` (`add_vault_backed_toman_refresh_scheduler`). تلاش برای بازیابی دو فایل با مسیر حدسی `supabase/migrations/<version>_<name>.sql`، 404 داد؛ مسیر واقعی فایل‌ها هنوز از GitHub تأیید نشده است. هیچ تاریخچه migration دستکاری نشد.
- نتیجه: Production در این بخش از main جلوتر است؛ deploy مجدد فایل main فعلی می‌تواند Providerهای مصوب و رفتار lease نسخه ۴ را عقب‌گرد دهد. تا هم‌ترازی source انجام نشود، deploy ممنوع/متوقف بماند.

### تازگی واقعی داده — SELECT فقط‌خواندنی
- `market_toman_prices`: تعداد ۱,۶۳۴ ردیف؛ بیشترین `fetched_at=2026-12-04 10:40:04.458+00`.
- `market_toman_price_history`: تعداد ۲,۰۰۲ ردیف؛ بیشترین `recorded_at=2026-12-04 08:55:28.952+00`.
- این aggregateها نشان می‌دهند فید در روز جاری داده ثبت کرده؛ پوشش کامل هر دارایی/منبع یا کیفیت همه ردیف‌ها از این شمارش به‌تنهایی اثبات نمی‌شود.

### وضعیت Stop-Limit و هشدارهای امنیتی
- catalog فقط‌خواندنی: `process_stop_limit_orders()` از authenticated قابل اجرا نیست؛ `place_stop_limit_order` و `cancel_stop_limit_order` برای authenticated مجازند. این تفکیک با worker داخلی در برابر اقدام کاربر سازگار به‌نظر می‌رسد، اما آزمون چرخه سفارش روی Production انجام نشد.
- Security Advisor: هشدار critical ندارد؛ ۲ تابع SECURITY DEFINER برای anon و ۲۳ تابع برای authenticated در lint گزارش شده‌اند؛ leaked-password protection غیرفعال است. این هشدارها نیازمند بررسی تابع‌به‌تابع و سیاست دسترسی‌اند، نه revoke گروهی.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول، تراکنش یا سابقه مالی ایجاد/تغییر نشد. هیچ Worker/RPC مالی اجرا نشد.

### اقدام این اجرا و گام بعد
- اقدام ملموس: ممیزی تطبیق source مستقر با main، وضعیت scheduler/lease، تازه‌بودن aggregate داده و دسترسی‌های Stop-Limit؛ نتیجه در همین سند ثبت شد.
- تست CI موجود روی SHA مبنا موفق است؛ تغییر این نوبت صرفاً مستندسازی است و CI جدید برای commit مستندسازی هنوز نتیجه ندارد.
- گام بعد: بازیابی فایل‌های migration واقعی از GitHub history/tree یا مسیر درست؛ سپس همگام‌سازی امن source نسخه ۴ با main (چهار Provider و lease)، افزودن fixture/regressionهای چهار منبع و آزمون lease دو نشست در PostgreSQL 17 ایزوله. تا آن زمان هیچ deploy، migration، cron، grant یا تغییر مالی Production انجام نشود.


## ممیزی شبانه مستقل — فید تومانی، زمان‌بندی و رفتار خطای تاریخچه — ۵ دسامبر ۲۰۲۶، ۰۲:۱۰ تهران

### مبنای تازه GitHub و CI
- آخرین HEAD مشاهده‌شده main پیش از این ثبت: `bd7f26454cdd988133dbf908ec553a4b404d8f4a`؛ آخرین کامیت با پیام `docs(qa): reconcile deployed Toman feed and Stop-Limit snapshot`.
- Push workflow برای همین SHA: Run `47318318310`، شماره `3544`، وضعیت `completed/success`.
- فایل وضعیت پیش از ویرایش با blob SHA `18c2051173155a3a39da8b0002f606c4e647280d` دریافت شد؛ فایل Edge Function main نیز با SHA `3bc012c1eb59df11a17267d589ddc126a3b5f961` خوانده شد.

### وضعیت واقعی Supabase در زمان اجرا — فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است.
- Migration ledger شامل ۵۵ نسخه است؛ آخرین نسخه `20261204085510 add_vault_backed_toman_refresh_scheduler`.
- تابع Edge زنده `refresh-toman-market-prices` فعال، نسخه ۴، SHA-256 برابر `736004b2f894d7a3599dfeb79dbf7bf2e61f789e768bda689c2abb3afcbe1579` است؛ چهار منبع Nobitex، Wallex، Bit24 و Kifpool را فراخوانی می‌کند و lease را در finally با token همان اجرا آزاد می‌کند.
- Cron `digiarz-toman-provider-refresh` (job 19) فعال و هر پنج دقیقه اجرا می‌شود. هشت اجرای اخیر از ۲۲:۰۵ تا ۲۲:۴۰ UTC همگی `succeeded` بوده‌اند. این موفقیت فقط موفقیت فراخوانی زمان‌بندی‌شده را ثابت می‌کند، نه موفقیت همه Providerها یا ثبت تاریخچه.
- RPC تاریخچه `record_toman_market_price_history(jsonb,timestamptz)` در Production موجود است.

### پوشش و تازگی داده
- `market_toman_prices`: مجموع ۱,۶۳۵ ردیف؛ بیشترین `fetched_at=2026-12-04 22:40:03.788+00`.
- تفکیک منبع: Bit24=172، Kifpool=1,073، Nobitex=226، Wallex=164.
- در پنجره ۱۰ دقیقه‌ای: Bit24=172، Kifpool=1,073، Nobitex=226 و Wallex=157؛ بنابراین ۷ ردیف Wallex در این آستانه تازه نیستند و باید به‌صورت asset-level بررسی شوند، نه اینکه کل منبع سالم فرض شود.
- `market_toman_price_history`: تعداد ۵,۲۶۱ ردیف؛ آخرین `recorded_at=2026-12-04 22:30:03.887+00`. اختلاف ده‌دقیقه‌ای با قیمت جاری نیازمند تطبیق cadence/سیاست نمونه‌برداری تاریخچه است؛ صرفاً با شمارش، خرابی یا کامل بودن تاریخچه اثبات نمی‌شود.

### شکاف اولویت‌دار جدید در قرارداد پاسخ Edge Function
- در کد مستقر نسخه ۴، خطاهای RPC تاریخچه در بلوک `catch` به `history_warning` تبدیل می‌شوند، اما پاسخ نهایی همچنان `success: true` برمی‌گرداند و قیمت جاری را موفق اعلام می‌کند.
- این رفتار ممکن است برای مصرف‌کننده‌ای که فقط فیلد `success` را بررسی می‌کند، وضعیت partial-success را به‌اشتباه موفقیت کامل جلوه دهد. در عین حال، تغییر ساده به HTTP 5xx نیز می‌تواند با cache کوتاه ۴۵ ثانیه‌ای باعث retryای شود که تاریخچه را دوباره امتحان نمی‌کند.
- اقدام فوری امن، تغییر Production نبود؛ گام بعد باید قرارداد پاسخ را صریح کند (مثلاً `prices_saved`, `history_saved`, `history_complete` و وضعیت partial مستقل) و رفتار retry/cache را با تست‌های واحد و fixture شبیه‌سازی کند. هر تغییر باید با مصرف‌کنندگان فعلی پاسخ سازگار باشد.

### اختلاف source و حفاظت انتشار
- فایل main هنوز با سه Provider قدیمی‌تر در شاخه اصلی قرار دارد، در حالی که Production نسخه ۴ چهار Provider مصوب و lease را اجرا می‌کند. استقرار مجدد فایل فعلی main خطر عقب‌گرد دارد؛ تا هم‌ترازی کامل source و فایل‌های وابسته، deploy ممنوع بماند.
- Security/Health critical issues در پاسخ Issues برابر صفر بود؛ این به معنی رفع هشدارهای warning قبلی یا ممیزی کامل همه SECURITY DEFINERها نیست.

### اقدام، تست و محدودیت
- اقدام این نوبت: تطبیق مجدد HEAD/CI، فایل main، تابع مستقر، Migration ledger، Cron و run history، شمارش/تازگی هر Provider و زمان آخرین تاریخچه.
- تست CI واقعی: Run `47318318310` روی SHA مبنا موفق؛ هیچ تست جدیدی روی کامیت مستنداتی این نوبت ادعا نمی‌شود.
- همه Queryهای Supabase فقط SELECT/فهرست‌خوانی بودند. هیچ RPC نوشتنی، Edge Function، Worker مالی یا چرخه سفارش روی کاربران واقعی اجرا نشد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد؛ هیچ Migration، DDL، Cron، Secret، Grant، Policy، Deploy، Merge یا Release انجام نشد.

### گام بعدی دقیق
1. قرارداد پاسخ `refresh-toman-market-prices` و مصرف‌کنندگان آن را در GitHub جست‌وجو کن؛ برای خطای RPC تاریخچه، partial-success را صریح و قابل‌تشخیص کن بدون آنکه retry بی‌اثر ناشی از cache ایجاد شود.
2. برای ۷ ردیف Wallex خارج از پنجره ۱۰ دقیقه، نماد و timestamp را فقط‌خواندنی استخراج و علت را با منطق merge/عدم حضور در فید تطبیق بده.
3. cadence ثبت تاریخچه (۱۰ دقیقه) را با نیاز نمودارها و مصرف‌کنندگان مقایسه و پوشش asset/source را جداگانه اندازه‌گیری کن.
4. Candidate main را با فایل‌ها و وابستگی‌های نسخه ۴ Production هم‌تراز و fixtureهای چهار Provider را در CI اجرا کن؛ تا آن زمان هیچ deploy انجام نشود.


## اجرای مستقل روزانه — بازبینی قرارداد partial-success و وضعیت واقعی — ۵ دسامبر ۲۰۲۶، ۱۴:۲۵ تهران

### مبنای تازه
- آخرین commit مشاهده‌شده در main: `7f8935901d7944f3818c471aefc626401d1e2d66` با پیام `docs(qa): audit live Toman refresh and history partial success` (ثبت 2026-12-04T22:43:02Z).
- متن همین commit نشان می‌دهد ممیزی قبلی، partial-success تاریخچه را به‌عنوان ریسک ثبت کرده است؛ این اجرا سورس زنده را مجدداً خواند و رفتار را تأیید کرد.
- وضعیت فعلی فایل IMPLEMENTATION_STATUS پیش از این اجرا هنوز تاریخ 2026-12-02 را در سربرگ داشت؛ تاریخچه ممیزی‌های بعدی در انتهای فایل افزوده شده بود.

### وضعیت Supabase فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`.
- Migration ledger اکنون ۵۵ نسخه نشان می‌دهد؛ آخرین نسخه `20261204085510 add_vault_backed_toman_refresh_scheduler`.
- Edge Function `refresh-toman-market-prices` فعال، نسخه ۴، SHA-256: `736004b2f894d7a3599dfeb79dbf7bf2e61f789e768bda689c2abb3afcbe1579`.

### بازبینی قرارداد پاسخ — یافته تأییدشده
- در مسیر موفق upsert قیمت جاری، خطای RPC تاریخچه در `historyWarning` گرفته می‌شود؛ سپس پاسخ HTTP 200 با `success: true` و `history_saved: 0` برمی‌گردد و در صورت خطا `history_warning` نیز اضافه می‌شود.
- مسیر cache کوتاه نیز `success: true` و `history_saved: 0` می‌دهد، اما هیچ تلاش تازه‌ای برای ثبت تاریخچه انجام نمی‌دهد؛ مصرف‌کننده نباید این مقدار را به‌عنوان شکست جدید تاریخچه تفسیر کند.
- نتیجه: مصرف‌کننده‌ای که صرفاً `success` را بررسی کند، نمی‌تواند «قیمت جاری ذخیره شد، تاریخچه شکست خورد» را از موفقیت کامل تشخیص دهد. تغییر فوری به 5xx بدون طراحی cache/retry نیز مناسب نیست.
- پیشنهاد امن برای تغییر بعدی: افزودن فیلدهای سازگار مانند `prices_saved`, `history_status` با مقادیر `saved|failed|skipped_cached` و `history_complete`؛ سپس تست قرارداد برای پاسخ موفق، شکست تاریخچه، cache hit و شکست upsert. قبل از تغییر کد باید همه مصرف‌کنندگان response در صفحات/اسکریپت‌ها شناسایی شوند.

### دامنه اقدام و محدودیت
- این نوبت سورس زنده و Migration ledger را فقط خواند؛ هیچ Edge Function، RPC نوشتنی، Cron، Migration، Secret، Grant، Policy یا داده مالی Production اجرا/تغییر نشد.
- آزمون چرخه Stop-Limit روی Production انجام نشد؛ پروژه ایزوله مجزا در دسترس/تأییدشده نیست.
- UI و صفحات فرانت‌اند در این نوبت تغییر نکردند؛ تمرکز این اقدام محدود به قرارداد پاسخ فید و ثبت یافته قابل‌اقدام بود.

### گام اجرایی بعد
1. جست‌وجوی همه مصرف‌کنندگان `refresh-toman-market-prices` و مستندسازی فرض‌هایشان درباره `success`, `cached`, `history_saved`.
2. افزودن تست‌های واحد قرارداد پاسخ برای چهار حالت بالا و سازگاری با cache.
3. اعمال اصلاح فقط در branch آزمایشی/CI و پس از موفقیت تست، آماده‌سازی PR؛ هیچ Deploy روی Production بدون تأیید صریح انجام نشود.


## ممیزی شبانه مستقل — پوشش قیمت جاری در برابر تاریخچه — ۶ دسامبر ۲۰۲۶، ۰۲:۳۹ تهران

### مبنای تازه و جلوگیری از دوباره‌کاری
- HEAD مشاهده‌شده در main: `d4090afbbf7bf7893ef466f564a5b40f446ff791`؛ آخرین commit قبلی صریحاً partial-success تاریخچه را ثبت کرده بود، بنابراین همان یافته تکرار یا به‌عنوان اصلاح‌شده تلقی نشد.
- `IMPLEMENTATION_STATUS.md` پیش از این ثبت با blob SHA `4de0b2719314b10eceb9387e94abe84d4c119bb3` دریافت شد.
- Push workflow روی HEAD فعلی: Run `47511891083`، شماره `3861`، completed/success.
- فایل `supabase/functions/refresh-toman-market-prices/index.ts` در main هنوز مسیر قدیمی Nobitex/Wallex/Bitpin را دارد؛ فایل `persistence.mjs` نیز فقط helperهای upsert/dedupe/provider summary را دارد. فایل `approved-providers.mjs` در مسیر حدسی main پیدا نشد (404). این یعنی سورس main هنوز Candidate قابل‌استقرار معادل نسخه Production نیست.

### وضعیت زنده Supabase — فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`.
- Migration ledger اکنون ۵۷ نسخه دارد؛ آخرین نسخه `20261204085510 add_vault_backed_toman_refresh_scheduler`.
- Edge Function `refresh-toman-market-prices`: ACTIVE، نسخه ۴، SHA-256 `736004b2f894d7a3599dfeb79dbf7bf2e61f789e768bda689c2abb3afcbe1579`.
- Cron `digiarz-toman-provider-refresh` فعال، هر پنج دقیقه؛ شش اجرای اخیر در ۲۲:۴۵ تا ۲۳:۱۰ UTC همگی `succeeded`.
- کد مستقر از چهار Provider مصوب استفاده می‌کند، scheduler token را با RPC اعتبارسنجی می‌کند و lease را در finally به‌صورت token-guarded آزاد می‌کند.
- Query تجمیعی: ۱,۶۳۷ قیمت جاری، ۱,۶۳۲ تازه در ۱۰ دقیقه؛ ۱۱,۸۰۰ ردیف تاریخچه. بیشترین زمان قیمت جاری و تاریخچه در Query اولیه هر دو `2026-12-05 23:05:03.255+00` بودند.

### شکاف تازه: پوشش زمانی تاریخچه با قیمت جاری هم‌گام نیست
- تفکیک فعلی قیمت جاری: Bit24=172/172 تازه؛ Kifpool=1,073/1,073؛ Nobitex=226/226؛ Wallex=166 کل و 160 تازه، ۶ stale بیش از ۱۰ دقیقه.
- تفکیک تاریخچه: Bit24=1,204، Kifpool=7,511، Nobitex=1,803، Wallex=1,282 ردیف.
- بیشترین `recorded_at` برای Bit24، Kifpool و Nobitex برابر `2026-12-05 21:15:03.482+00` بود؛ در حالی که قیمت جاری این منابع تا `23:10:05.903+00` تازه شده بود. Wallex تاریخچه جدیدتر تا `23:05:03.255+00` داشت.
- بنابراین Cron موفق و قیمت‌های جاری تازه، به‌تنهایی ثبت منظم تاریخچه برای هر چهار Provider را اثبات نمی‌کنند. علت می‌تواند سیاست dedupe/cadence تابع تاریخچه یا رفتار پاسخ جزئی باشد؛ بدون خواندن تعریف RPC و توزیع زمانی رکوردها علت قطعی اعلام نمی‌شود.
- خطای Query لاگ اولیه: ستون `metadata` در نمای `logs` وجود ندارد؛ هیچ تغییری رخ نداد. بررسی لاگ با ستون‌های صحیح در این اجرا تکمیل نشد.

### اقدام و محدودیت
- این نوبت Queryهای Supabase فقط‌خواندنی و خواندن سورس/CI بود؛ هیچ Edge Function، RPC نوشتنی، Worker، Migration، Cron، Secret، Grant، Policy یا داده مالی اجرا/تغییر نشد.
- هیچ تست جدیدی اجرا نشد؛ فقط Push workflow موفق موجود روی HEAD ثبت شد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد.

### گام بعدی دقیق
1. تعریف واقعی `record_toman_market_price_history` و قیود/dedupe آن را فقط‌خواندنی استخراج کن؛ رفتار cadence را با نیاز نمودار و سیاست retention تطبیق بده.
2. برای هر exchange، تعداد تاریخچه در بازه‌های ۵/۱۵/۶۰ دقیقه و زمان آخرین رکورد هر asset را محاسبه کن؛ اختلاف سطح provider و asset را جدا کن.
3. شش ردیف Wallex stale را با symbol و `fetched_at` بررسی کن و مشخص کن بازار حذف/غیرفعال شده یا parser/feed آن را جا انداخته است.
4. سورس main را با چهار Provider، decimal-safe parsing، scheduler authorization و lease نسخه ۴ هم‌تراز کن؛ ابتدا در branch/CI و با fixtureها. تا هم‌ترازی و تست کامل، deploy انجام نشود.
5. قرارداد partial-success قبلاً ثبت‌شده را همراه cache-hit و retry در تست قرارداد پوشش بده؛ هیچ تغییر Production بدون تأیید صریح مالک انجام نشود.

## ممیزی شبانه مستقل — Drift فید تومانی و تاریخچه — ۷ دسامبر ۲۰۲۶، ۰۲:۲۳ تهران

### مبنای تازه
- آخرین commit مشاهده‌شده در main: bb1ffaf8160b573a29f69b5d9a05b142ccaa84f1. فایل وضعیت پیش از این یادداشت با blob SHA 0219a055ad0dd5ad70788c696b445c92aaa42e36 دریافت شد.
- Push workflow روی همین HEAD: Run 47580987966، completed/success. این نتیجه مربوط به HEAD قبلی است؛ برای تغییر مستنداتی جدید ادعای اجرای CI نمی‌شود.
- فایل وضعیت قبلی هنوز snapshot ممیزی ۶ دسامبر را داشت؛ این یادداشت اختلاف تازه را جداگانه ثبت می‌کند.

### وضعیت زنده Supabase — فقط‌خواندنی
- Migration ledger اکنون ۶۱ نسخه دارد؛ آخرین‌ها: 20261206134632 wallex_quote_only_trade_status و 20261206171426 wallex_quote_only_trade_status_corrective.
- Edge Function refresh-toman-market-prices: ACTIVE، نسخه ۱۳، SHA-256: 76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2.
- Cron digiarz-toman-provider-refresh فعال با زمان‌بندی */5 * * * *. هشت اجرای اخیر تا 2026-12-06 22:50 UTC همگی succeeded بودند؛ پیام هر اجرا 1 row است و موفقیت Providerها یا تاریخچه را ثابت نمی‌کند.

### شکاف بحرانی: کد مستقر با منابع مصوب و Migrationهای اخیر هم‌خوان نیست
- سورس واقعی Function نسخه ۱۳ فقط fetchNobitex، fetchWallex و fetchBitpin را فراخوانی می‌کند؛ هیچ fetchBit24 یا fetchKifpool ندارد.
- همان سورس توابع try_acquire_toman_market_refresh_lease و release_toman_market_refresh_lease و بلوک finally را نیز ندارد، با وجود اینکه Migration مربوط به Lease در ledger ثبت است.
- پاسخ می‌تواند history_warning را همراه success=true برگرداند و history_complete ندارد؛ خطر partial-success قبلی همچنان حل نشده است.
- دو مسیر محتمل برای فایل Migrationهای جدید Wallex در main با GitHub Contents API پاسخ 404 دادند؛ فقط نبودن آن مسیرهای دقیق اثبات شده است.

### تازگی داده‌ها — زمان مشاهده حدود ۲۲:۵۳ UTC، ۶ دسامبر
| منبع | قیمت جاری | تازه در ۱۰ دقیقه | آخرین قیمت |
|---|---:|---:|---|
| Bit24 | ۱۷۲ | ۰ | ۱۳:۴۵:۰۳ UTC |
| Kifpool | ۱٬۰۷۳ | ۰ | ۱۳:۴۵:۰۳ UTC |
| Nobitex | ۲۲۶ | ۲۲۶ | ۲۲:۵۰:۰۲ UTC |
| Wallex | ۱۶۶ | ۱۴۹ | ۲۲:۵۰:۰۲ UTC |
| Bitpin | ۵۹۷ | ۵۹۷ | ۲۲:۵۰:۰۲ UTC |

- تاریخچه: Bit24=۱٬۵۴۸ ردیف (آخرین ۰۹:۱۵:۰۳ UTC)، Kifpool=۹٬۶۵۷ (آخرین ۰۹:۱۵:۰۳)، Nobitex=۲٬۷۰۷ (آخرین ۲۱:۲۵:۰۲)، Wallex=۱٬۸۸۷ (آخرین ۲۲:۴۰:۰۳)، Bitpin=۱٬۱۹۴ (آخرین ۲۰:۳۵:۰۴).
- اجرای موفق Cron پنج‌دقیقه‌ای با به‌روزرسانی Bit24/Kifpool همراه نبوده؛ در این snapshot هر دو حدود ۹ ساعت stale هستند. Bitpin نیز با وجود نبودن در فهرست چهار منبع مصوب، ۵۹۷ ردیف قیمت جاری دارد.

### منطق RPC تاریخچه
- تعریف زنده record_toman_market_price_history(jsonb,timestamptz) خوانده شد. تابع برای هر جفت exchange/asset قفل advisory تراکنشی می‌گیرد، ورودی را validate و dedupe می‌کند و اگر برای همان جفت در ۶ ساعت گذشته رکوردی باشد، رکورد تازه درج نمی‌کند.
- بنابراین فاصله چندساعته تاریخچه برای هر دارایی لزوماً شکست RPC نیست؛ سیاست فعلی عملاً یک نمونه در هر ۶ ساعت برای هر جفت است. این cadence باید با نیاز نمودارهای DigiArz تطبیق داده شود؛ فعلاً تغییر Production انجام نشود.

### خطاهای مشاهده و محدودیت
- دو Query اولیه به‌خاطر فرض نادرست نام جدول/ستون رد شدند: market_price_history وجود نداشت و ستون منبع exchange است، نه exchange_name. سپس schema از information_schema خوانده و Queryهای صحیح اجرا شدند؛ هیچ داده‌ای تغییر نکرد.
- دو مسیر Migration در main با 404 برگشتند؛ تطبیق نام واقعی فایل‌ها باز است.
- هیچ تست جدیدی اجرا نشد؛ فقط Push workflow موفق روی HEAD قبلی مشاهده شد.

### اقدام و گام بعدی دقیق
- این نوبت فقط مستندات را به‌روزرسانی می‌کند؛ هیچ Edge Function، RPC نوشتنی، Worker، Migration، Cron، Secret، Grant، Policy یا داده مالی Production اجرا/تغییر نشد.
1. نسخه ۱۳ Function را با سورس main و Migration ledger تطبیق بده؛ Providerهای مصوب Bit24/Kifpool باید در مسیر اجرا باشند و Bitpin بدون تصمیم محصولی نباید جایگزین آن‌ها شود.
2. سازوکار Lease را در سورس قابل‌ردیابی کن؛ مالکیت token، آزادسازی در همه مسیرهای خروج و timeout را در تست واحد/ایزوله پوشش بده.
3. قرارداد پاسخ را برای upsert موفق/شکست، RPC تاریخچه موفق/شکست، cache hit و quote-only Wallex تست کن؛ success نباید بدون وضعیت روشن تاریخچه به‌معنای موفقیت کامل برداشت شود.
4. cadence شش‌ساعته RPC را با نیاز نمودار/retention و محدودیت حجم تطبیق بده؛ تا تصمیم مستند و تست ایزوله، سیاست Production را تغییر نده.
5. Bit24/Kifpool stale و Bitpin خارج از فهرست مصوب را در مانیتورینگ به‌عنوان هشدار تازگی/منبع آشکار کن.
6. تا هم‌ترازی سورس، Migrationها، Providerها و آزمون‌ها، هیچ Deploy یا تغییر Production انجام نشود.

## ممیزی شبانه مستقل — تأیید دوباره شکاف Provider و تازگی داده — ۸ دسامبر ۲۰۲۶، ۰۲:۱۹ تهران

### مبنای تازه و جلوگیری از دوباره‌کاری
- Branch `main` در ابتدای این نوبت همچنان روی `338ff8f808bce3693ac746ade76b0887d38f4b42` بود؛ آخرین دو commit همان `338ff8f` و `bb1ffaf` هستند و هر دو مستنداتی‌اند.
- `IMPLEMENTATION_STATUS.md` پیش از تغییر با blob SHA `820312535c456fa6ee2a78312e2fdcdb17d55017` دریافت شد.
- فایل main مربوط به Edge Function با blob SHA `3bc012c1eb59df11a17267d589ddc126a3b5f961` و `persistence.mjs` با SHA `7b47b99119aadbf08b58100c9f066a81a2c6ebe3` خوانده شد.
- CI کامیت `338ff8f` اکنون تکمیل شده است: Run `47713028246`، workflow «Exact decimal tests»، نتیجه `completed/success`. این موفقیت فقط همان workflow را ثابت می‌کند، نه تست Providerها یا Supabase ایزوله.

### وضعیت زنده Supabase — فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`.
- Migration ledger: ۶۱ نسخه؛ دو آخرین migration همان `20261206134632 wallex_quote_only_trade_status` و `20261206171426 wallex_quote_only_trade_status_corrective`.
- Edge Function `refresh-toman-market-prices`: ACTIVE، نسخه ۱۳، SHA-256 `76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2`.
- Cron `digiarz-toman-provider-refresh`: فعال با زمان‌بندی `*/5 * * * *`.

### شکاف بحرانی تأییدشده مجدداً
- خواندن کامل سورس Production نسخه ۱۳ تأیید کرد که `fetchNobitex`، `fetchWallex` و `fetchBitpin` در `Promise.allSettled` اجرا می‌شوند؛ `fetchBit24` و `fetchKifpool` اصلاً در این نسخه وجود ندارند.
- سورس Production نیز در همین نسخه helperهای scheduler token را import می‌کند، اما در مسیر اصلی refresh، lease acquire/release فراخوانی نمی‌شود و بلوک `finally` وجود ندارد. این شکاف نسبت به Migrationهای Lease همچنان پابرجاست.
- در main نیز فایل فعلی فقط Nobitex/Wallex/Bitpin را پیاده‌سازی می‌کند؛ در نتیجه main و Production از نظر پوشش Provider هنوز با مجموعه چهارمنبع مصوب هم‌راستا نیستند.
- پاسخ cache-hit در نسخه Production با `success:true` و `history_saved:0` برمی‌گردد؛ پاسخ مسیر عادی نیز در صورت خطای RPC تاریخچه، `success:true` را همراه `history_warning` می‌دهد. قرارداد partial-success هنوز مبهم است.

### تازگی قیمت جاری — Query خواندنی در ۸ دسامبر ۲۰۲۶، ۰۲:۱۹ تهران
| منبع | کل ردیف | تازه در ۱۰ دقیقه | آخرین fetched_at (UTC) |
|---|---:|---:|---|
| bit24 | ۱۷۲ | ۰ | 2026-12-06 13:45:03 |
| kifpool | ۱٬۰۷۳ | ۰ | 2026-12-06 13:45:03 |
| nobitex | ۲۲۹ | ۲۲۹ | 2026-12-07 22:50:03 |
| wallex | ۱۶۶ | ۱۴۹ | 2026-12-07 22:50:03 |
| bitpin | ۵۹۷ | ۵۹۷ | 2026-12-07 22:50:03 |

- در زمان Query، Bit24 و Kifpool همچنان بیش از یک روز stale بودند؛ Wallex نیز ۱۷ ردیف خارج از پنجره ۱۰ دقیقه داشت.
- این مشاهده با سورس مستقر سه‌Providerی سازگار است: ردیف‌های Bit24/Kifpool از refresh جاری به‌روزرسانی نمی‌شوند. علت دقیق باقی‌ماندن ۱۷ ردیف Wallex هنوز asset-level بررسی نشده است.
- Cron فعال و CI موفق، سلامت داده بازار را ثابت نمی‌کنند؛ در این snapshot بخش عمده بازار مصوب قیمت تازه ندارد.

### تاریخچه و سیاست ثبت
- تعریف RPC `public.record_toman_market_price_history(jsonb,timestamptz)` فقط‌خواندنی خوانده شد. تابع برای هر جفت exchange/asset قفل advisory تراکنشی می‌گیرد و اگر همان جفت در شش ساعت گذشته تاریخچه داشته باشد، رکورد جدید درج نمی‌کند.
- بنابراین cadence تاریخچه عمداً حداکثر یک نمونه در شش ساعت برای هر جفت است؛ باید نیاز نمودارها و retention محصولی با این سیاست تطبیق داده شود. هیچ تغییری در Production انجام نشد.

### اقدام و محدودیت این نوبت
- فقط خواندن GitHub، وضعیت CI، Migration ledger، Edge Function، تعریف RPC، شمارش تازگی قیمت و وضعیت Cron انجام شد.
- هیچ فایل اجرایی، Edge Function، RPC نوشتنی، Worker، Migration، Cron، Secret، Grant، Policy یا داده Production تغییر نکرد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد. تست مالی یا Worker روی کاربران واقعی اجرا نشد.
- به‌دلیل شکاف شدید بین سورس مستقر و نیازمندی Providerها، اصلاح کوچک و امن روی main در این نوبت قابل‌اعتماد نبود؛ تغییر کد بدون fixture و آزمون قرارداد می‌تواند پوشش یا پاسخ API را بدتر کند.

### گام اجرایی دقیق بعدی
1. در شاخه آزمایشی، چهار Provider مصوب Nobitex/Wallex/Bit24/Kifpool را با parserهای decimal-safe و fixtureهای ذخیره‌شده اضافه/تطبیق بده؛ Bitpin را بدون تصمیم محصولی از فهرست مصوب جایگزین نکن.
2. قبل از هر ادغام، آزمون‌های واحد برای parser هر Provider، داده ناقص، timeout، پاسخ خالی، تکرار symbol و عدم prune هنگام snapshot ناقص اجرا شود.
3. مسیر scheduler باید lease را پیش از fetch با token مالکیت بگیرد و در همه خروج‌ها token-guarded آزاد کند؛ آزمون رقابت دو درخواست و release پس از خطا در محیط ایزوله لازم است.
4. قرارداد پاسخ را برای cache-hit، upsert موفق، شکست تاریخچه، quote-only Wallex و شکست Providerها صریح کن؛ `success` به‌تنهایی نباید موفقیت کامل تاریخچه را القا کند.
5. ۱۷ ردیف Wallex stale را با symbol و زمان آخرین quote/trade بررسی کن؛ quote-only نباید به‌عنوان last-trade تازه معرفی شود.
6. پس از موفقیت CI و تست‌های ایزوله، PR آماده بررسی شود. تا تأیید صریح کاربر هیچ Deploy، Migration، تغییر Cron یا تغییر Production انجام نشود.


## ممیزی شبانه مستقل — وضعیت زنده بازار و CI — ۹ دسامبر ۲۰۲۶، ۰۲:۳۶ تهران

### مبنای تازه GitHub و جلوگیری از دوباره‌کاری
- شاخه `main` در ابتدای این نوبت روی `417d0aa65820d210fc106af7ddbc6f9896568927` بود؛ سه commit اخیر `417d0aa`، `338ff8f` و `bb1ffaf` هستند و هر سه صرفاً مستنداتی‌اند. کار قبلی تکرار نشد.
- `IMPLEMENTATION_STATUS.md` پیش از تغییر با blob SHA `b946e709a69dbc87ee3ed1583370ad60c05098c8` دریافت شد.
- اجرای Push workflow برای HEAD فعلی: Run `47938295379`، شماره `4291`، workflow «Exact decimal tests»، وضعیت `completed/success`. این نتیجه فقط همان workflow را پوشش می‌دهد و تست Providerها یا چرخه کامل Supabase نیست.
- شاخه main در GitHub محافظت‌شده نیست؛ `protected=false` و required status checks خاموش‌اند. این یک ریسک حاکمیتی است، نه مجوزی برای تغییر تنظیمات شاخه.

### وضعیت زنده Supabase — فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`.
- Migration ledger همان ۶۱ نسخه گزارش‌شده در آخرین snapshot است؛ دو نسخه انتهایی `20261206134632 wallex_quote_only_trade_status` و `20261206171426 wallex_quote_only_trade_status_corrective`.
- Edge Function `refresh-toman-market-prices`: فعال، نسخه ۱۳، SHA-256 `76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2`.
- چهار Cron مرتبط فعال‌اند: `digiarz-market-price-refresh` هر دقیقه، `digiarz-market-price-overflow` از دقیقه ۵ و هر ۱۰ دقیقه، `refresh-crypto-assets-toman` از دقیقه ۷ و هر ۱۰ دقیقه، و `digiarz-toman-provider-refresh` هر ۵ دقیقه. این وضعیت از `cron.job` خوانده شد؛ صرف active بودن، موفقیت پردازش داده را ثابت نمی‌کند.

### تازگی قیمت جاری — Query فقط‌خواندنی، حدود ۲۳:۰۶ UTC در ۸ دسامبر
| منبع | تعداد ردیف | تازه در ۱۰ دقیقه | آخرین fetched_at (UTC) |
|---|---:|---:|---|
| bit24 | ۱۷۲ | ۰ | 2026-12-06 13:45:03 |
| kifpool | ۱٬۰۷۳ | ۰ | 2026-12-06 13:45:03 |
| nobitex | ۲۲۹ | ۲۲۹ | 2026-12-08 23:05:01 |
| wallex | ۱۶۷ | ۱۵۲ | 2026-12-08 23:05:01 |
| bitpin | ۵۹۷ | ۵۹۷ | 2026-12-08 23:05:01 |

- Bit24 و Kifpool همچنان بیش از ۳۳ ساعت از آخرین دریافتشان گذشته بود؛ این شکاف پابرجاست.
- Wallex نسبت به snapshot قبلی یک ردیف بیشتر دارد، اما ۱۵ ردیف از ۱۶۷ ردیف در پنجره ۱۰ دقیقه تازه نبودند. علت باید در سطح asset و تفکیک quote/trade بررسی شود.
- Bitpin همچنان ۵۹۷ ردیف تازه دارد، درحالی‌که فهرست مصوب اصلی چهار منبع Nobitex/Wallex/Bit24/Kifpool است. این وضعیت جایگزینی تأییدشده محسوب نمی‌شود.

### تاریخچه قیمت — فقط‌خواندنی
| منبع | تعداد تاریخچه | آخرین ثبت (UTC) |
|---|---:|---|
| bit24 | ۱٬۵۴۸ | 2026-12-06 09:15:03 |
| kifpool | ۹٬۶۵۷ | 2026-12-06 09:15:03 |
| nobitex | ۴٬۵۳۳ | 2026-12-08 21:55:02 |
| wallex | ۳٬۰۸۸ | 2026-12-08 23:00:02 |
| bitpin | ۵٬۹۷۰ | 2026-12-08 20:55:02 |

- تاریخچه Bit24/Kifpool نیز قدیمی است و با وضعیت قیمت جاری آن‌ها سازگار است.
- اختلاف زمان آخرین ثبت تاریخچه با آخرین quote به‌تنهایی خطای RPC را ثابت نمی‌کند؛ سیاست شش‌ساعته deduplication قبلاً از تعریف تابع خوانده شده و cadence باید با نیاز نمودارها تطبیق داده شود.

### یافته‌های مهم و محدودیت
- تأیید مجدد نسخه ۱۳ Function و SHA انجام شد؛ سورس مستقر خوانده‌شده هنوز سه fetcher از جمله Bitpin را نشان می‌دهد و fetcherهای Bit24/Kifpool در مسیر Function نیستند. Helperهای auth scheduler وارد شده‌اند، اما مسیر اجرای واقعی همچنان باید از نظر lease acquire/release و token ownership با Migration تطبیق داده شود.
- Query نخست برای آمار قیمت و تاریخچه به‌دلیل استفاده از نام ستون اشتباه `source` رد شد؛ schema واقعی از `information_schema.columns` خوانده شد و Queryهای اصلاح‌شده با ستون `exchange` اجرا شدند. هیچ داده‌ای تغییر نکرد.
- نام Cronهای واقعی از `cron.job` استخراج شد؛ عنوان قبلی تنها یک Cron پنج‌دقیقه‌ای را پوشش می‌داد و نمای کامل زمان‌بندی‌ها نبود.

### اقدام این نوبت
- فقط همین فایل مستنداتی به‌روزرسانی می‌شود؛ هیچ کد اجرایی، Function، RPC نوشتنی، Worker، Migration، Cron، Secret، Grant، Policy یا داده Production تغییر نمی‌کند.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد یا تغییر داده نشد؛ Worker/RPC مالی روی کاربران واقعی اجرا نشد.
- اصلاح کد Provider در این نوبت انجام نشد، چون سورس مستقر و main همچنان از نظر Providerها با نیازمندی مصوب ناسازگارند و بدون fixtureهای واقعی و تست‌های مستقل parser، partial response و عدم حذف snapshot ناقص، تغییر کوچکِ قابل اتکایی وجود ندارد.

### گام اجرایی دقیق بعدی
1. سورس فعلی main و فایل‌های جانبی Provider را از HEAD تازه دریافت و با نسخه ۱۳ مستقر مقایسه کن؛ پیش از هر تغییر، SHAها را دوباره ثبت کن.
2. در شاخه آزمایشی، fixtureهای بدون اطلاعات محرمانه برای Nobitex/Wallex/Bit24/Kifpool بساز و parserهای decimal-safe، پاسخ ناقص، timeout، پاسخ خالی و symbol تکراری را تست کن.
3. Bit24/Kifpool باید به‌عنوان منابع مصوب بازیابی شوند؛ Bitpin بدون تصمیم محصولی نباید جایگزین آن‌ها شود.
4. Lease باید با token مالکیت، آزادسازی در تمام مسیرهای خروج و آزمون رقابت دو درخواست در محیط ایزوله بررسی شود.
5. ۱۵ ردیف Wallex خارج از پنجره تازگی را با asset_symbol، trade_status، last_trade_at و quote_fetched_at دسته‌بندی کن؛ quote-only را به‌عنوان معامله تازه معرفی نکن.
6. قرارداد پاسخ cache-hit، upsert، history failure و provider partial failure را صریح کن و CI اختصاصی Providerها را قبل از PR اجرا کن.
7. تا تأیید صریح کاربر، هیچ Deploy، Migration، تغییر Cron/Secret/Grant/Policy یا انتشار انجام نشود.


## ممیزی شبانه مستقل — راستی‌آزمایی دوباره بازار و شاخه‌ها — ۱۰ دسامبر ۲۰۲۶، ۰۲:۰۶ تهران

### GitHub تازه و کارهای پس از نوبت قبل
- HEAD شاخه main هنگام شروع: `87bcd3d7312cdfbb4183c5d4efbd530673fbda2c`؛ parent آن `417d0aa65820d210fc106af7ddbc6f9896568927` است. از نوبت مستند قبلی تا این اجرا commit جدیدی روی main دیده نشد؛ بنابراین کارهای قبلی دوباره انجام نشد.
- اجرای workflow مربوط به همین HEAD از endpoint اجراهای commit: Run `48183558348`، شماره `4440`، Exact decimal tests، نتیجه `completed/success`. این نتیجه تست اعشاری همان commit است و آزمون Provider یا چرخه کامل بازار محسوب نمی‌شود.
- فعالیت جدیدی در شاخه آزمایشی جداگانه دیده شد: `port/canonical-pair-minimal-2026-12-09`، commit `eed2763849cf083a15d9e36263445e944289dbf5`، workflow «Canonical pair PostgreSQL 17 disposable rehearsal» با Run `48330950753` و نتیجه success. این commit روی main نیست و نباید به‌عنوان تغییر ادغام‌شده DigiArz تلقی شود.
- `IMPLEMENTATION_STATUS.md` پیش از این ثبت با blob SHA `a1f26fd8dc15411fce3d6e34bf77bb0473ba46fd` دریافت شد.
- main همچنان protected نیست و Required Status Checks خاموش‌اند؛ هیچ تنظیم شاخه‌ای تغییر نکرد.

### وضعیت زنده Supabase — فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`.
- Migration ledger همچنان ۶۱ migration دارد؛ آخرین نسخه `20261206171426 wallex_quote_only_trade_status_corrective`.
- Function `refresh-toman-market-prices`: ACTIVE، نسخه ۱۳، SHA-256 `76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2`.
- سورس نسخه ۱۳ خوانده شد: fetcherهای Nobitex، Wallex و Bitpin موجودند؛ fetcherهای Bit24 و Kifpool در فایل اصلی Function وجود ندارند. helperهای persistence، Wallex observation و scheduler auth وارد شده‌اند. صرف وجود helper احراز scheduler، اثبات acquire/release کامل Lease در مسیر اجرایی نیست.
- فهرست واقعی `cron.job` شامل ۱۸ job فعال است؛ از جمله `digiarz-toman-provider-refresh` هر ۵ دقیقه، jobهای بازار هر دقیقه/۱۰ دقیقه، jobهای asset discovery و workerهای Limit، Conditional و Stop-Limit. هیچ Cron اجرا یا تغییری در این ممیزی انجام نشد.
- ممیزی امنیتی با severity=critical نتیجه‌ای گزارش نکرد؛ این فقط نبود یافته critical در پاسخ این بررسی است، نه اثبات نبود هشدارهای warning. بررسی warning قبلی همچنان باید در برنامه امنیتی بماند.

### تازگی قیمت جاری — Query فقط‌خواندنی، آخرین داده حدود ۲۲:۳۵ UTC در ۹ دسامبر
| منبع | کل ردیف | تازه در ۱۰ دقیقه | آخرین fetched_at (UTC) |
|---|---:|---:|---|
| bit24 | ۱۷۲ | ۰ | 2026-12-06 13:45:03 |
| kifpool | ۱٬۰۷۳ | ۰ | 2026-12-06 13:45:03 |
| nobitex | ۲۲۹ | ۲۲۹ | 2026-12-09 22:35:02 |
| wallex | ۱۶۷ | ۱۴۸ | 2026-12-09 22:35:02 |
| bitpin | ۵۹۷ | ۵۹۷ | 2026-12-09 22:35:02 |

- Bit24 و Kifpool همچنان stale هستند؛ آخرین داده آن‌ها بیش از سه روز قبل از زمان اجرای این ممیزی ثبت شده است.
- Wallex دارای ۱۹ ردیف خارج از پنجره ۱۰ دقیقه است؛ نسبت به snapshot قبلی تعداد stale تغییر کرده و باید با `trade_status`، `last_trade_at` و `quote_fetched_at` تفکیک شود.
- Bitpin، Nobitex و بخشی از Wallex تازه‌اند، اما وجود Bitpin جایگزینی مصوب برای Bit24/Kifpool نیست.

### تاریخچه قیمت — فقط‌خواندنی
| منبع | رکورد تاریخچه | آخرین recorded_at (UTC) |
|---|---:|---|
| bit24 | ۱٬۵۴۸ | 2026-12-06 09:15:03 |
| kifpool | ۹٬۶۵۷ | 2026-12-06 09:15:03 |
| nobitex | ۵٬۴۴۹ | 2026-12-09 22:10:03 |
| wallex | ۳٬۶۹۶ | 2026-12-09 22:30:04 |
| bitpin | ۸٬۳۵۸ | 2026-12-09 21:00:05 |

### اصلاح روش Query
- نام ستون درست منبع در هر دو جدول `exchange` است، نه `source`. دو Query اولیه با خطای ستون ناموجود رد شدند؛ schema از `information_schema.columns` خوانده و Queryهای اصلاح‌شده فقط‌خواندنی اجرا شدند.
- ستون‌های زمانی واقعی قیمت جاری `fetched_at`، `quote_fetched_at` و `last_trade_at` هستند؛ تاریخچه از `recorded_at` استفاده می‌کند. هیچ داده‌ای به‌علت خطای Query تغییر نکرد.

### اقدام این نوبت و محدودیت
- فقط همین فایل مستنداتی به‌روزرسانی می‌شود. هیچ کد برنامه، Function، RPC، Migration، Cron، Secret، Grant، Policy یا داده Production تغییر نمی‌کند.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد یا تغییر نشد؛ worker مالی یا RPC نوشتنی روی کاربران واقعی اجرا نشد.
- اصلاح Provider در main در این نوبت ایمن و قابل‌اثبات نبود: نسخه مستقر و پوشش واقعی هنوز با چهار منبع مصوب ناسازگارند و اجرای کد جدید بدون fixture و تست partial-snapshot خطرناک است.

### گام اجرایی دقیق بعدی
1. تغییرات شاخه `port/canonical-pair-minimal-2026-12-09` را مستقل از مسئله Provider بررسی کن؛ موفقیت rehearsal آن شاخه را با پوشش بازار اشتباه نگیر.
2. در شاخه آزمایشی، parser/fixture مستقل چهار Provider مصوب Nobitex، Wallex، Bit24 و Kifpool را بساز؛ decimal-safe، duplicate symbol، پاسخ خالی/ناقص، timeout و جلوگیری از prune روی snapshot ناقص را تست کن.
3. Bit24 و Kifpool را در مسیر refresh بازیابی کن؛ Bitpin را بدون تصمیم محصولی جایگزین منبع مصوب نکن.
4. Lease را با token مالکیت در مسیر اصلی fetch، همه خروج‌ها و خطاها بررسی کن؛ رقابت دو درخواست و release پس از exception فقط در محیط ایزوله تست شود.
5. ۱۹ ردیف stale والکس را با سه timestamp و trade_status دسته‌بندی کن و quote-only را معامله تازه معرفی نکن.
6. پاسخ API را برای provider partial failure، history failure و cache hit تفکیک کن؛ CI اختصاصی Providerها را قبل از PR اجرا کن.
7. هیچ Deploy، Migration، تغییر Cron/Secret/Grant/Policy، merge یا انتشار Production بدون تأیید صریح کاربر انجام نشود.


## ممیزی شبانه مستقل — راستی‌آزمایی PR پیش‌پرواز Kifpool و تازگی بازار — ۱۱ دسامبر ۲۰۲۶، ۰۲:۴۹ تهران

### مبنای GitHub و عدم تکرار
- شاخه main دوباره از GitHub خوانده شد: HEAD همچنان `2f307d3b066e06ff5a149855fd7646666e35b8f3`؛ commit جدیدی روی main پس از ثبت قبلی مشاهده نشد. `IMPLEMENTATION_STATUS.md` پیش از این ثبت با blob SHA `b68c50d55adbcdc8589878c69d4073f34f27a79e` دریافت شد.
- آخرین Push workflow روی main: Exact decimal tests، Run `48422149724`، شماره `4469`، روی همین HEAD، نتیجه `completed/success`. این فقط پوشش تست اعشاری workflow را ثابت می‌کند.
- PR #82 در شاخه مستقل `feat/kifpool-venue-readonly-preflight-2026-12-06` به HEAD `6baf4017b2e275c91176bbc21477daf4cdabbe9a` رسیده و همچنان Draft/Open است؛ merge یا deploy نشده است. تغییرات جدید آن شامل preflight عمومی Gate.io/KuCoin، audit هویت/عمق، شبیه‌ساز آفلاین و تست‌های lifecycle رزرو است. این کارها نباید به‌عنوان قابلیت Production یا رفع stale بودن Kifpool قیمت تومانی تلقی شوند.
- پنج workflow روی HEAD فعلی PR #82 در ۱۰ دسامبر با نتیجه success ثبت شده‌اند: Offline venue execution simulator (Run `48639880698`)، Offline reservation ledger lifecycle (Run `48639880657`)، Offline Kifpool execution audit (Run `48639880732`)، Kifpool candidate identity audit (Run `48639881009`) و Exact decimal tests (Run `48639880697`). این‌ها CI شاخه PR هستند؛ هیچ‌کدام تست Production یا اجازه فعال‌سازی pair نیستند.
- PR #82 صراحتاً read-only/public-market preflight است: Gate.io/KuCoin order-book بررسی می‌شود؛ اتصال Supabase، نوشتن market_prices، فعال‌سازی pair، Cron، deploy و order-engine Production انجام نمی‌شود. نتیجه preflight تنها ورودی بررسی بعدی است، نه مجوز معامله.

### وضعیت زنده Supabase — فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox` در زمان بررسی `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`.
- Migration ledger شامل ۶۱ migration است؛ آخرین نسخه `20261206171426 wallex_quote_only_trade_status_corrective`.
- Edge Function `refresh-toman-market-prices` فعال، نسخه ۱۳، SHA-256 `76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2`.
- شمارش زنده `cron.job` در این نوبت ۱۵ job فعال از ۱۵ job ثبت‌شده نشان داد. این عدد با گزارش ۱۸ job در snapshot قبلی تفاوت دارد؛ علت تفاوت از همین شمارش aggregate مشخص نیست و باید در نوبت بعد فهرست نام/زمان‌بندی jobها با Query فقط‌خواندنی بررسی شود. هیچ job اجرا یا تغییر داده نشد.

### تازگی قیمت جاری — Query فقط‌خواندنی، آخرین مشاهده حدود ۲۳:۲۰ UTC در ۱۰ دسامبر
| منبع | کل ردیف | تازه در ۱۰ دقیقه | stale/missing | آخرین fetched_at (UTC) |
|---|---:|---:|---:|---|
| bit24 | ۱۷۲ | ۰ | ۱۷۲ | 2026-12-06 13:45:03 |
| kifpool | ۱٬۰۷۳ | ۰ | ۱٬۰۷۳ | 2026-12-06 13:45:03 |
| nobitex | ۲۲۹ | ۲۲۹ | ۰ | 2026-12-10 23:20:03 |
| wallex | ۱۶۷ | ۱۵۰ | ۱۷ | 2026-12-10 23:20:03 |
| bitpin | ۵۹۷ | ۵۹۷ | ۰ | 2026-12-10 23:20:03 |

- Bit24 و Kifpool همچنان هیچ ردیف تازه در پنجره ۱۰ دقیقه ندارند؛ تمام ۱٬۲۴۵ ردیف ترکیبی این دو منبع stale هستند.
- Wallex دارای ۱۷ ردیف خارج از پنجره ۱۰ دقیقه است. quote-only/last-trade semantics باید در سطح دارایی بررسی شود.
- Bitpin و Nobitex تازه‌اند؛ Bitpin جایگزین مصوب Bit24/Kifpool نیست.

### هشدارهای جاری Supabase (severity warning)
- دو تابع SECURITY DEFINER در schema عمومی برای نقش anon قابل اجرا گزارش شده‌اند: `public.get_admin_market_listings()` و `public.get_exchange_discovered_market_assets()`. این یافته نیازمند بررسی intent و ACL دقیق است؛ در این نوبت هیچ Grant/Revoke یا تغییر تابع انجام نشد.
- محافظت رمزهای عبور افشاشده در Auth غیرفعال گزارش شده است؛ تغییر تنظیمات Auth بدون بررسی/تأیید جداگانه انجام نشد.
- ۱۱ هشدار RLS init-plan درباره ارزیابی تکراری auth/current_setting گزارش شده‌اند؛ این‌ها عمدتاً ریسک کارایی‌اند و نباید با تغییر گروهی Policy بدون تست جایگزین شوند.
- پاسخ severity=warning استفاده شد؛ نبود یافته critical از این پاسخ استنتاج نمی‌شود.

### اقدام و محدودیت
- فقط همین فایل مستنداتی روی main به‌روزرسانی می‌شود. هیچ فایل اجرایی، Function، RPC، Migration، Cron، Secret، Grant، Policy، تنظیم Auth یا داده Production تغییر نمی‌کند.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد؛ worker/RPC مالی روی کاربران واقعی اجرا نشد.
- تغییر اجرایی فوری انتخاب نشد: PR #82 یک preflight venue و شبیه‌ساز آفلاین است، نه provider قیمت تومانی. تغییر provider بدون parser fixture و اثبات رفتار snapshot ناقص خطرناک است.

### گام اجرایی دقیق بعدی
1. اختلاف شمارش Cron را با فهرست کامل `cron.job` (نام، schedule، active) به‌صورت SELECT حل و در برابر migration/jobهای مورد انتظار تطبیق بده.
2. در PR #82 گزارش‌های artifact را بررسی کن: تعداد بازارهای فعال دقیق، freshness تکرارشده، depth، min/max order rule، fee و slippage؛ preflight را از tradability و مجوز pair activation جدا نگه دار.
3. در مسیر Toman چهار Provider مصوب Nobitex/Wallex/Bit24/Kifpool را مستقل از venue preflight Gate.io/KuCoin تست کن؛ Bit24/Kifpool stale همچنان blocker اصلی‌اند.
4. ۱۷ ردیف Wallex را با `trade_status`, `last_trade_at`, `quote_fetched_at` تفکیک کن؛ quote-only را معامله تازه نمایش نده.
5. دو تابع SECURITY DEFINER قابل اجرای anon را با تعریف، مالک و ACL دقیق بررسی کن؛ فقط پیشنهاد اصلاح بده و تا تأیید صریح هیچ مجوزی تغییر نکند. برای ۱۱ RLS هشدار، ابتدا plan/بار خواندن را در محیط آزمایشی بسنج.
6. PR #82 همچنان Draft بماند تا بررسی کامل artifactها و تطبیق order rules انجام شود؛ هیچ merge، pair activation، Deploy یا تغییر Production بدون تأیید صریح کاربر.


## ممیزی شبانه QA مستقل — ۱۲ دسامبر ۲۰۲۶، ۰۲:۵۹ تهران

### مبنای تازه GitHub
- آخرین main پیش از این ثبت: `39d5668d7048ce510c44ed324f6ab61f62763653` (commit مورخ ۱۰ دسامبر ۲۰۲۶، ۲۳:۲۱ UTC). جست‌وجوی commitهای جدیدتر روی مخزن، commit تازه‌تری روی main نشان نداد.
- `IMPLEMENTATION_STATUS.md` پیش از ثبت با blob SHA `b78afee35dfd2cb374c95af936038fc4ef888e2b` دوباره دریافت شد. محتوای فعلی فایل دارای تاریخ سربرگ ۲ دسامبر است؛ تاریخ سربرگ با گزارش‌های ممیزی انتهایی هماهنگ نیست و باید در به‌روزرسانی ساختاری بعدی یکپارچه شود، بدون حذف تاریخچه.
- Push workflow برای HEAD جاری: Exact decimal tests، Run `48671504434`، شماره `4518`، نتیجه completed/success. هر ۲۴ مرحله اصلی تست/رگرسیون از جمله تست هم‌زمانی writer تاریخچه Toman موفق‌اند. این CI روی PostgreSQL ایزوله است و صحت Providerهای قیمت زنده یا Production را اثبات نمی‌کند.
- Combined status endpoint برای این SHA فهرست status check جداگانه‌ای برنگرداند؛ نتیجه معتبر workflow بالا از endpoint اجراها و جزئیات job دریافت شد.

### Supabase — وضعیت زنده و فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`.
- Migration ledger: ۶۱ مورد؛ آخرین نسخه `20261206171426 wallex_quote_only_trade_status_corrective`.
- Edge Function `refresh-toman-market-prices`: فعال، نسخه ۱۳، SHA-256 `76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2`.
- فهرست واقعی `cron.job`: دقیقاً ۱۵ job فعال از ۱۵ مورد؛ شامل jobهای سفارش شرطی، Limit و Stop-Limit (هر دقیقه)، FX، همگام‌سازی دارایی‌ها، Bit24 و `digiarz-toman-provider-refresh` (هر ۵ دقیقه). اختلاف گزارش قبلیِ ۱۸ job با شمارش فعلی حل شد: عدد قابل اتکا در این snapshot برابر ۱۵ است. هیچ job اجرا یا تغییر داده نشد.

### تازگی قیمت — ستون‌های واقعی تأییدشده
- Query اولیه با فرض نادرست ستون `updated_at` خطا داد. `information_schema.columns` خوانده شد و ستون‌های واقعی timestamp عبارت‌اند از `fetched_at`، `last_trade_at` و `quote_fetched_at`. Query اصلاح‌شده فقط SELECT بود.
- آخرین snapshot حدود ۱۲ دسامبر ۲۰۲۶، ۰۲:۵۹ تهران (۲۳:۲۹ UTC روز ۱۱ دسامبر)؛ پنجره تازگی ۱۰ دقیقه:
| صرافی | کل | تازه بر اساس fetched_at | تازه بر اساس quote_fetched_at | آخرین fetched_at UTC |
|---|---:|---:|---:|---|
| bit24 | ۱۷۲ | ۰ | ۰ | 2026-12-06 13:45:03 |
| kifpool | ۱٬۰۷۳ | ۰ | ۰ | 2026-12-06 13:45:03 |
| nobitex | ۲۲۹ | ۲۲۹ | ۲۲۹ | 2026-12-11 23:30:05 |
| wallex | ۱۶۷ | ۱۴۸ | ۱۶۷ | 2026-12-11 23:30:05 |
| bitpin | ۵۹۷ | ۵۹۷ | ۵۹۷ | 2026-12-11 23:30:05 |
- برای Wallex، اختلاف ۱۹ ردیف بین fetched_at و quote_fetched_at نشان می‌دهد quote observation تازه بودنش با آخرین معامله یکی نیست؛ نباید آن‌ها را به‌عنوان last-trade تازه برچسب زد.
- Edge Function مستقر نسخه ۱۳ به‌صورت مستقیم خوانده شد: fetcherهای Nobitex، Wallex و Bitpin موجودند؛ fetcherهای Bit24 و Kifpool در سورس مستقر وجود ندارند. این با صفر بودن تازگی ۱٬۲۴۵ ردیف Bit24/Kifpool هم‌راستاست. علت ریشه‌ای توقف از این snapshot به‌تنهایی اثبات نشده؛ Cron فعال بودن به معنی موفقیت HTTP/Provider نیست.
- تلاش برای خواندن لاگ Edge با فیلد `metadata` نامعتبر بود (لاگ‌استریم اعلام کرد این فیلد وجود ندارد). بنابراین در این نوبت علت HTTP/Provider failure از لاگ‌ها استخراج نشد؛ باید ابتدا schema فیلدهای `logs` و `log_attributes` کشف و سپس query دقیق اجرا شود.

### یافته اولویت‌دار و اقدام بعدی
1. مانع نمایش قیمت Bit24/Kifpool به‌عنوان live: stale guard در لایه خواندن/نمایش باید با `fetched_at` واقعی کنترل شود؛ تا وقتی Provider تازه نیست، مقدار قدیمی نباید live تلقی شود. تغییر UI/Production در این نوبت انجام نشد.
2. بررسی log schema و پاسخ HTTP زمان‌بندی‌شده، بدون اجرای مجدد Function یا Cron.
3. افزودن fixture و تست contract برای هر چهار منبع مصوب (Nobitex، Wallex، Bit24، Kifpool)، شامل snapshot خالی/ناقص، timeout، عدد نامعتبر و حفظ داده قبلی.
4. اصلاح Edge Function فقط روی شاخه مستقل؛ ابتدا تست parser و persistence در CI، سپس PR. عدم Deploy و عدم Merge حفظ شود.
5. حفظ تفکیک `fetched_at`، `last_trade_at` و `quote_fetched_at` برای جلوگیری از معرفی quote-only به‌عنوان معامله تازه.

### ایمنی
- تمام Queryهای موفق Supabase در این نوبت خواندنی بودند؛ دو Query ناموفق صرفاً به علت نام ستون/فیلد نادرست رد شدند.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد؛ هیچ worker/RPC مالی اجرا نشد.
- هیچ Migration، Cron، Secret، Grant، Policy، Deploy، Merge یا انتشار APK انجام نشد.


## ممیزی زنده نوبت دوم — ۱۳ دسامبر ۲۰۲۶

### مبنای بررسی و تغییرات از نوبت قبل
- HEAD زنده شاخه `main`: `ec7801661023cd675de8c0afaa4c74d43c182456`؛ آخرین commit قابل مشاهده با پیام `docs(qa): record Dec 12 live freshness and cron audit` در ۱۱ دسامبر ۲۰۲۶ ساعت ۲۳:۳۰:۳۳ UTC ثبت شده است.
- در فهرست commitهای اخیر، تغییر جدیدتری نسبت به ممیزی قبلی مشاهده نشد؛ بنابراین کار اجرایی قبلی تکرار نشد.
- فایل حاضر پیش از این به‌روزرسانی با blob SHA برابر `603c3bd79a87969409362bcd2ab81ea4bfce3357` دریافت شد.
- اجرای push workflow برای HEAD فعلی: Exact decimal tests، run `48898427470`، شماره `4578`، نتیجه `success`.

### وضعیت زنده Supabase
- پروژه `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` در منطقه `us-west-2` است.
- فهرست Migrationها ۶۱ مورد را نشان می‌دهد؛ آخرین نسخه `20261206171426` است.
- Edge Function `refresh-toman-market-prices` فعال، نسخه ۱۳ و SHA-256 برابر `76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2` است.
- فهرست واقعی `cron.job` شامل ۱۵ Job فعال است. این شمارش از SQL مستقیم خوانده شد.
- تصحیح مهم در تفسیر Cronها: وجود `digiarz-bit24-request` و `digiarz-bit24-process` مربوط به جریان کشف/همگام‌سازی دارایی صرافی است و اثبات نمی‌کند که Edge Function قیمت تومانی، قیمت Bit24 را دریافت می‌کند. نباید این دو جریان را یکی دانست.

### تازگی واقعی قیمت تومانی
ستون timestamp صحیح در `public.market_toman_prices` برابر `fetched_at` است؛ Query اولیه با `updated_at` به‌درستی رد شد، چون چنین ستونی وجود ندارد. Query اصلاح‌شده فقط خواندنی بود و در پنجره ۱۰ دقیقه‌ای نتایج زیر را داد:
- Bit24: ۱۷۲ ردیف، ۰ تازه؛ آخرین دریافت `2026-12-06 13:45:03 UTC`.
- Kifpool: ۱٬۰۷۳ ردیف، ۰ تازه؛ آخرین دریافت `2026-12-06 13:45:03 UTC`.
- Bitpin: ۵۹۷ ردیف، ۵۹۷ تازه؛ آخرین دریافت `2026-12-12 22:35:02 UTC`.
- Nobitex: ۲۲۹ ردیف، ۲۲۹ تازه؛ آخرین دریافت `2026-12-12 22:35:02 UTC`.
- Wallex: ۱۶۷ ردیف، ۱۵۱ تازه؛ آخرین دریافت `2026-12-12 22:35:02 UTC`.
- مجموع Bit24 و Kifpool برابر ۱٬۲۴۵ ردیف stale است. این ردیف‌ها نباید در UI با برچسب قیمت زنده نمایش داده شوند.

### تأیید سورس مستقر و محدودیت لاگ
- سورس کامل نسخه ۱۳ دریافت و بررسی شد. fetcherهای قیمت موجود: Nobitex، Wallex و Bitpin. رشته‌ها/توابع `fetchBit24`، `fetchKifpool`، `try_acquire_toman_market_refresh_lease` و `release_toman_market_refresh_lease` در سورس این نسخه وجود ندارند.
- لاگ دسترسی نشان می‌دهد درخواست زمان‌بندی‌شده به Function در ۱۲ دسامبر ۲۲:۳۵ UTC پاسخ HTTP 200 داده است؛ این صرفاً موفقیت HTTP را ثابت می‌کند، نه موفقیت هر Provider یا تعداد ردیف‌های ذخیره‌شده.
- تلاش برای فیلتر لاگ‌های داخلی Function با کلید/ساختار نامعتبر نتیجه خالی داد؛ علت دقیق توقف Provider از لاگ فعلی اثبات نشده است. هیچ اجرای مجدد Function یا Cron برای عیب‌یابی انجام نشد.

### امنیت و کنترل انتشار
- ممیزی امنیتی Supabase: دو تابع `SECURITY DEFINER` برای `anon` قابل اجرا گزارش شده‌اند؛ ۲۳ مورد برای `authenticated` و ۱۱ هشدار بهینه‌سازی RLS نیز وجود دارد. محافظت گذرواژه‌های افشاشده غیرفعال گزارش شده است. این‌ها نیازمند بررسی قرارداد دسترسی تابع‌به‌تابع هستند؛ در این نوبت هیچ Grant، Policy یا تنظیم Auth تغییر نکرد.
- شاخه `main` در GitHub محافظت نشده و Required Status Checks خاموش‌اند؛ این ریسک فرایند انتشار باید جداگانه و با تأیید مالک بررسی شود.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد؛ هیچ Worker/RPC مالی اجرا نشد. هیچ Migration، Cron، Secret، Grant، Policy، Deploy، Merge یا انتشار APK انجام نشد.

### گام اجرایی بعدی
1. در محیط توسعه/CI، قرارداد parser و persistence برای Bit24 و Kifpool با fixtureهای واقعیِ بدون کلید و بدون داده کاربر ساخته شود؛ سناریوهای پاسخ خالی/ناقص، timeout، عدد نامعتبر و عدم overwrite آخرین snapshot معتبر پوشش داده شوند.
2. بررسی شود چرا سورس مستقر نسخه ۱۳ فاقد این دو fetcher است و اختلاف آن با سورس main/شاخه‌های کاری با diff دقیق مشخص شود.
3. stale guard در لایه query/UI بر مبنای `fetched_at` و آستانه روشن اعمال و تست شود؛ stale data هرگز live نام‌گذاری نشود.
4. برای لاگ‌ها ابتدا schema واقعی `logs` و کلیدهای `log_attributes` کشف شود؛ سپس نتیجه هر Provider از payload داخلی Function تفکیک گردد.
5. Lease در شاخه مستقل پیاده‌سازی و با تست رقابت/timeout و آزادسازی در تمام مسیرهای خروجی پوشش داده شود؛ تا پایان تست و بازبینی، Deploy/merge ممنوع بماند.


## ممیزی زنده نوبت دوم QA — ۱۴ دسامبر ۲۰۲۶، ۰۲:۰۰ تهران

### مبنای تازه GitHub و تغییرات از نوبت قبل
- جست‌وجوی commitهای اخیر مخزن نشان داد آخرین commit شاخه پیش‌فرض/main همچنان `21526fb5ebf689ae79e4a3329b0371d95fcc6c38` با پیام ممیزی ۱۳ دسامبر و زمان ۱۲ دسامبر ۲۰۲۶، ۲۲:۳۶ UTC است؛ commit جدیدتری روی main در نتایج زنده دیده نشد.
- فایل حاضر پیش از تغییر با blob SHA برابر `35bcca8cc192197b4f190a7853db6bc0af431c8c` دریافت شد.
- CI مربوط به HEAD فعلی main: Exact decimal tests، run `49035281207`، شماره `4582`، completed/success. این نتیجه تست‌های ایزوله را تأیید می‌کند، نه سلامت Providerهای Production.
- PR #94 با عنوان Restore Bit24 and Kifpool Toman price feeds همچنان Open/Draft/Unmerged و base آن main است. پیشرفت مهم: Bit24 public contract در CI پاس شده؛ Kifpool به‌علت ابهام precision عمداً fail-closed شده است. آخرین CI مستندشده در بدنه PR موفق بوده، اما اجرای push برای SHA جاری PR در این بررسی برنگشت؛ CI HEAD جاری PR را نباید تأییدشده تلقی کرد.
- PRهای #88 و #91 نیز Draft باقی‌اند و پیشنهاد اصلاح کنترل ادمین کاتالوگ را نگه می‌دارند؛ هیچ‌کدام به main منتقل نشده‌اند.

### یافته اولویت‌دار امنیتی در main — کنترل مجوز کاتالوگ
- فایل زنده `supabase/functions/sync-iran-exchange-assets/index.ts` با blob SHA `daf7b877de88d461abc4f6afcfa84ae9e8df15e6` دریافت شد.
- مسیر فعلی پس از فراخوانی RPC `is_current_user_super_admin` فقط `adminCheck.ok` را بررسی می‌کند و بدنه JSON پاسخ را به boolean دقیق `true` محدود نمی‌کند؛ پس پاسخ HTTP 2xx با بدنه false/نامعتبر از کنترل فعلی عبور می‌کند. این یک نقص دفاع در عمق در سورس main است؛ exploit یا رفتار مستقرشده در Production با این بررسی اثبات نشده است.
- PR #88 پیشنهاد می‌کند پاسخ JSON parse و فقط مقدار دقیق boolean true پذیرفته شود؛ PR #91 آزمون‌های رفتاری برای HTTP failure، JSON خراب، false، null، رشته "true" و true دقیق و صفر provider/write در مسیرهای ردشده اضافه می‌کند. هر دو هنوز Draft هستند.
- اولویت این نقص از stale-price issue بالاتر است، چون guard پیش از provider iteration و مسیرهای نوشتن privileged قرار دارد. اقدام امن بعدی: بررسی کامل diff/وابستگی PR #88 و #91، تأیید تست‌های همان HEAD و بازبینی مستقل؛ تا آن زمان هیچ Merge/Deploy یا تغییر مجوز انجام نشود.

### Supabase — وضعیت و داده زنده
- پروژه `gfoaubfilhttnwjykaox` از API پروژه: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`.
- Migration ledger مستقیماً خوانده شد: ۶۱ migration؛ آخرین نسخه `20261206171426 wallex_quote_only_trade_status_corrective`.
- Cron واقعی با SELECT مستقیم از `cron.job`: دقیقاً ۱۵ job و همگی active. سه worker سفارش Limit، Conditional و Stop-Limit همچنان هر دقیقه زمان‌بندی شده‌اند؛ هیچ‌کدام اجرا یا تغییر داده نشدند.
- جدول `market_toman_prices` با ستون واقعی `fetched_at` فقط خوانده شد. خروجی پنجره ۱۰ دقیقه: Bit24=۰/۱۷۲، Kifpool=۰/۱٬۰۷۳، Nobitex=۲۲۹/۲۲۹، Wallex=۱۴۲/۱۶۷، Bitpin=۵۹۷/۵۹۷. آخرین fetch ثبت‌شده برای Bit24/Kifpool برابر `2026-12-06 13:45:03 UTC` است؛ ۱٬۲۴۵ ردیف این دو منبع stale باقی مانده‌اند.
- سورس نسخه مستقر Edge Function `refresh-toman-market-prices` همچنان version 13 با SHA-256 `76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2` است. PR #94 هنوز در Production مستقر نشده است.
- schema لاگ با `mapKeys(log_attributes)` کشف شد؛ تلاش‌های اولیه با ستون‌های ناموجود `log_type` و `level` رد شدند. لاگ Function برای همین بازه عمدتاً Boot/Log/Shutdown و reason=`EarlyDrop` را نشان می‌دهد؛ فیلد پیام application در این query مشخص نبود. بنابراین علت دقیق شکست provider از این خروجی اثبات نشد؛ از روی EarlyDrop به‌تنهایی نتیجه‌گیری علت ریشه‌ای نمی‌کنیم.
- Security issues در severity=critical هیچ یافته‌ای برنگرداند و هر سه check وضعیت complete داشتند. این نتیجه هشدارهای warning را رد نمی‌کند؛ بررسی severity=warning قبلی همچنان شامل ۲۳ SECURITY DEFINER قابل اجرا برای authenticated و هشدارهای RLS است.

### اقدام این نوبت و گام بعدی
1. نقص guard در `sync-iran-exchange-assets` را به‌عنوان P1 ثبت کن؛ PR #88 و #91 را روی HEAD دقیق بررسی کن و قبل از هر تغییر، regression ثابت کند تمام پاسخ‌های غیر از boolean true پیش از provider loop رد می‌شوند.
2. برای PR #94، گیت fail-closed دقت Kifpool حفظ شود؛ Bit24 باید با 145/146 overlap کاتالوگ فعال و 30 نماد خارج از کاتالوگ reconciliation شود. هیچ قیمت Kifpool با precision حدسی گرد یا منتشر نشود.
3. stale guard خواندنی/UI بر اساس `fetched_at` جداگانه طراحی شود؛ داده ۶ دسامبر نباید live نمایش داده شود.
4. لاگ‌های داخلی Function را با کلیدهای موجود واقعی و متن/فیلدهای ثبت‌شده در log stream کشف کن؛ از نسبت‌دادن EarlyDrop به خطای provider بدون شواهد خودداری شود.
5. هر اصلاح فقط روی شاخه مستقل و با CI روی SHA دقیق؛ PRها Draft بمانند تا review. بدون تأیید صریح هیچ Merge، Deploy، migration، تغییر Grant/Policy/Auth، Cron یا فعال‌سازی دارایی انجام نشود.

### ایمنی
- فقط GitHub read و SELECTهای Supabase اجرا شدند؛ هیچ write به Production انجام نشد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد؛ هیچ Worker/RPC مالی اجرا نشد.
- هیچ Migration، Cron، Secret، Grant، Policy، تنظیم Auth، Deploy، Merge یا انتشار APK انجام نشد.


## ممیزی زنده نوبت دوم QA — ۱۵ دسامبر ۲۰۲۶، ۰۲:۱۵ تهران

### مبنای تازه و تغییرات از آخرین نوبت
- HEAD زنده main پیش از این ثبت: `f144d047803ee9b0dd4ac7c93c84dc1a307e5c4b` — `docs(qa): record Dec 14 security and provider audit`.
- `IMPLEMENTATION_STATUS.md` پیش از تغییر با blob SHA `6ff02334e49b93b43d50ffbb0d2c970a113b9e5e` دریافت شد؛ آخرین بخش ثبت‌شده مربوط به ممیزی ۱۴ دسامبر بود.
- هیچ کد اجرایی جدیدی روی main از ممیزی قبلی مشاهده نشد؛ PRهای امنیت و Provider به‌صورت جداگانه بازبینی شدند تا کار تکراری انجام نشود.

### اصلاح وضعیت واقعی PRهای امنیتی
- PR #88 همچنان Draft/Open/Unmerged است؛ head `ec111f865a0da836388884c47f027d09154a1fd8`. تغییر پیشنهادی پاسخ RPC را parse می‌کند و فقط boolean دقیق `true` را می‌پذیرد؛ همه مقادیر دیگر پیش از حلقه Provider به 403 منتهی می‌شوند.
- PR #91 همچنان Draft/Open/Unmerged است؛ head `96802360c3bfdbdc0b35c379e85dadcf9d903939`. آزمون رفتاری mocked برای HTTP failure، JSON خراب، false، null، رشته "true" و true دقیق تعریف شده و مسیرهای ردشده باید صفر فراخوانی Provider و صفر write داشته باشند.
- اجرای push روی SHA دقیق PR #88 موفق بود: run `49001863586`, run #36.
- اجرای push روی SHA دقیق PR #91 موفق بود: run `49002250830`, run #42.
- این دو نتیجه، تست ایزوله روی branchها هستند؛ نه تست runtime روی Supabase و نه رفع نقص در main. بنابراین نقص guard در main همچنان باز و P1 است؛ PRها را بدون review/اجازه Merge نکن.

### PR #94 — وضعیت جدید CI و قرارداد Provider
- PR #94 همچنان Draft/Open/Unmerged است؛ CI دقیق‌تر در آخرین اجرای قابل مشاهده Exact decimal tests run `49172938720` (#4643) موفق شد.
- Kifpool venue preflight run #30 با موفقیت پایان یافت؛ اجراهای قبلی #27–#29 شکست خوردند و #26 لغو شد. نتیجه موفق جدید باید همراه با محدودیت‌های DNS/precision قبلی تفسیر شود، نه به‌عنوان تأیید فعال‌سازی.
- آخرین نتیجه زنده قراردادی ثبت‌شده در PR: Bit24 کاتالوگ ۳۵۱ بازار/۱۷۵ ردیف IRT قیمت‌دار داشت، اما فیلد `is_active` در تمام ردیف‌های قیمت‌دار غایب بود؛ فقط یک probe دفتر سفارش BTC-IRT با ۴۵ سطح bid و ۴۵ سطح ask موفق شد. freshness و tick/lot per-market اثبات نشده‌اند.
- Kifpool GraphQL تعداد ۱٬۲۱۹ coin (۱٬۲۱۸ دارای priceSellIRT) برگرداند؛ ۲۷۹ نمونه بیش از ۱۰ رقم اعشار معنادار داشتند و REST ticker با DNS ENOTFOUND مواجه شد. همچنان fail-closed؛ هیچ rounding یا activation مجاز نیست.

### Supabase — خواندن فقط‌خواندنی
- پروژه در API همچنان قابل دسترس گزارش شد؛ Migration ledger و Issues/security در این نوبت دوباره خوانده شدند. هیچ DDL/DML اجرا نشد.
- Query مستقیم `cron.job`: ۱۵ job، هر ۱۵ فعال.
- Query مستقیم `market_toman_prices` بر اساس `fetched_at` و پنجره ۱۰ دقیقه:
  - Bit24: ۰/۱۷۲ تازه؛ آخرین fetch `2026-12-06 13:45:03 UTC`.
  - Kifpool: ۰/۱٬۰۷۳ تازه؛ آخرین fetch `2026-12-06 13:45:03 UTC`.
  - Bitpin: ۵۹۷/۵۹۷ تازه؛ آخرین fetch `2026-12-14 22:45:03 UTC`.
  - Nobitex: ۲۳۲/۲۳۲ تازه؛ آخرین fetch `2026-12-14 22:45:03 UTC`.
  - Wallex: ۱۵۵/۱۶۷ تازه؛ آخرین fetch `2026-12-14 22:45:03 UTC`.
- مجموع Bit24 و Kifpool همچنان ۱٬۲۴۵ ردیف قدیمی است. نسبت به snapshot قبلی، تعداد تازه Nobitex از ۲۲۹ به ۲۳۲ و Wallex از ۱۵۱ به ۱۵۵ تغییر کرده؛ این‌ها شمارش لحظه‌ای‌اند، نه تضمین پوشش پایدار.
- Cronهای worker مالی صرفاً شمرده شدند؛ هیچ‌کدام اجرا نشدند.
- بررسی Security issues با severity=warning انجام شد؛ یافته‌های جزئی باید بر اساس خروجی جاری remediation شوند. هیچ Grant/Policy/Auth یا تنظیم امنیتی تغییر نکرد.

### تصمیم این نوبت و گام بعد
1. اصلاح پیشنهادی guard آماده و تست‌های branch سبز است؛ گام بعد بازبینی مستقل diff و اجرای آن در محیط Edge Function کاملاً ایزوله است. تا آن زمان main آسیب‌پذیر از نظر دفاع در عمق باقی می‌ماند؛ Merge/Deploy نیازمند تأیید صریح است.
2. برای PR #94، فعال‌سازی Bit24 منوط به منبع معتبر active/tradable، freshness و tick/lot برای هر بازار است؛ Kifpool منوط به قرارداد precision قابل اتکا و رفع DNS/endpoint است.
3. UI باید قیمت‌های دارای `fetched_at` قدیمی را stale نشان دهد و آن‌ها را live/قابل معامله جلوه ندهد؛ این کنترل هنوز روی main اثبات نشده است.
4. لاگ‌های Function باید با کلیدهای واقعی log_attributes و eventهای application استخراج شوند؛ HTTP 200 و Boot/Shutdown به‌تنهایی موفقیت Provider نیستند.

### ایمنی
- فقط GitHub read و SELECTهای غیرمالی روی Supabase اجرا شدند.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد؛ هیچ Worker/RPC مالی اجرا نشد.
- هیچ Migration، Cron، Secret، Grant، Policy، Auth، Deploy، Merge یا انتشار APK انجام نشد.


### تصحیح ساختار شاخه‌های PR امنیتی — ۱۵ دسامبر ۲۰۲۶
- متادیتای زنده PR #88 نشان می‌دهد base آن `audit/kifpool-graphql-identity-fields-2026-12-11` است، نه `main`. بنابراین PR #88 یک PR زنجیره‌ای/stacked است و مستقیماً قابل ادغام در main نیست.
- PR #91 نیز بر شاخه `audit/admin-rpc-boolean-guard-2026-12-11` (head پیشنهادی PR #88) بنا شده است؛ ترتیب بازبینی/انتقال باید با حفظ وابستگی‌ها و مقایسه diff نهایی نسبت به main انجام شود.
- این نکته مانع انتشار ناخواسته یا گم‌شدن patch هنگام ادغام است؛ هر دو PR Draft باقی بمانند تا زنجیره به یک PR نهایی هدف‌گیرنده main تبدیل یا به‌صورت آگاهانه بازپایه‌گذاری شود. هیچ branch یا PR تغییر داده نشد.

## ممیزی شبانه QA — ۱۶ دسامبر ۲۰۲۶، ۰۲:۲۶ تهران

### مبنای تازه
- GitHub: HEAD زنده main پیش از این ثبت f3241001c62cd77100f9c7eefe60127eaba75242؛ آخرین Commitهای ۱۵ دسامبر ac6512b6، 71b491a0 و f3241001 بودند.
- فایل جاری با blob SHA 1fe879f4c93b1c7b75ece5edf485c72f05dcae5c خوانده شد.
- CI push روی HEAD قبلی main: run 49412323758 (#4664)، Exact decimal tests، SUCCESS.

### اقدام امنیتی کم‌خطر — PR #95
- نقص candidate در supabase/functions/sync-iran-exchange-assets/index.ts روی main با blob SHA daf7b877de88d461abc4f6afcfa84ae9e8df15e6 دوباره تأیید شد: فقط adminCheck.ok کنترل می‌شد و پاسخ RPC به boolean دقیق true محدود نبود.
- شاخه مستقل fix/mainline-catalog-admin-boolean-guard-2026-12-16 مستقیماً از HEAD تازه main ساخته شد.
- منبع در شاخه PR پاسخ JSON را parse می‌کند و فقط adminResult === true را مجاز می‌داند؛ JSON خراب و هر مقدار دیگر قبل از حلقه Provider با 403 رد می‌شود.
- تست tests/sync-asset-admin-guard.test.js و workflow محدود به همین شاخه اضافه شد.
- PR #95 با base مستقیم main ایجاد شد: Draft/Open/Unmerged؛ head 99f4fa7ff8377cf5782b206812b2eccdab3fa8cf.
- لینک: https://github.com/shahram-adim/DigiArz/pull/95
- فایل‌های شاخه پس از commit مجدداً دریافت و SHA/محتوا بررسی شدند. matcherهای اولیهٔ بیش‌ازحد escape‌شده پیش از PR اصلاح شدند.
- Workflow push روی SHA نهایی PR در زمان ثبت در حال اجرا بود: run 49668657809 (#3). نتیجه هنوز در دسترس نبود؛ PASS ادعا نشود.
- PRهای #88 و #91 همچنان Draft و stacked هستند؛ PR #95 مسیر مستقل و مستقیم به main است.

### وضعیت زنده Supabase
- Project gfoaubfilhttnwjykaox: ACTIVE_HEALTHY، PostgreSQL 17.11.0.018، منطقه us-west-2.
- Cron واقعی از cron.job: ۱۵ مورد فعال. workerهای سفارش فقط خوانده شدند و اجرا نشدند.
- ستون‌های واقعی market_toman_prices از information_schema خوانده شدند؛ نام کلید Provider برابر exchange است، نه source. Query اولیه با ستون اشتباه source شکست خورد و هیچ تغییری ایجاد نکرد.
- شمارش تازه در پنجره ۱۰ دقیقه بر اساس fetched_at:
  - bit24: ۰/۱۷۲؛ آخرین fetch 2026-12-06 13:45:03 UTC
  - kifpool: ۰/۱٬۰۷۳؛ آخرین fetch 2026-12-06 13:45:03 UTC
  - bitpin: ۵۹۷/۵۹۷
  - nobitex: ۲۳۲/۲۳۲
  - wallex: ۱۵۷/۱۶۷
- در نتیجه ۱٬۲۴۵ ردیف Bit24/Kifpool هنوز stale هستند و نباید live تلقی شوند.
- Edge Function مستقر refresh-toman-market-prices نسخه ۱۳ و SHA-256 برابر 76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2 است؛ deploy نشده است.
- Security warning جاری: دو تابع SECURITY DEFINER برای anon، محافظت گذرواژه افشاشده غیرفعال، ۱۱ هشدار RLS init-plan و ۲۳ تابع SECURITY DEFINER برای authenticated. هیچ مجوز/Auth/Policy تغییر نکرد.

### تست، ریسک و گام بعدی
1. نتیجه workflow run 49668657809 را بررسی کن؛ در صورت شکست، لاگ همان job را بخوان و فقط روی شاخه PR اصلاح کن.
2. بازبینی مستقل PR #95؛ تست mocked/static به‌تنهایی تست runtime یا اثبات exploitability نیست.
3. تا review و تأیید صریح، PR را Draft نگه دار؛ Merge/Deploy انجام نده.
4. در PR #94، Kifpool تا اثبات قرارداد precision/tick-size رسمی fail-closed بماند؛ Bit24 نیازمند تطبیق ۳۰ نماد خارج از کاتالوگ و اثبات active/tradable و freshness است.
5. UI stale-price guard بر اساس fetched_at هنوز نیازمند بررسی و تست است.

### ایمنی
- فقط GitHub branch/PR و SELECTهای خواندنی Supabase انجام شد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد؛ هیچ Worker/RPC مالی اجرا نشد.
- هیچ Production DDL/DML، Migration، Cron، Secret، Grant، Policy، Auth، Deploy، Merge یا انتشار APK انجام نشد.


## ممیزی شبانه ۱۷ دسامبر ۲۰۲۶ — بررسی امنیت main و تازگی بازار

### وضعیت زنده در شروع ممیزی
- مخزن عمومی `shahram-adim/DigiArz` و default branch برابر `main` است.
- HEAD واقعی main پیش از این ثبت: `9ab2aa4d9c61c44ad61d88928716c21eaa9a2c05` (کامیت مستنداتی ۱۶ دسامبر).
- SHA فایل پیش از تغییر: `0c0ba5289f126039c1cca8c413bb6c1dbeba0aaf`.
- Supabase پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`.
- Migrationهای ثبت‌شده: ۶۱؛ آخرین نسخه `20261206171426`.
- Edge Functions فعال: ۸ مورد؛ `sync-iran-exchange-assets` نسخه ۱۰ و `refresh-toman-market-prices` نسخه ۱۳.

### یافته امنیتی تأییدشده
- سورس فعلی main در `supabase/functions/sync-iran-exchange-assets/index.ts` با blob SHA `daf7b877de88d461abc4f6afcfa84ae9e8df15e6` هنوز فقط `adminCheck.ok` را بررسی می‌کند و پاسخ JSON را به boolean دقیق `true` محدود نمی‌کند.
- PR #95 مستقیماً بر مبنای main ساخته شده و Draft/Open/Unmerged است؛ base SHA آن `f3241001c62cd77100f9c7eefe60127eaba75242` است. main اکنون یک کامیت مستنداتی جلوتر است؛ قبل از هر تصمیم ادغام، base و diff باید دوباره تطبیق داده شوند.
- PR #95 روی SHA `99f4fa7ff8377cf5782b206812b2eccdab3fa8cf` دو اجرای CI موفق دارد: push run `49668657809` و pull_request run `49668671991`.
- تست موجود `tests/sync-asset-admin-guard.test.js` ساختار/ترتیب متن سورس را بررسی می‌کند؛ این تست، اجرای رفتاری handler با mockهای HTTP و اثبات صفر بودن side effectها نیست. گام بعدی باید تست واحد واقعی با dependency injection یا استخراج تابع guard و mock fetch باشد.
- نسخه مستقر Supabase از این Function هنوز نسخه ۱۰ با SHA-256 برابر `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است و متن زنده آن نیز guard دقیق boolean را ندارد. هیچ Deploy انجام نشد؛ ریسک در Production باقی است.

### تازگی داده‌های قیمت — SELECT فقط‌خواندنی
Query روی `public.market_toman_prices` با فیلد واقعی `exchange` و `fetched_at` اجرا شد؛ پنجره تازگی ۱۰ دقیقه:
- bit24: ۰/۱۷۲ تازه؛ آخرین fetch: `2026-12-06 13:45:03.049+00`.
- kifpool: ۰/۱٬۰۷۳ تازه؛ آخرین fetch: `2026-12-06 13:45:03.049+00`.
- bitpin: ۵۹۷/۵۹۷ تازه؛ آخرین fetch: `2026-12-16 22:55:02.493+00`.
- nobitex: ۲۳۲/۲۳۲ تازه؛ آخرین fetch: `2026-12-16 22:55:02.493+00`.
- wallex: ۱۴۸/۱۶۷ تازه؛ آخرین fetch: `2026-12-16 22:55:02.493+00`.
- در مجموع ۱٬۲۴۵ ردیف Bit24/Kifpool stale هستند و نباید live نمایش داده شوند.

### وضعیت هشدارهای Supabase
- ۲ تابع SECURITY DEFINER برای anon قابل اجرا هستند: `get_admin_market_listings()` و `get_exchange_discovered_market_assets()`.
- ۲۳ تابع SECURITY DEFINER برای authenticated قابل اجرا گزارش شده‌اند؛ این یافته نیازمند بررسی موردبه‌مورد قرارداد دسترسی است و نباید با revoke گروهی و بدون تحلیل حل شود.
- محافظت رمزهای افشاشده غیرفعال است.
- ۱۱ هشدار RLS init-plan وجود دارد.
- دسته‌های Security/Performance/Health در Advisor پاسخ کامل دادند؛ یافته‌های warning بالا همچنان باز هستند.

### اقدام این نوبت و تست‌ها
- تغییر کد اجرایی انجام نشد؛ PR #95 از قبل اصلاح پیشنهادی را دارد و تکرار آن در main بدون review/اجازه ادغام مجاز نیست.
- CI واقعی PR #95: هر دو run شماره‌های ۳ و ۴ با نتیجه SUCCESS.
- CI روی push کامیت فعلی main: run `49668754760` برای Exact decimal tests با نتیجه SUCCESS.
- تست runtime روی Supabase Production اجرا نشد.
- فقط فایل `IMPLEMENTATION_STATUS.md` به‌روزرسانی مستنداتی می‌شود.

### ریسک‌ها و دستور بعدی
1. PR #95 را از نظر تست رفتاری تقویت کن؛ ورودی‌های true/false/null/string/JSON خراب/HTTP غیرموفق و عدم فراخوانی provider/write باید با mock واقعی آزموده شوند.
2. base PR #95 را با main جاری تطبیق بده؛ فقط تغییر مستنداتی جلوتر بودن main نباید باعث فرض خودکار عدم تعارض شود.
3. تا تأیید صریح، Merge یا Deploy انجام نشود؛ نقص guard در main و Edge Function مستقر هنوز باز است.
4. مسیر stale-price UI را در کد فرانت‌اند پیدا و با تست مرزی بررسی کن؛ قیمت‌های قدیمی Bit24/Kifpool باید stale/غیرقابل معامله علامت‌گذاری شوند.
5. علت توقف fetch دو Provider را از لاگ‌های زمان‌بندی و پاسخ‌های upstream مشخص کن؛ هیچ worker مالی روی کاربران واقعی اجرا نشود.

### ایمنی
- فقط خواندن GitHub، CI metadata، Supabase project/functions/migrations/advisors و یک SELECT آماری روی قیمت بازار انجام شد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد.
- هیچ Worker/RPC مالی، Migration، DDL/DML، Cron، Secret، Grant، Policy، Auth، Deploy، Merge یا انتشار APK انجام نشد.

## ممیزی شبانه ۱۸ دسامبر ۲۰۲۶ — بازاعتبارسنجی stale-price و guard ادمین

### وضعیت زنده GitHub و تغییرات از نوبت قبل
- آخرین commit شاخه main در شروع این نوبت: `4892778f921c65a3cb27a8b382f7ceffb3a02207` با پیام `docs(qa): record Dec 17 live security and freshness audit` (ثبت در ۱۶ دسامبر 22:56 UTC).
- فایل `IMPLEMENTATION_STATUS.md` پیش از این تغییر SHA برابر `69e79290c9c1f2c9d4d6a6e44b3c3b4b0aab0b72` داشت؛ این نوبت ابتدا همان فایل و سورس جاری main دوباره fetch شدند.
- آخرین push workflow قابل بازیابی برای commit فوق: Exact decimal tests، run `49926143192` / شماره `4695`، نتیجه `success`.
- تغییر اجرایی جدیدی از آخرین نوبت در main مشاهده نشد؛ کارهای مستنداتی ممیزی قبلی تکرار نشدند.

### یافته‌های تازه و تأییدشده
- `index.html` در main با blob SHA `bf1f944e4a92c35b912a0007a21b352a1e1996e2`، دارای منطق نمایش وضعیت منبع بر پایه `is_stale` است؛ خلاصه سلامت نیز فقط ردیف‌های `is_stale === false` را تازه می‌شمارد. با این حال این بررسی ایستا اثبات نمی‌کند که همه مسیرهای انتخاب قیمت برای سفارش نیز همان guard را اعمال می‌کنند؛ آن مسیر باید جداگانه دنبال شود.
- SELECT فقط‌خواندنی روی `public.market_toman_prices` در ۱۸ دسامبر، پنجره ۱۰ دقیقه:
  - bit24: ۰/۱۷۲ تازه؛ آخرین دریافت `2026-12-06 13:45:03.049+00`.
  - kifpool: ۰/۱٬۰۷۳ تازه؛ آخرین دریافت همان زمان.
  - bitpin: ۵۹۷/۵۹۷ تازه.
  - nobitex: ۲۳۲/۲۳۲ تازه.
  - wallex: ۱۵۷/۱۶۷ تازه.
  - جمع Bit24/Kifpool stale: ۱٬۲۴۵ ردیف؛ بدون timestamp مفقود در این پنج منبع.
- Supabase همچنان `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018` در `us-west-2`؛ ۶۱ migration ثبت‌شده و آخرین نسخه `20261206171426`.
- Edge Function مستقر `sync-iran-exchange-assets` همچنان نسخه ۱۰ با SHA-256 `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است. سورس مستقر پس از بررسی HTTP status موفق، بدنه RPC `is_current_user_super_admin` را parse و به boolean دقیق `true` محدود نمی‌کند؛ بنابراین guard در Production هنوز حل نشده است.
- هشدارهای Advisor در بررسی جاری: ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ تابع برای authenticated، ۱۱ هشدار RLS init-plan و leaked-password protection غیرفعال. این‌ها هشدارهای lint هستند و به‌تنهایی اثبات exploitability هر تابع نیستند؛ باید امضا/منطق/مصرف هر تابع جداگانه بررسی شود.

### اقدام و تست واقعی این نوبت
- کد اجرایی تغییر نکرد؛ تکرار guard پیشنهادی در main بدون تکمیل review/مجوز ادغام انجام نشد.
- Workflow push روی commit مستنداتی موجود، run `49926143192` (#4695)، با conclusion برابر `success` گزارش شد؛ این نتیجه تست‌های exact-decimal است و پوشش تست runtime برای guard ادمین محسوب نمی‌شود.
- SELECT تازگی قیمت‌ها و خواندن وضعیت پروژه، migrationها، Edge Functionها و Advisor انجام شد.
- یک درخواست fetch فایل تست با مسیر حدسی `tests/sync-asset-admin-guard.test.js` پاسخ 404 داد؛ هیچ فایل یا مخزنی تغییر نکرد و از آن به‌عنوان تست موجود نتیجه‌گیری نشد.

### گام بعدی اولویت‌دار
1. در مسیرهای ثبت/ارسال سفارش بازار، محل انتخاب قیمت را از `index.html` تا RPC دنبال کن و تستی اضافه کن که stale یا timestamp نامعتبر را در لحظه سفارش رد کند؛ صرف نمایش برچسب stale کافی نیست.
2. تست رفتاری guard ادمین را با mock پاسخ‌های HTTP 200 و bodyهای `true`, `false`, `null`, string، JSON خراب و عدم فراخوانی provider/write تکمیل کن؛ فقط روی شاخه PR.
3. علت توقف Bit24/Kifpool را از لاگ‌های مرتبط با sync job به‌صورت read-only پیدا کن؛ اجرای دستی Worker یا تغییر Cron بدون مجوز ممنوع.
4. PR امنیتی را با main جاری و CI تازه بازبینی کن؛ تا تأیید صریح، Merge/Deploy انجام نشود.

### ایمنی
- فقط GitHub read/fetch، CI metadata، Supabase metadata/Advisor و SELECT آماری خواندنی اجرا شد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی ایجاد/تغییر نشد؛ هیچ Worker/RPC مالی اجرا نشد.
- هیچ Production DDL/DML، Migration، Cron، Secret، Grant، Policy، Auth، Deploy، Merge یا انتشار APK انجام نشد.


## ممیزی شبانه ۱۹ دسامبر ۲۰۲۶ — تغییرات تم و وضعیت CI/Supabase

### GitHub و جلوگیری از تکرار
- شاخه `main` دوباره از GitHub خوانده شد؛ جدیدترین commit مشاهده‌شده `a7cf124f274b603ec12efb53d3660f2a5adc2c4c` با عنوان `fix(ui): restore theme cascade across auth dashboard and market (#111)` است.
- تغییرات پس از ممیزی قبلی شامل اصلاح آبشار CSS تم در صفحه ورود، داشبورد و بازار (#111)، رفع نام‌گذاری artifact برای rerunهای GitHub Pages، و لایه تم سراسری (#109) بوده‌اند؛ بنابراین افزودن مجدد CSS مشابه یا بازنویسی همان بخش‌ها در این نوبت تکرار محسوب می‌شد و انجام نشد.
- CI مربوط به آخرین commit بررسی شد: GitHub Pages run `50351566735` موفق، Android APK run `50351566770` موفق، و Exact decimal tests run `50351566804` موفق. این موفقیت‌ها به‌تنهایی تست بصری همه صفحات/همه سه تم در دستگاه Android واقعی را ثابت نمی‌کنند.

### Supabase — وضعیت تازه و فقط‌خواندنی
- پروژه `gfoaubfilhttnwjykaox` در زمان بررسی `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018` و منطقه `us-west-2` گزارش شد.
- فهرست Migrationها و Edge Functionها خوانده شد. `sync-iran-exchange-assets` همچنان نسخه ۱۰ با SHA-256 `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است؛ `refresh-toman-market-prices` نسخه ۱۳ با SHA-256 `76b5df3bcc2de1bbf54eea0ae23b5a54aa5478d4a4de5b78fa303b818756c2a2` گزارش شد.
- بررسی Issues/Advisor همچنان ۲ هشدار SECURITY DEFINER قابل اجرا برای anon (شامل `get_admin_market_listings()` و `get_exchange_discovered_market_assets()`)، ۲۳ مورد برای authenticated، ۱۱ هشدار RLS init-plan و غیرفعال بودن leaked-password protection را نشان داد. این هشدارها نیازمند ارزیابی موردی‌اند؛ هیچ Grant/Policy/Auth تغییر نکرد.
- این نوبت SELECT تازه‌ای روی داده‌های قیمت اجرا نشد؛ بنابراین آمار تازگی قبلی Bit24/Kifpool را به‌عنوان وضعیت امروز بازتأیید نمی‌کنیم.

### تصمیم و اقدام
- شکاف اولویت‌دار فعلی همچنان تضمین stale-price در مرز backend/RPC و صحت guard دقیق super-admin است؛ ولی تغییر اجرایی در این نوبت اعمال نشد، چون مسیر کامل UI→RPC و تست رفتاری ایزوله در این اجرا تأیید نشد و تغییر حدسی در کد مالی/امنیتی مناسب نبود.
- آخرین commit تم (#111) شامل selectorهای پرقدرت و `!important` است. CI سبز است، اما تست رگرسیون بصری/دسترس‌پذیری واقعی برای همه صفحه‌ها و تم‌ها در این گزارش اثبات نشده است؛ بررسی مرورگر و viewportهای Android همچنان لازم است.
- دستور بعدی: (۱) تست رفتاری mock برای پاسخ RPC super-admin شامل true/false/null/string/JSON خراب و HTTP غیرموفق، (۲) trace و تست timestamp مرزی stale-price از انتخاب قیمت تا RPC بدون اجرای RPC مالی Production، (۳) بررسی اسکرین‌شات/DOM برای هر سه تم در ورود، داشبورد، بازار، معامله و کیف پول در viewport موبایل و دسکتاپ.

### ایمنی
- فقط خواندن GitHub، CI metadata، وضعیت پروژه، migration metadata، Edge Function metadata و Advisor/Issues انجام شد.
- هیچ داده مالی یا کاربر واقعی تغییر نکرد؛ هیچ Worker/RPC مالی، Migration، DDL/DML، Cron، Secret، Grant، Policy، Auth، Deploy، Merge یا انتشار دستی انجام نشد.


## ممیزی شبانه ۲۱ دسامبر ۲۰۲۶ — بررسی شاخه اصلی، PR تم‌ها و گارد همگام‌سازی

### وضعیت GitHub و جلوگیری از تکرار
- شاخه `main` در زمان ممیزی روی `352db64eb9552371340e05db4100ae41fab43ea7` قرار داشت؛ آخرین commit شاخه اصلی همان ثبت ممیزی ۱۹ دسامبر است و commit جدیدی روی main مشاهده نشد.
- `IMPLEMENTATION_STATUS.md` پیش از این تغییر با blob SHA برابر `3bfd79b32e209be8305ecdd6471c5e735c792b60` خوانده شد.
- PR #112 با عنوان `Unify all three themes across every app page` همچنان Open و Draft است؛ head آن `a70fc6c06ae431c4dffecd57eb1b022cecb50984` است. آن را تکرار نکردیم و Merge/Deploy نکردیم.
- Android APK workflow مربوط به PR #112، run `50675567067`، با conclusion برابر success تمام شده و job ساخت APK نیز موفق است. این نتیجه فقط build artifact را اثبات می‌کند، نه نصب و آزمون روی دستگاه واقعی.
- شرح PR #112، تست‌های exact-decimal و سناریوهای چرخه سفارش/رقابت دو نشست را موفق گزارش می‌کند؛ این موارد را به‌عنوان ادعای PR ثبت می‌کنیم، نه اجرای مستقل در این نوبت. بازبینی Admin و جایگزینی پوستر ورود همچنان باز مانده‌اند.

### گارد امنیتی Super Admin — تأیید مستقیم کد
- فایل `supabase/functions/sync-iran-exchange-assets/index.ts` از main با blob SHA برابر `daf7b877de88d461abc4f6afcfa84ae9e8df15e6` خوانده شد.
- گارد فعلی فقط `adminCheck.ok` را می‌سنجد و پاسخ JSON تابع `is_current_user_super_admin` را parse/validate نمی‌کند. بنابراین پاسخ HTTP 200 با body برابر false یا مقدار نامعتبر می‌تواند از این شرط عبور کند. این یک شکاف واقعی در مسیر احراز مجوز است.
- نسخه مستقر Supabase برای این تابع همچنان ۱۰ با SHA-256 برابر `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است؛ در این نوبت هیچ Deploy یا فراخوانی تابع انجام نشد.
- اصلاح اجرایی عمداً اعمال نشد: مسیر هنوز تست رفتاری مستقل با mock برای true/false/null/string/JSON خراب/خطای HTTP ندارد و تغییر authorization بدون تست و بازبینی مناسب نیست. اقدام بعدی باید در شاخه PR جداگانه باشد و فقط boolean دقیق true را بپذیرد.

### وضعیت Supabase — فقط metadata و lint خواندنی
- پروژه `gfoaubfilhttnwjykaox` در بررسی جاری `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018` و منطقه `us-west-2` گزارش شد.
- فهرست جاری شامل ۸ Edge Function فعال و ۶۱ migration ثبت‌شده است. `sync-iran-exchange-assets` نسخه ۱۰ و `refresh-toman-market-prices` نسخه ۱۳ هستند.
- Issues/Advisor جاری: ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ مورد برای authenticated، ۱۱ هشدار RLS init-plan و غیرفعال بودن leaked-password protection. این‌ها lint findings هستند؛ exploitability هر تابع باید جداگانه بررسی شود.

### اقدام و تست واقعی این نوبت
- GitHub branch، آخرین commitها، فایل وضعیت، سورس Edge Function، وضعیت PR #112 و jobهای Android workflow خوانده شدند.
- Supabase project metadata، migration list، Edge Function metadata و Issues خوانده شدند.
- تنها تغییر این نوبت، همین ثبت مستنداتی است؛ هیچ کد اجرایی یا تست runtime تازه‌ای اجرا نشد.
- هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production ایجاد/تغییر نشد؛ هیچ Worker/RPC مالی، Migration، DDL/DML، Cron، Secret، Grant، Policy، Auth، Deploy، Merge یا انتشار APK انجام نشد.

### گام بعدی اولویت‌دار
1. تست واحد رفتاری guard با mock پاسخ‌های HTTP و JSON؛ سپس اصلاح شرط به پذیرش boolean دقیق true در یک شاخه PR.
2. بازبینی Admin و پوستر ورود در PR #112 با نشست مجاز و فایل تأییدشده؛ تا تکمیل، Draft باقی بماند.
3. تست stale-price در مسیر سفارش تا RPC و بررسی مستقل Limit/Stop-Limit بدون اجرای عملیات مالی روی Production.


## ممیزی شبانه ۲۳ دسامبر ۲۰۲۶ — گارد Super Admin و وضعیت زنده

- [x] تاریخچهٔ تازهٔ شاخه `main` خوانده شد. آخرین commit در زمان ممیزی `cc314a2b506465f448da478001d23b4f0d68635a` با پیام `docs(qa): record Dec 21 security guard and PR review` و زمان ثبت 2026-12-20T22:37:25Z است.
- [x] فایل فعلی `supabase/functions/sync-iran-exchange-assets/index.ts` در `main` بازخوانی شد؛ Blob SHA: `daf7b877de88d461abc4f6afcfa84ae9e8df15e6`.
- [x] شاخهٔ `fix/mainline-catalog-admin-boolean-guard-2026-12-16` هنوز وجود دارد. فایل همان تابع در این شاخه Blob SHA برابر `a3be5a42f4b9b52b2593056ba78939292d25511f` است و فقط مقدار دقیق JSON boolean برابر `true` را می‌پذیرد؛ JSON خراب و مقادیر دیگر رد می‌شوند.
- [!] اختلاف هنوز پابرجاست: `main` همچنان فقط `adminCheck.ok` را بررسی می‌کند و محتوای زندهٔ Edge Function مستقر نیز نسخهٔ ۱۰ با SHA `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است؛ همان کنترل ناقص در نسخهٔ مستقر دیده شد. اصلاح شاخه‌ای به Production نرسیده است.
- [x] Push workflowهای commit فعلی `main` بررسی شدند: GitHub Pages run `50689583708` و Exact decimal tests run `50689583705` هر دو completed/success هستند. این دو نتیجه، تست رفتاری گارد Super Admin را اثبات نمی‌کنند.
- [x] Supabase project `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` در منطقهٔ `us-west-2` است. Migration history از ابزار خوانده شد؛ هیچ migration اجرا نشد.
- [x] بررسی Security Issues زنده: دو تابع SECURITY DEFINER برای anon، ۲۳ تابع برای authenticated و هشدار leaked-password protection غیرفعال. هیچ Grant، RLS یا تنظیم Auth تغییر نکرد.
- [!] تست رفتاری شاخهٔ اصلاحی برای true/false/null/string/JSON خراب/HTTP failure در این نوبت اجرا نشد؛ صرف وجود کد guard جایگزین تست نیست.
- [!] اقدام بعدی دقیق: فایل‌های تست و workflow مربوط به `sync-iran-exchange-assets` را در شاخهٔ اصلاحی پیدا و بررسی کن؛ تست واحد با mock برای پاسخ‌های یادشده اضافه/اجرا شود؛ سپس PR مقایسه‌ای با `main` بازبینی شود. Merge و Deploy فقط پس از تأیید صریح و گذر تست‌ها.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقهٔ مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی اجرا، migration، انتشار یا Deploy انجام نشد.


## ممیزی شبانه ۲۴ دسامبر ۲۰۲۶ — بازبینی گارد همگام‌سازی و وضعیت زنده
- [x] تاریخچه ۱۵ commit اخیر شاخه main از GitHub دریافت شد؛ HEAD فعلی پیش از این ثبت برابر `f6370cae0b899eeb39e149c6d91399cac7135231` است (commit مستنداتی ۲۳ دسامبر).
- [x] `IMPLEMENTATION_STATUS.md` از main بازخوانی شد؛ متن بالای فایل هنوز تاریخ ۱۵ دسامبر را نشان می‌دهد، بنابراین این بخش ممیزی تازه برای جلوگیری از کهنگی مستندات افزوده شد.
- [x] Push workflowهای متصل به commit `f6370cae...` بررسی شدند: GitHub Pages run `51188255688` و Exact Decimal Tests run `51188255643` هر دو completed/success هستند.
- [x] سورس `supabase/functions/sync-iran-exchange-assets/index.ts` در main بازخوانی شد؛ هنوز فقط `adminCheck.ok` بررسی می‌شود و مقدار بولی RPC خوانده نمی‌شود.
- [x] شاخه `fix/mainline-catalog-admin-boolean-guard-2026-12-16` و شاخه تست `test/catalog-sync-admin-boolean-guard-2026-12-11` هر دو وجود دارند. فایل تابع در شاخه اصلاحی SHA `a3be5a42f4b9b52b2593056ba78939292d25511f` دارد و فقط JSON دقیق `true` را می‌پذیرد؛ این تغییر در main نیست.
- [x] Supabase پروژه `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY` و PostgreSQL `17.11.0.018` است. نسخه تابع فعال `sync-iran-exchange-assets` برابر ۱۰ و SHA مستقر آن `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است؛ محتوای مستقر نیز همان کنترل صرفاً HTTP را دارد.
- [x] فهرست migrationهای زنده دریافت شد؛ آخرین نسخه ثبت‌شده `20261206171426` با نام `wallex_quote_only_trade_status_corrective` است.
- [x] Supabase Security Issues در این بررسی: ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ مورد برای authenticated و محافظت رمزهای افشاشده غیرفعال. این هشدارها به‌تنهایی اثبات سوءاستفاده نیستند؛ تغییر مجوز گروهی انجام نشود.
- [!] اصلاح Boolean guard هنوز به main یا Production منتقل نشده است. تست رفتاری مستقل در این نوبت اجرا نشد؛ بنابراین شاخه اصلاحی آماده merge/Deploy تلقی نشود.
- [!] هیچ تست مالی یا Worker/RPC روی کاربران واقعی اجرا نشد؛ هیچ داده مالی، migration، grant، policy یا تنظیم Auth تغییر نکرد.

### اقدام بعدی دقیق
1. روی شاخه اصلاحی، تست رفتاری با mock برای پاسخ JSON دقیق `true`، `false`، `null`، رشته، object، JSON خراب، HTTP غیرموفق و خطای شبکه اضافه/اجرا شود.
2. بررسی شود خطای شبکه در fetch فعلی به پاسخ کنترل‌شده ۵xx تبدیل می‌شود؛ در صورت نبودن، آن را با تست پوشش دهید.
3. پس از موفقیت تست و بازبینی diff نسبت به main، PR آماده بازبینی شود؛ بدون merge یا deploy خودکار.
4. فقط پس از تأیید صریح و بررسی بسته کامل تابع و وابستگی‌ها، انتشار Edge Function برنامه‌ریزی شود.


## ممیزی شبانه ۲۵ دسامبر ۲۰۲۶ — حفاظت شاخه و وضعیت زنده

- [x] شاخه `main` مستقیماً از GitHub خوانده شد؛ HEAD پیش از این ثبت `3506dea1a3bbcb8ada2b25126f8abd86a3a1ac09` است. دو commit جدید نسبت به ممیزی ۲۳ دسامبر عبارت‌اند از `f6370cae0b899eeb39e149c6d91399cac7135231` و `3506dea1a3bbcb8ada2b25126f8abd86a3a1ac09`؛ هر دو صرفاً ثبت ممیزی QA هستند.
- [x] `IMPLEMENTATION_STATUS.md` پیش از تغییر با Blob SHA برابر `bdb43b351926f64998c1eeefb0c2770969c65a36` دریافت شد.
- [!] GitHub API وضعیت حفاظت شاخه `main` را `protected=false` و `protection.enabled=false` گزارش کرد؛ required status checks نیز enforcement خاموش دارد. بنابراین شاخه اصلی در برابر push مستقیم و ادغام بدون الزام CI محافظت نشده است. این یافته ریسک حکمرانی/تغییر ناخواسته است، نه اثبات رخداد مخرب.
- [x] برای HEAD فعلی، دو Push workflow با نتیجه `completed/success` یافت شد: `Deploy DigiArz to GitHub Pages` و `Exact decimal tests`. این دو اجرا تست رفتاری گارد Super Admin را پوشش‌داده‌شده ثابت نمی‌کنند.
- [x] Supabase پروژه `gfoaubfilhttnwjykaox` در وضعیت `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018` و منطقه `us-west-2` گزارش شد. تاریخچه زنده شامل ۶۱ migration است؛ آخرین نسخه `20261206171426` با نام `wallex_quote_only_trade_status_corrective` است.
- [x] هشت Edge Function فعال فهرست شد. تابع `sync-iran-exchange-assets` همچنان نسخه ۱۰ با SHA `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است؛ سورس مستقر همچنان فقط `adminCheck.ok` را می‌سنجد و پاسخ RPC را به boolean دقیق `true` محدود نمی‌کند.
- [x] بررسی Security Issues زنده: ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ تابع برای authenticated و هشدار leaked-password protection غیرفعال. این lintها نیازمند بررسی موردی‌اند؛ هیچ مجوز یا تنظیم Auth تغییر نکرد.
- [!] شاخه‌های تست و اصلاحی گارد در بررسی این نوبت همان Blob SHA تابع `a3be5a42f4b9b52b2593056ba78939292d25511f` را نشان دادند؛ این به‌تنهایی وجود یا اجرای تست رفتاری را اثبات نمی‌کند. تست runtime جدیدی اجرا نشد.
- [!] اقدام پیشنهادی: ابتدا سیاست محافظت `main` (PR اجباری، یک تأیید، required checks پس از شناسایی نام دقیق workflowها) به‌عنوان تغییر تنظیمات مخزن برای تأیید مالک آماده شود؛ بدون مجوز صریح تنظیمات تغییر نکند. سپس فایل‌های تست واقعی شاخه guard بررسی و تست‌های mock اجرا شوند.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی، migration، DDL/DML، Grant، Policy، Auth، Deploy، Merge یا انتشار APK انجام نشد.


## ممیزی شبانه ۲۶ دسامبر ۲۰۲۶ — وضعیت زنده main، بازار دوگانه و کنترل ادمین

- [x] HEAD زنده main پیش از این ثبت: `c1480de1c43a1a78690cca61143b39155966fbf7`؛ آخرین commit نسبت به ممیزی قبلی همان commit مستنداتی ۲۵ دسامبر است و commit کد اجرایی تازه‌ای روی main مشاهده نشد.
- [x] Blob SHA فعلی این فایل پیش از ثبت: `c61f1a2b0680220a048ed6e371f6e2d0e01ea1e1`.
- [x] آخرین دو workflow متصل به HEAD یعنی GitHub Pages و Exact decimal tests در ۲۴ دسامبر هر دو completed/success هستند؛ این‌ها تست گارد Super Admin یا معامله تومان نیستند.
- [x] GitHub branch endpoint همچنان `protected=false` و `protection.enabled=false` گزارش می‌کند؛ endpoint مستقل protection به‌علت مجوز محدود Integration با HTTP 403 قابل خواندن نبود. تنظیم حفاظت تغییر نکرد.
- [x] PR شماره ۱۱۶ با عنوان «Plan safe Toman + USDT demo trading for eligible assets» باز و Draft است؛ توضیح PR تصریح می‌کند migration اجرایی، تغییر فرانت‌اند و فعال‌سازی معامله تومان هنوز اضافه نشده‌اند. این طرح باید با نیازمندی‌های قبلی بازار آزمایشی و دو ارز مظنه تطبیق داده شود و نباید Draft به‌عنوان قابلیت فعال معرفی شود.
- [x] وضعیت زنده Supabase: پروژه `gfoaubfilhttnwjykaox` برابر `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`؛ ۶۱ migration و ۸ Edge Function فعال. آخرین migration `20261206171426` با نام `wallex_quote_only_trade_status_corrective`.
- [x] تابع مستقر `sync-iran-exchange-assets` نسخه ۱۰، SHA `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است. سورس زنده فقط `adminCheck.ok` را کنترل می‌کند و مقدار JSON بولی RPC را نمی‌خواند؛ بنابراین گارد Super Admin هنوز در Production اصلاح نشده است.
- [x] Security Issues زنده: ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ تابع برای authenticated، ۱۱ هشدار RLS init-plan و leaked-password protection غیرفعال. این هشدارها نیازمند بازبینی تابع‌به‌تابع‌اند؛ تغییر مجوز گروهی انجام نشود.
- [x] workflowهای Android روی commitهای قدیمی‌تر ۲۴ دسامبر نتایج مختلط دارند: recovery APK موفق بوده، اما برخی اجراهای Android Release/APK workflow شکست خورده‌اند. این نتایج مربوط به SHAهای قدیمی‌ترند و وضعیت APK جدید یا نصب واقعی را ثابت نمی‌کنند.
- [x] بررسی عمومی وضعیت Supabase در ۲۶ دسامبر: صفحه رسمی تاریخچه برای ۲۵ دسامبر incident گزارش نمی‌کند؛ این فقط وضعیت عمومی ارائه‌دهنده است و جایگزین سلامت اختصاصی پروژه نیست.
- [!] اولویت اجرایی: تست mock شاخه گارد ادمین را واقعاً اجرا و خطای شبکه/HTTP/بدنه غیر Boolean را پوشش دهید؛ سپس PR بازبینی شود. حفاظت main نیز با الزام PR و status checks دقیق پس از شناسایی نام Checkها برای تأیید مالک آماده شود.
- [!] PR #116 باید Draft بماند تا قراردادهای دقیق ledger، quote asset، reserve/release، fee، worker، تاریخچه و rollback در fixture ایزوله بررسی و تست شوند. هیچ معامله تومان در Production فعال نشده است.
- [x] در این ممیزی هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی، migration، DDL/DML، Grant، Policy، تنظیم Auth، Deploy، Merge یا انتشار APK اجرا نشد.

### اقدام بعدی دقیق
1. روی شاخه تست گارد، فایل‌های تست واقعی را شناسایی و تست‌های true/false/null/string/object/invalid JSON/HTTP error/network rejection اجرا کنید؛ نتیجه و command واقعی ثبت شود.
2. اختلاف شاخه اصلاحی با HEAD فعلی main دوباره بررسی و PR گارد آماده بازبینی شود؛ merge و deploy خودکار ممنوع.
3. برای PR #116، قراردادهای authoritative موجود را فقط خواندنی استخراج کنید؛ سناریوهای مالی را با fixtureهای دورریختنی و بدون اتصال به Production طراحی کنید.
4. شکست‌های workflow اندروید ۲۴ دسامبر را از log همان runها بررسی کنید؛ از نتایج recovery به‌عنوان اثبات release build استفاده نکنید.


## ممیزی شبانه ۲۷ دسامبر ۲۰۲۶ — بازخوانی زنده GitHub، CI و Supabase

- [x] تاریخچه Commitهای main از GitHub دریافت شد. HEAD فعلی همچنان `9fee92b962133345f04ce37c167f9f79486eebc4` با پیام `docs(qa): record Dec 26 live security and dual-market audit` است؛ پس از آن Commit جدیدی در فهرست ۱۵ Commit اخیر مشاهده نشد.
- [x] فایل وضعیت پیش از این ثبت با Blob SHA برابر `49aba36832a79f10cef6f1bca1c76ae1e065387b` از شاخه main خوانده شد. سربرگ فایل هنوز «آخرین به‌روزرسانی: 2026-12-15» را نشان می‌دهد، درحالی‌که بخش‌های ممیزی تا ۲۶ دسامبر ادامه دارند؛ این ناسازگاری فراداده‌ای در این نوبت رفع می‌شود.
- [x] دو Push workflow متصل به HEAD فعلی در GitHub با وضعیت completed/success بازیابی شدند: `Deploy DigiArz to GitHub Pages` (run 51863768403) و `Exact decimal tests` (run 51863768487). این‌ها تست Boolean guard یا چرخه کامل سفارش را پوشش نمی‌دهند.
- [x] سورس فعلی `supabase/functions/sync-iran-exchange-assets/index.ts` از main با Blob SHA `daf7b877de88d461abc4f6afcfa84ae9e8df15e6` خوانده شد. گارد همچنان فقط `adminCheck.ok` را بررسی می‌کند؛ بدنه JSON و مقدار دقیق Boolean پاسخ RPC بررسی نمی‌شود.
- [x] جست‌وجوی زنده شاخه‌ها با عبارت `admin boolean guard` نتیجه‌ای برنگرداند؛ بنابراین وجود فعلی شاخه اصلاحی نام‌برده‌شده در ممیزی‌های پیشین با این جست‌وجو تأیید نشد. هیچ فرضی درباره وجود تست در آن شاخه ثبت نمی‌شود و تست runtime نیز اجرا نشده است.
- [x] پروژه Supabase `gfoaubfilhttnwjykaox` زنده و `ACTIVE_HEALTHY` گزارش شد؛ PostgreSQL `17.11.0.018`، منطقه `us-west-2`. فهرست migrationها ۶۱ مورد دارد و آخرین مورد `20261206171426 / wallex_quote_only_trade_status_corrective` است.
- [x] هشت Edge Function فعال گزارش شدند. `sync-iran-exchange-assets` نسخه ۱۰ با SHA `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است. سورس مستقر نیز همان گارد ناقص را دارد. این تابع علاوه بر کنترل دسترسی، پس از عبور از گارد به منابع صرافی درخواست می‌فرستد و در جدول `exchange_asset_observations` می‌نویسد؛ بنابراین برای آزمون گارد نباید endpoint زنده یا Worker اجرا شود.
- [x] Supabase Issues زنده: ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ تابع برای authenticated، ۱۱ هشدار RLS init-plan و leaked-password protection غیرفعال. این موارد هشدار lint هستند؛ هیچ Grant، Policy یا تنظیم Auth تغییر نکرد.
- [x] جست‌وجوی عمومی وضعیت ارائه‌دهنده در ۲۷ دسامبر صفحه رسمی Supabase را با «All Systems Operational» نشان داد؛ تاریخچه رسمی برای ۲۶ دسامبر incident گزارش نمی‌کند. این وضعیت عمومی، سلامت اختصاصی پروژه DigiArz را تضمین نمی‌کند.
- [!] PR #116 و وضعیت فعلی آن در این نوبت از طریق ابزار PR قابل بازیابی نشد؛ وضعیت Draft قبلی را نباید بدون بررسی تازه، حقیقت فعلی فرض کرد. قابلیت معامله تومان از این ممیزی قابل تأیید نیست.
- [!] ریسک اولویت‌دار همچنان گارد Super Admin در main و Production است. به دلیل نبود شاخه تست قابل تأیید و نبود تست‌های runtime، اصلاح کد/Deploy انجام نشد.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی یا تابع همگام‌سازی دارای side-effect اجرا نشد. هیچ migration، DDL/DML، Grant، Policy، Auth، Deploy، Merge یا انتشار APK انجام نشد.

### اقدام بعدی دقیق
1. شاخه/PR واقعی حاوی اصلاح Boolean guard را با جست‌وجوی گسترده‌تر و SHA دقیق پیدا کنید؛ پیش از هر تغییر، فایل تست و تنظیم Deno را از همان SHA بخوانید.
2. منطق کنترل پاسخ RPC را به helper خالص قابل تست جدا کنید و با mock برای `true`، `false`، `null`، رشته، object، JSON خراب، HTTP ناموفق و network rejection تست کنید؛ هیچ درخواست واقعی به endpoint تابع همگام‌سازی ارسال نشود.
3. شکست‌ها/نتایج CI مربوط به release APK را جدا از Recovery بررسی کنید؛ موفقیت دو workflow فعلی اثبات ساخت/نصب APK نیست.
4. PR #116 را از GitHub بازخوانی و وضعیت Draft، head SHA و فایل‌های قرارداد بازار دوگانه را تأیید کنید؛ بدون تست ledger/fee/reserve/release/cancel/fill در محیط ایزوله، فعال‌سازی معامله تومان مجاز نیست.
5. برای هشدارهای SECURITY DEFINER، ابتدا فهرست تابع و بدنه/هدف هرکدام را بررسی کنید؛ هیچ revoke گروهی انجام نشود.


## ممیزی شبانه ۲۸ دسامبر ۲۰۲۶ — Release Android و وضعیت زنده پروژه

- [x] تاریخچه تازه GitHub دریافت شد. آخرین Commit تأییدشده شاخه main برابر `f3525914b123ef51541a766feb120ceb0d193333` با پیام `Restore missing Base64 padding for Android signing secret` و تاریخ 2026-12-27T21:40:40Z است. مقایسه main با همین SHA وضعیت identical و صفر اختلاف را برگرداند.
- [x] Blob SHA فایل حاضر پیش از ثبت این ممیزی: `b16d569f891b627dcf1f1bbc4814b37d9d7f6656`. فایل پیش از هر تغییر از main دوباره دریافت شد.
- [x] دو Push workflow متصل به HEAD فوق هر دو completed/success هستند: GitHub Pages run `52175607295` و Exact decimal tests run `52175607584`. این‌ها ساخت Release APK را ثابت نمی‌کنند.
- [x] اجرای دستی Android Release APK شماره `52175723925` ناموفق است. Job `161341157393` مراحل Checkout، Node، Java، اعتبارسنجی وجود چهار secret، build وب و Capacitor sync را با موفقیت گذراند؛ مرحله Configure signing شکست خورد و Build signed release APK، Verify APK signature و Upload همگی skipped شدند.
- [x] لاگ مرحله امضا نشان می‌دهد پس از حذف فاصله/کاراکترهای غیر Base64 و تلاش برای بازیابی padding، طول `ANDROID_KEYSTORE_BASE64` باقیمانده ۱ نسبت به ۴ است. این حالت با افزودن padding قابل اصلاح نیست و به احتمال زیاد secret ناقص/بریده‌شده یا دارای کاراکترهای از دست‌رفته است. هیچ مقدار محرمانه‌ای از لاگ استخراج یا ثبت نشده است. باید secret از فایل keystore اصلی به صورت Base64 تک‌خطی کامل دوباره تولید/کپی و جایگزین شود؛ هرگز کلید خصوصی یا رمزها را در issue، commit یا پیام عمومی قرار ندهید.
- [x] لاگ همان Release run گزارش می‌کند npm audit شش آسیب‌پذیری در dependency tree نصب‌شده: ۳ moderate، ۱ high و ۲ critical. خروجی کامل `npm audit` در این نوبت اجرا/بازیابی نشده؛ بنابراین نام بسته‌ها، مسیر وابستگی و وجود fix سازگار هنوز نامشخص است. اجرای `npm audit fix --force` بدون بررسی سازگاری ممنوع است.
- [x] در همان لاگ هشدار deprecation مربوط به Node.js 20 برای actions/setup-node@v4 و actions/setup-java@v4 ظاهر شد؛ Runner اعلام کرده این اکشن‌ها به Node 24 forced می‌شوند. این هشدار به‌تنهایی علت شکست signing نیست.
- [x] وضعیت زنده Supabase: پروژه `gfoaubfilhttnwjykaox` برابر `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018` در `us-west-2`؛ ۶۱ migration ثبت‌شده و ۸ Edge Function فعال. آخرین migration `20261206171426 / wallex_quote_only_trade_status_corrective`.
- [x] `sync-iran-exchange-assets` نسخه ۱۰ و SHA `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است. سورس زنده هنوز فقط `adminCheck.ok` را بررسی می‌کند؛ مقدار JSON بولی دقیق RPC را نمی‌سنجد. تابع پس از گارد به منابع صرافی درخواست می‌فرستد و در `exchange_asset_observations` می‌نویسد؛ برای تست گارد نباید endpoint/Worker زنده اجرا شود.
- [x] Supabase Issues زنده: ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ تابع برای authenticated، ۱۱ هشدار RLS init-plan و leaked-password protection غیرفعال. این هشدارها بدون بررسی تک‌تک توابع/سیاست‌ها مجوز تغییر گروهی ایجاد نمی‌کنند.
- [x] صفحه رسمی وضعیت Supabase در ۲۸ دسامبر All Systems Operational نشان می‌دهد؛ تاریخچه رسمی برای ۲۷ دسامبر یک رخداد کوتاه بازیابی پروژه‌های Free از حالت idle و رخداد Customer Login Issues را ثبت کرده که هر دو resolved هستند. این وضعیت عمومی، سلامت اختصاصی پروژه را تضمین نمی‌کند.
- [!] اصلاح signing در کد اکنون به main رسیده، اما secret ذخیره‌شده در GitHub Actions از نظر طول Base64 نامعتبر است. هیچ تغییر workflow دیگری نمی‌تواند بایت‌های حذف‌شده keystore را بازسازی کند؛ اقدام لازم، بازتولید و جایگزینی secret از فایل اصلی است.
- [!] اصلاح گارد Super Admin در Production همچنان باز است. هیچ Deploy، migration، تغییر Grant/RLS/Auth یا اجرای تابع دارای side-effect انجام نشد.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی، DDL/DML، Deploy، Merge یا انتشار APK انجام نشد.

### اقدام بعدی دقیق
1. مالک، فایل اصلی `digiarz-release.jks` را در محیط امن به Base64 تک‌خطی تبدیل و مقدار کامل را در GitHub Actions secret با نام `ANDROID_KEYSTORE_BASE64` جایگزین کند؛ طول Base64 باید مضرب ۴ باشد یا فقط padding استاندارد حذف‌شده قابل بازیابی باشد. سپس workflow دستی Release دوباره اجرا شود.
2. پس از موفقیت Configure signing، الزاماً assembleRelease، apksigner verify و دانلود Artifact بررسی شوند؛ موفقیت build وب/Recovery APK جایگزین این سه مرحله نیست.
3. برای شش آسیب‌پذیری npm، خروجی کامل `npm audit --json` در محیط توسعه بازیابی و زنجیره وابستگی مستقیم/غیرمستقیم، نسخه‌های fix و اثر روی Capacitor بررسی شود؛ ارتقای عمده بدون تست انجام نشود.
4. برای هشدار Node 20، سازگاری نسخه‌های جدید رسمی actions و Runner بررسی شود؛ تغییر نسخه اکشن‌ها مستقل از رفع signing و با CI جداگانه انجام شود.
5. گارد Super Admin در شاخه تست با mockهای true/false/null/string/object/invalid JSON/HTTP failure/network rejection آزموده شود؛ هرگز تابع Production که داده observation می‌نویسد برای این تست فراخوانی نشود.


## ممیزی شبانه ۲۹ دسامبر ۲۰۲۶ — بررسی زنده Release APK و Supabase

- [x] تاریخچه Commitهای main از GitHub دریافت شد. HEAD زنده: `4b92df844ed41066888506a391a5c1743a3a0d16` با پیام `Fix Android APK signature verification path`. پیش از آن، Commit مستنداتی `8d7acfc04b9b9255cd02d0811f51fd515ed47854` ثبت شده بود.
- [x] فایل `IMPLEMENTATION_STATUS.md` از main با Blob SHA فعلی `a5a7bf63190e6888727f717ccb2ccbc90a147f8a` دریافت شد؛ آخرین ممیزی مستندشده قبلی ۲۸ دسامبر بود. این ورودی جدید به انتهای همان فایل افزوده می‌شود و نیازمندی‌های قبلی حفظ می‌شوند.
- [x] دو Push workflow متصل به HEAD فعلی `4b92df844ed41066888506a391a5c1743a3a0d16` بررسی شدند: GitHub Pages (run `52231330492`) و Exact Decimal Tests (run `52231330481`) هر دو completed/success هستند. این دو اجرا Android Release را آزمایش نمی‌کنند.
- [x] اجرای دستی Android Release APK شماره `52227102480` و job شماره `161506163337` بررسی شد. مراحل Verify signing secrets، ساخت وب، Capacitor sync، Configure signing و `assembleRelease` همگی موفق بودند؛ Gradle گزارش `BUILD SUCCESSFUL` داد. بنابراین در این اجرای تازه، Base64/Keystore دیگر مانع ساخت نبود و گزارش قبلیِ Base64 نامعتبر به‌عنوان وضعیت فعلی معتبر نیست.
- [!] همان اجرای Release در مرحله `Verify APK signature` شکست خورد، چون workflow قدیمی مستقیماً `apksigner` را صدا می‌زد و runner آن را در PATH نداشت: `apksigner: command not found`. Upload artifact به همین علت skip شد؛ پس APK قابل دریافت/انتشار از این run تأیید نشده است.
- [x] Commit جدید `4b92df844ed41066888506a391a5c1743a3a0d16` همین مسیر را اصلاح کرده است: پیدا کردن فایل `apksigner` در `$ANDROID_HOME/build-tools` (با fallback به `ANDROID_SDK_ROOT` و مسیر SDK متداول) و اجرای آن با مسیر کامل. Diff و فایل جاری `.github/workflows/android-release.yml` با Blob SHA `a8fe0f5329f5b74ef74d4ea2359fc31c34b87d01` بررسی شد. هنوز اجرای Android Release پس از این Commit مشاهده نشده؛ بنابراین رفع مشکل تا اجرای بعدی تأیید نهایی ندارد.
- [x] فایل `package.json` با SHA `869c8c1f6d81f650db1b5de9cfb6b56fbea7e6b5` خوانده شد؛ نسخه برنامه `1.0.0` و Capacitor `6.2.1` است. در این ممیزی تست محلی npm/Gradle اجرا نشد؛ نتایج بالا فقط از GitHub Actions واقعی هستند.
- [x] Supabase پروژه `gfoaubfilhttnwjykaox` از API متصل دریافت شد: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`. فهرست migrationها ۶۱ مورد دارد و آخرین نسخه `20261206171426 / wallex_quote_only_trade_status_corrective` است.
- [x] هشت Edge Function فعال گزارش شدند. `sync-iran-exchange-assets` نسخه ۱۰ با SHA `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` همچنان گارد ناقص دارد: پاسخ RPC فقط با `adminCheck.ok` بررسی می‌شود و بدنه Boolean دقیق `true` کنترل نمی‌شود. تابع پس از گارد به منابع صرافی درخواست می‌فرستد و در `exchange_asset_observations` می‌نویسد؛ برای تست نباید endpoint/worker Production اجرا شود.
- [!] Supabase Security Issues فعلی همچنان شامل ۲ تابع SECURITY DEFINER قابل اجرا برای anon، ۲۳ مورد برای authenticated، ۱۱ هشدار RLS Initialization Plan و غیرفعال بودن Leaked Password Protection است. همچنین ۱۷ مورد RLS-enabled/no-policy برای جداول خصوصی/عمومی گزارش شده؛ این مورد به‌تنهایی اثبات دسترسی ناخواسته نیست، اما باید مالکیت و مسیر دسترسی هر جدول بررسی شود. هیچ Grant، Policy، Auth یا schema در Production تغییر نکرد.
- [x] بررسی عمومی وب در ۲۹ دسامبر: صفحه رسمی Supabase «All Systems Operational» را نشان می‌دهد؛ تاریخچه رسمی برای دسامبر ۲۰۲۶ incident جدیدی در صفحه Statuspage گزارش نمی‌کند. تاریخچه status.supabase.com همچنین اختلال ورود و بیدارشدن بعضی پروژه‌های Free در ۲۷ دسامبر را به‌عنوان resolved ثبت کرده است. این وضعیت عمومی، سلامت اختصاصی پروژه را جایگزین نمی‌کند.
- [!] اولویت اجرایی: اجرای مجدد workflow دستی Android Release روی HEAD فعلی و تأیید موفقیت مرحله signature verification و وجود artifact؛ سپس دانلود/بررسی امضای APK و نصب روی Android واقعی. این کار هنوز انجام نشده است.
- [!] اولویت امنیتی موازی: جداسازی منطق Boolean گارد Super Admin و تست mock برای true/false/null/string/object/invalid JSON/HTTP error/network rejection؛ بدون فراخوانی تابع Production. بررسی ۱۷ مورد RLS-enabled/no-policy باید فقط خواندنی و جدول‌به‌جدول باشد.
- [x] در این ممیزی هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی، migration، DDL/DML، Grant، Policy، تنظیم Auth، Deploy Edge Function، Merge یا انتشار APK انجام نشد.

### دستور مرحله بعد
1. پس از Commit `4b92df8`، اجرای workflow دستی `Android Release APK` را با همان چهار Secret موجود آغاز کنید؛ Secretها را چاپ یا در فایل/Issue قرار ندهید.
2. اگر signature verification موفق شد، وجود artifact را بررسی و APK را با `apksigner verify --verbose` و سپس `keytool -printcert -jarfile` اعتبارسنجی کنید؛ نصب واقعی Android جداگانه لازم است.
3. منطق گارد Super Admin را در شاخه تست به تابع خالص منتقل و تست‌های mock را اجرا کنید؛ Production endpoint فراخوانی نشود.
4. هشدارهای Supabase را با تفکیک واقعی جداول خصوصی و توابع public بررسی کنید؛ هیچ اصلاح Grant/RLS/Auth بدون تأیید صریح انجام نشود.


## ممیزی شبانه ۳۰ دسامبر ۲۰۲۶ — وضعیت واقعی main، PR #112 و APK

- [x] وضعیت زنده شاخه `main` از GitHub دریافت شد: HEAD برابر `6e2e12c6ba3c9671c392232592848ecd058c7545` و آخرین Commit همان گزارش مستنداتی ۲۸ دسامبر است. `main` هنوز تغییرات جدید PR #112 را در خود ندارد؛ branch protection نیز برای `main` غیرفعال گزارش شد. هیچ Merge یا تغییر حفاظت شاخه انجام نشد.
- [x] فعالیت‌های پس از آخرین ممیزی شناسایی شد: PR #112 روی شاخه `fix/unify-all-page-theme-tokens-20261218` به SHA `34b4ed62912e6a79fc211286a20f675442a2f07b` رسیده و Commitهای UI/contrast و clipping در آن تست شده‌اند. PR همچنان Draft و unmerged است؛ کارهای این شاخه دوباره پیاده‌سازی نشدند.
- [x] GitHub Actions برای SHA فوق: Android Release APK run `52551370646` با نتیجه success؛ Exact decimal tests run `52551370687` با نتیجه success؛ recovery APK run `52551370632` با نتیجه success. یک workflow دیگر با run `52551367894` شکست خورده، اما job اصلی Android Release موفق بوده است.
- [x] Job اصلی Release (`162594310167`) تمام مراحل را موفق گذراند: Verify signing secrets، build web، Capacitor sync، Configure signing، Build signed release APK، Verify APK signature و Upload signed APK.
- [x] Artifact واقعی `DigiArz-Android-Release-APK` با ID `18157386854` دریافت شد؛ ZIP دارای APK واحد `app-release.apk` به حجم 3,200,701 بایت است. SHA-256 آرشیو: `0a87863cf8db49e0ab702fec15db56e18c7a72ad33e6235f9cb3f6731b7ac9c5`؛ SHA-256 APK استخراج‌شده: `bc5e7b377dca3a9f22f2ff3d2e4d5cf86820f524e82f7dd322dc647ef3972eb9`.
- [x] اعتبارسنجی محلی آرشیو انجام شد: `unzip -t` بدون خطا؛ `jarsigner -verify` خروجی `jar verified` و exit code صفر داد؛ گواهی امضاکننده با `keytool -printcert -jarfile` خوانده شد. گواهی self-signed است و هشدار زنجیره اعتماد/نبود timestamp برای آن طبیعی است؛ اعتبارسنجی Android-specific v2/v3 با apksigner در محیط محلی در دسترس نبود، اما مرحله `Verify APK signature` خود GitHub Actions موفق بوده است. نصب روی دستگاه واقعی هنوز انجام نشده.
- [x] پروژه Supabase از اتصال رسمی خوانده شد: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`. فهرست فعلی شامل ۶۱ migration است و آخرین مورد `20261206171426 / wallex_quote_only_trade_status_corrective` است. هشت Edge Function فعال هستند؛ `sync-iran-exchange-assets` نسخه ۱۰ با SHA قبلی همچنان در وضعیت فعال دیده شد.
- [!] Supabase Issues زنده: ۲ SECURITY DEFINER قابل اجرا برای anon، ۲۳ مورد برای authenticated، ۱۱ هشدار RLS Initialization Plan، ۱۷ جدول RLS-enabled/no-policy و Leaked Password Protection غیرفعال. موردهای بدون Policy شامل چند جدول private و چند جدول public است؛ این lint به‌تنهایی اثبات دسترسی عمومی نیست و باید با نقش‌ها/مجوزها و مسیرهای دسترسی بازبینی شود. هیچ اصلاح مجوز یا Auth در Production انجام نشد.
- [x] بررسی عمومی ۳۰ دسامبر: صفحه رسمی Supabase «All Systems Operational» را نشان می‌دهد و تاریخچه رسمی برای دسامبر تا زمان بررسی incident تازه‌ای در صفحه Statuspage درج نکرده است؛ incidentهای ۲۷ دسامبر حل‌شده‌اند. این وضعیت عمومی جایگزین پایش اختصاصی پروژه نیست.
- [!] ریسک مهم معماری GitHub: `main` از نظر branch protection محافظت نشده است؛ این موضوع فقط ثبت شد و برای فعال‌سازی حفاظت، تأیید مالک لازم است. PR #112 هنوز Draft و unmerged است؛ APK موفق از شاخه PR ساخته شده و به معنی انتشار یا ادغام تغییرات در main نیست.
- [x] در این ممیزی هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی، migration، DDL/DML، Grant، Policy، Auth، Deploy یا Merge انجام نشد.

### دستور مرحله بعد
1. بازبینی دستی APK روی Android واقعی: نصب، بازشدن، ورود، اسکرول، بازار، داشبورد و RTL؛ فقط با حساب/داده آزمایشی مجاز.
2. ادامه بازبینی PR #112: صفحه Admin با نشست مجاز، پوستر ورود مطابق طرح تأییدشده و رگرسیون‌های موبایل؛ PR تا تکمیل موارد در Draft بماند.
3. گارد Boolean Super Admin را در تست mock مستقل پوشش دهید؛ endpoint همگام‌سازی Production را برای تست فراخوانی نکنید.
4. ۲۵ هشدار SECURITY DEFINER، ۱۱ RLS initplan و ۱۷ جدول بدون Policy را موردی تحلیل کنید؛ هیچ Grant/RLS/Auth را بدون تأیید تغییر ندهید.
5. بررسی و فعال‌سازی Branch protection فقط پس از تأیید صریح مالک مخزن.


## ممیزی شبانه ۳۱ دسامبر ۲۰۲۶ — main، تست داشبورد و وضعیت زنده Supabase

- [x] تاریخچه Commitهای GitHub تازه دریافت شد. مقایسه GitHub با مرجع `main` تأیید کرد HEAD فعلی `9c73f61149149135b7c0a4d67d04f0fac450af27` است؛ این مرجع با همان Commit مقایسه‌شده identical گزارش شد. Commit جدید: `Fix dashboard Tether, logos and toman sorting` در ۳۰ دسامبر ۲۰۲۶، ۱۸:۳۹:۳۰ UTC.
- [x] تغییرات تازه main نسبت به ممیزی قبلی شناسایی شد: یکپارچه‌سازی تم‌ها و تست رندر Chromium، بازبینی صفحات و موبایل، و اصلاح داشبورد برای نمایش تتر، لوگوها، مرتب‌سازی قیمت تومانی، تأخیر fallback تیکر و حفظ مقادیر درصد تغییر ناموجود. این کارها دوباره پیاده‌سازی نشدند.
- [x] برای HEAD فعلی `9c73f61149149135b7c0a4d67d04f0fac450af27`، سه اجرای Push دریافت شد: DigiArz Android APK run `52815142210`، Exact decimal tests run `52815142238` و GitHub Pages run `52815142233`؛ هر سه completed/success هستند. Job اندروید `163486539492` نیز تمام مراحل را موفق گذراند: dependencies، build web، Capacitor sync، launcher icon، ساخت Debug APK، ثبت provenance و upload artifact. این خروجی Debug APK است، نه تأیید ساخت Release امضاشده.
- [x] Commit قبلی `5274c6d816d06f2b29a4d835fcdf9a306dec3d28` نیز سه اجرای موفق Pages، Decimal و Android APK دارد (runهای `52801583108`، `52801583097` و `52801583066`). این شواهد تستی برای UI/دو تم و APK شاخه‌ای‌اند؛ نصب روی دستگاه فیزیکی در این نوبت انجام نشده است.
- [x] `IMPLEMENTATION_STATUS.md` از `main` دوباره خوانده شد؛ Blob SHA پیش از این به‌روزرسانی `a44bb02a6378bed6da7883e5b424e5347bafb757` بود. ورودی این ممیزی به انتهای همان فایل افزوده می‌شود و سابقه قبلی حفظ می‌شود.
- [x] Supabase API زنده پروژه `gfoaubfilhttnwjykaox` را `ACTIVE_HEALTHY` با PostgreSQL `17.11.0.018` و منطقه `us-west-2` گزارش کرد. ۶۱ migration موجود است؛ آخرین مورد `20261206171426 / wallex_quote_only_trade_status_corrective`. هشت Edge Function فعال هستند.
- [!] وضعیت Security Advisor مشاهده‌شده در `2026-12-30T23:11Z`: دو SECURITY DEFINER قابل اجرا برای anon، ۲۳ مورد برای authenticated، ۱۷ جدول RLS-enabled/no-policy و Leaked Password Protection غیرفعال. مورد RLS بدون Policy به‌تنهایی اثبات دسترسی عمومی نیست؛ چند جدول در schema خصوصی‌اند و باید موردی تحلیل شوند. Performance Advisor: ۹ foreign key بدون ایندکس پوشاننده و ۱۱ هشدار RLS Initialization Plan. هیچ Grant، Policy، Auth، index یا schema در Production تغییر نکرد.
- [!] تابع Production `sync-iran-exchange-assets` هنوز ACTIVE نسخه ۱۰ با SHA `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` است. منطق گارد فعلی فقط پاسخ HTTP را بررسی می‌کند و باید مقدار بولی JSON را نیز به‌صورت دقیق `true` الزام کند. تابع پس از گارد، داده‌های مشاهده بازار را در دیتابیس می‌نویسد؛ بنابراین endpoint آن برای تست فراخوانی نشود. اصلاح و تست گارد باید به تابع خالص با mock در شاخه کد محدود شود.
- [x] جست‌وجوی عمومی رسمی Supabase در ۳۱ دسامبر ۲۰۲۶ انجام شد: Statuspage در زمان بررسی «All Systems Operational» بود؛ تاریخچه رسمی دسامبر تا این زمان incident تازه‌ای نشان نمی‌دهد. با این حال، incident مربوط به availability در `sa-east-1` در ۳۰ دسامبر ثبت و resolved شده است؛ منطقه پروژه DigiArz برابر `us-west-2` است. وضعیت عمومی جایگزین پایش اختصاصی پروژه نیست.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی، migration، DDL/DML، Grant، Policy، تنظیم Auth، Deploy Edge Function، Merge یا انتشار APK انجام نشد.

### دستور مرحله بعد
1. نصب APK آزمایشی روی دستگاه Android واقعی و ثبت نتیجه ورود، داشبورد، بازار، RTL، اسکرول و کنتراست؛ اجرای CI به‌تنهایی نصب/رفتار دستگاه را اثبات نمی‌کند.
2. در شاخه تست، منطق پاسخ RPC گارد Super Admin به تابع خالص منتقل و با mock برای true/false/null/string/object/invalid JSON/HTTP error/network rejection پوشش داده شود؛ endpoint Production اجرا نشود.
3. ۱۷ جدول RLS بدون Policy و ۲۵ هشدار SECURITY DEFINER به تفکیک schema، grants و مسیر دسترسی بازبینی شوند؛ هیچ تغییر مجوز بدون تأیید مالک انجام نشود.
4. ۹ FK بدون ایندکس و ۱۱ RLS initplan از نظر workload و migrationهای موجود تحلیل شوند؛ ایندکس یا policy در Production بدون بررسی و تأیید اضافه/تغییر نشود.


## ممیزی شبانه ۱ ژانویه ۲۰۲۷ — تطبیق زنده main، CI و Supabase

- [x] شاخه `main` مستقیماً از GitHub دریافت شد. HEAD پیش از این ثبت: `eb284758a051b1c25809ca863913209ce2a4df80`؛ Commit مورخ 2026-12-31T05:39:50Z با پیام `Fix light login contrast and enlarge dashboard coin typography`. این اصلاح کنتراست ورود در تم روشن و خوانایی تایپوگرافی داشبورد نسبت به گزارش قبلی جدید است و دوباره پیاده‌سازی نشد.
- [x] تاریخچه ۸ Commit اخیر main بررسی شد؛ پس از گزارش مستنداتی قبلی `faad604935a997952c0dec438804c449c84c309f`، ابتدا اصلاح داشبورد `9c73f611` و سپس اصلاح تم روشن/فونت داشبورد `eb284758` به main رسیده‌اند.
- [x] برای HEAD دقیق `eb284758a051b1c25809ca863913209ce2a4df80`، سه Push workflow از GitHub دریافت شدند: Deploy DigiArz to GitHub Pages، DigiArz Android APK و Exact decimal tests؛ هر سه completed/success. این نتیجه فقط برای همین SHA معتبر است و نصب روی دستگاه فیزیکی را اثبات نمی‌کند.
- [!] در فهرست ۱۵ اجرای اخیر، Pushهای دیگری روی SHAهای `3565f122` و `ab6df371` دیده شدند که با HEAD فعلی main متفاوت‌اند. روی `ab6df371`، Android Release APK و Exact decimal tests موفق، اما Recovery APK و workflow مربوط به `android-apk.yml` ناموفق‌اند. چون این SHA، HEAD شاخه main نیست، نتایج آن نباید به‌عنوان شکست یا موفقیت CI مربوط به main گزارش شوند؛ شاخه مبدأ این SHA در این بررسی تعیین نشد.
- [x] متن کامل `IMPLEMENTATION_STATUS.md` خوانده شد؛ Blob SHA فعلی پیش از این ثبت `7dbaa2afd9d536d4124ffccd0afe526a870da6da` و ۳۱۴۳ خط بود. سربرگ فایل هنوز «آخرین به‌روزرسانی: 2026-12-27» دارد، در حالی که انتهای فایل شامل ممیزی‌های ۳۰ و ۳۱ دسامبر است؛ این ناسازگاری سربرگ در این ثبت اصلاح می‌شود و سابقه کامل حفظ خواهد شد.
- [x] Supabase project `gfoaubfilhttnwjykaox` مستقیماً از اتصال خوانده شد: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`. تعداد Migrationها ۶۱ و آخرین نسخه `20261206171426 / wallex_quote_only_trade_status_corrective` است.
- [x] هشت Edge Function فعال گزارش شدند. `sync-iran-exchange-assets` نسخه ۱۰ با SHA `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6` همچنان مستقر است؛ برای جلوگیری از هرگونه اثر جانبی، تابع اجرا نشد.
- [!] Security Advisor با زمان مشاهده `2026-12-31T22:42:14Z`: ۲ SECURITY DEFINER قابل اجرا برای anon، ۲۳ مورد برای authenticated، ۱۷ جدول RLS-enabled/no-policy و غیرفعال بودن Leaked Password Protection. موارد بدون Policy شامل جداول private و public هستند و به‌تنهایی اثبات دسترسی عمومی نیستند. هشدارها به‌صورت read-only ثبت شدند؛ هیچ Grant، Policy یا تنظیم Auth تغییر نکرد.
- [!] Performance Advisor با زمان مشاهده `2026-12-31T22:42:09Z`: ۹ foreign key بدون ایندکس پوشاننده، ۱۱ هشدار RLS Initialization Plan، ۲ جدول private بدون primary key و ۱۰ ایندکس بدون استفاده گزارش شده‌اند. حذف ایندکس یا تغییر schema از روی lint به‌تنهایی مجاز/موجه نیست؛ ابتدا باید workload و مالکیت اشیا بررسی شود.
- [x] جست‌وجوی تازه صفحه رسمی وضعیت Supabase در ۱ ژانویه انجام شد: صفحه وضعیت «We’re fully operational» را نشان می‌دهد. حادثه «Intermittent Network Issues» در ۳۱ دسامبر ۲۰۲۶ از ۱۶:۴۱ تا ۱۸:۳۸ UTC گزارش و حل‌شده اعلام شده است؛ اثر اعلام‌شده محدودیت اتصال شبکه برای برخی مشتریان بود. این رخداد به‌تنهایی خرابی اختصاصی پروژه در منطقه us-west-2 را اثبات نمی‌کند.
- [!] شاخه main همچنان `protected=false` و `protection.enabled=false` گزارش می‌شود؛ الزام status check برای ادغام فعال نیست. تغییر حفاظت مخزن بدون تأیید مالک انجام نشود.
- [x] در این ممیزی هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ Worker/RPC مالی، migration، DDL/DML، Grant، Policy، تنظیم Auth، Deploy Edge Function، Merge یا انتشار APK انجام نشد.

### دستور مرحله بعد
1. نصب و آزمون APK روی Android واقعی با حساب و داده آزمایشی مجاز؛ پوشش ورود، کنتراست تم روشن، RTL، اسکرول، داشبورد و بازار.
2. علت شکست Recovery APK و workflow `android-apk.yml` روی SHA غیر-main `ab6df371` با لاگ همان اجراها استخراج شود؛ نتیجه به main تعمیم داده نشود.
3. گارد Boolean Super Admin در تست خالص/mock پوشش داده شود؛ تابع همگام‌سازی Production برای آزمون اجرا نشود.
4. ۲ SECURITY DEFINER anon و ۲۳ مورد authenticated و ۱۷ مورد RLS بدون Policy به تفکیک schema، grants و مسیر دسترسی بررسی شوند؛ هیچ مجوزی بدون تأیید صریح تغییر نکند.
5. ۹ FK فاقد ایندکس و ۱۱ RLS initplan از نظر queryهای واقعی و ایندکس‌های موجود بررسی شوند؛ هیچ index حذف/ایجاد یا policy بازنویسی نشود مگر پس از طراحی و تأیید.


## ممیزی شبانه ۲ ژانویه ۲۰۲۷ — کشف نقص واقعی در گارد RPC ادمین

- [x] تاریخچه Commitهای main از GitHub تازه دریافت شد. HEAD پیش از این ثبت: `edb64804a20e10f7f4cc4ba860ec0550e5236493` با پیام `docs(qa): record Jan 1 live main and Supabase audit`؛ Commit کدنویسی قبلی `eb284758a051b1c25809ca863913209ce2a4df80` است. اصلاحات داشبورد/تم قبلی تکرار نشدند.
- [x] فایل جاری `IMPLEMENTATION_STATUS.md` مستقیماً از main خوانده شد؛ Blob SHA پیش از ثبت `2cac3807acd4b2c7ce82861c01a48965d02a19a0` است. سابقه موجود حفظ می‌شود.
- [x] برای HEAD مستنداتی `edb64804`، دو Push workflow موجود و موفق‌اند: GitHub Pages (run `53050212318`) و Exact decimal tests (run `53050212328`). Android workflow برای این SHA اجرا نشده است؛ این Commit مستنداتی است و نباید موفقیت Android به آن نسبت داده شود.
- [x] برای آخرین Commit کدنویسی `eb284758` سه Push workflow موفق تأیید شد: GitHub Pages `52910110663`، Android APK `52910110664` و Exact decimal tests `52910110649`. این CI نصب روی دستگاه فیزیکی را اثبات نمی‌کند.
- [x] وضعیت زنده Supabase پروژه `gfoaubfilhttnwjykaox`: `ACTIVE_HEALTHY`، PostgreSQL `17.11.0.018`، منطقه `us-west-2`. فهرست migrationها ۶۱ مورد است؛ آخرین نسخه `20261206171426 / wallex_quote_only_trade_status_corrective`. هشت Edge Function فعال گزارش شدند.
- [!] **نقص امنیتی مشخص در تابع فعال `sync-iran-exchange-assets` نسخه ۱۰:** سورس مستقر مستقیماً خوانده شد. پاسخ RPC `is_current_user_super_admin` فقط با `adminCheck.ok` کنترل می‌شود و body پاسخ اصلاً خوانده/تفسیر نمی‌شود. در نتیجه هر پاسخ HTTP 2xx، حتی وقتی مقدار JSON برابر `false` باشد، از گارد عبور می‌کند و مسیر جمع‌آوری و نوشتن مشاهدات بازار آغاز می‌شود. این نقص قبلاً به‌صورت فرضیه ثبت شده بود؛ اکنون با سورس زنده تأیید شد. SHA تابع مستقر: `5a05817feaf065bcf2f0a9134337107821dfeacfee4e7441ed01e9870fb698d6`.
- [x] فایل متناظر مخزن `supabase/functions/sync-iran-exchange-assets/index.ts` نیز از main خوانده شد؛ Blob SHA: `daf7b877de88d461abc4f6afcfa84ae9e8df15e6`. الگوی گارد در سورس مخزن با نسخه مستقر هم‌خوان است.
- [!] این تابع دارای service-role key است و پس از گارد به جدول `exchange_asset_observations` می‌نویسد؛ بنابراین endpoint/worker Production برای بازتولید نقص یا تست مجدداً اجرا نشد. در این نوبت تغییر کد/Deploy انجام نشد، چون محل تست واحد موجود و قرارداد دقیق شکل پاسخ RPC هنوز باید در مخزن تعیین شود؛ اصلاح بدون تست منفی کافی، ریسک قفل‌کردن دسترسی ادمین یا رفتار ناسازگار دارد.
- [x] وضعیت رسمی Supabase در جست‌وجوی ۲ ژانویه ۲۰۲۷: «All Systems Operational»؛ تاریخچه رسمی ژانویه تا زمان بررسی incident تازه‌ای نشان نمی‌دهد. آخرین رخداد ثبت‌شده «Intermittent Network Issues» در ۳۱ دسامبر ۲۰۲۶ رفع‌شده است. این وضعیت عمومی سلامت اختصاصی پروژه را تضمین نمی‌کند.
- [x] هیچ سفارش، معامله، رزرو، موجودی، کیف پول یا سابقه مالی Production تغییر نکرد؛ هیچ RPC/Worker مالی، migration، DDL/DML، Grant، Policy، تنظیم Auth یا Edge Function مستقر تغییر/اجرا نشد.

### دستور اجرایی بعدی — اولویت بحرانی امنیتی
1. در مخزن، قرارداد خروجی RPC `is_current_user_super_admin` را از تعریف SQL موجود به‌صورت فقط‌خواندنی استخراج و نوع دقیق خروجی (JSON boolean یا scalar) تثبیت کنید.
2. بررسی پاسخ RPC را به helper خالص منتقل کنید: فقط HTTP موفق **و** مقدار بولی دقیق `true` مجاز باشد؛ `false`، `null`، رشته `"true"`، شیء غیرمنتظره، JSON خراب، HTTP غیرموفق و خطای شبکه همگی باید deny شوند. هیچ مقدار truthy عمومی پذیرفته نشود.
3. تست واحد/mock برای همه حالت‌های بالا اضافه و اجرا شود؛ تست‌ها نباید endpoint واقعی یا service-role را صدا بزنند.
4. تغییر را ابتدا در branch غیرتولیدی و PR بررسی کنید. استقرار Edge Function در Supabase Production نیازمند تأیید صریح جداگانه مالک است و در این ممیزی مجاز/انجام نشده است.
5. پس از اصلاح امنیتی، ۱۷ جدول RLS بدون Policy و ۲۵ هشدار SECURITY DEFINER به تفکیک schema/grant بررسی شوند؛ تا آن زمان هیچ مجوزی تغییر نکند.
