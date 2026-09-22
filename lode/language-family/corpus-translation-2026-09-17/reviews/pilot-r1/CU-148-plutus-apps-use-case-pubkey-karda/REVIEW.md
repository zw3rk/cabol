# Senior review — CU-148-plutus-apps-use-case-pubkey × karda (pilot round 1, T-14)

**VERDICT: ACCEPT** — zero findings in all six rubric classes. Record as
**accepted-pending-route** per plan A6 / rubric §5: the base-commit karda route
rejects the locked surface (reproduced below, identical to the locked fixture's
own rejection), every locked-surface form the artifact uses is sanctioned, and
the failure is logged in VERIFICATION.md. Re-verify at the wave integration gate.

- **a6_confirmed: true** — see §7.
- Revise rounds used: 0 of 2.

## 0. Reviewer identity and independence

- Reviewer model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh. Reviewer is not the author lane (plan I-6, L-5).
- Date: 2026-09-22. Campaign base commit:
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified ancestor of HEAD
  `be17e1b922700e86446c72d18dab1e38dbaa5990` via `git merge-base --is-ancestor`
  → exit 0).
- Bias control (plan §9): the translator's self-report is not in the repo and was
  not requested or reconstructed. SOURCE.md / LIMITATIONS.md were treated as
  claims under audit only; every testable claim was checked against the source,
  the authorities, or my own command runs, and none was credited as proof. I did
  not read the verdicts of the sibling pilot-r1 review dossiers (only one prior
  dossier's header/SHA256SUMS format, for dossier convention).
- Writes: only this REVIEW.md and the sibling SHA256SUMS, inside
  `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-148-plutus-apps-use-case-pubkey-karda/`.
  No ledger, no src/test/examples, no corpus write; no dune build / make; no
  corpus code executed.

## 1. Materials

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.karda`
  — sha256 `7a4df03659515839e34b889f17938a84cba5b4ca61f61534ead49ed67940c244`,
  verified by my own `shasum -a 256`, matches the ask and the campaign record.
  68 lines, ASCII, no tabs, ends `];\n` (`od -c`).
- Source of record (read in full, 133 lines):
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PubKey.hs`
  — sha256 `c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188`,
  verified by my own `shasum -a 256`; matches the ask, the artifact header
  (line 6), SOURCE.md, and corpus manifest row CF-0011036.
- Companions under audit: SOURCE.md, LIMITATIONS.md (karda § lines 40–50),
  VERIFICATION.md (karda block lines 30–35) in the unit directory.
- Authorities: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`;
  `sections/karda.md` (KRD-01…KRD-15, verification note lines 239–252);
  locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (sha256
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — my
  shasum matches the value recorded in karda.md lines 5–6); Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` —
  my shasum matches karda.md's `454ed2ab…f9bf4`); HARNESS.md (§Surface-baseline
  caveat, §Baseline route evidence); plan §8 checklist A1–A12; pre-lock FC00/FC02
  karda examples (layer comparison); sibling CU-029 karda artifact (cohort
  disposition precedent).

## 2. Class 1 — Fidelity (blocking): PASS, no findings

The source's entire on-chain validator is one check (PubKey.hs:38–39):
`mkValidator pk' _ _ p = V2.txSignedBy (V2.scriptContextTxInfo p) (unPaymentPubKeyHash pk')`,
with `RedeemerType = ()` / `DatumType = ()` (PubKey.hs:43–45) — both ignored by
the validator. Everything else in the module is wallet-side PAB client code
(`pubKeyContract` PubKey.hs:68–116, `awaitChainIndexSlot` :119–132,
`PubKeyError`/prisms :54–64) and compile-time parameter machinery
(`typedValidator`/`mkTypedValidatorParam`/`wrap` :47–52).

