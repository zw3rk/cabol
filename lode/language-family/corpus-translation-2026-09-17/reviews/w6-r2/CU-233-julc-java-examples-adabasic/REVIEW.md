# REVIEW — CU-233-julc-java-examples x adabasic (W6 round 2 — FINAL)

**Verdict: ACCEPT** (accepted-pending-route per A6 — route rejects, a6_confirmed = true;
final at this round per L-5)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 fourth substitution
(CLAUDE.md). Date 2026-09-30. Campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
W6 review round 2 (campaign plan T-21/L-5).
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.abas`
sha256 `de112a2ca785e7d1c123ed5e058d8a2da979bd4075bb7c5bca2ed9676927a549`
(verified this session, matches the ask).

---

## Round-1 corrections — verification on current bytes

Round 1 (`reviews/w6-r1/CU-233-julc-java-examples-adabasic/REVIEW.md`) returned
REVISE with exactly one finding:

- **F-1 (class 5):** artifact banner miscounted the examples directory's `.jrl`
  remainder as six; exact correction: change "six .jrl scripts" to
  "seven .jrl scripts" at the banner sentence, no other change requested.

**corrections_verified:**

- F-1 — **applied-exactly.** `CU-233-julc-java-examples.abas:17-18` now reads
  "…other resources (MintingPolicy.java, SimpleSpending.java, seven .jrl
  scripts) are outside the pinned path and not translated." I independently
  recounted the pinned directory this session:
  `ls …/repositories/bloxbean/julc/4401b1a81e67/julc-playground/src/main/resources/examples/`
  → HTLC.jrl, MintingPolicy.java, MultiSigMinting.jrl, MultiSigTreasury.jrl,
  OutputCheck.jrl, SimpleSpending.java, SimpleTransfer.jrl, TimeLock.jrl,
  Vesting.jrl, VestingValidator.java; `find … -name "*.jrl" | wc -l` → **7**.
  The enumeration is now accurate (2 `.java` + 7 `.jrl` = the 9 non-pinned
  files, with the pinned `VestingValidator.java` the tenth).
  The requested non-changes also hold: the policy body is still the single
  `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (.abas:92), the datum-shape
  disclosure stands (.abas:43-56), and the deadline/carrier-typing deviation
  disclosures stand (.abas:52-56, 58-65, 73-79).

The artifact hash changed since round 1 (`7dbb29f7…` → `de112a2c…`), as expected
for a revision; line count is unchanged (96 lines) and `TARGET PlutusV3` still
sits at line 82, so the recorded diagnostic's coordinates remain current.

---

## Six rubric classes (scored afresh on the current bytes)

### 1. Fidelity — PASS

Source read in full this session
(`…/repositories/bloxbean/julc/4401b1a81e67/julc-playground/src/main/resources/examples/VestingValidator.java`,
17 lines; sha256 re-hashed → `8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5`,
matches the row record and both header claims). The live policy is three
elements plus a purpose annotation; all traced:

