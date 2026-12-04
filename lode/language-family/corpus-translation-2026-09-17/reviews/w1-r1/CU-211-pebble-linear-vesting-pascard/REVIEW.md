# REVIEW — CU-211-pebble-linear-vesting x pascard — W1 round 1

**Verdict: REVISE** (2 findings, both repairable documentation-precision corrections;
no REJECT-grade dishonesty; a6_confirmed = true)

- **Reviewer identity:** model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh
  context, reasoning xhigh; date 2026-09-22 (review session 2026-09-23); campaign base
  commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan
  T-14/T-21). Reviewer is not the author; the translator's self-report was not in the
  repo, was not requested, and was not reconstructed (bias control, plan §9). SOURCE.md
  and LIMITATIONS.md were treated as controller-assembled claims to audit, not as proof.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.pascard`
- **Artifact sha256 (verified by me):** `171026cd85c4f072488472dfbbf345db60f7fddb75d54b219cea36c4c39ef7f4`
  — matches the ask's expected value and the coverage.jsonl row (`"artifact_sha256"` field,
  CU-211 pascard line).
- **Corpus source of record (read in full, 105 lines):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/linear-vesting/src/index.pebble`
- **Source sha256 (verified by me):** `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5`
  — matches SOURCE.md, the artifact header, and catalogue-map.jsonl row CC-0211.

---

## 1. Checks run (all executed from `/Users/angerman/Projects/zw3rk/cabol` this session)

| # | Command / action | Result |
|---|---|---|
| C1 | `shasum -a 256 <corpus index.pebble> <artifact .pascard>` | `8e1eee76…` and `171026cd…` — both match expected |
| C2 | `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.pascard` | **exit 0**; stdout: `name: PebbleLinearVesting` / `params: [Context]` / `body: [require; require; accept]` — reproduces VERIFICATION.md pascard block verbatim (state `parsed-clean`, first diagnostic line `name: PebbleLinearVesting`). Binary present and current; no build was run (forbidden; none needed) |
| C3 | Full read of `index.pebble` (105 lines) | every policy leg traced (see §2) |
| C4 | `head -5 <pebble>/LICENSE` | `Apache License Version 2.0` — license claim verified at the pinned snapshot |
| C5 | `sed -n '210,240p' + grep -n` on `packages/pebble/src/compiler/tir/program/stdScope/prelude/preludeTypesSrc.ts` | `ExtendedInteger` at :220 (`Finite { n: int }` :222), `IntervalBoundary { boundary, isInclusive }` at :226-229 — substantiates the header's "raw Finite bound n, ignores isInclusive (pinned preludeTypesSrc.ts:221-232)" claim |
| C6 | `grep -rn claimed <pebble>/examples/linear-vesting/offchain/` | `e2e.ts:58 claimed: 0n`, `preprod.ts:50 claimed: 0n`, `vesting.ts:7 Constr(0,[beneficiary:B,start:I,end:I,total:I,claimed:I])` — deployment convention and datum ABI corroboration |
| C7 | `grep -n '("end"' src/pascard/lexer.mll` | line 78 `("end", END_KW);` — the LIMITATIONS citation `src/pascard/lexer.mll:78` for the `end`→`finish` rename is exact |
| C8 | Full reads of FC route-register pascard examples (`FC00/port`, `FC01/claim`, `FC01/refund`, `FC06/port`, `FC07/port`) and the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` | artifact's forms compared token-by-token (see §3) |
| C9 | `sed -n '230,240p'` and `'734,742p'` of `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | validity-view paragraph at lines 234-238: closed lower bound `t` → `t`; open → `t + 1` ms; "Infinite or malformed lower bounds reject when that checked view is evaluated" — confirms the header's effective-bound and infinite-rejection claims (header cites "Phase 8 FC01 narrative lines 234-239": matches) |
| C10 | Read `coverage.jsonl` CU-211 pascard row; `catalogue-map.jsonl` CC-0211 row; `grep CU-211 review-log.jsonl` | coverage: sha match, `parse_exit 0`, `parsed-clean`, diagnostic `name: PebbleLinearVesting`, lane **`w1-cu-211-pascard`**, review `queued (W1 round 1)`; catalogue: repo/commit/path/sha/license Apache-2.0/category "Vesting / timelock"/unit_id all match SOURCE.md + header; review-log has **no** prior CU-211 round → `reviewer: queued` is correct |
| C11 | Read pilot precedents: `CU-112-opshin-example-vesting.pascard:40-56`, `CU-005-…pascard:35-58`, and `CU-042-cardano-foundation-template-vesting-scal/LIMITATIONS.md` pascard section | shell-2 precedent confirmed; CU-042 twin's net-relation wording read in full (see F-1) |
| C12 | `grep -rhn "Redeemer\." examples/family/contracts/*/pascard/*.pascard` | only `Context.Redeemer.Sha256(…)` and `Context.Redeemer.Message(…)` exist in the register — corroborates "no integer redeemer predicate / no payload carrier" |
| C13 | Lane-id census: `grep "lane:"` on CU-001/CU-021/CU-042/CU-211 pascard headers vs `grep -o '"lane": …' coverage.jsonl`; `sed -n '40,75p' corpus-idiomatic/cardano-2026-08-29/STATUS.md` | headers all `w1-cc-NNNN-<lang>`; coverage all `w1-cu-NNN-<lang>`; STATUS.md W1-prep item 2 records the scheme mismatch and assigns reconciliation "once at the wave integration gate" (see F-2) |
| C14 | Style guide read in full: `sections/pascard.md` (PAS-01..PAS-21 + parse-gate note) and `REVIEW-RUBRIC.md` | sanction basis for §3/§4 |
| C15 | `git log -1 6697c680e` | W1 authoring commit dated 2026-09-23 — context for the header-date observation (§6) |

