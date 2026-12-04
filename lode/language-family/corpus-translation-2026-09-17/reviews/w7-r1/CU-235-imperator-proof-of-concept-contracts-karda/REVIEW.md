# REVIEW — CU-235-imperator-proof-of-contract-contracts x karda (W7 round 1)

- **VERDICT: ACCEPT** (recordable as accepted-pending-route: a6_confirmed = true and the
  route rejects the locked surface — reproduced below, matching VERIFICATION.md exactly).
  Zero blocking findings in all six rubric classes, zero class-3 findings; three
  non-blocking observations recorded for the controller/integration gate (O-1, O-2, O-3).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md), 2026-09-30.
  W7 review round 1 (campaign plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-contract-contracts.karda`
  (93 lines, 4679 bytes; ASCII, LF endings, 0 CR, 0 tab characters, single trailing
  newline; sha256 `5c15dd8dca8825d7da909295328954df22437ea00eb6ab6aa2e2e0fd14a24951` —
  my own `shasum -a 256`, matches the ask's pin and coverage.jsonl line 764).
- **Source of record:** OpShin/imperator @ d9e7464b39f5cd9dec57b680ad29d1f57b31a8c2,
  `examples/validator/validator.pluto` (1 line, 1858 bytes, read IN FULL this session;
  sha256 `177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073` — my own
  `shasum -a 256`, matches the ask's and units.jsonl's pin). Sibling evidence re-verified
  this session (read only, never executed): `validator.imp`
  (`2725ec92f419db3a790cab21d0e92c47d3eb063287c0d23b3d0798cc44768609`), `validator.plutus`
  (`c35c780791332936650e9c1e9f2824dec7cef7e073e7ce9438cc3bc853277791`, opens with
  `{"type": "PlutusScriptV1", …}`), `validator.addr`
  (`ce807c31eb715527a58ce79886af53fbb52e20dba2bf8b3cc282b56b61f228a4`,
  `addr_test1wzkxdctgyzfc8a2mlwsrg969u6u2naces3j8qpd83qnmmfg099za7`), repo
  `.corpus-provenance.json` (`46526722…117c`, `license_files: []`).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes). Bias control observed: the translator's self-report was never requested or
  reconstructed; the controller-assembled SOURCE.md/LIMITATIONS.md were audited against
  reality and credited as proof of nothing — every credited fact below was re-established
  by my own reads/runs.
- **W7 framing note:** per `waves/W7-makeup-selection.md` (line 62 and the law block),
  CU-235 is one of the 12 license-promoted rows (promoted 2026-09-23, user directive
  "all"); units.jsonl line 156 records `license: "unknown"` with the promotion reason.
  Per the ask, the license question itself is settled (user ruling 2026-09-30) — the
  DISCLOSURE is what is judged here.

## Source policy, established independently

The pinned `validator.pluto` is a single-line compiled Pluto term. Hand-decoded (names
hex-decoded this session: `0x6d61696e`="main", `0x76616c69645f73696773`="valid_sigs",
`0x736967`="sig", `0x706b68`="pkh", `0x74785f73696773`="tx_sigs", `0x74785f696e666f`
="tx_info", `0x637478`="ctx", `0x5f`="_"), its policy is exactly what the readable twin
`validator.imp` (same pinned commit, read in full) spells:

1. entry-name dispatch: `x ==b "main"` else `Trace "VNI"; Error ()`;
2. three-argument ABI `p0 p1 p2` bound to names `pkh`, `_`, `ctx` (`_` never read in the
   body);
3. `tx_info := fields(ctx)[0]` and `tx_sigs := fields(tx_info)[7]` via generated
   index-at walks that trace "OOB" and error on out-of-bounds;
4. a fold over the signatory list (`Trace "found sigs"` before init `valid_sigs := 0`,
   `Trace "checking sig"` per element, `sig ==d pkh` match with `Trace "sig valid"` and
   `valid_sigs +i 1`);
5. `if valid_sigs <i 1 then Trace "beneficiary sig missing"; Error () else ()`.

So the whole policy is one beneficiary-signature membership gate with the beneficiary
key travelling in the first ABI argument (spending-datum position), compared by raw data
equality. Purpose `spending` is inference, honestly grounded: 3-arg entry with ctx last
+ `PlutusScriptV1` + a script payment address (`validator.plutus`/`validator.addr`) —
and LIMITATIONS.md says exactly this, claiming no declaration that is not there.

## Six-class scoring

### 1. Fidelity (blocking) — PASS

Every policy-bearing element traces to the artifact or is recorded:

- Signature gate (source items 4–5): `require["beneficiary sig missing";(datum`pkh) in
  tx`signatories];` (.karda:81) — failure literal verbatim from the source's
  `"beneficiary sig missing"`; `valid_sigs >= 1` ⇔ at-least-one-occurrence ⇔ membership,
  so the acceptance predicate is unchanged (count degeneration recorded, LIMITATIONS.md
  karda bullet 3).
- Boundary walk (item 3): the raw `UnConstrData`/`SndPair`/index-7 walk with its
  generated "OOB" error maps to the checked `tx`signatories` view — combinator-owned
  boundary work per LD-K3 ("claimLogic has no raw boundary operations… owns context
  decoding", PHASE8 verified this session); recorded in LIMITATIONS bullet 6, with the
  V1 field-7 index stated in the header (.karda:23-24).
- Entry gate (item 1): `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
  (.karda:93) — KRD-05 explicit entry selection; the "VNI" arm is compiler harness,
  recorded (LIMITATIONS bullet 4).
- Redeemer (item 2, `_` never read): `[tx;datum]` ABI carries no redeemer; recorded
  (LIMITATIONS bullet 5).
- `return ()` → `1b` with the combinator's Boolean-to-Unit conversion (authority:
  "require … returns ledger Unit on true", verified this session); header states it
  (.karda:31-33).
- Datum channel deviation (KRD-19(3)): source carries `pkh` as bare Data compared with
  `==d`; artifact requires a Just record datum `BeneficiaryDatum` (tag 0, single
  PubKeyHash field `pkh`). Recorded prominently in the header (.karda:46-57) and
  LIMITATIONS bullet 2 as an instance/trust-model change with the correct direction
  (strictly stronger on the datum channel).
- Traces "found sigs"/"checking sig"/"sig valid" dropped: capability gap recorded
  (KRD-15 frozen extension list), LIMITATIONS bullet 1.
- Net acceptance relation stated (KRD-17): "identical to the source on the signature
  predicate and strictly stronger on the datum channel" (.karda:63-70, LIMITATIONS
  bullet 8) — I checked the direction: the record-shape requirement is a genuine
  strengthening; on well-formed inputs the signature predicates coincide (raw `==d`
  over well-formed key-hash Data ⇔ decoded membership; on malformed elements the
  element-validating membership is stricter, the fail-closed direction).
- Purpose never swapped: spending is both the expressible purpose (KRD-15(2): only
  `spendingValidator` has a locked contract) and the evidence-backed one, disclosed as
  an inference with its sibling evidence named (LIMITATIONS karda uncertainties).

No missing, altered, or inverted policy literal, branch, operator, or state transition.

### 2. Surface legality (blocking) — PASS

Every form in the artifact is a line-for-line instance of the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda`:

| Artifact | Fixture | Sanction |
|---|---|---|
| `/ key: value` header, one per line (.karda:1-12) | fixture:1 | KRD-02 |
| `imports:`PlutusV3`BeneficiaryDatumV1;` (.karda:72) | fixture:2 `imports:`PlutusV3`VestingDatumV1;` | KRD-03(1)/KRD-14 |
| `beneficiarySigLogic:{[tx;datum] … 1b };` (.karda:76-83) | fixture:3-7 | KRD-03(2)/KRD-07 |
| `require["msg";(datum`pkh) in tx`signatories];` (.karda:81) | fixture:4 (verbatim idiom) | KRD-06/KRD-07/KRD-10 |
| `PlutusV3.spendingValidator[BeneficiaryDatumV1.BeneficiaryDatum; beneficiarySigLogic];` (.karda:87-90) | fixture:10-13 | KRD-03(3), LD-K3 call-site purpose |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (.karda:93) | fixture:16 | KRD-05 |

Phase 8 authority strings verified in the HTML this session: membership "traverses the
complete decoded signatory list with its runtime length and no numeric cap. Every
element is validated before the membership result is used"; "require accepts one scalar
Boolean, aborts on false, preserves statement order, and returns ledger Unit on true";
"Capitalization alone never creates a type"; the deliberate extension set
"module, top-level imports:, constrType, checked cast, and exportValidator… with fixed
grammar and types"; the combinator wrapper "requires Just tag 0 with exactly one field
and casts that payload with the supplied datum type" (the required-Just datum the
header relies on). No invented syntax; no pre-lock vocabulary (no `%` comments, no
`plutus: v3`/`ctx: ScriptContext` preamble, no `$` narrowing, no `on Tag:` dispatch —
contrast-checked against `FC07-gift-simple/karda/port.karda:1-7`, KRD-01); no
cross-language leakage; no embedded UPLC or pseudo-import beyond the module form the
fixture itself uses. The `BeneficiaryDatumV1` stand-in datum module is the exact
convention ACCEPTed in W6 for CU-231 (same module name, single PubKeyHash field renamed
to this source's own `pkh` vocabulary — see `CU-231-…karda:77-111,126` and its W6
review verdict ACCEPT, checked this session), so this is precedent-consistent, and it is
disclosed as a stand-in (LIMITATIONS bullet 7).

### 3. Idiomaticity (quality) — PASS

The artifact models the whole file on the locked fixture's shape (banner → imports →
policy lambda → combinator → export), which is what KRD-01 demands. Naming is
lowerCamelCase (`beneficiarySigLogic`, `compiledValidator`, KRD-11); the guard ends `1b`
(KRD-07); the membership operand is parenthesized left of `in` exactly as fixture:4
(KRD-06); no identity literal is fabricated (KRD-12 — the key travels in the datum); the
datum type comes from an imported module, not an inline declaration (KRD-14). The one
stylistic choice — membership instead of reproducing the generated counting fold — is
the sanctioned single-signer idiom (KRD-10; fixture:4), and counting to a threshold of 1
would be the surrogate-threshold shape KRD-10 warns about; the degeneration is recorded
in LIMITATIONS bullet 3. No non-idiomatic-but-legal construct found.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md and the karda section of LIMITATIONS.md was audited:

- Both sha256 pins re-hashed by me and matched (see header block above).
- "validator.plutus types it PlutusScriptV1 and validator.addr derives a test payment
  address" (.karda:18-19) — verified: `{"type": "PlutusScriptV1"` and `addr_test1wzk…`.
- The header's structural description of the compiled term (name gate, tx_info/tx_sigs
  extraction at index 7, counting fold, `<i 1` rejection, `()` return, `_` never read) —
  verified against my own decode of validator.pluto and the full validator.imp.
- "resolved from the installed module set like the fixture's VestingDatumV1" (.karda:52)
  — the CU-231-accepted phrasing; the material disclosure ("stand-in … not declared
  in-artifact", LIMITATIONS bullet 7) is accurate (see O-3 for a phrasing note).
- Lane claims: "Syntax check not run (forbidden; controller verifies)" — consistent with
  campaign law, and the controller's gate IS recorded in VERIFICATION.md and coverage.jsonl
  (exit 1, diagnostic) and reproduced by me. "reviewer: queued; never self-accepted" —
  the header still reads `queued`, correct for round 1.
- No overstated fidelity anywhere: the artifact claims "strictly stronger on the datum
  channel" rather than equivalence, and spells out both acceptance sets
  (.karda:66-70). No fabricated verification data: VERIFICATION.md's karda diagnostic
  matches my own run character-for-character.

### 5. License/provenance (blocking) — PASS

All twelve header keys present and cross-checked: unit-id, corpus-row CC-0235, repo
OpShin/imperator, commit d9e7464…, path examples/validator/validator.pluto, source
sha256, license `unknown`, purpose `spending`, base-commit 2c2700d…, date 2026-09-30,
lane `w7-cu-0235-karda`, reviewer `queued`. Against units.jsonl line 156 (license
"unknown", same repo/commit/path/sha, W7 promotion record), corpus catalogue row CC-0235
(`contract_catalogue.jsonl:235`: Imperator, Example collection, repo URL matches), and
coverage.jsonl line 764 (same artifact sha256, same lane id). The license is recorded
verbatim as "unknown" — never upgraded or invented — and the promotion context is
disclosed in LIMITATIONS (karda uncertainties) and corroborated by the pinned tree's
`.corpus-provenance.json` `license_files: []`. The ask's reviewer-field law is met
(`queued`, no earlier round on this artifact). No GPL/AGPL hygiene issue arises
(empty license record, user-ruled promotion). SOURCE.md's "Provenance verified by lane:
yes" is true (I re-verified the hash myself).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (karda section) records command (`dune exec karda -- check <artifact>`,
executed via the `_build/install/default/bin/karda` snapshot), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line. I reproduced the gate with the
exact command the ask names, from the repo root:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-contract-contracts.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

