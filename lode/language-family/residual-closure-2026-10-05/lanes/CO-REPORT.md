# R2 lane CO — cabol `IS [NOT] OMITTED` lowering (CBL-33 boundary (a))

Branch `family/co-res01` (worktree `cabol-co-res01`), branch point = the
R1-exit HEAD `fc599bb93`. Commits: `bd655c16a` (lowering + tests),
`0770111b9` (report + dispositions), `552ac8bb2` (QR-era gate test flipped
per controller ruling `dwfq-1805e798-1`; see ACL AMENDMENTS below). ACL
held: `src/cps/transform_expr.ml`, `test/test_features.ml`,
`test/test_call_cps.ml`, lane report + dispositions, plus the scoped
amendment of `test/test_qr_route_landing.ml` + its `test/dune` stanza
recorded below. The parser is **untouched** — the QR lane already landed
the `IS [NOT] OMITTED` word forms; this lane closes their compile gate.

## Verdict

**Shipped.** Boundary (a) is closed by a real lowering: `IF <field> IS
[NOT] OMITTED` now lowers to a Constr-tag presence probe on the field's
Data through the CPS substrate, with located fail-closed refusals on the
malformed shapes the probe cannot mean. Outcome: `shipped`.

## Root cause of the compile gate (base `fc599bb93`)

- Parse: `src/parser/parser.mly:2641-2667` — `IF x IS [NOT] OMITTED`
  desugars into the 88-level condition-name shape
  `CondIdentifier ("OMITTED", <id>)` (`CondNot` wrapper for the `NOT`
  form) because "the condition ADT has no omission constructor (src/common
  is outside this lane's ACL)".
- Gate: `src/cps/transform_expr.ml:2275` (the `CondIdentifier` arm) looked
  the condition name up in `ctx.condition_values` (declared 88-levels
  only) and fell into `src/cps/transform_expr.ml:2346-2347`
  `with Not_found -> Error.raise (UndefinedCondition (var_for_conditions,
  cond_name))`. `"OMITTED"` is never a declared 88-level in these
  programs, so every spelling died there — the CBL-33 boundary (a)
  fail-closed posture, and exactly what the QR lane's own comment pinned
  as temporary: "That is the honest posture while the locked-surface
  lowering lane is pending" (`parser.mly:2649-2656` at base).
