# WORK ORDER — Step 4 Karda semantic + ABI + compile_auto

**Lane:** karda
**Cwd / branch:** controller supplies a fresh isolated worktree and pinned base at dispatch
**ACL (write only):** `src/karda/`, `test/karda/`, `examples/karda/`, and Karda family-port directories
**Test target:** `make test-karda`; `make test-family-portfolio`
**Order:** after reviewed FC04 and FC05/FC06 integration

## Goal

1. **Semantic + ABI gaps** (same IDs as other lanes): FC00 malformed ABI
   fail-closed; FC01/FC02/FC07 port (+ claim/refund) semantic accept cases.
2. **FL-W2-01/02/05/07:** `compile_auto` returns structured `compile_outcome`
   for controlled rejection. Delete span-from-message salvage and preserve
   honest Parser/Typing/Lowering origins. Malformed `ASSERT … IN SIGNERS` uses
   the unified vector diagnostic surface; table syntax stays retired.
3. Preserve the already reviewed true FC00 unconditional route and the general
   FC04 typed-mint route. Do not revive their old teaching shortcuts.

## Acceptance

1. Execute every applicable frozen semantic and ABI case for every Karda
   implementation from exact retained bytes; join expected values afterward.
2. The listed FC00/01/02/07 gaps close. FC01 `port` is a distinct program,
   artifact, and route identity.
3. Public `compile_auto` and `compile_located` return no artifact plus a native
   located diagnostic for controlled failures; no message parsing or invented
   `1:1` span remains. Update all callers for the clean API break.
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