Ledger files (coverage.jsonl, catalogue-map.jsonl, review-log.jsonl, STATUS.md) were
**read only**; nothing outside this dossier was written. No corpus code was executed.
No `dune build` / `make` was run.

## 2. Class 1 — Fidelity (blocking): leg-by-leg trace of `index.pebble`

| Source leg (line) | Disposition in artifact | Recorded? |
|---|---|---|
| `assert tx.requiredSigners.includes(beneficiary)` (:45) | `require Context.Tx.SignedBy(Datum.beneficiary);` (.pascard:67) — faithful, FC01-claim:8 form | translated ✓ |
| `assert amount > 0` (:46) | unguarded — redeemer payload has no carrier (C12: register has only Sha256/Message predicates) | LIMITATIONS pascard bullet 1 ✓ |
| `const Finite{ n: txEarliest } = tx.validityInterval.from.boundary` (:52; rejects infinite lower bound; reads raw n, ignores isInclusive — C5) | `require Context.Validity.StartsAfter(Datum.start);` (.pascard:68). Infinite/malformed lower bounds reject when the checked view evaluates (C9) — equivalent rejection; one-tick fail-open subclass on OPEN lower bounds at exactly n = start (effective bound n+1 > start vs source raw n = start ⇒ elapsed 0 ⇒ reject) — header :16-20 and LIMITATIONS bullet 6 both disclose it | translated + deviations recorded ✓ |
| vested schedule `duration/elapsed/clamp` (:55-59) | inexpressible — no arithmetic operators (PAS-15(11)); LIMITATIONS bullet 2 | recorded ✓ |
| `assert amount <= vested - claimed` (:61) | unguarded; LIMITATIONS bullets 1-2 | recorded ✓ |
| own-input find by `spendingRef`, `resolved.address`, `lovelaces()` (:64-66) | inexpressible — no collection/Value forms (PAS-15(6),(8),(12)); LIMITATIONS bullet 3 | recorded ✓ |
| double-satisfaction guard `inputs.filter(payment == ownPaymentCreds).length() == 1` (:68-73) | inexpressible; LIMITATIONS bullet 4 | recorded ✓ |
| `remaining = lockedNow - amount` (:75) | inexpressible (arithmetic); covered by bullets 3, 5 | recorded ✓ |
| continuation branch `if (remaining > 0)` (:81-101): own-address output, `lovelaces() >= remaining`, InlineDatum destructure, five field equalities incl. `c2 == claimed + amount`, exactly-one-output | inexpressible (PAS-15(5),(6),(12)); LIMITATIONS bullet 5, including the correct refusal to repurpose `ValuePaidToAtLeast` (source pays the **script's own address**, not the beneficiary — using FC05's form would swap the policy; header :33-35 same) | recorded ✓ |
| purpose: `spend claim` = Spending | `purpose spending` + header `purpose: spending` — never swapped (A9) | ✓ |
| datum ABI `Vesting{beneficiary,start,end,total,claimed}` (:34-39; corroborated by offchain `vesting.ts:7` Constr 0 field order, C6) | record field order preserved (.pascard:59-65); `end`→`finish` rename forced by reserved word (C7 exact), disclosed in header :36-38 + LIMITATIONS bullet 7 as naming sugar, wire positions unchanged | ✓ |
| redeemer: single constructor `claim(amount)` | no enum/case declared — matches FC01-claim single-action precedent; "redeemer accepted unconstrained" recorded (bullet 1); no constructor dropped from any declared enum, so PAS-18 position-shift does not arise | ✓ |

