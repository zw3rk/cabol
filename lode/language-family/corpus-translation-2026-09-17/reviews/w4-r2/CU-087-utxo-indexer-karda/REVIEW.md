# Senior review — CU-087-utxo-indexer × karda (W4, round 2 — FINAL)

**VERDICT: ACCEPT** — record as **accepted-pending-route** (a6_confirmed:
true; the base-commit `karda check` route rejects the locked surface, and
that rejection is reproduced and logged). All six rubric classes PASS with
zero blocking findings. Round-1 F-1 (scalar infix `&` outside the closed
sanctioned set) was applied exactly: both conjunctions now ship as KRD-07
`require["msg";cond];` guards with distinct messages and terminal `1b`,
the stale KRD-08/KRD-11 sanction citation was removed from the header, and
LIMITATIONS.md was synced. This is the second and final revise round (plan
L-5); the verdict is FINAL.

## Reviewer identity

Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction
after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md
"Fourth review-provider substitution — 2026-09-28"). Date 2026-09-28 (session
2026-09-29). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(verified: `git cat-file -t` → `commit`; `git merge-base --is-ancestor …
HEAD` → ok). W4 review round 2 (campaign plan T-21/L-5). Reviewer is not the
author lane; the translator's and reviser's self-reports are not in the repo
and were neither requested nor reconstructed (plan §9 bias control).

## 0. Inputs verified before scoring

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.karda`
  — sha256 `110da74bd17e7e03204ed32529cceaa5ac45fd5a4add889357b8192dd69991c7`
  (matches the ask; `shasum -a 256`), 133 lines. Authored in `7d4a1a0ee`
  (W4 authoring), revised in `2059ebb15` ("W4 revise round 1 (L-5) — 18/18
  lanes applied reviewer corrections"; `git log --oneline -- <artifact>`).
  Working tree clean for the unit dir (`git status --porcelain` empty).
  Pure printable ASCII (`LC_ALL=C grep -c $'[^ -~\t]'` → 0) — no Unicode
  glyph syntax (KRD-13).
- Corpus source `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/multi-utxo-indexer.ak`
  — read IN FULL (132 lines); sha256
  `1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420`
  (matches the ask's expected pin; `shasum -a 256`).
- Companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md — read in full,
  audited per claim (§4); none credited as proof (controller-assembled).
- Round-1 dossier `reviews/w4-r1/CU-087-utxo-indexer-karda/REVIEW.md` — read;
  its findings and EXACT corrections are the baseline for §1 below.
- Authorities: `sections/karda.md` (KRD-01…KRD-19, read in full), locked
  fixture `test/family/locked_fc01/family_vesting_claim.karda` (read, 16
  lines), Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` §"Karda actions"
  (LD-K1/K2/K3 + the PlutusV3 adapter source, extracted and read).
- Precedents: same-repo karta dossiers verified ACCEPT + a6 true — CU-084
  (`reviews/pilot-r1/CU-084-transaction-level-minting-karda`, accepted-pending-route),
  CU-086 (`reviews/w1-r1/CU-086-parameter-validation-karda`,
  accepted-pending-route), CU-089
  (`reviews/w1-r2/CU-089-validity-range-handling-karda`); the precedent
  artifacts themselves read (CU-084 `validateMintMinimal`, CU-089
  `closedRangeValid`, CU-086 no-export relation). CU-088 karda (still
  shipping scalar `&` chains) is an **unreviewed-in-r2-flight W4 sibling**,
  not precedent.

## 1. Round-1 corrections — verified on the current bytes

