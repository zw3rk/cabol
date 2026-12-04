# STYLE-GUIDE (assembled)

v1.1 (2026-09-23, post-pilot): assembled from sections/*.md; one section per language.
v1.1 additions (marked per section) carry the pilot outcomes: pinned per-helper time-fence
mappings, the four sanctioned PasCard shells, the posture ladder, the row-subject rule,
and the lane/reviewer-token conventions.

## Family-wide decision: decoding strictness of datums and redeemers (user, 2026-11-03)

Applies to every language section (AdaBasic, CABOL, CardaLog, Karda, PasCard).

A translation validates the data it reads. It does not have to reproduce the
source's complete typed decoding of the datum or the redeemer (for example an
Aiken `expect` cast or a typed enum).

**Accepted (design decision, must be disclosed).** A translation may accept an
encoding that the source rejects when the difference lies only in data the
translation does not read:

- extra trailing fields in a datum or redeemer record;
- fields attached to a redeemer constructor that the source declares without
  fields;
- typed fields that no check of the translation reads (for example an asset
  name that a settlement arm never uses).

This is not a theft path: the spender chooses the redeemer and could send the
well-formed version with the same effect, and the owner of a locked output
wrote its datum. Each unit's `LIMITATIONS.md` states it in its net-relation
sentence: "accepts malformed encodings of data this translation does not read".

**Not accepted (defect, fix).** Any malformed encoding that makes the
translation read a different value from the one the source would read for a
field that feeds a signature, amount, recipient or address, token, deadline or
state-selection check. Typical causes: a constructor or arity variant that
shifts a positional read, a wrong-kind field read as another kind, or a sum
type read as one of its arms without checking the tag. Fix it by checking the
shape of the data the check reads (CBL-28 rung a), or fail closed (rung b).

Reviewers apply this rule: they do not report the accepted class as a defect,
and they do report every instance of the defect class with a concrete context.

## adabasic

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


## cabol

# STYLE-GUIDE — CABOL (`.cabol`)

Corpus-idiomatic campaign T-06 section. Rules `CBL-nn` are citable from work
orders and reviews. Distilled, with quotes, from:

- **LOCK** — `test/family/locked_fc01/family_vesting_claim.cabol`
  (sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`,
  re-verified 2026-09-22), the byte-locked idiomatic anchor.
- **FC00–FC07** — `examples/family/contracts/FC0{0..7}-*/cabol/ref.cabol`
  (the canonical example set).
- **AUTH/LEDGER** — `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sha256 `454ed2ab…f9bf4`, re-verified) and
  `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
  (actions FAM-1/2, LD-C1..C5, C7).
- **GRAMMAR** — `docs/CABOL - Formal Grammar Specification.md`;
  **V3** — `docs/CABOL - Plutus V3 Update.md`;
  **TYPES** — `docs/CABOL_DATA_TYPES.md`;
  dossier `06-CABOL-LANGUAGE-ROLE.md` ("CABOL narrates": institutional,
  procedure-shaped readability).

## Surface-baseline caveat (checklist A6)

Verified 2026-09-22 at base `2c2700dcc`:

- `direnv exec . dune exec cabol -- parse <file>` → **exit 0** for all eight
  FC00–FC07 `ref.cabol` files.
- Same command on **LOCK** → **exit 1**,
  `Error: Unknown keyword '0'` at `10:36` (the locked
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line) — matching `HARNESS.md`.

The locked-surface forms sanctioned by LOCK/AUTH (CBL-09, CBL-12, CBL-17,
CBL-18) are therefore **expected to be rejected by today's pre-lock route**.
Never weaken an artifact to satisfy the old route; record the reproduced
diagnostic and mark the row `accepted-pending-route` (plan §8 A6). `GRAMMAR`
is a floor, not the ceiling: it omits accepted forms the canonical set uses
(`SCRIPT-PURPOSE.`, `ACCEPT.`, `CALL`, `SET`, `EXIT PERFORM`); LOCK and the
parse-verified FC set are the authorities.

---

## 1. File header and provenance

**CBL-01 — Four divisions, fixed order, one contract.** A CABOL artifact is
exactly IDENTIFICATION → ENVIRONMENT → DATA → PROCEDURE, closed by
`END CONTRACT <CONTRACT-ID>.` DO (FC01:1-5, 45; LOCK:1-5, 55):
`IDENTIFICATION DIVISION.` / `CONTRACT-ID. AIKEN-VESTING.` … `END CONTRACT AIKEN-VESTING.`
DON'T: extra or missing divisions, or a bare tail — FC00:7-13 documents that
IDENTIFICATION+PROCEDURE with no ENVIRONMENT/DATA "does not parse".

**CBL-02 — COBOL fixed columns.** Division/paragraph names start in Area A
(col 8, i.e. seven leading spaces); sentences start in Area B (col 12+);
full-line comments put `*` in col 7 (`      *`). DO: every FC file and LOCK
maintains these columns. DON'T: free-format/left-margin code or tab
indentation (LD-C1 locks "correct COBOL fixed columns").

**CBL-03 — Provenance lives in IDENTIFICATION + a `*` comment block.** Use
`CONTRACT-ID.`, `AUTHOR. "<literal>".`, `DATE-WRITTEN. "<date>".` (FC01:2-4),
then a column-7 comment banner carrying every A1 field: corpus unit id, row
id, upstream repo + pinned commit + path, source sha256, license identifier,
campaign base commit, translation date, lane id, reviewer id. DO (FC01:6-9):
`* CABOL implementation of Aiken vesting contract` style banner; long form
FC05:6-32 documents datum shapes in the banner. DON'T: prose in an invented
paragraph — `REMARKS.` appears only in the superseded v1.0 design doc
(correction banner at its lines 1-8) and is not in GRAMMAR §2.

**CBL-04 — Purpose and policy identity in the header.** State
`SCRIPT-PURPOSE. SPENDING.` / `. MINTING.` (FC00:3, FC04:6; A9 purpose
preservation) — EXCEPT on the locked inline tagged LINKAGE: an artifact that
uses the locked tagged LINKAGE boundary must NOT emit `SCRIPT-PURPOSE.`
Phase 8 LD-C3 is unconditional here: `TAG 1` on SPENDING-INFO is the one
purpose declaration, and "SCRIPT-PURPOSE cannot accompany this linkage
description" (the locked fixture LOCK:1-5 carries no SCRIPT-PURPOSE). On the
locked surface, state the purpose in the A1 header banner instead
(`* purpose: spending`) together with the TAG 1 declaration. Correction
record: Qwen smoke review round 1 (2026-09-22, finding F-1a) — the earlier
"DON'T drop SCRIPT-PURPOSE because LOCK omits it" clause misread why LOCK
omits it. A minting policy declares
`MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` exactly as FC04:5 does.
DON'T: hardcode a fabricated policy-id literal, or add SCRIPT-PURPOSE to a
tagged-linkage artifact.

## 2. Validator / entry-point structure

**CBL-05 — ENVIRONMENT carries the target.** DO (FC01:10-12, all FC files):
`ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` /
`COMPILER-TARGET. CARDANO-UPLC-V3.` DON'T: `SOURCE-COMPUTER.`/`OBJECT-COMPUTER.`/
`NETWORK IS MAINNET.` — those are v1.0-design-doc relics, not in GRAMMAR §3.

**CBL-06 — Named paragraphs; one SCRIPT-CONTEXT binding.** Every paragraph is
named and verb-shaped; on the locked surface bind the context explicitly.
DO (LOCK:45-46): `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` / `CLAIM.`;
canonical bare form (FC07:33-34): `PROCEDURE DIVISION.` / `VALIDATE-GIFT.`
DON'T: unnamed paragraphs (FC00:7-13: "no paragraph name … does not parse");
a multi-record `USING datum redeemer ctx` list — dossier 06:102-104 shows
that only as explicitly illustrative, not grammar.

**CBL-07 — Every path ends in ACCEPT; failures REJECT BECAUSE.** Fall-through
guards early, `ACCEPT.` last. DO (FC03:63-67):
`CHECK-THRESHOLD.` / `IF WS-PRESENT IS LESS THAN THRESHOLD` / `REJECT BECAUSE "Insufficient signatures"` / `END-IF.` / `ACCEPT.`
Give each branch a distinct reason literal (FC04:53, 62, 68: three different
messages). DON'T: silent no-op failure branches, `ACCEPT.` as a guard, or
omitting the reason literal on policy rejections.

## 3. Datum / script-context access

**CBL-08 — One `01 SCRIPT-CONTEXT` in LINKAGE; datum lives under
SCRIPT-INFO.** Name the `05` groups after the contract. DO (FC01:16-31):
`01 SCRIPT-CONTEXT.` / `05 SCRIPT-TRANSACTION. …` / `05 VESTING-REDEEMER. …` / `05 SCRIPT-INFO.` / `10 VESTING-DATUM. …`
DON'T: pre-V3 separate `01 DATUM-RECORD.` / `01 REDEEMER-RECORD.` records
(V3 §2 shows that shape only as "Before (Pre-V3)"), or a
`TRANSACTION SECTION` — removed per V3 §3, absent from GRAMMAR §4, and
superseded by LD-C3's "one inline, tagged LINKAGE record".

**CBL-09 — Locked surface: tagged positional declaration with typed USAGEs.**
Declare the ScriptContext by Constr position with `USAGE DATA TAG n`, skip
unwanted fields with `FILLER USAGE DATA.` + `*>` comment, and type the fields
you use. DO (LOCK:10-22, 31-43):
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` / `02 TX-INFO           USAGE DATA TAG 0.` / `03 FILLER         USAGE DATA. *> inputs` / `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` / `03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.` (with `BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH`, `DEADLINE USAGE POSIX-TIME.`)
DON'T: renumber or silently drop positional fields (position *is* the
encoding), and don't approximate typed usages with plain `PIC` — the typed
`PAYMENT-KEY-HASH` / `POSIX-TIME` / `POSIX-TIME-RANGE` / `OPTIONAL` /
`OCCURS DYNAMIC` forms are what FAM-2/LD-C3 lock. Expect the current route to
reject these lines (A6 caveat above).

**CBL-10 — Canonical (pre-lock) shape: FILLER placeholders with comments.**
When following the FC shape, declare every context slot you skip as
`FILLER PIC X(1)` and say what it stands for. DO (FC07:17-25):
`05 GIFT-REDEEMER.` / `10 FILLER PIC X(1).` with comment
`* SCRIPT CONTEXT — VALIDATE SIGNATURE consults txInfo via the V3 preamble.`
DON'T: declare only the fields you like in invented positions.

**CBL-11 — Real V3 fields bind via `FIELD-INDEX`.** DO (FC03:32-33):
`10 TX-SIGNATORY FIELD-INDEX SIGNATORIES PIC X(28) OCCURS 10 TIMES.`
(FC04:33, 36: `FIELD-INDEX INPUTS`, `FIELD-INDEX MINT`). DON'T: guessing a
V3 field by writing its ordinal as a bare `OCCURS` child — point the named
V3 field explicitly.

**CBL-12 — Qualified access with `OF`.** DO (LOCK:48-51):
`VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT`
(GRAMMAR §6 qualified-reference). DON'T: host-language paths —
`txInfo.signatories`, `TxInfo.Signatories`, `ctx.tx_info[i]`, `datum.beneficiary`
are Aiken/Pascal/Python/Haskell spellings and are rejected in review.

## 4. Conditionals and control flow

**CBL-13 — COBOL word relationals inside IF/ELSE/END-IF.** DO (FC03:64,
FC04:52): `IF WS-PRESENT IS LESS THAN THRESHOLD`, `IF WS-COUNT IS NOT EQUAL TO 1`;
locked omission guard (LOCK:47): `IF VESTING-DATUM IS NOT OMITTED`.
DON'T: C-family operators `==`, `!=`, `&&`, `||` or braces — they are foreign
syntax; prefer the word forms even though bare `<`/`=` parse (FC05:71).

