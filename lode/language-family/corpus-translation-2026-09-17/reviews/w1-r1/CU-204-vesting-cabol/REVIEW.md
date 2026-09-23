# Senior review — CU-204-vesting x cabol (W1 review round 1)

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Unit: CU-204-vesting; corpus row CC-0204 (Vesting, Vesting / timelock, MIT)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.cabol`
  (sha256 `68ea80cfa57e24b2b21af8c6fea9464946e420b7038ec9aef67777a3796fd250` — verified by me, matches the ask and coverage.jsonl)
- Source of record: lley154/helios-examples @ `186166e1a8dff66b1ddc6a064bc28f322e57150d`,
  `vesting/contracts/vesting.hl`, sha256 `035686d82cd54814b8d64a9101b3f4c2847661035d7eccb94a7e9919b54f0992`
  — verified by me against the local corpus checkout (read-only; no corpus code executed)

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22;
reviewer lane `reviewer cu-204 x cabol` (W1 review round 1, campaign plan T-14/T-21; campaign base
commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`). Reviewer is not the author lane
(`w1-cc-0204-cabol`, artifact header line 11). The translator's self-report is not in the repo and was
not requested or reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as
controller-assembled claims, audited against reality, and credited as nothing else (bias control, plan §9).

---

## Class 1 — Fidelity (blocking): PASS

Source read in full (35 lines). Complete mapping, every policy-bearing element traced:

| Source (vesting.hl) | Artifact | Evidence |
|---|---|---|
| `spending vesting` (1) | purpose preserved: `* purpose: spending` banner, TAG 1 SPENDING-INFO, no SCRIPT-PURPOSE (correct on locked tagged linkage) | artifact 8, 96; CBL-04; Phase 8 LD-C3: "SCRIPT-PURPOSE cannot accompany this linkage description" (verified present in the sha-matched HTML) |
| `struct Datum { creator: PubKeyHash, beneficiary: PubKeyHash, deadline: Time }` (3-7) | `04 CREATOR PIC X(28) USAGE PAYMENT-KEY-HASH` / `04 BENEFICIARY …` / `04 DEADLINE USAGE POSIX-TIME` in source declaration order under `VESTING-DATUM USAGE DATA TAG 0 OPTIONAL` | artifact 102-105; LOCK:40-43 typed forms; positional order matters and matches |
| `enum Redeemer { Cancel, Claim }` (9-12) | Cancel = Constr 0, Claim = Constr 1, both fieldless | artifact 121, 131; independently corroborated by the pinned repo's own driver: `vesting/pages/index.tsx:367` `const valRedeemer = new ConstrData(1, []);` (Claim), `:454` `new ConstrData(0, [])` (Cancel) — header cites 365/455, actual 367/454 (see O-3) |
| `now = tx.time_range.start` (16) | Cancel leg: `CALL "tx-valid-from" RETURNING WS-NOW` (124); Claim leg: effective lower bound inside `VALIDATE TIME-RANGE … IS AFTER` (134-135) | FC05:70 verbatim spelling; lowering `src/cps/transform_validate.ml:359-400` and `src/cps/transform_v3_helpers.ml:2099-2118` (read) |
| Cancel fence `now < datum.deadline` (21), evaluated first | `IF WS-NOW IS NOT LESS THAN DEADLINE OF VESTING-DATUM → REJECT BECAUSE "VESTING DEADLINE HAS PASSED"` (125-128), guard before signature — same order as the source's `&&` | exact negation on closed bounds: passes iff `WS-NOW < DEADLINE`; at `now == deadline` rejects, as the source does |
| Cancel signer `tx.is_signed_by(datum.creator)` (24) | `VALIDATE SIGNATURE OF CREATOR OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (129-130) | LOCK:48-49 form; creator/beneficiary NOT swapped between arms (checked against 24/31) |
| Claim fence `now > datum.deadline` (28), evaluated first | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER DEADLINE OF VESTING-DATUM` (134-135), before the signature (136-138) | `src/cps/transform_validate.ml:55`: ValidateTimeAfter "accepts iff deadline < effective start"; effective start = raw for CLOSED bounds (39-58) ⇒ exactly `now > deadline` on ledger-realizable contexts |
| Claim signer `tx.is_signed_by(datum.beneficiary)` (31) | `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (136-138) | LOCK:48-49 form |
| `.trace("VS1: ")…trace("VS4: ")` (21-31) | dropped — pure diagnostics, no acceptance effect (Helios `.trace` returns the wrapped value) | recorded in banner 52-55 and LIMITATIONS cabol §1; not a silent simplification |
| enum exhaustiveness / datum decoding | `WHEN OTHER → REJECT BECAUSE "VESTING REDEEMER NOT RECOGNISED"` (139-140); `IF VESTING-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (119, 143-144) | CBL-14 mandates WHEN OTHER; Phase 8 LD-C3: "IS OMITTED is true only for a valid Nothing. Malformed Maybe data rejects before the procedure… FC01's ELSE branch rejects absence"; reason literal verbatim from LOCK:54 |

