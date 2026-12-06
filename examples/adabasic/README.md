# AdaBasic examples

AdaBasic (`.abas`) is structured QuickBASIC / Classic VB over the shared
compositional `Cardano_ir`: arbitrary user `TYPE`/`CHOICE`/`ENUM` schemas,
local `DIM` bindings, helper `FUNCTION`/`SUB`s, `IF`/`SELECT CASE`, bounded
`FOR` and `FOR EACH` (lowered into `EFold` accumulators), and the six Plutus
V3 purposes. There are no per-contract recognizers; the same lowering serves
every program below.

```
adabasic compile FILE.abas [-o OUT.uplc] [-O0|-O1|-O2|-O3] [--validator NAME]
                 [--param NAME=VALUE ...] [--params SIDECAR.json] [--source-map]
adabasic check FILE.abas [--validator NAME]
```

Keywords and names are case-insensitive. `'` and `REM` start comments, a
trailing `_` continues a line.

## Surface in one screen

| Construct | Spelling |
|-----------|----------|
| Contract | `CONTRACT N` / `TARGET Cardano.PlutusV3` / `[OPTION LENIENT]` / `END CONTRACT` |
| Product type | `TYPE Bid CONSTR 0` + `Field AS T` lines + `END TYPE` |
| Sum type | `CHOICE C` + `CASE Ctor(F AS T, ...) CONSTR k` + `END CHOICE`; `ENUM` for field-less tags |
| Constant | `CONST Name AS T = expr` |
| Helpers | `FUNCTION F(P AS T) AS R ... RETURN e ... END FUNCTION`, `SUB S(...) ... END SUB`, `CALL S(...)` |
| Validator | `VALIDATOR N <SPENDING\|MINTING\|CERTIFYING\|REWARDING\|VOTING\|PROPOSING> CONTEXT Ctx` ... `END VALIDATOR`; `PARAMETER x AS T` lines are SUB-PARAM-1 deployment parameters |
| Bindings | `DIM x AS T = expr`, `x = expr`, `LET x = expr` (SSA over `ELet`) |
| Control | `IF/ELSEIF/ELSE/END IF`, `SELECT CASE/CASE/CASE ELSE/END SELECT`, `FOR i = a TO b [STEP s]` (static, unrolled), `FOR EACH x [AT i] IN view ... NEXT x` |
| Effects | `REQUIRE cond`, `ACCEPT`, `REJECT ["why"]`, `RETURN [e]` |
| Context | `Ctx.Datum`, `Ctx.Redeemer` (typed by the `DIM`), `Ctx.Subject`, `Ctx.OwnScriptHash`, `Ctx.OwnRef`, `Ctx.Validity`, views `Ctx.Signers/Outputs/Inputs/RefInputs/Mint/Certs/Proposals/Withdrawals` |
| Membership | `x IN Ctx.Signers`, `x IN list` |
| Ledger intrinsics | `OUTPUT_PAYS_PKH`, `OUTPUT_AT_SCRIPT`, `OUTPUT_ASSET`, `OUTPUT_INLINE_DATUM(Out, T)`, `VALIDITY_STARTS_AT_OR_AFTER/STARTS_AFTER/ENDS_BEFORE/ENDS_AT_OR_BEFORE`, hashes, `SLICE`, `VERIFY_*`, `MULDIV`, ... |

Hard-refused (located diagnostics): LINQ/SQL words `FROM WHERE JOIN GROUP ORDER
HAVING`, bare `SELECT`, `GOTO`/`GOSUB`, `Variant`/`Object` and every implicit
coercion (`ABAS-E2308`), single-line `IF`, unbounded loops, early exits inside
`FOR EACH`.

## Examples

| File | Shows |
|------|-------|
| `english_auction_cu005.abas` | CU-005 English Auction, OPEN-WORLD-GOLDEN-SPEC §2.2 verbatim |
| `always_accept.abas` | R1 purpose-free accept (warns `CIR-W-R1R2`) |
| `spending_signer.abas` | SPENDING: fixed key must sign |
| `mint_authorised.abas` | MINTING: authority signs, policy id is bound |
| `rewarding_credential.abas` | REWARDING: credential equals redeemer payload |
| `certifying_credential.abas` | CERTIFYING: cert at the script's index |
| `voting_credential.abas` | VOTING: `SELECT CASE` over the voter `CHOICE` |
| `proposing_deposit.abas` | PROPOSING: deposit at the script's index |
| `family/fc00..fc07` | Family contracts; FC01/FC05/FC07 use `PARAMETER` (SUB-PARAM-1) |
| `gaps/mint_once_fold.abas`, `family/fc04_nft_mint_one_shot.abas` | **Recorded gap, not shipped**: a `Ctx.Mint` fold hits a `Cardano_ir_lower` defect (`BE-CPS-WF` free variable in the mint-flatten walk). Pinned by the tests until the backend is fixed. |

Tests: `dune runtest test/adabasic` (CU-005 battery at `-O3`/`-O1`, six
purposes, FC00–FC07 + SUB-PARAM-1, lowering, guardrails, Midnight routes, CLI).
