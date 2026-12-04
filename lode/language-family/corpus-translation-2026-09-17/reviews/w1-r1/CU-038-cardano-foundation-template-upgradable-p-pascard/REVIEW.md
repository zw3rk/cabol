# REVIEW — CU-038-cardano-foundation-template-upgradable-p × pascard — W1 round 1

**verdict: REVISE** (one blocking class-2 finding + one blocking class-5 finding; exact corrections in §"Corrections")
**a6_confirmed: false** — the reproduced parse failure does **not** stem from a locked-surface form rejected by a pre-lock route; it stems from a reserved-word identifier that no route can accept (rubric §5: "Never credit an artifact whose rejection stems from an unsanctioned construct").
**Disposition after correction:** re-run the mechanical gate; expected state `parsed-clean`, exit 0 (verified this session by pipe experiment, §F-1). `accepted-pending-route` is **not** available for this artifact and must not be recorded for it.

---

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Review date: 2026-09-22 (as pinned by the review ask; all commands below were executed in this session on 2026-09-23 host time).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — resolved this session: `git log -1 --format="%H %ad" --date=iso 2c2700d…` → `2026-09-18 20:58:26 +0900` (exists).
- Role law: reviewer ≠ author. The translator's self-report is not in the repo; it was not requested and not reconstructed. `SOURCE.md` / `LIMITATIONS.md` were treated as controller-assembled claims: every testable claim was audited (§Claims audited) and none was credited as proof.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes §1; verdict law §2; A6 surface-baseline caveat §5).
- Writes made by this review: this `REVIEW.md` and the sibling `SHA256SUMS` only. No ledger, no `src/`, no `test/`, no `examples/` file was written; the artifact's sha256 was recomputed before and after every experiment and is unchanged (`3143e0d5…` both times).

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.pascard` (120 lines).
- sha256 recomputed this session: `3143e0d56f87126c9c8d30fe99c106f2fbf0599d3f3095871649164bb2713a89` — **matches** the ask and `coverage.jsonl` (CU-038 pascard row, `"artifact_sha256"`).
- Register: **route register**, PAS-17 shell 2 (`program` :100 / `params Context` :101 / `purpose spending` :102 / `const` :103 / two `type` decls :104-108 / `begin … end.` :109-120). No era clause, no `uses` clause.

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala`, **read in full** (105 lines).
- sha256 recomputed: `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — **matches** the ask, `SOURCE.md:9`, artifact header `:92`, `units.jsonl` / `catalogue-map.jsonl` CC-0038 `source_sha256`.
- Corpus row CC-0038 (ledger, read-only): category "Architecture pattern", license **MIT**, wave W1, `on_chain: true`, `completeness: complete-source`.
- License verified at the pin (A8): `head -5 …/cbc86fc5d5a2/LICENSE` → `MIT License` / `Copyright (c) 2025 Cardano Foundation`. No GPL/AGPL involvement.

## Source → artifact traceability map (fidelity basis)

| Source (Scalus) | Policy content | Artifact / record |
|---|---|---|
| `:26` `case class ProxyDatum(logicHash: ValidatorHash, owner: PubKeyHash)` | datum ABI, field order | `type ProxyDatum record logic_hash: PaymentKeyHash; owner: PaymentKeyHash; end;` (`:104-107`); order preserved, coarsening disclosed (header `:76-80`, LIMITATIONS `:78`) |
| `:28-31` `enum ProxyRedeemer: case Call; case Upgrade(newLogicHash)` | redeemer ABI, order Call=0 / Upgrade=1 | `type ProxyAction = (Call, Upgrade);` (`:108`) — order preserved (PAS-18) but `Call` is **unspellable** (F-1); payload `newLogicHash` unreadable → LIMITATIONS `:75` |
| `:40-48` `@Compile object ProxyValidator … inline override def spend(…)` | single spend entry, purpose | `purpose spending` (`:102`) + header `purpose: spending` (`:94`) — purpose not swapped (A9 ✓) |
| `:49` `datum.getOrFail(MissingDatum).to[ProxyDatum]` | datum presence/shape | header `:19-23` claims the implicit single Spending datum carries it (see precision note N-2) |
| `:51` `tx.findOwnInputOrFail(ownRef)` | own-input lookup (plumbing) | **not named** in the pascard records (F-5); all its consumers are recorded gaps |
| `:56-59` `findOwnInputsByCredential(…).length === BigInt(1)` | one-proxy-input / anti-double-satisfaction | LIMITATIONS `:71`, header `:31-34` |
| `:61-65` first output at the proxy address | continuation-output lookup | LIMITATIONS `:72`, header `:35-37` |
| `:67-69` `OutputDatum.OutputDatum(d)` else fail | inline-datum requirement | LIMITATIONS `:72`, header `:37-39` |
| `:71-74` `continuationOutput.value === ownInput.resolved.value` | value preservation (both branches) | LIMITATIONS `:73`, header `:40-44` — and `ValuePaidToAtLeast` correctly **not** substituted |
| `:79-80` `tx.withdrawals.getOrFail(ScriptCredential(d.logicHash), …)` | logic invocation (Call) | LIMITATIONS `:70`, header `:45-48` |
| `:83-84` continuation `logicHash`/`owner` equalities (Call) | Call state preservation | LIMITATIONS `:74`, header `:49-51` |
| `:88` `require(tx.isSignedBy(d.owner), NotSignedByOwner)` | Upgrade owner gate | **kept**: `require Context.Tx.SignedBy(Datum.owner);` (`:116`) |
| `:91-92` continuation `logicHash === newLogicHash`, `owner` unchanged (Upgrade) | Upgrade continuation | LIMITATIONS `:75-76`, header `:51-58` |
| `:95-104` ten failure-message strings | diagnostics only | **not named** in the pascard records (F-5); no carrier on this surface (PAS-15(4)) |

Every policy-bearing literal, branch, operator and state transition is either present in the artifact or recorded in `LIMITATIONS.md` §pascard with its source line. No silent simplification found; no inverted operator; the redeemer ABI order is preserved.

---

# Findings

## F-1 — class 2 (surface legality), **BLOCKING**: `Call` is a reserved word, so the action enum cannot parse on any route

**Artifact lines**

- `:108` `type ProxyAction = (Call, Upgrade);`
- `:111` `  Call: begin`

**Reproduced gate** (the check the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.pascard
examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.pascard:108:21: error: [PASC-P5-E010] expected an action constructor
EXIT=1
```

