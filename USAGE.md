# CABOL Compiler Usage

> **Deployment**: For Midnight installed CLI and Cardano UPLC deployment
> workflows, see [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md).

## Release packaging (0.9.2)

Portable static release binaries (cabol, pascard, adabasic, cardalog,
karda, cardaql, uplcc, spada, forthano, lamada, linada, adatalk, objuplc,
cabol-dap — fourteen binaries) are built hermetically from `.#cabol-static`
(`pluc` overridden with `path:./nix/no-pluc`; Darwin binaries link only
`/usr/lib` system libraries, Linux binaries are fully static):

```bash
make package-release        # dist/cabol-0.9.2-<os>-<arch>.tar.gz + dist/SHA256SUMS.txt
make package-release-check  # also extracts clean, re-verifies checksums/linkage, runs --version on every binary
make package-vscode         # validates editors/vscode at 0.9.2 and builds dist/cabol-vscode-0.9.2.vsix
```

`dist/` is gitignored. Direct entry points:
`scripts/package_release.sh [--version V] [--out-dir DIR] [--check]`
and `scripts/verify_vscode_ext.py [--build-vsix] [--out-dir DIR]`.
`packaging/homebrew/cabol.rb` is the Homebrew formula template; fill its
per-platform `sha256` placeholders from `dist/SHA256SUMS.txt` at publish
time. The Midnight live ZK prover shootout (`shootout.rs`) enrolled
93/93 executed parity checks across `01-counter`, `02-witness-auth`,
`03-map-vault`, `04-shielded-escrow` × 5 languages (46 verified accepts
with real proofs, 47 sound refusals) against live `compactc 0.31.1`.

## uplC C99/C11 frontend (`uplcc`, `.upc`)

`uplcc` compiles statically bounded C99/C11 validators through the shared
`Cardano_ir` → CPS → UPLC backend. The default target is
`#pragma target cardano-uplc-v3`; validators declare their Plutus V3 purpose
with `[[plutus::validator(spending)]]` (also minting, certifying, rewarding,
voting, and proposing). `const T *` parameters are borrowed struct views,
not runtime pointers. Signed integer arithmetic is non-wrapping; `/` and `%`
truncate toward zero as in C99.

The on-chain subset supports local scalar/record assignment, static acyclic
helpers, `if`/`else`, tag-checked `switch`, and structural or constant-bound
`for` loops. Nonempty cases require `break` or `return`. Loop state preserves
`break`, `continue`, early returns, and lexical shadowing. A loop cannot
reassign its collection or change its induction variable. Raw pointers,
address-of, stack arrays, heap allocation, `while`, and floating-point types
are rejected with source locations.

Records use `Constr(0, fields)` unless `[[plutus::constr(k)]]` selects another
tag. A tagged union has exactly an enum field and a union field: enum values
and union members correspond in declaration order, and trailing enum values
without union members have empty payloads. Union members are readable only
in their corresponding `switch` case. Nested records and variants use the
same rules. `list_t(T)` exposes `.len` and `.items[i]`; `map_t(K,V)` exposes
entry `.key`/`.value` through `.items`. List traversal preserves duplicates;
map entry order follows the shared IR and is not a transaction ordering API.

`uint8_t`, `uint32_t`, and `uint64_t` use explicit modular widths. Integer
bitwise operations require these unsigned types; mixed widths use the wider
operand, while shifts retain the left operand's width. Bytes use PV11
bitwise builtins. C byte escapes or `bytes("hex")` construct byte strings.
Fixed hash aliases check their widths at decode boundaries. `str_t` uses
UTF-8 at Data boundaries and Plutus String builtins for text equality and
`plutus_append_string`; `plutus_encode_utf8`/`plutus_decode_utf8` convert text
and bytes. Decoding follows the shared backend's shallow, demand-driven rules.

Under `#pragma target uplcrane-v1` (or `--target uplcrane-v1` /
`uplcrane-v1-ext`), `uplcc` instead lowers an `int main(void)` entry point
directly to UPLC through the shared `Foreign_ffi`/`Ffi_program` substrate:
`extern "<lib>" <ret> <sym>(<params>);` declarations (including fixed-width
integers, `const char *`, `void *`, `float`/`double` raw-bit CIFs, and
struct-by-value returns such as `ldiv_t` sliced with
`Foreign_ffi.extract_field_term`), plus the `ffiAlloc`, `ffiStore32`,
`ffiLoad32`, and `ffiFree` intrinsics. Unused externs never `ffiOpen`.
Any `extern` or intrinsic on `cardano-uplc-v3` fails with `FFI-E4001`;
variadics on `uplcrane-v1` fail with `FFI-E4005`. `--flat` emits gated
Flat bytes for uplcrane targets. The live uplcrane end-to-end suites
(`test/backend/test_uplcrane_live.ml`,
`test/backend/test_cross_family_ffi.ml`,
`test/uplc_c/test_uplc_c_uplcrane.ml`) execute generated programs on the
uplcrane companion binary resolved from `UPLCRANE_BIN`; the suites
skip when the variable is unset and fail closed if it is set but the
path is missing.

```bash
nix develop -c dune build -j 1 @install
uplcc compile examples/uplc_c/vesting.upc -O3 -o vesting.uplc
uplcc compile --target uplcrane-v1 --flat ffi_main.upc -o ffi_main.flat
uplcc compile --target uplcrane-v2 --cpp -D__UPLC_V2__ --flat -o doom_native.flat doom_guest.c
uplcc -h
uplcc check -I include contract.upc
uplcc run contract.upc --context @context.cborhex
uplcc eval --pluc contract.upc --context @context.cborhex
uplcc cost contract.upc --context @context.cborhex
uplcc compile --unchecked -O1 contract.upc
uplcc compile --flat contract.upc -o contract.flat
uplcc test contract.upc --pluc
uplcc blaster contract.upc -o proof-project
```

Under `--target uplcrane-v2` (tag-127 substrate, 31 extended builtins),
`uplcc compile --target uplcrane-v2 --cpp -D__UPLC_V2__ --flat -o doom_native.flat doom_guest.c`
preprocesses C through the `--cpp` bridge (`clang -E -P -std=gnu11 -D__UPLC_V2__ -target wasm32`)
with `-D NAME[=VAL]` defines and `-I DIR` include paths, and lowers the
result natively to Flat bytes. The 7-Language Polyglot Hydra DOOM suite in
`examples/hydra_doom/` exercises all seven frontends together (CABOL escrow,
PasCard lobby, AdaBasic orchestrator, CardaLog referee, Karda telemetry,
CardaQL treasury, uplC tic-batch codec); see `test/hydra_doom/`.

Flags may precede or follow the source path. Text compilation always writes
`OUTPUT.uplc.map` beside `OUTPUT.uplc`; Flat output has `OUTPUT.flat.map`.
`--stdout` emits only the selected UPLC or Flat representation. `--checked`
restores check classes suppressed by `--unchecked`. Includes use the current
source directory and the ordered `-I` paths. Object macros, conditional
includes, and backslash-newline splices follow the preprocessing path.

Inline tests use a directive payload and the shared family test runner:

```c
#pragma test "default context": EXPECT ACCEPT
#pragma test "early unlock": SET validity_lower = 0; EXPECT REJECT
#pragma blaster invariant "NoEarlyUnlock": \
    plutus_starts_at_or_after(ctx, d->lock_time)
```

Test context fields and defaults are the family runner's fields (`deadline`,
`beneficiary`, `signatories`, `fee`, `validity_lower`, `validity_upper`, etc.).
The Blaster adapter supports safety invariants made from integer comparisons,
interval fence calls, and `&&`; it emits a proof project and does not claim
that the generated proofs have run. Unsupported annotations produce located
errors. `#pragma target uplcrane-v1` / `uplcrane-v1-ext` and `extern "lib"`
are preserved by the parser for Wave 1A integration; this frontend revision
reports unsupported native code generation. On-chain `extern` declarations
are rejected with `FFI-E4001`. There is no C runtime shim or `--enable-rt`.

## Obj-uplC frontend (`objuplc`, `.m`)

`objuplc` compiles Objective-C-style message-passing validators to the
same Plutus V3 UPLC substrate as every other frontend. Plutus `Data`
schemas are declared with `@record Name { ... }` and
`@variant Name { Case(Type field) = tag, ... }`; `@validator(purpose)`
opens a validator and `@implementation Name ... @end` carries one method
per purpose (`spending`, `minting`, `certifying`, `rewarding`, `voting`,
`proposing`). Code inside methods is C-like (`if`, `switch`/`case`,
bounded `for (TxOut o in [tx outputs])` folds, `return`) with
Objective-C message sends in brackets — `[self txInfo]`,
`[tx isSignedBy:datum.beneficiary]` — and `require(...)` guards that
reject on failure. Deployment parameters are declared with
`@params { ... }` (supplied from the compile-time sidecar, never source
text), opaque datum/redeemer types with `@opaque`, and explicit
`@encode(value)` / `@decode(data)` conversions between records and
Plutus `Data`. The Midnight ZKIR target uses `@target(midnight-zkir-v1)`
with `@ledger`/`@argument` declarations (see the thirteen-language
Midnight section below).

```bash
objuplc compile -O3 examples/obj_uplc/vesting.m -o vesting.uplc
objuplc compile --unchecked -O3 examples/obj_uplc/auction.m -o auction.uplc
objuplc check examples/obj_uplc/escrow.m
objuplc test examples/obj_uplc/treasury_split.m
```

Shootout ABI examples live in `examples/obj_uplc/` (`vesting.m`,
`escrow.m`, `mint_policy.m`, `treasury_split.m`, `auction.m`). In the
browser, Obj-uplC is the `TurboObjUplC` edition on turbo.cabol.dev
(`?lang=objuplc&contract=vesting`); on cabol.dev it is the thirteenth
floppy and row of the measured 13×5 HI-SCORES tables (pinned
`pluc 0.2.0`, `-O3` checked and `--unchecked`).

## Basic Commands

### Compile to file (default)
```bash
cabol compile contract.cabol
# Creates: contract.uplc
```

### Compile with custom output name
```bash
cabol compile -o myvalidator.uplc contract.cabol
# Creates: myvalidator.uplc
```

### Compile to stdout (old behavior)
```bash
cabol compile --stdout contract.cabol
# or
cabol compile -o - contract.cabol
```

### Generate source maps
```bash
cabol compile --source-map contract.cabol
# Creates: contract.uplc and contract.uplc.map
# Default: single-line UPLC with full V3 source-map alongside.
```

### Pretty-print UPLC output
```bash
cabol compile --source-map --pretty contract.cabol
# Creates: contract.uplc (multi-line, indented) and contract.uplc.map
# The same V3 mappings, just with line/column positions referring
# to the pretty layout. Used by the LSP's side-by-side UPLC view.
```

### Disable optimizations
```bash
cabol compile --no-optimize contract.cabol
```

### Optimization level
`cabol`, `pascard`, `adabasic`, `karda` and `cardalog` compile at O3 when
neither `-O` nor `--no-optimize` is given. `-O LEVEL` (0, 1, 2, 3) and
`--no-optimize` (same as `-O0`) are unchanged. The four languages take those
two options on `compile`, as `cabol` does.

### CardaQL (`.upql`, v0.8.0)

`cardaql` is the family's SQL-92 frontend. It compiles read-only assertions over
Plutus V3 ledger relations through `Cardano_ir` and the shared CPS backend.
SQL remains forbidden in the other language frontends.

```sh
nix develop -c dune build -j 1 @install
nix develop -c dune exec cardaql -- check examples/cardaql/sell_nft.upql
nix develop -c dune exec cardaql -- compile -O3 examples/cardaql/vesting.upql -o vesting.uplc
nix develop -c dune exec cardaql -- run --context @context.cbor.hex examples/cardaql/vesting.upql
nix develop -c dune exec cardaql -- cost examples/cardaql/vesting.upql --context @context.cbor.hex --pluc
nix develop -c dune runtest -j 1 test/cardaql/
```

Flags may precede or follow the source. `compile`, `check`, `run`/`eval`,
`cost`, `test`, `blaster`, and `version` use the family command vocabulary.
`compile -o OUT` also writes `OUT.map`; `--map-output MAP` selects another
map path. `--flat` writes binary Flat instead of textual UPLC. `-O0` through
`-O3` select optimization; bare `--unchecked` disables all runtime check
classes, while `--unchecked=CLASS,...` and `--checked=all` retain the shared
family policy. Static SQL checks always run.

Declare `TARGET CARDANO_UPLC_V3;`, record/variant types, and one
`CREATE VALIDATOR name (PURPOSE) [DATUM alias Type] [REDEEMER alias Type] AS`.
Each `ASSERT label: expression;` must hold. All six V3 purposes are supported.
Queries preserve list multiplicity; output/input asset joins traverse only
the assets of their current UTXO. `PAYS_PKH`, `PAYS_SCRIPT`, and
`HAS_DATUM_HASH` are total on mixed outputs. Nullable comparisons fail to
match absent values; negated nullable comparisons need an explicit presence
guard. `SUM`, `MIN`, and `MAX` require `COALESCE`; `COUNT(*)` is zero on empty.
Use `VALIDITY_STARTS_AT_OR_AFTER` and `VALIDITY_ENDS_BEFORE` for interval fences.

Recursive CTEs, Cartesian scans, dynamic grouping, and imperative DML/DDL
are rejected. Map-backed relations have no positional `idx`, `ORDER BY`,
`LIMIT`, or `OFFSET`. See [examples/cardaql](examples/cardaql) for vesting,
escrow, minting, a typed auction, and NFT sale assertions covering payment
and delivery.

Inline unit tests use SQL comments and the shared test runner:

```sql
-- @test 'fee accepted'
-- @set fee = 2
-- @expect accept
-- @end
```

`BLASTER INVARIANT label: expression;` declares a safety obligation; it does
not add a runtime assertion. `cardaql blaster FILE -o DIR` compiles each
invariant independently and emits Lean implications from validator acceptance
to invariant acceptance. The manifest marks these as emitted, not proved.
The generated CEK computations have an explicit fuel bound; proof completion
and replay of any counterexample are separate steps.

### SPADA (`.ada`, SPARK/Ada)

`spada` is the family's SPARK/Ada frontend: single-file
`package P is ... end P; package body P is ... end P;` contracts over
nominal range-constrained types (`type Lovelace is range 0 .. 45_000_000_000_000_000;`,
`subtype Basis_Points is Natural range 0 .. 10_000;`, `Posix_Time`),
explicit conversions only, and SPARK contracts (`Pre`/`Post`/
`Contract_Cases`/`Global`/`Depends`, `Ghost` helpers). It compiles
through the shared `Cardano_ir` → UPLC backend; the pure-OCaml
`cabol.spada` library (zarith only, no `unix`/`yojson`) also backs the
browser worker, LSP, DAP and Blaster routes.

```bash
nix develop -c dune exec -j 1 -- spada check examples/spada/treasury_split.ada
nix develop -c dune exec -j 1 -- spada compile -O3 examples/spada/vesting.ada -o vesting.uplc
nix develop -c dune exec -j 1 -- spada eval examples/spada/escrow.ada --datum <CBOR-HEX>
nix develop -c dune exec -j 1 -- spada cost examples/spada/vesting.ada
nix develop -c dune exec -j 1 -- spada test tests.ada
nix develop -c dune exec -j 1 -- spada batch -o out/ examples/spada/*.ada
nix develop -c dune exec -j 1 -- spada blaster examples/spada/treasury_split.ada -o proof-project
make test-spada examples-spada check-spada
```

Proof modes (never overloaded onto `--checked=`):

- `--proof=erase-proven` (default): runtime checks whose verification
  conditions are `PROVED` are erased; `UNPROVED` checks stay as
  runtime guards; `REFUTED` VCs and unprovable `Ghost` VCs are errors.
- `--proof=audit`: emit every check (superset of erase-proven output).
- `--proof=strict` (alias `--spark-gold`): every `UNPROVED` VC is an error.
- `--checked=all` implies `--proof=audit`.
- `--proof-report=text|json` prints the VC classification report.

Inline tests are Ada line-comment annotations, mirroring CardaQL:

```ada
-- @test 'after deadline accepts'
-- @set beneficiary = 0x82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b
-- @set signatory = 0x82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b
-- @set deadline = 1000
-- @set validity-lower = 2000
-- @expect accept
-- @end
```

`spada blaster FILE -o DIR` compiles the validator together with its
`Post`/`Contract_Cases` safety invariants (each with `Fn'Result`
replaced by `True`) as separately compiled predicates and emits Lean
implications from validator acceptance to invariant acceptance via the
shared `emit_compiled_invariants` seam. Emitted, not proved.

Measured proof-erasure savings: Plutus V3 execution on pinned `pluc`,
`-O3`, erase-proven vs audit on the first accept scenario. Absolute
erase-proven costs are the `-O3` checked compile figures:

| Contract | CPU (erase-proven) | Mem (erase-proven) | Flat bytes | CPU saving vs audit |
| --- | ---: | ---: | ---: | ---: |
| `vesting` | 6,745,744 | 32,767 | 325 | −27.8% |
| `escrow` | 14,012,004 | 55,427 | 574 | −32.3% |
| `treasury_split` | — | — | — | −24.5% |
| `payout_invariants` | — | — | — | −29.9% |

(`treasury_split`/`payout_invariants` savings are CPU-only headline
figures; see `test/spada/test_spada_vc.ml` for the proving VCs behind
them, including the McCormick basis-points conservation proof.)

### Unified family CLI

All thirteen installed binaries — `cabol`, `pascard`, `adabasic`, `cardalog`,
`karda`, `cardaql`, `uplcc`, `spada`, `forthano`, `lamada`, `linada`, `adatalk`,
`objuplc` — share one subcommand vocabulary. Flags are order-independent:
they may appear before or after the positional `FILE` on every subcommand.

| Subcommand | Behaviour |
| --- | --- |
| `version`, `--version` | Print `<tool> <version> (language_id=<id>)` and exit 0 |
| `check [--unchecked CLASSES] FILE` | Parse + check only; exit 0 when valid, non-zero with a located diagnostic when not; writes no artifact |
| `compile [-O3] [--unchecked CLASSES] [--source-map] -o OUT FILE` | Compile to UPLC; `--source-map` also writes `OUT.map` (a V3 source map) |
| `run`, `eval` (alias) | Compile and evaluate; prints `run:`/`eval: Success(unit)` or `Failure(...)`, exit 0 only on success |
| `cost` | Compile and print `flat_bytes=…`, `ast_size=…`, `cpu=… mem=…` |
| `test [--cases N] [--seed N] [--max-shrinks N] [-O LEVEL] [--unchecked/--checked …] [--pluc] FILE` | Compile the source with its inline tests stripped, then evaluate the inline unit/property tests against the compiled UPLC; exit 0 only when all pass |
| `blaster [FLAGS] FILE -o OUT_DIR` | Emit a Lean 4 + Blaster project from the source's theorem surface (see [Blaster theorem verification](#blaster-theorem-verification)) |
| `batch [-o DIR] FILE...` (`spada` only) | Compile each file (to `DIR/<stem>.uplc` with `-o`), print `<file> ok` per file; exit 1 if any file fails |

```bash
pascard run --datum d87980 --redeemer 00 contract.pascard
pascard run contract.pascard --datum d87980 --redeemer 00   # same thing
karda   cost contract.karda -O3 --datum d87980
cabol   compile contract.cabol -O3 --unchecked ledger-context -o out.uplc --source-map
```

