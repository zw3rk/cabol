# REVIEW — CU-039-cardano-foundation-template-vault-aiken × karda (w1-r1)

**VERDICT: ACCEPT** — record as **accepted-pending-route** (a6_confirmed: true; the
base-commit karda route rejects the locked surface, failure reproduced and logged in
VERIFICATION.md; every locked-surface form used is authority-sanctioned).

- Review round: W1 review round 1 (campaign plan T-14/T-21), first review of this
  artifact. Zero blocking findings in all six rubric classes. Five non-blocking
  observations (O-1…O-5) recorded below; none is a class finding, none requires a
  revise lane. Two of them (O-1, O-4) are referred to the wave integration gate.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22 (identity pinned by the review ask). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present this session:
  `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`
  (`git log -1` → Fri Sep 18 20:58:26 2026 +0900).
- Reviewer ≠ author (plan I-6, L-5). The translator's self-report is not in the repo;
  it was not requested or reconstructed (bias control, plan §9). SOURCE.md and
  LIMITATIONS.md were assembled by the controller from that self-report and were
  treated as claims under audit — every testable claim was re-tested here and none
  was credited as proof.

## Inputs (hashes verified this session with `shasum -a 256`)

| Input | sha256 | Status |
|---|---|---|
| Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.karda` (103 lines, pure ASCII — `LC_ALL=C grep -n '[^ -~]'` → no output; no tabs/CRLF) | `834b6c15ea489260409dde8fb3ae42eed118ae2e03c1a84a12c2b592cf2c7c7b` | matches ask and coverage.jsonl row |
| Corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/onchain/aiken/validators/vault.ak` (read in full, 104 lines) | `7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba` | matches ask, artifact header line 6, SOURCE.md line 9, and catalogue-map.jsonl row CC-0039 |
| Locked fixture `test/family/locked_fc01/family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | matches style-guide claim (karda.md:5) |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | matches style-guide claim `454ed2ab…f9bf4` (karda.md:8) |
| Style guide `lode/language-family/corpus-translation-2026-09-17/sections/karda.md` (v1.1, KRD-01…KRD-19) | `5a09e1eddb4cc1ffdc6863415e18c284cdc33bf7585c6182f27fc693f2960772` | read in full |
| Rubric `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` | `cf881b7ab16eff899fd076fdf27b63237df6f38fbc9badb59a8158daa096cc45` | read in full |
| Vodka pin evidence: `vault/onchain/aiken/aiken.toml` (`d0ed4d57…`), `vault/onchain/aiken/aiken.lock` (`a6c1f792…`) | see SHA256SUMS | `sidan-lab/vodka 0.1.23` verified at aiken.toml:19-21, aiken.lock:10-11,21-22 |
| Companions under audit: `SOURCE.md` (`824a3cd9…`), `LIMITATIONS.md` (`59dc8791…`), `VERIFICATION.md` (`48d90730…`) | see SHA256SUMS | audited, credited as proof for nothing |

Git provenance of the artifact: committed in `6697c680e` ("corpus-idiomatic: W1
authoring (T-19/T-12) — 120 artifacts across 24 units", Wed Sep 23 13:03:14 2026
+0900); `git status --porcelain` on the unit directory is clean.

Precedent dossiers consulted (read-only): pilot-r1 CU-029-karda (ACCEPT,
a6_confirmed true — parameter-relocation precedent), pilot-r1/pilot-r2 CU-041-karda
(REVISE→ACCEPT — the strict `>` re-spell this artifact cites), pilot-t17 REVIEW.md
(§8 S-9 lane-id ruling, §9 non-re-litigation), `corpus-idiomatic/cardano-2026-08-29/`
ledgers coverage.jsonl / review-log.jsonl / catalogue-map.jsonl / STATUS.md (read
only; nothing written to any ledger).

## Class 1 — Fidelity: PASS (blocking class, no finding)

Source policy content (vault.ak, sha verified above), element by element:

| Source element | vault.ak line | Disposition in artifact | Record |
|---|---|---|---|
| `validator vault(owner: VerificationKeyHash, waitTime: Int)` — per-instance address, cool-down baked in | 30, 17-18 | Relocated to datum fields `owner` (PubKeyHash), `waitTime` (POSIXTime), per KRD-19(3) default; instance/trust-model change and loss of per-instance address + baked-in cool-down disclosed | header 53-60; LIMITATIONS karda item 5 |
| `datum: Option<WithdrawDatum>` — idle vault is datum-less | 26-28, 32 | Locked combinator always requires a Just datum of the stated type (KRD-15(3); authority `unwrapJust` "Expected Just", PHASE8:910-914); datum-less idle spends reject — a fail-closed tightening, recorded | header 61-66; LIMITATIONS karda item 4 |
| Redeemer `Action {WITHDRAW, FINALIZE, CANCEL}` three-way dispatch | 20-24, 39 | No redeemer reaches the policy (authority `spendingValidatorApply`: `userFunc[ctx`tx;typedDatum]`, PHASE8:917-924; KRD-15(4)); dispatch inexpressible, recorded | header 29-33; LIMITATIONS karda item 1 |
| WITHDRAW: lovelace conservation — sum of outputs back to the script address equals spent lovelace | 46-51, 66 | Ledger-traversal view outside the locked contract (KRD-15(5)); dropped fail-closed with its arm — rung (b) of KRD-17 is the correct rung: accepting on the signature subset alone would authorize unverified fund movement | header 41-46; LIMITATIONS karda items 1-2 |
| WITHDRAW: per-continuing-output InlineDatum inspection — every datum-bearing output back to the address stamps a lock_time already strictly past (`valid_after(validity_range, lock_time)`) | 52-64 | Inexpressible (KRD-15(5),(6): output scan + inline-datum decode); anti-clock-rollback discipline dropped with the arm, recorded | header 42-45; LIMITATIONS karda item 3 |
| WITHDRAW: `key_signed(extra_signatories, owner)` | 67 | Expressible (membership), but the arm's inexpressible legs dominate → arm dropped fail-closed; the leg itself is exercised in FINALIZE | header 34-36; LIMITATIONS karda items 1-2 |
| FINALIZE: `expect Some(withdraw_datum) = datum` | 75 | Combinator's required-Just unwrap (KRD-15(3); PHASE8:910-914, 920) | header 92-94 |
| FINALIZE: `key_signed(extra_signatories, owner)` | 77 | `require["unauthorized";(datum`owner) in tx`signatories];` (artifact:85) — membership over the complete decoded signatory list, the fixture:4 pattern (KRD-10; PHASE8:970-972) | header 34-36 |
| FINALIZE: `valid_after(self.validity_range, waitTime + withdraw_datum.lock_time)` | 78 | `require["too early";tx[`validity;`from]>(datum`waitTime)+datum`lockTime];` (artifact:88). Strict `>` per KRD-16's pinned ruling for vodka/cocktail `valid_after` 0.1.23 ("every finite arm reduces to F > t"); the pin is corroborated in-repo: aiken.lock:10-11 pins sidan-lab/vodka 0.1.23, and the corpus's own off-chain drivers state the strict rule — pycardano `vault/offchain/pycardano/vault.py` FINALIZE docstring "validity_start must be strictly greater than that boundary" (~428-431) and WITHDRAW comment "lock_time must be < validity_start" (~392); meshjs `vault/offchain/meshjs/vault.ts` ~197 "invalidBefore must be strictly past it". The cool-down sum keeps both operands (no silent drop of waitTime) | header 36-41; LIMITATIONS karda item 8 |
| FINALIZE: no output checks ("once the timer elapses the owner has unconditional access") | 71-73 | Artifact adds no output-side conditions — the two requires are exactly the source's two conjuncts, in source conjunct order (key_signed first, valid_after second; source `and {key_signed, valid_after}` at 76-79 vs artifact:85,88) | header 22-24, 34 |
| CANCEL: conservation + `key_signed`, revert-to-datum-less | 85-97 | Conservation inexpressible (KRD-15(5)) → arm dropped fail-closed (KRD-17(b)); revert-to-datum-less transition lost with the arm and with the unrepresentable datum-less state (KRD-15(3)) | header 24-26, 41-46, 65-66; LIMITATIONS karda items 1-2, 4 |
| `else(_) { fail }` (non-spend purposes) | 101-103 | Combinator's purpose pinning (`require["Not a spending script";1=constrTag scriptInfo]`, PHASE8:920; spending purpose stated at the `spendingValidator` call site, LD-K3) | header 26-27, 92-96 |
| `find_input(inputs, utxo)` spent-output recovery | 46, 86 | Owned by the combinator boundary (`cast[SpendingScript;…]` checks "tag 1, exact arity 2, and the ignored output reference", PHASE8:935-937); not needed by the FINALIZE-only policy | header 92-95 |

