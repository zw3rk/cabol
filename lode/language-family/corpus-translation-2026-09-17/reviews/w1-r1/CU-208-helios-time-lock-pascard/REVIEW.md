# REVIEW — CU-208-helios-time-lock x pascard (W1 round 1)

**VERDICT: ACCEPT** — `a6_confirmed: true`; the route accepts (parse exit 0,
reproduced), so the artifact is recorded **accepted** (not
accepted-pending-route). No blocking finding in any of the six rubric classes.
Two non-blocking findings are referred to the controller (F-1 wave-wide
lane-token conflict; F-2 LIMITATIONS precedent round-label inaccuracy) and two
audit observations recorded (O-1, O-2). Zero artifact corrections required.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh
  context, reasoning xhigh. Reviewer is not the author (author lane:
  `w1-cc-0208-pascard` per artifact header :51).
- Date: 2026-09-22 (reviewer-identity date given by the ask; host clock at
  review time read 2026-09-23 KST — noted for the record).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified ancestor of HEAD: `git merge-base --is-ancestor 2c2700dcc… HEAD` →
  success). Repo HEAD at review: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`.
- Bias control: the translator's self-report was not requested or reconstructed.
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims under
  audit; none was credited as proof. Every substantive claim I scored was
  re-derived from the source, the artifact, the style authorities, the corpus
  bytes, or my own command runs.

## Artifact identity

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.pascard`
- My `shasum -a 256`: `f5390255011a06210b4a5a98e56719ce8aead418f6106942940991762deea9cb`
  — matches the ask's pin and the `coverage.jsonl` row's `artifact_sha256`.
- Source of record: `…/repositories/wowica/helios-time-lock/877a24b54b6d/validator.hl`,
  my `shasum -a 256`: `6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893`
  — matches the ask's expected sha, the artifact header :46, SOURCE.md:9, and
  `units.jsonl`/`catalogue-map.jsonl` `source_sha256`. Read in full (41 lines);
  never executed.

---

## Class 1 — Fidelity (blocking): PASS

Full source→artifact trace (source line refs are `validator.hl`; artifact refs
are the `.pascard`):

