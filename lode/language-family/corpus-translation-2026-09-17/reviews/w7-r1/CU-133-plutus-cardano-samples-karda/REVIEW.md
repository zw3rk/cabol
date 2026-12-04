# W7 round-1 senior review — CU-133-plutus-cardano-samples × karda

**Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the base-commit
route rejects — recording form per the campaign's ACCEPT law)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Review date:** 2026-09-30. **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Wave/round:** W7 (makeup, campaign plan T-21/T-28), review round 1.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.karda`
  (sha256 `c3c325611ccfdfacab87196de197141301ecab917a1f1a692b0db2d749baf19e`, verified by me).
- **Corpus source:** `ernius/plutus-cardano-samples` @ `3b5476e45725578622889114e1b36d9a6cf56535`,
  `src/MathBounty.hs` (sha256 `b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78`,
  verified by me; read in full — 206 lines). Corpus row CC-0133 (Example collection).

---

## 1. Fidelity (blocking) — PASS

The source's entire on-chain policy is one leg: `validateSolution (MathBountyDatum y) x ctx =
traceIfFalse "Wrong guess" $ x*x == y` (MathBounty.hs:60-62). Every other on-chain item is
datum/redeemer types and typed-wrapper plumbing; the deadline leg is commented out in the
source itself (`--   , mDeadline :: POSIXTime` :51; the `-- && traceIfFalse "Deadline not
reached" deadlineReached` conjunction and its `where` :63-66) — I verified both comment-outs
in my full read.

- **The redeemer leg is genuinely inexpressible on the locked surface.** The Phase 8
  authority's adapter calls the policy as `result:userFunc[ctx`tx;typedDatum];` — verified
  verbatim at `PHASE8-DESIGN-ACTIONS.html:922`. KRD-15(4)/(6) (style guide
  `sections/karda.md:216-230`) put redeemer inspection on the pre-lock route only; KRD-04
  (`sections/karda.md:63-73`) fixes the policy type at `[TxInfo; datum] -> Bool`. The leg's
  only left-side operand reachable in-policy is the datum `y`; no sanctioned multiplication
  exists (KRD-15 sanctioned list, `sections/karda.md:197-202`) and the redeemer `x` is
  unreachable, so no expressible subset exists — the artifact's argument (artifact lines
  39-44) is correct, and a make-work surrogate guard would violate KRD-10's DON'T
  (`sections/karda.md:139-143`).
- **Posture is the correct KRD-17 rung.** Fail-closed (b) (`sections/karda.md:292-308`):
  accepting without the leg would let any transaction spend the bounty UTxO — the exact
  class the source exists to gate. Rendered as the reject-all policy lambda
  `mathBountyLogic:{[tx;datum] 0b };` (artifact :90-92), which KRD-17 explicitly permits
  ("reject-all as a policy lambda that never admits"). Accepted precedent CU-063
  (`.karda:144-146`, W5) uses the identical form.
