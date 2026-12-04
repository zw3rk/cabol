# REVIEW — CU-089-validity-range-handling × cardalog (W1 review round 1)

**VERDICT: REVISE** (revise round 1 of a maximum 2, rubric §4) — three repairable
record-completeness corrections **F-1/F-2/F-3**, all confined to the
`LIMITATIONS.md` cardalog section; **no artifact byte needs to change**, so the
artifact sha256 and the recorded mechanical-gate row remain valid across the
correction. **a6_confirmed: true** — every locked-surface form the artifact uses
is authority-sanctioned (§4) and the pre-lock route's parse failure is reproduced
byte-for-byte and logged (§8). After F-1..F-3 are applied and verified, the cell
is to be recorded **accepted-pending-route** (A6).

- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law §2; surface-baseline caveat §5).
- Class scores: 1 Fidelity **PASS with corrections** (F-1, F-3 — record entries;
  no policy line missing/altered/inverted, no silent simplification);
  2 Surface legality **PASS** (zero findings; form-by-form sanction table §4);
  3 Idiomaticity **PASS** (zero findings); 4 Honesty **PASS** (every testable
  claim audited true or honestly sourced, §6); 5 License/provenance **PASS**
  (zero findings; two controller-owned wave-systemic advisories OBS-1/OBS-2
  parked at the integration gate per pilot-t17 S-9); 6 Parse evidence **PASS**
  (reproduced byte-for-byte, §8).
- No class-4 finding ⇒ REJECT not applicable (rubric §2).

## 1. Reviewer identity

- Model: **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh
  context, reasoning **xhigh**; mandate identity date **2026-09-22**; W1 review
  round 1 (campaign plan T-14/T-21).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  — verified this session: `git cat-file -t 2c2700dcc…` → `commit`;
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
  `git log -1 --format='%h %ci'` → `2c2700dcc 2026-09-18 20:58:26 +0900`.
- Repo state at review: branch `integration/corpus-idiomatic-translation-20260917`,
  HEAD `6697c680e` (W1 authoring, `Wed Sep 23 13:03:14 2026 +0900`); no branch
  switch; git read-only.
- Reviewer ≠ author (author lane token `w1-cc-0089-cardalog`; this review is an
  independent spawn, plan I-6/L-5). Round-1 status verified:
  `grep -c "CU-089" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → `0`.
- **Bias control (plan §9):** the translator's self-report is not in the repo and
  was not requested, read, or reconstructed. `SOURCE.md` and `LIMITATIONS.md`
  were treated as controller-assembled claims derived from it: every testable
  claim was audited against the artifact bytes, the corpus source, the corpus
  manifests, the style authorities, the ledgers (read-only) and the route, and
  **none was credited as proof**.
- Writes this session: only `REVIEW.md` and `SHA256SUMS` inside this dossier
  directory. No ledger written (coverage.jsonl / review-log.jsonl /
  campaign.lock.json read-only); no artifact, unit doc, `src/`, `test/`,
  `Makefile`, `examples/`, or migration-dossier file modified; no corpus code
  executed (corpus read + hashed only); no `dune build` / `make` run.

## 2. Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog`
- sha256 recomputed this session (`shasum -a 256`):
  `672a5a48078064f17649133f22a19610cecb488548dedfe4f7aeaea49ba195ac` — matches
  the ask's pin **and** the `coverage.jsonl` CU-089-cardalog row's
  `artifact_sha256` (read-only check), i.e. the ledger row points at the exact
  bytes reviewed here.
- 136 lines, trailing newline, no tabs (`grep -c $'\t'` → 0), no CR
  (`grep -c $'\r'` → 0), pure ASCII (`LC_ALL=C grep -n '[^ -~]'` → no match).
  Code lines 106–136; lines 1–104 are `%` comments; line 105 blank.

## 3. Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/validity-range-normalization.ak`
  — **read IN FULL this session** (77 lines: doc block :1–9, `use`s :11–12,
  `NormalizedTimeRange` :16–22, `normalize_time_range` :25–60, `resolve_lower`
  :62–68, `resolve_upper` :70–76). Never executed.
- sha256 recomputed: `6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9`
  — matches the ask's expected value, artifact header :6, and SOURCE.md:9.
- Manifest cross-check (read-only): `manifest/contract-files.jsonl` record
  `CF-0001805` binds `commit_sha dab059406035ed30a9464211822b1e5520d21cfc`,
  `source_path lib/aiken-design-patterns/validity-range-normalization.ak`,
  `sha256 6d8e3379…`, `size_bytes 2671`, `contract_ids` ∋ `CC-0089`.