**CBL-14 — EVALUATE on an identifier, always with WHEN OTHER.** DO (FC06:45-61):
`EVALUATE ACTION` / `WHEN "CLAIM" …` / `WHEN "REFUND" …` / `WHEN OTHER` / `REJECT BECAUSE "Invalid HTLC action"` / `END-EVALUATE.`
Unknown redeemer/datum shapes are policy failures, not omissions.
DON'T: a WHEN chain without WHEN OTHER, or `switch`/`match` expressions.
`EVALUATE TRUE` is grammar-legal (GRAMMAR §5) but unexercised by the
canonical set — flag it to review before using it in an artifact.

**CBL-15 — Sum-type datums: EVALUATE MATCHING … WHEN CONSTR n (binds).**
Document the Constr tags in the banner, declare the per-arm bind targets in
DATA DIVISION, dispatch by tag. DO (FC05:68-88):
`EVALUATE MATCHING VAULT-DATUM` / `WHEN CONSTR 0 (TL-OWNER-PK, TL-UNLOCK-TIME) …` / `WHEN OTHER` / `REJECT BECAUSE "datum shape not recognised"` / `END-EVALUATE.`
DON'T: Aiken-style `when datum is {…}` destructuring, or inventing
`MATCH …` / `case` syntax.

**CBL-16 — Bounded PERFORM for iteration; PERFORM paragraph for sub-checks.**
DO (FC03:52-61):
`PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 5 … END-PERFORM.` with
`ADD 1 TO WS-PRESENT` inside and `PERFORM CHECK-THRESHOLD.` after.
`EXIT PERFORM` leaves the innermost loop (LD-C5). DON'T: `while`/`for`
expressions, recursion, or unbounded loops — every loop bound must be a
declared literal or field (see CBL-25 on the missing list-length intrinsic).

## 5. Timing / deadline and signer checks

**CBL-17 — Signer checks are `VALIDATE SIGNATURE OF`.** Single-signer policy
DO (FC07:37): `VALIDATE SIGNATURE OF BENEFICIARY.`; locked qualified form DO
(LOCK:48-49): `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT`.
DON'T: `FUNCTION VERIFY-ED25519-SIGNATURE(...)` for "did this party sign the
tx" — that builtin is for raw payload signatures; and don't hand-roll a
membership scan where one VALIDATE applies. (Aggregates like N-of-M
thresholds are the exception: FC03's `CONTAINS` + counted `PERFORM` is the
canonical pattern.)

**CBL-18 — Deadlines are `PIC S9(18) COMP-5` (POSIX ms) checked with
`VALIDATE TIME-RANGE`.** Canonical DO (FC01:41, FC06:56):
`VALIDATE TIME-RANGE IS AFTER DEADLINE.`; locked qualified form DO
(LOCK:50-51): `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER DEADLINE OF VESTING-DATUM`
with the range typed in LINKAGE (LOCK:19): `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`
Name the typed range field `TIME-RANGE` as LOCK does — the verb binds it by
name. DON'T: ad-hoc comparisons against self-invented context field names
(TIME_VALIDATION_GUIDE:13-27 shows nested fields are the fragile path), and
don't shift units (ms) or use unsigned `9(18)` for time.

**CBL-19 — No wall clock exists.** The only time input is the transaction
validity range; there is no `CURRENT-TIME`/`NOW` intrinsic in the GRAMMAR §6
function catalogue. DON'T: invent `FUNCTION NOW`, "current slot", or
deadline-versus-now logic — express time policy only against the validity
range or datum fields, else record a capability gap (CBL-26).

## 6. Naming conventions

**CBL-20 — Contract and paragraph names.** `CONTRACT-ID` is uppercase,
hyphenated, traces to the source contract; for corpus artifacts derive it
from the unit id (e.g. `CU-012-VESTING` → `CONTRACT-ID. CU-012-VESTING.`).
Paragraphs are verb-noun: `VALIDATE-VESTING` (FC01:35), `CHECK-THRESHOLD`
(FC03:63), `CLAIM` (LOCK:46). DON'T: camelCase or lowercase ids
(`SimpleValidator` appears only in the historical V3 doc), or purpose-free
names (`MAIN.`, `RUN.`) — the canonical set never uses them.

**CBL-21 — `WS-` prefix for WORKING-STORAGE scratch.** DO (FC03:25-27):
`01 WS-COUNTERS.` / `05 WS-PRESENT PIC 9(2) VALUE 0.` / `05 WS-IDX PIC 9(2) VALUE 0.`
(TYPES:150-154 same convention). DON'T: undeclared temporaries or scratch
items hidden in LINKAGE — LINKAGE is the on-chain boundary only.

**CBL-22 — PIC conventions follow the exemplars, not the prose docs.**
Signer hashes and key hashes `PIC X(28)` (raw bytes: FC01:30, FC03:44,
LOCK:21), tx-id/digest bytes `PIC X(32)` (LOCK:36, FC06:39), times and
amounts `PIC S9(18) USAGE COMP-5` (FC03:45, FC04:39), fixed action words
`PIC X(10)` with `88`-level condition names (FC06:26-27):
`88 CLAIM VALUE IS "CLAIM".` DON'T: the hex-text `PIC X(56)` PKH convention
from TYPES:14-17 (no canonical example or LOCK uses it for datum fields),
floating point, `PIC 9(18)V` decimals, or renamed level words.

## 7. Comments, layout, scope

**CBL-23 — Column-7 `*` full-line comments, `*>` inline tails, banner
continuations.** DO (LOCK:12-13): `03 FILLER USAGE DATA. *> inputs`;
numbered policy steps as comments (FC04:49-70: `*    1. The authorising
UTxO must be among the spent inputs.`). DON'T: `//`, `#`, `--`, `/* */`,
docstrings, or blank-line-separated "paragraph prose" outside the comment
grammar.

**CBL-24 — Artifacts are single, self-contained files.** The campaign layout
ships exactly one `<UNIT-ID>.cabol` per unit (plan §6; A3 bans imports).
Keep all declarations inline; do not use `COPY`/copybooks in campaign
artifacts (LD-C7 sanctions copybooks in the language, but not here), no
pseudo-`import`, no embedded UPLC, no host-language code (A7).

## 8. Expressibility gaps of the locked surface

**CBL-25 — These constructs do NOT exist; never write them.** A translation
needing one records a gap (CBL-26) instead of inventing syntax (plan §3, A3):

- `PROGRAM-ID.` — the implemented keyword is `CONTRACT-ID` (v1.0 doc
  correction banner, lines 1-8; GRAMMAR §2). Dossier 06's `PROGRAM-ID`
  schematic is explicitly illustrative (dossier 06:81).
- `FILE SECTION` / `FD` — never built (v1.0 correction banner).
- `TRANSACTION SECTION` — removed (V3 §3); all context via LINKAGE (LD-C3).
- `REMARKS.` — not in GRAMMAR §2.
- Parameterized subroutines — `PERFORM <paragraph>` passes nothing; `CALL`
  invokes only the documented builtin spellings (LD-C4), e.g. FC06:48
  `CALL "sha256" USING PREIMAGE RETURNING WS-HASH`, FC05:70
  `CALL "tx-valid-from" RETURNING WS-NOW`. There is no user-defined
  FUNCTION/PROCEDURE definition, no type aliases (TYPES:3).
- List/occurs length intrinsic — the GRAMMAR §6 catalogue has `LENGTH-BYTES`
  but no list length; loops run to declared bounds (FC03:52-53,
  `OCCURS n TIMES`/`OCCURS DYNAMIC` is a declaration, not a runtime count).
  Dynamic-count signatory scans beyond `VALIDATE SIGNATURE` are a gap.
- `GO TO`, `GOBACK`, `STOP RUN`, `NEXT SENTENCE`, multiple `RETURNING`
  points — absent from GRAMMAR §5; only `EXIT PERFORM` exists (LD-C5).
- `STRING`/`UNSTRING`, `INSPECT … REPLACING`, pointer/reference semantics —
  `INSPECT` is tallying-only (GRAMMAR §5:145-147).
- Floating point / decimals — integers only; money is lovelace/token
  quantity in `S9(18) COMP-5`.
- Whole-record structural equality and arbitrary Data introspection beyond
  the shipped intrinsic catalogue and documented `CALL` spellings — treat as
  a gap, not a place to improvise.

**CBL-26 — Gap law.** If the source contract's policy cannot be expressed
with the constructs above, translate the expressible subset faithfully and
write the missing behavior into the unit's `LIMITATIONS.md` (per language,
explicit "none" when empty — A10), citing the CBL-25 bullet. Never invent
syntax, silently drop a policy branch, or strengthen a deadline/signer check
beyond the source (A2, honesty rule §9.4).

---

### Checks run for this section (2026-09-22)

- `shasum -a 256` on AUTH HTML and LOCK: both match plan §5 pins
  (`454ed2ab…`, `e04afa5e…`).
- `direnv exec . dune exec cabol -- parse examples/family/contracts/FC0*/cabol/ref.cabol`
  → exit 0 ×8 (canonical set parses on the current route).
- `direnv exec . dune exec cabol -- parse test/family/locked_fc01/family_vesting_claim.cabol`
  → exit 1, `Error: Unknown keyword '0'` at `10:36` (locked forms
  pending-route, A6).

---

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`lode/language-family/corpus-translation-2026-09-17/reviews/pilot-t17/REVIEW.md`,
verdict REVISE, all five blocking findings applied). Numbering continues
CBL-01..CBL-26; cite the new rules as CBL-27..CBL-30.

**CBL-27 — Pinned helper mappings (per helper, not per language).** The
boundary reading of a source time-fence helper is pinned BY THE HELPER, never
re-judged per cell or per language: the pilot proved this language can spell
both readings (`IS AFTER` vs `IS AT OR AFTER`), so "the rule made me" is never
a justification. Ground (T-17 F-1/F-2 and the thread-(a) adjudication,
`reviews/pilot-t17/REVIEW.md` §2 and §4a):

- vodka/cocktail `valid_after(t)` (sidan-lab/vodka **0.1.23**, the templates'
  aiken.lock pin) is **STRICT** on the effective lower bound F (closed `b`→`b`,
  open `b`→`b+1` ms): closed arm `b > t`, open arm `b >= t` ⇔ `b+1 > t`,
  non-finite → False — every finite arm reduces to `F > t`. Spell it
  **`IS AFTER`**. DO (CU-005 `.cabol:142-143`, r1 ACCEPT; CU-041 `.cabol:84-85`,
  the F-1 re-spell): `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER
  LOCK-UNTIL OF VESTING-DATUM.` DON'T: `IS AT OR AFTER` for this helper — that
  was CU-041's one-tick fail-open (closed lower bound `b == lock_until` accepts
  where the source rejects), the pilot's only true cross-language semantic
  contradiction. `valid_before(t)` is the mirror image on the effective upper
  bound: `< t`.
- opshin `contains(make_from(d), r)` is **INCLUSIVE** — the whole validity
  range at or after `d`, `F >= d`. Spell the `>=` family: **`IS AT OR
  AFTER`** (CU-112 `.cabol:81-82`, r1 ACCEPT). Preserve the helper difference:
  the same datum deadline takes `IS AFTER` under vodka and `IS AT OR AFTER`
  under opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005 precedents, and the pinned corpus's own
off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)").

**CBL-28 — Posture ladder for inexpressible legs.** When a source policy leg
cannot be expressed on this surface, take the highest rung of the ladder and
record the choice: (a) **expressible-subset faithful translation** — the
default; (b) **fail-closed** — `REJECT BECAUSE "…"` (CBL-07) or a tightened
`VALIDATE`/`VALIDATE SIGNATURE` — when the leg cannot be expressed and
accepting would authorize unverified state transitions; (c) **documented
fail-open** ONLY when the source's own leg is a no-op-ish accept this surface
cannot constrain (the CU-084 pascard bare-accept case). When the whole policy
is inexpressible, reject-all is a permitted posture (the CU-017 adabasic
shape). Every LIMITATIONS language section must state the net acceptance
relation against the source — weaker / stronger / "neither weaker nor
stronger" — the exact sentence round-1 review forced into CU-017's cardalog
section in place of a false "fail-closed" claim (pilot-t17 §5; unit
`LIMITATIONS.md`, "Net acceptance relation (review round 1, F-2/C3)").
DON'T: leave a leg's direction implicit, or claim fail-closed without the net
relation sentence.

