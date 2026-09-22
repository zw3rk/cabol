# Senior review — CU-041-cardano-foundation-template-vesting-aike (CABOL smoke)

**VERDICT: REVISE** (one blocking class-2 surface-legality finding, F-1; fidelity,
honesty, provenance, parse evidence all clean; exact corrections in §7)

- **a6_confirmed: false** — see §6. The form that triggered today's parse
  rejection (`USAGE DATA TAG 0`, artifact:34) *is* sanctioned by LOCK:10 and
  Phase 8 LD-C3, and the failure is reproduced and logged (rubric §5(b)
  satisfied). But the artifact's `SCRIPT-PURPOSE. SPENDING.` statement
  (artifact:17) coexists with the locked tagged LINKAGE (artifact:34-65), a
  combination the Phase 8 authority expressly forbids and the post-lock parser
  is required to diagnose. Not every surface form the artifact uses is
  therefore authority-sanctioned, and `accepted-pending-route` cannot be
  conferred as-is.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol` (90 lines)
- **Companions reviewed:** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (same directory)
- **Source of record:** corpus row CC-0041, `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `vesting/onchain/aiken/validators/vesting.ak`, sha256 `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` — **verified by my own `shasum -a 256` run** (§8 check 1); file read in full (139 lines).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; no author-lane self-report (L-4) requested or seen (bias control, plan §9 observed).
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit`).
- Reviewer is not the author (plan I-6/L-5). Writes confined to this dossier directory. No campaign ledger, `src/`, `test/`, `examples/`, migration-ledger, or corpus file was modified; corpus read and hashed only, never executed.

## 1. Authorities used (all read this session, hashes verified)

| Authority | Path | sha256 (my run) |
|---|---|---|
| Rubric | `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` | in SHA256SUMS |
| Style guide (CABOL) | `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md` | in SHA256SUMS |
| Style guide (full) | `lode/language-family/corpus-translation-2026-09-17/STYLE-GUIDE.md` | in SHA256SUMS |
| Locked exemplar (LOCK) | `test/family/locked_fc01/family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` — matches SOURCE.md's claim and `campaign.lock.json:locked_fixture_digests` |
| Phase 8 authority (AUTH) | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` — matches `campaign.lock.json:phase8_authority_digest` and cabol.md's `454ed2ab…f9bf4` |
| Plan | `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` (A1–A12, §9) | in SHA256SUMS |
| Harness | `lode/language-family/corpus-translation-2026-09-17/HARNESS.md` | in SHA256SUMS |

SOURCE.md's claim that `sections/cabol.md` is "verified byte-identical inside
`STYLE-GUIDE.md`" is **true**: a byte-substring check of the full cabol.md
content against STYLE-GUIDE.md returns True (§8 check 7).

## 2. Fidelity trace (source → artifact), class 1 — PASS

Policy-bearing elements of `vesting.ak` (line numbers from the pinned source):

