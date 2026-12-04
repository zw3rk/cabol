# WO GEN-1 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

`Basic_core_residual.try_compile` already lowers a REQUIRE list without
reading contract/validator names. GEN-1 makes that the public owner.

1. A CONTRACT whose validator is **not** named Claim/Cancel/Vesting/
   Authorize must compile via `compile_source` when the body is enrolled
   primitives (e.g. `VALIDATOR Main SPENDING` + `REQUIRE TRANSACTION_SIGNED_BY`
   + `ACCEPT`).
2. `compile-contract --validator` must mean “the validator of this
   spelling in the source”, not a closed enum of four products.
   Unknown spelling → error because it is not in the source.
3. Do not require `contract.name = RecoveryVault` / `Fc01Vesting` /
   `MultisigThreshold` as a compiler switch. Those names may appear in
   examples.
4. CLI `--beneficiary-hex` etc. must not bake policy when the source
   already states the CONST/parameter. If both exist they must match;
   source wins as the program.

## Tests

- − `CONTRACT AnyName` / `VALIDATOR Main SPENDING` / signer REQUIRE /
  ACCEPT → `compile_source` artifacts, not `ABAS-E2401` and not a vault
  factory.
- − `--validator Steal` on a source whose validator is `Main` errors as
  missing validator, not “must be Vesting, Claim, Cancel, or Authorize”
  as the only story (the closed product enum must not be the language).
- + existing identity `Claim`/`Cancel` example names still compile.
- Keep enrolled S=8 tests green.

Focused dune tests + commit.
