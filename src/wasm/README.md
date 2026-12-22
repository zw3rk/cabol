# CABOL browser engine (`src/wasm`)

One engine for all thirteen languages — `cabol`, `pascard`, `adabasic`,
`cardalog`, `karda`, `cardaql`, `uplc-c`, `spada`, `forthano`, `lamada`,
`linada`, `adatalk`, `obj-uplc` — running entirely in the browser (or Node.js)
through the same OCaml pipeline as the native compilers:
source → parser/AST → CPS → `compile_from_cps` → UPLC with `uplc.map`.

This lane (v0.5.0 Lane C, Part 2) exists so the web tooling at
`turbo.cabol.dev` can compile, check, evaluate, test, and single-step
contracts without a native binary. The native build is untouched: the
browser executable and bundle rules are enabled only under
`--profile=browser` (see `dune`), so `nix develop -c dune build` in the
default shell never needs a JS toolchain.

## Files

| File | Role |
| --- | --- |
| `cabol_browser_core.ml` | Pure dispatch core (`Cabol_browser_core`): JSON request → JSON response for `ping` / `compile` / `check` / `eval` / `test` / `dapStep`. No `Js` dependency, so the identical code runs natively (harness + tests) and in the browser bundle. |
| `cabol_browser_worker.ml` | js_of_ocaml binding layer: installs the `cabol_crypto.wasm`-backed `Crypto_provider` override, `globalThis.CabolWasmEngine`, `module.exports`, and the Web Worker `self.onmessage` handler. |
| `cabol_browser_worker_native.ml` | Native harness: one JSON request per line on stdin, one JSON response per line on stdout. |
| `browser_stubs.js` | JS implementations/stubs for the C primitives the bundle cannot link, plus the `cabol_crypto.wasm` provider hooks (see “Browser crypto”). |
| `crypto_wasm/cabol_crypto.c` + `build.sh` | Standalone zero-import Wasm crypto module over blst/libsecp256k1/HACL\*/digestif-C, built to `cabol_crypto.wasm` by a `dune` rule under `--profile=browser` (optional `wasm-opt -Os` step). |
| `crypto_wasm/test_crypto_wasm.mjs` | Direct Node test of `cabol_crypto.wasm` (149 checks, zero imports). |
| `test_worker.mjs` | Node smoke test over the built bundle for all thirteen languages, plus full Plutus V3/PV11 crypto parity via `evalUplc`. |
| `dune` | Library, browser executable (profile-gated), explicit `js_of_ocaml` / `wasm_of_ocaml` bundle rules, native harness. |

## Build

Exact command (serial Dune `-j 1`):

```sh
nix develop .#wasm -c dune build --profile=browser -j 1 src/wasm/cabol_browser_worker.bc.js
```

Output bundle:

```
_build/default/src/wasm/cabol_browser_worker.bc.js
```

(`--profile=browser` changes dune flags, not the build directory, so
the bundle lands under `_build/default/`, not `_build/browser/`.)

The `devShells.wasm` shell in `flake.nix` is the default native shell
plus `js_of_ocaml{-compiler,-ppx}`, `zarith_stubs_js`, `wasm_of_ocaml`,
`binaryen`, and `nodejs`. Nothing in the default shell changes.

Building the bundle also builds `cabol_crypto.wasm` (rule in `dune`:
`bash crypto_wasm/build.sh` over the locked nixpkgs sources exported
as `CABOL_CRYPTO_*_SRC`, then an opportunistic `wasm-opt -Os`) and
embeds it as base64 in `cabol_crypto_wasm_embed.js`, which is linked
into `cabol_browser_worker.bc.js` ahead of `browser_stubs.js`. To
build/test the crypto module on its own:

```sh
nix develop .#wasm -c bash src/wasm/crypto_wasm/build.sh
nix develop .#wasm -c node src/wasm/crypto_wasm/test_crypto_wasm.mjs
# cabol_crypto.wasm: 149 passed, 0 failed (…, 0 imports)
```

### js_of_ocaml + `zarith_stubs_js` vs `wasm_of_ocaml`

The shipped, tested path is **js_of_ocaml**:

