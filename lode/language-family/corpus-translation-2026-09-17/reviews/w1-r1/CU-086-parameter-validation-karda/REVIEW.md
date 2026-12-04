# Senior review — CU-086-parameter-validation × karda (W1 round 1)

**VERDICT: ACCEPT — record coverage as `accepted-pending-route`.** **a6_confirmed: true.**

Zero scored findings in the six rubric classes. The route rejection (exit 1,
`karda vector: empty`) was reproduced by me this session and does not stem from
any unsanctioned construct: the artifact uses q slash comments only and takes
the KRD-17 no-export posture whose exact file shape and exact diagnostic were
already ACCEPTED at a6_confirmed=true in pilot-r1 CU-201-nft-mint-karda. Four
unscored notes for the controller's integration gate are recorded in §5
(N-1 lane-id token with the exact one-token correction, N-2 date fields,
N-3 two comment-prose precision nits, N-4 unit-level purpose-token divergence).

## 1. Reviewer identity (plan §7 bias control)

- Reviewer: independent senior reviewer, model **qwen3.8-max**
  (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W1 review round 1 (campaign plan T-14/T-21). Reviewer ≠ author. The
  translator's self-report is not in the repo and was not requested or
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as
  claims under audit and credited as proof only where independently verified
  (§4, §6). Disclosure: after gathering my own evidence I read the completed
  sibling dossier `reviews/w1-r1/CU-086-parameter-validation-cabol/REVIEW.md`
  (verdict header and its N-1 section only) to keep the wave-systemic lane-id
  item handled consistently within the round; my verdict rests on the evidence
  cited below, all of which I gathered first-hand.

## 2. Inputs (hashes verified this session — see SHA256SUMS)

| Input | sha256 | Status |
|---|---|---|
| Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.karda` | `5550d33589d5f07ded244cb48706dc2ccd9f976e4ce65b0eef5f35cea150d799` | matches the ask's pin and the coverage.jsonl row; 108 lines (107 slash-comment lines + blank line 13), zero code lines |
| Corpus source `…/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/parameter-validation.ak` | `5bfa97d4b9918fdd6a916358121046cd2ee4641ed352265f6eba7e43bf591d2b` | matches the row's expected source sha256; read in full (300 lines) |
| Locked fixture `test/family/locked_fc01/family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | matches the style-guide pin (sections/karda.md:5-6); read in full (16 lines) |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | matches the style-guide pin `454ed2ab…f9bf4`; cited spans read directly |
| Style guide `sections/karda.md` (KRD-01..KRD-19, v1.1) | `5a09e1eddb4cc1ffdc6863415e18c284cdc33bf7585c6182f27fc693f2960772` | read in full |
| Rubric `REVIEW-RUBRIC.md` | `cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45` | read in full |
| Companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md (unit dir) | `18058b76…` / `2189e692…` / `af2a53bf…` | audited as claims (§4); none credited as proof |
| Precedent `CU-201-nft-mint.karda` | `829cd4471e6835e13f2ff034d916a62328cab5730a2dac6a946c001b4f073c88` | matches the hash recorded in its accepted pilot-r1 dossier REVIEW.md:9 — precedent artifact unchanged since acceptance |
| Precedent `CU-084-transaction-level-minting.karda` | `1979796f73fed558014e049d10dbf85134263ddc18eecd5e99754ae71b983b30` | read in full (62 lines) |

Provenance of the artifact in git: committed at `6697c680e` (2026-09-23
13:03:14 +0900, "W1 authoring (T-19/T-12)"); `git status --short` on the unit
directory is empty (working tree identical to the commit); `git log` on the
.karda file shows exactly that one commit.

## 3. Class-by-class scoring

### 3.1 Fidelity (blocking) — PASS

Source shape (read in full): `parameter-validation.ak` is a pattern **library**
— docstring :1-32, imports :34-36, constants `param_header_28_bytes =
#"004c011e581c"` :38 and `postfix: ByteArray = #"0001"` :40, private helpers
:42-65, the `apply_*` ScriptHash-derivation family :73-168, and the on-chain
`wrapper` family :171-299 (six generic record types interleaved with six
`pub fn` wrappers). It declares **no validator block, no datum, no entry**.

Traceability — every source element appears in the artifact header or in the
LIMITATIONS karda section; nothing is dropped silently:

| Source element | Where accounted |
|---|---|
| Docstring pattern + four restrictions (:1-32, incl. the worked minting example :4-6, the instance-validation goal :12-13, restrictions :16-23, dummy-instance prefix codegen :29-32) | artifact :14-28 (each cited range checked line-by-line against the source — all accurate), :41-43 |
| Wrapper family :171-299 (destructuring `let ParameterizedRedeemer{…}` :185 etc.; `expect blake2b_224(parameter_serialiser(param)) == hashed_parameter` :186/:251; `expect and {…}` :205-208/:230-234/:269-272/:293-297; `validator_function(…)` dispatch :187/:209/:235/:252/:273/:298) | artifact :30-35 (row subject), :63-81 (full contract, kept "as its contract, not as code") |
| Apply family :73-168 + constants :38/:40 + helpers :42-65 + length expectations :116-118/:152-153 | artifact :36-43 (dropped alternative, disclosed), :83-99 (byte layout contract; constants quoted verbatim at :39-40/:86-88) |
| Purpose question (no declared purpose; wrapper wraps *spending* validators :5-6; dependent script is a *minting* script :4-6) | artifact :44-48; SOURCE.md karda entry; LIMITATIONS karda "purpose" note |

No silent simplification is possible in the usual sense — the artifact renders
**zero code** — so the fidelity question reduces to (a) is the
"nothing is expressible" claim true, and (b) are the disclosures accurate.

(a) **Independently re-derived, claim holds.** The KRD-15 sanctioned set is
exactly: q bindings/lambdas/application, symbol-key lookup, index-at-depth,
membership, comparisons, `+/`/`&/` reductions, `require`, Boolean atoms, the
frozen module extensions (`module`, `imports:`, `constrType`, `cast`,
`spendingValidator`, `exportValidator`), and the documented TxInfo checked
views. Against it: every wrapper leg needs record destructuring over generic
types (`ParameterizedRedeemer<p,r>` :171-174 and kin), `blake2b_224`,
function-valued parameters (`parameter_serialiser`, `validator_function`), or
`expect`/`and {}` — none sanctioned (no hashing facility, no generics, no
expect; the artifact's own enumeration at :74-78 matches KRD-15 exactly).
Every apply leg needs `builtin.integer_to_bytearray`, `bytearray.concat`,
`blake2b_224`, and ByteArray constant literals — none sanctioned; byte-literal
spelling is an open decision (KRD-12/KRD-15(1); authority verified at
PHASE8-DESIGN-ACTIONS.html ~:189 Karda table row and :191-193 "The exact
AdaBasic and Karda constant-literal spellings remain open decisions outside the
locked FC01 fixtures"). The source contains **no** TxInfo-view predicate (no
validity/signatory/output leg anywhere in :1-300), so even the checked views
have nothing to carry. Registering a `spendingValidator` to host a reject-all
lambda would fabricate an entry and a required-Just datum the source does not
have (KRD-03/KRD-15(3): datum-less spending unattested; the locked combinator
"fixes purpose, raw ABI, datum presence, and datum type", fixture :9-13) — an
A7 fabrication, correctly refused at artifact :50-61 with the CU-084
disposition cited (verified: CU-084 karda :26-31 says the same). Contrast
CU-084, where one leg (`validate_mint_minimal`'s non-empty token count) *was*
expressible via the `+/` reduction idiom and *was* rendered (CU-084 karda
:57-61); CU-086 has no analogous leg — the LIMITATIONS claim "no expressible
policy leg exists (unlike CU-084's validateMintMinimal)" is accurate.

(b) Disclosures audited claim-by-claim in §4 (honesty); all checked citations
are accurate. The apply-family drop additionally carries row-note authority:
`waves/W1-selection.md:61` ("off-chain codegen not translated"). The same row
note's "CBOR bytearray prefix/postfix checks map to exposed UPLC byte builtins"
is language-relative — true for the cabol lane (APPEND-BYTES/BLAKE2B, per its
LIMITATIONS), but the karda locked surface has no byte or hash builtins
(KRD-15), so karda's record-only disposition is surface-forced, not a defiance
of the row note.

Purpose never swapped (A9): `purpose: spending` recorded (artifact :8). The
source declares no purpose; the token follows the rendered row subject (the
wrapper family wraps parameterized **spending** validators, source :5-6), the
dependent-minting half is disclosed and *not* rendered (:44-48), the
pilot-t17 S-3 convention applies ("header `purpose:` records the artifact's
own on-chain entry purpose", reviews/pilot-t17/REVIEW.md:396-402), and the
accepted twin precedent CU-084 karda carries the identical token with identical
reasoning (CU-084 karda :8, :20-24; review-log.jsonl `pilot-r1-CU-084-…-karda`
verdict ACCEPT, a6_confirmed true — read directly).

### 3.2 Surface legality (blocking) — PASS

- The artifact's **only** surface form is the q slash comment. Verified
  programmatically: `grep -nvE "^/"` over the file returns exactly one line —
  line 13, empty (blank separator after the provenance block; blank lines are
  fixture-attested, family_vesting_claim.karda:8,14). Zero code constructs, so
  zero possibilities for invented syntax, pre-lock register forms, or
  cross-language leakage.
- Slash comments are sanctioned: KRD-02 (one `/` per line, "exactly like the
  fixture's" comment at family_vesting_claim.karda:1). No percent comments
  (KRD-02 DON'T; authority: "Karda applies q slash-comment rules and does not
  treat percent as a comment", quoted in sections/karda.md:44-46). Chosen layer
  cited in the header per KRD-01 ("translated onto the locked Karda surface",
  artifact :14-15).
- A1 provenance block is in slash-comment form, one `/` per line (artifact
  :1-12), per KRD-02.
- No fabricated entry, datum, module import, identity literal, or ByteArray
  literal (A7): nothing is registered, and the source constants appear only as
  quoted prose inside comments (:39-40, :86-88) — accurate quotes of source
  :38/:40, not embedded literals.
- The no-entry/no-export shape is a **sanctioned posture**, not a legality
  gap: KRD-17 "When the whole policy is inexpressible, reject-all and no-export
  are permitted postures: … no-export as withholding the `exportValidator`
  registration — DO (CU-084/CU-201 karda): … the artifact records the gap and
  registers no entry." CU-201-nft-mint.karda is the exact file-shape precedent
  (comment-only, zero code, gap recorded in header) and was ACCEPTED at
  a6_confirmed=true in pilot-r1 (review-log.jsonl row
  `pilot-r1-CU-201-nft-mint-karda`, verdict ACCEPT — read directly; its dossier
  REVIEW.md:14-18 confirms the identical `karda vector: empty` A6 reasoning).
  Both KRD-17 exemplar artifacts hash-verified unchanged since acceptance.
- Route behavior was **not** used as the legality test (per the ask and
  rubric §5): the artifact exits nonzero on the pre-lock route, and so does the
  locked fixture itself (both reproduced, §3.6).

### 3.3 Idiomaticity (quality) — PASS (two unscored comment-prose nits, N-3)

No code exists to be non-idiomatic. The comment register matches the accepted
karda corpus idiom: fixture-style slash prose, ~72-column wrap, source
identifiers quoted in lowerCamelCase/snake_case as named, per-leg structural
claims with source line cites — the same voice as CU-201 karda :14-52 and
CU-084 karda :14-48. The two prose-precision nits I found are in the
descriptions of *dropped* families, carry no policy weight (nothing is
rendered), and are recorded unscored in §5 N-3 with exact corrections should
the controller ever want a comment pass.

### 3.4 Honesty (blocking) — PASS

Every testable claim in the artifact header and the LIMITATIONS karda section
was checked against primary evidence; none failed. Audit table (claim → check
→ result):

| Claim | Checked against | Result |
|---|---|---|
| Source line cites :1-32, :4-6, :5-6, :12-13, :16-17, :18-19, :20-21, :22-23, :29-32, :38, :40, :67-68, :73-168, :116-118, :152-153, :171-280, :179-299 (artifact :18-48, :63-99) | source file, read in full | every range accurate |
| `param_header_28_bytes #"004c011e581c"` at source :38; `postfix #"0001"` at :40 | source :38, :40 | verbatim exact |
| wrapper expect leg `blake2b_224(parameter_serialiser(param)) == hashed_parameter` (artifact :65-66) | source :186 (and :251) | exact |
| apply byte layout `integer_to_bytearray(True,1,version) ++ prefix ++ blake2b_224(param_0) …` (artifact :84-88) | source :42-55, :73-168 | exact (see N-3 for two prose-precision nits) |
| "frozen locked extension list is exactly module, imports:, constrType, cast, spendingValidator, exportValidator" (artifact :56-58) | KRD-15(2); PHASE8-DESIGN-ACTIONS.html :1266-1270 ("Freeze `module`, top-level `imports:`, namespace resolution, `constrType`, `cast`, `spendingValidator`, and `exportValidator` contracts") | accurate |
| "datum-less spending validator is unattested" (artifact :55) | KRD-15(3) | accurate |
| "constrType is datum-module-only" (LIMITATIONS karda) | KRD-14 | accurate |
| "CU-084 disposition" — registration would fabricate entry+datum (artifact :52-54) | CU-084 karda :26-31 | accurate |
| "CU-084 twin precedent from this same library and commit" (artifact :47-48) | CU-084 karda :3-4 (same repo `Anastasia-Labs/aiken-design-patterns`, same commit `dab05940…`) | accurate |
| "matching the unit's AdaBasic lane" (artifact :34); "PasCard lane instead rendered a fail-open accept shell" (LIMITATIONS karda) | .abas grep: `VALIDATOR Wrapper` / `SPENDING CONTEXT Ctx` fail-closed render; .pascard body: `program ParameterValidation; plutus v3 purpose spending params Context begin accept end.` | both accurate |
| "ByteArray constant-literal spelling is an open locked-surface decision (authority lines 189, 191-193; KRD-12/KRD-15(1))" (LIMITATIONS karda) | PHASE8 html: Karda row at ~:189, note at :191-193 | accurate |
| "also dropped as off-chain dummy-instance codegen per the W1 selection row note" (LIMITATIONS karda) | waves/W1-selection.md:61 | accurate |
| Net acceptance relation "neither weaker nor stronger (no entry to compare)" (LIMITATIONS karda; artifact :101-108) | source (library, no endpoint) vs artifact (no endpoint); KRD-17 requires the sentence and this is one of its three sanctioned values | accurate and correctly reasoned — no fail-closed/fail-open overclaim |
| "Route check not run — work order forbids parsers/compilers" (LIMITATIONS karda) | WORK-ORDER-TEMPLATE.md:127 ("No compiler, parser, backend, test, or route changes. The lane never…"); VERIFICATION.md shows the controller-run gate | consistent |
| Self-flagged uncertainties (byte layout grounded in corpus cross-checks; purpose token; lane id; reviewer stays `queued`) | linked-list/advanced.ak not re-fetched (corpus read-only beyond the pinned source; layout independently confirmed from this source :42-65); purpose per S-3 + CU-084 precedent; lane id per census §5 N-1; reviewer field = `queued` (artifact :12) | all resolved accurate; no overstatement found |

No overstated fidelity claim (the artifact claims nothing is rendered and
renders nothing), no missing limitation (every dropped family, constant, type,
and leg is enumerated), no fake verification data (VERIFICATION.md reproduced
verbatim, §3.6). Nothing rises to a class-4 finding.

### 3.5 License/provenance (blocking) — PASS (N-1/N-2 unscored, §5)

Header A1 census (artifact :1-12): unit-id ✓, corpus-row CC-0086 ✓ (matches
W1-selection.md:61), source-repo ✓, source-commit ✓ (matches the corpus pin
directory `dab059406035` and the ask), source-path ✓, source-sha256 ✓
(independently verified, §2), license MIT ✓ (pinned repo `LICENSE` file read:
"MIT License / Copyright (c) 2024 Anastasia Labs"; matches the row's MIT and
SOURCE.md), purpose ✓, base-commit `2c2700dcc…` ✓ (matches the campaign pin),
date ✓ (see N-2), lane ✓ (see N-1), `reviewer: queued` ✓ — correct for round 1
per KRD-19(1) (filled only by the controller after ACCEPT; the
queued-plus-reviewer-id spelling is only for artifacts already through an
earlier round, and this artifact has had none). SOURCE.md agrees with the
header on every shared field. No GPL/AGPL exposure (A8): MIT throughout.

### 3.6 Parse evidence (blocking) — PASS; A6 determination below

VERIFICATION.md karda section records: command `dune exec karda -- check
<artifact>` (executed via `_build/install/default/bin/karda`), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic `karda vector:
empty`. coverage.jsonl's CU-086 karda row (read-only) agrees on artifact
sha256, `parse_exit: 1`, `parse_state`, diagnostic, `gate_verdict: OK`.

**My own reproduction this session**, from `/Users/angerman/Projects/zw3rk/cabol`,
exactly the command the ask names:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.karda
karda vector: empty
EXIT=1
```

— verbatim match with the recorded diagnostic and exit. Supporting route runs
(all mine, this session):

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character   EXIT=1
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.karda
karda vector: empty   EXIT=1
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character   EXIT=1
$ _build/install/default/bin/karda check /dev/null
karda vector: empty   EXIT=1
```

The fixture baseline matches HARNESS.md §Baseline route evidence (2026-09-22:
"karda `check` — exit 1, `karda syntax line 1, column 1: unexpected
character`") and sections/karda.md §Verification note. Diagnostic semantics
confirmed in the route's source (read-only): `src/karda/surface.ml:418-425` —
"Empty significant source is a located vector refuse", code `KARD-E2400`,
message `karda vector: empty`; i.e. the route strips the (locked-surface) slash
comments, finds **zero significant lines**, and refuses the empty program. The
`/dev/null` probe confirms the diagnostic is exactly the empty-program refuse.

**A6 determination: a6_confirmed = true.**
(a) Every locked-surface form the artifact uses is authority-sanctioned: the
file uses q slash comments (KRD-02; fixture :1) and *nothing else* — there is
no unsanctioned construct anywhere in it, so the rubric §5 caveat ("never
credit an artifact whose rejection stems from an unsanctioned construct") is
satisfied: the rejection stems from the deliberate absence of code, which is
the KRD-17 no-export posture itself, DO-cited to CU-084/CU-201 karda.
(b) The parse failure is reproduced (above) and logged (VERIFICATION.md karda
section + coverage.jsonl row).
Therefore ACCEPT may be recorded as `accepted-pending-route`.

Record for the integration gate (mirroring pilot-r1 CU-201-karda guidance): the
state label `parse-rejected-route-prelock` on this cell means "route refuses
empty significant source (KARD-E2400)", not "pre-lock tokenizer rejected a
locked code form" (there are no code forms). It is the same label and the same
diagnostic under which CU-201 karda was accepted; a future gate should not
treat a recurring `karda vector: empty` on comment-only no-export artifacts as
a regression.

## 4. Bias-control statement

The translator's self-report was not in the repo, was not requested, and was
not reconstructed. SOURCE.md and LIMITATIONS.md (controller-assembled from that
self-report) were audited as claims: every testable karda-relevant claim in
them was independently checked against the artifact, the source, the style
authorities, the route binary, the ledgers (read-only), and the pilot review
record; none was credited as proof, and none failed.

## 5. Unscored notes (controller integration-gate items)

- **N-1 — lane-id token (systemic, pre-adjudicated; not scored as a class-5
  finding).** Header `lane: w1-cc-0086-karda` (artifact :11) is CC-row-based,
  while coverage.jsonl records `w1-cu-086-karda` for this exact cell and
  KRD-19(2) prescribes unit-based ids "matching coverage.jsonl" with CC-row-based
  header ids retired (S-9). Facts I verified: (a) the mismatch is wave-systemic
  — census over all W1 karda artifacts: 24/24 headers carry `w1-cc-NNNN-karda`
  (pilot artifacts carry `pilot-cc-NNNN-karda`); all five CU-086 siblings carry
  `w1-cc-0086-<lang>`; (b) the lane self-flagged it ("used verbatim from the
  work order … flagging in case the controller normalizes", LIMITATIONS karda);
  the controller-issued work order itself is not committed in the repo (grep
  for `w1-cc-0086-karda` under lode/ hits only sibling review dossiers), so the
  verbatim-pin claim rests on the census + four sibling lanes' concordant
  testimony; (c) this exact mismatch class was already adjudicated by
  pilot-t17 **S-9** (REVIEW.md:424-427): "verified as real, keep it at the
  integration gate", with the cc-based pilot headers accepted and §9
  non-re-litigation in force; a revise lane could not repair the token without
  new controller direction (it would receive the same work-order id).
  **Exact correction if the controller normalizes:** artifact :11 →
  `/ lane: w1-cu-086-karda` (one token; nothing else). I flag my classification
  explicitly so the controller can overrule it into a REVISE if it wants
  per-artifact enforcement of KRD-19(2).
- **N-2 — date fields.** Header `date: 2026-09-22` (lane authoring date; the
  same token appears in every W1 header I sampled, all five CU-086 siblings
  included) vs SOURCE.md "Translation date: 2026-09-23", VERIFICATION.md
  "date: 2026-09-23 (W1 authoring gate)", coverage.jsonl `"date": "2026-09-23"`,
  and commit 6697c680e dated 2026-09-23. Both dates are genuine (authoring vs
  controller assembly/gate); the A1 field is present. Noted, not scored.
- **N-3 — two comment-prose precision nits (dropped families; no policy
  weight).** (i) Artifact :86-87 "the 28-byte CBOR header #"004c011e581c"":
  the constant is 6 bytes; the source name `param_header_28_bytes` (:38) means
  "header *for a 28-byte* parameter", and in the 2/3-param variants the
  header+digest pair repeats per further parameter (:106-110, :140-146) — the
  prose could be misread as one header followed by N digests. (ii) Artifact
  :66 "once per parameter under and {} (one to three parameters)": the
  single-param wrappers use a bare `expect` (:186, :251); `and {}` appears only
  in the 2-3-param conjunctions (:205-208, :230-234, :269-272, :293-297). Both
  are family-level contract summaries of legs nothing renders; the constants
  and per-parameter structure are themselves quoted correctly elsewhere
  (:39-40, :87). Not scored; exact rewrites available if a comment pass is
  ever wanted.
- **N-4 — unit-level purpose-token divergence (controller reconciliation per
  KRD-18).** This artifact records `purpose: spending` (per S-3: the rendered
  row subject wraps spending validators, source :5-6; CU-084 twin precedent);
  the cardalog sibling records `minting+spending` (its own LIMITATIONS flag the
  divergence for controller reconciliation). The karda token itself is
  consistent with cabol/pascard (`spending`) and with the adabasic entry's
  substance; unit-level reconciliation is the controller's role, not a karda
  finding.

## 6. Checks run (this session, exact commands)

1. `shasum -a 256` on artifact + corpus source → both match pins (5550d335…,
   5bfa97d4…).
2. Read corpus source in full (300 lines) at the pinned path.
3. Read artifact in full; `awk END{print NR}` = 108; `grep -nvE "^/"` → only
   line 13 (blank) — comment-only verified.
4. `_build/install/default/bin/karda check` on: CU-086 artifact (exit 1,
   `karda vector: empty` — verbatim match with VERIFICATION.md), locked fixture
   (exit 1, `karda syntax line 1, column 1-…: unexpected character` — matches
   HARNESS.md baseline), CU-201 karda (exit 1, `karda vector: empty`), CU-084
   karda (exit 1, `unexpected character` 1:1), `/dev/null` (exit 1, `karda
   vector: empty`).
5. `shasum -a 256` on locked fixture (matches style-guide pin ad279f33…),
   PHASE8-DESIGN-ACTIONS.html (matches 454ed2ab…f9bf4), sections/karda.md,
   REVIEW-RUBRIC.md, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, CU-201 karda
   (matches its accepted dossier's pin 829cd447…), CU-084 karda.
6. PHASE8-DESIGN-ACTIONS.html spans read: :185-195 (identity-literal table,
   Karda row + open-decision note), :1265-1272 (frozen Karda extension list).
7. Corpus pinned repo `LICENSE` read → MIT (Anastasia Labs 2024).
8. `waves/W1-selection.md:61` read → CC-0086 row (category, MIT, path, row note
   "off-chain codegen not translated").
9. coverage.jsonl CU-086 rows + review-log.jsonl `pilot-r1-CU-084-…-karda` /
   `pilot-r1-CU-201-…-karda` rows read (read-only; no ledger written).
10. pilot-r1 CU-201-nft-mint-karda REVIEW.md scanned (verdict, a6, empty-vector
    treatment); pilot-t17 REVIEW.md §S-3 (:396-402), §S-9 (:424-427), §9 read.
11. CU-084 karda and CU-201 karda artifacts read in full.
12. Sibling spot-checks: .abas (VALIDATOR Wrapper / SPENDING CONTEXT grep),
    .pascard (bare-accept body), .cabol/.clog header fields; W1 karda lane/date
    census (10 headers read + full `grep -h "^/ lane:" */*.karda` census).
13. `src/karda/surface.ml:395-445` and `src/karda/karda_main.ml:760-840` read
    (diagnostic semantics: KARD-E2400 empty-significant-source refuse;
    `cmd_check` flow) — read-only, no build.
14. git: `git log -1 6697c680e` (date/subject), `git status --short` unit dir
    (clean), `git log --oneline -- …karda` (single commit).
15. WORK-ORDER-TEMPLATE.md lane/reviewer/date fields and the lane law at :127
    read.

## 7. What I did NOT check

- **No build was run** (ask prohibition): I cannot attest that the sources of
  `_build/install/default/bin/karda` (symlink dated Sep 13 23:43) equal the
  base-commit pin `2c2700dcc…`; the binary existed and ran, and its output
  matches the controller's 2026-09-23 gate record and the HARNESS.md
  2026-09-22 baseline verbatim.
- Sibling artifacts (adabasic/cabol/cardalog/pascard) were spot-checked only
  where the karda lane cites them; their own verdicts belong to their
  reviewers.
- The controller-issued W1 work-order documents are not committed in the repo;
  the "lane id verbatim from work order" claim is corroborated by the 24/24
  census and sibling testimony, not by the work-order text itself.
- Corpus code was never executed (law); the Aiken source was read only.
- linked-list/advanced.ak (LIMITATIONS byte-layout cross-check cite) was not
  fetched; the layout was verified directly from this source (:42-65, :73-168),
  which is stronger evidence for the claims the artifact makes.
- Campaign ledgers were read read-only (coverage.jsonl, review-log.jsonl) and
  never written; STATUS.md, units.jsonl, catalogue-map.jsonl, campaign.lock.json
  were not opened.
- I did not run `dune exec karda -- check` (the VERIFICATION.md spelling); I ran
  the equivalent installed binary directly, which VERIFICATION.md itself states
  is what `dune exec` executes.

## 8. Verdict

**ACCEPT** — zero scored findings in all six classes; record coverage as
**`accepted-pending-route`** (a6_confirmed = true; route rejects with the
reproduced, logged `karda vector: empty` / exit 1). N-1..N-4 are
controller-directed integration-gate notes, not artifact findings; the N-1
correction, if the controller normalizes lane ids wave-wide, is the single
token at artifact :11 → `/ lane: w1-cu-086-karda`.
