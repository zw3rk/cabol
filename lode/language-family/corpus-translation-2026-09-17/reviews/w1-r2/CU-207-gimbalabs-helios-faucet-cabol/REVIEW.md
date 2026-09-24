# REVIEW (W1 round 2, FINAL) — CU-207-gimbalabs-helios-faucet x cabol

**VERDICT: ACCEPT** — disposition `accepted-pending-route`, **a6_confirmed: true**.
Both round-1 blocking corrections (F-1, F-2) are applied exactly as prescribed and
nothing else changed; all six rubric classes pass. No blocking findings; the final
round has no exact correction left to demand.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol`
- Artifact sha256: `50c820dbbe2e270ca06b6b680ba0c37243c5d051531f17af5ffe9cefab1d0e8d` — verified this session with `shasum -a 256`; matches the ask's pin and the coverage.jsonl row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:142`, read read-only).
- Round-1 pinned bytes: recovered via `git show 9b33b9e12:<artifact> | shasum -a 256` → `828daf7083108c3ef5a9214023249fba8206a0f7a555737fd90545e870454027` — byte-identical to the round-1 dossier's pin (its REVIEW.md line 6 and SHA256SUMS line 1, both re-verified unchanged this session).
- Corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl`, sha256 `aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03` — verified this session, matches the pin. Read in full (61 lines); never executed.
- Corpus row: CC-0207, Gimbalabs Helios faucet, category "Faucet / controlled distribution", license MIT — confirmed against the units.jsonl CC-0207 row (read read-only this session).
- Campaign: corpus-idiomatic W1 RE-REVIEW round 2 (T-21/L-5, final revise round after controller-applied revise-round-1 corrections), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git cat-file -t` → `commit`, 2026-09-18 "review(stage0): accept finite R4 exit correction"); worktree HEAD `fccd5ef18` (the revise-round-1 commit).
- Round-1 dossier: `reviews/w1-r1/CU-207-gimbalabs-helios-faucet-cabol/REVIEW.md` (sha `40f5ad7de1b16b94a03f4afd3cd3179cf8efd0eac6d62de62f5ca914b009cbba`) — verdict REVISE, findings F-1 (class 2) and F-2 (class 5).

## Reviewer identity

Model GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, Z.AI
individual coding plan, the session model), fresh context, interim review
provider per the user's 2026-09-23 directive while the qwen3.8-max quota is
exhausted (resets 2026-10-04). Review date 2026-09-22 (campaign identity per
the ask; this session ran host-local). Reviewer is not the author — the
artifact was authored by the W1 cabol lane and revised under controller
direction. No translator self-report was requested, read, or reconstructed;
SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims, audited
against reality, credited as nothing (bias control, plan §9). Same-family
review is the corpus plan §7's original design (AGENTS.md, 2026-09-23 note).