**Boundary semantics.** At `now == deadline` neither arm accepts in the source (strict `<` / `>` at
21/28); the artifact reproduces this exactly (`IS NOT LESS THAN` rejects equality; IS AFTER requires
`deadline < start`). No strengthening, no weakening (CBL-26/CBL-28).

**NegInf (unset validity range).** Source: `tx.time_range.start` = `field_0(field_0(field_0(self)))` —
verified at the cited `vesting/src/helios.js:27327-27330` (`__helios__timerange__start`); on NegInf
(`Constr 0 []`) the field extraction fails ⇒ script fails ⇒ rejects. Artifact: `tx-valid-from` errors
at runtime on NegInf (`src/cps/transform_v3_helpers.ml:2115-2118`, read) and the IS AFTER lowering
navigates the same Finite extraction chain (`transform_validate.ml:371-383`) ⇒ fails ⇒ rejects.
Same verdict, as the banner 45-50 claims. Verified statically from both implementations.

**Open-lower-bound class.** CABOL's bound views honor the closure boolean (strict ⇒ +1), Helios
`start` reads the raw value. They can diverge by one tick only for a finite STRICT lower bound, which
ledger-built contexts never carry (closed lower bounds; Phase 8 HTML: "open boundaries … after +1
normalization, forbidden infinite lower bounds"). The banner states this scoping itself (49-50:
"Ledger validity lower bounds are closed, where both spellings compare identically") — honest and
accurate; see O-6 for a record-completeness observation.

**Net acceptance relation** (banner 57-61, LIMITATIONS cabol §3, CBL-28): per redeemer, accepts
exactly the source's fence ∧ signature conjunction; unknown tags and missing datum reject. I
independently confirm this for every ledger-realizable context and every well-formed redeemer; the
one residual class (malformed known-tag redeemer encodings) is O-7 below and grants no transaction
acceptance the source does not already grant.

Purpose never swapped; no policy literal altered; nothing dropped without a record. **No finding.**

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is authority-sanctioned. Inventory (artifact line → sanction):

