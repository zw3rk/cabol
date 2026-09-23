# Senior review (W1 round 1) — CU-204-vesting × karda

**VERDICT: ACCEPT** — record coverage as **`accepted-pending-route`** (parse not clean:
the pre-lock route exits 1 on the locked surface at 1:1; **`a6_confirmed: true`** — every
form in the artifact is locked-fixture/style-guide/Phase-8 sanctioned and the parse
failure is reproduced by me and logged). Zero blocking findings in all six rubric
classes; five non-blocking observations, all controller-owned, below.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh,
  fresh context; date 2026-09-22; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified this session: `git cat-file -t`
  → `commit`; `campaign.lock.json:campaign_base_commit` → same value; artifact header
  `base-commit` → same value).
- W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author lane
  (`w1-cc-0204-karda` per artifact header :11).
- Bias control: the translator's self-report is not in the repo and was not requested or
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims;
  none credited as proof. Sibling w1-r1 dossiers (CU-001/CU-021/CU-022/CU-039 karda)
  were consulted only for consistency of the wave-wide lane/date adjudications after I
  had verified the underlying facts and the pilot-t17 S-9 / STATUS.md T-16-2 rulings
  myself.
- Writes this session: only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No
  campaign ledger, artifact, companion, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged (ledgers read-only).
  Corpus read and hashed only, never executed. No `dune build`, no `make`; the parse
  gate used the pre-existing installed binary `_build/install/default/bin/karda`.

## Materials (all read this session; hashes are my own `shasum -a 256` runs — see SHA256SUMS)

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.karda`
  — 85 lines, sha256 `9a9b8139…586f` = the ask's recorded value ✓ = `coverage.jsonl`
  CU-204 karda row's `artifact_sha256` ✓.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/vesting/contracts/vesting.hl`
  — 36 lines, read IN FULL; sha256 `035686d8…0992` = the ask's expected value = header
  `source-sha256` = SOURCE.md = `catalogue-map.jsonl` CC-0204 `source_sha256` ✓. Pinned
  checkout's `LICENSE` read: "MIT License / Copyright (c) 2023 Context Solutions Inc." ✓ (A8: no GPL/AGPL).
- **Companions (audited, not credited):** SOURCE.md, LIMITATIONS.md, VERIFICATION.md of the unit.
- **Style authorities:** `sections/karda.md` (KRD-01..KRD-19, v1.1); locked exemplar
  `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33…6153`
  = `campaign.lock.json:locked_fixture_digests` ✓); Phase 8 authority
  `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab…f9bf4` = `campaign.lock.json:phase8_authority_digest`
  ✓; cited ranges 185–192, 430–445, 865–905, 906–985, 1035–1045, 1200–1220, 1260–1285 read);
  `REVIEW-RUBRIC.md`; FC06 `karda/port.karda:17-21` (KRD-09 strict-`>` attestation, read at the cited line).
- **Precedent artifacts (read in full):** CU-041 karda (`4ab4436c…5095` = the hash pinned by its
  pilot-r2 ACCEPT review ✓), CU-201 karda, CU-021 karda (`84da867c…642f` = its coverage row ✓).
- **Review records:** pilot-r2 CU-041-karda REVIEW.md (ACCEPT, a6_confirmed true), pilot-t17
  REVIEW.md §4a/§5/§8 S-7/S-8/S-9, review-log.jsonl CU-041 r1 REVISE / r2 ACCEPT and CU-201 ACCEPT rows.
- **Campaign docs:** HARNESS.md (§Surface-baseline caveat, §Baseline route evidence, route table),
  WORK-ORDER-TEMPLATE.md (lane/reviewer fill lines 111, 122), waves/W1-selection.md row 13 (:68),
  STATUS.md T-16 items (read-only).

## Source policy (fidelity baseline, my own full read)

