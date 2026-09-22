# Senior re-review (pilot round 2, L-5 final) — CU-112-opshin-example-vesting × adabasic

**VERDICT: ACCEPT** (round 2 of max 2, rubric §4 — final round for this artifact) —
**a6_confirmed: true**; **parse_clean: false** (exit 1, sanctioned locked form). The controller
records coverage as **`accepted-pending-route`** (rubric §5; ask verdict law step 4). Both round-1
corrections (F-1 contract name, F-2 comment quotation) are applied **exactly as prescribed**, on the
exact lines, against the exact round-1-reviewed bytes; all six rubric classes re-score PASS with
**zero blocking and zero new findings**.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas` — 41 lines (`wc -l`), sha256 `1dafbe1919606d0e0be5de91047ed5e90928fadacb85dfa0c64117bd38b70320` (my `shasum -a 256` run) = the hash named in the ask = `coverage.jsonl:36` `artifact_sha256` (controller refreshed it after the revise, as round 1 required).
- **Round-1 dossier (predecessor's REVISE, read in full before re-scoring):** `reviews/pilot-r1/CU-112-opshin-example-vesting-adabasic/REVIEW.md` + its `SHA256SUMS` (which pin the as-then-reviewed artifact bytes `c60baf18f7e69b3bfbcc6b7d56d44220af546f6e57543188b4ee193946d3350c`).
- **Companions audited as claims (none credited as proof):** `SOURCE.md` (unchanged since round 1 — my hash `9e8e7aac…dc95e` equals the round-1 pin), `LIMITATIONS.md` (updated: sha `00c9610e…0eb38`), `VERIFICATION.md` (regenerated 2026-09-23: sha `20129b3c…4eb6f5`).
- **Source of record:** corpus row CC-0112, `OpShin/opshin` @ `870817746fecf13ac7d0bdea99ff3f35702c38ae`, `examples/smart_contracts/vesting.py`, sha256 `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885` — re-verified by my own `shasum -a 256`; file read in full again (38 lines). Corpus read and hashed only, never executed.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; campaign review date 2026-09-23 (host clock at execution: 2026-09-23 06:44 KST); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git show -s` → "Fri Sep 18 20:58:26 2026 +0900 review(stage0): accept finite R4 exit correction"); HEAD at review `1554b0791`. Pilot RE-REVIEW round 2 (plan L-5), the final round for this artifact.
- Reviewer is not the author and not the round-1 reviewer (fresh spawn). The translator's self-report is not in the repo and was not requested or reconstructed (bias control); `SOURCE.md`/`LIMITATIONS.md` were treated as claims and independently audited. The round-1 `REVIEW.md` is a reviewer product and was used as the corrections checklist per the ask; every fact it relies on that bears on the verdict I re-verified myself this session (source text, fixture, style guide, Phase 8 HTML, ledgers, hashes, parse runs, boundary semantics).
- Writes confined to this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, no locked-surface-migration file, no corpus file created/modified/staged; ledgers read-only grepped where cited. No `dune build`, no `make`, no branch switch. Corpus never executed.

## 1. Round-1 corrections verified against the exact reviewed bytes

The round-1 `SHA256SUMS:1` pins the as-reviewed artifact at `c60baf18…d3350c`. Mechanical proof the
revise is a minimal, exact application of F-1+F-2 to precisely those bytes:

- `git show be17e1b92:<artifact> | shasum -a 256` → `c60baf18…d3350c` — the authoring-commit blob **equals the round-1 pin** (my run).
- `git diff be17e1b92 2a316f449 -- <artifact>` → **exactly two changed lines**, nothing else:
  - `-CONTRACT OpShinVesting` / `+CONTRACT FamilyOpshinVesting` (line 13) — **F-1 applied verbatim** (round-1 §7: "artifact:13 → `CONTRACT FamilyOpshinVesting`").
  - `-' "beneficiary signature missing" / "deadline not reached" do.` / `+' "beneficiary's signature missing" / "deadline not reached" do.` (line 35) — **F-2 applied verbatim** (round-1 §7: restore the possessive apostrophe per vesting.py:36).
