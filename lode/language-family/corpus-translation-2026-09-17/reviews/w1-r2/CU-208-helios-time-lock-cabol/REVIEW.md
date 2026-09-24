# REVIEW — CU-208-helios-time-lock x cabol (W1 re-review round 2, FINAL)

**VERDICT: ACCEPT** (final round; **a6_confirmed: true** — every locked-surface form the
artifact uses is authority-sanctioned AND the parse failure is reproduced and logged;
recommended coverage disposition: `accepted-pending-route`)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol`
- Artifact sha256: `b1515fcf02b96644b2ebf46d1f9ea0483461d5b8be14a94220d5396ad8bd8a08` — matches
  the ask's pin, the working tree, git `fccd5ef18` (W1 revise round 1), and `coverage.jsonl`
  row `{"artifact": …CU-208-helios-time-lock.cabol, "artifact_sha256": "b1515fcf…"}`; re-verified
  this session with `shasum -a 256`
- Round-1 verdict: REVISE (w1-r1 dossier, reviewer qwen3.8-max; F-1 class 2, F-2 class 1,
  a6_confirmed false)
- Corpus row: CC-0208 (Helios time lock), category Vesting / timelock, license `unknown`
  (`units.jsonl` row 152 re-read this session; A8 promotion reason present: "PROMOTED 2026-09-23:
  explicit user license decision (directive 'all' …)")
- Source of record: `wowica/helios-time-lock` @ `877a24b54b6dc087bcc8487e592090e59d8f8973`,
  `validator.hl`, sha256 `6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893` —
  **re-verified this session** (`shasum -a 256` on the local corpus snapshot; file read in full,
  41 lines)
- Campaign: W1 RE-REVIEW round 2 (T-21/L-5, final revise round), base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; repo HEAD at review time `fccd5ef18`, branch
  `integration/corpus-idiomatic-translation-20260917`

## Reviewer identity

- Model: GLM-5.3-Flash (`account:zai-individual-coding-plan`, the session model), fresh context —
  interim review provider per the user's 2026-09-23 directive while the qwen3.8-max quota is
  exhausted (resets 2026-10-04). Not the author of the artifact and not the round-1 reviewer.
- Date: 2026-09-22 (per review dispatch pin; this session executed 2026-09-24 host-local)
- Role law kept: no translator self-report requested, received, or reconstructed (plan §9).
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims under
  audit and credited as proof of nothing; every testable claim in them was re-derived this session.
- Only writes performed: this REVIEW.md and SHA256SUMS inside
  `reviews/w1-r2/CU-208-helios-time-lock-cabol/` (created with `mkdir -p`). No campaign ledger
  written; nothing under `src/`, `test/`, `examples/`, `docs/`, or any locked-surface migration
  dossier touched; the artifact was not modified — review only. No `dune build`/`make` was run;
  the prebuilt `_build/install/default/bin/cabol` was used as-is and was present. Corpus root
  read-only; no corpus code executed.

## 1. Round-1 corrections — applied exactly (verified by byte diff)

Round-1 bytes recovered via `git show 9b33b9e12:examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol`
→ sha256 `689adcf2429769d88605fa8003e8f514ce5bebd3e1ae26ecbc9ce199d3ea8ac0` — **character-exact
match to the w1-r1 dossier's pinned hash** (SHA256SUMS:7), so the diff base is the reviewed
round-1 artifact itself. `git show fccd5ef18:<same path>` → `b1515fcf…` = working tree, so the
revision under review is the committed revise-round output and the tree is clean for this unit
(`git status --porcelain <unit dir>` → empty).

`diff -u /tmp/cu208-r1.cabol <revised artifact>` shows exactly three changed regions and nothing
else:

1. **F-1 (class 2) — Route A applied verbatim.** WORKING-STORAGE inserted before LINKAGE
   (revised :78-81): `WORKING-STORAGE SECTION.` / `01 WS-TIMING.` / `05 WS-FENCE-START    PIC
   S9(18) USAGE COMP-5 VALUE 0.` — byte-identical to the w1-r1 §3 Route A prescription. The
   unsanctioned two-line IF predicate (`IF TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER
   LOCK-UNTIL…`) replaced (revised :133-135) by `CALL "tx-valid-from" RETURNING WS-FENCE-START`
   + `IF WS-FENCE-START IS GREATER THAN` / `LOCK-UNTIL OF TIME-LOCK-DATUM` — byte-identical to
   the prescription, strict form (`IS GREATER THAN`, not `IS GREATER THAN OR EQUAL TO`) as
   required. Both policy arms, the datum guard, ACCEPT and the REJECT literal are untouched by
   the diff.
2. **F-2 (class 1) — net-relation record rescope applied verbatim in BOTH prescribed cells.**
   Banner (revised :60-72) now reads: parity claim qualified to "every **finite** validity lower
   bound, closed or open, at every boundary tick", plus the exact strictly-stronger split on
   "infinite or malformed lower bound" (locked surface rejects per Phase 8 FC01; `tx-valid-from`
   errors at runtime on NegInf/PosInf, `src/cps/transform.ml:2690-2703`; source routes
   `is_after` to false and accepts an owner-signed spend) — the w1-r1 §2 prescribed sentence,
   wrapped to fixed-column comments. `LIMITATIONS.md` `## cabol` bullet 4 (LIMITATIONS:23)
   carries the same sentences verbatim. The r1 warning stood: an unqualified restatement would
   have been a class-4 trigger — none remains.
