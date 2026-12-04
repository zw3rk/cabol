# REVIEW — CU-132-cardano-options-catalyst-milestone × cabol (W4 round 2 — FINAL)

- **Verdict:** ACCEPT (accepted-pending-route — a6_confirmed true, route rejects
  the locked surface)
- **Reviewer:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution direction (CLAUDE.md), Kimi allowance exhausted
- **Date:** 2026-09-28 (review executed 2026-09-29 session)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Round:** W4 review round 2 (campaign plan T-21/L-5 — second and final
  revise round)
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.cabol
  (sha256 a4462db44289fd5a78da3a5e523341ea808f7cc7e5dfd73ff19afd8076776b5e —
  verified by me this session, matches the ask's pin; 739 lines, read in full)
- **Source of record:** geniusyield/cardano-options-catalyst-m2 @
  5becc49909e32187a59f883ccde5e55d1fd388a5, aiken/options/validators/option.ak
  (sha256 fd2a8709ea08b739f701849fb6f2481b5747d279778ec2f82d596f98688db25b —
  verified by me; read in full, 430 lines, plus sibling
  lib/geniusyield/options/types.ak read in full)
- **a6_confirmed:** true — every locked-surface form the artifact uses is
  authority-sanctioned (verified individually, §3), and the parse failure at
  the locked `TAG 0` line is reproduced by me and logged in VERIFICATION.md;
  LOCK itself fails identically (exit 1, `Unknown keyword '0'` at 10:36).

---

## 1. Verdict header

**ACCEPT — accepted-pending-route.** Zero findings in all six rubric classes.
The round-1 REVISE correction (F-1) was applied exactly and introduced no new
defect; the fresh full-artifact pass found no fidelity, legality, idiomaticity,
honesty, provenance, or parse-evidence break. Per the L-5 law this verdict is
final for the artifact; the controller records it.

## 2. Round-1 corrections verification

Round-1 dossier: reviews/w4-r1/CU-132-cardano-options-catalyst-milestone-cabol/REVIEW.md
(sha256 983c28b4…, hashed by me). Its findings and their disposition on the
current bytes:

- **F-1 (REVISE, group/child same name `WS-NFT-POLICY`): applied-exactly.**
  The prescribed correction was "rename the group at artifact:182 — e.g.
  `01 WS-NFT-PARAM.` — keeping the child unchanged; no procedure-division
  changes." Evidence it landed exactly and only there:
  - `git show 2059ebb15 -- <artifact>` (read-only) diffs exactly ONE line:
    `-       01 WS-NFT-POLICY.` → `+       01 WS-NFT-PARAM.` at :182. The
    child (:183) and every other line of the 739-line file are untouched.
  - Current bytes: :182 `01 WS-NFT-PARAM.`, :183
    `05 WS-NFT-POLICY      PIC X(28) VALUE SPACES.`; all procedure references
    (:408, :650, :733) and the banner note (:66) use the elementary spelling
    `WS-NFT-POLICY` — no dangling `WS-NFT-PARAM` references (grep: WS-NFT-PARAM
    occurs exactly once, the group declaration).
  - The round-1 precedent scan re-run by me over all 100 campaign `.cabol`
    artifacts (`for f in examples/corpus-idiomatic/cardano-2026-08-29/*/*.cabol; do awk '{if (prev ~ /^ +01 [A-Z0-9-]+\.$/) {name=prev; gsub(/^ +01 /,"",name); gsub(/\.$/,"",name); if ($0 ~ ("^ +05 " name "[ .]")) print FILENAME": group=["prev"] child=["$0"]"} prev=$0}' "$f"; done`)
    now returns **zero hits** (round 1: exactly one hit, CU-132). The deviation
    is gone and no new collision was introduced.
- **F-2 (observation, SOURCE.md wave tag W2): applied.** SOURCE.md:5 now reads
  "Category / wave: Options / derivatives / W4 (slide per
  waves/W4-selection.md)" — consistent with waves/W4-selection.md:36 (CU-132 in
  W4, catalogue `W2` tag noted) and :74 (row CC-0132, Apache-2.0). Applied by
  the controller in the same commit 2059ebb15 (diff seen). This was never a
  required correction; recorded as done.
