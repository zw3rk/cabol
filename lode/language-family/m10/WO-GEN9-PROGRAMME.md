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

| Lane | Owns |
|------|------|
| PasCard | usage/help already honest; characterization test |
| AdaBasic | `adabasic_main.ml` usage; compile-contract example lines |
| Karda | `karda_main.ml` usage; `karda_tooling.ml` plan/audit; `karda_cli_honesty.ml` |
| CardaLog | `cardalog_main.ml` usage; plan `--flagship` story |

ACL per lane. TDD −/+. No push. No Co-authored-by.
