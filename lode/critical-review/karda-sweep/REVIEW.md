Reviewer: codex gpt-6-astra, lane 84 review r1 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-13

Verdict: **ACCEPT**

Reviewed `669fbce928b4b6dbc954875ed81a4c2f71e46e61..59dc04429d248e42cac4386c286927fc313f7313` on `family/karda-sweep-20261113`. No blocking compiler-correctness or security defect found. No product code was changed. The original worktree remains clean at the requested HEAD.

**1. Singleton-count fusion (`8e7da8247`)**

The transformation preserves the predicate and its validation obligations for every representable finite list. The crucial premise is verified in the actual baseline implementation: `list_length` (`src/karda/locked_emit.ml:831`) performs `nullList`, `tailList`, and integer addition. It never reads a head, decodes an element, or evaluates an element predicate. Thus there is no element validation for the new implementation to skip.

Both paths first call the same `emit_as_list` (`locked_emit.ml:1281`, `1401`, `1505`). Data-backed operands still undergo `unListData`; constructor fields still undergo their existing constructor opening. Non-list Data therefore still faults. The new branch tests nonemptiness before taking the tail, and returns true exactly when that tail is empty. Empty lists return false; singleton lists return true; lists of length two or greater return false. Duplicates count as distinct positions in both implementations. A malformed singleton element accepted by a count-only predicate was already accepted by BASE: its contents are unread. Subsequent casts/reads, including the spending adapter's datum cast, remain present and retain their failures.

The syntactic match is only `LCount subject = 1` or `1 = LCount subject` (`locked_emit.ml:1375`). The checker also represents integer `<>` as `LNot (LCmpInt IEq ...)`, so inequality can contain the fused predicate; I explicitly probed this case. A count bound to an integer variable before comparison is not matched. `Check_policy.with_d2_for_level` sets D2 only at O3; unchecked-class selection does not set D2. At `-O1` the original count walk remains, including when fault guards are unchecked.

Actual scope:

| Operation | Lowering and effect of this change |
| --- | --- |
| Signatory-list length | `LCount`; eligible, including list aliases |
| Constructor-field length | `LCount`; eligible |
| Unchecked/raw list fields, including nested `first` results | `LCount`; eligible; container decoding retained |
| Spending adapter's `unwrapJust` arity check | `1=count fields` in `src/karda/lib/PlutusV3.karda:102`; eligible; subsequent datum cast retained |
| Whole-mint / own-policy mint census | Separate `LMintCount` / `LMintCountAt` at `locked_emit.ml:1179,1198`; not matched |
| Membership/predicate count (`+/flags`) | Separate `LSumVec` / `LInVec`; predicate walk not replaced |
| Standard locked `tx.inputs` / `tx.outputs` count | No such declared views in `locked_prim.ml:50`; both compilers refuse the probes. Generic Data-list counting does not add these views |

Independent public-CLI differential probes are in `probe.py`, with results in `probes-v2.json`. This is a new generator, not a replay of the author's matrix. It uses freshly built BASE and HEAD compilers and exclusively `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

Coverage includes both equality orientations, list aliases, a bound integer count, inequality, raw list operands, constructor fields, nested list heads, membership reductions, both mint censuses, and the actual locked spending fixture. Inputs include empty/one/two/three elements, duplicates, integer/map/list/constructor elements, malformed first/second/third elements, a 64-element list with a malformed last element, and non-list integer/bytes/map/constructor operands. Spending probes include malformed Maybe tags/arities, malformed datum shapes, and wrong beneficiary/deadline kinds. Mint probes include duplicate names, malformed quantities/keys/inner maps, and a non-map container.

For direct signatory count, I compiled **all 512 subsets of the nine CLI unchecked classes**, at default and `-O1`. Every other probe ran all-checked, each of the nine classes separately unchecked, and all nine unchecked, at both levels.

Results: **2,664 compiler invocations; 21,434 paired evaluation cells; zero acceptance/rejection differences, zero rejection-kind differences, zero evaluator/setup errors, zero `-O1` byte differences.** Identical UPLC/context pairs reused cached results: **1,857 actual pluc evaluations**. There were **6,280 BASE-success paired cells**, with **zero fee increases**, using the requested `flat_bytes*44 + memory*0.0577 + cpu*0.0000721` formula and pluc flat encoding.

Representative default/all-checked results:

| Probe/input | BASE | HEAD |
| --- | --- | --- |
| Direct signatories: empty / duplicate pair | reject/check | reject/check |
| Direct signatories: one bytestring | accept | accept |
| Direct signatories: one integer element | accept (element unread) | accept (element unread) |
| Direct signatories: integer container | reject/evaluator | reject/evaluator |
| Membership count: one integer element | reject/evaluator | reject/evaluator |
| Spending fixture: malformed sole datum / bad deadline | reject/evaluator | reject/evaluator |

For the direct singleton success, flat bytes fall **175 → 135**, CPU **3,700,549 → 2,686,912**, fee **9,029.9320829 → 6,939.1029552**. For my valid spending context, flat bytes fall **498 → 472**, CPU **11,759,487 → 10,630,700**, fee **25,636.7233127 → 24,140.20547**. These are my contexts and the requested flat-byte formula; they should not be confused with the author's teaching-context/witness-size figures.

**2. Source maps (`8b871285c`)**

The anchor is the actual user combinator token: `locked_parse.ml:807` → `locked_program.ml:134,323`. `CRequire` is the locked emitter's location-producing site. Trusted adapter guards use this anchor; user guards retain a span only if both endpoints exist in the source (`locked_emit.ml:1875`). The added source-line inventory and span plumbing do not change fresh-variable allocation or executable operations.

