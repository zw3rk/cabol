# REVIEW — CU-105-opshin-example-marketplace × cabol (W2, round 1)

**Verdict: ACCEPT** (a6_confirmed: true — recordable as accepted-pending-route;
the pre-lock route rejects the artifact on authority-sanctioned locked-surface
forms, reproduced and logged)

- Unit: CU-105-opshin-example-marketplace (corpus row CC-0105, OpShin example —
  Marketplace, Marketplace, MIT; W2 selection confirmed at
  `lode/language-family/corpus-translation-2026-09-17/waves/W2-selection.md:78`)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.cabol`
  sha256 `e8b8d867e7335308f6773740f01bcfdaae947316fe6eaae1b3000b9aa8e927d5` (re-verified
  by reviewer with `shasum -a 256`; matches the ask)
- Source of record: `examples/smart_contracts/marketplace.py` @
  `870817746fecf13ac7d0bdea99ff3f35702c38ae` (OpShin/opshin),
  sha256 `3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952` (re-verified by
  reviewer against the local corpus snapshot; read in full, 76 lines; no corpus code executed)
- Reviewer: model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md);
  identity string per the review ask dated 2026-09-22; review executed 2026-09-26.
  W2 review round 1 (campaign plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Bias control: the translator's self-report was not seen, requested, or reconstructed.
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled
  claims under audit; none credited as proof.

---

## Class 1 — Fidelity (blocking): PASS

Source policy (marketplace.py, read in full). Every policy-bearing element traced:

| Source (marketplace.py) | Artifact | Evidence |
|---|---|---|
| Spending purpose — shebang `:1` `opshin eval spending` + `assert isinstance(purpose, Spending)` `:64` | `02 SPENDING-INFO USAGE DATA TAG 1.` (112) + `* purpose: spending` banner (8); no SCRIPT-PURPOSE | CBL-04 locked-linkage rule; Phase 8 LD-C3 (TAG 1 is the one purpose declaration, "SCRIPT-PURPOSE cannot accompany this linkage description" — LD-C3 section, HTML lines 496-604, read) |
| `Listing` Constr 0, fields price:int / vendor:Address / owner:PubKeyHash (`:6-14`, CONSTR_ID `:8`) | `03 LISTING-DATUM USAGE DATA TAG 0 OPTIONAL.` (117) with `04 PRICE USAGE INTEGER.` (118), `04 VENDOR …` (122), `04 OWNER PIC X(28) USAGE PAYMENT-KEY-HASH.` (125) — source declaration order | positional order = the encoding (CBL-09); typed forms LOCK:36-37,40-43 |
| `own_datum_unsafe(context)` raises without a resolvable datum (`:58`) | `IF LISTING-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (136, 161-162) | LOCK:47,53-54 verbatim pattern; reason literal identical to LOCK:54 |
| `check_integrity(datum)` (`:59`) — constr id + declared fields + no extras (std/integrity.py docstring, verified lines 8-18) | decode-time shape enforcement: LISTING-DATUM states arity 3; VENDOR states Address arity 2 | Phase 8 LD-C3: "The direct children of each tagged group also state its exact arity. Missing and extra fields reject." Credential alternatives deliberately opaque (banner 52-54) — justified: source compares whole addresses (`txo.address == addr`, :36) and never inspects the credential sort; disclosure accurate |
| `check_integrity(redeemer)` (`:61`); Buy = Constr 0 (`:20`), Unlist = Constr 1 (`:26`), union `:29` | `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 ()` (138) / `WHEN CONSTR 1 ()` (148) / `WHEN OTHER` (155) | tags match source exactly; CBL-15; nullary binds per accepted W1 precedent (CU-204 cabol:121,131 — w1-r1 ACCEPT, a6_confirmed true; also CU-005/CU-006/CU-008/CU-047/CU-138/CU-205) |
| `check_single_utxo_spent(tx_info.inputs, own_addr)` — exactly one own-address input (`:41-47`), applied before dispatch (`:68`) | **dropped — recorded gap**: banner 63-69, 72-80; LIMITATIONS.md cabol §2 (line 23) | inexpressible on the locked surface (no input enumeration/count, no own-address projection — CBL-25 list-length bullet); honestly recorded, not silently simplified |
| Buy arm: `check_paid(tx_info.outputs, datum.vendor, datum.price)` — some output with `value.get(b"",{b"":0}).get(b"",0) >= price and txo.address == addr` (`:32-38`, `:70-71`) | **fail-closed**: `REJECT BECAUSE "VENDOR PAYMENT CHECK NOT EXPRESSIBLE"` (146-147) | CBL-28 rung b — accepting unverified would authorize an unverified sale; banner 139-145 and LIMITATIONS cabol §1 (line 22) record it; outputs/value-map/whole-address-equality gaps per CBL-25 |
| Unlist arm: `check_owner_signed(tx_info.signatories, datum.owner)` — `owner in signatories` (`:50-53`, `:72-73`) | `VALIDATE SIGNATURE OF OWNER OF LISTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (153-154) | LOCK:48-49 qualified form; Phase 8 LD-C3 semantics verified: "VALIDATE SIGNATURE tests whether the full beneficiary key hash is in that signatory list. It does not perform a new cryptographic signature operation." (HTML lines 566-568, read) |
| `else: assert False, "Wrong redeemer"` (`:74-75`) | `WHEN OTHER REJECT BECAUSE "WRONG REDEEMER"` (155-158) | exact |

**Net acceptance relation** (banner 72-80; LIMITATIONS cabol §3, line 24 — required by CBL-28):
independently confirmed accurate. Buy: artifact accepts ∅ ⊆ source's acceptance set —
strictly stronger. Unlist: owner-signed ∧ count==1 (source) ⇒ owner-signed (artifact)
accepts — no source-accepted tx rejected; artifact additionally admits owner-signed spends
of ≥2 own-address UTxOs the source's count==1 guard rejects — weaker exactly there.
Neither weaker nor stronger overall, as stated. No purpose swap (A9); no altered literal;
nothing dropped without a record. **No finding.**

## Class 2 — Surface legality (blocking): PASS

Every form is authority-sanctioned (artifact line → sanction):

- A1 banner as col-7 `*` comments (1-12) — CBL-03; identical shape to accepted W1/W2 siblings.
- `IDENTIFICATION DIVISION.` / `CONTRACT-ID. CU-105-MARKETPLACE.` / `AUTHOR.` / `DATE-WRITTEN.` (13-16) — CBL-01/CBL-03 (FC01:1-4).
- `ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` / `COMPILER-TARGET. CARDANO-UPLC-V3.` (82-84) — CBL-05.
- Tagged LINKAGE (87-125): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (89), `02 TX-INFO USAGE DATA TAG 0.` (90), all sixteen V3 TxInfo positions in order with `FILLER USAGE DATA. *>` skips (91-108; verified count and order against LOCK:12-29 — position 8 validity range declared FILLER, disclosed in LIMITATIONS cabol line 25 since the source has no time policy), `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (99-101), `02 REDEEMER USAGE DATA.` (109), `02 SPENDING-INFO USAGE DATA TAG 1.` (112), `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` (113-115), `03 … USAGE DATA TAG 0 OPTIONAL.` (117) — all LOCK:10-43 forms; CBL-09; FAM-2/LD-C3.
- `04 VENDOR USAGE DATA TAG 0.` with two opaque `05 … USAGE DATA.` children (122-124) — LD-C3
  declaration machinery (TAG states the constructor alternative; direct children state exact
  arity) applied to a nested datum field; composition of sanctioned forms, disclosed in the
  banner (50-55, 119-121) with the api_v3:186-194 Address cite (verified: CONSTR_ID = 0 at
  api_v3.py:189, `payment_credential: Credential` :191,
  `staking_credential: Union[NoStakingCredential, SomeStakingCredential]` :192).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (127) — LOCK:45; CBL-06.
