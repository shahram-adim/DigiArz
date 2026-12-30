# قرارداد پیشنهادی موتور بازار دوگانه DigiArz — 2026-12-24

وضعیت: سند طراحی و بازبینی؛ غیرقابل استقرار و غیرمجاز برای فعال‌سازی مالی.
دامنه: معاملات آزمایشی دارایی‌های رمزارزی در بازارهای USDT و تومان (IRT).

## 1) تصمیم‌های قطعی معماری

1. هر بازار با زوج صریح `base_asset` و `quote_asset` شناخته می‌شود؛ رشته نماد صرفاً شناسه canonical است و منبع حقیقت quote نیست.
2. نمادهای canonical پیشنهادی: `BASEUSDT` و `BASEIRT`. برای USDT به‌عنوان دارایی پایه در بازار تومان، نماد `USDTIRT` مجاز است. `USDTUSDT` و جفت خودارجاع ممنوع است.
3. هیچ قیمت یا مبلغ ارسالی از کلاینت مرجع تسویه نیست. RPC باید pair فعال، quote، قیمت اجرایی سمت سرور، کارمزد و موجودی را دوباره اعتبارسنجی کند.
4. `market_toman_prices` فقط feed مرجع/نمایشی باقی می‌ماند و مستقیماً وارد settlement نمی‌شود.
5. تا زمان تکمیل قرارداد واحد پول و دفترکل، feed اجرایی و parity تست‌ها، بازار تومان باید غیرفعال بماند؛ فهرست شدن دارایی به معنی قابلیت معامله نیست.

## 2) قرارداد واحد پول و دفترکل — تصمیم باز و مانع migration

- کد quote داخلی پیشنهادی `IRT` است و معنای آن «تومان» است؛ `IRR` فقط واحد «ریال» است و نباید به‌جای IRT استفاده شود.
- مقدار فعلی `wallets.balance_irr` در واحد ریال نگهداری می‌شود. تبدیل نمایش/ورودی تومان به ریال دقیقاً ضریب 10 دارد؛ هیچ تبدیل ضمنی یا چندباره مجاز نیست.
- هنوز انتخاب نهایی بین (الف) ستون جدید `balance_irt` با backfill و دوره سازگاری کنترل‌شده، یا (ب) نگهداری ریال در ستون قدیمی با adapter واحددار و ledger یکنواخت، مجاز نیست. این تصمیم باید پس از inventory تمام reader/writerها، نسخه‌های کلاینت و triggerها گرفته شود.
- در همه رکوردهای جدید سفارش/معامله/رزرو/کارمزد/تراکنش، quote باید مستقل و صریح باشد. مبلغ هر رکورد باید واحد خود را همراه داشته باشد؛ صرف symbol یا description کافی نیست.
- هر migration باید با invariantهای قبل/بعد، کنترل مجموع مانده‌ها و reconciliation بدون اختلاف انجام شود. dual-write بدون تست crash/retry و backfill قابل بازگشت ممنوع است.

## 3) مدل داده هدف

مدل منطقی (نام ستون‌ها پیشنهادی است و تا تطبیق کامل DDL نهایی نیست):

- Pair: `base_asset`, `quote_asset`, `symbol`, `is_enabled`, precision/limits و وضعیت eligibility.
- Order: `base_asset`, `quote_asset`, `symbol`, `side`, `order_type`, `amount_base`, `limit_price_quote_per_base`, `filled_base`, `remaining_base`, status.
- Trade: quote صریح، base quantity، execution price، gross quote، fee quote، net quote و شناسه منبع قیمت.
- Reservation: asset، amount، consumed، released، order id و idempotency key؛ برای BUY دارایی quote و برای SELL دارایی base رزرو می‌شود.
- Fee: سیاست maker/taker برای هر quote؛ نرخ فعال، precision و بازه اعتبار باید یکتا و قابل ممیزی باشد.
- Execution quote: pair، provider، bid، ask، last، observed_at، received_at، quality/status و شناسه snapshot. فقط bid/ask معتبر و تازه برای اجرا استفاده می‌شوند.

