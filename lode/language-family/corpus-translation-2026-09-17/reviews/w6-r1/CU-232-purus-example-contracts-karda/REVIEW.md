# Senior review — CU-232-purus-example-contracts × karda (W6, round 1)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true — every locked-surface
form used is authority-sanctioned and the pre-lock route's parse rejection was
reproduced and logged by this reviewer).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Round: W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.karda`
- Corpus source of record: `repositories/mlabs-haskell/purus/f4d50126eccc/tests/purus/passing/CoreFn/Validator/Validator.purs` (CC-0232)

## 0. Provenance verification (run by this reviewer)

- `shasum -a 256` on the artifact → `983448121ea5a8e061714c1ad2ef027edaa55549ff1c2d2b55e0b368adf10045` — matches the pinned hash in the ask exactly.
- `shasum -a 256` on the corpus source file → `c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d` — matches the row's expected sha256.
- Catalogue row `CC-0232` (`corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl:232`) confirms: repo `mlabs-haskell/purus`, commit `f4d50126ecccb92cf4d939f0c0a18dc5294c4692`, path `tests/purus/passing/CoreFn/Validator/Validator.purs`, license `BSD-3-Clause`, category Example collection, wave W6, unit `CU-232-purus-example-contracts` — all as the artifact header states.
- The source file was read in full (54 lines; the whole active policy is lines 39–53, the rest is commented-out scaffolding at :6-38 and module plumbing at :1-3).

## 1. Fidelity (blocking) — PASS

Source policy (`Validator.purs`): `validate` admits a spend iff the transaction's
signatory list contains the module-constant key `PubKeyHash (Builtin.encodeUtf8
"woop")` (:50-53), via `equalsPKH` payload equality (:39-40) and `anyList` over the
deserialized context's signatories (:42-48); datum and redeemer ignored (`_ _`, :42).

Every policy-bearing element is traced or recorded:

- Signatory-membership leg → `require["unauthorized";(datum`owner) in tx`signatories];`
  (artifact :101). Membership subsumes both `equalsPKH` (typed payload equality) and
  `anyList`; the subsumption claim cites the right authority ("Membership traverses
  the complete decoded signatory list with its runtime length and no numeric cap",
  PHASE8-DESIGN-ACTIONS.html — verified by this reviewer at the cited region
  ~969-971), and is recorded in the header (:39-43) and LIMITATIONS (:46).
- Context deserialize/destructuring chain (:45-48) → owned by the
  `spendingValidator` combinator boundary per KRD-04; authority verified
  ("The imported combinator … owns context decoding, required-datum handling, and
  final Boolean-to-Unit conversion", ~893-902). Recorded (header :36-39).
- The pinned key: relocated to the datum `owner` field per the KRD-19(3) default for
  validator parameters with no locked construct. The frozen-extension-list claim
  (~1267-1269: "Freeze `module`, top-level `imports:` … `spendingValidator`, and
  `exportValidator` contracts") and the identity-literal open-decision claim
  (~190-192 and ~1280-1281) were both verified in the authority HTML. No key
  fabricated: `printf 'woop' | xxd` → `776f 6f70` (4 bytes), and the authority does
  define `PubKeyHash` as "the family's exact 28-byte payment-key hash type"
  (~956-958) — so the 4-byte stand-in cannot occupy the typed field, exactly as the
  header argues (:54-61). Trust-model change disclosed ("key selection moves from
  validator configuration to output-datum configuration", :54-56).
- Datum-ignored→datum-required deviation: recorded (header :67-70, LIMITATIONS :44)
  as the only structural deviation; KRD-15(3) (datum-less spending unattested,
  karda.md:213-215) and the authority's required-Just wrapper (~920, ~934-935)
  both check out.
- Redeemer blindness: source is redeemer-blind (:42); artifact records that no
  redeemer reaches the locked policy (KRD-15(4); the combinator signature
  `[datumType;userFunc]` in the authority indeed takes no redeemer). Recorded
  (header :70-73, LIMITATIONS :45).
- Commented-out block (:6-38) and module scaffolding (:1-3): untranslated,
  recorded as inactive scaffolding/plumbing (header :75-79, LIMITATIONS :47) —
  correct, the block is entirely comments in the source.
- Net acceptance relation (KRD-17): stated as "neither weaker nor stronger" with
  correct reasoning (header :81-92): the artifact accepts txs signed by the
  well-formed 28-byte key the datum names; the source accepts only its 4-byte
  stand-in which no typed datum can name; the datum-presence requirement rejects
  datum-less spends the source accepts. This reviewer re-derived both accept sets
  and agrees: neither contains the other.
- Purpose: `spending` inferred from the three-positional BuiltinData entry shape
  and disclosed as inferred (header :32-34) — the CU-148 posture, honestly
  recorded; judged as recording, not gap. Subject selection (KRD-18): the row's
  source of record is Validator.purs itself; all five sibling lanes render the
  same single-signer-leg subject per SOURCE.md — unit-consistent.

No silent simplification found. All source line citations in the header
(:39-40, :42, :43, :45-48, :50-51, :53, :6-38, :1-3) were checked against the file
and are accurate.

## 2. Surface legality (blocking) — PASS

The artifact is isomorphic to the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` (read in full, 16 lines):

- Slash-comment A1 header (KRD-02) — artifact :1-12; one `/` per line, exactly the
  fixture's comment form. No percent comments (FC02 pre-lock `port.karda:1` uses
  `%` — correctly NOT imitated).
