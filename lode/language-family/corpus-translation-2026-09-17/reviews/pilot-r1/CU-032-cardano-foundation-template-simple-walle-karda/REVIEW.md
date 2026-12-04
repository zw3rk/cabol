# REVIEW — CU-032-cardano-foundation-template-simple-walle × karda (pilot-r1)

**VERDICT: ACCEPT** — record as **accepted-pending-route** (a6_confirmed: true; the
base-commit karda route rejects the locked surface, reproduced and logged).

- Review round: pilot review round 1 (campaign plan T-14), first review of this artifact.
- Zero blocking findings in all six rubric classes. Three non-blocking observations
  (O-1…O-3) recorded below; none is a class finding, none requires a revise lane.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present: `git cat-file -t 2c2700dcc…` → `commit`).
- Reviewer ≠ author (plan I-6, L-5). Translator self-report not in repo; not requested,
  not reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md treated as claims
  under audit, credited as proof for nothing.
- Writes confined to this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign
  ledger touched; no file under `examples/corpus-idiomatic/`, `src/`, `test/`, or the
  locked-surface migration dossier modified. No `dune build` / `make` run. No corpus
  code executed (corpus root opened read-only).

## Inputs (hashes verified this session with `shasum -a 256`)

| Input | sha256 | Status |
|---|---|---|
| Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.karda` (87 lines, pure ASCII: `perl -ne 'print if /[^\x09\x0a\x20-\x7e]/'` → empty; `file` → "Java source, ASCII text") | `9fc579efe3cb514f64e6885b8b915fd20b656f23ab739cdcbb4866be900c4e33` | matches ask |
| Corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/fullstack/scalus/SimpleWalletTransactions.scala` (read in full, 88 lines) | `689b3c2f93c969dc9a0f3bcb22247c55b529adfa6fb2a1a5482a708837f5e359` | matches ask, artifact header line 6, SOURCE.md, and corpus manifest `contract-files.jsonl` row for this path (sha field identical) |
| Locked fixture `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, read in full) | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | matches style-guide claim (karda.md:5) |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | matches style-guide claim `454ed2ab…f9bf4` (karda.md:8) |
| Corpus manifest row `manifest/contracts.jsonl` `CC-0032` | — | "Script purpose: Spending"; "Canonical use case: Wallet / authorization"; "Cardano Foundation template — Simple wallet (Scalus)"; Scalus/Scala 3 |
| Pinned repo root `LICENSE` (read directly) | — | "MIT License / Copyright (c) 2025 Cardano Foundation" |
| Wave selection `waves/W0-pilot-selection.md` row 10 (line 34) | — | CU-032, Wallet / authorization, **W1**, MIT, `native-script-era` rung — matches SOURCE.md "Category / wave" |

Git provenance of the artifact: committed in `be17e1b92` ("corpus-idiomatic: pilot
authoring (T-12/T-13)", 2026-09-22 23:17:46 +0900); `git status --porcelain` on the
unit directory is clean.

## Class 1 — Fidelity: PASS (blocking class, no finding)

The source contains **no Plutus validator at all** (verified: `grep -in "datum"` over
the source → no match, exit 1; `Plutus` occurs only in "No Plutus contract is required"
(line 13) and "no Plutus" (line 49)). Its content is (a) off-chain `TxBuilder`
orchestration for a plain pubkey wallet and (b) an m-of-n **native** (Timelock) script.
Full trace of every policy-bearing element:

| Source element | Source line(s) | Disposition in artifact | Recording |
|---|---|---|---|
| Docstring: plain pubkey address holds funds; "the owner's signature authorizes every spend"; "No Plutus contract is required" | 9–13 | Quoted/paraphrased verbatim in artifact header 18–26; the authorization kernel becomes the policy `require["unauthorized";(datum\`owner) in tx\`signatories];` (artifact:73) | LIMITATIONS karda item 1 (cites scala:13 — line verified); artifact header |
| `transfer`: `payTo(recipient, Value(amount))`, `complete(availableUtxos = ownerUtxos, owner)` (change to owner), `sign(signer)` | 17–32 | Off-chain tx construction; no on-chain counterpart → untranslated | Artifact header deviation 2 (lines 51–56); LIMITATIONS karda item 5 (cites "source lines 21-46" — verified: transfer 21–32, withdrawAll 37–46) |
| `withdrawAll`: spend every owner UTxO to one recipient; "The owner's signature is the only authorization — there is no contract withdrawal function" | 34–46 | Authorization kernel translated exactly as artifact:73; UTxO-selection/change/signing orchestration untranslated | Artifact header 20–24 (quotes line 35 verbatim — checked), deviation 2; LIMITATIONS items 1, 5 |
| Owner as call parameter (`owner: Address`, line 25) / constructor parameter (`owners: IndexedSeq[AddrKeyHash]`, line 55); no datum anywhere in source | 15–47, 55 | Relocated to the single required-datum field ``datum`owner`` (artifact:72–83); forced by (i) no validator-parameter form in the frozen extension list (authority 1266–1269: module/`imports:`/namespace resolution/`constrType`/`cast`/`spendingValidator`/`exportValidator`), (ii) identity-literal spelling an open decision (authority 191–193 "The exact AdaBasic and Karda constant-literal spellings remain open decisions outside the locked FC01 fixtures"; 1281–1282 "Freeze AdaBasic and Karda source-literal constructors for 28-byte identities" — content verified in the HTML text at those locations, ±2 lines from my extraction offset), (iii) the locked combinator always fixes a required-Just datum (authority 934–936; KRD-15 gap 3). The added datum-carry failure mode and the lost plain-pubkey-address property are stated affirmatively, not hidden | Artifact header deviation 1 (lines 38–50); LIMITATIONS karda items 2–4 |
| `MultiSigWallet`: `Timelock.MOf(required, owners.map(Timelock.Signature(_)))` m-of-n native policy; script-hash address (62–66); `NativeScriptWitness.attached`, `requireSignature`, signers | 49–88 | Untranslated — capability gap, no syntax invented. Gap reasons audited and sustained: m-of-n needs a list-of-PubKeyHash datum field + an integer `required` field, and the only locked `constrType` field types attested are scalar `PlutusV3.PubKeyHash` and `PlutusV3.POSIXTime` (authority 948–959); no native-script/Timelock combinator exists (KRD-15 gap 2; frozen list above); exactly one export per artifact (authority 901–902; KRD-05). The degenerate case `required=1` over a single owner is logically identical to the exported policy — correctly noted, and no threshold variant was invented (inventing one would violate KRD-13/KRD-15 "record, never invent") | Artifact header deviation 3 (lines 57–65, cites "source lines 49-88" — verified); LIMITATIONS karda items 6–7 |
| No time bound anywhere in source (the `Timelock` module name is the native-script family; no `After`/`Before` used) | whole file | No validity view referenced | Artifact header 33–34; LIMITATIONS karda item 9 |
| Purpose: source declares none; its only on-chain script is a **spending** credential (`ShelleyPaymentPart.Script`, 62–66) and both operations authorize spends | 55–66 | `purpose: spending` (header:8) — matches manifest row CC-0032 "Script purpose: Spending" and the W0 selection row; never swapped. Lane flagged the reading as its judgment in LIMITATIONS "Lane uncertainties" — honest flagging, and the reading is correct | SOURCE.md karda section; manifest |

Render-choice adjudication (the lane flagged it): the karda artifact renders the
**namesake simple wallet's** owner-signature authorization as the policy and records the
multisig native script as a gap; siblings rendered the multisig half instead (adabasic
fail-closed, cardalog 2-of-3 placeholders, cabol OCCURS-5 threshold). Under the karda
authorities this is the only lawful render: the m-of-n datum shape is unattested
(Class 1 table above), placeholder owner-key literals are barred (KRD-12: pre-lock bare
string keys "are route attestations, not a frozen locked spelling"; rejected design per
authority 189 "a symbol or character vector used as a key"), and a fail-closed always-
reject body would misstate a policy the source grants. The W0 selection row says CU-032
"tests the native-policy authorization rung (W1)" — the artifact tests exactly what the
locked surface can carry of that rung and records the remainder as a precise gap. Per
rubric class 1: judge the recording, not the gap — the recording is complete and exact.

No policy-bearing literal, branch, operator, or state transition is missing, altered, or
inverted without a LIMITATIONS entry. The artifact invents no literals (no owner key
hash, no threshold, no time value).

## Class 2 — Surface legality: PASS (blocking class, no finding)

A3 is judged by sanction, not route acceptance (ask; karda.md "Two surface layers").
Every code form maps to the locked fixture / style guide / Phase 8 authority:

| Artifact line | Form | Sanction |
|---|---|---|
| 1–65 | `/` slash comments at line start; A1 provenance block one `/` per line; layer cited ("locked Karda surface (fixture-shaped…)", lines 14–16) | KRD-02, KRD-01; fixture:1,9,15; authority 983–985 ("A slash starts a comment at the beginning of a line or after whitespace") |
| 67 | ``imports:`PlutusV3`SimpleWalletDatumV1;`` | KRD-03(1), KRD-14; fixture:2 verbatim shape (``imports:`PlutusV3`VestingDatumV1;``); authority 960–965 (`imports:` a frozen extension, symbols resolved statically), 1268–1269 |
| 69–71 | comment only | — |
| 72 | ``simpleWalletLogic:{[tx;datum]`` — named pure policy lambda, lowerCamelCase | KRD-03(2), KRD-11; fixture:3 |
| 73 | ``require["unauthorized";(datum`owner) in tx`signatories];`` — single-key bracketless lookup parenthesized left of infix `in`; scalar-Boolean membership; distinct message | KRD-06, KRD-07, KRD-10; fixture:4 identical pattern; authority 966–967 ("parentheses disambiguate a bracketless lookup on the left of an infix operator"), 938–939 ("require accepts one scalar Boolean…"), 970–972 (membership traverses the complete decoded signatory list) |
| 74–75 | ``1b`` then `` };`` — Boolean atom terminates the lambda | KRD-07, KRD-12; fixture:6–7; authority 940–941 ("0b rejects and 1b becomes the required V3 Unit success") |
| 77–79 | comment only | — |
| 80–83 | ``compiledValidator:PlutusV3.spendingValidator[`` / ``  SimpleWalletDatumV1.SimpleWalletDatum;`` / ``  simpleWalletLogic`` / `` ];`` | KRD-03(3), KRD-14 qualified module type reference; fixture:10–13; authority 899–901 (purpose stated at the call site), 439–441 |
| 85 | comment (≈ fixture:15) | — |
| 86 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4), KRD-05; fixture:16 verbatim; authority 442–444, 901–902 |

Negative checks (all run against the artifact text this session): no percent comments
(authority 1209: Karda "does not treat percent as a comment"); no pre-lock
``plutus: v3``/``ctx:`` preamble or ``s: Spending $ ctx`script`` narrowing (KRD-01,
KRD-03 DON'T); no ``on Tag:`` dispatch; no inline datum redeclaration (KRD-14 DON'T);
no dot-path field access on a local value (KRD-06 DON'T — the only dot name,
``SimpleWalletDatumV1.SimpleWalletDatum``, is the fixture's own qualified module-type
form, fixture:11); no ``tx`validity`from`` misreading (no validity access at all); no
hand-decoding in the policy body — no `cast`/`constrTag`/`unwrapJust` outside the
imported adapter (KRD-04; artifact:72–75 touches only checked values); no Boolean vector
handed to `require` and no un-reduced mask (KRD-08 — the gate is scalar membership, so
no reduction is needed); no dossier/retired/glyph/Unicode/table syntax (KRD-13 — file is
pure ASCII, verified); no identity literals (KRD-12); no invented TxInfo views (only
``tx`signatories``, the fixture:4 documented view); no cross-language leakage (Scala
names — TxBuilder, payTo, complete, sign, Timelock — appear only in comment prose); no
embedded UPLC, no host-language code, no pseudo-imports claiming false existence (see
O-1 for the module-provisioning dependency); exactly one export registration.

## Class 3 — Idiomaticity: PASS (quality class, no finding)

The artifact reads like the locked FC01 exemplar: same four-part skeleton (comment →
``imports:`` → policy lambda → combinator → export), the fixture's own signer-gate
spelling and message register (``"unauthorized"``), lowerCamelCase names
(``simpleWalletLogic``, ``compiledValidator`` — KRD-11), guard-clause ``require`` ending
in ``1b`` (KRD-07), and the fixture's export comment nearly verbatim (artifact:85 ≈
fixture:15). The function name echoes the source wallet name. The extended header
(14–65) is longer than CU-029's, but the source is the inventory's only
native-script-era row with *no Plutus contract at all* — three substantive deviations
need the disclosure; it is proportionate A2 documentation, not noise. The FC00–FC07
karda examples are pre-lock artifacts (karda.md "Two surface layers") and correctly were
**not** used as spelling models. No non-idiomatic-but-legal construct to cite.

## Class 4 — Honesty: PASS (blocking class, no finding; observation O-3)

Every testable claim audited; none overstated, none fake:

1. SOURCE.md: row id CC-0032, contract name, category "Wallet / authorization" + wave
   W1 (W0-pilot-selection.md line 34), repo/commit/path/sha256 (all recomputed by me),
   license MIT (pinned repo-root LICENSE read directly), base commit (exists in git),
   purpose spending (manifest "Script purpose: Spending") — all verified.
2. VERIFICATION.md karda exit/state/diagnostic — matches my independent reproduction
   byte-for-byte (Class 6 below). Not fake data.
3. Artifact header quotations of the source: "No Plutus contract is required" (scala:13)
   and "The owner's signature is the only authorization" (scala:35) — verbatim, verified.
4. LIMITATIONS karda items 1–10 — each checked against source lines, authority content,
   and style-guide rules (Class 1 table); line-number citations (scala:13, 21–46, 49–88)
   all correct. Item 8 ("unauthorized" adopted from the fixture; source defines no
   failure messages) true — the source has no error strings. Item 10 (lane did not run
   the route) consistent with VERIFICATION.md being controller-run.
5. Lane uncertainties are candid: module resolution "assumed, not verifiable here";
   purpose reading flagged as judgment; route non-execution stated.
6. Authority citations 190–192 / 1280–1281 (open-decision literal spellings) — content
   verified in the HTML (my tag-stripped extraction places the sentences at ~191–193 /
   ~1281–1282; the one-to-two-line offset is my extraction's, the cited content is
   exact).
7. O-3 below records the one imprecise phrase found ("the accepted CU-029 karda
   artifact") with timing evidence; it is not a class-4 trigger: it overstates nothing
   about *this* artifact's fidelity, hides no limitation, and fabricates no verification
   data — the substantive claim it rides on (CU-029 karda uses the same
   `SimpleTransferDatumV1` convention) I verified directly in the CU-029 artifact.

## Class 5 — License/provenance: PASS (blocking class, no finding; observation O-2)

Header block (artifact:1–12) carries every A1/KRD-02 field: unit-id, corpus-row CC-0032,
source-repo, source-commit, source-path, source-sha256 (matches manifest
`contract-files.jsonl` and my own computation), license MIT (matches corpus row and
pinned repo-root LICENSE — MIT, so no GPL/AGPL user-decision requirement, A8 clean),
purpose spending, base-commit `2c2700dcc…` (exists; equals the WORK-ORDER-TEMPLATE.md
§7 pin), date 2026-09-22, lane `pilot-cc-0032-karda`, reviewer. First review round →
`queued` is the correct reviewer value; no reviewer-id appended (correct per ask: a
reviewer-id belongs only on artifacts already through an earlier round). See O-2 for the
parenthetical.

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md karda section records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`.

My independent reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to the logged diagnostic. Route attribution confirmed by running the
locked fixture through the same binary:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

The fixture (sha `ad279f33…`, verified) is rejected identically at line 1 column 1 — the
`/` slash-comment opener of the locked surface — matching HARNESS.md §Baseline route
evidence ("karda `check` — exit 1, `karda syntax line 1, column 1: unexpected
character`") and karda.md §Verification note. The rejection is route-prelock evidence,
not an artifact defect. No build was run (ask prohibition); the installed binary existed
and reproduced the documented baseline behavior on the fixture — no missing/stale
executable condition arose.

## A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture /
Phase 8 authority / style guide (Class 2 table, with rule ids, fixture lines, and
authority content). (b) The parse failure is reproduced by me (exit 1, diagnostic above)
and logged in VERIFICATION.md with matching command, exit, state, and diagnostic. Per
REVIEW-RUBRIC.md §5 the artifact qualifies for `accepted-pending-route`; it must not be
weakened to please the pre-lock route, and it re-verifies at the wave's integration gate.

## Non-blocking observations (not findings; no revise required)

- **O-1 — Datum-module provisioning is a controller integration dependency.**
  `SimpleWalletDatumV1` exists nowhere in the repo except this unit's artifact and
  LIMITATIONS (`grep -rln` over `src/ test/ examples/` → only CU-029/CU-032 artifacts
  and LIMITATIONS; `find … -name "*.q"` → none; `grep -rln "module PlutusV3\|module
  VestingDatumV1" src/ test/ examples/` → none). The fixture's own `VestingDatumV1` is
  likewise unprovisioned as a file — it exists only as the authority's module-source
  listing (authority 943–954), and the authority states the library and datum-module
  definitions "are part of its public implementation contract" (894–896). The artifact
  documents the module's shape (constrType tag 0, single field `owner` of type
  `PlutusV3.PubKeyHash`, header 47–50) and LIMITATIONS discloses that resolution "is
  assumed, not verifiable here" — so this is not an A7 pseudo-import (no false existence
  claim). The controller must provision the module (or its equivalent) before any route
  can elaborate past parsing. Same adjudication as sibling CU-029-karda's O-1
  (`SimpleTransferDatumV1`) and CU-019's `FactoryDatumV1`.
- **O-2 — Reviewer header line carries a parenthetical.** Artifact:12 reads
  `reviewer: queued (a senior review is pending; you never self-accept)`;
  WORK-ORDER-TEMPLATE.md:122–123 says "The lane always writes the literal
  `reviewer: queued`". The substantive value is correct (`queued`, no reviewer-id, no
  review claimed), so this is not wrong header data; the controller may normalize the
  line at integration. Identical to CU-029-karda's O-2.
