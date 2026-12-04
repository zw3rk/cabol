# Senior review (W1 round 2, FINAL) — CU-211-pebble-linear-vesting × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Both round-1 blocking corrections
(C-1 lane token, C-2 date token) are applied **exactly**: the revised bytes
differ from the round-1 pinned bytes in precisely two comment tokens
(artifact:10, artifact:11), nothing else. Re-scoring the six classes on the
revised artifact yields zero findings: the policy-bearing body (:14-124) is
byte-identical to the bytes round 1 scored PASS in classes 1, 2, 3, 4 and 6,
the corrected header values now agree with the campaign's own records
(coverage.jsonl re-stamp verified), and the pre-lock route rejection is
reproduced by me byte-identical to the logged diagnostic. Controller records
**accepted-pending-route** (a6_confirmed + route rejects per the ask's verdict
law); the row re-verifies at the wave integration gate.

The one-sentence case: Pebble's `LinearVesting` continuous-vesting state machine
loses its amount/entitlement/continuation core to the locked Karda surface
(KRD-15(4)-(6)); the artifact renders the two expressible legs as
fixture-verbatim `require` guards, fails closed with the authority-sanctioned
`0b` atom under a correctly derived KRD-17(b) posture, records every dropped leg
with source-line citations that all resolve, and now — after the round-1
corrections — carries a fully accurate A1 header.

---

## 0. Reviewer identity, mandate, and write scope

- Reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`,
  the session model), **fresh context** — interim review provider per the user's
  2026-09-23 directive while the qwen3.8-max quota is exhausted (resets
  2026-10-04 16:00 UTC). Reviewer date **2026-09-22** per the ask-pinned
  identity; the host clock during this session read 2026-09-24 — recorded
  honestly, the pinned identity governs the dossier. Reviewer is not the author
  (plan I-6, L-5); the round-1 reviewer was qwen3.8-max (review-log.jsonl row,
  §4 below) — provenance stated correctly, never conflated.
- Round: **W1 RE-REVIEW round 2 (campaign T-21/L-5, FINAL revise round)** after
  controller-applied revise-round-1 corrections (commit `fccd5ef18` "corpus-idiomatic:
  W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates
  re-run").
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` —
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; branch
  `integration/corpus-idiomatic-translation-20260917`, not switched.
