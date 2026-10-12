verdict: ACCEPT

# Residual-closure R3 wave 2 — lane XP review (pascard certifying / voting / proposing)

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-xp-res01`, branch `family/xp-res01`,
diff `320b75b988e8349b6680b49322d3a8aaf03a2ee8..HEAD` (`1fa208eea`, 3 commits,
17 files, +2606/−0). Reviewed 2026-10-12; every check below was run in this
session at the committed HEAD unless noted. The claimed outcome is **shipped**
for all three purposes — I verified that claim is TRUE, not just plausible.

## Verdict summary

ACCEPT. All four dimensions pass on independently executed evidence. The three
governance boundaries genuinely exist with value-level semantics on the canonical
route; wrong-purpose is fail-closed in both directions per purpose; FAM-2 holds;
the failure-set gate passes with the 17 base signatures and nothing new that
survives one rerun; the report matches the diff and my measurements everywhere I
cross-checked (including its CLI probe tails and the 10640-byte artifact). Three
low/informational findings below — none blocks merge.

## Findings

1. **LOW (register wording, not a code defect) — kind spellings resolve
   case-insensitively; the PAS-25 draft's "exact spellings" title overstates
   strictness.** `gov_boundary.ml:125-131` (`kind_of_name`) lowercases both the
   table spelling and the given name. Verified live: a program with
   `require Context.CertKindIs(delegstaking);` compiles to a `RESIDUAL-SC`
   residual (exit 0, artifact written; probe `/tmp/rev-xp-lower.pascard` via
   `_build/install/default/bin/pascard compile`). This is consistent with the
   surface's existing member-matching idiom (`surface_bridge.ml:834+` matches
   the lowercased two-component member, e.g. `"certkindis"`), and the unknown-
   name refusal (E005, naming the sanctioned spellings) still fires for names
   that are not a case-variant of a table entry. The controller should consider
   wording the PAS-25 row as "sanctioned spellings (matched case-insensitively,
   as the dotted-member family)" when applying it.
2. **INFO (cosmetic) — the compose-offender diagnostic reports the LAST offender
   when several are present.** In `scan_program`'s `offending` walk
   (`src/pascard/gov_boundary.ml:284-304`), the non-gov branch recurses first
   and only reports the current span when no later offense exists, so with two
   foreign legs the diagnostic points at the second one. Fail-closed and
   located at a real offender either way; single-offender programs (the tested
   shape) are unaffected.
3. **INFO (recorded posture, verified honest) — the ScriptInfo index fields
   stay unread even when malformed.** My probes fed `Constr 3 [B <key>, TxCert]`
   (bytes where the cert index Integer belongs) and the analogous proposing
   shape to certifying/proposing residuals: both still accept — the guard never
   reads field 0. This is exactly the report's uncertainty #1 ("the certificate
   index and the proposal index stay unread … recorded") and the register
   DON'T ("do not spell an index leg — no carrier; recorded per PAS-15"), i.e.
   a disclosed recorded posture, not a hidden acceptance.

## Dimension A — law compliance (PASS)

- ACL: `git diff --name-status 320b75b..HEAD` touches only `src/pascard/*`
  (13 files), `test/pascard/{dune,test_xp_gov_boundaries.ml}`, and the report
  `.../lanes/XP-REPORT.md`. Nothing else.
- Pinned tests: ZERO modified or deleted — the diff is purely additive
  (`git diff | grep '^-' | grep -v '^---'` → empty). No capability flips were
  needed (nothing previously pinned the governance surface), so none are
  claimed; the still-refused postures (E013/E025/E005/E009) are newly pinned,
  not re-pinned.
- Controller-owned/frozen paths untouched: no diff path matches
  `corpus-idiomatic|corpus-translation|locked_fc01|base-test-failures|migration-ledger|STYLE-GUIDE`
  (grep over `git diff --name-only`, exit 1 = none). Menhir grammar untouched
  (no parser.mly in the diff — the canonical surface is hand-written
  `surface_bridge.ml`).
- Fixture pins byte-identical: `shasum -a 256 test/family/locked_fc01/
  family_vesting_claim.{cabol,pascard,abas,karda,clog}` at HEAD equals both the
  report's recorded values and the base-commit blobs (`git show 320b75b:<path> |
  shasum`) for all five.
- Five locked-fixture routes at HEAD all exit 0: `dune exec -- cabol parse …/
  family_vesting_claim.cabol` → 0, `pascard parse …pascard` → 0, `adabasic
  parse …abas` → 0, `karda check …karda` → 0, `cardalog check …clog` → 0
  (HARNESS.md route commands). Before-state: the fixture files are
  byte-identical to base and four of the five routes touch no pascard code; the
  pascard route's before-behavior is additionally covered by the 154-row HOLD
  sweep below.
- Commits: plain messages, no `Co-authored-by:`/attribution trailers
  (`git log --format="%H%n%(trailers)"` grep → none); branch has no upstream
  tracking (no push).
- Corpus ledgers untouched (R3 owns no corpus rows; report says dispositions
  N/A per the WO — consistent).

## Dimension B — outcome honesty (PASS; "shipped" is TRUE)

Ground truth first: `src/cps/transform.ml:5403-5411` fixes
`CertifyingScript = Constr 3 [Integer, TxCert]`, `VotingScript = Constr 4
[Voter]`, `ProposingScript = Constr 5 [Integer, ProposalProcedure]`;
`src/common/plutus_v3.ml:65-67` (tags 3/4/5) and `:94/:99/:105`
(`certificate_idx=1`, `voter_idx=0`, `procedure_idx=1`); `src/backend/
purpose_gate.ml:23-31` guards (3,2)/(4,1)/(5,2) tag+arity. The lane's walks
(`gov_boundary.ml:475-508`, kind tables `:94-123`) use exactly these — the
TxCert table (11 constructors), Voter table (3) and GovernanceAction table (7)
are the complete Conway sets, no invented kinds.

I ran the lane's evidence myself, then probed beyond it on my own shapes
(standalone OCaml probe compiled against the install tree — not a substitute
for the suite; the suite was run too, see Dimension D):

- Lane suite: 14/14 OK through the public canonical route (twice in the
  forced subtree run, again in the forced full suite).
- My independent probes (`/tmp/rev-xp-probe` built with `ocamlfind ocamlopt
  -package cabol.pascard,… -linkpkg`, ~40 eval cases): every guard form
  accepts its own shape and rejects everything else —
  - CERTIFYING residual vs foreign ScriptInfo: minting (Constr 0), rewarding
    (Constr 2), voting (Constr 4), proposing (Constr 5), spending (Constr 1)
    all REJECT; own-shape accepts. Malformed arities: Constr 3 with 1 or 3
    fields REJECT (the runtime gate enforces arity 2). Non-Constr certificate
    (raw bytes) fails closed.
  - VOTING residual: certifying/proposing/minting/rewarding ScriptInfo all
    REJECT; Constr 4 with 0 or 2 fields REJECT.
  - PROPOSING residual: certifying/voting/rewarding/minting all REJECT;
    Constr 5 with 1 or 3 fields REJECT; ProposalProcedure with wrong tag
    (Constr 1) REJECTs; procedure with 2 fields REJECTs under
    ProposalActionIs (missing field errors the builtin).
  - Compile-time gate: `purpose spending` + certifying guards → `PASC-P5-E013`
    at 1:1 (program span), exit 1, no artifacts (CLI probe
    `_build/install/default/bin/pascard compile /tmp/rev-xp-wrong.pascard`).
    Default-purpose (no clause) and cross-boundary declarations refuse the
    same way (lane tests, green; effective-purpose law read at
    `value_predicates.ml:1748-1757`: declaration wins, default Spending).
  - Deposit bound: 999 REJECT / 1000 accept / 1001 accept — a real integer
    comparison (`at_least` = `PLte` at `value_predicates.ml:515-520`).
  - FAM-2: identity from context only — the same CertCredIs program accepts a
    RegStaking certificate carrying the target key and rejects the same
    certificate with a different key (the subject is read from ScriptInfo at
    run time; only the EXPECTED key is a literal/const — code read
    `gov_boundary.ml:596-616` embeds only `B_lit`/`I_lit`); the unread cert
    index cannot move the verdict (index 9 still accepts — lane pin, and my
    idx-bytes/idx-negative probes).
  - Credential payload law: pubkey credential, script credential (same
    payload), and raw pool pubkey all match; other payloads, integer heads,
    wrong arities reject (exact-shape `PEqualsData`, total on Data —
    `gov_boundary.ml:526-575`).
- Wave-1 template followed, no minting regression: the MP lane's DO example
  compiles at HEAD via the CLI (`stamp=[RESIDUAL-SC] ok`, exit 0, artifact
  written); `test_r3_mint_views` (4 `MintsExactlyOne` references) and
  `test_gen5_nested_mint` ran green in the forced subtree run; sweep below
  holds all 154 rows. The XP scan provably claims only programs carrying the
  six new forms (`scan_program` → `No_gov_guards` otherwise;
  `canonical_v2.ml` routes gov-first, everything else falls through to the
  unchanged chain).
- Failure-set gate (required): `DUNE_CACHE=enabled direnv exec . dune test -j 1
  --force` → **400 runner executions, 389 OK, 12 failed suite tails, 24
  distinct failing signatures** = the 17 base signatures (all reproduce; none
  missing) + 7 driver signatures (`driver-d2:{16,18,25,33,47,49}`,
  `driver-d3:22`). All 9 failure hits are `route exceeded 1.000/2.000
  seconds` — zero assertion failures. Discrimination per the one-rerun law:
  solo rerun `dune build -j 1 '@test/family_driver/runtest' --force` at HEAD
  (host load ~65) → **exit 0, 0 route-timeouts, 3/3 suites green**; A/B at the
  base commit (git-archive of 320b75b9 built in /tmp with the shared
  DUNE_CACHE, same load) → **exit 0, 0 route-timeouts**. The class did not
  survive one rerun at either tree → contention flake, matching the report's
  contention record and the MP-lane precedent. `reg-c07` did not fail at all
  in my forced run (0 appearances). 0 NEW signatures that survive a rerun.

## Dimension C — implementation correctness (PASS)

- Full code diff read. Fail-closed everywhere: unknown kind → located E005 at
  the identifier with the sanctioned spellings (`surface_resolve.ml:1950+`;
  verified at `:5:30` via CLI) and the `-1` tag sentinel never compiles (the
  diagnostic list is non-empty → `error_outcome`, no artifacts); malformed
  ScriptInfo/subject shapes error the builtin or reject (never a silent
  accept); non-literal bounds/keys are refused defensively in the leg builder
  (`gov_boundary.ml:596-616`, `:706-712`); operand law refuses datum/redeemer/
  own-hash/reward/output-datum operands located (`:367-447`).
- Diagnostics located: E013 at the program span (1:1, verified); E025 at the
  off-family guard (lane pins line 6), the require, the case dispatch; E005 at
  the kind identifier; E009 at the deposit bound. Positions verified through
  the green suite plus my CLI probes.
- Match totality: both statement walks cover the full `v2_statement` set
  (`V2_accept | V2_require | V2_case`, `pascore.ml:512-521`) — no
  `Match_failure` hole; the teaching/output-datum/pretty printers were all
  extended additively (`v2_teaching_core.ml:278+`, `output_datum.ml:125+/
  195+`, `value_predicates.ml:1637+`, `datum_bound_core.ml:45+`).
- Incident story verified against the commits: `0e0d61138` contains the
  defective cred walk (no `subject_head_key` — `git show 0e0d61138:…/
  gov_boundary.ml | grep -c subject_head_key` → 0) and `d706630c3` introduces
  `subject_head_key` wrapping the cred legs — exactly the report's disclosed
  defect/fix sequence; the fix landed before any recorded gate numbers.
- Additivity: the scan runs before the rewarding/value scans and routes only
  guard-carrying programs; GEN-7 (`test_gen7_purposes`, which pins the empty
  `purpose certifying/voting/proposing` accepts at the value level with the
  same tag/arity gates) ran green in both my subtree and full-suite runs; the
  XP suite re-pins the empty certifying accept and the CU-166 clauseless
  SignedBy shell parses on the public route.

## Dimension D — test quality + report honesty (PASS)

- The new suite is value-level and real: compiles through
  `Canonical_v2.compile_source`, evaluates concrete V3 ScriptContexts via
  `Eval_reference`, covers accept+reject+malformed per form, wrong purpose at
  compile AND runtime, located diagnostics with line pins, and additivity.
  Ran it myself: 14/14 OK (subtree forced run ×2 executions, and again inside
  the forced full suite).
- Report vs reality — every number I re-derived matched: subtree "65 runners,
  62 OK", exactly the 3 recorded pascard base signatures; full suite "400
  runner executions" (mine: 400) with the driver class as the only non-base
  failures (lane: 29 signatures under load 27–91; mine: 7 under load 61–88;
  both shaped by load, both discriminated by rerun); sweep "154 rows, HOLD
  154, IMPROVE 0, REGRESS 0, exit 0" (mine: identical, exit 0); fixture pins
  identical; the CLI probe tails match verbatim (`:5:30` E005, `:1:1` E013,
  parse exits 0) including the 10640-byte cert residual (my compile of the
  same program: 10640 bytes).
- Admitted limitations are true and scoped: the index-unread posture (finding
  3), the three-encoding payload law (PAS-24 law extended — pinned by tests),
  the shell 1–2 vs shell 4 route split for governance members (same posture
  PAS-11 records for mint views), 0 IMPROVE as the expected denominator (no
  corpus rows owned). No hidden limitation found — I probed specifically for
  silent acceptances (malformed arities, foreign purposes, non-literal
  operands, case-nested guards, mixed families) and every one refuses.
- REGISTER PROPOSAL: present, drafted as **PAS-25** with DO example, DON'T
  counter-example, and the failure codes. Numbering verified against the
  controller HEAD (`/Users/angerman/Projects/zw3rk/cabol` @ `d7605a38f`):
  `sections/pascard.md` tail is PAS-24 (the later PAS-11 entries are
  amendments, not new numbers), no PAS-25 exists anywhere in the controller
  register → collision-free, matches the ask's stated tails (KRD-27 / CBL-39 /
  CLG-26 / ABA-31 / PAS-24). The lane did not edit the register file (correct).

## Checks run (commands, this session)

- `git diff --name-status/--stat/--name-only 320b75b..HEAD`; `git log
  --format=…%(trailers)`; `git branch -vv` — ACL/additivity/trailers/no-push.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{…}` at HEAD;
  `git show 320b75b:<blob> | shasum -a 256` for each — pins identical.
- Five locked-fixture routes (`dune exec -- cabol|pascard|adabasic parse …`,
  `karda|cardalog check …`) — exits 0,0,0,0,0.
- `DUNE_CACHE=enabled direnv exec . dune build -j 1 '@test/pascard/runtest'
  --force` → 65 runners, 62 OK; failures exactly `flagship-envelope:5`,
  `threshold-v2:15`, `pascard-pc03-installed-api:0` (base); XP suite
  `Ran: 14 … OK` (×2 executions).
- Standalone reviewer probes (≈40 evaluation cases, wrong-purpose per purpose,
  malformed arities, FAM-2, deposit boundary, payload encodings): compiled
  with `ocamlfind ocamlopt -package cabol.pascard,cabol.backend,cabol.kernel,
  cabol.uplc -linkpkg` against `_build/install/default/lib` — all expected
  accepts/rejects ( tails quoted in Dimension B).
- CLI probes via `_build/install/default/bin/pascard`: parse/compile of
  cert/vote/propose programs (exit 0, `stamp=[RESIDUAL-SC] ok`, 10640-byte
  artifact), wrong-purpose compile (E013 at 1:1, exit 1, no artifact),
  unknown kind (E005 at 5:30, exit 1), MP minting DO example (exit 0),
  lowercase kind probe (exit 0 — finding 1).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` → 400 runners,
  389 OK, 24 signatures = 17 base + 7 driver route-timeouts (all timing).
- One-rerun discrimination: `dune build -j 1 '@test/family_driver/runtest'
  --force` at HEAD (load ~65) → exit 0, 0 timeouts; base A/B (320b75b9 via
  git-archive in /tmp, shared cache, load ~65) → exit 0, 0 timeouts.
- `python3 scripts/test/family/route_sweep.py --langs pascard` → 154 rows,
  HOLD 154 / IMPROVE 0 / REGRESS 0, exit 0.
- Register: `grep -n "^### PAS-" …/sections/pascard.md` at worktree base and
  controller HEAD (`d7605a38f`); `grep -c "PAS-25"` at controller HEAD → 0.

## Notes for the controller (non-blocking)

- When applying PAS-25, consider finding 1's wording (case-insensitive kind
  resolution) — or tighten `kind_of_name` to exact-case in a later lane if the
  register is meant to be literal about "exact spellings".
- The `pascard-pc03-installed-api:0` CMI-digest pin now reports the digests of
  a `Pascore` extended with six new predicates — the signature is unchanged
  (still `:0`, still the same base record entry); a future digest re-pin is
  controller cleanup, unchanged posture from the MP lane.
