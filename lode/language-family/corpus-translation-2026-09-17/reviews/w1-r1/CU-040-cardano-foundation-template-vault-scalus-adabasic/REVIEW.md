# VERDICT: REVISE — CU-040-cardano-foundation-template-vault-scalus × adabasic (W1 round 1)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22 (review round W1-r1, campaign plan T-14/T-21)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to exist and
  to be an ancestor of HEAD (`git cat-file -t` → `commit`; `git merge-base --is-ancestor … HEAD` → true)
- repo HEAD at review time: `6697c680e` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts
  across 24 units…"), branch `integration/corpus-idiomatic-translation-20260917`; no branch switch, git
  read-only only
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.abas`
  sha256 `65534e43904544fc2dd176b3f2d4eb6ae3b3cada62aadfe18211835e0f89420e` — **verified by my own
  `shasum -a 256`**, equal to the ask's pin and to `coverage.jsonl` `artifact_sha256`
- **a6_confirmed: true** (§5)
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w1-r1/CU-040-cardano-foundation-template-vault-scalus-adabasic/`, created with `mkdir -p`).
  No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`) was modified — all were read only. No `src/`, `test/`, `Makefile`,
  `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, or locked-surface-migration file
  was created, modified, or staged. The artifact and unit docs were not modified. No corpus code was
  executed (corpus files read and hashed only). No `dune build` / `make` was run; the parse check used
  the pre-existing `_build/install/default/bin/adabasic` as the ask prescribed.
- bias control: the translator's self-report was not requested, not reconstructed, and is not in the
  repo. `SOURCE.md`/`LIMITATIONS.md` were treated as controller-assembled claims to audit; **none was
  credited as proof** — every claim below was re-derived from the artifact bytes, the corpus source,
  the pinned library copies, the authorities, or the ledgers.

## 0. Verdict in one paragraph

The artifact is a reject-all fail-closed rendering (ABA-22 rung b) of the Scalus two-key time-locked
vault: all four redeemer arms and `CASE ELSE` end in `REJECT`, with per-arm owe-comments tracing every
source leg by line cite. Its operational surface is exactly 20 lines and **every form is verbatim
fixture/LD-A4 sanctioned** (§3.2); the pre-lock route rejection is reproduced byte-identically
(exit 1, `.abas:67:1 [ABAS-E2101] TARGET requires a dotted target name` — line 67 is the ABA-03-mandated
locked spelling `TARGET PlutusV3`), so the A6 gate is confirmed (§5). Provenance is complete against
the work-order template's exact 12-key header (§3.5), license MIT verified in the pinned repo copy, and
every boundary-grounding claim (scalus `isSignedBy` = `signatories.contains`, `isEntirelyAfter`'s three
arms, LD-A3's ValidityStart semantics, `Lovelace = BigInt`) checks out against the corpus-pinned library
sources line-for-line (§3.4). **One blocking finding remains**: the Deposit arm's owe-comment traces
`VaultValidator.scala:94` as "the new datum carrying the same Amount" — but :94 requires the new datum's
amount to equal the **output's** lovelace, which :91+:92 make strictly **greater** than the old datum's
Amount; the recorded trace is false under the source's semantics and jointly unsatisfiable with the
owe-list's own neighboring items (F-1, §4, exact correction prescribed). Per the rubric (ACCEPT = zero
findings in all six classes) and the campaign's own calibration (t17-r3 B-1: a documentation-only record
contradiction is REVISE-grade, correction applied verbatim), the verdict is **REVISE** with a single
comment-only correction; the cell is ACCEPT-equivalent once F-1 is applied exactly and nothing else
changes.

## 1. Materials read (all in full this session)

