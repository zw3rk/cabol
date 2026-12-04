# GEN-8 — `--flagship` compile uses the general path

**Law (same as GEN-1–GEN-7):** the four languages are general, scoped to
smart-contract work. They must not hardcode a specific contract.

GEN-4 made `compile FILE` the product owner; `--flagship` remained an
optional overlay. GEN-8: that overlay **must not be a second lowerer**.
`compile FILE --flagship …` compiles via the same general path as
`compile FILE`. It must not refuse a source solely because it is not
the retained canonical fixture.

## Slice 8

1. CardaLog `cardalog compile FILE --flagship fc01` of a GEN-1 `payee`/`ok`
   signer source **succeeds** via Surface / family_ports. Stop pinning
   `--flagship` to exact canonical bytes (`compile_flagship` /
   `canonical-source mismatch`). `--flagship` may remain as a flag that
   is ignored for lowering, or as a non-fatal advisory. Parse errors
   still fail-close.
2. Karda `karda compile FILE --flagship fc05` always uses `compile_auto`
   (already true without factory flags). **Do not** take `Fc05_live`
   specialization as the compile owner even when all four factory flags
   are present if the source already states the policy. Factory flags
   that contradict the source fail-close. Unknown `--flagship` still
   errors.
3. AdaBasic: CLI `adabasic compile FILE -o` of a GEN-1 CONST signer
   source is the product (dune setenv). `compile-contract --validator Claim`
   must not be required. Factory flags on compile-contract remain
   optional overlays (GEN-4).
4. PasCard has no `--flagship` compile flag. Prove CLI
   `pascard compile FILE -o` equals `Pascard.compile_source` for a GEN-6
   sha256 (or GEN-5 minting) source.

Not this slice: deleting the flags from `--help` (may keep the token).
Full Horn SLD remains later.

## Lanes

| Lane | WO |
|------|----|
| PasCard | `WO-GEN8-PASCARD.md` |
| AdaBasic | `WO-GEN8-ADABASIC.md` |
| Karda | `WO-GEN8-KARDA.md` |
| CardaLog | `WO-GEN8-CARDALOG.md` |

No Co-authored-by. No push. ACL per lane. TDD −/+.

## Slice 8 landed (2026-09-10)

Integrated on `integration/four-language-completion-20260908`.

| Lane | What landed |
|------|-------------|
| PasCard | CLI `pascard compile FILE -o` matches `compile_source`. No `--flagship`. |
| AdaBasic | CLI `adabasic compile FILE -o` is the product. `--validator Claim` on Main is missing-validator, not a factory lecture. |
| Karda | `--flagship fc05` always uses `compile_auto`, including with factory flags. Signer-only is not stolen as a vault. |
| CardaLog | CLI `--flagship fc01` uses the general path. No `canonical-source mismatch` for payee/ok. |

Focused suites: `test_gen8_flagship_general` on all four lanes.

Not done: deleting `--flagship` tokens from `--help`; full Horn SLD.
