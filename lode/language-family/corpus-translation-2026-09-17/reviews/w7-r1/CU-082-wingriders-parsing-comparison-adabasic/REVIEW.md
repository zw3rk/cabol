# W7 round-1 senior review — CU-082-wingriders-parsing-comparison x adabasic

**Verdict: ACCEPT** (a6_confirmed = true; the pre-lock route rejects, so the
controller records the cell `accepted-pending-route` per the verdict law)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — fourth review-provider substitution, user direction
  of 2026-09-28 (CLAUDE.md); reviewer is not the author lane.
- Date: 2026-09-30 (review dispatched 2026-10-02 session).
- Campaign base: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.abas`
  (sha256 `ca1f2fd6c2af4d337ae002c6ae287be93e1f4038abce0d6096c56f257c55e5cc`,
  verified below).
- Corpus source of record: WingRiders/parsing-education @
  `017b4c25a9ddf97cc21518fe96fd2b0b5b694a6f`, `aiken/validators/pool.ak`
  (sha256 `a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd`,
  verified below), license Apache-2.0 (W7 user-ruling promotion 2026-09-30).

## Per-class scoring

### 1. Fidelity (blocking) — PASS

Read `pool.ak` in full (239 lines) plus the three sibling files the artifact
cites — `aiken/lib/types.ak`, `aiken/lib/constants.ak`, `aiken/lib/utils.ak`
(all read in full). Every policy leg of `validate_pool_evolve` and
`parse_requests_and_validate_metadata` is carried into the artifact's owed-policy
comment map with citations I verified line by line:

- parameterized spend shell `pool.ak:19-37`; datum decode `:27-28` → `DIM
  PoolState AS PoolDatum = Ctx.Datum` (`.abas:134`); redeemer decode `:29` and
  Evolve destructuring `:30` → `SELECT CASE REDEEMER` / `CASE Evolve`
  (`.abas:136-137`); `else(_) { fail }` `:34-36` subsumed by the fail-closed
  ladder (LIMITATIONS adabasic bullet, checked against `pool.ak:34-36`).
- Share identity `:48-55`; validity END `:57-58` (both bounds must be finite
  else fail — matches `utils.ak:135-148`); duplicate-index guard `:60` (matches
  `utils.ak:119-133` and the source's own "funds can be stolen" comment at
  `pool.ak:89`); index→input map + `tail_list` pairing `:62-71`; outer conjuncts
  `:88-93`.
- Per-request walk `:96-195`: request-datum resolution inline-or-dict-else-fail
  `:113`, `:222-238`; oil/fee accounting `:114-135` over
  `request_oil_ada + agent_fee_ada` — `constants.ak:2,5` both read
  `2_000_000`, so the artifact's "2000000 + 2000000" and LIMITATIONS'
  "4000000 vs 2000000" are both correct; the oil check semantics
  (`lovelace - oil >= 0` when A is ADA, `== 0` when not, else fail) match
  `utils.ak:36-63` exactly.
- Expected datum `:139-146` (script → `DatumHash(config…)`, pubkey →
  `NoDatum`; `is_script_address` at `utils.ak:70-75`); action gate
  `:148-163` (ExtractTreasury treasury-hash `:152`; AddStakingRewards ADA-pool
  + exactly-one reward token in request and compensation `:153-161`,
  `:201-220`, `:215-219`; wildcard `:162` is `_ -> True` — "swap/liquidity
  actions unconditionally allowed" is accurate).
- The nine conjuncts `:165-184` — I counted the source's `and` block:
  address `:167`, deadline `:169`, request-hash `:171`, four A/B equalities
  `:173-179`, output datum `:181`, action `:183` = nine. "Nine conjuncts" is
  correct. Deadline direction is stated as validity END **strictly before**
  deadline (`tx_validity_end < request_datum.deadline`, `pool.ak:169`) and the
  artifact correctly refuses to spell it against `Ctx.ValidityStart` — the
  only sanctioned time projection is the effective lower bound (ABA-14/ABA-20),
  so a `REQUIRE Ctx.ValidityStart …` would swap the bound. Writing no deadline
  REQUIRE is the fidelity-correct move and the refusal is recorded
  (`.abas:91-98`, LIMITATIONS adabasic bullet 4).
- `trace @"Pool run"` `:26` dropped and disclosed (no policy content);
  PoolConfig `types.ak:6-15` recorded, not instantiated — correct under
  ABA-16/FAM-2/ABA-24(3) with the CU-044/CU-128 posture, and LIMITATIONS
  carries the entry.
- Purpose preserved: SPENDING (source `spend` arm is the only handler;
  header `purpose: spending`, `.abas:8`).
- Posture: fail-closed (ABA-22 rung b) with the net-relation sentence the rule
  requires — "accepts nothing — strictly stronger than the source"
  (`.abas:111-116`, LIMITATIONS adabasic bullet 1). This mirrors the accepted
  CU-017 DO precedent shape-for-shape. No silent simplification found: every
  inexpressible leg has a LIMITATIONS entry with a rule id.

### 2. Surface legality (blocking) — PASS

Every code form in the artifact is sanctioned; the complete code surface is
`.abas:125-159`: `CONTRACT/TARGET PlutusV3/USES/VALIDATOR/SPENDING CONTEXT
Ctx/DIM … = Ctx.Datum/SELECT CASE REDEEMER/CASE/CASE ELSE/END SELECT/REJECT
"…"/END VALIDATOR/END CONTRACT` plus apostrophe comments.

- Fixture sanction: `test/family/locked_fc01/family_vesting_claim.abas`
  (sha256 verified `964b9604…49d9`, matching style-guide §tier 1) supplies
  CONTRACT/TARGET PlutusV3/USES/VALIDATOR/SPENDING CONTEXT/DIM/END forms;
  LD-A4 supplemental (Phase 8 ledger `actions[13]`, read this session)
  supplies `SELECT CASE REDEEMER … CASE … REJECT "…" … CASE ELSE REJECT
  "unsupported redeemer" … END SELECT`; LD-A3 (`actions[12]`) fixes TARGET
  PlutusV3 / one USES module per line / validator-name-has-no-ABI-effect.
- `CASE ELSE` here is not papering over a missing variant — PoolRedeemer has
  exactly one constructor, Evolve (`types.ak:18-20`), and the arm is
  explicitly justified as the typed redeemer decode failure (`pool.ak:29`)
  in `.abas:153-155`. LD-A4: "SELECT CASE keeps an explicit CASE ELSE when
  totality requires it."
- Mechanical scans (run this session): pre-lock keyword grep over code lines
  found zero hits for MATCH/WITH/TRANSACTION_/FOR EACH/NEXT/WHILE/DO/CONST/
  FUNCTION/PARAMETER/LET/IMPORT/ENUM/CHOICE/RANGE/TYPE/NOW/Cardano.PlutusV3
  (all keyword hits sit inside `'` comments); no tabs; single surface, no
  mixing (ABA-19).