- The dune rule strips the `ocamlrun` shebang dune prefixes to `.bc`
  files (js_of_ocaml rejects it), then runs
  `js_of_ocaml compile browser_stubs.js <zarith_stubs_js>/runtime.js cabol_browser_worker.noshebang.bc -o cabol_browser_worker.bc.js`.
- Zarith (arbitrary-precision integers) comes from
  `zarith_stubs_js` (BigInt-backed `runtime.js`), passed alongside
  `browser_stubs.js`. There is no native Zarith in the bundle.

`dune` also carries a `wasm_of_ocaml` rule
(`cabol_browser_worker.bc.wasm.js` + `.bc.wasm`) for experimentation,
but it is **not** the verified path: `test_worker.mjs` exercises only
the js_of_ocaml bundle, whose behaviour (stack limits, crypto stubs,
Node/browser loading) is what this README documents. Prefer
js_of_ocaml until the wasm rule gets its own smoke test.

## JS / Web Worker API

Loading the bundle (script tag, `require()`, or as a Worker script)
installs one global:

```js
globalThis.CabolWasmEngine = {
  dispatch(jsonRequestString) -> jsonResponseString,
  compile(lang, source, opts?) -> responseObject,
  check(lang, source, opts?) -> responseObject,
  eval(lang, source, opts?) -> responseObject,
  test(lang, source, opts?) -> responseObject,
  dapStep(req) -> responseObject,          // req is the params object
  evalUplc(uplcText) -> responseObject,    // raw UPLC parity surface (below)
}
```

- `compile`/`check`/`eval`/`test` are thin adapters over `dispatch`:
  they JSON-stringify `{method, lang, source, params: opts}` and parse
  the JSON response. `dapStep(req)` sends `{method: "dapStep", params: req}`.
- When loaded as CommonJS, `module.exports = globalThis.CabolWasmEngine`.
- In Node.js the worker-global check is false and only the global is
  installed (that is how `test_worker.mjs` uses it).

### Web Worker form

When the bundle runs inside a Web Worker (detected via
`addEventListener` + `importScripts`), it registers:

```js
self.onmessage = (e) => { /* e.data: JSON string or request object */ }
self.postMessage(jsonResponseString)
```

Each message is one JSON request (string, or a structured-cloneable
object which is stringified); the reply is the JSON response **string**.
Stateful DAP sessions live in the worker, so keep one worker per
debug session set.

## JSON schemas

### Requests

A request is a JSON object in either shape (`params` wins on conflicts):

```json
{"method": "compile", "params": {"lang": "cabol", "source": "...", "optLevel": 3}}
{"method": "compile", "lang": "cabol", "source": "...", "optLevel": 3}
```

Methods: `ping`, `compile`, `check`, `eval` (alias `evaluate`), `evalUplc`,
`test`, `dapStep` (alias `dap`; a request carrying only `op` is also
treated as `dapStep`). An `id` field, when present, is echoed in the
response.

Common params:

| Field | Meaning |
| --- | --- |
| `lang` | Required (except `ping` and DAP ops on an existing session): `cabol` \| `pascard` \| `adabasic` \| `cardalog` \| `karda` (extensions `.cabol`, `.pascard`, `.abas`, `.clog`, `.karda` also accepted). |
| `source` | Contract source. Inline test blocks are stripped before compiling for `compile`/`check`/`eval`/`dapStep`, and parsed as the test spec for `test`. |
| `optLevel` | `0`–`3` or `"O0"`–`"O3"`. **Browser default is `O3`** when omitted (see “Stack note” below). Native CLIs default to `O1`; this default exists only in this core. |
| `unchecked` / `checks` | Check-policy names to skip: a string array, or a single string. |
| `datum`, `redeemer`, `context` | (`eval`, `dapStep` init) Plutus Data as hex; `context` is the full script-context Data and wins over the separate fields. |
| `cases`, `seed`, `maxShrinks` | (`test`) Property case count (default 100), runner seed (integer), shrink budget (default 500). |

`dapStep` params: `op` is `init` \| `launch` \| `start` (needs
`lang`+`source`, returns a `session` id), `stepIn` \| `step`,
`stepOver`, `stepOut`, `continue` \| `run`, `close`, or `evaluate`
(needs `session`, `expression`, optional `frameId`). Other ops need
the numeric `session` returned by `init`.

