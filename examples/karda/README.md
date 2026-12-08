# Karda examples — pure Arthur Whitney K3/K4

Karda (`.karda`) is a K3/K4 vector and dictionary algebra over Struct-of-Arrays
Plutus V3 ledger columns. It compiles through
`Karda_lex → Karda_parse → Karda_check → Karda_lower → Cardano_ir → UPLC`.
There is **no SQL and no `q`**: `select from where by group order join table
row schema in` (any case) are refused with a located `KARD-E1008` and a
migration hint; `first` / `count` are not defined.

```
karda compile FILE.karda [-o OUT.uplc] [--map-output OUT.map]
      [-O LEVEL | --no-optimize] [--params SIDECAR.json] [--lenient-lengths]
karda check FILE.karda
```

No `-O` compiles at O3. `--params` binds the SUB-PARAM-1 deployment sidecar
(values only ever come from the sidecar; without it the curried audit form is
produced with a `BE-PARAM-AUDIT` warning). `--lenient-lengths` skips the FAM-2
byte-length assertions.

## Module form

```k
imports:`PlutusV3;
Bid:    PlutusV3.constr[0; `bidder`amt ! (`pkh;`int)];            / Constr 0 record
OptBid: PlutusV3.variant[`SomeBid`NoBid ! (                        / tagged sum
          PlutusV3.constr[0; `bid ! ,Bid]; PlutusV3.constr[1; ()!()])];
limit:  PlutusV3.param[`int];                                      / SUB-PARAM-1
logic:  {[tx;d;act;own] ... Boolean ...};
v:      PlutusV3.spending[Datum; Action; logic];
PlutusV3.export[`v; v];
```

| Combinator | Logic lambda | `own` |
|---|---|---|
| `PlutusV3.spending[D; R; l]` | `{[tx;d;r;own]}` | own script hash |
| `PlutusV3.minting[R; l]` | `{[tx;r;own]}` | own policy id |
| `PlutusV3.rewarding[R; l]`, `certifying`, `voting`, `proposing` | `{[tx;r;subject]}` | subject `Data` |
| `PlutusV3.validator[l]` | `{[tx]}` | — (no purpose; R1 warning) |

Codec symbols: `` `int `bool `bytes `asset `pkh `bytes28 `bytes32 `posix `data
`unit ``, user codecs, `PlutusV3.option/list/map[...]`.

## Ledger columns (aligned vectors; never materialised)

`tx.sigs` · `tx.out.{pkh,script,lovelace,datum,hasdatum,addr}` ·
`tx.out.asset . (pol;tok)` · `tx.in.*` (+ `ref`, `txid`, `ix`) · `tx.ref.*` ·
`tx.mint.{pol,tok,qty}` · `tx.wdrl.{cred,lovelace}` · `tx.votes.*` ·
`tx.certs` · `tx.proposals` · `tx.valid.from` / `tx.valid.before` (exact
Plutus V3 `IntervalBound` fences, comparable only as `from >= d`, `from > d`,
`before < d`, `before <= d`).

Non-aborting output views (never fail on a missing datum or script):
`tx.out.dkind` (0 none, 1 hash, 2 inline), `tx.out.dhb` (the datum hash, or
empty bytes), `tx.out.rscript` (the reference-script hash, or empty bytes).
The strict `tx.out.dh` still aborts on an output without a datum hash.

## Verbs and fusion

Evaluation is K's: right to left. One documented deviation: the dyadic `&` and
`|` between whole terms bind loosest, so `a >= 1 & b >= 2` is a conjunction of
comparisons. A leading `&` is the monad (indices of ones).

| K | Meaning | Lowers to |
|---|---|---|
| `+/ col * mask` | masked sum | one `EFold` (mask = fold predicate) |
| `(xs ? y) < #xs` | membership | one `EFold` |
| `xs @ & mask` | masked vector | consumed by the folds |
| `#& mask` | count of ones | one `EFold` |
| `&/ v`, `\|/ v`, `*/ v` | all / any / product | one `EFold` |
| `{[x] ..}' v` | each | element map inside the fold |
| `(+\ v) @ ci` | prefix sum at the unique index | one `EFold` |
| `cidx: & mask` + `$[1 = #cidx; [ci: *cidx; ... col @ ci ...]; 0b]` | unique match | one `EFindUnique`, no index list |
| `col @ i`, `tx.out.lovelace @ i`, `xs @ i` | element at 0-based position `i`; out of range or negative fails the script | one `EFindUnique` (index test) |
| `col @ *& mask` | element at the least index of a (non-unique) mask; empty fails | fold + `EFindUnique` |
| `col @ (& mask) @ k` | element at the k-th (0-based) one of a mask; missing fails | nested fold in `EFindUnique` |
| `&/ {[e] ..}' xs`, `+/ {[e] ..}' xs`, `#& {[e] ..}' xs` | each over a decoded list/map (entries `e.k`, `e.v`) or raw Data list; the lambda closes over the surrounding names, also in each over ledger vectors | `EFold` over `UserList` |
| `PlutusV3.valueOf[v; pol; tok]` | quantity in a raw Value map (absent = 0) | two `EMapLookup`s |
| `PlutusV3.valueGeq[a; b]`, `valueEq[a; b]` | Plutus `geq` over the union of entries; order-insensitive equality | nested `EFold`s |
| `Codec $ raw` | checked decode | `DecodeData` |
| `d , (`f ! v)` | dictionary update | `EMakeRecord` |
| `a ~ b` | deep match | `EqualsData` |
| `$[x.tag ~ `Arm; t; f]` | tag test; arm fields readable inside | `EMatchVariant` |

The unique-index form fails the whole script when the match is not unique, so
it is admitted only where its value must be true (a conjunct of the result);
the else branch must be the literal `0b`.

## Files

`english_auction_cu005.karda` is the CU-005 golden program
(`lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md` §2.4; its token field is
`` `asset `` — the declared 0..32-byte AssetName — where §2.4 spells `` `bytes ``).
`purpose_*.karda` cover the six Plutus V3 purposes; `fc00`..`fc07` are the
family contracts (`fc01_vesting_refund` and `fc05_vault_claim_cancel` take
sidecar parameters); `shared_*.karda` are the cross-language shared examples.