| Source | Element | Artifact trace | Verdict |
|---|---|---|---|
| :13-20 | `VestingDatum { lock_until: Int (POSIX ms), owner: ByteArray, beneficiary: ByteArray }` | :62-65 `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` with `04 LOCK-UNTIL USAGE POSIX-TIME.` / `04 OWNER-PKH PIC X(28) USAGE PAYMENT-KEY-HASH.` / `04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.` — **field order preserved** (position is the encoding, CBL-09) | ✓ |
| :22-28 | `spend(datum_opt, _redeemer, _input, tx)` boundary | :34-59 full ScriptContext projection: `01 SCRIPT-CONTEXT … TAG 0` [TX-INFO (16 positions: 7 FILLERs + TIME-RANGE + SIGNATORY + 7 FILLERs), `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO … TAG 1` [`03 SPENDING-REF … TAG 0` (TX-ID `PIC X(32) … BYTE-STRING`, TX-INDEX `USAGE INTEGER`), datum]]. Unused params declared positionally, never referenced — same as LOCK:31-38, disclosed at LIMITATIONS.md:66-67 | ✓ |
| :29 | `expect Some(datum) = datum_opt` | :76 `IF VESTING-DATUM IS NOT OMITTED` / :87-89 `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` (LOCK:47,53-55 pattern) | ✓ |
| :33 | `key_signed(tx.extra_signatories, datum.owner)` (owner clawback disjunct, first) | :77-79 `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS OWNER-PKH OF VESTING-DATUM` → `ACCEPT`. CONTAINS-as-condition is grammar §6 (`<identifier> [<qualified-reference>] CONTAINS <operand>`, grammar spec :164-165) with canonical precedent FC03 `ref.cabol:54` (`IF TX-SIGNATORY CONTAINS SIGNATORY(WS-IDX)`); needed because `<validate-statement>` is statement-only (grammar spec :119, :149-150) and cannot be an IF condition. Disclosed and reasoned at LIMITATIONS.md:25-38 | ✓ |
| :34-37 | `and { key_signed(…beneficiary), valid_after(tx.validity_range, datum.lock_until) }` | :80-85 ELSE branch: `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` + `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER LOCK-UNTIL OF VESTING-DATUM` → `ACCEPT` (LOCK:48-51 verbatim shape; CBL-17/CBL-18; Phase 8 defines IS AT OR AFTER as "the validity interval to start at or after the deadline") | ✓ |
| :41-43 | `else(_) { fail }` (non-spending purposes) | Structural: `SPENDING-INFO USAGE DATA TAG 1` (:56) + `purpose: spending` banner (:8). Phase 8 LD-C3: "TAG 1 on SPENDING-INFO is the one purpose declaration"; "Any constructor, arity, field, or leaf mismatch rejects the validator atomically." Traceable, but not spelled out in LIMITATIONS.md → recommended documentation entry F-2 (non-blocking) | ✓ (F-2) |
| :46-139 | `TestCase`, mock harness, five `test` blocks | Not translated; documented at LIMITATIONS.md:5-23 with a per-scenario trace. I verified the five scenarios against artifact control flow: owner-alone→ACCEPT (:77-79); beneficiary+time→ACCEPT (:80-85); beneficiary, time<lock_until→time VALIDATE rejects; neither signed→beneficiary VALIDATE rejects. Test-only literals `1672843961000`/`1672843961001` are harness data, not policy. CBL-24/A7 sanction the omission | ✓ |

No amounts, mint logic, or state transitions exist in the source; nothing else
to trace. **No silent simplification found; no purpose swap** (spending stays
spending: banner :8, statement :17, TAG 1 :56). Branch order and short-circuit
structure of the `or{…and{…}}` mirror the nested IF exactly.

Residual uncertainty (disclosed, F-5): the `cocktail`/`mocktail` helpers come
from `sidan-lab/vodka 0.1.23` (`aiken.toml`/`aiken.lock` in
`vesting/onchain/aiken/`), which is **not vendored in the corpus snapshot**, so
I could not read `valid_after`'s exact comparison. The `≥` reading is the
authority-sanctioned mapping (CBL-18 + LOCK:50-51 + Phase 8 effective-lower-bound
rule: closed t → t, open t → t+1ms) and LIMITATIONS.md:60-62 explicitly discloses
"AT OR AFTER = ≥". Same for `key_signed` (membership semantics per Phase 8:
"VALIDATE SIGNATURE tests whether the full … key hash is in that signatory
list"; OCCURS DYNAMIC "checks every present element").

## 3. Surface legality, class 2 — FAIL (F-1, blocking)

Form-by-form inventory (all verified against LOCK / AUTH / style guide / grammar
this session): col-7 `*` comments and `*>` tails (LOCK:9,12; CBL-23);
`IDENTIFICATION/CONTRACT-ID./AUTHOR./DATE-WRITTEN.` (FC01:1-4; CBL-03);
`ENVIRONMENT DIVISION./CONFIGURATION SECTION./COMPILER-TARGET. CARDANO-UPLC-V3.`
(LOCK:3-5; CBL-05); levels 01-04 (Phase 8: "levels 02 through 49");
`USAGE DATA TAG n` (LOCK:10-11,34-35,40; LD-C3); `FILLER USAGE DATA. *>`
(LOCK:12-18,23-29; LD-C3); `USAGE POSIX-TIME-RANGE` (LOCK:19);
`PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (LOCK:20-22; FAM-2; LD-C3);
`PIC X(32) USAGE BYTE-STRING` / `USAGE INTEGER` (LOCK:36-37);
`USAGE DATA TAG 0 OPTIONAL` (LOCK:40; LD-C3); `USAGE POSIX-TIME` (LOCK:43);
`PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45; CBL-06); named paragraph
`CLAIM.` (LOCK:46; CBL-20); `IF … IS NOT OMITTED` (LOCK:47); nested
IF/ELSE/END-IF (grammar §5 `<if-statement>` nests statements; FC03 nests IF in
PERFORM); qualified `OF … OF …` references (LOCK:48-51; CBL-12); `CONTAINS`
condition (grammar §6:164-165; FC03:54); `VALIDATE SIGNATURE OF … USING …`
(LOCK:48-49; CBL-17); `VALIDATE TIME-RANGE … IS AT OR AFTER …` (LOCK:50-51;
CBL-18; Phase 8); bare `ACCEPT` in-branch (LOCK:52); `REJECT BECAUSE "…"`
(LOCK:54; CBL-07; grammar §5); `END CONTRACT <id>.` (LOCK:56; CBL-01, id
matches CONTRACT-ID). No FIELD-INDEX/positional mixing; no OCCURS+OPTIONAL on
one entry; no subscript use; no unbounded deadline substitution (LOCK-UNTIL is
`USAGE POSIX-TIME`, not fixed-width) — all three Phase 8 parser-migration
diagnostic triggers avoided. No invented syntax, no host-language paths in
code, no embedded UPLC, no pseudo-imports (A7 ✓). Aiken identifiers appear
only inside provenance comments, as FC01/FC04 banners do.