### Responses

Every response is a JSON object carrying `ok`. Shapes:

- `ping` → `{ok: true, engine: "cabol-browser-worker", languages: ["cabol", "pascard", "adabasic", "cardalog", "karda"]}`
- `compile` → `{ok, uplc, sourceMap, flatBytes, flat, diagnostics, optimization}`
  (`uplc` is the `(program ...)` text, `sourceMap` the `uplc.map` JSON
  string or `null`, `flatBytes` the flat-serialised size or `null`).
- `check` → `{ok, diagnostics, symbols}` (`symbols` are the names from
  the source map).
- `evalUplc` → `{ok: true, kind: "bool" | "bytes" | "int" | "string" | "unit" | "other" | "failure" | "unsupported", value? | hex? | message?}`
  for a raw textual UPLC program in `params.uplc` (prefix grammar:
  `(program 1.1.0 (apply (builtin sha2_256) (con bytestring #616263)))`),
  evaluated by the same `Eval_reference` as `eval` — the surface
  `test_worker.mjs` uses for Plutus V3/PV11 crypto parity.
- `eval` → `{ok: true, verdict: "accept" | "reject" | "unsupported", cpu, mem, trace, diagnostics: []}`
  (`cpu`/`mem` are the Cardano-exact Plutus V3 ExBudget from the DAP
  engine — identical to `pluc --costs-stdout` on terminating runs
  (delta 0); `trace` is the evaluator outcome string).
