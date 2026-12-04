# Work order — AdaBasic source-truth P0

## Objective

Eliminate the public AdaBasic semantic miscompile in which a contract name
selects a frozen policy and the compiler ignores the checked validator body.
The artifact must depend on checked source semantics, never on the contract or
file name.

This is the AdaBasic part of FL-W-1-13 and the semantic prerequisite for
OX-F04. It is separate from OX-F05 mandatory `END IF`, source-level local
rebinding lowered to SSA, and general `Basic_core` lowering.

## Ownership and base

- Work only in a fresh isolated AdaBasic worktree.
- Suggested worktree:
  `/Users/angerman/Projects/zw3rk/cabol-adabasic-source-truth-p0`.
- Suggested branch: `family/adabasic-fl-w1-13-source-truth-p0`.
- Base: controller `master` at dispatch time.
- Write ACL: `src/adabasic/**`, `test/adabasic/**`,
  `examples/adabasic/**`.
- Do not edit controller checklists, generated family evidence, other
  frontends, or substrate.
- Do not push. Do not add attribution trailers.

## Reproduced P0 defect

The public compiler currently accepts this source and emits the frozen paid-to
residual even though the validator unconditionally rejects:

```basic
CONTRACT SharedPaidTo
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
REJECT "always reject"
END VALIDATOR
END CONTRACT
```

At the reviewed baseline, replacing `REJECT` with `ACCEPT` produces identical
UPLC and source-map hashes. The implementation causes are:

- `try_family_shared` dispatches four shared policies by contract name and
  supplies frozen operands;
- `try_fc_dispatch` contains more name-selected policy routes, including
  `FamilyAlwaysAccept`;
- `compile_source` can discard a route error and try another semantic
  compiler.

The full evidence and implementation preflight are preserved in
`lode/critical-review/adabasic-next-slices-preflight-2026-08-29.md`.

The fresh implementation re-audit adds two defects to this same P0 route
repair:

- an accepted `VALIDATOR ... MINTING` teaching program can be lowered and
  stamped as Spending because `compile_teaching_validator` does not check the
  declared purpose and `compile_from_fragment` hardcodes Spending;
- the teaching validity path calls `Z.to_int` on a checked arbitrary-precision
  `PosixTime`; oversized values terminate with uncaught `Z.Overflow`.

## Required semantic law

1. A canonical source is parsed and checked once. Its checked statement and
   context structure determines the lowering route.
2. A contract name is metadata only. Renaming a supported contract must not
   change its artifact or behavior.
3. Once the current checked route owns a source and returns a parse, check, or
   lowering error, that error is final. Do not fall through to another
   compiler that recognizes a name or weaker shape.
4. Every policy operand in an enrolled artifact comes from checked source or
   an explicit typed compile parameter declared by that source route. Do not
   inject `ben`, `1000`, `40`, `a1`–`a3`, or any other frozen business value
   because of a name.
5. An unsupported checked validator fails with one stable, located lowering
   diagnostic. It emits no success stdout and writes no UPLC, map, Flat, or
   double-CBOR artifact. A pre-existing output sentinel remains byte-identical.
6. Keep installed legacy modules and explicitly parameterized policy APIs
   intact in this slice. Removing installed APIs belongs to the separate
   compatibility-retirement work.
7. For every successful compile through the canonical generic route, require
   `checked validator purpose = backend purpose = emitted runtime guard`.
   Implement an honestly supported purpose or return a stable located
   unsupported-purpose diagnostic. Never substitute Spending.
8. Keep checked integers arbitrary precision. Before any unavoidable host
   `int` conversion, test the exact domain and return one located diagnostic
   with no artifacts. `max_int+1`, `min_int-1`, and very large positive and
   negative values must never raise `Z.Overflow` or reach a substitute value.

## Implementation boundary

- Remove `try_family_shared` from the enrolled canonical compile route.
- Remove every contract-name semantic branch from the enrolled
  `try_fc_dispatch` route, including `FamilyAlwaysAccept`.
