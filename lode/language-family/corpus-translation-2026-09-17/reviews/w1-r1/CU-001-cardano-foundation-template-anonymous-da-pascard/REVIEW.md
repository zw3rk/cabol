# Senior review — CU-001-cardano-foundation-template-anonymous-da x pascard (W1 round 1)

**VERDICT: ACCEPT** — record as `accepted` (route parses clean, exit 0 reproduced; no
pending-route state needed). `a6_confirmed: true`. Zero blocking findings in all six
rubric classes; seven non-blocking observations recorded below, three of them
integration-gate/controller reconciliation items in classes the lane disclosed itself.

- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
- Campaign: `CARDANO-CONTRACT-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17` plan, T-14/T-21, W1 review round 1
- Reviewer identity: model `qwen3.8-max` (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh
  context, reasoning xhigh; date 2026-09-22; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author (independent spawn);
  the translator's self-report was not in the repo, was not requested, and was not reconstructed.
  SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited against
  reality; none was credited as proof.

## Bytes under review (pinned in SHA256SUMS beside this file)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.pascard`
  sha256 `1cd9727e493cb0760a59f0e4611bdef618e7ebb927c7154fc6208a8ca4363c4a` — verified by me
  (`shasum -a 256`), matches the review ask, the coverage.jsonl row, and disk.
- Source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/anonymous-data/onchain/aiken/validators/anonymous-data.ak`
  sha256 `289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09` — verified by me,
  matches the ask, `units.jsonl` CC-0001, and `catalogue-map.jsonl` CC-0001. Source read in full
  (65 lines). Corpus never executed, never written.

---

## Class 1 — Fidelity (blocking): PASS

The source is one Aiken validator with two purposes: `mint(id, policy_id, tx)` (commit,
anonymous-data.ak:17-37) and `spend(_datum_opt, nonce, oref, tx)` (reveal, :43-60), with
`else(_) { fail }` (:62-64). The artifact is a spending-purpose shell whose body is a bare
`accept` (.pascard:57-63). Every policy-bearing element of the source is accounted for — either
in the artifact or in a LIMITATIONS entry whose rule citation I independently verified:

| Source element | Lines | Disposition | Verified against |
|---|---|---|---|
| M1 `token_minted(mint, policy_id, id, 1)` | :20 | dropped leg; `MintsExactlyOne` deliberately NOT reused (evidenced only under `purpose minting`, FC04:3,6; would render the other leg under the wrong purpose) | LIMITATIONS pascard :71; CU-084 accepted header :28-32 same reasoning; PAS-03 DON'T (purpose never swapped) |
| M2 output-scan `quantity_of == 1` + `InlineDatum` presence | :22-34 | dropped leg; independently inexpressible (no `Outputs`/output-scan form in either register; PAS-12 DON'T; PAS-15(8),(12)) | LIMITATIONS :72; my full-register read (13 files) — zero output/value-scan forms |
| S1 `find_input(inputs, oref)` own-input lookup | :51 | gap: no own-input accessor in either register (PAS-15(8),(12)) | LIMITATIONS :68; register read: only `SignedBy`/`Validity`/`ValuePaidToAtLeast`/`AuthoritySpent`/`MintsExactlyOne`/`CountUnique(…Signatories…)`/`Redeemer.{Sha256,Message}` are evidenced |
| S2 `expect [(_policy_id, committed_id, 1)] = value |> value_tokens` | :53-54 | gap: no Value decomposition form (PAS-15(12)) | LIMITATIONS :68; register read — `Value.`/`covers`/`Singleton` appear nowhere |
| S3 `list.any(extra_signatories, fn(pkh) { blake2b_256(concat(pkh, nonce)) == committed_id })` | :56-59 | gap: blake2b and byte-concat unevidenced (PAS-13 DON'T names `blake2b…` explicitly; only `Context.Redeemer.Sha256` exists, FC06:18); no function literals (PAS-15(7)); no equality operator — only `>=` is evidenced (FC03:6, PAS-15(11)); no fixed pkh exists to feed `SignedBy` — the source's signer is existential and computed, so a PAS-08 datum/const approximation would require inventing a key hash (PAS-21(3) DON'T) | LIMITATIONS :69; register greps: `blake/concat/Append/nonce/Bytes/fn` → zero hits across all 13 register files |
| spend datum ignored `_datum_opt: Option<Data>` | :44 | nothing to render; artifact binds no datum (`params Context`) — correct: declaring a datum record would fabricate an ABI + constraints the source never enforces (field types beyond `PaymentKeyHash`/`Integer` unevidenced, PAS-15(10)) | artifact :60; register read |
| redeemer = bare `ByteArray` nonce, no constructors | :45 | PAS-18 untriggered — no enum exists whose wire order could shift; no case dispatch written — correct | LIMITATIONS :73; PAS-18 text (governs declared constructor order only) |
| `else(_) { fail }` | :62-64 | represented by the `purpose spending` clause pinning | artifact :51,59; CU-019 accepted precedent (header: "The Aiken else branch, which fails every other purpose, is the purpose pinning of this artifact") |

**No expressible fragment was missed.** I enumerated every evidenced `require` form against the
source's spend policy: `SignedBy` needs a fixed/datum pkh (none exists — anonymity is the design);
`Sha256` is a different hash builtin with a different operand shape (forcing it would swap a
policy-bearing operator — exactly the T-17 F-1/F-2 error class, and CU-022's selection rationale
treats hash-builtin identity as policy-bearing); `MintsExactlyOne`/`AuthoritySpent` belong to the
mint leg and are evidenced under `purpose minting` only (and a reveal tx does not mint at all, so
importing them would reject every compliant reveal — stronger-than-source on the wrong axis);
`CountUnique(… in Set)` needs a declared fixed set (none exists); `ValuePaidToAtLeast`/validity
predicates map to nothing in the source. The expressible subset of the spend leg is therefore
empty, and the shell alone is the maximal faithful rendering — the header's claim
(.pascard:33-34) verified.

**Purpose never swapped:** the spending leg is rendered under `purpose spending`; the minting leg
is dropped as a disclosed alternative (.pascard:14-18), matching the ask's dual-purpose rule and
the accepted CU-005 dual-handler precedent (auction source with a minting START branch rendered
spending-only; r2 ACCEPT in review-log.jsonl). All five sibling language sections of
LIMITATIONS.md render/attempt the spending leg — the unit's subject choice is consistent.

**Posture ruling (PAS-19 assigns this to review — this is my ruling):** the documented fail-open
bare accept is the correct posture. Rung (a) expressible-subset is empty (verified above). Rung
(b) fail-closed is unreachable on this surface: `reject` appears in no register file (my grep:
zero hits; PAS-07/PAS-15(4) say the same), a body without `accept` is unevidenced, and every
fail-closed spelling I could construct requires fabrication — the 56-zero `SignedBy` sentinel is
sanctioned only as a placeholder for a real source validator parameter (CU-019 usage; PAS-21(3)),
and CU-001 has none, so using it would invent a signer constraint and misreport the acceptance
relation. Rung (c) documented fail-open plus the PAS-19 closing sentence ("when the whole policy
is inexpressible the LIMITATIONS record must say so and review sets the posture") is the
sanctioned path, and the accepted CU-084 pascard is the shape-identical precedent (bare accept,
spending shell 4, "a recorded deviation, not a silence"; pilot-r1 ACCEPT, a6_confirmed true,
state corrected to `accepted` by T-17 F-4). The required net-acceptance-relation sentence is
present and accurate: "bare accept fails OPEN vs the source spend entry (strictly weaker —
accepts a superset)" (LIMITATIONS :70; header .pascard:34-38 says the same). Caveat stated for
the record: fail-open on a spending validator would let the marker UTxO be spent without the
preimage if deployed — this artifact is a translation-corpus record, the deviation is disclosed
twice (header + LIMITATIONS), and the sibling languages fail closed where their surfaces allow,
so the unit-level story is coherent.

The header's characterizations of the source are accurate in every particular I checked against
the source text (asset name = redeemer id :17-20; hash convention stated but never re-checked
on-chain — source comments :9-11 only; inline datum payload never inspected :30; committed id
recovered from value not redeemer :39-41,53-54; existential signer :56-59; datum ignored :44).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is authority-sanctioned; A3 judged by sanction, not route behavior:

- Shell = PAS-17 shell 4 "bare era+purpose minimal", token-for-token the accepted CU-084 form:
  `program N;` / `plutus v3` / `purpose spending` / `params Context` / `begin` / `  accept` /
  `end.` — artifact :57-63 vs CU-084 `.pascard:48-54` (clause order and punctuation identical;
  no semicolons after era/purpose/params clauses, matching FC07:2-3 route-register evidence and
  both accepted pilot shell-4 artifacts CU-084/CU-201). No shell hybridization (the round-1
  systematic failure PAS-17 pins shut) — one shell, kept exactly.
- `(** … *)` provenance header: PAS-02 (FC05/FC06 form + campaign A1 fields).
- `purpose spending`: PAS-03 (FC07:3 evidence); Phase 8 authority: "Each entry has one consistent
  source-derived purpose contract" (PHASE8-DESIGN-ACTIONS.html, extracted text :70-71); purpose
  not swapped, per PAS-03 DON'T.
- Bare final `accept` with no semicolon: PAS-07 (FC00:4).
- Program name `CardanoFoundationTemplateAnonymousData`: PascalCase per PAS-14, unit-slug
  derived (trailing directory truncation "-da" completed to "Data", matching the row title
  "Anonymous data"); the controller's own gate record and this review's ask pin the same
  diagnostic name.
- No invented syntax, no cross-language leakage (Aiken snippets appear only as quoted source
  documentation inside the header comment — same convention as the accepted CU-084 header), no
  pseudo-imports (shell 4 carries no `uses`), no embedded UPLC (A7 clean).

The artifact parses clean on today's route, which is expected, not suspicious: the style guide's
parse-gate note says route-register artifacts "are expected to parse" (sections/pascard.md:383-384),
and HARNESS.md records that the route at the campaign base rejects the locked fixture itself
(`[PASC-E2001]` at fixture :2:5) while shell-4 forms carry no locked-register-only constructs.
The forms used here are sanctioned by the style guide's own enumeration (PAS-17 v1.1) regardless
of route acceptance.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical minimal exemplars: FC00's body verbatim plus the FC07
era/purpose clauses; lowercase keywords; two-space indent; PascalCase program name; header block
in the FC05/FC06 campaign form. The header's length (~42 lines of prose) matches the accepted
CU-084 precedent for gap-dense artifacts and is required in substance by PAS-02/PAS-19/PAS-20
disclosure duties. No non-idiomatic-but-legal constructs found; no rewrite suggestions owed.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, nothing hidden, no fake verification data:

- All rule citations in the header and the LIMITATIONS pascard section (:67-76) resolve to rule
  texts that say what the lane claims (PAS-01/02/03/07/08/12/13/14/15(4,7,8,10,11,12)/17/18/19/20/21
  checked one by one against sections/pascard.md).
- All four precedent claims verified against the precedent bytes and the ledger: CU-084 (shell 4 +
  bare accept + "recorded deviation, not a silence"; pilot-r1 verdict ACCEPT, `"a6_confirmed": true`,
  T-17 F-4 state `accepted`), CU-019 (purpose-pinning-for-else-fail wording; r2 ACCEPT), CU-005
  (dual-handler spending-only subject choice; r2 ACCEPT), CU-201 (shell 4 minting; r2 ACCEPT) —
  review-log.jsonl rows read.
- VERIFICATION.md pascard section (exit 0, parsed-clean, diagnostic) byte-matches my independent
  reproduction (§ Class 6). coverage.jsonl row matches disk sha256, exit, state, and diagnostic.
- The fail-open direction is stated twice, unambiguously, with the net-relation sentence PAS-19
  demands; no "fail-closed" claim is made (the false-claim failure mode the CU-017 cardalog
  round-1 review punished).
- The lane proactively surfaced two conflicts against its own interest: (1) `units.jsonl` CC-0001
  `reason` asserts "signer/blake2b commitment logic expressible under locked surface" — I verified
  the assertion is false for the pascard surface specifically (PAS-13 DON'T names `blake2b…` as
  unevidenced; my register greps find zero blake/concat hits), and the lane correctly recorded the
  gap instead of forcing a Sha256 surrogate (LIMITATIONS :76); (2) its own lane-id token violates
  PAS-21(2) because the work order pinned it (:76). Both disclosures check out. No REJECT-grade
  pattern; honesty granularity matches the pilot's.

## Class 5 — License/provenance (blocking): PASS (one integration-gate reconciliation item, O-2)

Header A1 field audit (.pascard:44-55), field by field: `unit-id` ✓ (matches directory/ledger);
`corpus-row: CC-0001` ✓ (catalogue-map.jsonl); `source-repo`/`source-commit`/`source-path` ✓
(identical to units.jsonl and catalogue-map CC-0001 pin); `source-sha256` ✓ (I recomputed it from
the corpus file); `license: MIT` ✓ — repo-root LICENSE of the pinned checkout reads "MIT License /
Copyright (c) 2025 Cardano Foundation" (verified); the workspace `anonymous-data/onchain/aiken/aiken.toml:5`
declares `license = "Apache-2.0"` — the duality is already of record (units.jsonl notes; STATUS.md
T-16 item 3 "row-of-record MIT kept"); both permissive, A8 clean (no GPL/AGPL). `purpose: spending`
✓ — correct per the T-17 S-3 adjudication (header `purpose:` records the artifact's own entry
purpose), with the source's dual nature disclosed in prose (.pascard:2-3,14-18). `base-commit:
2c2700dcc…` ✓ (exists: `git cat-file -t` → commit; equals the campaign pin). `date: 2026-09-22` —
present; work-order-pinned token, see O-3. `lane: w1-cc-0001-pascard` — present; work-order-pinned
token in conflict with coverage.jsonl's key, see O-2. `reviewer: queued` ✓ — correct for a
round-1 artifact per PAS-21(1) and the work-order template :122 (lanes always write `queued`;
only the controller fills it after ACCEPT); the ask's rule agrees (queued-plus-reviewer-id only
after an earlier round — this is round 1). SOURCE.md carries row id, repo, pin, path, source
sha256, license, base commit, date, and the pascard artifact path — all ✓ against the ledgers.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for pascard: command
`dune exec pascard -- parse <artifact>` (via `_build/install/default/bin/pascard`), exit 0,
mechanical state `parsed-clean`, diagnostic `name: CardanoFoundationTemplateAnonymousData |
params: [Context] | body: [accept]`. I reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.pascard
name: CardanoFoundationTemplateAnonymousData
params: [Context]
body: [accept]
EXIT=0
```

Exit 0; first diagnostic line `name: CardanoFoundationTemplateAnonymousData` — byte-identical to
VERIFICATION.md and to the coverage.jsonl row (`parse_exit: 0`, `parse_state: parsed-clean`,
`diagnostic: name: CardanoFoundationTemplateAnonymousData`). No build was run (forbidden); the
pre-existing binary is not stale for this gate — it parses successfully and its output matches
the controller's recorded gate.

**A6 determination: `a6_confirmed = true`.** Every form the artifact uses is authority-sanctioned
(PAS-17 shell 4 citing the accepted CU-084/CU-201 forms; PAS-02; PAS-03/FC07; PAS-07/FC00), and
there is no parse failure to reproduce (exit 0). Because the route accepts, the record should be
plain `accepted`, not `accepted-pending-route`.

---

## Non-blocking observations (no artifact correction required)

- **O-1 (posture, recorded as ruling):** documented fail-open bare accept confirmed as the
  PAS-19-correct posture for this artifact; see Class 1 for the full ruling and the deployment
  caveat. Evidence: LIMITATIONS :70; header :33-42; CU-084 precedent; register greps (no reject
  form exists).
- **O-2 (lane token — integration-gate reconciliation, controller-owned):** header :54
  `lane: w1-cc-0001-pascard` (CC-row-based, the class PAS-21(2)/S-9 retires) vs coverage.jsonl
  lane key `w1-cu-001-pascard`. Wave-wide, not artifact-specific: my census shows all 24 W1
  pascard headers carry `w1-cc-NNNN-pascard` while all coverage rows carry `w1-cu-NNN-pascard`;
  ≥2 lanes disclose the pin came verbatim from the work order (LIMITATIONS pascard :76, karda :63).
  Disposition follows the recorded adjudication pilot-t17 S-9 (reviews/pilot-t17/REVIEW.md:424-427:
  "verified as real, keep it at the integration gate") and STATUS.md T-16 item 2. I therefore do
  NOT score this as a class-5 artifact finding: the lane cannot deviate from its work-order pin,
  and the campaign's own whole-pilot review assigned this mismatch class to the wave integration
  gate. If the controller wants header-side normalization it should be applied as a
  controller-owned wave-wide amendment, not through per-artifact revise rounds.
- **O-3 (date token):** header :53 `date: 2026-09-22` is the work-order-pinned campaign date, not
  the authoring calendar date (W1 authoring commit `6697c680e` is dated 2026-09-23; verified via
  `git log -1`). All five siblings and every pilot artifact carry the same pinned token; the
  pascard and cardalog lanes both disclose the pin. Consistent campaign convention — no action
  owed by this artifact.
- **O-4 (ledger annotation, controller-owned):** `units.jsonl`/`catalogue-map.jsonl` CC-0001
  `reason` claims the blake2b commitment logic is "expressible under locked surface"; that T-07
  selection judgment is false for pascard (PAS-13; my register greps). The lane surfaced the
  conflict and recorded the gap honestly (LIMITATIONS :76). I write no ledgers; the controller
  may wish to annotate the row at the integration gate so later waves do not re-inherit the
  claim. (Note the claim may hold for other surfaces — the cabol section reports
  `FUNCTION BLAKE2B-256/APPEND-BYTES` exist there — so this is a per-language granularity issue
  in the row, not fabrication.)
- **O-5 (wording, non-blocking):** header :15-16 "the leg the W1 selection names" is
  interpretive: W1-selection.md:60 describes the unit as "reveal requires the signer to
  reconstruct the hash" and defers "mint-token adjacency to W3" but does not literally spell
  "spending" for this lane; SOURCE.md's pascard section records "Purpose (source): spending".
  The substantive disclosure (dual-purpose source, minting leg dropped deliberately) is complete
  in both header and LIMITATIONS, so nothing turns on the phrasing. Related controller-doc
  consistency note: SOURCE.md's per-language "Purpose (source)" spellings differ across sections
  (`spending` for pascard vs `spending/minting` / `minting+spending` elsewhere) — the S-3
  adjudication governs the artifact token (correct here); SOURCE.md is the controller's assembly.
- **O-6 (license duality, informational):** repo-root LICENSE = MIT (verified) vs workspace
  aiken.toml = Apache-2.0 (verified, :5); row-of-record MIT kept per STATUS.md T-16 item 3; both
  permissive — A8 satisfied.
- **O-7 (citation granularity, informational):** LIMITATIONS :67 cites PAS-20 ("row-subject
  selection rule for contract-free rows") for the subject choice on a row that does contain an
  on-chain validator; the governing requirements (disclose the choice + dropped alternative,
  keep the unit consistent) are met regardless, and the header additionally cites PAS-01 for the
  no-sibling-split constraint accurately.

## Checks run (this session, exact commands/paths)

1. `shasum -a 256` on the artifact → `1cd9727e…c4a` = ask/coverage pin. On the corpus source →
   `289036d3…d09` = ask/units/catalogue pin.
2. Read in full: corpus source (65 lines); artifact (63 lines); REVIEW-RUBRIC.md;
   sections/pascard.md (all PAS-01..PAS-21); locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`; all 12 route-register examples
   `examples/family/contracts/FC0*/pascard/*.pascard` (complete surface census); SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md of CU-001.
3. Parse gate reproduced: `_build/install/default/bin/pascard parse <artifact>` from
   `/Users/angerman/Projects/zw3rk/cabol` → exit 0, `name: CardanoFoundationTemplateAnonymousData`
   / `params: [Context]` / `body: [accept]` (output above).
4. Systematic greps over the 13 register files for `blake|concat|Append|[Ss]ha|reject|Value\.|covers|Singleton|OwnInput|own_input|find_input|Outputs|Mint|nonce|Bytes|ByteArray|Signatories|fn|function`
   → hits only: FC06 `Sha256` (:18), FC04 mint forms (:3,5,6), FC03 `Signatories … >= 2` (:6),
   FC05 `ValuePaidToAtLeast` (:19). Confirms every claimed capability gap.
5. Precedent artifacts read: CU-084 pascard (full), CU-201 pascard (full), CU-019 pascard
   (header+body), CU-005 pascard (body); verdicts pulled from
   `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (CU-084 r1 ACCEPT a6_confirmed:true;
   CU-005/CU-019/CU-201 r2 ACCEPT; pilot-t17 F-4 row).
6. Ledgers read-only: `units.jsonl` CC-0001 row; `catalogue-map.jsonl` CC-0001 row;
   `coverage.jsonl` five CU-001 rows (pascard row: sha256 = disk, exit 0, parsed-clean, lane
   `w1-cu-001-pascard`, review `queued (W1 round 1)`); `review-log.jsonl` (80 rows);
   `STATUS.md` (T-16 items 1-4, S-3 adjudication, pilot tallies).
7. `waves/W1-selection.md` CU-001 row (:60) and wave rationale read; pilot-t17 REVIEW.md S-9
   (:424-427) and S-3 (:180,:396) read; WORK-ORDER-TEMPLATE.md lane/reviewer pin lines (:111,:122).
8. Phase 8 authority: `PHASE8-DESIGN-ACTIONS.html` extracted to text and searched
   (purpose-contract doctrine :67-75; "The locked PasCard fixture is normative" :630; PasCard
   actions :620-630).
9. Corpus license files: pinned checkout `LICENSE` (MIT) and
   `anonymous-data/onchain/aiken/aiken.toml:5` (Apache-2.0).
10. Token censuses: `grep -h "lane:"/"date:"/"reviewer:"` across all unit pascard artifacts
    (24 W1 + pilot) and across the five CU-001 siblings (purposes: pascard `spending`; siblings
    `spending/minting` | `minting+spending` — all render the spending leg per LIMITATIONS).
11. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`;
    `git log -1 6697c680e` → authoring commit dated Wed Sep 23 2026.
12. HARNESS.md baseline section (route rejects the locked fixture at the base commit,
    `[PASC-E2001]` fixture :2:5; route-register expected to parse).

## NOT checked / out of scope

- No `dune build`, no `make`, no compilation past the `parse` subcommand (forbidden by the ask);
  the pre-existing `_build/install/default/bin/pascard` was used as-is and behaved consistently
  with the controller's gate record, so I have no evidence of staleness — but I did not and
  cannot certify the binary matches base-commit sources without building.
- Sibling artifacts (.abas/.cabol/.clog/.karda) were not reviewed — other reviewers' scope; I
  read only their header tokens and LIMITATIONS sections for cross-consistency.
- vodka 0.1.23 helper sources (`token_minted`, `value_tokens`) are not vendored in the corpus
  snapshot; I grounded the source semantics in the validator's own comments (:9-12,:39-42) and
  code, which I read in full. The pascard artifact's characterizations match the source text
  itself, so nothing in my verdict rests on unvendored library semantics.
- No corpus code was executed (law); corpus root was read-only throughout.
- The W1 work-order document itself is not in the repo; the work-order-pin claims (lane id, date,
  program name) are corroborated indirectly: the wave-wide token census (all 24 units uniform),
  the template's pin slots (:111,:122), and two independent lane disclosures.
- No campaign ledger, migration dossier, src/, test/, Makefile, or examples/ file was written;
  my only writes are this REVIEW.md and SHA256SUMS in this dossier directory.

## Verdict

**ACCEPT** — zero blocking findings across all six classes. Record the coverage row as
`accepted` (parse-clean, exit 0 reproduced by reviewer), `a6_confirmed: true`. O-2/O-3/O-4 are
controller-side integration-gate items; O-1 is my PAS-19 posture ruling (documented fail-open
confirmed); O-5/O-6/O-7 are informational. No revise round is owed.
