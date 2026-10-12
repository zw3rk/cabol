## Progress

Status: DONE
All four milestones done. M4: count folds, ground not/1,
library fingerprint (17 M4 tests). Full lane suite green
(67 exes, 0 failures); baseline 140/14; report 98 lines.

# EP-F1 report — CardaLog as a compiler with a standard library

Branch `family/ep-cardalog-lib`. Lane test command:
`OUNIT_RUNNER=sequential timeout 3600 dune build -j 1 @test/cardalog/runtest --force`.

## Baseline (base behaviour; first session added modules only, checker untouched)

`cardalog check` on the locked fixture: exit 0. Corpus 154 files: 140
accepted, 14 refused with `CLOG-LC2-E-PARSE` (CU-018, CU-023, CU-039,
CU-169, CU-170, CU-171, CU-172, CU-174, CU-175, CU-176, CU-181, CU-182,
CU-183, CU-204). Re-checked after every milestone (script in /tmp).

## M1 — Library files and declarations

Done. `cardano_plutus_v3.clog` (V3 schema, six script-info shapes,
maybe, 4 scalars, 23 relations) + `vesting_datum_v1.clog`, embedded
at build time; `use_module` resolves sibling-first, then embedded.
The checker reads it all; `imported_relations`/`schema_constructors`
deleted. Purpose forms check per shape; cross-purpose refused
(`CLOG-E3101`). Undeclared (ctor, arity) keeps inference at `check`.
Changed assertion: route "unattested purpose constructor" is now
"minting purpose constructor" + "minting purpose wrong arity".

## M2 — General lowering

Done. `check_program_typed` returns clauses with resolved types, modes,
determinism (`Locked_typed`); entry patterns resolve declared constructors
to indices, undeclared stays `P_unresolved`. `Locked_lower` lowers each
clause to a boolean CPS term: head decode from the declarations (exact
tag+arity, mismatch is false), semidet goals as tests/binds, collection
goals as membership (bound) or bounded search (unbound) via fix/lambda
walks with `unListData`, helpers inlined (freshened, no recursion),
clauses disjoined, no entry clause is false. M2 lowers tx_signer,
tx_validity_start/end (effective endpoints, closure-honored like the
fragments), tx_validity_strict_after (own interval), tx_redeemer_constr,
mint_policy_id, comparisons; the rest refuse located (`CLOG-E3103`
naming the first goal; aggregates note M4). Missing imports refuse on
the import (`CLOG-E3102`); backend rejection is `CLOG-E3104`. `compile`,
`cost` (`cardalog.locked.cost.v1`), `map` serve locked modules; plan,
eval, explain, format still refuse. Fixture verdicts: accept signed
at/after deadline; reject unsigned, wrong signer, too early, absent
datum, other datum index, malformed script info (bad tag + non-constr),
all five other purposes — every verdict agrees with the older FC01
port's artifact on the same context (no divergences). Baseline unchanged.
Changed assertions: route "refused off check" split into "refused off
route" (plan/eval/explain/format) + "served on route"
(compile/cost/map); manifest posture string updated to M2.

## M3 — Relation meanings in the library

Done. `:- primitive(Name/Arity, Builtin).`, `list(T)`/`map(K,V)` types,
and 10 builtins lowering on the boolean spine and the fold spine
(`Locked_fold`; `sum/3` folds with set semantics, absent rows total
zero). All 24 imported relations are library clauses: signers,
validity, redeemer/minting, outputs/values, sums, own-hash (own input,
policy, credential), datums, keyed mint view. The M1 primitive table is
deleted. FC01 verdicts still agree with the older port; UPLC text
95993 bytes (locked) vs 56912 (older) — measured only. 47 M3 tests.
Changed assertions: library "primitive count" 23→8→deleted, "relation
count" 23→24; lower-suite aggregate pin named `count` (flipped in M4).
Baseline 140/14 unchanged.

## M4 — Completeness

Done. `count/2` folds (bag: each solution path counts once;
absent rows count zero). `not/1` takes a ground call and lowers
as count-and-zero on both spines; nested/aggregate inners refuse
(`CLOG-E3021`). The manifest gains `library_fingerprint`
(pinned `f4eab64a…`). 17 M4 tests.
Changed assertions: lower "aggregate refused"→"count in helper
compiles", "names first"→atom goal; ox-h11 inventory +2 mli
pins extended for the 10 lane modules. Baseline 140/14 unchanged.

