# REVIEW — CU-234-hebi-example-contracts × cabol (W6 round 1)

**Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock route rejects — plan §8 A6 / rubric §5)
**Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30; campaign base 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W6 review round 1 (campaign plan T-21).
**Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.cabol (194 lines)
**Source of record:** OpShin/hebi @ c598196f2d20b5a053d1a0dedd7e551d74299cac, examples/smart_contracts/marketplace.py (read in full this session)

## Verdict header

```
unit_id: CU-234-hebi-example-contracts   language: cabol   verdict: ACCEPT (accepted-pending-route)
a6_confirmed: true   round: W6-r1   reviewer: GLM-5.3
```

Zero blocking findings across all six rubric classes; one non-blocking observation recorded below (O-1). The artifact may be recorded accepted-pending-route in review-log.jsonl (A12) and its coverage row set (A11).

## Class 1 — Fidelity (blocking): PASS

Source read in full (70 lines, sha256 verified below). Every policy element of `marketplace.py` is traced in the artifact or recorded as a gap in LIMITATIONS.md §cabol:

| Source element | marketplace.py | Artifact | Status |
|---|---|---|---|
| Listing datum price/vendor/owner, Constr 0, 3 positional fields | 4-11 | `.cabol:146-154` (`LISTING-DATUM USAGE DATA TAG 0 OPTIONAL`; `PRICE USAGE INTEGER`; `VENDOR USAGE DATA TAG 0` + opaque children; `OWNER PIC X(28) USAGE PAYMENT-KEY-HASH`) | traced |
| Redeemer union Buy=Constr 0 [] / Unlist=Constr 1 [] | 14-26 | `.cabol:167-188` `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()` / `WHEN OTHER` | traced |
| `else: assert False, "Wrong redeemer"` | 66-67 | `.cabol:188` `REJECT BECAUSE "WRONG REDEEMER"` | traced |
| Spending-purpose gate | 58, 68-69 | `SPENDING-INFO USAGE DATA TAG 1` (`.cabol:141`); banner lines 77-80 record the else as the decode reject of a non-spending purpose | traced (disclosed mapping) |
| `check_owner_signed` (Unlist leg) | 51-52, 65 | `.cabol:183-184` `VALIDATE SIGNATURE OF OWNER OF LISTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` | traced |
| `check_paid` (Buy leg: some output ≥ price lovelace to vendor) | 29-36, 63 | inexpressible → fail-closed `REJECT BECAUSE "VENDOR PAYMENT CHECK NOT EXPRESSIBLE"` (`.cabol:176-177`), CBL-28 rung (b) | recorded gap |
| `check_single_utxo_spent` (count == 1 own-address inputs) | 39-48, 61 | inexpressible, guard lost on both legs; exact weaker-edge stated | recorded gap |
| Typed datum parameter (hebi-specific) | 55 | `.cabol:166` `IF LISTING-DATUM IS NOT OMITTED` … `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (`.cabol:192`) | traced |
| Net acceptance relation | — | banner lines 98-109 + LIMITATIONS §cabol: "neither weaker nor stronger overall; Buy strictly stronger; Unlist exact modulo the lost count==1 guard; decode pins reject-only" | recorded (CBL-28 sentence present) |

Purpose preserved (A9): spending, per header `* purpose: spending` (line 8) and the TAG 1 declaration; matches the ask's row purpose. No silent simplification found. The V2→V3 boundary adaptation (source authored against `hebi.ledger.api_v2`) is disclosed in-banner (lines 52-67) and in LIMITATIONS; the coincidence claim "signatories at position 8 in both shapes" is true — counted this session: V2 TxInfo (api_v2.py:450-462) inputs..valid_range = 0-7, signatories = 8; V3 locked layout (LD-C3, LOCK:12-29) identical through position 8.

## Class 2 — Surface legality (blocking): PASS

Every form sanctioned by LOCK (byte-locked anchor, sha256 re-verified below), the Phase 8 authority, and the style guide:

- Tagged LINKAGE `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` — LOCK:10-11; the parse failure I reproduced is at exactly this form (line 118 col 36, `Unknown keyword '0'`), the same rejection LOCK itself receives at its 10:36 per the style-guide A6 caveat.
- Sixteen TxInfo positions all present with `FILLER USAGE DATA. *>` skips — LOCK:12-29 byte-identical layout; LD-C3: "Plutus V3 TxInfo has sixteen fields. All sixteen positions appear above… A repeated FILLER USAGE DATA checks only that one position contains some Plutus Data." SIGNATORY at position 8 with `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` — LOCK:20-22. TIME-RANGE as FILLER is the sanctioned skip for an unused position (source has no time policy); disclosed in LIMITATIONS.
- `02 REDEEMER USAGE DATA.` — LOCK:31. `SPENDING-INFO USAGE DATA TAG 1` / `SPENDING-REF USAGE DATA TAG 0` / `04 TX-ID PIC X(32) USAGE BYTE-STRING` / `04 TX-INDEX USAGE INTEGER` — LOCK:34-37 + LD-C3 ("TAG 0 therefore belongs on SPENDING-REF, while TX-ID is a 32-byte leaf").
- `LISTING-DATUM USAGE DATA TAG 0 OPTIONAL` with nested 04/05 group — LOCK:40-43 pattern; LD-C3: "levels 02 through 49… state nesting"; `USAGE INTEGER` appears in LOCK:37.
- `EVALUATE MATCHING … WHEN CONSTR n () … WHEN OTHER … END-EVALUATE` — CBL-15 / FC05:68-88; empty binds for nullary constructors identical to accepted CU-105:138,148. Exact-arity decode is authority semantics (LD-C3: "The direct children of each tagged group also state its exact arity. Missing and extra fields reject.").
- `VALIDATE SIGNATURE OF OWNER OF LISTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` — LOCK:48-49 qualified form verbatim modulo field names (CBL-12/CBL-17).
- `IF … IS NOT OMITTED … ELSE REJECT BECAUSE … END-IF` — LOCK:47-55 (identical reject literal "SPENDING DATUM IS REQUIRED").
- No `SCRIPT-PURPOSE.` on the tagged-LINKAGE artifact — CBL-04 locked-surface exception; purpose stated in the banner instead. No `PROGRAM-ID`/`REMARKS`/`FILE SECTION`/`TRANSACTION SECTION`/`GO TO`/`STOP RUN`/`COPY`/imports/embedded UPLC (grep clean; the only `==` hit, line 104, is inside a column-7 comment quoting the source's Python `count == 1` guard — same as accepted CU-105:78-79). No cross-language leakage.

## Class 3 — Idiomaticity (quality): PASS

Reads like the LOCK/FC05 family: documented banner with numbered policy grounding, verb-noun paragraph `VALIDATE-MARKETPLACE.` (CBL-20, CU-105:128), three distinct REJECT reason literals (CBL-07), `*>` inline tails on FILLERs (CBL-23), qualified `OF` access (CBL-12). `CONTRACT-ID. CU-234-HEBI-MARKETPLACE.` derives from the unit id per CBL-20 and matches the accepted CU-105-MARKETPLACE precedent shape. Lane id `wave-cu-234-hebi-example-contracts-cabol` follows CBL-30(2) `wave-<unit-slug>-cabol` and sibling CU-231's form (CU-232/233's short `w6-cu-NNNN-cabol` are the deviations from the written rule; no justification obligation attaches to the rule-conformant spelling). No non-idiomatic-but-legal construct found requiring a rewrite suggestion.

**O-1 (non-blocking observation):** banner line 6 (source-sha256) is 87 columns, past the traditional col-72 ceiling. CBL-02 as written locks Area A/B and comment col 7 only — no comment-width rule — the exceed is comment-only, disclosed in LIMITATIONS §cabol, and byte-identical in length and kind to accepted CU-105:6 (both len 87, verified by awk this session). Recorded for the controller's attention; no correction required.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md §cabol audited; none overstated, none fabricated:

- Artifact sha256 `f68e46a9…010f0b1` — reproduced by `shasum -a 256` (matches ask). Source sha256 `ebaae625…04ebe` — reproduced by `shasum -a 256` on the corpus copy (matches ask and header).
- "194 lines" (SOURCE.md §cabol) — `grep -c ""` = 194. ✓
- All hebi file:line cites verified by grep in the pinned corpus tree: `hebi/prelude.py:60` `def resolve_spent_utxo`; `hebi/ledger/api_v2.py:76` `PubKeyHash = bytes`; `:165` `class Address` with `:170-171` payment/staking credentials; `:423,:429` `Spending` `CONSTR_ID = 1`; `:450` `TxInfo` (12 fields, signatories `:464` at position 8); `:471` `ScriptContext`; `prelude.py:2` `from hebi.ledger.api_v2 import *`. ✓
- "No check_integrity in the pinned hebi tree/marketplace" — grep of marketplace.py returns nothing (the hebi↔opshin distinction the banner draws is real). ✓
- "LINKAGE signature-identical and PROCEDURE skeleton line-identical to accepted CU-105" — verified by diff: the LINKAGE block (CU-234:115-156 vs CU-105:86-127) differs only in one provenance comment (hebi api_v2 vs opshin api_v3 cite); the PROCEDURE block differs only in comment line-citations and the closing CONTRACT-ID. Code statements are line-identical. ✓
- "Banner line 6 … identical to accepted CU-105:6" — both length 87. ✓
- Posture claims match the code: ACCEPT (`.cabol:190`) is reachable only through the Unlist arm (Buy arm REJECTs at :176-177; WHEN OTHER REJECTs at :188), i.e. every Buy rejects — exactly the stated "Buy strictly stronger" relation.
- VERIFICATION.md parse evidence — reproduced exactly (see Class 6). The controller-assembly provenance of SOURCE.md/LIMITATIONS.md is stated in those files and is consistent with what I found.

## Class 5 — License/provenance (blocking): PASS

Header (`.cabol:1-12`) carries all A1 fields: unit-id, corpus-row CC-0234, source-repo OpShin/hebi, source-commit c598196f2d20b5a053d1a0dedd7e551d74299cac (matches ask), source-path, source-sha256 (verified), license MIT (matches row; permissive — no GPL/AGPL hygiene issue, A8), purpose spending, base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches ask), date 2026-09-30, lane `wave-cu-234-hebi-example-contracts-cabol`, reviewer `queued` — correct for a first-round artifact per the ask (round-1 artifacts read `queued`; only previously-reviewed ones carry queued-plus-reviewer-id). Subject selection ("the W6-selected subject of the multi-script CU-234 row", banner lines 19-20) is consistent with waves/W6-selection.md (CU-234 named among the compiler-artifact collection tracks).

## Class 6 — Parse evidence (blocking): PASS

Command run this session from /Users/angerman/Projects/zw3rk/cabol:

```
_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.cabol
→ exit 1
→ first diagnostic: error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.cabol:118:36
→ detail: Error: Unknown keyword '0' (caret at the TAG-0 literal of `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`)
```

This reproduces VERIFICATION.md §cabol byte-for-byte on the first diagnostic line, exit code, and mechanical state `parse-rejected-route-prelock`. The failing token is the locked-surface `USAGE DATA TAG 0` form — the identical rejection the locked fixture itself receives at LOCK:10:36 per the style-guide A6 caveat — so the rejection is evidence of locked-surface use, not a defect. No dune build or make was run (ask forbids); the prebuilt binary was used as found.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned — traced one-by-one to LOCK (sha256 `e04afa5e…` re-verified against the style-guide pin), LD-C3 in the Phase 8 authority (sha256 `454ed2ab…` re-verified), and CBL-01..CBL-30; nothing unsanctioned, nothing invented. (b) The parse failure is reproduced and logged — by VERIFICATION.md and independently by this review.

## Checks run (this session)

1. `shasum -a 256` artifact → `f68e46a95d1ff7e235e5299d9377b97c61b368bd964ce2b897d14e7ed901f0b1` (matches ask).
2. `shasum -a 256` corpus source → `ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe` (matches ask).
3. Read marketplace.py in full (70 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK fixture in full.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic above (Class 6).
5. `grep -n` verification of every hebi cite: prelude.py:2,60; api_v2.py:76,165,170,171,423,429,450,464,471.
6. `grep -n check_integrity marketplace.py` → no matches.
7. Diff of CU-234:115-156 vs CU-105:86-127 (LINKAGE) and CU-234:156-194 vs CU-105:127-164 (PROCEDURE) — code identical, comments/ids differ only.
8. `awk 'length > 72'` on both artifacts → only line 6 in each (len 87).
9. Tab scan (`awk '/\t/'`) → 0 lines. Forbidden/old-register construct grep → only the in-comment `count == 1` quote at line 104.
10. `shasum -a 256` LOCK fixture and Phase 8 HTML → both match style-guide pins.
11. LD-C3 section of PHASE8-DESIGN-ACTIONS.html read (16-field TxInfo law, FILLER semantics, exact-arity, SPENDING-REF TAG 0, PAYMENT-KEY-HASH, levels law).
12. waves/W6-selection.md read for the CU-234 subject framing.
13. Sibling lane-id census: CU-231 `wave-cu-231-…-cabol`, CU-232 `w6-cu-0232-cabol`, CU-233 `w6-cu-0233-cabol`.

## What I did NOT check

- The four sibling-language artifacts (.pascard/.abas/.karda/.clog) — outside this ask's single-artifact scope; their LIMITATIONS sections were read only as context for the controller-assembly of the cabol section.
- The translator's self-report — not in the repo, not requested, not reconstructed (bias control, plan §9).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — read-forbidden for this review; CU-105's accepted status is taken from the ask's grant of prior-wave accepted precedent plus the verified structural identity.
- No dune build or make was run (ask forbids); had the parse binary been missing or stale I would have recorded that as a finding — it was present and functional.
- The remaining seven example files in the hebi collection (always_true.py, assert_sum.py, dual_use.py, gift.py, parameterized.py, simple_script.py, wrapped_token.py) were listed but not translated-compared: the row's source of record pins marketplace.py, which is the declared subject; the adabasic section's disclosure of the untranslated remainder applies unit-wide.
- Marlowe-semantics comparison — not applicable: this row is a hebi (Python/PlutusData) example, not a Marlowe yaml row; the ask's W6 Marlowe note does not bear on this unit.

## Findings

None blocking. One non-blocking observation (O-1, banner line-6 comment width past col 72 — disclosed, precedent-identical to accepted CU-105:6, no correction required).
