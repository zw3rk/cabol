# REVIEW (W7 round 1) — CU-045-minswap-stableswap x pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**.

Reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
(CLAUDE.md), after the Kimi allowance was exhausted. Review date 2026-09-30 (dossier
identity per the ask; session date 2026-10-02). Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 1 (campaign plan T-21).
The route accepts this artifact (exit 0, reproduced below), so this is a straight
accept, not accepted-pending-route.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.pascard`
Corpus source of record: `repositories/minswap/minswap-stableswap/0f093d57f158/validators/pool_validator.ak`
(read in full, 1199 lines).

---

## Digest verification (run this session)

```
$ shasum -a 256 <artifact> <corpus source>
89504ea5861a511fbc8282f54e9caa3080d32da5fbb4a4bb268aed23cd9168c6  .../CU-045-minswap-stableswap.pascard
3ca2f971829a569cf4a938fb8ea999433083ba910cbfd957d1c1979a127715dc  .../0f093d57f158/validators/pool_validator.ak
```

Both match the expected digests in the ask and in `units.jsonl` of record. The coverage
row's `artifact_sha256` (`89504ea5…`) matches the final on-disk bytes — the post-fix
digest was honestly re-taken.

## Class 1 — Fidelity (blocking): PASS

The source is Minswap's Curve-style stableswap pool: one parameterized spending
validator dispatching three redeemers (ApplyPool / WithdrawAdminFee /
UpdateAmpOrStakeCredential, `pool_validator.ak:29-58`) into ~1150 lines of order
folding, stableswap Newton-solver arithmetic, value/address/datum algebra and license
and admin token gates. On this surface the entire per-branch policy is below the
expressive subset; the artifact is the recorded fail-closed translation of the
expressible skeleton. Verified leg by leg:

- **Purpose preserved (A9):** source `expect Spend(pool_ref)` at `pool_validator.ak:27`
  (read this session) → header `purpose: spending` + clause `purpose spending`
  (artifact:9,146). Not swapped; single-purpose source.
- **Redeemer ABI exact (PAS-18):** source constructor order ApplyPool /
  WithdrawAdminFee / UpdateAmpOrStakeCredential (`lib/stableswap/types.ak:52-56`,
  read this session) and wire indices 0/1/2 — I extracted the
  `stableswap/types/PoolRedeemer` definition from the pinned `plutus.json` myself:
  `"title": "ApplyPool", "index": 0`, `"title": "WithdrawAdminFee", "index": 1` (and
  UpdateAmpOrStakeCredential follows at 2). The declared
  `type PoolRedeemer = (ApplyPool, WithdrawAdminFee, UpdateAmpOrStakeCredential);`
  (artifact:148) binds 0/1/2 in order — no constructor dropped, no shift. The header's
  exact claim to this effect (artifact:43-46) is accurate.
- **Every inexpressible leg is recorded** in LIMITATIONS.md (pascard section,
  :30-44) and/or the header prose (artifact:50-141), with accurate line citations I
  spot-verified against the pinned checkout: redeemer payloads have no operand channel
  (PAS-15(3)/PAS-13); the apply_orders fold and OrderDatum decode
  (`pool_validator.ak:454-616` ✓); the stableswap math over
  `pool_utils.ak` get_d(:29)/get_d_mem(:40)/get_y(:61)/get_y_d(:108) ✓ (header cites
  the covering range :4-140); value algebra incl. `check_pool_value` (:1171-1189 ✓)
  and mint==LP-delta (:241-255 ✓); the license fence (:151-165 ✓,
  `find_license_deadline` :1191-1198 ✓, `bytearray_to_int` at `utils.ak:36` ✓);
  address/credential comparisons (:95-116, :166-178, :374-382 ✓);
  `dict.size(redeemers)==1` at :310 and :412 ✓ (both read); datum continuation checks
  incl. `must_find_script_datum` at `utils.ak:382` ✓; PoolDatum/OrderDatum undeclared
  (field types `List<Int>`/`ValidatorHash`/`Address`/`Option`/variant are undeclarable
  per PAS-04/PAS-15(3)/(8)/(10) — types.ak:31-38 and :45-50 read, field lists match
  the header's ABI statement exactly); the ten PoolParams fields undeclared
  (types.ak:58-69 ✓ — exactly the ten the header names).
- **No fabrication (A7/PAS-21(3)):** the only const is the disclosed 56-zero
  `nobody` placeholder (verified: 56 hex chars, all zeros, matches the CU-019/PAS-21(3)
  DO form). No license deadline, admin key, asset policy or fee constant is invented —
  as the header claims (artifact:98-100), verified by inspection (artifact:144-164 is
  the entire program body).
- **No silent simplification (A2):** the net acceptance relation is stated
  (LIMITATIONS pascard :41, header :120-126) and is true: every branch requires
  `Context.Tx.SignedBy(nobody)` (artifact:152,156,160), which no real key satisfies,
  so the artifact accepts nothing — strictly stronger than the source; source-rejected
  transactions are rejected here too. The fail-closed mechanism (PAS-19(b), not the
  barred PAS-19(c) fail-open — all three source branches are load-bearing) is the
  campaign's review-endorsed line: I verified the cited `w4-r1 CU-103-pascard`
  review exists, its class 3 PASSes and endorses exactly this fail-closed-over-fail-open
  posture, and CU-103 went ACCEPT in w4-r2 with this mechanism; the W7/W6 siblings
  CU-128, CU-043 and CU-106 carry the identical `const nobody` + per-branch
  `require Context.Tx.SignedBy(nobody)` shape (all read this session).
- **Source quirks honestly recorded, not repaired** (header :128-141): license-window
  directions (:162-165 read — `license_deadline >= end_valid_time_range` and
  `<= start_valid_time_range + maximum_deadline_range`, exactly as the header glosses);
  reversed `input_indexes` plumbing (:180-184 ✓); feeless flat Withdraw vs feeed
  WithdrawImbalance/WithdrawOneCoin (:742-808 ✓ — `validate_withdraw` contains no fee
  arithmetic); withdraw-one-coin's explicit `- 1` round-down (:1082-1091 ✓).

## Class 2 — Surface legality (blocking): PASS

Judge by sanction, not route acceptance (ask; rubric §5). Every form in the artifact:

- **Shell 2 of PAS-17, exact clause order:** `program MinswapStableswap;` /
  `params Context` / `purpose spending` / `const` / `type` / `begin … end.`
  (artifact:144-164) — one of the four sanctioned shells; PAS-17 shell 2 carries DO
  citations CU-019/029/041/112, and I verified the campaign-consistent siblings
  CU-128:182-198, CU-043, CU-103 are the same shell. No era clause, no hybridization.
- `const nobody: PaymentKeyHash = "<56 zeros>";` — PAS-08 const form + PAS-21(3)
  disclosed placeholder; typed, satisfying the Phase 8 LD-P3 direction (PaymentKeyHash
  values via explicit typed form; PHASE8-DESIGN-ACTIONS.html read this session).
- `type PoolRedeemer = (C0, C1, C2);` — PAS-04 action-enum form (FC06:14
  `type HashlockAction = (Claim, Refund);` read this session).
- `case Context.Redeemer of … end` — PAS-06 exact: bare constructor labels,
  `begin … end` per branch, non-final branches close `end;` (artifact:154,158), final
  branch bare `end` (artifact:162), case closes bare `end` (artifact:163), program
  `end.` (artifact:164); no `otherwise`/default branch (none in any example);
  exhaustive over the declared enum (3 declared, 3 branches).
- `require Context.Tx.SignedBy(nobody);` + final bare `accept` — PAS-07/PAS-08 route
  register (FC01:8, FC02:5).
- No cross-language leakage, no invented helpers, no `uses`, no era clause, no
  `reject(`, no `if/then/else`, no loops, no arithmetic (grep + full read of the body).
- No tabs, no trailing whitespace (checked programmatically).

The artifact parses clean on today's route — expected and correct for a
route-register artifact (PAS-17 shells 1-2 parse; only the locked register fails
today). This is not old-register usage: every form above is sanctioned by the FC
examples and PAS-17.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical FC family and the accepted campaign line: const +
action enum + case dispatch + per-branch require + bare accept — the same idiom the
w4-r1 CU-103 review scored as its class-3 exemplar and that CU-106/CU-128/CU-043
carry. Naming per PAS-14: program `MinswapStableswap` (PascalCase from the unit
slug), type `PoolRedeemer` kept from the source's own type name (the CU-103
`PoolAction` practice), lowercase const `nobody`. Provenance header per PAS-02 in the
`(** … *)` form with strategy and ABI discussion. The three textually identical
branches are the sanctioned shape (PAS-06 requires per-action branches; CU-103/106/128
precedent), not a simplification to hoist. No rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md, LIMITATIONS.md and the artifact header was audited;
none is overstated, none fabricated:

- Both sha256 claims verified by my own `shasum -a 256` runs (above).
- License-split disclosure verified: pinned `LICENSE.md` head reads "GNU GENERAL PUBLIC
  LICENSE, Version 3, 29 June 2007"; `aiken.toml:3` reads `license = "Apache-2.0"`.
  The header records this exactly as found, disclosed-not-resolved (artifact:34-37,
  LIMITATIONS :44). GPL-3.0-only recorded verbatim per the W7 user ruling
  (units.jsonl `license` field matches; the row's `notes`/`reason` confirm the
  2026-09-30 user-ruling promotion and main-source pinning — I judge the disclosure,
  which is complete, not the settled license question).
- All sibling-file citations verified against the pinned checkout: types.ak:31/45/52/58
  type declarations; utils.ak:36 `bytearray_to_int`; utils.ak:382
  `must_find_script_datum`; pool_utils get_d/get_d_mem/get_y/get_y_d at 29/40/61/108;
  plutus.json PoolRedeemer indices 0/1/2; the ten PoolParams fields (types.ak:58-69).
- The cited review precedent is real: `reviews/w4-r1/CU-103-opshin-example-liquidity-pool-pascard/REVIEW.md`
  class 3 PASS endorsing fail-closed PAS-19(b) over PAS-19(c); w4-r2 verdict ACCEPT.
- VERIFICATION.md's parse record is real (reproduced below, byte-exact diagnostic).
- Net-acceptance claim (accepts nothing, strictly stronger) verified by reading the
  21-line program body.
- One imprecision found, non-blocking (observation, not a rubric-class finding):
  LIMITATIONS.md pascard uncertainties (:44) says "Shell 2 form matches accepted
  route-register precedents (CU-103/CU-110/CU-128/CU-043)" — CU-110 is in fact a
  shell-1 artifact (no `purpose` clause; verified by grep this session), while
  CU-103/CU-128/CU-043 are shell 2 as claimed. The substantive claim (shell 2 is an
  accepted, parsing register; this artifact uses it) is independently true via PAS-17
  shell 2's own DO citations (CU-019/029/041/112) and the three correctly-cited
  siblings; CU-110's other cited roles (datum convention, purpose reading) are
  accurate. This is a citation-scope slip in a context note, not an overstated
  fidelity claim, missing limitation, or fake verification data — recorded here for
  the controller; it does not trigger a revise round.

## Class 5 — License/provenance (blocking): PASS

The header carries all 12 A1 keys — unit-id, corpus-row, source-repo, source-commit,
source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer
(artifact:2-13) — in canonical token order, byte-identical in key sequence to the
accepted W7 sibling CU-128 (diffed this session). Every value matches the row of
record (`corpus-idiomatic/cardano-2026-08-29/units.jsonl`, CU-045 row, read-only):
CC-0045, repo, commit `0f093d57…`, path `validators/pool_validator.ak`, sha256
`3ca2f971…`, GPL-3.0-only; base-commit and date match the coverage row; lane
`w7-cu-0045-pascard` matches coverage.jsonl (W7 wave-lane convention, same form as
CU-128's `w7-cu-0128-pascard`). Reviewer field reads `queued (a senior review is
pending; you never self-accept)` — correct for a round-1 artifact per PAS-21(1) and
the ask (no earlier review round on this cell). A8: GPL source present only under the
recorded user decision (2026-09-30 ruling, disclosed in header, LIMITATIONS and
SOURCE.md).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section) records command, exit 0, mechanical state
parsed-clean (controller re-gate 2026-09-30), diagnostic `name: MinswapStableswap`,
plus the controller r1 gate note. Reproduced by me this session, exactly as the ask
specifies:

```
$ cd /Users/angerman/Projects/zw3rk/cabol
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.pascard
name: MinswapStableswap
params: [Context]
body: [case]
EXIT=0
```

Exit 0; first diagnostic `name: MinswapStableswap` — matches the recorded gate
verbatim. No unlogged failure.

**A6 determination:** a6_confirmed = true — every form the artifact uses is
authority-sanctioned (style guide PAS-01..PAS-21 + FC00-FC07 examples + Phase 8
authority, verified above), and there is no parse failure to reproduce (the route
accepts; the clean parse is itself recorded and was reproduced). The route-accepts
branch of the accept rule applies: straight accept.

## Controller gate-fix audit (disclosed fix, independently judged)

The disclosed r1 gate fix moved the 12-key provenance block to the file top of the
leading `(** … *)` comment in canonical order and relocated the terminator to the
prose end (PAS-02 leading-block law). Verified on the final bytes: keys at
artifact:2-13 in canonical order (key sequence byte-identical to accepted CU-128's
header block), prose at :15-141, terminator `*)` at :141 — one comment, correctly
closed; the program body (:144-164) is the standard sanctioned shape. All 12 values
check out against units.jsonl/coverage.jsonl of record; coverage's `controller_fix`
field records the same edit; coverage's `artifact_sha256` equals the digest I took of
the final bytes, so the post-fix re-gate honestly re-digested. Comment-position only,
as disclosed: no value was altered, no finding introduced, none masked — the parse
re-gate reproduces clean on the final bytes. The fix preserves the lane's expressed
records.

## Checks run (this session)

1. `shasum -a 256` on artifact + corpus source (both match).
2. Full read of `validators/pool_validator.ak` (1199 lines) + targeted reads of
   `lib/stableswap/types.ak`, `utils.ak`, `pool_utils.ak`, `plutus.json`
   (PoolRedeemer definition extracted programmatically), `LICENSE.md`, `aiken.toml`,
   `.corpus-provenance.json` layout.
3. Full read of the artifact, SOURCE.md, VERIFICATION.md, LIMITATIONS.md (all five
   language sections; pascard section audited in depth, others for unit-level
   consistency).
4. Parse gate reproduced: `_build/install/default/bin/pascard parse <artifact>` —
   exit 0, `name: MinswapStableswap`.
5. Const verified programmatically: 56 hex chars, all zeros; no tabs; no trailing
   whitespace in the artifact.
6. Header key-order diff against accepted CU-128 (identical); 12-key census.
7. Read (read-only) `units.jsonl` + `coverage.jsonl` rows of record for CU-045
   pascard; all header/lane/digest/gate values cross-checked.
8. Read precedents: locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`;
   FC06 port exemplar; CU-019, CU-041 (via style-guide citations), CU-084, CU-103,
   CU-106, CU-110, CU-112 (via guide), CU-128, CU-043 artifacts;
   `reviews/w4-r1/CU-103-…-pascard/REVIEW.md` + `reviews/w4-r2/…` verdict lines.
