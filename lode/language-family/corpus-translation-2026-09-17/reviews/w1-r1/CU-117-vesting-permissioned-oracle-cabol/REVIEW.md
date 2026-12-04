# REVIEW — CU-117-vesting-permissioned-oracle x cabol (W1 round 1)

**VERDICT: ACCEPT** — recorded disposition: **accepted-pending-route** (route
rejects locked forms at the baseline pin; A6 confirmed: `a6_confirmed: true`).
Zero blocking findings in the six rubric classes; four non-blocking
observations (O-1..O-4) for controller integration.

- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.cabol`
- artifact sha256: `9e789690b6f6b4278beb01d33a4752036a87999b802aa6e69e35bd3c8e7eaf9d` (verified, matches ask + `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-117 cabol row `artifact_sha256`)
- corpus row: CC-0117, license `unknown` (user promotion decision recorded in `catalogue-map.jsonl`, commit `e7d9a30f7`)
- source of record: `cardano-apexpool/opshin-smart-contract-examples` @ `686fa1a8fa2bb895400044f5a03e1df07d7022ce`, `vesting_oracle_fee/vesting/contract.py`
- source sha256: `d9c5f49170301048149b3e7cae3645645bec76dbc1b0b84f91cd22bf476b6f61` (verified against the local snapshot file — matches ask, SOURCE.md:9, catalogue-map.jsonl, units.jsonl)

## Reviewer identity