**Dossier provenance disclosure:** a REVIEW.md/SHA256SUMS pair already existed
at this path when this session began (both timestamped before my writes), from
an earlier interrupted instance of this round-2 run, naming reviewer
`qwen3.8-max`. Per the interim-provider law ("dossiers from this window name
GLM-5.3-Flash, not Qwen — never misstate reviewer provenance") I replaced them
with this dossier, written entirely from my own first-hand evidence below. The
displaced files' sha256 values, preserved here for the audit trail:
REVIEW.md `b777b5c5cd6bb158775364b0bd3815603e4bc8cac3acd4a00798e10401d4b902`,
SHA256SUMS `ec1ab61fa01e59fa52e50731b3e31b311d5b565bdd58184d7f5799f463ac1921`.
Every hash they recorded that I re-checked matched my own independent
computations; I cite none of their prose claims as evidence.

## Round-1 correction audit (blocking gate for this round)

Round-1 pinned bytes recovered from git at the round-1 review commit and
diffed against the revised artifact:

- `git show 9b33b9e12:examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol | shasum -a 256` → `828daf70…4027` = the round-1 pin.
- `diff -u` round-1 vs revised → **exactly four changed lines, both corrections, nothing else**:

| Round-1 finding | Correction prescribed | Applied |
|---|---|---|
| F-2 (class 5) | l.11 `* lane: w1-cc-0207-cabol` → `w1-cu-207-cabol`; l.15 `AUTHOR. "W1-CC-0207-CABOL".` → `"W1-CU-207-CABOL".` | YES — artifact l.11, l.15 (diff hunk 1); l.11 now matches coverage.jsonl:142 `"lane": "w1-cu-207-cabol"` exactly (CBL-30(2) ledger-match satisfied) |
| F-1 (class 2) | insert `ACCEPT` as the `WHEN CONSTR 0` arm's statement after comment l.144, before `WHEN OTHER`, at 21 leading spaces matching the sibling `REJECT`; delete the dead `               ACCEPT` between `END-EVALUATE` and `ELSE` | YES — artifact l.145 `ACCEPT` (awk-measured: 21 leading spaces; sibling l.147 `REJECT` also 21); dead post-`END-EVALUATE` ACCEPT deleted (diff hunk 2); in-arm CBL-26 comment lines 135–144 preserved unchanged as instructed |

### F-1 fix efficacy demonstrated mechanically (this session)

- Parser law re-read first-hand: `when_constr_arm` requires
  `stmts = nonempty_list(statement)` (`src/parser/parser.mly:1638-1643`);
  `ACCEPT` is a lexer token (`src/parser/lexer.mll:384`).
- Probe R2-pos — FC05 `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol` lines 1–67 + the artifact's exact arm text (artifact l.133–148, `EVALUATE MATCHING REDEEMER` through the period-less `END-EVALUATE`) + FC05 lines 89–91, spliced into a /tmp file: `_build/install/default/bin/cabol parse /tmp/probeR2-pos.cabol` → **exit 0**, `Successfully parsed`. The corrected shape (two-bind CONSTR-0 arm, col-7 in-arm comments, `ACCEPT`, `WHEN OTHER REJECT`, `END-EVALUATE` inside IF/ELSE) is mechanically legal on the shipped parser.
- Probe R2-neg — identical splice with the `ACCEPT` line deleted (the exact round-1 empty-arm shape): → **exit 1**, `Syntax error` at the `WHEN OTHER` token. The round-1 defect was real and the inserted `ACCEPT` is precisely what resolves it.
- Probes were written under /tmp only; no repo, artifact, or corpus file was created or modified by them.

## The six rubric classes (re-scored on the revised artifact)

### 1. Fidelity — PASS

The diff audit proves no policy-bearing content changed except the arm's
explicit `ACCEPT`. Independent trace of the source (faucet.hl read in full
this session) against the artifact and LIMITATIONS.md cabol section:

| Source (faucet.hl) | Disposition | Evidence (this session) |
|---|---|---|
| `spending faucet` (l.1) | purpose preserved, never swapped | artifact l.8 `* purpose: spending`; LINKAGE l.116 `SPENDING-INFO USAGE DATA TAG 1`; no `SCRIPT-PURPOSE.` per CBL-04's locked-tagged-LINKAGE exception |
| `struct Datum { withdrawalAmount: Int; faucetTokenName: ByteArray }` (l.3–6) | declared | artifact l.121–124 `FAUCET-DATUM USAGE DATA TAG 0 OPTIONAL` with `WITHDRAWAL-AMOUNT USAGE INTEGER` / `FAUCET-TOKEN-NAME USAGE DATA`; banner l.26–30 |
| enum Redeemer single variant `Withdraw { senderPkh: PubKeyHash; accessTokenName: ByteArray }` (l.8–13) | dispatch kept, tag correct | artifact l.133–134 `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 (WS-SENDER-PKH, WS-ACCESS-TOKEN-NAME)`; binds declared l.91–92; banner l.32–35 |
| SPV5 gates: `outputs_locked_by(vHash)` `.length == 1` (l.21, 38), `outputs_sent_to(senderPkh)` `.length >= 1` (l.37, 39), else SPV5 (l.55–57) | gaps, recorded | LIMITATIONS l.24–25 (output-address introspection, current-validator-hash binding — no spelling on the surface, CBL-25/CU-005 class); banner l.37–39, 60–62 |
| `ctx.get_current_input().value` (l.22) | gap, recorded | LIMITATIONS l.26 |
| asset-class construction `MintingPolicyHash::new` / `AssetClass::new` (l.26–36) | gaps, recorded per consuming leg | LIMITATIONS l.27–29 |
| SPV1 `faucetAssetValIn - faucetAssetValOut == withdrawalAmount` (l.40–41, 44) | gap, recorded | LIMITATIONS l.27; banner l.40–41 accurate |
| SPV2 `txOutputsPkh.head == withdrawalAmount` (l.42, 45) | gap, recorded | LIMITATIONS l.28; banner l.41–43 faithful to `.head` |
| SPV3 `accessTokenPkhOut == 1` (l.43, 46) | gap, recorded, literal 1 preserved | LIMITATIONS l.29; banner l.43–44 |
| SPV4 `Inline` + `Datum::from_data` + `datumOut == datumIn` (l.47–53) | gap, recorded | output inline-datum read + whole-record equality — CBL-25 last bullet; LIMITATIONS l.30 |
| `&&` chain of SPV1–4 (l.44–47) | subsumed | each conjunct individually recorded; no residual obligation |
| SPV6 `else => false.trace("SPV6: ")` (l.59) | kept | artifact l.146–147 `WHEN OTHER / REJECT BECAUSE "WRONG REDEEMER"`; banner l.45 |
| `#` placeholder constants (l.15–16) | disclosed placeholders, no fabricated value | artifact l.84–85 `PIC X(28) VALUE SPACES`; banner l.47–52; CBL-30(3) alternative |
| `.trace("SPVn")` labels | documented, not policy | banner l.37–45 preserves every label; LIMITATIONS l.33 |
| no signature, no time fence in source (l.18–60 — verified by my full read) | correctly nothing restated | banner l.65–66; no VALIDATE SIGNATURE/TIME-RANGE in the artifact |
| net acceptance (CBL-28) | present, directionally correct, now exactly implemented | LIMITATIONS l.31 "strictly weaker … plus any spend whose datum decodes and whose redeemer is Withdraw"; banner l.67–71; with l.145's `ACCEPT` the code does exactly this — datum guard (l.132) + redeemer-shape dispatch (l.134) accept, everything else rejects |

No silent simplification: every dropped leg has a LIMITATIONS entry naming it
as I read it in the source. The `ACCEPT` insertion is fidelity-positive — it
makes the executable text match the already-recorded net-acceptance claim.

### 2. Surface legality — PASS (round-1 F-1 resolved)

Per-form sanction, judged by authority (not route behavior, per the ask):

| Form (revised artifact lines) | Sanction |
|---|---|
| column-7 A1 banner (l.1–12); `CONTRACT-ID.`/`AUTHOR.`/`DATE-WRITTEN.` (l.13–16) | CBL-02/CBL-03; lane token now ledger-matching (class 5) |
| no `SCRIPT-PURPOSE.`; purpose in banner (l.8) | CBL-04 locked-tagged-LINKAGE exception |
| `ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` / `COMPILER-TARGET. CARDANO-UPLC-V3.` (l.73–75) | CBL-05 |
| WS groups, `PIC X(28) VALUE SPACES` placeholders, `USAGE DATA` leaves (l.79–92) | CBL-30(3); CU-005/CU-084 precedents (round-1-verified; bytes unchanged since round 1 per the diff) |
| tagged LINKAGE skeleton `TAG 0`/`TAG 1`/`OPTIONAL`/FILLER+`*>` (l.94–124) | CBL-09; line-for-line LOCK:10–43 (bytes unchanged; round-1 verified against LOCK) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named paragraph (l.126–127) | CBL-06; LOCK:45–46 |
| `IF FAUCET-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` (l.132, 149–151) | CBL-13; LOCK:47–55 (reason literal verbatim LOCK:54) |
| `EVALUATE MATCHING … WHEN CONSTR 0 (binds) / ACCEPT / WHEN OTHER / REJECT BECAUSE / END-EVALUATE` (l.133–148) | CBL-14/CBL-15; FC05:68–88; in-branch `ACCEPT` sanctioned by LOCK:52; in-arm `ACCEPT` parse-proven this session (Probe R2-pos exit 0; negative control exit 1) — **F-1 resolved** |
| distinct REJECT literals; no C-family operators; no host paths; no COPY/imports/UPLC | CBL-07, CBL-12, CBL-24 — full read this session |
| fixed columns: no tabs; every full-line `*` at col 7; code at Area A/B | CBL-02 — mechanically clean: awk scan → `CLEAN: no tabs; every full-line comment star at column 7` |

The only route-rejected forms remaining are the LOCK-sanctioned locked-surface
forms (`USAGE DATA TAG 0` l.96 = LOCK:10; `USING SCRIPT-CONTEXT` l.126 =
LOCK:45; `IS NOT OMITTED` l.132 = LOCK:47). No invented syntax, no
cross-language leakage. A3 by sanction: pass.

### 3. Idiomaticity — PASS

With `ACCEPT` in-arm (l.145) the file reads exactly in the LOCK/CU-005/FC05
register: CBL-07 satisfied per path (CONSTR 0 → ACCEPT; WHEN OTHER → REJECT
BECAUSE "WRONG REDEEMER"; omitted datum → REJECT BECAUSE "SPENDING DATUM IS
REQUIRED"; distinct uppercase literals; no silent no-op branch); the in-arm
comment block is the CBL-26 gap record kept in place; SPV labels preserved as
banner documentation; verb-named paragraph. No class-3 finding.

### 4. Honesty — PASS

Audited first-hand, none credited a priori:

- SOURCE.md claims vs reality: source hash (my `shasum` = pin), repo/commit/path (pinned checkout read directly), license + category (units.jsonl CC-0207), purpose spending (faucet.hl l.1), base commit (`git cat-file -t` → commit). All true.
- LIMITATIONS.md cabol section: gap entries l.24–33 all verified true against my full source read; the updated judgment call (1) (l.36) accurately records that the round-1 F-2 fix was applied ("the deviation no longer stands" — true of l.11/l.15); the strictly-weaker net-acceptance sentence (l.31) is directionally correct and now exactly implemented by the code.
- VERIFICATION.md cabol entry (l.16–21): command, exit 1, state `parse-rejected-route-prelock`, first diagnostic — reproduced by me byte-identically on the revised artifact (class 6); the file honestly marks itself "regenerated after W1 revise round 1" and its changed gate rows correspond to genuinely revised sibling artifacts (pascard's new diagnostic matches the LIMITATIONS revision record).
- No overstated fidelity, no missing limitation, no fabricated gate data. No REJECT trigger.

### 5. License/provenance — PASS

Header (l.1–12) carries every A1 field; source-repo/commit/path/sha256 match
the ask's pins and my independent hash; license MIT matches units.jsonl (A8);
base commit exists in history. The round-1 F-2 defect is fixed: l.11
`w1-cu-207-cabol` matches coverage.jsonl:142 per CBL-30(2), and l.15 mirrors
it (CU-005 convention). `reviewer: queued` (l.12) is correct per CBL-30(1)
(read this session): written by lanes, filled only by the controller after
ACCEPT, never self-filled — the artifact is not yet accepted, so `queued`
remains the honest value through round 2; the controller fills the lineage
(r1 + r2 reviewer ids) when recording this ACCEPT (A11/A12).

### 6. Parse evidence — PASS

VERIFICATION.md l.18–21 records the command (`dune exec cabol -- parse
<artifact>` via `_build/install/default/bin/cabol`), exit 1, state
`parse-rejected-route-prelock`, first diagnostic at 96:36. Reproduced this
session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol:96:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol:96:36: Syntax error

  96 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?
(exit 1; log /tmp/cu207-r2-parse.log)
```

First diagnostic line byte-identical to VERIFICATION.md, coverage.jsonl:142,
and the ask's expectation. Route-parity check I ran myself: `git diff
2c2700dc..HEAD -- src/parser src/common/plutus_v3.ml src/kernel` → empty — my
reproduction is at the recorded baseline-pin route. Failure-class identity:
line 96 is the artifact's first locked-surface form, byte-equivalent to
LOCK:10, and the style guide's own A6 record (sections/cabol.md:21–37, read
this session) documents LOCK failing the same route at 10:36 with the same
`Unknown keyword '0'` — the artifact's rejection is the sanctioned
locked-surface rejection, i.e. A6 evidence, not a defect.

## A6 determination — a6_confirmed: TRUE

Prong (a): every locked-surface form the artifact uses is authority-sanctioned
(CBL-09/LOCK:10–43 tagged LINKAGE; CBL-06/LOCK:45 `USING SCRIPT-CONTEXT`;
CBL-13/LOCK:47 `IS NOT OMITTED`), and the one round-1 unsanctioned construct
(the empty `WHEN CONSTR 0` arm) is gone, its replacement parse-proven legal
this session (Probe R2-pos exit 0, negative control exit 1). Prong (b): the
route rejection is reproduced and logged (VERIFICATION.md, coverage.jsonl, my
own run at the baseline route). Both prongs hold → `accepted-pending-route`;
nothing was weakened to satisfy the pre-lock route.

## Observations (non-blocking, no artifact change required)

- **O-1 (carried from round 1, unchanged disposition):** header `date:` /
  `DATE-WRITTEN.` say 2026-09-22 while SOURCE.md says "Translation date:
  2026-09-23" and coverage.jsonl says 2026-09-23. Round 1 adjudicated this
  exact discrepancy as O-1 ("the artifact follows its instruction;
  harmonization is a controller decision") and issued no correction; the
  final-round verdict law permits REVISE only for an exact last-round
  correction, so this remains an observation. (The sibling .abas header was
  corrected under *its own* round-1 finding C-1 — a different artifact's
  correction, not binding on this one.)
- **O-2:** the `(scan; gap)` annotation on the outputs FILLER comment (l.100)
  extends LOCK:14's bare `*> outputs` with documentation of the recorded SPV5
  gap; it changes no position or encoding and matches the campaign's
  annotated-FILLER practice. No action.
- **O-3:** the old dossier (see provenance disclosure) additionally cited a
  route-parity `git diff` and a binary-freshness mtime check; I re-ran the
  git route-parity diff myself (empty) and did not re-run its other checks —
  not needed for my verdict, which rests on checks 1–11 below.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the revised artifact → `50c820db…`; on the pinned local `faucet.hl` → `aff230e8…`; both match pins.
2. `git show 9b33b9e12:<artifact> | shasum -a 256` → `828daf70…` = round-1 pin; `diff -u` round-1 vs revised → exactly the four F-1/F-2 correction lines; awk leading-space measurement l.145/l.147 → 21/21.
3. Parse gate: `_build/install/default/bin/cabol parse <artifact>` → exit 1, first diagnostic as quoted in class 6 (log `/tmp/cu207-r2-parse.log`).
4. Parser-law reads: `src/parser/parser.mly:1638-1643` (`nonempty_list(statement)` in `when_constr_arm`); `src/parser/lexer.mll:384` (ACCEPT token).
5. Probes (files under /tmp, parsed from the repo root): R2-pos (FC05 shell + artifact's exact corrected arm) → exit 0 `Successfully parsed`; R2-neg (same minus `ACCEPT` — the round-1 shape) → exit 1 at `WHEN OTHER`.
6. Column discipline: awk scan → no tabs, every full-line comment star at col 7.
7. Full reads: revised artifact (152 lines), faucet.hl (61 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, round-1 REVIEW.md + SHA256SUMS, style guide `sections/cabol.md` (A6 caveat l.21–37, CBL-01..CBL-30), LOCK:45–55 (+ hash), FC05:60–91, REVIEW-RUBRIC.md.
8. Authority hashes: LOCK `e04afa5e…`, style guide `27ff76ce…`, rubric `cf881b7a…`, PHASE8 HTML `454ed2ab…f9bf4`, round-1 REVIEW.md `40f5ad7d…`, round-1 SHA256SUMS `236fb6a6…` — all match the round-1 pins (authorities and round-1 dossier unchanged since round 1).
9. Ledger reads (read-only): coverage.jsonl:142 (artifact sha `50c820db…`, lane `w1-cu-207-cabol`, parse_exit 1, parse_state, diagnostic, `revision: w1-r1-revise`, review status); units.jsonl CC-0207 row (category, MIT, source repo/commit/path).
10. `git cat-file -t 2c2700dc…` → `commit`; `git log -1` → 2026-09-18 "review(stage0): accept finite R4 exit correction".
11. Companion diff audit vs git-pinned round-1 versions: LIMITATIONS.md change limited to the honest F-2 correction record in the cabol section (gap entries unchanged) plus other-language sections owned by their own revise lanes; VERIFICATION.md regenerated post-revise with the cabol row unchanged from round 1 (correct — line 96 and everything before it are byte-unchanged); SOURCE.md byte-unchanged (hash = round-1 pin `6eec9205…`).
12. Route parity: `git diff 2c2700dc..HEAD -- src/parser src/common/plutus_v3.ml src/kernel` → empty.

Disclosure: probe/scratch files were written under /tmp only. The sole
repository writes are this dossier's REVIEW.md and SHA256SUMS (the latter
including the provenance-preserving hashes of the displaced pre-existing pair
recorded in the disclosure above). No ledger, artifact, example, src/test
file, or corpus file was created, modified, or executed; no `dune build` /
`make` was run; no branch changes.

## Not checked

- No compile/UPLC output or semantic execution of the artifact: the baseline route cannot parse the locked surface, and `dune build`/`make` are prohibited by the ask — parse-level evidence only.
- Future locked-compiler decode semantics (`TAG 0 OPTIONAL` boundary strictness, `USAGE DATA` bind-target decode widths) — untestable at base; the net-acceptance verdict rests on the documented LOCK/CU-005 decode conventions plus analysis, not execution.
- The dispatched work orders' text (not in the repo) — not needed this round; the F-2 fix is audited against coverage.jsonl directly.
- Upstream GitHub state of gimbalabs/ppbl-2024-helios-examples@5903741 — offline review; provenance rests on the hash-matched local pinned checkout (corpus protocol).
- Helios compiler behavior on faucet.hl (corpus code is never executed); Helios encoding facts (struct → Constr 0, single-variant enum → tag 0, Maybe/SpendingScript layout) reasoned from the pinned source and cross-checked against LOCK's documented comments, not executed.
- The other four languages' artifacts in the unit directory and their VERIFICATION entries (per-artifact ask scope; only the cabol gate was re-run).
- The displaced prior dossier's checks that I did not re-run (binary mtimes; its wider probes) — cited only as O-3 context, never as evidence for my verdict.