**The one unsanctioned surface element — F-1:** artifact:17
`SCRIPT-PURPOSE. SPENDING.` coexists with the locked tagged LINKAGE
description (artifact:34-65). Phase 8 LD-C3 states unconditionally:
**"`TAG 1` on `SPENDING-INFO` is the one purpose declaration. … `SCRIPT-PURPOSE`
cannot accompany this linkage description."** The Phase 8 definition-of-done,
"CABOL parser migration" row, requires the post-lock route to give
**"Conflicting `SCRIPT-PURPOSE` declarations on the locked tagged linkage …
located diagnostics."** The locked fixture itself (normative acceptance
fixture, "public spellings … locked") carries no SCRIPT-PURPOSE (LOCK:1-5).
As written, the artifact is a program the *target* locked route must reject —
which is outside the `accepted-pending-route` bargain (that state covers
artifacts rejected *only* because today's route predates the lock).

Conflict of authorities (recorded for the controller, §7 item 4): style guide
CBL-04 says "State `SCRIPT-PURPOSE. SPENDING.` … DON'T … drop SCRIPT-PURPOSE
because LOCK omits it — LOCK is byte-frozen, not a header exemplar" (citing
FC00:3, FC04:6 — both verified present, both pre-lock files that parse at
exit 0 today). CBL-04's rationale does not engage LD-C3's companionship ban:
LOCK omits SCRIPT-PURPOSE *because* TAG 1 is the one purpose declaration on
the locked surface. The style guide distills Phase 8 and defers to it for the
locked surface (CBL-09: "the typed … forms are what FAM-2/LD-C3 lock";
baseline note: "LOCK and the parse-verified FC set are the authorities"), and
plan A3 names "the Phase 8 authority" as a surface source. Where the
distillation contradicts its pinned source on a locked-surface rule, the
source governs. Note that plan A9 ("purpose is stated in the header") remains
satisfiable without the statement: the A1 banner field `* purpose: spending`
(artifact:8) states purpose in the header.

**Removing artifact:17 is not "weakening the artifact to satisfy a pre-lock
route"** (rubric §5, HARNESS.md): today's route *accepts* SCRIPT-PURPOSE —
I ran `direnv exec . dune exec cabol -- parse
examples/family/contracts/FC01-vesting/cabol/ref.cabol` → **exit 0**, and
FC01:5 contains `SCRIPT-PURPOSE. SPENDING.` (§8 check 6). The removal targets
only the post-lock prohibition.

## 4. Idiomaticity, class 3 — PASS

