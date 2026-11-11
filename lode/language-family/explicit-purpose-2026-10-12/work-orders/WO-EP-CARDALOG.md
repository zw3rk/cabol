# WORK ORDER — EP-CARDALOG (explicit script purpose)

Decision: `../DECISION.md` (binding; read it first, including "Rules for
every lane"). Worktree `/Users/angerman/Projects/zw3rk/cabol-ep-cardalog`,
branch `family/ep-cardalog`.

**Overlap with EP-F1.** `WO-EP-F1-CARDALOG-LIBRARY.md` (dispatched
2026-10-12) does items 1 to 4 as part of moving the schema into the library.
If its branch `family/ep-cardalog-lib` has merged, this order keeps item 5
only. If not, do not start items 1 to 4 here; ask the controller.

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
   A variable or ignored third field still requires the `ScriptInfo` to be a
   constructor (user decision 2026-11-12); its tag, arity and payload stay
   raw, and `--unchecked=ledger-context` keeps the old raw bind. When no
   body read decodes the transaction, the head itself proves the `TxInfo`
   envelope (tag 0, exactly 16 fields; user decision 2026-11-12, ruling
   18); a body read keeps the lane-71 skip so the walk runs once. A clause
   list mixing such R2 clauses with `main(_)` clauses is accept-any (R1
   semantics, user decision 2026-11-11).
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

## Behaviour change approved by the user

Item 5 makes about 13 older-surface files outside the corpus any-role. The
user approved this on 2026-10-12. Produce the exact list, and update the
tests that pin a wrong-purpose rejection for those files.

## Notes

- `cardalog compile` still refuses a locked module (`CLOG-LOCKED-ROUTE`).
  Items 1 to 4 are therefore check-route and reference-executor work. Say so
  in the report; do not claim a compiled artifact.
- **Standard library, not compiler** (decided; see the decision record).
  The schema terms and purpose relations belong in the `cardano_plutus_v3`
  module. Today they are a fixed list in the checker, and the module is only
  a name. Do not build the module system here. Add the five new terms to the
  one existing table. Add no special case elsewhere. In the report, list
  every place that hard-codes schema or relation knowledge, so that EP-F1 can
  move it.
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
are pinned by tests, no CardaLog route assumes a purpose, and the report
holds the exact file lists, every changed test assertion, the list of
hard-coded schema knowledge, and the register amendment.