`vesting.hl:1` `spending vesting`; `:3-7` `struct Datum { creator: PubKeyHash; beneficiary:
PubKeyHash; deadline: Time }`; `:9-12` `enum Redeemer { Cancel; Claim }`; `:14-34`
`main(datum, redeemer, context) -> Bool` with `now = tx.time_range.start` (`:16`) and a
two-arm `redeemer.switch` (`:18-33`): **Cancel** (`:19-25`) `(now < datum.deadline).trace("VS1: ")
&& tx.is_signed_by(datum.creator).trace("VS2: ")`; **Claim** (`:26-32`) `(now >
datum.deadline).trace("VS3: ") && tx.is_signed_by(datum.beneficiary).trace("VS4: ")`.

---

## Class 1 — Fidelity: **PASS** (zero blocking findings)

Line-by-line trace (every source citation in the artifact header/LIMITATIONS re-checked
against my own read of vesting.hl):

| Source element | Disposition in artifact | Verified |
|---|---|---|
| `spending vesting` (:1) | `purpose: spending` header (:8); purpose stated at the `spendingValidator` call site (:79) — KRD-03/LD-K3; no purpose swap (A9) | ✓ |
| Datum struct, 3 fields, order creator/beneficiary/deadline, `Time` (:3-7) | In-comment module shape (:55-61): "constrType tag 0 with the fields creator of type PubKeyHash, beneficiary of type PubKeyHash, and deadline of type POSIXTime, in the source field order (vesting.hl:4-6)"; Helios Time = POSIX ms → POSIXTime (authority: "POSIXTime is an arbitrary-precision integer", HTML :956-958) | ✓ |
| Redeemer enum Cancel/Claim (:9-12) | Header (:18-19, cite 9-12 correct); dispatch inexpressible — no redeemer reaches the policy (authority `spendingValidatorApply`: `result:userFunc[ctx`tx;typedDatum]`, HTML :917-925; KRD-15(4)) | ✓ |
| `now = tx.time_range.start` (:16) | `tx[`validity;`from]` documented checked view (authority HTML :977-981: closed t→t, open t→t+1 ms, infinite/malformed reject on access); header :18-20 and :38-40 state the view semantics exactly; vendored helios.js `__helios__timerange__start` = raw `field_0(field_0(field_0(self)))` (:27327-27330) — the "raw Helios reading" characterization is accurate | ✓ |
| Cancel arm (:19-25): `now < deadline` + creator signature, traces VS1/VS2 | Dropped fail-closed (KRD-17(b)), recorded in header (:45-46) and LIMITATIONS (entries 1-2, 6). My independent derivation: every source Cancel acceptance has raw now < deadline; closed bound ⇒ effective = now < deadline, open bound ⇒ effective = now+1 ≤ deadline — the VS3 guard (`effective > deadline`) fails in both, so **every** Cancel acceptance rejects, as claimed. No surrogate written; creator survives only as a documented datum field (LIMITATIONS entry 6 — code lines confirm: `creator` appears nowhere in the 11 code lines) | ✓ |
| Claim arm time leg (:28): `now > datum.deadline`, trace VS3 | `require["VS3: ";tx[`validity;`from]>datum`deadline];` (:71) — source's own strict `>` kept over the effective view (KRD-09 "keep the source's comparison direction"; FC06 `port.karda:19` attestation read: ``unlocked: ctx`tx`validity`from > d`deadline``; KRD-16's strict effective-view pin). Cite vesting.hl:28 correct | ✓ |
| Claim arm signature leg (:31): `tx.is_signed_by(datum.beneficiary)`, trace VS4 | `require["VS4: ";(datum`beneficiary) in tx`signatories];` (:73) = fixture:4 verbatim modulo message. Semantic equivalence grounded myself: vendored helios.js `__helios__tx__is_signed_by` (:26764-26774) = `any(unListData(signatories), equalsData(·, hash))` — signatory-list membership; KRD-10/authority: membership "traverses the complete decoded signatory list … every element is validated" (HTML :969-971) | ✓ |
| Conjunction `&&` (:28-31) | Two ordered `require` guards, source order (time then signature), Boolean result via `1b` + combinator conversion (KRD-07; authority :936-940) | ✓ |
| Trace labels VS1..VS4 | VS3/VS4 carried as the two distinct require messages (CU-201 helios-family mapping — verified: CU-201 karda header states "separate require guards with distinct messages carrying the source's own trace labels, 'NFT1: ' and 'NFT2: '"; CU-201 karda ACCEPT in review-log with a6_confirmed true). VS1/VS2 fall with the recorded Cancel drop. No trace facility exists in the locked surface (KRD-15 sanction list has none) | ✓ |
| Boundary classes | One-tick open-bound class (raw start == deadline: raw Helios rejects, effective view accepts) disclosed in header (:49-53) and LIMITATIONS (entry 4, "same class as CU-041/CU-021" — CU-041 r2 F1 records the open-arm t+1 reduction; CU-021 LIMITATIONS :14 records the one-tick fail-open reasoning). Claim-superset direction and Cancel-reject direction both stated; my derivation above confirms both, including the redeemer-blind extension the artifact does not hide | ✓ |

