# Focused re-review (T-17 round 3) — CU-041 × cabol

- reviewer identity: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-23
- campaign base commit (surface-baseline pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- round: T-17 round-3 focused re-review of the F-1 strict-validity re-spell
  (prescribed by `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-t17/REVIEW.md` F-1,
  applied in commit `612ea66c2`)
- cell: CU-041 × cabol
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol`
- scope law: verify exactly the prescribed change and its honesty; re-issue the cell verdict.
  Read-only outside this dossier; no builds; no corpus-code execution (the parse route below is
  the campaign's own recorded mechanical gate, run on the artifact bytes, not corpus code).

## 1. Verdict

**ACCEPT.** `a6_confirmed: true` — the parse failure is reproduced on the current bytes
(exit 1 at the locked tagged-LINKAGE form, same rejection class as the locked fixture), and
every locked-surface form used in the artifact is sanctioned (§4, §5). Coverage state stays
`accepted-pending-route`.

The re-spell is exactly the change T-17 F-1 prescribed (option (a)): the qualified
time-range VALIDATE now spells the strict verb, and the procedure comment now states the
strict semantics with correct, independently re-verified evidence. No other artifact bytes
changed. The unit records (restored `## cabol` LIMITATIONS section, SOURCE.md section,
VERIFICATION.md, coverage row) are honest about the change and its provenance; the
minor staleness items found are historical text explicitly superseded in-place and are
recorded as non-blocking observations (§7).

## 2. Byte-level verification of the prescribed change

Commands (from `/Users/angerman/Projects/zw3rk/cabol`):

```
git show 27ccab319:examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol > /tmp/cu041-pre.cabol
diff -u /tmp/cu041-pre.cabol examples/.../CU-041-....cabol
```

Result — exactly two hunks, both the prescribed change, nothing else:

1. `@@ -69,8 +69,10 @@` (procedure comment, artifact :71-75): "validity range must start
   **at or after** lock_until (Aiken: valid_after(tx.validity_range, datum.lock_until))." →
   "validity range must start **strictly after** lock_until (Aiken: valid_after(...) —
   sidan-lab/vodka 0.1.23 requires the effective lower bound STRICTLY greater than
   lock_until; correction per T-17 review F-1, matching CU-005 cabol)."
2. `@@ -80,7 +82,7 @@` (artifact :85): `IS AT OR AFTER LOCK-UNTIL OF VESTING-DATUM` →
   `IS AFTER LOCK-UNTIL OF VESTING-DATUM`.

Hash chain (all `shasum -a 256`, run this session):

| state | sha256 | cross-check |
|---|---|---|
| pre-change (`git show 27ccab319:…`) | `6831cf796f3f6634729c1bd678460e5b5d2f2efe656ec44f8b2e53e91e6f3f19` | = pin at `reviews/pilot-t17/SHA256SUMS:17` ✓ |
| current bytes (HEAD `612ea66c2`, worktree clean for this path) | `9babbc6b312576465fda4b530cbaaaa83552e3f9a8db4b494cc4fce4453f49be` | = `coverage.jsonl` CU-041/cabol `artifact_sha256` ✓ |

Unit-wide `git diff 27ccab319 612ea66c2 --stat` touches only the four intended files
(`.cabol` 8±, `.abas` 1 line [F-2, sibling cell], `LIMITATIONS.md` +93 [F-3 restore],
`SOURCE.md` +7 [F-3 cabol section]); `.clog`/`.karda`/`.pascard` untouched. No post-fix drift.

## 3. The strict reading is the faithful one (fence: vesting.ak:35-36)

Source of record verified this session:

```
shasum -a 256 …/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak
88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef   ← matches SOURCE.md/header pin
```

- Fence: `vesting.ak:35-36` — `key_signed(tx.extra_signatories, datum.beneficiary)` and
  `valid_after(tx.validity_range, datum.lock_until)` inside the `and {}` leg of the `or {}`
  (owner clawback leg at :33). The artifact maps these to :82-83 (VALIDATE SIGNATURE OF
  BENEFICIARY … USING TX-INFO OF SCRIPT-CONTEXT) and :84-85 (VALIDATE TIME-RANGE … IS AFTER
  LOCK-UNTIL OF VESTING-DATUM), in source order, both required — accept set preserved.
