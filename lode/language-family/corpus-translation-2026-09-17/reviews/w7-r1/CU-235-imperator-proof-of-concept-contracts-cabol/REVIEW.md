# REVIEW — W7 round 1 — CU-235-imperator-proof-of-contract-contracts × cabol

**Verdict: ACCEPT (accepted-pending-route per A6)**

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.cabol`
  (sha256 `3fd66b4ce76560fbf484f185c2f401d58af86ae7f0f7f1d062db6da1e609c0ca`, re-verified below)
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth-substitution
  direction (CLAUDE.md) after the Kimi allowance was exhausted. Work-order date 2026-09-30;
  review session 2026-10-02. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W7 review round 1 (campaign plan T-21). Reviewer is not the author lane.
- a6_confirmed: **true** — every locked-surface form in the artifact is LOCK/PHASE8-sanctioned
  (verified line-by-line against `test/family/locked_fc01/family_vesting_claim.cabol`), and the
  pre-lock parse failure was reproduced and logged by this reviewer (exit 1, same diagnostic).

## Six rubric classes

### 1. Fidelity — PASS

The pinned source `validator.pluto` (read in full; sha256 verified) is the imperator compiler's
Pluto output. Hand-decoded against its readable twin `validator.imp` (read in full, 17 lines,
same pinned commit) the policy is exactly:

- `main := function(pkh, _, ctx)` (validator.imp:1) — first applied arg carries the beneficiary
  key hash (datum position of the PlutusScriptV1 spending ABI), redeemer `_` never dereferenced
  by the body, ctx third. The pluto's environment accessor confirms: `0x706b68`="pkh"→p0,
  `0x5f`="_"→p1, `0x637478`="ctx"→p2.
- Name dispatch `x ==b 0x6d61696e` ("main") else `Trace "VNI" (Error ())` — compiler ABI
  wrapper; README.md:60 shows the identical wrapper around the pure-arithmetic showcase demo,
  confirming it is compiler machinery, not policy.
- `tx_info := fields(ctx)[0]` (imp:2; pluto: UnConstrData+SndPair index 0 — V1 ScriptContext
  Constr 0 [TxInfo, Redeemer]); `tx_sigs := fields(tx_info)[7]` (imp:3 — V1 TxInfo position 7
  is txInfoSignatories: inputs, outputs, fee, mint, certs, wdrls, range, **signatories(7)**).
- `valid_sigs := 0`; fold over tx_sigs: per element trace "checking sig", `if (sig =d pkh)`
  then trace "sig valid", `valid_sigs + 1` (imp:5-12); trace "found sigs" (imp:4).
- `if (valid_sigs <i 1) { trace("beneficiary sig missing"); error(); } noelse return ()`
  (imp:13-17; literal strings and the `!Trace "OOB"` index-guard arm all present verbatim in
  the pluto term).

Artifact mapping (artifact lines 201-207): count ≥ 1 over Data-equality tests **is exactly**
membership of the datum-carried key in the signatory list → `SIGNATORY PIC X(28) USAGE
PAYMENT-KEY-HASH OCCURS DYNAMIC` (artifact:157-159) + `VALIDATE SIGNATURE OF BENEFICIARY OF
SPENDING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (artifact:202-203). PHASE8 defines this exact
semantics: "VALIDATE SIGNATURE tests whether the full beneficiary key hash is in that signatory
list. It does not perform a new cryptographic signature operation." (verified verbatim in the
PHASE8 HTML). CBL-17 forbids hand-rolling the scan; the accepted-pending-route CU-231 precedent
(W6 r1 ACCEPT, coverage.jsonl) maps the same pluto membership policy identically.

Every deviation is recorded in LIMITATIONS.md (cabol section) and matches reality:
- Datum encoding delta (bare bytestring vs `Just = Constr 0 [payload]`, PHASE8-verified:
  "OPTIONAL ... accepts exactly Nothing = Constr 1 [] or Just = Constr 0 [payload]") — disclosed
  fail-closed at the boundary decode; identical to the accepted CU-231 disclosure.
- Datum-absence REJECT branch = the locked envelope's explicit absence path, distinct reason
  literal (CBL-07); V1 spending always binds a datum so unreachable on-chain — correctly framed.
- Traces "found sigs"/"checking sig"/"sig valid" + OOB arm dropped (observational; all verified
  present in source, so nothing else was silently dropped).
- "beneficiary sig missing" literal banner-preserved; no ON-failure phrase exists on the locked
  surface (PHASE8: CABOL "must not borrow" the INVALID spelling) — CU-231 posture.
- Name dispatch has no locked counterpart; entry ABI via `PROCEDURE DIVISION USING
  SCRIPT-CONTEXT` — recorded.
