# REVIEW — CU-056-cardano-swaps × adabasic (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true; today's
`adabasic parse` route rejects the locked surface, reproduced below)
**Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction after
the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); reviewer is not
the author lane.
**Date:** 2026-09-28 (review session). **Campaign base commit:**
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. **Round:** W4 r1 (campaign plan T-21).
**Bias control:** the translator self-report is not in the repo and was not
requested or reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md were
assembled by the controller and were audited against reality — none of their
claims was credited as proof.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.abas`

---

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.abas`
   → `767a1875f6c1155beeffce766f204d5cbc7fc4645e322b65828a56e768b30542` — matches
   the ask's expected hash. PASS.
2. `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/fallen-icarus/cardano-swaps/5657d09c2f85/aiken/validators/two_way_swap.ak`
   → `f3e6965eb4817d44d2ba2055c4f5d5c4e7c5344f9fa22f5374b1edcbf553c9f8` — matches
   the corpus row's expected pin. Source read in full (303 lines). PASS.
3. Parse gate reproduced (the ask's exact command):
   `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.abas`
   → exit **1**, single diagnostic
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.abas:95:1: [ABAS-E2101] TARGET requires a dotted target name`
   — byte-identical to VERIFICATION.md's adabasic entry (exit 1, mechanical state
   `parse-rejected-route-prelock`, same first diagnostic line). Artifact line 95
   col 1 is `TARGET PlutusV3`, the locked spelling. PASS.
4. Locked-fixture baseline reproduced:
   `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit **1**, `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`
   — same diagnostic class at the same construct (`TARGET PlutusV3`, fixture
   line 2). Accepted CU-097 (W2) fails identically at its line 52
   (`CU-097-mesh-swap.abas:52:1`, same code). The artifact's rejection therefore
   stems from the locked TARGET spelling that the byte-locked fixture itself
   uses — A6 evidence, not a defect. PASS.
5. Helper-citation audit against the pinned snapshot
   (`…/cardano-swaps/5657d09c2f85/aiken/lib/cardano_swaps/`), every range the
   header/LIMITATIONS cite (details in §1): all exact. PASS.
6. Mechanical surface scan of the artifact: tabs (`awk '/\t/'`), non-ASCII
   (`LC_ALL=C grep -n '[^ -~]'`), trailing whitespace, statement-per-line,
   pre-lock/banned tokens on code lines (comments stripped) — all clean. PASS.
7. Single-VALIDATOR census: `grep -c '^VALIDATOR '` over all 100
   `examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` — zero files with
   more than one `VALIDATOR` (CU-056 itself: `VALIDATOR Swap` at :98 +
   `END VALIDATOR` at :124 only). PASS.
8. Phase 8 authority text extracted from
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   (LD-A3/LD-A4 quotes in §2). PASS.
9. License check: `…/5657d09c2f85/LICENSE.md` head is the Apache License
   Version 2.0 text — matches header `' license: Apache-2.0` and the W4
   selection table (`waves/W4-selection.md:67`). PASS.
10. Provenance commit: `git log --oneline -1 -- <artifact>` and `-- VERIFICATION.md`
    both → `7d4a1a0ee corpus-idiomatic: W4 wave authoring (T-19) — 18 units × 5
    languages, controller r1 gate passed`. PASS.
11. Line-length envelope: max line lengths computed for all 100 corpus `.abas`;
    7 accepted artifacts exceed 90 cols (max 137, CU-085). CU-056 max = 99
    (line 8, a comment). No numeric bound exists in any campaign doc. PASS.

## 1. Fidelity (blocking) — PASS

Source of record: `aiken/validators/two_way_swap.ak` at pin
`5657d09c2f85…`, read in full, sha256 verified (check 2). It declares two
validators:

- `swap_script` (spend, :18-198): `when redeemer is` over the four-variant
  `SwapRedeemer`. I verified `two_way_swap/types.ak:22-27` declares exactly
  `SpendWithMint, SpendWithStake, TakeAsset1, TakeAsset2` (no default arm —
  the match is total, so the artifact's "CASE ELSE is unreachable in the
  source" is true). Each arm first resolves the own input
  (`tx.find_input`, :27/:49/:91/:157) and decodes the typed datum with
  `expect Some(SwapDatum{…})` before any policy (:28, :50, :94-107, :160-173 —
  all four line citations verified). The artifact mirrors this as
  `DIM SwapOrder AS SwapDatum = Ctx.Datum` ahead of the dispatch
  (`.abas:102`), the same gate-hoisting CU-097/CU-017 use, with the rationale
  comment at `.abas:100-101`.
- SpendWithMint/SpendWithStake owe `staking_credential_approves(addr, wtdr,
  sigs)` and a beacon-execution leg. Verified in `common/utils.ak`: the helper
  spans :36-59 exactly (None → True at :45; inline `VerificationKey(skey) →
  list.has(extra_signatories, skey)` at :50; inline `Script(_) →
  pairs.has_key(withdrawals, cred)` at :53; `Some(Pointer{..}) → False` at
  :57) — the header's four-way description (`.abas:31-35`) is accurate.
  `has_beacon_script_minting_execution` at :71-76 (non-empty token dict under
  `beacon_id`) and `has_beacon_script_staking_execution` at :78-86
  (`pairs.has_key(withdrawals, Script(beacon_id))`) — both exact.
- TakeAsset1/TakeAsset2 owe `utils.valid_swap(…, taking_asset2 False/True)`
  (:110-128, :176-194 — verified, including the `False`/`True` final
  arguments). Function map of `two_way_swap/utils.ak` verified by grep:
  `get_upper_bound` :43-48 (returns the `Finite(x)` upper bound as
  `Some(x)`, else `None` — body read), `extract_ask_and_offer_quantity`
  :79-212, `valid_swap_output` :215-317, `beacon_destination_check` :322-396,
  `swap_output_value` :401-477, `valid_swap` :480+. Sub-citations read and
  exact: expiration fence `hereafter <= expir` at :517-522 with the
  `(Some(_), None) -> error` arm at :521; the mint/withdraw copy adds
  `expir % 60000 == 0` at :256-262; ada-deposit-only rule at :569-577
  (guarded by `offer_id == #"" || ask_id == #""`); price bound
  `offer_taken * price.numerator <= ask_given * price.denominator` at
  :582-585; ask-flux `ask_given >= 0` at :588-591. Every header claim about
  these legs (`.abas:41-57`) is line-accurate.
- `beacon_script(dapp_hash: ScriptHash)` (:200-303): `publish` accepts only
  `RegisterCredential{..}` and errors otherwise (:201-209 — verified);
  `mint` runs `beacon_destination_check` (:212-253 — verified); `withdraw`
  derives `policy_id` from a `Script` account credential, erroring otherwise
  (:291-294 — verified), then the same check (:296-301 — verified).

**Expressible-subset determination (the load-bearing fidelity question).** The
locked surface exposes exactly `Ctx.Signers` (LIST OF PaymentKeyHash),
`Ctx.ValidityStart` (lower bound), the typed datum, and bare-REDEEMER
selection (style guide ABA-08; LD-A3). I verified `SwapDatum`'s twelve fields
(`two_way_swap/types.ak:5-20`): all are `PolicyId`/`AssetName`/`Rational`/
`Option<OutputReference>`/`Option<Int>` — **no PaymentKeyHash field exists**,
so no datum-driven signer REQUIRE is statable (unlike CU-097, whose Cancel arm
had an initiator key). The source's spend legs read only the validity
**upper** bound (`get_upper_bound`, :43-48); the lower bound
(`Ctx.ValidityStart`) is never checked anywhere in `two_way_swap.ak` — I
confirmed by reading the file — so writing a time REQUIRE would fabricate
policy, and the artifact correctly refuses (header `.abas:65-67`, LIMITATIONS
line 49). Nothing else in the policy is reachable without input/output/value/
address/mint/withdrawal access (ABA-08) or iteration (ABA-13). Reject-all
with one `REJECT` per arm is therefore the correct ABA-22(b) rung — the exact
posture the style guide canonizes as DO via CU-017 (`.abas:48,57,63,65` in
that artifact) and that accepted CU-097/CU-116 use per-arm.

**Dual-validator recording judged (not the gap).** Only the spending leg is
rendered; `beacon_script`'s certifying/minting/rewarding purposes are
disclosed in the header (`.abas:71-82`) and LIMITATIONS (adabasic section,
line 45) with the reason (only `SPENDING CONTEXT` is sanctioned, ABA-20/LD-A3)
and with its policy content (beacon_destination_check's output-scan legs,
sha2_256 derivations, dapp_hash parameter) recorded rather than approximated.
The purpose is not swapped; the header purpose line names all four purposes
with the spending leg marked rendered. This is the CU-116 dual-purpose
pattern ("spending/minting (dual-purpose; rendered as spending)",
`CU-116…abas:8`) extended to four purposes. Net acceptance relation
("strictly stronger — accepts nothing; must not be deployed in the source's
place") is stated in the header (`.abas:89-92`) and LIMITATIONS (line 52) and
matches the artifact bytes: five arms, all `REJECT`, no `ACCEPT` anywhere.

No missing, altered, or inverted policy-bearing literal, branch, or operator
beyond the recorded gaps. PASS.

## 2. Surface legality (blocking) — PASS

Complete inventory of code forms in the artifact (comments stripped, check 6)
and their sanctions:

| Form (artifact line) | Sanction |
|---|---|
| `CONTRACT FamilyCardanoSwaps` (:94) | fixture `family_vesting_claim.abas:1` |
| `TARGET PlutusV3` (:95) | fixture `:2` (ABA-03; pre-lock dotted spelling correctly avoided) |
| `USES SwapDatumV1` (:96) | fixture `:3`; one module per line (LD-A3) |
| `VALIDATOR Swap` (:98) | fixture `:5` |
| `SPENDING CONTEXT Ctx` (:99) | fixture `:6` (ABA-04) |
| `DIM SwapOrder AS SwapDatum = Ctx.Datum` (:102) | fixture `:7` (ABA-07); same USES-module/type pairing as CU-097 (`USES SwapDatumV1` / `AS SwapDatum`) |
| `SELECT CASE REDEEMER` (:105) | LD-A4 supplemental example, verbatim keyword sequence |
| `CASE <Variant>` (:106,110,114,117) | LD-A4 (`CASE Claim`/`CASE Refund`) |
| `REJECT "…"` (:109,113,116,119,122) | LD-A4 (`REJECT "refund is unavailable"`); ABA-06 |
| `CASE ELSE` (:120) | LD-A4 ("SELECT CASE keeps an explicit CASE ELSE when totality requires it") |
| `END SELECT`/`END VALIDATOR`/`END CONTRACT` (:123-125) | LD-A4 / fixture `:14-15` |

Authority text extracted verbatim this session (check 8): "SELECT CASE
REDEEMER CASE Claim ACCEPT CASE Refund REJECT \"refund is unavailable\" CASE
ELSE REJECT \"unsupported redeemer\" END SELECT", "SELECT CASE keeps an
explicit CASE ELSE when totality requires it", "AdaBasic comments start with
apostrophe or REM; the CABOL `*>` marker is rejected", "The grammar accepts
one module name per line". No invented syntax: the scan found no `WITH`,
`MATCH`/`WHEN`, `CONST`, `TRANSACTION_*`, `FOR EACH`/`WHILE`/`DO`, `IF…
THEN`, `Cardano.PlutusV3`, `*>`/`{…}`/`(*…*)`/`%`/`//` on any code line — the
pre-lock minting shell of FC04
(`examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas:1-13`,
read this session) is fully avoided; no mint form is composed with the V3
pragma (there are no mint forms at all — MINTING/CERTIFYING/REWARDING appear
only inside provenance comments). No cross-language leakage. Route behavior
was not used as the legality test: the artifact's parse rejection is the
pre-lock route rejecting the locked `TARGET PlutusV3` spelling — the same
rejection the locked fixture itself suffers at its line 2 (check 4). PASS.

## 3. Idiomaticity (quality) — PASS

The artifact reads like the campaign's established idiom for this posture,
which is the locked fixture's skeleton plus the LD-A4 dispatch:

- CU-017 (pilot, ABA-22's canonized reject-all ladder): identical shape —
  DIM before dispatch with the same decode-gate rationale comment, one REJECT
  per arm, `CASE ELSE` → `REJECT "unsupported redeemer"` (that artifact's
  :35-66; CU-056's :102-123). CU-056's arm messages follow the same
  "…cannot be verified" wording family (CU-097:67, CU-116:68).
- CU-097 (accepted W2): same `USES SwapDatumV1`/`AS SwapDatum` stand-in
  pairing, same DIM-before-SELECT layout, same CASE-ELSE totality comment
  ("Unreachable in the source; kept for explicit totality" — CU-097:77,
  CU-056:121), same indented per-arm rationale comments.
- CU-116 (accepted W3): same multi-purpose header wording pattern and the
  single-spending-validator shell for a multi-purpose source.
- Naming per ABA-17: `FamilyCardanoSwaps` = Family + unit + phrase; validator
  `Swap` (CU-097 also names its validator `Swap`); `Ctx`; PascalCase typed
  local `SwapOrder`; uppercase keywords. Layout: apostrophe comments only,
  one statement per line, four-space indent per level, no tabs (check 6).
- Line lengths: max 99 at line 8 (the `purpose:` provenance comment). Within
  the campaign's accepted envelope — 7 accepted `.abas` exceed 90 columns
  (CU-085 max 137, CU-225 118, CU-094 98); CU-009/CU-116/CU-017 sit at 81-84;
  no numeric limit is stated in the style guide or campaign docs (grep, no
  hits). See advisory F-2.

No non-idiomatic-but-legal construct found. PASS.

## 4. Honesty (blocking) — PASS

Every testable claim in the adabasic sections of the companions was audited:

- LIMITATIONS adabasic lines 45-53: each gap claim verified against the
  source, the style guide's ABA-08/13/16/20/22/24 rules, and the corpus
  snapshot (§1 above). The expressibility claims are accurate — no context
  field for address/mint/withdrawals exists (ABA-08 table + LD-A3), no loop
  (ABA-13), no arithmetic/crypto/bytestring spelling (ABA-20 table: value,
  crypto, boolean-combination, constant-literal rows), no upper-bound
  validity access (LD-A3 names the full interval but fixes no spelling;
  `Ctx.ValidityStart` is the lower bound).
- "Net acceptance relation: strictly stronger — this artifact accepts
  nothing … not deployable in the source's place" (line 52, header :89-92):
  matches the bytes — all five arms REJECT; no ACCEPT. Direction correct
  (empty acceptance set ⊂ source's acceptance set).
- "CASE ELSE … unreachable in the source … per ABA-12 and CU-097 precedent"
  (line 53): verified — four-variant total match (types.ak:22-27), ABA-12
  sanctions it, CU-097:76-78 is the precedent.
- "Parse route not run (prohibited for this lane); conformance checks were
  text-level only (header token order, banned-token scan, structure
  keywords, line lengths), all passed" (line 54): I re-ran all four
  equivalent checks (checks 6, 11; header order matches CU-009/CU-116
  key-for-key) — they pass against reality. The lane-process claim itself
  (what the lane ran at authoring time) is not post-hoc verifiable and is
  consistent with the controller-run VERIFICATION.md gate.
- "84/84 prior artifacts are single-VALIDATOR" (line 56, lane
  uncertainties): verified mechanically — zero of the 100 current `.abas`
  files contain more than one `VALIDATOR` entry (check 7), so the claim
  holds for any prior point of the campaign.
- "No sibling-language CU-056 artifact exists yet" (line 56): an
  authoring-time observation in the controller-assembled self-report; all
  four siblings exist now and landed in the same W4 commit (check 10). Not a
  fidelity claim about the artifact; not contradicted by anything I found.
- VERIFICATION.md adabasic entry: reproduced exactly — same binary path
  (`_build/install/default/bin/adabasic`), exit 1, mechanical state
  `parse-rejected-route-prelock`, byte-identical first diagnostic (check 3).
  The file's own note that `dune exec adabasic -- parse` was executed via
  the `_build` binary is disclosed in place. The preamble's state law
  matches the style guide's verification protocol and rubric §5.
- SOURCE.md adabasic section: artifact path, purpose-header string,
  provenance-verified flag — all consistent with the artifact header and my
  hash checks. The "Category / wave: … W2" label is addressed under F-1
  (non-blocking).

No overstated fidelity, no missing limitation, no fabricated verification
data. PASS.

## 5. License/provenance (blocking) — PASS

Artifact header (`.abas:1-12`) carries every required field, all verified:
`unit-id: CU-056-cardano-swaps` (matches directory and filename);
`corpus-row: CC-0056` (matches `waves/W4-selection.md:67`, row 56);
`source-repo: fallen-icarus/cardano-swaps` and
`source-commit: 5657d09c2f85…` (matches the snapshot path segment);
`source-path: aiken/validators/two_way_swap.ak` (file exists at the pin);
`source-sha256: f3e6965e…` (verified by shasum, check 2);
`license: Apache-2.0` (verified against the repo's `LICENSE.md`, check 9 —
and Apache-2.0 needs no user decision under A8); `purpose` multi-purpose
line honestly scoped; `base-commit: 2c2700dcc…` (matches the campaign
surface-baseline pin); `date: 2026-09-28` (W4 authoring window, commit
`7d4a1a0ee`); `lane: w4-cu-0056-adabasic` (unit-based lane id, same
`w<N>-cu-<NNN>-adabasic` convention as accepted CU-009/CU-116);
`reviewer: queued` — correct for a round-1 artifact not previously reviewed
(ABA-24(1): only the controller fills it after ACCEPT). Header key set and
order match accepted CU-009/CU-116 key-for-key. PASS.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md records, for adabasic: the command (with its `_build`
execution path disclosed), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced
the run with the ask's exact command from the repo root (check 3): exit 1,
identical diagnostic at `:95:1` — line 95 is `TARGET PlutusV3`. The locked
fixture itself fails the same way at its `TARGET PlutusV3` (check 4), as
does accepted CU-097; the diagnostic is therefore the documented pre-lock
rejection of the locked spelling (style guide: "At the campaign base
`2c2700dcc` this route rejects the locked fixture"). VERIFICATION.md's
preamble correctly states the A5/A6 state law. PASS.

**A6 determination: CONFIRMED** — (a) every locked-surface form the artifact
uses is fixture- or LD-A4-sanctioned (§2 table), and (b) the parse failure is
reproduced and logged (check 3; VERIFICATION.md matches byte-for-byte).

---

## Findings

Blocking findings: **none**. Two non-blocking advisories:

- **F-1 (non-blocking, advisory; no rubric class triggered):** SOURCE.md:5
  reads "Category / wave: DeFi / exchange / W2" while SOURCE.md:14 reads
  "Wave W4 (T-19 selection…)". Not an error in the artifact: the W4 selection
  itself documents CU-056 as a W2-tagged catalogue row slid to W4 per its
  "borderline W4" row note (`waves/W4-selection.md:31-34`, table row at :67),
  and the artifact header is unambiguous (`lane: w4-cu-0056-adabasic`). The
  controller may want to reconcile the two labels in SOURCE.md for future
  readers; nothing in the artifact or the rubric requires a change.
- **F-2 (non-blocking, advisory; class 3):** artifact line 8 (the `purpose:`
  provenance comment) is 99 columns, above the 81-84 col envelope of the
  closest precedents (CU-009/CU-116/CU-017) though inside the campaign's
  accepted envelope (7 accepted artifacts exceed 90; max 137) and under no
  stated numeric rule. Cosmetic only; no rewrite required for acceptance.

## What I did NOT check

- The four sibling-language artifacts of this unit (.cabol/.pascard/.karda/
  .clog) and their LIMITATIONS/VERIFICATION sections — out of scope for this
  per-artifact review; their sections were read only as context.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) were neither read nor touched;
  corpus-row data was taken from the ask and cross-checked against the corpus
  snapshot and `waves/W4-selection.md` instead.
- No `dune build` / `make` was run (prohibited by the ask); the existing
  `_build/install/default/bin/adabasic` binary (symlink dated Sep 28 17:32)
  was used as-is and produced the recorded diagnostic, so no staleness
  finding arises.
- The lane's authoring-time process claims (that it ran the text-level
  checks and no parser) are not post-hoc verifiable; I verified their
  conclusions instead (checks 6, 11).
- The controller's "90/90 provenance_ok" claim (ledger-side) was not
  verified; this unit's provenance was independently re-verified by hash
  (checks 1, 2, 9, 10).
- Corpus code was never executed; all corpus interaction was static reads
  and hashes.
- The corpus snapshot's helper modules (common/utils.ak, two_way_swap/
  {types,utils}.ak) were read at the pinned checkout; whether they are
  separately pinned corpus rows was not assessed (not needed for this
  review's citations, which I verified directly).

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction (fourth
substitution, CLAUDE.md). Senior reviewer for W4 round 1, campaign plan T-21;
not the author lane. All checks above were executed in this session; nothing
in this dossier is taken from the translator's self-report.
