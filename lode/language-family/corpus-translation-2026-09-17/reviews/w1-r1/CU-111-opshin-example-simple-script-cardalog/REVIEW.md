# REVIEW — CU-111-opshin-example-simple-script x cardalog (W1 round 1)

**VERDICT: ACCEPT** — record as **accepted-pending-route** (a6_confirmed = true; the
base-commit `check` route rejects the locked surface and the rejection was reproduced
and logged). Zero blocking findings across the six rubric classes; five non-blocking
findings recorded below, three of them controller-owned reconciliation items.

- Reviewer identity: model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh
  context, reasoning xhigh; identity date 2026-09-22; review session executed
  2026-09-23 (host time +0900).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified against
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit`).
- Repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`, branch
  `integration/corpus-idiomatic-translation-20260917` (`git rev-parse HEAD`,
  `git branch --show-current`).
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog`
  sha256 `c973ef74e58f14d3ed159f703fc266c511718a7e494aa5969cce70d645d0c503`
  — recomputed this session, matches the ask and the `coverage.jsonl` row's
  `artifact_sha256`.
- Bias control: the translator's self-report is not in the repo and was not requested
  or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as
  controller-assembled claims and audited against primary evidence; none was credited
  as proof.

## 0. Hash and identity verification (commands run this session)

```
$ shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog
c973ef74e58f14d3ed159f703fc266c511718a7e494aa5969cce70d645d0c503  …CU-111-opshin-example-simple-script.clog

$ shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/simple_script.py
768babf1f304bae2d19f177fa380131e49123cc6ec31a001966aa8240cb4658c  …simple_script.py
```

Both match the ask's expected values, the artifact header (`source-sha256:`,
artifact:6), SOURCE.md:9, and the `units.jsonl` CC-0111 row (`source_sha256`, read
via grep). The corpus source was read IN FULL (117 lines); corpus code was never
executed.

## 1. Fidelity (blocking) — PASS

Source `simple_script.py` (pinned commit, hash-verified) defines a six-constructor
policy tree (`RequireSignature`/`RequireAllOf`/`RequireAnyOf`/`RequireMOf`/
`RequireBefore`/`RequireAfter`, source:5-51) consumed by the recursive interpreter
`validate_script` (source:54-108) behind `validator(script, context)` (source:113-116),
with `script` a build-time contract parameter (source:111-112).

Leg-by-leg trace against the artifact:

| Source element | Artifact treatment | Evidence |
|---|---|---|
| `RequireSignature(h)`: `h in signatories` (source:60-61) | clause 1: `tx_signer(TxInfo, Required), deployed_require_signature(Required).` — membership by unification over the imported relation (CLG-06); **exact** | artifact:120-127; fixture:18 |
| bytes → `payment_key_hash` typing of `h` (source:8 "PubKeyHash or VerificationKeyHash") | disclosed gap, CU-112/CU-041/CU-017 typing precedent | LIMITATIONS.md:46 |
| `RequireAfter(t)`: closed arm `time >= t` (source:96-99), open arm `time > t` (source:100-101), `+inf → True` (source:102-103), `-inf → False` (source:104-105) | clause 2: `tx_validity_start(TxInfo, From), deployed_require_after(Before), From >= Before.` (artifact:129-138). I re-derived the semantics independently: `tx_validity_start/2` yields the closed lower bound, open bound L normalizes to L+1 (CLG-16, LD-D1 note). Closed arm: exact (source:99 is `>=`). Open arm: artifact accepts L ≥ t-1, source accepts L ≥ t+1 → extra accepts open@(t-1) and open@t — **matches the disclosure exactly** (header:56-59; LIMITATIONS.md:43). +inf lower: source accepts, artifact rejects (relation fails, LD-D1) — disclosed (header:59-62; LIMITATIONS.md:44). -inf: both reject — disclosed. `From > Before` would be wrong: it rejects closed@t which the source accepts — the header's reasoning (artifact:54-56) is sound |
| `RequireBefore(t)`: upper-bound arms (source:80-92) | no clause → every RequireBefore deployment rejects (fail-closed, CLG-17(b)); justified: I grepped the locked fixture and all 15 canonical `FC0*/cardalog/*.clog` files — the only validity relations anywhere are `tx_validity_start/2` (fixture:19) and pre-lock `tx_validity_lower/1`, `tx_validity_strict_after/1` (FC05 dispatch.clog:10-11, FC06 refund.clog:24) — **all lower-bound views; no upper-bound relation exists** | header:66-72; LIMITATIONS.md:40; grep output in §7 checks |
| `RequireAllOf`/`RequireAnyOf`/`RequireMOf` recursion + `all`/`any` + count-of-recursive (source:62-79) | no clauses, no fabricated relations or dead facts (CU-201 "no dead fact" precedent — verified at CU-201 .clog:37-39); fail-closed, strictly weaker | header:73-82; LIMITATIONS.md:41 |
| empty-list corners: source accepts `AllOf([])` (`all([])=True`, source:63-65) and `MOf(0,_)` (`0>=0`, source:71-78); artifact rejects both | disclosed, and correctly does **not** claim `AnyOf([])` as a delta (source rejects it, `any([])=False`) — precise | header:80-82; LIMITATIONS.md:41 |
| assert messages (source:107, 116) | dropped, no on-chain carrier; rejection = ordinary clause failure (LD-D1); CU-112 precedent verified (CU-112 LIMITATIONS.md:32) | header:88-91 |
| malformed-tree class `assert False` (source:106-107) | non-expressible forms have no deployment relation at all → reject; on-chain the tree is a deployment choice, so the class maps to "cannot be deployed" | header:78-82 |
| validator parameter (source:111-113) | clauseless deployment relations `deployed_require_signature/1`, `deployed_require_after/1` (artifact:106-118) = CLG-19.3's disclosed alternative where datum relocation would change the trust model (per-output selection vs build-time fix); CU-019 DO precedent verified (CU-019 .clog:24-31, 70-72, 95); **no `pkh/1` literal fabricated** (CLG-19.3 DON'T) | header:38-43; LIMITATIONS.md:45 |
| build-parameter reading of `script` | verified against pinned opshin: `__main__.py:210` `num_onchain_params = 1`, `:234` "PlutusV3 validatators expect only the ScriptContext as on-chain parameter" | header:17-23 |

Net acceptance relation sentence present and **correct** (LIMITATIONS.md:42, CLG-17
requirement): RequireSignature exact; RequireAfter neither weaker nor stronger
(weaker on open@(t-1)/open@t, stronger on +inf-lower — my independent derivation
confirms both directions); the four inexpressible legs strictly weaker. No silent
simplification found; every dropped or deviating element has a limitations entry.

**Purpose (A9):** see Finding F1 — recorded `any` with verified pinned-code evidence,
divergence from the corpus row's "Spending" prose and the four sibling lanes disclosed
and deferred to controller ruling (CLG-18). Not a swap: the purpose-agnostic
`_ScriptInfo` head (artifact:124, 134) is exact under the recorded `any` reading and a
disclosed CU-201-pattern widening under a `spending` ruling (CU-201 .clog:25-31,
pilot r1 ACCEPT). Judged honestly recorded per the ask's purpose rule.

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned; no invented syntax, no cross-language
leakage, no pseudo-imports, no embedded UPLC (A3/A7):

- Skeleton artifact:99-104 mirrors the locked fixture:1-7 (`module/2` with export
  list → `use_module(cardano_plutus_v3)` → `plutus(v3)` → `export_validator/1` →
  `traversal_bound(tx_signer/2, signatories_of(1))` verbatim = fixture:7). No datum
  module: sanctioned skeleton note (source declares no spent datum; CU-201 .clog:44-46
  precedent). Module name = unit slug lowercase snake (CLG-02).
- LD-D3 directive declarations artifact:113-118 (`:- predicate/1`, `:- argument/4`,
  `:- determinism/2`) match the Phase 8 authority's example spellings character-shape
  for character-shape (LD-D3 text extracted this session); types `payment_key_hash`
  (LD-D3 example) and `integer` (CU-019:65). CLG-12 requires a LIMITATIONS note for
  these non-fixture-attested forms — present (LIMITATIONS.md:47).
- `out`/`semidet` combination for `deployed_require_after/1`: not in LD-D3's two
  examples, but attested in pilot-ACCEPTED CU-019:67-69 (`selected_create_product/1`,
  coverage.jsonl: "ACCEPT (pilot round 2)"). Checker treatment at the base commit is
  unobservable (route dies at parse) — disclosed (LIMITATIONS.md:47, 51).
- Clauseless deployment predicates: CLG-19.3 DO pattern (CU-019 `factory_owner/1`,
  declared at CU-019:70-72, clauseless, consumed at :95) — exact structural match.
- `_ScriptInfo` checked named ignore in the ScriptInfo position: CU-201 pattern
  (CU-201:63-66, pilot r1 ACCEPT); CLG-05 named-underscore convention; LD-D1 (named
  ignores do not bypass enclosing-schema validation).
- Two alternative clauses with one head: CLG-08 ("Alternative clauses are ordinary
  Prolog; a failing clause lets the next try", LD-D1 "Another clause may still
  succeed"). Discriminator in the body via which deployment relation is extended —
  coherent: within the artifact both relations are clauseless (entry rejects-all
  until deployment, disclosed LIMITATIONS.md:45); at deployment exactly one is
  extended, so at most one clause family can succeed and the `export_validator/1`
  semidet contract (LD-D1) is preserved.
- Bodies: `tx_signer/2` (fixture:18), `tx_validity_start/2` (fixture:19),
  `From >= Before` (fixture:20 `From >= Deadline`), comparison after both sides are
  ground (CLG-07): `From` bound by the relation, `Before` by the out-mode producer.
- `>=` family choice is the CLG-16-pinned opshin-inclusive mapping; the pin's cited
  ground CU-112 `.clog:92-93` verified (`tx_validity_start(TxInfo, From), From >=
  Deadline.`), and the closed arm of the source (source:99) is literally `>=`.
- Traversal bound is used (clause 1 calls `tx_signer/2`) → no LD-D2 unused-bound
  error; no bound needed for `tx_validity_start/2` (fixture declares none).
- Comments: percent-only, one `%` per line (CLG-01). The only `[` characters are in
  the `module/2` export list — the locked fixture's own spelling (fixture:1) and
  exactly what the pre-lock route rejects (see §6). No `->`, `;`, `!`, `once/1`,
  `findall/3`, negation, Mercury `pred … is …` lines, or any foreign-language
  spelling anywhere in the file (full read, artifact:1-139).

## 3. Idiomaticity (quality) — PASS, no findings

Layout mirrors the locked fixture (multi-line head, `) :-`, indented conjunction
bodies). Naming is Prolog-conventional and policy-descriptive (CLG-14):
`validate_script/1` after the source function, `deployed_require_signature/1` and
`deployed_require_after/1` after the source constructors `RequireSignature`/
`RequireAfter`; meaningful variables (`TxInfo`, `From`, `Required`, `Before` — `From
>= Before` reads "the validity start is not before the deployed threshold", parallel
to the fixture's `From >= Deadline`). The 97-line `%` header is longer than pilot
siblings (CU-019: 48 lines; CU-201: 50), but every block carries A2 leg-traceability
content and CLG-01 sets no cap; the technical narration follows the accepted CU-019/
CU-201 house style. Nothing to rewrite.

## 4. Honesty (blocking) — PASS (one minor conservative inaccuracy, F4)

Every testable claim in the header, SOURCE.md, and LIMITATIONS.md was checked against
primary evidence; results:

- Source-line citations (5-51, 8, 54-58, 57-58, 60-61, 62-79, 80-92, 93-105, 99,
  102-103, 104-105, 106-107, 111-116): all correct on full read of the pinned source.
- opshin citations: `__main__.py:210,234` (one on-chain ScriptContext param) ✓;
  `__main__.py:426` `purpose=(Purpose.any,)` ✓ — inside the `Command.build` branch
  and the **only** `purpose=` site in the file (grep); `builder.py:26-33` Purpose
  enum incl. `any = "any"` ✓; `builder.py:44` default `(Purpose.any,)` ✓;
  `builder.py:110/133` label only the datum/parameter blueprint entries "spending" ✓
  (LIMITATIONS.md:51); `builder.py:276` `Purpose.any: {"oneOf": [spend, mint, …]}` ✓.
- Precedent citations: CU-201 `_ScriptInfo` pattern + no-dead-fact + skeleton note ✓
  (CU-201 .clog:25-31, 37-39, 44-46); CU-019 factory_owner deployment pattern +
  no-call-site precedent ✓ (CU-019 .clog:24-31, 70-72, 95); CU-112 `>=` pin ground ✓
  (CU-112 .clog:92-93) and assert-message precedent ✓ (CU-112 LIMITATIONS.md:32);
  all three pilot artifacts are ACCEPT/accepted-pending-route per coverage.jsonl.
- Style/authority citations: CLG-04/05/06/07/08/15/16/17/19.2/19.3, LD-D1/D2/D3 —
  all consistent with `sections/cardalog.md` and the extracted Phase 8 LD-D text.
- Route claim: "the locked fixture itself fails today's check route … exit 1
  CLOG-LC2-E-PARSE" ✓ — reproduced this session (§6) and matches HARNESS.md:74.
- LIMITATIONS.md:49 lane-token disclosure is truthful: I verified all 24 W1
  `*.clog` headers carry the same `w1-cc-NNNN-cardalog` form (grep output retained).
- One inaccuracy found, in the conservative direction: LIMITATIONS.md:47 "the
  out/semidet shape is attested nowhere" — CU-019:67-69 attests it (pilot r2 ACCEPT).
  Under-claiming sanction for its own form is not an overstated fidelity claim, a
  missing limitation, or fake data → not a class-4 break; recorded as F4.
- VERIFICATION.md attributes the gate run to the controller-side mechanical gate and
  the lane claims it ran no route (SOURCE.md:32) — consistent with lane law; the
  recorded diagnostic is real (I reproduced it byte-for-byte).

## 5. License / provenance (blocking) — PASS (two controller-owned token notes, F2/F3)

- Header carries all twelve WORK-ORDER-TEMPLATE §7 keys, exact order, consecutive
  (artifact:1-12): unit-id, corpus-row CC-0111, source-repo `OpShin/opshin`,
  source-commit `870817746fecf13ac7d0bdea99ff3f35702c38ae`, source-path,
  source-sha256 (verified §0), `license: MIT`, purpose (F1), base-commit (verified
  against campaign.lock.json), date (F3), lane (F2), `reviewer: queued`.
- `reviewer: queued` is correct for a first-round artifact (CLG-19.1; the ask's
  rule: reviewer ids appear only on artifacts already through an earlier round —
  this one has none).
- License: MIT verified against the pinned tree — `LICENSE.txt` at the pinned commit
  is the MIT text ("Permission is hereby granted, free of charge…"); units.jsonl
  CC-0111 records `"license": "MIT"`. No GPL/AGPL exposure (A8 ✓).
- Provenance chain agrees end-to-end: header ↔ SOURCE.md ↔ units.jsonl row ↔
  coverage.jsonl row ↔ ask.

## 6. Parse evidence (blocking) — PASS; A6 CONFIRMED

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog:99:47-99:47: invalid character '['
EXIT=1
```

- Byte-identical to VERIFICATION.md's cardalog block (command via
  `_build/install/default/bin/cardalog`, exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic line), to coverage.jsonl's
  `diagnostic`, and to the ask's quoted diagnostic.
- The located position is truthful: artifact:99 is
  `:- module(cu111_opshin_example_simple_script, [validate_script/1]).` and column 47
  is its `[` — the locked fixture's own `module/2` export-list spelling (fixture:1).
- Route-is-pre-lock confirmed independently:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
FIXTURE_EXIT=1
```

  matching HARNESS.md:74's baseline exactly; fixture sha256 recomputed
  (`a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`) matches the
  style guide's record. The binary exists and ran; no missing/stale-executable
  symptom, so no such finding is recorded.
- **A6 determination: a6_confirmed = TRUE.** (a) Every locked-surface form the
  artifact uses is authority-sanctioned (§2, form by form, against the locked
  fixture, the Phase 8 LD-D text, the style guide, and pilot-ACCEPTED precedents
  CU-019/CU-201/CU-112); (b) the parse failure is reproduced above and logged in
  VERIFICATION.md. The artifact is to be recorded **accepted-pending-route**, never
  weakened toward the pre-lock surface (rubric §5; HARNESS.md A6 note).

## 7. Findings

- **F1 — non-blocking (class 1 A9 / class 5), controller ruling required.**
  Header records `% purpose: any` (artifact:8; purpose-agnostic `_ScriptInfo` head,
  artifact:124/134) while the corpus row's reason prose says "on-chain Spending"
  (units.jsonl CC-0111), the four sibling-language lanes recorded `spending`
  (SOURCE.md:20,26,38,44), and WORK-ORDER-TEMPLATE §7 says purpose comes from the
  row and "is never changed". The lane's `any` reading is **verified against the
  pinned opshin code**: `__main__.py:426` `purpose=(Purpose.any,)` is the sole
  `purpose=` site, inside the general `Command.build` branch; `builder.py:44` default
  `(Purpose.any,)`; `builder.py:26-33` enum. The source's `--force-three-params`
  note (source:111) does not resolve to a flag handler in the pinned `opshin/`
  package (grep found none; the flag appears only in `scripts/binary_size_tracker.py`
  as an extra_flag for a different contract). The divergence is fully disclosed with
  both readings and deferred to the controller per CLG-18 (LIMITATIONS.md:51). Under
  the `any` reading the head is exact; under a `spending` ruling the head is a
  disclosed CU-201-pattern widening (pilot r1 ACCEPT). Judged honestly recorded —
  not a fidelity break — but the unit-level purpose token must be ruled at
  integration; if the ruling is `spending`, the header token (and only then, the
  head-narrowing question) follows the ruling across all five lanes.
- **F2 — non-blocking (class 5), controller reconciliation item.** Lane token
  `w1-cc-0111-cardalog` (artifact:11) diverges from CLG-19.2's unit-based
  `wave-<unit-slug>-cardalog` and from coverage.jsonl's recorded lane
  `w1-cu-111-cardalog`. Disclosed with attribution to the authoring ask
  (LIMITATIONS.md:49); I verified the token form is uniform across **all 24** W1
  cardalog headers (grep), and the pilot reviews ACCEPTED the same cc-row-based
  header pattern (`pilot-cc-NNNN-cardalog` in CU-019/CU-112/CU-201 headers). A
  per-artifact revise round cannot fix a wave-wide controller-issued token; this is
  an integration-level reconciliation (align CLG-19.2, the work-order template, the
  headers, and coverage.jsonl), not an artifact defect.
- **F3 — non-blocking (class 5), controller reconciliation item.** Header
  `% date: 2026-09-22` (artifact:10) vs SOURCE.md:12 "Translation date: 2026-09-23"
  and coverage.jsonl `date: 2026-09-23`. Authoring landed in commit `6697c680e`
  (2026-09-23 13:03 +0900) after W1 selection `d22c4a3d6` (2026-09-23 09:36 +0900);
  artifact mtime Sep 23 11:42 +0900 = Sep 22 22:42 US-Eastern, so the token is
  timezone-defensible and is uniform across all 24 W1 cardalog headers (verified).
  All hash-checkable provenance fields are exact; no integrity concern; the campaign
  should settle on one date token convention.
- **F4 — non-blocking (class 4, minor accuracy, conservative direction).**
  LIMITATIONS.md:47 "the out/semidet shape is attested nowhere" is overbroad:
  CU-019:67-69 (`selected_create_product/1`, `out` + `semidet`) attests it in a
  pilot-ACCEPTED artifact; LD-D3's own examples indeed show only out/nondet and
  in/semidet. The error under-claims sanction for the artifact's own form (flags it
  pending-route) — the opposite of an honesty break. No correction required for
  acceptance; the controller may note the CU-019 attestation when the checker's
  out/semidet treatment is eventually exercised.
- **F5 — informational (class 6 / A6).** Parse rejection reproduced exactly
  (§6, exit 1, `CLOG-LC2-E-PARSE … 99:47-99:47: invalid character '['`); the locked
  fixture fails the same route at its own `[` (1:33) — the rejection is route
  evidence, not an artifact defect. a6_confirmed = true → **accepted-pending-route**.

## 8. Checks run (this session, exact commands)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-111-opshin-example-simple-script/CU-111-opshin-example-simple-script.clog` → `c973ef74…` ✓ (= ask, = coverage.jsonl).
2. `shasum -a 256 <corpus>/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/simple_script.py` → `768babf1…` ✓ (= ask, = header, = units.jsonl).
3. `_build/install/default/bin/cardalog check examples/…/CU-111-opshin-example-simple-script.clog` → exit 1, diagnostic as §6 ✓.
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `1:33-1:33 invalid character '['` ✓ (HARNESS.md:74 baseline).
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…` ✓ (style-guide record).
6. Full reads: source (117 lines), artifact (139 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md (CLG-01…CLG-19), HARNESS.md, WORK-ORDER-TEMPLATE.md §7, locked fixture, CU-019/CU-201/CU-112 `.clog`, FC05 dispatch.clog, FC00 port.clog.
7. Phase 8 authority: extracted LD-D1–LD-D4 text from `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (python tag-strip; sections at extracted lines 770-870).
8. Ledger reads (read-only, never written): `grep CU-111 corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (all five rows incl. lane `w1-cu-111-cardalog`, artifact hash, diagnostic); `grep CU-111 …/units.jsonl` (CC-0111 row); `grep CU-019|CU-112|CU-201 …/coverage.jsonl` (pilot verdicts); `cat …/campaign.lock.json` (base pin).
9. Pinned opshin verification (read-only): `sed -n '200,240p'`, `'360,435p'` `__main__.py`; `sed -n '20,50p'`, `'105,140p'`, `'270,280p'` `builder.py`; `grep -n purpose= __main__.py builder.py` (single site, :426); `grep -rn three.params opshin/` (absent from package); `head LICENSE.txt` (MIT); `grep -n 'def validator' simple_script.py vesting.py`.
10. `grep -hn 'tx_validity\|validity_end\|upper' test/family/locked_fc01/family_vesting_claim.clog examples/family/contracts/FC0*/cardalog/*.clog` → lower-bound views only; no upper-bound relation (grounds the RequireBefore fail-closed leg).
11. Wave-uniformity greps: `grep -HE '^% (lane|date):'` over all 24 W1 `*.clog` headers → all `w1-cc-NNNN-cardalog`, all `date: 2026-09-22`.
12. `git rev-parse HEAD`, `git branch --show-current`, `git log --format=… 6697c680e d22c4a3d6 e7d9a30f7`, `date` (dossier context).
13. `mkdir -p` of this dossier directory; writes limited to REVIEW.md + SHA256SUMS inside it.

## 9. What I did NOT check

- The W1 authoring lane's ask/work-order text (not in the repo): the "ask directs the
  lane token verbatim" attribution rests on LIMITATIONS.md:49 plus the verified
  wave-wide uniformity, not on a committed work order.
- The translator's self-report — absent by bias control; not requested, not
  reconstructed.
- Checker semantic phases (clause-head schema checks, mode/determinism validation,
  traversal-bound resolution, LD-D2/LD-D3 behaviors incl. out/semidet treatment):
  the base-commit route terminates at parse (CLOG-LC2-E-PARSE), so semantics are
  unobservable; nothing beyond parse was exercised.
- Other cardalog subcommands (`plan`/`compile`) — not run; HARNESS.md names `check`
  as the cardalog syntax route and the ask named exactly that command.
- No build was run (prohibited by the ask). The pre-existing binary
  `_build/install/default/bin/cardalog` (symlink dated Sep 13) executed and produced
  the exact recorded diagnostic; no missing/stale-executable symptom to record.
- Sibling-language artifacts of CU-111 (`.abas`, `.cabol`, `.karda`, `.pascard`):
  outside this single-artifact review; consulted only via SOURCE.md/LIMITATIONS.md
  entries and coverage.jsonl rows for the purpose-token reconciliation (F1).
- Upstream network verification that commit `870817746fec…` exists in OpShin/opshin:
  the read-only corpus snapshot at that path is the source of record and its file
  hash matches every campaign record.
- Corpus code was never executed; the corpus root was never written.

## 10. Verdict

**ACCEPT** (zero blocking findings in all six classes). Record the coverage row as
**accepted-pending-route** with `a6_confirmed = true`; re-verify at the wave
integration gate per HARNESS.md. Controller follow-ups, none requiring a revise
round for this artifact: F1 purpose ruling (CLG-18, unit-level across five lanes),
F2/F3 wave-wide lane/date token reconciliation, F4 attestation note.