- LINKAGE block is a **verbatim mirror of LOCK:9-43** except the datum fields
  and two comment lines: a difflib diff of artifact:33-65 vs LOCK:9-43 shows
  only (a) dropped blank separator lines, (b) the datum comment updated to the
  CC-0041 shape, (c) `BENEFICIARY/DEADLINE` replaced by
  `LOCK-UNTIL/OWNER-PKH/BENEFICIARY` in source order (§8 check 9).
- PROCEDURE shape, REJECT literal (`"SPENDING DATUM IS REQUIRED"` = LOCK:54),
  bare `ACCEPT`, period placement (single `.` at END-IF/END CONTRACT), and
  line-wrap style all follow LOCK; numbered policy-step comment banner
  (:69-74) follows the FC04:49-70 pattern CBL-23 cites.
- `CONTRACT-ID. CU-041-VESTING.` follows CBL-20's unit-id derivation rule.
- Mixed idiom (CONTAINS for the owner disjunct, VALIDATE for the beneficiary
  branch) is forced by the statement-only VALIDATE and disclosed at
  LIMITATIONS.md:25-38 with grammar and FC03 citations — a fidelity-preserving
  choice, not a style defect. No CBL-nn citations needed against the artifact
  beyond F-1.
- IF-condition wrap across :77-78 sits in Area B (continuation at col ≥12,
  verified mechanically); FC03:52-53 wraps a PERFORM the same way. Disclosed
  at LIMITATIONS.md:68-71.

## 5. Honesty, class 4 — PASS (one minor observation, F-3)

Every companion claim I could check against reality checked out:

- Source sha256, row/pin claims: `manifest/contract-source-map.jsonl` line 41
  = CC-0041/GH-0018/path-hint `vesting/onchain/aiken` ✓; `pins.lock.json`
  GH-0018 → `commit_sha cbc86fc5d5a2…`, `snapshot_path
  repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2` ✓ (SOURCE.md:21-27).
- Locked-exemplar sha `e04afa5e…` "per campaign.lock.json" ✓ (my shasum = lock file).
- Phase 8 actions cited (LD-C1..C5, LD-C7, FAM-1/FAM-2) all present in the HTML ✓ (ID extraction, §8 check 15).
- LIMITATIONS citations: grammar §5 `<validate-statement>` (spec :119,:149-150) ✓; grammar §6 CONTAINS (spec :164-165) ✓; FC03 `ref.cabol:54` ✓; `CABOL_DATA_TYPES.md:15` = `05 OWNER-PKH PIC X(56).` — the *naming* source, with the X(56) hex convention correctly called superseded per CBL-22 ✓; LOCK:43/:47-55/:31-38/:54 refs ✓; artifact line refs 77-79/80-85 ✓; "five test blocks, lines 46-139" ✓.
- Disclosed layout deviations are real: my mechanical scan found **exactly one** line >72 cols — line 6 (`source-sha256`, 87 chars), as LIMITATIONS.md:72-74 discloses; no tabs; every comment `*` at col 7; every code line starts col ≥8 (§8 check 8).
- **VERIFICATION.md parse data is real**: my independent re-run reproduced exit 1 and the diagnostic **byte-for-byte**, including the doubled `file:34:36:` prefix quirk, the caret line, `Error: Unknown keyword '0'`, and `Did you mean 'IF'?` (§8 check 5, transcript in §9).
- F-3 (minor): "header lint: OK" (VERIFICATION.md:9) is not tied to any tool
  in the repo — a repo-wide search found no header-lint script; plan:375 lists
  "header linter" as a *future* T-13 controller gate. The claim's content is
  nonetheless true (all A1 fields present and correct per my independent
  verification), so this is imprecise tooling attribution, **not fabricated
  data** — no REJECT trigger. Future runs should name the command or mark the
  check "manual".

## 6. License/provenance (class 5 — PASS, observation F-4) and parse evidence (class 6 — PASS); A6 determination

**Class 5:** A1 banner (artifact:1-12) carries unit-id, corpus-row, source-repo,
source-commit, source-path, source-sha256, license, base-commit, date, lane,
reviewer (`queued` — placeholder pending this review; controller fills per
A11/A12). SOURCE.md carries the same set plus local-resolution evidence. All
values verified against the corpus manifests and my own hashes. License **MIT**
verified from the snapshot's `LICENSE` ("MIT License / Copyright (c) 2025
Cardano Foundation") and units.jsonl:36 (`"license": "MIT"`); not GPL/AGPL, so
A8's user-decision gate does not fire. F-4 (observation): the sub-project
`vesting/onchain/aiken/aiken.toml` declares `license = "Apache-2.0"` and
`name = "meshjs/vesting"` (meshjs lineage). The artifact matches the campaign
row of record (MIT); both licenses are permissive. Controller should note the
dual-license nuance in license hygiene; no artifact change required.