| Form | Sanction |
|---|---|
| A1 banner as col-7 `*` comments (1-12) | WORK-ORDER-TEMPLATE §7 field list; CBL-03; identical to accepted CU-005:1-12 |
| `IDENTIFICATION/CONTRACT-ID/AUTHOR/DATE-WRITTEN` (13-16) | CBL-03 (FC01:2-4) |
| `ENVIRONMENT DIVISION. CONFIGURATION SECTION. COMPILER-TARGET. CARDANO-UPLC-V3.` (63-65) | CBL-05 (FC01:10-12) |
| `WORKING-STORAGE SECTION. 01 WS-WORK. 05 WS-NOW PIC S9(18) USAGE COMP-5 VALUE 0.` (68-70) | FC05:38-40 verbatim; CBL-21/CBL-22 |
| Tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (74); `02 TX-INFO USAGE DATA TAG 0.` (75); 16 positional TxInfo slots with `FILLER USAGE DATA. *>` skips, `TIME-RANGE USAGE POSIX-TIME-RANGE` (83), `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (84-86) (76-93); `02 REDEEMER USAGE DATA.` (94); `SPENDING-INFO USAGE DATA TAG 1` / `SPENDING-REF TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` (96-99); `VESTING-DATUM USAGE DATA TAG 0 OPTIONAL` (102); typed datum fields (103-105) | LOCK:10-43 verbatim (same slot order, same comments; CREATOR added as the source's first datum field); CBL-09 (FAM-2/LD-C3); Phase 8 HTML (sha `454ed2ab…` matches style-guide pin) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (107) | LOCK:45; CBL-06 |
| Named verb-noun paragraph `VALIDATE-VESTING.` (108) | CBL-20 (the rule's own example, FC01:35) |
| `IF VESTING-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` (119, 143-145) | LOCK:47, 53-55 verbatim; Phase 8 LD-C3 OPTIONAL semantics |
| `EVALUATE MATCHING REDEEMER` — bare identifier scrutinee (120) | parser.mly:1625 (`scrutinee = IDENTIFIER`); CU-005:118 (r1 ACCEPT); CBL-14/15. (The qualified-scrutinee form rejected in CU-017 pilot-r1 is NOT used here.) |
| Nullary `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()` (121, 131) | parser.mly `when_constr_arm` (`separated_list` admits empty binds); shipped fixtures `test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol:29`, `blaster_current_datum_fields_accepts_theorem_test.cabol:40`; accepted CU-005:119/129/133, CU-017:121/123 (r2 ACCEPT) |
| `WHEN OTHER REJECT BECAUSE … END-EVALUATE` + `ACCEPT` inside the IF, `END-EVALUATE` unpunctuated mid-sentence (139-142) | CBL-14; CU-005:144-150 (ACCEPTED) has the identical punctuation pattern |
| `CALL "tx-valid-from" RETURNING WS-NOW` (124) | FC05:70 verbatim; CBL-25 documented-builtin spelling (LD-C4 registry — ledger entry read: "One documented builtin spelling for each COBOL invocation form"); registered at `src/cps/transform.ml:3571` |
| `IF WS-NOW IS NOT LESS THAN DEADLINE OF VESTING-DATUM` word relational + qualified reference (125-126) | CBL-13/CBL-12; GRAMMAR §6 `<condition>`; `IS NOT LESS THAN <qualified linkage field>` attested in shipped fixtures (`blaster_transaction_fee_compare_accepts_theorem_test.cabol:16,23` — COMP-5 vs `MIN-FEE OF FEE-REDEEMER`) |
| `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER DEADLINE OF VESTING-DATUM` (134-135) | qualified form LOCK:50-51; relation FC01:41, FC06:56; exact combination pinned by CBL-27 DO (CU-005:142-143 r1 ACCEPT; CU-041:85) |
| `VALIDATE SIGNATURE OF … OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (129-130, 136-138) | LOCK:48-49 verbatim; CBL-12/CBL-17 |
| `ACCEPT.` / `END CONTRACT CU-204-VESTING.` (142, 146) | LOCK:52, 56; CBL-01/CBL-07 |

No invented syntax; no cross-language leakage (no `==`/`&&`/host paths in code; source references live
in comments); single self-contained file, no COPY/imports/embedded UPLC (CBL-24, A7); grep for the
CBL-25 banned list (PROGRAM-ID, GO TO, GOBACK, STOP RUN, NEXT SENTENCE, STRING/UNSTRING, TRANSACTION
SECTION, REMARKS., SCRIPT-PURPOSE, SOURCE-/OBJECT-COMPUTER, CURRENT-TIME) → no hits.

