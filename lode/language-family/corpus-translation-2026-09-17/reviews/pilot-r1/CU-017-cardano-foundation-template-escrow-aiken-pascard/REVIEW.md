# Senior review — CU-017-cardano-foundation-template-escrow-aiken × pascard

**VERDICT: REVISE** — one blocking class-2 (surface-legality) finding: the
program-header clause arrangement is sanctioned by no authority and the route
rejects it at the record declaration. Repairable by adopting an attested
FC05/FC06 header. `a6_confirmed: false`. No class-4 (honesty) break → not
REJECT. Fidelity, license/provenance, and the recorded verification data are
sound.

- **unit_id:** CU-017-cardano-foundation-template-escrow-aiken
- **language:** pascard
- **corpus row:** CC-0017 — Cardano Foundation template, Escrow (Aiken); category Escrow; license MIT
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.pascard`
- **artifact sha256 (verified this session):** `8306c2bf803d70519b88146a42e64cf2f0f6ee7281f09506fb332960a71587e2` — matches the ask.
- **review round:** pilot review round 1 (campaign plan T-14); first round for this artifact.

## Reviewer identity

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date 2026-09-22. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Independent senior reviewer; not the author lane. The translator's self-report
  was NOT in the repo and was NOT requested or reconstructed (bias control, plan §9).
  `SOURCE.md`/`LIMITATIONS.md` were treated as controller-assembled claims and
  audited against reality; none credited as proof.

## Provenance / hash verification (ran this session)

```
$ shasum -a 256 examples/.../CU-017-...-aiken.pascard
8306c2bf803d70519b88146a42e64cf2f0f6ee7281f09506fb332960a71587e2  …pascard      # matches ask
$ shasum -a 256 <corpus>/…/cbc86fc5d5a2/escrow/onchain/aiken/validators/escrow.ak
b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36  …escrow.ak    # matches SOURCE.md + header line 24
```
Source file read IN FULL (170 lines). Repo `cardano-foundation/cardano-templates`,
pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path
`escrow/onchain/aiken/validators/escrow.ak` — all match SOURCE.md and the artifact header.

---

## Class 1 — Fidelity (blocking): PASS (no finding)

Source policy (`escrow.ak`), traced against the artifact:

| Source element | escrow.ak | Artifact treatment | Recorded? |
|---|---|---|---|
| Two-constructor datum `Initiation`/`ActiveEscrow` | 19–27 | collapsed to one flat record `[initiator, initiatorMinimum, recipient, recipientMinimum]` | LIMITATIONS pascard b1 (PAS-15(3) forbids variants) ✓ |
| `Initiation` cancel regime (initiator sig alone) | 101–104 | unrepresentable after collapse | b1 ✓ |
| `RecipientDeposit` redeemer branch (Initiation→ActiveEscrow, no sig, value_geq deposit) | 50–87 | dropped; redeemer ABI 2 vs source 3 | b2 ✓ |
| `MValue` bundles, `from_asset_list` equality, `merge` | 16–17, 64–85 | reduced to one `Integer` minimum per party; bundle-equality lost | b3 (PAS-15(12)) ✓ |
| `CancelTrade`/ActiveEscrow `one_of_keys_signed` (EITHER party) | 124–131 | translated fail-closed as BOTH `SignedBy` (no `or`, PAS-15(11)) | b4 ✓ |
| `inputs_at`/`outputs_at` exactly-one-input / zero-output | 51–52, 96–97, 139–140 | no own-address scan on the surface | b5 ✓ |
| `Address` parties via `address_pub_key` expect-Some | 102, 124–125 | narrowed to `PaymentKeyHash` | b6 (PAS-15(10)) ✓ |
| `expect InlineDatum(…)` guards | 53–54, 98, 141 | replaced by implicit `Datum` binding | b7 ✓ |
| `value_geq` looseness (extra ada rides along) | 80–85, 114–123, 150–153 | `ValuePaidToAtLeast` = AtLeast, not tightened to equality (PAS-12) | header comment lines 15–16 ✓ |
| No validity-interval constraint in source | — | none added | header comment lines 16–17 ✓ |

Crossed-swap semantics preserved: source `CompleteTrade` pays initiator ≥
`recipient_assets` and recipient ≥ `initiator_assets` (148–153); artifact
`Complete` pays `ValuePaidToAtLeast(initiator, recipientMinimum)` and
`ValuePaidToAtLeast(recipient, initiatorMinimum)` (lines 55–56) — the cross
survives the bundle→Integer reduction. `Cancel` pays each party ≥ its own
minimum (lines 48–49), matching the source's repay-both-deposits intent
(112–123). Purpose preserved: source `spend(…)` → artifact `purpose spending`
(header line 26 + clause line 34). Deviations are strictly-stricter
(fail-closed on signatures) or recorded loosenesses (dropped count checks);
no acceptance is silently manufactured and no policy branch is silently dropped.
Every reduction maps to a PAS-15 capability gap and is recorded. **No silent
simplification.**

Minor completeness note (non-blocking): the source's `else(_) { fail }`
(non-spend purpose rejection, 166–168) is realized implicitly by the
`purpose spending` declaration; the pascard LIMITATIONS does not call it out
explicitly (the cabol/karda sections do). Not a spending-path policy loss.

## Class 2 — Surface legality (blocking): **FAIL — REVISE (F-1)**

**F-1 (blocking).** The program-header clause arrangement
(`program … ;` / `plutus v3` / `purpose spending` / untyped `params Context` /
multi-line `type … record … end;` / `type … = (…);` / `begin`, artifact lines
32–43) is sanctioned by **no** authority, and the route rejects it.

Evidence — the route localizes the failure to the record declaration:
```
$ _build/install/default/bin/pascard parse examples/…/CU-017-…-aiken.pascard
examples/…/CU-017-…-aiken.pascard:36:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'
EXIT=1
```
Line 36 is `type EscrowDatum record`. The diagnostic is raised at
`src/pascard/parser.mly:2140`, inside the `header → record_type_intro
schema_fields` production, when `schema_fields` reduces to an **empty** field
list. The identical multi-line record form parses cleanly in the route register:
```
$ _build/install/default/bin/pascard parse examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard
name: VaultClaimCancelV2 … body: [case]   EXIT=0
$ … FC06-htlc-hashlock/pascard/port.pascard   EXIT=0
$ … FC01-vesting/pascard/claim.pascard        EXIT=0
```
**Controlled comparison (decisive):** FC05-vault is
`program X; / params Context / type … record … end; / type … = (…); / begin /
case Context.Redeemer of …` and parses (EXIT=0). The artifact is structurally
identical in body, record, enum, and untyped `params Context` — the **only**
delta is the two lines `plutus v3` + `purpose spending` inserted before
`params Context`. That delta flips EXIT 0 → EXIT 1 at the record.

Sanction audit of the arrangement (the ask: judge A3 by sanction, not by route):
- **Locked fixture** `test/family/locked_fc01/family_vesting_claim.pascard:1-4`
  uses `uses PlutusV3, VestingDatumV1;` / `plutus v3;` (WITH `;`) / typed
  `params ctx: PlutusV3.ScriptContext;` — no `purpose`, no record, no untyped
  `params Context`. Does not sanction the artifact's header.
- **Phase 8 authority** `…/PHASE8-DESIGN-ACTIONS.html:1212` defines the PasCard
  boundary as "the exact `uses`, `plutus v3`, `params`, two checked `as`
  assignments, `require` calls, `accept`, and final `end.`" and `:305` shows
  `plutus v3;` — i.e. the *locked* dialect. No sanction for
  `plutus v3`+`purpose`+untyped-`params`+multi-line-record.
- **FC00–FC07:** only FC04 and FC07 carry `purpose`; **neither** combines it
  with a multi-line record (`grep -rl purpose … */pascard/*.pascard` → FC04 has
  no record, FC07 has a *single-line* record placed **before** a *typed*
  `params Context: ScriptContext of GiftDatum` plus `redeemer _`). FC05/FC06
  carry the multi-line record + enum + `case` but **no** `plutus`/`purpose`
  clause. No example exhibits the artifact's hybrid.
- **Style guide:** PAS-01 mandates a "fixed clause order"; PAS-03 says declare
  `plutus v3`/`purpose` "when the fixture does." The golden law: "if a construct
  is not in one of the two registers … never invent syntax." The artifact
  grafted FC07's clause prefix onto FC05's shell — an invented arrangement.

The artifact is **route-register throughout** (it uses `Context.Redeemer`,
`Context.Tx.SignedBy(Datum.x)`, implicit `Datum.x`, `Context.Tx.ValuePaidToAtLeast`,
untyped `params Context`, bare-label `case` — all FC01/FC05/FC06 forms; it uses
**no** locked-only form: no `uses …;`, no typed `params ctx: …`, no `ctx.TxInfo`,
no `as` downcast, no `require(…)`). Per the style-guide parse-gate note
(`sections/pascard.md:383-384`), "Route-register artifacts … are expected to
parse." This one does not. So the nonzero exit is **not** the A6
locked-form-pending-route situation — it is a structural defect in a
route-register artifact.

**Exact correction (verified-parseable).** Remove the `plutus v3` (line 33) and
`purpose spending` (line 34) clause lines so the header matches the attested
FC05-vault/FC06-port route arrangement:
```pascard
program CardanoFoundationTemplateEscrowAiken;
params Context
type EscrowDatum record
  initiator: PaymentKeyHash;
  initiatorMinimum: Integer;
  recipient: PaymentKeyHash;
  recipientMinimum: Integer;
end;
type EscrowAction = (Cancel, Complete);
begin
  case Context.Redeemer of
  …            (* body unchanged — already FC05-identical and route-legal *)
```
The purpose stays recorded in the provenance header (line 26, `purpose:
spending`) per PAS-03/A9; PAS-03 does not require a body `purpose` clause
(FC01/FC05/FC06 are spending validators with none). I certified this
arrangement parses by running FC05-vault (structurally identical) → EXIT=0.
No example attests `purpose`+multi-line-record+`case`, so a purpose-keeping
reorder cannot be certified without controller route verification.

*Alternative (only if the campaign intends genuine locked register, to qualify
for accepted-pending-route):* rewrite to the locked fixture's dialect —
`uses PlutusV3, <DatumModule>;` / `plutus v3;` / typed `params ctx:
PlutusV3.ScriptContext;` / a `var` block with `as` downcasts / `require(SignedBy(ctx.TxInfo, …))`.
Caveat: the locked fixture shows no `case`/redeemer-dispatch form, so a
locked-register spelling of the two-action dispatch is itself unattested and
would need its own capability-gap record. Given the body is already
route-register and FC05/FC06 attest exactly this shape, the route-register
correction above is the sound path.

*Minor (fix in same revise):* header comment lines 1–2 call this "one artifact
over the locked PasCard surface," but the artifact is route-register. Align the
wording with the actual register (or adopt genuine locked forms).

## Class 3 — Idiomaticity (quality): minor note

The body is idiomatic FC05 route-register: exhaustive bare-label `case` over
`Context.Redeemer` with correct punctuation (non-final `end;`, final `end`,
case-closing `end`, PAS-06), one `require` per line ending `;`, final bare
`accept` (PAS-07), `SignedBy`/`ValuePaidToAtLeast` against datum fields
(PAS-08/PAS-12), no compound `and`/`or` conditions (PAS-07 — the source's
`one_of_keys_signed` disjunction is correctly split into two `require SignedBy`
lines). Naming (PAS-14): program `CardanoFoundationTemplateEscrowAiken`
(PascalCase from unit slug ✓), types `EscrowDatum`/`EscrowAction` (PascalCase ✓),
fields lowercase-first ✓. Multi-word camelCase fields (`initiatorMinimum`,
`recipientMinimum`) are unattested (all FC fields are single words) but are not
snake_case/kebab-case, so PAS-14 permits them — acceptable, noted only.
The sole idiomaticity defect is the non-idiomatic header clause order, which is
the class-2 finding F-1 and shares its correction.

## Class 4 — Honesty (blocking): PASS (no REJECT)

Audited every testable claim; none fabricated:
- LIMITATIONS pascard lane-uncertainty: "Hash check run and matched: `shasum -a 256`
  … printed `b18ccbec…` exactly" — **I re-ran it; TRUE.**
- LIMITATIONS pascard escrow.ak line citations (b1–b7: 19–27, 101–104, 50–87,
  16–17/64–85, 124–130, 51–52/96–97/139–140, 102/124–125, 53–54/98/141) —
  spot-checked against the source; **accurate.**
- "Parse gate NOT run — the ask forbids this lane from running parsers; the
  controller must verify" — consistent with lane law L-4; honest.
- **Notably honest:** the lane pre-disclosed the exact defect — "no single
  register file combines the FC05/FC06 shell with those two clause lines, so the
  combination is unverified." The failure was a flagged risk, not concealed, and
  no parse success was claimed. This is the opposite of fabricated verification.
- VERIFICATION.md pascard exit (1) and diagnostic (`…pascard:36:1: error:
  [PC-PARSE] type expects 'type <Name> r…`) — **I reproduced both exactly.**

Not REJECT: no overstated fidelity claim, no missing limitation, no fake data.
Two imprecise *characterizations* (not fabrications) are noted for the revise:
(i) the "locked PasCard surface" comment wording (see F-1); (ii) VERIFICATION.md's
mechanical-state label `parse-rejected-route-prelock` frames the failure as a
pre-lock route limitation — apt for the four genuinely locked-surface siblings,
but for this route-register artifact the rejection stems from its own unattested
header, so the label must not be read as conferring accepted-pending-route here.

## Class 5 — License/provenance (blocking): PASS

Artifact header (`(** … *)`, lines 19–30) carries every A1 field: unit-id, corpus-row
CC-0017, source-repo, source-commit `cbc86fc5d5a2…`, source-path, source-sha256
`b18ccbec…` (verified against the real source), license **MIT** (A8 — no GPL/AGPL),
purpose spending, base-commit `2c2700dcc4b9…` (matches the ask), date 2026-09-22,
lane `pilot-cc-0017-pascard`, `reviewer: queued`. `queued` is **correct** — this is
the first review round (the ask: reviewer-id is appended only on artifacts already
through an earlier round). SOURCE.md carries row id, repo, pin, path, sha256,
license, base commit, date. Complete and accurate.

## Class 6 — Parse evidence (blocking): data PASS; **A6 = false**

VERIFICATION.md records the mechanical gate for pascard (command, exit 1,
mechanical state, diagnostic). I reproduced it independently:
```
$ _build/install/default/bin/pascard parse examples/…/CU-017-…-aiken.pascard
examples/…/CU-017-…-aiken.pascard:36:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'
EXIT=1
```
Exit and diagnostic line:col (36:1) and code ([PC-PARSE]) match VERIFICATION.md
(whose diagnostic text is truncated after "…'type <Name> r"). The route binary is
present and current (`_build/install/default/bin/pascard → …/src/pascard/pascard_main.exe`);
no missing/stale-executable condition. So the parse evidence is recorded and reproduced.

**A6 determination — `a6_confirmed: false`.** Rubric §5 confers
accepted-pending-route only when (a) the rejected form is sanctioned by the locked
fixture / Phase 8 / style guide AND (b) the failure is reproduced and logged.
(b) holds. (a) **fails**: the rejected arrangement is sanctioned by no authority
(Class 2 audit), and the failing form is route-register (it parses in FC05/FC06
today), not a locked-surface form awaiting route support. Per §5, "Never credit an
artifact whose rejection stems from an unsanctioned construct." Both conditions are
required, so A6 is not confirmed.

---

## Checks run (this session)

1. `shasum -a 256` on the artifact → `8306c2bf…` (matches ask).
2. `shasum -a 256` on the corpus source → `b18ccbec…` (matches SOURCE.md + header).
3. Read corpus source `escrow.ak` IN FULL (170 lines); traced every branch/operator.
4. `_build/install/default/bin/pascard parse <artifact>` → EXIT=1, diagnostic at 36:1 `[PC-PARSE]`.
5. `pascard parse` on FC01-claim, FC04-port, FC05-vault, FC06-port, FC07-port → all EXIT=0.
6. `pascard parse` on the locked fixture → EXIT=1 at 2:5 `[PASC-E2001]` (matches style-guide baseline).
7. Read style guide `sections/pascard.md` (PAS-01…PAS-15 + parse-gate note) and the locked fixture.
8. Read `src/pascard/parser.mly` (header/record/schema_fields/wirth productions; diagnostic at :2140) and `src/pascard/lexer.mll` (token modes) to localize the failure.
9. `grep -rl purpose examples/family/contracts/*/pascard/*.pascard` → only FC04, FC07; neither pairs `purpose` with a multi-line record.
10. Grepped Phase 8 authority for the PasCard boundary/clause spec (`:1212`, `:305`).
11. Audited SOURCE.md/LIMITATIONS.md/VERIFICATION.md claims against the source and my own runs.

## What I did NOT check / could not verify

- **No build.** Per the ask I ran no `dune build`/`make`; I used the already-installed
  `_build/install/default/bin/pascard`. It was present and ran (not missing/stale).
- **Exact menhir LR/token-mode mechanism.** I localized the failure empirically
  (controlled FC05-vs-artifact comparison) and to `parser.mly:2140` (`schema_fields`
  reduced empty under the artifact's clause prefix), but I did **not** fully trace
  the internal LR-state/token-mode reason the same multi-line record reduces empty
  here while FC05/FC06 accept it. The empirical delta (two prepended clause lines)
  is the evidence; the grammar-internal cause is stated as far as I confirmed it.
- **I did not run the corrected form.** The hard law forbids writing any `.pascard`
  outside my dossier, so I could not author and parse the fixed header directly; I
  certified the correction by equivalence to FC05-vault (structurally identical,
  EXIT=0), which I did run.
- **Route type-checking of the implicit `Datum` against the declared record**, and
  `ValuePaidToAtLeast` aggregation semantics (one output vs sum-over-payee), are
  unexercised beyond FC05 (the lane flagged both); the route exits at the header
  before reaching them, so I could not observe them.
- I reviewed only the **pascard** artifact for this unit; the four sibling-language
  artifacts and all campaign ledgers were out of scope and untouched.
