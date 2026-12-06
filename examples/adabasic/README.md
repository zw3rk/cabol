# AdaBasic examples

Product samples for the AdaBasic teaching frontend. Top-level `*.abas` files
are **canonical `CONTRACT … END CONTRACT` sources** compiled by
`make examples-adabasic`. Bodies own semantics: filenames must not claim a
policy the validator does not enforce.

| Example | Body-owned policy |
|---------|-------------------|
| `always_accept.abas` | Purpose-free `ACCEPT` (R1: accepts in any role) |
| `shared_signer.abas` | `REQUIRE SIGNER_PRESENT` then `ACCEPT` |
| `shared_valid_from.abas` | `REQUIRE VALIDITY_STARTS_AT_OR_AFTER` then `ACCEPT` |
| `spending_signer.abas` | `SPENDING` + `REQUIRE TRANSACTION_SIGNED_BY` (literal key) then `ACCEPT` |
| `mint_once.abas` | `MINTING` + `REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()` then `ACCEPT` |
| `rewarding_credential.abas` | `REWARDING CONTEXT` + `WITH PAYLOAD` + `REQUIRE REWARD_CREDENTIAL_EQ` then `ACCEPT` |
| `certifying_credential.abas` | `CERTIFYING CONTEXT` + `WITH PAYLOAD` + `REQUIRE CERT_CREDENTIAL_IS` then `ACCEPT` |
| `voting_credential.abas` | `VOTING CONTEXT` + `WITH PAYLOAD` + `REQUIRE VOTER_CREDENTIAL_IS` then `ACCEPT` |
| `proposing_deposit.abas` | `PROPOSING CONTEXT` + `WITH PAYLOAD` + `REQUIRE PROPOSAL_DEPOSIT_AT_LEAST` then `ACCEPT` |

## Release evidence (ADDENDUM 12(4), lane l99 r23)

