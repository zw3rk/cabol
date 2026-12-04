# REVIEW — CU-182-marlowe-example-financial-swap x cardalog (W6 round 1)

**Verdict: ACCEPT** (record as accepted-pending-route: a6_confirmed = true and the
check route rejects the locked surface)

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified to exist: `git cat-file -t 2c2700dcc…` → `commit`). Review round: W6 r1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.clog`
  (sha256 `1ee214d1361e6bfca8d87b37ff4259417e90b229c8dc2881dc6618a07c17c49b`,
  recomputed this session, equals the ask).
- Source of record: `marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml`
  @ marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f (local
  snapshot dir `…/99f432d8ef9d/`; sha256
  `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b` recomputed
  this session, equals the row pin). Read in full (187 lines).

## Six rubric classes

### 1. Fidelity — PASS (no unrecorded simplification)

The declared subject (CLG-18, header :54-70) is the embedded Marlowe contract in
the `Initialize.source` block (yaml :35-89) — consistent across all five lanes of
the unit (SOURCE.md per-language purpose lines all select the embedded contract;
driver ops recorded as off-chain choreography). Judged against the pinned Marlowe
V1 semantics the artifact cites (all pins verified, see class 4):

- Two-stage nested When (yaml :36 outer, :49 inner) → two datum stages
  (`financial_swap_state_awaiting_ada_deposit` = Constr 0, `…_other_deposit` =
  Constr 1, artifact :86-88, :344-345, :364-365) and two entry clauses
  (artifact :340-351, :360-371). Both deposit cases of the source are rendered;
  both cases are Deposit cases (verified: yaml :37-47, :50-60 contain no
  choice/notify arm), so the two-tag redeemer alphabet `ada=Constr 0,
  other=Constr 1` in source-appearance order — the same order the driver applies
  them (yaml :111-124 then :138-151) — is faithful.
- Timeout literals: stage-1 clause carries `From < 1929587625000` (artifact :349)
  = the OUTER when's timeout (yaml :88); stage-2 carries
  `From < 1961123625000` (artifact :369) = the INNER when's timeout (yaml :86).
  Stage-to-timeout mapping is correct. Strict `<` matches the source's own strict
  applicability direction `endTime < timeout` (Semantics.hs:623, verified at the
  pin). The lower-bound-vs-interval-end residual is disclosed (artifact :161-175;
  LIMITATIONS cardalog "Fence-edge residual" :71) — recorded, not silent.
- Amounts 30000000 (1000000×30, yaml :40-42) and 25000000 (1000000×25, yaml
  :53-55), the cross-pays (:62-72, :74-84), close (:85), timeout-closes (:86-89),
  role identities and role-token authorization all ride the declared no-clause
  carriers with the exact source lines cited per leg (artifact :182-217, :219-225)
  and mirrored in LIMITATIONS cardalog :62-67. Nothing silently dropped.
- Purpose spending preserved and justified (artifact :72-76); the Mint op's
  one-time role mint correctly not translated as a minting policy (yaml defines
  none).
- Twin row CC-0172/CC-0182 pinning the identical file is disclosed in the header
  (:42-52) and is factually true: units.jsonl physical lines 111 and 115
  (row_number 172 and 182) both pin
  `marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml` @
  99f432d8ef9d… with sha256 01153ef6…; the CU-172 cardalog header :3-6 pins the
  identical repo/commit/path/sha256 (read this session). CU-182 renders under its
  own module/entry/datum names (verified by diff:
  `cu182_marlowe_example_financial_swap`/`financial_swap_spend/1`/
  `financial_swap_state_v1` vs CU-172's `cu172_marlowe_example_atomic_swap`/
  `atomic_swap_spend/1`/`swap_state_v1`). Controller reconciliation deferred, as
  the pascard/abas siblings' identical disclosures do (verified: the unit's
  .pascard carries 3 and .abas 5 twin/CU-172 mentions). Judged as honest
  recording, per the review instruction.

### 2. Surface legality — PASS (every form sanctioned; A6(a) satisfied)

- Skeleton matches the locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog:1-7`: `module/2` →
  `use_module(cardano_plutus_v3)` → `use_module(financial_swap_state_v1)` →
  `plutus(v3)` → `export_validator(financial_swap_spend/1)` (artifact :278-283).
  No invented directives (no import/include/purpose), one module per file (CLG-02).
