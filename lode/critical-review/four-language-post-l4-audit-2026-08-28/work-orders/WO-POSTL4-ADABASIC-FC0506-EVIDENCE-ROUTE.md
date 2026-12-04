# WORK ORDER — AdaBasic FC05/FC06 public evidence-route remediation

**Lane:** AdaBasic, in a fresh isolated FE worktree
**Controller base for dispatch:** `cad86352cd8c9f539b420f7ecfdc8b05e4acda52`
or a later controller head that contains this work order but does not merge the
incomplete canonical-corpus candidate
**Canonical V3 fixture oracle:** commit
`239bfc9085b265db0684f979c8231f620ab69c15`, read-only
**Do not base on, merge, cherry-pick, or edit:**
`controller/canonical-v3-corpus` / `59297889729eada71ec8d378be28f681a2732744`

## Goal

Make the three retained AdaBasic support sources compile honestly through the
same public source route used by `test/family/emit_cell_evidence.exe`:

- `examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas`
- `examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas`
- `examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas`

Do not weaken the combined action-dispatch law. The enrolled qualification
artifacts remain:

- `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas`
- `examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas`

The evidence emitter reports only `contract/language`, not the source path.
Its third message, `FC06-htlc-hashlock/AdaBasic does not compile`, is from
`refund.abas`. It is **not** from `port.abas`. Keep this distinction explicit
in tests and the handoff.

## Verified RED boundary

The following result is byte-for-byte the same on current controller baseline
`cad86352c` and canonical candidate `592978897`. The AdaBasic compiler, tests,
and five relevant source files have no diff between those commits.

```text
FC05-vault-claim-cancel/AdaBasic does not compile
FC05-vault-claim-cancel/AdaBasic does not compile
FC06-htlc-hashlock/AdaBasic does not compile
```

Exact aggregate command and result:

```sh
nix develop -c timeout 1200 dune exec \
  test/family/emit_cell_evidence.exe -- /tmp/adabasic-cell-evidence.json
# exit 1; no output file is accepted as evidence
```

Exact native source-route results:

| Source | `adabasic parse` | `adabasic check` | `adabasic compile` / `Surface.parse_and_compile` |
|---|---:|---:|---|
| FC05 `cancel.abas` | 0 | 0 | exit 1 / no artifact; `<input>:5:1: error: [ABAS-LOWER] [ABAS-E2401] checked validator body has no supported AdaBasic lowering` |
| FC05 `claim.abas` | 0 | 0 | exit 1 / no artifact; `<input>:7:1: error: [ABAS-LOWER] [ABAS-E2401] checked validator body has no supported AdaBasic lowering` |
| FC05 `port.abas` | 0 | 0 | artifact |
| FC06 `port.abas` | 0 | 0 | artifact |
| FC06 `refund.abas` | 0 | 0 | exit 1 / no artifact; `<input>:6:1: error: [ABAS-LOWER] [ABAS-E2401] checked validator body has no supported AdaBasic lowering` |

The public CLI prints the real path instead of `<input>` but otherwise returns
the same code, phase, location, and message. Reproduce the three precise
failures before editing:

```sh
nix develop -c timeout 300 dune exec -- adabasic compile \
  examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas \
  -o /tmp/fc05-cancel-red.uplc
nix develop -c timeout 300 dune exec -- adabasic compile \
  examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas \
  -o /tmp/fc05-claim-red.uplc
nix develop -c timeout 300 dune exec -- adabasic compile \
  examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas \
  -o /tmp/fc06-refund-red.uplc
# each exits 1 with ABAS-LOWER / ABAS-E2401 at 5:1, 7:1, and 6:1
```

This is a **checked-AST lowering coverage defect**. It is not a lexer, parser,
or checker defect: all three sources parse and check. It is not a runtime or
Plutus V3 ABI defect: no artifact exists, so evaluation is never reached.
`compile_structural_validator` currently accepts only a very small body shape;
it does not lower these checked parameter references, the FC05 output loop, or
the FC06 two-`REQUIRE` body. Do not move the failure to another phase.