`blaster` and `test` are the same kind of subcommand on all thirteen binaries.
Flags may precede or follow `FILE`. The Blaster theorem surfaces and the
full flag list are under
[Blaster theorem verification](#blaster-theorem-verification).

`test` runs the inline tests declared in the source itself (unit tests
and `FORALL` properties over generated datum/redeemer/context values,
shrunk on failure). Inline tests are stripped before compilation, so
`compile` output is byte-identical with or without them. Defaults:
`--cases 100`, `--seed 42`. Parse errors in the contract exit 2; a
failing test or a compile failure exits 1. The shared implementation
lives in `src/testing/` (`cabol.testing`); per-language test syntax is
documented there and in each frontend's test suite
(`test/testing/test_testing.ml`).

The browser engine (`src/wasm/`, `nix develop .#wasm`) compiles the same
thirteen frontends to a `js_of_ocaml` worker bundle with compile, check,
eval, test, and DAP surfaces behind one `postMessage` protocol:

```bash
nix develop .#wasm -c dune build --profile=browser -j 1 src/wasm/cabol_browser_worker.bc.js
nix develop .#wasm -c node src/wasm/test_worker.mjs   # protocol self-test
```

See `src/wasm/README.md` for the protocol and the shipped-bundle notes.

Evaluation inputs are Plutus Data CBOR hex, `@FILE` to read the hex from a
file, or a path to a file containing hex: `--datum`, `--redeemer`, and
`--context` (a full ScriptContext; datum/redeemer are otherwise folded into
a synthetic spending context). With evaluation inputs, `run`/`eval` use the
in-tree reference evaluator; `--pluc` forces the external `pluc` evaluator.
Legacy exception: `cabol run FILE` with no inputs (and no `--`) still shells
out to `pluc` as before. `--datum=HEX` equals `--datum HEX`. Karda also
accepts `--map-output MAP` as the explicit spelling of the source-map path.

### Thirteen-language editor support (LSP + debugger)

The VS Code extension (`editors/vscode/`, version `0.9.2`) registers all
thirteen languages
(`.cabol`, `.pascard`, `.abas`, `.clog`, `.karda`, `.upql`, `.upc`, `.ada`, `.4th`, `.lama`, `.lina`, `.atalk`, `.m` — Obj-uplC, matched by first line) with grammars and
the unified `cabol-lsp` server (diagnostics, hover, symbols,
go-to-definition, completion, semantic tokens, folding, live UPLC
side-view). Set `cabol.server.path` if `cabol-lsp` is not on `PATH`.

`cabol-dap` is the shared Debug Adapter Protocol server: it compiles
any of the thirteen languages in memory at `-O1` by default (`optLevel`
0–3 in the launch configuration), then runs a steppable CEK machine
over the in-tree reference evaluator with source-mapped breakpoints
(`verified` with the exact resolved line), `continue`/`next`/
`stepIn`/`stepOut`, lexical `Locals` inspection (readable Plutus
`Data`/`Int`/`Bytes`/`Bool`/`Constr`/`Value` values), an `ExBudget`
scope (`cpu`, `mem`, `delta_cpu`, `delta_mem`, `step`, `kind` —
charged per entered UPLC node at the Plutus CEK step price), and
`evaluate` for `$cpu`/`$mem`/`$delta_cpu`/`$delta_mem`/`$step` or a
variable name. Launch fields: `program` (source path), optional
`datum`/`redeemer`/`context` (Plutus Data CBOR hex, folded into a
synthetic spending ScriptContext like `run`), `optLevel`,
`stopOnEntry`, and `unchecked` check-class names. The extension
registers the `cabol` debugger for all thirteen languages; set
`cabol.dap.path` (default `cabol-dap`) if it is not on `PATH`.
End-to-end protocol transcripts live in `test/dap/`.

### CABOL compilation through Cardano IR

All Cardano commands and the language server use the same compiler.
CABOL lowers to Cardano IR, which produces CPS for `compile_from_cps`.
The `cps` command prints that intermediate program. For example,

```bash
cabol compile -O3 --source-map \
  comparison/v3-bench/contracts/cabol/vesting.cabol -o vesting.uplc
```

Remove `--backend=legacy-cps` from scripts. It now fails with
`CABOL-BACKEND-RETIRED` before compilation. The explicit spelling
`--backend=cardano-ir` remains valid for compile, batch and watch.
Unsupported constructs still stop compilation with the diagnostic
`CBL-CIR-FALLBACK`. The compiler never retries another lowering.
Check the new script hash, execution budget and source map when
recompiling an existing deployment.

Run `nix develop -c make test-cabol-cir-features` for focused language
tests, including CALL results and CPU, memory and Flat size limits.
`make test-cabol-cir` also exercises runtime equivalence, validity
endpoints, batch mode and options, compares V3 benchmark verdicts and
enforces the auction budget.

When recompiling, check the declared bounds on signatures and asset
lookups. A matching entry beyond the declared prefix cannot satisfy
these checks. The evaluator can still incur traversal costs beyond
that prefix. VALIDATE TIME-RANGE uses the ledger interval even if the
datum contains a field named TX-INFO.

`make test-cabol-cir-parity` compiles every source in
`test/contracts` against an archived CLI at O3. It also runs every
corpus battery at O3 and O1, requiring a battery for each corpus source
and fewer than 16,384 Flat bytes per O3 Cardano IR script. A separate check
exercises CU-229 at a two-leaf root. A compiler fallback fails the target.
The size limit covers the script alone. The rest of a transaction takes
additional space.

`make test-sibling-corpus-flat` measures the raw Flat bytes of each
PasCard, AdaBasic, CardaLog and Karda O3 corpus deployment using its
battery parameters. Set `FAMILY_BIN_DIR` to a directory of built CLIs
to skip the build. The check requires fewer than 16,384 bytes per
script. It counts recorded gaps separately. Run each language’s live
corpus checks to verify the recorded refusals and runtime outcomes.

The Make targets build an independent reference from Git revision
`9865d8420` under `_build/reference` on first use. Set
`CABOL_LEGACY_CLI` to an existing reference executable to use it
instead. A shallow checkout needs that executable or the pinned commit.
The installed compiler needs neither.

The compile comparison in `make test-cabol-cir` runs up to four archived
compiler processes at once. Set `CABOL_CIR_ARCHIVE_JOBS` from 1 to 8 to
adjust concurrency. Only the archive runs in parallel. IR validation and
diagnostics stay in source order. The standalone OUnit executable uses
one job by default. Set `CABOL_PHASE_TIMINGS=1` for per-source timings
of parsing, archive execution, lowering and validation.

After building the reference, run a compile check or a single battery with

```bash
export CABOL_LEGACY_CLI="$PWD/_build/reference/cabol-9865d8420"
python3 scripts/test/test_cabol_cir_parity.py --section contracts --require-lowered
python3 scripts/test/test_cabol_cir_parity.py --section corpus \
  --unit CU-154-plutus-apps-use-case-vesting
```

For a focused comparison, add `--supported-only` to skip legacy compilation
where Cardano IR explicitly refuses the source. To require complete lowering
and batteries for the corpus sources, run the script with
`--section corpus --require-lowered --require-batteries`.

Read the coverage counts alongside the verdicts. An explicit compiler
refusal or a missing battery leaves that unit unverified. A matching verdict
only establishes agreement for the tested context and parameters.
For instance, the CU-229 sidecar binds `FORESTRY-ROOT` to the empty tree.
Run `python3 scripts/test/test_cir_forestry.py` to check the two-leaf root
separately. Use the intended root when compiling a different deployment.

To compare a candidate against a saved compiler, use `--legacy-cabol`
with either the parity runner or the auction profiler. Only the reference
executable receives `--backend=legacy-cps`. The candidate receives
`--backend=cardano-ir`. The scripts require the reference path via this option or the environment.
The parity JSON records both executable paths and SHA-256 digests.

```bash
python3 scripts/test/test_cabol_cir_parity.py --section bench \
  --cabol _build/default/src/cabol.exe --legacy-cabol /path/to/saved/cabol \
  --json-out /tmp/cabol-comparison.json
```

To measure the V3 benchmark auction's first bid on both routes, run

```bash
dune build -j 1 src/cabol.exe src/tools/cost_trace/cost_trace_main.exe
python3 scripts/test/test_cir_profile.py --work /tmp/cabol-auction \
  --json-out /tmp/cabol-auction.json
```

The profile separates compiler timings from the pinned evaluator's CPU
and memory costs. It also reports Flat bytes and attributes execution
costs using the source map. Use `--no-attribute` to omit the tracer.
Add `--check-budget` to enforce the O3 Cardano IR limits of 2,798 Flat
bytes and 45,000,000 CPU for `A1-first-bid`. Both routes must compile and
accept the bid. The profile prints the evaluator path so you can verify
which cost model produced the result.

### Benchmark and corpus dashboard

The [Wave 4e tables](comparison/v3-bench/results/wave4e/REPORT.md) compare
the five Cardano IR compilers before and after optimization. Select O1 or
O3 in the dashboard to compare the same level across both builds. The
seven references use the same canonical TxOut vectors at both levels. See the
[V3 runner instructions](comparison/v3-bench/README.md#wave-4e) to repeat
the 62-vector run for each compiler.

Open [the dashboard](docs/benchmark-dashboard.html) locally. To regenerate it
from the saved results and corpus ledgers at the named Git revisions, run

```bash
python3 scripts/gen_benchmark_dashboard.py --self-test
python3 scripts/gen_benchmark_dashboard.py
```

This requires the project history. To preview measurements from a different
run, use `--overlay path/to/results.json --out /tmp/cabol-preview.html`.
The overlay applies to the latest O3 snapshot. The dashboard lists the
overlay and the cells it replaced. The auction
workload is the benchmark contract under `comparison/v3-bench`. CU-005 in
the corpus is a separate program.

### Reject kind (D2)
At default/O3 level, a kind probe is dropped where the guarded builtin
rejects the same input (for example `unConstrData` on a non-`Constr`,
`unIData` on a non-`I`, `unBData` on a non-`B`, `unListData`/`unMapData`
on the wrong kind, `headList`/`tailList` on an empty list): the
transaction is still rejected, by an evaluator fault instead of the
named check. `-O0`/`-O1` keep every named check. A probe whose value
flows somewhere a wrong kind would not fault (compared with
`equalsData`, passed to a function, stored) is never dropped. Fee and
size tables report the default level with this rule and `-O1` strict.
Debug-only bisection: `CABOL_DEBUG_D2_DISABLE=1` keeps every named
check at every level, restoring the pre-D2 bytes; only cross-version
byte-identity comparisons use it, never shipped builds.
`CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1` restores the pre-P4
(`333fe80be`) mint-currency `unBData`/`bData`/`equalsData`/error arm and
the certifying/proposing `unIData`/`iData`/`equalsData`/error arms in the
CABOL preamble, recovering the pre-P4 bytes; same scope (byte-identity
comparisons only, never shipped builds).
`CABOL_DEBUG_DATUMNONE_DISABLE=1` forces the V3 spending preamble onto
the require-Just datum path even when the body never reads its datum,
restoring the pre-lane-95 bytes; same scope (byte-identity comparisons
only, never shipped builds). The switch is environment-only: no
installed API exposes or toggles it.
```bash
pascard   compile FILE.pascard [-o OUT.uplc] [-O LEVEL | --no-optimize]
adabasic  compile FILE.abas    [-o OUT.uplc] [-O LEVEL | --no-optimize]
karda     compile FILE.karda   [-o OUT.uplc] [-O LEVEL | --no-optimize]
cardalog  compile FILE.clog    [-o OUT.uplc] [-O LEVEL | --no-optimize]
```
The level applies to every `compile` route of the language that reaches the
shared backend, including `--source-map` and the `--family-diagnostic
--source ...` public profile (give `-O LEVEL` there too); adabasic's
`contract compile`, `program compile` and `compile-contract` take it as well.
It is passed down as an argument of the compile call, never as ambient state.
An explicit level is honoured exactly: it also replaces the backend's
`BE-OPT-FORCE` raise of map-less residual artifacts to O3. The source map is
always regenerated from the optimized term, so it describes the emitted UPLC
at every level (as in CABOL), with fewer named entries at O2/O3. For full
source maps, compile with `-O1`. The options
are recognised only where the command's own grammar expects a flag: a file or
an output named `-O` or `--no-optimize` (`--source -O`, `-o -O`) keeps its
old meaning, and nothing after `--` is read. Exit statuses are CABOL's, on
every compile route including the public profile: an invalid level is refused
(`Invalid optimization level: 9 (valid: 0-3)`, exit 1) and a missing level
exits 2 (`option '-O' needs an argument.`), both with the tool name in front.
If pascard, adabasic or karda finish at a level other than the one requested,
they say so on stderr ("was not applied"). `check`, `eval` and `cost` take
no level. The flagship evidence routes take the same `-O LEVEL` /
`--no-optimize` spelling: cardalog `plan --flagship ...` (other `plan`
forms take no level). Karda's `plan --flagship ...` and
`audit-normalize --flagship ...` variants are retired (lane 90 r30):
they refuse located `KARD-SURFACE-RETIRED`, naming the locked forward
surface, and write no artifact; the locked `plan` / `audit-normalize`
forms (no `--flagship`) are the shipping route.
CardaLog ships only the locked surface through the `cardalog`
executable (release surface; the OCaml library is internal and carries
no guarantees): a bounded typed policy Horn subset of Prolog (LD-D1)
spelled as a locked module (`:- module`, `:- use_module`,
`:- plutus(v3).`, `:- export_validator/1`) with schema-scoped compound-term
heads, separate `:- argument/4` modes (`in`/`out`) and `:- determinism/2`
(`det`/`semidet`/`multi`/`nondet`) directives (no Mercury `pred ... is ...`
declarations), `:- traversal_bound/2` bounded traversals, and fail-closed
rejection. A called relation with no clauses is the located `CLOG-E3013`
error, which names the sanctioned deployment-parameter form `:- param(p/n)`
(CLG-28): declare each deployment value (deadline, threshold, price)
as `:- param(name/1).` with its `:- argument/4` mode, and supply the value
only from the deployment sidecar (`cardalog compile FILE --params
deployment.json`, SUB-PARAM-1 — values never appear in source). Without a
sidecar the compile serves the curried audit form with a `BE-PARAM-AUDIT`
warning (not deployable); with one, the applied instance is the deployable
artifact (hash-after-apply). Every artifact at default and `-O1` loads in
the pinned evaluator. Plan and compile share one checked canonical plan
(LD-D2): `cardalog plan FILE` shares compile ownership, so on a locked
module it refuses with CLOG-LOCKED-ROUTE (the locked route is `check`,
`compile`, `cost`, `map`); the rendered plan carries only artifact metadata
(route, stamp, byte sizes, fingerprint) and never atoms.
O3 compiles are slower than O1 (about 8x total compiler time on the example
corpus, excluding CU-229; worst cases CU-132 32.3 s -> 490.4 s and CU-181
3.6 s -> 47.5 s) while the emitted code is cheaper on-chain; the latency is
tracked as a follow-up item in lode/DEBT.md. Successful default/O3 compiles
omit optimizer statistics: no statistics note is printed (diagnostics still
go to stderr as before).
All five compilers target Plutus V3 at protocol version 11: the emitted
UPLC 1.1.0 program uses the `case` term and the `dropList` builtin, so it
needs a PV11 evaluator (the fixed `pluc` accepts both). At O3 only (the
default for every language), after the optimizer fixpoint and before CSE
and builtin sharing, seven rewrites run. A `chooseData` kind test in the
in-tree 7-argument emission (six lambdas over constants) drops the lambdas
for Plutus' real 6-argument form, and an `equalsInteger` comparison of such
a test (integer-constant branches) against an integer constant folds to a
6-argument `chooseData` over five `Bool` constants (either argument order;
off with `CABOL_DEBUG_UPLC_DISABLE=choosedata`); an `ifThenElse` whose condition is
known to evaluate to a Bool (constant, Bool-returning builtin, or variable
bound by a beta redex to a known-Bool expression) and whose branches are
total values becomes a `case` (False branch first, outer `force` kept);
immediately after, a `force` directly over a `case` on a known-`Bool`
condition whose every branch is a `delay` drops the `force` and the
`delay`s (one or two branches; off with `CABOL_DEBUG_UPLC_DISABLE=lazycase`);
3 or more directly nested `tailList` applications become one `dropList`
plus the failure-preserving final `tailList`; a beta redex binding a
variable of known `Pair` type whose body projects that variable at least
twice in total, at least once unconditionally (not under a case branch, a
delay, or a lambda body), becomes a one-branch pair `case` at the binder
with every projection of the variable replaced by the bound components;
and a `case`-shaped `nullList` test on a variable of known `List` type
becomes a list `case` on that variable, with `headList`/`tailList` reads
of the same variable in the nonempty branch replaced by the bound head
and tail. A lone projection stays a builtin call: one inline case per
call site costs more in script bytes than the builtin it removes. The
Pair/List judgements are conservative and scoped (constants, saturated
builtin results, and beta-redex bindings with shadowing respected; a
bare lambda parameter is unknown), and pair-`case` branches are
traversed with both components bound, so a `case` never runs on a value
of the wrong type and later passes still see through an introduced
case. Last, one `beta_reduce` round plus dead-binding cleanup runs
(off with `CABOL_DEBUG_UPLC_DISABLE=beta2`): the pair/list rewrites
substitute projections with their fresh case binders — including in
nested redex-argument position — so they leave `[(lam p B) x]` redexes
with a plain-variable argument behind after the fixpoint's beta
already ran; a variable is total, so the inherited soundness gates
(strictness, capture, the Blaster rule against duplicating non-total
multi-use decoders) inline each one. The lane-34 totality precision
rules behind those gates (force of a known-Bool `ifThenElse` with total
delay branches; `case` on a total known-Bool builtin application) are
off with `CABOL_DEBUG_UPLC_DISABLE=totprec`, which reproduces the
pre-lane-34 optimizer bytes. O0/O1/O2 output is unchanged.

At O3 only, after CSE and builtin sharing, one size-driven code
factoring pass runs over the shared UPLC optimizer seam, so all five
languages get it. Repeated alpha-equivalent subtrees (bound variables
up to renaming, free variables by complete name identity, source spans
transparent) become one shared definition bound just inside the
forced-builtin prelude, applied at each occurrence site with the
occurrence's own variables; a closed body takes a dummy unit parameter
so the definition stays a value. The fee basis is the flat bit model
(term tag 4 bits, variables 4 bits plus the de Bruijn index, builtins
11 bits): a candidate is abstracted only when the estimated bit saving
(the removed copies minus the definition's lambdas and let plus each
call's application and arguments) is positive and the saved script
bytes beat the added call steps through the fee formula (one script
byte costs 44 lovelace, one CEK step 6.9236, so the bytes usually
win). Inside re-entered code the typical-transaction policy applies
(user decision 2026-10-24): factor only when the bytes saved cover the
added steps for up to N = 32 iterations per loop level, charged as 33
step-body contacts per evaluation (32 iterations plus the terminal
contact; nested levels multiply), with 3k added
steps per call of a k-parameter definition plus 3 steps for the
definition binding itself. Transactions whose walked lists stay within
that size always pay less; much larger batches may pay slightly more.
A 100-iteration loop with a small duplicate (the hot-loop probe) is
refused: the saving cannot cover 33 contacts of added calls per level,
so the output is byte-identical with the pass disabled. Candidates are taken
greedily, largest saving first, with counts
recomputed after each choice. Each call evaluates exactly where its
occurrence was — under a `delay`, a lambda, or a case branch — and
`delay`/`lambda`-headed subterms are never abstracted, so laziness is
preserved bit-for-bit and an unselected failing branch stays
unevaluated. O0/O1/O2 output is unchanged.

At O3 the shared Cardano IR pass specializes a scalar helper to return
unit when every caller discards the result and the return computation
is effect-free. Calls that may reject still execute, including their
strict arguments. A pure binding can move past a guard when the guard
does not use it and the move cannot capture a variable.

UPLC literal folding runs before common subexpression elimination.
After the size rescue, the optimizer shares invariant builtin prefixes
inside the operand's declaring scope and shares repeated constants when
the complete Flat encoding shrinks. It packs calls of known exact arity
starting at three arguments and merges independent single-branch cases.
It then recomputes binder depths, reorders inert fields and tries local
aliases for de Bruijn indices of 128 or more. Candidate selection checks
encoded size and the evaluator depth limit. Extra bindings can cost
execution units even when they reduce the fee score.

In a development build, `CABOL_DEBUG_CONT_STATS=1` reports Flat bytes
and unpadded term bits at UPLC pass boundaries. To isolate the new UPLC
passes, set `CABOL_DEBUG_UPLC_DISABLE` to a comma-separated selection of
`closed`, `sections`, `constants` and `pack`. Release builds ignore these
debug variables.

## Run-time check classes

Every check is on unless the source or the command line turns a class off.
`-O0`/`-O1`/`-O2` leave the checks as they are; default/`O3` applies the
D2 reject-kind rule above. `cabol`, `pascard`, `adabasic`, `karda`,
and `cardalog` take the same flags on `compile`:

```bash
compiler compile FILE --unchecked=CLASS[,CLASS...]
compiler compile FILE --checked=CLASS
compiler compile FILE --checked=all
```

The classes are `ledger-context`, `fault-guards`, `purpose`,
`payload-shape`, `purpose-tag`, `scriptinfo-payload`, `txinfo-arity`,
`txoutref-walk`, and `field-kinds`. A class is
off when the source or `--unchecked` names it. `--checked` turns classes back
on and beats the source and `--unchecked`, whichever flag comes first.
An unknown class is an error that lists all nine classes. `all` belongs only to
`--checked`. `IS ON` and `ON` of a known class parse and leave the class on;
an unknown name is an error for `ON` as well as `OFF`.

On all five `compile` routes — `cabol`, `pascard`, `adabasic`,
`cardalog`, and `karda` (including the Karda five-artifact public
profile and the PasCard public profile) — the flags are threaded to
the shared backend preamble (`Cardano_ir_lower.compile`): a class
that is off drops its envelope, purpose, payload-shape, field-kind,
or fault-guard checks while the program's own contract logic still
decides every verdict, and `--checked` restores the strict checks.
`pascard check`, `adabasic check`, `cardalog check` and `karda check`
accept and report the same flags (`pascard`/`adabasic` merge their
source switches — PasCard `{$…CHECKS OFF}`, AdaBasic
`PRAGMA SUPPRESS …_CHECK` — with the command line, `--checked`
winning). The effective policy is recorded as `"unchecked":[...]`
in the emitted source map and CIP-57 blueprint (`pascard compile
--blueprint`/`--source-map` and the PasCard public profile;
`cardalog compile --blueprint`; the Karda public-profile
`--blueprint` artifact; `adabasic compile --source-map`).
`--lenient-lengths` (the FAM-2 byte-length policy of
`cardalog`/`karda`; PasCard `?check_lengths`, AdaBasic source
`OPTION LENIENT`) is independent of the check classes and composes
with them in either order. An unflagged compile forwards no policy
and keeps the backend's default preamble bytes.

Scope (user decision 2026-11-11): the `ledger-context` checks apply to
scripts that declare or read a purpose. A script that declares no
purpose (R1) compiles to `(lam ctx (con unit ()))` and accepts any
argument, under every flag. Per user decision 2026-11-23 (ADDENDUM
13(6)), such a compile additionally prints ONE located warning on
stderr and still exits 0 with a byte-identical artifact, on every
compiling path. The five R1 forms:

- CABOL: no `SCRIPT-PURPOSE`, no `LINKAGE`, no `USING`; `PROCEDURE DIVISION` with `ACCEPT`.
- PasCard: `program AlwaysAccept; plutus v3; begin accept end.` (no params;
  any name, layout, letter case, `(* … *)` comments, or a trailing `;` after
  `accept`; a leading `{$…}` switch line stays R1).
- AdaBasic: `CONTRACT T TARGET PlutusV3 VALIDATOR Main ACCEPT END VALIDATOR END CONTRACT` (no purpose on the `VALIDATOR` header, no `CONTEXT` read; an unused `CONTEXT` declaration or `PARAMETER` bindings keep the shape). A `SPENDING` purpose with `ACCEPT` is not R1: it lowers the full purpose-gated route.
- Karda: `PlutusV3.validator[alwaysAccept]` with nullary `alwaysAccept:{[] 1b}`.
- CardaLog: `main(_).`

CABOL reports the R1 shape with a located compile warning (rule
CBL-87), e.g. `prog.cabol:12:8: warning: [CBL-W87] this script accepts
every transaction (no purpose declared)` at the `PROCEDURE DIVISION`
header, and likewise warns for any purpose-agnostic script whose
artifact accepts every well-formed transaction (decided by artifact
semantics, not syntax); purposeful scripts stay silent. The decision
evaluates the optimized artifact on representative well-formed
transactions per purpose plus hostile members synthesized from the
artifact's own integer and credential constants (input/output counts
up to c+1 to a ledger-feasible 256 entries, validity bounds,
signatories, mint policies around each harvested constant), so a
threshold or blacklist guard over a fresh constant rejects its
synthesized member and stays silent, while a context-independent
guard still warns. Count thresholds at or above 256 exceed the
largest synthesized list and still warn (documented residual).
Guards relating two ledger values with no constant are only caught
when a probed transaction happens to satisfy them.
R1 always-accept warning (user decision 2026-11-23, ADDENDUM 13(6)):
every R1 `compile` and `check`, at every `-O` level, carries one located
compile warning `[PASC-W001]` (PasCard; each language owns its code)
`this script accepts every transaction (no purpose declared)`, located at
the validator/purpose header. The warning goes to stderr, the exit stays 0,
and the artifact is unchanged byte-for-byte. Real compiler output (exit 0,
artifact `(program 1.1.0 (lam _ctx (con unit ())))`):

```
always_accept.pascard:1:9: warning: [PASC-W001] this script accepts every transaction (no purpose declared)
warning: [BE-UPLC-STRUCT-W] summary: MissingErrorHandler x2 (post-opt x1, pre-opt x1); rerun with --verbose for the full list
warning: [BE-UPLC-STRUCT-W] summary: UnusedBinding x2 (post-opt x1, pre-opt x1); rerun with --verbose for the full list
stamp=[RESIDUAL-SC] ok
```

R2 bare (`params` without cast) DOES warn: it carries one located
`[PASC-W001]` on every `compile` (all `-O` levels) and `check`, exit
stays 0 (since r28). Entry-cast programs and every refused shape
(`reject`-alone, multi-statement or empty bodies, `vars`, `plutus v2`,
retired surfaces) carry no `[PASC-W001]`.
ADDENDUM 13(6): every R1 script keeps compiling, with a located compile
warning naming the code and the sentence `this script accepts every
transaction (no purpose declared)`. The warning goes to stderr as a
warning (exit 0, artifact unchanged byte-for-byte) and is printed by
`compile`, `check` and every `-O` level. AdaBasic reports
`ABAS-W2406` at the `VALIDATOR` header, e.g.
`always_accept.abas:3:1: warning: [ABAS-W2406] this script accepts every transaction (no purpose declared)`.
Scripts that declare a purpose, read the context, guard/reject
(`REJECT`, `REQUIRE`, a guarded R2), or evaluate a partial pure
expression (`Divide`/`Mod` over a non-literal divisor) stay silent; an
R2 (`ANY CONTEXT`) script whose body accepts unconditionally warns
like R1.

An R1 script keeps compiling (exit 0, artifact unchanged) and prints a
located warning on stderr from `compile` (every `-O` level) and `check`.
CardaLog's warning: `cardalog compile: warning: CLOG-W3105:
test/cardalog/boundary_id/unused_ctx_after.clog:6:1: this script accepts
every transaction (no purpose declared)`. It fires exactly when the
compiled artifact accepts every transaction — decided per entry clause
on the artifact, not by syntax: `main(_).`, a named head variable,
literal-only bodies, pure helpers, negation/count over context-free
goals, a multi-clause program with an unconditional accept in either
position (at every `-O` level), any entry name. A purpose-agnostic
(R2) CardaLog entry whose body accepts unconditionally warns too
(`go(script_context(_, _, _)).`, named-destructure and negation-over-
empty variants), because it accepts every well-formed transaction
(controller ruling 2026-11-24 under ADDENDUM 15); only R2 entries that
read the transaction and purposeful scripts never warn. The location is
the first entry clause, the validator header position where a purpose
would be declared.

ADDENDUM 13(6): every R1 script keeps compiling, with a located compile
warning naming the code and the sentence `this script accepts every
transaction (no purpose declared)`. The warning goes to stderr as a
warning (exit 0, artifact unchanged byte-for-byte) and is printed by
`compile`, `check`, every `-O` level, and `compile --source` (the
public profile carries every compile warning too). Karda reports
`KARD-W001` at the `validator` header, e.g.
`always_accept.karda:3:28: warning: [KARD-W001] this script accepts every transaction (no purpose declared)`.
Only an unconditionally-accepting nullary policy warns (the gate folds
the closed policy body exactly, so the warning is present exactly where
pluc accepts). An R1 shape that rejects (`0b`, a false comparison, an
out-of-bounds byte view, a failing `require`), a conditional R2 body,
and purposeful scripts stay silent. CONTROLLER RULING under ADDENDUM 15
(Karda): a purpose-agnostic `PlutusV3.anyValidator` script whose body
accepts unconditionally also gets `KARD-W001` (same code, same sentence,
at the `anyValidator` header); a conditional `anyValidator` body (a
`require`, a narrow, a context read) and purposeful scripts do not.

R2 (purpose-agnostic but context-reading: PasCard params-without-cast,
AdaBasic `ANY CONTEXT`, Karda `anyValidator`, CardaLog variable-head) keeps
the envelope checks and additionally requires the `ScriptInfo` to be a
constructor (user decision 2026-11-12); its tag, arity and payload stay raw
by design, and `--unchecked=ledger-context` restores the old raw bind.
CardaLog proves the `TxInfo` envelope (tag 0, exactly 16 fields) in the
variable head itself when no body read decodes the transaction; a body
read keeps the lane-71 skip so the walk runs once.
With `ledger-context` off, the lowering additionally accepts three
shapes the base route faulted or rejected (rulings 02/09/18): ledger
lists shorter than the walked prefix (evaluator fault), one-bound
validity intervals, and `ScriptContext` tag 1. All three stay inside
the opted-out class; the checks-on rows keep the full shape (GAPS F1
checks-off disclosure).

`payload-shape` (lane 48, purpose-shape parity) owns the CABOL V3
preamble payload-shape checks: the TxOutRef, Credential, and
ProposalProcedure envelopes and their field kinds. It is on by
default. `--unchecked=payload-shape` drops only those checks and
restores the pre-lane-48 bytes, which is what cross-version
byte comparisons use; the legacy `ledger-context` walks stay on.

```
CHECKING LEDGER-CONTEXT IS OFF.
{$LEDGERCHECKS OFF}
PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK
unchecked:`ledgerContext;
:- unchecked(ledger_context).
```

CABOL writes `CHECKING` in the CONFIGURATION SECTION, after
`COMPILER-TARGET.`, for `LEDGER-CONTEXT`, `FAULT-GUARDS`, and `PURPOSE`
(`PAYLOAD-SHAPE` is command-line only: the grammar cannot be
regenerated under the build sandbox, so `CHECKING PAYLOAD-SHAPE`
stays a PARSE-043 until the grammar rebuild is available).
PasCard writes `{$FAULTGUARDS OFF}` and `{$PURPOSECHECKS OFF}` where a
comment would start. AdaBasic writes `PRAGMA SUPPRESS FAULT_GUARD_CHECK` and
`PRAGMA SUPPRESS PURPOSE_CHECK` on header lines after `TARGET`. Karda writes
a header ``unchecked:`ledgerContext`faultGuards`purpose;`` (spaces and line
breaks inside the header act like the unspaced form). CardaLog writes
`:- unchecked(ledger_context).`, `:- unchecked(fault_guards).` and
`:- unchecked(purpose).` in the directive list (on the typed
purpose-gated path the source form means what `--unchecked` means;
`:- unchecked(purpose).` stays refused there, as on the command
line); on a locked program the `:- module` line stays first.

One warning names each class that is off, with the directive location or
`command line`. The uplc.map and the blueprint record the same list. The
UPLC term has no marker. On the CardaLog locked route, `compile
--blueprint FILE` writes the blueprint with the effective policy recorded;
the other CardaLog lowerers keep refusing `--blueprint`. A locked module
with no entry clauses compiles to the fail-closed always-reject stub with
one warning naming the entry rule; the uplc.map and the blueprint record
it under `fail_closed`.

The CardaLog locked vesting route applies every class.
`--unchecked=ledger-context` drops the envelope kind/arity checks
(the locked readers keep their own exact-shape reads). `--unchecked=purpose`
changes the locked output (the route proves the purpose); valid
contexts keep their verdict. `--unchecked=fault-guards` is a no-op at
default (D2 already drops those guards) and changes the output at `-O1`.

On the CardaLog locked route, every helper-clause head variable must be
bound by a positive body literal (user decisions 2026-11-17/18, ADDENDUM
6(5-6)); otherwise compilation fails with located `CLOG-E3103` naming the
variable and the clause, with a fix suggestion. Bodyless clauses bind
nothing, so `same(X, X).` is refused too: write the equality with `=` at
the call site (e.g. write `A = B` where `same(A, B)` is called — the
example names the offending clause and its arity, so a 3-ary `eq3/3`
suggests `eq3(A, B, C)`); for any
other unbound head variable, bind it with a positive body literal.
`In`-declared head positions are caller-supplied and exempt. A bodyless
clause whose head arguments are all ground literals is accepted as a fact,
unless a literal joins a payment-key position (the key rule below).

A program can pass `cardalog check` yet be refused by `compile -O1`
with located `CLOG-E3104`: the depth guard fires only at compile time,
after optimization, when the backend rejects the lowered program
(e.g. `locked-range:51` checks clean but `-O1` refuses `CLOG-E3104`
because the optimized program exceeds the encodable depth). `check`
acceptance therefore never implies `-O1` acceptance.

On the same route, an aggregate grouping variable or negation argument
that is shared with the rest of the clause must already be bound at
that goal (user decision 2026-11-23, ADDENDUM 11). A variable bound
only by a LATER goal is a located `CLOG-E3103` at the variable
occurrence in the aggregate/negation, naming the variable, the
aggregate/negation, and the later binding goal, with the fix. The
check runs at lowering, so it is caller-sensitive: a declared `Out`
head variable counts as bound at check time, but a caller that passes
an unbound actual still refuses when the callee reads that variable
at an aggregate/negation input while it is still unbound in the
callee and a later goal in the caller binds it — the refusal is at
the call, naming the variable and the later binding goal in the
caller. A bound caller compiles with the per-key value, as does a
caller whose callee binds the variable itself before reading it (a
producer-first clause with distinct actuals at every sensitive
position). A call that passes its unbound variable twice, or into a
repeated callee-head variable, still refuses: the diagnostic then
names the true cause instead of the caller's later goal — the
`In`-mode violation for an unbound actual into an `In` position, or
the callee's own later binder (the clause-level goal-order rule) with
a fix that compiles. The same rule fires through intermediate
callers (the binder may live in an outer caller). Through a helper
chain the diagnostic names the predicate holding the later binder:
a doubled unbound actual into `r0/2` over a chain ending in a clause
that reads the formal and binds it only later refuses naming that
owner (`` `r10/2` binds it only later by `=/2` ``), because the
variable is bound through itself. A variable shared
with later goals but never bound by any positive goal keeps main's
behaviour: each aggregate reads it as local to its inner goal.
Variables that occur only inside the aggregate or negation are local
and unaffected. A payment-key position takes only exactly
`pkh('<56 hex>')` (28 bytes, FAM-2): any other compile-time-known
value joined to one — a wrong-width `pkh('...')`, a quoted string
such as `"abc"`, an integer, or a free atom, in an undeclared head
or fact, in a call actual, or joined through `=` — is a located
`CLOG-E3011` (free atoms: `CLOG-E3012`) naming the literal's
position, the key position it joins, and the widths. Ledger reads
(variables bound by `tx_output/2`, `tx_signer/2` and the other
readers) and declared key parameters are values, not literals, and
stay as they are. The same rule covers every other fixed-width
ledger field (lane 94 r28, ADDENDUM 12(8)/12(1); classes corrected
lane 94 r30): a txid position takes only a 64-hex literal
(32 bytes), a script-hash position only a 56-hex literal (28 bytes),
a currency-symbol position the empty Ada spelling or a 56-hex
literal (0 or 28 bytes), a datum-hash position only a 64-hex literal
(32 bytes), a token-name position only an even-length hex literal
(0-32 bytes). A
valid spelling decodes to the same bytes on every route — facts,
heads, joins, `=`, library relations, helper chains, aggregates,
negation; any other compile-time-known value joined to such a slot
(a wrong-width quoted literal, an integer, an atom, or a `pkh/1`
constant of another width) is a located `CLOG-E3014` naming the
literal's position, the sink, and the widths. Payment-key slots keep
`CLOG-E3011`/`CLOG-E3012`; integers at typed positions and
`pkh/1` at non-key positions keep the walker's `CLOG-E3010` nominal
law. Real compiler output (lane 94 r18
battery, `f_fresh_enum`):

```text
CLOG-E3103: f_fresh_enum.clog:13:17-13:18: `K` is grouped by `count/2`
here but bound only later by `tx_output/2`; move the binding goal
before the aggregate
```

The reordered twin (`tx_output(K, _)` first) compiles and counts per
key. The same rule covers `sum/3` and negation (`not/1`, worded "used
by negation ... before the negation").

A `_` actual at a call is a fresh anonymous variable inside the callee
(user decision 2026-11-23, ADDENDUM 13(2)): `go :- p(_)` means
`go :- p(W)` for a fresh `W`. The callee body joins on that one
variable, so `p(M) :- tx_output(M, 5), tx_output(M, 6)` with `p(_)`
rejects any ledger where no key holds both amounts — exactly like the
named-fresh caller (before lane 94 r19 the wildcard caller wrongly
accepted there). Each `_` occurrence is its own variable: `p(_, _)`
means `p(W1, W2)`. The fresh variable obeys the late-binding rule
above like any named variable: `p(M, N) :- count(q(M, _), N),
tx_output(M, _)` with `p(_, N)` refuses (the fresh variable is grouped
while unbound and bound only later), while the producer-first twin
`p(M, N) :- tx_output(M, _), count(q(M, _), N)` with `p(_, N)`
compiles with the per-key value. A late-binding refusal over a
wildcard-derived actual is reported at the inner call where the
order must change, naming the callee formal — `r(W) :- p(W),
tx_output(W, _)` with `go :- r(_)` refuses at the `p(W)` call naming
`` `K` `` (the variable the aggregate reads) — never at the outer
`r(_)` call and never with an internal name.

The CardaLog typed purpose-gated path (an explicit
`purpose(spending|minting|rewarding|certifying|voting|proposing).`
fact, or a plain nullary user head with implicit Spending —
`go.`, `?- go.`, `go :- always_accept.` — plus that nullary head)
honours `ledger-context` (the purpose tag
itself is always checked) and `fault-guards` (the structural guards
drop so the following builtin faults instead of failing a named check;
payload kind probes, tag equalities and the surplus test stay, so those
rows still reject with the error term). `--unchecked=purpose` stays
refused there. Any other route rejects a source or a command line that
leaves a class off, as a diagnostic that names that route and the
classes left off (all are located `file:line:col`). `--checked=all` leaves every class
on, so those routes compile.
`compare --profile unchecked` is under Cost measurement and guard.

The CardaLog FC06 dispatch leg lives in a locked module
(`examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog`;
r2 N8); the FC05 dispatch leg is the older-route program again (R2-B1,
lane 91 r9: main's verdicts hold until lane 94's every-output fold —
the locked rewrite lives on as
`test/cardalog/fixtures/fc05_locked_dispatch.clog`). Both thread the
effective policy into the shared purpose-shape gate:
`--unchecked=ledger-context` drops the envelope kind/arity checks and
`--unchecked=fault-guards` drops the structural guards, exactly as on
the purpose-gated path (the purpose tag and the arms' own exact-shape
reads stay, so those rows still reject by name). Checked-default D2
exception: the dispatch gate strips D2 to reproduce the checked
baseline, so the dispatch default keeps its named guards — unlike the
blanket default-D2 rule elsewhere. Dispatch-leg and generic-locked
ledger-off semantics differ, so no route-equivalence is claimed:
`ctx:tag1`, `ctx:arity4`, `txinfo:tag1` and `txinfo:17` reject by name
on the dispatch legs' exact-shape gates (checks on) but accept on the
generic locked route, while surplus ScriptInfo fields
(`payload.root.2:extra_field`, `si:arity_plus1`, `si:arity_plus1_dup`)
accept on dispatch but reject by name on locked; valid contexts accept
and user-data verdicts never change on either. The FC06 `ctx:tag1`
unchecked-accept is the generic ruling-18 disclosure below (r2 N8/N10).

The other typed exact ports thread no policy, so a class they cannot
drop is refused with located `CLOG-E2840` (`route typed refuses ...`)
instead of compiling the checked program silently: `constr_redeemer`,
bound-hex, signer-count, signer-validity, signer-paid, signer-only,
paid-sum, validity-only, mints-exactly-one, SHA256/signer, the FC05
exact claim and cancel, custodian-cancel, and the FC06 exact claim and
refund ports refuse `ledger-context` and `fault-guards`. The CardaLog
bounded-auth port likewise refuses `ledger-context`/`fault-guards`.
`--unchecked=purpose` is refused on the whole typed route.

Per-route treatment (same at default and `-O1` unless noted; refusals
name the route; all refusals are located `file:line:col` diagnostics):

- CABOL cardano backend: honours all three classes. R1 (no purpose)
  compiles under every flag with identical output (no ledger shape to
  read). Midnight: refuses (`[CABOL-CHECK-ROUTE] route midnight`).
- PasCard locked surface: honours (all three; `fault-guards` at default
  O3 is a no-op by the D2 rule, changes output at `-O1`). The locked
  surface (`uses PlutusV3;`, `plutus v3;`,
  `params ctx: PlutusV3.ScriptContext;` with checked `as` casts, as in
  `test/family/locked_fc01/family_vesting_claim.pascard`) is the ONLY
  forward form since lane 88 r22 deleted the older-route cluster
  (`canonical_v2`, `surface_bridge`, `surface_resolve`, `recovery_vault`,
  `v2_teaching`, Menhir script-record/narrowing; commit `608edcfb2`).
  Lane 88 r26 removed the retired host-IR units from the installed
  `cabol.pascard` library itself (Menhir chain, Ast/Lower, Pretty, host
  eval/codec, Bound_coll, Assign, Script_record, Datum_bound); they live
  on in the test-only `pascard_legacy_regression` library, which is not
  installed — nothing installed parses or lowers an older-surface
  program.
  Every source that is not the locked surface — canonical v2, menhir,
  teaching, legacy line DSL — refuses on `compile`/`check`/`parse` with
  ONE located diagnostic naming the locked form, exit 1, and no artifact
  (14-cell injected-fault matrix `T/l88-pascard/r22/faults.md`: every
  older fault refuses 1:1; locked faults fail located `PASC-EP-E001`):

  ```
  /tmp/old.pascard:1:1: error: [PASC-SURFACE-RETIRED] older PasCard surface is not supported; write the locked surface instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry casts - see examples/pascard/README.md for the supported shape
  ```

  A source that is neither valid locked nor parses on an older route —
  unlexable bytes, nongoal exclusions (`PASC-E24xx`), and any other
  lex/parse/resolve failure — refuses with its precise located
  lex/parse diagnostic (code, `file:line:col`) instead; the retired
  diagnostic never masks it. The
  legacy line-DSL surface refuses with `[PASC-SURFACE-RETIRED]`
  (archived samples under `examples/pascard/legacy/` — 41 files, excluded
  from the sweep per scope — are not compiled).
  On the locked surface (the only forward route) `--unchecked`/
  `--checked` are honoured through `Cardano_ir_lower` exactly as on
  the other four frontends (see Run-time check classes above); a
  retired-surface source refuses with `[PASC-SURFACE-RETIRED]`
  regardless of the flags.
- AdaBasic general route (locked fixture, general programs, R2):
  honours (same D2 note). The installed `adabasic compile`/`check`
  executable lowers every program through `Cardano_ir_lower` and
  honours every class off/on (merging in-source
  `PRAGMA SUPPRESS …_CHECK`, `--checked` winning; see Run-time check
  classes above). The retired-route refusals below describe routes
  no longer reachable from the installed executable.
  `contract compile` / `compile-contract`:
  refuses a command-line `--unchecked` class with a located error
  (`FILE:1:1: error: [ABAS-LOWER] [ABAS-CHECK-ROUTE] route contract
  refuses unchecked check classes: ...`; the `PRAGMA SUPPRESS` directive
  position when that class is also suppressed in-source; an in-source
  suppression alone still compiles; behaviour otherwise unchanged).
  The forward routes structural, core, context and parameterized
  structural honour `ledger-context` off exactly as the general route
  does (raw projection, tag-only purpose gate; the datum, redeemer,
  parameters and the program's own `REQUIRE` checks always stay —
  including the authority-spent membership leg — while the
  envelope/payload shape checks and the Spending spent-reference SHAPE
  check drop) — except the core `IF` shapes and the enrolled `REQUIRE`
  shapes outside the two projected ones (Spending signer/redeemer-message
  legs; Minting authority + exact-one-mint legs), which have no projected
  lowering and refuse with located `[ABAS-CHECK-ROUTE] route core refuses
  unchecked check classes: ledger-context ...` instead of compiling (never
  the misleading `E2401`/`CTX-CORE` of routes that never owned those
  bodies); the CONTEXT purpose-gated `ACCEPT` shape is the exception,
  falling through to the context route that honours the opt-out.
  Every other off class still refuses
  on those routes, naming only the unhonoured classes
  (`[ABAS-CHECK-ROUTE] route ...`, located).
  Value, datum, validity-end,
  minting, governance, parameters, narrowing:
  refuse (`[ABAS-CHECK-ROUTE] route ...`, located). The pure route takes
  no context and proves no checks, so it compiles byte-identically under
  `ledger-context` off. The rewarding route honours `ledger-context` off
  like the forward routes above (raw envelope projection, tag-only gate;
  ScriptInfo, payload and leg checks stay). Both refuse every other off
  class. A program refused by both `check` and its compile route reports
  the route-shape triple under `--unchecked=ledger-context` too:
  `compile` runs `check` first, so the check triple wins over the
  route's opt-out refusal. `adabasic check` takes the same
  `--unchecked`/`--checked` flags as `compile` (one shared parser) and
  merges the same in-source `PRAGMA SUPPRESS` policy, then runs the same
  owning-route admission compile runs: under the same flags it reports
  compile's triple (code, text and span) for a program `compile` refuses
  and accepts what `compile` accepts — `check` never passes a program
  `compile` refuses under the same flags (closed `lode/DEBT.md`
  `DEBT-ABAS-LD-A2-RESIDUAL` row 7, lane l99 r9). Legacy is retired
- AdaBasic older routes (lanes l99 r19-r22 retired the older routes;
  r25, ADDENDUM 15: the release surface is the `adabasic` executable
  only — the AdaBasic OCaml library is internal and unsupported):
  narrowing (`PLUTUS V3` / `CONTEXT ... AS SCRIPTCONTEXT`) and `WITH`
  record sources refuse with the located
  `[ABAS-SURFACE-RETIRED]` diagnostic naming the narrowing surface and
  the forward model
  (`examples/adabasic/identity/vesting_fc01.abas`); legs, teaching and
  bare `PROGRAM` sources refuse with `[ABAS-CLI-LEGACY-RETIRE]` on the
  CLI (`[ABAS-SURFACE-RETIRED]` through the installed facade, where
  the older PROGRAM surface is named generically and pointed at the
  forward form). Lane r19 removed the narrowing/record/legs compilers;
  lane r22 removed the retired-route compile entries behind the retired
  `Surface` arm (the cardano-policy lowering, the FC03 count/signer
  lowering and the teaching `Basic_ir` compile/eval entries); the
  teaching builders stay as internal test-support and the CLI never
  compiles an older source through them. No env var,
  flag or test hook re-enables an older route. A parameterized
  no-`CONTEXT` `SPENDING` body no lowering route owns refuses bare
  `check`/`compile` identically: a catalog-named body the envelope
  admits (FC01 `Claim`, FC03 `Authorize`, FC05 `Claim`/`Cancel`,
  vesting names) gets the contract-route hint (`[ABAS-E2401]` at the
  validator span naming the exact `adabasic contract compile
  --validator ...` command); any other unowned single-validator body
  made only of `REQUIRE` legs before a terminal `ACCEPT` gets
  `[ABAS-E2401]` at the first leg — except legs that lean on live
  evaluation-only spellings (a function call in the source legs, a bare
  policy input, the constant `TRUE`, or a comparison against a Boolean
  literal) and except a lone `IN`-membership leg — and
  multi-validator files get the multi
  message. For the factory-hint, row-5 and legs-shaped bodies, refusal
  is selected by body ownership, never by validator name: bodies a route
  owns — the FC05 `Claim`/`Cancel` structural plans, the FC01 `WITH`
  port, literal single-leg shapes, enrolled/boolean/`IF` bodies — check
  and compile on the bare route for every validator name
  (`examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas`
  checks and compiles bare); unowned legs-shaped bodies refuse under
  every name too (the hint text appears only where the envelope admits
  a catalog name, exactly as `compile` emits it). The residual exclusion
  shapes below still consult the catalog name for the hint: under a
  catalog name bare `check` refuses with the hint, under other names it
  passes while `compile` refuses. Bare `check` never
  passes a program `compile` refuses for the factory-hint, row-5 and
  legs-shaped bodies (same code, text and span; compile wraps refusals
  in `[ABAS-LOWER]` with command notes); the residual
  check-pass/compile-refuse splits outside those shapes — bodies with
  `LET`/`IF`/`FOR EACH`/`WITH`/`MATCH`, lone `IN`-membership legs,
  legs over function calls, bare policy inputs, `TRUE` or comparisons
  against a Boolean literal, single validity legs with parameter
  operands, and `REQUIRE`-only bodies with a
  non-`ACCEPT` terminal — are listed in `lode/DEBT.md`
  (`DEBT-ABAS-LD-A2-RESIDUAL`).

PasCard datum decoding (the rec3 accepted class, lane 82): a validator
with a declared datum record reads its fields by index from a `Constr`
whose tag and arity must match the declared record — a datum with any
other tag or arity rejects at the B1 boundary. The locked surface is
the forward decoding form (older-route retirement is DISARMED, lane 88
r10, so canonical, menhir and teaching routes decode again until twin
parity).
Fields the body never
reads are never decoded: a datum of the declared width accepts
regardless of unread-field kinds or values (for example a
`[beneficiary; deadline; memo]` record accepts
`Constr 0 [bytes; int; 7]` while reading only the first two fields).
The unread values are ledger-unreachable — the same values are read
either way — so this is an accepted decoding class under the
decoding-strictness decision, not a dropped check. Corpus units whose
translations read a subset of a wider declared record record this in
their `LIMITATIONS.md`.

PasCard locked capabilities 1–12 (EP-PASCARD FAM-1; all through the
pinned `pluc`): redeemer `case` dispatch (1, integer tags at 12),
bytes equality (2), value views `ValuePaidToAtLeast` (3), mint views
`MintsExactlyOne` + `AuthoritySpent` (4), redeemer `Sha256` (5),
open-bound `StartsAtOrAfter` (6), integer datum reads + comparisons
(7), `OutputDatum` continuation reads (8), `RewardCredIs` (9),
redeemer-field reads (10), raw `Bytes` datum fields (11a),
explicit-preimage `Sha256Of` (11b). Boolean connectives compose legs
(`and`/`or`/`not`/`if`-`then`-`else`): a leg whose validity bound is
absent is simply false on the path that reads it — a transaction with
no validity start does not abort the program, so `A or
StartsAtOrAfter(...)` with `A` true accepts and `not
StartsAtOrAfter(...)` accepts too (lane 88 r33; symmetric for the
upper-bound fences with no validity end) — while malformed shapes (a
non-interval range, a degenerate NegInf upper bound, unknown extended
tags), overflow and duplicate mint/authority entries stay located
rejects. Key slots (`SignedBy` signer,
`ValuePaidToAtLeast` beneficiary, `RewardCredIs` credential) take a
`PaymentKeyHash('<56 hex digits>')` const, a declared key constant, a
`PaymentKeyHash` parameter, or a typed bytes read (datum field,
redeemer field, the whole redeemer); a quoted string is refused with
located `[PASC-P5-E005]` naming `PaymentKeyHash('<56 hex digits>')`.
Raw `Bytes` reads carry no 28-byte gate — a short read is leg-false at
value level (fail-closed), never a forgery vector. The authority-txid
slot (`AuthoritySpent` second operand; user decision 2026-11-23,
ADDENDUM 12 (8)) is an allow-list by origin: only a quoted 64-hex
literal (decoded to 32 bytes; upper/mixed case accepted) compiles — at
runtime the baked bytes are compared against the ledger inputs. A
32-byte declared constant or parameter (ADDENDUM 12 (8) origin (ii))
has no PasCard spelling today: the only byte constant is
`PaymentKeyHash('<56 hex digits>')`. Any other compile-time-known byte
value — a quoted literal of another width, a 64-character non-hex
string, a 28-byte key const — refuses located `[PASC-EP-E015]`, through
direct requires, routine substitution, `if` branches, `case` arms and
`not`/`and`/`or`, at default and `-O1`. Ledger reads, script
parameters, integers, unbound names and calls keep the existing
`[PASC-EP-E008]` (the lowering bakes static bytes only). Real compiler
output (exit 1, no artifact):

```
authority_txid_short.pascard:10:38: error: [PASC-EP-E015] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters after unescaping
authority_txid_keyconst.pascard:12:38: error: [PASC-EP-E015] authority TxId must be exactly 64 hexadecimal characters (32 bytes): declared constant 'ben' holds 28 bytes (a PaymentKeyHash key), not a 32-byte TxId
```

A program that uses
a purpose-gated leg without a purpose cast is a located compile
error (`PASC-EP-E008`): any purpose cast satisfies the requirement. The
ADDENDUM 6(3) legs (`MintsExactlyOne`, `AuthoritySpent`, `RewardCredIs`,
and any other purpose-bound leg; user decision 2026-11-17) need their own
specific purpose, while the ADDENDUM 8(1) value legs (`MintsAssetAtLeast`,
`MintsAssetExactly`, `SpendsAssetAtLeast`, `OutputPaysAssetAtLeast` and
every other `OutputPays*` leg, `AssetPaidToAtLeast`, `EndsBefore`,
`EndsAtOrBefore`) and, by the r13 audit, `SignedBy`, `StartsAtOrAfter` and
`StartsAfter` (user decisions 2026-11-18 and 2026-11-21) accept any cast.
The `E008` text names the `Spending` cast as the usual fix (`'<leg>' needs
a purpose cast: cast the context first (as PlutusV3.SpendingScript)`); the
runtime leg-false-under-wrong-purpose path is removed.
Minting-cast value programs are new documented capability (user decision
2026-11-21, ADDENDUM 9): a value leg under a non-`Spending` cast has no
older-route counterpart (the older route refuses value legs under any
non-`Spending` purpose) and is sound — the cast rejects every foreign
purpose, so a minting policy can demand a payment or a deadline. The
program below compiles at default and `-O1`:

```
program MintPolicyGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  sym: PaymentKeyHash = PaymentKeyHash('aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa');
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsAssetAtLeast(ctx.TxInfo, sym, "cccccccccccccccccccccccccccccccccccccccccccccccccccccccc", 4));
  accept
end.
```

`pluc --costs-stdout` on the `--unchecked=ledger-context` default artifact
accepts under a `Minting` `ScriptInfo` (`(con unit ())`, cpu 7323009 / mem
28873) and rejects the same transaction under a `Spending` `ScriptInfo`
(`Encountered error term`); the `-O1` artifact pairs the same way (accept
cpu 11893680 / mem 48603, reject `Encountered error term`) — the cast pins
the purpose. The plain-route artifacts pair the same verdicts (default
accept cpu 7445987 / mem 31510).
`ValuePaidToAtLeast`, `Sha256` and `Sha256Of` stay purpose-free: their
walks keep the S-02 `Spending` guard and reject foreign purposes
exactly like the older route. The policy-id slot is a key slot: a declared
`PaymentKeyHash('<56 hex>')` constant or a `PaymentKeyHash` parameter;
anything else at the operand is refused (a quoted string with the located
`PASC-P5-E005`). The token-name slot keeps the asset-bytes rule; Ada is
read through the lovelace legs, which take no symbol slot.
`RewardCredIs` compares credential payload bytes only (the
`PubKey`/`Script` variant is ignored). A locked program without a
cast is R2 (no purpose check; only `ValuePaidToAtLeast`, `Sha256`,
`Sha256Of` and comparisons keep it, each with its own S-02 `Spending`
guard); every other leg needs its purpose cast. The flat older-route
form defaults to spending. In-file type names share one namespace across records,
variants, subranges and arrays: a second declaration of the same
name is a located `PASC-EP-E013` refusal (BL-1 item 4 twin of the
older route's `PASC-E2502`).
  and fails identically with and without the flag.
- AdaBasic `Ctx` value views: the supported view positions (ordering
  comparisons, the `IN Ctx.Signers` element, `Ctx.Script.Ref.Id` as
  `TxId`) are documented in `examples/adabasic/README.md` ("`Ctx` value
  views and their positions"); every other position is a located
  check-time refusal on `check` and `compile` alike. The `TxId` slot
  rule (only a 64-hex literal, a `TxId`-typed declared constant, or a
  ledger-context value; `ABAS-E2317` fires only where the slot operand
  resolves to compile-time-known bytes — known bytes through a
  pass-through helper parameter or a `DIM` keep the nominal-`TxId`-type
  refusals `ABAS-E2206` / `E2228` / `E2245`; no `PARAMETER AS TxId`
  reaches a slot) is documented in `examples/adabasic/README.md`
  ("``TxId`` slot rule"). The policy/token-name width rule (policy is 28
  bytes, token names at most 32 bytes; `ABAS-E2318` refuses
  compile-time-known values of other widths at check time, located, with
  no artifact; right-width known values, ledger reads and quoted
  literals are unchanged) is documented in
  `examples/adabasic/README.md` ("Policy / token-name width rule").
- Karda locked route: honours (same D2 note). Narrowing, constr-case,
  script-argument, vector, canonical are retired (lane 90 r19): they
  refuse (located `KARD-SURFACE-RETIRED ...`, naming the retired shape
  and the locked rewrite direction; no artifact is written). The
  locked module form is Karda's one forward surface.
  (the spent inputs' txids and the script's own TxOutRef txid — read
  positionally, via `cast[M.T; ...]` over the outref in any module
  spelling, via `M.T $ ...` over the outref in any module spelling
  (lane 90 r33: decided by origin, not by type name), or via
  `first[constrFields[...]]`) is a
  strict allow-list by abstract value (ADDENDUM 12 (8), user decisions
  2026-11-23; ONE semantic analysis lane 90 r30 — closed over every
  route: direct `=`/`<>` in either order, the `in` needle and every
  haystack element, element-wise `=` against the input-txid and
  mint-policy rows in either order, bound names, helper arguments and
  results at any nesting depth, dispatch arms including nested dispatch
  and helpers called from arms, and the own txid behind a bound outref,
  a helper parameter, or `first[constrFields[...]]`): the checker
  normalises each side (resolving every nested binding through the
  check environment and dispatch-arm prefix chain) and classifies it —
  `Known` bytes, `Txid` (a pure txid-source read), `LedgerRead` (a pure
  ledger/datum/redeemer read path), `Computed` (byte/integer
  computation, flagging whether a txid read hides inside), or `Unknown`
  (invisible to the checker). A comparison or membership is a txid
  comparison when either side's abstract value, or any haystack
  element's, includes `Txid`, and then EACH side is judged by ONE
  function whose default arm refuses: a 64-hex literal decodes to 32
  bytes (directly, bound, as a `first` head, as an `in` element, or as
  a needle-list element, lane 90 r33 N3), a
  pure `Txid`/`LedgerRead`/`Unknown` side passes, and anything else
  refuses located `KARD-E2823`. There is no txid-typed declared
  constant or script parameter spelling in Karda today. Anything
  else refuses located `KARD-E2823`, including computed bytes with
  ledger leaves and computed forms of the own txid (real output: a
  short literal keeps `KARD-E2823 line 5, column 27-line 5, column 28:
  quoted authority TxId must be exactly 64 hexadecimal characters
  (32 bytes), got 6 characters`; a 28-byte 0x key gives `KARD-E2823
  line 3, column 28-line 3, column 29: a payment-key literal (0x
  followed by 56 hex characters, 28 bytes) is not a transaction id: a
  txid comparison takes a 64-hex literal (32 bytes) or a value read
  from the ledger (Karda has no txid-typed constant or
  script-parameter spelling); computed bytes (concat, slice, sha256,
  arithmetic-dependent widths) are not allowed`; a zero-width-slice mix
  gives the same tail after `a compile-time-known value is not a
  transaction id`). A `$` cast over a datum or redeemer subject keeps
  the `Just` unwrap, exactly as on BASE (`PlutusV3.TxOutRef $ s`datum`
  with datum `Just(TxOutRef(T,7))` accepts); a cast over the spending
  outref (`cast[M.T; sp`txOutRef]`, `M.T $ sp`txOutRef`, lane 90 r33)
  casts the ledger cell directly whatever the target spelling.
  The NON-txid fixed-width ledger fields (ADDENDUM 12 (1), lane 90 r32 —
  ONE analysis over the same normalised form, ONE code): a comparison or
  membership between such a field and compile-time-known bytes of a
  different width can never match and refuses located `KARD-E2823` —
  mint-policy rows (`tx[`mint;`policy]`, 28-byte script hashes; the empty
  Ada symbol cannot be minted) against e.g. `"abc"`; signatory elements
  (`tx`signatories`, 28-byte key hashes) against a scalar computed needle
  (e.g. `bytes[`concat("ab";"cd")]`); declared `PlutusV3.PubKeyHash` reads
  (datum, credential, voter records such as `cred`beneficiary`, 28 bytes)
  against computed bytes; and integer views `bytes[`len(x)]` of the own
  TxOutRef id (32 bytes) or of a declared key (28 bytes) against a bound
  of another width (real output: `KARD-E2823 line 3, column 28-line 3,
  column 29: a mint policy id is 28 bytes; this compile-time-known value
  is 3 bytes, so the check can never match`; len: `KARD-E2823 line 5,
  column 21-line 5, column 22: the transaction id is 32 bytes; this
  compile-time-known length is 3, so the check can never match`). Known
  bytes of the right width keep compiling unchanged (a 28-byte literal, a
  0x key, a 28-byte concat); ledger-vs-ledger and computed-from-ledger
  (unknown width) pairs keep comparing bytewise; key slots already strict
  by FAM-2 keep their codes; the txid slot keeps the r30 allow-list.
  Paid-to filter keys and needle lists over key hashes are key slots, not
  comparisons: `paid_to("ben")` and `["ben"]` in signatories — spelled
  literally, bound to a name, or computed (`first` heads, `concat` /
  `sha256` / `slice` bytes of another width) — refuse located, because a
  quoted string is bytes, never a key (FAM-2) and known bytes of another
  width can never match (real outputs: `KARD-E2827 line 3, column 22-line
  3, column 57: the paid-to view filters on a payment key hash (KRD-10):
  this compile-time-known key is 3 bytes, not 28, so it can never match a
  payment credential. ...`; `KARD-E2825 line 5, column 27-line 5, column
  29: membership in a payment-key list tests a payment key hash (KRD-10):
  the needle here is a quoted string in this list, not a key. ...`). A
  28-byte computed key, a real 0x key, a declared key and ledger reads
  keep filtering bytewise. Token names
  are capped at 32 bytes at the mint-view argument (even-length hex up to
  64 characters, `KARD-E2827`). No datum-hash byte view exists on the
  locked surface (inline datums only); DRep/committee credentials and pool
  ids reach the surface only inside user-typed cells (their
  declared-PubKeyHash subfields are covered above). Recorded limitations:
  `bytes[`at]` value ranges (e.g. `= 300`) and `<>` against an equal bound
  (statically false) stay ungated.
- CardaLog locked route: honours `ledger-context`, `fault-guards`
  (`-O1` only; default is a D2 no-op) and `purpose`. Since lane 78,
  `--unchecked=fault-guards` at `-O1` also drops the shared
  purpose-shape gate's structural guards (named checks become builtin
  faults); verdicts are unchanged and the default output is unchanged.
- CardaLog typed purpose-gated path: honours `ledger-context` and
  `fault-guards`; refuses `purpose` (located `CLOG-E2840`).
- CardaLog FC05/FC06 dispatch: honour `ledger-context` and
  `fault-guards` (D2-off gate, disclosed above); refuse `purpose`
  (located `CLOG-E2840`).
- CardaLog fixed exact ports (`constr_redeemer`, bound-hex,
  signer-count, signer-validity, signer-paid, signer-only, paid-sum,
  validity-only, mints-exactly-one, SHA256/signer, FC05 exact
  claim/cancel, custodian-cancel, FC06 exact claim/refund) and
  bounded-auth: refuse `ledger-context`/`fault-guards` (located
  `CLOG-E2840` `route typed refuses ...`); `purpose` is refused at the
  route top.
- CardaLog public `compile --source ...`: refuses every class (located
  `CLOG-E2840`). Surface, legacy, narrowing-outside-`compile`: refuse
  or fail closed.

An unknown class is an error listing the known classes, in all five
compilers.

CABOL spending datum (user decision 2026-11-13): a SPENDING program
that never reads its datum accepts a ledger-valid spend whose V3
ScriptInfo datum is Nothing (`Constr 1 []`, CIP-69); a program that
reads a datum field still rejects Nothing fail-closed with the named
`S-02A: Spending datum is not Just` check. "Reads the datum" means the
wrapped spending-arm term references the datum variable — any datum
LINKAGE item or child, or a FUNCTION read of the spending datum, on
any path including PERFORMed paragraphs and reference-input filter
operands (`WITH DATUM-FIELD n ... <datum item>`, comparisons,
`CONSTR-TAG` checks, `CONTAINING ASSET` functions, which lower into
the preamble wrapper) — or names the script-info root (any explicit
`SCRIPT-INFO` reference or `OF SCRIPT-INFO` qualification, which
resolves through the script-info variable) — or probes the datum
root's presence (`IF <datum> IS [NOT] OMITTED`); a FILLER-only datum
group is not a read. The Maybe payload law is unchanged for both kinds: a wrong Data
kind, a tag other than Just/Nothing, or a wrong field count rejects
with the named `S-02A` checks at default, `-O1`, and `-O0`;
`--unchecked=ledger-context` leaves those checks exactly as before.

## LINKAGE items are read-only (CBL-57)

On the Cardano target, a `PROCEDURE DIVISION` write to a `LINKAGE
SECTION` item is a compile error. LINKAGE items are read-only
transaction inputs (datum, redeemer, script context): a write to one
used to compile and be silently lost — later reads resolve the
script-context field chain again. A program that needs a changed value
copies it into `WORKING-STORAGE` first:

```cobol
       LINKAGE SECTION.
       01 INPUT-N PIC 9(4).
       PROCEDURE DIVISION.
                 MOVE 7 TO INPUT-N.
```

fails with, for example (the written operand's location)

```
prog.cabol:4:27: error: [CBL-57] INPUT-N is a LINKAGE item (read-only transaction input); MOVE it into a WORKING-STORAGE item and write that.
```

instead. Every write form is refused (MOVE, COMPUTE, ADD/SUBTRACT,
SET, STRING/UNSTRING INTO, INSPECT, PERFORM VARYING, `SEARCH ...
VARYING` (on an `INDEXED BY` table the search writes the VARYING
item each position from its entry value, so a LINKAGE item there is
refused; elsewhere the VARYING name binds locally), CALL RETURNING,
and writes to subordinates, groups, REDEFINES aliases, and COPY-book
items), wherever the write sits, with the written operand's location.
Reads of LINKAGE items are unchanged. Under `COMPILER-TARGET.
MIDNIGHT-ZKIR-V1` the rule does not apply: there LINKAGE holds
ENTRY-POINT USING arguments and GOBACK RETURNING outputs, and writing
them is legitimate. Register entry: CBL-57 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Table lengths at the TxInfo boundary

A fixed table such as `10 TX-KEYS FIELD-INDEX SIGNATORIES OCCURS 10 TIMES.`
requires exactly ten entries. The decoder rejects both nine and eleven,
even if the procedure never reads the table. For variable counts, declare
the permitted range and an integer to receive the actual count.

```cobol
       WORKING-STORAGE SECTION.
       77 WS-KEY-COUNT PIC 9(2).
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TX-INFO.
          10 TX-KEYS FIELD-INDEX SIGNATORIES
             OCCURS 0 TO 10 TIMES DEPENDING ON WS-KEY-COUNT.
             15 KEY-HASH PIC X(56).
```

The ledger supplies the count. The count item must be a unique scalar
WORKING-STORAGE integer wide enough for the maximum. It is read-only in
the procedure. Both endpoints are inclusive, with a nonnegative minimum
strictly below the maximum. Within the procedure, `LENGTH OF TX-KEYS`
and `WS-KEY-COUNT` agree. The declaration above admits zero through ten
signatories. A matching key in the first slot cannot excuse an eleventh.

These checks apply to direct TxInfo list and map fields selected by
`FIELD-INDEX` or by position in a tagged TxInfo record. Maps count outer
entries, including duplicates. This covers inputs, reference inputs,
outputs, mint, certificates, withdrawals, signatories, redeemers,
datums, votes and proposals. The Lean generator uses the same bounds
independently of `ASSUME VALID LEDGER CONTEXT`. Untyped nested Value
projection limits and `OCCURS DYNAMIC` keep their existing behavior.

Migrate a former maximum of N to `OCCURS 0 TO N TIMES DEPENDING ON …`.
Previously a procedure could inspect a prefix of an overlong collection.
Recompile and regenerate verification artifacts after this change.

## A name in both WORKING-STORAGE and LINKAGE is an error (CBL-61)

On the Cardano target, a data name declared in both `WORKING-STORAGE`
and `LINKAGE` (any level, `FILLER` excluded) is a compile error even
when nothing writes it — an unqualified reference is ambiguous:

```
prog.cabol:10:11: error: [CBL-61] N is declared in both WORKING-STORAGE (8:11) and LINKAGE (10:11); rename one (an unqualified N is ambiguous).
```

reported at the first LINKAGE declaration of that name, spelled as
the first WORKING-STORAGE declaration spells it, naming every
declaration of that name in both sections (each list in declaration
order; a name declared twice in one section still raises exactly one
diagnostic). Comparison is case-insensitive (declaration grouping; a
reference must still spell the name exactly — a case-only mismatch is
CBL-84). Register entry: CBL-61 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Unsubscripted table-field references are errors (CBL-62)

On the Cardano target, a reference to a table field WITHOUT a
subscript at a position where the lowering reads or writes ONE element
value is a compile error. A table field is a data item described with
`OCCURS` (a flat `OCCURS` leaf or an `OCCURS` group) or any item
subordinate to one, at any depth. `MOVE 7 TO X` with `05 X` under
`01 G OCCURS 3 TIMES` fails with, for example (at the written
operand; expression references report their own span, other bare
statement operands fall back to the statement span)

```
prog.cabol:22:17: error: [CBL-62] X is a table field (G OCCURS 3); use X(n)
```

instead. Only single-binding names refuse (user decision 2026-10-27):
CBL-62 fires only when the referenced name has exactly one binding in
the program. A name declared more than once (any section, REDEFINES
members and group subordinates included, copybooks expanded), or also
bound by an `EVALUATE MATCHING` pattern binder, a `SELECT`, a `MAP`
key/value or `SEARCH` binder, a function-paragraph parameter, or any
other construct that introduces the name with its own value, is never
refused by CBL-62 anywhere in that program — it compiles exactly as
base. Overrides carrying the same item's value (`PERFORM VARYING` /
`UNTIL` accumulators of the item, `LINKAGE` leaf caches of the item)
are not second bindings. For example, `01 T PIC 9 OCCURS 3 TIMES VALUE
7.` with `COMPUTE N = T + 1.` refuses (`use T(n)`), while `01 G OCCURS
3 TIMES. 05 X PIC 9.` with `WHEN CONSTR 0 (X)` anywhere in the program
never refuses for `X`. A full-width `REDEFINES` alias declared once
(`01 X REDEFINES A PIC 9.`) still carries the table and still refuses.

Whole-table positions stay legal (the `SEARCH` table name,
`LENGTH OF`, `CONTAINS`, the `DISPLAY` trace of a table itself, the
`INSPECT` tallying target, and FUNCTION parameters that take a whole
table: `NULL-LIST`/`HEAD-LIST`/`TAIL-LIST`, `CONSTR-DATA` fields, the
`SERIALISE-DATA` argument, both `EQ-DATA` arguments, and `LIST-DATA`
items — `COUNT-SIGNATURES-IN` signers and the one-Data lookups stay
element positions), and subscripted reads/writes are unchanged. Rule
order on one operand: CBL-61 > CBL-57 > CBL-62 > CBL-63/64/65 — at
write positions the CBL-57 refusal fires first (a LINKAGE write is
CBL-57 whether or not it is subscripted), then CBL-62, so an
unsubscripted table field in a `STRING`/`UNSTRING` write slot reports
CBL-62, not a shape rule. Under `COMPILER-TARGET.
MIDNIGHT-ZKIR-V1` the rule does not apply. Register entry: CBL-62 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## STRING and UNSTRING follow COBOL semantics (CBL-63/64/65)

On the Cardano target, `STRING` concatenates and `UNSTRING` splits
with `WITH POINTER` and `TALLYING IN` honored. `STRING` transfers each
source in order at the pointer position (`1` when no `WITH POINTER`):
a `DELIMITED BY d` source contributes the bytes before the first `d`
(all of them when `d` is absent), `DELIMITED BY SIZE` the whole source;
a source without its own delimiter takes the next source's, and a
trailing group with none is `SIZE`. Target bytes never written keep
their old values, and a gap before the start position counts as
spaces. `UNSTRING` scans from the pointer position (`1` when absent):
each receiver takes the bytes up to the earliest match of any listed
delimiter (first-listed wins a tie; adjacent delimiters give an empty
field), then scanning continues past the matched delimiter — or, with
no match, the receiver takes the rest of the source and scanning ends.
Receivers past the end of the data are unchanged, and leftover data
after the last receiver continues normally. `TALLYING IN t` adds the
number of receivers acted upon to `t`. After the statement the pointer
holds start + bytes transferred (STRING) or examined (UNSTRING).
Results are `PIC X(n)` values in the `MOVE` representation, so later
comparisons and `MOVE`s behave as they do for a `MOVE`.

Overflow rejects the transaction instead of truncating: a starting
pointer below `1` or past the target/source end, or a `STRING` byte
that would land past the target end, fails with the script error term
(`Transaction rejected: STRING overflow`,
`Transaction rejected: UNSTRING pointer out of range`).

Shapes are checked at compile time with located diagnostics: the
`STRING` target / `UNSTRING` receiver must be an elementary
alphanumeric (`PIC X`) item (CBL-63), `WITH POINTER` must be an
integer item large enough to hold the extent + 1 (CBL-64, the ISO
rule), and `TALLYING IN` must be an integer item (CBL-65):

```
prog.cabol:16:46: error: [CBL-63] STRING INTO target NUM must be an elementary alphanumeric (PIC X) item: it is declared as PIC 9(4).
prog.cabol:16:63: error: [CBL-64] STRING pointer P must be an integer item large enough to hold 7 (target size 6 + 1): it is declared as PIC X(4).
```

A `LINKAGE` item in any of those positions still reports CBL-57, an
unsubscripted table field still reports CBL-62, and the checks above
run after both (rule order CBL-61 > CBL-57 > CBL-62 > CBL-63/64/65 —
exactly one diagnostic per operand). Register entries: CBL-63, CBL-64,
CBL-65 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

A numeric `STRING` source contributes its COBOL digits: with
`01 WS-N PIC 9(3) VALUE 42.`,
`STRING "N=" DELIMITED BY SIZE WS-N DELIMITED BY SIZE INTO WS-OUT`
stores `"N=042"` — a `PIC 9(n)` source contributes its `n` decimal
digits, zero-padded on the left. The value is held in `n` digits (a
wider value keeps its low-order `n` digits, as a `MOVE` to `PIC 9(n)`
would); an unsigned `PIC 9` drops the sign. The digit formatter is
one shared helper per program, emitted only when a program uses a
numeric source, so programs without one compile byte-identically. A
`PIC X` `OCCURS` element used as a source or delimiter behaves like
any alphanumeric item. A numeric `STRING` source with no `PIC`
(`01 N VALUE 42.`) is a located compile error (CBL-73) — without a
declared width the `n`-digit rule cannot apply:

```
prog.cabol:13:11: error: [CBL-73] STRING source N has no PIC; declare PIC 9(n) to give its digit width.
```

Three shapes are located compile errors: a signed numeric source
(CBL-69), a numeric delimiter — an integer literal or `PIC 9`
identifier in `STRING DELIMITED BY` or `UNSTRING DELIMITED BY`
(CBL-70, `delimiter must be alphanumeric`) — and a numeric
`UNSTRING` source (CBL-72):

```
prog.cabol:13:11: error: [CBL-69] STRING source WS-S is signed (PIC S9(3)); use an unsigned PIC 9 or alphanumeric item.
prog.cabol:13:11: error: [CBL-70] STRING delimiter must be alphanumeric: WS-D is declared as PIC 9(1).
prog.cabol:14:11: error: [CBL-72] UNSTRING source WS-N is numeric (PIC 9(3)); use an alphanumeric item.
```

A numeric item (`PIC 9` / `S9`, any digits, any level,
`WORKING-STORAGE` or `LINKAGE`) with a non-numeric `VALUE` is a
located compile error (CBL-76), reported at the `VALUE` literal
before any statement check runs. A `PIC 9(n)` item holds an integer,
so an alphanumeric, hex, `SPACE`/`SPACES`, or
`LOW-VALUE`/`LOW-VALUES` initializer cannot stand:

```
prog.cabol:7:27: error: [CBL-76] numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE "A,B"; hint: use VALUE 42, or declare N PIC X(3)
```

Still legal: numeric literals, `ZERO`/`ZEROS`/`ZEROES`, any `VALUE`
on a `PIC X` item, and a `PIC 9 REDEFINES` alias without its own
`VALUE` over `PIC X` storage (it stays byte-backed and keeps base
behavior). An 88-level condition name under a numeric conditional
variable with a non-numeric `VALUE` is refused the same way at its
literal, e.g. `prog.cabol:10:27: error: [CBL-76] condition MATCHED of numeric item N (PIC 9) cannot have the alphanumeric VALUE "a"; hint: use a numeric VALUE, or declare N PIC X(n)`.
`THRU`, `SPACES`, `HIGH-VALUE(S)`, `QUOTE(S)` and `ALL "x"` take no
`VALUE` position in the grammar (an 88 or item written that way is a
parse error before any lane check runs). `Midnight` targets are
unaffected. Register entry: CBL-76
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

A `USAGE BYTE-STRING` item with a numeric or boolean `VALUE` is a
located compile error (CBL-78), reported at the `VALUE` literal
before any statement check runs. A byte string cannot hold a number,
so an integer or boolean initializer cannot stand:

```
prog.cabol:9:46: error: [CBL-78] BYTE-STRING item N (PIC X(3)) cannot have the numeric VALUE 42; a byte string cannot hold a number
```

Still legal: alphanumeric and hex literals, `LOW-VALUE`/`LOW-VALUES`
(which bind bytes), any `VALUE` on a plain `USAGE DATA` or `USAGE
BINARY` item (a numeric `VALUE` there binds the COBOL integer), and
any `VALUE` on a `PIC X` item without a `BYTE-STRING` usage.
`Midnight` targets are unaffected. Register entry: CBL-78
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

A `USAGE BINARY` or `USAGE DATA` numeric item that holds an integer
is a located compile error wherever the language needs character
data from it (CBL-79). Such an item is an integer — a numeric
`VALUE` binds the COBOL integer, and an integer write keeps that
classification — so a `STRING` source, `LENGTH OF`, or an `INSPECT`
byte operand (a character target, a character search operand, a
`REPLACING` replacement) refuses with CBL-79 naming the item, its
usage and its role. A `TALLYING` search item over a whole-table list
target (an `OCCURS` table or LINKAGE list) stays legal: list counting
compares Data values, so a numeric needle compiles:

```
prog.cabol:13:11: error: [CBL-79] STRING source N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.
```

`LENGTH OF` such an item reports that CABOL does not model binary
storage width. Numeric `DISPLAY` sources keep their digit behaviour,
and the integer `TALLYING` counter stays allowed. `Midnight`
targets are unaffected. Register entry: CBL-79
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

A numeric item whose integer `VALUE` does not fit its `PIC` is a
located compile error (CBL-80), reported at the `VALUE` literal
before any statement check runs. Standard `VALUE` rules prohibit
nonzero-digit truncation, so an oversized or wrongly-signed
initializer cannot stand:

```
prog.cabol:9:40: error: [CBL-80] numeric item N (PIC 9(1)) cannot have the VALUE 42: 42 needs 2 digits but PIC 9(1) holds 1; use a wider PIC or a smaller VALUE
```

Still legal: any fitting integer `VALUE` on any usage, `VALUE 0`,
and a negative `VALUE` on a signed picture whose digits fit.
`Midnight` targets are unaffected. Register entry: CBL-80
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

An unsubscripted `LENGTH OF` a `LINKAGE` item subordinate to an
`OCCURS` table is a located compile error (CBL-81), reported at the
`LENGTH OF` expression on the Cardano target. Such a read has no
defined value: the table holds a list, not one element, so neither
an element count (that is `LENGTH OF` the table itself) nor a scalar
width can stand:

```
prog.cabol:26:24: error: [CBL-81] INPUT-N is an element of the table G (OCCURS 2 TIMES); use a subscript, e.g. INPUT-N(1)
```

When the refused name is itself a group, the hint names a
subscripted `PIC` leaf under it (a bare `H(1)` would still be a
group):

```
prog.cabol:26:24: error: [CBL-81] H is a group element of the table G (OCCURS 2 TIMES); use a subscripted PIC leaf, e.g. INPUT-N(1)
```

Still legal: `LENGTH OF` the table itself (`LENGTH OF G` counts the
elements), `LENGTH OF` a `WORKING-STORAGE` leaf, a subscripted read
(`INPUT-N(1)`), a no-`PIC` leaf, reads the language already resolves
through `PERFORM VARYING` / `SEARCH` binders, and multiply-bound
names (which keep base behaviour). `Midnight` targets are unaffected.
Register entry: CBL-81
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Nested OCCURS reads index each level (CBL-82)

On the Cardano target, a subscripted read of a `LINKAGE` leaf under
one or more `OCCURS` groups lowers by indexing the table at each
`OCCURS` level, then walking the intermediate groups to the leaf
(`INPUT-N(1)` under `G OCCURS 2 TIMES > H` reads element 1's `H`
field). The count includes a table sitting directly under
`SCRIPT-INFO`: `INPUT-N(2, 1, 2)` under
`G OCCURS 2 TIMES > H OCCURS 2 TIMES > J OCCURS 2 TIMES` reads
element 2's `H` element 1's `J` element 2. A read needs exactly one
subscript per `OCCURS` level above the leaf; any other count, or a
descent crossing a `DYNAMIC` table at any level (an outermost or
middle `DYNAMIC` group, or a `DYNAMIC` table sitting directly under
`SCRIPT-INFO`), a `TAG` group, a `MAP` group, a `REDEFINES` group,
an `OPTIONAL` group, or a declared-type (`USAGE`-typed) item, is a
located compile error instead of a runtime fault. The qualifier
selects the declaration: a qualified read lowers exactly like the
unqualified read of the selected declaration, so a well-supplied
qualified nested read (`INPUT-N OF H (2)` for one `OCCURS` level)
reads the value, while a wrong subscript count refuses the same way
at the read. A qualified read whose declaration is a flat leaf
(`INPUT-N OF REC2 (2)` where REC2's `INPUT-N` carries its own
`OCCURS`) keeps the flat read:

```
prog.cabol:27:24: error: [CBL-82] INPUT-N needs 2 subscripts (one per OCCURS level: G, H); got 1
```

`Midnight` targets are unaffected. Register entry: CBL-82
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Undeclared SEARCH VARYING names are errors (CBL-83)

On the Cardano target, `SEARCH ... VARYING` over a table declared
with `OCCURS ... INDEXED BY` names a data item or index the program
declares. COBOL rejects an undeclared identifier in `VARYING`
position, and the historical position-literal binding hid the
mistake — worse, the scan still starts from the entry index, so the
value differs from a compiler that scans from 1:

```cobol
           SET GI TO 2.
           SEARCH G VARYING Q
               WHEN INPUT-N(Q) = 7
                   COMPUTE L = 1
           END-SEARCH.
```

fails with, for example (the `VARYING` operand's location)

```
prog.cabol:26:24: error: [CBL-83] Q is not declared (no DATA DIVISION item, INDEXED BY index, or flow-local binder spells it); SEARCH VARYING needs a declared data item or index name.
```

instead. The refusal fires only on `INDEXED BY` tables and only for
names nothing declares: a group or an alphanumeric item (declared,
but not an integer at entry) keeps the legacy literal binding, as
do tables without `INDEXED BY`; a declared data item, an `INDEXED
BY` index, a flow-local binder (loop counter or accumulator, outer
`SEARCH` position, `MAP` binder), the table's own index or implicit
`<table>_IDX` compatibility alias, and a ScriptInfo identity name
all keep their bindings. `Midnight` targets are unaffected.
Register entry: CBL-83
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Case-only name mismatches are errors (CBL-84)

On the Cardano target, user-defined names are case-sensitive (user
decision 2026-11-11): a reference whose spelling differs from a
declaration only in letter case is a located compile error naming
the declared spelling and location. Declarations that differ only by
case keep the existing ambiguity errors (CBL-61, CBL-77); keywords
stay case-insensitive (`move`, `compute` still work):

```cobol
       01 WS-X PIC 9(3) VALUE 0.
           MOVE 5 TO ws-x.
```

fails with, for example

```
prog.cabol:22:22: error: [CBL-84] ws-x is not declared; did you mean WS-X (declared at 9:11)? Names are case-sensitive.
```

instead of writing an invisible variable (the old `MOVE` compiled
and the later exact-spelled read saw the initial value). The same
refusal covers every reference position the CBL-77 pre-pass walks —
reads and writes, `OF`/`IN` qualifiers (field and qualifier sides),
88 condition names (bare and qualified), `INDEXED BY` index uses
(`SET`, `SEARCH VARYING`, subscripts), `PERFORM VARYING` counters
(declared or not), `SEARCH` tables, paragraph targets (refused at
the target name), `REDEFINES` targets (refused at the alias
declaration), `SCRIPT-PARAMETERS` items, `SELECT` binder names
(reads, writes, and `SEARCH VARYING`), flow-local binders
(`EVALUATE MATCHING` / `WHEN CONSTR` binds, `MAP-OF` key/value,
`SEARCH` stepped names). A `SEARCH VARYING` introduction shadows a
same-spelled declaration even over a table without `INDEXED BY`
(the loop steps its own flow-local). A
case-variant use of a binder after its loop is refused the same way,
naming the binding (the `VARYING` counter operand, the `MAP-OF`
binder token) — whether or not the value is later used, dead, or
optimized away. A case-only reference refuses wherever the flow
check sees it; the verdict never depends on liveness. The `PROCEDURE DIVISION USING` clause is checked in
validation instead (PURP004 owns the clause): a case-only mismatch
with the `LINKAGE` 01 record is the same located CBL-84 at the
clause name. A name nothing declares keeps today's diagnostic
(`CBL-83` for `SEARCH VARYING`, `UndefinedCondition` for 88s, the
paragraph/lowering errors otherwise). `Midnight` targets are
unaffected. Register entry: CBL-84
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

What stays tolerant, and why: a name no declaration or binder
spells in any letter case is outside the decision — it keeps the
legacy diagnostic (an undeclared `SEARCH VARYING` name still
refuses `CBL-83` on `INDEXED BY` tables and still takes the legacy
position-literal binder on other tables; an undeclared
`PERFORM VARYING` counter still binds; procedure-write-bound
implicit locals such as `MOVE 1 TO ZZZ` still compile; anything
under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` is unchanged, including
`ENTRY-POINT ... USING`). Location notes: a `SELECT` binding has
no per-clause source span, so its "declared at" is the
`ENVIRONMENT DIVISION` holding the clause; an `INDEXED BY`
"declared at" points at the index name in the clause; a `MAP-OF`
key/value "declared at" points at the binder token; a `MATCHING`
bind "declared at" is the `EVALUATE` statement (the parser drops
binder spans today); a paragraph
refusal sits at the target name in every `PERFORM` form.

Which write is named: the "declared at" is the installation that
reaches the use on the definite path — a write overwritten on every
path is never named, so a stale caller or pre-loop write loses to
the callee or loop-body write that overwrites it. Where two
installations genuinely may reach (an unknown branch, a test-before
loop, a runtime `n TIMES` count), the diagnostic names the
deterministic textually-last one; the choice can differ between the
default (pasted), shared, and recursive call/return routes, and a shared paragraph and its
pasted twin can report different token pairs for the same program
(first error in lowering order wins per route). An `IF` with a
literal condition folds (a dead arm never binds); `EVALUATE`
literal arms do not. Programs that mix spellings and compiled
before (including a mixed-case `SEARCH VARYING` program) now
refuse — that flip is the intended 2026-11-11 behaviour. An
exact-spelled reference is never refused by the name checker: the
program lowers exactly as it does on the base compiler, so every
exact-spelled program the base compiler accepts keeps the base
value. Where the base compiler instead dies with an unlocated
`[BE-CPS-WF] Free variable in CPS` on such a program, the same
failure is reported as a located error naming the read site, for
example `QQ is read where no declaration or loop counter reaches
it` (same refusal class, better diagnostic; no other behaviour
change). The location is the read's own source span when the lowered
program preserves it, else the lowering's first recorded operand span
for that name (source reads before `SEARCH VARYING` references before
writes); a compiler-synthesized read (e.g. an unbound accumulator
init) is located at the statement that emits it.

## MOVE of a USAGE DATA value into a group is an error (CBL-85)

On the Cardano target, a `MOVE` of a `USAGE DATA` value — a scalar or
table-element source, `LINKAGE` or `WORKING-STORAGE`, qualified or
not — into a group item is a located compile error (user decision
2026-11-11). The same refusal covers every other source that denotes
a Data value: a live `SELECT`-bound name (including `UTXO-REFERENCE`
binds, which hold a `TxOutRef` Data term), a `MAP-OF ... TO DATA`
iteration binder, an
`EVALUATE MATCHING` arm bind holding raw Data (a `PIC`-converted bind
unwraps and is not a Data value), a `CALL ... RETURNING` name
registered Data-bound, a `SCRIPT-PARAMETERS` name, a `FUNCTION`
result of Data type (`I-DATA`, `B-DATA`, `LIST-DATA`, `CONSTR-DATA`,
`HEAD-LIST`, `TAIL-LIST`), and the preamble-bound
`CURRENT-SPENDING-UTXO` under Spending (a `TxOutRef` Data term).
`CURRENT-POLICY-ID` is a bytestring, not Data, so it keeps the
alphanumeric-to-group behaviour. A group holds one value per member, so a
raw Data value has no defined landing: before, the scalar form
compiled as a silent no-op (the members kept their `VALUE` defaults)
and the element form faulted at run time:

```cobol
       01 GD.
          05 GA PIC 9(5) VALUE 0.
          05 GB PIC X(3) VALUE "abc".
           MOVE DN(2) TO GD.
```

fails with, for example

```
prog.cabol:24:12: error: [CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.
```

instead. The diagnostic is located at the `MOVE` statement's span, on
the pasted, the shared-`PERFORM`, and the recursive-`PERFORM` call/return path, at the default and the
zero call budget.

For `USAGE DATA` sources, `MOVE` is defined as follows: into a
`USAGE DATA` item the value copies raw; into a `PIC` item it converts
by the destination `PIC` (the transaction faults when the Data is of
another kind); into a group it is the refusal above. A `USAGE DATA`
leaf under a static `OCCURS` group reads raw Data like an own-`OCCURS`
table leaf. Writing into a `USAGE DATA` table element takes the
write's kind: a bytes write (`"abc"`, a `PIC X` scalar) is stored as
bytes Data (`bData`), an integer write as integer Data (`iData`), and
a value that is already Data is stored raw — a bytes write no longer
faults `Expected integer`.

Still legal: a `MOVE` of a group into a `USAGE DATA` item, a
group-to-group `MOVE`, and every `MOVE` whose destination is a
`USAGE DATA` item or a `PIC` field. `Midnight` targets are unaffected.
Register entry: CBL-85
in `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Conditions must be Bool (CBL-66)

On the Cardano target, every condition position — `IF`,
`PERFORM UNTIL`, `EVALUATE WHEN` (including `EVALUATE TRUE`),
`NOT`/`AND`/`OR` operands, `= TRUE` / `= FALSE` — refuses a term
that is not a condition (a comparison, a condition name, a `Bool`
function). A non-`Bool` term used to compile and reject every
transaction at run time:

```cobol
           IF FUNCTION LENGTH-BYTESTRING("a")
```

fails with, for example

```
prog.cabol:15:15: error: [CBL-66] IF condition must be a condition (comparison, condition name, Bool function); got an integer expression
hint: write IF FUNCTION LENGTH-BYTESTRING("a") > 0
```

instead. The diagnostic is located at the offending operand's span
and names its position. Comparisons, condition names, and `Bool`
`FUNCTION`s such as `EQUALS-BYTES` still compile. Under
`COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply.
Register entry: CBL-66 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Alphanumeric and numeric do not compare (CBL-67)

On the Cardano target, comparing an alphanumeric with a numeric is a
compile error, for every comparison operator and every comparison
position (`IF`, `PERFORM UNTIL`, `EVALUATE` subject/object pairs,
conditions nested in `NOT`/`AND`/`OR`):

```cobol
       01 WS-N PIC 9.
           IF WS-N = "a"
```

fails with, for example

```
prog.cabol:15:15: error: [CBL-67] cannot compare numeric WS-N (PIC 9) with alphanumeric literal "5"
hint: compare with 5, or use a PIC X item
```

instead. The diagnostic is located at the comparison's offending
operand span. Such comparisons used to compile and reject at run
time. Comparisons of two numerics and of two alphanumerics still
compile. A condition name is an implicit comparison of its parent
with its `VALUE`, refused the same way at every condition position
(`IF`, `PERFORM UNTIL`, `EVALUATE WHEN`, `NOT`/`AND`/`OR`):

```cobol
       01 N PIC X VALUE "a".
       88 MATCHED VALUE 1.
           IF MATCHED
```

fails with, for example

```
prog.cabol:16:16: error: [CBL-67] cannot compare alphanumeric N (PIC X) with numeric condition value 1 (88 MATCHED)
hint: use 88 MATCHED VALUE "1", or a PIC 9 parent
```

instead, located at the condition-name reference. Such comparisons used
to compile and reject at run time. Comparisons of two numerics and of
two alphanumerics still compile. `Bool` and UTXO
references are definite kinds of their own: a `Bool` compared with a
number, or a UTXO reference compared with a non-UTXO value, is
refused at every comparison position —

```cobol
           IF FUNCTION EQUALS-BYTES("a", "a") = 1
```

fails with

```
prog.cabol:15:15: error: [CBL-67] cannot compare Bool FUNCTION EQUALS-BYTES("a", "a") with numeric 1
hint: write IF FUNCTION EQUALS-BYTES("a", "a")
```

and

```cobol
       01 WS-N PIC 9(4).
           IF WS-N > TRUE
```

fails with

```
prog.cabol:15:22: error: [CBL-67] cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE
hint: compare two numbers or two Bools
```

and

```cobol
           IF CURRENT-SPENDING-UTXO = 1
```

fails with

```
prog.cabol:15:15: error: [CBL-67] cannot compare a UTXO reference CURRENT-SPENDING-UTXO with numeric 1
hint: compare two UTXO references or two non-UTXO values
```

instead. Operands denoting run-time `Data` (`LINKAGE` `USAGE DATA`
items, table elements) stay lenient, and `Bool` `FUNCTION`s compared
with `TRUE`/`FALSE` as today, condition names, `UTXO = UTXO` and
`numeric = numeric` still compile.

A proven Data operand compares with neither side either: a `MAP-OF ...
TO DATA` iteration binder and a non-`UTXO-REFERENCE` `SELECT`-bound name
(every other `SELECT` form binds a Data term) are Data while the
lowering reads the original binding — a write to the name (spelled any
case), shadowing by another binder, or a binder-form bind of the name
anywhere in the program (`SEARCH VARYING`, an `EVALUATE MATCHING` arm
bind, a nested `PERFORM VARYING ... IN` install, a `PERFORM VARYING`
counter — including inside performed paragraphs, which the lowering
pastes at the `PERFORM` site (or threads through the shared
call/return edge for recursive `PERFORM`)) ends the
fact — so comparing one with a numeric or
alphanumeric literal or item is refused the same way (at comparison
positions; `FUNCTION`-argument and arithmetic positions keep their
own leniency rules). A binder name bound by exactly one binder
occurrence and never written keeps its `MAP-OF` fact; a `SELECT` name
never written and never binder-bound keeps its `Data`/`Utxo` fact. A `SELECT` name assigned `TO UTXO-REFERENCE`
binds a TxOutRef Data term on every path, so it proves `Utxo` at
comparison positions instead (`IF U1 = 1` is refused as a UTXO
reference compared with a number); a re-bound or written
`UTXO-REFERENCE` name stays `Unknown`. Data compared with Data still
compiles, using the Data equality builtin; Data ordering (`<`, `>`,
`<=`, `>=`) is refused, since Data has no ordering builtin:

```cobol
       01 W USAGE DATA.
           MOVE "a" TO W.
           IF W = 1
```

fails with, for example

```
prog.cabol:15:15: error: [CBL-67] cannot compare W (alphanumeric) with numeric literal 1
hint: compare two numerics or two alphanumerics
```

A scalar `USAGE DATA` item holds its native empty-bytestring initial
value, so an unwritten item compares as alphanumeric (`IF W = ""`
compiles with the value the lowering reads; `IF W = 1` is refused as
above). A written item takes the kind of its writes: all-Bytes writes
stay Bytes, while mixed-kind or unproven writes stay `Unknown` and
lenient (the accepted gap — see `DEBT-CBL67-UNKNOWN-MIXED-USAGE-DATA`
in `lode/DEBT.md`). What the front end does not prove stays assumed
well-typed: a `USAGE DATA` item with mixed-kind or unproven writes, a
`LINKAGE` `USAGE DATA` item, `LINKAGE` items without a proven `PIC`
rule, `SCRIPT-PARAMETERS` reads, unproven `FUNCTION` results,
binder/`SELECT` names written or re-bound anywhere in the program
(spelling compared case-insensitively — conservative: a
different-case write is refused as `CBL-84` before lowering, so
treating the binder as written is a safe over-approximation; the
void is flow-insensitive: a write after the read still ends the fact),
`WS` group items compared as a whole (groups bind no scalar), binder
names read inside a performed paragraph (the pasted paragraph captures
the loop binding while the classifier sees no binder), a `WS` item
used as a `SEARCH VARYING` index, read after `END-SEARCH` (the index
bind ends the `PIC` fact — `Unknown` at every read — while the
comparison lowering keeps the historical picture dispatch, so the dead
read faults at `O0` and is erased at `O1`/`O3`/default),
binder/`SELECT` reads at `FUNCTION`-argument and arithmetic
positions (proven kinds are compared at comparison positions only), a
`REDEFINES` alias whose picture crosses its base's proven kind,
undeclared names (refused at every level — no binding; unlike a binder
name read in a performed paragraph, which compiles), and unproven table
reads and table elements.

Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not
apply. Register entry: CBL-67 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Fixed-width ledger slots reject wrong-width comparisons (CBL-88)

On the Cardano target, a comparison of a fixed-width ledger slot
against compile-time-known bytes of another width can never match,
so it is a located compile error (user decision 2026-11-23:
ADDENDUM 12(8) txid rule and ADDENDUM 12(1) fixed-width ledger
fields). Covered slots: `TX-ID` linkage leaves (the 32-byte
transaction id), `SIGNATORIES` leaves (28-byte payment key hashes),
`SELECT` hash/asset slots versus `SELECT` counterparts, and every
hash/policy/name operand position (`ASSERT ... AT SCRIPT-HASH`,
`VALIDATE SIGNATURES`, `COUNT`/`SUM` helpers, reference-input
filters, continuing-asset clauses, asset builtins):

```
prog.cabol:15:15: error: [CBL-88] cannot compare TXID (32-byte transaction id) with the "abcde" literal (5 bytes): TXID (32-byte transaction id) is 32 bytes, so this check can never match
hint: a transaction id is 64 hexadecimal characters (32 bytes), a 64-character x"..." hex literal, a txid-typed constant or parameter, or a value read from the ledger
```

The refusal is located at the known-width side (a literal-side
refusal points at the literal's closing quote). Valid widths,
txid-typed constants/parameters, and unknown-width ledger values
lower exactly as before. Precedence: CBL-88 records during lowering
and the final phase raises the smallest source-order refusal;
lane 38's CBL-67 kind gate fires first wherever a kind mismatch
coincides, and whole-`TxOutRef` slots stay kind-gated. Only
`Equal`/`NotEqual` are gated; ordering stays lexicographic.
Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply.
Register entry: CBL-88 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## EVALUATE subject WHEN value compares by value

On the Cardano target, `EVALUATE <subject> WHEN <value>` compares the
subject with the value for equality (`subject = value`). The value may
be a literal or a data item, numeric or alphanumeric; a
numeric/alphanumeric kind mismatch is refused with the located
`[CBL-67]` diagnostic at the value (comparing two numerics or two
alphanumerics still compiles). `WHEN <low> THRU <high>` compares the
subject against the inclusive range, and `WHEN OTHER` is unchanged.
`EVALUATE TRUE WHEN <condition>` is unchanged: condition arms
(including condition names) are tested as conditions, not compared
with a subject.

A `WHEN` arm naming an 88-level condition-name under a non-`TRUE`
subject is a located compile error: condition-names are tested only
under `EVALUATE TRUE` — use `EVALUATE TRUE`, or compare the subject
against a literal or data item:

```cobol
       01 N PIC 9.
       01 FLAG-X PIC X(1) VALUE "N". 88 IS-YES VALUE "Y".
           EVALUATE N WHEN IS-YES ADD 1 TO N WHEN OTHER ADD 2 TO N END-EVALUATE.
```

fails with, for example

```
prog.cabol:15:15: error: EVALUATE N WHEN IS-YES: IS-YES is a condition-name (88-level); condition-names are tested only under EVALUATE TRUE — use EVALUATE TRUE, or compare the subject against a literal or data item
```

instead. The diagnostic is located at the `WHEN` arm. Previously the
condition was tested and the subject ignored; a bare data-item `WHEN`
previously refused (`Undefined condition name`) and now compares.

## Unsupported jumps name the structured alternative

`EXIT PARAGRAPH`, `EXIT SECTION`, `GO TO`, and `STOP RUN` remain
unsupported, but the parser reports a located error naming the
structured alternative instead of a generic syntax error:

```cobol
           GO TO DONE-PARA.
```

fails with, for example

```
prog.cabol:15:15: error: GO TO is not supported: use PERFORM / EVALUATE instead of jumps
```

`STOP RUN` suggests `GOBACK`; `EXIT PARAGRAPH` and `EXIT SECTION`
suggest restructuring with `IF` or `EXIT PERFORM` in the inline loop.

## MOVE literals must match the PIC width (CBL-68)

On the Cardano target, a `MOVE` of a literal whose byte length
differs from the receiving item's `PIC X` width is a compile error —
the same exemptions the `VALUE` clause already enforces (an empty
literal and `SPACES` pass; hex literals count decoded bytes). Only
alphanumeric destinations are checked; a numeric destination with an
alphanumeric literal is already refused by the semantic check
(`TYPE003`):

```cobol
       01 WS-NAME PIC X(5).
           MOVE "ab" TO WS-NAME.
```

fails with, for example

```
prog.cabol:12:17: error: [CBL-68] literal is 2 bytes but WS-NAME is PIC X(5); use a 5-byte literal or PIC X(2)
```

instead. The diagnostic is located at the `MOVE` literal's span.
`MOVE` of a variable is unchanged — only literal sources are
checked. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not
apply. Register entry: CBL-68 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Ambiguous data names are refused (CBL-77)

On the Cardano target, a bare (unqualified) reference to a data name
with more than one `DATA DIVISION` declaration it could denote is a
compile error at the reference — at every read and write position
(conditions, `MOVE` source/destination, arithmetic, `FUNCTION`
arguments, `STRING`/`UNSTRING`, `SET`, `SEARCH`, `PERFORM VARYING`,
`CALL USING`, `GOBACK RETURNING`, `LENGTH OF`, subscripts, 88
condition names declared under two parents, `REDEFINES` aliases
sharing a name with another item, group-`REDEFINES` leaves, `WS` vs
`LINKAGE` duplicates). The diagnostic locates at the ambiguous name
token itself (lane 69 r17: e.g. the `X` in `LENGTH OF X`, not the
`LENGTH` keyword or the statement start):

```cobol
       01 H.
       05 N PIC X(3) VALUE "ABC".
       01 G.
       05 N PIC S9(3) VALUE -5.
           IF N = 5 ...
```

fails with, for example

```
prog.cabol:14:15: error: [CBL-77] N is ambiguous (N OF H, N OF G); qualify it
```

instead of compiling `equalsByteString (con integer -5)` (the value
of `G.N`, the operator of `H.N`), which faults every transaction
with `Type mismatch: Expected bytestring constant`. The candidates
are listed in declaration order, each as the shortest
`OF`-qualification that names exactly that candidate; uniqueness is
judged with the name class's own equality. Data-name candidates
never differ only by case: declarations that differ only by case are
still grouped (one CBL-77 for the name), while a reference spelled
differently from its declaration only in case is refused outright
(CBL-84) instead of rendering as a candidate. 88 candidates keep
case-sensitive uniqueness like their resolution. A qualified
reference still matching more than one declaration (e.g. `N OF G`
where `G` holds two `N` at different depths) is refused the same
way. A qualified reference matching exactly one declaration
compiles, and everything on that reference — the value read, the
comparison/arithmetic operator dispatch, the later diagnostic
checks — reads that same declaration. A data name may be declared
more than once in `WORKING-STORAGE` only in different `01` (or
`77`) records, and only for plain items. Declaring it twice inside
one `01` record is a compile error at the second declaration (also
`CBL-77`, before every reference check):

```cobol
       01 G.
       05 A.
       10 N PIC 9.
       05 B.
       10 N PIC 9.
```

fails with, for example

```
prog.cabol:9:15: error: [CBL-77] N is declared twice in record G (N OF A, N OF B); rename one
```

The same holds when a duplicated `WORKING-STORAGE` name is a
`REDEFINES` alias or a group-`REDEFINES` leaf (the other declaration
may be anywhere in `WORKING-STORAGE`), e.g. `N is a REDEFINES item
and is also declared as N OF H; rename one`. By contrast `01 G`
and `01 H` each holding a plain `N` stays allowed: `IF N OF G = 5`
compiles and reads `G.N`, while bare `N` is still `CBL-77`.
`LINKAGE` duplicates are not restricted. Not ambiguous: a name declared
once; a reference bound to a non-`DATA` local that shadows `WS`
names (loop binders, `SELECT`-bound names, `SCRIPT-PARAMETERS`,
function value parameters); built-in names with exactly one `WS`
homonym; `FILLER`; paragraph and section names. CBL-77 comes before
every other check on the same reference. Under
`COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply.
Register entry: CBL-77 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

`LENGTH OF` a `PIC X` scalar is its run-time byte length
(`lengthOfByteString` of the value it holds now): with
`01 WS-NAME PIC X(5) VALUE "ABCDE".`,
`COMPUTE WS-LEN = LENGTH OF WS-NAME` stores `5`. `LENGTH OF` a
`PIC 9(n)` scalar is `n`, the digit width (the bytes its digits
take in `STRING`; COBOL DISPLAY size), a compile-time constant:
with `01 WS-N PIC 9(3) VALUE 42.`, `COMPUTE L = LENGTH OF WS-N`
stores `3` (`01 WS-N PIC 9 VALUE 5.` gives `1`). Signed `PIC
S9(n)` is `n` as well (the sign does not change the digit
width). `LENGTH OF` a list/table still counts its elements.
`LENGTH OF` a group item is a located compile error (CBL-71):

```
prog.cabol:16:30: error: [CBL-71] LENGTH OF a group item is not defined in CABOL (members are separate values); use LENGTH OF A, ...
```

Register entries: CBL-69, CBL-70, CBL-71, CBL-72, CBL-73, CBL-76 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

`LENGTH OF` a `PIC X`/`PIC A` `LINKAGE` leaf declared
`USAGE BYTE-STRING` is its run-time byte length, exactly like a
`DISPLAY` alphanumeric leaf (a 3-byte datum gives `3`, a 5-byte
datum gives `5`, at every budget and optimization level). Plain
`USAGE DATA` keeps its previous behaviour.

## SEARCH steps INDEXED BY indices

On the Cardano target, `SEARCH` over a table declared with
`OCCURS ... INDEXED BY` steps the first `INDEXED BY` index,
following COBOL. The scan starts from the index's current value,
so the program `SET`s the index first, as in COBOL (an index that
is never `SET` starts at `1`):

```cobol
       15 G OCCURS 2 TIMES INDEXED BY GI.
          20 INPUT-N PIC 9(3).
       ...
           SET GI TO 1.
           SEARCH G
               WHEN INPUT-N(GI) = 7
                   COMPUTE L = 1
           END-SEARCH.
```

`WHEN` conditions are tested in order at each position, starting
from the index's entry value (positions below it are skipped). On
the first true `WHEN`, its statements run and the search ends
with the index holding that position: on datum `[5, 7]` the
search above stores `L = 1` with `GI = 2`; on `[7, 5]` it stores
`L = 1` with `GI = 1`. If the index passes the table size (or
starts above it), `AT END` runs when present, otherwise control
continues after `END-SEARCH`. After an exhausted scan the index
holds the table size plus one (`GI = 3` for the 2-element table
above); when the scan never starts (entry above the size) the
entry value is untouched. Tables without `INDEXED BY` keep the
historical implicit `<table>_IDX` index, byte-for-byte.

`SEARCH ... VARYING` follows the COBOL parallel rule: `VARYING`
the table's own index name steps that index; `VARYING` an index of
another table, or a `WORKING-STORAGE` numeric data item, increments
it by the same amount and at the same time as the searched table's
index — it is never assigned the position. A `LINKAGE` item in
`VARYING` position is a located CBL-57 refusal where the parallel
rule applies — on an `INDEXED BY` table with a `VARYING` name that
reads as an integer (the search writes the VARYING item each
position from its entry value); on a table without `INDEXED BY`
the `VARYING` name binds locally, like the implicit index. With
entry values `GI = 2`,
`J = 1` on `[7, 5]`, `SEARCH G VARYING J WHEN INPUT-N(J) = 7`
examines position 2 with `J = 1`, finds `7`, and ends with `GI =
2`, `J = 1`; on exhaustion an item that started at `J0` with index
entry `G0` holds `J0 + (n + 1 - G0)`. A `VARYING` name that names
nothing declared — no `DATA DIVISION` item, `INDEXED BY` index, or
flow-local binder — on an `INDEXED BY` table is a located CBL-83
refusal (COBOL rejects the undeclared name; the silent literal is
gone). A group or an alphanumeric item (declared, but not an
integer at entry) keeps the historical position-literal binding,
as do tables without `INDEXED BY`.

`SEARCH ALL` is the same single-`WHEN` linear scan with the found
position in the table index (CABOL has no `ASCENDING`/`DESCENDING
KEY`), except the entry index is ignored: the scan always starts
at position 1. On a miss the index holds the table size plus one
(COBOL leaves the index unpredictable there; CABOL pins the
serial-scan value deterministically). This holds on the pasted
(inlined) path, the shared-`PERFORM` path, and through recursive
`PERFORM` call/return edges, and for `LINKAGE`
(datum) tables as well as `WORKING-STORAGE` tables — including a
`SEARCH` nested in another `SEARCH`'s `WHEN`/`AT END` arm. A
`SEARCH` inside an inline `PERFORM` loop (`VARYING`, `UNTIL`,
`n TIMES`, `WITH TEST AFTER`, `VARYING ... IN` a map) leaves the
stepped indices holding their last value after `END-PERFORM`, as
in COBOL.
As a compatibility alias, the implicit `<table>_IDX` steps
alongside on `INDEXED BY` tables, so `WHEN`s written against it
keep examining each position; the decided index is the
`INDEXED BY` one.

COBOL references: ISO/IEC 1989:2002 section 14.8.33 (format 1
serial `SEARCH`, format 2 `SEARCH ALL`); IBM Enterprise COBOL for
z/OS Language Reference, `SEARCH` statement (serial start from the
index setting, "`VARYING` ... incremented by the same amount as,
and at the same time as" the search index, "`SEARCH ALL` ...
the initial setting of the index-name ... is ignored"). Index
spelling is case-sensitive as in the rest of the compiler: `SET gi
TO 2` with `INDEXED BY GI` is a located `CBL-84` naming the declared
index (see "Case-only name mismatches are errors"). `SET` only assigns (`SET id
TO operand`); use `COMPUTE GI = GI + 1` to step an index.

## A `*` comment inside an unfinished statement is an error (LD-C1, PARSE-044)

A `*` in the first non-whitespace column of its line starts a comment —
unless the previous statement is unfinished and the line looks exactly
like a multiplication continuation. In that case the line is refused at
lex time instead of being silently eaten as a comment (user decision
2026-11-13):

```cobol
           COMPUTE N = I + 1
* 7.
```

fails with, for example

```
prog.cabol:13:1: error: [PARSE-044] '*' starts a comment inside an unfinished statement; use *> for a comment or put the operand on the previous line
```

instead. A statement is unfinished exactly in the controller ruling's
two states: (i) the previous significant token is an operator or
`=`/`(` that requires an operand, or (ii) the `*` line could continue an
arithmetic or relational expression — the previous token ends an
operand in a `COMPUTE` right-hand side or in an `IF`/`ELSIF`/`WHEN`
(`EVALUATE` and `SEARCH`), `UNTIL` (`PERFORM`), or `ASSERT` condition.
A `*` line in either state is refused whatever its text is (number,
variable, signed, prose). Anything else stays a comment: prose and
numbered lists, identifier content such as `* datum.`, bare `*` lines,
comments after a complete statement (`MOVE 3 TO N`, a completed verb),
after a period, at file start, or at paragraph/division boundaries —
and `*>` anywhere, which is the documented escape hatch for a real
comment in these positions. Note: `IF (I + 1)` followed by a `* 2 > 0`
line is a comment on both revisions (the `(` after `IF` opens a
condition paren, not an arithmetic operand), and the program then fails
with the same generic syntax error on both revisions — only the
diagnostic differs from `PARSE-044`. Well-formed programs are
unchanged: no tracked source changes its verdict or its compiled UPLC.
Register entry: LD-C1 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## FUNCTION argument kinds (CBL-74)

On the Cardano target, every `FUNCTION` with typed (bytestring,
integer, Boolean) parameters checks each argument position, in both
directions — a `PIC 9` item where a bytestring is expected, a `PIC X`
item where an integer is expected:

```cobol
       01 WS-N PIC 9(4).
           MOVE FUNCTION LENGTH-BYTESTRING(WS-N) TO WS-N.
```

fails with, for example

```
prog.cabol:15:44: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))
```

instead. The diagnostic is located at the offending argument's own
span (the `WS-N` argument above starts at column 44, not the call at
column 17) and names the argument with its picture. Such calls used
to compile and reject at run time. A `CBL-74` refusal is reported after
all other compile errors: when the program has any other compile error, that
error is reported first, and the `CBL-74` error appears after it is
fixed. Only definite mismatches refuse: LINKAGE/DATA
items decoded at run time, table elements, undeclared names and
`Data`/unknown-kind call results keep today's behavior, as do
`KData`, `KIntLit`, `G1`/`G2` and Miller positions. A named `PIC X`
item where a bytestring is expected still compiles, as does a named
`PIC 9` item where an integer is expected. Under
`COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply.
Register entry: CBL-74 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Builtin FUNCTION and CALL names have one canonical spelling (LD-C4, TYPE009)

On the Cardano target, every builtin `FUNCTION` name and every static
`CALL` name has exactly one canonical spelling; any other spelling that
still names a known builtin is a located compile error naming the
canonical spelling (user decision 2026-11-13):

```cobol
           COMPUTE N = FUNCTION APPEND-BYTES("a", "b")
```

fails with, for example

```
prog.cabol:15:24: error: [TYPE009] FUNCTION APPEND-BYTES is not the canonical spelling; use FUNCTION APPEND-BYTESTRING
```

instead. The canonical spellings are the documented names —
`SHA-256`, `APPEND-BYTESTRING`, `SLICE-BYTES`, `LENGTH-BYTESTRING`,
`EQUALS-BYTES`, `LT-BYTES`, `LESS-THAN-EQUALS-BYTESTRING`, `LE-INTEGER`,
`LESS-THAN-INTEGER`, `EQ-DATA` (not `EQUALS-DATA` or `DATA-EQUALS`),
`EQ-INTEGER`, `INTEGER-TO-BYTESTRING`, `BYTESTRING-TO-INTEGER`,
`CONS-BYTES`, `INDEX-BYTES`, `SERIALISE-DATA`, the single-form
`AND`/`OR`/`XOR`/`COMPLEMENT`/`SHIFT`/`ROTATE`/`TEST-BIT`/`WRITE-BIT-BYTESTRING`
family, `BYTESTRING-AND`/`BYTESTRING-OR`/`BYTESTRING-XOR`, and the
`VALUE-OF-*`/`SUM-*`/`COUNT-*`/time/BLS families; static `CALL` names
keep their existing lowercase spellings (`CALL "data-equals"`, `CALL
"blake2b_256"` — not `CALL "blake2b"`). Builtin names are
case-sensitive: unlike data names, they are never folded. A spelling
change never changes the compiled UPLC: rewritten tracked sources are
byte-identical except CU-020 and CU-043, which are alpha-equivalent
only at `-O1` (binder renaming only; same evaluated values). A dynamic
`CALL` target whose value is statically known (a `WORKING-STORAGE` item
with a `VALUE` literal that is never written) is checked like a literal
`CALL`; a genuinely runtime-valued target still dispatches, with
retired spellings mapped to the canonical builtin, so no compiled
artifact faults. The Midnight intrinsics (`CALL "GET-LOCAL-WITNESS"`,
`FUNCTION PERSISTENT-HASH`) are unaffected.
Register entry: LD-C4 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Arithmetic operands must be numbers (CBL-75)

On the Cardano target, every arithmetic position — `COMPUTE`,
`ADD`, `SUBTRACT`, `MULTIPLY` and `DIVIDE` (the `*`/`/` operators),
nested expressions — checks each direct operand at every
optimization level:

```cobol
           COMPUTE WS-N = FUNCTION APPEND-BYTESTRING("a", "b") + 1.
```

fails with, for example

```
prog.cabol:15:27: error: [CBL-75] arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); COMPUTE needs numbers
```

and

```cobol
           COMPUTE WS-N = TRUE + 1.
```

fails with

```
prog.cabol:15:27: error: [CBL-75] arithmetic operand is a Bool (TRUE); COMPUTE needs numbers
```

instead. The diagnostic is located at the operand's own span and
names the enclosing statement. Such additions used to compile and
reject at run time (`-O0` faults; `-O3` accepts only because the dead
store is removed). A `CBL-75` refusal is reported after all other
compile errors: when the program has any other compile error, that
error is reported first, and the `CBL-75` error appears after it is
fixed. Numerics, LINKAGE/DATA items decoded at run time,
table elements, unknown names and numeric `FUNCTION` results keep
today's behavior. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule
does not apply. Register entry: CBL-75 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## ON SIZE ERROR follows COBOL (CBL-86)

On the Cardano target, an arithmetic statement — `ADD`, `SUBTRACT`,
`COMPUTE` — carrying `ON SIZE ERROR` and/or `NOT ON SIZE ERROR`
checks its result against each receiving field's `PIC` (user decision
2026-11-13). The expression is evaluated once; then, per receiving
field, the value is first aligned on the decimal point at the field's
scale (ADDENDUM 17(1), user decision 2026-11-24/25): literals and
operand reads take their decimal scale from their own picture (an
integer literal or integer field has scale 0; `9V99` has scale 2;
`99PP` positions are implied zeros); the exact sum is truncated
toward zero at the field's scale — or, with `ROUNDED`, rounded
half away from zero — and an unsigned receiving field takes the
absolute value (COBOL `MOVE` rules). `ON SIZE ERROR` then decides on
the aligned value:

- if the aligned result fits the field's integer digits (an unsigned
  field receiving a negative aligned result does not fit), it is
  stored and the
  `NOT ON SIZE ERROR` body runs. The integer digits follow the full
  COBOL picture-editing rules: `9`, `Z` and `*` are digit positions;
  a floating insertion string (`$$$`, `---`, `+++`) counts its float
  characters minus one as digit positions (`$$$9` holds three digits);
  every simple insertion character (`,`, `B`, `0`, `/`) inside a
  floating string rides inside it — only the float characters count
  (`$$,$$9` and `$$0$$9` each hold four digits); elsewhere `B`, `0`,
  `/` and `,` are insertion characters, not digits; and the
  `.` editing character (or `V`) is the decimal point, so `ZZ9.99`
  has three integer digits. A picture is signed when it carries `S`,
  a `-`/`+` sign, or the `CR`/`DB` debit symbols (a negative result
  then fits, as in COBOL); any other numeric picture is unsigned, so
  a negative result is a size error (user decision 2026-11-13);
