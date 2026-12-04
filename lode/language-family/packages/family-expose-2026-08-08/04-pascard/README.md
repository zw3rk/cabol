# PasCard examples

Minimal surface fixtures for the **PasCard** frontend
(`cabol.pascard` / `src/pascard/`).

## Status

| Piece | State |
|-------|--------|
| Host IR + lower + `compile_from_cps` | **Live** — `make test-pascard` |
| Line-oriented surface (`.pascard`) | **Live** — multi-line `Seq`, optional `purpose` / `redeemer`, `let` |
| Dedicated `pascard` CLI | **Live** — `make pascard` / `dune exec -- pascard …` / `make install` |
| `spending_view` on program | **Metadata only** — `with_default_spending_view`; not in CPS yet |
| `redeemer` host tag | **Metadata only** — `redeemer unit\|true\|false\|<int>\|opaque`; not Plutus Data |
| ScriptContext field access / real C01 | **Partial — residual SC shipped** (see [Residual ScriptContext](#residual-scriptcontext-c01--c06)); surface `ctx.txInfo…` field access is still `No_fields` |

Golden surface samples used by tests live under
`test/pascard/fixtures/`. This directory holds human-facing examples.

## Surface sketch

```
# comment
program AlwaysAccept
purpose spending
params ctx
require-eq 1 1
require-lt 0 1
accept
```

Headers (optional, any order after `program`): `params <id>…` (default
`ctx`), `purpose spending|minting|…` (default none → Spending at compile),
`redeemer unit|true|false|<int>|opaque` (host tag metadata; default none).

Body lines (one or more): `let <id> = <int>` wraps the rest as `Ast.Let`;
other lines right-fold into `Seq`: `accept`, `reject …`,
`require-true`, `require-false`, `if-true-accept`,
`require-eq <int> <int>`, `require-lt <int> <int>`,
`lovelace-leq <need> <have>`,
`require-value-leq <need_lovelace> <have_lovelace>` (simple form, empty assets).
Case-insensitive; `#` starts a comment.

## CLI

```bash
make pascard
# public_name pascard — also installed by `make install` (dune install)

dune exec -- pascard compile examples/pascard/always_accept.pascard -o /tmp/a.uplc
dune exec -- pascard parse examples/pascard/require_chain.pascard
```

### Compile all examples

```bash
make examples-pascard
# equivalent gate alias:
make test-pascard-examples
```

This builds the `pascard` CLI, then for each `examples/pascard/*.pascard`
runs `pascard compile … -o /tmp/pascard_ex_<name>.uplc` and prints `OK`.

## M3 vertical showcases

Two examples exercise the **M3 product vertical** end-to-end
(`No_fields`, no ScriptContext field access):

- **`vesting_refund.pascard`** — C01-shaped vesting/refund showcase:
  `redeemer unit` host metadata is injected as `Let redeemer_tag = 0`,
  so `require-eq redeemer_tag 0` residual-lowers to a CPS `PEq`
  (`equalsInteger` in the generated UPLC). The deadline
  (`require-lt 500 1000`) and lovelace sufficiency (`lovelace-leq 5 10`)
  checks are host-folded constants. The generated UPLC contains
  `ifThenElse` around the residual `equalsInteger` redeemer check.
- **`minting_policy_c06.pascard`** — non-Spending purpose showcase
  (C06-shaped minting policy): same require chain, but `purpose minting`
  is stamped on the compile path. The purpose reaches
  `Backend_input.purpose` via `Pascard.program_backend_input`, proving a
  non-Spending fixture compiles green under `No_fields`.

Both are covered by `make test-pascard`
(`test_vesting_refund_*`, `test_minting_policy_c06_*`,
`test_non_spending_purpose_reaches_backend_input`).

## Residual ScriptContext (C01 + C06)

> Honesty note (DEF-024): earlier drafts of this README marked ScriptContext
> / real C01 as **"Later"**. That is no longer the claim. The residual
> ScriptContext path **shipped** in waves W6–W12 — compiled validators
> decode live `ScriptContext` Data in CEK via BE-009
> (`UnConstrData`→`SndPair`/`TailList`/`HeadList`→`UnIData`→`PEq`/`PLt`/
> `PLte`) and reach opposite accept/reject outcomes on the *same compiled
> residual* applied to distinct SC Data blobs. The honest "later" scope is
> narrower: surface `ctx.txInfo…` field access (still `No_fields`), and
> decoding the non-integer SC axes (ByteString currency symbols, Map Value).

**C01 (Spending) residual paths.** The host-injected examples
(`c01_sc_vesting`, `c01_case_redeemer`, `c01_require_*`) compile to green
UPLC with host-folded constants. The **residual** paths bind fixture Vars
(`redeemer_tag`, `deadline_ms`, `lovelace_need`/`lovelace_have`) so the
compiled residual compares them on-chain:

- Fixture programs (compile path: `Parse → with_sc_fixture → compile/eval`,
  not bare CLI): `test/pascard/fixtures/c01_live_sc.pascard`,
  `test/pascard/fixtures/c01_live_case.pascard`.
- BE-009 residual SC field decode in CEK — redeemer / deadline /
  redeemer∧deadline / lovelace / three-axes, each accept+reject
  (anti-theater): `test_residual_project_redeemer_*`,
  `test_residual_project_deadline_*`,
  `test_residual_project_redeemer_and_deadline_*`,
  `test_residual_project_lovelace_*`,
  `test_residual_project_three_axes_*`
  (`test/pascard/test_pascard.ml`).
- Sc_fixture materialize + residual eval: `test_sc_fixture_c01_accept_eval`,
  `test_sc_fixture_c01_reject_redeemer_eval`,
  `test_c01_shared_deadline_reject`, `test_c01_shared_lovelace_reject`.
- Constr-product field residual (program param is the product Data,
  shallower than the full SC walk): `test_residual_project_constr_field_*`,
  and the surface `when Claim(amount)` arm
  (`test_constr_field_bind_claim_amount_eval`, example
  `c01_payload_when.pascard`) residual-lowers a real field projection.

**C06 (Minting) residual path.** Same BE-009 CEK fragment, applied to a
**Minting-shaped** SC Data blob (stamped `purpose = Minting`): fixture
`test/pascard/fixtures/c06_live_sc.pascard` and residual tests
`test_c06_residual_sc_data_{accept,reject_redeemer,reject_lovelace}`,
`test_c06_live_sc`. The currency-symbol ByteString axis is **not** decoded
(BE-009 CEK lacks `UnBData`/`equalsByteString`), so the residual gates on
the redeemer + lovelace integer axes only — an honest, documented cap.

`redeemer 0` / `require-eq redeemer_tag 0` in the host examples is host
metadata + a host-folded constant; in the residual fixtures the same
comparison lowers to `equalsInteger` in UPLC (see `vesting_refund.pascard`).

## Bulk: fixed N≤8 unroll vs recursive fold

> Honesty note (DEF-016 / DEF-031): the `c04_*threshold.pascard` /
> `c02_msig_threshold.pascard` examples document a **fixed-N unroll** —
> the residual is a fixed-length `PAdd` chain bounded by
> `Pascard.Bound_coll.max_sum_residual_n` (= 8). That is a **teaching**
> residual: clear and small, but its cost scales with the *compile-time*
> chain length, not with an on-chain loop.

The **product bulk** path for N > 8 is the **recursive Z-combinator list
sum** (`Pascard.Bound_coll.to_recursive_sum_cps` /
`compile_recursive_sum`): the fold is a real recursive loop
(`VBuiltin "fix"` + `PNullList`/`PHeadList`/`PTailList`/`PUnIData`/`PAdd`)
that runs until the list is empty, so the compiled UPLC is O(1) in list
length (only the CEK step count scales O(N)). This is the pascard-stamped
adaptation of the substrate X6 residual (`Cabol_backend.Residual_list_rec`),
not an N≤8 unroll.

Honest cap: the FE still does **not** lower surface `PERFORM VARYING` /
`FOR EACH` to the recursive path — `compile_recursive_sum` is a residual
API, not a surface-lowered construct (see DEF-007 / DEF-010). Covered by
anti-theater tests `test_recursive_sum_n12_accept` /
`test_recursive_sum_n12_reject` (same residual, opposite outcomes on the
same N=12 list) and `test_recursive_sum_beyond_unroll_cap` (accepts N=9
and N=12, past the `max_sum_residual_n = 8` unroll cap).

Also:

## Library path

```bash
make test-pascard
```

```ocaml
open Cabol_pascard

let out = Pascard.compile_source "program Demo\nparams ctx\naccept\n" in
match out.artifacts with
| Some arts -> print_endline arts.uplc_text
| None ->
    List.iter print_endline
      (List.map Cabol_backend.Diagnostic.to_string out.diagnostics)

(* Optional host spending metadata (not in CPS yet): *)
let prog = Result.get_ok (Pascard.Parse.of_string "program X\naccept\n") in
let prog = Pascard.with_default_spending_view prog in
assert (Option.is_some (Pascard.program_spending_view prog))
```

## Related docs

- `lode/language-family/m3/PASCARD-C01-ROADMAP.md`
- `lode/language-family/m3/CONTINUE.md`
- `lode/language-family/m2/FE-HOWTO-compile_from_cps.md`
