# W7 round 1 senior review — CU-235-imperator-proof-of-contract-contracts × pascard

**VERDICT: REVISE** (one class-5 license/provenance finding with exact corrections;
classes 1 fidelity, 2 surface legality, 3 idiomaticity, 4 honesty, 6 parse evidence clean)

- **Unit:** CU-235-imperator-proof-of-concept-contracts (corpus row CC-0235, OpShin/imperator @ d9e7464b39f5cd9dec57b680ad29d1f57b31a8c2, `examples/validator/validator.pluto`)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.pascard`
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); W7 review round 1 (campaign plan T-21). Reviewer is not the author lane.
- **Date:** 2026-09-30 (campaign date per work order; session date 2026-10-02). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **a6_confirmed:** true — every form the artifact uses is authority-sanctioned (verified against FC07, PAS-17 shell 3, PAS-02/04/07/08/14, and accepted precedents CU-032/CU-148/CU-231), and there is no parse failure to reproduce (the artifact parses clean; the clean parse was reproduced and logged by me, below).

Dossier-path note (for the controller): the ask handed me the dossier path with a
`proof-of-contract-contracts` typo (same typo as its artifact path). All four sibling
W7-r1 CU-235 dossiers (adabasic/cabol/cardalog/karda) use the unit's real slug
`proof-of-concept-contracts-<language>`, so this review is written there. The empty
leftover directory `reviews/w7-r1/CU-235-imperator-proof-of-contract-contracts-cabol/`
(created 2026-10-02 17:22, no contents) is out of my write scope and untouched.

---

## 1. Class-by-class score

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity (blocking) | PASS | 12/12 structural source-trace checks pass; every dropped/re-encoded element recorded in LIMITATIONS.md (§3.1 below) |
| 2 Surface legality (blocking) | PASS | Line-for-line PAS-17 shell 3 (FC07-exact); every form sanctioned (§3.2) |
| 3 Idiomaticity (quality) | PASS | Identical arrangement to accepted CU-032/CU-148/CU-231 signature-gate artifacts; naming per PAS-14 (§3.3) |
| 4 Honesty (blocking) | PASS | Every testable claim audited and confirmed; no overstated fidelity, no missing limitation, verification data real and reproduced (§3.4) |
| 5 License/provenance (blocking) | **FINDING → REVISE** | Header line 31 + LIMITATIONS.md:31 mischaracterize `validator.addr` as a "script-address"; it is a payment-key testnet address (§2) |
| 6 Parse evidence (blocking) | PASS | VERIFICATION.md matches my own reproduction exactly: exit 0, `name: ImperatorProofOfConceptContracts` (§3.6) |

---

## 2. The finding (class 5) — with exact corrections

**F-1 (class 5, blocking): `validator.addr` is mischaracterized as a "script-address" in the artifact header and in the pascard LIMITATIONS section.**

Evidence of the defect:

- Artifact `CU-235-…-contracts.pascard:31` — "validator.plutus and a script-address
  validator.addr; a" (inside the purpose-inference parenthetical "… a spending
  validator (examples/validator ships a PlutusScriptV1 validator.plutus and a
  script-address validator.addr; a minting policy takes two on-chain arguments, this
  program takes three)").
- `LIMITATIONS.md:31` (pascard uncertainties paragraph) — "PlutusScriptV1
  validator.plutus and script-address validator.addr ship alongside".

Evidence of the fact (all reproduced by me this session):

1. Bech32 decode of `validator.addr` (`addr_test1wzkxdctgyzfc8a2mlwsrg969u6u2naces3j8qpd83qnmmfg099za7`,
   `repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.addr`,
   checksum verifies): 30 bytes total = header byte **0x70** + one 28-byte credential
   (`ac66e168209383f55bfba0341745e6b8a9f71984647005a78827bda500`). Header 0x70 is the
   testnet **payment-key** enterprise form; a script enterprise address carries the
   script flag bit (0x71). Command: `python3` bech32 decode (session transcript).
2. The credential is not the shipped script's hash under any standard convention:
   `blake2b224(bytes of validator.plutus cborHex)` = `0571c8c9…49bb`
   (raw-cbor convention), bytestring-wrapped `0x59+2B-len` = `fadaf472…42fa`,
   `0x5b+4B-len` = `6d4df727…da36` — none equals the address credential
   `ac66e168…bda5`. So `validator.addr` is not this validator's script address.
3. The sibling karda LIMITATIONS section (`LIMITATIONS.md:59`) records the correct
   reading: "validator.addr: addr_test1... **payment address**" — the correct
   characterization was available inside the same unit.

Materiality: the purpose=spending inference does **not** collapse without the addr
claim — its load-bearing leg is the 3-arg entry shape (`\s -> (\p0 p1 p2 -> …)` with
ctx third; a minting policy takes two on-chain arguments), corroborated by the
compiled `"type": "PlutusScriptV1"` script (verified, `validator.plutus`) and the
pinned term's own policy (verified, §3.1). The policy translation is unaffected. But
the phrase is wrong data inside the blocking provenance documents and fails
re-derivation by any later auditor, so it is a class-5 finding, not a note.

Exact corrections (fresh revise lane; header edit changes the artifact sha256 —
controller re-gates parse and re-hashes; keep the 12-key PAS-02 block intact):

1. `CU-235-…-contracts.pascard:31-32` — replace "… a PlutusScriptV1 validator.plutus
   and a script-address validator.addr; a minting policy takes two on-chain
   arguments, this program takes three)" with an accurate characterization, e.g.
   "… a PlutusScriptV1 validator.plutus and a payment testnet address
   validator.addr (header byte 0x70 — a payment-key address, not the script's
   address); a minting policy takes two on-chain arguments, this program takes
   three)" — or drop `validator.addr` from the parenthetical entirely, leaving the
   3-arg shape + PlutusScriptV1 script as the stated evidence.
2. `LIMITATIONS.md:31` (pascard uncertainties) — apply the same correction to
   "… PlutusScriptV1 validator.plutus and script-address validator.addr ship
   alongside …", matching the karda section's existing "payment address" wording.

Controller reconciliation note (not a per-cell pascard defect): the same
mischaracterization appears in the cabol section of `LIMITATIONS.md:14`
("validator.addr testnet script address" — inside the era-mapping bullet's purpose
context, `LIMITATIONS.md:18`) and the adabasic section `LIMITATIONS.md:45`
("validator.addr (spending script address)"); karda `LIMITATIONS.md:59` is correct.
The unit tells two stories about one file; reconcile at unit level.

---

## 3. Checks run (all executed this session; commands and outcomes)

### 3.0 Hash and provenance verification

- `shasum -a 256 <artifact>.pascard` → `ce9fd9d9023cde92802a14b92d3c85a3e93bff1d3f073e641a48c7283aa638dc` — **matches** the ask's pinned artifact hash. PASS.
- `shasum -a 256 <corpus>/repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.pluto` → `177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073` — **matches** the ask's and the header's `source-sha256`. PASS.
- Corpus catalogue row (read-only): `catalogue/tables/contract_catalogue.jsonl:235` — CC-0235, Imperator, "Imperator proof-of-contract contracts", Example collection, Primary URL github.com/OpShin/imperator. Matches header `corpus-row`/`source-repo`. PASS.
- Ledger cross-checks (read-only): `corpus-idiomatic/cardano-2026-08-29/units.jsonl:156` (license `unknown`; source repo/commit/path/sha256 identical to header; "PROMOTED 2026-09-23: explicit user license decision … translation proceeds with full provenance headers"); `coverage.jsonl:762` (lane `w7-cu-0235-pascard`, parse_exit 0 / parsed-clean / `name: ImperatorProofOfConceptContracts`, state `authored-pending-review`, reviewer `queued (W7 r1)`); `waves/W7-makeup-selection.md:62` (row 235 "promoted 2026-09-23"). Header keys `lane`, `base-commit`, `date`, `license`, `reviewer` all consistent. PASS.

### 3.1 Class 1 — Fidelity: source traced in full

Read in full: `validator.pluto` (one-line term; hex identifiers decoded by me:
`0x6d61696e`="main", `0x76616c69645f73696773`="valid_sigs", `0x736967`="sig",
`0x706b68`="pkh", `0x74785f73696773`="tx_sigs", `0x74785f696e666f`="tx_info",
`0x637478`="ctx", `0x5f`="_") and its readable twin `validator.imp:1-17`
(`main := function(pkh, _, ctx)`; `tx_info := fields(ctx)[0]`; `tx_sigs := fields(tx_info)[7]`;
traces "found sigs"/"checking sig"/"sig valid"; `valid_sigs := 0` fold with `+1` per
`=d`-equal sig; `if(valid_sigs <i 1){ trace("beneficiary sig missing"); error(); }`).

Structural spot-checks of the pinned pluto term (scripted substring checks, 12/12 PASS):
3-param lambda `p0 p1 p2` (datum/redeemer/ctx); ctx read via `SndPair(UnConstrData(…))` walk
at index 0; tx_info walk at index 7; `UnListData tx_sigs`; membership compare `==d` against
`pkh`; threshold `valid_sigs <i 1`; counter increment `+i 1`; trace literals "beneficiary
sig missing", "found sigs", "checking sig", "sig valid"; "OOB" error arm; "VNI" error arm;
name dispatch `==b 0x6d61696e`. Every header description of the source is accurate.

Fidelity mapping audit — every policy-bearing element is traced or recorded:

- Membership-of-datum-key-in-signatories → `require Context.Tx.SignedBy(Context.Datum.beneficiary);`
  (`.pascard:82`). `count >= 1` ⇔ membership for a fixed key: recorded (`LIMITATIONS.md:25`,
  PAS-09/PAS-15(6) no loops). PASS.
- Redeemer ignored (`_`, compiled `0x5f`) → `redeemer _` (`.pascard:80`). PASS.
- Indexed V1 reads (ctx[0], tx_info[7]) → inside `SignedBy`'s checked decode; era delta
  V1 field 7 → V3 field 8 stated and authority-confirmed (§3.2). Recorded
  (`LIMITATIONS.md:26-27`). PASS.
- Error fail path → failed `require` abort (PAS-15(4), no reject statement). Recorded. PASS.
- Trace labels dropped (PAS-07), "main"/"VNI" dispatch dropped as compiler machinery,
  "OOB" arm rendered as checked decode — all recorded (`LIMITATIONS.md:23-24`,
  header `.pascard:53-58`). PASS.
- Datum ABI delta (source: bare key-hash Data as the whole datum; artifact: one-field
  record `BeneficiaryDatum`) — recorded as "not a wire-identical datum"
  (`.pascard:60-66`, `LIMITATIONS.md:22`); fail-closed on malformed shapes on both sides. PASS.
- No source constraint omitted or added: the source has no validity/value/output/mint
  constraint; the artifact adds none (single require + accept). PASS.
- Net acceptance relation per PAS-19 stated in header (`.pascard:68-72`) and LIMITATIONS
  (`LIMITATIONS.md:28`), correctly scoped "given the corresponding datum encoding" —
  same formulation as the accepted CU-231 precedent. PASS.
- Purpose preserved (A9): spending. The pinned term is purpose-agnostic; the inference
  (3-arg shape with ctx third; minting takes 2 args; compiled PlutusScriptV1 script)
  is sound and is disclosed with its evidentiary basis and residual uncertainty
  (`LIMITATIONS.md:31`). PASS (one supporting detail wrong — see F-1).

### 3.2 Class 2 — Surface legality: every form sanctioned

Artifact body (`.pascard:75-84`) checked form-by-form against the two sanctioned
registers and the style guide:

- `program ImperatorProofOfConceptContracts;` — PAS-01/PAS-14 (PascalCase from unit slug). Sanctioned.
- `plutus v3` (no semicolon) — exact FC07 form (`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:2`). Sanctioned.
- `purpose spending` — FC07:3; source is a spending validator (purpose preserved). Sanctioned.
- `type BeneficiaryDatum record beneficiary:PaymentKeyHash` — single-line record per PAS-17 shell 3; `PaymentKeyHash` is an evidenced field type (PAS-04; FC01 claim example `examples/family/contracts/FC01-vesting/pascard/claim.pascard:4`); identical shape in accepted CU-032 `.pascard:43`, CU-148 `.pascard:41`, CU-231 `.pascard:84`. Sanctioned.
- `params Context: ScriptContext of BeneficiaryDatum` — FC07:5; CU-032:44 / CU-148:42 / CU-231:85. Sanctioned.
- `redeemer _` — FC07:6; CU-032:45 / CU-148:43 / CU-231:86. Sanctioned.
- `begin` / `require Context.Tx.SignedBy(Context.Datum.beneficiary);` / bare `accept` / `end.` — FC07:7-10 verbatim shape; PAS-08 route-register signer gate; PAS-07 punctuation (require ends `;`, final bare `accept`). Sanctioned.
- Leading `(** … *)` header with the 12-key A1 block in canonical order then prose — PAS-02; same arrangement as accepted CU-231 `.pascard:1-79`; VERIFICATION.md:23-26 records the controller's comment-position standardization (key block moved to top, values verified against units.jsonl). Sanctioned.

No invented syntax, no cross-language leakage (no Aiken/PlutusTx/Haskell forms), no
unsanctioned module names, no dossier-only forms (PAS-15 list respected: no loops,
no if/then/else, no reject, no `and`/`or`, no PosixTime). Era-claim check: the header's
"V3 TxInfo carries signatories at field 8" is confirmed by the Phase 8 authority
(`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html:224-225`
"Within TxInfo they decode validity field 7 and signatories field 8 deeply", `:361`
"`Signers` is TxInfo field 8", `:540` "TxInfo has sixteen fields", `:1211`). PASS.

Route note (per the ask's A6 law, judged by sanction, not route acceptance): the
artifact is entirely route-register (shell 3 is FC07-exact; FC07 is one of the 12
canonical route-register examples), so a clean parse at the base commit is the
expected outcome per the style-guide parse-gate note — no old-register suspicion arises.

### 3.3 Class 3 — Idiomaticity

The artifact's code body is line-for-line the campaign's signature-gate arrangement:
FC07 exact, and identical modulo names to the accepted CU-032/CU-148/CU-231
precedents (read side-by-side this session). Program name derived from the unit slug
in PascalCase (PAS-14); PascalCase type, lowercase field `beneficiary`; single
`require` guard + bare `accept` (PAS-07). No deviation from any accepted precedent.
No findings.

### 3.4 Class 4 — Honesty

Every testable claim in the pascard sections of SOURCE.md / LIMITATIONS.md and in the
artifact header was audited:

- "Provenance verified by lane" (SOURCE.md:28) — independently confirmed by my own shasum of source and artifact (§3.0). True.
- Source description quotes (header `.pascard:20-26`, `LIMITATIONS.md:25-27`) — verified against `validator.imp:1-17` and the pluto term itself (§3.1), including all four trace literals verbatim. True.
- "README:65-79 shows main's params bind runtime args directly" (`LIMITATIONS.md:31`) — verified: README.md:60-79 shows `imperator.py compile examples/showcase.imp` → pluto with `p0` binding, and `pluto run showcase.pluto 5` → 30 (main's `b` = 5). True.
- "the compiled script is PlutusScriptV1" — verified (`validator.plutus` `"type": "PlutusScriptV1"`). True.
- "unlike CU-231, the repo has no off-chain driver fixing the datum position" — verified: `find repositories/OpShin/imperator/d9e7464b39f5/examples -type f` shows only fibonacci/showcase `.imp` examples and the validator triple (`.addr/.imp/.pluto/.plutus`); no offchain driver anywhere in the tree. True.
- License disclosure: header `license: unknown` is the corpus record verbatim (units.jsonl:156 `license = unknown`; repo `.corpus-provenance.json` `license_files: []`; catalogue row has no license); the W7 user-ruling promotion is disclosed (`LIMITATIONS.md:31`) and matches units.jsonl's PROMOTED note and `waves/W7-makeup-selection.md:62`. Per the ask, the underlying license question was settled by the user; the disclosure is honest and never upgrades the license. True.
- Parse-gate record (VERIFICATION.md pascard entry) — reproduced exactly (§3.6). Not fabricated.
- `reviewer: queued` — correct for a first-round artifact per the ask (this artifact has been through no earlier review round; coverage row shows `queued (W7 r1)`). True.

The single inaccuracy found (F-1, `validator.addr` characterization) is an
evidence-characterization slip in the purpose-inference prose, not an overstated
fidelity claim, a missing limitation, or fake verification data — graded class 5,
not class 4. Honesty class PASS.

### 3.5 Cross-consistency with prior-wave accepted artifacts

Accepted precedent CU-231 (W6, read this session) uses the identical shell-3 body,
identical `BeneficiaryDatum`/`beneficiary` naming, identical header structure
(key block first), identical net-relation scoping, and identical treatment of the
datum-ABI and era deltas. CU-148 (pilot) and CU-032 (pilot) corroborate the shell.
No unexplained deviation from campaign conventions.

### 3.6 Class 6 — Parse evidence

VERIFICATION.md pascard entry (lines 18-26) records: command `dune exec pascard -- parse <artifact>` via `_build/install/default/bin/pascard` (snapshot copy), exit 0, parsed-clean, first diagnostic `name: ImperatorProofOfConceptContracts`, plus the controller r1 gate note about the comment-position edit.

My reproduction, run from `/Users/angerman/Projects/zw3rk/cabol` exactly as the ask directs:

```
$ _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.pascard
name: ImperatorProofOfConceptContracts
params: [Context]
body: [require-cardano; accept]
EXIT=0
```

Exit 0 and first diagnostic line match VERIFICATION.md and coverage.jsonl:762 exactly. PASS. (No parse failure exists to log; A6's failure-reproduction clause is vacuously satisfied.)

---

## 4. What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); I used the existing `_build/install/default/bin/pascard` binary, which was present and current for this gate.
- I did not execute any corpus code (campaign law): the pluto term was analyzed as text only, never run through a Pluto/UPLC interpreter.
- I did not read, request, or reconstruct the translator's self-report (bias control, plan §9); SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims, none credited as proof.
- I did not review the other four language cells of this unit (out of scope); their LIMITATIONS sections were consulted only where the pascard header's claims overlap (the `validator.addr` characterization and unit posture).
- I did not independently re-derive the Plutus V1 TxInfo field-7 layout from an external Plutus source; the claim is grounded in the pinned source's own semantics (`validator.imp:3` names `fields(tx_info)[7]` as the sig list and iterates it against `pkh`), which is sufficient.
- I did not verify the karda sibling SHA256SUMS anomaly seen incidentally: it references the non-existent `CU-235-imperator-proof-of-contract-contracts/…` (typo) paths for its hashed files. Out of my scope; noted for the controller only.
- I did not amend any campaign ledger, artifact, or companion (write law respected; my only writes are this REVIEW.md and SHA256SUMS in this dossier).

## 5. Verdict

**REVISE.** One blocking class-5 finding (F-1) with exact corrections in §2; the
corrections are textual (header line 31-32 and LIMITATIONS.md:31) and do not touch
policy, surface forms, or the parse gate. Everything else — fidelity, surface
legality, idiomaticity, honesty, parse evidence — is clean and reproduced. With F-1
corrected on a fresh revise lane, this artifact is an ACCEPT candidate (parsed-clean,
a6_confirmed, no accepted-pending-route posture needed).
