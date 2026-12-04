# REVIEW — CU-233-julc-java-examples x adabasic (W6 round 1)

**Verdict: REVISE** (one class-5 correction; all other classes pass; a6_confirmed = true)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md). Date 2026-09-30.
Campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W6 review round 1 (campaign plan T-21).
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.abas`
sha256 `7dbb29f712b103d4087faab01d8ec6f29c3e249c106b04132e0e0033d3677480` (verified this session).

---

## Findings

### F-1 (class 5 — wrong data in the provenance banner) → REVISE

`CU-233-julc-java-examples.abas:18` states the examples directory's untranslated
remainder is "MintingPolicy.java, SimpleSpending.java, six .jrl scripts". The
pinned directory contains **seven** `.jrl` files, not six.

Evidence — commands run this session against the corpus of record (read-only):

```
$ ls …/repositories/bloxbean/julc/4401b1a81e67/julc-playground/src/main/resources/examples/
HTLC.jrl  MintingPolicy.java  MultiSigMinting.jrl  MultiSigTreasury.jrl  OutputCheck.jrl
SimpleSpending.java  SimpleTransfer.jrl  TimeLock.jrl  Vesting.jrl  VestingValidator.java

$ find …/examples/ -name "*.jrl" | wc -l
7
```

The seven: HTLC, MultiSigMinting, MultiSigTreasury, OutputCheck, SimpleTransfer,
TimeLock, Vesting. The sentence enumerates the directory's "other resources"
(everything outside the pinned `VestingValidator.java`), which is 2 `.java` +
7 `.jrl` = 9 files; as written it misdescribes the record. This is not an
overstated fidelity claim, a missing limitation, or fake verification data (the
class-4 REJECT triggers) — the untranslated set is disclosed and the pinned
subject is unaffected — but it is a false factual statement inside the ABA-02
provenance block, i.e. wrong header data (rubric class 5 → REVISE), and the
campaign's record-accuracy precedent blocks letting it stand (t17-r3 B-1: an
inaccurate record entry is blocking even when it under-claims).

**Exact correction for the revise lane:** `CU-233-julc-java-examples.abas:18` —
change "six .jrl scripts" to "seven .jrl scripts". No other change is requested;
in particular do NOT alter the policy body, the datum shape, or any disclosure
of the deadline/carrier-typing deviation.

---

## Six rubric classes

### 1. Fidelity — PASS

Source read in full (`…/julc/…/examples/VestingValidator.java`, 17 lines,
sha256 verified `8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5`).
The live policy is exactly three elements, all traced:

| Source | Artifact | Status |
|---|---|---|
| `@SpendingValidator` (java:3) | `SPENDING CONTEXT Ctx` (.abas:86) | purpose preserved (A9) |
| `ContextsLib.getTxInfo(ctx)` (java:13) | the `SPENDING CONTEXT` binding itself (.abas:86) | fixture-sanctioned rendering; corroborated by sibling W6 `CU-231…abas:77-78` and `CU-232…abas:33,64-66` |
| `datum.beneficiary()` (java:14) | `ClaimDatum.Beneficiary` (.abas:92) | ABA-09 |
| `ContextsLib.signedBy(txInfo, pkh)` (java:15) | `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (.abas:92) | ABA-15; semantics verified below |

