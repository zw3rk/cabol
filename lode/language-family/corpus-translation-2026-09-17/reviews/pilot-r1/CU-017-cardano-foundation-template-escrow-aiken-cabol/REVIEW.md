# REVIEW — CU-017-cardano-foundation-template-escrow-aiken x cabol

**VERDICT: REVISE** (rubric §2: any class-2 finding ⇒ `REVISE`; **a6_confirmed: false**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol`
- Artifact sha256: `ce655b9e84ca6dbde667d43fdfbc2b2a1aab0aa6c29a5db76bbfe8ea6efc7354` — **matches the ask's pin**; verified this session with `shasum -a 256` (checks run §1).
- Corpus row: CC-0017 — "Cardano Foundation template — Escrow (Aiken)", canonical use case Escrow, script purpose **Spending**, Aiken. Verified against the corpus of record this session: `catalogue/tables/contract_catalogue.jsonl` row `CC-0017` and `manifest/contract-files.jsonl` row `CF-0003669` (checks run §7). I did **not** read any campaign ledger (`units.jsonl`, `catalogue-map.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `campaign.lock.json`, `STATUS.md`) — my ask forbids touching them, so the row metadata above comes from the corpus of record and the ask, not from the campaign registry.
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `escrow/onchain/aiken/validators/escrow.ak`, sha256 `b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36` — **verified by my own `shasum -a 256`** and cross-checked against the corpus manifest row (`sha256` field identical, `size_bytes` 6786 = `wc -c` of the local file). Read IN FULL (169 lines).
- Campaign: corpus-idiomatic pilot review round 1 (plan T-14), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in repo history (`git cat-file -t` → `commit`; `git log -1` → 2026-09-18 "review(stage0): accept finite R4 exit correction"). Review HEAD this session: `be17e1b922700e86446c72d18dab1e38dbaa5990`.
- Reviewer lane: `reviewer cu-017 x cabol`. Author lane (artifact header line 11): `pilot-cc-0017-cabol` — reviewer ≠ author (plan I-6, L-5).

## Reviewer identity and bias control

Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning **xhigh**; date 2026-09-22 (session continued into 2026-09-23); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; pilot review round 1 (campaign plan T-14).

The translator's self-report is not in the repo and was **not** requested or reconstructed. `SOURCE.md` and `LIMITATIONS.md` were treated as controller-assembled claims and audited against the artifact, the source, the authorities and the route; nothing in them was credited as proof (plan §9 bias control). Where a claim could not be tested from the repo (e.g. "Provenance verified by lane: yes"), that is stated as not auditable rather than accepted.

I read two prior campaign review dossiers (`reviews/smoke-cu041-*`, `reviews/pilot-r1/CU-005-…-cabol/REVIEW.md`) **only** to keep verdict conventions consistent across the campaign and to audit the artifact's own "CU-041 precedent" citations. Every technical claim below rests on files or commands I ran this session; no prior verdict is used as evidence of sanction.

## Why REVISE, in one paragraph

Fidelity, honesty, license/provenance and parse evidence are all clean: the artifact is a faithful, strictly-never-stronger translation of `escrow.ak`'s state discipline and signature policy, every dropped check is recorded in `LIMITATIONS.md` with accurate source line citations, the header carries every A1 field with a hash I re-verified, and the recorded parse failure reproduces byte-for-byte. But the artifact dispatches with **`EVALUATE MATCHING <name> OF <name> OF <name>`** at four sites (lines 122, 141-142, 155-156, 178-179). A qualified scrutinee is sanctioned by nothing: the only `EVALUATE MATCHING` production takes a bare `IDENTIFIER` (`src/parser/parser.mly:1625`), the AST field is `scrutinee : identifier` with `type identifier = string` (`src/common/ast.ml:183`, `:29`) so an `OF` chain is not even representable, GRAMMAR §5:129 is bare, CBL-15's DO is bare (FC05:68), and all 16 shipped `.cabol` files plus every inline fixture use a bare name. It is also not a *locked-surface* form, so it is not covered by the A6 pending-route carve-out and not in the Phase 8 CABOL migration scope. That is a class-2 break ⇒ `REVISE`, and it forces `a6_confirmed: false`. The remaining corrections are small and local; none changes policy.

## Corrections required (revise round 1 packet)

Each correction states the exact replacement text. All proposed lines were machine-checked this session to fit COBOL fixed columns (comments `*` in col 7, statements Area B col 12+, ≤72 columns) — see checks run §12. **No correction may alter policy**: the fidelity mapping below must still hold after the revision.

### R1 — class 2 (blocking): bare `EVALUATE MATCHING` scrutinees (4 sites)

Replace the qualified subjects with the unique bare data names. Name uniqueness was verified this session: `REDEEMER` is declared once (line 100), `ESCROW-DATUM` once (line 109); the only repeated data name in the file is `FILLER` (×14, by design) — checks run §11. Bare-name resolution of nested LINKAGE/WORKING-STORAGE items is the attested pattern (FC05:68 `EVALUATE MATCHING VAULT-DATUM` for a level-10 item under `SCRIPT-INFO`; `test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol:26` `EVALUATE MATCHING TAG-REDEEMER`, parsed **exit 0** this session).

- **line 122** — `           EVALUATE MATCHING REDEEMER OF SCRIPT-CONTEXT`
  → `           EVALUATE MATCHING REDEEMER`
- **lines 141-142** — `           EVALUATE MATCHING ESCROW-DATUM` / `               OF SPENDING-INFO OF SCRIPT-CONTEXT`
  → one line: `           EVALUATE MATCHING ESCROW-DATUM`
- **lines 155-156** — same replacement as 141-142.
- **lines 178-179** — same replacement as 141-142.

The qualified path may stay in the adjacent col-7 comment (e.g. `*    (ESCROW-DATUM of SPENDING-INFO of SCRIPT-CONTEXT)`), which is where LOCK documents its own boundary (`LOCK:9`, `:33`, `:39`).

Note for the lane: the line-splitting flagged as LIMITATIONS uncertainty (7) is *not* the issue — the lexer treats newlines as whitespace (`src/parser/lexer.mll:118`), so lines 141-142 tokenize as one qualified subject. The qualification itself is the defect.

### R2 — class 2 (blocking, recording): record the TAG-less `OPTIONAL` spelling as an authority gap

Artifact line 109 declares `             03 ESCROW-DATUM   USAGE DATA OPTIONAL.` with **no `TAG n`**, because the payload is a two-constructor sum (`Initiation` | `ActiveEscrow`, `escrow.ak:19-27`) and `TAG` would assert one constructor. The reasoning is disclosed in-file (lines 106-108) and the choice is the conservative one — I verified the alternatives break fidelity: `USAGE DATA TAG 0 OPTIONAL` would reject the `ActiveEscrow` arm (Phase 8: "The payload must then match VESTING-DATUM TAG 0"), and dropping `OPTIONAL` would lose the `Option<EscrowDatum>` envelope the source declares (`escrow.ak:37`). **The declaration should stay as it is.**

What is missing is the A2/A10 record: the Phase 8 authority lists this exact area as an *open decision*, so the campaign must route it rather than discover it at the integration gate. Phase 8, section "Open decisions outside the locked fixtures": *"Define CABOL's general nested OPTIONAL payload spelling beyond the one locked VestingDatum shape."* (extracted text line 1074-1075 of `PHASE8-DESIGN-ACTIONS.html`), together with LD-C3's *"OPTIONAL is an independent CABOL data clause; it does not replace USAGE or TAG"* and *"OPTIONAL on VESTING-DATUM accepts exactly Nothing = Constr 1 [] or Just = Constr 0 [payload]. The payload must then match VESTING-DATUM TAG 0."* (extracted 476, 471-473).