**Class 6:** VERIFICATION.md records date, baseline pin `2c2700dcc…` (=
campaign.lock.json), canonical command (matches HARNESS.md route table),
executed binary (`_build/install/default/bin/cabol` — exists; symlink to
`_build/default/src/cabol.exe`, dated Sep 14, i.e. the baseline build; I did
not build), parse exit 1, mechanical state `parse-rejected-route-prelock`, and
the full diagnostic. I reproduced the run and the exit code myself (§8 check
5). The rejection stems from the locked `USAGE DATA TAG 0` line — identical
text and column (36) to LOCK:10's recorded rejection (`HARNESS.md`, cabol.md
baseline note) — i.e. from a **sanctioned** form, reproduced and logged per
A5/A6. Class 6 passes.

**A6 determination (explicit):** every *locked-surface form* the artifact uses
(TAG/USAGE/OPTIONAL/OCCURS DYNAMIC/IS NOT OMITTED/qualified VALIDATE forms —
inventory §3) is sanctioned by the locked fixture and Phase 8. However, the
artifact additionally contains the `SCRIPT-PURPOSE` statement on the locked
tagged linkage, which Phase 8 LD-C3 expressly forbids and the post-lock parser
must diagnose (§3, F-1). I therefore **cannot confirm A6** as "every form the
artifact uses is sanctioned by the locked fixture and Phase 8 authority":
**a6_confirmed = false**. With F-1 corrected (one-line deletion), every
remaining form is sanctioned, the parse rejection is purely route-prelock
evidence, and the artifact would merit **ACCEPT as accepted-pending-route** —
fidelity, honesty, provenance, and parse evidence are already clean.

## 7. Findings and exact corrections

