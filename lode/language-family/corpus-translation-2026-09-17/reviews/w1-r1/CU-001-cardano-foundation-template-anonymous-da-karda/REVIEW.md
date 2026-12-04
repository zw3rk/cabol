# Senior review — CU-001-cardano-foundation-template-anonymous-da × karda (W1 round 1)

**VERDICT: ACCEPT** — record as `accepted-pending-route` per A6 (a6_confirmed = true; the
pre-lock route rejects with `karda vector: empty`, exit 1 — reproduced by me verbatim and
logged in VERIFICATION.md). Zero blocking findings in all six rubric classes; seven
non-blocking observations, all controller-owned records, listed at the end.

- **Review id:** w1-r1-CU-001-cardano-foundation-template-anonymous-da-karda
- **Reviewer identity:** model `qwen-alibaba-model-studio-intl/qwen3.8-max` (qwen3.8-max,
  Alibaba Cloud), fresh context, reasoning xhigh; date 2026-09-22; review round 1 (W1,
  campaign plan T-14/T-21). Reviewer is not the author lane. The translator's self-report
  is not in the repo and was not requested or reconstructed (bias control, plan §9);
  SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims to audit, never as
  proof. I did not read the sibling reviewers' w1-r1 dossiers for this unit (adabasic,
  cardalog exist) — this verdict is independent.
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present:
  `git cat-file -t` → `commit`, 2026-09-18; matches `campaign.lock.json`
  `campaign_base_commit`). Repo HEAD at review time `6697c680e` (W1 authoring).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.karda`
  — sha256 `117ee41fe2ddba3768b5cedd897ae013ca987b613a8b4d2526cd4911264759a4`, verified by
  my own `shasum -a 256` run; equals the ask's expected value and the `artifact_sha256` in
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (no post-gate drift).
- **Corpus source of record:** `cardano-foundation/cardano-templates` @
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
  `anonymous-data/onchain/aiken/validators/anonymous-data.ak` — read IN FULL (65 lines);
  my `shasum -a 256` = `289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09`,
  equal to the ask's expected value, SOURCE.md, and the units.jsonl `source_sha256`.
  Corpus code was never executed (read-only law).

**Artifact shape:** 74 lines, every line a `/` q slash comment or a `/` continuation —
zero statements. Provenance header (lines 1–12), a mapping narrative stating the CU-201
no-export disposition for a wholly inexpressible policy (lines 25–34), six contract-not-code
guard records C1/C2-C3/R1-R2/R3 with source line citations (lines 36–63), and a posture +
net-acceptance-relation paragraph (lines 65–74). Nothing is exported; no datum module, no
combinator, no policy lambda.

---

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is either traceable in the artifact's contract
statements (each cited to the correct source line — all citations verified line-by-line
against my own full read of `anonymous-data.ak`) or recorded in LIMITATIONS.md §karda.
Nothing is silently simplified, because nothing is rendered: the artifact's stated posture
is that both endpoints' entire bodies are inexpressible on the locked surface.

Guard-by-guard trace (artifact line refs → source line refs):

| Source element | Source lines | Artifact / LIMITATIONS record | Verified |
|---|---|---|---|
| dual-purpose `validator anonymous_data` | 13 | artifact 16–19 | ✓ |
| mint redeemer `id`, `token_minted(mint, policy_id, id, 1)` (C1) | 17–20 | artifact 36–40; LIM karda C1 | ✓ |
| output with `quantity_of(output.value, policy_id, id) == 1` via `list.find` (C2) | 22–27, 33 | artifact 42–46; LIM C2 | ✓ |
| `expect InlineDatum(_raw_datum) = out.datum` (C3) | 30 | artifact 43–44; LIM C3 | ✓ |
| conjunctive mint acceptance `id_token_minted && data_stored` | 36 | artifact 67–69 ("a commit with a well-formed marker on a datum-bearing output") | ✓ |
| ignored spend datum `_datum_opt: Option<Data>` | 44 | artifact 22–23; LIM "No datum module declared" | ✓ |
| `nonce` redeemer | 45 | artifact 57–58; LIM R3 | ✓ |
| `find_input(inputs, oref)` own-input resolution (R1) | 51 | artifact 48–49; LIM R1 | ✓ |
| `expect [(_policy_id, committed_id, 1)] = value_tokens` single-token recovery (R2) | 53–54 | artifact 49–52; LIM R2 (see obs. O4 on the unconstrained `_policy_id` nuance) | ✓ |
| `list.any(extra_signatories, blake2b_256(concat(pkh, nonce)) == committed_id)` (R3) | 56–59 | artifact 56–63; LIM R3 | ✓ |
| `else(_) { fail }` catch-all | 62–64 | artifact 71–72; LIM "subsumed by the absence of any registered entry" | ✓ |

**Whole-policy inexpressibility independently verified, not taken on faith** (each claim
checked against the style authority and the Phase 8 document, `sections/karda.md` and
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
my sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the guide's
`454ed2ab…f9bf4`):

- **No minting combinator exists.** The frozen extension list is exactly
  `module`, top-level `imports:`, namespace resolution, `constrType`, `cast`,
  `spendingValidator`, `exportValidator` (authority extracted text lines 1268–1270:
  "Freeze module, top-level imports:, namespace resolution, constrType, cast,
  spendingValidator, and exportValidator contracts"; KRD-15(2)). The commit leg cannot be
  stated at all.
- **Registering a spendingValidator would fabricate a datum constraint the source lacks.**
  The locked combinator "requires Just tag 0 with exactly one field and casts that payload
  with the supplied datum type" (authority lines 935–936; KRD-15(3) "a no-datum spending
  validator is unattested"). The source's own accepted reveal passes `None` as the datum —
  I verified this in the pinned corpus test
  `…/anonymous-data/onchain/aiken/validators/tests/anonymous-data-test.ak:86`
  (`anonymous_data.anonymous_data.spend(None, nonce, oref, tx)` in `test spend_valid`).
  A required-Just registration would therefore reject the source's own valid
  transaction: the no-registration decision is forced, not merely permitted.
- **The reveal leg has no expressible subset.** R1 needs a `tx.inputs` view / own-input
  resolution by output reference (KRD-15(5)–(6): ledger-traversal views and TxInfo views
  beyond the documented ones are unsanctioned); R2 needs Value token traversal (KRD-15(5));
  R3 needs byte concatenation, `blake2b_256`, and redeemer access — the sanctioned operation
  set (KRD-15 preamble: bindings/lambdas/application, symbol-key lookup, index-at-depth,
  membership, comparisons, `+/`/`&/` reductions, `require`, Boolean atoms, the six frozen
  extensions, documented TxInfo checked views) contains **no crypto primitive**; a full-text
  search of the authority's extracted text finds `blake2b`/`sha256` only in AdaBasic
  material (line 610 `CALL "sha256" …`) and a signature-verification mention (line 568) —
  nothing for Karda. The locked policy receives only `[tx;datum]` (fixture line 3
  `claimLogic:{[tx;datum]`; authority line 900), so no redeemer channel exists. Unlike
  CU-084 karda (where a non-empty token-count decision was expressible and was rendered),
  here no conjunct survives — KRD-17's no-export rung is the correct ladder position.
- **KRD-19(3) datum relocation correctly declined** (LIMITATIONS §karda): relocating
  `nonce`/`committed_id` into a datum module would detach the reveal proof from the spent
  UTxO's value (a trust-model change — the source deliberately recovers `committed_id` from
  value "rather than the redeemer", source lines 39–41) and the hash equality remains
  inexpressible regardless. KRD-19(3) itself directs: "where datum relocation would change
  the policy, record the gap (KRD-15)" — done.
- **Purpose never swapped (A9).** The source's dual purpose is stated in the header
  (`purpose: spending/minting`) and in SOURCE.md; neither purpose is rendered as the other;
  the whole-policy gap is recorded. The rubric directs judging the recording, not the gap —
  the recording is complete and accurate.
- **Net acceptance relation stated** (KRD-17's mandatory sentence): artifact lines 65–74
  and LIMITATIONS §karda — "artifact states no entry and authorizes nothing — strictly
  stronger than the source (accepts nothing the source accepts), never weaker". Correct:
  the empty acceptance set is a strict subset of the source's.

Grounding of semantic readings the artifact states (vodka 0.1.23 helpers `token_minted` /
`value_tokens` are pinned in `…/onchain/aiken/aiken.lock` lines 10–12/21–24 but **not
vendored** in the corpus snapshot — I confirmed the workspace tree contains no dependency
checkout): the "exactly one token" reading of C1 and the "exactly one non-ADA token"
reading of R2 are grounded by the pinned template's own tests
(`anonymous-data-test.ak:41` `mint(True, 1, policy_id, id)`; `:74,98,121`
`from_asset(policy_id, id, 1)`; `:136–157` a wrong-name token rejects) and the corpus's
own off-chain driver (`…/offchain/pycardano/anonymous_data.py:5–6` "mint a singleton token
whose asset name is `id`"; `:278` `MultiAsset.from_primitive({policy_id.payload:
{id_bytes: 1}})`). See obs. O5 — the exact-vs-at-least caveat for `token_minted` remains a
STATUS-item-4 integration-gate re-verification.

## Class 2 — Surface legality (blocking): PASS

Judged by sanction, not by route acceptance, per the ask.

- **The only form used is the q slash comment** — sanctioned by KRD-02 (fixture line 1;
  authority extracted line 1266: "Karda: preserve q slash comments") and by the work-order
  template §7 (Karda comment prefix `/`). Header block: the twelve template keys in exact
  order on consecutive lines 1–12, no extra keys, none omitted, `reviewer: queued` literal —
  verified against `WORK-ORDER-TEMPLATE.md` §7.
- **Mechanical confirmation that no line is rejected as syntax:** the route's vector
  scanner filters every line whose first significant character is `/`
  (`src/karda/surface.ml:157–160`), and the sole diagnostic for the artifact is
  `KARD-E2400` "karda vector: empty" — emitted exactly when `lines = []`, i.e. "empty
  significant source" (`src/karda/surface.ml:418–425`). Had any line been unsanctioned
  syntax, the route would have produced a located per-line refusal instead (e.g. the
  `karda vector: unknown line (not ignored)` path, `surface.ml:840`). The rejection is the
  deliberate absence of statements, not any construct.
- **The no-export, zero-statement disposition-record shape is sanctioned**: KRD-17 ("When
  the whole policy is inexpressible, reject-all and no-export are permitted postures …
  no-export as withholding the `exportValidator` registration — DO (CU-084/CU-201 karda)").
  Both cited precedents are review-accepted: CU-201 karda `ACCEPT` round 1 →
  `accepted-pending-route` (`review-log.jsonl` line 53; coverage row `state:
  accepted-pending-route`), and CU-201 karda is byte-shape identical to this artifact
  (comment-only; I ran the route on it: same `karda vector: empty`, exit 1). CU-084 karda:
  `ACCEPT (pilot round 1)`, `accepted-pending-route`.
- **No invented syntax, no cross-language leakage, no fabrication (A3/A7):** no executable
  statement exists; Aiken identifiers (`token_minted`, `blake2b_256`, `InlineDatum`, …)
  appear only inside comment prose quoting the source — the accepted CU-201 precedent does
  the same with Helios spellings. No pseudo-imports, no embedded UPLC, no host-language code.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical accepted disposition-record for the language (CU-201 karda): same
header block, same "Mapping:" narrative introducing the disposition, per-guard
contract-not-code entries citing exact source lines, no-weaker-surrogate statement
(artifact lines 32–34, the CU-201 rule), closing posture paragraph with the KRD-17
net-acceptance-relation sentence. KRD-19(1) obeyed (reviewer stays `queued`, never
self-filled). KRD-19(3) considered and recorded. No code, so KRD-04…KRD-14 have no
application surface. No non-idiomatic constructs found; no rewrite suggestions needed.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md §karda and LIMITATIONS.md §karda was audited against
primary evidence; none credited as proof:

- LIMITATIONS §karda's ten entries: each cites source lines — all citations verified
  correct against my full read (20; 22–27; 30–31; 51; 53–54; 56–59; 44; 62–64). The
  unsanctioned-view claims were independently re-derived from KRD-15 and the authority
  (Class 1 above), not accepted from the document.
- "No syntax route run" (lane) is consistent with plan L-4 (lanes do not run builds); the
  gate that *was* run is the controller's, and its data is exact: VERIFICATION.md karda row
  (command via `_build/install/default/bin/karda`, exit 1, state
  `parse-rejected-route-prelock`, diagnostic `karda vector: empty`) matches my own
  reproduction verbatim, and coverage.jsonl's row matches both (including
  `artifact_sha256` = the file as it stands now). No fake verification data.
- No overstated fidelity: the artifact claims **no** expressible subset — and none exists
  (verified). The posture claim "strictly stronger … never weaker" is set-theoretically
  correct for an empty acceptance relation.
- The lane's flagged uncertainties (lane-id scheme, purpose spelling, no-route-run) are
  accurate and were escalated rather than papered over.
- The units.jsonl selection `reason` asserts the "signer/blake2b commitment logic
  [is] expressible under locked surface"; for karda that T-07 judgment does not hold
  (KRD-15: no crypto primitive, no identity literals). The artifact correctly contradicts
  the selection ledger and records the gap — honesty in the artifact's favor; see obs. O6
  (controller-side ledger note).

## Class 5 — License/provenance (blocking): PASS (observations O1–O3 are controller-side)

- Header carries all A1 tokens (template §7 twelve keys, exact order, consecutive):
  unit-id ✓; corpus-row `CC-0001` ✓ (= units.jsonl `contract_id`); source-repo/commit/path ✓
  (commit prefix matches the corpus snapshot directory `cbc86fc5d5a2`; path verified to
  exist and hash); source-sha256 ✓ (my shasum); license `MIT` ✓ — corpus repo-root
  `LICENSE` begins "MIT License / Copyright (c) 2025 Cardano Foundation"; the workspace
  `aiken.toml` self-declares `license = "Apache-2.0"`, the duality already adjudicated by
  the campaign (STATUS.md T-16 item 3: "row-of-record MIT kept"; units.jsonl notes both
  permissive). No GPL/AGPL (A8 ✓). base-commit ✓ (exists in git; = campaign.lock pin).
  date ✓ present (value: obs. O2). lane ✓ present (value: obs. O1). purpose ✓ stated,
  unchanged from the source's dual purpose (spelling: obs. O3).
- `reviewer: queued` is correct: this artifact has been through no earlier review round
  (W1 round 1; coverage `review: "queued (W1 round 1)"`), and KRD-19(1) reserves filling
  to the controller.

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md karda row records: command `dune exec karda -- check <artifact>`
  (executed via `_build/install/default/bin/karda`), exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic line `karda vector: empty` — exactly
  what the ask names.
- **Reproduced myself** from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.karda`
  → stdout `karda vector: empty`, `exit=1`. Diagnostic and exit match the record verbatim.
- Route baseline corroborated in the same session: the locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` (my sha256
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the style guide's)
  exits 1 with `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
  matching HARNESS.md §Baseline route evidence; CU-201 karda exits 1 with the identical
  `karda vector: empty`.
- Executable freshness (no build run — forbidden): `_build/default/src/karda/karda_main.exe`
  mtime Sep 14 08:45 postdates the last commit touching `src/karda`
  (`2a52e488c`, Sep 13 23:49) and `src/karda` is clean in the working tree; no
  missing/stale-executable finding arises, and my diagnostic equals the controller's
  2026-09-23 gate output byte-for-byte.
- **A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact
  uses — q slash comments only, zero statements — is authority-sanctioned (KRD-02,
  authority line 1266; KRD-17 no-export posture with CU-201/CU-084 accepted precedent),
  and the rejection stems from the deliberate absence of significant source
  (`surface.ml:418–425`), not from any unsanctioned construct; (b) the parse failure is
  reproduced (above) and logged (VERIFICATION.md + coverage.jsonl).

---

## Findings — all non-blocking; controller-owned records, not artifact defects

- **O1 — lane token scheme mismatch (integration-gate reconciliation, already queued).**
  Header `lane: w1-cc-0001-karda` vs coverage.jsonl `lane: w1-cu-001-karda`. Systematic,
  not a lane deviation: all 24 W1 karda headers carry `w1-cc-NNNN-karda` while all 24
  coverage rows carry `w1-cu-NNN-karda` (my census), identical to the pilot pattern
  (`pilot-cc-NNNN` headers vs `pilot-cu-NNN` coverage) on 10/10 accepted karda cells; the
  value appears nowhere in the repo except the unit's five artifacts + LIMITATIONS.md,
  i.e. it was pinned by the generated work orders (lanes never see coverage.jsonl — plan
  L-3/L-7). Pilot-t17 S-9 adjudicated exactly this: "verified as real, keep it at the
  integration gate"; STATUS.md T-16 item 2 queues the reconciliation; KRD-19(2) retires
  CC-row-based ids. Revise-round budget must not be spent on a registry-side scheme item
  the campaign has already ruled on.
- **O2 — date token.** Header `date: 2026-09-22` vs SOURCE.md "Translation date:
  2026-09-23" and coverage `date: 2026-09-23`; the W1 authoring commit landed 2026-09-23
  13:03. All 170 campaign artifacts (pilot + W1, five languages — my census) uniformly
  carry `2026-09-22`, the campaign's recorded baseline date, so the token is a pinned
  work-order value, not this lane's error; the 50 accepted pilot cells carry the same
  token. Controller may normalize the convention (pinned campaign date vs wall-clock
  translation date) at the integration gate.
- **O3 — purpose spelling.** `purpose: spending/minting` (artifact + SOURCE.md §adabasic/
  §karda) vs `minting+spending` (SOURCE.md §cabol/§cardalog) vs `spending` (§pascard, whose
  artifact renders one leg). T-17's S-3 ruling ("header `purpose:` records the artifact's
  own on-chain entry purpose; the corpus-row purpose stays visible via SOURCE.md") does not
  by itself settle a no-export cell, which has no entry purpose; the accepted no-export
  precedents carry the source purpose (CU-201 karda `minting`, CU-084 karda `spending`),
  and stating both source purposes is faithful and unchanged (A9). Controller may pin one
  canonical dual-purpose spelling campaign-wide.
- **O4 — comment-precision nit (no acceptance impact).** Artifact line 50 spells the R2
  token tuple `[(policy_id, committed_id, 1)]`; the source binds `_policy_id` and leaves
  the marker's policy id unconstrained (source line 53) — a nuance the LIMITATIONS
  §adabasic section records but §karda does not. Since R2 is entirely unrendered and the
  acceptance set is empty, nothing policy-bearing turns on it; a future re-spell may add
  the clause.
- **O5 — vodka helper semantics unverifiable from library source.** `token_minted` /
  `value_tokens` (sidan-lab/vodka 0.1.23) are pinned in `aiken.lock` but not vendored in
  the corpus snapshot (verified: no dependency checkout under
  `…/anonymous-data/onchain/aiken/`). The artifact's exact-quantity readings are grounded
  by the template's own tests and pycardano driver (citations in Class 1); STATUS.md T-16
  item 4 already schedules helper re-verification at the integration gate. The §karda
  LIMITATIONS does not restate the §adabasic exact-vs-at-least caveat — acceptable since
  no quantity check is rendered.
- **O6 — selection-ledger claim contradicted (controller-side).** units.jsonl CU-001
  `reason` asserts the "signer/blake2b commitment logic [is] expressible under locked
  surface". For karda this is false under KRD-15 (no crypto primitive, no identity-literal
  spelling); the pascard lane recorded the same contradiction for its surface. The
  artifact honestly records the gap instead of forcing an approximation — correct under
  the rubric; the T-07 row note may deserve a controller correction so later waves do not
  re-inherit the claim.