Byte-identical to `VERIFICATION.md:42` and to the `coverage.jsonl` CU-038 pascard `diagnostic`. Column 21 is the `C` of `Call`.

**Root cause (read, not guessed)**

- `src/pascard/lexer.mll:38` — the keyword table contains `("call", CALL);`.
- `src/pascard/lexer.mll:109-112` — `ident_or_kw s = match Hashtbl.find_opt keywords (String.lowercase_ascii s) …`: identifier lookup is **case-insensitive**, so `Call`, `CALL` and `call` all lex as the `CALL` token. The same table serves both lexer modes (`token_mode v2`), i.e. the pre-lock route **and** any locked route.
- `CALL` is a live keyword of the language, not a dead table entry: `src/pascard/parser.mly:2408` `| CALL f = IDENT args = call_args { Call (f, args) }` and `:2891` `| CALL f = IDENT args = call_args { Call_stmt (f, args) }` (the Data-destructuring CALL family).
- Diagnostic site: `src/pascard/surface_bridge.ml:312-320` `v2_parse_action` takes every constructor with `v2_take_ident ~what:"an action constructor"` (`:317`); a non-IDENT token yields `[PASC-P5-E010] expected an action constructor` (`surface_bridge.ml:57`).

So the rejected form is **not** a locked-surface form the pre-lock route cannot yet read. It is an identifier the language reserves. No authority sanctions it: PAS-04/PAS-06 sanction the *enum form* (`type HashlockAction = (Claim, Refund);`, FC06 `port.pascard:14`; FC05 `vault.pascard:13`), and PAS-14 sanctions PascalCase constructor names — none sanctions a reserved word as an identifier, and the locked fixture (`test/family/locked_fc01/family_vesting_claim.pascard`, sha256 recomputed `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`, matching `campaign.lock.json → locked_fixture_digests`) contains no such form.