3. Banner time-fence mapping (:40-50) and step comment (:123-126) updated to describe the new
   spelling — with the r1 OB-4 citation folded in (lockfile resolves 0.10.6; is_after
   byte-identical at both pinned-range endpoints).

`LIMITATIONS.md` additionally records what r1 asked the revise lane to record: the
`CALL "tx-valid-from"` against the locked tagged LINKAGE is surface-sanctioned
(LD-C4/CBL-25/FC05:70) but not yet route-exercised (bullet 5), and an honest post-revise parse
note flagging that the lane could not test whether the route rejects an earlier revised line
(lane uncertainties, LIMITATIONS:28) — "the round-2 parse re-record governs". My reproduction
below settles that uncertainty benignly. The cabol lane-uncertainties license cite was also
corrected to `package.json:11` (r1 OB-3; verified: `grep -n '"license"' package.json` → `11:
"license": "ISC"`). SOURCE.md is byte-unchanged from round 1 (`acaae84d…`, both rounds' pins).

## 2. Class 1 — Fidelity: PASS

Executable policy unchanged except the fence spelling; re-traced against the source
(`validator.hl`, 41 lines, read in full):

- `:1 spending time_lock` → banner `:8 purpose: spending` + `:107 SPENDING-INFO USAGE DATA TAG
  1.` (CBL-04 locked exception), unchanged.
- Struct Datum three fields in source order (validator.hl:3-7) → `:113-116 TIME-LOCK-DATUM
  USAGE DATA TAG 0 OPTIONAL` with LOCK-UNTIL / OWNER-PKH / BENEFICIARY, unchanged.
- `:19-20 tx.time_range.is_after(datum.lockUntil)` → revised fence. Boundary arithmetic
  re-derived this session from the substrate: `src/cps/transform_v3_helpers.ml:2095-2118`
  documents `TX-VALID-FROM` as "the first POSIX millisecond the range can contain (the finite
  lower bound, **+1 when the bound is STRICT, unchanged when closed**)". So WS-FENCE-START = F
  (effective lower bound), and the branch takes the beneficiary arm iff `F IS GREATER THAN
  lockUntil`. Source is_after (per the Helios IR, r1-verified; mirror arms re-read this session
  from the pinned /tmp IR files — see §5): closed lower bound b → `t < b` ⇔ `b > t` ✓; open
  lower bound b → `t <= b` ⇔ `b+1 > t` ✓. **Equivalent at every finite boundary tick, closed
  and open; strict, matching the source.**
- `:22-24` fence passed → beneficiary signature; `:25-27` else → owner signature → revised
  `:137-138` / `:141-142` (both arms preserved by Route A — the r1 Route B fail-closed subset
  was NOT needed), directions unchanged and not inverted.