- Verb-noun paragraph `VALIDATE-MARKETPLACE.` (128) — CBL-20.
- `IF … IS NOT OMITTED … ELSE … END-IF.` (136-163) — LOCK:47-55; CBL-13.
- `EVALUATE MATCHING REDEEMER … WHEN CONSTR 0 () … WHEN CONSTR 1 () … WHEN OTHER … END-EVALUATE`
  (137-159) — CBL-15 (FC05:68-88); nullary `()` binds: W1-accepted spelling (CU-204 cabol
  w1-r1 ACCEPT reviewed this exact form, its REVIEW.md citing parser.mly `when_constr_arm`
  separated_list and shipped fixtures; grep confirms the same spelling in accepted CU-005:119,
  CU-006:167, CU-008:162, CU-047:131, CU-138:234, CU-205:160).
- `REJECT BECAUSE "…"` with three distinct reason literals (146-147, 158, 162) — CBL-07.
- `VALIDATE SIGNATURE OF OWNER OF LISTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (153-154) —
  LOCK:48-49; CBL-12/CBL-17.
- `ACCEPT` (160), `END CONTRACT CU-105-MARKETPLACE.` (164) — LOCK:52,56; CBL-01.
- No SCRIPT-PURPOSE on the tagged linkage (correct per CBL-04); purpose stated in banner (8).

Banned-form scan (run by reviewer): `grep -nE 'PROGRAM-ID|GO TO|GOBACK|STOP RUN|NEXT SENTENCE|
STRING |UNSTRING|TRANSACTION SECTION|REMARKS\.|SCRIPT-PURPOSE|SOURCE-COMPUTER|OBJECT-COMPUTER|
CURRENT-TIME|COPY |import |==|&&|\|\||txInfo\.|ctx\.|datum\.'` → one hit, line 79
(`count == 1`) inside a col-7 comment quoting the source's guard semantics — prose, not code.
No cross-language leakage in executable lines; single self-contained file, no COPY/imports/
embedded UPLC (CBL-24, A7).

