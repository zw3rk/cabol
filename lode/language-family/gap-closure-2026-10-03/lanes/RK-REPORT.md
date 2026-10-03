# RK-REPORT — Lane R-K (karda redeemer dispatch/payload binding)

Lane: R-K · Worktree `/Users/angerman/Projects/zw3rk/cabol-rk-gap01` · Branch
`family/rk-gap01` (branch point `15406823b`) · Date 2026-10-03.
Status: **done with one admitted ACL limitation** (payload `>=`/`>`
comparisons — see §6.1).

## 1. Summary

The lane gives karda's checked constr-case dispatch surface
(`plutus: v3` narrowing surface + `Constr` declarations + `on <Name>:` /
`other: reject "…"` arms, the surface the route actually checks and lowers)
sanctioned **in-policy redeemer payload binding**: an `on`-arm `require`
may now compare one redeemer payload bind with the datum or a literal:

- `index = d`expected_index` — redeemer Integer-typed field vs datum field
- `choice = 2` — redeemer Integer-typed field vs integer literal
- `approver = d`beneficiary` — redeemer Bytes-typed field (Bytes /
  PubKeyHash / CurrencySymbol) vs datum field
- `token = "pol"` — redeemer Bytes-typed field vs string literal

Multi-field redeemers (indices, amounts-as-identity, choices) are therefore
readable in one checked validator, with every existing refusal preserved
verbatim (additive-only; see §6.3).

Files touched (all inside the ACL):

- `src/karda/constr_dispatch.ml` / `.mli` — new `payload_operand` type and
  `Payload_eq` op; lowering through the existing backend
  `bound_int_equal` / `bound_bytes_equal` primitives; operand's datum
  field joins `datum_fields_used`.
- `src/karda/constr_case_impl.ml` — `payload_side` operand classifier;
  arm-selector admission of exactly-one-redeemer-side equalities;
  located `KARD-E2627` / `KARD-E2628` diagnostics; unique per-op
  source-map site names.
- `test/karda/installed_api_baseline.json` — `constr_dispatch.mli`
  manifest digest updated (see §6.4).
- `test/karda/test_karda_rk_payload.ml` (new, 14 cases) +
  `test/karda/dune` registration.

Commits on `family/rk-gap01` (on top of the actual branch point
`0de2afb39`, the w1 head — the WO's nominal branch point `15406823b`
already had the three w1 commits cherry-merged when this lane was cut):

1. `42085a91e` — gap-closure(rk): payload-bind equality ops in constr-case
   on-arms
2. `84f6f3883` — gap-closure(rk): value-level tests for payload-bind
   dispatch equality
3. (this commit) — gap-closure(rk): lane report

## 2. Semantics table

| Surface spelling (inside `on <Name>:` body) | Operand types | Result | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `<intField> = d`<intField>` | redeemer Integer/Lovelace/PosixTime field, datum Integer-typed field | Boolean conjunct, consumable by `require` and `&` | `Residual_sc_fragment.bound_int_equal` with both sides as bound vars (residual `equalsInteger`) | reject message `karda: redeemer payload mismatch` when unequal |
| `<intField> = <int-literal>` | redeemer Integer-typed field, host-range integer literal | Boolean conjunct | `bound_int_equal` with a residual integer literal on the right | same reject on inequality; check-time `KARD-E2615` if the literal leaves the host integer domain |
| `<bytesField> = d`<bytesField>` | redeemer Bytes/PubKeyHash/CurrencySymbol field, datum Bytes-typed field | Boolean conjunct | `Residual_sc_fragment.bound_bytes_equal` over two bound vars (residual `equalsByteString`) | same reject on inequality |
| `<bytesField> = "<ascii>"` | redeemer Bytes-typed field, string literal (ASCII bytes) | Boolean conjunct | `bound_bytes_equal` with a residual byte-string literal | same reject on inequality |

Shared semantics (all inherited from the existing constr-case machinery,
now consumed by the new ops):

- **Unknown tag → fail-closed fallback**: the arm dispatch
  (`dispatch_redeemer_constr_in_context`) checks tag *and arity exactly*;
  any other Constr — and any non-Constr redeemer — rejects with the
  `other: reject "…"` message.
- **Field index out of range → reject** (`karda: redeemer field
  unreadable`): the field walk fails closed on short field lists.
- **Type mismatch → reject**: the decode primop (`UnIData`/`UnBData`)
  fails closed on a payload of the wrong shape.