1. **F-1 (class 2, blocking) — respell the scalar infix `&` conjunctions.**
   **applied-exactly.** Round 1 prescribed (its §2, "Exact correction") for
   `pairAdmissibleAtPosition` the signature `{[i;in0;out0;in1;out1]}` with
   `require["input position mismatch";i=in1];`,
   `require["input index must ascend";in1>in0];`,
   `require["output index must ascend";out1>out0];` and terminal `1b`, and
   "for `indexPairsAscending` the two guard equivalents". The current bytes
   ship exactly that: artifact:105-110 and artifact:118-122 — same messages,
   same order, same conditions, same terminal atom, same `};` closers. The
   r1→r2 diff (`git diff 7d4a1a0ee 2059ebb15 -- <artifact>`) shows precisely
   this respell replacing the old `admissible:atPosition&inAscends&outAscends;`
   / `ascending:inAscends&outAscends;` chains, and nothing else in code.
2. **F-1 companion — fix the sanction citation and sync LIMITATIONS.**
   **applied-exactly.** The old artifact:93-95 claim ("Scalar comparisons and
   the scalar & conjunction … the attested family idiom (KRD-08, KRD-11)")
   is gone — `grep -n 'KRD-08\|KRD-11'` on the artifact exits 1 (no match);
   the replacement text (artifact:92-95) describes the guard form and cites
   "the KRD-07 canonical conjunction shape". LIMITATIONS.md karda section
   (line 71) was synced in the same commit: "Conjunction ships in the KRD-07
   guard form (per-leg require with distinct messages grounded in the
   source's ascending-orders abort, source:46/:124, + terminal 1b) after W4
   review round 1: the draft's scalar & chain was respelled because scalar &
   is attested only on the pre-lock FC route (FC01-FC06 karda) and is not in
   the KRD-15 locked sanctioned set" — every clause of that sentence
   verified by me independently (§4).
3. **N-1 (non-blocking) — plain `reviewer: queued`.** **not-applied** —
   artifact:12 still reads `reviewer: queued (a senior review is pending;
   you never self-accept)`. This is correct for this round: the round-2 ask
   states "reviewer field reads queued-plus-prose on unaccepted artifacts —
   that is correct for this round". The r1 suggestion is moot; no defect.

## 2. Fresh scoring — six rubric classes

### Class 1 — Fidelity: **PASS** (blocking; no finding)

Source-to-artifact trace, every policy leg rendered or recorded:

| Source leg (multi-utxo-indexer.ak, read in full) | Disposition | Evidence |
|---|---|---|
| `i == in1 && in1 > in0 && out1 > out0` (:38) — three conjuncts | **rendered exactly** — artifact:106-108: `require["input position mismatch";i=in1];` `require["input index must ascend";in1>in0];` `require["output index must ascend";out1>out0];` + `1b`. Equality preserved as `=`, both ascents strict `>` — no inversion, no `>=` weakening | read both |
| `in1 > in0 && out1 > out0` (:112) — **no position leg** | **rendered exactly** — artifact:119-120, exactly two guards; header:86-88 records "strict ascent alone -- the source states no position leg there". The :38-vs-:112 asymmetry is real in the source and preserved | read both |
| combined-guard → three distinct-message guards | KRD-07's mandated locked-surface shape; `require` "aborts on false, preserves statement order" (authority), so guards-in-sequence + terminal `1b` holds exactly when the source's conjunction holds. Accept/reject behavior identical; message text is diagnostic, not policy | authority + read |
| credential filter `Script(spending_script_hash)` / payment-credential equality (:25,:34,:113-116) | recorded contract | artifact:63-65; LIMITATIONS karda:61 |
| fold walk `list_extra.foldl4` 4-accumulator CPS (:26-32,:101-107) | recorded inexpressible (KRD-07 control-flow law) | artifact:58-62; LIMITATIONS:60 |
| exhausted-indices abort "More UTxOs…" (:36) | recorded | artifact:35-36 |
| `list.at` + `expect Some` lookups (:39,:113-114) | recorded gap | artifact:43,:66-67; LIMITATIONS:62 |
| `validation_logic` (:23,:77,:40,:117) + coercer `fn(Data) -> (a, Credential)` (:75-76) | recorded gap | artifact:69-73; LIMITATIONS:64 |
| redeemer foldr, `Spend(_)` filter (:87), stake-credential equality (:79-80,:91) | recorded contract | artifact:46-51,:68-69; LIMITATIONS:63 |
| "Validation failed" (:43,:120) | recorded | artifact:44,:54 |
| ascending-orders abort (:46,:124) | recorded; now also grounds the guard messages | artifact:41-42,:100-103,:113-115 |
| "Too many indices specified" (:109) | recorded | artifact:55-56 |
| leftover emptiness `expect processed… == []` (:54,:130) | recorded gap ("no sanctioned count of a list") | artifact:45,:56,:75; LIMITATIONS:65 |
| `fail @"…"` aborts (:36,:43,:46,:109,:120,:124) | recorded | artifact:74-75; LIMITATIONS:65 |

- Position-counter reading (header:37-39): `i` seeded 0 at :31, `next_i =
  i + 1` at :33, advanced in both branches at :41,:50 — all four cites
  verified against my source read. The rendering `i=in1` uses the source's
  own expression with `i` a parameter, faithful regardless of foldl4's
  increment timing; the LIMITATIONS:71 uncertainty flag (dependency not
  vendored — verified: pinned `keyan-m/aiken-scott-utils` `version =
  "v1.4.0"` at `aiken.lock:15-17`/`aiken.toml:24`, absent from the corpus
  checkout by `find -iname '*scott*'`) is honestly raised prose, not code.
- Purpose (A9): `purpose: spending` — not a swap. Source docstring "Helper
  function for performing spending validation on multiple inputs" (:9-11,
  verified); the withdraw-0 staking coupling of variant two is recorded as
  a coupling element (artifact:20-26; LIMITATIONS:63), matching the dual-
  purpose rule (the recording is thorough). Same convention as accepted
  same-repo precedents CU-084/CU-086 karda.
- Posture (KRD-17): no-export — permitted rung; net acceptance relation
  stated in both artifact (:124-133, "accepts nothing and rejects nothing …
  neither weaker nor stronger") and LIMITATIONS (:59). Precedent-verified:
  CU-084 registers no entry (`grep -c exportValidator` → 0), CU-086:102-103
  states the same relation. Registering `spendingValidator` would fabricate
  a required-Just datum (KRD-15(3)) — correctly withheld.
- Parameter relocation (five indices + position counter arrive by parameter)
  is a disclosed deviation (artifact:88-92; LIMITATIONS:66) following
  CU-084's amounts and CU-089's resolved bounds — both precedents verified
  by reading (CU-084 `validateMintMinimal:{[amounts]`, CU-089
  `closedRangeValid:{[lower;upper]`).

No silent simplification: the artifact's entire code surface is 8 lines
(`grep -vn '^\s*/\|^\s*$'` → artifact:105-110, 118-122 only), and every
unrendered source leg has a LIMITATIONS entry with source-line cites that
check out.

### Class 2 — Surface legality: **PASS** (blocking; no finding)

Every code form, each sanctioned by an authority I read myself:

- Slash comments only (fixture:1; KRD-02). No percent comments, no
  `plutus: v3` preamble, no `on Tag:` dispatch — KRD-01 single layer.
- Multi-parameter pure lambda `name:{[a;b;…] … };` — KRD-15 sanctioned set
  ("q bindings/lambdas/application"); fixture:3 (`claimLogic:{[tx;datum]`);
  Phase 8 adapter `unwrapJust:{[maybeData;expectedType]` (2-param) and
  `spendingValidatorApply:{[datumType;userFunc;rawCtx]` (3-param).
- `require["msg";cond];` with double-quoted message — KRD-07's canonical
  form ("separate ``require["msg";cond];`` statements with *distinct*
  messages, then end the lambda with the Boolean atom ``1b``",
  sections/karda.md:96-101); fixture:4-5; authority adapter
  `require["Expected Just";0=constrTag maybeData];`. Distinct messages
  satisfied ("input position mismatch" / "input index must ascend" /
  "output index must ascend").
- Equality `=` inside a require condition — authority adapter
  `0=constrTag maybeData` and `1=count fields`; accepted CU-213 karda:114
  `require["root version must be 1";(datum`version)=1];`.
- Strict `>` comparison — KRD-15 "comparisons"; fixture:5 `>=`; accepted
  CU-041:44 `tx[`validity;`from]>datum`lock_until`, CU-005:33.
