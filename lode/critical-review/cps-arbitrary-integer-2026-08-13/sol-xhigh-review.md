## Verdict: PASS-WITH-FOLLOW-UP

No blocking findings. Commit `4abbea7e825bf980b1b7e71ebe12725bb4ca3557` may be integrated unchanged.

### Correctness

- `VInt of int` and `Cps_builder.int` remain unchanged.
- `VInteger of Z.t` and `Cps_builder.integer` are the smallest compatible additive API.
- The only exhaustive `Cps_ast.value` consumers are:
  - `src/cps/cps_pp.ml`
  - `src/uplc/codegen_textual.ml`
  
  Both handle `VInteger`.
- CPS walkers use `TValue _` and preserve the value opaquely.
- Selective optimizer cases correctly remain limited to `VInt`. This avoids native arithmetic on `VInteger`; unmatched arithmetic remains a UPLC runtime operation.
- The path is exact:
  - builder: `TValue (VInteger z)`
  - codegen: `Constant (Integer z)`
  - rendering: `Z.to_string`
- No `Z.to_int`, `int_of_string`, native arithmetic, chunk synthesis, shell process, or unsafe escape occurs in the product path.

### Tests

The seven tests cover the frozen requirements:

- positive value greater than `max_int`;
- negative value less than `min_int`;
- exact positive and negative textual UPLC;
- exact CPS pretty output;
- direct builder carriage using `Z.equal`;
- optimizer/fixpoint shape and value preservation;
- exact frozen legacy `VInt 7` UPLC bytes;
- repeat-compilation determinism.

Expected output is manually frozen from decimal literals, not derived from the implementation under test. The `VInt` lowering and all downstream rendering code are unchanged.

Independent verification:

```text
timeout 300 dune exec test/backend/test_backend.exe
Ran: 53 tests
OK
```

Manager evidence also records:

- `make test-backend`: PASS;
- `dune build @install`: PASS;
- all four frontend suites: PASS;
- feature suite: 17/17 PASS;
- sample-parity audit: PASS.

The six `test_call_cps` failures are pre-existing. Base and candidate have the same tests, failure names, and expected/actual counts:

```text
18: 10 → 14
19:  1 → 5
20:  2 → 6
21:  0 → 4
40:  2 → 6
76:  1 → 5
```

### Dependency classification

Adding `zarith` to `src/cps/dune` is correct and sufficient for this lane and for CardaLog C-P0a in the current development environment.

The tracked `cabol.opam` still omits Zarith. This is pre-existing packaging debt: the base already has several public libraries that depend on or expose `Z.t`, including `cabol.uplc`. The candidate does not create the package-level defect, although it extends Zarith use into `cabol.cps`.

This is a separate, non-blocking follow-up. The repair should reconcile the ignored `dune-project` package dependencies and generated `cabol.opam` together, including the unrelated existing `digestif` drift, then test package construction in an environment without ambient Zarith. Do not expand this candidate’s ACL for that repair.

The ignored `dune-project` remained byte-identical at:

```text
dedfe474aac3d918eccd374a49e8e0681a8c6c5358d81798049da452aee5e618
```

The transient generated `digestif` change to `cabol.opam` was removed and is absent from the commit.

### Scope and integrity

The candidate parent is exactly the stated base. The diff contains only the work order plus the eight authorized controller product/test paths. It has:

- no frontend or CardaLog implementation change;
- no Blaster change;
- no registry, counter, or sample-parity change;
- no test weakening;
- no attribution trailer;
- no tracked residual dirt.

`.manager-sz/` remains untracked evidence.

### Claim and CardaLog gate

Exact permitted claim:

> S-Z transports arbitrary-precision CPS integer literals exactly.

It does not establish CardaLog P0 or promote any public sample cell.

It safely satisfies the technical S-Z dependency for CardaLog C-P0a. C-P0a may proceed after integration, subject to its separate frozen decimal-resource cap and Surface compatibility decision.
