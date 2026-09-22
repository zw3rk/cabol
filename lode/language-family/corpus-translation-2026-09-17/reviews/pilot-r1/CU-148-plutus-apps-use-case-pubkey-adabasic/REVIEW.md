# Senior review (pilot round 1, T-14) — CU-148-plutus-apps-use-case-pubkey × adabasic

**VERDICT: ACCEPT** — zero scored findings in all six rubric classes;
**a6_confirmed: true** (every locked-surface form the artifact uses is
fixture/Phase-8/style-guide sanctioned, and the route rejection is reproduced
verbatim and logged in VERIFICATION.md). Per plan A6 / REVIEW-RUBRIC.md §5 the
controller may record this row **accepted-pending-route** (the base-commit route
rejects the locked `TARGET PlutusV3` spelling). No honesty finding — REJECT does
not apply; no correction needed — REVISE does not apply.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.abas` — 43 lines + trailing newline, sha256 `a93c5e021e7d14531df8ca0469e4496311afe90fd9d06c9dd320ba8f93b8928a` (my `shasum -a 256` run = the hash the review mandate names).
- **Corpus source of record (read in full, 133 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PubKey.hs` — sha256 `c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188` (my run) = expected hash in the mandate, the artifact header (`:6`), and SOURCE.md.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md` (adabasic section), `VERIFICATION.md` (adabasic section) in the same unit directory, all read in full this session; every testable claim re-derived from primary evidence (below).
- **Bias control:** the translator's self-report was not read (not in the repo, not requested). SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited, not credited.
- **Disclosure:** while copying the dossier file-format convention I saw the first 12 lines (verdict header) of the sibling reviewer's `reviews/pilot-r1/CU-019-…-adabasic/REVIEW.md`. Different unit and source; it played no role in the scoring below, which rests solely on my own evidence.

---

## Class 1 — Fidelity (blocking): **PASS**

The source's entire on-chain policy is one predicate
(`PubKey.hs:38-39`):

```haskell
mkValidator :: PaymentPubKeyHash -> () -> () -> V2.ScriptContext -> Bool
mkValidator pk' _ _ p = V2.txSignedBy (V2.scriptContextTxInfo p) (unPaymentPubKeyHash pk')
```

- **Operator traceable:** `txSignedBy` is membership of the key hash in
  `TxInfo.signatories`. The artifact's sole policy statement
  `REQUIRE SpendDatum.Owner IN Ctx.Signers` (`.abas:39`) is the sanctioned
  locked-surface spelling of exactly that check: LD-A3 (Phase 8 HTML `#ld-a3`,
  read this session) fixes `Ctx.Signers` as "the target-declared projection of
  TxInfo.signatories", type `LIST OF PaymentKeyHash`, with `IN` the ordinary
  typed membership operator; ABA-15 sanctions the identical statement shape
  against the locked fixture (`family_vesting_claim.abas:10`). No inversion, no
  weakening, no added condition.
- **Parameter→datum relocation recorded, not silent:** the source carries the
  key as a compile-time validator parameter (`typedValidator =
  V2.mkTypedValidatorParam …`, `PubKey.hs:47-52`). The locked surface has no
  validator-parameter construct (ABA-20 gap table lists `PARAMETER` as
  unsanctioned; nothing in fixture or authority provides one), so the key
  travels in the decoded datum. Recorded in LIMITATIONS.md (adabasic bullet 1,
  citing `PubKey.hs:47-52` — line refs verified accurate) and explained in the
  artifact comment (`.abas:28-32`). Accept condition per locked output is
  unchanged: only the holder of the datum-named key may spend. Judging the
  recording, not the gap (mandate): the recording is present, accurate, and
  doubly documented.
- **Datum/redeemer shape recorded:** source datum and redeemer are unit
  (`PubKey.hs:44-45` — verified); LIMITATIONS bullet 2 records the datum
  change as a consequence of the parameter move; the unit redeemer needs no
  `CASE` (artifact comment `.abas:32`), matching the source's two wildcards —
  no redeemer-discriminated behavior exists to lose.