- **O7 — carry-over of pilot advisory N1 (label accuracy, controller-owned).** For a
  deliberately code-free disposition cell, the mechanical-state label
  `parse-rejected-route-prelock` misattributes the cause: `karda vector: empty` is
  structural and will **recur** at the integration gate even after the locked route lands
  (pilot-r1 CU-201-nft-mint-karda REVIEW.md advisory N1). The underlying data (exit +
  diagnostic) is exact. Recommend the coverage/VERIFICATION rows for such cells carry a
  disposition-record annotation so the recurring `vector: empty` is not read as a
  regression at the W1 integration gate.

## Checks run (this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <artifact>` → `117ee41fe2ddba3768b5cedd897ae013ca987b613a8b4d2526cd4911264759a4` (= ask, = coverage row).
2. `shasum -a 256 <corpus source anonymous-data.ak>` → `289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09` (= ask).
3. `_build/install/default/bin/karda check <artifact>` → stdout `karda vector: empty`, `exit=1` (verbatim = VERIFICATION.md).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `exit=1` (= HARNESS.md baseline).
5. `_build/install/default/bin/karda check …/CU-201-nft-mint/CU-201-nft-mint.karda` → `karda vector: empty`, `exit=1` (precedent identical).
6. `shasum -a 256` on locked fixture (`ad279f33…` ✓), on PHASE8-DESIGN-ACTIONS.html (`454ed2ab…f9bf4` ✓).
7. Full reads: artifact (74 lines), corpus source (65), corpus test `anonymous-data-test.ak` (157), pycardano driver lines 1–10 + 270–290, `aiken.lock`/`aiken.toml`/repo-root `LICENSE`, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, HARNESS.md, WORK-ORDER-TEMPLATE.md §7, plan §8 A1–A12, W1-selection.md CU-001 rows, STATUS.md, pilot-t17 REVIEW.md (§8 S-2/S-3/S-7/S-9, §9), pilot-r1 CU-201-nft-mint-karda REVIEW.md (class-6 + N1–N3).
8. Text extraction + targeted greps of PHASE8-DESIGN-ACTIONS.html (frozen list 1268–1270; required-Just datum 935–936; `[tx;datum]`/call-site purpose 896–902; crypto mentions — none for Karda).
9. `src/karda/surface.ml` reads (96–165, 395–439): comment filter and KARD-E2400 empty-source refuse; `karda_main.ml` grep (check dispatch, `Surface.compile_auto`).
10. Ledger reads (read-only): coverage.jsonl CU-001 rows (all five; karda row lane/date/sha/diagnostic), CU-201/CU-084 karda rows; review-log.jsonl CU-201 karda line 53 ACCEPT, CU-084 karda ACCEPT; units.jsonl CU-001 row; campaign.lock.json base-commit pin.
11. `git cat-file -t 2c2700dcc…` → `commit` (2026-09-18); `git log` HEAD/dates; last `src/karda` commit vs binary mtime (`2a52e488c` Sep 13 23:49 < exe Sep 14 08:45); `git status` clean for `src/karda`.
12. Census greps: header lane tokens across all 34 `.karda` (10 `pilot-cc-*`, 24 `w1-cc-*`); date tokens across all 170 artifacts (170/170 `2026-09-22`); `w1-cc-0001` occurrences repo-wide (unit artifacts + LIMITATIONS.md only); coverage lane values (all `*-cu-*`).
13. Corpus snapshot structure: `find` under `…/cbc86fc5d5a2/anonymous-data/` (no vendored deps; tests + five off-chain drivers present).

## What I did NOT check

- No build/`dune`/`make` was run (forbidden by the ask); the pre-existing installed binary was used (freshness argued in Class 6).
- No corpus code was executed (read-only law) — tests/drivers were read only.
- The filled W1 work order for this lane is not persisted in the repo; the claim that it pinned `lane: w1-cc-0001-karda` and `date: 2026-09-22` is inferred from the 24/24 and 170/170 census uniformity plus the sibling lanes' notes, not from the work-order bytes.
- vodka 0.1.23 helper source semantics (`token_minted` exact-vs-at-least; `value_tokens` ADA filtering) — not vendored; grounded only via the template's tests/drivers (O5).
- The translator's self-report (absent from the repo by bias control) and the sibling reviewers' w1-r1 dossiers for this unit (not read; independence).
- The unit's other four language artifacts (out of scope for this per-artifact review).
- The mocktail test dependency's lock entry (tests are not part of the translation subject; no claim rests on it).

## Disposition

ACCEPT → controller records `accepted-pending-route` (a6_confirmed = true) in
review-log.jsonl / coverage.jsonl per A11/A12; O1–O7 route to the wave integration gate
and STATUS reconciliation queues; no revise round is consumed.