- **F-1 (class 2, BLOCKING — the REVISE driver).** `SCRIPT-PURPOSE. SPENDING.`
  (artifact:17) may not accompany the locked tagged LINKAGE description.
  Authority: PHASE8-DESIGN-ACTIONS.html LD-C3 ("`TAG 1` on `SPENDING-INFO` is
  the one purpose declaration. … `SCRIPT-PURPOSE` cannot accompany this
  linkage description.") and its definition-of-done "CABOL parser migration"
  row ("Conflicting `SCRIPT-PURPOSE` declarations on the locked tagged linkage
  … receive located diagnostics"); LOCK:1-5 (fixture has no SCRIPT-PURPOSE).
  **Correction (revise lane):** delete artifact line 17
  (`       SCRIPT-PURPOSE. SPENDING.`) in full; change nothing else — no
  renumbering, no reflow. Plan A9 remains satisfied because purpose is still
  stated in the header via the banner field `* purpose: spending` (artifact:8)
  and declared structurally by `TAG 1` on `SPENDING-INFO` (artifact:56). This
  is compliance with the post-lock authority, **not** a weakening toward the
  pre-lock route (which parses SCRIPT-PURPOSE at exit 0 — §8 check 6).
- **F-2 (class 1, recommended documentation).** Add a LIMITATIONS.md entry
  making the `else(_) { fail }` mapping explicit: vesting.ak:41-43 ↔
  locked-boundary rejection of any non-Spending ScriptInfo via
  `SPENDING-INFO USAGE DATA TAG 1` (artifact:56; Phase 8 LD-C3 atomic-reject
  semantics). The behavior is traceable today (banner :8 + TAG 1 + A9), so
  this is completeness, not a fidelity break.
- **F-3 (class 4, minor — no verdict impact).** VERIFICATION.md:9
  "header lint: OK" names no runnable repo tool (none exists at baseline;
  plan:375 defers it to T-13). Re-record it as a manual A1-field check (its
  content is true per my independent verification) and, after the F-1 edit,
  re-run the canonical parse command and record the **new** diagnostic — note
  the deletion shifts the failing line from 34 to **33** (`33:36` expected,
  same `Unknown keyword '0'`).
- **F-4 (class 5, observation for the controller).** `aiken.toml:5` in the
  source snapshot declares `license = "Apache-2.0"` / `name = "meshjs/vesting"`
  while the repo LICENSE and campaign row CC-0041 record MIT. Artifact/SOURCE.md
  correctly follow the row of record; both licenses permissive (A8 gate not
  triggered). Record the meshjs/Apache-2.0 lineage in license hygiene.
- **F-5 (class 1, disclosed residual).** `sidan-lab/vodka 0.1.23` (provider of
  `key_signed`/`valid_after`) is not vendored in the snapshot; their exact
  implementations were not read. The mapping rests on the authority chain
  (CBL-17/CBL-18, LOCK:48-51, Phase 8 effective-lower-bound rule) and is
  disclosed with the "≥" reading at LIMITATIONS.md:60-62. Re-verify at the
  wave's integration gate when the locked route implements the predicate.
- **Controller adjudication (not a lane correction).** CBL-04's
  "DON'T … drop SCRIPT-PURPOSE because LOCK omits it" conflicts with Phase 8
  LD-C3 for locked-tagged-linkage artifacts; the style guide (T-06 owner)
  needs a locked-surface carve-out, or retaining SCRIPT-PURPOSE requires a
  recorded user decision overriding the 2026-09-14 lock. The reviewer cannot
  sanction the combination; the lane followed CBL-04 in good faith and this
  finding is not an honesty issue. Also update artifact:12 `* reviewer:` and
  the ledgers per A11/A12 after the revise round.

## 8. Checks I ran (this session, in order)

1. `shasum -a 256 <corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak` → `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` = expected digest. Then read the file in full (139 lines).
2. Read artifact (90 lines) + SOURCE.md + LIMITATIONS.md + VERIFICATION.md in full.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` → `e04afa5e…e3c`; read LOCK in full.
4. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…9bf4`; extracted its text (98,184 bytes HTML), confirmed FAM-1/2 + LD-C1..C5/C7 present, read the language-contract, lock-scope, LD-C3, and definition-of-done sections.
5. **Parse re-run (the ask's named check):** `direnv exec . dune exec cabol -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol` from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**; stderr diagnostic `…cabol:34:36: … Syntax error / Error: Unknown keyword '0' / Did you mean 'IF'?` — byte-for-byte identical to VERIFICATION.md's recorded diagnostic (§9). No build was performed; `_build/default/src/cabol.exe` pre-existed (Sep 14).
6. `direnv exec . dune exec cabol -- parse examples/family/contracts/FC01-vesting/cabol/ref.cabol` → **exit 0** (pre-lock route accepts `SCRIPT-PURPOSE.`; FC01:5 has it) — supports F-1's "not a route-weakening" reasoning.
7. Python byte-substring check: `sections/cabol.md` content is contained in `STYLE-GUIDE.md` → True (SOURCE.md's byte-identity claim).
8. Python fixed-column scan of the artifact: 90 lines; no tabs; all `*` comments at col 7; all code lines start col ≥8; exactly one line >72 cols — line 6 (87 chars, the disclosed `source-sha256` comment); line 34 char at col 36 inspected (inside `USAGE`, matching the 34:36 diagnostic; same as LOCK's 10:36).
9. `difflib` diff artifact:33-65 vs LOCK:9-43 → differences confined to blank lines, the datum comment, and the three datum fields (source-ordered).
10. Corpus manifests (read-only): `sed -n 41p manifest/contract-source-map.jsonl` → CC-0041/GH-0018 row; `pins.lock.json` GH-0018 → commit + snapshot_path; snapshot `LICENSE` → MIT (Cardano Foundation 2025); `aiken.toml`/`aiken.lock` → compiler v1.1.22, plutus v3, deps aiken-lang/stdlib v3.1.0 + sidan-lab/vodka 0.1.23, package license Apache-2.0.
11. `units.jsonl` CU-041 row (read-only) → contract_id CC-0041, license MIT, source repo/commit/path, source_sha256 `88fa…`, row_number 41, wave W0-candidate.
12. `campaign.lock.json` (read-only) → base commit, fixture/phase8 digests, route-baseline cabol exit 1, protected files.
13. Grammar spec `docs/CABOL - Formal Grammar Specification.md` :110-185 → §5 statement inventory (`<validate-statement>` forms; no VALIDATE-as-condition), §6 `<condition>` (CONTAINS with qualified reference; `<operand>`), `<if-statement>` nesting, `<reject-statement>`.
14. `docs/CABOL_DATA_TYPES.md` :10-20, :148-158 → line 15 = `05 OWNER-PKH PIC X(56).` (naming source; hex-width convention superseded per CBL-22).
15. Phase 8 text greps: all occurrences of `SCRIPT-PURPOSE` (3 hits: LD-C3 ban; migration-census note; parser-migration DoD row); locked-form vocabulary (TAG/OPTIONAL/OCCURS DYNAMIC/IS AT OR AFTER/etc.); FC00:1-10, FC01:1-6, FC04:1-12 headers; FC03:45-70 (CONTAINS precedent :54, PERFORM wrap :52-53, REJECT literal :65).
16. Repo-wide grep for a header-lint tool (`scripts/`, campaign dirs, `*.sh|*.py|Makefile|*.md`) → none found; only plan:375 (future T-13) and VERIFICATION.md itself.
17. `ls -la _build/install/default/bin/cabol` → symlink to `_build/default/src/cabol.exe` (exists, executable, Sep 14 08:54).
18. Read-only grep of `locked-surface-migration-2026-09-14/migration-ledger.json` for SCRIPT-PURPOSE (context for F-1: 1,455 mentions, overwhelmingly `required_features` of pre-lock sources being migrated; the ledger was not modified).
19. Hashed every reviewed file into this dossier's `SHA256SUMS`.

## 9. Reproduced parse transcript (my run, 2026-09-22)

Command (from `/Users/angerman/Projects/zw3rk/cabol`):

```
direnv exec . dune exec cabol -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol
```

Exit code: **1**. Stderr (after the direnv/dev-shell banner; stdout empty):

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:34:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:34:36: Syntax error

  34 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?


  34 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
```

This matches VERIFICATION.md's "Route diagnostic" verbatim. The rejected line
is the locked tagged-LINKAGE form sanctioned by LOCK:10 and Phase 8 LD-C3 —
expected pre-lock evidence per A5/A6, not an artifact defect.

## 10. What I did NOT check

- No `dune build`/`make` (prohibited); parses used the pre-existing Sep-14 baseline binary. No compile-to-UPLC or execution of the artifact (impossible at baseline: the route rejects the locked surface) and no execution of corpus code (prohibited; corpus read/hashed only).
- `sidan-lab/vodka 0.1.23` sources (`key_signed`, `valid_after`, mocktail harness) — not vendored in the snapshot; semantics taken from the authority chain only (F-5).
- Upstream GitHub state at the pin — no network fetch; the local snapshot digest is the evidence.
- Campaign ledgers beyond the read-only lookups needed to audit companion claims (`campaign.lock.json`, `units.jsonl` CU-041 row); `coverage.jsonl`, `review-log.jsonl`, `catalogue-map.jsonl`, `STATUS.md` not audited (controller-owned; not needed for per-artifact scoring) and not modified.
- The lane's L-4 self-report — not in the repo; not requested or reconstructed (bias control).
- Whether a future T-13 header linter will accept the >72-char line 6 comment — tool does not exist yet; the deviation is disclosed at LIMITATIONS.md:72-74 and is comment-area only (LD-C1 puts Area B at 12-72; cols 73+ are the traditional identification area).
- The other four language fixtures of locked FC01 (pascard/abas/karda/clog) — out of scope for a CABOL artifact review.

## 11. Verdict

**REVISE** — one blocking class-2 finding (F-1: remove artifact:17
`SCRIPT-PURPOSE. SPENDING.`, authority Phase 8 LD-C3) plus F-2/F-3
documentation corrections for the revise lane; F-4/F-5 and the CBL-04↔LD-C3
adjudication are controller items. All other classes pass with evidence;
after F-1 the artifact is a faithful, idiomatic, honestly documented locked-surface
translation that should be ACCEPTed as `accepted-pending-route` (a6_confirmed
would then hold: the sole remaining parse rejection is the sanctioned TAG form,
reproduced and logged).
