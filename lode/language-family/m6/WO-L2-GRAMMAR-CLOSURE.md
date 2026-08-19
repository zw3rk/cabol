# WORK ORDER — close L2-D001: make the family ports traverse each language's grammar

**Status:** open. **Blocks:** every L2 promotion, in all four languages.
**Opened:** 2026-08-18, after independent review measured the real figure.

## Why this exists

L2 requires "the exact source bytes pass through the public located parser,
checker, typed/domain IR, lowering, and shared backend", and states that no
"privileged line scanner may substitute for the normal route".

Measured at HEAD by `test_cells_accepted_by_the_language_grammar`:

| | cells accepted by the language's own grammar |
|---|---|
| PasCard | **8 of 8 — complete** |
| AdaBasic | **8 of 8 — complete** |
| CardaLog | **8 of 8 — complete** |
| Karda | 7 of 8 — only FC04 remains |
| **total** | **31 of 32** |

FC04 is the last cell anywhere. It needs `tx.mint` AND `tx.inputs`; `tx.mint`
appears only in `reference.ml`/`typed_schema.ml` and `[ "tx"; "inputs" ]`
appears in no Karda source at all, so both projections must be introduced
before a one-shot mint can be stated.

FC07 joined FC03 without new machinery: "this key must have signed" is a
1-of-1 threshold in an array language -- build the authorized vector, test
membership against `tx.signatories`, count, require at least one -- so the
existing FC03 recogniser accepts it. That trick does not extend further; the
remaining six need something new.

### The six remaining Karda cells

Measured 2026-08-18 by probing `Syntax.parse`, `Typed.check_program` and
`Semantic_specialization.classify` directly. **An earlier version of this
section was wrong and is corrected here**: it said canonical Karda "projects
tx.mint, tx.outputs, tx.signatories and tx.validity". Those strings appear
inside the FC01/FC03/FC05 recognisers as paths they expect within a shape,
not as a vocabulary a source may use. What a source can actually name depends
on the SCHEMA in force, and `check_program` with no schema accepts far less:

```
tx.validity.from  ->  KARD-E2001 unknown projection
datum.deadline    ->  KARD-E2001 unknown projection
redeemer.action   ->  KARD-E2001 unknown projection
tx.mint           ->  KARD-E2001 unknown projection
tx.inputs         ->  KARD-E2001 unknown projection
tx.outputs.address -> known, but membership against it is a TYPE error:
                      "membership requires String in PaymentKeyHash[signer],
                       got ... in Address[output]"
```

So every remaining cell needs a route schema, and they differ in what else
they need on top:

**FC01, FC05 — schema exists, parameters cannot reach it.** Both recognisers
and schemas are written. They demand a compile-time specialization
(`{ beneficiary; minimum; deadline }` for FC01) that a checked-in source
cannot supply; without it `compile_auto` raises `KARD-E2213`. The recognisers
also match an exact typed shape — FC01 wants a terminal `require` over exactly
8 candidates with named `Checked_credential_each` / `Checked_equality_each`
forms. **Decision:** derive the specialization from the source's own literals,
or let the source carry them. Authoring a source to match a recogniser by
reverse-engineering it is how a program ends up structurally accepted while
meaning something else; the derivation comes first.

**FC02, FC06 — schema needed, projections exist elsewhere.** `redeemer.action`
is declared in the FC05 route, so the path is not foreign to the language, but
it is an action selector rather than a message or a preimage. **Decision:**
what the canonical spelling of "the redeemer equals this message" is, then a
schema and recogniser for it.

**FC04 — the projections do not exist anywhere.** `tx.mint` appears only in
`reference.ml` and `typed_schema.ml`, and `[ "tx"; "inputs" ]` appears in NO
Karda source at all. A one-shot mint needs both. This is the largest of the
six, not the smallest as this document previously claimed.

**FC00 — the grammar forbids what the policy needs.** `&/ ()` does not parse
(a statement is `name: expr`, and `()` is not an expression), and the
alternatives fail on "array literals must be nonempty", which is deliberate:

```
ok: &/ []      ->  karda syntax 1:9: array literals must be nonempty
authorized: [] ->  karda syntax 1:14: array literals must be nonempty
```

That rule is precisely why the vector-leg `&/ ()` form exists. A tautology
over a non-empty constant vector parses but has no ScriptContext projection,
so it classifies as unsupported and folds to a constant at O3 — the
vacuous-residual problem again. **Decision:** either canonical Karda gains a
way to say "no condition" over the context, or FC00 stays a leg form and that
is accepted and recorded.

### Why Karda is the hardest of the four `Semantic_specialization.classify`
recognises FC01, FC03 and FC05 only, and FC01/FC05 additionally demand a
compile-time specialization that a checked-in source cannot supply
(`surface.ml` raises `KARD-E2213` without it). FC00, FC02, FC04, FC06 and FC07
have no canonical route at all. Unlike the other three this is not "add parse
rules and dispatch" — it needs either sources that carry their own parameters
or a classifier that derives the specialization from the source.

AdaBasic went 0 → 8 in one pass, and cost far less than PasCard because the
backend entry points already existed by then. What it needed instead was a
structural fix the others did not: AdaBasic and CardaLog try the line scanner
BEFORE their own parser, so grammar acceptance and compile route were two
different things. The canonical parser now gets first refusal on a
whole-program Cardano policy; anything it does not recognise still falls
through to the scanner untouched.

**The trap to expect when doing CardaLog.** The canonical route must not be
more permissive than the scanner it bypasses, or a source the scanner rejects
becomes one that compiles. Re-deriving the validation missed four separate
cases in a row — duplicate legs, `N > M` thresholds, an operator `>=` in the
authorized list, then `ACCEPT`, then a malformed opening-only quote — each
caught by a different case in the existing rejection test. The fix that stuck
was to stop re-deriving and call the scanner's own predicates
(`is_reserved_authorized_token`, `is_operator_token`), plus one structural rule
(no quote may survive unquoting) instead of enumerating malformed shapes. Do
that first for CardaLog rather than last.

PasCard is finished, and what it cost is the estimate for the others. Five
keywords (`require-always-accept`, `require-tx-redeemer-message`,
`require-tx-redeemer-sha256`, `require-authority`, `require-mints-one`), three
new plan variants, and **two new backend entry points** --
`Residual_sc_pred.compile_redeemer_legs` and `compile_minting_legs` -- because
the redeemer and minting legs existed only as Fragment builders reachable from
a line scanner. Every PasCard port now emits a byte-identical artifact to what
the scanner produced: the route changed, the output did not.

The other 27 reach a residual line scanner: before the grammar in AdaBasic
(`surface.ml:2167`) and CardaLog (`surface.ml:1105`), as a fallback in PasCard
(`smoke.ml:809`) and Karda. So the frequently-quoted "32/32 compile through
their own public entry point" is true of the *function* and false of the
*route*.

## Worked precedent — Karda FC03

Already done, and it is the pattern for the rest. The port was rewritten from
the line-scanned `SIGNER-COUNT 2 OF "a1" "a2" "a3"` into canonical array
syntax, which traverses `Syntax.parse` → typed check →
`Semantic_specialization.classify` → FC03 typed plan → shared backend.

Two lessons that will recur:

1. **Verify the policy before switching.** The canonical and line-scanned
   forms were compared on 2-of-3, 3-of-3, 1-of-3, none and an unrelated
   signer, and only then swapped.
2. **Expect to find language gaps.** Canonical Karda accepted no comments at
   all — not `%`, which every checked-in Karda source uses, nor `//` — and
   failed *silently*, falling back to the vector parser and reporting
   "expected SIGNER|PAID-TO|…" with nothing about comments. Fixed as part of
   the port.

It also lowers independently (61,848 bytes vs 5,722), which is the first
partial fix for L3-D001: FC03 is now the one contract where cross-language
agreement is a real result rather than one artifact evaluated four times.

## PasCard — 4 cells, 5 missing keywords

The grammar has exactly four Cardano predicates: `Cardano_signed_by`,
`Cardano_signer_count_at_least`, `Cardano_validity_starts_at_or_after`,
`Cardano_value_paid_to_at_least` (`ast.ml:34`). Missing:

| Cell | Keyword(s) absent from `lexer.mll` / `parser.mly` |
|------|--------------------------------------------------|
| FC00 | `require-always-accept` |
| FC02 | `require-tx-redeemer-message` |
| FC04 | `require-authority`, `require-mints-one` |
| FC06 | `require-tx-redeemer-sha256` |

**FC00 is done** (`require-always-accept`, landed 2026-08-18) and it calibrates
the rest. It was the cheapest of the four because the backend already had an
entry point — `Residual_sc_pred.compile_accept_all` — so only the frontend
needed work. It still touched ten files.

**The other three are bigger than FC00, and the reason is backend, not
grammar.** `Residual_sc_pred` has no redeemer or minting entry point at all:
its public builders are accept_all, signer_member, signer_count_ge,
vesting_claim, vesting_refund, validity_lower_ok, value_paid_to_ge,
vault_s3_claim, vault_s3_cancel and residual_sc_legs. The redeemer legs exist
only as *Fragment* builders (`Fragment.redeemer_message_is`,
`Fragment.redeemer_hash_is`), which the line scanner uses directly and the
structured route does not.

So FC02, FC04 and FC06 each need, on top of the frontend work below, either:

- new hand-built CPS legs in `residual_sc_pred.ml` (`compile_residual_sc_legs`
  is compositional — `with_paid`, `with_valid`, `with_signers` each wrap a
  base program — so `with_redeemer_*` would follow that shape), **or**
- the redeemer/minting fragment construction lifted out of
  `residual_sc_surface.ml` into something both routes can call.

The second is less new code and reuses proven builders; the first keeps the
structured route on one dispatch. Decide before starting, because doing it
per-cell will produce three different answers.

Each keyword also needs, and this is the part that makes it a real change
rather than a patch:

1. a constructor in `ast.ml` **and** `ast.mli`, kept in sync;
2. a token in `lexer.mll` and in `parser.mly`, plus a `simple_require` rule;
3. a `collect` case in `lower.ml:745`, and a plan that can carry it — FC00
   in particular does not fit `Scalar`/`Threshold`, since `lower.ml:797`
   rejects a predicate-free plan with "canonical plan has no predicates";
4. both `pretty.ml` sites (`:64`, `:247`);
5. the exhaustiveness sites CLAUDE.md lists for new AST variants:
   `add_locations*.ml`, `statement_locations.ml`, `lsp_utils.ml`,
   `diagnostics.ml`, `validator.ml`;
6. roughly 13 further sites that match on the lowered plan.

Do **not** shortcut FC00 by deleting `require-always-accept` from the port so
that a bare `accept` parses. That reopens W10-D007: bare `accept` takes the
host path and produces no residual at all.

## Karda — 7 cells

FC01 and FC05 already have canonical routes, but
`Surface.compile_auto` raises `KARD-E2213` for them unless a compile-time
specialization is supplied (`surface.ml:966`), so a checked-in canonical source
cannot compile through plain `compile`. Either the source must be able to
carry its own parameters, or the specialization must be derivable from it.
FC00, FC02, FC04, FC06, FC07 have no canonical route at all
(`Semantic_specialization.classify` returns `Fc01 | Fc03 | Fc05 | None`).

## AdaBasic and CardaLog — 8 cells each, nothing yet

Both try the line scanner *before* their own parser, so every port is
line-scanned today. CardaLog's real grammar is `PREDICATE / COLUMN / FACT /
THRESHOLD`; `tx_signed_by(ben).` is a line pattern, not CardaLog syntax. These
two are the largest share of the remaining 27 and need the most design: decide
what the canonical spelling of each policy is in each language before writing
any ports.

## Definition of done

- `test_cells_accepted_by_the_language_grammar` pins 32 of 32.
- `test_family_cells_share_one_backend_artifact` lists every contract, at
  which point L3-D001 is closed too and cross-language agreement means
  something for all eight.
- Every port keeps its policy: verify against the existing vectors *before*
  swapping, as was done for Karda FC03.