- Era mapping V1 position 7 → locked V3 sixteen-field layout — recorded (LOCK:10-29; CU-031 /
  CU-231 precedent).
- Net acceptance relation sentence present (CBL-28), correctly scoped: policy-identical, one
  disclosed fail-closed encoding delta — the exact accepted CU-231 phrasing.

No policy-bearing literal, branch, operator, or state transition of the source is missing,
altered, or inverted. Purpose `spending` is preserved (A9) and honestly grounded: I verified
`validator.plutus` declares `"type": "PlutusScriptV1"` and `validator.addr` is a testnet script
address (`addr_test1wzkx…`) — both in the pinned tree; the pinned pluto term itself is
purpose-agnostic, and the inference is disclosed in banner and LIMITATIONS.

### 2. Surface legality — PASS

Every code line is sanctioned. Structural diff of the artifact's LINKAGE block against LOCK
(code lines only, names normalized) yields exactly two deltas: (a) `04 BENEFICIARY PIC X(28)
USAGE PAYMENT-KEY-HASH.` on one line where LOCK:41-42 splits it over two — the accepted CU-231
form (CU-231:159) is identical to the artifact's; (b) no `DEADLINE` field — correct, this policy
has no time leg. All other lines one-to-one identical in indentation and tokens (10/13/16-space
data-item indents match LOCK exactly; divisions/paragraphs in Area A col 8; sentences Area B;
comments col 7; `*>` inline tails on FILLER lines — CBL-02/CBL-23). Vocabulary sweep found only
LOCK/FC-sanctioned keywords; no cross-language leakage (CBL-12); no `SCRIPT-PURPOSE.` — correct
on the locked tagged LINKAGE per CBL-04/LD-C3 ("TAG 1 on SPENDING-INFO is the one purpose
declaration ... SCRIPT-PURPOSE cannot accompany this linkage description" — PHASE8, verified);
no invented syntax, no imports, no embedded UPLC (A7). `IF … IS NOT OMITTED`, `OPTIONAL`,
`USAGE DATA TAG n`, `OCCURS DYNAMIC`, `POSIX-TIME-RANGE`, `ACCEPT`/`REJECT BECAUSE`/`END-IF.`
are all LOCK:10-56 forms.

Multi-program row / subject selection: the subject is pinned by source-path (units.jsonl CC-0235
`source.path: examples/validator/validator.pluto`), not lane-selected; the banner nonetheless
discloses the row's other programs (showcase.imp, fibonacci.imp, fibonacci_rec.imp — I read the
first two: pure arithmetic demos, no on-chain policy) and why they are not the subject — CBL-29
disclosure exceeds requirement. Lane-id spelling `w7-cu-0235-cabol` matches coverage.jsonl
exactly and is the uniform W7 wave convention (`w7-cu-NNNN-<lang>` across all W7 rows) — the
`wave-<slug>` form in CBL-30(2) is the W6 spelling; the rule's operative anchor ("matching
coverage.jsonl") holds, and the delta is disclosed in LIMITATIONS. Not a finding.

### 3. Idiomaticity — PASS

Reads like LOCK/CU-231: banner with leg-mapping and numbered policy steps (FC04:49-70
convention), `CONTRACT-ID. CU-235-IMPERATOR-VALIDATOR.` derived from the unit id (CBL-20),
verb-noun paragraph `VALIDATE-BENEFICIARY.` (CBL-20), qualified `OF` access (CBL-12), distinct
reason literal on the reject branch (CBL-07), single self-contained file (CBL-24). Separator
comment lines `      *` (bare col-7 asterisk) inside the file where LOCK has blank lines match
the corpus convention (CU-231 uses 17 of them). No non-idiomatic-but-legal constructs found.

### 4. Honesty — PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited:
- validator.imp line citations imp:1,2,3,4,5-12,7,9,13-16,17 — all verified correct against the
  file read in full.
- Sibling files and their non-contract nature — verified (read showcase.imp, fibonacci.imp).
- README claims (imperator = PoC imperative language compiling to pluto/UPLC; the identical
  name-dispatch wrapper) — verified at README.md:1-14 and the showcase compile listing.
- `.corpus-provenance.json license_files: []` — verified; consistent with `license: unknown`.
- PHASE8/LD-C3 quotes (VALIDATE SIGNATURE membership semantics; OPTIONAL Constr 0; successive
  fields in source order; TAG 1 one-purpose rule) — all verified verbatim in the authority.
- CU-231 precedent status — verified accepted-pending-route (W6 round 1 ACCEPT) in coverage.jsonl.
- "No parser/build executed (lane interlock)" — consistent with VERIFICATION.md attributing the
  gate run to the controller; not overstated as lane-run.
