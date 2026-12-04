# W7 L-5 escalation confirmation — CU-043-sundaeswap-v3-contracts × cabol (r2 R2-F1 fix)

- verdict: **REVISE** — records-only correction required (finding C-F1 below). The
  controller-applied **code** fix is present exactly as the r2 dossier prescribed,
  complete at every named site, and verified correct against the pinned source and
  the re-derived counterexample; the gate and coverage row are consistent with the
  final bytes. But the same edit introduced one **new false records claim** in the
  net-relation block (a reserve leg attributed to BurnPool, which has none), the
  same defect class r2 itself convicted as R2-F2 (class 4). Not REJECT: every
  testable claim in the fix's evidence trail is genuine and was reproduced here.
- date: 2026-10-02
- reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — fourth-substitution review provider (CLAUDE.md 2026-09-28
  entry); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; task W7
  L-5 escalation confirmation (W4 CU-130-karda precedent form).
- scope: sole blocking r2 finding R2-F1 (class 1, dossier
  `reviews/w7-r2/CU-043-sundaeswap-v3-contracts-cabol/REVIEW.md` §2 R2-F1, with
  R2-F2 folded into its exact correction), applied by the controller in commit
  `6d6014306` ("campaign(w7): r2 FINAL 27 ACCEPT / 4 escalated — escalations
  applied, confirmations queued", 2026-10-02), which its message names as
  "CU-043 cabol A-reserve leg (ada-branch has no A-slot; sans-fee compare rejected
  all ada-pair CreatePools)". Verified on the FINAL bytes (sha256
  `1a949e0f978b05479bd618e4b195892358d11b9683b3edcfa4847a16392362db`, computed
  this session, matching the coverage row), not on the controller's description.
- hard-law compliance: the artifact, source tree, ledger and campaign files were
  read/hashed only; the only mechanical execution was the named parse gate on the
  installed binary (no dune build, no make, no corpus-code execution); no git
  writes; this dossier (REVIEW.md + SHA256SUMS) is my only write.

## Evidence item 1 — the fix is present exactly as described (all named sites)

Fix site 1, the comparison line,
`examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol:913-918`
(final bytes read this session):

```
CALL "sum-output-value-at-script"
   USING CURRENT-POLICY-ID WS-A-POL WS-A-NAME
      RETURNING WS-A-OUT
IF WS-A-OUT IS NOT EQUAL TO WS-A-AMT
   REJECT BECAUSE "POOL RESERVE A IS WRONG"
END-IF
```

This is the reviewer's exact correction ("compare against the raw reserve —
`IF WS-A-OUT IS NOT EQUAL TO WS-A-AMT`") — the r2 dossier's §2 R2-F1 "Exact
correction" paragraph, applied verbatim. The probe call at `:913-915` is
token-for-token identical to the call that produces `WS-A-AMT` at `:810-812`
(same `CALL "sum-output-value-at-script" USING CURRENT-POLICY-ID WS-A-POL
WS-A-NAME`, same argument order), which is what makes the corrected check
trivially consistent in both branches, mirroring the source's a-slot (item 2).

Fix site 2, the banner phrasing, `.cabol:186-189` now reads "pooled funds
(445-459 via has_expected_pool_value 603-681): the raw A reserve (the source's
CreatePool ada branch has no A-quantity slot; its a-slot reads are
self-referential), the B reserve, …". The controller additionally corrected the
second prose site the r2 bytes carried, the procedure comment at
`.cabol:877-882` ("holds the raw A reserve (…), the B reserve, …") — one site
more than the reviewer's minimum (:186-188); verified accurate (item 2).

Fix site 3, the net-relation sentence's CreatePool clause, `.cabol:278` now
reads "CreatePool is / exact on the non-ada reserve leg (the ada branch folds
every ada-policy asset into the lovelace slot, so the a-slot comparison is
trivial/self-referential there) and exact on the ordering, …". This removes the
r2 "exact on the … reserve … legs" over-claim R2-F2 convicted. Post-fix, the
retained bare "reserve" item in the CreatePool enumeration (`:279`) is accurate:
both rendered reserve legs (A `:913-918`, B `:919-924`) are verdict-equivalent
trivial checks exactly as the source's a-slot/b-slot comparisons are (item 2),
so CreatePool is acceptance-exact on the reserve legs it renders.

