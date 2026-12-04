# LANE REPORT — I-A (adabasic own-script identity + credential equality)

Gap-closure 2026-10-03, Stage W2 (P1). Worktree
`/Users/angerman/Projects/zw3rk/cabol-ia-gap01`, branch `family/ia-gap01`,
branch point `ac04a625e` (the W1 wave-complete merge). Work order:
`work-orders/WO-I-A.md`; common laws: `work-orders/COMMON-LAWS.md`
(binding).

**Round 2 (2026-10-04):** the round-1 review
(`lode/critical-review/gap-closure-w2/ia/REVIEW.md`, verdict REVISE) found
one blocking soundness bug — F1: the own-input walk matched ScriptInfo's
Spending TxOutRef against TxInfo.inputs by output **index only**; the txid
comparison was computed and discarded. Per the controller rulings this
round fixes F1 (branch on `id_eq` **and** `idx_eq`), adds the missing
same-index/different-txid reject tests (F2, ahead-of and replacing the
true own input), and corrects the semantics table + module header (F3).
All evidence below was re-run against the fixed tree; the round-1 body is
otherwise unchanged and still accurate. Dispositions: §6 item 8.

## 1. Summary

Three typed predicate builtins are now sanctioned in REQUIRE position on
the canonical adabasic route (`dune exec adabasic -- parse|check|compile`,
the CONTRACT/TARGET/VALIDATOR/CONTEXT/WITH surface):

- `OWN_SCRIPT_CREDENTIAL_EQ(Credential)` — the datum-declared Credential
  equals the running script's own script credential; equality is bytewise
  on the credential payload (WO-I-A constraint 3).
- `OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Policy, Name, Bound)` — the
  party-keyed form of `OUTPUTS_PAY_ASSET_AT_LEAST` with the beneficiary
  fixed to the running script's own script credential.
- `OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Policy, Name)` — the party-keyed
  form of `OUTPUT_PAID_ANY_ASSET`.

Own identity is read from the transaction context only (FAM-2: never a
literal, never a label hash): ScriptInfo's Spending `TxOutRef` (bytes id +
integer index) is resolved against `TxInfo.inputs`, and the matched input's
address must carry a Script credential (Constr tag 1) whose payload becomes
the own script hash. There is no credential-literal spelling on this
surface.

This lane closes V-A's finding #1 ("the running script's own outputs are
not addressable … requires resolving ScriptInfo's Spending TxOutRef against
TxInfo.inputs"). The two own-script value probes are exactly the
outputs-at-own-script variants V-A deferred.

Files touched (all inside the ACL):

- `src/adabasic/basic_core.ml` / `.mli` — three new checked-Core expr
  nodes (`Own_script_credential_eq`, `Outputs_pay_asset_at_least_own_script`,
  `Output_paid_any_asset_own_script`).
- `src/adabasic/basic_check_intrinsic.ml` — intrinsic recognition, typed
  operand checking with located diagnostics (codes ABAS-E2262..E2265,
  verified unused before assignment; policy/name/bound reuse the lane V-A
  rows ABAS-E2255/E2256/E2257 they mirror), FUNCTION-name reservation.
- Exhaustive-match sites for the new nodes: `basic_core_explain.ml`,
  `basic_function_graph.ml`, `basic_signer_runtime.ml`, `basic_eval.ml`,
  `basic_eval_validation.ml`, `adabasic_canonical_cli.ml` (constant
  normalization), `basic_core_residual.ml` (`map_expr`),
  `test/adabasic/test_adabasic.ml` (A3a shape walk arm).
- `src/adabasic/basic_value_residual.ml` — the lowering: credential
  operand resolution, `own_credential_parts` (find-own-input walk),
  `address_credential` (Script/PubKey credential dispatch),
  `own_credential_eq_leg` / `outputs_own_leg` / `presence_own_leg`,
  Credential-typed datum field planning (gated), module header contract.
- `test/adabasic/test_ia_own_script_identity.ml` (new) + `test/adabasic/dune`
  stanza (sequential OUnit runner).

Commits on `family/ia-gap01`:

