# REVIEW — CU-043-sundaeswap-v3-contracts × karda (W7 round 2 — FINAL)

**VERDICT: ACCEPT** (recorded **accepted-pending-route**: a6_confirmed = true and the
campaign-base check route rejects the locked-surface forms, identically to the locked
fixture on the same binary). Zero findings in all six rubric classes. Both round-1
corrections applied exactly; the revision touched only header comment lines 155-166
(git-diff-verified against the round-1 bytes) and introduced no new defect. This verdict
is FINAL at this round per L-5.

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted; review date
  2026-09-30 (ask-pinned); W7 review round 2 (campaign plan T-21/L-5).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Write-set law honored: my only writes are `REVIEW.md` and `SHA256SUMS` inside this
  dossier. No campaign ledger, no `src/`, `test/`, `Makefile`, `examples/` file, no
  migration dossier, no corpus file was written. No `dune build`/`make` run. No corpus
  code executed (corpus files read and hashed only). Git read-only.
- Bias control honored: the translator's self-report was not in the repo and was not
  requested. `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated as
  controller-assembled claims; every testable statement was re-verified against the
  hash-verified corpus source and the authorities, or marked unverified in §8. The
  round-1 dossier was used only to check that its exact corrections were applied — its
  verdict carried no weight; the artifact was scored afresh under all six classes.

## 0. Corrections verification (round-1 findings, exactness on current bytes)

- **F-1 (class 1, UpdatePoolFees datum-integrity invariant unrecorded) — applied-exactly
  (both halves).** (a) Header sentence extended: artifact lines 157-165 now carry
  "…its fees/fee-manager-only datum carry (lines 833-851, with the Some(fee_manager)
  unwrap at line 854 gating the multisig): the output datum must equal the input datum
  with only bid_fees_per_10_thousand, ask_fees_per_10_thousand and fee_manager replaced
  -- equality over relocated operands, kernel-recordable like countSatisfies; recorded,
  not rendered" — the correction's content in full, with the three field names spelled
  out rather than the correction's shorthand "the two fee fields" (equivalent, more
  precise). (b) LIMITATIONS.md karda section line 77 added **verbatim** the round-1
  correction bullet. I verified the new text's facts myself against the source:
  pool.ak:833-838 destructures the output datum's `bid_fees_per_10_thousand`,
  `ask_fees_per_10_thousand`, `fee_manager`; :844-850 builds
  `PoolDatum { ..datum, <those three> }`; :851 `expect pool_output_datum == expected_datum`;
  :854 `expect Some(fee_manager) = datum.fee_manager` gating :856-861 `multisig.satisfied`;
  :864-867 the address/value carry. All accurate.
- **F-2 (class 3, the sweep "— all beyond the sanctioned views" misgrouped
  kernel-recordable comparisons with unview-able fetches) — applied-exactly** via the
  correction's option (b): artifact lines 155-157 now read "— their operand fetches are
  beyond the sanctioned views; the comparisons themselves are kernel-recordable but
  unstated", verbatim the prescribed replacement. The internal inconsistency with the
  stated convention (header lines 181-187, "decision cores … rendered as pure Boolean
  kernels") is closed.
- **Scope of the revision (git-diff-verified):** `git show 0851e64b7:<artifact>` hashes
  to `6d2b1503…4ddd` = the round-1 reviewed pin, and
  `diff <(git show 0851e64b7:<artifact>) <current artifact>` shows exactly ONE hunk,
  artifact lines 155-166 (the two corrections above, comment-only). No code form, no
  kernel, no policy, no combinator, no export was altered. The LIMITATIONS.md diff shows
  the F-1 bullet added (line 77) plus a reword of the **cabol** section's
  lane-uncertainties paragraph (precedent attributions) — outside this cell's scope,
  noted for the controller, not a karda defect.

## 1. Materials and identity checks (mine, this session)

| Item | Value | Check |
|---|---|---|
| Artifact sha256 | `2d13799dace61d348875891c7bbe6736a569611bdd8c159961e49a09dc895d39` | `shasum -a 256` → matches the ask's pin |
| Corpus source sha256 | `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a` | `shasum -a 256` on `…/sundae-contracts/be33466b7dbe/validators/pool.ak` → matches the ask's expected pin; **read in full** (872 lines by Read; `wc -l` 871 trailing-newline) |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.karda` sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | my `shasum -a 256` → equals the pin in `sections/karda.md:5`; read in full (16 lines) |
| Style authority | `sections/karda.md` (KRD-01..KRD-19) | read in full |
| Phase 8 authority | `PHASE8-DESIGN-ACTIONS.html` | ranges 865-905 and 930-990 read directly (LD-K1 reductions, LD-K3 combinator/require/0b-1b semantics, constrType datum-module form) |
| Rubric | `REVIEW-RUBRIC.md` | read in full |
| Companions | SOURCE.md / LIMITATIONS.md / VERIFICATION.md | read in full; audited as claims (§5) |
| W7 selection | `waves/W7-makeup-selection.md` | line ~14 "7 empty-license-record rows promoted (CC-0043/…)" and table row "43 … empty record — promoted" — matches the license story |

