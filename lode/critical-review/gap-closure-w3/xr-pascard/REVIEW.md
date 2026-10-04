# XR-pascard lane review (gap-closure W3) — ACCEPT

reviewer: GLM-5.3 (gap-closure w3 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-xr-pascard-gap01`, branch
`family/xr-pascard-gap01`, diff `2dd36f6f839304038caba1552fdd9fb7d913801a..HEAD`
(3 commits: 4c5b5ba53 implementation, 05d44711e tests, af5cbd6ef report).
Wanted: read the binding docs from the lane itself
(`work-orders/COMMON-LAWS.md` in the worktree; `WO-XR-pascard.md` read from
the integration branch, where the controller-side copy lives — the worktree
has no XR WO file, consistent with a controller-side issuance after the
branch point).

## Verdict

**ACCEPT** — merge as-is. The lane delivers the WO's rewarding boundary
correctly, additively, and honestly; every check I ran either passed or
reproduced identically at the base commit (pre-existing). Findings below are
minor/informational; none is blocking and none warrants a revise round.

## A. Law compliance

- **ACL**: `git diff --stat 2dd36f6f8..HEAD` touches exactly
  `src/pascard/*` (14 files incl. new `reward_cred.ml`), `test/pascard/*`
  (2 files + dune stanza), and the report
  `lode/language-family/gap-closure-2026-10-03/lanes/XRpascard-REPORT.md` —
  the WO ACL verbatim. No substrate, ledger, corpus, `flake.nix`, or
  `corpus-idiomatic/` path touched; no ACL amendment needed (the
  `dwfq-2d399863-1` substrate amendment in the review dimensions is the
  cabol lane's; not applicable here — this lane needed no substrate edit).
- **Locked fixtures**: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  at HEAD = `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…`
  — byte-identical to the report's before/after table, and the fixtures do
  not appear in the diff. Route behavior before==after verified by running
  all five COMMON-LAWS route commands at base (`git archive` of
  `2dd36f6f8` into /tmp) and at HEAD: all exit 0 both times with identical
  output (e.g. pascard: `params: [ctx] / body: [require-cardano;
  require-cardano; accept]`). Note: COMMON-LAWS' "exit 1 expected" block
  records the pre-QR-final HARNESS baseline; at this post-QR-final branch
  point the routes land the locked surface (the QR bank), and the binding
  before==after law holds — the report discloses exactly this (§4) rather
  than hiding it. My first pin run printed exit 1 for all five — that was
  my own operational error (`--profile release`, an unbuilt profile); the
  exact COMMON-LAWS commands give the results above.
- **Commits**: all three messages read in full — no attribution trailers of
  any kind. Branch has no remote configured (`git config
  branch.family/xr-pascard-gap01.remote` → absent); nothing pushed.
- **No weakened tests**: the only existing test touched is
  `test/pascard/test_scalar_pkh_const.ml`, and the diff adds two
  `Bytes_reward_cred` refusal arms identical in behavior to their sibling
  arms (assertions unchanged). No golden or corpus file edited.

## B. Additive-only + purpose-gating laws

- **Route sweep** (ran `python3 scripts/test/family/route_sweep.py --langs
  pascard`): `154 rows HOLD 154 IMPROVE 0 REGRESS 0`, exit 0. Per-row diff
  against
  `lode/language-family/gap-closure-2026-10-03/sweep-qr-final-reverification.jsonl`
  (my own script): 154/154 common rows, **0 verdict/exit differences, 0
  new/missing rows** — the banked Q-R flips hold.
- **Grammar additive**: `src/pascard/parser.mly` and `lexer.mll` are
  byte-untouched (not in the diff); the new spellings live in the canonical
  route's hand parser (`surface_bridge.ml`). The `own_hash_is_head` →
  `dotted_head` refactor is behavior-preserving (same DOT::IDENT shape, same
  comparisons, fall-through unchanged); `("tx","withdrawsfrom"/
  "withdrawsatleast")` are new arms where the previous code fell to the
  `PASC-P5-E010` unknown-requirement error. Three malformed probes
  (`Context.Tx.BogusProbe(…)`, `Context.RewardCredMisspelt(…)`, truncated
  `RewardCredIs(`) all still reject (exit 1, located) — rejected stays
  rejected unless a program uses the new forms. No positional renumbering;
  new AST constructors are appended (`surface_ast.ml:418-443`,
  `pascore.ml:390-415`).
- **Byte-stability at the artifact level**: the GEN-7 empty
  `purpose rewarding` accept compiles byte-identically at base and HEAD
  (sha256 `42976f55f30af063ea84961b2deffcb65e27edac7d8e0ae89d21b76137428c2e`,
  `diff` empty); corpus unit CU-001 `.pascard` likewise
  (`bf590915fe48ecd0ca84d05785a5848ba9b978612a9fb17d41cc1af049e98ca3`,
  byte-identical).
- **Corpus spot-checks**: parsed CU-001, CU-005, CU-007, CU-013, CU-021
  `.pascard` at HEAD — all exit 0, matching each unit's VERIFICATION.md
  recorded baseline (`exit: 0 / parsed-clean`).
- **Per-purpose gating, both directions**: the four guards refuse at
  check/compile unless the effective purpose is Rewarding — declared
  `purpose spending` AND the no-clause Spending default both refuse
  `PASC-P5-E013` (`reward_cred.ml:294-307`; tested with artifact-absence
  assertions). The compiled residual carries the runtime S-02 gate
  (`B.Purpose_gate` Rewarding = tag 2, arity 1 — `purpose_gate.ml:25`,
  exact tag+field-count check), and the tests feed it a Spending fixture
  and a Minting-shaped ScriptInfo: both reject at evaluation. The gating is
  per-form (each new require form claims its route via `scan_program`;
  there is no blanket mode flag).
- **FAM-2 identity-from-context**: `Context.RewardCred` is decoded from the
  ScriptInfo at run time (`reward_cred.ml:328-370`); literals/consts are
  accepted only in the EXPECTED operand slot; `RewardCred` in a Sha256
  digest slot or an Integer slot refuses `PASC-P5-E005` located
  (`surface_resolve.ml:1583-1588`; line-asserted in tests).
- **GB legacy bitwise lowering**: nothing in the diff touches any bitwise
  spelling or lowering (pascard surface untouched there; no changes outside
  `src/pascard`+`test/pascard`), so the blaster-pinned byte-exactness is
  preserved by construction.

## C. Implementation correctness

Read the full 2,289-insertion diff. Ground shapes verified against the
substrate: `ScriptInfo.rewarding_tag = 2`, `Rewarding.credential_idx = 0`,
`TxInfo.wdrl = 6` (`src/common/plutus_v3.ml:64,87-88,27`). The lowering
(`src/pascard/reward_cred.ml`) does what the report's semantics table claims:

- `reward_cred_payload` (l.328): ScriptContext Constr 0 → field 2 →
  ScriptInfo Constr 2 → field 0 → Credential Constr 0/1 → field 0 →
  UnBData; any wrong tag or arity runs `reject` (`Vp.expect_constr` checks
  the tag before projecting). Fail-closed.
- `V2_reward_cred_is` (l.623): `PEqualsByteString` of the decoded payload
  vs the resolved operand — matches the table (payload-bytes equality;
  see finding 2).
- `V2_reward_cred_is_pub_key` (l.638): tag == 0 required; a Script
  credential rejects. Fail-closed on other tags.
- `staking_key_match` (l.391): StakingCredential Constr 0 → inner
  credential payload compare; Constr 1 (pointer) → `unmatched` (can never
  equal a hash operand); any other tag → `reject`. Correct.
- `withdraws_from_core` (l.454) / `withdraws_at_least_core` (l.505):
  `PUnMapData` walk over TxInfo field 6 with a `found` flag — a second
  matching entry rejects (the value-lane duplicate law), a missing entry
  rejects (presence; for the bound, quantity 0 fails any non-negative
  minimum), the matched entry's value is `PUnIData`-decoded (non-integer
  errors the builtin = fail-closed), and `at_least` is `bound ≤ have`
  (`value_predicates.ml:515-520`). The negative-literal bound is refused at
  resolve (`PASC-P5-E009`, `surface_resolve.ml:1946-1950`).
- **No silent fallbacks**: every other route that could see the new forms
  refuses them located rather than mishandling them — teaching route
  (`v2_teaching.ml:124-128`, `v2_teaching_core.ml:273-280`), output-datum
  route (`output_datum.ml:120-126,190-197`), value-predicate operand
  lookup (`value_predicates.ml:467`, defensive refusal). The resolve-time
  `fallback_expr` for `Reward_cred_ref` (`surface_resolve.ml:266-268`)
  mirrors the existing `Own_hash_ref` script-record posture and is covered
  by the E022 teaching-surface test. Operand checks
  (`reward_cred.ml:110-162`) close the slot set to literal/const/
  RewardCred (+ Int_lit for the bound) and refuse everything else located,
  redeemer operands at their own index span (E022).
- Diagnostics carry exact positions (file:line:col) on every error path I
  probed (undeclared context, missing params, missing parens, unknown
  members, wrong slots).

## D. Test quality (ran myself)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → green.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/pascard/` →
  3 failing executables, **all three reproduced identically at the base
  commit** (fresh `git archive` of `2dd36f6f8` in /tmp, same commands):
  `flagship-envelope:5` ("FC01 pretty ceiling status changed (re-pin
  deliberately): exceeded 245323 > 30000"), `threshold-v2:15` ("FC03
  FC03-v2: pretty finite envelope"), `pascard-pc03-installed-api:0` (CMI
  digest "not equal"). Pre-existing/environmental — and all disclosed in
  the report §3.
- Lane suite `test_xr_rewarding.ml`: **13/13 green** (OUnit log: `Ran: 13
  tests … Errors: 0. Failures: 0.`). The tests are genuinely value-level:
  concrete REWARDING V3 ScriptContext fixtures (withdrawals map installed
  by TxInfo surgery) evaluated through the compiled residual, with
  accept/reject on both sides of every boundary (999/1000/2000; pointer
  no-match; duplicate-law reject; missing-entry reject; script-credential
  reject), wrong-purpose at compile (E013, declared and default) and at
  evaluation (Spending fixture + Minting-shaped ScriptInfo), seven
  line-asserted located diagnostics, and additivity pins (empty rewarding
  accept, shell-4 legacy route, V-P route).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/family/` → exit 0,
  zero failures (C01 agreement + portfolio).
- Full-repo `dune test -j 1`: **not run** (the controller runs the
  serialized full suite at merge, per the review charter); the report's
  full-suite disclosure (recorded base signatures + a4g-fc05-residual:12 +
  pc03) is consistent with my pascard-scope evidence but not independently
  verified by me beyond this scope.

## Report honesty

The report is complete per the COMMON-LAWS contract (summary, semantics
table, test evidence, fixture pins, GAP-class retirement, uncertainties,
REGISTER PROPOSAL with DO/DON'T) and unusually candid: it discloses the
COMMON-LAWS exit-1 vs post-QR exit-0 baseline discrepancy, the datum-operand
structural impossibility, its own first-run test bug, the pc03 CMI class,
and the pre-existing a4g failure with base-commit evidence. Every claim I
could check reproduced (13/13, sweep 154-HOLD, per-row 0 diffs, fixture
digests/routes, byte-identical empty-accept compile). One claim did not
reproduce exactly for me — see finding 1 — a nuance, not a cover-up: the
failure class is disclosed either way.

## Findings

1. **minor** — `pascard-pc03-installed-api:0` at base: the report (§3, §6.3)
   says "I verified it PASSES at the base commit (exit 0), so the lane is
   the cause". In my fresh `git archive` build of `2dd36f6f8` the same test
   FAILS with the same "not equal" signature
   (`test/pascard/test_pc03_installed_api.ml:35-37` pins CMI digests whose
   own comment says they "move when the wrapped Cabol_pascard module
   inventory changes"). So the lane-vs-base attribution is not reproducible
   in a fresh tree; the failure may be install-state- or fingerprint-class
   at base as well. Non-blocking either way — disclosed, fingerprint-only,
   controller re-pins at merge — but the controller should treat the
   "passes at base" claim as unconfirmed.
2. **minor** — `RewardCredIs` compares payload bytes only, so a Script
   (stake-script) credential whose hash bytes equal the declared key-hash
   operand matches (`reward_cred.ml:634-637`; pinned by the test "script
   credential with same payload matches"). This is documented in the
   semantics table and the PAS-24 proposal ("PubKey and Script stake
   credentials compare by payload bytes") and is cryptographically
   impractical to exploit (28-byte hash preimage); combined with
   `RewardCredIsPubKey()` a policy can pin the variant when it matters.
   Design note for the controller's register decision, not a defect.
3. **minor (admitted limitation, accepted)** — the WO's minimum surface
   names "equality against a datum-declared credential"; under the
   REWARDING ScriptInfo (Constr 2 [Credential], no datum channel in Plutus
   V3) that operand is structurally impossible, and the lane refuses it
   located at check time (`reward_cred.ml:118-122`, E025) with the
   literal/const/`RewardCred` operands sanctioned instead. Genuinely true,
   scoped, disclosed (report §6.1); fabricating a datum channel would have
   been the wrong fix. Likewise the count-probe → presence collapse (§6.2)
   is correct on a map with the duplicate law.
4. **informational** — the pascard scope's `flagship-envelope:5` /
   `threshold-v2:15` failures are pre-existing at base (my verification,
   identical messages) and disclosed; `a4g-fc05-residual:12` (AdaBasic,
   out of ACL) is disclosed with the author's base-commit evidence and is
   outside this lane's scope.

## Checks run (commands + outcomes)

- `git -C … status / log / diff --stat 2dd36f6f8..HEAD` — clean tree, 3
  commits, ACL-only paths, no trailers, no remote.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` — digests
  above, match the report table.
- COMMON-LAWS route commands (5×) at HEAD and at base — all exit 0, output
  identical (before==after; post-QR-final state).
- `dune build -j 1` (DUNE_CACHE=enabled, direnv) — green.
- `dune test -j 1 test/pascard/` — 3 failing executables, all reproduced at
  base; `test_xr_rewarding` 13/13 green (OUnit log read).
- `dune test -j 1 test/family/` — exit 0, no failures.
- `python3 scripts/test/family/route_sweep.py --langs pascard` — 154 HOLD /
  0 IMPROVE / 0 REGRESS; per-row JSONL diff vs QR-final: 0 differences.
- pascard parse on CU-001/005/007/013/021 — exit 0 each (= VERIFICATION.md
  baseline); pascard compile of CU-001 and of the empty rewarding accept,
  base vs HEAD — byte-identical UPLC.
- 3 malformed + 3 edge probes (unknown members, truncation, undeclared
  context, missing params, missing parens) — all exit 1, located
  file:line:col diagnostics.
- Read: full lane diff (all 18 files), `reward_cred.ml` in full,
  `value_predicates.ml` helpers (`expect_constr`, `un_*`, `at_least`,
  `txinfo_fields`), `purpose_gate.ml` (Rewarding tag 2 arity 1),
  `plutus_v3.ml` constants, `test_xr_rewarding.ml` in full, the amended
  WO from the integration branch, COMMON-LAWS, the register's PAS-11/PAS-15
  rows, and the author's report.
