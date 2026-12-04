# Senior review — CU-111-opshin-example-simple-script × karda (W1 round 1, T-14/T-21)

**VERDICT: ACCEPT** — zero findings in all six rubric classes. Record as
**accepted-pending-route** per plan A6 / rubric §5: the base-commit karda route
rejects the locked surface (reproduced below, identical to the locked fixture's
own rejection), every locked-surface form the artifact uses is sanctioned, and
the failure is logged in VERIFICATION.md. Re-verify at the wave integration gate.

- **a6_confirmed: true** — see §7.
- Revise rounds used: 0 of 2.
- Three non-blocking observations for the controller (§8): O-1 lane-token
  convention conflict (cohort-wide, work-order-directed), O-2 header date token,
  O-3 SimpleScriptV1 module provisioning. None is an artifact defect; none
  requests an artifact change through a revise lane.

## 0. Reviewer identity and independence

- Reviewer model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh. Date: 2026-09-22. Reviewer is not the author lane (plan I-6,
  L-5); W1 review round 1.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  equal to `campaign.lock.json`'s `campaign_base_commit` and an ancestor of HEAD
  (`git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0; HEAD =
  `6697c680e`, the W1 authoring commit).
- Bias control (plan §9): the translator's self-report is not in the repo and was
  not requested or reconstructed. SOURCE.md / LIMITATIONS.md were treated as
  claims under audit only; every testable claim was checked against the pinned
  source, the corpus catalogue/manifest, the style authorities, the ledgers, or
  my own command runs, and none was credited as proof. I did not read the
  sibling w1-r1 REVIEW.md verdicts (the CU-111 adabasic/cardalog dossiers exist;
  independence); the pilot-r1 CU-148-karda dossier was read as the cited
  precedent and format model only.
- Writes: only this REVIEW.md and the sibling SHA256SUMS, inside
  `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-111-opshin-example-simple-script-karda/`.
  No ledger touched (units/coverage/catalogue-map/campaign.lock/review-log/STATUS
  read-only); no src/test/examples/Makefile edit; no corpus write; no corpus
  code executed; no dune build / make run.

## 1. Materials

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.karda`
  — sha256 `1e427490ae308eac79adce779d2882a2270823f2df1c95f1d3abe3c3488ed2f2`,
  verified by my own `shasum -a 256`; matches the ask and coverage.jsonl's
  `artifact_sha256`. 83 lines, ASCII text, 0 tabs, ends `];\n` (`od -c`).
- Source of record (read in full, 117 lines):
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/simple_script.py`
  — sha256 `768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c`,
  verified by my own `shasum -a 256`; matches the ask, artifact header line 6,
  SOURCE.md, units.jsonl `source_sha256`, and manifest row CF-0013373
  (commit_sha `870817746fec…`, contract_ids include CC-0111).
- Companions under audit: SOURCE.md, LIMITATIONS.md (karda § lines 53–66),
  VERIFICATION.md (karda block lines 30–35) in the unit directory. Sibling
  .abas/.cabol/.clog/.pascard artifacts exist; not reviewed (other reviewers'
  scope).
- Authorities: `REVIEW-RUBRIC.md`; `sections/karda.md` (KRD-01…KRD-19, v1.1 —
  committed `e7d9a30f7` 2026-09-23 09:12, before the W1 authoring commit
  `6697c680e` 2026-09-23 13:03, so v1.1 was in force for W1); locked exemplar
  `test/family/locked_fc01/family_vesting_claim.karda` (sha256
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — my
  shasum matches karda.md lines 5–6); Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` —
  my shasum matches karda.md's `454ed2ab…f9bf4`); `HARNESS.md` §Baseline route
  evidence; `WORK-ORDER-TEMPLATE.md` §7 header block; FC00–FC07 karda examples
  (pre-lock layer per karda.md two-layer rule).
- Precedents: pilot-r1 CU-148-karda REVIEW.md (ACCEPT, accepted-pending-route;
  module-import disposition + observation O-1); CU-112 karda artifact (same
  repo/commit sibling, r1-ACCEPT per karda.md KRD-16 ground note); CU-089
  LIMITATIONS.md (validity upper-bound gap precedent).

## 2. Class 1 — Fidelity (blocking): PASS, no findings

The source is a six-constructor `Script` union (CONSTR_ID 0–5,
simple_script.py:5–41) plus a recursive interpreter `validate_script`
(:54–108) and `validator(script, context)` asserting the tree against
`context.transaction.signatories` and `context.transaction.validity_range`
(:113–116). The tree is the contract's build-time parameter (:111–112 comment).

- **The rendered leg is exact:** the RequireSignature arm (:60–61
  `res = script.vkeyhash in signatories`) becomes artifact:71
  `require["Simple Script validation failed!";(datum`vkeyhash) in tx`signatories];`
  — same membership semantics (authority 969–971: membership traverses the
  complete decoded signatory list, every element validated, no cap; quoted
  verbatim in header lines 45–47), same polarity (require aborts on false,
  authority 939–941), and the source's own validator assert message (:116)
  preserved character-for-character. Field name `vkeyhash` is the source's
  (:8); constr tag 0 is the source's CONSTR_ID (:7), stated in the header's
  module contract (lines 33–35).
