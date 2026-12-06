# Karda examples

Array-language fixtures for the **Karda** frontend (`cabol.karda` /
`src/karda/`). The **forward surface is the locked module form**
(FAM-1): an `imports:` header, a policy lambda over checked values, the
purpose combinator, and a `PlutusV3.exportValidator` entry. Every other
route — narrowing, constr-case, script-argument, vector, canonical — is
retired (lane 90 r19; the switch itself is deleted in lane 90 r26, so
retirement is unconditional: no env var, flag, or test hook can re-enable
an older route; lane 90 r30 also retires the installed flagship entries and
the `karda plan` / `audit-normalize --flagship` overlay, which refuse the
same way with no artifact): a retired source refuses with the located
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

## Pure Arthur Whitney K3/K4 vector algebra (LD-K1 repealed, Wave 0)

The policy lambda is pure APL/K vector algebra over Struct-of-Arrays (SoA)
ledger columns — not a q-subset and not a relational algebra. The `LD-K1`
`q`-subset / "Relational Data Algebra" framing is repealed by the
open-world charter
(`lode/language-family/waves/wave-0-charter-and-guardrails.md`); full
compositional `@` / `&` lowering is Wave 2d work.
The locked grammar (`src/karda/locked_parse.ml`, `locked_lex.ml`) supports
exactly:

> **Hard ban (Wave 0):** SQL and `q`/kSQL English query words are
> permanently banned in Karda — `SELECT`, `FROM`, `WHERE`, `BY`, `GROUP`,
> `ORDER`, `JOIN`, `TABLE`, `ROW`, `SCHEMA`, `IN` (uppercase SQL spellings
> refuse with located `KARD-E1008`). The golden K idioms are `xs @ & mask`
> (filter via monadic `&` indices + `@` index), `+/ xs * mask` (masked
> sum), and `(tx.sigs ? k) < #tx.sigs` (membership via dyadic `?` against
> `#` count) — their full lowering is Wave 2d work (the locked lexer does
> not spell `@` / `?` yet). Today lowercase `in` membership and
> `LIST where MASK` selection compile on the locked surface and are pinned
> as positives in `test/karda/` alongside every refusal row.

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
| Hash | `sha256[x]`, `sha3_256[x]` | one byte-domain operand; the raw 32-byte digest (UPLC `sha2_256` / `sha3_256`, FIPS-202 for the latter), compared bytewise like any byte view result; a non-bytes operand is a located `KARD-E2905` (KRD-09) |
| Mint views | ``tx[`mint;`asset(`script;"<token-name>")]`` | policy slot must be `` `script ``; token name is a string |
| Datum | `Module.Type` references, arity-exact | the `Constr` tag list must match the declared module constructor exactly |
| Purpose | `PlutusV3.spendingValidator` / `mintingValidator` / `certifyingValidator` / `rewardingValidator` / `votingValidator` / `proposingValidator`, or `validator` / `anyValidator` | purpose comes from the combinator (LD-K3); `purpose:` headers are refused (`KARD-E2801`) |
| Purpose narrowing | `Spending $ CELL` / `Minting $ CELL` / `Rewarding $ CELL` / `Certifying $ CELL` / `Voting $ CELL` / `Proposing $ CELL` | keeps only that purpose (tag + txOutRef/datum for Spending; tag + currencySymbol for Minting; tag + raw subject for Rewarding/Certifying/Voting/Proposing); a foreign-purpose ScriptInfo rejects at runtime; narrowing a non-view cell is a located `KARD-E2903` |
| Inputs walk | `tx[`inputs;`txid]` / `tx[`inputs;`index]` | the per-row spent txid bytes / output index lists in ledger walk order; a txid comparison (ADDENDUM 12 (8), user decisions 2026-11-23; `src/karda/locked_check.ml` rule, lattice, normaliser, classifier, judge, slot rule, lane 90 r30 — ONE semantic analysis over the normalised form: every comparison or membership where either side's abstract value, or any haystack element's, includes `Txid`: the spent inputs' txids and the script's own TxOutRef txid read positionally, via `cast[M.T; ...]` over the outref in any module spelling, via `M.T $ ...` over the outref in any module spelling (lane 90 r33 review r30 B1: the txid is decided by origin, not by type name), via `first[constrFields[...]]`, or behind a bound outref, a helper parameter or result, or `first[[o]]`, `[first[l]]`, `concat(o;"")`; on every route: direct `=`/`<>` in either order, the `in` needle and every haystack element, element-wise `=` in either order, bound names, helper arguments and results at any nesting depth, dispatch arms including nested dispatch and helpers called from arms): EACH side is judged by ONE function whose default arm refuses — a 64-hex literal decodes to 32 bytes (directly, bound, as a `first` head, as an `in` element, or as a needle-list element, lane 90 r33 review r30 N3), a pure `Txid`/`LedgerRead`/`Unknown` side passes (e.g. the own `r`id`, a redeemer field, an input txid, a `first` over a ledger-headed list), and anything else refuses located `KARD-E2823`, including computed bytes with ledger leaves (a concat with ledger bytes, a slice with a ledger bound, a sha256 of ledger bytes) and computed forms of the own txid (`concat(o;"") = x` refuses). There is no txid-typed declared constant or script parameter spelling in Karda today (real output: a short literal keeps `KARD-E2823 line 5, column 27-line 5, column 28: quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters`; a 28-byte 0x key gives `KARD-E2823 line 3, column 28-line 3, column 29: a payment-key literal (0x followed by 56 hex characters, 28 bytes) is not a transaction id: a txid comparison takes a 64-hex literal (32 bytes) or a value read from the ledger (Karda has no txid-typed constant or script-parameter spelling); computed bytes (concat, slice, sha256, arithmetic-dependent widths) are not allowed`; a zero-width-slice mix gives `KARD-E2823 line 6, column 36-line 6, column 37: a compile-time-known value is not a transaction id: a txid comparison takes ...` (same tail); `first` of a short-literal list keeps the width message `got 6 characters`); combine per-row `=` legs with `&`, count matches with `+/ int[...]` |
| Mint walk | `tx[`mint;`policy]` / `tx[`mint;`quantity]` | the per-row minted policy ids / quantities in ledger walk order; `LIST where MASK` keeps the masked rows (an element-wise Boolean vector); reduce with `+/` |
| Fixed-width fields | mint-policy rows (28), signatory elements (28), declared `PlutusV3.PubKeyHash` reads (28), `bytes[`len]` of the own txid (32) / declared keys (28) | a comparison or membership against compile-time-known bytes (or a length bound) of another width refuses located `KARD-E2823` (`a mint policy id is 28 bytes; this compile-time-known value is 3 bytes, so the check can never match`); right-width, ledger-vs-ledger and unknown-width pairs compile; FAM-2 key slots keep their codes (`KARD-E2825` scalar/list needles, `KARD-E2827` `paid_to` keys); token names stay capped at 32 bytes (`KARD-E2827`); no datum-hash byte view exists (inline datums only) |
| Datum casts | `M.T $ VIEW` and `cast[M.T; VIEW]` | runs the module's (tag, arity) schema as decode steps over the view (nominal fields project by schema order); a wrong tag, wrong arity, or malformed shape rejects fail-closed at runtime; an undeclared module is a located `KARD-E2810`, an undeclared type a located `KARD-E2830` (KRD-14); a `$` cast over a datum or redeemer subject first unwraps the `Just` wrapper, exactly as on BASE (`PlutusV3.TxOutRef $ s`datum` with datum `Just(TxOutRef(T,7))` casts and reads `idx` 7) — a cast over the spending outref casts the ledger cell directly whatever the target spelling (`cast[M.T; sp`txOutRef]` and `M.T $ sp`txOutRef` alike, lane 90 r33 review r30 B1: the runtime cast checks only tag and arity) |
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

## The Karda OCaml library is internal and unsupported; use the `karda` executable

The Karda OCaml library (`src/karda/`) is internal and unsupported: no
stability, compatibility, or support promise attaches to any of its
modules. The product surface is the `karda` executable (locked module
form, `karda compile` / `karda check` / `compile --source`).

## Key hashes (FAM-2)

On the locked surface a payment key hash is a `0x` literal: `0x` followed
by exactly 56 hex characters (28 bytes), as in
`0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3`.
The literal checks as `PubKeyHash`. A quoted string is bytes, never a
key — even a 56-hex string, and even through a binding: a string in a
key slot (a scalar needle against the signatories or a declared
`PubKeyHash` list, every element of a list-left needle against a key
list, equality with a declared `PubKeyHash` field, or a `paid_to`
filter key — lane 90 r33 review r30 B3) is a located `KARD-E2825`
(needles) / `KARD-E2827` (`paid_to`) / `KARD-E2823` (widths) refusal
naming the `0x` spelling. A bare backtick symbol is not a value
(`KARD-E2801`); a short `0x` literal is `KARD-E2801` at the literal.

## Always-accept warning (ADDENDUM 13(6) + CONTROLLER RULING under ADDENDUM 15)

An R1 script — no purpose declared, nullary policy, reads no context —
compiles to `(lam ctx (con unit ()))` and accepts any argument, under
every flag. Every such compile and check carries the located warning
`KARD-W001` at the `validator` header:
`this script accepts every transaction (no purpose declared)`. The
warning goes to stderr as a warning (exit 0, artifact unchanged
byte-for-byte) and is printed by `compile`, `check`, every `-O` level,
and `compile --source` (the public profile carries every compile
warning too). The CONTROLLER RULING under ADDENDUM 15 extends this to a
purpose-agnostic `PlutusV3.anyValidator` script whose body accepts
unconditionally (same code, same sentence, at the `anyValidator`
header). Only an unconditionally-accepting policy warns: the gate
(`src/karda/locked_program.ml`, `r1_unconditional_accept` /
`r2_unconditional_accept`) folds the closed policy body exactly —
constants, comparisons, byte views (`len`/`concat`/`slice`/`at`/`int`),
`sha256`/`sha3_256`, membership, reductions, `count`/`first`, bindings
and helper calls (short-circuit `&`/`|` like the emitter; context reads
stay silent) — so the warning is present exactly where pluc accepts,
with two exactness rules shared with the checker: a program lambda
resolves before a primitive of the same name (a shadowing
`sha256`/`sha3_256` lambda folds as the program defines it, KRD-06),
and a computation the builtin faults on folds silent (a `slice` start
or take length outside the signed 64-bit integer range faults, so a
reject-all script never warns).
An R1 shape that rejects (`{[] 0b}`, a false comparison, an
out-of-bounds `at`, a faulting `slice`, a failing `require`), a
conditional `anyValidator` body (a `require`, a narrow, a context
read), and purposeful scripts stay silent.

**DO** — real compiler output (exit 0, default and `-O1` artifacts
byte-identical to the unwarned build):

```text
always_accept.karda:3:28: warning: [KARD-W001] this script accepts every transaction (no purpose declared)
```

```karda
imports:`PlutusV3;
alwaysAccept:{[] 1b};
compiledValidator:PlutusV3.validator[alwaysAccept];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

**DON'T** — expect the warning on a conditional `anyValidator`
body (a `require`, a narrow, a context read — R2 decodes the
`ScriptInfo`), on a purposeful `spendingValidator`, or on `{[] 0b}`
(always rejects): none warns. **DO** expect it on
`PlutusV3.anyValidator[p]` with a trivially-true policy (`p:{[ctx] 1b}`):
the CONTROLLER RULING warns purpose-agnostic acceptance too.

## Active examples

| File | Surface | Policy |
|------|---------|--------|
| `shared_signer.karda` | locked | beneficiary signed |
| `shared_valid_from.karda` | locked | validity lower bound |
| `vault_s3_cancel.karda` | locked | custodian signed |
| `shared_paid_to.karda` | locked | paid-to fold |
| `shared_signer_count.karda` | locked | 2-of-3 authorized signers |
| `purpose_mint.karda` | locked | mint cap (mintingValidator) |
| `purpose_certify.karda` | locked | RegStaking script credential 0xbb with deposit (certifyingValidator) |
| `purpose_reward.karda` | locked | script credential is 0xcc (rewardingValidator) |
| `purpose_vote.karda` | locked | voter is script 0xbb, admin signs (votingValidator) |
| `purpose_propose.karda` | locked | proposal deposit (proposingValidator) |
| `always_accept.karda` | locked | R1 always-accept (`validator`, KARD-W001) |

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

## Purpose release evidence (ADDENDUM 12(4))

Every Plutus V3 purpose Karda claims has a tracked program above with
a pluc ACCEPT and a pluc REJECT on the release build, at default and
`-O1` (durable test `test/karda/test_karda_purpose_evidence.ml`,
make target `test-karda-purpose-evidence`). Each program is compiled
with the CLI with no `CABOL_DEBUG_*` variable set; each fixture is a
real Plutus V3 encoding — every row uses the real ScriptInfo
constructors (Spending over an outref with a Just datum, Minting over
a CurrencySymbol, CommitteeVoter over a ScriptCredential, RegStaking
over a ScriptCredential with a real deposit, ScriptCredential with
its withdrawal entry, ProposalProcedure carrying a real
ParameterChange action) over a real-width 16-field TxInfo (32-byte
tx ids, 28-byte key hashes) whose own ledger record (the spent input
at the script address with the inline datum, mint, txCerts, wdrl,
votes, proposals) matches the ScriptInfo. ACCEPT is exit 0 printing
`(program 1.1.0 (con unit ()))`; REJECT is exit 6 printing
`Evaluation error: Encountered error term`.

| Purpose | Program | Accept fixture | Reject fixture + reason | Default | -O1 |
|---------|---------|----------------|-------------------------|---------|-----|
| Spending | `shared_signer.karda` | spending ctx, ben signed | spending ctx, ben absent — wrong signer | ACCEPT / REJECT | ACCEPT / REJECT |
| Minting | `purpose_mint.karda` | minting ctx, own policy mints 1 nft | minting ctx, own policy mints 2 — cap exceeded | ACCEPT / REJECT | ACCEPT / REJECT |
| Certifying | `purpose_certify.karda` | certifying ctx, RegStaking(ScriptCredential bb, Just deposit) | certifying ctx, RegStaking(ScriptCredential aa, Just deposit) — wrong credential | ACCEPT / REJECT | ACCEPT / REJECT |
| Rewarding | `purpose_reward.karda` | rewarding ctx, ScriptCredential is 0xcc | rewarding ctx, ScriptCredential is 0xdd — wrong script | ACCEPT / REJECT | ACCEPT / REJECT |
| Voting | `purpose_vote.karda` | voting ctx, CommitteeVoter(ScriptCredential bb), admin signed | voting ctx, admin absent — admin did not sign | ACCEPT / REJECT | ACCEPT / REJECT |
| Proposing | `purpose_propose.karda` | proposing ctx, ParameterChange, deposit 1000 | proposing ctx, deposit 100 — too small | ACCEPT / REJECT | ACCEPT / REJECT |
| R1 (KARD-W001) | `always_accept.karda` | `(con unit ())` and a real spending ctx — accepts any argument | N/A (accept-everything) | ACCEPT × 2 | ACCEPT × 2 |

Karda claims all six Plutus V3 purposes; none is unsupported, so every
purpose has a row above (no located refusal to record). The `validator`
(R1) and `anyValidator` (R2) forms are covered by `always_accept.karda`
and the `shared_*`/`vault_s3_cancel.karda` anyValidator programs.

## Legacy archive

Multi-leg vector teaching samples (`array_showcase`, vault S3 composite, etc.)
live under `legacy/` and are not built by `make examples-karda`.

## Tabular dialect (retired)

`TABLE` / `ROW` / `SCHEMA` → `KARD-E1008`. CardaSQL is future work.