- After one parse/check, require exactly one validator. Zero validators,
  multiple validators, and mixed-CONTEXT contracts receive one final located
  lowering diagnostic. Do not use `List.hd` or retry another compiler.
- Route only through checked structural lowerers. Reuse
  `Basic_context_residual` exactly once where that one validator declares the
  required context and operands. Any owned context-lowering error is final and
  has lowering origin.
- For a validator without CONTEXT, support only these checked source-owned
  shapes in this slice:

  - `[ACCEPT]`, compiled as a purpose-gated accept route;
  - one signer-literal `REQUIRE`, then `ACCEPT`;
  - one validity-literal `REQUIRE`, then `ACCEPT`, after an exact
    `Z.fits_int` check.

  Every other checked body receives the unsupported-body diagnostic. This
  includes `REJECT`, extra statements, and weaker shapes reached after a more
  specific owner failed.
- Support Spending only for those bounded structural routes. Return the
  located unsupported-purpose diagnostic for Minting, Certifying, Rewarding,
  Voting, and Proposing. All-six implementation is outside this P0 repair.
- Do not replace name dispatch with a filename check, source substring scan,
  comment marker, or another frozen recognizer.
- Add a located lowering outcome. `Diagnostic.t` has one structured code. In
  this slice `ABAS-LOWER` is the envelope code; the inner code remains in the
  wrapped message. Freeze these fields unless an existing stronger convention
  requires a compatible spelling:

  - outer code: `ABAS-LOWER`;
  - inner stable code: `ABAS-E2401`;
  - origin: lowering;
  - message: `checked validator body has no supported AdaBasic lowering`;
  - primary: the first unsupported statement.

- Freeze two adjacent diagnostics:

  - `ABAS-E2402`: unsupported validator purpose, primary at the validator
    declaration;
  - `ABAS-E2403`: integer outside the finite backend range, primary at the
    numeric literal.

- Preserve the installed signatures of
  `Adabasic_canonical_cli.compile_source`, `Surface.parse_and_compile`, the
  typed residual modules, and `Adabasic_contract_install`. Any new helper
  module is private and absent from `dune build @install`.
- Reuse `Adabasic_contract_install` for the generic UPLC/map artifact set.
  Reject source/output aliasing before any write. Stage all requested files,
  publish them as one transaction, and restore pre-existing files if any
  allocation, backup, or publish step fails.
- Migrate current `examples/adabasic/shared_*.abas` sources only when they can
  state their real policy honestly. A name-selected example must not remain a
  product example. If a policy has no checked structural lowerer, keep its
  source and tests explicitly check-only/historical pending the general
  lowering work; do not preserve a false compile claim.

## TDD and commits

Make one focused trailer-free RED commit before implementation. It must retain
at least these public-route regressions:

1. `SharedPaidTo` with `REJECT "always reject"` fails through both installed
   `Adabasic_canonical_cli.compile_source` and `Surface.parse_and_compile`,
   returns exactly one located `ABAS-E2401`, and cannot emit paid-to semantics.
2. `FamilyAlwaysAccept` with a rejecting body cannot compile as accept-all.
3. `Fc01Vesting` with a teaching-compatible one-REQUIRE body proves that an
   FC01-owner error cannot fall through to the weaker teaching lowerer.
4. An honest `[ACCEPT]` validator compiles from its body, rejects a
   wrong-purpose ScriptContext, and preserves UPLC and verdicts after contract
   or filename rename. A rename may legitimately change source-map `sources`
   and `sourcesContent`; do not require byte-identical maps.
5. Renaming an honestly supported CONTEXT contract preserves UPLC and
   behavior.
6. Mutating a source credential, amount, deadline, action, or terminal changes
   the artifact/observed behavior or produces a located error.
7. A comment or unused-binding mutation does not change supported behavior.
8. Zero-validator, multiple-validator, mixed-CONTEXT, and owned
   structural-lowering errors are final and cannot reach another route.
