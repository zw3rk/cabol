## Progress

Status: IN PROGRESS
Done: lib + schema module (bb6e6712c); baseline (fixture ok, 140/14 corpus);
M1 checker reads declarations + purpose forms; 25 new schema tests green;
baseline re-check unchanged; full lane suite running.
In work: M1 commit.
Next: M2 typed program + lowering + compile wiring + fixture verdicts;
M3 families; M4 completeness.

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

(TBD)

## M3 — Relation meanings in the library

(TBD)

## M4 — Completeness

(TBD)

## Diagnostics (one new range: CLOG-E31xx)

- `CLOG-E3100` schema-file problems (parse, closedness, incomplete relation).
- `CLOG-E3101` purpose violation (context call under `Purpose_none`;
  purpose-specific relation under a wrong purpose).

## Open problems

- None yet.
