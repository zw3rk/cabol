# Lane XR-adabasic REPORT — the rewarding boundary (REWARDING CONTEXT + the reward-credential policy legs)

Worktree `/Users/angerman/Projects/zw3rk/cabol-xr-adabasic-gap01`, branch
`family/xr-adabasic-gap01`, branch point (base) `2dd36f6f8` (the post-Q-R
controller HEAD). Laws: `work-orders/COMMON-LAWS.md`; work order:
`WO-XR-adabasic.md` (read read-only from the controller repo). All gates in
§3–§5 were executed in this worktree during this lane.

## 1. Summary

Adabasic now has a sanctioned **rewarding** boundary. The carrier is the
purpose-constrained context line, exactly as the WO sets it: the canonical
skeleton gains **`REWARDING CONTEXT <name>`** as the rewarding twin of the
QR-landed `SPENDING CONTEXT <name>` line (`syntax_parser.ml`'s
`parse_purpose_context_line`; the MINTING/CERTIFYING/VOTING/PROPOSING lines
keep their **ABAS-E2280** rejections — a purpose line is never accepted by
analogy, ABA-20).

Four typed **REWARD-position predicates** are the policy vocabulary (WO
constraint 2), checked in `basic_check_intrinsic.ml` and lowered by a new
route, `src/adabasic/basic_rewarding_residual.ml`:

- `REWARD_CREDENTIAL_EQ(credential)` — the reward credential (Plutus V3
  ScriptInfo `RewardingScript = Constr 2 [Credential]`, the S-02 model)
  equals a `Credential`-typed payload field; bytewise payload equality,
  tag-sensitive (the lane I-A law).
- `REWARD_PAYS_TO_KEY(key)` — the reward credential is a PubKey credential
  whose payload equals the operand (a `PaymentKeyHash` payload field or the
  56-hex literal, the lane V-A beneficiary law). A Script credential is a
  well-formed "no" (the policy rejects); malformed shapes fail closed.
