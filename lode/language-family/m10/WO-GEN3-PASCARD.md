# WO GEN-3 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

1. `type Action = (Go, Stop, Wait)` with three `SignedBy`+`accept` arms
   must compile through `Pascard.compile_source`. Dispatch on constructor
   tags 0/1/2. `try_general_case_fragment` already takes `arms <> []` —
   **prove** three arms; if a two-arm-only gate remains on the public
   path, remove it. Family FC05/FC06 two-arm examples stay.
2. Integer (or PosixTime/Lovelace) **const** used as a validity or paid
   minimum operand must resolve like a literal:
   `const Floor: Integer = 1000;` +
   `require Context.Validity.StartsAtOrAfter(Floor);`
   Today `v2_parse_const` / `expect_int_operand` only admit Integer
   literals and `Datum.<field>`. Add scalar integer consts. PKH consts
   already exist; keep them.
3. Default case arm still fail-closes (PASC-P5-E020) unless this slice
   already documents reject-only default — do not silently accept.
4. Unsupported require in a third arm still fail-closes (PASC-P5-E022).

## Tests

- − three SignedBy+accept arms (Go/Stop/Wait) compile; eval accepts the
  matching Constr tag and matching signer; other tags/signers reject.
- + `const Floor: Integer = 1000` + StartsAtOrAfter(Floor) + SignedBy(const PKH)
  compiles; eval uses that integer (early time rejects).
- + two-arm vault record example still compiles.
- − `const Floor` used as a signer, or an unknown const name, fail-closes.

Focused dune tests + commit.
