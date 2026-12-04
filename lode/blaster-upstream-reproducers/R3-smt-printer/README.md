# R3: SMT printer emits unescaped non-ASCII bytes in a string literal (upstream Blaster reproducer)

## Symptom

`CabolBlaster/Theorems.lean:135:4` — the `blaster (timeout: 3)` call —
fails fast (Theorems build, rc=1, no Counterexample):

```
error: CabolBlaster/Theorems.lean:135:4: Unexpected smt error:
(error "line 1601 column 1835: unexpected character")
```

Reproduced under the merged lane-93 branch: `evidence.log` line 20,
Theorems phase 91 s wall, rc=1. Same site and solver error as r2/r3.

## Root cause

Visible in our own archived log (`evidence.log:368`): the dumped SMT
assertion contains an SMT string literal with raw non-ASCII bytes:

```
... (ByteString.mk ..."«Íï«Íï«Íï«Íï«Íï«Íï«Íï«Íï«Íï..."...)) ...
```

i.e. the OWNER-ADDRESS byte constant (generated
`project/CabolBlaster/Spec.lean:1547`, legal Lean):

```
Data.Constr 0 [Data.Constr 0 [Data.B { data := "\xAB\xCD\xEF...\x22" }],
  Data.Constr 1 []]
```

(28 bytes `\xAB\xCD\xEF` repeated + `\x22`). SMT-LIB string literals
admit only printable ASCII, hence the solver's `unexpected character`.
The Lean rendering is legal and is the same for every byte constant
(threshold-signatures uses the same bytes without hitting this), so the
defect is in Blaster's SMT printer. Cheap discriminators the author can
run: `BLASTER_LAKE_SMT_COMPAT=1` (the runner's "Patch Blaster's SMT
application translator" flag, `scripts/run_blaster_manifest.sh`) and a
fixture variant whose address bytes are all `< 0x80`.

## Minimal input

- `source.cabol` —
  `test/contracts/blaster_input_address_lovelace_predicate_accepts_theorem_test.cabol`.
- `project/` — the archived generated project (bounds in `manifest.json`:
  prep-fuel 10000, solver-timeout 3, maxHeartbeats 80000000).
- `input-address-lovelace.uplc` and the full failing log `evidence.log`.

## Exact command and wall-clock

```
cabol compile test/contracts/blaster_input_address_lovelace_predicate_accepts_theorem_test.cabol \
  -o proj.uplc --blaster proj \
  --blaster-prep-fuel 10000 --blaster-solver-timeout 3
scripts/run_blaster_manifest.sh proj \
  CabolBlaster.Prepared CabolBlaster.Obligations CabolBlaster.Theorems \
  CabolBlaster.Diagnostics
```

Bounds: per-module lake bound 1200 s (`BLASTER_LAKE_TIMEOUT_SECONDS=1200`).
Observed: Prepared + Obligations fast, Theorems fails fast at the
`blaster` call (91 s wall).

## Pins

PlutusCoreBlaster `0cc9b46`, CardanoLedgerApiBlaster `577e3eb`,
Lean-blaster `402f6d2` (`src/blaster_scaffold_internal.ml:6-13`; full
revs + vendor-tree sha256 in the R1 README). Lean toolchain
`leanprover/lean4:v4.24.0`. CABOL generator revision `b71fa12b8`
(keeps-hypotheses proof scripts; generator byte-identical to r4's
`9d9ebff80`, plus a pins-only re-pin for merged lane-92/95
sources/codegen).

## Status

Not filed upstream. Do not file anything upstream (user decision
2026-11-14: keep them local).