| Source | Artifact | Status |
|---|---|---|
| `@SpendingValidator` (java:3) | `SPENDING CONTEXT Ctx` (.abas:86) | purpose preserved (A9) |
| `ContextsLib.getTxInfo(ctx)` (java:13) | the `SPENDING CONTEXT` binding itself (.abas:86) | fixture-sanctioned rendering; corroborated by sibling W6 CU-231 `.abas:76-77` and CU-232 `.abas:64-66` (both read this session) |
| `datum.beneficiary()` (java:14) | `ClaimDatum.Beneficiary` (.abas:92) | ABA-09 |
| `ContextsLib.signedBy(txInfo, pkh)` (java:15) | `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (.abas:92) | ABA-15; semantics audited below |

`signedBy` semantics audit — I read the pinned stdlib myself
(`julc-stdlib/src/main/java/com/bloxbean/cardano/julc/stdlib/lib/ContextsLib.java`,
located via find at the pinned commit):
`signedBy(TxInfo, byte[])` at :107-117 — `for (PubKeyHash sig :
txInfo.signatories()) if (Builtins.equalsByteString(sig.hash(), pkh)) found =
true; else found = found;` with the no-op `else` at :112-114 and **no
break/return inside the loop** (:109-115): byte-equality membership with a
complete-list walk. The Phase 8 authority (text extracted from
`PHASE8-DESIGN-ACTIONS.html` this session) fixes the locked-surface twin:
"Ctx.Signers is the target-declared projection of TxInfo.signatories. Its type
is LIST OF PaymentKeyHash. Generated runtime checks validate the complete list
before membership is evaluated, including elements after a match. IN is the
ordinary typed membership operator." Same admitted set, same complete-walk
discipline — the artifact's rendering claim (.abas:34-41) is correct.

Dead code and unread field, both disclosed and correctly dropped:
`isPastDeadline` (java:7-9) is called nowhere — the only entry point is
`validate` (java:11-16), and the file is 17 lines total, so I verified there is
no other call site. The datum `deadline` field (java:5) is never read by the
policy. The artifact adds no deadline REQUIRE and argues why that would
strengthen the source (.abas:58-65) — correct; ABA-21 pins readings for *live*
time-fence helpers, so no boundary reading applies to dead code. Redeemer is an
ignored parameter (java:12), so no `SELECT CASE` — the CU-148 precedent holds
(`grep -c "SELECT CASE" CU-148-*.abas` → 0; `REQUIRE SpendDatum.Owner IN
Ctx.Signers` at :39, reproduced this session). No policy-bearing literal exists
in the source; none is invented.

Net acceptance relation (ABA-22) stated in the artifact (.abas:73-79) and
LIMITATIONS.md:30: neither weaker nor stronger on stand-in-decodable data;
stronger on deadline-fails-PosixTime data (rejects at the DIM). The authority
confirms the DIM behavior verbatim ("rejects Nothing or malformed data at that
statement before policy execution"; "Missing, extra, wrong-tag, and wrong-type
shapes reject"). The carrier-typing deviation is disclosed (.abas:52-56), not
silenced. Subject selection: the W6 row is a compiler-artifact collection whose
pin fixes the subject to the single file (path + sha256) — that file is what
was translated; the remainder is disclosed as untranslated (now accurately,
post F-1). ABA-23 satisfied.

### 2. Surface legality — PASS

Compared line-by-line against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, read in full; sha256
re-hashed `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
matching the style guide's pin). Every artifact form is character-for-character
fixture-sanctioned: `CONTRACT`/`TARGET PlutusV3`/`USES VestingDatumV1`
(fixture:1-3; ABA-01/03), `VALIDATOR` + indented `SPENDING CONTEXT Ctx` +
`END VALIDATOR` (fixture:5-6,14; ABA-04), `DIM ClaimDatum AS VestingDatum =
Ctx.Datum` (fixture:7; ABA-07), `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers`
(fixture:10; ABA-15), `ACCEPT` (fixture:13; ABA-05), `END VALIDATOR`/`END
CONTRACT` (fixture:14-15). Apostrophe comments only (ABA-02/18): mechanical
scans this session found no tab (POSIX grep), no CR, no `*>`, no `REM`. A token
scan for `WITH|MATCH|SELECT|CONST|FOR EACH|WHILE|IMPORT|TRANSACTION_*|
Cardano.PlutusV3|HEADER` matched only .abas:68 — an apostrophe comment
*explaining* that no `SELECT CASE` is spelled; no code hit. No cross-language
leakage. The artifact is the fixture minus the second REQUIRE, i.e. purely
authority-sanctioned surface. Route behavior judged by sanction, not acceptance
(A3): the E2101 rejection at `TARGET PlutusV3` is the documented pre-lock
route/fixture divergence (style guide, "Parse route": the route rejects the
locked fixture itself at this base).

### 3. Idiomaticity — PASS