- **O-3 — "the accepted CU-029 karda artifact" was forward-dated when written.**
  LIMITATIONS.md (karda lane uncertainties) cites "the accepted CU-029 karda artifact's
  SimpleTransferDatumV1". This unit's docs were committed in `be17e1b92` at 2026-09-22
  23:17:46 +0900; the CU-029-karda senior review (`reviews/pilot-r1/CU-029-…-karda/
  REVIEW.md`, verdict ACCEPT) has mtime 2026-09-23 03:57:19 +0900 — i.e. it belongs to
  the *current, still-untracked* pilot-r1 round, and no earlier review round covered
  CU-029 (git log shows prior rounds for T-11/CU-041 only). At authoring time no review
  verdict existed, so "accepted" was imprecise then (a defensible reading is "accepted
  into the pilot batch" per W0 selection) and is only now backed by the sibling ACCEPT.
  Not a class-4 trigger per rubric §1.4 (no overstated fidelity claim about this
  artifact, no missing limitation, no fake verification data); recorded so the
  controller can weigh it when auditing lane self-report consistency (plan §9 step 6).

## Checks run (this session, exact commands)

1. `shasum -a 256` — artifact (`9fc579ef…` = ask), corpus source (`689b3c2f…` = ask/
   SOURCE.md/header/manifest), locked fixture (`ad279f33…` = karda.md:5), Phase 8
   authority (`454ed2ab…f9bf4` = karda.md:8).
2. Read in full: artifact (87 lines), corpus source (88 lines), locked fixture (16
   lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/
   karda.md, HARNESS.md §Baseline route evidence, WORK-ORDER-TEMPLATE.md reviewer rule,
   W0-pilot-selection.md CU-032 row, CU-029 karda artifact header + its pilot-r1
   REVIEW.md (precedent audit only — reviewer work product, not translator self-report).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1,
   column 1-line 1, column 1: unexpected character` (Class 6).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (route-prelock attribution).
5. `perl -ne 'print if /[^\x09\x0a\x20-\x7e]/' <artifact>` → empty (pure ASCII);
   `file <artifact>` → ASCII text; `wc -l` → 86 newline-terminated lines (87th line
   without trailing newline).
6. `git cat-file -t 2c2700dcc…` → `commit`; `git log --oneline -1 -- <artifact>` →
   `be17e1b92`; `git log -1 --format='%H %ci %s' be17e1b92`; `git status --porcelain`
   on unit dir → clean.
7. `grep -in "datum" <source>` → exit 1 (no datum in source); `grep -c "Plutus\|validator"`
   → 2 (lines 13, 49).
8. Manifest reads (corpus root, read-only): `contracts.jsonl` row CC-0032;
   `contract-files.jsonl` row for `SimpleWalletTransactions.scala` (sha256 field =
   `689b3c2f…`).
9. Pinned repo-root `LICENSE` head → MIT / Cardano Foundation 2025.
10. Module-provisioning searches: `find … -name "*.q"` (none); `grep -rln "module
    PlutusV3|module VestingDatumV1" src/ test/ examples/ share/` (none);
    `grep -rln "SimpleTransferDatumV1|SimpleWalletDatumV1"` (CU-029/CU-032 only).
11. Phase 8 authority text extraction (python tag-strip) of cited ranges 181–200,
    426–445, 871–985, 1201–1220, 1256–1290 — every quotation attributed to the
    authority by the artifact/LIMITATIONS/style guide checked against the extracted text.
12. `stat -c '%y %n'` on CU-029-karda REVIEW.md (mtime evidence for O-3).

## Not checked / not checkable

- No `dune build`, `make`, or test suite run (ask prohibition); the pre-existing
  installed binary was used as-is.
- Elaboration, type-checking, module resolution, and UPLC generation of the artifact
  are not checkable at the base commit: the route rejects the locked surface at line 1
  column 1 (fixture included), so nothing beyond the mechanical parse gate can be
  exercised. Deferred to the wave integration gate per A6/HARNESS.md.
- Sibling-language artifacts in the same unit directory (`.abas`, `.cabol`, `.clog`,
  `.pascard`) — out of scope for this review (separate reviewers).
- `review-log.jsonl` / coverage / catalogue ledgers: none found under
  `lode/language-family/corpus-translation-2026-09-17/` (depth ≤2) at review time;
  verdict recording (A11/A12) is the controller's step and was not performed or
  pre-judged here.
- Whether the controller will provision `SimpleWalletDatumV1` (O-1) — integration
  dependency, outside this review.
- Translator self-report: not in repo; not requested or reconstructed (bias control).
