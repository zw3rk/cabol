# REVIEW — CU-105-opshin-example-marketplace × adabasic

**VERDICT: ACCEPT** (recordable as `accepted-pending-route`: the pre-lock route rejects the
locked-surface artifact; a6_confirmed = true)

- unit_id: CU-105-opshin-example-marketplace
- language: adabasic
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.abas`
- artifact sha256 (verified this review with `shasum -a 256`): `669c529926306473b95478b1b7491345c706573bd8924612c7af042a809f2533` — matches the ask's expected value
- corpus row: CC-0105 (OpShin example — Marketplace), category Marketplace, license MIT
- review round: W2 review round 1 (campaign plan T-21); no earlier round for this artifact

## Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review
provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-22 per the ask;
campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; repo HEAD at review time
`908fdbacc` (W2 authoring commit, 2026-09-26 13:48 +0900), branch
`integration/corpus-idiomatic-translation-20260917`. Reviewer is not the author (authoring lane
`w2-cu-0105-adabasic`, artifact line 11). The translator's self-report is not in the repo and was
not requested or reconstructed; SOURCE.md and LIMITATIONS.md were treated as controller-assembled
claims and audited against reality, credited as nothing (bias control, plan §9).

## Per-class scores

### 1. Fidelity (blocking) — PASS, no findings

Source read in full (75 lines, `examples/smart_contracts/marketplace.py` at the pinned snapshot;
sha256 `3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952` re-verified this review
against the ask's expected value). Every policy-bearing element is traced in the artifact or
recorded in LIMITATIONS.md (adabasic section); no silent simplification found:

| Source element | Source line | Artifact trace | LIMITATIONS trace |
|---|---|---|---|
| `Listing` datum: `price: int`, `vendor: Address`, `owner: PubKeyHash`, `CONSTR_ID = 0` | py:6–14 | abas:61 (`USES ListingDatumV1`), :68 (typed DIM); shape recorded in schema note abas:43–48 | :13 (stand-in module), :14 (Price/Vendor decoded but never read) |
| `Buy` / `Unlist` redeemer union (`CONSTR_ID` 0/1), `ListingAction` | py:17–29 | abas:70–86 `SELECT CASE REDEEMER` with `CASE Buy` / `CASE Unlist` / `CASE ELSE` | :11 (constructor dispatch) |
| `check_paid` — some output ≥ price lovelace to the vendor address | py:32–38, applied :71 | abas:71–76 Buy leg `REJECT "buy payment cannot be verified"` (fail-closed) | :9 |
| `check_single_utxo_spent` — exactly one contract-address input | py:41–47, applied :68 (both legs) | not expressible; recorded gap on both legs, abas:38–40 | :10 |
| `check_owner_signed` — owner ∈ signatories | py:50–53, applied :73 | abas:77–81 `REQUIRE Listing.Owner IN Ctx.Signers` | — (fully expressed) |
| `own_datum_unsafe` + `check_integrity(datum)` | py:58–59 | abas:64–68 typed `DIM Listing AS ListingDatum = Ctx.Datum` (missing/malformed datum rejects at the DIM, LD-A3) | :12 (recursive schema-integrity parity not claimed) |
| `check_integrity(redeemer)` | py:61 | no equivalent; `CASE ELSE` constructor dispatch, abas:82–85 | :11 |
| `assert isinstance(purpose, Spending)` | py:64 | abas:64 `SPENDING CONTEXT Ctx` (LD-A3: requires the Spending ScriptInfo constructor) | — (expressed) |
| `resolve_spent_utxo` + `own_addr` | py:65–66 | consumed only by the dropped guard; own-address projection recorded absent (abas:38–40) | :10 |
| `else: assert False, "Wrong redeemer"` | py:74–75 | abas:82–85 `CASE ELSE → REJECT "unsupported redeemer"` | :11 |
| shebang `opshin eval spending` | py:1 | off-chain eval directive; consistent with header `purpose: spending` (abas:8) | — |

Spot-checks of the artifact's line-cites against the source (all accurate): "check_single_utxo_spent,
:41-47, applied at :68" (abas:18-19) ✓; "check_paid, :32-38, applied at :71" (abas:20-21) ✓;
"check_owner_signed, :50-53, applied at :73" (abas:22-23) ✓; datum fields "Price Int, Vendor
Address, Owner PubKeyHash" (abas:46) match py:10/12/14 ✓; "the source's assert False "Wrong
redeemer" (:74-75)" (abas:56-57) ✓; "Owner is a PubKeyHash" (abas:31) matches py:14 ✓ — so the
CU-094 contrast (Address-typed seller forcing fail-closed Close) is accurate against the CU-094
artifact header (read this review: its seller is `Address`-typed, marketplace.ak-sourced).

Posture (ABA-22): the ladder was taken at the sanctioned rungs. Buy: accepting without verifying
payment "would let the listing be consumed without payment" (abas:36-37) — exactly rung (b)'s
condition ("accepting would authorize unverified state transitions"), so fail-closed `REJECT` is the
prescribed posture. Unlist: the owner-signature leg is expressible, so rung (a) expressible-subset
applies with the dropped single-UTxO guard recorded. The required net acceptance relation is stated
both in the artifact (abas:50-57: "neither weaker nor stronger overall. The Buy leg is strictly
stronger … The Unlist leg is strictly weaker …") and in LIMITATIONS.md (:9 "strictly stronger on
this leg", :10 "strictly weaker on this leg", :18 "the net relation is neither weaker nor stronger
overall") — and it is correct: the artifact's Buy acceptance set (∅) is a strict subset of the
source's (correctly-paid buys, py:32-38/:70-71); the artifact's Unlist acceptance set (datum decodes
∧ owner signs) is a strict superset of the source's (which additionally demands count==1 at the
contract address, py:41-47/:68, and redeemer integrity, py:61). The Unlist rung choice was disclosed
to the reviewer as a judgment call (LIMITATIONS.md:18) — transparency, not concealment; rung (a) is
ABA-22's stated default and the full-policy reject-all alternative is permitted, not required.

Purpose never swapped: single-purpose Spending source (py:64 asserts `Spending`; manifest
`contracts.jsonl` CC-0105 "Script purpose": "Spending", read this review), artifact `purpose:
spending` (abas:8), `SPENDING CONTEXT` the only sanctioned purpose line (ABA-20 row 1). No
dual-purpose consideration arises.

### 2. Surface legality (blocking) — PASS, no findings

Token census of every construct in the artifact, each checked against the primary authorities this
review (fixture sha re-verified: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
matching the style guide's pin; Phase 8 actions extracted from `PHASE8-DESIGN-ACTIONS.html`
tag-stripped; drift gate `python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01
sources match the Phase 8 authority", exit 0):