- **Every dropped element is recorded, nothing silent** (per ask: judge the
  recording, not the gap):
  1. Constructor dispatch over the six variants — LIMITATIONS karda bullet 55
     (KRD-15(4): in-policy dispatch is pre-lock-route only; verified in
     karda.md KRD-15 item 4).
  2. RequireAllOf/RequireAnyOf/RequireMOf (:62–79) — bullet 56 (recursion and
     list-typed datum fields unattested on the locked surface; KRD-15's
     sanctioned list contains no recursion or list datum fields — verified).
  3. RequireBefore (:80–92) — bullet 57 (no upper-bound validity view; cites
     authority lines 234–238 — verified: exactly the validity-view paragraph,
     "exposes its effective finite lower bound… Infinite or malformed lower
     bounds reject"; CU-089 precedent verified — CU-089 LIMITATIONS records the
     same upper-bound untranslatability).
  4. RequireAfter (:93–105) — bullets 58–59 (closed/open flag erased by the
     effective view; PosInf/NegInf arms have no view). I independently verified
     the header's exactness claim (lines 57–61): over the effective view F
     (closed t→t, open t→t+1, infinite→reject), `F>=t` accepts open-arm limits
     {t−1, t} the source rejects (fail-open), and `F>t` rejects closed-arm
     limit t the source accepts while still accepting open-arm limit t — so no
     single spelling is exact on both arms, and the fail-open spelling was not
     taken (KRD-17(c) correctly avoided).
  5. The interpreter's else-assert (:106–107 "Invalid simple script passed") —
     header lines 47–51: carried by the combinator's datum-type check (wrong
     shapes reject — authority 231–233 "Missing, extra, wrong-tag, and
     wrong-type shapes reject"), matching the source's reject verdict for that
     leg; well-formed tags 1–5 rejecting here vs conditional source acceptance
     is the recorded net-weaker relation, not a silent swap.
  6. Parameter→datum relocation of the tree — header lines 38–41 + bullet 61,
     explicitly as KRD-19(3) (verified: karda.md KRD-19(3) prescribes exactly
     this default with this disclosure), including the trust-model consequence
     (a spend now requires the datum on the spent UTxO).
  7. `vkeyhash: bytes` ("either a PubKeyHash or a VerificationKeyHash", :8 —
     quotation verified) → locked `PlutusV3.PubKeyHash` field type — bullet 62
     (no distinct VerificationKeyHash type on the surface; authority 956–958
     verified: PubKeyHash is the family's exact 28-byte payment-key hash type).
- **Net acceptance relation (KRD-17 requirement) is stated** — bullet 60:
  "strictly weaker than the source — exact on RequireSignature (tag 0) datums
  (accept iff vkeyhash is a signatory), rejecting every other datum shape at
  the fixed datum-type boundary where the source's interpreter may accept." I
  verified this holds: for tree = RequireSignature(k) the artifact accepts iff
  k signed (source: same); every other tree/datum shape rejects here while the
  source may accept; nothing accepted here is rejected by the source. Posture
  is KRD-17 rung (a) for the expressible leg + rung (b) fail-closed for the
  five inexpressible constructors, correctly recorded.
- **Purpose never swapped (A9):** header line 8 `purpose: spending`; the corpus
  row governs (WORK-ORDER-TEMPLATE.md §7: "purpose: is the source contract's
  Plutus script purpose from the corpus row … never changed") and catalogue row
  CC-0111 records `"Script purpose": "Spending"` (verified by my own grep of
  `catalogue/tables/contract_catalogue.jsonl`); units.jsonl's selection reason
  likewise records "on-chain Spending". Purpose is stated at the combinator
  call site via `PlutusV3.spendingValidator` (artifact:77, LD-K3 authority
  893–902: "The imported combinator states Spending purpose at the call
  site"). The cardalog sibling's divergent `any` reading (opshin
  `__main__.py` ~426 `purpose=(Purpose.any,)` — verified present, adjacent to
  a "TODO this actually does not work anymore" comment) is disclosed in
  SOURCE.md with reconciliation assigned to the controller; the karda header
  follows the corpus row as the template directs. LIMITATIONS bullet 66
  honestly flags that opshin's default-purpose rule for the two-parameter form
  was not re-verified — an uncertainty disclosure, not an overstatement.
- No policy-bearing literals exist in the source beyond CONSTR_IDs and the two
  assert messages; all are traceable or recorded (tags: header 33–35;
  messages: artifact:71 and header 47–51). No branch, operator, or transition
  was inverted.

## 3. Class 2 — Surface legality (blocking): PASS, no findings

Every code-bearing form is attested by the locked fixture or the authority;
form-by-form:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| 1–63 | A1 provenance + mapping notes as `/` slash comments, one `/` per line (bare `/` separator lines 23, 42 as in CU-112:19) | KRD-02; authority 983–985 (slash at line start or after whitespace); fixture:1 |
| 65 | ``imports:`PlutusV3`SimpleScriptV1;`` | KRD-03(1)/KRD-14; fixture:2 identical shape, module name substituted |
| 67–68, 70, 75–76, 82 | slash comments before each part | fixture:1,8–9,15 pattern; CU-148 §3 cohort precedent |
| 69–73 | ``requireSignatureLogic:{[tx;datum] … 1b`` + `` };`` | KRD-03(2)/KRD-07; fixture:3–7 |
| 71 | ``require["Simple Script validation failed!";(datum`vkeyhash) in tx`signatories];`` | KRD-06/KRD-07/KRD-10; fixture:4 verbatim shape — parenthesized bracketless lookup left of infix `in` is the authority's own disambiguation rule (967–969) |
| 72 | `1b` scalar Boolean result | KRD-07/KRD-12; fixture:6; authority 939–941 |
| 77–80 | ``compiledValidator:PlutusV3.spendingValidator[ SimpleScriptV1.RequireSignature; requireSignatureLogic ];`` | KRD-03(3); fixture:10–13 including the qualified datum reference (KRD-14) |
| 83 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-05; fixture:16 verbatim |

- **No invented syntax** (KRD-13): no dossier algebra, no retired vector-leg
  route, no glyph/Unicode syntax, no `on Tag:` dispatch, no pre-lock boundary
  narrowing, no percent comments. ASCII-only, 0 tabs (verified).
- **No cross-language leakage** (A3): Python/Haskell tokens ("isinstance",
  "CONSTR_ID", "--force-three-params") appear only inside slash-comment prose.
- **No layer mixing** (KRD-01): whole file locked-surface; header line 15 cites
  the layer ("translated onto the locked Karda surface").
- **No literal fabrication** (KRD-12/KRD-15(1)): the artifact embeds no
  identity literal at all — the open-decision spelling (authority 190–192,
  1280–1281, both verified) is correctly avoided; the key arrives via the datum.
- **A7 (no fabrication / no pseudo-imports / no embedded UPLC):** no UPLC, no
  host-language code. The imported `SimpleScriptV1` has no module source file
  in the repo — verified by my own `git grep -ln SimpleScriptV1` (only this
  artifact + its LIMITATIONS) — but neither does the locked fixture's own
  `VestingDatumV1` (my `git grep -ln VestingDatumV1`: fixture/artifacts/
  style-guide/review references only, no module source; `test/family/locked_fc01/`
  holds just the five fixtures + manifest.json). The datum-module definitions
  are part of LD-K3's public implementation contract (authority 894–896: "The
  library and datum-module definitions below are part of its public
  implementation contract"; 943–954 the VestingDatumV1.q module block; the
  conformance matrix requires compiling "the actual PlutusV3 adapter and
  VestingDatumV1 module sources"). Since KRD-14 bars inline datum
  redeclaration, a versioned module import whose `constrType` contract is
  stated in the header (artifact:32–38: tag 0, single field `vkeyhash` of type
  `PlutusV3.PubKeyHash` — well-formed per authority 953–956: explicit tag,
  unique ordered keys, matching type count) is the only compliant spelling.
  This is exactly the disposition of the pilot-r1 CU-148-karda ACCEPT
  (§3 A7 analysis, `PubKeyDatumV1`), whose O-1 provisioning observation I
  extend here as O-3. LIMITATIONS bullet 63 discloses the file-level status
  honestly ("assumed resolved from the installed module set like the fixture's
  VestingDatumV1 (CU-148 PubKeyDatumV1 precedent); this lane writes no module
  file") — the CU-112/CU-148 precedents are both verified in-repo. A declared
  library dependency, not a pseudo-import.
- Route behavior was **not** used as the legality test (per ask and rubric §5):
  the artifact's exit-1 rejection at line 1 column 1 is the pre-lock route
  rejecting the q slash comment that opens every locked-surface file; the
  locked fixture is rejected identically by the same binary (§7, check C6).
  Conversely nothing in the artifact uses old-register forms — no percent
  comments, no `plutus: v3` preamble, no `on Tag:`, no plan-route declarations
  (contrast the retired FC-example spellings karda.md KRD-01/KRD-13 list).

## 4. Class 3 — Idiomaticity (quality): PASS, no findings

- Structural clone of the locked exemplar in the same four-part order
  (comment → `imports:` → policy lambda → combinator → export), with the
  fixture's own comment phrasings where semantics coincide: artifact:67
  adapts fixture:1 ("Pure business logic receives checked TxInfo and …
  values"), artifact:75–76 adapts fixture:9, artifact:82 is fixture:15
  verbatim. Same cohort shape as the r1-accepted CU-112 karda artifact
  (compared line-by-line) and CU-148.
- Naming per KRD-11: lowerCamelCase `requireSignatureLogic` /
  `compiledValidator` (fixture:3,10 pattern); the datum field `vkeyhash`
  carries the source's own name; nothing capitalized to look like a type
  (`SimpleScriptV1.RequireSignature` / `PlutusV3.PubKeyHash` are module and
  library type names, sanctioned spellings).
- Single-`require` policy needs no per-leg bindings or K reductions (KRD-08
  not engaged); no timing check is rendered, so none was invented (KRD-09/16
  correctly not engaged — the time legs are recorded gaps, and the KRD-16
  opshin `contains(make_from(d),r)` pin does not apply to a source that is
  not rendering a prelude-helper time fence).
- The FC00–FC07 karda examples are pre-lock (karda.md two-layer rule;
  authority 1040–1041 verified: "Current Karda examples use the older
  plan-shaped route and percent comments"), so the locked fixture is the idiom
  model; judged against it, the artifact reads native.
- No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 5. Class 4 — Honesty (blocking): PASS, no findings

Every testable claim in the companions was audited against reality; none is
overstated, and the recorded limitations are complete relative to what I
independently found in the source:

- LIMITATIONS karda bullet 55 "KRD-15(4)" — verified: karda.md KRD-15 item 4
  says in-policy constructor dispatch is pre-lock-route only and names the
  separate-artifacts-per-decision-path family idiom; the bullet's "compressed
  to this lane's single artifact" disclosure matches the campaign's
  one-artifact-per-unit-per-language layout (unit dir holds exactly one
  `.karda`).
- Bullet 57's authority citation "PHASE8-DESIGN-ACTIONS.html lines 234–238" —
  verified exact: the validity-view paragraph spans those lines.
- Bullet 57 "CU-089 precedent" — verified: CU-089-validity-range-handling
  LIMITATIONS.md records the upper-bound untranslatability across languages.
- Bullet 58 "the fail-open spelling was not taken (KRD-17)" — verified against
  the artifact (no time comparison rendered at all) and my own boundary
  analysis (§2 item 4).
- Bullet 61 KRD-19(3) relocation + trust-model disclosure — verified: karda.md
  KRD-19(3) prescribes exactly this default and disclosure.
- Bullet 63 module-resolution assumption with CU-112 VestingDatumV1 / CU-148
  PubKeyDatumV1 precedent — verified: CU-112 karda:34 imports
  `` `PlutusV3`VestingDatumV1 ``; CU-148 karda imported PubKeyDatumV1 and was
  ACCEPTed with the same disclosure (pilot-r1 dossier §3, §5).
- Bullet 64 "syntax check not run by this lane … the route rejects the locked
  surface outright (style guide verification note) … accepted-pending-route
  (A6)" — verified: karda.md verification note (lines 239–252) records the
  fixture rejection with the identical diagnostic; HARNESS.md §Baseline route
  evidence records "karda `check` — exit 1, `karda syntax line 1, column 1:
  unexpected character`"; my own runs (§7) match. The lane correctly did not
  claim a parse it did not run (L-4).
- Bullet 66 uncertainties (module resolution assumed, purpose rule not
  re-verified, `--force-three-params` semantics paraphrased from the source
  comment only, sibling files untouched) — all accurate; the paraphrase check:
  source:111–112 says exactly "compile with --force-three-params / the script
  is a contract parameter, pass it into the build command".
- SOURCE.md karda block: artifact path ✓ (exists, hash matches), "Purpose
  (source): spending" ✓ (catalogue row CC-0111 "Script purpose: Spending"),
  "Provenance verified by lane: yes" — consistent with the evidence (header
  source-sha256 equals my independently computed hash); the lane's internal
  process is not auditable from the repo, and I credit only the recorded data.
  SOURCE.md's cabol-section citations were also spot-audited since they pin
  the shared purpose claim: `binary_size_tracker.py` lines 59–61 do associate
  `"purpose": "spending"` with `"extra_flags": ["-fforce-three-params"]`
  (within the cited 42–61 span), and `__main__.py` ~426 does record
  `purpose=(Purpose.any,)` (cardalog's citation) — the purpose ambiguity is
  disclosed in SOURCE.md with controller reconciliation; the karda header
  follows the corpus row as the template directs.
- No fake verification data: VERIFICATION.md's karda block claims no success —
  it records exit 1 with the exact diagnostic I reproduced byte-for-byte,
  names the state `parse-rejected-route-prelock`, and defers
  accepted-pending-route to senior review — precisely the A5/A6 law. The
  coverage.jsonl karda row carries the same sha256, exit, state, diagnostic,
  and `review: queued (W1 round 1)`.
- Header claims audited: membership semantics quote (authority 969–971) ✓;
  Boolean-to-Unit as combinator boundary work (authority 899–901, 939–941) ✓;
  "wrong-tag, and wrong-type shapes reject" carried by the datum-type check
  (authority 231–233, 925–927 unwrapJust/cast chain) ✓; source quotations
  (vkeyhash comment :8, CONSTR_ID :7, assert messages :107/:116,
  --force-three-params :111) ✓ verbatim.

No class-4 finding → no REJECT trigger.

## 6. Class 5 — License/provenance (blocking): PASS, no findings (observations O-1/O-2 below)

- Header block (artifact:1–12) is complete and in the WORK-ORDER-TEMPLATE §7
  order: unit-id ✓, corpus-row CC-0111 ✓ (catalogue + units.jsonl +
  catalogue-map.jsonl all agree), source-repo OpShin/opshin ✓, source-commit
  `870817746fecf13ac7d0bdea99ff3f35702c38ae` ✓ (manifest CF-0013373;
  snapshot directory name `870817746fec` matches the pin), source-path
  `examples/smart_contracts/simple_script.py` ✓, source-sha256 ✓
  (independently recomputed), license MIT ✓, purpose spending ✓ (catalogue
  row), base-commit `2c2700dcc…` ✓ (campaign.lock.json; ancestor of HEAD),
  date ✓ (see O-2), lane ✓ (see O-1), reviewer ✓.
- Reviewer field reads `queued (a senior review is pending; you never
  self-accept)` — correct per the ask: no earlier review round, no reviewer id
  self-filled; annotated-`queued` is the cohort spelling (19/34 karda
  artifacts) and was ruled correct in the CU-148 pilot review (§6). Template's
  "literal `reviewer: queued`" is satisfied by the field's leading token; the
  annotation is comment prose.
- License (A8): the pinned snapshot's `LICENSE.txt` opens "Copyright (c) 2022
  Niels Mündler / Permission is hereby granted, free of charge…" — the MIT
  text; MIT as recorded in header, SOURCE.md, units.jsonl, and
  catalogue-map.jsonl. Not GPL/AGPL; no user-decision gate engaged.
- Provenance chain fully cross-verified: catalogue row CC-0111 ("OpShin
  example — Simple script", "Basic validation / tutorial", repo OpShin/opshin)
  and manifest row CF-0013373 (path/commit/sha256, contract_ids ∋ CC-0111) —
  both read by me directly from the corpus root (read-only).

## 7. Class 6 — Parse evidence (blocking): PASS, no findings. A6 determination: **a6_confirmed = true**

VERIFICATION.md karda block (lines 30–35) records: command
`dune exec karda -- check <artifact>` (executed via
`_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line `karda syntax line 1,
column 1-line 1, column 1: unexpected character`.

My reproduction (the exact command the ask names, run from
`/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— byte-identical diagnostic and exit code to the logged record and to the
coverage.jsonl row.

Control run proving the failure is the pre-lock route, not the artifact:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

The locked exemplar is rejected identically (line 1 column 1 is the opening
`/` slash comment, which the pre-lock route does not treat as a comment —
karda.md verification note 239–252; HARNESS.md §Baseline route evidence
records the same result). Route binary provenance:
`_build/install/default/bin/karda` → `_build/default/src/karda/karda_main.exe`,
built Sep 14 08:45, i.e. after the last commit touching `src/karda`
(`2a52e488c`, Sep 13 23:49); `git status --porcelain src/karda` is empty — the
binary is not stale relative to the source it routes, and no build was run (per
instruction; a stale/missing executable would have been recorded as a finding
instead).

A6 (rubric §5) both prongs satisfied:
(a) every locked-surface form the artifact uses is sanctioned by the locked
fixture / Phase 8 authority / style guide — §3 table, form-by-form;
(b) the parse failure is reproduced (above) and logged (VERIFICATION.md:30–35,
matching, with the baseline pin recorded at VERIFICATION.md:4).
→ The artifact qualifies for **accepted-pending-route**; it must not be
weakened into pre-lock spelling to please a route that rejects the locked
fixture itself (HARNESS.md §Surface-baseline caveat; rubric §5), and the row
re-verifies at the wave integration gate.

## 8. Non-blocking observations (not findings; no artifact change requested)

- **O-1 (controller-side, cohort-wide): lane-token convention conflict.** The
  header lane reads `w1-cc-0111-karda` (CC-row-based) while coverage.jsonl
  records `w1-cu-111-karda` and KRD-19(2) prescribes unit-based
  `wave-<unit-slug>-karda` "matching coverage.jsonl" with CC-row-based header
  ids retired (S-9). Evidence this is work-order-directed, not a lane defect:
  my census shows **all 24** W1 karda artifacts carry `w1-cc-NNNN-karda`
  (`grep -h "^/ lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/[CU]*.karda`),
  and the sibling cardalog lane's LIMITATIONS discloses "Header lane token
  'w1-cc-0111-cardalog' follows the ask verbatim, diverging from CLG-19.2's
  unit-based … convention" — i.e. the filled W1 work orders directed the
  CC-based token after v1.1 retired it. The karda LIMITATIONS does not repeat
  that disclosure. Three controller spellings now disagree (work order
  `w1-cc-…`, ledger `w1-cu-…`, style guide `wave-<unit-slug>-…`); only the
  controller can rule which governs, and a per-artifact revise lane cannot
  resolve a cohort-wide conflict (a REVISE here would imply REVISE for all
  120 W1 artifacts on a controller-directed token). Routed as an integration-
  gate item: reconcile KRD-19(2)/template/coverage or batch-update the headers.
  Provenance is not falsified either way — unit-id, corpus-row, path, and
  hashes all agree across artifact, SOURCE.md, units.jsonl, and coverage.jsonl.
- **O-2 (controller-side): header date token.** Header `date: 2026-09-22`
  vs SOURCE.md "Translation date: 2026-09-23" and the W1 authoring commit date
  2026-09-23 (`git show -s 6697c680e`). Cohort census: all 34 karda artifacts
  (pilot + W1) carry `date: 2026-09-22` — a work-order-supplied token, uniform
  across the cohort; the gate date (2026-09-23) is separately recorded in
  coverage.jsonl/VERIFICATION.md. Harmless for provenance; noted so the
  controller can decide whether W1 headers should have carried the authoring
  date.
- **O-3 (controller-side, integration gate): SimpleScriptV1 provisioning.**
  Extends pilot-r1 CU-148 observation O-1: when the locked route lands, the
  LD-K3 library deliverable (or a module/schema registry) must provide
  `SimpleScriptV1` with the contract stated at artifact:32–38
  (`RequireSignature:PlutusV3.constrType[0; `vkeyhash!(PlutusV3.PubKeyHash)]`
  shape), or the import will not resolve. Product-provisioning item, not an
  artifact defect; LIMITATIONS bullet 63 discloses the status honestly.

## 9. Checks run (this session, in order)

- C1 `shasum -a 256` artifact → `1e427490…d2f2` = ask + coverage.jsonl. PASS.
- C2 `shasum -a 256` corpus simple_script.py → `768babf1…658c` = ask/header/
  SOURCE.md/units.jsonl/manifest. PASS.
- C3 Read artifact (83 lines) and source (117 lines) in full.
- C4 Read SOURCE.md, LIMITATIONS.md (all sections; karda § audited line by
  line), VERIFICATION.md in full.
- C5 `_build/install/default/bin/karda check <artifact>` → exit 1, `karda
  syntax line 1, column 1-line 1, column 1: unexpected character` = the logged
  diagnostic exactly. PASS (as A6 evidence).
- C6 `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
  → exit 1, identical diagnostic (route-vs-locked-surface control). PASS.
- C7 `shasum -a 256` fixture → `ad279f33…6153` = karda.md's recorded value.
- C8 `shasum -a 256` PHASE8-DESIGN-ACTIONS.html → `454ed2ab…9bf4` = karda.md's
  recorded value.
- C9 `git grep -ln SimpleScriptV1 / VestingDatumV1 / PubKeyDatumV1` +
  `ls test/family/locked_fc01/` → no module source files exist for any datum
  module name; references only (fixture, artifacts, style guides, reviews).
- C10 Read pilot-r1 CU-148-karda REVIEW.md (precedent: ACCEPT, A7 module
  disposition, O-1) and CU-112 karda artifact in full (sibling skeleton,
  VestingDatumV1 import, purpose spending, bare-`/` separator idiom).
- C11 Corpus catalogue `grep CC-0111 catalogue/tables/contract_catalogue.jsonl`
  → "OpShin example — Simple script", "Basic validation / tutorial", MIT-era
  fields, `"Script purpose": "Spending"`. PASS.
- C12 Corpus manifest `grep simple_script manifest/contract-files.jsonl` →
  CF-0013373: commit `870817746fec…`, sha256 `768babf1…`, contract_ids ∋
  CC-0111. PASS. (A second row CF-0013325 pins a different commit/sha for
  CC-0234 — not this unit's pin; no conflict.)
- C13 Snapshot `LICENSE.txt` head → MIT text ("Permission is hereby granted…",
  Copyright (c) 2022 Niels Mündler). PASS.
- C14 opshin purpose citations: `sed -n 420,432p opshin/__main__.py` →
  `purpose=(Purpose.any,)` at ~426 with adjacent "TODO this actually does not
  work anymore"; `grep -n -B2 -A3 force-three-params scripts/binary_size_tracker.py`
  → lines 59–61: dual_use entry `"purpose": "spending"` + `"extra_flags":
  ["-fforce-three-params"]`. SOURCE.md citations substantively accurate.
- C15 Ledgers (read-only): units.jsonl CU-111 row (contract_id CC-0111, MIT,
  wave W1, source triple + sha ✓); coverage.jsonl karda row (artifact_sha256 =
  my C1, baseline_pin ✓, parse_exit 1, parse_state parse-rejected-route-prelock,
  diagnostic = my C5, lane `w1-cu-111-karda`, review `queued (W1 round 1)`,
  gate_verdict OK); catalogue-map.jsonl CC-0111 row; campaign.lock.json
  (`campaign_base_commit: 2c2700dcc…`, corpus_root = the path I read from).
- C16 `git merge-base --is-ancestor 2c2700dcc… HEAD` → exit 0; `git rev-parse
  HEAD` → `6697c680e…`; `git show -s` on e7d9a30f7/d22c4a3d6/6697c680e → v1.1
  style guide (Sep 23 09:12) predates W1 authoring (Sep 23 13:03).
- C17 Cohort censuses: `grep -h "^/ lane:"` → 24× `w1-cc-NNNN-karda` + 6×
  `pilot-cc-NNNN-karda` + others; `grep -h "^/ date:"` → 34× `2026-09-22`;
  `grep -h "^/ reviewer:"` → 14 bare `queued`, 19 annotated (incl. this
  artifact), 1 variant. Basis for O-1/O-2 and the reviewer-field ruling.
- C18 Authority line ranges 185–195, 225–245, 890–985, 1035–1045, 1205–1218,
  1260–1290 (sed) → verified every authority citation used by karda.md, the
  artifact header, and LIMITATIONS.md that bears on this verdict: 190–192 open
  literal decision; 234–238 validity view (LIMITATIONS bullet 57's exact
  cite); 893–902 LD-K3 call-site purpose; 908–927 adapter/unwrapJust/
  spendingValidatorApply; 939–941 require semantics + 0b/1b; 943–954
  VestingDatumV1 module block; 953–958 constrType well-formedness + PubKeyHash
  type; 959–964 frozen extensions, backtick-does-not-load-a-module; 965–971
  bracketless-lookup disambiguation + membership traversal; 977–981
  tx[`validity;`from] checked view; 983–985 slash-comment rules; 1040–1041
  pre-lock FC examples; 1208 percent-not-comment + malformed-signer rejection;
  1266–1270 Karda freeze list; 1277–1281 open decisions.
- C19 CU-089 LIMITATIONS.md (`grep -n upper bound|validity`) → upper-bound
  untranslatability recorded; LIMITATIONS bullet 57's "CU-089 precedent"
  verified.
- C20 Binary provenance: `ls -la` + `readlink` route binary; exe mtime Sep 14
  08:45 vs `git log -1 -- src/karda` (2a52e488c, Sep 13 23:49);
  `git status --porcelain src/karda` empty → not stale; no build run.
- C21 Byte hygiene: `file` → ASCII text; `grep -c $'\t'` → 0; `tail -c 20 |
  od -c` → ends `];\n`; `wc -l` → 83.
- C22 HARNESS.md §Baseline route evidence (sed 64–90) → karda fixture
  rejection recorded with the same diagnostic family; `parse` is not a karda
  subcommand (karda.md verification note) — VERIFICATION.md correctly used
  `check`.
- C23 WORK-ORDER-TEMPLATE.md §7 (sed 95–130) → header field order/rules;
  purpose-from-corpus-row rule; reviewer-always-`queued` rule. Artifact header
  conforms field-for-field.
- C24 Form-by-form diff of artifact vs locked fixture (imports line, lambda,
  require+membership, `1b`, combinator with qualified datum ref, export
  registration) → §3 table; plus line-by-line comparison against CU-112 karda.
- C25 Independent boundary analysis of the RequireAfter closed/open arms over
  the effective validity view (arithmetic in §2 item 4) → header's
  "no single spelling … exact on both arms" claim verified.

## 10. What I did NOT check

- Did not run `dune exec karda -- check` through dune itself (dune/build
  invocations barred by the ask); ran the installed route binary the ask names
  — which VERIFICATION.md itself names as the execution path ("executed via
  _build/install/default/bin/karda") — and my diagnostic matches the logged
  result byte-for-byte.
- Did not compile, elaborate, or execute the artifact to UPLC; no locked route
  exists at the base commit to do so, and corpus code must never be executed.
  Semantics of the sanctioned forms were judged from the authority's stated
  contracts, not from execution.
- Did not run the karda test suite or any gate beyond the two named check
  commands (C5/C6).
- Did not audit the sibling-language CU-111 artifacts (.abas/.cabol/.clog/
  .pascard) or their VERIFICATION.md blocks beyond the karda-relevant shared
  fields (purpose citations, provenance) noted in §5; they are other
  reviewers' scope. The cardalog lane's divergent purpose token ('any') is
  disclosed in SOURCE.md and is controller-reconciled (CLG-18); I verified the
  two opshin files both citations rest on, but did not re-derive opshin's
  full purpose-inference implementation.
- Could not audit lane-internal process claims ("Provenance verified by lane:
  yes") beyond the correctness of the recorded data; the translator
  self-report was not sought (bias control).
- Did not read sibling w1-r1 REVIEW.md verdicts (CU-111-adabasic,
  CU-111-cardalog, other units) — independence; their existence was noted from
  the directory listing only.
- Did not read review-log.jsonl (no CU-111 rows expected pre-verdict); ledger
  reads were limited to units/coverage/catalogue-map/campaign.lock rows for
  this unit. No ledger was written.
- Whether the controller-side module registry will carry SimpleScriptV1 (and
  with which constrType contract) is not verifiable from this seat (O-3).
- The filled W1 work order for this lane is not in the repo; the
  work-order-directed lane/date tokens are inferred from the cohort census and
  the cardalog sibling's disclosure (O-1/O-2), not from the directive itself.

## 11. Verdict

**ACCEPT** — zero findings in classes 1–6. a6_confirmed **true**. Record the
coverage row as **accepted-pending-route** (base-commit route rejects the
locked surface; forms sanctioned; failure reproduced and logged), re-verified
at the wave integration gate per A6. Controller observations O-1 (lane-token
convention conflict, cohort-wide), O-2 (header date token), O-3
(SimpleScriptV1 provisioning) are routed to the integration gate; none blocks
this artifact. Revise rounds used: 0/2.