For every Plutus V3 purpose AdaBasic claims, one tracked program above with
a pluc `ACCEPT` and a pluc `REJECT` on the release build, at default and
`-O1`. The durable gate is `make test-adabasic-purpose-evidence`
(`test/adabasic/test_adabasic_purpose_evidence.ml`, also run by the full
`make test-adabasic`): it compiles each program with the CLI (no debug env
vars set), applies the approved
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` to a real
`ScriptContext` fixture for that purpose (accept case, built with the
repo's `Sc_fixture` Spending/Minting encodings plus the purpose
`ScriptInfo`, as the GEN-7/XA/XR suites do) and to one that must be
rejected for the stated reason, and asserts accept =
`(program 1.1.0 (con unit ()))` (pluc exit 0) and reject = evaluation
failure (pluc exit 6, `Evaluation error: Encountered error term`).

| Purpose | Program | Accept fixture | Reject fixture + reason | Default | -O1 |
|---------|---------|----------------|-------------------------|---------|-----|
| Spending | `spending_signer.abas` | Spending ctx, required key in signatories | Other key in signatories — wrong signer | accept ✓, reject ✓ | accept ✓, reject ✓ |
| Minting | `mint_once.abas` | Minting ctx, one token minted | Empty mint — missing mint | accept ✓, reject ✓ | accept ✓, reject ✓ |
| Rewarding | `rewarding_credential.abas` | Rewarding ctx, payload `PayTo` = reward credential | Payload `PayTo` differs — wrong credential | accept ✓, reject ✓ | accept ✓, reject ✓ |
| Certifying | `certifying_credential.abas` | Certifying ctx, RegStaking cert credential = payload `Who` | Cert credential differs — wrong credential | accept ✓, reject ✓ | accept ✓, reject ✓ |
| Voting | `voting_credential.abas` | Voting ctx, committee voter credential = payload `Who` | Voter credential differs — wrong credential | accept ✓, reject ✓ | accept ✓, reject ✓ |
| Proposing | `proposing_deposit.abas` | Proposing ctx, index 0, deposit 100000000000 >= bound 5 (and deposit 5 = bound 5) | Zero deposit at index 7 and at index 0 — the deposit, not the index, is compared | accept ✓, reject ✓ | accept ✓, reject ✓ |
| R1 (no purpose) | `always_accept.abas` | Any ctx (Spending and Minting both accept) | None (accepts every transaction; `ABAS-W2406`) | accept ✓ | accept ✓ |

"Accept ✓" means pluc printed `(program 1.1.0 (con unit ()))` at exit 0;
"reject ✓" means pluc failed with `Evaluation error: Encountered error
term` at exit 6. This table feeds `RELEASE-NOTES.md`.

`identity/` holds family FC ports (`adabasic contract compile`). `legacy/`
holds retired PROGRAM surface samples plus historical ACCEPT-only name-route
CONTRACT archives (`shared_paid_to`, `shared_signer_count`) that are
**check-only/historical** and excluded from `make examples-adabasic`.

## Retired routes (lanes l99 r19-r22 retired the older routes; r25 states the release surface)

The release surface is the `adabasic` executable only (ADDENDUM 15).
The AdaBasic OCaml library (`cabol.adabasic`) is internal and
unsupported; use the `adabasic` executable. The CLI refuses every
older surface unconditionally (no switch, no env var, flag or test
hook re-enables them): `PLUTUS V3` / `CONTEXT ... AS SCRIPTCONTEXT`
narrowing and `WITH` record sources refuse with the located
`ABAS-SURFACE-RETIRED` diagnostic naming the narrowing surface and the
forward model; legs, teaching and bare `PROGRAM` sources refuse with
`ABAS-CLI-LEGACY-RETIRE` on the CLI (and with `ABAS-SURFACE-RETIRED`
through the installed facade, where the older PROGRAM surface is
named generically and pointed at the forward form). Lane r19 removed
the narrowing/record/legs compilers
(`src/adabasic/residual_sc_narrowing.ml`,
`src/adabasic/residual_sc_record.ml`,
`src/adabasic/residual_sc_datum_binds.ml` and the legs compilers);
lane r22 removed the retired-route compile entries behind the retired
`Surface` arm (the cardano-policy lowering, the FC03 count/signer
lowering and the teaching `Basic_ir` compile/eval entries). The
teaching builders (`Basic_ir.to_cps`, the `Residual`/`Residual_sc`
entries) stay as internal test-support; the CLI never compiles an
older source through them. Real compiler output (exit 1, no artifact
either way):

```text
$ adabasic compile narrow.abas -o narrow.uplc
narrow.abas:1:1: error: [ABAS-SURFACE-RETIRED] the narrowing surface (PLUTUS V3 / CONTEXT ... AS SCRIPTCONTEXT / WITH ...) is retired; rewrite on the forward surface CONTRACT ... TARGET PlutusV3 ... VALIDATOR ... SPENDING CONTEXT ... (model: examples/adabasic/identity/vesting_fc01.abas)
$ adabasic compile legs.abas -o legs.uplc
[ABAS-CLI-LEGACY-RETIRE] adabasic compile: legacy PROGRAM surface is retired; migrate to CONTRACT … END CONTRACT (model: examples/adabasic/identity/vesting_fc01.abas) or archive under examples/adabasic/legacy/
```

A parameterized no-`CONTEXT` `SPENDING` body no lowering
route owns refuses bare `check`/`compile` identically: a catalog-named
body the envelope admits (FC01 `Claim`, FC03 `Authorize`, FC05
`Claim`/`Cancel`, vesting names) gets the contract-route hint
(`ABAS-E2401` at the validator span naming the exact
`adabasic contract compile --validator ...` command); any other
unowned single-validator body gets `ABAS-E2401` at the first statement.
Lane 99 r8 closed the lane-98 residual exclusions, so legs over live
evaluation-only spellings — a function call in the source legs, a bare
policy input, the constant `TRUE`, a comparison against a Boolean
literal, a parameter-keyed `IN`-membership leg — as well as `LET`/`IF`/
`FOR EACH`/`WITH`/`MATCH` bodies and `REQUIRE`-only bodies with a
non-`ACCEPT` terminal now refuse with the same triple; their
evaluation-semantics coverage lives in the test suites through the
evaluation-semantics entry, which runs no route admission.
For the factory-hint, row-5, legs-shaped and lane-99-r8 bodies, refusal
is selected by body ownership, never by validator name: bodies a route
owns — the FC05 `Claim`/`Cancel` structural plans, the FC01 `WITH`
port, literal single-leg shapes, enrolled/boolean/`IF` bodies — check
and compile on the bare route for every validator name; unowned bodies
refuse under every name too (the hint text appears only where
the envelope admits a catalog name, exactly as `compile` emits it).
Refusal examples (check == compile, `ABAS-E2401` at the noted span):
`test/adabasic/fixtures/structured_property_gate.abas` (a parser-test
input, not a sample contract; `FOR EACH` body, 13:3) and
`lode/critical-review/language-idiomaticity-review-2026-09-12/contracts/adabasic_demoA.abas`
(a frozen review wart, kept verbatim; `IF`-over-enum-parameter body,
6:1 — the review prescribed a check-time span, which bare `check` now
carries).
Bind policy at compile time through the
enrolled route instead (the route the hint names):

```bash
dune exec -- adabasic contract compile \
  examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas \
  --validator Claim -o /tmp/Claim.uplc \
  --beneficiary-hex <56-hex> --deadline 1000 --minimum 40