- Net-relation sentence and encoding-delta framing — accurate, no overstated fidelity.
No missing limitations, no fabricated verification data. The LIMITATIONS'
"uncertainties" paragraphs are candid (purpose inference basis, lane-id reconciliation,
directory-sharing note).

### 5. License / provenance — PASS

Header carries all A1 fields: unit-id, corpus-row CC-0235, repo OpShin/imperator, pin
d9e7464b39f5cd9dec57b680ad29d1f57b31a8c2, path, source sha256 (matches my verification of the
pinned file), license, base commit, date, lane, reviewer. License `unknown` is recorded verbatim
per units.jsonl (`"license": "unknown"`) and the row's promotion trail (PROMOTED 2026-09-23,
explicit user license decision; W7-makeup-selection.md) — the disclosure is exactly what the
ask's license caveat requires; never upgraded or invented. Reviewer field reads `queued` —
correct for a first-round artifact (no earlier review round on this artifact).

### 6. Parse evidence — PASS (reproduced by this reviewer)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse \
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.cabol
```

Output (verbatim first lines): `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.cabol:147:36` … `Error: Unknown keyword '0'` with the caret at the `0` of `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — **exit 1**. This reproduces VERIFICATION.md (exit 1,
parse-rejected-route-prelock, first diagnostic identical to its 160-char-truncated record) and
matches the style guide's A6 baseline for LOCK itself (`Error: Unknown keyword '0'`, there at
10:36 — here at the artifact's own first TAG line 147:36). The rejection is the documented
pre-lock route rejecting a sanctioned locked form — evidence, not a defect (rubric §5), so the
artifact is ACCEPT with accepted-pending-route recording.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form used (`USAGE DATA TAG n`, `OPTIONAL` +
`IS NOT OMITTED`, `OCCURS DYNAMIC` typed USAGEs, qualified `VALIDATE SIGNATURE … USING TX-INFO
OF SCRIPT-CONTEXT`) is sanctioned by LOCK:10-56 and PHASE8 (both verified this session); (b)
the parse failure was reproduced and logged above and in VERIFICATION.md.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` artifact → `3fd66b4c…c0ca` (matches ask pin); corpus source
   `validator.pluto` → `177b2b48…7073` (matches expected); LOCK exemplar → `e04afa5e…e3c`
   (matches style-guide pin).
2. Read in full: validator.pluto, validator.imp, artifact, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK exemplar, CU-231 cabol precedent.
3. Parse gate reproduced (command and output above; exit 1).
4. PHASE8 HTML greps: VALIDATE-SIGNATURE membership sentence, OPTIONAL Constr-0/Constr-1 rule,
   LD-C3 successive-fields rule, TAG-1/SCRIPT-PURPOSE rule — all verbatim-verified.
5. Ledger reads (read-only): units.jsonl CC-0235 row; coverage.jsonl CU-235 ×5 rows (lane ids,
   review state) and CU-231 cabol row (accepted-pending-route); W7 lane convention sweep.
6. Column/structure: programmatic indent + vocabulary sweep; code-line structural diff vs LOCK.
7. Corpus tree reads: examples/ listing (siblings exist), validator.plutus type field,
   validator.addr, README excerpts, .corpus-provenance.json.

## What I did NOT check

- The unit's four sibling-language cells (pascard/adabasic/karda/cardalog) — other reviewers'
  scope; unit-level posture reconciliation across languages is the controller's, and here all
  five cells pin the same source and purpose (`spending`), so no divergence was observed in the
  companions.
- The substance of the user's 2026-09-30 license ruling (settled by the user; I judged the
  disclosure only, per the ask).
- Whether `_build/install/default/bin/cabol` (symlink → `default/src/cabol.exe`, present) is
  built from base commit `2c2700dcc` exactly — I never build (forbidden); it is the same
  installed-route path the style guide's own A6 verification uses.
- SOURCE.md's "5/5 provenance_ok" lane tally (not reconstructable; the pinned-source hash it
  rests on is independently verified).
- No corpus code was executed; corpus root only read.

## Findings

None blocking. Observations (no action required):
1. (idiomaticity, informational) One-line `04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.`
   vs LOCK's two-line split — CU-231 accepted-precedent form; consistent.
2. (provenance, informational) Lane id `w7-cu-0235-cabol` is the W7 wave spelling, not the
   CBL-30(2) `wave-<slug>` W6 spelling; it matches coverage.jsonl and is uniform across W7;
   disclosed in LIMITATIONS. Controller reconciliation item only.

**Verdict: ACCEPT** — record as accepted-pending-route (a6_confirmed, route rejects).
