## Progress

Status: IN PROGRESS
- Done: M1 complete (suite green except pre-existing fc05; baseline
  identical 36/0). M2 research done (datum/validity decode mirrored).
- In work: M2 tests first, then context decoders + general lowering.
- Next: M3 modules; M4/M5 if time.

## Baseline

- Base build green (`dune build -j 1`).
- Locked fixture: check fails `[ABAS-E2218] unknown ScriptContext field
  "Signers"` (10:43); compile fails the same.
- Corpus: 36/154 check, 0/154 compile (matches the work order).
- The 36 passing files are all `SPENDING CONTEXT Ctx` + lone `REJECT`
  (CU-133 adds a datum DIM). Full rows:
  `test/adabasic/baseline_ep_adabasic.txt`.

## M1 — The purpose is a checked property

DONE.

- Lane suite: green except `test_a4g_fc05_residual` "source map
  references", which fails identically at base (verified in a clean
  worktree at HEAD~1: same extra `signer_redeemer_0` name). Pre-existing,
  out of scope, not touched.
- Installed-API pins re-pinned (only these two changed):
  `basic_core.mli` fe92192a… → 2493666e…, `syntax_ast.mli` 955e2066… →
  0c95a20c….
- Flipped pins (work order made them false): qr "missing purpose line"
  (now R1-valid); ox always_accept purpose-gate (now any-role); ma + xa
  datum-DIM E2279 → E2312; xr datum-decode XR-CORE → E2312 (now 8:10);
  xa mixed-family XA-CORE → E2312 (now 11:17).
- Baseline re-diff: identical (36 check / 0 compile).

- Optional purpose in `Syntax_ast` and `Basic_core` (`purpose option`,
  `None` = R1); new `Any` constructor (R2) in both.
- Parser: two-token header + non-purpose line = R1; `ANY CONTEXT <name>`
  purpose line; `VALIDATOR V ANY` header accepted too (choice, noted).
- New private module `Basic_purpose_read`: the one read table (36
  intrinsics, 6 context fields, WITH paths, datum DIM, PARAMETER,
  bare REDEEMER) + R1/R2/named enforcement + FUNCTION call post-pass.
- Removed the three `Spending` defaults; purpose reaches every nested
  block and `check_expr` (intrinsics, fields, TRANSACTION OUTPUTS).
- New codes: ABAS-E2310 (R1), ABAS-E2311 (R2), ABAS-E2312 (wrong named
  purpose). ABAS-E2313..14 reserved. ABAS-E2402 stays.
- New private module `Basic_pure_cps`: context-free Core to CPS + the R1
  route (ignores its argument; params are leading lambdas).
- R2 checks; compile is honestly E2401 until M2.
- Migrated `examples/adabasic/always_accept.abas` to R1 (VALIDATOR line
  only) + the one README line.
- Changed pins: `test_qr_route_landing.ml` "missing purpose line" (now
  asserts R1 parses); `test_adabasic_installed_api.ml` digests for
  `basic_core.mli` + `syntax_ast.mli` (TODO: recompute).
- Mechanical test fixes only (Some-wrapping): a5, basic_eval,
  bounded_for_each, signer_present, woi, adabasic (a3a/a3c shapes), ma,
  xr, xa, qr.

## M2 (TODO)

## M3 (TODO)

## M4 (TODO)

## M5 (TODO)

## Open problems

- LD-A2 full coverage (checker knows every route) is out of reach; M2
  adds checker E2401 for the new restricted reads only.
- Bare REDEEMER stays E2204 until M3 (table classes it; no resolution).
