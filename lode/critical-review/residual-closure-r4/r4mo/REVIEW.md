verdict: ACCEPT

# R4MO census-class lane review (map operations)

reviewer: GLM-5.3 (residual-closure r4 census-class lane review, fresh context)
lane: R4MO, worktree /Users/angerman/Projects/zw3rk/cabol-r4mo-res01, branch
family/r4mo-res01, HEAD db936cd8e; lane-side object = a0cb5da33..HEAD
(6 commits: 0b9a6d71a probes, 203bab430 value tests + walker fix,
d4dea2ba0 corpus posture docs, e59ebbb48 report, e69354ade merge of the
landing, db936cd8e re-base gates). Reviewed 2026-10-13, read-only except
this file.

## Verdict rationale

Every gate I re-ran reproduced the report's claim; the merge is
mechanically a clean auto-merge with both sides byte-preserved; the diff
is pure insertions inside the WO ACL; the ship is real value-level
capability; the recorded postures are correct with reproduced route
evidence; the zero-flip conclusion is robust; nothing was pushed; no
trailers. The findings below are documentation-level (stale citation,
census wobble, presentation nits) — none affects a gate, a capability, or
the honesty of any outcome. Nothing I probed would break at merge.

## Dimension A — law compliance (all checked, all pass)

1. Lane-side diff `git diff a0cb5da33..HEAD`: 23 files, 1352 insertions,
   0 deletions. Files: src/cps/transform.ml (+137), test/test_call_cps.ml
   (+456), 9 units' LIMITATIONS.md/VERIFICATION.md (append-only posture
   sections + `## R4 R4MO provenance` headings), lanes/R4MO-REPORT.md,
   lanes/R4MO-dispositions.json, sweep-r4mo-rebase-merge.jsonl. All inside
   the WO ACL (src/cps/ and test/test_call_cps.ml are named cabol
   substrate; the 9 units are derived class rows — each verified to carry
   map-operations seed bullets: CU-027/083/084/104/115/116/129/162/214).
2. Zero .cabol artifact bytes moved; ACCEPTED rows byte-frozen (no
   artifact file in the diff at all).
