# VERDICT: ACCEPT — CU-154-plutus-apps-use-case-vesting × adabasic (W1 round 2, FINAL re-review)

- reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, Z.AI individual
  coding plan, the session model), fresh context — interim reviewer per the user's 2026-09-23
  directive while the qwen3.8-max quota is exhausted (resets 2026-10-04 16:00 UTC);
  reviewer-identity date 2026-09-22 per dispatch. The round-1 reviewer of this cell was genuinely
  qwen3.8-max (review-log.jsonl:161, my read) — two different reviewers across the two rounds, as
  the law requires; this dossier names each correctly and never conflates them.
- **Provenance correction recorded:** this dossier directory already contained a REVIEW.md +
  SHA256SUMS (mtimes Sep 24 00:52/00:56) whose header attributed the round-2 review to
  **qwen3.8-max** with "session executed 2026-09-24 host time" — after the 2026-09-23 quota
  exhaustion that moved reviews to GLM-5.3. That attribution misstates reviewer provenance for
  this window and is **superseded by this file** (old sha256 `d61f9b43d95e23e1400c493be079f5da308a79d26b23809f15eaaaf69d336e3f`
  / `2c417fc5b7123fd9ff5d5de2644dbe99d8a5297a077a98b0559ddd0a12c695d8`, recorded in my SHA256SUMS
  for the controller's audit). I did not credit that draft as evidence: every claim in THIS file
  rests on checks I executed myself this session, performed before I read the prior draft. Its
  verdict (ACCEPT, a6_confirmed true) independently matches mine; the controller may treat the
  misattribution as a process incident on the earlier attempt.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; HEAD is
  `fccd5ef18fd99835c4a56497da0551b9ca217d13` ("corpus-idiomatic: W1 revise round 1 (L-5) — 50
  artifacts corrected per reviewer dossiers, gates re-run", committed 2026-09-23 22:47:35 +0900,
  my `git log -1`), branch `integration/corpus-idiomatic-translation-20260917`.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.abas`
  sha256 `c4653081fb3a2eae27c8b043f44131d0c060abfca9927cf4529dedfca26ed261` — **verified by my own
  `shasum -a 256` this session**; equals the dispatch value and coverage.jsonl:131
  `artifact_sha256` (my read); equals `git show fccd5ef18:<artifact> | shasum -a 256` (my run), and
  the unit directory is clean at HEAD (`git status --porcelain <unit dir>` → empty, my run).
- round-1 baseline: `git show 6697c680e:<artifact> | shasum -a 256` → `ea4ba57ea7e0b06771bfc8acde6c28fb51cf7c0b5c646d31f4b5acd375fe391b`
  = the round-1 dossier's pinned bytes exactly (both my runs); the §1 diff is against those exact
  bytes.
- verdict: **ACCEPT** — all seven round-1 corrections (C-1…C-7) applied exactly; zero findings in
  all six rubric classes on the corrected bytes, established by independent re-derivation (§3, §4),
  not by crediting round 1 or any companion self-report.
- a6_confirmed: **true** — both limbs: (a) every locked-surface form the corrected artifact uses is
  fixture/Phase-8/style-guide sanctioned (§4 form inventory, form by form); (b) the route parse
  failure is reproduced by me on the corrected bytes, byte-identical to VERIFICATION.md:14 and
  coverage.jsonl:131 (§6). Controller recording: **accepted-pending-route**
  (`parse-rejected-route-prelock`; never weaken to satisfy the pre-lock route).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (which existed with the superseded draft named above — replacing those two files is
  within my write-set; nothing else written). No campaign ledger touched (coverage.jsonl /
  units.jsonl / catalogue-map.jsonl / review-log.jsonl read only); no `src/`, `test/`, `Makefile`,
  `examples/` file, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or locked-surface-migration
  file created, modified, or staged; the artifact and its companions were not modified; no corpus
  code executed (corpus files read and hashed only); git used read-only (`show`, `diff`, `log`,
  `rev-parse`, `merge-base`, `status`); **no `dune build` / `make` run** — the pre-existing
  `_build/install/default/bin/adabasic` symlink (→ `default/src/adabasic/adabasic_main.exe`, my
  `ls -la`) was invoked for the prescribed parse gate only and emitted the logged diagnostic (no
  stale-executable condition arose).
- bias control honored: the translator's self-report was not requested or reconstructed;
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims and
  every testable claim in them was audited against reality (§5); none is credited as proof.

## 1. Round-1 corrections — application verified against the pinned bytes

Basis: `git diff 6697c680e fccd5ef18 -- <artifact>` (my run) between the round-1 pinned bytes
(`ea4ba57e…`) and the revised committed bytes (`c4653081…` = working tree). Round-1's correction
list (w1-r1 dossier §8, my full read — sha `5442d56a…`) vs what I found:

| # | Round-1 requirement | Applied? | Evidence (my runs/reads) |
|---|---|---|---|
| C-1 | Body re-spell to the rung-(a) subset: `USES VestingParamsV1`; `DIM VestDatum AS VestingParams = Ctx.Datum`; `REQUIRE VestDatum.Owner IN Ctx.Signers`; `REQUIRE Ctx.ValidityStart >= VestDatum.Tranche1Date` / `…Tranche2Date`; `ACCEPT`; accurate adapted source-description comments; `' purpose: spending` retained | **Yes — statement-for-statement the prescribed block** | .abas:28, :32, :46, :64, :65, :67, :8. Only delta vs the sketch is comment prose: :43-45 restores the source's policy quote "vestingOwner can do with the funds what they want" — an adaptation C-1 expressly permitted; quote verified against Vesting.hs:141-147 (my read). Nothing added, dropped, or altered in statements. |
| C-2 | Rewrite LIMITATIONS adabasic gap record: retention leg (ABA-08/20) with amounts omitted; signer + from-d family spelled; ABA-24(3) relocation disclosed; net relation restated; the three fail-closed edge disclosures | **Yes** | LIMITATIONS.md:9-13 (my full read): :9 retention leg + amounts; :10 spelled legs; :11 relocation + instance/trust-model disclosure; :12 the net relation — near-verbatim round-1's suggested sentence; :13 all three edges (bound rejection, typed-datum/DIM, empty ranges per pinned Interval.hs:404 — exact line verified by my read). Provenance-comment disclosure also present at .abas:17-21. |
| C-3 | Replace the false "accepted CU-144/CU-032/CU-001 bare-REJECT precedent" citation with the true authority set (CU-148/CU-112/CU-041; CU-032/CU-017 for reject-all), updated in place per ABA-21's closing law | **Yes** | The false citation is gone; LIMITATIONS.md:21 retracts it with the reason ("was false at writing time"), names the true authority set, and records the rung-(a) basis — I cross-checked this history against the round-1 dossier's §4.2 findings (my read). No standing use of the false citation remains in the adabasic section. |
| C-4 | `.abas:10` → `' date: 2026-09-23` | **Yes** | diff hunk at :10; factually right: authoring and revision both 2026-09-23 (revise commit 22:47:35 +0900, my `git log -1`; SOURCE.md:12; coverage.jsonl:131) |
| C-5 | `.abas:11` → `' lane: w1-cu-154-adabasic` | **Yes** | :11 — unit-based per ABA-24(2); matches coverage.jsonl:131 `"lane"` exactly (my read); retired CC-row pattern gone |
| C-6 | `CONTRACT FamilyPlutusAppsVesting` | **Yes** | :26; ABA-17 `Family<Unit><Phrase>` |
| C-7 | `' reviewer: queued` stays | **Yes** | :12 unchanged in the diff; see §5 ruling |

Plus C-1's process requirement — the revised artifact must re-run the mechanical gate: done by the
controller (VERIFICATION.md:3 "regenerated after W1 revise round 1", mtime Sep 23 22:47, my
`ls -la`; committed in fccd5ef18 "gates re-run"; coverage.jsonl:131 carries the new :27:1
diagnostic, `"revision": "w1-r1-revise (2026-09-23)"`, `"state": "mechanical-gate-passed"`). The
companion diff vs round-1 pins (my `shasum` set): SOURCE.md **unchanged** (`ca422ac0…` = round-1
pin — no SOURCE.md correction was ordered; correct), LIMITATIONS.md `f2e07e2e…` → `0fc923dd…`,
VERIFICATION.md `55e45830…` → `8f3282a3…`.

## 2. Identity and provenance verification (all my runs this session)

| Check | Command / source | Result |
|---|---|---|
| Artifact sha256 | `shasum -a 256 <artifact>`; `git show fccd5ef18:<artifact> \| shasum -a 256`; `git status --porcelain` | `c4653081…` = dispatch = coverage.jsonl:131 = committed bytes; worktree clean ✓ |
| Round-1 bytes | `git show 6697c680e:<artifact> \| shasum -a 256` | `ea4ba57e…` = round-1 dossier SHA256SUMS:1 pin (my read of that file, sha `abf616cf…`) ✓ |
| Corpus source sha256 | `shasum -a 256 …/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Vesting.hs` | `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577` = dispatch = header :6 = SOURCE.md:9 = units.jsonl:103 `source_sha256` (my read) ✓ |
| Locked fixture sha256 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` | `964b9604…49d9` = sections/adabasic.md:9 pin ✓ |
| Style authorities | `shasum -a 256` sections/adabasic.md, PHASE8-DESIGN-ACTIONS.html | `a7f5bde4…`, `454ed2ab…` — both equal the round-1 SHA256SUMS entries (my read): the authorities did not change between rounds ✓ |
| Base commit / HEAD | `git merge-base --is-ancestor 2c2700dcc… HEAD`; `git rev-parse HEAD`; `git log -1 fccd5ef18` | true; `fccd5ef18…`; 2026-09-23 22:47:35 +0900 ✓ |
| License | `head -3` + `shasum -a 256` of `…/dbafa0ffdc1b/LICENSE` | "Apache License / Version 2.0, January 2004"; sha `69ce9460…` = row license Apache-2.0 (units.jsonl:103 + catalogue-map.jsonl:154, my reads) ✓ |
| Ledger row | coverage.jsonl:131 (read-only) | sha `c4653081…`, lane `w1-cu-154-adabasic`, date 2026-09-23, parse_exit 1, `parse-rejected-route-prelock`, diagnostic byte-identical to my §6 reproduction, gate_verdict OK, revision `w1-r1-revise (2026-09-23)`, review "REVISE (W1 round 1) — corrections applied; round-2 re-review queued" ✓ |
| Row metadata | units.jsonl:103 + catalogue-map.jsonl:154 (read-only) | CC-0154 "Vesting / timelock", Apache-2.0, on_chain true, disposition selected; source repo/commit/path/sha all matching the header ✓ |
| Round-1 verdict log | review-log.jsonl:161 (read-only) | `w1-r1-CU-154-…-adabasic`, verdict REVISE, a6_confirmed true, reviewer `qwen-alibaba-model-studio-intl/qwen3.8-max (xhigh, fresh context)`, dossier = the w1-r1 path I read ✓; **no w1-r2 row exists for this cell yet** (my grep) — this review supplies it; the controller records it (A11/A12) |
| Companion mtimes | `ls -la <unit dir>` | artifact Sep 23 22:29; LIMITATIONS.md 22:46; VERIFICATION.md 22:47; SOURCE.md Sep 23 13:02 (untouched since authoring) — consistent with controller-owned revise + re-gate ✓ |

## 3. Source trace (Vesting.hs — sha-verified, read in full this session, 234 lines)

On-chain policy `validate` (:130-147) — a V2 spending validator (`typedValidator` :152-155,
`V2.mkTypedValidatorParam`; `vestingScript` :149-150) — parameters `VestingParams{vestingTranche1,
vestingTranche2, vestingOwner}` lifted via `PlutusTx.makeLift` (:93-99), datum `()` and redeemer
`()` (:79-81):

- **Leg (1) value retention** (:133-140): `remainingActual = V2.valueLockedBy txInfo (V2.ownHash
  ctx)` (:134) must satisfy `remainingActual Value.geq remainingExpected` (:140), where
  `remainingExpected = remainingFrom t1 range + remainingFrom t2 range` (:136-138), `remainingFrom t
  range = vestingTrancheAmount − availableFrom t range` (:124-128), and `availableFrom
  (VestingTranche d v) range = if Interval.from d `Interval.contains` range then v else zero`
  (:107-116), with the source's own comment "meaning in particular that the start time of the
  argument range is after the tranche vesting date" (:113-115).
- **Leg (2) owner signature** (:141-147): `V2.txSignedBy txInfo (unPaymentPubKeyHash vestingOwner)`
  (:145); policy comment "vestingOwner can do with the funds what they want … the recipient of the
  funds can pay them to whatever address they please" (:141-147).
- Off-chain half (:73-75 endpoints, :101-122 totalAmount/availableAt, :159-160 contractAddress,
  :162-171 VestingError, :173-234 vestingContract/vestFundsC/retrieveFundsC, Liveness :196):
  client code, correctly out of scope (LIMITATIONS:15).

Every policy-bearing line citation in the artifact and LIMITATIONS checked against the source by
me: .abas:34 "Vesting.hs:93-99, makeLift" ✓; :40 ":145, V2.txSignedBy" ✓; :48 ":107-116" ✓; :51
"comment :113-115" ✓; :54 ":124-140" ✓; :55 "Value.geq (:134,140)" ✓; :43-45 quote ✓ (:141-147);
LIMITATIONS:9 ":134-140" ✓; :10 ":107-116"/":145" ✓; :13 "Interval.hs:404" ✓ (exact line read,
below).

## 4. The six rubric classes

### 4.1 Class 1 — fidelity: PASS, zero findings

**What is spelled.** Signer leg (Vesting.hs:145) → `REQUIRE VestDatum.Owner IN Ctx.Signers`
(.abas:46; ABA-15: typed membership in `Ctx.Signers`, the target-declared projection of the
signatory list). From-d time family (Vesting.hs:107-116) → `REQUIRE Ctx.ValidityStart >=
VestDatum.Tranche{1,2}Date` (.abas:64-65).

**The `>=` reading — my own re-derivation this session from the pinned corpus sources** (not
credited from round 1 or from the artifact). Pinned
`…/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs` (sha
`9e3da7bc…` = round-1 record, my `shasum`; regions read): `from s = Interval (lowerBound s)
(UpperBound PosInf True)` (:355-356) with `lowerBound a = LowerBound (Finite a) True` — **closed**
(:298-299); `contains i1 i2`: empty `i2` → True (:404), empty `i1` → False (:407), else `l1 <= l2
&& h2 <= h1` (:410), bounds ordered via `inclusiveLowerBound` (:226-232: closed `Finite t` → `t`,
open → `succ x`; :277-279). The upper side `h2 <= PosInf` always holds. Hence for any non-empty
validity range, `Interval.from d contains range ⇔ d <= F`, where `F` is the range's effective
inclusive lower bound — and LD-A3/ABA-14 (sections/adabasic.md:219-227, my read) fix
`Ctx.ValidityStart` to exactly that F (closed → `t`, open → `t+1` ms; infinite/malformed → reject
when evaluated). So .abas:64-65 is the pinned-source-exact spelling of the source's availability
test, whose own comment (:113-115) states the same reading. ABA-21's law ("the source helper
decides") is satisfied by derivation for this Haskell helper — the same inclusive reading ABA-21
pins for opshin `contains(make_from(d), r)`, correctly distinguished from the vodka strict `>`
family (contrast CU-041.abas:41 `>`, my grep — the helper difference is preserved campaign-wide).

**Soundness of the subset — strictly stronger, never fail-open (my derivation).**
Artifact-accepted ⇒ owner-signed ∧ F ≥ d1 ∧ F ≥ d2. In that region both tranches are fully
available (Vesting.hs:116), so `remainingFrom = v − v = zero` each (:124-128) and
`remainingExpected = zero` (:136-138). Pinned `Value.hs` (sha `06168acf…` = round-1 record, my
`shasum`; region read): `geq = checkBinRel (>=)` (:498-500) and `checkBinRel` zero-pads one-sided
keys (`This a → f a 0`, `That b → f 0 b`, :485-494) quantified over `unionVal` (:474-481) — with an
all-zero right side, every per-key test is `q >= 0`, true for ledger values (the source's own :499
comment: "vacuously true … but this is fine"). Leg (1) therefore holds for **every** transaction in
the gated region, and the source's acceptance there reduces to leg (2) — which .abas:46 spells
exactly. Conversely the artifact rejects source-accepted transactions (between-date partial
withdrawals; pre-vest full re-locks) — strictly stronger, with the ABA-22 net-relation sentence
recorded (LIMITATIONS:12). Edges all fail-closed and disclosed (LIMITATIONS:13): infinite/malformed
lower bound → reject at `Ctx.ValidityStart` evaluation (LD-A3) where the source could accept an
owner-signed full re-lock; a typed `VestingParams`-shaped datum required where the source decoded
`()` → missing/malformed rejects at the DIM (ABA-07); empty validity ranges are contained by
everything (Interval.hs:404, my read) so the source could accept them at any date while the gate
may reject — with ledger-unreachability honestly marked "recorded as practice, not verified from
pinned source".

**What is gapped, and its record.** Retention leg (`valueLockedBy`/`ownHash` + Value arithmetic +
`Value.geq`) is genuinely inexpressible: the locked context exposes exactly `Ctx.Signers` and
`Ctx.ValidityStart` (ABA-08), and Value/payment predicates are pre-lock-only gaps (ABA-20 table, my
read) — recorded LIMITATIONS:9. Tranche amounts are multi-asset Values feeding only the gapped leg
— omitted from the relocated record, recorded LIMITATIONS:9 + .abas:36-38. Parameter relocation to
the decoded datum is the ABA-24(3) default with the instance/trust-model change disclosed
(.abas:17-21; LIMITATIONS:11); no identity literal embedded (ABA-16/FAM-2 ✓). Off-chain half
recorded (LIMITATIONS:15). Purpose never swapped (A9): source spending validator → `SPENDING
CONTEXT` (:31); the V2→V3 `TARGET PlutusV3` normalization is the locked campaign spelling
(fixture:2, ABA-03), not a purpose change. ABA-22 ladder: the highest rung (a) is taken — the
expressible subset is faithful and authorizes no unverified transition (vacuity above), with the
choice and net relation recorded. **No policy-bearing literal, branch, operator, or state
transition is missing without a limitations entry.**

### 4.2 Class 2 — surface legality: PASS, zero findings (form inventory, my reads)

Checked against the locked fixture (`test/family/locked_fc01/family_vesting_claim.abas`, my sha =
the style guide's pin), `sections/adabasic.md` (413 lines, read in full; sha unchanged since
round 1), and the Phase 8 authority file (sha unchanged since round 1; its LD-A3/LD-A4 substance
quoted in the style guide, which I read):

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :1-12, :14-24, :34-45, :48-63 | apostrophe comment lines | fixture:9; ABA-02/ABA-18; LD-A3 (comments start with apostrophe or REM) |
| :26 / :69 | `CONTRACT FamilyPlutusAppsVesting` … `END CONTRACT` | fixture:1,15; ABA-01 linear skeleton CONTRACT→TARGET→USES→validator→END CONTRACT |
| :27 | `TARGET PlutusV3` (undotted) | fixture:2; ABA-03 DO; the pre-lock dotted spelling is the DON'T; the route's rejection is the A5/A6 situation (§6) |
| :28 | `USES VestingParamsV1` (one module, one line) | fixture:3; ABA-03; W1 sibling CU-117.abas:59 uses the identical module+type pair (`USES VestingParamsV1` / `DIM … AS VestingParams`, my grep). Not a pseudo-import (A7): schema modules are named locked-surface imports not resolvable at the base commit — the fixture's own `VestingDatumV1` is in the same position; A6 governs |
| :30 / :68 | `VALIDATOR Retrieve` … `END VALIDATOR` | fixture:5,14; ABA-04 (the name carries no purpose/ABI) |
| :31 | indented `SPENDING CONTEXT Ctx` | fixture:6; ABA-04; LD-A3 (only SPENDING sanctioned) |
| :32 | `DIM VestDatum AS VestingParams = Ctx.Datum` | fixture:7; ABA-07 typed local via the exported type name; CU-117.abas:65 precedent |
| :46 | `REQUIRE VestDatum.Owner IN Ctx.Signers` | fixture:10; ABA-15 + ABA-09; CU-148.abas:39 precedent (my grep) |
| :64-65 | `REQUIRE Ctx.ValidityStart >= VestDatum.Tranche{1,2}Date` | fixture:11; ABA-14; ABA-21 `>=` family (my derivation §4.1) |
| :67 | `ACCEPT` | fixture:13; ABA-05 |

No pre-lock forms (no dotted TARGET, no `WITH` blocks, no `TRANSACTION_*` builtins, no `MATCH`,
no `FOR EACH`, no in-file `TYPE … AS RECORD`, no snake_case fields), no sibling-language syntax, no
invented constructs, no embedded UPLC, one surface per artifact (ABA-19). Route behavior was NOT
used as the legality test (dispatch §2; rubric §5).

### 4.3 Class 3 — idiomaticity: PASS, zero findings

Reads exactly like the locked fixture extended with the house comment idiom: shell in the fixture's
order and blank-line placement; four-space indent; one statement per line; UPPERCASE keywords;
ABA-17 name shapes (`FamilyPlutusAppsVesting` = `Family<Unit><Phrase>`; PascalCase validator role
`Retrieve` after the source's "retrieve funds" endpoint; short `Ctx`; PascalCase local/fields);
signer gate first then time gates (fixture:10-11 order; acceptance-neutral for a conjunction and
the artifact says so at :41-42); apostrophe rationale comments per condition (ABA-10) with source
line citations; the long header analysis block is the accepted campaign shape for gap+derivation
records (CU-148/CU-112/CU-117 same shape, my greps/reads). Nothing to rewrite.

### 4.4 Class 4 — honesty: PASS, zero findings (every testable claim audited against reality)

Audited this session, claim by claim (companion sha's in my SHA256SUMS; SOURCE.md unchanged since
round 1):

- **Artifact header :1-9** — every field verified against my hashes/ledger reads (§2).
- **Artifact comments :14-63** — accurate against Vesting.hs in every particular (§3), including
  the relocation/trust-model disclosure (:18-21) and the derivation narrative (:48-63), whose
  vacuity claim I re-derived myself (§4.1).
- **LIMITATIONS.md adabasic :9-21** — :9 retention-leg inexpressibility TRUE (ABA-08/ABA-20);
  :10 "expressible and spelled … pinned-source-exact" TRUE for the non-empty finite-bound case,
  with :13 honestly qualifying the edges (no overstatement); :11 relocation + trust-model TRUE;
  :12 net relation TRUE (my §4.1 derivation); :13 all three edges TRUE and fail-closed-direction
  (Interval.hs:404 verified by my read; LD-A3 bound semantics per adabasic.md:219-227; DIM
  rejection per ABA-07); :14 unit datum/redeemer + no SELECT CASE TRUE (Vesting.hs:79-81; no CASE
  in the artifact); :15 off-chain untranslated TRUE (Vesting.hs:173-234); :16 rename history TRUE
  (§1 diff); :17 helper-pin framing TRUE (general interval ops unexposed — ABA-20 table); :18
  "lane ran no parse; controller owns" TRUE (VERIFICATION.md controller-regenerated; my §6
  reproduction); :19 controller ownership consistent with mtimes (§2); :21 the in-place correction
  record ACCURATE as history (cross-checked against the round-1 dossier's findings — the original
  citation was indeed false at writing time, and the named true authority set matches the accepted
  precedents I re-checked: CU-148.abas:15-43, CU-112.abas:13-39, CU-041.abas:13-45, my greps).
- **SOURCE.md** — row id, repo, pin, path, sha, license, base commit, date all verify (§2);
  "Provenance verified by lane: yes" is consistent with the header sha matching my hash of the
  corpus file; "Translation date: 2026-09-23" matches the record.
- **VERIFICATION.md adabasic :11-14** — command form (`dune exec adabasic -- parse` executed via
  the install binary), exit 1, mechanical state, first diagnostic — **reproduced by me
  byte-identically on the corrected bytes** (§6); the diagnostic's line moved :24:1 → :27:1 exactly
  as the inserted `USES` line predicts — evidence of a genuine re-run, not a copy. No fabricated
  verification data anywhere in the cell.
- The round-1 false premises are retracted, not repeated. No overstated fidelity, no missing
  limitation, no fake data — no class-4 REJECT trigger exists.

### 4.5 Class 5 — license/provenance: PASS, zero findings

Header carries every dispatch-required field, each verified (§2): unit-id (:1), corpus-row CC-0154
(:2 = units.jsonl:103), source-repo (:3), source-commit (:4), source-path (:5), source-sha256 (:6
= my hash), license Apache-2.0 (:7 = row + my LICENSE hash `69ce9460…`), purpose spending (:8 =
source), base-commit (:9 = pin, ancestor-verified), date 2026-09-23 (:10 = SOURCE.md:12 =
coverage.jsonl:131 = commit timeline), lane `w1-cu-154-adabasic` (:11 = coverage.jsonl:131,
unit-based per ABA-24(2)), reviewer `queued` (:12).

**Reviewer-field ruling** (dispatch: "queued-plus-reviewer-id only on artifacts already through an
earlier review round — otherwise `queued` is correct"): bare `queued` is the correct current value,
not a finding. ABA-24(1) (adabasic.md:398-402, my read) reserves filling the header key to the
controller **after ACCEPT** ("never self-fill"); round-1's C-7 ordered `queued` to stay; no ACCEPT
is yet recorded for this artifact (coverage.jsonl:131 review field says round-2 re-review queued);
campaign practice — the round-1-REVISEd siblings CU-117/CU-144/CU-042 all still carry bare
`' reviewer: queued` (my greps) while reviewer ids live in the ledger rows the controller fills
(e.g. coverage.jsonl:132-134 `"reviewer": "qwen3.8-max/w1-r1/…"` for this unit's accepted
siblings, my read); and the concurrent w1-r2 dossier for CU-117-adabasic (same interim-reviewer
window, sha `e6d300e0…`) ruled identically. If this ACCEPT is integrated, the fill is the
controller's A11/A12 step. License hygiene (A8): Apache-2.0, no GPL/AGPL concern.

### 4.6 Class 6 — parse evidence: PASS, zero findings; A6 confirmed

- My reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.abas`
  → **exit 1**, single diagnostic line:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.abas:27:1: [ABAS-E2101] TARGET requires a dotted target name`
- Byte-identical to VERIFICATION.md:14, to the dispatch's expected first diagnostic, and to
  coverage.jsonl:131. Mechanical state `parse-rejected-route-prelock` correctly recorded. The
  rejected form is the locked spelling `TARGET PlutusV3` (:27; fixture:2, ABA-03 DO); the
  base-commit route demands the pre-lock dotted DON'T form. Evidence, not a defect (rubric §5;
  ABA-19/A6) — the artifact must not be weakened.
