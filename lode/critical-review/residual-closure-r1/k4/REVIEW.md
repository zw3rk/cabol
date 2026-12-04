verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)

# Lane K4 review — karda KARD-E2826 ×9 (schema-field residuals)

Range reviewed: `c28eeb4ee044e347067a9015c5a73eda0e7ca6da..HEAD`
(`32ad90a52`, `402972403`) in `/Users/angerman/Projects/zw3rk/cabol-k4-res01`
(branch `family/k4-res01`). Every check below was run by me, in the
worktree, during this review session (2026-10-07), serialized per the
host-load law.

## Findings

1. **minor (report accuracy, no gate/disposition consequence)** — the
   report's sweep-accounting paragraph (K4-REPORT.md:108-121) states
   "Six of my rows' ledger paths are ABSOLUTE controller-repo paths".
   The ledger actually carries FOUR absolute paths among the lane's nine
   karda rows — CU-043, CU-057, CU-163, CU-235 — while CU-097 and
   CU-154 are worktree-relative (verified by extracting the `artifact`
   field of each of the nine rows from
   `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`). The
   paragraph's observable claims are all nevertheless true and were
   independently reproduced by me (see checks): IMPROVE is exactly
   CU-038/041/211 (the three relative-path accepted rows); CU-163/235
   show HOLD in the in-lane sweep because the sweep runs the
   controller's unrewritten copies; REGRESS 0 holds. The miscount does
   not change any disposition, the sweep gate, or the controller's flip
   inputs; it is a wording error in a disclosure paragraph. Suggested
   controller fix at merge time: correct "Six" to "Four" (and note
   CU-097/CU-154 are relative-path gap rows that HOLD against the
   worktree copies).