- `imports:`PlutusV3`PubKeyDatumV1;` (artifact :94) — fixture:2 shape (KRD-03(1),
  KRD-14). Datum type referenced qualified (`PubKeyDatumV1.PubKeyDatum`, :108), not
  redeclared inline — KRD-14's DON'T (inline `[beneficiary: PaymentKeyHash; …]`) is
  avoided. `PubKeyDatumV1` is named, not a repo file — the same status as the
  fixture's own `VestingDatumV1` (this reviewer grepped `src/` and `test/`: neither
  module name has a defining file; the locked fixture itself references
  `VestingDatumV1` the same way), and the status is disclosed in LIMITATIONS :50.
  Precedent: accepted pilot CU-148 karda used the identical module/field/naming.
- Named policy lambda `signedByLogic:{[tx;datum] … 1b };` (:97-103) — fixture:3-7
  shape (KRD-03(2), KRD-07); guard-clause `require` with distinct message, ends in
  Boolean atom `1b`.
- `(datum`owner) in tx`signatories` — the fixture's exact line-4 form modulo the
  field name: symbol-key lookup parenthesized left of infix `in` (KRD-06), plain
  membership single-signer check (KRD-10).
- `PlutusV3.spendingValidator[PubKeyDatumV1.PubKeyDatum; signedByLogic];` (:107-110)
  — fixture:10-13 shape (KRD-03(3)).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:113) —
  fixture:16 (KRD-05).
- No hand-decoding (`cast`/`constrTag`/`unwrapJust` absent from the policy body —
  KRD-04 respected); no `if/then/else`; no dot paths; no nested-lookup misuse; no
  identity literal embedded (KRD-12); no dossier algebra or retired vector-leg
  syntax (KRD-13); no pre-lock preamble/`on Tag:` dispatch (KRD-01, KRD-15(4)); no
  cross-language leakage. One layer only (locked) — cited in the header (:14-16).

A6 determination: every locked-surface form used is sanctioned by the locked
fixture and/or the Phase 8 authority and/or karda.md; the parse failure is
reproduced and logged (§6). **a6_confirmed = true.**

## 3. Idiomaticity (quality) — PASS, no findings

The artifact reads like the locked exemplar and like the accepted CU-148 karda
artifact (read in full for comparison): same skeleton, same require idiom, same
combinator/export pair. Naming is lowerCamelCase (`signedByLogic`,
`compiledValidator` — KRD-11); the require message `unauthorized` matches the
fixture:4 and CU-148:56 convention; lane id `w6-cu-232-karda` matches the W6
sibling convention exactly (`w6-cu-231-karda`, `w6-cu-233-karda`,
`w6-cu-234-karda` — verified by grep across all corpus karda artifacts) per
KRD-19(2). No deviation from accepted precedent without justification.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md and the artifact
header was audited; none overstated, none fabricated:

- Source sha256 claim → reproduced (§0). "woop" = 4 bytes `776f6f70` → reproduced
  via `printf 'woop' | xxd`. 28-byte PubKeyHash type claim → verified in authority
  ~956-958. Membership-traversal claim → verified ~969-971. Frozen extension list →
  verified ~1267-1269 (the header's rendering omits the authority's "namespace
  resolution" item, but matches the style guide's own KRD-15(2) rendering at
  karda.md:210-212 — following the guide, not misquoting the authority).
  Identity-literal open decision → verified ~190-192, ~1280-1281.