Add to `LIMITATIONS.md`, `## cabol` bullet list (suggested text, adjust wording freely):

```
- Maybe-of-sum spelling: ESCROW-DATUM is declared `USAGE DATA OPTIONAL` with no
  `TAG n` (artifact 106-109) because the payload is the two-constructor
  EscrowDatum sum (escrow.ak 19-27); a TAG would assert one constructor and
  reject the other arm. This is the "general nested OPTIONAL payload spelling
  beyond the one locked VestingDatum shape" that PHASE8-DESIGN-ACTIONS.html
  lists under "Open decisions outside the locked fixtures" — the spelling is
  undefined at the base commit and needs a grammar-gate ruling, not a lane fix.
```

and, in the same file's cabol "Lane uncertainties for the reviewer" list, extend item (3) to name the TAG omission explicitly (it currently mentions only "an OPTIONAL-wrapped subject").

### R3 — class 3 (quality): use the attested omission-guard polarity and bare subject

Artifact lines 116-119 guard with `IF ESCROW-DATUM OF SPENDING-INFO OF SCRIPT-CONTEXT IS OMITTED / REJECT BECAUSE …  / END-IF.` and then read the datum in the fall-through. Two problems, both cheap to fix:

1. **Polarity/dominance.** Phase 8 LD-C3: *"Payload fields are available only on paths dominated by `IS NOT OMITTED`. FC01's ELSE branch rejects absence; another policy may handle or accept absence explicitly."* (extracted 480-482). The early-guard form is therefore *permitted* in principle, and `IS OMITTED` is a sanctioned condition (*"IS OMITTED is true only for a valid Nothing"*, extracted 479) — but the only attested spelling is LOCK:47-55's `IS NOT OMITTED … ELSE REJECT … END-IF`, and "IS OMITTED flow narrowing" is still an open implementation invariant (extracted 1037-1038). Using the attested shape removes the dependency.
2. **Qualified subject on a pending condition.** `OMITTED` does not exist in the current lexer/parser at all (`grep -n "OMITTED" src/parser/parser.mly src/parser/lexer.mll` → no hits), so the only evidence for the condition's shape is LOCK:47's **bare** `IF VESTING-DATUM IS NOT OMITTED`. A qualified subject on that condition is unattested.

Replace artifact lines 113-132 (the comment block plus guard plus dispatch plus `ACCEPT.`) with:

```
      *
      *    A spending datum is required (Aiken: expect InlineDatum on
      *    the spent input). The redeemer constructor is dispatched
      *    inside the datum-present branch (LOCK:47-55 shape).
           IF ESCROW-DATUM IS NOT OMITTED
               EVALUATE MATCHING REDEEMER
                   WHEN CONSTR 0 (RD-RECIPIENT, RD-RECIPIENT-ASSETS)
                       PERFORM VALIDATE-DEPOSIT
                   WHEN CONSTR 1 ()
                       PERFORM VALIDATE-CANCEL
                   WHEN CONSTR 2 ()
                       PERFORM VALIDATE-COMPLETE
                   WHEN OTHER
                       REJECT BECAUSE
                           "ESCROW REDEEMER NOT RECOGNISED"
               END-EVALUATE
               ACCEPT
           ELSE
               REJECT BECAUSE "SPENDING DATUM IS REQUIRED"
           END-IF.
```

Policy is unchanged (same reject literal, same three arms, same fall-through `ACCEPT`), and every path still ends in `ACCEPT` or `REJECT` (CBL-07).

### R4 — class 3 (recommended): bare `CONTAINS` subjects, or record the gap

