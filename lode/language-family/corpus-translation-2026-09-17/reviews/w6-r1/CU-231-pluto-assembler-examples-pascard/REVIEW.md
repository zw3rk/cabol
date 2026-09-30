# Senior review — CU-231-pluto-assembler-examples × pascard (W6 round 1)

**Verdict: ACCEPT** (plain acceptance — the route parses this artifact clean; recorded
accepted per A12).
**a6_confirmed: true** — every form the artifact uses is authority-sanctioned
(PAS-17 shell 3, FC07-exact, with the accepted CU-032/CU-148 DO precedent), and
there is no parse failure to reproduce: I ran the mechanical gate myself and it
exits 0 with first diagnostic line `name: PlutoAssemblerExamples`, matching
VERIFICATION.md's record exactly. This artifact is **not**
accepted-pending-route; it is a sanctioned route-register artifact that parses
clean (the ask's converse warning — a clean parse may hide old-register forms —
was checked: every token traces to FC07 / CU-032 / CU-148, none to the
pre-lock register).
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction after the Kimi allowance was exhausted (CLAUDE.md).
Date 2026-09-30. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
Campaign plan T-21, W6 review round 1 (plan L-5: round 1 of ≤2).

**Zero findings in all six rubric classes.** Two non-blocking observations are
recorded in §7; neither is a rubric finding.

---

## 1. What was reviewed (hashes verified this session)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.pascard`
  — `shasum -a 256` → `df97ed2120c044af8b71319bd29bf380fe067c548482f45ebc85fa102e16cec0`,
  matches the ask's pinned value exactly.
- Source of record (read in full, 63 lines):
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Plutonomicon/pluto/e0b326370232/examples/contracts/sample/validator.pluto`
  — `shasum -a 256` → `98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74`,
  matches the corpus row CC-0231's expected hash exactly.
- Companions (controller-assembled, audited, none credited as proof):
  `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (hashes in SHA256SUMS).

Bias control honored: no translator self-report was requested or read; the
companions' claims were audited against the pinned repo bytes, not trusted.

## 2. Class 1 — Fidelity (blocking): PASS