- LD-D3 directive block (artifact :291-314) uses exactly the authority's
  Prolog-shaped forms (`predicate/1`, `argument/3` with `tx_info`/`integer`,
  `determinism/1`; PHASE8 §cardalog LD-D3) — authority-sanctioned supplemental,
  disclosed as such in LIMITATIONS cardalog :68, per CLG-12.
- Tag facts + `tx_redeemer_constr/1` dispatch (artifact :319-328) is the FC05/FC06
  idiom (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`),
  pending-route disclosed per CLG-15 (artifact :112-113). Mode discipline matches
  the idiom (tag tests `in`+`semidet`, selectors `out`+`semidet`).
- Clause heads use the fixture's nested schema form
  `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(…)))`
  (artifact :341-345, :361-365; fixture :10-17); bare-atom datum constructor has
  accepted precedent (CU-145 cardalog, accepted-pending-route W4:
  `just(multisig_state_holding)` at its :261). Named ignores used once per clause
  (CLG-05). `tx_validity_start/2` + one comparison after grounding (CLG-07,
  artifact :348-349, :367-369).
- No prohibited forms: no cut, `->`, `;`, `once/1`, `findall/3`, `forall/2`,
  negation, meta-call, Mercury syntax, dossier draft forms, or cross-language
  leakage (whole-file read). Percent comments only (CLG-01).
- `traversal_bound/2` correctly omitted: no enumeration exists in the artifact
  (no `tx_signer/2` goal), and an unused bound is an LD-D2 located error —
  reasoning stated in the header (:253-258).
- The route's parse rejection is the locked-surface class, not an unsanctioned
  construct: reproduced on the artifact at `:278:49-278:49: invalid character '['`
  (the export-list bracket of `module/2` — a locked fixture form) and on the
  locked fixture itself at `:1:33-1:33: invalid character '['` (same character
  class, same directive), matching HARNESS.md's recorded baseline.

### 3. Idiomaticity — PASS (two non-blocking observations)

Reads like the canonical dispatch pattern plus the accepted carrier framing:
CU-145 cardalog (accepted-pending-route W4) uses the identical per-leg
CLG-17(b) structure — `*honoured/1` carriers declared `tx_info`+`in`+`semidet`
with no defining clauses, per-leg fail-closed comments, and the same
"Net acceptance relation … stronger than the source" sentence (CU-145 :60-113,
:225-227). Naming is policy-descriptive snake_case throughout (CLG-14).

Non-blocking observations (recorded for controller normalization, not findings
against an established convention):

1. Lane id `w6-cu-182-cardalog` (artifact :12) vs coverage.jsonl row 610's
   `w6-cu-0182-cardalog` — a zero-padding mismatch. The accepted precedent CU-204
   carries the mirror-image mismatch (artifact `w1-cu-0204-cardalog` vs coverage
   `w1-cu-204-cardalog`), and coverage.jsonl itself is internally inconsistent
   across W6 (rows 575/580/585/590 unpadded, 610 padded); all four W6 cardalog
   siblings use the unpadded form. No accepted convention is deviated from.
2. Five lines exceed 72 columns (artifact :5, :6 — pinned path/sha256 keys;
   :278, :345, :365 — the long unit-specific identifiers). Accepted precedents
   run 17 (CU-204), 27 (CU-212), 29 (CU-145) such lines, so this is inside the
   campaign envelope.

### 4. Honesty — PASS (every testable claim verified true; nothing overstated)

- Source sha256 recomputed equal to the pin; artifact sha256 recomputed equal to
  the ask. Header note "(recomputed with shasum -a 256 this session)" (artifact :7)
  is true.
- All yaml line citations spot-checked against the full source read — correct
  (Initialize :31-34; source body :36-89; ada token pair :44-45/:57-58; deposits
  :40-42/:53-55; accounts :46-47/:59-60; pays :62-72/:74-84; close :85; timeouts
  :86-87/:88-89; mint :21-27; roleCurrency :33; driver ops :5-19, :111-124/:126,
  :138-151/:153, :165/:177; narrations :93-107, :128-134, :157-161, :169-173,
  :181-185; that_deposits literals :115/:142).
- Pinned Marlowe semantics citations verified exact at
  `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`:
  :474 `MulValue lhs rhs -> eval lhs * eval rhs`; :607
  `paidAmount = min balance amountToPay` (with the ReducePartialPay warning
  through :612); :623 `if endTime < timeout`; :627-628 `timeout <= startTime` →
  `Reduced … cont`; :630 `AmbiguousTimeIntervalReductionError`; :685
  `accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == evalValue…`;
  :737 `applyInput env state input (When cases _ _) = applyCases …`.
  `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs`: :147-156 role
  payouts to `payoutAddress` carrying the `(rolesCurrency, role)` datum; :168
  `findRole (IDeposit _ (Role role) _ _)` (feeding the roles singleton at :171).
- "no pkh exists anywhere in the yaml" / "the yaml defines no signer fields
  anywhere" — verified: `grep -in "pkh|pubkey|signer|signature"` over the yaml
  exits 1 (no matches).
- "the driver's two Prepare ops each carry exactly one input" — verified (yaml
  :112-120, :139-147).
- Custody narration arithmetic checks out: 43 − 16 = 27 = 25 swap proceeds + 2
  minLovelace (yaml :32) returned at close; 47 − 17 = 30 (yaml :169-173/:181-185,
  :130-134/:157-161).
- Registry claims true: units.jsonl row 182 note reads verbatim "Marlowe rows go
  to the W6 model-translation track per plan §4.5";
  `waves/W6-selection.md:25` reads "…Marlowe contract definition, not raw
  Plutus" (both read this session).
- Net acceptance relation claim verified by construction: all four carriers
  (`ada_deposit_honoured/1`, `other_deposit_stage_relocked/1`,
  `other_deposit_honoured/1`, `swap_pays_paid_and_closed/1`) are declared with
  directives and have NO defining clauses (whole-file read), so every entry
  clause body fails, no solution exists, and the artifact rejects every context —
  "stronger than the source" is accurate, and the required CLG-17 net-relation
  sentence is present in the artifact header (:243-251) and SOURCE.md cardalog
  purpose line. (The LIMITATIONS.md cardalog section states the gaps and the
  fail-closed/accepted-pending-route posture but not the net-relation sentence
  verbatim; the sentence lives in the other two unit records — noted as a
  documentation-placement nit, controller-assembled file, no false claim.)
- "accepted-pending-route per A6" header phrasing matches the accepted
  precedents (CU-145 :168, CU-212 :54/:158) and is conditioned on the controller
  verifying (artifact :272-276).

### 5. License/provenance — PASS

Header carries every A1 field with correct values: unit-id, corpus-row CC-0182,
source-repo, source-commit, source-path, source-sha256, license Apache-2.0
(permissive — no A8 issue; row license confirmed in units.jsonl row 182), purpose
spending, base-commit (exists in repo), date 2026-09-30, lane, reviewer. The
reviewer field reads `queued (a senior review is pending; you never self-accept)`
— correct for a round-1 artifact per the ask and CLG-19.1 (never self-fill); it
matches the accepted CU-204/CU-212 precedent form verbatim.

### 6. Parse evidence — PASS (reproduced)

VERIFICATION.md cardalog entry records command
`dune exec cardalog -- check <artifact>` (via `_build/install/default/bin/cardalog`),
exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: <abs path>.clog:278`. I reproduced the gate
myself from the repo root:

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.clog:278:49-278:49: invalid character '['
EXIT=1
```

Exit code and first diagnostic line match the recorded evidence (recorded line
truncates at `:278`, mine adds the column span; same line, same error class).

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is
sanctioned — locked fixture skeleton, LD-D3 directives, CLG-08/09 dispatch idiom
over `tx_redeemer_constr/1`, CLG-04 nested head, CLG-07 fence, with the two
pre-lock-attested pieces (`tx_redeemer_constr/1`, the lane-declared datum
module) explicitly pending-route per CLG-15 and disclosed in LIMITATIONS; and
(b) the parse failure is reproduced by me and logged in VERIFICATION.md. The
artifact may be recorded **accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `1ee214d1…7c49b` (equals ask).
2. `shasum -a 256` on the pinned yaml (local dir `…/99f432d8ef9d/…`) →
   `01153ef6…095b` (equals row pin). Note: the ask's path spelled the snapshot
   dir with the full 40-char commit; the local snapshot dir is truncated to
   `99f432d8ef9d` — same file, hash-verified.
3. Full read of the yaml (187 lines) and of the artifact (372 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md,
   the locked fixture, FC05/FC06 cardalog dispatch examples, PHASE8
   fc01-cardalog + LD-D1..D3 sections.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `CLOG-LC2-E-PARSE … :278:49-278:49: invalid character '['` (above).
5. Same command on `test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `…:1:33-1:33: invalid character '['` (route rejects the locked fixture
   itself — HARNESS.md baseline reproduced).
