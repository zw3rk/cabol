# Senior review (pilot round 1, T-14) — CU-112-opshin-example-vesting × adabasic

**VERDICT: REVISE** (round 1 of max 2, rubric §4) — **a6_confirmed: true**. Classes 1, 2, 4, 5, 6
PASS with zero blocking findings; class 3 (idiomaticity) carries two findings with exact corrections
(F-1 contract name, F-2 comment quotation). The sole parse rejection is the fixture-mandated locked
`TARGET PlutusV3` form, reproduced by me byte-identically to `VERIFICATION.md` — baseline evidence,
not a defect (rubric §5). The corrections are small; after a revise lane applies them the artifact
qualifies for **`accepted-pending-route`** (a6 stands: the rename does not change the route outcome —
the diagnostic is at line 14 `TARGET`, independent of the line-13 contract name).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas` — 41 lines (`wc -l`), sha256 `c60baf18f7e69b3bfbcc6b7d56d44220af546f6e57543188b4ee193946d3350c` (my `shasum -a 256` run; equals the hash named in the review ask and `coverage.jsonl:36`).
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (same directory), all read in full; every testable claim re-verified independently (§4, §8).
- **Source of record:** corpus row CC-0112, `OpShin/opshin` @ `870817746fecf13ac7d0bdea99ff3f35702c38ae`, `examples/smart_contracts/vesting.py`, sha256 `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885` — **verified by my own `shasum -a 256` run**; file read in full (38 lines). Corpus read and hashed only, never executed.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; campaign review date 2026-09-22 per the controller's ask (host clock at session execution: 2026-09-23 04:57 KST — same campaign window, recorded for honesty); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git show -s` → "Fri Sep 18 20:58:26 2026 +0900 review(stage0): accept finite R4 exit correction"). Pilot review round 1 (plan T-14).
- The translator's L-4 self-report is not in the repo and was not requested or reconstructed (bias control, plan §9). `SOURCE.md`/`LIMITATIONS.md` were treated as controller-assembled claims and audited against reality; none was credited as proof.
- Disclosure: I read the sibling dossier `reviews/pilot-r1/CU-041-…-adabasic/REVIEW.md` (a reviewer product, not translator reasoning) as batch-convention evidence (header keys, diagnostic precedent, advisory-vs-finding posture). My verdict is formed from my own independent audit of this artifact, its source, and the authorities; where CU-041's posture was arguably lenient (its N-3), I distinguish it on the facts rather than follow it (§3). No other sibling review dossiers were read.
- Reviewer is not the author (plan I-6/L-5). Writes confined to this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), no `src/`, `test/`, `examples/`, `Makefile`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, no locked-surface migration dossier file, and no corpus file was created, modified, or staged; ledgers were **read-only grepped** where cited. No `dune build`, no `make`, no branch switch. Corpus never executed.

## 0. Authorities used (all read this session; hashes in SHA256SUMS)

