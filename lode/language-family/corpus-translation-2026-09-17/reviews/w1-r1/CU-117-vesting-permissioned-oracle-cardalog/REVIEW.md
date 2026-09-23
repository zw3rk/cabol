# Senior review — CU-117-vesting-permissioned-oracle × CardaLog (W1 round 1, T-14/T-21)

**VERDICT: ACCEPT** — to be recorded **`accepted-pending-route`** (rubric §5; plan A6).
**a6_confirmed: true** — both limbs: (a) every locked-surface form the artifact uses is
authority-sanctioned (§6, form-by-form), and (b) the route rejection is reproduced by my
own run (§7) and logged in `VERIFICATION.md:23-28`. Zero blocking findings in all six
rubric classes; seven advisory notes (§8), all either controller-owned or inherited from
the style authority — none requires an artifact change in this round.

## 0. Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh;
  date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified real: `git log -1 --format='%H %ci %s' 2c2700dc…` →
  `2026-09-18 20:58:26 +0900 review(stage0): accept finite R4 exit correction`).
- W1 review round 1. Reviewer ≠ author: the authoring lane is `w1-cc-0117-cardalog`
  (artifact header :11); I am an independent reviewer spawn (plan I-6, L-5).
- Bias control (plan §9): the translator's self-report was not requested, read, or
  reconstructed. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled companions: every
  testable claim in them was re-audited against primary evidence and none was credited
  as proof (§4, §7).
- Writes for this review: this `REVIEW.md` and the sibling `SHA256SUMS`, inside
  `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-117-vesting-permissioned-oracle-cardalog/`
  only. No ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), no `src/`, `test/`, `Makefile`,
  `examples/`, no migration dossier was written; the artifact and unit directory are
  untouched; the corpus was read and hashed only, never executed. No build was run
  (`dune`/`make` never invoked).
- Repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`, branch
  `integration/corpus-idiomatic-translation-20260917` (my `git rev-parse HEAD` /
  `git branch --show-current`).

## 1. Objects under review (hashes are my own `shasum -a 256` runs this session)

| Object | sha256 | Cross-check |
|---|---|---|
| artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.clog` (195 lines; `wc -l` 194, no trailing newline after the final period line) | `b37c6c1e7259ca51a4868b32e8f320ea2c6f0a15b2e9764fc3e02c4c79ee99a7` | = the ask's expected value = `coverage.jsonl` CU-117/cardalog row `artifact_sha256` |
| corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-apexpool/opshin-smart-contract-examples/686fa1a8fa2b/vesting_oracle_fee/vesting/contract.py` (96 lines, read in full, never executed) | `d9c5f49170301048149b3e7cae3645645bec76dbc1b0b84f91cd22bf476b6f61` | = the ask's expected value = artifact header :6 = `SOURCE.md:9` |
| locked fixture `test/family/locked_fc01/family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` | = the value recorded in `sections/cardalog.md:7` |
| companions `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` (unit directory) | `28c16b31…` / `1645aaea…` / `060e28a8…` (full values in `SHA256SUMS`) | audited, not credited as proof |

## 2. Class 1 — Fidelity (blocking): **PASS**

Full trace of every policy-bearing element of `contract.py` (pinned
`cardano-apexpool/opshin-smart-contract-examples@686fa1a8fa2b`,
`vesting_oracle_fee/vesting/contract.py`) into the artifact. Line numbers on the left
are source lines I verified by reading the file; right column cites artifact lines.

| Source element | Source lines | Artifact rendering | Status |
|---|---|---|---|
| spending purpose (`validator(datum, redeemer, context)` 3-arg opshin form) | 51-55 | head `spending_script(_TxOutRef, just(vesting_params(…)))` (.clog:163-169, 185-191); non-Spending/Nothing datum fails the head match = ordinary clause failure | ✓ purpose never swapped |
| `VestingParams` 6 fields in source order (`source, beneficiary, fee_address, fee, deadline, limit`) | 4-22 (fields 17-22) | `vesting_params(Source/_Source, Beneficiary, FeeAddress, Fee, Deadline, Limit)` (.clog:164-169, 186-191); field order hand-checked against contract.py:17-22 | ✓ (module arity not machine-checkable — schema module unresolvable at base, LIMITATIONS:38; advisory N-6) |
| `ClaimRedeemer` = Constr 0, `RefundRedeemer` = Constr 1 (tag-only) | 39-48 | facts `claim_tag(0).` / `refund_tag(1).` (.clog:147-148), dispatch `selected_claim/1`, `selected_refund/1` over `tx_redeemer_constr/1` (.clog:150-151) | ✓ tags and CONSTR_ID order exact |
| unknown redeemer → `assert False` | 94-95 | tag matches neither fact → no clause body succeeds → reject (LD-D1 "no solution rejects") | ✓ same rejection |
| claim: `datum.beneficiary in context.tx_info.signatories` | 61-63 | `tx_signer(TxInfo, Beneficiary)` (.clog:172), the locked fixture's own relation (fixture:18; CLG-06) | ✓ |
| claim: `contains(make_from(datum.deadline), context.tx_info.valid_range)` | 64-66 (+ import 1) | `tx_validity_start(TxInfo, From), From >= Deadline` (.clog:173-174) — the CLG-16 pinned INCLUSIVE spelling for this exact opshin helper; CU-112 precedent verified at CU-112 `.clog:92-93` (identical two goals) | ✓ boundary semantics verified first-hand (§3) |
| claim fee leg: ∃ output with `payment_credential.credential_hash == fee_address` (ff) and that output's `value.get(b"",…).get(b"",0) >= fee` (fp); two asserts | 70-78 | `tx_output(FeeAddress, Paid), Paid >= Fee` (.clog:175-176) | ✓ acceptance-equivalent: fp⟹ff, so the source accepts iff ∃ a fee-address output with lovelace ≥ fee — exactly the per-output existential the artifact spells (a `sum/3` wrapper would have been WRONG: the source never sums across outputs). Assert-message split folded with the messages (recorded, LIMITATIONS:40). `b""`-key lookup = lovelace portion; `tx_output/2` amount is the lovelace quantity in FC05's own usage (dispatch.clog:22 compares it against a lovelace minimum) |
| fee-address credential class: source `fee_address: bytes` compared against ANY payment credential hash | 19, 73 | `FeeAddress` typed as a payment-key hash by the datum module; script-hash fee credential falls outside the typing | recorded narrowing, grounded: pinned driver decodes it as `VerificationKeyHash.from_primitive(datum_obj.fee_address)` — I verified `vesting/claim.py:41-43` says exactly that (header :32-35; LIMITATIONS:36). Not silent |
| claim oracle leg: ∃ reference input, `NoScriptHash` resolved script, `SomeOutputDatum` inline datum, decode `PublishParams`, `oi.info > datum.limit` (dc) | 82-91 (+ PublishParams 25-36) | **inexpressible on this surface** — carried by `oracle_info_exceeds/2`, declared (.clog:142-145) with NO defining clauses, called at .clog:177 → claim clause can never succeed → claim arm rejects every context | ✓ recorded gap (header :73-83; LIMITATIONS:34, 39), never silenced. I verified the gap is real: repo-wide grep of every canonical `.clog` (FC00-FC07 + locked fixture) finds no reference-input relation, no resolved-output datum access, no second-datum decode (§7 check 9). No syntax was invented to close it (CLG-15) |
| refund: `datum.source in context.tx_info.signatories`, no time fence | 92-93 | `tx_signer(TxInfo, Source)` (.clog:194) with `selected_refund(Action)`; no fence added | ✓ exactly the source relation; the pinned refund driver adds no other policy — I read `vesting/refund.py` in full: lines 23-32 carry only redeemer choice, collateral, `required_signers=[source,collateral]`, driver-side validity window (tx mechanics, not vesting policy) |
| assert message strings | 63, 66, 77-78, 91, 93, 95 | dropped; failing checks reject via clause failure | ✓ recorded (header :107-110; LIMITATIONS:40); all six cited line numbers verified accurate |
| `from opshin.ledger.interval import *` | 1 | folded into the CLG-16 spelling | ✓ recorded (header :59-60; LIMITATIONS:40) — library plumbing, no policy content |

**Posture (CLG-17):** rung (b) fail-closed on the claim arm is the correct rung — the
gapped leg is the permissioned-oracle gate; accepting claims without it would authorize
spending vested funds without the permission the `limit` gate exists to enforce, which
is precisely CLG-17(b)'s "accepting would authorize unverified state transitions". The
mechanism (a clauseless declared predicate whose call can never succeed) is the LD-D1
rejection path ("no solution rejects") and matches CLG-17's sanctioned reject-all shape
("no satisfying clause", the CU-017 cardalog model — CU-017 `.clog:59` verified:
"RecipientDeposit … keeps no clause"; CU-017 pilot-r2 verdict ACCEPT verified in its
dossier and `review-log.jsonl`). The header's "CU-154 carrier form" citation is
factually accurate (CU-154 `.clog:134-139` declares `unvested_value_preserved/1` with no
defining clauses) though CU-154 is an unreviewed W1 sibling — see advisory N-7; the
sanction stands independently on LD-D1/CLG-17, not on the sibling.

**Net acceptance relation:** header :101-105 claims "strictly STRONGER … strict subset".
Verified by case analysis: refund arm accepts exactly the source-accepted refunds; claim
arm rejects every context (including all source-accepted claims); unknown tags reject on
both sides; no head/dispatch path accepts anything the source rejects. LIMITATIONS:34
carries the required CLG-17 net-relation sentence. The claim is TRUE (strictness holds
because the source admits at least one acceptable claim context that the artifact
rejects).

## 3. Deadline-boundary semantics verified first-hand (not credited to any companion)

The lane said it could not read `interval.py` (the pinned examples repo vendors only
`requirements.txt`, pinning `opshin==0.14.0` — both facts verified by `ls`/`cat`). The
corpus separately pins the opshin library at
`…/repositories/OpShin/opshin/870817746fec/opshin/ledger/interval.py`; I read lines
60-110 of that file directly (read-only, no execution) and hand-evaluated:

- `make_from(D)` (interval.py:99-104) = lower bound `Finite(D)` **closed**, upper
  `PosInf` — the artifact's "closed [deadline, +inf)" (header :55-57) is exact.
- `contains(a,b)` (interval.py:79-83) = `compare_lower_bound(a.lower,b.lower) ∈ {1,0}`
  (reverse encoding: 1 = a<b, 0 = a==b) plus a PosInf-vacuous upper check;
  `compare_lower_bound` (interval.py:67-77) tie-breaks closed(1) below open(0) at equal
  limits (`compare(b_val, a_val)`).
- Hand-derived acceptance of `contains(make_from(D), range)`: closed lower @L passes iff
  **L ≥ D**; open lower @L passes iff **L ≥ D** (open@D passes: `compare(0,1)=1`).
- `tx_validity_start/2` rule per the Phase 8 authority (fc01-cardalog section, extracted
  text): "produces a ground arbitrary-precision integer, using the same closed t and open
  t + 1 rules … fails for an infinite or malformed lower bound". So `From >= Deadline`
  accepts closed@L iff L ≥ D (exact) and open@L iff L+1 ≥ D ⇔ L ≥ D−1 — i.e. open@(D−1)
  is accepted where the source rejects: a **1 ms boundary slack**, exactly as the
  artifact discloses (header :61-64; LIMITATIONS:37) and exactly the divergence the
  CU-112 r1 review derived against the same pinned file (pilot-r1 CU-112-cardalog
  REVIEW.md §2 F-1). The disclosure is accurate, not overstated; the spelling itself is
  the CLG-16 pin (`From >= Deadline` over `tx_validity_start/2` for opshin
  `contains(make_from(d), …)`), so the slack is inherent to the locked surface and
  correctly recorded rather than "fixed" by an unsanctioned strict view.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable claim in the artifact header, `SOURCE.md` (cardalog-relevant fields) and
the `LIMITATIONS.md` cardalog section was re-verified against primary evidence; results:

| Claim (location) | My verification | Result |
|---|---|---|
| Source sha/commit/path/repo (header :3-6; SOURCE.md:6-9) | my `shasum -a 256` + `ls` of the pinned tree | TRUE |
| All ~25 source-line citations in the header (:15-18, 19-20, 22, 45-46, 48, 49-52, 53-54, 65-68, 72-76, 73-75, 96, 107) | each range checked against contract.py line-by-line | ALL accurate |
| driver decodes fee target as `VerificationKeyHash.from_primitive(datum_obj.fee_address)`, `vesting/claim.py:41-43` (header :32-35) | read claim.py in full; :41-44 is exactly that call (`from_primitive` at :42) | TRUE |
| refund driver adds no other policy, `vesting/refund.py:23-32` (header :97-98) | read refund.py in full | TRUE |
| CLG-16 by-helper inclusive reading + CU-112 precedent at `.clog:92-93` (header :55-59) | CU-112 `.clog:92-93` = `tx_validity_start(TxInfo, From),` / `From >= Deadline.`; interval.py derivation §3 | TRUE (round-label nuance: advisory N-4) |
| 1 ms open-bound slack, "same record as CU-112" (header :61-64; LIMITATIONS:37) | derived first-hand, §3; CU-112 r1 review F-1 records the identical divergence | TRUE |
| relation census, no reference-input/datum-access relation exists (header :76-81) | grep of all canonical `.clog` + fixture (§7 check 9): every listed relation attested where claimed (`tx_signer/2`,`tx_validity_start/2` fixture:18-19; `tx_signatory/1` FC05:5; `tx_output/2` FC05:11; `tx_redeemer_constr/1` FC05:6; `tx_redeemer_message/1` FC02 port:3,9; `tx_validity_lower/1` FC05:10; `tx_validity_strict_after/1` FC06 dispatch:24; `sha256_eq/2` FC06 dispatch:23); no reference-input/resolved-datum/output-datum form anywhere | Conclusion TRUE; the enumeration omits three pre-lock forms — advisory N-3 |
| `tx_redeemer_constr/1`, `tx_output/2` pre-lock FC05-attested, pending-route; no output traversal bound exists (LIMITATIONS:35) | FC05 dispatch.clog:6,11,20-22; only attested `traversal_bound` anywhere is `signatories_of(1)` for `tx_signer/2` (fixture:7); CU-040 `.clog:137,139` uses `tx_output/2` with no output bound (unreviewed sibling — N-7) | TRUE |
| fee_address narrowing = pascard sibling's reading (LIMITATIONS:36) | pascard LIMITATIONS:61 types it `PaymentKeyHash` | TRUE |
| posture split: adabasic fails closed, pascard fails open (header :92-94; LIMITATIONS:34) | adabasic LIMITATIONS:9-10,12 (fail-closed REJECT; "strictly stronger"); pascard LIMITATIONS:59-60 (oracle leg dropped; "strictly weaker") | TRUE |
| modules named but unresolvable at base → accepted-pending-route (LIMITATIONS:38; header :38-40, 112-114) | CLG-15 table last row says exactly this; style guide read-first item 1 + HARNESS.md:64-74 baseline (2026-09-22) record the route rejecting the locked fixture; my own fixture run §7 check 6 | TRUE |
| LD-D3 forms are authority-sanctioned supplemental, not fixture-attested (LIMITATIONS:41) | CLG-12 verbatim; Phase 8 LD-D3 extracted text | TRUE |
| PublishParams not declared as a schema (LIMITATIONS:39) | no occurrence of any PublishParams constructor in the artifact | TRUE |
| assert strings / interval import dropped as plumbing (LIMITATIONS:40) | no message strings, no import lines in artifact; source lines cited are accurate | TRUE |
| "Parse check not run by the lane" posture (LIMITATIONS:43, per work order) | WORK-ORDER-TEMPLATE.md:5 ("lanes do not run builds, L-4"); VERIFICATION.md is controller-run and matches my run byte-for-byte | TRUE — and the controller's data is real, not fabricated (§7) |
| SOURCE.md cardalog fields (row CC-0117, purpose spending, provenance verified) | units.jsonl `contract_id: CC-0117`, `license: unknown`; header `purpose: spending` matches the opshin 3-arg validator | TRUE |

No overstated fidelity claim, no missing limitation on any policy-bearing point I could
construct, no fake verification data. The two imprecisions found (N-3 census omission,
N-4 inherited round label) are cosmetic and neither inflates the artifact's fidelity nor
hides a gap. **Not REJECT-worthy; not even REVISE-worthy.**

## 5. Class 5 — License/provenance (blocking): **PASS** (two wave-wide advisories)

Header A1 field census (CLG-01 list), all present and verified: unit-id :1 ✓, corpus-row
CC-0117 :2 ✓ (= units.jsonl), source-repo :3 ✓, source-commit :4 ✓ (= ask; pinned tree
exists at that abbreviated commit dir), source-path :5 ✓, source-sha256 :6 ✓ (my run),
license `unknown` :7 ✓ (units.jsonl `"license": "unknown"`; no SPDX claimed — A8 clean,
the row was promoted by recorded user decision per commit e7d9a30f7), purpose :8 ✓,
base-commit :9 ✓ (= ask = coverage row `baseline_pin`), date :10 `2026-09-22` (ask-pinned
value; see N-2), lane :11 (see N-1), reviewer :12 `queued (…)` ✓ — correct for a first
round per CLG-19(1) and my ask; the parenthetical "you never self-accept" is a lawful
annotation, not a self-filled reviewer id. SOURCE.md carries the same provenance set for
the unit. Advisory N-1 (lane token scheme vs coverage.jsonl/CLG-19(2)) and N-2 (date
skew vs SOURCE.md) are controller-pinned, wave-wide (24/24 W1 units), and classified
advisory/controller-owned by the sibling round-1 reviews that ruled on them (CU-001
OBS-1 with verdict ACCEPT; CU-026 O-3 with verdict ACCEPT; CU-039 O-1 "NOT a lane
correction"; CU-040 systemic-advisory; CU-038 N-1; CU-031 "A1 is satisfied"). I reach
the same classification independently: the header field exists, identifies the real
authoring lane as dispatched, and CC-0117↔CU-117 is an unambiguous bijection via
`catalogue-map.jsonl`; the token-scheme conflict was created upstream (work order vs
style guide) and reconciling 120 artifacts is a controller batch action, not a per-
artifact revise round.

## 6. Class 2 — Surface legality (blocking): **PASS**, form by form (A3 by sanction, not by route)

Every construct in artifact lines 116-195, against its sanction:

| Form (artifact line) | Sanction |
|---|---|
| `:- module(cu117_vesting_permissioned_oracle, [vesting_oracle_spend/1]).` (116) | fixture:1 verbatim shape; snake_case unit name per CLG-02/CLG-14 |
| `:- use_module(cardano_plutus_v3).` (117) | fixture:2 |
| `:- use_module(vesting_params_v1).` (118) | fixture:3 per-contract datum-module pattern; unresolvable-product status is the CLG-15 sanctioned A6 case, recorded LIMITATIONS:38 |
| `:- plutus(v3).` (120) | fixture:5 |
| `:- export_validator(vesting_oracle_spend/1).` (121) | fixture:6; entry selection independent of the atom (LD-D1), name is policy-descriptive (CLG-14) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` (122) | fixture:7 verbatim; relation is used (both arms) so the bound is neither unknown nor unused (LD-D2) |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` directives (126-145) | LD-D3 exact Prolog-shaped forms (CLG-12); mode vocabulary `in`/`out` and determinism `semidet` are within LD-D3's published sets; type atoms `integer` (FC05 dispatch.clog:6-8 Mercury declarations use `integer::in`/`integer::out` for these very relations) and `tx_info` (LD-D3's own example); imported relations (`tx_signer/2`, `tx_validity_start/2`, `tx_redeemer_constr/1`, `tx_output/2`) correctly NOT re-declared (LD-D3: "A contract does not repeat them") |
| determinism declarations: tag facts and `selected_*` `semidet` (128,131,134,137) | match FC05's declared determinism for the identical relations (`pred selected_claim(integer::out) is semidet.`, dispatch.clog:12); truthful (≤1 solution) |
| `oracle_info_exceeds/2` declared `(tx_info,in),(integer,in)` `semidet`, clauseless (142-145, called 177) | LD-D1 rejection semantics ("no solution rejects"); CLG-17(b)+(reject-all "no satisfying clause"); `semidet` truthful for zero solutions (header :140-141 says so); call has both inputs head-bound, so no LD-D3 "unbound input"; it is used, so no dead declaration. A clauseless user-defined relation violates no published rule — LD-D3's checker list (unbound input, unsafe negation, false determinism, unbounded enumeration) is not triggered |
| facts `claim_tag(0).` `refund_tag(1).` (147-148) | FC05 dispatch.clog:17-18 exact pattern (CLG-08) |
| `selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).` (+refund, 150-151) | FC05 dispatch.clog:20-21 verbatim pattern; `Action` bound-once-unconsumed in the policy clauses (171, 193) is FC05:22's own idiom (`fc05_claim(Paid, Lower) :- selected_claim(Action), …`) |
| nested heads `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(vesting_params(…))))` (159-170, 181-192) | fixture:10-17 complete-outer-V3-path form (CLG-03/CLG-04); two clauses for one exported predicate: fc01-cardalog "A later matching clause could still succeed if the source added one" + CLG-08 alternative clauses; ignored positions are named underscores, each used once per clause, none rebound, no policy data underscored (CLG-05, LD-D1) |
| `tx_signer(TxInfo, X)` (172, 194) | fixture:18 (locked relation) |
| `tx_validity_start(TxInfo, From), From >= Deadline` (173-174) | fixture:19-20 verbatim; comparison after grounding (CLG-07); inclusive `>=` is the CLG-16 pin for this helper |
| `tx_output(FeeAddress, Paid), Paid >= Fee` (175-176) | `tx_output/2` attested FC05 dispatch.clog:11,22 (CLG-11 cites it as the DO aggregate basis); bound-recipient calling pattern is FC05:22's own (`sum(tx_output(Ben, Amount),…)` with `Ben` bound); pending-route status recorded LIMITATIONS:35 per the CLG-11 A6 caveat. No `traversal_bound` for it: writing one would require inventing a bound term (`outputs_of(1)` is attested nowhere) — an LD-D2 "unknown bound" located error and an A7 fabrication; the artifact records the absence instead (LIMITATIONS:35, lane-uncertainties paragraph) — the lawful choice |
| `oracle_info_exceeds(TxInfo, Limit).` call (177) | see carrier row above |
| percent comments only, one `%` per line (1-115, 124-125, 138-141, 153-158, 179-180) | CLG-01; my grep of code lines for `->`, `;`, `!`, `/*`, `#`, `:- import/include/uses/purpose` → NONE; code region (116-195) contains no non-ASCII except an em-dash inside a `%` comment (:139) — the canonical idiom (FC05 dispatch.clog:1 has one) |
| no embedded UPLC, no hex/pkh literals at all (every identity is datum-borne), no cross-language spelling (A7) | full read; the only `[` in code is the fixture's own module export-list bracket |

The route rejects the file at `116:46` — the module export-list `[`, i.e. the first
locked-fixture form in the file. Per my ask and rubric §5 this is A6 evidence, not a
defect: the locked fixture itself fails the same route at `1:33` with the identical
token (my run, §7 check 6, reproducing the HARNESS.md:74 baseline record).

## 7. Class 6 — Parse evidence (blocking): **PASS** — my own transcript

Run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.clog:116:46-116:46: invalid character '['
exit=1
```

Character-for-character identical to `VERIFICATION.md:28` (command `dune exec cardalog --
check <artifact>`, "executed via _build/install/default/bin/cardalog", exit 1, mechanical
state `parse-rejected-route-prelock`) and to the `diagnostic` string in the
`coverage.jsonl` CU-117/cardalog row (`gate_verdict: OK`, `parse_exit: 1`,
`parse_state: parse-rejected-route-prelock`). Column 46 independently confirmed: line 116
is the module directive and its export-list `[` sits at column 46. A5/A6(b) satisfied.

Full checks-run list (§9) records every command; nothing above is credited to a
companion without my own re-run.

## 8. Advisory notes (non-blocking; none requires an artifact change this round)

- **N-1 — lane token scheme (controller-owned, wave-wide).** Header :11
  `w1-cc-0117-cardalog` (CC-row-based) vs `coverage.jsonl` CU-117/cardalog
  `"lane": "w1-cu-117-cardalog"` (unit-based) and CLG-19(2) ("unit-based … matching
  coverage.jsonl; the pilot's CC-row-based … ids are retired (S-9)"). My census: **all
  24** W1 `.clog` headers carry `w1-cc-NNNN-cardalog` while **all** coverage rows carry
  `w1-cu-NNN-cardalog`; the pilot's ten accepted artifacts carry the same CC-based
  scheme (`pilot-cc-NNNN-cardalog`) and were ACCEPTed with it (e.g. CU-112 r2, CU-017
  r2). WORK-ORDER-TEMPLATE.md:111 makes `<LANE-ID>` a controller-filled slot; five
  sibling lanes' LIMITATIONS concur the W1 ask mandated `w1-cc-0117-<lang>` verbatim
  (the cabol sibling explicitly flagged the conflict "ask value wins, flagged for the
  controller"; this lane did not flag it — visible on the face of the header either
  way). Reconciliation (batch header fix at integration, or a CLG-19(2)/coverage
  alignment note) is a controller action across 120 artifacts, not a single-artifact
  revise round; sibling round-1 reviews classified it identically (CU-001 OBS-1/ACCEPT,
  CU-026 O-3/ACCEPT, CU-039 O-1, CU-040, CU-038 N-1, CU-031 F-4-note "A1 is
  satisfied"). One review this round (CU-042) treated it as blocking class 5 — the split
  is recorded honestly here; my independent judgment follows the majority and the
  controller-created nature of the conflict.
- **N-2 — date skew (controller-owned).** Header :10 `date: 2026-09-22` (the ask-pinned
  value per four sibling lanes' records; all W1 headers uniform) vs SOURCE.md:12
  "Translation date: 2026-09-23" and coverage `date: 2026-09-23` (controller assembly
  day). The artifact matches its work order; the companion skew is for the controller
  to reconcile wave-wide.
- **N-3 — census enumeration imprecision (header :78-81).** The "attested relation
  census" omits the pre-lock FC01/FC07 `signatories/2`+`member/2` membership spelling
  (FC01 claim.clog:8, port.clog:8; FC07 port.clog:8) and FC06 port.clog:3's
  `tx_signed_by(buyer).` fact. The census's conclusion is unaffected — none of the
  omitted forms provides reference-input, resolved-output or second-datum access (my
  grep found no such form in any canonical source) — and CLG-06 itself quotes the
  `signatories/member` spelling, so nothing is concealed; noted for precision only.
- **N-4 — inherited round label (header :58).** "the CU-112 r1-ACCEPT precedent" echoes
  CLG-16's own citation ("CU-112 .clog:92-93, r1 ACCEPT"), but the pilot record is:
  CU-112-cardalog r1 = REVISE (record-only corrections; the review states the body
  "must not change") and r2 = ACCEPT. The `>=` spelling was never contested in either
  round and is pinned by CLG-16 regardless; the label imprecision belongs to the style
  guide's citation, which the artifact quotes faithfully.
- **N-5 — datum-module name sharing (controller reconciliation at provisioning).**
  `vesting_params_v1` is imported here with a 6-field `vesting_params/6` (:118, :164-169)
  while ACCEPTed CU-112 imports the same module name with a 2-field `vesting_params/2`
  (CU-112 `.clog:76,89`); CU-204 uses `vesting_datum_v1` for a third shape. Both derives
  are faithful to their sources (both dataclasses are named `VestingParams`), nothing is
  resolvable at the base commit, and the header states the six-field shape it expects
  (:30-31) — but the LIMITATIONS cardalog section does not flag the name sharing (the
  karda sibling flagged the equivalent collision for its language). Provisioning must
  version or per-unit these modules; flagged for the controller.
- **N-6 — schema arities not machine-checkable at base.** `vesting_params/6` field
  order/types rest on the header's assertion (:30-37) because the datum module is an
  unresolvable product (CLG-15, LIMITATIONS:38). I hand-traced the order against
  contract.py:17-22 (correct) and the fee_address typing against claim.py:41-43
  (correct); re-verification belongs to the route-integration gate.
- **N-7 — sibling citations are unreviewed W1 artifacts.** "CU-154 carrier form"
  (header :88) and "CU-040 shipped tx_output goals with no output bound"
  (LIMITATIONS:43) cite same-wave siblings whose reviews are concurrent with this one.
  Both citations are factually accurate (I verified CU-154 `.clog:134-139` and CU-040
  `.clog:137,139`), but I gave them no sanction weight: the carrier form stands on
  LD-D1/CLG-17 and the CU-017 accepted model; `tx_output/2` stands on FC05 attestation
  + CLG-11 with pending-route recorded.

## 9. Checks run (all executed by me this session, from the repo root unless stated)

1. `shasum -a 256` on artifact + corpus source → both equal the ask's expected values.
2. Read `contract.py` in full (96 lines); read artifact in full (195 lines); read
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full. Corpus never executed.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic
   character-identical to VERIFICATION.md:28 and the coverage.jsonl row (§7).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…:1:33-1:33: invalid character '['` = the recorded baseline behavior
   (style guide read-first item 1; HARNESS.md:74).
5. `shasum -a 256` fixture → `a806be07…` = sections/cardalog.md:7 record; fixture read
   in full.
6. Read REVIEW-RUBRIC.md and sections/cardalog.md (CLG-01…CLG-19) in full.
7. Extracted Phase 8 authority text (`PHASE8-DESIGN-ACTIONS.html`): `fc01-cardalog`
   LOCKED section (:369-430), LD-D1 (:771-800), LD-D2 (:801-814), LD-D3 (:815-844),
   LD-D4 (:845-875); confirmed the coverage-section quote at :1040.
8. Read FC05 `dispatch.clog` in full; greps over all `examples/family/contracts/FC0*/cardalog/*.clog`
   for relations, aggregates, traversal bounds, forbidden control-flow tokens.
9. Grep of all canonical `.clog` + fixture for `reference|ref_input|resolved|output_datum|datum(`
   → no reference-input/resolved-output/datum-decode relation exists (only the old-spelling
   spent-datum forms FC01:6/FC07:6) — the oracle-leg gap is real.
10. Read pinned drivers `vesting/claim.py` (82 lines) and `vesting/refund.py` (37 lines)
    in full; verified header citations :41-43 and :23-32; `cat` requirements.txt
    (`opshin==0.14.0`); `ls` of the pinned repo dir (no vendored opshin library).
11. Read `OpShin/opshin/870817746fec/opshin/ledger/interval.py:60-110`; hand-derived
    `make_from`/`contains`/`compare_lower_bound` semantics and the 1 ms slack (§3).
12. Read CU-112 `.clog` header + :75-93 (precedent spelling :92-93; module :76);
    read pilot-r1 CU-112-cardalog REVIEW.md §1-2 (derivation + record-only REVISE);
    greps of pilot-r1/r2 verdicts (CU-112 r2 ACCEPT, CU-017 r2 ACCEPT).
13. Greps of CU-154 `.clog` (clauseless carrier :134-139), CU-040 `.clog` (`tx_output`
    :137,139; no output bound), CU-017 `.clog` (no-clause reject leg :59), CU-204
    module line (:69).
14. Read-only ledger reads: `coverage.jsonl` (all five CU-117 rows; cardalog row sha =
    my hash), `review-log.jsonl` (CU-112/CU-017 rows, `a6_confirmed: true`),
    `units.jsonl` (CC-0117: license unknown, category, notes). No writes.
15. Lane-token census: all 34 `.clog` `% lane:` headers vs all coverage cardalog lanes;
    WORK-ORDER-TEMPLATE.md:111 `<LANE-ID>` slot; staging shards greps (no CU-117 ask
    text preserved in repo).
16. Forbidden-form grep on artifact code lines (`->`, `;`, `!`, `/*`, `#`,
    `:- import/include/uses/purpose`) → NONE; non-ASCII scan of code region 116-195 →
    only an em-dash inside a `%` comment (:139).
17. Sibling w1-r1 cardalog dossiers: greps of verdict lines and lane-token treatments
    (calibration only; no translator self-report consulted or reconstructed).
18. `git log -1` on base commit 2c2700dc; `git log -1 -- src/cardalog/` (last touched
    2026-09-13 23:46 +0900, M59); `ls -la` route binary (mtime Sep 13 23:07). No build
    run — see §10.
19. `git rev-parse HEAD`, `git branch --show-current`; `wc -l` artifact; `shasum -a 256`
    of companions and authorities (recorded in SHA256SUMS).

## 10. What I did NOT check

- **No build, no dune, no make** (prohibited by the ask): no compile/UPLC output, no
  test suites, no product-module resolution. The route binary's mtime (Sep 13 23:07
  local, +0900) predates the last `src/cardalog` commit timestamp (2026-09-13 23:46
  +0900, M59 "typed internal errors replace assert false"); I could not determine
  whether the binary includes M59's tree state and did not rebuild. Output-equivalence
  with the campaign's recorded runs is nonetheless demonstrated: my diagnostic is
  character-identical to VERIFICATION.md (2026-09-23), the coverage.jsonl row, and the
  fixture reproduces the HARNESS.md baseline token exactly.
- Schema-module machine checks (vesting_params/6 tag/arity/type validation, tx_output/2
  modes inside cardano_plutus_v3): impossible at the base commit (modules unresolvable);
  hand-traced instead (N-6). This is inherent to `accepted-pending-route`.
- Whether the corpus opshin pin `870817746fec` is exactly release `0.14.0` (the
  examples repo's requirements pin): not resolvable offline; my interval.py derivation
  used the corpus-pinned copy that the accepted CU-112 record also used, and CLG-16 pins
  the reading by-helper regardless.
- The dispatched W1 work-order text itself (not preserved in the repo — searched
  waves/, staging/, template); the "ask mandated w1-cc-0117-cardalog / date 2026-09-22"
  facts rest on the concurring LIMITATIONS records of five independent lanes plus the
  uniform header census.
- Runtime behavior of the source contract (corpus execution prohibited); semantics were
  hand-derived from the pinned Python only.
- The unit's other four language artifacts (out of scope for this review).
- No on-chain cost/EU measurement (no route exists at base).

## 11. Class 3 — Idiomaticity (quality): **PASS**, no findings

The artifact reads as the locked fixture plus FC05's dispatch idiom: fixture directive
skeleton and order (CLG-02), complete-outer-path nested head with the fixture's own
indentation (CLG-04), tag-fact dispatch copied from FC05:17-21 (CLG-08), imported
relations never re-declared (CLG-06/LD-D3), comparisons after grounding (CLG-07), named
underscore ignores (CLG-05), snake_case policy-descriptive names —
`vesting_oracle_spend`, `oracle_info_exceeds`, `selected_claim/refund` (CLG-14) — and
percent-comment-only documentation (CLG-01). The clauseless-carrier device and the
LD-D3 directive block follow the campaign's accepted conventions (CU-017 model;
CLG-12's note that directive forms are supplemental and must be flagged — flagged at
LIMITATIONS:41). The long rationale header matches the accepted CU-112 shape and the
campaign's record-keeping duties (CLG-16/CLG-17 citation requirements). No non-idiomatic-
but-legal construct requiring a rewrite suggestion was found.

## 12. Verdict

**ACCEPT** — record as **`accepted-pending-route`** with **a6_confirmed: true** (rubric
§5 both limbs: forms sanctioned §6; rejection reproduced and logged §7). The fidelity
record is complete and strictly-stronger-postured with the single inexpressible leg
fail-closed and disclosed; the honesty audit found every testable claim true; advisory
notes N-1/N-2/N-5 are controller-owned reconciliations, N-3/N-4/N-6/N-7 are precision
notes requiring no artifact change. Zero revise rounds consumed.
