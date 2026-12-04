verdict: ACCEPT

# Lane P1 review — residual-closure R1 (pascard residuals ×2)

reviewer: GLM-5.3 (residual-closure r1 lane review, fresh context)

Scope: `c28eeb4ee044e34706779015c5a73eda0e7ca6da..HEAD` on
`family/p1-res01` (worktree `/Users/angerman/Projects/zw3rk/cabol-p1-res01`),
single lane commit `bf3b83db7`. Both rows end `recorded-gap` with zero
artifact and zero compiler bytes changed; the diff is exactly the two
sanctioned deliverables (`P1-REPORT.md`, `P1-dispositions.json`).

## Findings

1. **[minor]** The report's full-suite claim (`dune test -j 1` → 9 distinct
   failure signatures, all within the 17-signature base record, 0 NEW;
   `P1-REPORT.md:128-135`) was NOT re-run by this reviewer. I verified the
   lane's language scope instead (pascard subtree forced, below) plus the
   route sweep. Because the diff changes zero bytes under `src/` and
   `test/` (verified: `git diff c28eeb4ee..HEAD -- examples/ test/ src/` →
   0 lines) and no test/source references the two changed lode files
   (`grep -rl 'residual-closure-2026-10-05\|P1-dispositions' test/ src/` →
   empty), the full-suite inputs at HEAD are bit-identical to base, so the
   claim is base behavior, not a lane effect. Not blocking.
2. **[minor]** Citation offset, both true: CU-201's dispositions note cites
   `surface_resolve.ml:694-698` for the 64-hex TxId decode while the unit's
   LIMITATIONS.md cites `:673-677` for the same law
   (`examples/.../CU-201-nft-mint/LIMITATIONS.md:60`). I verified
   `decode_quoted_txid ~hex_len:64 ~byte_len:32 ~code:"PASC-P5-E010"`
   at `src/pascard/surface_resolve.ml:694-698` directly. Cosmetic.
3. **[observation, no action]** The report's uncertainty #4 discloses the
   author's own mis-run (wrong file extension in the first fixture loop;
   `P1-REPORT.md:188-192`). This reviewer's first fixture loop also mis-ran
   (omitted the `--` separator before the verb → five spurious exit-1
   readings); the correctly-invoked rerun gives all five exits 0. The
   disclosure is honest and the class of error is real; corroborated.

No blocking findings. No forced flip: no artifact byte changed, no
checker/parser/test weakened (zero diff under `src/`, `test/`,
`examples/`), both refusals reproduce at exact spans, and every
measurement claim I re-ran reproduced exactly.

## Checks run (this session, this worktree, lane HEAD)

- **Row routes (recorded-gap artifacts must still refuse, located):**
  - `DUNE_CACHE=enabled direnv exec . dune exec pascard -- parse
    examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.pascard`
    → exit 1, `36:39: error: [PASC-E2001] syntax error near unexpected
    token...` — matches the note's claim verbatim.
  - same route on `.../CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard`
    → exit 1, `123:13: error: [PASC-P5-E010] unknown v2 requirement
    "Datum"` — matches verbatim.
