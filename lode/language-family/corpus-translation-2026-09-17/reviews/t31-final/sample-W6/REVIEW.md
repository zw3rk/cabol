# T-31 closure spot-audit — sample W6 (final independent senior review)

**VERDICT: ACCEPT** — both sampled W6 cells hold on fresh six-class re-score.

- Cells: CU-233-julc-java-examples × cabol; CU-234-hebi-example-contracts × karda
  (deterministic hash-ordered closure sample, wave W6).
- Campaign plan Stage 4; this is the closure review before user acceptance.
- Per-cell verdicts: **CU-233 cabol ACCEPT** (all six classes pass);
  **CU-234 karda ACCEPT** (all six classes pass). Zero blocking findings.
  Four non-blocking bookkeeping/gloss observations recorded in §4 — none
  opens the campaign-level revise sweep; none requires an artifact change.

## Reviewer identity and laws

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md "Fourth review-provider substitution").
- Date 2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  working tree at final HEAD `0fd5ec61e` (controller bookkeeping commits past base;
  parse reproduction deliberately at HEAD binaries — any mismatch would have been a
  fresh finding; none occurred).
- Prior verdicts ("ACCEPT (W6 r2 FINAL)", "ACCEPT (W6 round 1)" in coverage.jsonl)
  treated as context, never credit; every class re-scored from the artifact, the
  corpus source, the authorities, and my own checks.
- Writes this session: ONLY this REVIEW.md and SHA256SUMS in this dossier. No
  ledger, src/, test/, Makefile, examples/, migration dossier touched; no dune
  build or make; no corpus code executed; `git` read-only.

## 1. Mechanical gates — reproduced byte-exact at HEAD

Binaries: `_build/install/default/bin/cabol` and `_build/install/default/bin/karda`
both present (symlinks to `_build/default/src/cabol.exe` and
`_build/default/src/karda/karda_main.exe`; targets exist, stamped Sep 30).

| cell | command (run this session, exact form) | result | recorded state |
|---|---|---|---|
| CU-233 | `_build/install/default/bin/cabol parse /Users/…/CU-233-julc-java-examples/CU-233-julc-java-examples.cabol` | **exit 1**; first diagnostic `error: [CABOL-SYNTAX-ERROR] /Users/…/CU-233-julc-java-examples.cabol:78:36` (`Unknown keyword '0'` on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`) | parse-rejected-route-prelock, diagnostic identical (VERIFICATION.md:14, coverage.jsonl) |
| CU-234 | `_build/install/default/bin/karda check /Users/…/CU-234-hebi-example-contracts/CU-234-hebi-example-contracts.karda` | **exit 1**; `karda syntax line 1, column 1-line 1, column 1: unexpected character` | parse-rejected-route-prelock, diagnostic identical (VERIFICATION.md:35, coverage.jsonl) |

A6(a) confirmed for both: each rejected form is the locked fixture's own form.
The cabol rejection is the identical failure mode the style guide documents for
LOCK itself (`sections/cabol.md:25-29`: exit 1, `Unknown keyword '0'` at `10:36`
on the same `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line shape — CU-233's line 78
is that line). The karda rejection is the identical diagnostic the karda guide's
verification note records for the locked fixture
(`sections/karda.md:241-252`). A6(b) confirmed: failures reproduced and logged in
each unit's VERIFICATION.md, matching my runs byte-for-byte. Locked-fixture
authorities re-hashed this session and match the style guides' own pins
(cabol `e04afa5e…e3c`, karda `ad279f33…6153` — SHA256SUMS).

Provenance: `shasum -a 256` on both artifacts and both pinned corpus sources —
all four match the ask's pins exactly (CU-233 artifact `d7105b02…27c4`, source
`8e95f696…4fb5`; CU-234 artifact `f7c67086…e532`, source `ebaae625…4ebe`).
Corpus read/hashed only, never executed.

## 2. Cell 1 — CU-233-julc-java-examples × cabol: ACCEPT

Source `VestingValidator.java` read in full (17 lines). Policy: `validate`
returns `ContextsLib.signedBy(ContextsLib.getTxInfo(ctx), datum.beneficiary())`
(java:13-15) — one signer leg over a typed `VestingDatum(beneficiary, deadline)`
(java:5); `isPastDeadline` (java:7-9) is dead code, never invoked.

Every header factual claim audited against the pinned julc repo (all verified):