Net acceptance relation (LIMITATIONS karda entry 3 + header :46-53): "neither weaker nor
stronger" — **accurate as a set relation**: the artifact rejects every source Cancel
acceptance (not weaker) and accepts the redeemer-blind/one-tick extension classes the
source rejects (not stronger), with both directions enumerated in the same sentence.
This is precisely the wording discipline pilot-t17 §5 forced onto CU-017 cardalog and
KRD-17 requires; unlike the CU-021 sibling's blanket "nothing the source rejects is
accepted" (its r1 F-1 REVISE), CU-204's sentence names its own extension classes, so it
survives the same counterexample test. No policy-bearing literal, branch, operator, or
state transition is missing, altered, or inverted without a limitations entry. Deadline
read from the datum, never hardcoded (no digits in code lines beyond `PlutusV3`/
`VestingDatumV1`/`1b` — full read; KRD-09 DO).

## Class 2 — Surface legality: **PASS** (A3 judged by sanction, not route acceptance)

The 11 code lines (extracted by grep over non-comment lines) are the locked fixture's
own five-part skeleton with source-traceable substitutions:

- `:63` `imports:`PlutusV3`VestingDatumV1;` = fixture:2 verbatim (KRD-03(1), KRD-14; both
  module names are the fixture's own — no pseudo-import, A7 ✓).
- `:69-75` `vestingLogic:{[tx;datum] … 1b };` = fixture:3-7 shape (KRD-03(2)); lowerCamelCase
  binding (KRD-11); pure policy — only checked `tx`/`datum` values touched, no cast/constrTag/
  unwrapJust, Boolean result (KRD-04, authority :896-898, :939-940).
- `:71` require + index-at-depth `tx[`validity;`from]` + strict `>` (KRD-06/07/09/16; the
  unparenthesized comparison matches fixture:5's pattern and KRD-16's CU-041 DO example verbatim
  modulo field/message).
- `:73` require + parenthesized single-key lookup left of `in` = fixture:4 verbatim modulo message
  (KRD-06/10).
- `:74` `1b` Boolean atom (KRD-07/12; authority :936-940).
- `:79-82` multi-line `PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; vestingLogic]` =
  fixture:10-13 with qualified module reference (KRD-03(3), KRD-14 — no inline datum declaration
  anywhere; purpose at the call site, LD-K3/authority :893-902).
- `:85` `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` = fixture:16 verbatim
  (KRD-03(4)/KRD-05, explicit name-blind registration).
- Comments: one `/` per line at line start or after whitespace (KRD-02; authority q slash-comment
  rule, HTML :983-985); layer cited in the header ("translated onto the locked Karda surface",
  :15 — KRD-01); blank-line separators, **no lone-`/` lines** (grep `^/$` → 0; the CU-041 r1 F4
  defect class is absent).

Mechanical absence checks (my greps on the artifact): lone slash 0; backslash 0; percent-comment
0; pipe character 1 hit — comment prose only (`:18` "Cancel | Claim"); dot-path record access in
code 0; `+/`/`&/` 0 (no vector operations needed or used); no identity literals (KRD-12), no
redeemer dispatch, no pre-lock preamble/percent header/`on Tag:` form, no dossier algebra, no
glyph syntax, no embedded UPLC (KRD-13, A7). No cross-language leakage: code vocabulary is
exclusively q/K-shaped locked Karda; comments reference only Karda/PlutusV3 concepts and KRD rule
ids (citable per karda.md preamble; CU-041/CU-021 accepted practice).

**Module-shape dependency (recorded, sanctioned disposition):** the artifact imports the fixture's
module name while documenting a per-unit three-field shape (adds `creator`, source field order) in
comment (:55-61) — diverging from the authority's installed two-field `VestingDatumV1` (HTML
:947-953). This is the accepted CU-041 disposition: its pilot-r2 ACCEPT review ruled the identical
collision "a **recorded** pending-route gap … same disposition as round 1, which accepted it as
recorded; advisory to controller", with a6_confirmed true. CU-204 discloses it in the header AND
LIMITATIONS AND the uncertainty block ("reconcile at integration") — the disclosure is if anything
fuller than CU-041's. KRD-14 bars inline *code* redeclaration; an in-comment shape document plus
import is the only locked route, and CU-021's `HtlcDatumV1` in-comment shape (read) is the W1
sibling instance. Note for the controller (O-3): run against the installed two-field module, the
arity-2 cast would reject the source's arity-3 datum (fail-closed, not silently wrong) — the unit
shape must land in the schema registry at integration for this cell to function.

