# PasCard examples (Wave 2a — authentic Wirthian Pascal over Plutus V3)

PasCard (`.pascard`) is a compositional, statically bounded smart-contract
compiler with Wirthian Pascal syntax. One route, no recognizers:

```
source → Pascard_lex → Pascard_parse → Pascard_check / Pascard_lower
       → Cabol_backend.Cardano_ir.program → Cardano_ir_lower.compile
       → UPLC + Source Map v3
```

## Surface

| Piece | Spelling |
|---|---|
| Header | `program Name;` `uses PlutusV3;` `plutus v3;` (units: `unit Name; interface ... end.`) |
| Types | `record [constr K] ... end` → `TRecord`; `( Arm [constr N] (f: T), Arm2 )` → `TVariant` (enumerations are variants without fields); `list of T`, `option of T`, `map of K to V`; aliases |
| Data | bare primitives (`Integer`, `Bytes`, `PaymentKeyHash`, `PosixTime`, `Lovelace`, `AssetName`, ...) and `Data` |
| Script context | `params Ctx: TScriptContext;` — `Ctx.TxInfo`, `Ctx.Redeemer`, `Ctx.ScriptInfo` |
| Purpose | the entry cast `Ctx.ScriptInfo as TSpendingScript` (also `TMintingScript`, `TRewardingScript`, `TCertifyingScript`, `TVotingScript`, `TProposingScript`) selects the Plutus V3 purpose; other purposes reject |
| Decoding | `e as T` — checked Data decoding (`Ctx.Redeemer as TAction`, `Spend.Datum as TDatum`, `Out.InlineDatum as T`) |
| Script parameters | `params Ctx: TScriptContext; Fee: PaymentKeyHash;` — typed leading binders valued by a deployment sidecar (`pascard compile --params sidecar.json`, SUB-PARAM-1) |
| Statements | `:=` (variables, record fields `Expected.TopBid := ...`), `begin ... end`, `if ... then ... else`, `case ... of`, bounded `for X in Collection do`, `require(...)`, `accept`, `reject` |
| Routines | pure `function` / `procedure` (acyclic call graph; no `var` parameters) |
| Ledger views | `Tx.Outputs`, `Tx.Inputs`, `Tx.Signatories`, `Tx.Withdrawals`, ...; `Out.Lovelace`, `Out.Value`, `Out.InlineDatum`, `Out.PaymentKey = SomeKey(K)`, `Out.ScriptHash = SomeScript(H)`, `AssetOf(Out.Value, Pol, Tok)` |
| Builtins | `SignedBy`, `StartsAtOrAfter`/`StartsAfter`/`EndsBefore`/`EndsAtOrBefore`, `OwnScriptHash`, `ValuePaidToAtLeast`, `AuthoritySpent`, `WithdrawsFrom`/`WithdrawsAtLeast`, `RewardCredIs`, `Sha256Of`, hashes, `Length`, `Slice`, signature verifiers, ... |

Pascal is case-insensitive; comments are `//`, `#`, `{ ... }` and `(* ... *)`.

## Semantics worth knowing

- **SSA joins.** Variables assigned in `if`/`case` branches are joined with
  one `let`; a branch containing `accept` continues the rest of the program
  inside each fall-through branch (early success).
- **Folds.** `for Out in Tx.Outputs do ...` is a fold over the ledger list.
  An `if` guard that does not read the accumulated variables becomes the fold
  filter; the variables assigned in the body are the accumulator. Every
  element is visited, so byte-identical outputs are never collapsed
  (`LovelacePaidTo` over two identical refund outputs sums both).
- **Unassigned variables.** A variable assigned on only some paths (or only
  inside a loop) gets a type-default placeholder so the join is total;
  reading a variable that was never assigned anywhere is a compile error.
- **Decoding is shallow.** `as T` checks the constructor tag and arity;
  nested fields are checked when read. FAM-2 byte lengths (28-byte hashes,
  32-byte asset names) are enforced on decode.

## Hard refusals (located diagnostics)

C and DSL drift never compiles: `==` (`PASC-EP-E002`), `!=`, `&&`, `||`,
stray `{`/`}` (`PASC-EP-E001`; a balanced `{ ... }` is a Pascal comment),
hyphenated `require-tx-*` directives (`PASC-EP-E002`). Pointers, `with`,
`var` parameters, arrays and subranges, recursion and unbounded loops are
refused (`PASC-E2401`, `PASC-EP-E002`).

## Files

| File | Shows |
|---|---|
| `english_auction_cu005.pascard` | the golden CU-005 English Auction (`OPEN-WORLD-GOLDEN-SPEC.md` §2.1): records, variants, helper functions, folds, record update, structural equality |
| `shared_*.pascard`, `canonical_*.pascard` | small spending validators (signer, validity, payment, threshold, claim/cancel dispatch) |
| `purpose_*.pascard` | one validator per remaining Plutus V3 purpose (minting, rewarding, certifying, voting, proposing) |
| `always_accept.pascard` | the R1 always-accept shape (warns `CIR-W-R1R2`) |

Family contract ports FC00–FC07 live in `examples/family/contracts/*/pascard/`.
Run `pascard check FILE` / `pascard compile FILE [-O LEVEL] [-o OUT.uplc]
[--params SIDECAR.json]`; `make test-pascard` runs the suites.

## Known gaps

- `Tx.Mint` / `MintsExactlyOne` are implemented but blocked by a backend
  defect in `Cardano_ir_lower.bind_mint_flat` (free CPS variable
  `cir_inner_*`; see the pin in `test/pascard/test_pascard_purposes.ml`).
- The certificate and proposal payloads of the Certifying/Proposing
  ScriptInfo are not exposed by the IR; loop over `Tx.Certificates` /
  `Tx.Proposals` and decode elements with a user type.
- `option` values cannot be constructed in source (decode or `Lookup`
  only); use a user variant for constructible optionals.