Purpose never swapped (A9): source is a spend-only validator; artifact registers a
`spendingValidator` and the header states `purpose: spending` (artifact:8), matching
catalogue-map.jsonl CC-0039 ("on_chain": true, spending/custody).

No policy-bearing literal lost: the source contains no numeric literals beyond the
implicit datum constructor tag; the artifact embeds no hardcoded key or deadline
(the cool-down is computed from datum fields, artifact:88 — the KRD-09
deadline-from-datum idiom).

Net acceptance relation (KRD-17's mandatory sentence) is stated and is accurate as
conditioned: every artifact acceptance (Just 3-field datum, owner-signed, effective
validity start strictly past `waitTime+lockTime`) is a source FINALIZE acceptance
under matching datum contents — the FINALIZE arm itself states no output checks
(vault.ak:71-73), so nothing beyond signature+timing is lost on the accepting path;
conversely source WITHDRAW schedulings (including datum-less idle-state spends),
CANCEL aborts, and pre-cool-down spends all reject under the artifact (header 46-51;
LIMITATIONS karda item 6). The one semantic subtlety — the locked policy is
redeemer-blind, so an artifact-accepting tx corresponds to the source acceptance
under the FINALIZE redeemer, which the submitter chooses — is covered by the
recorded "under matching datum contents" conditioning and matches the framing the
pilot reviews accepted (CU-041 r2 ACCEPT; CU-029 ACCEPT). KRD-17 rung selection is
correct: rung (a) exact translation for the fully expressible FINALIZE arm, rung (b)
fail-closed for WITHDRAW/CANCEL whose gating legs are inexpressible.

## Class 2 — Surface legality: PASS (blocking class, no finding)

Form-by-form inventory against fixture / Phase 8 authority / karda.md:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| 1-12 | A1 provenance block, one `/` per line, all ten fields | KRD-02; fixture:1 comment style |
| 14-74, 78-82, 84, 86-87, 92-96, 102 | Slash comments (incl. in-lambda and the lone `/` separator at 68) | authority 983-985 ("A slash starts a comment at the beginning of a line or after whitespace"); KRD-02 |
| 76 | `imports:`PlutusV3`WithdrawDatumV1;` | fixture:2 pattern; KRD-03(1), KRD-14 (datum types come from imported modules, never inline declarations) |
| 83, 90 | `vaultLogic:{[tx;datum] … 1b };` | fixture:3-7; KRD-03(2), KRD-07 |
| 85 | `require["unauthorized";(datum`owner) in tx`signatories];` | fixture:4 verbatim pattern; KRD-06 (parenthesized bracketless lookup left of infix `in`), KRD-07, KRD-10 |
| 88 | `require["too early";tx[`validity;`from]>(datum`waitTime)+datum`lockTime];` | `tx[`validity;`from]` is the documented checked effective-finite-lower-bound view (fixture:5; KRD-06/KRD-09; PHASE8:978-981); strict `>` per KRD-16 pin; scalar infix `+` see confirmation below |
| 89 | `1b` Boolean atom result | fixture:6; KRD-07/KRD-12; PHASE8:938-940 (`1b` becomes the V3 Unit success) |
| 97-100 | `compiledValidator:PlutusV3.spendingValidator[WithdrawDatumV1.WithdrawDatum; vaultLogic ];` | fixture:10-13; KRD-03(3); qualified datum reference per fixture:11/KRD-14 |
| 103 | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture:16; KRD-03(4), KRD-05 |

