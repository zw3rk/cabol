# Research: Implementing an AMM in CABOL

*Drafted 2026-05-19.* Scoping document for "how would we build a
constant-product AMM on Cardano using CABOL?" The goal is to map
existing CABOL surface to the AMM problem space, identify the
concrete language/runtime gaps that block a deployable contract,
and propose a staged implementation path.

This is research, not a plan; nothing here is committed scope
until the next-action decisions at the bottom are made.

---

## 1. AMM background

An Automated Market Maker is a smart contract that holds a
liquidity pool of two (or more) tokens and lets users swap one
for another at an algorithmically determined price. We focus on
the **constant-product** family (Uniswap V2-style) because it's
the canonical demo:

> Invariant: `reserve_A × reserve_B = k`
>
> After a swap of `Δx` of token A for `Δy` of token B (minus fees),
> the new reserves `(reserve_A + Δx, reserve_B − Δy)` must
> preserve the invariant `(reserve_A + Δx) × (reserve_B − Δy) ≥ k`,
> with equality when fee = 0.

A 0.3% fee adds `Δx · 0.997` of effective input, growing `k`
slightly on every trade — that's how liquidity providers earn.

Alternatives (stable-swap, weighted, concentrated liquidity) are
out of scope; they're harder, not different in kind from the
features they exercise.

---

## 2. Cardano-specific design (eUTxO model)

Unlike Ethereum's account model, on Cardano the AMM **doesn't
live as long-running state** — it lives as a UTxO at a script
address, and every swap consumes that UTxO and produces a fresh
one with updated state. The validator's job is to certify that
the produced UTxO is a "fair" successor of the one being spent.

A typical swap transaction:

```
  consumes:                                produces:
    pool_in @ script                         pool_out @ script
      datum = (reserve_A, reserve_B, ...)      datum = (reserve_A', reserve_B', ...)
      value = { token_A: reserve_A,            value = { token_A: reserve_A',
                token_B: reserve_B,                      token_B: reserve_B',
                ada: min_ada }                           ada: min_ada }
    user_input @ user                        user_output @ user
      value = { token_A: Δx, ada: ... }        value = { token_B: Δy, ada: ... }
```

The validator receives this whole transaction as its
`ScriptContext` and must verify, for the swap input direction
(token_A → token_B):

1. `reserve_A' = reserve_A + Δx`
2. `reserve_B' = reserve_B − Δy`
3. `(reserve_A + Δx) × (reserve_B − Δy) ≥ reserve_A × reserve_B`
   (invariant; with fee adjustment for accrual)
4. `pool_out.address = script_address` (UTxO stays at the pool).
5. `pool_out.datum.reserves = (reserve_A', reserve_B')`
6. `pool_out.value` contains the right amounts of token_A and
   token_B (matches the datum claim, plus min-ADA).
7. `user_output` exists, addressed to the user, with `Δy` of
   token_B.
8. `Δy ≥ user_min_output` (slippage protection, from the
   redeemer).

Pool identity is typically nailed down by holding a unique NFT in
the pool UTxO. The minting policy that creates that NFT is itself
a CABOL contract — for this research we assume the NFT is
already minted and just focus on the pool validator.

---

## 3. CABOL feature inventory (what we have today)

| Need | CABOL surface | Notes |
|---|---|---|
| Read datum fields | LINKAGE level-01 record + sub-fields | Works end-to-end. |
| Read redeemer fields | Same | Same. |
| Integer arithmetic | `COMPUTE x = a * b / c`, ADD/SUB/MUL/DIV | Tested at PIC S9(18) (`defi-staking-example` already does multiplicative reward math). |
| Conditional branching | IF / EVALUATE | Works. |
| Iterate inputs | `INSPECT INPUTS TALLYING …` + `LENGTH OF` | Recently added. |
| Verify minted value matches expected | `ASSERT MINTED-VALUE IS <id>` | Whole-Value compare via `PEqualsData`. |
| Verify output[N] matches expected | `ASSERT OUTPUT N HAS-VALUE / HAS-DATUM / MATCHES` | Whole-field compare via `PEqualsData`. |
| Signature verification | `VALIDATE SIGNATURE OF <pkh>` + `CALL "verify-ed25519-signature"` | Works. |
| Cryptographic hashes | `CALL "sha256"`, `"blake2b_256"`, `"keccak_256"`, etc. | Works. |
| Time-range checks | `VALIDATE TIME-RANGE IS AFTER / BEFORE <ts>` | Works. |
| Bool flags in CALL | TRUE / FALSE operand literals (added today) | Just landed. |
| Bytestring ↔ Integer conversion | `CALL "integer-to-bytestring"` / `"bytestring-to-integer"` | Works. |

