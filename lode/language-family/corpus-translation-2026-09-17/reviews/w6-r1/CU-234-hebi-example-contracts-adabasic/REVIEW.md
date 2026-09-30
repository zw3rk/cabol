# REVIEW — CU-234-hebi-example-contracts × adabasic (W6 round 1)

**Verdict: ACCEPT** (accepted-pending-route per plan A5/A6 — the pre-lock route
rejects the locked-surface `TARGET` spelling; rejection reproduced and logged).

**a6_confirmed: true** — every locked-surface form in the artifact is
fixture/Phase-8/style-guide sanctioned, and the parse failure is reproduced
below and logged in the unit's VERIFICATION.md.

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-30. **Campaign base:** 2c2700dcc4b9612dab5bc1fb2b9c91c36f.
- **Wave/round:** W6 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.abas`
  — sha256 `d861ef54b94af0e78626c16652405b560ba317985ebd192564733e0900839032`
  (verified this session, matches the ask).
- **Source of record:** OpShin/hebi `c598196f2d20b5a053d1a0dedd7e551d74299cac`,
  `examples/smart_contracts/marketplace.py` — sha256
  `ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe`
  (verified this session, matches the ask, the artifact header line 6, and
  SOURCE.md line 9). Read in full (70 lines); never executed.
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes). Bias control per plan §9: SOURCE.md/LIMITATIONS.md claims were
  audited against reality and none credited as proof; the translator's
  self-report was not in the repo and was not reconstructed.

Scope note: the ask's generic W6 rubric boilerplate describes Marlowe-yaml
sources; this row's actual source of record (given in the ask itself) is the
OpShin/hebi Python validator above, and fidelity was judged against that pinned
file — no conflict arose in practice.

---

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `marketplace.py` traces to the artifact or to a
recorded limitation. Source line cites below verified against the file read this
session.

| Source element (verified) | Artifact rendering | Record |
|---|---|---|
| Listing datum `price: int / vendor: Address / owner: PubKeyHash` (:4-11) | `USES ListingDatumV1` + `DIM Listing AS ListingDatum = Ctx.Datum` (.abas:87, 94); shape stated in header (:66-71) | Price/Vendor decoded-but-unread disclosed, LIMITATIONS.md:37 |
| Typed entry params `validator(datum: Listing, redeemer: ListingAction, context)` (:55) | DIM decode before any policy statement (.abas:91-94) | header :45-48; LIMITATIONS.md:26 (decode conformance only, matches the no-`check_integrity` hebi revision) |
| `isinstance(purpose, Spending)` gate / else `assert False "Wrong script purpose"` (:58, :68-69) | `SPENDING CONTEXT Ctx` purpose-fixed context line (.abas:90) | header :43-44, :82-83 |
| `resolve_spent_utxo` (:59; hebi `prelude.py:60-62`) | the SPENDING CONTEXT binding (LD-A3) | header :27-29 — prelude lines verified by read |
| `check_single_utxo_spent` count==1 guard (:39-48, applied :61) | dropped on both legs | LIMITATIONS.md:34 + net-relation sentences |
| Buy → `check_paid` outputs≥price at vendor (:29-36, applied :62-63) | `REJECT "buy payment cannot be verified"` (.abas:102) — ABA-22(b) fail-closed | LIMITATIONS.md:33; strictly-stronger stated |
| Unlist → `check_owner_signed` owner ∈ signatories (:51-52, applied :65) | `REQUIRE Listing.Owner IN Ctx.Signers` (.abas:106) + `ACCEPT` | direct trace; ABA-15 |
| else `assert False "Wrong redeemer"` (:66-67) | `CASE ELSE REJECT "unsupported redeemer"` (.abas:108-111) | header :52-53, :81-83 |
| Net acceptance relation | neither weaker nor stronger; Buy strictly stronger, Unlist strictly weaker | header :76-83; LIMITATIONS.md:33-34 — ABA-22's required sentence present and, on my own reading of the source, correct |

Independent cross-check run this session: `diff` of the opshin sibling
(OpShin/opshin `870817746fec`, `examples/smart_contracts/marketplace.py`)
against the hebi pin confirms every hebi-specific claim in the header — hebi
takes typed `datum`/`redeemer` parameters, imports no
`opshin.std.integrity.check_integrity` and calls none, uses `any`/`sum`
comprehensions where opshin used `for` loops, and carries the "Wrong script
purpose" arm as an explicit else at :68-69. The "diff-verified this session"
claims (header :39-41; LIMITATIONS.md:35) are true.

No silent simplification found; no purpose swap (single-purpose spending
validator; the row pins one file, and the header :14-19 discloses that the
collection's other example contracts are outside the pinned path).

## Class 2 — Surface legality (blocking): PASS

Code-token census (non-comment lines, .abas:85-114): `CONTRACT` / `TARGET
PlutusV3` / `USES` / `VALIDATOR` / `SPENDING CONTEXT Ctx` / `DIM … AS … =
Ctx.Datum` / `SELECT CASE REDEEMER` / `CASE` / `CASE ELSE` / `REJECT "…"` /
`REQUIRE … IN Ctx.Signers` / `ACCEPT` / `END SELECT|VALIDATOR|CONTRACT`. Each is
sanctioned: fixture `test/family/locked_fc01/family_vesting_claim.abas:1-15`
(sha256 re-verified `964b9604…`, matches the style-guide pin); `SELECT CASE
REDEEMER`/`CASE`/`CASE ELSE`/quoted `REJECT` per LD-A4 (grounded in the Phase 8
HTML — `SELECT CASE REDEEMER` present there); `REQUIRE … IN Ctx.Signers` per
fixture:10 + ABA-15. No invented syntax, no pre-lock forms (`Cardano.PlutusV3`,
`WITH`, `MATCH/WHEN`, `TRANSACTION_*` builtins, `CONST` literals all absent),
no cross-language leakage (`*>`, `REM` misuse, karda/cardalog forms absent).
`USES ListingDatumV1` is the campaign datum-module stand-in with exact fixture
parity (fixture's own `VestingDatumV1` also resolves to no schema product at
this base — grep of `src/**/*.ml` for either name returns nothing), identical
to accepted CU-105:61, and disclosed (LIMITATIONS.md:36). Bare `CASE Buy` /
`CASE Unlist` labels are the LD-A4 shape (ABA-20 row 2), disclosed in
LIMITATIONS.md:43.

## Class 3 — Idiomaticity (quality): PASS

Follows the fixture's layout and the accepted CU-105 sibling shape nearly
verbatim: `CONTRACT FamilyHebiMarketplace` (ABA-01/17 `Family<Unit><Phrase>`),
one validator, 4-space indents, apostrophe rationale comments at the statements
they explain (ABA-10/18), `REJECT` messages in the sanctioned style (ABA-06),
one `REQUIRE` per condition (ABA-10). Zero tab characters (BSD-safe scan).
Naming (`VALIDATOR Marketplace`, local `Listing`, fields `Owner`) is
byte-conservative relative to accepted CU-105:63/68/80. Two notes, neither a
deviation from accepted precedent (see Findings 2-3).

## Class 4 — Honesty (blocking): PASS

Claims audited against reality, none credited as proof:
- Source sha256 match — re-verified by `shasum -a 256` (output above). TRUE.
- "no check_integrity … diff-verified this session against OpShin/opshin 8708177"
  (SOURCE.md:32, header :39-41, LIMITATIONS.md:35) — re-verified by my own
  diff. TRUE.
- "hebi prelude.py:60-62 matches the purpose's tx_out_ref" (header :28-29) —
  verified by read: `resolve_spent_utxo` occupies exactly prelude.py:60-62.
  TRUE.
- "Price and Vendor … decoded but never read" (LIMITATIONS.md:37) — verified:
  the only datum field read in the code block is `Listing.Owner` (.abas:106).
  TRUE.
- "No time fence exists in the source" (LIMITATIONS.md:38) — verified: no time
  identifier in marketplace.py. TRUE.
- Token census / zero tabs (LIMITATIONS.md:43) — reproduced. TRUE.
- "Parse route not run by this lane" (LIMITATIONS.md:40) — consistent with the
  controller-owned VERIFICATION.md record; nothing overstated.
- CU-105/CU-094/CU-231/232/233 referenced as precedents — all exist in
  `examples/corpus-idiomatic/cardano-2026-08-29/` (verified by ls). TRUE.
- Bonus audit of a sibling-language claim in SOURCE.md:20 (cabol artifact
  "194 lines, sha256 f68e46a9…") — `shasum -a 256` of the CU-234 `.cabol`
  returns `f68e46a95d1ff7e235e5299d9377b97c61b368bd964ce2b897d14e7ed901f0b1`
  and `wc -l` returns 194. TRUE (noted for the cabol reviewer; outside this
  ask's artifact).
- VERIFICATION.md adabasic block (exit 1, parse-rejected-route-prelock,
  diagnostic `…abas:86:1: [ABAS-E2101] TARGET requires a dotted target na`) —
  reproduced exactly this session (full message "…dotted target name"; the
  recorded line truncates at 80 chars, same truncation the ask quotes). Not
  fabricated.

## Class 5 — License/provenance (blocking): PASS

Header (.abas:1-12) carries all required fields with values matching the
campaign record exactly: unit-id CU-234-hebi-example-contracts, corpus-row
CC-0234, source-repo OpShin/hebi, source-commit
c598196f2d20b5a053d1a0dedd7e551d74299cac, source-path
examples/smart_contracts/marketplace.py, source-sha256 (verified), license MIT
(matches corpus row), purpose spending, base-commit 2c2700dcc…, date 2026-09-30,
lane w6-cu-0234-adabasic. `reviewer: queued` is correct — this is round 1, no
earlier review round on this artifact (ABA-24(1): lanes never self-fill).
Lane id matches every adabasic sibling in the wave (CU-231/232/233) and the
accepted W2 precedent CU-105 (`w2-cu-105-adabasic`); see Finding 2.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. Reproduced this
session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.abas:86:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Line 86 is `TARGET PlutusV3` — the fixture's own spelling
(family_vesting_claim.abas:2); the pre-lock route demands a dotted target. This
is the canonical accepted-pending-route evidence pattern (rubric §5), not a
defect. No `dune`/`make` was run (forbidden by the ask); the prebuilt snapshot
binary the ask names was used.

---

## Findings (all non-blocking; none requires a revise round)

1. **LIMITATIONS.md:39 counts "the collection's other eight example files".**
   The directory holds 9 files; besides `marketplace.py` there are 7 example
   contracts (`always_true.py, assert_sum.py, dual_use.py, gift.py,
   parameterized.py, simple_script.py, wrapped_token.py` — exactly the set the
   artifact header :17-19 names) plus `__init__.py`. "Eight" is correct only if
   the package marker is counted. Trivial count imprecision in the
   controller-assembled companion, in the over-disclosure direction; the
   artifact's own disclosure is exact. Controller may fix the word; no artifact
   change.
2. **Lane id `w6-cu-0234-adabasic` vs ABA-24(2)'s `wave-<unit-slug>-adabasic`
   example spelling.** The artifact matches the uniform accepted campaign
   practice (CU-105 `w2-cu-105-adabasic`, CU-230 `w5-cu-0230-adabasic`,
   CU-231/232/233 `w6-cu-023N-adabasic` — all verified by grep this session),
   so it deviates from no accepted precedent; the tension is between the style
   guide's example and wave-wide practice, a controller normalization topic
   (the cabol section of this unit's LIMITATIONS.md:18 flags the same for its
   lane). No artifact change.
3. **Header line 6 (source-sha256) is 81 columns.** No adabasic rule imposes a
   column limit (ABA-18 governs comment form/statement-per-line/indent only;
   the col-72 law is cabol's CBL rule); the line is comment-only and
   byte-identical in shape to accepted CU-105:6. No action.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `d861ef54b94af0e78626c16652405b560ba317985ebd192564733e0900839032` (matches ask).
2. `shasum -a 256` corpus source → `ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe` (matches ask/header/SOURCE.md).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide pin).
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `[ABAS-E2101] TARGET requires a dotted target name` at 86:1 (reproduces VERIFICATION.md).
5. Full read of `marketplace.py` (70 lines) and line-cite verification of every header/LIMITATIONS reference (:4-11, :7, :9, :11, :14-17, :20-23, :26, :29-36, :31-36, :33-34, :39-48, :41-47, :51-52, :55, :58-63, :65-69).
6. `diff` OpShin/opshin 870817746fec vs OpShin/hebi c598196f2d20 marketplace.py → confirms typed entry params, zero `check_integrity`, `any`/`sum` vs `for`, else-arm placement.
7. `sed -n '55,70p' hebi/prelude.py` → `resolve_spent_utxo` at exactly :60-62.
8. `ls` hebi `examples/smart_contracts/` → 9 files (7 other example contracts + `__init__.py`).
9. Tab scan (`LC_ALL=C grep` literal tab) → zero matches; `awk` line lengths → max 81 (line 6 only).
10. Code-token census (`grep -v "^'"` non-comment lines) → sanctioned forms only.
11. Sibling header scan: `grep "' lane:\|' reviewer:\|' date:"` over CU-230/231/232/233/234 `.abas` → uniform `wN-cu-0NNN-adabasic` + `reviewer: queued`.
12. `grep` Phase 8 HTML for `SELECT CASE REDEEMER` → present (LD-A4 grounding).
13. `grep -rn "ListingDatumV1\|VestingDatumV1" --include="*.ml" src/` → no schema product at base (stand-in claim accurate, fixture parity exact).
14. `shasum -a 256` + `wc -l` on CU-234 `.cabol` and `shasum -a 256` on CU-105 `.abas` → SOURCE.md:20's f68e46a9…/194-line claim TRUE; precedent file pinned at 95852277….

## What I did NOT check

- `dune exec adabasic -- parse` itself (dune/make forbidden by the ask); I used
  the ask-named prebuilt `_build/install/default/bin/adabasic` — same binary
  path VERIFICATION.md names as its snapshot.
- Campaign ledgers (`units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
  `campaign.lock.json`, `catalogue-map.jsonl`, `STATUS.md`) — never read,
  per the hard laws; the lane-id-to-coverage match was therefore judged only
  against sibling artifacts.
- The four sibling-language artifacts in this unit (.cabol/.pascard/.karda/
  .clog) — outside this ask's scope.
- Unfalsifiable process claims (that the lane read authorities "before
  writing"); credited as no proof per bias control — the verifiable substance
  behind them was re-checked instead.
- Whether a `ListingDatumV1` schema product will eventually be provisioned —
  controller-owned by design; judged only for disclosure accuracy at this base.

Verdict law applied: zero blocking findings across all six classes → **ACCEPT**,
recording as **accepted-pending-route** (a6_confirmed, route rejects the locked
surface at the base pin).
