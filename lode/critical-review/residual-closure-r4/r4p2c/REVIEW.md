verdict: REVISE

# R4-P2 lane R4P2C (cabol) — independent review

reviewer: GLM-5.3 (residual-closure r4 P2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-r4p2c-res01`, branch
`family/r4p2c-res01`, diff `483e2800d..HEAD` (3 commits: `bbdbfac60`,
`17186a935`, `0ede801f0`). Lane HEAD differs from the report's self-cite
(finding 3). Everything below was run or read by me this session unless
marked otherwise.

## Verdict summary

REVISE — fixable findings, no REJECT-grade defect. The lane's shape is
correct and verified: cabol is a zero-recorded-gap language (I counted the
ledger: 154 rows, all `accepted`, 0 `recorded-gap`, 0 honest-residual
markers; 53 recorded-gap rows corpus-wide), so per WO item 3 the
LIMITATIONS-sharpening IS the whole lane, and it shipped with zero artifact
bytes and zero state changes. Law compliance is clean (dimension A below).
The failure-set gate passes on my own forced run. The findings are one
substantively wrong sharpened bullet (finding 1), two unrecorded rows in
the SS1 derivation mesh (finding 2), and a stale self-cite (finding 3) —
all documentation-level, all fixable in one revise round without touching
artifact bytes or state.

## Findings

1. **[HIGH] CU-045's sharpened bullet sanctions the script's OWN hash as
   sidecar "external configuration" — contradicts the artifact, SUB-PARAM-1,
   CBL-41, and the report's own classification.**
   The appended clause reads "WS-POOL-HASH and the NFT/LP/Admin asset
   identities are external configuration — … and is the sanctioned spelling
   for this deployment-configuration placeholder" (diff of
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/LIMITATIONS.md`,
   bullet "PoolParams has no locked construct…"). The artifact itself says
   otherwise: `CU-045-minswap-stableswap/CU-045….cabol:105-106` — "WS-POOL-HASH
   is the pool address's own script / hash (a spending validator has no
   self-hash binding…", keyed by the at-script censuses at :79 ("keyed on
   WS-POOL-HASH (the pool address's script credential)"). This is exactly
   the CU-131/WS-OWN-HASH own-identity shape the lane correctly residual-izes
   in 16 other rows ("SUB-PARAM-1/CBL-41 forbid the parameter channel
   standing in for owning-policy identity … hash-after-apply"), and SUB-PARAM-1's
   own text bars it under BOTH readings of the report's §5.4 ambiguity
   (STYLE-GUIDE.md:2129-2165: "must never derive identity — policy ids,
   key hashes, script hashes still arrive only from the script context
   (FAM-2 unchanged); identity literals remain unsanctioned in source AND
   in sidecars"). The sibling unit CU-044 handles the same phenomenon
   correctly ("the pool's own script hash — this placeholder is the script's
   OWN identity … Named residual: own-identity (FAM-2)"). Note the report's
   own table row for CU-045 says "mixed (external served + own-identity
   residual)" (R4P2C-REPORT.md §1 table) — the delivered clause does not
   implement it: my mechanical count of the 66 clauses finds 36 external /
   10 mixed vs the report's 35/11, and the delta is exactly CU-045 (its
   clause carries external + dead-consumer text, no own-identity residual).
   A per-name collision sweep across all 66 clauses (claimed-external WS-
   names vs own-language in each artifact) found this the ONLY collision.
   Fix: rewrite CU-045's clause to the CU-044/CU-212 pattern (WS-POOL-HASH →
   own-identity residual; NFT/LP/Admin identities → served; the seven
   undeclared → dead-consumer, which the clause already has).

2. **[MEDIUM] The SS1 derivation mesh has two gated (a)-home bullets with
   no recorded outcome — the "every remaining (a) bullet was read and
   classified" claim (R4P2C-REPORT.md §1) is incomplete at the margin.**
   Under the dossier's published gate (DESIGN-REVIEW.md §1: subject
   parameter families / relocation-law cites / named exemplars /
   parameter+contextual), both of these are gated, sub-shape (a),
   placeholder-home, and neither derived (not in the 63-unit list) nor
   excluded (not among the itemized dead-20 "CU-006, CU-014, … CU-147#credName";
   the datum-17/redeemer-2 are aggregate but neither bullet names a datum
   or redeemer home):
   - `CU-214-reward-governance-votes` bullet "govActionId parameter is
     undeclared (its only consumer is the gapped lookup…); expiry/ownerPkh
     are disclosed deployment placeholders (numeric VALUE 0 / X(28) VALUE
     SPACES)…" — gated via parameter+placeholder; carries a served-class
     component (expiry/ownerPkh) plus a dead component: the exact shape
     derived for CU-031 and (per its clause) CU-045.
   - `CU-207-gimbalabs-helios-faucet` bullet "ACCESS_TOKEN_SYMBOL/
     FAUCET_TOKEN_SYMBOL are '#' empty-ByteArray deployment placeholders in
     the source; rendered as unreferenced PIC X(28) VALUE SPACES parameters
     (CBL-30 disclosed-placeholder)…" — gated via the CBL-30 relocation cite;
     dead-consumer shape, the exact class given a residual row for CU-031#2.
   Neither unit appears anywhere in the report (0 mentions, grepped). The
   report's "(a)=107 exact" reproduction is consistent with the dossier's
   own 107 — both nets appear to share this blind spot — but the WO's
   derivation-of-record requires each row's exclusion reason, and these two
   have none. Fix: derive both rows (a dead-consumer residual each, plus
   the served component for CU-214) or record their exclusions with
   reasons.
   Boundary cases I checked and accept as correctly OUT (no finding):
   CU-059#7/8/9, CU-084#4, CU-087#6, CU-123#3, CU-142#9, CU-165#6,
   CU-175#6, CU-088 net-acceptance — none carries a gate keyword under the
   published method (no "parameter" phrasing, no relocation cite); CU-021
   is datum-home (excluded per the WO); CU-165#8 ("bootUtxo parameter
   resolves in the SELECT literal") is the same in-literal class as the
   derived CU-092/CU-134 rows but is ungated (no parameter-SUBJECT family
   on "bootUtxo parameter") — the method's own disclosed boundary
   ("frequency signals, not partitions").

