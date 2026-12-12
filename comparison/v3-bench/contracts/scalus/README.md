# Scalus validators for v3-bench

Idiomatic Scalus (Scala 3.3.9, `org.scalus %% scalus % 1.5.0` + the
`scalus-plugin_3.3.9` compiler plugin): one `@Compile object ... extends
Validator` per workload with `FromData`/`ToData`-derived datum and redeemer
types matching the `../../vectors.py` wire ABI, TxInfo helpers
(`isSignedBy`, `findInputOrFail`, `findContinuingOutputOrFail`,
`findOutputsByCredential`, `validFromOrFail`/`validToOrFail`,
`Value.quantityOf`, `Value.hasOnly`). Sources:
`src/main/scala/v3bench/{Auction,Vesting,Escrow,Minting}.scala`;
`GenUplc.scala` renders `PlutusV3.compile(<validator>.validate).program.show`
with `Options.release` — except `valueBuiltins = false`: the battery's
Values carry explicit zero-amount ADA entries, which the CIP-153
`lookupCoin` builtin lowering rejects as non-canonical (every Close vector
faulted in the evaluator); the portable lowering tolerates them.

## Build

```bash
cd comparison/v3-bench/contracts/scalus
nix shell github:nixos/nixpkgs/9ba04bda9249d5d5e5238303c9755de5a49a79c5#jdk21 \
          github:nixos/nixpkgs/9ba04bda9249d5d5e5238303c9755de5a49a79c5#sbt \
  -c ./build.sh    # out/<workload>.uplc + .compile_seconds (3 cold runs each)
```

`run_bench.py` reads the textual UPLC from `out/` (override with
`SCALUS_OUT`); with no build output it reports Scalus `not-built` with
`BUILD_STATUS.txt`.