**Isolation experiments** (pipe only — no file was written anywhere; the artifact on disk is unchanged, sha recomputed after each run):

```
$ _build/install/default/bin/pascard parse /dev/stdin < <artifact>            # control
/dev/stdin:108:21: error: [PASC-P5-E010] expected an action constructor      EXIT=1

$ perl -pe 's/\bCall\b/Invoke/g if $. == 108 || $. == 111' <artifact> | _build/install/default/bin/pascard parse /dev/stdin
name: CardanoFoundationTemplateUpgradableProxy
params: [Context]
body: [case]                                                                  EXIT=0

$ perl -pe 's/\bCall\b/CallLogic/g if $. == 108 || $. == 111' <artifact> | _build/install/default/bin/pascard parse /dev/stdin
name: CardanoFoundationTemplateUpgradableProxy
params: [Context]
body: [case]                                                                  EXIT=0

$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-037-cardano-foundation-template-upgradable-p/CU-037-…pascard   # sibling, same shell, enum (Spend, Update)
name: CardanoFoundationTemplateUpgradableProxy
params: [Context]
body: [case]                                                                  EXIT=0
```

`cmd_parse` runs the full current-route owner including surface resolution and prints the **typed** program (`src/pascard/pascard_main.ml:120-136`), so exit 0 also proves the rest of the file resolves: the `const nobody` 56-hex literal, both record fields, `Datum.owner` against the single declared record (`surface_resolve.ml:776-783` requires exactly one), both `SignedBy` legs and the `case` punctuation.

**Systematic scope** — a scan of all 34 `examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard` action enums against the 84-entry keyword table extracted from `lexer.mll` found exactly **one** collision: this artifact, line 108, `Call`. The defect is isolated to CU-038 × pascard, not wave-wide.

**Correction (exact, verified):** rename the constructor in **both** places, keeping it in **first** position so Constr 0 keeps the Call policy (PAS-18: "enum order, not spelling, carries the wire position"):

- `:108` → `type ProxyAction = (Invoke, Upgrade);`
- `:111` → `  Invoke: begin`

`Invoke` and `CallLogic` were both verified to lex as IDENT and to parse clean (above); `CallAction` and `Delegate` were verified non-colliding against the keyword table but not parse-tested. Add one record line to the header and to `LIMITATIONS.md` §pascard: the source constructor `Call` (`UpgradeableProxyValidator.scala:29`) cannot be spelled on this surface because `call` is a reserved word of the PasCard lexer (`src/pascard/lexer.mll:38`); it is rendered `Invoke` in declaration position 0, so the wire ABI (Call=0, Upgrade=1) is unchanged.

## F-1b — class 6 (parse evidence), correction to the record that must land with F-1

`VERIFICATION.md:41` and the `coverage.jsonl` CU-038 pascard row both label the state `parse-rejected-route-prelock`. The diagnostic and exit code are accurate (reproduced verbatim above), but the **cause label is wrong**: this is a route-register shell-2 artifact whose sole blocker is a reserved-word identifier, and after F-1's one-token rename it parses clean at the same baseline pin (exit 0, demonstrated above). Consequences:

1. the A6 / `accepted-pending-route` disposition of rubric §5 is inapplicable — there is no locked form awaiting a route;
2. after the revise lane lands F-1, the gate must be re-run and the state recorded `parsed-clean`, exit 0.

This is **not** a honesty finding against the lane: `LIMITATIONS.md:81` states plainly "Parse gate not run (lanes never build)" and predicted a clean route-parse ("shell 2 matches accepted pilot shells (CU-029/CU-037), so route-parse is expected per style-guide PAS-17"). The prediction was falsified by a lexical collision the lane did not detect; the controller's gate caught and logged it faithfully.

## F-2 — class 5 (license/provenance), **BLOCKING**: header lane id is the retired CC-row form and contradicts the ledger

