# PasCard examples (locked product surface)

> **Scope — authentic Wirthian Pascal (LD-P1 repealed, Wave 0).** PasCard is
> a Wirthian Pascal compiler for Cardano contracts: `program`/`unit`,
> `uses`, `const`, `type` (records, enumerations, tagged variant records),
> `var`, pure `function`/`procedure`, `:=`, `begin ... end`, `if`, `case`,
> and bounded `for ... in ... do` folds. The `LD-P1` closed-world
> recognizer cap ("never grow toward general Pascal") is repealed by the
> open-world charter
> (`lode/language-family/waves/wave-0-charter-and-guardrails.md`):
> compositional lowering of user types and control flow over the shared
> `Cabol_kernel` + `compile_from_cps` substrate is the authorized forward
> path (Wave 2a). C-style drift (`==`, `!=`, `&&`, `||`, `{` `}` blocks)
> and hyphenated line directives (`require-tx-*`) are permanently refused
> with located diagnostics. Pointers, files, objects, exceptions, and
> unrestricted recursion stay refused (`PASC-E24xx`). The locked surface
> below is the current product route; general lowering lands in Wave 2.

Minimal **locked-surface** fixtures for the PasCard frontend
(`src/pascard/`). These are the only files compiled by `make examples-pascard`.

## Status

| Piece | State |
|-------|--------|
| Locked `ep_*` surface (`uses PlutusV3`, `plutus v3`, `params ctx`, checked `as` casts) | **Live** — the ONLY product route on `pascard compile\|check\|parse` (lane 88 r22) |
| Older-route cluster (canonical v2, `surface_bridge`, `surface_resolve`, `recovery_vault`, `v2_teaching`, Menhir script-record/narrowing) | **Deleted** (lane 88 r22, commit `608edcfb2`) — every older source refuses with one located `[PASC-SURFACE-RETIRED]`, exit 1, no artifact; see below. Lane 88 r26 additionally removed the retired host-IR units (Menhir chain, Ast/Lower, Pretty, host eval/codec, Bound_coll, Assign, Script_record, Datum_bound) from the installed `cabol.pascard` library itself; they live on in the test-only `pascard_legacy_regression` library (not installed) |
| Legacy line DSL | **Retired** — refuses with `[PASC-SURFACE-RETIRED]`; archived under `legacy/` (non-build, 41 files, excluded from the sweep per scope) |
| Family ports (FC00/FC01/FC03/FC05-cancel/FC07) + shared examples | **Live** — locked ports below |

## Locked surface sketch

```pascal
program SharedSigner;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash =
    PaymentKeyHash('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3');

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(SignedBy(ctx.TxInfo, ben));
  accept
end.
```

Product examples use `uses PlutusV3`, `plutus v3`,
`params ctx: PlutusV3.ScriptContext`, one `const`/`type`/`var` section
set, and checked `as` casts. Key hashes are declared 28-byte values via
the `PaymentKeyHash('hex')` constructor (FAM-2); bare labels and plain
strings are refused in key slots with located `[PASC-P5-E005]`. Datum
records admit `PaymentKeyHash` and `PosixTime` fields. There is **no**
`--language-version` flag — locked is the only CLI path.

## Locked capabilities 1–12

(EP-PASCARD FAM-1; every cell through the pinned `pluc`.)

| # | Capability | Policy call / construct |
|---|------------|-------------------------|
| 1, 12 | Redeemer `case` dispatch (constr and integer tags) | `case ctx.Redeemer of …` |
| 2 | Bytes equality | byte-string `=` operands |
| 3 | Value views | `ValuePaidToAtLeast(ctx.TxInfo, key, min)` |
| 4 | Mint views | `MintsExactlyOne(ctx.TxInfo)`, `AuthoritySpent(ctx.TxInfo, txid, index)` |
| 5 | Redeemer sha256 | `Sha256(ctx.TxInfo, digest)` |
| 6 | Open-bound time | `StartsAtOrAfter(ctx.TxInfo.Validity, deadline)`, `SignedBy(ctx.TxInfo, key)` |
| 7 | Integer datum reads + comparisons | `Int` datum fields, comparison operands |
| 8 | `OutputDatum` continuation reads | datum reads off outputs |
| 9 | Reward credential | `RewardCredIs(ctx.ScriptInfo, key)` — payload bytes only |
| 10 | Redeemer-field reads | typed `ctx.Redeemer` field projections |
| 11a | Raw `Bytes` datum fields | `Bytes` datum fields as operands |
| 11b | Explicit-preimage sha256 | `Sha256Of(ctx.TxInfo, preimage, digest)` |

Boolean connectives compose legs (`and`/`or`/`not`/`if`-`then`-`else`):
a false leg runs the other branch, while malformed shapes, overflow and
duplicate mint/authority entries stay located rejects. A locked program
without a cast is R2 (no purpose check; only `ValuePaidToAtLeast`,
`Sha256`, `Sha256Of` and comparisons keep it); every other leg needs a
purpose cast — any cast satisfies, and the `PASC-EP-E008` error names the
`Spending` cast as the usual fix — and the flat older-route form defaults
to spending. Minting-cast value programs (e.g. `MintsAssetAtLeast` under
`ctx.ScriptInfo as PlutusV3.MintingScript`) are new documented capability
(user decision 2026-11-21): the cast rejects every foreign purpose; the
full compiling example with its `pluc` accept/reject pair is in `USAGE.md`.