- `test` → `{ok, passed, failed, seed, counterexample, results}` where
  `ok` is `failed == 0`, `results` is `[{name, status: "pass" | "fail", detail}]`,
  and `counterexample` is `null` or
  `{caseIndex, shrunkSteps, assignments: [{field, value}], detail, verdict: {accepted, unsupported, cpu, mem}}`.
  Budget values are exact JSON numbers at any magnitude: internally
  they are `Int64.t` (js_of_ocaml `int` is 32-bit) and serialized as
  Yojson `` `Intlit `` literals, never truncated through a 32-bit int.
- `dapStep` state → `{ok: true, session, stopped, finished, outcome, detail, value, loc, frames, locals, budget, depth}`
  with `loc: {file, line, column} | null`,
  `frames: [{id, name, loc}]`, `locals: [{name, value}]`,
  `budget: {cpu, mem, deltaCpu, deltaMem, steps, lastKind}`.
  `close` → `{ok: true, session, closed: true}`;
  `evaluate` → `{ok: true, session, result}`.
- Compile/check failures return `{ok: false, diagnostics}` (check also
  returns `symbols: []`). A diagnostic is
  `{code, severity, message, loc: {file, lineStart, lineEnd, columnStart, columnEnd} | null, origin}`.
- Request/runtime failures return
  `{ok: false, error: {kind, message}}` with `kind` one of `"error"`,
  `"unsupported_in_browser"`, or `"dap_evaluate"`.

## Browser crypto (`cabol_crypto.wasm`)

Native builds link the real C libraries (blst, hacl-star,
libsecp256k1, digestif.c) through `Crypto_provider.native` and are
unaffected in behaviour: the provider seam is the exact historical
wiring (digestif via `Cabol_common.Sha256`, HACL\* Ed25519,
`Secp256k1_verify`, `Bls12_381`), and `Eval_reference`'s length/range
`Step_fail` pre-checks are unchanged.

In the browser, `cabol_browser_worker.ml` installs a
`Crypto_provider` override at startup whose 23 `cabol_wasm_crypto_*`
JS hooks (in `browser_stubs.js`) marshal OCaml bytes into the
standalone `cabol_crypto.wasm` module's scratch memory
(`cabol_crypto_scratch_ptr`/`alloc`/`reset`) and call its exports.
That module is built from `crypto_wasm/cabol_crypto.c` over the same
established C libraries — blst (`-D__BLST_NO_ASM__`) for all 17
BLS12-381 builtins, libsecp256k1 0.6.0 (schnorrsig+extrakeys) for
ECDSA/BIP-340 Schnorr, HACL\* for Ed25519, digestif C primitives for
SHA-2/SHA-3/Keccak/BLAKE2b/RIPEMD-160 — with **zero imports**, so it
instantiates synchronously (`new WebAssembly.Instance(module, {})`)
with no async race in Node or Web Workers. The bundle embeds it as
base64 (`cabol_crypto_wasm_embed.js`, generated by the `dune` rule);
a host may instead preset
`globalThis.__CABOL_CRYPTO_WASM_BYTES__` (a `Uint8Array`) before
loading the bundle to override the embedded copy. BLS points cross
the provider seam as canonical compressed bytes (G1 48 B, G2 96 B);
`MlResult` values stay inside one provider's Fp12 encoding (576 B
under Wasm), which is unobservable externally.

Full Plutus V3 / PV11 crypto support in the browser bundle:

- hashes: `sha2_256`, `sha3_256`, `keccak_256`, `blake2b_256`,
  `blake2b_224`, `ripemd_160`;
- signatures: `verifyEd25519Signature`,
  `verifyEcdsaSecp256k1Signature`, `verifySchnorrSecp256k1Signature`
  (valid and invalid/malformed cases, matching native `Step_fail`
  vs `false` semantics exactly);
- BLS12-381: `bls12_381_G1_{add,neg,scalarMul,equal,hashToGroup,compress,uncompress}`,
  `bls12_381_G2_{add,neg,scalarMul,equal,hashToGroup,compress,uncompress}`,
  `bls12_381_millerLoop`, `bls12_381_mulMlResult`,
  `bls12_381_finalVerify` (including post-final-exponentiation
  equality and the zero-`MlResult` failure).

`test_worker.mjs` pins all of the above end-to-end through
`cabol_browser_worker.bc.js` via the `evalUplc` method (raw textual
UPLC → normalized `bool`/`bytes`/`int`/`failure` outcome), with
expected values taken from the native `Eval_reference` (the same
vectors as `test/backend/test_eval_crypto_parity.ml`, itself pinned
against `pluc`).

Final built sizes (serial `-j 1` build, `wasm-opt -Os` applied):
`cabol_crypto.wasm` is 1,725,218 bytes and `cabol_browser_worker.bc.js`
is 4,791,129 bytes (`_build/default/src/wasm/`). Test counts at this
revision: `test_worker.mjs` passes all 146 checks (all thirteen languages
plus the 69-case PV11 crypto section, valid and invalid), the direct
`crypto_wasm/test_crypto_wasm.mjs` passes 149/149 checks with zero
imports, and natively `test_eval_crypto_parity.exe` passes 10/10 and
`test_v04_crypto_bitwise.exe` passes 6/6 with `@install` clean.

Remaining per-primitive C stubs in `browser_stubs.js` (library
internals the provider seam never calls: HACL\* P256/K256 internals,
extra digestif/libsecp256k1 entry points, ctypes/Integers) still
**fail closed** with `Unsupported_in_browser: <primitive>`, mapped
to `{ok: false, error: {kind: "unsupported_in_browser", ...}}`.
Zarith is real via `zarith_stubs_js` (BigInt), and
`caml_blit_string_to_bigstring` / `EverCrypt_AutoConfig2_init` are
implemented/no-op as before. The historical `Provides:` table was
generated from js_of_ocaml's “Missing primitives” report; regenerate
it the same way (minus `ml_z_*`, which `zarith_stubs_js` provides).

### Stack note

js_of_ocaml runs on the V8 stack (~1 MB by default; a browser Worker
cannot raise it), which is far smaller than a native stack. The
unoptimised CABOL lowering is deeply nested: the vesting example used
in `test_worker.mjs` needs a >3 MB stack at `O0`–`O2` (`O1` UPLC text
≈ 18.7 KB, 265 diagnostics) but fits the default stack easily at `O3`
(UPLC ≈ 3.6 KB, `flatBytes=266`). That is why the browser default
`optLevel` is `O3`. An explicitly requested lower level is honoured,
but for larger programs it may raise `Stack overflow` in the browser;
the native harness has no such limit (`node --stack-size=4096` runs
the same `O1` compile fine, confirming the recursion is finite).

## Running the smoke test

```sh
nix develop .#wasm -c node src/wasm/test_worker.mjs
```

This builds nothing; build the bundle first (above). The test loads
`_build/default/src/wasm/cabol_browser_worker.bc.js` (override with
`CABOL_BROWSER_BUNDLE`), then for each of the thirteen languages checks:
`compile` (UPLC + source map + `flatBytes`), `check` (valid and
invalid/located diagnostics), `eval` (verdict + cpu/mem), `test`
(passing inline unit/property tests, and a buggy property that must
fail and shrink to a counterexample), plus the `dapStep`
init/stepIn/continue/close hook on `cabol`, plus a Plutus V3/PV11
crypto parity section (69 `evalUplc` cases: all hashes, Ed25519/
ECDSA/Schnorr verification, all 17 BLS12-381 builtins and pairing,
valid and invalid — expected outcomes pinned from the native
`Eval_reference`). It exits 0 only if every check passes.

The same dispatch logic is also available natively, one JSON request
per line:

```sh
nix develop -c dune build -j 1 src/wasm/cabol_browser_worker_native.exe
echo '{"method":"ping"}' | _build/default/src/wasm/cabol_browser_worker_native.exe
```

## Plugging into turbo (`turbo.cabol.dev`)

`~/Projects/zw3rk/turbo/web/cabol_tools.js` currently answers the C
tool host's `compile` / `run` / `eval` / `cost` / `export` verbs with
a labelled prototype model (measured wave4e numbers, a reference UPLC
for the pristine vesting buffers, outlines otherwise). Its header
already reserves the swap: “Phase B swaps this model for real WASM
compilers behind the same request/result JSON; nothing in C changes.”
This bundle is that Phase B engine — the mapping is direct:

| Turbo tool host today | Browser engine |
| --- | --- |
| `langOfRequest(req)` / `TOOL_LANGS` (`cabol` … `karda`) | `lang` param, verbatim |
| `compileModel(req, source)` → `<stem>.uplc` + `.uplc.map` written via FS | `engine.compile(lang, source, {optLevel: 3, unchecked})` → write `uplc` to `<stem>.uplc` and `sourceMap` to `<stem>.uplc.map`; `flatBytes` replaces the estimated `metrics.flat` |
| `runModel` / `eval` (`pluc --costs-stdout`) | `engine.eval(lang, source, {datum, redeemer, context})` → `verdict` + `cpu`/`mem` (exact Plutus V3 ExBudget from the DAP engine, delta 0 vs `pluc` on terminating runs) |
| `cost` verb | `compile`'s `flatBytes` + `eval`'s `cpu`/`mem` |
| `export` bundle (`cabol_bundle.js`) | same, with real `uplc`/`sourceMap` and `provenance: "browser-compiled"`, `deployable: true` |
| (new) inline tests | `engine.test(lang, sourceWithInlineTests, {cases, seed})` → `passed`/`failed`/`counterexample` |
| (new) breakpoints/stepping (`cabol_workspace.js`) | `engine.dapStep({op: "init", lang, source})`, then `stepIn`/`continue`/`evaluate`/`close` on the returned `session` |

Concretely, in the turbo web app:

1. Copy (or symlink) the built `cabol_browser_worker.bc.js` next to
   the other `web/` assets and serve it same-origin.
2. Create one worker: `const worker = new Worker("cabol_browser_worker.bc.js")`
   (classic worker; the bundle installs `self.onmessage` itself), or
   load it as a plain script and use `globalThis.CabolWasmEngine`
   directly if main-thread blocking is acceptable.
3. Replace the bodies of `compileModel`/`runModel`/`metricsFor` with
   `postMessage(JSON.stringify({method, lang, source, ...}))` /
   `CabolWasmEngine.compile(...)` calls, keeping the existing
   `_turbo_c_tool_result` hand-off to C unchanged: log lines come from
   `diagnostics`, `<stem>.uplc`/`.map` from `uplc`/`sourceMap`, and
   metrics from `flatBytes`/`cpu`/`mem` with `estimate: false`.
4. Drop the `WAVE4E` table, `REF_UPLC`, and `OUTLINE_UPLC` fallbacks
   once the real compile path is verified per template; until then
   they remain useful as the labelled Phase A model.

No changes to the C side (`_turbo_c_tool_request` / `_turbo_c_tool_result`)
are needed, and no changes to the native CABOL compilers are needed:
the bundle links the same libraries through `Cabol_browser_core`.