| claim (artifact banner) | my check |
|---|---|
| `ContextsLib.getTxInfo = ctx.txInfo()`, ContextsLib.java:39-41 | read: `getTxInfo` returns `ctx.txInfo()` at :39-41 ✔ |
| `signedBy` = signatory membership by byte equality, ContextsLib.java:107-118 | read: `Builtins.equalsByteString(sig.hash(), pkh)` loop at :107-117 ✔ |
| ScriptContext = Constr 0 [txInfo, redeemer, scriptInfo], ScriptContext.java:10-19 | read: record at :10, `ConstrData(0, …)` at :14-19 ✔ |
| SpendingScript = Constr 1 [txOutRef, optional datum], ScriptInfo.java:21-31 | read: record at :21, `ConstrData(1, …)` with `encodeOptional` at :24-27 ✔ |
| TxInfo: 16 V3 fields, validRange position 7, signatories position 8, TxInfo.java:14-30 | read: 16 record components at :14-30; component order puts validRange 8th (index 7), signatories 9th (index 8); `fromPlutusData` `f.get(7)` = Interval ✔ |

Six classes, re-scored afresh:

1. **Fidelity — PASS.** The rendered policy is exactly the source's one signer
   leg: `IF VESTING-DATUM IS NOT OMITTED → VALIDATE SIGNATURE OF BENEFICIARY OF
   VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT → ACCEPT / ELSE REJECT`
   (artifact:124-130). No deadline leg added — correct: the source's deadline
   check is dead code, and adding one would strengthen beyond source (A2);
   LIMITATIONS records this deliberately. DEADLINE stays in the decode because
   position is the encoding (CBL-09) — the LINKAGE field order (7 FILLERs,
   TIME-RANGE, SIGNATORY, 7 FILLERs) matches the verified TxInfo layout
   position-for-position. The net-relation paragraph (artifact:56-69) is exact,
   and I re-derived its two load-bearing arguments myself: the 28-byte pin
   cannot flip a decision (byte-equality against 28-byte signatory hashes
   implies length equality; malformed beneficiary rejects in both — grounded in
   the `signedBy` loop I read), and the stricter deadline decode is disclosed as
   stronger-on-malformed-data. The missing-datum REJECT guard is disclosed
   interpretation (banner:60-69); I did not trace julc's entrypoint codegen for
   the absent-datum path (recorded in §4), but the direction is conservative
   (fail-closed on a datum a typed non-optional parameter cannot bind) and no
   reading of the source accepts without its own datum.
2. **Surface legality — PASS.** Every construct is LOCK-verbatim or
   CBL-sanctioned: the LINKAGE (artifact:77-110) reproduces
   `test/family/locked_fc01/family_vesting_claim.cabol:9-43` form-for-form
   (`USAGE DATA TAG n`, `FILLER USAGE DATA. *>` skips, `PIC X(28) USAGE
   PAYMENT-KEY-HASH OCCURS DYNAMIC`, `POSIX-TIME-RANGE`/`POSIX-TIME`,
   `OPTIONAL`, `PIC X(32) USAGE BYTE-STRING`, `USAGE INTEGER`); the procedure is
   LOCK:47-55 minus the time-range leg. Locked-linkage artifact correctly omits
   `SCRIPT-PURPOSE.` and states `* purpose: spending` in the banner (CBL-04).
   No invented syntax, no pseudo-imports, no embedded UPLC (A3/A7).
3. **Idiomaticity — PASS.** Reads like the canonical locked exemplar — same
   LINKAGE shape, same guard pattern, FC05-style banner documenting datum shapes
   and encoding. `CONTRACT-ID. CU-233-JULC-VESTING.` derived from the unit id,
   paragraph `VALIDATE-VESTING` verb-noun (CBL-20). Comment discipline per
   CBL-23 (`*` col 7, `*>` tails).
4. **Honesty — PASS.** LIMITATIONS.md cabol section carries real entries (dead
   helper, unenforced deadline, net relation, parser-not-run lane law); no
   overstated claim survived audit — every julc citation above checked true.
   VERIFICATION.md matches my reproduction exactly.
5. **License/provenance — PASS.** Complete A1 header block (unit, row, repo,
   commit, path, sha256, license MIT, purpose, base commit, date, lane,
   reviewer); MIT matches corpus row CC-0233; hashes verified.
6. **Parse evidence — PASS.** Reproduced at HEAD, byte-identical diagnostic,
   exit code recorded, state consistent across VERIFICATION.md/coverage.jsonl.

## 3. Cell 2 — CU-234-hebi-example-contracts × karda: ACCEPT

