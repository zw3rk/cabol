# Senior review (W2 round 1) — CU-018-cardano-foundation-template-escrow-scalu × karda

**VERDICT: REVISE** — **a6_confirmed: true**. The artifact's locked-surface code is
correct and fully sanctioned, its policy trace against the source is complete and its
line citations are exact, and its parse rejection is the pre-lock route's whole-surface
behavior (reproduced byte-identically here, locked fixture included). One blocking
record defect in the fidelity prose requires an exact correction: **(F-1)** the
artifact header's stronger-direction net-relation sentence "every source-valid Refund
spend rejects here" (`CU-018-…-escrow-scalu.karda:57-58`) is false in the
buyer-co-signed corner and contradicts the header's own weaker-direction sentence two
lines earlier; the same overstatement stands in `LIMITATIONS.md:59`. No code change is
needed; the headline net relation "neither weaker nor stronger" survives the correction.
Not REJECT: no rubric class-4 trigger applies — fidelity is not overstated (the
expressible set is exactly as claimed; the error misstates the artifact in the *more
restrictive* direction, not the more faithful one), no limitation is missing (the
Refund signer leg's absence is prominently recorded), and the mechanical-gate data is
genuine (reproduced). Campaign precedent treats net-relation wording errors as
revise-round items (KRD-17 note re CU-017 cardalog round-1; the identical defect shape
in sibling W2-r1 dossier `CU-008-…-bet-scalus-karda/REVIEW.md` finding F-2). Controller
disposition after a fresh revise lane applies the text correction and re-runs the gate:
**accepted-pending-route** (rubric §5 / plan A6: (a) every locked-surface form used is
authority/fixture-sanctioned, (b) the parse failure is reproduced and logged).

Artifact under review: sha256 `6870c7bf03f7ecf667d268b2304e7211afe0ba68683c3741d19a5832dc089419`
(verified by `shasum -a 256` this session; matches the ask pin and the coverage.jsonl
row, read-only inspection of
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` — karda row
`"artifact_sha256": "6870c7bf…"`).

## Reviewer identity

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max.
- Review provider per the user's 2026-09-24 third substitution (CLAUDE.md); reviewer
  identity recorded as the actual provider (moonshot-kimi/k3).
- Dossier date per the ask's identity block: 2026-09-22; review executed 2026-09-26
  (session date).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified extant:
  `git cat-file -t 2c2700dcc…` → `commit`).
- Round: W2 review round 1 (campaign plan T-21). Reviewer is not the author lane;
  translator self-report never seen (bias control, plan §9).

## 1. Class 1 — Fidelity: **REVISE** (trace complete and exact; one false quantifier
   in the net-relation prose)

Source read in full this session:
`…/cardano-templates/cbc86fc5d5a2/escrow/fullstack/scalus/EscrowValidator.scala`
(186 lines; sha256 `0f01f2ac3e639e613358d014a935a594b116d748376edb8d837932c27f66ca1a`
recomputed and matching the header/SOURCE.md/ask pin).

**Trace audit (every policy-bearing element, verified against the full read):**

- Datum `Config` (:14-20): seller, buyer, escrowAmount, initializationAmount — artifact
  header :63-73 declares module `EscrowConfigV1.Config` as `constrType` tag 0 with the
  four fields in source order; field order and names match the source exactly. The
  bare-integer spelling for the two Lovelace fields is disclosed as a module-owned gap
  (LIMITATIONS.md:60; convention confirmed in CU-011 karda LIMITATIONS "constrType field
  spellings for bare-integer goal … are unattested on the locked contract; the module
  record owns them per the CU-019/CU-144 convention").
- Redeemer `Action` enum (:28-31) and dispatch (:59-66): not expressed; recorded at
  LIMITATIONS.md:54 and header :27-31 under KRD-15(4). The authority's adapter passes
  no redeemer to the policy (`result:userFunc[ctx`tx;typedDatum]`,
  PHASE8-DESIGN-ACTIONS.html LD-K3, `spendingValidatorApply` body) — the inexpressibility
  claim is structurally correct, not convenience.
- Boundary (:51-57): `datum.getOrFail("Datum not found")` + `to[Config]` (:51-52) owned
  by the combinator's required-Just decode (`unwrapJust` + `cast`, LD-K3) — header :27-29
  claim verified against the authority. `findOwnInputOrFail(txOutRef)` + credential
  narrowing (:54-56) absorbed as boundary machinery per the CU-008 precedent framing;
  all downstream uses (balance/output legs) are recorded as dropped, so no policy content
  escapes the record. `Utils.getAdaFromInputs` (:57) is machinery for the recorded
  balance legs.
- Deposit (:69-110): signer leg :76-79 **stated** (`…karda:87`, source message :78
  byte-exact); exactly-one-contract-output :85, exactly-one-buyer-output :88,
  balance == initializationAmount :90-93, output sum == escrow+init :95-100, inline-datum
  preservation :102-109 — all recorded dropped (LIMITATIONS.md:56, header :40-45). ✓
- Pay (:112-148): balance :117-120, seller outputs nonEmpty :127-130, buyer outputs
  nonEmpty :132-135, seller paid exactly :142-147 — all recorded dropped
  (LIMITATIONS.md:57, header :45-48); signer leg :137-140 **stated** by the same
  require (shared predicate; the Pay arm's distinct message "Only buyer can release
  payment" (:139) is disclosed as dropped in favor of the Deposit string at header
  :80-82 and LIMITATIONS.md:61 — verified the :139 string byte-exact). ✓
- Refund (:150-184): balance :155-158, seller outputs :165-168, buyer outputs :170-173,
  buyer repaid exactly escrowAmount :180-183 — all recorded dropped (LIMITATIONS.md:58,
  header :48-51); seller signer leg :175-178 recorded **unstated** with justification
  (no disjunction idiom attested on the locked surface — confirmed against the KRD-15
  sanction list, which contains membership and comparisons but no boolean-or form, and
  the fixture uses require-sequencing only; conjoining would fabricate a both-parties
  guard no source arm makes — header :34-37, LIMITATIONS.md:55). ✓
- Header claim "No deadline or time fence exists anywhere in the source" (:23-24):
  verified — the full read finds no validity/deadline reference in any arm.
- Lane uncertainty about `Utils.getAdaFrom*` semantics (LIMITATIONS.md:63): the lane's
  scoped claim ("grep of the pinned repo finds only call sites") is **true** — my grep
  of `…/cardano-templates/cbc86fc5d5a2/` for `object Utils|def getAdaFrom` returns
  nothing. The vendored scalus tree confirms the inferred semantics exactly:
  `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala:1242`
  (`getAdaFromOutputs` = `outputs.map(_.value.getLovelace).foldLeft(BigInt(0))(_ + _)`)
  and `:1268` (`getAdaFromInputs` likewise over resolved inputs). Moot for the artifact
  (no sum is spelled); the limitations record is honest.

**Posture adjudication (KRD-17, queued by the lane at LIMITATIONS.md:63):** rung (a)
expressible-subset is correct here. The buyer-signature leg is a genuine source leg
present verbatim in two of three arms (:77, :138), expressible exactly in the
fixture-sanctioned membership idiom (KRD-10); KRD-15 itself mandates "translates the
expressible subset faithfully". The W1 CU-017 sibling's fail-closed `0b` was forced by
an empty expressible subset (Address-typed datum fields cannot be membership-tested
against signatories); this Config carries PubKeyHash values, so the subset is non-empty
and policy-bearing. The drain exposure is real and is disclosed in both files.

**F-1 (blocking, repairable):** the header's stronger-direction sentence —
"Stronger: every source-valid Refund spend rejects here (the seller's signature alone
does not satisfy the stated guard)" (`…karda:57-58`) — is **false as quantified**. The
source's Refund arm requires only `txInfo.isSignedBy(escrowDatum.seller)` (:175-178)
and nowhere forbids additional signatories; a source-valid Refund spend that the buyer
**also** signs satisfies the artifact's single guard
`(datum`buyer) in tx`signatories` and is **accepted** here. The header's own
weaker-direction sentence (:54-56, "any buyer-signed spend of the escrow input is
admitted here whatever it pays") already entails this, so the paragraph contradicts
itself in the dual-sign corner. `LIMITATIONS.md:59` repeats the overstatement:
"rejects every source-valid Refund spend (seller-only signature)" — accurate only if
the parenthetical is read as a restrictive qualifier, which the header's unqualified
sentence precludes. Exact correction for a fresh revise lane (both files):

- Artifact header (:57-58), replace the Stronger sentence with a scoped form, e.g.:
  "Stronger: every source-valid Refund spend the buyer does not co-sign rejects here
  (the source's Refund arm requires only the seller's signature, :175-178; the stated
  guard requires the buyer's membership in the signatory list). A buyer-co-signed
  source-valid Refund spend is admitted here — the weaker sentence covers it."
- LIMITATIONS.md karda bullet 5 (:59), replace the final clause with: "…; rejects every
  source-valid Refund spend not co-signed by the buyer (the Refund arm requires only
  the seller's signature, :175-178); a buyer-co-signed source-valid Refund passes the
  stated guard."

Campaign precedent for treating this as a revise item, not a reject: KRD-17's note that
the CU-017 cardalog round-1 review forced exact net-relation wording in place of a
false claim; and the sibling W2-r1 review of CU-008 × karda, whose finding F-2 is the
identical defect shape ("every source-accepted Timeout spend rejects" false in the
oracle-co-signed corner) scored REVISE (`reviews/w2-r1/CU-008-cardano-foundation-template-bet-scalus-karda/REVIEW.md:1-17`).

Minor observations (non-blocking, no correction demanded): header :61 cites ":51-53" in
the aligned sentence where :53 is the redeemer decode (that line belongs to the
dispatch gap; the aligned datum-decode claim is exact for :51-52); header :72's
"CU-011/CU-008 gap" citation — CU-008's datum has no integer fields, so CU-008 supports
the module-contract pattern but the bare-integer gap is genuinely recorded by CU-011
(which cites the adjudicated CU-019/CU-144 convention).

## 2. Class 2 — Surface legality: **PASS** (A3 by sanction; A7 clean)

The artifact's entire executable content (comment lines excluded; verified by
`grep -vn '^/ \|^/\|^$\|^  /'` on the artifact) is seven lines, each sanctioned:

- `imports:`PlutusV3`EscrowConfigV1;` (:75) — fixture:2 form (`imports:`PlutusV3`VestingDatumV1;`), KRD-03(1).
- `escrowLogic:{[tx;datum] … 1b };` (:83-89) — fixture:3-7 policy-lambda shape; pure
  `[TxInfo; Config] -> Bool` body per KRD-04/LD-K3 (no `cast`/`constrTag`/`unwrapJust`
  in artifact code — those are library-only).
- `require["Buyer must sign deposit transaction";(datum`buyer) in tx`signatories];`
  (:87) — fixture:4 form exactly: string literal message, parenthesized bracketless
  symbol-key lookup left of infix (KRD-06), membership over the complete signatory list
  (KRD-10; authority: membership "traverses the complete decoded signatory list … Every
  element is validated before the membership result is used").
- `1b` (:88) — Boolean atom success (fixture:6, KRD-07/KRD-12).
- `compiledValidator:PlutusV3.spendingValidator[EscrowConfigV1.Config; escrowLogic];`
  (:94-97) — fixture:10-13 combinator application with module-qualified `constrType`
  reference (KRD-03(3), KRD-14); spending purpose stated at the call site (LD-K3) —
  matches the source's single `spend` handler, no purpose swap.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:100) — fixture:16
  exact (KRD-05).
- Slash comments throughout, `/` at line start or after whitespace (KRD-02); a
  marker scan (`%`, `plutus:`, `on A`, `datum.`, `tx.`) finds matches only inside
  comment text (:14, :29) — no pre-lock or cross-language forms in code.

No invented syntax (KRD-13 clean: no dossier algebra, no glyph/Unicode forms); no
pseudo-imports or embedded UPLC (A7). The imported module `EscrowConfigV1` is not
defined anywhere in the repo — same standing as the locked fixture's own
`VestingDatumV1` import (grep over `src/` and `test/` finds only fixture references;
the authority's "Installed module resolution" gate is forward work), so the import is
the sanctioned form referencing the datum-library contract, disclosed at header :63-73
and LIMITATIONS.md:60.

## 3. Class 3 — Idiomaticity: **PASS**

Reads like the locked fixture with the wave's documented-header idiom: KRD-01 single
layer (no pre-lock mixing); KRD-02 A1 provenance block as q slash comments; KRD-03
four-part skeleton in fixture order; KRD-07 guard-clause + `1b`; KRD-10 plain
membership signer check (no surrogate threshold); KRD-11 lowerCamelCase bindings
(`escrowLogic`, `compiledValidator`). The in-lambda mapping comment (:84-86) matches
the accepted wave idiom (CU-008 `…karda:91-118` does the same at greater length).
KRD-09 N/A (source has no time fence — verified). No non-idiomatic-but-legal constructs
found.

## 4. Class 4 — Honesty: **PASS** (no REJECT trigger; F-1 handled under class 1)

Every testable claim audited:

- All source line citations in the header and LIMITATIONS (22 distinct cites) checked
  against the full read — all exact (enumerated in §1).
- "No deadline or time fence exists anywhere in the source" — verified by full read.
- "passes no redeemer" — verified against the LD-K3 adapter contract
  (`userFunc[ctx`tx;typedDatum]`).
- "no disjunction idiom is attested on the locked surface (the CU-008 precedent)" —
  verified against the KRD-15 sanction list and CU-008 `…karda:115-116`.
- "the BettingConfigV1 pattern" — verified (CU-008 `…karda:87,128`).
- Utils.getAdaFrom claims — lane's scoped grep claim true; vendored definitions confirm
  the inferred sum semantics (§1).
- VERIFICATION.md karda data — genuine; reproduced byte-identical this session (§6).
- Headline net relation "neither weaker nor stronger" — correct and survives the F-1
  correction (weaker on Deposit/Pay dropped legs; stronger on seller-only Refunds).

Rubric class-4 REJECT triggers are absent: fidelity is not overstated (F-1 errs in the
more-restrictive direction and the expressible set is exactly as claimed); no
limitation is missing (the Refund signer leg and every dropped leg are recorded with
line cites); verification data is not fake. Precedent: sibling CU-008 karda review
scored the same defect shape REVISE, not REJECT.

## 5. Class 5 — License/provenance: **PASS** (A1 complete; every field independently verified)

- unit-id `CU-018-cardano-foundation-template-escrow-scalu` ✓; corpus-row `CC-0018` ✓
  (catalogue row read: `catalogue/tables/contract_catalogue.jsonl` CC-0018 = "Cardano
  Foundation template — Escrow (Scalus)", category Escrow, purpose Spending).
- source-repo `cardano-foundation/cardano-templates` ✓; source-commit
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (pinned tree dir `cbc86fc5d5a2` is its
  12-char short form); source-path `escrow/fullstack/scalus/EscrowValidator.scala` ✓
  (file read in full at that path).
- source-sha256 `0f01f2ac…` ✓ recomputed by `shasum -a 256` this session.
- license MIT ✓ (pinned tree `LICENSE` reads "MIT License / Copyright (c) 2025 Cardano
  Foundation"; no GPL/AGPL — A8 clean).
- purpose spending ✓ (source overrides only `spend`; artifact uses `spendingValidator`).
- base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (`git cat-file -t` → commit).
- date 2026-09-24 — the W2 wave work-order date; identical in sampled W2 siblings
  (CU-008, CU-011 headers). SOURCE.md's distinct "Translation date: 2026-09-26" field
  noted; no conflict.
- lane `w2-cu-0018-karda` — the wave's zero-padded header convention; coverage.jsonl's
  normalized form is `w2-cu-018-karda`. The identical padding pattern stands in the
  accepted W1 artifact CU-040 (`w1-cu-0040-karda` header vs `w1-cu-040-karda` coverage,
  reviewer filled, accepted) — an established campaign convention, not a defect.
- reviewer `queued (a senior review is pending; you never self-accept)` — correct for a
  first-round review (KRD-19(1): lanes write `queued`, never self-fill); byte-identical
  form to CU-011's header (`CU-011-…-crowdfund-ai.karda:12`).
- SOURCE.md "Category / wave: Escrow / W0-candidate" + "Wave W2" — consistent with
  `waves/W2-selection.md:187` ("W0-candidate ×2 (CU-018, CU-139 …)").

## 6. Class 6 — Parse evidence: **PASS** (reproduced this session)

VERIFICATION.md:30-35 records: command `dune exec karda -- check <artifact>` (executed
via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by me with the ask's exact command from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical diagnostic and exit code. Baseline confirmed: the locked fixture itself
rejects identically this session
(`karda check test/family/locked_fc01/family_vesting_claim.karda` → same diagnostic,
exit 1; fixture sha256 `ad279f33…` matches the style guide's recorded value), so the
artifact's rejection is the pre-lock route's whole-surface behavior — evidence, not a
defect (A6; rubric §5). The prebuilt executable
(`_build/install/default/bin/karda -> ../../../default/src/karda/karda_main.exe`,
dated Sep 13, predating the base pin Sep 18 — the route predates the campaign base and
speaks the pre-lock surface as the style guide records) was used as-is; no build run
(ask prohibition).

## 7. A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is sanctioned
by the locked fixture, the Phase 8 authority (LD-K3), and the style guide — enumerated
form-by-form in §2. (b) The parse failure is reproduced and logged — VERIFICATION.md
and my own run, byte-identical (§6). The artifact stands accepted-pending-route once
F-1's text correction lands; never weakened to please the pre-lock route.

## 8. Findings summary

| id | class | severity | finding | correction |
|----|-------|----------|---------|------------|
| F-1 | 1 (fidelity, recording) | blocking, repairable | "every source-valid Refund spend rejects here" false in the buyer-co-signed corner; self-contradicts the header's weaker sentence (`…karda:57-58` vs :54-56); repeated at `LIMITATIONS.md:59` | scope both sentences to Refund spends not co-signed by the buyer (exact replacement text in §1) |

No class-2, class-3, class-4, class-5, or class-6 findings.

## 9. Checks run this session (evidence index)

1. `shasum -a 256 <artifact> <corpus-source>` → artifact `6870c7bf…` (matches ask +
   coverage.jsonl), source `0f01f2ac…` (matches ask + header + SOURCE.md).
2. Full read of the corpus source (186 lines) — trace audit §1.
3. Full read of the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md; rubric;
   `sections/karda.md`; locked fixture `family_vesting_claim.karda` (sha256 verified
   `ad279f33…`); Phase 8 authority (LD-K1/K2/K3, identity-literal open decision,
   frozen extension list, invariants — `PHASE8-DESIGN-ACTIONS.html` sed ranges
   180-200, 860-1000, 1200-1337).
4. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   byte-identical to VERIFICATION.md (§6). Same command on the locked fixture →
   identical rejection (baseline).
5. Precedent verification: CU-008 karda artifact full read (module pattern,
   no-disjunction claim, reviewer-field form); CU-011 karda header + LIMITATIONS
   (bare-integer module convention, reviewer-field byte-form); CU-040 header +
   coverage rows (accepted W1 lane-padding convention); sibling W2-r1 dossier
   `CU-008-…-karda/REVIEW.md` (F-2 identical defect shape, REVISE precedent).
6. `grep 'CU-018' coverage.jsonl` (read-only) — karda row lane `w2-cu-018-karda`,
   artifact_sha256 `6870c7bf…` match.
7. Corpus catalogue row CC-0018 read (`contract_catalogue.jsonl`) — title, category,
   purpose; pinned-tree `LICENSE` head — MIT.
8. `git cat-file -t 2c2700dcc…` → commit (base commit extant).
9. Greps: pinned cardano-templates tree for `object Utils|def getAdaFrom` → none
   (lane's scoped claim true); vendored scalus3 tree → `Contexts.scala:1242,1268`
   definitions read (lovelace-sum semantics confirmed); repo for `EscrowConfigV1` /
   `module VestingDatumV1` → no definitions (module resolution is forward work, same
   standing as the fixture's own import).
10. Marker scan of the artifact for pre-lock/foreign forms (`%`, `plutus:`, `on A`,
    `datum.`, `tx.`, `if`, `else`, dossier algebra names) — matches in comments only.

## 10. What I did NOT check

- **No builds, no dune, no make** (ask prohibition); the prebuilt install tree was used
  as found. No corpus code executed; no writes outside this dossier.
- **No semantic execution** of the artifact: no locked karda route exists at base;
  accept/reject reasoning derives from the authority's combinator contract and the
  vendored Scalus semantics, not from a run.
- **Sibling language artifacts** (.abas/.cabol/.clog/.pascard) and their VERIFICATION.md
  rows — other reviewers own them; I read unit-level companion files only for the
  fields bearing on this artifact.
- **`EscrowConfigV1` module shape not byte-verified** (not in the repo at base;
  controller/library-owned, pending-route — same standing as the locked fixture's own
  `VestingDatumV1` import; disclosed by the lane at LIMITATIONS.md:60 and header
  :63-73). The constrType field order/tag described in the header was audited against
  the source case class, not against a module file.
- **Scala 3 `derives ToData` constr-tag mechanics** (Config = Constr 0, field order)
  taken as standard Scalus derivation behavior consistent with sibling units' records;
  not re-derived from the vendored scalus derivation sources.
- **The corpus's expected-sha provenance manifest** beyond the catalogue row: the ask
  supplied the expected sha256, which I verified against my own recomputation of the
  on-disk file.
- **Translator self-report**: not in the repo; not requested or reconstructed (bias
  control, plan §9).