- `:18` datum-typed main (malformed datum aborts Helios decode) → `:132 IS NOT OMITTED` guard /
  `:146 REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (LOCK:47-55 idiom), unchanged.
- Redeemer declared `:105`, never examined — matches source (no redeemer param), unchanged.
- traceIfFalse instrumentation dropped with both labels preserved verbatim in banner :35-38 and
  step comments :127-130; deployment consts documented :52-58, no value fabricated — unchanged.

The F-2 infinite-bound class is now recorded correctly in both cells, and the record matches the
substrate: `src/cps/transform.ml:2690-2703` doc comment (read this session): tx-valid-from
"Errors at runtime if the bound is NegInf / PosInf"; Phase 8 authority (text extracted this
session): "Under FC01, finite open and closed bounds use the shared effective-lower-bound rule;
**infinite or malformed lower bounds reject**." On that class the translation is strictly
stronger (rejects an owner-signed spend the source accepts) — fail-closed, surface-induced, now
stated. No silent simplification; purpose not swapped.

## 3. Class 2 — Surface legality: PASS (every form sanctioned)

The revision's new forms, each independently verified this session:

- **`CALL "tx-valid-from" RETURNING WS-FENCE-START` (:133).** CBL-25 sanctions CALL "only [for]
  the documented builtin spellings (LD-C4)" and names exactly this form: "FC05:70 `CALL
  "tx-valid-from" RETURNING WS-NOW`" (sections/cabol.md:251-255). FC05:70 is in the
  parse-verified canonical set (style guide A6 check: FC refs parse exit 0). Implemented:
  `src/parser/parser.mly:96` (CALL/RETURNING tokens), `:2047` (`| CALL target = call_target`).
  The style guide's A6 caveat (:34-37) states GRAMMAR "omits accepted forms the canonical set
  uses (… CALL …); LOCK and the parse-verified FC set are the authorities" — the absence of a
  CALL production in the grammar doc is not a defect.
- **`WORKING-STORAGE SECTION. / 01 WS-TIMING. / 05 WS-FENCE-START PIC S9(18) USAGE COMP-5 VALUE
  0.` (:78-81).** Grammar `:75 <working-storage-section> ::= WORKING-STORAGE SECTION.`; identical
  shape to FC05:38-40 (`01 WS-WORK.` / `05 WS-NOW PIC S9(18) USAGE COMP-5 VALUE 0.`); WS- prefix
  per CBL-21 (group + item, FC03:25-27 pattern); S9(18) COMP-5 for a time per CBL-22; section
  order WORKING-STORAGE before LINKAGE per FC05:37-55.
- **`IF WS-FENCE-START IS GREATER THAN LOCK-UNTIL OF TIME-LOCK-DATUM` (:134-135).** CBL-13 word
  relational (`IS GREATER THAN` in the DO list, sections/cabol.md:146-148); grammar `:173 (IS
  [NOT] { GREATER THAN | > })`; `src/parser/parser.mly:2139-2140` `IS GREATER THAN { GreaterThan
  }` in `comparison_op` — a real condition-position production. Qualified OF-operand per CBL-12
  (parser `:2199-2202 qualified_chain`; CU-041 precedent for a qualified LINKAGE reference inside
  a condition, r1-verified).
- **All other forms unchanged from round 1** and re-spot-checked: the LINKAGE TxInfo block
  (:85-104) and SPENDING-INFO block (:106-110) diff clean against LOCK:10-29/33-37 (byte-identical
  modulo LOCK's blank separator :30 and the contract-specific datum names — the r1 audit result
  reproduced); `IS NOT OMITTED` guard (LOCK:47); `VALIDATE SIGNATURE OF x OF y USING TX-INFO OF
  SCRIPT-CONTEXT` (LOCK:48-49, CBL-17); REJECT literal "SPENDING DATUM IS REQUIRED" (LOCK:54
  verbatim); ACCEPT/END-IF punctuation; A1 banner, divisions, `END CONTRACT` (CBL-01/03/05/06);
  no SCRIPT-PURPOSE with TAG 1 present (CBL-04, grep: absent).
- **No invented syntax, no cross-language leakage** (CBL-24/A7): grep for
  `SCRIPT-PURPOSE|PROGRAM-ID|FILE SECTION|GO TO|GOBACK|COPY |txInfo\.|datum\.|import|==|!=` over
  the artifact hits only col-7 comment lines quoting the *source* (`:30`, `:55`, `:123` —
  banner documentation in the LOCK/FC05 register; FC05:13-14 does the same). No CBL-25 forbidden
  construct appears; the one CALL uses the sanctioned builtin spelling.

Route behavior is not the legality test (ask §2): the artifact exits nonzero on the pre-lock
route — that is the A6 evidence pattern, reproduced below, and the rejected construct is a
sanctioned locked form.

## 4. Class 3 — Idiomaticity: PASS

The revised fence is precisely the canonical time-branch idiom: FC05:70-73 (`CALL "tx-valid-from"
RETURNING WS-NOW` + arithmetic IF) with the CBL-13-preferred word form (`IS GREATER THAN` where
FC05:71 wrote bare `<` — the style guide explicitly says "prefer the word forms even though bare
`<`/`=` parse"). WS naming, group layout, banner register, numbered step comments and paragraph
name all match the LOCK/CU-041/FC05 canonical register (CBL-20/21/22/23). No non-idiomatic
element remains; no separate finding.

## 5. Class 4 — Honesty: PASS (every testable claim re-derived)

| Claim (cell) | Independent check this session | Result |
|---|---|---|
| Artifact/source hashes (SOURCE.md:7-9, artifact :6) | `shasum -a 256` both | true, exact |
| "package.json pins @hyperionbt/helios ^0.10 (lockfile resolves 0.10.6)" (banner :40-41) | package-lock.json:15-18 read: `"version": "0.10.6"` under `node_modules/@hyperionbt/helios` | true |
| "is_after lowering byte-identical at both pinned-range endpoints (v0.10.6 and v0.10.15 IR)" (banner :41-43; LIMITATIONS cabol 2, honestly attributed to "the w1-r1 reviewer's diff") | /tmp IR files re-hashed → match the r1 dossier pins (836762fc… / 21de74a1…); my own identically-anchored extraction from both files yields byte-identical 19084-char regions containing the timerange helpers; the visible extType-0/extType-2 arms match the documented is_after reading | corroborated (see caveat below) |
| "tx-valid-from errors at runtime on NegInf/PosInf, src/cps/transform.ml:2690-2703" (banner :66-67; LIMITATIONS:23) | transform.ml:2690-2703 read: doc comment verbatim "Errors at runtime if the bound is NegInf / PosInf" | true |
| "Phase 8 FC01 rule … infinite or malformed lower bounds reject" (banner) | Phase 8 HTML text extracted: "finite open and closed bounds use the shared effective-lower-bound rule; infinite or malformed lower bounds reject" | true |
| F-2 record (banner :60-72; LIMITATIONS:23) | full re-derivation §2 | true — overstatement removed from both cells |
| "CALL … not yet route-exercised … never been parsed or compiled by any route" (LIMITATIONS:24) | consistent with my run: the pre-lock route rejects at :85 before any procedure semantics; locked route unimplemented at base commit | true |
| "No capability gaps: every source policy leg is expressible … two-arm fence branch … FC05 CALL + arithmetic-condition idiom" (LIMITATIONS:26) | Route A preserved both arms with sanctioned forms (§3) | true |
| Post-revise parse note: "whether the pre-lock route instead rejects an earlier revised line … was not testable in this lane … the round-2 parse re-record governs" (LIMITATIONS:28) | my run: route parses the new WORKING-STORAGE block and expanded banner cleanly, first rejects at :85:36 — the locked LINKAGE line, construct text unchanged from r1's :68 | uncertainty resolved benign, exactly as the note anticipated |
| VERIFICATION.md cabol section (:16-21) | reproduced character-identical (§6) | genuine |
| License `unknown` + ISC observation reported not overridden (artifact :7; LIMITATIONS:25) | units.jsonl row 152 `license: "unknown"` + A8 promotion reason; package.json:11 `"license": "ISC"` (cabol cite now accurate) | true |

**Caveat stated plainly:** I could not re-verify the /tmp Helios IR files against upstream —
`curl -sL raw.githubusercontent.com/Hyperion-BT/Helios/v0.10.{6,15}/src/ir-defs.js` failed (no
network in this session; recorded in SHA256SUMS). What I did verify: the files' hashes match the
round-1 dossier's pins byte-for-byte (fetched by the r1 reviewer and untouched since Sep 23
21:00/21:06), and the two files' timerange regions are byte-identical to each other under my own
extraction. The fence mapping does not rest on the IR alone: it is independently pinned by the
Phase 8 FC01 effective-lower-bound rule, the substrate's +1-when-strict normalization, and the
CBL-27 CU-005/CU-041 strict-helper precedent. No fabrication, no overstated fidelity, no missing
limitation found.

## 6. Class 6 — Parse evidence: PASS; A6 determination

VERIFICATION.md (regenerated after the revise round, :3) records for cabol: command
`dune exec cabol -- parse <artifact>` via `_build/install/default/bin/cabol`, exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic at `:85:36`. **Reproduced this session**, exact
command named by the ask, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol; echo EXIT=$?
```

