# VERDICT: ACCEPT — CU-038-cardano-foundation-template-upgradable-p × adabasic (W1 RE-REVIEW round 2, FINAL)

- reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session
  model), fresh context — interim reviewer per the user's 2026-09-23 directive while the
  qwen3.8-max quota is exhausted (resets 2026-10-04 16:00 UTC); same review laws (fresh context per
  review, reviewer never the author, verdicts ACCEPT | REVISE | REJECT with evidence)
- dispatch date: 2026-09-22 (W1 round-2 series); session executed 2026-09-24 host time
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- round-1 dossier: `reviews/w1-r1/CU-038-cardano-foundation-template-upgradable-p-adabasic/`
  (verdict REVISE, qwen3.8-max, findings F-1/F-2 — both class-5 header-data corrections)
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.abas`
  sha256 `d28c82de4a35db05fc5088f677211a4ed37b82e65c602aa189f3dd803fa70f34` — **verified by my own
  `shasum -a 256` this session; matches the dispatch value and the re-stamped coverage.jsonl row**;
  working tree is clean for the unit directory (`git status --porcelain` → empty, my run)
- a6_confirmed: **true** — (a) every locked-surface form the artifact uses is
  fixture/Phase-8/style-guide sanctioned (§2, each sanction verified by me this session), and (b)
  the route parse failure is reproduced by me byte-for-byte and logged in VERIFICATION.md and
  coverage.jsonl (§6). Controller disposition: **accepted-pending-route**.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w1-r2/CU-038-cardano-foundation-template-upgradable-p-adabasic/`). No
  campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or locked-surface-migration file
  was created, modified, or staged; the artifact and its companions were not modified; no corpus
  code executed (corpus files read and hashed only); git used read-only (`show`, `diff`, `log`,
  `status --porcelain`); no `dune build`/`make` run (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).

## Dossier provenance note (superseded prior round-2 draft)

This dossier directory already contained a `REVIEW.md`/`SHA256SUMS` pair authored by
**qwen3.8-max** (host mtimes 2026-09-23 23:50/23:51) from the earlier round-2 run that was stopped
mid-flight at the quota exhaustion. Per this review ask — which names this dossier path and
GLM-5.3-Flash as the reviewer identity, with the ledger still recording this cell's round-2 as
queued — those files were **replaced** by this GLM-authored review. For the honesty record: all of
my evidence-gathering (hashes, full reads, gate run, ledger reads, precedent and sibling checks)
and my verdict derivation were completed **before** the pre-existing file was discovered (my first
write attempt surfaced it); I then read it and surveyed the `w1-r2/` directory to establish the
campaign pattern (sibling GLM reviews landing 2026-09-24 16:19-16:33 replace the same run's
drafts, e.g. CU-037-adabasic and CU-038-cardalog, each with a provenance note). **No claim, check,
census, or evidence was adopted from the pre-existing draft**; every fact below rests on my own
runs this session (§7). Of the superseded pair, the `SHA256SUMS` file was hash-pinned by me
immediately before replacement (`e57b4d8f…`, my shasum), and it self-pins the superseded
`REVIEW.md` as `76f5381f…`; the superseded `REVIEW.md` bytes themselves were replaced before I
hash-pinned them, so that self-pin is recorded as-found and is not re-verifiable by me. Their
verdict happened to agree with mine (ACCEPT, a6 true) — corroboration, not proof; it played no
role in the derivation.

## 0. Round-1 corrections — verified applied exactly; body untouched

The round-1 dossier pinned the pre-revision artifact at sha256
`9acab2ab32cb275d8e015af4210633cd470af98cc2c32b6f47646f464875b54d`. My verification:

- `git show 6697c680e:examples/…/CU-038-….abas | shasum -a 256` →
  `9acab2ab32cb275d8e015af4210633cd470af98cc2c32b6f47646f464875b54d` — the committed round-1 bytes
  are exactly the pinned ones, so the diff base is provably what round 1 reviewed.