- Source comment `vesting.ak:8-9`: "beneficiary can only collect **once lock_until passes**" —
  strict reading; artifact header :20-21 says the same.
- Pinned helper: `vesting/onchain/aiken/aiken.lock` pins `sidan-lab/vodka` `0.1.23` (read this
  session); not vendored in the corpus snapshot (`find` over the corpus: no vodka files).
  My own WebFetch of
  `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
  (this session, independent of the T-17 fetch): `valid_after` arms — inclusive (closed)
  lower bound → `lower_bound > required_timestamp`; exclusive (open) lower bound →
  `lower_bound >= required_timestamp`; infinite → `False`. Over the effective lower bound
  F (closed b → F = b; open b → F = b+1) **both arms reduce to F > t — strict**. The
  re-spelled comment's claim ("requires the effective lower bound STRICTLY greater than
  lock_until") is exactly right.
- CABOL side: `src/cps/transform_validate.ml:55-57` — "[ValidateTimeAfter] accepts iff
  deadline < effective start" (effective-endpoint arithmetic read at :45-70: closed bounds
  unshifted, strict bounds shifted by 1 ms — the Plutus Interval rule). So `IS AFTER` = F > t
  = vodka exactly. Phase 8 authority (`phase8-action-ledger.json:68`, CABOL acceptance_rule):
  `IS AT OR AFTER` = interval starts **at or after** the deadline under the shared
  effective-lower-bound rule = F ≥ t — the pre-change spelling admitted F = t (closed lower
  bound b == lock_until), a 1 ms fail-open the source rejects. The re-spell removes it.
  Infinite lower bound: source rejects (`False` arm); Phase 8 rule rejects infinite/malformed
  bounds — direction-consistent on the unbounded case too.
- Source tests do not discriminate the boundary (`invalid_before(..., 1672843961001)` at
  :59 vs `lock_until: 1672843961000` at :65 — exercised at lock+1 ms), so the strict choice
  rests on the helper semantics and the source comment, both verified above.
- Consistency: CU-005's cabol artifact spells the same helper strictly —
  `CU-005-….cabol:142-143` `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER
  EXPIRATION OF AUCTION-DATUM` (with :139-141 comment "settlement only after expiration
  (valid_after applies in both source sub-branches)"); coverage row CU-005/cabol:
  `accepted-pending-route`, `ACCEPT (pilot round 1)`. The re-spell makes CU-041 consistent
  with it, as the comment claims.

## 4. Surface legality of the new spelling

- Grammar of record: `docs/CABOL - Formal Grammar Specification.md:149-150` —
  `<validate-statement> ::= … | VALIDATE TIME-RANGE IS ( AFTER | BEFORE ) <identifier>`.
  `IS AFTER` is the only documented comparison verb; `AT OR AFTER` appears nowhere in the
  grammar spec (it exists solely as the locked-fixture spelling LOCK:50-51).
- Style law: `sections/cabol.md` CBL-18 (:185-193) — canonical DO (FC01:41, FC06:56):
  `VALIDATE TIME-RANGE IS AFTER DEADLINE.`; verified: `examples/family/contracts/FC01-vesting/cabol/ref.cabol:41`
  and `examples/family/contracts/FC06-htlc-hashlock/cabol/ref.cabol:56` both spell `IS AFTER`.
- Qualified form: the OF-chain shape (`… OF TX-INFO OF SCRIPT-CONTEXT … OF VESTING-DATUM`)
  is the locked-fixture form (LOCK:50-51, read this session); the qualified + `IS AFTER`
  combination is pilot-accepted precedent (CU-005 :142-143, r1 ACCEPT). The current route
  has no qualified production at all (`src/parser/parser.mly:1857-1878` offers only the bare
  `VALIDATE TIME-RANGE IS AFTER/BEFORE <id>` and `VALIDATE VALIDITY-RANGE IS AFTER <id>`) —
  expected: the whole locked surface is pre-route, which is precisely the A6 situation.
- Every other form in the artifact is unchanged by this fix and was sanctioned in the prior
  chain (smoke senior review + r2 ACCEPT, a6 confirmed; header :12): tagged LINKAGE
  projection matching the Phase 8 acceptance_rule extract near-verbatim (16 TxInfo positions,
  FILLER for dropped slots, TIME-RANGE at position 8, SIGNATORY PIC X(28) USAGE
  PAYMENT-KEY-HASH OCCURS DYNAMIC at 9, SPENDING-INFO TAG 1, VESTING-DATUM TAG 0 OPTIONAL
  with the three datum fields in source order), `IS NOT OMITTED` guard (LOCK:47-55),
  `CONTAINS` membership condition (FC03 `ref.cabol:54` precedent, verified), `VALIDATE
  SIGNATURE OF … USING TX-INFO OF SCRIPT-CONTEXT` (LOCK:48-49), `REJECT BECAUSE` literal
  (LOCK:54), `ACCEPT`/`END-IF`/`END CONTRACT` (LOCK:52,55,56 shape).

## 5. Parse reproduction (A6 evidence)

Run this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol
→ exit 1
  …cabol:33:36: Syntax error
    33 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
  Error: Unknown keyword '0'
```