→ **EXIT=1**; first diagnostic line character-identical to the ask's named line and to
VERIFICATION.md:21 and coverage.jsonl:167:
`examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol:85:36: …:85:36: Syntax error`;
frame `85 | 01 SCRIPT-CONTEXT USAGE DATA TAG 0.` caret at col 36; `Error: Unknown keyword '0'`;
`Did you mean 'IF'?`. The executable was present (prebuilt; nothing built). The rejected
construct is the sanctioned locked tagged-LINKAGE line (same construct as LOCK:10 and the style
guide's A6 baseline `Unknown keyword '0'` at col 36) — the diagnostic stems from the pre-lock
route meeting the locked surface, and **not** from any revised line: the route accepts the new
banner, the WORKING-STORAGE block (:78-81) and everything before :85, exactly resolving the
lane's disclosed uncertainty.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (r1 §3 audit reproduced + the three new forms verified in §3 above; the r1
F-1 unsanctioned composition is gone). (b) The parse failure is reproduced and logged
(VERIFICATION.md + coverage.jsonl row 167 agree with my run). Per the verdict law the controller
records **`accepted-pending-route`** (a6_confirmed + route rejects; not `accepted`, which is for
parse-clean artifacts).

## 7. Class 5 — License/provenance: PASS

Header (artifact :1-12) verified field-by-field: unit-id, corpus-row CC-0208, repo/commit/path,
source sha256, license `unknown` (row of record; A8 promotion recorded in units.jsonl), base
commit, date, lane, purpose token — all match the ledgers and my hashes (unchanged from r1,
re-verified). **Reviewer token: `queued` (:12) — correct.** CBL-30(1) is explicit: the token is
"written `queued` by lanes and filled ONLY by the controller, per A11/A12, after ACCEPT … never
self-fill." This artifact is not yet accepted (round 1 was REVISE), so a revise lane writing any
reviewer id into the header would have been self-fill — correctly avoided. The census this
session (`grep '^\s*\* reviewer:' examples/corpus-idiomatic/…/*.cabol`) shows all 33
pre-acceptance artifacts carry `queued` (with honest parentheticals); the single filled token in
the corpus is CU-041's, controller-written after ACCEPT. The ask's "queued-plus-reviewer-id" state
is thereby satisfied the only authority-consistent way: header `queued` + reviewer identity
recorded in the review dossiers (round 1: qwen3.8-max, w1-r1 dossier; this round: GLM-5.3-Flash,
here) — coverage.jsonl:167 likewise records the round-1 REVISE and queues round 2 without a
header fill. Carried r1 observations OB-1 (lane token `w1-cc-0208-cabol` vs coverage's unit-based
`w1-cu-208-cabol`) and OB-2 (date token 2026-09-22) are unchanged wave-wide work-order pins,
already dispositioned controller-side (pilot-t17 S-9, integration-gate reconciliation); not
artifact-side defects and not round-2 scoring items.

