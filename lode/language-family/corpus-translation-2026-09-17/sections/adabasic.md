# AdaBasic (`.abas`) — idiomatic translation style guide

Campaign section of `STYLE-GUIDE.md` (plan task T-06,
`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`). Cite rules as `ABA-NN`.

## Evidence tiers — what may sanction a form

1. **Locked fixture** — `test/family/locked_fc01/family_vesting_claim.abas`,
   sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`
   (re-verified 2026-09-22 with `shasum -a 256`; matches plan §5). Primary
   style exemplar; its spelling is normative ("The locked AdaBasic fixture is
   the normative spelling" — Phase 8 authority, LD-A3).
2. **Phase 8 authority** —
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
   actions LD-A3, LD-A4, FAM-1, FAM-2 (mirrored in
   `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`).
   Drift gate run 2026-09-22: `python3 scripts/test/family/check_locked_fc01_sources.py`
   → `locked FC01 sources match the Phase 8 authority`.
3. **FC00–FC07 canonical examples** —
   `examples/family/contracts/FC00-always-accept/adabasic/port.abas` …
   `FC07-gift-simple/adabasic/port.abas`. These are written on the **pre-lock
   surface** that today's routes still parse (HARNESS.md, "Surface-baseline
   caveat"): they differ from the fixture in TARGET spelling, validator
   boundary, and builtins. They are authoritative for **naming, layout, and
   statement idiom only**; they are not a source of locked-surface syntax.
   Where a FC form conflicts with the fixture, the fixture wins and the FC
   form appears below as a DON'T.

Parse route (HARNESS.md): `dune exec adabasic -- parse <file>`. At the campaign
base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` this route **rejects the locked
fixture**; locked-surface artifacts verify per checklist A5/A6
(`accepted-pending-route`, reproduced diagnostic logged) — never by weakening
the artifact to satisfy the pre-lock route.

The locked fixture (reproduced verbatim; all line refs below are to it):

```basic
CONTRACT FamilyVestingClaim
TARGET PlutusV3
USES VestingDatumV1

VALIDATOR Claim
    SPENDING CONTEXT Ctx
    DIM ClaimDatum AS VestingDatum = Ctx.Datum

    ' The beneficiary must sign, and the deadline must have passed.
    REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers
    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline

    ACCEPT
END VALIDATOR
END CONTRACT
```

## A. File shape and provenance

**ABA-01 — One contract per file, fixed linear skeleton.** Order is
`CONTRACT` → `TARGET` → `USES`* → validators → `END CONTRACT`.
DO: `CONTRACT FamilyVestingClaim` … `END CONTRACT`
(`test/family/locked_fc01/family_vesting_claim.abas:1,15`).
DON'T: multiple `CONTRACT` blocks, wrapper boilerplate, or Pascal-style
`unit`/`program` headers around the contract — no example or authority action
sanctions any of them.

**ABA-02 — Provenance lives in an apostrophe comment block at the top.** The
only comment forms on the locked surface are apostrophe and `REM` (LD-A3:
"AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is
rejected"). DO: one `' Key: value` line per checklist-A1 field, immediately
before `CONTRACT`:

```basic
' Unit-ID: CU-012-vesting
' Corpus-Row: <row id>
' Source-Repo: <upstream repo>
' Source-Commit: <pinned commit>
' Source-Path: <path in repo>
' Source-Sha256: <sha256 of source>
' License: <SPDX identifier>
' Campaign-Base: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
' Translated: YYYY-MM-DD
' Author-Lane: <lane id>
' Reviewer: <reviewer id, updated at acceptance>
' Purpose: SPENDING
```

The keys are campaign metadata convention (checklist A1/A9), not language
syntax; the comment *form* is the fixture's
(`' The beneficiary must sign, and the deadline must have passed.`,
`family_vesting_claim.abas:9`). DON'T: CABOL `*>` comments (explicitly
rejected by LD-A3), Pascal `{…}`/`(*…*)`, Prolog `%`, or C-style `//`; never
a pseudo-keyword block (`HEADER … END HEADER`) — that is invented syntax.

**ABA-03 — `TARGET PlutusV3`; `USES` one module per line.** DO:
`TARGET PlutusV3` and `USES VestingDatumV1`
(`family_vesting_claim.abas:2-3`). LD-A3: "The grammar accepts one module name
per line and has no Pascal comma list or semicolon." DON'T: the pre-lock
spelling `TARGET Cardano.PlutusV3`
(`examples/family/contracts/FC00-always-accept/adabasic/port.abas:2`), a
comma/semicolon `USES` list, or importing a module no schema provides — the
datum type must come from a real `USES` module (LD-A3: unresolved or ambiguous
names fail checking).

## B. Validator and entry-point structure

**ABA-04 — Validator header, then a purpose-constrained context line.**
`VALIDATOR <Name>` declares one named entry; the purpose is fixed by the
indented `SPENDING CONTEXT Ctx` line, not by the name (LD-A3: "The name has no
effect on its purpose or ABI"; renaming `Ctx` changes no semantics). DO:
`VALIDATOR Claim` + `    SPENDING CONTEXT Ctx`
(`family_vesting_claim.abas:5-6`), body indented four spaces, closed by
`END VALIDATOR` (`:14`). DON'T: the pre-lock boundary
`VALIDATOR Claim SPENDING` / `CONTEXT Ctx AS SCRIPTCONTEXT` / `WITH
Ctx.SCRIPT AS SPENDING` / `WITH DATUM AS VestingDatum` … `END WITH … END WITH`
(`examples/family/contracts/FC01-vesting/adabasic/claim.abas:7-15`) — no
`WITH` nesting exists on the locked surface.

**ABA-05 — Every path terminates explicitly.** Success is `ACCEPT`; failure is
a failed `REQUIRE` or `REJECT`. DO: `    ACCEPT`
(`family_vesting_claim.abas:13`). DON'T: falling off the end expecting
success, or an empty body — the authority never manufactures success (LD-A4:
"The compiler never manufactures a branch"; dossier 08 §11.4 makes fall-off a
compile error in v1).

**ABA-06 — `REJECT` carries a quoted message; `REQUIRE` stays plain.** DO:
`REJECT "unknown vault action"`
(`examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas:25`;
the statement form itself is sanctioned by the authority's supplemental
example `REJECT "refund is unavailable"` — LD-A4). DON'T: the dossier-sketch
form `REQUIRE cond ELSE REJECT 1001, "…"` (dossier 08 §11.3) — no
`REQUIRE … ELSE` or numeric-code `REJECT` exists in the fixture or authority;
write a plain `REQUIRE` line and a separate `REJECT "…"` in the branch that
needs it.

## C. Datum and script-context access

**ABA-07 — Decode the datum once, as a typed local.** DO:
`    DIM ClaimDatum AS VestingDatum = Ctx.Datum`
(`family_vesting_claim.abas:7`). LD-A3: `DIM … AS … = …` is the general
typed-local form; a wrong purpose rejects at `SPENDING CONTEXT`, and a
missing/malformed datum or unresolved type rejects at the `DIM` — "No partly
decoded datum reaches the following policy statements." DON'T: manual raw-Data
unpacking, positional `Constr` field access, or re-deriving the datum per
statement.

**ABA-08 — Context access only through sanctioned projections.** The
locked-surface context exposes exactly what the target interface declares:
`Ctx.Signers` (type `LIST OF PaymentKeyHash`) and `Ctx.ValidityStart` (type
`PosixTime`) are the two used by FC01; a "separately exposed full validity
interval" is mentioned by LD-A3 without a locked spelling. DO:
`Ctx.Signers`, `Ctx.ValidityStart` (`family_vesting_claim.abas:10-11`).
DON'T: inventing context fields (`Ctx.Tx.Outputs`, `Ctx.TimeRange`,
`Ctx.Redeemer.Datum`, …) — none is sanctioned; record the need as a capability
gap (ABA-20).

**ABA-09 — Field access goes through the decoded local's name.** DO:
`ClaimDatum.Beneficiary`, `ClaimDatum.Deadline`
(`family_vesting_claim.abas:10-11`). DON'T: the pre-lock bare-field idiom
`REQUIRE TRANSACTION_SIGNED_BY(beneficiary)`
(`examples/family/contracts/FC01-vesting/adabasic/claim.abas:11`) — bare
fields came from the removed `WITH DATUM` scoping, and `TRANSACTION_*`
builtins do not exist on the locked surface.

## D. Conditionals and control flow

**ABA-10 — One `REQUIRE` per policy condition, in policy order, with a
rationale comment when intent is not obvious.** DO (whole body of FC01):

```basic
    ' The beneficiary must sign, and the deadline must have passed.
    REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers
    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline
```

(`family_vesting_claim.abas:9-11`). DON'T: folding independent conditions into
one nested `IF` ladder, or moving the deadline check after side-effecting
logic — linear readable requirements are the language's stated point (dossier
08 §1: "AdaBasic teaches").

**ABA-11 — `IF … THEN … ELSE … END IF`; `ELSE` optional, `END IF` mandatory.**
DO (skeleton corroborated pre-lock):
`IF OUTPUT_PAID_TO(Output, Beneficiary) THEN … ELSE … END IF`
(`examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas:9-13`);
authority law: omitting `ELSE` continues after `END IF` (LD-A4). DON'T:
single-line `IF c THEN ACCEPT` without `END IF`, statement packing with `:`,
or line numbers / `GOTO`-style control (rejected heritage, dossier 08 §3.2).

**Amendment to ABA-11 (residual-closure R1 lane A1, 2026-10-07).**

