verdict: REVISE

reviewer: GLM-5.3 (residual-closure r4 P2 lane review, fresh context)

Lane R4P2K (karda parameterization re-expression), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p2k-res01`, branch
`family/r4p2k-res01`, diff `483e2800d..HEAD` (3 commits: `f36c1278a`
dispositions, `549554351` accepted-row sharpening, `7e45c5524` report).
Reviewed 2026-10-13. Every check below was run this session unless
marked otherwise; commands and output tails are quoted.

## Verdict summary

The lane's claimed outcome — **0 flips, 23 refreshed recorded-gap
dispositions, 48 accepted units' census bullets sharpened, an honest
recorded posture for the whole karda recorded-gap parameterization
census** — is TRUE and reproduces under my own routes, regexes, and
forced full gate. The zero-flip posture is not avoidance: I attacked it
four ways (SS1 re-derivation of all 37 rows; live KRD-29 seam with
sidecar mutate/restore; params-block injection into the two
integer-consumable rows' artifacts; per-note first-error comparison) and
it holds. Two fixable reporting defects (findings 1, 2) gate the merge
at REVISE; one controller finding (finding 3) is recorded here and must
not be silently dropped. Nothing REJECT-grade: no artifact byte changed
anywhere in the diff, no frozen row touched, no ledger/register/test
file edited, no forced flip, no weakened assertion, no attribution
trailer, no push.

## Findings

1. **[medium] The §2a derivation record does not reconcile the 37
   recorded-gap rows — three rows are unlisted in its exclusion
   partition.** The report's §2a partition is 9 (no gated census bullet)
   + 2 (datum-home-only) + 23 (dispositioned) = **34 of 37** ledger
   rows. The three missing rows are `CU-083-withdraw-zero-stake-validator`,
   `CU-085-merkleized-validator`, `CU-088-linked-list` (all three
   `state=recorded-gap` in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`,
   karda). Their exclusion reason exists — but only in §6 finding 4
   ("CU-083/CU-085/CU-088 left to R4-P3",
   `lode/language-family/residual-closure-2026-10-05/lanes/R4P2K-REPORT.md:222-224`),
   not in §2a's "Excluded from derivation (with reasons)" list
   (R4P2K-REPORT.md:81-92), and the 34+3 arithmetic is stated nowhere.
   The lane's own §2 table makes it sharper: "gated bullets in the 37
   recorded-gap rows … across **28 rows**" (R4P2K-REPORT.md:66) — 23
   dispositioned + 2 datum-home = 25 of those 28; the other 3 are
   exactly these rows. Substantively the exclusion is CORRECT (I
   verified their base karda sections: CU-083 "Higher-order callbacks
   (fn(Redeemer)->Bool …) unexpressible"; CU-085 "First-class function
   parameters (input_data_coercer, …) unspellable"; CU-088 "Callbacks,
   reader aliases, finalizers … no function-valued parameters" — the
   dossier's (b) class, DESIGN-REVIEW.md:115-125 names all three units),
   so this is a reporting/accounting defect, not a misderivation. The
   work-order dimension "every exclusion in the lane's mesh must carry
   its reason" is met in substance but the derivation record itself
   (§2a) is short three rows, and a controller reconciling the flip set
   against the 37 ledger rows cannot do it from §2a alone. Fix: add a
   "(b)-class higher-order-callback rows, R4-P3's posture lane (3):
   CU-083, CU-085, CU-088" bullet to §2a and state 9+2+3+23=37.

2. **[minor] One accepted-row sharpening (CU-010) misclassifies its
   parameter record's residual class.** The sharpened bullet claims
   AmmParams is "integer/time-valued — exactly the class the channel now
   carries — so the gap this bullet records is served for future
   artifacts"
   (examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/LIMITATIONS.md,
   karda section, AmmParams bullet, lane commit `549554351`). The
   artifact's own banner contradicts the integer claim for half the
   record: CU-010…constant-pro.karda:75-78 — "The source parameterizes
   each pool instance by AmmParams … traded pair t0 and t1, each
   **(PolicyId, TokenName)**, and the fee fraction
   feeNumerator/feeDenominator". t0/t1 are byte-string/policy-id data:
   non-integer (the landed channel consumes integer bounds through
   `unIData` — verified live, check B6 below) and identity-adjacent
   (KRD-12/SUB-PARAM-1 wall the lane itself applies elsewhere). Correct
   class: MIXED (feeNumerator/feeDenominator served; t0/t1 blocked).
   Sample context: 8 sharpenings checked against artifact shapes
   (CU-026 NONINTEGER ✓, CU-148 IDENTITY ✓, CU-123 INTEGER ✓
   (POSIXTime, CU-123.karda:20), CU-138 INTEGER ✓ (deadline), CU-021
   NONINTEGER ✓ (ByteArray secret), CU-172/CU-181 IDENTITY ✓
   (CurrencySymbol rolesCurrency), CU-010 ✗). One defect in eight
   sampled; fix is a one-bullet LIMITATIONS.md amendment (no state, no
   artifact byte, no re-verification cascade).

3. **[controller finding — NOT this lane's, never dropped]**
   `reg-c07-lexer-columns:16` is the one extra signature in my forced
   full gate. R4P2L's §5 three-point proof
   (cabol-r4p2l-res01 …/lanes/R4P2L-REPORT.md, §5 "Gates") shows: the
   pre-R4P1C parent `4f5d34d03` passes 17/17; the R4P1C merge `ed6874f3f`
   itself fails `reg-c07-lexer-columns:15`; the P2 dispatch base
   `483e2800d` fails it too — i.e. deterministic-at-base-since-R4P1C,
   with a varying case identity (:15↔:16; two FIX3 cases share one fixed
   temp-file name, `test/reg_C07_lexer_columns.ml:633`, columns 34↔11
   exchanging across runs). My spot-verification of the byte-identity
   argument for THIS lane: `git diff --name-only 483e2800d..HEAD` has
   **0** files outside `examples/` and `lode/` and **0** non-`.md`/non-
   `.json` files at all — the suite binaries at lane HEAD are identical
   to the dispatch base's, so this signature cannot be lane content.
   Ruling: a CONTROLLER finding for the base-set refresh
   (base-test-failures.txt needs the reg-c07 signature added, as its own
   header records merges must do); never charged to the lane; recorded
   here so it is not silently dropped. Note the lane's report §7
   disclosed this class fully (base-commit isolated-worktree proof,
   R4P2K-REPORT.md:272-286) and characterized it flake-shaped; R4P2L's
   same-day proof calls it deterministic-at-base. Both agree on the
   load-bearing points (base-present, not lane-introduced, controller
   owns the refresh); the identity variance I observed (:16 here, :15 in
   the lane's run 1) is consistent with the recorded collision shape.

No other findings. Explicitly checked and clean: no `.karda` artifact in
the diff at all (accepted-row artifact bytes frozen trivially holds);
`coverage.jsonl`/`STATUS.md`/`migration-ledger.json`/register
sections/`STYLE-GUIDE.md`/`flake.nix`/`test/family/locked_fc01/` all
absent from the diff; no test files changed (so the pinned-test
flip/refusal split is vacuously satisfied — nothing to split); LIMITATIONS
edits confined to `## karda` sections + appended lane-keyed subsections
(23× `## karda — R4-P2 R4P2K residual disposition`, 0 other-language
headers touched; 5-file mechanical hunk-position check passed); the 50
deleted LIMITATIONS lines are exactly the 50 sharpened bullets' originals
(0 other deletions); VERIFICATION.md deletions = 0 (appended
`## R4-P2 R4P2K provenance` headings only, per WO item 4); commits carry
plain configured identity, no trailers; branch has no upstream (never
pushed).

## Checks run (commands + output tails)

- **Ledger reality:** `coverage.jsonl` → 770 rows, 717 accepted /
  53 recorded-gap; karda 37 recorded-gap (matches WO and report §2).
- **SS1 re-derivation (independent):** my own parameter-subject gate
  (dossier §1 families: validator/policy/script/contract parameter,
  parameterized, KRD-19(3), apply_parameters, payeesData,
  parameter×{relocat|placeholder|deployment|instantiat|curry|no locked
  home}, noise exclusions; sub-shape (b)>(c)>(a)) over the `## karda`
  sections of all 154 units at `483e2800d`: **all 23 dispositioned rows
  carry gated bullets in my scan too; the 7 "no gated bullet" rows
  (CU-033/089/097/201/229/230/084) gate 0 bullets for me as well**
  (CU-086/CU-137 gate only via my wider mesh — generic-type name and a
  negative "no parameterized surrogate" record; disclosed-blur class,
  no row mis-owned); CU-057/CU-154's gated bullets are completed
  KRD-19(3) datum relocations (datum-home-130 class, "needs nothing") —
  exclusion correct. Home-gate spot-reads of all 23 first bullets agree
  with the report's §2a row table (identity-valued / non-integer /
  no-consuming-entry / redeemer-value-carried classes all match the
  bullet text).
- **Route runs (all 37 recorded-gap artifacts):**
  `_build/default/src/karda/karda_main.exe check <artifact>` → **37×
  exit 1**, reproducing report §4. First-error agreement with the 23
  disposition notes, all verified: 10× `karda vector: empty`
  (CU-001/051/053/095/104/108/113/129/203/227), 11× `KARD-E2832 … —
  this artifact applies none` (CU-052/060/087/115/160/161/162/166/167/
  226/228; full message ends exactly "— this artifact applies none"),
  1× `KARD-E2830 line 70, column 18 … type FactoryDatum is not declared
  by the imported module FactoryDatumV1` (CU-019), 1× `KARD-E2826 line
  300 … unknown datum key `marketOpen`… PoolDatum declares no such
  field` (CU-043). Every note's named blocker is the ACTUAL first error.
- **Zero-flip attack (params-block injection):** CU-166 with a
  best-placement `params:`expiration` block (inserted before its first
  lambda at line 104, /tmp copy) still refuses: `KARD-E2801 line 104,
  column 8 … expected `{[` (a lambda definition) or `PlutusV3.` (a
  combinator) after `:` — check exit 1 and compile-with-sidecar exit 1.
  CU-113 (comment-only) + `params:`wrapping_factor` → exit 1 (syntax
  refusal). No flip was possible without fabricating a purpose
  (KRD-03), exactly as the notes record.
- **KRD-29 seam live + sidecar value flow (report §4 reproduced):**
  smoke artifact (KRD-29 DO example, 56-hex party) +
  `{"params":[{"name":"minimum","data":"1864"}]}` → `compile … --params
  … -o applied1.uplc` exit 0, instance contains `(con data (i 100))`
  and 2× `unIData`. Mutated sidecar `"18c8"` → `(con data (i 200))`,
  sha256 `ddb55088…` ≠ `eb925a44…`; restored `"1864"` → byte-identical
  to applied1 (`eb925a44…`). The channel is real and value-carrying
  (also: `"1901"` — incomplete CBOR — hard-refuses, fail-closed).
- **Dispositions contract (read-only replication of
  apply-dispositions.py:62-124):** 23 entries; all carry the 5 keys;
  all `recorded-gap` (terminal); notes contain no bare "honest
  residual"; all artifacts resolve to ledger rows with matching
  unit_id, language karda, state recorded-gap (flippable); no
  duplicates → `ERRORS: NONE`. (The script itself writes the ledger at
  lines 153-163, so I did not execute it.) Note-honesty spot-checks
  beyond the first errors: CU-113's MINT-INVARIANT quote matches
  CU-113…karda:73-77 ("(all_locked - all_unlocked) * wrapping_factor ==
  all_minted"); CU-227's parametric-hash-exemplar framing matches
  DESIGN-REVIEW.md:91; CU-108's "no parameter relocation applies"
  matches its bullet verbatim.
- **Sweep:** `python3 scripts/test/family/route_sweep.py --langs karda
  --out /tmp/r4p2k-rev-sweep-karda.jsonl` → `sweep: 154 rows HOLD 154
  IMPROVE 0 REGRESS 0 / karda HOLD 154 IMPROVE 0 REGRESS 0` (exit 0) —
  reproduces report §8.
- **Fixture pins:** `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → all five hashes equal the report §5 pins (e04afa5e…, 3a8ae2ce…,
  964b9604…, ad279f33…, a806be07…). **Five locked-fixture routes at lane
  HEAD:** cabol parse 0, pascard parse 0, adabasic parse 0, karda check
  0, cardalog check 0 (built binaries; the lane diff changes no build
  input, so base binaries are identical).
- **Full-suite failure-set gate (FORCED, serialized):**
  `DUNE_CACHE=enabled direnv exec . dune build -j 1 && DUNE_CACHE=
  enabled direnv exec . dune test -j 1 --force` (my run, ~30 min under
  four sibling P2 lanes' concurrent gates) → signatures extracted with
  the report's own method (`grep -E "^Error: [A-Za-z0-9 _-]+:[0-9]+"`
  → dedupe) = **18 = the 17 base signatures + reg-c07-lexer-columns:16**
  (finding 3). `comm -13` vs base-test-failures.txt → exactly that one;
  `comm -23` → empty (all 17 base signatures reproduced). **0 driver-d2
  route-timeout identities** in my run (`grep -c "route exceeded"` = 0).
- **Orphan check:** `ps -axo pid,etime,command | grep -E '[t]est_driver'`
  → empty (no orphaned processes from my runs or this lane's scratch).
- **Register proposal (dimension D):** karda.md tail is KRD-29
  (`sections/karda.md:1210`, landed R4-P1 per :1208 "reviewed ACCEPT,
  merged; KRD-29 as drafted"); the proposal is one AMENDMENT to that
  existing row (R4P2K-REPORT.md:326-336) with DO/DON'T examples — no new
  id, no collision possible. Amendment content is consistent with what
  I verified live (integer-bound unIData consumption; identity wall;
  params-block-without-consumer still refuses).
- **Zero-recorded-gap clause (dimension C):** N/A for this lane — karda
  carries 37 recorded-gap rows; R4P2A/R4P2C's empty/audit-record
  dispositions files are sibling-lane matters (not present in this
  worktree's lanes/). The universal part is verified: no ledger file
  was touched (coverage.jsonl absent from the diff).

## Outcome-honesty ruling on the zero-flip claim

The claimed shipped state — every derived row terminal (23 refreshed
gaps with route evidence), the accepted census sharpened, no flips — is
honest, not evasive: the channel works (B6), the two integer-consumable
subjects (CU-113 `wrapping_factor`, CU-166 `expiration`) genuinely have
no consuming entry today (B3/B4 experiments), every other subject is
identity-valued (KRD-12/SUB-PARAM-1 forbid in source AND sidecar) or
non-integer Data, and the notes carry the standing K1–K4 blockers
forward with their row's actual refusal code. The refreshed-gap notes
are the finished work the campaign defines. Findings 1 and 2 are
documentation-accuracy fixes inside that honest record; fix them and
this lane merges.
