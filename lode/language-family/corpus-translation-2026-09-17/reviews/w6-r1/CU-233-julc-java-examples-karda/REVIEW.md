# Senior review — CU-233-julc-java-examples × karda (W6 round 1)

**Verdict: ACCEPT** (accepted-pending-route per rubric §5/A6 — the base-commit route
rejects the locked surface; every form used is authority-sanctioned and the parse
failure is reproduced and logged below).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); date 2026-09-30; W6 review round 1 (campaign plan T-21).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.karda`
- sha256 verified this session: `d3671f3eb7f7561ac1b3dd2d47670c312afcf2cdf0ce1796ee5ae039db676924` (matches the ask's expected hash)

## Hash provenance (run this session)

```
$ shasum -a 256 <artifact> <corpus source>
d3671f3eb7f7561ac1b3dd2d47670c312afcf2cdf0ce1796ee5ae039db676924  .../CU-233-julc-java-examples.karda          [matches ask]
8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5  .../bloxbean/julc/4401b1a81e67/.../VestingValidator.java  [matches ask's expected source hash]
```

Corpus source read IN FULL (17 lines) — never executed; corpus tree treated read-only.

## Class 1 — Fidelity (blocking): PASS

The pinned source's entire live policy is one leg: `validate` returns
`ContextsLib.signedBy(txInfo, datum.beneficiary())` (VestingValidator.java:13-15) —
accept iff the datum-carried beneficiary key hash is among the transaction
signatories, redeemer ignored (:12), deadline never read by the entrypoint.

- The artifact renders exactly that leg and nothing else:
  `require["unauthorized";(datum`beneficiary) in tx`signatories]; 1b`
  (artifact:117-118). `signedBy` is the stdlib's byte-string-equality walk over
  `txInfo.signatories()` (ContextsLib.java:107-117, read this session) — membership
  `in` is the same relation; the artifact's header grounds this with the correct
  library lines, which I verified.
- Dead helper `isPastDeadline` (source :7-9): grep over the pinned file shows the
  symbol occurs only at its definition (:7) — never called. Dropping it is correct;
  adding a deadline guard would REJECT spends the source ACCEPTS (strengthening).
  Disclosed in header (artifact:59-73) and LIMITATIONS karda §38 — judged the
  recording, and it is honest and complete.
- Datum shape preserved: record name `VestingDatum`, fields `beneficiary, deadline`,
  order (:5) → `VestingDatumV1.VestingDatum` imported module, described as constrType
  tag 0 with `PubKeyHash`/`POSIXTime` (artifact:75-79) — matches the authority's own
  datum example verbatim (PHASE8 lines 947-953, verified below).
- Typing seam (raw `PlutusData` fields → typed by role) disclosed in header
  (artifact:80-93) and LIMITATIONS §39 — recorded, not silently smoothed.
- Purpose spending preserved via the `spendingValidator` call site (LD-K3).
- Net acceptance relation stated (artifact:95-105): neither weaker nor stronger,
  with the malformed-input scope sentence. I checked the reasoning: on corresponding
  datum encodings the accept sets are identical (signer-membership only); the
  malformed-signatory strictness asymmetry is correctly scoped to the JuLC runtime.
- W6 subject selection: the row pins exactly one file; all five unit cells translate
  the same `VestingValidator.java` policy; the untranslated off-chain halves
  (e.g. `VestingValidatorTest.java` inline simplified validators) are recorded
  (LIMITATIONS §43) — I confirmed that file exists and is an off-chain test.
  One policy story per unit (KRD-18 satisfied).

## Class 2 — Surface legality (blocking): PASS

Every executable line is verbatim a locked-fixture form
(`test/family/locked_fc01/family_vesting_claim.karda:1-16`, sha256 per style guide,
read this session):

| Artifact line | Form | Sanction |
|---|---|---|
| 107 | `imports:`PlutusV3`VestingDatumV1;` | fixture:2; KRD-03(1) |
| 111-119 | `vestingLogic:{[tx;datum] … 1b };` | fixture:3-7; KRD-03(2), KRD-07 |
| 117 | `require["unauthorized";(datum`beneficiary) in tx`signatories];` | fixture:4 byte-for-byte; KRD-06, KRD-10 |
| 123-126 | `compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; vestingLogic];` | fixture:10-13; KRD-03(3) |
| 130 | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture:16; KRD-03(4), KRD-05 |

No pre-layer mixing (no `plutus: v3` preamble, no percent comments — KRD-01/KRD-02),
no dot paths or nested-backtick lookups (KRD-06), no hand-decode/library ops in the
policy body (KRD-04), no retired dossier syntax (KRD-13), no identity-literal
embedding (KRD-12), datum via imported module not inline declaration (KRD-14).
The artifact is structurally the fixture minus the deadline `require` — the correct
fidelity move, not a legality deviation.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the locked FC01 fixture: slash-comment banner (KRD-02), the four
locked parts in order (KRD-03), guard-clause `require` + trailing `1b` (KRD-07),
single-signer membership — the canonical signer idiom (KRD-10), lowerCamelCase
`vestingLogic`/`compiledValidator` (KRD-11). The failure message `"unauthorized"` is
adopted from the fixture for the identical leg and disclosed as a lane uncertainty
(LIMITATIONS §45) — fixture-faithful and acceptable. No non-idiomatic-but-legal
constructs found. Lane id `w6-cu-233-karda` follows the uniform W5/W6 cohort form
(`w5-cu-0230-karda` … `w6-cu-234-karda`, surveyed across all 127 karda artifacts) —
consistent with accepted precedent, not a deviation.

## Class 4 — Honesty (blocking): PASS — every testable claim verified

| Claim (header/LIMITATIONS/SOURCE) | Check run | Result |
|---|---|---|
| source sha256 8e95f696…74fb5 | `shasum -a 256` this session | matches |
| source line cites :3,:5,:7-9,:11-16 | read VestingValidator.java in full | all accurate |
| `isPastDeadline` never referenced by entrypoint | `grep -rn isPastDeadline julc-playground/` | only the definition (:7) — dead, confirmed |
| ContextsLib getTxInfo :39-41; signatories :63-65; signedBy :107-117 single `byte[]` overload, `Builtins.equalsByteString` walk; stdlib comment :103-106 | read ContextsLib.java | all accurate |
| README twin: record :212, `signatories().contains` :219 | `grep -n` README.md | both exact |
| authority: no raw boundary ops ~896-898; require semantics 936-940; constrType datum 947-953; membership traversal 969-971 | `sed -n` PHASE8-DESIGN-ACTIONS.html | all four paragraphs say what the header claims |
| "CU-231 posture for dead source utilities" (artifact:62) | grep CU-231 karda | CU-231:69 discusses dead source utilities — reference grounded |
| VestingValidatorTest.java exists with inline simplified validators | `find` + `head` | confirmed (ALWAYS_TRUE_VESTING inline validator) |

LIMITATIONS karda section exists with the required net-relation sentence, the datum
typing gap, the module stand-in gap, the unrun-route disclosure, and the off-chain
halves gap. No overstated fidelity claim and no missing limitation found.

## Class 5 — License/provenance (blocking): PASS

Header (artifact:1-12) carries all A1 fields, each verified: unit id, corpus row
CC-0233, repo bloxbean/julc, pin 4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6, path,
source sha256 (verified above), license MIT (matches the corpus row), purpose
spending, base commit 2c2700dcc…, date 2026-09-30, lane w6-cu-233-karda. Reviewer
field reads `queued` — correct for a round-1 artifact (the queued-plus-reviewer-id
form belongs to artifacts already through an earlier round); this also matches the
dominant accepted-artifact convention (126/127 karda artifacts carry `queued`).
No GPL/AGPL hygiene issue (MIT row).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md karda section records the gate (command via
`_build/install/default/bin/karda` snapshot copy, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character`). Reproduced this session from the repo root:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

Identical exit code and diagnostic — matches VERIFICATION.md and the style guide's
baseline evidence for the locked fixture itself (HARNESS 2026-09-22). Pre-lock route
rejection of a locked-surface artifact is evidence, not a defect.

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses is
authority-sanctioned — all are verbatim locked-fixture forms (table in class 2);
(b) the parse failure is reproduced by me and logged in VERIFICATION.md. The artifact
may be recorded **accepted-pending-route**.

## Checks run (this session)

1. `shasum -a 256` on artifact + corpus source (both match expected).
2. Full read of `VestingValidator.java` (17 lines) and the artifact (131 lines).
3. `grep -rn isPastDeadline julc-playground/` — dead-helper confirmation.
4. Read `ContextsLib.java:30-124`; `grep -n` README.md:212/219; `find` + `head`
   VestingValidatorTest.java.
5. `sed -n` PHASE8-DESIGN-ACTIONS.html lines 893-902, 936-941, 947-953, 969-971.
6. `_build/install/default/bin/karda check <artifact>` from repo root — exit 1,
   diagnostic captured above.
7. Read REVIEW-RUBRIC.md, sections/karda.md, locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda`,
   `examples/family/contracts/FC01-vesting/karda/claim.karda`.
8. Lane/reviewer convention survey: `grep -h "^/ lane:"` and `grep -h "^/ reviewer:"`
   across all 127 karda corpus artifacts.

## Not checked

- No dune build / make / test run (prohibited by the ask; the karda route binary was
  the pre-existing `_build/install/default/bin/karda` snapshot, used read-only).
- No execution of corpus code (prohibited; julc repo read/hashed only).
- The `VestingDatumV1` module's machine-checkable schema resolution (no schema
  products exist at the base commit — recorded gap in LIMITATIONS §40; I verified no
  `constrType` product is resolvable from the artifact side, only the fixture/
  authority spelling, which is exactly what the artifact cites).
- Semantic equivalence of the compiled output (no route exists to compile the locked
  surface at this base commit; equivalence judged at the source-policy level, which
  the fixture-verbatim rendering makes exact).
- The other four language cells of the unit (out of scope for this per-artifact
  review).
