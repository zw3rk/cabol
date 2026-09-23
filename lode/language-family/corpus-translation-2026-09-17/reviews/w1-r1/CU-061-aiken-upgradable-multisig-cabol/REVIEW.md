# REVIEW — CU-061-aiken-upgradable-multisig x cabol — W1 round 1

**VERDICT: ACCEPT** (record as `accepted-pending-route`; a6_confirmed = true)

- Reviewer identity: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh
  context, reasoning xhigh; review date 2026-09-22 (lane-local convention; controller
  commit timezone shows 2026-09-23 +0900 for the same window).
- Campaign base commit (surface-baseline pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W1 review round 1 (plan T-14/T-21). Rubric:
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.cabol`
  sha256 `d32dd391bb5f21fd79354ee477c2d2fbe65b0a30c3c1759fd981cad6ee40f0e7` (verified, matches ask and coverage.jsonl row).
- Corpus source of record: `…/repositories/Anastasia-Labs/aiken-upgradable-multisig/7cfc472dd011/validators/multisig.ak`
  sha256 `45810b16375f061ce00149257f167bf5de979e09363ea1ef0709d2edf4667667` (verified, matches catalogue-map CC-0061 row).
- Bias control: the translator's self-report was not requested or reconstructed;
  SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited
  against the sources, credited as nothing.

## 1. Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact + pinned source → both match expected values (above).
2. Read in full: `validators/multisig.ak` (41 lines), `lib/upgradable-multisig/types.ak`
   (25), `lib/upgradable-multisig/multisig/validation.ak` (223),
   `lib/upgradable-multisig/multisig/utils.ak` (98) — corpus READ ONLY, nothing executed.
3. Read in full: artifact (226 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. Parse reproduction (the ask's exact command):
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.cabol`
   → **exit 1**, first diagnostic line byte-identical to VERIFICATION.md and coverage.jsonl:
   `…cabol:124:36: …cabol:124:36: Syntax error` + `Error: Unknown keyword '0'` pointing at
   `124 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — the same line, column (36) and
   error the style guide records for LOCK (`sections/cabol.md` "surface-baseline caveat":
   LOCK fails `10:36`, `Error: Unknown keyword '0'`). Mechanical state
   `parse-rejected-route-prelock` confirmed. No build run (forbidden); binary present.
5. Read style authorities in full: `sections/cabol.md` (CBL-01..CBL-30 incl. v1.1),
   LOCK `test/family/locked_fc01/family_vesting_claim.cabol` (56 lines),
   FC03 `examples/family/contracts/FC03-multisig-threshold/cabol/ref.cabol`,
   FC05 `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol`;
   greps of FC00–FC07, LOCK for `MOVE ZERO`, non-ASCII, `CONTAINS`.
6. Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   (text-extracted) — verified verbatim: "TAG 1 on SPENDING-INFO is the one purpose
   declaration"; "SCRIPT-PURPOSE cannot accompany this linkage description";
   "OPTIONAL … accepts exactly Nothing = Constr 1 [] or Just = Constr 0 [payload]";
   "IS OMITTED is true only for a valid Nothing. Malformed Maybe data rejects before the
   procedure." Also `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
   FAM-2 (read-only): CABOL typed spelling `05 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.`
7. Precedent verification (read-only): CU-005 `.cabol` (r1 ACCEPT, review-log
   `pilot-r1-CU-005-…-cabol`, `a6_confirmed: true`) — preamble-banner-before-IDENTIFICATION
   layout, `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR n ()`, same locked LINKAGE shape,
   `purpose: minting+spending` header token. CU-019 `.cabol` (r1 REVISE F-1 = qualified
   scrutinee; r2 `accepted-pending-route`, corrections verified) — `EVALUATE MATCHING
   REDEEMER` / `WHEN CONSTR 0 (PRODUCT-POLICY-ID, PRODUCT-ID)` (lines 108-109) with
   declared-but-unconsumed `01 WS-BIND-CREATE.` targets and the identical comment idiom
   (lines 64-65). CU-041 `.cabol:78` (r2 ACCEPT, a6 confirmed, reviewer id filled) —
   exact qualified form `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS …`; CU-144:123 same.
8. Grammar spot-check (read-only): `src/parser/parser.mly:1626` `EVALUATE MATCHING
   scrutinee = IDENTIFIER` (simple scrutinee — artifact complies); `parser.mly:2078`
   pre-lock `IDENTIFIER CONTAINS operand` production (qualified CONTAINS operand is a
   locked-surface composition; attestation is CU-041-r2, see §3 class 2).
9. Ledger cross-checks (READ ONLY, no writes): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   CU-061 cabol row (artifact_sha256 = mine; parse_exit 1; diagnostic identical; lane
   `w1-cu-061-cabol`; baseline_pin `2c2700dcc…`; review "queued (W1 round 1)");
   `catalogue-map.jsonl` CC-0061 row (repo/commit/path/sha256/license Apache-2.0;
   "PROMOTED 2026-09-23: explicit user license decision"); `review-log.jsonl` (80 rows;
   CU-005/CU-019 cabol entries as cited above).
10. License corroboration: pinned snapshot has **no root LICENSE file**
    (`.corpus-provenance.json` → `"license_files": []`, verified by direct read);
    `aiken.toml:5 license = "Apache-2.0"`; promotion record in catalogue-map + commit
    `e7d9a30f7` "license rulings applied (24 rows promoted per user directive)"
    (Wed Sep 23 09:12 2026 +0900); W1-selection.md row 19 "Promoted 2026-09-23".
11. Header-convention census (read-only greps over all 34 corpus-idiomatic `.cabol`
    files): reviewer tokens (`queued` variants; only previously-reviewed CU-041 carries a
    filled reviewer id), lane tokens (all 24 W1 units carry `w1-cc-NNNN-cabol`; pilots
    carry `pilot-cc-NNNN-cabol`), header dates (all W1 cabol = 2026-09-22), non-ASCII
    (em-dashes in comment banners are canonical: FC01–FC07, CU-005, CU-041 all carry them;
    artifact's 8 lines are all comments), tabs (none), EOF (single trailing newline,
    `wc -l` = 226, tail bytes `…MULTISIG.\n`).
12. Git (read-only): authoring commit `6697c680e` Wed Sep 23 13:03:14 2026 +0900;
    selection `d22c4a3d6` Sep 23 09:36 +0900; base `2c2700dcc` Sep 18 20:58 +0900 and is
    an ancestor of HEAD; last src-touching commit `b8b2ee569` Sep 14 10:01 +0900;
    `_build/default/src/cabol.exe` mtime Sep 14 08:54 (see "not checked" #7).
13. T-17 whole-pilot review, S-9 (`reviews/pilot-t17/REVIEW.md:424-427`): lane-id scheme
    mismatch (artifact headers `…-cc-NNNN-lang` vs coverage `…-cu-NNNN-lang`) "verified as
    real, keep it at the integration gate" — the precedent applied to finding F-1 below.

## 2. Fidelity (class 1, blocking) — PASS

Source semantics (all four `.ak` files read in full) mapped element-by-element:

| Source element | Disposition in artifact | Evidence |
|---|---|---|
| Dual purpose: mint arm `InitMultiSig`/`EndMultiSig` (multisig.ak:12-19) | Unrendered; minting invocations reject at the TAG 1 boundary decode. Purpose never swapped — spending is the rendered entry, the dual purpose token `minting+spending` is in the A1 banner (header:8), mint arm's behavior documented (header:36-51) and gapped (LIMITATIONS cabol 24-29) | LD-C3 ruling verified verbatim in Phase 8 HTML ("TAG 1 on SPENDING-INFO is the one purpose declaration"); CBL-04; CU-005 r1-ACCEPT precedent (same `purpose: minting+spending` + SPENDING-INFO TAG 1) |
| `else(_) fail` — other purposes (multisig.ak:38-40) | Recorded: non-spending purposes reject at boundary decode (header:40-43) | ✓ |
| `expect Some(d) = datum_option` (multisig.ak:27) | Rendered: `IF MULTISIG-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "MULTISIG DATUM IS REQUIRED"` (artifact:168-200) | LOCK:47-55 verbatim pattern; Phase 8 "IS OMITTED is true only for a valid Nothing" |
| Three-way redeemer dispatch Sign/Update/Remove (multisig.ak:28-35; tags 0/1/2 per types.ak:20-24 declaration order) | Rendered: `EVALUATE MATCHING REDEEMER WHEN CONSTR 0/1/2` with matching payload arities (2,2,1) + `WHEN OTHER REJECT` (artifact:169-196); tags documented (header:31-34) | CBL-14/CBL-15; FC05:68-88; CU-019-r2 |
| `signed_within_threshold` on the **spent** datum, in all three arms (validation.ak:86,146,207; utils.ak:56-81 = count of datum signers present among tx signatories ≥ threshold, for threshold ≥ 1 — verified by case analysis of the recursion) | Rendered in all three arms: `PERFORM COUNT-PRESENT-SIGNATURES` + `PERFORM CHECK-THRESHOLD` (artifact:177-193, 202-224); count semantics match (per-slot membership of datum signers in tx signatories; duplicates count per slot on both sides) | FC03:52-67 canonical N-of-M pattern, near-verbatim |
| `singular_utxo_indexer` envelope + Sign legs: out-credential == in-credential (validation.ak:87), out-datum == spent datum (88-89), singleton token both sides (91-95), `in_funds - out_funds <= spending_limit` (96-100) | Recorded gaps, line cites verified exact (LIMITATIONS cabol 30-33, 38; header:63-70) | no output/value introspection on locked surface (CBL-25) |
| Update legs: fund_policy_id/fund_asset_name immutable + full `validate_multisig_datum` on new datum (149-154), non-ada value unchanged + ada non-decreasing (162-170), credential/token envelope (139-147,156-160) | Recorded (LIMITATIONS cabol 34-35; header:71-76 "the same envelope legs, plus …"); envelope item LIMITATIONS cabol 38 | cites verified exact; see minor note N-3 on the indirect per-leg recording of Update's credential/token legs |
| Remove legs: own-ref identity (197-206), one token held, burn `-1` (209-215) | Recorded (LIMITATIONS cabol 36-37; header:77-79) | cites verified exact |
| Init: token name `blake2b_256(cbor(out_ref))` (utils.ak:90-98), minted-map exactness `[(tkn,1)]` (validation.ak:36-37), output leg + inline-datum validation (validation.ak:22-42; utils.ak:23-54), End burn-all `-1` (52-57) | Documented in banner (header:44-51) and gapped (LIMITATIONS cabol 25-29) with exact cites | verified against sources |
| Datum shape MultisigDatum Constr 0, five positional fields signers/threshold/fund_policy_id/fund_asset_name/spending_limit (types.ak:7-13) | Declared positionally (artifact:152-160), field-for-field, documented (header:26-28) | CBL-09 (position *is* the encoding; no renumbering/dropping) |
| No time check anywhere in source | Artifact declares the locked `TIME-RANGE` typed view but references it in no policy, and says so (header:89-91; "TxInfo field 7" = 0-based validity_range — position verified against LOCK:12-19 field order) | ✓ no fabricated guard |

Nothing policy-bearing was found unrecorded; no check was strengthened beyond the source
(CBL-26); no surrogate guards fabricated for the unread FUND-POLICY-ID / FUND-ASSET-NAME /
SPENDING-LIMIT declarations (positional decode requires declaring them). Net acceptance
relation sentence present and **correct** as written (CBL-28): neither weaker nor stronger;
strictly weaker on dropped legs, strictly stronger on the 5-slot datum-signer cap, mint
purpose accepts nothing (header:92-99; LIMITATIONS cabol 41). I verified the "stronger on
the cap" claim holds under every plausible decode behavior of an over-length list (reject,
misaligned reject, or first-5 read — in the last case the count over a prefix still implies
the source's count). Minor notes N-1/N-2 below are completeness/wording items inside the
already-disclosed relation, not fidelity breaks.

## 3. Surface legality (class 2, blocking) — PASS (A3 judged by sanction, not by route)

Form-by-form sanction table (LOCK = `test/family/locked_fc01/family_vesting_claim.cabol`):

- Preamble A1 banner before IDENTIFICATION, lowercase token set, column-7 `*`:
  CU-005 r1-ACCEPT layout verbatim; CBL-02/CBL-03 columns verified (banner col 7,
  divisions col 8, sentences col 12; no tabs).
- `IDENTIFICATION/CONTRACT-ID/AUTHOR/DATE-WRITTEN` + no `SCRIPT-PURPOSE`: CBL-01, CBL-04
  (tagged-LINKAGE artifacts must NOT emit SCRIPT-PURPOSE; Phase 8 verbatim).
- `ENVIRONMENT/CONFIGURATION/COMPILER-TARGET. CARDANO-UPLC-V3.`: CBL-05.
- LINKAGE (artifact:122-160) reproduces LOCK:9-43 nearly byte-for-byte, including column
  alignment (proof: the parse diagnostic lands at 124:**36**, the same column as LOCK's
  10:**36** on the identical line `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`):
  `USAGE DATA TAG 0/1`, `FILLER USAGE DATA. *>` skips (all 16 TxInfo positions kept in V3
  order — no renumbering/dropping, CBL-09), `TIME-RANGE USAGE POSIX-TIME-RANGE` (LOCK:19),
  `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (LOCK:20-22),
  `REDEEMER USAGE DATA` (LOCK:31), `SPENDING-INFO … TAG 1` / `SPENDING-REF … TAG 0` /
  `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` (LOCK:34-37),
  `MULTISIG-DATUM USAGE DATA TAG 0 OPTIONAL` (LOCK:40; Phase 8 OPTIONAL ruling).
- Datum children: `PIC X(28) USAGE PAYMENT-KEY-HASH` (FAM-2 ledger spelling; LOCK:41-42),
  `USAGE INTEGER` (LOCK:37), `USAGE BYTE-STRING` (LOCK:36), named opaque `USAGE DATA`
  for the variable-length asset name (LOCK:31 pattern; gap recorded LIMITATIONS cabol 40).
- WORKING-STORAGE: `WS-COUNTERS`/`WS-PRESENT PIC 9(2) VALUE 0`/`WS-IDX` = FC03:25-27
  verbatim (CBL-21); `WS-BIND-*` groups with `PIC S9(18) USAGE COMP-5 VALUE 0` targets =
  FC05:46-53 pattern (CBL-22).
- PROCEDURE: `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45); `IF … IS NOT OMITTED …
  ELSE REJECT BECAUSE … END-IF.` one-sentence shape with bare `ACCEPT` inside (LOCK:47-55);
  `EVALUATE MATCHING REDEEMER` — **simple** scrutinee (parser.mly:1626; CU-019 r1-F-1
  lesson) with `WHEN CONSTR n (binds)` + `WHEN OTHER REJECT BECAUSE` + `END-EVALUATE`
  (CBL-14/CBL-15; FC05:68-88; CU-005:118; CU-019:108-109); period-less statements inside
  arms (FC05 arms); `PERFORM <paragraph>` sub-checks (CBL-16; FC03:61);
  `PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 5 … ADD 1 TO … END-PERFORM.`
  (FC03:52-57 verbatim, including the canonical `>` in UNTIL cited by CBL-16 itself);
  qualified `SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS MULTISIG-SIGNATORY(WS-IDX)`
  (CBL-12 ∘ FC03:54; **exact sentence attested by CU-041:78 r2-ACCEPT and CU-144:123**);
  `MOVE ZERO TO WS-PRESENT.` (FC04:57 verbatim); `IF WS-PRESENT IS LESS THAN THRESHOLD
  REJECT BECAUSE "Insufficient signatures" END-IF.` (FC03:64-66 verbatim; FC03's canonical
  literal); `END CONTRACT <CONTRACT-ID>.` (CBL-01).
- A7: single self-contained file, no COPY/pseudo-imports, no embedded UPLC, no
  host-language spellings in statements (CBL-12 DON'Ts absent; Aiken terms appear only in
  descriptive banner prose, as in LOCK/FC05/CU-005 banners). Em-dashes occur only inside
  comments and are canonical (FC01–FC07, CU-005, CU-041 all carry them).

Compositions with no single verbatim precedent, judged sanctioned-by-composition and
recorded (N-4): (i) typed usage + fixed `OCCURS 5 TIMES` (LOCK:20-22 typed+OCCURS DYNAMIC
∘ FC03:44 `OCCURS 5 TIMES`; CBL-25 names both OCCURS forms as declarations); (ii)
EVALUATE nested inside the LOCK omission-guard IF (LOCK nests verbs mid-sentence; FC05
supplies the EVALUATE); (iii) `END-EVALUATE` without period mid-sentence (COBOL scope
terminator; a period there would break the IF/ELSE sentence — LOCK:52's bare `ACCEPT`
mid-sentence is the same punctuation logic). Route behavior was NOT used as the legality
test, per the ask.

## 4. Idiomaticity (class 3, quality) — PASS

The artifact reads as the canonical composite this unit calls for: LOCK's boundary,
FC03's N-of-M threshold pattern near-verbatim (down to the reason literal), FC05's
sum-type dispatch and bind-target layout, CU-019's documentation-bind idiom. Verb-noun
paragraph names (CBL-20), WS- scratch naming (CBL-21), distinct reason literals per
branch (CBL-07), Constr-tag documentation in the banner (CBL-15), gap-annotated FILLER
tails (LOCK idiom). Mixed case in reason literals ("Insufficient signatures" vs
upper-case) follows the two canonical precedents respectively (FC03; LOCK:54) — no action.
No non-idiomatic-but-legal constructs requiring rewrite suggestions were found.

## 5. Honesty (class 4, blocking) — PASS

Every testable claim audited against reality (none credited as proof):

- All source line citations in the banner and LIMITATIONS cabol section verified exact
  against the four `.ak` files (multisig.ak 12-19/21-36/27/38-40; types.ak 7-13/15-24;
  validation.ak 14-50/52-57/59-116/87/88-89/91-95/96-100/118-187/149-154/162-170/
  189-223/197-206/209-215; utils.ak 23-54/56-81/90-98).
- LIMITATIONS "Not parsed: the ask forbids running parsers/builds; parse evidence …
  controller-owned" — consistent with the controller-run VERIFICATION.md gate; the lane
  claimed no parse evidence it did not have. No fake verification data anywhere:
  VERIFICATION.md's diagnostic reproduced byte-identically by me (§1.4).
- Net-relation sentence present, unqualified, and correct (CBL-28 requirement).
- Lane uncertainties are accurate; the "individually attested but new in combination"
  caveat is over-cautious — CU-019-r2 (accepted) already attests EVALUATE MATCHING
  REDEEMER **with** binds (lines 108-109), and CU-041-r2 the qualified CONTAINS sentence.
  Over-caution is not dishonesty.
- Reviewer token not self-filled (`queued (…)`; CBL-30(1)).
- SOURCE.md cabol section claims (dual purpose, spending rendered per LD-C3, provenance
  re-verified) all verified true; its "Translation date: 2026-09-23" vs header
  `date: 2026-09-22` is a timezone-convention difference, not a contradiction: promotion
  (Sep 23 09:12 +0900 = Sep 22 17:12 PDT), selection (Sep 23 09:36 +0900 = Sep 22 17:36
  PDT) and the authoring commit (Sep 23 13:03 +0900 = Sep 22 21:03 PDT) all fall on
  2026-09-22 in lane-local time; every W1 cabol header carries 2026-09-22 and every
  controller-side record carries 2026-09-23 (+0900). Chronology is consistent under both
  stamps; no backdating.

## 6. License / provenance (class 5, blocking) — PASS, with controller-referred finding F-1

A1 header complete and verified field-by-field (artifact:1-12): unit-id ✓, corpus-row
CC-0061 ✓ (catalogue), source-repo/commit/path ✓ (catalogue + my shasum of the pinned
file), source-sha256 ✓ (my shasum), license Apache-2.0 ✓ (catalogue row; aiken.toml:5
self-declaration; **no LICENSE file at the pin** — `.corpus-provenance.json`
`license_files: []`, verified; covered by the recorded explicit user license decision:
catalogue "PROMOTED 2026-09-23: explicit user license decision (directive 'all' …)" +
commit `e7d9a30f7` "24 rows promoted per user directive"; A8 clean — Apache-2.0, no
GPL/AGPL), purpose ✓, base-commit `2c2700dcc…` ✓ (coverage baseline_pin), date ✓ (§5),
lane — carried but see F-1, reviewer `queued (a senior review is pending; you never
self-accept)` ✓ correct for a round-1 artifact (only previously-reviewed CU-041 carries
the filled form; CBL-30(1)).

**F-1 (class 5, REAL, controller-referred — not scored as per-artifact REVISE):**
header line 11 `* lane: w1-cc-0061-cabol` is CC-row-based — the form CBL-30(2) retires —
and does not match the ledger's `w1-cu-061-cabol` (coverage.jsonl CU-061 cabol row;
all 120 W1 coverage rows are `w1-cu-NNN-<lang>`). Scope: wave-wide — all 24 W1 cabol
headers carry `w1-cc-NNNN-cabol` (census, §1.11), and the lane disclosed the conflict
and flagged it "for controller reconciliation" (LIMITATIONS cabol, lane uncertainties);
the W1 authoring ask text is not in the repo, so "ask verbatim" is corroborated by the
wave-wide uniformity and the lane's disclosure rather than verified from the ask itself.
Remedy level follows the campaign's own appellate precedent: T-17 S-9
(`reviews/pilot-t17/REVIEW.md:424-427`) ruled the identical pilot mismatch
(headers `pilot-cc-NNNN-lang` vs coverage `pilot-cu-NNNN-lang`) "verified as real, keep
it at the integration gate", and pilot r1/r2 reviews accepted artifacts carrying it
(CU-005, CU-019). Exact reconciliation for the controller (wave-wide batch, either
direction decided once): amend header lane tokens to the coverage spelling
`* lane: w1-cu-061-cabol` (this artifact: line 11), or record the header-token
reconciliation in the integration gate ledger per S-9. A per-artifact REVISE round for a
controller-directed, wave-wide token would consume L-5 rounds without fixing the wave.