| Material | Verification |
|---|---|
| artifact `.abas` (153 lines) | sha256 `65534e43…` == ask pin == coverage.jsonl |
| corpus source `VaultValidator.scala` (257 lines), pinned copy `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/fullstack/` | sha256 `95e48a9f…` == ask pin == artifact header :6 == SOURCE.md == units.jsonl `source_sha256` |
| `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (unit companions) | read in full; claims audited, none credited as proof |
| locked fixture `test/family/locked_fc01/family_vesting_claim.abas` | sha256 `964b9604…` == the pin in `sections/adabasic.md:9` |
| `sections/adabasic.md` (style authority, v1.1 incl. ABA-21…ABA-24), `REVIEW-RUBRIC.md`, `WORK-ORDER-TEMPLATE.md` §7 | read in full |
| Phase 8 authority: `PHASE8-DESIGN-ACTIONS.html` (spot-checked: `id="ld-a3"` anchor, `REJECT "refund is unavailable"`, 5× `TARGET PlutusV3`/`SELECT CASE REDEEMER`, "millisecond"/"rejects an infinite or malformed lower" wording) + its mirror `phase8-action-ledger.json` (LD-A3/LD-A4 `acceptance_rule` read verbatim) | both read |
| pinned scalus `ea3f939bdc3b`: v3 `Contexts.scala` (:80 `type Lovelace = BigInt`; :1093-1094 `isSignedBy` = `signatories.contains`), v1 `Contexts.scala` (:141-145 `finiteOrFail`; :253-260 `isEntirelyAfter`) | read at cited lines; all artifact/LIMITATIONS citations exact |
| pinned aiken `vault.ak` (:30 `validator vault(owner: VerificationKeyHash, waitTime: Int)`) | read for the CU-039 cross-reference claim |
| pinned `cardano-templates` copy `LICENSE` | "MIT License / Copyright (c) 2025 Cardano Foundation" |
| precedents/siblings: CU-017 `.abas:44-66` (pilot r2 ACCEPT reject-ladder), CU-005 `.abas:1-14` (pilot r1 ACCEPT header), CU-022 `.abas:10-11,29,61,69,84-100`, CU-039 `.abas:1-30,46` | read |
| ledgers (READ ONLY): `units.jsonl` (CU-040 row), `coverage.jsonl` (CU-040 adabasic row), `review-log.jsonl` (80 entries; conventions and precedent verdicts) | read; hashes pinned in SHA256SUMS with expected-drift note |

## 2. Class scores

| # | Class | Score | Basis |
|---|---|---|---|
| 1 | Fidelity (blocking) | **FAIL → REVISE** | F-1: the Deposit owe-comment alters the operator of `VaultValidator.scala:94` in the arm's traceability record, with no correcting LIMITATIONS entry. Every other leg, branch, literal and cite verified exact (§3.1) |
| 2 | Surface legality (blocking) | PASS | 20/20 operational lines verbatim fixture/LD-A4; no invented syntax, no pre-lock form, no cross-language leakage (§3.2) |
| 3 | Idiomaticity (quality) | PASS | matches the accepted CU-017 reject-ladder shape; ABA-17 naming; ABA-18 layout; one non-blocking phrasing observation O-1 (§3.3) |
| 4 | Honesty (blocking) | PASS | every testable SOURCE.md/LIMITATIONS.md claim verified true, including all scalus boundary groundings; "Not run" gate disclosure honest; no overstatement, no fake data (§3.4). F-1 is a trace error, not dishonesty: it over-claims nothing (the artifact operationally claims only reject-all, which is true) and fabricates nothing |
| 5 | License/provenance (blocking) | PASS | template §7's exact 12 keys, exact order, consecutive (`.abas:1-12`); values verified against units.jsonl, the real source hash, and the pinned LICENSE (MIT); `reviewer: queued` correct for round 1 (template §7: "The lane always writes the literal `reviewer: queued`"; ABA-24(1)). Wave-wide lane-token scheme conflict recorded as systemic S-1 for the controller — not a lane correction (§3.5) |
| 6 | Parse evidence (blocking) | PASS | VERIFICATION.md adabasic section complete (command, exit 1, state `parse-rejected-route-prelock`, diagnostic); reproduced byte-identically by my own run (§3.6); A6 → true |

## 3. Per-class evidence

### 3.1 Fidelity (class 1) — full leg-by-leg audit

Source shape: `VaultValidator` takes **no parameters** (`object VaultValidator extends Validator`,
:63-64 — the artifact's ABA-24(3) non-applicability claim is correct, and the aiken sibling differs as
stated: `vault.ak:30 validator vault(owner: VerificationKeyHash, waitTime: Int)`). Purpose: `spend`
override only (:66-79) — artifact declares `SPENDING CONTEXT Ctx` (`.abas:71`), purpose preserved (A9),
no swap. Datum `State` (:14-22), redeemer `Action` (:25-29), `Status` (:31-33) — artifact header traces
all three exactly.

Every line cite in the artifact was checked against the source; all are exact:

- Header block (`.abas:14-64`): `:63-79` spend/object block (see O-3), `:14-22` State fields and order,
  `:31-33` Status, `:25-29` Action, `:100-102` status-freeze comment+require, `:112-115` owner signature,
  `:136-137` upper-bound + sum, `:146-161` finalize, `:167-170` recovery signature, `:72`
  `getOrFail(NoDatumExists)` (carried by the `DIM` decode per LD-A3 — "Nothing, a malformed datum …
  rejects at the DIM statement" — `.abas:72-75` comment is accurate), `:73` redeemer decode totality →
  `CASE ELSE REJECT "unsupported redeemer"` (`.abas:145-149`) faithful to `to[Action]` failing on
  non-Action data.
- Deposit owe-list (`.abas:79-95`): `:81-103` ✓, `:82-86`/`:197-202`/`:209-216` exactly-one continuing
  output + inline-datum owner/recoveryKey preservation ✓, `:86`/`:194-195` own-address ✓, `:88-89`
  ADA-only ✓, `:91` strict increase ✓, `:92`/`:188-192` input == Amount ✓, **`:93-102` → F-1 (the
  "same Amount" mis-trace of :94)**.
- InitiateWithdrawal owe-list (`.abas:96-115`): `:105-144` ✓, `:106-109` Status Idle ✓, `:112-115` owner
  signature ✓ (`:113` ByteString→PubKeyHash lift ✓), `:117-124`/`:197-202` continuing output ✓,
  `:127-130` value conservation ✓, `:139-143` Pending + deadline equality ✓, `:136` upper bound ✓,
  `:132-135` the source's own backdating comment ✓ — the artifact's refusal to substitute
  `Ctx.ValidityStart` (the only exposed bound) is correct: it would reintroduce exactly the attack the
  source comment rules out. ABA-20 "Full validity interval access … Gap until spelled" corroborates.
- FinalizeWithdrawal owe-list (`.abas:116-130`): `:146-161` ✓, `:147` Pending ✓, `:148` entirely-after
  ✓, `:149-150`/`:188-192` entire vault spent ✓, `:152-153` no return to vault ✓, `:154-160` ≥1 owner
  output totalling ≥ Amount ✓; "the source arm has no signer check" ✓ (no `isSignedBy` in :146-161) —
  the drain reasoning is sound (with :92-class input==amount and no-return legs, the payout legs are the
  only owner binding).
- Cancel owe-list (`.abas:131-144`): `:163-184` ✓, `:167-170` recovery signature ✓ (`:168` lift ✓),
  `:172` Pending ✓, `:174-175` continuing output ✓, `:209-216` same owner/recoveryKey ✓, `:176-177`
  amount unchanged ✓, `:178-181` output lovelace == Amount ✓, `:182` new datum Idle ✓, `:183` waitTime
  unchanged ✓.

Posture audit (ABA-22): the expressible legs are exactly the two signature legs (`IN Ctx.Signers`,
ABA-15) and the Finalize deadline leg (`Ctx.ValidityStart > …`, ABA-14/ABA-21 strict family) — I could
find no other sanctioned construct covering any remaining leg (no output/address/value inspection, no
output-datum decode, no iteration, no arithmetic, no enum equality in the ABA-20 table or the
fixture/LD-A3/LD-A4 texts). Each arm's fail-closed rationale is sound (spelling only the expressible leg
and accepting would authorize a drain: stolen owner key for Initiate, recovery key for Cancel, anyone
post-deadline for Finalize, state-machine corruption for Deposit — the source's own :100-101 comment
says so). Reject-all is the ABA-22-sanctioned posture ("When the whole policy is inexpressible,
reject-all is a permitted posture — DO (CU-017 …)"), one message per arm, and the **net acceptance
relation is stated** in both the artifact (`.abas:50-52`: accepts no spends; strictly stronger) and
LIMITATIONS ("strictly stronger than the source") as ABA-22 requires. No silent simplification: every
dropped leg is enumerated in an owe-comment or LIMITATIONS. Error strings: 29 `inline val`s at :219-256
("~30" ✓) collapse to one REJECT message per arm — recorded in LIMITATIONS ✓.

**One defect** (F-1, §4): the :94 trace. It is blocking because class 1 covers any policy-bearing
operator "altered … in the translation without a limitations entry", the owe-comment is the arm's A2
traceability record, and no LIMITATIONS entry corrects it (the adabasic section says only "lovelace
conservation"). It is repairable with a one-line comment edit → REVISE, not REJECT.

### 3.2 Surface legality (class 2) — PASS

Complete operational inventory (my run: `grep -nvE "^\s*'"` on the artifact, blanks removed — 20 lines):

```
66:CONTRACT FamilyVault            67:TARGET PlutusV3          68:USES StateV1
70:VALIDATOR Vault                 71:    SPENDING CONTEXT Ctx
75:    DIM VaultState AS State = Ctx.Datum
77:    SELECT CASE REDEEMER
78/96/116/131:        CASE Deposit|InitiateWithdrawal|FinalizeWithdrawal|Cancel
95/115/130/144/149:            REJECT "…"
145:        CASE ELSE
150:    END SELECT                 151:END VALIDATOR           152:END CONTRACT
```

Sanction per form: `CONTRACT/TARGET PlutusV3/USES <Module>/VALIDATOR/SPENDING CONTEXT Ctx/DIM … AS … =
Ctx.Datum/END VALIDATOR/END CONTRACT` — fixture verbatim (`family_vesting_claim.abas:1-3,5-7,14-15`;
LD-A3 acceptance_rule table). `SELECT CASE REDEEMER / CASE <Name> / CASE ELSE / END SELECT` and
`REJECT "message"` — LD-A4 verbatim (ledger `acceptance_rule`: "SELECT CASE REDEEMER CASE Claim ACCEPT
CASE Refund REJECT \"refund is unavailable\" CASE ELSE REJECT \"unsupported redeemer\" END SELECT";
HTML authority contains the same example; ABA-12/ABA-06). `State` as the type exported by `StateV1`
mirrors the fixture's `VestingDatum`/`VestingDatumV1` pattern (LD-A3: "Resolve one module and its
exported types"). Comments: apostrophe-only (my grep for `REM`/`*>`: none) per LD-A3/ABA-02. No `WITH`
nesting, no dotted `TARGET`, no `TRANSACTION_*` builtins, no `MATCH/WHEN`, no loops, no `CONST`, no
`TYPE`, no `REQUIRE … ELSE`, no numeric REJECT codes, no sibling-language syntax (ABA-19 clean), no
invented context fields (ABA-08: only `Ctx.Datum` used; `Ctx.Signers`/`Ctx.ValidityStart` appear in
comments only), no identity literals (ABA-16), no embedded UPLC, no pseudo-imports (A7). Layout:
4/8/12-space indent per level, one statement per line, zero tabs (my `awk`/`grep` runs), single >72-col
line is the 81-char `source-sha256` header line — identical in kind to the accepted CU-005/CU-022
headers.

Route behavior is not the legality test (ask §2): the route's rejection at :67 targets the
**locked-mandated** spelling `TARGET PlutusV3` (ABA-03 DO; its DON'T is the pre-lock dotted
`TARGET Cardano.PlutusV3` the old register expects) — evidence of locked-surface use, not a defect.
Conversely nothing in the artifact is an old-register form.

`USES StateV1` stand-in: `VestingDatumV1` occurs **nowhere** in `src/` (my grep: empty) and only in the
three locked-fixture files under `test/family/locked_fc01/` — i.e. even the fixture's own module has no
schema product at this base, so LIMITATIONS' "no schema products resolve at this base" is true and
`StateV1` stands exactly where the fixture's `VestingDatumV1` stands. LD-A3 makes unresolved names a
*checking* failure, unreachable at this base because the route rejects at parse. Honestly disclosed in
both the artifact schema note (`.abas:57-64`) and LIMITATIONS.

### 3.3 Idiomaticity (class 3) — PASS

Reads as the accepted CU-017 exemplar (ABA-22 DO): owe-comment blocks + one `REJECT "… cannot be
verified"` per arm + `CASE ELSE` → `REJECT "unsupported redeemer"` — byte-shape identical to
CU-017 `.abas:44-66` (pilot-r2 ACCEPT). Naming per ABA-17: `CONTRACT Family<Unit><Phrase>` =
`FamilyVault`; PascalCase validator `Vault`; `Ctx`; PascalCase local `VaultState`; PascalCase case
labels matching the source constructors. Comments carry the A2 trace with line cites, the ABA-10
"rationale comment when intent is not obvious" discipline, and the ABA-21-style per-helper grounding
citation (pinned scalus + LD-A3 + CU-022 pin) that v1.1 requires for time-fence mappings — for
`isEntirelyAfter` (a helper ABA-21 does not itself pin) the artifact grounds per-helper from the pinned
library, which is the ABA-21 principle ("pinned BY THE HELPER"), and lands on the strict `>` family
spelling, consistent with ABA-21's vodka mapping. Observation O-1 (§4) on one precedent-citation
phrasing; no rewrite required.

