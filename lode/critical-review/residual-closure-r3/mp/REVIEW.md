verdict: REVISE

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)
lane: MP (pascard minting, era-clause mint views per PAS-11 amendment)
worktree: /Users/angerman/Projects/zw3rk/cabol-mp-res01, branch family/mp-res01
range reviewed: b23ed93149f14182d88a97927e39a15eeb683f2f..HEAD (5 commits, 148c814c6 → 4be45c4c4)
date: 2026-10-08

# Verdict summary

The minting boundary genuinely exists with value-level semantics and every
gate I re-ran reproduces the report's numbers exactly (fixture pins, five
locked routes, FC04 control, Menhir census, new 12-test suite, forced
pascard subtree, full-suite failure set, sweep, FAM-2 artifact absence).
One finding forces REVISE: the report's flip disclosure misdescribes the
declared-SPENDING direction as continuity ("keep refusing — same
direction"), but at base that spelling COMPILED to a byte-identical
Minting-guarded artifact — the lane closed a wrong-purpose acceptance
hole and did not disclose it as a flip. The code behavior is correct and
WO-sanctioned and must NOT change; the report (and one test comment) must
state the base truth before merge. Everything else is ACCEPT-grade.

# Findings

1. **MEDIUM — undisclosed flip direction (report honesty; fix is
   documentation, not code).** `MP-REPORT.md:113-114` claims "Declared
   non-minting purposes keep refusing — now by the minting law with the
   minting message (same direction, sharper text; pinned)", and the test
   comment at `test/pascard/test_r3_mint_views.ml:386-392` says the
   declared-foreign-purpose case "keeps its refusal". Measured at base
   `b23ed9314` (temp worktree, live `pascard compile`):
   `plutus v3 / purpose spending / params Context / require-mints-one`
   → **exit 0, 11159-byte artifact, byte-identical to the undeclared
   spelling's artifact and to HEAD's `purpose minting` +
   `Context.Tx.MintsExactlyOne()` artifact** (`cmp` clean both ways). The
   base gate (`product_compile.ml` at base: `effective_purpose ?purpose
   prog <> Some Spending → refuse`) passed declared-Spending straight
   through, so a Spending-declared source shipped a Minting-guarded
   validator — a wrong-purpose acceptance hole. At HEAD it refuses
   (`test_declared_spending_legacy_mints_refused`), which is exactly the
   WO law ("a spending-purpose program using a mint view refuses",
   `WO-R3-MP.md:23-24`) and sweep shows no dependent rows (154 HOLD /
   0 REGRESS). But it is a second capability flip on a shape that does
   NOT use the new forms (the additive-only law's letter:
   COMMON-LAWS.md:60-66), and the report's continuity claim is false for
   the Spending case. Required fix: correct the "Evidenced flip" section
   (and the test comment) to name the base behavior (compile → refusal,
   hole closed); no code change.

2. **LOW — uncertainty #4 states weaker mechanics than the code has
   (conservative direction, harmless).** `MP-REPORT.md:256-263` claims a
   mint view spelled before its purpose line "would dodge the eager gate
   at parse and be caught at the plan gate instead (PC-LOWER,
   unlocated)". Measured: such a file refuses **located** —
   `/tmp/mp-review/hybrid-order.pascard` → `:5:11: error: [PASC-E2330]
   Context.Tx.MintsExactlyOne() states a minting policy leg with no
   declared purpose; …`, exit 1. Grammar: headers fold before any body
   item (`src/pascard/parser.mly:2366-2390` — `program_prep` reduces on
   the header list before `body_items`), and the eager restore after the
   fold (`parser.mly:1221-1227`) means the gate always carries the folded
   purpose. The report understates the guarantee; correct the caveat.

3. **INFO — ask-path discrepancy.** The review ask cites register rows at
   `sections/pascard.md.md`; that file does not exist. The register is
   `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
   (PAS-11 at :275; R1's route-split amendment at :1173; tail row PAS-24
   at :1117). REGISTER PROPOSAL correctly amends the EXISTING PAS-11 row
   and drafts no new PAS number — matches the expected shape for MP.

4. **INFO — the anticipated "MP digest re-pin" did not occur (nothing to
   re-pin).** `git diff --name-status b23ed9314..HEAD -- test/` shows only
   `M test/pascard/dune` (a purely additive 12-line stanza) and
   `A test/pascard/test_r3_mint_views.ml`. No existing test was modified
   or weakened. The `pascard-pc03-installed-api` CMI digest is computed
   at runtime; its failing signature is unchanged and is in the base set
   (report's note at `MP-REPORT.md:174-177` is accurate).

5. **INFO — wrong-purpose runtime probe scope.** Certifying/Voting
   ScriptInfo shapes are not constructible through the sanctioned fixture
   rails (`src/kernel/sc_fixture.mli:31-34`: "intentionally supports
   Spending and Minting only"). Wrong-purpose runtime rejection was
   verified with a Spending ScriptInfo instead (lane test + my probe).

# Dimension review

## A. Law compliance — PASS (with findings 3-4 noted)

- Diff touches ONLY `src/pascard/` (7 files), `test/pascard/`
  (`dune` additive stanza + new suite), and the report
  `MP-REPORT.md` — exactly the WO ACL (`WO-R3-MP.md:41-44`).
  `git diff --name-only b23ed9314..HEAD -- test/family/ examples/
  …/corpus-translation-2026-09-17/ …/corpus-idiomatic/` → 0 paths.
- Fixture pins byte-identical (see check 2) and the pins match
  `MP-REPORT.md:216-220` exactly.
- Corpus ledgers untouched (R3 owns no rows); no
  `Co-authored-by`/attribution trailer in any of the 5 commits
  (`git log --format='%B'` grepped); no remote configured, nothing
  pushed; branch is local `family/mp-res01`.
- No pinned test changed (finding 4) — no capability-flip re-pin
  obligations arose; the ONE disclosed flip (declared-minting legacy
  spelling) is disclosed at `MP-REPORT.md:93-114` and pinned by
  `test_declared_minting_legacy_spelling_compiles`. Its base refusal
  re-verified live at base: exit 1 with `[PC-LOWER] PasCard lower:
  canonical residual Cardano predicates require effective purpose Some
  Spending`; the undeclared spelling compiled exit 0 at base and HEAD.
  Finding 1 is the missing second flip disclosure.

## B. Outcome honesty ("shipped") — the boundary EXISTS with value-level
## semantics; one disclosure defect (finding 1)

- New suite re-run by me:
  `OUNIT_RUNNER=sequential ./_build/default/test/pascard/test_r3_mint_views.exe`
  → `Ran: 12 tests in: 0.01 seconds. OK`, exit 0.
- My own wrong-purpose shapes (not the lane's):
  - `purpose spending` + `AuthoritySpent(…)` → exit 1,
    `:6:11: error: [PASC-E2330] … declared purpose is Spending` (located).
  - `purpose rewarding` + `MintsExactlyOne()` → exit 1, E2330 "Rewarding".
  - no purpose + `AuthoritySpent` → exit 1, E2330 missing-purpose at 5:11.
  - record surface (`params Context: ScriptContext`) + `AuthoritySpent`
    → exit 1, E2330 naming shell 4.
  - `Context.Validity.MintsExactlyOne()` → exit 1, E2308 unknown path.
  - `Context.Tx.MintsExactlyOne(1)` (INT arg) → exit 1, pre-existing
    generic PC-PARSE canonical-path refusal (fail-closed, unchanged class).
- Malformed TxId decode: 61-char → E010 at the literal; 64-char non-hex
  (`…g`) → E010; exactly-64 uppercase hex → parses exit 0 (consistent
  with `Cabol_common.Hex.decode`'s either-case contract, `src/common/hex.ml:11-15`).
- Malformed ScriptInfo at runtime (standalone driver linked against the
  built tree): own-policy qty-0 mint → `Failure("error term")`; empty
  mint Value → `Failure("error term")`; control singleton →
  `Success(unit)`.
- FAM-2 (identity from context only): compiled the shell-4 program via
  `pascard compile` → 11159-byte artifact (matches report) with **0**
  occurrences of the fixture policy hex (`grep -o | wc -l` = 0). The
  alternate-ScriptInfo-policy acceptance is pinned by the lane's test.
- MP-specific lane checks:
  - Menhir census: `menhir --dump --strict` on base vs HEAD `.mly` →
    both print verbatim `Error: 16 states have shift/reduce conflicts.`
    / `Warning: 26 shift/reduce conflicts were arbitrarily resolved.`
    Conflict sets identical modulo state renumbering (`sed 's/state
    [0-9]+/state N/g'` → empty diff); normalized automaton diff is purely
    ADDITIVE (75 lines, all `>` — items/states of the two new
    productions only).
  - FC04 Canonical_v2 control:
    `dune exec pascard parse examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard`
    → exit 0 (`name: FamilyOneShotMint / params: [Context] / body:
    [require; require; accept]`). Routing confirmed:
    `select_current_route` (`product_compile.ml:693-700`) sends
    `plutus vN`-bearing sources to the Menhir owner; FC04 (no `plutus`
    line) stays Canonical_v2 — the new productions cannot intercept
    v2-route spellings.
  - Eager-purpose fix (`2a629a8b9`): the restore sits AFTER the header
    fold in `apply_headers` (`parser.mly:1221-1227`), which
    `program_prep` invokes before body items parse (`parser.mly:2366-2374`)
    — the pre-scan reset (which wiped the purpose between header actions
    and body scan) is gone. The fixed tree is HEAD and every gate above
    ran on it. Cross-program reset is proven live by the suite itself:
    `test_missing_purpose_located` runs after minting-purpose programs
    in one process and still refuses with the no-purpose message.

## C. Implementation correctness — PASS

- Fail-closed defaults everywhere in the new helpers: unknown dotted
  path → E2308 (`parser.mly:1808-1820`, `1852-1862` region); wrong/
  missing purpose → E2330 (`parser.mly:1783-1800`); record surface →
  E2330 (`parser.mly:1764-1777`); non-64-hex TxId → PASC-P5-E010 at the
  literal span (`parser.mly:1872-1888` region). Decode is
  length-checked AND byte-checked (`String.length txid = 64 &&
  Bytes.length bytes = 32`) — never padded, never fabricated.
- `Cardano_authority_txid` carries the decoded payload plus the literal
  span; `lower.ml:921-930` fills the SAME `authority` plan slot as the
  legacy atom (single `add_once_option` — duplicates still refuse);
  `pretty.ml` display twin never re-emits a fabricated source spelling
  and the Wirth re-format refuses with a named error (honest).
- `minting_plan_purpose_ok` (`product_compile.ml:285-311`) applies ONLY
  to `Lower.Minting` plans; every other plan family keeps the unchanged
  generic gate (both call sites, `product_compile.ml:383-429` and
  `:471-510`). The `(None, Some Minting) -> Ok` arm is reachable only
  via a `?purpose` API override — no such caller exists
  (`grep -rn "~purpose:"`: recovery_vault passes `Some Spending`;
  canonical_v2 threads its own specialized compilers), and the emitted
  guard is Guard_minting regardless, so runtime stays fail-closed.
- Additive grammar: the two new productions match only token sequences
  that failed at base (base grammar contains no
  `mintsexactlyone`/`authorityspent` occurrence — `git show base:… |
  grep -c` = 0); census + automaton diff (above) confirm no existing
  parse shape moved.

## D. Test quality + report honesty — PASS on tests; report has findings 1-2

- 12 value-level OUnit cases through the public route
  (`Pascard.compile_source`) evaluated on concrete V3 fixtures:
  accept matrix (singleton/foreign-extra/alternate-ScriptInfo-policy),
  reject matrix (qty 2, two token names, absent own policy, wrong
  authority index, missing authority input, spending ctx), located
  diagnostic pins for every new refusal code, lattice stability
  (SignedBy-under-minting keeps the unchanged PC-LOWER Spending-gate
  message; undeclared legacy posture unchanged; the disclosed flip
  pinned both ways). Real and green (re-run by me).
- Report claims match the diff everywhere I checked EXCEPT findings 1-2.
  Admitted limitations are true and scoped (`MintsAssetAtLeast` stays
  Canonical_v2-only per PAS-23 with the fragment owner named;
  Minting-plan composition law unchanged).
- Failure-set gate (REQUIRED): `DUNE_CACHE=enabled direnv exec . dune
  test -j 1` → exit 1 with EXACTLY the 17 base signatures
  (`^Error: ([^:]+:\d+):` extraction per `lane-merge.sh:130-141`),
  0 NEW, none missing, no flakes to discriminate. Forced pascard
  subtree (`dune build -j 1 '@test/pascard/runtest' --force`) → 64
  runners / 61 OK / 3 FAILED, signatures exactly
  `flagship-envelope:5`, `threshold-v2:15`,
  `pascard-pc03-installed-api:0` — the report's numbers verbatim.
- Sweep: `python3 scripts/test/family/route_sweep.py --langs pascard`
  → `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`, exit 0.
- REGISTER PROPOSAL: amends the existing PAS-11 row (no new number —
  correct for MP against tail PAS-24); DO/DON'T text names both routes,
  the purpose gate, the decode law, and the never-pad law; consistent
  with the measured behavior.
- Report uncertainty #6 re-verified: `dune test test_r3_mint_views` →
  `Error: "test_r3_mint_views" does not match any known test.`

# Checks I ran (commands + output tails)

1. Serialized build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   → the five hashes at `MP-REPORT.md:216-220` byte-for-byte.
3. Five locked-fixture routes (correct arg form): cabol parse 0,
   pascard parse 0, adabasic parse 0, karda check 0, cardalog check 0.
4. FC04 control parse → exit 0 (output above).
5. `OUNIT_RUNNER=sequential ./_build/default/test/pascard/test_r3_mint_views.exe`
   → `Ran: 12 tests in: 0.01 seconds. OK`.
6. Six + three independent CLI probes (wrong-purpose / surface / unknown
   path / decode law / hybrid order / uppercase-64) — diagnostics and
   exits quoted above, all fail-closed and located.
7. Standalone runtime driver (linked against `_build` archives):
   `qty0_own_policy=Failure("error term")`,
   `empty_mint_value=Failure("error term")`,
   `control_singleton=Success(unit)`.
8. `pascard compile` of the shell-4 program → `stamp=[RESIDUAL-SC] ok`,
   11159-byte artifact, 0 policy-hex occurrences.
9. Menhir census at base vs HEAD (`menhir --dump --strict`): identical
   `16 states / 26 shift-reduce conflicts`; conflict set identical
   modulo state renumbering; automaton diff purely additive.
10. Full failure-set gate: `DUNE_CACHE=enabled direnv exec . dune test -j 1`
    → 17 signatures, all in base, 0 NEW (extraction per lane-merge.sh).
11. Forced pascard subtree → 64 runners / 61 OK / 3 base signatures.
12. `python3 scripts/test/family/route_sweep.py --langs pascard` →
    154 HOLD / 0 IMPROVE / 0 REGRESS.
13. Base-behavior measurement (temp worktree at b23ed9314, removed
    after): declared-minting legacy → exit 1 (generic Spending message);
    undeclared legacy → exit 0; **declared-SPENDING legacy → exit 0,
    artifact byte-identical to the undeclared and to HEAD's minting
    artifact** (finding 1).

Not run / not re-measured: the report's "394 runners / 385 OK" forced
FULL-suite runner counts (my full-suite run used the ask's non-forced
command, under which successful runners promote silently; the signature
comparison — the gate that matters — is exact). No lake/lean commands
(none expected). The R1-era CU-201 base exit was taken from the
report/P1 record, not re-measured at base; HEAD behavior for CU-201's
class is covered by my own decode-law probes.

# Required revision (round 1)

Fix finding 1 (and optionally finding 2) in `MP-REPORT.md` and the
`test_declared_spending_legacy_mints_refused` comment: state that at
base the declared-SPENDING legacy spelling COMPILED to the
Minting-guarded artifact (wrong-purpose acceptance) and that this lane
closes it (compile → refusal, pinned). No code change is requested; the
shipped behavior is the WO-mandated fail-closed direction and every
gate is green on it.