9. A post-compile publication failure is real: make `OUT.map` a directory
   while `OUT` contains a sentinel. `compile -o OUT --source-map` exits 1,
   keeps stdout empty, preserves the sentinel and directory, leaves absent
   outputs absent, and leaves no stage/backup files. Also pin `-o SOURCE` as an
   early byte-preserving refusal.
10. Run one teaching source under all six declared purposes. Spending succeeds
    and rejects a wrong-purpose context. The other five return exactly one
    located `ABAS-E2402` and no artifacts.
11. Test `PosixTime` at `min_int`, `max_int`, `min_int-1`, `max_int+1`, and
    very large positive and negative values. Only the fitting pair may reach
    conversion; every other value returns exactly one located `ABAS-E2403`,
    empty success stdout, and no artifact changes.
12. Inventory the old generic name-route tests and all four top-level
    `shared_*.abas` examples. Move policy tests to explicit typed contract
    routes, or relabel unsupported sources check-only/historical. Do not leave
    a false generic compile claim to keep the example gate green.

Then make focused GREEN commits. Source/example migrations must be separate
from compiler-route implementation when they are large enough to obscure the
semantic diff. Do not change assertions merely to bless the old name-selected
behavior; preserve their intent against an honest source route or relabel the
fixture as check-only/historical.

## Required probes

Negative:

```sh
adabasic compile hostile-shared-paid-to.abas \
  -o hostile.uplc --source-map
```

Expected: exit 1, empty stdout, one located lowering diagnostic at the
`REJECT` statement, and no artifact changes.

Positive:

```sh
adabasic compile \
  examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas \
  -o honest-paid-to.uplc --source-map
```

Expected: exit 0 through a checked source-owned route. A contract-name-only
mutation preserves policy behavior.

## Required gates

Run with wall-clock bounds:

```sh
timeout 1200 nix develop -c dune exec test/adabasic/test_ox_source_truth_p0.exe -- -runner sequential
timeout 1200 nix develop -c dune exec test/adabasic/test_purpose_overflow_p0.exe -- -runner sequential
timeout 1200 nix develop -c make test-adabasic
timeout 1200 nix develop -c make examples-adabasic
timeout 1200 nix develop -c make test-family-portfolio
timeout 1200 nix develop -c make test-family-native-identity
timeout 1200 nix develop -c dune build @install
timeout 1200 nix develop -c dune exec test/adabasic/test_installed_source_truth_client.exe -- -runner sequential
git diff --check
```

Report exact commands, exit codes, test counts, affected examples, commit
range, and any route that remains check-only. The final worktree must be clean.

## Cleared-review changes required at candidate `ab73adf13`

A fresh GPT-5.6-sol xhigh review rejected the first candidate. Continue from
that candidate only after preserving its RED/GREEN history. Close all four
implementation blockers before requesting another review:

1. `shared_signer.abas` declares `LIST OF PaymentKeyHash MAX 8`, but the
   residual walks an unbounded signer list. Derive a bound-aware backend walk
   from the checked source type. Retain within-bound success and over-bound
   rejection tests, including a matching signer in ninth position.
2. Rename the AdaBasic-only `shared_always_accept.abas` to a non-`shared_`
   stem. The family portfolio enrolls every `shared_*` stem across all four
   languages, and this example is both missing a PasCard peer and vacuous.
   Do not weaken the portfolio or add another language's file from this lane.
3. Make each exact retained `dune exec test/adabasic/...exe` command build and
   locate `adabasic_main.exe` from a clean `git archive`. Test-action-only
   dependencies are insufficient because a warm worktree hides the defect.
4. When a supported signer `REQUIRE` is followed by `REJECT`, report E2401 at
   the `REJECT`, which is the first unsupported statement. Do not attach the
   primary span to the earlier supported requirement.

