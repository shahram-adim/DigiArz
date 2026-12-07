# Kifpool stale order-book triage — 2026-12-07

## Scope and policy

Read-only analysis of the archived `kifpool-venue-preflight` artifact from workflow run `47890125375`, generated at `2026-12-07T18:26:09.087Z`. The 60-second provider-timestamp freshness gate is unchanged. This report does not authorize pair activation, execution, database writes, migrations, deployment, or order-engine changes.

## Verified counts

- Candidate identities: 727 unique, 0 rejected as ambiguous/invalid.
- Matched venue rows: 916 (Gate.io 645, KuCoin 271).
- Active markets with positive two-sided books: 915.
- Fresh timestamp books / preflight passes: 776.
- Gate.io: 645 rows; 644 active with two-sided books; 505 fresh/pass; 139 active rows failed only the timestamp freshness gate; 1 inactive ACE row had no order book.
- KuCoin: 271 rows; all 271 fresh/pass.
- Minimum-rule metadata and execution increments were known for all 916 rows.

The previous high-level count of 139 stale rows should be read as **139 active Gate.io books failing the freshness threshold**, plus **one inactive ACE market** that also has no timestamp/book. Thus there are 140 non-passing Gate.io rows, not 140 stale active books.

## Active Gate.io symbols failing the 60-second freshness gate

AART, AE, ALA, ALCX, ALKIMI, ATA, AURA, AVL, AVT, BATCH, BCUT, BDG, BDX, BPT, BRN, BTRST, BUSY, CAGA, CERE, CESS, CLND, CRU, CWAR, CYRUS, DBC, DELABS, DESO, DHV, DIN, DMTR, DPR, DUCK, DYOR, EDGE, ELF, EMC, ES, EZSWAP, FIRE, FOREX, GAMES, GATA, GHST, GMRX, GO4, GOG, GXE, HAHA, HIBS, HNB, HOLD, HPP, HTM, INTER, JFI, JOC, KDA, KILO, KITEAI, KZEN, LIME, LINGO, LOGT, LWP, MAK, MATCH, MATH, MBX, MTV, MVL, MVRK, NAFT, NAP, NAWS, NCN, NEKO, NETT, NEURO, NIKO, NOOT, NSDX, NUX, O4DX, OAS, OG, ORION, ORO, ORT, PINE, PINGO, PIPE, POOL, PYM, QKA, QUICK, RECT, REVU, RFRM, RZTO, SAUBER, SCIHUB, SGR, SHFT, SPA, SPELLFIRE, SPO, SPURS, SSG, ST, STIK, STREAM, SWAN, TALENT, TAUR, TNK, TRCL, TRWA, TURT, TYCOON, VERT, VPR, WALLET, WELL3, WRX, WSB, WZRD, XAVA, XCV, XELS, XGN, XPRT, XSEED, XTAG, YCT, YFII, ZKL, ZLW, ZSC, ZYRA.

## Triage interpretation

- These 139 markets had positive two-sided books and known minimum/step metadata, but the provider's order-book timestamp was older than 60 seconds at capture. This is a freshness failure, not proof that the market is delisted or non-tradable.
- 40 of the 139 were only modestly beyond the threshold (at most 120 seconds old); 13 were older than one hour. Re-querying a current order book is the appropriate next diagnostic, not weakening the freshness rule.
- ACE was inactive and had no order book; keep it excluded pending a fresh venue-symbol check.
- No provider errors were recorded in the artifact.

## Next safe action

Run a fresh read-only venue preflight for these 140 rows (or rerun the existing preflight job) and compare timestamps, market status, and order-book depth. Keep the 60-second gate. Do not activate any pair based on this report alone.


## Snapshot reconciliation addendum — 2026-12-07 18:30 UTC

This document's original counts describe the earlier artifact from 18:26:09 UTC and are superseded for current snapshot reporting by [the 18:30 UTC refresh](kifpool-venue-preflight-refresh-2026-12-07-1830-utc.md).

- Earlier snapshot: 776 passes; 139 active Gate.io stale books; 1 inactive ACE row.
- 18:30 UTC refresh: 774 passes; 141 active Gate.io stale books; 1 inactive ACE row.
- Therefore the current non-passing total is 142 Gate.io rows, comprising 141 stale active books plus inactive ACE. Do not describe all 142 as stale active books.
- The 60-second freshness threshold is unchanged. These are point-in-time observations; no pair activation or Production action is authorized.