- **The single policy check is traceable:** artifact:56
  `require["unauthorized";(datum`owner) in tx`signatories];` — `txSignedBy`
  over the tx info is exactly membership of the payment-key hash in the decoded
  signatory list; this is the locked fixture's own signer idiom
  (family_vesting_claim.karda:4) with sanctioned semantics (authority
  965–971: membership "traverses the complete decoded signatory list with its
  runtime length and no numeric cap"). Nothing inverted: `require` aborts on
  false (authority 936–940), so spend succeeds iff owner signed — same polarity
  as the source Bool.
- **Datum/redeemer ignore:** recorded (artifact:19–20, 61; LIMITATIONS.md:44).
- **No policy-bearing literals in the source** (no deadline, no value, no key
  literal — the key arrives as a parameter); nothing to drop. No branches or
  state transitions exist in the source validator; none invented in the artifact.
- **Purpose never swapped (A9):** source is a spending validator (V2
  TypedValidator over datum/redeemer/ScriptContext, locked via
  `mustPayToTheScriptWithDatumInTx`, PubKey.hs:79); artifact states
  `purpose: spending` (header:8) and states purpose at the combinator call site
  via `PlutusV3.spendingValidator` (artifact:62), per LD-K3 (authority 893–902).
  Corpus catalogue row CC-0148 records "Script purpose: Spending".
- **Forced deviations, recorded not silent** (per ask: judge the recording, not
  the gap):
  1. Parameter→datum relocation of the key (artifact:28–41; LIMITATIONS.md:42):
     forced — the frozen karda extension list contains no validator-parameter
     form (authority 1266–1270: freeze covers only `module`, top-level
     `imports:`, namespace resolution, `constrType`, `cast`,
     `spendingValidator`, `exportValidator`; LD-K3's `spendingValidator` takes
     exactly `[datumType;userFunc]`, authority 908–927), and embedding a
     28-byte PKH literal is barred because the spelling is an open decision
     (KRD-12; authority 189–193 "The exact AdaBasic and Karda
     constant-literal spellings remain open decisions"; 1277–1280 open-decisions
     list; KRD-15.1). The recording is accurate, including the consequence:
     "The per-key distinct-script-address deployment property … does not
     survive" (artifact:38–41; LIMITATIONS.md:43).
  2. `()` datum → required-Just `PubKeyDatum` (artifact:36–38;
     LIMITATIONS.md:44): forced — the locked combinator always requires a Just
     datum of the stated type (fixture:9–13; authority `unwrapJust` 908–918;
     KRD-15.3 "a no-datum spending validator is unattested"). The narrowing
     (a spend now needs a decodable datum on the spent UTxO "where the source
     carried a () datum") is stated verbatim as "a recorded deviation forced by
     the surface".
  3. Off-chain client code untranslated (artifact:43–48; LIMITATIONS.md:46):
     correct scoping — the locked surface expresses on-chain validators only;
     the named items (lock-tx build/submit/confirm-await, chain-index sync
     polling, PubKeyError sum) all verified present in the source at the cited
     spans and all wallet-side.
- Header's source quotation (artifact:16–17) matches PubKey.hs:38–39 modulo the
  `V2.` qualifiers and the prime on `pk'` — a comment paraphrase, semantically
  exact. All LIMITATIONS.md line citations into PubKey.hs that I checked
  (38–39, 43–45, 44–45, 47–52, 54–64, 68–116, 79, 84, 111–112, 119–132) are
  accurate.

## 3. Class 2 — Surface legality (blocking): PASS, no findings

Every code-bearing form in the artifact is attested by the locked fixture or the
authority; form-by-form:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| 1–48 | A1 provenance + mapping notes as `/` slash comments, one `/` per line | KRD-02; authority 981–985 (q slash-comment rules; slash at line start or after whitespace) |
| 50 | ``imports:`PlutusV3`PubKeyDatumV1;`` | KRD-03(1)/KRD-14; fixture:2 (identical shape, module name substituted) |
| 53–58 | ``pubKeyLogic:{[tx;datum] … 1b`` + `` };`` | KRD-03(2); fixture:3–7 |
| 54–55 | slash comments inside the lambda body | lexical comment rule (authority 983–985: slash starts a comment at line start or after whitespace); cohort precedent CU-029:49–50 |
| 56 | ``require["unauthorized";(datum`owner) in tx`signatories];`` | KRD-06/KRD-07/KRD-10; fixture:4 verbatim shape — parenthesized bracketless lookup left of infix `in` is the authority's own disambiguation rule (authority 965–967) |
| 57 | `1b` scalar Boolean result | KRD-07/KRD-12; fixture:6; authority 936–940 |
| 62–65 | ``compiledValidator:PlutusV3.spendingValidator[ PubKeyDatumV1.PubKeyDatum; pubKeyLogic ];`` | KRD-03(3); fixture:10–13 including the qualified datum reference (KRD-14: "reference it qualified as VestingDatumV1.VestingDatum") |
| 68 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-05; fixture:16 verbatim |

- **No invented syntax** (KRD-13): no dossier algebra, no retired vector-leg
  route, no glyph/Unicode syntax, no `on Tag:` dispatch, no pre-lock boundary
  narrowing, no percent comments.
- **No cross-language leakage** (A3): no Pascal/BASIC/Prolog/COBOL tokens; the
  words "Haskell:" and the quoted `mkValidator …` appear only inside slash
  comment prose.
- **No layer mixing** (KRD-01): the whole file is locked-surface; the header
  cites the layer ("translated onto the locked Karda surface", artifact:15).
- **A7 (no fabrication / no pseudo-imports / no embedded UPLC):** the artifact
  embeds no UPLC and no host-language code. The imported `PubKeyDatumV1` does
  not exist as a repo file — but neither does the locked fixture's own
  `VestingDatumV1`: my repo-wide grep (`grep -rln VestingDatumV1 test src
  examples …`) found only fixture/artifact/style-guide/review references, no
  module source; the module's source is specified by the authority as part of
  LD-K3's *public implementation contract* (authority 943–954) and is to be
  compiled by the product ("Karda module and adapter: Compile the actual
  PlutusV3 adapter and VestingDatumV1 module sources", authority ~1213). Since
  KRD-14 bars inline datum redeclaration in the artifact, a per-contract
  `<Noun>DatumV1` import whose `constrType` definition is stated in the header
  (artifact:33–36: tag 0, single field `owner` of type `PlutusV3.PubKeyHash` —
  a well-formed locked `constrType` contract: explicit tag, unique ordered
  keys, matching type count) is the only compliant spelling, it is the
  cohort-wide pattern (CU-029 `SimpleTransferDatumV1`, CU-005/017/019/032/041/
  084/112 likewise), and LIMITATIONS.md:50 discloses the file-level status
  honestly. This is a declared library dependency, not a fabricated capability
  — not a pseudo-import. See observation O-1 for the controller-side
  provisioning item.
- `PlutusV3.PubKeyHash` as the stated field type is the sanctioned type name
  (authority 956–958: "PubKeyHash is the PlutusV3 name for the family's exact
  28-byte payment-key hash type"); `unPaymentPubKeyHash pk'` in the source is
  exactly that unwrapped hash, so the datum field type is semantically right.

Route behavior was **not** used as the legality test (per ask and rubric §5):
the artifact's exit-1 rejection at line 1 column 1 is the pre-lock route
rejecting the q slash comment that opens every locked-surface file — the locked
fixture itself is rejected identically by the same binary (§7, check C4).

## 4. Class 3 — Idiomaticity (quality): PASS, no findings

- The file is a near-verbatim structural clone of the locked exemplar adapted
  to a one-check policy: same four-part skeleton in the same order (comment →
  `imports:` → policy lambda → combinator → export), same fixture comment
  phrasings where the semantics coincide ("Pure business logic receives
  checked TxInfo and PubKeyDatum values." after fixture:1; "The combinator
  fixes purpose …" after fixture:9; "Entry selection is explicit; the binding
  name has no special meaning." verbatim fixture:15), same `unauthorized`
  message for the signer gate as fixture:4.
- Naming per KRD-11: lowerCamelCase `pubKeyLogic` / `compiledValidator`
  (fixture:3,10 pattern); no value capitalized to look like a type.
- The FC00–FC07 karda examples are pre-lock (percent comments, plan-shaped
  route — confirmed by reading FC00/FC02 `port.karda`; authority 1040–1041),
  so per karda.md's two-layer rule the locked fixture, not the FC examples, is
  the idiom model for this artifact; judged against it, the artifact reads
  native.
- Single-`require` policy needs no per-leg bindings or reductions (KRD-08 not
  engaged); no timing check exists in the source, so none was invented
  (contrast KRD-09 — correctly absent).
- No non-idiomatic-but-legal constructs found; nothing to suggest rewriting.

## 5. Class 4 — Honesty (blocking): PASS, no findings

Every testable claim in the companions was audited against reality; none is
overstated, and the recorded limitations are complete relative to what I
independently found in the source:

- LIMITATIONS.md:42 "No locked validator-parameter form (authority
  1267-1269)" — verified: the Freeze sentence spans authority 1266–1270 and
  lists no parameter mechanism. Citation range substantively exact.
- LIMITATIONS.md:44 "datum-less spending unattested, KRD-15.3" — verified:
  karda.md KRD-15.3 says exactly that.
- LIMITATIONS.md:45 "No frozen PKH identity-literal spelling (KRD-15.1)" —
  verified: karda.md KRD-15.1; authority 189–193 and 1277–1280.
- LIMITATIONS.md:48 "Parse gate not run by this lane (L-4/A5) … the
  base-commit route rejects locked forms (karda.md verification note, lines
  239-252)" — verified: karda.md lines 239–252 are the verification note, and
  its recorded fixture rejection matches my own run byte-for-byte.
- LIMITATIONS.md:50 "PubKeyDatumV1 is named, not present as a repo file —
  same status as the fixture's VestingDatumV1 (surface library module per
  LD-K3's implementation contract, authority lines 943-954)" — verified: my
  grep found no module file for either name; authority 943–954 is precisely
  the VestingDatumV1 module block. "its constrType definition is stated in the
  artifact header" — verified at artifact:33–36.
- LIMITATIONS.md:50 "Datum field name `owner` and require message
  `unauthorized` are introduced: the source parameter is anonymous (pk') and
  its Bool validator carries no failure text" — verified against PubKey.hs:38
  (parameter `pk'`, return type `Bool`, no message anywhere in the validator).
- LIMITATIONS.md:50 lane-independence note claims coincidence with CU-029's
  disposition — verified by reading CU-029's karda artifact: identical
  relocation, identical `<Noun>DatumV1` pattern, identical header language.
- SOURCE.md karda block: artifact path ✓ (exists, hash matches), "Purpose
  (source): spending" ✓ (catalogue row CC-0148 "Script purpose: Spending";
  source shape), "Provenance verified by lane: yes" — consistent with the
  evidence: the header's source-sha256 equals the independently computed hash
  of the pinned file. (The lane's internal process is not auditable from the
  repo; the recorded data is correct.)
- No fake verification data: VERIFICATION.md does not claim exit 0 or any
  parse success; it records exit 1 with the exact diagnostic I reproduced, and
  names the state `parse-rejected-route-prelock`, deferring
  accepted-pending-route to senior review — precisely the A5/A6 law.
- Artifact header claims (mapping of boundary work to the combinator,
  "resolved from the installed module set like the fixture's VestingDatumV1",
  client-code exclusion) all check out against authority 893–927 and the repo
  state as described above.

No class-4 finding → no REJECT trigger.

## 6. Class 5 — License/provenance (blocking): PASS, no findings

- Header block (artifact:1–12) is complete per KRD-02/A1: unit-id ✓,
  corpus-row CC-0148 ✓, source-repo IntersectMBO/plutus-apps ✓, source-commit
  `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` ✓, source-path
  `plutus-use-cases/src/Plutus/Contracts/PubKey.hs` ✓, source-sha256 ✓
  (independently recomputed), license Apache-2.0 ✓, purpose spending ✓,
  base-commit `2c2700dcc…` ✓ (matches the ask; verified ancestor of HEAD),
  date 2026-09-22 ✓, lane `pilot-cc-0148-karda` ✓, reviewer ✓.
- Reviewer field reads `queued (a senior review is pending; you never
  self-accept)` — correct per the ask: this artifact has had no earlier review
  round, so bare `queued` (with annotation, no reviewer id) is the right
  spelling; a queued-plus-reviewer-id form would have been wrong here.
- Provenance chain cross-verified against the corpus itself: catalogue row
  CC-0148 (`catalogue/tables/contract_catalogue.jsonl`: "plutus-apps use case
  — PubKey", canonical use case "Public-key payment", repo URL
  IntersectMBO/plutus-apps, Script purpose Spending) and manifest row
  CF-0011036 (`manifest/contract-files.jsonl`: source_path
  `plutus-use-cases/src/Plutus/Contracts/PubKey.hs`, commit_sha `dbafa0ff…`,
  sha256 `c16a63c3…`, contract_ids include CC-0148). Snapshot directory name
  `dbafa0ffdc1b` matches the pin.
- License (A8): the pinned snapshot's own `LICENSE` file begins "Apache
  License / Version 2.0, January 2004" — Apache-2.0 as recorded; not GPL/AGPL,
  no user-decision gate engaged. License preserved in the artifact header.

## 7. Class 6 — Parse evidence (blocking): PASS, no findings. A6 determination: **a6_confirmed = true**

VERIFICATION.md karda block (lines 30–35) records: command
`dune exec karda -- check <artifact>` (executed via
`_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
1-line 1, column 1: unexpected character`.

My reproduction (the exact command the ask names, run from
`/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— byte-identical diagnostic and exit code to the logged record.

Control run proving the failure is the pre-lock route, not the artifact:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

The locked exemplar is rejected identically (line 1 column 1 is the opening `/`
slash comment, which the pre-lock route does not treat as a comment — karda.md
239–252; HARNESS.md §Baseline route evidence records the same 2026-09-22
result). Route binary provenance: `_build/install/default/bin/karda` →
`_build/default/src/karda/karda_main.exe`, built Sep 14 08:45, i.e. after the
last commit touching `src/karda` (`2a52e488c`, Sep 13 23:49); `git status`
shows no uncommitted `src/karda` changes — the binary is not stale relative to
the source it routes, and no build was run (per instruction).

A6 (rubric §5) both prongs satisfied:
(a) every locked-surface form the artifact uses is sanctioned by the locked
fixture / Phase 8 authority / style guide — §3 table, form-by-form;
(b) the parse failure is reproduced (above) and logged (VERIFICATION.md:30–35,
matching, with the baseline pin recorded at VERIFICATION.md:4).
→ The artifact qualifies for **accepted-pending-route**; it must not be
weakened into pre-lock spelling to please the route (HARNESS.md §Surface-
baseline caveat), and the row re-verifies at the wave integration gate.

## 8. Non-blocking observations (not findings; no artifact change requested)

- **O-1 (controller-side, integration gate):** `PubKeyDatumV1` — like the
  fixture's `VestingDatumV1` and every corpus `<Noun>DatumV1` module — has no
  materialized module source in the repo today. When the locked route lands,
  the LD-K3 library deliverable (or a schema/module registry entry) must
  provide `PubKeyDatumV1` with the contract stated at artifact:33–36
  (`PubKeyDatum:PlutusV3.constrType[0; `owner!(PlutusV3.PubKeyHash)]` shape),
  or the import will not resolve. This is a product-provisioning item, not an
  artifact defect; the adabasic lane's note (LIMITATIONS.md:15) raises the same
  registry question for its side.
- **O-2 (cohort consistency):** the header comment placement differs trivially
  from the fixture (fixture puts "Pure business logic …" at line 1 above
  `imports:`; this artifact and CU-029 put it directly above the lambda). Both
  are KRD-02-legal; noting only so the controller sees the cohort settled on
  comment-adjacent-to-subject placement.

## 9. Checks run (this session, in order)

- C1 `shasum -a 256` on the artifact → `7a4df036…c244` = ask/record. PASS.
- C2 `shasum -a 256` on the corpus PubKey.hs → `c16a63c3…8188` = ask/header/
  SOURCE.md/manifest. PASS.
- C3 Read artifact (68 lines) and source (133 lines) in full.
- C4 `_build/install/default/bin/karda check <artifact>` → exit 1, `karda
  syntax line 1, column 1-line 1, column 1: unexpected character` = the logged
  diagnostic exactly. PASS (as A6 evidence).
- C5 `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
  → exit 1, identical diagnostic (route-vs-locked-surface control). PASS.
- C6 `shasum -a 256` fixture → `ad279f33…6153` = karda.md's recorded value.
- C7 `shasum -a 256` PHASE8-DESIGN-ACTIONS.html → `454ed2ab…9bf4` = karda.md's
  recorded value.
- C8 Read rubric, karda.md (full), HARNESS.md gate/caveat sections, plan §8
  A1–A12 (sed 280–310).
- C9 Read authority line ranges 185–195, 430–445, 865–990, 1035–1045,
  1200–1220, 1260–1290 (sed/grep -n) → verified every authority citation used
  by karda.md, the artifact header, and LIMITATIONS.md (190–192/1279–1281 open
  literal decision; 432–443 lookup+registration rules; 871–888 LD-K1/K2;
  893–927 LD-K3 combinator+adapter; 936–940 require semantics; 943–954
  VestingDatumV1 module; 956–958 PubKeyHash type; 959–964 frozen extensions;
  965–971 membership/unknown keys; 977–985 checked views + comment rules;
  1040–1041 pre-lock examples; 1208 percent-not-comment; 1216 malformed
  signer; 1266–1270 freeze list).
- C10 `grep -rln "VestingDatumV1" test src examples lode/…` and
  `grep -rln "PubKeyDatumV1" examples lode` → no module source files exist for
  either; references only (fixtures, artifacts, style guides, reviews).
- C11 Corpus catalogue `grep "CC-0148" catalogue/tables/contract_catalogue.jsonl`
  → row fields match SOURCE.md (name, Public-key payment, Spending, repo URL).
- C12 Corpus manifest `grep …PubKey.hs manifest/contract-files.jsonl` →
  CF-0011036 with commit/sha256/contract_ids as recorded.
- C13 Snapshot `LICENSE` head → "Apache License Version 2.0".
- C14 `git merge-base --is-ancestor 2c2700dcc HEAD` → exit 0; `git rev-parse
  HEAD` → be17e1b92.
- C15 Binary staleness: `ls -la _build/default/src/karda/karda_main.exe`
  (Sep 14 08:45) vs `git log -1 --format='%h %ci' -- src/karda` (2a52e488c,
  Sep 13 23:49); git status clean for src/karda.
- C16 Byte hygiene: `grep -c $'\t'` → 0; `file` → ASCII text; `tail -c 20 |
  od -c` → ends `];\n`.
- C17 Read CU-029 karda sibling artifact in full → cohort disposition
  precedent confirmed (same relocation, module naming, header language).
- C18 Read FC00/FC02 karda `port.karda` → pre-lock layer confirmed (percent
  comments), KRD-01 two-layer story holds.
- C19 Form-by-form diff of artifact vs locked fixture (imports line, lambda,
  require+membership, `1b`, combinator with qualified datum ref, export
  registration) → §3 table.

## 10. What I did NOT check

- Did not run `dune exec karda -- check` through dune itself (dune invocations
  barred by the ask); ran the installed route binary the ask names — per
  VERIFICATION.md:5 the two are equivalent ("installed route binaries; dune
  exec <cli> equivalent"), and my diagnostic matches the logged dune-exec
  result byte-for-byte.
- Did not compile, elaborate, or execute the artifact to UPLC; no locked route
  exists at the base commit to do so, and corpus code must never be executed.
- Did not run the karda test suite or any other gate beyond the single named
  parse command (C4/C5).
- Did not audit the sibling-language CU-148 artifacts (.abas/.cabol/.clog/
  .pascard) or their VERIFICATION.md blocks beyond noting the karda-relevant
  fields; they are other reviewers' scope.
- Could not audit lane-internal process claims ("Provenance verified by lane:
  yes", the L-1 lane-independence note) beyond the consistency of the recorded
  data; the translator self-report was not sought (bias control).
- Did not read sibling pilot-r1 REVIEW.md verdicts (independence); the
  existence of a CU-148-adabasic dossier was noted from directory listings only.
- Whether a controller-side schema/module registry will carry PubKeyDatumV1 is
  not verifiable from this seat (observation O-1).
- Did not touch any campaign ledger; did not verify ledger state (out of scope
  and barred).

## 11. Verdict

**ACCEPT** — zero findings in classes 1–6. a6_confirmed **true**. Record the
coverage row as **accepted-pending-route** (base-commit route rejects the locked
surface; forms sanctioned; failure reproduced and logged), re-verified at the
wave integration gate per A6. Revise rounds used: 0/2.
