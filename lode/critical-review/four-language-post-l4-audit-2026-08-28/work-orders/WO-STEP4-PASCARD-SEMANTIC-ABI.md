# WORK ORDER — Step 4 PasCard semantic + ABI repair

**Lane:** pascard
**Cwd / branch:** controller supplies a fresh isolated worktree and pinned base at dispatch; never touch the protected `cabol-pascard` WIP
**ACL (write only):** `src/pascard/`, `test/pascard/`, `examples/pascard/`, and PasCard family-port directories
**Test target:** `make test-pascard`; `make test-family-portfolio` (FC00/01/02/07 cells)
**Order:** after reviewed FC05/FC06 integration

## Goal

Close recorded frozen semantic and ABI gaps for PasCard family ports without
weakening the census oracle. Evidence currently shows:

- **FC00** `port`: ABI case `abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field` must **reject** (observed `validator-failure`, not accept).
- **FC01** `claim`, `port`, `refund`: semantic accept cases fail (`fc01-claim-accept`, payment/time noninterference, refund accepts).
- **FC02** `port`: semantic accept cases fail (`fc02-accept`, output/unused-context noninterference).
- **FC07** `port`: semantic accept cases fail (`fc07-accept`, wrong-redeemer, unrelated-txid noninterference).

Implement true frozen-policy behavior through the **public compile/eval route**
only. No expected-answer tables, host oracles, or scanner shortcuts.

## Acceptance

1. Execute every applicable frozen semantic and ABI case for every PasCard
   implementation from exact retained bytes; join expected values afterward.
2. The listed FC00/01/02/07 gaps close without weakening negatives. FC01
   `port` is a distinct program, artifact, and route identity.
3. Audit diagnostic origins; preserve PasCard's existing Parser/Typing/Lowering
   distinctions and located public-route failures.
4. Run focused exact-vector/public suites and `timeout 1200 nix develop -c
   make test-pascard`. Compare broad-gate failures with the pinned clean
   baseline; do not claim a pass when the unchanged baseline is red.
5. Emit only temporary evidence and report its digest. Preserve the protected
   WIP byte-for-byte. Small trailer-free commits; no merge or push. Stop for
   GPT-5.6-sol xhigh review.

## Non-goals

- L4 publication / `emit_l4_facts`
- Cost-driven lowering (FL-W3-01…06)
- Filename/vector selectors, expected-answer tables, or borrowed artifacts

## Handoff

Commit on `family/pascard-dev` with hash; note any remaining census blockers honestly.