- model `qwen3.8-max` (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh
  context, reasoning xhigh — per the 2026-09-22 review-provider substitution
  direction (AGENTS.md).
- reviewer date: 2026-09-22 as pinned by the review ask; the environment clock
  during this session read 2026-09-23 (noted for the record, see O-3).
- campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review
  round 1 (campaign plan T-14/T-21). Reviewer is not the author; the
  translator's self-report was not in the repo, not requested, not
  reconstructed. SOURCE.md/LIMITATIONS.md were audited as controller-assembled
  claims and credited only where independently verified.
- This is the artifact's first review round: header `reviewer: queued`
  (artifact:12) is correct per CBL-30(1).

## Class scores

| # | Class | Result |
|---|---|---|
| 1 | Fidelity (blocking) | **PASS** — full traceability table below; gaps recorded, none silent |
| 2 | Surface legality (blocking) | **PASS** — every form LOCK/FC/grammar/fixture/accepted-precedent sanctioned (A3 by sanction, not route) |
| 3 | Idiomaticity (quality) | **PASS** — reads as the LOCK/CU-112/CU-005 locked-surface family; nothing to rewrite |
| 4 | Honesty (blocking) | **PASS** — every testable companion claim verified; one wording imprecision recorded as O-1 (non-blocking, disclosed corner, CU-005 precedent) |
| 5 | License/provenance (blocking) | **PASS** — all A1 tokens present and correct; O-2/O-3 non-blocking, controller-owned |
| 6 | Parse evidence (blocking) | **PASS** — VERIFICATION.md record matches my independent reproduction byte-for-byte on the first diagnostic line |

## 1. Fidelity (PASS)

Source read in full (96 lines). Complete policy-element mapping:

| Source (contract.py) | Artifact | Status |
|---|---|---|
| `VestingParams` datum, 6 fields in order source/beneficiary/fee_address/fee/deadline/limit (:17-22) | `04 SOURCE-PKH/BENEFICIARY/FEE-ADDRESS/FEE-AMOUNT/DEADLINE/ORACLE-LIMIT` (:116-121), same order under `TAG 0 OPTIONAL` (:115) | translated; field typings per LOCK forms |
| spending purpose (3-arg `validator(datum, redeemer, context)` :51-55) | header `* purpose: spending` (:8); `02 SPENDING-INFO USAGE DATA TAG 1.` (:108); no `SCRIPT-PURPOSE` (CBL-04 locked-linkage law) | purpose preserved (A9), never swapped |
| `ClaimRedeemer CONSTR_ID = 0` (:41) | `WHEN CONSTR 0 ()` (:132) | translated |
| `RefundRedeemer CONSTR_ID = 1` (:47) | `WHEN CONSTR 1 ()` (:143) | translated |
| beneficiary ∈ signatories (:61-63) | `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:137-138) — LOCK:48-49 form | translated, no strengthening (CBL-26) |
| `contains(make_from(deadline), valid_range)` (:64-66) | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER DEADLINE OF VESTING-DATUM` (:139-140) | translated; CBL-27 pins opshin `contains(make_from(d), r)` INCLUSIVE → `IS AT OR AFTER`; independently corroborated below |
| fee leg: output scan, credential-hash equality, `value.get(b"",{b"":0}).get(b"",0) >= fee` (:70-78) | gap → fail-closed `REJECT BECAUSE "FEE AND ORACLE CONDITION CANNOT BE VERIFIED"` (:141-142) | recorded LIMITATIONS:21 (CBL-25 dynamic-count scan gap; PubKeyHash/ScriptHash credential union has no single-TAG spelling; lovelace in Map-kind Value has no locked reader) |
| oracle leg: reference_inputs scan, `NoScriptHash` + `SomeOutputDatum` + `PublishParams.info > limit` (:82-91) | same fail-closed REJECT (:141-142) | recorded LIMITATIONS:22; `PublishParams` shape (:25-36) documented in banner (:36-39), never decoded — matching the source, where only the gapped leg decodes it |
| refund: `datum.source ∈ signatories` alone, no deadline (:92-93) | `WHEN CONSTR 1 ()` → `VALIDATE SIGNATURE OF SOURCE-PKH OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:146-147), then fall-through `ACCEPT` (:151) | translated exactly |
| else: `assert False, "Wrong redeemer"` (:94-95) | `WHEN OTHER REJECT BECAUSE "WRONG REDEEMER"` (:148-149) | translated |
| non-optional datum decode (opshin fails when absent) | `IF VESTING-DATUM IS NOT OMITTED ... ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (:130,152-154) — LOCK:47,53-55 shape | translated |
| assert message literals (:63,66,77,78,91,93,95) | not carried verbatim (no on-chain effect) | disclosed LIMITATIONS:22 ("no direct counterpart") |

Posture: CBL-28 rung (b) fail-closed for the CLAIM arm, choice recorded with
the net acceptance relation sentence (LIMITATIONS:23: "CLAIM strictly stronger
than source...; REFUND identical...; unknown redeemer identical...; artifact
never accepts a tx the source rejects") as CBL-28 requires. The rung-(b)
condition ("accepting would authorize unverified state transitions") is
satisfied on the merits: dropping the fee/oracle legs would release vested
funds with no fee paid and no oracle permission. The lane flagged the
divergence from CU-005's rung-(a) precedent honestly (LIMITATIONS:30); rung
(b) is the authority-sanctioned choice here, and reject-all-claims with an
identical refund arm keeps value recoverable via REFUND for every datum that
decodes (see O-1 for the one disclosed decode-width corner).

Independent corroboration of the inclusive time-fence reading:
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/opshin/ledger/interval.py:79-104`
— `make_from(d)` returns `[d, +∞)` with closed flag `TrueData()` ("including
the given time"), and `contains(a, b)` accepts `lower == 0` (equal lower
bounds) → whole range at-or-after `d`. Scope caveat: this snapshot is
OpShin/opshin @ `870817746fec`; the CU-117 pin vendors no opshin (only
`vesting_oracle_fee/requirements.txt`, `opshin==0.14.0`) — the binding
authority is CBL-27's by-helper pin, which the artifact follows (O-4).

## 2. Surface legality (PASS — judged by sanction, not route)

- **LINKAGE skeleton byte-identical to LOCK.** `diff <(sed -n '83,121p' artifact) <(sed -n '9,43p' test/family/locked_fc01/family_vesting_claim.cabol)`: the only deltas are (a) two `*>` comment tails annotated `(gap)` / `(fee scan; gap)`, (b) two banner comment lines renamed to `VestingParams`, (c) the datum's two LOCK fields expanded to the source's six, using only LOCK-attested forms: `PIC X(28) USAGE PAYMENT-KEY-HASH` (LOCK:41-42), `USAGE POSIX-TIME` (LOCK:43), `USAGE INTEGER` (LOCK:37), and `PIC X(28) USAGE BYTE-STRING` (LOCK:36 uses X(32); the X(28)+BYTE-STRING pairing is verbatim in accepted CU-005 `.cabol:108` `04 ASSET-POLICY PIC X(28) USAGE BYTE-STRING.`). TxInfo field order/positions unrenumbered (CBL-09). LOCK sha re-verified: `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` = style-guide pin.
- **PROCEDURE forms.** `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45, CBL-06); `IF VESTING-DATUM IS NOT OMITTED` (LOCK:47, CBL-13); `VALIDATE SIGNATURE OF x OF y USING TX-INFO OF SCRIPT-CONTEXT` (LOCK:48-49, CBL-17); `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER DEADLINE OF VESTING-DATUM` (LOCK:50-51, CBL-18/27); `ACCEPT` (LOCK:52); `REJECT BECAUSE "<literal>"` (LOCK:54, CBL-07, three distinct literals); `END-IF.` (LOCK:55); `END CONTRACT CU-117-VESTING-ORACLE.` (LOCK:56, CBL-01/20 — derives from the unit id like accepted CU-112's `CU-112-VESTING`).
- **EVALUATE MATCHING dispatch.** `EVALUATE MATCHING REDEEMER` (:131) — simple-identifier scrutinee, matching `src/parser/parser.mly:1625` (`EVALUATE MATCHING scrutinee = IDENTIFIER`); the pilot round-1 REVISEs of CU-017/CU-019 cabol were exactly for *qualified* scrutinees (review-log first findings: "qualified EVALUATE MATCHING scrutinee... parser.mly:1625 allows only simple scrutinee") — CU-117 is on the sanctioned side. Nullary `WHEN CONSTR 0 ()`/`WHEN CONSTR 1 ()` — `parser.mly:1639-1642` `separated_list(COMMA_DELIM, constr_bind)` admits the empty list; fixture-attested at `test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol:29` (`WHEN CONSTR 2 ()`); redeemer-position scrutinee fixture-attested at `test/contracts/blaster_redeemer_tag_accepts_theorem_test.cabol:22` (`EVALUATE MATCHING TAG-REDEEMER`); WITH-binding family is CBL-15/FC05:68-88; the identical skeleton (`EVALUATE MATCHING REDEEMER` inside `IF ... IS NOT OMITTED`, `END-EVALUATE / ACCEPT / ELSE / REJECT / END-IF.`) is in accepted CU-005 `.cabol:118,149-155` (pilot-r1 ACCEPT, a6_confirmed true, review-log.jsonl). `WHEN OTHER` present (CBL-14). LIMITATIONS:27 states this provenance accurately and I verified the cited CU-005 LIMITATIONS lines 31 and 36 say exactly what is claimed.
- **Header/banner.** CBL-01 four divisions fixed order ✓ (:13,77,80,123); CBL-03 provenance in IDENTIFICATION + col-7 banner with all A1 fields ✓ (:1-16; identical placement/shape to accepted CU-112 `.cabol:1-16`); CBL-04 — no `SCRIPT-PURPOSE.` on a tagged-linkage artifact (grep: none), purpose in banner `* purpose: spending` ✓, no `MINTING-POLICY-OF` (grep: none), no fabricated policy id; CBL-24 single self-contained file, no COPY/imports/embedded UPLC ✓.
- **Layout/leakage.** CBL-02: awk column scan — every line has `*` or space at col 7 (only blank lines flagged; LOCK has the same blank lines), level-01/02 in Area A col 8, deeper levels indented exactly as LOCK; no tabs (`grep -n "$(printf '\t')"`: none). Foreign-syntax scan of non-comment lines (`tx_info|datum\.|context\.|::|==|!=|&&|\|\||def |lambda|isinstance|assert`): only false positive `SCRIPT-CONTEXT.` on :123. No Python/Aiken/Haskell spellings in code (CBL-12); opshin terms appear only in comment prose as required grounding for the CBL-27 mapping (banner :44-47).
- **A6 route behavior.** Reproduced rejection lands on :84 `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` at 84:36 — the locked tagged positional LINKAGE boundary itself, i.e. the same construct LOCK is rejected for at 10:36 (`Error: Unknown keyword '0'`, HARNESS.md "Baseline route evidence"). The rejection therefore stems from a LOCK-sanctioned form, not from unsanctioned syntax; since the route stops at :84, all forms above were judged by sanction (this section), satisfying the ask's A6 clause "every locked-surface form the artifact uses is authority-sanctioned AND the parse failure is reproduced and logged".

## 3. Idiomaticity (PASS)

Reads as the locked-surface family (LOCK/CU-112/CU-005): institutional
narrative banner documenting datum/redeemer/policy/posture in FC05 long-form
style (CBL-03 DO); verb-noun paragraph `VALIDATE-VESTING` (CBL-20, same name
as FC01:35); per-field `*>` annotations (CBL-23); word relationals only
(CBL-13); distinct reason literals (CBL-07); no scratch data needed, so no
WORKING-STORAGE (nothing hidden in LINKAGE, CBL-21). No non-idiomatic-but-
legal constructs to cite; no rewrite suggestions.

## 4. Honesty (PASS — O-1 non-blocking)

Every testable claim audited against reality, none credited as proof:

- SOURCE.md cabol section: artifact path exists, sha matches; "Purpose (source): spending" ✓ (source is a 3-arg spending validator); "Provenance verified by lane: yes" — independently re-verified here (source sha matches the pinned file byte-for-byte).
- LIMITATIONS.md cabol section: all `contract.py` line cites correct (fee leg :70-78 ✓, oracle leg :82-91 ✓, refund :92-93 ✓, wrong redeemer :94-95 ✓, literals :77/:78/:91 ✓); CBL-25/26/27/28/30 characterizations accurate; CU-005 LIMITATIONS:31,36 citation verbatim-accurate; the lane-uncertainty list (posture divergence from CU-005, nullary-form provenance, X(28) narrowing, lane-token conflict) is candid and matches what I found.
- VERIFICATION.md cabol entry: command/exit/state/diagnostic all match my independent reproduction (class 6 below). No fake data.
- The posture choice and the CLAIM-rejects-everything consequence are stated plainly in both banner (:66-75) and LIMITATIONS (:21-23) — no overstated "faithful translation" claim for the gapped legs.
- O-1 (below) is a wording imprecision in an already-disclosed corner, not a missing limitation or fabricated evidence; it does not meet the REJECT bar (rubric §2) and matches the disclosure class accepted in CU-005 r1.

## 5. License/provenance (PASS — O-2/O-3 non-blocking)

Header A1 tokens (:1-12) checked one by one against the ask and the ledgers:
unit-id ✓; corpus-row CC-0117 ✓ (catalogue-map.jsonl `contract_id`);
source-repo ✓; source-commit `686fa1a8fa2bb895400044f5a03e1df07d7022ce` ✓
(catalogue + directory pin); source-path ✓; source-sha256 ✓ (independently
computed); license `unknown` ✓ (catalogue: licenses dir
`licenses/cardano-apexpool/opshin-smart-contract-examples/686fa1a8fa2b/`
verified empty; snapshot repo root has only README.md + vesting_oracle_fee, no
LICENSE-like file; A8 satisfied by the recorded user promotion decision
"PROMOTED 2026-09-23: explicit user license decision (directive 'all'...)" in
catalogue-map.jsonl/units.jsonl, commit `e7d9a30f7`); base-commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (= campaign base of this ask);
date 2026-09-22 (O-3); lane `w1-cc-0117-cabol` (O-2); reviewer `queued` ✓
correct for a first-round artifact (CBL-30(1); the ask's rule: filled tokens
only on artifacts already through an earlier round — this one has none).
SOURCE.md carries row id, repo, pin, path, source sha256, license, base
commit, date, per-language artifact paths ✓.

## 6. Parse evidence (PASS)

VERIFICATION.md (:17-21) records for cabol: command `dune exec cabol -- parse
<artifact>` (via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic beginning
`...CU-117-vesting-permissioned-oracle.cabol:84:36: ...cabol:84:36: Syntax
error` — identical to the first diagnostic line quoted in the review ask.

My reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.cabol
examples/.../CU-117-vesting-permissioned-oracle.cabol:84:36: examples/.../CU-117-vesting-permissioned-oracle.cabol:84:36: Syntax error

  84 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'
EXIT: 1
```

(first line byte-identical to the recorded diagnostic, including the doubled
path prefix; full text also matches VERIFICATION.md's `Error: Unknown keyword
'0'`). Matches HARNESS.md's baseline evidence for LOCK (cabol `:10:36`,
`Unknown keyword '0'`) — the mechanical state `parse-rejected-route-prelock`
is correctly assigned and is evidence, not a defect (A5/A6). The binary
existed and ran; no build was needed or performed (none run per the ask).
coverage.jsonl's CU-117 cabol row agrees: `parse_exit: 1`,
`parse_state: parse-rejected-route-prelock`, same diagnostic,
`gate_verdict: OK`.

## A6 determination

`a6_confirmed: true`. (a) Every locked-surface form the artifact uses is
authority-sanctioned — LOCK byte-identity for the LINKAGE/VALIDATE/ACCEPT/
REJECT/END skeleton; parser.mly:1625-1643 + repo fixtures + accepted CU-005
for `EVALUATE MATCHING REDEEMER` with nullary `WHEN CONSTR n ()`; FC01/CBL-03
+ accepted CU-112 for the banner shape; CBL-27 for `IS AT OR AFTER`. (b) The
parse failure is reproduced by me and logged in VERIFICATION.md with matching
exit/diagnostic. The rejection stems from the locked tagged-LINKAGE boundary
that LOCK itself is rejected for, not from any unsanctioned construct.
Disposition: **accepted-pending-route**, re-verify at the wave integration
gate per HARNESS.md.

## Findings (all non-blocking observations)

- **O-1 (class 4, minor — wording imprecision in a disclosed corner).** LIMITATIONS.md:24 says a fee_address of non-28 length "rejects at decode instead of failing the fee scan — same net reject, different path", and LIMITATIONS.md:23 / banner :69-71 generalize "value is never stranded (publisher can always refund)". Both hold for CLAIM but not for the corner itself: the `PIC X(28)` decode rejection (artifact:118) fires before redeemer dispatch, so for a datum whose `fee_address` (unbounded `bytes`, contract.py:19) is not 28 bytes, the artifact also rejects the REFUND the source would accept (contract.py:92-93 checks only `datum.source ∈ signatories`). The narrowing and its decode mechanism are disclosed, the direction is fail-closed (the "never accepts a tx the source rejects" claim survives), and accepted CU-005 r1 carries the same disclosure class (CU-005 LIMITATIONS:29 "marginally stricter ... for malformed-length values"). Suggested exact correction at integration (controller/reconcile, not a revise lane): append to the LIMITATIONS cabol entry — "the decode rejection precedes redeemer dispatch, so REFUND is also fenced for datums whose fee_address is not 28 bytes; 'same net reject' holds for CLAIM only, and 'publisher can always reclaim' holds for datums that decode". Semantics assumed as recorded (decode-time width rejection per CU-005:29/CU-117:24); not executable on the pre-lock route.
- **O-2 (class 5, minor — controller-owned lane-token scheme).** Header `* lane: w1-cc-0117-cabol` (artifact:11) vs coverage.jsonl `"lane": "w1-cu-117-cabol"` vs CBL-30(2)'s unit-based prescription ("the pilot's CC-row-based ... header ids are retired"). The token is wave-uniform (24/24 W1 cabol headers read `w1-cc-NNNN-cabol`, grep census), the lane disclosed the conflict and flagged it to the controller (LIMITATIONS:28), and the governing precedent pilot-t17 S-9 (reviews/pilot-t17/REVIEW.md:424-427) dispositions exactly this header-vs-coverage scheme mismatch as "keep it at the integration gate" — already queued at STATUS.md:55. Not a per-artifact REVISE: penalizing one cell for a controller work-order/style-guide conflict, wave-wide, would contradict the recorded S-9 disposition and burn a revise round (L-5 max 2) without fixing the scheme. Caveat: the W1 authoring work-order text is not in the repo; the "work order mandates" claim is corroborated only by the wave-wide uniformity.
- **O-3 (class 5, minor — date token).** Header `* date: 2026-09-22` (artifact:10) vs SOURCE.md:12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`; the W1 authoring commit `6697c680e` is dated 2026-09-23. The header value is uniform across all 34 corpus cabol artifacts (grep census: 34 × `date: 2026-09-22`) and the lane states it is ask-pinned (LIMITATIONS:30); SOURCE.md is controller-assembled. Controller should reconcile which token A1's "translation date" means at the integration gate; the artifact side is consistent and disclosed.
- **O-4 (informational — corroboration scope for CBL-27).** The pinned apexpool repo vendors no opshin library (only `vesting_oracle_fee/requirements.txt`: `opshin==0.14.0`); my independent check of `contains`/`make_from` inclusivity read the corpus snapshot `repositories/OpShin/opshin/870817746fec/opshin/ledger/interval.py:79-104` (the CU-112 pin), which may not be byte-identical to 0.14.0. The binding authority is CBL-27's by-helper pin (style-guide v1.1, grounded in T-17 F-1/F-2), which the artifact follows; no action needed.

## Checks run (this session)

1. `shasum -a 256` — artifact (matches ask/coverage `9e7896…eaf9d`), corpus source file (matches ask/SOURCE.md/catalogue/units `d9c5f4…6f61`), LOCK (`e04afa5e…` = style-guide pin), PHASE8-DESIGN-ACTIONS.html (`454ed2ab…f9bf4` = style-guide pin prefix).
2. Read contract.py in full (96 lines); built the §1 mapping table line-by-line.
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.cabol` → exit 1, diagnostic recorded in §6 (the ask-named gate, run at the named scale; no dune build/make run — binary present).
4. `diff <(sed -n '83,121p' artifact) <(sed -n '9,43p' LOCK)` — LINKAGE block identity.
5. `src/parser/parser.mly:1610-1680` — EVALUATE MATCHING/WHEN CONSTR/WHEN OTHER productions (simple scrutinee; nullary binds legal).
6. Fixtures read: `test/contracts/blaster_redeemer_tag_accepts_theorem_test.cabol:18-32`, `blaster_redeemer_field_tag_accepts_theorem_test.cabol:24-34` (`WHEN CONSTR 2 ()`, nested `END-EVALUATE` unpunctuated), `ux_evaluate_matching_binders.cabol` (full).
7. Precedent artifacts read: CU-005 `.cabol:118-155` + LIMITATIONS:25-40 (citation lines 31/36 verified verbatim); CU-112 `.cabol:1-16,75-87`; FC01 and FC05 `ref.cabol` (full).
8. Ledgers (read-only): coverage.jsonl CU-117 rows (all 5 languages), catalogue-map.jsonl + units.jsonl CC-0117 rows, review-log.jsonl (all cabol verdicts + pilot-r1 CU-005/CU-112 rows), STATUS.md:55, pilot-t17 REVIEW.md:410-440 (S-7/S-9).
9. `interval.py:79-114` (corpus OpShin snapshot) — contains/make_from inclusivity.
10. Column/tab/foreign-syntax scans of the artifact (awk col-7 scan; tab grep: none; leak grep: clean).
11. Header censuses: `grep -h "\* lane:"` across all corpus cabol artifacts (24 × `w1-cc-NNNN-cabol`, 5 × `pilot-cc-…`, 1 × `smoke-cabol`); `grep -h "\* date:"` (34 × `2026-09-22`).
12. License evidence: snapshot repo root listing (no LICENSE-like file), `licenses/cardano-apexpool/opshin-smart-contract-examples/686fa1a8fa2b/` (empty), `vesting_oracle_fee/requirements.txt` (`opshin==0.14.0`).
13. HARNESS.md (full), REVIEW-RUBRIC.md (full), sections/cabol.md (full, CBL-01..CBL-30), Phase 8 HTML (targeted greps: ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]; tag-0/tag-1 arity statements; no EVALUATE MATCHING syntax content — that sanction rests on CBL-14/15 + FC05 + parser + fixtures).
14. `git log -1 --format="%ci %s"` on `6697c680e` / `e7d9a30f7` (dates for O-2/O-3 context).

## What I did NOT check

- No compile/UPLC emit/execution or semantic test of the artifact (route is pre-lock and rejects at :84; builds prohibited by the ask). Route behavior beyond the single `parse` invocation was not exercised.
- The W1 authoring work-order text (not found in the repo) — the lane's "work order mandates w1-cc-0117-cabol / date 2026-09-22" claims are corroborated only by wave-wide header uniformity, not by the WO itself.
- Decode-time width-rejection semantics of `PIC X(28) USAGE BYTE-STRING` (O-1) assumed as documented in the accepted record; not executable.
- opshin 0.14.0's own interval.py (not vendored at the CU-117 pin; no network fetch attempted) — see O-4.
- The four sibling-language artifacts of this unit (.abas/.clog/.karda/.pascard) and their VERIFICATION.md rows — out of scope for this single-artifact review (pascard's `parsed-clean` row was read only as ledger context).
- Translator self-report: absent from the repo by design; not requested or reconstructed (bias control, plan §9).
- Ledger writes: none performed (all ledger access read-only); my only writes are this dossier's REVIEW.md and SHA256SUMS.
