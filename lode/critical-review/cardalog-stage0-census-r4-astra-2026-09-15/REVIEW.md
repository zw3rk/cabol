# CardaLog Stage 0 census R4 — Astra review

**Decision: REQUEST CHANGES.** The submitted census does not establish consumer, assembly, or program closure.

1. **Wrapper binding substitutes labels for source programs.** `/tmp/cardalog_ast_analyzer.ml:26` reverses function parameters; lines 130–136 bind arguments positionally and ignore labels. Actual census records therefore classify these strings as compiled programs:
   - `test/cardalog/test_gen2_datum_records.ml:40`: `owner-unlock`.
   - Same file, line 67: `extra-ghost`, despite the refusal assertion at lines 68–69.
   - `test/cardalog/test_gen10_context_purpose.ml:49`: `purpose-certifying`.
   - `test/cardalog/test_gen11_bounded_horn.ml:66`: `helper-then-lock`; line 376: `not-tx-signatory`.
   - `test/cardalog/test_fc0506_dispatch_honesty.ml:45`: `ok.clog`.

2. **Distinct consumer flows disappear.** Analyzer lines 149–151 deduplicate by sink-body location, discarding separate wrapper inputs. Independent reproduction with `helper "FIRST"` and `helper "SECOND"` emitted only `FIRST`. Lines 141–142 also skip inspecting the root expression of application arguments: `ignore (Cabol_cardalog.Surface.compile "SOURCE")` emitted zero occurrences. A function alias, `let parse = Cabol_cardalog.Syntax.parse`, likewise produced no occurrence when called.

3. **The 114 external contracts cannot be trusted.** All 114 use the same generic explanation; 78 occur in tests and 36 in implementation files. Concrete repository flows remain unresolved:
   - `test_bounded_auth.ml:32,144`: `(read fixture)`, with its repository fixture path defined at line 24.
   - Same file, lines 180,196,841: deterministic mutations and generated inputs.
   - `test_contract_context_fc0506.ml:353,444`: file-backed source mutations defined at lines 348–351 and 437–442.
   - `test_fc05_claim_live.ml:42,54`: `Plan.canonical_source`, whose module is identified at line 3.
   - `test_cardalog.ml:3500,6099`: local helpers called with concrete refusal inputs.

   These entries contradict `occurrence_authority.unresolved_in_repo = 0`.

4. **Assembly closure is absent.** None of the **58 assembly program IDs** is referenced by an AST sink occurrence. All 25 `typed-external-contract` assemblies use the same unsupported cross-file explanation. Clear counterexamples include:
   - `assembled:test/cardalog/test_checked.ml:missing-fact`: a literal at line 151.
   - The corresponding missing-rule-head/body/query records: literals at lines 154,157,160.
   - `assembled:test_cardalog:c7-*`: local concatenations with `goal`, defined at line 6118.
   - `assembled:test_scriptcontext:*`: local builders at lines 120–126 and 296–305, with local constants and call arguments.

   `/tmp/augment_cardalog_r4.py:42` assigns the external explanation as a fallback; line 64 hardcodes zero unresolved repository inputs.

5. **Classifications are not derived from assertions.** All **210 AST-derived programs are `supported-positive`**, including the GEN2/10/11 refusal helpers. Another **97 parse/check/analysis inputs** receive `supported-compiled*` classifications. For example, `test_cardalog.ml:3537,3548` test successful parsing followed by resolver refusal, but their records claim supported compiled programs.

6. **Expression evaluation and sink identity are unsound.** Independent reproductions showed:
   - `Printf.sprintf "value(%d)." 3` becomes the supposedly exact bytes `value(%d).`.
   - `module Surface = Other; Surface.compile "NOT CARDA"` is recognized as CardaLog.

   Relevant analyzer code: lines 49–54, 74–84, 99–100. Source arguments are selected as the last unlabelled argument, without a sink-specific signature contract. File reads use the process filesystem directly at line 52, without pinned Git provenance.

Checks already run:

- `shasum -a 256` confirmed both supplied hashes:
  - Census: `12709c9f1de0b76f64b3bc14633940635238253b6f677a075c5111e9de52a03b`
  - Analyzer source: `8fc84c783cb7e8691c113f0e5973717fb4c4446a5ed78d9bfec055949025b3d6`
- `python3 /tmp/test_cardalog_ast_analyzer.py` — **PASS**.
- `python3 /tmp/validate_cardalog_r4.py` — **PASS**.
- Unmodified `audit_document(D, final=False)` — **0 errors**, without bypass.
- Rebuilt the exact analyzer source in an isolated temporary directory using `ocamlfind ocamlc -package compiler-libs.common,yojson,str -linkpkg`; regenerated **324 occurrences byte-for-byte identical** to `/tmp/cardalog-ast-occurrences.json`, SHA `66d0de722f1336a68cf8fb3997dc4533918dcb5a7ce7c0ebfb4f65f0b138c92c`.
- Verified every pinned analyzer host against its Git blob: **no mismatches**.
- Independent scratch reproductions confirmed the binding, deduplication, traversal, alias, formatting, and shadowing failures above.

The report pins executable SHA `cacddc32ac75be7bfc09447736c9eba2b1763a443b46000a71ce4c2ef4e03078`; it does not pin the source SHA or build recipe. Independent regeneration establishes equivalent output, so the review found **no evidence of source/executable substitution**. The passing checks fail to detect the demonstrated census defects.

No supplied artifacts or repository source files were edited during review.
