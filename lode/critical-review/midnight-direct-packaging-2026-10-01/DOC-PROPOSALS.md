# DOC-PROPOSALS — Lane X (controller applies; lane must not edit the targets directly)

## P1. `lode/CURRENT-LIMITATIONS.md` §2 — close the Lane D/X residual

**Before** (end of §2, "Remaining backend gap for Lane D/X: no OCaml
bzkir serializer + `binaryZkirOutputPolicy` expects the keygen tool to
write `.bzkir` while the real CLI writes keys only."):

**After** (append to §2, keep the deviation sentence):

> Remaining backend gap for Lane D/X: ~~no OCaml bzkir serializer +
> `binaryZkirOutputPolicy` expects the keygen tool to write `.bzkir`
> while the real CLI writes keys only~~ **CLOSED 2026-10-01 by Lane X
> (dossier `lode/critical-review/midnight-direct-packaging-2026-10-01/`):**
> OCaml JSON→bzkir serializer shipped byte-equal to the deployed-line JS
> `jsonIrToBinary` (11 golden circuits + synthetic vectors, both IR
> minors, fail-closed outside the covered subset); policy honest —
> serializer writes `<circuit>.bzkir` before tool invocation, `zkir
> compile` reads the binary and writes keys only (`requiredOutputs`
> `[prover-key, verifier-key]`, `serializerOwnedOutputs` `[binary-zkir]`).

No other CURRENT-LIMITATIONS section changes: §1 (MZK-K), §6 (R7 loops),
§7 (carve-outs) stay open and are cited verbatim by the new
`official-direct-zkir` availability diagnostic as the supported-subset
boundary.

Observed, not Lane X scope (no edit proposed): §0 still says the
direct-ZKIR route "has no submission path" — G4 (`3c6f8ea71`, dossier
`midnight-direct-fullcycle-2026-10-01/`) demonstrated the compactc-free
on-chain cycle after §0 was last touched.

## P2. `lode/STATE.md` — record Lane X in the direct-deploy paragraph

**Before** (end of the G4 sentence): "Controller hard-verified proof
bytes, run-log rows, digests, and docker cleanup. Next: Lane X
(packaging/policy) and Lane V (parity) → G5 Preprod."

**After**: "Controller hard-verified proof bytes, run-log rows, digests,
and docker cleanup. Lane X (2026-10-01, dossier
`midnight-direct-packaging-2026-10-01/`): OCaml bzkir serializer
byte-equal to `jsonIrToBinary`; honest serializer/tool output split;
backend emits the midnight-js-consumable package (generated
`contract/index.js` + `zkir/` + `keys/` + CABOL-valued
`compiler/contract-info.json`), smoke-loaded through real compact-js
machinery GREEN A–D against the package's own real keys; and
`official-direct-zkir` promoted to selectable (controller-approved;
default stays `compact-managed-zkir`; fail-closed per-compile gate
unchanged; supported subset = transcript-path circuits proven through
proof-server 8.0.3, legacy carve-outs per CURRENT-LIMITATIONS §7, MZK-K
+ R7 loops open). Suite 718/718 OK under both default (1472 s) and
`CABOL_MIDNIGHT_IR_MINOR=0` (1628 s), test-31 green in-run. Next:
Lane V (parity) → G5 Preprod."

## P3. `lode/STATE.md` — artifact names list

**Before:** `contract.proof-artifacts.json`,
`contract.midnight-artifacts.json`.

**After:** append `contract/index.js`, `compiler/contract-info.json`,
`zkir/<circuit>.bzkir`, `keys/<circuit>.{prover,verifier}` (emitted per
compile by the Lane X packager; key/zkir rows honestly absent when the
lifecycle did not produce them).