The pre-lock route's rejection point (74:36, `USAGE DATA TAG 0`) is precisely the first LOCK-sanctioned
form — the same rejection LOCK itself records (style-guide A6 caveat: LOCK → exit 1, "Unknown keyword
'0'"). Route behavior is evidence, not the legality test; judged by sanction, every form passes. **No finding.**

## Class 3 — Idiomaticity (quality): PASS

The artifact reads as LOCK ∪ FC05 ∪ accepted-CU-005: the LINKAGE block is LOCK's verbatim (plus the
source's third datum field), the WS block is FC05's verbatim, the procedure is CU-005's accepted
`IF IS NOT OMITTED / EVALUATE MATCHING REDEEMER / WHEN CONSTR n () … / WHEN OTHER / END-EVALUATE /
ACCEPT / ELSE REJECT / END-IF.` skeleton with LOCK's qualified VALIDATE verbs. Fixed columns held
(col-7 `*`, Area A col 8, Area B col 12+, `*>` inline tails, numbered policy-step comments per
FC04 style at 110-117). Distinct reason literals per rejection (CBL-07). Naming per CBL-20/21/22.
Only observation: line 6 is 87 chars (the 64-hex source-sha256 banner field) — identical to accepted
CU-005:6 and CU-041:6, i.e. established campaign practice (O-4). **No finding requiring rewrite.**

## Class 4 — Honesty (blocking): PASS (one non-blocking observation, O-2)

Every testable claim audited against reality:

- **Banner claims**: redeemer tags (index.tsx 367/454 — substance true, line cites ±2, O-3); Helios
  `start` = triple field_0, errors on NegInf (helios.js:27327-27330 — exact); grammar line 150 offers
  only `AFTER | BEFORE` (exact — `docs/CABOL - Formal Grammar Specification.md:150`); BEFORE reads the
  range END (`transform_validate.ml:56` "ValidateTimeBefore … iff effective end < expiry"); `tx-valid-from`
  = LD-C4-registered documented spelling (ledger entry + FC05:70); "locked lower-bound view rejects an
  infinite bound with the same verdict" (transform_v3_helpers.ml:2115-2118); "Ledger validity lower
  bounds are closed, where both spellings compare identically" (transform_validate.ml:39-58 closure
  arithmetic); trace-labels-dropped (no acceptance effect); net relation (independently confirmed, Class 1).
- **LIMITATIONS cabol §1-§4**: trace drop ✓; cancel-leg spelling rationale ✓ (grammar line 150 exact);
  net-relation sentence present per CBL-28 ✓; no parameterized subroutines ✓ (none in artifact).
- **Uncertainty #3** (COMP-5 vs POSIX-TIME comparison unattested): honestly stated; grammar-legal; the
  VALIDATE-verb lowering already resolves Data-typed linkage fields as integer operands
  (`maybe_unwrap_int`, transform_validate.ml:391-395); fixture-attested for the word relational against
  a qualified COMP-5 linkage field (O-5).
- **Uncertainty #4** (NegInf claim reasoned, not executed): confirmed accurate as a characterization —
  and I verified it statically from both implementations myself.
- **VERIFICATION.md cabol block**: no fake data — command, exit 1, state, and first diagnostic line all
  reproduce byte-identically in my run (Class 6).
- **SOURCE.md**: row id, repo, pin, path, source sha256, MIT, base commit all match my own verification
  and the catalogue row; "Provenance verified by lane: yes" is a process claim I cannot audit directly —
  its result (correct pin/hash in the header) is confirmed.
- **One inaccuracy (O-2)**: LIMITATIONS uncertainty #1 calls CU-005/CU-017/CU-021/CU-039 "the accepted
  corpus set". CU-005 (pilot-r1 ACCEPT) and CU-017 (pilot-r2 ACCEPT) are accepted; CU-021/CU-039 are
  concurrent W1 siblings whose reviews are in flight (review-log.jsonl contains zero w1-r1 entries).
  The substantive attestation stands without them (CU-005:119/129/133, CU-017:121/123, Blaster
  fixtures), so no conclusion rests on the mislabel. This is a precedent-status overstatement in a
  controller-assembled companion, not fabricated verification data, not an overstated fidelity claim,
  and not a missing limitation — it does not meet the REJECT bar ("fabricated or dishonest evidence"),
  and the controller can rescope the sentence at integration.

