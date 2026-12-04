# REVIEW — CU-035-cardano-foundation-template-token-transf × karda (W3, round 1)

**Verdict: ACCEPT** — zero blocking findings in all six rubric classes. The artifact
stands **accepted-pending-route** (rubric §5 / plan A6): every locked-surface form it
uses is fixture/authority-sanctioned, and the pre-lock route rejection is reproduced
byte-identically by this reviewer and logged in VERIFICATION.md.
**A6 determination: CONFIRMED.**

- Unit: CU-035-cardano-foundation-template-token-transf (corpus row CC-0035,
  category Token / payment, license MIT)
- Language: karda
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.karda`
  (117 lines; sha256 `b0291c6c093571431697f26a397cd97c48a3fe0c9e7acb9d5be598a657cc0179`
  — recomputed by me, matches the ask's recorded digest)
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); reviewer never the author; translator self-report not in the repo,
  never requested or reconstructed (bias control, plan §9). SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md were audited against reality; nothing in them was credited as proof.
- Review date: 2026-09-27; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law ACCEPT | REVISE | REJECT; ≤2 revise rounds — this is round 1).

## 1. Fidelity (blocking) — PASS

Source of record read in full: corpus
`repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/token-transfer/onchain/aiken/validators/token-transfer.ak`
(219 lines), sha256 recomputed by me:
`b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02` — matches the
expected pin in the ask, SOURCE.md:9, and the artifact header :6.

The source is one parameterized Aiken validator
`token_transfer(receiver: VerificationKeyHash, policy: PolicyId, assetName: ByteArray)`
(:20-24) with a single `spend` handler (:25-75) and `else(_) { fail }` (:77-79).
There is no mint handler in the file, so purpose `spending` (header :8) is correct
against the source bytes — no purpose swap (A9). On-chain policy: resolve the spent
input under `expect Some` (:32); scan the spent output's value policies for `policy`
(:33-35); branch on the result (:36-74). Some arm: four conjuncts (:63-68) —
anti-batching sweep over outputs (:42-62, with `assets.without_lovelace` :46 and the
own-address exemption :58), the tautological `expected_policy == policy` (:65),
`dict.has_key(expected_tokens, assetName)` (:66, tokens from :41), and
`key_signed(extra_signatories, receiver)` (:67). None arm: `True` (:73).

Every policy-bearing element is either translated or recorded:

- **Translated (the one spellable leg):** the receiver signature gate —
  `require["unauthorized";(datum`receiver) in tx`signatories];` (artifact:105) —
  exact fixture form for the source's :67 conjunct.
- **Recorded as inexpressible, not silenced:** the spent-output policy scan (:33-35),
  the assetName membership (:41,:66), the anti-batching sweep (:42-62), and the
  two-branch condition itself (:36-74) — all recorded in the artifact header :45-59
  with correct rule citations (KRD-06, KRD-15(5), KRD-15(6)) and in LIMITATIONS.md
  karda bullets 1-4. I verified each cited source line against the file: all exact.
- **Tautology correctly identified:** `expected_policy == policy` (:65) is subsumed by
  the `list.find` equality predicate (:34-35); recorded in header :28-30 and
  LIMITATIONS karda bullet 6. Accurate.
- **Escape hatch (:70-73) dropped, direction recorded:** header :62-64 and
  LIMITATIONS karda bullet 5 state the receiver gate is now unconditional —
  stronger where the source let anyone spend.
- **Net acceptance relation stated with both directions** (header :61-67;
  LIMITATIONS karda bullet 5): neither weaker nor stronger; stronger on
  no-target-policy UTxOs, weaker on target-asset UTxOs (anti-batching and assetName
  drops). KRD-17 posture (a) — the default expressible-subset rung — is named and
  justified: the signature leg is source-stated and spellable, so (a) applies; the
  fail-closed alternative (b) is the CU-152 posture for a *wholly* inexpressible
  policy, which this is not. The lane flagged (a)-vs-(b) for review (LIMITATIONS
  uncertainties); I confirm (a) is defensible and consistent with the KRD-17 default
  and with the accepted CU-029/CU-148 unconditional-signature precedents.
- **Datum-presence deviation recorded:** the locked combinator always fixes a
  required-Just datum (KRD-15(3)); the source ignores `_datum_opt` (:26) and its
  tests pass `None` (:108,:146,:175,:213). Recorded in header :84-87 and
  LIMITATIONS karda bullet 7. Accurate.
- **Parameter relocation recorded as instance/trust-model change** (KRD-19(3),
  CU-029/CU-148 disposition): the three parameters travel as datum fields; the
  per-instance distinct-script-address deployment does not survive. Recorded in
  header :69-90 and LIMITATIONS karda bullet 8. Only `receiver` is read; `policy`
  and `assetName` are unread fields feeding the dropped legs (the CU-152
  unread-field precedent — verified against CU-152's accepted artifact, whose
  relocated `accountOwner` field is likewise unread).
- **Tests not translated:** the four mocktail/cocktail Aiken tests (:85-218) are
  host-side scaffolding; recorded in header :92-93 and LIMITATIONS karda bullet 10.
  Correct — no on-chain policy is lost.
- **else(_) { fail }** (:77-79): the artifact exports only a spending validator via
  the purpose-fixing combinator (artifact:109-114), so no non-spend purpose is
  admitted — the source's fail arm is realized by construction, as the header :36
  notes.

One precision observation, discharged: the header net-relation parenthetical
(:62-63) says "Strictly stronger on UTxOs lacking the target asset: the source lets
anyone spend them (:70-73)". Read literally over *asset* rather than *policy*, a
UTxO carrying the expected policy under a different asset name also "lacks the
target asset", yet the source locks such UTxOs unconditionally (Some arm +
failed `dict.has_key`, :66) where this artifact accepts a receiver-signed spend —
a third corner, weaker not stronger. The corner's mechanism and direction are
nonetheless disclosed one clause away: LIMITATIONS karda bullet 2 states the
dropped conjunct's exact consequence ("a receiver-signed spend no longer proves
the target token is held"), and the header :30-31/:46-54 record the `has_key` leg
among the dropped conjuncts with source lines. The citation `:70-73` anchors the
sentence to the None branch it describes; the top-level claim "neither weaker nor
stronger" is correct (both directions exist). Every policy-bearing element is
traceable and no acceptance-relevant fact is absent from the record, so this is a
register imperfection in an illustrative parenthetical, not a silent simplification
or an overstated fidelity claim — no finding. (The same compressed two-corner
wording appears in this unit's sibling sections of LIMITATIONS.md and was accepted
in the w3-r1 adabasic review of this unit.)

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, sha256
`ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — recomputed,
matches the style-guide pin) and the karda style guide:

- Slash comments only, one `/` per line (KRD-02); no percent headers, no pre-lock
  `plutus: v3` preamble, no `on Tag:` dispatch — one layer per artifact (KRD-01).
- `imports:`PlutusV3`TokenTransferDatumV1;` (artifact:95) — fixture:2 form
  (KRD-03(1), KRD-14); the datum module is referenced, not redeclared inline,
  exactly as accepted CU-029/CU-148/CU-152 reference
  `SimpleTransferDatumV1`/`PubKeyDatumV1`/`AccountDatumV1` without spelling them.
- Named pure policy lambda `tokenTransferLogic:{[tx;datum] … 1b };`
  (artifact:99-107) — fixture:3-7 form (KRD-03(2), KRD-04); Boolean atom `1b`
  result (KRD-07, KRD-12).
- Guard-clause `require["unauthorized";(datum`receiver) in tx`signatories];`
  (artifact:105) — byte-shape-identical to fixture:4; symbol-key lookup
  parenthesized left of the infix `in` per KRD-06; single-signer membership per
  KRD-10; distinct message string per KRD-07.
- `compiledValidator:PlutusV3.spendingValidator[TokenTransferDatumV1.TokenTransferDatum;
  tokenTransferLogic];` (artifact:111-114) — fixture:10-13 form (KRD-03(3));
  qualified type reference `Module.Type` as fixture:11.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (artifact:117) —
  fixture:16 form (KRD-03(4), KRD-05 name-blind registration).
- No invented syntax (KRD-13 clean: no dossier algebra, no glyphs, no retired
  shapes), no embedded literals requiring the open identity-literal decision
  (KRD-12 — the artifact embeds none; the datum module owns the byte-string
  structures, recorded), no cross-language leakage.
- W3 mint-form caveat not applicable: this is a spending artifact; no FC04 mint
  forms and no v3 pragma are present.

No `tx[`validity;`from]` view is referenced — correct, because the source performs
no time check (header :58-59 says so; verified: the source file contains no
validity-range read).

## 3. Idiomaticity (quality) — PASS

The artifact mirrors the locked fixture part-for-part (provenance header →
`imports:` → `/ Pure business logic …` comment → named lambda → combinator →
export), matching the accepted same-template-family precedent CU-029 almost
line-for-line in structure. lowerCamelCase bindings (`tokenTransferLogic`,
`compiledValidator`) per KRD-11; module name `TokenTransferDatumV1` follows the
accepted `<X>DatumV1` convention; datum type `TokenTransferDatum` declared as
constrType tag 0 with fields in source order, as described in header :73-81.
The traceability register of the header comments matches the accepted CU-152
artifact's. No style rule violated; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Audited every testable claim in the companions against reality:

- SOURCE.md: row CC-0035, repo, pinned commit
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path, sha256, license MIT, base
  commit, date 2026-09-27 — all verified by me (sha256 recomputed; LICENSE file of
  the pinned corpus tree reads "MIT License / Copyright (c) 2025 Cardano
  Foundation"; commit/path match the ask). Karda artifact path and purpose claims
  (:37-39) verified against the artifact header.
- LIMITATIONS.md karda section (:50-62): each dropped leg cites the correct source
  lines (spot-verified :33-35, :41, :42-62, :65, :66, :70-73); the net-acceptance
  sentence matches the artifact header; the KRD rule citations are the correct ones
  (KRD-15(5)/(6) for traversal views, KRD-15(3) for required-Just datum, KRD-19(3)
  for relocation, KRD-17(a) for posture, KRD-12/KRD-15(1) for the byte-string
  spelling gap, CU-152 for the unread-field precedent — all verified against
  `sections/karda.md` and the CU-152 artifact).
- VERIFICATION.md karda entry (:32-35): command, exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic — reproduced byte-identically by me
  (§6 below). No fake verification data.
- No overstated fidelity: the artifact and LIMITATIONS are explicit that only the
  signature leg is enforced and enumerate every dropped conjunct with its
  acceptance-direction consequence.

## 5. License/provenance (blocking) — PASS

A1 header block complete and correct (artifact:1-12): unit-id, corpus-row CC-0035,
source-repo, source-commit, source-path, source-sha256 (verified), license MIT
(verified against the pinned tree's LICENSE), purpose spending, base-commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date 2026-09-27, lane
`w3-cu-0035-karda`, reviewer `queued (a senior review is pending; you never
self-accept)` — correct for a first-round artifact (KRD-19(1): lanes write
`queued`; the controller fills reviewer identity only after ACCEPT). Lane id
matches the W3 sibling convention exactly (`w3-cu-NNNN-karda`; verified by grepping
all W3 karda headers — 24 siblings, same shape). MIT is license-hygienic (A8).

## 6. Parse evidence (blocking) — PASS; A6 CONFIRMED

VERIFICATION.md (:30-35) records the karda mechanical gate: command
`dune exec karda -- check <artifact>` (via `_build/install/default/bin/karda`),
exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

- `_build/install/default/bin/karda check
  examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.karda`
  → exit 1, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected
  character` — byte-identical to VERIFICATION.md:35.
- Route baseline: `_build/install/default/bin/karda check
  test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical
  diagnostic — the pre-lock route rejects the locked fixture itself, so the
  artifact's rejection is route-baseline evidence, not an artifact defect
  (style-guide verification note, sections/karda.md:239-252).

A6 determination: (a) every locked-surface form the artifact uses is
fixture/authority-sanctioned (§2); (b) the parse failure is reproduced and logged.
**a6_confirmed: true.** Coverage: accepted-pending-route.

## Checks run (all executed by this reviewer in this session)

1. `shasum -a 256 <corpus token-transfer.ak> <artifact>.karda` →
   `b71a7fc6…83f02` (source, matches the ask/SOURCE.md:9/header:6) and
   `b0291c6c…0179` (artifact, matches the ask).
2. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md → digests pinned
   in SHA256SUMS beside this file.
3. `_build/install/default/bin/karda check <artifact>` → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`
   (reproduces VERIFICATION.md:32-35 byte-identically).
4. `_build/install/default/bin/karda check
   test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical
   diagnostic (route baseline).
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33…6153`, matching the style-guide pin (sections/karda.md:5).
6. `head -5 <corpus repo>/LICENSE` → "MIT License / Copyright (c) 2025 Cardano
   Foundation" (license claim verified).
7. `grep -h '/ lane: w3-' …/*/*.karda | sort` → 24 W3 sibling lane ids, all
   `w3-cu-NNNN-karda` (lane-id convention verified).
8. Full reads: the artifact (117 lines); the corpus source (219 lines);
   SOURCE.md / LIMITATIONS.md / VERIFICATION.md; REVIEW-RUBRIC.md;
   sections/karda.md; the locked fixture; accepted precedents
   CU-029/CU-148/CU-152 `.karda` (read in full); the w2-r2 CU-152 karda dossier
   and the w3-r1 CU-035 adabasic dossier (format/precedent context).
9. Line-citation audit: every source coordinate cited in the artifact header and
   the LIMITATIONS karda section (:20-24, :26-27, :32-35, :36-74, :41, :42-62,
   :46, :58, :63-68, :65, :66, :67, :70-73, :77-79, :85-218) checked against the
   corpus file — all exact.

## What I did NOT check

- The `TokenTransferDatumV1` module text — the artifact references it from the
  installed module set per the CU-029/CU-148/CU-152 convention (one-file lane law);
  module resolution is the controller's integration-gate job, as the lane's
  uncertainty note itself records.
- The other four languages' artifacts of this unit (sibling lanes, separately
  reviewed).
- The corpus catalogue row beyond what the ask states (units.jsonl/coverage.jsonl
  are controller ledgers — not read for scoring; the one `grep` for CU-035 rows
  returned nothing at the paths I tried and was not pursued, being unnecessary to
  the verdict).
- The translator's self-report — not in the repo; never requested (plan §9).
- No builds run (`dune build`/`make` prohibited by the ask; the installed
  `_build/install/default/bin/karda` was executed directly). No corpus code
  executed; corpus tree read-only. No writes outside this dossier directory; no
  campaign ledger touched; the artifact and examples tree unmodified.
