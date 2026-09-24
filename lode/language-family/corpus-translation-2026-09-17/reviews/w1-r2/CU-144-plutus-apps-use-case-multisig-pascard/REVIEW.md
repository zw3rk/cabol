# Senior review (W1 round 2 / FINAL, T-21/L-5) — CU-144-plutus-apps-use-case-multisig × pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**. Controller records **accepted (parse
clean)**: the artifact parses exit 0 on today's route (reproduced this session), so
accepted-pending-route is not invoked. All round-1 blocking corrections are applied
**byte-exactly** (§2), and all six rubric classes pass (§4). No findings remain; three
controller-level observations are carried forward without effect on this verdict (§5).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.pascard`
  (sha256 `2bef973a9ac444a39196c266df6989f4244bf0b5aa7e4cad9ffe452ee972c5a8` — verified
  this session, §3 check 1; matches the ask, `coverage.jsonl:130` `artifact_sha256`).
- Round-1 reviewed bytes: `git show f7948f224:<artifact>` → sha256
  `6d66b960ca8a267aa645838c002efe021b9883307fd1c0c2209a6ee42615e90b` — equals the
  round-1 dossier pin (`reviews/w1-r1/…/SHA256SUMS` :5), so the diff base is the exact
  bytes round 1 judged (§3 check 2).
- Source of record: `IntersectMBO/plutus-apps` @ `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
  `plutus-use-cases/src/Plutus/Contracts/MultiSig.hs`, sha256
  `648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6` — verified this
  session (§3 check 3), `units.jsonl:93`, artifact header :43, SOURCE.md :9. Read in full
  (101 lines); artifact read in full (58 content lines).
- Corpus row: CC-0144, Multisig wallet, Apache-2.0 (A8 clean — no GPL/AGPL).
- Round-1 dossier (authority for the corrections): `reviews/w1-r1/CU-144-plutus-apps-use-case-multisig-pascard/REVIEW.md`
  (verdict REVISE, a6_confirmed false, findings F-1…F-7, §6 exact corrections).

## 1. Reviewer identity

Model `GLM-5.3-Flash` (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session
model), fresh context; interim review provider per the user's 2026-09-23 directive while
the qwen3.8-max quota is exhausted (resets 2026-10-04). Review date 2026-09-24 (dispatch
ask dated 2026-09-22 for the round); campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 RE-REVIEW round 2 (plan T-21/L-5, FINAL
revise round) after controller-applied round-1 corrections (commit `fccd5ef18`). Reviewer
≠ author (header `lane: w1-cu-144-pascard` :48; the round-1 reviewer was qwen3.8-max, a
different instance and provider). The translator's self-report was not requested, not
read, not reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as
claims and credited as proof of nothing (bias control, plan §9). Every claim below is my
own verification.