Decoding-strictness posture (Fable review r11 NB-3, pinned by the twin
batteries): walks read only the fields they need, so unread fields
accept on both routes — `TxCert` with 1 or 3 fields where 2 are
expected accepts on the governance twins, and a `Credential` with an
extra field accepts on `OwnHashIs` on both routes (a two-field
`Credential` payload rejects on the `RewardCredIs` leg on both routes).
The value/Ends twins re-spelled with the `Spending` cast (lane 88 r12)
reject wrong-purpose `ScriptInfo` exactly like the older
Spending-default programs; lane 88 r13 (user decision 2026-11-18)
extends the cast rule to every value leg, `EndsBefore`/`EndsAtOrBefore`
and, by audit, `SignedBy`/`StartsAtOrAfter`/`StartsAfter` (any cast
satisfies, user decision 2026-11-21), and makes the policy-id slot a key
slot: a declared `PaymentKeyHash('<56 hex>')` constant or a `PaymentKeyHash`
parameter (quoted strings refuse `PASC-P5-E005`).

Authority-txid slot (lane 88 r21, user decision 2026-11-23, ADDENDUM 12
(8)): `AuthoritySpent(ctx.TxInfo, txid, index)` accepts only a quoted
64-hex literal (decoded to 32 bytes; upper/mixed case accepted) — at
runtime the baked bytes are compared against the ledger inputs. A
32-byte declared constant or parameter (ADDENDUM 12 (8) origin (ii))
has no PasCard spelling today: the only byte constant is
`PaymentKeyHash('<56 hex digits>')`. Any other compile-time-known byte
value — a quoted literal of another width, a 64-character non-hex
string, a 28-byte key const — refuses located `PASC-EP-E015`, through
direct requires, routine substitution, `if` branches, `case` arms and
`not`/`and`/`or`, at default and `-O1` (a dead check can no longer
compile). Ledger reads, script parameters, integers, unbound names and
calls keep `PASC-EP-E008`. Real compiler output (exit 1, no artifact):

```
authority_txid_short.pascard:10:38: error: [PASC-EP-E015] quoted authority TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters after unescaping
authority_txid_keyconst.pascard:12:38: error: [PASC-EP-E015] authority TxId must be exactly 64 hexadecimal characters (32 bytes): declared constant 'ben' holds 28 bytes (a PaymentKeyHash key), not a 32-byte TxId
```

## Product examples

| File | Shape |
|------|--------|
| `shared_signer.pascard` | Single-key gate (`SignedBy` const) |
| `shared_signer_count.pascard` | Fixed 2-of-3 as pairwise `SignedBy` and/or |
| `shared_valid_from.pascard` | Validity lower bound (`StartsAtOrAfter`) |
| `canonical_threshold_v2.pascard` | FC03 multisig threshold (same pairwise shape) |
| `../family/contracts/*/pascard/` | Family ports: FC00 accept-all, FC01 vesting (claim/port/refund), FC03 threshold, FC05 cancel, FC07 gift |

## Release evidence — one accept/reject pair per Plutus V3 purpose (ADDENDUM 12(4), lane 88 r25)

Every purpose PasCard claims has a tracked program below, compiled with
the public CLI (no debug env vars) at default and `-O1`, applied with
the pinned `pluc` to a REAL Plutus V3 `ScriptContext` fixture (real
`ScriptInfo` subject — real `TxCert` constructor, `ScriptCredential`
staking subject, real `Voter` + `GovernanceActionId`, real
`ProposalProcedure` — and the purpose's real `TxInfo` ledger entries,
rendered to pluc's `(con data ...)` argument; lane 88 r29, the
fixture-authenticity rule). Each program tests a REAL condition of the
transaction for its purpose, not only the purpose tag. Accept asserts
`(con unit ())`; reject asserts evaluation failure (fail closed).
PasCard supports all six V3 purposes — no purpose refuses. Durable proof:
`make test-pascard-purpose-evidence`
(`test/pascard/test_purpose_evidence.ml`, 16 cells incl. per-row
always-accept/always-reject mutants, also in `make test-pascard`).