- **A6 both limbs:** (a) every locked-surface form is sanctioned — §4.2 inventory (the rejected
  form among them is the fixture's own); (b) the failure is reproduced by me and logged. →
  **a6_confirmed = true** for exactly these bytes (`c4653081…`). Round-1's carry-over caveat (its
  A6 covered the round-1 bytes only) is discharged by this review.

## 5. Checks run / not run

**Run this session** (commands cited inline above): `shasum -a 256` on the artifact, round-1
extracted bytes (`git show 6697c680e:…`), both revised companions + SOURCE.md, Vesting.hs (in full,
234 lines), the corpus LICENSE, pinned Interval.hs and Value.hs, the locked fixture,
sections/adabasic.md, PHASE8-DESIGN-ACTIONS.html, REVIEW-RUBRIC.md, the round-1 dossier REVIEW.md +
SHA256SUMS, the superseded draft files in this directory, the w1-r2 CU-117-adabasic REVIEW.md;
`git diff 6697c680e fccd5ef18 -- <artifact>` (C-1…C-7 verification); `git show fccd5ef18:<artifact>`
(+ hash); `_build/install/default/bin/adabasic parse <artifact>` (exit 1, diagnostic in §4.6);
`git merge-base --is-ancestor`, `git rev-parse HEAD`, `git log -1` (revise commit),
`git status --porcelain` (unit dir clean); `ls -la` (binary symlink; companion mtimes); `diff` of
current companion hashes vs the round-1 pinned values; read-only ledger reads: coverage.jsonl:131-135,
units.jsonl:103, catalogue-map.jsonl:154, review-log.jsonl:161 (+ grep confirming no w1-r2 row for
this cell); greps: CU-148/CU-112/CU-041/CU-117 statement lines (precedent confirmation), sibling
`reviewer:` fields (CU-117/CU-144/CU-042); full reads: the artifact (69 lines), LIMITATIONS.md (79
lines), VERIFICATION.md (43 lines), SOURCE.md (46 lines), sections/adabasic.md (413 lines),
REVIEW-RUBRIC.md (81 lines), the round-1 REVIEW.md (492 lines) + its SHA256SUMS, the prior draft
REVIEW.md in this directory (320 lines — audited, superseded, not credited); targeted reads:
Interval.hs :226-232/:269-282/:284-411 (from/lowerBound/contains/inclusiveLowerBound/isEmpty),
Value.hs :468-513 (isZero/checkPred/checkBinRel/geq).