**CBL-29 — Row-subject selection rule for contract-free rows.** When the
pinned source defines no on-chain validator (off-chain tx builders, native
scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain
wallet-signature leg — disclose the subject choice in the artifact banner and
LIMITATIONS together with the dropped alternative, and keep the choice
consistent across the unit's languages (the controller reconciles per unit).
Recorded near-miss: CU-032, where three languages rendered the MultiSigWallet
`Timelock.MOf` m-of-n policy and two the single-owner wallet leg — each cell
individually disclosed, but the unit told two policy stories (pilot-t17 §4b,
thread (b)).

**CBL-30 — Campaign conventions (reviewer tokens, lane ids, parameter
relocation).** (1) The provenance header's reviewer token is written
`queued` by lanes and filled ONLY by the controller, per A11/A12, after
ACCEPT (pilot census S-7: 49/50 accepted artifacts correctly carried
`queued`; never self-fill). (2) Lane ids are unit-based,
`wave-<unit-slug>-cabol`, matching coverage.jsonl; the pilot's CC-row-based
`pilot-cc-NNNN-cabol` header ids are retired (S-9). (3) A source validator
parameter with no locked construct relocates to the decoded datum by default —
disclosed in the banner and LIMITATIONS as an instance/trust-model change
(parameter selection moves to output-datum configuration). Where datum
relocation would change the policy, the disclosed-placeholder alternative is
the `TO_BE_FILLED_BY_COMPILER` + `VALUE SPACES` spelling: DO (CU-084
`.cabol:50`, r2-verified) `05 WS-COUPLED-POLICY-ID PIC X(28) VALUE SPACES.`
with the banner note that the compiler rejects a VALUE literal narrower than
the PIC width, so SPACES defers initialization to deployment. DON'T:
fabricate a source value, or leave the parameter undeclared.


## cardalog

# STYLE-GUIDE — CardaLog (`.clog`) idiomatic translation rules

Campaign: `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`
T-06 (per plan §2.1, §3, §8 checklist A3/A4). Distilled from:

- the byte-locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
  (sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
  recomputed this session; matches `test/family/locked_fc01/manifest.json:21`);
- the Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sections `fc01-cardalog`, `cardalog` LD-D1–LD-D4, `coverage`);
- the canonical FC00–FC07 examples `examples/family/contracts/FC0*/cardalog/*.clog`;
- dossier `lode/language-family/dossier/09-CARDALOG-LANGUAGE-PLAN.md` (design
  context only — its "working syntax" sections are NOT locked surface);
- route evidence `lode/language-family/corpus-translation-2026-09-17/HARNESS.md`.

Cite rules as `CLG-nn` in work orders and reviews.

## Read first — two surface strata (plan §2.2)

1. **Locked target style — author to this.** The forms of the byte-locked fixture,
   plus authority-sanctioned supplemental forms (LD-D3 directive declarations,
   LD-D4 `pkh/1` constants, `traversal_bound/2`). (Historical note,
   2026-11-03, lane 48: the next sentence is kept as written — it records
   the 2026-09-22 baseline. The locked route has since landed: today's
   `cardalog check <file>` speaks the locked surface and ACCEPTS the
   locked fixture (route `locked-surface`, exit 0; verified against the
   byte-locked `family_vesting_claim.clog`). Nothing below is rewritten.)
   Today's
   `dune exec cardalog -- check <file>` route still speaks the pre-lock surface and
   rejects the locked fixture (HARNESS.md baseline 2026-09-22: exit 1 with
   `CLOG-LC2-E-PARSE: <path>:1:33-1:33: invalid character '['`). `parse` is not a
   cardalog subcommand (exits 1 with `unknown command "parse"` usage error, not a
   diagnostic). An artifact using locked forms that the route rejects is
   `accepted-pending-route` (checklist A6) — never downgrade it to the old surface
   to satisfy today's route. (Correction record: Qwen round-2 review R2-F1,
   2026-09-22 — this item originally recorded the nonexistent `parse` route.)
2. **Pre-lock exemplars — idiom only.** The FC00–FC07 `cardalog/` files use older
   "m8-narrowing" (`:- context(Ctx).` + `script/2`, `datum/2`, …) and typed-residual
   styles pending migration; the authority records "No current CardaLog fixture uses
   the complete locked module and nested-head form" (authority §coverage). Cite them
   for layout, literal discipline, dispatch, and naming — **not** for entry/boundary
   spelling.

## Rules

### CLG-01 — Header: percent comments only; campaign provenance block first

**DO** comment with `%` to end of line, one `%` line per comment (every canonical
source does). Start the file with a `%` provenance block per checklist A1 (unit id,
corpus row id, upstream repo + pinned commit + path, source sha256, license,
campaign base commit, translation date, author lane id, reviewer id, script purpose).
Model the technical part of the header on
`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:1-3`:

```prolog
% FC05 vault — one Constr claim/cancel Horn program (marker: selected_claim/selected_cancel).
% Redeemer: Constr 0 [] Claim, Constr 1 [] Cancel. Spending Just-datum:
% Constr 0 [beneficiary bytes, custodian bytes, deadline int, minimum int].
```

