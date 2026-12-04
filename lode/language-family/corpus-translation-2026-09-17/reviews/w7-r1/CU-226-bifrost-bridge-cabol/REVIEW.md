# W7 r1 senior review — CU-226-bifrost-bridge x cabol

- **Verdict: ACCEPT** (accepted-pending-route per A6 — the pre-lock route rejects the
  locked forms; rejection reproduced and logged below)
- **Reviewer:** GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — fourth-substitution review provider per the user's 2026-09-28
  direction (CLAUDE.md); W7 review round 1 (campaign plan T-21).
- **Date:** 2026-09-30 (review executed 2026-10-02).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified
  `git cat-file -t` → commit).
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (locked fixture / Phase 8 authority / style guide / accepted
  campaign precedent, evidence below) and the parse failure is reproduced and logged.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.cabol`
Source of record: `repositories/FluidTokens/ft-bifrost-bridge/3a6f29eb7c34/onchain/validators/bitcoin/peg-in.ak`
(corpus root, read in full this session, 1333 lines).

## 0. Hash verification (run this session)

```
$ shasum -a 256 <artifact> <corpus source>
c7433431942d2030e13c7ed6ba9f0e41d0d8db035885355964edaf02bb77c8de  .../CU-226-bifrost-bridge.cabol   (matches ask)
68a46ce29155f1074b12a138c65ece05b50e79533fa0c57264c82c273ee974c6  .../onchain/validators/bitcoin/peg-in.ak   (matches ask)
```

## 1. Fidelity (blocking) — PASS

Source mint-handler legs vs artifact, every line citation re-checked against the
pinned source read in full:

| Source leg (peg-in.ak) | Artifact | Judgement |
|---|---|---|
| `hash_output_ref(redeemer.input_ref)` (100) | `FUNCTION SERIALISE-DATA(PIR-INPUT-REF)` → `FUNCTION SHA-256` (391-394) | exact; utils.ak:12-14 verified byte-for-byte (`serialise_data |> sha2_256`) |
| `is_input_ref_spent` (101-103) | unexpressed | recorded (LIMITATIONS.md:12) — no ref-identity input probe exists |
| `minted_positive` filter (105-108) | `INSPECT … TALLYING … FOR ANY ASSET OF CURRENT-POLICY-ID` census (331-334) | approximation disclosed; census counts entries, not signs (LIMITATIONS.md:11) |
| `[] -> True` burn-only accept (115) | census==0 fall-through `ACCEPT.` (348) | exact on the census==0 subset; all-negative-with-entries case routed to the keyed reject, disclosed with rationale (LIMITATIONS.md:11; artifact banner "Recorded gaps") |
| `[Pair(name, 1)]` dispatch (116, 210) | `EVALUATE MATCHING REDEEMER` + name commitment + `value-of-mint-asset == 1` (336-343, 395-401) | shape discrimination lands on the keyed reject; coincidence of `_` verdicts disclosed (LIMITATIONS.md:20) |
| oracle ref-input find by token (118-125) | `CALL "read-reference-input-datum-field-data" USING WS-ORACLE-HASH 0` (361-362), root read and unconsumed | address-keyed stand-in + no-consumer disclosure (LIMITATIONS.md:13,16); WS-BLOCKS-ROOT has no other reference in the artifact (verified by read) |
| `expect [peg_in_output]` (127-130) | `count-tx-outputs-at-script == 1` (367-371) | exact |
| `peg_in_amount > 0` (134-136) | field-4 int `IS LESS THAN 1` reject (378-382) | exact on integers |
| `correct_asset_name` (139) | committed name via serialise+sha256; mint qty == 1 (393-401) | exact |
| `output_has_unique_token` (142-146) | `sum-output-value-at-script == 1` (406-411) | exact, scoped by the census==1 output count |
| `output_has_correct_datum` (148-150) | seven per-field legs (419-493) | fields/orders verified against `onchain/lib/bifrost/types/peg-in.ak` (PegInDatum 7 fields, exact order); immaterial tag/arity difference — the arm is fail-closed by construction (final keyed REJECT 504-505), so no acceptance divergence is possible |
| block-header MPF proof (152-159) | unexpressed | recorded (LIMITATIONS.md:13) |
| Bitcoin tx merkle proof (160-169) | unexpressed | recorded (LIMITATIONS.md:14) |
| `deposit_binding_ok` (179-186) | unexpressed | recorded (LIMITATIONS.md:15) |
| `created` pinned to Finite upper bound (194-197) | `tx-valid-to` equality + output field 6 (483-493) | rendered; one-tick open-bound deviation disclosed (see finding O-1) |
| withdraw handler (214-497) | dropped (subject choice) | recorded at length (banner "Subject choice"; LIMITATIONS.md:9) — dual-purpose rule, judged as recording, which is thorough and accurate |
| spend handler (499-519) | dropped | recorded (LIMITATIONS.md:10) |
| `else(_) { False }` (521-523) | non-minting purposes reject at the MINTING-INFO TAG 0 boundary decode | exact |
| test module (526-1333) | not translated | recorded (LIMITATIONS.md:22) |
| constants `mint_tag` (32) / `peg_in_close_timeout_ms` (36) | `WS-MINT-TAG PIC X(11) VALUE "BFR-mint-v1"` / `VALUE 2592000000` (239-241) | literals exact (hex `4246522d…` decodes to "BFR-mint-v1"); provenance-only status of both consumers verified (mint_tag/timeout consumers are withdraw-side: peg-in.ak 400-408, 262-265) |

Net acceptance relation: the artifact accepts exactly census==0 mints under this
policy — a subset of the source's burn-only accept; every entry-carrying path ends
at the keyed REJECT (504-505; control-flow verified: the `PERFORM`ed paragraph's
every leg rejects, so the trailing `ACCEPT.` at 348 is unreachable on that path).
The LIMITATIONS net-relation sentence ("global acceptance a subset of the source's")
is present and correct. Fail-closed posture is CBL-28 rung (b) with the rationale
stated (accepting without the unexpressible proofs would authorize unverified mints).

## 2. Surface legality (blocking) — PASS

- LINKAGE is exactly one inline tagged record (Phase 8 **LD-C3 "Locked"**: "One
  inline, tagged LINKAGE record with ordered positional fields") — `01 SCRIPT-CONTEXT
  USAGE DATA TAG 0` with the 15-field TxInfo in Plutus V3 order, matching the locked
  fixture's field list (`test/family/locked_fc01/family_vesting_claim.cabol:10-29`)
  with `MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA` at position 4 (mint) and
  `TIME-RANGE USAGE POSIX-TIME-RANGE` at position 7, both LOCK-consistent.
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE (CBL-04 locked rule; LOCK itself omits
  it); purpose declared in the header banner + `MINTING-INFO … TAG 0` (SpendingScript
  = TAG 1 per LOCK:33-34, so MintingScript = TAG 0 is the consistent V3 constructor
  numbering; accepted precedent CU-092 uses exactly `02 MINTING-INFO USAGE DATA TAG 0.
  / 03 POLICY-SYMBOL USAGE DATA.`).
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` — exact FC04:5 spelling.
- Every CALL/FUNCTION form used has **accepted** precedent (mapped via
  coverage.jsonl states this session): `MAP-OF`/`USAGE DATA MAP-OF BYTESTRING TO
  DATA` (16 accepted), `count-tx-outputs-at-script` (43), `sum-output-value-at-script`
  (40), `read-output-datum-field-int` (25), `data-constr-field-int` (14), `data-equals`
  (23), `tx-valid-to` (23), `read-reference-input-datum-field-data` (3, e.g. CU-027
  with identical `USING <hash> 0 RETURNING <data>` signature), `SERIALISE-DATA` (7),
  `FUNCTION SHA-256` (1 accepted: CU-213; plus canonical FC05:78 `MOVE FUNCTION
  SHA-256(PREIMAGE) TO WS-DIGEST`), `EVALUATE MATCHING` (87), `VALUE SPACES` (72),
  `INSPECT … TALLYING … FOR ANY ASSET OF CURRENT-POLICY-ID` + `MINTING-INFO TAG 0` +
  `MINTING-POLICY-OF` + PERFORM-inside-EVALUATE (CU-092, accepted w3-r2 FINAL —
  near-identical structure at CU-092 .cabol:172-192).