### 3.4 Honesty (class 4) — PASS

Every testable claim in SOURCE.md and the adabasic LIMITATIONS section, re-derived independently:

| Claim | My verification |
|---|---|
| "All four arms fail closed (REJECT)" | artifact bytes: 5 `REJECT`s, zero `ACCEPT`/`REQUIRE` (inventory §3.2) |
| "artifact accepts no spends — strictly stronger" | all CASE arms + ELSE terminate in REJECT; missing datum → DIM (LD-A3); wrong purpose → SPENDING CONTEXT (LD-A3) |
| expressible legs "documented in owe-comments, not spelled" | `VaultState.Owner IN Ctx.Signers` (`.abas:100-101`), `VaultState.RecoveryKey IN Ctx.Signers` (`.abas:134-135`), `Ctx.ValidityStart > VaultState.FinalizationDeadline` (`.abas:124-125`) — comments only; no REQUIRE in the file |
| "a spelled REQUIRE could not lead to ACCEPT and would not change the net relation" | trivially true: each arm ends in unconditional REJECT; posture independently sanctioned by ABA-22's accepted CU-017 DO (see O-1 on the CU-022 citation) |
| upper-bound gap + backdating rationale | source :132-137 read; ABA-20 "Full validity interval access … Gap until spelled" |
| "no enum-equality or constructor-literal spelling (ABA-16/ABA-20)" | ABA-20 table rows "In-file type declarations … ENUM" and "Constants … open decision"; nothing sanctioned in fixture/LD-A3/LD-A4 |
| ByteString→PubKeyHash at :113/:168; stand-in presents key hashes "(same policy, recorded type presentation)" | source :15-16, :113, :168 read; the decode-time narrowing consequence is recorded (cabol section states the strictening explicitly; adabasic records the presentation) — arms REJECT regardless, so no behavioral difference arises |
| "USES StateV1 … no schema products resolve at this base … distinct from sibling CU-039's WithdrawDatumV1" | grep evidence §3.2; CU-039 `.abas:46 USES WithdrawDatumV1` |
| "~30 inline error strings collapse to one REJECT per arm" | 29 `inline val` error constants at :219-256; 5 REJECT messages |
| "Not run: dune exec adabasic -- parse (lane forbids compiler runs …)" | honest: VERIFICATION.md records the controller-run gate instead; consistent with template §"the lane never runs it (L-4, A5)" |
| scalus groundings: `isSignedBy` = `signatories.contains` (v3 :1093-1094); `isEntirelyAfter` (v1 :253-260): inclusive → `time < fromTime`, exclusive → `time <= fromTime`, `case _ => false`; `finiteOrFail` (v1 :141-145); pin `ea3f939bdc3b` "the same pin CU-022 cites" | all four read at the cited lines in the corpus-pinned copy — exact; CU-022 `.abas:29` cites `scalus3/scalus ea3f939b` |
| artifact header: "`Ctx.ValidityStart > deadline` on both finite bound classes (LD-A3: closed t → t, open t → t+1 ms), both sides reject unbounded" | re-derived: closed b — source accepts ⟺ d<b; surface ValidityStart=b ⟹ b>d — identical. Open b — source ⟺ d≤b; surface b+1>d ⟺ b≥d ⟺ d≤b — identical. Non-finite — source `case _ => false` (v1:259); LD-A3: "Infinite and malformed lower bounds reject when the property is evaluated" — both non-accepting. LD-A3 text read from the ledger mirror and spot-checked in the HTML authority |
| "Amount Lovelace" schema-note presentation | v3 Contexts.scala:80 `type Lovelace = BigInt` — source :18 is `BigInt`; alias-faithful |
| "The validator takes no parameters … CU-039 differs: bakes owner and waitTime into validator parameters" | :63-64 no-parameter object; `vault.ak:30 validator vault(owner: VerificationKeyHash, waitTime: Int)` |
| SOURCE.md fields (row CC-0040, repo, pin, path, sha, MIT, base commit, "Provenance verified by lane: yes") | all match units.jsonl's CU-040 row and my own hash runs; provenance claim independently confirmed true |