- Route behavior is not the legality test, but for the record the route
  rejects at exactly the locked `TARGET PlutusV3` line (see class 6), the
  same rejection the locked fixture itself draws.

### 3. Idiomaticity (quality) — PASS

Shape-for-shape consistent with the accepted CU-017 precedent
(`CU-017…aiken.abas`, read in full this session; accepted-pending-route,
coverage.jsonl): identical lowercase-hyphenated 12-key header block in the
same order (purpose 8th), `USES <Datum>V1` campaign stand-in + schema note,
`DIM <X>State AS <X> = Ctx.Datum` with decode rationale comment, one
REJECT-message per inexpressible leg, net-relation sentence in-header.
Naming per ABA-17 (`FamilyWingridersPool`, `Pool`, `Ctx`, `PoolState`,
uppercase keywords); four-space indent, one statement per line, apostrophe
comments (ABA-18). Lane id `w7-cu-0082-adabasic` matches coverage.jsonl row
683 and the uniform W7 spelling (all 27 W7 adabasic lanes are
`w7-cu-NNNN-adabasic`). No deviation from accepted precedent found.

### 4. Honesty (blocking) — PASS

Every testable claim in the unit companions audited; none overstated, none
contradicted:

- Artifact/source sha256 (ask values) — reproduced exactly (checks 1-2 below).
- VERIFICATION.md adabasonic gate record — my independent run reproduced exit
  1 and the identical first diagnostic line (check 5).