- if it does not fit and the statement carries `ON SIZE ERROR`, the
  field keeps its old value and the `ON SIZE ERROR` body runs
  instead;
- if it does not fit and the statement carries only `NOT ON SIZE
  ERROR`, the `NOT` body is skipped and the field stores the
  truncated value (the low-order digits that fit: `COMPUTE N = 12`
  into `PIC 9` stores `2`; a negative result into an unsigned field
  stores the low-order digits of its absolute value per the `MOVE`
  rules, so `SUBTRACT 1 FROM N` with `N = 0` into `PIC 9` stores `1`).

Decimal alignment (ADDENDUM 17(1)) applies to every arithmetic
statement, with or without the clause: a statement with no phrase
aligns identically and only skips the overflow branch — also inside a
handler body and in a program that carries the clause elsewhere.
Pure-integer statements keep today's behaviour byte-for-byte.

`DIVIDE` by zero (the `/` operator) with the clause is a size error,
so the `ON SIZE ERROR` body runs (with `NOT` only, the `NOT` body is
skipped and nothing stores); without the clause it faults as
before, and a literal `/ 0` without the clause is still refused
(`STMT002`). Truncation of excess fraction digits is not a size
error — only the integer part is checked. A checked statement whose
receiver has no derivable numeric bound is refused with a located
`[CBL-86]` error naming the receiver and its declared shape — a
`USAGE DATA` receiver, a group item, an undeclared name, or a
non-numeric picture — because the historical lowering would silently
drop the `ON SIZE ERROR` body. (The one exception is a zero divisor:
a statement with no `PIC`-bounded receiver but a zero divisor still
runs the `ON SIZE ERROR` body on divide-by-zero.) A `USAGE DATA`
receiver with no clause keeps today's behaviour. With several
receiving fields, each stores iff it fits and the `ON SIZE ERROR`
body runs iff any one of them overflows. CABOL has no
`MULTIPLY`/`DIVIDE` statements and no `GIVING`: `*` and `/` are only
the `COMPUTE` operators and `ADD`/`SUBTRACT` take a single receiver.
`ROUNDED` is implemented with COBOL semantics (user decision
2026-11-24, ADDENDUM 14): `COMPUTE`, `ADD` and `SUBTRACT` accept a
`ROUNDED` phrase on each receiving field — `COMPUTE N ROUNDED = 7 / 2`
stores `4`; `ADD 100 TO N ROUNDED`; `SUBTRACT 1 FROM N ROUNDED`. The
phrase rounds half away from zero at the receiver's last digit
position: integer receivers round to the unit (`7 / 2` into `PIC 9`
gives `4`; `0 - 7 / 2` into signed `S9` gives `-4`); `V` and
editing-point (`.`) fraction positions round at the last fraction
digit (`1 / 3` into `9V9` gives `0.3`, `2 / 3` gives `0.7`; a `9V99`
field holding raw `5` (`0.05`) as the source into `9V9` rounds to
`0.1`; a decimal literal such as `0.05` carries scale 2 and aligns
like any other operand);
numeric-edited receivers round at their editing decimal
point (`1 / 8` into `ZZ9.99` gives `0.13`; only `9`/`Z`/`*`/`P`
positions and floating runs count toward the scale, so `1 / 8` into
`9.9B9` or `9.9/9` gives `0.13`, into `9.90` gives `0.1`, into
`ZZ9.99DB` gives `0.13`); trailing-`P` receivers
round at their last (`10^tp`) position (`750` into `9PP` gives `800`).
The intermediate result is computed exactly (the full rational value,
with operand reads at their own picture scale) and rounded once at the
store, so halfway cases decide correctly. With several receiving fields
the phrase is per receiver: `COMPUTE A ROUNDED B = 7 / 2` rounds `A` to
`4` and keeps `B`'s truncation (`3`); rounding both rounds both. An
unrounded receiver in a rounded statement keeps today's truncation
exactly (the classic per-operation value). With `ON SIZE ERROR` the size
check uses the `ROUNDED` value (`19 / 2` into `PIC 9` rounds to `10`,
which overflows: the `ON` body runs and the field keeps its old value);
with only `NOT ON SIZE ERROR` the field stores the rounded value
truncated to the receiver width (the low-order digits that fit,
fraction-aware) and the `NOT` body is skipped. Statements without
`ROUNDED` align the exact result the same way and truncate toward
zero at the receiver's scale instead of rounding: `ADD 1 TO M` with
`M PIC 9V9` stores `1.0` (raw `10`), and `COMPUTE M = 1 / 3` stores
`0.3` (raw `3`). `ROUNDED` is a reserved word and never
a receiver field name: declaring a field named `ROUNDED`, or writing it
where a receiver belongs (`COMPUTE ROUNDED = ...`,
`ADD 1 TO ROUNDED`, a doubled `N ROUNDED ROUNDED`), is a located
`[CBL-86]` error. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the phrase
is refused with a located `TARGET019` diagnostic (`ROUNDED` is not
supported under `MIDNIGHT-ZKIR-V1`; the Midnight lowering would
otherwise keep the historical truncation), mirroring the `ON SIZE
ERROR` `MIDNIGHT-ARITH-001` refusal.
The checked lowering, the sign/width rules, and the `ZZZ`/`***`
integer-zero initialisation change codegen only where the review
found defects: all 810 tracked CABOL sources compile to
byte-identical UPLC at default and `-O1` against the parent commit
except the units the lane report lists as moved (each value-checked
against its COBOL oracle or corpus original), and the changed
behaviour is proven by the probe matrix and the regression suite
instead.
Statements without the clause keep today's lowering (no
truncation).