| purpose | program | accept fixture | reject fixture + reason | default | -O1 |
|---|---|---|---|---|---|
| Spending | `shared_signer.pascard` | ben signer present | stranger signer (wrong signer) | ACCEPT 5913047/29294 | ACCEPT 32075511/128718 |
| Minting | `purpose_minting.pascard` | one-shot mint of own policy | empty mint (missing mint); spending ctx (wrong purpose) | ACCEPT 7419049/30335 | ACCEPT 26549034/104262 |
| Rewarding | `purpose_rewarding.pascard` | `ScriptCredential` + 2000000 withdrawal (`RewardCredIs` + `WithdrawsAtLeast`) | other script credential; 1999999 withdrawal (below minimum); spending ctx (wrong purpose) | ACCEPT 10410974/44067 | ACCEPT 28601718/111370 |
| Certifying | `purpose_certifying.pascard` | RegStaking `ScriptCredential` cert, kind + credential; RegStaking with Just 2000000 deposit | UnRegStaking cert (wrong kind); spending ctx (wrong purpose) | ACCEPT 8275365/22834 | ACCEPT 21176478/73687 |
| Voting | `purpose_voting.pascard` | CommitteeVoter `ScriptCredential` voter, kind + credential | other script credential; DRepVoter (wrong kind); spending ctx (wrong purpose) | ACCEPT 8027295/22338 | ACCEPT 19190356/65560 |
| Proposing | `purpose_proposing.pascard` | InfoAction procedure with 1000 deposit, action + deposit | 999 deposit (below minimum); spending ctx (wrong purpose) | ACCEPT 7547196/30597 | ACCEPT 29156310/113735 |
| R1 (no purpose) | `always_accept.pascard` | spending ctx; minting ctx (accepts any argument) | n/a: accepts all (PASC-W001 warns once per compile) | ACCEPT 64100/500 | ACCEPT 64100/500 |

(Costs are `cpu/mem` per `--costs-stdout`; fees are not a release gate
per ADDENDUM 12(5).)

`canonical_claim_v2.pascard`, `canonical_recovery_vault.pascard` and
`shared_paid_to.pascard` are locked-surface programs and compile (they
are the STOP pairs, with verdict agreement on the 33-context battery);
the FC02/FC04/FC05-vault+claim/FC06 family ports are likewise locked
and compile. Nothing else compiles: since lane 88 r22 (commit
`608edcfb2`) the older-route cluster is deleted, so any source that is
not the locked surface — canonical v2, Menhir script-record/narrowing,
teaching, legacy line DSL — refuses on the product route with ONE
located diagnostic, exit 1, and no artifact (14-cell injected-fault
matrix, `T/l88-pascard/r22/faults.md`: every older fault refuses 1:1;
locked faults fail located `PASC-EP-E001`). Lane 88 r26 additionally
removed the retired host-IR units from the installed library itself
(Menhir chain, Ast/Lower, Pretty, host eval/codec, Bound_coll, Assign,
Script_record, Datum_bound — test-only `pascard_legacy_regression`
library now, not installed):

```
/tmp/old.pascard:1:1: error: [PASC-SURFACE-RETIRED] older PasCard surface is not supported; write the locked surface instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry casts - see examples/pascard/README.md for the supported shape
```

## CLI

## Always-accept scripts (R1)

An R1 script declares no purpose and reads no context:
`program AlwaysAccept; plutus v3; begin accept end.` (no `params`; any
name, layout, letter case, `(* … *)` comments, or trailing `;` after
`accept`). It compiles to `(lam ctx (con unit ()))` and accepts every
transaction. Every `compile` (all `-O` levels) and `check` carries one
located warning `[PASC-W001]` on stderr — exit stays 0 and the artifact
is unchanged (user decision 2026-11-23, ADDENDUM 13(6); registered in
`USAGE.md` Scope). R2 bare (`params` without cast) DOES warn with one
located `[PASC-W001]` (since r28); entry-cast programs get no warning.
Real compiler output (exit 0):

```
$ pascard compile always_accept.pascard -o always_accept.uplc
always_accept.pascard:1:9: warning: [PASC-W001] this script accepts every transaction (no purpose declared)
warning: [BE-UPLC-STRUCT-W] summary: MissingErrorHandler x2 (post-opt x1, pre-opt x1); rerun with --verbose for the full list
warning: [BE-UPLC-STRUCT-W] summary: UnusedBinding x2 (post-opt x1, pre-opt x1); rerun with --verbose for the full list
stamp=[RESIDUAL-SC] ok
```

## CLI

```bash
make pascard
dune exec -- pascard compile examples/pascard/shared_signer.pascard -o /tmp/a.uplc
dune exec -- pascard parse examples/pascard/shared_signer.pascard
```

### Compile all product examples

```bash
make examples-pascard
make test-pascard-examples   # alias gate
```

## Legacy archive

Historical v1 line DSL, Wirth/teaching Pascal, and residual `require-tx-*`
samples live under [`legacy/`](legacy/README.md). They are **not** compiled
by the Makefile or the public CLI; passed to `pascard compile`/`check` they
refuse with the located `[PASC-SURFACE-RETIRED]` diagnostic above (exit 1,
no artifact).

## Library path (unsupported)

The PasCard OCaml library is internal and unsupported. Do not link
`cabol.pascard` (including `Pascard`, `Residual_sc`, and the
`compile_vault_s3_*` builders) from your own code; use the `pascard`
executable instead (`pascard compile` / `pascard check`).

## Test suite

```bash
make test-pascard
```

## Related docs

- `examples/pascard/legacy/README.md` — retired surfaces (non-build archive)
- `lode/language-family/SURFACE-RETIREMENT-POLICY.md`
- `lode/language-family/m3/PASCARD-C01-ROADMAP.md`