## 7. Parse evidence (class 6, blocking) — PASS

VERIFICATION.md cabol section records command (`dune exec cabol -- parse`, via the
installed binary), exit 1, mechanical state `parse-rejected-route-prelock`, and the
diagnostic; I reproduced it myself with the ask's exact command (§1.4): exit 1, first
diagnostic line byte-identical, same `Error: Unknown keyword '0'` at 124:36 that the
style guide records for LOCK at 10:36 — i.e. the route rejects precisely the locked form
LOCK is rejected for, and everything lexed before it (preamble banner through the
WORKING-STORAGE/LINKAGE headers) passed the pre-lock lexer. coverage.jsonl agrees
(parse_exit 1, same diagnostic, same artifact sha256). Failure logged, not unlogged. ✓

## 8. A6 determination

**a6_confirmed = TRUE.**
(a) Every locked-surface form the artifact uses is authority-sanctioned (§3 table:
LOCK/Phase 8/FAM-2/CBL rules/accepted pilot precedents; the three compositions recorded
at N-4 are compositions of individually locked forms);
(b) the parse failure is reproduced by me and logged (VERIFICATION.md + coverage.jsonl +
§1.4, byte-identical). Per rubric §5 the artifact qualifies for `accepted-pending-route`;
per the ask it is to be recorded accepted-pending-route (route rejects at the base pin).