این مدل نباید بدون تطبیق نام‌ها، کلیدها، قیود و triggerهای Production به migration مستقیم تبدیل شود.

## 4) قرارداد قیمت اجرایی تومان

1. feedهای موجود فقط کاندید منبع‌اند. قیمت آخرین معامله یا mid به‌تنهایی قیمت اجرای سفارش نیست.
2. BUY با ask و SELL با bid تسویه می‌شود؛ quote باید هر دو سمت مثبت داشته باشد.
3. رکورد اجرایی باید از provider منتخب، دارای timestamp قابل اعتماد، سن حداکثری، spread سقف‌دار و انحراف سقف‌دار نسبت به مرجع مستقل باشد.
4. اگر منبع ناقص، stale، متناقض، دارای واحد نامعلوم، نماد نامعتبر یا خارج از حدود spread/deviation باشد، اجرا fail-closed است.
5. feed فاقد bid/ask (از جمله endpoint فعلی Bit24) صرفاً برای نمایش/مرجع است و واجد شرایط settlement نیست.
6. اگر چند provider واجد شرایط باشند، سیاست انتخاب باید deterministic و ثبت‌شده باشد؛ میانگین‌گیری یا fallback خاموش بدون قرارداد ممنوع است.
7. هیچ کلید provider در کلاینت یا log قرار نمی‌گیرد. خطای provider باید ساختاریافته و بدون افشای secret ثبت شود.

## 5) چرخه اتمیک سفارش

برای هر RPC و worker باید یک تراکنش واحد، با ترتیب قفل ثابت و idempotency تضمین کند:

1. احراز هویت و فعال بودن حساب؛
2. اعتبارسنجی pair فعال و تطبیق base/quote؛
3. انتخاب snapshot اجرایی تازه و کنترل side price؛
4. قفل wallet و asset balance در ترتیب واحد؛
5. محاسبه دقیق gross، fee، reserve و net با precision مجاز؛
6. ثبت/مصرف رزرو بدون امکان مصرف دوباره؛
7. درج order/trade/transaction و تغییر مانده‌ها در همان transaction؛
8. به‌روزرسانی filled/remaining و آزادسازی مازاد رزرو؛
9. ثبت منبع قیمت و شناسه اجرای یکتا برای reconciliation.

هر خطا باید کل تغییرات مالی همان fill را rollback کند. Retry باید با idempotency key همان نتیجه را برگرداند، نه معامله دوم بسازد.

### قواعد سمت معامله

- BUY Market: quote کافی شامل کارمزد رزرو/کسر شود؛ پایه به دارایی کاربر اضافه شود.
- SELL Market: پایه کافی پس از کسر رزرو بررسی شود؛ quote خالص پس از کارمزد به کیف پول اضافه شود.
- BUY Limit: quote بر اساس limit price و حداکثر کارمزد رزرو شود؛ در هر fill مصرف واقعی و مازاد آزاد شود.
- SELL Limit: base quantity رزرو شود؛ در هر fill فقط base اجراشده مصرف شود.
- Partial fill: مجموع fillها نباید از مقدار سفارش بیشتر شود؛ گردکردن هر fill باید با invariant مجموع رزرو و مبلغ نهایی سازگار باشد.
- Cancel/expiry/disable pair: فقط مانده رزرو آزاد شود؛ مقدار مصرف‌شده هرگز دوباره آزاد نشود.
- Stop-Limit و TP/SL: parent/child و رزروها باید در یک ماشین حالت و با قفل/نسخه‌بندی قابل اثبات مدیریت شوند؛ لغو هم‌زمان با trigger نباید باعث دو اجرا یا آزادسازی مضاعف شود.

## 6) دامنه اجباری تغییرات