3. Fixture pins (run myself): `shasum -a 256
   test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
   → cabol 8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5,
   pascard 3a8ae2ce…, abas 964b9604…, karda ad279f33…, clog a806be07… —
   5/5 equal to the record carried in lane-merge.sh:183-189 (the LANDED
   cabol pin). Fixture routes (run myself): cabol/pascard/adabasic parse +
   karda/cardalog check → exit 0 ×5.
4. No trailers on any of the 6 lane commits (`git log --format=%(trailers)`
   empty); never pushed (`git branch -r --contains 0b9a6d71a` /
   `--contains db936cd8e` both empty; no origin/family/r4mo-res01).
5. Corpus ledgers untouched (no coverage.jsonl/STATUS.md/migration-ledger
   in the diff; verified coverage.jsonl unmodified); no register/style-guide
   file, no flake.nix, no locked fixture in the diff. No pinned test
   changed anywhere (insertions-only test_call_cps.ml); no assertion
   weakened.
6. (info) sweep-r4mo-rebase-merge.jsonl sits in the campaign dir, which the
   WO ACL's letter ("report + dispositions") does not list — but committed
   sweep artifacts are the campaign's established pattern
   (sweep-r1-final.jsonl, sweep-r4p1-final.jsonl, sweep-r4p2-final.jsonl
   in the same dir) and the file is genuine (154 rows, all verdict HOLD —
   counted myself). Not a violation in spirit; controller may keep or drop.

## Dimension B — outcome honesty (passes; findings 1-4 below)

- Census seed re-derived exactly: in a temp worktree at the lane base
  e582c2e00, `python3 scripts/test/family/gap_census.py` →
  `units: 154  bullets: 8122` and map-operations `45` with per-language
  11/7/12/7/8 — byte-for-byte the report §2.1 numbers. (At merged HEAD it
  prints 47/8151; the +2 karda bullets are the lane's OWN appended posture
  bullets — the census was correctly pinned to the pre-lane base. The
  landing changed no LIMITATIONS: `git diff --name-only e582c2e00..a0cb5da33
  -- examples/ | grep -c LIMITATIONS` = 0.)
- Subject-test sample: I extracted all 45 seed bullets and hand-ruled ~15
  against the report §2.2 test — CU-027 karda price-map read IN, adabasic
  dict.size IN, CU-083 cabol redeemers-map fold IN, CU-115 len(mint[policy])
  IN, CU-116 key-existence IN, CU-129 Map.lookup-first IN, CU-162 pasMap
  read IN, CU-214 votes lookup IN (both cabol and pascard bullets),
  cfWallets assoc-map IN, mint-map keys projection IN — and the named OUT
  (CU-045 karda "List machinery unspellable", list-traversal subject)
  verified verbatim in the seed. Method holds on the sample.
- Key value-level tests re-run: `dune exec test/test_call_cps.exe --` →
  `Ran: 266 tests in: 0.31 seconds. OK` (13 new R4-MO tests included; the
  266th is the landing's SP-migrated-samples test).
- Independent shipped-surface probe (cabol, the only shipping language):
  my own artifact (in /tmp, worktree untouched) with MAP-OF INTEGER TO
  INTEGER redeemer + all three map probes compiled through the real route
  (`cabol compile`) → exit 0, 34 KB UPLC containing unMapData ×3 +
  equalsData/lengthList; malformed arity uses (`map-value-of-key` with one
  operand; per-probe variants) exit non-zero (see finding 5 for the CLI
  formatting caveat — pre-existing, identical for the landed data-equals
  probe; the located diagnostics are asserted with exact message +
  file:line:col at the library seam in test_mo_map_probe_misuse_located,
  suite green).
- Recorded postures name the exact missing form + unblocking condition
  (report §4 table; CU-027 and CU-115 posture sections read in full; the
  cited register rows exist — KRD-15(5)/(6), PAS-15(8)/(9)/(12), ABA-08/
  13/20, CLG-11 all grep-positive in the register sections; cardalog's
  tx_mint_asset/3 carrier verified at sections/cardalog.md:1237,1253).
- Dispositions JSON contract-valid (parsed as a JSON array: 2 rows, each
  exactly {unit_id, artifact, disposition, note, provenance}, both
  recorded-gap). Route evidence reproduced by me:
  `dune exec karda -- check …/CU-115-teddyswap-uada.karda` → exit 1,
  `KARD-E2832 line 1, column 1 … this artifact applies none`;
  `…/CU-129-muesliswap-myield-contracts.karda` → exit 1, `karda vector:
  empty`. Both match the notes verbatim. Note refreshes carry real
  blockers (tri-purpose + KRD-15(2) minting + withdrawals-map view; whole-
  map census + KRD-15(2)); no rare flips claimed, so no route-evidence
  obligation beyond these.
- Zero-flip claim verified robust: the ledger's recorded-gap rows are 37
  karda + 16 pascard/clog rows and ZERO cabol rows anywhere (counted
  myself over corpus-idiomatic/cardano-2026-08-29/coverage.jsonl), and the
  lane shipped only cabol surface — no row the class could unblock exists;
  the ten karda class rows (CU-043/052/083/084/104/113/115/129/162/167)
  are all recorded-gap, confirmed.

## Dimension C — re-base fidelity (passes)

- Merge mechanically clean: `git merge-tree --write-tree e59ebbb48
  a0cb5da33` → tree 9497b32a8b48ec23d0f4954f0a4164774906102a, identical
  to `git rev-parse e69354ade^{tree}`. The merge commit's tree IS git's
  automatic merge — "zero text conflicts" proven, not asserted.
- Lane ship preserved: the five probe functions (resolve_map_decl …
  data_as_bytestring, 113 lines) byte-identical (sha f80f7840…) when
  extracted at e59ebbb48, e69354ade, and HEAD.
- Landing preserved: `git diff a0cb5da33..HEAD -- src/cps/transform.ml`
  and `-- test/test_call_cps.ml` are pure insertions (no deletions), i.e.
  every landing byte intact plus only the lane's additions; landing
  markers present in the merged tree (in_scriptinfo_match arm context,
  generate_v3_preamble ×3; the landing's "SP migrated samples pass the
  purpose validation" test present).
- Report §11 documents the (zero) conflicts and the gates re-run on the
  merged tree; the kept logs exist (/tmp/r4mo-rebase/fulltest.log, 6298
  lines, TEST_EXIT=1). From that log I reconstructed the failure set
  myself: all 13 expected base signatures present (constant
  provenance:6/:7, CPS producer seams:0/1/10/11/12/13, threshold-v2:15,
  flagship-envelope:5, a4g-fc05-residual:12,
  test_blaster_theorem_keywords:2, lsp_compile_helper:5) — lines 961-6072;
  adabasic-installed-api and pascard-pc03 signatures: ZERO occurrences
  (upstream-fixed absences = PASS per this wave's framing);
  reg-c07-lexer-columns:15 absent (TMPDIR class = PASS).
- Driver-d2/d3 contention discrimination re-verified by me: solo d3 →
  `Ran: 27 tests in: 24.95 seconds. OK`; solo d2 run 1 → 50 tests, 1
  failure (host load), one-rerun → `Ran: 50 tests in: 11.63 seconds. OK`.
  The substrate flakes under load and passes on rerun exactly as §11
  records.
- Gates I re-ran on the merged tree per the ask: build
  (`DUNE_CACHE=enabled direnv exec . dune build -j 1`, exit 0) and the
  cabol sweep (`python3 scripts/test/family/route_sweep.py --langs cabol`
  → `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`).
- Not run by me: the full `dune test -j 1 --force` suite (the lane's
  failure-set gate) — I verified the lane's kept log signature-by-signature
  and re-ran the flaky d2/d3 substrates solo instead, as stated.

## Dimension D — report + register

- Report claims match the diff everywhere I checked (§5 semantics table
  matches the code read at src/cps/transform.ml:3131-4259; §6's nine units
  and ten karda rows verified; §7/§11 gate tails reproduced; §8's numbers
  reconcile exactly once read as the diff excluding the report file —
  finding 3). Admitted limitations (§9.1 census regenerability, §9.2 d2
  contention, §9.5 loop-bound form scoped out with its unblocking
  condition) are true and scoped; I found no hidden limitation.
- REGISTER PROPOSAL present (§10): THIS lane drafted **CBL-42 — Keyed
  datum-map operations (CALL probes)** with DO example (price-map read
  against floor), DON'T counter-examples (strict-miss vs checked probe,
  no enumeration, no context-field walks, no construction, first-match
  law), and minimal evidence pointers. Register tails verified: CBL-41 /
  PAS-26 / ABA-36 / KRD-29 / CLG-28 are the current last rows (grepped in
  sections/*.md), so CBL-42 is the correctly drafted next number for this
  lane's content in this wave's number race (controller assigns finals).

## Findings

1. LOW (stale citation, docs-only) — The report (lines 95, 183) and the
   lane-appended CU-084 LIMITATIONS.md:141 cite
   `transform_perform.ml:558-560` as "the exact refusing path" for
   loop-bound map iteration. The actual refusal — UnsupportedPattern
   "… must be declared MAP-OF KEY TO VALUE" — sits at
   src/cps/transform_perform.ml:598-602 at both the lane base and the
   merged tree; lines 558-560 are accumulator plumbing. I confirmed the
   refusal is behaviorally real (`cabol cps` on a correctly-spelled
   PERFORM VARYING … IN over an undeclared USAGE DATA operand → exit 2
   Transform_error; PIC-typed operands refuse at parse). The line number
   was inherited from the pilot-era note (be17e1b92) and re-asserted as
   "exact" — a wrong pointer, not a wrong posture.
2. LOW (census method wobble) — The §2.2 subject test rules OUT "no-gap
   disclosures," yet the CU-084 cabol seed bullet "MAP-OF data clause and
   PERFORM VARYING … are sanctioned compiler surface" (CU-084
   LIMITATIONS.md:27 at base — a no-gap disclosure) was ruled IN: only
   CU-045 karda is named OUT of the 45. One bullet inside 218; no effect
   on any unit's verdict (CU-084 is a class unit either way — its other
   seed bullets are true gaps).
3. NIT (presentation) — §8 states "`git diff --stat e582c2e00..HEAD`: 21
   files, 861 insertions"; as literally run it is 22 files / 1155
   insertions — the report's numbers are the diff EXCLUDING the report
   file itself (I reproduced 21/861 exactly with that exclusion, report =
   294 lines at e59ebbb48). Accurate in substance, unlabelled in method.
4. INFO (disclosed limitation, acceptable at this wave's standard) — The
   full 218/65 class is not independently re-derivable from the report
   (the 174 supplementary rulings were adjudicated in-session; scratch
   lists outside the repo — disclosed at §2.4 and §9.1). The seed and the
   subject test reproduce exactly, my 15-bullet sample holds, the
   exclusion clusters in §3 carry reasons, and the direction (wider than
   the dossier's 145) is the disclosed mirror of R4-P3's stricter mesh.
   Nothing is excluded silently — the R4-P3 round-1 F1 failure mode is
   absent.
5. INFO (pre-existing substrate, not a lane defect) — Malformed probe use
   through the CLI prints `Fatal error: exception
   Cabol_cps.Transform_error.Error(_)` (exit 2) rather than the formatted
   located diagnostic. Identical for the pre-existing `data-equals` probe
   (verified by me), so this is the `cps` verb's handling of
   Transform_error, not the lane's surface; the typed located diagnostics
   (exact message + file:line:col) are asserted at the library seam in
   test_mo_map_probe_misuse_located and pass. Flagged for the controller
   as a route-diagnostics backlog item.

## Runs performed this review (commands + tails)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- `DUNE_CACHE=enabled direnv exec . dune exec test/test_call_cps.exe --`
  → `Ran: 266 tests in: 0.31 seconds.` / `OK`.
- `DUNE_CACHE=enabled direnv exec . python3 scripts/test/family/route_sweep.py
  --langs cabol` → `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` → 5/5 =
  lane-merge.sh record (cabol 8d249a7e…).
- Fixture routes: cabol/pascard/adabasic parse, karda/cardalog check →
  exit 0 ×5.
- `dune exec karda -- check` on CU-115 / CU-129 → exit 1 ×2 (KARD-E2832
  line 1 col 1 / `karda vector: empty`).
- `dune exec test/family_driver/test_driver_d2.exe --` → run 1: 50 tests,
  1 failure; rerun: `Ran: 50 tests in: 11.63 seconds.` `OK`;
  `…test_driver_d3.exe --` → `Ran: 27 tests in: 24.95 seconds.` `OK`.
- `python3 scripts/test/family/gap_census.py` at base e582c2e00 (temp
  worktree /tmp/r4mo-wt-e582) → `units: 154  bullets: 8122`;
  map-operations `45` (11/7/12/7/8); at HEAD → 47/8151 (delta = the
  lane's own appended posture bullets, base-pinned census correct).
- `cabol compile /tmp/r4mo-probe-accept.cabol` → exit 0, .uplc with
  unMapData ×3; malformed probes → exit 2/1 (see finding 5).
- `git merge-tree --write-tree e59ebbb48 a0cb5da33` → 9497b32a… ==
  e69354ade^{tree} (clean auto-merge).
- Lane's kept log /tmp/r4mo-rebase/fulltest.log: 13/18 base signatures
  reproduced (lines 961, 974, 1003-1072, 2967, 3018, 4108, 5982, 6069),
  adabasic-installed-api/pascard-pc03 zero occurrences, driver-d2 ×28
  (×2 runs), driver-d3 ×6.
- Ledger counts over coverage.jsonl (770 rows): recorded-gap = 37 karda +
  16 pascard/clog, zero cabol.