— exit and diagnostic identical to VERIFICATION.md and to coverage.jsonl line 764.
Control run on the locked fixture itself, same binary:
`karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1 with the
byte-identical diagnostic, confirming the pre-lock route baseline (the route rejects the
locked surface itself; style-guide Verification note). The rejection is therefore route
evidence, not a defect of the artifact.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned —
each form is a line-for-line instance of the locked fixture, further backed by the Phase
8 authority strings and KRD rules verified above (including the KRD-14 module form and
the CU-231 W6 accepted precedent for the `BeneficiaryDatumV1` stand-in). (b) The parse
failure is reproduced and logged (my run above; VERIFICATION.md; coverage.jsonl). Per
the rubric §5 and the ask's verdict law, the artifact is recordable
**accepted-pending-route**.

## Non-blocking observations (for the controller / integration gate)

- **O-1 (factual error in a sibling-language section of LIMITATIONS.md).** The cabol
  section (LIMITATIONS.md:18) claims "W7 sibling CU-231 used a `wave-cu-...` spelling".
  False: CU-231's lane is `w6-cu-231-karda` (coverage.jsonl; CU-231 .karda:11), and it
  is a W6 row, not W7. The karda section under review makes no such claim; this is a
  controller-assembled companion note for another cell — reconciliation item, not a
  karda-cell defect.
- **O-2 (cross-language reconciliation symmetry only).** The karda LIMITATIONS carry no
  explicit "era uplift" bullet (pascard/adabasic sections have one). On karda's locked
  surface there is no era keyword to diverge (KRD-01 forbids the `plutus: v3` preamble);
  the era travels in the `PlutusV3` adapter import, and the header does record the V1
  field-7 → `tx`signatories` mapping (.karda:22-24, LIMITATIONS bullet 6). Nothing
  material is missing; note kept for unit-level posture reconciliation per the ask.