No overstated fidelity claim, no missing limitation for a dropped leg, no fake verification data found.
The one false statement in the whole record set is F-1's "same Amount" phrase — an inaccurate source
trace inside an owe-comment, classified under class 1 (repairable), not class 4: it inflates nothing
(the artifact claims strictly-less-than-source acceptance everywhere) and fabricates nothing.

### 3.5 License/provenance (class 5) — PASS (with systemic S-1 for the controller)

`WORK-ORDER-TEMPLATE.md` §7 pins "the twelve keys below … same order, no extra keys, none omitted,
nothing between the lines", AdaBasic prefix `'`. Artifact `.abas:1-12` matches key-for-key in order:
`unit-id` (= units.jsonl `unit_id`), `corpus-row: CC-0040`, `source-repo`, `source-commit` (== units
pin), `source-path` (== units path; the units.jsonl note about `vault/fullstack/` ordering honored),
`source-sha256` (== my shasum of the real file), `license: MIT` (== units.jsonl; pinned copy's LICENSE
reads "MIT License / Copyright (c) 2025 Cardano Foundation" — A8 clean, no GPL/AGPL), `purpose:
spending` (source's purpose, A9), `base-commit: 2c2700dcc…` (== campaign.lock pin per template §7 and
coverage `baseline_pin`), `date: 2026-09-22` (see O-2), `lane: w1-cc-0040-adabasic` (see S-1),
`reviewer: queued` — correct: template §7 "The lane always writes the literal `reviewer: queued`";
ABA-24(1) "filled ONLY by the controller … after ACCEPT"; this is a round-1 artifact with no prior
review (review-log.jsonl has no CU-040 entry — my scan of all 80 entries). SOURCE.md carries the same
provenance set. Header-key spelling (lowercase-hyphen) follows the template, not ABA-02's illustrative
PascalCase example — identical to pilot-r1-ACCEPTED CU-005's header (`.abas:1-12` compared), so the
convention is established by accepted precedent.

