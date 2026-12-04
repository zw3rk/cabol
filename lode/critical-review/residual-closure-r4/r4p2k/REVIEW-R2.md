verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r4 R4P2K round-2 focused re-review, fresh context)

Lane R4P2K (karda parameterization re-expression), worktree
`/Users/angerman/Projects/zw3rk/cabol-r4p2k-res01`, branch
`family/r4p2k-res01`. Round-1 review at `1a96e45f3` (REVISE, findings
1–2 documentation-only, finding 3 ruled controller's); the fix under
re-review is the single commit `e3d8577ff` (lane HEAD). Reviewed
2026-10-13. Every check below was run this session; commands and
output tails are quoted.

## Basis of the verdict

The fix commit is exactly what round 1 demanded and nothing more: a
documentation-accuracy amendment in two `.md` files, with both findings
closed per their dossier instructions, zero artifact/src/test bytes
touched, and the fix-scope gates re-run green under my own invocations.

## Documentation-only confirmation

`git -C /Users/angerman/Projects/zw3rk/cabol-r4p2k-res01 diff
1a96e45f3..e3d8577ff --name-only` → exactly two files:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/LIMITATIONS.md
lode/language-family/residual-closure-2026-10-05/lanes/R4P2K-REPORT.md
```

`… --name-only | grep -v '\.md$' | wc -l` → **0**. Zero `.karda`
artifact bytes, zero src/test bytes, no dispositions JSON change (the
file is absent from the diff, so its contract needs no re-validation),
no ledger/coverage/STATUS/register bytes. The LIMITATIONS.md hunk is
confined to the CU-010 `## karda` bullet (section starts
LIMITATIONS.md:53, bullet at :63); the report hunk adds the fix-round
preamble, the §2a exclusion bullet, and the partition arithmetic line.

## Finding-by-finding verification

**F1 (medium) — §2a exclusion partition reconciles only 34 of 37 —
FIXED as instructed.** The live §2a "Excluded from derivation (with
reasons)" list (R4P2K-REPORT.md:105-129) now carries the third bullet:
"**(b)-class rows — R4-P3's posture lane (3):** CU-083, CU-085, CU-088
— their gated (b)-class bullets are function-typed-parameter records
(CU-083: higher-order callbacks `fn(Redeemer)->Bool`; CU-085:
first-class function parameters `input_data_coercer`, …; CU-088:
callbacks/reader aliases/finalizers — no function-valued parameters),
the same (b) class as CU-084/CU-086 above, whose posture lane is R4-P3
(CC-0238)" (R4P2K-REPORT.md:117-126), followed by "The partition
reconciles all 37 recorded-gap ledger rows: **9 + 2 + 3 excluded + 23
dispositioned = 37.**" (R4P2K-REPORT.md:128-129). Independently
grounded against the ledger myself: `coverage.jsonl` → 770 rows, 154
karda, **37 karda recorded-gap**, and `CU-083-withdraw-zero-stake-validator`,
`CU-085-merkleized-validator`, `CU-088-linked-list` each carry
`state=recorded-gap` — so 9+2+3+23=37 now closes exactly against the
ledger rows a controller reconciles. The dossier instruction ("add a
(b)-class … bullet to §2a and state 9+2+3+23=37") is met verbatim.

**F2 (minor) — CU-010 AmmParams misclassified as integer/time-valued —
FIXED as instructed.** The live bullet (LIMITATIONS.md:63) now reads:
"the parameter record is MIXED — feeNumerator/feeDenominator are
integer/time-valued and exactly the class the channel now carries,
while the traded pair t0/t1 are (PolicyId, TokenName) (banner,
CU-010-cardano-foundation-template-constant-pro.karda:75-78):
non-integer Data and identity-blocked (KRD-12/SUB-PARAM-1 unsanctioned
in source AND sidecar; FAM-2) — so the gap this bullet records is
served for future artifacts in its fee-fraction half only", followed by
the dated marker "— CORRECTED at review (2026-10-13, R4P2K fix round):
the original sharpening clause called the whole record
'integer/time-valued …'; … the correct class is MIXED — served half
(feeNumerator/feeDenominator), identity-blocked half (t0/t1)." I read
the cited banner myself: `CU-010-…constant-pro.karda:75-78` — "The
source parameterizes each pool instance by AmmParams … the traded pair
t0 and t1, each **(PolicyId, TokenName)**, and the fee fraction
feeNumerator/feeDenominator" — so MIXED is accurate against the
artifact's own text, and the citation is exact. One bullet, no state
change, no artifact byte — the one-bullet amendment round 1 specified.

**F3 (controller finding, reg-c07 base refresh)** — correctly untouched
by this fix round: round 1 ruled it "never charged to the lane"; it
remains the controller's base-test-failures.txt refresh. Carried
forward here so it is not dropped.

## Gates re-run (fix scope)

- **Build:** `DUNE_CACHE=enabled direnv exec . dune build -j 1`
  (from the worktree) → exit **0**.
- **Sweep (exact round-1/report §8 invocation):**
  `DUNE_CACHE=enabled direnv exec . python3 scripts/test/family/route_sweep.py
  --langs karda --out /tmp/r4p2k-res01-r2-sweep-karda.jsonl` →
  exit **0**, tail:

  ```
  … 100/154 (HOLD 100 IMPROVE 0 REGRESS 0)
  sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
    karda     HOLD 154  IMPROVE   0  REGRESS   0
  ```

  **0 REGRESS**; output file 154 rows (`wc -l` = 154) — reproduces
  report §8 and round 1's run.
- **Fixture pins:** `shasum -a 256 test/family/locked_fc01/
  family_vesting_claim.{cabol,pascard,abas,karda,clog}` → all five
  equal report §5: `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  (cabol), `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`
  (pascard), `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`
  (abas), `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
  (karda), `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
  (clog). **5/5 unchanged.**
- **Hygiene:** no orphaned sweep/driver processes
  (`ps -axo pid,command | grep -E '[r]oute_sweep|[t]est_driver'` →
  0 lines); worktree clean before this dossier; HEAD =
  `e3d8577ff2354507c52818f94aa2b320290348c1`.

## Not run this round

The round-1 deep attacks (37-artifact route runs, params-block
injection, KRD-29 sidecar mutation, forced full-suite gate) are not
fix-scope for a two-`.md` amendment: the fix changes no build input,
no route input, and no test — the suite binaries and artifacts at
`e3d8577ff` are byte-identical to round 1's (0 non-`.md` files in the
diff), so round 1's evidence carries. The full-suite forced gate was
round-1 scope; the reg-c07 signature it surfaced is finding 3,
controller's.

## Ruling

Both blocking findings fixed per instruction, zero bytes outside the
two documentation files, gates green under my own runs. Lane merges.