| Authority | Path | Note |
|---|---|---|
| Rubric | `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` | six classes, verdict rules, §5 A6 caveat |
| Style guide (adabasic) | `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` | ABA-01…ABA-20; fixture reproduced verbatim; fixture hash re-verified |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.abas` | sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — **matches the style guide's stated hash** (my run) |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | LD-A3 (ValidityStart normalization extracted verbatim from the HTML), LD-A4, FAM-1, FAM-2 extracted via python3 tag-strip; LD-A3 full checked-meaning table also read via its mirror `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json:196` (read-only) |
| FC00–FC07 canonical examples | `examples/family/contracts/FC0*/adabasic/*.abas` | all 13 files surveyed for `CONTRACT` naming (grep); pre-lock surface — naming/layout/idiom authority only |
| Schema product | `src/kernel/sc_fixture.ml:64-67`; `src/adabasic/residual_sc_legs.ml:33-34` | `VestingDatum = Constr 0 [B beneficiary; I deadline_ms]` — two fields, matches the source datum exactly |
| Campaign ledgers (read-only) | `corpus-idiomatic/cardano-2026-08-29/{units,catalogue-map,coverage,review-log}.jsonl` | CC-0112 row, coverage gate row, review-log absence check |
| Corpus catalogue (read-only) | `<corpus>/catalogue/tables/contract_catalogue.jsonl:112` | CC-0112: "OpShin example — Vesting", Vesting / timelock, Script purpose Spending |
| OpShin libraries (read-only) | `<corpus>/repositories/OpShin/opshin/870817746fec/opshin/ledger/interval.py`, `opshin/prelude.py`, `opshin/ledger/api_v3.py` | containment/datum-resolution semantics for the fidelity analysis |

## 1. Class 1 — Fidelity: PASS

Source policy (vesting.py, read in full, 38 lines): datum `VestingParams{beneficiary: bytes,
deadline: POSIXTime}` (:5-8); helpers `signed_by_beneficiary` (:11-12, `params.beneficiary in
context.transaction.signatories`), `is_after` (:15-20, `contains(make_from(deadline), valid_range)`),
`deadline_reached` (:23-28); `validator(context)` (:31-38): `assert isinstance(purpose, Spending)`
(:33), `own_spent_utxo` (:34), `resolve_datum_unsafe` (:35), two asserts (:36-37). No redeemer
parameter; no tests or usage harness in the file.

Trace, item by item (artifact line refs):

| Source | Artifact | Verdict |
|---|---|---|
| `assert isinstance(purpose, Spending)` (:33) | `SPENDING CONTEXT Ctx` (:18); LD-A3 (HTML, extracted): "A wrong purpose rejects at SPENDING CONTEXT"; header `' purpose: spending` (:8) | ✓ purpose never swapped (A9) |
| `own_spent_utxo` + `resolve_datum_unsafe` (:34-35; prelude.py:77-91 — inline datum, hash datum via `tx_info.datums`, or fail-if-absent) | `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (:19); LD-A3: "Nothing, a malformed datum, an unresolved type, or an ambiguous type rejects at the DIM statement. No partly decoded datum reaches the following policy statements" | ✓ fail-if-absent preserved; inline-vs-hash witness nuance → advisory N-2 |
| `VestingParams{beneficiary: bytes, deadline: POSIXTime}` (:5-8) | `USES VestingDatumV1` (:15) + `VestingDatum` fields `Beneficiary`/`Deadline`; locked schema product is `Constr 0 [B beneficiary; I deadline_ms]` (`src/kernel/sc_fixture.ml:64-67`) — **two fields, exact match** (LIMITATIONS.md:15 claim verified) | ✓ (name-only type difference; ABA-20 in-file-TYPE gap correctly avoided) |
| `signed_by_beneficiary` — `beneficiary in context.transaction.signatories` (:11-12; `signatories: List[PubKeyHash]`, api_v3.py:765) | `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (:36) — fixture:10 **verbatim**; LD-A3: `Ctx.Signers` is the target-declared projection of `TxInfo.signatories`, typed `LIST OF PaymentKeyHash`; `IN` is the ordinary typed membership operator | ✓ (ABA-15; bytes→PaymentKeyHash typed decode recorded, LIMITATIONS.md:11) |
| `deadline_reached` — `contains(make_from(deadline), validity_range)` (:15-28) | `REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline` (:37) — fixture:11 **verbatim**; ABA-14 DO | ✓ with the recorded 1 ms open-bound slack — equivalence analyzed below |
| no redeemer (:31) | no `SELECT CASE`; comment :26 "The source carries no redeemer, so no CASE is needed" | ✓ no fabricated redeemer ABI |
| helper-function structure (:11-28) | inlined into the two REQUIREs; comment :32-34 | ✓ recorded (LIMITATIONS.md:9, line span "vesting.py:11-28" verified; ABA-20 FUNCTION gap real — style-guide table) |
| assert messages (:36-37) | carried as rationale comment :34-35 | ✓ recorded (LIMITATIONS.md:12, line span ":36-37" verified; ABA-06 "REQUIRE stays plain" verified); comment quotation inexact → F-2 |
| imports `opshin.ledger.interval`, `opshin.prelude` (:1-2) | not translated | ✓ mandatory under ABA-19/A3 (no cross-language imports); substance covered by the inlining entry; pascard section of the same LIMITATIONS.md:55 records it unit-wide |

**Boundary-equivalence analysis (my own, against interval.py:66-104 read this session).**
`make_from(d)` = `[Closed d, Closed +∞)` (interval.py:99-105). `contains(a,b)` = `a.lower <= b.lower
&& a.upper >= b.upper` under the file's inverted `compare` convention (:80-84), with lower-bound ties
broken `Closed < Open` at equal times (:66-77). Cases for `contains(make_from(d), range)` vs the
artifact's `ValidityStart >= d` under LD-A3 normalization (HTML, extracted verbatim: "A finite closed
lower bound t returns t; a finite open lower bound returns t + 1 millisecond. Infinite and malformed
lower bounds reject when the property is evaluated"):

1. **Closed lower bound t:** source ⟺ `d <= t`; artifact ⟺ `t >= d`. **Exact** ✓.
2. **Open lower bound t:** source ⟺ `d <= t` (tie-break `Closed d < Open d` at `d == t` still yields containment when `d <= t`); artifact ⟺ `t+1 >= d`, i.e. also accepts `d == t+1`. **1 ms more permissive** exactly as LIMITATIONS.md:10 records ("for an open lower bound t, LD-A3 yields t+1ms — a 1 ms boundary slack vs exact Plutus containment"). Note the source is the conservative side here: `Open(d-1)` semantically means "valid from d", so the artifact's acceptance is semantically right and the slack direction is honestly disclosed.
3. **NegInf lower bound (empty range):** source rejects (`Finite d` vs `NegInf` → `compare_extended` = -1 → containment false, interval.py:32-44); artifact rejects (LD-A3: infinite bound rejects when evaluated). **Same verdict** ✓.
4. **Upper bound:** with `make_from`, `a.upper = Closed +∞ >= b.upper` always holds (interval.py:56-63, :80-84), so the artifact's silence on the upper bound loses nothing ✓.

No policy-bearing literal, branch, operator, or state transition of the source is missing, altered,
or inverted without a limitations entry. Accept-set differs from the source only in case 2's recorded
1 ms window. → advisory N-1 on the ":10" phrasing; substance correct and restated precisely at :15.

## 2. Class 2 — Surface legality: PASS; A3 judged by sanction, not by route

**The artifact body is the locked fixture, byte-identical modulo the contract name and the added
comment block** — mechanical proof: `diff <(sed -n '13,41p' <artifact> | grep -v "^    '" | grep -v "^$") <(grep -v "^    '" <fixture> | grep -v "^$")` → the **only** difference is
`CONTRACT OpShinVesting` vs `CONTRACT FamilyVestingClaim`. Everything else (`TARGET PlutusV3`,
`USES VestingDatumV1`, `VALIDATOR Claim`, `SPENDING CONTEXT Ctx`, `DIM ClaimDatum AS VestingDatum =
Ctx.Datum`, both `REQUIRE` lines, `ACCEPT`, `END VALIDATOR`, `END CONTRACT`) matches fixture:2-15
verbatim.

Form-by-form sanction inventory:

| Artifact form (lines) | Sanction |
|---|---|
| `' Key: value` provenance header (:1-12) | ABA-02 (apostrophe comment form; keys = campaign metadata convention); LD-A3 "AdaBasic comments start with apostrophe or REM" |
| Rationale comment block incl. a bare `'` separator line (:21-35) | fixture:9 idiom; ABA-10 "rationale comment when intent is not obvious"; comment = apostrophe to end of line (LD-A3) |
| `CONTRACT OpShinVesting` … `END CONTRACT` (:13, :41) | form sanctioned (ABA-01; fixture:1,15); **name choice is the F-1 class-3 finding** (ABA-17 shape) |
| `TARGET PlutusV3` (:14) | ABA-03 DO; fixture:2; LD-A3 table row 1. The dotted `TARGET Cardano.PlutusV3` is the **pre-lock** form (FC00 `port.abas`:2) — correctly NOT used |
| `USES VestingDatumV1` (:15) | ABA-03; fixture:3; module is real at base (`src/kernel/sc_fixture.ml:64`), so no pseudo-import (A7) |
| `VALIDATOR Claim` (:17) | ABA-04/ABA-17; fixture:5 — the fixture's role/action name; source validator anonymous, so no source name to mirror |
| `SPENDING CONTEXT Ctx` (:18) | ABA-04; fixture:6; LD-A3 purpose constraint |
| `DIM … AS … = Ctx.Datum` (:19) | ABA-07; fixture:7; LD-A3 general typed-local form |
| `REQUIRE <field> IN Ctx.Signers` (:36) | ABA-15/ABA-09/ABA-08; fixture:10 verbatim |
| `REQUIRE Ctx.ValidityStart >= <field>` (:37) | ABA-14; fixture:11 verbatim; only sanctioned context projections used (ABA-08) |
| `ACCEPT` (:39), `END VALIDATOR` (:40), `END CONTRACT` (:41) | ABA-05/ABA-04/ABA-01; fixture:13-15 |

No pre-lock or foreign forms anywhere: no dotted TARGET, no `WITH … AS`, no `TRANSACTION_*` builtins,
no `MATCH/WHEN`, no `CONST` or identity literals (ABA-16/FAM-2 — FAM-2 extracted from the HTML:
"FC01 reads its beneficiary from the decoded datum and embeds no identity literal … the compiler
never hashes a label to invent an identity"; the artifact embeds none), no `FOR EACH`, no in-file
`TYPE`, no `FUNCTION`, no boolean `AND`/`OR`, no `*>`/`//`/`%` comments, no embedded UPLC, no host
code, no expected-answer tables (A7), one surface throughout (ABA-19). Hygiene (my checks): 41 lines,
`file` → ASCII text, zero tabs, zero trailing-whitespace lines, CR count 0, four-space indent, one
statement per line (ABA-18).

## 3. Class 3 — Idiomaticity: TWO FINDINGS → REVISE with exact corrections

The artifact reads like the locked fixture extended by a well-voiced rationale block: identical
skeleton, identical REQUIRE spellings, apostrophe comments in fixture voice, PascalCase locals and
fields, uppercase keywords, four-space indent, policy order matching the source's assert order
(ABA-10). Two deviations remain:

**F-1 (blocking class-3 finding, ABA-17) — contract name breaks the sanctioned shape and every
attested precedent.** Artifact:13 `CONTRACT OpShinVesting`. ABA-17: "Name shapes follow the fixture.
`CONTRACT Family<Unit><Phrase>` in PascalCase" — "Family" is outside the angle brackets, i.e. literal.
Evidence of the convention's uniformity (my greps this session):
- Fixture: `CONTRACT FamilyVestingClaim` (fixture:1).
- All 13 canonical FC00–FC07 adabasic examples: `FamilyAlwaysAccept`, `FamilyGiftSimple`,
  `FamilyHashlockPort`, `FamilyHashlockRefund`, `FamilyHelloOwner`, `FamilyMultisigThreshold`,
  `FamilyOneShotMint`, `FamilyVaultCancel`, `FamilyVaultClaim`, `FamilyVaultPort`, `FamilyVesting`,
  `FamilyVestingClaim`, `FamilyVestingRefund` (`grep -h "^CONTRACT" examples/family/contracts/FC0*/adabasic/*.abas`).
- Pilot batch siblings: `FamilyAuction` (CU-005), `FamilyEscrowSwap` (CU-017), `FamilyProductFactory`
  (CU-019), `FamilySimpleTransfer` (CU-029), `FamilySimpleWallet` (CU-032), `FamilyVesting` (CU-041),
  `FamilyTxLevelMinter` (CU-084), `FamilyNftMint` (CU-201) — 8/10 Family-prefixed; this artifact and
  CU-148 (`PlutusAppsPubKey`, unreviewed, out of my scope) are the only outliers.
The lane itself submitted the name for reviewer ruling (LIMITATIONS.md:15: "Names are my choice within
ABA-17: CONTRACT OpShinVesting …"). **Ruling: not within ABA-17** — the shape template is explicit and
no canonical example attests a source-provenance-prefixed contract name. Rubric class 3: "Non-idiomatic
but legal → REVISE with concrete rewrite suggestions"; ACCEPT requires zero findings, so this cannot
be waved through as advisory.
**Exact correction:** artifact:13 → `CONTRACT FamilyOpshinVesting` (collision-checked: the string
occurs nowhere in `examples/` or `test/`; preserves the OpShin provenance distinctness the lane
wanted; avoids collision with CU-041's `FamilyVesting` and the fixture's `FamilyVestingClaim`).
Any `Family<Phrase>` PascalCase name unique in the batch satisfies ABA-17 equally.
**Why not advisory (distinguishing CU-041 review N-3, which I read):** CU-041's naming observation was
*batch-consistent* (all siblings named validators after their source) and concerned ABA-17's looser
"role/action" sub-clause; here the artifact is the *sole reviewed outlier* against an explicit
template backed by 13/13 canonical examples and 8/10 siblings, and the lane expressly asked for a
ruling. Controller integration note: CU-148 carries the same deviation — rule ABA-17 consistently
across the batch (or amend ABA-17 deliberately, which is the controller's/style-owner's call, not
this reviewer's).

**F-2 (minor class-3 finding, quotation accuracy) — comment misquotes the source assert message.**
Artifact:35 renders the message as `"beneficiary signature missing"`; the source (vesting.py:36) reads
`"beneficiary's signature missing"` (possessive apostrophe; LIMITATIONS.md:12 quotes it correctly).
The string is not policy-bearing on-chain (assert messages are diagnostics; the accept/reject sets are
unaffected), so this is quotation discipline in the rationale comment, not a fidelity break.
**Exact correction:** artifact:35 → `' "beneficiary's signature missing" / "deadline not reached" do.`
(an apostrophe inside an apostrophe comment is harmless free text: the comment runs to end of line,
LD-A3). Bundle with F-1 in the same revise round — no separate round needed.

## 4. Class 4 — Honesty: PASS; no REJECT trigger

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic section) / VERIFICATION.md was
independently audited:

| Claim | Audit result |
|---|---|
| Source sha256 / repo / commit / path (SOURCE.md:6-9; header:3-6) | ✓ my `shasum -a 256` of the corpus file = `9bff7695…2885`; snapshot dir pin `870817746fec` = first 12 hex of the commit; file at the stated path; `units.jsonl:77` + `catalogue-map.jsonl:112` + corpus `contract_catalogue.jsonl:112` agree |
| License MIT (SOURCE.md:10; header:7) | ✓ repo `LICENSE.txt` is MIT text ("Copyright (c) 2022 Niels Mündler / Permission is hereby granted…"); snapshot `licenses/OpShin/opshin/870817746fec/LICENSE.txt` byte-identical (same sha `85ab9e9e…291f`, my run); ledger row "MIT"; no GPL/AGPL (A8 clean) |
| Category/purpose "Vesting / timelock", Spending (SOURCE.md:5, :18) | ✓ corpus catalogue row CC-0112 ("Canonical use case: Vesting / timelock", "Script purpose: Spending"); source :33 asserts Spending |
| "Provenance verified by lane: yes" (SOURCE.md:19) | ✓ consistent: header hashes are self-identical with SOURCE.md and with my independent hashes |
| Helper line spans "vesting.py:11-28", assert-message spans ":36-37" (LIMITATIONS.md:9, :12) | ✓ exact against the source |
| "the locked surface has no FUNCTION form (ABA-20 gap table)" (:9) | ✓ style-guide ABA-20 table row "Functions (FUNCTION … END FUNCTION)… Gap" |
| "per ABA-14/FAM-2 … LD-A3 yields t+1ms — a 1 ms boundary slack" (:10) | ✓ verified against interval.py + LD-A3 HTML text (my own 4-case analysis, §1); phrasing nuance → N-1, substance honest |
| "decoded as schema PaymentKeyHash Beneficiary (typed decode per LD-A3); comparison semantics unchanged" (:11) | ✓ FAM-2 ("A value used as a payment key hash has static type PaymentKeyHash"); source signatories `List[PubKeyHash]` (api_v3.py:765); accept-set equivalence: a non-28-byte `beneficiary` can never match a signatory in the source (reject) and rejects at the typed DIM in the artifact — same verdicts |
| "REQUIRE takes no message on the locked surface (ABA-06)" (:12) | ✓ ABA-06 "REQUIRE stays plain" |
| "Parse route not run in this lane … controller-owned verification" (:13) | ✓ and VERIFICATION.md's controller-run data is **byte-exact** (I reproduced exit 1 and the full diagnostic — §6); not fabricated |
| "USES VestingDatumV1 is byte-identical to the locked fixture and its Beneficiary/Deadline fields match the source datum exactly" (:15) | ✓ diff proof (§2); `sc_fixture.ml:64-67` two-field match |
| "Names are my choice within ABA-17" (:15) | ✗ **inaccurate style-conformance judgment** — ruled in F-1. It is a disclosed choice submitted for reviewer ruling, not fabricated data or overstated fidelity; no class-4 (REJECT) trigger |
| VERIFICATION.md adabasic block (:11-14) | ✓ command, exit 1, state `parse-rejected-route-prelock`, diagnostic — all match my reproduction exactly, including the full wording "TARGET requires a dotted target name" (the coverage.jsonl:36 variant is truncated at capture length; the ask's quotation is likewise a truncation) |

No overstated fidelity claim, no missing limitation for any deviation I could find, no fake
verification data. → **PASS**.

## 5. Class 5 — License/provenance: PASS

Artifact header (:1-12) carries every A1 field with correct values (all cross-verified this session):
unit-id `CU-112-opshin-example-vesting` ✓ (= `units.jsonl:77` `unit_id`), corpus-row `CC-0112` ✓
(= ledger `contract_id`/`row_number` 112), source-repo `OpShin/opshin` ✓, source-commit
`870817746fec…` ✓ (= ledger + snapshot dir pin), source-path ✓ (= ledger + on-disk file),
source-sha256 ✓ (= my hash), license MIT ✓ (double-sourced, §4), purpose spending ✓ (A9 — matches
source :33 and catalogue "Script purpose: Spending"), base-commit `2c2700dcc…` ✓ (= ask +
coverage.jsonl `baseline_pin` + `git show -s`), date 2026-09-22 ✓ (campaign date; artifact mtime
Sep 22 22:41), lane `pilot-cc-0112-adabasic` ✓ (batch header convention — CU-041 header:
`pilot-cc-0041-adabasic`; the coverage ledger's `pilot-cu-112-adabasic` spelling is the controller-side
convention, uniform across the batch on both sides → N-4), **reviewer: queued ✓ correct** — this
artifact has had no earlier review round: `grep -n "CU-112" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
→ **empty** (my run); `coverage.jsonl:36` records `"review": "queued (pilot round 1)"`.

SOURCE.md header block: row, repo, pin, path, sha256, license, base commit, date all present and
correct; all five language sections present (complete assembly, unlike CU-041's); adabasic section
names the artifact path and source purpose correctly. Advisory carry-overs: header key spellings are
lowercase-dash vs ABA-02's illustrative Title-Case keys — batch-uniform and already flagged as
controller pin-item N-5 in the CU-041 review (→ N-3 here).

## 6. Class 6 — Parse evidence: PASS; A6 determination

`VERIFICATION.md` (adabasic section) records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`.

**My reproduction (from `/Users/angerman/Projects/zw3rk/cabol`):**
`_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas`
→ **exit 1**, stdout (complete):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`
— **byte-identical to the logged diagnostic**. Line 14 col 1 is `TARGET PlutusV3` — the
fixture-sanctioned locked spelling (fixture:2; ABA-03 DO); the route demands the pre-lock dotted
`Cardano.PlutusV3` (FC00:2), which the artifact must NOT use. Corroboration: the locked fixture
itself fails the same route with the same code at its own TARGET line — my run
`_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` →
exit 1, `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` —
exactly as sections/adabasic.md:29-33 states for the base commit.

Binary currency (no stale-executable finding; no build was run — ask prohibition):
`_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14 08:45; `git log -1 -- src/adabasic` →
`a9e0cadcf` Sep 13 14:35 (last change before the build);
`git diff --stat 2c2700dcc..HEAD -- src/adabasic` → **empty**; `git status --porcelain src/adabasic`
→ clean. The installed binary therefore reflects base-pin `src/adabasic`.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§2 inventory — body is the fixture verbatim); the rejection stems **solely**
from the locked `TARGET PlutusV3` form the pre-lock route cannot accept, not from any unsanctioned
construct, and not from F-1/F-2 (a contract *name* and a *comment* — the diagnostic is at line 14
regardless). (b) The parse failure is reproduced (above) and logged (VERIFICATION.md, matching
byte-for-byte). Per rubric §5 the artifact qualifies for `accepted-pending-route` once F-1/F-2 are
corrected; per the same §5 it must **not** be weakened (e.g. dotted TARGET) to satisfy the pre-lock
route.

## 7. Findings summary

**Corrections required (revise round 1, new lane per rubric §4):**

- **F-1** artifact:13 — `CONTRACT OpShinVesting` → `CONTRACT FamilyOpshinVesting` (ABA-17
  `Family<Unit><Phrase>` shape; fixture:1 + 13/13 canonical examples + 8/10 pilot siblings; name
  collision-checked; any Family-prefixed PascalCase unique in the batch is acceptable). §3.
- **F-2** artifact:35 — restore the source's exact assert-message quotation:
  `' "beneficiary's signature missing" / "deadline not reached" do.` (vesting.py:36-37). §3.
  After the edit: artifact sha256 changes — controller must refresh the coverage row hash and
  re-run/re-log the gate (outcome will be unchanged: exit 1, same 14:1 diagnostic).

**Advisory (no verdict impact; controller integration items):**

- **N-1** LIMITATIONS.md:10 "exact for finite lower bounds" — precise only for finite **closed**
  bounds; the same sentence's open-bound clause and :15 ("exact for finite closed lower bounds")
  carry the correct substance (my interval.py analysis confirms). Optional wording tightening when
  the controller assembles the revised LIMITATIONS.md. §1.
- **N-2** The source's hash-only-datum witness path (`resolve_datum_unsafe` via `tx_info.datums`,
  prelude.py:82-89) has no distinct locked spelling; the artifact relies on LD-A3's `Ctx.Datum`
  semantics and the cardalog section (LIMITATIONS.md:29) records the nuance unit-wide. Route/schema
  backlog item — the artifact has no sanctioned alternative (ABA-08 bars inventing context fields). §1.
- **N-3** Header key spellings (lowercase-dash) vs ABA-02 illustrative keys — batch-uniform; carried
  from CU-041 review N-5; pin the canonical list in the style guide. §5.
- **N-4** Lane-id spelling co-existence: artifact headers `pilot-cc-<row>-<lang>` vs coverage.jsonl
  `pilot-cu-<unit>-<lang>` — batch-uniform on both sides; normalize at integration if desired. §5.
- **N-5** CU-148 (`CONTRACT PlutusAppsPubKey`, unreviewed) carries the same F-1 deviation — rule
  ABA-17 consistently across the batch. §3.

## 8. Checks run (all executed this session, in this order)

1. `shasum -a 256 <artifact>` → `c60baf18…d3350c` = ask's hash = coverage.jsonl:36 ✓; `ls -la` unit dir (five artifacts + three companions)
2. `shasum -a 256 <corpus vesting.py>` → `9bff7695…3a2885` = SOURCE.md/header/ledger/ask ✓; `wc -l` 38; source read in full
3. Read in full: artifact (41 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, locked fixture
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…f649d9` = style-guide-stated hash ✓
5. `diff` artifact:13-41 (comments/blank lines stripped) vs fixture (same stripping) → single difference: the CONTRACT name line (§2 proof)
6. `_build/install/default/bin/adabasic parse <artifact>` → **exit 1**, `…abas:14:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to VERIFICATION.md ✓; same command on the fixture → exit 1, `…abas:2:1:` same code (baseline corroboration) ✓
7. Binary currency: exe/symlink `ls -la`; `git log -1 -- src/adabasic` (`a9e0cadcf` Sep 13); `git diff --stat 2c2700dcc..HEAD -- src/adabasic` (empty); `git status --porcelain src/adabasic` (clean); `git show -s 2c2700dcc…` (Sep 18 2026) ✓
8. Artifact hygiene: `wc -l` 41; `file` → ASCII text; tab grep → none; `grep -nE ' +$'` → none; `tr -dc '\r' | wc -c` → 0 ✓
9. Phase 8 HTML (python3 tag-strip): extracted and read LD-A3 ValidityStart/purpose/DIM/IN semantics verbatim, LD-A4, FAM-1, FAM-2; LD-A3 full checked-meaning table via `phase8-action-ledger.json:196` grep (read-only)
10. OpShin libraries (read-only, never executed): `interval.py:1-110` (compare/compare_lower_bound/compare_upper_bound/contains/make_from), `prelude.py:70-95` + greps (resolve_spent_utxo, resolve_datum_unsafe :77, own_spent_utxo :111), `api_v3.py` greps (signatories :765, PubKeyHash :97); 4-case boundary-equivalence analysis (§1)
11. Schema product: `grep -n VestingDatum src/kernel/sc_fixture.ml` + read :55-75 → `Constr 0 [B beneficiary; I deadline_ms]` two-field match ✓; `src/adabasic/residual_sc_legs.ml:33-34` (pre-lock residual)
12. Ledgers **read-only**: `review-log.jsonl` grep CU-112 → empty (reviewer: queued correct); `units.jsonl:77` + `catalogue-map.jsonl:112` (CC-0112 row: repo/commit/path/sha256/MIT/W1/Spending); `coverage.jsonl:36-40` (five CU-112 gate rows; adabasic row matches VERIFICATION.md); lane-convention grep over coverage.jsonl
13. Corpus catalogue (read-only): `contract_catalogue.jsonl:112` + `.csv:113` (CC-0112, Vesting / timelock, Spending) ✓
14. License: repo `LICENSE.txt` head (MIT text, (c) 2022 Niels Mündler); `shasum -a 256` repo vs snapshot `licenses/OpShin/opshin/870817746fec/LICENSE.txt` → identical `85ab9e9e…291f` ✓
15. Naming survey: `grep -h "^CONTRACT" examples/family/contracts/FC0*/adabasic/*.abas` (13/13 Family-prefixed); sibling corpus `.abas` greps (CU-005/017/019/029/032/084/148/201 → 8 Family, 1 PlutusAppsPubKey); CU-041 artifact header read (convention precedent); `grep FamilyOpshinVesting|OpshinVesting examples/ test/` → no collision ✓
16. Precedent read (disclosed): CU-041 pilot-r1 adabasic REVIEW.md + its SHA256SUMS (format + advisory posture, distinguished in §3)
17. `mkdir -p` this dossier; wrote `REVIEW.md` + generated `SHA256SUMS` (`shasum -a 256` over all cited repo/corpus evidence files) — my only writes

## 9. What I did NOT check

- No `dune build` / `make` (ask prohibition); the installed binary was used as-is (currency established via git evidence, check 7 — not via a rebuild). No parse command reported a missing or stale executable, so no such finding arose.
- No execution of corpus code (OpShin python, tests, tooling); corpus files were read and hashed only.
- The pre-lock route halts at the first diagnostic (line 14); checker behavior on the remainder of the artifact is **not mechanically observable** at base — surface legality of lines 15-41 was judged from the authority chain (A3 by sanction), not from any parser run.
- The other four CU-112 artifacts (cabol/cardalog/karda/pascard) are out of scope; their LIMITATIONS sections were read only as claims to cross-check this artifact's context (e.g. the unit-wide datum-witness nuance), never credited as proof. CU-148's artifact was greped for its CONTRACT name only (batch-convention evidence); it has no review dossier yet and its own review must rule on it.
- Sibling pilot-r1 REVIEW.md verdicts other than CU-041-adabasic (disclosed, §Reviewer identity) were not read — reviewer independence.
- I did not audit the OpShin compiler itself; interval.py/prelude.py/api_v3.py were read as the source's declared semantics at the pinned commit, not executed or type-checked.
- No UPLC-level or execution-unit measurement (no compiling route exists at base for the locked surface).
- Campaign ledgers were read-only grepped for the named cross-checks only; ledger integrity, coverage states of other rows, and STATUS.md were not audited (outside this ask; write-prohibited regardless).
- Whether `Ctx.Datum` at route level resolves hash-only datums via the witness set is unobservable at base (N-2); I verified only the source-side and authority-side texts.

## 10. Disposition

**REVISE** — a **new** revise lane (never the original authoring lane, rubric §4) applies F-1 and F-2
exactly as written; no other artifact change is needed or authorized. Both corrections are
name/comment-level: they do not alter policy, do not alter the parse outcome (still exit 1 at 14:1,
re-log with the new artifact sha256), and do not disturb **a6_confirmed = true**. After the corrected
artifact re-passes this review (round 2), the controller may record it **`accepted-pending-route`**
(rubric §5; A5/A6 satisfied: locked forms sanctioned, rejection reproduced and logged), fill the
header reviewer field per A11/A12 at integration, and carry N-1…N-5 as integration items.