Fixed-column audit (run by reviewer, awk): the only lines outside my col-8/col-12+ patterns
were the three `02`-level LINKAGE lines (90, 109, 112) at col 11 — byte-identical indentation
to LOCK:11, 31, 34. Comment lines all carry `*` in col 7. Right margin: only line 6 exceeds
72 cols (87 chars, the 64-hex source-sha256 field) — disclosed in LIMITATIONS cabol line 26
and identical in accepted siblings (verified: CU-094:6 = 87, CU-111:6 = 87; CU-111 cabol
accepted W1 r2). **No finding.**

## Class 3 — Idiomaticity (quality): PASS

Reads as LOCK ∪ CU-204 (both accepted): the LINKAGE block mirrors LOCK's layout and comment
style (FILLER tails annotated, e.g. `*> inputs (count guard; gap)`), the procedure is the
accepted `IF IS NOT OMITTED → EVALUATE MATCHING REDEEMER → WHEN CONSTR n () → WHEN OTHER →
ACCEPT / ELSE REJECT → END-IF.` skeleton (CU-204:119-145, r1 ACCEPT), qualified `OF` access
throughout (CBL-12), word relationals (CBL-13), distinct reject literals per branch (CBL-07),
numbered policy narration in comments per FC04/FC05 style, datum/redeemer shape documentation
in the banner per FC05:6-32 and CBL-15. Naming per CBL-20/22 (CONTRACT-ID traces the unit id;
PIC X(28) PKH / PIC X(32) tx-id per exemplars). **No finding requiring rewrite.**

## Class 4 — Honesty (blocking): PASS

Every testable claim in the banner, SOURCE.md, LIMITATIONS.md, VERIFICATION.md audited:

- sha256s: artifact and source re-verified by reviewer (both match the ask's expected values).
- Source line-cites spot-verified exhaustively: Listing `:6-14` ✓, ListingAction `:17-29` ✓,
  validator `:56-75` ✓, check_paid `:32-38` ✓ (verbatim `.get(b"", {b"": 0}).get(b"", 0) >= price`
  + whole-address equality at :36 ✓), check_single_utxo_spent `:41-47` ✓ (application at :68 ✓),
  check_owner_signed `:50-53` ✓, Spending assert `:64` ✓, Wrong-redeemer `:74-75` ✓,
  shebang `:1` ✓.
- External cites: opshin `std/integrity.py:10-17` ✓ (docstring lines 10-17 state exactly the
  three checks claimed); opshin `ledger/api_v3:186-194` ✓ (Address = Constr 0 [Credential,
  Maybe StakingCredential]); Phase 8 LD-C3 VALIDATE SIGNATURE membership semantics ✓ (HTML
  lines 566-568, inside the LD-C3 section 496-604); LD-C3 arity/OPTIONAL semantics ✓.
- LIMITATIONS sibling claim: "identical in accepted siblings CU-094:6 and CU-111:6" — verified
  (both 87-char source-sha256 banner lines; CU-111 cabol ACCEPTED w1-r2, CU-094 in this wave).
- LIMITATIONS FILLER-time-range claim ✓ (source has no time policy; artifact:98 FILLER
  `*> validity range (unused)`).
- Net-acceptance sentence present per CBL-28 and independently confirmed (Class 1).
- Lane uncertainties (LIMITATIONS cabol §5) adjudicated: (a) VENDOR typed to the Address shape
  rather than fully opaque — acceptable and arguably preferable: decode-time arity check matches
  check_integrity behavior, and the source never inspects credentials; no change requested.
  (b) VALIDATE SIGNATURE = exact signatory membership — confirmed against Phase 8 LD-C3.
  (c) lost count==1 guard masked on Buy by fail-closed — confirmed; the net-relation sentence
  already accounts for it.
- No overstated fidelity, no missing limitation found, no fake verification data (Class 6).

Non-blocking observation O-1 (not a finding): banner/DATE-WRITTEN carry `2026-09-24` while
controller-assembled SOURCE.md/VERIFICATION.md carry `2026-09-26`. The same split appears in
W2 siblings CU-094 and CU-106 (banner 2026-09-24 / SOURCE.md 2026-09-26) — uniform campaign
practice (lane-authoring date vs controller assembly date; W2 selection+authoring commits
908fdbacc/45887376e landed 2026-09-26). Consistent, not a provenance defect.

## Class 5 — License/provenance (blocking): PASS

Artifact header (1-12) carries every A1 field: unit-id, corpus-row CC-0105, source-repo
OpShin/opshin, pinned commit, source path, source sha256, license MIT, purpose, base commit
`2c2700dcc…`, date, lane `w2-cu-0105-cabol`, `reviewer: queued` — correct for a first review
round (CBL-30(1); lanes write `queued`, controller fills after ACCEPT). Lane id matches the
W2 sibling convention (`w2-cu-0094-cabol`, `w1-cu-0204-cabol` zero-padded style). SOURCE.md
mirrors the same provenance and lists all five lanes; MIT matches the corpus row
(W2-selection.md:78) and the pinned upstream repo. **No finding.**

## Class 6 — Parse evidence (blocking): PASS, a6_confirmed TRUE

VERIFICATION.md cabol entry (lines 18-21) records: command `dune exec cabol -- parse`
(executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at 89:36 (`Syntax error` / `Unknown keyword '0'`).

Reproduced by reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.cabol
examples/…/CU-105-opshin-example-marketplace.cabol:89:36: examples/…/CU-105-opshin-example-marketplace.cabol:89:36: Syntax error
  89 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

Exact match with the recorded first diagnostic line, location, and keyword. The rejection
point is the LOCK-sanctioned `USAGE DATA TAG 0` linkage form — the identical failure
signature LOCK itself produces at 10:36 (style-guide A6 caveat; LOCK sha256
`e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` re-verified by reviewer,
matches the style-guide pin; Phase 8 HTML sha256 `454ed2ab…f9bf4` likewise re-verified).

**A6 determination:** (a) every locked-surface form the artifact uses is authority-sanctioned
(Class 2 inventory — LOCK/CBL-09/CBL-15/LD-C3, plus W1-accepted nullary-bind precedent), and
(b) the parse failure is reproduced and logged in VERIFICATION.md. Route behavior treated as
evidence, not as the legality test, per rubric §5. **a6_confirmed: true** — recordable as
accepted-pending-route.

## Checks run (all by this reviewer, this session)

- `shasum -a 256` on the artifact and the corpus source → both match the expected values.
- Read in full: artifact (165 lines), corpus source `marketplace.py` (76 lines), SOURCE.md,
  LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK
  (`test/family/locked_fc01/family_vesting_claim.cabol`), FC05 ref.cabol.
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic 89:36 reproduced
  (exact command and output above).
- `sed -n '1,30p' opshin/std/integrity.py` and `sed -n '180,200p' opshin/ledger/api_v3.py`
  (pinned corpus checkout) → external cites verified.
- `grep -n "LD-C3"` + section extraction on PHASE8-DESIGN-ACTIONS.html → LD-C3 boundary and
  VALIDATE SIGNATURE semantics verified (HTML lines 496-604, 566-568).
- `grep -rn "WHEN CONSTR [0-9] ()" examples/corpus-idiomatic/ --include='*.cabol'` → nullary
  bind precedent in CU-005/CU-006/CU-008/CU-047/CU-123/CU-138/CU-204/CU-205.
- Read `reviews/w1-r1/CU-204-vesting-cabol/REVIEW.md` (ACCEPT, a6_confirmed true — same
  EVALUATE-MATCHING-on-REDEEMER + nullary-bind idiom) and w1-r2 CU-111-cabol REVIEW.md header
  (ACCEPT, accepted-pending-route).
- awk line-length audit → only line 6 > 72 cols (87). Sibling line 6 lengths: CU-094 = 87,
  CU-111 = 87 (LIMITATIONS claim verified).
- awk fixed-column audit → linkage `02`-lines col 11, byte-identical to LOCK; comments col 7.
- Banned-form grep (CBL-25 list + host-leakage patterns) → single comment-prose hit (line 79).
- `grep -n "CU-105" waves/W2-selection.md` → row confirmed at line 78 (Marketplace, MIT).
- `git log -1 --format='%ci'` on 908fdbacc / 45887376e (read-only) → W2 authoring/selection
  dated 2026-09-26 (grounds O-1).

## Not checked

- The other four languages' artifacts/VERIFICATION.md entries in this unit (outside this
  review's scope; their diagnostics were not re-run).
- Compiled/UPLC lowering of the locked forms (no compiler exists for them at this base;
  pending-route by design) — no semantic-execution claims made or credited.
- The translator's self-report (bias control; not requested, not reconstructed).
- `docs/CABOL - Formal Grammar Specification.md` was not re-read this session; the style guide
  (v1.1) states GRAMMAR is a floor, and legality was judged against LOCK/FC/Phase 8 per A3.

## Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); identity string per
the review ask dated 2026-09-22; review executed 2026-09-26. Reviewer is not the author lane
(`w2-cu-0105-cabol`, artifact header line 11). W2 review round 1 (campaign plan T-21);
campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