Fix site 4, LIMITATIONS.md `:9-13` (cabol section, read on final bytes): the new
entry states the source's ada branch has no A-quantity slot (pool.ak:616-647
folds every ada-policy asset into the lovelace slot; pool_quantity_a feeds only
the expected-lovelace sum and the zero-LP expect, both spelled separately), that
the artifact's A-quantity comparison now reads the raw reserve (WS-A-AMT),
trivially consistent in both branches, and that the earlier sans-fee comparison
would have rejected every ada-pair CreatePool with positive initial protocol
fees, citing r2 dossier R2-F1. Verified accurate against the source (item 2).

Change-set confinement: `git diff 0a6db8879 6d6014306 -- <unit dir>` shows the
commit changed exactly four hunks in the `.cabol` (banner `:187`, net-relation
`:276`+`:278`, procedure comment `:879`, comparison `:916`) and one hunk in
LIMITATIONS.md — no unrelated edits, line count preserved (1028 lines, counted
this session), so the parse diagnostic location is unshifted (item 4).

## Evidence item 2 — the fix is CORRECT against the pinned source (re-derived, not taken on trust)

Source pin re-verified: `shasum -a 256` on
`…/repositories/SundaeSwap-finance/sundae-contracts/be33466b7dbe/validators/pool.ak`
(pinned commit tree of SOURCE.md's `be33466b7dbe0f8e6c0e0f46ff23737897f45835`)
→ `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a`, 871 lines —
both match the r2 dossier's and SOURCE.md's pins. The file is outside this repo;
read/hash only, never executed.

R2-F1's premise re-derived from those bytes:

- The CreatePool call site passes `coin_a_amt_sans_protocol_fees` as
  `pool_quantity_a` (`pool.ak:453`, computed at `:417-422`: `coin_a_amt −
  protocol_fees` iff `asset_a.1st` is empty, else `coin_a_amt`), where
  `coin_a_amt = assets.quantity_of(pool_output.value, asset_a.1st, asset_a.2nd)`
  (`:406-407`) — a self-read of the same pool output.
- The ada branch (`pool_policy_a == ada_policy_id`, `pool.ak:618-647`) folds
  `assets.flatten(output_value)` into the 4-tuple `(token_count, lovelace,
  token_b, nft_count)`: every asset whose policy equals `pool_policy_a` lands in
  the **lovelace** slot (`:626-627`), B in the third (`:628-629`), anything else
  must be the pool NFT (`:631-632`). **There is no A-quantity slot in this
  branch.** `pool_quantity_a` feeds exactly two constraints: the expected
  lovelace `final_protocol_fees + pool_quantity_a` (`:643`) and the zero-LP
  `expect pool_quantity_a == 0` (`:639`) — both of which the artifact already
  spells separately and correctly (`WS-EXPECTED-LOVELACE` at
  `.cabol:898-905` mirroring `:638-644`; zero-LP `WS-A-SANS == 0` /
  `WS-B-AMT == 0` at `:889-897` mirroring `:638-641`/`672-675`).
- The non-ada branch (`:648-681`) does have an a-slot (`:660-661` fold,
  `:677` expected `pool_quantity_a`) — but there `pool_quantity_a ==
  coin_a_amt` (`:420-422`), the same self-read of the same output, so the
  source's a-slot constraint is trivially consistent. The artifact's corrected
  check `WS-A-OUT == WS-A-AMT` reproduces exactly this triviality: two
  textually identical calls over the same census-pinned output (deterministic
  walker — `src/cps/transform_v3_helpers.ml:4094-4132`, outputs filtered by
  Script-credential hash, amount summed by `value_of_asset_lookup` on
  (policy, name) over the unmap'd value; dispatch `src/cps/transform.ml:3625`)
  yield identical results, in both the ada and non-ada branches.
- Hence the pre-fix comparison (`IF WS-A-OUT IS NOT EQUAL TO WS-A-SANS`, r2
  bytes; `WS-A-SANS = WS-A-AMT − WS-INIT-FEES` when `WS-A-POL-LEN == 0`,
  `.cabol:821-826` mirroring `:417-422`) reduced to `WS-INIT-FEES == 0` on
  every ada-pair CreatePool — R2-F1's conviction is correct, and the applied
  correction is the source-faithful one.

## Evidence item 3 — the worked counterexample re-derived on the fixed bytes

Setup (the ask's): A = ada (empty policy), pool output = 10 ADA (10,000,000
lovelace) + 5,000 B + 1 pool NFT; datum `protocol_fees = 2,000,000`;
`pool_creation_fee = 1,000,000`; `initial_lq = 200,000` (200,000² =
4.0×10¹⁰ = 8,000,000 × 5,000 exactly, so `is_sqrt` holds — `pool.ak:430-432`).

- Source: creation fee 2,000,000 ≥ 1,000,000 (`:412-413`) ✓; ada branch actual
  fold = `(3, 10,000,000, 5,000, 1)` (`:619-635`), expected = `(3,
  final_protocol_fees + pool_quantity_a, pool_quantity_b, 1)` = `(3,
  2,000,000 + 8,000,000, 5,000, 1)` = `(3, 10,000,000, 5,000, 1)` (`:643`) →
  **accepts**.
- Fixed artifact, leg by leg: fee leg `WS-INIT-FEES(2M) ≥ WS-CREATE-FEE(1M)`
  (`.cabol:802`) ✓; LP leg `WS-PRODUCT = 8,000,000 × 5,000 = 4.0×10¹⁰`,
  `200,000² ≤ product < 200,001²` (`:836-845`) ✓; zero-LP branch not taken
  (`WS-INIT-LQ ≠ 0`); expected lovelace `WS-INIT-FEES + WS-A-SANS =
  2,000,000 + 8,000,000 = 10,000,000 == WS-LOVELACE` (`:898-911`) ✓; A leg
  **`WS-A-OUT(10,000,000) == WS-A-AMT(10,000,000)`** (`:913-918`) ✓; B leg
  `5,000 == 5,000` (`:919-924`) ✓; NFT `1` (`:925-930`) ✓ → the pooled-funds
  leg **now accepts**, matching the source.
- Pre-fix bytes on the same input: `WS-A-OUT(10,000,000) ≠ WS-A-SANS(8,000,000)`
  → REJECT "POOL RESERVE A IS WRONG" — the defect, reproduced statically. The
  fix resolves exactly the counterexample the r2 dossier and the ask name.

## Evidence item 4 — no new code defect; surface/records stance unchanged

- No new variable or form: `WS-A-AMT` (declared `:407`) and `WS-A-OUT`
  (declared `:429`) are pre-existing `PIC S9(18) USAGE COMP-5` items; the edit
  changed one IF operand only. `grep -n 'WS-A-AMT\|WS-A-OUT'` over the final
  bytes confirms no other use changed.
- No stale wording left behind: `grep -n -i 'sans'` over the final `.cabol`
  returns only the variable itself in its source-faithful uses — the fee
  subtraction (`:823`/`:825` ↔ `pool.ak:417-422`), the is_sqrt product
  (`:836` ↔ `:430-432`), the zero-LP expect (`:890` ↔ `:639`) and the
  expected-lovelace fold (`:902` ↔ `:643`). All four are the correct consumers
  of the sans-fee quantity; none is a stale prose claim.

## Evidence item 5 — mechanical gate reproduced; coverage row consistent

- Gate command run this session from the repo root:
  `_build/install/default/bin/cabol parse
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.cabol`
  → **exit 1**, first diagnostic
  `error: [CABOL-SYNTAX-ERROR] …CU-043-sundaeswap-v3-contracts.cabol:451:36`
  (`Unknown keyword '0'` on the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
  line). The cell's coverage record says `parse-rejected-route-prelock` /
  `parse_exit: 1`, so the nonzero exit is the expected A6 evidence, not a
  defect — and the diagnostic is byte-identical to the coverage row's
  diagnostic field (line 451 unshifted, per item 1's line-count preservation).
- Coverage row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, cabol row
  of CU-043, read this session): `artifact_sha256` =
  `1a949e0f978b05479bd618e4b195892358d11b9683b3edcfa4847a16392362db` == the
  on-disk final bytes (computed this session); `baseline_pin` ==
  `2c2700dcc…` == the campaign base; `controller_fix` accurately describes the
  applied fix (A-reserve comparison corrected to the raw reserve per the r2
  dossier's exact correction; banner + net-relation + LIMITATIONS corrected in
  the same edit); `state: revise-needed` / review "REVISE (W7 r2 FINAL) — L-5
  escalation to controller" correctly not self-flipped to accepted. The row is
  consistent with the bytes on all three fields the ask names (sha256,
  controller_fix, parse state).

## Finding C-F1 (class 4 — records accuracy; the reason for REVISE) — the fix's net-relation edit inserted a false BurnPool claim

`.cabol:276` (final bytes, read this session) now reads:

> `subject, MintLP is exact; BurnPool is exact on the non-ada reserve leg (the ada branch folds every ada-policy asset into the lovelace slot, so the a-slot comparison is trivial/self-referential there) and exact on the named`

The pre-fix clause (verified via
`git show 0a6db8879:…/CU-043-sundaeswap-v3-contracts.cabol`, lines 275-279) was
simply `BurnPool is exact on the named / mint entry and weaker on other entries`
— accurate. The controller's edit inserted the reserve-leg parenthetical into
the **BurnPool** clause as well as the intended CreatePool clause (a collateral
copy-paste: the same parenthetical appears verbatim on both `:276` and `:278`).
But **BurnPool has no reserve leg**: the source's BurnPool arm
(`pool.ak:547-554`) checks only `transaction.mint == expected_mint` (exactly −1
of the pool NFT); `has_expected_pool_value` is called at exactly two sites in
the file — `pool.ak:270` (spend validator, the dropped subject) and `:447`
(the CreatePool arm) — never from BurnPool; and the artifact's own BurnPool
descriptions (`:112` "BurnPool (547-554): the mint of (own, nft_name) must
be…", `:555`) likewise render only the mint check. The sentence's own scope is
"on the minting subject" (`:275-276`), so no broader reading rescues it: the
clause attributes a nonexistent comparison to BurnPool and attaches the
ada-fold parenthetical (about `has_expected_pool_value`) where it is
nonsensical. This is a new false net-relation claim introduced by the fix —
the same defect class the r2 round itself convicted (R2-F2, class 4,
revise-grade), not disclosed anywhere (the new LIMITATIONS entry covers only
the A-reserve correction, correctly).

Not REJECT: the code fix, the LIMITATIONS entry, the banner and the CreatePool
clause are all correct; the gate, hashes and coverage row are genuine and were
reproduced here; the false clause is the record of a copy-paste slip, not
fabricated evidence.

**Exact correction (comment-only, one line, no code change):** restore
`.cabol:276` to the pre-fix text `* subject, MintLP is exact; BurnPool is exact
on the named` (i.e. delete the inserted "the non-ada reserve leg (the ada
branch folds every ada-policy asset into the lovelace slot, so the a-slot
comparison is trivial/self-referential there) and " from the BurnPool clause
only). Line count and the `:451:36` diagnostic are unaffected (in-line
comment edit); the CreatePool clause at `:278` stays as corrected. No other
site needs touching — items 1-5 above verified every other site of the fix
correct and complete.

## Non-defect observations (recorded, no action required for this verdict)

- `VERIFICATION.md:11` still records the r1-era diagnostic `:443:36` while the
  current bytes (r2 and post-fix) gate at `:451:36`; the current, honest re-gate
  lives in the coverage row's diagnostic field. This staleness predates the
  controller fix (r2 §3 already noted the re-gate matched the then-current
  bytes via the coverage row) and the fix did not touch VERIFICATION.md; the
  ask's records check names the coverage row, which is consistent. Flagged for
  the controller's next records pass only.
- The banner's compressed "its a-slot reads are self-referential" (`:187`,
  `:879`) is accurate as read in context (the non-ada a-slot is the self-read;
  the ada branch has none).

## Checks run this session (commands)

1. `shasum -a 256` on the final `.cabol`, `LIMITATIONS.md`, the pinned
   `validators/pool.ak` and sibling lib files — artifact `1a949e0f…`, source
   `ceaa909e…` (pins matched; item 2, item 5).
2. `_build/install/default/bin/cabol parse <absolute artifact path>` from the
   repo root → exit 1, `[CABOL-SYNTAX-ERROR] …:451:36` (item 5).
3. Full reads: the artifact's fix-relevant regions (`:180-300`, `:780-944`) and
   grep sweeps (`sans`, `WS-A-AMT\|WS-A-OUT`, `burnpool`), LIMITATIONS.md cabol
   section, VERIFICATION.md, SOURCE.md, the r2 dossier REVIEW.md, the coverage
   row, `pool.ak:340-700`, `src/cps/transform_v3_helpers.ml:4090-4149`,
   `src/cps/transform.ml:3625` dispatch row.
4. `git diff 0a6db8879 6d6014306 -- <unit dir>` (fix change-set) and
   `git show 0a6db8879:<artifact>` lines 275-279 (pre-fix net-relation text);
   git used read-only.

## What I did NOT check

- I did not compile or execute the artifact (dune build/make forbidden by the
  ask; the route is pre-lock). C-F1 and the counterexample were established
  statically against the pinned source, the artifact bytes and the walker's
  emitted-term structure.
- I did not re-review the artifact's unrelated legs (they carry r2's ACCEPT-side
  verification; my scope is the one controller-applied fix).
- I did not verify the other three L-5 escalation cells of commit `6d6014306`
  (each has its own confirmation).
- I did not execute the corpus source tree (read/hash only, per the ask).