3. **[LOW] The report self-cites a stale lane HEAD.** R4P2C-REPORT.md:6-8
   says "lane HEAD `04caa6dd2`"; the branch HEAD is `0ede801f0`. The
   worktree reflog shows the benign cause: the report commit was first
   created as `04caa6dd2` with "(this commit)" in that line, then amended
   to insert the hash — which invalidated it. Content delta between the two
   commits is exactly those 2 lines (`git diff 04caa6dd2 0ede801f0`).
   Fix: say "3 lane commits; report commit is HEAD" without the literal
   hash, or correct the hash.

4. **[NOTED, not a lane finding] reg-c07-lexer-columns is a CONTROLLER
   finding (base-set refresh), recorded here per instruction.** My forced
   suite run flaked `reg-c07-lexer-columns:16` ("FIX3: preprocessed
   PARSE-004 points at typo token", expected column 11 got 34 —
   /tmp/r4p2c-rev-fulltest-run1.log:4942-4952); the worker's two runs
   flaked `:15` (their logs verified). Solo at the final tree: first run
   17 tests/1 failure, immediate rerun `Ran: 17 tests … OK` exit 0 — the
   class flakes run-to-run on a test binary that is byte-identical to the
   base by construction (this lane's diff contains zero non-documentation
   bytes; no test under test/ reads any touched file — verified by grep).
   So it is never this lane's, and the flake-vs-deterministic-at-base A/B
   and base-set decision belong to the controller. I could NOT read
   R4P2L-REPORT §5's three-point proof from this worktree (sibling lane,
   unmerged, absent in both trees — stated as not-run); I verified the
   substance independently instead: diff-outside-ACL empty ⇒ suite
   binaries identical to base.

## Dimension A — law compliance (PASS)

- Diff = exactly 128 files: 63 units × LIMITATIONS.md + VERIFICATION.md,
  the report, the dispositions JSON. Nothing else (`git diff --name-only`);
  no `.cabol/.pascard/.abas/.karda/.clog` bytes, no `src/`, no `test/`, no
  `coverage.jsonl`/`STATUS.md`/`migration-ledger.json`/`sections/*.md`/
  `STYLE-GUIDE.md`/`flake.nix`/`locked_fc01` (grep over the name list: 0
  hits). coverage.jsonl absent from the diff ✓ (controller-only honored).
- All 66 changed bullet lines are verbatim-original + appended
  "R4-P2 (2026-10-13)" clause (per-hunk multiset match: 66/66, 0
  mismatches); all hunks lie inside the `## cabol` sections (0 outside);
  sibling languages' sections byte-untouched.
- All 63 VERIFICATION.md diffs are pure appends under the keyed
  `## R4-P2 R4P2C provenance` heading (63/63).
