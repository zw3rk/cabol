# M2 Slice 4 — KERN-003 V3 entry wrapper sketch (extract, don't rewrite)

## Goal
Begin extracting Plutus V3 script-context / purpose decoding surface into `cabol.kernel` as a **thin documented module** that either:
- wraps existing `Cabol_common.Plutus_v3` indices/helpers, or
- re-exports a minimal purpose + field-access API with fixtures

Do **not** rewrite the full transform_v3 pipeline. Prefer wrap + pin one fixture shape.

## Read
- src/common for Plutus_v3 module
- src/cps/transform_v3_helpers.ml (skim)
- INVENTORY.md KERN-003 rows

## Deliver
1. `src/kernel/script_context.ml` + `.mli` — purpose type (Spending | Minting | … stubs), and at least spending-related accessors as stubs or thin wrappers
2. Document which indices map to which fields (comment or SCRIPT-CONTEXT.md short note)
3. 2+ unit tests (construction / purpose tag)
4. make build + test-kernel green
5. PROGRESS + commit

If full extract is too large: land **types + stubs + pin note** only; mark partial in PROGRESS.

No codegen changes to CABOL transform yet (that is a later migration PR).
