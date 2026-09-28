# REVIEW — CU-132-cardano-options-catalyst-milestone × cabol (W4 round 1)

- **Verdict:** REVISE (one exact correction; all other classes pass)
- **Reviewer:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), Kimi allowance exhausted
- **Date:** 2026-09-28
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Round:** W4 review round 1 (campaign plan T-21)
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.cabol
  (sha256 a8e3ad65148c0a413643837a427fca817c9aec07e9c369ae9dec2ff3bf8a7b26 —
  verified by me, see SHA256SUMS)
- **Source of record:** geniusyield/cardano-options-catalyst-m2 @
  5becc49909e32187a59f883ccde5e55d1fd388a5, aiken/options/validators/option.ak
  (sha256 fd2a8709ea08b739f701849fb6f2481b5747d279778ec2f82d596f98688db25b —
  verified by me; read in full, 430 lines, plus sibling
  lib/geniusyield/options/types.ak)
- **a6_confirmed:** true (every locked-surface form used is authority-sanctioned;
  parse failure reproduced and logged — but the verdict is REVISE, so the row is
  NOT conferred accepted-pending-route this round)

---

## 1. Verdict header

**REVISE** — one class-3 (idiomaticity/naming, precedent deviation, unrecorded)
finding requiring a trivial rename before acceptance. Classes 1, 2 (other than
the naming deviation's class-2 adjacency noted in F-1), 4, 5, 6 pass with no
findings. The correction is exactly one declaration-name change; no policy,
provenance, honesty, or verification defect was found.

## 2. Findings

### F-1 (REVISE, class 3 with class-2 adjacency) — group item and its child share the name `WS-NFT-POLICY`

Evidence:

- Artifact lines 182-183:
  `       01 WS-NFT-POLICY.` followed immediately by
  `          05 WS-NFT-POLICY      PIC X(28) VALUE SPACES.`
- Mechanical precedent scan (command:
  `for f in examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol; do awk '{if (prev ~ /^ +01 [A-Z0-9-]+\.$/) {name=prev; gsub(/^ +01 /,"",name); gsub(/\.$/,"",name); if ($0 ~ ("^ +05 " name "[ .]")) print FILENAME": group=["prev"] child=["$0"]"} prev=$0}' "$f"; done`)
  over all 100 campaign `.cabol` artifacts returns exactly one hit: CU-132
  itself. No other artifact declares a subordinate item named identically to
  its own group.
- Not sanctioned by any authority: LOCK
  (test/family/locked_fc01/family_vesting_claim.cabol) uses distinct
  group/child names throughout; FC05 (examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:39-53)
  uses `01 WS-WORK`/`05 WS-NOW` etc.; style guide CBL-21/CBL-22 exemplars
  (sections/cabol.md:211-222) show `01 WS-COUNTERS.` / `05 WS-PRESENT` —
  distinct names. Classical COBOL (the language CABOL follows in spirit)
  forbids a subordinate item from duplicating the name of a group containing
  it, because the unqualified reference becomes ambiguous.
- Three procedure references use the ambiguous name, where the elementary
  field is intended: artifact:408 (`USING WS-OWN-HASH WS-NFT-POLICY WS-NFT-NAME`),
  artifact:650, artifact:733.
- The artifact's own file uses the correct distinct-name pattern three other
  times: `01 WS-OWN-SCRIPT.`/`05 WS-OWN-HASH` (178-179),
  `01 WS-FEE-CONFIG-NFT.`/`05 WS-FEE-POL`/`05 WS-FEE-NAME` (187-189),
  `01 WS-FEE-REF.`/`05 WS-FEE-REF-HASH` (192-193) — so line 182-183 is an
  internal inconsistency, not a convention.
- Not recorded in LIMITATIONS.md, and no justification exists anywhere in the
  unit directory. Per the review ask, a W4 artifact deviating from accepted
  precedent without recorded justification is an idiomaticity finding; per the
  rubric, ACCEPT requires zero findings in all six classes.

**Exact correction for the revise lane:** rename the group at artifact:182 —
e.g. `       01 WS-NFT-PARAM.` — keeping the child
`          05 WS-NFT-POLICY      PIC X(28) VALUE SPACES.` unchanged. No
procedure-division changes are required (all references already use the
elementary spelling `WS-NFT-POLICY`). This matches the file's own
WS-OWN-SCRIPT/WS-OWN-HASH shape and the CBL-21 exemplars.

Could not be determined mechanically: whether the compiler's name-resolution
layer would accept or reject the duplicate — the parse stops at the locked
`TAG 0` line 266 (see §3) before DATA/PROCEDURE semantic analysis, no
duplicate-name diagnostic exists on the cabol side of src/ (grep for
"duplicate|already declared|redeclare" over src/**/*.ml hits only pascard
code), and building is out of scope for this review. The classification rests
on authority sanction, the 99-artifact precedent, and classical COBOL rules,
not on an executed rejection.

### F-2 (observation, non-blocking) — SOURCE.md wave tag

SOURCE.md:5 reads "Category / wave: Options / derivatives / W2" while
SOURCE.md:14 correctly states "Wave W4 (T-19 selection)". The `W2` is the
catalogue's own tag for this row (waves/W4-selection.md:36: "CU-132-cardano-options-catalyst-milestone
(`W2` tag)"), carried into the controller-assembled SOURCE.md. All A1 header
fields in the artifact (unit id, row id, repo, pin, path, source sha256,
license, base commit, date, lane, reviewer=queued — correct for a round-1
artifact, purpose) are present and correct, so this is not a class-5 break.
Recorded here so the controller can normalize the wave label.

### F-3 (observation, non-blocking) — LIMITATIONS line anchor off by tree state

LIMITATIONS.md (cabol section, lane-uncertainties paragraph) cites
"src/cps/transform.ml:3629-3631" for read-reference-input-datum-field-*. Those
line numbers match the current worktree (verified: sed -n '3629,3631p'
src/cps/transform.ml shows the three registrations). At the campaign base pin
2c2700dcc the same registrations sit at ~3256-3300 (verified via read-only
`git show 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f:src/cps/transform.ml`).
The substantive claim — the probes are in the shipped registry — is TRUE at
both tree states; only the line anchor is worktree-relative. No honesty
impact; noted for citation hygiene.

## 3. Checks run (all executed in this session)

1. `shasum -a 256` on the artifact → a8e3ad65…f8a7b26, matches the ask's pin.
2. `shasum -a 256` on the corpus source of record → fd2a8709…88db25b, matches
   the ask's expected hash.
3. Read option.ak in full (430 lines) and lib/geniusyield/options/types.ak in
   full; every banner/LIMITATIONS line citation was spot-checked against them
   (option_spend 131-333, option_mint 351-429, expected_token_name 41-47,
   valid_from_at_least 55-60, valid_until_at_most 63-68, find_deposit 71-76,
   find_fee_config 79-98, has_required_sigs 101-119, own input 159-162,
   same_datum 187-194, fee leg 224-253, Execute 168-264, Retrieve 269-296,
   CancelEarly 301-326, is_ada 336-338; OptionDatum types.ak 31-52,
   OptionRedeemer 58-65 with tags 0/1/2, OptionFeeConfigDatum with
   fee_address at field 2, numerator 3, denominator 4). All accurate.
4. Parse gate reproduced:
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.cabol`
   → exit 1, diagnostic
   `…CU-132-cardano-options-catalyst-milestone.cabol:266:36: … Syntax error /
   Error: Unknown keyword '0'` at the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
   line — byte-for-byte the same first diagnostic VERIFICATION.md records
   (its truncation at "CU-132-carda" is the same line, cut at 80 chars).
   Line 266 is the identical locked form LOCK itself fails on (style guide
   §Surface-baseline caveat: LOCK → exit 1, `Unknown keyword '0'`), so the
   rejection stems from a sanctioned locked-surface form — evidence, not a
   defect.
5. Probe registry: all 15 CALL spellings used by the artifact
   (value-of-mint-asset, count-tx-inputs-at-script, count-tx-outputs-at-script,
   sum-input-value-at-script, sum-output-value-at-script,
   sum-output-value-at-address, read-output-datum-field-{int,bytes,data},
   read-reference-input-datum-field-{int,data}, data-equals, cons-bytestring,
   sha256, value-paid-to-pubkey) verified present in the dispatch table at
   HEAD (src/cps/transform.ml:3607-3631 region) AND at the base pin
   (`git show 2c2700dcc…:src/cps/transform.ml | grep` → 39 hits including
   every spelling).
6. Grammar sanctions: `WHEN CONSTR tag LPAREN separated_list RPAREN`
   (src/parser/parser.mly:1639-1642 — separated_list permits the empty bind
   list, so `WHEN CONSTR 1 ()` is legal); TIME-RANGE relationals in
   parser.mly are IS AFTER/IS BEFORE only (0 hits for "IS AT OR AFTER" —
   confirming the LIMITATIONS pending-route claim); FUNCTION EQUALS-BYTES in
   the grammar catalogue (docs/CABOL - Formal Grammar Specification.md:210);
   COMPUTE at grammar line 143.
7. Precedent greps over accepted artifacts: `WHEN CONSTR n ()` in CU-005/006/007;
   qualified `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT / IS BEFORE`
   in CU-005:127-128, CU-006:182-183, CU-007:286-287, CU-008:325-326;
   `EVALUATE MATCHING REDEEMER` in CU-007:199; WS-prefixed `USAGE DATA`
   WORKING-STORAGE items in CU-013/016/020/024/040/050; `PIC X(1) VALUE x""`
   and `PIC X(28) VALUE SPACES` in CU-007:123-132; `cons-bytestring` with a
   literal byte in CU-113:210-211; `IS AT OR AFTER` in 15 corpus artifacts
   (LIMITATIONS said 12 — conservative, not overstated).
8. Aiken `bytearray.push` semantics resolved with a version-matched authority:
   the repo pins aiken-lang/stdlib v2.1.0 (aiken/options/aiken.toml), and the
   corpus's WingRiders-vendored copy is exactly v2.1.0
   (repositories/WingRiders/parsing-education/017b4c25a9dd/aiken/build/packages/aiken-lang-stdlib/aiken.toml);
   its lib/aiken/primitive/bytearray.ak:103-105 defines
   `push(self, byte) = builtin.cons_bytearray(byte, self)` with doc examples
   `push(#"0203", 1) == #"010203"` — i.e. PREPEND. The source's
   `bytearray.push(oreg.transaction_id, oref.output_index)` therefore equals
   consByteString(ix, tid), and the artifact's
   `CALL "cons-bytestring" USING OD-REF-TXIDX OD-REF-TXID` (artifact:606-609)
   has the correct operand order. Fidelity of the token-name derivation
   confirmed against the version-pinned stdlib, not against the source's
   prose comment alone.
9. `grep -n "has_required_sigs" option.ak` → exactly one hit, the definition
   at :101. Dead code in the pinned file; the artifact's non-rendering is
   honestly recorded.
10. Full same-name group/child scan over all 100 `.cabol` corpus artifacts →
    only CU-132 (F-1).
11. Wave label: waves/W4-selection.md:36,74 place CU-132 in W4 with the
    catalogue's `W2` tag noted (F-2).
12. Fee-sentinel logic equivalence: source disables fees iff policy AND name
    are both empty; artifact enables the fee leg iff either is non-empty
    (artifact:493-499) — exact complement. Cross-multiplication, integer
    division order (multiply-then-divide, truncation), and fee_paid ≥ fee_due
    all match the source (option.ak:221-222, 236-250).

## 4. Per-class scoring

1. **Fidelity — PASS.** Every policy-bearing literal and branch of
   option_spend is present and arithmetically faithful: the 3_000_000
   min-ADA constant (artifact:206-207 vs option.ak:30), the ADA sentinels
   (artifact:197-202 vs option.ak:33-35), the sha2_256(cons(ix,tid))
   derivation with correct operand order (§3.8), Execute's seven conjuncts in
   order (artifact:361-524 vs option.ak:168-264) — inclusive time fences
   spelled IS AT OR AFTER / IS BEFORE end+1, exact on closed bounds with the
   one-millisecond strict-bound deviation honestly recorded; token burn ==
   -amount; NFT == 1 in the continuing output; same-datum as nine per-field
   reads; deposit_taken ≤ amount; the ADA-taken side rule with per-field
   is_ada classification; payment cross-multiplied without division; the fee
   leg with numerator ≤ 0 skip and address-keyed payment fold with correct
   field indices 2/3/4. Retrieve's four conjuncts (artifact:642-675) and
   CancelEarly's four (artifact:677-737), including the
   lovelace-minus-min-ADA remaining-deposit branch and the cutoff spelled
   IS BEFORE cutoff ⇔ ub ≤ cutoff-1. option_mint is not rendered but is
   disclosed as a gap in banner and LIMITATIONS per the dual-purpose rule —
   the recording is detailed (banner lines 22-43 summarize its full policy)
   and honest; purpose is not swapped (TAG 1 SPENDING boundary; minting
   invocations reject at the boundary, matching the source's `else(_) { fail }`
   direction for non-spend invocations on this validator). No silent
   simplification found; every deviation I could test is in LIMITATIONS.md.
2. **Surface legality — PASS except the F-1 naming deviation.** Locked tagged
   LINKAGE byte-for-byte the LOCK shape (16 TxInfo slots in order, TIME-RANGE,
   SIGNATORY OCCURS DYNAMIC, REDEEMER, SPENDING-INFO TAG 1 with SPENDING-REF
   TAG 0 / PIC X(32) BYTE-STRING / INTEGER, OPTIONS-DATUM TAG 0 OPTIONAL);
   no SCRIPT-PURPOSE on the tagged LINKAGE (CBL-04, LD-C3) with the purpose
   stated in the banner; all CALL spellings shipped at the base pin; all
   FUNCTION/EVALUATE MATCHING/VALIDATE/COMPUTE forms grammar- or
   exemplar-sanctioned (§3.6-3.7). F-1's form (01 group / 05 PIC) is
   sanctioned; the name collision is the deviation.
3. **Idiomaticity — F-1.** CBL-21/CBL-22 naming and the campaign's uniform
   distinct group/child name convention; correction in F-1. Everything else
   reads like the canonical set: verb-shaped paragraphs, numbered policy-step
   comments (CBL-23), distinct REJECT reason literals (CBL-07), WS- scratch
   groups, qualified OF access (CBL-12), FC05 bind-target shape for the
   redeemer payload (artifact:170-171).
4. **Honesty — PASS.** Every auditable SOURCE.md/LIMITATIONS/VERIFICATION
   claim checked held: the parse diagnostic reproduces exactly (§3.4); the
   probe registry exists at the base pin (§3.5, F-3 anchor nit); parser.mly
   indeed lacks IS AT OR AFTER; has_required_sigs is dead; the fee-config
   field indices are right; the staking-credential, fail-open fee-NFT,
   output-datum-arity, two-own-inputs, and min-UTxO proxy corners are all
   real properties of the probe spellings used and are recorded with correct
   direction (weaker/stronger). The "12 accepted artifacts" claim for
   IS AT OR AFTER is conservative (15 carry it). No overstated fidelity, no
   fabricated verification data. The lane-uncertainty disclosures (unparsed
   cons-bytestring operand, subject choice) are candid.
5. **License/provenance — PASS.** Apache-2.0 recorded in header and
   SOURCE.md; row id CC-0132, repo, pin 5becc499…, path, source sha256
   (verified), base commit 2c2700dcc…, date 2026-09-28, lane w4-cu-0132-cabol,
   reviewer `queued` (correct — round 1, no earlier round). No GPL/AGPL
   concern. F-2's wave tag is controller-side metadata, not an artifact
   header defect.
6. **Parse evidence — PASS.** VERIFICATION.md records the command, exit 1,
   mechanical state parse-rejected-route-prelock, and the diagnostic; I
   reproduced all of it (§3.4). The failing line is the locked form LOCK
   itself fails on — A6 evidence, not a defect.

## 5. What I did NOT check

- Did not run dune build or make (per review constraints); the installed
  `_build/install/default/bin/cabol` binary existed and ran for the parse.
- Could not exercise the compiler's semantic/name-resolution layer: the parse
  stops at line 266 (locked surface) before DATA/PROCEDURE analysis, so
  whether the compiler would itself reject F-1's duplicate name is
  undetermined (stated in F-1).
- Did not verify the Phase 8 HTML authority's sha256 (cited as pre-verified
  by the style guide; not re-hashed here). LOCK, the rubric, and the style
  guide were hashed (see SHA256SUMS).
- Runtime probe semantics (e.g. how sum-output-value-at-address interprets a
  Data address operand, BYTE-STRING PIC X(28) decoding of empty policy bytes)
  are taken from their doc comments in src/cps/transform.ml, not executed.
- The unit's four sibling artifacts (pascard/adabasic/karda/cardalog) and
  their LIMITATIONS entries are out of scope for this cabol-cell review.
- Did not execute any corpus code (read-only per law); the aiken stdlib copy
  was only read.

## 6. Disposition

REVISE — one correction (F-1 rename) to a fresh revise lane per the ≤2-rounds
law; on landing it with no other change, this artifact is ACCEPT /
accepted-pending-route material: a6_confirmed is true (all locked-surface
forms sanctioned; failure reproduced and logged), fidelity and honesty are
complete, and the recording of the option_mint gap and every expressibility
corner is the most thorough I have audited in this campaign.