`signedBy` semantics audit (read `julc-stdlib/…/lib/ContextsLib.java:106-117` at
the pinned commit): `for (PubKeyHash sig : txInfo.signatories()) if
(Builtins.equalsByteString(sig.hash(), pkh)) found = true; else found = found;`
— byte-equality membership with **no early exit** (the `else found = found`
no-op at :112-114 forces the complete-list walk). The locked surface's `IN`
over `Ctx.Signers` (`LIST OF PaymentKeyHash`) is the same admitted set, and the
Phase 8 authority independently fixes the complete-list validation ("Generated
runtime checks validate the complete list before membership is evaluated,
including elements after a match"). The artifact's rendering claim at .abas:34-41
is therefore correct in both semantics and admitted set.

Dead code and unread field, both disclosed and correctly dropped:
`isPastDeadline` (java:7-9) is never called by `validate` (java:12-16, the only
entry point) — verified by reading the whole 17-line file; the datum `deadline`
field (java:5) is never read by the policy. The artifact adds no deadline
REQUIRE (.abas:58-65 argues this would strengthen the source — correct), so no
ABA-21 boundary reading applies (ABA-21 pins readings for *live* time fences;
this helper is dead). Redemeer is an ignored parameter (java:12), so no
`SELECT CASE` — exactly the accepted pilot CU-148 precedent
(`CU-148…abas`: grep "SELECT CASE" → 0; `REQUIRE SpendDatum.Owner IN
Ctx.Signers` at :39). No policy-bearing literal exists in the source; none is
missing. Net acceptance relation is stated in the artifact (.abas:73-79) and in
LIMITATIONS.md:30 (ABA-22 satisfied): neither weaker nor stronger on
stand-in-decodable data; stronger on deadline-fails-PosixTime data (rejects at
the DIM, LD-A3) — the carrier-typing deviation is disclosed (.abas:52-56), not
silenced.

Subject selection: W6 row is a compiler-artifact collection; the row pin fixes
the subject to the single file (path + sha256), which is what was translated;
the remainder is disclosed as untranslated (modulo the F-1 miscount).

### 2. Surface legality — PASS

Every form is character-for-character sanctioned by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, read this session):
`CONTRACT`/`TARGET PlutusV3`/`USES VestingDatumV1` (fixture:1-3; ABA-01/03),
`VALIDATOR` + indented `SPENDING CONTEXT Ctx` + `END VALIDATOR` (fixture:5-6,14;
ABA-04), `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (fixture:7; ABA-07),
`REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (fixture:10; ABA-15), `ACCEPT`
(fixture:13; ABA-05), `END VALIDATOR`/`END CONTRACT` (fixture:14-15). Apostrophe
comments only (ABA-02/18): mechanical scans found no tab, no `*>`, no `REM`.
No `WITH`/`MATCH`/`SELECT CASE`/`CONST`/loop/pre-lock builtins anywhere; no
cross-language leakage. The artifact is the fixture minus the second REQUIRE —
i.e. purely authority-sanctioned surface. Route behavior was judged by
sanction, not acceptance (A3): the E2101 rejection is the documented pre-lock
route demanding a dotted TARGET, the same rejection the fixture itself incurs
(style guide, "Parse route").

### 3. Idiomaticity — PASS