and the single explanatory comment on
`test/family/locked_fc01/family_vesting_claim.clog:9`
(`% The head exposes the complete outer V3 path used by this validator.`).
**DON'T** use `/* … */`, `#`, or q-style slash comments: the only comment form in
the CardaLog surface is the percent comment (authority §cardalog: "lowercase
predicates and atoms, uppercase variables, comma conjunction, `:-` rules and
directives, periods, percent comments, and compound terms"). A foreign marker is
not a style nuance but a surface-legality violation (rubric 2).

### CLG-02 — File skeleton: locked directive order, one module per file

**DO** open with the locked fixture's directive skeleton
(`test/family/locked_fc01/family_vesting_claim.clog:1-7`):

```prolog
:- module(family_vesting_claim, [claim/1]).
:- use_module(cardano_plutus_v3).
:- use_module(vesting_datum_v1).

:- plutus(v3).
:- export_validator(claim/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).
```

`module/2` first (name = the unit's lowercase snake identifier), then the
schema/relations module `cardano_plutus_v3`, then the contract's datum module,
then `plutus(v3)`, the entry export, and any traversal bounds.
**DON'T** drop or invent directives: no `:- import/1`, `:- include/1`, `:- uses/1`,
`:- purpose/1`, no host-language `import` lines (A7), and no second module in one
file — the module name is a locked piece of evidence (authority: "Their public
spellings, declaration order where grammatical, module names … are locked").

### CLG-03 — Entry point: `export_validator/1` plus a schema-checked clause head; purpose lives in the head

**DO** select the on-chain entry with `:- export_validator(claim/1).` (fixture:6)
and state the spending purpose structurally in the clause head via the imported
schema constructors `spending_script(_TxOutRef, just(...))` (fixture:14-15). The
entry is one predicate of one ground V3 context argument, `semidet`: a solution
accepts, no solution rejects (LD-D1). A non-Spending purpose or a `Nothing` datum
fails the head match — "ordinary clause failure", which *is* the rejection path.
**DON'T** invent purpose declarations (`:- purpose(spending).`) or dossier-draft
validator headers (`validator spend_vault(D : vault_datum, …) succeeds_with Proof :-`,
dossier 09 §13) — that syntax is not locked. Don't rely on naming either: "Entry
selection remains independent of the atom `claim`" (authority CardaLog boundary
gate) — only `export_validator/1` makes an entry; the name is free but should
describe the policy.

### CLG-04 — Datum and script-context access: deep patterns in the clause head, nothing else

**DO** expose the exact context path the policy uses as nested compound terms in
the head, bound by the imported schema module (fixture:10-17):

```prolog
claim(
    script_context(
        TxInfo,
        _Redeemer,
        spending_script(_TxOutRef,
                        just(vesting_datum(Beneficiary, Deadline)))
    )
) :-
```

The schemas check tags/arities (context 0/3, Spending 1/2, Just 0/1, vesting datum
0/2, TxInfo 0/16) and the datum fields bind directly as variables. The pre-lock
example shows the same idea in its older spelling:
`datum(D, gift_datum(Beneficiary))` (`examples/family/contracts/FC07-gift-simple/cardalog/port.clog:6`).
**DON'T** invent accessors — there is no `field/3`, `datum_field/3`, `D.beneficiary`,
or positional `nth0/3` decode anywhere in the locked surface; and don't treat an
ignored position as unchecked: the fixture's `_TxOutRef` "ignored output reference"
is checked completely by the schema (LD-D1).

### CLG-05 — Ignored positions: named underscore variables, never rebound

**DO** write semantically named ignores exactly like the fixture: `_Redeemer`,
`_TxOutRef` (fixture:13-14). LD-D1: "named variables whose singleton warnings are
suppressed… None of these forms bypasses validation of its enclosing schema."
**DON'T** reuse a `_Foo` name to mean "anonymous again" — repetition *shares* the
variable under Prolog semantics (LD-D1); bare `_` is fresh each occurrence but is
less self-documenting; and never bind policy-bearing data to an underscore.

### CLG-06 — Signer check: imported relations, membership by unification

**DO** use the imported checked relation (fixture:18):

```prolog
    tx_signer(TxInfo, Beneficiary),
```

"Relations imported from `cardano_plutus_v3`, including `tx_signer/2` and
`tx_validity_start/2`, already carry checked signatures, modes, and determinism in
that module. A contract does not repeat them" (LD-D3). The pre-lock example states
the same membership idea as `signatories(Tx, Signers), member(Beneficiary, Signers)`
(`examples/family/contracts/FC01-vesting/cardalog/claim.clog:8`); on the locked
surface the imported relation is the spelling.
**DON'T** re-declare imported relations locally, scan TxInfo positions by hand, or
accept an atom/label as a signer without the relation call (see CLG-10).

### CLG-07 — Timing and deadlines: validity relations plus one comparison, after grounding

**DO** read the validity bound through the imported relation and compare once,
with both sides ground (fixture:19-20):

```prolog
    tx_validity_start(TxInfo, From),
    From >= Deadline.
```

Numeric policy bounds compare the same way: `tx_validity_lower(Lower), Lower >= 2000`
(`examples/family/contracts/FC06-htlc-hashlock/cardalog/refund.clog:12`); strict
"after the deadline" is a distinct checked view:
`tx_validity_strict_after(Deadline)` (`examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:24`).
**DON'T** invent clock reads (`now/1`, `current_time/1`, `deadline_passed/1` do not
exist — time comes only from the transaction's validity fields), and don't order
comparisons before their variables are ground: "arithmetic before variables are
ground" is a tested located checker error (authority CardaLog boundary gate).
Only `tx_validity_start/2` is attested on the locked surface; other validity views
are pre-lock spellings — see CLG-15.

### CLG-08 — Conditionals and control flow: one clause per case; tag facts for redeemer dispatch

**DO** branch with alternative clauses and tag facts
(`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`):

```prolog
claim_tag(0).
cancel_tag(1).

selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).
selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).
```

then one policy clause per action (`fc05_claim/2`, `fc05_cancel/1`, dispatch.clog:22-23).
Alternative clauses are ordinary Prolog; a failing clause lets the next try (LD-D1).
**DON'T** use Prolog if-then-else `->`, disjunction `;`, cut `!`, `once/1`,
`findall/3`, or `forall/2`: the locked surface's ordinary Prolog form list is
"`module/2`, `use_module/1`, predicate indicators, directives, compound terms,
underscore-prefixed ignored variables, a clause, conjunction, and the final period"
(authority §fc01-cardalog), CardaLog is "a bounded typed policy Horn subset of
Prolog. Do not claim unrestricted Prolog or general SLD search" (LD-D1), and the
dossier v1 non-goals exclude cut outright (dossier 09 §4). None of these forms is
attested in any canonical `.clog` source (repo-wide grep, this session).

### CLG-09 — Multi-leg policies: dispatch clauses for tag-only redeemers, separate programs for payload-bearing redeemers

**DO** follow the family's recorded rule of thumb
(`examples/family/contracts/FC06-htlc-hashlock/cardalog/refund.clog:2-4`):

```prolog
% Mirrors the FC01 family pattern: claim and refund are separate residual
% programs, not redeemer-dispatched branches, because the claim leg reads
% the redeemer as preimage bytes.
```

Dispatch clauses (CLG-08) when the redeemer is only a constructor tag; separate
programs when a leg must pattern-match redeemer payload. The locked fixture
ignores the redeemer (`_Redeemer`) — a redeemer-pattern head is not attested on
the locked surface yet (CLG-15).
**DON'T** squeeze both legs into one clause with extra mode arguments, or drop a
leg: every purpose/branch of the source must appear (checklist A2/A9).

### CLG-10 — Facts: exact hex literals; `pkh/1` for key constants; no placeholder atoms

**DO** state policy constants as exact-length hex string facts, one per clause, as
`examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog:8-10` does
(comment, :2: "Exact 56-hex PaymentKeyHash literals (28 bytes); no teaching
a1/a2/a3 atoms"):

```prolog
authorized_signer("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3").
```

and 64-hex TxIds with their index
(`examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3`,
quoted in full):

```prolog
authority_spent("1111111111111111111111111111111111111111111111111111111111111111", 0).
```

On the locked surface, a payment-key constant
takes the typed constructor in a typed predicate position (FAM-2, LD-D4):

```prolog
beneficiary(
  pkh('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3')
).
```

**DON'T** use free or placeholder atoms as identities: `beneficiary(ben).`
(`examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog:8`) and
`custodian(cust).` are teaching simplifications — FAM-2 rejects "a free atom used
as a payment key hash". And never unify where you mean to call: LD-D4's explicit
wrong example is `allow(Tx, Key) :- Key = beneficiary, tx_signer(Tx, Key).` — "it
unifies `Key` with the atom `beneficiary`. It does not call `beneficiary/1`."

### CLG-11 — Aggregates: functional `count/2` and `sum/3`, bounded and compared to policy

**DO** count or sum over a finite helper relation, then compare to the policy
bound (`examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog:13`):

```prolog
threshold_met(Count) :- count(present(_), Count), 2 <= Count.
```

and (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:22`):
`…, sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum, …`.
**Caveat:** `count/2`/`sum/3` are attested only on the pre-lock example surface;
the locked fixture itself demonstrates no aggregate form — an aggregate-bearing
artifact notes its pending-route status in `LIMITATIONS.md` (A6).
**DON'T** write the dossier draft forms — `Count = count { Signer | … }`
comprehensions, `value_sum{}`, `min/max`, `all/any`, `collect_set/collect_bag`,
`set<payment_key_hash, max 16>`, `bag relation … max 64` (dossier 09 §8, §10).
They are design working syntax, not locked surface — a needed-but-missing
aggregate is a capability gap (CLG-15), and any enumeration needs an explicit
bound (LD-D3 rejects "an enumeration without an explicit bound").

### CLG-12 — Modes and determinism of user-defined relations: Prolog-shaped directives, never Mercury

**DO** declare local helper relations with the authority-sanctioned directive
forms (LD-D3):

```prolog
:- predicate(tx_signer_candidate/2).
:- argument(tx_signer_candidate/2, 1, tx_info, in).
:- argument(tx_signer_candidate/2, 2, payment_key_hash, out).
:- determinism(tx_signer_candidate/2, nondet).
```

Signer tests are `in`/`semidet`; enumerators are `out`/finite `nondet` with a
bound. Imported relations and the exported entry need no local repetition (LD-D3).
**DON'T** import Mercury declaration syntax — `pred tx_signatory(payment_key_hash::out)
is nondet.` lines (as in `examples/family/contracts/FC02-hello-owner/cardalog/port.clog:2-5`
and FC03/FC05/FC06) are pre-lock spelling; LD-D3: "Use Prolog-shaped directives.
Do not import Mercury declaration syntax", and invariant 4 requires "that no
Mercury declaration grammar remains". No canonical `.clog` uses the directive
forms yet (repo grep) — they are authority-sanctioned supplemental forms, not
fixture-attested; note that in `LIMITATIONS.md` when used.

### CLG-13 — Traversal bounds: declare them; a numeric bound is policy, not tuning

**DO** declare the bound a rule's enumeration walks, as the fixture does
(fixture:7): `:- traversal_bound(tx_signer/2, signatories_of(1)).` — the structural
"signer bound ends at the signatory collection in argument 1 and does not cap its
length" (LD-D1). The plan prints the resolved bound; unknown, duplicate, unused,
or contradictory bounds are located errors (LD-D2).
**DON'T** add numeric caps as optimization hints: "A numeric bound is a
source-visible policy maximum, not an optimization hint. Lists above it fail
closed before relation evaluation" (LD-D1); and don't write the dossier draft
closure forms `within 8` / `closure role_reachable max_depth 8 over delegates/2`
(dossier 09 §11) — general recursion and closure operators do not exist yet (CLG-15).

### CLG-14 — Naming: Prolog conventions, policy-descriptive, no name-driven semantics

**DO** use lowercase predicates, atoms, and module names in snake_case
(`family_vesting_claim`, `tx_validity_start/2`, `fc05_claim/2`,
`selected_claim/1`, `threshold_met/1`, `authorized_signer/1` — fixture:1-7,
FC03:3-13, FC05 dispatch:12-23), uppercase variables carrying meaning
(`Beneficiary`, `Deadline`, `TxInfo`), and `name/arity` predicate indicators in
exports and directives. Name predicates after the policy they express, prefixing
the unit when it clarifies (`fc05_claim`, `fc06_refund`).
**DON'T** CamelCase predicates, use uppercase atoms, or let any name carry
semantics: "Entry selection remains independent of the atom `claim`" (authority
CardaLog boundary gate) and "Prolog compound terms do not gain global wire
meaning from their functor names" (authority §fc01-cardalog) — meaning comes only
from `export_validator/1`, the resolved schema imports, and the checker.

### CLG-15 — Expressibility gaps of the locked surface: record them, never invent syntax

A translation that needs any construct below records the exact missing construct
in the unit's `LIMITATIONS.md` (plan §3, A2, A10) and translates the expressible
subset faithfully. None of these appears in the locked fixture, the canonical
FC00–FC07 sources (repo-wide grep, this session), or — where noted — is explicitly
excluded by the authority/dossier:

| Missing construct | Status / evidence |
|---|---|
| cut `!` | excluded (dossier 09 §4); unattested in canonical sources |
| if-then-else `->`, disjunction `;`, `once/1`, `findall/3`, `forall/2`, `bagof/3`, `setof/3` | outside the locked ordinary-Prolog form list (authority §fc01-cardalog); unattested |
| negation `not/1`, `\+` | unattested on locked surface; stratified negation is dossier §9 design only |
| `assert/1`, `retract/1`, dynamic predicates, meta-call `call/1`, `=..`, cyclic terms | excluded (dossier 09 §4) |
| unrestricted recursion; closure forms `within 8`, `closure … max_depth` | dossier §11 draft; only `traversal_bound/2` exists (LD-D1/LD-D2) |
| inline schema declarations: `data x = x{…} deriving plutus_data.`, `set<T, max N>`, `bag<T, max N>`, `range<a,b>` | dossier §6 draft; datum schemas come only from imported datum modules (fixture:3) |
| dossier validator headers `validator name(D : T, …) succeeds_with Proof :-`; proof/witness terms | dossier §12–§13 draft; the entry is `export_validator/1` + clause head |
| aggregates beyond `count/2`, `sum/3` (`value_sum`, `min/max`, `all/any`, `collect_set/bag`, comprehension form) | dossier §10 draft; `count/2`/`sum/3` attested only pre-lock (FC03:13, FC05 dispatch:22) |
| `sha256_eq/2` (hashlock preimage check) | pre-lock FC06 surface only (`examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog:12,23`) → pending-route; note in `LIMITATIONS.md` |
| redeemer-pattern clause heads (policy-bearing redeemer) | locked fixture ignores the redeemer (`_Redeemer`, fixture:13); only tag-dispatch over pre-lock relations is attested (FC05/FC06 dispatch) |
| product schema modules (`cardano_plutus_v3`, per-contract `*_datum_v1`) | named as locked-surface imports but not yet resolvable product libraries at the campaign base commit (plan §2.2; authority Definition-of-done: schema modules "compile as products rather than test-only host fixtures") → A6 `accepted-pending-route` applies |

Never introduce syntax to close a gap — not Prolog extras, not another family
language's spelling (PasCard `PaymentKeyHash('…')`, BASIC `DIM … AS …`, COBOL
`PIC … USAGE PAYMENT-KEY-HASH`, q `[`…`]` application are all foreign and
rejected at located spans), and not a dossier draft form. If the gap is
disqualifying, the unit's disposition record says so (plan §3, §4.4).

---

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`reviews/pilot-t17/REVIEW.md`, verdict REVISE, all five blocking findings
applied). Numbering continues CLG-01..CLG-15.

### CLG-16 — Pinned helper mappings (per helper, not per language)

The boundary reading of a source time-fence helper is pinned BY THE HELPER,
never re-judged per cell or per language: this surface can spell both readings
(`From > …` vs `From >= …`, plus the distinct strict view), so the source
helper decides. Ground (T-17 F-1/F-2 and the thread-(a) adjudication,
`reviews/pilot-t17/REVIEW.md` §2 and §4a):

- vodka/cocktail `valid_after(t)` (sidan-lab/vodka **0.1.23**, the templates'
  aiken.lock pin) is **STRICT** on the effective lower bound F (`tx_validity_start/2`
  yields the closed lower bound `t`, LD-D1; open bounds normalize to `t + 1` ms):
  closed arm `b > t`, open arm `b >= t` ⇔ `b+1 > t`, non-finite → False — every
  finite arm reduces to `F > t`. Spell it **`tx_validity_strict_after/1`
  (pending-route, pre-lock attested FC06 `dispatch.clog:24`) or `From > …`
  over `tx_validity_start/2`**. DO (CU-041 `.clog:92-93`, r1/r2 ACCEPT):
  `tx_validity_start(TxInfo, From),` / `From > LockUntil.` DON'T: `>=` for
  this helper — one tick fail-open on the closed-bound class. `valid_before(t)`
  is the mirror image on the effective upper bound: `< t`.
- opshin `contains(make_from(d), r)` is **INCLUSIVE** — the whole validity
  range at or after `d`, `F >= d`. Spell the `>=` family: **`From >= Deadline`
  over `tx_validity_start/2`** (CU-112 `.clog:92-93`, r1 ACCEPT). Preserve the
  helper difference: the same datum deadline takes `>` (or the strict view)
  under vodka and `>=` under opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005/CU-041 strict precedents, and the pinned
corpus's own off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)").

### CLG-17 — Posture ladder for inexpressible legs

When a source policy leg cannot be expressed on this surface, take the highest
rung of the ladder and record the choice: (a) **expressible-subset faithful
translation** — the default, as guarded clauses; (b) **fail-closed** — a
clause head no admissible context matches (ordinary clause failure *is* the
rejection path, CLG-03/LD-D1) — when the leg cannot be expressed and accepting
would authorize unverified state transitions; (c) **documented fail-open**
ONLY when the source's own leg is a no-op-ish accept this surface cannot
constrain (the CU-084 pascard bare-accept case). When the whole policy is
inexpressible, reject-all and no-export are permitted postures: reject-all as
the entry relation with a tag-fact ladder and no satisfying clause (the
CU-017 cardalog RecipientDeposit leg: tag fact kept, no clause selects it);
no-export as omitting `:- export_validator/1.`. Every LIMITATIONS language
section must state the net acceptance relation against the source — weaker /
stronger / "neither weaker nor stronger" — this language's CU-017 entry is the
pilot's model sentence ("Net acceptance relation (review round 1, F-2/C3):
neither weaker nor stronger than the source — not 'fail-closed' as the prior
text claimed"), forced in by round-1 review after a false fail-closed claim
(pilot-t17 §5). DON'T: leave a leg's direction implicit, or claim fail-closed
without the net relation sentence.

### CLG-18 — Row-subject selection rule for contract-free rows

When the pinned source defines no on-chain validator (off-chain tx builders,
native scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain wallet-signature
leg — disclose the subject choice in the `%` provenance block and LIMITATIONS
together with the dropped alternative, and keep the choice consistent across
the unit's languages (the controller reconciles per unit). Recorded near-miss:
CU-032, where this language rendered the MultiSigWallet `Timelock.MOf`
m-of-n policy while two sibling languages rendered the single-owner wallet
leg — individually disclosed, but the unit told two policy stories (pilot-t17
§4b, thread (b)).

### CLG-19 — Campaign conventions (reviewer tokens, lane ids, parameter relocation)

1. The provenance block's reviewer field is written `queued` by lanes and
   filled ONLY by the controller, per A11/A12, after ACCEPT (pilot census
   S-7: 49/50 accepted artifacts correctly carried `queued`; never self-fill).
2. Lane ids are unit-based, `wave-<unit-slug>-cardalog`, matching
   coverage.jsonl; the pilot's CC-row-based `pilot-cc-NNNN-cardalog` header
   ids are retired (S-9).
3. A source validator parameter with no locked construct relocates to the
   decoded datum by default — the clause-head schema pattern gains the field,
   disclosed in the provenance block and LIMITATIONS as an
   instance/trust-model change (parameter selection moves to output-datum
   configuration). Where datum relocation would change the policy, the
   disclosed-placeholder alternative is the clauseless deployment fact: DO
   (CU-019 cardalog) extend the deployment relation `factory_owner/1` (CLG-10
   constant-fact pattern) with the header noting values are fixed at
   deployment and no hex literal is fabricated. DON'T: invent a `pkh/1`
   literal for an unknown parameter, or leave the parameter an unbound free
   atom.


## karda

# Style guide — Karda (`.karda`, CLI `karda`)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` T-06.
Exemplars: locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
(sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`,
verified 2026-09-22), the FC00–FC07 `karda/` examples, dossier
`10-KARDA-LANGUAGE-PLAN.md`, and the Phase 8 authority
`PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab…f9bf4`, §"Karda actions",
LD-K1/K2/K3). Rule IDs `KRD-nn` are citable from work orders and reviews.
Code spans below use doubled backticks wherever the quoted Karda source itself
contains a backtick.

**Two surface layers (read first).** The locked surface is q/K-shaped: slash
comments, ``name:expr`` bindings, bracket application, symbol-key lookup,
``require["msg";cond]``, and the ``spendingValidator``/``exportValidator``
combinator pair (fixture lines 1–16). The FC00–FC07 examples are **pre-lock**
artifacts on the older plan-shaped route — percent comments, ``plutus: v3``
preambles, ``on Tag:`` dispatch (authority lines 1040–1041: "Current Karda
examples use the older plan-shaped route and percent comments"). Artifacts
target the **locked** surface; where the current route rejects a locked form,
use `accepted-pending-route` (checklist A6) — never rewrite the artifact into
pre-lock spelling to please the route (HARNESS.md §Surface-baseline caveat).

*Historical (lane 90 r19, 2026-11-22): the older plan-shaped route is retired — every non-locked source refuses located `KARD-SURFACE-RETIRED` and writes no artifact; only the locked surface above compiles.*

## Rules

**KRD-01 — One layer per artifact.** DO: model the whole file on the locked
fixture's shape (comment, ``imports:``, policy lambda, combinator, export —
``test/family/locked_fc01/family_vesting_claim.karda:1-16``). DON'T: mix
layers — e.g. a locked combinator plus a pre-lock ``plutus: v3`` /
``ctx: ScriptContext`` preamble
(``examples/family/contracts/FC07-gift-simple/karda/port.karda:2-6``), or
percent-comment headers on a locked-surface body. Cite the chosen layer in the
artifact header.

**KRD-02 — Comments and header provenance.** DO: write the A1 provenance block
(unit id, corpus row, repo+commit+path, source sha256, license, base commit,
date, lane, reviewer, purpose) as q slash comments, one ``/`` per line, exactly
like the fixture's ``/ Pure business logic receives checked TxInfo and
VestingDatum values.`` (``family_vesting_claim.karda:1``). Slash starts a
comment at line start or after whitespace; ``// text`` after whitespace stays a
comment; an attached slash as in ``+/amounts`` is the iterator, not a comment;
a trailing comment slash needs whitespace on its left (authority lines
983–985 and 437–438). DON'T: ``% FC01 vesting claim — …`` percent headers
(``examples/family/contracts/FC01-vesting/karda/claim.karda:1``) — "Karda
applies q slash-comment rules and does not treat percent as a comment"
(authority line 1208).

**KRD-03 — Validator skeleton: four locked parts.** DO: (1) import the adapter
and datum module: ``imports:`PlutusV3`VestingDatumV1;`` (fixture:2); (2) a
named pure policy lambda: ``claimLogic:{[tx;datum] …  1b`` then `` };``
(fixture:3-7); (3) apply the combinator, which "fixes purpose, raw ABI, datum
presence, and datum type" (fixture comment, line 9):
``compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; claimLogic];``
(fixture:10-13); (4) register the entry explicitly:
``PlutusV3.exportValidator[`compiledValidator;compiledValidator];``
(fixture:16). Spending purpose is stated by the *call site* of
``spendingValidator``, not by a keyword (LD-K3, authority lines 893–902).
DON'T: the pre-lock boundary shape ``s: Spending $ ctx`script`` /
``d: GiftDatum $ s`datum``
(``examples/family/contracts/FC07-gift-simple/karda/port.karda:6-7``) — that
narrowing is retired plan-route vocabulary, not the locked entry form.

**KRD-04 — Policy purity.** DO: let the policy touch only checked values —
``[tx;datum]`` of type ``[TxInfo; VestingDatum] -> Bool``, verified by the
checker from the combinator application (LD-K3: "``claimLogic`` has no raw
boundary operations", authority lines 896–898). Context decoding,
required-Just datum handling, and Boolean-to-Unit conversion belong to the
imported combinator. DON'T: hand-decode inside the policy body — ``cast``,
``constrTag``, ``unwrapJust`` are *library* code in the published PlutusV3
adapter (authority lines 908–927), never artifact code; and never write a
policy whose result is a vector or non-Boolean — "The adapter statically
rejects a policy function with a non-Boolean result" (authority lines
939–940).

**KRD-05 — Entry selection is explicit and name-blind.** DO: select exactly one
entry via the two-argument registration
``exportValidator[`compiledValidator;compiledValidator]`` (fixture:16).
DON'T: rely on the binding spelling — "No entry is selected from the spelling
``compiledValidator``, and there is no contract-wide schema dictionary"
(authority lines 441–443); renaming bindings is semantics-free only when the
registration is updated (authority lines 900–902).

**KRD-06 — Datum/context access: symbol-key lookup with explicit depth.** DO:
single key bracketless, parenthesized when left of an infix operator:
``require["unauthorized";(datum`beneficiary) in tx`signatories];``
(fixture:4); nested paths by index-at-depth: ``tx[`validity;`from]``
(fixture:5) — a documented checked view returning the effective *finite*
lower validity bound (authority lines 977–981). DON'T: read
``tx`validity`from`` as a nested lookup — under the locked surface it
"selects the two top-level keys in the symbol vector `` `validity`from ``; it
is not a nested lookup" (authority lines 432–434); don't use dot paths —
``datum.beneficiary`` "denotes a namespace path rather than a field on a
local value" (authority lines 435–437); don't guess keys — "Unknown keys fail
checking; there is no fallback to a global name" (authority line 969).

**KRD-07 — Control flow is guard-clause ``require``, not branching.** DO:
sequence independent conditions as separate ``require["msg";cond];``
statements with *distinct* messages, then end the lambda with the Boolean atom
``1b`` (fixture:4-6). ``require`` "accepts one scalar Boolean, aborts on
false, preserves statement order, and returns ledger Unit on true"; ``0b``
rejects, ``1b`` becomes the V3 Unit success (authority lines 936–940). DON'T:
invent imperative branching (``if/then/else``, the ``validator … { … }`` block
form of dossier ``10-KARDA-LANGUAGE-PLAN.md:456-463`` — that §11 form is
design material, not locked surface); don't hand a vector to ``require``.

**KRD-08 — Boolean vectors need an explicit reduction.** DO: reduce masks with
K reductions — ``amounts:outputs[`lovelace];`` ``total:+/amounts;``
``allPositive:&/0<amounts;`` (authority lines 878–880, LD-K1 supplemental
fragment) and the canonical threshold: ``flags: int' signed`` /
``count: +/ flags`` / ``enough: count >= 2``
(``examples/family/contracts/FC03-multisig-threshold/karda/port.karda:30-32``).
DON'T: pass a mask to ``require`` without ``+/``/``&/``, or bare truthiness —
a Boolean vector is not a scalar Boolean (KRD-07).

**KRD-09 — Timing/deadline idiom.** DO: read the agreement's deadline from the
datum and compare PosixTime to PosixTime —
``require["too early";tx[`validity;`from]>=datum`deadline];`` (fixture:5);
for a refunded-after deadline keep the source's comparison direction (`>`
strictly after: ``ctx`tx`validity`from > d`deadline`` in
``examples/family/contracts/FC06-htlc-hashlock/karda/port.karda:19``,
pre-lock route). ``tx[`validity;`from]`` maps closed ``t``→``t``, open
``t``→``t+1`` ms, and rejects infinite/malformed bounds on access (authority
lines 977–981). A validity floor that is itself policy may be a literal
(``tx`validity`from >= 1000`` in
``examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda:19``).
DON'T: hardcode an agreement-carried deadline — "The deadline is read from the
datum, never written into the source, so one artifact serves every agreement"
(``FC06-htlc-hashlock/karda/refund.karda:8-9``); don't compare across units —
"Lovelace and PosixTime are units rather than widths … Two projections of
different units still do not compare"
(``FC01-vesting/karda/claim.karda:13-14``).

**KRD-10 — Signer checks.** DO: single signer by plain membership —
``(datum`beneficiary) in tx`signatories`` (fixture:4); membership "traverses
the complete decoded signatory list with its runtime length and no numeric
cap. Every element is validated before the membership result is used"
(authority lines 969–971), so a malformed later signer still rejects
(authority line 1216). N-of-M thresholds use the KRD-08 count idiom over an
authorized vector (``FC03-.../karda/port.karda:28-32``). DON'T: state "no
condition" by surrogate threshold — "a comparison over live context data (a
0-of-1 threshold count) says 'no condition' only by surrogate — it teaches a
threshold where the policy states none"
(``FC00-always-accept/karda/port.karda:13-14``).

**KRD-11 — Naming.** DO: lowerCamelCase for functions and entries —
``claimLogic``, ``compiledValidator`` (fixture:3,10), ``unwrapJust``,
``spendingValidatorApply`` (authority lines 908, 915); short lowercase
per-leg bindings for boolean legs (``signed``, ``unlocked``, ``enough`` —
fixture:4-5, ``FC03-.../karda/port.karda:29-32``; snake_case legs like
``signer_ok`` are attested on the current route,
``FC02-hello-owner/karda/port.karda:15``). DON'T: capitalize values to look
like types — "``PubKeyHash`` is the PlutusV3 name for the family's exact
28-byte payment-key hash type … **Capitalization alone never creates a
type**" (authority lines 956–958).

**KRD-12 — Literals and identities.** DO: use ``1b``/``0b`` Boolean atoms
(fixture:6) and arbitrary-precision integer literals (fixture header comment,
lines 13–14). DON'T: embed a 28-byte payment-key-hash literal under the locked
surface — its spelling is an *open decision*: "The exact AdaBasic and Karda
constant-literal spellings remain open decisions outside the locked FC01
fixtures" (authority lines 190–192, 1280–1281); the pre-lock bare string keys
``"070aaad…"`` / ``"ben"``
(``FC03-.../karda/port.karda:28``,
``FC05-vault-claim-cancel/karda/claim.karda:14``) are route attestations, not
a frozen locked spelling, and "a symbol or character vector used as a key" is
the *rejected* design (authority line 188). Record the gap (KRD-15).

**KRD-13 — Dossier and retired syntax are not surface.** DON'T: use any of —
dossier-only algebra ``select … by … from``, ``join``, ``align``,
``lookup[...]``, ``covers``, ``0v``, typed axes/tables ``Payout[row]``
(dossier ``10-KARDA-LANGUAGE-PLAN.md:91-94,300,419,456-463``); the retired
vector-leg route ``SIGNER-COUNT 2 OF "a1" "a2" "a3"``
(``FC03-.../karda/port.karda:8-11`` explains why the canonical array route is
the product route); or any glyph/Unicode syntax — LD-K1 removed "the invented
policy, witness, invariant, arrow, and Unicode set syntax" and "unsupported
general k operations receive located refusals" (authority lines 871–875);
retired shapes get ``KARD-SURFACE-RETIRED`` (LD-K2, authority lines 885–888).
Campaign law: no invented syntax (plan §3). DO: if a translation seems to need
these, it has hit a capability gap — record it (KRD-15).

**KRD-14 — Datum types come from imported modules, not inline declarations.**
DO: import the datum module (``imports:`…`;`` fixture:2) whose type is built
with the locked ``constrType`` form — explicit tag, unique ordered field keys,
matching type count:
``VestingDatum:PlutusV3.constrType[0; `beneficiary`deadline!(PlutusV3.PubKeyHash; PlutusV3.POSIXTime)];``
(authority lines 947–953) — and reference it qualified as
``VestingDatumV1.VestingDatum`` (fixture:11). ``module``, top-level
``imports:``, ``constrType``, checked ``cast``, and ``exportValidator`` are
the deliberate extensions with fixed grammar; "a backtick symbol does not load
a module or become a type by itself" (authority lines 959–964). DON'T:
redeclare datum shapes inline in the artifact —
``VaultDatum: [beneficiary: PaymentKeyHash; …]`` / ``Claim: Constr 0 []``
(``FC05-vault-claim-cancel/karda/port.karda:6-8``) is pre-lock plan-route
declaration syntax, not the locked module form.

**KRD-15 — Expressibility gaps of the locked surface (record, never invent).**
The locked fixture + authority sanction only: q
bindings/lambdas/application, symbol-key lookup and index-at-depth, membership,
comparisons, ``+/``/``&/`` reductions, ``require``, Boolean atoms, the
``module``/``imports:``/``constrType``/``cast``/``spendingValidator``/
``exportValidator`` extensions, and the documented TxInfo checked views (e.g.
``tx[`validity;`from]``). Everything below does **not** exist in the locked
surface; a corpus translation that needs one records it in ``LIMITATIONS.md``
and translates the expressible subset faithfully (plan §3, checklist A2):

1. Identity literals (28-byte PKH / 32-byte TxId): no frozen source spelling —
   open decision (authority lines 190–192, 1280–1281).
2. Non-Spending purposes: only ``spendingValidator`` has a locked contract; no
   minting/certifying/rewarding/voting/proposing combinators are sanctioned
   (the frozen extension list is exactly
   module/``imports:``/``constrType``/``cast``/``spendingValidator``/
   ``exportValidator`` — authority lines 1267–1269).
3. Datum-less spending: the locked combinator always fixes a required-Just
   datum type (fixture:10-13; authority lines 920, 934–935); a no-datum
   spending validator is unattested.
4. In-policy constructor dispatch (redeemer/action dispatch, ``on Tag:`` …
   ``other: reject "…"``: ``FC05-vault-claim-cancel/karda/port.karda:13-27``)
   — pre-lock route only; the family idiom is separate artifacts per decision
   path (``FC06-htlc-hashlock/karda/refund.karda:11-13``).
5. Ledger traversal views — output/value sums, ``where`` masks,
   ``credential'``, ``lovelace'``, ``int'``, ``sha256'``
   (``FC05-.../karda/claim.karda:8-13``,
   ``FC04-nft-mint-one-shot/karda/port.karda:13-21``,
   ``FC06-htlc-hashlock/karda/port.karda:14``) — attested only on the
   pre-lock route; not in the locked contract.
6. Mint/policy/redeemer inspection (``tx`mint``,
   ``script_info`current_policy``, ``redeemer`message``:
   ``FC04-.../karda/port.karda:18-21``,
   ``FC02-.../karda/port.karda:16``) — pre-lock only; TxInfo views beyond the
   documented ones (e.g. validity start) are unsanctioned guesses (KRD-06).
7. Relational/table algebra (``select``/``join``/``align``/``lookup``/
   ``covers``, named axes, tables, bounds) — dossier design (dossier §5, §7,
   §9), not implemented in the locked surface (KRD-13).
8. Named always-accept statements (``require_always_accept[…]``,
   ``FC00-.../karda/port.karda:15``) — pre-lock vocabulary; under the locked
   forms an unconditional policy degenerates to the constant Boolean result, a
   combination not attested in any locked source — confirm with review.

## Verification note

Syntax route (HARNESS.md): ``dune exec karda -- check <file>``. At the
campaign base commit the route still speaks the pre-lock surface and
**rejects the locked fixture** (``dune exec karda -- check
test/family/locked_fc01/family_vesting_claim.karda`` exited 1 with
``karda syntax line 1, column 1-line 1, column 1: unexpected character``,
2026-09-22, HARNESS.md §Baseline route evidence). `parse` is not a karda
subcommand (exits 1 with `unknown command "parse"` usage error, not a
diagnostic). Locked-form artifacts are therefore verified per A6
(``accepted-pending-route`` with reproduced diagnostics), and re-verified at
each wave's integration gate. (Correction record: Qwen round-2 review
R2-F1, 2026-09-22 — this note originally recorded the nonexistent `parse`
route.)

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`reviews/pilot-t17/REVIEW.md`, verdict REVISE, all five blocking findings
applied). Numbering continues KRD-01..KRD-15.

**KRD-16 — Pinned helper mappings (per helper, not per language).** The
boundary reading of a source time-fence helper is pinned BY THE HELPER, never
re-judged per cell or per language: this surface can spell both readings
(``>`` vs ``>=`` over the effective validity view), so the source helper
decides. Ground (T-17 F-1/F-2 and the thread-(a) adjudication,
`reviews/pilot-t17/REVIEW.md` §2 and §4a):

- vodka/cocktail ``valid_after(t)`` (sidan-lab/vodka **0.1.23**, the
  templates' aiken.lock pin) is **STRICT** on the effective lower bound F
  (the ``tx[`validity;`from]`` checked view: closed ``t``→``t``, open
  ``t``→``t+1`` ms, KRD-09): closed arm ``b > t``, open arm ``b >= t`` ⇔
  ``b+1 > t``, non-finite → False — every finite arm reduces to ``F > t``.
  Spell it with **``>`` over the effective validity view**. DO (CU-041
  ``.karda:44``, the F-1 sibling re-spell, r2 WebFetch-confirmed):
  ``require["too early";tx[`validity;`from]>datum`lock_until];`` DON'T:
  ``>=`` for this helper — one tick fail-open on the closed-bound class.
  ``valid_before(t)`` is the mirror image on the effective upper bound:
  ``< t``.
- opshin ``contains(make_from(d), r)`` is **INCLUSIVE** — the whole validity
  range at or after ``d``, ``F >= d``. Spell the ``>=`` family (CU-112
  ``.karda:39``, r1 ACCEPT): ``require["deadline not reached";tx[`validity;`from]>=datum`deadline];``
  Preserve the helper difference: the same datum deadline takes ``>`` under
  vodka and ``>=`` under opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005/CU-041 strict precedents, and the pinned
corpus's own off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)").

**KRD-17 — Posture ladder for inexpressible legs.** When a source policy leg
cannot be expressed on this surface, take the highest rung of the ladder and
record the choice: (a) **expressible-subset faithful translation** — the
default, as ``require["msg";cond]`` guards ending ``1b`` (KRD-07); (b)
**fail-closed** — a guard no admissible input satisfies — when the leg cannot
be expressed and accepting would authorize unverified state transitions; (c)
**documented fail-open** ONLY when the source's own leg is a no-op-ish accept
this surface cannot constrain (the CU-084 pascard bare-accept case). When the
whole policy is inexpressible, reject-all and no-export are permitted
postures: reject-all as a policy lambda that never admits, no-export as
withholding the ``exportValidator`` registration — DO (CU-084/CU-201 karda):
no minting combinator exists (KRD-15(2)), so the artifact records the gap and
registers no entry. Every LIMITATIONS language section must state the net
acceptance relation against the source — weaker / stronger / "neither weaker
nor stronger" (the CU-017 cardalog wording round-1 review forced in place of
a false "fail-closed" claim; pilot-t17 §5). DON'T: leave a leg's direction
implicit, or claim fail-closed without the net relation sentence.

**KRD-18 — Row-subject selection rule for contract-free rows.** When the
pinned source defines no on-chain validator (off-chain tx builders, native
scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain wallet-signature
leg — disclose the subject choice in the slash-comment header and LIMITATIONS
together with the dropped alternative, and keep the choice consistent across
the unit's languages (the controller reconciles per unit). Recorded near-miss:
CU-032, where this language rendered the single-owner wallet leg (the
m-of-n ``required=1`` degeneration recorded as the bridge) while three
sibling languages rendered the MultiSigWallet ``Timelock.MOf`` m-of-n policy
— individually disclosed, but the unit told two policy stories (pilot-t17
§4b, thread (b)).

**KRD-19 — Campaign conventions (reviewer tokens, lane ids, parameter
relocation).** (1) The provenance header's reviewer field is written
``queued`` by lanes and filled ONLY by the controller, per A11/A12, after
ACCEPT (pilot census S-7: 49/50 accepted artifacts correctly carried
``queued``; never self-fill). (2) Lane ids are unit-based,
``wave-<unit-slug>-karda``, matching coverage.jsonl; the pilot's CC-row-based
``pilot-cc-NNNN-karda`` header ids are retired (S-9). (3) A source validator
parameter with no locked construct relocates to the datum module's
``constrType`` record by default — disclosed in the header and LIMITATIONS as
an instance/trust-model change (parameter selection moves to output-datum
configuration). This surface has no sanctioned identity-literal spelling
(KRD-12, open decision), so NO placeholder-literal alternative exists: where
datum relocation would change the policy, record the gap (KRD-15) — don't
embed a fabricated key hash and don't leave the parameter an unresolved
symbol.


## pascard

# PasCard idiomatic style guide (corpus-idiomatic campaign)

Task: campaign plan T-06 (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` §10 T-06).
Rules are numbered **PAS-nn** so work orders and reviews can cite them.

**Evidence registers.** Two sanctioned source registers exist; never mix forms from
outside them:

1. **Locked register** — `test/family/locked_fc01/family_vesting_claim.pascard`
   (sha256 `3a8ae2ce…`, plan §5), the primary style exemplar. Sanctioned by the
   locked fixture + Phase 8 authority, but **rejected by today's route** (see
   parse-gate note).
2. **Route register** — the 12 canonical examples
   `examples/family/contracts/FC00-always-accept … FC07-gift-simple/pascard/*.pascard`
   (FC00 port; FC01 port/claim/refund; FC02 port; FC03 port; FC04 port; FC05
   vault/claim/cancel; FC06 port; FC07 port). These parse on today's route.

`lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md` is design authority
for *intent*, but its §5–§13 surface (`unit … interface … implementation`,
`validator … on …`, `data variant`, `otherwise reject`, loops, functions) appears
in **no** fixture or example (grep-verified 2026-09-22) — it is a capability-gap
list, not syntax (PAS-15).

**Golden law** (plan §3, checklist A3/A7): if a construct is not in one of the
two registers above, the translation records it as a capability gap in
`LIMITATIONS.md` and translates the expressible subset. **Never invent syntax,
never import another family language's forms.**

---

## PAS-01 — File shell: one `program` per file, fixed clause order

**DO** — the whole file is a `program … params … begin … accept end.` shell.
Minimal (route register), `examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`:

```pascard
program FamilyAlwaysAccept;
params Context
begin
  accept
end.
```

Locked register adds the `uses` / `plutus v3` / typed-`params` header,
`test/family/locked_fc01/family_vesting_claim.pascard:1-4`:

```pascard
program FamilyVestingClaim;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
```

**DON'T** — module scaffolding that exists in no fixture/example: `unit
Examples.Vesting; target Cardano.PlutusV3; interface … implementation … end.`
(dossier §5 only). Foreign entry points (`validator spend(datum, redeemer, ctx)
{ … }` Aiken-style, `spend :: Datum -> Redeemer -> ScriptContext -> Bool`
PlutusTx-style) are forbidden. Never put two `program` blocks in one file; split
validators into role-named sibling files exactly as FC01 (`port/claim/refund`)
and FC05 (`vault/claim/cancel`) do.

## PAS-02 — Provenance header block comment

**DO** — a leading `(** … *)` block comment naming the contract, the artifact
strategy, and the datum ABI, as in
`examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:1-4`:

```pascard
(** Family FC06 HTLC: one artifact, Constr Claim(preimage)/Refund redeemer
    dispatch, operands from Spending Just-datum
    [Constr 0 [seller, buyer, hashlock, deadline]]. Refund requires
    validity lower strictly after the datum deadline. *)
```

Campaign artifacts must carry the plan §8-A1 fields (unit id, corpus row, repo +
pinned commit + path, source sha256, license, purpose, campaign base commit,
translation date, author lane, reviewer id) in this same `(** … *)` form.

**DON'T** — foreign comment forms (`--`, `#`, `///`, Javadoc `/** … */`), and
don't omit the header because FC00–FC04/FC07 have none: those examples predate
the campaign header convention; FC05/FC06 set the form.

## PAS-03 — `plutus v3` and `purpose` clauses

**DO** — declare the era and purpose when the fixture does:
`plutus v3;` (`test/family/locked_fc01/family_vesting_claim.pascard:3`),
`purpose minting`
(`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:3`),
`purpose spending`
(`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:3`). State the
purpose in the provenance header too (checklist A9).

**DON'T** — `target Cardano.PlutusV3;` (dossier-only, no example), compiler
pragmas, or changing the source purpose: a Spending validator stays
`spending`, a Minting policy stays `minting`. Purposes other than
`spending`/`minting` are unexercised — see PAS-15(13).

## PAS-04 — Type declarations: records, action enums, bounded sets

**DO** — datum records (`examples/family/contracts/FC01-vesting/pascard/claim.pascard:3-6`):

```pascard
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
```

redeemer action enums (`examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:13`,
`FC06-htlc-hashlock/pascard/port.pascard:14` — `type HashlockAction = (Claim, Refund);`),
and bounded signer sets (`examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard:3`):

```pascard
type AuthorizerSet = set of PaymentKeyHash max 3;
```

**DON'T** — dossier-only type forms: `data record` / `data variant` with
constructor payloads (dossier §8.4–8.5), subranges `1..16`, `list of T max N`,
`Option` types, generics. Field types in evidence are `PaymentKeyHash` and
`Integer` only; do not introduce `PosixTime` (PAS-15(10)).

## PAS-05 — Datum and script-context access

**DO**, locked register — bind the context and datum explicitly through a `var`
section and `as` downcasts, `test/family/locked_fc01/family_vesting_claim.pascard:6-15`:

```pascard
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
```

**DO**, route register — read the implicit single datum
(`examples/family/contracts/FC01-vesting/pascard/claim.pascard:8`:
`require Context.Tx.SignedBy(Datum.beneficiary);`) or the typed-context datum
(`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:5,8`:
`params Context: ScriptContext of GiftDatum` …
`require Context.Tx.SignedBy(Context.Datum.beneficiary);`).

**DON'T** — destructuring or snake_case plumbing: Aiken
`expect VestingDatum { beneficiary, .. } = datum`, Haskell `txInfoSignatories`,
`ctx.datum.content`. Never invent `uses` module names: the only sanctioned
modules are the fixture's `PlutusV3, VestingDatumV1`
(locked fixture:2) — the dossier's `Cardano.Contexts, Cardano.Time` names
(dossier §5) appear nowhere else and are not sanctioned.

## PAS-06 — Redeemer dispatch: exhaustive `case` with bare labels

**DO** — one `case` over `Context.Redeemer`, one branch per action, labels bare
constructors, `begin … end` per branch,
`examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:15-26`:

```pascard
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
```

Punctuation is exactly: every non-final branch closes `end;`, the final branch
closes bare `end`, the `case` closes with a bare `end`, then the program's
`end.`. Dispatch on an enum declared per PAS-04 (FC05:13, FC06:14).

**DON'T** — Aiken `when Reducer is { Claim -> … }`, `match`/`switch` keywords,
`if Context.Redeemer = Claim then` equality dispatch, a default/`otherwise`
branch (no example has one), or a non-exhaustive case (every example covers all
declared actions).

## PAS-07 — Control flow: `require` guards, final bare `accept`

**DO** — policy = a sequence of `require` guards, one condition per line, each
ending `;`, followed by a final bare `accept` with **no** semicolon
(`examples/family/contracts/FC01-vesting/pascard/claim.pascard:8-10`):

```pascard
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
```

The locked fixture's parenthesized form `require(…);` (fixture:17-18) is the
locked-register equivalent; pick the file's register and stay consistent.

**DON'T** — `reject(<code>, '<msg>')` anywhere: grep-verified, `reject` appears
in **no** PasCard fixture or example (dossier §10.5 only; a failed `require`
aborts). No `if/then/else` (dossier §10.2 only — if a translation seems to need
it, record PAS-15(5)), no loops (PAS-15(6)), no compound conditions
`require a and b` (no `and`/`or` in any fixture/example — split into two
`require` lines), no C-style `{ }` blocks or early returns.

## PAS-08 — Signer checks

**DO** — `SignedBy` against a datum field or a typed hex `const`.
Locked register, `test/family/locked_fc01/family_vesting_claim.pascard:17`:

```pascard
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
```

Route register, `examples/family/contracts/FC01-vesting/pascard/claim.pascard:8`
and FC02:3,5 / FC01-refund:3 for the const form:

```pascard
const owner: PaymentKeyHash = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898";
```
```pascard
  require Context.Tx.SignedBy(owner);
```

**DON'T** — foreign signer plumbing: `ctx.tx.signatories.includes(hash)`,
`checkSignature(pk, sig)`, a singular invented `Context.Tx.Signer`. Also do not
imitate the FC05 stage-0 residual files
(`FC05-vault-claim-cancel/pascard/claim.pascard:4`, `cancel.pascard:4`), which
use free identifiers (`ben`, `cust`) declared nowhere — corpus artifacts name
every signer via a datum field or a declared `const`.

## PAS-09 — Multisig thresholds: sets + `CountUnique`

**DO** — the FC03 idiom,
`examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard:3-6`:

```pascard
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3", "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15", "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
```

The `max N` bound and the `bounded 8 in` window are part of the form — keep
them, sized from the source contract.

**DON'T** — manual signer counting (`for` loops don't exist, PAS-15(6)),
`authorizers.length >= n` style, a `set(…)` literal without a declared
`set of … max N` type, or threshold logic that counts duplicates.

## PAS-10 — Deadlines and validity intervals

**DO** — deadlines are `Integer` datum fields (PAS-04) compared against
validity-interval endpoints: lower-bound claim,
`test/family/locked_fc01/family_vesting_claim.pascard:18`:

```pascard
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
```

route-register equivalents, FC01-claim:9 / FC05:18 `StartsAtOrAfter`, and
**strict** refund, `examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:23`:

```pascard
    require Context.Validity.StartsAfter(Datum.deadline);
```

Preserve the source's strictness exactly (`StartsAtOrAfter` vs `StartsAfter`);
FC06's header comment records the strict-refund intent — do the same in
provenance when the distinction matters.

**DON'T** — a fictitious current clock (`now()`, `currentTime`, invented
`Context.Time`; dossier design goal 4: intervals, never a clock), `PosixTime`
fields (PAS-15(10)), or interval arithmetic (`deadline + grace` — no arithmetic
operator appears in any fixture/example).

## PAS-11 — Minting policies

**DO** — the FC04 idiom,
`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:5-6`:

```pascard
  require Context.Tx.AuthoritySpent("1111111111111111111111111111111111111111111111111111111111111111", 0);
  require Context.Tx.MintsExactlyOne();
```

`AuthoritySpent` takes the full 64-hex policy/credential literal and the output
index from the source; the one-shot guard is `MintsExactlyOne()`.

**DON'T** — dossier §15's unexercised forms `Context.OwnPolicyId`,
`Value.Singleton(AssetId(…), 1)`, `Context.Tx.Mint = Expected` value
construction/comparison, or invented helpers (`MintsToken(…)`,
`mint_quantity(…)`).

## PAS-12 — Continuing-output payment checks

**DO** — `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:19`:

```pascard
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
```

Recipient and minimum come from the datum; `AtLeast` semantics exactly as the
source states (do not silently tighten to exact-equality).

**DON'T** — manual output scans (`for Output in Context.Tx.Outputs`, dossier
§10.6 — PAS-15(6)), Aiken `get_own_output`/`output_datum`, or invented
`ValuePaidToExactly`.