- `diff` of those bytes against the revised artifact → **exactly two changed lines, nothing else**:
  ```
  10,11c10,11
  < ' date: 2026-09-22
  < ' lane: w1-cc-0038-adabasic
  ---
  > ' date: 2026-09-23
  > ' lane: w1-cu-038-adabasic
  ```
- **F-1 applied exactly**: `.abas:11` now `' lane: w1-cu-038-adabasic` = the coverage.jsonl row's
  `"lane": "w1-cu-038-adabasic"` (my read, coverage.jsonl:91); unit-based, the pattern ABA-24(2)
  requires (`sections/adabasic.md:402-404`).
- **F-2 applied exactly**: `.abas:10` now `' date: 2026-09-23` = SOURCE.md:12 ("**Translation
  date:** 2026-09-23") and the coverage row (`"date": "2026-09-23"`).
- Round 1's do-not-change instruction was honored: the policy body (73-112) and the rationale
  banner are byte-identical to round 1; line 74 is still `TARGET PlutusV3`, so the logged
  diagnostic stays representative.
- Round 1's follow-ups were done: coverage.jsonl:91 re-stamped with the revised sha256
  `d28c82de…`, `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, the same 74:1
  diagnostic, `"revision": "w1-r1-revise (2026-09-23)"`, `"review": "REVISE (W1 round 1) —
  corrections applied; round-2 re-review queued"`; VERIFICATION.md regenerated (":3 `date:
  2026-09-23 (regenerated after W1 revise round 1)`").
- Companion drift since round 1 (other cells' corrections, expected): my `diff` of
  `6697c680e:` LIMITATIONS.md vs current touches **only cardalog and pascard sections** (zero
  hunks in the adabasic section, lines 7-21); VERIFICATION.md's diff touches only its date line
  and the **pascard** block (exit 0 parsed-clean). SOURCE.md and the four style authorities are
  byte-identical to the round-1 SHA256SUMS pins (my shasum: SOURCE.md `4ed6fec4…`, fixture
  `964b9604…`, adabasic.md `a7f5bde4…`, rubric `cf881b7a…`, PHASE8 HTML `454ed2ab…`).

## 1. Fidelity (blocking) — PASS, zero findings

Corpus source read **in full** (105 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala`,
sha256 `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — matches the dispatch,
header :6, SOURCE.md:9, and the catalogue row (my `shasum -a 256`).

Leg-by-leg trace (source lines from my full read → artifact/LIMITATIONS disposition):

| Source leg | Lines | Disposition | Recorded |
|---|---|---|---|
| `ProxyDatum(logicHash: ValidatorHash, owner: PubKeyHash)` | :26 | shape documented (header :64-71); fields PascalCased, stand-in module | bullet 9 |
| `ProxyRedeemer` enum, exactly two variants `Call` / `Upgrade(newLogicHash)` | :28-31 | `SELECT CASE REDEEMER` with `CASE Call` / `CASE Upgrade` / totality `CASE ELSE` (`.abas:84-110`) | header :17-18, :108 |
| datum decode `getOrFail(MissingDatum).to[ProxyDatum]` | :49 | expressed: `DIM ProxyState AS ProxyDatum = Ctx.Datum` (`.abas:82`); malformed/missing datum rejects at the DIM per ABA-07 | header :79-81 |
| own-input lookup + single-proxy-input double-satisfaction guard | :51,:56-59 | inexpressible (no input enumeration); subsumed by reject-all; source's attacker-sweep comment :53-55 verified | bullet 3 |
| continuation output at own address | :61-65 | inexpressible (no output access); fail closed | bullet 4 |
| continuation inline-datum requirement | :67-69 | inexpressible (no output-datum access); fail closed | bullet 4 |
| value preservation equality | :71-74 | inexpressible (no value access); fail closed | bullet 5 |
| Call: withdrawal from `ScriptCredential(d.logicHash)` | :77-80 | inexpressible (no withdrawal access); Call arm `REJECT "call cannot be verified"` (`.abas:96`) | bullet 2 |
| Call: continuation-datum equalities (LogicHashChanged, OwnerChanged) | :83-84 | inexpressible; fail closed | bullet 6 |
| Upgrade: `tx.isSignedBy(d.owner)` | :88 | expressible (`IN Ctx.Signers` exact — pin verified below) but deliberately not kept live; arm `REJECT "upgrade cannot be verified"` (`.abas:106`) | bullet 8 + header :46-57 |
| Upgrade: continuation-datum equalities (LogicHashMismatch, OwnerChanged) | :91-92 | inexpressible; fail closed | bullet 6 |
| redeemer payload `newLogicHash` | :31 | unreadable (no payload binding beyond bare SELECT CASE, ABA-20 row 2) | bullet 7 |
| failure-message strings (10 `inline val`s) | :95-104 | reworded as quoted REJECT strings; policy content preserved | bullet 10 |

- **No silent simplification**: every dropped leg has a LIMITATIONS entry whose source lines match
  my read; every source-line citation in the artifact banner (:14-71) and body comments (:79-81,
  :86-95, :98-105, :108) verified accurate against my read — including `:41-105` (the `object
  ProxyValidator` span), `:28-31` (exactly two variants), `:79-80` (credential construction +
  `tx.withdrawals.getOrFail`), `:56-74` (shared-guard range).
- **Purpose never swapped** (A9): the file defines only `ProxyValidator.spend` (source :43-48) —
  spending; header :8 `purpose: spending`; catalogue row CC-0038 `on_chain: true`. The stake-side
  logic script is a separate validator absent from this source file; header :41-44 correctly
  describes the withdrawal ceremony as Call's authorization root, not as a second purpose.
- **Rung (b) is the correct ABA-22 rung**: accepting Upgrade on the owner signature alone (rung a)
  would authorize exactly the transition the source forbids — the source's own comment :53-55
  warns extra value "would be swept off to the attacker", and `ValueMustBePreserved` (:71-74) /
  `OwnerChanged` (:92) are inexpressible; accepting Call would spend without the live logic's
  approval (:77-80). Fail-closed ladder = ABA-22's sanctioned DO shape (CU-017 `.abas:48,57,63,65`
  — I re-read those bytes this session: `REJECT "recipient deposit cannot be verified"` /
  `"cancel trade cannot be verified"` / `"complete trade cannot be verified"` / CASE ELSE
  `"unsupported redeemer"`).
- **Net acceptance relation stated and correct** (ABA-22's hard requirement): header :59-62 and
  LIMITATIONS bullet 1 — "strictly stronger — accepts nothing where the source accepts verified
  Call and owner-signed value-preserving Upgrade spends". ∅ ⊊ source-accepts ⇒ strictly stronger. ✓
- **Dead-REQUIRE omission is reasoned and precedented**: a `REQUIRE` ahead of an unconditional
  `REJECT` has no runtime effect; sibling precedent real — CU-037's bytes (my read): "The one
  conjunct this surface could spell -- the old owner's signature … is not kept as a live REQUIRE,
  because accepting a rotation on a partial check would be fail-open". ✓
- **Library-pin claim verified**: "Scalus isSignedBy is signatories.contains; pinned library copy
  scalus3/scalus ea3f939b, v3 Contexts.scala:1093-1094" — my `sed -n '1088,1098p'` of
  `repositories/scalus3/scalus/ea3f939bdc3b/…/v3/Contexts.scala` shows exactly
  `def isSignedBy(pubKeyHash: PubKeyHash): Boolean =` / `self.signatories.contains(pubKeyHash)`. ✓
- **ABA-24(3) non-applicability verified**: `spend(datum, redeemer, tx, ownRef)` (source :43-48)
  takes no parameter beyond the datum — no relocation applies (header :28-29). ✓

## 2. Surface legality (blocking) — PASS, zero findings; A6 condition (a) confirmed form-by-form

| Artifact form (lines) | Sanction (verified this session) |
|---|---|
| `'`-comment provenance block + rationale banner (1-71) | fixture :9 comment form; ABA-02/ABA-18; Phase 8 LD-A3 "AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected" (found verbatim in my extraction) |
| `CONTRACT FamilyUpgradableProxy` / `END CONTRACT` (73,112) | fixture :1,:15; ABA-01 linear skeleton |
| `TARGET PlutusV3` (74) | fixture :2; ABA-03; my HTML grep found "AdaBasic LOCKED CONTRACT FamilyVestingClaim TARGET PlutusV3 USES VestingDatumV1 … DIM ClaimDatum AS VestingDatum = Ctx.Datum" and "TARGET PlutusV3 selects the versioned ledger ABI" |
| `USES ProxyDatumV1` (75) | fixture :3 (`USES VestingDatumV1`); ABA-03 one module per line |
| `VALIDATOR Proxy` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (77,78,111) | fixture :5-6,:14; ABA-04 |
| `DIM ProxyState AS ProxyDatum = Ctx.Datum` (82) | fixture :7 (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`); ABA-07; `USES XV1`→`AS X` is the fixture's own stripped pattern — and the exact spelling CU-037's round-1 F-2 corrected *to*, citing this artifact as the decisive precedent |
| `SELECT CASE REDEEMER` / `CASE Call` / `CASE Upgrade` / `CASE ELSE` / `END SELECT` (84-110) | Phase 8 LD-A4 supplemental example, found verbatim ("SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT \"refund is unavailable\" CASE ELSE REJECT \"unsupported redeemer\" END SELECT"), plus "SELECT CASE keeps an explicit CASE ELSE when totality requires it. The compiler never manufactures a branch."; ABA-12 |
| `REJECT "…"` quoted, no numeric codes (96,106,109) | LD-A4; ABA-06; same idiom as ABA-22's CU-017 DO ladder |
| bare `REDEEMER` selection, no payload binding | ABA-20 row 2 ("Use only the LD-A4 shape") — correct, `newLogicHash` has no sanctioned carrier |

- **No invented syntax**: full read — no `WITH`, no `MATCH`/`WHEN`, no `TRANSACTION_*`, no
  loops/`SUM`/`WHILE`/`DO`, no in-file `TYPE`/`ENUM`/`CONST`, no `REQUIRE … ELSE`, no numeric
  REJECT, no `_` continuation, no invented `Ctx.*` member in code (`Ctx.Datum` is the fixture's
  own DIM source; `Ctx.Signers` appears only inside a prose comment, never as code).
- **No cross-language leakage / pseudo-imports / embedded UPLC** (A7); single locked surface
  throughout (ABA-19); no weakening to `TARGET Cardano.PlutusV3` (ABA-03 DON'T).
- **`USES ProxyDatumV1` stand-in**: my `grep -rl "VestingDatumV1\|ProxyDatumV1" src/` → zero hits;
  no schema product resolves at this base — for this module *or the fixture's own*. Disclosed at
  `.abas:64-66` and LIMITATIONS bullet 9. Uniform, disclosed campaign-infrastructure gap; not a
  fabrication by this lane; not a legality defect of this cell.
- **Route behavior judged as evidence, not the legality test** (rubric §5; dispatch A6 clause):
  line 74 is the fixture-spelled locked form; at base the route rejects the locked fixture itself
  (`sections/adabasic.md:29-33`). The `CASE Call` label is a nominal constructor selection in the
  LD-A4 shape — no adabasic authority reserves it — and the route never reaches it (fails at :74);
  A3 is judged by sanction, and no weakening is requested or permitted.

## 3. Idiomaticity (quality) — PASS, zero findings

- **Naming (ABA-17)**: `CONTRACT Family<Unit><Phrase>` = `FamilyUpgradableProxy`; single PascalCase
  role validator `Proxy`; short `Ctx`; PascalCase typed local `ProxyState`; PascalCase datum fields
  in comments (LogicHash, Owner); keywords UPPERCASE.
- **Layout (ABA-18)** — my python audit of all revised bytes: ends with newline, 112 wc-style
  lines, **0 tabs, 0 trailing-whitespace lines, 0 indent violations** (every body line a multiple
  of four); one statement per line; apostrophe comments carry rationale + source citations (ABA-10
  spirit).
- **Reads like the accepted exemplars**: same skeleton as the locked fixture; same REJECT-ladder
  idiom and "<arm> cannot be verified" / `CASE ELSE "unsupported redeemer"` pattern as the
  r1-ACCEPTed CU-017 (ABA-22 DO exemplar, bytes re-read); per-arm source-trace comments like
  sibling CU-037. After the r1 revises, both this artifact and CU-037 spell `USES ProxyDatumV1` +
  `DIM … AS ProxyDatum`, so the unit tells one datum-shape story.
- Header prose block (:14-71) is dense but is sanctioned-comment-form provenance/rationale
  carrying the ABA-22/ABA-24 disclosures the rules require, matching sibling practice. Not a
  finding.

## 4. Honesty (blocking) — PASS, zero blocking findings; three non-blocking notes

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited against reality
(none credited as proof; the translator's self-report is not in the repo and was not requested or
reconstructed):

- **VERIFICATION.md adabasic block is not fabricated**: my own gate run (§6) reproduced exit 1 and
  the first diagnostic line byte-for-byte; the file records command, date ("regenerated after W1
  revise round 1"), and the surface-baseline pin `2c2700dcc…` (A5). Its preamble correctly
  reserves `accepted-pending-route` to senior review — conferred here.
- **coverage.jsonl:91 agrees** with VERIFICATION.md and my run on every field (sha256, lane, date,
  diagnostic, `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`,
  `state: mechanical-gate-passed`, `revision: w1-r1-revise`).
- **SOURCE.md A1 dataset**: row CC-0038, "Architecture pattern / W1", repo, pin `cbc86fc5…`, path,
  sha256, license MIT, base commit, translation date 2026-09-23 — all match the
  catalogue/units rows, the dispatch, and my independent hashes.
- **CU-037 precedent claims** (dead-REQUIRE choice; shared module name `ProxyDatumV1`) — verified
  in CU-037's current bytes and its r1-to-r2 diff.
- **Scalus `isSignedBy` pin** — verified (§1).
- **Rule citations** (ABA-08 two sanctioned context members; ABA-20 rows; ABA-22 rungs;
  ABA-24(3)) — all match `sections/adabasic.md` as written (my full read).
- **Net-relation sentence** present and analytically correct.
- **N-1 (note; carried from r1, unchanged):** LIMITATIONS "Lane uncertainties" still says the
  stripped DIM spelling is the "15/17 sibling convention". The count remains not reproducible
  against the tree (r1 census: 24 stripped / 1 full of 25; CU-037 has since been reconciled to
  stripped). The direction holds even more strongly now; the figure sits in an explicitly hedged
  uncertainty paragraph and no decision rests on it. Not honesty-blocking.
- **N-2 (note; carried from r1, unchanged, overtaken by events):** LIMITATIONS bullet 19 and the
  uncertainties paragraph say "Parse route not run (ask forbids parsers/builds):
  accepted-pending-route pending controller verification" — true as the lane's authoring-time
  record; the controller has since run the gate (VERIFICATION.md regenerated, coverage re-stamped)
  and this review supplies the A6 determination. Hedged; claims no executed check and no conferred
  verdict; no fake data.
- **N-5 (note; new this round, resolved staleness):** the uncertainties paragraph says "sibling
  CU-037 spells the DIM type AS ProxyDatumV1 — … controller may reconcile at acceptance". Accurate
  when written (CU-037 r1 bytes; round-1 review verified it at CU-037 `.abas:70`), and the
  anticipated reconciliation **happened**: CU-037's own r1 dossier issued F-2 ("artifact line 70 →
  `DIM ProxyState AS ProxyDatum = Ctx.Datum`", citing CU-038 `:82` as the decisive precedent), and
  my `git diff 6697c680e fccd5ef18` on CU-037 `.abas` shows the DIM line changed (CU-037 sha now
  `5746e59c…`, my shasum). The note is stale-but-superseded in a controller-assembled document
  outside this artifact's bytes and outside my write set; the artifact itself makes no false
  sibling claim (`.abas:68-71` says only that the module name matches and that *this lane* spells
  the type ProxyDatum — both true before and after). ABA-21's stale-justification blocker does not
  apply: nothing is a justification contradicted by *this artifact's own bytes*, and no recorded
  choice was superseded — the discrepancy was resolved in the sibling. Recorded so the controller
  may update the sentence at integration; demanding it now would manufacture a third revise round,
  which L-5 forbids and round 1 explicitly warned against ("resist over-correction").
- SOURCE.md "Provenance verified by lane: yes" is a lane-process claim I cannot test (self-report
  absent by design); the underlying provenance facts are independently true, so nothing rests on
  it.

## 5. License/provenance (blocking) — PASS, zero findings (r1 F-1/F-2 resolved)

Header field-by-field (`.abas:1-12`) against the dispatch, the catalogue/units rows, and my own
hashes:

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-038-cardano-foundation-template-upgradable-p | ✓ |
| corpus-row | CC-0038 | ✓ (dispatch + catalogue `contract_id`) |
| source-repo | cardano-foundation/cardano-templates | ✓ |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | ✓ |
| source-path | upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala | ✓ |
| source-sha256 | 6ea10206…5802f2f | ✓ **my shasum of the corpus file matches** |
| license | MIT | ✓ (catalogue row `"license": "MIT"`; no GPL/AGPL concern, A8) |
| purpose | spending | ✓ (A9; source spending-only, §1) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ (dispatch pin) |
| date | 2026-09-23 | ✓ **r1 F-2 applied** (= SOURCE.md:12, coverage row, commit timeline) |
| lane | w1-cu-038-adabasic | ✓ **r1 F-1 applied** (= coverage row; ABA-24(2) unit-based form) |
| reviewer | queued | ✓ correct — see below |

- **Reviewer-field determination (ask clause 5).** The header reads `' reviewer: queued`. The style
  authority is decisive: ABA-24(1) (`sections/adabasic.md:399-402`) — the key "is written `queued`
  by lanes and filled ONLY by the controller, per A11/A12, **after ACCEPT** … never self-fill" —
  and the ABA-02 template (:82) glosses it "`<reviewer id, updated at acceptance>`". This artifact
  has been through round 1 but has **not** been accepted (round-1 verdict REVISE; acceptance is
  pending this re-review), so `queued` is the correct current value; a revise lane stamping an id
  would violate ABA-24(1). Campaign practice agrees with the law rather than the reverse: my read
  of the ledger shows the controller records reviewer tokens in **coverage.jsonl** rows (e.g. the
  round-1 ACCEPTs for this unit's cabol/karda carry
  `"reviewer": "qwen3.8-max/w1-r1/CU-038-…-cabol|karda"`), not by pre-filling artifact headers, and
  review-log.jsonl has **no adabasic ACCEPT** for CU-038 (its 5 CU-038 rows: 3× REVISE including
  adabasic, 2× ACCEPT cabol/karda, all round-1 qwen3.8-max). I read the ask's
  "queued-plus-reviewer-id on artifacts already through an earlier review round" as tolerating an
  id annotation where one legitimately exists post-ACCEPT — not as requiring lanes to self-fill
  pre-acceptance, which ABA-24(1) forbids. Bare `queued` passes; recorded explicitly so the
  reading is auditable.
- Lowercase header key spellings differ from ABA-02's illustrative template casing, but ABA-02
  says the keys are "campaign metadata convention … not language syntax"; round 1 examined and
  cleared this as established accepted practice. I concur — not a finding.
- SOURCE.md carries the same A1 dataset correctly; no companion correction needed.

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced on the revised bytes

- My run, from `/Users/angerman/Projects/zw3rk/cabol` (no build; pre-existing installed binary, as
  the dispatch prescribes):
  ```
  _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.abas
  → examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.abas:74:1: [ABAS-E2101] TARGET requires a dotted target name
  → EXIT=1
  ```
  **Byte-identical** to VERIFICATION.md's recorded diagnostic (:14), the coverage.jsonl:91
  `diagnostic`, and the dispatch's pinned first diagnostic line; exit 1 and mechanical state
  `parse-rejected-route-prelock` match.
- Line 74 is `TARGET PlutusV3` (my python byte audit) — the fixture-spelled locked form, so the
  rejection is the pre-lock route meeting the locked surface: evidence, not a defect (rubric §5;
  `sections/adabasic.md:29-33`).
- VERIFICATION.md records command, exit, state, diagnostic, date, and the surface-baseline pin
  (A5) on the revised bytes; nothing unlogged, no failure hidden. The other four languages' blocks
  were read for context but are outside this cell's mandate (not re-run).
- **A6 determination: confirmed** — (a) every used form is sanctioned (§2 table, each sanction
  verified by me this session), (b) the failure is reproduced by me and logged in VERIFICATION.md
  and re-stamped in coverage.jsonl. Both rubric-§5 conditions hold ⇒ the controller records
  **accepted-pending-route**.

## 7. Checks run (all executed this session; commands verbatim)

1. `shasum -a 256` on the artifact → `d28c82de…` (matches dispatch) and on the corpus source →
   `6ea10206…` (matches dispatch + header + SOURCE.md + catalogue row).
2. `git show 6697c680e:<artifact> | shasum -a 256` → `9acab2ab…` (round-1 pin), then `diff` of
   those bytes vs the revised artifact → only lines 10-11 changed (F-2 then F-1).
3. Full reads: corpus `.scala` (105 lines), revised `.abas`, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, round-1 `REVIEW.md` + `SHA256SUMS`, `sections/adabasic.md` (complete, incl.
   v1.1 ABA-21..24), REVIEW-RUBRIC.md (complete), locked fixture
   `test/family/locked_fc01/family_vesting_claim.abas` (complete).
4. `_build/install/default/bin/adabasic parse <artifact>; echo EXIT=$?` → the 74:1 ABAS-E2101
   diagnostic + `EXIT=1` (byte-identical to the logged line).
5. python tag-stripped extraction + greps over `PHASE8-DESIGN-ACTIONS.html` → LD-A4
   `SELECT CASE REDEEMER … CASE ELSE REJECT "unsupported redeemer" END SELECT` verbatim; LD-A3
   "AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected" verbatim;
   the "AdaBasic LOCKED CONTRACT FamilyVestingClaim TARGET PlutusV3 USES VestingDatumV1 …"
   golden text; "TARGET PlutusV3 selects the versioned ledger ABI"; "The compiler never
   manufactures a branch".
6. python byte audit of the revised artifact: ends-with-newline, 112 wc-style lines, line 74 =
   `TARGET PlutusV3`, lines 10/11/12 = `' date: 2026-09-23` / `' lane: w1-cu-038-adabasic` /
   `' reviewer: queued`, 0 tabs, 0 trailing-whitespace, 0 indent violations.
7. Ledger reads (READ-ONLY, nothing written): coverage.jsonl CU-038 rows (all five languages;
   adabasic row re-stamped with the revised sha + `revision: w1-r1-revise`),
   review-log.jsonl (5 CU-038 rows: 3 REVISE incl. adabasic, 2 ACCEPT cabol/karda, all round-1
   qwen3.8-max; no adabasic ACCEPT), catalogue-map.jsonl + units.jsonl CC-0038 rows (MIT,
   Architecture pattern, W1, `on_chain: true`, provenance match).
8. `sed -n '1088,1098p'` on pinned scalus `ea3f939bdc3b`
   `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala` →
   `isSignedBy` = `signatories.contains` at :1093-1094.
9. Precedent reads: CU-037 `.abas` current bytes (dead-REQUIRE rationale; `DIM … AS ProxyDatum`);
   `git diff 6697c680e fccd5ef18` on CU-037 `.abas` (its own r1 F-1/F-2 applied, DIM spelling
   changed to `AS ProxyDatum`); CU-037's w1-r1 dossier §F-2 text (which cites CU-038 `:82` as
   precedent); CU-017 `.abas:45-66` REJECT ladder bytes.
10. `grep -rl "VestingDatumV1\|ProxyDatumV1" src/` → no hits (no schema product resolves at base).
11. `git log --oneline -3 -- <artifact>` → authored in `6697c680e`, revised in `fccd5ef18`;
    `git status --porcelain` on the unit directory → clean (working tree = HEAD).
12. `shasum -a 256` of SOURCE.md / LIMITATIONS.md / VERIFICATION.md / fixture / adabasic.md /
    rubric / PHASE8 HTML vs the round-1 SHA256SUMS pins (SOURCE.md + 4 authorities unchanged;
    LIMITATIONS/VERIFICATION regenerated as expected), plus `diff` of round-1 vs current
    LIMITATIONS.md (adabasic section unchanged) and VERIFICATION.md (adabasic block unchanged;
    pascard block updated by its own cell).
13. `ls` survey of `reviews/w1-r2/` (50 cell dirs = the round-1 REVISE count) and reviewer-identity
    greps of sibling dossiers — to establish the supersession pattern for the provenance note
    above (campaign context only; no sibling dossier's content used as evidence).

## 8. What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/cardalog/karda/pascard diagnostics
  were read but **not re-run** — outside this cell's mandate; each is its own review cell).
- `scripts/test/family/check_locked_fc01_sources.py` drift gate — not run; I verified the
  fixture's sha256 directly against the style-guide pin instead.
- No `dune build`/`make`/test suites (barred by the dispatch). The parse gate used the
  pre-existing `_build/install/default/bin/adabasic`; binary freshness not independently
  established beyond it producing the exact logged diagnostic on the revised bytes.
- Lane-process claims resting on the absent self-report (SOURCE.md "Provenance verified by lane:
  yes"; the origin of the 15/17 census figure) — untestable by design (bias control).
- Semantic equivalence is my manual analysis of two policy texts, not a machine-checked proof (no
  compiler resolves the locked surface at base).
- `waves/W1-selection.md` — not opened; wave/category taken from the catalogue/units rows, which
  agree with SOURCE.md.
- The filled work orders the authoring and revise lanes received (not in the repo).
- I did not re-derive or adopt any check from the superseded qwen draft in this directory (e.g. I
  did not run its all-corpus reviewer-line or USES/DIM censuses); my §5 reviewer-field and datum-
  spelling determinations rest on the style-guide text, the ledger rows, and the CU-037 diff I ran
  myself.

## 9. Findings summary

| id | class | severity | summary |
|---|---|---|---|
| — | 1 fidelity | none | every leg traced or recorded; rung (b) correct; net relation correct; all line refs and pins verified |
| — | 2 surface legality | none | every form fixture/LD-A3/LD-A4/ABA-sanctioned; no invented syntax; no leakage |
| — | 3 idiomaticity | none | ABA-17/18 clean; reads like the accepted exemplars; 0 layout violations |
| N-1 | 4 honesty | note (carried) | "15/17 sibling convention" figure not reproducible; direction holds (and CU-037 has since been reconciled); hedged paragraph |
| N-2 | 4 honesty | note (carried) | "accepted-pending-route pending controller verification" phrasing overtaken by events (gate re-run; A6 conferred here); no fake data |
| N-5 | 4 honesty | note (new) | stale sibling cross-reference: CU-037 now spells `AS ProxyDatum` after its own r1 F-2 (which cited this artifact as precedent); under-claiming, hedged, resolution anticipated; artifact bytes make no false claim; controller may update at integration |
| — | 5 license/provenance | none | r1 F-1/F-2 applied exactly; all A1 fields verified; `reviewer: queued` correct per ABA-24(1) + ABA-02 template + ledger practice |
| — | 6 parse evidence | none | gate reproduced byte-identically on the revised bytes; A5/A6 hold |

**Zero blocking findings in all six classes; both round-1 corrections applied exactly with the
body untouched ⇒ ACCEPT (rubric §2: "zero findings in all six classes: the artifact stands
as-is").** With `a6_confirmed = true` and the route rejecting at exit 1 on the sanctioned locked
form, the controller records **`accepted-pending-route`**. Revise-round budget (L-5, max 2): one
round consumed; none needed now. Notes N-1/N-2/N-5 concern the controller-assembled
LIMITATIONS.md, are non-blocking, and require no artifact change; they are flagged only so the
record is not read as endorsing the stale counts/wording.