Nesting boundary: a checked take followed by further statements
inside a `PERFORM n TIMES` loop that is itself inside one other
inline loop (`TEST AFTER`, `UNTIL`, or `VARYING`) lowers to the
COBOL value — the take's split is resolved inside the `TIMES` body
and the joined values thread outward. A take nested three or more
loops deep is refused with a located `[CBL-86]` diagnostic
(three-deep propagation of overflow/fit states is not yet
implemented) whenever its split would have to cross two loop exits:
a take with a statement after it under two `TEST AFTER` loops, a
take under a `PERFORM 1 TIMES` over two `TEST AFTER` loops
(take-only and take-plus-trailing shapes alike — these compiled to
a silent wrong value before, losing every effect), and the
remaining triple-nest shapes the sweeps reach — a take in a `TEST
AFTER` loop whose split must leave two loop exits, including `TEST
BEFORE` and `VARYING` outers. A take sitting directly in a `TIMES`
body inside one other loop lowers (its loop drops the split record
and threads the joined values); three deep it lowers except under
two enclosing `TEST AFTER` loops whose bodies are each a single
nested loop (`TEST AFTER` over `TEST AFTER` over `TIMES`, and the
`TEST AFTER` over counted-`TEST AFTER` over `TIMES` twin), which
refuses located on every route — the base compiler computes a wrong
value there, losing every effect.

