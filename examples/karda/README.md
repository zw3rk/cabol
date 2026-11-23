# Karda examples

Array-language fixtures for the **Karda** frontend (`cabol.karda` /
`src/karda/`). The **forward surface is the locked module form**
(FAM-1): an `imports:` header, a policy lambda over checked values, the
purpose combinator, and a `PlutusV3.exportValidator` entry. Every other
route — narrowing, constr-case, script-argument, vector, canonical — is
retired (lane 90 r19; the switch itself is deleted in lane 90 r26, so
retirement is unconditional: no env var, flag, or test hook can re-enable
an older route): a retired source refuses with the located
`KARD-SURFACE-RETIRED` diagnostic naming the retired shape and the locked
rewrite direction, and no artifact is written. For example, a narrowing
source fails as:

```text
KARD-SURFACE-RETIRED: this source uses the retired narrowing surface
(argument declaration with narrowing lines). Karda's one forward surface
is the locked module form: an imports: header, a policy lambda over
checked values, the purpose combinator, and a PlutusV3.exportValidator
entry. Rewrite the policy on the locked surface, keeping the
accept/reject verdicts.
```

```karda
/ FC01 vesting claim — locked Karda module form.
/ Policy: the beneficiary signed AND the validity range starts at the deadline.
imports:`PlutusV3`VestingDatumV1;
claimLogic:{[tx;datum]
  signed:(datum`beneficiary) in tx`signatories;
  unlocked:tx[`validity;`from]>=datum`deadline;
  require["vesting claim failed";signed & unlocked];
  1b
 };
