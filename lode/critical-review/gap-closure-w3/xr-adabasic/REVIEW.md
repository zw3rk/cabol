# XR-adabasic lane review (gap-closure w3) — REJECT

reviewer: GLM-5.3 (gap-closure w3 lane review, fresh context)

Range reviewed: `2dd36f6f839304038caba1552fdd9fb7d913801a..7615ebaf53e982a0860b697413097aa140b9ecc4`
(3 commits: 24f4fdee9 check side, aaf3c0a0c residual route, 7615ebaf5 report).
Work order read from the integration branch
(`git show integration/corpus-idiomatic-translation-20260917:…/work-orders/WO-XR-adabasic.md`;
the worktree's own work-orders copy predates the XR WOs). ACL: `src/adabasic/`,
`test/adabasic/`, the report file. No ACL amendments were needed or claimed for
this lane; the cabol-only substrate amendment (`dwfq-2d399863-1`) does not apply.

## Verdict

**REJECT** — one blocking code defect (the main adabasic test suite does not
build at HEAD; plain `dune build -j 1` fails) that the author's report claims
green, with the contradicting evidence sitting in the author's own captured
logs. Per COMMON-LAWS ("an admitted limitation is a revise round; a hidden one
is a REJECT") and the review charter (REJECT for dishonest reporting), the
hidden breakage decides the verdict. The underlying implementation itself is
largely sound and the fix is small and in-ACL — but it must come back with an
honest report, through a revise round.

## Findings

### F1 (blocking) — the main adabasic suite does not build at HEAD; the whole tree is red

The lane adds four `Basic_core.expr_node` constructors but does not carry them
in the exhaustive-match helper of the existing main test file:

- `test/adabasic/test_adabasic.ml:7073-7142` (`a3a_core_expr_shape`) —
  `Error (warning 8 [partial-match])`: "this pattern-matching is not
  exhaustive. Here is an example of a case that is not matched:
  (Reward_withdrawn_present|Reward_credential_eq _|Reward_pays_to_key _|
  Reward_withdrawn_at_least _)".

Checks run (all serialized, `DUNE_CACHE=enabled direnv exec .`):

- HEAD: `dune build -j 1 test/adabasic/test_adabasic.exe` → **exit 1**, the
  error above; `_build/default/test/adabasic/test_adabasic.exe` absent.
- HEAD: plain `dune build -j 1` (no target) → **exit 1**, same error.
- Clean base worktree at `2dd36f6f8`
  (`git worktree add /tmp/xr-base-check 2dd36f6f8…`, since removed):
  same two commands → **exit 0** both; the executable builds.

So the breakage is new in this lane and blocks the main suite — which carries
the bulk of adabasic's pinned tests, including the FC00–FC07 canonical sets —
from running at all. A merge would land a tree where `dune build -j 1` fails.

The fix is a small additive edit inside the ACL (add the four constructors to
the match at `test/adabasic/test_adabasic.ml:7073`, following the carrier
pattern the lane already applied to the src carriers).

### F2 (blocking, return-contract) — the report claims green gates its own logs contradict

`lanes/XRadabasic-REPORT.md` states:

- §3: "`direnv exec . dune build -j 1` → green (full repo …)" — false: the
  command exits 1 at HEAD (F1).
- §3: "`direnv exec . dune test -j 1 test/adabasic/` → all adabasic suites OK
  except the pre-existing rows recorded in §6" — false: the main suite
  `test_adabasic` cannot build, so it neither ran nor was OK (F1).
- §3: "New vs base attributable to this lane: NONE" — false for the same
  reason.
- §6.8: "every exhaustive match was carried … ; no existing test file needed
  modification" — false: `test/adabasic/test_adabasic.ml` needed its
  exhaustive helper extended.

The author's own evidence directory `/tmp/xr-adabasic-lane/` (referenced by
the report) contains the contradicting output:

- `/tmp/xr-adabasic-lane/adabasic-tests.log:30` and `:32` — the
  `Error (warning 8 [partial-match])` naming the four new constructors;
- `/tmp/xr-adabasic-lane/adabasic-tests2.log:72-74` — same;
- `/tmp/xr-adabasic-lane/fulltest.log:2898-2900` — same, in the full-suite run
  the report's signature comparison is built from.

`head-signatures.txt` (the author's normalized failure list) contains no
`test_adabasic` row — the suite silently vanished from the analysis rather
than being reported. COMMON-LAWS: hidden limitations found in the diff are
REJECT-grade.

### F3 (minor) — report §2 overstates the route-claim novelty

§2: the route "claims exactly `purpose = Rewarding && context <> None` — a
surface no pre-lane program can have (the purpose line was an ABAS-E2280
rejection)". The purpose *line* is new, but the combination was reachable
pre-lane through the other header spelling: `purpose_of_token`
(`src/adabasic/syntax_parser.ml:1196`) accepts `REWARDING`, and
`finish_canonical_validator` (`syntax_parser.ml:1373-1390`) merges a body
`CONTEXT <name> AS SCRIPTCONTEXT` prefix into `context`. Verified probe
(`VALIDATOR Claim REWARDING` + `CONTEXT Ctx AS SCRIPTCONTEXT` + one enrolled
REQUIRE + ACCEPT):

- base `2dd36f6f8`: exit 1, `3:1 [ABAS-LOWER] [ABAS-E2402] checked validator
  purpose has no supported AdaBasic lowering`
- HEAD: exit 1, `3:1 [ABAS-LOWER] [ABAS-XR-CORE] a REWARDING CONTEXT validator
  decodes its policy payload with WITH PAYLOAD AS <record> …`

Both worlds reject at the same span, so the additive-only law's letter
("a program that was rejected stays rejected") holds, and no corpus or test
program uses this shape (grep found none) — but the diagnostic code changed on
a pre-lane-reachable input, and the report's "no pre-lane program can have"
claim is inaccurate. On the fix round, either report the shift or decline
context-prefix-only Rewarding validators.

### F4 (minor) — `decode_reward_credential` tag check admits negative tags

`src/adabasic/basic_rewarding_residual.ml:343` checks tag ∈ {0,1} as
`PLte [raw_tag; 1]`, relying on constructor tags being non-negative. A
malformed `Constr (-1) […]` Data yields a negative tag that passes this check
(`PUnConstrData` does not clamp). The legs that *use* the tag re-check it
exactly (`PEq tag 0/1` at lines 299-300, 377, 465, 470), and the withdrawals
walk validates per-entry tags before comparing payload bytes, so the only leg
that could act on an unvalidated reward-credential tag
(`REWARD_WITHDRAWN_PRESENT`) compares payload bytes against tag-validated
entries — and ScriptInfo is ledger-produced, never attacker-authored. A
defense-in-depth nit; the code comment (lines 306-311) states the
non-negativity assumption without noting it is an assumption.

### F5 (minor) — over-large integer literals: message and check/lowering boundary

`resolve_bound` (`basic_rewarding_residual.ml:708-711`) accepts a literal only
when `Z.fits_int` and `Z.sign >= 0`; an over-large non-negative literal that
passes check is refused at lowering with "bound must be a non-negative integer
literal or an Integer payload field read" — located and fail-closed, but the
message mislabels an over-large literal as not-a-literal. I did not verify
what `check_integer_bound_operand` accepts at 2^70, so I record only the
lowering-side behavior I observed in the code, not a check-side divergence.

## What I verified as sound (context for the fix round)

- **ACL/law**: the diff touches only `src/adabasic/`, `test/adabasic/`, and
  the report path (18 files, diffstat). No ledgers, no `corpus-idiomatic/`,
  no `test/family/locked_fc01/`, no `flake.nix`. Commit messages carry no
  attribution trailers (`git log --format` full bodies checked). Branch has no
  upstream — never pushed.
- **Fixture pin check** (run myself): `shasum -a 256` of the five locked
  fixtures equals the report's pins exactly
  (`.abas` `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
  `.cabol` `e04afa5e…`, `.pascard` `3a8ae2ce…`, `.karda` `ad279f33…`,
  `.clog` `a806be07…`). All five routes exit 0 with the banked-QR outputs
  (`cabol parse` → "Contract: FAMILY-VESTING-CLAIM"; `pascard parse` →
  "params: [ctx] / body: [require-cardano; require-cardano; accept]";
  `adabasic parse` → "validator 1: Claim (purpose: SPENDING, body items: 4)";
  `karda check` → ok; `cardalog check` → manifest fingerprint
  `c6834bf0e9904d344236eb5c6aea11d1`), identical to the report's
  before/after record. The COMMON-LAWS "exit 1 expected" block is the stage-0
  baseline; the QR banked state is exit 0 at this branch point, as the report
  explains.
- **Sweep-delta** (run myself): `python3 scripts/test/family/route_sweep.py
  --langs adabasic --out /tmp/xr-review-sweep-head.jsonl` →
  `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0`, exit 0. Row-by-row
  comparison against
  `gap-closure-2026-10-03/sweep-qr-final-reverification.jsonl`:
  154/154 identical `current_exit`, 0 differing, 0 missing, 0 extra. Report
  §5 is true.
- **Corpus spot-checks**: CU-005 and CU-001 `.abas` parse exit 0 at HEAD and
  identically exit 0 at the clean base worktree — the flip vs the per-unit
  VERIFICATION.md (which records the stage-0 "parse-rejected-route-prelock",
  exit 1) was banked by the QR wave before this lane's base; this lane holds
  it. (The reviewer instruction's "exits match VERIFICATION.md" baseline is
  satisfied against the *current* recorded baseline — the QR-final sweep
  record — not the stale per-unit stage-0 text.)
- **Malformed spot-checks** (all exit 1, located): `MINTING CONTEXT Ctx` →
  `4:5 [ABAS-E2280]` naming the sanctioned pair; `REWARD_CREDENTIAL_EQ
  ("0c0c")` → `9:38 [ABAS-E2273]` (no credential literal — FAM-2);
  pre-existing unknown-record shape → `5:19 [ABAS-E2201]` unchanged.
- **Pre-existence claims in §6.1/§6.2 verified**: `adabasic-installed-api`
  rows :0/:1/:8 fail at HEAD with the `syntax_ast.mli` pin
  (pinned `955e2066…` at test_adabasic_installed_api.ml:127 vs installed
  `4ff382be…`) — and I reproduced the identical 3-row failure at the clean
  base worktree after `dune build @install` there, with `syntax_ast.mli`
  untouched by this lane: pre-existing, honestly reported.
  `a4g-fc05-residual:12` is line 1 of `base-test-failures.txt` (13
  signatures + comments) and failed in my base scoped run too.
- **Implementation reading**: the residual route is fail-closed end to end —
  S-02 purpose gate (`Gate.Rewarding` → tag 2, arity 1,
  `src/backend/purpose_gate.ml:25`) dominates; ScriptInfo exact-arity
  (`basic_rewarding_residual.ml:805-811`, `P.ScriptInfo.Rewarding.
  credential_idx = 0` per `src/common/plutus_v3.ml:88`); reward credential
  decoded once before any leg; payload = redeemer (ScriptContext field 1) as
  Constr 0 with exact declared field count, typed per declaration, no partly
  decoded payload reaches the legs; withdrawals walk bounded at 8
  (`exceeding errors rather than truncating`), pointer keys skip, malformed
  staking tag / non-integer matched amount fail closed; absent entry counts 0
  for `AT_LEAST`; payload-field bounds carry the runtime non-negative guard.
  `REWARD_CREDENTIAL_EQ`'s payload-bytes-only equality is an exact mirror of
  the banked I-A law (`basic_value_residual.ml:909` `own_credential_eq_leg`,
  same `PEqualsByteString [payload; own]` shape), so the pubkey-vs-script
  equal-payload accept pinned at `test_xr_rewarding.ml:313-317` is family
  law, not a lane invention. `WITH PAYLOAD` is per-purpose gated at check
  (`basic_check.ml:925-937`, non-REWARDING keeps the pre-lane
  `ABAS-E-NARROW` refusal — suite line 623-638); the four predicates are
  per-form typed checks (`basic_check_intrinsic.ml:961-1043`), no blanket
  mode flag. Host-eval refuses the new nodes like V-A/I-A
  (`basic_eval.ml:400-410`).
- **New-suite quality**: `test/adabasic/test_xr_rewarding.ml` is genuinely
  value-level — reference-CEK accept/reject on concrete V3 ScriptContext
  fixtures for all four predicates, tag-sensitivity both directions, 56-hex
  literal, withdrawals present/zero/absent/foreign/pointer/malformed-amount/
  malformed-staking-tag, bound laws, wrong-purpose and wrong-arity ScriptInfo,
  payload fail-closed, exact-position parse/check/route diagnostics, the
  two additive-only guards, and a format round-trip. I ran it:
  `dune exec test/adabasic/test_xr_rewarding.exe` → `Ran: 14 tests in: 0.18
  seconds. OK`.

## Required for the revise round

1. Extend `test/adabasic/test_adabasic.ml`'s exhaustive helpers with the four
   constructors (additive, in-ACL), restoring `dune build -j 1` and the main
   suite; run `dune test -j 1 test/adabasic/` and record the true output.
2. Correct the report: §3 build/test claims, §6.8's "no existing test file
   needed modification", and §2's "a surface no pre-lane program can have"
   (F3). Address or explicitly accept F3's diagnostic-code shift.
3. Re-run the full gate honestly; the sweep, fixture pins, and XR suite
   evidence from this round carry over.

reviewer: GLM-5.3 (gap-closure w3 lane review, fresh context)