Boundaries carried over from the base compiler: a checked statement
that reads or writes a scalar currently holding a `USAGE DATA` value
faults at run time inside an inline loop exactly as the same read
faults in straight-line code (`Type mismatch`); a receiver preserved
on overflow keeps its `Data` representation and is readable only
where a `Data`-holding scalar was readable before (so arithmetic on
a preserved `Data` receiver faults; e.g. a multi-receiver `COMPUTE`
whose first receiver overflows keeps its `Data` value and a later
use of that receiver in arithmetic faults — the overflow itself is
still detected and the `ON` body runs). Arithmetic stores
(`ADD`, `SUBTRACT`, `COMPUTE`, with or without a `SIZE ERROR`
clause) into `P`-scaled pictures store scaled values: only the
leading digit positions receive digits and the stored value is a
multiple of 10^tp, so `COMPUTE N = 7` into `PIC 9PP` stores `0`
with or without a handler; `949` into `PIC 9PP` fits (stores `900`,
runs `NOT ON SIZE ERROR`) while `1000` overflows (a size error is
high-order loss only: `|v| >= 10^digits`, where the digit count
already includes the `P` positions); leading-`P` (below-1) pictures
truncate every non-zero integer to `0`. Scalar `MOVE` stores align
on the decimal point like arithmetic stores (`MOVE 1.5 TO 9V9`
holds raw `15`; `MOVE 1.59` truncates right to raw `15`; `MOVE 949`
into `PIC 9PP` stores `900`); checked
arithmetic into an array element scales exactly like the scalar
case (checked `ADD 949` into `PIC 9PP` stores `900`), while `MOVE`
into an array element aligns to the element picture exactly like
the scalar and checked cases (`MOVE 949` into `PIC 9PP` stores
`900`; lane 86 r33 closes the `MOVE` gap tracked in `lode/GAPS.md`).
`DATA`, alphanumeric and group destinations keep the historical
store. `COMP-5` fields are bounded by their `PIC` digits (no
binary storage). A with-clause division nested inside inline loops lowers
in every swept shape, including `Data`-holding receivers and live
zero divisors (the `ON` body runs and receivers keep their values,
as at depth 0/1); a take whose live arms genuinely disagree on one
accumulator's representation keeps a located `[CBL-86]` backstop
refusal instead of faulting at run time (no sweep shape reaches
it).

Grammar note: in `ON SIZE ERROR ADD 1 TO T NOT ON SIZE ERROR ...`
the `NOT` clause binds to the inner `ADD` (COBOL's dangling rule),
so the enclosing `COMPUTE` has no `NOT` clause and the spelling is
a located `CABOL-SYNTAX-ERROR` — identically on the base compiler —
not a lane issue.

```cobol
           ADD 100 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-ADD.
```

with `01 WS-N PIC 9(3) VALUE 950.` leaves `WS-N` at `950` and sets
`WS-F` to `7`; with `WS-N` at `0` it stores `100` and sets `WS-F` to
`1`. The rule holds on the pasted and the shared-`PERFORM` path, and
through recursive `PERFORM` call/return edges, at
the default and the zero call budget, and inside every inline loop
form — including a `SEARCH` in an `ON SIZE ERROR` handler inside a
loop, whose stepped index threads out of the loop like the `NOT`
body's. A recursive `PERFORM` call is a call edge, not a new inline-loop
level: the loop-depth count above does not include call edges, and
handler writes thread through recursive calls. Review r22 B4/B5
(shared-paragraph state) closed this round on the probed shapes:
performed-paragraph writes thread through loop-exit joins to the
COBOL value, and a shared body with no threadable completion point
is refused with a located `[CBL-86] unsupported shape` diagnostic
naming the paragraph. The remaining boundary is a shared paragraph
(over the sharing budget) holding a loop inside an `IF`/`EVALUATE`
arm, which can still lower to `(con unit ())`; the
triple-nest `[CBL-86]` refusals above are the other boundary.
`Midnight` targets are unaffected by the checked-statement lowering;
`ROUNDED` under `MIDNIGHT-ZKIR-V1` is refused (`TARGET019`).
Register entry: CBL-86 in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.

## Recursive PERFORM uses call/return with shared WORKING-STORAGE

`PERFORM P` runs the paragraph(s) and returns to the statement after
the `PERFORM`, at any depth — including direct self-recursion
(`P` performs `P`) and mutual recursion (`P` performs `R`, `R`
performs `P` under an `IF`). A `PERFORM P THRU S` range that reaches
a recursive paragraph runs the range with the same call/return
edges; recursion inside `PERFORM n TIMES` / `UNTIL` / `VARYING`
drivers, inside `ON SIZE ERROR` handlers, and inside `SEARCH ...
WHEN` arms all lower to the COBOL value. `WORKING-STORAGE` is
shared across entries (there are no per-call locals, as in COBOL),
so counters and accumulators updated at one depth stay updated on
unwind. Falling off the end of a performed paragraph returns to its
caller instead of entering the next paragraph, so a paragraph
textually after a performed one never runs by fall-through.
Recursion depth is bounded only by the on-chain execution budget: a
live cycle with no base case compiles and fails at evaluation (the
budget runs out), never at compile time. Compile time stays bounded
for every cycle shape. A `GOBACK` inside a live cycle cannot abandon
the `PERFORM` stack, so it is a located compile refusal naming the
cycle (paragraph names and `PERFORM` spans), never an unlocated
diagnostic. Pure-integer straight-line statements without division
lower byte-identically to before; loop lowerings (`VARYING` hoist
with per-iteration `BY` re-read, `TEST AFTER` body-test-step order),
`MOVE`-into-array alignment,
88/`SET` scaling, and the exact intermediate for division change
UPLC bytes where they apply (values per the COBOL oracles; every
moved unit is listed in the lane report with its value check).

## Subcommands

### Native Midnight source frontends

CABOL, AdaBasic, PasCard, Karda and CardaLog use the same installed `check`,
`compile` and `check BUNDLE --prove` route while keeping their own source
syntax. All five binaries also expose the uniform direct route
`<lang> midnight [FLAGS] FILE` (flags before or after `FILE`), alongside the
historical `<lang> midnight check|compile ...` forms and each binary's
existing `check|compile` Midnight auto-detection. In direct form, a directory
`FILE` is a bundle (offline check, `--abi`, or `--prove SCENARIOS.json`
through the local proof runner) and a source `FILE` is admitted and lowered
through the shared product service. `--format compact|zkir|abi|json` emits
that artifact (to stdout, or into `--out DIR`); `--format bundle|all`,
`compile`, and `--prove` on a source compile a full bundle first and need a
`--profile` plus the pinned ZKIR tool (absent tools fail closed as
`ENVIRONMENT`, never as success). `--verify` is an admission/package check
with no proof claim (`proofVerified` stays `not-requested`). The opt-in qualification covers C1–C8 in all five frontends. C1–C5
and C7–C8 are exact map shapes and require `CABOL_MIDNIGHT_MAP_READS=1`;
C6 is a bounded vector form. This is not general map, array or relation
support.

| Case | Qualified shape |
| --- | --- |
| C1 | One initially empty public `Map<Bytes32, Uint64>` cell; keyed read, standalone disclosed insert returning `Unit`, disclosed insert followed by same-key read, or all three shapes combined in one multi-entry contract |
| C2 | Full-width `Uint64` map credit/debit |
| C3 | `Bytes32` private witness, persistent-hash ownership guard and map debit |
| C4 | Atomic transfer between two keys in one map |
| C5 | Atomic same-key transfer between two maps |
| C6 | Fixed two-element `Vector<Uint64>` input, literal indexes 1/2 in CABOL/AdaBasic/PasCard or 0/1 in Karda/CardaLog, and direct element or same-cell scalar `Uint64` read-after-write return |
| C7 | Privately guarded transfer between keys in one map |
| C8 | Privately guarded transfer between two maps |

C6 admits no vector ledger, witness or result, dynamic index, computed return,
post-write guard or capture, or Boolean return. Across the map cases,
unsupported shapes and unsafe ordering refuse before provider work.

#### 13-language Midnight LSP & VS Code support

CardaQL, uplC, SPADA, Forthano, LamAda, LinAda, AdaTalk and Obj-uplC also expose
`<lang> midnight check|compile` plus source-target auto-detection on their
ordinary `check|compile` routes, admitting the Boolean Checked subset through
dedicated `cabol.<lang>.midnight` libraries (the browser-pure
`cabol.{cardaql,uplc_c,spada,forthano,lamada,linada,adatalk,obj_uplc}` libraries are
unchanged and stay `unix`-free). Idiomatic selectors:
CardaQL `-- TARGET MIDNIGHT-ZKIR-V1` / `TARGET MIDNIGHT_ZKIR_V1;`,
uplC `#pragma target midnight-zkir-v1`, SPADA `pragma Target (Midnight_ZKIR_V1);`,
Forthano `TARGET MIDNIGHT-ZKIR-V1`, LamAda `(target midnight-zkir-v1)`,
LinAda `target midnight_zkir_v1;`, AdaTalk `target: #MidnightZkirV1.` inside
its `Validator subclass:` declaration, Obj-uplC `@target(midnight-zkir-v1)` with
`@ledger`/`@argument` declarations and a `- (void)name { ... }` circuit method
writing via `[self write:cell value:expr]` (file extension `.m`; the VS Code
contribution disambiguates `.m` from stock Objective-C/MATLAB by first line). Examples:
`examples/cardaql/midnight_counter.upql`, `examples/uplc_c/midnight_counter.upc`,
`examples/spada/midnight_counter.ada`, `examples/forthano/midnight_counter.4th`,
`examples/lamada/midnight_counter.lama`, `examples/linada/midnight_counter.lina`,
`examples/adatalk/midnight_counter.atalk`, `examples/obj_uplc/midnight_counter.m`.
The eight newest frontends implement
the Boolean Checked route only (Privacy/Map/Bounded-vector routes remain on
the five original frontends); claimed-but-invalid sources fail with located
diagnostics and never fall back to UPLC admission. Verified offline through
`Cabol_midnight.Product_service` (check, Compact/ZKIR renders, LSP preview);
full bundle compile/proving still needs the pinned runtime environment
(`compactc`/`zkir` profile), absent tools fail closed as `ENVIRONMENT`.

`cabol-lsp` serves live Midnight support in all thirteen languages, not only
CABOL. `cabol.compileToMidnight` dispatches by language: CABOL keeps its
`COMPILER-TARGET. MIDNIGHT-ZKIR-V1` route, and PasCard, AdaBasic, CardaLog
and Karda sources claiming a Midnight target are admitted through their
own family's checker (bounded-vector, MapPrivacy composition, Map,
Privacy, then Checked/Boolean, in the same order as `<lang> midnight`)
and the shared `Cabol_midnight.Product_service`, returning the identical
preview JSON schema (`backendMode`, `backendModePolicy`, `compact`,
`midnightIr`, `midnightAbi`, `midnightPreviewSummary` with
`backendReadiness`/proof-adapter status, `proofPlan`, `directZkir*`,
`diagnostics`, `diagnosticsJson`, `errors`). A sibling source claiming
no Midnight target, or failing its checker, returns structured
diagnostics with accurate spans in the same error envelope
(`stage`/`message`/`file`/`line`/`column`/`code`) instead of crashing.
Live `publishDiagnostics` likewise routes claimed Midnight sources
through their Midnight checkers (valid Midnight is diagnostic-free),
and the `"$(zap) Show generated Midnight"` code lens appears for
Midnight sources in every language alongside the UPLC lens.

In VS Code, `cabol.showGeneratedMidnight` and
`cabol.showGeneratedMidnightArtifact` are enabled for all thirteen language
ids (editor title and command palette,
matching `cabol.showGeneratedUplc`); the Midnight side-view applies the
shared `SOURCE_LANGUAGE_IDS` pattern for active-editor checks,
refresh-on-save, close cleanup, reverse-hover codeblock language, and
the opt-in `cabol.midnightView.sourceToMidnightSync`.

#### Exec-IR reference-copy elimination (measured)

`Exec_ir_emit` drops plain `eval reference` copy steps (source wire not
in ledger role; ledger `query-read` steps and map-cell binds are kept),
rewriting later uses to the source wire and removing the dead wire
entries. Measured before/after on the 34-cell matrix (7 cases × 5
languages, minus the absent CABOL `map_balance` fixture; map cases with
`CABOL_MIDNIGHT_MAP_READS=1`) through the real `<lang> midnight --format
zkir|compact` pipeline: exec-IR wires 1386 → 1149 (−237), exec steps
983 → 746 (−237), exec-IR bytes 641807 → 563307 (−78500, −12.2%);
Compact output is unchanged (32652 bytes). Per case (all languages
summed): `boolean_transition` wires 48→37, `privacy_bulletin_board`
216→181, `map_balance` 60→48, `map_transfer` 287→237, `map_accounting`
245→210, `map_private_transfer` 362→292,
`bounded_vector_working_return` 168→144. The official direct-ZKIR
candidate bytes are unaffected (they are emitted from the unchanged
Midnight IR, not the exec graph).

The
[capability boundaries and current qualification status](lode/MIDNIGHT_NEXT.md)
are the maintained reference; [the canonical installed coverage index](lode/critical-review/midnight-native-product-2026-10-16/installed-public-coverage.json)
links the immutable reports. Existing family fixtures are the source examples:
[C1](test/golden/midnight/map_read_js/map_read_js.cabol),
[C2](test/midnight_family/fixtures/map_accounting.cabol),
[C3](test/midnight_family/fixtures/map_private_accounting.cabol),
[C4](test/midnight_family/fixtures/map_transfer.cabol),
[C5](test/midnight_family/fixtures/map_cross_cell_transfer.cabol), and
[C6](test/midnight_family/vector_boundary/bounded_vector_working_return.cabol).
The C6–C8 canonical files are linked for every frontend here:

| Frontend | C6 bounded vector | C7 private transfer | C8 private cross-cell transfer |
| --- | --- | --- | --- |
| CABOL | [bounded_vector_working_return.cabol](test/midnight_family/vector_boundary/bounded_vector_working_return.cabol) | [map_private_transfer.cabol](test/midnight_family/fixtures/map_private_transfer.cabol) | [map_private_cross_cell_transfer.cabol](test/midnight_family/fixtures/map_private_cross_cell_transfer.cabol) |
| AdaBasic | [bounded_vector_working_return.abas](test/midnight_family/vector_boundary/bounded_vector_working_return.abas) | [map_private_transfer.abas](test/midnight_family/fixtures/map_private_transfer.abas) | [map_private_cross_cell_transfer.abas](test/midnight_family/fixtures/map_private_cross_cell_transfer.abas) |
| PasCard | [bounded_vector_working_return.pas](test/midnight_family/vector_boundary/bounded_vector_working_return.pas) | [map_private_transfer.pas](test/midnight_family/fixtures/map_private_transfer.pas) | [map_private_cross_cell_transfer.pas](test/midnight_family/fixtures/map_private_cross_cell_transfer.pas) |
| Karda | [bounded_vector_working_return.karda](test/midnight_family/vector_boundary/bounded_vector_working_return.karda) | [map_private_transfer.karda](test/midnight_family/fixtures/map_private_transfer.karda) | [map_private_cross_cell_transfer.karda](test/midnight_family/fixtures/map_private_cross_cell_transfer.karda) |
| CardaLog | [bounded_vector_working_return.clog](test/midnight_family/vector_boundary/bounded_vector_working_return.clog) | [map_private_transfer.clog](test/midnight_family/fixtures/map_private_transfer.clog) | [map_private_cross_cell_transfer.clog](test/midnight_family/fixtures/map_private_cross_cell_transfer.clog) |

For an installed proof, select the matching immutable frontend executable and
source file, then use that same executable for all three steps. For example,
with installed CABOL and C7 (change the CLI and suffix for another language):

```bash
export CABOL_MIDNIGHT_MAP_READS=1
CLI=/nix/store/zsqzmn8n410hv6x1b2x7if1vq236qi33-ocaml5.3.0-cabol-0.1.0-midnight-product/bin/cabol
SOURCE=test/midnight_family/fixtures/map_private_transfer.cabol
PROFILE=/absolute/local-proof-profile.json
PRIVATE=/absolute/private/fresh-c7-run
mkdir -m 700 -p "$PRIVATE"
"$CLI" check "$SOURCE" --json
"$CLI" compile "$SOURCE" -o "$PRIVATE/bundle" --profile "$PROFILE" --timeout 180 --json
"$CLI" check "$PRIVATE/bundle" --prove "$PRIVATE/scenarios.json" \
  --profile "$PROFILE" --state-dir "$PRIVATE/state" --timeout 180 --json \
  --witness-config "$PRIVATE/witness.json"
```

`scenarios.json` and `witness.json` must use the versioned formats produced by
`scripts/test/midnight_product_installed.py`; the private C7/C8 scenario holds
the 32-byte `secret` as hex, and the witness config maps the ABI callback to
that state field. Keep both files, proof state, and encrypted evidence inside
the fresh private directory outside Git. The profile is public configuration
with the pinned verifier and an evidence password-file path; this proof route
needs an owned local proof service but no wallet seed or chain/indexer. Encode
`Uint64` values as decimal strings in typed JSON, never JavaScript numbers.
The command sequence checks the source, emits an unproved bundle, then asks
the same frontend to prove that bundle; inspect the encrypted evidence to
verify exact ledger values. See the qualification driver below for focused
selectors and the fuller C7/C8 adversarial replay.

Run the real native family check with configured ZKIR/runtime tools, a running
proof server, and a profile that names an encrypted-storage password file:

```bash
MIDNIGHT_FAMILY_PROFILE=/absolute/profile.json \
MIDNIGHT_RUNTIME_ROOT=/absolute/installed/runtime \
  nix develop -c make test-midnight-family-native
```

The target writes public validation results to
`build/midnight-family-native/results.json` and leaves private proof evidence in
the configured runtime state directory.

The approved privacy forms use a separate checked boundary for exact bytes,
fresh `GET-LOCAL-WITNESS` callbacks, persistent hashing, rejecting authorization
guards and ordered disclosed writes. The complete references are
[AdaBasic](test/midnight_family/fixtures/privacy_bulletin_board.abas),
[PasCard](test/midnight_family/fixtures/privacy_bulletin_board.pas),
[Karda](test/midnight_family/fixtures/privacy_bulletin_board.karda) and
[CardaLog](test/midnight_family/fixtures/privacy_bulletin_board.clog).
They use the same public `check` and `compile` commands. A claimed privacy
source receives its own located diagnostics and cannot fall back to Boolean
admission. Only the narrow direct scalar `Uint64` read-after-write return
listed for C6 is admitted; post-write guards, captures, computed returns and
Boolean returns remain outside the qualified forms.

Run the real privacy batch with a fresh private directory outside Git:

```bash
MIDNIGHT_FAMILY_PROFILE=/absolute/local-profile.json \
MIDNIGHT_RUNTIME_ROOT=/absolute/installed/runtime/share/cabol/midnight \
MIDNIGHT_FAMILY_PRIVATE_DIR=/absolute/private/fresh-run \
  nix develop -c make test-midnight-privacy-family-native
```