The cleared review also found that the candidate changes existing test
expectations in `test_contract_context_fc0506.ml`, `test_a4g_fc05_cli.ml`,
`test_a4m_family_fc05_fc06.ml`, `test_a1c_eval_route.ml`,
`test_adabasic.ml`, and `test_a2_properties.ml`. Those corrections remain
approval-gated under the project test rule. Keep them isolated and do not
rewrite or discard them while waiting for approval. The unchanged source-map
size-pin failures in `test_a4f_fc01_vesting.ml` and
`test_a4e_signer_envelope.ml` reproduce at the pre-candidate base and require
a separate approved correction or an explicit gate waiver.

### Candidate continuation at `d1c16222c` (2026-08-30)

The three non-approval corrections are now implemented in isolated commits:

- `b0b360476` adds RED coverage for the MAX-8 ninth signer and the E2401
  REQUIRE-then-REJECT primary span.
- `b9ea29ba4` carries the checked signer-list maximum into the residual walk
  and makes the first unsupported statement own E2401. The focused suite is
  20/20.
- `d1c16222c` makes the source-truth, purpose-overflow, and generic atomic
  suites depend on and locate the real CLI through the Dune build graph. From
  an empty `git archive`, those suites pass 20/20, 23/23, and 7/7; the CLI is
  built in that archive.

The candidate remains unmergeable pending cleared review and explicit test
approval. `make test-adabasic` has only the two pre-candidate source-map pin
failures: A4f `2651→2624`, A4e A4c `3083→3057`, and A4e A4d `7499→7444`.
`make test-family-portfolio` has only the two expected
`shared_always_accept` failures: the AdaBasic-only stem is missing in the
other languages and an always-accept vector comparison is vacuous. The
recommended repair is to rename it to a non-`shared_` stem and update its
AdaBasic references, not weaken the portfolio or add vacuous peers. The six
existing expectation-file migrations listed above also still need explicit
approval. Examples, native identity 4/4, installed client 1/1, `@install`,
diff check, ACL scan, and trailer scan pass.

### Cleared re-review of `d1c16222c` — one production blocker

A fresh GPT-5.6-sol xhigh review returned **REQUEST CHANGES** for one new
artifact-truth defect. `Backend_input` defines Source Map v3 `file` as the
generated UPLC output path, but the AdaBasic lowerers set it to
`source_filename ^ ".uplc"`. The CLI then publishes that unchanged beside
the caller's actual `-o` path. A successful probe requested
`actual-output.uplc`, published `actual-output.uplc.map`, but the map named
`shared_always_accept.abas.uplc` as its generated file.

Add a RED CLI regression that compiles to an unrelated absolute output name
and requires the parsed map `file` to equal that exact requested output path.
Cover the generic structural route and each retained source-owned residual
route affected by the shared builder. Fix ownership at publication or by
passing the real output identity into lowering; do not derive it from the
source filename and do not rewrite an already serialized map with string
replacement. Preserve atomic publication. Request another cleared review
after the fix. The reviewer approved the remaining production behavior but
did not approve the example, expectation, or size-pin changes above.

## Non-goals

- OX-F04 command-namespace retirement
- OX-F05 mandatory `END IF`
- `DIM` rebinding, definite-assignment, and SSA-lowering changes
- General functions, records, collections, or `Basic_core` lowering
- Installed legacy API/module removal
- Frontend-independent evidence regeneration
- Making `PosixTime` non-negative; this slice preserves the current signed,
  arbitrary-precision source domain and checks only the unavoidable host-width
  boundary.
- General non-Spending evaluation fixtures or all-six-purpose lowering.

## Required semantic commit sequence

Keep the reviewable RED/GREEN boundaries visible:

1. `test(adabasic): expose canonical source-truth fallthroughs` (RED).
2. `fix(adabasic): make canonical lowering checked-source-owned` (GREEN).
3. `test(adabasic): expose purpose and PosixTime width lies` (RED).
4. `fix(adabasic): enforce Spending purpose and checked integer width` (GREEN).
5. `test(adabasic): expose partial generic artifact writes` (RED).
6. `fix(adabasic): install generic artifacts transactionally` (GREEN).
7. A separate example/old-route test migration commit.
8. An installed-client compatibility test and gate commit when not already
   covered by an earlier RED.