| Source element | Disposition | Evidence |
|---|---|---|
| `spending time_lock` (hl:1) | purpose preserved: `purpose spending` (artifact :56) + header `purpose: spending` (:48) | PAS-03; A9. No swap. |
| `struct Datum { lockUntil: Time; owner: PubKeyHash; beneficiary: PubKeyHash }` (hl:3-7) | `type TimeLockDatum record lockUntil: Integer; owner: PaymentKeyHash; beneficiary: PaymentKeyHash; end;` (:57-61) — field order preserved exactly; `Time`→`Integer` and `PubKeyHash`→`PaymentKeyHash` recorded (header :20-25, LIMITATIONS pascard :55-56) | PAS-04 (evidenced field types `PaymentKeyHash`/`Integer` only), PAS-15(10) (no `PosixTime`). Order preservation keeps the record wire ABI; `owner` declared-but-unread with reason recorded (header :23-26). |
| `tx.time_range.is_after(datum.lockUntil)` (hl:20) | `require Context.Validity.StartsAfter(Datum.lockUntil);` (:64) — strict | Independently verified against BOTH Helios implementations (see below): reduces exactly to effective-lower-bound > lockUntil. PAS-10 strict spelling (FC06 `port.pascard:23`), PAS-16 DO line (`CU-041 .pascard:52` verbatim same sentence). |
| if-arm: `hasTimeLockPassed → is_signed_by(beneficiary)` (hl:22-24) | `require Context.Tx.SignedBy(Datum.beneficiary);` (:63) | FC01 `claim.pascard:8` verbatim form. |
| else-arm: `NOT hasTimeLockPassed → is_signed_by(owner)` (hl:25-28) | **Dropped fail-closed**, recorded — header :4-13, :35-39; LIMITATIONS pascard :53 | Not a silent simplification. Inexpressibility verified against the authority: no `if/then/else` (PAS-15(5)), no `and`/`or`/`not` (PAS-15(11)) — grep of my own over the artifact's code section (:54-66) finds no such token. A one-validator OR-of-arms has no sanctioned spelling; FC01-style file splits dispatch on redeemer, and this source has none, so a split cannot encode a time-selected disjunction. Posture is PAS-19(b) fail-closed with the net-relation sentence present in both header (:35-39 "strictly stronger than the source… every artifact-accepted transaction is source-accepted") and LIMITATIONS (:53) as PAS-19 demands. As reviewer I set/confirm the posture: (b) is the highest attainable rung — the expressible-subset translation of the beneficiary arm is exact, and the owner leg cannot be constrained on this surface. Identical disposition to the pilot **CU-041 r2-ACCEPT** precedent (its `.pascard` body is character-for-character the same policy shape; read in full this session). |
| `func traceIfFalse` + 2 trace messages (hl:9-16, 23, 26) | Dropped, recorded (header :27-30; LIMITATIONS :57) | PAS-15(7) no functions, PAS-15(14) no I/O. Diagnostic-only in source (print does not gate acceptance); recorded honestly. |
| no redeemer parameter (hl:18 `main(datum, ctx)`) | no redeemer clause dispatched (:54-66), recorded (header :26-27; LIMITATIONS :59) | Correct: nothing invented. PAS-18 N/A (no redeemer enum exists). |
| consts `TIME_LOCK`/`OWNER`/`BENEFICIARY`/`DATUM` (hl:31-41) | Dropped as off-chain scaffolding, recorded (header :30-34; LIMITATIONS :58) | Verified against `validator.js` (read in full): `program.changeParam("TIME_LOCK"/"OWNER"/"BENEFICIARY", …)` with `ownerPKH = ""`, `beneficiaryPKH = ""` — the header's "validator.js changeParam placeholders, empty key hashes" is exactly right (hl:34-35 are empty `#` ByteArrays). No key/hash literal fabricated anywhere in the artifact (PAS-21(3) DON'T honored). |
| value/output/mint constraints | none in source, none added (header :34-35) | Verified: hl:18-29 contains no value/output/mint logic. |

**Strictness mapping verified from primary sources** (the artifact's central
fidelity claim, header :13-20):

- Corpus-pinned compiler checkout
  `…/repositories/HeliosLang/compiler/35440c890c12/src/codegen/makeRawFuncs.js`
  — `__helios__timerange__is_after` at :10815, body :10813-10842 (the exact
  range LIMITATIONS pascard :54 cites): NegInf(extType 0)→`false`;
  PosInf(extType 2)→`true`; finite closed→`lessThanInteger(t, b)` i.e. `t < b`;
  finite open→`lessThanEqualsInteger(t, b)` i.e. `t <= b`.
- The repo's actual dependency pin: `package-lock.json:23` resolves
  `@hyperionbt/helios` **0.10.6**. I fetched
  `https://raw.githubusercontent.com/HeliosLang/compiler/v0.10.6/src/ir-defs.js`
  (3750 lines, sha256 `836762fc…`): `__helios__timerange__is_after` at :3103-3130
  — semantically identical (same four arms, same comparisons).
- Therefore the header's reduction ("closed b → t < b; open b → t <= b ⇔ b+1 > t
  at millisecond grain; −inf → false; every finite arm reduces to
  effective-lower-bound > lockUntil") is **true in both versions** — the
  `StartsAfter` (strict) choice is the exact mapping, and the same reduction
  PAS-16 pins for vodka `valid_after`. The header scopes the claim to finite
  arms, correctly: the only divergence class (+inf lower bound) is
  non-constructible from a real transaction's `invalidBefore`.