Layout, statement idiom, and naming follow the fixture (tier-1 authority; the
FC00-FC07 directories are present under `examples/family/contracts/` and are
tier-3 for naming/layout only — the artifact uses fixture spellings throughout,
so no tier conflict arises). `CONTRACT FamilyJulcVesting` fits the
`Family<Unit><Phrase>` shape (ABA-17) and the W6 sibling shapes
(`FamilyPlutoSignerCheck`, `FamilyPurusSignatureValidator`, both read this
session). `VALIDATOR Vesting` is a PascalCase role name; campaign survey this
session (`grep -h "^VALIDATOR" */*.abas | sort | uniq -c`): `Vesting` ×6
including this file, `Escrow` ×6, `Marketplace` ×4 — noun-style names are
established accepted practice. One REQUIRE per policy condition with a
rationale comment (.abas:89-92) is exactly ABA-10. No non-idiomatic-but-legal
construct found; no rewrite suggestions needed.

### 4. Honesty — PASS (no class-4 trigger)

Every testable claim in the adabasic sections of SOURCE.md / LIMITATIONS.md and
the artifact banner was audited against reality this session:

- Source hash claim — true (re-hashed, matches).
- Banner stdlib citations — `getTxInfo`/`ctx.txInfo()` at ContextsLib.java:38-41
  **exact** (javadoc :38, method :39-41); `signedBy` ":106-118" spans the
  javadoc (:106) through the method close (:117) plus one trailing blank (:118)
  — substantively accurate, the same looseness round 1 already adjudicated;
  `Builtins.equalsByteString (:110-116)" — the call sits at :110 and the span
  brackets the if-comparison through `return found;` (:116); every cited line
  is genuinely part of the described comparison/membership machinery, and the
  described semantics (byte-equality, complete-list walk, no early exit) are
  exactly what the code does. No falsehood.
- Phase 8 claims — all verbatim-confirmed by my own extraction of the authority
  HTML: LIST OF PaymentKeyHash projection, complete-list validation before
  membership, `IN` ordinary typed membership, VestingDatum = tag 0 with 28-byte
  payment-key hash at field 0 and arbitrary-precision integer POSIX time at
  field 1, DIM rejection of malformed data before policy execution.
- Precedent citations — true: CU-231 `.abas:76-77` (SPENDING CONTEXT + DIM
  binding rendering), CU-232 `.abas:33,64-66` (same convention),
  CU-148 (0 × SELECT CASE; `REQUIRE SpendDatum.Owner IN Ctx.Signers` :39);
  LIMITATIONS.md:34's description of them as "sibling W6 conventions" is
  accurate.
- Post-F-1 sibling-count claim — true (7 `.jrl`, recounted above).
- Parse-gate disclosures — consistent: the lane reports the route as not run by
  the lane (ABA-24-consistent), and VERIFICATION.md records the controller's
  run, which I reproduced independently (class 6 below).
- Net-relation and carrier-typing statements — verified against source + stdlib
  + authority as in class 1.

No overstated fidelity claim, no missing limitation, no fake verification
datum. (The one inaccuracy round 1 found — the `.jrl` miscount — was a class-5
header defect and is now corrected.)

### 5. License/provenance — PASS

All twelve A1 fields present and correct (.abas:1-12): unit-id, corpus-row
CC-0233, repo bloxbean/julc, pin `4401b1a81e67e9e9…`, source path,
source-sha256 (verified myself), license MIT (matches the row), purpose
spending (matches `@SpendingValidator`, java:3), base-commit `2c2700dcc…`,
date 2026-09-30, lane `w6-cu-0233-adabasic`, reviewer `queued`. Reviewer
`queued` is correct for this round: the artifact is unaccepted at review time
and ABA-24(1) bars lanes from self-filling; the controller fills it on
ACCEPT — the ledger records this review. Key casing and lane shape match the
uniform campaign convention (surveys this session: lowercase `' lane:` /
`' purpose:` keys in every artifact — zero capitalized variants; lane shapes
`wN-cu-NNNN-adabasic` across waves 1-6 plus `pilot-cu-NNNN-adabasic` for the
pilot; `' purpose: spending` ×82 dominant). A8: MIT, no hygiene issue. The F-1
defect is fixed; no other header defect.

### 6. Parse evidence — PASS

