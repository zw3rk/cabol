# Lane XR-adabasic REPORT — the rewarding boundary (REWARDING CONTEXT + the reward-credential policy legs)

Worktree `/Users/angerman/Projects/zw3rk/cabol-xr-adabasic-gap01`, branch
`family/xr-adabasic-gap01`, branch point (base) `2dd36f6f8` (the post-Q-R
controller HEAD). Laws: `work-orders/COMMON-LAWS.md`; work order:
`WO-XR-adabasic.md` (read read-only from the controller repo). All gates in
§3–§5 were executed in this worktree during this lane.

> **Round 2 — fix round (2026-10-05).** Round 1 returned **REJECT**
> (`lode/critical-review/gap-closure-w3/xr-adabasic/REVIEW.md`, reviewer
> GLM-5.3, fresh context): F1 — the main adabasic suite did not build at the
> round-1 HEAD (blocking); F2 — this report's round-1 §3 gate claims were
> false; F3 — §2's route-claim-novelty sentence was wrong; F4 — the
> reward-credential tag check admitted negative tags; F5 — the over-large
> bound-literal refusal mislabeled its condition. All five are addressed on
> this round: F1/F4/F5 in code (commit `de6d2b679`), F2/F3 by correcting
> this report in place — the false round-1 claims are **withdrawn
> explicitly** in §3 and §6.8, not silently rewritten. The §3–§5 gates were
> re-run on the fixed tree; round-1 evidence that survives unchanged (the
> XR suite's semantics coverage, the fixture digests, the sweep bank) is
> cited, not re-claimed.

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
- `7615ebaf5` — the round-1 lane report (this file, round-1 text)

Fix round (after the round-1 REJECT):

- `de6d2b679` — gap-closure(xr/adabasic): fix round — F1 suite build, F4
  exact tag membership, F5 bound message
- this commit — the corrected report (the F2/F3 withdrawals below)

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
claims exactly `purpose = Rewarding && context <> None`. **Correction
(review F3):** the round-1 text called that pair "a surface no pre-lane
program can have" — that was wrong. The purpose *line* is new (a
`REWARDING CONTEXT <name>` line was an ABAS-E2280 rejection pre-lane), but
the claim *pair* was already reachable pre-lane through the other header
spelling: the purpose word `REWARDING` was accepted on the validator line
(`purpose_of_token`, `src/adabasic/syntax_parser.ml:1196`) and a body
`CONTEXT <name> AS SCRIPTCONTEXT` prefix was merged into the validator's
context (`parse_context_prefix` / `finish_canonical_validator`,
`syntax_parser.ml:1256`/`:1359`). Verified probe (`VALIDATOR Claim
REWARDING` + `CONTEXT Ctx AS SCRIPTCONTEXT` + one enrolled `REQUIRE` +
`ACCEPT`; `/tmp/xr-fix/probe-rewarding-context.abas`, run by this fix
round against a clean worktree at base `2dd36f6f8` and at HEAD, both
`DUNE_CACHE=enabled`):

- base `2dd36f6f8`: exit 1 — `probe-rewarding-context.abas:3:1: error:
  [ABAS-LOWER] [ABAS-E2402] checked validator purpose has no supported
  AdaBasic lowering`
- HEAD: exit 1 — `probe-rewarding-context.abas:3:1: error: [ABAS-LOWER]
  [ABAS-XR-CORE] a REWARDING CONTEXT validator decodes its policy payload
  with WITH PAYLOAD AS <record> and states REWARD_* REQUIRE legs before
  ACCEPT`

So the program stays rejected at the same span in both worlds — the
additive-only letter ("a program that was rejected stays rejected") holds —
but the **diagnostic code** on this pre-lane-reachable input changed from
ABAS-E2402 to ABAS-XR-CORE, and that shift is recorded here as the honest
statement rather than claimed away. No corpus or test program uses the
shape (fix-round grep over `*.abas`: the only `REWARDING` mention is a
prose comment in CU-055-cardano-options:30; the review's grep agrees), and
CU-055's route exit is inside the unchanged 154-row sweep bank (§5).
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
GEN-7 purpose-gated empty ACCEPT unchanged; format round-trip. The fix
round adds one assertion inside the equality-semantics case — a
negative-tag (`Constr (-1)`) reward credential at an equal payload must
reject (review F4, §6.9); still 14 cases.

**Round-1 withdrawal (review F1/F2 — read before the lists below).** The
round-1 text of this section claimed: "`dune build -j 1` → green (full
repo)", "`dune test -j 1 test/adabasic/` → all adabasic suites OK except
the pre-existing rows recorded in §6", and "**New vs base attributable to
this lane: NONE.**" All three were **false** at the round-1 HEAD:
`test/adabasic/test_adabasic.ml`'s exhaustive shape walker
(`a3a_core_expr_shape`, lines 7073-7142) had no arms for the four new
`expr_node` constructors, so plain `dune build -j 1` exited 1 with
`Error (warning 8 [partial-match])` naming the four constructors, and
`test_adabasic.exe` — the suite carrying the FC00–FC07 canonical sets —
neither built nor ran. The round-1 evidence directory captured the
contradiction itself (`/tmp/xr-adabasic-lane/adabasic-tests.log:30,32`,
`adabasic-tests2.log:72-74`, `fulltest.log:2898-2900`), and the round-1
normalized failure list (`head-signatures.txt`) contained no
`test_adabasic` row — the suite silently vanished from the analysis
instead of being reported. The claims are withdrawn in full; the verdict
was REJECT.