The **arithmetic + control-flow layer** of an AMM is fully
expressible today. The **observation layer** — pulling out
specific amounts and addresses from the ScriptContext — is where
the surface tightens.

---

## 4. Concrete gaps

### Gap 1: No `(CurrencySymbol, TokenName) → Integer` lookup

The single biggest blocker. `TxOut.value` is a
`Map<CurrencySymbol, Map<TokenName, Integer>>`. To verify that
`pool_out.value` carries `reserve_A'` of token_A, you must look up
two layers of map and extract the integer. CABOL exposes:

- `ASSERT MINTED-VALUE IS <id>` — compares the **whole** mint Map
  for byte-equality against an `<id>` Data. Useful when the
  expected value is known up-front but not when the validator
  has to *compute* the expected new reserves.
- `INSPECT … FOR ANY ASSET OF <policy>` — counts how many entries
  exist under a policy, not their amounts.

There's no lookup primitive. The UPLC builtins `unMapData` +
list-iterating `headList`/`tailList` + comparing each `fstPair`
against the target CS would work, but expressing that pattern in
CABOL today requires hand-coding a PERFORM-VARYING walk over the
list-of-pairs — possible, very verbose, and easy to get wrong.

**What's needed:** a CABOL primitive that lowers to two layered
map lookups, e.g.

```
CALL "value-of-asset"
   USING <output_value> <policy_id> <token_name>
   RETURNING <amount>.
```

(See `src/cps/transform_validate.ml:428-533` for the existing
nested-map iterator — `InspectAnyAsset` already walks both
layers, just for counting rather than extraction. A new builder
that returns the matched inner integer is ~50 lines.)

### Gap 2: No TxOut.address extraction

The validator needs to assert `pool_out.address = script_address`
so a user can't sweep the pool to their own wallet. The
mechanical lowering is identical to the existing
`AssertOutputHasValue` (`transform_validate.ml:213-221`) — both
walk the same `outputs[N] → TxOut Constr` chain, just project
field 0 (address) instead of field 1 (value). Currently
unexposed in CABOL surface. Adding it is small:

```
ASSERT OUTPUT 0 HAS-ADDRESS <id>     (* whole-address compare *)
```

or, more useful for AMM-style identity checks:

```
ASSERT OUTPUT 0 ADDRESSED-TO <id>    (* same thing, just an alias *)
```

### Gap 3: Partial output-datum field extraction

`ASSERT OUTPUT N HAS-DATUM <id>` compares the whole datum
byte-for-byte. The AMM needs partial reads from the pool's NEW
datum — specifically `reserve_A'` and `reserve_B'` — to verify
they reflect the swap.

Two paths:

1. **Construct the expected new datum in CABOL** and compare via
   `HAS-DATUM`. This requires CABOL to be able to build a `Data`
   value structurally (Constr 0 [I reserve_A', I reserve_B']).
   We don't have a constructive surface for that today — datums
   are *read* via LINKAGE, never *built*.
2. **Add a partial-extract surface**: treat output[N].datum as if
   it were a LINKAGE record and let the user reach into its
   fields. Bigger feature; reuses the existing `with_iter_list`
   destructuring path; would need to introduce a way to declare
   the output datum's expected shape.

Path 1 is the smaller language change (it's a Data-construction
syntax); path 2 is the more idiomatic CABOL surface.

### Gap 4: Wide-integer arithmetic untested

The product `reserve_A × reserve_B` overflows in 64 bits when
both reserves are large. UPLC integers are arbitrary-precision,
so the math itself is fine; the question is whether
`PIC S9(36) COMP-5` round-trips correctly through CABOL → CPS →
UPLC. The lexer accepts any digit count (`src/lsp/lsp_utils.ml:699-770`
parses without bound), but no test exercises 36-digit values.
**Action:** write a test contract that multiplies two
PIC S9(18) values into a PIC S9(36) target and round-trips via
pluc.

### Gap 5: Script address as a known constant

To compare `pool_out.address` against the script's own address,
the validator needs to know its address. On Cardano, that's the
hash of the script's bytecode — a value the validator can't
compute about itself (chicken-and-egg). The standard pattern is:
the address is passed in as a parameter at compile time (a
"parameterised script"), so the contract is monomorphic to a
single script address.