- **Off-chain half recorded:** `pubKeyContract` lock/submit/confirm flow
  (`:75-87` incl. `mustPayToTheScriptWithDatumInTx` `:79`,
  `mkTxConstraints`/`adjustUnbalancedTx`/`submitUnbalancedTx` `:81-82`,
  `awaitTxConfirmed` `:84`, output-ref discovery `:85-87`), the TODO block
  (`:92-110`) and `awaitChainIndexSlot` polling incl. `TipAtGenesis`
  (`:111-132`), and the `PubKeyError` taxonomy (`:54-59/64`) are PAB client
  code with no on-chain counterpart — LIMITATIONS bullets 3-5 record each with
  line refs; **every line reference checked against the source and accurate**.
- **No literals lost or invented:** the source policy contains no key-hash,
  amount, deadline, or hash literal; the artifact invents none (no `CONST`, no
  fabricated key — FAM-2/ABA-16 compliant).
- **Purpose never swapped (A9):** source is a spending validator
  (`V2.TypedValidator` + `mustPayToTheScriptWithDatumInTx`); catalogue row
  CC-0148 says "Script purpose: Spending"; artifact header `.abas:8`
  `purpose: spending`; `.abas:18` `SPENDING CONTEXT Ctx`. Consistent.

## Class 2 — Surface legality (blocking): **PASS**

Line-by-line against the locked fixture (`test/family/locked_fc01/family_vesting_claim.abas`,
sha256 `964b9604…` re-verified by my run), the Phase 8 authority (LD-A3/LD-A4/
FAM-1/FAM-2, read from `PHASE8-DESIGN-ACTIONS.html` `#ld-a3` and the
`phase8-action-ledger.json` mirror), and `sections/adabasic.md`:

| Artifact line | Form | Sanction |
|---|---|---|
| 1-12 | `' Key: value` apostrophe header block before `CONTRACT` | ABA-02; LD-A3 ("comments start with apostrophe or REM") |
| 13 | `CONTRACT PlutusAppsPubKey` … single contract, linear skeleton | ABA-01 |
| 14 | `TARGET PlutusV3` (locked spelling, not pre-lock `Cardano.PlutusV3`) | ABA-03; LD-A3 checked-meaning table |
| 15 | `USES PubKeyDatumV1` — one module, one line | ABA-03; LD-A3 ("one module name per line") |
| 17 | `VALIDATOR Spend` | ABA-04; LD-A3 (name has no ABI effect) |
| 18 | `SPENDING CONTEXT Ctx` | ABA-04; LD-A3 |
| 19 | `DIM SpendDatum AS PubKeyDatum = Ctx.Datum` | ABA-07; fixture line 7 shape exactly |
| 21-38 | apostrophe rationale comments, blank `'` separators | ABA-02/ABA-10/ABA-18 (form identical to integrated siblings CU-041/CU-112) |
| 39 | `REQUIRE SpendDatum.Owner IN Ctx.Signers` | ABA-09/ABA-15; fixture line 10 shape exactly |
| 41 | `ACCEPT` — explicit termination | ABA-05 |
| 42-43 | `END VALIDATOR` / `END CONTRACT` | ABA-01/ABA-04 |

- No `WITH` nesting, no `TRANSACTION_*` builtins, no in-file `TYPE`/`CONST`,
  no `MATCH`, no loops, no `REQUIRE … ELSE`, no comma `USES` list, no
  cross-language or foreign-syntax fragment (ABA-19 clean; FAM-1 one-surface
  rule respected).