The combined ports already reach lowering and runtime. With the exact
canonical V3 fixture below, this command passes 9/9 OUnit tests, including all
13 FC05 semantic + 6 FC05 ABI and 17 FC06 semantic + 6 FC06 ABI cases:

```sh
nix develop -c env ADABASIC_FROZEN_SEMANTIC="$canonical_fixture" \
  timeout 1200 dune exec \
  test/adabasic/test_contract_context_fc0506.exe -- -runner sequential
# exit 0; Ran: 9 tests; OK
```

## Write ACL

The lane may write only:

- `src/adabasic/**`
- `test/adabasic/**`
- the three support-source paths named in the Goal, and only if a source edit
  is necessary for an honest implementation

The two combined `port.abas` files are read-only no-churn controls. All
controller, kernel, ledger, family-harness, frozen-data, generated-evidence,
generated-document, and other-language paths are read-only. In particular,
do not edit:

- `test/family/**`
- `scripts/test/family/**`
- `lode/critical-review/**`
- `src/kernel/**`, `test/kernel/**`, or `test/test_ledger_v3.ml`
- any `src`, `test`, or `examples` path for PasCard, Karda, or CardaLog

If an honest fix needs a controller/harness change, stop and report the exact
need. Do not cross the ACL.

## Exact canonical V3 input bytes

Use the exact file object from `239bfc908`; do not regenerate or transcribe its
`input` arrays:

```sh
canonical_dir=$(mktemp -d)
canonical_fixture="$canonical_dir/frozen_semantic_cases.json"
git show \
  239bfc9085b265db0684f979c8231f620ab69c15:test/family/frozen_semantic_cases.json \
  >"$canonical_fixture"
test "$(wc -c <"$canonical_fixture" | tr -d ' ')" = 159494
test "$(shasum -a 256 "$canonical_fixture" | awk '{print $1}')" = \
  056952f39b7f264726504237a61ff1ac4e962aa0cc231420698ca98683c5d722
```

The file has schema `cabol.family.frozen-cases/1`, 77 semantic cases, 54 ABI
cases, and semantic root
`1afb71b30db7b7d7ec21019e5341c2d9abd1289b07f8cb6db91982a7aba94db6`.
For this lane, exact scope is 13 + 6 FC05 cases and 17 + 6 FC06 cases.

Canonical Spending `ScriptInfo` is
`Constr 1 [TxOutRef; Maybe Datum]`, with `Just = Constr 0 [x]` and
`Nothing = Constr 1 []`. FC05 action bytes are Claim `Constr 0 []` and Cancel
`Constr 1 []`. FC06 action bytes are Claim `Constr 0 [preimage]`, Refund
`Constr 1 []`, and the unknown action rejects. Lower interval closure is
`True = Constr 1`; upper interval closure remains `False = Constr 0`.
Canonical `OutputDatum` tags are no datum 0, datum hash 1, inline datum 2.
Optional staking credential, reference script, and treasury absence use
`Nothing = Constr 1 []`.

The raw `input` arrays in the pinned file are the authority. These retained
hashes are a second identity check, not permission to reconstruct different
bytes:

