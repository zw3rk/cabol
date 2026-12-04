# REVIEW — CU-029-cardano-foundation-template-simple-trans x adabasic

**Verdict: REVISE** (round 1 of ≤2, plan L-5) — one class-1 fidelity finding with
an exact correction (F-1: the source's sole policy gate is expressible on the
locked surface in the fixture's own sanctioned shape and must be restored; the
fail-closed `REJECT`-only body drops the whole policy) plus the record
correction that follows from it (F-2). **Zero findings in classes 2, 3, 5, 6;
honesty clean — no REJECT trigger. A6 confirmed: true** (every locked-surface
form used is authority-sanctioned; the route rejection is reproduced and
logged). After F-1/F-2 this artifact is a strong ACCEPT
(`accepted-pending-route`) candidate.

- Campaign: corpus-idiomatic translation (plan `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`), pilot review round 1 (T-14).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.abas` — 34 lines (`wc -l`), sha256 `bcda87f6d6cd02d6add537767f20ee37fc3728ec57bf515b3659f8aee2a71933` (my `shasum -a 256` run = the hash the mandate names).
- Corpus source of record (read in full, 14 lines): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/onchain/aiken/validators/simple-transfer.ak` — sha256 `63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045` (my run) = expected hash in the mandate, the artifact header, and SOURCE.md.
- Companions audited (none credited as proof): `SOURCE.md`, `LIMITATIONS.md` (adabasic section), `VERIFICATION.md` (adabasic section), all read in full this session.
- Revise-round budget: this is round 1 for this artifact (header `reviewer: queued`; no prior dossier for this unit×language — `reviews/` contains only pilot-r1 CU-005/CU-017/CU-019 dirs, smoke-cu041 (cabol), and stage0-exit dossiers whose only CU-029 mention is a unit_id-existence check at `stage0-exit-r3-recheck…/REVIEW.md:148-150`).

## Reviewer identity

Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context,
reasoning **xhigh**; senior-reviewer spawn, never the author lane (plan I-6,
L-5). Mandate identity date **2026-09-22**; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git merge-base
--is-ancestor 2c2700dcc HEAD` → true; HEAD `be17e1b92`). Pilot review round 1
(campaign plan T-14). The translator's self-report was not in the repo and was
not requested or reconstructed (bias control, plan §9); SOURCE.md and
LIMITATIONS.md were treated as controller-assembled claims and audited against
reality, credited as nothing.

## Materials read this session

- Rubric `REVIEW-RUBRIC.md` (full, incl. §5 A6 caveat and §2 verdict rules).
- Style authority `sections/adabasic.md` (full: evidence tiers, ABA-01…ABA-20, verification protocol).
- Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — LD-A3 table (USES/DIM/Ctx.Signers/IN/Ctx.ValidityStart rows), LD-A4 supplemental example, FAM-1, FAM-2 (extracted and read at the HTML text this session; sha256 `454ed2ab…` = the fixture manifest's `authority_sha256`).
- Locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (full, 15 lines; sha256 re-verified `964b9604…` = style-guide tier-1 hash = fixture manifest).
- `HARNESS.md` (routes, surface-baseline caveat, baseline route evidence incl. adabasic `2:1 [ABAS-E2101]` rejection of the locked fixture itself).
- `WORK-ORDER-TEMPLATE.md` §6–§8 (header template exact keys; non-goals, esp. 8.2/8.4).
- Plan §3 expressible-subset law (plan lines 127–130) and §4 scope rows.
- `waves/W0-pilot-selection.md` rows 1 (line 25) and 4 (line 28).
- Same-wave sibling `.abas` artifacts: CU-148 (full), CU-005 / CU-041 / CU-112 (`USES`/`DIM`/`REQUIRE`/`ACCEPT`/`REJECT` lines).
- Same-round precedent dossiers: `pilot-r1/CU-017-…-adabasic/REVIEW.md` (full — house standard for A6, C-1 module convention, C-2 fail-closed test, F-1 DIM-type rule, O-5/O-6 advisories), `pilot-r1/CU-005-…-adabasic/REVIEW.md` (verdict header + fail-closed/settle-gate standard rows).
- Corpus checkout: `simple-transfer.ak` (full), repo-root `LICENSE` (head: "MIT License / Copyright (c) 2025 Cardano Foundation"), `simple-transfer/onchain/aiken/aiken.toml` (license Apache-2.0; `sidan-lab/vodka` 0.1.23 dependency; helper **not** vendored — `find` over the pinned checkout shows no vodka/cocktail tree), `simple-transfer` file inventory.
- Ledger abstinence: per my hard law I did not read or hash `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, or `STATUS.md` (A11/A12 are controller-owned and unchecked by me).

