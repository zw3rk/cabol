# LANE REPORT — I-K (karda own-script identity + credential equality)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ik-gap01`, branch
`family/ik-gap01` (branch point / diff base: controller HEAD
`ac04a625e`, the W2 dispatch point). Work order: `work-orders/WO-I-K.md`;
laws: `work-orders/COMMON-LAWS.md`.

## 1. Summary

The V-K lane shipped the karda checked value views
(`tx[`domain;`key(args)]`) with the symbolic `` `script `` party parsing
but refusing at typing (`KARD-E2705`), explicitly deferred to this lane.
This lane lands the own-script identity: `` `script `` is now sanctioned
in **party slots** (outputs/inputs at MY script) and **policy-id slots**
(my own policy's token), with the running script's own credential derived
from the ScriptContext's script info — never a literal, never a label
hash. No grammar change: the argument already parsed; typing, lowering,
and the refusal set changed (additive).

View set shipped (own-identity forms over the 3 VK domains; consumption
law unchanged — require comparisons `>=` / strict `>`, composed with
`&` / `|`):

```
tx[`outputs;`lovelace_at(`script)]         Scalar Lovelace
tx[`outputs;`asset_at(`script;"cs";"tn")]  Scalar Integer
tx[`outputs;`count_at(`script)]            Scalar Integer
tx[`inputs;`lovelace_at(`script)]          Scalar Lovelace
tx[`inputs;`asset_at(`script;"cs";"tn")]   Scalar Integer
tx[`inputs;`count_at(`script)]             Scalar Integer
tx[`outputs;`asset(`script;"tn")]          Scalar Integer (own policy)
tx[`mint;`asset(`script;"tn")]             Scalar Integer (own policy)
```

Files touched (all inside the ACL):

- `src/karda/typed.ml` / `typed.mli` — new `identity_source`
  (`Fixed of Bytes.t | Own_script`); `view_party.party : identity_source`;
  cs slots of `View_asset_at` / `View_asset_anywhere` / `View_mint_asset`
  widen from `Bytes.t` to `identity_source`; `check_value_view` accepts
  `` `script `` in party and policy-id slots, refuses it in the token-name
  slot (located `KARD-E2701`); `KARD-E2705` (the provisional refusal)
  retires, noted in the doc comment.
- `src/karda/value_view.ml` — the lowering: `derive_own_credential`
  (script-info unpack; spending branch resolves the own `TxOutRef` against
  `TxInfo.inputs` with a complete no-cap walk and requires the Script
  payment credential; minting branch takes the currency symbol; anything
  else is a located-shaped CEK failure); `find_own_input` (the spending
  resolution walker); `when_at_party` (generalizes the WO-VK
  `when_at_pubkey`: constructor-tag check + bytewise payload `equalsData`);
  `with_identity` / `with_party_data` (identity arguments as Data terms);
  `view_amount ~own`; `bind_context` also binds the script-info field;
  `build_program` derives the own hash once per require when any atom
  mentions it, and never derives it otherwise.
- `src/karda/audit_plan.ml` — `Value_view` row rendering for the new
  identity sources (`Fixed` bytes unchanged byte-for-byte; `Own_script`
  renders `own-script`).
- `test/karda/test_ik_own_script.ml` (new, 10 suites);
  `test/karda/dune`; `test/karda/test_value_views.ml` (the WO-VK
  provisional E2705 pin flips to check-positive, with the positive
  semantics pinned in the new suite); `test/karda/installed_api_baseline.json`
  (`typed.mli` digest refresh; `value_view.mli` is byte-identical).

Commits (on `family/ik-gap01`, no attribution trailers):

1. `5a852d850` — karda own-script identity: script-symbol party and
   policy-id views (grammar-neutral).
2. `ebc8f06de` — karda own-script identity: value-level tests +
   installed-api digest.
3. `86bb290c1` — karda own views: lift literal party payloads to Data
   before equalsData (regression fix caught by the WO-VK suite; see §6.4).
4. this commit — the lane report.

## 2. Semantics table

Own identity derivation (shared by every row): the ScriptContext's script
info (field 2) carries the running validator's identity. **Spending**
ScriptInfo = Constr 1 [TxOutRef; Maybe Datum]: the own TxOutRef is
resolved against `txInfo.inputs` (a complete, no-cap fix walk comparing
TxOutRefs as Data — bytewise tx id, integer index); the resolved output's
payment credential must be the Script credential (Constr 1 [B hash]) and
its payload is the running script's hash. **Minting** ScriptInfo =
Constr 0 [CurrencySymbol]: the currency symbol is the minting script's own
hash. The hash is derived once per require and shared by every own view in
the predicate.

| Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `` tx[`outputs;`lovelace_at(`script)] `` | — | Scalar Lovelace | derives the own hash, then the outputs walk matches each output's payment credential typed (Script tag 1) and bytewise (payload `equalsData`), summing the ADA `("","")` asset entries | malformed own derivation → CEK failure (fail-closed); absent → 0; malformed Value → CEK failure |
| `` tx[`outputs;`asset_at(`script;cs;tn)] `` | cs 56-hex, tn even-length hex ≤ 32 B | Scalar Integer | same typed/bytewise party match with the (cs, tn) asset refs | as above; absent (party, asset) → 0 |
| `` tx[`outputs;`count_at(`script)] `` | — | Scalar Integer | lane-owned count walker, 0/1 delta per output at the own credential | as above; absent party → 0 |
| `` tx[`inputs;`lovelace_at(`script)] `` | — | Scalar Lovelace | same party match over resolved input TxOuts (TxInInfo field 1) | as above |
| `` tx[`inputs;`asset_at(`script;cs;tn)] `` | as outputs-asset-at | Scalar Integer | same over inputs | as above |
| `` tx[`inputs;`count_at(`script)] `` | — | Scalar Integer | count walker over inputs (the findOwnInput shape: ≥ 1 = "my own input is spent") | as above |
| `` tx[`outputs;`asset(`script;tn)] `` | tn even-length hex ≤ 32 B | Scalar Integer | no-address-filter outputs sum walker with the policy id = the derived own hash (role-token "my own policy's token" reading) | malformed own derivation / Value → CEK failure; absent token → 0 |
| `` tx[`mint;`asset(`script;tn)] `` | tn | Scalar Integer | substrate `mint_asset_value_lookup` two-level pair lookup with the policy id = the derived own hash | malformed mint → CEK failure; absent token → 0; burn reads negative |

Consumption law (unchanged from WO-VK): a view is a read, not a fold —
require comparisons against integer literals (`>=`, strict `>` per
KRD-16), composed with `&` / `|`; anything else is the located `KARD-E2704`
refusal. Credential equality is **typed**: the match requires the
constructor tag (PubKey 0 for literal hex parties — byte-identical VK
semantics; Script 1 for the own script) **and** bytewise payload equality
(`equalsData` on the payload bytes), so an output at a PubKey address
carrying the own hash bytes never matches the own party. Malformed
credential shapes reject fail-closed: an own reference absent from the
inputs, a PubKey credential at the own address, and a ScriptInfo tag with
no derivable credential are all CEK failures. The strict-`>` / strictness
boundary carries over per KRD-16/KRD-20 unchanged.

## 3. Test evidence

All commands run serialized (`DUNE_CACHE=enabled`, `-j 1`) in the lane
worktree, at the final HEAD `86bb290c1` unless noted.

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — green (exit 0, no
  diagnostics) after every implementation commit; final run at HEAD.
- `OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv exec . dune exec
  test/karda/test_ik_own_script.exe` — `Ran: 10 tests in: 0.70 seconds.
  OK`. The 10 suites: own outputs party (count/lovelace accept + boundary
  rejects), own role token (`asset_at` at own script; token elsewhere does
  not count), own inputs party (own input present / count 2 rejects),
  own-policy token (outputs + mint; different policy rejects), strict `>`
  boundary + two own views sharing one derived hash in one require,
  fail-closed derivation (own ref absent, PubKey credential at the own
  address, unknown ScriptInfo tag — all reject), typed credential equality
  (PubKey address carrying the own hash bytes does not match; different
  script hash does not match), located diagnostics (token-name-slot
  refusal `KARD-E2701` with its span; the retired-refusal flip pinned
  check-positive), check-positive matrix (9 spellings), lowered structure
  (`headList`/`equalsData`/`addInteger`, `[RESIDUAL-SC]` stamp).
- `OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv exec . dune exec
  test/karda/test_value_views.exe` — `Ran: 12 tests in: 0.28 seconds.
  OK` (the WO-VK suite, including its strict-after, composition, and
  structural pins, at the post-fix HEAD).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/` — exit 0,
  every suite OK (including `fl-w2-installed-client` against the refreshed
  `typed.mli` digest and the api-compat client — no route change was made,
  so its `canonical_route` match needed no arm).
- CLI: `dune exec karda -- check` exits 0 (`ok:`) on own-view modules;
  `dune exec karda -- compile … -o out.uplc --map-output out.uplc.map`
  emits `[RESIDUAL-SC] ok` plus a Source Map v3; `dune exec karda -- plan`
  reports `route=general`, `stamp=[RESIDUAL-SC]`.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1` (full suite) — exit 1
  with 10 failing tests across 5 suites: `constant provenance:6/:7`,
  `CPS producer seams:0/:1/:10/:11/:12/:13`, `flagship-envelope:5`,
  `test_blaster_theorem_keywords:2` (pascard/substrate, none karda). Per
  COMMON-LAWS the identical run on a clean checkout of the base
  `ac04a625e` (`git worktree add /tmp/ik-base-check ac04a625e`, same env)
  exits 1 with the **identical** failing set — `diff` of the extracted
  failing-test name sets is empty. My branch contributes zero failures.
- `make test-golden-uplc` / `make compile-examples` were **not run**: the
  work order does not flag codegen impact, the karda route has no golden
  `.uplc` corpus (`test/karda/*.golden` are audit JSON rows — the WO-VK
  report's finding 5), and the diff touches only `src/karda/` +
  `test/karda/`, which cannot affect the cabol golden corpus.

## 4. Fixture pin check

`shasum -a 256` before (pre-change, at dispatch) and after (at HEAD
`86bb290c1` + report): **byte-identical**, `diff` of the two recorded
lists empty.

| fixture | sha256 (identical before/after) |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits — all five exit 1 before and after (the recorded baseline):

- `cabol -- parse …cabol` → 1 (`[CABOL-SYNTAX-ERROR] …:10:36`);
  `pascard -- parse …pascard` → 1 (`PASC-E2001 …:2:5`);
  `adabasic -- parse …abas` → 1 (`ABAS-E2101 …:2:1`);
  `cardalog -- check …clog` → 1 (`CLOG-LC2-E-PARSE …:1:33-1:33: invalid
  character '['`).
- `karda -- check …karda` → 1 with the byte-identical baseline diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Additive-only held: the locked surface still rejects exactly as recorded,
and no previously-accepted program changes behavior (the grammar is
untouched; typing accepts `` `script `` only where it previously refused —
the sanctioned new forms; the lowering of every non-`` `script `` view is
byte-equivalent, with the hex-party outputs path still lowered by the same
substrate call WO-VK shipped, `src/cps/transform_v3_helpers.ml:1014`
`value_paid_to_pubkey_lookup`).

## 5. GAP-class retirement claim

Census (`census-stage0.json`): class **credential-identity-equality**,
karda column **70 hits**; adjacent class **role-token-multisig-auth**,
karda **7**. Register rows narrowed: KRD-15(5)/(6) remainder (own-script
identity was named in the WO-VK report as the I-* dependency), and the
KRD-20 DON'T that carried the refusal.

**Retired bullet shapes** (each cited from the recorded LIMITATIONS
dossiers):

- "own_addr/pid derivations … unexpressible: no own-policy-id,
  payment-credential, or address view (KRD-15(6))"
  (CU-116-muesliswap `LIMITATIONS.md`, karda §) — the `` `script `` party
  and policy-id views state the own identity directly.
- "Trusted-token-stays-home leg (:29-33) unexpressible: per-output value
  lookup keyed by pid and token name plus address equality" (CU-116
  karda §) — `tx[`outputs;`asset_at(`script;"cs";"tn")] >= 1`.
- "Own-input credential resolution findOwnInputOrFail(ownRef) (source
  51-52) is inexpressible — the locked combinator deliberately ignores the
  SpendingScript output reference" (CU-026 karda §) — the derivation
  resolves exactly that reference; `tx[`inputs;`count_at(`script)] >= 1`
  states "my own input is spent".
- "exactly one own input" double-satisfaction guards, ≥ direction
  (CU-030 karda §, "no own-input/output discovery-by-credential view") —
  input/output counts at the own credential.
- "input scan by ScriptCredential==policyId, mint value keyed by own
  policyId (:68-84)" (CU-010 karda §) — the own-policy token views
  express the policy-id == own-hash identity with the hash read from the
  context, not invented.
- "policy_id (the script's own hash) … unrepresented: … no
  identity-literal spelling (KRD-12)" (CU-037 karda §) — the own position
  no longer needs any literal.

Role-token-multisig-auth (karda 7): the "stays at own script" leg retires
as above; the datum-declared-signer leg predates this lane (fc01
`open_datum_fields` membership).

**Narrowed, not retired** (recorded honestly): (a) "at most one own
output/input" upper guards — the attested consumption set has `>=` and
strict `>` only (WO-VK consumption law, lane M-* scope), so upper bounds
and negation remain inexpressible; (b) the **standalone** equality of the
own credential against a *datum-declared* credential — see §6.1; (c) the
script-info shapes without a self-carried credential (certifying, voting,
proposing, rewarding-by-credential is not wired to views) fail closed
rather than approximate.

## 6. Uncertainties / findings

1. **Standalone datum-declared credential equality (the letter of
   WO-I-K constraint 2) is not landed; its named use cases are.** The
   constraint's parenthetical — "role-token / 'is this output at MY
   script' policies" — is delivered: the role-token stays-at-own-script
   leg (`asset_at(`script;cs;tn) >= 1`, `asset(`script;tn)` with the
   policy id = own hash) and the outputs-at-MY-script leg (typed
   credential equality inside the party match, bytewise on the payload).
   A *standalone* `own = <datum-declared credential>` predicate needs a
   datum-field read as the second operand; datum reads are lane D-K's
   surface (`WO-D-K` constraint 1: "checked `tx[...]` views … datum-at-
   script views"), and D-K has not landed at this dispatch (no datum view
   exists in this tree). Building a second, parallel datum-read surface
   inside the identity lane would collide with D-K's designed surface at
   merge, so I did not. Once D-K lands, the composition is
   `require[...] <own-credential read> = <datum credential view>` on the
   same route. This is the lane's one admitted scope limitation.
2. **KARD-E2705 is retired from the diagnostic set** (one code removed).
   The WO-VK report and `typed.mli` documented the refusal as provisional
   ("until own-script identity lands; never approximated"), and the
   WO-VK's own integration note predicted the drop-in ("the walkers
   already take the credential as a Data term … without grammar change").
   The WO-VK test pin (`vk-script-party`, `test_value_views.ml:581`) is
   flipped to check-positive with a comment citing the landing; its
   positive semantics, fail-closed derivation, and the retired-refusal
   flip are pinned in the new suite (`ik-script-party-checks`). No other
   test was weakened; every other VK pin still passes unchanged (12/12).
3. **Own identity for non-spending, non-minting purposes fails closed.**
   The ScriptInfo shapes for certifying/voting/proposing carry no
   self-credential in this codebase's ledger model
   (`src/common/plutus_v3.ml:61-96`), so `derive_own_credential` raises a
   located-shaped CEK error there (`…does not carry a derivable own
   credential`). Spending and minting — the two purposes the census
   bullet shapes name — derive normally. No purpose header gate was
   added: the derivation keys on the ScriptInfo actually present, so a
   mismatched purpose+shape fails closed rather than being refused early.
4. **A refactor regression, caught and fixed in-lane** (`86bb290c1`): the
   own-identity rework briefly passed a raw `VByteString` literal where
   `PEqualsData` requires a Data term, failing every *literal*-party view
   at the CEK (`equalsData: non-Data args`). The pre-existing WO-VK suite
   caught it (6 suites red at `ebc8f06de`); the fix lifts literal party
   payloads through PBData exactly as the substrate path always did, and
   all 22 suites (VK 12 + IK 10) are green at HEAD. Recorded because it
   demonstrates the suites guard the old surface, not just the new.
5. **Substrate reuse and residual shapes.** The hex-party outputs path
   still lowers through `value_paid_to_pubkey_lookup`
   (`src/cps/transform_v3_helpers.ml:1014`) with the identical argument
   structure WO-VK shipped (verified: the VK structural and CEK pins pass
   unchanged). Own parties cannot use that helper — it hard-codes the
   PubKey tag 0 and lives outside this lane's ACL — so own parties
   (either side) and the anywhere/mint own-policy paths walk through the
   lane-owned walker with `cred_tag = 1`. `H.construct_script_credential`
   / `with_script_credential` (the cabol lane's named substrate) take the
   hash as an *input* term and are for hash-bearing surfaces; karda's own
   hash must be derived from the context, hence the lane-owned
   `derive_own_credential`.
6. **BE-UPLC-STRUCT-W warnings** on own-view residuals (deep nesting /
   builtin-application counts, e.g. 63 levels on the composed probe) are
   the same post-opt structure-warning class the WO-VK report's finding 3
   recorded; the controller ruled no value-lane action and flagged it to
   the optimization lanes. Nothing new is asserted against these
   warnings.
7. **audit_plan rendering for own views is defensive.** Programs owning
   the `tx[...]` route lower through `Value_view.compile`, not the array
   route, so `audit_plan.ml`'s `Value_view` rows with `Own_script` render
   only if a future route feeds it; the arm exists because the match over
   `resolved_view` is exhaustive. `Fixed` rendering is byte-identical to
   the previous output (no audit golden changes — confirmed by the green
   `test_audit_plan` suite).
8. **Pre-existing breakage (demonstrated, not fixed).** Full
   `dune test -j 1` exits 1 at HEAD and identically at the base
   `ac04a625e` (clean worktree checkout; extracted failing-set diff
   empty). The 10 failures / 5 suites are listed in §3; all pascard /
   substrate, none karda. (The WO-VK report recorded 13 failures / 7
   suites at its W1 base `0de2afb39`; the W2 base differs — two of those
   suites pass at `ac04a625e` — which is why the base run was re-done at
   this lane's own branch point rather than citing W1's list.)
9. **`karda eval` CLI remains unwired to the route** (WO-VK finding 6,
   unchanged): teaching-fixture evaluation is exercised at the library
   level (`Eval_reference.evaluate_validator_with_data`), which is where
   this lane's semantic tests run.

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(controller applies; numbering continues KRD-01..KRD-20):

---

**KRD-21 — Own-script identity views (`` `script `` party / policy id).**
DO: read the running script's own credential as a context-derived view
argument — the symbolic `` `script `` spelling in **party slots** and
**policy-id (currency-symbol) slots** of the KRD-20 views:
```
purpose: spending
mine: tx[`outputs;`count_at(`script)]           # outputs at MY script
paid: tx[`outputs;`lovelace_at(`script)]        # lovelace at MY script
locked: tx[`outputs;`asset_at(`script;"<56-hex policy>";"<hex tn>")]
token: tx[`outputs;`asset(`script;"<hex tn>")]  # my own policy's token
minted: tx[`mint;`asset(`script;"<hex tn>")]    # my own policy's mint
ownin: tx[`inputs;`count_at(`script)]           # my own input is spent
require["self"] (ownin >= 1) & (mine >= 1)
```
Identity comes from the transaction context only (FAM-2): under
`purpose: spending` the checked view derives the script hash from the
ScriptInfo's own TxOutRef resolved against `tx.inputs` (a complete
no-cap walk; the resolved output's payment credential must be the Script
credential); under `purpose: minting` it is the ScriptInfo's currency
symbol. Credential equality is typed (constructor tag) and bytewise on
the payload — a PubKey address carrying the own hash bytes never
matches. Malformed shapes fail closed (own reference absent from the
inputs; a PubKey credential at the own address; a ScriptInfo shape
without a derivable credential). Consumption is the KRD-20 law
(require comparisons, `&`/`|`, strict `>` per KRD-16); the hash is
derived once per require and shared by every own view in the predicate.
DON'T: write `` `script `` in a token-name slot (a token name is data,
never identity — a located refusal), treat the own script hash as a
signatory (script credentials are not signatories), or spell the own
identity as ANY literal (no 56-hex self-hash literal exists; KRD-12's
open literal decision is not needed for the own position). A standalone
own-credential = datum-field equality awaits the datum-at-script views
(KRD-15(5) remainder, lane-owned); until then spell the role-token and
outputs-at-MY-script policies with the party views above.

**Amendment to KRD-20 (DON'T clause).** The clause "key a view at
`` `script `` (own-script identity is unsanctioned until the I-*
substrate lands — record the gap per KRD-15)" is superseded by KRD-21:
`` `script `` party and policy-id views are sanctioned; that DON'T
narrows to the token-name slot and to non-context identities.

**Amendment to KRD-15(5)/(6).** In the rows narrowed by KRD-20, the
remaining "views keyed at the running script (own-script identity)" gap
is closed by KRD-21 for the value domains; the other unsanctioned
traversal shapes in (5) and the redeemer/`script_info` inspection shapes
in (6) stand as recorded.

---
