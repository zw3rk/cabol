## Progress

Status: IN PROGRESS
Done: M1; M2 (lane green, baseline 140/14). M3.1 (parse/primitive/types).
M3.2: library clauses check (same walk, isolated state) and inline
(pattern formals destructure); signers family (tx_info/16,
list_member) with 9 tests; fixture verdicts unchanged via library.
Changed: primitive-coverage test tracks 22 + tx_signer-clauses.
In work: M3.3: validity family (interval decls, int arith).
Next: minting/redeemer, values, sums, own-hash, datums; M4.

# EP-F1 report — CardaLog as a compiler with a standard library

Branch `family/ep-cardalog-lib`. Lane test command:
`OUNIT_RUNNER=sequential timeout 3600 dune build -j 1 @test/cardalog/runtest --force`.

## Baseline (base behaviour; first session added modules only, checker untouched)

`cardalog check` on the locked fixture: exit 0. Corpus 154 files: 140
accepted, 14 refused with `CLOG-LC2-E-PARSE` (CU-018, CU-023, CU-039,
CU-169, CU-170, CU-171, CU-172, CU-174, CU-175, CU-176, CU-181, CU-182,
CU-183, CU-204). Re-checked after every milestone (script in /tmp).

## M1 — Library files and declarations

Done. `cardano_plutus_v3.clog` declares the V3 schema (script_context, six
script-info shapes at ledger indices, maybe, 4 scalars) and 23 relations;
`vesting_datum_v1.clog` declares `vesting_datum/2` at index 0
(payment_key_hash, integer) from the FC01 port + CABOL fixture. Texts are
embedded at build time; `use_module` resolves sibling-first, then embedded.
The checker reads all of it (`Locked_schema.env`); `imported_relations` and
`schema_constructors` are deleted. `mint_policy_id/1` added (older surface:
currency_symbol out, semidet) as the purpose-specific relation M1's
cross-purpose check needs. Purpose forms: `main(_)` checks, body may call no
imported relation; variable/`_` script info checks (tx/redeemer reads);
all six shapes check with declared arity, refuse otherwise; cross-purpose
(spending head + `mint_policy_id`) refused (`CLOG-E3101`, located).
A (constructor, arity) no resolved module declares keeps inference at
`check` (CU-041/CU-164 keep checking); `compile` will be strict (M2).
`pkh/1` kept as the payment_key_hash scalar instance. Baseline unchanged.
Changed assertion: `test_locked_route` "unattested purpose constructor"
(minting refused) is now "minting purpose constructor" (minting checks) +
"minting purpose wrong arity" (refuses).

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

(TBD)

## M4 — Completeness

(TBD)

## Diagnostics (one new range: CLOG-E31xx)

- `CLOG-E3100` schema-file problems (parse, closedness, incomplete relation).
- `CLOG-E3101` purpose violation (context call under `Purpose_none`;
  purpose-specific relation under a wrong purpose).
- `CLOG-E3102` missing import at `compile` (located on the import).
- `CLOG-E3103` goal/pattern `compile` cannot lower (names the first).
- `CLOG-E3104` backend rejection / missing backend artifacts.

## Open problems

- None yet.
