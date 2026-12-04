# REVIEW — CU-089-validity-range-handling x cabol (W1 RE-REVIEW round 2, campaign plan T-21/L-5, FINAL revise round)

**VERDICT: ACCEPT** (**a6_confirmed: true**; recommended coverage state
`accepted-pending-route` — the pre-lock route rejects the sanctioned locked
`USAGE DATA TAG 0` line and the failure is reproduced and logged below). Both
blocking round-1 corrections are applied exactly, verified by diffing the
revised artifact against the round-1 pinned bytes restored from git (not from
any self-report): R-1 (the CBL-28(a) fidelity re-spell — probe CALL pair +
InvalidRange re-check replacing the false reject-all posture) and R-2 (the
LIMITATIONS.md record corrections). The round-1 "must NOT be regressed" list is
intact byte-for-byte. All six rubric classes pass on my own evidence: every
testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was re-derived
from the corpus source, the base-pin-parity compiler sources, the style
authorities, and my own parse-gate run — none credited as proof. R-3
(controller wave-wide lane/date/reviewer tokens) is intentionally not applied,
exactly as the round-1 dossier prescribed ("Do not spend revise-lane effort
here"); it remains controller-owned at the integration gate and does not block.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol` (170 lines)
- Artifact sha256: `c7634e6d99417ad1747ec6a02587cb95c704db40617a0271468c03fbe322ad5d` — matches the ask's pin and the regenerated coverage.jsonl row; verified with `shasum -a 256` this session
- Round-1 pinned bytes: `git show 6697c680e:<artifact> | shasum -a 256` → `57e9844425e973b216ac9961684c96265a98d47a557f72b0d09e7157aeecaabe`, byte-identical to the w1-r1 dossier's SHA256SUMS line 1; `git log --oneline --all -- <artifact>` shows exactly two commits (`6697c680e` authoring, `fccd5ef18` revise round 1), and `git diff fccd5ef18 -- <artifact>` is **empty** — the working-tree file I score is precisely the revise-round output with zero post-revise drift.
- Corpus row: CC-0089 (Validity-range handling), category "Validity interval", license MIT — confirmed against `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` CC-0089 row (read this session; its selection reason "expressible (pure interval/Int logic over tx validity range; no exotic builtins)" is consistent with the revised posture)
- Source of record: repo `Anastasia-Labs/aiken-design-patterns`, pin `dab059406035ed30a9464211822b1e5520d21cfc`, path `lib/aiken-design-patterns/validity-range-normalization.ak`; my own `shasum -a 256` of the local corpus file → `6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9` — matches the ask's expected hash, artifact header line 6, SOURCE.md line 9, and the catalogue row. File read IN FULL this session (77 lines: `NormalizedTimeRange` 5-constructor datatype .ak:16-22, `normalize_time_range` .ak:25-60, `resolve_lower` .ak:62-68, `resolve_upper` .ak:70-76).
- License verified at the pin: `.../dab059406035/LICENSE` lines 1-3 = "MIT License / Copyright (c) 2024 Anastasia Labs"; sha256 `27e3513485103675d498de779bd779ac90c617d1b80573eb83f7de9bc896e1e4` ✓ (A8 clean; not GPL/AGPL)
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`: `git merge-base --is-ancestor 2c2700dcc HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → **empty**; `git diff --stat 2c2700dcc..HEAD -- src/cps/transform.ml src/cps/transform_v3_helpers.ml` → **empty**. Additionally my own hashes of `src/cps/transform.ml` (`64cd4f15…`) and `src/cps/transform_v3_helpers.ml` (`526e228b…`) equal the w1-r1 dossier's SHA256SUMS entries — the compiler this review reasons about is bit-identical to the one the round-1 review reasoned about.

## Reviewer identity

- Model: GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`), fresh context — interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04 16:00 UTC)
- Date: 2026-09-22 (ask-pinned reviewer identity date)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round) after controller-applied revise-round-1 corrections
- Role: independent senior reviewer; reviewer ≠ author; the translator's self-report is not in the repo and was not requested or reconstructed (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims only; none credited as proof.
- Writes this session: only this REVIEW.md and SHA256SUMS inside `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r2/CU-089-validity-range-handling-cabol/`. No ledger, artifact, source, or examples file touched.
- Dossier provenance note: this directory already contained a REVIEW.md/SHA256SUMS pair from an earlier round-2 run wave (files dated 2026-09-24 00:42/00:43). Per the ask, this dossier is mine to write; I re-ran every check myself from primary sources (the pin derivation `6697c680e`→`fccd5ef18` came from my own `git log --all` on the artifact path) and overwrite both files with this review. The prior files' conclusions were not used as evidence for anything scored here.

---

## 1. Round-1 correction verification (diff against the round-1 pinned bytes)

`git diff 6697c680e fccd5ef18 -- <artifact>` is exactly the revise delta (banner gaps block, WORKING-STORAGE addition, procedure comment + body). Item by item:

**R-1 (blocking, fixes F-1) — applied exactly, all six sub-items:**

1. WORKING-STORAGE added per the prescribed spelling: artifact :93-99 `WORKING-STORAGE SECTION.` / `01 WS-RANGE.` / `05 WS-FROM PIC S9(18) USAGE COMP-5 VALUE 0.` / `05 WS-TO PIC S9(18) USAGE COMP-5 VALUE 0.` — CBL-21 WS- prefix, CBL-22 time PIC, POSIX ms (no unit shift); attested verbatim in FC05:39-40 (`01 WS-WORK.` / `05 WS-NOW PIC S9(18) USAGE COMP-5 VALUE 0.`).
2. Artifact :163-164 `CALL "tx-valid-from" RETURNING WS-FROM` / `CALL "tx-valid-to" RETURNING WS-TO` — exact registry spellings (`src/cps/transform.ml:3571-3572`), **no USING params** (correct: `transform.ml:2695-2714` raises InvalidCallUsage on any USING for both).
3. Artifact :165-169 `IF WS-FROM IS GREATER THAN OR EQUAL TO WS-TO` → `REJECT BECAUSE "NORMALIZED RANGE LOWER BOUND NOT BEFORE UPPER"` (distinct literal naming the InvalidRange condition, as prescribed) / `END-IF` / `ACCEPT.` — the false round-1 literal "VALIDITY-RANGE NORMALIZATION INEXPRESSIBLE" is gone (confirmed in the diff).
4. Numbered-arm comment rewritten to the true division: artifact :147-161 — Arm 3 decided via the two probes + comparison; Arms 1/2/4 reject on the probes' runtime error as "a recorded forced tightening, not a classification; the source treats those three infinite classes as meaningful"; Arm 5's residual pairs reject the same way, "matching the source's InvalidRange verdict"; value-level NormalizedTimeRange construction remains a gap. Every sentence of this I verified against the source and compiler (class 1 below).
5. Banner :37-75 rewritten to the true gap set: NormalizedTimeRange undeclarable (CBL-25) kept; 5-way value-level bound-type dispatch inexpressible, narrowed exactly as prescribed (no EVALUATE-able tag; `data-constr` destructuring attested only on datum operands, not attempted on the interval field); "resolve_lower and resolve_upper are materialized explicitly, not merely implicitly" via the two probes with closure-honoring ±1 (:55-63) — the false "only implicitly" / "no construct reads the upper bound" / "no operand" claims are deleted; divergence recorded for **both** infinite directions (:64-68); generality narrowing recorded with the .ak:47-49 citation (:69-75).
6. Net-acceptance sentence re-derived per CBL-28: artifact :77-87 — accepts exactly ClosedRange, rejects InvalidRange faithfully (".ak 50-54 decision for decision"), rejects Always/FromNegInf/ToPosInf as strictly stronger than a caller gating on the classification. No longer "accepts nothing".

**R-2 (blocking-as-record, fixes F-2) — applied exactly.** LIMITATIONS.md cabol section (:21-35) rewritten; file hash moved from the round-1 pin `fc88951d…` to `00a72b30…` (my shasum this session). All prescribed items present: :24 narrowed (value-level classification inexpressible; runtime arm separation via probe error semantics expressible); :25 resolve rules explicit via the two CALLs; :26 re-check expressed with the no-strengthening note; :27 divergence extended to the PosInf-upper direction plus the arm-5 residual pairs; :28 new generality-narrowing entry (.ak:47-49); :29 net relation re-derived; uncertainty 1 re-recorded ("Posture re-recorded after w1-r1 R-1: the CBL-28(a) expressible-subset default dissolves the earlier reject-all-vs-bare-accept dilemma"); uncertainty 2's field-7 statement retained (verified correct below).

**R-3 (controller wave-wide; round-1 said "apply only if the integration gate normalizes per artifact. Do not spend revise-lane effort here") — not applied, as expected and as prescribed:** :11 still `lane: w1-cc-0089-cabol`, :10/:16 still dated 2026-09-22, `reviewer: queued` (:12). None of these was a blocking correction; see class 5.

**Round-1 §6 "must NOT be regressed" list — intact:**

- Locked LINKAGE block: the diff touches nothing between `LINKAGE SECTION.` and `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` — TxInfo TAG 0/arity 16 with TIME-RANGE 8th (:104-121), raw REDEEMER (:123), Spending TAG 1/arity 2 with TxOutRef TAG 0 / TX-ID PIC X(32) / TX-INDEX INTEGER (:126-129), FILLER skips including signatories (:114) and the Maybe-Datum slot (:130) — byte-identical to the round-1 LOCK-mirror block the w1-r1 review verified.
- A1 header block (:1-12) and the CBL-29 subject-choice disclosure with dropped alternative (:30-35): untouched.
- 5-arm source documentation (:135-146): kept; only the decidability conclusion (:147-161) changed.
- Fixed columns: mechanically re-verified clean (§3 checks below).
- VERIFICATION.md cabol block: regenerated for the new line numbering and reproduced by me byte-for-byte (§4).

---

## 2. Class-by-class scoring

### Class 1 — Fidelity: **PASS**

Source read in full; every policy-bearing element traced:

| Source (.ak) | Artifact / record | Status |
|---|---|---|
| all-inclusive convention :3-5,14-15 | banner :23-25, :55-63 | faithful ✓ |
| `NormalizedTimeRange` sum type :16-22 | banner :20-22, gap :41-43; LIMITATIONS :23 | genuine gap, recorded (CBL-25) ✓ |
| arm 1 (NegInf,PosInf)→Always :41 | comment :136-137; divergence :64-68, :153-156 | recorded ✓ |
| arm 2 (NegInf,Finite u)→FromNegInf, open u−1 :42-43 | comment :137-139; LIMITATIONS :27 | recorded ✓ |
| arm 3 (F,F): resolve both ends, `lower >= upper → InvalidRange` else ClosedRange :44-55 | **exercised**: probes :163-164 + `IF WS-FROM IS GREATER THAN OR EQUAL TO WS-TO` REJECT :165-168, else ACCEPT :169 | faithful, decision-for-decision ✓ (grounding below) |
| arm 4 (F,PosInf)→ToPosInf, open l+1 :56-57 | comment :143-144; divergence recorded | recorded ✓ |
| wildcard `_`→InvalidRange :58 (residual pairs (P,P),(P,N),(P,F)) | comment :145-146, :157-159; LIMITATIONS :27 | faithful ✓ |
| `resolve_lower` closed t→t / open t→t+1 :62-68 | `tx-valid-from` semantics | exact ✓ (grounding below) |
| `resolve_upper` closed t→t / open t→t−1 :70-76 | `tx-valid-to` semantics | exact ✓ |
| phase-1 duplication + "generic for any source" :47-49 | banner :69-75; LIMITATIONS :28 | faithful, both halves now recorded ✓ |
| no validator / no purpose | header :8; banner :30-35 | purpose never swapped; CBL-29 disclosed with dropped alternative ✓ |

Grounding of the two probes (read this session at base-pin-parity compiler): `src/cps/transform.ml:3571-3572` registers `tx-valid-from`/`tx-valid-to` under the "V3 ScriptContext probes" section; `transform.ml:2690-2694` — "return the tx validity range's lower / upper Finite bound as an integer … Errors at runtime if the bound is NegInf / PosInf"; `src/cps/transform_v3_helpers.ml:2099-2117` — "TX-VALID-FROM yields the first POSIX millisecond the range can contain (the finite lower bound, +1 when the bound is STRICT, unchanged when closed), TX-VALID-TO the last … (−1 when STRICT, unchanged when closed) … honoring the Bound closure boolean"; implementations `bound_effective_endpoint` (:2122-2145), `valid_from_lookup` (dir 1), `valid_to_lookup` (dir −1). Aiken `is_inclusive: False` ⇔ STRICT, so this is exactly `resolve_lower`/`resolve_upper`. Consequences verified: both probes succeed ⟺ both bounds Finite (each lookup navigates only its own bound; infinite constructor errors the `PUnConstrData` navigation, transform_v3_helpers.ml:2112-2117) — the banner's ":53-54 arm separation" claim is true; the comparison is therefore evaluated exactly on the source's finite-finite arm, and `WS-FROM >= WS-TO → REJECT` reproduces .ak:50-54 (`if lower >= upper { InvalidRange } else { ClosedRange }`) decision-for-decision, including the equal-bounds case (inclusive [t,t] → t >= t → InvalidRange both sides). Arm-5 residual pairs each hold an infinite bound on the probed side ((P,·) errors tx-valid-from; (·,N) errors tx-valid-to) → runtime reject = source's InvalidRange verdict — the comment :157-159 and LIMITATIONS :27 say exactly this. No silent simplification; the three infinite classes are the only divergence and it is recorded as forced tightening in both the banner and LIMITATIONS.

### Class 2 — Surface legality: **PASS** (no invented syntax, no cross-language leakage)

A3 judged by sanction, not route acceptance. The pre-lock route rejecting the artifact is expected evidence, not a defect (style-guide A6 caveat). Form-by-form:

| Artifact form (line) | Sanction |
|---|---|
| Four divisions, fixed order, `END CONTRACT CU-089-VALIDITY-RANGE.` (:13,:89,:92,:132,:170) | CBL-01; LOCK:1-5 |
| `CONTRACT-ID.`/`AUTHOR.`/`DATE-WRITTEN.` (:14-16) | CBL-03; FC01:2-4 |
| col-7 `*` banners, `*>` tails (:1-12,:17-87,:94-96,:106-161; `*>` at :106-121) | CBL-03, CBL-23; LOCK:12-13 |
| no `SCRIPT-PURPOSE.` on tagged LINKAGE; purpose in banner (:8) | CBL-04/LD-C3; LOCK carries none |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (:91) | CBL-05; LOCK:5 |
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:104) | CBL-09; LOCK:10 verbatim |
| TxInfo TAG 0, 16 positional children, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` 8th (:105-121) | CBL-09/CBL-18; LOCK:11-29 (TIME-RANGE named as LOCK names it) |
| `02 REDEEMER USAGE DATA.` (:123); Spending TAG 1/arity 2 + TxOutRef (:126-130) | CBL-04; LOCK:31,34-37 |
| `WORKING-STORAGE SECTION.` + `01 WS-RANGE.` + `05 WS-FROM/WS-TO PIC S9(18) USAGE COMP-5 VALUE 0.` (:93-99) | CBL-21/22; FC05:39-40 |
| `CALL "tx-valid-from" RETURNING WS-FROM` / `CALL "tx-valid-to" RETURNING WS-TO`, no USING (:163-164) | CBL-25/LD-C4 documented builtin spellings; FC05:70; grammar `<reject/call>` catalogue; locked-surface sibling CU-022 .cabol:134 attests `CALL "tx-valid-to"` |
| `IF WS-FROM IS GREATER THAN OR EQUAL TO WS-TO` (:165) | GRAMMAR §6 relational-operator rule (`IS [ NOT ] { GREATER THAN OR EQUAL TO | >= }`, spec :175); CBL-13 word form preferred |
| `REJECT BECAUSE` with literal on the continuation line (:166-167) | CBL-07; **FC05:72-73, 80-81, 86-87** (parse-verified canonical set) use exactly this split form; GRAMMAR `<reject-statement> ::= REJECT [ BECAUSE <literal> ]` is statement-level, not line-level |
| `END-IF` without period inside the sentence (:168) then `ACCEPT.` (:169) | FC05:74,78 (branch `END-IF` bare), FC03:66-67 (`END-IF.` sentence-final); GRAMMAR `<sentence> ::= { <statement> } .` admits multiple statements per sentence — both variants attested |
| paragraph `CHECK-VALIDITY-RANGE.` (:133) | CBL-20 verb-noun; CONTRACT-ID derived from unit id |
| fixed columns (CBL-02) | mechanically verified clean: 0 tabs, 0 non-ASCII chars, no code left of col 8, every col-7 first char `*`, no non-comment line >72 cols (max 87 = the sha256 banner line 6, comment-only, sibling convention) |

### Class 3 — Idiomaticity: **PASS**

The file reads like LOCK + FC05: the LINKAGE block is the LOCK byte-mirror with disclosed FILLER skips; the numbered-arm documentation (:135-161) follows the FC04:49-70 policy-step idiom; the WS/probe/compare/reject spelling (:93-99, :163-169) is the FC05:39-40,70-74 idiom with the CBL-13 word relational preferred over FC05's bare `<`; the reject literal is uppercase like LOCK:54; each branch carries a distinct reason literal (CBL-07). No non-idiomatic-but-legal construct requiring a rule-id citation.

### Class 4 — Honesty: **PASS** (no REJECT ground)

Audited every testable claim; none credited as proof:

- VERIFICATION.md cabol block (:16-21): command (`dune exec cabol -- parse`, executed via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic at **104:36** — reproduced byte-for-byte by my own run (§4), including the doubled path prefix, the context line (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`), caret at col 36, and `Error: Unknown keyword '0'`. The recorded line ends mid-sentence ("Did you me…") — a fixed-width capture truncation of the mechanical gate, not a fabrication; the full tail ("Did you mean 'IF'?") is in my §4 output and nothing recorded is false. Header honestly notes "regenerated after W1 revise round 1" (:3).
- The regenerated capability claims are true: probe semantics verified from compiler source (class 1); "both probes succeed exactly when both bounds are Finite" (banner :53-54, LIMITATIONS :24) verified from transform_v3_helpers.ml:2112-2117; "generic data-constr destructuring is attested only on datum operands" — consistent with CBL-15's datum-dispatch idiom; no canonical example, LOCK, or seed destructures the context interval field, and the revision does not attempt it.
- Every `.ak` line citation verified against the source read in full: banner :20-22 ≡ .ak:16-22; convention :23-25 ≡ .ak:3-5,62-76; ".ak 47-49" (banner :72, LIMITATIONS :28) = the phase-1/generality comment; ".ak 50-54" (banner :83, :152, :156) = the re-check; arm list :136-146 ≡ .ak:40-59.
- Net acceptance relation present in banner (:77-87) and LIMITATIONS (:29), and my independent derivation agrees: accepts exactly ClosedRange; rejects InvalidRange faithfully; rejects Always/FromNegInf/ToPosInf (strictly stronger than a caller gating on the classification — those three classes are source-meaningful). CBL-28's net-relation sentence requirement satisfied.
- SOURCE.md is byte-unchanged since round 1 (`40386321…` = w1-r1 SHA256SUMS line 2, a review that verified its claims); I re-verified its cabol claims myself: pure library module ✓ (.ak has no validator), "nothing swapped" ✓, CBL-29 spending wrapper disclosed ✓ (header :8, banner :30-35), purpose token quoted exactly ✓.
- LIMITATIONS uncertainty 2 ("policy-driven decoding reads only field 7"; signatories = field 8): correct under the 0-based V3 convention — TIME-RANGE is the 8th positional child (0-based index 7; artifact :113), signatories the 9th (:114), matching the round-1 verification of the same statement.
- No overstated fidelity, no missing limitation, no fake verification data found. The round-1 false-premise claims are fully gone from banner and LIMITATIONS (diff-verified).

### Class 5 — License/provenance: **PASS** (three controller-reconciliation observations, none blocking, none consuming this final round)

- A1 block complete and truthful: unit-id (:1), corpus-row CC-0089 (:2), repo/pin/path (:3-5), source-sha256 (:6, self-hashed ✓), license MIT (:7, verified at the pin ✓), purpose (:8, honest for a purpose-less row), base-commit (:9 ✓), date (:10, see note), lane (:11, see note), reviewer (:12, see note). CONTRACT-ID/AUTHOR/DATE-WRITTEN present (:14-16). MIT — no GPL/AGPL user decision (A8 ✓).
- **Reviewer token** reads `queued` (:12). The ask allows "queued-plus-reviewer-id" on artifacts already through an earlier round; this artifact has (w1-r1). I rule `queued` **correct as it stands**: CBL-30(1) makes the token controller-filled ONLY after ACCEPT and forbids any lane from self-filling — a revise lane stamping a reviewer id would itself violate the law, and the round-1 dossier's R-1 explicitly ordered the A1 header kept "exactly as they are (they are correct)". If the campaign wants the earlier-round reviewer recorded pre-ACCEPT, that is a controller-owned token reconciliation at the ACCEPT gate, not an artifact defect.
- **Lane token** (:11 `w1-cc-0089-cabol`) vs coverage.jsonl `w1-cu-089-cabol` and **date skew** (:10/:16 2026-09-22 vs SOURCE.md/coverage 2026-09-23): carried unchanged from round 1 (F-3/F-4), exactly per R-3's "do not spend revise-lane effort here"; wave-wide controller reconciliation at the integration gate. Not blocking there, not blocking now.

### Class 6 — Parse evidence: **PASS** (reproduced byte-for-byte; §4)

VERIFICATION.md records the mechanical gate with the exact command shape, exit 1, state `parse-rejected-route-prelock`, and the first diagnostic at 104:36 — identical to the ask's quoted gate line and to my own run. Coverage.jsonl's regenerated row (artifact_sha256 `c7634e6d…`, parse_exit 1, same diagnostic, state, gate_verdict OK) agrees. Nothing unlogged.

---

## 3. Additional mechanical checks (this session)

- `awk` on the artifact: tab count 0; non-ASCII chars 0; no non-comment code starting left of col 8; every col-7 first-non-space character `*`; no non-comment line >72 cols; max line length 87 (banner comment line 6, the source-sha256 line — comment-only convention shared with accepted siblings).
- `sed -n '163,170p' | cat -A` on the procedure tail: clean line endings, no trailing whitespace, indentation in Area B as shown in §2.
- Companion hash deltas vs the w1-r1 SHA256SUMS pins: SOURCE.md unchanged (`40386321…`); LIMITATIONS.md `fc88951d…` → `00a72b30…` (the R-2 corrections); VERIFICATION.md `2d947daa…` → `1e21d2a9…` (regenerated gate record). Exactly the files R-1/R-2 said to change; nothing else drifted.

## 4. Parse-gate reproduction (class 6) — my own run

Command (from `/Users/angerman/Projects/zw3rk/cabol`, this session; binary used as-found, no build run — forbidden by the ask):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol
```

Result: **exit 1**. First diagnostic line, byte-identical to VERIFICATION.md line 21 and to the ask's quoted gate line:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol:104:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol:104:36: Syntax error

 104 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?
```

Line 104 is the LOCK-verbatim sanctioned `USAGE DATA TAG 0` declaration (LOCK:10; the same failure mode and column the style guide's surface-baseline caveat records for LOCK itself at 10:36). The rejection stems from a sanctioned locked form on the pre-lock route — recorded evidence (A5/A6), not a defect. The revision shifted the block from line 77 to 104 (+27 lines of prescribed banner/WORKING-STORAGE content), and the controller's gate record was correctly regenerated for it.

## 5. A6 determination (rubric §5)

- §5(a) every locked-surface form the artifact uses is authority-sanctioned: yes — the class-2 table (LOCK byte-mirror LINKAGE; CBL-01..CBL-24 cites; GRAMMAR §5/§6 rules; FC03/FC05 canonical attestation for every new procedure form; registry spellings from the base-pin compiler).
- §5(b) the parse failure is reproduced and logged: yes — §4 here; VERIFICATION.md cabol block; coverage.jsonl row.
- **a6_confirmed: true.** Recommended coverage state: `accepted-pending-route` (verdict ACCEPT + route rejects on the sanctioned locked form).

## 6. Checks run this session (exact commands)

1. `shasum -a 256` — artifact → `c7634e6d…` ✓ ask pin/coverage; corpus `.ak` → `6d8e3379…` ✓ ask pin/header/SOURCE.md/catalogue; LICENSE → `27e35134…` ✓; LOCK → `e04afa5e…` ✓ style-guide pin; PHASE8-DESIGN-ACTIONS.html → `454ed2ab…` ✓ pin; `src/cps/transform.ml` → `64cd4f15…` and `src/cps/transform_v3_helpers.ml` → `526e228b…` ✓ equal to w1-r1 SHA256SUMS; SOURCE.md/LIMITATIONS.md/VERIFICATION.md vs w1-r1 pins (§3).
2. `git show 6697c680e:<artifact> | shasum -a 256` → `57e98444…` (= w1-r1 pin); `git show fccd5ef18:<artifact> | shasum -a 256` → `c7634e6d…`; `git log --oneline --all -- <artifact>` (two commits); `git diff 6697c680e fccd5ef18 -- <artifact>` (the scored delta); `git diff fccd5ef18 -- <artifact>` → empty.
3. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → empty; `git diff --stat 2c2700dcc..HEAD -- src/cps/transform.ml src/cps/transform_v3_helpers.ml` → empty (base-pin parity).
4. Corpus source read IN FULL (77 lines); pinned `LICENSE` read (head).
5. Compiler reads: `sed -n '2685,2720p' src/cps/transform.ml` (probe docs + no-USING enforcement), `sed -n '3560,3576p' src/cps/transform.ml` (registry :3571-3572), `sed -n '2095,2190p' src/cps/transform_v3_helpers.ml` (closure-honoring ±1 semantics; Finite-assumption/runtime-error doc; both lookups).
6. Parse gate: `_build/install/default/bin/cabol parse <artifact>` → exit 1, `104:36` diagnostic (§4).
7. Ledger reads (read-only greps): `grep CU-089 corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (cabol row: new sha, lane, exit 1, state, diagnostic, gate OK); `grep CC-0089 corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (category/license/pin/sha/expressible reason).
8. Mechanical checks: awk tab/column/length/non-ASCII sweep on the artifact; `sed -n '163,170p' | cat -A` on the procedure tail.
9. Authority reads: `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md` in full (CBL-01..CBL-30); LOCK `test/family/locked_fc01/family_vesting_claim.cabol` (:1-10, 44-56); `examples/family/contracts/FC03-multisig-threshold/cabol/ref.cabol` :55-72; `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol` :30-95 (WS idiom :39-40, probe CALL :70, split-REJECT :72-73/80-81/86-87, bare END-IF in branches); grammar spec grep + `sed -n '100,175p' "docs/CABOL - Formal Grammar Specification.md"` (`<if-statement>`, `<reject-statement>`, `<sentence>`, relational operators :171-175); campaign-wide `grep -rn -A1 "REJECT BECAUSE$"` over canonicals + corpus (split form attested in FC05, CU-022, CU-025/026/030/038/086/111/117/…).
10. Round-1 dossier read in full: `reviews/w1-r1/CU-089-validity-range-handling-cabol/REVIEW.md` + `SHA256SUMS` (corrections R-1/R-2/R-3, regression list, precedent).

## 7. What I did NOT check

- **No execution of the probe CALLs.** The pre-lock route rejects the locked LINKAGE at parse, so no compile/eval of `tx-valid-from`/`tx-valid-to` was possible; their semantics are established from the base-pin-parity compiler source and doc comments (checks 3, 5), not from a run. The controller's gate remains parse-level; semantic parity rides on the shipped registry and the FC01-parity record.
- No `dune build` / `make` (forbidden); the parse binary was used as-found and ran.
- The other four language cells of CU-089 (.abas/.clog/.karda/.pascard) — out of scope; verdicts are per artifact. The unit's cross-language posture spread (round-1 F-6) remains a controller CBL-29 reconciliation note.
- The compiler's wire-shape goldens for the 16 TxInfo positions — arity/order/LOCK-mirror verified statically, not by executing the wire-shape suite.
- Translator provenance/bias control: the translator's self-report is not in the repo; not requested, not reconstructed.
- Ledger integrity beyond the two rows cited (all ledger access read-only; campaign.lock.json / units.jsonl / review-log.jsonl / STATUS.md untouched).
- The prior round-2 REVIEW.md found in this dossier (earlier run wave): I did not audit its claims; nothing here is evidenced from it.

## 8. Findings summary

| # | Finding | Class | Blocking | Disposition |
|---|---|---|---|---|
| 1 | R-1 applied exactly, all six sub-items; false reject-all posture replaced by the CBL-28(a) probe gate reproducing .ak:50-54 decision-for-decision | 1 | (was) | verified, closed |
| 2 | R-2 applied exactly; LIMITATIONS cabol section rewritten to the true capability/divergence/net-relation record | 1/4 records | (was) | verified, closed |
| 3 | Round-1 §6 regression list intact byte-for-byte; fixed columns re-verified clean | — | — | verified |
| 4 | Reviewer token remains `queued` on a once-reviewed artifact | 5 | no | CBL-30(1)-correct now; controller stamps at ACCEPT gate |
| 5 | Lane token `w1-cc-0089-cabol` vs coverage `w1-cu-089-cabol`; date 2026-09-22 vs 2026-09-23 (round-1 F-3/F-4 carried) | 5 | no | controller wave-wide reconciliation (R-3), integration gate |
| 6 | VERIFICATION.md recorded diagnostic tail truncates mid-sentence ("Did you me…") | 4 observation | no | capture artifact; gate line byte-accurate and reproduced; no false data |
| 7 | Unit-wide cross-language posture spread (round-1 F-6) | observation | no | controller CBL-29 reconciliation, integration gate |

Class scores: 1 Fidelity **PASS** · 2 Surface legality **PASS** · 3 Idiomaticity **PASS** · 4 Honesty **PASS** · 5 License/provenance **PASS** (controller tokens) · 6 Parse evidence **PASS**.

**VERDICT: ACCEPT — a6_confirmed: true. Recommended coverage state: `accepted-pending-route`.**
