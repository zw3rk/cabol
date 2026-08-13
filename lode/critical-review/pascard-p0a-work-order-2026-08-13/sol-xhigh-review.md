VERDICT: FAIL

Base `ec8d181899ddd4e985bdad5f97d6038c64a6cff8` is intact. I made no edits. Tracked and staged state is clean; only the eight manager-owned `.glm-wo/` files are untracked.

Blocking findings:

1. The P0-B proof representation is underspecified.

   `.glm-wo/WO-P0A-LOSSLESS-V1-ADMISSION.md:103-112,129-132` requires facts and iterators, but not a located statement/expression tree with lexical scopes, declaration identities, sequence topology, explicit/implicit alternatives, or fall-through state. P0-B requires those at `WO-P0B-TYPE-IMMUTABILITY-FLOW.md:64-71,93-103`.

   The erased AST cannot recover them:

   - `src/pascard/parser.mly:1131-1152` turns a missing `else` into `Reject "else"`.
   - `src/pascard/parser.mly:1153-1166,1173-1192` turns a missing case default into `Reject "case-no-match"`.
   - `src/pascard/parser.mly:648-664,928-935` conflates declarations and assignments into `Bind`/`Let`.

   Minimal correction: freeze a normalized, located source tree in `V1_source`: source form, scoped binding IDs/classes, located expressions/calls, `Declare`, `Assign`, `Const`, lexical `Let`, `If` with optional else, `Case` with optional catch-all and case bindings, sequence order, functions, and terminals. Menhir/RD equivalence must cover this whole tree, not a flat fact list.

2. The RD requirement does not match the live parser and lacks a forced test seam.

   The work order says to use RD “located tokens” at `:119-122`, but RD has no located tokens:

   - `src/pascard/parse_rd.ml:50-90` removes comments, trims indentation, and retains only line number plus rewritten text.
   - `src/pascard/parse_rd.ml:1440-1470` returns plain strings with no columns.
   - `src/pascard/parse_rd.ml:1624-1625` silently skips unsupported pre-`begin` declarations.
   - RD defaults Wirth purpose to `Some Spending` at `:1664-1668`; Menhir preserves absent purpose as `None` through `parser.mly:62-83,496-523`.

   Also, `Parse.of_string` returns Menhir immediately on success (`parse.ml:248-250`), so comparing it with `menhir_*` does not exercise RD. Existing “parity” tests already make this false comparison at `test_pascard/test_pascard.ml:3056-3074,4919-4929`.

   Minimal correction: require offset-preserving RD tokens before trimming, define 1-based lines/0-based half-open columns, and add a forced RD admission seam for tests. Test full normalized equality on the common subset and exact located rejection elsewhere. State explicitly that no previously successful public RD-only parse may regress without breaking-change approval.

3. The opaque-interface rule is internally inconsistent.

   `WO-P0A...:72,99-101` requires abstract `V1_source.t` and says its interface exposes only P0-B/test accessors. Separate parser modules still need a construction API. OCaml has no package-private friend access.

   Minimal correction: permit immutable, invariant-preserving smart constructors in `V1_source.mli`, or expand the ACL for an explicitly designed construction module. Continue to forbid mutable/raw parser state.

   Also clarify exposure: `src/pascard/pascard.mli:169-173` manually limits `Pascard.Parse` to the old three functions and is outside P0-A’s ACL. Either define P0-A’s public seam as `Cabol_pascard.Parse`, with facade exposure owned by P0-B, or add the facade files to this ACL.

4. Span and binding conventions are incomplete.

   Default `ctx` has no source identifier token (`parser.mly:62-78`; RD `parse_rd.ml:1236-1240`), yet `WO-P0A...:110-112` requires an exact span for every binding. Wirth case bindings are projected as integers by current lowering (`lower.ml:558-576`), but the work order does not freeze that type fact. It also mentions only line-oriented `let x :=` at `WO-P0A...:139-141`, although token-leading `LET` inside Wirth compounds is lexical too.

   Minimal correction: define explicit versus implicit/synthetic origins, the span for implicit `ctx`, exact context-name/case convention, integer case-payload binding semantics, and state that every `LET` form remains immutable lexical binding.

5. Red/green evidence can false-green.

   Because the API does not exist, `WO-P0A...:155-159` permits the only captured red to be an unbound-module/value compile error. That does not demonstrate any required losslessness case. Comparing `admission.legacy_ast` to `Parse.of_string` after both use the same machinery is also tautological.

   Minimal correction: require both API-absence red and a compiling semantic-red run, then per-case green results. Freeze pre-change AST values and artifact hashes/bytes independently before implementation; do not accept mutual projections as compatibility evidence.

6. The acceptance commands miss committed defects and cannot prove the fixture frontier.

   - `WO-P0A...:216` uses bare `git diff --check`, which ignores committed changes after the required commit.
   - `:217-218` checks committed paths/logs but not tracked, staged, or unexpected untracked dirt.
   - `Makefile:148-153` exits on the first failing fixture, so `make check-pascard` cannot establish “13 pass / 3 fail” as required by `WO-P0A...:221-225`.

   Minimal correction: add `git diff --check BASE..HEAD`, assert no tracked or staged dirt, print and whitelist untracked manager files, assert committed paths against the ACL, and assert one focused commit. Keep `make check-pascard` as the first-failure probe, but add an exhaustive fixture loop that verifies exactly 13 passes and the exact three known failing paths.

Non-blocking wording correction: rename `checked_v1_source` at `WO-P0A...:76,85`. P0-A explicitly performs no semantic checking (`:68,145-150`); `lossless_v1_source` or `v1_source` avoids an overclaim.

The P0-A/P0-B/P0-C/P0-D ownership split and the prohibition on changing `Ast` or lowering are otherwise sound.