**Scalar q addition — confirmation the lane requested (LIMITATIONS karda item 8 /
uncertainty 1).** `(datum`waitTime)+datum`lockTime` (artifact:88) is sanctioned:
(a) PHASE8-DESIGN-ACTIONS.html:963 — "All policy expressions remain q-shaped";
scalar `+` over two arbitrary-precision integers is core q, and POSIXTime *is* an
arbitrary-precision integer (PHASE8:957-958); (b) PHASE8:966-967 (= KRD-06's
disambiguation rule) — "Brackets can be omitted for one key; parentheses
disambiguate a bracketless lookup on the left of an infix operator": the authority
not only contemplates infix operators over bracketless lookups but fixes their exact
parenthesization law, which artifact:88 follows character-for-character (left
operand parenthesized, right operand bracketless); (c) KRD-09's unit law is
respected — POSIXTime + POSIXTime yields POSIXTime, compared against the POSIXTime
checked view; no cross-unit comparison; (d) no sanctioned alternative exists: the
locked surface has no vector construction from scalars (CU-041 r1 review §), so the
`+/` reduction cannot spell this sum, and refusing infix `+` would force the FINALIZE
arm below KRD-17 rung (a). Not a KRD-13 invention (no glyph/Unicode/dossier algebra;
pure ASCII verified). The LIMITATIONS claim "not directly attested in a locked
artifact" is itself accurate — my grep over all corpus `.karda` artifacts
(`grep -rn ")+datum\`" examples/corpus-idiomatic --include="*.karda"`) returns only
CU-039 — and the lane flagged it honestly instead of overclaiming attestation.
Confirmed sanctioned; see O-4 (recommend the controller pin this confirmation for
W2 reuse).