| Case | Expected | `input_sha256` |
|---|---|---|
| `fc05-claim-accept` | success-unit | `22d0777f3e35d8f4803964d7f980cfc4857665049c14b110c9c28030f24d6bbc` |
| `fc05-claim-wrong-signer` | validator-failure | `0f6cc1b293235a068d15bb69debfd2d9abcc93ad85b7055690e11af1f1f113a6` |
| `fc05-claim-early` | validator-failure | `5081113b9878f550894f7ba6732d0e3ce6ec92d9b472aafb8d11a790b39e0b14` |
| `fc05-claim-underpayment` | validator-failure | `ca723e14c60a4607f51f50b0de30d2cca7f4c3b65b73b23b538811dfeededb79` |
| `fc05-cancel-accept` | success-unit | `f048ba827e723cfe18c6174e0519fbfac8f0c5abf66ce1f250844f403f597a4c` |
| `fc05-cancel-wrong-custodian` | validator-failure | `48393f52cb35085d25848404747db2ec5717c917fd77f082e593237971f0b8c2` |
| `fc05-unknown` | validator-failure | `300d41101a34f99aba97f0677ef319c426a4f7167015e98c6fdf7f850cc939bb` |
| `fc05-claim-wrong-arity` | validator-failure | `b6296bfe5fc3ed343a837597bece267d011a32e284ae4606b9f926b63af4d7f4` |
| `fc05-cancel-wrong-arity` | validator-failure | `e3b1924c34b1fde950fec88e994d1ba9c43a731e888a016eab5144289207d1f1` |
| `fc05-claim-fee-noninterference` | success-unit | `0914da6b815d84d3a04268aca39f2f8c516cf543ecd4192a8f6839cbfa14c338` |
| `fc05-cancel-fee-noninterference` | success-unit | `b4924e0cc4f872b4a46e2819871c0635e1519b1c1f6d97f891c7dfa47907f687` |
| `fc05-cancel-payment-noninterference` | success-unit | `f546a1375686ae2dd8100cafc686d054bb3fbdca74b13494fa2e03daf6e19e01` |
| `fc05-cancel-time-noninterference` | success-unit | `7674a3e9e6d87162175e0b806769881c857192eb27adbc01fb2f4680a3865596` |
| `fc06-claim-accept` | success-unit | `596885f35d434eea78b70616beab6635fd63eaef18b8a41dd85cf83aa160e6ff` |
| `fc06-unknown-action` | validator-failure | `8c5017761ba86fe5e849a6caa31f6ce87d8274f6cf094f6e4f205f449f332ebe` |
| `fc06-wrong-preimage` | validator-failure | `6e143ec5455b8f273f1a9f116e47e3d174ad593f460095707844eb83fc5f51a9` |
| `fc06-empty-preimage` | validator-failure | `8aeebb6847a51cc8aed4d04e72d8b51a792602631def59fcdf5a59171cba9085` |
| `fc06-wrong-hash` | validator-failure | `898fa314472c6b7abe01c2156301a6aa7cc545b114a64858239d47fd7bf47833` |
| `fc06-missing-buyer` | validator-failure | `2e0de9ad17224ec9c19df2089668c90aa685b319a4fd8ec100ffd6f4bb572e3c` |
| `fc06-wrong-buyer` | validator-failure | `d68f2dfb6d5e0192751ea384ba3d8b23e5fbd3742ea2152a335ab51ecdb0572e` |
| `fc06-datum-wrong-arity` | validator-failure | `26996e9cccfe7b4392115af4c2f67e9f82d4ee7cdbcd1105d8c7a7081df3a012` |
| `fc06-claim-redeemer-wrong-arity` | validator-failure | `3532bec5dd43c3c23acfb7cb0c11f3c99c388229c244f1201f44c682eb8eaa92` |
| `fc06-refund-accept` | success-unit | `7a46f5bcf119bdf922e3aad4e12d8115b15e95d6ca596d430f8898ab026f1341` |
| `fc06-refund-lower-equal` | validator-failure | `39b6dadebaedab6b3910d55e392a555c1dbf1b0c0814da93920df4e28573f85a` |
| `fc06-refund-lower-minus-one` | validator-failure | `88a3f553d75455f34652ebefc9ad3da25f6454160cc33a05250a24b58d0424b5` |
| `fc06-refund-missing-seller` | validator-failure | `2f514cf045d96c3cc717ead8dc29ac974e3e72dbc64659ca19d549fc538b291a` |
| `fc06-refund-wrong-seller` | validator-failure | `e219f21fe07c17a1d0fb039d558903b8fb61f231aeb118dde570bea69374d29c` |
| `fc06-refund-buyer-noninterference` | success-unit | `d6109f8d9aaa4a5d13bc00a5664a67e300a708d691f570cedfbd2c255eb836f7` |
| `fc06-refund-hashlock-noninterference` | success-unit | `1a0ca63c2d7177bbd3cfb9f2a5c677ee82d2e442cd6a3ce7d104f3fc0d4fc114` |
| `fc06-refund-redeemer-wrong-arity` | validator-failure | `52966530cd893dc9aeb55198910aeccb3302efe6cffb4801951136097bb7759a` |
| `abi-vault-claim-cancel-wrong-known-purpose` | validator-failure | `fd686ba818c9380d95627769e71367049b4f0d2ff0305a6801b0a2a7133ddd8e` |
| `abi-vault-claim-cancel-unknown-scriptinfo-tag` | validator-failure | `5b100a1def93b0c17bcbcb0d86ec827e907b8eb49b0b708c976519ab6fc21986` |
| `abi-vault-claim-cancel-short-scriptinfo-fields` | validator-failure | `48c4bde3d7e50469ae7623a6e481f0fad32df0ce2a8d0cb0aea2def617148b71` |
| `abi-vault-claim-cancel-long-scriptinfo-fields` | validator-failure | `cdba7f341b99e0baecfddd7f1023f0890edfe3e1c5b2da0a6b3c713704d68a18` |
| `abi-vault-claim-cancel-malformed-outer-scriptcontext` | validator-failure | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` |
| `abi-vault-claim-cancel-malformed-consumed-txinfo-or-scriptinfo-field` | validator-failure | `da8b6efce03962382fbd76d2a94f0fa5af63da77f5871095075a2d707e80f88d` |
| `abi-htlc-hashlock-wrong-known-purpose` | validator-failure | `6a650be31431fa4e14b44b8536d745d6221a5294f5cfe9d000536f00de00c577` |
| `abi-htlc-hashlock-unknown-scriptinfo-tag` | validator-failure | `da9d4c0227403de741b13080a81e506f6b8e44c14924681b95a94afdf95fa4af` |
| `abi-htlc-hashlock-short-scriptinfo-fields` | validator-failure | `56aaffe13b72cff5fd1f7a2b71a8fd61f130b4641c9e28c42173d63b31a8c7f7` |
| `abi-htlc-hashlock-long-scriptinfo-fields` | validator-failure | `f192431a2c88cf552509fd88d3280c1e3436d9ccc0dd404cf122f799ad38fc0f` |
| `abi-htlc-hashlock-malformed-outer-scriptcontext` | validator-failure | `524e6a822a3908ca2aa8c1f277458ff5613fc32c4b0c44db95e934e2f8d8b66d` |
| `abi-htlc-hashlock-malformed-consumed-txinfo-or-scriptinfo-field` | validator-failure | `9fff1af045114d860dfbbfe7b95efa144a8a0103b72eaaa7c84a3f2e7606747b` |

## TDD sequence

### 1. RED commit

Add the smallest dedicated AdaBasic test seam needed to name the individual
source that the aggregate emitter hides. A suggested executable is
`test/adabasic/test_a4n_family_evidence_route.exe`; use the repository's
normal OUnit/Dune layout.

Before implementation, commit tests that fail on all three support sources
and pass on both combined ports. The RED cases must prove:

1. `Surface.parse_and_compile` returns an artifact and no error diagnostic for
   each exact retained support-source byte string.
2. `Adabasic_canonical_cli.compile_source` and the installed/public
   `adabasic compile` command agree with the Surface route.
3. Parse and check remain successful and located malformed-source diagnostics
   remain structured.
4. Any parameterized output preserves the declared source parameters and has
   a tested, documented application order. Apply the parameters and context in
   the test and compare behavior with the existing typed FC05/FC06 residual
   compiler. An unapplied lambda, an always-reject placeholder, or an artifact
   that ignores a declared parameter is not a fix.
5. The FC05/FC06 combined ports still run the exact 42 canonical cases above,
   including wrong purpose, malformed `ScriptInfo`, wrong action arity, and
   FC06 unknown action.
6. Renaming a source/contract/validator without changing checked semantics
   cannot select a different lowering or UPLC body.

The old `test_a4m_family_fc05_fc06` assertion that generic FC06 refund compile
must return `ABAS-E2401` describes the defect. Replace it with the stronger
public-compilation and behavioral assertion in the RED commit. Do not remove
any semantic negative or turn a reject expectation into accept.

Run and record the focused RED command exactly:

```sh
nix develop -c timeout 600 dune exec \
  test/adabasic/test_a4n_family_evidence_route.exe -- -runner sequential
