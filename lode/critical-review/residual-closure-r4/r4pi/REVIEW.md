verdict: ACCEPT

# R4PI census-class lane review (positional I/O) — independent reviewer dossier

reviewer: GLM-5.3 (residual-closure r4 census-class lane review, fresh context)
lane: R4PI, worktree /Users/angerman/Projects/zw3rk/cabol-r4pi-res01, branch family/r4pi-res01
object: lane-side commits a0cb5da33..HEAD (lane branch 4cd0b2c40 → merge f0988e248 → report 446a6da4e);
the landing side (a0cb5da33 ancestry) is upstream content, not under review.
method: read COMMON-LAWS.md + WO-R4C-PI.md first, then the diff, then the report's dated RE-BASE
section; every claim below was verified by a run or a read in this session (2026-10-13).

## Lane-side diff under review (13 files, all inside the WO ACL)

- 5 units' LIMITATIONS.md (6 bullets sharpened in place, cabol sections only) + VERIFICATION.md
  (`## R4PI provenance` notes): CU-020, CU-059 (×2), CU-103, CU-104, CU-127 — matches report §5's
  table bullet-for-bullet. Zero corpus artifact bytes (.cabol/.pascard/.abas/.karda/.clog) moved;
  zero ledger/register/style-guide bytes; zero src/ bytes.
- `test/test_call_cps.ml` +168 lines: 3 new OUnit cases (`test_pi_nth_output_asset_concrete_value`,
  `test_pi_nth_output_asset_fail_closed`, `test_pi_nth_input_asset_concrete_value`) + 3 suite
  entries — purely additive, no existing test modified or weakened (COMMON-LAWS additive-only law).
- `lanes/R4PI-REPORT.md` (466 lines) + `lanes/R4PI-dispositions.json` (65 objects).

## Findings

1. **LOW (does not gate; correct when applying flips)** — census bullet-count prefixes are
   internally inconsistent between the two lane artifacts. The report's frozen list
   (lanes/R4PI-REPORT.md:84-89) claims **77 IN bullets** (cabol 16/12 rows, cardalog 24/21, karda
   17/14, pascard 15/13, adabasic 5/5); the dispositions' note prefixes sum to **74** (cabol 13),
   and exactly the two rows the report itself names as the net's new IN rows carry `(0)`-bullet
   prefixes: R4PI-dispositions.json CU-020-cardano-foundation-template-factory-scal (cabol) and
   CU-104-opshin-example-lp-minting-policy (cabol) both open
   "positional-io class bullet(s) (0) verified terminal at accepted" — a row cannot be an IN row
   of the class list with zero class bullets. The report's own §2 derivation arithmetic (34 seed
   IN + 40 net IN) also sums to 74, not 77. What I verified exactly: **65 rows / 29 units** (rows
   per language 12/21/14/13/5 — precise match), the **6 seed OUT exclusions** (all reproduce under
   my independent adjudication of all 40 seed bullets), the **9 recorded-gap rows** (all karda),
   and the **56 accepted** rows; no disposition, gate, protection, or flip depends on the
   bullet-level counts. Rows and terminal states — the units the controller's scripted flips
   consume — are exact; only the informational count prefix is wrong on two rows and the 74/77
   headline is unreconcilable from the shipped artifacts.
2. **INFO** — "pinned at every index" (lanes/R4PI-REPORT.md:23; also §4) concretely means every
   index of the fixtures used: outputs {0,1} of a 2-element list, inputs {0} of a 1-element list,
   faults at {2, −1}. The concrete pin set is disclosed in §4/§7, so this is phrasing, not a
   hidden limitation.
3. **INFO (not run at full scale)** — I did NOT re-run the full forced failure-set gate
   (`dune test -j 1 --force`; the report's §11 tail: exit 1, 13/18 base signatures, 36 NEW raw
   driver route-timeout signatures discriminated to 0 NEW persistent). I verified its account
   against the base record (base-test-failures.txt: 18 signatures, all named correctly by the
   report) and re-ran its discrimination member isolated (green, below). Per the wave's ruling,
   the 5 absences are PASSes: adabasic-installed-api:{0,1,8} + pascard-pc03-installed-api:0
   (upstream-fixed) and reg-c07-lexer-columns:15 (TMPDIR environment class).
4. **INFO** — the re-base sweep artifact
   `lode/language-family/residual-closure-2026-10-05/sweep-r4pi-rebase-merge.jsonl` is untracked
   (not committed). Its contents verify (770 rows, all HOLD) and my own cabol re-run reproduces
   the lane's numbers; the COMMON-LAWS return contract only requires report + dispositions
   committed, so this is acceptable, noted for completeness.