- **Net acceptance relation stated as required** (KRD-17: "Every LIMITATIONS language
  section must state the net acceptance relation"): "strictly stronger — this artifact
  rejects every transaction" — artifact :51-54 and LIMITATIONS.md:46. Correct direction.
- **No silent simplification.** The one deviation (reject-all) is disclosed in the header,
  the body comment (:85-89), and LIMITATIONS.md:46-49; the commented-out deadline leg is
  recorded as inactive and not resurrected (artifact :24-26, LIMITATIONS.md:47).
- **Datum fidelity:** `MathBountyDatum` single constructor, single field `mTarget ::
  Integer` (source :49-52) → `MathBountyDatumV1.MathBountyDatum`, constrType tag 0, one
  field, POSIXTime spelling for the arbitrary-precision integer with the stretch recorded
  (artifact :56-69, LIMITATIONS.md:48). The "Wrong guess" reject message has no spellable
  `require` carrier (no condition exists to pair it with) and is preserved verbatim in the
  header comment (artifact :43-44) — acceptable recording.
- **Purpose preserved, not swapped:** spending, per the source's own comment ("This method
  is the spending validator", MathBounty.hs:56). Row-level purpose is "Mixed"
  (`contract_catalogue.jsonl:133`); the artifact discloses the subject selection — the
  file's only authored on-chain subject is the spending validator and "No minting policy
  ships in the file" (artifact :17-18, :80-81), accurately citing the CU-084 disposition
  (verified at `CU-084-...karda:20-24`: minting body not in file → purpose stays spending).
  All five unit languages selected spending (SOURCE.md) — one policy story, no
  KRD-18-style divergence.
- **Off-chain scope:** endpoints, params/schema, address projections, endpoint loop, and
  emulator trace (target 4, 10_000_000 lovelace, solution 2 — 2*2 == 4) untranslated and
  recorded with line references I verified against the source (:91-99, :102-123, :126-133,
  :151-172, :177-181, :188-204; values at :197, :199, :202) — artifact :71-81,
  LIMITATIONS.md:50.
- **No build-time parameters:** `bountyInstance` is unparameterized (source :80-85), so
  "nothing relocates (KRD-19(3))" (artifact :67-69) is accurate.

## 2. Surface legality (blocking) — PASS

Every executed form is fixture-verbatim or authority-sanctioned:

- `imports:`PlutusV3`MathBountyDatumV1;` — fixture :2 form (`family_vesting_claim.karda:2`).
- `mathBountyLogic:{[tx;datum] … };` with two-space body indent and ` };` close — fixture
  :3-7 form.
- `0b` Boolean atom — authority: "Thus `0b` rejects and `1b` becomes the required V3 Unit
  success" (PHASE8 §LD-K3 adapter text); KRD-12 (`sections/karda.md:156-158`).
- `compiledValidator:PlutusV3.spendingValidator[ … ];` — fixture :10-13 form, multiline
  layout identical.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — fixture :16 form.
- Slash comments only; KRD-02 header block one `/` per line (artifact :1-12).
- KRD-15(8) flags the constant-Boolean-result policy as "not attested in any locked
  source — confirm with review": **this review confirms it.** It is the KRD-17 reject-all
  posture, the result is a scalar Boolean (the adapter only rejects non-Boolean results),
  and the accepted CU-063 precedent ships the same body. Confirmed, not a defect.
- Negative sweep (grep, artifact file): no `%` comments, no `plutus:` preamble, no
  `on Tag`, no `Spending $`, no `require_always_accept`, no dossier algebra
  (`select`/`join`/`align`/`lookup`/`covers`), no library-side `cast`/`constrTag`/
  `unwrapJust` in artifact code, no non-ASCII, no trailing whitespace, file ends `;\n`.
  No cross-language leakage.
- **Module import:** `MathBountyDatumV1` has no on-disk definition at this commit (grep of
  src/, test/, examples/ hits only this unit's files). That is the campaign convention,
  not a fabrication: the locked fixture's own `VestingDatumV1` is likewise absent from
  disk (grep: only the fixture itself), and accepted precedents CU-063 (`ZkLoginDatumV1`),
  CU-013 (`IdentityDatumV1`), CU-056 (`SwapDatumV1`), CU-031/035/138/152/154/235 all
  import controller-owned stand-in modules "resolved from the installed module set". The
  artifact discloses this (artifact :56-58, LIMITATIONS.md:54: "its on-disk definition is
  controller-owned, not lane-authored"). Consistent with accepted precedent; no
  deviation-without-justification.

## 3. Idiomaticity (quality) — PASS, no findings

The artifact is a structural twin of the locked fixture (the normative locked spelling per
LD-K3, authority lines 893-902) and of accepted CU-063: comment → imports → policy lambda →
combinator → export, with per-section comments mirroring the fixture's own (:94-95 vs
fixture :9; :101 vs fixture :15). Naming is lowerCamelCase per KRD-11 (`mathBountyLogic`,
`compiledValidator`). The FC00-FC07 karda examples are pre-lock artifacts by the style
guide's own two-layer note (`sections/karda.md:13-22`) and are correctly NOT the model
here (KRD-01 — no layer mixing found). No non-idiomatic-but-legal constructs identified.

## 4. Honesty (blocking) — PASS

Every companion claim I could test, I tested; none failed:

- Header sha256s: artifact and source both match the ask's expected values (shasum run).
- Authority citations: line 922 is exactly `result:userFunc[ctx`tx;typedDatum];` (sed
  920-924); the POSIXTime-is-arbitrary-precision-integer sentence spans authority lines
  957-959 (artifact cites "line 958" — the sentence's middle; the fact is real, see
  finding N2).
- Precedent citations verified in the repo: CU-063 module convention + acceptance-moot
  note (`CU-063-zklogin-aiken.karda:109-127`), CU-013/CU-056 same convention
  (grep-confirmed phrasing and POSIXTime attestation at CU-056 `.karda:116`), CU-084
  no-minting disposition (`CU-084-...karda:17-24`).
- License disclosure: the pinned checkout root indeed contains no LICENSE file (ls), while
  `plutus-cardano-samples.cabal:8` declares `License: Apache-2.0` — both companion claims
  verified. The corpus row's license column is empty (`contract_catalogue.csv:134`), so
  Apache-2.0 is the W7 user-ruling promotion value recorded verbatim and disclosed as such
  (LIMITATIONS.md:54). Per the ask, the disclosure is judged, not the underlying ruling —
  disclosure is complete and honest.
- LIMITATIONS.md exists with a per-language karda section carrying the net relation, the
  gaps, and lane uncertainties; no overstated fidelity claim found (the artifact claims
  textual/structural fidelity only, never semantic equivalence).
- SOURCE.md structure matches the accepted CU-063 SOURCE.md convention field-for-field.
- No self-acceptance: reviewer field `queued` (correct for round 1 per the ask and
  KRD-19(1)).

## 5. License/provenance (blocking) — PASS

Artifact header carries all A1 keys: unit-id, corpus-row, source-repo, source-commit,
source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer
(artifact :1-12). Lane id `w7-cu-0133-karda` is unit-based per KRD-19(2). SOURCE.md carries
row id, repo, pin, path, sha256, license, base commit, date plus per-language
artifact/purpose/provenance-verified — same shape as accepted CU-063. All values match the
ask's corpus-row facts and my hash checks.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md (`## karda`) records: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`, snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. I reproduced the gate myself (below) — identical exit and
diagnostic — and re-established the route baseline on the locked fixture itself (identical
failure; fixture sha256 matches the style guide's verified pin `ad279f33…`). The rejection
therefore stems from the pre-lock route speaking a pre-lock surface, the expected locked-
surface evidence class, not from any unsanctioned construct.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned:
fixture-verbatim skeleton (fixture :2, :3-7, :10-13, :16), authority-sanctioned `0b`
semantics, KRD-17-sanctioned reject-all posture with the KRD-15(8) review confirmation
given here, and the controller-owned stand-in datum module per accepted campaign
convention. (b) The parse failure is reproduced by me and logged in VERIFICATION.md.
Recording form: **accepted-pending-route** (route rejects at base commit).

## Findings

- **N1 (reconciliation item, not a cell defect — per the review ask's W7 instruction).**
  Unit-level posture divergence inside CU-133: the pascard sibling is documented fail-open
  ("the artifact accepts any spend of the bounty output", LIMITATIONS.md:20-23, net weaker)
  while karda/adabasic/cardalog are reject-all fail-closed (net stronger). Each cell is
  individually disclosed with its net relation; the controller's per-unit reconciliation
  should record that this unit's languages sit on opposite rungs of the posture ladder for
  the same inexpressible leg. No correction owed on the karda cell.
- **N2 (cosmetic note, no correction required).** The artifact cites "authority line 958"
  for the POSIXTime-arbitrary-precision-integer fact; the sentence spans PHASE8 lines
  957-959 (line 958 is its middle). CU-063 cites "lines 957-959". The cited fact is
  verified true; the citation is one line tighter than the sentence's span. Not wrong
  header data (class 5) — recording only.

## Checks run (exact commands and outputs)

1. `shasum -a 256 <artifact>` →
   `c3c325611ccfdfacab87196de197141301ecab917a1f1a692b0db2d749baf19e` (matches ask).
2. `shasum -a 256 <corpus>/repositories/ernius/plutus-cardano-samples/3b5476e45725/src/MathBounty.hs` →
   `b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78` (matches ask).
3. Full read of `src/MathBounty.hs` (206 lines) and of the artifact (102 lines) — all
   source line references in artifact/companions checked against it.
4. `_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.karda`
   (from `/Users/angerman/Projects/zw3rk/cabol`) →
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `exit=1`.
   (Direct installed-binary run of the ask's named command; no dune/make invoked.)
5. Same command on `test/family/locked_fc01/family_vesting_claim.karda` → identical
   diagnostic, `exit=1`; fixture sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
   (matches style-guide pin).
6. `sed -n '920,924p;956,960p' PHASE8-DESIGN-ACTIONS.html` → line 922 =
   `result:userFunc[ctx`tx;typedDatum];`; lines 956-959 carry the PubKeyHash/POSIXTime
   typing sentences.
7. `grep -rn "MathBountyDatumV1"` over src/, test/, examples/ → only this unit's files
   (stand-in module, controller-owned). `grep -rln "VestingDatumV1"` over *.q/*.karda/*.ml
   → only the locked fixture. Convention cross-check: `ZkLoginDatumV1`/`IdentityDatumV1`/
   `SwapDatumV1` absent from src/ and test/; "resolved from the installed module set"
   phrasing present in CU-031/035/138/152/154/235 karda artifacts.
8. Precedent reads: CU-063 karda in full; greps in CU-013/CU-056/CU-084 karda (module
   convention, POSIXTime attestation, no-minting disposition).
9. Corpus row: `grep` in corpus catalogue tables →
   `contract_catalogue.csv:134` / `.jsonl:133` (CC-0133, Example collection, purpose Mixed,
   license column empty) and `repositories.csv:88` (RS-087).
10. Checkout license facts: `ls` of the pinned repo root (no LICENSE file present);
    `grep -in license plutus-cardano-samples.cabal` → line 8 `License: Apache-2.0`,
    line 9 `License-files: LICENSE`.
11. Artifact hygiene: `wc -l` (102), `grep '[^ -~]'` (none), `grep ' $'` (none),
    `tail -c 50 | od -c` (ends `…compiledValidator];\n`); vocabulary sweep for pre-lock /
    dossier-only forms (all clean).
12. Companion hashes for SHA256SUMS (shasum run on SOURCE.md, LIMITATIONS.md,
    VERIFICATION.md).

## What I did NOT check

- The four sibling-language artifacts of the unit (out of scope for this cell; their
  companions were read only where the ask directs unit-level reconciliation).
- Any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — read-only law; I read only the corpus catalogue tables and
  the unit's own files.
- The controller's process claims I cannot observe from the repo ("5/5 provenance_ok",
  per-lane re-verification) — the materially checkable facts (hashes, header values) all
  verify.
- Semantic equivalence by execution — no execution of corpus or artifact code is permitted;
  the artifact itself claims textual/structural fidelity only, so no semantic claim was
  audited or credited.
- Whether the installed module set will actually resolve `MathBountyDatumV1` at a future
  integration gate — controller-owned; not on disk at this commit, consistent with the
  fixture/convention, flagged here for the wave gate.
- `dune exec karda -- check` via dune itself — the ask forbids dune/make; I ran the exact
  installed-binary command the ask names (`_build/install/default/bin/karda check …`).