- **F-3 (observation, LIMITATIONS line anchor worktree-relative): not-applied.**
  LIMITATIONS.md still cites src/cps/transform.ml:3629-3631 for the
  read-reference-input-datum-field-* registrations. I verified the anchor is
  accurate at the CURRENT tree (`sed -n '3629,3631p' src/cps/transform.ml`
  prints exactly the three registrations) and the registrations also exist at
  the base pin (git show 2c2700dcc…:src/cps/transform.ml, §3.5). Round 1
  explicitly classified this as non-blocking citation hygiene with "no honesty
  impact" — no correction was required, none landed, none needed.

The revision introduced no new defects: the one-line rename is the only
artifact change between the round-1 hash (a8e3ad65…) and the current pin
(a4462db4…); companion changes in the same commit are the SOURCE.md wave line
and a VERIFICATION.md re-gate annotation ("re-gated post w4-r1-revise
2026-09-28"), both accurate.

## 3. Checks run (all executed in this session)

1. `shasum -a 256` on the artifact → a4462db44289fd5a78da3a5e523341ea808f7cc7e5dfd73ff19afd8076776b5e,
   matches the ask's pin. On the corpus source → fd2a8709…88db25b, matches.
   On LOCK → e04afa5e…e379e3c, matches the style-guide pin.
2. Read the artifact in full (739 lines), option.ak in full (430 lines),
   types.ak in full (82 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   the round-1 REVIEW.md, the rubric, the style guide, LOCK.
3. **Parse gate reproduced** (the exact command the ask names, run from
   /Users/angerman/Projects/zw3rk/cabol):
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.cabol`
   → **exit 1**, first diagnostic
   `…CU-132-cardano-options-catalyst-milestone.cabol:266:36: … Syntax error`
   with `Error: Unknown keyword '0'` at the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
   line — the identical locked form LOCK itself fails on. I additionally ran
   the same parse on LOCK: exit 1, `Error: Unknown keyword '0'` at 10:36,
   matching the style-guide §Surface-baseline caveat. VERIFICATION.md's
   recorded diagnostic is a true 200-char prefix of my reproduced diagnostic
   line (checked mechanically with python3 startswith).
4. **Probe registry:** all 15 CALL spellings used by the artifact verified
   present in the dispatch table at HEAD AND at the base pin
   (`git show 2c2700dcc…:src/cps/transform.ml | grep -c` per spelling):
   value-of-mint-asset, count-tx-inputs-at-script, count-tx-outputs-at-script,
   sum-input-value-at-script, sum-output-value-at-script,
   sum-output-value-at-address, read-output-datum-field-{int,bytes,data},
   read-reference-input-datum-field-{int,data}, data-equals, cons-bytestring,
   sha256, value-paid-to-pubkey — all ≥1 hit at both pins. LIMITATIONS.md's
   anchor src/cps/transform.ml:3629-3631 prints the three
   read-reference-input-datum-field-* registrations exactly (sed).
5. **Grammar sanctions (src/parser/parser.mly at HEAD):**
   - `when_constr_arm: WHEN CONSTR tag LPAREN binds = separated_list(COMMA_DELIM,
     constr_bind) RPAREN …` (:1639-1642) — separated_list permits the empty
     bind list, so `WHEN CONSTR 1 ()` / `WHEN CONSTR 2 ()` are legal;
     precedent: CU-005:119,129,133, CU-006:167,173.
   - TIME-RANGE relations in parser.mly (:713-722, :1869-1876): IS AFTER /
     IS BEFORE only — no IS AT OR AFTER. LIMITATIONS' pending-route claim is
     accurate; IS AT OR AFTER is nevertheless sanctioned by the locked fixture
     itself (LOCK:51 uses the identical qualified spelling) and appears in 15
     corpus `.cabol` artifacts (grep -l census) vs the "12 accepted" the
     LIMITATIONS cites — conservative, not overstated.
   - `call_using_clause: USING params = nonempty_list(operand)` (:2058-2059)
     and `operand` includes `INTEGER_LITERAL` (:2178) — integer-literal CALL
     operands (`USING WS-OWN-HASH 2`) are grammar-legal.
   - `IS NOT EQUAL TO` (:2126), `IS NOT GREATER THAN` (:1466, :2140) legal;
     negative comparison literal precedent: CU-023:439, CU-053:374, CU-092:238,
     CU-153:517 (`IS NOT EQUAL TO -1`).
   - COMPUTE (:1802 region), FUNCTION EQUALS-BYTES in the grammar catalogue
     (docs/CABOL - Formal Grammar Specification.md:210).
6. **LOCK-shape conformity:** the artifact's LINKAGE (:266-330) reproduces
   LOCK's boundary byte-for-byte in shape — `01 SCRIPT-CONTEXT USAGE DATA
   TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` with the same 16 TxInfo slots in
   LOCK's order (inputs, reference inputs, outputs, fee, mint, certificates,
   withdrawals, TIME-RANGE USAGE POSIX-TIME-RANGE, SIGNATORY PIC X(28) USAGE
   PAYMENT-KEY-HASH OCCURS DYNAMIC, redeemers, datums, transaction ID, votes,
   proposals, treasury amount, treasury donation), `02 REDEEMER USAGE DATA.`,
   `02 SPENDING-INFO USAGE DATA TAG 1.` with `03 SPENDING-REF USAGE DATA
   TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE
   INTEGER.`, and `03 … USAGE DATA TAG 0 OPTIONAL.` for the datum — every
   typed USAGE is one CBL-09/FAM-2/LD-C3 lock. No SCRIPT-PURPOSE on the tagged
   LINKAGE (grep: none; only the banner comment citing CBL-04). The
   datum-required guard (:339-354) is LOCK's own IF … IS NOT OMITTED /
   ACCEPT / ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" shape.
7. **Column discipline (CBL-02):** awk pass over the file — 297 comment lines
   with `*` in col 7, 430 code lines starting at col 8+, zero violations.
   Cross-language leakage grep (let/when/fn/->/==/&&/||/txInfo/switch/case)
   over non-comment text: zero hits.
8. **Fidelity re-derivation from the full source read** (option.ak + types.ak):
   - Wire shapes: OptionDatum Constr 0 fields in order ref(0), token(1),
     start(2), end(3), cancel_cutoff(4), deposit(5), payment(6), price(7),
     seller_key(8) — artifact OD-* children in exactly this order and the
     same-datum reads index 0-8; OptionRedeemer Execute=Constr 0 [amount],
     Retrieve=Constr 1, CancelEarly=Constr 2 (types.ak 58-65); OptionFee
     ConfigDatum fee_address=field 2, numerator=3, denominator=4 (types.ak
     72-82) — the artifact's fee reads use exactly indices 3/4/2.
   - Literals: option_min_ada 3_000_000 (option.ak:30) → WS-OPTION-MIN-ADA
     VALUE 3000000 (:205-207); ADA sentinels empty/empty (:33-35) → WS-ADA
     x""/x"" and WS-EMPTY x""; NFT burns == -1; token burn == -amount.
   - Execute's conjuncts in source order (:255-263) all present and
     arithmetically faithful: time fences lb >= start (IS AT OR AFTER) and
     ub <= end spelled IS BEFORE end+1 via WS-END-PLUS (integer-exact);
     tokens_burnt; nft_in_deposit == 1; same_datum as nine per-field reads;
     deposit_taken <= amount; the ADA-side rule (ada_taken <= 0 OR dep_is_ada
     OR pay_is_ada) spelled as its exact complement (REJECT only when
     ada_taken > 0 AND both flags 0); payment_sufficient cross-multiplied
     (actual*den >= num*amount, REJECT if LHS < RHS — exact complement); the
     fee leg enabled iff NOT(pol empty AND name empty) — the exact complement
     of the source's sentinel skip — with numerator <= 0 skip,
     fee_due = actual*num/den (multiply-then-divide), address-keyed
     payment fold, fee_paid >= fee_due.
   - Retrieve's four conjuncts and CancelEarly's four (incl. cutoff-1 spelled
     IS BEFORE cutoff, the lovelace-minus-min-ADA remaining branch, and
     == -remaining) all match.
   - expected_token_name = sha2_256(bytearray.push(tid, ix)): the repo pins
     aiken-lang/stdlib v2.1.0 (aiken/options/aiken.toml:14); the corpus's
     WingRiders-vendored copy is exactly 2.1.0 and its
     lib/aiken/primitive/bytearray.ak defines
     `push(self, byte) = builtin.cons_bytearray(byte, self)` with doc example
     `push(#"0203", 1) == #"010203"` — PREPEND. So the source equals
     consByteString(ix, tid), and the artifact's `CALL "cons-bytestring"
     USING OD-REF-TXIDX OD-REF-TXID` (:606-610) has the correct operand
     order. Verified against the version-pinned stdlib, not prose.
   - has_required_sigs: grep over option.ak → exactly one hit, the definition
     at :101 — dead code; non-rendering honestly recorded.
9. **Companion-claim audit:** every testable claim in the cabol section of
   LIMITATIONS.md and in SOURCE.md/VERIFICATION.md held (details §4.4-4.6);
   SOURCE.md fields match the ask's row data (CC-0132, repo, pin, path,
   source sha256, Apache-2.0, base commit, date 2026-09-28); the unit's four
   sibling-language sections are out of scope for this cabol cell.
10. Round-1 correction verification and precedent rescan per §2.

## 4. Per-class scoring (fresh pass)

1. **Fidelity — PASS.** Every policy-bearing literal, branch, operator and
   state transition of option_spend traces to the artifact or to an explicit
   LIMITATIONS entry (§3.8): the min-ADA constant, ADA sentinels, all three
   redeemer arms with their exact conjunct sets and complement-correct
   rejections, the inclusive time fences with the one-millisecond
   closure-flag deviation recorded, the burn/NFT/same-datum/deposit/ADA/
   payment/fee legs, and the token-name derivation against the
   version-pinned stdlib. The dual-purpose source is handled per the rubric:
   option_spend rendered, option_mint recorded as a gap with its full policy
   summarized in the banner (:32-43) and in LIMITATIONS; purpose not swapped
   (TAG 1 SPENDING boundary; minting invocations reject where the source's
   `else(_) { fail }` also rejects on this validator). No silent
   simplification found.
2. **Surface legality — PASS.** The LINKAGE is LOCK's shape (§3.6); every
   typed USAGE is locked; every CALL spelling ships at the base pin (§3.4);
   EVALUATE MATCHING/WHEN CONSTR, VALIDATE TIME-RANGE/SIGNATURE qualified
   forms, COMPUTE, FUNCTION EQUALS-BYTES, negated relationals, integer CALL
   operands and negative literals are grammar- or exemplar-sanctioned
   (§3.5, §3.7-precedents); CBL-02 columns clean; no SCRIPT-PURPOSE on the
   tagged LINKAGE (CBL-04/LD-C3); no minting teaching forms; no invented
   syntax; no cross-language leakage. The round-1 naming deviation is fixed.
3. **Idiomaticity — PASS.** Verb-shaped paragraphs, numbered policy-step
   comments (CBL-23), distinct REJECT reason literals (CBL-07), WS- scratch
   groups with distinct group/child names (CBL-21/22 — the F-1 fix), qualified
   OF access (CBL-12), LOCK's datum-guard shape, the FC05 bind-target pattern
   for the Execute payload (:170-171), disclosed VALUE SPACES parameters per
   CBL-30(3) with the CU-084 narrow-literal note. The time-fence family
   choice is CBL-27-correct: this source's own helpers are inclusive
   (raw-bound lb >= t / ub <= t), not vodka's strict valid_after, so
   IS AT OR AFTER / IS BEFORE end+1 is the right mapping for THIS helper.
4. **Honesty — PASS.** Every auditable claim held: the parse diagnostic
   reproduces exactly (§3.3); the probe registry and anchors are real (§3.4);
   parser.mly indeed lacks IS AT OR AFTER (§3.5); has_required_sigs is dead
   (§3.8); the fee-config field indices and datum/redeemer wire shapes are
   right (§3.8); the fail-open fee-NFT, output-datum-arity,
   staking-credential, funds_to_seller-proxy and 1-ms corners are real
   properties with correct direction; the "12 accepted artifacts" IS AT OR
   AFTER census is conservative (15 files carry the spelling); the
   lane-uncertainties paragraph is candid (subject choice, unparsed
   cons-bytestring operand, controller-owned route verification). No
   overstated fidelity, no missing limitation, no fabricated verification
   data.
5. **License/provenance — PASS.** Header (:1-12) carries unit id, row id
   CC-0132, repo, pin 5becc499…, path, source sha256 (re-verified),
   Apache-2.0 (permissive — no GPL/AGPL concern), purpose, base commit
   2c2700dcc…, date 2026-09-28, lane w4-cu-0132-cabol, reviewer `queued` with
   the no-self-accept prose — correct for a not-yet-accepted artifact at
   round 2; the ledger records the review. SOURCE.md mirrors all fields and
   the wave label is now normalized to W4 (F-2 applied).
6. **Parse evidence — PASS.** VERIFICATION.md records the command, exit 1,
   mechanical state parse-rejected-route-prelock (with the post-revise
   re-gate annotation) and the diagnostic; I reproduced all of it with the
   ask's exact command (§3.3). The rejecting line is the locked form LOCK
   itself fails on — A6 evidence, not a defect.

**A6 determination:** a6_confirmed = **true** — (a) every locked-surface form
used is authority-sanctioned (LOCK shape, CBL-09 typed usages, LOCK:51's own
IS AT OR AFTER spelling, base-pin-shipped CALL spellings, grammar-sanctioned
statement forms with corpus precedents), and (b) the parse failure is
reproduced by me and logged in VERIFICATION.md. Per the verdict law the row is
**accepted-pending-route**.

## 5. What I did NOT check

- Did not run dune build or make (per review constraints); the installed
  `_build/install/default/bin/cabol` binary existed and ran for both parses
  (artifact and LOCK).
- Could not exercise the compiler's semantic/name-resolution layer: the parse
  stops at the locked :266 TAG 0 line before DATA/PROCEDURE analysis, so
  runtime probe semantics (how sum-output-value-at-address interprets a Data
  address operand, how the value probes decode empty bytestrings vs
  USAGE DATA fields) are taken from the shipped registry's presence and the
  recorded corners, not executed.
- Did not verify the Phase 8 HTML authority's sha256 (cited as pre-verified
  by the style guide; not re-hashed here). LOCK, the rubric, the style guide,
  the artifact, the corpus source, types.ak and all three companions were
  hashed (SHA256SUMS).
- Did not count "accepted" status for the 15 IS AT OR AFTER carriers against
  the campaign ledgers (ledger reads beyond this dossier's scope); the
  LIMITATIONS' "12 accepted" is treated as a conservative floor, which the
  15-file spelling census supports either way.
- The unit's four sibling artifacts (pascard/adabasic/karda/cardalog) and
  their LIMITATIONS sections are out of scope for this cabol-cell review.
- Did not execute any corpus code (read-only per law); the aiken stdlib copy
  was only read.

## 6. Disposition

ACCEPT — accepted-pending-route, final at this round per L-5. The single
round-1 correction was applied exactly (one line), the artifact re-scored
afresh passes all six classes with zero findings, and the recorded gap set
(option_mint, fee-NFT fail-open corner, closure-flag millisecond,
output-datum arity, staking-credential address matching, placeholder
parameters) remains the most thorough honest recording I have audited in this
campaign. The residual F-3 anchor (worktree-relative line numbers) is accurate
at the current tree and needs no action.
