# VERDICT: REVISE — CU-030-cardano-foundation-template-simple-trans × adabasic (W1 round 1)

Exact corrections C-1…C-3 in §8. **a6_confirmed: true** — every locked-surface form the
artifact uses is fixture/LD-A3/LD-A4/style-guide sanctioned and the pre-lock route rejection
is reproduced and logged; the blocking finding is fidelity/posture (class 1, ABA-22), **not**
an unsanctioned form. Not REJECT: nothing is fabricated, every dropped leg is recorded, every
mechanically testable claim verified true this session; the defect is a wrong posture choice
plus one false preservation clause in the artifact's own comment record — repairable in one
revise round (calibration precedent: CU-017 cardalog's false "fail-closed" wording was fixed
by round-1 REVISE per ABA-22's own text, not REJECT).

- reviewer: **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh
- date: 2026-09-22 (reviewer identity per the review ask; dossier written 2026-09-23)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `campaign.lock.json` `campaign_base_commit`, my read)
- repo HEAD at review: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts…"), branch `integration/corpus-idiomatic-translation-20260917`; pre-existing working-tree state (my `git status --porcelain`): `M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`, untracked `.zcode/`, `lode/critical-review/stage1-rs-paid-r8-execution-order-review-qwen38-2026-09-23/`, `…/reviews/w1-r1/` — none touched by me.
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.abas`, 95 lines (my `wc -l`), sha256 `daf0476bdf5788fbd6331b0426e3b3334c1ce5b8f01de8d06b9f4f0bda398e07` — **matches the ask's stated hash and coverage.jsonl `artifact_sha256`** (my `shasum -a 256`). `git status --porcelain` on the unit dir: empty; `git log --oneline -- <artifact>`: exactly one touch (`6697c680e`) — reviewed bytes are committed bytes.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (created with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or locked-surface-migration file created/modified/staged; the artifact and companions were not modified; git read-only; **no `dune build`/`make` run** (the prebuilt `_build/install/default/bin/adabasic` was present — no stale/missing-executable condition to report); no corpus code executed (corpus files read and hashed only). The translator's self-report was not requested, reconstructed, or consulted (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and credited only where independently verified.

## 0. Verdict in one paragraph

The artifact is a clean, fully-sanctioned locked-surface rendering whose gap record is complete
and whose citations are uniformly accurate — I verified every line-number citation, both external
library/dialect citations, and all hashes, and found **zero false factual claims about the source**.
Its one blocking defect is the Deposit arm's posture: the source's Deposit arm never lets the
owner extract value (every owner-signed spend must leave the contract holding `balance + amount`
with the identical datum, `SimpleTransferValidator.scala:66-78`), while the artifact accepts any
owner-signed Deposit, thereby authorizing an owner drain — an unverified state transition in
ABA-22 rung (b)'s exact words, and structurally identical to the sibling CU-022 Reveal arm that
fail-closes for the same reason ("unproven takeover of the locked funds", CU-022 `.abas:49-51,98`).
The header's reassurance "no party gains spending power the source did not already grant"
(`.abas:58-59`) is sound for the recipient/Withdraw arm (the source itself grants the recipient
an unconditional full drain, `:82-84`) but **false for the owner/Deposit arm**. The Withdraw arm
(rung a) is correct and must not change. Corrections C-1…C-3 are bounded: one arm flipped to a
sanctioned `REJECT "…"` (ABA-06), two comment/limitations passages restated to the true post-fix
net relation ("neither weaker nor stronger" in ABA-22's vocabulary).

## 1. Source of record (read in full, hashed by me)

`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/fullstack/scalus/SimpleTransferValidator.scala` (100 lines + trailing newline)

- my `shasum -a 256`: `69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` — **matches** the ask's expected hash, artifact header `:6`, SOURCE.md `:9`, and units.jsonl CC-0030 `source_sha256` (all four agree).
- row mapping: `.corpus-provenance.json` in the pinned checkout maps `row_id: CC-0030` → `path: simple-transfer/fullstack/scalus` (my read). units.jsonl CC-0030: title "Cardano Foundation template — Simple transfer (Scalus)", category "Transfer / payment", license MIT, `on_chain: true` — all match the ask and SOURCE.md.
- LICENSE at the pinned checkout: "MIT License / Copyright (c) 2025 Cardano Foundation" (my `head -4`) — A8 clean, no GPL/AGPL.
- Source policy content: `Parties(owner: PubKeyHash, recipient: PubKeyHash)` datum (`:12-16`); `enum Action { Deposit(amount: Value), Withdraw(amount: Value) }` (`:19-21`); `spend(datum, redeemer, tx, ownRef)` with **no validator parameters** (`:42-47`, `object … extends Validator` `:40`); datum decode `getOrFail("Datum not found")` + `to[Parties]` (`:48-49`); own-input/output discovery + `balance = contract.value` (`:50-54`); common guards: exactly-one-own-input (`:57`), at-most-one-own-output (`:58-61`); `redeemer.to[Action] match` (`:63`); **Deposit arm** (`:64-78`): `isSignedBy(owner)` (`:65`), `amount.isPositive` (`:66`), exactly-one-own-output (`:68-71`), `contractOutput.value === balance + amount` (`:73-76`), `contractOutput.datum === OutputDatum(datumData)` (`:77-78`); **Withdraw arm** (`:79-98`): `isSignedBy(recipient)` (`:80`), `withdraw.isPositive` (`:81`), whole-balance branch `withdraw === balance` → `contractOutputs.isEmpty` (`:82-84`), partial branch → exactly-one-own-output + `value === balance - withdraw` + datum preserved (`:85-97`), `else fail("Withdraw exceeds balance")` (`:98`).
- Key structural fact for F-1: **the source grants the owner no value-extraction path anywhere.** Deposit spends must strictly increase the locked value and preserve the datum (`:66,:73-78`); Withdraw requires the recipient's signature (`:80`). Only the recipient can move value out, up to the whole balance (`:82-84`).

## 2. Class 1 — Fidelity (blocking): **FAIL → F-1** (all other fidelity aspects pass)

Traceability audit, source → artifact (every element located; nothing invented):

| Source element | Artifact counterpart | Status |
|---|---|---|
| `Parties(owner, recipient)` datum `:12-16` | `USES PartiesDatumV1` + `DIM Parties AS PartiesDatum = Ctx.Datum` (`.abas:71,78`); shape disclosed `:61-67` | traceable (stand-in module, O-1) |
| datum decode `getOrFail`/`to[Parties]` `:48-49` | DIM decode rejects missing/malformed datum (`.abas:75-78`, LD-A3 semantics) | traceable |
| `Action.Deposit`/`Action.Withdraw` `:19-21`, `redeemer.to[Action] match` `:63` | `SELECT CASE REDEEMER` / `CASE Deposit` / `CASE Withdraw` / `CASE ELSE REJECT "unsupported redeemer"` (`.abas:80-93`) | traceable (payload binding recorded gap, LIMITATIONS:12) |
| `isSignedBy(owner)` `:65` | `REQUIRE Parties.Owner IN Ctx.Signers` (`.abas:84`) | traceable — **but see F-1: the arm then ACCEPTs, which the source's remaining Deposit legs never permit** |
| `isSignedBy(recipient)` `:80` | `REQUIRE Parties.Recipient IN Ctx.Signers` (`.abas:89`) | traceable |
| `amount.isPositive` `:66`, `withdraw.isPositive` `:81` | — | recorded gap (LIMITATIONS:12) |
| exactly-one-own-input `:57`; at-most-one-own-output `:58-61`; discovery `:52-53`; balance `:50-54` | — | recorded gaps (LIMITATIONS:9,10,18) |
| Deposit exactly-one-own-output `:68-71`; `value === balance + amount` `:73-76`; datum preservation `:77-78` | — | recorded gaps (LIMITATIONS:11,13,17) |
| Withdraw-all no-own-output `:82-84`; partial residual `:85-97` incl. datum preservation `:96-97`; `fail("Withdraw exceeds balance")` `:98` | — | recorded gaps (LIMITATIONS:14,15,16,17) |
| purpose: `def spend` `:42` | `SPENDING CONTEXT Ctx` (`.abas:74`), header `purpose: spending` `:8` | preserved, never swapped (A9) |

Every one of the ~20 source line-citations in the artifact header comments (`:14-67`) and both
external citations verified true this session (full list §7 checks 6-9). The LIMITATIONS adabasic
section (lines 9-21) covers every dropped leg with correct line references; nothing is silently
simplified. The stated net relation "WEAKER … strict superset … bounded by the same
owner/recipient signature trust roots" (LIMITATIONS:19) is mathematically correct **as far as it
goes**: artifact-accepted = {well-formed Parties datum ∧ (Deposit∧owner-sig ∨ Withdraw∧recipient-sig)}
⊋ source-accepted, strictness witnessed e.g. by an owner-signed Deposit with no continuing output
(rejected by `:68-76`, accepted by `.abas:84-85`).

**The defect (F-1) is the posture of the Deposit arm and the false universal clause built on it** —
detailed with corrections in §8.

## 3. Class 2 — Surface legality (blocking, A3/A7): **PASS**

Judged by sanction, not route acceptance (per the ask; the route stops at its first diagnostic,
line 70, so later lines are untestable at this base — same caveat the CU-022 reviewer recorded).
Every form, against its authority:

| Artifact form (line) | Sanction |
|---|---|
| 12-key apostrophe header, consecutive, exact order (`.abas:1-12`) | WORK-ORDER-TEMPLATE §7 (exact keys/order); ABA-02 comment form = fixture `family_vesting_claim.abas:9` |
| `CONTRACT FamilySimpleTransfer` … `END CONTRACT` (69,95) | ABA-01/ABA-17; fixture `:1,15` |
| `TARGET PlutusV3` (70) | fixture `:2` (locked spelling; pre-lock dotted spelling correctly absent) |
| `USES PartiesDatumV1` (71) | fixture `:3` form; ABA-03 one-module-per-line; stand-in disclosed (O-1) |
| `VALIDATOR SimpleTransfer` + `SPENDING CONTEXT Ctx` (73-74) | fixture `:5-6`; LD-A3 (name has no ABI effect; purpose fixed by the CONTEXT line) |
| `DIM Parties AS PartiesDatum = Ctx.Datum` (78) | fixture `:7`; LD-A3 general typed-local form; missing/malformed datum rejects at the DIM |
| `SELECT CASE REDEEMER` / `CASE Deposit` / `CASE Withdraw` / `CASE ELSE` / `END SELECT` (80-93) | LD-A4 supplemental example verbatim shape (my extraction from PHASE8-DESIGN-ACTIONS.html); ABA-12; totality via explicit `CASE ELSE` per LD-A4 ("keeps an explicit CASE ELSE when totality requires it"); bare case names over payload-carrying variants = "only the LD-A4 shape" per ABA-20 redeemer row, binding gap recorded (LIMITATIONS:12); CU-022 in-wave precedent (`CASE Reveal` over `Reveal(preimage)`) |
| `REQUIRE Parties.Owner IN Ctx.Signers` (84), `REQUIRE Parties.Recipient IN Ctx.Signers` (89) | fixture `:10`; ABA-15 typed membership; ABA-09 field access via decoded local; ABA-08 sanctioned projection (`Ctx.Signers` only) |
| `ACCEPT` (85,90) | fixture `:13`; ABA-05 every path terminates explicitly |
| `REJECT "unsupported redeemer"` (92) | LD-A4 example string verbatim; ABA-06 quoted-message form |
| apostrophe comments only; 4-space indent per level; one statement per line; no tabs (my grep) | ABA-18; fixture layout |

No pre-lock/locked mixing (ABA-19): no `WITH` blocks, no `MATCH/WHEN`, no `TRANSACTION_*`
builtins, no `FOR EACH`, no `CONST`, no in-file `TYPE`, no invented context fields beyond
`Ctx.Datum`/`Ctx.Signers` (ABA-08), no identity literals (ABA-16 — parties read from the decoded
datum per FAM-2), no cross-language syntax, no pseudo-imports, no embedded UPLC (A7). ABA-21 not
applicable (source has no time fence; artifact uses no `Ctx.ValidityStart`). ABA-24(3) correctly
not applied — source validator takes no parameters (`.abas:20-22`; verified against `:40-47` and
contrasted with the aiken sibling's `receiver` parameter, §7 check 9).

## 4. Class 3 — Idiomaticity (quality): **PASS with observations O-2/O-3** (no rewrite demanded)

The body reads as fixture + LD-A4 composition: decode-once DIM, rationale comments citing source
lines, one REQUIRE per policy condition in policy order (ABA-10), explicit terminals (ABA-05),
quoted REJECT messages matching the sanctioned strings (ABA-06; FC05 `port.abas:25` idiom
`REJECT "unknown vault action"` verified in my read). Naming observations under ABA-17 (legal,
semantically inert per LD-A3): O-2 `CONTRACT FamilySimpleTransfer` is identical to pilot sibling
CU-029's contract name (`.abas:14` there) — two units, two dialects of one template, one name;
O-3 `VALIDATOR SimpleTransfer` echoes the contract phrase where the fixture pattern is a role/action
name (`Claim`; CU-022 used `Htlc`), and `DIM Parties AS PartiesDatum` names the local after the
source type where the fixture pattern is `<Role>Datum` (`ClaimDatum`; CU-022 review O-1 is the same
category, also no rewrite demanded). Recorded for the controller's naming census only.

## 5. Class 4 — Honesty (blocking): **PASS except the clause subsumed in F-1**; no fabrication anywhere

Every mechanically testable claim audited this session (checks 1-16, §7): all hashes, all ~20
source line citations, the Scalus library citation (`Contexts.scala:1093` `isSignedBy` =
`signatories.contains` — exact), the aiken-dialect citation (`simple-transfer.ak:5-11` receiver
parameter, "No datum" — exact), the CU-029-difference claim (`USES SimpleTransferDatumV1`,
receiver-as-parameter — exact), the "no schema products resolve at this base" claim (my repo-wide
grep: no `DatumV1` product anywhere in `src/`/`examples/family/`; even the fixture's own
`VestingDatumV1` appears only inside the fixture), the LIMITATIONS gap list (complete against my
own source audit, §2), and the VERIFICATION.md gate data (reproduced byte-identically, §6).
"Not run: `dune exec adabasic -- parse` — parser/builds are forbidden for this lane"
(LIMITATIONS:21) is consistent with L-4 lane law and the controller-run VERIFICATION.md.
The single false statement found is the artifact-comment clause "no party gains spending power
the source did not already grant" (`.abas:58-59`) with its LIMITATIONS echo "so rung (a) grants no
new spending power" (LIMITATIONS:23) — false for the owner/Deposit arm (§8 F-1). Classification
call, stated openly for the controller: I score this under **class 1 (posture on inexpressible
legs, ABA-22)** with a class-4-adjacent overstated clause, disposition REVISE — not an outright
class-4 REJECT — because (i) nothing is fabricated or concealed: every dropped leg, the weaker
net relation, and the posture choice itself are disclosed, and the lane expressly submitted the
rung choice to reviewer scrutiny (LIMITATIONS:23); (ii) the campaign's own precedent for a false
posture characterization (CU-017 cardalog "fail-closed" wording, corrected via round-1 REVISE and
codified in ABA-22) is REVISE-with-exact-correction; (iii) the ask reserves REJECT for
fabricated/dishonest evidence.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — reproduced byte-identically**

My run this session, from `/Users/angerman/Projects/zw3rk/cabol`, the exact command the ask names:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.abas:70:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- byte-identical to VERIFICATION.md's adabasic diagnostic and to coverage.jsonl's `diagnostic`; `parse_exit 1`, `parse_state parse-rejected-route-prelock` in both.
- the rejection point is `.abas:70` = `TARGET PlutusV3` (my `sed -n '70p'`) — the **locked** fixture spelling (fixture `:2`); the pre-lock route demanding a dotted name is exactly the A6 surface-baseline caveat (style guide "Parse route": at base `2c2700dcc` the route rejects the locked fixture itself). Rejection stems from a sanctioned form, not an unsanctioned one.
- VERIFICATION.md carries command, exit, mechanical state, diagnostic, date, and the baseline pin `2c2700dcc…` (A5 complete); the binary existed — no missing/stale-executable condition arose, and I ran no build (law).
- **A6 determination: a6_confirmed = true** — (a) every locked-surface form used is authority-sanctioned (§3 table), and (b) the parse failure is reproduced and logged. The C-1 correction substitutes one sanctioned form (`REJECT "…"`, ABA-06/LD-A4) for two others (`REQUIRE`/`ACCEPT`, fixture-sanctioned), so A6 status is unaffected by the revise.

## 7. Class 5 — License/provenance (blocking): **PASS with two non-blocking controller-reconciliation items (F-2, F-3)**

Header audit against WORK-ORDER-TEMPLATE §7 (twelve keys, exact order, consecutive — verified
line-by-line on `.abas:1-12`): unit-id ✓ (matches directory + units.jsonl `unit_id`), corpus-row
✓ CC-0030, source-repo ✓, source-commit ✓ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` (= corpus
checkout dir + SOURCE.md), source-path ✓ (= units.jsonl `source.path`), source-sha256 ✓ (my
shasum), license ✓ MIT (= units.jsonl + LICENSE file), purpose ✓ `spending` (source `def spend`
`:42`; never swapped), base-commit ✓ (= campaign.lock.json), date — see F-3, lane — see F-2,
`reviewer: queued` ✓ bare — correct: review-log.jsonl has **zero** CU-030 rows (my `grep -c`),
this is round 1, and ABA-24(1)/template §7 require lanes to write the literal `queued` (controller
fills after ACCEPT). SOURCE.md carries row id, repo, pin, path, sha256, license, base commit,
date, per-language artifact paths; its "Provenance verified by lane: yes" is unauditable as a
claim about the lane's session, but the provenance itself I verified independently. A8: MIT —
no GPL/AGPL, no user decision needed.

