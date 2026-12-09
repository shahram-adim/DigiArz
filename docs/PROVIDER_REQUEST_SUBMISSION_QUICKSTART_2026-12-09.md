# DigiArz — provider inquiry submission quickstart

Date: 2026-12-09  
Purpose: manually submit the already-prepared read-only market-data inquiries to Kifpool, Bit24 and Tabdeal.

## Copy-ready inquiry texts

Open the provider-specific messages and copy only the relevant provider section:
- [Kifpool, Bit24 and Tabdeal inquiry drafts](PROVIDER_SPECIFIC_API_INQUIRIES_2026-12-09.md)
- [Response tracker and follow-up templates](PROVIDER_API_RESPONSE_TRACKER_2026-12-09.md)

Do not mark any request as sent until the provider's support channel confirms submission or issues a ticket/reference.

## Official submission routes

| Provider | Route | What to do |
|---|---|---|
| Kifpool (کیف پول من) | https://kifpool.me/support | Open official support chat or ticket; paste the Kifpool inquiry; save the ticket/reference. |
| Bit24 (بیت۲۴) | Support@bit24.cash | Send the Bit24 inquiry by email; retain the sent message and any reply. |
| Tabdeal (تبدیل) | info@tabdeal.org or https://tabdeal.org/contact-us | Send the Tabdeal inquiry by email or official contact route; retain the ticket/reference. |

## Submission checklist

For each provider:
1. Open the official route above.
2. Copy the matching inquiry from the linked inquiry document.
3. Submit without attaching credentials, API keys, passwords, account IDs, or private account data.
4. Save the actual submission date/time and ticket/reference.
5. Update the matching section in the response tracker; set Sent? to Yes only after actual submission.
6. Keep the provider at HOLD until official technical evidence and explicit written data-use permission are reviewed.

## Requested scope — read-only only

Ask for public REST order-book snapshot and schema, WebSocket depth subscription and schema, snapshot/delta synchronization, sequence and timestamp semantics, rate/connection limits, official market metadata, sanitized examples, and explicit permission for automated read-only collection and DigiArz display/redistribution.

Do not request or grant trading permissions. Do not create API keys. Do not test endpoints until a separate read-only test plan is reviewed and approved.

## Follow-up schedule

- First follow-up: after 3 business days without acknowledgement.
- Technical escalation: after a further 5 business days without substantive response.
- Use the exact templates in the response tracker. Calculate dates from the real submission date; never pre-fill or invent dates/ticket numbers.

## Current truth

At document creation, none of the three inquiries is recorded as sent. This guide prepares the manual handoff only; it does not send messages or change provider accounts, DigiArz Production, migrations, Auth, Cron, workers, order engine, deployment, or merge state.