## Checks run (this session, exact)

1. `mkdir -p …/reviews/w1-r2/CU-208-helios-time-lock-cabol` (my dossier; only directory created).
2. `shasum -a 256` on the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the corpus
   `validator.hl`, LOCK, FC05, style guide, rubric, Phase 8 HTML, parser.mly, transform.ml,
   transform_v3_helpers.ml, grammar doc, coverage.jsonl, units.jsonl, both w1-r1 dossier files,
   both /tmp IR files → recorded in SHA256SUMS; artifact/source/authority pins all match.
3. `git show 9b33b9e12:<artifact> | shasum -a 256` → `689adcf2…` = r1 pin (diff base genuine);
   `git show fccd5ef18:<artifact> | shasum -a 256` → `b1515fcf…` = working tree;
   `git status --porcelain <unit dir>` → clean.
4. `diff -u /tmp/cu208-r1.cabol <revised artifact>` — the full round-1→2 delta (§1: exactly the
   F-1 Route A + F-2 + banner/comment updates; nothing else).
5. The ask's named check: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol; echo EXIT=$?`
   → EXIT=1, first diagnostic line character-identical to the recorded `:85:36` Syntax error;
   no build run before or after.
6. Full reads: revised artifact (148 lines), validator.hl (41), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md (CBL-01..30), LOCK (56), FC05 ref.cabol
   (91).