6. `grep -n` pins in Semantics.hs / Transaction.hs at the pinned snapshot (all
   exact; listed under class 4).
7. `grep -in "pkh|pubkey|signer|signature"` over the yaml → no matches.
8. units.jsonl rows (physical lines 111/115), coverage.jsonl rows for
   CU-041/112/145/169-172/182/204/212 (read-only), W6-selection.md:15/23/25.
9. `diff` CU-172 vs CU-182 cardalog artifacts; module-line grep on both; twin
   disclosures grep on the unit's .pascard/.abas.
10. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`.
11. Line-length survey (`awk 'length($0)>72'`) on the artifact and on CU-145/
    CU-204/CU-212 cardalog precedents.

## What I did NOT check

- The unit's other four language artifacts (cabol/pascard/adabasic/karda) and
  their VERIFICATION.md entries — out of scope for this cardalog review; their
  gate lines were not re-run.
- Any `dune build` / `make` (forbidden by the ask); the prebuilt
  `_build/install/default/bin/cardalog` binary was used as found — it existed
  and ran.
- `cardalog plan` / `cardalog compile` routes (not part of the named gate; the
  check route is the named mechanical gate and was reproduced).
- The controller-process claim "5/5 provenance_ok" (a process fact about all
  lanes, not independently verifiable from the repo; the cardalog lane's own
  hash verification is corroborated by my recomputation).
- The twin-row catalogue join governance itself (controller-level; the artifact
  discloses and defers reconciliation, which is the recorded convention).
- Deep Marlowe semantics beyond each cited line's immediate context (every
  cited line was verified verbatim; the surrounding reduction semantics were
  read to confirm the reading, not exhaustively audited).
- The translator's self-report (not in the repo; not requested or reconstructed,
  per plan §9 bias control). SOURCE.md/LIMITATIONS.md claims were audited
  against reality and none credited as proof.

## Precedent-conformance note

This artifact follows the accepted CU-145 (W4) cardalog carrier framing and the
FC05/FC06 dispatch idiom, and the W6 Marlowe sibling conventions it cites
(CU-169/170/171/172) are themselves still `authored-pending-review` in
coverage.jsonl — where this review confirms a convention also grounded in an
accepted pre-W6 precedent, that grounding is stated above; nothing rests solely
on the unreviewed siblings.
