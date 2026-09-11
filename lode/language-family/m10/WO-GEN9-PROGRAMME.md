# GEN-9 — CLI honesty: catalogs are not advertised as compile owners

**Law (same as GEN-1–GEN-8):** the four languages are general. Public
`compile FILE` owns lowering. A named flagship is an example, not a
compiler switch.

GEN-8 made `--flagship compile` use the general path. GEN-8 **did not**
change `--help`, `plan`, `eval`/`cost` honesty, or AdaBasic
`compile-contract` usage examples. Those still **advertise** a catalog.

## Slice 9

1. **`compile --help` / usage strings**
   - CardaLog: `compile FILE [-o OUT]` is the product line.
     `[--flagship fc01|fc03|fc05]` is omitted, or marked
     `ignored for lowering` / `optional catalog overlay (not required)`.
   - Karda: same for `karda compile FILE`. Drop or demote the second
     usage block that lists `--flagship fc05` with four factory PKHs as
     if they were the compile owner.
   - AdaBasic: `adabasic compile FILE.abas -o OUT` stays first.
     `compile-contract` examples must not list
     `--validator Vesting|Claim|Cancel|Authorize` as required factory
     shapes. Point at `--validator NAME` as a **source identifier**
     (already true in a later usage sentence — the four factory lines
     contradict it).
   - PasCard: already has no `--flagship`. Keep `compile FILE` as the
     only compile story.

2. **`plan` / `audit-normalize`**
   - Karda `plan` / `audit-normalize` still **require** `--flagship`
     (`karda_tooling.ml` “missing required option --flagship”).
   - CardaLog `plan FILE [--flagship …]` still advertises the catalog.
   - GEN-9: these commands either run the **general** compile/plan
     path without `--flagship`, or they are clearly **catalog checks**
     (`plan --flagship fc01` means “diff against the FC01 example”,
     not “this is how you compile”). They must not be the only way to
     plan a GEN-1 signer source.

3. **eval / cost honesty**
   - `karda_cli_honesty.ml` still says canonical FC05 eval/cost
     **requires** `--flagship fc05` with the full specialization group.
   - GEN-9: eval/cost of a source that `compile FILE` accepts must not
     demand `--flagship`. Teaching fixtures come from the source, not
     from factory flags.

4. Named FC05/FC06 **matchers in the compiler** stay as fallbacks
   (not this slice to delete them). This slice is CLI *speech*.

Fail closed on parse/IO. Do not change tests to match a lying usage
string. Tests: CLI `--help` / usage must contain `compile FILE` and
must not claim `--flagship` is required for compile.

## Lanes

| Lane | WO | Owns |
|------|----|------|
| PasCard | `WO-GEN9-PASCARD.md` | usage/help already honest; characterization test |
| AdaBasic | `WO-GEN9-ADABASIC.md` | `adabasic_main.ml` usage; compile-contract example lines |
| Karda | `WO-GEN9-KARDA.md` | `karda_main.ml` usage; plan/audit without `--flagship`; `karda_cli_honesty.ml` |
| CardaLog | `WO-GEN9-CARDALOG.md` | `cardalog_main.ml` usage; plan `--flagship` story |

ACL per lane. TDD −/+. No push. No Co-authored-by.

## Slice 9 landed (2026-09-12)

Integrated on `integration/four-language-completion-20260908`.

| Lane | What landed |
|------|-------------|
| PasCard | Characterization: `pascard help` has `compile FILE`, no `--flagship`. |
| AdaBasic | Usage uses `--validator NAME`. Four Vesting/Claim/Cancel/Authorize factory example lines removed. |
| Karda | `plan FILE` / `audit-normalize FILE` without `--flagship` use `compile_auto` (`route=general`). `classify_route` of Fc01/Fc05 without a spec is `Teaching_vector`. Catalog `Karda_tooling.parse_args` still requires `--flagship`. |
| CardaLog | Product compile/plan lines omit `--flagship`; help marks it optional catalog overlay, ignored for lowering. |

Focused suites: `test_gen9_cli_honesty` on all four lanes.

Not done: CONTEXT minting / typed purpose (GEN-10); bounded extra Horn (GEN-11). `cardalog plan FILE` of a GEN-1 payee/ok source still fail-closes `CLOG-LC2-E-SHAPE` (bounded-auth planner, not a missing-flagship error).