**No blocking finding.**

## Class 5 — License/provenance (blocking): PASS (one non-blocking observation, O-1)

- Header (1-12) carries every A1 field per template §7: unit-id, corpus-row CC-0204, source-repo,
  source-commit pin, source-path, source-sha256 (matches my own hash), license MIT, purpose spending,
  base-commit (matches the campaign pin), date 2026-09-22, lane, reviewer.
- `reviewer: queued (a senior review is pending)` — round-1 artifact, so `queued` is the correct token
  (CBL-30(1): lanes write `queued`, controller fills after ACCEPT; the reviewer-id form appears only on
  already-reviewed artifacts). Parenthetical gloss matches sibling practice (CU-039:12, accepted this round).
- License: corpus row CC-0204 is MIT (catalogue-map.jsonl, read); the pinned checkout's `LICENSE` file
  reads "MIT License / Copyright (c) 2023 Context Solutions Inc." MIT is not GPL/AGPL — A8 clean.
- Catalogue cross-check: `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` row CC-0204 →
  unit_id CU-204-vesting, repo/commit/path/sha256 exactly as in the header.
- Date note: SOURCE.md says "Translation date: 2026-09-23" while the artifact header says 2026-09-22 —
  the controller assembled SOURCE.md at gate time (2026-09-23, matching coverage.jsonl); the artifact
  carries the lane's writing date. Both genuine; no action needed.