## 2. Class 6 — Parse evidence (PASS) and A6 determination

- VERIFICATION.md (karda section, lines 35-40) records command `dune exec karda --
  check <artifact>` via `_build/install/default/bin/karda`, exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
  column 1: unexpected character`.
- **Reproduced by me**, exact command from the ask, run from the repo root:
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.karda`
  → exit 1, stderr `karda syntax line 1, column 1-line 1, column 1: unexpected
  character` — byte-identical to the recorded diagnostic (the comment-only revision did
  not shift it: the rejected character is still the file's first `/`).
- Control: the same binary on the locked fixture → exit 1, the identical diagnostic —
  the rejection is the pre-lock route rejecting the locked leading-`/` comment form,
  exactly the A6 evidence pattern, not an artifact defect.
- `check` is the correct karda subcommand (`parse` is not one — style-guide verification
  note); VERIFICATION.md uses it.
- A6: (a) every locked-surface form in the artifact is sanctioned (§3); (b) the parse
  failure is reproduced and logged. → **a6_confirmed = true** → accepted-pending-route.

## 3. Class 2 — Surface legality (PASS)

Every form, checked afresh against fixture / Phase 8 authority / style guide / verified
prior-wave ACCEPT precedent:

| Form (artifact line) | Sanction |
|---|---|
| `/` comments, one per line (1-334) | fixture:1; authority 983-987 (via KRD-02); KRD-02 |
| 12-key provenance block (1-12) | KRD-02 / A1 — all keys present |
| `imports:`PlutusV3`PoolDatumV1;` (179) | fixture:2 shape; KRD-03(1)/KRD-14; precedent CU-110 karda (W4 r2 ACCEPT, accepted-pending-route — dossier read: lines 115/152 carry the identical form) |
| named lambdas `{[a;b;…] … };`, 2- to 6-param (200, 210, 219, 227, 236, 247, 267, 283, 295) | fixture:3; authority LD-K3 ("lambdas, application"); precedent CU-088 karda (W4 r2 ACCEPT — dossier read) carries ≥7-param kernels |
| bindings `name:expr;` (201-316) | fixture:4-5; authority 867 ("q-style bindings") |
| membership `in`, incl. bound to a name (201-202, 211) | fixture:4; KRD-10; composition of sanctioned binding + membership |
| scalar `&` conjunction (203, 250, 271-272, 286) | precedent CU-088 karda lines 192/208/225/244 (W4 r2 ACCEPT — artifact read this session; dossier verdict read) |
| `&/` and `+/` reductions (220, 228, 237) | authority LD-K1 fragment (`total:+/amounts; allPositive:&/0<amounts;` — read this session); KRD-08; precedent CU-162 karda lines 134/141 (W5 r1 ACCEPT — artifact + dossier read) |
| comparisons `>= <= < =` (229-238, 248-249, 260-262, 276-277) | KRD-15 sanctioned list ("comparisons") |
| `require["msg";cond];` (300) | fixture:4-5; authority 936-939 (read this session); KRD-07 |
| `0b` literal result (306) | authority 939-941 ("0b rejects and 1b becomes the required V3 Unit success" — read this session); KRD-17(b) |
| `tx[`validity;`from]` (300) | fixture:5; documented checked view, KRD-06/KRD-09 |
| `datum`marketOpen` bracketless right of infix (300) | fixture:5 `…>=datum`deadline` — same shape |
| `PlutusV3.spendingValidator[PoolDatumV1.PoolDatum; poolScoopLogic]` (314-317) | fixture:10-13; KRD-03(3) |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (320) | fixture:16; KRD-05 |

Multi-kernel shape (8 kernels + 1 policy + combinator + export): CU-088 karda (7
kernels, W4 r2 ACCEPT) is direct precedent. No cross-language leakage: no percent
comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no if/then/else, no dot
paths, no artifact-side `cast`/`constrTag` (KRD-04 — cast is library code per authority
930-935, read this session), no invented syntax (KRD-13). One locked layer throughout
(KRD-01). No fabricated imports (A7): the single import is the datum-module stand-in,
the campaign convention accepted since CU-110/CU-164.

## 4. Class 1 — Fidelity (PASS)

I walked the source endpoint by endpoint against the artifact with fresh eyes (line
numbers are pool.ak):

- **Spend / PoolScoop arm** — market-open fence :261 **rendered** with the correct
  strict direction (see §6); scooper authorization :243-255 rendered as `scooperSigns`
  (the `Some`-branch conjunction; the index pair is a fast path — the source's own
  comment :240-242 says the decision content is "the scooper has signed the
  transaction"; the `None`/`_ -> True` branch :254 recorded, KRD-07 — correct);
  everything else traceable to an accurate record line: settings fetch :88-89
  (settings.ak:88-101 — verified: head reference input, policy-id equality, NFT
  name/quantity pair equality, inline datum expect, cast), pool-output fetch :98-110/
  563-573, credential checks :117-118/295-303, count_orders :132, amortized ceiling
  division :137-140, pool_input_to_state :161 + process_orders :173-217, count
  reconciliation :221, fee identities :226-231/290-292, circulating-LP carry :288, mint
  reconciliation :236-237/577-599, pool value :269-282/603-681.
- **Spend / Manage arm** :305-333 — recorded (redeemers fold, `Withdraw(Script(…))`
  :313, index equality :317-324 — verified: `own_input_index` :322,
  `input_index == redeemer_pool_input` :324).
- **Mint endpoint** :337-556 — no entry registered (KRD-15(2)); decision cores as
  kernels: `entryMinted` (CreatePool expected mint :435-443 — ref(100)+nft(222) at 1,
  lp(333) at initial_lq, names from shared.ak CIP-68 block 215-240, verified prefixes
  000643b0/000de140/0014df10; the whole-transaction-mint equality nuance at :443 vs the
  scoop arm's own-policy filter at :586 — **accurate**, and recorded in LIMITATIONS
  line 85; MintLP :536-545 head-holds-1/mint-carries-0 — verified; BurnPool :551-553
  single −1 entry — verified), `sqrtInRange` (shared.ak:162-164 — read this session:
  `x * x <= self && ( x + 1 ) * ( x + 1 ) > self`, the unmerged-PR-#73 form, operand
  mapping exact), `feesInLegalRange` (shared.ak ~309-314 — read: `fees >= 0, fees <=
  10000`; applied at :493-498 and :841-842). All other CreatePool legs recorded with
  accurate cites (:359-361/684-692 ordering, :365-391 pool-id derivation, :406-422
  reserves and creation-fee/ada-sans-fees, :446-459 pool value, :464-479 metadata
  output, :489-499 datum record, :503-508 address/staking).
- **`else(_) { fail }`** :558-560 — recorded (header line 31-32).
- **manage validator** :703-871 — no entry (withdrawal purpose, KRD-15(2)); multisig
  leaf kernels verified against the aicone snapshot
  `repositories/SundaeSwap-finance/aicone/753436d6caea/lib/sundae/multisig.ak` (read
  this session): type 11-19 (seven leaves), `satisfied` 21-63, Signature `list.has`
  at 28, AllOf `list.all` 29-33, AnyOf `list.any` 34-38, AtLeast `required <=
  list.count` 39-43 (operand order preserved in `countSatisfies`), Before/After
  44-62 (validity-bound arms), Script `pairs.has_key(withdrawals, …)` — every cite
  exact. WithdrawFees legs enumerated: :741, :744-750, :758-760, :766-775, :777-785,
  :787-812. **UpdatePoolFees now fully recorded** (:841-842, :854-861, :864-867, and
  the F-1 datum carry :833-851 — §0). The round-1 asymmetry (WithdrawFees' analogous
  carry recorded, UpdatePoolFees' not) is closed.
- **Validator parameters** :52-53 — KRD-19(3) handling exact; no fabricated literals
  (KRD-12).
- **Datum module** — PoolDatum constrType tag 0, eight source fields in order
  (types/pool.ak:6-34 — read this session; `market_open` at line 26 exactly as cited,
  UNIX-millisecond Int); fixture-attested-only field types honestly recorded
  (LIMITATIONS line 81). Redeemers carry no policy (KRD-15(4)) — correct: every
  redeemer payload feeds unrendered legs only.

**No policy-bearing literal, branch, operator or state transition of the source is now
traceable to neither the artifact nor LIMITATIONS.md.** The one rendered leg is correct;
the dual-purpose/second-validator subjects are honestly recorded, purpose never swapped.

## 5. Class 4 — Honesty (PASS)

Every testable companion/header claim audited afresh; none false:

- Header structural line cites re-verified on the full source read: pool 51-561, spend
  55-335, mint 337-556, manage 703-871, withdraw-zero comment 700-702 (names the
  trick), WithdrawFees 723-815, UpdatePoolFees 817-869, else-fail 558-560,
  destructures 66-76/707-716, spent_output :79 (shared.ak:56-62 — verified), Script
  narrowings 83/118/733/796, expect-casts 348-349/570-571/731-732 (line 61 is the
  Option-unwrap, datum-presence boundary machinery — the loose grouping is
  substantively right) — **all correct**.
- `is_entirely_after` pin (header lines 80-91): **verified this session** — the
  WingRiders (017b4c25a9dd) and HarmonicLabs (9b10fa17dd0f) vendored
  `lib/aiken/interval.ak` copies are byte-identical (sha256 `d0801ebe…d9383` both) with
  the body exactly as the header states: `Finite(low)` + inclusive → `point < low`,
  exclusive → `point <= low`, `_ -> False`; the sundae `aiken.lock` entries pin
  `aiken-lang/stdlib … version = "v2"` — the header's claims are accurate, and
  LIMITATIONS line 89 honestly discloses the corpus-internal-vendored-copy limit.
- `sundae/multisig` provenance (LIMITATIONS line 89): the aicone snapshot exists;
  module path and `satisfied()` signature match pool.ak's import and call sites; the
  snapshot-dir-vs-lock-pin-string disclosure is accurate.
- Non-finite failure-mode deviation (LIMITATIONS line 83): matches the authority view
  semantics (rejects on access) vs the stdlib's `False` — same transaction verdict,
  recorded as a deviation. Honest.
- `allHold`'s empty-vector under-disclosure is the safe direction; `anyHold`'s
  empty-case claim matches `list.any` empty-False (multisig.ak:34-38 — read).
- Net acceptance relation stated per KRD-17 (header 322-329; LIMITATIONS 66): spending
  entry rejects every spend — strictly stronger than the source's spending endpoint;
  mint/manage deploy nothing — verified true of the artifact's code.
- Reviewer field `queued (a senior review is pending; you never self-accept)` — the
  correct queued-plus-prose form for an unaccepted artifact at this round (ask rule).
- VERIFICATION.md's karda gate data reproduced byte-identically by me (§2) — genuine,
  not fabricated. The lane's "ran no route check" note vs the recorded gate is the
  controller-owned gate-file convention (its pascard section carries a controller
  re-gate note); no finding.

## 6. Class 3 — Idiomaticity (PASS)

- Kernel naming is lowerCamelCase (`scooperSigns`, `keySigns`, `allHold`, `anyHold`,
  `countSatisfies`, `feesInLegalRange`, `entryMinted`, `sqrtInRange`) with short
  lowercase per-leg bindings (`inAuth`, `signed`, `ok`, `count`, `enough`, `loOk`,
  `hiOk`, `csTn` …) — KRD-11, matching the fixture/FC03 idiom exactly.
- The threshold/count kernels reproduce the FC03 canonical shape (`count:+/flags;
  enough:count>=2` — KRD-08) and the authority's LD-K1 fragment; `&/`/`+/` used only
  with explicit reductions (KRD-08); `require` + Boolean atom (KRD-07).
- F-2's internal inconsistency (kernel-recordable comparisons swept under "beyond the
  sanctioned views") is resolved by the prescribed reword; the header's
  inexpressibility claims now pin on the operand fetches, consistent with the
  relocated-operand device the kernels themselves embody.

## 7. Class 5 — License/provenance (PASS)

- Header carries all A1 keys with values I verified: unit-id, corpus-row CC-0043, repo,
  pin `be33466b7dbe0f8e6c0e0f46ff23737897f45835`, path `validators/pool.ak`, source
  sha256 (verified this session), base commit, date 2026-09-30, lane
  `w7-cu-0043-karda` (KRD-19(2) unit-based form), reviewer queued-plus-prose, purpose
  line with the full dual-purpose + second-validator disclosure.
- License: row record `unknown` (W7 user-ruling promotion, settled 2026-09-30, outside
  my scope per the ask); header carries `license: unknown` verbatim; SOURCE.md:11
  matches; `waves/W7-makeup-selection.md` confirms "empty record — promoted".
  Disclosure judged adequate per the ask (judge the DISCLOSURE, not the license
  question).
- Subject selection disclosed per KRD-15(2)/KRD-18; purpose never swapped (the artifact
  explicitly declines to register an entry for the mint endpoint because that would
  swap its purpose, header lines 34-49).

**Non-blocking controller notes (not rubric findings, carried from round 1, re-confirmed
this session):**

- **N-1 (license fact asymmetry):** the pinned tree's `aiken.toml:3` declares
  `license = "Apache-2.0"` while `.corpus-provenance.json` shows `"license_files": []`
  and the row record is `unknown` (all three read this session). Disclosed in the
  unit's LIMITATIONS only by the cardalog section; karda's own disclosure ("corpus
  license record is empty … carried verbatim") is accurate as far as it goes. Registry
  symmetry is controller-owned.
- **N-2 (unit posture divergence — reconciliation item per the ask):** SOURCE.md shows
  cabol declaring the MINTING boundary as subject while pascard/adabasic/karda render
  the spending entry with mint/manage as disclosed gaps. Each cell's individual
  disclosure is complete; the controller reconciles.
- **N-3 (revision collateral):** the LIMITATIONS.md r1→r2 diff also reworded the
  **cabol** section's lane-uncertainties paragraph (precedent attributions for
  SLICE-BYTES et al.). Outside the karda cell; flagged for the controller's
  unit-level record only.

## 8. Checks run (all mine, this session)

1. `shasum -a 256` artifact → `2d13799d…5d39` = ask pin.
2. `shasum -a 256` corpus `validators/pool.ak` → `ceaa909e…8d5a` = expected pin;
   **read in full**.
3. Read artifact in full (335 lines); SOURCE.md, LIMITATIONS.md, VERIFICATION.md in
   full; rubric, `sections/karda.md`, locked fixture in full.
4. `_build/install/default/bin/karda check <artifact>` from repo root → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (= recorded,
   byte-identical).
5. Same binary on the locked fixture → exit 1, identical diagnostic; fixture sha =
   style-guide pin.
6. Correction verification: `git show 0851e64b7:<artifact> | shasum -a 256` →
   `6d2b1503…4ddd` (= round-1 pin); full `diff` r1-bytes vs current → one comment-only
   hunk (lines 155-166); `diff` of LIMITATIONS.md r1 vs current → F-1 bullet + a
   cabol-section reword.
7. Verified against the corpus tree: `lib/types/pool.ak` (PoolDatum 6-34, 8 fields in
   order, `market_open` line 26; redeemers 37-96), `lib/types/settings.ak:88-101`,
   `lib/shared.ak` (spent_output 56-62, is_sqrt 162-164, CIP-68 name block ~215-240,
   fees_in_legal_range ~309-314), aicone `lib/sundae/multisig.ak` (type 11-19,
   satisfied 21-63, leaves 28/29-33/34-38/39-43/44-62).
8. Verified `is_entirely_after` in two vendored stdlib v2 copies (WingRiders
   017b4c25a9dd, HarmonicLabs 9b10fa17dd0f; interval.ak sha identical `d0801ebe…`) +
   sundae `aiken.lock` `version = "v2"`; a third corpus copy (butaneprotocol,
   different sha) is not a v2 copy and is irrelevant to the pin.
9. Verified `aiken.toml:3` Apache-2.0; `.corpus-provenance.json` `"license_files": []`;
   `waves/W7-makeup-selection.md` row 43.
10. Precedent verification by reading artifacts + their review dossiers: CU-088 karda
    (W4 r1 REVISE → **W4 r2 ACCEPT**; scalar `&` chains lines 192/208/225/244,
    ≥7-param lambdas), CU-162 karda (**W5 r1 ACCEPT**; `&/` lines 134/141), CU-110
    karda (W4 r1 REVISE → **W4 r2 ACCEPT**; identical
    `imports:`PlutusV3`PoolDatumV1;` + `PoolDatumV1.PoolDatum`).
11. Phase 8 authority ranges read: 865-905 (LD-K1/LD-K2/LD-K3) and 930-990 (cast,
    require/0b/1b, constrType datum-module form, checked views).

## 9. What I did NOT check

- No `dune build`/`make` (forbidden by the ask); I used only the prebuilt
  `_build/install/default/bin/karda`, as the ask directed. No other compiler route run.
- The four sibling cells of this unit (cabol/pascard/adabasic/cardalog) — out of scope
  beyond the purpose lines quoted in SOURCE.md and the N-2/N-3 reconciliation notes.
- Whether the corpus's vendored stdlib v2 copies are byte-identical to the exact
  content the sundae `aiken.lock` content-hash etag selects (the lock does not vendor
  the package; the artifact and LIMITATIONS disclose exactly this limit; the two v2
  copies agree with each other).
- `lib/calculation/process.ak` internals beyond the pool.ak call site :148-217 (the row
  pins `validators/pool.ak`; the whole leg is a recorded gap).
- Whether the aicone snapshot's `multisig.ak` is byte-identical to what sundae's lock
  would vendor (disclosed by the lane; path + signature + leaf semantics verified).
- Whether the `PoolDatumV1` product datum module resolves in a current module registry
  (the locked-fixture route rejects at line 1 before imports are reached; the identical
  import form is prior-wave accepted — CU-110 — and the header discloses the
  stand-in-convention and field-type limits; the datum-module gap is recorded,
  LIMITATIONS line 81).
- `contract_catalogue.jsonl` row fields beyond what the ask stated (taken as given;
  the header checked against them).
- No claim from SOURCE.md/LIMITATIONS.md/VERIFICATION.md was credited as proof; each
  was either re-verified above or is listed here as unverified.

## 10. Disposition

ACCEPT — recorded accepted-pending-route (a6_confirmed = true; route rejection
reproduced and logged, identical to the locked fixture's own rejection on the same
binary). FINAL per L-5: no further revise round. The controller records the verdict in
`review-log.jsonl` (A12) and sets the coverage row (A11); route re-verification happens
at the wave integration gate as usual.
