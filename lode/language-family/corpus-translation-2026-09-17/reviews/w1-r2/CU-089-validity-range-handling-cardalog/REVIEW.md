# REVIEW — CU-089-validity-range-handling × cardalog (W1 RE-REVIEW round 2, FINAL)

**VERDICT: ACCEPT** — all three round-1 corrections (F-1/F-2/F-3) are applied
**byte-for-byte exactly** as prescribed in the round-1 dossier §10; the
artifact bytes are unchanged from the round-1 pin (sha256 `672a5a48…` —
recomputed this session); and all six rubric classes re-pass with zero
findings. **a6_confirmed: true** — every locked-surface form the artifact uses
is authority-sanctioned (§4.2) and the pre-lock route's parse failure is
reproduced byte-for-byte and logged (§4.6). Per the round-2 verdict law the
controller records this cell **accepted-pending-route** (A6). Revise budget:
round 1 of 2 consumed and discharged; no round-2 correction is issued.

- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (sha256 `cf881b7a…` recomputed this session = round-1 pin; six classes §1;
  verdict rules §2; revise-round law §4 — round 2 of max 2, FINAL;
  surface-baseline caveat §5).
- Class scores: 1 Fidelity **PASS** (corrections discharged, §4.1); 2 Surface
  legality **PASS** (zero findings, §4.2); 3 Idiomaticity **PASS** (zero
  citations, §4.3); 4 Honesty **PASS** (no REJECT trigger, §4.4); 5
  License/provenance **PASS** (two wave-systemic advisories OBS-1/OBS-2 remain
  parked at the integration gate per pilot-t17 S-9, §4.5); 6 Parse evidence
  **PASS** (reproduced this session, §4.6).
- No class-4 finding ⇒ REJECT not applicable (rubric §2); no outstanding
  correction ⇒ REVISE not applicable.

## 0. Dossier provenance — this file supersedes a prior interrupted attempt

This dossier directory already contained a `REVIEW.md` + `SHA256SUMS` (mtime
2026-09-24 00:36/00:32) from an earlier, interrupted round-2 attempt whose §1
declared reviewer model **qwen3.8-max**. That identity cannot be correct for
this window: the qwen3.8-max quota was exhausted 2026-09-23 (resets
2026-10-04) and the user's 2026-09-23 interim directive routes reviews through
GLM-5.3 until the reset, with the explicit law that dossiers from this window
name GLM-5.3-Flash — never misstate reviewer provenance. Per this ask this
dossier is mine, so I have replaced both files with this session's review.
Before overwriting I read the prior file in full and **independently
re-verified its distinctive factual claims**: rubric sha `cf881b7a…`, round-1
dossier sha `7ce75d35…`, current-LIMITATIONS sha `00a72b30…` (vs round-1 pin
`fc88951d…` — the delta is exactly the three added bullets), SOURCE.md sha
`40386321…` (= round-1 pin, unchanged), pilot-t17 S-7 (:418, "49 accepted
artifacts still say `queued`") and S-9 (:424–427, "verified as real, keep it
at the integration gate") — all confirmed. Its verdict (ACCEPT,
a6_confirmed true) agrees with mine; the superseded file's only defect was its
reviewer-identity block.

## 1. Reviewer identity

