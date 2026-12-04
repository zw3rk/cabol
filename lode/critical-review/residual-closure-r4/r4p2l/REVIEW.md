verdict: ACCEPT

# R4-P2 lane R4P2L (cardalog parameterization re-expression) — independent review

reviewer: GLM-5.3 (residual-closure r4 P2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-r4p2l-res01`, branch
`family/r4p2l-res01`, diff `483e2800d..HEAD` (3 commits: 630b5d82c, e766e5053,
93815c003). Reviewed 2026-10-13 against COMMON-LAWS.md, WO-R4P2L.md, the
DESIGN-REVIEW SS1/SS4 mandate, the lane report, the dispositions JSON, and the
coverage ledger. Every check below was executed in this session unless marked
otherwise.

## The claimed outcome, and whether it is true

The report's claim: cardalog has 14 recorded-gap rows, none parameterization-
blocked; the SS1 direct-beneficiary class intersects the ledger at exactly one
row (CU-039, re-expressed with `:- param(vault_wait_time/1).` + sidecar,
staying recorded-gap on the `+` arithmetic blocker); the other 17 direct
beneficiaries are accepted rows sharpened in LIMITATIONS only; **0 flips**. I
verified every leg of this independently — it is TRUE.

## Findings

1. **[CONTROLLER — not the lane's, not dropped] reg-c07-lexer-columns is a
   deterministic-at-base failing suite introduced by the R4P1C merge; the
   failing case index is environment-sensitive.** My forced full suite at lane
   HEAD fails `reg-c07-lexer-columns:16:FIX3: preprocessed PARSE-004 points at
   typo token` (`test/reg_C07_lexer_columns.ml:637-639`, the
   `assert_preprocessed_located` helper over a `temp_file` source — i.e.
   TMPDIR-dependent by construction, line 631). The lane's report §5 recorded
   case :15 (`PARSE-038 points at OCCURS`, line 662 in its citation) in ITS
   environment and disclosed the TMPDIR sensitivity. My own two-point proof:
   the identical signature `reg-c07-lexer-columns:16 ... PARSE-004` (Ran: 17
   tests, Failures: 1) reproduces at the dispatch base 483e2800d in a
   throwaway worktree (`./_build/default/test/reg_C07_lexer_columns.exe`,
   exit 1, `/tmp/r4p2l-rev-base-regc07-direct.log`) — the failure is
   base-present and byte-identical in my environment, matching the lane's
   diff-outside-ACL argument (all changed files live under `examples/` and
   `lode/`; the test is self-contained — zero references to examples/corpus/
   lode). Ruling per the review mandate: CONTROLLER finding for the base-set
   refresh (or a per-case ruling on the TMPDIR-sensitive pin); never the
   lane's. The lane's §5 three-point provenance (4f5d34d03 OK → ed6874f3f
   FAILED → base+HEAD FAILED) was not re-executed by me beyond the base+HEAD
   two points; the base-point reproduction is the load-bearing one and it
   holds.
2. **[LOW] CU-148's sharpened bullet says the instantiation "is now declarable
   as `:- param(key/1).`"** (LIMITATIONS.md cardalog section, commit
   e766e5053) — `key` is the SOURCE parameter's name; the artifact's declared
   relation is `pub_key/1` (artifact line 70) with the 56-zero `pkh(...)`
   placeholder fact at line 75. A reader could take `key/1` as the artifact's
   relation name. Wording imprecision in a byte-frozen-artifact note only; the
   bullet's substance (the value is a key hash; SUB-PARAM-1 forbids it in
   sidecars; the placeholder fact remains the honest spelling) is correct.
3. **[LOW] SS1 gate-count variance**: the report's gate yields 89 candidate
   bullets / 83 units; my independently written parameter-subject regex (same
   subject families, noise exclusions) yields 87/80. The lane disclosed its
   net as wider than the dossier's 62; the classification conclusions
   (18 direct beneficiaries; the recorded-gap intersection = CU-039) are
   invariant to this variance — I verified the intersection and all 18 homes
   directly against artifacts and the ledger, not via the count.
4. **[DISCLOSED, verified true] CU-039's ledger row goes stale after the
   rewrite** — `artifact_sha256`/`diagnostic` are not updated by
   apply-dispositions.py (script lines 142-151 touch state/note/revision/date
   only; read this session). The report admits this (§2.3, finding 5);
   controller bookkeeping at flip time. Not a lane defect.
5. **[DISCLOSED, verified true] CLG-28 fee_pkh naming tension** — the applied
   register's DO declares `:- param(fee_pkh/1).`
   (sections/cardalog.md:1432-1434) while its DON'T forbids passing a key hash
   as a parameter value (sections/cardalog.md:1453-1455), so a pkh-named
   declaration can only ever sit in audit form. Real tension, correctly
   escalated to the controller (report finding 3); the lane applied the law as
   written (identity values stay out of sidecars; identity-valued params stay
   clauseless — verified in CU-039's artifact: `vault_owner/1` clauseless at
   line 119, only `vault_wait_time/1` is a param at line 126).

No REJECT-grade condition was found: no byte change to any accepted row's
artifact, no identity-valued sidecar, no weakened assertion (the diff contains
zero test/code changes), no ledger/register/fixture edits, no attribution
trailers, no push (the worktree has no remote).

## Checks executed (with output tails)

### A. ACL and byte-freeze

- `git diff --name-only 483e2800d..HEAD` filtered against the WO ACL
  (18 units' LIMITATIONS/VERIFICATION/.clog/.json + the two lane files):
  **nothing outside the ACL** (grep exit 1). No `src/`, `test/`, `scripts/`,
  `flake.nix`, `migration-ledger.json`, `sections/*`, `STYLE-GUIDE.md`,
  and **no `coverage.jsonl`** anywhere in the diff (controller-only file
  absent, as required).
- Corpus-wide `.clog` byte comparison base..HEAD: exactly ONE file changed —
  CU-039's (the single derived recorded-gap row). `git show e766e5053
  --name-only | grep -c 'clog$'` → **0** (the 17-row sharpening commit
  carries zero artifact bytes; report §3's byte-freeze proof replicated).
- All 21 LIMITATIONS hunks across the 18 units sit inside `## cardalog`
  sections (difflib section attribution, 0 outside).
- `630b5d82c` touches only CU-039's 4 files (artifact, sidecar, LIMITATIONS,
  VERIFICATION).
- Commit trailers: `git log --format='%(trailers:key=Co-authored-by)'` →
  empty for all 3 commits; no remote configured (`git remote -v` empty).
- Fixture pins: `shasum -a 256 test/family/locked_fc01/
  family_vesting_claim.{cabol,pascard,abas,karda,clog}` at HEAD equal the
  base-commit blobs (`git show base:… | shasum`) AND equal the report §4's
  recorded pins (e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…, a806be07…).
- Five locked-fixture routes at HEAD: `cabol parse` / `pascard parse` /
  `adabasic parse` / `karda check` / `cardalog check` → **exit 0, 0, 0, 0, 0**
  (e.g. tail: `Successfully parsed: …family_vesting_claim.cabol`).
- Pinned-test dimension: the diff touches no test files at all, so no pinned
  updates exist to classify — nothing weakened, nothing deleted.

### B1. SS1 re-derivation (independent)

- My own parameter-subject gate over the `## cardalog` sections of all 154
  LIMITATIONS.md: **87 candidate bullets / 80 units** (report: 89/83;
  finding 3 above).
- The 14 cardalog recorded-gap rows (coverage.jsonl: CU-039, CU-204, CU-018,
  CU-023, CU-169-176, CU-181-183): my scan finds gated parameterization
  bullets in only three — CU-039 (the direct beneficiary), CU-023 ("no
  expressible call site; no CLG-19.3 relocation applied" → contract-param-only
  exclusion, correctly out of class), CU-181 ("only clause-read fences relocate
  to datum fields" → datum-relocated exclusion, correctly out of class). The
  other 11 have zero gated bullets. **Intersection = CU-039 alone — the
  report's central derivation claim is exact.**
- All 18 claimed direct-beneficiary homes verified IN THE ARTIFACTS: every
  claimed relation is declared and used with **zero fact clauses**
  (clauseless placeholder home) — CU-011 crowdfund_beneficiary/1 +
  crowdfund_deadline/1 (artifact :159-164, used :193), CU-019 factory_owner/1,
  CU-031 funds_owner/1, CU-035 token_receiver/1, CU-039 vault_owner/1
  (:119-121), CU-111 deployed_require_signature/1 + deployed_require_after/1
  (:113-118), CU-123/135 auction_end_time/1, CU-136 campaign_owner/deadline/
  collection_deadline, CU-138 escrow_deadline/1, CU-144 multisig_signer/1 +
  min_num_signatures/1, CU-147 credential_holder/1 + credential_authority/1,
  CU-149 auction_end_time/1 + auction_payout_time/1, CU-154 vesting_owner/1,
  CU-203 buyer/1 + seller/1, CU-212 escrow_buyer/seller/price — plus the two
  56-zero instantiation facts: CU-029 `receiver(pkh('000…000'))` (:55-56),
  CU-148 `pkh('000…000')` under `:- predicate(pub_key/1).` (:70, :75).
- Exclusion reasons spot-verified in LIMITATIONS: CU-021/CU-057 datum-home
  ("relocated to the decoded spending datum (CLG-19.3 default)"), CU-025
  ("List<VerificationKeyHash> has no locked construct"), CU-026 ("payeesData
  parameter unrepresentable … variable-length list has no datum field form"),
  CU-084/CU-086 (higher-order `mint_validator`/`validator_function`/
  `parameter_serialiser` callbacks — CC-0238 class).
- Ledger cross-check: the 18 cardalog rows in coverage.jsonl are
  **17 accepted + CU-039 recorded-gap** — matches the report §1 table exactly;
  53 recorded-gap rows corpus-wide (the ask's number).

### B2. CU-039 — refreshed gap, route evidence (my own runs)

- Lane HEAD: `dune exec cardalog -- check <CU-039.clog>` → **exit 1**,
  `CLOG-LC2-E-PARSE: …CU-039…clog:185:21-185:21: invalid character '+'` —
  the sole diagnostic; line 185 is `From > WaitTime + LockTime.`
- Base artifact (`git show 483e2800d:…`): exit 1, same class at `:178:21` —
  only the +7 header-line shift the report describes.
- Control (sole-blocker proof): same artifact with the single substitution
  `From > WaitTime + LockTime.` → `From > LockTime.` → **exit 0** with
  manifest `"declared_params":["vault_wait_time/1"]`,
  `"declared_relations":[… "vault_owner/1" …]`, `"clauses":9`, and
  `"lowering":"accepted-pending-route (A6): check accepts; compile does not
  lower locked modules yet"`. The note's named blocker (infix `+`, the A+B
  comparison class) is therefore the ACTUAL first and only route blocker, and
  the CLG-28 declaration itself checks clean — exactly as the disposition note
  states.
- Sidecar value flow (the report's §2.2 machine-validation, replicated through
  the real shared seam — the CBL-41 fee-lock source from
  test/test_call_cps.ml:12598-12640): `cabol compile … --params` with
  `{"name":"FEE-THRESHOLD","data":"190e10"}` → exit 0, applied instance
  contains `(con data (i 3600))`; mutating the hex to `190e0f` →
  `(con data (i 3599))` and a byte-different instance; restoring →
  byte-identical. So `190e10` really is Data 3600 and the value flows — the
  sidecar is not decorative. Strict name law: sidecar name `fee-threshold`
  vs declared `FEE-THRESHOLD` → exit 1 `[BE-PARAM-NAME]` (exact-case). No
  FAM-2 identity value rides the sidecar (vault_owner stays clauseless).
  Note: CU-039 is NOT a claimed flip, so the flip-grade sidecar-mutation gate
  does not formally apply; I ran the equivalent anyway.

### B3. The 17 accepted rows (LIMITATIONS-only)

- Sharpened bullets read in full for CU-011, CU-144, CU-148 (+ CU-039's four
  hunks): each names the landed CLG-28/SUB-PARAM-1 channel, splits the unit's
  parameters into sidecar-bindable configuration (integer/timestamp:
  crowdfund_deadline, min_num_signatures, auction_end_time, …) vs
  identity-valued (key hashes stay clauseless per the SUB-PARAM-1 value ban),
  states the artifact is byte-frozen (goal §0.7) and the A6/CLG-25
  locked-lowering boundary — the named carriers match the artifacts (B1).
- All 18 `## R4-P2 … provenance (lane R4P2L, 2026-10-13)` headings present in
  VERIFICATION.md (CU-011:48, CU-019:44, … CU-039:44, … CU-212:59).

### B4/B5/B6. Gates

- Serialized build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
  exit 0.
- **Failure-set gate (forced, my own run)**: `DUNE_CACHE=enabled direnv exec .
  dune test -j 1 --force` → exit 1, 409 suite summaries (under concurrent
  load: sibling R4P2K/R4P2A/R4P2P reviewers' forced suites were running
  simultaneously). Failing signatures extracted (`Error: <suite>:<case>`
  lines): **all 17 base signatures reproduced** — a4g-fc05-residual:12;
  adabasic-installed-api:{0,1,8}; constant provenance:{6,7}; CPS producer
  seams:{0,1,10,11,12,13}; flagship-envelope:5; lsp_compile_helper:5;
  pascard-pc03-installed-api:0; test_blaster_theorem_keywords:2;
  threshold-v2:15 — **0 NEW** beyond reg-c07-lexer-columns (finding 1:
  base-present, controller's). The stray `Unexpected token or missing
  punctuation` line is the tail of a4g-fc05-residual's expected-error body,
  not a signature.
- **driver-d2 flake class: zero occurrences in my run** (no `route-timeout`
  signatures) — consistent with the lane's flake classification (24→20→10
  disjoint-identity discrimination recorded in its environment under an
  external Java job); no discrimination rerun needed since the class never
  fired here.
- Cardalog param suite inside the forced run: `Ran: 33 tests … OK` (the P1
  suite this lane consumes).
- Sweep: `python3 scripts/test/family/route_sweep.py --langs cardalog` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`; CU-039's row:
  `recorded_state=recorded-gap, recorded_parse_exit=1, current_exit=1,
  verdict=HOLD` — 0 flips claimed, 0 flips in evidence; sweep matches the
  report §5 verbatim.
- Orphan check: `ps -axo pid,etime,command | grep '[t]est_driver'` → empty
  after all my runs; my throwaway base worktree removed
  (`git worktree remove`), worktree clean.

### C. Dispositions contract

- apply-dispositions.py has no dry-run mode (validation is followed
  in-process by the ledger mutation), so I replicated its validation logic
  (script lines 62-124) read-only against the lane file: **PASS** — the single
  entry carries unit_id/artifact/disposition/note/provenance; disposition
  `recorded-gap` is terminal; the note is not a bare honest-residual marker;
  artifact and unit_id match the coverage.jsonl row exactly; the row is in
  the flippable recorded-gap state (one of the 53); no duplicates. The
  artifact exists on disk. (R4P2C/R4P2A zero-recorded-gap notes in the
  review mandate do not apply to this lane — cardalog has 14 recorded-gap
  rows and the file correctly carries the one entry that changed posture.)
- The note (the only entry — "all, when fewer") was spot-checked against
  actual route behavior in B2: the named blocker is real, first, and quoted;
  the control passes; the sidecar value is genuine; every vault.ak/vault.py
  citation is upstream (SOURCE.md pins cardano-foundation/cardano-templates
  @ cbc86fc, vault/onchain/aiken/validators/vault.ak) and is carried
  consistently from the R1-era records.

### D. Register proposal

- The proposal is a **CLG-28 amendment** — CLG-28 exists at the fork
  (sections/cardalog.md:1428, landed R4-P1 per the merge note at :1426); the
  register file is untouched by the lane (ACL check), so the fork state IS
  controller HEAD. Tails verified at the fork: CBL-41, PAS-26, ABA-35,
  KRD-29, CLG-28; ABA-36 free; CLG-29 free (the proposal's fallback id).
  No invented target row, no id collision. The amendment text matches what
  the lane actually landed (sidecar `<unit>.deployment.json` beside the
  artifact; identity-valued parameters stay clauseless; the
  re-express-while-blocked posture is CU-039's exact, route-verified pattern).

## Verdict rationale

The claimed outcome ("every derived row terminal with route evidence; 0 flips
stated plainly") is true and fully evidenced: 17 accepted rows terminal with
byte-frozen artifacts and accurate sharpened notes; CU-039 terminal as a
refreshed recorded-gap whose note names the actual, machine-reproduced first
blocker; the SS1 derivation independently re-derived with the intersection
exact; all gates re-run by me (17/17 base signatures, 0 NEW lane-introduced;
154 HOLD / 0 REGRESS; pins and five route exits unchanged; no orphaned
processes). The one new failing-suite signature is proven base-present in my
own environment at the dispatch base and ruled a controller matter; the lane
reported it honestly rather than burying it. Findings 2-5 are low-severity
wording/disclosure items, all verified true. ACCEPT.
