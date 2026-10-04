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