No policy-bearing literal, branch, operator, or state transition is missing without a
limitations entry. **However, the net-acceptance-relation characterization is not exact —
see finding F-1.**

**F-1 (class 1, blocking, repairable; class-4 precision dimension, explicitly NOT
REJECT-grade).** The header closing sentence (.pascard:38-41, "Net acceptance relation:
strictly weaker than the source - the two spelled guards are faithful necessary
conditions that never over-reject…") and LIMITATIONS.md pascard bullet 6 ("strictly
weaker than the source — the two spelled guards are faithful necessary conditions that
never over-reject") state the relation **unqualified**, and unqualified they are false on
one datum class:

- With a hand-built datum `claimed < 0` (nothing in the source validator constrains the
  deployed sign), the source **accepts** claims at lower bound `n <= start`: `elapsed <= 0`
  ⇒ `vested = 0` (:57), and `amount <= vested - claimed = -claimed` with `amount > 0`
  (:46,:61) is satisfiable. The artifact's `StartsAfter(Datum.start)` rejects every
  effective lower bound `<= start` — i.e. the artifact is **stronger than the source** on
  that degenerate pre-start class, so "never over-reject" does not hold unconditionally.
- The assumption IS disclosed — but only parenthetically inside the header derivation
  ("acceptance needs vested > 0, hence raw elapsed = n - start > 0 (amount > 0 and
  claimed >= 0)", .pascard:11-13). The net-relation sentence itself, in both the header
  and LIMITATIONS, omits the flip class.
- The unit's own siblings record exactly this corner: cardalog section, "Stronger than
  source on the negative-claimed deployment-datum class: source can accept at t <= start
  when claimed < 0; artifact rejects every t <= start (disclosed caveat, CU-042
  surplus-corner analogue)"; karda section, "the degenerate claimed<0 pre-start class is
  rejected here where the raw source conjunction would admit it". The accepted-shape
  twin CU-042 pascard (same surface, same posture ladder, structurally identical
  driver-unreachable corner `contractAmount > initialAmount`) states: "Net acceptance
  relation vs source: **neither weaker nor stronger** — weaker on the vested-amount
  class …, stronger on the pre-start surplus corner".
- PAS-19 requires: "Every LIMITATIONS language section must state the net acceptance
  relation against the source — weaker / stronger / 'neither weaker nor stronger' …
  DON'T: leave a leg's direction implicit". Pilot precedent treats a misstated net
  relation as a REVISE-round wording correction, not a REJECT (CU-017 cardalog's "false
  'fail-closed' claim" replaced in round 1, per PAS-19's own note; T-17 F-5).
- Mitigating context (verified, C6): the repo's own drivers deploy `claimed: 0n`
  (`offchain/e2e.ts:58`, `offchain/preprod.ts:50`) and the continuation leg keeps
  `claimed` strictly increasing (:98 with :46), so the flip class is reachable only via
  a hand-built deployment datum. This lowers severity; it does not license the
  unqualified claim, because a validator's acceptance relation ranges over all datums.

Why not REJECT: no verification data is fabricated (C2 reproduced byte-identical), no
leg is silently dropped (the §2 table is complete), and the derivation assumption is
visible in the artifact itself. The defect is precision of the recorded relation.

**Exact correction (revise lane):**
1. In the artifact header, replace the final sentence (.pascard:38-41) with a version
   that (a) conditions "strictly weaker" on the disclosed deployment assumption
   `claimed >= 0` (citing the source's own drivers deploying `claimed: 0n`,
   offchain/e2e.ts:58 + preprod.ts:50), and (b) names the flip class and its direction,
   e.g. append: "For a hand-built datum with claimed < 0 the source can accept claims at
   lower bounds <= start (vested = 0, amount <= -claimed) that StartsAfter(Datum.start)
   rejects: on that degenerate class, unproduced by the source's own drivers, the
   artifact is stronger than the source (CU-042 surplus-corner analogue)."
2. In LIMITATIONS.md pascard bullet 6, apply the same correction: either reclassify to
   "neither weaker nor stronger" with both classes named (CU-042 twin wording), or keep
   "strictly weaker under the disclosed deployment assumption claimed >= 0" plus the
   named stronger-than-source negative-claimed class — mirroring the cardalog sibling
   bullet in the same file. The spelled guards themselves (`SignedBy` + strict
   `StartsAfter`) are correct and must NOT change; `StartsAfter` is the closest spellable
   approximation of the source's raw-n semantics (with `StartsAtOrAfter` the closed-bound
   class wallets emit would gain a tick — PAS-16 DON'T rationale), and the LIMITATIONS
   already discloses that alternative reading.

## 3. Class 2 — Surface legality (blocking): PASS

Judged by sanction, not by route acceptance (the route here accepts: exit 0). Every
form is route-register, verbatim-attested:

- Shell = PAS-17 shell 2 (params-before-purpose, no era clause): `program …;` /
  `params Context` / `purpose spending` / `type … record … end;` / `begin … end.` —
  exact CU-112 `.pascard:45-56` shape (C11); no hybridization (no `plutus v3` clause
  spliced in), consistent register throughout.
- Header `(** … *)` block: PAS-02 (FC05/FC06 form), carrying all A1 tokens.
- `type VestingDatum record` with fields `PaymentKeyHash`/`Integer` only: PAS-04
  (FC01-claim:3-6); no `PosixTime` (PAS-15(10)) ✓.
- `require Context.Tx.SignedBy(Datum.beneficiary);`: FC01-claim:8 verbatim (PAS-05/08).
- `require Context.Validity.StartsAfter(Datum.start);`: FC06-port:23 verbatim (PAS-10
  strict variant).
- Guard-sequence + final bare `accept`, no semicolon, `end.`: PAS-07.
- No `case`/enum for the single-constructor redeemer: FC01-claim precedent; no
  PAS-18 exposure. No `uses`/pseudo-imports, no foreign forms (`--` comments, Aiken
  `expect`, `reject(…)`, if/then, loops, arithmetic): A7 clean. `finish` field name is
  forced by the reserved word `end` (C7) and disclosed. Program name `PebbleLinearVesting`
  is PascalCase from the unit slug (PAS-14) and matches the parse diagnostic.
- No cross-language leakage detected (read in full; only PasCard register tokens).

## 4. Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical family: FC01-claim shell and datum idiom with FC06's
strict-fence guard; lowercase fields, PascalCase program/type, two-space record
indentation, one condition per `require` line, no compound conditions. No non-idiomatic
constructs found. Non-blocking wording observation: LIMITATIONS pascard "uncertainties"
calls strict `StartsAfter` "the conservative-for-the-beneficiary choice" — it is
conservative for the *contract* (least permissive to claimants); the sense is clear from
context, no correction demanded.

## 5. Class 4 — Honesty (blocking): no REJECT-grade finding; F-1 precision correction applies

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md / header:

- VERIFICATION.md pascard block (command, exit 0, `parsed-clean`, diagnostic) —
  **reproduced exactly** (C2). Not fake.
- LIMITATIONS pascard citations — all check out: PAS-13 DON'T (payload binding),
  PAS-15(5),(6),(8),(11),(12) gap numbering matches `sections/pascard.md`; lexer.mll:78
  exact (C7); preludeTypesSrc.ts:221-232 region correct (C5: `Finite{n:int}` :222,
  `isInclusive` :228); Phase 8 FC01 narrative 234-239 correct (C9); "no arithmetic
  operators on this surface" correct (PAS-15(11), only `>=` evidenced); "no integer
  redeemer predicate" correct (C12).
- SOURCE.md pascard section: artifact path exists; purpose spending matches source
  (`spend claim`); all provenance fields match catalogue-map.jsonl CC-0211 (C10).
  "Provenance verified by lane: yes" is a lane-behavior claim I cannot audit directly;
  the underlying provenance data is independently verified correct, which is what counts.
- Header derivation claims (raw-n reading, effective-bound one-tick subclass,
  infinite-bound rejection by the checked view, ValuePaidToAtLeast refusal rationale) —
  each verified against C5/C9 and the FC05 form's datum-recipient semantics. Honest and
  unusually precise.
- The one overstatement is the unqualified "never over-reject"/"strictly weaker"
  net-relation sentence — handled as F-1 (REVISE-grade per pilot precedent, not
  REJECT-grade: assumption disclosed in-derivation, nothing fabricated, nothing hidden).

## 6. Class 5 — License/provenance (blocking): one finding

Verified present and correct in the artifact header (.pascard:43-54): unit-id ✓,
corpus-row CC-0211 ✓, source-repo ✓, source-commit `9f1ee2edb7d8…` ✓, source-path ✓,
source-sha256 ✓ (C1), license Apache-2.0 ✓ (C4, pinned LICENSE; not GPL/AGPL — A8
clean), purpose ✓, base-commit `2c2700dcc…` ✓ (matches ask + coverage baseline_pin),
date ✓, lane present, `reviewer: queued` ✓ (correct: no prior round for this cell in
review-log.jsonl, C10; PAS-21.1 — never self-filled). SOURCE.md carries the same
provenance set (row id, repo, pin, path, sha256, license, base commit, date); its
per-language sections carry artifact paths. SOURCE.md has no `lane` field — same
convention as the accepted CU-112 SOURCE.md (lane lives in each artifact header);
observation, not a finding.

**F-2 (class 5, blocking, repairable; wave-systemic — controller reconciliation
acceptable in lieu of a per-artifact edit).** Header line 53 reads
`lane: w1-cc-0211-pascard`, but coverage.jsonl records this artifact's lane as
`w1-cu-211-pascard` (C10), and PAS-21.2 requires: "Lane ids are unit-based,
`wave-<unit-slug>-pascard`, matching coverage.jsonl; the pilot's CC-row-based
`pilot-cc-NNNN-pascard` header ids are retired (S-9)." The header id is CC-row-based —
the retired scheme, wave-prefixed. Evidence this is systemic, not this lane's error:
every W1 header sampled carries `w1-cc-NNNN-<lang>` (CU-001:54, CU-021, CU-042, all
five CU-211 languages) while every coverage row carries `w1-cu-NNN-<lang>` (C13); the
cardalog section reports the id was pinned verbatim by the (not-in-repo, unverifiable by
me) work order; T-17 already logged "lane-id scheme mismatch confirmed" as systemic; and
STATUS.md W1-prep item 2 assigns reconciliation "once at the wave integration gate".

**Exact correction:** either (a) revise lane changes .pascard:53 to
`lane: w1-cu-211-pascard` (matching coverage.jsonl per PAS-21.2), or (b) the controller
performs the documented wave-wide reconciliation at the integration gate (all 120 W1
headers + work-order template, or a recorded PAS-21.2 carve-out). The finding must not
persist silently; (b) resolves it without touching this artifact, and the reviewer has
no preference between the paths — but under the rubric as written the header data
currently mismatches the ledger, so it is listed as a finding of this review.

Non-blocking observation (no correction demanded): header `date: 2026-09-22` vs
SOURCE.md/coverage "2026-09-23" — the 09-22 date is the wave-pinned work-order value
(same in CU-001's header, C13/C15 shows authoring committed 09-23); SOURCE.md honestly
carries the actual date. Consistent wave convention, both dates honest.

## 7. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command, exit 0, mechanical state `parsed-clean`, and the
diagnostic `name: PebbleLinearVesting | params: [Context] | body: [require; require;
accept]`. Reproduced independently (C2) with identical exit and output. Coverage row
agrees (`parse_exit 0`, `parsed-clean`, `gate_verdict OK`, `state
mechanical-gate-passed`). Per the style-guide parse-gate note, route-register artifacts
are expected to parse — this one does; the clean parse is consistent with its sanctioned
route-register forms (§3), so the "parses clean but uses old-register forms" trap does
not apply: every form was judged by sanction, and all are attested in FC00-FC07 +
accepted pilot precedents, none exclusively pre-lock.

## 8. A6 determination — **a6_confirmed = true**

(a) Every locked-surface form the artifact uses is authority-sanctioned (§3: PAS-17
shell 2 with CU-112 precedent; guards verbatim FC01-claim:8 / FC06-port:23; record type
FC01-claim:3-6; header PAS-02; naming PAS-14). (b) There is no parse failure: the
mechanical gate exits 0 and the clean result is reproduced and logged (§7) — the
reproduction-and-logging clause is satisfied vacuously, and no `accepted-pending-route`
concession is needed. The artifact is route-clean and sanction-clean simultaneously.

## 9. Findings summary

| id | class | severity | summary | correction |
|---|---|---|---|---|
| F-1 | 1 (fidelity; class-4 precision dimension) | blocking, repairable | Net acceptance relation "strictly weaker … never over-reject" is stated unqualified; false on the hand-built `claimed < 0` datum class where the source accepts pre-start claims the artifact rejects. Assumption disclosed only parenthetically (header :11-13); LIMITATIONS bullet 6 omits the flip class that the cardalog sibling and the CU-042 pascard twin both record; PAS-19 forbids leaving a leg's direction implicit | Condition the net-relation sentence on `claimed >= 0` (drivers deploy `claimed: 0n`, e2e.ts:58/preprod.ts:50) and name the stronger-than-source negative-claimed class, in header .pascard:38-41 and LIMITATIONS pascard bullet 6 (exact text proposed in §2). Guards unchanged |
| F-2 | 5 (provenance) | blocking, repairable, wave-systemic | Header `lane: w1-cc-0211-pascard` ≠ coverage.jsonl `w1-cu-211-pascard`; PAS-21.2 retires CC-row-based header lane ids | (a) header line 53 → `lane: w1-cu-211-pascard`, or (b) controller's documented wave-integration-gate reconciliation (STATUS.md W1-prep item 2) covering all W1 headers |

**Verdict: REVISE** — round 1 of at most 2 (plan L-5). Both corrections are
documentation-precision edits; the policy code (two guards, record, shell) is correct as
spelled and must not be weakened or altered. Not REJECT: no fabricated or dishonest
evidence — the parse record reproduced exactly, every citation checked out, and the one
overstatement rests on a derivation assumption the artifact itself discloses.

## 10. What I did NOT check

- No build (`dune build`/`make` forbidden; the prebuilt `_build/install/default/bin/pascard`
  was present and reproduced VERIFICATION.md exactly, so no staleness finding arises).
- The W1 work-order text is not in the repo — the lanes' "pinned verbatim by the work
  order" claims (lane id, date) are unverifiable by me; F-2 is judged on repo state only.
- The translator's self-report: absent from the repo by design; not requested or
  reconstructed (bias control).
- The other four language artifacts of CU-211 (out of scope; sibling LIMITATIONS sections
  were read only as in-repo corroboration for F-1).
- No compile/UPLC/execution behavior beyond the named parse gate; no pebble runtime
  semantics beyond the pinned prelude type source (corpus read-only, never executed).
- Whether `Datum` decoding on the pre-lock route enforces the FC01 datum-shape rejections
  of Phase 8 :230-233 (that is route-implementation behavior, not artifact sanction).
- coverage/review-log entries for other W1 cells beyond the CU-211 rows and the CU-042
  precedent grep; concurrent w1-r1 reviewer dossiers were deliberately not read.

## 11. Evidence file hashes

See `SHA256SUMS` in this dossier (artifact, companions, corpus source + license +
prelude + offchain evidence, style authorities, registers/precedents, ledgers read).