No hidden limitations found: the census boundary judgment (§8.1), no-flips statement (§8.2),
evaluator scope (§8.3, in-tree CEK not Plutus conformance), and the R4P3-authored-notes decision
(§8.4) are all true as far as I could check, and scoped.

## Dimension A — law compliance (all checked this session)

- **ACL**: `git diff a0cb5da33..HEAD --name-only` = the 13 files above — inside the WO ACL
  (derived rows' LIMITATIONS/VERIFICATION; report + dispositions; test/test_call_cps.ml is
  explicitly ACL-listed in WO-R4C-PI.md:42). Nothing outside.
- **Accepted-row artifact bytes frozen**: no artifact path in the lane diff; the six sharpened
  bullets are LIMITATIONS.md text only, each tagged `R4PI 2026-10-13`, each with a per-unit
  provenance note — exactly the P2-law re-expression channel.
- **Fixture pins** (my run, merged tree): cabol
  `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5` (the LANDED pin, also
  carried at lane-merge.sh:183), pascard `3a8ae2ce…`, abas `964b9604…`, karda `ad279f33…`,
  clog `a806be07…` — the four non-cabol pins byte-identical to the report §6 list.
- **Five route exits** (my run, installed binaries on the landed fixture): `cabol parse` 0,
  `pascard parse` 0, `adabasic parse` 0, `karda check` 0, `cardalog check` 0.
- **No trailers**: `git log --format='%B' a0cb5da33..HEAD | grep -cE '^(Co-authored-by|Signed-off-by|…)'`
  → 0. **Never pushed**: `family/r4pi-res01` has no upstream ref.
- **Corpus ledgers untouched**: no coverage.jsonl/STATUS.md/migration-ledger.json/register file in
  the diff. **No pinned-test changes at all** (no capability flips to disclose — none shipped).

## Dimension B — outcome honesty