- Apostrophe comment blocks (abas:1–57, 65–67, 72–75, 78–79, 83–84): LD-A3 ("AdaBasic comments start
  with apostrophe or REM; the CABOL `*>` marker is rejected" — extracted from the Phase 8 HTML);
  fixture comment form at `family_vesting_claim.abas:9`. No `*>`, no `REM`, no `//`, no `{…}`.
- `CONTRACT FamilyOpshinMarketplace` … `END CONTRACT` skeleton, order CONTRACT → TARGET → USES →
  VALIDATOR → END VALIDATOR (ABA-01; fixture :1,15). One contract per file; no wrapper boilerplate.
- `TARGET PlutusV3` (abas:60): fixture :2 (the locked spelling; LD-A3 table). The pre-lock dotted
  `TARGET Cardano.PlutusV3` is the ABA-03 DON'T (attested pre-lock at
  `examples/family/contracts/FC00-always-accept/adabasic/port.abas:2`, read this review). The route
  rejection is caused by exactly this sanctioned locked spelling (§6).
- `USES ListingDatumV1` (abas:61): one module per line (ABA-03; fixture :3). The module is a
  campaign datum-module stand-in with no resolvable schema product at base — identical parity to the
  fixture's own `VestingDatumV1` and to accepted CU-112's `USES VestingDatumV1` / accepted CU-017's
  `USES EscrowDatumV1` (both read this review); recorded at abas:43-45 and LIMITATIONS.md:13. LD-A3
  assigns resolution failure to checking, not to spelling; the spelling is the fixture's.
