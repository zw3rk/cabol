# WORK ORDER — cardalog / leftover-compose

**Lane:** cardalog
**Task:** leftover-compose
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-leftover-compose`
**Branch:** `family/cardalog-leftover-compose`
**ACL (write only):** `src/cardalog` `test/cardalog`
**Test target (focused; do NOT run full `make test-cardalog`):**

```
timeout 180 dune build -j 1 \
  test/cardalog/test_gen11_bounded_horn.exe \
  test/cardalog/test_gen8_flagship_general.exe
timeout 180 dune exec -j 1 test/cardalog/test_gen11_bounded_horn.exe -- -runner sequential
timeout 180 dune exec -j 1 test/cardalog/test_gen8_flagship_general.exe -- -runner sequential
```

If you add a dedicated stanza, run that too. Drive `cardalog compile FILE`
at least once for a sha256-like + validity (or paid) program.

**Base tip:** `4da9135ccf5a19fd9c9d66b28f4d9eecab7069d5`
**Controller root:** `/Users/angerman/Projects/zw3rk/cabol`

## Goal

After GEN-11 finite Horn DAG unfold, admit **enrolled extra conjuncts**
beyond one sha256-style extra on a sha256-like program:

- paid (`tx_output` sum / paid-to), and/or
- validity (`tx_validity_lower` comparison), and/or
- mint (`mints_exactly_one`)

Compose in **source order** through existing Enrolled/Fragment builders, or
**fail-close with a shape code** (`CLOG-LC2-E-SHAPE` or another `CLOG-*`
shape, **not** an FC06 name) without dropping a stated leg.

Today `try_sha256_signer_exact` matches only the 3-slot signer+digest body
and `try_refuse_uncomposed_sha256_extra` shape-refuses extras. GEN-11 already
allows one extra sha256 conjunct after the signer recipe. This leftover is
paid/validity/mint on that sha256-like program.

## Acceptance

Prefer compile. If the backend cannot compose a mix, fail-close honestly.

1. **sha256-like + validity** after unfold (existing
   `helper_then_lock_validity_source` in `test_gen11_bounded_horn.ml`):
   matching preimage + signer + `validity_lower >= 1000` accept; wrong
   preimage reject; too-early reject. Must not stay “compiles **or** shape”
   if the residual can hold the validity leg. No FC06 names in UPLC.

2. **sha256-like + paid** (user names; not `fc05_claim`/`beneficiary`):
   signer + hashlock + `tx_output` paid-to ≥ need. Matching preimage +
   signer + paid accept; unpaid reject even with preimage; wrong preimage
   reject even when paid. Or shape fail-close with **no** artifact (must not
   compile a hashlock that ignores paid).

3. **sha256-like + mint** (`mints_exactly_one` beside a spending hashlock):
   purpose mix. Fail-close with a shape code, no artifacts, not FC06. Do
   not compile a spending residual that ignores mint.

4. **paid and validity together** on a sha256-like program: compose in
   source order, or shape fail-close without dropping a leg.

5. Extra unexplained predicate (`ghost`) still no artifacts.
6. `not tx_signatory` as the whole policy still fail-closes
   `CLOG-LC2-E-SHAPE` (not always-accept). **No general NAF. No SLD.
   No recursion.**
7. Named `try_fc05_*` / `try_fc06_*` / `Fc05_dispatch_family` **remain**
   in `src/cardalog`. A user-named GEN-1 `payee`/`ok` program must not be
   stolen into an FC06 residual.
8. `--flagship` tokens remain as overlays (do not delete).
9. Finite Horn DAG unfold stays; do not add Prolog-complete SLD.

Tests drive shipped `Surface.compile` / `cardalog compile FILE`.

## Implementation hints

- `src/cardalog/family_ports.ml`: `try_sha256_signer_exact`,
  `sha256_signer_slot_orders`, `sha256_goals_of_body`,
  `compile_sha256_signer_fragment_exact`,
  `try_refuse_uncomposed_sha256_extra`.
- Wrap extra enrolled legs with
  `Fragment.validity_starts_at_or_after` /
  `Enrolled.bounded_value_paid_to_at_least*` after the hashlock+signer
  fragment, in source order.
- Mint extra on a spending sha256 program should hit the refuse path, not
  `try_mints_exactly_one_exact`.
- Do not route generic user-named programs through `try_fc06_claim_exact`
  just to get extra legs.

## Non-goals

- Full `make test-cardalog`
- Deleting matchers or `--flagship`
- L3/L4 promotion
- Controller cwd edits

## Process

TDD −/+. Commit on `family/cardalog-leftover-compose`. No attribution
trailers. No push. `dune -j 1`.

## Handoff

Return: VERDICT PASS|FAIL, TIP sha, TESTS one-line, COMMITS oneline,
RESIDUALS bullets.