- **Census re-derivation (beyond the required ≥8 rows — all 40 seed bullets adjudicated).**
  Seed instrument at the campaign base (extracted via `git archive e582c2e00` + the script's own
  `bullets_by_language`): `positional-io-access 40 8 5 2 11 14` — exactly report §2 item 1
  (40 hits; cabol 8, pascard 5, adabasic 2, karda 11, cardalog 14). At HEAD the seed reads 39/7
  because the lane's own CU-059 sharpening reworded "runtime output index" → "output-index";
  expected, not a defect. My independent adjudication of all 40 under the lane's stated subject
  test yields **34 IN / 6 OUT**, and the 6 OUT are exactly the report's named exclusions table:
  5 of them (pascard CU-028, cardalog CU-028, adabasic CU-037, karda CU-203 ×2) have no
  disposition row for that language; the 6th (karda CU-062) has a disposition row via its
  sibling net bullet — precisely what the exclusion note claims ("sibling net bullet carries the
  positional record"). Exclusions carry reasons (owner class named per row).
- **Dispositions contract**: valid JSON array, 65 objects, every object exactly
  {unit_id, artifact, disposition, note, provenance}; 56 accepted / 9 recorded-gap; the 9 are all
  karda (CU-043/052/083/084/085/087/115/161/230) and each note names the owning register rows
  (KRD-15(5)/(6), KRD-06) + the unblocking condition ("KRD-20-style extension of the checked
  TxInfo view set by positional keys … future-campaign"); the LIMITATIONS bullets themselves name
  the exact forms (verified for CU-230 "setup !! 0" and CU-087 "Positional list.at + expect Some"
  in my seed dump). **No flips** → the route-evidence clause has no instances; note refreshes on
  the six cabol bullets each name a real, still-standing blocker (no carrier returns an output's
  index; no input-count intrinsic; inner-map + slice/big-endian remainder) — none weakened.
- **Value-level tests re-run (mine)**:
  - targeted 7 (3 lane pi + 4 VC carrier): `./_build/default/test/test_call_cps.exe -runner
    sequential -only-test "CALL Statement CPS Tests:141:test_pi_nth_output_asset_concrete_value"
    … :143:test_pi_nth_input_asset_concrete_value … :126/:127/:139/:140:test_vc_*` →
    `Ran: 256 tests in: 0.05 seconds.` / `OK: Cases: 256 Skip: 249`, exit 0.
  - full home suite: `Ran: 256 tests in: 0.73 seconds.` / `OK`, exit 0 (256 = 255 + upstream's
    purpose-validation case, matching §11).
- **Shipped-surface probe (cabol — the one shipping language)**: accept —
  `cabol parse` exit 0 AND `cabol compile` exit 0 on a program using
  `CALL "value-of-nth-output-asset" USING REQUESTED-INDEX OF D "" "" RETURNING WS-NTH-ASSET`;
  located refusal — wrong arity compiles to exit 1 with
  `/tmp/r4pi-probe/arity.cabol:24:8: value-of-nth-output-asset requires (index, policy, name) and a RETURNING variable`
  (file:line:col located); register-DON'T probe — `address-of-nth-output` exits 1
  `CPS transformation error: Invalid CALL usage: Unknown function: address-of-nth-output`.

## Dimension C — re-base fidelity

- **Merge commit read**: f0988e248, parents 4cd0b2c40 (lane) + a0cb5da33 (landing), merge-base
  e582c2e00. Only file changed on both sides: `test/test_call_cps.ml` (verified by intersecting
  each parent's changed-file list). Zero deletions vs the landing parent; the deletions vs the
  lane parent are the landing's own TAG-word migration (the same `SPENDING-INFO USAGE DATA TAG 1`
  deletions exist in merge-base..a0cb5da33) — i.e. a faithful auto-merge, no hand resolution.
  Both sides present post-merge: lane's 3 tests at test/test_call_cps.ml:13642-13646 and
  upstream's `test_sp_samples_pass_purpose_validation` at :13227/:13861 plus the SCRIPT-PURPOSE
  migrations. The post-merge commit 446a6da4e touches ONLY the report (+78 lines, §11).
  The lane's ports need no migration: its added test source was already authored in the new
  style (`SCRIPT-PURPOSE. SPENDING.`, FILLER items) — verified in the diff.
- **Report's dated re-base section** (§11, R4PI-REPORT.md:390-466): documents the merge, the
  zero-conflict claim (verified), the stale-_build pascard clear (src byte-identical to
  upstream — confirmed: no src/ file in the lane diff), and every gate re-run on the merged tree.
- **Gates re-run by me on the merged tree**: `DUNE_CACHE=enabled direnv exec . dune build -j 1`
  → exit 0; isolated `dune build -j 1 '@test/family_driver/runtest' --force` (at load 6.5) →
  `Ran: 58 tests … OK` / `Ran: 50 tests in: 16.95 seconds. OK` (d2, matching the lane's green
  timings 16.2/16.1/15.7s) / `Ran: 27 tests in: 42.71 seconds. OK` (d3), exit 0 — the
  route-timeout flake class does not reproduce in a quiet window, confirming the lane's
  discrimination; `route_sweep.py --langs cabol` → `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0`,
  exit 0. Absent signatures: the 4 upstream-fixed + reg-c07:15 absences are PASS per this wave's
  ruling; base record verified (18 signatures, base-test-failures.txt).

## Dimension D — report + register

- Report claims match the diff everywhere checked: 6 bullets / 5 units (§5 table = diff hunks),
  3 tests, 65/56/9 dispositions, "zero artifact/ledger/register bytes" (diff-verified), no-flips
  (sweep HOLD 770/0 IMPROVE + zero ledger writes), gate tails.
- **REGISTER PROPOSAL present** (§9) with THIS lane's drafted numbers and content:
  **CBL-42** (cabol positional-I/O posture: runtime-indexed value reads carried by
  value-of-nth-{input,output}-asset; non-value TxOut fields at runtime index / redeemers list
  indexing / Data-list positional read = recorded), **PAS-27** (flat forms only, no indexed
  access), **ABA-37** (no indexed context access), **KRD-30** (index-at-depth is a TxInfo checked
  view only), **CLG-29** (no positional Horn spelling) — each with DO/DON'T; CBL-42 with a code
  example whose probe names exist (count-tx-inputs-at-script at src/cps/transform.ml:1337).
  Numbers continue the WO-named tails (CBL-41/PAS-26/ABA-36/KRD-29/CLG-28); this wave races
  numbers across lanes and the controller assigns finals.

## Verdict rationale

The lane's three deliverables verify: (1) the census — rows/units/exclusions/terminal states
reproduce exactly under independent re-derivation of all 40 seed bullets (the bullet-count
prefix wobble is finding 1, informational); (2) the carrier re-verification — tests re-run green
and the shipped cabol surface probed accept + located-refusal end-to-end; (3) the six corpus
sharpenings — faithful, blockers preserved, artifacts byte-frozen. All protection laws hold
(ACL scope, frozen fixtures with the landed pin, five route exits 0, no trailers, never pushed,
ledgers untouched), the re-base is a verified faithful auto-merge with every gate re-run on the
merged tree and independently confirmed by my own build/driver/sweep runs. Nothing that merges
here corrupts a terminal state, weakens an assertion, or hides a limitation. ACCEPT; the
controller should correct the two dispositions note prefixes (CU-020/CU-104 cabol "(0)" counts)
and the 74-vs-77 reconciliation when applying the scripted flips or in a follow-up note.