Not present (negative checks): percent comments, `plutus: v3` / `ctx: ScriptContext`
preambles, `on Tag:` dispatch, pre-lock boundary narrowing (`s: Spending $
ctx`script`), inline datum declarations, hand-decoding (`cast`/`constrTag`/
`unwrapJust` in artifact code), dot paths on local values (the only dots are the
module-qualified `WithdrawDatumV1.WithdrawDatum` / `PlutusV3.*`, the fixture's own
usage), nested `tx`validity`from` misreadings, identity literals, vector-to-`require`
passes, embedded UPLC, cross-language tokens (A7 clean). KRD-01 single layer: locked
surface only, layer cited in the header ("the locked spendingValidator" 29-30, "the
locked combinator" 62, "the locked module form" 69).

`WithdrawDatumV1` is a named-but-unbuilt module — the campaign-wide disposition is
already recorded by the controller (STATUS.md item 5: "`<X>DatumV1` imports are
named-but-unbuilt products… provisioning is library-layer work outside the
campaign"), the artifact discloses the resolution mechanism (header 69-70) and
LIMITATIONS states plainly "WithdrawDatumV1 is not a shipped module… the artifact
alone does not prove module availability". Same footing as the accepted CU-029
(`FactoryDatumV1`, pilot-r1 ACCEPT O-1) and CU-041 (module collision recorded as a
pending-route gap). Not an A7 pseudo-import violation.

## Class 3 — Idiomaticity: PASS (quality class, no finding)

Reads as the locked fixture with the CU-041/CU-029-accepted sibling vocabulary:
same four-part skeleton in the same order (import → named policy lambda →
combinator → explicit export); `require` messages reuse the fixture's own words
("unauthorized" fixture:4, "too early" fixture:5) with distinct messages per leg
(KRD-07); deadline read from the datum, never hardcoded (KRD-09 — "the cool-down is
computed from the datum, never written into the source, so one artifact serves every
agreement", artifact:80-82, echoing the FC06 refund idiom the rule cites);
lowerCamelCase bindings `vaultLogic`/`compiledValidator` (KRD-11, fixture:3,10);
datum field names normalized `lock_time`→`lockTime` (KRD-11; recorded header 66-67,
LIMITATIONS karda item 7); short prose comments anchored to source line numbers,
matching the accepted sibling style. No non-idiomatic-but-legal constructs to cite.

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was
re-tested; all held:

- Source identity: repo/commit/path/sha256 in header 3-6 and SOURCE.md 6-9 match my
  independent `shasum -a 256` of the corpus file and catalogue-map.jsonl CC-0039. ✓
- Vodka pin "0.1.23": verified in the pinned tree (aiken.toml:19-21,
  aiken.lock:10-11,21-22). The helper sources are indeed NOT vendored in the corpus
  snapshot (`find … -iname "*cocktail*" -o -name "vodka_validity_range*"` → empty),
  exactly as LIMITATIONS implies by resting the STRICT reading on the pin + drivers;
  the in-repo off-chain drivers corroborate strictness (pycardano vault.py ~392,
  ~428-431; meshjs vault.ts ~197 — quoted in Class 1). No overclaim. ✓
- Header source-line citations spot-checked against vault.ak: 30-104 validator ✓,
  45-69 WITHDRAW ✓, 74-80 FINALIZE ✓, 85-97 CANCEL ✓, 101-103 else-fail ✓. ✓
- "PHASE8-DESIGN-ACTIONS.html:963" (LIMITATIONS karda item 8): line 963 does read
  "fixed grammar and types. All policy expressions remain q-shaped." ✓
- KRD rule citations (KRD-15(3),(4),(5),(6), KRD-16, KRD-17, KRD-19(3), KRD-11) all
  resolve to the rules as written in karda.md v1.1. ✓
- Net acceptance relation stated, conditioned, and accurate (Class 1). The lane did
  not claim WITHDRAW/CANCEL preservation, did not claim the module exists, did not
  claim the addition is fixture-attested, and disclosed the trust-model change, the
  datum-less-state loss, and the field renames. LIMITATIONS exists with a karda
  section (A10). ✓
- LIMITATIONS "Syntax route not run (ask forbids parsers)" refers to the authoring
  lane; the controller-run mechanical gate is recorded in VERIFICATION.md and
  coverage.jsonl and reproduces exactly (Class 6). No fake verification data. ✓
- Cross-language coherence note in LIMITATIONS (adabasic sibling fail-closed all
  three arms; this lane takes the higher rung because karda expresses the FINALIZE
  legs exactly; "controller reconciles per unit") is accurate against the sibling
  sections in the same file — the divergence is disclosed, not hidden. ✓

## Class 5 — License/provenance: PASS (blocking class, no finding; O-1…O-3 noted)

Header block (artifact:1-12) carries all ten A1 fields: unit-id ✓, corpus-row
CC-0039 ✓ (catalogue-map.jsonl), source-repo cardano-foundation/cardano-templates ✓,
source-commit cbc86fc5d5a25daece94666a9e6f1c48368c1c72 ✓ (matches the vendored pin
directory and catalogue row), source-path vault/onchain/aiken/validators/vault.ak ✓,
source-sha256 ✓ (independently computed), license MIT ✓ (repo LICENSE file reads
"MIT License / Copyright (c) 2025 Cardano Foundation"; the workspace aiken.toml's
Apache-2.0 self-declaration is the recorded duality STATUS.md item 3 — row-of-record
MIT kept, header consistent with the row of record), purpose spending ✓, base-commit
2c2700d… ✓ (git object verified), date ✓ (2026-09-22, the W1 authoring-session
convention shared by all W1 karda siblings; see O-3), lane ✓ (see O-1), reviewer
"queued (a senior review is pending; you never self-accept)" ✓ — this is a round-1
artifact, the field carries no reviewer id and no self-acceptance, so `queued` is
correct per KRD-19(1) and the ask (see O-2 on the parenthetical). A8 license
hygiene: MIT, no GPL/AGPL, no user-decision dependency. ✓

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md karda section records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`.

Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

— byte-identical to the recorded diagnostic, identical exit code. The coverage.jsonl
row for this artifact records the same (parse_exit 1, parse-rejected-route-prelock,
gate_verdict OK, baseline_pin 2c2700d…). The route-register explanation is confirmed
live: the locked fixture itself fails the same route with the same diagnostic
(`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ exit 1, same message), exactly as karda.md's verification note records. The
rejection is therefore baseline-route evidence, not an artifact defect (rubric §5).
No build was run or needed; the existing binary reported no staleness.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
sanctioned by the locked fixture / Phase 8 authority / karda.md v1.1 — Class 2
inventory, including the one beyond-fixture form (scalar infix `+`), confirmed
against PHASE8:963 + :966-967/KRD-06 + KRD-09 unit law; (b) the parse failure at the
base-commit route is reproduced by me and logged in VERIFICATION.md with matching
exit code and diagnostic. Record as **accepted-pending-route**; never weaken the
artifact to satisfy the pre-lock route (rubric §5).

## Findings

No blocking findings in any of the six classes. Non-blocking observations:

- **O-1 (integration gate, wave-wide — lane-id scheme).** Header carries
  `lane: w1-cc-0039-karda` (artifact:11) while coverage.jsonl carries
  `"lane": "w1-cu-039-karda"` for this cell; KRD-19(2) prescribes unit-based ids
  matching coverage.jsonl. All 24 W1 karda headers use the CC-row form
  (`grep -rh "^/ lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda` →
  24 × `w1-cc-NNNN-karda`), the sibling lanes report the authoring ask pinned that
  token (LIMITATIONS cabol uncertainty 5, pascard uncertainty 1), and the mismatch
  class is already queued for one-shot reconciliation at the wave integration gate
  (STATUS.md item 2; pilot-t17 S-9: "verified as real, keep it at the integration
  gate"). Per pilot-t17 §9 non-re-litigation and the controller-owned nature of the
  token, this is not a per-artifact class-5 REVISE; referred to the integration gate.
- **O-2 (wave-wide token consistency — reviewer field).** The parenthetical in
  `reviewer: queued (a senior review is pending; you never self-accept)` is
  compliant for a round-1 artifact (value is `queued`, no reviewer id, no
  self-accept; KRD-19(1)) but differs from the pilot's bare `queued`; 19/34 corpus
  `.karda` headers carry this W1 parenthetical, 1 a variant ("self-accept barred").
  Controller may normalize at the gate.
- **O-3 (date fields).** Header `date: 2026-09-22` vs SOURCE.md "Translation date:
  2026-09-23" (and coverage date 2026-09-23): a wave-wide pattern (CU-021, CU-037
  identical) consistent with lanes authoring 09-22 and the controller assembling
  docs/committing 09-23 (commit 6697c680e is dated Sep 23 13:03 +0900). Benign;
  noted for gate consistency.
- **O-4 (pin the addition confirmation).** The scalar-q-addition sanction confirmed
  here (Class 2) is the first reviewer confirmation of that form in the campaign
  (cabol and cardalog CU-039 siblings flagged analogous unattested-`+` questions).
  Recommend the controller record the confirmation (this dossier) so W2 lanes and
  sibling reviewers cite one ruling, mirroring the KRD-16 per-helper pinning
  discipline.
- **O-5 (unit-level posture reconciliation — controller).** The five languages of
  CU-039 took different KRD-17 postures (adabasic: all arms fail-closed; cabol:
  WITHDRAW/CANCEL fail-open under signature with legs unenforceable; cardalog:
  clauseless reject-all pending deployment; pascard: placeholder fail-closed with a
  weaker FINALIZE; karda: FINALIZE exact + two arms fail-closed). Each is recorded
  in its own LIMITATIONS section and the karda section discloses the divergence
  ("controller reconciles per unit"). The karda choice is the highest rung this
  surface supports; no karda-side defect. Flagged so the controller performs the
  per-unit reconciliation the lanes requested (KRD-18 consistency principle).

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact → `834b6c15…c7b` (matches ask).
2. `shasum -a 256` on corpus `vault.ak` → `7b3968ac…2ba` (matches ask/header/SOURCE.md/catalogue).
3. Read in full: corpus source (104 lines), artifact (103 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, karda.md v1.1 (337 lines), REVIEW-RUBRIC.md (80 lines), locked fixture (16 lines).
4. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (exact VERIFICATION.md match).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, same diagnostic (route-register confirmation; karda.md verification note reproduced).
6. `shasum -a 256` fixture → `ad279f33…6153`; PHASE8 HTML → `454ed2ab…bf4` (matches karda.md:5,8 claims).
7. Authority text extraction (tag-stripped) around lines 850-1000 + exact `sed -n '955,985p'` / `'960,970p'` of PHASE8-DESIGN-ACTIONS.html → verified :963 "All policy expressions remain q-shaped", :966-967 infix-parenthesization law, :957-958 POSIXTime arbitrary-precision integer, :938-940 require/1b/0b, :910-924 unwrapJust/spendingValidatorApply (no redeemer to policy), :970-972 membership traverses complete signatory list, :978-981 validity view semantics.
8. Vodka pin: `grep -n "vodka|cocktail"` on pinned `vault/onchain/aiken/aiken.toml` (lines 19-21) and `aiken.lock` (lines 10-11, 21-22) → sidan-lab/vodka 0.1.23; `find` for cocktail/vodka_validity_range sources in the corpus snapshot → empty (not vendored).
9. Off-chain driver corroboration of strict valid_after: read `vault/offchain/pycardano/vault.py` (~385-400, ~425-470) and `vault/offchain/meshjs/vault.ts` (~190-200).
10. Precedent reads: pilot-r1 CU-029-karda REVIEW.md (ACCEPT, relocation + FactoryDatumV1 disposition), pilot-r1 CU-041-karda REVIEW.md (F1 strict-spell ruling; module-collision gap treatment), review-log.jsonl CU-041 karda rows (REVISE r1 → ACCEPT r2, a6_confirmed true), pilot-t17 REVIEW.md (§8 S-9, §9), STATUS.md items 2-5, catalogue-map.jsonl CC-0039 row, coverage.jsonl CU-039 rows (read-only).
11. Sibling artifact reads: CU-041 karda and CU-021 karda (strict `>` spelling, header conventions, datum-module naming, in-lambda comments).
12. Negative scans on the artifact: `grep -nv "^\s*/"` → only the 10 sanctioned code lines + blanks; percent/tab/CRLF scan → none; `LC_ALL=C grep '[^ -~]'` → none (pure ASCII); `grep -rn ")+datum\`" examples/corpus-idiomatic --include="*.karda"` → only CU-039 (addition-unattested claim verified true).
13. `git cat-file -t 2c2700d…` → commit; `git status --porcelain` unit dir → clean; `git log --oneline -1 -- <artifact>` → 6697c680e (W1 authoring commit).
14. Header-token census: `grep -rh "^/ reviewer:" …/*.karda` (14 bare `queued`, 19 W1 parenthetical, 1 variant) and `^/ lane:` (24 × `w1-cc-NNNN-karda`).

## Not checked / not run

- No `dune build`, no `make`, no other build or test target (ask prohibits; none was
  needed — the existing karda binary ran and reported no staleness).
- No corpus code executed (law); corpus tree read-only, nothing written outside this
  dossier directory.
- The vodka 0.1.23 helper sources were not fetched from the network; the STRICT
  reading rests on KRD-16's pinned per-helper ruling (which forbids re-judging per
  cell), the in-repo off-chain drivers quoted above, and the recorded CU-041 r1
  WebFetch evidence — the helper is not vendored in the corpus snapshot.
- `WithdrawDatumV1` module availability cannot be checked (named-but-unbuilt,
  STATUS.md item 5); the artifact is accepted-pending-route on that footing.
- Sibling-language artifacts (.abas/.cabol/.clog/.pascard) were not reviewed (out of
  scope); their LIMITATIONS/VERIFICATION sections were read only for unit-level
  coherence (O-5) — no verdict on them is implied.
- coverage/review-log/STATUS/catalogue ledgers were read only; nothing written to any
  ledger, and no file outside this dossier directory was created or modified.

## Disposition

ACCEPT → controller records **accepted-pending-route** (a6_confirmed: true) in
review-log.jsonl (A12), sets the coverage row (A11), and carries O-1/O-3 (lane-id
and date-token reconciliation) and O-4 (addition-confirmation pin) to the W1
integration gate; O-5 to the per-unit reconciliation. No revise round consumed.