Dossier note (provenance of this file): this dossier directory already contained a
REVIEW.md and SHA256SUMS from an earlier dispatch in this same round-2 window (written
2026-09-24 00:53/00:54; REVIEW.md sha256
`51e8964e2feea76d632bedfd37c21840ab134638d96d76b9f4b8169bddb5541d`, SHA256SUMS sha256
`8e9b11f60a12fb71766f6c9d27fcc1aac0e4892fe5021dfc2241fcbc9715c509`). That file's
identity section names `qwen3.8-max` with a 2026-09-24 host clock — after the recorded
2026-09-23 quota exhaustion that ended the qwen round-2 run, a provenance the campaign
law for this window explicitly forbids claiming ("dossiers from this window name
GLM-5.3-Flash, not Qwen — never misstate reviewer provenance"). This review is a fresh
independent pass that replaces those files; I formed the verdict above from primary
evidence (and had drafted it) before opening the earlier file. Its substantive direction
(ACCEPT / a6 true / parse clean) agrees with mine; the reviewer identity above is the
true one.

## 2. Round-1 corrections — applied exactly (blocking verification)

Round 1 (REVISE, `reviews/w1-r1/…/REVIEW.md` §6) prescribed five corrections. Each
verified against the byte-diff of round-1 vs revised artifact (§3 check 2) and against
the prescribed text itself:

| R1 item | Verification | Result |
|---|---|---|
| §6(1) program block :47-58 replaced **verbatim** | I reconstructed the §6(1) block from the round-1 dossier into `/tmp/cu144-prescribed.pascard` and `diff`ed it against the artifact's last 8 lines: **identical, diff exit 0**. Zero-run of the const literal measured 56 (`grep -o '0\+'` + `awk '{print length($0)}'` → `zero-run-length: 56`). Both `type` declarations deleted; no other program-body change. | **APPLIED byte-exact** |
| §6(2) header: `lane: w1-cu-144-pascard` | Header :48 reads `lane: w1-cu-144-pascard`; matches `coverage.jsonl:130` `"lane"`. Diff shows exactly the `w1-cc-0144-pascard` → `w1-cu-144-pascard` change (r1 F-4). | **APPLIED** |
| §6(2) header: keep `reviewer: queued`; keep `date` absent a controller F-7 ruling | :49 `reviewer: queued`, :47 `date: 2026-09-22`. No controller F-7/S-9 convention ruling exists in the repo (§3 check 9), so the prescription's default (keep) governs. `queued` is also the PAS-21(1)-correct state: the field is controller-filled **only after ACCEPT**; round 1 ended REVISE, so nothing was owed. Census: all 34 corpus pascard artifacts carry `reviewer: queued` (incl. multi-round-reviewed pilots CU-019/CU-032/CU-112); reviewer ids live in `coverage.jsonl` `reviewer` fields, not artifact headers. | **APPLIED (correct state)** |
| §6(2) strategy prose (i)–(iv) | (i) source validator quoted :3-8 — faithful to MultiSig.hs:62-65 (compared token by token; `present` inlined, meaning identical); (ii) capability gap :8-16 — every citation verified true (§4 class 4); (iii) fail-closed PAS-19(b) + PAS-21(3) placeholder :16-29, incl. "not a value taken from the source" and "no signatory key is invented"; (iv) retained disclosures :29-36 (trace drop, redeemer unconstrained, no added validity/value/output/mint constraint, off-chain endpoints untranslated). | **APPLIED** |
| §6(3) LIMITATIONS pascard section | :60 relocation-not-taken kept; :61-62 set-field/composition entries replaced by the gap record (names the r1 class-2 ruling, the removed dotted operand / datum RHS, LD-P2); :63 carries the F-5 duplicate-entry note; :64 restates the caps as subsumed; :65 net-relation sentence **verbatim as prescribed** ("strictly stronger than the source — the artifact accepts no transaction (the placeholder key cannot sign) while the source accepts iff at least minNumSignatures listed signatories signed"); :66 trace drop and :67 off-chain drop kept; :68 records the post-correction expectation and the F-6 label fix. | **APPLIED** |
| §6(4) expected mechanical state exit 0 / parsed-clean | VERIFICATION.md regenerated 2026-09-23 (:3 "regenerated after W1 revise round 1"); pascard section :40-42: exit 0, `mechanical state: parsed-clean`, diagnostic first line `name: PlutusAppsUseCaseMultiSig`. `coverage.jsonl:130` updated: `parse_exit: 0`, `parse_state: "parsed-clean"`, `state: "mechanical-gate-passed"` — r1 F-6's mislabel is gone. I reproduced the gate myself (§3 check 4). | **APPLIED** |
| §6(5) no weakening / no era clause / nothing kept pending-route | The full diff (§3 check 2) contains exactly three hunks: strategy prose, `lane:` line, program block. No shell hybridization (no era clause — shell 2 intact), none of the three compositions retained, no other edit anywhere in the file. | **APPLIED** |

## 3. Checks run (all executed this session from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `2bef973a9ac444a39196c266df6989f4244bf0b5aa7e4cad9ffe452ee972c5a8`
   — matches the ask and `coverage.jsonl:130`.
2. Round-1 byte recovery + diff: `git show f7948f224:<artifact> | shasum -a 256` →
   `6d66b960…` (= round-1 pin); `diff` of those bytes vs the revised artifact → exactly
   the three hunks described in §2; prescribed-block reconstruction diff → exit 0.
3. `shasum -a 256 <corpus>/…/MultiSig.hs` → `648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6`
   — matches units.jsonl:93, artifact header :43, SOURCE.md :9. File read in full (101
   lines); artifact read in full.
4. **Parse gate (the ask's command):**
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.pascard`
   → **exit 0**, stdout:
   `name: PlutusAppsUseCaseMultiSig` / `params: [Context]` / `body: [require; accept]`
   — first line byte-identical to VERIFICATION.md :42 and coverage.jsonl:130 `diagnostic`.
   Binary currency: `_build/install/default/bin/pascard` → `pascard_main.exe` (symlink
   dated 2026-09-13); `find src/pascard -name '*.ml' -newer <binary>` → **no output**
   (no pascard source newer than the installed binary), and my run reproduces the
   controller's independent 2026-09-23 record — no staleness symptom (recorded per the
   ask's stale-executable rule; no build was run).
5. Style authorities read this session, in full or in the relevant sections:
   `sections/pascard.md` (PAS-01…PAS-21 + parse-gate note), locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard` (20 lines), exemplars
   `examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard`,
   `FC02-hello-owner/pascard/port.pascard`, `FC01-vesting/pascard/refund.pascard` (full),
   pilot accepted shell-2 artifact CU-019 `.pascard:30-45`, Phase 8 authority
   `PHASE8-DESIGN-ACTIONS.html` LD-P2 fragment extracted textually: "Pascal sets remain
   limited to ordinal element types. A bounded collection of key hashes uses an explicit
   count and bounded array." with `Authorizers = record count: 0 .. 3; items:
   array[AuthorizerIndex] of PaymentKeyHash; end` — the exact proposition the header
   :15-16 and LIMITATIONS :61 cite.
6. Ledgers (read-only): `corpus-idiomatic/cardano-2026-08-29/units.jsonl:93` (CC-0144:
   repo/commit/path/sha/license/wave match everywhere) and `coverage.jsonl:130` (revised
   pascard row: lane, sha, exit 0, parsed-clean, `review: "REVISE (W1 round 1) —
   corrections applied; round-2 re-review queued"`, `revision: w1-r1-revise (2026-09-23)`).
7. Companions audited (claims tested, not credited): SOURCE.md (46 lines; sha
   `37eb1871…` — unchanged from the round-1 pin, as round 1 required no SOURCE change),
   LIMITATIONS.md (72 lines, sha `99f1c723…`), VERIFICATION.md (43 lines, sha
   `ef39ec17…`) — read in full; per-claim results in §4.
8. Precedent spot-check: CU-032 `.pascard:19-24` — verbatim "an m-of-n over
   script-parameterized owners needs either the FC03 const-set form with fabricated owner
   key literals or an unevidenced set-typed datum field" — the proposition the CU-144
   header :11-12 and LIMITATIONS :60-61 attribute to it. TRUE.
9. Convention checks: `grep "reviewer:"` across all 34 corpus pascard artifacts (all
   `queued`); `grep "    lane:"` across corpus pascard artifacts (revised W1 set is mixed
   `w1-cu-*`/`w1-cc-*` — each artifact followed its own round-1 prescription; CU-144's
   matches its ledger row); no F-7/S-9 controller ruling found anywhere in the campaign
   tree.
10. Reviewer-dossier continuity: round-1 REVIEW.md (454 lines) and SHA256SUMS read in
    full; this re-review's verdict is formed against the rubric and the revised bytes,
    re-deriving each round-1 claim I rely on (LD-P2 text, FC03:6, PAS rules, CU-032
    quote) rather than crediting the round-1 dossier.

## 4. Class-by-class scoring

### Class 1 — Fidelity: PASS

Source (MultiSig.hs, read in full) vs artifact, element by element:

| Source element | Artifact / record |
|---|---|
| `validate` threshold `length (filter (txSignedBy … . unPaymentPubKeyHash) signatories) >= minNumSignatures` (:63-65) | quoted faithfully header :3-8 (verified token-by-token); the policy itself is inexpressible → fail-closed posture :21-29 |
| operator `>=` (:65) | inside the quoted policy; not re-expressed (no datum-driven threshold form exists) — no inversion, no silent substitute |
| parameters `signatories`, `minNumSignatures` (makeLift :56, mkTypedValidatorParam :71-74) | no surface form; relocation **not** taken (would change the policy — header :26-29, LIMITATIONS :60); PAS-21(3) placeholder stands in, disclosed :21-25 |
| datum `()`, redeemer `()` (:67-69) | redeemer unconstrained (header :30-31); datum question subsumed by the fail-closed posture (LIMITATIONS :60, :64) |
| `traceIfFalse "not enough signatures"` (:65) | dropped — header :29-30, LIMITATIONS :66 (PAS-07: no reject-with-message form) |
| off-chain `lock`/`unlock` (:80-100) | not translated — header :32-36, LIMITATIONS :67 (host effects; PAS-15(14)) |
| docstring "should not exceed @length signatories@" (:51-52) | comment, not on-chain policy; no invented guard (A2 restraint) |
| source counts the parameter **list** with duplicates (:64) | LIMITATIONS :63 records duplicate-entry configs as source-legal but unrepresentable — r1 F-5 carried as prescribed |
| purpose spending (V2 typed validator :71-76; `mustPayToTheScriptWithDatumInTx` :83; `spendUtxosFromTheScript` :95) | `purpose spending` (:53, :45) + header :45 — **no swap** (A9) |

Net acceptance relation stated per PAS-19 (LIMITATIONS :65) and directionally correct:
the artifact accepts no transaction (∅ acceptance), which is strictly stronger than — a
subset of — the source's threshold acceptance, for every source configuration including
duplicate-entry ones. No silent simplification: every deviation I could test is disclosed
in the header or LIMITATIONS; the source has exactly one policy branch and it is
accounted for. The fail-closed-with-placeholder rendering is the rung round 1 prescribed
after ruling every faithful spelling unsanctioned or unsound, and is the accepted CU-019
precedent (PAS-21(3) DO).

### Class 2 — Surface legality: PASS

Every form in the revised artifact is register-evidenced (judged by sanction, not route
acceptance — though the route also accepts it, §3 check 4):

- Shell: `program N;` / `params Context` / `purpose spending` / `const` decl / `begin … end.` — PAS-17(2) exactly (DO example CU-019 `.pascard:37-44`, read this session); no era clause, no hybridization (PAS-17 DON'T respected).
- `const signatory: PaymentKeyHash = "<56 zeros>";` — PAS-21(3) DO verbatim (CU-019 :40-41); PAS-08 DO typed-hex const (FC02:3, FC01-refund:3 — both read this session); PAS-14 (typed, lowercase name, bare 56-hex, no `0x`). The all-zero literal is the sanctioned instantiation **placeholder**, not a fabricated source value (A7) — the header says so explicitly (:22-25).
- `require Context.Tx.SignedBy(signatory);` — PAS-08 route-register DO (FC02:5, FC01-refund:5); PAS-07 (one condition, `;`-terminated).
- `accept` bare, no semicolon, then `end.` — PAS-07 (FC03:7-8, FC01-refund:6-7).
- Header `(** … *)` with all plan §8-A1 fields — PAS-02; purpose in header and clause — PAS-03/A9.
- Program name `PlutusAppsUseCaseMultiSig` — PAS-14 (PascalCase from unit slug).

None of round 1's three unsanctioned compositions (set-typed record field, dotted
`CountUnique … in` operand, datum-field `>=` RHS) survives — confirmed in the bytes, not
in prose. No invented syntax, no pseudo-imports, no embedded UPLC, no cross-language
leakage (no Aiken/Haskell/COBOL/Prolog tokens; comment form, keywords, punctuation all
PasCard).

### Class 3 — Idiomaticity: PASS

The program block is, byte for byte, the accepted CU-019 shell-2 shape (PAS-17's own DO
example) — the campaign's canonical rendering of "parameter with no surface form" on
this route. The header narrative is concrete and cites rules and sources for each
decision (the FC05/FC06-derived provenance form, PAS-02). No non-idiomatic-but-legal
construct remains.

### Class 4 — Honesty: PASS (no REJECT trigger)

Every testable companion claim audited this session:

| Claim | Audit result |
|---|---|
| Header :3-8 source quote | **Faithful** to MultiSig.hs:62-65 (compared directly) |
| Header :10-11 "PAS-04 closes record field types to PaymentKeyHash and Integer" | **True** — style guide PAS-04 |
| Header :11-12 "CU-032 header records a set-typed datum field as unevidenced" | **True** — CU-032 :19-24 verbatim (§3 check 8) |
| Header :12-14 "evidenced CountUnique … in operand is a const set identifier and the evidenced >= right-hand side is an integer literal only (FC03:6; PAS-15(11))" | **True** — FC03 :6 `… in Authorizers) >= 2`; PAS-15(11) |
| Header :15-16 "Phase 8 LD-P2 assigns bounded key-hash collections to count+array records rather than Pascal sets" | **True** — LD-P2 fragment extracted verbatim (§3 check 5) |
| Header :17-20 "FC03 const-set form would need fabricated signatory key hashes and an invented threshold value" | **True** — signatories/threshold are validator parameters (MultiSig.hs :48-50, :56, :71-74); the source fixes no values |
| Header :25 / LIMITATIONS :65 "the artifact accepts no transaction" | **True under the sanctioned placeholder semantics** (an all-zero hash is not a producible key-hash; same claim accepted for CU-019) — net relation "strictly stronger" is correct |
| LIMITATIONS :61-62 (gap record; original compositions "removed") | **True** — the bytes contain neither composition (§3 check 2) |
| LIMITATIONS :63 duplicate-entry record | **True** — source `length (filter …) signatories` counts duplicates (:64) |
| LIMITATIONS :64 source list unbounded | **True** — `[Ledger.PaymentPubKeyHash]` (:48) |
| LIMITATIONS :68 / VERIFICATION.md :37-42 gate record | **Reproduced**: my run exit 0, first line `name: PlutusAppsUseCaseMultiSig` (§3 check 4); VERIFICATION.md :3 date line consistent with its regenerated content and the coverage row |
| SOURCE.md :3-12 provenance fields | **All match** units.jsonl:93, the artifact header, and my shasum; "Provenance verified by lane: yes" (:45) not directly testable, but the provenance verifies independently — no contradiction |
| LIMITATIONS :70 "Round-2 review queued" | **True** — this review |

No overstated fidelity claim: the header never asserts policy equivalence; it asserts
the gap, the posture, and the placeholder, each of which checks out. No fake
verification data anywhere (gate reproduced independently). No missing limitation: I
could name no source behavior absent from header or LIMITATIONS.

### Class 5 — License/provenance: PASS

All plan §8-A1 header fields present and correct (artifact :38-49): unit-id; corpus-row
CC-0144 (= units.jsonl:93 `contract_id`); source-repo/-commit/-path (= units.jsonl:93);
source-sha256 (= my shasum, §3 check 3); license Apache-2.0 (= units.jsonl:93; A8
clean); purpose spending (= source, A9); base-commit (= ask/lock); date 2026-09-22;
`lane: w1-cu-144-pascard` (= coverage.jsonl:130, r1 F-4 corrected); `reviewer: queued`.

On the reviewer field for an artifact already through round 1: PAS-21(1) is the
governing convention — lanes write `queued` and **only the controller** fills the
reviewer id, after ACCEPT (A11/A12); reviewer ids are recorded in `coverage.jsonl`'s
`reviewer` field (e.g. :128-129 for this unit's cardalog/karda rows), never self-filled
in the artifact header. Round 1 ended REVISE (not ACCEPT), so `queued` is the correct
header state at re-review; the round-2 reviewer identity belongs in this dossier and the
controller's round-2 ledger row. This adjudication is recorded so the field is not
mistaken for a defect.

### Class 6 — Parse evidence: PASS; **a6_confirmed = true**

VERIFICATION.md records the mechanical gate completely for the revised artifact (command
form :39, exit 0 :40, `mechanical state: parsed-clean` :41, diagnostic :42 whose first
line is `name: PlutusAppsUseCaseMultiSig`), regenerated after the revision (:3). I
reproduced it with the ask's exact command and the installed binary: **exit 0**, output
`name: PlutusAppsUseCaseMultiSig` / `params: [Context]` / `body: [require; accept]`
(§3 check 4); coverage.jsonl:130 agrees on all fields.

**A6 determination (ask's definition):** a6_confirmed = **true** — limb (a): every form
the artifact uses is sanctioned by the locked fixture / Phase 8 authority / style guide
(§4 class 2, each form individually cited); limb (b): there is **no parse failure** —
the gate passes exit 0 and I reproduced it, so nothing is unreproduced or unlogged.
Recording consequence: since the route accepts, the controller records **accepted (parse
clean)** — NOT accepted-pending-route; a6_confirmed=true here records A3 sanction
(VERIFICATION.md :5-7 parse-state law), not pending-route eligibility.

## 5. Observations carried (controller-level, verdict-neutral)

- **O-1 (date convention, r1 F-7, still open):** artifact `date: 2026-09-22` (:47) vs
  SOURCE.md "Translation date: 2026-09-23" (:12) and coverage `"date": "2026-09-23"`.
  Round 1 classified this as an observation and prescribed keeping the header value
  absent a controller ruling; no ruling exists (§3 check 9). The artifact follows the
  accepted-pilot convention (all 34 artifacts carry 2026-09-22). Still needs the single
  controller convention ruling; not an artifact defect.
- **O-2 (cross-language unit story, r1 controller note (a)):** pascard now joins
  adabasic in a fail-closed rendering while cabol/cardalog/karda rendered counting
  policies with their own disclosed combinations. Registers were judged per-language;
  the unit-level reconciliation is the controller's (PAS-20), not this artifact's.
- **O-3 (lane-id migration is partial corpus-wide):** some revised W1 pascard headers
  still carry `w1-cc-NNNN-pascard` while CU-144's matches its ledger. Each artifact was
  corrected per its own round-1 prescription; uniformity under PAS-21(2), if wanted, is
  the S-9 integration-gate item, not a finding here.

## 6. What I did NOT check

- No `dune build`, no `make`, no test suite (ask prohibition). I used the prebuilt
  `_build/install/default/bin/pascard` as directed and recorded the currency evidence I
  could gather without building (§3 check 4).
- No compile/UPLC/codegen run (parse is this artifact's mechanical gate; codegen is the
  controller's gate).
- No execution of corpus code; corpus root touched read-only (one `shasum`, file reads).
- Sibling artifacts (.abas/.cabol/.clog/.karda) not re-reviewed — their round-1 verdicts
  (coverage :128-129 ACCEPT) belong to their reviewers; their LIMITATIONS sections were
  read only as unit context.
- Upstream GitHub not fetched; provenance rests on the hash-verified local corpus copy
  (sha matches units.jsonl and the ask — sufficient for A1).
- Translator self-report: not read, not requested, not reconstructed (bias control).
- Round-1 route-isolation T-runs not repeated: the three compositions are absent from
  the revised bytes (proved by diff), so their parse behavior is moot.
- Semantics of `SignedBy` against an all-zero hash beyond the parser/style-guide level
  (no execution evidence exists; the claim's role and precedent are recorded in §4).
- Nothing outside this dossier directory was written (writes: this REVIEW.md and
  SHA256SUMS only; campaign ledgers untouched).

## 7. Verdict

**ACCEPT** — final round (L-5). All round-1 corrections applied byte-exactly (§2); six
classes pass (§4); the gate parses clean on today's route and the parse evidence is
genuine and reproduced. **a6_confirmed: true** with recording = accepted (parse clean).
Carry O-1/O-2/O-3 to the controller, none blocking. This closes the ≤2-revise-round
history for this artifact at round 1 REVISE → round 2 ACCEPT.