## Diagnostics (one new range: CLOG-E31xx)

- `CLOG-E3100` schema-file problems (parse, closedness, incomplete relation).
- `CLOG-E3101` purpose violation (context call under `Purpose_none`;
  purpose-specific relation under a wrong purpose).
- `CLOG-E3102` missing import at `compile` (located on the import).
- `CLOG-E3103` goal/pattern `compile` cannot lower (names the first).
- `CLOG-E3104` backend rejection / missing backend artifacts.

## Open problems

- Rewarding/withdrawals + governance (cert/voter/proposal) views are
  not declared in the library (M1 stopped at datums); `map_lookup`
  awaits a second keyed view beyond mint.
- `not/1` counts all solutions (no short-circuit); the Ada symbol
  has no literal spelling (witness-row only).

## Review (controller: Claude Opus 5.5, 2026-10-12, at e92a70b6c)

Result: M1 to M4 hold. The library is real: the schema and all 24 relations
are CardaLog text that the compiler reads. No defect found. Two small
follow-ups (tests from the review probes, one report line).

Checked by the reviewer (not taken from the report above):
- Lane test command: exit 0, 67 suites, 1,256 tests, 2 min.
- `check` baseline: 140 accepted, the same 14 refused (`CLOG-LC2-E-PARSE`).
- Write list respected (28 files). No locked fixture or corpus file changed.
- The library drives the compiler. With an edited sibling
  `cardano_plutus_v3.clog`: a changed clause body changes the UPLC (95,994 to
  107,223 bytes); a changed field position is a type error located in the
  library; a changed `just` index changes the UPLC; a duplicate index is
  `CLOG-E3100`. The `library_fingerprint` follows the resolved text.
- Purpose rules, evaluated: each of the six named heads accepts only its own
  script info and rejects the five others, a bad tag, a non-constructor and a
  wrong arity. `main(_).` accepts everything and decodes nothing. A variable
  script info accepts all six and rejects a malformed context.
- The locked fixture and the older FC01 port agree on 18 more contexts
  (two and three signers, open and infinite bounds, eight malformed shapes).
- Older tests changed: a module rename (`LS` to `LC`) and the assertions the
  report lists. No assertion is weaker.

Effect on the corpus, not in the report above:
- `compile` went from 0 to 60 of 154 files. 33 of the 60 are reject-all
  skeletons with no entry clause (CLG-17(b)); they compile to `(error)`.
  27 are policies. No value-level check exists for these 27 artifacts.
- The other 94: 75 `CLOG-E3102` (the datum module is not written), 14
  `CLOG-LC2-E-PARSE`, 3 `CLOG-LC2-E-LEGACY`, 2 `CLOG-E3103`.

For the user's ruling (no change made):
- `sum/3` drops a repeated value: two different outputs that pay the same
  quantity count once. This equals the reference executor's set rule.
  `count/2` counts every solution, which differs from the reference.
- No rewarding, withdrawal or governance view is declared in the library.
- A sibling `cardano_plutus_v3.clog` replaces the shipped library.
- Provisional spellings: `:- scalar`, `:- primitive`, `list(T)`, `map(K, V)`.

Follow-ups (Claude Sonnet 5.5): turn the two probes in
`test/cardalog/review_probe/` into tests and delete the directory.

## Follow-ups (Claude Sonnet 5.5, 2026-10-12)

- Added `test/cardalog/test_locked_purpose.ml` (new dune stanza): 8 cases, the purpose matrix (no purpose, variable script info, six named heads) on 9 script infos and 3 malformed contexts; TxInfo-15/17 pinned only for the spending head (ACCEPT).
- Added 1 case, "wider contexts (18)", to `test_locked_fixture.ml` (11 cases now): 18 contexts, each asserting the locked verdict and agreement with the older port.
- Removed `test/cardalog/review_probe/`.
- `OUNIT_RUNNER=sequential timeout 3600 dune build -j 1 @test/cardalog/runtest --force`: exit 0.
- No verdict differed from the controller's lists.