```

Then rerun the three public CLI commands from the Verified RED boundary and
the temporary emitter command. Commit the tests while they are red. Do not
include implementation or generated evidence in this commit.

### 2. GREEN commit

Implement the smallest checked-source-owned lowering that satisfies the RED
tests. Prefer checked AST/Core structure and existing bounded residual
fragments. Preserve all declared signer, validity, payment, loop-bound, action,
purpose, and parameter semantics.

Hard constraints:

- No filename, path, contract-name, validator-name, full-source, source-hash,
  whitespace, or fixture selector.
- No hardcoded `ben`, `cust`, `buyer`, `seller`, deadline, minimum, preimage,
  expected answer, or frozen case ID.
- No per-case or per-action recompilation. The two combined ports remain one
  artifact each and dispatch on canonical redeemer constructors at runtime.
- No fallback artifact whose only purpose is to make `artifacts <> None`.
- No unbounded transaction walk. The checked source bound remains
  load-bearing.
- No legacy resolved-`TxOut` Spending `ScriptInfo` acceptance and no inverted
  interval-closure compatibility path.
- No public exception escape. Errors remain located `compile_outcome`
  diagnostics with AdaBasic stage/code ownership.

If the current parameter model cannot produce an honest public artifact
without a new public API or a semantic source rewrite, stop and hand off that
architectural blocker. Do not invent parameter values or silently reinterpret
parameters as datum fields.

## Source, output, and public API boundaries

The starting source identities are:

| Path | Bytes | SHA-256 |
|---|---:|---|
| FC05 `cancel.abas` | 190 | `f6e693bee70da7281a7c033d426112e0a27e584adf1d5909c80218551073cd34` |
| FC05 `claim.abas` | 537 | `332b75c1c1b6d885e0683705e3e56f82552af226a379e5c19cbbb83fd09c5b96` |
| FC05 `port.abas` | 791 | `ed0daba48b7a66337b4e51622c06698ae98fdc7586b2b7bdf36a381c7f9c4edc` |
| FC06 `port.abas` | 778 | `68744941fb4d6fb2e820a750f9e853eb89d59240ebac8e21a457858f235c2251` |
| FC06 `refund.abas` | 277 | `0a392d46bb8276c9d0ffe7f7bae25f903a4aed9bb4ebc53587bce8089eb11d5f` |

Keep all five paths. Do not delete, archive, rename, or change extensions to
evade discovery. A support-source edit must preserve its stated semantics and
must be called out byte-for-byte in the handoff.

Do not change the signatures or behavior contracts of:

- `Cabol_adabasic.Surface.parse_and_compile`
- `Adabasic_canonical_cli.check_source` / `compile_source`
- public `adabasic parse`, `check`, and `compile`
- the existing typed FC05 Claim/Cancel and FC06 Refund public routes

Do not add a public fixture registry, mutable selector, evidence-only flag, or
test-only public entry point. A private test seam is allowed only if the
production calls still go through the normal public routes.

The two unchanged control artifacts currently publish as follows when the CLI
uses the exact relative source path. Treat unexplained churn as a blocker:

| Control | UPLC file bytes | SHA-256 |
|---|---:|---|
| FC05 `port.abas` | 841483 | `f271fde1c206d7d05cc195ddd5ba1d6d1a9a5ac377cc14bf7c353b5f590ec043` |
| FC06 `port.abas` | 433968 | `59da6696006e83dc975735cb082c677a4aac5cba2602de69081528fad54a3a6c` |

Report the final support-source UPLC text lengths, SHA-256 digests, residual
mode, parameter/application ABI, source-map identity, and repeat-build
identity. Do not add or refresh unrelated goldens.

## Gates and evidence

Run commands in bounded batches. The lane must pass and report:

```sh
nix develop -c timeout 600 dune exec \
  test/adabasic/test_a4n_family_evidence_route.exe -- -runner sequential
