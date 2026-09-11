# WO GEN-9 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

`adabasic_main.ml` `usage` already says `compile FILE.abas` first and
later says `--validator NAME` is a source identifier. Four example lines
still list `--validator Vesting|Claim|Cancel|Authorize` as if they were
required factory shapes. That speech is the lie.

1. Keep `adabasic compile FILE.abas [-o OUT.uplc] …` as the first product
   line.
2. Rewrite `compile-contract` / `contract compile` usage examples so they
   use `--validator NAME` (or `VALIDATOR`), **not** Vesting/Claim/Cancel/
   Authorize as a closed enum. Drop the four factory example lines.
3. Keep the existing honest sentence: `--validator NAME` selects a
   VALIDATOR from the source; it is not a closed enum.
4. Do not change compile-contract runtime. Factory flags remain optional
   overlays (GEN-4/GEN-8). This slice is CLI **speech**.

## Tests

Dedicated dune stanza `test_gen9_cli_honesty` with
`ADABASIC_GEN9_CLI=%{dep:../../src/adabasic/adabasic_main.exe}`.

- − `adabasic help` / `--help` contains `compile FILE`; does **not**
  list `--validator Vesting` / `Claim` / `Cancel` / `Authorize` as
  compile-contract owners. The closed-enum lecture
  `must be Vesting, Claim, Cancel, or Authorize` must not appear in
  usage.
- + `adabasic compile FILE -o` of a GEN-1 CONST signer CONTRACT still
  emits UPLC (GEN-8).
- − garbage source compile exit ≠ 0; no UPLC.

Focused dune tests + commit.
