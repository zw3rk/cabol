# WORK ORDER — Step 4 CardaLog semantic + ABI repair

**Lane:** cardalog
**Cwd / branch:** controller supplies a fresh isolated worktree and pinned base at dispatch
**ACL (write only):** `src/cardalog/`, `test/cardalog/`, `examples/cardalog/`, and CardaLog family-port directories
**Test target:** `make test-cardalog`; `make test-family-portfolio`
**Order:** after reviewed FC05/FC06 integration

## Goal

Close recorded frozen semantic and ABI gaps for CardaLog (same case IDs as
evidence):

- FC00 malformed ABI fail-closed.
- FC01 claim/port/refund semantic accepts.
- FC02 port semantic accepts.
- FC07 port semantic accepts.

Complete FL-W2-03…06: `Surface.compile` returns `compile_outcome` for controlled
parse/type/route rejection. Remove exception-based control flow and any evidence
wrapper that invents `CLOG-CHECK` at `1:1`. Carry native Horn spans and honest
Parser/Typing/Lowering origins. A whitespace-only residual signer-count token
must return a located structured diagnostic. State FC04 Minting explicitly if
the surface supports it; otherwise record the accurate FL-W1-04 STATUS wording.

## Acceptance

1. Execute every applicable frozen semantic and ABI case for every CardaLog
   implementation from exact retained bytes; join expected values afterward.
2. The listed FC00/01/02/07 gaps close. FC01 `port` is a distinct program,
   artifact, and route identity.
3. Malformed typed, Horn, and residual sources return no artifact plus native
   codes, honest origins, and real primary spans. CLI stderr and library
   diagnostics agree. No controlled route raises `Invalid_argument`.
4. `timeout 1200 nix develop -c make test-cardalog`, portfolio, and focused
   exact-vector/diagnostic tests pass. Emit only temporary evidence and report
   its digest.
5. Small trailer-free commits; no controller evidence edits, merge, or push.
   Stop for GPT-5.6-sol xhigh review.

## Non-goals

- L4 emission
- Filename/vector selectors, expected-answer tables, or borrowed artifacts

## Handoff

Commit hash on `family/cardalog-dev`; honest residual blockers.