nix develop -c env ADABASIC_FROZEN_SEMANTIC="$canonical_fixture" \
  timeout 1200 dune exec \
  test/adabasic/test_contract_context_fc0506.exe -- -runner sequential
nix develop -c timeout 1200 make test-adabasic
nix develop -c timeout 1200 make test-family-portfolio
nix develop -c timeout 1200 make test-family-native-identity
nix develop -c timeout 1200 make test-family-l4-route-runner
nix develop -c timeout 1200 make test-family-l4-public-compile
nix develop -c timeout 1200 dune exec \
  test/family/emit_cell_evidence.exe -- /tmp/adabasic-cell-evidence-green.json
git diff --check
```

The temporary emitter must exit 0 and identify every source. It is diagnostic
output only. The FE lane must not copy or commit it and must not write any
tracked controller evidence.

After the controller separately accepts the FE commits and has a complete,
approved canonical V3 controller base, the controller—not the FE lane—must
regenerate all derived evidence with normal generators and commit the
mechanical generated delta separately. Required controller gates are:

```sh
nix develop -c timeout 1200 make test-family-frozen-data
nix develop -c timeout 1200 make emit-cell-evidence
nix develop -c timeout 1200 make generate-family-contract-coverage
nix develop -c timeout 1200 make test-family-contract-coverage-self-test
nix develop -c timeout 1200 make test-family-contract-coverage-audit
nix develop -c timeout 1200 make check-family-contract-coverage-generated
nix develop -c timeout 1200 make test-family-contract-coverage
nix develop -c timeout 1200 make test-language-sample-parity-self-test
nix develop -c timeout 1200 make test-language-sample-parity-audit
nix develop -c timeout 1200 make check-language-sample-parity-generated
nix develop -c timeout 1200 make test-language-sample-parity
nix develop -c timeout 1200 make test-family-portfolio
nix develop -c timeout 1200 make test-family-native-identity
nix develop -c timeout 1200 make test-family-l4-route-runner
nix develop -c timeout 1200 make test-family-l4-public-compile
git diff --check
```

Distinguish a valid incomplete L4 census from structural/audit failure. Record
every unrelated baseline blocker with the same command on the pinned base; do
not claim it was introduced or fixed without the comparison.

## Evidence integrity — hard prohibition

Never fabricate evidence. Specifically, do not:

- hand-edit `cell_evidence.json`, coverage JSON, generated Markdown, a root,
  source digest, artifact digest, case result, review verdict, or case count;
- copy old artifacts/results under new source hashes;
- suppress a source from discovery or catch a compile error and report a
  synthetic artifact;
- modify the canonical raw inputs, `input_sha256`, case IDs, expected results,
  or rejection cases;
- weaken unknown-action, wrong-arity, wrong-purpose, legacy-`ScriptInfo`, or
  interval-closure rejection;
- use an always-accept/always-reject body, expected-answer table, fixture
  oracle, or per-vector compiler to make a gate green.

If real public compilation and execution do not produce the evidence, leave
the gate red and report the blocker.

## Commits and handoff

Make at least two coherent, trailer-free commits:

1. `RED:` focused public-route tests, with the exact pre-change failures.
2. `GREEN:` checked-source lowering and any necessary in-ACL source change.

Do not mix generated evidence into either commit. Do not merge or push.

The fixed handoff must include:

- base, RED, GREEN, and head SHAs and tree SHA;
- `git diff --name-status <base>...HEAD`, proving the ACL;
- exact old/new source byte counts and SHA-256 values;
- public API comparison and any parameter/application ABI;
- exact UPLC/map lengths and digests for all five sources, including unchanged
  control digests;
- canonical fixture commit, raw file length/hash, semantic root, and exact
  13/6 + 17/6 pass totals;
- exact commands, exit codes, and concise output for every gate;
- baseline-failure comparison for every non-green full gate;
- a statement that no tracked evidence was fabricated or hand-edited;
- remaining blockers and the smallest next controller action.
