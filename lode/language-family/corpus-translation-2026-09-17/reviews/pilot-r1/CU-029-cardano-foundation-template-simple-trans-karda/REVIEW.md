# REVIEW — CU-029-cardano-foundation-template-simple-trans × karda (pilot-r1)

**VERDICT: ACCEPT** — record as **accepted-pending-route** (a6_confirmed: true; the
base-commit karda route rejects the locked surface, reproduced and logged).

- Review round: pilot review round 1 (campaign plan T-14), first review of this artifact.
- Zero blocking findings in all six rubric classes. Three non-blocking observations
  (O-1…O-3) recorded below; none is a class finding, none requires a revise lane.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present: `git cat-file -t` → `commit`; `git log -1` → "review(stage0):
  accept finite R4 exit correction", Fri Sep 18 2026).
- Reviewer ≠ author (plan I-6, L-5). Translator self-report not in repo; not requested,
  not reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md treated as claims
  under audit, credited as proof for nothing.

## Inputs (hashes verified this session with `shasum -a 256`)

| Input | sha256 | Status |
|---|---|---|
| Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.karda` (67 lines, pure ASCII per `perl -ne 'print if /[^\x09\x0a\x20-\x7e]/'` → no output; `file` → "ASCII text") | `fe929f6552c7077d28c47b2c8854ed43f311666de0297ba08c015f06ffc4e9ba` | matches ask |
| Corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/onchain/aiken/validators/simple-transfer.ak` (read in full, 14 lines) | `63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045` | matches ask, header line 6, SOURCE.md, and corpus manifest `contract-files.jsonl` row CF-0003756 |
| Locked fixture `test/family/locked_fc01/family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | matches style-guide claim (karda.md:5) |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | matches style-guide claim `454ed2ab…f9bf4` (karda.md:8) |

Git provenance of the artifact: committed in `be17e1b92` ("corpus-idiomatic: pilot
authoring (T-12/T-13)"); `git status --porcelain` on the unit directory is clean.

## Class 1 — Fidelity: PASS (blocking class, no finding)

Source policy content (simple-transfer.ak, sha verified above):

| Source element | Line | Disposition in artifact | Traceability |
|---|---|---|---|
| `validator simpleTransfer(receiver: VerificationKeyHash)` — receiver baked into script hash, distinct address per receiver | 5–8 | Relocated to required datum field `receiver` (`datum\`receiver`, artifact:51); relocation + loss of per-receiver-address property recorded | LIMITATIONS.md karda items 1, 3; artifact header 24–36 |
| `spend(_datum_opt: Option<Data>, …)` — datum ignored, may be absent | 10 | Locked `spendingValidator` always fixes a required-Just datum (KRD-15 item 3), so a datum-carry is added; Nothing/malformed datum now rejects — a failure mode absent from the source, recorded as such | LIMITATIONS.md karda item 2; artifact header 32–34, 55–60 |
| `_redeemer: Data`, `_utxo: OutputReference` ignored | 10 | Stay at the combinator boundary; policy receives `[tx;datum]` only | LIMITATIONS.md karda item 5; artifact header 39–40 |
| `key_signed(self.extra_signatories, receiver)` — the sole policy conjunct | 11 | Preserved exactly as membership: `require["unauthorized";(datum\`receiver) in tx\`signatories];` (artifact:51) — the fixture:4 / KRD-10 sanctioned signer idiom; helper not vendored, call-site semantics recorded | LIMITATIONS.md karda item 4; artifact header 18–20, 38–39, 49–50 |
| No time-lock | 5–7 | No validity view referenced | artifact header 41–42 |
| Purpose: single `spend` arm → spending | 8–10 | `purpose: spending` (header:8); purpose stated by the `spendingValidator` call site (artifact:61, KRD-03/LD-K3) — never swapped | manifest CC-0029 "Script purpose: Spending" |

No silent simplification: every deviation from the source has a LIMITATIONS.md entry and
a matching artifact-header disclosure. No policy-bearing literal, branch, or operator is
missing, altered, or inverted unrecorded.