- No pinned-test updates of either class (none exist — no code changed;
  nothing to split). No attribution trailers (all three commits: plain
   author, empty body). Branch has no upstream (never pushed).
- Fixture pins (ran `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`):
  all five match the report's recorded digests; the worker's
  /tmp/r4p2c-pins-before.txt == pins-after.txt (diff empty).
- Five route exits at the final tree (ran per HARNESS.md table): cabol
  parse 0, pascard parse 0, adabasic parse 0, karda check 0, cardalog
  check 0.

## Dimension B — outcome honesty (verified except findings 1-2)

- Zero-recorded-gap reality: ledger counted — cabol 154 accepted /
  0 recorded-gap; 53 recorded-gap corpus-wide; 0 honest-residual markers
  anywhere. WO clause applies: item 3 IS the lane; that outcome shape is
  correct.
- SS1 re-derivation, hand-verified against base bullets AND artifacts
  (13 in-scope rows + 5 exclusions):
  external-config ✓ CU-104 (artifact `.cabol:104` WS-POOL-NFT-CS PIC X(28)
  VALUE SPACES; banner "the pool-NFT policy id this mint policy is
  parameterised on" — another policy's id), CU-031#owner (WS-OWNER consumed
  by VALIDATE SIGNATURE), CU-057 (five placeholders WS-HASHED-PASSWORD/
  WS-OWNER-PKH/WS-EXT-OWNER-PUBKEY/WS-DEADLINE/WS-EXT-PUBKEY — all
  external, none own), CU-138 (escrowDeadline + target list), CU-092#token
  (WS-CARD-NAME); own-identity ✓ CU-131 (WS-OWN-HASH ←
  ctx.get_current_validator_hash), CU-008 (WS-OWN-HASH = the script's own
  policy id); mixed ✓ CU-044 (authen_policy_id served + pool's own script
  hash residual), CU-225 (WS-OWN-HASH residual + WS-HEAD-POLICY/
  WS-TREASURY-SCRIPT/WS-HEAD-MULTISIG-SCRIPT served), CU-212 (WS-OWN-HASH
  residual + WS-BUYER/WS-SELLER/WS-PRICE served — artifact :168-172);
  shape residual ✓ CU-092#utxo_ref and CU-134 (SELECT … UTXO-REFERENCE
  literal TO_BE_FILLED_BY_COMPILER); dead-consumer ✓ CU-031#
  wallet_script_hash (WS-WALLET-SCRIPT-HASH :106 declared, unreferenced);
  machinery ✓ CU-148 (typedValidator/wrap). Exclusions verified with real
  reasons: CU-051#beacon, CU-063, CU-006, CU-037 (dead/inexpressible-
  consumer), CU-138#datum-hash (dead). CU-134's tn bullet classified (c)
  by precedence — the report's §5.2 discloses this boundary; both units
  are sharpened via their other rows.
- Claimed flips: none (0 recorded-gap rows — nothing flippable); refreshed
  gaps: none claimed. Both N/A consistently with the ledger, so the
  sidecar-value-flow and first-error checks had no subject; per-row
  verification was by direct route runs + ledger reality as the WO
  prescribes for this shape.