No blocking findings. No forced flips found: every accepted row's
rewrite is a same-position/same-type alignment to a declared field (or,
for CU-211, an import retarget to the installed module mined from that
unit's own records), with the require predicates otherwise byte-stable;
every gap row's artifact is untouched and its refusal is the KRD-06 law
working correctly.

## Checks run (commands and outcomes)

### A. Law compliance

- **Touched-file audit**: `git -C …/cabol-k4-res01 diff --name-only
  c28eeb4ee..HEAD` — exactly 20 files: the 9 WO units'
  `.karda`/`VERIFICATION.md`/`LIMITATIONS.md` under
  `examples/corpus-idiomatic/cardano-2026-08-29/` plus
  `lanes/K4-REPORT.md` and `lanes/K4-dispositions.json`. `git diff
  --stat c28eeb4ee..HEAD -- test/family/locked_fc01/ corpus-idiomatic/
  …/sections/ src/ test/karda/ flake.nix` is EMPTY — protected paths
  untouched, no compiler/test changes (artifact-only lane, as the WO
  allows). No other lane's rows and none of the 516 accepted rows'
  artifacts touched.
- **Attribution trailers**: read both commit messages in full
  (`git log --format='%H %an %ae %s%n%b---'`) — plain author identity,
  no `Co-authored-by:` or analogous trailers.
- **No push**: `origin/family/k4-res01` does not exist; worktree clean
  (`git status --short` empty).
- **Fixture pin check (run myself)**: `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…`
  — byte-identical to the report's recorded pins and to the
  COMMON-LAWS QR-wave record.
- **Locked-fixture routes (run myself, one command each)**: cabol
  `parse` 0, pascard `parse` 0, adabasic `parse` 0, karda `check` 0,
  cardalog `check` 0. (A first attempt inside a zsh `for` loop showed
  five false exit-1s — my own shell word-splitting bug, not a route
  result; each route was rerun directly and exits 0.)

### B. Terminal-state correctness — all nine rows

- **Accepted rows (5) — route + compile**: `DUNE_CACHE=enabled direnv
  exec . dune exec karda -- check <artifact>` exits **0** for CU-038,
  CU-041, CU-163, CU-211, CU-235; `dune exec karda -- compile
  <artifact>` also exits **0** for all five.
- **Baseline re-derived from the base commit**: `git show
  c28eeb4ee:<path>` for each of the five originals, then `karda check`
  on each — all refuse with KARD-E2826 at exactly the WO's spans:
  CU-038 93:65 `owner`, CU-041 44:48 `lock_until`, CU-163 158:32
  `recipient`, CU-211 108:65 `start`, CU-235 81:43 `pkh`.
- **Semantic preservation (read the full .karda diffs)**: the only
  non-comment changes are CU-038/041/163/235's single datum-key renames
  inside an otherwise byte-stable `require[…;(datum`key) in
  tx`signatories]` / `tx[`validity;`from]>datum`key`` predicate
  (CU-041's KRD-16 strict `>` is untouched), and CU-211's import
  retarget `VestingDatumV1`→`VestingV1` + combinator reference
  `VestingDatumV1.VestingDatum`→`VestingV1.vesting` with the
  `datum`start`` read text unchanged. No validation logic deleted
  anywhere in the diff.
- **Wire-equivalence of the renames (code-verified)**: datum reads
  compile to `LDatumField (index, ftype, key)` with the position
  resolved by name against the declared record
  (`src/karda/locked_surface.ml:1177-1184`), so a same-position rename
  is index-identical. Registry verification of each claim:
  - CU-038: ProxyDatumV1 declares `script_pointer`(T_script_hash),
    `script_owner`(T_pub_key_hash); its alternates entry records
    "CU-038: same two-position shape under the names logicHash … and
    owner" (`src/family_datums/family_datums_data.ml:905-908`).
  - CU-041: VestingDatumV1 declares `{beneficiary: T_pub_key_hash;
    deadline: T_posix_time}`; alternates record CU-041's
    lock_until/POSIXTime three-field shape
    (`family_datums_data.ml:1103-1107`).
  - CU-163: CrowdfundDatumV1 declares `beneficiary` at position 0,
    T_pub_key_hash (`family_datums_data.ml:472-475`); alternates record
    "CU-163: recipient, goal, deadline, wallets…"
    (`family_datums_data.ml:477`).
  - CU-235: BeneficiaryDatumV1's only field is `beneficiary`
    (T_pub_key_hash), shape_source cites CU-235 (:51)
    (`family_datums_data.ml:400-403`).
  - CU-211: VestingV1 declares ctor `vesting` with
    `{beneficiary: T_pub_key_hash; start/end/total/claimed: T_int}`,
    shape_source "CU-211 clog:113 — carries this contract's Vesting
    state in source field order"
    (`family_datums_data.ml:1114-1118`); the unit's own clog sibling
    states exactly that at `CU-211-….clog:113-118`. The
    PosixTime>integer fence is checker-sanctioned integer-family
    ordering (`locked_surface.ml:1294-1303`) — pre-existing behavior,
    no lane-side change. The register permits the retarget: KRD-14 and
    KRD-22 require the import to resolve and the type to be declared
    (both hold); no row restricts which installed module an artifact
    may import (the KRD-24 proposal codifies this; register files
    untouched by the lane, as required).
- **Recorded-gap rows (4)**: artifacts byte-unchanged (diff shows only
  VERIFICATION/LIMITATIONS additions); `karda check` re-run by me exits
  1 with located diagnostics — CU-043: KARD-E2826 line 300 col 54
  `marketOpen`; CU-057: line 117 col 55 `deadline`; CU-097: line 88 col
  39 `initiator`; CU-154: line 108 col 46 `owner`. Each disposition
  note names the exact blocking form (the missing keys + the full
  declared set + why no declared field can stand in) and the unblocking
  stage (queued controller decision extending `src/family_datums/`,
  which the WO ACL indeed excludes). Independently verified the absence
  claim: `grep 'fname = "tranche…|initiator|owner_ada_pubkey_hash|
  marketOpen|market_open' family_datums_data.ml` → no matches; and the
  quoted declared sets match the registry (PoolDatumV1 six fields with
  7/8 "not separately named" at `family_datums_data.ml:856-860`;
  SwapDatumV1 12-field CU-056 shape at :1036-1040; FluidSwapDatumV1
  empty constructors, "name-resolvable, shape-unrecorded" at :574-578).
- **Dispositions ↔ report ↔ diff**: JSON parses; 9 rows, 5 accepted /
  4 recorded-gap, keys {unit_id, artifact, disposition, note,
  provenance}; the 5 accepted are exactly the 5 re-expressed
  `.karda` files; all 9 touched units appear; report table matches
  row-for-row. Provenance notes present under `## R1 K4 provenance` in
  all nine VERIFICATION.md files.

### C. Implementation correctness

No compiler surface shipped (no `src/` or `test/` changes in the range),
so there is no code diff to review; the checker semantics the report
relies on were read and confirmed at `locked_surface.ml:1177-1184`
(field-index datum reads) and `:1294-1303` (integer-family ordering).

### D. Tests and honesty

- **Karda-scoped suite (run myself)**: `DUNE_CACHE=enabled direnv exec
  . dune runtest -j 1 --force test/karda` → exit 0, 73 test executables
  ran, 73 `OK`, zero `FAIL`/`Error:` lines. (Without `--force` dune
  serves the author's cached green run and executes nothing; `--force`
  re-executes.) Tail: `Ran: 26 tests in: 4.25 seconds. OK / Ran: 1
  tests in: 3.61 seconds. OK`.
- **Route sweep (run myself)**: `python3
  scripts/test/family/route_sweep.py --langs karda --out
  /tmp/k4-review-sweep.jsonl` → `sweep: 154 rows HOLD 151 IMPROVE 3
  REGRESS 0` — REGRESS 0, matching the report; the 3 IMPROVE rows are
  exactly CU-038/041/211.
- **Full-suite failure-set equality (17 base signatures, 0 NEW)**: NOT
  re-run by me in full — I ran the scoped suite and the sweep above
  instead. Mitigations verified: the diff contains zero src/test
  changes, and no file under `test/` references `corpus-idiomatic`
  (grep-verified), so the artifact rewrites cannot change any test's
  behavior; the controller's `lane-merge.sh` re-runs the full
  `dune test -j 1` failure-set gate mechanically at merge time.
- **Honesty**: the CU-211 retarget judgment call is disclosed in the
  report (uncertainties item 2) with its grounding; the sweep
  under-count of IMPROVE is disclosed (item 1) though with the
  six-vs-four miscount of finding 1; the stale A6 boilerplate left in
  sibling sections is disclosed (item 4). The report's before/after
  route evidence matches my independent re-derivation at every span.
  REGISTER PROPOSAL present (KRD-24 + one-line KRD-16 amendment) — the
  register files themselves untouched, as required.

## Verdict rationale

All nine rows are in genuine terminal states: five accepted via
position/type-faithful alignments (four key renames whose compiled
reads are field-index identical, one import retarget to the module
mined from the unit's own records, each grounded in a registry entry I
read), four recorded-gap with the exact blocking form, the declared set
missed, and the unblocking controller decision — the correct refusal
posture under KRD-06 given that `src/family_datums/` is outside the
lane's ACL. No gate was weakened, no assertion reduced, no fixture
byte or route exit changed, and the one factual error I found (the
absolute-path miscount) is minor, disclosed in spirit, and without
effect on dispositions or the controller's scripted flip.

ACCEPT.