**Adjudication of the lane-flagged render choice** (LIMITATIONS.md "Lane uncertainties":
relocate-and-preserve vs fail-closed CU-019-style): the relocation is accepted.
(a) The sole policy conjunct — the receiver's key hash must be among the transaction
signatories — is preserved verbatim in the sanctioned idiom. (b) The artifact is not
more permissive than the source for any given output: the required signer is fixed by
the datum on the spent UTxO at output creation; the *spender* cannot choose it. The
sibling adabasic lane's "policy inversion (spender chooses the required signer)"
characterization (LIMITATIONS.md adabasic section) does not hold against this rendering.
(c) The datum is the only carrier the locked surface offers for a per-instance
PubKeyHash: identity literals have no frozen spelling (KRD-12/KRD-15.1; authority lines
190–192 "The exact AdaBasic and Karda constant-literal spellings remain open decisions
outside the locked FC01", 1280–1281 "Freeze AdaBasic and Karda source-literal
constructors for 28-byte identities" — both verified by `sed -n` on the authority).
(d) The trust-model change is accurately described, not understated (LIMITATIONS item 3:
"one artifact serves all receivers, authorization keyed to the spent datum's receiver
field rather than to the deployed script instance"). (e) Precedent verified:
CU-019 karda artifact uses the same relocation (`imports:\`PlutusV3\`FactoryDatumV1;`,
"the owner (a validator parameter) signed the transaction", CU-019…karda:31–32, 40, 46).

## Class 2 — Surface legality: PASS (blocking class, no finding)

A3 is judged by sanction, not route acceptance. Every form in the artifact maps to the
locked fixture / style guide / Phase 8 authority:

| Artifact line | Form | Sanction |
|---|---|---|
| 1–42 | `/` slash comments at line start; A1 provenance block | KRD-02; fixture:1,9,15 |
| 15 | Layer cited in header ("translated onto the locked Karda surface") | KRD-01 |
| 44 | `imports:\`PlutusV3\`SimpleTransferDatumV1;` | KRD-03(1), KRD-14; fixture:2 verbatim shape |
| 48–53 | Named pure policy lambda `simpleTransferLogic:{[tx;datum] … 1b\n };` | KRD-03(2), KRD-04, KRD-07, KRD-12 (`1b`); fixture:3–7 |
| 51 | `require["unauthorized";(datum\`receiver) in tx\`signatories];` | KRD-06 (single key bracketless, parenthesized left of infix), KRD-07, KRD-10; fixture:4 identical pattern; authority 936–940 ("require accepts one scalar Boolean…"), 969–971 ("Membership traverses the complete decoded signatory list…") |
| 61–64 | `compiledValidator:PlutusV3.spendingValidator[\n  SimpleTransferDatumV1.SimpleTransferDatum;\n  simpleTransferLogic\n ];` | KRD-03(3), KRD-14 qualified type ref; fixture:10–13; authority 893–902 ("The imported combinator states Spending purpose at the call site…") |
| 67 | `PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` | KRD-03(4), KRD-05; fixture:16 verbatim |

Negative checks: no percent comments, no `plutus: v3`/`ctx:` preamble, no `on Tag:`
dispatch, no inline datum redeclaration (KRD-14 DON'T), no dot-path field access on
local values (KRD-06 DON'T — `SimpleTransferDatumV1.SimpleTransferDatum` is a qualified
module type reference per fixture:11), no dossier/retired/glyph/Unicode syntax (KRD-13;
file is pure ASCII), no cross-language leakage (Aiken names appear only in comment
prose), no host-language code, no embedded UPLC, no expected-answer tables (A7).
No invented syntax: every code line is a fixture-shape substitution.

## Class 3 — Idiomaticity: PASS (quality class, no finding)

The artifact reads like the locked FC01 exemplar: same four-part skeleton, same
signer-gate spelling and message register ("unauthorized"), lowerCamelCase names
(`simpleTransferLogic`, `compiledValidator` — KRD-11), guard-clause `require` ending in
`1b` (KRD-07), explicit entry registration with the fixture's own explanatory comment
(artifact:66 ≈ fixture:15). The function name echoes the source validator name
`simpleTransfer`. The extended header commentary (14–42) documents a recorded
deviation — proportionate, not noise. No non-idiomatic-but-legal constructs to cite.

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable claim audited; none overstated, none fake:

1. SOURCE.md sha256/repo/commit/path/license — all verified (Inputs table; repo-root
   `LICENSE` = "MIT License / Copyright (c) 2025 Cardano Foundation", read directly).
2. LIMITATIONS karda "no validator-parameter form… (CU-019 precedent)" — KRD-15's
   sanctioned list contains no parameter form; CU-019 artifact verified as precedent.
3. LIMITATIONS karda "locked spendingValidator always fixes a required-Just datum
   (KRD-15 item 3)" — style guide karda.md:213–215 says exactly this.
4. LIMITATIONS karda "helper is not vendored (sidan-lab/vodka 0.1.23 per aiken.toml)" —
   `aiken.toml` in the pinned tree declares `sidan-lab/vodka` `0.1.23` (read directly);
   `find` over the pinned tree for `*vodka*`/`*extra_signator*` returns nothing.
5. LIMITATIONS lane-uncertainty "aiken.toml declares license Apache-2.0 while the
   repo-root LICENSE is MIT… the corpus row's MIT matches the repo root" — verified:
   toml `license = "Apache-2.0"`, root LICENSE MIT; manifest CC-0029 row carries no
   conflicting license. Honest disclosure of a real ambiguity.
6. LIMITATIONS karda item 6 + VERIFICATION.md — the recorded exit/diagnostic match my
   independent reproduction exactly (Class 6 below).
7. Authority-line citations (190–192, 1280–1281, plus the style guide's own 893–902,
   936–940, 947–953, 959–964, 969–971) — spot-checked by `sed -n` on the HTML; each
   says what the artifact/LIMITATIONS attribute to it.
8. Artifact header claims vs source: "Minimal signature-gated transfer", validator
   `simpleTransfer`/`spend`, datum/redeemer ignored, no time-lock, redeemer ignored —
   all true against the 14-line source read in full.
9. LIMITATIONS does not hide the deviations: the added datum-carry failure mode and the
   lost per-receiver-address property are both stated affirmatively.

## Class 5 — License/provenance: PASS (blocking class, no finding; observation O-2)

Header block (artifact:1–12) carries all A1/KRD-02 fields: unit-id, corpus-row CC-0029,
source-repo, source-commit, source-path, source-sha256 (all matching the manifest row
CF-0003756 and my own hash computation), license MIT (matches corpus row and repo-root
LICENSE; MIT — no GPL/AGPL issue, A8), purpose spending, base-commit (exists in git),
date 2026-09-22, lane `pilot-cc-0029-karda`, reviewer. First review round → `queued`
is the correct reviewer value; no reviewer-id is appended (correct — a reviewer-id
belongs only on artifacts already through an earlier round). See O-2 for the
parenthetical.

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md karda section records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`.

My independent reproduction (this session, from repo root):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to the logged diagnostic. Attribution to the pre-lock route confirmed by
running the locked fixture through the same binary:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

The fixture (sha `ad279f33…`, verified) is rejected identically at line 1 column 1 —
the `/` slash-comment opener of the locked surface — matching HARNESS.md §Surface-
baseline caveat ("all five routes reject the locked FC01 fixtures"; karda "emits a
`line 1, column 1-line 1, column 1` range without a file path") and karda.md
§Verification note. The rejection is route-prelock evidence, not an artifact defect.
No build was run (ask prohibition); the installed binary existed and was used as-is —
no missing/stale-executable condition arose.

## A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture /
Phase 8 authority / style guide (Class 2 table, with rule ids and fixture lines).
(b) The parse failure is reproduced by me (exit 1, diagnostic above) and logged in
VERIFICATION.md with matching exit, state, and diagnostic. Per REVIEW-RUBRIC.md §5, the
artifact qualifies for `accepted-pending-route`; it must not be weakened to please the
pre-lock route.

## Non-blocking observations (not findings; no revise required)

- **O-1 — Datum-module provisioning is a controller integration dependency.**
  `SimpleTransferDatumV1` exists nowhere in the repo except this artifact and the
  LIMITATIONS files (`git grep -ln "SimpleTransferDatumV1"` → 3 files). However, the
  fixture's own `VestingDatumV1` is likewise unprovisioned as a file (`git grep
  "VestingDatumV1" -- src/ test/` → only fixture references; `git grep -ln "constrType"
  -- src/` → empty), and the authority states the datum-module definitions are "part of
  its public implementation contract" (authority:894–896). The artifact documents the
  module's shape (constrType tag 0, single field `receiver` of type
  `PlutusV3.PubKeyHash`, header:29–33) and LIMITATIONS explicitly assigns provisioning
  to the controller. This is not an A7 pseudo-import (no false existence claim); the
  controller must provision the module (or its equivalent) before the route can
  elaborate past parsing. Same situation as sibling CU-019's `FactoryDatumV1`.
- **O-2 — Reviewer header line carries a parenthetical.** Artifact:12 reads
  `reviewer: queued (a senior review is pending; self-accept barred)`;
  WORK-ORDER-TEMPLATE.md:122–123 says "The lane always writes the literal
  `reviewer: queued`". The substantive value is correct (`queued`, no reviewer-id, no
  review claimed; sibling CU-032 karda shares the pattern), so this is not wrong header
  data — but the controller may normalize the line at integration for template-literal
  uniformity.
- **O-3 — Residual semantic risk, honestly disclosed.** The body of
  `cocktail/vodka_extra_signatories.key_signed` could not be read (not vendored; absence
  verified), so the membership semantics rest on the call site, the helper/module name,
  the source's own comment, and the standard `extra_signatories`→TxInfo-`signatories`
  correspondence. LIMITATIONS karda item 4 and the lane-uncertainty note disclose this.
  Nothing further is verifiable from the pinned corpus.

## Checks run (this session)

1. `shasum -a 256` on artifact + corpus source → both match expected values.
2. Read corpus source in full (14 lines); read artifact in full (67 lines).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic recorded.
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic.
5. `shasum -a 256` on locked fixture and Phase 8 authority → match style-guide claims.
6. `sed -n '190,192p;893,902p;936,940p;947,953p;959,964p;969,971p;1280,1281p'` on PHASE8-DESIGN-ACTIONS.html → citations verified.
7. Read pinned-tree `aiken.toml` (vodka 0.1.23 pin; license Apache-2.0) and repo-root `LICENSE` (MIT © 2025 Cardano Foundation).
8. `find` pinned tree for `*vodka*`/`*extra_signator*` → no match (helper not vendored).
9. `git cat-file -t` / `git log -1` on base commit 2c2700dcc… → exists.
10. `git log --oneline -- <unit dir>` → be17e1b92; `git status --porcelain` → clean.
11. `git grep` for `VestingDatumV1`/`SimpleTransferDatumV1`/`FactoryDatumV1`/`constrType` provisioning (O-1 evidence).
12. Grep CU-019 karda artifact → relocation precedent confirmed.
13. Perl non-ASCII scan + `file` + `wc -l` on artifact → pure ASCII, 67 lines.
14. Read corpus manifest rows CC-0029 (`contracts.jsonl`, `contract-source-map.jsonl`, `contract-files.jsonl` CF-0003756) → row id, category, purpose, repo/commit/path/sha all corroborate SOURCE.md and the header.
15. Read HARNESS.md route table + surface-baseline caveat; karda.md §Verification note; RUBRIC §5; WORK-ORDER-TEMPLATE reviewer-field spec; CU-041 r2 review (grep only, for A6 convention: "a6_confirmed: true" precedent on a locked-form rejection).

## Not checked / out of scope

- Translator self-report: not in repo; not requested or reconstructed (bias control).
- Sibling artifacts (.abas/.cabol/.clog/.pascard) of this unit: reviewed only incidentally
  (reviewer-line convention grep); they have their own review dossiers.
- VERIFICATION.md sections for the other four languages: not re-run (karda scope only).
- No `dune build`/`make` (ask prohibition); no compile/elaborate stage beyond `check` —
  the base-commit route has no deeper stage for locked-surface files.
- The vodka helper body: unreadable (not vendored) — recorded as O-3, not verifiable.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md): not read, not written (hard law); the review-log.jsonl
  was not found under the campaign directory at review time.
- Semantic equivalence on-chain (no execution measurement exists at baseline pin).

## Disposition

ACCEPT. Controller may record the artifact accepted-pending-route (A6 confirmed), set
the coverage row (A11), and log this verdict (A12). O-1 (datum-module provisioning) is
an integration-gate item owned by the controller; O-2 is optional normalization.
