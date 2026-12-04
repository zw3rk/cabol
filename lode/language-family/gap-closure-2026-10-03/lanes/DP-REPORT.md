# D-P REPORT — pascard output-datum / continuation reads (gap-closure 2026-10-03)

Lane D-P, worktree `/Users/angerman/Projects/zw3rk/cabol-dp-gap01`, branch
`family/dp-gap01`, base `ac04a625e`. Work order `work-orders/WO-D-P.md` +
`work-orders/COMMON-LAWS.md`.

**Round 2 (2026-10-04): report-accuracy revision.** The round-1 review
(`lode/critical-review/gap-closure-w2/dp/REVIEW.md`, verdict REVISE) found
no implementation defects; both findings (and the two observations) are
addressed in §3.4 / §3.3 / §3.5 / §6 item 10 below. No code file changed
this round — §1's file list and commits below describe the round-1
implementation exactly as reviewed.

## 1. Summary

The pascard half of the **output-datum / continuation reads** gap class
(census `output-datum-continuation`: 72 pascard bullets,
`census-stage0.json`) is **narrowed** on the canonical v2 route: three new
dotted accessors extend the evidenced `Context.*` family as **predicate
operands** (never policies by themselves), and the flat-body vesting-ladder
continuation check is now expressible end to end:

- `Context.Tx.OutputDatum(<output>).Tag` — the inline datum's Constr tag,
  read as an Integer;
- `Context.Tx.OutputDatum(<output>).IntField(<field>)` — field `<field>`
  of the inline datum, decoded as an Integer;
- `Context.Tx.OutputDatum(<output>).BytesField(<field>)` — field
  `<field>` of the inline datum, decoded as bytes.

`<output>` is the zero-based index into `TxInfo.outputs` — a **direct
indexed read**, not a search: the FindOutput-style partial lookups stay
closed per the work order's design constraint 1. Per WO design constraint
2 and the D-S dependency finding (§6.1), the field reads are raw Constr
field reads whose types are declared inline by the accessor spelling
(`IntField` decodes Integer, `BytesField` decodes bytes); the shared datum
library (`src/family_datums/`, lane D-S) has **not** landed at dispatch
time (verified: `src/family_datums/` does not exist in this tree), so no
named-record datum-module access ships.

`Context.Redeemer.Sha256`/`.Message`, the R-P redeemer reads, the VP value
predicates, and every existing form are unchanged outside read-carrying
programs (spot-parse invariance, §3.4).

