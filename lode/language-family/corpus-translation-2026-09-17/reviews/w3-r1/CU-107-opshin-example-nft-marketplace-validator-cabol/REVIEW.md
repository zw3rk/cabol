# Senior review — CU-107-opshin-example-nft-marketplace-validator × cabol (W3 r1)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true, base-commit route rejects the locked surface as expected)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2). Date 2026-09-27.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.cabol`,
  sha256 `391d6f7129eb184f59e77a1d346150b1e24bac4ab8d122fffaea514b3d56ab37` (verified by
  `shasum -a 256`, matches the ask's pin).
- Source of record: `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/nft_marketplace_validator.py`,
  sha256 `fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4` (verified by
  `shasum -a 256`, matches the corpus row pin); read in full (48 lines).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Zero blocking findings in all six classes. Two non-blocking observations recorded below.
  No revise round needed.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source traced in the artifact or recorded in
LIMITATIONS.md. Source line references are to the pinned `nft_marketplace_validator.py`.

- **Spending purpose assert** (source :32-35 `isinstance(purpose, Spending)` /
  `assert False, "Invalid purpose"`) → `02 SPENDING-INFO USAGE DATA TAG 1.`
  (artifact :113). Deviation of failure site (atomic LINKAGE decode instead of an
  in-body assert) is recorded in LIMITATIONS (cabol section, bullet "Non-Spending
  purpose rejects atomically at the TAG 1 LINKAGE decode … same accept/reject
  outcome, different failure site") and is exactly the LD-C3 authority behavior:
  "TAG 1 on SPENDING-INFO is the one purpose declaration … Any constructor, arity,
  field, or leaf mismatch rejects the validator atomically"
  (`lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json:68`).
- **own_datum_unsafe** (source :37) → `03 MARKETPLACE-DATUM USAGE DATA TAG 0 OPTIONAL.`
  (artifact :118) + `IF MARKETPLACE-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE
  "SPENDING DATUM IS REQUIRED"` (artifact :130, :160). Same mapping as the locked
  fixture (`test/family/locked_fc01/family_vesting_claim.cabol:40,47,54`, sha256
  re-verified `e04afa5e…` against the style-guide pin) and the accepted CU-105
  precedent (CU-105 `.cabol:58,117,136`).
- **Datum shape and order** — `Tuple[Value, Address, PubKeyHash]` (source :11) →
  `PRICE`/`SELLER-ADDRESS` opaque `USAGE DATA` + `CANCEL-KEY PIC X(28) USAGE
  PAYMENT-KEY-HASH` in source order (artifact :118-121). opshin tuples encode as
  Constr 0 with positional fields, matching `TAG 0` + arity 3; LIMITATIONS records
  "decode checks tag 0 + arity 3 + 28-byte cancel key only". Opaque Value/Address
  carry is recorded (LIMITATIONS bullet 3) and their only consumer is the gapped
  Buy leg — no silent drop.
- **Redeemer constants** — `Buy = 0`, `Cancel = 1` (source :8-9) preserved:
  `02 REDEEMER USAGE INTEGER.` (artifact :110), `EVALUATE REDEEMER WHEN 0 … WHEN 1
  … WHEN OTHER` (artifact :131-156). The int redeemer is correctly NOT rendered as
  a Constr union (unlike sibling CU-105, whose source redeemer really is one);
  banner :111 states the reason.
- **Buy leg** (source :41-42 → `has_valid_payment` :14-26) → fail-closed
  `REJECT BECAUSE "SALE PAYMENT CHECK NOT EXPRESSIBLE"` (artifact :132-143) under
  CBL-28 rung (b). All four untranslatable conjuncts are enumerated in banner :63-72
  and LIMITATIONS (outputs list, whole-Value/whole-Address `equals_data`,
  `SomeOutputDatum` introspection, runtime list count — all CBL-25). Accepting the
  leg unverified would authorize consuming the sale UTxO without payment, so
  fail-closed is the correct rung; nothing was silently dropped.
- **Cancel leg** (source :43-45 `cancel_key in tx.signatories`) → `VALIDATE
  SIGNATURE OF CANCEL-KEY OF MARKETPLACE-DATUM USING TX-INFO OF SCRIPT-CONTEXT`
  (artifact :150-152). LD-C3: "VALIDATE SIGNATURE tests whether the full
  beneficiary key hash is in that signatory list" (phase8 ledger :68) — exact
  list-membership semantics. Signatory slot is TxInfo field 8: artifact :92-102
  skips eight positions (inputs…validity range) before `SIGNATORY … OCCURS
  DYNAMIC`, matching LOCK:12-22 position-for-position.
- **"Invalid redeemer" assert** (source :46-47) → `WHEN OTHER REJECT BECAUSE
  "INVALID REDEEMER"` (artifact :153-156). Message wording is a lane-chosen
  diagnostic, disclosed in LIMITATIONS (uncertainties item 2). Three distinct
  REJECT literals satisfy CBL-07.
- **Net acceptance relation** (LIMITATIONS "strictly stronger than the source —
  every tx this artifact accepts the source accepts … every valid Buy the source
  accepts is rejected here; never fail-open"; banner :76-81): I traced both accept
  sets myself — purpose (TAG 1 vs isinstance), datum presence/shape (OPTIONAL TAG 0
  arity 3 vs own_datum_unsafe + Tuple annotation), redeemer domain (USAGE INTEGER
  decode vs int annotation), Cancel conjunct (VALIDATE SIGNATURE vs `in
  signatories`), unknown redeemer (REJECT vs assert) all coincide, and Buy
  rejects here where the source may accept. The claim is accurate.
- **Purpose preserved**: spending, declared in banner (`* purpose: spending`,
  artifact :8) and structurally by TAG 1 (CBL-04). Never swapped.

## Class 2 — Surface legality (blocking): PASS

Every form is sanctioned by the locked fixture, the Phase 8 authority, and the
style guide; no invented syntax; no cross-language leakage.

- The LINKAGE profile (artifact :90-121) repeats the LOCK/LD-C3 locked shape line
  for line: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (LOCK:10), `02 TX-INFO USAGE
  DATA TAG 0.` (LOCK:11), positional `FILLER USAGE DATA. *>` skips (LOCK:12-18,
  CBL-09), `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`
  (LOCK:20-22), `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA
  TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE
  INTEGER.` (LOCK:34-37), `… USAGE DATA TAG 0 OPTIONAL.` datum with typed
  children (LOCK:40-43).
- Opaque named datum children (`04 PRICE USAGE DATA.`, `04 SELLER-ADDRESS USAGE
  DATA.`) follow the accepted CU-105 precedent (CU-105 `.cabol:122-124`
  `VENDOR-CREDENTIAL/VENDOR-STAKE USAGE DATA`).
- **`02 REDEEMER USAGE INTEGER.` — campaign-first use, confirmed sanctioned.**
  `USAGE INTEGER` is attested inside the locked fixture (LOCK:37 `TX-INDEX USAGE
  INTEGER`) and LD-C3 states usages come from the resolved CABOL registry; CBL-09
  directs "type the fields you use", and this field is used. No sibling artifact
  uses it on the redeemer slot (grep over all `examples/corpus-idiomatic/
  cardano-2026-08-29/*/*.cabol`: only this artifact), but novelty is not
  illegality — the form is LOCK-attested and rule-directed.
- **`EVALUATE REDEEMER WHEN 0 / WHEN 1` numeric WHEN values — campaign-first use,
  confirmed sanctioned.** GRAMMAR §5 sanctions integers in the WHEN slot:
  `<value-or-condition> ::= <literal> | <integer> | <identifier> | <condition>`
  (`docs/CABOL - Formal Grammar Specification.md:220`, with the EVALUATE rule at
  :129-132); CBL-14 sanctions EVALUATE-on-identifier with WHEN OTHER, and its
  flag-to-review protocol for grammar-legal-but-unexercised forms was followed by
  the lane (LIMITATIONS bullet "Integer-redeemer dispatch … unexercised by
  LOCK/FC00-07/siblings; flagged for reviewer confirmation" + uncertainties item
  1). This review confirms: it is the faithful spelling for an int redeemer
  (`EVALUATE MATCHING WHEN CONSTR` would misrepresent the wire shape — the
  constr/int mismatch the cardalog sibling had to disclose). When OTHER is present.
- No `SCRIPT-PURPOSE.` on the tagged-linkage artifact — correct per CBL-04/LD-C3
  ("SCRIPT-PURPOSE cannot accompany this linkage description"); the only
  occurrence of the string is the banner comment citing the rule (artifact :50).
- Forbidden-token scan clean: no `PROGRAM-ID`, `FILE SECTION`, `TRANSACTION
  SECTION`, `REMARKS`, `GO TO`, `STOP RUN`, `GOBACK`, `NEXT SENTENCE`, `UNSTRING`,
  `COPY`, `import`, no C-family `==`/`!=`/`&&`/`||`/braces, no `CALL`/`FUNCTION`
  (grep run; only hit was the CBL-04 banner citation). Access is `OF`-qualified
  (CBL-12). Single self-contained file (CBL-24).
- W3-specific mint-form rule not implicated: spending artifact, no
  `Context.Tx.MintsExactlyOne`/`Context.Tx.AuthoritySpent`, no v3-pragma-plus-
  mint-forms composition; `COMPILER-TARGET. CARDANO-UPLC-V3.` is the CBL-05 form
  (artifact :83-85, FC01:10-12).

## Class 3 — Idiomaticity (quality): PASS

- Structure, banner organization, and comment voice are byte-convention siblings
  of the accepted CU-105 round-1 artifact (A1 banner lines 1-12 → IDENTIFICATION →
  policy banner → tagged LINKAGE → `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` →
  named paragraph → `IF … IS NOT OMITTED` → EVALUATE dispatch → `ACCEPT` /
  `ELSE REJECT` → `END-IF.` → `END CONTRACT <id>.`): CU-105 `.cabol:1-16, 86-160`
  vs artifact :1-16, 83-162.
- Fixed columns verified (CBL-02): no tabs (awk scan, 0 lines); all full-line
  comments have `*` in col 7; divisions/paragraphs in Area A (col 8); sentences in
  Area B (col 12+); `02`-level entries at col 11 exactly as LOCK:11 does.
- Naming (CBL-20/22): `CONTRACT-ID. CU-107-NFT-MARKETPLACE.` derived from the unit
  id; verb-noun paragraph `VALIDATE-MARKETPLACE.`; `PIC X(28)` key hash, `PIC
  X(32)` tx id. Lane id `w3-cu-0107-cabol` matches the accepted
  `w2-cu-105-cabol`/`w2-cu-094-cabol` convention.
- The single deviation from sibling precedent (numeric WHEN instead of EVALUATE
  MATCHING) carries a recorded justification forced by the source — satisfying the
  ask's precedent rule.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the controller-assembled companions was audited; none
credited as proof ahead of testing; none found overstated or fabricated.

- Hash claims: source sha256 and artifact sha256 both re-hashed by me and matched
  (see checks). SOURCE.md's row/pin/path/license/base-commit/date fields all match
  the ask's corpus row and the artifact header.
- "tab scan (0)" — reproduced: 0 tab characters. "72-col scan (code area clean)" —
  reproduced: only banner comment lines 5-6 (source path; sha256) extend past
  col 72 into the identification area; the code area is clean, and the spill
  matches accepted precedent (CU-105 `.cabol:6` is 87 chars). "header-token
  order" — matches CU-105's accepted order exactly.
- LIMITATIONS' flagged uncertainties are genuine open questions, honestly posed
  (numeric WHEN legality; lane-chosen REJECT literals vs source texts; parse not
  run in lane). The first is answered affirmatively by this review; the second is
  a disclosed diagnostic-wording choice (CBL-07 satisfied); the third is covered by
  the VERIFICATION.md gate which I reproduced.
- Net-relation sentence present and correct (CBL-28 requirement) — verified by my
  own accept-set trace above.
- SOURCE.md "Category / wave: NFT marketplace / W2" vs "Wave W3" (lines 5, 14) is
  not a contradiction: `waves/W3-selection.md:43` records CU-107 as the "`W2` tag
  whose row note itself allows the slide", `:83` carries the row note sanctioning
  the W2→W3 slide, and `:186` tallies "`W2` ×1 (CU-107 — row-note-sanctioned
  slide)". Both SOURCE.md statements are consistent with the selection file.
- No fabricated verification data: the VERIFICATION.md diagnostic is a faithful
  truncated prefix of the true first output line (see class 6).

## Class 5 — License/provenance (blocking): PASS

- Artifact header carries all A1 fields: unit-id, corpus-row CC-0107, source-repo
  OpShin/opshin, source-commit `870817746fec…`, source-path, source-sha256,
  license MIT, purpose spending, base-commit `2c2700dcc…`, date 2026-09-27, lane
  `w3-cu-0107-cabol`, reviewer `queued` (artifact :1-12). `queued` is correct for
  a first review round (CBL-30(1): filled only by the controller after ACCEPT).
- MIT license — no GPL/AGPL hygiene trigger. No forbidden attribution or
  host-language residue.

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md (cabol section) records command, exit 1, mechanical state
  `parse-rejected-route-prelock`, and the first diagnostic line (truncated).
- I reproduced the gate myself from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-107-opshin-example-nft-marketplace-validator/CU-107-opshin-example-nft-marketplace-validator.cabol`
  → **exit 1**; first line
  `…/CU-107-…cabol:90:36: …/CU-107-…cabol:90:36: Syntax error`, with
  `Error: Unknown keyword '0'` and the caret on `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` (artifact :90). This is the same locked-form rejection class as the
  style guide's LOCK baseline (LOCK parse → exit 1, `Unknown keyword '0'` at
  10:36). VERIFICATION.md's recorded diagnostic (`…cabol:90:36:
  examples/corpus-idiomatic/cardano-2026-08-29/C`) is a true prefix of the line I
  obtained; the binary existed (symlink `_build/install/default/bin/cabol →
  ../../../default/src/cabol.exe`), so no build was needed or run.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form used is authority-sanctioned
(LOCK + LD-C3 + GRAMMAR floor + CBL rules; the two campaign-first forms are
LOCK-attested/GRAMMAR-sanctioned and were flagged to review as the style guide
requires); (b) the parse failure was reproduced by me and is logged in
VERIFICATION.md. Per the rubric §5 and the verdict law, the artifact records as
**accepted-pending-route**.

## Non-blocking observations (no action required for acceptance)

1. Banner comment lines 5-6 (source path, sha256) run past col 72 into the
   identification area. Accepted precedent (CU-105 `.cabol:6`, 87 chars); the
   LIMITATIONS claim scopes the clean scan to the code area, which is accurate.
2. First-use forms `02 REDEEMER USAGE INTEGER` and numeric `WHEN n` are now
   review-attested for this campaign; future integer-redeemer units (e.g. the
   cardalog sibling's disclosed constr/int mismatch) may cite this review rather
   than re-flagging. Controller may note this in the wave gate.

## Checks run (all by me, in this review, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `391d6f71…` (matches ask pin).
2. `shasum -a 256` on the pinned corpus source → `fe7c23ba…` (matches corpus row pin).
3. Read the corpus source in full (48 lines) and the artifact in full (162 lines).
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic at
   90:36 (`Unknown keyword '0'`, locked TAG-0 form) — reproduced and logged above.
5. GRAMMAR grep: EVALUATE rule (:129-132) and `<value-or-condition>` including
   `<integer>` (:220, :224).
6. Grep over all accepted corpus-idiomatic cabol artifacts: `REDEEMER USAGE
   INTEGER` and `EVALUATE REDEEMER` occur only in this artifact (campaign-first,
   confirmed sanctioned); sibling redeemer conventions inspected (CU-105
   EVALUATE MATCHING / CU-112 USAGE DATA).
7. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` →
   `e04afa5e…` (matches style-guide pin).
8. Phase 8 ledger read: LD-C3 acceptance rule (phase8-action-ledger.json:68) —
   tagged LINKAGE profile, TAG-1 purpose declaration, atomic pre-paragraph decode
   rejection, VALIDATE SIGNATURE list-membership semantics.
9. Layout scans (awk/grep): 0 tabs; all full-line comments at col 7; Area A/B
   discipline matches LOCK; forbidden-token scan clean; `wc -l` = 162.
10. `grep CU-107 waves/W3-selection.md` → :43, :83, :107, :109, :186 (wave-tag
    slide sanctioned; category placement consistent).

## What I did NOT check

- The campaign-wide "120/120 provenance_ok" claim in SOURCE.md (outside this
  unit's reach; I verified this unit's hashes only).
- The other four language artifacts in this unit (out of scope for this cabol cell).
- Any dune/make build (forbidden; unnecessary — the parse binary already existed).
- The opshin `own_datum_unsafe` implementation internals were not re-derived from
  vendored opshin source; the OPTIONAL/IS-OMITTED mapping is judged as the locked
  LOCK/FC01/CU-105 campaign convention, which the banner and LIMITATIONS disclose
  as a mapping.
- Reviewer-dispatch provenance beyond recording my own identity as instructed.