فعال‌سازی ناقص فقط در RPC Market ممنوع است. inventory و توسعه باید حداقل این مسیرها را پوشش دهد:

- placement و execution: Market، Limit، Stop-Limit، TP/SL؛
- cancellation، expiry، disable-pair و release؛
- order_reservations، wallets، asset_balances، trades، transactions؛
- fee helper و pair constraints؛
- تمام reader/writerهای موجودی و تاریخچه، داشبورد، گزارش و API؛
- تمام workerها و Cronهای وابسته، با حفظ schedule فعلی تا طرح مهاجرت مستقل و مجاز؛
- RLS، grants، SECURITY DEFINER، search_path، triggerها و guardهای حساب غیرفعال.

## 7) ماتریس پذیرش پیش از فعال‌سازی

برای هر دو quote و هر نوع سفارش، تست واقعی روی disposable PostgreSQL منطبق با fingerprint Production الزامی است:

- BUY/SELL موفق و رد نماد/quote/pair غیرفعال؛
- stale/zero/negative/missing bid-ask، spread/deviation نامعتبر؛
- insufficient funds و موجودی رزروشده؛
- fee maker/taker، precision و گردکردن چند fill؛
- partial fill، cancel، expiry، retry و idempotency؛
- دو session هم‌زمان روی یک wallet، یک order و trigger/cancel؛
- حساب غیرفعال، RLS، grants و فراخوانی RPC با نقش‌های مختلف؛
- تطبیق مجموع wallet + asset balance + reservation + order + trade + transaction؛ اختلاف مجاز صفر؛
- regression کامل بازار USDT و تضمین عدم تغییر رفتار فعلی آن.

تست mock یا source-text به‌تنهایی مجوز مالی نیست؛ باید بدنه توابع و schema واقعی Production در fixture ایزوله بازتولید شوند.

## 8) ترتیب تحویل امن

1. ثبت fingerprint کامل و immutable از schema، توابع، triggerها، grants، RLS و تمام workerها.
2. inventory تمام reader/writerهای `balance_irr` و تعیین قرارداد واحد بدون dual-write مبهم.
3. انتخاب provider اجرایی تومان و اثبات bid/ask، freshness، spread، deviation و پوشش نمادها.
4. ساخت schema/RPC/worker جدید در disposable DB و اجرای ماتریس کامل بالا.
5. بازبینی مستقل SQL و امنیت؛ سپس ارائه migration پیشنهادی در PR جداگانه و Draft.
6. فقط پس از تأیید صریح جداگانه کاربر می‌توان درباره اجرای Production، secrets، Cron/Worker یا انتشار تصمیم گرفت.

## 9) وضعیت فعلی و کارهای مسدود

- CI exact-decimal run 4936 موفق است؛ این CI آزمون‌های موجود را پوشش می‌دهد و به‌تنهایی parity کامل موتور تومان را اثبات نمی‌کند.
- در Production فعلی pairهای فعال فقط quote=USDT دارند؛ orders/trades quote مستقل ندارند؛ conditional/stop-limit نیز قرارداد BASEUSDT دارند.
- `balance_irr` ریال است؛ `IRR` و `TOMAN/IRT` یکسان نیستند.
- `market_toman_prices` نمایشی است؛ Bit24 در endpoint فعلی bid/ask ندارد و Kifpool برای IRT مستند نشده است.
- هنوز snapshot کامل بدنه همه workerها/RPCها و تمام reader/writerهای wallet در fixture قابل‌اجرا تطبیق داده نشده است.
- بنابراین در این commit هیچ migration مالی، RPC اجرایی تومان، تغییر فرانت‌اند برای فعال‌سازی، deploy، secret، Cron یا Worker تغییر نمی‌کند.

## 10) محدوده مجوز

این سند فقط طراحی و ممیزی است. PR باید Draft و باز بماند. هیچ merge، Production write، migration، deploy یا فعال‌سازی معامله تومانی بدون تأیید صریح و جداگانه انجام نمی‌شود.