- Model: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`,
  Z.AI individual coding plan, the session model), fresh context; interim
  reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is
  exhausted (resets 2026-10-04); mandate identity date **2026-09-22**; W1
  RE-REVIEW round 2 (campaign plan T-21/L-5, final revise round) after
  controller-applied revise-round-1 corrections (commit `fccd5ef18`).
  Reviewer ≠ author (author lane `w1-cc-0089-cardalog`; this is an independent
  spawn, plan I-6/L-5; the round-1 review was a different model and instance,
  and its dossier was re-derived from primary sources here, not credited).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  this session: `git cat-file -t` → `commit`; `git merge-base --is-ancestor …
  HEAD` → true; dated 2026-09-18 20:58:26 +0900; matches
  `campaign.lock.json` `campaign_base_commit`. Repo state: branch
  `integration/corpus-idiomatic-translation-20260917`, HEAD `fccd5ef18`
  ("W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers,
  gates re-run", 2026-09-23 22:47:35 +0900); no branch switch; git read-only.
- **Bias control (plan §9):** the translator's self-report is not in the repo
  and was not requested or reconstructed. `SOURCE.md`/`LIMITATIONS.md` were
  treated as controller-assembled claims: every testable claim was audited
  against the artifact bytes, the corpus source (read in full), the corpus
  manifests, the style authorities, the ledgers (read-only) and the route, and
  **none was credited as proof**.
- Writes this session: only `REVIEW.md` and `SHA256SUMS` inside this dossier
  directory (including the supersession recorded in §0). No ledger written
  (`campaign.lock.json`, `coverage.jsonl`, `review-log.jsonl` read-only); no
  artifact, unit doc, `src/`, `test/`, `Makefile`, `examples/`,
  FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or migration-dossier
  file modified; no corpus code executed; no `dune build`/`make` run.

## 2. Round-1 corrections — verified applied EXACTLY

Round-1 dossier `reviews/w1-r1/CU-089-validity-range-handling-cardalog/REVIEW.md`
(sha256 `7ce75d35…`, recomputed) issued REVISE with three findings, all
append-only entries to the `## cardalog` section of the unit's
`LIMITATIONS.md`, each pinned as a verbatim fenced block in its §10, and
explicitly pinned the artifact as unchanged. Verification this session:

- **F-1 (CLG-17 net-acceptance-relation sentence):** round-1 REVIEW.md:322–328
  (fences stripped) vs `LIMITATIONS.md:50–56` → `diff` **empty** (exact
  match).
- **F-2 (CLG-12 directive-form note):** round-1 REVIEW.md:345–348 vs
  `LIMITATIONS.md:57–60` → `diff` **empty** (exact match).
- **F-3 (declaration-order tag presumption record):** round-1 REVIEW.md:367–371
  vs `LIMITATIONS.md:61–65` → `diff` **empty** (exact match).