Source `marketplace.py` read in full (69 lines). Policy: Spending purpose;
resolve own UTxO; exactly one contract UTxO unlocked (:39-48, applied :61);
redeemer dispatch — Buy → some output pays vendor ≥ price (:29-36, applied :63);
Unlist → owner signs (:51-52, applied :65); else "Wrong redeemer" (:62-67);
non-Spending → "Wrong script purpose" (:68-69).

Every line citation in the artifact banner verified against the source (:4-11,
:7/:9/:11 fields, :14-17 Buy, :20-23 Unlist, :26 Union, :29-36, :36 message,
:39-48, :48 message, :51-52, :52 message, :58, :59, :61, :62-67, :63, :65,
:68-69 — all exact). Two additional factual claims verified independently:

- **"The hebi variant makes no check_integrity calls"** — `grep -rc
  check_integrity` over the entire pinned hebi tree: zero matches. ✔
- **"tag 0 is the implicit first-dataclass tag"** for `Listing` (no explicit
  CONSTR_ID) — `hebi/type_inference.py:637`: `RecordReader.__init__` sets
  `self.constructor = 0`, overridden only by an explicit CONSTR_ID assignment
  path. Listing → tag 0. ✔

Six classes, re-scored afresh:

1. **Fidelity — PASS.** The only policy content the locked surface can express
   is the owner-signer membership, and it is rendered exactly:
   `require["Owner did not sign transaction";(datum`owner) in
   tx`signatories];` — verbatim source message (:52), fixture-form idiom.
   Every dropped branch is inexpressible and disclosed: Buy payment leg
   (outputs traversal + address equality + lovelace lookup — KRD-15(5));
   single-UTxO guard (inputs traversal + own-address resolution — KRD-15(5));
   redeemer dispatch and "Wrong redeemer" (combinator passes no redeemer —
   KRD-15(4)); "Wrong script purpose" owned by the combinator's purpose
   assertion. KRD-17 rung (a) — expressible-subset faithful — is the correct
   highest rung (the Unlist leg is expressible; reject-all would discard it).
   The redeemer-blind disposition follows the adjudicated CU-021/CU-011
   precedent (review-log.jsonl records; CU-021 karda r2 dossier read — the r1
   honesty finding there forced exactly the precise net-relation wording this
   header carries). I re-derived the soundness claim myself: the source arms
   share no contradicting fence (Buy requires payment only, Unlist signature
   only), and modulo the disclosed dropped guards every admitted (owner-signed)
   spend is source-admissible via the Unlist redeemer — true. The net relation
   ("neither weaker nor stronger", weaker: multi-UTxO owner-signed spends and
   owner-signed Buy-without-payment admitted; stronger: every anonymous
   source-valid Buy rejected) is stated in both directions and is correct.
   Against the accepted opshin twin CU-105, `diff` shows a genuine re-derivation
   from the hebi source (re-pinned line refs, check_integrity paragraph replaced
   by the verified no-check_integrity statement, f-string message nuance replaced
   by the verified plain-string verbatim claim) — not a copy.
2. **Surface legality — PASS.** Four-part locked skeleton per KRD-03
   (imports:…, named policy lambda ending `1b };`, spendingValidator[…]，
   two-arg exportValidator); guard-clause require with distinct message per
   KRD-07; symbol-key lookup with correct parenthesization per KRD-06; datum
   referenced only via the imported module `ListingDatumV1.Listing` per KRD-14
   (no inline datum declaration); naming per KRD-11; no identity literals
   (KRD-12), no dossier algebra or retired syntax (KRD-13), no hand-decode
   (KRD-04). Single locked layer, no pre-lock preamble (KRD-01, layer cited in
   header). A6: the route rejection is the fixture's own documented rejection.
3. **Idiomaticity — PASS.** Modeled directly on the locked fixture's shape
   (fixture:1-16 skeleton); comment banners document per-leg mapping FC-style.
4. **Honesty — PASS.** LIMITATIONS.md karda section complete: dispatch gap,
   both dropped legs with per-leg net direction, module field-spelling gaps,
   net-relation sentence (KRD-17), route-not-run lane law, no check_integrity
   contrast (which I grep-verified). VERIFICATION.md matches my reproduction
   exactly. No overstated claim found — the two banner claims I could
   machine-check both held.
5. **License/provenance — PASS.** Complete A1 header (KRD-02 block, all fields
   incl. `purpose: spending`); MIT matches row CC-0234; hashes verified.
6. **Parse evidence — PASS.** Reproduced at HEAD, byte-identical diagnostic,
   consistent records.

## 4. Non-blocking observations (no artifact change required)