Identical (line:col and text) to the recorded evidence: `VERIFICATION.md` cabol section
(exit 1, `parse-rejected-route-prelock`, diagnostic 33:36) and the coverage row
(`parse_exit: 1`, `diagnostic_line: "33:36"`). Same rejection class as the locked fixture,
also run this session:

```
_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol
→ exit 1, 10:36: Syntax error … Error: Unknown keyword '0'   (same USAGE DATA TAG 0 form)
```

The failure is the pre-lock route rejecting the locked tagged-LINKAGE surface — recorded
evidence per A5/A6, not an artifact defect. No route was weakened; no other route run.

## 6. Records audit (honesty of the disposition notes)

- `LIMITATIONS.md` `## cabol` (:43-134) — restored per T-17 F-3. Content audited against
  the artifact: expressibility gaps (test harness untranslated; CONTAINS idiom for the
  testable owner condition; REJECT literal) and fidelity notes are accurate; fixture
  citations spot-verified true (LOCK:19/31-38/43/47-55/54; FC03 ref.cabol:54). The restore
  footer (:129-134) discloses the drop/restore provenance and states the F-1 disposition
  correctly: strict spelling now in the artifact; the retained "AT OR AFTER = ≥" bullet
  describes the pre-T-17 text and is superseded; vodka 0.1.23 strict, verified against the
  pinned tag by the T-17 reviewer and three sibling lanes — all consistent with §3 above.
- `SOURCE.md` `## cabol` (:33-38) — present per F-3; correctly describes the smoke-chain
  provenance (accepted via smoke senior review + r2, not the pilot authoring lanes).
- `VERIFICATION.md` cabol (:16-21) — matches my reproduction exactly (§5).
- Coverage row (CU-041/cabol): `state: accepted-pending-route`, `revision:
  "t17-f1f2-respell (2026-09-23)"`, `review: "ACCEPT (pilot r1) — T-17 F-1/F-2 re-spell
  applied; focused re-review queued"`, `artifact_sha256` = current bytes. The row honestly
  discloses that the accepted bytes changed and that re-review was pending — no silent drift.
- Header A1 block (:1-12) complete and correct: source-sha256 verified against the corpus
  source of record; base-commit matches `campaign.lock.json`; license MIT; purpose spending.

## 7. Findings (all non-blocking observations; none in the changed region's substance)

1. `LIMITATIONS.md:102-104` — the restored fidelity bullet still maps `valid_after` to
   "`… IS AT OR AFTER …` ("AT OR AFTER" = ≥)". This is historical smoke-era text, explicitly
   superseded by the footer at :129-134 ("the strict spelling (IS AFTER) is now in the
   artifact … superseded"). Honest as kept provenance, but a bullet-only reader could miss
   the current state; optional cleanup for the controller at integration.
2. `LIMITATIONS.md:55-62` — the five test-scenario notes carry pre-re-spell artifact line
   references ("artifact lines 76-78" → now 78-80; "artifact lines 79-84" → now 81-86, +2
   from the comment hunk) and :57 phrases the beneficiary scenario as "time ≥ lock_until";
   under the re-spelled strict verb the artifact accepts at effective time > lock_until.
   The footer supersedes the boundary substance; the references are stale, not false claims
   about current bytes.
3. `LIMITATIONS.md:109-111` — parenthetical "(line 55 after the F-1 revision; line 56 before
   it)": `SPENDING-INFO` sits at line 55 in **every** committed state I checked
   (`6e405f1ed`, `50f071f9d`, `2a316f449`, `1554b0791`, `27ccab319`, `612ea66c2`); no state
   has it at 56. The current-state claim (55) is correct; the "before" half matches nothing
   I could find. Minor doc inaccuracy.