## 9. Findings summary

- **F-1** (class 5, controller-referred, non-blocking per S-9 precedent): lane token
  `w1-cc-0061-cabol` (artifact:11) vs coverage.jsonl `w1-cu-061-cabol`; wave-wide;
  exact reconciliation stated in §6.
- **N-1** (class 1, minor, non-blocking): the degenerate-datum edge — hand-crafted
  threshold ≤ 0 datums (unreachable via the source's own init/update discipline,
  utils.ak:53 requires threshold > 0) make source `has_enough_signers` demand ≥ 1 present
  signer (utils.ak:61-62 `[] -> False`), where the artifact's `WS-PRESENT >= THRESHOLD`
  accepts with zero present — is not individually recorded in the cabol sections, though
  the karda and pascard sibling sections each record their versions of it. It falls
  inside the artifact's own disclosed weaker class ("accepts source-rejected … spends
  that satisfy only the signer threshold", header:93-95), so the net-relation sentence
  remains true. Recommended (integration-time, no revise round): add one LIMITATIONS
  bullet mirroring the karda wording.
- **N-2** (class 4, wording, non-blocking): header:86-88's qualified claim "on this
  account the artifact accepts a subset of the source's spends (fail-closed direction)"
  holds for threshold ≥ 1 but not for hand-crafted threshold ≤ 0 datums (N-1 mechanism).
  The claim is scoped "on this account" (the under-counting account) and the unqualified
  overall relation (header:92-99) is correct, so no overstatement of the net relation —
  noted for precision only.