CABOL supports this *if* parameters can be expressed in a
LINKAGE-like surface that's separate from the per-call
ScriptContext. We have `SELECT UTXO-REFERENCE`, which lets a
hex literal bake into the contract; an analogous
`SELECT SCRIPT-ADDRESS ASSIGN TO "addr1q..."` would solve this.
(May already work via `SELECT SCRIPT-HASH` — needs verifying.)

---

## 5. Implementation strategies

Three flavours, picked depending on how much language surface to
add.

### Strategy A — "Maximalist": dedicated AMM surface

Add CABOL constructs purpose-built for AMM-style validation:

- `EXTRACT-AMOUNT FROM OUTPUT(N) WHERE POLICY = <id> AND NAME = <id> RETURNING <var>`
- `ADDRESS OF OUTPUT(N) → <var>`
- `EXPECTED-DATUM OF OUTPUT(N)` block to declare and check
  output-datum fields by name.
- `SELECT SCRIPT-ADDRESS ASSIGN TO …`

Pros: AMM contract reads like business logic, no boilerplate.
Cons: 200–400 lines of grammar + transform work, golden corpus
churn, locks the language into AMM-specific shapes.

### Strategy B — "Minimalist": CALL builtins + existing patterns

Add CALL builtins:

- `CALL "value-of-asset" USING <value> <policy> <name> RETURNING <amount>`
- `CALL "address-of-output" USING <n> RETURNING <address>`
- `CALL "datum-field-of-output" USING <n> <field-idx> RETURNING <var>`

Pros: ~150 lines on the CALL dispatcher pattern we already
have. Reuses the table-driven `transform_call_stmt`.
Cons: less idiomatic surface; the AMM contract reads like a
sequence of CALLs.

### Strategy C — "User-space": write helpers in pure CABOL today

Use PERFORM VARYING + LENGTH OF + existing UnMapData/UnConstrData
primops to walk the value map manually. Possible right now, but
each AMM author re-implements the same 30 lines of map-walking.

Pros: zero language work; ship today.
Cons: every AMM author writes the same loop; bugs in the loop
are subtle and propagate.

---

## 6. Staged plan

Suggested sequencing if we want a deployable AMM example:

### Stage 1 — Demonstration AMM (no Value surgery, datum-only state)

Pool reserves live **only** in the datum, not in the actual
UTxO Value. The validator checks:

- New datum has `reserve_A' = reserve_A + Δx` and
  `reserve_B' = reserve_B − Δy`.
- `reserve_A' × reserve_B' ≥ reserve_A × reserve_B`.
- `Δy ≥ user_min_output`.

**CABOL features needed:** all already exist except possibly
PIC S9(36) round-trip (Gap 4). One quick test contract proves or
disproves.

**Caveat:** This is **not a deployable AMM** — anyone can mint
arbitrary tokens at the pool address because we never verify
the actual UTxO Value. Pedagogical only.

**Implementation cost:** one CABOL contract + the S9(36) test.

### Stage 2 — Value-aware AMM (Strategy B builtins)

Add `value-of-asset` + `address-of-output` CALL builtins.
Pool validator additionally verifies:

- `pool_out.address = script_address` (Gap 2 → Gap 5).
- `pool_out.value.<token_A> = reserve_A'` (Gap 1).
- `pool_out.value.<token_B> = reserve_B'` (Gap 1).
- `user_output.value.<token_B> = Δy` (Gap 1 again).

**Implementation cost:** ~150 lines of CPS + new CABOL CALL
surface + `SELECT SCRIPT-ADDRESS` parameterisation + one fuller
test contract.

### Stage 3 — Native AMM surface (Strategy A, if we like it)

Promote the most-used patterns to dedicated CABOL syntax. Only
worth doing if real users want to write AMM-style contracts and
the CALL surface feels too low-level. Wait for signal.

---

## 7. Open questions before committing

1. **Stage 1 a real goal or just a learning artifact?** A
   datum-only AMM doesn't deploy. If we want it as a teaching
   example, that's fine; if we want a deployable demo, Stage 2
   is the floor.
2. **Strategy A vs B preference.** I lean B (CALL-based) — it's
   smaller, less invasive, and lets us learn what real AMM
   contracts feel like before committing to dedicated syntax.
3. **Output-datum partial reads.** Path 1 (construct + compare)
   vs Path 2 (treat output datum as inline LINKAGE). Path 2 is
   the bigger feature but matches the way CABOL already reads
   input datums, so it might be the right symmetry.