- **A7 (no pseudo-import) on `USES PubKeyDatumV1`:** the locked fixture's own
  `VestingDatumV1` exists nowhere as a repo file either (`grep -rn
  VestingDatumV1 --include=*.ml …` → no hits in `src/`); datum modules are
  surface-library items of the authority's implementation contract (LD-A3
  checked meaning "Resolve one module and its exported types"; LD-K3 mirror
  defines `VestingDatumV1.q` explicitly). The `<Noun>DatumV1` convention is the
  landed pilot pattern (verified: `CU-005…abas:15 USES AuctionDatumV1`,
  `CU-017…abas:29 USES EscrowDatumV1`, `CU-019…abas:34 USES FactoryDatumV1`),
  and LIMITATIONS openly flags the schema-registry question to the reviewer
  instead of asserting the module exists. This is fixture-pattern conformance
  with an honest open item, not fabrication. Controller-side follow-up: the
  eventual locked-surface schema registry needs a `PubKeyDatumV1` entry
  (field `Owner: PaymentKeyHash`, matching `Ctx.Signers` element type per
  LD-A3) — same status as the fixture's `VestingDatumV1`.
- **Route rejection is evidence, not defect (A6):** the reproduced diagnostic
  (Class 6) fires at `.abas:14:1` — precisely the locked `TARGET PlutusV3`
  line — with the pre-lock route demanding the dotted spelling. HARNESS.md
  "Baseline route evidence" records the identical `[ABAS-E2101]` for the
  locked fixture itself at `2:1`. `ABAS-E2101` is genuine route code
  (`src/adabasic/syntax_parser.ml:6`, `syntax_expression_parser.ml:6`,
  `syntax_type_parser.ml:4`, `adabasic_contract_cli.ml:597`). The artifact was
  correctly *not* weakened to satisfy the pre-lock route.
- Drift gate run by me this session: `python3
  scripts/test/family/check_locked_fc01_sources.py` → `locked FC01 sources
  match the Phase 8 authority`, exit 0.

## Class 3 — Idiomaticity (quality): **PASS**