Route behavior is not the legality test (ask; HARNESS.md §Surface-baseline caveat): my control run
`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` exits 1
with the **identical** diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`
— the pre-lock lexer refuses the locked surface at its first character, so the artifact's rejection
stems from the route, not from any construct in it. Nothing here "stems from an unsanctioned
construct" (rubric §5).

## Class 3 — Idiomaticity: **PASS** (no findings)

The body is literally the locked exemplar's shape — the strongest conformity available on this
surface — with the same substitutions the accepted CU-041 artifact uses (including its
`vestingLogic` binding name). Naming lowerCamelCase (KRD-11); deadline read from the datum with
the fixture's own comment sentence reused (:65-68 mirrors fixture:1 and FC06 `refund.karda`'s
"read from the datum, never written into the source" idiom, KRD-09); guard order mirrors the
source's conjunct order (the CU-021 practice); distinct messages per guard (KRD-07); combinator
and export comments match fixture:9/:15 with the accurate "(spending)" extension (CU-041
accepted practice); header/mapping comments are thorough, source-cited to the line, and honest
about the gap. Trace-labels-as-messages ("VS3: "/"VS4: ") follows the CU-201 helios-family
mapping the lane itself flagged as a reviewer preference point — I keep it: it preserves the
source's diagnostics and the messages are distinct; fixture-canonical phrasing would lose the
source tie. No non-idiomatic-but-legal construct found; no rewrite suggestions.

## Class 4 — Honesty: **PASS** (no REJECT trigger; every testable claim audited)

| Claim (header / LIMITATIONS karda / SOURCE.md / VERIFICATION.md) | Audit result (my own checks) |
|---|---|
| Redeemer dispatch inexpressible; one-artifact lane forecloses per-path artifacts (LIM entry 1) | **True** — KRD-15(4); authority combinator passes no redeemer (HTML :917-925); unit dir holds exactly one `.karda` and SOURCE.md lists one artifact per language |
| Cancel dropped fail-closed; every Cancel acceptance rejects (LIM entry 2, header :45-46) | **True** — my own bound-case derivation above (closed and open lower bounds both fail VS3) |
| Net relation "neither weaker nor stronger" with enumerated directions (LIM entry 3, header :46-53) | **True** — incomparable acceptance sets; both extension classes (redeemer-blind, one-tick) explicitly named, not hidden; KRD-17-compliant sentence |
| One-tick class, "same class as CU-041/CU-021" (LIM entry 4) | **True** — authority open t→t+1 (HTML :977-981); CU-041 r2 F1 records the reduction; CU-021 LIMITATIONS :14 records the tick |
| Trace labels → require messages per CU-201 mapping (LIM entry 5, header :42-44) | **True** — CU-201 karda header read; CU-201 ACCEPT in review-log |
| VestingDatumV1 three-field in-comment shape vs installed two-field; CU-021/CU-041 precedent; reconcile at integration (LIM entry 7 + uncertainty 2) | **True** — authority module two fields (HTML :947-953); CU-041 accepted with per-unit `lock_until` shape (r2 review text); CU-021 artifact read. Nit (O-5): CU-021 is an unreviewed W1 sibling (its own r1 verdict is REVISE on an unrelated documentation claim), so the *accepted* precedent weight rests on CU-041 alone — which fully carries it |
| Cancel legs have no code counterpart, no surrogate; creator only a datum field (LIM entry 6) | **True** — code-line extraction: no `creator`, no time-`<` guard anywhere |
| KRD-16's off-chain driver citations do not exist in the pinned lley154 checkout; vesting/ is a Next.js app; they match cardano-templates cbc86fc5d5a2 (uncertainty 1) | **True, verified myself** — `ls …/186166e1a8df/vesting/` shows components/pages/src/package.json (Next.js), no `offchain/`; `…/cardano-templates/cbc86fc5d5a2/vesting/offchain/meshjs/vesting.ts:217,219` exists and reads "invalidBefore strictly after lockShortSlot" / "lockShortSlot + 1" exactly as KRD-16 quotes. The lane grounded strictness in the source's own `>` (vesting.hl:28) instead — correct and disclosed; the re-scope request to the controller is legitimate |
| Syntax route not run by the lane (LIM entry 8 + uncertainty 4) | Lane-behavior claim, **untestable from the repo**; consistent with the L-4 interlock (lanes do not run builds), with the controller-dated VERIFICATION.md (2026-09-23 W1 authoring gate), and with HARNESS.md's recorded baseline rejection of the locked surface |
| SOURCE.md rows: CC-0204 / Vesting / "Vesting / timelock / W0-candidate" / repo / commit / path / sha / MIT / base commit | **True** — `catalogue-map.jsonl` CC-0204 row matches every field including `source_sha256` (my shasum) and `unit_id: CU-204-vesting`; W1-selection.md :68 matches category/license/path; LICENSE file read: MIT |
| SOURCE.md "Provenance verified by lane: yes" | Lane-behavior claim, **untestable from the repo**; the provenance values themselves are all independently confirmed ✓ |
| VERIFICATION.md karda block (command/exit 1/state/diagnostic) | **True** — reproduced byte-identically (§Class 6) |
| Artifact `reviewer: queued (…)` (:12), no self-acceptance | **True** — first review round; coverage row `review: "queued (W1 round 1)"`; no CU-204 karda acceptance row in review-log.jsonl before this review |

No overstated fidelity claim, no missing limitation, no fabricated verification data. The
artifact's own header is the most self-critical document in the unit (it names its acceptance
extension classes itself). REJECT not warranted; nothing blocks ACCEPT.

## Class 5 — License/provenance: **PASS** (two non-blocking observations, both controller-owned)

Header :1-12 carries all twelve A1 tokens in the campaign order, each verified: `unit-id:
CU-204-vesting` ✓ (directory/file name, catalogue `unit_id`); `corpus-row: CC-0204` ✓
(catalogue-map `contract_id`); `source-repo: lley154/helios-examples` ✓; `source-commit:
186166e1a8dff66b1ddc6a064bc28f322e57150d` ✓ (corpus path segment `186166e1a8df` + catalogue
`source.commit`); `source-path: vesting/contracts/vesting.hl` ✓ (file exists there);
`source-sha256: 035686d8…` ✓ (my shasum); `license: MIT` ✓ (LICENSE read; catalogue; A8 clean);
`purpose: spending` ✓ (source :1; A9 preserved at the call site); `base-commit: 2c2700dcc…` ✓
(git cat-file + campaign.lock.json); `date: 2026-09-22` (see O-2); `lane: w1-cc-0204-karda`
(see O-1); `reviewer: queued (a senior review is pending; you never self-accept)` ✓ — bare
`queued` is correct for a round-1 artifact (ask; KRD-19(1): lanes write `queued`, the controller
fills after ACCEPT; the parenthetical matches the W1 sibling convention — my census: 19 W1 karda
headers carry it, and the CU-021 reviewer tied the form to the accepted CU-029 pilot header).

- **O-1 (advisory, controller integration-gate item — not a cell defect, no revise-round cost).**
  Header lane `w1-cc-0204-karda` is CC-row-based while KRD-19(2) prescribes unit-based ids
  "matching coverage.jsonl", which records `w1-cu-204-karda` for this cell (read-only inspection).
  Systematic, not this lane's deviation: my census shows every W1 karda header carries
  `w1-cc-NNNN-karda` (24/24) while every W1 coverage row carries `w1-cu-NNN-karda`; the value
  appears nowhere else in the repo, and the unit's cabol/cardalog LIMITATIONS sections state the
  token came verbatim from the work order (claim, corroborated by uniformity); lanes never see
  coverage.jsonl. The identical pilot pattern was adjudicated by pilot-t17 **S-9** (read at
  REVIEW.md:424-427: "verified as real, keep it at the integration gate") and STATUS.md **T-16
  item 2** queues the reconciliation. Sibling w1-r1 reviewers reached the same disposition
  (CU-001 O1, CU-039, CU-022 O-1; CU-021 A-2 — whose REVISE rests on a different, documentation-only
  finding). Spending a revise round on a registry-side scheme item the campaign already ruled on
  would be wrong; the header value remains unambiguous (CC-0204 ↔ CU-204-vesting per catalogue-map).
  Nit for the controller: the karda LIMITATIONS section, unlike three sibling-language sections of
  this same unit, did not flag the mismatch (S-8-grade granularity nit).
- **O-2 (advisory).** Header `date: 2026-09-22` vs SOURCE.md "Translation date: 2026-09-23",
  coverage row `date: 2026-09-23`, and the W1 authoring commit `6697c680e` (2026-09-23 13:03
  +0900). My census: **34/34** karda headers (pilot + W1) uniformly carry `2026-09-22` — a pinned
  work-order value, matching the accepted pilot convention that CU-041's r2 review already ruled
  a non-finding. Controller may normalize the convention (pinned campaign date vs wall-clock
  assembly date) at the integration gate.

## Class 6 — Parse evidence: **PASS** (reproduced exactly; A6(b) holds)

- The check the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.karda`
  → **exit 1**, stderr: `karda syntax line 1, column 1-line 1, column 1: unexpected character`
  — byte-identical to VERIFICATION.md's karda block, to the ask's recorded first diagnostic line,
  and to the coverage.jsonl row (`parse_exit: 1`, `parse_state: parse-rejected-route-prelock`,
  `gate_verdict: OK`, same diagnostic, same artifact sha).
