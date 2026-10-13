# Midnight native ZKIR work — current handoff

**Updated:** 2026-10-13. CABOL’s native direct-ZKIR backend is the default.
The route is CABOL source → execution IR → ZKIR → official serialization and
key generation → CABOL executor → Midnight proving and transaction SDKs.
Compact remains a reference compiler.

## Established deployments and qualification

- **G4, local devnet (2026-10-01):** native, compactc-free bulletin-board
deploy, post, rejection and clear cycle. See [G4 evidence](critical-review/midnight-direct-fullcycle-2026-10-01/EVIDENCE.md)
and [captured run artifacts](critical-review/midnight-direct-fullcycle-2026-10-01/captured/).
- **G5, public preprod (2026-10-02):** native, compactc-free full cycle at
blocks 2796106, 2796110 and 2796114. See [G5 evidence](critical-review/midnight-g5-preprod-direct-2026-10-02/EVIDENCE.md),
[exact deployed source](critical-review/midnight-g5-preprod-direct-2026-10-02/captured/privacy_bulletin_board.cabol)
and [captured run artifacts](critical-review/midnight-g5-preprod-direct-2026-10-02/captured/).
The G5 source is pinned to commit `c45461eae` and SHA-256
`cf03713dd50d196aac6dfbe90e47cf662dfcdb560e4122243a1304e30fea6ac2`.
- **R7, public preprod (2026-10-02):** native 512-unrolled contract deployed
at block 2800696; its first call was rejected by the proof server. See
[R7 evidence](critical-review/midnight-onchain-r7-native-2026-10-02/EVIDENCE.md).
- **Installed-product qualification (candidate `0658ea07d`, 2026-10-04):**
the installed workflow and 42-step local-devnet cycle passed at their recorded
source and tool pins. A later installed-product preprod gate remains
incomplete: wallet sync/funding readiness was not established. These are
separate results from the earlier G5 native deployment. See [product status](MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json)
and [remaining-gates record](midnight-product-work-orders/H-remaining-gates-current.json).

## Current map-emission continuation

The October 4–6 reverse-engineering work established the public transcript-op
and on-chain replay conventions. M1, M2a, M2b and the testable M3 scope landed.
The investigation disproved the supposed upstream `membershipProof` and
`selectedValueMembershipBinding` fields; map reads use transcript operations
and on-chain replay, like scalar reads. Do not retain the old phantom-field
blocker or invent a private map proof ABI. The [MRE dossier](critical-review/midnight-membership-reverse-eng-2026-10-04/DETERMINATION.md)
and [preserved public captures](critical-review/midnight-membership-reverse-eng-2026-10-04/captured/) contain the evidence.

Next, extend the Rust proof-adapter preimage transcript builder; resolve the
claimed cell-binding gap; capture an asymmetric key; and add the wide-value
builder check. Then complete M4 replay bundles/goldens and M5 completion gates
with the opt-in flag. DATA identity/transcript support remains open. These are
implementation tasks, not newly executed or qualified results. The exact work
order is [WO-MAP-EMISSION-E1-E6](critical-review/midnight-membership-reverse-eng-2026-10-04/WO-MAP-EMISSION-E1-E6.md).

## Version policy and research

CABOL’s deployed G5 route used ledger-v8 and serialized IR 2.0
(`CABOL_MIDNIGHT_IR_MINOR=0`). The pinned ZKIR toolchain is version 2.1.0;
keep the deployed ledger/tool pins unchanged. MinoCrab is a separate experimental Rust eDSL
whose inspected manifest uses ledger-v9 / ZKIR-v3. A future comparison should
compile one shared contract under matching versions before drawing conclusions.
Minokawa is the LFDT project hosting Compact. The dated [September 16 ZCode
research](critical-review/midnight-worktree-reconciliation-2026-10-13/references/zcode-2026-09-16/MIDNIGHT_FINDINGS.md)
is historical Minokawa/Compact context, not prior MinoCrab implementation.