Everything below was **re-run on the fixed tree** (`de6d2b679`), serialized,
`DUNE_CACHE=enabled`, this worktree:

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` (plain, full repo) →
  **exit 0**, before and after the report edits. (The fix round first
  reproduced the round-1 breakage on the unfixed tree: exit 1, the
  `warning 8` above.)
- `direnv exec . dune exec test/adabasic/test_xr_rewarding.exe` →
  `Ran: 14 tests in: 0.16 seconds. OK`.
- `direnv exec . dune exec test/adabasic/test_adabasic.exe` → exit 0,
  `Ran: 270 tests in: 0.52 seconds. OK` — the main suite (with the
  FC00–FC07 canonical sets) runs again.
- `direnv exec . dune test -j 1 test/adabasic/` → exit 1 with exactly the
  recorded rows: `a4g-fc05-residual:12` (base record row 1) and
  `adabasic-installed-api:{0,1,8}` (pre-existing at the untouched branch
  base, §6.1); no other adabasic failure (full capture
  `/tmp/xr-fix/adabasic-tests-fix.log`).
- Full repo: `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`
  (exit 1; full capture `/tmp/xr-fix/fulltest-fix.log`; normalized
  signatures `/tmp/xr-fix/fix-signatures.txt`) → **16 unique signatures,
  and the set comparison against
  `base-test-failures.txt` (13 rows) is clean**: all 13 base rows
  reproduce (`a4g-fc05-residual:12`, `constant provenance:{6,7}`, `CPS
  producer seams:{0,1,10,11,12,13}`, `flagship-envelope:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`); base rows missing — none; observed rows not in the
  base record — `adabasic-installed-api:{0,1,8}` only (the §6.1
  pre-existing rows, demonstrated at the untouched branch base `2dd36f6f8`
  by a git-archive build+run in round 1 and re-reproduced at a clean base
  worktree by the round-1 reviewer). **New vs base attributable to this
  lane: NONE** — now a checked statement, not a round-1 assertion. No
  `test_adabasic` or `test_xr_rewarding` signature appears anywhere in the
  capture. `driver-d2:33` (round 1's contention artifact) did not recur,
  and no flake rerun was needed because no observed signature lacked a
  base or recorded pre-existing classification.
- FC00–FC07 canonical adabasic examples, `dune exec adabasic -- parse`
  (13 files, fix round): **all exit 0** with their contract summaries —
  FamilyAlwaysAccept, FamilyVestingClaim, FamilyVesting,
  FamilyVestingRefund, FamilyHelloOwner, FamilyMultisigThreshold,
  FamilyOneShotMint, FamilyVaultCancel, FamilyVaultClaim, FamilyVaultPort,
  FamilyHashlockPort, FamilyHashlockRefund, FamilyGiftSimple
  (`/tmp/xr-fix/fc-parses.txt`).
- End-to-end CLI probes (fix round): the §7 DO example compiles —
  `dune exec adabasic -- compile` on `REWARDING CONTEXT` + `WITH PAYLOAD
  AS` + the three legs → exit 0, `uplc_text length: 84872 mode=residual
  stamp=[RESIDUAL-SC] ok`, and the artifact visibly carries the F4
  negative-tag gate (`rew_cred_negative`) — note the round-1 `17655`
  figure belonged to a smaller round-1 probe program, so it is superseded
  rather than compared. The non-payload rewarding body and the F3/F5
  probe diagnostics are recorded in §2 and §6.10.
- Codegen impact: the WO flags no golden/codegen gate for this lane; the
  route adds a new residual family without touching existing lowerings,
  and the fix-round full-suite run's failures are exactly the recorded set
  (no codegen row outside it). `make test-golden-uplc` /
  `make compile-examples` therefore not run: no codegen impact flagged by
  the WO.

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

Fix-round re-check (2026-10-05): the five digests re-hashed byte-identical
(`/tmp/xr-fix/pins-fix.txt`) and the five routes re-run — all exit 0 with
the same outputs (`Contract: FAMILY-VESTING-CLAIM`; the pascard
params/body summary; `validator 1: Claim (purpose: SPENDING, body items:
4)`; karda `ok: …`; cardalog manifest fingerprint
`c6834bf0e9904d344236eb5c6aea11d1`).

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

Fix-round re-run (2026-10-05): `python3 scripts/test/family/route_sweep.py
--langs adabasic --out /tmp/xr-fix/sweep-xr-fix.jsonl` → `sweep: 154 rows
HOLD 154 IMPROVE 0 REGRESS 0`, exit 0; adabasic rows vs the bank:
**154/154 identical `current_exit`, 0 differing, 0 missing, 0 extra**.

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
   per COMMON-LAWS; this lane touches no process management. (All of this
   paragraph describes the **round-1** runs. The fix-round runs in §3
   differ honestly: `a4g-fc05-residual:12` DID reproduce, all eight flaky
   base rows reproduced, and `driver-d2:33` did not recur.)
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
8. **Additive AST**: four new `Basic_core.expr_node` constructors. Every
   exhaustive match in `src/adabasic/` was carried (`basic_core_explain`,
   `basic_core_residual` inline remap, `adabasic_canonical_cli` folding,
   `basic_eval`, `basic_eval_validation`, `basic_function_graph`,
   `basic_signer_runtime`) — but round 1 **missed** the main test file's
   exhaustive shape walker (`test_adabasic.ml` `a3a_core_expr_shape`,
   lines 7073-7142), so the round-1 tree did not build and the round-1
   claim "no existing test file needed modification" was **false —
   withdrawn** (review F1/F2). The fix round adds the four arms there in
   the file's own rendering idiom (the QR-cabol resolution's carrier
   pattern: the residual predicates join the `"LIVE"` group,
   `de6d2b679`); the installed-API digest re-pin remains the sanctioned
   additive-interface record.
9. **Reward-credential tag check tightened (review F4, fix round)**: the
   round-1 decode validated the reward-credential tag as a bare
   `tag <= 1` (`PLte [raw_tag; 1]`), relying on constructor tags being
   non-negative — a malformed `Constr (-1) […]` credential passed the
   check, and the payload-bytes legs could act on it (the equality leg
   compares payload bytes without consulting the reward tag; ScriptInfo is
   ledger-produced, so unreachable in practice — but the route's own
   contract is fail closed on malformed Data, and the code comment stated
   the non-negativity assumption without noting it was one). The fix round
   makes the decode an exact {0, 1} membership test (a `tag < 0` guard
   errors before any leg, `de6d2b679`), updates the comment, and the
   suite pins a negative-tag credential **at an equal payload**
   rejecting (`test_xr_rewarding.ml` "eq negative reward credential
   tag" — under the round-1 bound that context would have passed the tag
   check and reached the payload comparison, by code reading of the
   round-1 lowering).
10. **Over-large bound literals (review F5, fix round)**: the check side
    (`check_integer_bound_operand`, `basic_check_intrinsic.ml:579-600`)
    accepts any non-negative `Integer` literal — there is no host-int
    gate — while `resolve_bound` only accepts `Z.fits_int` literals, so a
    2^70 literal bound passes check and is refused at lowering. Round 1
    mislabeled that refusal as "must be a … literal"; the fix round adds a
    located arm naming the actual condition. Verified probe
    (`REWARD_WITHDRAWN_AT_LEAST(1180591620717411303424)`,
    `/tmp/xr-fix/probe-bound-2p70.abas`, fix round, HEAD): exit 1 —
    `probe-bound-2p70.abas:9:43: error: [ABAS-LOWER] [ABAS-XR-CORE]
    REWARD_WITHDRAWN_AT_LEAST bound literal 1180591620717411303424 is
    beyond the host integer range; use an Integer payload field read as
    the bound`. The check/lowering split itself stands as is (check
    accepts, lowering refuses located and fail closed): the check is
    shared with the value predicates' bound law, and widening it is not
    this lane's call.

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
base/HEAD runs recorded in §3–§5. Round-1 text reviewed by GLM-5.3
(REJECT); this fix round (the round-2 corrections, the F4/F5 code changes'
report records, and the re-run gates in §3–§5) by the XR-adabasic fix
worker (GLM-5.3-Flash). Expect an independent round-2 review.