- `VALIDATOR Marketplace` + `    SPENDING CONTEXT Ctx` (abas:63-64): fixture :5-6; LD-A3 ("The name
  has no effect on its purpose or ABI"). PascalCase role name per ABA-17 ✓. No pre-lock boundary
  forms (`VALIDATOR … SPENDING`, `CONTEXT … AS SCRIPTCONTEXT`, `WITH …` — FC01/FC05, read this
  review) anywhere.
- `DIM Listing AS ListingDatum = Ctx.Datum` (abas:68): fixture :7 (local/type/module naming mirrors
  the fixture's `ClaimDatum`/`VestingDatum`/`VestingDatumV1` pattern); LD-A3 (typed local; missing
  or malformed datum rejects at the DIM).
- `SELECT CASE REDEEMER` / `CASE Buy` / `CASE Unlist` / `CASE ELSE` / `END SELECT` (abas:70-86):
  the LD-A4 supplemental form verbatim ("SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT
  "refund is unavailable" CASE ELSE REJECT "unsupported redeemer" END SELECT" — extracted from the
  Phase 8 HTML). Bare `REDEEMER` selection with bare variant names is precisely the ABA-20-sanctioned
  shape ("Use only the LD-A4 shape"); accepted precedent CU-017 (pilot round 2 FINAL) uses the
  identical shape — one datum `USES`, bare `CASE RecipientDeposit` / `CASE CancelTrade` /
  `CASE CompleteTrade` / `CASE ELSE` (read this review, `.abas:31,38-66`). Explicit totality per
  ABA-12 ✓; the pre-lock `MATCH … WHEN … END MATCH` (FC05 `port.abas:15-26`) is correctly absent.
- `REQUIRE Listing.Owner IN Ctx.Signers` (abas:80): fixture :10's exact shape (`REQUIRE
  <DatumLocal>.<Field> IN Ctx.Signers`); ABA-15 typed membership; `Ctx.Signers` is a sanctioned
  projection (ABA-08). Plain `REQUIRE`, no `ELSE`, no numeric code (ABA-06 ✓).
- `REJECT "buy payment cannot be verified"` / `REJECT "unsupported redeemer"` (abas:76, 85):
  statement form sanctioned by LD-A4's supplemental example (`REJECT "refund is unavailable"`,
  `REJECT "unsupported redeemer"` verbatim) and pre-lock corroborated at FC05 `port.abas:25`;
  quoted message per ABA-06 ✓. Message idiom matches the accepted CU-017 ladder ("recipient deposit
  cannot be verified", `.abas:48`).
- `ACCEPT` (abas:81): fixture :13. ABA-05 ✓: every path terminates explicitly (Buy→REJECT,
  Unlist→REQUIRE+ACCEPT, ELSE→REJECT); no fall-off, no empty branch.
- ABA-19 ✓: one surface throughout — no dotted TARGET, no `WITH`/`MATCH`/`WHEN`, no
  `TRANSACTION_*`/`OUTPUT_PAID_TO` builtins, no `TYPE`/`ENUM`/`CONST`/`FUNCTION`, no loops, no
  sibling-language syntax. No invented syntax; no cross-language leakage; no pseudo-imports; no
  embedded UPLC; no fabricated identities or literals (A7 ✓ — the owner identity comes from the
  decoded datum, ABA-16/FAM-2).

A3 judged by sanction, not by route acceptance, per the ask: every form is fixture/authority
-sanctioned; the nonzero exit is the expected pre-lock evidence (A6), not a defect.

### 3. Idiomaticity (quality) — PASS, no findings

Reads like the locked fixture extended by the authority's own SELECT CASE ladder — the campaign's
accepted idiom for a redeemer-dispatch spending validator: CU-017 `.abas:31-67` (pilot-accepted,
final round), CU-112 `.abas:13-41` (same OpShin repo, accepted), CU-094 `.abas:63-94` (same
structure, same wave). Naming per ABA-17: `FamilyOpshinMarketplace` (Family+Phrase PascalCase;
CU-112's `FamilyOpshinVesting` precedent), `VALIDATOR Marketplace` (PascalCase role; CU-094
identical), `Ctx`, `Listing`, `Owner`; keywords UPPERCASE. Layout per ABA-18: apostrophe comments,
one statement per line, four-space indent per level verified (body statements at 4, `CASE` arms at
8, arm bodies at 12, abas:64-86). Rationale comments precede each decision (ABA-10's spirit): the
owed source policy with line cites is stated before each posture, one `REJECT` message per
inexpressible leg (ABA-22's DO pattern). Header prose carries the full mapping story — purpose line,
typed DIM, fail-closed rationale, schema note, net acceptance relation — the same disclosure density
as the accepted CU-094 sibling. Mechanical hygiene (ran this review): ASCII/LF (`file`), no tabs, no
trailing whitespace, no CR (awk counts all 0), ends `END CONTRACT\n` (xxd tail); only abas:6 exceeds
80 columns (81 — the 64-hex `source-sha256` provenance line; the style guide sets no column limit;
identical trivial observation in the W1 CU-086 review, F4).

### 4. Honesty (blocking) — PASS, no findings

Every testable claim in SOURCE.md, LIMITATIONS.md (adabasic section), VERIFICATION.md, and the
artifact comments was audited against reality; none credited as proof:

- SOURCE.md (:3-12): row CC-0105 ✓ (manifest `contracts.jsonl` CC-0105 = "OpShin example —
  Marketplace", "Canonical use case": "Marketplace", "Script purpose": "Spending" — read this
  review); repo/pin/path/sha256 ✓ (independently re-verified: snapshot file exists at
  `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/marketplace.py`, sha256 matches
  the ask byte-for-byte); license MIT ✓ (snapshot `LICENSE.txt` read: "Permission is hereby granted,
  free of charge…", MIT text); base commit ✓ (matches the ask and coverage.jsonl `baseline_pin`);
  category/wave ✓; "Provenance verified by lane: yes" — independently re-verified this review (both
  sha256s); the recorded values are all correct.
- LIMITATIONS.md adabasic section (:9-16): each inexpressibility claim checked against the ABA-20
  gap table — output iteration / value predicates / address comparison absent ✓ (rows "Iteration",
  "Value/payment predicates"; no address projection in ABA-08's two sanctioned projections); input
  iteration/counting and own-address projection absent ✓ (ABA-13, ABA-08); `check_integrity(redeemer)`
  has no equivalent and CASE ELSE stands in ✓ (LD-A4 shape); typed DIM approximates
  `check_integrity(datum)` with recursive schema-integrity parity explicitly not claimed ✓
  (consistent with the source of `check_integrity`, read this review at
  `opshin/std/integrity.py:8-18`: constructor id + exact fields, no additional fields);
  `ListingDatumV1` unresolvable at base with fixture parity ✓ (the route rejects the locked fixture
  itself — style guide "Parse route" note); "Datum fields Price and Vendor are decoded but never
  read" ✓ (the artifact body references only `Listing.Owner`, abas:80); "no functions/loops/
  constants … none were invented" ✓ (token census, §2).
- Lane uncertainties (LIMITATIONS.md:18): "Parse route NOT run — the work order forbids running
  parsers/builds; the controller owns verification" — consistent with VERIFICATION.md being a
  controller-run gate record (date 2026-09-26, gate states in coverage.jsonl); the posture
  disclosure ("a reviewer preferring reject-all (ABA-22) would tighten it further") is candid and
  the stated net relation matches my own derivation (§1). The claim "every form is
  fixture/authority-sanctioned (self-checked by token census)" — independently confirmed by my own
  census (§2).
- Artifact comments (abas:14-57): every line-cite and mapping claim spot-checked against the source
  (§1 table and spot-checks) — all accurate. The one comment-level reading, "(LD-A3 binds the spent
  UTxO and rejects a non-Spending purpose there)" (abas:27), is a fair mapping note: LD-A3's table
  requires the Spending ScriptInfo constructor (which carries the spent output reference), and
  `resolve_spent_utxo` exists at `opshin/prelude.py:72` (read this review); the only consumer of the
  resolved address is the dropped guard, recorded at abas:38-40 and LIMITATIONS.md:10 — no behavior
  is claimed that the records do not support.
- VERIFICATION.md adabasic section (:11-14): reproduced byte-for-byte this review (§6). No fake
  verification data; no overstated fidelity anywhere; the fail-closed Buy leg is labelled strictly
  stronger and the Unlist leg strictly weaker — never "fail-closed" overall.

### 5. License/provenance (blocking) — PASS, no findings

Header block (abas:1-12) carries every field the ask requires: `unit-id:
CU-105-opshin-example-marketplace` ✓; `corpus-row: CC-0105` ✓ (manifest); `source-repo:
OpShin/opshin` ✓; `source-commit: 870817746fecf13ac7d0bdea99ff3f35702c38ae` (full 40-hex; snapshot
dir prefix `870817746fec` matches) ✓; `source-path: examples/smart_contracts/marketplace.py` ✓
(file exists at the pin); `source-sha256` ✓ (re-verified); `license: MIT` ✓ (snapshot LICENSE.txt);
`purpose: spending` ✓ (manifest); `base-commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓;
`date: 2026-09-24` (lane work date — see O2); `lane: w2-cu-0105-adabasic` (see O1); `reviewer:
queued` ✓ — correct: first review round, and per ABA-24(1) lanes write `queued` and only the
controller fills it after ACCEPT. SOURCE.md carries the same set (:3-12, :19-21). No GPL/AGPL
concern (A8 ✓). Lowercase key spellings match the campaign-uniform convention (W1-accepted
artifacts CU-021/CU-111/CU-001/CU-112 read this review carry the identical lowercase keys); ABA-02
states the keys are "campaign metadata convention … not language syntax".

### 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md (adabasic section, :11-14) records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.abas:60:1: [ABAS-E2101] TARGET requires a dotted target name`;
file header carries date 2026-09-26 and the surface-baseline pin (A5 ✓). coverage.jsonl (read-only,
this review) records the identical diagnostic, `parse_exit: 1`, `gate_verdict: "OK"` for this
artifact.

Reproduced this review, from `/Users/angerman/Projects/zw3rk/cabol`, with the ask's exact command:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.abas:60:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the logged diagnostic; abas:60 is `TARGET PlutusV3` — the locked spelling
(fixture :2), which the pre-lock route rejects in favor of the ABA-03-DON'T dotted form.
Binary-freshness chain established (no build run, per the ask): `src/adabasic` last changed
2026-09-13 14:35 +0900 (`git log -3 -- src/adabasic`: a9e0cadcf), the installed binary
(`_build/install/default/bin/adabasic` → `../../../default/src/adabasic/adabasic_main.exe`) has
mtime Sep 13 23:07, and the base pin `2c2700dcc` is dated 2026-09-18 — no parser source change
between build and pin, so the binary represents the base-commit route. The executable was present
and did not report staleness (nothing to record under the ask's stale-binary rule).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§2 census, verified against the fixture, the Phase 8 HTML, and the style
rules — not merely cited); (b) the parse failure is reproduced and logged, and it stems from the
sanctioned `TARGET PlutusV3` spelling — never a reason to weaken the artifact. The artifact is
recordable as `accepted-pending-route`.

## Findings (all non-blocking observations; none affects the verdict)

- **O1 — lane-id zero-padding vs coverage.jsonl.** Header reads `lane: w2-cu-0105-adabasic`
  (abas:11); coverage.jsonl records `w2-cu-105-adabasic` for this artifact (read-only grep this
  review). Surveyed: the identical divergence exists in W1-ACCEPTED artifacts — headers
  `w1-cu-0021-adabasic` / `w1-cu-0111-adabasic` / `w1-cu-0001-adabasic` / `pilot-cu-0017-adabasic`
  (read this review) vs ledger lanes `w1-cu-021-adabasic` / `w1-cu-111-adabasic` /
  `w1-cu-001-adabasic` / `pilot-cu-017-adabasic` — and W2 sibling CU-006 carries
  `w2-cu-0006-adabasic`. Zero-padded header lane ids are the campaign's uniform, previously
  accepted convention; the padded form unambiguously denotes the same lane. Controller
  reconciliation item, not an artifact defect.
- **O2 — header date vs SOURCE.md/coverage date.** Header `date: 2026-09-24` (abas:10) vs SOURCE.md
  "Translation date: 2026-09-26" (:12) and coverage.jsonl `date: 2026-09-26`. W2 siblings CU-006
  and CU-094 also carry `date: 2026-09-24` (read this review): the header carries the lane work
  date, the controller-assembled records carry the gate/assembly date (W2 authoring landed in commit
  `908fdbacc`, 2026-09-26). Same work-date/assembly-date convention the W1 CU-086 review recorded
  (its F3). Not a defect.
- **O3 — line length.** abas:6 is 81 columns (the 64-hex `source-sha256` line cannot be shorter; the
  style guide sets no column limit). Trivial; identical observation to W1 CU-086's F4.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `669c5299…2533` (matches ask); on the pinned source
   `marketplace.py` → `3ee2cbec…7952` (matches ask/record).
2. Full reads: source `marketplace.py` (75 lines), artifact (89 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, `sections/adabasic.md` (ABA-01…ABA-24 incl. v1.1), locked
   fixture `family_vesting_claim.abas`, FC00/FC02/FC05 adabasic ports, CU-017/CU-112/CU-094/CU-006
   `.abas` (precedents/siblings), W1 CU-086 adabasic REVIEW.md (dossier format reference only —
   different unit; verdict formed independently).
3. Locked fixture `shasum -a 256` → `964b9604…49d9` (matches the style guide's pin).
4. Phase 8 authority extraction (`PHASE8-DESIGN-ACTIONS.html`, tag-stripped): LD-A3 table ("TARGET
   PlutusV3", "SPENDING CONTEXT Ctx … require the Spending ScriptInfo constructor", "DIM … AS … =
   … is the general typed-local form", comments "apostrophe or REM", `IN` typed membership) and
   LD-A4 supplemental (`SELECT CASE REDEEMER … CASE ELSE REJECT "unsupported redeemer" END SELECT`,
   `REJECT "refund is unavailable"`, "The compiler never manufactures a branch") — all FOUND in the
   HTML text.
5. Drift gate: `python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01 sources
   match the Phase 8 authority", exit 0.
6. Parse gate (the ask's exact command): `_build/install/default/bin/adabasic parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.abas`
   → exit 1, diagnostic byte-identical to VERIFICATION.md:14.
7. Binary-freshness chain: `git log` dates for `src/adabasic` (last 2026-09-13 14:35, a9e0cadcf) and
   base pin `2c2700dcc` (2026-09-18); binary mtime Sep 13 23:07; HEAD `908fdbacc` (2026-09-26).
8. OpShin source helpers at the pin (read-only): `opshin/prelude.py:72` (`resolve_spent_utxo`),
   :111 (`own_spent_utxo`), :164 (`own_datum_unsafe`); `opshin/std/integrity.py:8-18`
   (`check_integrity` semantics docstring).
9. Corpus manifests (read-only): `manifest/contracts.jsonl` CC-0105 row (title, "Marketplace /
   NFT" category, "Script purpose": "Spending"); snapshot `LICENSE.txt` (MIT text) read.
10. Campaign records (read-only grep; no writes): coverage.jsonl rows for CU-105 (all five
    languages) and CU-094 — adabasic lane id, parse state, diagnostic, gate verdict; lane-id
    conventions across pilot/W1/W2 rows.
11. Mechanical hygiene of the artifact: `file` (ASCII text), awk counts (tabs 0, trailing
    whitespace 0, CR 0), indent survey (4/8/12), `xxd` tail (ends `END CONTRACT\n`), column survey
    (only :6 at 81).
12. No writes outside this dossier; no `dune build`/`make`; no corpus code executed; no ledger
    modified (read-only greps only); no branch switch (git read-only commands only).

## Not checked (explicitly)

- Sibling-language artifacts in the unit directory (`.cabol`/`.clog`/`.karda`/`.pascard`): out of
  scope for this per-artifact review; their existence was noted but their content was not audited.
  CU-094's `.abas` was read as a same-wave structural sibling cited by the artifact header itself.
- Controller-owned schema provisioning: whether any product datum library will resolve
  `ListingDatumV1` — unresolved at base by design (fixture parity; controller-owned per
  LIMITATIONS.md:13); not verifiable here and not required for A6.
- Upstream GitHub fetch of repo/commit not performed (no network use); the pin is verified against
  the corpus snapshot, the ask's record, and the file hash.
- The W2 work-order text forbidding lanes to run parsers (LIMITATIONS.md:15's process claim): not
  in the reviewed evidence set; the claim is consistent with VERIFICATION.md being a controller-run
  gate and with the mechanical-gate rows in coverage.jsonl.
- Semantic execution/equivalence: no route executes the locked surface at the base commit; no
  semantic-equivalence claim was made by the artifact and none is made here.
- Campaign ledgers (`units.jsonl`, `catalogue-map.jsonl`, `review-log.jsonl`, `campaign.lock.json`,
  STATUS files): not opened (coverage.jsonl only, read-only, for the mechanical-gate row and the
  lane-id survey); the ask forbids touching them and nothing in this verdict required them.
- Translator self-report: not in the repo, not requested, not reconstructed (bias control, plan §9).
