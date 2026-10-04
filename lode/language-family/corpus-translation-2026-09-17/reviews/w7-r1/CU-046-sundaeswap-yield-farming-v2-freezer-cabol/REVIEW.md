# W7 r1 senior review — CU-046-sundaeswap-yield-farming-v2-freezer × cabol

- **Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed, route rejects locked surface)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date of review: 2026-09-30 (review
  executed 2026-10-02 session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W7 review round 1 (campaign plan T-21). Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.cabol`
  — sha256 `cbc3bb904d74b24f7bee59bf05c42d41c09753ead0a0967e9cd04ec62d6837f3` (re-hashed this
  session, matches the ask's pin exactly).
- **Corpus source:** `repositories/SundaeSwap-finance/sundae-yield-v2/2c17e3005eab/contracts/freezer/validators/freezer.ak`
  — sha256 `572b7c3745ec6985740aca9e10334f2c9a033a2fb9f2f55806737a2d955be56d` (re-hashed this
  session, matches the corpus pin exactly). Read in full (69 lines).

## Six rubric classes

### 1. Fidelity — PASS (no finding)

The source's entire on-chain policy is one leg: `multisig.satisfied(datum.owner,
ctx.transaction.extra_signatories, ctx.transaction.validity_range)` (freezer.ak:27-31),
under a typed `StakeDatum` datum (freezer.ak:9-12). Every source element is traced:

- **Datum-required guard:** `IF FREEZER-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING
  DATUM IS REQUIRED"` (artifact:264-307) — mirrors the source's typed-datum decode failing on
  absence; same-verdict claim in the banner is sound.
- **Signature arm (blueprint index 0):** `VALIDATE SIGNATURE OF WS-OWNER-KEY USING TX-INFO OF
  SCRIPT-CONTEXT` (artifact:270-271) = `list.has(signatories, key_hash)`
  (aicone `multisig.ak:28`, semantics reference read and verified). LD-C3 verbatim: "VALIDATE
  SIGNATURE tests whether the full beneficiary key hash is in that signatory list. It does not
  perform a new cryptographic signature operation." Exact.
- **After arm (index 5):** `IS AT OR AFTER WS-FENCE-TIME` (artifact:297-298). I re-derived the
  corner deltas against the source semantics (aicone multisig.ak:52-59: closed `t <= lo`, open
  `t < lo`, non-finite `False`) under the CBL-27 effective-bound normalization: closed lower
  exact; open lower fail-open at lo ∈ {t-1, t}. The banner's arithmetic (artifact:112-116) is
  correct in all four cases.
- **Before arm (index 4):** `IS BEFORE WS-FENCE-TIME` (artifact:291-292). Source semantics
  (multisig.ak:44-51: closed `hi <= t`, open `hi < t`, non-finite `False`): closed upper
  fail-closed one tick at hi = t; open upper fail-open one tick at hi = t — exactly as recorded
  (artifact:117-124). No single sanctioned spelling is exact on both closure arms (`U <= t`
  would be two ticks off on the open arm); `IS BEFORE` minimizes deviation and the deltas are
  disclosed. Derived mapping flagged for review, not silently asserted (CBL-27 names no pin for
  this helper — verified: CBL-27 pins only vodka `valid_after`/`valid_before` and opshin
  `contains`).
- **AllOf/AnyOf/AtLeast (indices 1/2/3):** fail closed with keyed `REJECT BECAUSE`
  (artifact:272-286), grounded in CBL-25 (no recursion, no tree-list enumeration on the locked
  surface) and CBL-28(b) (accepting would authorize unlocks the owner's policy never allowed).
  Banner cites CU-043:78-79 recording the same helper as inexpressible there — verified by grep.
- **WHEN OTHER:** keyed reject (artifact:299-303) — the blueprint pins exactly six constructors
  (verified from plutus.json, below); unknown shapes are decode failures. CBL-14 ✓.
- **Constructor tags and field arities:** the artifact's `WHEN CONSTR 0 (WS-OWNER-KEY)`,
  `WHEN CONSTR 3 (WS-ATLEAST-NEED, WS-ATLEAST-TREES)` (required before scripts), `WHEN CONSTR
  4/5 (WS-FENCE-TIME)` all match the compiled blueprint exactly — I dumped
  `contracts/freezer/plutus.json` definitions: MultisigScript = 0 Signature(key_hash:
  ByteArray), 1 AllOf(scripts), 2 AnyOf(scripts), 3 AtLeast(required: Int, scripts), 4
  Before(time: Int), 5 After(time: Int); StakeDatum = Constr 0 [owner: MultisigScript, data:
  Data]. The banner's six-constructor/no-withdrawals-arm claim is exact, and consistent with
  the 3-arg call at freezer.ak:27-31.
- **Non-policy elements correctly not rendered:** the unused `Delegation` type (freezer.ak:14-19)
  and the disabled test (freezer.ak:35-69, commented out for aiken issue #591, body returns
  `True`) are documentation, recorded as such.
- **Purpose preserved (A9):** spending (manifest row CC-0046 `"Script purpose": "Spending"`;
  plutus.json validator title `freezer.stake`, plutusVersion v2) → `purpose: spending`
  (artifact:8) with TAG 1 on SPENDING-INFO as the one purpose declaration (LD-C3 verbatim:
  "TAG 1 on SPENDING-INFO is the one purpose declaration"). No swap.
- **Net acceptance relation** (CBL-28 mandatory sentence) present and correct in banner
  (artifact:165-171) and LIMITATIONS: Signature exact; After exact on closed/weaker on
  open-lower corner; Before stronger one tick on closed/weaker one tick on open upper;
  AllOf/AnyOf/AtLeast strictly stronger; "Neither uniformly weaker nor stronger than the
  source." I verified this characterization against my own re-derivation — it is accurate.

No silent simplification found: every deviation has a banner entry and a LIMITATIONS.md cabol
entry.

### 2. Surface legality — PASS (no finding)

Every form in the artifact maps to an authority (A3). Verified line-by-line against LOCK
(re-hashed this session: `e04afa5e…79e3c` matches the style-guide pin), LD-C3, FC05, and
accepted prior-wave artifacts:

- LINKAGE boundary (artifact:211-252) is the LD-C3 positional extract verbatim modulo datum
  names: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / ten `03
  FILLER USAGE DATA. *> …` / `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` / `03 SIGNATORY PIC X(28)
  USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO
  USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE
  BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` / `03 FREEZER-DATUM USAGE DATA TAG 0
  OPTIONAL.` — all sixteen TxInfo positions present (LD-C3: "Plutus V3 TxInfo has sixteen
  fields").
- Opaque named datum children `04 OWNER USAGE DATA.` / `04 STAKE-DATA USAGE DATA.` — accepted
  precedent CU-157 `.cabol:278-280` (`04 OWNER-ADDR USAGE DATA.` etc. under an OPTIONAL datum),
  read and verified.
- `EVALUATE MATCHING OWNER OF FREEZER-DATUM` (qualified operand) — CU-006 `.cabol:195`
  (`EVALUATE MATCHING HIGHEST-BIDDER OF AUCTION-DATUM`), CU-024 `.cabol:269`, CU-157
  `.cabol:332`, all read and verified. Empty bind lists `WHEN CONSTR 1 ()` — CU-024:269,
  CU-005:129, CU-022:130. Bind lists with WS targets — FC05:69-84.
- `VALIDATE SIGNATURE OF WS-OWNER-KEY USING TX-INFO OF SCRIPT-CONTEXT` — LOCK:48-49 spelling
  with a WS operand per CU-157 `.cabol:335-336` (identical composition, read and verified).
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE / IS AT OR AFTER WS-FENCE-TIME`
  — LOCK:50-51 qualified form; the WS-scalar operand composition has a near-identical accepted
  precedent in CU-111 `.cabol:105,187-192` (`05 RA-UNIX-TIME PIC S9(18) USAGE COMP-5` bound by
  `WHEN CONSTR 5 (RA-UNIX-TIME)` then used as the verb operand), read and verified.
- `05 WS-ATLEAST-TREES USAGE DATA.` in WORKING-STORAGE — precedented (CU-159:211, CU-104:107,
  CU-084:53, CU-213:307-310, grepped).
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE — correct per CBL-04's locked-surface clause and
  LD-C3 ("SCRIPT-PURPOSE cannot accompany this linkage description"); the purpose is carried
  in the banner (artifact:8, 36-44).
- No invented syntax, no cross-language leakage (no `txInfo.signatories`-style paths, CBL-12),
  no `REMARKS.`/`PROGRAM-ID`/`FILE SECTION`/`GO TO`/recursion. Fixed-column discipline
  mechanically checked across all 309 lines: 0 tabs, 0 violations (comments at col 7, code at
  col 8/12+).
- Route behavior judged per A6, not by route acceptance: the parse rejection reproduced below
  is at the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the identical rejection signature the
  style guide documents for LOCK itself (`Error: Unknown keyword '0'`), i.e. evidence, not a
  defect.

### 3. Idiomaticity — PASS (no finding)

Reads as the LOCK + FC05 composition the campaign canon established: WS-BIND groups per FC05
(artifact:199-207 ↔ FC05:43-53), verb-shaped paragraph `CAN-UNLOCK.` tracing the source's own
`can_unlock` (CBL-20), five distinct REJECT reason literals (CBL-07), ACCEPT as the fall-through
success after END-EVALUATE (FC05:88-89 shape), CBL-18 time conventions (`PIC S9(18) USAGE
COMP-5`, range field named `TIME-RANGE`), CBL-22 PIC conventions (`PIC X(28)` key hash, `PIC
X(32)` tx-id). Header/author/lane conventions match the accepted CU-005 and CU-043 artifacts
exactly (verified side by side). The banner's two self-flagged compositions (WS-scalar
TIME-RANGE operand; EVALUATE MATCHING over an OPTIONAL datum's field) both have direct accepted
precedents (CU-111:187-192; CU-157:332) — the flags were over-cautious; no rewrite needed.

### 4. Honesty — PASS (no finding)

Every testable claim in SOURCE.md / LIMITATIONS.md / banner was audited; none failed, none
overstated:

- Source sha256 re-verified by me: exact match (see checks). Artifact sha256: exact match.
- Blueprint claims all verified from `contracts/freezer/plutus.json`: Apache-2.0 preamble
  license, plutusVersion v2, title `freezer.stake`, StakeDatum Constr 0 two fields,
  MultisigScript six constructors with the exact indices/arities/field orders the banner states.
- aicone claims all verified from the vendored `753436d6caea/lib/sundae/multisig.ak`: 7
  constructors (11-19), 4-arg `satisfied` (21-26), `list.has` at :28, Before/After at :44-59
  with non-finite `False` arms (:50, :58), `blake2b_224` key hashing at :78.
- `aiken.lock` floating pin verified: `SundaeSwap-finance/aicone` version `"main"`, no commit —
  the "derived, unpinned helper mapping" framing is accurate and correctly flagged rather than
  laundered as a CBL-27 pin.
- Corner-delta arithmetic re-derived independently: all four cases (After closed/open, Before
  closed/open) and the non-finite same-verdict claim are correct as recorded.
- Fail-closed posture on AllOf/AnyOf/AtLeast honestly framed as strictly stronger with the
  liveness consequence spelled out ("every tree-owned freezer is unspendable under this
  artifact alone") — not disguised as equivalence.
- The one inaccuracy found is an understatement, not an overstatement: the banner says the
  later aicone revision's "first five constructors match the blueprint indices exactly" when in
  fact the first six (0-5) match and `Script` (6) is the sole addition. Benign direction; no
  verdict impact. Recorded here for the ledger.
- One transcription note: VERIFICATION.md's cabol diagnostic is recorded ending `…freezer.cabo`
  (truncated mid-token; the full first diagnostic line ends `…freezer.cabol:211:36`). The ask
  quotes the same truncated form, so this is the campaign's recording convention; my own run
  (below) confirms the recorded prefix, exit code, and rejection line are genuine.

### 5. License / provenance — PASS (no finding)

A1 header complete and correct (artifact:1-12): unit-id, corpus-row CC-0046, repo, commit
`2c17e3005eab…`, path, source sha256, license, purpose, base commit, date 2026-09-30, lane
`w7-cu-0046-cabol` (CBL-30 unit-based form, consistent with CU-043's `w7-cu-0043-cabol`),
reviewer `queued` — correct for round 1 (this artifact has not been through an earlier review
round). License disclosure judged per the W7 caveat: the manifest row CC-0046 carries NO license
key (verified by reading the row); the header records `license: unknown` verbatim, SOURCE.md
discloses "empty corpus record — user promotion 2026-09-30", and the banner honestly discloses
that the pinned snapshot's compiled blueprint preamble carries Apache-2.0 (verified) while the
row value stands. No upgrade, no invention. License question itself settled by the user on
2026-09-30 — not re-judged here.

### 6. Parse evidence — PASS (reproduced)

VERIFICATION.md cabol section records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line. I reproduced the gate myself this
session (existing `_build/install/default/bin/cabol`; no build run):

```
$ _build/install/default/bin/cabol parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.cabol
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-046-sundaeswap-yield-farming-v2-freezer/CU-046-sundaeswap-yield-farming-v2-freezer.cabol:211:36
… 211 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
$ echo $?
1
```

Exit 1 ✓, first-diagnostic prefix ✓ (VERIFICATION.md truncates the tail `l:211:36`), rejection
at the locked `USAGE DATA TAG 0` line with the same `Unknown keyword '0'` signature the style
guide documents for LOCK (10:36) ✓. Mechanical state law satisfied: nonzero exit on
locked-surface forms recorded as evidence (A5/A6). The apparent lane-ran-no-parser vs
VERIFICATION.md tension is none: the lane records "no builds/parsers run per work order; the
controller verifies" (LIMITATIONS cabol + banner:185-190), and the VERIFICATION.md parse is the
controller's gate record — consistent with the pascard section's explicit controller re-gate
note.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned
(LOCK re-hashed to the style-guide pin; LD-C3 verbatim; FC05; accepted precedents CU-006/024/
157/111/005/007/012/022 all read this session). (b) The parse failure is reproduced by me and
logged in VERIFICATION.md. The artifact may be recorded **accepted-pending-route**.

## Findings (all non-blocking, none requiring a revise round)

1. **[ledger note, benign]** VERIFICATION.md cabol diagnostic transcribed truncated at
   `…freezer.cabo` (full line ends `…cabol:211:36`). Recorded prefix/exit/line are genuine per
   my reproduction; the ask quotes the same truncated form, so this is the campaign recording
   convention. No correction required.
2. **[ledger note, benign]** Banner (artifact:62-64) says the later aicone revision's "first
   five constructors match the blueprint indices exactly" — the first SIX (indices 0-5) match;
   `Script` (6) is the only addition. Understatement in the honest direction; no verdict
   impact.
3. **[controller reconciliation item, not a per-cell defect]** Unit-level posture divergence
   across the unit's five languages: cabol translates the tree-dispatch subset
   (Signature/Before/After faithful, composites fail-closed); pascard and cardalog coarsen the
   datum domain to the Signature-leaf class; adabasic and karda fail closed on the whole
   policy. Each is individually disclosed in LIMITATIONS.md; per the W7 review instruction this
   is a reconciliation item for the controller, not a defect of this cell. The cabol cell is
   the unit's most faithful rendering, and its own disclosures are complete.
4. **[resolved by review]** The banner's two self-flagged compositions (WS-scalar TIME-RANGE
   operand; EVALUATE MATCHING over an OPTIONAL spending datum's field) both have direct
   accepted precedents (CU-111 `.cabol:187-192`; CU-157 `.cabol:332-336`). Flags were
   over-cautious; nothing to change.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact and the corpus source → both match the pins exactly
   (`cbc3bb90…83f3`, `572b7c37…e56d`). Also re-hashed LOCK → matches the style-guide pin
   `e04afa5e…79e3c`.
2. `_build/install/default/bin/cabol parse <artifact>` from the repo root (no build run;
   existing binary) → exit 1, `error: [CABOL-SYNTAX-ERROR] <path>:211:36`, `Error: Unknown
   keyword '0'` at the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — reproduces VERIFICATION.md.
3. Read the corpus source `freezer.ak` in full (69 lines); every banner/LIMITATIONS line
   citation (9-12, 13, 14-19, 21-33, 24, 27-31, 35-69) checked against it.
4. Dumped `contracts/freezer/plutus.json` (preamble + validators + definitions) → license
   Apache-2.0, plutusVersion v2, title `freezer.stake`, StakeDatum Constr 0 [owner, data],
   MultisigScript six constructors with indices/arities — all as the banner claims.
5. Read the vendored aicone `753436d6caea/lib/sundae/multisig.ak` in full → 7 constructors,
   4-arg `satisfied` (:21-26), `list.has` (:28), Before (:44-51) / After (:52-59) with
   non-finite `False` (:50, :58), `blake2b_224` (:78) — all as cited.
6. Read `contracts/freezer/aiken.lock` → `SundaeSwap-finance/aicone` version `"main"`,
   floating, no commit — as claimed.
7. Read manifest row CC-0046 (`manifest/contracts.jsonl`) → Script purpose Spending, category
   DeFi/staking, NO license key (empty record) — header license `unknown` is the verbatim
   faithful spelling; SOURCE.md's "user promotion 2026-09-30" disclosure matches the W7
   caveat.
8. Read LD-C3 verbatim from
   `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
   (actions[4]) → confirms the positional LINKAGE extract, TAG-1 purpose declaration,
   VALIDATE-SIGNATURE membership semantics, effective-lower-bound rule with infinite/malformed
   rejection, sixteen TxInfo fields.
9. Read LOCK, FC05, and the cited precedent lines in CU-006 (:195), CU-024 (:269), CU-157
   (:332-336, datum shape :277-280, hash-witnessed disclosure :141-143), CU-111 (:105,
   :187-192), CU-112 (:82), CU-022 (:130), CU-005 (:128-129), CU-007 (:287), CU-012 (:272),
   CU-043 (:78-88) — all citations verified as quoted; grepped WS `USAGE DATA` precedent
   (CU-159/CU-104/CU-084/CU-213).
10. Mechanical fixed-column check over all 309 artifact lines (python): 0 tabs, 0 column
    violations; division order IDENTIFICATION→ENVIRONMENT→DATA→PROCEDURE→END CONTRACT
    confirmed; five distinct REJECT reason literals confirmed.
11. Independent re-derivation of all four Before/After corner deltas and the net acceptance
    relation from the aicone semantics under the CBL-27 normalization — matches the banner and
    LIMITATIONS entries.

## What I did NOT check

- The sibling cells (pascard/adabasic/karda/cardalog) were read only for unit context; their
  per-cell reviews are separate asks (their posture divergence is flagged above as a
  controller reconciliation item).
- No dune build, make, or test run (forbidden by the ask); the parse gate used the existing
  `_build/install/default/bin/cabol` binary, which existed and ran.
- No execution or semantic run of the artifact (none exists for locked-surface forms by design
  — that is the A6 pending-route posture).
- The lane's process claim that it re-ran `shasum` at translation time is not independently
  testable from artifacts; the hash itself is independently verified by me, which is what the
  record relies on.
- Controller-owned campaign ledgers (coverage.jsonl, units.jsonl, review-log.jsonl) were not
  read; this review writes only to its own dossier.
