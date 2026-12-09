# Provider API response tracker — DigiArz

Last reviewed: 2026-12-09  
Scope: read-only public market-data discovery only. This tracker does not authorize API calls, credential creation, polling, redistribution, production changes, or trading.

## Current status

| Provider | Official contact route | Inquiry draft | Sent? | Ticket/reference | Status |
|---|---|---|---|---|---|
| Kifpool (کیف پول من) | https://kifpool.me/support | [Provider-specific inquiry](PROVIDER_SPECIFIC_API_INQUIRIES_2026-12-09.md#1-کیف-پول-من-kifpool) | No | Not received | HOLD — awaiting manual submission |
| Bit24 (بیت ۲۴) | Support@bit24.cash | [Provider-specific inquiry](PROVIDER_SPECIFIC_API_INQUIRIES_2026-12-09.md#2-بیت-۲۴-bit24) | No | Not received | HOLD — awaiting manual submission |
| Tabdeal (تبدیل) | info@tabdeal.org / https://tabdeal.org/contact-us | [Provider-specific inquiry](PROVIDER_SPECIFIC_API_INQUIRIES_2026-12-09.md#3-تبدیل-tabdeal) | No | Not received | HOLD — awaiting manual submission |

## Per-provider submission record

Fill only after an actual submission. Never infer a sent date or ticket number.

### Kifpool
- Sent date/time (timezone):
- Channel (support chat / ticket):
- Ticket/reference:
- Exact message version:
- Acknowledgement date:
- Technical response date:
- Follow-up due (3 business days after submission):
- Escalation due (5 business days after first follow-up):
- Evidence links/files:
- Data-use permission (explicit written confirmation required):
- Decision: HOLD / DOCUMENTATION ONLY / READY FOR TECHNICAL REVIEW
- Reviewer notes:

### Bit24
- Sent date/time (timezone):
- Channel (email / official support):
- Ticket/reference:
- Exact message version:
- Acknowledgement date:
- Technical response date:
- Follow-up due (3 business days after submission):
- Escalation due (5 business days after first follow-up):
- Evidence links/files:
- Data-use permission (explicit written confirmation required):
- Decision: HOLD / DOCUMENTATION ONLY / READY FOR TECHNICAL REVIEW
- Reviewer notes:

### Tabdeal
- Sent date/time (timezone):
- Channel (email / official chat):
- Ticket/reference:
- Exact message version:
- Acknowledgement date:
- Technical response date:
- Follow-up due (3 business days after submission):
- Escalation due (5 business days after first follow-up):
- Evidence links/files:
- Data-use permission (explicit written confirmation required):
- Decision: HOLD / DOCUMENTATION ONLY / READY FOR TECHNICAL REVIEW
- Reviewer notes:

## Ready-to-send follow-up templates

Use only after the original request was actually submitted and the stated interval has elapsed. Replace bracketed fields with real values; do not fabricate ticket IDs or dates.

### First follow-up — after 3 business days without acknowledgement

سلام، وقت بخیر.

پیرو درخواست فنی ارسال‌شده در تاریخ [تاریخ واقعی ارسال] با موضوع «مستندات رسمی API عمومی بازار و Order Book برای DigiArz»، خواهشمندیم دریافت درخواست را تأیید و در صورت امکان شماره پیگیری را اعلام فرمایید.

موضوع صرفاً بررسی اتصال read-only داده‌های عمومی بازار برای شبیه‌ساز آزمایشی است و هیچ دسترسی ثبت سفارش یا عملیات مالی درخواست نشده است. لطفاً درخواست را به تیم فنی API/Market Data ارجاع دهید.

با سپاس  
تیم DigiArz

### Technical escalation — after a further 5 business days without substantive response

سلام، وقت بخیر.

پیرو درخواست مورخ [تاریخ] و پیگیری مورخ [تاریخ]، هنوز پاسخ فنی یا مستندات رسمی دریافت نکرده‌ایم. لطفاً موضوع را به مسئول فنی API/Market Data ارجاع دهید و وضعیت بررسی یا زمان تقریبی پاسخ را اعلام کنید.

برای جلوگیری از هرگونه برداشت نادرست، تا زمان دریافت مستندات معتبر و مجوز کتبی استفاده از داده، هیچ اتصال یا جمع‌آوری خودکار داده‌ای فعال نخواهد شد. درخواست ما صرفاً read-only است و شامل ثبت سفارش یا دسترسی مالی نیست.

با احترام  
تیم DigiArz

## Evidence acceptance gate

A provider may move beyond HOLD only after the evidence is reviewed. Required evidence:

- Official REST depth snapshot endpoint and complete schema.
- Official WebSocket depth endpoint and subscription schema.
- Snapshot/delta synchronization procedure and reconnect behavior.
- Provider-confirmed sequence continuity, gap detection, replay and reset semantics.
- Exchange event timestamp semantics and precision.
- Rate limits, connection limits and public access requirements.
- Official market metadata and tradability filters.
- Explicit written permission for automated read-only collection and DigiArz display/redistribution, including attribution requirements.
- Sanitized snapshot plus at least two consecutive stream updates.

Decision rules:
- No acknowledgement or no technical evidence: **HOLD**.
- Incomplete depth/sequence/synchronization evidence: **DOCUMENTATION ONLY**; no live depth adapter.
- Complete evidence but no written data-use permission: **HOLD**.
- Complete provider-authoritative evidence and explicit permission: propose a separate fixture-backed adapter plan for review; do not activate automatically.

## Safety boundary

- Do not request, store, or send trading credentials or API keys for this discovery phase.
- Do not create provider API keys or change account permissions.
- Do not call provider endpoints until a separately reviewed and approved read-only test plan exists.
- Do not activate pairs based on ticker/listing presence alone.
- No Production database, migration, Auth, Cron, worker, order-engine, deployment, or merge changes are authorized by this tracker.