- Artifact `:97` — `lane: w1-cc-0038-pascard`.
- `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, CU-038 pascard row (read-only) — `"lane": "w1-cu-038-pascard"`.
- Authority `sections/pascard.md:521-523` (PAS-21(2)) — "Lane ids are unit-based, `wave-<unit-slug>-pascard`, matching coverage.jsonl; the pilot's CC-row-based `pilot-cc-NNNN-pascard` header ids are retired (S-9)."
- Independent counts run this session: `grep -c '"lane": "w1-cu-' coverage.jsonl` → **120**; `grep -c '"lane": "w1-cc-' coverage.jsonl` → **0**; pilot rows are `pilot-cu-NNN-<lang>`. Every artifact header in the set is CC-row-based: all 24 W1 pascard headers read `w1-cc-NNNN-pascard`, all 10 pilot pascard headers read `pilot-cc-NNNN-pascard` (including the accepted-revised CU-005/CU-029/CU-019).

**Correction:** `:97` → `lane: w1-cu-038-pascard`.

**Systemic caveat for the controller (not a reason to skip the fix here):** the same defect is in all 120 W1 artifacts and in the accepted pilot artifacts, so the controller may instead record a documented PAS-21(2) exception wave-wide and align `coverage.jsonl` to the headers. Either resolution is acceptable to this review; what is not acceptable is a header and a ledger that disagree. (The sibling reviewer of CU-037 × cardalog reports the same class-5 finding in `reviews/w1-r1/CU-037-…-cardalog/REVIEW.md`; I formed mine from the ledger and PAS-21(2) before reading that dossier — I opened it only to copy the dossier file conventions.)

## F-3 — class 5, minor: header translation date disagrees with the unit's `SOURCE.md`

- Artifact `:96` — `date: 2026-09-22`.
- `SOURCE.md:12` — `**Translation date:** 2026-09-23`; `VERIFICATION.md:3` — `date: 2026-09-23`; `coverage.jsonl` CU-038 rows — `"date": "2026-09-23"`.
- Systemic: measured across all 34 units this session — the 24 W1 units all show header `2026-09-22` vs `SOURCE.md` `2026-09-23`; the 10 pilot units agree at `2026-09-22`/`2026-09-22`.

Non-blocking on its own (every substantive provenance field verified correct), but it should be settled in the same pass. If the lane's authoring date governs, `SOURCE.md:12` is the file to correct (controller-owned — this reviewer cannot and did not touch it); if the wave/gate date governs, artifact `:96` becomes `date: 2026-09-23`. Recommend the controller pin one convention wave-wide.

## F-4 — class 3 (idiomaticity), quality, non-blocking: 98-line provenance banner

The header spans `:1-98`. Measured banner lengths of the **accepted** pilot pascard set this session: CU-005 35, CU-017 31, CU-019 35, CU-029 37, CU-032 38, CU-041 40, CU-084 46, CU-112 43, CU-148 36, CU-201 29 lines; sibling CU-037 67; this artifact 98 — 2.1× the longest accepted pilot banner. PAS-02's sanctioned shape is contract + artifact strategy + datum ABI (+ the A1 token block); lines `:18-58` and `:60-74` restate `LIMITATIONS.md:70-79` nearly clause-for-clause.

Concrete suggestion: keep `:1-17` (contract, purpose, pattern, purpose-preservation), compress `:18-58` to a three-line pointer ("expressible subset: datum shape + Upgrade owner gate; every other leg is recorded in LIMITATIONS §pascard with its source line"), keep one posture line and the ABI/coarsening note, keep the A1 token block `:87-98` → ≈45 lines. The controller's A1 lint already had to be widened for this banner (`coverage.jsonl` note: "A1 tokens verified within the leading comment block (deep prose banner; 60-line lint window was too shallow)"), which is a second reason to trim. Content accuracy is **not** in question — everything in the banner checked out (§Claims audited).

## F-5 — class 1/4 documentation, minor, non-blocking: two source elements unnamed in the pascard records

- `tx.findOwnInputOrFail(ownRef)` (source `:51`) — named by the karda sibling (`LIMITATIONS.md:45`) but absent from the pascard header and `LIMITATIONS.md` §pascard. Not policy-bearing in itself (a spending validator's own input exists), and each of its consumers (`:57` credential, `:63` address, `:72` value) is a recorded gap — so this is not a silent simplification.
- The ten failure-message strings (source `:95-104`) — named by adabasic (`LIMITATIONS.md:18`) and cardalog (`LIMITATIONS.md:48`) but not by pascard. They are diagnostics with no carrier on this surface (PAS-15(4): no `reject(…)`), so no policy is lost.

One line each would make the pascard record as complete as its siblings'. Not blocking.

## N-1 — observation, systemic, controller's call: program-name collision with CU-037

`:100` `program CardanoFoundationTemplateUpgradableProxy;` is identical to CU-037's (`CU-037-…pascard:69`) because both unit slugs truncate to `cardano-foundation-template-upgradable-p`. The same collision pattern holds for the CU-025/026, CU-029/030 and CU-031/032 pairs. PAS-14 says "derive the program name from the unit slug in PascalCase", which the lane followed; the ambiguity is a campaign slug-truncation artifact, not this lane's defect. Flagged so the controller can decide whether corpus program names carry the CU id.

## N-2 — precision note, non-blocking: header `:22-23`

"the implicit single Spending datum rejects a missing or malformed ProxyDatum **before any policy runs**" is exactly right for the datum-bound composition (datum-field bindings go outermost, legs innermost — `src/pascard/datum_bound.ml:19-21`), but the Call branch reads no datum field, so on that branch no datum walk happens. The net acceptance outcome is unchanged (the Call branch rejects unconditionally at `:112`), so no correction is required; the revise lane may tighten the wording while it is in the file.

---

## Posture ruling (the lane's explicit question, `LIMITATIONS.md:81`)

The lane asks whether review prefers fail-closed on `Upgrade` as well. **Ruling: no change required.**

- PAS-19 makes rung (a) — expressible-subset faithful translation — the default and the highest rung; the owner gate (source `:88`) *is* expressible and is kept (`:116`).
- The net-relation sentence PAS-19 demands is present and accurate: `LIMITATIONS.md:79` and header `:70-73` ("neither weaker nor stronger overall (Call strictly stronger, Upgrade strictly weaker)"), and the fund-relevant weakening is disclosed in terms: `LIMITATIONS.md:76` "any owner-signed tx accepted, including value-extracting ones".
- The Call branch's rung-(b) choice (`require Context.Tx.SignedBy(nobody);`, `:112`, the 56-zero const at `:103`) is sanctioned: PAS-19(b) for the posture, PAS-21(3) for the device (accepted pilot precedent CU-019 `.pascard:40-42`, identical spelling), PAS-08/PAS-14 for the typed lowercase const, and the literal is 56 hex chars as `surface_resolve.ml:668` requires.
- For the controller's PAS-20 unit reconciliation: the dropped legs include the **fund-protecting** value-preservation equality (source `:71-74`, shared by both branches), and PAS-19(b)'s trigger ("accepting would authorize unverified state transitions") is arguably met on `Upgrade` too, so a unit-wide move to the adabasic reject-all posture (`LIMITATIONS.md:9`) would be defensible. If the controller reconciles that way, this artifact must follow; as written, the pascard posture matches the unit's cabol (`LIMITATIONS.md:31`) and cardalog (`LIMITATIONS.md:41`) siblings and CU-037. Note also that `CU-037` is a same-wave sibling with **no** `review-log.jsonl` row yet, so it is a consistency reference, not an accepted authority.

---

## The six rubric classes

| # | Class | Score | Basis |
|---|---|---|---|
| 1 | Fidelity | **PASS** (2 minor doc notes: F-5, N-2) | Traceability map above: every policy-bearing literal/branch/operator/transition present or recorded with its source line; purpose preserved (single spend entry → `purpose spending`, A9); redeemer order preserved (PAS-18); no silent simplification; coarsenings disclosed and verified against the implementation (v2 scalar spellings are `integer/boolean/paymentkeyhash/lovelace/posixtime/scriptcontext` — `surface_bridge.ml:101-109`; record fields restricted to PaymentKeyHash/Integer/PosixTime/Lovelace — `surface_resolve.ml:729-735, 750-757`), so "no script-hash field type on this surface" (header `:76-79`) is **true** and `PubKeyHash → PaymentKeyHash` is the only bytes spelling available on this route (FC07's `beneficiary:PubKeyHash`, `FC07-gift-simple/pascard/port.pascard:7`, belongs to the separate script-record route). |
| 2 | Surface legality | **FAIL — F-1** | One unsanctioned identifier (`Call`, reserved). Every other form is sanctioned: `(** … *)` header (PAS-02); shell 2 clause order (PAS-17(2); accepted precedents CU-019 `:37-45`, CU-029 `:39-48`); typed 56-zero const (PAS-08, PAS-21(3), FC02 `port.pascard:3`); record with lowercase snake_case fields (PAS-04, PAS-14; attested in accepted CU-005 `highest_bidder`/`highest_bid`); exhaustive two-branch `case` with bare labels and FC05-exact punctuation `end;` / `end` / `end` / `end.` (PAS-06 vs `FC05-vault-claim-cancel/pascard/vault.pascard:15-26`); `require …;` + final bare `accept` (PAS-07 vs `FC01-vesting/pascard/claim.pascard:8-10`). A7 clean: no `uses` pseudo-import, no embedded UPLC, no cross-language leakage (no Scala/Aiken `when … is`, no PlutusTx `::`, no `txInfoSignatories`, no `expect`) — a scan of the code body for foreign/forbidden tokens returned only header-prose hits. |
| 3 | Idiomaticity | **PASS** with quality note F-4 | The body reads exactly like FC05/FC06; naming follows PAS-14 throughout. |
| 4 | Honesty | **PASS** — no class-4 finding, therefore **not** REJECT | Every testable claim in the header, `SOURCE.md` and `LIMITATIONS.md` §pascard was checked and held (§Claims audited). No fabricated verification data: `VERIFICATION.md`'s pascard exit/diagnostic reproduce byte-for-byte. The lane disclosed its own weak points (posture split, `ValuePaidToAtLeast` deliberately not substituted, net relation, liveness loss). The one wrong record label (F-1b) is a controller mechanical-state field, not a lane claim. |
| 5 | License/provenance | **FAIL — F-2** (blocking), F-3 (minor) | All other A1 fields present and verified: unit-id `:87`, corpus-row CC-0038 `:88`, repo `:89`, pin `:90`, path `:91`, source sha256 `:92` (recomputed ✓), license MIT `:93` (verified in the pinned repo's LICENSE ✓), base commit `:95` (exists ✓), purpose `:94`, reviewer `:98` = `queued` — correct, since `review-log.jsonl` (80 rows) contains **no** CU-038 row, i.e. no earlier review round, so no reviewer id belongs there (PAS-21(1)). |
| 6 | Parse evidence | **PASS on the data**, with the F-1b label correction required | `VERIFICATION.md:37-42` records command, exit 1, mechanical state and the first diagnostic at the baseline pin; I reproduced exit 1 and the identical diagnostic string. The state label misattributes the cause (F-1b) and must be re-recorded as `parsed-clean` after F-1 lands. |

## A6 determination — `a6_confirmed: false`

- Condition (b) of rubric §5 **holds**: the failure is reproduced (exit 1, `108:21 [PASC-P5-E010] expected an action constructor`) and logged (`VERIFICATION.md:42`, `coverage.jsonl`).
- Condition (a) **fails**: the rejected form is not sanctioned by the locked fixture, the Phase 8 authority or the style guide — it is a reserved word of the PasCard lexer (`lexer.mll:38`, matched case-insensitively at `:109-112`), unparseable on the pre-lock route **and** on any locked route.
- Additionally the artifact is not a locked-surface artifact at all: it is PAS-17 shell 2 route register, and it parses clean (exit 0) once the single identifier is renamed. `accepted-pending-route` must therefore **not** be recorded for this artifact; the correct post-fix state is `parsed-clean`.

---

## Corrections for the revise lane (fresh lane, notes attached; ≤2 revise rounds, rubric §4)

1. **(blocking, F-1)** `:108` → `type ProxyAction = (Invoke, Upgrade);` and `:111` → `  Invoke: begin`. Constructor stays **first** (Constr 0 keeps the Call policy, PAS-18). `Invoke` verified: lexes as IDENT, whole file parses clean, exit 0. (`CallLogic` equally verified; do **not** use `Call`, `CALL`, `call`, `Add`, `When`, `Of`, `Not`, `And`, `With`, `As`, `Do`, `Unit`, `List`, `Bound`, `Otherwise` — all reserved.)
2. **(blocking, F-1 record)** Add the reserved-word rename to the header (near the ABI note `:83-85`) and to `LIMITATIONS.md` §pascard: source constructor `Call` (`UpgradeableProxyValidator.scala:29`) is unspellable because `call` is reserved (`src/pascard/lexer.mll:38`); rendered `Invoke` at declaration position 0, wire ABI unchanged.
3. **(blocking, F-2)** `:97` → `lane: w1-cu-038-pascard` (match `coverage.jsonl`), unless the controller rules wave-wide to keep CC-row header ids and align the ledger instead — in which case record that exception in the unit's LIMITATIONS.
4. **(minor, F-3)** Settle `date:` — header `:96` `2026-09-22` vs `SOURCE.md:12` `2026-09-23`; apply whichever convention the controller pins (this reviewer cannot edit `SOURCE.md`).
5. **(quality, F-4)** Trim the banner to ≈45 lines per the concrete suggestion; move nothing out of `LIMITATIONS.md`.
6. **(minor, F-5)** One LIMITATIONS line each for source `:51` (`findOwnInputOrFail`, plumbing whose consumers are recorded gaps) and source `:95-104` (failure-message strings, no carrier — PAS-15(4)).
7. **(optional, N-2)** Tighten header `:22-23` to say the datum-shape leg is enforced where a datum field is read (Upgrade branch), the Call branch rejecting unconditionally.
8. **After the fix:** re-run `_build/install/default/bin/pascard parse <artifact>` and record exit + diagnostic; the expected result is exit 0 (`name: CardanoFoundationTemplateUpgradableProxy / params: [Context] / body: [case]`) and mechanical state `parsed-clean` — **not** `parse-rejected-route-prelock`.

No posture change is required (§Posture ruling). Do not weaken or strengthen any leg to satisfy a route.

---

## Checks run (this session, exact commands)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-038-…/CU-038-….pascard` → `3143e0d56f87126c9c8d30fe99c106f2fbf0599d3f3095871649164bb2713a89` (matches the ask and `coverage.jsonl`; recomputed identically after every pipe experiment).
2. `shasum -a 256 /Users/angerman/…/cbc86fc5d5a2/upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala` → `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` (matches ask, SOURCE.md:9, header:92, units.jsonl, catalogue-map.jsonl); `wc -l` → 105; **read in full**.
3. `_build/install/default/bin/pascard parse <artifact>` → exit 1, `…pascard:108:21: error: [PASC-P5-E010] expected an action constructor` (the ask's named check, at the named scale — the whole artifact, from the repo root).
4. `pascard parse /dev/stdin < <artifact>` (control) → same diagnostic, exit 1.
5. `perl -pe 's/\bCall\b/Invoke/g if $. == 108 || $. == 111' <artifact> | pascard parse /dev/stdin` → exit 0; same with `CallLogic` → exit 0. No file written; `git status --porcelain examples/corpus-idiomatic` → clean.
6. `pascard parse` on the sibling CU-037 pascard artifact → exit 0 (isolates the collision to the identifier).
7. Keyword-collision scan of all 34 `examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard` action enums against the 84 keywords extracted from `src/pascard/lexer.mll` → exactly one collision (this artifact, line 108, `Call`); candidate replacements `Invoke`/`CallLogic`/`CallAction`/`Delegate` verified IDENT.
8. Source reads for the A3 sanction chain: `src/pascard/lexer.mll:1-200`, `src/pascard/surface_bridge.ml:98-112, 300-330`, `src/pascard/surface_resolve.ml:668, 726-760, 776-783`, `src/pascard/parser.mly:2408, 2891`, `src/pascard/pascard_main.ml:115-140`, `src/pascard/datum_bound.ml:1-40`, `src/pascard/product_compile.ml:890-975`.
9. Authority reads: `REVIEW-RUBRIC.md` (full), `sections/pascard.md` (full, PAS-01…PAS-21 + parse-gate note), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (full; sha256 `3a8ae2ce…` matches `campaign.lock.json`), `examples/family/contracts/FC01-vesting/pascard/claim.pascard`, `FC02-hello-owner/pascard/port.pascard`, `FC05-vault-claim-cancel/pascard/vault.pascard`, `FC06-htlc-hashlock/pascard/port.pascard`, `FC07-gift-simple/pascard/port.pascard` (all full); `pascard parse` on FC07 → exit 0. Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` text-searched for `action constructor` / `reserved` / `keyword` / `enum` / `PASC-P5-E010` → no rule on constructor naming or reserved words (it does not sanction or forbid the form; the style guide and the lexer govern).
10. Precedent reads: CU-005, CU-019, CU-029, CU-037 pascard artifacts (shells, const spellings, field naming); `review-log.jsonl` (80 rows) → CU-005/CU-017/CU-019/CU-029/CU-032/CU-041/CU-112/CU-148/CU-201 × pascard **ACCEPT** as revised pilot artifacts, CU-084 × pascard ACCEPT round 1; **no** CU-037 or CU-038 row (first round).
11. Ledger reads (read-only, nothing written): `units.jsonl` + `catalogue-map.jsonl` CC-0038 row, `coverage.jsonl` CU-038 rows (all five languages) and lane-id counts (120 `w1-cu-`, 0 `w1-cc-`), `campaign.lock.json` (base commit, corpus + fixture digests).
12. License check at the pin: `head -5 …/cbc86fc5d5a2/LICENSE` → `MIT License` / `Copyright (c) 2025 Cardano Foundation`.
13. Binary-currency check: `find src/pascard -type f \( -name '*.ml' -o -name '*.mly' -o -name '*.mll' \) -newer _build/install/default/bin/pascard` → **empty** (no pascard source is newer than the installed executable; no staleness signal, so no staleness finding to record). No `dune build` / `make` was run, per the ask.
14. Header-vs-ledger field comparison across all 34 units (lane ids, header dates vs `SOURCE.md` translation dates) → F-2/F-3 scope evidence.

## Not checked (explicitly out of reach this session)

- **No build, no compile, no evaluation.** I ran only the pre-built `_build/install/default/bin/pascard parse` (syntax + surface resolution). I did **not** run `pascard compile`/`check`, did not produce UPLC or a sourcemap, and did not execute or measure anything on-chain; consequently "Call rejects everything / Upgrade accepts any owner-signed tx" is my reading of the sanctioned semantics of `SignedBy` (FC01/FC02/FC05 + `datum_bound.ml`'s `signer_present_bound`), **not** an executed result.
- **No corpus code was executed**; the corpus root was read and hashed only.
- The other four languages of CU-038 (`.abas`, `.cabol`, `.clog`, `.karda`) — out of scope for this per-artifact review.
- Upstream GitHub state: I did not fetch `cardano-foundation/cardano-templates` or verify that commit `cbc86fc5d5a2…` exists upstream; provenance was verified against the pinned local corpus copy, whose sha256 matches the ledger, `SOURCE.md` and the artifact header.
- The lane's actual authoring date (F-3): unverifiable from the repo — the W1 authoring commit `6697c680e` is dated 2026-09-23 13:03 +0900, the headers say 2026-09-22, and no lane report exists in the repo (bias control).
- Whether the 56-zero `nobody` const behaves as an unsatisfiable signer at run time in the emitted UPLC (no compile run); the accepted pilot precedent CU-019 uses the identical device as a signer requirement.
- The controller's PAS-20 posture reconciliation across the unit's five artifacts (F-1..F-5 above concern this artifact only).

## Verdict

**REVISE** — round 1 of at most 2 (rubric §4). Two blocking findings: F-1 (class 2, reserved-word action constructor — the artifact cannot parse on any route as written) and F-2 (class 5, header lane id contradicts PAS-21(2) and `coverage.jsonl`). Fidelity, honesty and the parse-evidence data itself are sound: this is a well-researched, accurately disclosed translation with one lexical defect and one provenance-token defect, both fixed by the seven-line correction list above. **a6_confirmed: false** — the rejection is not a pre-lock-route artifact, so `accepted-pending-route` is unavailable; after correction the expected mechanical state is `parsed-clean` (exit 0), demonstrated this session.