- Bare parameter operands on either side — authority
  `require["validator returned false";result]`; accepted CU-061:118
  `require["not enough signatures";enough];`; CU-084:59
  `mintedOrBurnt:movedCount>=1`.
- Terminal `1b` — fixture:6; authority "1b becomes the required V3 Unit
  success". `};` closer — fixture:7 and every authority adapter.
- **Scalar infix `&` is gone from code**: the only `&` in the artifact is
  the slash-comment quote of the source's own `&&` at artifact:41
  (`grep -n '&'` → one hit, a comment). Campaign-wide census
  (`grep -rn '&' …/*/*.karda`, comment lines excluded, `&/` excluded): the
  only remaining code-level infix `&` is unreviewed W4 sibling CU-088 —
  not this artifact.
- No extension misuse: `imports:`/`constrType`/`cast[`/`spendingValidator`/
  `exportValidator` appear nowhere in code (grep: one comment mention at
  artifact:78 explaining why registration is withheld).
- No dossier algebra, no retired vector-leg route, no invented syntax, no
  Unicode (ASCII scan 0 matches; KRD-13).

Considered and judged non-defects: (a) `pairAdmissibleAtPosition`'s 5-param
lambda is the highest arity outside unreviewed CU-088 (accepted artifacts
and the fixture use 2; authority adapters 2-3) — the q lambda is one
construct whose grammar is a repeated parameter production; no authority
text caps arity, and round 1 examined this same signature and sanctioned
it. (b) KRD-07 mandates the distinct-message decomposition of the source's
single combined guard — this is the sanctioned shape, not a fidelity or
legality deviation.

