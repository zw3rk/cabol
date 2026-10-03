# WORK ORDER — Lane R-P (pascard redeemer payload binding)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-rp-gap01`,
branch `family/rp-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the pascard half of the **redeemer payload binding** gap (gap-closure census `../census-stage0.json`:
pascard 88 limitation-bullet hits — its largest single class; PAS-13
register: hash/message views exist (`Context.Redeemer.Sha256`,
`Context.Redeemer.Message`) but no typed field reads). Let a
policy read typed Constr redeemer fields (indices, amounts, choices)
beyond the constructor tag.

## Design constraints (controller-set)

1. **Style**: extend the evidenced `Context.Redeemer.*` dotted accessor
   family. `Context.Redeemer.Sha256` hashes the whole redeemer; the new
   forms are typed field projections usable as predicate arguments, e.g.
   `Context.Redeemer.IntField(0)`, `Context.Redeemer.Field(1)` — exact
   spelling yours, but: dotted `Context.Redeemer.` prefix, zero-based
   positional field index, typed (Integer / ByteArray / nested Constr as
   documented), positional index is *field* index within the redeemer
   Constr (never the tag). The tag itself needs a readable form too
   (`Context.Redeemer.Tag`).
2. **Consumption**: field reads are operands of existing predicate forms
   (`ValuePaidToAtLeast(...)`, comparisons `>=`) and future V-P value
   predicates — no new operators (PAS-15(11) closed), no if/else
   (PAS-15(5) closed). A field read feeding `require` directly is Boolean
   only if the field type is Boolean — document what types may appear
   where.
3. **Semantics**: non-Constr redeemer rejects (fail-closed); index out of
   range rejects with a located runtime diagnostic recorded in your
   semantics table (this is policy-visible: state which side of the
   boundary rejects); type mismatch (asking IntField of a bytes field)
   rejects.
4. **Additive-only**: `Context.Redeemer.Sha256` keeps exact semantics.
   Route: forms must parse via `dune exec pascard -- parse` (152/154
   corpus artifacts parse today — they must still parse after you; run a
   spot subset, ≥10 existing artifacts, and record exits unchanged).

## ACL (write only)

- `src/pascard/`
- `test/pascard/`
- `src/backend/residual_sc_fragment.ml` + `.mli` (**ACL amendment
  dwfq-a796225f-1, 2026-10-03**: exactly the additive
  `with_redeemer_tag`-style combinator + export, mirroring
  `with_redeemer_field`; its own commit; no other substrate files)
- `lode/language-family/gap-closure-2026-10-03/lanes/RP-REPORT.md`

## Exemplars to study first

- `grep -rn "Redeemer" src/pascard/ | head -20` — where the accessor
  family is parsed/lowered.
- `test/pascard/` tests for Context.* accessors.
- `sections/pascard.md` PAS-13 + PAS-15 register.

## Definition of done

Per COMMON-LAWS plus: (a) parse-positive test on a minimal PAS-17-shell
file using each new accessor, (b) semantic test asserting the lowered
structure on a concrete Constr redeemer, (c) located diagnostic tests for
out-of-range index and type mismatch, (d) the ≥10-artifact spot-parse
invariance record. REGISTER PROPOSAL amends PAS-13/PAS-15 with the
sanctioned accessor list. Do NOT edit register files yourself.