- LIMITATIONS adabasic section — all 16 entries checked against the source
  files; the constants arithmetic, the "one variant Evolve" claim, the
  `:26`/`:29`/`:34-36` citations, and the "accepts nothing, strictly
  stronger" net relation are all true of the artifact's bytes (no ACCEPT path
  exists; both SELECT CASE arms REJECT).
- Lane disclosure "final file verified ASCII-clean" — reproduced (check 8).
- Lane disclosure "pinned aiken.toml declares license = "Apache-2.0"; the
  pinned tree has no root LICENSE file" — reproduced: `aiken/aiken.toml:5` is
  `license = "Apache-2.0"`; no root LICENSE; `plutus-tx/LICENSE.md` exists,
  unread, as the lane stated (check 10).
- The lane honestly recorded that it did not run the parser (lane law); the
  controller gate in coverage.jsonl row 683 records exit 1 /
  parse-rejected-route-prelock, matching my run. Reviewer token stays
  `queued` per ABA-24(1) — correct on a first-round artifact.

### 5. License/provenance (blocking) — PASS

Header `.abas:1-12` carries all twelve A1 keys with correct values: unit-id
CU-082-wingriders-parsing-comparison, corpus-row CC-0082, source-repo
WingRiders/parsing-education, source-commit 017b4c25…, source-path
aiken/validators/pool.ak, source-sha256 a3e4fc3d… (byte-verified), license
Apache-2.0, purpose spending, base-commit 2c2700dcc…, date 2026-09-30, lane
w7-cu-0082-adabasic, reviewer queued (correct for r1 — no earlier review
round on this artifact; coverage state `authored-pending-review`). SOURCE.md
carries the same block plus the W7 user-promotion license situation
("in-repo Apache-2.0 — user promotion 2026-09-30"), disclosed per the
ask's W7 instruction; the ruled license is additionally corroborated
in-repo by `aiken/aiken.toml:5`. Apache-2.0 is permissive — no copyleft
hygiene issue (A8). The corpus row's subject is pool.ak by the row's own
path of record; the repo's second validator (request.ak) is a unit-level
reconciliation item the cardalog lane already flagged, not an adabasic
disclosure defect (ABA-23 governs contract-free rows; this row's source
defines a validator).

### 6. Parse evidence (blocking) — PASS (A6 confirmed)

- VERIFICATION.md records the mechanical gate: command via
  `_build/install/default/bin/adabasic`, exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic
  `…CU-082-wingriders-parsing-comparison.abas:126:1: [ABAS-E2101] TARGET
  requires a d…`.
- I reproduced it (check 5): exit 1, diagnostic
  `…abas:126:1: [ABAS-E2101] TARGET requires a dotted target name` —
  identical line, code, and text (the recorded line is the same string
  truncated for the ledger).
- Line 126:1 is `TARGET PlutusV3` — the fixture's own line-2 spelling. The
  locked fixture draws the identical rejection from the same binary
  (`family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted
  target name`, exit 1; check 6), so the artifact's rejection is precisely
  the fixture-class pre-lock rejection, not an unsanctioned-construct
  rejection. Diagnostic provenance: `src/adabasic/syntax_parser.ml:1020`
  (pre-lock route demands a dotted target; the locked surface spells it
  undotted).
- A6: (a) every locked-surface form used is authority-sanctioned (class 2);
  (b) the parse failure is reproduced and logged (VERIFICATION.md +
  coverage.jsonl row 683 + this dossier). **a6_confirmed = true** →
  `accepted-pending-route` per the rubric §5 caveat.

## Findings

No blocking findings in any of the six classes. Two non-blocking,
informational notes for the controller:

1. **(non-blocking, controller reconciliation)** Unit-level posture
   divergence inside CU-082: adabasic (this cell), cabol, karda and cardalog
   are fail-closed/strictly-stronger, while the pascard cell is documented
   fail-open (PAS-19(c), LIMITATIONS.md:32). The cabol lane itself flagged
   "controller should reconcile the unit-level posture story"
   (LIMITATIONS.md:28). Per the W7 review instruction this is a
   reconciliation item between the unit's languages, not a per-cell defect;
   the adabasic cell discloses its own posture and net relation correctly
   (LIMITATIONS.md:52, .abas:106-116).