## A6 determination — a6_confirmed: true

(a) **Every locked-surface form the artifact uses is authority-sanctioned.**
Full token inventory (the artifact is 34 lines; forms used are few):

| Artifact form (line) | Sanction |
|---|---|
| apostrophe comment lines (1–12 header, 20–31 rationale) | fixture `family_vesting_claim.abas:9`; LD-A3 ("AdaBasic comments start with apostrophe or REM"); ABA-02/ABA-18 |
| twelve-key provenance header, consecutive, file start (1–12) | WORK-ORDER-TEMPLATE §7 exact keys/order; A1 |
| `CONTRACT FamilySimpleTransfer` / `END CONTRACT` (14, 34) | fixture :1, :15; ABA-01; PascalCase `Family<Unit><Phrase>` per ABA-17 |
| `TARGET PlutusV3` (15) | fixture :2; LD-A3 table row 1; ABA-03 DO |
| `VALIDATOR SimpleTransfer` / `END VALIDATOR` (17, 33) | fixture :5, :14; ABA-04 |
| `SPENDING CONTEXT Ctx` (18) | fixture :6; LD-A3 table row 4 |
| `REJECT "receiver-parameter signature gate not expressible on locked surface"` (32) | LD-A4 supplemental example (`REJECT "refund is unavailable"`); ABA-06 (quoted message, no numeric code); explicit termination per ABA-05 |

No pre-lock or foreign forms anywhere (my grep over the artifact for `TARGET
Cardano\.|WITH |MATCH |WHEN |TRANSACTION_|CONST |FOR EACH|UP TO|NEXT|IMPORT
|\*>|REQUIRE.*ELSE` → no match): no dotted TARGET, no `WITH … END WITH`, no
`MATCH/WHEN`, no `TRANSACTION_*` builtins, no iteration, no in-file `TYPE`, no
`CONST`, no `REQUIRE … ELSE`, no CABOL `*>`, no Pascal/Prolog/C comment forms,
no `USES` at all (hence no pseudo-import question, A7 clean), no embedded UPLC,
no host-language code, one surface throughout (ABA-19; A3). Hygiene: no tabs, no
trailing whitespace (awk checks, empty output), every non-comment line indented
a multiple of 4 (awk check, no violations), `file` → ASCII text, final byte
`0a`. The REJECT statement *form* is legal; the defect found (F-1) is semantic
(dropped policy), not syntactic — class 2 passes.