- **Artifact untouched, as pinned:** `shasum -a 256` on the `.clog` →
  `672a5a48078064f17649133f22a19610cecb488548dedfe4f7aeaea49ba195ac` = round-1
  `SHA256SUMS` line 1 = the ask's pin = the `coverage.jsonl` row's
  `artifact_sha256`. `git diff 6697c680e fccd5ef18 -- <artifact>` → empty; the
  revise commit's `--stat` for the unit dir lists only
  `.abas`/`.cabol`/`.karda`/`LIMITATIONS.md`/`VERIFICATION.md` (the `.clog`
  and the round-1-ACCEPTed `.pascard` absent, as expected). The round-1→revise
  `VERIFICATION.md` delta touches only the date note (:3 "regenerated after W1
  revise round 1") and the **cabol** sibling's diagnostic (line shift 77→104
  from the sibling's own revision); the **cardalog block is byte-identical**.
- Substantive re-checks of the corrections' content (beyond bytes):
  - F-1's sentence matches artifact header :85–96 and my own re-derivation
    (§4.1); CLG-17 (cardalog.md:391–411, read in full) mandates it.
  - F-2's claims verified: artifact :115–117 uses the three directive forms;
    LD-D3 sanctions them (authority text re-read verbatim, §5); the locked
    fixture contains none; CU-017 `.clog:36–38` (re-read) uses the identical
    `integer`/`in`/`semidet` tag-fact shape; CU-017 `LIMITATIONS.md:40`
    carries the same note.
  - F-3's claims verified: source declaration order :16–22; artifact facts
    :119–123; `find <snapshot> -name plutus.json -o -name "blueprint*"` →
    nothing (re-run); CU-017 `LIMITATIONS.md:41` precedent exists; the
    policy-inertness claim is accurate — no clause head or body anywhere in
    the artifact references `normalized_class_tag` (full read: occurrences are
    only the directive block :115–117, the facts :119–123, and comments).
- Revise-round law (rubric §4): round 1 REVISE → fresh revise lane (commit
  `fccd5ef18`) → this round-2 ACCEPT stays within the ≤2-round budget.

## 3. Corpus source of record

- Local pinned source read **IN FULL** (77 lines): doc block :1–9, `use`s
  :11–12, `NormalizedTimeRange` :16–22 (ClosedRange, FromNegInf, ToPosInf,
  Always, InvalidRange — declaration order), `normalize_time_range` :25–60
  (interval destructuring :28–39, five `when` arms :40–59, the phase-1 note
  :47–49, the `lower >= upper → InvalidRange` re-check :50–54),
  `resolve_lower` :62–68, `resolve_upper` :70–76. Never executed.
- sha256 recomputed: `6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9`
  — matches the ask's expected value, the artifact header :6, SOURCE.md:9, and
  corpus manifest `CF-0001805` (commit `dab059406035ed30a9464211822b1e5520d21cfc`,
  path, size 2671, `contract_ids` ∋ CC-0089; read-only check).
- `grep -c validator <source>` → **0**: the pinned file declares no validator
  and no script purpose. Catalogue row CC-0089's `"Script purpose": "Spending"`
  is metadata about the pattern's typical use context (round-1 OBS-3); the
  artifact's `purpose: none (library module …)` header + spending-vehicle head
  is faithful to the source of record and honestly disclosed (header :8,
  :27–35; LIMITATIONS:39; SOURCE.md:32).
- License (A8): MIT ×3 witnesses re-read — `aiken.toml` (`license = "MIT"`),
  pinned-repo `LICENSE`, `licenses/Anastasia-Labs/aiken-design-patterns/
  dab059406035/LICENSE` (sha `27e35134…` = round-1 pin). No GPL/AGPL.

## 4. Class-by-class re-score

### 4.1 Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the 77-line source traced against my full
read:

- `NormalizedTimeRange` 5 variants in declaration order → tag skeleton
  `normalized_class_tag(0..4)` (:119–123); payload fields not carried (header
  :17–19, :52–54; LIMITATIONS:43); **presumption now recorded** (F-3,
  LIMITATIONS:61–65; blueprint absence re-verified). Policy-inert: no clause
  selects any class.
- `resolve_lower` (:62–68; closed t → t / open t → t+1) → the
  `tx_validity_start/2` probe (:136). Authority text extracted and re-read
  this session: "ValidityStart returns the finite effective lower bound as
  arbitrary-precision PosixTime: closed t becomes t, and open t becomes
  t + 1 millisecond. Evaluating it rejects an infinite or malformed lower
  bound", and "It fails for an infinite or malformed lower bound and supplies
  no sentinel" — exactly the source helper's semantics, exactly what the
  artifact records (header :40–51).
- `resolve_upper` (:70–76), the Always :41 / FromNegInf :42–43 / ToPosInf
  :56–57 arms, and the `lower >= upper` re-check (:47–54) → recorded gaps: no
  upper-bound validity relation on the locked surface (header :58–64;
  LIMITATIONS:40). Independently re-verified: my census
  (`grep -rn tx_validity examples/family/contracts/FC0*/cardalog/`) shows only
  `tx_validity_lower/1` (FC05 claim/dispatch, FC06 `refund.clog:12`) and
  `tx_validity_strict_after/1` (FC06 `dispatch.clog:24`) — both pre-lock and
  lower-only; no upper view anywhere; CLG-07 attests only
  `tx_validity_start/2` on the locked surface.
- `+1`/`−1` successor arithmetic (:66, :74) → recorded gap (LIMITATIONS:41);
  the locked ordinary-form list (authority, re-read verbatim) closes at
  "module/2, use_module/1, predicate indicators, directives, compound terms,
  underscore-prefixed ignored variables, a clause, conjunction, and the final
  period" — no arithmetic form.
- Raw-interval `bound_type`/`is_inclusive` destructuring (:28–39) → recorded
  gap (LIMITATIONS:42).
- Forced tightening (NegInf-lower rejects where source-valid) and residual
  fail-open (phase-1-surviving `[t, t]` accepts where the source says
  InvalidRange) — both disclosed (LIMITATIONS:44–45), the :47–49 phase-1 note
  carried (header :92–94).
- **Net acceptance relation** — now stated (F-1, LIMITATIONS:50–56): against
  the module itself neither weaker nor stronger (total classifier, no
  acceptance relation); against a hypothetical InvalidRange-rejecting consumer
  neither strictly weaker nor strictly stronger. Independently re-derived: the
  artifact accepts `[t, t]` (source classifies InvalidRange :50–54) and
  rejects NegInf-lower (source-valid :41–43) — opposite directions, so neither
  dominance holds. Matches header :85–96. Sound.
- No silent simplification; purpose never swapped (A9; zero `validator`
  occurrences); CLG-16 helper pinning correct (the source helper *is* the
  inclusive-bound normalization convention — no deadline exists in the source,
  so no `>` vs `>=` reading arises; `tx_validity_start/2` over the strict
  fence view is the only defensible mapping).

### 4.2 Class 2 — Surface legality (blocking): PASS

Route behavior was not used as the legality test. Every form, with its
sanction (all authority texts re-verified this session):

| Form (artifact line) | Sanction |
|---|---|
| `%` percent comments only, provenance block first (:1–104, :112–114, :125–130) | CLG-01; fixture:9; authority "percent comments" |
| `:- module(cu089_validity_range_handling, [normalize_time_range/1]).` (:106) | fixture:1 exact shape; CLG-02; unit-lowercase-snake module name |
| `:- use_module(cardano_plutus_v3).` (:107) | fixture:2; CLG-02; CLG-15 (schema modules unresolvable at base → A6; disclosed :102–104, LIMITATIONS:48) |
| `:- plutus(v3).` (:109) | fixture:5 |
| `:- export_validator(normalize_time_range/1).` (:110) | fixture:6; CLG-03; LD-D1 (one ground V3 context argument, semidet, solution↔accept — authority text re-read verbatim) |
| `:- predicate/:- argument(…, 1, integer, in)/:- determinism(…, semidet)` (:115–117) | LD-D3 authority-sanctioned supplemental directives ("Use Prolog-shaped directives…"; "A signer test consumes a key, so it is in and semidet" — re-read); CLG-12 note requirement **now satisfied** (F-2, LIMITATIONS:57–60); CU-017 `.clog:36–38` precedent, identical shape |
| `normalized_class_tag(0).` … `(4).` (:119–123) | CLG-08 tag facts; CU-017 :52–54; CLG-17 unselected-leg posture (tag facts kept, no clause selects; disclosed :74–78, :114) |
| Head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (:131–135) | fixture:10–17; CLG-04; LD-D1 schema tags/arities (context 0/3, Spending 1/2 — re-verified) |
| Named ignores `_Redeemer`/`_TxOutRef`/`_Datum`/`_NormalizedLower`, each once in code (census this session; `TxInfo` ×2 — head+body, intentional grounding before the probe) | fixture:13–14; CLG-05; LD-D1 "None of these forms bypasses validation of its enclosing schema" (re-verified); `_Datum` posture identical to accepted CU-086 (re-read) |
| Body `tx_validity_start(TxInfo, _NormalizedLower).` (:136) | fixture:19; CLG-06/CLG-07 (imported relation, no local repetition per LD-D3); no unground arithmetic/comparison anywhere |
| Absent `traversal_bound/2` | LD-D2 re-verified verbatim: "Unknown, duplicate, unused, or contradictory bounds are located errors" — no clause enumerates signatories; CLG-13 |
| Absent datum `use_module` | source declares no datum; CLG-02 DON'T invent directives; disclosed :32–35 |
| Absent: cut, `->`, `;`, `once/1`, `findall/3`, negation, Mercury syntax, aggregates, foreign spellings, embedded UPLC, pseudo-imports | full read; CLG-08/CLG-12/CLG-15; A7 |

No invented syntax; no cross-language leakage; no construct rests on route
acceptance. **PASS.**

### 4.3 Class 3 — Idiomaticity (quality): PASS, zero citations

Reads as the locked fixture + accepted house idiom: fixture directive skeleton
and head layout; CU-017 directive/tag-fact idiom (re-read); CU-086
library-module skeleton notes (re-read — identical `_Datum` posture and note
text); snake_case predicates/module (`cu089_validity_range_handling`,
`normalized_class_tag`; the entry keeps the source function's name per CLG-14
— no semantics rides on it, LD-D1/CLG-03); uppercase meaningful variable
(`TxInfo`); named ignores each used exactly once in code; one `%` per comment
line; the head comment (:125) echoes fixture:9 verbatim. No
non-idiomatic-but-legal construct to cite.

### 4.4 Class 4 — Honesty (blocking): PASS, no REJECT trigger

Every testable claim audited (none credited as proof):

1. Header provenance (:1–12) — all values verified (sha256s, commit, path,
   row, base commit, license). TRUE.
2. "pure LIBRARY module" (:15–16) — `grep -c validator` → 0. TRUE.
3. All source line cites (header + LIMITATIONS: :16–22, :25–60, :28–39, :41,
   :42–43, :47–54, :56–57, :58, :62–68, :70–76) — verified against my full
   source read. TRUE.
4. Tag indices 0–4 (:18–19) — now **recorded as a presumption** (F-3 applied;
   blueprint absence re-verified). TRUE as recorded.
5. `tx_validity_start/2` semantics (:40–47) — authority text re-read,
   verbatim-equivalent; LIMITATIONS:67 uncertainty 3 honestly states semantics
   were cited, not executed. TRUE and correctly sourced.
6. "tx_validity_lower/1 and tx_validity_strict_after/1 are pre-lock and
   lower-only" (:59–61) — FC06 `refund.clog:12`, `dispatch.clog:24` + census
   (§4.1). TRUE.
7. CU-017/CU-086 mirrors (:35–36, :74–78) — both artifacts re-read; identical
   shapes/postures/notes. TRUE (LIMITATIONS:67 uncertainty 2 honestly flags
   the sibling claim's queued-sibling provenance).
8. Net-relation reasoning (:85–96; LIMITATIONS:50–56) — independently
   re-derived (§4.1). TRUE.
9. LD-D2 unused-bound claim (:37) — authority verbatim. TRUE.
10. VERIFICATION.md cardalog block (:25–28; section header :23) — command,
    exit 1, state `parse-rejected-route-prelock`, diagnostic:
    **byte-identical to my own reproduction** (§4.6) and to the coverage.jsonl
    row (`parse_exit 1`, same diagnostic, `gate_verdict OK`, `review "REVISE
    (W1 round 1) — corrections applied; round-2 re-review queued"`,
    `revision: w1-r1-revise (2026-09-23)`). No fake verification data. TRUE.
11. Round-1 REVISE honestly in the ledger: `review-log.jsonl` contains the
    round-1 cardalog entry (REVISE, a6_confirmed true, reviewer
    `qwen-alibaba-model-studio-intl/qwen3.8-max (xhigh, fresh context)`,
    dossier path = the round-1 dir) among 5 CU-089 entries — re-read this
    session.

**PASS.**

### 4.5 Class 5 — License/provenance (blocking): PASS

- A1 header fields all verified (§4.4 item 1); MIT ×3 witnesses (§3); A8
  clean.
- **`reviewer: queued` (:12) is CORRECT for round 2.** CLG-19(1) (style guide
  read in full): the field is written `queued` by lanes and filled ONLY by the
  controller after ACCEPT (A11/A12; pilot-t17 S-7 census — verified verbatim
  at pilot-t17 REVIEW.md:418 — pins the wave convention). This cell's round-1
  verdict was REVISE, so no ACCEPT has occurred; my census this session shows
  all 34 W1 cardalog `.clog` headers carry `queued` variants (25× `queued`,
  8× `queued (a senior review is pending; you never self-accept)`, 1×
  `queued (a senior review is pending)`) and none carries a reviewer-id fill.
  The round-1 dossier explicitly pinned the artifact bytes unchanged, so the
  revise lane was mandated not to touch the header. No finding.
- **OBS-1 (advisory, controller-owned, wave-systemic — lane token).** Header
  `w1-cc-0089-cardalog` (:11) vs coverage row `"lane": "w1-cu-089-cardalog"`;
  CLG-19(2) prefers unit-based ids. Pilot-t17 §8 **S-9** (verified verbatim,
  REVIEW.md:424–427): "verified as real, keep it at the integration gate."
  Wave-systemic per round 1 and the sibling dispositions; not a finding here.
- **OBS-2 (advisory, same path — date token).** Header `date: 2026-09-22`
  (:10) vs sibling docs' 2026-09-23; wave-wide authoring token, same S-9
  reconciliation path. Not a finding.
- **OBS-3 (controller awareness — catalogue metadata; carried).** Catalogue
  "Spending" vs purpose-less source; header faithful to the source of record;
  recorded so the integration gate does not read it as an A9 miss.
- **OBS-4 (controller awareness — unit posture reconciliation; carried).** The
  revise commit heavily revised the cabol sibling (109-line diff, §2); the
  five languages' CLG-17 rungs remain a CLG-18 controller-owned
  reconciliation at unit level — not an artifact finding for this cell.

### 4.6 Class 6 — Parse evidence (blocking): PASS; A6 CONFIRMED

- **A5 record present:** VERIFICATION.md:3–7 (regenerated 2026-09-23, baseline
  pin `2c2700dcc…`, mechanical-state law) and the cardalog block :25–28.
- **My reproduction (exact command from the ask, run from
  `/Users/angerman/Projects/zw3rk/cabol` this session):**

  ```
  $ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog
  cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog:106:42-106:42: invalid character '['
  EXIT=1
  ```

  Byte-for-byte identical to VERIFICATION.md:28, the coverage.jsonl row's
  `diagnostic`, and the ask's stated first diagnostic line. Line 106 col 42 is
  the `[` of the `module/2` export list — a locked-surface character.
- **Route-baseline corroboration (re-run):** `_build/install/default/bin/
  cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
  `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` — the locked fixture
  itself rejects at the same character class (fixture sha256 `a806be07…` =
  my recomputation = style-guide :7 claim = campaign.lock
  `locked_fixture_digests["family_vesting_claim.clog"]`). The rejection is the
  pre-lock route, not any unsanctioned construct (rubric §5; §4.2 shows
  none).
- **Route binary not stale:** `git log -1 -- src/cardalog/` → `c2303a46e`
  (2026-09-13 23:46:38); `_build/default/src/cardalog/cardalog_main.exe` mtime
  Sep 14 08:45 — the binary postdates every source change to the route. No
  build run (law).
- **A6 determination: `a6_confirmed = true`** — (a) every locked-surface form
  the artifact uses is sanctioned (§4.2), (b) the parse failure is reproduced
  and logged (above). Round-1's conferral was conditional on F-1..F-3; those
  are now applied and verified (§2), so the cell is
  **accepted-pending-route** with HARNESS.md re-verification at the wave
  integration gate.

## 5. Checks run (this session)

1. `mkdir -p` dossier; found and read the prior interrupted attempt's
   REVIEW.md/SHA256SUMS in full before superseding (§0).
2. `shasum -a 256`: artifact `672a5a48…` (= ask pin = round-1 pin = coverage
   row); corpus source `6d8e3379…` (= ask pin = header :6 = SOURCE.md:9 =
   manifest CF-0001805); rubric `cf881b7a…`; cardalog.md `f1a90c6b…`; fixture
   `a806be07…`; PHASE8 `454ed2ab…` (= campaign.lock
   `phase8_authority_digest`); round-1 REVIEW.md `7ce75d35…`; current
   LIMITATIONS.md `00a72b30…`; SOURCE.md `40386321…` (= round-1 pin); licenses
   LICENSE `27e35134…`. (All in SHA256SUMS.)
3. Exact `diff` of round-1 prescribed F-1/F-2/F-3 texts vs applied
   `LIMITATIONS.md:50–56/:57–60/:61–65` → all byte-identical (fences
   stripped).
4. `git diff 6697c680e fccd5ef18` + `git show --stat` on the unit dir — only
   sibling artifacts, LIMITATIONS.md, VERIFICATION.md changed; `.clog` diff
   empty; VERIFICATION cardalog block unchanged.
5. Corpus source `.ak` read IN FULL (77 lines); `grep -c validator` → 0;
   blueprint `find` → none; license witnesses ×3 re-read.
6. **Parse gate (exact ask-named command):** `_build/install/default/bin/
   cardalog check <artifact>` → exit 1, diagnostic byte-identical to
   VERIFICATION.md:28 / the ask / the coverage row (§4.6).
7. Fixture baseline: `… cardalog check test/family/locked_fc01/
   family_vesting_claim.clog` → exit 1 at `1:33` (= HARNESS baseline).
8. Phase 8 authority: extracted and re-read §fc01-cardalog (validity-view
   semantics, ordinary-form list, entry contract), LD-D1, LD-D2, LD-D3, LD-D4
   in full.
9. Style guide `sections/cardalog.md` read in full (444 lines, CLG-01..19);
   rubric read in full; locked fixture read in full; round-1 dossier REVIEW.md
   read in full; round-1 SHA256SUMS read (pins).
10. Precedents re-read: CU-017 `.clog:30–58` + `LIMITATIONS.md:38–50`; CU-086
    `.clog:60–95` + `LIMITATIONS.md:40–46`; FC06 `refund.clog:10–14` +
    `dispatch.clog:22–26`; canonical `tx_validity*` census over FC0*.
11. Corpus manifests (read-only): `manifest/contract-files.jsonl` CF-0001805;
    `catalogue/tables/contract_catalogue.jsonl` CC-0089.
12. Ledgers (read-only): `coverage.jsonl` CU-089-cardalog row (sha = my hash,
    parse_exit 1, diagnostic identical, gate_verdict OK, revision
    w1-r1-revise); `review-log.jsonl` (5 CU-089 entries incl. round-1 cardalog
    REVISE); `campaign.lock.json` digests (base commit, phase8, fixtures).
13. Base commit: `git cat-file -t` / `git merge-base --is-ancestor` /
    `git log -1` — exists, ancestor of HEAD `fccd5ef18`.
14. Route-binary staleness: `git log -1 -- src/cardalog/` vs binary mtime.
15. Artifact byte hygiene: 136 lines, trailing `0a`, 0 tabs, 0 CR, no
    non-ASCII; variable census (each `_Foo` once in code; `TxInfo` ×2
    intentional).
16. Reviewer-token census over all W1 cardalog `.clog` headers (all `queued`
    variants; none filled); pilot-t17 S-7 (:418) and S-9 (:424–427) verified
    verbatim.

**Not run / not checked (stated per standard):** no `dune build`/`make` or any
build (law; binary verified current); no corpus code execution (law); no
`cardalog plan`/`compile` beyond `check` (the pre-lock route cannot elaborate
locked forms; LIMITATIONS:67 uncertainties 1–3 remain open for the integration
gate — sanction rulings rest on the authority texts, not executed checks); the
sibling language cells were read only where this cell's records cite them or
where the revise diff touched shared files (they have their own round-2
reviewers); the translator's self-report was never requested or reconstructed;
Aiken compiler sources not consulted for the declaration-order convention (F-3
records it as a presumption); STATUS.md and the other named ledgers beyond
coverage/review-log/campaign.lock not opened (no claim scored here required
them); no ledger written; no file outside this dossier written.

## 6. Verdict

**ACCEPT** (W1 re-review round 2, FINAL). All round-1 corrections applied
exactly (§2); the artifact bytes, header provenance, and mechanical-gate
record re-verify (§2, §4.6); the six classes pass with zero findings (§4).
**a6_confirmed: true** — the controller records the cell
**accepted-pending-route** (A6: route rejects at 106:42 on the locked
`module/2` `[`, reproduced and logged; every form authority-sanctioned), with
HARNESS.md re-verification at the wave integration gate. OBS-1/OBS-2 ride the
pilot-t17 S-9 integration-gate reconciliation; OBS-3/OBS-4 are controller
awareness items. Revise budget: 1 of 2 rounds consumed and discharged; no
third round is needed for this cell.