- Failure-set gate (ran the ask's command):
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` →
  GATE-EXIT: 1 (17 base failures reproduce, as always). Signature
  extraction `Error: <suite>:<n>:`: 19 signatures; all 17 base present
  (`comm -23 base run` EMPTY); NEW = `driver-d2:32` +
  `reg-c07-lexer-columns:16` only — the recorded classes. Solo
  discriminations: `dune exec test/family_driver/test_driver_d2.exe` →
  `Ran: 50 tests … OK`, exit 0; `dune exec test/reg_C07_lexer_columns.exe`
  → first run 17/1 failure (the flake), immediate rerun `Ran: 17 tests …
  OK`, exit 0. 0 NEW persistent signatures. The worker's own logs
  (/tmp/r4p2c-fulltest-run{1,2}.log, /tmp/r4p2c-sigs-run1.txt) reproduce
  their claims: run1 extras 28×driver-d2 + reg-c07:15; run2 extras 32×d2 +
  22×d3 + reg-c07:15; all 17 base in both.
- Route sweep (ran): `python3 scripts/test/family/route_sweep.py --langs
  cabol` → `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0` — 0 REGRESS ✓,
  0 IMPROVE the expected shape (no ledger change).
- Orphan check (ran `ps -axo pid,etime,command | grep -E '[t]est_driver'`):
  no processes from this lane remain; one lingering `test_midnight.exe`
  PID 78723 belongs to sibling worktree cabol-r4p2p-res01 (lsof cwd), not
  this lane.

## Dimension C — dispositions contract (PASS)

- `lanes/R4P2C-dispositions.json` = `[]`. Verified against
  `apply-dispositions.py` (read in full): an empty array is contract-valid
  (loop over entries vacuous; "valid dispositions: 0"; zero flips); the
  flippable gate is `state == "recorded-gap"` OR honest-residual note —
  cabol rows satisfy neither (I counted: 0 and 0), so ANY cabol entry
  would hard-error "not a flippable row (recorded-gap state required)".
  `[]` is therefore the only valid file for this lane; the R1 precedent
  `lanes/AD-dispositions.json` = `[]` is in-tree. I did not execute the
  script (it rewrites the controller-only ledger even with zero flips);
  the checks above are from its code.
- The report says exactly this (§0, §4: empty array, gate cite
  apply-dispositions.py:113-116, AD precedent) ✓. No ledger file touched
  (diff-verified). Entry spot-checks vacuous (0 entries) — stated as such.
- R4P2A's dispositions file: NOT reachable from this worktree (sibling
  lane, unmerged; also absent in the main checkout) — could not verify its
  contents; not this lane's deliverable; noted as not-run.

## Dimension D — register proposal (PASS)

- The proposal is an amendment to CBL-41 — which EXISTS at the fork:
  `sections/cabol.md:1587` (landed via the R4P1C proposal block :1563);
  cabol register tail is CBL-41 (no new id proposed, none needed).
- The amendment replaces CBL-41's existing DON'T final tail ("…or let a
  parameter configure what the script IS rather than what it checks.",
  sections/cabol.md:1645-1646) with concretely named own-identity/
  hash-after-apply/live-consumer law — coherent with SUB-PARAM-1
  (STYLE-GUIDE.md:2129+), and the added live-consumer sentence codifies
  the CU-031/CU-045/CU-214 dead-consumer treatment. DO/DON'T exemplars
  check out against the corpus (CU-104 served ✓ verified; own-hash class
  members CU-007/011/024/…/CU-212 ✓; literal-slot CU-092/CU-134/CU-053 ✓
  — CU-053's bullet is the refused/inexpressible spelling of the same
  shape; CU-148 machinery ✓). No invented target row, no id collision.

## Controller-facing notes (outside the lane)

- The SUB-PARAM-1 §5.4 reading question the report flags (external
  parties' key hashes/policy ids via sidecar = served, vs. a broader
  "all identities" bar) is a genuine register ambiguity; the lane's
  narrow reading matches the DON'T sentence's "what the policy checks /
  what the script IS" distinction, and the bullets quote the law sentence
  rather than claiming a bare "served". The controller should still rule
  it explicitly — 35 rows hang on it (finding 1's CU-045 is NOT protected
  by this ambiguity: the script's own hash is barred under both readings).
- reg-c07-lexer-columns (finding 4 above): flake-class on a base-identical
  binary here; the base-set refresh decision is the controller's.

## Checks I ran (commands and outcomes)

- `git diff --name-only 483e2800d..HEAD` (128 files; ACL analysis above)
- `git diff -U0 483e2800d..HEAD -- <63 LIMITATIONS>` via python matcher:
  66/66 verbatim-append, 0 outside `## cabol`; 63/63 VERIFICATION pure
  appends
- ledger count via python over `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`:
  cabol 154 accepted / 0 recorded-gap / 0 markers; 53 recorded-gap total
- collision sweep (python, per-name): exactly 1 own-identity collision
  (finding 1)
- strict-gate evaluation of 11 absent-unit bullets (python, full text):
  2 gated-and-unrecorded (finding 2), rest correctly ungated/datum-home
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` — 5/5
  match report
- five routes per HARNESS.md table — exits 0,0,0,0,0
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` — 17/17 base,
  0 NEW persistent (d2:32, reg-c07:16 cleared solo: 50 OK / 17 OK exit 0)
- `python3 scripts/test/family/route_sweep.py --langs cabol` — HOLD 154,
  IMPROVE 0, REGRESS 0
- `ps` orphan sweep — none from this lane (lsof-verified the one lingering
  test binary is r4p2p's)
- `git log`/reflog/`git diff 04caa6dd2 0ede801f0` — amend cause of
  finding 3; no trailers; no upstream

Not run / not reachable: apply-dispositions.py execution (would write the
controller-only ledger; code-read instead); R4P2L-REPORT §5 (absent in
both reachable trees); R4P2A's dispositions file (same reason).
