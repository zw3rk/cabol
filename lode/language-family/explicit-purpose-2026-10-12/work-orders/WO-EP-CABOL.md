# WORK ORDER — EP-CABOL (explicit script purpose)

Decision: `../DECISION.md` (binding; read it first, including "Rules for
every lane"). Worktree `/Users/angerman/Projects/zw3rk/cabol-ep-cabol`,
branch `family/ep-cabol`. Applies to `COMPILER-TARGET. CARDANO-UPLC-V3.`
only; the Midnight target has no script purpose.

## Mission

Make CABOL state its purpose in words, and stop assuming spending.

1. **Named purpose.** `SCRIPT-PURPOSE. <P>.` is required whenever the program
   has a script context (a `LINKAGE` context record, or
   `PROCEDURE DIVISION USING`). A context without the paragraph is a located
   compile error. Remove the default at `src/parser/parser.mly:432-437`.
2. **Named tag.** On the script-info group of the locked linkage, the tag is
   a purpose word: `USAGE DATA TAG SPENDING` (also `MINTING`, `REWARDING`,
   `CERTIFYING`, `VOTING`, `PROPOSING`). The paragraph and the tag must
   agree; a mismatch is a located error at the tag. A number on that group is
   refused with a message that names the word to write. Tags on every other
   group stay numbers.
3. **Any purpose (R2).** `SCRIPT-PURPOSE. ANY.` with an untagged script-info
   item (`02 SCRIPT-INFO USAGE DATA.`). The preamble decodes `TxInfo` and the
   redeemer and applies no purpose check. Purpose-specific names
   (`CURRENT-POLICY-ID`, `CURRENT-CERTIFICATE`, the datum, own-script probes)
   are refused with a located error unless they sit inside an
   `EVALUATE MATCHING` arm on the script-info item.
4. **No purpose (R1).** No paragraph and no context: `PROCEDURE DIVISION.`
   without `USING`, no `LINKAGE` context record. Any ledger read
   (`VALIDATE SIGNATURE`, `CALL "tx-valid-from"`, `CURRENT-*`, a `LINKAGE`
   field) is a located error. The compiled script ignores its argument.

## Where the code is

- Paragraph grammar and default: `src/parser/parser.mly:432-437`, `:466-472`.
- The tag clauses are checked for spelling and dropped today:
  `src/parser/parser.mly:667-676` and `:938-952`. The compiler must now keep
  the script-info tag.
- Purpose type: `src/common/ast.mli:437-443` (controller-owned; request the
  change: add an any-purpose value and make the purpose optional).
- Preamble per purpose: `src/cps/transform.ml:5421` onward. The purpose is
  read at `:6288` and `:6320`.
- Wrong-purpose refusals from wave 1: `src/cps/transform.ml:3147-3163`.

## Files to migrate

- Add the paragraph to the 187 files without one (154 corpus, 26
  `test/contracts`, 7 `test/family`). Take the purpose from the script-info
  tag where the file has one. 25 corpus files declare minting, rewarding,
  voting or proposing by tag; they are compiled as spending today.
- Replace the number by the purpose word on every script-info tag.
- `test/contracts/always_accept.cabol` and `test/family/cabol/c00_always_accept.cabol`
  become R1 programs if they read nothing; otherwise they get the paragraph.
- **Do not edit `test/family/locked_fc01/family_vesting_claim.cabol`.** The
  controller regenerates it from the Phase 8 authority and updates the pins.
  Report the exact new text you need.

## Tests

- Paragraph missing with a context: located error. Paragraph present: compiles.
- Tag word against paragraph: agree, disagree, number on the script-info group.
- `CU-201-nft-mint.cabol` with `SCRIPT-PURPOSE. MINTING.` and `TAG MINTING`
  no longer fails with "SPENDING ScriptInfo carries no policy id".
- R1 and R2 scripts accept under all six purposes; R1 with a ledger read and
  R2 with an unnarrowed purpose-specific read are refused.
- The pluc integration suite and the golden files still pass; list every
  golden that changes and why.

## Write list

`src/parser/`, `src/cps/`, `src/validation/`, `src/lsp/` (pattern matches on
the purpose type), `test/` files for CABOL, `examples/**/*.cabol`,
`../lanes/EP-CABOL-REPORT.md`.

## Done when

The four forms behave as above, no CABOL source compiles with an assumed
purpose, the 186 migrated files parse, and the report lists the files
changed, the fixture text for the controller, and the register amendment
proposed for `sections/cabol.md:67-79`.