## PAS-13 — Redeemer predicates and hash preimages

**DO** — redeemer payload predicates are method checks on `Context.Redeemer`:
HTLC preimage via SHA-256,
`examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard:18`:

```pascard
    require Context.Redeemer.Sha256(Datum.hashlock);
```

message payload, `examples/family/contracts/FC02-hello-owner/pascard/port.pascard:5`:

```pascard
  require Context.Redeemer.Message("Hello, World!");
```

**DON'T** — other hash families (`sha3_256`, `blake2b…` — none evidenced), or
constructor payload binding (`Claim: begin … Redeemer.preimage … end`): the
redeemer carries operands only through these predicate checks, per FC06's
header ("operands from Spending Just-datum").

## PAS-14 — Naming and literals

**DO** — the corpus conventions, all 12 examples + fixture: PascalCase program
names (`FamilyVestingClaim`, `VaultClaimCancelV2`); PascalCase type names
(`VestingDatum`, `AuthorizerSet`, `RecoveryAction`); lowercase record fields
(`beneficiary`, `custodian`, `deadline`, `minimum` — also the fixture's
`ClaimDatum.beneficiary`); lowercase typed scalar consts (`owner`, `cust` —
FC02:3, FC01-refund:3; note FC03's `Authorizers` is the PascalCase outlier, do
not copy it); PascalCase `var` bindings (fixture:7-8); lowercase keywords
throughout (`begin`, never `BEGIN`); role-named files (`port`, `claim`,
`refund`, `vault`, `cancel`). For corpus units, derive the program name from
the unit slug in PascalCase; the work order may pin it exactly.

