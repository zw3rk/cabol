# WORK ORDER — EP-CARDALOG (explicit script purpose)

Decision: `../DECISION.md` (binding; read it first, including "Rules for
every lane"). Worktree `/Users/angerman/Projects/zw3rk/cabol-ep-cardalog`,
branch `family/ep-cardalog`.

## Mission

CardaLog infers its purpose by unification. Make that complete on the locked
surface, and remove any assumed purpose from the older surfaces. The user
decided against a mandatory `minting_script(Policy)` head.

The script context is a term with three fields,
`script_context(TxInfo, Redeemer, ScriptInfo)`. A validator states its
purpose by what it unifies the third field with.

1. **No purpose (R1).** A head that does not open the context:

   ```
   main(_).
   ```

   The body cannot call a context relation. The compiled script ignores its
   argument. Find out what the checker does with this head today
   (`src/cardalog/locked_surface.ml:1028` onward) and make it pass.
2. **Any purpose (R2).** The third field is a variable or `_`. The checker
   accepts this today (`purpose_walk`, around `src/cardalog/locked_surface.ml:1056`).
   Add tests that pin it, and make sure the body may read the transaction and
   the redeemer and nothing purpose-specific.
3. **Named purpose by head pattern.** Today only
   `spending_script(TxOutRef, MaybeDatum)` is accepted in the head; every
   other compound is refused with `CLOG-E3007`. Add the other five schema
   terms, mirroring the ledger's `ScriptInfo`:
   `minting_script(Policy)`, `rewarding_script(Credential)`,
   `certifying_script(Index, Certificate)`, `voting_script(Voter)`,
   `proposing_script(Index, Proposal)`. This is optional for the author, not
   mandatory.
4. **Named purpose by relation.** Unchanged: the reserved relations of CLG-22
   and CLG-26, such as `mint_policy_id(P)`, state the purpose from the body.
   A program whose head pattern and relations require different purposes is
   refused with a located error.
5. **Older surfaces: no default.** Find where a typed or line program gets an
   assumed purpose on the compile route (`src/cardalog/family_ports.ml`,
   around `:458-493` and `:3780-3786`). Apply inference: a datum relation, a
   mint relation or a `purpose(...)` atom states the purpose; a body that
   reads only the transaction or redeemer runs in any role.

## To confirm before item 5 lands

The user approved the any-role consequence for PasCard. For CardaLog it
affects about 13 older-surface files outside the corpus. The decision record
lists this as "to confirm". Build items 1 to 4 first.

## Notes

- `cardalog compile` still refuses a locked module (`CLOG-LOCKED-ROUTE`).
  Items 1 to 4 are therefore check-route and reference-executor work. Say so
  in the report; do not claim a compiled artifact.
- `spending_script/2` and the other schema terms are built into the checker.
  `cardano_plutus_v3` is a module name, not a file. Do not build the module
  system here. Once it exists, the purpose relations can be ordinary library
  clauses over the schema terms, for example
  `minting(script_context(_, _, minting_script(P)), P).`
- Do not add a new `purpose(P)` gate on the locked surface. The head pattern
  and the reserved relations cover it.

## Tests

- `main(_).` checks; a context relation in its body is refused.
- Unmatched script info checks; a purpose-specific relation with it follows
  item 4.
- Each of the five new head terms checks with the right arity and is refused
  with a wrong one.
- Head pattern against relation: agree, disagree.
- The reference executor accepts and rejects per purpose for items 1 to 4.

## Write list

`src/cardalog/`, `test/cardalog/`, `../lanes/EP-CARDALOG-REPORT.md`.

## Done when

Every purpose can be stated by a head pattern, the two purpose-less readings
are pinned by tests, no CardaLog route assumes a purpose (or item 5 is
reported as awaiting confirmation), and the report holds the exact file
lists and the register amendment.