9. Style guide `sections/pascard.md` and REVIEW-RUBRIC.md read in full; Phase 8
   authority `PHASE8-DESIGN-ACTIONS.html` scanned for PasCard actions (LD-P2/P3).

## What I did NOT check

- No compiler beyond the named parse command: no `dune build`/`make` (forbidden by
  the ask); no codegen, product-compile or execution-semantics run — the artifact's
  on-chain behavior was judged statically from the 21-line body.
- The 56-zero PaymentKeyHash's real-key unsatisfiability is taken from the
  campaign's established CU-019/PAS-21(3) reading and the w4-r1/w4-r2 CU-103
  endorsements, not re-proven cryptographically.
- Sibling-language artifacts (.cabol/.abas/.karda/.clog) were not re-reviewed here
  (separate cells with their own reviews); I read their LIMITATIONS sections only for
  unit-level consistency of subject/purpose disclosure (consistent: same pinned
  source path, spending, same disclosed net-acceptance direction; mechanism divergence
  across languages is a controller reconciliation item per the ask, not a per-cell
  defect).
- `aiken.lock` stdlib vendoring claims (e.g. from_minted_value positive-part
  semantics) belong to the cabol cell and were not re-verified here; they do not
  feed the pascard artifact.
- Corpus code was never executed; corpus root was only read.

## Findings

- F-1 (observation, non-blocking, no rubric class): LIMITATIONS.md pascard
  uncertainties paragraph cites CU-110 among "Shell 2 form matches accepted
  route-register precedents (CU-103/CU-110/CU-128/CU-043)"; CU-110 is a shell-1
  artifact (no `purpose` clause — verified by grep this session). The substantive
  claim stands on PAS-17 shell 2's own DO citations and the three correctly-cited
  shell-2 siblings; recorded for the controller, no artifact change demanded.

Zero blocking findings in all six classes. The artifact may be recorded ACCEPT.