4. **`SELECT SCRIPT-HASH` vs new `SELECT SCRIPT-ADDRESS`.** The
   former is documented as resolved (GAP-M10) and binds the
   script's own hash. Does it suffice for address comparison?
   Worth a check before adding new surface.
5. **Pool-identifying NFT.** A real AMM needs an NFT in the pool
   UTxO to prove pool identity. That's a *minting policy*
   contract, separate from the *spending validator*. Out of
   scope for the initial demo but should be mentioned to anyone
   reading the example.

---

## 8. Next concrete actions (if pursuing)

1. **Write a one-off PIC S9(36) test contract** — verifies the
   wide-integer arithmetic path. Cheap. (Resolves Gap 4.)
2. **Check whether `SELECT SCRIPT-HASH` produces a comparable
   binding for output-address equality.** Read
   `lode/GAPS.md` GAP-M10 + look at `transform_validate.ml`'s
   SELECT handling.
3. **Sketch the Stage-1 demonstration AMM** as a `.cabol` file —
   even if not deployable, the act of writing it will surface
   smaller gaps we haven't enumerated.
4. **Spec the Stage-2 CALL builtins** (`value-of-asset`,
   `address-of-output`) before coding. The shape of `value-of-asset`'s
   inputs matters: do we pass a `(Map Data)` directly, or do we
   pass the output index and let the builtin pull the value
   itself? Latter is friendlier; former is more composable.

None of these are committed. This document exists so the next
session can pick up the thread.

---

## 9. Progress update (2026-05-19, post-Stage-1)

### Resolved while writing Stage-1

The act of writing `test/contracts/amm_demo.cabol` and
`test/contracts/wide_integer_test.cabol` shook out three bugs
in CABOL itself. They've all been fixed:

- **Gap 4 (wide-integer round-trip) — confirmed working.** PIC
  S9(18) × S9(18) → S9(36) via `(a×b)/b = a` round-trips
  cleanly through pluc. `wide_integer_test.uplc` evaluates and
  `O3` is now fold-correct after the overflow fix below.

- **88-level condition names against LINKAGE fields didn't
  unwrap.** `CondIdentifier`'s lowering called PEq on a
  Data-typed LINKAGE field vs. an Integer constant — pluc
  rejected with `Type mismatch: Expected integer constant`. Fix
  in `transform_expr.ml` now unwraps via PUnIData (or
  PUnBData for bytestring VALUEs) when the underlying variable
  is a LINKAGE field, and correctly dispatches PEqualsByteString
  vs. PEq based on the condition value's type. This was a real
  latent bug — would crash any contract that used a level-88
  flag on a LINKAGE-resident discriminator. `set_test` regenerated
  goldens (now uses `equalsByteString` for `VALUE "Y"` / `"N"`
  instead of the previous incorrect `equalsInteger`).

- **AST pretty-printer emitted `SWAP-A-TO-B ()` for bare
  condition-name references.** The `CondIdentifier` formatter
  used `"%s (%s)"` even when `var_name` was empty, breaking
  the roundtrip test. Fixed to emit just the bare name; the
  qualified case (`name OF parent`) is preserved.

- **O3 constant folder silently overflowed OCaml native int on
  wide multiplications.** `999999999999999999 * 999999999999999999`
  was computed as `int` and overflowed to a wrong value, then
  baked into the UPLC. Fix: `add_no_overflow` / `sub_no_overflow`
  / `mul_no_overflow` return `None` when the operation would
  overflow OCaml int; `fold_constants` falls back to a runtime
  TPrimApp in that case so UPLC's arbitrary-precision bigint
  handles the math at evaluation time. Now `wide_integer_test`
  passes at O3 and the O3-correctness suite is 41/41.

### Shipped artifacts

- `test/contracts/wide_integer_test.cabol` — S9(36) round-trip
  smoke test.
- `test/contracts/amm_demo.cabol` — Stage-1 datum-only
  constant-product AMM. ~130 lines. Five pluc-integration
  scenarios driven by `scripts/test_pluc_integration.sh`:
  A→B accept, B→A accept, slippage reject, proposed-disagrees
  reject, zero-input reject. Same five at O3.
- `scripts/test_o3_correctness.sh` contract list extended.
- `scripts/test_pluc_integration.sh` extended with the AMM
  scenarios.