1. **Lane-id nominal form (both cells).** CBL-30(2)/KRD-19(2) specify
   `wave-<unit-slug>-<lang>`. CU-233 cabol carries `w6-cu-0233-cabol` and CU-234
   karda `w6-cu-234-karda` (zero-padded, no `wave-` prefix), while the same
   units' cardalog siblings and CU-231 use the nominal form. Both short-form ids
   match coverage.jsonl's recorded `lane` fields exactly, and the units'
   LIMITATIONS already flag the W6 sibling inconsistency for controller
   normalization. Campaign bookkeeping inconsistency, not an artifact defect;
   no rubric class is disturbed (the lane field is present, correct, and
   ledger-matched).
2. **CU-233 missing-datum claim is interpretation, not traced fact.** The
   banner's "a missing spending datum rejects in both" argues from the typed
   entrypoint parameter; I verified the encoding chain (SpendingScript Constr 1
   [TxOutRef, Optional datum]) but did not trace julc's entrypoint codegen for
   the absent-datum path. Disclosed as reasoning, conservative direction,
   no fabricated verification data — not an honesty finding.
3. **CU-234 soundness gloss imprecision.** Banner line 46 "the policy reads
   only datum fields" — the stated guard also reads `tx`signatories`. Inherited
   verbatim from the accepted CU-105 disposition; the intended property (the
   guard is redeemer-independent) is true, and the operative net-relation
   paragraph is exact. Cosmetic; does not flip any class.
4. **Reviewer-token fill practice is mixed campaign-wide.** Both artifact
   headers still read `reviewer: queued` while coverage.jsonl carries filled
   reviewer tokens for both cells (`glm-5.3/w6-r2/…-cabol`,
   `glm-5.3/w6-r1/…-karda`). Accepted CU-041's artifact shows a filled token;
   accepted CU-105's keeps `queued`. Per CBL-30(1)/KRD-19(1) the lane-side law
   (never self-fill) is honored; the A11/A12 ledger record is filled. A
   controller normalization candidate only.

Also recorded: `ListingDatumV1` resolves to no product module at the base
commit — this is fixture parity (`VestingDatumV1` of the locked fixture itself
resolves nowhere in src/test/examples), is disclosed in LIMITATIONS, and is the
adjudicated KRD-14 convention (CU-105/CU-047 precedent); controller owns module
provisioning. Not a finding against the artifact.

## 5. Checks run (this session)

1. `shasum -a 256` on both artifacts — match ask pins.
2. `shasum -a 256` on both pinned corpus sources — match ask pins.
3. `shasum -a 256` on both locked FC01 fixtures and the rubric — fixtures match
   style-guide pins (SHA256SUMS).
4. `_build/install/default/bin/cabol parse <CU-233 artifact>` (relative and
   absolute path forms) — exit 1, `[CABOL-SYNTAX-ERROR] …:78:36`,
   `Unknown keyword '0'`; byte-identical to the recorded diagnostic.
5. `_build/install/default/bin/karda check <CU-234 artifact>` — exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`;
   byte-identical to the recorded diagnostic.
6. Full read of both artifacts, both sources, both units' SOURCE.md /
   LIMITATIONS.md / VERIFICATION.md, both locked fixtures, both style sections
   (cabol.md, karda.md), REVIEW-RUBRIC.md.
7. julc repo reads: ContextsLib.java:30-129, ScriptContext.java (full),
   ScriptInfo.java:1-60, TxInfo.java:1-75 — all banner citations verified.
8. hebi repo checks: `grep -rc check_integrity` (zero matches tree-wide);
   type_inference.py:630-650 read (constructor default 0).
9. Every marketplace.py line citation in the CU-234 banner checked against the
   source file.
10. `diff` CU-105 (opshin twin) vs CU-234 karda artifacts — genuine re-derivation.
11. coverage.jsonl rows for both cells read (sha256, lane, diagnostic, state,
    review records all consistent with my findings).
12. review-log.jsonl CU-021 karda r1/r2 records + r2 REVIEW.md (redeemer-blind
    precedent and its net-relation discipline confirmed).

Not run / not traced: julc entrypoint codegen for the absent-datum path
(§4.2); no dune build or make (per ask); no corpus code execution; opshin-twin
comparative claims in the CU-234 banner left unverified (non-policy-bearing;
the hebi-side verbatim-message claim is verified).

## 6. Verdict

Both sampled W6 cells hold on independent fresh re-score of all six rubric
classes. The mechanical states reproduce byte-exact at final HEAD; the
authorities are unfrozen-intact; the headers' factual claims survived audit at
every point I could machine-check. **ACCEPT** — the sample gives no grounds for
a campaign-level revise sweep.