**DON'T** — snake_case or kebab-case identifiers (`family_vesting_claim`),
Hungarian prefixes, `0x`-prefixed or bech32 hash literals (hashes are bare
lowercase hex strings: 56-hex key hashes FC02:3, 64-hex policy ids FC04:5),
untyped `const` declarations.

## PAS-15 — Locked-surface capability gaps: never write, always record

The following are described in dossier 07 but appear in **no** locked fixture
and **no** FC00–FC07 PasCard example (grep-verified 2026-09-22 against all 12
examples + the fixture). A translation that seems to need one records it in
`LIMITATIONS.md` as a capability gap (plan §3, A2/A10) and translates the
expressible subset — it never invents syntax:

1. `unit` / `target Cardano.PlutusV3;` / `interface` / `implementation` module scaffolding (dossier §5);
2. `validator <Name> on <Purpose>(…)` declarations (dossier §12);
3. `data record` / `data variant` with constructor payloads (dossier §8.4–8.5);
4. `require … otherwise reject(<code>, '<msg>')` and any `reject(…)` statement (dossier §10.4–10.5);
5. `if … then … else` (dossier §10.2);
6. `for … bounded by N do` / `while` loops and collection iteration (dossier §10.6);
7. `function` / `procedure` declarations, `return`, recursion (dossier §11);
8. `Option`/`Some`/`None` and `FindOutput`-style partial lookups (dossier §9.3);
9. subrange types `1..16` and `list of T max N` (dossier §8.6–8.7 — but `set of T max N` **is** evidenced, FC03:3);
10. `PosixTime` and the other nominal ledger field types (dossier §8.3) — evidenced field types are `PaymentKeyHash` and `Integer` only;
11. infix arithmetic/boolean operators `+ - * div mod and or xor not in` (dossier §9.1) — only comparison `>=` is evidenced (FC03:6);
12. `Value` operations (`covers`, `Value.Zero`, `Value.Singleton`) (dossier §9.1, §11.1);
13. purposes other than `spending`/`minting` — `certifying`, `rewarding`, `voting`, `proposing` are unexercised (dossier §12.3);
14. procedures-as-effects and any I/O — forbidden by dossier §11.2 outright.