- Writes this session: **only** this dossier directory
  (`…/reviews/w1-r2/CU-211-pebble-linear-vesting-karda/`): `REVIEW.md` and
  `SHA256SUMS`. No file under `examples/corpus-idiomatic/`, `src/`, `test/`,
  `Makefile`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any
  locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/` was modified.
  No `dune build`, no `make`. The corpus source was read and hashed, never
  executed. No campaign ledger byte was created, modified, or staged.
- **Ledger-read disclosure:** the ask's hard law "never touch any campaign
  ledger" is applied as "never write". I performed read-only `grep` lookups of
  `coverage.jsonl`, `review-log.jsonl`, and `catalogue-map.jsonl`
  (`corpus-idiomatic/cardano-2026-08-29/`), because round-1's C-1/C-2
  corrections are defined BY the campaign's lane/date records and A11 requires
  the post-revise re-stamp — auditing the corrections against reality is not
  possible without reading them. Same interpretation round 1 disclosed (its §0)
  and the w1-r2 sibling karda dossiers (CU-089 §0). No ledger byte changed.
- **Bias control (plan §9):** the translator's self-report is not in the repo;
  not requested, not reconstructed. `SOURCE.md` / `LIMITATIONS.md` /
  `VERIFICATION.md` are controller-assembled claims — every testable statement
  was re-tested this session (§4) and none is credited as proof.

Materials read in full this session: the revised artifact (124 lines), the
corpus source `index.pebble` (105 lines), `SOURCE.md` (46 lines),
`LIMITATIONS.md` (78 lines), `VERIFICATION.md` (43 lines), the round-1 dossier
`reviews/w1-r1/CU-211-pebble-linear-vesting-karda/REVIEW.md` (392 lines) +
`SHA256SUMS`, `REVIEW-RUBRIC.md`, `sections/karda.md` (KRD-01…KRD-19 +
verification note + v1.1 additions), the locked fixture (16 lines), plan §8
A1–A12, `WORK-ORDER-TEMPLATE.md` §7 (:91-125), HARNESS.md §Baseline route
evidence (:64-79). Phase 8 authority regions extracted with `sed`:
441-443, 893-902, 936-941, 947-953, 969-971, 977-981, 1267-1269.

## 1. Round-1 corrections — verified FIRST, applied exactly

Round 1 (REVISE) prescribed exactly two single-token comment edits and stated
the expected postcondition: "the file stays 124 lines, line 1 remains `/`, no
policy byte changes". Verification chain, each step run this session:

1. **Round-1 pinned bytes recovered:** `git show
   6697c680e:examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.karda
   | shasum -a 256` → `bb00ba71d4801465eea614a5a098bccf773d7100ec58a848d0fb9b3c5aad0d4d`
   = the exact artifact hash pinned in the round-1 dossier (§8 check 1) and its
   `SHA256SUMS` line 1. The reviewed round-1 bytes are therefore the committed
   authoring bytes, and my diff base is authentic.
2. **Diff:** `git show 6697c680e:…karda | diff - <worktree artifact>` → the
   only hunk is `10,11c10,11`:
   - `/ date: 2026-09-22` → `/ date: 2026-09-23` — **C-2 applied exactly** as
     prescribed ("Correction: replace with `/ date: 2026-09-23`").
   - `/ lane: w1-cc-0211-karda` → `/ lane: w1-cu-211-karda` — **C-1 applied
     exactly** as prescribed ("Correction: replace with `/ lane:
     w1-cu-211-karda`").
   Nothing else differs. `wc -l` = 124 before and after; lines 1-9 and 12-124
   byte-identical; zero policy bytes touched — matching the round-1 postcondition.
3. **Corrected values confirmed against the campaign's records (read-only
   ledger greps, disclosed §0):**
   - `coverage.jsonl` CU-211 karda row (re-stamped post-revise, A11): `"lane":
     "w1-cu-211-karda"`, `"date": "2026-09-23"`, `"artifact_sha256":
     "1b28e931cf9f1c828c99d4a7c909e82132758f12a0643f2992b9242b9fa38309"`
     (the revised bytes = my `shasum`, = the ask's pin), `"parse_exit": 1`,
     `"parse_state": "parse-rejected-route-prelock"`, diagnostic identical to
     VERIFICATION.md:35, `"revision": "w1-r1-revise (2026-09-23)"`, `"review":
     "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"`.
     This closes round-1's C-1 reliance note: the replacement lane id equals the
     campaign's lane record, not merely sibling censuses.
   - `SOURCE.md:12` "Translation date: 2026-09-23" — agrees with the corrected
     C-2 value.
4. **Gate re-run on the corrected bytes (round-1's controller obligation):**
   `VERIFICATION.md:3` now reads "date: 2026-09-23 (regenerated after W1 revise
   round 1)"; the karda section (:30-35) records exit 1,
   `parse-rejected-route-prelock`, and the same line-1 diagnostic — and I
   reproduced it byte-identically on the corrected bytes (§5). A11 satisfied.
5. **Companion diffs (round-1 commit → worktree):** `SOURCE.md` identical;
   `VERIFICATION.md` changed only in the date stamp and the *cardalog*
   diagnostic line (:120→:127, the cardalog sibling's own revise — not this
   cell); `LIMITATIONS.md` changed only in the *cardalog* boundary-slack entry
   and the *pascard* net-relation entry. **The karda LIMITATIONS section
   (:50-63) is byte-identical to the text round 1 audited** — so the round-1
   class-4 audit carries over, and I re-verified every karda entry against my
   own full source read this session anyway (§3, §4).

## 2. Class 1 — Fidelity: **PASS** (blocking class, no finding)

Source of record:
`…/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/linear-vesting/src/index.pebble`,
`shasum -a 256` → `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5`
(= the ask = artifact:6 = SOURCE.md:9 = catalogue-map.jsonl CC-0211
`source_sha256`, my read-only grep). Read in full (105 lines). The scored body
is byte-identical to the round-1-scored bytes, and I re-traced it independently
rather than inheriting round 1's word:

- `contract LinearVesting` :32; `state Vesting` datum fields
  beneficiary/start/end/total/claimed :34-39 → header :14-15 and module note
  :82-93 declare the five fields in source order with types PubKeyHash /
  POSIXTime / POSIXTime / lovelace / lovelace — matches :35-39 exactly.
- Purpose `spend claim(…)` :42 → header `/ purpose: spending` :8 and
  `PlutusV3.spendingValidator[…]` :118-121 — purpose preserved at the call site
  (A9; KRD-03; authority :893-902, extracted verbatim this session).
- Redemer parameter `amount: int` :42-43 never reaches the locked policy
  (KRD-15(4)) — recorded header :34-38, LIMITATIONS :52. Not silenced.
- `assert tx.requiredSigners.includes(beneficiary)` :45 →
  `require["unauthorized";(datum`beneficiary) in tx`signatories];` :104 —
  fixture:4 byte-identical; complete-list membership (authority :969-971; KRD-10).
- `assert amount > 0` :46 and `assert amount <= vested - claimed` :61 →
  unspellable without a redeemer (KRD-15(4)) — header :36-38, LIMITATIONS :52.
- `Finite{ n: txEarliest }` destructure of the lower bound :52 (comment
  :48-51) → `tx[`validity;`from]` documented checked view :108 (authority
  :977-981: closed t→t, open t→t+1 ms, infinite/malformed reject on access —
  extracted verbatim this session); the open-bound deviation recorded at header
  :50-54 and LIMITATIONS :58 (see O-2 for the encoding nuance).
- Clamped linear entitlement `total*elapsed/duration` with truncating division
  :55-59 (banner :8, :28-30) → unspellable (no scalar `*`, no `/`, no branching
  in the KRD-15 locked set) — header :56-61, LIMITATIONS :53.
- Own-input lookup + lovelace read :64-66; single-script-input guard by payment
  credential :68-73; `remaining` :75; the whole continuation contract :77-101
  (continuing-output find :82, `lovelaces() >= remaining` :83, InlineDatum
  decode :85-92, five field equalities incl. `c2 == claimed + amount` :94-98,
  no-second-continuation count :101, consumed-when-zero :77-80) → unspellable
  (KRD-15(5)-(6): no input/output/value/inline-datum views) — header :61-69,
  LIMITATIONS :54-56. Every sub-leg enumerated, every citation resolves against
  my full source read.
- **Strict `>` fence** (:108) — re-derived by me this session: any
  source-accepted claim has `amount > 0` (:46) ∧ `amount ≤ vested − claimed`
  (:61); under the schedule invariant `claimed ≥ 0` this forces `vested > 0`,
  which under the clamp (:57-59) forces `elapsed > 0`, i.e. raw `txEarliest >
  start`; the effective view maps closed n→n and open n→n+1, so `F > start`
  holds for every source acceptance with a Finite bound — the fence never
  over-rejects a source acceptance. The artifact states the derivation
  (header :44-49) and discloses the degenerate `claimed < 0` class as
  stronger-than-source (LIMITATIONS :60), moot under the `0b` tail. Spelling
  matches the KRD-16 CU-041 DO form.
- **Posture and net relation (KRD-17):** rung (b) fail-closed correctly taken
  and reasoned (header :69-80: rung (a) alone would admit beneficiary-signed
  post-start spends of unvested funds — exactly the transitions the source
  exists to prevent, verified against :61 and :81-101). The mandated net
  acceptance relation is present and correct in both places: "strictly
  stronger — this artifact rejects every transaction; it accepts nothing the
  source accepts and nothing it rejects" (header :76-80; LIMITATIONS :57). The
  source's accepted set is non-empty (valid partial claims), so "strictly
  stronger" is the right relation.

No silent simplification. No policy byte changed by the revise.

## 3. Class 2 — Surface legality (A3/A7): **PASS** (blocking class, no finding)

Route behavior is not the legality test (ask; HARNESS.md §Surface-baseline
caveat; sections/karda.md:16-22 — FC00-FC07 karda are pre-lock). Line-by-line
sanction trace of every code form, re-checked against authorities I extracted
myself this session:

| Artifact | Sanction |
|---|---|
| :95 ``imports:`PlutusV3`VestingDatumV1;`` | fixture:2 byte-identical (KRD-03(1), KRD-14); module name is the fixture's own, not an A7 pseudo-import — Phase 8 :893-895 places "the library and datum-module definitions … part of its public implementation contract" |
| :101 `vestingLogic:{[tx;datum]` | fixture:3 shape; lowerCamelCase (KRD-11) |
| :104 `require["unauthorized";(datum`beneficiary) in tx`signatories];` | fixture:4 byte-identical; KRD-06 parenthesized bracketless key left of infix; KRD-07 scalar-Boolean guard, distinct message; KRD-10 plain membership (authority :936-941, :969-971 verbatim) |
| :108 `require["claim before vesting start";tx[`validity;`from]>datum`start];` | fixture:5 shape; index-at-depth documented checked view (authority :977-981 verbatim); right-of-infix bracketless `datum`start` per fixture `datum`deadline`; strict `>` per the source-derived KRD-16 spelling; comparisons are in the KRD-15 locked set |
| :113 `0b` | Boolean atom (KRD-12); authority :938-941 verbatim: "The adapter statically rejects a policy function with a non-Boolean result. Thus `0b` rejects and `1b` becomes the required V3 Unit success"; reject-all is an express KRD-17(b) posture |
| :118-121 `compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; vestingLogic];` | fixture:10-13 verbatim modulo binding name (KRD-03(3), KRD-14; renaming semantics-free with registration updated, authority :900-902) |
| :124 `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture:16 byte-identical; KRD-03(4)/KRD-05 name-blind entry selection (authority :441-443 verbatim) |
| comments throughout | q slash comments, one `/` per line, whitespace-left trailing slashes (KRD-02; authority :983-985) |

Hygiene re-run this session: `%` count **0**; `//` count **0**; non-ASCII
(LC_ALL=C) **none**; pre-lock vocabulary (`on Tag:`, `plutus: v3`, `ctx:`,
`select…by`, `0v`, `require_always`, `cast`, `constrTag`, `unwrapJust`, `$`)
**none** — the single grep hit is the word "selection" inside the fixture's own
comment at :123. Frozen extensions only (`imports:`, qualified module
reference, `spendingValidator`, `exportValidator` — authority :1267-1269
verbatim). The five-field per-unit `VestingDatumV1` shape (:82-93) is the
wave's accepted module-shape pattern (CU-204/CU-207 precedent; round-1 §2
ruling unchanged — the form is the fixture's own, the required shape is
documented with source citations, and the unattested integer-field spelling is
recorded as a gap at LIMITATIONS :59; the installed authority module is
two-field, :947-953 verbatim). No cross-language leakage, no host-language
code, no embedded UPLC, no expected-answer tables.

## 4. Class 4 — Honesty: **PASS** (blocking class, no finding)

Every companion claim re-tested this session; none credited as proof:

| Claim | Test | Outcome |
|---|---|---|
| SOURCE.md :3-12 (CC-0211, repo, pin, path, sha, Apache-2.0, base commit, date 2026-09-23) | vs catalogue-map.jsonl CC-0211 row (read-only grep), my `shasum` of the pinned source, snapshot `LICENSE` (Apache License v2.0 text present, hashed `c71d239d…`), `git merge-base --is-ancestor` | **True**, all fields |
| SOURCE.md :37-39 karda block | artifact path exists; my artifact shasum `1b28e931…` = coverage row `artifact_sha256` = ask pin; purpose = source :42 | **True** ("verified by lane" is a historical act, credited no further) |
| LIMITATIONS karda entries 1-10 (:52-61) | each re-verified against my full source read and the extracted authorities | **True**; citations resolve; karda section byte-identical to the round-1-audited text (§1 step 5) |
| LIMITATIONS :57 net relation "strictly stronger" | my independent derivation (§2) | **True** |
| LIMITATIONS :61 "Syntax route not run (ask prohibits parsers/compilers; controller verifies)" | consistent with VERIFICATION.md :30-35 (controller-run gate, regenerated stamp :3); my reproduction matches byte-identical (§5) | **True**, consistent |
| LIMITATIONS :63 "pebble's boundary type encoding was not independently verified" | I verified it: `preludeTypesSrc.ts:220-229` in the pinned snapshot — `ExtendedInteger { NegInf{} \| Finite{n:int} \| PosInf{} }`, `IntervalBoundary { boundary, isInclusive }` (see O-2) | Disclosure **honest**; consequence at O-2 |
| LIMITATIONS :63 "accepted CU-207/CU-017/CU-025/CU-040 precedents" (bare `0b` spelling) | spelling verified at CU-207:92, CU-017:57, CU-025:66, CU-040:90 (round 1, bodies unchanged); round-1 O-5's premature-modifier caveat is now fully moot — all three W1 siblings were ACCEPTed in w1-r1 | **True**; O-5 closed |
| VERIFICATION.md karda (:30-35): exit 1, parse-rejected-route-prelock, first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` | my own run (§5) | **True — byte-identical reproduction**, on the corrected bytes |
| Provenance chain: round-1 verdict REVISE, reviewer qwen3.8-max | `review-log.jsonl` row `w1-r1-CU-211-pebble-linear-vesting-karda` (read-only grep): verdict REVISE, `reviewer_model: qwen-alibaba-model-studio-intl/qwen3.8-max (xhigh, fresh context)`, a6_confirmed true, dossier path | **True**; this round-2 dossier names GLM-5.3-Flash per the interim-provider directive — provenance never conflated |

No overstated fidelity claim (the artifact claims *less* acceptance than the
source and says so), no missing limitation, no fabricated verification data.
**No REJECT trigger.**

## 5. Class 6 — Parse evidence (A5/A6): **PASS** (blocking class, no finding)

VERIFICATION.md karda section (:30-35) records: command via
`_build/install/default/bin/karda`, exit **1**, mechanical state
**parse-rejected-route-prelock**, first diagnostic line `karda syntax line 1,
column 1-line 1, column 1: unexpected character` — regenerated after the revise
round (:3). My reproduction, run this session from the repo root, on the
corrected bytes:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1

$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda   # control
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

Both byte-identical to VERIFICATION.md:35 and to the HARNESS.md:73 baseline
route evidence (`karda check — exit 1, karda syntax line 1, column 1:
unexpected character`) — the rejection is the pre-lock route's behavior toward
the locked surface in general (the locked fixture itself rejects identically),
not an artifact-specific defect. `check` is the correct route (`parse` is not a
karda subcommand — sections/karda.md verification note). Binary staleness
checked without building: `_build/default/src/karda/karda_main.exe` mtime **Sep
14 08:45** post-dates the last `src/karda/` change at-or-before the base pin
(`git log -3 2c2700dcc… -- src/karda/` → `2a52e488c` 2026-09-13 23:49:28
+0900) — the binary is the base-commit route, not a stale one. Failure logged ✓,
reproduced ✓ → A5/A6 evidence complete.

**A6 determination — a6_confirmed: true.** (a) Every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style
guide (§3 table; no unsanctioned construct anywhere, so the rejection does not
stem from an artifact-specific form); (b) the parse failure is reproduced by me
and logged in VERIFICATION.md. Rubric §5's two conditions are both met; the
artifact was not weakened toward pre-lock spelling to please the route.

## 6. Class 5 — License/provenance: **PASS** (blocking class, no finding)

Header field-by-field (artifact :1-12; WORK-ORDER-TEMPLATE.md §7 — twelve
keys, exact order, consecutive):

| Field | Value | Ruling |
|---|---|---|
| `unit-id` :1 | `CU-211-pebble-linear-vesting` | ✓ = ask = directory = catalogue row `unit_id` |
| `corpus-row` :2 | `CC-0211` | ✓ = ask = catalogue row `contract_id` |
| `source-repo` :3 | `HarmonicLabs/pebble` | ✓ = catalogue row |
| `source-commit` :4 | `9f1ee2edb7d8a9e12093146bf0757118ac957ae1` | ✓ = catalogue row = snapshot directory `9f1ee2edb7d8` |
| `source-path` :5 | `examples/linear-vesting/src/index.pebble` | ✓ exists at the pin (my read + shasum) |
| `source-sha256` :6 | `8e1eee76…cabf5` | ✓ = my `shasum` = catalogue `source_sha256` = ask |
| `license` :7 | `Apache-2.0` | ✓ = catalogue row = snapshot LICENSE ("Apache License / Version 2.0", hashed `c71d239d…`); A8 clean |
| `purpose` :8 | `spending` | ✓ = source :42 `spend claim`; A9 preserved |
| `base-commit` :9 | `2c2700dcc…c36f` | ✓ = ask; ancestor of HEAD; = coverage `baseline_pin` |
| `date` :10 | `2026-09-23` | ✓ **C-2 correction applied exactly**; = SOURCE.md:12 = coverage row `date` |
| `lane` :11 | `w1-cu-211-karda` | ✓ **C-1 correction applied exactly**; = KRD-19(2) unit-based form = coverage row `lane` |
| `reviewer` :12 | `queued (a senior review is pending; you never self-accept)` | ✓ correct at this cycle point — see below |

**Reviewer token at round 2.** The field still reading `queued`-form is
*correct*, not stale: WORK-ORDER-TEMPLATE.md §7 — "`reviewer:` is filled by the
controller after senior review. **The lane always writes the literal
`reviewer: queued`.**" — and KRD-19(1) — "written `queued` by lanes and filled
ONLY by the controller, per A11/A12, **after ACCEPT** … never self-fill". The
round-1 verdict was REVISE, so no reviewer id exists to fill yet; a revise lane
that had touched line 12 would have violated the never-self-fill law. The
controller's post-ACCEPT fill (A11/A12) should then carry this round's
reviewer identity. Same ruling as the sibling w1-r2 karda dossiers
(CU-164-karda §9 "Reviewer field", CU-089-karda §0 "`reviewer: queued` (:12)
untouched"); the parenthetical wording remains round-1 O-1's wave-wide
controller reconciliation item, no cell action.

## 7. Class 3 — Idiomaticity: **PASS** (quality class, no finding)

The artifact reads like the locked fixture — for a locked-surface artifact the
canonical exemplar (KRD-01; sections/karda.md:16-22): banner → `imports:` →
named pure policy lambda with per-leg source-citation comments → combinator →
export, with the fixture's own explanatory comments preserved at :116-117
(fixture:9, adapted "(spending)") and :123 (fixture:15 verbatim). Naming
lowerCamelCase (`vestingLogic`, `compiledValidator` — KRD-11); require messages
distinct and descriptive (KRD-07); deadline read from the datum, never
hardcoded (KRD-09); signer by plain membership (KRD-10); strict-`>` time idiom
per the KRD-16 source-decides principle. The `0b` tail instead of the fixture's
`1b` is the KRD-17(b) variant, expressly permitted. The one preference-level
nuance — two live requires ahead of a constant reject — remains round-1 O-4's
no-finding disposition (CU-164-karda O-1: "not worth a revise cycle"; the
header discloses reject-everything three times, :76-80/:97-100/:109-113).

## 8. Checks run (all executed this session, in order)

1. `shasum -a 256` artifact → `1b28e931cf9f1c828c99d4a7c909e82132758f12a0643f2992b9242b9fa38309`
   (= ask pin = coverage `artifact_sha256`); `shasum -a 256` corpus source →
   `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5` (= ask =
   catalogue row = artifact:6).
2. Round-1 byte recovery + diff: `git show 6697c680e:…karda | shasum -a 256` →
   `bb00ba71…` (= round-1 dossier pin); `git show 6697c680e:…karda | diff -
   <worktree>` → only `10,11c10,11`, exactly the prescribed values; `wc -l` =
   124 both.
3. Full reads: revised artifact (124 lines), `index.pebble` (105 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, round-1 REVIEW.md + SHA256SUMS,
   REVIEW-RUBRIC.md, sections/karda.md, locked fixture (16 lines), plan §8
   (:260-305), WORK-ORDER-TEMPLATE.md §7 (:91-125), HARNESS.md (:64-79).
4. **The ask's named gate:** `_build/install/default/bin/karda check
   examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.karda`
   → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected
   character` (byte-identical to VERIFICATION.md:35).
5. Control: same binary on `test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (= HARNESS.md:73).
6. Staleness: exe mtime Sep 14 08:45 vs `git log -3 2c2700dcc… -- src/karda/`
   (last pinned-surface change `2a52e488c` Sep 13 23:49 +0900); `git
   merge-base --is-ancestor` → true; `git branch --show-current` → integration
   branch, not switched.
7. Authority pins: `shasum -a 256` fixture → `ad279f33…` = sections/karda.md:5;
   PHASE8-DESIGN-ACTIONS.html → `454ed2ab…f9bf4` = sections/karda.md:8;
   `sed` extraction of :441-443, :893-902, :936-941, :947-953, :969-971,
   :977-981, :1267-1269 — all as the artifact/style guide characterize them.
8. Companion diffs round-1 commit → worktree: SOURCE.md identical;
   VERIFICATION.md = date stamp + cardalog diagnostic line only; LIMITATIONS.md
   = cardalog + pascard sections only (karda section byte-identical).
9. Read-only ledger greps (§0 disclosure): coverage.jsonl CU-211 karda row
   (re-stamped sha/lane/date/exit/state — §1 step 3); review-log.jsonl
   w1-r1 row (REVISE, qwen3.8-max, a6 true); catalogue-map.jsonl CC-0211 row
   (repo/commit/path/sha/license/category "Vesting / timelock" all match).
10. Hygiene greps on the artifact: `%` 0; `//` 0; non-ASCII none; pre-lock
    vocabulary none; `wc -l` = 124.
11. Pebble boundary encoding: `preludeTypesSrc.ts:220-229` read in the pinned
    snapshot (basis of O-2).
12. Snapshot `LICENSE` read (Apache License v2.0; hashed for SHA256SUMS).
13. Fidelity derivations re-done by hand (§2): strict-`>` entailment under
    `claimed ≥ 0`; rung-(a)-alone unsoundness; net-relation direction; every
    artifact/LIMITATIONS citation resolved against my full source read.
14. Sibling round-2 dossiers consulted for the reviewer-token reading only:
    CU-164-karda §9, CU-089-karda §0 (convergent ruling, §6).

## 9. Non-blocking observations carried forward (no correction required)

- **O-1 — reviewer-token parenthetical** (wave-wide wording deviation from the
  template's literal `reviewer: queued`): controller reconciliation item per
  round-1 O-1; the fill-after-ACCEPT path (A11/A12) is where the reviewer
  identity lands. No cell action this round.
- **O-2 — open-bound record nuance (record-accuracy; moot for policy).** I
  re-verified pebble's encoding this session (`preludeTypesSrc.ts:220-229`):
  the `Finite{n}` destructure rejects only ±Inf; an *open finite* bound
  destructures fine and the source reads raw `n` ignoring `isInclusive`, while
  the locked view normalizes open t→t+1 — so LIMITATIONS karda :58's
  "a class the source rejects and this leg would read" is precise only for
  *infinite* bounds, and over-states rejection for *open finite* bounds (a 1 ms
  reading difference). The karda entry was left unchanged by the revise round
  while the **cardalog sibling's** matching entry received exactly the
  corrected sentence round-1 O-3 suggested — a wave-wide record-pass item for
  the controller's integration gate, not a cell correction (round-1 O-3:
  "not a revise-lane requirement"; the recorded direction is conservative
  over-disclosure and the whole discussion is moot under the `0b` tail).
- **O-3 — module-shape reconciliation queued (integration).** The unit's
  five-field `VestingDatumV1` shape (artifact :82-93) must land in the schema
  registry at integration; the installed authority module is two-field
  (:947-953). Against the installed module the cell fails closed
  (unknown-key/arity rejection, authority :969) — consistent with the `0b`
  posture, no unsound window. Same controller note as CU-204-karda O-3.
- **O-4 — live requires ahead of a constant reject** (:104, :108 before :113
  `0b`): documents the expressible subset in executable form; cannot alter
  acceptance. Round-1 O-4 disposition (no finding) unchanged — the body is
  byte-identical.
- **O-5 — LIMITATIONS :63 "accepted" precedent modifier:** now fully
  corroborated (CU-207/CU-025/CU-040 all ACCEPTed in w1-r1); round-1 O-5's
  timing caveat is closed.

## 10. What I did NOT check (honest scope limits)

- **UPLC compilation / runtime behavior** — no post-lock karda compiler exists
  at the base pin; `0b`-rejects semantics come from the authority text
  (:936-941, extracted) and the combinator contract, not from execution.
  Nothing ran beyond the two `karda check` invocations (§8 checks 4-5).
- **The filled W1 work order** — still not in the repo; the "ask pinned the
  tokens" mitigation remains untestable against the document itself (moot for
  this cell: the corrected values are now independently grounded in
  coverage.jsonl and SOURCE.md).
- **`campaign.lock.json`** — not read; the base pin is corroborated by the ask,
  the coverage row, and WORK-ORDER-TEMPLATE.md §7.
- **The other four language siblings** (.abas/.cabol/.clog/.pascard artifacts)
  — separate review cells; I read only the unit's shared companion diffs (§1
  step 5) for correction-scope verification.
- **Pebble off-chain drivers** beyond the `claimed: 0n` citations quoted in the
  pascard LIMITATIONS entry and `preludeTypesSrc.ts` — the on-chain source of
  record is `index.pebble` alone (catalogue row).
- **Post-ACCEPT controller actions** (reviewer-field fill, review-log round-2
  entry, coverage state `accepted-pending-route`) — controller-owned per
  A11/A12, not performable from this seat.
- No `dune build` / `make` at any point (ask hard law); no corpus code
  executed; no file outside this dossier written.

## 11. Verdict block

- **verdict: ACCEPT** (round-2 FINAL law: both round-1 corrections applied
  exactly, §1; zero findings in all six classes, §2-§7).
- **a6_confirmed: true** (§5: every locked-surface form authority-sanctioned,
  §3; parse failure reproduced by me and logged; rubric §5 conditions (a)+(b)
  met).
- Controller recording path: coverage state **`accepted-pending-route`**
  (a6_confirmed + route rejects per the ask's verdict law), review-log.jsonl
  round-2 entry (A12), reviewer-field fill with this round's reviewer identity
  post-ACCEPT (A11, KRD-19(1)); the row re-verifies at the wave integration
  gate, where O-2/O-3's record items land.
