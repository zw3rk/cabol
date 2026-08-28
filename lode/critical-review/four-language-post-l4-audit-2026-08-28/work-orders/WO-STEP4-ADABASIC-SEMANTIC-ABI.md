# WORK ORDER — Step 4 AdaBasic semantic + ABI repair

**Lane:** adabasic
**Cwd / branch:** controller supplies a fresh isolated worktree and pinned base at dispatch
**ACL (write only):** `src/adabasic/`, `test/adabasic/`, `examples/adabasic/`, and AdaBasic family-port directories
**Test target:** `make test-adabasic`; `make test-family-portfolio` (FC00/01/02/07 cells)
**Order:** after reviewed FC05/FC06 integration

## Goal

Close every remaining frozen semantic and ABI gap for AdaBasic family ports:

- FC00 malformed ABI fail-closed on `abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field`.
- FC01 claim/port/refund semantic accept cases.
- FC02 port semantic accept cases.
- FC07 port semantic accept cases.

Fix AdaBasic checker/semantic diagnostic origins that are mislabeled Parser.
Keep true parse failures as Parser. If the FC04 surface has an explicit purpose
declaration, state Minting; otherwise add the accurate existing STATUS wording
required by FL-W1-04.

## Acceptance

1. Execute every applicable frozen semantic and ABI case for every AdaBasic
   implementation from the exact retained bytes. Expected values are joined
   only after observation.
2. The listed FC00/01/02/07 gaps close without changing frozen expectations.
3. FC01 `port` is an honest distinct program and artifact, not claim bytecode
   reuse or borrowed route identity.
4. Controlled checker failure returns no artifact, a located diagnostic, and
   a non-Parser origin; parser probes remain Parser and Located.
5. `timeout 1200 nix develop -c make test-adabasic`, portfolio, and focused
   exact-vector tests pass. Emit only temporary evidence and report its digest.
6. Small trailer-free commits; no controller evidence edits, merge, or push.
   Stop for GPT-5.6-sol xhigh review.

## Non-goals

- Controller manifest edits (controller merges after review)
- L4 emission / synthetic publication facts
- Filename/vector selectors, expected-answer tables, or borrowed artifacts

## Handoff

Commit hash on `family/adabasic-dev`; honest note if any gate remains blocked.