**Route note (2026-10-07, residual-closure R1 lane A1).** On the current
route the block IF's ELSE is mandatory: an ELSE-less block
`IF c THEN … END IF` is refused with located `ABAS-E2101` ("IF requires
ELSE before END IF"; `src/adabasic/syntax_parser.ml:709-712`). A leg
whose meaning is "reject when c" therefore spells its exact negation as
a flat REQUIRE line (ABA-27 skeleton) — one comparison operator flip,
not a block. DO (CU-028 `.abas`, the Win deadline leg; CU-204's
`REQUIRE Ctx.ValidityStart < …` is the REQUIRE-position precedent):

```basic
REQUIRE Ctx.ValidityStart <= BetState.Deadline
```

DON'T: keep the ELSE-less IF-guard spelling from the pre-route corpus
generations (`IF Ctx.ValidityStart > BetState.Deadline THEN REJECT "…"
END IF` — route-refused); weaken the leg by dropping it (a dropped fence
is a silent acceptance); or flip the operator the wrong way (`<` is one
tick strict on the boundary instant where the pinned reduction is
inclusive).

**ABA-12 — Redeemer choice is `SELECT CASE … END SELECT` with explicit
totality.** DO (authority-sanctioned supplemental form, LD-A4):

```basic
SELECT CASE REDEEMER
  CASE Claim
    ACCEPT
  CASE Refund
    REJECT "refund is unavailable"
  CASE ELSE
    REJECT "unsupported redeemer"
END SELECT
```

DON'T: the pre-lock match form `MATCH Ctx.REDEEMER … WHEN AS Claim … WHEN
OTHER … END MATCH`
(`examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas:15-26`)
— `MATCH`/`WHEN` is not locked-surface syntax; and don't use `CASE ELSE` to
paper over a missing typed variant: keep it explicit when totality requires it
(LD-A4).

**ABA-13 — There is no loop on the locked surface.** `FOR EACH … UP TO …
NEXT`, `SUM … INTO`, `WHILE`, and `DO` have no fixture or authority instance.
DON'T: the pre-lock scan
`FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8 … NEXT Output`
(`examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas:8-14`).
DO: when a source contract needs iteration (summing outputs, scanning a list),
translate the expressible subset and record the iteration gap in
`LIMITATIONS.md` (ABA-20) — never approximate it with invented syntax.

## E. Timing/deadline and signer-check idiom

**ABA-14 — Deadlines compare against `Ctx.ValidityStart`.** DO:
`    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline`
(`family_vesting_claim.abas:11`). Semantics are fixed by LD-A3: a finite
closed lower bound `t` yields `t`, a finite open bound yields `t + 1
millisecond`; infinite or malformed bounds reject when evaluated; it never
reads wall-clock time, supplies a default, or uses a sentinel. DON'T: the
pre-lock builtin `TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(deadline)`
(`examples/family/contracts/FC01-vesting/adabasic/claim.abas:12`), wall-clock
`NOW` comparisons, or sentinel integers (`0`, `-1`) for "no deadline".

**ABA-15 — Signer checks are typed membership in `Ctx.Signers`.** DO:
`    REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers`
(`family_vesting_claim.abas:10`). LD-A3: `IN` is the ordinary typed membership
operator, and the generated runtime validates the complete list (elements
after a match included) before membership is evaluated. DON'T: the pre-lock
builtin `TRANSACTION_SIGNED_BY(…)` (`FC01 claim.abas:11`), and never derive an
identity by hashing a label — FAM-2: "the compiler never hashes a label to
invent an identity."

**ABA-16 — Identities come from the datum; constant-literal spelling is an
open decision.** DO: embed no identity literal; read the party from the
decoded datum as FC01 does (`ClaimDatum.Beneficiary`,
`family_vesting_claim.abas:10`; FAM-2: "FC01 reads its beneficiary from the
decoded datum and embeds no identity literal"). DON'T: the pre-lock
`CONST Custodian AS PaymentKeyHash = "08b1ca5b…"`
(`examples/family/contracts/FC01-vesting/adabasic/refund.abas:4`) — FAM-2
rejects "an undeclared BASIC name or plain string" as a key, and states "the
exact AdaBasic … constant-literal spellings remain open decisions outside the
locked FC01 fixtures." If a source contract hard-codes an identity, record the
gap (ABA-20) instead of picking a spelling.

## F. Naming and layout

**ABA-17 — Name shapes follow the fixture.** `CONTRACT Family<Unit><Phrase>`
in PascalCase; one PascalCase role/action validator name (`Claim`); short
context name `Ctx`; PascalCase typed local (`ClaimDatum`); PascalCase datum
fields (`Beneficiary`, `Deadline`); keywords written UPPERCASE. DO:
`CONTRACT FamilyVestingClaim`, `VALIDATOR Claim`, `DIM ClaimDatum AS
VestingDatum` (`family_vesting_claim.abas:1,5,7`). DON'T: the pre-lock
snake_case fields `beneficiary`, `deadline`
(`examples/family/contracts/FC01-vesting/adabasic/claim.abas:4-5`), or
purpose-encoding in names relied on for meaning (LD-A3: the validator name has
no ABI effect).

**ABA-18 — Apostrophe comments, one statement per line, four-space indent per
level.** DO: the fixture's rationale comment and layout
(`family_vesting_claim.abas:5-13`). Keywords are case-insensitive per dossier
08 §6, but the fixture's uppercase spelling is the house style. DON'T: `*>`
comments (rejected by LD-A3), `REM` where an apostrophe reads better (fixture
style), multiple statements on one line, or tab/space mixes.

## G. Surface discipline and capability gaps

**ABA-19 — One surface per artifact; no pre-lock/locked mixing, no sibling
syntax.** An artifact that opens with `TARGET PlutusV3` uses only
fixture/authority forms throughout. DO: the fixture file as a whole. DON'T: a
hybrid such as `TARGET PlutusV3` + `WITH DATUM AS VestingDatum`, or `USES`
plus `IMPORT Cardano.Contexts` (the dossier 08 §5 sketch) — FAM-1: one parser,
one forward surface per language, "no silent compatibility mode and no legacy
flag"; foreign-syntax fragments are review-blocking (checklist A3).

**ABA-20 — Missing constructs are recorded gaps, never invented syntax.**
Plan §3: if the locked surface cannot express a source behavior, the artifact
records the gap in `LIMITATIONS.md` and translates the expressible subset
faithfully. Constructs with **no** locked-surface sanction (fixture + Phase 8
authority) as of base `2c2700dcc`:

| Construct | Status | Required action |
|---|---|---|
| Non-spending purposes (MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING) | Only `SPENDING CONTEXT` is sanctioned (LD-A3); FC04 `VALIDATOR MintOneShot MINTING` (`examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas:3`) is pre-lock | Record purpose gap; never write `MINTING CONTEXT …` by analogy |
| Redeemer binding beyond LD-A4's bare `REDEEMER` in `SELECT CASE` | Selection sanctioned (LD-A4); type declaration/other access unattested | Use only the LD-A4 shape; otherwise gap |
| Iteration: `FOR EACH … NEXT`, `UP TO`, `SUM … INTO`, `WHILE`, `DO` | Pre-lock only (FC05 `claim.abas:8-14`) | Gap (ABA-13) |
| In-file type declarations (`TYPE … AS RECORD`, `TYPE … AS CONSTR n`, `ENUM`, `CHOICE`) | Pre-lock only (`FC05 port.abas:3-10`, `FC06 port.abas:3-4`); locked surface imports schemas via `USES` | Gap |
| Constants and any key-hash/bytestring literal spelling (`CONST x AS T = "…"`; native explicit constructor) | Open decision, FAM-2 | Gap (ABA-16) |
| Value/payment predicates (`OUTPUT_PAID_TO`, `VALUE_PAID_TO_AT_LEAST`, `Covers`) | Pre-lock only (`FC05 claim.abas:9`, `FC05 port.abas:19`) | Gap; translate the expressible subset |
| Crypto predicates (`SHA2_256_EQ`) | Pre-lock only (`FC06 port.abas:17`) | Gap |
| Boolean `AND`/`OR` combinations (threshold logic) | Unattested on locked surface; FC03 `port.abas:7-9` is pre-lock | Gap |
| `REQUIRE … ELSE REJECT <code>, "…"`; numeric `REJECT` codes | Dossier 08 §11.3 sketch only | Use plain `REQUIRE` + `REJECT "…"` (ABA-06) |
| Functions (`FUNCTION … END FUNCTION`), `PARAMETER`, `LET`, subranges (`RANGE`) | Dossier sketch / pre-lock only (`FC05 claim.abas:4-6`) | Gap |
| `_` line continuation | Pre-lock only (`FC03 port.abas:7-9`); unattested on locked surface | Keep lines short; gap if needed |
| Full validity interval access | LD-A3 names it but fixes no spelling | Gap until spelled |

## Verification protocol (process, per plan §8)

Every artifact ships with `VERIFICATION.md` (command
`dune exec adabasic -- parse <file>`, exit code, date, campaign-base pin) and
a `LIMITATIONS.md` even when empty. A locked-surface form rejected by today's
pre-lock route is `accepted-pending-route` only when the reviewer confirms the
form is fixture/authority-sanctioned and the diagnostic is reproduced and
logged (A5/A6). Never weaken an artifact to satisfy the route.

---

Authored 2026-09-22 (T-06) from: `test/family/locked_fc01/family_vesting_claim.abas`
(sha256 re-verified), Phase 8 authority LD-A2/LD-A3/LD-A4/FAM-1/FAM-2
(+ `phase8-action-ledger.json` mirror), dossier
`lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md`, and the 13
canonical examples `examples/family/contracts/FC00-always-accept` …
`FC07-gift-simple`/`adabasic/*.abas`. Drift gate
`scripts/test/family/check_locked_fc01_sources.py` run 2026-09-22: pass.

---

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`reviews/pilot-t17/REVIEW.md`, verdict REVISE, all five blocking findings
applied; the adabasic F-2 re-spell was re-reviewed round 3,
`reviews/t17-r3/CU-041-…-adabasic/REVIEW.md`). Numbering continues
ABA-01..ABA-20.

**ABA-21 — Pinned helper mappings (per helper, not per language).** The
boundary reading of a source time-fence helper is pinned BY THE HELPER, never
re-judged per cell or per language: this language can spell both readings
(`>` vs `>=`), so the source helper decides, and a fixture's own inclusive
deadline (ABA-14's DO example) is not a license to read every helper
inclusively. Ground (T-17 F-2 and the thread-(a) adjudication,
`reviews/pilot-t17/REVIEW.md` §2 and §4a; round-3 re-derivation at
`t17-r3/…adabasic/REVIEW.md` §3.3):

- vodka/cocktail `valid_after(t)` (sidan-lab/vodka **0.1.23**, the templates'
  aiken.lock pin) is **STRICT** on the effective lower bound F =
  `Ctx.ValidityStart` (LD-A3: closed `t`→`t`, open `t`→`t+1` ms): closed arm
  `b > t`, open arm `b >= t` ⇔ `b+1 > t`, non-finite → False — every finite
  arm reduces to `F > t`. Spell it **`REQUIRE Ctx.ValidityStart > …`**. DO
  (CU-005 `.abas:43`, r1 ACCEPT; CU-041 `.abas:41`, the F-2 re-spell):
  `REQUIRE Ctx.ValidityStart > ClaimDatum.LockUntil` DON'T: `>=` for this
  helper — one tick fail-open on the closed-bound class (the only class
  ledgers emit), and the "inclusivity not locally verifiable" justification
  is retired: it "must not stand as the record of final disposition" (T-17
  F-2). `valid_before(t)` is the mirror image on the effective upper bound:
  `< t`.
- opshin `contains(make_from(d), r)` is **INCLUSIVE** — the whole validity
  range at or after `d`, `F >= d`. Spell the `>=` family: **`REQUIRE
  Ctx.ValidityStart >= …`** (CU-112 `.abas:37`, r1 ACCEPT). Preserve the
  helper difference: the same datum deadline takes `>` under vodka and `>=`
  under opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005 precedent, and the pinned corpus's own
off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)"). When a recorded choice
is superseded, update its LIMITATIONS entry in place — a stale justification
contradicted by the artifact's own bytes is a review-blocking honesty defect
(t17-r3 B-1), even when it under-claims.

**ABA-22 — Posture ladder for inexpressible legs.** When a source policy leg
cannot be expressed on this surface, take the highest rung of the ladder and
record the choice: (a) **expressible-subset faithful translation** — the
default; (b) **fail-closed** — a tightened `REQUIRE`, or `REJECT "…"` per
ABA-06 — when the leg cannot be expressed and accepting would authorize
unverified state transitions; (c) **documented fail-open** ONLY when the
source's own leg is a no-op-ish accept this surface cannot constrain (the
CU-084 pascard bare-accept case). When the whole policy is inexpressible,
reject-all is a permitted posture — DO (CU-017 `.abas:48,57,63,65`): one
`REJECT "recipient deposit cannot be verified"` / `"cancel trade cannot be
verified"` / `"complete trade cannot be verified"` / `"unsupported redeemer"`
ladder, one message per inexpressible leg. Every LIMITATIONS language section
must state the net acceptance relation against the source — weaker / stronger
/ "neither weaker nor stronger" (the CU-017 cardalog wording round-1 review
forced in place of a false "fail-closed" claim; pilot-t17 §5). DON'T: leave a
leg's direction implicit, or claim fail-closed without the net relation
sentence.

**ABA-23 — Row-subject selection rule for contract-free rows.** When the
pinned source defines no on-chain validator (off-chain tx builders, native
scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain wallet-signature
leg — disclose the subject choice in the provenance comments and LIMITATIONS
together with the dropped alternative, and keep the choice consistent across
the unit's languages (the controller reconciles per unit). Recorded near-miss:
CU-032, where this language rendered the MultiSigWallet m-of-n policy
(fail-closed REJECT, m-of-n inexpressible) while two sibling languages
rendered the single-owner wallet leg — individually disclosed, but the unit
told two policy stories (pilot-t17 §4b, thread (b)).

**ABA-24 — Campaign conventions (reviewer tokens, lane ids, parameter
relocation).** (1) The provenance header's `Reviewer:` key is written
`queued` by lanes and filled ONLY by the controller, per A11/A12, after
ACCEPT (pilot census S-7: 49/50 accepted artifacts correctly carried
`queued`; never self-fill). (2) Lane ids are unit-based,
`wave-<unit-slug>-adabasic`, matching coverage.jsonl; the pilot's CC-row-based
`pilot-cc-NNNN-adabasic` header ids are retired (S-9). (3) A source validator
parameter with no locked construct relocates to the decoded datum by default —
the datum `DIM` record gains the field, disclosed in the provenance comments
and LIMITATIONS as an instance/trust-model change (parameter selection moves
to output-datum configuration; CU-029/CU-041 pattern). This surface has no
sanctioned constant-literal spelling (ABA-16, FAM-2 open decision), so NO
placeholder-const alternative exists: where datum relocation would change the
policy, record the gap (ABA-20) — don't invent a `CONST` spelling and don't
fabricate a key hash.


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane VA's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/VA-REPORT.md`).

Verbatim, ready to paste. Amendment to the ABA-20 table row:

> | Value/payment predicates (`OUTPUT_PAID_TO`, `VALUE_PAID_TO_AT_LEAST`, `Covers`) | Pre-lock only (`FC05 claim.abas:9`, `FC05 port.abas:19`) | **Sanctioned in the lane-V-A family spelling (ABA-25) as of gap-closure 2026-10-03: `OUTPUTS_PAY_ASSET_AT_LEAST`, `INPUTS_PAY_ASSET_AT_LEAST`, `MINTS_ASSET_AT_LEAST`, `OUTPUT_PAID_ANY_ASSET`; `VALUE_PAID_TO_AT_LEAST` remains the lovelace twin. Do not write the pre-lock spellings.** |

New rule (next number after ABA-24):

**ABA-25 — Typed value predicates in REQUIRE position; operands are datum
reads, never literals or invented context fields.** Multi-asset value
demands are stated one per `REQUIRE` (ABA-10) with the four sanctioned
builtins: `OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName, Bound)`
(total asset quantity across outputs paid to the pubkey beneficiary
`>= Bound`), `INPUTS_PAY_ASSET_AT_LEAST(Policy, TokenName, Bound)` (total
across inputs), `MINTS_ASSET_AT_LEAST(Policy, TokenName, Bound)` (quantity
minted, spending-context view), and `OUTPUT_PAID_ANY_ASSET(Beneficiary,
Policy, TokenName)` (at least one output to the beneficiary carrying any
nonzero quantity). Beneficiary is a `PaymentKeyHash` datum field (or the
56-hex string literal spelling); Policy/TokenName are `ByteString` datum
fields; Bound is an `Integer` datum field or a non-negative integer literal
(negative bounds are rejected — a negative `>=` bound is trivially true).
Absent asset counts as quantity 0; malformed value structures fail closed.
DO (`WITH DATUM AS D` opening a record with fields `Beneficiary :
PaymentKeyHash`, `Policy : ByteString`, `TokenName : ByteString`, `Min :
Integer`):

```basic
    ' The beneficiary must receive at least Min of (Policy, TokenName).
    REQUIRE OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary, Policy, TokenName, Min)
```

DON'T: the pre-lock spellings `VALUE_PAID_TO_AT_LEAST(beneficiary, minimum)`
as an *asset* predicate (it is the lovelace twin), `Covers`, or
`OUTPUT_PAID_TO` with new semantics; literal policy/token spellings
(`MINTS_ASSET_AT_LEAST("policy-id", TokenName, 1)` — policy IDs are bytes
and no constant-literal spelling is sanctioned, ABA-16/FAM-2); invented
context projections (`Ctx.Outputs`, `Ctx.Mint` — ABA-08); or folding the
condition into an `IF` to smuggle it out of REQUIRE position.


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane RA's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/RA-REPORT.md`).

Amend **ABA-12** (Redeemer choice) — add after the existing DO example:

> **Payload binds (2026-10-03, gap-closure R-A).** A CASE arm may bind the
> redeemer payload positionally: `CASE Label (Name AS Type, …)` — the label
> resolves to a declared `TYPE Label AS CONSTR <tag> (<f AS T>…)`, and each
> bind reads the field at its zero-based position, typed as declared, scoped
> to the arm body. Fewer binds than fields is allowed; the remaining fields
> stay unread. More binds than fields (ABAS-E2254) or a type that disagrees
> with the declared field (ABAS-E2206) reject with a located diagnostic. Arms
> without binds stay pure tag matches; CASE ELSE stays mandatory-when-total
> and catches every undeclared label. Legs are REQUIRE…ACCEPT per arm and
> the fallback is one REJECT.
>
> DO:
>
> ```basic
> TYPE Claim AS CONSTR 0 (who AS PaymentKeyHash, until AS PosixTime)
> SELECT CASE REDEEMER
>   CASE Claim (Who AS PaymentKeyHash, Until AS PosixTime)
>     REQUIRE TRANSACTION_SIGNED_BY(Who)
>     REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Until)
>     ACCEPT
>   CASE Ping
>     ACCEPT
>   CASE ELSE
>     REJECT "unsupported redeemer"
> END SELECT
> ```
>
> DON'T: bind a field that the CONSTR does not declare
> (`CASE Claim (Who AS PaymentKeyHash, Extra AS Integer)` on a 1-field
> Claim — ABAS-E2254), bind the wrong type (`Who AS Integer` against a
> PaymentKeyHash field — ABAS-E2206), or end an arm with REJECT (the arm
> fails; the fallback REJECT belongs in CASE ELSE).

Amend **ABA-20** table row:

> | Redeemer binding beyond LD-A4's bare `REDEEMER` in `SELECT CASE` | **Payload binds sanctioned (gap-closure R-A, 2026-10-03): `CASE Label (Name AS Type, …)` binds declared CONSTR fields positionally, typed and arm-scoped; see ABA-12.** Redeemer access outside `SELECT CASE` dispatch remains unattested | Use the ABA-12 bind form; otherwise gap |


---

## Gap-closure W2 stage additions (2026-10-03)

Applied verbatim from lane I-A's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/IA-REPORT.md`).

Verbatim, ready to paste. Amendment to the ABA-20 table rows:

> | Value/payment predicates (`OUTPUT_PAID_TO`, `VALUE_PAID_TO_AT_LEAST`, `Covers`) | Pre-lock only (`FC05 claim.abas:9`, `FC05 port.abas:19`) | **Sanctioned in the lane-V-A family spelling (ABA-25) as of gap-closure 2026-10-03, extended with the lane-I-A own-script party-keyed forms (ABA-26): `OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT`, `OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT`. Do not write the pre-lock spellings.** |
>
> | Constants and any key-hash/bytestring literal spelling (`CONST x AS T = "…"`; native explicit constructor) | Open decision, FAM-2 | **Still gap for identity literals after gap-closure 2026-10-03 (ABA-26): own identity is context-derived only (`OWN_SCRIPT_CREDENTIAL_EQ`, own-script value probes); credentials and key hashes carry no literal spelling.** |

New rule (next number after ABA-25):

**ABA-26 — Own-script identity in REQUIRE position; identity comes from the
transaction context only.** State the running script's own identity with
the three sanctioned builtins: `OWN_SCRIPT_CREDENTIAL_EQ(Credential)`
(the datum-declared Credential equals my own script credential; equality
is bytewise on the credential payload), `OUTPUTS_PAY_ASSET_AT_LEAST_
TO_OWN_SCRIPT(Policy, TokenName, Bound)` (total quantity of the asset
across outputs paid to my own script ≥ Bound), and
`OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Policy, TokenName)` (at least one
output at my own script carrying a nonzero quantity). The own credential
is resolved from the ScriptContext alone — ScriptInfo's Spending TxOutRef
matched against the transaction inputs (both components must hold:
bytewise txid AND output index) — so the forms are SPENDING-only;
the operand of the equality form is a `Credential`-typed datum field read
(credentials carry no literal spelling, ABA-16/FAM-2), and the probe
operands follow ABA-25's law. A missing or pubkey-locked own input, a
malformed credential shape, or a bound from a negative literal fails
closed. DO (with `WITH DATUM AS D` opening a record with `Self AS
Credential`, `Role AS ByteString`, `TokenName AS ByteString`, `Min AS
Integer` — the role-token shape):

```basic
    ' The role-token output must be back at my own script, intact.
    REQUIRE OWN_SCRIPT_CREDENTIAL_EQ(Self)
    REQUIRE OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Role, TokenName)
    REQUIRE OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Role, TokenName, Min)
```

DON'T: hash a label or embed a script-hash literal to "know" your own
identity (FAM-2); compare a `PaymentKeyHash` datum field against your own
credential (the equality form takes a `Credential` field; the payload
comparison inside it is the compiler's job); write the pubkey-keyed V-A
spelling where the own-script one is meant (`OUTPUT_PAID_ANY_ASSET(Self_,
…)` takes a `PaymentKeyHash` beneficiary and cannot match script
outputs); use the identity forms under a non-SPENDING purpose (they are
Spending-only); or fold them into an `IF` to smuggle them out of REQUIRE
position.

---

Authored 2026-10-03/04 by the lane I-A worker (GLM-5.3-Flash implementation
agent) from WO-I-A, COMMON-LAWS, the ABA register
(`corpus-translation-2026-09-17/sections/adabasic.md`), the lane V-A report
and route (`basic_value_residual.ml`), and the VA exemplar suite
(`test_va_value_predicates.ml`). Round 2 (2026-10-04) applies the round-1
review rulings (F1/F2/F3) and re-runs every evidence command in this
worktree as recorded above; the round-1 review dossier is at
`lode/critical-review/gap-closure-w2/ia/REVIEW.md`.

---

Applied verbatim from lane D-A's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/DA-REPORT.md`).

Controller applies to
`lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`.
Numbering continues after ABA-24.

---

**ABA-45 — Continuation output-datum reads (typed predicates in REQUIRE
position).** (renumbered from ABA-25 on 2026-10-14, ruling 12) An advancing arm may verify its own next state through two
sanctioned typed predicates over the transaction outputs' inline datums:
`CONTINUATION_DATUM_INT_AT_LEAST(Party, Tag, Arity, Field, Bound)` and
`CONTINUATION_DATUM_BYTES_EQUAL(Party, Tag, Arity, Field, Expected)`.
`Party` is a `PaymentKeyHash` (a decoded datum field, or a 56-hex string
literal per the SIGNER_PRESENT precedent); `Tag`/`Arity`/`Field` are
non-negative integer literals declaring the continuation datum's shape
inline (`Field < Arity`, statically checked) until datum modules are
resolvable products; `Bound` is a non-negative integer literal or an
Integer/PosixTime datum field; `Expected` is a byte-typed datum field —
byte literals carry no spelling (ABA-16/FAM-2). The predicates accept iff
some output paid to `Party`'s pubkey credential carries an inline datum of
exactly the declared shape whose declared field satisfies the comparison.
The datum read on a matching output is mandatory: NoDatum, a hash-only
datum, a wrong tag or arity, or a field that fails to decode at the
declared type fails the validator (fail-closed — never a silent default,
WO-D-A constraint 3); a well-shaped unsatisfied field continues the scan;
the output walk is bounded by the approved enrolled profile (8, overflow
errors). DO (`gap-closure-2026-10-03` lane D-A exemplar,
`test/adabasic/test_da_continuation_datum.ml`):

```basic
WITH DATUM AS VestingDatum
    REQUIRE CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, 1, LockUntil)
    REQUIRE CONTINUATION_DATUM_BYTES_EQUAL(Beneficiary, 0, 2, 0, Beneficiary)
    ACCEPT
END WITH
```

DON'T: a missing-datum default (`CONTINUATION_DATUM_*` treating an output
without an inline datum as unsatisfied-and-skipped — the read is a policy
failure), a string literal at the `Expected` position
(`CONTINUATION_DATUM_BYTES_EQUAL(Beneficiary, 0, 2, 0, "…")`), a field
index at or beyond the declared arity, or reading outputs by inventing an
own-script identity (lane I-* surface not landed).

**ABA-20 register row amendment** (row "no output/other-datum reads" in
the ABA-20 gap table): the continuation half is retired by ABA-45 —
remaining honestly in the row: non-continuation arbitrary output-datum
reads (no per-output positional addressing, no value-projection binding of
a continuation datum to a local), other-datum reads outside the
any-output pubkey scan, and datum-module-typed (non-inline-declared)
shapes until lane D-S's products land.

---

---

Applied verbatim from lane T-A's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/TA-REPORT.md`).

Verbatim, ready to paste. Amendment to the ABA-20 table row, then a new
rule continuing the numbering (ABA-46).

---

**ABA-20 row amendment** (replaces the row "Full validity interval access |
LD-A3 names it but fixes no spelling | Gap until spelled"):

| Construct | Status | Required action |
|---|---|---|
| Full validity interval access | Upper bound sanctioned 2026-10-04 on the pre-lock surface: `Ctx.ValidityEnd` (PosixTime) + `<=`/`<` fences (ABA-46); lower bound stays `TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER/_AFTER` (ABA-14/ABA-21) | Spell fences per ABA-46 |

**ABA-46 — Validity-upper-bound fences read `Ctx.ValidityEnd`; the helper
pins the strictness.** (renumbered from ABA-25 on 2026-10-14, ruling 12) The pre-lock surface exposes the validity interval's
UPPER bound as the readable projection `Ctx.ValidityEnd` (type PosixTime),
decidable only inside a `REQUIRE` fence against a PosixTime bound:
`REQUIRE Ctx.ValidityEnd < t` (strict) and `REQUIRE Ctx.ValidityEnd <= t`
("valid through t" — the closed-bound reading). The projection takes the
LEFT operand, always. Semantics mirror the pinned lower-bound law (ABA-14):
a finite closed upper bound `t` reads `t`, a finite open bound reads
`t − 1`; an infinite (`NegInf`/`PosInf`) or malformed upper bound makes the
fence FALSE — fail closed, never wall-clock, never a sentinel
(`0`/`-1`/`NOW` are not upper-bound spellings). Helper mapping law
(ABA-21's mirror image): a source `valid_before(t)`-family helper is STRICT
on the effective upper bound — spell `REQUIRE Ctx.ValidityEnd < …`; an
inclusive whole-range reading stays on the lower-bound spellings (opshin
`contains` keeps `REQUIRE Ctx.ValidityStart >= …`). DO (a CU-111
RequireBefore leg, now expressible):

```basic
' The vault closes at Deadline: valid through it, never after.
REQUIRE Ctx.ValidityEnd <= ClaimDatum.Deadline
```

DON'T: the mirrored spelling `REQUIRE ClaimDatum.Deadline >
Ctx.ValidityEnd` (located `ABAS-E2262` rejection naming the sanctioned
shape); a bare `Ctx.ValidityEnd` as a Boolean condition (ABAS-E2208);
`Ctx.ValidityStart` written by analogy — the lower-bound fences keep their
pinned `TRANSACTION_*` spellings until a register amendment sanctions
otherwise (`ABAS-E2218` pins the rejection); and mixing a fence leg with
value-predicate or lower-bound-validity legs in one body (different route
families — record the gap per ABA-20/ABA-22 instead).

---

Report authored 2026-10-04 by the lane T-A worker (GLM-5.3-Flash, session
model) from the work order, COMMON-LAWS, the adabasic register, the base
and HEAD test runs recorded in §3, and the fixture pin checks in §4.
Revised the same day for round 2 (review findings F1/F2, controller
rulings): recognition law corrected (§1, §1a), TxInfo exact-shape law
added (§2), suite count 19 → 24 (§3), round-2 gate re-runs recorded.

---

Applied verbatim from lane M-A's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/MA-REPORT.md`).

Verbatim-ready for `sections/adabasic.md` (controller applies; next free
number after ABA-24):

---

**ABA-47 — Integer arithmetic is a typed `COMPUTE` statement, never
inline policy math; `MOD` pairs with floor `/`.** (renumbered from ABA-25 on 2026-10-14, ruling 12) Fee/price/bond
arithmetic is spelled as linear typed statements whose operands are
parameters, integer literals, previously COMPUTEd locals, or `+ - * /
MOD` over them (gap-closure 2026-10-03 lane M-A). `/` is **floor**
division (UPLC `divideInteger`, rounds toward −∞: `−7 / 2 = −4`); `MOD`
is the paired remainder with the **sign of the divisor** (UPLC
`modInteger`: `−7 MOD 2 = 1`, `7 MOD −2 = −1`); `a = b·(a/b) + (a MOD b)`
holds for every `b ≠ 0`. A literal-zero divisor (`/ 0`, `MOD 0`) is a
check-time error (`ABAS-E2262`); a dynamic zero divisor rejects the
script at evaluation (fail-closed, never a default). Arithmetic
operands must be `INT`; a datum-field operand is still a gap (ABA-20)
until a route sanctions it. DO:

```basic
CONTRACT FeeBasis
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER Price AS INT
PARAMETER Quantity AS INT
PARAMETER Floor AS INT
COMPUTE Gross AS INT = Price * Quantity
COMPUTE BasisPoints AS INT = Gross / 100
COMPUTE OddLot AS INT = Quantity MOD 1000
REQUIRE BasisPoints >= Floor
REQUIRE OddLot = 0
ACCEPT
END VALIDATOR
END CONTRACT
```

DON'T: inline arithmetic chains inside a REQUIRE where a named COMPUTE
keeps the policy linear (`REQUIRE Price * Quantity / 100 >= Floor` is
unreadable policy math); `COMPUTE X AS INT = A / 0` (never runs —
`ABAS-E2262`); any float spelling or `^` exponentiation (CBL-25 family
law: integers only).

Amendment to the **ABA-20** table (new row, replacing the implicit "no
arithmetic" posture):

| Construct | Status | Required action |
|---|---|---|
| Integer arithmetic (`COMPUTE x AS INT = …`, `*`, `/` floor, `MOD`, comparison REQUIRE legs over parameters/literals/COMPUTEd locals) | Sanctioned as of lane M-A (2026-10-03) on the parameterized structural route; datum-field operands not yet lowerable | Spell per ABA-47; record datum-field arithmetic as a gap (ABA-20) until a route sanctions it |

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries four entries numbered ABA-25: Typed value predicates in
REQUIRE position (lane VA, line 450); Continuation output-datum
reads (lane D-A, line 603); Validity-upper-bound fences read
`Ctx.ValidityEnd` (lane T-A, line 667); Integer arithmetic is a
typed `COMPUTE` statement (lane M-A, line 717). Cite them by
title or lane, not by number alone.

---

Report authored 2026-10-04 by the M-A implementation lane (GLM-5.3-Flash
session-model worker, per the campaign's provider directives). All gates
in §3–§4 were executed in this worktree during this lane. Round-2 revision
authored 2026-10-04 by the same lane's fix worker: the §3 round-2 gate
block, §4 re-run line, and the §6.2 correction were executed and verified
against fix HEAD `1474078eb` in this worktree. Round-3 revision authored
2026-10-04 by the round-2 finding's fix worker: the §2/§6.2 corrections
and the §3 round-3 gate block (N1 reproduction, P3 rejection, P1/P2
re-verification, serialized gates) were executed and verified against fix
HEAD `024bc29cc` in this worktree.

---

## Gap-closure Q-R stage additions (2026-10-04)

Applied verbatim from lane QR-adabasic's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/QRadabasic-REPORT.md`).


Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`
(controller owns the register; next number after ABA-26 — renumber if the
controller prefers).

---

**ABA-27 — Route-landing spellings: the locked FC01 skeleton is accepted
surface.** The base `parse` route (`dune exec adabasic -- parse <file>`)
accepts the locked fixture's forms: undotted `TARGET PlutusV3` (the dotted
`TARGET Cardano.PlutusV3` spelling remains accepted and means the same
target), `USES <module>` one module per line, the two-token
`VALIDATOR <name>` header followed by the indented purpose line
`SPENDING CONTEXT <name>` (the line fixes both the purpose and the context
name; only SPENDING is sanctioned — a `MINTING CONTEXT …` line by analogy
is an ABAS-E2280 rejection and a recorded purpose gap, ABA-20), and the
initialized typed local `DIM <name> AS <Type> = <expr>`. The initialized
DIM is parse-accepted but **check/compile-gated (ABAS-E2279)** until datum
modules land: the sanctioned use decodes `Ctx.Datum` through a USES module,
and the checked routes still report the unresolved module type (ABAS-E2201)
at the DIM. A second CONTEXT line after the purpose line is a duplicate;
PARAMETER after the purpose line hits the existing CONTEXT/PARAMETER law.
DO (the locked skeleton):

```basic
CONTRACT FamilyVestingClaim
TARGET PlutusV3
USES VestingDatumV1

VALIDATOR Claim
    SPENDING CONTEXT Ctx
    DIM ClaimDatum AS VestingDatum = Ctx.Datum

    REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers
    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline

    ACCEPT
END VALIDATOR
END CONTRACT
```

DON'T: a non-SPENDING purpose line (`MINTING CONTEXT Ctx` — ABAS-E2280);
a `USES` comma/semicolon list or two names on one line (ABA-03); a
`VALIDATOR Claim` header with no purpose line; inventing context fields by
analogy with the now-accepted `SPENDING CONTEXT Ctx` line (ABA-08), or
treating the parse-route acceptance of `DIM … = Ctx.Datum` as a checking
or lowering capability (the checked-route gate ABAS-E2279 stands until a
datum-modules lane lands).

---

## Gap-closure W3 stage additions (2026-10-05)

Applied verbatim from lane XR-adabasic's REGISTER PROPOSAL (round-2
review-ACCEPTed after a round-1 REJECT and fix round; evidence in
`lode/language-family/gap-closure-2026-10-03/lanes/XRadabasic-REPORT.md`, dossier
`lode/critical-review/gap-closure-w3/xr-adabasic/REVIEW-R2.md`).
Numbering as drafted: 

**Amendment to ABA-27 (residual-closure R2 lane AD, 2026-10-08; round-2 re-review ACCEPT).** The "check/compile-gated (ABAS-E2279)" sentence above is superseded — the initialized datum-module DIM now checks and compiles:

The initialized datum-module DIM now checks and compiles (residual-
closure R2 lane AD): `DIM <name> AS <Type> = <Ctx>.Datum` as the FIRST
body item of a `SPENDING CONTEXT` validator lowers as the own-datum
decode — `<Type>` resolves through the program's `USES` lines against
the mined module set (Family_datums), and each qualified read
`<name>.<Field>` lowers as a positional field decode with fail-closed
shape semantics (wrong tag, wrong arity, wrong field type ⇒ reject).
DO (the locked skeleton; the residual-owned policy compiles end-to-end — 67,115 bytes of UPLC + `.uplc.map` through the real CLI; CU-133 checks clean, `check` exit 0, and still refuses at the pre-existing ABAS-CTX-CORE boundary on the compile routes because its REJECT-only body is owned by no residual — see the lane report's uncertainty 7):

```basic
USES VestingDatumV1
VALIDATOR Claim
    SPENDING CONTEXT Ctx
    DIM ClaimDatum AS VestingDatum = Ctx.Datum
    REQUIRE TRANSACTION_SIGNED_BY(ClaimDatum.Beneficiary)
    REQUIRE Ctx.ValidityEnd <= ClaimDatum.Deadline
    ACCEPT
```

DON'T: a `USES` module the mined set does not carry (ABAS-E2285, at the
USES line); a type no USES module records (ABAS-E2287, at the DIM) or a
shape-unrecorded module (ABAS-E2286); a datum field typed outside the
decode surface (ABAS-E2288 — Integer, ByteString, PaymentKeyHash,
PosixTime lower; lists/maps/strings do not); a recorded constructor
whose tag is not 0 (ABAS-E2289); the initialized DIM anywhere but the
first body item, under a non-SPENDING purpose, without the CONTEXT
line, or with a non-`<Ctx>.Datum` initializer (the sharpened ABAS-E2279
gate); or reading `Ctx.Signers`/`Ctx.ValidityStart` on the decoded
fields' policy (not sanctioned — spell
TRANSACTION_SIGNED_BY / the Ctx.ValidityEnd fence over the datum
fields; the locked fixture's own legs record this boundary).

**ABA-30 — A datum-module DIM resolves one spelling through USES order; the mined shape is the whole truth.**

residual-closure R2 lane AD (2026-10-08), reviewed ACCEPT, merged; the fix-round amended DON'T applied (merge_injections is span-blind since 9b60f9910).

The declared type of
`DIM <name> AS <Type> = <Ctx>.Datum` resolves against the FIRST `USES`
line whose mined module records a constructor of `<Type>`
(case-insensitive; either CamelCase or snake spelling names a module).
The synthesized record carries the mined field spellings and order —
reads are positional at runtime, so the artifact spells
`<name>.<Field>` case-insensitively but never reorders or invents
fields; an unknown field refuses located (ABAS-E2218). DO
(CU-133, route-verified `check` exit 0):

```basic
USES MathBountyDatumV1
DIM BountyState AS MathBountyDatum = Ctx.Datum
```

DON'T: two USES lines relied on to merge shapes (first hit wins — one
spelling carries one mined shape); two validators DIMming the same
spelling to the same mined shape merge as one declaration, and a
case-colliding second spelling of the type refuses ABAS-E2213 (one
case-folded name carries one declaration — spell the type identically
in every validator to share the mined shape); renaming mined fields in
the artifact (the mined spelling is the diagnostic vocabulary);
shadowing a decoded field name with a local (the decoded names bind
like WITH-DATUM fields; a duplicate binds as ABAS-E2202); or rebinding
the DIM name locally after the DIM and then reading `<Name>.<Field>`
(the qualified read lowers as a datum field decode regardless of the
local — the rewrite does not track shadowing; never rebind the DIM
name).
**ABA-28** (continues the Q-R row's ABA-27 above —
the report's own numbering assumption held).


Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`
(controller owns the register; numbering continues after the highest
applied rule — shown as ABA-28 assuming the QR lane's ABA-27
route-landing rule lands first; renumber as the controller prefers).

---

Amendment to the **ABA-20** table row (non-spending purposes):

> | Non-spending purposes (MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING) | Only `SPENDING CONTEXT` was sanctioned (LD-A3); **the REWARDING member is sanctioned as of gap-closure 2026-10-03 (lane X-R, ABA-28): `REWARDING CONTEXT Ctx` is the rewarding boundary and `MINTING/CERTIFYING/VOTING/PROPOSING CONTEXT` remain ABAS-E2280 rejections — record those four as purpose gaps; never write them by analogy** | Spell rewarding per ABA-28; record the other four as gaps |

New rule:

**ABA-28 — The rewarding boundary: `REWARDING CONTEXT Ctx`, the payload
record, and the four reward-credential legs.** A validator serving the
REWARDING script purpose opens with the purpose line `REWARDING CONTEXT
Ctx` (the canonical skeleton's purpose-constrained context line, mirroring
`SPENDING CONTEXT`; a `MINTING/CERTIFYING/VOTING/PROPOSING CONTEXT` line by
analogy is an ABAS-E2280 rejection). The policy view is the credential
being rewarded — Plutus V3 ScriptInfo's `RewardingScript = Constr 2
[Credential]` — read from the transaction context only; the compiler never
fabricates identity (FAM-2). The body decodes the purpose payload once —
`WITH PAYLOAD AS <Record>`, a REWARDING-only form: a rewarding ScriptInfo
carries no datum, so the payload is the redeemer position every V3 purpose
shares (Constr 0, exactly the declared field count, fields typed as
declared; byte-typed, integer-typed, and `Credential` fields are the
sanctioned shapes) — and states the four sanctioned legs, one per
`REQUIRE` (ABA-10), before `ACCEPT`:

- `REWARD_CREDENTIAL_EQ(Cred)` — the reward credential equals the
  `Credential`-typed payload field `Cred`; equality is bytewise on the
  credential payload and tag-sensitive on the operand (both well-formed
  shapes decode; a wrong tag fails closed). Credentials carry no literal
  spelling (ABA-16).
- `REWARD_PAYS_TO_KEY(Key)` — the reward credential is a PubKey credential
  whose payload equals `Key` (a `PaymentKeyHash` payload field or a 56-hex
  string literal, the beneficiary law). A Script credential is a
  well-formed "no" — the leg fails and the validator rejects.
- `REWARD_WITHDRAWN_PRESENT()` — the withdrawals view (`TxInfo.wdrl`)
  lists an entry keyed by the reward credential; a pointer-keyed entry
  cannot match and is skipped.
- `REWARD_WITHDRAWN_AT_LEAST(Bound)` — the lovelace withdrawn for the
  reward credential reaches `Bound` (a non-negative integer literal or an
  Integer payload field; an absent entry counts as quantity 0; a negative
  literal is ABAS-E2261 and a negative field bound is runtime-rejected).

Every missing or malformed shape on the path (wrong-purpose ScriptInfo,
malformed payload, malformed credential or withdrawals entry) fails closed;
no partly decoded payload reaches a leg. DO:

```basic
CONTRACT RewardGate
TARGET PlutusV3
TYPE RewardPayload AS RECORD
  PayTo AS Credential
  StakeKey AS PaymentKeyHash
  Min AS Integer
END TYPE
VALIDATOR Claim
    REWARDING CONTEXT Ctx
    WITH PAYLOAD AS RewardPayload
        ' The reward goes to the payload-declared party, at its stake key.
        REQUIRE REWARD_CREDENTIAL_EQ(PayTo)
        REQUIRE REWARD_PAYS_TO_KEY(StakeKey)
        REQUIRE REWARD_WITHDRAWN_AT_LEAST(Min)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a `MINTING CONTEXT Ctx` line by analogy (ABAS-E2280; ABA-20);
`WITH DATUM AS` under the rewarding line (the route refuses it with a
located ABAS-XR-CORE diagnostic — a rewarding context has no datum);
embedding a credential or key-hash literal (ABA-16/FAM-2 — the operands
are payload fields, except the sanctioned 56-hex key spelling at
`REWARD_PAYS_TO_KEY`); comparing a `PaymentKeyHash` field at
`REWARD_CREDENTIAL_EQ` (that leg takes a `Credential` field; the payload
comparison inside it is the compiler's job); writing a `REWARD_*` leg
outside REQUIRE position or under a non-REWARDING purpose (the other
routes refuse them with their own located diagnostics); or leaving a leg's
failure direction implicit — the pubkey probe rejects on a script
credential, it does not skip it.

---

residual-closure R1 lane A1 (2026-10-07), reviewed ACCEPT, merged; ABA-29 as drafted. The lane's Proposal 1 is applied as an amendment in the ABA-11 section above.

**ABA-29 — Names never collide with a keyword: keywords are
case-insensitive, so `End`, `Accept`, `Type`, `In`, `Case`, `List`, …
cannot appear as a datum field after a dot, a CASE arm label, or a local
name.** The lexer classifies a keyword spelling in any case as the
keyword (ABA-18's case-insensitivity law; `keyword End`/`keyword Accept`
in `src/adabasic/syntax.ml`), so `ContractDatum.End` leaves the field
position without an identifier (`ABAS-E2101` "expected an identifier")
and `CASE Accept` leaves the label position without an identifier
literal (`ABAS-E2101` "CASE expects an integer, boolean, or string
literal"). Disambiguate with a distinguishing word, keeping ABA-17's
shapes: compound PascalCase labels are the house form (CU-017
`RecipientDeposit/CancelTrade/CompleteTrade`). DO (CU-132, CU-212,
residual-closure R1 lane A1):

```basic
REQUIRE Ctx.ValidityStart >= ContractDatum.EndBy
        CASE AcceptTrade
```

DON'T: a bare keyword-colliding field or label (`ContractDatum.End`,
`CASE Accept` — both route-refused); a rename that changes which datum
field or redeemer arm a leg reads (renames are spelling-only and must be
disclosed in the artifact's schema note, VERIFICATION provenance, and
LIMITATIONS); or re-spelling the *source's* name in place of the
stand-in schema's (the datum module is a stand-in until schema products
resolve — keep the mapping note accurate).

residual-closure R3 lane MA (2026-10-08), reviewed ACCEPT, merged; ABA-31 as
drafted. The round-1 review's two wording corrections applied at
application: the count leg reads "strictly positive" (the implemented law
is 0 < qty; burns are not counted), and the DO exemplar's byte figure is
annotated (31,258 bytes is the EXACTLY(1) single-leg program; this
two-leg exemplar measures 79,791). Its ABA-20 amendment (the
non-spending-purposes row as amended by ABA-28) is applied below.

**Amendment to the ABA-20 table row** (the non-spending-purposes row as
amended by ABA-28 — replace the row):

> | Non-spending purposes (MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING) | Only `SPENDING CONTEXT` was sanctioned (LD-A3); **REWARDING is sanctioned (lane X-R, ABA-28) and MINTING is sanctioned as of residual-closure R3 lane MA (2026-10-08, ABA-31): `MINTING CONTEXT Ctx` is the minting boundary**; CERTIFYING/VOTING/PROPOSING CONTEXT remain ABAS-E2280 rejections — record those three as purpose gaps; never write them by analogy | Spell rewarding per ABA-28 and minting per ABA-31; record the other three as gaps |

**New rule:**

**ABA-31 — The minting boundary: `MINTING CONTEXT Ctx`, the payload
record, and the three own-policy mint legs.** A validator serving the
MINTING script purpose opens with the purpose line `MINTING CONTEXT Ctx`
(the canonical purpose-constrained context line, mirroring
`SPENDING CONTEXT`/`REWARDING CONTEXT`; sanctioned as of residual-closure
R3 lane MA, 2026-10-08 — the earlier "never by analogy" DON'T is
superseded by this sanction). The policy view is the minted value —
TxInfo.mint (field 4, `Map CurrencySymbol (Map TokenName Integer)`) — and
the running policy's own identity is ScriptInfo's Minting payload
(Constr 0 `[CurrencySymbol]`), read from the transaction context only;
the compiler never fabricates identity (FAM-2), so the legs carry **no
policy operand** and no policy or token-name literal spelling exists
(ABA-16). The body decodes the purpose payload once — `WITH PAYLOAD AS
<Record>`, the rewarding boundary's payload form: a minting ScriptInfo
carries no datum, so the payload rides the redeemer position every V3
purpose shares (Constr 0, exactly the declared field count, fields typed
as declared; byte-typed, integer-typed, and `Credential`-typed fields are
the sanctioned shapes) — and states the three sanctioned legs, one per
`REQUIRE` (ABA-10), before `ACCEPT`:

- `MINTS_OWN_ASSET_AT_LEAST(TokenName, Bound)` — the minted quantity of
  (own policy, TokenName) is >= Bound; an absent asset counts as
  quantity 0 (the ABA-25 bound law). `TokenName` is a ByteString payload
  field; `Bound` is a non-negative integer literal or an Integer payload
  field (a negative literal is ABAS-E2261; a field bound carries the
  runtime non-negative guard).
- `MINTS_OWN_ASSET_PRESENT(TokenName)` — the mint view carries a strictly
  positive quantity of (own policy, TokenName): a zero entry and a
  negative (burn) entry are well-formed "no"s.
- `MINTS_OWN_ASSETS_EXACTLY(Count)` — the number of distinct token names
  minted under the own policy with a strictly positive quantity equals
  Count exactly (1 = the one-shot law); a second mint-map entry for the
  own policy is a malformed Value and rejects.

Every missing or malformed shape on the path (wrong-purpose ScriptInfo,
malformed payload, malformed CurrencySymbol, a non-integer quantity, a
non-bytestring policy key) fails closed; no partly decoded payload
reaches a leg. The initialized `DIM <name> AS <Type> = <Ctx>.Datum` stays
SPENDING-only (ABA-27/ABA-30): under a `MINTING CONTEXT` line it keeps
the located ABAS-E2279 refusal — datum is a spending concept. DO (the
lane MA exemplar; compiles end-to-end through the real CLI — this
two-leg program measures 79,791 bytes of UPLC + `.uplc.map`, `compile`
exit 0; the 31,258-byte figure is the EXACTLY(1) single-leg program):

```basic
CONTRACT MaMint
TARGET PlutusV3
TYPE MintPayload AS RECORD
  TokenName AS ByteString
  Amount AS Integer
END TYPE
VALIDATOR Mint
    MINTING CONTEXT Ctx
    WITH PAYLOAD AS MintPayload
        ' One-shot: exactly one named token, at least Amount of it.
        REQUIRE MINTS_OWN_ASSETS_EXACTLY(1)
        REQUIRE MINTS_OWN_ASSET_AT_LEAST(TokenName, Amount)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a `CERTIFYING/VOTING/PROPOSING CONTEXT` line by analogy
(ABAS-E2280; ABA-20); a policy operand or policy/token literal on a mint
leg (identity is the ScriptInfo CurrencySymbol — FAM-2/ABA-16); a
`WITH DATUM AS` under the minting line (the datum-module DIM gate refuses
it — ABAS-E2279; a minting context has no datum); reading
`Ctx.Signers`/`Ctx.ValidityStart` into the mint policy (not sanctioned on
this boundary); folding a mint leg into an `IF` to smuggle it out of
REQUIRE position; or a `WITH PAYLOAD` body with no mint legs (the route
refuses it — ABAS-MA-CORE; a decoded payload with no stated policy never
silently accepts).

---

residual-closure R3 wave-2 lane XA (2026-10-08), reviewed ACCEPT after fix
round (round-2 re-review), merged; ABA-32/33/34 as drafted, plus the ABA-20
amendment. The round-2 reviewer's application-time corrections applied: the
certifying DO exemplar measures 35,674 bytes (the report's 35,676 corrected
— deterministic per the reviewer's two-binary measurement), and the
`CERT_CREDENTIAL_IS` cert-kind list applied is the R3 fix round's corrected
Conway table (the round-1 inverted draft is history in the report only).
Its ABA-20 amendment (the non-spending-purposes row as amended by ABA-31)
is applied below.

**Amendment to the ABA-20 table row** (the non-spending-purposes row as
amended by ABA-31 — replace the row):

> | Non-spending purposes (MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING) | Only `SPENDING CONTEXT` was sanctioned (LD-A3); **REWARDING is sanctioned (lane X-R, ABA-28), MINTING is sanctioned (lane MA, ABA-31), and CERTIFYING/VOTING/PROPOSING are sanctioned as of residual-closure R3 wave 2 lane XA (2026-10-12, ABA-32/33/34): all six purpose lines are the canonical boundaries**; never write a purpose line for a word outside the six script purposes | Spell rewarding per ABA-28, minting per ABA-31, and the governance purposes per ABA-32/33/34 |

**New rules:**

**ABA-32 — The certifying boundary: `CERTIFYING CONTEXT Ctx`, the
payload record, and the two certificate legs.** A validator serving the
CERTIFYING script purpose opens with the purpose line `CERTIFYING
CONTEXT Ctx` (the canonical purpose-constrained context line; sanctioned
as of residual-closure R3 wave 2 lane XA, 2026-10-12 — the earlier
"never by analogy" DON'T is superseded by this sanction). The policy
view is the certificate itself — CertifyingScript (Constr 3 [Integer
index, TxCert]), read from the transaction context only; the compiler
never fabricates identity (FAM-2), so the legs carry **no identity
operand** and no credential literal spelling exists (ABA-16). The body
decodes the purpose payload once — `WITH PAYLOAD AS <Record>` (a
certifying ScriptInfo carries no datum, so the payload rides the
redeemer position every V3 purpose shares; exactly the declared field
count, fields typed as declared; byte-typed, integer-typed, and
`Credential`-typed fields are the sanctioned shapes) — and states the
two sanctioned legs, one per `REQUIRE` (ABA-10), before `ACCEPT`:

- `CERT_AT_INDEX(Index)` — ScriptInfo's certificate index equals the
  operand exactly (a negative field operand is a well-formed "no";
  a negative literal is ABAS-E2261). `Index` is a non-negative integer
  literal or an Integer payload field.
- `CERT_CREDENTIAL_IS(Credential)` — the certificate is one of the
  Conway credential-carrying cert kinds (TxCert tags 0–6 and 9–10:
  RegStaking, UnRegStaking, DelegStaking, RegDeleg, RegDRep, UpdateDRep,
  UnRegDRep, AuthHotCommittee, ResignColdCommittee — the
  `PlutusLedgerApi/V3/Data/Contexts.hs` declaration order; field 0 is a
  Credential for each) whose Credential equals the Credential-typed
  payload field (bytewise payload equality; ABAS-E2273). A pool
  certificate (TxCertPoolRegister 7 / TxCertPoolRetire 8) carries no
  Credential: a well-formed "no" — the policy rejects. An unknown or
  negative certificate tag fails closed.

Every missing or malformed shape on the path (wrong-purpose ScriptInfo,
malformed payload, malformed certificate or credential) fails closed; no
partly decoded payload reaches a leg. The initialized
`DIM <name> AS <Type> = <Ctx>.Datum` stays SPENDING-only
(ABA-27/ABA-30): under a `CERTIFYING CONTEXT` line it keeps the located
ABAS-E2279 refusal — datum is a spending concept. DO (compiles
end-to-end through the real CLI — 35,674 bytes of residual UPLC text,
`compile` exit 0, mode=residual stamp=[RESIDUAL-SC]; the R3 fix round's
corrected cert-kind gate; the round-1 figure 24,821 preceded the fix):

```basic
CONTRACT XaCert
TARGET PlutusV3
TYPE CertPayload AS RECORD
  At AS Integer
  Who AS Credential
END TYPE
VALIDATOR Cert
    CERTIFYING CONTEXT Ctx
    WITH PAYLOAD AS CertPayload
        ' The certificate at the stated index registers the stated stake
        ' credential (read from the transaction context only).
        REQUIRE CERT_AT_INDEX(At)
        REQUIRE CERT_CREDENTIAL_IS(Who)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a policy operand or credential literal on a cert leg (identity is
read from the ScriptInfo certificate — FAM-2/ABA-16); a `WITH DATUM AS`
under the certifying line (ABAS-E2279; a certifying context has no
datum); folding a cert leg into an `IF` to smuggle it out of REQUIRE
position; a `WITH PAYLOAD` body with no cert legs or with another
purpose's legs (the route refuses it — ABAS-XA-CORE).

**ABA-33 — The voting boundary: `VOTING CONTEXT Ctx`, the payload
record, and the voter legs.** A validator serving the VOTING script
purpose opens with the purpose line `VOTING CONTEXT Ctx` (sanctioned as
of residual-closure R3 wave 2 lane XA, 2026-10-12). The policy view is
the voter — VotingScript (Constr 4 [Voter]; Conway: CommitteeVoter 0
[Credential], DRepVoter 1 [Credential], StakePoolVoter 2 [PubKeyHash]) —
read from the transaction context only (FAM-2). The body decodes the
purpose payload once (`WITH PAYLOAD AS <Record>`, the shared redeemer
payload form) and states the sanctioned legs before `ACCEPT`:

- `VOTER_IS_COMMITTEE` / `VOTER_IS_DREP` / `VOTER_IS_STAKE_POOL` — the
  voter role probes (no operands): the decoded Voter tag equals the
  probed role. An unknown voter tag fails closed at the decode.
- `VOTER_CREDENTIAL_IS(Credential)` — the voter is a committee or DRep
  voter whose Credential equals the Credential-typed payload field
  (bytewise; ABAS-E2273); a stake-pool voter carries no credential: a
  well-formed "no" — the policy rejects.

The payload, fail-closed, and DIM laws are ABA-32's. DO (45,870 bytes
residual UPLC, `compile` exit 0):

```basic
CONTRACT XaVote
TARGET PlutusV3
TYPE VotePayload AS RECORD
  Who AS Credential
END TYPE
VALIDATOR Vote
    VOTING CONTEXT Ctx
    WITH PAYLOAD AS VotePayload
        ' A DRep voter whose credential is the payload field.
        REQUIRE VOTER_IS_DREP()
        REQUIRE VOTER_CREDENTIAL_IS(Who)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a voter literal or key literal on a voter leg (the voter comes
from ScriptInfo — FAM-2); expecting `VOTER_CREDENTIAL_IS` to match a
stake-pool voter (it is a well-formed "no" — use VOTER_IS_STAKE_POOL
for the role); a payload body with no voter legs (ABAS-XA-CORE).

**ABA-34 — The proposing boundary: `PROPOSING CONTEXT Ctx`, the payload
record, and the proposal legs.** A validator serving the PROPOSING
script purpose opens with the purpose line `PROPOSING CONTEXT Ctx`
(sanctioned as of residual-closure R3 wave 2 lane XA, 2026-10-12). The
policy view is the proposal — ProposingScript (Constr 5 [Integer
deposit, ProposalProcedure]; ProposalProcedure = Constr 0 [deposit,
returnAddress, governanceAction]) — read from the transaction context
only (FAM-2). The body decodes the purpose payload once
(`WITH PAYLOAD AS <Record>`, the shared redeemer payload form) and
states the sanctioned legs before `ACCEPT`:

- `PROPOSAL_DEPOSIT_AT_LEAST(Bound)` — the proposal's deposit
  (ScriptInfo's Integer, field 0) is >= the bound; `Bound` is a
  non-negative integer literal or an Integer payload field (a negative
  literal is ABAS-E2261; a field bound carries the runtime non-negative
  guard — the ABA-25 bound law).
- `PROPOSAL_ACTION_IS(Kind)` — the proposal procedure's governance
  action has the named Conway kind; `Kind` is one of the seven
  sanctioned words PARAMETER_CHANGE, HARD_FORK_INITIATION,
  TREASURY_WITHDRAWALS, NO_CONFIDENCE, UPDATE_COMMITTEE,
  NEW_CONSTITUTION, INFO (any other word is ABAS-E2299). A malformed
  ProposalProcedure fails closed.

The payload, fail-closed, and DIM laws are ABA-32's. DO (16,694 bytes
residual UPLC, `compile` exit 0):

```basic
CONTRACT XaProp
TARGET PlutusV3
TYPE ProposalPayload AS RECORD
  Bound AS Integer
  Who AS Credential
END TYPE
VALIDATOR Propose
    PROPOSING CONTEXT Ctx
    WITH PAYLOAD AS ProposalPayload
        ' Info action proposals carry at least the payload deposit bound.
        REQUIRE PROPOSAL_ACTION_IS(INFO)
        REQUIRE PROPOSAL_DEPOSIT_AT_LEAST(Bound)
        ACCEPT
    END WITH
END VALIDATOR
END CONTRACT
```

DON'T: a deposit or action literal that is not the sanctioned spellings
(identity and amount come from ScriptInfo — FAM-2); a kind word outside
the seven (ABAS-E2299); a payload body with no proposal legs
(ABAS-XA-CORE).

---

residual-closure R4-P1 lane R4P1A (2026-10-13), reviewed ACCEPT, merged; ABA-35 as drafted.

**ABA-35 — Script parameters are a LEADING `PARAMETER` section whose
values come only from the deployment sidecar at compile time.**

> **ABA-35 — A `PARAMETER <Name> AS <Type>` line in a validator's
> leading section (after the `<PURPOSE> CONTEXT <name>` line, before
> the body) declares one script parameter; the declaration order is the
> binder order, `Ctx` stays the final binder.** Parameter values are
> deployment configuration supplied through the compile invocation's
> `--params` sidecar (`{"params":[{"name":…,"data":"<plutus-data cbor
> hex>"}]}`, names matching the declared section exactly and in
> order) — never source text, never comments, never a literal
> (SUB-PARAM-1; FAM-2 unchanged: a parameter configures what the policy
> checks, identity still arrives only from the script context). The
> declared parameter types are the decode-surface scalars
> (Integer, ByteString, PaymentKeyHash, PosixTime, Lovelace, TxId); the
> applied instance (all sidecar entries bound, `λctx. …`) is the only
> deployable artifact and its hash is the deployment hash — a
> declared-but-unvalued section keeps the curried audit form, which is
> not deployable.
>
> DO (one sidecar, two parameters, both consumed):
>
> ```basic
> VALIDATOR Claim
>     SPENDING CONTEXT Ctx
>     PARAMETER Owner AS PaymentKeyHash
>     PARAMETER Floor AS PosixTime
>     WITH DATUM AS VestingParam
>         REQUIRE TRANSACTION_SIGNED_BY(Owner)
>         REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Floor)
>         ACCEPT
>     END WITH
> END VALIDATOR
> ```
>
> ```json
> {"params":[{"name":"Owner","data":"486f776e65722d6b31"},
>            {"name":"Floor","data":"1903e8"}]}
> ```
>
> → `adabasic compile claim.abas --params claim.deployment.json` emits
> the applied instance `λctx. … (unBData (con data (b "owner-k1"))) …`,
> deployed by its own hash.
>
> DON'T: write the value into the source (a `CONST`-style identity
> literal stays unsanctioned — ABA-16; the sidecar is not a literal
> channel either: it must never carry a policy id, key hash, or script
> hash); deploy or hash the curried audit form; put a `PARAMETER` line
> inside the body or after a non-`SPENDING`-context pre-lock header
> (both stay refused); apply parameters out of declaration order; or
> name a parameter in the generated-binder space (`a4g_…`, refused
> ABAS-E2307).

---

residual-closure R4-P2 lane R4P2A (2026-10-13), reviewed ACCEPT, merged; ABA-36 as drafted.

**ABA-36 — PolicyId is a declared PARAMETER type: external-policy
configuration, never own identity.**

> **ABA-36 — A `PARAMETER <Name> AS PolicyId` line is admitted under
> ABA-35's leading section with the same sidecar and binder laws; the
> declared type set gains PolicyId beside the six decode-surface
> scalars.** A PolicyId parameter decodes as a 28-byte ByteString-shaped
> Data value (same element law as ByteString) and may configure only
> what the policy CHECKS about other policies — e.g. that a minted
> asset, a spent input's token, or a referenced output carries this
> policy's mark. It must never name the script's own identity (the
> script's own currency symbol / validation credential still arrives
> only from the script context — FAM-2 unchanged; ABA-16/SUB-PARAM-1
> unchanged: still never a source literal, only a sidecar value).
> Corpus evidence (SS1, this lane): the named residual of
> CU-019 (factory_marker_policy) and the recorded-not-relocated family
> CU-023 (policy_id), CU-064 (oracle_nft), CU-226 (oracle_policy_id),
> CU-052 (registry_node_cs/params_policy) are PolicyId-valued
> configuration parameters this type would serve.
>
> DO:
>
> ```basic
> VALIDATOR Factory
>     SPENDING CONTEXT Ctx
>     PARAMETER Owner AS PaymentKeyHash
>     PARAMETER Marker AS PolicyId
>     WITH DATUM AS FactoryParam
>         REQUIRE TRANSACTION_SIGNED_BY(Owner)
>         … check Ctx inputs for a token under Marker …
> ```
>
> ```json
> {"params":[{"name":"Owner","data":"486f776e65722d6b31"},
>            {"name":"Marker","data":"581c…28-byte policy id…"}]}
> ```
>
> DON'T: use a PolicyId parameter (or the sidecar) to carry the
> script's OWN currency symbol, own validator hash, or own credential
> (identity comes from the context); spell a policy id as a source
> literal; or widen the type set beyond external-configuration scalars
> without the same evidence discipline.

---

residual-closure R4 census lane R4MV (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; ABA-37 as drafted (final id equals the draft id).

**ABA-37 — `MINTS_ASSET_EXACTLY(Policy, TokenName, Quantity)`: the exact-quantity mint read.**
The ABA-25 value-predicate family gains the equality twin: one
`REQUIRE MINTS_ASSET_EXACTLY(Policy, TokenName, Quantity)` states the
transaction mint carries exactly `Quantity` of (Policy, TokenName).
Policy/TokenName are `ByteString` datum fields (ABA-16/FAM-2: no
literal spellings); `Quantity` is an `Integer` datum field or an
integer literal of ANY sign — an exact `-1` is the burn census; the
at-least family's negative-bound rejection (ABAS-E2261) does not apply
to an equality target. Absent asset reads 0 (`EXACTLY …, 0` = the
asset is neither minted nor burned). Wrong arity refuses ABAS-E2404;
wrong operand types refuse at the operand (E2255/E2256/E2257).

```basic
    ' The reference NFT must burn exactly -1 under the policy.
    REQUIRE MINTS_ASSET_EXACTLY(Policy, RefTokenName, -1)
```

DON'T: a negative literal at an AT_LEAST bound (still ABAS-E2261 — the
trivially-true `>=` law), or folding the predicate into an `IF`
(ABA-25's placement law).

---

residual-closure R4 census lane R4PI (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; renumbered ABA-37 (as drafted) → ABA-38. Posture entry: it records the positional-I/O posture and sanctions nothing new.

**ABA-38 — Positional I/O posture: no indexed context access.** DO:
bind the actually-spent UTxO through `SPENDING CONTEXT` and state
membership/count policies through the sanctioned projections
(`Ctx.Signers`, `Ctx.ValidityStart`); per-output/per-input legs are
recorded gaps (ABA-13/ABA-20/ABA-08). DON'T: subscript a context
collection or read `output[N]` — no such form exists on the locked
surface; the CASE-ELSE fail-closed shape is the honest rendering.

---

residual-closure R4 census lane R4BS (2026-10-13), reviewed ACCEPT by gpt-6.1-sol (round-4 review after fix rounds 1 to 3), merged; renumbered ABA-37 (as drafted) → ABA-39. Amends ABA-20, byte operations row (the old entry is not edited). Application-time editorial corrections: the proposal title is rendered as a bold register title without the report's language label, and the report-local R4BS census-record pointer is expanded to lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json.

**ABA-39 — amendment to the ABA-20 gap table (byte operations row).**

> | Byte operations on datum-carried bytes (`bytearray.concat`, `bytearray.slice`/take/drop, byte length/index, big-endian decode; any byte construction form) | Unattested on the locked surface; the shared CPS substrate carries the primops (the R4BS census record (lode/language-family/residual-closure-2026-10-05/lanes/R4BS-dispositions.json)) | Gap (ABA-20) — record the leg; unblocking is a register decision spelling the surface (the FAM-2 byte-literal decision stays separately open) |

DO (record the byte leg as a gap and keep the rest of the validator; the
locked fixture plus a gap comment checks green: `adabasic check aba_do.abas`
prints `ok: aba_do.abas`, exit 0):

```
    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline

    ' GAP (ABA-39): the beneficiary key-length check is not spelled; byte length has no locked form.
    ACCEPT
```

DON'T: invent a byte spelling. `REQUIRE LENGTH(ClaimDatum.Beneficiary) = 28`
refuses: `adabasic check aba_dont.abas` prints `aba_dont.abas:13:13: error:
[ABAS-E2226] aba_dont.abas:13:13: [ABAS-E2226] unknown function "LENGTH"`,
exit 1. Do not cite the FAM-2 literal decision as if it unblocked byte
operations.

---

explicit-purpose follow-up (2026-10-13): user ruling of 2026-10-13 (lode/language-family/explicit-purpose-2026-10-12/DECISION.md, "PasCard rulings of 2026-10-13" and "Sidecar value rule in the other languages"); implemented by Claude Sonnet 5.5 agents, verified by the controller (Claude Opus 5.5) with value probes and the full test gate; ABA-35 amendment.

**ABA-35 amendment (sidecar value types):**

> A sidecar value must fit the type of its `PARAMETER <Name> AS <Type>`
> line. A value that does not fit is a compile error with the code
> `BE-PARAM-TYPE`; the message names the parameter and no artifact is
> written. Unknown names, a wrong count and a malformed sidecar keep their
> codes and are reported first.

| Declared type | Sidecar value |
|---|---|
| `PaymentKeyHash` | a byte string of exactly 28 bytes |
| `TxId` | a byte string of exactly 32 bytes |
| `ByteString` | a byte string of any length |
| `PosixTime`, `Lovelace`, `Integer` | an integer |

Other types are refused by the lowering and are not checked here. The
28-byte and 32-byte rules are stricter than the datum decode of the same
types, which checks only the kind: a key hash or a transaction id of
another length can never match a real one.

DO: `PARAMETER Owner AS PaymentKeyHash` with a 28-byte value,
`PARAMETER Floor AS PosixTime` with an integer.

DON'T: give a short key or a value of another kind. The compiler answers,
located in the sidecar file:
`[BE-PARAM-TYPE] parameter 'Owner' is declared PaymentKeyHash (28 bytes), but the sidecar value is a byte string of 3 bytes`
and
`[BE-PARAM-TYPE] parameter 'Floor' is declared PosixTime, but the sidecar value is a byte string`.

---

cost research, strictness equalization (ruling 1 of 2026-10-13), lane family/eq-adabasic (2026-10-14), author Claude Sonnet 5.5, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/eq-adabasic/REVIEW.md`: REVISE; `REVIEW-R2.md`: ACCEPT, no wording change required), merged; ABA-40 as proposed. The reviewer ran the DO and the DON'T on the narrowing program and on the record program.

**ABA-40 — The spending boundary validates the spent output reference.**

Every AdaBasic program that declares a spending context checks the spent
output reference (field 0 of the spending ScriptInfo) before its body runs,
including a body that never reads it. The reference must be Constr data
with constructor tag 0 and exactly two fields: bytes, then an integer. There
is no length check on the bytes and no range check on the integer (PasCard's
rule). Anything else ends in the script's explicit error term, never in a
builtin fault (`src/adabasic/basic_spent_ref.ml`).

Surfaces that have the rule:
- `CONTRACT` with `SPENDING CONTEXT <name>` (every route, the general
  lowering included);
- the narrowing surface, `PLUTUS V3` with `WITH CTX.SCRIPT AS SPENDING`,
  before any `REF.ID` / `REF.INDEX` projection;
- the record surface, `PLUTUS V3` with `PURPOSE SPENDING` and
  `CONTEXT AS SCRIPTCONTEXT OF <Datum>`.

Surfaces that do not have it, because they decode no spending context:
`VALIDATOR ... SPENDING` with no CONTEXT clause (for example a lone
`ACCEPT`), `ANY CONTEXT`, and every non-spending purpose. The retired
legacy `PROGRAM` surface no longer compiles. This entry does not make the
decode of a malformed outer ScriptContext or ScriptInfo explicit: those
still end in a builtin fault.

DO: give the script a reference `Constr 0 [B <id>; I <index>]`. Empty bytes,
index 0 and a negative index are all well-formed. For
`PLUTUS V3 / CONTEXT CTX AS SCRIPTCONTEXT / WITH CTX.SCRIPT AS SPENDING /
REQUIRE CTX.TX.VALIDITY.FROM >= 1000 / ACCEPT / END WITH` with a context
whose validity starts at 1000 and whose reference is `Constr 0 [B ..; I 0]`,
`pluc` prints `(program 1.1.0 (con unit ()))`.

DON'T: pass a reference with tag 1, a third field, a missing field, a
non-bytes id, a non-integer index, or an integer, list or map in its place,
and expect the script to look past it because it never reads the reference.
The same script with `Constr 1 [B ..; I 0]` stops with `Evaluation error:
Encountered error term` (the explicit reject). The `PURPOSE SPENDING` record
program gives the same two results.

---

residual-closure strictness work, round 2 (rulings 5, 9, 10 and 16 of 2026-10-14), lane family/eq-adabasic, author Claude Sonnet 5.5, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/eq-adabasic/REVIEW-ID.md`: REVISE, four changes; `REVIEW-ID-R2.md`: REVISE, two small items, checked by the controller against the reviewer's list), merged; ABA-41 as proposed. Application-time correction: the closure-tag difference to PasCard is replaced by the ruled common law (ruling 16).

**ABA-41 — AdaBasic's own law for the general lowering: total decode, declared types checked at the boundary, no signer limit.** (extends ABA-40; contradicts none of it)

> **a. What is claimed against PasCard.** On the locked vesting fixture the
> verdict matrix of AdaBasic equals PasCard's on all 118 guard rows (the
> accepting context, the 13 malformed shapes, the generated mutations): the
> same verdict and the same kind of rejection on each, every rejection by
> an explicit check. That is all the parity this entry claims. Beyond the
> fixture AdaBasic keeps its own law, below, and the differences to PasCard
> are listed in (c).
>
> **b. The law.** For every `CONTRACT` with a `SPENDING CONTEXT` that the
> general lowering compiles (`src/adabasic/basic_ctx_decode.ml`):
> 1. The decode of context Data is total. Before every unwrap of a Data
>    value that comes from the script context (constructor, list, integer,
>    bytes) the script tests the Data kind. Every record is checked for its
>    constructor tag and its exact field count, except where noted in
>    point 3. A head or tail step is taken only when safety is established:
>    by a null check, or by an exact length already proved for that list.
>    A kind proof may dominate a later reuse of the unwrapped value; it is
>    not repeated before each use. A malformed value ends in the script's
>    explicit error term, never in a builtin fault.
> 2. A declared type is checked at the boundary. Every declared datum field
>    is checked when the datum is opened, whether the policy reads it or
>    not (the eager checks apply to the declared fields of the opened datum,
>    not to every unused context payload): a `PaymentKeyHash` is bytes of exactly 28 bytes, an `Integer`,
>    `PosixTime` or `Lovelace` is integer Data, a `ByteString` or `TxId` is
>    bytes Data (kind only). Signatories are validated when the program
>    consumes `Ctx.Signers`; the check then covers the entire list, whether
>    or not an element matches. A program that never consumes `Ctx.Signers`
>    does not decode the signatory field.
> 3. The validity range is decoded by the program that reads it: the lower
>    bound (extended point and closure) when it reads `Ctx.ValidityStart`,
>    the upper bound when it reads the upper bound. A program that reads
>    neither does not check that bound. A finite bound consumed by the
>    program requires a closure that is `Constr 0 []` or `Constr 1 []`; any
>    other closure tag is rejected. Exception: the infinite branches of the
>    upper bound check neither the arity of the Extended payload nor the
>    closure tag (for example `REQUIRE NOT (Ctx.ValidityEnd <= 9000)`
>    accepts a negative-infinity upper bound `Constr 0 [I 7]` with closure
>    `Constr 3 []`); this older behaviour is kept.
> 4. ABA-40 holds at every spending boundary: the spent output reference
>    is checked (Constr 0, bytes then integer). ABA-40 is a spending rule.
> 5. There is no signer limit. The whole signatory list is walked, whatever
>    its length, and every element is still checked as 28-byte bytes, also
>    after a match. A user-declared `TYPE ... AS LIST OF ... MAX n` keeps its
>    declared bound where the user uses it; `Ctx.Signers` has a
>    private, non-assignable type (the checker names it "the context signer
>    view"; no source identifier can spell its internal name), so it can not
>    be assigned to, or computed into, any source-declared bounded list,
>    `MAX 256` included, and the run time enforces no count. Its internal
>    bound of 256 is a representation detail of the checker, not a limit.
>
> **c. Differences to PasCard** (recorded, not hidden):
> - PasCard checks a datum field only when the program reads it; AdaBasic
>   checks every declared field (b.2). An unread 27-byte or 29-byte key
>   hash is accepted by PasCard and rejected by AdaBasic.
> - Closure tags are no longer a difference: since ruling 16 of
>   2026-10-14 all five languages admit only `Constr 0 []` and
>   `Constr 1 []` on a finite bound (PasCard and Karda were changed to it).
> - PasCard checks the spent reference when a datum is opened; AdaBasic
>   checks it at every spending context, also when no datum is read (b.4).
> - PasCard checks a minting policy id; AdaBasic's general named-minting
>   route does not check it. (The totalised helpers also decode the
>   envelope of the other named purposes, but this entry does not claim
>   their payloads.)
> - The signatory list: PasCard's locked route has no limit, and neither
>   does AdaBasic's general lowering now (b.5). Older routes in (d) keep
>   the limit of eight where they had that limit (the narrowing and record
>   membership helpers are unbounded; being excluded from these laws is not
>   evidence of a count limit).
>
> **d. Routes that do NOT have these laws** (they keep their former
> behaviour, a count limit of eight signers where they had one, and may
> still end in a builtin fault on a malformed value they consume):
> parameterized `CONTEXT` validators; the custom Boolean route (FC03);
> the value-predicate route; the continuation-datum route; the validity-end
> route; the `WITH PAYLOAD` routes of the non-spending purposes; the
> narrowing surface (`PLUTUS V3 ... WITH`) and the record surface
> (`PURPOSE SPENDING`), which have ABA-40 only; and the family contracts
> FC00 to FC07, which compile through these routes (FC03 through the custom
> Boolean route, the others through the shared backend fragment) and not
> through the general lowering. Purpose-free validators on the pure route decode no
> context. Structural `SPENDING` validators without a `CONTEXT` clause keep
> their older purpose-gated and consumed-field decoding, not these
> general-lowering laws.

DO: a context that satisfies the fixture's policy (the beneficiary signs,
validity starts at the deadline) and whose consumed values are well formed
(28-byte key hashes, declared kinds) accepts, with any number of signers. The locked vesting fixture prints
`(program 1.1.0 (con unit ()))` on the accepting context, and also on a
context with 40 signatories, the beneficiary first.

DON'T: pass a malformed value that the program consumes (or, for a declared
datum field, any malformed field of the opened datum even if the policy never
reads it) and expect a fault or a pass. Each of these stops with `Evaluation error: Encountered
error term` (the explicit reject): a TxInfo that is an integer; a 13th
signatory that is an integer (also after the beneficiary matched); a
`Box` datum with a 27-byte `owner` (`PaymentKeyHash`) that the program never
reads. A key hash of 27 bytes was accepted before this entry when nothing
compared it; it is rejected now.

---

residual-closure strictness work, closure lane (ruling 16 of 2026-10-14), lane family/pascard-strict-closure, author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/pascard-closure/REVIEW.md`: REVISE, shared decoders and full Bool shape; `REVIEW-R2.md`: REVISE, two narrow items, checked by the controller), merged; applied from the lane's proposal. Application-time correction: the proposal's sentence that `with_bound_parts` still accepts fielded closures described the lane's older base; ABA-41 had already made it strict, and the controller's probe on the merged head confirms it.

**ABA-42 — The shared lower walks require a Bool closure (shared routes; extends ABA-41).** Endpoint law unchanged: on a lower
bound tag 0 is open (`t + 1`) and tag 1 is closed (`t`); a malformed kind,
a non-empty field list or any other tag is the script's error term
(PAS-31 states the common rule).

The shared routes became strict. `REQUIRE TX_LOWER_BOUND >= n`
(`surface.ml`, `compile_cardano_policy_with`; the public legacy library
route) and the datum-record leg compiler (`residual_sc_legs.ml`) reach
`validity_lower_core`. The enrolled `Validity` leg
(`basic_core_residual.ml`), the in-context walks
(`basic_context_residual.ml`, `basic_fc01_residual.ml`,
`basic_fc05_residual.ml`), the FC06 walk (`basic_fc06_residual.ml`), the
record walks (`residual_sc_record.ml`), and the narrowing walks
(`residual_sc_narrowing.ml`) reach `validity_starts_core` through
`validity_starts_at_or_after`, `validity_starts_at_or_after_bound`, and
`validity_starts_at_or_after_in_context`. The public legacy library route
`REQUIRE TX_LOWER_BOUND >= 1000` now rejects tag 3, `Constr 0 [I 5]`,
`Constr 1 [I 5]`, and an integer closure with the error term. Closed 1000
and open 999 still accept. `basic_ctx_decode.with_bound_parts` (general `ANY CONTEXT` and named CONTEXT validators,
`Ctx.ValidityStart` and `Ctx.ValidityEnd`) is already strict since ABA-41:
on the merged head tags 3 and 7, `Constr 0 [I 5]`, `Constr 1 [I 5]` and an
integer closure reject by the error term, and closed 1000 and open 999
accept (controller probe, fixed evaluator). Not yet strict: the closure
body of `basic_validity_end_residual.validity_end_leg` (the enrolled
spending and datum `Ctx.ValidityEnd <= Close` lane) still accepts
`Constr 0 [I 5]` and `Constr 1 [I 5]`; an integer closure there ends in an
evaluator fault; tags 3 and 7 reject by the error term. Ruling 16 is not
complete for AdaBasic until that lane is strict; a follow-up lane does it.

---

residual-closure strictness work, closure lane 10k (rulings 16 and 24 of 2026-10-14), lane family/closure-rest, author grok-4.7, reviewed by gpt-6.1-sol in three rounds (`lode/critical-review/cost-autoresearch/closure-rest/REVIEW.md`: REVISE, CardaLog recoverable misses and a cheaper kind check; `REVIEW-R2.md`: REVISE, scope the fatal check to the owned readers; `REVIEW-R3.md`: REVISE, remaining user-data faults), round 4 checked by the controller against the reviewer's round-3 probes, merged; applied from the lane's proposal. Worked rows run with the fixed evaluator (pluc-private `d35af1cc`).

**ABA-43 — The enrolled ValidityEnd lane requires a Bool closure (extends ABA-42).** `basic_ctx_decode.with_bound_parts` stays as ABA-41 left it. This entry makes the remaining AdaBasic decoder strict: `basic_validity_end_residual.validity_end_leg`, the enrolled spending and datum lane `REQUIRE Ctx.ValidityEnd <= Close`. The closure of a finite upper bound must be constructor kind, tag 0 (open) or tag 1 (closed), and zero fields. Another tag, a field, or a value that is not a constructor is the script error term. Open stays `t - 1`. Closed stays `t`.

**DO** — datum `Close` is 4999. Both accept:

- Finite 4999, `Constr 1 []` (closed). Effective end 4999.
- Finite 5000, `Constr 0 []` (open). Effective end 4999.

**DON'T** — the same program rejects with the error term:

- Finite 5000, `Constr 1 []` (closed). Effective end 5000, past `Close`.
- Finite 4999 with `Constr 2 []`, `Constr 3 []`, `Constr 7 []`, `Constr 127 []`, `Constr 0 [I 5]`, `Constr 1 [I 5]`, or an integer closure. These are not a Bool. Reading a fielded constructor as open or as closed is rejected.

---

residual-closure follow-up, list limits (rulings 14, 21, 22 and 23 of 2026-10-14), lane family/limits, author grok-4.7, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/limits/REVIEW.md`: REVISE, five changes; `REVIEW-R2.md`: code accepted, two register-text corrections applied by the controller), merged. Renumbered at application: the lane proposed ABA-43, KRD-38 and CLG-37, which lane 10k had taken; they are ABA-44, KRD-39 and CLG-38. Worked examples: compiled with the lane's compilers and run with the fixed evaluator (pluc-private `d35af1cc`); rows in the lane's `probe-rows.tsv` (rulings 14, 21, 22), `probe-r23-rows.tsv` (ruling 23) and `probe-review-rows.tsv` / `probe-review-run.log` (the large author caps and the withdrawal walk added after review). Planning records (`karda plan`) are not evaluator verdicts.

**ABA-44 — The older AdaBasic walks have no profile list cap (extends ABA-42 and ABA-43; does not withdraw ABA-41).**

ABA-41.b.5 already says the general lowering has no signer limit, and that a user-declared `LIST OF ... MAX n` keeps its declared bound. That law stands. ABA-41.d recorded that the older routes, including the family contracts, still had a count limit of eight signers where they had one. This entry updates those older walks.

A signatory, output, input, or minting-policy walk compiled through the shared enrolled fragment reads the whole list. Length alone never rejects. These author and type caps stay, and a longer list on those sources still rejects:

- A written `TRANSACTION OUTPUTS UP TO n`. Ruling 23 (2026-10-14) makes that `UP TO` optional on a transaction-list loop. Omitted, the loop reads the whole list. Written, `n` is the author's cap and more than `n` elements rejects.
- `LIST OF PaymentKeyHash MAX n` on the FC01 checked-signer list. That type capacity is unchanged.
- The live interpreter's overflow when an index passes a written `UP TO` bound.

Grammar of a transaction-output loop:

```
FOR EACH Name IN TRANSACTION OUTPUTS [ UP TO n ]
```

`n` is any positive integer literal. The magnitude is not narrowed to a host integer, and `ABAS-A4G-BOUND-TOO-LARGE` is not raised for a positive integer. A malformed `UP TO` keeps its located error: `ABAS-A4G-MISSING-TO` (`UP` without `TO`), `ABAS-A4G-MISSING-BOUND` (`UP TO` without an integer), `ABAS-A4G-BOUND-ZERO`, `ABAS-A4G-BOUND-NEGATIVE`, `ABAS-A4G-BOUND-INTEGER`, and `ABAS-A4G-EXTRA-ITERABLE`. A token other than `UP` after `OUTPUTS` is still `ABAS-A4G-MISSING-UP`. The counting loop `FOR i = lo TO hi UP TO n` is a different construct and is unchanged.

`examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas` and `examples/adabasic/identity/recovery_vault_fc05.abas` drop the forced `UP TO 8`.

The rewarding residual no longer inserts a withdrawal bound of 8. The withdrawal walk has no compiler cap. `REWARD_WITHDRAWN_PRESENT` succeeds on the first matching entry and rejects if the map is exhausted without a match. `REWARD_WITHDRAWN_AT_LEAST(n)` folds to the end; no match counts as quantity 0, so a positive threshold rejects and threshold zero accepts. Credential, purpose, payload, and quantity checks stay. A pointer key skips. A base credential that is not the reward credential still fails the credential check. This withdrawal change is separate from the four profile caps. Membership (`TRANSACTION_SIGNED_BY`) still returns when the key is found. The whole list is still well-formedness-checked when the walk is a count.

**DO** — `examples/family/contracts/FC03-multisig-threshold/adabasic/port.abas`, membership of the three authorized keys, no signatory cap. Two authorized signers accept (CPU 21918113, memory 85990). Nine signers, pair first, accept at the same cost (CPU 21918113, memory 85990): membership returns when both keys have been found. Nine, pair last, accept (CPU 42869687, memory 180224). Forty, pair first, accept (CPU 21918113, memory 85990). Forty, pair last, accept (CPU 135655229, memory 597546).

**DO** — `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas`, `VALUE_PAID_TO_AT_LEAST`, no `UP TO`. Nine outputs, the payment in output 9, accept (CPU 265993262, memory 719594).

**DO** — `examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas`, `FOR EACH` with no `UP TO`, parameters baked by `adabasic contract compile --validator Claim`. Three outputs, the payment in output 2, accept (CPU 58013737, memory 203801). Nine outputs, the payment in output 9, accept (CPU 82372714, memory 260986).

**DO** — the same claim source with `UP TO 12` written back. Twelve outputs, the payment in output 12, accept (CPU 104080249, memory 323926). A fresh run with twelve distinct outputs, the payment last, accepts (CPU 359467154, memory 837721). Thirteen distinct outputs, the payment in output 2, reject by check.

**DO** — the same claim source with `UP TO 4611686018427387904`. It compiles. Three outputs, the payment in output 2, accept (CPU 65327606, memory 232498). `UP TO 0` is `ABAS-A4G-BOUND-ZERO`. `UP TO -1` is `ABAS-A4G-BOUND-NEGATIVE`. `UP TO Nope` is `ABAS-A4G-BOUND-INTEGER`.

**DO** — rewarding withdrawals. Pointer keys precede the match, so the walk visits it. `REWARD_WITHDRAWN_PRESENT`: the match as the 8th entry accepts (CPU 34029074, memory 131616); the match as the 9th accepts (CPU 36397511, memory 141113); nine pointer keys and no match reject by check. `REWARD_WITHDRAWN_AT_LEAST(5)`: the match as the 8th accepts (CPU 35248650, memory 136953); the match as the 9th accepts (CPU 37617087, memory 146450); nine pointer keys and no match reject by check.

**DO** — `examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas`. Sixty-five inputs, the authority input last, accept (CPU 177453262, memory 717176). Sixty-five minting policies, the current policy last, accept (CPU 124873102, memory 521336).

**DON'T** — one authorized signer on the FC03 port rejects by check. The nine-output payment program without the payment rejects by check. Sixty-five inputs with the authority absent reject by check. Sixty-five policies with the current policy absent reject by check. Nine outputs on `claim.abas` with no payment to the beneficiary reject by check. Thirteen outputs on that source with `UP TO 12` written back, the payment in output 2, reject by check.

**ABA-48 — Run-time check classes can be turned off (rulings 17 to 20, 2026-10-14).** Three classes of run-time checks can be turned off; every class is on by default, and `-O` never changes a verdict. A class is off when the source or `--unchecked=CLASS[,CLASS...]` names it (`ledger-context`, `fault-guards`, `purpose`); `--checked=CLASS` or `--checked=all` turns classes back on and beats the source. An unknown class is an error that lists the three names. The compiler prints one warning per class that is off, with the directive's location or `command line`, and the uplc.map and the blueprint list the classes that are off; the UPLC carries no marker.

- `ledger-context` skips the shape checks of what the ledger builds: TxInfo and its fields, ScriptInfo fields, the validity range and its closure Bool, signatories, the spent output reference. The datum, the redeemer, parameters, other user Data and the program's own checks stay. The ScriptInfo purpose tag test belongs to `purpose`, not to this class.
Scope (user decision 2026-11-11): a no-purpose (R1) script ignores its argument and decodes nothing, so no `ledger-context` check is emitted for it — it accepts any argument under every flag.
- `fault-guards` drops a check only when a builtin that fails on the same inputs runs right after it on every path (a kind test before `unConstrData`/`unIData`/`unBData`/`unListData`/`unMapData`, an empty-list test before `headList`/`tailList`). The verdict stays; the reject kind may change from the error term to an evaluator fault. Exact-length checks, tag tests, checks on values read lazily or on some paths only, and checks whose failure selects another clause or alternative stay.
- `purpose` drops the check that the script runs under its declared purpose, including the ScriptInfo tag test.

The classes act on the locked route only (the route of `test/family/locked_fc01/`); every other route refuses a source or command line that leaves a class off with a located diagnostic that names the route.

In-source form, a header line after `TARGET`: `PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK`, `PRAGMA SUPPRESS FAULT_GUARD_CHECK`, `PRAGMA SUPPRESS PURPOSE_CHECK`. The general locked lowering applies them; the `parameters`, `context`, `pure`, `core`, `value`, `datum`, `validity-end`, `rewarding`, `minting`, `governance`, `structural`, `narrowing`, `legacy` and `contract` routes refuse them (`ABAS-CHECK-ROUTE`).

**DO** — `adabasic compile --unchecked=fault-guards`: the accepting context accepts; a bytes deadline, an integer datum and an integer Maybe reject as evaluator faults; a datum with a missing field still rejects by check.

**DON'T** — with only `ledger-context` off, a ScriptInfo retagged to another purpose with a readable spending payload still rejects (the tag test belongs to `purpose`).

**ABA-49 — TxId slot gate (lane 99 r18, ADDENDUM 12(8), family-wide txid slot rule; narrowed lane 99 r20 per the r18 REVISE, controller ruling: docs, no mechanism change).** Every txid comparison on the forward (locked) surface — the script's own TxOutRef txid (`Ctx.Script.Ref.Id = …` / `<> …`, `src/adabasic/basic_check.ml` Equal arm) and the authority/spent-ref txid (`TRANSACTION_AUTHORITY_SPENT(tx, …)` first argument, `src/adabasic/basic_check_intrinsic.ml`), plus the entry routes (TxId function parameters, TxId `RETURN`s) — accepts only (i) a 64-hex literal (decoded to the 32 bytes), (ii) a txid-typed declared constant, or (iii) a value read from the ledger context (`Ctx.Script.Ref.Id` itself, `CASE … (x AS TxId)` binds, TxId helpers called with allowed values). A txid-typed declared script parameter is NOT accepted: `CONTEXT` and `PARAMETER` are mutually exclusive (`ABAS-E2101`), so no `PARAMETER AS TxId` reaches a txid slot (recorded gap, `lode/GAPS.md`). Origins are tracked on bindings and function signatures (`src/adabasic/basic_core.ml`) and resolve through aliases, parens, and helper `RETURN`s. `ABAS-E2317` fires only where the slot operand resolves to compile-time-known bytes of disallowed origin (direct literals, names bound to known bytes, helper calls returning known bytes, known-byte call arguments into TxId parameters; wording modelled on Karda's KARD-E2823). Known bytes that reach the slot only through a pass-through helper parameter or a `DIM` assignment keep the nominal-`TxId`-type refusals, because the `TxId` type stops every non-`TxId` operand: `ABAS-E2206` (equality), `ABAS-E2228` (call argument), `ABAS-E2245` (authority slot). `ABAS-E2241` stays the declaration gate, `ABAS-E2207` stays for `IN`. There is no TxId membership (`IN` is `PaymentKeyHash`-only) and no forward-surface read of arbitrary spent-input txids. `SELECT CASE` on a `TxId` scrutinee takes no `CASE` label value: a `CASE "<64hex>"` label is the located `ABAS-E2210` refusal (recorded gap, `lode/GAPS.md`). A 64-hex literal in the slot lowers byte-identically to the same value declared as `CONST T AS TxId`.

**DO** — real compiler output (`check` and `compile` agree, default and `-O1`); the 64-hex literal compiles:

```text
doc_eq.abas:5:29: error: [ABAS-E2317] quoted TxId must be exactly 64 hexadecimal characters (32 bytes), got 6 characters
doc_key.abas:6:29: error: [ABAS-E2317] K holds a 28-byte PaymentKeyHash, not a 32-byte TxId; a txid slot takes a 64-hex literal (32 bytes), a declared TxId constant, or a value read from the ledger context
doc_auth.abas:5:37: error: [ABAS-E2317] R holds 6 known bytes, not a decoded 32-byte TxId; a txid slot takes a 64-hex literal (32 bytes), a declared TxId constant, or a value read from the ledger context
```

**DON'T** — `REQUIRE Ctx.Script.Ref.Id = "abc123"` (short literal), `REQUIRE Ctx.Script.Ref.Id = K` with `CONST K AS PaymentKeyHash = PaymentKeyHash("…56hex…")`, `REQUIRE Ctx.Script.Ref.Id = R` with `CONST R = "abc123"` (raw bytes, even 32 of them: the 64 ASCII bytes of a hex spelling are not the decoded txid), `REQUIRE TRANSACTION_AUTHORITY_SPENT("abc123", 0)`; known bytes through a pass-through helper parameter or a `DIM` keep `ABAS-E2206` / `E2228` / `E2245`. Recorded gaps: `PARAMETER AS TxId` reaches no slot (`CONTEXT` and `PARAMETER` are mutually exclusive, `ABAS-E2101`; located refusals stand — see `lode/GAPS.md`), and `SELECT CASE` on a `TxId` scrutinee takes no `CASE` label value (`ABAS-E2210`).

**ABA-50 — R1 always-accept warning (lane 99 r21, ADDENDUM 13(6)).** A validator that declares no purpose and whose body reads no ledger context and is unconditionally accepting (no `REQUIRE`, no `REJECT` on any path; `src/adabasic/basic_pure_cps.ml`) compiles to `(lam ctx (con unit ()))` and accepts any argument, under every flag — and now carries the located warning `ABAS-W2406` at the `VALIDATOR` header: `this script accepts every transaction (no purpose declared)`. The warning goes to stderr as a warning (exit 0, artifact unchanged byte-for-byte) and is printed by `compile`, `check` and every `-O` level (`check` prints the language warning on its success path; backend `BE-UPLC-STRUCT-W` notes stay compile-only). The R1 set: bare `ACCEPT`, an unused `CONTEXT ... AS SCRIPTCONTEXT` declaration, `PARAMETER` bindings (curried accept), either `TARGET` spelling. Silent: `REJECT` (always rejects), `REQUIRE`-guarded bodies (conditional at source level even when the optimizer folds a tautology at some `-O` level), R2 (`ANY CONTEXT`), and purposeful validators (`SPENDING` + `ACCEPT` lowers the full purpose-gated route — the USAGE Scope R1 form is corrected accordingly). Every bound, tested and scrutinized expression must be total: `Divide`/`Mod` warn only over a non-zero literal divisor.

**DO** — real compiler output (exit 0, default and `-O1` artifacts byte-identical to the unwarned build):

```text
always_accept.abas:3:1: warning: [ABAS-W2406] this script accepts every transaction (no purpose declared)
```

**DON'T** — expect the warning on `SPENDING` + `ACCEPT`, `ANY CONTEXT` + `ACCEPT`, `REQUIRE 1 = 1` + `ACCEPT`, `PARAMETER X` + `COMPUTE B = 100 / X` + `ACCEPT` (a zero `X` rejects), or `REJECT`: none warns.