The driver checks all three public cells, contract refusals and witness
freshness, then requests two locally verified proofs per language. It keeps
scenarios, witnesses and encrypted evidence outside Git, and writes an
allowlisted public report to `build/midnight-privacy-family-native/results.json`.
The profile needs an evidence password file and a running local proof server.
Use `--language` with `scripts/test/midnight_privacy_family_native.py` for a
single reference. See [current execution results](lode/MIDNIGHT_NEXT.md#executed-results-and-remaining-work-2026-10-14)
for qualification status; a passing local batch does not submit a transaction.

### Concurrent Midnight implementation workflow

The current lane ownership, dependencies and qualification limits are in
[MIDNIGHT_NEXT](lode/MIDNIGHT_NEXT.md). Seed the reviewed thirteen-lane workflow
from the intended integration candidate, then create and run its isolated
branches/worktrees:

```bash
python3 scripts/midnight/workflow_lanes.py --base HEAD --stamp 20261014
python3 scripts/midnight/workflow.py prepare --control-dir build/midnight-workflow-20261014
python3 scripts/midnight/workflow.py run --control-dir build/midnight-workflow-20261014 --workers 13
python3 scripts/midnight/workflow.py status --control-dir build/midnight-workflow-20261014
```

Choose a fresh stamp/control directory for a new workflow. Seeding refuses to
overwrite an existing configuration. `--model` selects the actual configured
Muse provider model; the current author preflight used
`muse-spark-1.3-contributor`. Luna and Astra native-agent roles are recorded
separately. The driver retains bounded per-run JSONL/stderr/status under ignored
`build/`, reports failure/incomplete terminal events, and never merges or removes
worktrees. Select a subset with repeated `--lane <id>` arguments. Root reviews
and integrates commits serially; private proof captures are never committed.

All heavyweight commands from every task checkout use the same absolute
controller directory and lock:

```bash
python3 /absolute/integration/scripts/midnight/workflow.py heavy \
  --control-dir /absolute/integration/build/midnight-workflow-20261014 \
  --seconds 1200 --wait-seconds 1200 -- \
  nix develop -c make test-midnight-map-transcripts
```

Keep Dune/Cargo at one build job and OUnit sequential. The helper bounds both
lock waiting and execution; it forwards live output and stops only its own
child process group on timeout. These transcript checks cover encoding/replay;
source admission is limited to the opt-in C1–C5 and C7–C8 shapes above, plus
bounded C6.
An audit artifact is not itself an installable product bundle.

#### Installed native map and vector qualification

`make test-midnight-product-installed-sources` checks all 35 C2–C8 source forms
through the immutable installed CLIs without a profile, proof service, wallet or
key generation. Set `MIDNIGHT_COMPILER_OUTPUT`, `MIDNIGHT_RUNTIME_ROOT` to its
`share/cabol/midnight` directory, and `MIDNIGHT_INSTALLED_PRIVATE_DIR` to a fresh
directory outside Git for command logs. Its separate source-check report marks
proof and chain outcomes `not-requested`. The driver accepts repeated `--case`
and `--language` selectors with `--source-checks-only` for focused checks.

`make test-midnight-product-installed-proofs` runs C2 accounting, C3 private
debit, C4/C5 transfers, C6 bounded vectors and C7/C8 guarded transfers through
all five immutable installed CLIs. Set `MIDNIGHT_COMPILER_OUTPUT` to the Nix
compiler output, `MIDNIGHT_RUNTIME_ROOT` to its embedded
`share/cabol/midnight` runtime, `MIDNIGHT_INSTALLED_PROFILE` to a local proof
profile with the pinned official native verifier and an evidence password
file, and `MIDNIGHT_INSTALLED_PRIVATE_DIR` to a fresh directory outside Git.
This route needs an owned proof service, no wallet seed or chain/indexer. It
checks exact full-width results from encrypted evidence, including ledger
read circuits after writes. The helper never constructs or proves
transactions. Use repeated `--case` and `--language` selectors for focused
replay.

`make test-midnight-product-guarded-proofs` adds the C7/C8 adversarial native
replay across those installed CLIs. Use the same compiler/runtime/profile
variables, `MIDNIGHT_NATIVE_VERIFIER`, and a different fresh
`MIDNIGHT_INSTALLED_PRIVATE_DIR`. It checks authorization, missing/equal keys,
arithmetic limits, unchanged rejected state, swapped proofs and stale-state
application. The canonical source links, per-language C7/C8 matrix, and
manual same-frontend command sequence are in [Native Midnight source frontends](#native-midnight-source-frontends).

`test-midnight-map-drivers` runs offline validation/process-cleanup controls.
For checked map credit/debit, use `test-midnight-composition-native` with
`MIDNIGHT_COMPOSITION_PROFILE`, `MIDNIGHT_RUNTIME_ROOT`, `MIDNIGHT_NATIVE_VERIFIER`, a fresh
`MIDNIGHT_COMPOSITION_PRIVATE_DIR` outside Git, and optionally
`MIDNIGHT_COMPOSITION_BUILD_INFO` pointing to the native server build receipt.
`MIDNIGHT_COMPOSITION_CASES` selects the source/entry mapping;
`MIDNIGHT_COMPOSITION_REPORT` selects the public result file. The C2 driver
requires twelve accepted local SDK proofs, including full-width credit/debit
amounts and zero/max boundaries, an alternative valid amount proof, twelve
pre-proof semantic refusals with unchanged state, and stale-proof refusal.
It uses the same exact opt-in flag and a separate C2 capability. The native
verifier is built with `make build-midnight-native-verifier`; its executable
path is printed at completion. Each accepted transaction is cryptographically
verified by the official native ledger before local SDK application. The
pinned ledger WASM disables contract proof verification at build time, so its
strictness flags alone cannot establish that result. Frozen Rust audit proofs
use separate explicit verifier calls and retain their original scope. A
successful compile alone does not establish proof outcomes.

For the atomic two-key transfer scenario, use `test-midnight-transfer-native`
with `MIDNIGHT_TRANSFER_PROFILE`, `MIDNIGHT_RUNTIME_ROOT`,
`MIDNIGHT_NATIVE_VERIFIER` and a fresh `MIDNIGHT_TRANSFER_PRIVATE_DIR` outside
Git. It compiles `map_transfer.cabol` through the public CLI and production
descriptor, then runs the SDK state cycle, full-width transfer and refusal
controls with the pinned native verifier. Its single JSON result goes to stdout;
raw transaction, ledger and tool logs remain in the private directory.
Set `MIDNIGHT_TRANSFER_CASE=c5` to run the same-key transfer between the
`BALANCES` and `RESERVES` ledger cells instead.

`test-midnight-composition-family-native` replays privacy plus map debit (C3),
same-map two-key transfer (C4) and two-map same-key transfer (C5) across all five
frontends. It uses `MIDNIGHT_COMPOSITION_PROFILE`, `MIDNIGHT_RUNTIME_ROOT`,
`MIDNIGHT_NATIVE_VERIFIER` and a fresh `MIDNIGHT_COMPOSITION_PRIVATE_DIR` outside
Git. It serializes proof requests, prints per-source progress and preserves exact
driver output and a partial `results.json` in that directory. For a
focused rerun, invoke `scripts/test/midnight_composition_family_native.py` with
the corresponding path flags and repeatable `--case c3|c4|c5` and
`--language cabol|adabasic|pascard|karda|cardalog` selectors. Each rerun needs a
fresh private directory. Source/entry mappings live beside the existing C2
mappings in `test/midnight_family/composition_driver/`.

`test-midnight-vector-native` uses `MIDNIGHT_VECTOR_PROFILE`,
`MIDNIGHT_RUNTIME_ROOT`, `MIDNIGHT_NATIVE_VERIFIER` and a fresh
`MIDNIGHT_VECTOR_PRIVATE_DIR` outside Git. It checks fixed two-element Uint64
public inputs, both static indexes, scalar state writes and subsequent proved
reads. Typed JSON represents a pair as
`{"kind":"vector","items":[{"kind":"uint","decimal":"7"},{"kind":"uint","decimal":"99"}]}`.
The ABI must explicitly declare length two. Vector ledger cells, witness
callbacks, results and dynamic indexing remain outside this slice.

`test-midnight-family-installed` checks installed CLI identities and read-only
Boolean routes; it requires `MIDNIGHT_COMPILER_OUTPUT` and
`MIDNIGHT_RUNTIME_ROOT` pointing to package output roots. Native map proofs are
qualified separately by the map-family driver.
The CABOL identity probe uses `--help`; the family CLIs use `version`.
The report records the probe kind and actual installed bytes separately.

A live map cycle uses `scripts/test/midnight_map_chain_cycle.py --live` with an
installed compiler, already compiled bundle, explicit profile/network/private
state, and source-name mapping. It drives ordinary `deploy`, `contract --read`,
entry calls and `transaction status|resume`, requiring confirmed receipts and
unchanged-state refusals. Use `--help` for required paths and deadlines.
The bounded reference cycle uses `171205`, tests empty/nonempty absent reads,
and rejects wrong-width keys and Uint64 overflow before submission. Runtime
proofs and local-devnet chain receipts are recorded separately in
`lode/MIDNIGHT_NEXT.md`.

`scripts/test/midnight_devnet_wallet_ready.mjs` checks the local genesis wallet
using the installed runtime package root, an explicit devnet profile and a
fresh private directory outside Git. It requires positive NIGHT and spendable
DUST after all three SDK sync streams complete. `--register` explicitly allows
registration when needed; no funding transfer is performed. The source header
documents required paths and bounded sync/dust waits. Password
files used by the private-state SDK must meet its password policy; use fresh
private state when changing an ephemeral password.

Preprod's old Midnight-hosted endpoints retired on October 9, 2026. The public
replacement is Blockfrost; a Midnight Preprod project token is required.
Keep it in a mode-600 file and reference it through each endpoint's existing
`credentials` configuration, for example:

```json
"credentials": {
  "rpc": {"tokenFile": "/absolute/private/preprod-token", "queryParameter": "project_id"},
  "indexer": {"tokenFile": "/absolute/private/preprod-token", "queryParameter": "project_id"},
  "indexerWS": {"tokenFile": "/absolute/private/preprod-token", "queryParameter": "project_id"}
}
```

Use `https://rpc.midnight-preprod.blockfrost.io`,
`https://midnight-preprod.blockfrost.io/api/v0` and
`wss://midnight-preprod.blockfrost.io/api/v0/ws` as the endpoint bases. Do not
embed token values in saved URLs or reports. A local devnet indexer queries
only its local chain. Running a separate Preprod node/indexer is also supported;
see [Midnight's network guide](https://docs.midnight.network/guides/networks-and-environments).
NightForge documents a public REST explorer API. The October 14 live Preprod
probe returned May 26 data and the retired hosted RPC URL; no compatible
NightForge RPC/GraphQL provider was established. Explorer REST endpoints
cannot be placed directly in the SDK's GraphQL indexer configuration. The
current connection findings and execution limits are in `lode/MIDNIGHT_NEXT.md`.

#### Self-hosted Preprod stack

The private self-hosted stack runs the Midnight Preprod follower and its three
indexer services alongside Cardano node 11.1.3, db-sync 13.7.2.1, PostgreSQL
17, and NATS 2.12.3. It uses Midnight node 1.0.400 and indexer 4.3.800-rc.1
(the security release candidate on the v8 line). Cardano db-sync runs as
`linux/amd64`; on Apple Silicon it uses Docker's amd64 emulation. No wallet is
mounted, and the stack does not require Blockfrost or an SPO/block-producing
component.

The default private data directory is
`$HOME/.local/share/cabol-midnight-preprod`; set `MIDNIGHT_PREPROD_BASE` to use
another location outside Git. Prepare the stack, then start it:

```sh
make midnight-preprod-prepare
MIDNIGHT_PREPROD_WS_NODE=/absolute/path/to/node make midnight-preprod-up
```

Preparation may pull the pinned Midnight node image if its bundled Preprod
chain specification is not cached. Startup reuses available pinned images by
default; set `MIDNIGHT_PREPROD_PULL=1` on the `up` command to pull them. Set
`MIDNIGHT_PREPROD_WS_NODE` to a Node.js 22+ binary to include the bounded
GraphQL WebSocket acknowledgement check. The private API endpoints bind only
to loopback: Midnight RPC at `http://127.0.0.1:29444` or
`ws://127.0.0.1:29444`, GraphQL at
`http://127.0.0.1:28088/api/v4/graphql`, and WebSocket at
`ws://127.0.0.1:28088/api/v4/graphql/ws`. PostgreSQL has no host-published
port. The follower exposes Safe RPC methods with unrestricted CORS so Docker's
forwarded host works; loopback binding does not restrict browser origins.

The stack restarts unless explicitly stopped. Cardano, PostgreSQL, db-sync,
Midnight archive state, and NATS data persist under the private base directory;
`make midnight-preprod-stop` stops the owned services and keeps those files.
Reserve 16 GiB for Docker Desktop. Service memory limits total about 14.5 GiB.
`make midnight-preprod-status` checks the current Cardano tip, Midnight
node/indexer best-block parity, container state, and (when `--ws-node` is
provided) WebSocket acknowledgement. Starting the services alone does not
establish current-chain readiness, wallet balances, or installed-SDK runtime
acceptance; wallet and SDK acceptance remain separate checks.

### Midnight product commands

These commands use a source with `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.`.
The direct backend is the default. The historical captured installed product passed 12
offline checks, 6 mandatory SDK tests, 18 replay checks with real local proofs,
and 42 live devnet checks. The devnet run recorded five confirmed transactions
and nine public reads across the board and scalar contracts. These reports bind
their captured source, package, tool, and executable identities; they do not
qualify a later combined-source build. See the
[installed CLI walkthrough](lode/critical-review/midnight-g5-preprod-direct-2026-10-02/WALKTHROUGH.html)
for the full contract, setup, privacy limits, and linked raw results.

Current qualification (2026-10-04) binds source
`0658ea07d09765223710ef8566ba1141732f1408` and installed compiler
`1bgvirg8x4k4hzcndj6j7rb54k9lq8bk`. It passed 11 installed runtime checks,
12 offline steps, six SDK composition checks and 18 replay steps with three
verified local proofs. The fresh local devnet cycle passed 42 steps with five
confirmed transactions, nine public reads and three later status/resume checks.
See the exact [offline/proof qualification](lode/critical-review/midnight-product-implementation-2026-10-03/H-final-installed-offline-replay-first-qualification.json)
and [devnet qualification](lode/critical-review/midnight-product-implementation-2026-10-03/H-final-devnet-first-qualification.json).
These results qualify local devnet. They do not qualify preprod or mainnet.

Fresh preprod wallet synchronization ran out of memory; full synchronization
and funding remain unverified. The
[historical preprod report](lode/critical-review/midnight-g5-preprod-direct-2026-10-02/REPORT.html)
records an earlier toolchain, not this installed-product acceptance. There is
no mainnet compatibility claim.

Build the product with `make build-midnight-product`; its output is
`build/midnight-product-cabol/bin/cabol`. Put that directory on `PATH`.
The equivalent Nix entry points are `nix build .#cabol` and
`nix run .#cabol -- --help`. `.#cabol` (also `.#compilers`, the default)
ships all five locked forward compilers built with `--profile release`
(`bin/cabol`, `bin/pascard`, `bin/karda`, `bin/cardalog`,
`bin/adabasic`); `.#pascard`, `.#karda`, `.#cardalog`, and `.#adabasic`
are single-binary views over the same package, with matching
`nix run .#<compiler>` apps. The wrapper supplies the runtime and pinned tools;
network services, a matching local proof server, and a funded, synced wallet
with spendable DUST are prerequisites.

With a prepared `board-profile.json` and the `board-witnesses.json` mapping
below, use this flow from the repository root in Bash:

```bash
export BOARD_BUNDLE="$PWD/build/bulletin-board"
export CABOL_MIDNIGHT_STATE_DIR="$HOME/.local/state/cabol/board-devnet"
cabol check examples/midnight/privacy_bulletin_board.cabol
cabol compile examples/midnight/privacy_bulletin_board.cabol \
  -o "$BOARD_BUNDLE" --profile board-profile.json
cabol check "$BOARD_BUNDLE"
BOARD_ADDRESS=$(cabol deploy "$BOARD_BUNDLE" --profile board-profile.json \
  --witness-config board-witnesses.json --timeout 1800) || exit $?
printf '%s\n' "$BOARD_ADDRESS"
cabol contract "$BOARD_ADDRESS" --describe --package "$BOARD_BUNDLE" --profile board-profile.json
cabol contract "$BOARD_ADDRESS" POST-MESSAGE "HELLO FROM CABOL" \
  --profile board-profile.json --witness-config board-witnesses.json --timeout 1800
cabol contract "$BOARD_ADDRESS" --read --profile board-profile.json
cabol contract "$BOARD_ADDRESS" CLEAR-MESSAGE \
  --profile board-profile.json --witness-config board-witnesses.json --timeout 1800
cabol contract "$BOARD_ADDRESS" --read --profile board-profile.json
```

Keep the same profile, wallet identity, encrypted state directory, password,
and bundle across CLI processes. POST produces occupied status and a public
message; CLEAR restores the initial ledger values. Check each write's result
before proceeding. `--read` returns lossless typed JSON, not decoded text.
Offline `--describe` still selects a profile through the native CLI. Pass the
same `board-profile.json` so its network matches the bundle; a prior compile
or deploy does not persist that selection for later commands.

#### Midnight ZKIR v3 / Ledger v9 (opt-in; v2 default)

The version flags live on the `cabol` CLI (`src/cli_args.ml`) and the
family frontends (`src/midnight_product_cli.ml`,
`src/midnight_frontend/frontend_cli.ml`). There is no separate
`cabol_midnight` / `src/midnight/main.exe` executable; Midnight sources
compile through `cabol compile` / `cabol check` with
`COMPILER-TARGET. MIDNIGHT-ZKIR-V1.`. The authority for `--ir-major`,
`--zkir-version`, and `--ledger-version` is
`src/midnight/official_external_contract.ml` (`resolve_version_selection`
/ `version_selection_of_env_exn`); conflicting selections fail closed.
`CABOL_MIDNIGHT_IR_MINOR` is read separately in
`src/midnight/direct_zkir_emit.ml` (`ir_minor_version_env_var`) and
`src/cabol.ml`.

| Setting | Flag | Env (blank = unset) | Default | v3 line |
| --- | --- | --- | --- | --- |
| IR major | `--ir-major 2\|3` | `CABOL_MIDNIGHT_IR_MAJOR` (alias `CABOL_MIDNIGHT_IR_MAJOR_VERSION`) | `2` | `3` |
| ZKIR release | `--zkir-version V` | `CABOL_MIDNIGHT_ZKIR_VERSION` (alias `..._OVERRIDE`) | `2.1.0` | `3.0.0` / `3.1.0` (short `3.0` / `3.1` canonicalize) |
| Ledger release | `--ledger-version V` | `CABOL_MIDNIGHT_LEDGER_VERSION` (alias `..._OVERRIDE`) | `8.0.3` | `9.1.0` / `9.1.0.0` / `9.1.0.1` |
| IR minor | — | `CABOL_MIDNIGHT_IR_MINOR=0\|1` | `1` on v2, `0` on v3 | `0` only |

```bash
cabol compile examples/midnight/r7_ledger_loop.cabol -o build/r7-loop --json
cabol compile examples/midnight/r7_ledger_loop.cabol -o build/r7-loop-v3 \
  --ir-major 3 --zkir-version 3.1.0 --ledger-version 9.1.0.1 \
  --profile test/midnight_product/fixtures/profile-v9-zkir-v3.json
CABOL_MIDNIGHT_IR_MAJOR=3 CABOL_MIDNIGHT_ZKIR_VERSION=3.1.0 \
  CABOL_MIDNIGHT_LEDGER_VERSION=9.1.0.1 \
  cabol check examples/midnight/r7_ledger_loop.cabol --json
```

v2 JSON is `{"version":{"major":2,"minor":m},"num_inputs":n,"instructions":[...]}` with
`declare_pub_input` / `load_imm` immediates (`m` defaults to `1`, `0` with
`CABOL_MIDNIGHT_IR_MINOR=0`). v3 JSON is
`{"version":{"major":3,"minor":0},"inputs":[{"name":"%inK","type":"..."}],
"outputs":[...],"instructions":[...]}` with `%in`/`%v` SSA names,
`copy` for immediates (`{"op":"copy","val":"0x..."}`), and canonical
`0x` little-endian hex with trailing zero bytes stripped
(`src/midnight/direct_zkir_emit.ml`, `v3_canonical_imm`). The `.bzkir`
binary writer is `Zkir_binary_emit.serialize_json_text`
(`src/midnight/zkir_binary_emit.ml`) and emits the tagged envelope
`midnight:ir-source[v3-generic]:` (version `u8` `0`, inputs
`Vec<TypedIdentifier>`, outputs `Vec<IrType>`,
`do_communications_commitment`, `Arc<Vec<Instruction>>`); `IrType`
discriminants cover the full upstream midnight-zkir 3.0.0/3.1.0
vocabulary (tags `0..15`): `Scalar<BLS12-381>`, `Bytes<32>`,
`Point<Jubjub>`, `Scalar<Jubjub>`, `Point<Secp256k1>`,
`Base<Secp256k1>`, `Scalar<Secp256k1>`, `Point<Secp256r1>`,
`Base<Secp256r1>`, `Scalar<Secp256r1>`, `Point<Curve25519>`,
`Base<Curve25519>`, `Scalar<Curve25519>`, `Bool` (tag 13), `Byte`
(tag 14), and `Bytes<n>` for any other width (tag 15 followed by the
u32 width payload; `Bytes<32>` alone is tag 1 with no payload), and instruction discriminants
are the upstream `ir.rs` declaration order (`0..32`), including the
v3-specific `encode`, `impact`, `into_coordinates`,
`from_coordinates`, `into_bytes32`, `from_bytes32`,
`bytes32_into_low_high`, `bytes32_from_low_high`, and
`jubjub_scalar_from_native`. The 15-constructor
`zkir_v3_type` mapping lives in `src/midnight/midnight_ir.ml`
(upstream `encoded_len`: Secp256k1/Secp256r1 point/base/scalar =
5/2/2, Curve25519 = 4/2/2). CABOL `Boolean` declarations separately
lower to the native scalar (`Scalar<BLS12-381>`) — a compiler
lowering mapping, not a restriction of the upstream `Bool` IrType,
which authentic upstream Bool-typed circuits serialize normally. The v9
line pins `@midnightntwrk/ledger-v9` `9.1.0.1`, zkir crate `3.0.0`
(accepted `3.0.0` / `3.1.0`), and profile fixture
`test/midnight_product/fixtures/profile-v9-zkir-v3.json`; coverage
lives in `test/test_midnight_zkir_v3_ledger_v9.ml`. Authentic upstream
3.x keygen still needs an installed upstream `zkir` 3.x binary.

#### Shipped Midnight examples and golden bundles

- Bounded loops with ledger effects:
  [r7_ledger_loop.cabol](examples/midnight/r7_ledger_loop.cabol) runs
  bounded `PERFORM VARYING` / `UNTIL` accumulation, then disclosed
  scalar writes (`ACCUMULATED-TOTAL`, `ITERATION-COUNT`) and
  straight-line disclosed `BALANCES` map inserts. Value-level and
  proof-output validation live in
  `test/test_midnight_ledger_loop.ml` (`officialIrSourceJsonCandidateReady = true`,
  `officialIrSourceJsonCandidateBlockers = []` across v2 and v3; an
  insert inside a dynamically bounded loop is refused with
  `official-duplicate-output-wire`).
- Map goldens (sources live under `test/golden/midnight/`, not
  `examples/midnight/`): key-existence lookup plus disclosed
  insert-then-lookup read in
  [map_read_js.cabol](test/golden/midnight/map_read_js/map_read_js.cabol)
  (`MAP-READ-JS`, circuits `insert_and_read` and `read_balance`);
  integer disclosed insert in
  [map_insert_abi.cabol](test/golden/midnight/map_insert_abi/map_insert_abi.cabol)
  (`MAP-INSERT-ABI`, circuit `update_balance`, with
  `replay.valid.json` / `replay.malformed.json` and
  `zkir.update_balance[.minor1].bzkir.golden`); opaque `USAGE DATA`
  (`Field`) disclosed insert in
  [map_data_insert.cabol](test/golden/midnight/map_data_insert/map_data_insert.cabol)
  (`MAP-DATA-INSERT`, circuit `update_registry`, 32-byte `Field`
  value slot in the `0x11` push); two-key insert in
  `test/golden/midnight/map_insert_twice/map_insert_twice.cabol`
  (`MAP-INSERT-TWICE`). The M4 replay bundle is
  `test_midnight_map_insert_positive_bundle` (`M4/map_insert positive
  bundle validates (Lane M4)` in `test/test_midnight.ml`); chained
  insert-then-read transcript coverage also lives in
  `test/midnight_map_transcript/test_map_insert_read.ml`. In the Rust
  proof adapter (`src/midnight_audit/proof_adapter/src/map_registry.rs`,
  `map_request.rs`, `map_adapter.rs`), `enrolled_map_boundaries()`
  enrolls six rows: `MAP-READ-JS` (`insert_and_read`, `read_balance`
  under `c1-bytes32-uint64-v1`), `MAP-INSERT-ABI` (`update_balance`,
  `insert5`, `[]` under `c1-bytes32-uint64-v1`), `MAP-DATA-INSERT`
  (`update_registry`, `insert5`, `[]` under `c1-bytes32-field-v1`), and
  `MAP-DATA-READ` (`insert_and_read_registry`, `insert5-read4`, `Field`;
  `read_registry`, `read4`, `Field`; both under `c1-bytes32-field-v1`), with
  deterministic pending-certificate placeholders on ungenerated
  controller prover-key/verifier-key slots so uncertified runtime bundles fail closed.
  `test/golden/midnight/map_insert_abi/zkir.update_balance.zkir.golden`,
  `test/golden/midnight/map_data_insert/zkir.update_registry.zkir.golden`,
  and
  `test/golden/midnight/map_data_insert/zkir.update_registry.bzkir.golden`
  are committed repository goldens whose SHA-256 digests are pinned in
  `UPDATE_BALANCE_ENROLLMENT` and `UPDATE_REGISTRY_ENROLLMENT` in
  `src/midnight_audit/proof_adapter/src/map_registry.rs`, leaving only the
  `prover-key` and `verifier-key` slots on deterministic
  pending-certificate placeholders
  (`cabol-midnight-map-adapter:v1:pending-controller-certificate-digest:<contract>:<circuit>:<slot>`
  with `<slot>` in `{prover-key, verifier-key}`, plus `bzkir`/`zkir-text`
  documented for the helper).
  Map promotion stays opt-in with `CABOL_MIDNIGHT_MAP_READS=1`
  (`src/midnight/midnight_map_policy.ml`). `Map<Bytes<32>, Field>`
  (capability `c1-map-bytes32-field-v1`, `MAP-DATA-INSERT`, audited via
  `Direct_executor_template.validate_field_map_audit` and
  `Midnight_map_policy`) now has full C1 query-shape parity — `insert-unit`
  (standalone disclosed insert, return `[]`), `present-read` (same-key read
  returning `Field`), and `insert-present-read` (disclosed insert + same-key
  read returning `Field`), including multi-entry contracts combining all
  three shapes on one cell — supported end-to-end across all five languages
  (`CABOL`, `AdaBasic`, `PasCard`, `Karda`, `CardaLog`) for source
  checking, `prepare_map` / bundle compilation, ZKIR v2 (`--ir-major 2`)
  and ZKIR v3 (`--ir-major 3`) `.zkir` / `.bzkir` artifact emission
  (`valueFieldByteWidths: [32]`, pinned by
  `test_midnight_field_map_three_entry_end_to_end` with `ir_source_ready`
  and `[]` blockers on v2 minor 0/1 and v3), Rust audit proof-adapter
  enrollment for standalone `insert-unit` (`c1-bytes32-field-v1`; `Field`
  reads prove via Direct ZKIR transcript + JS/product runtime), product CLI
  runtime argument encoding
  (`Midnight_product_values.encode_arguments`), and the JS runtime
  (`runtime/midnight/values.mjs` public-argument codec,
  `map-capability.mjs` derivation, `abi.mjs` loading, `call` checkedCall,
  `read` map readback, `describe`). Witness-guarded private ownership
  (`c3-map-guarded-bytes32-field-v1`: `GET-LOCAL-WITNESS` + `bboard:pk:`
  `persistent_hash` + key equality guard) covers `Map<Bytes<32>, Field>`
  (`guarded-insert-unit`, `guarded-present-read`,
  `guarded-insert-present-read`, plus unguarded cell-0 helpers) across all
  five frontends, the JS runtime (`abi.mjs`, `map-capability.mjs`), and ZKIR
  v2 and v3 (`--ir-major 2` and `--ir-major 3`), pinned end to end by
  `Frontend_cli` composition bundles. The scalar value codec
  (`toRuntimeValue` / `encodeValue` / `decodeValue`) stays closed on
  `raw-data`; only public `Field` arguments for the enrolled field map
  decode via the sanitized scalar. Arithmetic credit/debit RMW (`c2`/`c3`
  `Uint<64>`) and multi-key/cross-cell value transfers (`c4`/`c5`/`c7`/`c8`
  `Uint<64>`) remain `Uint<64>`-specific (`Field` has no ordered
  non-negative balance subtraction); arbitrary `member()` / nested maps stay
  out of scope. Both map capabilities are supported
  standalone and multi-entry across all five frontends (`CABOL`, `AdaBasic`,
  `PasCard`, `Karda`, `CardaLog`) for ZKIR v2 (`--ir-major 2`) and ZKIR v3
  (`--ir-major 3`); the product CLI
  (`Midnight_product_values.encode_arguments` with the hardened
  `Map<Bytes<32>, Field>` storage-row invariant) and the JS runtime
  (`map-capability.mjs` derivation, `abi.mjs` enrolled-capability loading,
  `call` checkedCall, `read` map readback) cover `c1-map-bytes32-field-v1`
  and `c1-map-bytes32-uint64-v1` `insert-unit`/`present-read`/`insert-present-read`,
  and `Frontend_cli` bundle compilation covers both capabilities end to end.
  `Mzkr_readiness_inventory` is synced with October MRE map capabilities,
  scalar `USAGE DATA` (`Field`), and opt-in ZKIR v3 / `ledger-v9`.
- Scalar `Field` (`ZK-FIELD-ELEMENT` and scalar `USAGE DATA`): both
  native `ZK-FIELD-ELEMENT` (`COMPUTATIONAL-X`) and scalar `USAGE DATA`
  (`Field`) public input, `identity<Field>`, `GOBACK RETURNING` (when
  declared `returnType` is `Field`), `=` / `<>`, conditional selection,
  working-storage `MOVE`, disclosed scalar ledger writes (32-byte
  `Field` widths, `fieldByteWidths: [32]`), disclosed map value
  inserts, `includes` needles on `Vector<Field>`, branch-selected
  disclosed `Field` ledger writes, and branch-return-reject on `Field`
  lower on the direct-ZKIR path to `copy` / `test_eq` / `output`
  official text (`src/midnight/direct_zkir_emit.ml`; e.g.
  [field_public_return.cabol](test/golden/midnight/field_public_return/field_public_return.cabol)).
  `official-irsource-assign-type-mismatch` and
  `official-irsource-return-type-mismatch` guard all wires at the IR
  emitter boundary. Pure circuits stay `ir_source_ready=false` through
  the pure-circuit gate
  (`official-irsource-pure-circuit-platform-unprovable`). Rejection layers:
  a CABOL source author hitting arithmetic/ordering on `USAGE DATA` fails
  at the lowering/plan stage with
  `unsupported-binary-numeric-operand-type`; cross-type assignments and
  `IDENTITY` operations between `USAGE DATA` (`Field`) and numeric
  `PIC 9(...)` items (`Uint<64>`) fail at the frontend with
  `MIDNIGHT-TYPE-001` / `MIDNIGHT-TYPE-002`, while cross-type
  `GOBACK RETURNING` (returning a `USAGE DATA` item from a `Uint<64>`
  entry or vice versa) fails at the frontend with `MIDNIGHT-GOBACK-001`
  (`Midnight_ir.return_type_for_body` via `goback_return_type_diagnostic`
  validates `GOBACK RETURNING` against the entry's inferred return type
  and emits `MIDNIGHT-GOBACK-001`); the emitter codes
  `official-irsource-data-boundary-semantics-not-lowered` and
  `official-irsource-{assign,return}-type-mismatch` defend direct IR-level
  inputs. Plutus `Constr` tag/field extraction (`Expr_data_constr_call`,
  `WHEN CONSTR`, `data_constr_*`) stays fail-closed with
  `official-irsource-data-constr-semantics-not-lowered`; Uint arithmetic
  outside the pinned exact-or-abort range policy is refused.

The supported command grammar is:

```text
cabol check SOURCE.cabol [-I DIR] [--json]
cabol compile SOURCE.cabol -o BUNDLE [--profile PROFILE.json] [--json]
cabol check BUNDLE [--json]
cabol check BUNDLE --prove SCENARIOS.json [--witness-config WITNESSES.json]
cabol deploy BUNDLE [--witness-config WITNESSES.json] [--json]
cabol contract ADDRESS --describe [--package BUNDLE]
cabol contract ADDRESS --read [--package BUNDLE]
cabol contract ADDRESS ENTRYPOINT [ARGS...] [--package BUNDLE]
cabol contract ADDRESS ENTRYPOINT --args ARGS.json [--package BUNDLE]
cabol transaction OPERATION-ID status
cabol transaction OPERATION-ID resume
```

`check SOURCE` parses, type-checks, and checks the supported target surface.
It does not compile or generate keys. `compile` emits the executor, ABI,
circuits, keys, and deterministic manifest. `check BUNDLE` checks package
integrity offline. Neither offline check unlocks a wallet or runs a prover.
`check BUNDLE --prove` uses explicit private scenarios and a prover. A valid
proof attestation is separate from package integrity and from chain acceptance.

`make test-midnight-product-installed-proofs` qualifies C2 accounting, C3 private debit,
C4 two-key transfer, C5 two-map transfer, bounded C6 vectors and privately guarded
C7/C8 transfers across all five immutable installed CLIs. Set
`MIDNIGHT_COMPILER_OUTPUT` to the Nix compiler output,
`MIDNIGHT_RUNTIME_ROOT` to its embedded `share/cabol/midnight` runtime,
`MIDNIGHT_INSTALLED_PROFILE` to a local proof profile with the pinned official
native verifier and a fresh evidence password file, and
`MIDNIGHT_INSTALLED_PRIVATE_DIR` to a new directory outside Git. This route needs
an owned proof service, no wallet seed or chain/indexer. It runs the public
`compile` → `check BUNDLE --prove` commands and checks exact full-width results
from encrypted evidence, including ledger read circuits after writes. The
helper never constructs or proves transactions. The driver supports repeated
`--case` and `--language` selectors for focused replay; partial reports remain
incomplete after a failed or interrupted run.

`make test-midnight-product-guarded-proofs` adds the C7/C8 adversarial native
replay across the same installed CLIs. Use the same compiler/runtime/profile
variables, `MIDNIGHT_NATIVE_VERIFIER`, and a different fresh
`MIDNIGHT_INSTALLED_PRIVATE_DIR`. It checks authorization, missing/equal keys,
arithmetic limits, unchanged rejected state, swapped proofs and stale-state
application. A cryptographically valid old proof is distinct from permission
to apply its transcript to the current ledger.

For local Kalxas integration, prepare a new wallet without opening an existing
wallet profile:

```sh
python3 scripts/test/midnight_kalxas_product_lifecycle.py prepare \
  --runtime-root "$MIDNIGHT_RUNTIME_ROOT" \
  --private-dir "$MIDNIGHT_KALXAS_PRIVATE_DIR"
```

The directory must be new, absolute and outside Git. Give the owner workstream
only its public `funding-request.json`. Keep its wallet and witness files
private. Kalxas must provide a live disposable stack with successful local SDK
lifecycle controls, its bound node/genesis receipts, loopback GraphQL/WebSocket
and prover URLs, and funding for this fresh wallet on that same genesis.
The current counter-fixture receipt is not a CABOL receipt.

Compile `test/midnight_family/fixtures/map_private_transfer.cabol` with the
installed CABOL CLI, `CABOL_MIDNIGHT_MAP_READS=1`, and a devnet profile pointing
to those endpoints, the newly prepared wallet files, exact
`wallet.genesisState`, and the pinned native verifier. The probe's
`check-bundle` command checks this installed source/package route read-only.
Its `run --live` command takes explicit `--cli`, `--runtime-runner`, `--bundle`,
`--profile`, `--hold-receipt`, `--indexer-http`, `--indexer-ws`, `--proof-url`,
`--funding-tx-hash`, and fresh private `--state-directory`,
`--command-directory` and `--report` paths; see `run --help` for the bounded
arguments. It drives deploy, seed, guarded transfer, rejection and reconnect
through separate public CLI processes and checks inclusion and indexed state.
Before deployment it registers only this wallet's indexed native NIGHT funding
for DUST through the pinned official wallet SDK, then waits for registration
inclusion, the registered replacement outputs and spendable DUST. A durable
public transaction identifier is saved before submission. An interrupted
bootstrap resumes that identifier; it never signs or submits a second
registration automatically. If the recorded transaction was never submitted,
the run stays pending and needs an explicit recovery decision.

`make test-midnight-kalxas-probe MIDNIGHT_RUNTIME_OUTPUT=PATH` runs the bounded
offline admission, bootstrap and owned-process cleanup checks. These checks use
marked fixtures; they do not qualify a live indexer or establish inclusion.
An incomplete report or successful wallet preparation is not chain evidence.

`deploy` prints only the confirmed contract address to stdout by default.
Progress and the recovery operation ID go to stderr. `--json` requests a
structured receipt. The local deployment registry binds network, address,
bundle root, and package digest. Keep that bundle for later calls. For an
unregistered address, supply `--package`; an address does not identify its ABI
or network. Public reads use the indexer and decode the ABI's ledger fields.
Description and read do not unlock the wallet or request a proof.

The CLI matches source names such as `POST-MESSAGE` and emitted aliases such
as `post_message`, ignoring ASCII letter case. It rejects unknown or ambiguous
names. JavaScript callbacks use the exact ABI `compactName`. Only circuits
classified `provable` can be submitted as chain calls. `pure`,
`witness-runtime`, and `unsupported` are separate classifications.

Readiness fields have separate meanings: `compileSucceeded` and
`artifactReady` concern the package; `deploymentReady` concerns the selected
deployment surface, not chain acceptance; `proofVerified` is
`not-requested` until a proof check succeeds. A source check reports false
for compile, artifact, and deployment readiness. Inspect the command result
and the transaction receipt status before claiming an on-chain result.

#### Profile, state directory, and deadlines

Common options are `--profile PATH`, `--network devnet|preprod`,
`--state-dir PATH`, `--witness-config PATH`, `--timeout SECONDS`, and `--json`.
The deadline must be a positive whole number no greater than 86400 seconds.
Runtime operations default to the profile's `transactionSeconds`; compile
uses the bounded tool budget per circuit. An invalid explicit profile fails;
it does not fall back to another network.

Compile deadline decision (SIGALRM post-commit): the compile deadline is
armed with `SIGALRM`, but the atomic publication rename is a signal-blocked
critical section (`SIGINT`/`SIGTERM`/`SIGALRM` masked across the rename).
A deadline that fires during that brief rename is therefore delivered only
after the mask is restored — after the bundle has already committed. In
that post-commit case the compile call succeeds with a diagnostic: the
bundle already committed, so the call reports success and emits
"compile deadline fired after atomic publication; bundle already
committed, reporting success with diagnostic" through the compile
diagnostic channel instead of failing with `compile-timeout`. A
`compile-timeout` error therefore means no bundle was published by that
call. Deadlines never interrupt the rename itself, so the output
directory is never left half-published by a timeout.

Profile selection is: explicit `--profile`; otherwise `--network` selects
`STATE_DIR/profiles/NETWORK.json`; otherwise
`STATE_DIR/profiles/active.json` supplies an absolute `profilePath`; otherwise
`CABOL_MIDNIGHT_PROFILE`, then legacy `CABOL_MIDNIGHT_OFFICIAL_PROFILE`, then
`CABOL_MIDNIGHT_DEFAULT_PROFILE`. The installed wrapper supplies that final
fallback as its pinned preprod profile. An explicit `--network` selects the
user's profile file; it does not select the installed fallback.
The state directory is `--state-dir`, then `CABOL_MIDNIGHT_STATE_DIR`, then
`$XDG_STATE_HOME/cabol/midnight`, or `$HOME/.local/state/cabol/midnight`.

The profile format is `cabol-midnight-profile`, version 1. The
[protocol fixture](test/midnight_product/fixtures/protocol-v1.json) contains
its field layout and pinned versions. With the installed wrapper, null
`zkir.path` and `zkir.sha256` resolve from the installed tools manifest unless
development overrides are present. Explicit profile tool values override that
fallback and must identify the matching tool. Null wallet secret references
are unresolved: writes require real private file paths. A prepared profile
also needs runtime pins, matching network endpoints, serializer identity,
and positive timeouts. The walkthrough has a complete devnet profile template.
Wallet writes need absolute `wallet.seedFile`
and `wallet.passwordFile` paths. Store private file references, not secret
contents, in the profile. The seed file contains the raw SDK hexadecimal seed,
not a wallet recovery phrase. Optional endpoint credentials use a `tokenFile`
and exactly one of `header` or `queryParameter`.

For a generated disposable local chain, optional
`wallet.genesisState` contains an absolute `path` to its public serialized
ledger state, the file's lowercase `sha256`, and the node's lowercase
`genesisHash` (both 64 hex digits). This is devnet-only with a loopback RPC.
Before reading the seed, the runtime checks the bounded regular file, canonical
pinned-SDK decoding, and `chain_getBlockHash(0)`. Wallet cost calculation and
DUST setup then use that state's exact parameters. Omitting this object keeps
the existing profile behavior. This binding does not establish SDK/node
compatibility; the disposable lifecycle must still qualify that combination.

The `prove` operation also requires a `nativeVerifier` profile pin containing
the absolute executable `path`, its 64-character lowercase SHA-256 digest, and
the official ledger source `sourceRevision`. The runtime checks the executable
bytes and its `--version` identity before accepting each proof. Profiles without
this pin remain usable for other operations, but proof acceptance fails closed.

Use a matching local proof server and an already funded, synced wallet with
spendable DUST. The proof server processes private inputs. Devnet and preprod
are the supported profile names; this interface makes no mainnet compatibility
claim. The installed wrapper supplies the runtime runner and tools manifest.
For a development build, the prepared runtime runner must be an absolute executable path in
`CABOL_MIDNIGHT_RUNTIME_RUNNER` (legacy alias `CABOL_MIDNIGHT_RUNTIME`).
Development tool overrides use `CABOL_MIDNIGHT_ZKIR` and
`CABOL_MIDNIGHT_ZKIR_SHA256`; the resolver validates their identity.

#### ZKIR/ledger version selection (`--zkir-version`, `--ledger-version`, `--ir-major`)

The deployed default is ZKIR `2.1.0` with ledger `8.0.3` (IR major 2).
Explicit selection of the ledger-v9 / ZKIR v3 line uses
`--zkir-version 3.0` (or `3.0.0` / `3.1` / `3.1.0`), `--ledger-version 9.1.0.1`
(or `9.1.0` / `9.1.0.0`), and `--ir-major 3`, together with a matching v9
profile fixture such as `test/midnight_product/fixtures/profile-v9-zkir-v3.json`.
The environment equivalents are `CABOL_MIDNIGHT_ZKIR_VERSION`,
`CABOL_MIDNIGHT_LEDGER_VERSION`, and `CABOL_MIDNIGHT_IR_MAJOR`. CLI flags win
over env; env wins over the deployed defaults; short and long spellings of
one release compare equal (`3.1` equals `3.1.0`, `9.1.0` equals `9.1.0.1`).
Unknown versions, a `CABOL_MIDNIGHT_ZKIR_VERSION` /
`CABOL_MIDNIGHT_IR_MAJOR` conflict (for example `2.1.0` with major `3`),
and any cross-era mix (for example ledger `8.0.3` with IR major `3`) fail
closed with a `[MIDNIGHT-VERSION-001]` diagnostic on the legacy route and a
`profile-incompatible` / `configuration-invalid` error on the product route.
The same single authority backs both routes, including the legacy
`--midnight-summary-json` route. A v3 compile names its emitted candidates
`*.ir-source-v3.zkir` and `*.ir-source-v3.zkir.map.json`.

`devnet` maps to the SDK local-ledger identity `undeployed`; `preprod` maps to
the SDK identity `preprod`. The product labels remain the profile and registry
network IDs. These are distinct profiles that require separate acceptance
tests; the captured devnet result does not qualify preprod or mainnet.

#### Arguments and witness setup

Positional arguments follow ABI order. `--args` accepts a JSON array or an
object keyed by ABI source/Compact argument aliases; do not combine it with
positional values. `--` makes subsequent argument text literal. Integers and
fields use unsigned decimal strings; booleans use `true` or `false`. The
typed JSON forms are:

```json
[
  {"kind":"uint","decimal":"18446744073709551615"},
  {"kind":"field","decimal":"42"},
  {"kind":"bytes","hex":"00ff"},
  {"kind":"boolean","value":true}
]
```

This illustrates the four scalar forms, not a bulletin-board call. Values
must fit their ABI types. `PIC X` accepts UTF-8 text up to its byte limit and
pads shorter text with zero bytes. Text is never truncated. `hex:` positional
values and typed byte JSON must have the exact ABI length. `OCTET-VECTOR`
requires exact bytes. Read output preserves byte values as hex, including
zero bytes. There is no built-in text view. The historical manual client
displayed decoded text instead.
The bounded public-input exception is exactly two `Uint64` values:
`{"kind":"vector","items":[{"kind":"uint","decimal":"7"},{"kind":"uint","decimal":"99"}]}`.
Both elements must be present, correctly typed, and in the full Uint64 range.
Static selection can return an element directly or write one scalar ledger
cell and return its read-after-write value. The five language examples are in
`test/midnight_family/vector_boundary/bounded_vector_working_return.*`.
Other composite boundaries, vector ledger/witness/results, and dynamic indexing
remain unsupported.

Private transfers compose the fresh ownership witness and persistent hash
guard with C4/C5 arithmetic. They derive separate capabilities
`c7-map-guarded-transfer-bytes32-uint64-v1` and
`c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1`; C1–C5 keep their meanings
and the existing map opt-in. Authorization and both arithmetic checks precede
either ledger write. See `test/midnight_family/fixtures/map_private_transfer.*`
and `map_private_cross_cell_transfer.*` for the idiomatic source forms.

For this board, save the following non-secret configuration as
`board-witnesses.json` and pass `--witness-config board-witnesses.json` on
deployment and calls:

```json
{
  "format": "cabol-midnight-witness-config",
  "version": 1,
  "callbacks": {
    "get_local_witness": {
      "kind": "state-field",
      "path": ["secretKey"],
      "type": {"kind": "bytes", "length": 32},
      "initialize": {"kind": "random-bytes", "length": 32}
    }
  }
}
```

This creates the field only when absent, using the runtime's secure random
source. Existing private state retains its author secret. Keep the encrypted
state directory and its password for subsequent writes. The witness returns
`[nextPrivateState, value]`; it must be synchronous and must match the exact
ABI callback names, argument count, and types. A trusted local module mapping
uses `kind: "module"`, `version: 1`, an absolute `modulePath`, and `exportName`;
the module also exports `version = 1`. Bundle code cannot select a witness
module implicitly. The callback receives `{ privateState, ...context }` and
the declared arguments. For the board, its value is a 32-byte `Uint8Array`.

Proof scenarios use format `cabol-midnight-proof-scenarios`, version 1, with a
nonempty `scenarios` array. Each scenario supplies `privateState` and a
nonempty `calls` array of `entrypoint` and typed `arguments`. Calls run in
order from an isolated constructor state. Scenario private values and proof
bytes belong to encrypted evidence, separate from application private state.
A dry proof check does not submit a transaction. It needs the profile's
`wallet.passwordFile` to encrypt evidence, but does not use the wallet seed
or balance funds.

#### Errors and recovery

Exit codes are 0 success, 1 internal failure, 2 invalid input, 3 invalid
package, 4 unavailable environment, 5 local contract rejection, 6 chain
failure, and 7 unresolved outcome or reserved/conflicting private state.
Product errors use the `MIDNIGHT-PRODUCT-` prefix and redact private values.
With `--json`, inspect the structured error and any `operationId`.

A timeout does not establish chain failure. Use the saved operation ID with
`transaction ... status` or `transaction ... resume`. Resume reconciles the
existing submission; it does not submit again. Pending operations reserve
dependent private state until their outcome can be resolved.

#### Legacy audit and replay route

`direct-zkir` is the canonical backend name; `official-direct-zkir` remains
an input alias. `--midnight-serializer-pin` is canonical;
`--midnight-official-serializer-pin` remains a provenance-input alias.
Ordinary product compile uses CABOL's OCaml serializer. For the direct
backend, ambient legacy proof-runner/replay variables select frozen audit
only when no product selection is present. Product selection means a common
`--json`, `--profile`, `--network`, `--state-dir`, or `--timeout` option;
`CABOL_MIDNIGHT_PROFILE`, `CABOL_MIDNIGHT_DEFAULT_PROFILE`, or
`CABOL_MIDNIGHT_STATE_DIR` being set; or an active profile file. These take
precedence over ambient legacy runner/replay variables.
`--midnight-summary-json` explicitly selects the frozen audit route even
with product selection. Use `--json` for product compile output. The audit
route retains its proof gate; product compilation does not claim proof
verification or chain acceptance.

Build the pinned ZKIR key-generation tool closure (upstream Compact
archive) before any live tool invocation:

```bash
make build-midnight-tools
```

Assert the Midnight CLI failure pre-checks exit 1 with stable machine
tokens:

```bash
make test-midnight-cli-tokens
```

The tokens target builds `src/cabol.exe` with one Dune job, then runs
`scripts/test/midnight_cli_machine_tokens.sh` against the installed
preprod profile and tools manifest. Version-selection failures on the
legacy route exit 1 with a `[MIDNIGHT-VERSION-001]` diagnostic; the
`--zkir-version`, `--ledger-version`, and `--ir-major` flags (and their
`CABOL_MIDNIGHT_ZKIR_VERSION`, `CABOL_MIDNIGHT_LEDGER_VERSION`, and
`CABOL_MIDNIGHT_IR_MAJOR` env equivalents) are documented under
"ZKIR/ledger version selection" above.

#### Rust proof-adapter tests

The Rust proof adapter has a separate edition-2024 development shell so the
default OCaml environment stays unchanged. Run its locked unit tests with:

```bash
make test-midnight-proof-adapter
```

The command uses `devShells.midnight-proof-adapter`, pins dependencies through
the adapter's `Cargo.lock`, runs one Cargo job, and writes build output and a
live test log under `build/midnight-proof-adapter/`. Set
`MIDNIGHT_PROOF_ADAPTER_TIMEOUT_SECONDS` to change the 1200-second deadline.
This target tests the existing proof adapter; it does not extend its supported
proof contract or establish network qualification.

Build the pinned upstream proof-server executable locally with:

```bash
make build-midnight-proof-server
```

The script reads the selected ledger source revision from
`src/midnight/official_external_contract.ml`, resolves that revision through
Nix, verifies the upstream `Cargo.lock` digest, and builds only
`midnight-proof-server` with `cargo build --locked` and one job. Its default
1200-second deadline has a 30-second kill grace; set
`MIDNIGHT_PROOF_SERVER_TIMEOUT_SECONDS` to change it. The binary, live build
log, and `build-info.json` receipt are written under `build/midnight-proof-server/`.

At the selected `b355195` source revision, the upstream Cargo workspace reports
package version 8.1.0. That source version is distinct from the deployed proof-server
8.0.3 line described elsewhere in this guide. This target builds the executable;
it does not start a server or claim proof qualification.

To build the profile's 8.0.3 line instead, select the independently pinned
upstream release:

```bash
MIDNIGHT_PROOF_SERVER_SOURCE_RELEASE=8.0.3 make build-midnight-proof-server
```

The receipt records the selected source commit and lock digest, host/target,
Rust/Cargo versions, build command and binary digest. A native proof server can
serve local SDK proofs without Docker, a chain node, an indexer or a wallet.

#### Focused Midnight map transcript tests

Run the transcript-to-ledger binding checks and public builder-control tests
without invoking the monolithic Midnight suite:

```bash
make test-midnight-map-transcripts
```

The target builds only `test_binding.exe` and `test_builder_controls.exe` with
Dune `-j1`, then runs both through the isolated OCaml environment wrapper with
the OUnit runner set to sequential. Build and test timeouts use
`MIDNIGHT_BUILD_TIMEOUT_SECONDS` and `MIDNIGHT_TEST_TIMEOUT_SECONDS`.

### Compile + evaluate with pluc
```bash
cabol run contract.cabol -- '(con data (Constr 0 []))'
# Compiles and immediately runs pluc with the given argument.
# Args after -- are forwarded to pluc unchanged (a term is applied as the
# ScriptContext; pluc options such as --costs-stdout also work).
```
The exit status is pluc's: 0 when the program evaluates (accept), 6 on an
evaluation error such as the script's error term (reject), 2 when pluc cannot
parse the program or an argument.

### Evaluate Karda programs with the reference evaluator and with pluc
The Karda OCaml library is internal and unsupported; use the `karda` executable.
`karda eval FILE.karda` compiles the program and runs the in-tree reference
evaluator against a teaching fixture. Retired sources (narrowing,
constr-case, script-argument, vector, canonical) never reach fixture
selection: they refuse at compile with the located `KARD-SURFACE-RETIRED`
diagnostic (exit 1, no artifact). Exact compiler output for a retired
vector source (lane 90 r21, `ASSERT "ben" IN SIGNERS`): `KARD-SURFACE-RETIRED
line 1, column 1-line 1, column 1: this source uses the retired
residual-vector route (datalog-style legs). Karda's one forward surface is
the locked module form: an imports: header (imports:`PlutusV3 plus the
datum module), a policy lambda over checked values ({[tx;datum]}), the
purpose combinator for the script's purpose (PlutusV3.spendingValidator /
mintingValidator / certifyingValidator / rewardingValidator /
votingValidator / proposingValidator, or validator / anyValidator), and a
PlutusV3.exportValidator entry. The locked FC01 fixture
(test/family/locked_fc01/family_vesting_claim.karda) shows the shape.
Rewrite the policy on the locked surface, keeping the accept/reject
verdicts; a payment key hash spells 0x followed by 56 hex characters
(FAM-2).` Locked sources use the generic locked teaching fixture (fixed
signatories and a fixed spending datum shape), which does not carry the
source's own keys:
a locked program that checks source-specific credentials hits `error`
under that fixture instead of deciding. Exit status 0 means the fixture
accepts; 1 is a reject or compile error; 3 means there is no truthful
fixture (declared script parameters, an unsupported residual, or a
residual that hits `error` under the fixture instead of deciding).
```bash
karda eval examples/karda/shared_signer.karda
# exit 3: locked rewrites run under the generic locked teaching fixture,
# which does not establish the source's own keys, so the residual hits
# `error` instead of deciding (FAM-1 eval note below)
karda eval examples/family/contracts/FC01-vesting/karda/claim.karda
# exit 0: the generic locked fixture carries the datum key as a signatory
# with a satisfied validity bound, so the claim decides truthfully
```
The fixture is friendly by design: it satisfies the source's own legs, so a
rejecting vector (missing signer, early validity) needs an explicit hostile
ScriptContext. Compile first, then apply the context with
the fixed `pluc` (0.2.0 spells the five Data constructors capitalized:
`Constr`, `Map`, `List`, `I`, `B`):
```bash
karda compile examples/family/contracts/FC01-vesting/karda/claim.karda -o claim.uplc
pluc claim.uplc --arg '(con data (Constr 0 [...ScriptContext...]))'
# exit 0 prints (program 1.1.0 (con unit ())) for accept; a validator
# reject exits 6 with "Evaluation error: Encountered error term".
```
`karda cost FILE.karda` measures ledger cost through the same teaching
fixture via `pluc --costs-stdout`; it needs `pluc` on PATH (exit 3 without
it) and reports `pluc`'s failure when the fixture rejects.

`karda compile` refuses the retired factory and sidecar flags with the
located `KARD-E2420` (exit 1, no artifact): `--beneficiary PKH --minimum INT
--deadline INT` (even all three together), `--params <sidecar>` (even with a
malformed sidecar, which is never parsed), and `--flagship fc05` (with or
without the `--beneficiary/--custodian/--minimum/--deadline` overlay). The
refusal points at the source file (`<FILE>:1:1: error: [KARD-E2420] karda
compile: <flag> is retired on the locked surface ...`). The same source
compiles cleanly without the flags; no artifact ever depended on them (lane
90 r21 byte-identity probes: a `--minimum 40` vs `--minimum 60` compile of
the FC01 claim was byte-identical). The family ports (FC01 claim/port) read
beneficiary and deadline from the spending datum at run time. Compiling a
retired (non-locked) source with the flags keeps its `KARD-SURFACE-RETIRED`
refusal. The `Surface.compile_auto` OCaml entry keeps accepting (and
ignoring) these arguments: the OCaml libraries are internal (ADDENDUM 15),
and only the `karda` executable refuses.

Karda hash builtins: `sha256[x]` and `sha3_256[x]` take one byte-domain
operand and return the raw 32-byte digest (UPLC `sha2_256` / `sha3_256`;
FIPS-202 for the latter), compared bytewise like any byte-view result; a
non-bytes operand is a located `KARD-E2905` (KRD-09). A program lambda
shadowing `sha256`/`sha3_256` folds as the program defines it (KRD-06).

### Generate a CIP-57 Plutus blueprint
```bash
cabol blueprint contract.cabol -o contract.plutus.json
# Emits a JSON blueprint with preamble, validator definitions,
# CBOR-wrapped compiledCode, and field schemas. Consumed by
# cardano-cli, blueprint-validator, blockfrost, wallet tooling.
```

### Generate a CIP-0171 source manifest
```bash
cabol cip171 contract.cabol -o contract.cip171.json \
  --source-url https://github.com/zw3rk/cabol

uplx cip171 encode contract.cip171.json --out contract.metadata.cbor.hex
# The manifest records sourceUrl, commitHash, sourcePath, compilerVersion,
# and CABOL's explicit constructorId. By default, cabol reads sourceUrl from
# git remote.origin.url, commitHash from git HEAD, and sourcePath from the
# repo-relative input path. Override any field with the corresponding flag.
```

### Watch mode (auto-recompile on save)
```bash
cabol watch --watch src/contracts/ --output-dir out/
# Reruns compile + diagnostics whenever a .cabol file under
# src/contracts/ changes. Useful during iterative development.
```

### Batch compile a directory
```bash
cabol batch --output-dir out/ test/contracts/
# Compiles every *.cabol under the input path into out/.
# Concurrent batch compilation is not available (deferred; see
# lode/ROADMAP.md, "Batch --parallel").
```

## Other Commands

### Parse and validate
```bash
cabol parse contract.cabol
```

`cabol parse` stays syntax-only: it checks well-formedness (the
contract-name match and a non-empty procedure division) and reports
parse errors, but it does not run the semantic check, the CPS
transform, or compilation. Semantic diagnostics (unknown CALL names,
builtin FUNCTION arity/kind checks) are reported by the other
subcommands that run the transform (`cps`, `compile`, `batch`, `run`,
`blueprint`).

### Show AST
```bash
cabol ast contract.cabol
```

### Show CPS transformation
```bash
cabol cps contract.cabol
```

## Full Command Line Options

```
Usage: cabol <command> [options] <file>
Commands:
  parse       Parse and validate a CABOL source file
  ast         Parse and display the AST
  cps         Transform to CPS and display
  compile     Compile to UPLC
  run         Compile and evaluate with pluc
  batch       Compile multiple files matching a pattern
  watch       Watch directories and compile on changes
  preprocess  Show preprocessed source (after COPY expansion)
  blueprint   Emit a CIP-57 Plutus blueprint JSON
  cip171      Emit a CIP-0171 source-verification manifest JSON

Options:
  -o FILE                  Output to FILE (use '-' for stdout)
  --output FILE            Output to FILE (use '-' for stdout)
  --stdout                 Output to stdout
  --source-map             Generate source map file
  --source-map-file FILE   Write source map to FILE
  -O LEVEL                 Set optimization level (0, 1, 2, 3; default 3)
  --no-optimize            Disable optimizations (same as -O0)
  --compact                Use compact output format (no indentation)
  --pretty                 Multi-line UPLC with indentation (works with --source-map)
  -I DIR                   Add DIR to copybook search path
  --copy-path DIR          Add DIR to copybook search path
  --validate               Run validation checks on the contract
  -v, --verbose            Enable verbose output
  --watch DIR              Watch directory for changes
  --output-dir DIR         Output directory for batch/watch modes
  --source-url URL         CIP-0171 source repository URL
  --commit-hash HEX        CIP-0171 source commit hash
  --source-path PATH       CIP-0171 source path inside the repository
  --compiler-version VER   CIP-0171 compiler version string
  --constructor-id N       CIP-0171 compiler constructor id
  -help                    Display this list of options
  --help                   Display this list of options
```

## Examples

### Typical validator compilation
```bash
cabol compile test/contracts/vesting.cabol
# Creates: test/contracts/vesting.uplc
```

### Serialize for cardano-cli
```bash
pluc --echo --output-format flat vesting.uplc > vesting.flat
scripts/make_envelope.sh vesting.flat "SIMPLE-VESTING" 3 > vesting.plutus
# See docs/DEPLOYMENT.md for the full on-chain workflow
```

### Development workflow
```bash
# Compile with source maps for debugging
cabol compile --source-map --no-optimize mycontract.cabol

# Test the output
cabol parse mycontract.cabol  # Validate syntax
cabol cps mycontract.cabol     # Check CPS transformation

# Time the compile phases and, at -O 3, each UPLC optimizer pass (stderr;
# default off, output unchanged). Lines: "cardano-phase <phase>.ok <s>",
# "cardano-pass <pass> round=<n> wall=<s> cpu=<s>", and
# "cardano-pass-size fixpoint-in round=<n> nodes=<n>". Compare cpu, not
# wall, on a loaded host.
CABOL_PHASE_TIMINGS=1 cabol compile mycontract.cabol -O 3 -o out.uplc

# PERFORM diagnostics (default off, output unchanged):
# one stderr line per paragraph (PERFORM sites, pasted CPS size)
CABOL_DEBUG_PERFORM_SIZES=1 cabol compile mycontract.cabol -o out.uplc
# Replace the default budget of 16 expanded source statements (0 forces every
# paragraph reached from 2+ sites into a shared function). The budget S
# still governs non-cyclic sharing only: paragraphs in a PERFORM cycle
# always lower through shared call/return (one fix per cycle, depth
# bounded by the on-chain execution budget), regardless of S.
CABOL_DEBUG_PERFORM_CALL_BUDGET=0 cabol compile mycontract.cabol -o out.uplc
# opt-in only: one stderr line per punted paragraph (reason it stayed
# pasted); successful compiles are otherwise silent (ruling 25)
CABOL_DEBUG_PERFORM_PUNTS=1 cabol compile mycontract.cabol -o out.uplc
# opt-in only: one stderr line per resolved shared call (paragraph,
# parameters, argument shapes)
CABOL_DEBUG_PERFORM_CALLS=1 cabol compile mycontract.cabol -o out.uplc
```

All `CABOL_DEBUG_*` variables (and the other compiler debug/dump/trace
hooks listed in `src/common/debug_env.mli`: `CABOL_TOTALITY_TRACE*`,
`CABOL_PHASE_TIMINGS`, `CABOL_BETA2_KEEPER_LOG`, `LANE90_DUMP_ELIDABLE`,
the `CABOL_CARDALOG_TEST_FAIL_*` hooks) are test-only: the `dune test`
builds honour them, while release builds (the nix flake, `--profile
release`) ignore every one of them. A release binary compiled with
`CABOL_DEBUG_PERFORM_CALL_BUDGET=0` in the environment emits the same
artifact as without it; a test build honours the budget.

### Integration with pluc
```bash
# Verify UPLC syntax
pluc --parse-only contract.uplc

# Test with mock ScriptContext
pluc contract.uplc --arg '(con data (Constr 0 [...]))'

# Estimate execution costs
pluc --costs-stdout contract.uplc --arg '(con data (...))'

# Run integration test suite
scripts/test_pluc_integration.sh
```

## Output Files

- `*.uplc` — Compiled UPLC code (textual)
- `*.uplc.map` — Source map for debugging (when `--source-map` is used)
- `*.flat` — Flat binary encoding (via `pluc --echo --output-format flat`)
- `*.plutus` — JSON text envelope for cardano-cli (via `scripts/make_envelope.sh`)

## Helper Scripts

| Script | Description |
|--------|-------------|
| `scripts/make_envelope.sh` | Convert `.flat` to cardano-cli JSON text envelope |
| `scripts/test_pluc_integration.sh` | Integration tests with mock ScriptContext |
| `scripts/test_cip171.sh` | Validate CIP-0171 manifest generation and optional uplx encoding |
| `scripts/compile_all_contracts.sh` | Batch compile all test contracts |
| `scripts/regression_test.sh` | Compile test/contracts and compare to goldens (manual) |
| `make test-golden-uplc` | Fail-closed recompile+diff of `test/golden/*.uplc` (H6; also in `make test`) |
| `scripts/test_cabol_purpose_evidence.py` | CABOL per-purpose evidence (ADDENDUM 12(4)): release CLI + approved pluc, accept/reject at default and -O1, mutants, R1 CBL-W87 row (`make test-cabol-purpose-evidence`) |
| `make test-cabol-purpose-evidence` | Run the CABOL per-purpose evidence uncached (builds release CLI, restores dev tree) |
| `make test-cabol-38-44-pins` | Run the CBL38/CBL44 red-pin suites uncached (r31 re-pins; bases via `make reference-exes`) |

### Midnight gate skip

Midnight is owned by a separate team. The family staging gate may skip the
Midnight-owned test stanzas when the batch does not touch code Midnight
links:

```bash
CABOL_GATE_SKIP_MIDNIGHT=1 dune test
```

With the variable set to `1`, each Midnight stanza prints exactly one line
`SKIPPED (CABOL_GATE_SKIP_MIDNIGHT=1): <suite>` and exits 0. When it is
unset, the suites run unchanged (same suites, same output). The skipped
stanzas are `test_midnight` (773 tests, ~22 min in gate-r76),
`reg_M49_bounded_tool_invocations` (3 tests, ~5 s) and the Midnight-only
seeded properties `test_generated_properties` under `test/property`.
`reg_C07_lexer_columns` links `cabol.midnight` too but also checks the
lexer columns CABOL uses, so it always runs (21 tests, ~3 s). The switch
lives only in the stanza actions (`test/dune`, `test/property/dune`,
via `scripts/test/skip_unless.sh`); no Midnight source or test file changes.

```bash
scripts/test/midnight_affected.sh BASE HEAD
```

exits 0 (printing the matching paths) when `git diff --name-only BASE HEAD`
touches `src/common/`, `src/parser/`, `src/validation/`, `src/midnight*`,
`test/test_midnight*`, `test/golden/midnight/`, the other gated suites'
own modules (`test/reg_M49_bounded_tool_invocations*`,
`test/property/test_generated_properties*`, `test/property/generated_*.ml`),
`scripts/test/skip_unless.sh`, or an affecting stanza of `test/dune` /
`test/property/dune` — otherwise it exits 1. In those dune files only an
edit to the `test`/`tests`/`executable` stanza of a known non-Midnight
test (e.g. a CABOL regression suite) leaves the batch unaffected; an
edit to a Midnight stanza (`test_midnight`,
`reg_M49_bounded_tool_invocations`, `test_generated_properties`, or any
stanza linking `cabol.midnight` or `midnight_test_support`) or to any
other stanza kind (`library`, `env`, `rule`, `include`, `copy_files`,
`subdir`, `alias`, unknown) counts as affected. Stanza boundaries are
parsed from the BASE and HEAD versions of the file. A git failure, or a
dune file that cannot be parsed, exits 0 (fail closed). Known exclusion:
the root `dune` / `dune-project` files are not listed; they act on the
whole build, which the gate's `dune build @install` step checks regardless
of the skip.
The gate may set `CABOL_GATE_SKIP_MIDNIGHT=1` only when the helper exits
1. Covered by `scripts/test/midnight_affected_test.sh`.

### Reference compilers for regression suites

Some regression suites compare HEAD against a reference ("base") compiler
built at a pinned old commit. The pins live in one place:
the `info_of_pin` table in `test/ref_exe.ml` (pin name, env override, commit);
the table below is generated from it so the two always match.

```bash
make reference-exes   # build every pinned compiler once (idempotent)
```

This creates a detached worktree per commit under the stable cache
`${CABOL_REF_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/cabol-ref}/<commit>`
and builds `src/cabol.exe` there (`-j 1`, `DUNE_CACHE=disabled`, bounded by
`timeout`). The suites resolve each exe through `test/ref_exe.ml`: the
per-suite env override first (see table), then the cache path. A missing
reference exe FAILS the suite with a message naming `make reference-exes`
(it never silently passes).

| pin-name | env override | commit | used by |
|---|---|---|---|
| `binder-scope` | `CABOL_CBL37_BASE` | `0a2b269ac` | reg_CBL37_binder_scope.ml |
| `cbl45-main` | `CABOL_CBL45_MAIN` | `3b46a4858` | reg_CBL45_ws_value_init.ml |
| `lane37-f` | `CABOL_LANE37_F` | `5a5cb013e` | reg_CBL66_67_68_r10.ml, reg_CBL66_67_68_r7.ml, reg_CBL66_67_68_r8.ml, reg_CBL66_67_68_r9.ml |
| `l38-base` | `CABOL_L38_BASE` | `88ab611f4` | reg_CBL38_r7_read_site.ml |
| `cbl40-base3` | `CABOL_CBL40_BASE3` | `6bc8f3e79` | (parked: no suite yet) |
| `cbl40-base2` | `CABOL_CBL40_BASE2` | `2eca8c67b` | (parked: no suite yet) |
| `cbl41-base3` | `CABOL_CBL41_BASE3` | `02e6dc552` | reg_CBL41_loop_boundaries.ml |
| `cbl41-l40` | `CABOL_CBL41_L40` | `28097b952` | reg_CBL41_loop_boundaries.ml |
| `cbl41b-base3` | `CABOL_CBL41B_BASE3` | `9f2f437af` | reg_CBL41b_branch_continuations.ml |
| `cbl41b-r4` | `CABOL_CBL41B_R4` | `296e470ee` | reg_CBL41b_branch_continuations.ml |
| `cbl42-l41` | `CABOL_CBL42_L41` | `3b46a4858` | reg_CBL42_continuation_sharing.ml |
| `cbl59-main` | `CABOL_CBL59_MAIN` | `859baa83d` | reg_ws_databind_flows.ml, reg_ws_databind_lift.ml |
| `cbl62-matrix` | `CABOL_MATRIX_BASE` | `02e6dc552` | reg_CBL62_operand_matrix.ml |
| `cbl62-table` | `CABOL_MATRIX_BASE` | `02e6dc552` | reg_CBL62_table_field.ml |
| `homonyms-main` | `CABOL_MATRIX_BASE` | `618f03406` | reg_CBL66_67_68_homonyms.ml |
| `cbl77-base` | `CABOL_MATRIX_BASE` | `88ab611f4` | reg_CBL77_ambiguous_names.ml |
| `unknown-main` | `CABOL_MATRIX_BASE` | `618f03406` | (parked: no suite yet) |

## Blaster theorem verification

Defensive specification checks are separate from contract falsification:
`make test-blaster-safety-decoders` checks the finite vesting range decoder,
its safety boundaries, and multi-token quantity lookup in Lean. It imports
no counterexample modules. It requires the existing safety workspace's
vendor dependencies; prepare those with
`python3 -c 'import scripts.verify_blaster_safety as v; v.ensure_vendor()'`.
Use the pinned `blaster-proof-tools` Lake binary via `LAKE` when needed.

`nix develop -c make test-blaster-fixed-vesting` compiles the separate repaired
vesting source and checks seven boundary/signature cases with `pluc` and
`Eval_reference`. It writes a runtime receipt and
`lode/BLASTER_FIXED_SAFETY_STATUS.{json,md}`. These concrete checks do not
establish `∀ ctx, Canonical ctx → Accepts fixedUplc ctx → Safe ctx`; that
compiled-UPLC theorem remains pending. The baseline contracts are unchanged.

v0.6.0 milestone figures (v0.6.0 final integration, 2026-12-18):
**15/24** verified Lean 4 Blaster product closures (480/480 generator
tests, 24/24 generator-identity checks; registry in
`lode/BLASTER_STATUS.{json,md}`, regenerated by
`python3 scripts/blaster_status.py --write`), **120** 5-language
Invariant0 contracts (24 CABOL fixtures × PasCard + AdaBasic +
CardaLog + Karda under `test/blaster_family/invariant0/`), differential
UPLC evaluator fuzz suite (`make test-uplc-diff-fuzz`, 0 failures vs
`pluc`/`aiken`), and standalone `cabol_crypto.wasm` browser crypto
(`Crypto_provider` seam). The full Midnight surface (5-language
CLI/LSP/VSCode, 9-language shootout with live `compactc 0.31.1`) is
documented in the Midnight sections above.

`make test-blaster-status` checks the recorded registry against the campaign
ledger, tracked runner logs, manifests, axiom listings and deep-pin sources.
It reports recorded and live counts separately. Use
`python3 scripts/blaster_status.py --check-drift` to require a live match.
`--print` and `--write` require the local build products and dependency trees
for each live closure. Keep the proof and lift logs, manifests and axiom logs
named by accepted receipts when committing a refreshed registry.
Create verification clones outside any parent Dune project so Dune resolves
the intended checkout root.

Generate a Lean/Lake proof project alongside the UPLC:
```bash
cabol compile contract.cabol -o contract.uplc --blaster ./blaster-project
```

Or emit only the project, on any of the five languages:

```bash
cabol    blaster contract.cabol    -o ./blaster-project
pascard  blaster -o ./blaster-project contract.pascard
adabasic blaster contract.abas     -o ./blaster-project --blaster-prep-fuel 10000
cardalog blaster contract.clog -O3 -o ./blaster-project
karda    blaster contract.karda -o ./blaster-project --blaster-solver-timeout 10
```

`pluc` must be on `PATH` (`nix develop`). The command compiles the
contract, Flat-encodes that UPLC with `pluc --echo --output-format flat`,
and writes one Lean 4 project: `lakefile.lean`, `lean-toolchain`,
`CabolBlaster.lean`, `CabolBlaster/{Spec,Prepared,Obligations,Theorems,Diagnostics,Optimize}.lean`,
`artifacts/*.{uplc,flat,single-cbor.hex}`, `manifest.json`, and `README.md`.
`cabol blaster` calls `Blaster_gen.generate_with_prep_fuel`, the same
generator as `cabol compile --blaster`. `pascard`, `adabasic`, `cardalog`,
and `karda` call that generator through `src/blaster_family.ml`. A source
with no theorem is an error. `--stdout` is rejected.

Flags may precede or follow `FILE`:

| Flag | Meaning |
| --- | --- |
| `-o`, `--output`, `--output-dir` OUT_DIR | Project directory. Required. `--output=DIR` and `-oDIR` are accepted. |
| `--blaster-prep-fuel` N | `#prep_uplc` fuel. Default 10000. Positive integer. |
| `--blaster-solver-timeout` N | `blaster` solver timeout in seconds. Default 10. Positive integer. |
| `-O0`, `-O1`, `-O2`, `-O3`, `-O N`, `--no-optimize` | Optimization level of the compiled UPLC. `--no-optimize` is `-O0`. |
| `--unchecked CLASS[,CLASS...]` | Disable those run-time check classes for this compile. |
| `--checked CLASS`, `--checked all` | Re-enable classes. |
| `-I DIR`, `--copy-path DIR` | Copybook or include directory. Repeatable. `-IDIR` is accepted. |
| `-v`, `--verbose` | Verbose compile diagnostics. |

### Authentic-lineage theorem surfaces

Each frontend keeps its own theorem syntax. On PasCard, AdaBasic,
CardaLog, and Karda the annotation is replaced by spaces of the same
length, newlines kept, before that language compiles, so the UPLC matches
the contract with the annotation absent. CABOL's own parser owns
`THEOREM` blocks; they are not re-lexed by the family stripper, and they
do not change the compiled UPLC.

**CABOL** (`.cabol`) — COBOL-85 `VERIFICATION DIVISION` / `BLASTER SECTION`:

```cobol
       VERIFICATION DIVISION.
       BLASTER SECTION.
       THEOREM VESTING-CLAIM-ACCEPTS.
          FOR SPENDING.
          ASSUME VALID LEDGER CONTEXT.
          IF TRANSACTION SIGNED BY BENEFICIARY
              AND VALIDITY-RANGE START IS AFTER DEADLINE
             THEN SCRIPT ACCEPTS.
       END-THEOREM.
```

The full CABOL predicate vocabulary (signature, validity window, mint,
selected UTxO, datum and redeemer fields, `OF` qualification) is the
existing `THEOREM` / `END-THEOREM` surface. See
`docs/Extended-Syntax-Summary.md`.

**PasCard** (`.pascard`) — a Pascal block ended by `;`. `//`, `#`, `{...}`,
and `(*...*)` are skipped as comments:

```pascal
theorem VestingClaim for spending
  assume valid context
  when signed by beneficiary of datum
   and validity start after deadline of datum
  accepts;
```

**AdaBasic** (`.abas`) — the same English words, case-insensitive, closed
by `END THEOREM`. A `'` starts a comment; a line-leading `REM` does too:

```basic
THEOREM VestingClaim
FOR SPENDING
ASSUME VALID CONTEXT
WHEN SIGNED BY beneficiary OF datum
 AND VALIDITY START AFTER deadline OF datum
ACCEPTS
END THEOREM
```

**CardaLog** (`.clog`) — one Edinburgh clause. `%` and `/*...*/` are
comments. A goal list that ends in `accepts` means the predicates imply
accepts. `accepts` first, or the atom `accepts_implies`, is the converse:

```prolog
theorem(VestingClaim, spending) :-
    assume_valid_context,
    signed_by(datum(beneficiary)),
    validity_start_after(datum(deadline)),
    accepts.
```

**Karda** (`.karda`) — a `/theorem[...]` annotation. Items are separated
by `;`. `implies_accepts` and `accepts_implies` name the direction.
Datum and redeemer fields use `datum.field` and `redeemer.field`:

```k
/theorem[VestingClaim; spending; assume_valid_context; signed_by datum.beneficiary; validity_start_after datum.deadline; implies_accepts]
```

The four family surfaces accept the same obligations, spelled in that
lineage:

| Clause | PasCard / AdaBasic | CardaLog | Karda |
| --- | --- | --- | --- |
| Purpose | `for spending` (also `minting`/`certifying`/`rewarding`/`voting`/`proposing`, or the short verb) | `theorem(Name, spending)` | bare `spending` item |
| Valid context | `assume valid context` | `assume_valid_context` | `assume_valid_context` |
| Direction | `when <preds> accepts`, or `when accepts implies <preds>` | `accepts` last, or first / `accepts_implies` | `implies_accepts` / `accepts_implies` |
| Signature | `signed by <who>` | `signed_by(Who)` | `signed_by datum.field` |
| Validity | `validity start\|end after\|before <expr>`, or `>=` `>` `<` `<=` | `validity_start_after\|before\|ge`, `validity_end_after\|before\|le` | the same item names |
| Datum / redeemer field | `datum <field> <op> <rhs>`, `redeemer <field> <op> <rhs>`, or `field <index>` | `datum_field(Field, Op, Value)`, `redeemer_field(...)` | `datum.field <op> <rhs>` |
| UTxO counts and lovelace | `outputs\|inputs\|reference inputs at script\|address <target> count\|lovelace ...` | `outputs_at_script(Hash, N)`, `inputs_at_address(...)`, `outputs_lovelace_at_script(Hash, Qty)`, and the matching input/address forms | `outputs_at_script[Hash; N]`, `inputs_at_address[...]`, `outputs_lovelace[Hash; Qty]`, `inputs_lovelace[...]` |
| Mint | `mint current asset <name> quantity = <q>`, `mint current count <cmp> <n>`, `mint policy <id> asset ...`, `mint policy <id> count ...` | `mint_asset(Policy, Name, Qty)`, `mint_current_asset(Name, Qty)`, `mint_current_count(N)`, `mint_policy_count(Policy, N)` | `mint[Policy; Name; Qty]`, `mint_current[Name; Qty]`, `mint_count[N]` |
| Parameter | `parameter <Name> usage <Kind>` | `parameter(Name, Kind)` | `parameter[Name; Kind]` |
| Constant | `const <Name> <Kind> <Value>` | `const(Name, Kind, Value)` | `const[Name; Kind; Value]` |
| Ledger bound | `occurs <TABLE> <min> to <max>` (`reference inputs` is that table) | `occurs(Table, Min, Max)` | `occurs[Table; Min; Max]` |

`>=` on a validity start and `<=` on a validity end are the inclusive
readings (`validity_start_ge` / `validity_end_le` in CardaLog and Karda).
A count is `=` or `>=` (`at_least(N)` in CardaLog, `at_least:N` in Karda). Parameter usages are
`integer`, `bytes`, `pkh`, `tokenname`, `scripthash`, `datumhash`,
`data`, `address`, and `utxo`. Constant kinds are `scripthash`,
`keyhash`, `policy`, `asset`, `datumhash`, `data`, `scriptaddress`,
`keyaddress`, and `utxo`. An `occurs` bound must satisfy
`0 <= min <= max`. A field the theorem names and the schema does not
declare is added to the datum or redeemer record (integer when a
predicate uses it as an integer, otherwise bytes).

Prove generated theorems (needs lake + cvc5 + z3):
```bash
make test-blaster          # generate + prove smoke theorem when lake is available
make test-blaster-strict   # require lake (full sweep)
make test-blaster-nix      # prove reusing the nix-built Lean dep closure (see below)
```

For selected corpus fixtures, run `test/blaster_witness/run.sh <generated-project>`
after building `CabolBlaster.Prepared` and `CabolBlaster.Obligations`. These
bounded checks establish concrete domain witnesses or report a domain/fuel
blocker. Lending checks the repaired three-output domain in all six output
orders, plus missing-payment and excess-output rejections. Twin-bank and
free-mint check inhabitants that exhaust the fixed reference-CEK fuel on
wide canonical Values; their small controls accept.
These diagnostics do not produce product-closure receipts. See
`lode/BLASTER_NEXT.md` for the current findings. When keeping test temporary
files inside a checkout, set `GIT_CEILING_DIRECTORIES` to the same directory
as `TMPDIR` so Git-free test fixtures cannot discover the parent repository.

### Lean dependency build caching

Every generated Blaster project pins the same three Lean deps (PlutusCore +
CardanoLedgerApi + Blaster) at the same revs, so their build (~300 modules,
~30 min cold) depends on their revisions, the toolchain and the pinned
patches. Use `scripts/run_blaster_manifest.sh` to apply the PV11 Value
backport to git dependencies. The Nix closure includes that backport.
`make test-blaster-pv11-nix` compares the Lean Flat decoder and CEK against
pluc on valid and malformed Values.

- **Tier 1 (default, per machine):** `run_blaster_manifest.sh` builds the deps
  once into a persistent rev-keyed workspace and, per fixture, swaps in only
  the generated `CabolBlaster/` + artifacts. Subsequent fixtures/runs reuse the
  dependency oleans (~34 min cold → ~8 s warm per fixture).
  - `BLASTER_LAKE_REUSE=0` builds per project for retained proof runs.
    With `BLASTER_NIX_DEPS`, a fresh project copies the pinned dependency
    trees locally and uses path locks. The proof stamp covers the patched
    sources. Keep the project and its logs available for validation.
  - `BLASTER_LAKE_WORKSPACE_CACHE=<dir>` — cache root (default: XDG cache).
- **Tier 2 (nix store, shareable):** build the dep closure in the nix store,
  rebuilt when the inputs change:
  ```bash
  nix build .#blaster-lean-deps        # the built dependency closure
  nix build .#blaster-lean-toolchain   # the matching lean/lake (v4.24.0)
  make test-blaster-nix                # wires both into the proof sweep
  ```
  - `BLASTER_NIX_DEPS=<store-path>` — seed the workspace from a nix dep build
    (skips the local dep build). Pair with `LAKE=<toolchain>/bin/lake` so the
    oleans are reused, not rebuilt.

Other knobs: `BLASTER_LAKE_TIMEOUT_SECONDS` (per Lake command; default 1200),
`LAKE` (lake override), `USE_NIX_LAKE=1` (run lake via the flake dev shell).

## Notes

- Karda byte-string take/drop (`n # bs`, `n _ bs`) clamp to the length
  and accept negative counts from the end (owner decision 5A):
  `n >= 0` takes/drops from the front clamped to the byte length;
  `n < 0` takes/drops the last `|n|` bytes, also clamped. Authentic-K
  cyclic/padded overtake (5B) was measured and rejected: at `-O3` it
  inflated the common dynamic-count case from 95 to 338 FLAT bytes
  (CPU 1.78M to 4.79M), which the optimizer cannot remove. The v3-bench
  Karda shootout contracts do not use dyadic take/drop and are
  unchanged (vesting: 252 FLAT bytes before and after).
- The compiler writes to files by default (like gcc, rustc, etc.)
- Use `--stdout` or `-o -` for stdout output
- Parent directories are created automatically if needed
- Source maps follow the Source Map V3 spec with per-token line/col precision; the GAP-L10 fix landed use-site loc preference over declaration sites (2026-05-17/18)
- See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for on-chain deployment

## Family driver output directories (RP-01)

`Route_profile_d1.Binding.private_output` requires `absolute_path`, `route_cwd`,
and `argv_token`. The token must equal the slot's output leaf. The absolute
path must equal the exact directory/token join. Every output binding in one
invocation must have the same directory. `Invocation.cwd` returns `None` for
profiles without outputs; D1 preserves the captured caller directory in that
case. `Driver_d1.Entry.cwd` always returns the absolute process directory used
by D2. Source and file inputs stay absolute; output arguments are relative leaves.
The PasCard OCaml library is internal and unsupported — use the `pascard` executable; there is no supported installed OCaml client to rebuild for this API change.

The descriptor records each output policy as `private-route-output-leaf-cwd`.
This changes output-profile identities. Receipt authorization rejects the
previous absolute-output profile identities. No-output descriptors are unchanged.

Run `make test-live-d123-composition-focused` for retained Karda FC00 and
CardaLog FC04 at 1/1, 1/8 and 8/8 workers. Run
`make test-live-d123-composition` for the complete 40-route composition gate.
`D123_TEST_ARGS` passes OUnit selection arguments. Set `CABOL_D123_KEEP_OUTPUTS=1`
to keep successful temporary workspaces. Failed workspaces always remain and
the harness reports their paths. Exact child stdout, stderr, output bytes and
invocation metadata are captured before D2 releases its files. These copies
are diagnostic evidence; R5 still compares the accepted original facts.

## Private family document preview

Prepare proposed document bytes before final policy-root measurement. This
command writes only a new directory under the system temporary area. It does
not update tracked documents, evidence, reviews, or qualification state.

```sh
CABOL_FAMILY_PROPOSED_ROWS=/private/tmp/proposed-levels.json \
CABOL_FAMILY_SOURCE_OBSERVATIONS=/private/tmp/source-observations.json \
CABOL_FAMILY_PREVIEW_OUTPUT=/private/tmp/new-family-preview \
make preview-family-qualification
```

The proposed-levels input has exactly `schema`, `status`, and `rows`, with
schema `cabol.family.proposed-levels/1`, status `UNACCEPTED`, and all 40 rows
`[policy, language, variant, current_declared_level, proposed_level, gate]`.
Source observations must come from the real 53-source measurement. The preview
rejects stale source bytes. It writes the proposed census declaration fields,
21 generated documents, and `UNACCEPTED.json` with exact file hashes. The R3
source remains unchanged. Independent evidence review and approval of the
exact document bytes remain separate steps.

To retain real source observations and same-compile artifact bytes, use the
private emitter's exclusive scratch mode after its native build is attested:

```sh
timeout 120 _build/default/test/family/emit_cell_evidence.exe \
  --unaccepted-directory /private/tmp/new-source-observations
```

For the final measurement, append `--policy-preview /private/tmp/frozen-preview`.
The emitter validates the chosen SPEC bytes against that preview and keeps the
existing whole-SPEC hash domain. Sidecars retain exact source/SPEC/pretty-UPLC,
actual effective optimization, and raw reference inputs/results. They contain
no reviewer or approval. The positional output-path mode remains available.

Validate a complete private candidate only after the real full-40 producer
has retained its source, process, artifact and document inputs:

```sh
CABOL_FAMILY_QUALIFICATION_CANDIDATE=/private/tmp/run/candidate \
CABOL_FAMILY_QUALIFICATION_COMMIT=<reviewed-commit> \
CABOL_FAMILY_QUALIFICATION_TREE=<reviewed-staged-tree> \
make check-family-qualification-envelope
```

The checker reads the sibling `candidate.publisher.json`. Exit 0 means the
unaccepted input checks pass and the publisher reported confirmed durability.
Exit 2 retains a valid but uncertain publication outcome; it must not count
as confirmed qualification. Exit 1 rejects an incomplete or inconsistent
input. Output includes the exact roots for independent review. It supplies
no reviewer verdict and writes no acceptance ledger, overlay or documents.
The public five-field L4 core remains separate from the private envelope.
Run its bounded controls with `make test-family-qualification-envelope`.

Run the complete unaccepted candidate sequence only from the reviewed, clean
final source composition. This builds the real archive-owned closure, freezes
proposed documents between preliminary and final source observations, and runs
the complete sequential D123 suite. The full40 case exports two candidates
from the same held A/B evidence; it is not run a second time.

```sh
CABOL_FAMILY_EXPECTED_COMMIT=<reviewed-final-commit> \
CABOL_FAMILY_PROPOSED_ROWS=/private/tmp/proposed-levels.json \
CABOL_FAMILY_QUALIFICATION_OUTPUT=/private/tmp/new-qualification-run \
make run-family-qualification-candidate
```

The output is exclusive and remains UNACCEPTED. Validate `candidate-a` and
`candidate-b` with the envelope command above. Their sibling publisher files
must report confirmed durability. All40 current-root artifact/source reviews
and any later acceptance decision remain separate.

Private input and orchestration controls are available without running full40:

```sh
make test-family-source-sidecar test-family-qualification-inputs \
  test-family-qualification-sequence test-family-qualification-envelope
```

## Lane dashboard

`make lanes` serves a read-only page on `http://127.0.0.1:8766/` and opens it.
The page polls every 5 seconds and shows, for each parallel implementation
lane: its milestones, commits, current loop round, provider timeouts,
uncommitted files, and the Done / In work / Next lines of its report. Below
is a commit graph of the integration branch and the lane branches; a new
commit is highlighted for two minutes.

- The lanes come from a JSON file: `LANES_CONFIG`
  (default `lode/language-family/explicit-purpose-2026-10-12/lanes.json`).
  Each lane names its worktree, branch, base commit, report file, loop log
  and milestone titles.
- `LANES_LOG_DIR=<dir>` is the directory of the loop logs named there.
  Without it the page shows no round or timeout counts.
- `LANES_PORT=<n>` changes the port.
- The milestone position is read from the free text of each report. It is
  the lane's own claim, not a review result.
- After a lane leaves its loop, the controller sets two optional fields on
  it in the lanes file: `phase` (for example `review`, `fix-up`, `ready`;
  shown in place of the lane's state) and `review` (one line of result). The
  server reads the file again on each refresh; no restart is needed.
- `python3 scripts/lane_dashboard/lane_dashboard.py state --config <file>`
  prints the same state once, as JSON.
- `make test-lane-dashboard` runs its tests.

## Contract review

Review the contract sources of all five languages in a browser and attach
comments to character ranges. An agent can then read the comments and act on
them.

```sh
make review              # serve http://127.0.0.1:8765/ and open it (REVIEW_PORT=… to change)
make review-comments     # print the open comments
make test-contract-review
```

The page lists every tracked `.cabol`, `.pascard`, `.abas`, `.karda` and
`.clog` file. Filter by folder, language, path and review state. Select text
and press `c` (or click **Comment**) to comment on that range. `j`/`k` move to
the next and previous file, `r` toggles the reviewed mark, `Shift+R` marks the
file reviewed and opens the next one, `/` focuses the path filter. Contracts
of the same unit in other languages appear as links above the source. The
source is syntax-coloured for all five languages.

A comment is a thread. **Reply** on a comment adds to it, and an agent replies
from the command line. The review-state filter **Agent replied** lists the
files whose open threads end with a reply that is not the reviewer's.

Each comment records the git commit and the blob id of the file it was made
on. When the file has changed since, **As commented** on the comment shows the
file as it was, read-only, with the commented range marked.

Comments live in `lode/contract-review/comments.jsonl`, one JSON object per
line. Reviewed marks live in `lode/contract-review/reviewed.jsonl`. Commented
text that no commit holds (uncommitted edits) is saved under
`lode/contract-review/snapshots/`, named by its sha256.

| Field | Meaning |
|-------|---------|
| `id` | `CR-0001`, never reused |
| `status` | `open`, `resolved` or `deleted` |
| `file`, `language` | repository path and language id |
| `start`, `end` | Unicode code-point offsets into the UTF-8 decoded file, end exclusive |
| `start_line`, `start_col`, `end_line`, `end_col` | the same range, 1-based |
| `quote`, `prefix`, `suffix` | the commented text and 40 characters of context on each side |
| `body`, `resolution` | the comment, and what was done about it |
| `replies` | the thread: a list of `{by, at, body}`; `by` is `reviewer` for the page |
| `commit` | the commit that was checked out when the comment was made |
| `blob` | git object id of the commented file text (`git cat-file blob <id>`) |
| `dirty` | `true` when that commit does not hold exactly this text at this path |
| `file_sha256` | hash of the commented file text; names its snapshot when `dirty` |

A comment follows its quote when the file changes. `list` and the page report
each comment as `exact`, `moved` or `orphaned` (the quote is gone).

```sh
python3 scripts/contract_review/contract_review.py list --all --json
python3 scripts/contract_review/contract_review.py list --file examples/karda/shared_signer.karda
python3 scripts/contract_review/contract_review.py reply CR-0001 --by claude --body "Which arm do you mean?"
python3 scripts/contract_review/contract_review.py original CR-0001   # the file as commented
python3 scripts/contract_review/contract_review.py resolve CR-0001 --note "Fixed in abc1234"
python3 scripts/contract_review/contract_review.py reopen CR-0001
```

The server binds to `127.0.0.1` only and serves only tracked contract files.

## Cost measurement and guard

Measure the core tier and score each accepting run. The fee's size is the double-CBOR witness: the flat encoding wrapped twice as a CBOR byte string, the bytes of the script in a transaction witness (CIP-57). `fee_ref_script_lovelace` uses `minFeeRefScriptCostPerByte` in place of `txFeePerByte`. Prices are the pinned protocol parameters. The sum does not add `txFeeFixed`.

```sh
python3 scripts/cost/measure.py --bindir DIR --out costs.json
python3 scripts/cost/guard.py matrix --bindir DIR --out matrix.json
python3 scripts/cost/guard.py compare baseline.json changed.json
python3 scripts/cost/guard.py equal matrix.json --case ID --case ID [--reference ID] [--json OUT]
python3 scripts/cost/guard.py expect matrix.json --case ID [--case ID]
python3 scripts/cost/loop.py run --hypotheses HYP.jsonl --baseline DIR --log LOG.jsonl --slot SLOT --worker-template "TEMPLATE"
python3 scripts/cost/loop.py judge --baseline DIR --slot SLOT --key KEY --log LOG.jsonl
python3 scripts/cost/loop.py status --log LOG.jsonl
python3 scripts/cost/loop.py restore --archive WORK/patches/KEY.ID.tar --into WORKTREE
python3 scripts/cost/attribute.py --uplc PROG.uplc --context NAME --pluc PLUC [--json-out OUT.json] [--map PROG.uplc.map]
python3 scripts/cost/reuse.py --uplc PROG.uplc --context NAME [--trace TRACE.json] [--json-out OUT.json] [--map PROG.uplc.map]
```

Attribute one evaluation to regions: the cost tracer (default-off instrumentation over the reference evaluator, `src/tools/cost_trace`) counts CEK steps by kind per enclosing binding and every builtin call with argument sizes; `attribute.py` costs the trace with the pinned Plutus V3 model, groups costs by generated binding-name stacks (context/decode, datum decode, signatory walk, validity check, value/mint reads, program logic, other; grouping table in `scripts/cost/regions.py`), and cross-checks totals against the fixed evaluator. `--context` names an accepting context from `scripts/cost/contexts.py`, or pass `--arg` UPLC Data text directly. `--map` attaches source spans where a `.uplc.map` exists. Binders carry optimizer numbering at every level (`TX_INFO_29480`) while the map keeps the unrenamed stem (`TX_INFO`), so a scope that misses the map exactly falls back to its stem (trailing `_digits` stripped; exact always wins); the JSON records per-scope `span_via` (`exact`, `stem`, `none`). The command prints a region table and the pluc residual, and exits 2 unless the totals agree exactly.

Measure repeated list walks and record decodes: the tracer also records a stable identity per list, pair and Data argument (object number, structural hash, list spine/tail links); `reuse.py` reconstructs every walk descent and every repeated decode from those identities and costs the exact repeats with the pinned model (re-walked walk builtins on identified chains, repeated `unConstrData` calls and same-valued re-projections). A terminal emptiness test counts exactly only when the same wrapper object is re-checked; fresh-wrapper terminals over explored ground are labelled ambiguous and excluded. The `ifThenElse` following an emptiness test and the force/apply steps of scopes with repeat visits carry no dependence information, so they are reported as labelled context/upper-bound observations, never as exact costs. Separately, `equal-value re-walks` recounts nonempty walk operations whose (op class, structural hash) already ran on a different spine: a value-level upper bound on what sharing one decode can remove (terminal tests excluded), summed with the exact repeats as the `value-level reuse bound`. `--trace` analyzes a saved trace instead of running the tracer. The command prints a per-program repeat table and optionally writes the full walk/decode analysis as JSON.

`--bindir` defaults to the compilers on `PATH`. Without `--bindir`, the recorded digest is the executable `PATH` selects, and that path is the one invoked. A same-named file in the working directory is not used unless `PATH` selects it. A name that does not resolve fails the run. `measure.py` prints one table per language: CPU, memory, witness bytes, the fee, and the reference-script fee. Accept is only the unit result `(con unit ())` with one complete cost line; a cost or the word unit inside the returned value does not count. A run that does not produce that result (parse failure, timeout, crash, missing tool, compile failure, missing or extra cost line) is an experiment error and the command exits nonzero. A reused `--work` directory is cleared before each compile, including the CardaLog profile sidecars. A compiler that exits 0 without writing those files is an experiment error; the previous script is not measured. The three AdaBasic factory programs are excluded coverage: after one argument they return a function. `compare` exits 1 when a verdict flips or a rejection kind changes. An error term is kind `check`; a runtime builtin fault is kind `evaluator`. Replacing a check with a builtin fault fails the gate. `compare --profile unchecked` and `equal --profile unchecked` are for a matrix built with `--compile-arg=--unchecked=CLASS` (repeat the option, or pass a comma list). A row that changes ledger-built data is printed and not compared when `ledger-context` is off, and a purpose row is printed and not compared when `purpose` is off. Rows that change the redeemer, the datum, or other user data stay compared. With `fault-guards` off, `compare` still requires the verdict and allows only a kind change from `check` to `evaluator`; `equal` still requires those rows, kind included, to match across cases. `--checked` in the recorded compile command turns a class back on. `compare` also refuses two matrices that do not cover the same cases, source bytes, context names, context bytes, mutation depth, evaluator, and protocol parameters. Compiler and UPLC digests may differ. Case ids that differ need an explicit `--pair LEFT=RIGHT`; one case on each side is not paired on its own. A context that is present on only one side is a coverage error. An unknown `--case` is rejected. `equal` checks the named cases of one matrix: the same row names, and the same verdict and rejection kind on every row. It exits 1 when a verdict or a kind differs and 2 when the row names differ or a named case is missing or failed; `make test-cost-fixture-matrix` runs that check for the five locked vesting fixtures against PasCard (one matrix: 48 accept / 70 reject under the pinned evaluator). `expect` checks the declared contexts of the named cases: each `accept.<name>` row must accept and each `reject.<name>` row must reject. It exits 1 when a declared verdict differs and 2 when a case or a declared row is missing or the case failed. `make test-cost-rewarding-accept` runs that check for one REWARDING program per language (the four non-CABOL programs live in `scripts/cost/programs/`). `make test-cost-unit` (`python3 -m unittest discover -s scripts/test/cost`) runs the harness tests. `make test` runs all three after `dune build @install`; the two value checks use the installed compilers and the `pluc` on `PATH`. `loop.py run` takes the first hypothesis whose key is not in the log, claims a collision-free branch for it (a sanitized stem plus a suffix when the log or the repository already uses the name), prepares a warm worktree slot on that branch from the baseline commit, runs the worker template (`{slot}` and `{order}` expand; the worker writes the change), then builds (`dune build -j 1 @install`), measures, guards, and judges. Preparing the slot resets tracked changes, removes untracked files, and removes ignored files under the protected roots (`test/`, `scripts/`, `bench/`; earlier test runs leave receipts and objects there), keeping the ignored `_build`. The slot must be a registered worktree root of the controller checkout on a loop branch (any other checkout is refused before anything is reset); after the worker the slot must still be the same repository on the claimed branch, and the recorded commit and tracked tree are rechecked after the build and after evaluation, by `run` and `judge` alike. A diff touching `test/`, `scripts/` (the whole Python import root of the harness), `bench/`, the `Makefile`, `.envrc`, the locked fixtures, any submodule or nested checkout, or any Midnight file discards the experiment before any post-worker environment is loaded; renames list both sides, ignored files and bytecode under those roots do not hide. The controller's environment is captured once before the worker; every build, evaluator check, measurement and guard runs with that snapshot (the slot `.envrc` is never evaluated after the worker), and the snapshot must resolve `pluc` to the fixed `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`, which both harness commands receive as `--pluc`. The harness runs from a `git archive` of the slot commit in isolated Python (`-I`, a fresh `-X pycache_prefix`), without `PYTHON*`, `LD_*`, `DYLD_*`, `OCAML*` or `DUNE_*` variables. A failed build is retried once only when its tail holds nothing but the two known diagnostics of the untracked `pascard_main` dependency (`src/pascard/dune` reads the private `Product_compile` CMI through a hand-written `-I`: the fresh-tree alias form and the stale inconsistent-assumptions form), compiler location lines, column-zero warnings and source excerpts, with unchanged source content; just before the retry the stale `_build/default/src/pascard/.pascard_main.eobjs` is removed (anchored to opened directories, never through a symbolic link). Any other diagnostic, including a fragment at the start of a cut tail, discards. Each attempt measures and guards at fresh output paths, and only successful, non-timeout runs are judged. The keep rule is the fee score over fully validated row sets (unique identities, matching coverage, no errors, complete raw metrics for every scored row): no program's fee may rise, and one language total must fall by at least 0.5 % or one program's fee (a case in one context) by at least 2 % (ruling 29); a kept change that raises a raw metric is flagged `trade-off`. Candidate compiler hashes must agree across measure rows, guard cases, and the built binaries. Any guard flip, any difference across the five locked fixtures, or any experiment error discards. `judge` runs the same build, measure, guard, and decide steps on one existing slot commit without a worker (the tree must be clean); `status` summarizes the log. Kept branches are printed for review and never merged. The baseline commit must be an immutable id with all five compiler pins agreeing with the baseline rows and cases. Worker, build, measure, guard, Git, archive and unpack run in their own process groups (descendants are killed and reaped on timeout, and timed-out work discards), and one monotonic total-time deadline caps every phase. Every started attempt appends exactly one terminal log row, including fatal exits (an `error` row) and budget stops. When the worker left a change, the row's `worker_archive` names a tar file of it in `<work>/patches/` (the diff's paths read from the slot with plain file reads: no Git command, filter, hook or slot configuration takes part; files with their permission bits (restore drops setuid, setgid and sticky), symbolic links as links with any target text, deletions and skipped paths in `manifest.json`; a file that changes while it is read is skipped; at most 20 MiB of content; the work directory is opened before the worker runs and `<work>/patches` must be a real directory; a failure is recorded in the field and changes no decision; budget rows keep it too). `loop.py restore --archive A --into DIR` applies it to a clean checkout at the archive's baseline commit (deletions first, each entry replaced without following links, nothing outside `DIR` touched), so a discarded experiment can be judged again. Exit codes: 0 is run finished, judge kept, or status printed; 1 is judge discarded; 2 is a usage or input error; 3 is an environment failure.