1. `a3679b7cd` — gap-closure(ia): check layer + Core nodes for own-script
   identity predicates
2. `45489b83f` — gap-closure(ia): A3a shape walk covers the identity Core
   nodes
3. `775a87556` — gap-closure(ia): residual lowering for own-script identity
   legs + lane test suite
4. `cc22fc928` — gap-closure(ia): lane report (round 1)
5. `cf33587d1` — gap-closure(ia): own-input walk branches on txid AND index
   (review F1; includes the F3 module-header correction)
6. `a73841f09` — gap-closure(ia): same-index/different-txid spoofer reject
   tests (review F2)
7. (this commit) — round-2 report revision (review F3, report half).

## 2. Semantics table

All three forms are SPENDING-only (the route gates the purpose; the
own-credential resolution is Spending-specific). Operands resolve at
lowering to exact live datum field bindings (the WITH DATUM AS record), the
same discipline as lane V-A; a `CONST`-mediated name is substituted by the
pre-existing `normalize_compile_constants` pass before resolution. A
negative Integer *literal* bound is rejected at check (ABAS-E2261, the V-A
row); a datum-field bound carries the runtime non-negative guard.

| Surface form | Operand types | Return | Lowering (one sentence) | Missing/malformed data |
|---|---|---|---|---|
| `OWN_SCRIPT_CREDENTIAL_EQ(c)` | `c`: a `Credential`-typed datum field read (no literal spelling exists — FAM-2/ABA-16) | Boolean (REQUIRE position) | Resolve the own script hash: ScriptInfo Spending tag 1 → field 0 `TxOutRef` (Constr 0 [id bytes, index]) → bounded walk over `TxInfo.inputs` (≤64) matching a candidate only when BOTH TxOutRef components hold — bytewise txid AND integer index (a partial match advances past the candidate; fixed in round 2, review F1) → the matched input's Address must carry a Credential with Constr tag 1 whose payload bytes are the own hash; then decode `c` (Constr tag 0 or 1, field count 1, payload = `UnBData` field 0) and `PEqualsByteString` payload vs own payload. | Missing own input, pubkey-tag (tag 0) own input, same-index/different-txid foreign input (never adopted — regression-tested in both placements), operand credential tag ∉ {0,1}, wrong arity anywhere on the path: fail closed (reject). Equality is bytewise on the payload only (WO-I-A constraint 3), so a PubKey-tag operand with an equal payload compares equal — asserted by test. |
| `OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(p, n, q)` | `p`,`n`: ByteString datum fields; `q`: non-negative Integer datum field or integer literal | Boolean | Resolve own payload as above; bounded outputs walk (≤8): per output, keep only Script-credential (tag 1) addresses whose payload equals the own payload (PubKey-credential outputs skip), find (p,n) in the chain-shaped Value map, sum, `PLte [q; total]`. | Absent asset = 0 (`>= 0` holds, `>= 1` fails); other scripts' outputs skip; malformed TxOut/Address/Credential shapes fail closed; >8 outputs → reject. |
| `OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(p, n)` | `p`,`n`: ByteString datum fields | Boolean | Same own-payload matching; presence — the first own-script output carrying quantity ≥ 1 of (p,n) succeeds, exhausted list fails. | As `OUTPUTS_…TO_OWN_SCRIPT`; quantity 0 is not "any". |

Cross-cutting: each identity leg is a self-contained subtree — it performs
its own own-credential resolution walk (small continuation bodies; see §6.2)
— then chains into the next leg exactly like the lane V-A legs. Lane I-A
legs compose with each other and with lane V-A legs in one body (tested);
they do not compose with the older CONTEXT residual legs (see §6.3).

## 3. Test evidence

All runs serialized per the host-load law (`DUNE_CACHE=enabled`,
`-j 1`, `OUNIT_RUNNER=sequential`), re-run 2026-10-04 against the fixed
tree (round-2 commits `cf33587d1` + `a73841f09`).

- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- Lane suite: `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec .
  dune exec test/adabasic/test_ia_own_script_identity.exe` →
  `Ran: 13 tests in: 1.94 seconds. OK` — parse-positive ×3 spellings,
  check-positive/route ×3, OWN_SCRIPT_CREDENTIAL_EQ concrete semantics
  (accept on equal script credential, reject on foreign payload, the
  bytewise-payload law via an equal-payload PubKey-tag operand, malformed
  tag rejects), fail-closed paths (missing own input; pubkey-locked own
  input), **same-index/different-txid spoofer never becomes the own
  input** (review F2: foreign script-locked input sharing the own output
  index under a different txid, ahead of AND replacing the true own
  input, all three predicates, attacker-flavored datum/output — both
  placements reject; plus the positive counterpart that the honest own
  input is still matched when the spoofer precedes it), presence
  semantics (own qty≥1, zero-qty, pubkey-output skip, other-script skip),
  outputs-total semantics (5≥5 / 5≥6, other-script skip, absent-asset
  bound 0/1), multiple lane-I-A legs composing, lane-I-A + lane-V-A legs
  composing, located diagnostics ×9 assertions (ABAS-E2262/E2263/E2264/
  E2265 and reused ABAS-E2255/E2256/E2257/E2261 with exact 1-based
  line/column), reserved FUNCTION name, mixed-body fail-closed, and the
  V-A-only Credential-field additive guard.
- **F2 regression power demonstrated:** with the round-1 (pre-fix)
  lowering restored (`git checkout 7de407ba8 --
  src/adabasic/basic_value_residual.ml`, i.e. the exact tree the review
  flagged) the same suite fails:
  `FAILED: Cases: 13 Tried: 13 Errors: 0 Failures: 1 …` with
  `OWN_SCRIPT_CREDENTIAL_EQ(Self): same-index/different-txid spoofer
  ahead: expected reject, got success` — the wrong-accept F1 predicted.
  The fixed file was then restored (`git checkout HEAD -- …`; working
  tree verified clean).
- **F1 artifact evidence (fixed tree):** compiling the two identity
  forms via `dune exec adabasic -- compile <form>.abas -o …` (outputs to
  /tmp) now (a) emits no unused-binding warning for `own_id_eq` /
  `own_in_id` / `own_id` — the round-1 dead-code triple; the remaining
  warnings are exactly the F4 cosmetics (`own_cred_pkh`,
  `own_presence_pkh`, `own_txout_value_data`) plus unused datum decodes
  — and (b) the txid comparison survives in the generated UPLC:
  `grep -o equalsByteString … | wc -l` = 3 on the
  OWN_SCRIPT_CREDENTIAL_EQ artifact (round 1: 2) and 4 on the
  OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT artifact (round 1: 3).
- Sibling adabasic suites: `test_va_value_predicates.exe` → `Ran: 10 tests
  … OK`; `test_ra_select_case_binds.exe` → `Ran: 12 tests … OK`.
- Adabasic gate: `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec .
  dune build -j 1 @test/adabasic/runtest --force` → OK; and
  `DUNE_CACHE=enabled direnv exec . make test-adabasic` (runtest alias +
  `examples/adabasic` compile) → OK.
- Full workspace suite: `DUNE_CACHE=enabled OUNIT_RUNNER=sequential
  direnv exec . dune test -j 1` → exits 1; the failing set is exactly five
  suites, **none of them adabasic** (zero adabasic mentions in the run
  log), and the same five fail identically at the branch base
  `ac04a625e` (proven by `git archive ac04a625e` into `/tmp/ia_base`,
  built there with the same dev shell, and run with the same
  `dune test -j 1` command; first HEAD run had overlapped other dune
  builds and was rerun in isolation per the host-load law — same result;
  **re-run 2026-10-04 after the round-2 fix: identical five, identical
  counts**):

  | failing suite | HEAD | base `ac04a625e` | verdict |
  |---|---|---|---|
  | `test/backend/test_constant_provenance` | 18 tried / 6 errors | 18 / 6 | pre-existing |
  | `test/backend/test_cps_producer_seams` | 19 tried / 1 failure | 19 / 4 | pre-existing (base strictly worse) |
  | `test/pascard/test_flagship_envelope` | 16 tried / 1 failure | 16 / 1 | pre-existing |
  | `test/pascard/test_threshold_v2` | 10 tried / 2 failures | 10 / 2 | pre-existing |
  | `test/blaster_theorem_keywords` | 7 tried / 1 failure | 7 / 1 | pre-existing |

