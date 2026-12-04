# GEN-2 — user datum records, no frozen vault ABI

**Law (same as GEN-1):** the four languages are general. They must not
hardcode a specific contract’s datum layout (`beneficiary`/`custodian`/
`deadline`/`minimum` as compiler field indices, Constr 0/1 as compiler
tags).

GEN-1 lowered primitive **conjunctions** without English validator names.
GEN-2 lowers **datum fields** from a user-declared product, and **action
tags** from the source.

## Slice 2

1. Spending datum is Constr 0 `[f0; f1; …]` in **declared field order**.
2. `Datum.owner` / `datum.owner` / `WITH DATUM AS Box` / Horn field names
   resolve to that layout. Unknown fields fail closed.
3. Redeemer Constr tags come from the **user’s action type or source
   integers**, not a compiler table Claim=0 Cancel=1 (unless the source
   declared those tags).
4. Named FC05/FC06 matchers must not be the only way to read a datum
   product. Drop or demote remaining English field maps
   (`fc05_datum_index`, `datum.beneficiary` only, `claim_tag must be 0`).

Vault **examples** declare the four-field record in that order so existing
eval fixtures keep working. That is an example ABI, not compiler law.

## Lanes

| Lane | WO |
|------|----|
| PasCard | `WO-GEN2-PASCARD.md` |
| AdaBasic | `WO-GEN2-ADABASIC.md` |
| Karda | `WO-GEN2-KARDA.md` |
| CardaLog | `WO-GEN2-CARDALOG.md` |

No Co-authored-by. No push. ACL per lane. TDD −/+.

## Slice 2 landed (2026-09-10)

Integrated on `integration/four-language-completion-20260908`.

| Lane | What landed |
|------|-------------|
| PasCard | `type Name record … end;` owns Constr 0 indices. Missing record / unknown field is `PASC-P5-E023`. |
| AdaBasic | CONTEXT `WITH DATUM AS Record` already used declaration order; GEN-2 proves `TYPE Box` Owner/Unlock. |
| Karda | Any `datum.<field>` in signatories / validity; Constr 0 order is first unique use. |
| CardaLog | `claim_tag`/`cancel_tag` are source integers; datum indices follow the declared product arguments. |

Focused suites: PasCard `test_gen2_datum_records` + `test_family_datum_field_names` + `test_family_fc05_dispatch`; AdaBasic `test_gen2_datum_records`; Karda `test_gen2_datum_records`; CardaLog `test_gen2_datum_records`. GEN-1 suites still green.

Family PasCard FC01/FC05/FC06 ports now declare the record so the example ABI is source, not compiler law.

Not done: `--flagship` catalog; AdaBasic compile-contract still a multi-validator CLI; Karda `x: 1` still KARD-E2213; general IF/functions/Horn recursion.
