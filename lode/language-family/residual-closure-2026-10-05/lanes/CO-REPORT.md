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