- `git diff 2a316f449 HEAD -- <artifact>` → empty; `git status --porcelain <unit dir>` → clean: on-disk bytes = revise-commit bytes = the hash the ask and `coverage.jsonl:36` record.

**F-1 evidence (re-checked this session):** ABA-17 (sections/adabasic.md:252): "`CONTRACT Family<Unit><Phrase>` in PascalCase". `FamilyOpshinVesting` = Family + Opshin + Vesting, PascalCase ✓. Naming survey re-run: 13/13 canonical FC00–FC07 examples Family-prefixed (`grep -h "^CONTRACT" examples/family/contracts/FC0*/adabasic/*.abas`); pilot siblings now 9/10 Family-prefixed (CU-005/017/019/029/032/041/084/112/201; CU-148 `PlutusAppsPubKey` remains the sole outlier → carried advisory N-5, its own review must rule). Collision check: `grep -rn "FamilyOpshinVesting" examples/ test/ src/` → only the artifact itself and `LIMITATIONS.md:15` (the documentation of this correction) — no code collision; distinct from CU-041's `FamilyVesting` and the fixture's `FamilyVestingClaim` ✓.

**F-2 evidence (re-checked this session):** vesting.py:36 reads `assert signed_by_beneficiary(datum, context), "beneficiary's signature missing"` (my full read of the corpus file) — artifact:35 now quotes it verbatim, and `"deadline not reached"` matches vesting.py:37 verbatim ✓. The apostrophe inside the apostrophe comment is harmless free text (comment runs to end of line; LD-A3 extracted verbatim from the HTML: "AdaBasic comments start with apostrophe or REM"). LIMITATIONS.md:12 already quoted the message correctly and remains accurate.

No differently-but-equivalently applied corrections; no unrequested artifact changes (the diff is
exhaustive). LIMITATIONS.md adabasic updates by the controller: line 10 tightened to "exact for
finite **closed** lower bounds" (round-1 advisory N-1 applied — wording now matches my independent
interval.py derivation, §2) and line 15 honestly records the round-1 ruling and correction ("The
authoring lane submitted CONTRACT OpShinVesting as its ABA-17 choice; the pilot round-1 review ruled
that name outside ABA-17's Family<Unit><Phrase> shape, and it is corrected to CONTRACT
FamilyOpshinVesting") — accurate history, no honesty issue. SOURCE.md unchanged (hash equals the
round-1 pin).

## 2. Class 1 — Fidelity: PASS (re-scored; untouched by the revise)

The revise changed a contract *name* and a *comment quotation*; no policy line moved (git diff, §1).
Re-derived independently against the source read in full this session (vesting.py, 38 lines):

| Source | Artifact | Verdict |
|---|---|---|
| `assert isinstance(purpose, Spending)` (:33) | `SPENDING CONTEXT Ctx` (:18); LD-A3 (extracted verbatim from the Phase 8 HTML): "A wrong purpose rejects at SPENDING CONTEXT"; header :8 `' purpose: spending` | ✓ purpose never swapped (A9) |
| `own_spent_utxo` + `resolve_datum_unsafe` (:34-35; prelude.py:72-91 re-read: inline datum, hash datum via `tx_info.datums`, else `assert False`) | `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (:19); LD-A3: "Nothing, a malformed datum, an unresolved type, or an ambiguous type rejects at the DIM statement. No partly decoded datum reaches the following policy statements" | ✓ fail-if-absent preserved; hash-witness nuance → carried advisory N-2 |
| `VestingParams{beneficiary: bytes, deadline: POSIXTime}` (:5-8) | `USES VestingDatumV1` (:15); schema product `Constr 0 [B beneficiary; I deadline_ms]` (`src/kernel/sc_fixture.ml:64-67`, re-read) — two fields, exact match | ✓ (LIMITATIONS.md:15 claim verified) |
| `signed_by_beneficiary` — `beneficiary in context.transaction.signatories` (:11-12; `signatories: List[PubKeyHash]` api_v3.py:765, `PubKeyHash = bytes` :97 — re-grepped) | `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (:36) — fixture:10 verbatim; LD-A3: `Ctx.Signers` typed `LIST OF PaymentKeyHash`, `IN` ordinary typed membership | ✓ bytes→PaymentKeyHash typed decode recorded (LIMITATIONS.md:11); accept-set equivalent: a non-28-byte beneficiary matches no signatory in the source (reject) and rejects at the typed DIM here — same verdicts |
| `deadline_reached` — `contains(make_from(deadline), valid_range)` (:15-28) | `REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline` (:37) — fixture:11 verbatim; ABA-14 | ✓ with the recorded 1 ms open-bound slack — re-derived below |
| no redeemer (:31) | no `SELECT CASE`; comment :25-26 | ✓ no fabricated redeemer ABI |
| helper structure (:11-28) | inlined into the two REQUIREs; comment :32-34; LIMITATIONS.md:9 (span :11-28 verified exact; ABA-20 FUNCTION gap row verified in the style-guide table) | ✓ |
| assert messages (:36-37) | rationale comment :34-35 — **now quoted verbatim after F-2**; LIMITATIONS.md:12 (span :36-37 verified exact; ABA-06 "REQUIRE stays plain" verified) | ✓ |
| imports (:1-2) | not translated; substance covered by inlining entry; unit-wide record in the pascard section (LIMITATIONS.md:57) | ✓ mandatory under ABA-19/A3 |