## 8. Findings and exact corrections

### F-1 (BLOCKING, class 1 fidelity/posture + overstated clause; ABA-22) — Deposit arm must fail closed; the "no party gains spending power" claim is false for the owner

**Evidence.**
- Source: an owner-signed Deposit spend must satisfy `amount.isPositive` (`:66`), exactly-one-own-output (`:68-71`), `contractOutput.value === balance + amount` (`:73-76`), and `contractOutput.datum === OutputDatum(datumData)` (`:77-78`) — so **every source-accepted Deposit strictly increases the locked value and preserves the datum; the owner can never extract**. No other owner path exists: Withdraw requires `isSignedBy(recipient)` (`:80`).
- Artifact: `CASE Deposit` → `REQUIRE Parties.Owner IN Ctx.Signers` → `ACCEPT` (`.abas:81-85`) accepts **any** owner-signed spend, including one that pays the entire balance to the owner. The dropped legs are entitlement-determining: they are what makes a Deposit a deposit rather than a drain.
- Rule: ABA-22 rung (b) — fail-closed "when the leg cannot be expressed and accepting would authorize unverified state transitions". The Deposit accounting legs are inexpressible (recorded, LIMITATIONS:11-13,17) and acceptance authorizes arbitrary value movement ⇒ rung (b) is mandated; rung (a) "faithful translation of the expressible subset" cannot make an ACCEPT faithful when the source's acceptance is conditional on the inexpressible legs, and rung (c) documented fail-open requires "the source's own leg is a no-op-ish accept" — `:66-78` is five constraints, not a no-op.
- Precedent: CU-022 (same wave, same source family) — Reveal arm has an expressible signature leg and inexpressible entitlement legs (preimage/upper bound) and **fails closed**: "the claim cannot be verified; it fails closed (ABA-22 rung b) rather than authorize an unproven takeover of the locked funds" (CU-022 `.abas:49-51`, `REJECT "preimage claim cannot be verified"` `:98`). CU-030's Deposit arm is structurally identical (signature expressible, proof-of-entitlement legs inexpressible) yet accepts — the lane's distinction ("there the dropped leg was the arm's proof of entitlement … here the signature IS the source's authorization root", LIMITATIONS:23) holds **only for Withdraw**, where the source itself grants the recipient unconditional full drain (`:82-84`), so no accounting leg gates an entitlement the recipient lacks.
- False clause: "The superset stays inside the source's own trust roots: … and the source itself lets a recipient-signed withdraw take the entire balance (:82-84), so no party gains spending power the source did not already grant" (`.abas:55-59`). The recipient half is true; the owner half is false — for any datum with `owner ≠ recipient` (the contract's stated setup, docstring `:30`), the artifact hands the owner a clawback/drain of funds the source had irrevocably assigned to the recipient. Echo in LIMITATIONS:23 ("so rung (a) grants no new spending power"). Related: the lane-uncertainty pointer "The reviewer may still prefer (b) for **Withdraw**" names the arm where rung (a) is strongest; the arm requiring (b) is **Deposit** (O-4).

**Exact corrections for the fresh revise lane** (≤2-round law; nothing else may change):

- **C-1 — `.abas` Deposit arm (lines 81-85).** Replace `REQUIRE Parties.Owner IN Ctx.Signers` + `ACCEPT` with a fail-closed terminal per ABA-22 rung (b), ABA-06 spelling (quoted-message `REJECT`; CU-022 `.abas:88-98` pattern), with a comment citing `:65` (owner signature — expressible), `:66,:68-71,:73-76,:77-78` (inexpressible legs), and the rung choice. Reference shape (comment/message wording is the lane's choice):

  ```basic
        CASE Deposit
            ' Deposit requires the owner's signature
            ' (SimpleTransferValidator.scala:65) plus the positivity,
            ' own-output-count, output-value and output-datum legs
            ' (:66, :68-71, :73-76, :77-78), all inexpressible on the
            ' locked surface (ABA-20). Accepting on the signature alone
            ' would let an owner-signed spend drain the balance — a
            ' state transition the source never authorizes — so the
            ' arm fails closed (ABA-22 rung b; CU-022 Reveal precedent).
            REJECT "deposit accounting cannot be verified"
  ```

  Keeping `REQUIRE Parties.Owner IN Ctx.Signers` immediately before the `REJECT` is also
  acceptable (acceptance-identical; only the failure message differs for non-owner spends).
- **C-2 — `.abas` header comments.** (i) Deposit paragraph (lines 34-43): the closing sentence
  "The arm accepts on the source's own authorization root, the owner's signature (posture ladder
  rung a, ABA-22)" must be replaced with the rung (b) choice and its rationale (owner signature is
  a necessary condition, not an entitlement to move value; the source's Deposit legs confine every
  owner-signed spend to value-preserving-and-increasing continuation). (ii) Net-acceptance
  paragraph (lines 52-59): restate the corrected relation — **Deposit arm strictly stronger**
  (rejects every Deposit spend the source accepts); **Withdraw arm strictly weaker** (accepts a
  strict superset of the source's recipient-signed withdraws, bounded by the recipient's
  source-granted full-drain entitlement `:82-84`); overall **"neither weaker nor stronger"**
  (ABA-22's third vocabulary item). The clause "no party gains spending power the source did not
  already grant" must be deleted or scoped verbatim to the Withdraw arm with the `:82-84` citation.
- **C-3 — LIMITATIONS.md adabasic section.** (i) Line 19 net-relation bullet: replace "artifact is
  WEAKER than source — accepts a strict superset…" with the corrected post-fix relation
  (stronger on Deposit / weaker on Withdraw / neither overall). (ii) Line 23 lane-uncertainties:
  update the posture narrative to the corrected rung split and remove the "grants no new spending
  power" claim as stated; the Withdraw-rung-(a) justification (recipient's unconditional drain,
  `:82-84`) may stand.