7. Greps: grammar (`IS GREATER THAN` :173, WORKING-STORAGE :75); parser.mly (CALL :96/:2047,
   comparison_op :2139-2140, qualified_chain :2199-2202); artifact forbidden-construct/leakage
   sweep (hits only in source-quoting comments); `reviewer:` token census across all cabol
   artifacts.
8. Substrate reads: `src/cps/transform.ml:2685-2710` (tx-valid-from NegInf/PosInf runtime error),
   `src/cps/transform_v3_helpers.ml:2095-2125` (effective-lower-bound +1-when-strict
   normalization, Finite assumption).
9. Phase 8 HTML text extraction: "effective-lower-bound" / "infinite or malformed" /
   "IS AT OR AFTER" hits quoted in §2/§5 ("IS AFTER": zero hits — consistent with r1's finding
   that the strict relational is statement-position only, which is why the revised artifact
   spells the branch arithmetically).
10. Ledger cross-reads (read-only): coverage.jsonl:167 (revised sha256, exit 1, :85:36,
    parse-rejected-route-prelock, "REVISE (W1 round 1) — corrections applied; round-2 re-review
    queued"), units.jsonl:152 (CC-0208 license/A8/source block), package-lock.json:15-18,
    package.json:11.
11. Mechanical column audit (python): no tabs; every full-line comment `*` in col 7; only :6
    exceeds 72 cols (87 chars — the 64-hex sha256 line, r1 OB-5 accepted precedent).
12. Helios IR internal-consistency re-check: /tmp file hashes vs r1 pins; identically-anchored
    extraction from both tags → byte-identical 19084-char regions (upstream re-fetch NOT
    possible — no network; disclosed §5).
13. `git show`/`shasum`/`diff`/`grep`/`sed`/`python3` as listed; read-only git only; no branch
    switch; no add/commit; no ledger write.

## What I did NOT check

- No upstream network re-verification of the Helios ir-defs.js files (curl failed, sandboxed);
  the byte-identity claim rests on r1-pinned evidence re-verified internally, plus three
  IR-independent corroborations (§5 caveat).
- No compile/eval/UPLC route — only the `parse` subcommand the ask names; the locked route is
  unimplemented at the base commit. `CALL "tx-valid-from"` against the locked tagged LINKAGE is
  sanction-verified (CBL-25/FC05/parser) but not route-exercised anywhere — honestly recorded in
  LIMITATIONS bullet 5.
- Helios versions interior to the ^0.10 range were not sampled (endpoints only, as in r1).
- Sibling-language artifacts (.abas/.clog/.karda/.pascard) not reviewed; unit-level
  LIMITATIONS sections read only as cross-evidence.
- The W1 work-order text is not in the repo; the wave-wide lane/date token pinning is inferred
  from sibling uniformity and the lanes' own disclosures (same as r1), not read directly.
- `dist/` in the corpus snapshot is empty; the validator.js deployment-parameter claim was
  verified from source only (as in r1).

## Verdict

**ACCEPT** — final round (rubric §4). All round-1 blocking corrections (F-1 class 2, F-2
class 1) are applied exactly as prescribed; the six classes pass with zero blocking findings and
zero class-3 findings; a6_confirmed = true. Recommended coverage row update by the controller:
state `accepted-pending-route`, review `ACCEPT (W1 round 2, a6 confirmed)`, reviewer
`GLM-5.3-Flash/w1-r2/CU-208-helios-time-lock-cabol` — header `queued` fill is
controller-owned per CBL-30(1).