VERIFICATION.md (adabasic section, :23-28) records command
`dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`),
exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic
`…CU-233-julc-java-examples.abas:82:1: [ABAS-E2101] TARGET requires a dotted
target name`. I reproduced the gate myself this session, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.abas
…CU-233-julc-java-examples.abas:82:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic (absolute path, code, span, message) and exit 1 —
no build or make was run; the installed binary sufficed. Line 82 is
`TARGET PlutusV3`, the locked spelling (fixture:2); the pre-lock route's demand
for a dotted target is the documented route/fixture divergence.

**A6 determination: confirmed.** (a) every locked-surface form in the artifact
is fixture/Phase-8/style-guide sanctioned (class 2); (b) the parse failure is
reproduced by me and logged in VERIFICATION.md. Per the verdict law, the
artifact is recorded **accepted-pending-route** — FINAL at this round.

---

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `de112a2c…27a549` (matches ask; differs from
   round 1's `7dbb29f7…` as expected for a revision).
2. `shasum -a 256` pinned source `VestingValidator.java` → `8e95f696…f74fb5`
   (matches row record); file read in full (17 lines).
3. Round-1 F-1 verification: artifact read in full (96 lines); `ls` +
   `find -name "*.jrl" | wc -l` on the corpus examples dir → 7 `.jrl`
   (2 `.java` + 7 `.jrl` + the pinned file = 10 entries).
4. Parse gate: `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `[ABAS-E2101]` at 82:1, byte-identical to VERIFICATION.md's record.
5. ContextsLib.java (located by find at the pin) read at :36-42 and :103-119
   with exact line numbers: getTxInfo :38-41, signedBy :107-117 (javadoc :106),
   `Builtins.equalsByteString(sig.hash(), pkh)` :110, no-op else :112-114,
   no early exit.
6. Phase 8 authority HTML tag-stripped and searched: Signers/LIST OF
   PaymentKeyHash/complete-list/IN/VestingDatum 28-byte + arbitrary-precision/
   DIM-rejection statements all found verbatim.
7. Locked fixture read in full; sha256 `964b9604…` matches the style guide pin;
   artifact compared form-by-form.
8. Style guide `sections/adabasic.md` read in full (ABA-01..ABA-24).
9. Precedent reads: CU-231 `.abas:75-79`, CU-232 `.abas:33,64-66`, CU-148
   (SELECT CASE count 0; :39). Campaign surveys: `' lane:` shapes across all
   `*/\*.abas` (uniform `wN-cu-NNNN-adabasic` / `pilot-cu-NNNN-adabasic`;
   zero capitalized), `' purpose:` values, `^VALIDATOR` names, W6 sibling
   `^CONTRACT` names.
10. Hygiene scans on the artifact: POSIX grep for tab → none; CR count → 0;
    `*>` → none; `REM` → none; forbidden-token regex → one comment-line hit
    only (.abas:68, prose).
11. Hashed SOURCE.md / LIMITATIONS.md / VERIFICATION.md / fixture / style
    guide (see SHA256SUMS).

## What I did NOT check

- The controller's process claims I cannot observe ("5/5 provenance_ok",
  "controller pre-resolved and hash-verified") — process context only, zero
  proof credited; the hash-bearing claim for this cell I re-verified myself.
- The unit's four sibling-language artifacts (cabol/pascard/karda/cardalog)
  and their VERIFICATION.md entries — out of scope for this cell; companion
  text read only as unit-story context (all five languages render the same
  no-deadline-leg signer policy).
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) was read or written; row data
  came from the ask plus my own hash/read verification.
- Schema-product resolution for `USES VestingDatumV1` at the base commit is
  not machine-testable here (campaign-recorded stand-in; corroborated by the
  fixture's own `USES VestingDatumV1` and CU-148's `PubKeyDatumV1` pattern —
  recorded as corroboration, not proof).
- Whether the revision changed banner text beyond the F-1 word (e.g. the
  ":110-116" span wording) is not determinable — round 1 left no artifact
  copy, only prose; I audited the current bytes on their own merits.
- No dune build, make, or corpus-code execution (per laws); git not used
  beyond the environment snapshot.
