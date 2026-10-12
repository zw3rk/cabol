## Progress

Status: IN PROGRESS
- Done: M1, M2, M3 complete (lane green except pre-existing fc05;
  corpus 47/47, no row regressed across the lane).
- In work: M4 PlutusV3 as source module (if time).
- Next: M5 if time.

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

## M2 — One general lowering; the locked fixture compiles

DONE.

- Lane suite: green except `test_a4g_fc05_residual` "source map
  references" (pre-existing, fails identically at base; its route is
  untouched by this lane).
- New tests: `test_ep_m2_general.ml` (9 tests: fixture checks, 17-case
  verdict matrix, older-port equality on all 17, R2 time lock under all
  six purposes × early/late, lone REJECT, const IF, user FUNCTION,
  LD-A2 bare ValidityEnd, check/compile parity).
- The locked fixture compiles: accept signed+after incl. boundary and
  open (deadline-1); reject unsigned, early, datum absent, wrong tag,
  wrong arity, infinite lower (neg/pos), malformed script info, and the
  five other purposes. All 17 verdicts equal the older port
  (`examples/family/contracts/FC01-vesting/adabasic/claim.abas`).
- New private module `Basic_ctx_decode`: the one helper holding the
  context decoders (ScriptContext triple + purpose tag/arity guard,
  LD-A3 signatories validation with unListData + MAX 8, validity lower
  closed t / open t+1 / infinite-rejects, validity upper as
  (value, infinite-flag), spending datum Maybe-Just + Constr 0 + exact
  arity + per-field unIData/unBData). Shapes mirror the enrolled legs.
- New private module `Basic_general_cps`: rewrite (splice DATUM blocks,
  point Context_signers/Context_validity_start at decoded names,
  Validity_ends fences via the validity_end slot) + `try_compile`
  reusing the `Basic_pure_cps` driver unchanged. Purpose guard runs
  once from the purpose; R2 decodes with none.
- Wired as the fallback: R2 at the cascade head (was E2401), SPENDING
  CONTEXT just before the structural CONTEXT route. A body the driver
  cannot lower DECLINES (choice, noted): base refusals
  (ABAS-CTX-CORE/E2401/E2402) stand, so only fully-lowered shapes flip —
  from refusal to artifact. MATCH, WITH … SCRIPT, WITH PAYLOAD,
  parameters, non-spending named purposes, and context-free shapes all
  decline.
- Checker: learns `Ctx.Signers` (LIST OF PaymentKeyHash MAX 8) and
  `Ctx.ValidityStart` (M2 meanings); posix-ms integer literals coerce
  against `Ctx.ValidityStart` (the fence precedent; every other
  Integer/PosixTime mix stays a mismatch). LD-A2: bare
  `Ctx.ValidityEnd` refused at its span (ABAS-E2401), including in
  fence-bound position.
- Root causes fixed along the way: signatories field is Data, so the
  LD-A3 loop and membership walk unListData first (was `nullList:
  non-list arg`); R2 short-circuits before the cascade (wired there).
- Flipped pins (all on purpose): qr fixture check (E2218 → exit 0);
  installed-api `basic_core.mli` digest 2493666e… → 8e2973f9…
  (Context_signers + Context_validity_start, additive only); ta
  ValidityStart-unknown (now checks; unknown fields still E2218);
  ta VE-CORE lowering refusal (now LD-A2 E2401 at the bound, col 32);
  ox malformed-CONTEXT (lone ACCEPT now compiles, spending-only).
- Corpus: 36/154 check + 0/154 compile → 47 check + 47 compile.
  47 rows flipped refusal→success (11 from ABAS-E2218 via the new
  reads: CU-020/029/035/058/112/148/231/233/235/236 + the fixture;
  36 compile-only incl. CU-001 and the lone-REJECT set); zero rows
  regressed. Rows: `test/adabasic/baseline_ep_adabasic.txt` (base).

## M3 — Modules as files

DONE.

- Lane suite: green except the pre-existing fc05 source-map failure.
  The R-A no-bind pin (undefined REDEEMER, byte-for-byte) HOLDS: the
  new dispatch only fires when a label resolves.
- New tests: `test_ep_m3_modules.ml` (7 tests: fixture keeps verdicts
  incl. swapped-field order proof; vesting field types pinned by two
  failing probes; tempdir Counter module end-to-end with wrong-index
  and wrong-arity rejects; CU-146 + PingPong module evaluated once per
  arm; sibling shadows embedded; nowhere USES located E2285; MODULE
  with VALIDATOR refused at the line).
- New private `Basic_module`: USES resolves sibling `name.abas`, then
  embedded, then mined; nowhere is located E2285 (message now names
  all three places). Provisional `MODULE name … END MODULE` wrapper
  parsed with the existing TYPE/FUNCTION sub-parsers; VALIDATOR/USES/
  trailing source refused. Loaded CONSTRs + FUNCTIONs merge into the
  program (source first); loaded RECORDs stay out (DIM gate owns
  source types) and resolve DIMs in `Basic_datum_module` ahead of
  mined shapes (first USES wins). Filename threads through
  `check_with_filename` (new, additive; `check`/`check_program`
  unchanged); `check_source`/compile pass it.
- Shipped `src/adabasic/lib/VestingDatumV1.abas`, embedded verbatim in
  private `Basic_embedded_lib` (hand-synced; the M2 suite guards the
  shape, comment-only drift invisible by construction). The fixture
  now resolves via the embedded file and keeps every M2 verdict.
- Bindless `SELECT CASE REDEEMER` whose labels resolve to declared
  CONSTRs (module or in-file) checks to `Core.Select` over the
  synthesized `Redeemer_constr_tag` (new node, Integer, Redeemer
  requirement: R1 refuses, R2/named allow); every arm and ELSE must
  terminate (the MATCH rule). Non-resolving labels keep the literal
  path; a bound user variable named `redeemer` is never hijacked.
  The general lowering decodes the tag (`with_redeemer_tag`: unconstr
  + fst; non-Constr traps fail-closed) and reuses the tested Select
  lowering. Bare selects WITH binds still check to MATCH (needs the
  nest; CTX-CORE without it — noted boundary).
- Choices, noted: sibling shadowing is by filename (a MODULE-name
  mismatch is E2285); mined constructors do NOT resolve CASE labels
  (DIM-only, as before); module RECORDs are invisible outside DIM
  (no `COMPUTE x AS VestingDatum`); module files take no USES.
- Flipped pins (on purpose): `basic_core.mli` digest 8e2973f9… →
  1cc09f45… (+Redeemer_constr_tag), `basic_check.mli` digest
  a83d2e15… → fcd5e5a4… (+check_with_filename), both additive only.
- Corpus: still 47/47 — zero rows flipped (no corpus file carries a
  file-resolvable USES or resolvable labels; no passing row dangles).

## M4 (TODO)

## M5 (TODO)

## Open problems

- LD-A2 full coverage (checker knows every route) is out of reach; M2
  adds checker E2401 for the new restricted reads only.
- Bare REDEEMER stays E2204 until M3 (table classes it; no resolution).