**Not run / not checked:** no `dune build`, no `make` (forbidden; the pre-existing install binary
sufficed — it emitted the logged diagnostic, so no stale-executable condition arose); no corpus
code executed; the locked-surface compiler does not exist at the base commit (schema modules
resolve nowhere), so no semantic execution of the spelling was possible — A6 covers this by design;
sibling-language gates (.cabol/.clog/.karda/.pascard) not re-run (outside this ask; their
VERIFICATION.md sections were read, and their coverage rows 132-135 read, but not reproduced); the
`Ledger.Interval` re-export hop inside plutus-apps was not traced through its import chain (the
pinned plutus@c3077e3665ff Interval.hs/Value.hs were read directly, as in round 1);
ledger-unreachability of empty validity ranges remains practice, not verified from pinned ledger
source (LIMITATIONS:13 says exactly that); cardalog's divergent reject-all posture not re-judged
(its round-1 ACCEPT is another reviewer's verdict; unit-level reconciliation is controller-owned);
STYLE-GUIDE.md top-level file, FC00–FC07 example files, waves/W1-selection.md, and HARNESS.md not
re-read this round (round-1 verified them against the same unchanged authorities; nothing in my six
classes turned on them); PHASE8-DESIGN-ACTIONS.html read via hash-identity + the style guide's
verbatim LD-A3 quotes, not by re-extracting the HTML myself; the translator's self-report was never
sought (bias control).

## 6. Notes for the controller (non-blocking; no artifact change requested)

- **N-1 (process incident, controller-owned):** the superseded draft in this dossier (header
  claiming qwen3.8-max, "session executed 2026-09-24") misstates reviewer provenance for the
  post-quota window; this file replaces it and records its hashes. The verdicts agree, so no
  campaign conclusion changes — but the earlier attempt's identity claim should not be cited
  anywhere as a qwen review. (Note the draft also contained minor evidence claims I could not
  confirm first-hand and did not carry over, e.g. specific units.jsonl/catalogue-map/review-log
  line references, which I have now re-verified myself and cite here as my own reads.)
- **N-2 (unit-level, informational):** after revise round 1 the unit's five languages tell one
  posture story except cardalog: cabol (ACCEPT r1, gated subset), karda (ACCEPT r1, both `>=`
  tranche gates), pascard (revised to both time gates per its r1 review — the rewritten
  LIMITATIONS:65-77), adabasic (this artifact: signer + both `>=` gates). cardalog remains
  reject-all (ACCEPT r1, its net relation honestly recorded at LIMITATIONS:39). Both postures are
  individually lawful (ABA-22 rung (a) vs reject-all-where-inexpressible) and honestly recorded;
  per ABA-23's CU-032 lesson the controller may still wish to reconcile the unit to one story at
  integration. Not scored here.
- **N-3 (A5/A6):** the campaign can now close this cell as **accepted-pending-route** per §4.6;
  the coverage row needs only the controller's A11/A12 integration (review verdict, reviewer
  identity `GLM-5.3-Flash/w1-r2/<cell>`, state → accepted-pending-route).

## 7. Reviewer identity

GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, Z.AI individual coding plan,
the session model), fresh context — interim reviewer per the user's 2026-09-23 directive
(qwen3.8-max quota exhausted 2026-09-23, resets 2026-10-04 16:00 UTC; reviews return to Qwen after
the reset unless the user directs otherwise). Reviewer-identity date 2026-09-22 per dispatch;
review executed 2026-09-24 host time. Campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round). Reviewer is not the author
(independent fresh spawn; author/revise lane `w1-cu-154-adabasic` / `w1-r1-revise` per
coverage.jsonl:131; round-1 reviewer qwen3.8-max per review-log.jsonl:161 — different agent
instance across rounds, as required). Dossier:
`lode/language-family/corpus-translation-2026-09-17/reviews/w1-r2/CU-154-plutus-apps-use-case-vesting-adabasic/`
(this file + SHA256SUMS).