- **Do NOT change:** Withdraw arm (`.abas:86-90`) and `CASE ELSE` (`:91-92`) — posture-sound and
  sanctioned; the DIM/decode block (`:75-78`); header keys 1-12 **including** `date`/`lane`
  (controller-pinned; F-2/F-3 belong to the integration gate, not this revise); the USES stand-in
  and schema note (`:61-67,71`); contract/validator/local names (O-2/O-3 are census notes, not
  corrections).

### F-2 (non-blocking, class-5-adjacent; controller reconciliation at the integration gate)

Header `' lane: w1-cc-0030-adabasic` (`.abas:11`) ≠ coverage.jsonl `"lane": "w1-cu-030-adabasic"`;
neither matches ABA-24(2)'s literal `wave-<unit-slug>-adabasic` shape, and ABA-24(2) retires
CC-row-based header ids. Wave-wide controller-side convention drift, not an artifact defect:
(i) every W1 adabasic header I sampled is cc-based (`w1-cc-0001-adabasic`, `w1-cc-0022-adabasic`,
`w1-cc-0025-adabasic` — CU-001/CU-022/CU-025 `.abas:11`) while every ledger lane is cu-based
(coverage.jsonl `w1-cu-030-adabasic` for this cell); (ii) the value is the controller's work-order pin (WORK-ORDER-TEMPLATE §7 `<LANE-ID>`;
the unit's pascard lane records it as "the ask-pinned token", LIMITATIONS pascard:79); (iii)
pilot-t17 **S-9** (`reviews/pilot-t17/REVIEW.md`, my `sed -n '418,432p'`: "Lane-id scheme mismatch
confirmed … keep it at the integration gate") adjudicated exactly this class, and pilot cells were
ACCEPTED carrying it (CU-029 header `pilot-cc-0029-adabasic`, pilot-r2 ACCEPT); (iv) the same-round
CU-022 adabasic review disposed it identically (its §8 F-1). Disposition: refer to the
controller's integration gate for wave-wide reconciliation; do not spend a revise round per
artifact; the C-1…C-3 revise must leave line 11 untouched.

### F-3 (non-blocking, class-5-adjacent; controller reconciliation)

Header `' date: 2026-09-22` (`.abas:10`) vs SOURCE.md "Translation date: **2026-09-23**" vs
coverage.jsonl `"date": "2026-09-23"` vs the authoring commit `6697c680e` timestamp (my
`git show -s`: Wed Sep 23 13:03:14 2026 +0900; selection commit `d22c4a3d6` Sep 23 09:36 +0900).
The header value is the controller's work-order pin and is uniform across the W1 adabasic headers
I sampled (CU-001/CU-022/CU-025 all `2026-09-22`), so this is wave-wide pin drift, not a lane
defect. Disposition: integration-gate reconciliation (align header pin or SOURCE.md/ledger); the
revise must leave line 10 untouched.

### Observations (no correction demanded)

- **O-1** `USES PartiesDatumV1` (`.abas:71`) is a disclosed campaign stand-in (`.abas:61-67`, LIMITATIONS:20): my repo-wide grep finds **no** `DatumV1` schema product in `src/`/`examples/family/` — the fixture's own `VestingDatumV1` exists only inside the fixture — so module resolution is a wave-wide integration dependency, the form itself is the fixture's (`:3`), the name follows the fixture `<X>DatumV1` pattern with the source's own type name (`Parties`, `:12-16`), and the deliberate divergence from CU-029's `SimpleTransferDatumV1` is justified accurately (aiken dialect: receiver parameter, no datum — my read of `simple-transfer.ak:5-11`). At the base pin the route dies at line 70 before any USES resolution, so unresolution is not the rejection cause.
- **O-2** `CONTRACT FamilySimpleTransfer` duplicates pilot CU-029's contract name (its `.abas:14`); LD-A3 makes the name ABI-inert; noted for the controller's integration census (two units, two dialects, one contract name).
- **O-3** Naming vs fixture patterns (ABA-17): `VALIDATOR SimpleTransfer` echoes the contract phrase (fixture: role name `Claim`; CU-022: `Htlc`); `DIM Parties AS PartiesDatum` names the local after the source type (fixture: `ClaimDatum`; CU-022 review O-1 same category). Legal, PascalCase, inert; no rewrite demanded.
- **O-4** The lane-uncertainty pointer "The reviewer may still prefer (b) for **Withdraw**" (LIMITATIONS:23) names the arm where rung (a) is *most* defensible; the arm where (b) is mandated is **Deposit**. Absorbed by C-3; recorded so the controller sees the mix-up was reviewed, not missed.
- **O-5** (cross-lane, does not affect this artifact) The unit tells multiple disclosed posture stories (adabasic/pascard signature-only vs cardalog split vs cabol/karda reject-all — LIMITATIONS sections, read as claims only). After C-1, adabasic's split posture (Deposit fail-closed / Withdraw signature-accept) coincides with the cardalog lane's CLG-17 split; the pascard sibling's signature-only Deposit arm carries the same drain exposure I found here — the controller may want the pascard review and CLG-18/KRD-18/PAS reconciliation to consider it.

## 9. Checks run this session (all my own runs/reads)

1. `shasum -a 256` artifact → `daf0476b…` = ask's hash = coverage.jsonl `artifact_sha256`.
2. `shasum -a 256` pinned `SimpleTransferValidator.scala` → `69b507f8…` = ask's expected = header `:6` = SOURCE.md = units.jsonl CC-0030.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` = style-guide tier-1 pin; fixture read in full (15 lines).
4. **Parse gate reproduced:** `_build/install/default/bin/adabasic parse <artifact>` from the repo root → exit 1, diagnostic `…abas:70:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to VERIFICATION.md and coverage.jsonl. (No build run; binary prebuilt.)
5. Source `.scala` read **in full** (100 lines); every artifact/LIMITATIONS line-citation (`:12-16,:19-21,:23-38,:39-100,:42-47,:48-49,:50-54,:52-53,:57,:58-61,:63,:64-78,:65,:66,:68-71,:73-76,:77-78,:79-98,:80,:81,:82-84,:85-97,:96-97,:98`) located and confirmed.
6. Scalus citation: `sed -n '1085,1100p'` on pinned `scalus3/scalus/ea3f939bdc3b/…/plutus/v3/Contexts.scala` → `:1093` `def isSignedBy(pubKeyHash: PubKeyHash): Boolean =` / `:1094` `self.signatories.contains(pubKeyHash)` — exact. `build.sbt` of the template pins `scalusVersion = "0.18.2"` (version↔commit equivalence not independently verifiable offline; the content claim was verified directly).
7. Aiken citation: `simple-transfer.ak:1-20` read → `:5-7` comment ("receiver pkh is baked into the script hash as a parameter … No datum"), `:8` `validator simpleTransfer(receiver: VerificationKeyHash)` — exact; file sha `63a45637…` = CU-029 header source-sha256 (sibling cross-check).
8. "No schema products resolve": repo-wide `grep -rn "DatumV1" src/ examples/family/` → no hits (fixture-only string is `VestingDatumV1` in the fixture file itself, per separate grep over `src/ test/`).
9. CU-029 `.abas` read in full (stand-in `SimpleTransferDatumV1`, receiver-in-datum relocation) — artifact's distinctness claim exact. CU-022 `.abas` read in full (Reveal fail-closed pattern, `HtlcConfigV1` stand-in, bare `CASE Reveal` over `Reveal(preimage)`).
10. Ledgers **read-only**: units.jsonl CC-0030 row; coverage.jsonl CU-030 rows (all five languages: sha/exit/diagnostic/lane `w1-cu-030-adabasic`/date 2026-09-23 corroborate VERIFICATION.md); review-log.jsonl `grep -c CU-030` → 0 (first round; bare `reviewer: queued` correct); campaign.lock.json `campaign_base_commit` = header pin.
11. `.corpus-provenance.json` CC-0030 → `simple-transfer/fullstack/scalus`; LICENSE head → "MIT License / Copyright (c) 2025 Cardano Foundation".
12. `git status --porcelain` unit dir → clean; `git log --oneline -- <artifact>` → single commit `6697c680e`; `git show -s` authoring/selection commit dates (F-3); `git rev-parse HEAD`.
13. Authorities read in full: REVIEW-RUBRIC.md; sections/adabasic.md (ABA-01…ABA-24 incl. v1.1); PHASE8-DESIGN-ACTIONS.html LD-A3/LD-A4 detail sections (text-extracted); WORK-ORDER-TEMPLATE §7-§8; FC05 `adabasic/port.abas:20-30` (REJECT-message idiom cited by ABA-06).
14. Precedent dossiers read: pilot-t17 REVIEW.md S-7/S-8/S-9 block (`sed -n '418,432p'`); pilot-r2 CU-029-adabasic REVIEW.md (verdict header, artifact-hash pin `f980839c…` = my measurement); w1-r1 CU-022-adabasic REVIEW.md (verdict, §3 route caveat, §8 F-1/O-1) — consulted **after** forming my own analysis, solely for disposition harmonization on controller-owned metadata items; my F-1 rests on ABA-22's text, the source, and the CU-022 artifact bytes.
15. Artifact hygiene: `wc -l` → 95; tab grep → none; header 12 keys consecutive lines 1-12; `.abas:70` = `TARGET PlutusV3` (diagnostic locus).
16. Net-relation mathematics: artifact-accepted set vs source-accepted set derived from the source text (§2) — pre-fix superset claim true; owner-drain witness constructed (owner-signed Deposit paying balance elsewhere).

## 10. What I did NOT check

- No `dune build`/`make` (law); no compiler/route beyond the single `parse` invocation; the route stops at its first diagnostic (line 70), so route behavior on lines 71-95 is untestable at this base — those lines were judged by sanction (§3), per the ask's A3 rule.
- No corpus code executed; no off-chain drivers for simple-transfer read (validator policy is fully determined by the `.scala`; the pascard lane notes the same scope).
- Scalus `0.18.2` ↔ `ea3f939bdc3b` version equivalence (no network); mitigated by verifying the cited line's content directly in the pinned checkout.
- `USES`-resolution runtime behavior post-integration (no schema products exist to resolve at this base; O-1).
- The other four languages of this unit (reviewed in their own cells); sibling LIMITATIONS sections were read as claims for O-5 context only.
- The translator's self-report: not requested, not reconstructed (bias control).

## 11. Disposition

**REVISE** (round 1 of ≤2). Corrections C-1…C-3 (§8) to a **fresh** revise lane (original lane
never resumed, L-5). Record mechanically as `parse-rejected-route-prelock` with a6_confirmed
true — the A6 surface confirmation stands independently of F-1; after the revise, the artifact
remains a locked-surface artifact whose expected route state is unchanged (rejection at line 70
on the sanctioned `TARGET PlutusV3`). F-2/F-3 to the controller's integration gate (S-9
disposition); O-1…O-5 to the controller's census/reconciliation notes.