- No golden-`.uplc` corpus change: adabasic has no committed golden corpus
  (the Makefile golden targets cover cabol), and the route only captures
  bodies containing at least one identity leg — every previously accepted
  program keeps its exact route and bytes (fixture pins, §4; suite, §3).

## 4. Fixture pin check

Five locked fixtures, sha256 before and after — byte-identical to each
other and to the stage-0 pins:

| fixture | before = after |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits, before and after (identical; the pre-lock rejection baseline
is unchanged; **re-checked 2026-10-04 after the round-2 fix — same five
digests byte-identical, same five route exits**):

| route | exit before | exit after |
|---|---|---|
| `cabol -- parse …cabol` | 1 | 1 |
| `pascard -- parse …pascard` | 1 | 1 |
| `adabasic -- parse …abas` | 1 | 1 |
| `karda -- check …karda` | 1 | 1 |
| `cardalog -- check …clog` | 1 | 1 |

## 5. GAP-class retirement claim

Census class **`credential-identity-equality`** (`census-stage0.json`:
adabasic 51 of 391 hits; GAP-ANALYSIS-2026-10-02 §2 cross-cutting gap 3
"Self-identity: no language can state 'my own script hash/credential'",
P1 row "Own-script identity (hash/credential) + credential equality").
This lane retires the adabasic half of the class for the census bullets it
names:

- **own-script identity** — the running script's own credential/hash is
  readable and usable (context-derived, fail-closed) through the three
  sanctioned predicates; the placeholder class loses its root cause on
  this surface;
- **"is this output at MY script" / role-token policies** — expressible
  (`OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT`, `OUTPUTS_PAY_ASSET_AT_LEAST_
  TO_OWN_SCRIPT`), unblocking the LIMITATIONS-bullet shape V-A recorded
  ("own-script (credential-side) value legs") and V-A finding #1;
- **credential equality against a datum-declared credential** —
  expressible (`OWN_SCRIPT_CREDENTIAL_EQ`).

Correspondingly the ABA-20 register rows "Value/payment predicates" (V-A
half already flipped) and the self-identity gap are flippable — REGISTER
PROPOSAL in §7 (the controller applies it; register files were not edited
by this lane). Remaining unretired adabasic identity-class needs:
non-spending own identities (e.g. a MINTING script's own currency symbol —
different lane), and general expression-position Credential values
(ABA-16 open decision, see §6.1).

## 6. Uncertainties / findings