### 3.6 Parse evidence (class 6) — PASS

VERIFICATION.md adabasic section records: command `dune exec adabasic -- parse <artifact>` (executed
via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `…CU-040….abas:67:1: [ABAS-E2101] TARGET requires a dotted target name`. My own run from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.abas:67:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the logged diagnostic (and to coverage.jsonl's `diagnostic` field); exit matches;
state label matches the ask's expected `parse-rejected-route-prelock`. Line 67 col 1 is
`TARGET PlutusV3` — the locked spelling ABA-03 mandates and the pre-lock route cannot accept (it wants
the dotted old-register form). A5 satisfied; failure reproduced and logged → the A6 precondition (b)
holds.

## 4. Findings

### F-1 (blocking, class 1 fidelity — repairable, comment-only) — Deposit owe-comment mis-traces `VaultValidator.scala:94`

- **Location:** artifact `.abas:85-89` (Deposit arm owe-list).
- **Defect:** the text "and the new datum carrying the same Amount, WaitTime, FinalizationDeadline and
  Status (:93-102 — a deposit must not flip the withdrawal state machine)" records the continuing
  output's datum as **preserving** the old datum's `Amount`. The cited source requires instead:
  `require(newDatum.amount == value.getLovelace, VaultAmountChanged)` (:94, with `val value = out.value`
  at :88; error string :223 "Datum amount must match output lovelace amount") — equality with the
  **output's** lovelace, which :91 (`value.getLovelace > ownInput.resolved.value.getLovelace`) and
  :92→:188-192 (`datum.amount == ownInput…getLovelace`) make **strictly greater** than `datum.amount`.
  "Same Amount" is therefore false under the source's semantics and jointly unsatisfiable with the
  owe-list's own items "lovelace strictly increased (:91)" and "the spent input equal to Amount (:92,
  :188-192)". WaitTime (:95), FinalizationDeadline (:96-99) and Status (:102) **are** preservation
  checks and are traced correctly.
- **Why blocking:** rubric class 1 (a policy-bearing operator altered in the translation's
  traceability record, with no LIMITATIONS entry correcting it — the adabasic section says only
  "lovelace conservation"); checklist A2 requires traceable policy decisions. Campaign calibration:
  t17-r3 B-1 was REVISE-grade on a documentation-only record contradiction ("B-1 documentation-only",
  review-log.jsonl `t17-r3-CU-041-adabasic`; correction applied verbatim per commit d29be75ea), and
  ABA-21 makes a record contradicted by its own cited bytes "a review-blocking … defect … even when it
  under-claims". Concrete downstream harm: a post-route revise lane implementing Deposit from this
  owe-list would spell `newDatum.amount == datum.amount` — an altered policy that also deadlocks the
  arm against its own recorded :91/:92 legs.
- **Exact correction (verbatim replacement, comment-only; no operational line changes):**

  replace `.abas:85-89`

  ```
              ' lovelace strictly increased (:91), the spent input
              ' equal to Amount (:92, :188-192), and the new datum
              ' carrying the same Amount, WaitTime,
              ' FinalizationDeadline and Status (:93-102 — a deposit
              ' must not flip the withdrawal state machine).
  ```

  with

  ```
              ' lovelace strictly increased (:91), the spent input
              ' equal to Amount (:92, :188-192), and the new datum
              ' carrying Amount equal to the output lovelace (:94)
              ' and the same WaitTime, FinalizationDeadline and
              ' Status (:95-102 — a deposit must not flip the
              ' withdrawal state machine).
  ```

  (12-space comment indentation preserved as in the file; all lines ≤ 72 columns; the em dash and the
  apostrophe-comment form are unchanged in kind.)
- **Consequences:** the file sha256 changes (controller updates `coverage.jsonl artifact_sha256` at
  integration); the first parse diagnostic stays byte-identical `.abas:67:1 [ABAS-E2101]` because the
  edit sits after line 67; mechanical state stays `parse-rejected-route-prelock`. No LIMITATIONS change
  is required (no entry repeats the error). No other edit is authorized: per L-5 the correction goes to
  a **fresh** revise lane with these notes attached.

### S-1 (systemic — for the controller; NOT a revise-lane correction for this unit)

Lane-token scheme conflict: artifact header `.abas:11` `lane: w1-cc-0040-adabasic` (CC-row-based) vs
`coverage.jsonl` CU-040-adabasic row `"lane": "w1-cu-040-adabasic"` (unit-based) vs ABA-24(2)
("Lane ids are unit-based, `wave-<unit-slug>-adabasic`, matching coverage.jsonl; the pilot's
CC-row-based … header ids are retired") — three different schemes, none matching ABA-24(2)'s literal
form (coverage's `w1-cu-040-adabasic` is unit-based but not `wave-<unit-slug>`). The artifact's token
is uniform across W1 siblings (CU-022 `.abas:11 w1-cc-0022-adabasic`; CU-039 `.abas:12
w1-cc-0039-adabasic` — my reads), i.e. wave-ask-pinned, not lane-invented; style-guide v1.1 (commit
e7d9a30f7) predates W1 authoring (6697c680e), and T-17 had already flagged "lane-id scheme mismatch
confirmed" systemically (review-log.jsonl `pilot-t17-2026-09-23`). A per-unit header edit here would
desynchronize this artifact from its 119 W1 siblings and burn a revise round on a controller-level
decision. **Recommendation:** the controller reconciles wave-wide (ratify the W1 tokens in ABA-24(2),
or direct a uniform re-token of headers and/or coverage) — outside this cell's revise scope.

### Non-blocking observations (no correction required)

- **O-1:** LIMITATIONS (adabasic, bullet 3) cites the "CU-022 Reveal-arm precedent" for the
  documented-not-spelled posture; CU-022 is a W1 sibling awaiting its own round-1 review (no CU-022
  entry in review-log.jsonl — my scan). The citation's substance is factually verified (CU-022
  `.abas:88-99`: Reveal arm owe-comment + `REJECT "preimage claim cannot be verified"`), and the
  posture is independently sanctioned by ABA-22's **accepted** CU-017 DO exemplar, so nothing turns on
  the word "precedent". For future waves, citing accepted cells (CU-017 r2) would be cleaner.
- **O-2:** header `date: 2026-09-22` (`.abas:10`) vs SOURCE.md "Translation date: 2026-09-23",
  coverage `date: 2026-09-23`, and the W1 authoring commit date (Wed Sep 23 2026, `git log -1
  6697c680e`). The 09-22 token is uniform across W1 siblings (CU-022 `.abas:10`, CU-039 `.abas:11`)
  and identical to pilot-r1-ACCEPTED CU-005 (`.abas:10`) — a campaign-pinned token, controller-level
  convention; recorded for the controller, not a unit defect.
- **O-3:** header cite "VaultValidator.spend, VaultValidator.scala:63-79" (`.abas:15`): `spend` is
  strictly :66-79; :63-79 is the enclosing `@Compile object` block. The range contains its target;
  no action.
- **O-4:** the karda/pascard/cabol/cardalog LIMITATIONS sections and VERIFICATION.md entries for the
  sibling languages were read only where they touch adabasic claims; they are other reviewers' scope.

## 5. A6 determination — **a6_confirmed = true**

Per rubric §5 and the ask: (a) every locked-surface form the artifact uses is authority-sanctioned —
the complete 20-line operational inventory (§3.2) is verbatim fixture (LD-A3 table) or verbatim LD-A4
(HTML + ledger mirror), and the rejected form at the diagnostic (`TARGET PlutusV3`, `.abas:67`) is the
spelling ABA-03/LD-A3 *mandate*; no unsanctioned construct anywhere in the file; (b) the parse failure
is reproduced by my own run (exit 1, byte-identical diagnostic, §3.6) and logged in VERIFICATION.md
with the correct mechanical state. The route rejection stems exclusively from locked-surface usage
against the pre-lock route — evidence, not defect. Recommended recording after F-1 is applied and
re-verified: **accepted-pending-route** (the verdict law's "accepted-pending-route when a6_confirmed
and the route rejects").

## 6. Checks run (this session, exact commands)

1. `shasum -a 256` artifact + corpus source → `65534e43…`/`95e48a9f…`, both == ask pins.
2. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git merge-base --is-ancestor
   2c2700dcc… HEAD` → true; `git rev-parse --short HEAD` → `6697c680e`; `git log -1 --format='%cd'
   6697c680e` → Wed Sep 23 13:03:14 2026 +0900.
3. Full reads: artifact (153 ln), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `VaultValidator.scala`
   (257 ln), style section, rubric, template §7, LD-A3/LD-A4 ledger entries (`python3 -c` json),
   CU-017 `.abas:44-66`, CU-005 `.abas:1-14`, CU-022/CU-039 excerpts.
4. **Parse gate (the ask's named check):** `_build/install/default/bin/adabasic parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.abas`
   from `/Users/angerman/Projects/zw3rk/cabol` → exit 1; diagnostic `.abas:67:1: [ABAS-E2101] TARGET
   requires a dotted target name` — byte-identical to VERIFICATION.md:14 and coverage.jsonl.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` == style-guide pin.
6. Pinned scalus reads/greps: `grep -n "isSignedBy(pubKeyHash…"` → v3:1093; `sed -n '250,262p'` v1 →
   :253 def, :256/:257 arms, :259 `case _ => false`; `grep -n "def finiteOrFail"` → v1:141; `grep -rn
   "type Lovelace"` → v3:80 `type Lovelace = BigInt`.
7. `grep -rn "VestingDatumV1" src/` → empty; `grep -rln "VestingDatumV1" src test examples/family docs`
   → only the 3 locked-fixture files; `grep -rn "StateV1" src/` → empty; `grep -rn "USES" src/adabasic/`
   → no pre-lock USES handling.
8. HTML authority spot-check: `grep -o 'id="ld-a3"'` → present; `REJECT "refund is unavailable"` →
   present; `TARGET PlutusV3|SELECT CASE REDEEMER` → 5 hits; ValidityStart/millisecond/
   "rejects an infinite or malformed lower" wording → present.
9. Layout metrics: `awk` max line length → 81 @ :6; lines >72 → 1; tab count → 0; `grep -n "REM\|\*>"`
   → none; `grep -nvE "^\s*'"` full operational inventory (20 lines).
10. Ledger reads (read-only): `units.jsonl` CU-040 row (MIT, category, pin, sha); `coverage.jsonl`
    CU-040-adabasic row (sha ==, `lane w1-cu-040-adabasic`, exit 1, diagnostic ==, state
    mechanical-gate-passed, review queued); `review-log.jsonl` (80 entries; no CU-040/CU-022 entries;
    pilot-r1-CU-005 ACCEPT; pilot-r2-CU-017 ACCEPT a6_confirmed; t17-r3-CU-041 REVISE B-1
    documentation-only; pilot-t17 systemic lane-id mismatch).
11. `head -5` pinned `cardano-templates` LICENSE → MIT; `grep -n` pinned `vault.ak` → :30
    `validator vault(owner: VerificationKeyHash, waitTime: Int)`.
12. Dossier `mkdir -p`; writes limited to this dossier's REVIEW.md + SHA256SUMS.

## 7. Not checked / not run (honest scope)

- **No build** (`dune build`/`make` forbidden by the ask): the parse check used the pre-existing
  `_build/install/default/bin/adabasic` (symlink → `src/adabasic/adabasic_main.exe`, mtime Sep 13
  23:07). I did not verify which commit that binary was built from; its byte-identical diagnostic
  match with the controller's logged gate run (VERIFICATION.md, coverage.jsonl) corroborates same
  route behavior. Had the executable been missing or stale-erroring, the ask directs recording it as a
  finding — it was present and ran.
- The pre-lock route stops at the **first** diagnostic (:67); forms after line 67 are sanctioned by
  fixture/LD-A4 verbatim match, not by parser acceptance (the parser never reached them).
- **No corpus code executed**; no Scala/scalus/aiken toolchain run — library claims verified by reading
  the pinned sources only. `isEntirelyAfter`/`isSignedBy` semantics were re-derived by hand from the
  pinned code + LD-A3 text, not executed.
- The W1 authoring ask text is not in the repo (`staging/` holds only `rows-shard-*.jsonl`): the
  "ask-pinned lane/date tokens" attribution in S-1/O-2 is inferred from byte-uniformity across W1
  artifacts plus the template, not from an ask I read.
- Sibling-language artifacts (`.cabol/.clog/.karda/.pascard`) and their doc sections were not reviewed
  (out of scope); their LIMITATIONS sections were read only where they corroborate adabasic claims.
- CC-0040's catalogue attribution metadata (`catalogue-map.jsonl`) was not re-derived beyond
  units.jsonl + the pinned LICENSE bytes.
- I did not audit the Phase 8 HTML in full — spot-checks of the LD-A3/LD-A4 anchors and key phrases
  only, plus the full ledger-mirror text.
- No campaign ledger, artifact, source, `src/`, `test/`, or migration-dossier file was written
  (write-set = this dossier's two files).

## 8. Revise-round instruction (L-5)

Fresh revise lane (never the original author), scope = F-1's verbatim replacement only (§4). Do not
touch the lane token, date token, or any other header/comment line (S-1/O-2 are controller items); do
not re-spell any documented leg as REQUIRE; do not weaken anything to satisfy the pre-lock route.
Expected post-revision mechanical gate: exit 1, first diagnostic byte-identical `.abas:67:1
[ABAS-E2101]`; expected round-2 outcome if applied exactly: ACCEPT → recorded
**accepted-pending-route** (a6_confirmed=true already established in this review).