- **Check-time located diagnostics**: `KARD-E2627` for cross-type or
  literal-kind comparisons ("payload equality compares Integer with
  PubKeyHash"), `KARD-E2628` for redeemer-vs-redeemer ("payload equality
  must bind exactly one redeemer field; both sides are redeemer fields"),
  both at the comparison's span; the pre-existing `KARD-E2626` refusals
  (unknown Constr field, unsupported element, datum-datum equality,
  malformed arm) are byte-identical to before.

Types come from the declared `Constr` fields (`Integer`, `Lovelace`,
`PosixTime` → int payload; `Bytes`, `PubKeyHash`, `CurrencySymbol` →
bytes payload), the same mapping `datum_element_of` has always used for
arm fields. `Data`/`Address`/`Value` fields remain refused in arm
operands (unchanged).

## 3. Test evidence

Serialized per the host-load law (`DUNE_CACHE=enabled`, `-j 1`,
`OUNIT_RUNNER=sequential`):

1. `dune build -j 1` (full tree, before and after the base round-trip) —
   exit 0 both times.
2. `dune build -j 1 @test/karda/runtest --force` — **66 suites /
   1029 tests, all OK** (re-verified after the base round-trip: 66 OK,
   0 FAILED), including the new `test/karda/test_karda_rk_payload.exe`
   (14/14) and the untouched `test_fc05_dispatch.exe` (9/9) +
   `test_constr_case_review.exe` (diagnostics pinned) suites.
3. `dune test -j 1` (full repository) — exit 1: **271 suites OK, 23
   failing cases across 9 suites, none of them in `test/karda`**. Every
   failing suite fails at the branch's diff base `28895d532` too, run
   standalone (same machine, same command shape) — see §6.6. This is
   pre-existing breakage, demonstrated per COMMON-LAWS, not fixed or
   touched by this lane.
4. `dune exec -- karda check /tmp/rk_flagship.karda` — `ok:` exit 0 for
   the two-arm payload flagship; `karda check
   examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda` —
   `ok:` exit 0 (existing surface unchanged through the CLI route).
5. `make examples-karda` — exit 0 (all `examples/karda/*.karda` compile
   through the CLI, `[RESIDUAL-SC]` stamps intact). `test-golden-uplc`
   is the CABOL goldens gate (`test/golden/*.uplc`); WO-RK flags no
   codegen impact and the lane touches only `src/karda`, whose own
   golden/audit suites live in the karda runtest above.

New-test coverage map (WO definition of done):

- (a) check-positive per dispatch shape — `check_positive_two_arm_dispatch`,
  `check_positive_payload_literal_program` (+ every semantic test compiles
  first), through `Karda.Surface.compile_located`, the same entry
  `karda check` drives, and additionally through the CLI in (4).
- (b) semantic lowering on a concrete two-arm Constr redeemer —
  `claim_payload_matches_accepts` / `claim_payload_differs_rejects` /
  `claim_approver_differs_rejects` /
  `integer_literal_and_bytes_literal_gate` (accept and reject on each
  payload axis), residual text asserted to contain `equalsInteger` and
  `equalsByteString`.
- (c) located diagnostics — `cross_type_comparison_located` (KARD-E2627),
  `literal_kind_mismatch_located` (KARD-E2627),
  `redeemer_vs_redeemer_located` (KARD-E2628),
  `datum_datum_equality_keeps_historical_refusal` (KARD-E2626 verbatim),
  `declared_constr_without_arm_still_refused` (KARD-E2626 at the decl).
- (d) regression for redeemer-blind behavior —
  `plain_dispatch_unchanged` + untouched `test_fc05_dispatch` (9/9) +
  `test_constr_case_review` (pinned diagnostics) green; the locked
  fixture still rejects exactly as recorded (§4).

## 4. Fixture pin check

Digests (shasum -a 256) — before / after identical:

| file | sha256 |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits (all **1**, expected; recorded before any change and re-run
after — identical diagnostics). Invocation note: under dune 3.18 the
COMMON-LAWS spelling `dune exec <prog> -- <args>` is read as a program
named `<prog> <args…>` and fails with "Program … not found"; the working
spellings are `dune exec -- <prog> <args>` and, after a base-commit
checkout round-trip in this worktree (see §6.6 procedure), `dune exec`
public-name resolution became unreliable for these CLIs, so the "after"
pass (and the flaky-suites comparison) ran the built exes directly
(`./_build/default/src/<fe>/<fe>_main.exe …`) — same binaries, same
diagnostics:

- `cabol parse …cabol` → exit 1, `[CABOL-SYNTAX-ERROR] …:10:36 … Unknown keyword '0'`
- `pascard parse …pascard` → exit 1, `[PASC-E2001] …:2:5 syntax error …`
- `adabasic parse …abas` → exit 1, `[ABAS-E2101] …:2:1 TARGET requires a dotted target name`
- `karda check …karda` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`
- `cardalog check …clog` → exit 1, `CLOG-LC2-E-PARSE …:1:33-1:33: invalid character '['`

(Exact commands and outputs preserved in the session transcript and
`/tmp/rk-{before,after}-routes.txt`; digests re-verified byte-identical
after the final commit.)

## 5. GAP-class retirement claim

Census: `lode/language-family/gap-closure-2026-10-03/census-stage0.json`,
class **`redeemer-payload-binding`** — karda 27 limitation-bullet hits
(class total 318; karda register row **KRD-15(4)** "in-policy constructor
dispatch — pre-lock route only").

**Narrowed, not retired** (honest scope):

- Retired *on the checked constr-case route*: the bullet shapes "redeemer
  payload binding beyond constructor selection is unattested (ABA-20)",
  "the pre-lock tag idiom binds no payloads", and "only constructor
  selection is sanctioned" no longer hold for `plutus: v3` artifacts that
  declare `Constr` tags/arities — one validator can now read typed
  payload fields (Integer/Bytes/PubKeyHash/CurrencySymbol) in `require`
  equality comparisons against the datum or literals, with fail-closed
  dispatch (unknown tag / non-Constr / short field list / wrong field
  type all reject) and located check-time diagnostics. This unblocks the
  LIMITATIONS-bullet shape "payload (indices, amounts-as-identity,
  choices) unreadable — redeemer-blind `0b`/`1b` body" for future
  route-accepted karda artifacts, and pins the sanctioned spelling in
  the register proposal (§7) so the corpus campaign can cite it once the
  locked surface lands on the route.
- Not retired: bullets pinned to the **locked surface's
  `spendingValidator` passing no redeemer to the policy** — that
  surface is not implemented on the route at all (§6.2); landing it is
  the route-landing lane's work, explicitly out of this lane's scope by
  the fixture-pin law. Also not retired: strict payload comparisons
  (`>=`/`>`) — the admitted ACL limitation (§6.1). The recorded census
  artifact states (locked-surface karda artifacts, parse-rejected route)
  are unchanged by this lane, as the fixture pins require.

## 6. Uncertainties / findings

### 6.1 ACL limitation: payload `>=` / `>` comparisons (admitted)

The WO's semantics constraint says payload binds are consumable by
"`require` comparisons … the attested operator set only". Equality landed.
**Strict inequality on payload binds could not land inside the ACL**: no
backend primitive compares two bound integers with `<`/`<=`
(`Residual_sc_fragment` offers `bound_int_equal`, `bound_int_inclusive_range`
(literal bounds only), `bound_bytes_equal`; the bound-vs-bound `>=`
shape exists only inside the validity walk, which decodes the live
interval, not a bound variable). Adding the needed primitive — e.g.
`bound_int_at_least ~left_var ~right:(`Literal n | `Bound var)` built on
the existing `Cps_builder` + `PLt`/`PLte` pattern of
`bound_int_inclusive_range` — is a `src/backend/` edit, outside this
lane's ACL (`src/karda/`, `test/karda/`, the report path). "Amounts" in
the WO mission are therefore boundable by identity/equality only for now
(`amount = d`minimum` is expressible; `amount >= d`minimum` is not).
The register proposal scopes its DO/DON'T accordingly.

### 6.2 The WO's locked-surface premise and the carrier decision (design finding)

The carrier decision was driven by this finding; full text:

The WO asks for the locked form "in the surface's own idiom — a sanctioned
`on`-dispatch (or equivalent backtick-keyed dispatch view) inside
`spendingValidator`", mirroring "how `spendingValidator` and
`tx[`validity;`from]` are parsed/checked".

**Finding: the q-shaped locked surface is not implemented in the route at
all.** `grep -rn spendingValidator src/ test/` matches only
`test/family/locked_fc01/family_vesting_claim.karda` and
`examples/corpus-idiomatic/**` (read-only corpus) — no line of `src/karda`
parses `spendingValidator`, `exportValidator`, `constrType`, `imports:`,
`{[tx;datum] …}` lambdas, or `tx[`validity;`from]` index-at-depth views.
The route rejects the locked fixture wholesale at line 1 column 1 (the
`/` comment character — see §4). There was nothing to mirror.

The two carriers the WO names were therefore decided as follows:

- **Chosen — the `on`-dispatch carrier on the checked constr-case surface.**
  `Constr_case` / `Constr_dispatch` (cited by the WO as the existing
  dispatch machinery) are wired to the narrowing surface — the answer to
  the WO's own check "wired to the locked route or pre-lock only?" is
  *pre-lock (narrowing) only*. It is nonetheless the only karda surface
  that (a) checks declaratively against `Cabol_common.Ledger_v3`,
  (b) dispatches a real Constr redeemer with declared tags/arities, (c)
  binds typed payload fields fail-closed, and (d) lowers to residual UPLC
  that `karda check` accepts — i.e. the only surface where the WO's
  definition of done (check-positive + semantic lowering + located
  diagnostics) is satisfiable inside this lane.
- **Rejected — the `tx[`redeemer;`tag]` checked-view carrier.** It mirrors
  the locked validity-view idiom, which does not exist in the route
  (nothing to extend additively); landing it would mean building the
  locked surface itself, which the fixture-pin law explicitly reserves to
  the route-landing lane ("your lane is not the route-landing lane"; the
  locked fixture must keep rejecting exactly as recorded).

The form is spelled in the constr-case surface's own idiom, so the same
spelling transfers to a future locked-surface route: `on <Constr>:` arms
whose `require` conjunctions may consume payload binds.


### 6.3 Additivity evidence

- The new arm analysis fires only for `Equality_each` conjuncts that
  previously hit the final refusal; that refusal's code, message, and
  span are preserved byte-for-byte for every spelling without a redeemer
  payload side — asserted by the pre-existing
  `test_constr_case_review` datum-datum decoy test (untouched, green)
  and re-asserted in the new suite.
- The four existing op shapes (signer membership, validity `>=`/`>`,
  paid-bound, sha256) are matched before the new case; their lowering is
  unchanged (`test_fc05_dispatch` 9/9 green, artifact evaluation
  identical vectors).
- No grammar production changed; the extension is entirely in the arm
  analysis of already-parseable `=` expressions — a program that parsed
  before parses identically now.

### 6.4 `installed_api_baseline.json` digest update (deliberate, in-ACL)

`test/karda/test_fl_w2_installed_client.ml` pins every installed `.mli`
byte-digest against `installed_api_baseline.json` ("the public API delta
source of truth"). The additive mli surface (`payload_operand`,
`Payload_eq`) changes `constr_dispatch.mli`'s digest, so the manifest
entry was recomputed (OCaml `Digest`/MD5 of the file bytes; algorithm
verified against untouched `narrowing.mli` / `constr_case.mli` first).
This is the manifest's designed update path for an approved additive
change — not an assertion weakening: source-vs-installed byte identity
and the byte-frozen `fl_w2_api_baseline` snapshots
(narrowing/script_argument/family_policy/array_live/surface — which do
NOT include `constr_dispatch.mli`) are still enforced and green.

### 6.5 Smaller findings

- **Reject messages are not observable through `Eval_reference`**: the
  CPS `TError msg` lowers to the bare UPLC `error` term, so evaluation
  renders every reject as `Failure("error term")`. The suite proves
  *which* leg rejected with behavior-isolated vectors (the
  `test_fc05_dispatch` idiom) instead of message strings. The arm
  messages remain real (compile-time source attribution); making them
  survive to evaluation would be a backend change (out of ACL).
- **OCaml 5.3 pattern quirk**: binding a tuple-constructor's payload to
  one variable that is later used at a different type reports a
  confusing "constructor expects N arguments" arity error; worked around
  by binding the pair explicitly (`P_datum (df, di)`).
- **dune 3.18 `dune exec` argument order**: the COMMON-LAWS spelling
  `dune exec <prog> -- <args>` fails ("Program … not found"); the
  working form is `dune exec -- <prog> <args>`. Recorded in §4; the
  work orders' other lanes will hit this too.
- `karda check` on the flagship program runs the same
  `parse_and_compile` path as `compile_located`; both were exercised
  (§3.4).

### 6.6 Full-run failures are pre-existing at the diff base (evidence)

`dune test -j 1` on the lane branch exits 1 with 23 failing cases in 9
suites (271 suites OK). None of the 9 suites is in `test/karda` (66/66
green), and none links `cabol_karda` — dune did not rebuild their test
executables when the worktree was checked out back and forth between the
lane branch and the base, proving my edits are not in their input
closures. Per COMMON-LAWS ("run the same test on a clean checkout of
your branch's base"), each suite was then run standalone — identical
command shape, same machine — at the WO's diff base `28895d532` and at
the lane branch:

| suite (standalone) | base `28895d532` | lane branch |
|---|---|---|
| `test/backend/test_constant_provenance` | FAILED 10 cases / 4 errors | FAILED 10 / 4 — identical |
| `test/backend/test_cps_producer_seams` | FAILED 18 / 11 | FAILED 18 / 11 — identical |
| `test/adabasic/test_a4g_fc05_residual` | FAILED 20 / 1 | FAILED 20 / 1 — identical |
| `test/family_driver/test_driver_d2` | FAILED 50 / 13 | FAILED 50 / 6 (flaky run-to-run) |
| `test/family_driver/test_driver_d3` | FAILED 27 / 2 | OK (flaky run-to-run) |
| `test/pascard/test_flagship_envelope` | FAILED 16 / 1 | FAILED 16 / 1 — identical |
| `test/pascard/test_pc03_installed_api` | FAILED 3 / 1 | FAILED 3 / 1 — identical |
| `test/pascard/test_threshold_v2` | FAILED 19 / 1 | FAILED 19 / 1 — identical |
| `test/blaster_theorem_keywords` | FAILED 7 / 1 | FAILED 7 / 1 — identical |

Every deterministic suite fails byte-identically at base and branch;
`driver-d2`/`driver-d3` vary run-to-run on the same binary (also observed
across contexts in the full run) — host-state-sensitive, preserved as
inconclusive per the completion-campaign scheduling law. The lane
performed zero edits outside its ACL; nothing here was "fixed" in-lane.

Procedure note (honesty): the base demonstration used
`git checkout --detach 28895d532` inside this lane's own worktree (the
controller repo was never written), then `git checkout family/rk-gap01`
and a full rebuild (`dune build -j 1`, exit 0) before the post-change
fixture pins.

## 7. REGISTER PROPOSAL

Amendment to `lode/language-family/corpus-translation-2026-09-17/sections/karda.md`,
amending rule **KRD-15(4)** (in-policy constructor dispatch). Paste-ready
text; the numbering and cross-reference style follow the existing file.
Controller applies; this lane does not edit register files.

---

**KRD-15(4) — amendment (RK lane, 2026-10-03): in-policy constructor
dispatch with payload binds is sanctioned on the checked constr-case
route.** A `plutus: v3` artifact that declares its datum record and
`Constr` tags/arities may read a multi-field redeemer in one validator:
each `on <Constr>:` arm's `require` may consume its own Constr's payload
binds in equality comparisons — `<intField> = <int-literal>`,
`<intField> = d`<datumField>` (Integer-typed both sides),
`<bytesField> = d`<datumField>` or `= "<ascii>"` (Bytes/PubKeyHash/
CurrencySymbol on the redeemer side) — exactly one side of each
comparison is the redeemer bind; comparisons without a redeemer side
keep the `KARD-E2626` refusal, cross-type comparisons refuse
`KARD-E2627`, redeemer-vs-redeemer refuses `KARD-E2628`, and an
out-of-host-range literal refuses `KARD-E2615`. The `other: reject "…"`
fallback stays mandatory and fail-closed (unknown tag, non-Constr
redeemer, short field list, wrong field type all reject). **This is an
additional sanctioned option, not a replacement**: the family idiom of
separate artifacts per decision path (``FC06-htlc-hashlock/karda/
refund.karda``) remains valid and attested. Still open on this rule:
the q-shaped locked surface itself (``spendingValidator`` passes no
redeemer to the policy — the recorded corpus workaround remains
redeemer-blind `0b`/`1b` bodies until the route lands that surface),
and strict payload comparisons (`>=`/`>`) await a backend
bound-vs-bound integer primitive.

DO (one validator, two decision paths, payload-checked):

```
plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; expected_index: Integer]
Claim: Constr 0 [index: Integer; approver: PubKeyHash]
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  index_ok: index = d`expected_index
  approver_ok: approver = d`beneficiary
  ok: signed & index_ok & approver_ok
  require["claim payload mismatch"] ok
on Cancel:
  signed: d`beneficiary in ctx`tx`signatories
  require["cancel unauthorized"] signed
other: reject "unknown vault action"
```

DON'T (no redeemer side — still `KARD-E2626`; and not the pre-lock
`on Tag:` plan-route spelling, which named undeclared tags):

```
on Claim:
  ok: d`expected_index = d`minimum   / refused: payload equality needs a
  require["..."] ok                  / redeemer side (KARD-E2626)
```

---

*Prepared by the R-K lane worker (GLM-5.3-Flash); expect independent
GLM-5.3 review per COMMON-LAWS.*