2. **(non-blocking, verified-correct)** The share-class formula prose at
   `.abas:31-33` is dense ("sha3_256(sha3_256(a_policy) <> sha3_256(a_name))
   concatenated with the B half, hashed again"). Read as
   sha3_256( A_half <> B_half ) with A_half = sha3_256(a_policy) <>
   sha3_256(a_name) it matches `utils.ak:155-171` exactly. The leg is
   recorded untranslatable (LIMITATIONS.md:59) and feeds no policy statement
   in the artifact, so the compression has zero policy effect. No action
   required.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `ca1f2fd6c2af4d337ae002c6ae287be93e1f4038abce0d6096c56f257c55e5cc` (matches the ask).
2. `shasum -a 256` on `…/repositories/WingRiders/parsing-education/017b4c25a9dd/aiken/validators/pool.ak` → `a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd` (matches the ask's expected sha).
3. Read in full: `pool.ak` (239 lines), `aiken/lib/types.ak` (103), `aiken/lib/constants.ak` (5), `aiken/lib/utils.ak` (171); verified every cross-file line citation, the constants arithmetic, the nine-conjunct count, the oil-check and zip semantics.
4. Read in full: rubric, `sections/adabasic.md` style guide, the artifact, SOURCE.md, VERIFICATION.md, LIMITATIONS.md, CU-017 precedent `.abas`.
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `.abas:126:1: [ABAS-E2101] TARGET requires a dotted target name` (matches VERIFICATION.md).
6. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `:2:1: [ABAS-E2101] TARGET requires a dotted target name`; fixture sha256 verified `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
7. `grep -rn "TARGET requires a dotted" src/` → `src/adabasic/syntax_parser.ml:1020` (diagnostic provenance).
8. Byte scan of the artifact: non-ASCII (0x80-0xFF) → none ("ASCII-clean" claim reproduced); tab scan → none.
9. Pre-lock/unsanctioned keyword grep over the artifact → code lines clean (hits only inside `'` comments); full code-form inventory extracted.
10. `grep -n license aiken/aiken.toml` → `5:license = "Apache-2.0"`; root LICENSE absent; `plutus-tx/LICENSE.md` present (unread).
11. Read coverage.jsonl rows 681-685 (CU-082 unit): adabasic row 683 matches the artifact sha, lane `w7-cu-0082-adabasic`, state `authored-pending-review`, gate exit 1 / `parse-rejected-route-prelock` / `gate_verdict OK`.
12. Phase 8 action ledger `phase8-action-ledger.json` searched: `actions[12]` (LD-A3 normative-spelling table) and `actions[13]` (LD-A4 SELECT CASE/REJECT supplemental) confirm the sanctions cited above.
13. Lane-id survey: all W7 adabasic coverage rows use `w7-cu-NNNN-adabasic`; 127 adabasic cells `accepted-pending-route`, 27 `authored-pending-review`.

## What I did NOT check

- The translator self-report — not in the repo, not requested, not
  reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md claims were
  audited against reality instead and credited only where reproduced.
- The corpus license registry entry for CC-0082 (controller-owned; per the
  ask the user settled the underlying license question on 2026-09-30 — I
  judged the disclosure only, and corroborated the value in-repo).
- The sibling-language cells (cabol/pascard/karda/cardalog) — out of scope
  for this per-cell review; the pascard controller_fix note and the posture
  divergence are recorded above as reconciliation items only.
- The campaign drift gate `scripts/test/family/check_locked_fc01_sources.py`
  — not required for this review; fixture identity was established directly
  by sha256 plus my own parse run.
- `README.md:70` (cited by the cabol/pascard lanes as deadline corroboration)
  — not cited by the adabasic cell; I verified the deadline reading directly
  from `pool.ak:169` and `utils.ak:135-148` instead.
- No dune build / make was run (forbidden by the ask); the existing
  `_build/install/default/bin/adabasic` binary was present and functional.
