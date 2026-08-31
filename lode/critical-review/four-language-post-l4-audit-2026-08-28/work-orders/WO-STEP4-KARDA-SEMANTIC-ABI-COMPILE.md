# WORK ORDER — Step 4 Karda semantic + ABI + structured diagnostics

## Authority correction — 2026-08-31

The semantic and ABI part of this order is historical and already integrated.
The remaining dispatch scope is FL-W2-01/02/05/07 only. The live
`CHECKLIST.md` supersedes the earlier `compile_auto` type-break language below:

- preserve the exact installed `compile_auto` return and exception contract;
- make the existing additive `compile_located : compile_outcome` path natively
  structured from migration, syntax, typing, narrowing, script-argument,
  vector, residual, and lowering failures;
- delete `recover_line`, `recover_code`, and all other parsing of formatted
  exception text from `compile_located`;
- keep native filenames, half-open spans, stable codes, and honest
  Parser/Typing/Lowering origins;
- deprecate `compile_auto` for new diagnostic consumers without changing its
  installed type. A later type change or removal needs explicit user approval.

Do not redo the already integrated semantic/ABI work or modify protected audit
goldens in this continuation.

**Lane:** karda
**Cwd / branch:** controller supplies a fresh isolated worktree and pinned base at dispatch
**ACL (write only):** `src/karda/`, `test/karda/`, `examples/karda/`, and Karda family-port directories
**Test target:** `make test-karda`; `make test-family-portfolio`
**Order:** after reviewed FC04 and FC05/FC06 integration

## Goal

1. **Semantic + ABI gaps** (same IDs as other lanes): FC00 malformed ABI
   fail-closed; FC01/FC02/FC07 port (+ claim/refund) semantic accept cases.
2. **FL-W2-01/02/05/07:** `compile_located` returns structured
   `compile_outcome` failures without calling `compile_auto` for controlled
   rejection. Delete span-from-message salvage and preserve honest
   Parser/Typing/Lowering origins. Malformed `ASSERT … IN SIGNERS` uses the
   unified vector diagnostic surface; table syntax stays retired. Preserve
   `compile_auto` unchanged for installed callers.
3. Preserve the already reviewed true FC00 unconditional route and the general
   FC04 typed-mint route. Do not revive their old teaching shortcuts.

## Acceptance

1. Execute every applicable frozen semantic and ABI case for every Karda
   implementation from exact retained bytes; join expected values afterward.
2. The listed FC00/01/02/07 gaps close. FC01 `port` is a distinct program,
   artifact, and route identity.
3. Public `compile_located` returns no artifact plus a native located
   diagnostic for controlled failures; no message parsing or invented `1:1`
   span remains. Existing `compile_auto` callers and its installed type keep
   their established exception contract.
4. `timeout 1200 nix develop -c make test-karda`, portfolio, and focused
   exact-vector/diagnostic tests pass. Emit only temporary evidence and report
   its digest.
5. Small trailer-free commits; no controller evidence edits, merge, or push.
   Stop for GPT-5.6-sol xhigh review.

## Non-goals

- L4 / emit_l4_facts
- Cost optimization
- Filename/vector selectors, expected-answer tables, or borrowed artifacts

## Handoff

Commit hash; list any remaining census blockers.