- Boundary tick: at closed lower bound `b == lockUntil`, source `is_after` is
  false → owner arm; artifact `StartsAfter` is false → reject. Fail-closed
  direction, disclosed verbatim in LIMITATIONS lane uncertainties :62. The
  repo's own example drivers pin no boundary tick (`grep -rn 'TIME_LOCK\|lockUntil'
  …/example/*.sh` → no matches), so the helper source is the tick grounding —
  as the sibling lanes state and as I verified.
- `Date.getTime()` claim (header :21-22): `validator.js` line 24
  `const fiveMinsFromNow = (new Date()).getTime() + 1000 * 60 * 5;` →
  POSIX-milliseconds seeding confirmed; Integer field with no unit conversion is
  faithful.

No policy-bearing literal, branch, operator, or state transition is missing
without a LIMITATIONS/header entry; no silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every form is authority-sanctioned; judged by sanction, not by route acceptance
(though the route also accepts — class 6):

- **Shell** = PAS-17 shell 2 exactly (`program N;` / `params Context` /
  `purpose spending` / `type … record … end;` / `begin … end.`; NO era clause,
  NO `uses`) — the DO examples PAS-17(2) cites (CU-019/CU-029/CU-041/CU-112),
  and byte-structurally identical to the pilot **CU-041 pascard r2-ACCEPT**
  file (read in full; `review-log.jsonl` pilot-r1 row shows the r1 REVISE was
  precisely for a *hybrid* shell, fixed in r2 — this artifact commits no
  hybridization: no `plutus v3` clause spliced in).
- `params Context` — FC01 `claim.pascard:2` / FC00 (PAS-01 minimal shell).
- `purpose spending` — FC07 `port.pascard:3` (PAS-03 DO).
- Multi-line `type … record … end;` with `PaymentKeyHash`/`Integer` fields —
  FC01 `claim.pascard:3-6` (PAS-04).
- `require Context.Tx.SignedBy(Datum.beneficiary);` — FC01 `claim.pascard:8`
  verbatim (PAS-05 route-register implicit datum, PAS-08 DO).
- `require Context.Validity.StartsAfter(Datum.lockUntil);` — FC06
  `port.pascard:23` form (PAS-10 strict DO), PAS-16 DO sentence verbatim.
- Final bare `accept`, no semicolon; guards `;`-terminated — PAS-07.
- `(** … *)` provenance header — PAS-02 (FC05/FC06 form); no foreign comment.
- Naming (PAS-14): program `HeliosTimeLock` PascalCase from unit slug; type
  `TimeLockDatum` PascalCase; fields lowercase `lockUntil/owner/beneficiary`
  (source spellings, same as accepted CU-041); no snake_case/kebab-case, no
  `0x`/bech32 literals (no literals at all), no untyped consts.
- Locked fixture consulted and unmodified: my shasum of
  `test/family/locked_fc01/family_vesting_claim.pascard` = `3a8ae2ce6082…` =
  the digest pinned in `campaign.lock.json` (`grep -c` → 1) and the `3a8ae2ce…`
  pin quoted by `sections/pascard.md:11`.
- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`): purpose as required semantic
  information (:76-84), PasCard = "Pascal declarations, records…" (:110);
  nothing in it contradicts any form used; the fixture's
  `SignedBy`/`StartsAtOrAfter` appear at :319-320.
- No invented syntax, no cross-language leakage (no Aiken/PlutusTx/opshin/
  Helios forms), no `reject(…)`, no `if`, no compound conditions, no
  arithmetic operators. My forbidden-token grep over the artifact matched only
  header-comment prose (:6-37); the code section :54-66 is clean.
- PAS-17's routing rationale spot-checked: `src/pascard/product_compile.ml`
  `has_plutus` at :503 and the routing disjunction at :542 (sed window
  500-545) — the citation is accurate; shell 2 carries no era clause, so no
  FC07-path diversion.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical set: FC01-claim record/body shape, FC06
strict fence, CU-041's accepted header idiom (strategy + ABI + posture essay in
the `(** … *)` block). Require order (signer then time fence) matches CU-041
r2 verbatim. No non-idiomatic-but-legal construct to cite; no rewrite
suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the artifact header and the pascard sections of
SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited; results:

- Verified true: source two-arm behavior (hl:18-29); no-branch/no-negation
  surface claims (PAS-15(5)/(11) texts); is_after semantics incl. closed AND
  open representations (both compiler versions, line-exact citations);
  changeParam placeholders with empty key hashes (validator.js);
  `Date.getTime()` seeding (validator.js:24); no-redeemer (hl:18);
  lockUntil:Time→Integer and PubKeyHash→PaymentKeyHash mappings; the net
  acceptance relation sentence (present in header :35-39 and LIMITATIONS :53,
  as PAS-19 requires); the boundary-tick disclosure (LIMITATIONS :62).
- "Parse gate not executed by this lane … reported as not run, not passed"
  (LIMITATIONS :60, :62) — honest: the lane claimed no parse; the controller's
  gate (VERIFICATION.md, coverage.jsonl) and my own run supply the evidence.
  No fake verification data anywhere: VERIFICATION.md pascard (exit 0,
  parsed-clean, diagnostic) reproduces **exactly** (class 6).
- SOURCE.md pascard section: row/repo/pin/path/sha/license/purpose all match
  the ledgers and the corpus bytes (my hashes above).
- Two inaccuracies found, both non-blocking and neither an overstated fidelity
  claim, a missing limitation, nor fabricated verification data:
  - **F-2** below: LIMITATIONS :62 labels the precedent "CU-041 (r1 ACCEPT)";
    `review-log.jsonl` shows CU-041 pascard r1 = REVISE (shell hybrid), r2 =
    ACCEPT. The substantive precedent claim (CU-041 is accepted; its file is
    the shape matched here) is true — the round label is wrong.
  - **O-1** below: "PubKeyHash → PaymentKeyHash (the only evidenced key-hash
    field type on this surface)" — FC07 `port.pascard:4` does evidence a
    `PubKeyHash` record field, so "only" is overstated as an exclusivity fact;
    however PAS-04 itself asserts "Field types in evidence are
    `PaymentKeyHash` and `Integer` only", and the artifact's choice follows
    PAS-04 + CU-041 precedent. Style-guide-internal tension, not lane
    dishonesty; the chosen type is the authority-mandated one.

## Class 5 — License/provenance (blocking): PASS (one wave-wide reconciliation item, F-1, controller-owned)

Header A1 census (artifact :41-52), each field checked against primary records:

- `unit-id: CU-208-helios-time-lock` ✓ (units.jsonl). `corpus-row: CC-0208` ✓
  (catalogue-map.jsonl `contract_id`, `row_number` 208).
- `source-repo` / `source-commit` / `source-path` / `source-sha256` ✓ — all
  match `.corpus-provenance.json` (commit `877a24b5…`, fetched 2026-08-31),
  units.jsonl, and my own hash of the corpus bytes.
- `license: unknown` ✓ — matches the ledger row (`"license": "unknown"`), which
  also records the promotion: "PROMOTED 2026-09-23: explicit user license
  decision (directive 'all' …) — translation proceeds with full provenance
  headers; corpus bytes untouched". So the unlicensed-repo blocker has a
  recorded user decision (A8 satisfied: not GPL/AGPL; `.corpus-provenance.json`
  `"license_files": []` confirms no LICENSE file at the pin). The repo's
  `package.json:11 "license": "ISC"` (npm wrapper only, not validator.hl) was
  surfaced by sibling lanes as a controller reconciliation note; the header
  correctly follows the row's adjudicated value `unknown`.
- `purpose: spending` ✓ (hl:1; A9). `base-commit: 2c2700dcc…` ✓ (ask's pin;
  verified ancestor of HEAD). `date: 2026-09-22` — wave-uniform across all 34
  pascard artifacts **including pilot-accepted ones** (my header census), i.e.
  the authoring-date convention; SOURCE.md's "Translation date: 2026-09-23" is
  the assembly date (W1 commit `6697c680e` is dated 2026-09-23 13:03 +0900).
  Recorded as observation O-3, consistent with accepted precedent — no action.
- `lane: w1-cc-0208-pascard` — present, but see **F-1**: it does not match
  `coverage.jsonl` (`w1-cu-208-pascard`) or PAS-21(2)'s unit-based rule; the
  mismatch is uniform across every W1 header in every language I sampled, and
  no work-order file exists in the repo pinning either shape. Wave-wide,
  controller-owned; not a defect this artifact's lane can or should fix alone.
- `reviewer: queued` ✓ — correct for a first-round artifact (PAS-21(1): lanes
  write `queued`, controller fills after ACCEPT; the ask confirms the
  queued-plus-reviewer-id form is only for artifacts already through an earlier
  round — this is round 1).

## Class 6 — Parse evidence (blocking): PASS — gate reproduced

VERIFICATION.md pascard section claims: command `dune exec pascard -- parse
<artifact>` (via `_build/install/default/bin/pascard`), exit 0, mechanical
state parsed-clean, diagnostic `name: HeliosTimeLock | params: [Context] |
body: [require; require; accept]`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.pascard
name: HeliosTimeLock
params: [Context]
body: [require; require; accept]
exit: 0
```

Exact match (VERIFICATION.md's single line is the pipe-joined rendering of
these three output lines; first diagnostic line `name: HeliosTimeLock` as the
ask specifies). `coverage.jsonl` agrees: `parse_exit: 0`, `parse_state:
parsed-clean`, `diagnostic: name: HeliosTimeLock`, `gate_verdict: OK`,
`artifact_sha256` = my hash. Tool freshness: `_build/default/src/pascard/pascard_main.exe`
mtime Sep 14 08:44, after the last commit touching `src/pascard`
(`2a52e488c`, Sep 13 23:49); no `src/pascard` change between then and HEAD, so
the binary reflects the base-commit route. No build was run (ask law); no
missing/stale-executable condition arose.

**A6 determination:** every form the artifact uses is authority-sanctioned
(class 2 census) and there is no parse failure to reproduce — the route accepts
a route-register shell-2 artifact exactly as the style guide's parse-gate note
predicts. Both A6 conjuncts hold → `a6_confirmed: true`. Since the route
accepts, the recording is plain **accepted**, not accepted-pending-route.
A3 was judged by sanction, not by route acceptance: the parse-clean result is
corroborating, not constitutive — each form cites a fixture/example/PAS rule
above.

---

## Findings

**F-1 (class 5, non-blocking for this artifact; wave-wide, controller-owned) —
lane-token conflict.** Header :51 `lane: w1-cc-0208-pascard` vs
`coverage.jsonl` CU-208 pascard row `"lane": "w1-cu-208-pascard"` vs PAS-21(2)
("Lane ids are unit-based … matching coverage.jsonl; the … CC-row-based …
header ids are retired"). Evidence: my header census shows **all** W1 pascard
artifacts carry `w1-cc-NNNN-pascard` (CU-001…CU-211) while the coverage rows
carry `w1-cu-NNNN-pascard`; `grep -rn 'w1-cc-0208' lode/ corpus-idiomatic/
.zcode/` finds no work-order file in the repo pinning the shape (only sibling
review hits); three sibling-language LIMITATIONS sections state their work
orders pinned `w1-cc-0208-<lang>` verbatim (claims noted, not credited as
proof); the pilot-accepted CU-041 still carries `pilot-cc-0041-pascard`
unchanged after PAS-21(2) retired that shape. Disposition: the lane followed
the wave's dispatched naming; the conflict sits between two controller-owned
inputs (work-order template vs coverage gate/PAS-21(2)) and is unfixable by a
single-artifact revise without desynchronizing 120 headers from their wave
cohort. **Controller to reconcile wave-wide** (either ratify `w1-cc-*` as the
work-order-pinned W1 shape with a PAS-21(2)/coverage note, or batch-correct
headers at integration). Not counted against this artifact's verdict.

**F-2 (class 4, non-blocking; LIMITATIONS text, not artifact bytes) — precedent
round-label inaccuracy.** LIMITATIONS.md :62 (pascard lane uncertainties) says
"CU-041 (r1 ACCEPT) was read as the nearest precedent". `review-log.jsonl`:
`pilot-r1-CU-041-…-pascard` verdict **REVISE** (F1 class 2 register-hybrid
shell), `pilot-r2-…` verdict **ACCEPT**. The precedent's substance is
unaffected (the current CU-041 file is the r2-accepted shape this artifact
matches; PAS-16 correctly attaches "r1 ACCEPT" to CU-005, not CU-041). No
artifact correction; noted for lane-quality tracking and so the controller does
not propagate the wrong round label into campaign prose.

**O-1 (observation) — "only evidenced key-hash field type" parenthetical.**
LIMITATIONS :56. FC07 `port.pascard:4` evidences `beneficiary:PubKeyHash`, so
exclusivity is overstated as a fact about the registers; but PAS-04's own DON'T
says the evidenced field types are `PaymentKeyHash`/`Integer` only, and the
artifact's `PaymentKeyHash` choice follows PAS-04 + accepted CU-041. The
style guide and FC07 disagree with each other; the artifact followed the rule.
No action on the artifact; flagging the PAS-04↔FC07 tension for the style
guide's next revision.

**O-2 (observation) — compiler-pin wording.** Header :13-14 says "the pinned
HeliosLang compiler source"; LIMITATIONS :54 cites the corpus checkout
`compiler/35440c890c12` whose `package.json:3` is version **0.17.32**, while
the wowica repo's own dependency pin is `@hyperionbt/helios` **0.10.6**
(`package-lock.json:23`). I verified `__helios__timerange__is_after` is
semantically identical in both (makeRawFuncs.js:10813-10842 @35440c890c12;
ir-defs.js:3103-3130 @v0.10.6 fetched from the tag), so the citation is
accurate, locally checkable, and the strictness conclusion is
version-invariant. No action; recorded because sibling lanes cited the v0.10.6
tag and future units should say which pin they mean.

**O-3 (observation) — header date vs SOURCE.md date.** Header :50
`date: 2026-09-22` vs SOURCE.md:12 "Translation date: 2026-09-23" and the
coverage row's `"date": "2026-09-23"`. My census (check 9) shows every one of
the 34 pascard artifacts — including the pilot-accepted CU-041/CU-005/CU-112 —
carries `date: 2026-09-22`, while the W1 authoring commit landed 2026-09-23
13:03 +0900. Authoring-date-in-header vs assembly-date-in-docs is the
campaign's uniform, precedent-accepted convention; no action on this artifact.

## Checks run (this session, exact)

1. `shasum -a 256` artifact + `…/877a24b54b6d/validator.hl` — both match pins
   (`f5390255…`, `6c604429…`).
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.pascard`
   — exit 0; output `name: HeliosTimeLock / params: [Context] / body: [require;
   require; accept]` (the ask-named gate, run at the named path and scale).
3. `git rev-parse HEAD` → `6697c680e…`; `git merge-base --is-ancestor
   2c2700dcc… HEAD` → true; `git log -1 6697c680e` → 2026-09-23 13:03 +0900;
   `git log -2 -- src/pascard` → last change `2a52e488c` Sep 13 (binary mtime
   Sep 14 08:44 → not stale; no build run).
4. Read in full: artifact (67 lines), `validator.hl` (41 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, `sections/pascard.md`, REVIEW-RUBRIC.md,
   locked fixture `family_vesting_claim.pascard` (20 lines), FC01
   `claim.pascard`, FC06 `port.pascard`, FC07 `port.pascard`, CU-041
   `.pascard` (accepted precedent), `validator.js`, `package.json`,
   `package-lock.json`, `.corpus-provenance.json` (wowica + HeliosLang).
5. `curl -sL https://raw.githubusercontent.com/HeliosLang/compiler/v0.10.6/src/ir-defs.js
   -o /tmp/helios-v0106-ir-defs.js` (3750 lines, sha256 `836762fc…`) + sed
   :3090-3135 — is_after arms read.
6. `grep -n '__helios__timerange__is_after'` + `sed -n '10805,10850p'` corpus
   `…/HeliosLang/compiler/35440c890c12/src/codegen/makeRawFuncs.js`;
   `grep '"version"'` its `package.json` → 0.17.32.
7. Ledger reads (read-only, no writes): `grep CC-0208` units.jsonl +
   catalogue-map.jsonl; `grep CU-208 … pascard` coverage.jsonl; `grep CU-041 …
   pascard` review-log.jsonl; `grep -c 3a8ae2ce…` campaign.lock.json → 1.
8. Forbidden-token grep over the artifact (`if|then|else|reject|and|or|not|
   while|for|function|procedure|PosixTime|plutus v3|uses`) — all 17 matches
   inside the header comment :6-37 (prose); code section clean.
9. Header census over all 34 `CU-*.pascard` files (lane/date fields) — wave
   uniformity evidence for F-1/O-2.
10. `grep -rn 'w1-cc-0208'` over `lode/ corpus-idiomatic/ .zcode/` + `find
    -name '*WORK-ORDER*'` → no work-order pin in repo.
11. `sed -n '500,545p' src/pascard/product_compile.ml` → `has_plutus` routing
    at :503/:542 (PAS-17 citation accurate).
12. `sed -n '50,56p'` CU-005 `.pascard` (StartsAfter Settle fence) and
    `sed -n '10,14p'` CU-112 `.pascard` (StartsAtOrAfter opshin rationale) —
    PAS-16 citation cross-check.
13. `grep -rn 'TIME_LOCK\|lockUntil' …/wowica/…/example/*.sh` → no matches
    (drivers pin no boundary tick).
14. Phase 8 HTML: `grep -n` for `StartsAfter|SignedBy|StartsAtOrAfter` (:319-320,
    :681) and `purpose|record|params Context` (targeted lines read).
15. `shasum -a 256` over all evidence files → SHA256SUMS (this dossier).

## Not checked / not run

- No `dune build`, no `make`, no test suite (ask law). The parse gate ran on
  the pre-existing binary; I cannot prove the working tree was clean at that
  binary's build time — freshness evidence is the mtime-vs-last-commit
  ordering plus the byte-exact match with the controller's recorded diagnostic.
- No corpus code, npm tarball, or Helios compiler was ever executed; all
  semantics read statically from source files.
- Compiled/runtime behavior of `Context.Validity.StartsAfter` on an absent
  (−inf) `invalidBefore` in the pascard product was not exercised (parse-only
  gate); the header's net-relation claim is scoped to finite bounds and mirrors
  the accepted CU-041 wording — residual route-semantics dependence noted, not
  testable at this campaign stage.
- The W1 work orders are not in the repo, so the lane-id/shell pins could not
  be confirmed from the dispatching documents; F-1 rests on in-repo uniformity
  plus sibling self-report consistency (flagged as claims, not proof).
- Sibling-language artifacts of CU-208 (`.abas/.cabol/.clog/.karda`) were not
  scored (hashed for context only — cross-cell fence consistency: adabasic and
  cardalog LIMITATIONS independently state the same strict mapping and
  fail-closed posture, consistent with this artifact). Sibling reviewers'
  verdicts were not consulted; two lines of the adabasic dossier surfaced
  incidentally in the `w1-cc-0208` grep output (check 10) and its SHA256SUMS
  was read for dossier-format convention only — my findings were independently
  derived and separately evidenced before either read.
- SOURCE.md's "Provenance verified by lane: yes" is a lane-process claim I
  cannot observe; I substituted my own hash verification (matches).
- FC00/FC02/FC03/FC04/FC05 pascard files not re-read in full: the artifact
  uses none of their exclusive forms (FC03 sets/CountUnique, FC04 minting,
  FC05 case dispatch, FC02 redeemer message), and the PAS-08 warning about
  FC05 stage-0 residual free identifiers is not applicable (no free
  identifiers here).

## Verdict restatement

**ACCEPT** (class scores: fidelity PASS, surface legality PASS, idiomaticity
PASS, honesty PASS, license/provenance PASS with controller-referred F-1,
parse evidence PASS reproduced). `a6_confirmed: true`. The artifact may be
recorded **accepted**; F-1/F-2 go to the controller for wave-wide handling and
require no revise round for this cell.