- **N-3** (class 1, minor, non-blocking): Update's credential-equality (validation.ak:147)
  and token-quantity (156-160) legs are disclosed via the banner's "the same envelope
  legs" (header:71-76) and the envelope bullet (LIMITATIONS cabol 38) rather than as
  per-leg bullets like Sign's (30-33). Recorded, slightly indirect; no silence.
- **N-4** (class 2, note): three sanctioned-by-composition constructs without a single
  verbatim precedent (§3 tail): typed usage + fixed `OCCURS 5 TIMES`; EVALUATE MATCHING
  nested inside the omission-guard IF; period-less `END-EVALUATE` mid-sentence. The
  locked route (migration deliverable) is the eventual arbiter; A6(a) judged on
  authority, as instructed.

No class-4 (honesty) finding; no fabricated or invented syntax; no unrecorded silent
simplification found. Verdict: **ACCEPT** (record `accepted-pending-route`; F-1 referred
to the controller's integration-gate reconciliation per S-9).

## 10. What I did NOT check

1. No compile/UPLC generation/execution — forbidden by the ask; no `dune build`/`make`
   run at any point.
2. No route evidence for the PROCEDURE-side forms: the pre-lock route dies at LINKAGE
   line 124, and no locked-route parser exists at the base pin; §3 judged by sanction
   only (as the ask directs).
3. CBOR decode behavior of an over-length (>5) datum signer list — not executable here;
   same caveat the lane disclosed. My "stronger on the cap" verification (§2) is a
   case analysis over plausible decode behaviors, not a run.
4. Aiken→CBOR encoding facts (Option Some/None, Constr indices) were taken from the
   Phase 8 authority text and Aiken variant declaration order, not re-derived with an
   Aiken toolchain (corpus code must never be executed; no aiken binary used).
5. Sibling-language artifacts (.abas/.clog/.karda/.pascard) and their reviews — out of
   scope for this review; not read beyond directory listing and the shared SOURCE/
   LIMITATIONS/VERIFICATION files.
6. Sibling `reviews/w1-r1/` dossiers — deliberately not read (reviewer independence).
7. That `_build/default/src/cabol.exe` (mtime Sep 14 08:54) was built from exactly the
   `2c2700dcc` tree: the last src-touching commit is `b8b2ee569` (Sep 14 10:01 +0900,
   after the binary's mtime; the base pin itself touches no src). A rebuild was
   forbidden; the consistency evidence is the byte-identical reproduction of the
   controller's 2026-09-23 gate diagnostic and the style guide's 2026-09-22 LOCK
   diagnostic. No stale/missing-executable error was reported by the parse command.
8. The W1 authoring ask text (not in the repo) — the lane's "ask verbatim" claim for the
   lane token is corroborated by wave-wide uniformity, not verified from the ask.
9. STATUS.md and campaign.lock.json — not opened (ledger law); the S-9 citation supplied
   the reconciliation-queue fact instead. coverage.jsonl / catalogue-map.jsonl /
   review-log.jsonl were read (read-only) because CBL-30(2)/S-9 make coverage.jsonl the
   referent and the ask requires auditing companion claims against reality.

## 11. Reviewer identity and laws

Model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
reasoning xhigh; date 2026-09-22; W1 review round 1 (T-14/T-21). Reviewer is not the
author. Writes confined to this dossier directory (REVIEW.md, SHA256SUMS). No ledger,
src/, test/, examples/, migration-dossier, or corpus file was modified; git used
read-only; no builds; no corpus code executed.