I transplanted the exact HEAD `test_karda_locked_route.ml` into the isolated BASE checkout, built it against BASE libraries, and selected only `6:locked-sourcemap-positions`. It **fails on BASE**, exit 1, with:

```text
sourcemap-default: mapped line outside the source: source 0 line 109 col 3
FAILED: Cases: 44 Tried: 44 Errors: 0 Failures: 1 Skip: 43 Todo: 0 Timeouts: 0.
```

The unchanged test **passes at the source-map-only commit and at HEAD**, covering default and `-O1`; 43 unrelated tests are skipped. The BASE run stops at its default failure, so it does not separately establish an O1 failure on BASE.

I separately built the source-map-only commit and compared it to the saved clean BASE compiler on **43 selected sources × two levels**: the locked fixture, family contract routes, 22 diagnostic probes, and seven independent count/mint programs. Result: **86 paired compiles, 48 successful pairs, zero class differences and zero byte differences** (`map-only.json`). This isolates the map change from the later optimization.

**3. Public splits and diagnostics (`59dc04429`)**

No successful parsing, route-selection, or lowering branch changes. `typed_of_controlled` selects `legacy_span` when present and otherwise the native span (`narrowing_impl.ml:2214`, `script_argument_impl.ml:725`). The structured split routes retain native coordinates. Filename prefixing is idempotent and changes legacy rendering, not diagnostic semantics.

Public `Script_argument.split` now returns `Error` for controlled header refusals, as its interface promises. Public `Narrowing.split` already converted controlled refusals through its facade on BASE; the new internal catch preserves that public behavior. The author's report incorrectly attributes a vector-error change to `locked_program.ml`: that file's only change is the source-map anchor field. Vector filename changes are in `surface.ml`.

I built the parent `8e7da8247` separately and compared it with HEAD on the same 43 sources at default/`-O1`: **86 paired compiles, 48 successful pairs, zero class differences, zero byte differences** (`diagnostics-only.json`). Of the 38 refusal pairs, **18 have identical stderr and 20 differ by exactly `source_path + ":"`**; no other text changes occurred.

The rebuilt focused diagnostic executable passes **130/130 tests**. Inspection of the committed test changes finds no weakened native-span assertion: expected legacy bodies remain pinned, path prefixes are added, and exception expectations become equivalent `Error` expectations. This verifies the final coordinate contracts. The historical number **33** describes transient uncommitted failures; I cannot independently establish that count from the committed diff. It is not evidence of 33 changed final coordinate expectations.

**Nonblocking notes**

- `src/karda/script_argument.ml:3–5` still describes the old exception behavior. Its fallback wrapper also remains even though the implementation now returns `Error`. Update the facade comment in a later documentation cleanup.
- The claim that *all* inlined-library guards map to the user combinator is broader than the implementation. Untrusted sibling-library guards are classified as `User_require` (`locked_check.ml:1176`); a library span coincidentally in range can survive the existence check. The requested fixture and position-existence invariant are satisfied, but precise origin attribution for custom library overrides is not established by this change or its test.

**Commands, build provenance, and limits**

Let `W` be this report's directory and `ROOT=/Users/angerman/Projects/zw3rk/cabol-karda-l82`.

- Attempted the required `timeout 600 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`: direnv rejected the untrusted `.envrc`. The Nix development-shell fallback also could not access the daemon under this sandbox.
- Used installed Nix OCaml 5.3.0/Dune 3.18.2 packages via the recorded `build.py`, `tool.py`, and `toolchain-paths.json`, with Dune cache disabled and `-j 1`. An initial HEAD build lacked the libev linker search path; after supplying the installed libev directory, **HEAD and clean BASE `dune build -j 1 @install` both passed**. Each build was bounded at 500 seconds. This was an environment workaround, not a source change.
- The ordinary `git worktree add` could not write the parent repository's Git directory. Used the prescribed local bare-mirror fallback under `W/base.git`, then its detached `W/base-wt`. Saved the clean BASE executable as `W/base-karda.exe` before checking out either intermediate commit. The only BASE test modification was the exact HEAD test transplant for red verification, restored afterward.
- `timeout 600 python3 -u "$W/probe.py"`: passed; final evidence `probes-v2.json`. The earlier `probes.json` is preliminary evidence and includes deliberately corrected probe-syntax mistakes; final conclusions use v2.
- `timeout 180 python3 "$W/compare.py" map-only "$W/base-karda.exe" <8b871285c-binary>` and the corresponding `diagnostics-only <8e7da8247-binary> <HEAD-binary>`: passed, results saved in the named JSON files. The scratch checkout currently holds `8e7da8247`; the source-map-only executable is preserved as `W/map-karda.exe`.
- Rebuilt `test/karda/test_fl_w2_compile_located.exe` and `test/karda/test_karda_locked_route.exe` with `dune build -j 1`. Ran the former with `timeout 180`, `-runner sequential -no-output-file -no-cache-filename`: **130 passed**. Ran the latter with `timeout 60` and additionally `-only-test 6:locked-sourcemap-positions`: **one selected test passed**. No reference-evaluator tests, full `dune test`, or Lean jobs were run.
- `git diff --check 669fbce92 59dc04429`: passed. Original worktree `git status --short`: empty.

This review independently verifies the changed seams and selected surrounding routes. It does not claim to have repeated the author's entire five-language corpus sweep or every campaign gate. Finite probes supplement the source-level equivalence argument; they are not an enumeration of all Data values. A read-only delegated reviewer additionally inspected the diagnostic and source-map semantics; all runtime evidence above was produced by the primary review session.

**Final verdict: ACCEPT. No blocking findings.**