Lines 161-163 and 182-184 use `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS … OR/AND … CONTAINS …`. Status: **documented but unimplemented**. GRAMMAR §6:165 does sanction a qualified subject (`<identifier> [ <qualified-reference> ] CONTAINS <operand>`), and the campaign has an accepted precedent for exactly this spelling (CU-041 artifact line 76-77, ACCEPTed with a6 confirmed in `reviews/smoke-cu041-r2-…/REVIEW.md:72`, which cites the same grammar line). But the implemented production is `condition_term: | id1 = IDENTIFIER CONTAINS op = operand` (`src/parser/parser.mly:2078`) — bare subject only, no `qualified_chain` slot (contrast `operand:` at `parser.mly:2164`, which does have one) — and all 12 shipped `CONTAINS` sites in the repo use a bare subject (FC03:54 `IF TX-SIGNATORY CONTAINS SIGNATORY(WS-IDX)`, `examples/complex/treasury.cabol:86`, `test/contracts/multisig.cabol:86`, …; survey in checks run §9). Qualified `CONTAINS` subjects are also absent from the Phase 8 CABOL migration scope (extracted 1031-1039) and from the migration dossier (no `EVALUATE MATCHING`/`scrutinee` mention anywhere under `lode/language-family/locked-surface-migration-2026-09-14/`; the ledger's single `CONTAINS` hit is an unrelated `contract_id` string).

Preferred fix — the FC03-attested bare form (`SIGNATORY` is declared once, line 90):

- lines 161-163 →
```
                   IF SIGNATORY CONTAINS AC-INITIATOR OR SIGNATORY
                           CONTAINS AC-RECIPIENT
                       ACCEPT
```
- lines 182-184 →
```
                   IF SIGNATORY CONTAINS AC-INITIATOR AND SIGNATORY
                           CONTAINS AC-RECIPIENT
                       ACCEPT
```
(rest of each `IF` unchanged). `AND`/`OR` composition of conditions is grammar-legal (GRAMMAR §6:168) and implemented (`parser.mly:2070-2073` `CondAnd`/`CondOr`).

If the lane/controller prefers campaign consistency with CU-041 and keeps the qualified spelling, then instead add a cabol entry to `LIMITATIONS.md` recording that GRAMMAR §6:165 documents a qualified `CONTAINS` subject while `parser.mly:2078` implements a bare one and the Phase 8 CABOL migration scope does not list it — so the form is pending-route for a second, non-locked reason. **One of the two must happen**; silently keeping an unimplemented form is what A6 forbids crediting.

### R5 — class 3 (recording): two unattested combinations belong in the uncertainty list

The lane's uncertainty list (LIMITATIONS.md cabol, line 35) is good but misses two combinations I could not attest anywhere in the repo:

1. **`PERFORM <paragraph>` inside an `EVALUATE MATCHING` arm** (artifact 124, 126, 128). Legal by composition — arms take `nonempty_list(statement)` (`parser.mly:1641`) and `statement` includes `perform_statement` (`parser.mly:1568`) — and sanctioned in kind by CBL-16 ("PERFORM paragraph for sub-checks", FC03:61). But no shipped `.cabol` file and no inline fixture in `test/*.ml` combines them: I scanned all 16 `.cabol` files containing `EVALUATE MATCHING` and the 4 `.ml` files with inline fixtures (checks run §10); the only hit repo-wide is this artifact.
2. **Datum reads inside `PERFORM`ed sub-paragraphs** (141-147, 155-171, 178-193): after R3 the *entry* paragraph's dispatch is dominated by `IS NOT OMITTED`, but the three sub-paragraphs read `ESCROW-DATUM` across a `PERFORM` boundary. Whether the post-lock narrowing is intra-procedural only is not stated by the authority (extracted 480-482, 1037-1038).

Suggested addition to the cabol uncertainty list:

```
(8) PERFORM-paragraph inside an EVALUATE MATCHING arm is grammar-legal
(parser.mly:1641 arms take nonempty_list(statement); :1568 statement includes
perform_statement) and CBL-16-sanctioned in kind, but unattested in any shipped
.cabol or inline fixture; (9) the three PERFORMed sub-paragraphs read
ESCROW-DATUM across a PERFORM boundary, so if post-lock IS-NOT-OMITTED narrowing
is intra-procedural only, the datum dispatch must be inlined into the entry
paragraph's dominated branch (would need re-flow to stay inside col 72).
```

Keeping the `PERFORM` structure is fine — it is the more readable, CBL-16-sanctioned shape and inlining three nested `EVALUATE MATCHING` blocks would fight the 72-column limit. The point is that the risk is recorded, not hidden.

## Class 1 — Fidelity: **PASS** (blocking class, no finding)

Source read IN FULL this session (169 lines, sha256 verified). Policy mapping — every policy-bearing literal, branch, operator and state transition, with its disposition:

| Source (`escrow.ak`) | Disposition | Evidence |
|---|---|---|
| `EscrowDatum` sum: `Initiation{initiator, initiator_assets}` (20), `ActiveEscrow{initiator, initiator_assets, recipient, recipient_assets}` (21-26) → Constr 0 / Constr 1 | **Expressed exactly**, field order and arity preserved | banner 33-39; binds `WHEN CONSTR 0 (IN-INITIATOR, IN-INITIATOR-ASSETS)` (143, 157) = 2 fields; `WHEN CONSTR 1 (AC-INITIATOR, AC-INITIATOR-ASSETS, AC-RECIPIENT, AC-RECIPIENT-ASSETS)` (159-160, 180-181) = 4 fields in declaration order |
| `EscrowRedeemer`: `RecipientDeposit{recipient, recipient_assets}` / `CancelTrade` / `CompleteTrade` (29-33) → Constr 0/1/2 | **Expressed exactly**, incl. nullary arms and the 2-field payload bind (arity is thus enforced as the source's typed decode enforces it) | banner 40-42; arms 123, 125, 127 |
| `spend(_datum: Option<EscrowDatum>, …)` — datum is `Option` (37) | **Expressed** as the locked `OPTIONAL` Maybe envelope | artifact 109; Phase 8: `OPTIONAL` "accepts exactly Nothing = Constr 1 [] or Just = Constr 0 [payload]" |
| `expect Some(own_input) = find_input(inputs, input)` + `expect InlineDatum(raw_input_datum)` (43-44, 53, 98, 141) | **Narrowed, recorded**: artifact requires the purpose-resolved datum present (116-119) | LIMITATIONS cabol line 28 ("identical for inline inputs, witness-datum inputs indistinguishable") — accurate |
| RecipientDeposit: `expect Initiation` on the input datum (55-56) | **Expressed** | 141-147: `WHEN CONSTR 0 → ACCEPT`, `WHEN OTHER → REJECT BECAUSE "DEPOSIT REQUIRES INITIATION STATE"` |
| RecipientDeposit: **no signature check** — "Anyone can call this" (46-50) | **Expressed faithfully** (no signer condition invented) | 134-147 contain no `VALIDATE SIGNATURE`/`CONTAINS`; banner 24-26 states it |
| RecipientDeposit: `expect ([input],[output])` via `inputs_at`/`outputs_at` (51-52) | Recorded gap | LIMITATIONS line 26 (cites 51-52, 96-97, 139-140 — verified accurate) |
| RecipientDeposit: output-datum `ActiveEscrow` continuation + 4 equalities `out_initiator==initiator`, `out_recipient==recipient`, both `from_asset_list` bundle equalities (53-86) | Recorded gap; input-side precondition kept instead | LIMITATIONS lines 25, 27 (cites 64-75, 53-86, 55-56 — verified accurate); artifact banner 44-53, in-arm comment 136-140 |
| RecipientDeposit: `value_geq(output.value, input.value |> merge(recipient_assets))` (80-85) | Recorded gap (CBL-25: no value arithmetic / no Data introspection beyond the shipped catalogue) | LIMITATIONS line 24 (cites 80-85 — accurate) |
| CancelTrade/Initiation: `expect Some(pub_key) = address_pub_key(initiator); key_signed(extra_signatories, pub_key)` (101-104) | **Expressed** as a single-signer membership check | 157-158 `WHEN CONSTR 0 (…) VALIDATE SIGNATURE OF IN-INITIATOR` (CBL-17; FC05:75 / FC07:37 form) |
| CancelTrade/ActiveEscrow: `one_of_keys_signed(…, [initiator, recipient])` — **either** party (126-131) | **Expressed as a disjunction** (not tightened) | 161-168 `IF … CONTAINS AC-INITIATOR OR … CONTAINS AC-RECIPIENT THEN ACCEPT ELSE REJECT` — the source's `one_of_keys_signed` is preserved exactly; contrast the sibling pascard/cardalog lanes, which tightened to both-signed and recorded it |
| CancelTrade/ActiveEscrow: `get_all_value_to` + 2 × `value_geq` repayment of both deposits (112-123) | Recorded gap | LIMITATIONS line 24 (cites 112-123 — accurate) |
| CancelTrade: `expect ([input], [])` own-address isolation (96-97) | Recorded gap | LIMITATIONS line 26 |
| CompleteTrade: `expect ActiveEscrow` (142-147) | **Expressed** | 178-193: `WHEN CONSTR 1 (…)`, `WHEN OTHER → REJECT BECAUSE "COMPLETE REQUIRES ACTIVE ESCROW STATE"` |
| CompleteTrade: `all_key_signed(…, [initiator, recipient])` — **both** (156-160) | **Expressed as a conjunction** | 182-189 `IF … CONTAINS AC-INITIATOR AND … CONTAINS AC-RECIPIENT` |
| CompleteTrade: crossed bundles `initiator_received >= recipient_assets`, `recipient_received >= initiator_assets` (148-153) | Recorded gap | LIMITATIONS line 24 (cites 148-153 — accurate); banner 175-177 |
| `address_pub_key` + `expect Some` on full `Address` parties (102, 124-125, 154-155) | Recorded narrowing to `PIC X(28)` payment-key hashes | LIMITATIONS line 29 (cites 102, 124-125, 154-155 — accurate); banner 54-56 |
| `else(_) { fail }` — non-spending purposes (166-168) | **Expressed** by the locked purpose boundary + `WHEN OTHER` rejects | artifact 102 `02 SPENDING-INFO USAGE DATA TAG 1.`; LIMITATIONS line 31 (cites 166-168 — accurate); Phase 8: "TAG 1 on SPENDING-INFO is the one purpose declaration" |
| `MValue = Pairs<PolicyId, Pairs<AssetName, Int>>` (16-17); `use` imports (1-8); `pub type` decls (16-33) | Recorded: bundles bound opaque and never compared; no imports/type aliases (A3, CBL-24, CBL-25) | LIMITATIONS lines 25, 33 |
| Aiken `expect`/`fail` carry no messages | Recorded addition: 7 distinct `REJECT BECAUSE` literals | LIMITATIONS line 30; literals at 118, 130, 146, 167, 170, 188, 192 — all distinct (CBL-07) |

**No silent simplification** — every dropped check has a `LIMITATIONS.md` entry, and every source line range cited there (24-33) and in the artifact banner (26, 29, 31, 44-53) was checked against `escrow.ak` and is accurate.
**No silent strengthening** — each arm is weaker-than-or-equal to the source: Deposit keeps only the Initiation precondition; Cancel/Initiation keeps exactly the initiator signature; Cancel/ActiveEscrow keeps the *disjunction* (the source's `one_of_keys_signed`) and drops the repayments; Complete keeps the conjunction and drops the crossed-value checks. Nothing adds a signer, a deadline or an amount the source does not require (CBL-26 ban on strengthening; A2).
**Purpose never swapped (A9)** — the corpus row records `Script purpose: Spending`; the source is a `spend` validator with `else(_) { fail }`; the artifact hosts the spending boundary (`TAG 1` on `SPENDING-INFO`, line 102) and states `* purpose: spending` in the A1 banner (line 8). Single-purpose source, so no dual-purpose recording question arises.
**Expressibility gaps are genuine**: CBL-25 lists no value arithmetic/money comparison beyond `S9(18) COMP-5` integers, no whole-record structural equality, and "arbitrary Data introspection beyond the shipped intrinsic catalogue … treat as a gap"; the locked projection deliberately leaves `outputs`, `fee`, `mint` opaque (`FILLER USAGE DATA`, artifact 84-86 = LOCK:14-16), and Phase 8 states a policy reading another field "must add that field's checked view explicitly" (extracted 147-148). So the value/output/bundle gaps are real surface limits, not lane shortcuts, and CBL-26's prescribed handling (translate the expressible subset, record the rest) is what happened.

## Class 2 — Surface legality: **FAIL** (blocking) — findings R1, R2

Form-by-form inventory. Authorities re-verified this session: LOCK `test/family/locked_fc01/family_vesting_claim.cabol` sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` (matches the style-guide pin); `PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` (matches the style guide's `454ed2ab…f9bf4`).

| Artifact form (line) | Status | Sanction / evidence |
|---|---|---|
| A1 banner before `IDENTIFICATION DIVISION.` (1-12), `CONTRACT-ID.`/`AUTHOR.`/`DATE-WRITTEN.` (13-16), descriptive banner (17-56) | ✓ | CBL-03; banner-before-IDENTIFICATION is the campaign header convention — CU-041:1-16 identical layout, accepted through smoke round 2 |
| No `SCRIPT-PURPOSE.` anywhere; purpose in banner line 8 + `TAG 1` boundary | ✓ | CBL-04 as corrected; Phase 8 verbatim: "SCRIPT-PURPOSE cannot accompany this linkage description", "TAG 1 on SPENDING-INFO is the one purpose declaration"; `grep -c "SCRIPT-PURPOSE"` → **0** |
| Four divisions in order + `END CONTRACT CU-017-ESCROW.` (13, 58, 62, 111, 195) | ✓ | CBL-01; LOCK:1-6, 56 |
| Fixed columns: divisions/sections/paragraphs col 8 (lead 7), statements col 12+ (lead 11), level numbers 01→col 8, 02/05→col 11, 03→col 14, 04→col 17, col-7 `*` comments, `*>` inline tails, no tabs | ✓ | CBL-02/CBL-23/LD-C1; mechanical scan found **zero** column anomalies and exactly one line >72 cols (checks run §8) |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (60) | ✓ | CBL-05; LOCK:5 |
| Locked tagged LINKAGE projection (80-105): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, `02 TX-INFO USAGE DATA TAG 0.`, 7 `FILLER USAGE DATA.` + `*>`, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`, 7 more FILLERs, `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.`, `03 SPENDING-REF USAGE DATA TAG 0.` with `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` | ✓ | CBL-09; **byte-identical to LOCK:10-37** except two blank separator lines removed (unified diff this session, checks run §6). All 16 TxInfo positions present and in order, no renumbering, no dropped field, ordered children only (no `FIELD-INDEX` mixing — Phase 8 extracted 438-439); arities 3/16/2/2 match Phase 8's FC01 profile (extracted 142-144) |
| `03 ESCROW-DATUM USAGE DATA OPTIONAL.` with no `TAG` and no payload children (106-109) | **R2** — spelling itself defensible, but it sits in an area Phase 8 lists as an *open decision* and it is not recorded in `LIMITATIONS.md` | Phase 8 extracted 1074-1075, 471-476; in-file reasoning at 106-108 is correct and honest |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-noun paragraphs `VALIDATE-ESCROW`/`-DEPOSIT`/`-CANCEL`/`-COMPLETE` (111-112, 134, 149, 173) | ✓ | CBL-06/CBL-20; LOCK:45-46 |
| `IF … IS OMITTED → REJECT BECAUSE … END-IF.` early guard (116-119) | **R3** — legal (`IS OMITTED` sanctioned, Phase 8 extracted 479, 481-482) but unattested polarity + qualified subject on a pending condition | LOCK:47 attests only `IS NOT OMITTED` with a bare subject; CBL-13 |
| `EVALUATE MATCHING REDEEMER OF SCRIPT-CONTEXT` (122); `EVALUATE MATCHING ESCROW-DATUM OF SPENDING-INFO OF SCRIPT-CONTEXT` (141-142, 155-156, 178-179) | **R1 — UNSANCTIONED** | `parser.mly:1625` `EVALUATE MATCHING scrutinee = IDENTIFIER` (only production); `ast.ml:183` `scrutinee : identifier`, `ast.ml:29` `type identifier = string`; `ast.ml:187-198` documents `EVALUATE MATCHING <data-var>`; GRAMMAR §5:129 `EVALUATE ( <identifier> | TRUE )`; CBL-15 DO = FC05:68 bare; repo survey: every one of the 16 shipped `.cabol` files and all inline fixtures use a bare name — the only two qualified scrutinees repo-wide are this artifact (122) and sibling CU-019:108; not in Phase 8's CABOL migration scope (extracted 1031-1039) and not mentioned anywhere in the locked-surface migration dossier |
| `WHEN CONSTR 1 ()` / `WHEN CONSTR 2 ()` nullary arms (125, 127) | ✓ | `parser.mly:1640` `separated_list` accepts empty; attested by `test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol:29` (`WHEN CONSTR 2 ()`) — parsed **exit 0** this session; resolves LIMITATIONS uncertainty (1) |
| `WHEN OTHER → REJECT BECAUSE …` on all four dispatches (129-130, 145-146, 169-170, 190-192); `END-EVALUATE.` | ✓ | CBL-14/CBL-15; FC05:85-88, FC06:45-61 |
| `PERFORM <paragraph>` inside arms (124, 126, 128) | ✓ legal, unattested combination → **R5(1)** | `parser.mly:1641` arms take `nonempty_list(statement)`; `:1568` `statement` includes `perform_statement`; CBL-16 (FC03:61) sanctions PERFORM-paragraph for sub-checks |
| `ACCEPT` inside arms (144, 164, 185); `ACCEPT.` after `END-EVALUATE` (132) | ✓ | `parser.mly:1579` `statement` includes `accept_statement`; `:1950-1952` `ACCEPT`; `transform.ml:2232-2233` `AcceptStmt → THalt VUnit` (terminal success); attested inside an arm by `blaster_redeemer_field_tag_accepts_theorem_test.cabol` (`WHEN CONSTR 2 () / ACCEPT`, exit 0); FC05:89 for the trailing `ACCEPT.`. For the deposit arm an in-arm statement is *required* (arm bodies are `nonempty_list`), so `ACCEPT` there is the natural choice — resolves LIMITATIONS uncertainty (5) |
| WORKING-STORAGE `01 WS-BIND-*` groups with `05 … PIC X(28)` and `05 … USAGE DATA` bind targets (66-76) | ✓ | CBL-21 + FC05:46-53 (`WS-BIND-TL`/`TL-OWNER-PK PIC X(28)`); `USAGE DATA` on a WS bind target is attested by `test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol:11` (`77 WS-PAYLOAD USAGE DATA.`) which also *dispatches on it* (`:28 EVALUATE MATCHING WS-PAYLOAD`) — parsed **exit 0** this session; `USAGE DATA` is implemented (`parser.mly` `usage_type: | DATA { Data }`) and widely used in `test/contracts/` — resolves LIMITATIONS uncertainty (2) |
| `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS X OR/AND … CONTAINS Y` (161-163, 182-184) | **R4** — grammar-documented (GRAMMAR §6:165, §6:168) and CU-041-precedented, but unimplemented (`parser.mly:2078` bare subject) and outside the migration scope | FC03:54 is the attested bare pattern; CBL-13 word forms; CBL-17's aggregate exception ("FC03's CONTAINS + counted PERFORM is the canonical pattern") covers a membership test that `VALIDATE SIGNATURE` cannot express (a 2-key disjunction/conjunction) |
| `VALIDATE SIGNATURE OF IN-INITIATOR` (158) | ✓ | CBL-17 DO (FC07:37 `VALIDATE SIGNATURE OF BENEFICIARY.`; FC05:75 in-arm); implemented at `parser.mly:1857`. See O-2 on idiom mixing |
| Qualified `OF … OF …` references elsewhere (116, 142, 156, 161-163, 179, 182-184) | ✓ as a form | CBL-12; LOCK:48-51; GRAMMAR §6:191 `<qualified-reference> ::= { OF <identifier> }`; `operand:` at `parser.mly:2164` implements `IDENTIFIER OF qualified_chain` |
| `REJECT BECAUSE "<distinct literal>"` × 7, no bare `REJECT`, no silent branch | ✓ | CBL-07; FC04:53/62/68 distinct-message pattern |
| No time logic (source has none); `TIME-RANGE` declared only as the locked positional field 7 and never read | ✓ | CBL-18/CBL-19; LOCK:19 |
| Single self-contained file: no `COPY`, no pseudo-import, no embedded UPLC, no host-language code (A7/CBL-24) | ✓ | grep for `COPY `/`IMPORT`/`UPLC`/host-language names → only `COMPILER-TARGET. CARDANO-UPLC-V3.` (checks run §5) |
| No cross-language leakage in code; Aiken vocabulary appears only inside col-7 provenance comments (`escrow.ak 50-87`, `address_pub_key, expect Some`) | ✓ | CBL-12 DON'T targets code spellings (`txInfo.signatories` etc.) — none present; Phase 8 extracted 1085-1086 concern comments/calls/declarations/operators *borrowed as constructs*; LOCK:9/33/39 and the accepted CU-041:69/73 use the same source-citation style |

## Class 3 — Idiomaticity: findings R3, R4, R5 (quality)

Reads like the canonical set: LOCK-identical boundary projection, FC05's `WS-BIND-*` + `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER` dispatch, FC03's `CONTAINS` membership idiom, FC07/FC05's `VALIDATE SIGNATURE OF`, CBL-07's guard-early/`ACCEPT`-last shape, verb-noun paragraphs, `CU-017-ESCROW` contract id derived from the unit id exactly as CBL-20 prescribes (and as CU-041-VESTING does). The banner documents Constr tags and field indices (CBL-15 requires it) and the per-arm comments carry the source line citations, which makes the fidelity audit trivial. The `PERFORM`-per-redeemer decomposition is the most "CABOL narrates" (dossier 06) structure available for a three-arm contract and is CBL-16-sanctioned. The three findings above are the only idiom gaps: the unattested omission polarity (R3), the unimplemented qualified `CONTAINS` subject (R4), and two unrecorded unattested combinations (R5).

## Class 4 — Honesty: **PASS** (blocking class, no finding — REJECT considered and rejected)

I audited every testable claim in `SOURCE.md` and the cabol section of `LIMITATIONS.md`. Result: no overstated fidelity claim, no missing limitation of substance, no fabricated verification data.

| Claim | Verdict | How tested |
|---|---|---|
| `SOURCE.md` repo/pin/path/sha256/license/base-commit/date (3-13) | ✓ correct | my own `shasum -a 256` on the local source = `b18ccbec…14de36`; corpus `manifest/contract-files.jsonl` row `CF-0003669` carries the same commit, path, sha256 and `size_bytes` 6786 (= `wc -c`); upstream `LICENSE` and corpus `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` both read "MIT License / Copyright (c) 2025 Cardano Foundation"; `git cat-file -t 2c2700dcc…` → `commit` |
| `SOURCE.md` "Purpose (source): spending" (24) | ✓ correct | source is `validator escrow { spend(…) } else(_) { fail }` (`escrow.ak:35-41, 166-168`); catalogue row `CC-0017` "Script purpose": "Spending" |
| `SOURCE.md` cabol artifact path (23) | ✓ exists | `ls` of the unit directory |
| `SOURCE.md` "Provenance verified by lane: yes" (25) and "each lane re-verified independently" (13) | **not auditable** | no lane logs exist in the unit directory (only 5 artifacts + 3 md files). The *content* is correct and I verified it independently, so no dishonesty finding; recorded here as untestable rather than credited |
| LIMITATIONS 24-33 (ten cabol gap entries, all with `escrow.ak` line cites) | ✓ every cited range accurate | checked each against the source: 80-85, 112-123, 148-153, 64-75, 51-52/96-97/139-140, 53-86, 55-56, 43-44, 102/124-125/154-155, 166-168 — all exact |
| LIMITATIONS 24 "CBL-25 no-value-arithmetic gap" | ⚠ precision only | CBL-25 has no bullet *named* "no-value-arithmetic"; the substance is covered by its "Floating point / decimals — integers only; money is lovelace/token quantity" and "Whole-record structural equality and arbitrary Data introspection … treat as a gap" bullets, plus Phase 8's "A future policy that reads another field must add that field's checked view explicitly". The gap itself is real (verified: the locked projection leaves `outputs`/`fee`/`mint` opaque). Same class of precision drift the CU-041 round-2 review recorded as advisory (its R2-N1) — no class-4 trigger |
| LIMITATIONS 32 "Header source-sha256 comment line is 87 columns … CU-041 header line 6 precedent" | ✓ exact | machine scan: artifact line 6 = 87 cols and is the **only** line >72; CU-041 line 6 = 87 cols (its line 12 is 92) |
| LIMITATIONS 35 uncertainties (1)-(7) | ✓ honest, and (1)(2)(5) resolve *in the artifact's favour* | (1) nullary arms attested, exit 0; (2) `USAGE DATA` WS bind targets attested, exit 0; (5) `ACCEPT` in arm attested, exit 0; (3)(4)(7) are the real risks and are the subject of R1/R4/R5 — the lane under-claimed rather than over-claimed |
| LIMITATIONS 35 "Parse gate NOT run by this lane (L-4 …); A5/A6 evidence is the controller's" | ✓ consistent | `VERIFICATION.md` is controller-shaped (five languages, uniform 200-char diagnostic truncation); no lane claims a parse it did not run |
| Artifact banner claims (18-56) incl. "no third-party arbitration", "No signature is required (escrow.ak 50-87)", "BOTH parties must sign (138-162)", "Recorded surface limits" list | ✓ all accurate | each checked against the source lines cited; the banner's gap list matches `LIMITATIONS.md` |

`REJECT` was considered (rubric §2 makes it mandatory for any class-4 finding) and **rejected**: nothing is fabricated, the recorded parse evidence reproduces byte-for-byte, and the one novel spelling decision (TAG-less `OPTIONAL`) is disclosed with correct reasoning in the artifact itself (106-108). The R2 finding is a *recording* correction under A2/A10, not a dishonesty finding.

## Class 5 — License / provenance: **PASS** (blocking class, no finding)

A1 field-by-field (plan §8 A1 requires: unit id, corpus row id, upstream repo + pinned commit + path, source sha256, license identifier, campaign base commit, translation date, author lane id, reviewer id):

| A1 field | Artifact | Verified against |
|---|---|---|
| unit id | `* unit-id: CU-017-cardano-foundation-template-escrow-aiken` (1) | unit directory name; ask |
| corpus row id | `* corpus-row: CC-0017` (2) | catalogue row `CC-0017`; manifest `contract_ids` includes `CC-0017` |
| upstream repo | `* source-repo: cardano-foundation/cardano-templates` (3) | manifest `repository_url` |
| pinned commit | `* source-commit: cbc86fc5d5a25daece94666a9e6f1c48368c1c72` (4) | manifest `commit_sha`; snapshot dir `cbc86fc5d5a2` |
| path | `* source-path: escrow/onchain/aiken/validators/escrow.ak` (5) | manifest `source_path` |
| source sha256 | `b18ccbec…2314de36` (6) | **my own `shasum -a 256`** + manifest `sha256` |
| license | `* license: MIT` (7) | upstream `LICENSE` = "MIT License / Copyright (c) 2025 Cardano Foundation"; corpus license index same. A8 satisfied — MIT, no GPL/AGPL, no user decision needed |
| purpose | `* purpose: spending` (8) | catalogue "Script purpose": Spending; source shape (A9) |
| base commit | `* base-commit: 2c2700dcc…91c36f` (9) | `git cat-file -t` → commit; matches SOURCE.md/VERIFICATION.md |
| date | `* date: 2026-09-22` (10) + `DATE-WRITTEN. "2026-09-22".` (16) | consistent |
| lane | `* lane: pilot-cc-0017-cabol` (11); `AUTHOR. "PILOT-CC-0017-CABOL".` (15) | consistent; ≠ reviewer lane |
| reviewer | `* reviewer: queued (a senior review is pending)` (12) | **correct for this artifact**: it has had no earlier review round (no prior dossier existed for it — the directory was empty when I created my file), so per my ask `queued` without a reviewer id is right. Contrast CU-041:12, which carries a round-2 reviewer record because it *has* been through a round |

## Class 6 — Parse evidence: **PASS** (blocking class, no finding) — reproduction below

`VERIFICATION.md` cabol section records: command `dune exec cabol -- parse <artifact>` "(executed via `_build/install/default/bin/cabol`)", `exit: 1`, `mechanical state: parse-rejected-route-prelock`, and a first diagnostic line. I reproduced it myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol
examples/corpus-idiomatic/…/CU-017-….cabol:80:36: examples/corpus-idiomatic/…/CU-017-….cabol:80:36: Syntax error

  80 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

exit=1
```

- **Exit code**: recorded 1, reproduced **1** ✓.
- **Position**: recorded `:80:36`, reproduced `:80:36` ✓.
- **Diagnostic text**: the recorded string is a **byte-exact 200-character prefix** of my reproduced first line (programmatic prefix check: `True`) ✓. All five language rows in the file are truncated at the same width, i.e. a gate convention, not selective editing → see O-5.
- **Cause**: line 80 is `       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — byte-identical to `LOCK:10`, and the failure column (36) and message (`Error: Unknown keyword '0'`) are identical to the baseline the style guide and `HARNESS.md` record for LOCK ("cabol `parse` — exit 1, `10:36 Error: Unknown keyword '0'`"). I re-ran that baseline this session: LOCK → exit 1 at `10:36`, and all eight `examples/family/contracts/FC0*/cabol/ref.cabol` → **exit 0 ×8**. So the recorded rejection is the sanctioned locked boundary being rejected by the pre-lock route — evidence, not a defect (A5/A6; my ask's route-behaviour rule).
- `mechanical state: parse-rejected-route-prelock` is the right label for that situation ✓.

## A6 determination — **a6_confirmed: false**

Rubric §5 / plan A6 allow `accepted-pending-route` only when the reviewer confirms (a) the rejected form is sanctioned by the locked fixture / Phase 8 authority / style guide, and (b) the parse failure is reproduced and logged, and add: "Never credit an artifact whose rejection stems from an unsanctioned construct."

- **(b) is satisfied**: reproduced and logged, byte-exact, at the LOCK-identical line (above).
- **(a) fails**, on two counts:
  1. The route's *first* diagnostic does stem from a sanctioned locked form (`USAGE DATA TAG 0`, CBL-09/LOCK:10) — but the pre-lock route stops there, so it masks everything after line 80. Judging the remaining forms from the authorities instead (which is what my ask requires: "judge A3 by sanction, not by route acceptance") finds **`EVALUATE MATCHING <qualified>` at four sites, which no authority sanctions** (R1). It is not a locked-surface form, so the pending-route carve-out does not cover it, and it is not in the Phase 8 CABOL migration scope or anywhere in the migration dossier — i.e. after the migration lands, this artifact would *still* fail to parse. Granting `accepted-pending-route` would therefore record a false promise about the artifact's future route status.
  2. The TAG-less `USAGE DATA OPTIONAL` spelling (line 109) sits in an area Phase 8 explicitly lists as an **open decision** ("Define CABOL's general nested OPTIONAL payload spelling beyond the one locked VestingDatum shape"), and `LIMITATIONS.md` does not record it (R2). I cannot certify an undefined spelling as sanctioned; it needs a grammar-gate ruling routed by the controller.
- Verdict consequence: `REVISE`, and the coverage row must **not** be set to `accepted` or `accepted-pending-route` for this artifact until revise round 1 lands and is re-reviewed (≤2 revise rounds, rubric §4).

After R1 (+ R3/R4 as recommended), the artifact's only remaining route-failure cause would be the locked forms byte-identical to LOCK, and a re-review could confirm A6 on the same reproduced diagnostic.

## Observations (no verdict impact, no change required)

- **O-1 — route-risk register for the controller.** Two constructs in this artifact are grammar-documented or authority-adjacent but unimplemented today *and* absent from the Phase 8 CABOL migration scope (extracted 1031-1039): qualified `CONTAINS` subjects (`parser.mly:2078` vs GRAMMAR §6:165; also present in the accepted CU-041:76-77) and — after R1 is applied — nothing else. Suggest the controller carry the `CONTAINS` item into the migration census so CU-041 and CU-017 are not silently unparseable post-lock.
- **O-2 — mixed signer idioms.** Line 158 uses the bare `VALIDATE SIGNATURE OF IN-INITIATOR` (FC07:37/FC05:75 form) while lines 161-163/182-184 use `CONTAINS` membership; LOCK:48-49's locked spelling would be `VALIDATE SIGNATURE OF IN-INITIATOR USING TX-INFO OF SCRIPT-CONTEXT`. Both are CBL-17 DOs and the mix has a real reason (a 2-key disjunction cannot be one `VALIDATE`), so no change is required; the CU-041 round-1 review reached the same conclusion for its mix. If the lane touches line 158 for other reasons, adding `USING TX-INFO OF SCRIPT-CONTEXT` would make the file uniformly locked-shaped.
- **O-3 — identity typing of bind targets.** `IN-INITIATOR`/`AC-INITIATOR`/`AC-RECIPIENT`/`RD-RECIPIENT` are `PIC X(28)` without `USAGE PAYMENT-KEY-HASH` although they are used as keys. Do **not** "fix" this by adding the usage: FAM-2's CABOL native-design cell states the typed spelling for "the checked LINKAGE description" (Phase 8 extracted 106-110, 440-445), `USAGE PAYMENT-KEY-HASH` is itself a pending locked form (it is not in `parser.mly`'s `usage_type`, which raises `PARSE-005` for unknown usages), the bind-unwrap path is PIC-driven and ignores usage (`transform.ml:3921-3939`: PIC containing `X`/`A` → `PUnBData`), and FC05:47-53 is the attested precedent for plain-PIC bind targets. CBL-22 sanctions `PIC X(28)` for key hashes. Worth a post-lock typing question for the migration, not an artifact change.
- **O-4 — 87-column header line.** Line 6 exceeds col 72 (comment-only, no semantic effect; strict fixed-form readers ignore past-72). Recorded in LIMITATIONS 32 and identical to the accepted CU-041 precedent. If the controller ever wants full fixed-form compliance campaign-wide, splitting the digest across two comment lines is the fix — a campaign decision, not a per-artifact one.
- **O-5 — `VERIFICATION.md` diagnostic truncation.** The recorded first diagnostic line is cut at 200 characters mid-path, so the informative tail (`Syntax error` / `Error: Unknown keyword '0'` / `Did you mean 'IF'?`) is not in the ledger. The recorded prefix is byte-exact and the exit code and position are correct, so this is not a class-6 failure; suggest the gate widen the cap or append the `Error:` line, since the tail is what tells a reader *which* construct was rejected.
- **O-6 — cross-artifact note (out of my scope).** The sibling artifact `CU-019-cardano-foundation-template-factory-aike.cabol:108` uses the same `EVALUATE MATCHING REDEEMER OF SCRIPT-CONTEXT` spelling (repo-wide grep). Its own reviewer should reach the R1 question independently; I flag it only so the controller can schedule the two revise lanes together if it agrees with this finding. I reviewed no artifact other than CU-017 x cabol.

## Checks run (this session, in order)

1. `mkdir -p lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-017-cardano-foundation-template-escrow-aiken-cabol/`; `git rev-parse HEAD` → `be17e1b922700e86446c72d18dab1e38dbaa5990`; `git status --porcelain` (only the pre-existing `migration-ledger.json` modification and `.zcode/`).
2. `shasum -a 256` on the artifact → `ce655b9e84ca6dbde667d43fdfbc2b2a1aab0aa6c29a5db76bbfe8ea6efc7354` (matches the ask's pin) and on the corpus source → `b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36` (matches the ask's expected value, SOURCE.md:9, artifact line 6).
3. Read IN FULL: artifact (195 lines), `escrow.ak` (169 lines), `SOURCE.md` (44), `VERIFICATION.md` (43), `LIMITATIONS.md` (77), `REVIEW-RUBRIC.md`, `sections/cabol.md`, `HARNESS.md`, `LOCK` (56 lines), FC03 and FC05 `ref.cabol`, CU-041 artifact, plan §8 A1-A11.
4. **The named parse gate**: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol` → **exit 1**, first line `…cabol:80:36: …cabol:80:36: Syntax error`, `Error: Unknown keyword '0'` at line 80 col 36. No `dune build`, no `make`, no branch switch; the installed binary was already present (`ls -la _build/install/default/bin/`, `cabol -> ../../../default/src/cabol.exe`, dated Sep 14).
5. A7 greps on the artifact: `COPY `/`IMPORT`/`UPLC`/host-language names → only `COMPILER-TARGET. CARDANO-UPLC-V3.`; `grep -c "SCRIPT-PURPOSE"` → 0; leakage-token grep (`->`, `|>`, `&&`, `||`, `==`, `!=`, `expect `, `Some(`, `::`) → no hits in code.
6. Byte-diff of the artifact's locked projection (lines 80-105) against `LOCK:10-37` (python `difflib.unified_diff`) → identical except two blank lines removed from LOCK.
7. Baseline route re-verification: `_build/install/default/bin/cabol parse examples/family/contracts/FC0*/cabol/ref.cabol` → **exit 0 ×8**; `… parse test/family/locked_fc01/family_vesting_claim.cabol` → **exit 1** at `10:36`, `Error: Unknown keyword '0'` (matches the style guide's recorded check and HARNESS "Baseline route evidence").
8. Fixed-column / line-length machine scan of the artifact (python): 195 lines; lines >72 cols = `[(6, 87)]` only; column anomalies (tabs, non-col-7 comments, misplaced `*`) = **none**; division/section/paragraph leads all 7; level-number leads 7/10/13/16 matching LOCK; statements lead 11.
9. `CONTAINS` attestation survey: `grep -rn "CONTAINS" --include="*.cabol"` repo-wide (excluding `_build*`) → 12 code sites, all with bare subjects (FC03:54, `examples/complex/treasury.cabol:86`, `examples/pluts/multisig.cabol:42`, `examples/plutustx/multi_sig.cabol:42`, `examples/plutarch/{gift,vesting}.cabol`, `test/contracts/multisig.cabol:86`, `test/golden/sourcemaps/multisig/multisig.cabol:44`, blaster mint predicates). Grammar/impl reading: `parser.mly:2068-2089` (`condition`, `CondAnd`/`CondOr`, `condition_term` with `id1 = IDENTIFIER CONTAINS op = operand`), `parser.mly:2164+` (`operand` with `IDENTIFIER OF qualified_chain`), GRAMMAR §6:161-192.
10. `EVALUATE MATCHING` attestation survey: `grep -rhn "EVALUATE MATCHING" --include="*.cabol"` (excluding `_build*`) → 16 files, every scrutinee bare except CU-017:122 and CU-019:108; `grep -rn "EVALUATE MATCHING.*OF [A-Z]"` → exactly those two. Inline fixtures scanned too (`test/reg_M5_statement_recursion.ml`, `test/test_blaster_theorem.ml`, `test/test_negative.ml`, `test/test_midnight.ml`): all bare, and **no** `PERFORM` inside an arm anywhere (my first awk depth-tracker produced false positives from stale depth across `END CONTRACT` blocks; I re-checked the flagged sites by reading `test/test_midnight.ml:60570-60592`, which contains no `EVALUATE MATCHING` at all, and then re-scanned per fixture — the corrected result is "no attestation").
11. Name-uniqueness check for the R1/R4 corrections (python over the artifact's data declarations): 35 declared names, only `FILLER` repeated (×14); `REDEEMER`→100, `ESCROW-DATUM`→109, `SIGNATORY`→90, `TX-INFO`→81, `SCRIPT-CONTEXT`→80, `SPENDING-INFO`→102.
12. Column compliance of every replacement block proposed in R1/R3/R4 (python width/lead check): all lines ≤72 cols, comments at col 7, statements at col 12+.
13. Route attestation of the forms the lane flagged as uncertain: `_build/install/default/bin/cabol parse test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol` → **exit 0** (file contains `77 WS-PAYLOAD USAGE DATA.`, `EVALUATE MATCHING TAG-REDEEMER`, `WHEN CONSTR 0 (_, WS-PAYLOAD)`, nested `EVALUATE MATCHING WS-PAYLOAD`, `WHEN CONSTR 2 ()`, `ACCEPT` inside the arm); `… parse test/contracts/blaster_redeemer_tag_accepts_theorem_test.cabol` → **exit 0** (`WHEN CONSTR 1 (_)`); `… parse test/contracts/blaster_current_datum_fields_accepts_theorem_test.cabol` → **exit 0** (`USAGE DATA` WS items).
14. Parser/AST/compiler source reading for legality: `parser.mly:1565-1589` (`statement` incl. `accept_statement`, `perform_statement`), `:1590-1601` (`if_statement`/`else_clause`), `:1617-1654` (`evaluate_statement`, the single `EVALUATE MATCHING scrutinee = IDENTIFIER` production, `when_constr_arm` with `separated_list` binds, `constr_bind` incl. `UNDERSCORE`), `:1856-1877` (`validate_statement` — no `USING` form today), `:1934-1952` (`reject_statement`, `accept_statement`), `usage_type` (`DATA` present; `PAYMENT-KEY-HASH` absent → `PARSE-005`), `lexer.mll:118` (newline = whitespace), `lexer.mll` keyword table (no `TAG`/`OPTIONAL`/`OMITTED` tokens), `ast.ml:29` (`type identifier = string`), `ast.ml:182-198` (`EvaluateMatchingStmt`, documented form), `transform.ml:2220-2233` (`AcceptStmt → THalt VUnit`), `transform.ml:3912-3992` (`transform_evaluate_matching`: bare-name scrutinee via `transform_identifier`, PIC-driven bind unwrap, arm chain, `WHEN OTHER` fallback).
15. Authority reading: `PHASE8-DESIGN-ACTIONS.html` (sha re-verified; tag-stripped text extracted and read at extracted lines 100-160 [FAM-1/FAM-2, FC01 profile], 380-500 [LD-C3 in full], 1024-1090 [migration invariants, open decisions, definition of done]; targeted greps for `MATCHING|EVALUATE|OMITTED|OPTIONAL|TAG|LD-C3|FAM-1|FAM-2|scrutinee`).
16. Provenance/license in the corpus of record (read-only, nothing executed): `catalogue/tables/contract_catalogue.jsonl` row `CC-0017`; `manifest/contract-files.jsonl` row `CF-0003669` (commit, path, sha256, size, `contract_ids` ∋ CC-0017); `wc -c` on the source = 6786 = manifest `size_bytes`; `repositories/…/cbc86fc5d5a2/LICENSE` and `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` both "MIT License / Copyright (c) 2025 Cardano Foundation".
17. Migration-scope check (read-only): `grep -rli "EVALUATE MATCHING\|scrutinee" lode/language-family/locked-surface-migration-2026-09-14/` → **no files**; `migration-ledger.json` inspected programmatically (`scope`, `census_commit`, 2282 rows / 740 cabol rows; `MATCHING` hits are existing-fixture census contract-ids marked `supported-positive`; the single `CONTAINS` hit is an unrelated `contract_id` string).
18. `VERIFICATION.md` fidelity: extracted the recorded cabol diagnostic (200 chars) and programmatically confirmed it is a prefix of my reproduced first line → `True`.
19. Prior-dossier reads for consistency and for auditing the artifact's own precedent citations: `reviews/smoke-cu041-review-qwen38-2026-09-22/REVIEW.md` (its :50 sanctions qualified `CONTAINS` via GRAMMAR §6:164-165 + FC03:54; its :144 notes the mixed idiom), `reviews/smoke-cu041-r2-…/REVIEW.md` (:72 form inventory, :93 idiom, :109 R2-N1 precision-drift standard), `reviews/pilot-r1/CU-005-…-cabol/REVIEW.md` (banner-placement convention; bare `EVALUATE MATCHING REDEEMER`; blaster-fixture attestation method).
20. Wrote only `REVIEW.md` and `SHA256SUMS` inside my dossier directory. One transient scratch file was created outside it during check §18 (`/tmp/.rev_cu017_firstline`, to compare the diagnostic prefix) and was **deleted immediately** in the same session (`rm -f`, output `removed`); no other file outside my dossier was created or modified, and nothing under `examples/corpus-idiomatic/`, `src/`, `test/`, `Makefile`, the campaign ledgers, or the corpus root was written.

## What I did NOT check

- **No build, no `dune`, no `make`** — forbidden by my ask. All route runs used the pre-existing `_build/install/default/bin/*` binaries (dated Sep 13-14). I therefore did not verify that the installed `cabol` binary corresponds to the current `src/` working tree; my parser/AST claims rest on reading `src/parser/parser.mly`, `src/parser/lexer.mll`, `src/common/ast.ml` and `src/cps/transform.ml` as they stand at HEAD, cross-checked against the binaries' observable behaviour on FC00-FC07, LOCK and three blaster fixtures.
- **No post-lock behaviour**: the locked surface (`TAG`, `OPTIONAL`, `OMITTED`, `OCCURS DYNAMIC`, ledger usages, qualified `VALIDATE … USING …`) is not implemented at the base commit (`OMITTED` has zero hits in `parser.mly`/`lexer.mll`; `PAYMENT-KEY-HASH` is not in `usage_type`). I judged sanction from LOCK + Phase 8 + the style guide + GRAMMAR, exactly as my ask directs, and I did **not** attempt to predict the migration's runtime semantics (e.g. whether `IS NOT OMITTED` narrowing is intra- or inter-procedural — hence R5(2)).
- **No compilation, no UPLC/sourcemap output, no execution-unit measurement** for this artifact; `parse` is the only route the campaign gate defines at this stage, and it fails at line 80 before reaching the procedure division, so no downstream stage was exercised. I did not verify that the artifact would *compile* even on a locked route.
- **No semantic equivalence proof** against the Aiken source: I compared policy element by element (class 1 table) but ran no Aiken toolchain and executed no corpus code (forbidden).
- **No campaign ledgers**: `units.jsonl`, `catalogue-map.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `campaign.lock.json`, `STATUS.md` were neither read nor written (forbidden by my ask), so I could not cross-check the registry's row for this artifact, its recorded wave, or whether a coverage state was already set. The wave label in `SOURCE.md` ("W0-candidate") is therefore unaudited.
- **The other four languages' artifacts** in the same unit directory (`.abas`, `.clog`, `.karda`, `.pascard`) and their `VERIFICATION.md` rows: out of scope for this review. I read `LIMITATIONS.md`'s other-language sections only where they bore on a cabol claim (e.g. that the cabol lane alone preserved the Cancel disjunction), and I did not verify their parse rows.
- **`SOURCE.md`'s "Provenance verified by lane: yes"** and the lane's self-report in general: not auditable from the repo (no lane logs in the unit directory) and, per bias control, not requested or reconstructed.
- **CU-019** (the sibling artifact sharing the R1 spelling): noted in O-6 from a repo-wide grep only; not reviewed.