4. Artifact header :12 — the reviewer token still names the r2 review of the pre-re-spell
   bytes ("…smoke-cu041-r2…(ACCEPT, a6 confirmed)"). The coverage row discloses the re-spell
   and queued re-review, and its note says the header reviewer field is filled per A11/A12
   after ACCEPT — i.e., updating it is the controller's integration step following this
   verdict, not a misstatement by the artifact.
5. Cross-cell observation (belongs to CU-041 × adabasic, flagged because the ask names the
   F-1/F-2 disposition notes): the F-2 artifact re-spell is applied (`.abas:41` now
   `REQUIRE Ctx.ValidityStart > ClaimDatum.LockUntil`), but the `## adabasic` LIMITATIONS
   section (:10, :17) is unchanged and still records "`>=` … Aiken valid_after inclusivity
   not locally verifiable … source tests pass under either reading" as if current — the
   justification F-2 said must not stand as the record of final disposition, and now
   contradicting the re-spelled artifact. The cabol cell's own F-1 record is clean; the
   sibling re-review/controller should confirm the adabasic entry gets the same
   supersession treatment.

None of these is an overstated fidelity claim about the current bytes, fake verification
data, or a missing limitations entry (rubric class 4 REJECT grounds): every stale item is
inside text the file itself labels historical, and the live records (footer, coverage row,
VERIFICATION.md, artifact comment) state the current strict disposition correctly.

## 8. Six rubric classes, re-scored narrowly on the changed region plus its records

| class | score | basis |
|---|---|---|
| 1 Fidelity | pass | Fence vesting.ak:35-36 mapped in order; `IS AFTER` = F > t = vodka 0.1.23 `valid_after` exactly (my fetch; compiler doc :55-57); the 1 ms fail-open is removed; unbounded-lower-bound direction consistent (both reject); source comment "once lock_until passes" honored (§3) |
| 2 Surface legality | pass | `IS AFTER` is the grammar's only documented time verb (:149-150); canonical DOs FC01:41/FC06:56; qualified combination pilot-accepted (CU-005 :142-143); LOCK shape preserved (§4) |
| 3 Idiomaticity | pass | Fixed-form Area B layout and continuation indent match LOCK:50-51/CU-005; corrected comment cites the helper pin, the review finding, and the precedent — reads like the accepted siblings |
| 4 Honesty | pass | Comment claims independently verified true; restore footer discloses provenance and supersedes the retained historical bullet; coverage row discloses re-spell + queued re-review; findings §7.1-7.4 are stale-but-labelled historical text, not misstatements (§6, §7) |
| 5 License/provenance | pass | A1 header complete; source-sha256 `88fa5bb1…` re-verified against the corpus source of record this session; MIT; base-commit `2c2700dcc` matches campaign lock; header untouched by the fix except the prescribed comment |
| 6 Parse evidence | pass | Reproduced exit 1 @ 33:36 on the current bytes, identical to VERIFICATION.md/coverage; same rejection class as the locked fixture (exit 1 @ 10:36, `Unknown keyword '0'`); every locked form sanctioned ⇒ **a6_confirmed** (§5) |

## 9. Checks run / not run

Run this session (commands recorded inline above): the 27ccab319 diff and hash chain;
corpus source-of-record hash + full read; aiken.lock vodka pin; corpus-wide vodka-vendoring
find (none); WebFetch of vodka 0.1.23 `vodka_validity_range.ak`; CU-005 cabol read +
coverage row; grammar spec, parser.mly, transform_validate.ml, phase8-action-ledger.json,
sections/cabol.md CBL-18 reads; locked fixture + FC01/FC03/FC06 exemplar line reads;
`cabol parse` on the artifact and on the locked fixture; SPENDING-INFO line tracking across
six commits; unit-wide diff-stat; LIMITATIONS/SOURCE/VERIFICATION full reads; coverage row
full read; pilot-t17 SHA256SUMS pin check.

Not run (law/scope): any build; any compiler or test suite; any corpus code; the other four
language routes; other cells' re-reviews (the adabasic observation §7.5 is a read-only
sighting, its audit belongs to its own cell); no write anywhere outside this dossier
(REVIEW.md, SHA256SUMS).