- Column discipline (CBL-02/LD-C1): scripted check over all 507 lines — zero
  violations (all comment `*` at col 7, no tabs, no code before col 8; level layout
  01@col8 / 02@col11 / 03@col14 matches LOCK's own columns exactly).
- No banned forms (grep for SCRIPT-PURPOSE-as-code, PROGRAM-ID, FILE SECTION,
  REMARKS, GO TO/GOBACK/STOP RUN/NEXT SENTENCE, STRING/UNSTRING, COPY, imports,
  host-language paths: clean — the only hits are the banner *explaining* the
  SCRIPT-PURPOSE omission and `BYTESTRING` matching "STRING").
- Non-ASCII content is em-dashes inside `*` comment banners only; 99/153 prior cabol
  artifacts share the convention (campaign-consistent, not a deviation).

## 3. Idiomaticity (quality) — PASS, no rewrite required

Reads like the canonical set: verb-noun paragraphs (`VALIDATE-PEG-IN-MINT`,
`VALIDATE-PEG-IN-REQUEST`, CBL-20); WS- prefixes with FC05-style non-prefixed
EVALUATE bind targets under a WS- group (CBL-21; FC05:47-48 exact convention);
COBOL word relationals only (`IS GREATER THAN`, `IS NOT EQUAL TO`, `IS LESS THAN`,
CBL-13); EVALUATE MATCHING with WHEN OTHER (CBL-15); eleven distinct REJECT reason
literals (CBL-07); numbered policy-step comments (CBL-23, FC04 pattern); PIC
conventions per CBL-22 (hashes X(28), digest/asset-name X(32), times/amounts
S9(18) COMP-5). The minting shape follows the accepted CU-092 precedent without
deviation; the three "flagged for review" compositions (banner lines 205-213) were
each checked and are compositions of attested forms (evidence in §2).

## 4. Honesty (blocking) — PASS

Every auditable claim in SOURCE.md/LIMITATIONS.md was tested:

- Provenance "verified by lane: yes" — both hashes re-verified here (§0).
- All source-line citations spot-checked against the pinned file: mint 99-212,
  withdraw 214-497, spend 499-519, else 521-523, minted_positive 105-108, `[] -> True`
  115, `[Pair(name,1)]` 116, oracle 118-125, output census 127-130, amount 134-136,
  name 139, token 142-146, datum 148-150, proofs 152-186, created 194-197 — all
  accurate.
- Support-module claims verified in the pinned checkout: PegInMintRedeemer/PegInRequest/
  PegInDatum/ClosePegInProof/ActionType/PegInWithdrawRedeemer field orders and
  constructor orders (`types/peg-in.ak`), AuthorizationMethod arms and ChainState
  field 0 = confirmed_blocks_root (`types/general.ak:35-39`),
  `hash_output_ref = sha2_256(serialise_data(ref))` (`utils.ak:12-14`).
- The tx-valid-to semantics claim matches the accepted CU-089 record verbatim in
  substance ("closed t unchanged, open t + 1 / t - 1"; "PosInf upper bound errors
  CALL tx-valid-to" — CU-089 .cabol:54-70).
- "No parse/build run (controller verifies; interlock honored)" is consistent with
  VERIFICATION.md being controller-run, and that record matches my reproduction
  byte-for-byte (§6).
- One wording imprecision found (O-1 below); it understates rather than overstates
  fidelity, is not an overstated-fidelity claim, and is non-blocking.

## 5. License / provenance (blocking) — PASS

Header carries all twelve A1 fields (unit-id, corpus-row, repo, commit, path, source
sha256, license, purpose, base-commit, date, lane, reviewer). `license: unknown`
recorded verbatim — corpus row CC-0226 in units.jsonl is `license: unknown` with the
W7 promotion record ("PROMOTED 2026-09-23: explicit user license decision …
translation proceeds with full provenance headers"); disclosure judged, per the ask,
not the settled license question. `reviewer: queued` is correct for a first-round
artifact (CBL-30(1)). Lane `w7-cu-0226-cabol` is unit-based and matches
coverage.jsonl exactly (CBL-30(2) intent). Base commit exists in git.

## 6. Parse evidence (blocking) — PASS, A6 confirmed

VERIFICATION.md records: command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`error: [CABOL-SYNTAX-ERROR] …/CU-226-bifrost-bridge.cabol:284:36`.

Reproduced this session from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.cabol:284:36
… Error: Unknown keyword '0' … EXIT: 1
```

Exit 1; first diagnostic identical to VERIFICATION.md's record. The failure point is
line 284 `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the same locked `TAG 0` form and the
same `Unknown keyword '0'` rejection class the locked fixture itself draws
(style-guide check 2026-09-22: LOCK exits 1 at 10:36 with `Error: Unknown keyword
'0'`). Per A6 this is evidence, not a defect: the form is sanctioned (LOCK:10) and
the failure is reproduced and logged.

## Findings (all non-blocking)

- **O-1 (wording, non-blocking).** LIMITATIONS.md:19 says "Created pin one tick
  **weaker** on open upper bounds". Per the CU-089 record the deviation direction is
  fail-closed — an open finite upper bound t yields tx-valid-to t+1, so the artifact
  *rejects* mints the source accepts, i.e. one tick **stronger**. The mechanism,
  the exactness on closed bounds, and the infinite-bound behaviour are all recorded
  accurately, and the global net-relation sentence ("subset of the source's") is
  present and correct, so this is a direction-word slip that understates safety, not
  an overstated-fidelity claim. Optional one-word correction at the controller's
  convenience; no revise round warranted.
- **O-2 (reconciliation item, not a per-cell defect).** Unit-level subject divergence:
  this cabol cell renders the minting purpose; the unit's pascard renders withdraw,
  adabasic spending, karda/cardalog nothing. Each cell discloses its own choice in
  place (the cabol banner's "Subject choice" paragraph is thorough); per the W7
  review law and CBL-29's near-miss record, cross-language reconciliation is the
  controller's item.
- **O-3 (observation).** The banner's precedent citations mix accepted artifacts
  (CU-092, CU-084, CU-089, CU-020, CU-007, CU-064, CU-145 — all ACCEPT in
  review-log.jsonl) with same-wave queued peers (CU-062, CU-114, CU-083). The queued
  status of the peers is disclosed in LIMITATIONS.md itself, and every surface form
  independently carries an accepted precedent (§2), so nothing rests on the peers.

## Checks run this session

1. `shasum -a 256` artifact + corpus source (both match; §0).
2. Full read of artifact (507 lines), source (1333 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, rubric, style guide, locked fixture LOCK.
3. `_build/install/default/bin/cabol parse <artifact>` from the repo root — exit 1,
   diagnostic identical to VERIFICATION.md (§6).
4. Column/tab/ASCII discipline script over the artifact (zero violations; layout
   matches LOCK).
5. Precedent mapping of all surface forms against coverage.jsonl accepted states +
   review-log.jsonl verdicts + direct reads of CU-092, CU-027, CU-089, CU-213, FC04,
   FC05, FC06.
6. Support-module verification in the pinned corpus checkout (types/peg-in.ak,
   types/general.ak, utils.ak).
7. Phase 8 authority extraction (LD-C3 Locked wording, LD-C4, FAM-2).
8. units.jsonl CC-0226 row read (license unknown + W7 promotion record);
   coverage.jsonl lane/state read; `git cat-file -t` on the base commit.

## Not checked (stated honestly)

- No dune build/make (prohibited by the ask); the parse gate used the existing
  `_build/install/default/bin/cabol` binary as instructed.
- The four sibling-language artifacts of unit CU-226 were not reviewed here (their
  own dossiers own them); only their header purpose lines in SOURCE.md were read.
- The runtime semantics of the CALL probes was not executed (impossible pre-lock);
  their behaviour is credited only through campaign attestation (accepted precedents
  and the CU-089 record), not through execution.
- The underlying license question was settled by user ruling (2026-09-30) and was
  not re-litigated; the disclosure alone was judged, per the ask.