- `REWARD_WITHDRAWN_PRESENT()` — the withdrawals view (`TxInfo.wdrl`, field
  6) lists an entry keyed by the reward credential: the claim is visible in
  the transaction (the census's withdrawals VIEW class).
- `REWARD_WITHDRAWN_AT_LEAST(bound)` — the lovelace withdrawn for the
  reward credential reaches the bound (an absent entry counts as 0; the
  value predicates' bound law, with the runtime non-negative guard for
  field bounds and ABAS-E2261 for negative literals).

The body idiom is the sanctioned record-decode shape with an honest runtime
source: **`WITH PAYLOAD AS <record>`**. A rewarding ScriptInfo carries no
datum, so the purpose payload rides the position every V3 purpose shares —
the redeemer (the CABOL family model binds `REWARD-REDEEMER` in the same
position; the substrate's V3 preamble binds a datum for Spending only). The
record decodes once (Constr 0, exact declared field count, typed fields,
no partly decoded payload reaches the legs) and the reward credential
decodes once before any leg runs (tag validated ∈ {0,1} + payload bytes).

Fail-closed law (WO constraint 3): the S-02 purpose gate dominates the body
— a wrong-purpose or malformed/wrong-arity ScriptInfo rejects before any
policy leg; a missing/malformed payload, a malformed credential tag, or a
malformed withdrawals entry rejects; the route claims every REWARDING
CONTEXT validator, so a body that does not decode `WITH PAYLOAD AS` over
`REWARD_*` legs is refused with a located **ABAS-XR-CORE** diagnostic
naming the sanctioned shape. Identity comes from the transaction context
only — never a literal, never a label hash (FAM-2).

Files touched (all inside the ACL):

- `src/adabasic/syntax_parser.ml` — the `REWARDING CONTEXT <name>` purpose
  line; the two malformed purpose-line diagnostics name both sanctioned
  spellings.
- `src/adabasic/basic_core.ml|.mli` — four additive `expr_node`
  constructors (`Reward_credential_eq`, `Reward_pays_to_key`,
  `Reward_withdrawn_present`, `Reward_withdrawn_at_least`).
- `src/adabasic/basic_check_intrinsic.ml` — the four typed checks; arity
  codes **ABAS-E2281..E2284**; operand-type laws reuse the mirrored
  register rows (credential ABAS-E2273, beneficiary ABAS-E2254, bound
  ABAS-E2257, negative bound ABAS-E2261); FUNCTION-name collisions
  reserved for all four.
- `src/adabasic/basic_check.ml` — `WITH PAYLOAD AS <record>`
  (`path_is_payload` + the `check_with_as` branch), REWARDING-only; under
  any other purpose the pre-lane WITH refusal stands unchanged.
- `src/adabasic/basic_rewarding_residual.ml` (new) — the route.
- `src/adabasic/adabasic_canonical_cli.ml` — the route slots into the
  checked-contract chain after lane T-A's validity-end route, before the
  purpose switch; the four constructors carried in constant folding.
- `src/adabasic/basic_core_explain.ml`, `basic_core_residual.ml`,
  `basic_eval.ml`, `basic_eval_validation.ml`, `basic_function_graph.ml`,
  `basic_signer_runtime.ml` — exhaustive-match carriers (explain rendering,
  FUNCTION inline remap, host-eval refusal like the V-A/I-A forms, call
  graph, signer-leg scan).
- `src/adabasic/dune` — module registration (modules + private_modules).
- `test/adabasic/test_xr_rewarding.ml` (new) + `test/adabasic/dune`
  (registration only).
- `test/adabasic/test_adabasic_installed_api.ml` — `basic_core.mli` digest
  re-pinned for the additive interface (the sanctioned path V-A/R-A used).

Commits (this lane branch, in order):

- `24f4fdee9` — gap-closure(xr/adabasic): the REWARDING CONTEXT purpose
  line + typed rewarding predicates (check side)
- `aaf3c0a0c` — gap-closure(xr/adabasic): the rewarding residual route +
  value-level evidence
- this commit — the lane report (this file)

## 2. Semantics table — forms added

| Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `REWARDING CONTEXT <name>` (purpose line, canonical skeleton) | — (fixes purpose + context name) | — | AST purpose `Rewarding`; the residual route gates with the S-02 Rewarding shape (ScriptInfo tag 2, exactly 1 field) before the body | wrong-purpose or malformed/wrong-arity ScriptInfo → runtime reject (gate dominates the body); `MINTING/VOTING/… CONTEXT` still reject at parse with ABAS-E2280 |
| `WITH PAYLOAD AS <Record>` (REWARDING validators only) | fields: byte-typed (`PaymentKeyHash`/`TxId`/`ByteString`), integer-typed (`PosixTime`/`Lovelace`/`Integer`), or `Credential` | — | decodes the redeemer (ScriptContext field 1) as Constr 0 with exactly the declared field count; each field bound once, in declaration order (UnBData / UnIData / raw Data) | missing or malformed payload → fail-closed reject before any leg; an unsupported field type is a located ABAS-XR-CORE refusal at plan time |
| `REWARD_CREDENTIAL_EQ(cred)` | `cred`: Credential-typed payload field (no literal spelling exists) | Boolean (REQUIRE position) | reward credential payload (decoded once: tag ∈ {0,1}, UnBData) bytewise `EqualsByteString` the operand's payload (operand tag-sensitive, both shapes decode) | wrong payload → reject; wrong operand/malformed tag → fail-closed reject |
| `REWARD_PAYS_TO_KEY(key)` | `key`: PaymentKeyHash payload field or 56-hex literal | Boolean (REQUIRE position) | reward tag = 0 (PubKey) and payload `EqualsByteString` the key | Script credential (tag 1) → false → reject; malformed → fail-closed reject |
| `REWARD_WITHDRAWN_PRESENT()` | — | Boolean (REQUIRE position) | bounded walk (8) over `TxInfo.wdrl` (field 6, Map): first StakingCredential `Constr 0 [Credential]` whose credential payload equals the reward payload → accept | exhausted map → reject; pointer-keyed entries (Constr 1) skip; malformed staking tag or non-integer amount → fail-closed reject |
| `REWARD_WITHDRAWN_AT_LEAST(bound)` | `bound`: non-negative integer literal or Integer payload field | Boolean (REQUIRE position) | same walk summing the matched entry's lovelace (keys unique; absent = 0), then `bound ≤ sum`; field bounds carry the runtime non-negative guard | below bound / absent → reject; negative field bound → reject (guard); negative literal → check-time ABAS-E2261 |

Route ownership (additive-only): `Basic_rewarding_residual.try_compile`
claims exactly `purpose = Rewarding && context <> None` — a surface no
pre-lane program can have (the purpose line was an ABAS-E2280 rejection).
Empty-ACCEPT rewarding validators without a context keep their exact
previous GEN-7 route; other purposeful shapes keep ABAS-E2402.

## 3. Test evidence

New suite `test/adabasic/test_xr_rewarding.ml` — 14 OUnit2 cases through
the real compiler (parse tree values, `Adabasic_canonical_cli.compile_source`,
reference-CEK evaluation on concrete V3 ScriptContext Data; no structural
smoke): per-leg parse/compile positives; accept/reject values for all four
predicates including the tag-sensitivity laws (pubkey-tag operand at equal
payload compares equal; script-credential reward rejects the key probe even
at an equal payload), the 56-hex literal, withdrawals present/zero-entry/
absent/foreign/pointer-key/malformed-amount/malformed-staking-tag, bound
laws (met / below / absent-at-zero / negative field bound / literal bounds);
wrong-purpose, malformed-tag and wrong-arity ScriptInfo fail closed after
the gate; payload non-constr and wrong-field-count fail closed; located
parse diagnostics (ABAS-E2280 at 7:5 for MINTING/VOTING lines, ABAS-E2101
for the dangling purpose word naming the rewarding spelling); located check
diagnostics (ABAS-E2281..2284 arities; ABAS-E2273/E2254/E2257/E2261 operand
laws at exact operand columns); located route refusals (ABAS-XR-CORE at the
validator for a datum-decode body, a no-decode body, and a mixed leg);
`WITH PAYLOAD` under SPENDING keeps the pre-lane ABAS-E-NARROW refusal;
GEN-7 purpose-gated empty ACCEPT unchanged; format round-trip.

Commands run (serialized, `DUNE_CACHE=enabled`, this worktree):

- `direnv exec . dune build -j 1` → green (full repo; the final gate ran
  `dune build -j 1` then `dune test -j 1 --force`).
- `direnv exec . dune exec test/adabasic/test_xr_rewarding.exe` →
  `Ran: 14 tests in: 0.21 seconds. OK`.
- `direnv exec . dune test -j 1 test/adabasic/` → all adabasic suites OK
  except the pre-existing rows recorded in §6 (`a4g-fc05-residual:12` is in
  the campaign base record; the three `adabasic-installed-api` rows fail at
  the untouched branch base too — demonstrated, see §6).
- Full repo: `direnv exec . dune build -j 1` → green, then `direnv exec .
  dune test -j 1 --force` (full capture `/tmp/xr-adabasic-lane/fulltest.log`).
  Normalized failure signatures (9) compared with
  `lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`
  (13 rows):
  - reproducing base rows: `a4g-fc05-residual:12`, `flagship-envelope:5`,
    `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
    `threshold-v2:15`;
  - base rows not reproducing this run (known-flaky base rows recovering,
    exactly as the QR lane observed): `CPS producer seams:{0,1,10,11,12,13}`,
    `constant provenance:{6,7}`;
  - not in the base record, neither attributable to this lane:
    `adabasic-installed-api:{0,1,8}` (one shared cause — the `syntax_ast.mli`
    digest pin — demonstrated failing at the untouched branch base
    `2dd36f6f8`, §6.1) and `driver-d2:33` (a child-process pid timeout under
    full-suite load, 40.74 s wall; the scheduling-law rerun of the smallest
    affected gate passed isolated — `dune exec
    test/family_driver/test_driver_d2.exe` → `Ran: 50 tests in: 14.32
    seconds. OK`).
  - **New vs base attributable to this lane: NONE.**
- End-to-end CLI probe (after the full run freed the build lock):
  `dune exec adabasic -- compile` on a `REWARDING CONTEXT` + `WITH PAYLOAD
  AS` program → exit 0, `uplc_text length: 17655 mode=residual
  stamp=[RESIDUAL-SC] ok`; a non-payload rewarding body refuses located
  (`6:1 … [ABAS-XR-CORE] a REWARDING CONTEXT validator decodes its policy
  payload with WITH PAYLOAD AS <record> …`).
- Codegen impact: the WO flags no golden/codegen gate for this lane; the
  route adds a new residual family without touching existing lowerings,
  and the full-suite goldens are green (§3 full run). `make
  test-golden-uplc` / `make compile-examples` therefore not run: no codegen
  impact flagged by the WO.

## 4. Fixture pin check

sha256 before (`/tmp/xr-adabasic-lane/pins-before.txt`) and after
(`/tmp/xr-adabasic-lane/pins-after.txt`) — **identical, byte for byte**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

(The `.abas` digest matches the style guide's pinned
`964b9604…f649d9`.)

Route exits before (base `2dd36f6f8`) and after (HEAD) — **identical**; at
this post-Q-R branch point all five locked fixtures' routes are accepted
(the QR flips are banked), and each stayed exactly as measured:

| Route | Before | After |
|---|---|---|
| `cabol -- parse …cabol` | exit 0 — `Successfully parsed … Contract: FAMILY-VESTING-CLAIM` | exit 0 (unchanged) |
| `pascard -- parse …pascard` | exit 0 — `params: [ctx] / body: [require-cardano; require-cardano; accept]` | exit 0 (unchanged) |
| `adabasic -- parse …abas` | exit 0 — `…validator 1: Claim (purpose: SPENDING, body items: 4)` | exit 0 (unchanged) |
| `karda -- check …karda` | exit 0 — `ok: …` | exit 0 (unchanged) |
| `cardalog -- check …clog` | exit 0 — locked-surface manifest (fingerprint `c6834bf0e9904d344236eb5c6aea11d1`) | exit 0 (unchanged) |

(Note: the COMMON-LAWS fixture block's "exit 1 expected" lines record the
stage-0 pre-lock baseline; at this post-Q-R branch point the recorded
before-state is the banked QR behavior above, and the check's demand — the
fixtures' bytes and route behavior must be identical before and after — is
met exactly.)

## 5. Sweep-delta check (WO constraint 4d)

`python3 scripts/test/family/route_sweep.py --langs adabasic --out
/tmp/xr-adabasic-lane/sweep-xr-head.jsonl` → `sweep: 154 rows  HOLD 154
IMPROVE 0  REGRESS 0`, exit 0. Per-row comparison of every adabasic row
against `sweep-qr-final-reverification.jsonl`: **154/154 identical
current_exit values; zero clean→rejected flips; zero rejected→clean flips;
zero missing rows.** Everything the QR wave banked parsed exactly as
before.

## 6. Uncertainties / findings

1. **Pre-existing failure demonstrated, not fixed**: the three
   `adabasic-installed-api` rows (`:0/:1/:8`) fail at HEAD with one shared
   cause — the `syntax_ast.mli` installed-interface digest pin
   (`955e2066…` vs the installed `4ff382be…`). This reproduces at the
   untouched branch base: a clean `git archive 2dd36f6f8` checkout, built
   `@install` with the shared dune cache, fails the same test with the same
   digest (run recorded during this lane; scratch removed afterwards). The
   drift was introduced by the QR merge wave (QR landed `Dim_init` and
   `program.uses` in `syntax_ast.ml|.mli`; commit `866c88f8e` was the last
   to touch the installed-api test). Per COMMON-LAWS (never fix unrelated
   code inside a lane) this is recorded, not re-pinned — the controller
   owns the merge-side decision. My own additive interface change
   (`basic_core.mli`) IS re-pinned in the same test file, which is the
   sanctioned path V-A/R-A used.
2. **`a4g-fc05-residual:12`** (source-map references) failed in the
   adabasic-dir run and is in the campaign base record; it did not
   reproduce in the final full-suite run (the known-flaky base row
   recovering, exactly as the QR lane recorded). Conversely, eight base
   rows (`CPS producer seams:{0,1,10,11,12,13}`, `constant
   provenance:{6,7}`) did not reproduce in the final run — the same
   known-flaky class the QR lane observed. **`driver-d2:33`** (family
   driver, "early failure kills descendants") timed out on a child pid
   file under full-suite load and passed on the scheduling-law isolated
   rerun — a contention artifact, preserved as inconclusive-then-recovered
   per COMMON-LAWS; this lane touches no process management.
3. **Minting scope (WO "second" clause)**: the census records adabasic
   minting as *none* (only cabol's MINTING-INFO and pascard's FC04 shell
   are partial), and the controller dispatched no adabasic minting work
   order (the W3 minting lanes are M-C/K/L/P; adabasic's M-A was
   arithmetic). Adabasic's mint legs already exist on the sanctioned
   surface (`TRANSACTION_MINTS_EXACTLY_ONE`, GEN-5/GEN-10). Landing a full
   `MINTING CONTEXT` line would exceed "add only what your style guide's
   register names as missing, per the census", so this lane lands the
   rewarding half only; `MINTING CONTEXT` still rejects (ABAS-E2280) and
   stays a recorded ABA-20 purpose gap.
4. **The payload position is the redeemer** — a design decision taken on
   lane authority, grounded in the substrate: Plutus V3's RewardingScript
   carries no datum (`transform.ml`'s preamble binds a datum for Spending
   only), and the family's own CABOL model binds `REWARD-REDEEMER` as the
   rewarding payload (`test/contracts/blaster_stake_credential_*.cabol`
   LINKAGE sections). `WITH PAYLOAD AS` names the position honestly instead
   of overloading `WITH DATUM AS` (rejected alternative: reusing the DATUM
   spelling for a redeemer read — a keyword lie). The register proposal
   (§7) pins this.
5. **Named runtime rejects are not observable in the flat artifact**: the
   backend flattens `TError msg` to `(delay (error))` and the reference CEK
   reports the generic `error term` / machine-fault messages. The value
   tests therefore assert the fail-closed rejection itself (and the
   compile-time located diagnostics), not runtime message strings. This is
   shared-substrate behavior (the V-A/I-A routes' runtime rejects are
   equally message-free in the artifact), not new to this lane.
6. **Kernel Layout re-export gap (substrate finding)**:
   `Cabol_kernel.Script_context.Layout.ScriptInfo` re-exports only the
   Spending and Minting purpose submodules; the Rewarding field index is
   taken directly from the source-of-truth table
   (`Cabol_common.Plutus_v3.ScriptInfo.Rewarding.credential_idx`) with a
   comment. Widening the re-export is `src/kernel` — outside this lane's
   ACL (and already recorded by the PasCard lane's report).
7. **Zero-arg predicate spelling**: `REWARD_WITHDRAWN_PRESENT()` takes
   parens, matching the house zero-arg spelling
   (`TRANSACTION_MINTS_EXACTLY_ONE()`); the bare-identifier form stays an
   ordinary name (undefined-name E2204 if unbound) — no parser change.
8. **Additive AST**: four new `Basic_core.expr_node` constructors; every
   exhaustive match was carried (`basic_core_explain`, `basic_core_residual`
   inline remap, `adabasic_canonical_cli` folding, `basic_eval`,
   `basic_eval_validation`, `basic_function_graph`, `basic_signer_runtime`);
   no existing test file needed modification (the installed-API digest
   re-pin is the sanctioned additive-interface record).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`
(controller owns the register; numbering continues after the highest
applied rule — shown as ABA-28 assuming the QR lane's ABA-27
route-landing rule lands first; renumber as the controller prefers).

---

Amendment to the **ABA-20** table row (non-spending purposes):

> | Non-spending purposes (MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING) | Only `SPENDING CONTEXT` was sanctioned (LD-A3); **the REWARDING member is sanctioned as of gap-closure 2026-10-03 (lane X-R, ABA-28): `REWARDING CONTEXT Ctx` is the rewarding boundary and `MINTING/CERTIFYING/VOTING/PROPOSING CONTEXT` remain ABAS-E2280 rejections — record those four as purpose gaps; never write them by analogy** | Spell rewarding per ABA-28; record the other four as gaps |

New rule:

**ABA-28 — The rewarding boundary: `REWARDING CONTEXT Ctx`, the payload
record, and the four reward-credential legs.** A validator serving the
REWARDING script purpose opens with the purpose line `REWARDING CONTEXT
Ctx` (the canonical skeleton's purpose-constrained context line, mirroring
`SPENDING CONTEXT`; a `MINTING/CERTIFYING/VOTING/PROPOSING CONTEXT` line by
analogy is an ABAS-E2280 rejection). The policy view is the credential
being rewarded — Plutus V3 ScriptInfo's `RewardingScript = Constr 2
[Credential]` — read from the transaction context only; the compiler never
fabricates identity (FAM-2). The body decodes the purpose payload once —
`WITH PAYLOAD AS <Record>`, a REWARDING-only form: a rewarding ScriptInfo
carries no datum, so the payload is the redeemer position every V3 purpose
shares (Constr 0, exactly the declared field count, fields typed as
declared; byte-typed, integer-typed, and `Credential` fields are the
sanctioned shapes) — and states the four sanctioned legs, one per
`REQUIRE` (ABA-10), before `ACCEPT`:

- `REWARD_CREDENTIAL_EQ(Cred)` — the reward credential equals the
  `Credential`-typed payload field `Cred`; equality is bytewise on the
  credential payload and tag-sensitive on the operand (both well-formed
  shapes decode; a wrong tag fails closed). Credentials carry no literal
  spelling (ABA-16).
- `REWARD_PAYS_TO_KEY(Key)` — the reward credential is a PubKey credential
  whose payload equals `Key` (a `PaymentKeyHash` payload field or a 56-hex
  string literal, the beneficiary law). A Script credential is a
  well-formed "no" — the leg fails and the validator rejects.
- `REWARD_WITHDRAWN_PRESENT()` — the withdrawals view (`TxInfo.wdrl`)
  lists an entry keyed by the reward credential; a pointer-keyed entry
  cannot match and is skipped.
- `REWARD_WITHDRAWN_AT_LEAST(Bound)` — the lovelace withdrawn for the
  reward credential reaches `Bound` (a non-negative integer literal or an
  Integer payload field; an absent entry counts as quantity 0; a negative
  literal is ABAS-E2261 and a negative field bound is runtime-rejected).

Every missing or malformed shape on the path (wrong-purpose ScriptInfo,
malformed payload, malformed credential or withdrawals entry) fails closed;
no partly decoded payload reaches a leg. DO:

```basic
CONTRACT RewardGate
TARGET PlutusV3
TYPE RewardPayload AS RECORD
  PayTo AS Credential
  StakeKey AS PaymentKeyHash
  Min AS Integer
END TYPE
VALIDATOR Claim
    REWARDING CONTEXT Ctx
    WITH PAYLOAD AS RewardPayload
        ' The reward goes to the payload-declared party, at its stake key.
        REQUIRE REWARD_CREDENTIAL_EQ(PayTo)
        REQUIRE REWARD_PAYS_TO_KEY(StakeKey)
        REQUIRE REWARD_WITHDRAWN_AT_LEAST(Min)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a `MINTING CONTEXT Ctx` line by analogy (ABAS-E2280; ABA-20);
`WITH DATUM AS` under the rewarding line (the route refuses it with a
located ABAS-XR-CORE diagnostic — a rewarding context has no datum);
embedding a credential or key-hash literal (ABA-16/FAM-2 — the operands
are payload fields, except the sanctioned 56-hex key spelling at
`REWARD_PAYS_TO_KEY`); comparing a `PaymentKeyHash` field at
`REWARD_CREDENTIAL_EQ` (that leg takes a `Credential` field; the payload
comparison inside it is the compiler's job); writing a `REWARD_*` leg
outside REQUIRE position or under a non-REWARDING purpose (the other
routes refuse them with their own located diagnostics); or leaving a leg's
failure direction implicit — the pubkey probe rejects on a script
credential, it does not skip it.

---

Report authored 2026-10-05 by the lane X-R/adabasic worker (GLM-5.3-Flash
implementation agent) from WO-XR-adabasic, COMMON-LAWS, the adabasic
register (`corpus-translation-2026-09-17/sections/adabasic.md`), the
substrate's S-02 purpose model (`src/cps/transform.ml`,
`src/backend/purpose_gate.ml`), the lane V-A/I-A route exemplars, and the
base/HEAD runs recorded in §3–§5. Expect an independent GLM-5.3 review.
