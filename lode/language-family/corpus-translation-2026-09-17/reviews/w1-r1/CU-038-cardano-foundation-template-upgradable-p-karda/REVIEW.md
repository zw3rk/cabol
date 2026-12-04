# Senior review (W1 round 1) — CU-038-cardano-foundation-template-upgradable-p × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The pre-lock route rejects the artifact at the campaign base
commit (`karda check` exit 1, diagnostic reproduced by me byte-identical to
`VERIFICATION.md:35` **and** to the locked fixture's own baseline rejection), so
the recording is **accepted-pending-route** per rubric §5 and the ask's verdict
law. Six non-blocking observations (§8) are controller-side or completeness
notes; **none requires an artifact line change**, and none is a class-4 trigger.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.karda`
  (sha256 `2d2bacadf7e8f8dbf3efe2c20d98140e21c87c4b016d64d15d6be64fed78902a` — verified by me, matches the ask's value and the `coverage.jsonl` CU-038 karda row)
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala`
  (sha256 `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — verified by me against the corpus-body copy, matches the ask and `units.jsonl`)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes, verdict law, §5 A6 caveat)

The translation is a **single-require owner-signature policy** (rung (a)
expressible-subset, KRD-17) of the Scalus upgradeable-proxy spending validator:
of the source's guard set exactly one conjunct survives
(`tx.isSignedBy(d.owner)`, source :88, rendered with the source's own verbatim
failure message from :102); every other leg — redeemer dispatch, the
logic-invocation withdrawal, the single-proxy-input double-satisfaction guard,
the continuation-output/inline-datum/value-preservation legs, and all
continuation-datum equalities — is inexpressible on the locked Karda surface and
is recorded, with source line cites, in the artifact header (:27–84) and
`LIMITATIONS.md` karda section (:52–66). The recorded net acceptance relation
("neither weaker nor stronger": weaker on Upgrade accepts, incomparable on Call)
is **correct under my own independent derivation** (§2, class 1).

---

## 0. Reviewer identity and bias control

- Reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh; dispatch identity date 2026-09-22; session executed 2026-09-23
  (host date). W1 review round 1 (campaign plan T-14/T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer ≠ author; no ledger,
  artifact, source, or `examples/corpus-idiomatic/` file was modified; the only
  writes are this REVIEW.md and SHA256SUMS in this dossier.
- The translator's self-report is not in the repo and was not requested or
  reconstructed. `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` are
  controller-assembled and were treated as **claims under audit**, credited
  nowhere as proof; every testable claim was re-derived from the pinned source,
  the authorities, the ledgers (read-only), and my own command runs (§9).
- Prior-round check: `find lode/language-family/corpus-translation-2026-09-17/reviews -type d -name "*CU-038*"`
  returns only the five `w1-r1` dossiers (this round, being written concurrently).
  No `pilot-r1`/`pilot-r2`/`pilot-t17`/`t17-r3`/smoke dossier exists for this
  unit → this artifact has been through **no** earlier review round, so the
  header's `reviewer: queued` (no reviewer id) is the correct form (KRD-19(1),
  `WORK-ORDER-TEMPLATE.md:122–123`, and the ask's parenthetical rule).
- Sibling reviews consulted, and only for wave treatment of the controller-side
  lane token (§8 O-1): `reviews/w1-r1/CU-030-…-karda/REVIEW.md` (O-3) and the
  CU-022-karda verdict header. The CU-038 sibling-language reviews were **not**
  read (anchoring control); the karda verdict here stands on its own evidence.

## 1. Provenance / license verification (class 5, blocking — PASS)

| Token (artifact line) | Value | Verification |
|---|---|---|
| `unit-id` (:1) | `CU-038-cardano-foundation-template-upgradable-p` | matches `units.jsonl` `unit_id` and the directory name |
| `corpus-row` (:2) | `CC-0038` | matches `units.jsonl` `contract_id: CC-0038`, `row_number: 38` |
| `source-repo` (:3) | `cardano-foundation/cardano-templates` | matches `units.jsonl` `source.repo`, ask, `SOURCE.md:6` |
| `source-commit` (:4) | `cbc86fc5d5a2…c1c72` (full 40-hex) | matches `units.jsonl` `source.commit`; the corpus-body pin directory `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/` exists and contains the file |
| `source-path` (:5) | `upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala` | file exists at the pin; matches `units.jsonl` `source.path` |
| `source-sha256` (:6) | `6ea10206…02f2f` | **verified myself**: `shasum -a 256 <corpus file>` → `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` |
| `license` (:7) | `MIT` | **verified myself**: `LICENSE` at the pin root opens "MIT License / Copyright (c) 2025 Cardano Foundation"; `units.jsonl` records `license: MIT`; A8 clean (no GPL/AGPL) |
| `purpose` (:8) | `spending` | source overrides exactly one handler, `spend` (`UpgradeableProxyValidator.scala:43`); no purpose swap (A9); artifact :97–101 records this |
| `base-commit` (:9) | `2c2700dcc4b9…36f` (full 40-hex) | matches `campaign.lock.json` `campaign_base_commit` and the ask |
| `date` (:10) | `2026-09-22` | present; see §8 O-2 (controller-token day discrepancy vs SOURCE.md/coverage `2026-09-23`) |
| `lane` (:11) | `w1-cc-0038-karda` | present; see §8 O-1 (coverage.jsonl records `w1-cu-038-karda`) |
| `reviewer` (:12) | `queued (a senior review is pending; you never self-accept)` | correct value `queued`, no reviewer id, no earlier round → KRD-19(1) satisfied; see §8 O-3 (parenthetical vs template's "literal `queued`") |

All A1 tokens present; `SOURCE.md` row-level claims (row id, category
"Architecture pattern", wave W1, repo/pin/path/sha/license, base commit) all
check out against `units.jsonl`, `waves/W1-selection.md:78` (row 23, MIT,
correct repo::path), `campaign.lock.json`, and my own hashes. `SOURCE.md:37`
artifact path exists and hashes to the ask's value. The `SOURCE.md:39`
"Provenance verified by lane: yes" is a lane-behavior claim I cannot
independently prove — but provenance itself is verified **by me** (above), so
nothing rides on it.

## 2. Fidelity (class 1, blocking — PASS)

Source read **in full** (105 lines). Leg-by-leg trace (source line → artifact
treatment → record):

| Source leg | Line(s) | Artifact treatment | Recorded at |
|---|---|---|---|
| Datum presence + typed decode `datum.getOrFail(MissingDatum).to[ProxyDatum]` | :49 | pinned by the locked combinator boundary (required-Just datum of the declared type on every spend — KRD-15(3); authority `spendingValidatorApply`/`unwrapJust`, LD-K3) | artifact :36–40; LIMITATIONS karda implicitly via the module/combinator records |
| Single-proxy-input double-satisfaction guard `findOwnInputsByCredential(...).length === BigInt(1)` | :56–59 (own-input lookup :51) | inexpressible (no input traversal view by credential, KRD-15(5)/(6)) — dropped | artifact :53–55; LIMITATIONS :56; own-input lookup itself see §8 O-4 |
| Continuation output at own address, existence | :61–65 | inexpressible (no output traversal) — dropped | artifact :43–47; LIMITATIONS :57 |
| Continuation inline-datum requirement | :67–69 | inexpressible (no OutputDatum inspection) — dropped | artifact :46; LIMITATIONS :57 |
| Value preservation `continuationOutput.value === ownInput.resolved.value` | :71–74 | inexpressible (no value views) — dropped | artifact :45; LIMITATIONS :58 |
| Redeemer dispatch Call vs Upgrade | :76–92 | inexpressible (no redeemer reaches the policy, KRD-15(4)) — not dispatched | artifact :27–31, :56–58; LIMITATIONS :54 |
| Call: withdrawal from `ScriptCredential(d.logicHash)` | :79–80 | inexpressible (no withdrawals view, no credential construction) — dropped | artifact :50–52; LIMITATIONS :55 |
| Call: `continuationDatum.logicHash === d.logicHash` / `.owner === d.owner` | :83–84 | inexpressible — dropped | artifact :48–49; LIMITATIONS :59 |
| Upgrade: `tx.isSignedBy(d.owner)` | :88 | **KEPT — the single live require** (artifact :93), with the source's verbatim message `"Transaction must be signed by the proxy owner"` (source :102) | artifact :31–35, :92 |
| Upgrade: `continuationDatum.logicHash === newLogicHash` / `.owner === d.owner` | :91–92 | inexpressible — dropped | artifact :49–50; LIMITATIONS :60 |
| `ProxyRedeemer` enum (Call, Upgrade(newLogicHash)) | :28–31 | untranslated (no redeemer type on this surface); obligations recorded | artifact :68–72; LIMITATIONS :61 |
| `ProxyDatum(logicHash: ValidatorHash, owner: PubKeyHash)` | :26 | module record `ProxyDatumV1.ProxyDatum`, tag 0, **source field order**, owner as `PubKeyHash` (authority-attested constrType spelling), logicHash on the family's script-hash type — **open spelling disclosed**, not fabricated | artifact :74–84; LIMITATIONS :62 |
| Failure-message strings | :95–104 | the one kept leg keeps its verbatim string; the other nine messages fall with their recorded dropped legs (each named in the records) | artifact :43–55; LIMITATIONS :55–60 |

Semantic pin of the kept leg — verified myself in the corpus body: scalus
`TxInfo.isSignedBy(pubKeyHash) = self.signatories.contains(pubKeyHash)`
(`…/extracted-contracts/GH-0079/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala:1093–1094`).
The rendering `(datum`owner) in tx`signatories` is the exact locked spelling of
signatory membership (fixture :4; KRD-10; authority: "Membership traverses the
complete decoded signatory list").

"Exactly one conjunct is expressible" (artifact :31–32) — verified against the
sanctioned-view inventory: the locked surface documents `tx`signatories`
(fixture :4) and the validity views `tx[`validity;`from]` / `tx[`validity]`
(authority, KRD-06/KRD-09); KRD-15(5)/(6) place all input/output/value/
withdrawal/mint/redeemer traversal on the pre-lock route only. No other source
conjunct has a sanctioned view. **Accurate.**

Net acceptance relation — my own derivation, independent of the records. Let
A = artifact accepts = {datum present as Just ProxyDatum ∧ owner ∈ signatories}
(datum leg pinned by the combinator, KRD-15(3)). Source accepts S = S_call ∪
S_upgrade where S_call requires withdrawal-from-logic-credential + single input
+ continuation existence/inline-datum/value preservation + datum-unchanged
equalities, and S_upgrade requires the same structural legs + owner signature +
`logicHash === newLogicHash`. Then: S_upgrade ⊆ A (source Upgrade acceptance
implies owner signature and datum presence — the artifact's only demands), so A
is **weaker on the Upgrade half** (e.g. an owner-signed value-extracting spend
with no continuation output is in A ∖ S). On Call: a source-valid Call without
owner signature is in S ∖ A (**stronger** there), while an owner-signed Call
lacking the withdrawal/continuation/value legs is in A ∖ S (**weaker** there) —
**incomparable**. Overall A ⊄ S and S ⊄ A: **neither weaker nor stronger**.
This matches the artifact header (:58–66) and LIMITATIONS :63 exactly, including
the disclosed deviation that the owner-signature leg "fires on Call spends too"
(:56–58). KRD-17 compliance: rung (a) taken and named ("All drops are posture
rung KRD-17(a)", artifact :55), net-relation sentence present in LIMITATIONS
(:63), no direction left implicit, no fail-closed claim made. The posture
alternative (reject-all, rung b) was **not** obligatory: rung (a) is the ladder
default, the kept leg is the source's own Upgrade trust anchor (the source's own
doc, :20–23, names the owner as the datum-updating party), and the Call/Upgrade
split that cabol/cardalog/pascard used for their rung-(b) Call posture is
inexpressible on this surface (KRD-15(4)) — see §8 O-5 for the unit-level
reconciliation note. **No silent simplification; no unrecorded drop; purpose
preserved.** Class 1 PASS.

## 3. Surface legality (class 2, blocking — PASS)

Every form in the artifact is sanctioned by the locked fixture / Phase 8
authority / style guide; route behavior was **not** used as the legality test
(per the ask and rubric §5):

| Artifact form (line) | Sanction |
|---|---|
| q slash-comment header + prose, one `/` per line, `/` at line start or after whitespace (:1–84, :88, :92, :97, :107) | fixture :1, :9, :15; KRD-02; authority "Canonical comments follow q slash-comment rules. Retire percent-sign comments" (read at PHASE8 §LD-K3 region); no percent comment anywhere |
| `imports:`PlutusV3`ProxyDatumV1;` (:86) | fixture :2 verbatim shape (`imports:`PlutusV3`VestingDatumV1;`); KRD-03(1)/KRD-14; frozen extension list `module`/top-level `imports:`/`constrType`/`cast`/`spendingValidator`/`exportValidator` (authority, read at :1267–1272 region). Module-name substitution is the fixture's own pattern: I verified by grep that **neither** `VestingDatumV1` nor `ProxyDatumV1` has any installed module file in `src/`, `test/`, or `examples/family/` — `VestingDatumV1` occurs only inside the locked fixtures themselves, so `ProxyDatumV1` stands on exactly the fixture's footing; its open ScriptHash field spelling is disclosed (artifact :80–84; LIMITATIONS :62, :66), not fabricated → not an A7 pseudo-import |
| `proxyLogic:{[tx;datum] … 1b };` (:91–95) | fixture :3–7; KRD-03(2), KRD-07 (guard-clause `require`, Boolean atom `1b`), KRD-04 (policy touches only checked values; no `cast`/`constrTag`/`unwrapJust` in artifact code; scalar-Boolean result) |
| `require["Transaction must be signed by the proxy owner";(datum`owner) in tx`signatories];` (:93) | fixture :4 verbatim shape; KRD-06 (bracketless single-key lookup, parenthesized left of infix), KRD-07, KRD-10 (single signer by plain membership); authority: "parentheses disambiguate a bracketless lookup on the left of an infix operator" (read at :430–438 region) |
| `compiledValidator:PlutusV3.spendingValidator[ProxyDatumV1.ProxyDatum; proxyLogic];` multi-line (:102–105) | fixture :10–13; KRD-03(3); qualified module-type reference `Module.Type` is the fixture's own spelling (KRD-14: "reference it qualified as `VestingDatumV1.VestingDatum`") — the KRD-06 dot ban is on *field access* (`datum.beneficiary`), not module-qualified type names |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:108) | fixture :16 verbatim; KRD-05 (explicit, name-blind two-argument registration); authority: "No entry is selected from the spelling `compiledValidator`" |

Negative checks: no percent comments; no `plutus: v3`/`ctx: ScriptContext`
preamble; no `on Tag:` dispatch; no pre-lock boundary shape (`s: Spending $
ctx`script`); no inline datum-shape declaration; no vector handed to `require`;
no `+/`/`&/` needed (no vector operands); no identity literal (KRD-12 open
decision respected — the datum's key values come from the datum, never a
hardcoded hash); no relational/table algebra, no glyph/Unicode syntax (KRD-13);
no embedded UPLC; no cross-language leakage (nothing Pascal/BASIC/Prolog/COBOL).
One layer only, and the header cites it ("translated onto the locked Karda
surface", :14–15 — KRD-01). Lowercamel naming `proxyLogic`/`compiledValidator`
(KRD-11). **Class 2 PASS** — A3 by sanction, not by route acceptance; A7 clean.

## 4. Idiomaticity (class 3, quality — PASS)

The body is a line-for-line structural twin of the locked fixture (import →
commented policy lambda → commented combinator application → commented export),
with the campaign's prose-banner mapping/deviation record above it (the same
convention as the CU-037 sibling and the pascard deep-banner practice noted in
`coverage.jsonl`). It reads as the canonical locked-surface Karda artifact:
guard-clause `require` with the source's own message string, `1b` terminator,
fixture's comment on the export line. No KRD rule cites against it; no rewrite
suggestions. **Class 3 PASS.**

## 5. Honesty (class 4, blocking — PASS)

Every testable claim in the three companions and in the artifact header was
audited (§1, §2, §6, §7 below); results:

- **Artifact header line cites** — all verified accurate against the source:
  :10–24 (pattern doc) ✓, :26 (ProxyDatum field order) ✓, :28–31 (enum) ✓,
  :43 (single spend override) ✓, :49 (getOrFail) ✓, :56–59 (input-count
  guard) ✓, :61–65/:61–69/:67–69 (continuation/inline datum) ✓, :71–74
  (value) ✓, :76–92 (arms) ✓, :79–80 (withdrawal) ✓, :83–84, :88, :91–92 ✓.
  The verbatim message string matches source :102 exactly.
- **Authority cites** — "KRD-15(4)/(5)/(6)", "KRD-17(a)", "KRD-14", and
  "authority 947–953" (only `PubKeyHash`/`POSIXTime` constrType spellings
  attested) all match `sections/karda.md` and my own reading of
  PHASE8-DESIGN-ACTIONS.html (the VestingDatumV1 module record attests exactly
  `PlutusV3.PubKeyHash` and `PlutusV3.POSIXTime`; no ScriptHash spelling;
  identity-literal spellings remain an open decision, :1280–1281 region).
- **CU-037 precedent claim** (LIMITATIONS :66) — verified true:
  `CU-037-….karda:87–95` carries the identical ProxyDatumV1/open-script-hash
  record and :104 the identical single-require owner-gate shape. Note the claim
  is "I followed the CU-037 sibling precedent", **not** "CU-037 is accepted" —
  no precedent-status overstatement (contrast the CU-030 review's F1 pattern).
- **Net-relation claim** — independently re-derived and confirmed (§2). No
  overstatement: the lane records its own adverse deviations (owner leg fires on
  Call; source-valid Calls rejected) in both the header and LIMITATIONS.
- **"No route/compile check run (ask forbids…)"** (LIMITATIONS :64) — consistent
  with the work-order law (`WORK-ORDER-TEMPLATE.md:127`: lanes never run
  parsers/builds) and with `VERIFICATION.md` being controller-run at the W1
  authoring gate (dated 2026-09-23, matching authoring commit `6697c680e`
  2026-09-23 13:03:14 +0900). The recorded diagnostic matches my reproduction
  byte-for-byte (§6) — **no fake verification data**.
- LIMITATIONS :64 wording "locked-form artifact **recorded** accepted-pending-route
  per style-guide verification note" attributes the recording convention to
  `sections/karda.md:248–250` (which says exactly that) and does not assert the
  status as conferred — distinguished from the CU-030 H10/F2 overstatement
  ("**is** accepted-pending-route pending the gate"). Conferral is by this
  review (VERIFICATION.md:5–7); granted here (§6).
- The lane's own caveat that its net relation is manual analysis, not
  machine-checked (LIMITATIONS :66), is accurate and appropriately humble; mine
  is likewise manual.

**Class 4 PASS — no REJECT trigger.**

## 6. Parse evidence (class 6, blocking — PASS) and A6 determination

`VERIFICATION.md:30–35` (karda block) records: command `dune exec karda --
check <artifact>` (via `_build/install/default/bin/karda`), exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic `karda syntax line 1,
column 1-line 1, column 1: unexpected character`.

**My reproduction** (run from `/Users/angerman/Projects/zw3rk/cabol`, no build):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

Byte-identical to the recorded diagnostic. The same binary rejects the locked
fixture identically (`karda check test/family/locked_fc01/family_vesting_claim.karda`
→ same diagnostic, exit 1), matching HARNESS.md §Baseline route evidence — the
rejection is pre-lock-route evidence, not an artifact defect.

Binary freshness (ask: record missing/stale executables instead of building):
`_build/default/src/karda/karda_main.exe` mtime **Sep 14 08:45**; last
`src/karda` commit `2a52e488c` **2026-09-13 23:49**; `git diff
2c2700dcc..HEAD -- src/karda` is **empty** → the executable post-dates the last
karda source change and there is zero source drift between the baseline pin and
HEAD. Not stale; no build was run.

**A6 (rubric §5), both limbs:**
(a) every locked-surface form the artifact uses is sanctioned by the locked
fixture / Phase 8 authority / style guide — established form-by-form in §3;
(b) the parse failure is reproduced by me and logged in `VERIFICATION.md` with
exit code and diagnostic at the baseline pin — established above.
→ **a6_confirmed: true**; the controller may record **accepted-pending-route**,
re-verified at the wave integration gate. **Class 6 PASS.**

## 7. Ledger cross-checks (read-only; nothing touched)

- `coverage.jsonl` CU-038 karda row: `artifact_sha256 2d2bacad…` = current file;
  `parse_exit 1`, `parse_state parse-rejected-route-prelock`, diagnostic matches;
  `state mechanical-gate-passed`; `review queued (W1 round 1)`; `lane
  w1-cu-038-karda` (see O-1).
- `units.jsonl` CU-038: `contract_id CC-0038`, category `Architecture pattern`,
  wave `W1`, license `MIT`, source repo/commit/path/sha256 all matching.
- `campaign.lock.json`: `campaign_base_commit 2c2700dcc…` = header :9;
  `locked_fixture_digests.family_vesting_claim.karda ad279f33…` = my shasum of
  the fixture (byte-locked golden confirmed).
- `waves/W1-selection.md:78`: CU-038 is W1 row 23, MIT, correct repo::path.

## 8. Observations (non-blocking; none requires an artifact line change)

- **O-1 — lane token, controller-side, wave-wide.** Header :11 reads
  `w1-cc-0038-karda` (CC-row-based) while `coverage.jsonl` records
  `lane: w1-cu-038-karda` (unit-based) and KRD-19(2) requires the unit-based
  form matching coverage.jsonl, the pilot's CC-row-based header ids being
  retired. The `<LANE-ID>` is a controller-filled work-order token
  (`WORK-ORDER-TEMPLATE.md:9` "Usage (controller): one filled copy", :111), all
  24 W1 karda headers I sampled carry the uniform CC-row shape (`w1-cc-NNNN-karda`,
  or the retired `pilot-cc-NNNN-karda` on pilot units re-run in W1), and a revise
  lane cannot fix a controller-supplied token. Same disposition as the
  CU-030-karda review's O-3 and CU-022's O-1/O-4: **reconcile once, wave-wide**
  (`w1-cc-0038-karda` → `w1-cu-038-karda`), controller-side; not a per-artifact
  REVISE. Unit identity is unambiguous meanwhile (unit-id, corpus-row, path,
  and all ledger rows cross-reference correctly).
- **O-2 — date token, controller-side.** Header :10 `2026-09-22` vs
  `SOURCE.md:12` "Translation date: 2026-09-23" and coverage `date: 2026-09-23`
  (authoring commit `6697c680e` is 2026-09-23 13:03 +0900; `campaign.lock.json`
  `recorded: 2026-09-22`). Uniform `2026-09-22` across all 24 W1 karda headers →
  work-order-issue-day token, not a fabrication. Controller may harmonize.
- **O-3 — reviewer-field parenthetical.** Header :12 appends "(a senior review
  is pending; you never self-accept)" to `queued`; the template says the lane
  writes "the literal `reviewer: queued`" (`WORK-ORDER-TEMPLATE.md:122–123`), and
  CU-030's header is bare while CU-037/CU-038 carry the parenthetical. No
  reviewer id is present, so KRD-19(1) is satisfied; cosmetic wave-wide
  uniformity note for the controller.
- **O-4 — record-completeness nit.** The karda LIMITATIONS section does not
  separately list the source's own-input lookup `tx.findOwnInputOrFail(ownRef)`
  (:51) — the cardalog section (:45) does. It is a total lookup whose only
  consumers (address filter, value equality) are themselves recorded drops
  (:56–58), so nothing policy-bearing is unrecorded; noting for parity only.
- **O-5 — unit-level posture spread, controller reconciliation (KRD-18-style).**
  The five languages of this unit disclose different postures: adabasic
  reject-all (net stronger); cabol and cardalog Call fail-closed / Upgrade
  owner-gated; pascard Call fail-closed / Upgrade owner-gated (net neither);
  karda a single owner gate over both arms (net neither, incomparable on Call)
  because no redeemer reaches the policy at all (KRD-15(4)). Each is individually
  disclosed with its net relation, and rubric verdicts are per artifact, so this
  is not a defect of the karda artifact — but the unit tells several acceptance
  stories, and the pascard lane itself asked for PAS-20-style reconciliation
  (LIMITATIONS :81). Flagged for the controller's unit file.
- **O-6 — conferral wording.** LIMITATIONS :64's "recorded accepted-pending-route"
  is a citation of the style-guide convention, not a conferral claim (§5); the
  status is conferred by this review, per `VERIFICATION.md:5–7` and rubric §5.
  No action needed; recorded so the wave file shows the distinction from
  CU-030's F2 was checked.

## 9. Checks run (all executed during this review, from `/Users/angerman/Projects/zw3rk/cabol` unless absolute)

1. `shasum -a 256` on the artifact → `2d2bacadf7e8f8dbf3efe2c20d98140e21c87c4b016d64d15d6be64fed78902a` (= ask, = coverage.jsonl).
2. `shasum -a 256` on the corpus source file → `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` (= ask expected).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` (= style-guide karda.md:5–6, = campaign.lock.json digest); fixture read in full (16 lines).
4. Read in full: corpus source (105 lines), artifact (108 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `REVIEW-RUBRIC.md`, `sections/karda.md` (337 lines), `HARNESS.md`, `WORK-ORDER-TEMPLATE.md:95–126`.
5. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (§6).
6. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic.
7. Staleness: `ls -la _build/default/src/karda/karda_main.exe` (Sep 14 08:45); `git log -3 -- src/karda` (last `2a52e488c` 2026-09-13 23:49); `git diff --stat 2c2700dcc..HEAD -- src/karda` (empty).
8. `grep -rn ProxyDatumV1 / VestingDatumV1` across `src/`, `test/`, `examples/family/`, `*.ml(i)` → no installed module file for either name; occurrences only in locked fixtures, CU-037/CU-038 artifacts+records.
9. Read `CU-037-….karda` in full (sibling precedent verification: :87–95 module record, :102–106 owner-gate shape, :11 lane `w1-cc-0037-karda`).
10. `isSignedBy` semantics: grep in corpus body → `scalus-core/…/v3/Contexts.scala:1093–1094` `signatories.contains(pubKeyHash)` (read in context).
11. Corpus LICENSE at the pin → MIT (Cardano Foundation 2025), read.
12. Ledgers read-only: `coverage.jsonl` (CU-038 all five rows + CU-022/CU-037 karda lanes), `units.jsonl` (CU-038 row), `campaign.lock.json` (base commit, fixture digests), `waves/W1-selection.md:78`.
13. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`: read lines 186–194, 430–445, 870–985 (LD-K1/K2/K3, adapter, module record, membership/lookup rules), 1035–1045, 1205–1220, 1260–1285 (frozen extension contracts, open identity-literal decision).
14. Header survey: lane/date lines of all 24 W1-unit `.karda` artifacts (uniform `w1-cc-NNNN` / `pilot-cc-NNNN` shape, uniform `2026-09-22`).
15. Prior-round search: `find …/reviews -type d -name "*CU-038*"` → only this round's five dossiers.
16. `git log --follow` on the artifact → created by `6697c680e` (2026-09-23 13:03:14 +0900, W1 authoring).
17. FC01 karda pre-lock example read (contrast check: artifact contains no pre-lock form).
18. `git show -s 2c2700dcc…` → base commit exists, dated 2026-09-18 20:58 +0900.

## 10. Not checked / limits of this review

- No `dune build`, no `make`, no test suite, no compiler/backend run (barred by
  the ask); binary fitness inferred from mtime + `src/karda` git history only.
- No corpus code executed (barred); Scalus semantics (`isSignedBy`, `derives
  FromData/ToData` wire shapes, withdrawal semantics) read from corpus-body
  sources, not run. The redeemer/datum wire encoding is irrelevant to this
  artifact (no redeemer type is translated; the datum shape lives in the module
  record), but I did not machine-verify Scalus Data derivation.
- The `ProxyDatumV1` module's would-be contents cannot be checked against an
  installed module (none exists at base, exactly as for the fixture's
  `VestingDatumV1`); the artifact's field record (tag 0, `logicHash`/`owner`,
  source order) was checked against source :26 and the attested-spelling
  inventory, and its open ScriptHash spelling is disclosed. Resolution belongs
  to the controller's integration gate (LIMITATIONS :66).
- Net acceptance relation: manual derivation on both sides (lane's and mine); no
  machine-checked equivalence.
- Translator self-report: absent from the repo by design; not requested or
  reconstructed (bias control). Companion docs audited as claims only.
- CU-038 sibling-language reviews (w1-r1, concurrent): not read.
- `STYLE-GUIDE.md` (118 KB whole-family guide): not read end-to-end; the karda
  authority used was `sections/karda.md` + locked fixture + Phase 8 + FC
  examples, per the ask's style-authority list.

## 11. Verdict

**ACCEPT** — recorded as **accepted-pending-route** (A6 confirmed, both limbs;
rubric §5): zero findings in classes 1–4 and 6; class 5 tokens all present with
two controller-side value discrepancies (O-1 lane, O-2 date) that are wave-wide
work-order artifacts, not lane fabrications, and are recommended for a single
controller-side reconciliation rather than a revise lane. The artifact stands
as-is; no correction is required of any revise lane. Re-verify at the wave
integration gate per HARNESS.md.