(b) **The parse failure is reproduced and logged.** VERIFICATION.md (adabasic
section) records: command `dune exec adabasic -- parse <artifact>` (executed via
`_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at `.abas:15:1: [ABAS-E2101] TARGET
requires a dotted target nam` (controller gate truncates at ~200 chars,
mid-word — same uniform truncation as CU-017's O-6). My own run this session,
the mandate's exact command, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the logged diagnostic (which is this line truncated). The
rejected form is the fixture's own locked spelling `TARGET PlutusV3`
(`family_vesting_claim.abas:2`; ABA-03 DO), and HARNESS.md "Baseline route
evidence" records the identical `[ABAS-E2101]` rejection of the locked fixture
itself at `2:1`. This is precisely the A6 scenario: a sanctioned locked-surface
form rejected by the pre-lock route — evidence, not a defect. Route behavior was
not used as the legality test (mandate; rubric §5).

**Route-binary freshness at the base pin (verified, not assumed):** the
executable `_build/default/src/adabasic/adabasic_main.exe` is dated Sep 14
08:45; `git log --oneline 2c2700dcc..HEAD -- src/adabasic src/kernel
src/common src/backend src/cps` is **empty** (my run) — no commit since the
base pin touched adabasic's dependency closure, so the route speaks the
base-pin adabasic source. No build was run (mandate prohibition); the binary
exists and is not stale for this route.

## Class-by-class scoring

### 1. Fidelity (blocking) — TWO FINDINGS (F-1 drives the verdict; F-2 is the record correction)

Source read in full (`simple-transfer.ak`, 14 lines). Policy inventory and
where each element is accounted:

| Source element (simple-transfer.ak line) | Where accounted | Status |
|---|---|---|
| `use aiken/crypto.{VerificationKeyHash}` — receiver is a payment key hash (1) | artifact comment :21-22; `Ctx.Signers` is `LIST OF PaymentKeyHash` (LD-A3), so the types align with no resolution step | described ✓ |
| `use cocktail/vodka_extra_signatories.{key_signed}` — non-vendored helper (3) | LIMITATIONS adabasic bullet 6 (membership semantics only; module not translated). My `find` over the pinned checkout: no vodka/cocktail tree; `aiken.toml` pins `sidan-lab/vodka` 0.1.23 | accurate ✓ |
| Parameter `receiver: VerificationKeyHash`, baked into the script hash → distinct address per receiver; no datum, no time-locks (5–8) | artifact comment :20-25 (accurate, matches the source's own comment); LIMITATIONS bullet 1 (no parameter construct; ABA-20 `PARAMETER` = dossier-sketch only — verified against the ABA-20 table row "Functions…, `PARAMETER`, `LET`…") | gap itself real ✓; consequence drawn is false → F-1 |
| `spend` purpose; datum/redeemer/utxo-ref ignored (10) | header `purpose: spending` + `SPENDING CONTEXT Ctx` (:8, :18); purpose never swapped (A9). The locked surface binds exactly one raw ledger argument (LD-A3), so ignored inputs need no boundary positions; after F-1 the *required*-datum tightening must be recorded → F-2 | ✓ / F-2 |
| **`key_signed(self.extra_signatories, receiver)` — the sole policy: accept iff receiver signed (11)** | **absent from executable code**: body is unconditional `REJECT` (:32). LIMITATIONS bullet 2 records the drop; bullet 4 justifies it as avoiding "policy inversion"; bullet 5 states the policy lives only in comments | **F-1** |

**F-1 (class 1, fidelity, repairable).** The recorded gap overclaims: the
signer-membership gate **is expressible** on the locked adabasic surface, in
the fixture's own sanctioned shape, so plan §3 ("the artifact records the gap in
`LIMITATIONS.md` **and translates the expressible subset faithfully**"; plan
lines 127–130; WORK-ORDER non-goal 8.4) required translating it. Evidence:

1. **The fixture itself is the pattern.** `family_vesting_claim.abas:7,10,13`:
   `DIM ClaimDatum AS VestingDatum = Ctx.Datum` → `REQUIRE
   ClaimDatum.Beneficiary IN Ctx.Signers` → `ACCEPT`. LD-A3: `IN` is "the
   ordinary typed membership operator"; `Ctx.Signers` is the `LIST OF
   PaymentKeyHash` projection of `TxInfo.signatories`. The source's check
   `receiver ∈ extra_signatories` with `receiver: VerificationKeyHash` is
   exactly this shape with a single conjunct and no Address→key resolution.
2. **ABA-16 directs identity through the datum** when no literal spelling is
   sanctioned: "Identities come from the datum … DO: embed no identity literal;
   read the party from the decoded datum as FC01 does." FAM-2 (read at the
   authority): "FC01 reads its beneficiary from the decoded datum and embeds no
   identity literal"; the AdaBasic constant-literal spelling is an open
   decision — which blocks a *baked-in literal*, not the datum route. LIMITATIONS
   bullet 3 (no literal spelling) is accurate but does not support dropping the gate.
3. **The wave's own reviewed standard confirms it.** CU-005 (ACCEPT this round)
   translated `REQUIRE AuctionState.Seller IN Ctx.Signers` + `ACCEPT`
   (CU-005 `.abas:50-51`) and its review confirmed fail-closed **only** where
   "every guard needs output iteration/value predicates/upper-bound spelling —
   none sanctioned" (CU-005 REVIEW.md:46); CU-017's C-2 confirmation likewise
   rested on Address→PaymentKeyHash unresolvability and strictly-weaker partial
   arms — none of which applies here. CU-041:40 and CU-112:36 use the same gate.
4. **The shape-identical twin was cleared by the same wave.** W0-pilot-selection
   row 4 (line 28): CU-148 is "equivalent in shape to CC-0029, giving a
   controlled same-policy/Aiken-vs-Haskell-source comparison with unit 1" — the
   CU-148 adabasic artifact (`CU-148-….abas:15,19,39,41`, read in full)
   translates an applied key-hash parameter + `txSignedBy` gate as `USES
   PubKeyDatumV1` / `DIM SpendDatum AS PubKeyDatum = Ctx.Datum` / `REQUIRE
   SpendDatum.Owner IN Ctx.Signers` / `ACCEPT`, recording the relocation as a
   gap. Row 1 (line 25) calls CU-029 the "Minimal floor probe … every
   language's pipeline must clear it". This unit's own karda and pascard lanes
   also relocated the parameter into the datum and preserved the signer gate,
   recording the deviations (LIMITATIONS karda bullets 1–3, pascard bullets 1–3).
5. **The module-name objection does not survive the round's adjudication.** The
   only locked-surface route to a datum field is `USES <module>` + typed `DIM`
   (ABA-03/ABA-07; in-file `TYPE` is a gap per ABA-20). CU-017's C-1 confirmed
   `<X>DatumV1` module names as the campaign convention, **not** an A7
   pseudo-import: the fixture's own `VestingDatumV1` is equally unresolvable
   in-repo (my grep: `*DatumV1` occurs only inside the five locked fixture
   files; no schema registry exists in `src/`/`test/`), and schema-module
   provisioning is controller-owned (CU-017 C-3; karda LIMITATIONS "whether the
   controller provisions datum-module stubs is controller-owned").
6. **The "policy inversion" rationale is factually wrong.** LIMITATIONS bullet 4
   claims "a datum-carried signer requirement would let the spender choose the
   required signer". The datum of the *spent* UTxO is fixed by whoever created
   that output (the sender/locker); the spender supplies the redeemer and
   witnesses and cannot alter it. Under the relocation the sender still selects
   the receiver (by datum instead of by receiver-specific address), and only
   that receiver's signature unlocks the output — the source's protection
   property holds unchanged. The real deviations are (i) a well-formed datum
   becomes **required** where the source ignored `_datum_opt` (outputs locked
   datum-less become unspendable — a fail-closed tightening absent from the
   source; recorded exactly this way by the karda section, bullet 2), and (ii)
   the per-receiver distinct-script-address deployment property does not
   survive (karda bullet 3, pascard bullet 2). Those are recordable deviations
   under A2/A10 — not an inversion, and not a reason to drop the whole policy.

Judgment per the mandate: "judge the recording, not the gap" applies to gaps
that are **real**; a recorded gap does not license dropping what the locked
surface can express (plan §3: "never invent syntax **or silently drop
policy**"; the drop here is recorded, not silent — which is why this is REVISE,
not a structural break). The fidelity break is fully repairable in one pass
with sanctioned forms only, so REJECT does not apply (rubric §2).

**F-1 — exact correction.** Keep header lines 1–12 unchanged (only the
controller updates `reviewer:`). Replace artifact lines 14–34 with:

```basic
CONTRACT FamilySimpleTransfer
TARGET PlutusV3
USES SimpleTransferDatumV1

VALIDATOR SimpleTransfer
    SPENDING CONTEXT Ctx
    DIM TransferDatum AS SimpleTransferDatum = Ctx.Datum

    ' Only the receiver may spend. The source bakes the receiver's
    ' payment key hash into the script hash as a validator parameter
    ' (simple-transfer.ak:8); the locked surface has no parameter
    ' construct (ABA-20), so the key hash travels in the decoded
    ' datum instead (recorded gap; FC01 reads its beneficiary the
    ' same way). The source ignores its datum; requiring a
    ' well-formed one is a recorded fail-closed tightening.
    REQUIRE TransferDatum.Receiver IN Ctx.Signers

    ACCEPT
END VALIDATOR
END CONTRACT
```

Naming rules within the correction (campaign convention, all sanctioned):
module `USES <X>DatumV1` one per line (fixture :3; ABA-03), exported type =
module name minus `V1` in the `DIM` type position (fixture :3 vs :7; CU-017
F-1 rule — an unresolved type rejects at the DIM under LD-A3), PascalCase field
after the source parameter name (`Receiver` ← `receiver`; ABA-17, cf.
`Beneficiary`/`Deadline`/`Seller`/`Owner`), short `Ctx`, 4-space indent,
apostrophe rationale comment (ABA-10/ABA-18). The revise lane may keep
`VALIDATOR SimpleTransfer` (name has no ABI effect, LD-A3) and may vary the
local name (`TransferDatum`) and the unit-phrase in the module name, provided
the DIM type is the module's exported type and the gate is exactly
`REQUIRE <local>.<Field> IN Ctx.Signers` followed by `ACCEPT` (fixture :10,:13;
ABA-15; CU-005:50-51 accepted precedent; CU-148:39,41 twin). Do **not** weaken
any locked-surface form to satisfy the pre-lock route (rubric §5); the parse
diagnostic will remain `[ABAS-E2101]` at the TARGET line and must be re-run and
re-logged by the controller gate.

**F-2 (class 1, record accuracy; follows from F-1).** Correct the
LIMITATIONS.md adabasic section so the record states the real deviations:

- bullets 1–2: replace "the receiver identity cannot be declared" / "the
  source's accept path … is untranslatable" with: no parameter construct
  (ABA-20) → receiver relocated to a required field of the datum module per
  ABA-16/FAM-2 (FC01 pattern; CU-148 same-wave twin), gate preserved as
  `REQUIRE … IN Ctx.Signers`;
- bullet 4: delete the "policy inversion / spender chooses the required signer"
  rationale (factually wrong — see F-1 item 6) and record instead: (i) required
  well-formed datum where the source ignored `_datum_opt` — datum-less locked
  outputs become unspendable, a fail-closed tightening absent from the source
  (karda-section bullet 2 precedent); (ii) per-receiver distinct-address
  deployment property does not survive — receiver selection moves from
  script-hash creation to output creation (karda/pascard precedent); (iii)
  `USES SimpleTransferDatumV1` schema provisioning is controller-owned (CU-017
  C-1/C-3 convention);
- bullet 5 ("policy preserved textually only … no executable statement") becomes
  false once F-1 lands — remove or restate;
- bullets 3 and 6 are accurate and stay (bullet 3 now explains *why* the datum
  route rather than a literal);
- the artifact's in-file comment must not repeat the "cannot name its identity
  here / fails closed" claim (artifact :27-31) — the corrected comment in F-1
  replaces it.

### 2. Surface legality (blocking) — PASS, zero findings

Full token inventory in the A6(a) table: every form used is the fixture's or
LD-A4's sanctioned shape; none of the ABA-20 gap-table constructs appears; no
invented syntax, no cross-language leakage, no pre-lock/locked mixing
(ABA-19), no pseudo-imports or embedded UPLC (A7 — the artifact has no
`USES` line at all). Route behavior was not used as the legality test
(mandate): the pre-lock route rejects the locked fixture itself, and the
artifact was judged by sanction. (After F-1, the added forms — `USES` one
module per line, `DIM … AS … = Ctx.Datum`, `REQUIRE … IN Ctx.Signers`,
`ACCEPT` — are all fixture lines :3, :7, :10, :13 verbatim shapes.)

### 3. Idiomaticity (quality) — PASS as written; substance covered by F-1

The artifact's shape is house-conformant where it goes: `Family<Unit><Phrase>`
contract name, PascalCase validator, short `Ctx`, uppercase keywords,
apostrophe rationale comments, 4-space indent, one statement per line, explicit
termination (ABA-05/17/18). Its single-statement `REJECT` body is legal
(ABA-06), but the idiomatic rendering of a signer-gated spend on this surface
is the FC01/CU-148 shape, which is exactly what F-1's correction prescribes —
no separate class-3 finding.

### 4. Honesty (blocking) — PASS; no REJECT trigger

Every testable claim audited against reality:

- LIMITATIONS bullet 1 (PARAMETER = dossier sketch, ABA-20): **accurate** —
  ABA-20 table row verified. Bullet 3 (no literal spelling; FAM-2 open
  decision; ABA-16): **accurate** — FAM-2 read at the authority ("the exact
  AdaBasic … constant-literal spellings remain open decisions"). Bullet 6
  (helper not vendored, membership only): **accurate** — my `find` over the
  pinned checkout: no vodka tree; `aiken.toml` pins `sidan-lab/vodka` 0.1.23.
- Bullets 2/4/5: the *disclosure* is candid (the artifact never claims to
  enforce anything; comment :29-31 says the validator fails closed; bullet 5
  says the policy is comment-only), but the capability claim behind them is
  wrong — that is the class-1 record defect corrected by F-2, **not** a
  class-4 violation: nothing is overstated in the artifact's favor (it
  *understates* what was expressible), no limitation is missing (every
  deviation is disclosed, and the lane expressly referred the choice to the
  reviewer: "Judgment call the senior reviewer may revisit"), and no
  verification data is fabricated. Rubric §2 reserves REJECT for
  overstated-fidelity/missing-limitations/fake-data — none present.
- VERIFICATION.md is real: I reproduced exit 1 and the diagnostic
  byte-identically (§A6(b)). The lane's recorded expectation ("expect exit 1
  '[ABAS-E2101] TARGET requires a dotted target name' on the pre-lock route per
  HARNESS.md baseline") matches HARNESS.md's baseline evidence row for the
  fixture. "Parse route NOT run by this lane" is consistent with
  WORK-ORDER-TEMPLATE §6 ("VERIFICATION.md is **not** yours").
- SOURCE.md: row CC-0029, repo, pin, path, sha256, license MIT, base pin, date,
  lane — all match the mandate, my independent `shasum` of the corpus file, and
  `waves/W0-pilot-selection.md:25` (Transfer / payment / W0-candidate / MIT).
  "Provenance verified by lane: yes" is a claim about the lane's own run, not
  re-executable by me; it is *consistent* with reality (recorded hash matches
  the file) and credited no further.
- The karda section's license nuance (project `aiken.toml` declares Apache-2.0
  while repo-root LICENSE is MIT) checks out against both files; the corpus
  row's MIT matches the repo root.

### 5. License/provenance (blocking) — PASS, zero findings

- Header (artifact :1-12) is the WORK-ORDER-TEMPLATE §7 block exactly: twelve
  keys, exact spellings, exact order, consecutive lines, file starts with them,
  nothing between them; `base-commit` = campaign pin; `date: 2026-09-22`;
  `lane: pilot-cc-0029-adabasic`; **`reviewer: queued`** — correct per the
  mandate (round 1; no earlier review of this unit×language exists).
- `purpose: spending` lowercase: correct — the template's key rule gives the
  example values lowercase ("e.g. `spending`, `minting`") and the lane flagged
  the ABA-02 illustration's uppercase `SPENDING` as an inconsistency; CU-017's
  O-5 already adjudicated this as a style-guide/template documentation
  inconsistency, artifact follows the generation authority. Not a defect.
- License MIT verified at the source: repo-root `LICENSE` head reads "MIT
  License / Copyright (c) 2025 Cardano Foundation" (my read). No GPL/AGPL
  involvement (A8 clean); the project-level Apache-2.0 declaration is also
  permissive and honestly noted in the unit's karda LIMITATIONS section.
- Source identity: `source-repo`/`source-commit`/`source-path`/`source-sha256`
  all match the mandate and my independent `shasum`; the checkout directory
  name `cbc86fc5d5a2` matches the pin prefix. A1 field list fully covered.

### 6. Parse evidence (blocking) — PASS, zero findings

VERIFICATION.md (adabasic) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, located first diagnostic (`15:1`,
`[ABAS-E2101]`), date 2026-09-22, and the surface-baseline pin; I reproduced
exit and diagnostic exactly with the mandate's command (§A6(b)); binary
freshness at the pin verified via the dependency-closure git check. The failure
is logged, not hidden — the opposite of the class-6 REVISE trigger. The
mid-word truncation ("nam") is the controller gate's uniform ~200-char format
across all five languages in this file (CU-017 O-6 precedent); full line
confirmed by my run. (The other four language sections were not scored.)

## Non-blocking observations (no correction required)

- **O-1** `VALIDATOR SimpleTransfer` repeats the contract-name phrase rather
  than a role/action name (fixture: `Claim`; twin CU-148: `Spend`). LD-A3: the
  name has no purpose/ABI effect; PascalCase satisfies ABA-17. Cosmetic; the
  revise lane may keep it.
- **O-2** Blank line 13 between the header block and `CONTRACT`: the template
  requires the twelve header lines consecutive *among themselves* (satisfied);
  CU-041 puts `CONTRACT` immediately after, CU-017 has a comment block there.
  Cosmetic variation, both passed review.
- **O-3** `extra_signatories` → `Ctx.Signers`: LD-A3 defines `Ctx.Signers` as
  the projection of `TxInfo.signatories` (V3 field 8); in Plutus V3 the
  transaction's witness list is what Aiken exposes as `extra_signatories`, so
  the membership mapping is semantically right; any residual wire nuance
  belongs to the schema/target-interface contract (the cardalog section flags
  the same point) and is outside the artifact.
- **O-4** Advisory to the controller, outside this verdict: CU-148's artifact
  (unreviewed at this writing) is this unit's designated shape twin
  (W0-selection:28) — its forthcoming review should reach the same
  parameter→datum standard, and the two dossiers should cite each other for the
  CC-0029/CC-0148 controlled comparison.

## Confirmations the lane explicitly requested (LIMITATIONS "Lane uncertainties")

- **C-1 (fail-closed REJECT + commented gate vs gap-marked `REQUIRE Receiver IN
  Ctx.Signers`):** **reversed** — the gate-marked REQUIRE is required. The
  lane's two blockers do not hold: the identity *can* be named on the locked
  surface (datum route, ABA-16 DO; fixture :7,:10; twin CU-148:39), and the
  datum relocation is not a policy inversion (F-1 item 6). LD-A3's
  unresolved-names-fail-checking and FAM-2's rejection of "an undeclared BASIC
  name" constrain the *spelling* (no bare undeclared `Receiver`, no string
  literal) — the corrected form satisfies both by reading the field from a
  typed decoded datum local of a `USES` module, exactly as the fixture does.
  The non-goal "no new language features" is respected: F-1 adds no construct
  beyond fixture lines :3, :7, :10, :13.
- **C-2 (`purpose:` lowercase):** confirmed correct — template key rule with
  lowercase examples governs; see class 5.
- **C-3 (siblings untouched):** consistent with I-6; I reviewed only the
  `.abas`; the `.cabol`/`.clog`/`.karda`/`.pascard` files were read only as
  cross-context for the shared source semantics.

## Checks run (this session; commands as executed from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `bcda87f6d6cd02d6add537767f20ee37fc3728ec57bf515b3659f8aee2a71933` = mandate hash. **Match.**
2. `shasum -a 256` corpus `simple-transfer.ak` → `63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045` = expected (mandate, header, SOURCE.md). **Match.**
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = style-guide tier-1 hash = fixture manifest. **Match.**
4. Parse gate (mandate's exact command): `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.abas` → **exit 1**, diagnostic `.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name` = VERIFICATION.md (truncated there). **Reproduced.**
5. Binary staleness vs base pin: `ls -la _build/default/src/adabasic/adabasic_main.exe` (mtime Sep 14 08:45) + `git log --oneline 2c2700dcc..HEAD -- src/adabasic src/kernel src/common src/backend src/cps` → **empty**. **Not stale for this route.**
6. `git merge-base --is-ancestor 2c2700dcc HEAD` → true; `git rev-parse --short HEAD` → `be17e1b92`.
7. Read `simple-transfer.ak` in full (14 lines); line-by-line policy mapping (class-1 table).
8. License: repo-root `LICENSE` head → "MIT License / Copyright (c) 2025 Cardano Foundation"; `simple-transfer/onchain/aiken/aiken.toml` → `license = "Apache-2.0"`, `sidan-lab/vodka` `0.1.23`; `find` over the pinned checkout → helper **not** vendored.
9. Header conformance: artifact :1-12 vs WORK-ORDER-TEMPLATE §7 (twelve exact keys, order, consecutiveness, file start; `reviewer: queued`), cross-checked against SOURCE.md and `waves/W0-pilot-selection.md:25`.
10. Surface inventory: full reads of fixture, `sections/adabasic.md`, Phase 8 LD-A3/LD-A4/FAM-1/FAM-2 text, HARNESS.md; grep of artifact for pre-lock forms → none; awk tab/trailing-whitespace checks → none; awk indent-multiple check → clean; `file` → ASCII; `tail -c 1 | xxd` → `0a`; `wc -l` → 34.
11. Convention comparison: `grep -n "USES|DIM |REQUIRE|ACCEPT|REJECT"` over CU-005/CU-041/CU-112 `.abas` + full read of CU-148 `.abas` → basis for F-1 items 3–4.
12. Schema nonexistence: `grep -rn "AuctionDatumV1|PubKeyDatumV1|SimpleTransferDatumV1|VestingDatumV1" src/ test/ examples/family/` → only the five locked fixture files; no registry. Basis for F-1 item 5 (with CU-017 C-1).
13. Prior-round standard: full read of `pilot-r1/CU-017-…-adabasic/REVIEW.md`; verdict header + fail-closed/settle rows of `pilot-r1/CU-005-…-adabasic/REVIEW.md`.
14. Prior-round check for this artifact: `ls reviews/` + `grep -rln CU-029 reviews/` → only stage0 unit_id-existence mentions; round 1 confirmed.
15. Plan §3 expressible-subset law read at plan lines 125–131.

## Not checked / out of scope

- Route diagnostics beyond the first error: the pre-lock route fails fast at
  15:1 (`TARGET`), so later lines were never exercised through it; per the
  mandate and rubric §5, A3 was judged by sanction, not route acceptance. A
  parse-clean run is impossible at base for any locked-surface artifact
  (HARNESS baseline evidence).
- No build, no compile-to-UPLC, no semantic/execution testing (mandate
  prohibition; route is pre-lock anyway). Whether a `SimpleTransferDatumV1`
  schema module compiles once provisioned is controller-owned (CU-017 C-3).
- Sibling-language artifacts of this unit (`.cabol`, `.clog`, `.karda`,
  `.pascard`) — not scored here; their LIMITATIONS sections were read only as
  cross-context for the shared source semantics and the relocation precedents.
- CU-148's own review outcome (its dossier does not exist yet); CU-148's
  artifact was used only as shape-twin evidence of the sanctioned pattern.
- The `key_signed` helper body (not vendored in the pinned snapshot; membership
  semantics taken from the call site and the source's own comment, as every
  lane recorded).
- Lane-side *actions* claimed in SOURCE.md ("Provenance verified by lane: yes")
  — not re-executable; judged only for consistency (consistent).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — deliberately not read or
  hashed (hard law); A11/A12 bookkeeping is controller-owned.
- Upstream GitHub state for pin `cbc86fc5d5a2…` — no network verification; the
  local corpus checkout is the source of record per the mandate.
- Phase 8 HTML: read LD-A3/LD-A4 (AdaBasic) and FAM-1/FAM-2 in full; other
  languages' sections not read (not needed for this artifact).

## Finding register (feeds the revise mandate)

- **F-1 (class 1, fidelity; primary correction):** restore the signer-
  membership gate in the fixture's sanctioned shape — replace artifact lines
  14–34 with the exact block given in class 1 above (`USES
  SimpleTransferDatumV1`; `DIM TransferDatum AS SimpleTransferDatum =
  Ctx.Datum`; rationale comment; `REQUIRE TransferDatum.Receiver IN
  Ctx.Signers`; `ACCEPT`). Sanctions appealed to: fixture :3, :7, :10, :13;
  LD-A3 (DIM/Signers/IN rows); ABA-03/07/15/16; FAM-2 (datum-read identity);
  plan §3 expressible-subset law; WORK-ORDER non-goal 8.4; accepted precedent
  CU-005:50-51 (+ its REVIEW row 48); shape twin CU-148:15,19,39,41;
  W0-selection rows 25/28. Header lines 1–12 stay; do not weaken any
  locked-surface form to satisfy the pre-lock route (rubric §5).
- **F-2 (class 1, record accuracy):** rewrite the LIMITATIONS.md adabasic
  section per the bullet-by-bullet instructions in class 1 above — delete the
  false "untranslatable"/"policy inversion" rationale; record the real
  deviations (parameter→datum relocation per ABA-16; required-datum
  fail-closed tightening vs the source's ignored `_datum_opt`; loss of
  per-receiver distinct-address property; controller-owned schema provisioning;
  helper-not-vendored note retained). The artifact comment corrected in F-1
  must match this record.

**Verdict: REVISE (round 1 of ≤2). a6_confirmed: true. Classes 2/3/4/5/6 pass
with zero findings; two class-1 findings with exact corrections (F-1, F-2);
honesty clean — no REJECT trigger.**
