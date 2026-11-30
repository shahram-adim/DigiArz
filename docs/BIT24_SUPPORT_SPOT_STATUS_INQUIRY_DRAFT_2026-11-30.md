# Bit24 technical support inquiry — draft only

**Status:** Prepared for owner review. Not sent.

Subject: Clarification of read-only Spot market status in the documented v2 markets API

Hello Bit24 Technical Support,

We are integrating the publicly documented market catalog endpoint:

`GET /pro/capi/v2/markets`

The current documentation describes market identity fields and includes `margin_order_status` and `bot_order_status`, but we could not find a documented field that unambiguously represents whether Spot trading is enabled for each market.

Could you please clarify:

1. Does the documented v2 market response contain a field that explicitly indicates Spot trading is enabled for a market? If yes, please provide its exact field name, type, and meaning.
2. Is `is_active` in `markets[]` returned by `GET /asset/capi/v1/wallet/assets` specifically the Spot-market availability flag, or does it represent a different asset/wallet status?
3. Is there a documented, read-only market-catalog endpoint that returns market symbol, base/quote assets, and explicit Spot availability without returning account balances, available balances, or open-order amounts?
4. If the v2 endpoint is the correct route, could you provide a sanitized example response for one active Spot market and one inactive/non-Spot market, with all account/user identifiers removed?

We do not need wallet balances, user-specific data, order history, or trading permissions. The integration is intended only to discover public market metadata and will keep a market inactive unless Spot availability is explicitly confirmed.

Thank you.

---

## Integration acceptance criteria
- A written definition of the Spot status field.
- Exact JSON path and primitive type.
- Sanitized positive and negative examples.
- Confirmation that the endpoint is read-only and does not expose account-specific balances.
- No API key or account credential should be shared in a public issue or source repository. If authentication is required, the owner will configure the secret directly in the secure GitHub/Supabase secret store.