- Control: `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
  → exit 1, **same diagnostic at 1:1** — the documented pre-lock route behavior on the locked
  surface (karda.md verification note; HARNESS.md §Baseline route evidence), not artifact-specific.
- No build performed by me (binary pre-existing; ask law: no `dune build`/`make`; the executable
  was present and current, so no stale-binary finding arises).

## A6 determination — **a6_confirmed: true**

Both limbs of rubric §5 hold: **(a) sanction** — every locked-surface form the artifact uses is
sanctioned by the locked fixture / Phase 8 authority / style guide (Class 2 form-by-form; the
rejection stems from the pre-lock lexer refusing the locked surface at 1:1, identical for the
fixture itself, not from any construct in the artifact); **(b) reproduction + logging** — exit 1
reproduced by me this session and logged byte-identically in VERIFICATION.md and coverage.jsonl.
Per the ask's verdict law: ACCEPT, recorded **`accepted-pending-route`**.

## Findings (all non-blocking; no correction required from a revise lane)

- **O-1** lane-token scheme mismatch (header `w1-cc-0204-karda` vs coverage `w1-cu-204-karda`,
  KRD-19(2)) — wave-wide, work-order-pinned, adjudicated to the integration gate by pilot-t17 S-9
  + STATUS.md T-16-2. Controller-owned. Evidence: my header census (24/24 W1 karda), coverage.jsonl
  row, pilot-t17 REVIEW.md:424-427.
- **O-2** date token 2026-09-22 (header) vs 2026-09-23 (SOURCE.md/coverage/commit) — uniform
  pinned convention across 34/34 karda headers. Controller-owned convention call.
- **O-3** module-shape reconciliation queued: the unit's three-field `VestingDatumV1` (adds
  `creator`, source field order, header :55-61) must land in the schema registry at integration;
  against the installed two-field module the cell fail-closes (arity-2 cast rejects the arity-3
  datum), it does not silently mis-decode. Disclosed per the accepted CU-041 disposition (its r2
  advisory 1 named the same registry decision). Controller-owned.
- **O-4** KRD-16 citation re-scope (the lane's own flagged uncertainty, verified true by me):
  KRD-16's grounding citations `vesting/offchain/meshjs/vesting.ts:217,219` /
  `vesting/offchain/pycardano/vesting.py:452,474` are cardano-templates files (verified present
  there, text matching the quote), absent from this unit's lley154 pin (no `vesting/offchain/`).
  The artifact correctly grounds its strict `>` in the source's own operator (vesting.hl:28) per
  KRD-09; the style-guide ground paragraph could name the repository to avoid implying the
  citations are row-local. Controller-owned (style guide is not mine to edit).
- **O-5** minor citation nit: LIMITATIONS entry 7 cites "CU-021/CU-041 precedent" for the
  per-unit module shape; CU-021 is an unreviewed W1 sibling (its own r1 review, verdict REVISE,
  rests on an unrelated documentation claim and orders the artifact untouched). The load-bearing
  accepted precedent is CU-041 (pilot-r2 ACCEPT), which fully sanctions the treatment. No cell
  action; noted so the controller does not read CU-021 as accepted authority.

## Checks run (this session; commands and results)

1. `shasum -a 256` artifact → `9a9b8139…586f` = ask value = coverage.jsonl `artifact_sha256` ✓
2. `shasum -a 256` corpus `vesting.hl` → `035686d8…0992` = ask/header/SOURCE.md/catalogue-map ✓; file read IN FULL (36 lines)
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (= VERIFICATION.md = ask = coverage row) ✓
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (route-prelock control) ✓
5. `shasum -a 256` fixture → `ad279f33…6153` = campaign.lock.json `locked_fixture_digests.family_vesting_claim.karda` ✓; Phase 8 HTML → `454ed2ab…f9bf4` = `phase8_authority_digest` ✓
6. `git cat-file -t 2c2700dcc…` → `commit`; campaign.lock.json (python, read-only) → base commit + digests ✓
7. Authority extraction (`sed -n` at 185-192, 430-445, 865-905, 906-985, 1035-1045, 1200-1220, 1260-1285): effective-view bound rule, slash-comment rule, adapter/combinator code, require semantics, installed VestingDatumV1 two-field module, entry-selection rule, frozen extension list, open identity-literal decision ✓
8. Form greps on the artifact: `^/$` → 0; `\\` → 0; `^\s*%` → 0; `|` → 1 (comment :18 only); dot-paths in code → 0; `+/`/`&/` → 0; non-comment code lines extracted (11 lines) and matched form-by-form against the fixture ✓; `wc -l` → 85
9. Fidelity derivations (mine, from source + authority text): Cancel-acceptance ⇒ artifact-reject on closed and open bounds; Claim-acceptance ⇒ artifact-accept on both; one-tick and redeemer-blind extension classes exactly as disclosed ✓
10. Vendored helios.js (text inspection only, never executed): `__helios__tx__is_signed_by` :26764-26774 = signatory membership ✓; `__helios__timerange__start` :27327-27330 = raw triple field_0 ✓
11. Pinned lley154 checkout: `ls vesting/` → Next.js layout, no `offchain/` ✓; `LICENSE` → MIT ✓; cardano-templates cbc86fc5d5a2: `vesting/offchain/meshjs/vesting.ts:217,219` exists, text matches KRD-16's quote ✓
12. Precedent reads: CU-041 karda artifact (hash = its r2 review pin) + pilot-r2 REVIEW.md in full; CU-201 karda artifact (trace-label mapping); CU-021 karda artifact + LIMITATIONS :14; review-log.jsonl CU-041 r1/r2 + CU-201 rows; pilot-t17 REVIEW.md §4a/§5/S-7/S-8/S-9; FC06 `port.karda:17-21`
13. Ledger reads (read-only): coverage.jsonl CU-204 (five rows) + CU-021 karda row; catalogue-map.jsonl CC-0204 row; STATUS.md T-16 items; review-log.jsonl (80 lines, karda precedent rows)
14. Header-token census over all 34 `.karda` artifacts: `date` 34× `2026-09-22`; `reviewer` 14 bare `queued` / 19 W1 parenthetical / 1 variant; `lane` — every W1 unit `w1-cc-NNNN-karda`
15. waves/W1-selection.md :68 (CU-204 row metadata) + :86 (timelock ladder) ✓; WORK-ORDER-TEMPLATE.md :111 `<C> lane: <LANE-ID>`, :122 reviewer-fill rule ✓
16. Sibling w1-r1 karda dossiers (CU-001/CU-021/CU-022/CU-039) — verdict lines + lane/date rulings read for consistency after my own S-9/T-16-2 verification ✓

## Not checked / not run

- No `dune build`, no `make` (ask law); no route other than `karda check` on the artifact and the fixture control.
- Sibling-language artifacts (.abas/.cabol/.clog/.pascard) of CU-204 are other reviewers' scope; their LIMITATIONS sections were read for cross-reference of karda claims only.
- Lane-behavior claims ("provenance verified by lane", "route not run by the lane") are untestable from the repo and were treated as claims, not proof.
- The W1 work orders themselves are not in the repo; the "token pinned by the work order" inference rests on lane testimony (cabol/cardalog LIMITATIONS) + my 24/24 uniformity census.
- Helios semantics grounded by text inspection of the pin's vendored helios.js only; no Helios toolchain run; whether open lower bounds are ledger-reachable was not adjudicated (the cardalog sibling says real contexts do not carry them) — immaterial: the disclosure is accurate under both readings.
- vodka 0.1.23 not re-fetched: CU-204's source uses raw operators, no helper; KRD-16's helper pins were verified in the pilot-r2/t17 records I read, and the artifact's grounding path (source's own `>`) does not depend on them.
- The locked karda lexer does not exist at the base commit (route is pre-lock); all locked-surface judgments are sanction-based per A3, as the ask directs.
- Translator self-report: absent from the repo, not requested or reconstructed (bias control).
- Corpus code never executed; corpus tree never written.

## Compliance

Only this dossier directory was written (`REVIEW.md`, `SHA256SUMS`). No campaign ledger
(campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
STATUS.md), artifact, companion, `src/`, `test/`, `Makefile`, `examples/` file, migration
dossier, or corpus file was created, modified, or staged; git commands read-only; no branch
change. Findings are evidence-cited per L-5; the verdict is returned to the workflow script —
A11/A12 recording is the controller's action, not mine.