compiledValidator:PlutusV3.spendingValidator[
  VestingDatumV1.VestingDatum;
  claimLogic
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

## The supported q/K subset (LD-K1)

The policy lambda is an APL/K-inspired expression fragment, not full q/K.
The locked grammar (`src/karda/locked_parse.ml`, `locked_lex.ml`) supports
exactly:

| Form | Spelling | Bounds / defaults |
|------|----------|-------------------|
| Booleans | `1b` (true), `0b` (false) | no other boolean literal |
| Integers | decimal literals | Plutus `Integer` domain; no hex/octal/binary int literals |
| Byte strings | `"..."` | bytes, never keys |
| Key hashes | `0x` + exactly 56 hex chars | exactly 28 bytes; a short/long `0x` literal is `KARD-E2801` (FAM-2) |
| Symbols | `` `name `` | record keys, check classes, validator entries only — never values (`KARD-E2801`, FAM-2) |
| Disjunction / conjunction | `a \| b`, `a & b` | `\|` binds loosest; `&` above comparisons |
| Comparison / membership | `=`, `<>`, `<`, `<=`, `>`, `>=`, `x in list` | `==` is refused (`unexpected '=='; use single '='`) |
| Addition | `a + b` | Integer domain |
| Multiplication | `a * b` | integers only (PosixTime never multiplies, like the older WO-M-K rule); binds tighter than `+` |
| Reduction | `+/ xs`, `&/ xs` | over the comparison-level operand |
| Application | `f x` (M2 prefix) | one argument |
| Postfix | `r`key`, `r[k]`, `r[i;j]` | key lookup / index-at-depth |
| Byte views | `bytes[`len(x)]`, `bytes[`int(x)]`, `bytes[`at(x;i)]`, `bytes[`concat(x;y)]`, `bytes[`slice(x;from;to)]` | fixed arities 1/1/2/2/3; byte operands in the byte domain, index/length in `Integer` (KRD-09); any other `` `key `` is a located refusal |
| Hash | `sha256[x]` | one byte-domain operand; the raw 32-byte digest (UPLC `sha2_256`), compared bytewise like any byte view result; a non-bytes operand is a located `KARD-E2905` (KRD-09) |
| Mint views | ``tx[`mint;`asset(`script;"<token-name>")]`` | policy slot must be `` `script ``; token name is a string |
| Datum | `Module.Type` references, arity-exact | the `Constr` tag list must match the declared module constructor exactly |
| Purpose | `PlutusV3.spendingValidator` / `mintingValidator` / `certifyingValidator` / `rewardingValidator` / `votingValidator` / `proposingValidator`, or `validator` / `anyValidator` | purpose comes from the combinator (LD-K3); `purpose:` headers are refused (`KARD-E2801`) |
| Purpose narrowing | `Spending $ CELL` / `Minting $ CELL` / `Rewarding $ CELL` / `Certifying $ CELL` / `Voting $ CELL` / `Proposing $ CELL` | keeps only that purpose (tag + txOutRef/datum for Spending; tag + currencySymbol for Minting; tag + raw subject for Rewarding/Certifying/Voting/Proposing); a foreign-purpose ScriptInfo rejects at runtime; narrowing a non-view cell is a located `KARD-E2903` |
| Inputs walk | `tx[`inputs;`txid]` / `tx[`inputs;`index]` | the per-row spent txid bytes / output index lists in ledger walk order; the txid slot is an allow-list by origin (ADDENDUM 12 (8), user decisions 2026-11-23; `src/karda/locked_check.ml:171-420`, arm chain `2770`, lane 90 r25 probes — every txid comparison or membership, spent inputs' txids AND the script's own TxOutRef txid (read positionally, via `cast[PlutusV3.TxOutRef; ...]`, or via `PlutusV3.TxOutRef $ ...`), on every route: direct `=`/`<>` in either order, the `in` needle and any haystack element, bound names, helper arguments at any nesting depth, dispatch arms including nested dispatch and helpers called from arms, computed slices/concats/sha256/`first` of known bytes): only (i) a 64-hex literal (decoded to 32 bytes — directly, bound, as a `first` head, or as an `in` element) or (iii) a value read from the ledger context (some ledger/datum/redeemer leaf, e.g. the own `r`id`, a redeemer field, an input txid) is accepted; (ii) a txid-typed declared constant or script parameter has no Karda spelling today — any other compile-time-known byte value refuses located `KARD-E2823` (a quoted literal of another width keeps `quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters`, e.g. `"abc123"`; a 28-byte 0x key gives `a payment-key literal (0x followed by 56 hex characters, 28 bytes) is not a transaction id: the txid slot accepts only a 64-hex literal (32 bytes) or a value read from the ledger context (Karda has no txid-typed constant or script-parameter spelling)`; a concat of known bytes gives `a compile-time-known bytes[`concat] result (3 bytes) is not a transaction id: ...` (same tail); a slice with a computed bound gives `a compile-time-known bytes[`slice] result (3 bytes) is not a transaction id: ...`; `first` of a short-literal list keeps the width message `got 6 characters`); combine per-row `=` legs with `&`, count matches with `+/ int[...]` |
| Mint walk | `tx[`mint;`policy]` / `tx[`mint;`quantity]` | the per-row minted policy ids / quantities in ledger walk order; `LIST where MASK` keeps the masked rows (an element-wise Boolean vector); reduce with `+/` |
| Datum casts | `M.T $ VIEW` | runs the module's (tag, arity) schema as decode steps over the view (nominal fields project by schema order); a wrong tag, wrong arity, or malformed shape rejects fail-closed at runtime; an undeclared module is a located `KARD-E2810`, an undeclared type a located `KARD-E2830` (KRD-14) |
| Positional fields | `field[cell; n]` | positional Constr projection for per-arm subset reads (any tag, arity > n; out-of-range and non-Constr cells fault like the older route's per-field reads); the cell must be raw data — never a key list, nominal record, or unnarrowed script info (a located `KARD-E2905`); the index is a static literal 0-255 (a located `KARD-E2905` otherwise); results flow into `=`/`>=`/`in`/`sha256`/`count`/`first`/`+/` |
| Guards | `require["message";cond]` | two arguments; the condition must be Boolean |
| Constr dispatch | `Name: Constr TAG [f: TYPE; ...]` decls + `on[SCRUT; Name: [stmts]; ...; other: reject "m"]` | `TYPE` is `ByteString`, `Integer`, or `Boolean`; the scrutinee is tested per arm for tag then exact arity; a matching arm binds its fields (Data, coerced at typed use) and falls through; no arm matches errors the reject message; each variant owns exactly one arm; an undeclared arm is a located `KARD-E2905` (KRD-06) |
| List literals | `[e1; e2; ...]` + `int[x]` | all elements share one contract: `0x` literals/names bound to keys (`TBytesList` key contract) or quoted strings/names bound to bytes (plain contract); empty is `KARD-E2801` "array literals must be nonempty", mixed is `KARD-E2825`; `int[x]` is the older `int'` step over a membership vector (non-vector is `KARD-E2905`), feeding `+/`/`&/` (KRD-08/KRD-10; FAM-2 key slots) |

There are no defaults to discover: the datum comes from the declared
module, the purpose from the combinator, the keys from `0x` literals.
Anything outside the table is unsupported. A prefix `|` is q/K reverse,
which the locked grammar does not support (`|` is infix or), so it is a
located `KARD-E2801` naming the operator instead of the generic
"expected an expression":

```text
KARD-E2801 line 2, column 15-line 2, column 16: `|` (reverse) is not supported in Karda
```

## Key hashes (FAM-2)

On the locked surface a payment key hash is a `0x` literal: `0x` followed
by exactly 56 hex characters (28 bytes), as in
`0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3`.
The literal checks as `PubKeyHash`. A quoted string is bytes, never a
key — even a 56-hex string, and even through a binding: a string in a
key slot (membership against the signatories or a declared `PubKeyHash`
list, equality with a declared `PubKeyHash` field) is a located
`KARD-E2825` / `KARD-E2823` refusal naming the `0x` spelling. A bare
backtick symbol is not a value (`KARD-E2801`); a short `0x` literal is
`KARD-E2801` at the literal.

## Active examples

| File | Surface | Policy |
|------|---------|--------|
| `shared_signer.karda` | locked | beneficiary signed |
| `shared_valid_from.karda` | locked | validity lower bound |
| `vault_s3_cancel.karda` | locked | custodian signed |
| `shared_paid_to.karda` | locked | paid-to fold |
| `shared_signer_count.karda` | locked | 2-of-3 authorized signers |

Every tracked non-`lode/` Karda source is on the locked surface (lane
90 r2 item 4 rewrites, lane 90 r18 corpus-idiomatic rewrites). Verdict
status as shipped: CU-129 replays the review's 40-row battery 39/40 ==
the source verdict at default and -O1 — the 40th row,
CORNER/own-zero-qty-foreign-name, accepts on HEAD while the source
rejects, and is unreachable on chain (protocol version >= 9 rejects zero
mint amounts; earlier decoders prune them); CU-201 is a recorded gap
(located `KARD-E2800` at 65:37, `only \" and \\ escapes are supported`,
compile default/-O1 and check exit 1, no artifact). The only remaining
retired-route sources are
`lode/` review artifacts and
`test/karda/array_showcase_malformed.karda`, which pins the
`KARD-SURFACE-RETIRED` refusal. `karda compile` on a retired source
exits non-zero with `KARD-SURFACE-RETIRED` and writes no artifact.

## Legacy archive

Multi-leg vector teaching samples (`array_showcase`, vault S3 composite, etc.)
live under `legacy/` and are not built by `make examples-karda`.

## Tabular dialect (retired)

`TABLE` / `ROW` / `SCHEMA` → `KARD-E1008`. CardaSQL is future work.