**Boundary-equivalence re-derivation (my own, against interval.py:1-110 read this session).**
`make_from(d)` = `[Closed d, Closed +∞)` (:99-104). `contains(a,b)` = `lower ∈ {1,0} && upper ∈
{0,-1}` under the inverted `compare` (a<b → 1, a>b → -1; :8-18, :79-83); `compare_lower_bound`
tie-breaks equal finite times by closedness, `Closed > Open` as a lower bound (:67-76). Cases vs the
artifact under LD-A3 normalization (extracted verbatim: "A finite closed lower bound t returns t; a
finite open lower bound returns t + 1 millisecond. Infinite and malformed lower bounds reject when
the property is evaluated"):

1. **Closed lower bound t:** source ⟺ `d <= t` (d<t → lower=1; d==t → closedness tie `compare(1,1)=0`); artifact ⟺ `t >= d`. **Exact** ✓.
2. **Open lower bound t:** source ⟺ `d <= t` (d==t → tie `compare(b_val=0, a_val=1) = 1` → still contained; d==t+1 → `compare(t+1,t) = -1` → rejected); artifact ⟺ `t+1 >= d`, i.e. additionally accepts `d == t+1`. **1 ms more permissive**, exactly as LIMITATIONS.md:10 records ("for an open lower bound t, LD-A3 yields t+1ms — a 1 ms boundary slack"); direction honest (source is the conservative side; `Open(t)` means "valid from t+1", so the artifact's acceptance is semantically right).
3. **NegInf lower bound:** source rejects (`compare_extended(Finite d, NegInf) = compare(0,-1) = -1`, :21-44); artifact rejects (LD-A3: infinite bound rejects when evaluated). **Same verdict** ✓.
4. **Upper bound:** with `make_from`, `a.upper = Closed +∞` dominates every `b.upper` (finite → `compare(1,0)=-1`; open PosInf → closedness tie `compare(1,0)=-1`; closed PosInf → 0), all in `{0,-1}` — the artifact's silence on the upper bound loses nothing ✓.

No policy-bearing literal, branch, operator, or state transition missing, altered, or inverted
without a limitations entry; the accept-set differs from the source only in case 2's recorded 1 ms
window. → **PASS**. (Round-1 advisory N-1's wording tightening is applied in LIMITATIONS.md:10 —
substance and text now agree.)

## 3. Class 2 — Surface legality: PASS; A3 judged by sanction, not by route

Mechanical proof re-run this session: `diff <(sed -n '13,41p' <artifact> | grep -v "^    '" | grep -v "^$") <(grep -v "^    '" <fixture> | grep -v "^$")` → the **only** difference is `CONTRACT FamilyOpshinVesting` vs `CONTRACT FamilyVestingClaim`. The body is the locked fixture (sha `964b9604…f649d9` — my run; matches the style-guide-stated hash and the round-1 pin) verbatim, and the name now has the sanctioned ABA-17 shape.

Form-by-form sanction inventory (re-verified against the style guide, fixture, and Phase 8 text extracted this session):

| Artifact form (lines) | Sanction |
|---|---|
| `' Key: value` provenance header (:1-12) | ABA-02; LD-A3: "AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected" |
| Rationale comment block incl. the bare `'` separator (:21-35) | fixture:9 apostrophe idiom; ABA-10; comment = apostrophe to end of line (LD-A3) |
| `CONTRACT FamilyOpshinVesting` … `END CONTRACT` (:13, :41) | ABA-01/ABA-17; fixture:1,15 — **F-1 corrected; zero class-3 findings remain** |
| `TARGET PlutusV3` (:14) | ABA-03 DO; fixture:2; LD-A3 table row 1; dotted pre-lock spelling correctly NOT used (style guide :97-98 DON'T) |
| `USES VestingDatumV1` (:15) | ABA-03; fixture:3; module real at base (`src/kernel/sc_fixture.ml:64`) — no pseudo-import (A7); LD-A3: "The grammar accepts one module name per line" |
| `VALIDATOR Claim` (:17) | ABA-04/ABA-17; fixture:5; LD-A3: "The name has no effect on its purpose or ABI" — source validator anonymous, no name to mirror |
| `SPENDING CONTEXT Ctx` (:18) | ABA-04; fixture:6; LD-A3 purpose constraint |
| `DIM … AS … = Ctx.Datum` (:19) | ABA-07; fixture:7; LD-A3 general typed-local form |
| `REQUIRE <field> IN Ctx.Signers` (:36) | ABA-15/ABA-09/ABA-08; fixture:10 verbatim |
| `REQUIRE Ctx.ValidityStart >= <field>` (:37) | ABA-14; fixture:11 verbatim; only sanctioned projections (ABA-08) |
| `ACCEPT` / `END VALIDATOR` / `END CONTRACT` (:39-41) | ABA-05/ABA-04/ABA-01; fixture:13-15 |

No pre-lock or foreign forms anywhere: no dotted TARGET, no `WITH … AS`, no `TRANSACTION_*` builtins,
no `MATCH/WHEN`, no `CONST` or identity literals (ABA-16; FAM-2 extracted: "FC01 reads its
beneficiary from the decoded datum and embeds no identity literal … the compiler never hashes a label
to invent an identity" — the artifact embeds none), no loops, no in-file `TYPE`, no `FUNCTION`, no
boolean `AND`/`OR`, no `*>`/`//`/`%` comments, no embedded UPLC, no host code, no expected-answer
tables (A7), one surface throughout (ABA-19; FAM-1). Hygiene (my runs): 41 lines (`wc -l`), `file` →
ASCII text, 0 tab lines, 0 trailing-whitespace lines, 0 CR bytes, four-space indent on every indented
line, one statement per line (ABA-18). → **PASS**.

## 4. Class 3 — Idiomaticity: PASS (zero findings)

With F-1 and F-2 applied exactly, the artifact reads as the locked fixture extended by a
well-voiced rationale block: identical skeleton, identical REQUIRE spellings, apostrophe comments in
fixture voice, PascalCase locals/fields, uppercase keywords, four-space indent, policy order
matching the source's assert order (ABA-10), contract name in the canonical `Family<Unit><Phrase>`
shape attested by fixture:1, 13/13 canonical examples, and now 9/10 pilot siblings (§1 evidence).
The F-2 quotation now matches the source string character-for-character, including the possessive
apostrophe. Nothing new was introduced by the revise (the two-line diff is exhaustive). → **PASS**.

## 5. Class 4 — Honesty: PASS; no REJECT trigger

Every testable claim re-audited this session:

| Claim | Audit result |
|---|---|
| Source sha256 / repo / commit / path (SOURCE.md:6-9; header :3-6) | ✓ my `shasum -a 256` of the corpus file = `9bff7695…3a2885`; snapshot dir pin `870817746fec` = first 12 hex of the commit; `units.jsonl:77` + `catalogue-map.jsonl:112` + corpus `contract_catalogue.jsonl:112` agree |
| License MIT (SOURCE.md:10; header :7) | ✓ repo `LICENSE.txt` is MIT text ("Copyright (c) 2022 Niels Mündler / Permission is hereby granted…"); snapshot `licenses/OpShin/opshin/870817746fec/LICENSE.txt` byte-identical (both hash `85ab9e9e…291f`, my run); ledger "MIT"; no GPL/AGPL (A8 clean) |
| Category/purpose "Vesting / timelock", Spending (SOURCE.md:5,18) | ✓ catalogue row CC-0112 ("Canonical use case: Vesting / timelock", "Script purpose: Spending"); vesting.py:33 asserts Spending |
| Helper span "vesting.py:11-28", message span ":36-37" (LIMITATIONS.md:9,12) | ✓ exact against the source |
| "the locked surface has no FUNCTION form (ABA-20 gap table)" (:9) | ✓ style-guide ABA-20 table row "Functions (FUNCTION … END FUNCTION) … Gap" |
| "exact for finite closed lower bounds; … open lower bound t, LD-A3 yields t+1ms — a 1 ms boundary slack" (:10) | ✓ my own 4-case interval.py derivation (§2) confirms the tightened wording precisely |
| "decoded as schema PaymentKeyHash Beneficiary … comparison semantics unchanged" (:11) | ✓ FAM-2 ("A value used as a payment key hash has static type PaymentKeyHash"); accept-set equivalence per §2 |
| "REQUIRE takes no message on the locked surface (ABA-06)" (:12) | ✓ ABA-06 "REQUIRE stays plain" |
| "Parse route not run in this lane … controller-owned verification" (:13) | ✓ VERIFICATION.md's controller-run adabasic data is byte-exact with my reproduction (§7) — not fabricated |
| ":15 F-1 history + "USES VestingDatumV1 is byte-identical to the locked fixture"" (:15) | ✓ diff proof (§3); the round-1 ruling is recorded truthfully; the round-1-flagged inaccuracy ("Names are my choice within ABA-17") is gone |
| VERIFICATION.md adabasic block (:11-14) | ✓ command, exit 1, state `parse-rejected-route-prelock`, full diagnostic — all match my run exactly; identical to the round-1-verified block (`git show be17e1b92:<VERIFICATION.md>` adabasic section — same five lines) |
| coverage.jsonl:36 | ✓ refreshed sha `1dafbe19…70320` = my hash; date 2026-09-23; exit 1; state; diagnostic verbatim; `review: "REVISE (pilot round 1) — corrections applied; round-2 re-review queued"`; `revision: "pilot-r1-revise (2026-09-23)"` |

No overstated fidelity claim, no missing limitation for any deviation I could find, no fake
verification data. → **PASS**.

## 6. Class 5 — License/provenance: PASS

Header (:1-12) carries every A1 field, each cross-verified this session: unit-id ✓ (=
`units.jsonl:77`), corpus-row CC-0112 ✓ (= ledger `contract_id`/row 112), source-repo ✓,
source-commit ✓ (= ledger + snapshot pin), source-path ✓ (= ledger + on-disk file), source-sha256 ✓
(= my hash), license MIT ✓ (double-sourced, §5), purpose spending ✓ (A9 — vesting.py:33 + catalogue),
base-commit `2c2700dcc…` ✓ (= ask + coverage `baseline_pin` + `git show -s`), date 2026-09-22 ✓
(translation date; the revise is dated separately in coverage `revision` — the revise lane was
authorized to change only lines 13/35, so an untouched header date is correct, not staleness), lane
`pilot-cc-0112-adabasic` ✓ (batch convention; carried advisory N-4), **reviewer: queued ✓ still
correct** — `review-log.jsonl:40` holds the round-1 REVISE entry only; the round-2 entry is the
controller's to write after this dossier (A11/A12). SOURCE.md header block complete; all five
language sections present. Carried advisories N-3 (header key spellings lowercase-dash vs ABA-02's
illustrative Title-Case — batch-uniform controller pin-item) and N-4 stand; neither is blocking. →
**PASS**.

## 7. Class 6 — Parse evidence: PASS; A6 determination

**My reproduction (from `/Users/angerman/Projects/zw3rk/cabol`, this session):**
`_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas`
→ **exit 1**, output (complete):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`
— **byte-identical** to VERIFICATION.md:14, to the ask's recorded first diagnostic line, and to
coverage.jsonl:36. State: `parse-rejected-route-prelock` ✓.

**Baseline corroboration (my run):** `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` — the locked fixture itself fails the same route with the same code at its own TARGET line, exactly as sections/adabasic.md:29-33 states for the base commit.

**Binary currency (no build run — ask prohibition):** exe `_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14 08:45; `git log -1 -- src/adabasic` → `a9e0cadcf` 2026-09-13 14:35 (last change before the build); `git diff --stat 2c2700dcc..HEAD -- src/adabasic src/kernel` → **empty**; `git status --porcelain src/adabasic src/kernel` → clean. The installed binary reflects base-pin sources.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§3 inventory — body is the fixture verbatim); the rejection stems **solely**
from the locked `TARGET PlutusV3` form the pre-lock route cannot accept — line 14 is unchanged by
the revise and the route halts at the first diagnostic, so the outcome is identical to round 1, as
round 1 predicted (name/comment edits cannot move a 14:1 TARGET diagnostic). Not an unsanctioned
construct; the artifact was **not** weakened toward the dotted pre-lock spelling (rubric §5 final
sentence honored). (b) The failure is reproduced (above) and logged (VERIFICATION.md + coverage row,
both matching byte-for-byte). **parse_clean_confirmed = false** (exit 1); per the ask's verdict law,
coverage is recorded **`accepted-pending-route`**, not plain `accepted`.

## 8. Findings summary

**Blocking findings: ZERO** in all six classes. Both round-1 corrections applied exactly (§1).

**Carried advisories (no verdict impact; controller integration items, unchanged from round 1):**

- **N-2** hash-only-datum witness path has no distinct locked spelling; recorded unit-wide (LIMITATIONS.md cardalog :29); route/schema backlog. §2.
- **N-3** header key spellings (lowercase-dash) vs ABA-02 illustrative Title-Case keys — batch-uniform; pin the canonical list in the style guide. §6.
- **N-4** lane-id spelling co-existence (`pilot-cc-0112-adabasic` header vs `pilot-cu-112-adabasic` coverage) — batch-uniform on both sides. §6.
- **N-5** CU-148 still `CONTRACT PlutusAppsPubKey` (re-confirmed in my naming survey) — its own review must rule ABA-17; out of this dossier's scope. §1.
- N-1 is **closed** (LIMITATIONS.md:10 wording tightened in the revise; §1/§5).

## 9. Checks run (all executed this session, in this order)

1. `shasum -a 256 <artifact>` → `1dafbe19…b70320` = ask's hash = coverage.jsonl:36 ✓; `ls` unit dir (5 artifacts + 3 companions)
2. Read round-1 dossier REVIEW.md (305 lines) + SHA256SUMS (46 lines) in full
3. `git log/diff be17e1b92..2a316f449..HEAD` on the artifact; `git show be17e1b92:<artifact> | shasum -a 256` → `c60baf18…` = round-1 pin; two-line diff = F-1+F-2 exactly; `git status --porcelain` unit dir → clean
4. Read revised artifact in full (41 lines); `wc -l` 41; `file` → ASCII text; tail bytes hexdump → single trailing newline
5. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full; companion hashes: SOURCE.md `9e8e7aac…` = round-1 pin (unchanged); `git diff be17e1b92 HEAD` on companions (audited every hunk); `git show be17e1b92:<VERIFICATION.md>` adabasic block = current block
6. Read REVIEW-RUBRIC.md in full (hash `cf881b7a…` = round-1 pin); read sections/adabasic.md in full (hash `61676010…` = round-1 pin)
7. `shasum -a 256` fixture → `964b9604…f649d9` = style-guide-stated hash = round-1 pin ✓; fixture read in full
8. Corpus: `shasum -a 256 vesting.py` → `9bff7695…3a2885` ✓; read in full (38 lines; :36-37 assert messages verbatim); interval.py:1-110 read; prelude.py:70-95 + resolve/own_spent_utxo greps; api_v3.py signatories/PubKeyHash greps
9. `diff` artifact:13-41 (comments/blanks stripped) vs fixture (same stripping) → single difference: the (now Family-prefixed) CONTRACT name line
10. **Parse reproduction:** `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `…abas:14:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to VERIFICATION.md/ask/coverage; same command on the fixture → exit 1, `…abas:2:1:` same code
11. Binary currency: `ls -la` exe/symlink; `git log -1 -- src/adabasic`; `git diff --stat 2c2700dcc..HEAD -- src/adabasic src/kernel` (empty); `git status --porcelain` (clean); `git show -s 2c2700dcc` (Sep 18 2026)
12. Hygiene: tab grep → 0; `grep -nE ' +$'` → 0; CR count → 0; indent audit → all indented lines four-space statement/comment
13. Naming survey: `grep -h "^CONTRACT"` FC0* (13/13 Family) + all sibling corpus `.abas` (9/10 Family; CU-148 outlier); `grep -rn FamilyOpshinVesting examples/ test/ src/` → artifact + LIMITATIONS.md:15 only
14. Phase 8 HTML (python3 tag-strip): LD-A3 checked-meaning table, ValidityStart normalization, purpose/DIM/IN semantics, comment rule, FAM-1, FAM-2 extracted and read verbatim; mirror `phase8-action-ledger.json:196` grepped (read-only) — identical text
15. Schema product: `grep -n VestingDatum src/kernel/sc_fixture.ml` + read :55-75 → `Constr 0 [B beneficiary; I deadline_ms]`; `src/adabasic/residual_sc_legs.ml:30-38`
16. Ledgers (read-only): coverage.jsonl:36-40 (adabasic row fully re-verified; sibling rows noted, out of scope); review-log.jsonl:40-44 (round-1 entries; no round-2 entry yet → header `reviewer: queued` correct); units.jsonl:77; catalogue-map.jsonl:112
17. License: repo + snapshot `LICENSE.txt` both hash `85ab9e9e…291f`; MIT text head read
18. Corpus catalogue (read-only): `contract_catalogue.jsonl:112` (CC-0112, Vesting / timelock, Spending) ✓
19. `date` (2026-09-23 06:44 KST); `git log -1` HEAD `1554b0791`
20. `mkdir -p` this dossier; wrote `REVIEW.md` + generated `SHA256SUMS` — my only writes

## 10. What I did NOT check

- No `dune build` / `make` (ask prohibition); the installed binary was used as-is (currency via git evidence, check 11 — not via a rebuild).
- No execution of corpus code; corpus files were read and hashed only.
- The pre-lock route halts at the first diagnostic (line 14); checker behavior on lines 15-41 is not mechanically observable at base — surface legality there was judged from the authority chain (A3 by sanction), not from any parser run.
- The other four CU-112 artifacts (cabol/cardalog/karda/pascard) and their round-2 reviews are out of scope; their LIMITATIONS sections and coverage rows were read only as context for this artifact's unit-wide claims, never credited as proof for it. The .clog/.pascard revisions visible in the unit diff belong to those artifacts' own round-2 dossiers.
- Sibling round-2 dossiers (other reviewers working concurrently in `reviews/pilot-r2/`) were not read — reviewer independence. No translator self-report was requested or reconstructed.
- I did not audit the OpShin compiler itself; interval.py/prelude.py/api_v3.py were read as the source's declared semantics at the pinned commit, not executed or type-checked.
- No UPLC-level or execution-unit measurement (no compiling route exists at base for the locked surface).
- Campaign ledger integrity beyond the cited CU-112 rows, other coverage rows' states, and STATUS.md were not audited (outside this ask; write-prohibited regardless).
- Whether `Ctx.Datum` at route level resolves hash-only datums via the witness set is unobservable at base (N-2).

## 11. Disposition

**ACCEPT** — final round; the artifact stands as-is, no further changes authorized or needed.
Controller integration: record `review-log.jsonl` round-2 ACCEPT with **a6_confirmed = true**; set
coverage.jsonl:36 to **`accepted-pending-route`** (rubric §5 — locked forms sanctioned, rejection
reproduced and logged; the route rejects, so not plain `accepted`); fill the header `reviewer:`
field per A11/A12; carry N-2…N-5 as integration items (N-5 belongs to CU-148's review; N-1 closed).
Do not weaken the artifact toward the dotted pre-lock TARGET to chase a clean parse.
