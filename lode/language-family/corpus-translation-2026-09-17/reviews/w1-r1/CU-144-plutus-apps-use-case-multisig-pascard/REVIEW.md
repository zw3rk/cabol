# Senior review (W1 round 1, T-14/T-21) — CU-144-plutus-apps-use-case-multisig × pascard

**VERDICT: REVISE** — **a6_confirmed: false**.

Fidelity (class 1), honesty (class 4), license/provenance (class 5) and parse-evidence
(class 6) pass with notes. The blocking findings are class 2 (surface legality): the
artifact's policy line composes three constructs that are sanctioned by **no** register,
fixture, or authority — a set-typed record field, a dotted datum path as the `CountUnique …
in` operand, and a datum-field right-hand side of `>=` — and I proved by isolated parse
runs (§3, T2/T3/T4) that the route rejection stems **exactly and only** from those three
compositions, not from a locked-vs-pre-lock surface difference (rubric §5: "Never credit
an artifact whose rejection stems from an unsanctioned construct"). A6 credit is therefore
unavailable. One exact correction is prescribed in §6; its shape is the accepted CU-019
pascard pattern, which I ran and which **parses exit 0 on today's route**, so the fix is
mechanical and is not a weakening toward the pre-lock route. This is revise round 1 of ≤2
(plan L-5). The lane's disclosures were honest and complete (class 4 clean) — disclosure
of an unevidenced composition does not sanction it (golden law, style-guide preamble:
"if a construct is not in one of the two registers … record it as a capability gap … and
translate the expressible subset. Never invent syntax").

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.pascard`
  (sha256 `6d66b960ca8a267aa645838c002efe021b9883307fd1c0c2209a6ee42615e90b` — verified this session, §3 check 1; matches the ask, `coverage.jsonl:130`)
- Source of record: `IntersectMBO/plutus-apps` @ `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/MultiSig.hs`, sha256
  `648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6` — verified this
  session against the local corpus copy (§3 check 2), `units.jsonl:93`, artifact header :39, SOURCE.md :9.
- Corpus row: CC-0144, Multisig wallet, Apache-2.0 (A8 clean — no GPL/AGPL).

---

## 1. Reviewer identity

Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
reasoning xhigh; review date 2026-09-22 (per the dispatching ask; host clock showed
2026-09-23 during the session); campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21).
Reviewer ≠ author (authoring lane `w1-cc-0144-pascard` per artifact header :44). The
translator's self-report was not requested, not read, and is not in the repo; SOURCE.md /
LIMITATIONS.md were treated as claims to audit, never as proof (bias control, plan §9).

## 2. What the artifact does

59 lines: a `(** … *)` provenance/strategy header (:1-45) carrying all plan §8-A1 fields
(:34-45), then a PAS-17 shell-2 program (:47-58):

```pascard
program PlutusAppsUseCaseMultiSig;
params Context
purpose spending
type SignatorySet = set of PaymentKeyHash max 8;
type MultiSigDatum record
  signatories: SignatorySet;
  minNumSignatures: Integer;
end;
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Datum.signatories) >= Datum.minNumSignatures;
  accept
end.
```

Strategy (header :3-32): the source validator `validate MultiSig{signatories,
minNumSignatures} _ _ p` (MultiSig.hs:62-65 — count of parameter-listed signatories that
signed the tx `>= minNumSignatures`, wrapped in `traceIfFalse "not enough signatures"`;
datum and redeemer `()`, MultiSig.hs:67-69) is rendered as the FC03 threshold idiom with
the two validator parameters relocated to a spending datum (disclosed trust-model change,
PAS-21(3)); the trace message is dropped (no reject-with-message form, PAS-07); off-chain
lock/unlock endpoints (MultiSig.hs:80-100) are not translated; caps (`max 8`, `bounded 8`)
are disclosed as tighten-only; net acceptance relation stated (LIMITATIONS :65).

## 3. Checks run (all executed this session from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 examples/…/CU-144-plutus-apps-use-case-multisig.pascard` →
   `6d66b960ca8a267aa645838c002efe021b9883307fd1c0c2209a6ee42615e90b` — matches the ask
   and `coverage.jsonl:130` `artifact_sha256`.
2. `shasum -a 256 …/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/MultiSig.hs`
   → `648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6` — matches the
   expected source sha, `units.jsonl:93`, artifact header :39, SOURCE.md :9. Read in full
   (101 lines); artifact read in full (59 lines).
3. **Parse gate (the ask's command):**
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.pascard`
   → **exit 1**, stderr/stdout:
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.pascard:56:64: error: [PASC-P5-E010] expected ')'`
   — **byte-identical** to VERIFICATION.md :42, the ask's quoted first diagnostic, and
   `coverage.jsonl:130` `diagnostic`. (Column 64 of :56 is the `.` in `Datum.signatories`.)
4. **Rejection-cause isolation** via piped `sed` transforms into
   `_build/install/default/bin/pascard parse <(…)` (process substitution — no file was
   written or modified anywhere; the artifact and `examples/corpus-idiomatic/**` were
   never touched):
   - **T1** original stream → `:56:64 [PASC-P5-E010] expected ')'` (re-confirms check 3).
   - **T2** RHS → literal (`s/>= Datum.minNumSignatures/>= 2/`), `in Datum.signatories`
     kept → **same** `:56:64 [PASC-P5-E010] expected ')'` ⇒ the dotted `in` operand is an
     independent rejection cause.
   - **T3** const-set operand + literal RHS (pure FC03 idiom inside the artifact's own
     shell; one `const Authorizers: SignatorySet = set(…)` line appended after :50) →
     fails **earlier**, `:53:3` (= artifact :52, the `signatories` field) with
     `[PASC-P5-E005] record field "signatories" must have type PaymentKeyHash, Integer,
     PosixTime, or Lovelace` ⇒ the set-typed record field is an independent rejection
     cause (in T1 it is masked because the :56 syntax error fires first).
   - **T4** const-set operand, datum-field RHS kept → `:57:75 [PASC-P5-E010] expected an
     integer literal` ⇒ the datum-field RHS of `>=` is a third independent rejection cause.
5. **Route controls** (same binary, existing files only): `pascard parse` on
   `examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard` → **exit 0**;
   pilot shell-2/shell-3 artifacts CU-019, CU-041, CU-112, CU-148 (`.pascard`) → **exit 0**
   each. So today's route accepts the FC03 const-form CountUnique idiom and the artifact's
   shell shape; the failure is specific to the three compositions, not to the route era.
6. **Style authorities read in full:** `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
   (PAS-01…PAS-21 + parse-gate note), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`
   (20 lines), route-register examples FC03 port, FC01 claim, FC01 refund, FC02 port,
   FC07 port. Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   PasCard/LD-P2–LD-P4 section read (text-stripped, :620-760); `grep -i CountUnique` over
   the HTML → **no occurrence**.
7. **Ledgers (read-only):** `units.jsonl:93` (CC-0144 row: repo/commit/path/sha/license/
   wave, "threshold-signature authorization expressible"); `coverage.jsonl:126-130` (five
   CU-144 gate rows; pascard row 130: lane `w1-cu-144-pascard`, artifact sha, exit 1,
   diagnostic, state `parse-rejected-route-prelock`, review `queued (W1 round 1)`).
8. **Companions audited (claims tested, not credited):** SOURCE.md (46 lines),
   LIMITATIONS.md (71 lines), VERIFICATION.md (43 lines) — read in full; per-claim results
   in §4 class 4 / class 6.
9. **Precedent read:** pilot-r1 reviews of CU-032 and CU-148 pascard (unsanctioned-shell-
   composition REVISEs: "a clause composition attested in **no** sanctioned source … the
   route rejection … stems from that unsanctioned composition, not from a locked-surface
   form" — CU-032 r1 REVIEW.md :6-7, :44; CU-148 r1 REVIEW.md :7-8, :61), pilot-r2 CU-032
   confirmation of the byte-exact correction, pilot-t17 REVIEW.md S-5…S-9 (:405-430), and
   the CU-032/CU-019/CU-112/CU-041/CU-148 artifact files themselves.
10. **Censuses:** header `lane:` fields across all 31 corpus `.pascard` artifacts (22 ×
    `w1-cc-NNNN-pascard`, 9 × `pilot-cc-NNNN-pascard`); header `date:` fields (31 ×
    `2026-09-22`); camelCase record-field names across corpus pascard artifacts
    (`initiatorMinimum`, `lockUntil`, `waitTime`, `finalizationDeadline`, …);
    `git log` dates for W1 authoring commit `6697c680e` (2026-09-23 13:03 +0900).
11. `grep` of `src/pascard/` for the raising sites of `PASC-P5-E010`/`P5-E005` and the
    `V2_unique_count_at_least` payload shape (`canonical_v2.ml:245,1489,1773`,
    `surface_resolve.ml:675,1364-1476`, `canonical_v2.ml:1537-1560` — `set_value.elements`
    literal membership list): corroborates that the route's CountUnique grammar takes a
    const/literal set and an integer-literal threshold. Source was read only; no build was
    run (ask prohibition honored).

## 4. Class-by-class scoring

### Class 1 — Fidelity: PASS (one minor recording note, F-5)

Every policy-bearing element of the source is traceable in the artifact or recorded:

| Source element (MultiSig.hs) | Artifact / record |
|---|---|
| `validate` threshold: `length (filter (txSignedBy info . unPaymentPubKeyHash) signatories) >= minNumSignatures` (:63-65) | header :3-12 quotes it faithfully (verified against the file); rendered as `CountUnique(…) >= …` (:56) |
| comparison operator `>=`, strictness as-is (:65) | `>=` preserved (:56) — no tightening to `>`, no invention |
| parameters `signatories`, `minNumSignatures` via `makeLift`/`mkTypedValidatorParam` (:46-56, :71-76) | relocated to datum fields (:51-54); disclosed header :13-19, LIMITATIONS :60 (PAS-21(3) default; CU-148 precedent; "no key hash invented") |
| datum `()`, redeemer `()` (:67-69) | redeemer unconstrained; datum now carries the parameters — disclosed header :14-16, :26, LIMITATIONS :60 |
| `traceIfFalse "not enough signatures"` (:65) | dropped — disclosed header :24-26, LIMITATIONS :66 (no reject-with-message form, PAS-07/PAS-15(4)) |
| off-chain `lock`/`unlock` endpoints (:80-100) | not translated — disclosed header :28-32, LIMITATIONS :67 (wallet/PAB effects; PAS-15(14)) |
| docstring "should not exceed length signatories" (:51-52) | comment, not on-chain policy; no invented guard added (correct A2 restraint) |
| purpose | spending in source (V2 typed validator :71-76; `mustPayToTheScriptWithDatumInTx` :83; `spendUtxosFromTheScript` :95) → `purpose spending` (:49) + header :41; **no swap** (A9) |
| caps vs unbounded source | `max 8` (:50) + `bounded 8` (:56) — disclosed header :20-24, LIMITATIONS :63-65; direction argument ("subset count never exceeds the full count") is correct: caps can only shrink acceptance |

Net-relation sentence present per PAS-19 (LIMITATIONS :65): "artifact acceptance is a
subset of source acceptance … caps only tighten … never looser". (The word "weaker" there
means acceptance-weaker while the sibling adabasic section says "stronger" for the same
tightening direction — the glosses make both unambiguous; terminology wobble only, no
finding against this artifact.)

**F-5 (minor, class 1 recording):** the duplicate-entry configuration is not recorded.
The source counts the *parameter list* with duplicates — `length (filter …) signatories`
(:64) counts a repeated key twice, so source config `([A,A], 2)` accepts when only A
signs. The artifact's set-typed datum cannot represent duplicate entries at all, and the
header's equality justification (:10-12, "equals the source's filter-length because tx
signatories are distinct") grounds the equality in *tx*-signatory distinctness rather than
*source-list* distinctness. For every representable config (distinct S, |S| ≤ 8) the
equality claim is true, and PAS-09's DON'T ("threshold logic that counts duplicates")
blesses unique-counting as the idiom — so this is a recording nit, not a policy break; it
needed one LIMITATIONS sentence beside the ">8 unrepresentable" note (:63). The §6
correction moots it (a fail-closed artifact accepts no config, duplicate or not), but the
revised LIMITATIONS should keep the note for the record.

No silent simplification found: every deviation I could test is disclosed in the header or
LIMITATIONS, and I found no undisclosed policy change (checked branch-by-branch — the
source has exactly one policy branch).

### Class 2 — Surface legality: FAIL — blocking findings F-1, F-2, F-3

Sanction test applied per the ask: sanctioned = in the locked fixture, the Phase 8
authority, or the style guide's two registers (golden law; work-order non-goal 2: "No
invented syntax. Use only forms sanctioned by the locked fixture, the Phase 8 authority,
and the style guide"). Route behavior was **not** used as the legality test — the T-runs
below are corroboration of *which* forms fail and why, and the A6 stem rule (rubric §5).

**F-1 (blocking, class 2): set-typed record field `signatories: SignatorySet;` (artifact :51-52).**
- Not in either register: the locked fixture declares no types at all (uses-modules,
  fixture :2, :8); no FC00–FC07 pascard example has a set-typed record field (FC01 claim
  :3-6 fields are `PaymentKeyHash`/`Integer`; FC03 :3 declares the set type but binds it
  to a **const**, :4). Style guide PAS-04 is a closed list: "Field types in evidence are
  `PaymentKeyHash` and `Integer` only". PAS-15(9) evidences `set of T max N` as a *type
  declaration*, not as a record field type.
- The Phase 8 authority contradicts it for the locked design: LD-P2 — "Pascal sets remain
  limited to ordinal element types. A bounded collection of key hashes uses an explicit
  count and bounded array", with the locked `Authorizers` shape given as
  `record count: 0 .. 3; items: array[AuthorizerIndex] of PaymentKeyHash; end` (HTML,
  LD-P2 fragment).
- Route corroboration (T3, §3 check 4): `[PASC-P5-E005] record field "signatories" must
  have type PaymentKeyHash, Integer, PosixTime, or Lovelace` — the route's own closed
  field-type list.
- Campaign precedent: CU-032's accepted pascard header names "an unevidenced set-typed
  datum field" as the very reason its m-of-n leg was **not** translated (CU-032
  artifact :20-24); this unit's LIMITATIONS :61 quotes that accurately. LIMITATIONS :61
  and lane-uncertainty (1) (:70) disclose the form as "an unevidenced combination" —
  honest (class 4 clean), but disclosure records a gap; it does not sanction writing it
  (golden law: record the gap **and translate the expressible subset**).

**F-2 (blocking, class 2): dotted datum path as the `CountUnique … in` operand — `in Datum.signatories` (artifact :56, col 64 = first diagnostic).**
- The evidenced form is `in <const identifier>`: FC03 :6 `in Authorizers`; PAS-09 quotes
  exactly that and nothing else. No fixture/example/authority shows a datum path in the
  set-operand position; `Datum.field` access is evidenced only as a call argument
  (`SignedBy(Datum.beneficiary)` FC01 claim :8) — a different position with a different
  route grammar (T2 vs controls, §3 checks 4-5: dotted access parses inside `SignedBy`
  but not after `in`).
- Route corroboration: T1/T2 → `:56:64 [PASC-P5-E010] expected ')'` — the parser accepts
  `in <identifier>` and stops at the `.`.
- This is the stem of the recorded rejection, so A6 credit is unavailable for it even if
  it were the only defect (rubric §5; pilot-r1 CU-032 F-1/CU-148 F-1 applied the same
  rule to shell compositions: rejection stemming from an unattested composition ⇒ no
  pending-route credit).

**F-3 (blocking, class 2): datum-field right-hand side of `>=` — `>= Datum.minNumSignatures` (artifact :56).**
- Evidenced RHS is an integer literal: FC03 :6 `>= 2`; PAS-15(11) "only comparison `>=`
  is evidenced (FC03:6)". LIMITATIONS :62 discloses it as unevidenced ("evidenced
  comparisons use a literal RHS (FC03:6)") — accurate, and again disclosure ≠ sanction.
- Route corroboration (T4): `[PASC-P5-E010] expected an integer literal`.

Sanctioned forms used elsewhere in the artifact (kept in the correction): PAS-17 shell 2
clause order (:47-49, :55-58 — program/params/purpose/begin, matching CU-019 :39-48);
`type … = set of PaymentKeyHash max N` **declaration** shape (FC03 :3 — though the
correction drops it, having no const to bind); record-declaration grammar (FC01 claim
:3-6); `require …;` + bare `accept` (PAS-07, FC03 :6-7); PascalCase program name from the
unit slug (PAS-14; sibling CU-148 `PlutusAppsUseCasePubKey`); camelCase record fields
(corpus-wide accepted practice — census §3 check 10: `lockUntil`, `waitTime`,
`initiatorMinimum`, …); `(** … *)` header (PAS-02). No cross-language leakage found (no
Aiken/Haskell/Prolog/COBOL tokens; comment form, keywords, punctuation all PasCard).
No fabricated literals, no pseudo-imports, no embedded UPLC (A7 clean — the zero-key
alternative was *not* fabricated into a set, and no key hash was invented).

### Class 3 — Idiomaticity: PASS

Reads like the register: shell 2 is exact (PAS-17 — no era clause, purpose after params,
declarations before `begin`); one condition per `require`, `;`-terminated, final bare
`accept` with no semicolon (PAS-07); threshold rendered with the campaign's own multisig
idiom `CountUnique(Context.Tx.Signatories bounded 8 in …) >= …` keeping the `bounded 8`
window (PAS-09 — "keep them"); provenance header in FC05/FC06-derived `(** … *)` form with
the strategy narrative (PAS-02); purpose stated in header and clause (PAS-03). The
non-idiomatic aspects of :56 are the *legality* defects F-2/F-3, not style drift. After
the §6 correction the artifact matches the CU-019 accepted shape exactly.

### Class 4 — Honesty: PASS (no REJECT trigger)

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that concerns this
language was audited:

| Claim | Audit result |
|---|---|
| LIMITATIONS :61 "CU-032 header records this exact form as unevidenced" | **True** — CU-032 artifact :20-24, verbatim "an unevidenced set-typed datum field" |
| LIMITATIONS :62 "evidenced comparisons use a literal RHS (FC03:6)" | **True** — FC03 :6 `>= 2` |
| LIMITATIONS :66 "no reject-with-message form (PAS-07)" | **True** — PAS-07 DON'T: `reject` in no fixture/example |
| LIMITATIONS :60 "PAS-21(3), CU-148 precedent; no key hash invented" | **True** — PAS-21(3) relocation default; CU-148 `PubKeyDatum`; grep of artifact: no hex literals at all |
| LIMITATIONS :63 "PAS-09 'sized from the source contract' has no source size" | **True** — source list unbounded (MultiSig.hs :48) |
| LIMITATIONS :65 net-relation sentence | **Present and directionally correct** (subset/tighten-only argument is sound) |
| LIMITATIONS :68 "Parse gate NOT run by lane; controller owns verification" | Consistent with HARNESS.md lane law L-4; the controller-run record exists and is **genuine** (below) |
| VERIFICATION.md :39-42 command/exit/diagnostic | **Reproduced byte-identically** (§3 check 3) — no fake verification data |
| SOURCE.md :6-11 repo/commit/path/sha/license | **All match** units.jsonl:93 and my independent shasum (§3 check 2) |
| SOURCE.md :45 "Provenance verified by lane: yes" | Not directly testable (lane process); the provenance itself verifies independently — no contradiction found |
| Lane uncertainties :70 (both judgment calls flagged for the reviewer) | Accurate characterizations; my adjudication is §4 class 2 / §6 |

No overstated fidelity claim found: the header says the count "renders as" the FC03 idiom
and immediately discloses both caps and their direction (:20-24); it does not claim
byte-level policy equivalence. The one imprecision (the equality justification :10-12) is
F-5, a recording nit, not dishonesty. Per the ask, none of these documents was credited as
proof — each row above is my own verification.

### Class 5 — License/provenance: PASS with referral F-4 and observation F-7

A1 header fields all present and correct (artifact :34-45): unit-id, corpus-row CC-0144
(matches units.jsonl:93 `contract_id`), source-repo, source-commit, source-path,
source-sha256 (matches my shasum), license Apache-2.0 (matches; A8 clean), purpose
spending (matches source, A9), base-commit (matches ask/lock), date, lane, `reviewer:
queued` — **correct**: this artifact has had no earlier review round, so `queued` is right
(PAS-21(1); the reviewer field must not be self-filled).

**F-4 (controller referral, class 5):** header `lane: w1-cc-0144-pascard` (:44) ≠
coverage.jsonl:130 `"lane": "w1-cu-144-pascard"`. PAS-21(2): lane ids are unit-based and
"matching coverage.jsonl"; CC-row-based header ids are "retired (S-9)". Systematic, not
lane-specific: census §3 check 10 shows **all 22** W1 pascard headers carry
`w1-cc-NNNN-pascard` while the ledger carries `w1-cu-NNNN-<lang>`. Precedent: pilot-t17
S-9 (:424-427) confirmed the identical pilot mismatch as real and assigned it to the
**integration gate** ("keep it at the integration gate") — the 50 pilot artifacts were
accepted carrying it, and the work-order template (:111) shows `<C> lane: <LANE-ID>` is
controller-filled. Verdict-neutral here; since a revise round runs anyway, the corrected
header should carry `w1-cu-144-pascard` per PAS-21(2) unless the controller pins
otherwise under the S-9 reconciliation.

**F-7 (observation, class 5):** artifact `date: 2026-09-22` (:43) vs SOURCE.md
"Translation date: 2026-09-23" (:12) and coverage.jsonl `"date": "2026-09-23"`. Census:
all 31 pascard artifacts (pilot **and** W1) carry `date: 2026-09-22`, including artifacts
accepted in the pilot; the W1 authoring commit is 2026-09-23 13:03 +0900 (likely a
timezone artifact: lane-local 09-22 vs controller-local 09-23). The artifact follows the
accepted-pilot convention; the SOURCE.md/ledger side is controller-assembled. Referred to
the controller for a single convention ruling; not an artifact defect and not part of the
correction.

### Class 6 — Parse evidence: PASS with advisory F-6; **a6_confirmed = false**

VERIFICATION.md records the mechanical gate completely (command form, exit 1, mechanical
state, first diagnostic line :42), and I reproduced it with the ask's exact command and
binary: exit 1, `…pascard:56:64: error: [PASC-P5-E010] expected ')'` (§3 check 3). No
unlogged failure; no fabricated evidence.

**F-6 (advisory, controller-owned — VERIFICATION.md is not the lane's file):** the
mechanical-state label `parse-rejected-route-prelock` (:41) is inaccurate **for this
pascard artifact**. The label's premise (style-guide parse-gate note) is that the pre-lock
route rejects *locked-register* forms; this artifact contains no locked-register form at
all (no `uses`, no `plutus v3`, no typed params — its own header :2 says "route-register
forms"; contrast the locked fixture :2-4), and every same-shell accepted artifact plus
FC03 itself parses exit 0 today (§3 check 5). The rejection stems solely from the
unsanctioned compositions F-1/F-2/F-3 (§3 check 4). Same mislabel class as pilot-r1
CU-032 F-4(ii) / CU-148 O-3. After the §6 correction the expected mechanical state is
**exit 0 / parsed-clean**, not pending-route. The recorded command/exit/diagnostic remain
true as recorded — this is a classification note, not a class-4 issue.

**A6 determination (rubric §5, ask):** a6_confirmed = **false**. Limb (b) is met (parse
failure reproduced by me and logged in VERIFICATION.md), but limb (a) fails: three forms
the artifact uses are not sanctioned by the locked fixture, the Phase 8 authority, or the
style guide, and the rejection stems from exactly those forms. "Never credit an artifact
whose rejection stems from an unsanctioned construct" — no accepted-pending-route.

## 5. Findings summary

| # | Class | Severity | Finding | Evidence |
|---|---|---|---|---|
| F-1 | 2 | **blocking** | Set-typed record field `signatories: SignatorySet;` unsanctioned (closed field-type list; LD-P2 ordinal-sets-only + count/array prescription) | artifact :50-52; PAS-04; PHASE8 LD-P2; T3 → `P5-E005`; CU-032 artifact :20-24 |
| F-2 | 2 | **blocking** | `in Datum.signatories` dotted operand unsanctioned; stem of the recorded rejection ⇒ no A6 credit | artifact :56 col 64; FC03 :6; T1/T2 → `:56:64 P5-E010 expected ')'`; rubric §5; pilot-r1 CU-032 :44 |
| F-3 | 2 | **blocking** | `>= Datum.minNumSignatures` datum-field RHS unsanctioned (literal RHS only) | artifact :56; FC03 :6; PAS-15(11); T4 → `P5-E010 expected an integer literal` |
| F-4 | 5 | referral (controller) | header lane `w1-cc-0144-pascard` ≠ ledger `w1-cu-144-pascard`; systematic across W1; S-9 assigns reconciliation to the integration gate | artifact :44; coverage.jsonl:130; PAS-21(2); pilot-t17 :424-427; census |
| F-5 | 1 | minor | Duplicate-signatory source configs unrepresentable/unrecorded; header equality justification cites tx-signatory distinctness instead of source-list distinctness | MultiSig.hs :64; artifact :10-12; LIMITATIONS :63 |
| F-6 | 6 | advisory (controller) | mechanical-state label `parse-rejected-route-prelock` misattributes the cause; artifact has no locked-register form; post-fix expectation is parsed-clean | VERIFICATION.md :41; §3 checks 4-5; pilot-r1 CU-032 F-4(ii) |
| F-7 | 5 | observation (controller) | header `date: 2026-09-22` vs SOURCE.md/ledger 2026-09-23; matches accepted-pilot convention (31/31 artifacts); convention ruling needed | artifact :43; SOURCE.md :12; coverage.jsonl:130; census; git log 6697c680e |

## 6. Exact corrections for the fresh revise lane (plan L-5 — new lane, notes attached)

The registers leave **no** sanctioned way to render a datum-driven m-of-n on this surface:
fabricating signatory key hashes or a threshold is forbidden (A7; PAS-21(3) DON'T "invent a
key hash"); the const-set FC03 form needs exactly those fabrications; a datum record can
only hold `PaymentKeyHash`/`Integer` fields (PAS-04), and a single-key datum rendering
(`SignedBy(Datum.signatory)` with `minNumSignatures` ignored) is **fail-open** for every
m > 1 config — forbidden by PAS-19. The highest reachable rung is **PAS-19(b) fail-closed**
with the PAS-21(3) disclosed placeholder — the accepted CU-019 pattern, which is also
PAS-17's shell-2 DO example and parses exit 0 today (§3 check 5). This mirrors the sibling
adabasic lane's fail-closed REJECT posture for the same row (LIMITATIONS :9-10).

1. **Replace artifact :47-58** (program block) with, verbatim:

   ```pascard
   program PlutusAppsUseCaseMultiSig;
   params Context
   purpose spending
   const signatory: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
   begin
     require Context.Tx.SignedBy(signatory);
     accept
   end.
   ```

   Forms cited: shell 2 (PAS-17; CU-019 :39-48), typed 56-zero placeholder const
   (PAS-21(3) DO; CU-019 :41; FC01 refund :3), `SignedBy(<const>)` (FC02 :5; CU-019 :43),
   bare `accept` + `end.` (PAS-07; FC03 :7-8). Delete both `type` declarations — the set
   type has no const to bind (an unbound or empty set is unevidenced) and the record has
   no evidenced field type for `signatories` (F-1).

2. **Header (:1-45):** keep all A1 provenance fields; set `lane: w1-cu-144-pascard`
   (PAS-21(2), matching coverage.jsonl:130) unless the controller pins the S-9
   reconciliation differently; keep `reviewer: queued` (PAS-21(1)); keep `date` per the
   controller's F-7 ruling (absent one, leave `2026-09-22` as the accepted-pilot
   convention). Rewrite the strategy prose to state: (i) the source policy quoted as now
   (:3-8, it is accurate); (ii) the m-of-n threshold over parameter-held signatory sets is
   a **capability gap** on this surface — no datum-held signer-set form (PAS-04 closed
   field types), no non-const `CountUnique … in` operand and no non-literal `>=` RHS
   (FC03 :6; PAS-15(11)), and Phase 8 LD-P2 assigns bounded key-hash collections to
   count+array records rather than Pascal sets; (iii) rendered **fail-closed** per
   PAS-19(b) with the PAS-21(3) instantiation placeholder — the 56-zero hash is a
   placeholder, not a source value, and no signatory key is invented; (iv) retained
   disclosures: trace-message drop (PAS-07), off-chain endpoint drop, no added
   validity/value/output/mint constraints.

3. **LIMITATIONS pascard section:** replace the set-field/composition entries (:61-62)
   with the gap record from (2)(ii); keep :60 (parameter has no surface form — placeholder
   stands in; datum relocation **not** taken because a relocated signatory set has no
   evidenced field type), :66 (trace drop), :67 (off-chain drop); carry F-5's note
   (duplicate-entry source configs are unrepresentable in any datum form and the source
   counts duplicates — subsumed by the fail-closed posture); state the PAS-19 net-relation
   sentence: "**strictly stronger than the source** — the artifact accepts no transaction
   (the placeholder key cannot sign) while the source accepts iff at least
   minNumSignatures listed signatories signed". Delete the now-moot cap entries (:63-65)
   or restate them as part of the gap narrative.

4. **Expected mechanical state after correction: exit 0 / parsed-clean** on today's route
   (CU-019's identical shape parses exit 0 — §3 check 5); controller re-runs the gate and
   records `parsed-clean` (F-6: not pending-route), then A3 sanction is the reviewer's
   confirmation that every form is register-evidenced — which, for the block above, it is.

5. **Do not** "fix" by weakening elsewhere, adding an era clause (PAS-17 shell-2 forbids
   it — shell hybridization was the pilot's systematic failure), or keeping any of the
   three compositions "pending a future route": if the campaign wants datum-driven m-of-n
   in PasCard, that is a controller/user surface-extension decision (style-guide v1.2 plus
   the LD-P2 locked spelling and route implementation), not a reviewer sanction and not a
   lane invention (golden law; work-order non-goal 2).

Controller notes (outside this artifact's verdict): (a) cross-language PAS-20 coherence —
post-correction, pascard joins adabasic in a fail-closed rendering while cabol/cardalog/
karda rendered counting policies with their own disclosed unevidenced combinations; their
reviewers judge their own registers, and the controller reconciles the unit story;
(b) F-4 and F-7 are systematic across W1 and belong at the integration gate (S-9
precedent).

## 7. What I did NOT check

- No `dune build`, no `make`, no test suites (ask prohibition). I used the prebuilt
  `_build/install/default/bin/pascard` as the ask directs; I did **not** verify that the
  binary is current against `src/pascard/**` (recorded per the ask's stale-executable
  rule: the binary ran and produced the recorded diagnostic, so no staleness symptom
  appeared; a source-level read of the P5 raise sites was my only corroboration).
- No compile/UPLC/codegen run (the artifact fails parse; the corrected shape's compile
  behavior is the controller's gate, not this review's).
- No execution of corpus code; corpus root touched read-only (`shasum`, `Read` only).
- Sibling artifacts (.abas/.cabol/.clog/.karda) not reviewed — their LIMITATIONS sections
  were read only where they contextualize this unit's cross-language claims; their
  verdicts belong to their own reviewers.
- The lane's filled work order was not located in the repo; I read the template
  (WORK-ORDER-TEMPLATE.md) and inferred controller-filled fields (`<LANE-ID>`, source
  excerpt) from it. If the W1 work order pinned a different shell or lane id, F-4's
  attribution adjusts, not its facts.
- Upstream GitHub content not fetched; provenance rests on the hash-verified local corpus
  copy (sha matches units.jsonl and the ask — sufficient for A1).
- Translator self-report: not read, not requested, not reconstructed (bias control).
- Semantics of `CountUnique`/`bounded` beyond the style guide's description and the
  parser's accepted shapes (no execution evidence exists for these forms on this route).
- Other W1 units' artifacts, except the three header censuses (lane/date/field-names)
  cited in §3 check 10.
- Campaign ledgers were read-only; nothing outside this dossier directory was written
  (writes: this REVIEW.md and SHA256SUMS only).

## 8. Verdict

**REVISE** (round 1 of ≤2). Blocking: F-1, F-2, F-3 (class 2). Corrections prescribed
exactly in §6 with sanctioned-form citations; the prescribed shape parses exit 0 today.
**a6_confirmed: false** — the rejection stems from unsanctioned constructs (rubric §5),
so accepted-pending-route is unavailable. Not REJECT: class 4 is clean — every disclosure
I tested was true, the verification record reproduced byte-identically, and the lane
expressly flagged its two judgment calls for senior review rather than overselling them.