- **Fixture pins (COMMON-LAWS check):** `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → all five digests byte-identical to the report's pins
  (`e04afa5e...e379e3c`, `3a8ae2ce...36196`, `964b9604...49d9`,
  `ad279f33...6153`, `a806be07...2ff5`).
- **Five locked-fixture route exits:** cabol/pascard/adabasic `parse`,
  karda/cardalog `check` with `--` separator → **all five exit 0**.
  (First loop without `--` was my mis-run; discarded, see finding 3.)
- **FC04 control:** `dune exec pascard -- parse
  examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard`
  → **exit 0** — confirms the note's route-split claim that the mint
  idiom (64-hex `AuthoritySpent` + `MintsExactlyOne()`, no era clause)
  parses today.
- **CU-201 shell-2 scratch (the "only sanctioned re-expression move"):**
  `/tmp` scratch `program NftMint; params Context; purpose minting` + the
  artifact's two require legs → exit 1, `[PASC-P5-E010] quoted authority
  TxId must be exactly 64 hexadecimal characters (32 bytes)` at the
  `AuthoritySpent` line — reproduces the author's second blocker exactly;
  `MintsExactlyOne()` on the line above parsed clean (error span is the
  TxId line only).
- **CU-201 era-clause probes:** era-clause scratch with only
  `MintsExactlyOne();` → exit 1 `[PASC-E2001]`; era-clause scratch with
  only `AuthoritySpent("abc123", 0);` → exit 1 `[PASC-E2001]`. Both
  mint-view legs are unparseable on the era-clause route — the two
  blockers are independent, exactly as the note claims.
- **CU-012 isolation probe:** the artifact with only
  `require Datum.totalSum >= Datum.goal;` removed (one-line diff at 123)
  → **exit 0**; with the line → exit 1 at 123:13. Datum fields are
  readable as predicate operands (`StartsAfter(Datum.deadline)`,
  `SignedBy(Datum.recipient)` pass); the bare two-datum-field comparison
  head is the sole blocker. Reproduces the note's isolation claim.
- **Cited source lines verified:** `src/pascard/parser.mly:3214-3290`
  (every era-clause dotted-require production demands an operand shape —
  `narrow_operand`/INT/IDENT-COMMA-INT/INT-COMMA-list; no STRING operand,
  no no-operand form), `parser.mly:514` (`locked_require_stmt`) and
  `:641-647` (locked forms = SignedBy/StartsAtOrAfter twins only),
  `src/pascard/product_compile.ml:505-551` (`has_plutus` routes
  `plutus v3` to the Menhir owner),
  `src/pascard/surface_ast.ml:349-365` (`V2_authority_spent`,
  `V2_mints_exactly_one` Canonical_v2 forms),
  `src/pascard/surface_resolve.ml:694-698` (64-hex TxId decode law) and
  `:1633-1643` (hex decoder),
  `src/pascard/surface_bridge.ml:532` (`v2_context_requirement`) with the
  fall-through at `:861` `unknown v2 requirement %S` — the exact live
  CU-012 error — and `CountUnique ... >=` threshold at `:845-860`,
  `OwnHashIs`/`RewardCredIs(/PubKey)` at `:766-823`,
  `src/pascard/v2_teaching_core.ml:770-780` (`MintsExactlyOne` enrolled
  on Minting purpose only).
- **Class-card cross-check** (`lode/language-family/gap-closure-2026-10-03/residuals-report.html`):
  CU-012 card: "aggregate-style datum fields ... outside the locked
  predicate lattice (PAS-15(11) recorded gap)" and "Fix rides the R4
  census classes (aggregates/arithmetic), not a pascard parser change" —
  the note's blocking form and unblocking stage are the card's own words.
  CU-201 card: "mint views are a recorded unexercised class
  (PAS-11/PAS-15) — no accepted dotted form until the R3 mint wave". The
  report's sharpening (that card text is route-ambiguous — FC04 exits 0
  on the no-era route today, measured by me) is a correct register
  correction, folded into the REGISTER PROPOSAL as required.
- **LIMITATIONS.md claims verified:**
  `.../CU-012-.../LIMITATIONS.md:91` ("W2 r1 review confirmed the
  composition sanctioned (a6_confirmed: true), line kept") and
  `.../CU-201-nft-mint/LIMITATIONS.md:60` ("bytes preserved, not padded
  or fabricated") — both quoted accurately by the notes.
- **Language-scoped tests:** `DUNE_CACHE=enabled direnv exec . dune test
  -j 1 test/pascard/ --force` → **63 runners, 60 OK, 3 FAILED**, exit 1;
  the three failures are exactly the recorded base signatures
  (`flagship-envelope`, `threshold-v2`, `pascard-pc03-installed-api` —
  all present in `.../base-test-failures.txt`); **0 NEW**. Matches the
  report's claim.
- **Route sweep:** `python3 scripts/test/family/route_sweep.py --langs
  pascard` → `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`, exit 0.
  Both P1 rows HOLD (unchanged refusals), as a recorded-gap posture
  requires. Matches the report.
- **Law compliance:** `git diff --name-only c28eeb4ee..HEAD` → exactly
  `P1-REPORT.md` + `P1-dispositions.json` (the two sanctioned
  deliverables); zero bytes under `examples/`, `test/`, `src/` (the 516
  accepted rows, the locked fixtures, sibling artifacts and all compiler
  surface untouched); commit `bf3b83db7` has no attribution trailers
  (plain configured identity only); no upstream configured for the branch
  and no remote ref contains HEAD (no push).
- **Dispositions↔report↔diff consistency:** 2 rows, both `recorded-gap`,
  both provenance "no artifact change — correct posture" (the law's exact
  sanctioned spelling); repo-relative artifact paths resolve; no row
  claimed accepted; no touched row omitted (nothing was touched).
  Terminal-note quality: each names the exact blocking construct (bare
  two-datum-field `>=` require head / era-clause-route absence of
  mint-view dotted requires + the exactly-64-hex TxId decode law vs the
  verbatim 3-byte literal), the register row (PAS-15(11); PAS-11/PAS-17
  route law), and the unblocking stage (R4 census classes; R3 mint wave
  plus a controller TxId-encoding decision) — no diagnostic dumps, no
  bare "honest residual" text.

## Dimension verdicts

- **A. Law compliance — PASS.** Diff = report + dispositions only;
  fixtures byte-pinned with all five route exits 0; 516 rows untouched;
  no trailers; no push; no lane-owned artifact touched (so no
  `## R1 P1 provenance` note is due).
- **B. Terminal-state correctness — PASS.** Both rows refuse with exact
  located diagnostics reproduced live; every measurement claim re-run
  (FC04 control, shell-2 scratch, era-clause probes, CU-012 isolation)
  reproduced; the notes name construct + register row + unblocking
  stage; the WO's preferred accepted-outcome for CU-201 was correctly
  shown unavailable without a forced flip (padding/fabricating the TxId,
  or dropping the one-shot leg), and COMMON-LAWS' terminal-state law
  makes the correct refusal with a sharpened note finished work. No new
  surface shipped → no value-level tests due (report states this
  correctly).
- **C. Implementation correctness — N/A (zero compiler bytes changed);
  verified the diff carries no src/test changes.**
- **D. Test quality + honesty — PASS.** Language scope green modulo the
  three recorded base signatures (0 NEW, run by me); sweep 0 REGRESS (run
  by me); report + dispositions present, complete and mutually
  consistent; the author's own mis-run and the cache-restore caveat are
  disclosed; no hidden limitation found (nothing to hide — no code
  change).