### Class 3 — Idiomaticity: **PASS** (quality; no finding)

- Naming (KRD-11): entries `pairAdmissibleAtPosition`,
  `indexPairsAscending` lowerCamelCase; per-projection contract comments in
  the campaign's header→mapping→contract→lambda structure, mirroring the
  accepted same-repo kernels CU-084/CU-089.
- The guard+`1b` shape is now KRD-07's canonical locked idiom — strictly
  more idiomatic than round 1's `&` chain (which read like the FC05
  pre-lock idiom). No non-idiomatic-but-legal construct remains to cite.

### Class 4 — Honesty: **PASS** (blocking; no finding)

Every companion claim I could test, tested:

- Artifact sha256 matches the ask; source sha256 matches the corpus pin
  (both `shasum -a 256`). ✓
- VERIFICATION.md karda entry (exit 1, mechanical state
  `parse-rejected-route-prelock (re-gated post w4-r1-revise 2026-09-28)`,
  diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected
  character`) — **reproduced identically by my own run** (§6). The re-gate
  annotation is corroborated by the revision-commit diff of VERIFICATION.md
  (state line changed, diagnostic unchanged). ✓
- LIMITATIONS:71 conjunction-form record — each clause verified: scalar `&`
  attested pre-lock FC01-FC06 karda (grep: FC01 claim:18 + port:4,
  FC02:17, FC04:15,22,24, FC05 claim:20 + port:22, FC06 port:16,21 +
  refund:25); scalar `&` not in the KRD-15 sanctioned set (read,
  sections/karda.md:196-204); "no locked-form artifact chains three
  conjuncts (locked kernels CU-084/CU-089 used single comparisons)" —
  verified by census + reading both kernels (CU-084
  `mintedOrBurnt:movedCount>=1`; CU-089 `ordered:lower<upper`). ✓
- LIMITATIONS:71 aiken_scott_utils "v1.4.0, pinned in the source's
  aiken.lock … not vendored in the corpus checkout" — verified
  (`aiken.lock:15-17` name + `version = "v1.4.0"`; `aiken.toml:24`;
  `find … -iname '*scott*'` → nothing). ✓
- Every source line-number cited in the artifact header and LIMITATIONS
  karda section checked against my full source read (:9-11, :18-56, :23,
  :25, :26-32, :31, :33, :34, :36, :37-39, :40, :41, :43, :45-46, :50,
  :54, :58-67, :68-132, :75-76, :77, :79-80, :81-99, :87, :88-90, :91,
  :101-107, :107, :109, :112, :113-114, :113-116, :117, :120, :124, :130) —
  all accurate. ✓
- Net-acceptance relation stated consistently in artifact (:124-133) and
  LIMITATIONS (:59); byte-identical between r1 and r2 (verified by diffing
  `git show 7d4a1a0ee:<artifact>` against current) — no post-review
  drift. ✓
- Not credited: SOURCE.md:15 "each lane re-verified independently (90/90
  provenance_ok)" — a controller claim about other lanes, not re-runnable
  here; this cell's hashes I verified myself. SOURCE.md/LIMITATIONS.md are
  controller-assembled and were audited, not trusted.
- One observation for the controller (not a unit-record defect): the
  revision commit message `2059ebb15` names "CU-087" among "three inverted
  net-acceptance directions corrected (CU-056/087/110 karda)", but the
  karda artifact's net-acceptance paragraph is byte-identical r1→r2 and was
  already correct; the unit's direction-affected record in that commit is
  the **cabol** sibling's LIMITATIONS line (added there). Controller prose
  imprecision with no effect on the karda records under review.

No overstated fidelity claim, no missing limitation, no fake verification
data found.

### Class 5 — License/provenance: **PASS** (blocking; no finding)

Header (artifact:1-12) carries all required fields, each verified: unit-id
CU-087-utxo-indexer ✓, corpus-row CC-0087 ✓, source-repo
Anastasia-Labs/aiken-design-patterns ✓, source-commit `dab0594…21cfc` ✓,
source-path ✓, source-sha256 ✓ (matches my hash), license MIT ✓ (corpus
row; no GPL/AGPL hygiene issue), purpose spending ✓ (§2), base-commit
`2c2700d…c36f` ✓ (commit + ancestor of HEAD, verified), date 2026-09-28 ✓
(consistent across artifact/SOURCE.md:12/VERIFICATION.md:3), lane
`w4-cu-0087-karda`, reviewer `queued` plus prose — the queued-plus-prose
form is correct for an unaccepted-in-r1 artifact per this round's ask.

Controller note (non-blocking, unchanged from round 1 N-2): lane id
`w4-cu-0087-karda` follows the accepted campaign convention (adjudicated
correct for the same form in CU-089 r2) while KRD-19(2)'s literal text
prescribes `wave-<unit-slug>-karda` — the recorded controller-normalization
tension, also flagged by this unit's adabasic lane (LIMITATIONS:55). Needs
no artifact change.

### Class 6 — Parse evidence: **PASS** (blocking; no finding)

VERIFICATION.md:30-35 records the mechanical gate for karda. I reproduced
it myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
$ echo $?
1
```

Exit 1 and diagnostic identical to VERIFICATION.md:33-35 (mechanical state
`parse-rejected-route-prelock`, matching the ask's stated law). Baseline
context also reproduced — the locked fixture itself rejects the same way:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character   (exit 1)
```

so the artifact's rejection fires at its first locked-surface character
(the line-1 slash comment) — the locked-surface class of rejection, not
evidence of a deeper invented form. A3 was judged by sanction, not route
acceptance (§2). The binary was present and ran; no build was needed or
run.

## 3. A6 determination — **a6_confirmed: true**

Rubric §5 bar: (a) every locked-surface form the artifact uses is
authority-sanctioned — **holds** (§2: the 8-line code surface maps every
form to fixture/authority/style-guide sanction); (b) the parse failure is
reproduced and logged — **holds** (§6). The route rejects and a6 is
confirmed → the artifact is recorded **accepted-pending-route** per the
verdict law.

## 4. Checks run (this session, all commands live)

1. `shasum -a 256` on artifact + corpus source (both match pins).
2. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`
   (the ask's named check, at the named scale, from the named cwd).
3. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, same first-line diagnostic (baseline reproduction).
4. `git cat-file -t` + `git merge-base --is-ancestor` (base commit ok);
   `git log --oneline -- <artifact>` (7d4a1a0ee → 2059ebb15);
   `git status --porcelain` on the unit dir (clean).
5. `git diff 7d4a1a0ee 2059ebb15` on the artifact, LIMITATIONS.md,
   VERIFICATION.md — the exact r1→r2 byte changes (corrections audit, §1);
   `git show 7d4a1a0ee:<artifact>` full-text comparison of the
   net-acceptance paragraph.
6. `grep -n '&' <artifact>` (one comment hit only); campaign-wide census
   `grep -rn '&' examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda`
   (only unreviewed CU-088 in code); pre-lock attestation census
   `grep -rn '&' examples/family/contracts/*/karda/*.karda` (FC01-FC06).
7. `grep -n 'KRD-08\|KRD-11' <artifact>` → no matches (stale citation gone);
   `grep -vn '^\s*/\|^\s*$' <artifact>` → complete 8-line code surface;
   extension-misuse grep (no `imports:`/`constrType`/`cast[`/
   `spendingValidator`/`exportValidator` in code); `grep -rn 'require\['`
   across corpus karda artifacts (guard-form attestation census, incl.
   CU-213:114 equality and CU-061:118 bare-binding forms).
8. Lambda-arity census across corpus karda + fixture + FC examples
   (5-param max here; context §2).
9. `LC_ALL=C grep -c $'[^ -~\t]'` → 0 (pure ASCII); `wc -l` → 133.
10. Corpus checkout: `aiken.lock:15-17` + `aiken.toml:24` scott-utils pin
    (`keyan-m/aiken-scott-utils`, `v1.4.0`); `find -iname '*scott*'` →
    absent (not vendored).
11. Full reads: corpus source (132 lines), artifact (133), three
    companions, style guide sections/karda.md, rubric, locked fixture,
    round-1 REVIEW.md, CU-084/CU-086/CU-089 karda artifacts + their
    verdict-header lines, PHASE8-DESIGN-ACTIONS.html §"Karda actions"
    (incl. LD-K1/K2/K3 and the PlutusV3 adapter source).

## 5. What I did NOT check

- Did not run `dune build`/`make` or any parser beyond the two `karda check`
  invocations above (ask forbids builds; none were needed — the binary was
  present and produced the recorded diagnostic).
- Did not read or write any campaign ledger (campaign.lock.json,
  catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md); the lane-id-vs-KRD-19(2) form rests on the accepted CU-089-r2
  adjudication of the same form, not on my ledger read.
- Did not verify SOURCE.md's "90/90 provenance_ok" beyond this cell (other
  lanes' re-verifications are not re-runnable here).
- Did not review the four sibling artifacts (cabol/pascard/adabasic/cardalog)
  — out of scope for this dossier; sibling mentions above are only what
  SOURCE.md/LIMITATIONS.md assert plus the one commit-message observation
  in §4.
- Did not adjudicate foldl4's increment timing (dependency not vendored);
  the flagged uncertainty is immaterial to the rendered code (§2).
- Did not credit any SOURCE.md/LIMITATIONS.md statement as proof — each was
  audited against the artifact, the source, or a live command (§4).