When a gap is hit, say in `LIMITATIONS.md` which numbered item above (or which
new one) blocked fidelity, and what the translated subset covers instead.

---

## Parse-gate note (plan §8 A5/A6)

Mechanical gate: `dune exec pascard -- parse <file>` (HARNESS.md). At the
campaign base the route **rejects the locked fixture itself**
(`family_vesting_claim.pascard:2:5`, `[PASC-E2001]`, HARNESS.md baseline
evidence), so locked-register artifacts are expected to fail today's parse and
may be `accepted-pending-route` only with the reproduced diagnostic logged and
senior-review confirmation (A6) — never weaken the artifact to satisfy a
pre-lock route. Route-register artifacts (PAS-01 minimal shell + FC00–FC07
forms) are expected to parse.

---

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`reviews/pilot-t17/REVIEW.md`, verdict REVISE, all five blocking findings
applied). The round-1 systematic pascard failure was shell hybridization
(8 of 9 pascard REVISEs — T-16 retrospective, STATUS W1-prep item 1), which
PAS-17 now pins shut. Numbering continues PAS-01..PAS-15.

### PAS-16 — Pinned helper mappings (per helper, not per language)

The boundary reading of a source time-fence helper is pinned BY THE HELPER,
never re-judged per cell or per language: this surface can spell both readings
(`StartsAfter` vs `StartsAtOrAfter`), so the source helper decides. Ground
(T-17 F-1/F-2 and the thread-(a) adjudication, `reviews/pilot-t17/REVIEW.md`
§2 and §4a):