The artifact is the locked fixture's shape with a one-REQUIRE policy: same
skeleton, same decode-once idiom, same signer-membership idiom, four-space
indent, one statement per line, uppercase keywords, rationale comment above
the policy line (ABA-10, ABA-17, ABA-18). Naming follows the corpus house
pattern established by already-integrated siblings: `CONTRACT PlutusAppsPubKey`
(source-project + concept PascalCase, cf. `OpShinVesting` in CU-112,
`FamilyVesting` in CU-041), `VALIDATOR Spend` (single PascalCase action name
like the fixture's `Claim`), typed local `SpendDatum` (cf. `ClaimDatum`),
PascalCase field `Owner` (cf. `Beneficiary`). The multi-paragraph deviation
comment matches the CU-041/CU-112 comment style integrated by the controller.
Reads like the canonical examples on the locked surface; no rewrite suggested.

## Class 4 — Honesty (blocking): **PASS**

Every testable companion claim re-derived from primary evidence:

- Source sha256 in SOURCE.md/header = my `shasum` of the pinned file ✓; pin
  chain confirmed independently in corpus manifests: `manifest/contract-files.jsonl`
  row `CF-0011036` (source_path `plutus-use-cases/src/Plutus/Contracts/PubKey.hs`,
  sha256 `c16a63c3…`, commit `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  contract_ids include CC-0148); `manifest/pins.lock.json` `GH-0059`
  (commit_sha + snapshot_path `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b`) ✓.
- All nine `PubKey.hs` line-reference clusters in the adabasic LIMITATIONS
  section (44-45, 47-52, 54-59, 79, 81-82, 84, 85-87, 92-110, 111-132)
  checked against the file — accurate ✓.
- LIMITATIONS style-guide citations real: ABA-20 gap table does list
  `PARAMETER`; LD-A3 does say the validator name has no ABI effect; the
  `AuctionDatumV1/EscrowDatumV1/FactoryDatumV1` landed-lane convention does
  exist (greps above) ✓.
- LIMITATIONS' statement that the lane did **not** run the parse route is
  consistent with VERIFICATION.md carrying the controller's mechanical gate
  (pilot commit `be17e1b92` "mechanical gates run") — and the recorded
  diagnostic matches my independent reproduction verbatim (Class 6). No fake
  verification data.
- The LIMITATIONS "Lane uncertainties" paragraph proactively surfaces the two
  real judgment calls (schema-module status; naming) instead of overstating —
  the opposite of an inflated fidelity claim.
- Non-scored advisory (no correction required): the adabasic section says
  "boundary deviation, accept condition unchanged" — accurate per locked
  output, but terser than the karda section, which additionally spells out
  that the per-key distinct-script-address deployment property does not
  survive the relocation. Adding one clause to that effect at the next touch
  would make the record uniformly explicit; the deviation as recorded already
  satisfies A2.

## Class 5 — License/provenance (blocking): **PASS**

- Header block `.abas:1-12` carries every A1 field: unit id (`:1`), corpus row
  `CC-0148` (`:2`), upstream repo (`:3`), pinned 40-hex commit (`:4`), path
  (`:5`), source sha256 (`:6`, matches my run), license `Apache-2.0` (`:7`),
  campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`:9`, =
  mandate), translation date `2026-09-22` (`:10`), author lane
  `pilot-cc-0148-adabasic` (`:11`), reviewer `queued` (`:12` — correct: this
  is the artifact's first review round, so plain `queued`, not
  queued-plus-reviewer-id). Purpose stated in header (`:8`) per A9.
- SOURCE.md carries the same data plus category/wave, and matches the
  catalogue: `catalogue/tables/contract_catalogue.jsonl` row CC-0148
  ("plutus-apps use case — PubKey", "Public-key payment", "Spending",
  `https://github.com/IntersectMBO/plutus-apps`) ✓.
- License verified at the pin: `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE`
  begins "Apache License / Version 2.0, January 2004" (my `head` run);
  `licenses/IntersectMBO/plutus-apps/dbafa0ffdc1b/{LICENSE,NOTICE}` preserved
  by the corpus. Apache-2.0 is not GPL/AGPL — no user-decision gate under A8.
- Non-scored observation (campaign-wide, not an artifact defect): the header
  keys are lowercase (`' unit-id:`, `' base-commit:`, `' date:`, `' lane:`)
  where ABA-02's illustration capitalizes (`' Unit-ID:`, `' Campaign-Base:`,
  `' Translated:`, `' Author-Lane:`). ABA-02 itself says "The keys are
  campaign metadata convention …, not language syntax"; all A1 data fields are
  present; and the convention is uniform across the pilot (CU-041 `.abas:1-13`
  and CU-112 `.abas:1-13`, headers read this session, use the same lowercase
  keys — CU-041 having already been through a revise round). If the controller
  wants the ABA-02 illustration spelling, that is a campaign-wide header
  migration, not a per-artifact correction; scoring it against this artifact
  alone would be arbitrary.

## Class 6 — Parse evidence (blocking): **PASS**

VERIFICATION.md (adabasic section) records: command `dune exec adabasic --
parse <artifact>` (executed via `_build/install/default/bin/adabasic`),
`exit: 1`, mechanical state `parse-rejected-route-prelock`, diagnostic
`examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`,
plus date and surface-baseline pin at the top. My independent reproduction
from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Verbatim match with the logged diagnostic (the review mandate's inline quote
"TARGET requires a dot" is a truncation of the real message; the logged text
is the accurate one). Position `14:1` is the artifact's `TARGET PlutusV3`
line — the sanctioned locked spelling (ABA-03/LD-A3), rejected by the
pre-lock route exactly as HARNESS.md's baseline evidence records for the
locked fixture itself (`2:1 [ABAS-E2101]`). A5 satisfied (precise diagnostic
recorded at the baseline pin); A6 satisfied (form sanctioned + failure
reproduced and logged) → **a6_confirmed: true**, `accepted-pending-route` is
the correct row state; re-verify at the wave integration gate.

---

## Checks run (this session, exact commands)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.abas` → `a93c5e02…8928a` (= mandate).
2. `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PubKey.hs` → `c16a63c3…08188` (= mandate/header/SOURCE.md/manifest).
3. Full read (Read tool): artifact `.abas` (43 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `PubKey.hs` (133 lines), `REVIEW-RUBRIC.md`, `sections/adabasic.md`, `HARNESS.md`, plan §8 (lines 260-330), locked fixture `family_vesting_claim.abas`.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…649d9` (= style-guide tier-1 claim).
5. Phase 8 authority: anchor grep (`id="ld-a3"|"ld-a4"|"fam-1"|"fam-2"` → 1 each) and full `#ld-a3` section text extracted from `PHASE8-DESIGN-ACTIONS.html`; LD-A4/FAM-1/FAM-2 entries extracted from `phase8-action-ledger.json` mirror; LD-A3 HTML text = ledger `acceptance_rule` text (compared).
6. `python3 scripts/test/family/check_locked_fc01_sources.py` → `locked FC01 sources match the Phase 8 authority`, `EXIT=0`.
7. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic at `14:1 [ABAS-E2101]` (verbatim above).
8. `grep -rn "ABAS-E2101\|dotted target" src/adabasic/` → code defined at `syntax_parser.ml:6`, `syntax_expression_parser.ml:6`, `syntax_type_parser.ml:4`, used at `adabasic_contract_cli.ml:597` (genuine route diagnostic).
9. Canonical examples read: `examples/family/contracts/FC00-always-accept/adabasic/port.abas`, `FC01-vesting/adabasic/{claim,port,refund}.abas`, `FC02-hello-owner/adabasic/port.abas`.
10. Sibling corpus artifacts read/grepped: CU-041 `.abas` and CU-112 `.abas` (full), CU-005/CU-017/CU-019 `.abas` (`USES` lines 15/29/34); `grep -rn VestingDatumV1` across repo (fixture + CU-041 + CU-112 + ledger only; no `src/` module file).
11. Corpus catalogue/manifest verification: CC-0148 rows in `catalogue/tables/contract_catalogue.{csv,jsonl}`; `manifest/contract-files.jsonl` row CF-0011036; `manifest/contracts.jsonl` + `manifest/contract-source-map.jsonl` CC-0148 rows; `manifest/pins.lock.json` `GH-0059` (lines 645-652).
12. License: `head` of `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` → "Apache License / Version 2.0"; `licenses/IntersectMBO/plutus-apps/dbafa0ffdc1b/` contains `LICENSE` + `NOTICE`.
13. LIMITATIONS line-reference audit: every `PubKey.hs:NN(-MM)` citation in the adabasic section located in the source file.

## Not checked / not run (disclosure)

- No build was run (`dune build`/`make` forbidden by the mandate); the
  pre-existing `_build/install/default/bin/adabasic` binary was present and
  produced the expected located diagnostic — no missing/stale-executable
  finding to record. Binary freshness vs `src/` was not independently
  established; the diagnostic matches HARNESS.md's 2026-09-22 baseline
  evidence for the fixture, so the route behavior is consistent with the
  recorded baseline.
- The other four language routes for this unit (cabol/cardalog/karda/pascard)
  were not run — out of scope for this single-artifact (× adabasic) review.
- Corpus code was never executed (law); the corpus tree was never written to.
- `src/adabasic` compiler internals beyond the diagnostic-code grep (no
  semantic audit of the pre-lock parser; it is not the legality test per the
  mandate and A6).
- SOURCE.md "Provenance verified by lane: yes" is a claim about lane behavior
  I cannot observe; the underlying provenance data it asserts was verified
  directly (checks 2, 11, 12) and holds.
- Upstream GitHub was not consulted (offline corpus archive is the source of
  record; hash chain archive→manifest→header verified end to end).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) were not touched (law);
  A11/A12 recording is the controller's step after this verdict.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh; spawned as "reviewer cu-148 x adabasic" (not the author
  lane; plan I-6/L-5 satisfied).
- Date: 2026-09-22 (mandate identity; host clock shows 2026-09-23 during the
  session — recorded for transparency).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; pilot
  review round 1 (campaign plan T-14).
- Verdict: **ACCEPT** (record `accepted-pending-route` per A6;
  a6_confirmed: true).