- **O-1**: header lane `w1-cc-0204-cabol` (11) and `AUTHOR. "W1-CC-0204-CABOL"` (15) are CC-row-based,
  while coverage.jsonl records this cell's lane as `w1-cu-204-cabol` and CBL-30(2) prescribes unit-based
  ids "matching coverage.jsonl" (CC-row-based header ids retired, S-9). The lane disclosed the token was
  dictated verbatim by its work order (LIMITATIONS uncertainty #5), and every W1 sibling shares the
  shape (CU-039 header 11 `w1-cc-0039-cabol`, verified). The CU-021 and CU-039 round-1 ACCEPT reviews
  both adjudicated this identically as a non-blocking controller reconciliation item (their O-3); I
  concur: the field is present, identifies the authoring lane under the name it was given, and the
  reconciliation target (coverage.jsonl's scheme, itself not the literal `wave-<unit-slug>` form) is the
  controller's to settle wave-wide. Not "missing or wrong" in the sense that would make the lane's
  header dishonest; flagged for integration.

**No blocking finding.**

## Class 6 — Parse evidence (blocking): PASS, reproduced

VERIFICATION.md cabol block records: command `dune exec cabol -- parse <artifact>` (via
`_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, first
diagnostic `…CU-204-vesting.cabol:74:36: …CU-204-vesting.cabol:74:36: Syntax error`.

My reproduction (2026-09-23, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.cabol:74:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.cabol:74:36: Syntax error

  74 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT=1
```

Byte-identical first diagnostic, same exit code, same rejection point as the recorded gate and as
coverage.jsonl's CU-204 cabol row (`parse_exit: 1`, `parse_state: parse-rejected-route-prelock`,
`artifact_sha256` matching my own hash). The rejection is the LOCK line `01 SCRIPT-CONTEXT USAGE DATA
TAG 0.` — the identical diagnostic LOCK itself produces at 10:36 (style-guide A6 caveat, re-verified
there 2026-09-22). Lines 1-73 (banner, divisions, WS block) pass the pre-lock route; the failure is
wholly attributable to the sanctioned locked surface. **No finding.**

---

## A6 determination: **a6_confirmed = true**

(a) Every locked-surface form the artifact uses is sanctioned by LOCK / Phase 8 authority / style
guide / grammar / shipped fixtures (Class 2 inventory — each row cites its sanction).
(b) The parse failure is reproduced by me and logged in VERIFICATION.md (and coverage.jsonl), with the
rejection point being a sanctioned locked form, not an unsanctioned construct.
⇒ Disposition `accepted-pending-route` (rubric §5). The artifact must NOT be weakened to satisfy the
pre-lock route.

## Non-blocking observations (for the controller; no revise lane required)

- **O-1** Lane id: header `w1-cc-0204-cabol` / AUTHOR `W1-CC-0204-CABOL` vs coverage.jsonl
  `w1-cu-204-cabol`; CBL-30(2) reconciliation is wave-wide (all W1 siblings share the shape; CU-021
  O-3 and CU-039 O-3 rule the same way). Controller may harmonize headers or coverage at integration.
- **O-2** LIMITATIONS cabol uncertainty #1: "accepted corpus set (CU-005/CU-017/CU-021/CU-039)" —
  CU-021/CU-039 had no recorded verdict at authoring (review-log.jsonl: 0 w1-r1 entries). Correct
  scope: CU-005 (r1 ACCEPT) + CU-017 (r2 ACCEPT) + Blaster fixtures. Substance unaffected.
- **O-3** Banner line 27 cites "pages/index.tsx 365 … 455"; the ConstrData lines are at 367 (Claim)
  and 454 (Cancel). ±2-line citation drift; substance verified true.
- **O-4** Line 6 is 87 chars (>72) — unavoidable for the 64-hex sha field on one line; identical to
  accepted CU-005:6 / CU-041:6; pre-lock route does not object (first failure is 74:36).
- **O-5** `IF WS-NOW (COMP-5) IS NOT LESS THAN DEADLINE (USAGE POSIX-TIME)` mixes a WS integer with a
  LOCK-typed datum field — grammar-legal, fixture-attested for the relational against a qualified
  COMP-5 linkage field (blaster_transaction_fee_compare:16,23), Data-field integer unwrapping exists
  in the lowering (transform_validate.ml:391-395), but the exact type mix is unexercised — as the lane
  itself disclosed (uncertainty #3). Post-lock route should exercise it.
- **O-6** The one-tick open-lower-bound class is argued in the artifact banner (45-50) but not
  restated in the LIMITATIONS cabol section (the karda/cardalog sibling sections record their
  one-tick classes explicitly). Controller may mirror the sentence for cross-language symmetry;
  the disclosure exists and is accurate where it stands.
- **O-7** Tag-only dispatch: cabol `EVALUATE MATCHING` checks the constr tag and ignores surplus
  payload fields (transform.ml:3980-3996: empty binds ⇒ fields never inspected), so a malformed
  `Constr 0 [junk]` redeemer would run the Cancel arm under the same fence + creator signature.
  Helios's host-side enum decoder is arity-strict (helios.js:13384-13389 "unexpected number of
  fields"); I could not statically resolve whether the generated on-chain decoder enforces arity for
  fieldless variants (no execution permitted). Worst case, the artifact is more permissive only on
  malformed encodings of known tags and grants no transaction acceptance the source lacks (any such
  tx is equally accepted via the well-formed fieldless redeemer under the same signature + fence).
  Same class as the accepted CU-005/CU-021/CU-039 nullary arms; recorded for the post-lock test suite.
- **O-8** `_build/install/default/bin/cabol` predates the review; my reproduction matches the recorded
  gate byte-for-byte, so the evidence stands regardless (no build was run — builds are forbidden to me).

## Checks run (all by me, this session, from the repo root unless absolute)

1. `shasum -a 256` on the artifact → `68ea80cf…d250` (matches ask + coverage.jsonl).
2. `shasum -a 256` on the corpus `vesting.hl` → `035686d8…0992` (matches ask + SOURCE.md + catalogue row).
3. Read in full: artifact (147 lines), `vesting.hl` (35 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `_build/install/default/bin/cabol parse examples/…/CU-204-vesting.cabol` → exit 1, diagnostic reproduced verbatim (Class 6).
5. Read in full: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`, `sections/cabol.md` (CBL-01..30), `test/family/locked_fc01/family_vesting_claim.cabol`, `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol`.
6. `shasum -a 256` on LOCK → `e04afa5e…e3c` and PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4` (both match style-guide pins); grepped the HTML for OPTIONAL / USAGE DATA TAG / LD-C3 / FAM-2 (27 hits) and read the LD-C3 OPTIONAL and SCRIPT-PURPOSE passages.
7. `grep -n "VALIDATE TIME-RANGE IS" "docs/CABOL - Formal Grammar Specification.md"` → line 150 exactly as the banner cites; read §5-§6 rules (140-165).
8. Greps: FC01:41 / FC06:56 `IS AFTER`; CU-005:143, CU-021:124, CU-039:151, CU-041:85 `IS AFTER` (banner "matching" claim); nullary `WHEN CONSTR n ()` in Blaster fixtures + corpus; `IS NOT LESS THAN` fixtures; `EVALUATE MATCHING REDEEMER` siblings.
9. Read `src/cps/transform.ml:2690-2712` (tx-valid-from contract + registration :3571), `src/cps/transform_v3_helpers.ml:2095-2160` (closure-honoring bounds, NegInf error), `src/cps/transform_validate.ml:30-120, 355-400` (ValidateTimeAfter lowering: `deadline < effective start`), `src/parser/parser.mly:1625-1655` (EVALUATE MATCHING grammar), `src/cps/transform.ml:3930-3998` (arm dispatch, tag-only).
10. Verified corpus citations statically (read-only): `vesting/pages/index.tsx` ConstrData lines (367/454); `vesting/src/helios.js:27327-27330` (`__helios__timerange__start`) and 13340-13400 (host enum decoder arity); repo-root `LICENSE` = MIT.
11. Read campaign ledgers READ-ONLY: `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (CC-0204 row), `coverage.jsonl` (CU-204 rows: sha, lane, parse state, diagnostic), `review-log.jsonl` (pilot verdicts for CU-005/CU-017; zero w1-r1 entries). No ledger written.
12. Read sibling round-1 dossiers CU-021-cabol / CU-039-cabol REVIEW.md (for wave-consistent adjudication of O-1/O-4-type items; my verdict is formed from my own evidence).
13. `awk 'length > 72'` over artifact + LOCK; grep for CBL-25 banned constructs and `==` → results as reported.
14. `phase8-action-ledger.json`: extracted the LD-C4 entry (read-only).

## Checks NOT run / not possible

- No `dune build`, no `make`, no test suites (forbidden by the ask); the parse reproduction used the
  pre-existing installed binary and matched the recorded gate exactly.
- No compilation of the artifact to UPLC — impossible at the base commit (pre-lock route rejects the
  sanctioned locked LINKAGE; that is the A6 state, not a defect).
- No execution of any corpus code (hard law); all corpus-side facts established by reading.
- The W1 work order given to the authoring lane is not in the repo; "lane token dictated verbatim by
  the work order" (LIMITATIONS uncertainty #5) could not be verified against the original document —
  treated as an unaudited process claim (its wave-wide shape is corroborated by CU-117/CU-021/CU-039
  disclosures and the sibling reviews).
- On-chain Helios enum-decoder arity for fieldless variants not resolved to certainty (O-7) — would
  require executing the vendored compiler, which is forbidden.
- I did not review the sibling-language artifacts of this unit (out of scope; one artifact per review).

## Writes

Only this REVIEW.md and the accompanying SHA256SUMS, inside
`lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-204-vesting-cabol/`. No ledger,
artifact, companion, src/, test/, examples/, or migration-dossier file was touched.