- Header's claim that the sibling `output/Validator/` directory holds
  `externs.cbor, Validator.cfn, Validator.cfn.pretty, pir_no_eval.txt` → verified
  by `ls` on the corpus snapshot: exactly those four files.
- VERIFICATION.md karda entry (exit 1, parse-rejected-route-prelock, diagnostic
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`) →
  reproduced byte-identically by this reviewer (§6).
- LIMITATIONS karda section exists and records every gap (key relocation,
  unspellable 4-byte constant, datum-presence deviation, redeemer boundary,
  helper subsumption, untranslated comment block, parse gate not run by lane).
- Lane's own uncertainties are candidly recorded (LIMITATIONS :50: naming
  introduced, reviewer may relabel; PubKeyDatumV1 named-not-a-file; parse gate
  left to controller).
- Net-relation note (non-blocking observation): the canonical KRD-17 phrase
  "neither weaker nor stronger" appears in the artifact header (:81-92); the
  LIMITATIONS karda section states the same relation substantively (:42-44:
  accept sets "cannot literally coincide", datum-presence deviation) without the
  exact phrase. Substance satisfied; no direction left implicit; nothing
  overstated. Not a revise-level finding.

## 5. License / provenance (blocking) — PASS

Artifact header :1-12 carries all A1 fields and they match the catalogue row:
unit-id CU-232-purus-example-contracts, corpus-row CC-0232, repo, commit, path,
source-sha256, license BSD-3-Clause (permissive — no A8 GPL/AGPL issue), purpose
spending, base-commit 2c2700dcc…, date 2026-09-30, lane w6-cu-232-karda,
reviewer `queued`. The reviewer field correctly reads `queued`: this artifact has
not been through an earlier review round (W6 r1), so per KRD-19(1) and the ask,
`queued` is the correct value — the reviewer id is recorded here in the dossier
instead.

## 6. Parse evidence (blocking) — PASS (reproduced)

Command run by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`
(exactly the command the ask names; no build performed — the existing
`_build/install/default/bin/karda` was used as-is):

```
_build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.karda
→ karda syntax line 1, column 1-line 1, column 1: unexpected character
→ EXIT=1
```

This matches VERIFICATION.md's karda entry exactly (exit 1,
parse-rejected-route-prelock, same diagnostic). Baseline cross-check: the locked
fixture itself fails identically
(`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ same diagnostic, EXIT=1), confirming the rejection is the pre-lock route
rejecting the locked surface at line 1 column 1 (the leading slash comment), per
karda.md:239-252 — evidence under A6, not a defect. The artifact is therefore
ACCEPT as accepted-pending-route, to be re-verified at the wave integration gate.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` artifact + corpus source (§0).
2. Full read of `Validator.purs` (54 lines) and the artifact (113 lines).
3. Catalogue row CC-0232 read from `catalogue-map.jsonl:232` (read-only).
4. Authority citations extracted from PHASE8-DESIGN-ACTIONS.html (~190-192, ~437-438,
   ~893-902, ~918-927, ~934-941, ~947-958, ~967-972, ~983-985, ~1265-1270,
   ~1279-1282).
5. `karda check` on the artifact (exit 1, diagnostic above) and on the locked
   fixture (exit 1, same diagnostic).
6. `printf 'woop' | xxd` → `776f 6f70`, `wc -c` → 4.
7. `ls` of the corpus sibling `output/Validator/` directory (four files as claimed).
8. Greps: `PubKeyDatumV1`/`VestingDatumV1` have no defining file in `src/` or
   `test/` (fixture-conformant named-module status); lane-id convention across all
   corpus karda artifacts.
9. Reads: rubric, karda.md style guide, locked fixture, CU-148 karda precedent,
  FC02 canonical example, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.

## Not checked / out of scope

- No `dune build` / `make` was run (per the ask; the prebuilt
  `_build/install/default/bin/karda` existed and was used as-is).
- No semantic execution of the artifact (no route exists that accepts the locked
  surface at this base commit — that is the recorded pre-lock condition itself).
- The corpus row's other split subjects (MintingPolicy.purs, golden tests) belong
  to other units per the wave split recorded in the catalogue row notes; not
  reviewed here.
- Campaign ledgers (review-log.jsonl, coverage.jsonl, STATUS.md) untouched, per
  the hard laws; the controller records the verdict.
- The translator self-report was neither requested nor reconstructed (plan §9);
  SOURCE.md/LIMITATIONS.md claims were audited against reality only.