```

Under the same flags and in-source `PRAGMA SUPPRESS` policy,
bare `check` never passes a program `compile` refuses: every
check-detected refusal carries the compile code, text and span
(compile wraps them in `ABAS-LOWER` with command notes; the CLI wraps
the bare check code identically, so the triples agree). Lane 99 r8
closed the `ABAS-E2401` residual class (iii) (the `LET`/`IF`/
`FOR EACH`/`WITH`/`MATCH`, eval-only-leg, parameter-operand validity
and non-`ACCEPT`-terminal shapes), and lane 99 r9 closed
`DEBT-ABAS-LD-A2-RESIDUAL` row 7 (`check` takes the same
`--unchecked`/`--checked` flags through the shared parser and merges
the same in-source `PRAGMA` policy, then mirrors the owning-route
admission `compile` runs — so check == compile on every same-flags
pairing). The only remaining splits are the pure flag twins: sources
with no `PRAGMA` that compile at default and refuse only under
`--unchecked` (e.g. `--unchecked=ledger-context`) refuse under `check`
too exactly when the flag is passed to `check`, as `compile` does.

## CLI

```bash
dune build

dune exec -- adabasic compile examples/adabasic/always_accept.abas
dune exec -- adabasic compile examples/adabasic/shared_signer.abas -o /tmp/signer.uplc
dune exec -- adabasic check examples/adabasic/shared_valid_from.abas
```

### Compile all product examples (CI gate)

```bash
make examples-adabasic
```

This runs `dune exec -- adabasic compile` on every `.abas` file here and
fails the build if any sample does not compile. It is wired into
`make test-adabasic`, so `make test-adabasic` is the single green gate.

Only top-level `examples/adabasic/*.abas` files are product samples. The
gate excludes `legacy/` and other nested directories.

## BASIC lineage (ADA + BASIC)

AdaBasic takes its name from **Cardano's ADA + structured BASIC** (e.g.
QuickBASIC / Classic Visual Basic style `DIM ... AS ...`, `TYPE ... AS ...`,
`FOR EACH ... NEXT`, `IF ... THEN ... END IF`, single-quote `'` comments) —
not the Ada programming language.

It is a bounded, statically typed structured-BASIC dialect for Plutus V3
validators: nominal `DIM`/`TYPE` declarations, named enums, per-validator
typed `PARAMETER`s, bounded list `TYPE`s (`... AS LIST OF ... MAX 8`),
bounded `FOR EACH ... UP TO 8` loops, and no implicit coercion. Unbounded
BASIC features (`GOTO`, `GOSUB`, line-number spaghetti, dynamic strings/arrays,
implicit `Variant` coercion) are intentionally omitted so every validator
compiles to bounded, predictable UPLC.

### Permanent ban: VB.NET LINQ and SQL (Wave 0)

AdaBasic is Structured BASIC — never VB.NET LINQ. `FROM ... IN ... WHERE ...
SELECT` query expressions and SQL clauses (`WHERE`, `JOIN`, `GROUP BY`,
`ORDER BY`) are permanently banned in every wave
([`ADABASIC-LINQ-W8.md`](../../lode/language-family/ADABASIC-LINQ-W8.md)).
Aggregation over ledger lists is written as a structured `FOR EACH ... NEXT`
loop lowering its body into state-threading CPS accumulators
(`DIM Total AS Lovelace = 0` + `Total = Total + Out.Lovelace`). The parser
refuses statement-leading `FROM` / `WHERE` / `JOIN` with located
`ABAS-E2308`, and bare `SELECT` (outside `SELECT CASE`) with located
`ABAS-E2101` (`SELECT` only ever introduces `SELECT CASE ... END SELECT`
over integers, enums, and typed `Data` constructors). `GOTO`/`GOSUB` refuse
with `ABAS-E2302`. `test/adabasic/` pins every refusal row.

## Surface cheat-sheet (canonical `CONTRACT … END CONTRACT`)

The product surface is the canonical `CONTRACT … END CONTRACT` route
(`Syntax_parser` + `Basic_check`). The skeleton below collects the shapes
the product examples use (`src/adabasic/syntax_parser.ml` is the grammar's
home):

```
CONTRACT Name
TARGET Cardano.PlutusV3
TYPE Signers AS LIST OF PaymentKeyHash MAX 8    ' bounded list type
VALIDATOR Claim SPENDING                        ' SPENDING | MINTING | CERTIFYING |
                                                ' CERTIFYING | REWARDING | VOTING | PROPOSING
PARAMETER TxSigners AS Signers                  ' typed validator parameters
PARAMETER Beneficiary AS PaymentKeyHash
DIM Paid AS Lovelace                            ' local accumulator
FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8  ' bounded iteration
  IF OUTPUT_PAID_TO(Output, Beneficiary) THEN
    SUM Output.Lovelace INTO Paid
  END IF                                        ' ELSE is optional; END IF is mandatory
NEXT Output
REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)
REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)
REQUIRE Paid >= MinimumPaid
ACCEPT                                          ' or REJECT [msg]
END VALIDATOR
END CONTRACT
```

`REQUIRE` carries the policy predicates (`SIGNER_PRESENT`,
`VALIDITY_STARTS_AT_OR_AFTER`, `OUTPUT_PAID_TO`, `TX_OUTPUT_SUM`, …); the
body owns the semantics. `IF` requires `END IF`; `ELSE` is optional — omitting it means execution
continues after `END IF`. `'` starts a line comment
(COBOL/BASIC style); `REM …` is also a comment.

`check` refuses a body no lowering owns with `ABAS-E2401` at the
construct's span (e.g. transaction reads under `ANY CONTEXT`, or anything
but `ACCEPT` / signer-validity `REQUIRE`s in a `SPENDING` validator without
`CONTEXT`). Give such a body a `SPENDING CONTEXT Ctx` line and the general
route lowers it.

### `Ctx` value views and their positions

A `SPENDING CONTEXT Ctx` (or `MINTING CONTEXT Ctx`) validator can read the
script context through value views. Each view elaborates only in the
operand positions its lowering owns; every other position is a located
check-time refusal:

- `Ctx.ValidityStart >= Ctx.Redeemer` (time view: the redeemer as
  `PosixTime`/`Integer`; the other side of an ordering comparison
  `<`, `<=`, `>`, `>=` decides which). A bytes redeemer faults
  fail-closed at runtime, as on the older routes.
- `REQUIRE Ctx.Redeemer IN Ctx.Signers` (key view: the redeemer as a
  28-byte `PaymentKeyHash`). An integer or constructor redeemer faults
  fail-closed at runtime, as on the older routes.
- `Ctx.Script.Ref.Id` is a `TxId` (the 32-byte spent-output transaction
  id), not a key: `IN Ctx.Signers` and `= PaymentKeyHash(...)` on it are
  located type errors (the slot rule below decides which operand shapes
  compile).
- `Ctx.Script.Policy` is the minting `PaymentKeyHash` (MINTING only);
  `Ctx.Script.Ref` bare is a namespace, not a value.

Refused positions (all located, `check` and `compile` agree): `DIM K AS
PaymentKeyHash = Ctx.Redeemer`, arithmetic or equality on the bare
redeemer, `TRANSACTION_SIGNED_BY(Ctx.Redeemer)`, and any of the views
inside `WITH`/`MATCH` blocks (hoist the read to a plain `REQUIRE`).

### `TxId` slot rule (`ABAS-E2317`)

Every `TxId` comparison — the authority/spent-ref `TxId`
(`TRANSACTION_AUTHORITY_SPENT(tx, …)`), and the script's own `TxOutRef`
`TxId` (`Ctx.Script.Ref.Id = …` / `<> …`) — accepts only a 64-hex
literal (decoded to the 32 bytes), a `TxId`-typed declared constant, or
a value read from the ledger context (`Ctx.Script.Ref.Id` itself,
`CASE … (x AS TxId)` binds, `TxId` helpers called with allowed values).
A `TxId`-typed script parameter is NOT accepted: `CONTEXT` and
`PARAMETER` are mutually exclusive (`ABAS-E2101`), so no `PARAMETER AS
TxId` reaches a txid slot (recorded gap, `lode/GAPS.md`).

`ABAS-E2317` fires only where the slot operand resolves to
compile-time-known bytes of disallowed origin: direct literals, names
bound to known bytes (`CONST`/`LET` chains, including through a helper
that `RETURN`s the bytes), and known-byte call arguments into `TxId`
parameters. Known bytes that reach the slot only through a pass-through
helper parameter or a `DIM` assignment keep the nominal-`TxId`-type
refusals (`ABAS-E2206` / `E2228` / `E2245`): the `TxId` type stops every
non-`TxId` operand, so these are located refusals either way, never a
wrong compile. There is no `TxId` membership (`IN` is
`PaymentKeyHash`-only) and no forward-surface read of arbitrary
spent-input `TxId`s. `SELECT CASE` on a `TxId` scrutinee takes no `CASE`
label value: a `CASE "<64hex>"` label is the located `ABAS-E2210`
refusal (recorded gap, `lode/GAPS.md`).

Refusals (real compiler output, `check` and `compile` agree, default and
`-O1`):

```text
doc_eq.abas:5:29: error: [ABAS-E2317] quoted TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters
doc_key.abas:6:29: error: [ABAS-E2317] K holds a 28-byte PaymentKeyHash, not a 32-byte TxId; a txid slot takes a 64-hex literal (32 bytes), a declared TxId constant, or a value read from the ledger context
doc_auth.abas:5:37: error: [ABAS-E2317] R holds 6 known bytes, not a decoded 32-byte TxId; a txid slot takes a 64-hex literal (32 bytes), a declared TxId constant, or a value read from the ledger context
```

A 64-hex literal in the slot compiles and lowers byte-identically to the
same value declared as `CONST T AS TxId` (the decoded 32 bytes, not the
64 ASCII characters — a context carrying the 64 ASCII bytes rejects).

### Policy / token-name width rule (`ABAS-E2318`)

Every policy (currency-symbol, 28 bytes) and token-name (at most 32
bytes) operand of the value legs (`MINTS_ASSET_AT_LEAST`,
`MINTS_ASSET_EXACTLY`, `INPUTS_PAY_ASSET_AT_LEAST`,
`OUTPUTS_PAY_ASSET_AT_LEAST`, `OUTPUT_PAID_ANY_ASSET`, the two
own-script twins, and the `MINTS_OWN_*` name legs) is compared against a
ledger field of fixed width — so a compile-time-known byte value of a
different width can never match. `ABAS-E2318` refuses it at check time
(default and `-O1`, `check` and `compile` alike), located, with no
artifact:

```text
doc_pol.abas:14:34: error: [ABAS-E2318] policy is 28 bytes; this compile-time-known value is 3 bytes, so the check can never match
doc_name.abas:14:42: error: [ABAS-E2318] token name is at most 32 bytes; this compile-time-known value is 33 bytes, so the check can never match
```

The gate sees through the same origins as the `TxId` rule: names bound
to known bytes (`CONST`, typed `CONST`, `COMPUTE`, `LET` aliases),
parenthesised names, and helper calls that `RETURN` known bytes (nested
calls resolve to the callee's recorded origin). Quoted literals keep the
operand type codes (`ABAS-E2255`/`E2256`: policy and token names carry
no literal spelling); ledger and datum reads, dispatch-arm binds, loop
variables and pass-through helper parameters stay dynamic and are
unchanged, as are known values of the right width (a 28-byte policy, a
name of at most 32 bytes — the empty name is legal) and ledger-vs-ledger
comparisons. Every other fixed-width field needs no gate: key slots are
nominal `PaymentKeyHash` (`ABAS-E2315`/`E2316`), txids keep `ABAS-E2317`,
credentials carry no literal spelling (`ABAS-E2273`), the `SHA2_256_EQ`
digest is a strict 64-hex literal (`ABAS-E2251`, and a digest-slot
`PARAMETER` takes the exactly-32 gate on its `--params` sidecar value,
`BE-PARAM-TYPE`), and datum hashes, pool
ids, script hashes and stake-key bytes have no forward-surface read
(there is no length view either, so a `LEN(...)` spelling is the located
`ABAS-E2226` unknown-function refusal).

### R1 always-accept warning (`ABAS-W2406`)

R1 is the purpose-free validator whose body reads no ledger context
and is unconditionally accepting (no `REQUIRE`, no `REJECT` on any
path): it compiles to `(lam ctx (con unit ()))` and accepts any
argument, under every flag and check policy. `always_accept.abas` is
the sample. The compile still succeeds (exit 0, artifact
byte-identical), but `compile`, `check` and every `-O` level print a
located warning at the `VALIDATOR` header (real compiler output):

```text
$ adabasic compile always_accept.abas -o always_accept.uplc
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: ctx_0
warning: [BE-UPLC-STRUCT-W] [pre-opt] Missing error handler: Validator should have at least one error case
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: ctx_0
warning: [BE-UPLC-STRUCT-W] [post-opt] Missing error handler: Validator should have at least one error case
always_accept.abas:3:1: warning: [ABAS-W2406] this script accepts every transaction (no purpose declared)
uplc_text length: 43 mode=residual stamp=[RESIDUAL-SC] ok
$ adabasic check always_accept.abas
ok: always_accept.abas
always_accept.abas:3:1: warning: [ABAS-W2406] this script accepts every transaction (no purpose declared)
```

The warning fires on every R1 shape: bare `ACCEPT`, an unused
`CONTEXT ... AS SCRIPTCONTEXT` declaration, `PARAMETER` bindings
(curried accept), and either `TARGET` spelling (`PlutusV3`,
`Cardano.PlutusV3`). It also fires on the R2 twin: `ANY CONTEXT`
with an unconditionally accepting body (lane 99 r25, controller
ruling under ADDENDUM 15 — such a script accepts every well-formed
ledger transaction). It stays silent on everything else: `REJECT`
(always rejects), `REQUIRE`-guarded bodies (R1 or R2; acceptance is
conditional at source level — even a tautology the optimizer folds
away at some `-O` level but not at others), partial pure expressions
(`Divide`/`Mod` over a non-literal divisor — a zero parameter rejects
at runtime), and purposeful
validators (a `SPENDING` purpose with `ACCEPT` lowers the full
purpose-gated route, not R1).

### Retired `PROGRAM` surface

This cheat-sheet used to document the ABAS-0 `PROGRAM` line surface
(`LET`/`DIM x AS INT`, `REQUIRE SUM [a, b, …] >= N`, MAP/TX_OUTPUTS
stand-ins, optional `END IF`). That surface is retired (2026-08-27) and its
sources are archived under `legacy/` (see `legacy/README.md` and
`lode/language-family/SURFACE-RETIREMENT-POLICY.md`); the public
`adabasic` CLI refuses it with an `ABAS-CLI-LEGACY-RETIRE` diagnostic.
