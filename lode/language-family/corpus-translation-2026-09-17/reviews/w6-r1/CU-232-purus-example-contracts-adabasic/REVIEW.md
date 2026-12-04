# Senior review — CU-232-purus-example-contracts × adabasic (W6 round 1)

**Verdict: ACCEPT** (accepted-pending-route recording: a6_confirmed = true and the
pre-lock route rejects the locked surface) — with three non-blocking observations
recorded below. No revise round required.

- **Unit:** CU-232-purus-example-contracts (corpus row CC-0232, Purus example
  contracts, Example collection, BSD-3-Clause)
- **Language:** adabasic (`.abas`)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-30. **Campaign base:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  **Review round:** W6 r1 (campaign plan T-21).
- **Bias control:** the translator's self-report was never seen, requested, or
  reconstructed. SOURCE.md/LIMITATIONS.md (controller-assembled from that report)
  were audited claim-by-claim against reality; nothing in them was credited as proof.

## Hash verification (run this session)

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.abas`:
  `shasum -a 256` → `88ac5979536b94b834887b749f56375f43fa351786b361e53e093ff7f4de65f9`
  — matches the ask's pinned hash. ✓
- Corpus source `…/cardano-smart-contract-corpus-2026-08-29/repositories/mlabs-haskell/purus/f4d50126eccc/tests/purus/passing/CoreFn/Validator/Validator.purs`:
  `shasum -a 256` → `c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d`
  — matches the expected source-of-record hash. ✓ Read in full (54 lines).
- Locked fixture `test/family/locked_fc01/family_vesting_claim.abas`:
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the
  style-guide pin (adabasic.md tier 1). ✓

## Class 1 — Fidelity (blocking): PASS

Source policy is three active definitions (Validator.purs read in full):

| Source element | Location | Artifact trace |
|---|---|---|
| `equalsPKH (PubKeyHash bs1) (PubKeyHash bs2) = Builtin.equalsByteString bs1 bs2` | :39-40 | typed `IN` membership on `Ctx.Signers` — extensionally identical; LD-A3 fixes PaymentKeyHash identity-type discipline (28-byte value), so bytestring equality ≡ typed equality |
| `anyList (equalsPKH pkh) signatories` | :43 | `REQUIRE SpendDatum.RequiredSigner IN Ctx.Signers` (.abas:70) — the existential "any" is exactly membership |
| deserialize + `ScriptContext`/`TxInfo` where-destructuring to `signatories` | :45-48 | `SPENDING CONTEXT Ctx` + `Ctx.Signers`, the LD-A3 target-declared projection of `TxInfo.signatories` (verified verbatim in PHASE8-DESIGN-ACTIONS.html and phase8-action-ledger.json:196) |
| module-pinned key `pkh = PubKeyHash (Builtin.encodeUtf8 "woop")` | :53 | datum relocation per ABA-24(3) — disclosed in the artifact (.abas:36-50, incl. trust-model sentence "key selection moves from validator configuration to output-datum configuration") and LIMITATIONS.md:30-31; no key fabricated (FAM-2, verified: "the compiler never hashes a label to invent an identity") |
| datum/redeemer wildcards `_ _` | :42 | no `SELECT CASE` — CU-148 accepted precedent (CU-148 .abas:32 "the unit redeemer needs no CASE"); disclosed LIMITATIONS.md:34 |
| commented-out block (`not`/`foo`/`go`/`aTest`) | :6-38 (verified: `--` :6-16, `{- -}` :18-38) | correctly treated as inactive commentary; disclosed LIMITATIONS.md:33 |
| module/import scaffolding | :1-3 | language plumbing, not policy — verified against the file |

No missing, altered, or inverted policy literal, branch, or operator. Purpose
`spending` is an inference from the three-positional-BuiltinData entry (validate =
validateIfSignedBy pkh over datum/redeemer/context, :42/:50-51), honestly disclosed
as an inference (LIMITATIONS.md:38); the catalogue row's "Mixed" script purpose is
consistent with that disclosure. Purpose is not swapped. Per the ask's W6 note,
this row is a compiler-artifact collection whose source of record is the single
pinned Validator.purs; the subject-selection claim ("the row's whole subject")
is factually true (verified below). ABA-23 subject consistency holds.

## Class 2 — Surface legality (blocking): PASS

Every construct in the artifact is sanctioned; each maps to the fixture line or
authority action:

- apostrophe comments (LD-A3: "AdaBasic comments start with apostrophe or REM") — .abas:1-58, 68-69
- `CONTRACT FamilyPurusSignatureValidator` (fixture :1, ABA-01/17)
- `TARGET PlutusV3` (fixture :2, ABA-03 — the locked spelling, not pre-lock dotted)
- `USES SignerDatumV1` — one module per line (fixture :3, ABA-03). Stand-in datum
  module per the accepted campaign convention (CU-148 `PubKeyDatumV1`, CU-231
  `BeneficiaryDatumV1`, CU-138/CU-147 "Schema note" pattern), disclosed in
  LIMITATIONS.md:38
- `VALIDATOR SignedSpend` + indented `SPENDING CONTEXT Ctx` (fixture :5-6, ABA-04)
- `DIM SpendDatum AS SignerDatum = Ctx.Datum` (fixture :7, ABA-07 general typed-local form)
- `REQUIRE SpendDatum.RequiredSigner IN Ctx.Signers` (fixture :10, ABA-09/15; field
  access through the decoded local; `IN` is LD-A3's ordinary typed membership)
- `ACCEPT` (fixture :13, ABA-05)
- `END VALIDATOR` / `END CONTRACT` (fixture :14-15)

No invented syntax, no `WITH` nesting, no pre-lock/locked mixing (ABA-19), no
pseudo-imports, no cross-language leakage, no fabricated identity (A7/FAM-2).
`Ctx.` usage is confined to `Datum` and `Signers` — both sanctioned projections
(ABA-08). Whitespace verified: four-space body indent, no tabs, no non-ASCII
(`grep -n '[^ -~]'` empty; `awk /\t/` no hits).

## Class 3 — Idiomaticity (quality): PASS

- Naming per ABA-17: `Family<Unit><Phrase>` (FamilyPurusSignatureValidator),
  PascalCase validator, `Ctx`, PascalCase local `SpendDatum` and field
  `RequiredSigner` — the `DIM SpendDatum AS <Noun>Datum = Ctx.Datum` shape matches
  accepted CU-148:19 and W6 sibling CU-231:69 verbatim.
- One `REQUIRE` per policy condition with a rationale comment (ABA-10, fixture :9-10
  shape mirrored at .abas:68-70).
- Lane id `w6-cu-0232-adabasic` matches every W6 adabasic sibling exactly
  (w6-cu-0169/0170/0171/0172/0174/0175/0176/0182/0183/0231/0233/0234 — grep across
  all 115 corpus-idiomatic .abas files).
- Narrative disclosure block between the A1 header and `CONTRACT` follows the W6
  convention (CU-231: 69 comment lines before CONTRACT; CU-169: 93; CU-233: 78).

No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md/LIMITATIONS.md adabasic claim audited:

1. "the directory holds only Validator.purs beside its build output"
   (artifact .abas:16-17) — **TRUE**: `ls` of the corpus Validator/ directory shows
   exactly `Validator.purs` + `output/` (CoreFn build output: `Validator.cfn`,
   `externs.cbor`, `pir_no_eval.txt`, `package.json`).
2. "the source's own key is the 4-byte UTF-8 encoding of 'woop'"
   (LIMITATIONS.md:31, artifact :48-50) — **TRUE**: `printf 'woop' | xxd` →
   `776f 6f70`, `wc -c` → 4. Also not a well-formed 28-byte key hash per LD-A3
   ("A literal contains exactly 28 bytes" — verified in phase8-action-ledger.json:20).
3. All Validator.purs line citations in the artifact (:1-3, :6-38, :39-40, :42-48,
   :50-51, :53) — **all verified** against the full-file read.
4. Authority citations — **TRUE**: PHASE8-DESIGN-ACTIONS.html (and its ledger
   mirror, lines 196/20) contain verbatim: "Ctx.Signers is the target-declared
   projection of TxInfo.signatories. Its type is LIST OF PaymentKeyHash", "IN is
   the ordinary typed membership operator", "the compiler never hashes a label to
   invent an identity", "The exact AdaBasic and Karda constant-literal spellings
   remain open decisions outside the locked FC01 fixtures".
5. `license: BSD-3-Clause` — **TRUE**: the pinned purus repo LICENSE
   (f4d50126eccc/LICENSE) is the 3-clause BSD text.
6. W6 selection (SOURCE.md:14) — **TRUE**: waves/W6-selection.md:43 lists
   `| 232 | CU-232-purus-example-contracts | CC-0232 Purus example contracts | BSD-3-Clause |`.
7. ABA-22 net-acceptance-relation sentence — present (LIMITATIONS.md:30), and
   accurate as a set comparison (datum-parameterized accept set vs pinned-key accept
   set are incomparable in general).
8. "Purus is a PureScript-to-Plutus compiler" (artifact :14-15) — consistent with
   the corpus catalogue row ("Example programs for the work-in-progress
   PureScript-to-UPLC compiler", contract_catalogue.csv:233) and the file's
   `tests/purus/passing/CoreFn/` location.
9. The lane honestly disclosed NOT running the parse gate (LIMITATIONS.md:35);
   the controller's gate run is recorded in VERIFICATION.md and reproduced by me
   (class 6). No fake verification data found.

No overstated fidelity, no missing limitation, no fabricated evidence.

## Class 5 — License/provenance (blocking): PASS

All 12 checklist-A1 header fields present (.abas:1-12): unit-id, corpus-row,
source-repo, source-commit, source-path, source-sha256 (verified), license
(verified), purpose, base-commit, date, lane, reviewer. `reviewer: queued` is
correct — this is round 1; the ask states the queued-plus-reviewer-id form belongs
only on artifacts already through an earlier review round. Header key spelling
(lowercase hyphenated) matches all 115 prior accepted .abas artifacts — the
campaign-uniform convention (the ABA-02 template block is metadata convention,
not language syntax).

## Class 6 — Parse evidence (blocking): PASS (a6 path)

VERIFICATION.md (adabasic section) records command
`_build/install/default/bin/adabasic parse <artifact>`, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. I reproduced it exactly as the
ask directed, from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/adabasic parse .../CU-232-purus-example-contracts.abas
.../CU-232-purus-example-contracts.abas:61:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit code, file:line:col, error code, and message all match the logged record;
artifact line 61 is `TARGET PlutusV3` — the fixture-locked spelling
(family_vesting_claim.abas:2, ABA-03 DO), which the pre-lock route rejects because
it expects the dotted pre-lock form (ABA-03 DON'T: `TARGET Cardano.PlutusV3`).
The rejection therefore stems from a sanctioned construct — exactly the A6
mechanism, not a defect.

## A6 determination

`a6_confirmed = true`:
(a) every locked-surface form the artifact uses is fixture/Phase-8/style-guide
sanctioned (class 2 table above), and (b) the parse failure is reproduced by me
and logged in VERIFICATION.md. Per the ask, the artifact records as
**accepted-pending-route**.

## Findings (all non-blocking observations; none triggers REVISE)

1. **VERIFICATION.md diagnostic truncated (controller-side convention).** The
   logged adabasic diagnostic ends `…TARGET requires a dotted target ` — dropping
   the final word `name` (my reproduction: `…TARGET requires a dotted target name`;
   `grep -c "dotted target name" VERIFICATION.md` → 0). The cabol entry (line 14)
   and cardalog entry (line 42, ends mid-word `inva`) show the same truncation
   pattern, so this is the file's uniform style, not an adabasic-specific omission;
   command, exit, mechanical state, and the diagnostic's error code + location are
   complete and exact. Recommendation only: the controller logs full diagnostics.
2. **Counterfactual phrasing in the coincidence sentence.** LIMITATIONS.md:30 /
   artifact .abas:47-48 say the artifact and source "coincide exactly when the
   datum names the source's own pinned key" — strictly counterfactual, since the
   pinned key is 4 bytes (`776f6f70`) and can never be carried by a 28-byte
   `PaymentKeyHash` datum field (the karda section of the same LIMITATIONS.md says
   this explicitly). Not an honesty defect: the 4-byte fact and its consequence
   are disclosed immediately adjacent in both the artifact (.abas:48-50) and
   LIMITATIONS.md:31, and the net-relation claim ("neither weaker nor stronger in
   general") is accurate as stated.
3. **Stand-in schema disclosure placement.** `USES SignerDatumV1`'s stand-in status
   is disclosed in LIMITATIONS.md:38 rather than in an in-artifact "Schema note"
   line (as CU-138/CU-231 do). The most on-point accepted precedent (CU-148,
   `PubKeyDatumV1`) discloses at exactly this level, so this matches precedent;
   noted for the controller's schema-registry reconciliation only.

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact, the corpus source, and the locked fixture
   (all three match their pins).
2. `_build/install/default/bin/adabasic parse <artifact>` from the repo root —
   exit 1, `[ABAS-E2101] TARGET requires a dotted target name` at 61:1 (recorded
   above); `sed -n '61p'` confirms line 61 = `TARGET PlutusV3`.
3. Full read of the corpus source Validator.purs (54 lines) and the artifact
   (75 lines); every line citation in the artifact and LIMITATIONS checked.
4. Phase 8 authority grep (PHASE8-DESIGN-ACTIONS.html + phase8-action-ledger.json)
   for the LD-A3/FAM-2 statements the artifact cites — all present verbatim.
5. `ls` of the corpus Validator/ directory (subject-selection claim) and of the
   pinned repo LICENSE (BSD-3-Clause 3-clause text).
6. `printf 'woop' | xxd` / `wc -c` (776f6f70, 4 bytes).
7. Catalogue lookup (contract_catalogue.csv:233 / .jsonl:232) for CC-0232;
   waves/W6-selection.md:43 for the row's wave/license.
8. Campaign-convention greps across all 115 corpus-idiomatic `.abas` files (lane-id
   spellings; USES stand-in modules; pre-CONTRACT narrative-block convention).
9. Whitespace/encoding hygiene: no tabs, no non-ASCII, four-space body indent.
10. Text comparison of VERIFICATION.md's adabasic entry against my own parse output
    (match, modulo finding 1).

## What I did NOT check

- The unit's four sibling-language artifacts (.cabol/.pascard/.karda/.clog) and
  their VERIFICATION.md entries — out of scope; this review is the adabasic cell.
- Lane-process claims that are not repo-verifiable (e.g., "each lane re-verified
  independently (5/5 provenance_ok)") — recorded as process statements; I verified
  both hashes myself instead.
- Any `dune build`/`make` (forbidden by the ask); the parse used the prebuilt
  `_build/install/default/bin/adabasic`, which existed and ran.
- Marlowe `Semantics.hs` fidelity — not applicable to this row: CU-232 is a Purus
  (compiler-artifact) row whose source of record is Validator.purs itself, read in
  full here; the artifact translates that file directly.
- Campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl, etc.) — never
  opened or touched, per hard law; the W6 lane-id convention was instead derived
  from the artifact set itself.
- The translator's self-report — not present in the repo, not requested, not
  reconstructed (bias control, plan §9).