Layout, statement idiom, and naming follow the fixture (tier-1 authority; the
FC00-FC07 examples are tier-3 for naming/layout only and the fixture wins where
they differ — the artifact uses the fixture's spellings throughout).
`CONTRACT FamilyJulcVesting` matches the `Family<Unit><Phrase>` shape
(ABA-17) and the W6 sibling shapes (`FamilyPlutoSignerCheck`,
`FamilyPurusSignatureValidator`). `VALIDATOR Vesting` is PascalCase; noun-style
validator names are established accepted campaign practice (`grep -h
"^VALIDATOR" */*.abas` → `Vesting` ×6 incl. this file, `Escrow` ×6,
`Marketplace` ×4, …). One REQUIRE per policy condition with a rationale comment
(.abas:89-92) is exactly ABA-10. No non-idiomatic-but-legal construct found.

### 4. Honesty — PASS (no class-4 trigger)

Every testable claim in SOURCE.md/LIMITATIONS.md (adabasic sections) and the
artifact banner was audited: source hash claim (true — re-hashed); ContextsLib
line citations (true — `getTxInfo`/`ctx.txInfo()` at :38-41 exact; `signedBy`
span is :106-117, the banner's ":106-118" includes the one trailing blank line
— substantively accurate; `equalsByteString` at :110 exact); Phase 8
VestingDatum shape claim (true — authority text: "VestingDatum accepts only tag
0 with a 28-byte payment-key hash at field 0 and an arbitrary-precision integer
POSIX time at field 1"); LD-A3 Ctx.Signers/complete-list/IN claims (true —
quoted verbatim from the authority); CU-231/CU-232/CU-148 precedent citations
(true — artifacts read; CU-148 is accepted pilot precedent, CU-231/232 are
sibling-convention references, correctly described in LIMITATIONS.md:34 as
"sibling W6 conventions"); parse-gate-not-run-by-lane disclosure (consistent
with ABA-24 and with VERIFICATION.md recording the controller's run). The one
inaccuracy found (F-1) is a class-5 header-data defect, not an overstated
fidelity / missing limitation / fake verification datum.

### 5. License/provenance — REVISE (F-1 only)

All twelve A1 fields present and correct (.abas:1-12): unit-id, corpus-row
CC-0233, repo bloxbean/julc, pin 4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6,
path, source-sha256 (verified), license MIT (matches row), purpose spending
(matches `@SpendingValidator`), base-commit 2c2700dcc…, date 2026-09-30, lane
`w6-cu-0233-adabasic`, reviewer `queued` (correct — round 1, ABA-24(1): never
self-fill). Lowercase key spelling and `w6-cu-NNNN-adabasic` lane id match the
uniform campaign convention (surveyed: all 130+ .abas artifacts, incl. accepted
pilot CU-148 `pilot-cu-0148-adabasic`). A8: MIT, no hygiene issue. The only
defect in the block is F-1's false sibling-file count.

### 6. Parse evidence — PASS

VERIFICATION.md (adabasic section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…CU-233-julc-java-examples.abas:82:1: [ABAS-E2101] TARGET requires a dotted
target name`. I reproduced the gate myself this session:

```
$ _build/install/default/bin/adabasic parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.abas
…CU-233-julc-java-examples.abas:82:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic (absolute path, code, span, message), exit 1. Line 82
is `TARGET PlutusV3` — the locked spelling (fixture:2); the pre-lock route's
demand for a dotted target is the documented route/fixture divergence.

**A6 determination: confirmed.** (a) every locked-surface form in the artifact
is fixture/authority/style-guide sanctioned (class 2 above); (b) the parse
failure is reproduced by me and logged in VERIFICATION.md. On F-1's correction
landing, the artifact is `accepted-pending-route`.

---

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `7dbb29f7…3677480` (matches ask).
2. `shasum -a 256` pinned source `VestingValidator.java` → `8e95f696…f74fb5`
   (matches row record); file read in full (17 lines).
3. Artifact read in full (96 lines); compared line-by-line against the locked
   fixture (read in full).
4. Parse gate: `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `[ABAS-E2101]` at 82:1 (no build/make run; binary present and current enough
   to produce the recorded diagnostic).
5. `ls` + `find -name "*.jrl" | wc -l` on the corpus examples dir → 3 `.java` +
   7 `.jrl` (basis of F-1).
6. Read `ContextsLib.java:1-130` at the pin; verified getTxInfo (:38-41),
   signedBy (:106-117), `Builtins.equalsByteString(sig.hash(), pkh)` (:110),
   no-early-exit loop.
7. Phase 8 authority text extraction (tags stripped) → verified the
   VestingDatum-shape, Ctx.Signers/LIST OF PaymentKeyHash, complete-list
   validation, and `IN` ordinary-membership statements.
8. Precedent reads: CU-148 .abas (0 `SELECT CASE`; `REQUIRE … IN Ctx.Signers`
   :39), CU-231/CU-232 .abas bodies+headers; campaign-wide surveys of
   `' lane:` values, `^VALIDATOR` names, and header-key casing across all
   `*/\*.abas`.
9. Hygiene scans on the artifact: no tab, no `*>`, no `REM`.
10. Hashed SOURCE.md / LIMITATIONS.md / VERIFICATION.md (see SHA256SUMS).

## What I did NOT check

- The controller's process claims I cannot observe ("5/5 provenance_ok",
  "controller pre-resolved and hash-verified") — accepted as process context,
  credited as zero proof; the adabasic-relevant hash claim I re-verified
  myself.
- The unit's four sibling-language artifacts (cabol/pascard/karda/cardalog)
  and their parse entries in VERIFICATION.md — out of scope for this cell;
  their companion text was read only as context for unit story consistency
  (all four languages render the same no-deadline-leg policy).
- No campaign ledger (units.jsonl, coverage.jsonl, review-log.jsonl,
  catalogue-map.jsonl, STATUS.md) was read or written; row data came from the
  ask and my own hash/read verification.
- Schema-product resolution for `USES VestingDatumV1` at the base commit is
  not machine-testable here (campaign-recorded stand-in; corroborated by the
  fixture's own `USES VestingDatumV1` and CU-148's `PubKeyDatumV1` pattern).
- No dune build, make, or corpus-code execution (per laws); git used
  read-only, not at all beyond the environment snapshot.
