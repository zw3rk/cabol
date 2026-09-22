# REVIEW (round 2, final) — CU-029-cardano-foundation-template-simple-trans x adabasic

**Verdict: ACCEPT** — coverage `accepted-pending-route` (a6_confirmed: **true**;
parse_clean_confirmed: **false**, route exit 1 on the locked `TARGET PlutusV3`
form, reproduced and logged). Both round-1 corrections (F-1 artifact body,
F-2 LIMITATIONS adabasic section) are applied exactly as prescribed; all six
rubric classes pass with **zero blocking findings**. This is the final round
for this artifact (plan L-5); no third round is needed.

- Campaign: corpus-idiomatic translation (`lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`), pilot RE-REVIEW round 2 (L-5 revise round 1 of ≤2 completed at commit `2a316f449`).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (sha256 `cf881b7a…` = r1 pin, my `shasum -a 256`).
- Round-1 dossier (predecessor's REVISE, F-1/F-2): `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-029-cardano-foundation-template-simple-trans-adabasic/REVIEW.md` — read in full this session; its SHA256SUMS pin the as-then-reviewed artifact bytes `bcda87f6…`.
- Revised artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.abas` — 33 lines (`wc -l`), sha256 `f980839c1312dab637afd0464cffab68372afc8c9099a8a7a65facec52a5c62a` (my `shasum -a 256` = the hash the mandate records).
- Corpus source of record (read in full, 14 lines): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/onchain/aiken/validators/simple-transfer.ak` — sha256 `63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045` (my run) = artifact header :6 = SOURCE.md = r1 pin.
- Companions audited as claims, credited as no proof: `SOURCE.md` (unchanged: sha256 `6b32f853…` = r1 pin), `LIMITATIONS.md` (adabasic section rewritten by the revise; read in full), `VERIFICATION.md` (regenerated 2026-09-23; adabasic section reproduced by me).
- Working tree state: `git status --porcelain examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/` → empty; the reviewed bytes are the committed bytes (revise commit `2a316f449`, authoring commit `be17e1b92`; `git log --oneline --all -- <artifact>` shows exactly these two touches).

## Reviewer identity

Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context,
reasoning **xhigh**; independent senior-reviewer spawn, never the author lane
(plan I-6, L-5). Mandate identity date **2026-09-23**; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified:
`git merge-base --is-ancestor 2c2700dcc HEAD` → true; HEAD `1554b0791`).
Pilot RE-REVIEW round 2 — final round for this artifact. The translator's
self-report was not available and was not requested (bias control);
SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as claims against
reality and credited as nothing.

## Round-1 correction verification

### F-1 (artifact body) — APPLIED EXACTLY

`git diff 50f071f9d 2a316f449 -- <artifact>` (my run) shows the revise touched
only lines 14–33: header :1–12 and blank :13 unchanged (as prescribed —
"Keep header lines 1–12 unchanged"); `USES SimpleTransferDatumV1` added after
`TARGET PlutusV3`; `DIM TransferDatum AS SimpleTransferDatum = Ctx.Datum`
added after `SPENDING CONTEXT Ctx`; the fail-closed comment block and
`REJECT "receiver-parameter signature gate not expressible on locked surface"`
removed; replaced by the seven-line rationale comment,
`REQUIRE TransferDatum.Receiver IN Ctx.Signers`, blank line, `ACCEPT`.
Line-for-line, the revised body is **byte-identical to the r1 REVIEW.md F-1
prescribed block** (compared side by side; the only latitude r1 granted —
keeping `VALIDATOR SimpleTransfer`, varying the local name/module phrase — was
not even used: the lane wrote the prescribed names verbatim). The dropped
claims r1 forbade ("cannot name its identity here", "fails closed rather than
accept…") are gone from the file (grep over the artifact: no such text; the
comment now states the relocation and the fail-closed datum tightening only).

Sanction chain for every added form, re-verified independently this session:

| Artifact form (line) | Sanction (read this session) |
|---|---|
| `USES SimpleTransferDatumV1` (16) | fixture `family_vesting_claim.abas:3`; ABA-03 (one module per line); LD-A3 prose: "USES VestingDatumV1 resolves that module and makes its exported names available; a missing or ambiguous VestingDatum is a located error" |
| `DIM TransferDatum AS SimpleTransferDatum = Ctx.Datum` (20) | fixture :7 verbatim shape; ABA-07; LD-A3 prose: "ordinary typed local initialization… requires its presence, checks it as VestingDatum, and rejects Nothing or malformed data at that statement before policy execution"; exported type = module name minus `V1` (CU-017 F-1 rule, cited by r1) |
| `REQUIRE TransferDatum.Receiver IN Ctx.Signers` (29) | fixture :10 verbatim shape; ABA-15; LD-A3 prose: "Signers is TxInfo field 8 as a checked list of PaymentKeyHash; all elements are validated and IN is ordinary typed membership with no hidden maximum"; ABA-16/FAM-2 datum-read identity ("FC01 reads its beneficiary from the decoded datum and embeds no identity literal" — extracted from the Phase 8 HTML this session) |
| `ACCEPT` (31) | fixture :13; ABA-05 explicit termination |
| apostrophe rationale comment (22–28) | fixture :9; ABA-02/ABA-10/ABA-18; LD-A3 (comments start with apostrophe or REM) |
| `VALIDATOR SimpleTransfer` kept (18) | r1 F-1 expressly permitted ("name has no ABI effect, LD-A3"); LD-A3 prose: "Its type and purpose come from the stated declaration, never from the spelling" |

Accepted-precedent and twin re-checks (my `sed` reads): CU-005 `.abas:50-51`
`REQUIRE AuctionState.Seller IN Ctx.Signers` + `ACCEPT` (round-1 ACCEPT);
CU-148 `.abas:15,19,39,41` `USES PubKeyDatumV1` / `DIM SpendDatum AS
PubKeyDatum = Ctx.Datum` / `REQUIRE SpendDatum.Owner IN Ctx.Signers` /
`ACCEPT` — shape-identical twin (W0-selection row 4). No locked-surface form
was weakened to satisfy the pre-lock route (rubric §5): the TARGET line stays
`TARGET PlutusV3` at :15.

### F-2 (LIMITATIONS.md adabasic section) — APPLIED EXACTLY

`git diff be17e1b92 2a316f449 -- LIMITATIONS.md` (my run) shows the adabasic
section rewritten bullet-by-bullet per r1:

- old bullets 1–2 ("the receiver identity cannot be declared" / "the source's
  accept path … is untranslatable … fails closed with REJECT") → replaced:
  new bullet 1 records the ABA-20 parameter gap and the relocation of the
  receiver to required datum field `Receiver` of `SimpleTransferDatumV1` per
  ABA-16/FAM-2 (FC01 pattern; CU-148 twin; "no key-hash value was invented");
  new bullet 2 records the gate as preserved executable code
  (`REQUIRE … IN Ctx.Signers` + `ACCEPT`, fixture :10/:13 shape, CU-005
  precedent, "not dropped and not comment-only"). ✓ as prescribed.
- old bullet 4 (the factually wrong "policy inversion / spender chooses the
  required signer" rationale) → **deleted**; replaced by the real deviations:
  new bullet 4 (required well-formed datum = fail-closed tightening vs the
  source's ignored `_datum_opt`; datum-less locked outputs unspendable; karda
  bullet-2 precedent), new bullet 5 (per-receiver distinct-address property
  does not survive; selection moves from script-hash creation to output
  creation; karda/pascard precedent), new bullet 6 (`USES
  SimpleTransferDatumV1` schema provisioning controller-owned; CU-017 C-1/C-3
  convention; no in-repo registry). ✓ all three prescribed items present.
- old bullet 5 ("policy preserved textually only … no executable statement") →
  removed; false after F-1, as r1 required. ✓
- old bullet 3 (no literal spelling; FAM-2 open decision; ABA-16) → retained
  and now explains *why* the datum route rather than a baked-in literal. ✓
- old bullet 6 (helper membership-only) → retained as bullet 7, wording
  untouched by the revise (see O-2). ✓
- Lane-uncertainties paragraph → honestly records that round-1 review reversed
  the lane's original choice, that the diagnostic location stays 15:1, and
  that the controller gate must re-run/re-log the parse evidence — which the
  controller did (VERIFICATION.md regenerated 2026-09-23, matching my
  reproduction byte-for-byte).

Fidelity of the record to reality: every claim in the rewritten section checks
out against the source file, the fixture, the authority text, and my greps
(schema nonexistence: `grep -rn SimpleTransferDatumV1 --include='*.abas'
examples/` → only artifact :16; `grep -rln VestingDatumV1 src/ test/` → only
the locked fixture files; helper not vendored: `find` over the pinned checkout
for `*vodka*`/`*cocktail*` → empty).

## A6 determination — a6_confirmed: true; parse_clean_confirmed: false

(a) **Every locked-surface form is authority-sanctioned.** Full inventory is
the table above plus the unchanged r1-clearance forms: twelve-key provenance
header (:1–12, WORK-ORDER-TEMPLATE §7 exact keys/order — template block read
this session at its lines 100–113; `purpose: spending` lowercase per the
template's example values, CU-017 O-5 adjudication stands), `CONTRACT
FamilySimpleTransfer`/`END CONTRACT` (fixture :1,:15; ABA-01; PascalCase
`Family<Unit><Phrase>` ABA-17), `TARGET PlutusV3` (fixture :2; LD-A3; ABA-03),
`VALIDATOR`/`END VALIDATOR` (fixture :5,:14; ABA-04), `SPENDING CONTEXT Ctx`
(fixture :6; LD-A3 row). Hygiene (my runs): tabs 0, trailing whitespace 0,
non-comment-line indents all multiples of 4 (awk, no violations), `file` →
ASCII text, final byte `0a`, 33 lines. Pre-lock/foreign-form grep
(`TARGET Cardano\.|WITH |MATCH |WHEN |TRANSACTION_|CONST |FOR EACH|UP TO|NEXT|IMPORT |\*>|REQUIRE.*ELSE|REM |SELECT CASE|FUNCTION|PARAMETER|LET |TYPE `)
→ **no match** (exit 1). One surface throughout (ABA-19); no pseudo-import
question beyond the recorded controller-owned `<X>DatumV1` convention (CU-017
C-1; the fixture's own `VestingDatumV1` is equally unprovisioned in-repo); no
embedded UPLC, no host-language code (A7).

(b) **The parse failure is reproduced and logged.** My run this session, the
mandate's exact command, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the regenerated VERIFICATION.md adabasic entry (exit 1,
mechanical state `parse-rejected-route-prelock`, same full diagnostic — no
truncation this round) and to the mandate's recorded first diagnostic line.
The rejected form is the fixture's own locked spelling `TARGET PlutusV3`;
HARNESS.md "Baseline route evidence" (read this session, :64-74) records the
identical `[ABAS-E2101]` rejection of the locked fixture itself at `2:1` —
this is the A6 scenario: sanctioned form, pre-lock route rejection, evidence
not defect. A3 judged by sanction, not route behavior (mandate; rubric §5).
Route-binary freshness: `git log --oneline 2c2700dcc..HEAD -- src/adabasic
src/kernel src/common src/backend src/cps` → **empty** (my run; HEAD
`1554b0791`); `_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14
08:45 — no commit since the base pin touched the route's dependency closure;
no build run (mandate prohibition). Drift gate corroboration:
`python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01
sources match the Phase 8 authority", exit 0 (my run).

## Class-by-class re-scoring (all six on the revised artifact)

1. **Fidelity (blocking) — PASS, zero findings.** Policy inventory against the
   14-line source: sole gate `key_signed(self.extra_signatories, receiver)`
   (:11) → executable `REQUIRE TransferDatum.Receiver IN Ctx.Signers` +
   `ACCEPT` (fixture shape; LD-A3 Signers = TxInfo field 8; r1 O-3 wire nuance
   is schema-contract territory, unchanged). Parameter `receiver:
   VerificationKeyHash` (:8) → required datum field, no literal invented,
   relocation + its two real deviations recorded (LIMITATIONS bullets 1/4/5).
   Ignored `_datum_opt`/`_redeemer`/`_utxo` (:10) → locked surface binds one
   raw ScriptContext argument; the required-datum fail-closed tightening is
   exactly LD-A3's DIM semantics and is recorded. Purpose spending preserved
   (header :8, `SPENDING CONTEXT` :19; A9). Helper import (:3) → membership
   semantics only, module not translated, accurately recorded (helper not
   vendored — my `find`). Nothing dropped, altered, or inverted without a
   limitations entry; r1 F-1/F-2 both landed exactly.
2. **Surface legality (blocking) — PASS, zero findings.** Full sanction table
   above; every form is fixture/LD-A3/ABA-sanctioned; pre-lock grep clean;
   one surface; no invented syntax (the added forms are fixture lines :3,:7,
   :10,:13 shapes verbatim); plan §3 re-read at plan lines 127–130
   ("never invent syntax or silently drop policy") — both halves now honored.
3. **Idiomaticity (quality) — PASS.** The artifact now *is* the canonical
   FC01/CU-148 shape: contract/validator naming, short `Ctx`, typed DIM local,
   rationale comment before the REQUIRE, one policy condition per line, blank-
   line layout mirroring the fixture, 4-space indent, uppercase keywords,
   explicit `ACCEPT` (ABA-05/10/17/18). r1's class-3 substance ("the
   idiomatic rendering … is the FC01/CU-148 shape, which is exactly what F-1
   prescribes") is satisfied.
4. **Honesty (blocking) — PASS; no REJECT trigger.** LIMITATIONS now states
   the real deviations and no longer contains the false capability/inversion
   claims; the lane-uncertainties paragraph candidly records the round-1
   reversal rather than hiding it; VERIFICATION.md is true (reproduced
   byte-identically); SOURCE.md unchanged and accurate (row CC-0029, pin,
   path, hash, MIT — all match my independent runs); the artifact claims only
   what it enforces. No overstated fidelity, no missing limitation, no fake
   verification data (rubric §2 REJECT triggers — none present).
5. **License/provenance (blocking) — PASS, zero findings.** Twelve header keys
   exact/consecutive/file-start per template §7; `license: MIT` verified at
   the repo-root LICENSE (head "MIT License / Copyright (c) 2025 Cardano
   Foundation"; sha256 `8e789817…` = r1 pin); project-level `aiken.toml`
   `license = "Apache-2.0"` (my grep, line 5) honestly noted in the karda
   section; no GPL/AGPL (A8); `base-commit` = campaign pin; `date: 2026-09-22`
   (authoring date; r1 F-1 prescribed header immutability, so unchanged is
   correct); `reviewer: queued` — controller-owned update at acceptance
   (template key rule), correct for me to leave.
6. **Parse evidence (blocking) — PASS, zero findings.** VERIFICATION.md
   (regenerated 2026-09-23 after the revise, as the r1 lane note required)
   records command, exit 1, mechanical state `parse-rejected-route-prelock`,
   located full diagnostic (15:1, `[ABAS-E2101]`), and the surface-baseline
   pin; I reproduced exit and diagnostic byte-identically with the mandate's
   command; binary freshness verified via the dependency-closure git check;
   the failure is logged, not hidden. (Other-language sections of
   VERIFICATION.md not scored — outside this artifact's review.)

## Non-blocking observations (no correction required)

- **O-1** (r1 carryover) `VALIDATOR SimpleTransfer` repeats the contract-name
  phrase rather than a role/action name (fixture: `Claim`; twin: `Spend`).
  r1 expressly permitted keeping it; LD-A3: the name has no purpose/ABI
  effect; PascalCase satisfies ABA-17. Cosmetic.
- **O-2** (advisory, pre-existing wording, untouched by the revise)
  LIMITATIONS adabasic bullet 7 says "The **vendored** helper import
  `cocktail/vodka_extra_signatories.key_signed`…" while the helper is *not*
  vendored in the pinned checkout (my `find` → empty; the karda/cardalog/
  pascard sections of the same file all say "not vendored in the pinned
  tree"). Read charitably ("the helper import in the vendored source"), the
  bullet's substance — membership semantics only, module not translated — is
  accurate, r1 scored the same bullet accurate, and the revise did not change
  it. Controller may reword at a future edit; not a verdict factor.
- **O-3** (r1 carryover) `extra_signatories` → `Ctx.Signers` mapping: LD-A3
  defines Signers as TxInfo field 8 (checked `LIST OF PaymentKeyHash`); any
  residual wire nuance belongs to the schema/target-interface contract,
  outside the artifact.
- **O-4** (controller advisory) `SimpleTransferDatumV1` has no in-repo
  provisioning (my greps: referenced only at artifact :16; no registry in
  `src/`; the fixture's `VestingDatumV1` is in the same state) — exactly as
  LIMITATIONS bullet 6 records; provisioning is controller-owned (CU-017
  C-3). The r1 O-4 cross-citation advice for the CU-148 dossier stands.

## Checks run (this session; commands as executed from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` revised artifact → `f980839c1312dab637afd0464cffab68372afc8c9099a8a7a65facec52a5c62a` = mandate-recorded hash. **Match.** `wc -l` → 33.
2. `shasum -a 256` corpus `simple-transfer.ak` → `63a45637…` = header :6 = SOURCE.md = r1 pin. **Match.** File read in full (14 lines).
3. `shasum -a 256` fixture `test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = style-guide tier-1 hash = r1 pin. **Match.** Read in full.
4. `shasum -a 256` SOURCE.md → `6b32f853…` = r1 pin (**unchanged**); rubric `cf881b7a…`, sections/adabasic.md `61676010…`, HARNESS.md `2bed4901…`, WORK-ORDER-TEMPLATE.md `eb51c94d…`, PHASE8-DESIGN-ACTIONS.html `454ed2ab…` — all = r1 pins.
5. Parse gate (mandate's exact command): `_build/install/default/bin/adabasic parse examples/…/CU-029-….abas` → **exit 1**, `.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to the regenerated VERIFICATION.md entry and the mandate's recorded diagnostic. **Reproduced.**
6. F-1 verification: `git diff 50f071f9d 2a316f449 -- <artifact>` → only lines 14–33 changed, body byte-identical to the r1 F-1 prescribed block; header :1–13 untouched. `git log --oneline --all -- <artifact>` → `be17e1b92`, `2a316f449` only.
7. F-2 verification: `git diff be17e1b92 2a316f449 -- LIMITATIONS.md` → adabasic section rewritten exactly per the r1 bullet-by-bullet instructions (details in §F-2 above).
8. Route-binary freshness: `git merge-base --is-ancestor 2c2700dcc HEAD` → true (HEAD `1554b0791`); `git log --oneline 2c2700dcc..HEAD -- src/adabasic src/kernel src/common src/backend src/cps` → **empty**; `ls -la _build/default/src/adabasic/adabasic_main.exe` → mtime Sep 14 08:45. **Not stale for this route.**
9. Drift gate: `python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01 sources match the Phase 8 authority", exit 0.
10. Phase 8 authority: LD-A3 summary + FAM-1 + FAM-2 + LD-A3 AdaBasic detail prose (boundary table, DIM-rejects-before-policy, Signers/IN semantics, USES resolution, name-has-no-ABI-effect) extracted from the HTML and read this session.
11. Template header conformance: WORK-ORDER-TEMPLATE §7 key block (template lines 100–121) read; artifact :1–12 = twelve exact keys, order, consecutiveness, file start; `reviewer: queued` per template.
12. HARNESS.md baseline evidence rows (:64-74) read — adabasic route rejects the locked fixture itself at `2:1 [ABAS-E2101]`.
13. Hygiene: tabs 0 (`grep -c "$(printf '\t')"`), trailing whitespace 0, indent-multiple awk check → 0 violations, `file` → ASCII text, `tail -c1 | xxd -p` → `0a`.
14. Surface inventory: pre-lock/foreign-form grep over the artifact → no match (exit 1).
15. Precedents: CU-005 `.abas:48-52` and CU-148 `.abas:14-20,38-42` read — gate shape confirmed.
16. Schema nonexistence: `grep -rn SimpleTransferDatumV1 --include='*.abas' examples/` → only artifact :16; `grep -rln VestingDatumV1 src/ test/` → only locked fixture files; `grep -rln SimpleTransferDatumV1 src/ test/ examples/family/` → none.
17. License/provenance: repo-root LICENSE head → "MIT License / Copyright (c) 2025 Cardano Foundation" (sha256 `8e789817…` = r1 pin); `aiken.toml` → `license = "Apache-2.0"` (sha256 `68bb64a5…` = r1 pin); `find` over the pinned checkout for vodka/cocktail → **empty** (helper not vendored).
18. Plan §3 expressible-subset law re-read at plan lines 125–131.
19. Worktree cleanliness: `git status --porcelain <unit dir>` → empty.

## Not checked / out of scope

- Route diagnostics beyond the first error: the pre-lock route fails fast at
  15:1 (`TARGET`), so later lines were never exercised through it; A3 judged
  by sanction (mandate; rubric §5). A parse-clean run is impossible at base
  for any locked-surface artifact (HARNESS baseline).
- No build, no compile-to-UPLC, no semantic/execution testing (mandate
  prohibition). Whether `SimpleTransferDatumV1` compiles once provisioned is
  controller-owned (CU-017 C-3).
- Sibling-language artifacts (`.cabol`, `.clog`, `.karda`, `.pascard`) and
  their VERIFICATION/LIMITATIONS sections — not scored; read only as
  cross-context. The `.pascard` sibling was also revised in `2a316f449`
  (its own round-2 review is a separate dossier).
- The `key_signed` helper body (not vendored; membership semantics from the
  call site and the source's own comment, as recorded).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) and
  `locked-surface-migration-2026-09-14/` — deliberately not read or written
  (hard law); A11/A12 bookkeeping (coverage row `accepted-pending-route`,
  review-log entry, header `reviewer:` update) is controller-owned.
- Upstream GitHub state for pin `cbc86fc5d5a2…` — no network verification;
  the local corpus checkout is the source of record.
- Phase 8 HTML: AdaBasic LD-A3/LD-A4 region, FAM-1/FAM-2 read; other
  languages' sections not read.

## Finding register (final)

- Blocking findings: **none** (all six classes pass; r1 F-1/F-2 verified
  applied exactly).
- Non-blocking: O-1…O-4 above (advisory to the controller; no correction
  required for acceptance).

**Verdict: ACCEPT (round 2, final). Coverage: `accepted-pending-route`
(a6_confirmed true; route exit 1 `[ABAS-E2101]` at 15:1 on the sanctioned
locked `TARGET PlutusV3` form, reproduced and logged). Zero blocking findings
in all six classes; honesty clean; no escalation needed.**