- The `OPTIONAL` spelling itself has no ADT carrier — checked and dropped
  at parse (`src/parser/parser.mly:938-955` at base: "the clauses are
  checked for their exact spelling and dropped"), so the lowering keys on
  the *declared shape* of the field, not on the spelled `OPTIONAL`.

## The lowering (`src/cps/transform_expr.ml` at `bd655c16a`)

Dispatch (`:2293-2320`): the omission spelling (non-empty target, name
`OMITTED` case-insensitive) lowers the probe **unless the target variable
itself declares an 88-level condition named OMITTED** — per-variable,
because COBOL `X IS <cond-name>` reads X's own 88. The historical 88-level
lowering moved verbatim to `transform_condition_identifier` (`:2378`,
zero body change; verified by reading the moved block against
`git show fc599bb93`).

Probe (`transform_omitted_probe`, `:2452-2547`): the field resolves
through `Field_resolver.find_field_hierarchical`; root-depth resolutions
dispatch on `ctx.linkage_pieces` — TxInfo / Redeemer / the purpose-payload
groups are directly bound vars (`Linkage_role.explode_field_roots`), so the
probe reads the bound var's tag in place; the script-argument record itself
is refused. Deeper fields probe their `TSelect` chain (PlutusData branch).
*(R2 fix correction: the root-depth dispatch is now two-tier — REDEEMER and
TX-INFO refuse outright, the payload root answers the constant
NOT-omitted; the round-1 tag read was wrong on TAG≠0 payloads and
runtime-erroring on non-Constr redeemers. See the R2 FIX ROUND section.)*
The probe term is the `data-constr-tag` machinery:
`UnConstrData → FstPair → PEq 1` — `FstPair` of `unConstrData` is the tag
as a raw Integer (per the note at `transform.ml:5155-5158`), so no
`PUnIData` unwrap. Sourcemap: the probe sits under the statement-level
`TLocated` wrap (`transform.ml:1987-1990`) and the condition-level
`TLocated (cond.loc, …)` wrap (`transform_expr.ml:2168-2169`); fresh vars
land in `Utils.fresh_var_locs`. No special casing needed — the emission
test (`test_co_lock_form_emits_source_map`) proves `source_map_v3` comes
out populated for the LOCK-spelling contract.

### Semantics table (all cells CEK-verified, see tests)

*(R2 fix correction: the payload-root cells of this table are superseded —
the round-1 lowering probed the payload's own tag because the S-02A
preamble binds the UNWRAPPED payload; the reviewer demonstrated a present
TAG 1 payload answering "omitted". The corrected, post-fix semantics table
is in the R2 FIX ROUND section below. The nested-optional rows stand
unchanged.)*

| Source spelling | Field's runtime Data | Probe (`PEq tag 1`) | Program outcome |
|---|---|---|---|
| `IF x IS NOT OMITTED` | `Just p = Constr 0 [p]` | false → negated true | body runs (ACCEPT) |
| `IF x IS NOT OMITTED` | `Nothing = Constr 1 []` | true → negated false | REJECT BECAUSE branch |
| `IF x IS OMITTED` | `Just p` | false | REJECT BECAUSE branch |
| `IF x IS OMITTED` | `Nothing` | true | body runs (ACCEPT) |
| LOCK spelling on the S-02A spending payload | `Nothing` | — | the S-02A preamble fails the script (`"S-02A: Spending datum is not Just"`) **before** the body — fail-closed end to end, never silently answered |

Encoding authority: the locked fixture's own annotation
(`OPTIONAL = Nothing | Just VestingDatum`,
`test/family/locked_fc01/family_vesting_claim.cabol:38-43`) and
`src/kernel/sc_fixture.ml:73-86` (Spending `Constr 1 [TxOutRef, Nothing]`).

### Fail-closed refusals (located at the IF via `Utils.current_stmt_loc`)

*(R2 fix correction: this table omitted the REDEEMER and TX-INFO roots —
the round-1 shapes that accepted unsoundly; the corrected table is in the
R2 FIX ROUND section below.)*

| Malformed shape | Diagnostic |
|---|---|
| non-`USAGE DATA` field (e.g. `PAYMENT-KEY-HASH`) | `IS [NOT] OMITTED requires a USAGE DATA (optional datum) field; 'X' declares a different usage` |
| `OCCURS n TIMES` field | `… 'X' is declared OCCURS (a list, not an optional datum)` |
| `MAP-OF` field | `… 'X' is declared MAP-OF (a map, not an optional datum)` |
| the argument record itself | `… 'X' is the script-argument record Y itself and is always present` |
| name resolving to nothing | `UndefinedCondition (name, "OMITTED")` — the pre-lane refusal class, unchanged |

Every one of these was refused before the lane too (as a bare
`UndefinedCondition`); the refusals got sharper, nothing got silently
accepted. Additive-only holds: programs that parsed keep their parse
shapes (parser untouched); programs that compiled keep their terms (the
88-level path is byte-identical; the dispatch only reroutes the
`"OMITTED"` spelling, which previously never compiled).

## Value-level tests (all run in this session, all green)

`test/test_features.ml` (structural + located, 40/40 OK):

- `test_co_omitted_probe_lowers_constr_tag_check` — adding the
  `IS NOT OMITTED` IF adds exactly one `UnConstrData` + one `FstPair` to
  the term (diff against the same contract without the IF, so the S-02A
  preamble's own probes don't blur the count).
- `test_co_omitted_wrong_usage_located_refusal` (SIGNATORY,
  PAYMENT-KEY-HASH) — refusal message + exact IF line (27).
- `test_co_omitted_occurs_located_refusal` (BAG, `OCCURS 3 TIMES`).
- `test_co_omitted_record_itself_located_refusal` (SCRIPT-CONTEXT).
- `test_co_omitted_unknown_name_undefined_condition` — refusal class
  preserved, names the variable and the omission spelling.
- `test_co_declared_88_omitted_keeps_condition_name_path` — with
  `88 OMITTED` declared on WS-FLAG, `IF WS-FLAG IS OMITTED` contributes
  **no** probe (UnConstrData count identical with/without the IF) while
  `IF VESTING-DATUM IS NOT OMITTED` still probes in the same program.

`test/test_call_cps.ml` (full pipeline → reference CEK on concrete V3
fixtures, 196/196 OK):

- `test_co_omitted_nested_window_presence_semantics` — locked-fixture
  spending shape with a second optional (CLAIM-WINDOW) nested INSIDE the
  payload: `IS NOT OMITTED` accepts on `Constr 0 [Constr 0 [B; window]]`,
  rejects on window = `Constr 1 []`.
- `test_co_omitted_nested_window_inverted_semantics` — `IS OMITTED`:
  accepts on Nothing, rejects on Just. Four truth-table cells, all real
  evaluations (`xr_expect_accept` / `xr_expect_reject`; an evaluator gap
  fails the test — never counted as a rejection).
- `test_co_lock_form_omission_gate_semantics` — the LOCK spelling on the
  top-level payload: Just → ACCEPT; Nothing → the S-02A preamble's
  fail-closed `TError` rejects the script before the body.
- `test_co_lock_form_emits_source_map` — `emit_source_map = true` yields a
  populated `source_map_v3` artifact alongside the UPLC.

Real tails:

```
$ dune exec -- test/test_features.exe
Ran: 40 tests in: 0.13 seconds.
OK
$ dune exec -- test/test_call_cps.exe
Ran: 196 tests in: 0.23 seconds.
OK
$ dune exec -- test/test_qr_route_landing.exe          # after the ruling flip
Ran: 26 tests in: 0.13 seconds.
OK
```

The flipped QR tests were also each verified individually
(`-only-test "qr-route-landing:7|8|9"` → `OK: Cases: 26 Skip: 25` each).

## Fixture pin check (COMMON-LAWS)

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— byte-identical before (`/tmp/co-pins-before.txt`, recorded at lane start)
and after:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

Five route exits before and after (serialized `dune exec -- <cli> <route>
<fixture>`): cabol/pascard/adabasic `parse`, karda/cardalog `check` —
**exit 0 × 5 before, exit 0 × 5 after**, logs identical.

## Full-suite failure-set gate

Serialized `DUNE_CACHE=enabled direnv exec . dune test -j 1`, three runs
(`/tmp/co-fulltest-run{1,2,3}.log`), honest before/after:

- **Runs 1–2 (lowering landed, QR test not yet flipped):** the failure
  sets are **identical** across the two runs — deterministic, no flakes.
  18 signatures: the 17 recorded in
  `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`
  (all present, no change in kind) **plus exactly one new signature**:
  `qr-route-landing:7:OMITTED condition fails closed at compile.` —
  `test_omitted_condition_fails_closed_at_compile`
  (`test/test_qr_route_landing.ml:263-294` at base), the QR lane's own
  assertion of the gate this work order orders closed ("until the
  locked-surface lowering lane gives it real semantics",
  `test_qr_route_landing.ml:291-294` at base; same posture named at
  `parser.mly:2656`). That file was outside this lane's ACL, so the lane
  escalated rather than touching it.
- **Controller ruling `dwfq-1805e798-1` (2026-10-08):** confirmed the
  flip, with a scoped, additive ACL amendment (see ACL AMENDMENTS below).
- **Run 3 (after flip, commit `552ac8bb2`):** the failure set is **exactly
  the 17 recorded base signatures** — computed diff: 17/17 present,
  `NEW signatures: NONE`, none missing. `dune test` exits nonzero only
  because the 17 recorded base failures are present — the same posture as
  the campaign base. Flake discrimination: runs 1–2 were identical, and
  run 3's set equals the stage-0 record that runs 1–2 also reproduced; no
  signature varied across any run.

## ACL AMENDMENTS (ruling `dwfq-1805e798-1`, 2026-10-08)

The controller amended this lane's ACL, scoped and additive, for exactly
one purpose — flipping the QR-era gate assertion to the lowered posture:

1. `test/test_qr_route_landing.ml` — `test_omitted_condition_fails_closed_at_compile`
   replaced (not weakened) by three tests carrying the flipped posture at
   this file's value-level bar:
   - `test_omitted_condition_lowers_presence_probe` — both spellings
     lower; the `IS OMITTED` IF adds exactly one `UnConstrData` +
     `FstPair` probe (diff against the same contract without the IF);
   - `test_omitted_condition_concrete_datum_semantics` — the truth table
     through the reference CEK on concrete spending fixtures (nested
     optional CLAIM-WINDOW: both spellings × present/absent; payload
     level / LOCK spelling: Just accepts, Nothing fails closed in the
     S-02A preamble — recorded as the preamble's cell, not faked as a
     probe result);
   - `test_omitted_condition_malformed_shapes_stay_located` — the
     record-itself and unknown-name refusals keep their classes.
   No other assertion in the file was touched (26 tests, was 24).
2. `test/dune` — one library added to this test's stanza only
   (`cabol_backend`, the reference CEK's home), with a comment citing the
   ruling.

The ruling also directed: do NOT take the recorded-gap option — the gate
is closed by design and the test follows the surface.

## Route sweep

```
$ python3 scripts/test/family/route_sweep.py --langs cabol --out /tmp/co-route-sweep-cabol.jsonl
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  cabol     HOLD 154  IMPROVE   0  REGRESS   0
```

0 REGRESS. (No IMPROVE is expected: the lane is compile-level; parse
routes are untouched.)

## Uncertainties / findings

1. **`OCCURS DYNAMIC` is invisible at CPS.** The `occurs` ADT carries a
   fixed bound only; the dynamic form is carried as "no fixed bound" —
   i.e. `occurs = None`, indistinguishable from no OCCURS clause
   (`parser.mly:930-938` at base, comment verbatim). The compile-time
   OCCURS refusal therefore catches `OCCURS n TIMES` only. An omission
   test spelled on an `OCCURS DYNAMIC` datum field compiles and **fails
   closed at runtime** (`unConstrData` applied to a list value errors the
   script — it cannot silently answer). Closing this fully needs a
   `src/common` ADT carrier (outside this lane's ACL); the register DON'T
   below pins the discipline in the meantime.
2. **The OPTIONAL spelling still has no carrier.** The probe keys on the
   declared shape (plain `USAGE DATA` LINKAGE field), not on the spelled
   `OPTIONAL`; the tag read is runtime-honest for any declared shape — a
   program that omits-tests a non-Maybe `USAGE DATA` field gets the tag
   its actual datum carries. Register DO/DON'T spell the intended use.
3. **Top-level spending payload vs nested optionals.** Under
   `SCRIPT-PURPOSE. SPENDING`, the S-02A preamble consumes the Maybe
   wrapper and requires Just (`transform.ml:5459-5474`), binding the
   payload to the datum root. So the LOCK spelling's own gate is: Just →
   body (probe answers present), Nothing → script fails closed in the
   preamble. The probe is *fully evaluated* — both spellings × both shapes
   — for optionals nested inside the payload (CLAIM-WINDOW), and for any
   field whose resolution yields a raw Data chain. This is recorded
   honestly rather than dressed up as one mechanism doing all the work.
   *(R2 fix correction: this uncertainty told the wrapper mechanics but
   never the consequence — the round-1 tag read on the unwrapped payload
   answered a present TAG 1 payload "omitted" and errored at runtime on
   non-Constr redeemers. The consequence and the fix are stated in the R2
   FIX ROUND section below.)*
4. **Stale QR assertion — resolved by ruling.** Runs 1–2 carried the one
   new signature `qr-route-landing:7` (deterministic; the QR lane's own
   assertion of the gate this WO orders closed, in a file then outside
   this lane's ACL). Escalated with full evidence; controller ruling
   `dwfq-1805e798-1` confirmed the flip and amended the ACL (see ACL
   AMENDMENTS above). After the flip (commit `552ac8bb2`), run 3 shows
   exactly the 17 base signatures and no new one.

## REGISTER PROPOSAL

Amendment to the **CBL-33** row in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned; boundary (a) first sentence replaced, level-family
sentence kept, DON'T extended):

> (a) **the omission check is lowered — spell it on a plain datum field** —
> `IF <field> IS [NOT] OMITTED` (field: a LINKAGE `USAGE DATA` entry with
> no OCCURS and no MAP-OF, not the argument record; a field's own
> declared 88-levels win over the omission reading) lowers to the Maybe
> Constr-tag presence probe — `Nothing = Constr 1 []` is omitted,
> `Just = Constr 0 [payload]` present (LOCK:40's OPTIONAL pairing).
> Under `SCRIPT-PURPOSE. SPENDING` the top-level payload's presence is
> enforced by the S-02A preamble (Nothing fails the script before the
> body); the probe is fully evaluated for optionals nested inside the
> payload. Malformed shapes refuse, located at the IF: non-`USAGE DATA`
> field, `OCCURS n TIMES` field, `MAP-OF` field, the script-context
> record itself; an unknown name keeps the UndefinedCondition refusal.
> `OCCURS DYNAMIC` is indistinguishable at CPS (the occurs ADT carries no
> carrier for the dynamic form) and fails closed at runtime — never spell
> an omission test on an OCCURS field. Never work around the check with a
> condition-name or a sentinel (a declared 88 `OMITTED` keeps its
> condition-name meaning for its own variable). The level-number family
> must stay internally consistent (01/02/03/04 or 01/05/10/15 — a mixed
> record like a 04 group with a 05 child is refused with PARSE-041 rather
> than accepted with a re-nested tree);

DO (nested optional — the fully-evaluated probe; LOCK:40-43 shape
extended):

```cobol
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA. *> inputs …
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG 1.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
                04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
                04 CLAIM-WINDOW USAGE DATA TAG 0 OPTIONAL.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           IF CLAIM-WINDOW IS NOT OMITTED
               ACCEPT
           ELSE
               REJECT BECAUSE "CLAIM WINDOW OMITTED"
           END-IF.
```

DON'T: `IF SIGNATORY IS OMITTED …` on a `PAYMENT-KEY-HASH` field
(usage refusal, located); `IF SCRIPT-CONTEXT IS OMITTED …` (the argument
record is always present); an omission test on an `OCCURS` (or
`OCCURS DYNAMIC`) datum field (fails closed on-chain instead of
answering); spelling the check as a declared 88-level or sentinel compare
to dodge the probe; mix level families inside one record (PARSE-041).

## Dispositions

`CO-dispositions.json` is an empty array: the work order names no corpus
rows; the lane's terminal state is this capability record (boundary (a)
shipped) plus the controller-owned follow-ups recorded above.

## R2 FIX ROUND — corrections per the round-1 review (2026-10-08)

The round-1 review (`lode/critical-review/residual-closure-r2/co/REVIEW.md`,
verdict **REVISE**) demonstrated one substantive correctness defect at the
root-depth edge plus matching honesty gaps. The round-1 text above is kept
as written; pointers mark what this section supersedes. Fix commit:
`68eec5598` (code + tests), plus the report commit you are reading. No new
ACL: `src/cps/transform_expr.ml`, `test/test_features.ml`,
`test/test_call_cps.ml` (WO ACL), `test/test_qr_route_landing.ml` (within
the recorded ruling `dwfq-1805e798-1` amendment scope; its `test/dune`
stanza needed no change). Parser untouched.

### F1 (HIGH, correctness) — the root-depth probe read the wrong data's tag

**Mechanism (round-1 state).** `transform_omitted_probe`'s root-depth arm
(`src/cps/transform_expr.ml` at round-1 HEAD `52dbfcf93`,
`Some { field_path = []; _ }`) probed `TVar param_name` for **all three**
exploded roots (`pieces.txinfo`, `pieces.redeemer`, `pieces.datum`). Two of
them hold no Maybe wrapper at body time:

- **SPENDING payload root**: the S-02A preamble
  (`src/cps/transform.ml:5450-5465`) validates the Maybe Just tag
  (`~tag:P.Maybe.just_tag`, rejecting `"S-02A: Spending datum is not
  Just"` at `:5461`) and binds **field 0 of the Just — the unwrapped
  payload —** to the datum root (`~fields:[(0, datum_var)]`,
  `src/cps/transform.ml:5464`). The round-1 probe therefore read the
  **payload's own Constr tag**: right only because the locked fixture
  declares `TAG 0`
  (`test/family/locked_fc01/family_vesting_claim.cabol:38-39`).
- **REDEEMER**: an always-present script argument holding arbitrary user
  Data (no preamble constrains its shape).

**Consequence (reviewer-demonstrated through the full pipeline into the
reference CEK; the cause, not just the numbers).** Because the probe
compared the payload's/argument's own tag to 1:

- a `TAG 1` payload root (a PRESENT datum) made `IF VESTING-DATUM IS NOT
  OMITTED … ELSE REJECT` take the REJECT branch — a present datum answered
  "omitted", silently wrong;
- `IF REDEEMER IS NOT OMITTED` with a perfectly valid Maybe-shaped
  redeemer (`Constr 1 [I 7]`) answered "omitted" on an always-present
  argument;
- the same spelling with an integer redeemer (`I 5`) errored at runtime
  (`unConstrData: expected Constr Data`) on a compile-accepted program;
- `IF TX-INFO IS NOT OMITTED` read the TxInfo constr tag and answered
  whatever that tag happened to be.

All of these shapes were compile-refused pre-lane (`UndefinedCondition`,
base `src/cps/transform_expr.ml:2346-2347`); round 1 accepted them and
answered wrongly or errored. The lane's own round-1 CEK tests could not
see any of it: the fixture payload is `TAG 0`, where wrapper-read and
payload-tag-read are observationally identical.

**Fix (two-tier, `68eec5598`).**

- **REDEEMER and TX-INFO roots refuse outright**, reusing the located
  "always present" refusal class (`transform_omitted_probe`'s root-depth
  arm): no preamble pins their shape to the Maybe convention, so a
  constant answer could be silently true or silently false — the class
  the campaign bar forbids. Omission tests on them are compile-refused
  again (the pre-lane posture), now with a named law instead of a bare
  `UndefinedCondition`.
- **The SPENDING payload root answers the constant NOT-omitted**
  (`mk_value (VBool false)`; the NOT spelling negates at the existing
  `CondNot` arm). Choice justified: its presence IS preamble-enforced —
  the S-02A Just gate fails the script before any body statement runs, so
  reaching the body *proves* the payload present and the constant is a
  true answer, not a guessed one; refusing it would retract the CBL-33
  LOCK form (`IF VESTING-DATUM IS NOT OMITTED` — the register's DO
  example and the locked surface's spelling), which is the capability
  this WO orders shipped. It also removes a latent round-1 hazard: the
  non-Spending purposes never bind this root's name as a CPS var at all
  (they bind literal names — CURRENT-POLICY-ID `transform.ml:5487`,
  CURRENT-CERTIFICATE `:5503`, CURRENT-STAKE-CRED, CURRENT-VOTER,
  CURRENT-PROPOSAL `:5556`) — the round-1 tag probe would have referenced
  an unbound var there; the constant never dereferences the root.

**Value-level edge tests added (the reviewer's cases verbatim, all
individually run).**

- `test_co_root_payload_tag_independent_semantics`
  (`test/test_call_cps.ml`): TAG 1 payload (present) × both spellings —
  `IS NOT OMITTED` ACCEPTs (round 1 REJECTed exactly this present datum),
  `IS OMITTED` REJECTs; plus the TAG 0 inverted spelling pinning the
  canonical shape's constant. Real reference-CEK evaluations.
- `test_co_root_redeemer_refuses_before_runtime`
  (`test/test_call_cps.ml`): `Constr 1 [I 7]` and `I 5` redeemers are
  compile-refused with the located always-present message — the evaluator
  never runs, so neither the wrong answer nor the `unConstrData` runtime
  error can occur (asserted: the outcome is `compile_failed`, not a
  runtime verdict).
- `test_co_omitted_txinfo_root_located_refusal` /
  `test_co_omitted_redeemer_root_located_refusal`
  (`test/test_features.ml`): refusals carry the exact IF line (27) and
  name the root argument.
- `test/test_qr_route_landing.ml` (amendment scope): the probe-count
  test's linkage was itself an unsound round-1 shape — it declared
  VESTING-DATUM as the sole 02 of SCRIPT-CONTEXT, i.e. positionally the
  TX-INFO slot. The linkage now declares the spending shape; counts run
  on the nested CLAIM-WINDOW (the fully-evaluated class) and pin the
  payload root's IF adding **zero** probes (the constant's structural
  signature); the malformed-shapes test asserts both root refusals. The
  existing nested-optional truth table stays green, unchanged.

### F2 (MEDIUM, honesty) — corrected semantics record (supersedes the round-1 table above)

What actually executes after the fix:

| Omission test spelled on | Runtime situation | What executes | Outcome |
|---|---|---|---|
| an optional nested inside the payload (e.g. CLAIM-WINDOW), or any deeper field resolving to a Data chain | `Just p = Constr 0 [p]` | the presence probe `UnConstrData → FstPair → PEq 1` on the wrapper | `IS NOT OMITTED` → ACCEPT; `IS OMITTED` → REJECT |
| same | `Nothing = Constr 1 []` | the same probe | `IS NOT OMITTED` → REJECT; `IS OMITTED` → ACCEPT |
| the SPENDING payload root (the LOCK spelling) | body only ever runs with the payload present — the S-02A preamble requires Just (`transform.ml:5460-5461`) and binds the unwrapped payload (`:5464`); Nothing fails the script before the body | **no probe** — the constant NOT-omitted, tag-independent | `IS NOT OMITTED` → ACCEPT (true whatever tag the payload carries — `test_co_root_payload_tag_independent_semantics`); `IS OMITTED` → REJECT; a Nothing payload → script fails closed in the preamble (`"S-02A: Spending datum is not Just"`), never silently answered |
| the REDEEMER root | arbitrary user Data (integer, Constr-1, …), always present | compile refusal, located at the IF | `… 'REDEEMER' is the script context's redeemer argument, which is always present and carries no optional wrapper` |
| the TX-INFO root | always-present TxInfo constr | compile refusal, located at the IF | `… 'TX-INFO' is the script context's tx-info argument, which is always present and carries no optional wrapper` |
| the argument record (the 01) | always present | compile refusal (round-1 law, unchanged) | `… 'X' is the script-argument record Y itself and is always present` |
| a name resolving to nothing | — | `UndefinedCondition (name, "OMITTED")` (pre-lane class, unchanged) | located diagnostic |

The round-1 fail-closed refusals table above omitted the REDEEMER and
TX-INFO rows entirely — those were exactly the rows' unsound accept-shapes;
they are refusal rows now. Round-1 uncertainty 3 described the wrapper
mechanics but never the wrong-answer/runtime-error consequence; the
consequence and its mechanism are stated in F1 above (the L2A precedent:
name the cause, not just the numbers).

### F3 (LOW) — qr evaluator mapping hardened (was: disclosed only)

Round 1's `qr_omission_eval` mapped
`Eval_reference.Unsupported msg → Qr_reject msg`, so an evaluator gap
could in principle pass a reject-cell without a real rejection (mitigated
by the paired accept-cells and by `xr_expect_reject` in
`test/test_call_cps.ml` failing on Unsupported). The qr file was touched
this round within the amendment scope, so it now carries the xr
convention: `Qr_unsupported` is its own outcome and fails both
`qr_expect_accept` and `qr_expect_reject`. All 26 qr cells still pass, so
no cell's verdict depended on the folded mapping.

### F4 (NOTE) — the compile-refused → runtime-error conversion class, recorded

Round 1's admitted `OCCURS DYNAMIC` corner (uncertainty 1: the omission
test compiles and fails closed at runtime — `unConstrData` on a list) is
the same conversion class the reviewer flagged for F1's integer-redeemer
case (compile-refused pre-lane → runtime error post-lane). Disposition:
the OCCURS DYNAMIC runtime-fail-closed corner remains open (closing it
needs a `src/common` ADT carrier for the dynamic form, outside this lane's
ACL; the register DON'T pins the discipline); the REDEEMER/TX-INFO/payload
corners of the class are closed outright by the two-tier fix (compile
refusal / preamble-enforced constant). Both are named in the corrected
DON'T below.

### Fix-round gates

- Three scoped suites at `68eec5598`, each new/changed test also run
  individually (`-only-test`, Skip counts confirm exactly the targeted
  case ran): `test_call_cps.exe` **198/198 OK** (was 196; +2),
  `test_features.exe` **42/42 OK** (was 40; +2), `test_qr_route_landing.exe`
  **26/26 OK** (cells extended inside the existing flip tests; count
  unchanged).
- Full-suite failure-set gate (serialized
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`, run logs
  `/tmp/co-r2-fix-fulltest-run{1,2}.log`): run 1 extracted **19
  signatures: the 17 base signatures (0 missing) plus two extras** —
  `Equivalence Tests:3:vesting_equivalence` (an Aiken-oracle mismatch on
  a random QCheck scenario, CABOL matching the oracle) and
  `reg-c07-lexer-columns:16` (a preprocessed PARSE-004 location read
  0 instead of 9). **Rerun discrimination (the ask's one rerun):** both
  suites pass standalone under the direnv environment immediately after
  (`reg_C07_lexer_columns.exe` 17/17 OK, `test_equivalence.exe` 15/15
  OK — no pluc/tool path issues), and the full-gate rerun (run 2, same
  command) extracted **exactly the 17 base signatures — 0 NEW, 0
  missing** (`diff` of run1/run2 sets: exactly those two lines gone).
  Neither suite touches the omission lowering; both extras are the
  known host-load flake class (subprocess/tool interactions under the
  serialized --force rebuild), discriminated and not caused by this
  diff. The gate's verdict: **17/17 base, 0 NEW**.
- Route sweep
  (`python3 scripts/test/family/route_sweep.py --langs cabol --out
  /tmp/co-r2-fix-sweep.jsonl`): `sweep: 154 rows  HOLD 154  IMPROVE 0
  REGRESS 0` — 0 REGRESS (compile-level lane; parse routes untouched,
  as in round 1).
- Fixture pins byte-identical before/after
  (`shasum -a 256 …` before `/tmp/co-r2-pins-before.txt` vs after
  `/tmp/co-r2-pins-after.txt`: empty diff; all five digests equal the
  round-1 table above). Five locked routes exit 0 ×5 before and after
  (cabol/pascard/adabasic `parse`, karda/cardalog `check`, each on its
  own locked fixture; logs `/tmp/co-r2-route-{before,after}-*.log`).

### REGISTER PROPOSAL (corrected — supersedes the round-1 text above; controller applies as the amendment to CBL-33)

Amendment to the **CBL-33** row in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned; boundary (a) first sentence replaced, level-family
sentence kept, DON'T extended — the R2 fix corrections applied):

> (a) **the omission check is lowered — spell it on a plain optional
> datum field** — `IF <field> IS [NOT] OMITTED` (a field's own declared
> 88-levels win over the omission reading). An optional nested inside
> the payload — or any deeper field resolving to a Data chain — lowers
> to the Maybe Constr-tag presence probe: `Nothing = Constr 1 []` is
> omitted, `Just = Constr 0 [payload]` present (LOCK:38-39's OPTIONAL
> pairing). The SPENDING payload root itself is preamble-enforced
> present (the S-02A preamble requires Just — Nothing fails the script
> before the body — and binds the unwrapped payload), so its omission
> test answers the constant NOT-omitted and emits no probe; the answer
> never depends on the payload's own tag. The REDEEMER, TX-INFO, and
> script-argument-record roots refuse outright, located at the IF —
> always-present script arguments whose shape nothing pins to the Maybe
> convention, where a constant answer could be silently true or
> silently false. Malformed leaf shapes refuse, located at the IF:
> non-`USAGE DATA` field, `OCCURS n TIMES` field, `MAP-OF` field; an
> unknown name keeps the UndefinedCondition refusal. `OCCURS DYNAMIC`
> is indistinguishable at CPS (the occurs ADT carries no dynamic form)
> and such a test fails closed at runtime — never spell an omission
> test on an OCCURS field. Never work around the check with a
> condition-name or a sentinel (a declared 88 `OMITTED` keeps its
> condition-name meaning for its own variable). The level-number family
> must stay internally consistent (01/02/03/04 or 01/05/10/15 — a mixed
> record like a 04 group with a 05 child is refused with PARSE-041
> rather than accepted with a re-nested tree);

DO (unchanged from round 1 — the fully-evaluated nested optional;
LOCK:38-43 shape extended):

```cobol
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA. *> inputs …
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG 1.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
                04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
                04 CLAIM-WINDOW USAGE DATA TAG 0 OPTIONAL.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           IF CLAIM-WINDOW IS NOT OMITTED
               ACCEPT
           ELSE
               REJECT BECAUSE "CLAIM WINDOW OMITTED"
           END-IF.
```

DON'T: `IF SIGNATORY IS OMITTED …` on a `PAYMENT-KEY-HASH` field
(usage refusal, located); `IF SCRIPT-CONTEXT IS OMITTED …` (the argument
record is always present); `IF REDEEMER IS [NOT] OMITTED` or
`IF TX-INFO IS [NOT] OMITTED` (compile refusal — always-present argument
roots; round 1 briefly compiled these and answered wrongly or errored at
runtime: the same compile-refused→runtime-error conversion class as the
OCCURS DYNAMIC corner below); an omission test on an `OCCURS` (or
`OCCURS DYNAMIC`) datum field (fails closed on-chain instead of
answering); spelling the check as a declared 88-level or sentinel compare
to dodge the probe; mix level families inside one record (PARSE-041).