- **O-3 (phrasing precision, precedent-inherited).** "resolved from the installed module
  set" (.karda:52, LIMITATIONS bullet 7) overstates the current route state — compiling
  the actual PlutusV3 adapter and VestingDatumV1 module sources is a Phase 8 action
  item, and no module set ships in `src/karda` today (grep this session). The identical
  phrasing was ACCEPTed in W6 CU-231 and the material fact (stand-in module, record
  shape, trust-model change) is accurately disclosed; no action required beyond the
  integration gate's eventual module-resolution check.

## Checks run (all this session, from the repo root)

1. `shasum -a 256` of the pinned corpus source and the artifact (both match the ask and
   the ledgers), plus all files in SHA256SUMS.
2. Full read + hand-decode of `validator.pluto` (hex name table, dispatch, index walks,
   counting fold, `<i 1` gate, traces, OOB/VNI arms); full read of `validator.imp`.
3. Read `validator.plutus` head (`"type": "PlutusScriptV1"`), `validator.addr`
   (`addr_test1wzk…`), `.corpus-provenance.json` (`license_files: []`).
4. Read corpus catalogue row CC-0235 (`catalogue/tables/contract_catalogue.jsonl:235`).
5. Read campaign records (read-only): units.jsonl:156, coverage.jsonl:761-765,
   waves/W7-makeup-selection.md.
6. Parse gate: `_build/install/default/bin/karda check <artifact>` (ask's exact command)
   → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`;
   control on the locked fixture → exit 1, identical diagnostic.
7. Phase 8 authority string verification in PHASE8-DESIGN-ACTIONS.html (membership,
   require, boundary ownership, capitalization, extension list, required-Just wrapper).
8. Style authorities read: sections/karda.md in full, locked fixture in full, FC03
   count-idiom and FC07 pre-lock contrast spot-checks; CU-231 W6 karda artifact + its
   accepted review verdict read for precedent consistency.
9. Artifact hygiene: 93 lines / 4679 bytes, ASCII, LF, 0 CR, 0 tabs, trailing newline.

## What I did NOT check

- No `dune build` / `make` (forbidden by the ask). The `karda` binary at
  `_build/install/default/bin/karda` (symlink, dated Sep 30) was pre-existing and used
  as-is; its behavior matches the campaign's recorded baseline on the fixture control,
  so no staleness finding arises — but I did not rebuild it.
- Did not execute any corpus code (`validator.pluto`/`validator.imp` read only).
- Did not review the four sibling-language artifacts of this unit (cabol, pascard,
  adabasic, cardalog) — out of scope for this cell; their LIMITATIONS sections were
  read only for unit-level context (O-1/O-2).
- Did not verify that validator.plutus's cborHex compiles to validator.pluto (not
  needed: the pinned .pluto is the artifact of record and the .imp twin is the readable
  ground truth; neither was executed).
- Did not re-adjudicate the underlying license ruling (user-settled 2026-09-30 per the
  ask; only the disclosure was judged).
- Did not open every FC00–FC07 karda file; the artifact uses only fixture-sanctioned
  forms, and the two examples the choice hinged on (FC03 count idiom, FC07 pre-lock
  contrast) were read directly.