- vodka/cocktail `valid_after(t)` (sidan-lab/vodka **0.1.23**, the templates'
  aiken.lock pin) is **STRICT** on the effective lower bound F (closed `b`→`b`,
  open `b`→`b+1` ms): closed arm `b > t`, open arm `b >= t` ⇔ `b+1 > t`,
  non-finite → False — every finite arm reduces to `F > t`. Spell it
  **`StartsAfter`**. DO (CU-005 `.pascard:55`, r1 ACCEPT; CU-041 `.pascard:52`):
  `require Context.Validity.StartsAfter(Datum.lockUntil);` DON'T:
  `StartsAtOrAfter` for this helper — one tick fail-open on the closed-bound
  class wallets emit. `valid_before(t)` is the mirror image on the effective
  upper bound: `< t`.
- opshin `contains(make_from(d), r)` is **INCLUSIVE** — the whole validity
  range at or after `d`, `F >= d`. Spell the `>=` family: **`StartsAtOrAfter`**
  (CU-112 `.pascard:12`, r1 ACCEPT). Preserve the helper difference: the same
  datum deadline takes `StartsAfter` under vodka and `StartsAtOrAfter` under
  opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005 precedents, and the pinned corpus's own
off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)").

### PAS-17 — Sanctioned file shells (exactly these four, no hybrids)

The pilot's accepted set carries exactly four shell arrangements. Pick ONE for
the whole file and keep its clause order exact; the pilot's round-1 systematic
failure (8 of 9 pascard REVISEs) was splicing shells. The pre-lock route's
`has_plutus` routing (`src/pascard/product_compile.ml:503,542`) sends any file
carrying an era clause down the FC07-shaped path, so a hybrid is unparseable.

1. **Clauseless route register** — `program N;` / `params Context` / optional
   `type … record … end;` and `type A = (…);` declarations / `begin … end.`;
   NO era clause, NO `purpose` clause — the purpose lives only in the
   provenance header (`purpose: spending`). DO (CU-005 `.pascard:37-46`;
   CU-017 `.pascard:33-42`): `program CardanoFoundationTemplateAuction;` /
   `params Context` / `type AuctionDatum record … end;` /
   `type AuctionAction = (Bid, Withdraw, Settle);` / `begin`.
2. **Params-before-purpose, no era clause** — `program N;` / `params Context` /
   `purpose spending` / optional `const` or `type` declarations / `begin … end.`
   DO (CU-019 `.pascard:37-44` with the typed `const owner`; CU-029
   `.pascard:39-45`, CU-041 `.pascard:42-50`, CU-112 `.pascard:45-52` with the
   datum record).
3. **Era+purpose-first (FC07-exact) with single-line record, typed params,
   unconstrained redeemer** — `program N;` / `plutus v3` / `purpose spending` /
   `type D record f:T` on a single line / `params Context: ScriptContext of D` /
   `redeemer _` / `begin … end.` DO (CU-032 `.pascard:40-49`; CU-148):
   `type SimpleWalletDatum record owner:PaymentKeyHash` /
   `params Context: ScriptContext of SimpleWalletDatum` / `redeemer _`.
4. **Bare era+purpose minimal** — `program N;` / `plutus v3` /
   `purpose spending` (or `minting`) / `params Context` / `begin … accept end.`
   DO (CU-084 `.pascard:48-54`; CU-201 `.pascard:31-35`, `purpose minting`).

**DON'T** — splice the FC07 preamble (`plutus v3` + `purpose`) onto an
FC01-style clauseless body, or mix clause orders within a file. Every accepted
pilot pascard artifact is exactly one of shells 1–4; W1 work orders pin the
shell per artifact.

### PAS-18 — Redeemer-ABI preservation: never drop or reorder constructors

On this surface the declared constructor order **is** the wire position
(`type A = (C0, C1, C2)` binds C0 to Constr 0 …; CU-005 pascard LIMITATIONS
:82: "enum order, not spelling, carries the wire position"). When the source
redeemer enum has constructors whose policy is inexpressible, KEEP them — as
dead branches in source order — so every later constructor keeps its wire
position. DO (CU-005 `.pascard:51-53`): the policy-less `Withdraw: begin
accept end` branch was kept in source order BID/WITHDRAW/END precisely to
preserve the ABI (LIMITATIONS :81 records the reasoning). DON'T: drop a source
constructor from the enum — CU-017 pascard is the recorded counterexample
(T-17 F-5): it declared `type EscrowAction = (Cancel, Complete);`
(`.pascard:41`) against the source order RecipientDeposit=0, CancelTrade=1,
CompleteTrade=2 (`escrow.ak:29-33`), so Cancel binds Constr 0 and Complete
Constr 1 — a source-ABI RecipientDeposit(0) tx binds the Cancel policy and
CancelTrade(1) binds the Complete policy (every mismatched binding happened to
land fail-closed; the consequence is recorded in the unit LIMITATIONS). If a
constructor must be dropped, the LIMITATIONS entry must record the
position-shift consequence and the fail-open/fail-closed direction of every
mismatched case.

### PAS-19 — Posture ladder for inexpressible legs

When a source policy leg cannot be expressed on this surface, take the highest
rung of the ladder and record the choice: (a) **expressible-subset faithful
translation** — the default, spelled as `require` guards (PAS-07); (b)
**fail-closed** — guard every accepting path with the evidence the source
demands, so an unmet `require` aborts — when the leg cannot be expressed and
accepting would authorize unverified state transitions; (c) **documented
fail-open** — the bare `accept` — ONLY when the source's own leg is a
no-op-ish accept this surface cannot constrain (the CU-084 pascard case:
`.pascard:52-53` bare accept against a source spend validator that rejects
when the mint check fails, recorded as "a recorded deviation, not a silence"
in the header). This surface has no reject statement (PAS-15(4)) and no
not-exported posture (a `program` is always the entry), so when the whole
policy is inexpressible the LIMITATIONS record must say so and review sets the
posture. Every LIMITATIONS language section must state the net acceptance
relation against the source — weaker / stronger / "neither weaker nor
stronger" (the CU-017 cardalog wording round-1 review forced in place of a
false "fail-closed" claim; pilot-t17 §5). DON'T: leave a leg's direction
implicit, or claim fail-closed without the net relation sentence.

### PAS-20 — Row-subject selection rule for contract-free rows

When the pinned source defines no on-chain validator (off-chain tx builders,
native scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain wallet-signature
leg — disclose the subject choice in the provenance header and LIMITATIONS
together with the dropped alternative, and keep the choice consistent across
the unit's languages (the controller reconciles per unit). Recorded near-miss:
CU-032, where this language rendered the single-owner wallet leg while three
sibling languages rendered the MultiSigWallet `Timelock.MOf` m-of-n policy —
individually disclosed ("a reviewer could prefer the multisig half"), but the
unit told two policy stories (pilot-t17 §4b, thread (b)).

### PAS-21 — Campaign conventions (reviewer tokens, lane ids, parameter relocation)

1. The provenance header's `reviewer:` field is written `queued` by lanes and
   filled ONLY by the controller, per A11/A12, after ACCEPT (pilot census S-7:
   49/50 accepted artifacts correctly carried `queued`; never self-fill).
2. Lane ids are unit-based, `wave-<unit-slug>-pascard`, matching
   coverage.jsonl; the pilot's CC-row-based `pilot-cc-NNNN-pascard` header ids
   are retired (S-9).
3. A source validator parameter with no form on this surface relocates to the
   datum by default — disclosed in the header and LIMITATIONS as an
   instance/trust-model change ("moving owner selection from wallet
   configuration to output-datum configuration"; CU-032 `SimpleWalletDatum`,
   CU-148 `PubKeyDatum`). Where datum relocation would change the policy, the
   disclosed-placeholder alternative is the typed 56-zero const: DO (CU-019
   `.pascard:40`) `const owner: PaymentKeyHash =
   "00000000000000000000000000000000000000000000000000000000";` with the
   header stating it is an instantiation placeholder, not a source value.
   DON'T: invent a key hash, or leave the parameter an undeclared free
   identifier (PAS-08 DON'T).

## SUB-PARAM-1 — A script parameter is a LEADING binder whose value is (shared compile-model rule; residual-closure R4-P0, 2026-10-12, reviewed ACCEPT, merged)

The five per-language parameter spellings (R4-P1) cite this rule. Applied verbatim from lanes/R4P0-REPORT.md's REGISTER PROPOSAL.

**SUB-PARAM-1 — A script parameter is a LEADING binder whose value is
supplied at compile time from a deployment sidecar, never from source
text.** The sidecar is JSON, one file per deployment:
`{"params":[{"name":"…","data":"<plutus-data cbor hex>"}]}`, entries in
declaration order, names matching the declared list exactly; unknown,
missing, duplicate, or out-of-order names and count mismatches are hard
errors. The compiler substitutes the leading binders before
optimization and emits the APPLIED INSTANCE, which is the only
deployable artifact — its hash (hash-after-apply) is the deployment
hash; the unapplied curried form is an audit artifact and must never be
deployed or hashed for deployment. A declared-but-unvalued parameter
keeps the curried audit form, which is not deployable. Parameter
values are DATA ONLY: the channel must not carry functions (CC-0238
posture) and must never derive identity — policy ids, key hashes,
script hashes still arrive only from the script context (FAM-2
unchanged); identity literals remain unsanctioned in source AND in
sidecars.

DO (substrate shape; per-language spellings arrive with R4-P1):

```json
{"params": [{"name": "fee", "data": "182a"}]}
```

→ compiled instance `λctx. … (con data (i 42)) …`, deployed BY ITS OWN
HASH, `params_digest = sha256("…i(42)…")` recorded in the envelope.

DON'T: inline the value into source or comments (that is the FAM-2
placeholder-mutation failure); deploy the curried audit form; re-hash
the unapplied form as a deployment hash (hash-after-apply or nothing);
apply parameters in non-declaration order (binder-order law: leading
binders, declaration order, remaining entry binders follow); or let a
parameter stand in for owning-policy identity — a sidecar can configure
what a policy checks, never what the script IS.