The source's entire on-chain policy is one leg: the first validator argument
(`pkh`, bound at `validator.pluto:50`) must be a member of the transaction's
signatory list (`txInfoSignatories`, read at `:55` from TxInfo field 7, itself
decoded from the ScriptContext Constr's field 0 at `:53`), tested by the
fixed-point `hasElem` walk (`:28-36`); on miss the source traces
"beneficiary's sig missing" (`:58`) and fails via `Error ()` (`:60`). The
artifact renders exactly this leg as
`require Context.Tx.SignedBy(Context.Datum.beneficiary);` (`.pascard:88`) —
PAS-08's signer-membership form — and adds nothing the source lacks (the
header's "no validity-interval, value, output or mint constraint; none is
added" claim is true of the source by inspection).

Every element of the source is either traced or recorded:

| Source element | Disposition | Verified |
|---|---|---|
| signatory-membership policy `:50-61` | `require …SignedBy(Context.Datum.beneficiary)` `:88` | read both files |
| arg roles: pkh/datum, ignored redeemer, ctx | datum record + `redeemer _` `:84-86` | Haskell twin `Haskell.hs:22-29` binds `(unsafeFromBuiltinData -> pkh) _ ctx`; driver `Offchain.hs:47` locks `Datum (toBuiltinData beneficiary)`, `:61` spends with unit redeemer — the header's "the beneficiary key is therefore datum-carried in the source itself … a faithful carrier, not a parameter relocation" is correct against the pin (unlike CU-148, no relocation occurs here) |
| purpose | `purpose spending` `:83` | `Offchain.hs:61` `mustSpendScriptOutput` |
| 5 trace labels `:14,:15,:31,:33,:58` | dropped, recorded (PAS-07) | LIMITATIONS pascard § bullet 1; line numbers all correct in source |
| `Error ()` fail path `:60` | failed-require abort, recorded (PAS-15(4)) | LIMITATIONS bullet 2 |
| fix `:2`, null/head/tail `:11-15`, atIndex `:17-26` (incl. out-of-range `()` `:20-21`), hasElem `:28-36`, products/atProduct `:45-47` | subsumed machinery, recorded in header Mapping paragraph | read source; all cited line numbers correct |
| dead bindings compose `:3`, traceIfTrue `:7`, cons `:12`, nil `:13`, fst `:39`, snd `:40` | untranslated, recorded "grep-verified" | I re-ran the grep myself (§5) — each appears exactly once, at its definition |
| V1 field-7 signatory read `:55` | era note: V3 carries signatories at field 8; decode lives inside `SignedBy` | Phase 8 authority contains "signatories field 8 deeply" (see §5); `GUIDE.md:910` reads outputs as "the second field in 'TxInfo'" — consistent with the V1 layout the header claims |
| datum ABI: source locks bare `toBuiltinData beneficiary` | recorded as "not a wire-identical datum" | `Offchain.hs:47` verified; net-relation sentence conditions on the encoding ("given the corresponding datum encoding the accept sets are identical", `.pascard:74-78`) |
| malformed input behavior | both sides reject (source: `unsafeFromBuiltinData` pattern failure `Haskell.hs:24` + `UnConstrData`/`UnListData` plumbing; artifact: typed boundary) | `Haskell.hs:24` verified |

The `:49` signature-comment wrinkle — the file's own comment
`-- | () -> PubKeyHash -> ScriptContext -> ()` contradicts the lambda's binder
order `(\pkh _ ctx -> …)` at `:50` — is disclosed, not hidden: LIMITATIONS
states "The pluto file's own header comment contradicts its binder order; I
followed binder order plus both drivers", and the header's summary ("does not
fix the argument order; the repo's Haskell twin … does") is a fair reading of
a stale comment, with the twin (`Haskell.hs:22-29`) and both driver endpoints
(`Offchain.hs:47,61`) carrying the decision. No policy-bearing literal,
branch, or operator of the source is missing, altered, or inverted.

Note on the ask's W6 guidance: the ask's Marlowe-yaml framing ("the corpus
source is a Marlowe contract definition … or a compiler-artifact collection")
does not describe this row — CC-0231's source of record is an actual on-chain
validator (`validator.pluto`), so fidelity was judged directly against that
file and its same-commit drivers, which is the unit's declared subject.

## 3. Class 2 — Surface legality (blocking): PASS

The artifact is PAS-17 shell 3, token-for-token against its authorities:

| Artifact line | Form | Authority |
|---|---|---|
| `:81` `program PlutoAssemblerExamples;` | PascalCase from unit slug | PAS-01/PAS-14; FC07:1 |
| `:82` `plutus v3` (no semicolon) | FC07-exact era clause | FC07:2 (shell 3 is "FC07-exact"; the semicolon form is the locked fixture's, not mixed in) |
| `:83` `purpose spending` | | FC07:3, PAS-03 |
| `:84` `type BeneficiaryDatum record beneficiary:PaymentKeyHash` | single-line record, `PaymentKeyHash` | shell-3 DO CU-032:43 / CU-148:41; `PaymentKeyHash` evidenced FC01:4 + fixture |
| `:85` `params Context: ScriptContext of BeneficiaryDatum` | typed params | FC07:5 |
| `:86` `redeemer _` | unconstrained redeemer | FC07:6 |
| `:88` `require Context.Tx.SignedBy(Context.Datum.beneficiary);` | dotted route-register signer check | FC07:8 verbatim shape; PAS-08 |
| `:89-90` bare `accept`, `end.` | | PAS-07; FC07:9-10 |

No invented syntax, no `uses`/`var`/`as` locked-only forms spliced in, no
cross-language leakage (no Haskell/Aiken identifiers), no `reject(`, no
`if/then/else`, no loops, one `program` per file, no content after `end.`
(file is 90 lines). The clean parse is therefore not hiding old-register
forms — judged by sanction per the ask, and every token is sanctioned.

## 4. Class 3 — Idiomaticity (quality): PASS

The body is the canonical FC07/CU-148 signature-gate arrangement the style
guide itself pins as the DO for this policy shape; naming follows PAS-14
(PascalCase program/type, lowercase field) and the header's stated derivation
(program from the unit slug; `beneficiary` from the source's own vocabulary —
trace `:58` and the twin's `Haskell.hs:27` "beneficiary's signature missing",
both verified). This is maximally idiomatic for a single signer gate on this
surface; no rewrite suggestions.

## 5. Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <artifact> <validator.pluto>` →
   `df97ed2120c044af…e16cec0` / `98ce993ea539a6fe…6cf20b74` — both match the
   pins (artifact vs ask; source vs corpus row).
2. **Mechanical parse gate, the exact command the ask names:**
   `_build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-231-pluto-assembler-examples/CU-231-pluto-assembler-examples.pascard`
   → stdout `name: PlutoAssemblerExamples` / `params: [Context]` /
   `body: [require-cardano; accept]`, **EXIT=0**. Reproduces VERIFICATION.md's
   pascard record (exit 0, parsed-clean, first diagnostic
   `name: PlutoAssemblerExamples`) exactly. No `dune build`/`make` was needed
   or run; the binary was present.
3. Read `validator.pluto` in full (63 lines) and re-checked every
   header/LIMITATIONS line citation: `:2,3,7,11-15,17-26,20-21,28-36,39,40,
   45-47,49,50,53,54-55,58,60` — all accurate.
4. Read `Sample/Validator/Haskell.hs` (33 lines): `:22-29` signature/roles,
   `:24` unsafe decode, `:27` trace wording, `:32` `mkValidatorScript` with no
   parameter application — all as the header claims.
5. Read `Sample/Offchain.hs`: `:42-51` give, `:45-48` `Datum $
   PlutusTx.toBuiltinData beneficiary`, `:61` `mustSpendScriptOutput …
   Redeemer $ PlutusTx.toBuiltinData ()` — all as the header claims.
6. `awk` on `GUIDE.md` 908-912: `:910` reads "['TxOut'], the second field in
   'TxInfo'" — the header's citation is accurate.
7. Dead-binding grep in the pinned repo:
   `grep -n -E "compose|traceIfTrue|cons|nil|fst|snd" validator.pluto` →
   exactly `3,7,12,13,39,40`, one hit each (definition site only) — the
   "grep-verified … never referenced by the validator body" claim is true
   (`products` at `:45` uses the builtin `SndPair` directly, not the local
   `snd`).
8. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`: grep finds
   "signatories field 8 deeply; the other fourteen positions remain opaque
   Data" and `SignedBy(ctx.TxInfo, …)` — the V3-field-8 claim and the
   SignedBy sanction are the authority's own words.
9. Shell-3 precedent diff by eye: artifact `:81-90` vs
   `examples/family/contracts/FC07-gift-simple/pascard/port.pascard:1-10`,
   `CU-032….pascard:40-49`, `CU-148….pascard:38-47` — token-for-token modulo
   names/type-name, as detailed in §3.
10. Lane-id survey: `grep -h "^   lane:" examples/corpus-idiomatic/…/*/*.pascard
    | sort | uniq -c` — `w6-cu-231-pascard` matches every W6 pascard sibling
    (CU-169/175/232/233/234) and the whole accepted W3–W5 practice
    (`w<n>-cu-<num>-pascard`); only W2-era cells use the PAS-21(2) long
    spelling `wave-cu-<num>-pascard`.

## 6. Classes 4–6 — Honesty / License-provenance / Parse evidence: PASS

- **Honesty:** every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim I
  audited (§5 items 3-8, 10) is accurate, including the unflattering ones
  (datum ABI deviation, dropped traces, dead bindings, the `:49` comment
  contradiction, "parse not run by lane"). Nothing is overstated; the
  verification data is real (I reproduced it). The PAS-19 net-acceptance
  relation is stated in the artifact header (`.pascard:74-78`) and pointed to
  from the LIMITATIONS pascard section's closing line — a placement at least
  as strong as accepted precedent (grep: CU-148's accepted unit carries no
  "neither weaker nor stronger" sentence anywhere).
- **License/provenance:** header `(** *)` block carries all A1 fields —
  unit-id, corpus-row CC-0231, repo, pin, path, source sha256 (verified),
  license Apache-2.0 (matches the row; permissive, no GPL/AGPL issue),
  base-commit `2c2700dcc…` (matches the campaign pin), date 2026-09-30, lane,
  `reviewer: queued` — correct for a first-round artifact (PAS-21(1): the
  controller fills it only after ACCEPT; this cell has no earlier round).
  SOURCE.md's pascard section matches the artifact's actual content.
- **Parse evidence:** VERIFICATION.md records the gate (exit 0, parsed-clean,
  first diagnostic `name: PlutoAssemblerExamples`); I reproduced it verbatim
  (§5 item 2). No unlogged failures exist — there was no failure.

## 7. Non-blocking observations (not rubric findings)

1. **Lane-id spelling vs PAS-21(2).** PAS-21(2)'s canonical spelling is
   `wave-<unit-slug>-pascard`; the artifact uses `w6-cu-231-pascard`,
   consistent with every W6 sibling and all accepted W3–W5 artifacts, and the
   deviation is expressly recorded in LIMITATIONS ("follows the W6 sibling
   CU-169's `w6-cu-<n>-pascard` form rather than PAS-21(2)'s longer …
   spelling"). Per the review standard (deviation from accepted precedent
   without recorded justification is the finding), this follows precedent and
   records the justification — no finding. The controller may still wish to
   normalize the style-guide text to the de-facto campaign convention.
2. **PAS-19 sentence placement.** The net-acceptance relation lives in the
   artifact header with a PAS-19 citation, and the LIMITATIONS pascard section
   references it rather than restating the classification. This exceeds
   accepted precedent (CU-148) and satisfies the rule's substance; noting only
   so future lanes know both placements are seen and acceptable.

## 8. What I did NOT check

- The other four CU-231 language artifacts (`.cabol/.abas/.karda/.clog`) and
  their parse gates — separate review cells; their VERIFICATION.md rows are
  not mine to confirm.
- The controller's "5/5 provenance_ok" and W6-selection claims in SOURCE.md —
  controller-process assertions; the pascard-relevant provenance (source hash
  vs pin) I verified myself.
- `coverage.jsonl` / `review-log.jsonl` lane-id cross-reference — the campaign
  ledger files are not present under
  `lode/language-family/corpus-translation-2026-09-17/` in this tree (only
  HARNESS.md, WORK-ORDER-TEMPLATE.md, REVIEW-RUBRIC.md, STYLE-GUIDE.md at
  depth 1), so the ledger-vs-header lane-id match could not be checked.
- The exact `ToData` instance for `PubKeyHash` at the plutus pin (whether the
  bare-bytestring reading is wire-exact) — not locally checkable without
  building the corpus (forbidden); nothing in this cell's verdict hinges on it
  because the datum-ABI delta is recorded as a deviation either way and the
  net-relation sentence is conditioned on the encoding.
- Sibling-language agreement claims in the cardalog LIMITATIONS ("all four
  CU-231 siblings … agree") — controller reconciliation territory.
- No `dune build`/`make` was run (forbidden by the ask); none was needed —
  `_build/install/default/bin/pascard` was present and current enough to
  reproduce the recorded result exactly.