**Lowering route.** The reads lower through a new pascard-side CPS residual
(`src/pascard/output_datum.ml`, routed from `canonical_v2.check_typed` /
`compile_typed` ahead of the value-predicate scan) — the same posture as
the VP lane, whose module it reuses (`Value_predicates` is exposed within
the library; both live in pascard because the backend fragment module is
closed and `src/backend` is outside this lane's ACL). **No ACL amendment
was needed or taken**: every file written is inside the ACL.

**Commits**

| Commit | Content |
|---|---|
| `200dfe279` | pascard surface: parse (surface_bridge), typing (surface_resolve, pascore, surface_ast), D-P route lowering (output_datum.ml, canonical_v2 hooks), teaching-route refusals, exhaustiveness arms |
| `1927c71d3` | 29-case value-level suite (`test/pascard/test_output_datum_reads.ml`) |
| *(this round)* | report-accuracy corrections only (review findings 1–2 + observations): §3.4 corpus-presence claim fixed and closed with the 8-unit base-vs-HEAD corpus check; threshold-v2 base failure set corrected to {15, 16, 17, 18}; CU-207 stale baseline recorded as controller-side. No code change. |

Files touched: `src/pascard/{surface_ast,surface_ast.mli,surface_bridge,
surface_resolve,pascore,pascore.mli,canonical_v2,output_datum,v2_teaching,
v2_teaching_core,value_predicates}.ml*`, `src/pascard/dune`,
`test/pascard/dune`, `test/pascard/test_output_datum_reads.ml` (new),
`test/pascard/test_scalar_pkh_const.ml` (exhaustive-match arms only), and
this report.

## 2. Semantics table

| Form | Surface spelling | Argument types | Result type | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|---|
| Output selection + inline-datum demand | `Context.Tx.OutputDatum(<output>)` (with an accessor) | `<output>`: zero-based non-negative integer literal (the TxInfo.outputs index) | (operand source) | Walks ScriptContext → TxInfo (field 0) → outputs (field 2) → `<output>` tails + head → TxOut (Constr 0, tag-checked) → OutputDatum (field 2) → demands Constr 2 (inline). | Out-of-range output index: `tailList` builtin → **reject**. Non-Constr TxOut: `unConstrData` → **reject**. NoDatum (Constr 0) or hash-only (Constr 1): **named policy reject at the read** ("…has no inline datum to read…") — never a silent default. Wrong OutputDatum tag: same named reject. |
| Datum tag read | `…OutputDatum(<output>).Tag` | — | Integer | Binds the FstPair half of `UnConstrData` over the inline datum (the tag is already an integer in CPS). | Non-Constr datum: `unConstrData` → reject. **A Tag-only read pins the datum's exact Constr arity to 0**: a fielded datum hits the named shape reject. |
| Integer field read | `…OutputDatum(<output>).IntField(<field>)` | `<field>`: zero-based non-negative integer literal | Integer | `<field>` tails + head over the datum Constr fields, decoded with `UnIData`, bound into the consuming leg. | Short field list: `tailList` → reject. Long field list: **named shape reject** (exact-arity gate). Bytes payload: `unIData` → reject. |
| Bytes field read | `…OutputDatum(<output>).BytesField(<field>)` | `<field>`: zero-based non-negative integer literal | ByteArray (PaymentKeyHash-compatible) | Same walk, decoded with `UnBData`. | Same shape laws; integer payload: `unBData` → reject. |

**Datum ABI pinning (policy-visible, R-P's law at flat-body
granularity):** reading field `n` of output `o`'s datum pins that output's
datum Constr arity to EXACTLY (highest field index read for `o` anywhere
in the body) + 1 — the reads declare the ABI. A read only through `Tag`
pins arity 0 (the bare-label ABI). Short lists fail the `tailList`
builtin before the gate; long lists hit the named shape reject. Extra
fields **reject** (fail-closed).

**Consumption matrix (what types may appear where):**

| Predicate (all pre-existing; no new operators) | Bytes slot accepts | Integer slot accepts |
|---|---|---|
| `Context.Tx.SignedBy(…)` | literal / `const` / `Datum.<field>` / **`…OutputDatum(<output>).BytesField(<field>)`** | — |
| `Context.Validity.StartsAtOrAfter(…)` / `StartsAfter(…)` | — | literal / `Datum.<field>` / **`…OutputDatum(<output>).IntField(<field>)`** / **`…OutputDatum(<output>).Tag`** |
| `Context.Validity.StartsAtOrAfter(Datum.deadline)` (the datum-deadline special form) | — | supported (the Spending datum's `deadline` field) |
| `Context.Tx.ValuePaidToAtLeast(…, …)` | refused with output-datum operands (located `PASC-P5-E025` — the paid-sum walk is not wired on this route; §6.3) | refused likewise |
| `Context.Redeemer.Sha256(…)` | refused (located `PASC-P5-E010`; the preimage hashed IS the redeemer — unchanged R-P law, extended to output reads) | — |

- Validity fence semantics are the backend's law exactly: the effective
  lower endpoint (closure honored — an open lower bound reads `t+1`)
  compared `<=` (StartsAtOrAfter) / `<` (StartsAfter, equality rejects)
  against the read deadline; a non-finite lower bound rejects.
- **Placement / composition.** Reads lower as ONE pascard-side residual:
  a claimed program is a flat body of supported require guards ending in
  `accept`. Refused located (`PASC-P5-E025`): reads under `case` dispatch
  ("place the require at the program's top level"), paid legs, and the
  canonical-case-only families (redeemer reads, Message, Sha256,
  AuthoritySpent, MintsExactlyOne, CountUnique, the VP value family) —
  each refusal names the leg and the backend-seam finding. Spending-datum
  `Datum.<field>` operands DO compose (through the datum prologue), so the
  full vesting-ladder shape (`Datum.beneficiary` signs; the continuation
  output's deadline sits inside the validity window) is expressible.
- **Purpose**: Spending-only (located `PASC-P5-E013` otherwise) — the VP
  route's exact law; this route may decode the Spending datum envelope.
- A bare read as a policy is a parse-time located reject
  (`PASC-P5-E010`, "…is a typed read, not a policy by itself…") — the
  R-P no-Boolean-read law extended to output reads. Negative indices are
  parse-time located rejects (`PASC-P5-E010`); `PASC-P5-E025` guards the
  resolver defense-in-depth.

## 3. Test evidence

All commands serialized (`-j 1`, `DUNE_CACHE=enabled`,
`OUNIT_RUNNER=sequential` via the dune stanza).

1. **Lane suite, 29/29 green** —
   `DUNE_CACHE=enabled direnv exec . dune exec test/pascard/test_output_datum_reads.exe -j 1`:
   ```
   .............................
   Ran: 29 tests in: 0.45 seconds.
   OK
   ```
   Covers (a) PAS-17 shell-2 parse+compile for each accessor; (b)
   value-level semantics on concrete ScriptContext Data with inline-datum
   TxOuts: the escrow-ladder continuation (SignedBy from `BytesField(0)`,
   StartsAtOrAfter from `IntField(1)`) — matching-state accept, early
   deadline accept, wrong-signer reject, late-deadline reject, short-list
   `tailList` reject, long-list arity-gate reject, `unBData`/`unIData`
   type-mismatch rejects; NoDatum reject; hash-only reject; out-of-range
   output index reject; non-Constr TxOut `unConstrData` reject; wrong
   OutputDatum-tag named reject; `StartsAfter` boundary (equality
   rejects); Tag read accept/reject + fielded-datum-vs-Tag-only (arity-0
   gate); spending-datum + output-read mix accept/reject pair; (c) ten
   located diagnostics with CLI-probed `line:col` pins (IntField in a
   bytes slot `PASC-P5-E005` 5:31; bare require `PASC-P5-E010` 5:22;
   negative output index 5:55 and negative field index 5:70
   `PASC-P5-E010`; unknown context `PASC-P5-E002` 5:44; digest slot
   `PASC-P5-E010` 5:35; case placement `PASC-P5-E025` 8:5; paid-leg mix
   `PASC-P5-E025` 5:3; redeemer-field leg mix `PASC-P5-E025` 5:3;
   mid-accept hits the pre-existing `PASC-P5-E012` accept-placement gate
   at 7:3 before the route scan — the route's own flat-body placement
   rule is defense-in-depth behind it); (d) the prior `Sha256`
   accept/reject pair unchanged.

2. **Full build** — `DUNE_CACHE=enabled direnv exec . dune build -j 1` —
   **exit 0, clean.** Three rounds were needed to converge (documented in
   §6): the additive operand variants made exhaustive matches
   non-exhaustive in `value_predicates.ml` (operand-term + check arms,
   all refusing, located), `v2_teaching.ml` / `v2_teaching_core.ml`
   (teaching-route refusal arms), and
   `test/pascard/test_scalar_pkh_const.ml` (two matches joined to the
   existing refusal arms with the exact prior assertion text — no
   assertion weakened); `output_datum` was registered in
   `src/pascard/dune` (`modules` + `private_modules`, mirroring
   `value_predicates`).

3. **Pascard-scope tests** — `DUNE_CACHE=enabled direnv exec . dune test
   -j 1 test/pascard` — ran to completion; exit 1 from exactly three
   suite cases, each with base-commit evidence (clean `git archive
   ac04a625e` checkout in `/tmp/dp-base-check`, built with the shared
   dune cache, same harness):

   | Suite case | base `ac04a625e` | this tree |
   |---|---|---|
   | `flagship-envelope:5` "native artifact and sizes" | **FAIL** (rerun at base: `Ran: 16 … FAILED … Failures: 1`, same assertion) | FAIL |
   | `threshold-v2:15` "v2 size and cost envelopes" | **FAIL** (base fails `:15`, `:16`, `:17`, `:18` — `Ran: 19 … Failures: 4`; round-2 correction, the round-1 text omitted `:16` — this tree's set is a strict subset) | FAIL (`:15` only) |
   | `pascard-pc03-installed-api:0` "Lower and Pascard CMI digests match approved PC-03" | **PASS** (rerun at base: `Ran: 3 … OK`, exit 0) | FAIL — digest moved |

   **PC-03 (expected, recorded honestly):** the lane's interface growth
   (`pascore.mli`, `surface_ast.mli` — new operand/expression variants)
   moves the `Cabol_pascard` CMI CRC, so the pinned digest no longer
   matches. This is the documented R-P precedent: R-P's round moved the
   same pin, the controller deliberately re-pinned at merge
   (`e09c16cdf` "gap-closure(w1): deliberate PC-03 re-pin for the merged
   pascard interfaces (R-P directive)" — which is IN this lane's base),
   and the same deliberate re-pin is surfaced to the controller for this
   lane's merge. The lane does not touch the pins. The other two PC-03
   cases (installed source-client compile; old exhaustive matcher
   non-exhaustive) pass on this tree.

   **`flagship-envelope:5` / `threshold-v2:15`:** pre-existing size/cost
   envelope failures at `ac04a625e`, demonstrated by the base reruns
   above and untouched by this lane.

4. **Spot-parse invariance (additive-only law)** — `dune exec pascard --
   parse` at base and at this tree over the 10 route-register artifacts
   (FC00 port; FC01 port/claim/refund; FC02–FC07 ports) + the locked
   fixture. This tree: all 10 FC examples **exit 0**; the locked fixture
   **exit 1** (the recorded pre-lock baseline). Base: identical exits —
   the first base attempt was distorted by a blocked `.envrc` in the
   scratch checkout (direnv refused every command, so all exits were 1 —
   a harness artifact, not parse results); rebuilt and rerun with the
   worktree's allowed environment, the base run reproduces exactly the
   same exits as this tree. No artifact changed its parse outcome.

   **CU-corpus coverage (round-2 correction — the round-1 text here was
   false and is replaced).** The round-1 report claimed the CU corpus
   was absent from this lane's worktree at dispatch ("`ls` returns no
   matches"). That claim was wrong: `examples/corpus-idiomatic/` is
   git-tracked at this lane's own base — `git ls-tree -r ac04a625e --
   examples/corpus-idiomatic | wc -l` → 1232 tracked files, `ls
   examples/corpus-idiomatic/cardano-2026-08-29/ | wc -l` → 154 units on
   disk, `git status --short examples/` clean throughout the lane. The
   verification this report skipped is closed by an 8-unit base-vs-HEAD
   corpus spot-check through `dune exec pascard -- parse`, run first by
   the round-1 reviewer (dossier `lode/critical-review/gap-closure-w2/dp/REVIEW.md`
   §checks item 6) and re-run by this lane at round 2 with identical
   results (base checkout `/tmp/dp2-base`, shared dune cache): CU-001,
   CU-013, CU-017, CU-035, CU-048 exit 0 parsed-clean (names match
   baselines); CU-012 exit 1 `[PASC-P5-E010]` at 123:13 and CU-201 exit
   1 `[PASC-E2001]` at 36:39 (both match baselines exactly); CU-207
   exit 0 at base AND at HEAD (see the observation below). **base ≡ HEAD
   on all eight** — the lane changes no corpus artifact's route
   behavior.

   **CU-207 (observation, controller-owned, recorded only):** the unit's
   `VERIFICATION.md` baseline records pascard exit 1 (`[PASC-E2306]` at
   68:8), but `pascard parse` exits 0 (`name: GimbalabsHeliosFaucet`) at
   the lane's base `ac04a625e` AND at HEAD — the divergence predates the
   lane (the artifact header names `lane: w1-cu-207-pascard`,
   2026-09-22). Not a lane defect; the corpus baseline record for this
   unit needs a controller-side refresh. This lane touches no corpus
   record.

5. **Full-repo tests** — `DUNE_CACHE=enabled direnv exec . dune test -j 1`
   (full repo, log `/tmp/dp-full-test.log`) — ran to completion; exit 1
   from exactly 12 failing cases in six suites:

   | Suite | Failing cases | Base evidence |
   |---|---|---|
   | `constant provenance` (test/backend) | 6, 7 | R-P-documented pre-existing family; test/backend is outside this lane's diff surface (git diff touches only `src/pascard/`, `test/pascard/`) |
   | `CPS producer seams` (test/backend) | 0, 1, 10, 11, 12, 13 | same |
   | `flagship-envelope:5` (test/pascard) | 5 | demonstrated FAIL at base (item 3) |
   | `threshold-v2:15` (test/pascard) | 15 | demonstrated FAIL at base (item 3; base fails 15, 16, 17, 18 — round-2 correction) |
   | `pascard-pc03-installed-api:0` | 0 | passes at base; failure is the documented pin movement from this lane's interface growth (item 3) |
   | `test_blaster_theorem_keywords` (test/) | 2 | R-P-documented pre-existing family; outside this lane's diff surface |

   `driver-d2`/`driver-d3` green in this run. No suite that passes at
   base fails on this tree except the PC-03 pin case, whose movement is
   the interface growth itself (no new failing suite beyond the
   documented, controller-owned re-pin).

6. **Codegen-impact gates** (prudent — the lane adds a codegen route),
   both compared against the same base checkout:

   - `direnv exec . make test-golden-uplc` — exit 1 on both trees with
     **byte-identical failure output**: the single `FAIL always_accept -
     UPLC differs from golden` (a cabol-frontend golden; this lane
     writes no cabol code). `diff` of the sorted FAIL/PASS lines:
     identical.
   - `direnv exec . make compile-examples` — exit 1 on both trees with
     **identical failure sets**: 160 failures (`154 corpus-idiomatic` +
     `6 midnight` cabol examples), zero pascard rows in either set.
     `diff` of the sorted failure lines: identical.

7. **Gate logs**: `/tmp/dp-full-test.log`, `/tmp/dp-golden.log`,
   `/tmp/dp-base-golden.log`, `/tmp/dp-examples.log`,
   `/tmp/dp-base-examples.log`, `/tmp/dp-pin-before.txt`,
   `/tmp/dp-pin-after.txt`.

## 4. Fixture pin check

Before (`/tmp/dp-pin-before.txt`, recorded at dispatch before any edit)
and after (`/tmp/dp-pin-after.txt`) — `diff` empty, pins identical:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  test/family/locked_fc01/family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  test/family/locked_fc01/family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  test/family/locked_fc01/family_vesting_claim.clog
```

Route exits after the lane (expected exit-1 baseline on all five —
rejection of the locked surface is the recorded pre-lock route state):

```
exit=1 cabol    parse …
exit=1 pascard  parse …
exit=1 adabasic parse …
exit=1 karda    check …
exit=1 cardalog check …
```

## 5. GAP-class retirement claim

Census class **`output-datum-continuation`** (pascard 72 bullets,
`census-stage0.json`; GAP-ANALYSIS-2026-10-02 §1 class 4: "state-machine
contracts (escrow ladders, vesting continuations, order books) cannot
verify their own next state, so advancing arms key fail-closed after
their expressible prefix"). **Narrowed, not retired.** The unblocked
bullet shape is the value-reads-on-outputs family:

- continuation outputs' datum fields are readable (Integer/bytes/tag) and
  comparable against the validity fences — the escrow-ladder vesting
  pattern (`Datum.beneficiary` signs; the continuation output's deadline
  must sit inside the validity window) is expressible end to end, which
  is exactly WO-D-P design constraint 2's third bullet;
- fail-closed posture on the read (missing datum = policy failure at the
  read) matches PAS-19 rung (b).

Still open for this class on pascard (recorded honestly):

- reads **inside `case` arms** (the multi-arm state machine's advancing
  branch) — refused located; needs the backend fragment seam (the same
  finding VP recorded for its route);
- the **paid continuation leg** (`ValuePaidToAtLeast` with output-datum
  operands) and value/multi-asset reads on outputs — census class 1's
  territory, not wired on this route;
- named datum-module field access — waits on D-S (`src/family_datums/`);
- address/credential identity of the continuation output ("is this
  output at MY script?") — census class 3, untouched.

## 6. Uncertainties / findings

1. **D-S dependency (WO design constraint 2)**: `src/family_datums/` has
   not landed at dispatch time (verified absent in this tree). Per the
   work order the lane ships raw Constr field reads with inline declared
   field types (the accessor spelling declares the type) and records the
   dependency; nothing blocks on it. When D-S lands, named field access
   can extend the same accessor family additively.
2. **No ACL amendment**: the lowering needed no new backend combinator —
   the pascard-side CPS route (VP's posture) covers it. `Cps_builder` and
   the VP toolkit (`txinfo_fields`, `outputs_list`, `expect_constr`,
   `proj_field`, `un_constr`, the datum prologue, the purpose gate) were
   reused, not duplicated; `Value_predicates` has no `.mli`, so the reuse
   is intra-library and visible to review.
3. **Composition is the honest limitation**: reads lower as one
   pascard-side residual, so (a) case-arm placement and (b) every
   non-supported leg refuse located (`PASC-P5-E025`) rather than
   silently ignoring the read or falling through to a route that cannot
   decode it. The refusals name the backend fragment seam as the
   unblock. A flat vesting-ladder program — the corpus's dominant
   continuation shape (FC01 claim) — is fully expressible.
4. **Exact per-output datum arity is a design choice** (extra fields
   reject): the alternative — minimum-arity tolerance — mirrors R-P's
   recorded finding 5; the exact form is coherent (the reads declare the
   datum ABI) and strictly fail-closed, and is documented in §2.
5. **In-tree evaluator message fidelity** (as R-P): named reject strings
   ("pascard-output-datum: …") are baked into the emitted term; the
   in-tree reference evaluator renders policy rejects opaquely and names
   only the failing primitive for decode failures (`unConstrData` /
   `unIData` / `unBData` / `tailList`). Tests assert bare rejection
   where the evaluator is opaque and the primitive name where it is not.
6. **PC-03 pin movement**: the interface growth moves the
   `Cabol_pascard` CMI CRC; the pinned-digest case fails on this tree
   and passes at base. Deliberate controller re-pin at merge is the
   recorded procedure (R-P precedent, `e09c16cdf`). Surfaced, not
   self-fixed.
7. **Pre-existing breakage (demonstrated, not fixed)**:
   `flagship-envelope:5` and `threshold-v2:15` fail identically at base
   `ac04a625e` (clean base-checkout round-trip under the same harness).
   Per COMMON-LAWS this is recorded with base evidence and left
   untouched inside the lane.
8. **Design alternatives rejected**: (a) awaiting an ACL amendment to add
   a `with_output_datum_field` backend combinator — unnecessary given
   the VP precedent and would have blocked the lane on a ruling;
   (b) `OutputDatum(i).<record-field>` named access through declared
   records — deferred to D-S (the record belongs to the datum ABI, and
   shipping it now against a not-yet-landed shared datum library would
   bake in the wrong module boundary); (c) supporting the paid leg by
   copying VP's sum walks — real duplication for a census-class-1
   surface this lane does not own; refused located instead.
9. **Implementation rounds**: convergence took several serialized build
   rounds — a span/ident mixup in the bridge's span builder, paren
   imbalance in one walk and two test builders, `output_datum` missing
   from `src/pascard/dune`'s explicit module list, and the
   exhaustive-match arms above. All fixed before the value tests were
   written; the committed history is two commits (implementation, then
   tests), each with a green full build.
10. **Round-2 corrections (report-only; no code change)** — the round-1
    review (`lode/critical-review/gap-closure-w2/dp/REVIEW.md`, verdict
    REVISE) found no implementation defects; both findings are
    report-accuracy defects in this file, fixed per the controller
    rulings:
    - **(F1)** §3.4's claim that the CU corpus was absent from this
      worktree was false (the corpus is tracked at this lane's base —
      1232 files, 154 units on disk). §3.4 is rewritten to the true
      state and closed with the 8-unit base-vs-HEAD corpus check:
      run by the reviewer, re-run by this lane at round 2 — **base ≡
      HEAD on all eight**.
    - **(F2)** the threshold-v2 base failure set recorded in §3.3 was
      incomplete. Both the reviewer's base rerun and this lane's fresh
      round-2 base rerun show four failures: `:15` "v2 size and cost
      envelopes", `:16` "v2 CLI matrix", `:17` "DEF-H-08 eval signer
      default replaced", `:18` "DEF-H-08 compile --source routes by
      flag position" (`Ran: 19 … Failures: 4`; :16 is plausibly
      environment-sensitive per the reviewer). The material claim is
      unchanged and re-verified: this tree fails `:15` only, a strict
      subset. §3.3 and §3.5 corrected.
    - **(observation)** CU-207's `VERIFICATION.md` pascard baseline is
      stale relative to this lane's base (parse exits 0 at base and
      HEAD; the baseline says exit 1 / `PASC-E2306`) — controller-side
      corpus-record refresh, recorded in §3.4; this lane touches no
      corpus record.
    - **(observation, merge precondition, unchanged)** the PC-03 pin
      movement (item 6) stands: the controller must re-pin at merge
      exactly as for R-P (`e09c16cdf` precedent).
    Round-2 gate reruns, all serialized (`DUNE_CACHE=enabled`, `-j 1`,
    base checkout `/tmp/dp2-base`): full build exit 0;
    `test_output_datum_reads.exe` 29/29 OK; `dune test -j 1
    test/pascard` exit 1 from the same three cases (flagship-envelope:5,
    threshold-v2:15, pascard-pc03-installed-api:0); threshold-v2 base
    rerun `Ran: 19 … Failures: 4` (:15, :16, :17, :18); 8-unit corpus
    check base ≡ HEAD; fixture pins byte-identical before/after; five
    fixture route exits all exit 1 (the recorded pre-lock baseline).
    The golden-uplc / compile-examples base-vs-HEAD comparisons of §3.6
    item 6 are not re-run this round because the round-2 commit changes
    only this report — the code content is byte-identical to the
    reviewed round-1 tree.

## 7. REGISTER PROPOSAL

(controller applies; pascard register currently ends at PAS-22)

---

### PAS-23 — Typed output-datum reads: `Context.Tx.OutputDatum(<output>).Tag`, `.IntField(<field>)`, `.BytesField(<field>)`

**DO** — read a continuation output's **inline datum** as typed
**operands of existing predicates** through the dotted accessor family.
`<output>` is the zero-based index into `TxInfo.outputs` — a direct
indexed read; the FindOutput-style partial lookups stay closed. The
datum must be INLINE: a NoDatum or hash-only output is a policy failure
at the read, never a silent default. Zero-based **field** index within
the datum Constr.

DO (canonical v2 route, PAS-17 shell 2) — the escrow-ladder vesting
continuation:

```pascard
program ContinuationLadder;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).BytesField(0));
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(1));
  accept
end.
```

Sanctioned accessor list and slots (types must fit the slot):
`…OutputDatum(<output>).BytesField(<field>)` → signer slots (`SignedBy`);
`…OutputDatum(<output>).IntField(<field>)` and
`…OutputDatum(<output>).Tag` → validity deadlines
(`StartsAtOrAfter`/`StartsAfter`). Validity semantics keep the source's
strictness exactly (PAS-10/PAS-16): `StartsAfter` rejects equality.
Reading field `n` of an output's datum pins that output's datum Constr
arity to exactly the highest index read + 1; reading only `Tag` pins
arity 0. Extra and missing fields reject (fail-closed), as do a
non-Constr TxOut/datum and a payload of the wrong type.

**DON'T** — a bare read as a policy (`require Context.Tx.OutputDatum(0).Tag;`
— located type error), a read in a wrong-typed slot
(`SignedBy(…IntField(0))` — located type error), a read as a `Sha256`
digest, a read under `case` dispatch or mixed with the paid/redeemer
legs (located composition refusal — place the guards at the program's
top level), or shipping a hash-only continuation output and expecting
the read to resolve it (the read rejects; the off-chain side must carry
the datum inline). Named datum-module field access stays unattested
until the shared datum library lands — record it as a capability gap,
never spell it.

---

### PAS-15 amendment text (for the register row)

PAS-15(8) ("`Option`/`Some`/`None` and `FindOutput`-style partial
lookups") remains closed — searches stay unattested. Add to the row's
capability note: "since PAS-23, direct indexed output-datum reads
(`Context.Tx.OutputDatum(<output>)…`) are sanctioned; the
FindOutput-style partial lookups in this row are not." PAS-15(3) stays
closed (no `data variant` surface); the reads' inline type spellings
(`IntField`/`BytesField`/`Tag`) are the sanctioned alternative until the
datum library lands.