- This document and `lode/STATE.md` updated to reflect post-AMM
  state. Test counts: pluc-integration 35 → 41, O3 35 → 41,
  blueprints 48 → 50, golden UPLC 49 → 51, contracts 48 → 50.

### Remaining work for a deployable AMM (still open)

- **Gap 1: (CS, TN) → Integer lookup.** Not addressed.
- **Gap 2: TxOut.address extraction.** Not addressed.
- **Gap 3: partial output-datum field extraction.** Not
  addressed.
- **Gap 5: SELECT SCRIPT-ADDRESS surface.** SELECT SCRIPT-HASH
  binds a comparable hash; need address-structure projection
  on the output side to compare.

These four are the path to a *deployable* AMM (Stage 2). The
research path is laid out in §5–§6 above; the open shape
questions in §7 still apply.

---

## 10. Stage-2 closure (2026-05-19, second pass)

Stage 2 shipped as a deployable contract. The three primitives
were added via Strategy B (CALL builtins + dedicated ASSERT
variants) since they composed cleanly with existing surface:

**Gap 1 — `CALL "value-of-output-asset"`** (commit thread:
add value-of-asset). Walks `txInfo.outputs[N].value` (Map<CS,
Map<TN, Int>>) via two nested fix-combinator pair-walkers and
returns the integer amount, or 0 on absent (CS, TN). Implemented
in `transform.ml` orchestrating a new
`Transform_v3_helpers.bind_pair_lookup` reusable for any
list-of-pairs lookup.

CABOL surface:
```
CALL "value-of-output-asset" USING N policy name RETURNING amount.
```

N must be an integer literal (statically indexes the outputs
list). policy and name are bytestring operands, internally lifted
via PBData. Test contract `value_of_asset_test.cabol` covers
five cases including absent-key fallbacks.

**Gap 2 — `ASSERT OUTPUT N AT SCRIPT-HASH <id>`.** New ASSERT
variant `AssertOutputAtScriptHash`. Drills into
`outputs[N].address.payment_credential`, checks tag == 1
(ScriptCredential, not PubKeyCredential), and verifies the inner
hash equals the Data ByteString bound by `SELECT id ASSIGN TO
SCRIPT-HASH "…"`.

While implementing this, found and fixed:
`lift_identifier_to_data` didn't recognise SELECT SCRIPT-HASH
bindings as already-Data — it would PIData-wrap and crash with
"Type mismatch". Added `ctx.select_script_names` and the lookup
short-circuit. Test contract `assert_at_script_test.cabol`
covers script-match / pubkey-credential / wrong-hash.

**Gap 3 — `ASSERT OUTPUT N HAS-DATUM-CONSTR tag WITH a AND b`.**
New ASSERT variant `AssertOutputDatumConstrI2`. Builds
`Constr tag [I a, I b]` inline (via PIData + PMkCons +
PConstrData) and compares against the unwrapped inner datum at
`outputs[N].datum`. Used to verify the pool's NEW datum reflects
the computed new reserves without needing partial-datum
extraction surface.

**Gap 5 — script-address parameterisation.** Covered by SELECT
SCRIPT-HASH (existing). No new surface needed.

**Stage-2 deployable contract:** `test/contracts/amm_stage2.cabol`
combines all three. Verified pluc behaviour on 4 scenarios
(accept / pool-redirected / value-tampered / datum-tampered) at
both O1 and O3.

Test count deltas:
  pluc-integration: 41 -> 49  (5 new AMM/value scenarios + 3 AT-SCRIPT)
  O3 correctness:   41 -> 49  (same set at O3)
  pluc-parse:       51 -> 54  (3 new golden contracts)
  blueprints:       50 -> 53

### What's still open

- **Partial output-datum field extraction** (Gap 3 path 2). The
  Constr-I2 ASSERT is enough for the 2-int-field case but
  doesn't scale to richer datum shapes (e.g. pools with LP-token
  total, last-update slot, fee rate). The natural next step is
  either:
  - Treat output[N].datum like an inline LINKAGE record so
    sub-field access works the usual way (path 2 in §4).
  - Add an inline ASSERT-DATUM with a variadic field list:
    `ASSERT OUTPUT N HAS-DATUM-CONSTR tag WITH op1, op2, op3, …`.
- **LP-token minting policy** for pool identity NFTs and
  liquidity-provider receipts. A separate validator (minting
  policy script).
- **Multi-pool routing.** Real DEXes chain swaps across pools;
  needs cross-validator coordination patterns not yet exercised
  in CABOL examples.