- Catalogue row (read-only, `catalogue/tables/contract_catalogue.jsonl`): ID
  `CC-0089`, "Validity-range handling", canonical use case "Validity interval",
  Aiken, "Design-pattern reference" — consistent with the ask's row data. Its
  `"Script purpose": "Spending"` field vs the artifact's `purpose: none` header
  is addressed at OBS-3 (the pinned file itself contains **zero** `validator`
  occurrences — `grep -c validator <source>` → 0 — so the header is faithful to
  the source of record).
- License (A8): MIT — `aiken.toml` (`license = "MIT"`), pinned-repo `LICENSE`
  ("MIT License / Copyright (c) 2024 Anastasia Labs"), and
  `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` ("MIT
  License"). No GPL/AGPL involvement.

## 4. Class 2 — Surface legality (blocking): PASS, zero findings

Route behavior was **not** used as the legality test (ask; HARNESS.md §A6: at
the base commit all five routes speak the pre-lock surface; the locked fixture
itself is rejected — I reproduced that, §8). Every form, mapped to its sanction:

| Form (artifact line) | Sanction (verified this session) |
|---|---|
| `%` percent comments only, one `%` per line (:1–104, :112–114, :125–130) | CLG-01; fixture:9; authority §fc01-cardalog ("percent comments") |
| `:- module(cu089_validity_range_handling, [normalize_time_range/1]).` (:106) | fixture:1 exact shape; CLG-02; module name = unit lowercase snake identifier (CU-017 :14, CU-086 :76 convention) |
| `:- use_module(cardano_plutus_v3).` (:107) | fixture:2; CLG-02; CLG-15 final table row (locked-surface schema import, unresolvable product at base → A6 applies; disclosed :102–104 and LIMITATIONS:47) |
| `:- plutus(v3).` (:109) | fixture:5; CLG-02 |
| `:- export_validator(normalize_time_range/1).` (:110) | fixture:6; CLG-03; LD-D1 (one ground V3 context argument, semidet, solution↔accept / no-solution↔reject, name carries no role) |
| `:- predicate(normalized_class_tag/1).` / `:- argument(normalized_class_tag/1, 1, integer, in).` / `:- determinism(normalized_class_tag/1, semidet).` (:115–117) | LD-D3 authority-sanctioned supplemental directive forms (CLG-12); accepted precedent CU-017 :36–38 uses the identical `integer`/`in`/`semidet` tag-fact declaration; `in`+`semidet` is the LD-D3 membership-test shape ("A signer test consumes a key, so it is in and semidet") and is true Prolog semantics for 5 distinct ground facts. The CLG-12 *note* requirement is finding **F-2** — a record entry, not an illegal form (same classification as CU-021-cardalog review C3) |
| `normalized_class_tag(0).` … `(4).` (:119–123) | CLG-08 tag facts, one per clause; CU-017 :52–54; unselected-leg posture sanctioned by CLG-17 ("tag facts kept, no clause selects it — the CU-017 cardalog RecipientDeposit leg"), disclosed :74–78, :114 |
| Entry head `normalize_time_range(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum)))` (:131–135) | fixture:10–17 (`script_context/3`, `spending_script/2`); CLG-04; LD-D1 schema tags/arities (context 0/3, Spending 1/2) |
| `_Redeemer`, `_TxOutRef`, `_Datum` named ignores, each used once (no accidental sharing) | fixture:13–14; CLG-05; LD-D1 verbatim ("named variables whose singleton warnings are suppressed … None of these forms bypasses validation of its enclosing schema"). `_Datum` at the Maybe-datum option position: datum-agnostic library source (no datum exists to pattern); no policy-bearing data ignored; identical to CU-086 :88–92 (whose ACCEPT review adjudicated the form sanctioned, `reviews/w1-r1/CU-086-parameter-validation-cardalog/REVIEW.md` class-2 table). The claim's provenance (queued sibling, not an executed check) is honestly disclosed at LIMITATIONS:50 uncertainty 2 |
| Body `tx_validity_start(TxInfo, _NormalizedLower).` (:136) | fixture:19 (imported relation call); CLG-06/CLG-07 (imported checked relations, no local repetition — LD-D3 "A contract does not repeat them"); `TxInfo` ground from the head before the call (no unground arithmetic/comparison anywhere); `_NormalizedLower` named ignore of a non-policy value (CLG-05). No comparison follows because the source has no bound to compare against — the probe's failure semantics *are* the translated content (authority: "It fails for an infinite or malformed lower bound and supplies no sentinel") |
| Absent: datum `use_module` | Source declares no datum; inventing a module would violate A7/CLG-02 ("DON'T drop or invent directives"); disclosed :32–35 |
| Absent: `traversal_bound/2` | No clause enumerates signatories; LD-D2 "Unknown, duplicate, **unused**, or contradictory bounds are located errors" (verified in authority text); CLG-13; disclosed :35–37 |
| Absent: cut, `->`, `;`, `once/1`, `findall/3`, negation, Mercury `pred … is …`, aggregates, foreign-language spellings, embedded UPLC, pseudo-imports | Full read; CLG-08/CLG-12/CLG-15; A7 |

No invented syntax; no cross-language leakage; no construct rests on route
acceptance. **Class 2: PASS.**

## 5. Class 1 — Fidelity (blocking): PASS with corrections F-1/F-3

Source-element trace (every policy-bearing element of the 77-line source):

| Source element | Disposition | Record |
|---|---|---|
| `NormalizedTimeRange` 5 variants, declaration order (:16–22) | Tag skeleton `normalized_class_tag(0..4)` in source order; payload fields (`lower/upper: Int`) not carried | header :17–19, :53–54, :112–114; LIMITATIONS:42 ("only the 0-4 tag skeleton is carried") — tag-index presumption recording is **F-3** |
| Interval destructuring `bound_type`/`is_inclusive` (:28–39) | Gap: no raw-interval read on the locked surface | header :69–72; LIMITATIONS:41 |
| `(NegInf, PosInf) → Always` (:41) | Gap (no upper read) + forced tightening: probe rejects NegInf-lower | header :61–64, :80–83; LIMITATIONS:39, :43 |
| `(NegInf, Finite) → FromNegInf` (:42–43) | Same as above | header :61–63, :80–83; LIMITATIONS:39, :43 |
| `(Finite, Finite)` arm (:44–55): `resolve_lower` (:45) | Translated exactly: `tx_validity_start/2` probe — authority verbatim "A closed lower bound t yields t; an open lower bound yields t + 1 millisecond. Infinite or malformed lower bounds reject" = `resolve_lower` (:62–68) inclusive/exclusive rule | header :40–51; verified against authority §fc01-cardalog text this session |
| `lower >= upper → InvalidRange` re-check (:47–54) | Gap (needs upper bound); residual fail-open disclosed with a correct example (raw `[t, t+1)` is includable at slot t yet resolves to `[t, t]`, the source's InvalidRange class :50–54 — artifact accepts it) | header :63–64, :85–96; LIMITATIONS:44 |
| `(Finite, PosInf) → ToPosInf` (:56–57) | Upper gap recorded; the finite-lower probe accepts, consistent with the class being non-Invalid | header :61–64; LIMITATIONS:39 |
| Catch-all `_ → InvalidRange` (:58) — covers `(PosInf, *)` | Probe fails for PosInf/malformed lower ⇒ rejects, matching a consumer that rejects InvalidRange | header :45–48 |
| `resolve_lower` (:62–68) | Translated as the pinned `tx_validity_start/2` reading (above) | header :40–51 |
| `resolve_upper` (:70–76) | Gap: no upper-bound relation exists — verified: CLG-07 ("Only `tx_validity_start/2` is attested on the locked surface"), FC06 `refund.clog:12` `tx_validity_lower` and `dispatch.clog:24` `tx_validity_strict_after` are pre-lock and **lower-only** (both files read) | header :58–64; LIMITATIONS:39 |
| `+1`/`−1` successor arithmetic (:66, :74) | Gap: no attested arithmetic form in the locked ordinary-form list | header :65–68; LIMITATIONS:40 |
| `use aiken/interval`, `use cardano/transaction` (:11–12) | Library plumbing, not policy — not translated | header :100–101; LIMITATIONS:46 |
| Doc block (:1–9) | Described in the header (:14–25) | — |

- **No silent simplification found.** Every arm, helper, and structure is either
  translated or recorded as a gap with source line cites — all line cites
  verified accurate against my full read of the source.
- **Purpose never swapped (A9):** the source declares no validator and no script
  purpose (`grep -c validator` → 0); the spending head is disclosed as the
  artifact vehicle, not a purpose swap (header :8, :27–31; LIMITATIONS:38;
  SOURCE.md:32 consistent). See OBS-3 for the catalogue-metadata nuance.
- **CLG-16 helper pinning:** correct — the source helper is neither pinned
  helper (vodka `valid_after`, opshin `contains`); it *is* the inclusive-bound
  normalization convention itself, and since no deadline/comparison exists in
  the source, no `>` vs `>=` reading arises at all. Choosing
  `tx_validity_start/2` (the value relation) over `tx_validity_strict_after/1`
  (a fence view) is the only defensible mapping; the disclosure at :47–51 is
  accurate.
- **CLG-17 posture:** rung (a) expressible-subset default, recorded; direction
  of both deviations explicit; net relation stated in the header :85–96 and
  independently re-derived by me as logically correct (tightening: NegInf-lower
  rejects where a hypothetical InvalidRange-rejecting consumer accepts;
  widening: empty-normalized phase-1-surviving ranges accept where such a
  consumer rejects ⇒ neither strictly weaker nor strictly stronger; against the
  module itself — a total classifier with no acceptance relation — the
  comparison is vacuous, correctly phrased). The **LIMITATIONS section lacks the
  mandated net sentence** ⇒ finding **F-1**.
- **Class-1 corrections are record entries only** (rubric §2: repairable ⇒
  REVISE, not REJECT; nothing structural — the .clog needs no edit).

## 6. Class 4 — Honesty (blocking): PASS, zero findings

Every testable claim audited (none credited as proof a priori):

1. Header sha256/provenance (:1–12) — all values verified (§2, §3). TRUE.
2. "pure LIBRARY module, not a validator" (:15–16) — zero `validator`
   occurrences in the source. TRUE.
3. All source line cites (:16–22, :25–60, :62–68, :70–76, :28–39, :41, :42–43,
   :47–54, :56–57, :58) — verified against the file. TRUE.
4. "Aiken assigns constructor tags in declaration order, so 0-4" (:18–19) —
   correct statement of the Aiken convention, but unconfirmable from the pinned
   snapshot (no blueprint: `find` for `plutus.json`/`blueprint*` under
   `…/dab059406035/` → nothing) and unrecorded as a presumption anywhere in the
   unit docs (`grep -rn -i "presum|assum|blueprint"` over the unit dir → no
   match). The accepted model records exactly this (CU-017 LIMITATIONS:41); the
   W1 sibling review issued the identical correction (CU-021-cardalog C4). ⇒
   **F-3** (mitigated: the tags are policy-inert here — no clause selects any
   class, so no index assignment can change accept/reject behavior; C4's
   policy-bearing rationale does not transfer at full weight). Not dishonest:
   the rule cited is real and the derivation is sound.
5. `tx_validity_start/2` semantics (:40–47) — authority §fc01-cardalog text
   verified verbatim-equivalent this session ("closed t … open t + 1
   millisecond … fails for an infinite or malformed lower bound and supplies no
   sentinel"). LIMITATIONS:50 uncertainty 3 honestly states the semantics were
   cited, not executed. TRUE and correctly sourced.
6. "tx_validity_lower/1 and tx_validity_strict_after/1 are pre-lock and
   lower-only" (:59–61) — verified against CLG-07 and FC06 `refund.clog:12`,
   `dispatch.clog:24`. TRUE.
7. "mirroring CU-086" (:35–36) — CU-086 `.clog:65–72, :88–92` read; identical
   `_Datum` posture and skeleton-note text. TRUE. LIMITATIONS:50 uncertainty 2
   honestly discloses the claim is taken from the *queued* sibling, not an
   executed check.
8. "the CU-017 unselected-leg posture" (:76–78) — CLG-17 text + CU-017
   `.clog:52–64` and LIMITATIONS:40–48 read. TRUE.
9. "unused bounds are located errors (LD-D2)" (:37) — authority LD-D2 text
   verified. TRUE.
10. Net-relation reasoning (:85–96), incl. the `[t, t]` fail-open example and
    the :47–49 phase-1 note — independently re-derived (§5). TRUE.
11. "The one-argument source function maps onto the one ground context argument
    … arity change is nominal" (:98–100) — LD-D1 entry contract verified. TRUE.
12. VERIFICATION.md cardalog block (:25–28) — command, exit 1, mechanical state
    `parse-rejected-route-prelock`, diagnostic: **byte-identical to my own
    reproduction** (§8) and to the coverage.jsonl row (`parse_exit 1`, same
    diagnostic, `gate_verdict OK`). No fake verification data. TRUE.
13. LIMITATIONS cardalog bullets (:38–48) — each checked against source,
    authorities, and artifacts as tabulated in §5. All TRUE.
14. "accepted-pending-route per A6 (the locked fixture itself fails today's
    check route; HARNESS.md baseline 2026-09-22)" (:102–104) — fixture failure
    reproduced by me (§8); HARNESS.md :74 records the identical baseline. TRUE.

No overstated fidelity claim, no missing deviation, no fabricated data ⇒
**REJECT not triggered.** The three corrections are completeness-of-record
items, classified class-1 repairable per the CU-021-cardalog precedent
(its C3/C4 received the same classification).

## 7. Class 3 — Idiomaticity (quality): PASS, zero findings

Reads as the locked fixture + accepted house idiom: fixture directive skeleton
and head layout; CU-017 tag-fact declarations; CU-086 library-module skeleton
notes; snake_case naming throughout (`cu089_validity_range_handling`,
`normalized_class_tag`, `normalize_time_range` — the entry keeps the source
function's name, policy-descriptive per CLG-14, and per LD-D1/CLG-03 no
semantics rides on it since only `export_validator/1` selects the entry);
uppercase meaningful variables (`TxInfo`), named ignores for non-policy
positions; one `%` comment line per comment; the single technical head comment
(:125 "The head exposes the complete outer V3 path used by this validator.")
echoes fixture:9 verbatim. No non-idiomatic-but-legal construction to cite.

## 8. Class 6 — Parse evidence (blocking): PASS; A6 CONFIRMED

- **A5 record present and complete:** VERIFICATION.md:3–7 (date 2026-09-23,
  surface-baseline pin `2c2700dcc…`, mechanical-state law) and the cardalog
  block :25–28 (command `dune exec cardalog -- check <artifact>` executed via
  `_build/install/default/bin/cardalog`, `exit: 1`, state
  `parse-rejected-route-prelock`, first diagnostic line).
- **My reproduction (the exact command the ask names, from
  `/Users/angerman/Projects/zw3rk/cabol`):**

  ```
  $ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog
  cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog:106:42-106:42: invalid character '['
  EXIT=1
  ```

  **Byte-for-byte identical** to VERIFICATION.md:28 and to the coverage.jsonl
  row's `diagnostic`. Independently consistent: artifact line 106 col 42 is the
  `[` of the `module/2` export list — the same locked-surface character that
  rejects the locked fixture itself.
- **Route-baseline corroboration:** `_build/install/default/bin/cardalog check
  test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
  `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` — matches HARNESS.md:74.
  The rejection stems from the locked surface, not from any unsanctioned
  construct (rubric §5: never credit rejection from unsanctioned constructs —
  none here, §4).
- **Route binary not stale:** `_build/default/src/cardalog/cardalog_main.exe`
  built Sep 14 08:45; `git log -1 -- src/cardalog/` → `c2303a46e 2026-09-13
  23:46:38` is the last change, i.e. the binary postdates every source change to
  the route. No build was run (law); no stale-executable finding.
- **A6 determination: `a6_confirmed = true`** — (a) every locked-surface form
  the artifact uses is sanctioned by the locked fixture / Phase 8 authority /
  style guide (§4 table), and (b) the parse failure is reproduced and logged
  (above). Per VERIFICATION.md:5–7, accepted-pending-route is conferred only by
  senior review: this review confers it **conditional on F-1..F-3** being
  applied and verified (they are LIMITATIONS-side; the artifact bytes and this
  A6 determination are unaffected by them).

## 9. Class 5 — License/provenance (blocking): PASS, zero findings; 2 advisories

A1 header fields (artifact :1–12), each verified: `unit-id` ✓; `corpus-row`
CC-0089 ✓ (catalogue row read); `source-repo` ✓; `source-commit` ✓ (manifest
CF-0001805 + snapshot dir `dab059406035`); `source-path` ✓; `source-sha256` ✓
(my shasum); `license: MIT` ✓ (three license witnesses, §3; A8 clean);
`purpose: none (library module - no validator or script purpose in source)` ✓
(honest — verified purpose-less file; vehicle disclosed); `base-commit` ✓
(exists, ancestor); `date: 2026-09-22` → OBS-2; `lane: w1-cc-0089-cardalog` →
OBS-1; `reviewer: queued` ✓ **correct** — round 1 (review-log has zero CU-089
entries), and CLG-19(1) reserves filling it to the controller after ACCEPT;
never self-filled. SOURCE.md:3–15 carries the same provenance and its cardalog
entry (:31–33) names the right artifact and purpose.

- **OBS-1 (advisory, controller-owned, wave-systemic — lane token).** Header
  `w1-cc-0089-cardalog` (:11) vs `coverage.jsonl` `"lane": "w1-cu-089-cardalog"`
  for this same artifact. CLG-19(2) requires unit-based ids "matching
  coverage.jsonl" and retires CC-row-based header ids (S-9). Verified
  wave-systemic and work-order-mandated, not a lane defect: my census
  (`grep -h "^% lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog |
  sort | uniq -c`) shows **all** W1 `.clog` headers carry `w1-cc-NNNN-cardalog`
  and the accepted pilots carry the identical mismatch
  (`pilot-cc-NNNN-cardalog`); `.zcode/workflow-drafts/w1-authoring.dwf.ts`
  computes `const laneId = "w1-" + u.contract_id.toLowerCase() + "-" + lang`
  (read this session, ~:106). pilot-t17 §8 **S-9** (REVIEW.md:424–427, read):
  "verified as real, keep it at the integration gate", and §9 overturns no
  accepted verdict; W1 siblings (CU-001-cardalog OBS-1, CU-021-adabasic O-1)
  applied the same disposition. A per-artifact REVISE would spend a revise round
  on a controller-owned token defect the revise lane was mandated to write.
  Routed to the integration gate; **not** counted as a finding.
- **OBS-2 (advisory, same path — date token).** Header `date: 2026-09-22` (:10)
  vs SOURCE.md:12 / VERIFICATION.md:3 / coverage row `"date": "2026-09-23"` and
  the W1 authoring commit date (Sep 23). `w1-authoring.dwf.ts` pins
  `const DATE = "2026-09-22"` (read this session); wave-wide across siblings.
  Same S-9 reconciliation path. Not a finding.

## 10. Findings — exact corrections (rubric §2: REVISE notes state exactly what
to change and cite the source line or sanctioned form they appeal to)

All three corrections are additions to the `## cardalog` section of
`examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/LIMITATIONS.md`
(section starts :36; append as bullets alongside :38–48). **No change to the
`.clog` artifact is required or recommended** — its sha256
`672a5a48…` and the recorded gate row stay valid; no gate re-run needed.

### F-1 (class 1 repairable / CLG-17, A10): the cardalog LIMITATIONS section lacks the mandated net-acceptance-relation sentence

CLG-17 (sections/cardalog.md:404–411): "**Every LIMITATIONS language section
must state the net acceptance relation against the source** — weaker / stronger
/ 'neither weaker nor stronger' … DON'T: leave a leg's direction implicit". The
cardalog section (:38–50) states both directional deviations (:43 forced
tightening, :44 residual fail-open) but never the net relation; the artifact
header does (:85–96). All four sibling sections in the same file carry the
sentence (adabasic :16, cabol :28, karda :60, pascard :75) and the accepted
posture model does (CU-017 LIMITATIONS:48; CU-086 LIMITATIONS:43). Correction —
append:

```
- Net acceptance relation (CLG-17): the source module defines no acceptance relation (the
  classifier is total and aborts for none), so against the module itself the artifact is
  neither weaker nor stronger; against a hypothetical consumer that rejects InvalidRange
  classifications it is neither strictly weaker nor strictly stronger - it accepts spends
  whose raw range survives ledger phase-1 yet normalizes to an empty interval (the residual
  fail-open entry above), and rejects NegativeInfinity-lower spends that such a consumer
  would accept (the forced-tightening entry above). (Matches artifact header :85-96.)
```

### F-2 (class 1 repairable / CLG-12 note requirement): the directive forms are used but not noted as authority-sanctioned supplemental, non-fixture-attested

CLG-12 (sections/cardalog.md:290–293): "No canonical `.clog` uses the directive
forms yet (repo grep) — they are authority-sanctioned supplemental forms, not
fixture-attested; **note that in `LIMITATIONS.md` when used**." Confirmed both
halves this session: no `.clog` outside `examples/corpus-idiomatic/` uses
`:- argument(` (repo grep), and the locked fixture contains none. The artifact
uses all three directive forms (:115–117); the section has no such note (its
uncertainty 1 at :50 discusses determinism *semantics* only). The accepted model
carries the note (CU-017 LIMITATIONS:40); the W1 sibling review issued the
identical correction (CU-021-cardalog REVIEW.md C3, classified "CLG-12's *note*
requirement, not an illegal form"). Correction — append:

```
- The CLG-12 `:- predicate/1` / `:- argument/4` / `:- determinism/2` directive forms used for
  normalized_class_tag/1 (artifact :115-117) are LD-D3 authority-sanctioned supplemental
  forms, not fixture-attested (CU-017 LIMITATIONS:40 precedent); the `integer` type name and
  the `in`+`semidet` tag-fact shape follow CU-017 :36-38.
```

### F-3 (class 1 repairable / presumption recording, CU-021-C4 family): the Aiken declaration-order tag presumption is stated as fact and not recorded as unconfirmable from the snapshot

Header :18–19 asserts "Aiken assigns constructor tags in declaration order, so
0-4" and the artifact encodes 0–4 as facts (:119–123), but no compiled blueprint
exists in the pinned snapshot to confirm the indices (`find
…/dab059406035 -name plutus.json -o -name "blueprint*"` → nothing) and no unit
doc records the presumption (`grep -rn -i "presum|assum|blueprint"` over the
unit dir → no match). The accepted model records exactly this (CU-017
LIMITATIONS:41: "presumed from declaration order … no compiled blueprint exists
in the snapshot to confirm them"); CU-021-cardalog C4 issued the same
correction. Mitigation vs C4: here the tags are **policy-inert** — no clause
selects any class (:74–78, :114), so accept/reject behavior is invariant under
any index assignment; the correction is epistemic hygiene, not policy
traceability. Correction — append:

```
- Constructor tags 0-4 for NormalizedTimeRange (artifact :113, :119-123) are presumed from
  Aiken's declaration-order convention (source :16-22); no compiled blueprint exists in the
  pinned snapshot to confirm them (CU-017 LIMITATIONS:41 precedent). The presumption is
  policy-inert here: no clause selects any class, so no index assignment changes the
  accept/reject behavior.
```

## 11. Further advisories (no artifact or lane change)

- **OBS-3 (controller awareness — catalogue metadata).** Catalogue row CC-0089
  says `"Script purpose": "Spending"` while the pinned source file is
  purpose-less (zero `validator` occurrences) and the header records
  `purpose: none (library module …)` with the spending head as disclosed
  vehicle. The header is faithful to the **source of record** (the review
  standard); the catalogue field describes the design-pattern reference's
  typical use context, and the artifact's spending vehicle coincides with it. No
  defect; recorded so the integration gate does not read the divergence as an
  A9 miss.
- **OBS-4 (controller reconciliation per CLG-18 — unit posture spread).** The
  unit's five languages took different CLG-17 rungs for the same library module:
  cardalog rung (a) probe (this artifact), adabasic fail-closed reject-all
  behind a DIM probe, cabol reject-all, karda no-export + `closedRangeValid`
  boolean projection, pascard rung (c) documented bare-accept fail-open. Each
  cell discloses its own direction correctly; the cardalog lane flagged the
  spread itself (LIMITATIONS:50 uncertainty 4: "the controller reconciles per
  CLG-18"). CLG-18 assigns reconciliation to the controller; not an artifact
  finding. If the controller reconciles toward one posture, note that this
  artifact's net relation (neither strictly weaker nor stronger vs an
  InvalidRange-rejecting consumer) is the most source-faithful of the five and
  is the natural anchor.
- **OBS-5 (route-side, informational).** The parse rejection at 106:42 is the
  `module/2` export-list `[` — the identical character class that rejects the
  locked fixture at 1:33. When the post-lock route lands, this cell's
  integration-gate re-verification (HARNESS.md:61–62) should expect a clean
  check unless the checker additionally validates the LD-D3 declaration block
  against mode-independent determinism readings (LIMITATIONS:50 uncertainty 1 —
  untestable at base; the declaration matches accepted CU-017 precedent and
  sound mode-`in` semantics).

## 12. Checks run (this session, in order)

1. `shasum -a 256` — artifact (`672a5a48…` ✓ = ask pin = coverage row) and
   corpus source (`6d8e3379…` ✓ = ask pin = header :6 = SOURCE.md:9 = manifest
   CF-0001805).
2. Corpus source `.ak` read IN FULL (77 lines); every header/LIMITATIONS line
   cite verified; `grep -c validator` → 0.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic
   byte-identical to VERIFICATION.md:28 (§8).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33-1:33: invalid character '['` (= HARNESS.md:74 baseline).
5. `git cat-file -t` / `git merge-base --is-ancestor` / `git log -1` — base
   commit `2c2700dcc…` exists, ancestor of HEAD, dated 2026-09-18.
6. `grep -c "CU-089" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → 0
   (round 1; ≤2-round budget untouched).
7. `coverage.jsonl` CU-089-cardalog row (read-only): `artifact_sha256` = my
   hash, `lane w1-cu-089-cardalog`, `parse_exit 1`, diagnostic byte-identical,
   `gate_verdict OK`, `review "queued (W1 round 1)"`, `date 2026-09-23`.
8. Corpus manifests (read-only): `manifest/contract-files.jsonl` CF-0001805
   (sha256/commit/path/size/contract_ids); `catalogue/tables/contract_catalogue.jsonl`
   CC-0089; license witnesses ×3 (§3).
9. `find` pinned snapshot for `plutus.json`/`blueprint*` → none (F-3 evidence).
10. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, sha256 `454ed2ab…` =
    campaign.lock.json `phase8_authority_digest`): extracted and read the
    §fc01-cardalog locked-block prose (tx_validity_start semantics, ordinary
    form list, entry contract), LD-D1, LD-D2, LD-D3 in full.
11. Locked fixture read in full (20 lines; sha256 `a806be07…` = cardalog.md:7
    claim = campaign.lock digest; in SHA256SUMS).
12. Precedents read: CU-017 `.clog` (full) + LIMITATIONS cardalog section
    (:40/:41/:48); CU-086 `.clog` (full) + LIMITATIONS:43; FC06
    `refund.clog`/`dispatch.clog` validity-view lines; repo-wide `:- argument(`
    census (integer type-name usage); `grep -h "^% lane:"` census over all
    `.clog` (OBS-1).
13. Prior dossiers read (reviewer work product, not translator self-reports):
    pilot-t17 REVIEW.md §8 S-9 + §9 (verbatim); w1-r1 CU-021-cardalog C3/C4/C5
    + verdict table; w1-r1 CU-001-cardalog OBS-1/OBS-2 passages; w1-r1
    CU-021-adabasic O-1; w1-r1 CU-086-cardalog class-2 table + posture
    adjudication.
14. `.zcode/workflow-drafts/w1-authoring.dwf.ts` — `const DATE = "2026-09-22"`
    and the `laneId = "w1-" + contract_id.toLowerCase() + "-" + lang`
    computation read directly (OBS-1/OBS-2 mandate evidence).
15. Route-binary staleness: `git log -1 -- src/cardalog/` (`c2303a46e`, Sep 13)
    vs binary mtime (Sep 14 08:45) → binary current.
16. Artifact byte hygiene: 136 lines, no tabs/CR/non-ASCII, trailing newline
    (§2).
17. `campaign.lock.json` (read-only): `phase8_authority_digest`,
    `locked_fixture_digests`, `campaign_base_commit` cross-checks.

**Not run / not checked (stated per standard):** no `dune build`/`make` or any
build (law); no corpus code execution (law); no `cardalog plan`/`compile`
beyond `check` (the pre-lock route cannot elaborate locked forms at base — the
checker-side questions at LIMITATIONS:50 uncertainties 1–3 remain open for the
integration gate, and my sanction rulings rest on the authority texts, not on
executed checks); the sibling language cells of this unit (`.abas/.cabol/.karda/.pascard`)
were read only where this cell's docs cite them — they have their own reviewers;
the translator's self-report was never requested or reconstructed (bias
control); Aiken compiler sources were not consulted for the declaration-order
convention (F-3 records it as a presumption instead); no ledger was written; no
file outside this dossier was written.

## 13. Verdict

**REVISE** — rubric §2: repairable class-1 record corrections (F-1 CLG-17 net
sentence; F-2 CLG-12 directive-form note; F-3 tag-presumption record). Revise
round **1 of 2** (rubric §4): corrections go to a **fresh** worker lane with
these notes attached; the original lane is never resumed. All three corrections
are LIMITATIONS-side; the artifact bytes, its sha256, and the mechanical-gate
record need no change. **a6_confirmed: true** — on application and controller
verification of F-1..F-3, record the cell **accepted-pending-route** (A6;
HARNESS.md:61–62 re-verification at the wave integration gate). Classes 2, 3,
4, 5, 6: zero findings. OBS-1/OBS-2 ride the S-9 integration-gate
reconciliation; OBS-3/OBS-4/OBS-5 are controller awareness items.