1. **WO-I-A constraint 2, bullet 1 ("read the running script's own
   credential/hash as a typed value") — interpretation.** Constraint 1
   fixes the style to "typed predicate builtins in REQUIRE position", so
   the surface exposes own identity only through the sanctioned predicates;
   at lowering the own credential is materialized as a typed Credential
   value (Constr tag + payload bytes) and compared. A general
   expression-position `OWN_SCRIPT_CREDENTIAL` value (comparable with `=`,
   storable, projectable) would require credential equality/comparison
   machinery across the whole surface — FAM-2/ABA-16 leave credential
   constant-literal spellings an open decision, and this lane does not
   invent one. Recorded as the deliberate reading; the controller may
   direct a wider surface later.
2. **Per-leg own-credential walks (documented in the module header).**
   Each identity leg resolves the own credential independently — a body
   with k identity legs walks `TxInfo.inputs` k times, each walk bounded by
   the enrolled input profile (64, overflow → fail closed). This is
   deliberate: identity legs stay independent subtrees with small
   continuation bodies — the CPS shape the backend codegen demonstrably
   preserves (the same independence discipline as the V-A legs). During
   development a larger shared-resolution shape (one walk feeding every leg
   through a single continuation) exposed a codegen fragility with large
   continuation bodies jumped from inside the bounded-fold loop; the
   per-leg shape avoids it entirely and keeps on-chain cost linear and
   bounded in the number of identity legs.
3. **No composition with the older CONTEXT residual legs (V-A finding #2
   unchanged).** A body mixing a lane-I-A leg with a
   `TRANSACTION_SIGNED_BY`/validity/`VALUE_PAID_TO_AT_LEAST` leg is owned
   by neither route: the value route declines it (the first leg is not a
   value predicate) and the CONTEXT residual refuses it fail-closed,
   located — in this case at the Credential-typed datum field (its datum
   plan has no Credential row: "unsupported datum field type for \"Self\""
   with code ABAS-CTX-CORE). Tested. Lifting this means giving the CONTEXT
   route an identity-leaf fragment constructor in `Residual_sc_fragment`
   (backend — outside this lane's ACL).
4. **Equality is bytewise on the credential payload only** (WO-I-A
   constraint 3, verbatim). Tags are shape-checked for well-formedness
   (0/1) but not compared, so a PubKey-tag credential whose payload equals
   the own script hash compares equal. Tested and documented; a reviewer
   wanting tag-strict equality should say so explicitly — it would be a
   semantics change against the work order's wording.
5. **Pre-existing, demonstrated (not fixed):** the five-suite full-suite
   failure set in §3 — identical at base, adabasic untouched by all five.
   Additionally: **the W1 R-A merge (`1e7120d5c`) shrank
   `test/adabasic/dune` by 843 lines (60 → 2 test stanzas), silently
   unwiring ~58 legacy adabasic suites** (including
   `test_adabasic_installed_api` and `test_a4g_fc05_residual` — which the
   V-A report cites as a base failure and which no longer runs at this
   branch's base either). Pre-existing at this lane's base, outside this
   lane's mission; flagged for the controller — re-wiring those stanzas is
   a separate decision (it would resurrect whatever state those suites are
   in after three merge generations).
6. **Design alternatives rejected:** (a) one shared own-credential
   resolution feeding all legs of a body — rejected after it exposed the
   continuation-body codegen fragility in §6.2; the per-leg shape is
   semantically identical (each walk fails closed on the same paths) and
   matches the route's existing leg-independence discipline; (b) accepting
   a `PaymentKeyHash`-typed operand for `OWN_SCRIPT_CREDENTIAL_EQ` —
   rejected: the work order's datum-declared credential is typed
   `Credential` (the type system has had the row since
   `basic_type_check.ml:41`), and a raw-hash operand would silently accept
   pubkey-hash payloads as script identities; (c) an own-script variant of
   the pre-lock `OUTPUT_PAID_TO(output, beneficiary)` — that predicate
   lives in the output-reduction route (`FOR EACH`/`live filter`), a
   different route family; the work order's exemplar names the V-lane
   probes, so the two beneficiary-carrying V-A predicates got the
   party-keyed forms.
7. **Cost shape.** The own-credential walk is O(inputs) bounded by 64 per
   identity leg, plus the standard bounded outputs walk per probe. No
   `pluc` measurement was taken (out of scope for this lane; the enrolled
   bounds are the profile the backend already enforces elsewhere).
8. **Round-2 review dispositions** (dossier
   `lode/critical-review/gap-closure-w2/ia/REVIEW.md`, controller rulings
   binding):
   - **F1 (blocking) — fixed** (`cf33587d1`): `ref_comparisons` now
     branches on `id_eq` first (`Builder.if_` on the `PEqualsByteString`
     txid comparison) and descends into the `idx_eq` chain only on match;
     a same-index/different-txid candidate advances past. Both components
     must hold.
   - **F2 (blocking, tied to F1) — fixed** (`a73841f09`): the
     same-index/different-txid reject case added for all three predicates
     in both placements (ahead of / replacing the true own input), plus
     the honest-input positive counterpart. Demonstrated to catch F1:
     the new case fails on the pre-fix tree (`expected reject, got
     success`), passes on the fixed tree (§3).
   - **F3 (minor) — fixed** (`cf33587d1` + this commit): the module
     header comment now states the both-components law explicitly, and
     the §2 semantics-table row states the both-must-hold match and the
     same-index/different-txid failure mode. Round-1 wording elsewhere
     ("both components") described the intended, now-implemented,
     behavior.
   - **F4 (minor) — no action** (per dossier: cosmetic dead-binding
     warnings for ignored pubkey/value decodes, consistent with the V-A
     lane's shape). After the F1 fix the round-1 `own_id_eq`/`own_in_id`/
     `own_id` warnings are gone; the F4 cosmetics remain (§3).
   - **F5 (minor, pre-existing, disclosed) — no action** (per dossier:
     `test_adabasic.ml` unwiring predates the lane; §6.5 stands).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste. Amendment to the ABA-20 table rows:

> | Value/payment predicates (`OUTPUT_PAID_TO`, `VALUE_PAID_TO_AT_LEAST`, `Covers`) | Pre-lock only (`FC05 claim.abas:9`, `FC05 port.abas:19`) | **Sanctioned in the lane-V-A family spelling (ABA-25) as of gap-closure 2026-10-03, extended with the lane-I-A own-script party-keyed forms (ABA-26): `OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT`, `OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT`. Do not write the pre-lock spellings.** |
>
> | Constants and any key-hash/bytestring literal spelling (`CONST x AS T = "…"`; native explicit constructor) | Open decision, FAM-2 | **Still gap for identity literals after gap-closure 2026-10-03 (ABA-26): own identity is context-derived only (`OWN_SCRIPT_CREDENTIAL_EQ`, own-script value probes); credentials and key hashes carry no literal spelling.** |

New rule (next number after ABA-25):

**ABA-26 — Own-script identity in REQUIRE position; identity comes from the
transaction context only.** State the running script's own identity with
the three sanctioned builtins: `OWN_SCRIPT_CREDENTIAL_EQ(Credential)`
(the datum-declared Credential equals my own script credential; equality
is bytewise on the credential payload), `OUTPUTS_PAY_ASSET_AT_LEAST_
TO_OWN_SCRIPT(Policy, TokenName, Bound)` (total quantity of the asset
across outputs paid to my own script ≥ Bound), and
`OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Policy, TokenName)` (at least one
output at my own script carrying a nonzero quantity). The own credential
is resolved from the ScriptContext alone — ScriptInfo's Spending TxOutRef
matched against the transaction inputs (both components must hold:
bytewise txid AND output index) — so the forms are SPENDING-only;
the operand of the equality form is a `Credential`-typed datum field read
(credentials carry no literal spelling, ABA-16/FAM-2), and the probe
operands follow ABA-25's law. A missing or pubkey-locked own input, a
malformed credential shape, or a bound from a negative literal fails
closed. DO (with `WITH DATUM AS D` opening a record with `Self AS
Credential`, `Role AS ByteString`, `TokenName AS ByteString`, `Min AS
Integer` — the role-token shape):

```basic
    ' The role-token output must be back at my own script, intact.
    REQUIRE OWN_SCRIPT_CREDENTIAL_EQ(Self)
    REQUIRE OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)
    REQUIRE OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, Min)
```

DON'T: hash a label or embed a script-hash literal to "know" your own
identity (FAM-2); compare a `PaymentKeyHash` datum field against your own
credential (the equality form takes a `Credential` field; the payload
comparison inside it is the compiler's job); write the pubkey-keyed V-A
spelling where the own-script one is meant (`OUTPUT_PAID_ANY_ASSET(Self_,
…)` takes a `PaymentKeyHash` beneficiary and cannot match script
outputs); use the identity forms under a non-SPENDING purpose (they are
Spending-only); or fold them into an `IF` to smuggle them out of REQUIRE
position.

---

Authored 2026-10-03/04 by the lane I-A worker (GLM-5.3-Flash implementation
agent) from WO-I-A, COMMON-LAWS, the ABA register
(`corpus-translation-2026-09-17/sections/adabasic.md`), the lane V-A report
and route (`basic_value_residual.ml`), and the VA exemplar suite
(`test_va_value_predicates.ml`). Round 2 (2026-10-04) applies the round-1
review rulings (F1/F2/F3) and re-runs every evidence command in this
worktree as recorded above; the round-1 review dossier is at
`lode/critical-review/gap-closure-w2/ia/REVIEW.md`.
