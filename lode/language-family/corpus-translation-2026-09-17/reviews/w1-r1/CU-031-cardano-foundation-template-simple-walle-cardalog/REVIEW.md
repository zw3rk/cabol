# Senior review (W1 round 1) — CU-031-cardano-foundation-template-simple-walle × cardalog

**VERDICT: REVISE** — **a6_confirmed: true**. One blocking finding (F-1, class 2 —
CLG-12's LIMITATIONS-note condition on the supplemental directive forms;
**documentation-only correction, the artifact must stay byte-identical at sha256
`e9a2b78329cd7ac44afe9f30619e09b6253e8d4b4f1c71e25e96e8661574c596`**), plus two
non-blocking corrections that ride with it (F-2, F-3) and three controller-side
observations (F-4..F-6). All five other classes pass with zero scored findings;
the route rejection (exit 1, `invalid character '['` at 64:59) is reproduced
byte-identically and is A6 evidence, not a defect. This is the exact shape of the
pilot precedent CU-019-cardalog r1 (REVISE + a6_confirmed true, sole blocking
C-1 documentation-only, artifact byte-identical) whose correction was applied
verbatim and ACCEPTed at r2.

- Reviewer: qwen3.8-max (qwen-alibaba-model-studio-intl), fresh context, reasoning xhigh
- Date: 2026-09-22 (review round w1-r1; campaign plan T-14/T-21)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; repo HEAD at review time
  `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`, branch `integration/corpus-idiomatic-translation-20260917`
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.clog`
  (sha256 `e9a2b783…c596` — verified by me, matches the ask's pin)
- Bias control: the translator's self-report was not in the repo and was not requested or
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims to audit,
  never as proof; every testable claim was checked against the source file, the corpus
  snapshot, the style authorities, and my own command runs.

---

## 0. Materials read (all in full unless noted)

- Artifact `.clog` (131 lines) and its unit companions SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/onchain/aiken/validators/funds.ak`
  (82 lines; sha256 `1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019` — verified, matches the ask and the header/SOURCE.md pins);
  companion `intent.ak` (PaymentIntent type, read in full); `simple-wallet/onchain/aiken/aiken.lock` (lines 1-20);
  pinned-snapshot root `LICENSE` ("MIT License / Copyright (c) 2025 Cardano Foundation"). Corpus code was never executed.
- Style authorities: `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01..CLG-19, v1.1);
  locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (sha256 `a806be07…ff5` — verified, matches the guide's recorded value);
  `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`; FC06 `dispatch.clog` (tag-idiom lines);
  Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (LD-D1..LD-D4 sections extracted verbatim); `WORK-ORDER-TEMPLATE.md` §7 header block; `HARNESS.md` (cardalog route baseline).
- Accepted precedents: CU-019 `.clog` + LIMITATIONS cardalog section (r2 ACCEPT); CU-017 `.clog` (selectors);
  pilot-r1 reviews of CU-019-cardalog (F-1/C-1 adjudication), CU-148-cardalog (CLG-12 advisory adjudication),
  pilot-r2 verdict headers of CU-017/CU-019-cardalog; pilot-t17 REVIEW.md (S-7/S-9 census items).
- Published checker vocabulary: `src/cardalog/syntax.mli:23-36` at HEAD **and** at base commit `2c2700d`
  (`git show 2c2700dcc…:src/cardalog/syntax.mli`): `type_name = Integer | String | Named of string`,
  `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet` — identical at both commits.

## 1. Class 1 — Fidelity (blocking): **PASS**

Full source trace (funds.ak line cites verified against the pinned file this session):

| Source element | Disposition in artifact | Evidence |
|---|---|---|
| `pub type Action { ExecuteTx, Withdraw }` (funds.ak:15-18) → Constr 0 / Constr 1, declaration order | translated | `.clog:91-92` `execute_tx_tag(0). withdraw_tag(1).`; comment :71-72 cites funds.ak:15-18; Aiken nullary-constructor numbering matches FC05/FC06 idiom (dispatch.clog:17-18) |
| ExecuteTx leg 1: exactly-one intent input `inputs \|> inputs_with(wallet_script_hash, "INTENT_MARKER")` + `expect [intent_refin]` (funds.ak:35-36) | gap, recorded | LIMITATIONS cardalog :41 (exact line cite) |
| ExecuteTx leg 2: `expect InlineDatum(intent_datum)` (funds.ak:37) | gap, recorded | LIMITATIONS :42 |
| ExecuteTx leg 3: `expect PaymentIntent { recipient, lovelace_amt, .. }` (funds.ak:38) | gap, recorded | LIMITATIONS :43 (with intent.ak:11-15 — verified: `pub type PaymentIntent { recipient: Address, lovelace_amt: Int, data: ByteArray, }` is exactly intent.ak:11-15) |
| ExecuteTx leg 4: marker re-bind `flatten \|> list.find` + `expect Some((wallet_script_hash, "INTENT_MARKER", _))` (funds.ak:41-48) | gap, recorded | LIMITATIONS :44 |
| ExecuteTx leg 5: exact payment `amt_to_recipient == lovelace_amt` (outputs fold + `lovelace_of`, funds.ak:49-67; **equality, not >=**) | gap, recorded | LIMITATIONS :45; artifact header :18 and :49-50 both preserve the equality-not-floor reading |
| ExecuteTx leg 6: `token_minted(mint, wallet_script_hash, "INTENT_MARKER", -1)` (funds.ak:62-63) | gap, recorded | LIMITATIONS :46 (burn quantity -1 cited) |
| ExecuteTx leg 7: `key_signed(tx.extra_signatories, owner)` (funds.ak:67-70) | **translated** | `.clog:115-117` `selected_execute_tx(Action), tx_signer(TxInfo, Owner), funds_owner(Owner).` — fixture-attested signer relation (fixture:18) + CLG-19.3 deployment relation |
| Withdraw leg: `key_signed(tx.extra_signatories, owner)` (funds.ak:75), unconditional | **translated exactly** | `.clog:121-130` second clause; comment :119-120 cites funds.ak:75 |
| `else(_) { fail }` — non-Spending purposes (funds.ak:79-81) | translated structurally | `spending_script/2` head (`.clog:112,125`); header :54-56 maps it to ordinary clause failure (LD-D1); LIMITATIONS :47 records "non-Spending/other-redeemer rejection match the source" |
| Redeemer tag ∉ {0,1} (typed-redeemer decode failure in source) | equivalent rejection | neither `selected_execute_tx/1` nor `selected_withdraw/1` succeeds → both clauses fail; LIMITATIONS :47 |
| Validator parameters `owner: VerificationKeyHash`, `wallet_script_hash: ScriptHash` (funds.ak:20) | relocation / no-call-site, recorded | LIMITATIONS :39-40; artifact header :25-36; owner via clauseless `funds_owner/1` per CLG-19.3 (see F-2 for the as-shipped nuance); `wallet_script_hash` genuinely has no expressible consumer (all three consumers are legs 1/4/6, all gapped) — matches the accepted CU-019 `factory_marker_policy` precedent (CU-019 `.clog:29-31`, r2 ACCEPT) |
| `_datum_opt: Option<Data>` ignored by source (funds.ak:22) | mirrored: `_OwnDatum` uninspected | `.clog:102-107,112,125`; header :27-33, :39-41; correct polarity — binding `just(...)` would add a datum-presence requirement the source lacks (see F-3 for the LIMITATIONS entry) |
| No validity-interval constraint in source | none invented | artifact contains no `tx_validity_*` call (full read + grep); header :22-23 states this |

No policy-bearing literal, branch, operator, or transition is missing-alterred-inverted without a
limitations entry; nothing is silently simplified; the net acceptance relation is stated per CLG-17
(LIMITATIONS :47; artifact header :58-62): weaker on the ExecuteTx leg at (tx, redeemer) granularity,
Withdraw leg and rejections matching. I verified the direction: the artifact never rejects what the
source accepts (both source arms require the owner signature, which the artifact also requires; the
gapped conditions are all conjunctive in the source), so "weaker" is truthful and there is no
unrecorded strengthening. Purpose never swapped: source is a `spend` validator; header `% purpose: spending`
(:8); the head is `spending_script/2`. CLG-17 posture: rung (a) expressible-subset — the default — taken and
recorded; rung (b) fail-closed was not mandatory here because accepting an owner-signed Constr-0 spend
authorizes nothing the owner did not sign, and the source's own Withdraw arm already accepts every
owner-signed spend. (The cabol sibling's opposite fail-closed choice is a different lane's recorded
posture; reconciling cross-language posture is a controller item, not an artifact defect.)

## 2. Class 2 — Surface legality (blocking): **forms PASS; CLG-12's documentation condition FAILS → F-1**

Form inventory (non-comment lines, exhaustively listed by my awk scan) and sanction for each:

| Form | Sanction |
|---|---|
| `%` provenance block + `%` comments only, one per line (:1-62, :71-74, :102-107, :119-120) | CLG-01; template §7 comment prefix; 74 comment lines, zero `/* */`, `#`, or q-style markers |
| 12-key header block, exact template order (:1-12) | WORK-ORDER-TEMPLATE §7 (key-by-key match); identical to accepted CU-019:1-12 |
| `:- module(cu031_cardano_foundation_template_simple_walle, [funds/1]).` (:64) | fixture:1 shape (CLG-02); module name = unit id in lowercase snake, matching the accepted CU-019 `cu019_…` precedent; export list agrees with `export_validator/1`; **this is the form the route rejects** (`[` at 64:59 — column arithmetic verified: `:- module(` 10 chars + 46-char name + `, ` → `[` at column 59), identically to the fixture's own 1:33 baseline (HARNESS.md:74) → A6 evidence |
| `:- use_module(cardano_plutus_v3).` (:65); no datum module | fixture:2 (CLG-02); absence of a datum module justified and recorded — the spent datum is untyped `Option<Data>` (funds.ak:22) and PaymentIntent belongs to the gapped companion UTxO (artifact :52-54; LIMITATIONS :49); nothing in the expressible subset binds a datum constructor, so no schema import is needed |
| `:- plutus(v3).` / `:- export_validator(funds/1).` / `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:67-69) | fixture:5-7 verbatim (CLG-02/03/13); the bound resolves to the imported `tx_signer/2`, which is used (:116,129) — not unknown/duplicate/unused/contradictory (LD-D2) |
| LD-D3 directive triples ×5 (:75-89): `:- predicate/1`, `:- argument/4`, `:- determinism/2` | LD-D3 verbatim shapes (authority extracted this session); vocabulary published in `src/cardalog/syntax.mli:23-36` at HEAD **and** at base commit `2c2700d` (my `git show`): types `integer`/`payment_key_hash` ∈ `Integer | Named`, modes `in`/`out` ∈ `In | Out`, `semidet` ∈ determinism vocabulary; signer test `funds_owner/1` = in/semidet exactly per LD-D3 ("A signer test consumes a key, so it is in and semidet"); tag tests in/semidet and selectors out/semidet exactly matching FC05's own declarations (`pred claim_tag(integer::in) is semidet.` / `pred selected_claim(integer::out) is semidet.`, dispatch.clog:6-13); no local re-declaration of imported relations (LD-D3: "A contract does not repeat them"); **but the CLG-12-mandated LIMITATIONS note is missing → F-1** |
| Tag facts `execute_tx_tag(0). withdraw_tag(1).` (:91-92) | CLG-08/FC05:17-18; integers are the source constructor indices, not invented literals |
| Selectors over `tx_redeemer_constr/1` (:94-100) | FC05:20-21 / FC06:21-22 spelling byte-shape; accepted pilot precedent CU-017:56-57, CU-019:76-78 (both r2 ACCEPT) with no local declaration, treated as imported; pre-lock/pending-route status recorded (LIMITATIONS :48, :51) |
| Clause heads `funds(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _OwnDatum)))` ×2 (:108-114, :121-127) | fixture:10-17 shape; `script_context/3`, `spending_script/2` per LD-D1 schema tags/arities; named underscores per CLG-05/LD-D1 ("None of these forms bypasses validation of its enclosing schema"); `_OwnDatum` at the datum-option slot follows the accepted CU-019:86-91 precedent (see F-3); two alternative clauses are ordinary Prolog (LD-D1: "Another clause may still succeed") |
| Bodies `tx_signer(TxInfo, Owner), funds_owner(Owner).` (:116-117, :129-130) | fixture:18 relation; membership-by-unification per CLG-06; `funds_owner/1` **called, not unified** — LD-D4's wrong example (`Key = beneficiary`) is avoided; clauseless deployment relation per CLG-19.3 (the DO example is CU-019's clauseless `factory_owner/1` — verified clauseless in CU-019:70-72 with no fact anywhere in that file) |
| Whole file | A7: no host-language code, no embedded UPLC, no pseudo-imports; A3: no cross-language leakage; forbidden-control-form grep (`->`, `;`, `\+`, `not(`, `findall`, `forall`, `once(`, `bagof`, `setof`, `assert`, `retract`, `=..`, `call(`) hits only `%` comment lines; `!` count 0; no Mercury `pred …::… is …` lines; no `pkh` literal and no ≥16-hex string anywhere (grep zero hits) → nothing fabricated (CLG-10 DON'T / CLG-19.3 DON'T both satisfied) |

Every construct is sanctioned. The single class-2 failure is CLG-12's documentation condition (F-1 below).

## 3. Class 3 — Idiomaticity (quality): **PASS, no findings**

The artifact reads as the accepted CU-019 cardalog pattern with the fixture's skeleton and layout:
same directive order, same multi-line nested-head indentation as fixture:10-17, restrained percent
comments carrying source-line citations, FC05 tag-dispatch idiom, CLG-14 naming throughout
(lowercase snake_case predicates `execute_tx_tag/1`, `selected_withdraw/1`, `funds_owner/1`;
meaningful uppercase `TxInfo`, `Action`, `Owner`; `name/arity` indicators in exports and directives;
entry named `funds` after the source validator — descriptive, not semantic). Clause-per-action
structure follows CLG-08/CLG-09 (tag-only redeemer → dispatch clauses, correctly not separate
programs since no leg pattern-matches redeemer payload). Three-line selector clauses match the
accepted CU-019:76-78 layout. No non-idiomatic-but-legal construct found.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable claim in SOURCE.md / LIMITATIONS.md (cardalog) / VERIFICATION.md was audited; none is
false, and no claim was credited as proof:

| Claim | Audit result |
|---|---|
| Source sha256 `1bd109ca…f019` (header:6, SOURCE.md:9; LIMITATIONS :51 "hash check WAS run … matched") | **true** — my `shasum -a 256` on the pinned file returns exactly this |
| All funds.ak line cites (15-18, 20, 22, 35-36, 37, 38, 41-48, 49-67, 62-63, 67-70, 75, 79-81) | **true** — each checked against the source file this session (§1 table) |
| intent.ak:11-15 = PaymentIntent{recipient, lovelace_amt, data} | **true** — my read of intent.ak |
| aiken.lock:10-12 pins sidan-lab/vodka 0.1.23 | **true** — my read of `simple-wallet/onchain/aiken/aiken.lock` (`name = "sidan-lab/vodka"` :10, `version = "0.1.23"` :11) |
| vodka/cocktail helper sources not vendored in the pinned corpus snapshot | **true** — `find` over the corpus root for `*vodka*` / `*cocktail*` returns nothing |
| tx_redeemer_constr/1 used without local declaration "following accepted pilot precedent (CU-017/CU-019)" | **true** — CU-017:56-57 and CU-019:76-78 do exactly this; both ACCEPTed at pilot r2 (verdict headers read) |
| CU-019 factory_marker_policy precedent for the no-call-site parameter | **true** — CU-019 `.clog:29-31` |
| "date field pinned to 2026-09-22 by the ask though today is 2026-09-23" | disclosed discrepancy, **honest** — artifact :10 carries the pin (identical to template §7 practice and accepted CU-019:10); SOURCE.md:12 says 2026-09-23; see F-5 (controller-side) |
| "No compiler route was run per lane law; the controller owns verification" | consistent — VERIFICATION.md's cardalog block is the controller-run gate, and its diagnostic matches my independent run byte-for-byte (§6) |
| VERIFICATION.md cardalog block (:23-28): command, exit 1, state `parse-rejected-route-prelock`, diagnostic 64:59 `'['` | **reproduced byte-for-byte** (§6) |
| Net acceptance relation (LIMITATIONS :47; header :58-62) | accurate at (tx,redeemer) granularity, post-deployment reading; the as-shipped clauseless nuance is under-disclosed → **F-2** (documentation refinement, not dishonesty: the shipped bytes are stricter — fail-closed — than the sentence claims, the safe direction; CLG-19.3's "values fixed at deployment" is disclosed at :39) |
| LIMITATIONS exists with per-language entries incl. an explicit cardalog section (A10) | **true** |

No overstated fidelity claim in the dangerous direction, no missing policy-gap limitation, no fake
verification data → REJECT is not in question. F-2/F-3 are completeness refinements against the
accepted CU-019 disclosure bar, not class-4 triggers.

## 5. Class 5 — License/provenance (blocking): **PASS** (two controller-side observations, F-4/F-5)

- **A1 header block** (artifact:1-12): all twelve keys, exact template §7 order, consecutive lines, file
  begins with them: unit-id :1, corpus-row :2 (CC-0031 ✓ ask + W1-selection row 24), source-repo :3,
  source-commit :4 (`cbc86fc5…` ✓ = the pinned snapshot directory name and the ask), source-path :5
  (✓ file exists at that path), source-sha256 :6 (✓ my hash), license :7 (MIT), purpose :8 (spending —
  A9, = source `spend`), base-commit :9 (`2c2700d…` ✓ = template §7 campaign pin and the ask), date :10
  (2026-09-22, the pin — F-5), lane :11 (`w1-cc-0031-cardalog` — F-4), reviewer :12 (`queued`).
- **`reviewer: queued` is correct**: this is W1 review round 1, no earlier round exists for this
  artifact; CLG-19.1 and template §7 ("The lane always writes the literal `reviewer: queued`");
  the controller fills it after ACCEPT.
- **A8 license hygiene**: MIT in header:7, SOURCE.md:10, and the ask's row data; verified against the
  pinned snapshot's own root `LICENSE` — "MIT License / Copyright (c) 2025 Cardano Foundation" (my read).
  Not GPL/AGPL; no user-decision gate applies.
- SOURCE.md "Provenance verified by lane: yes" (cardalog section): the underlying provenance facts are
  independently true per the row above (the lane's self-report itself is not auditable by design — bias control).

## 6. Class 6 — Parse evidence (blocking): **PASS** — A6 determination: **a6_confirmed: true**

My reproduction, from `/Users/angerman/Projects/zw3rk/cabol`, this session:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.clog:64:59-64:59: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:28 (command, exit, state `parse-rejected-route-prelock`, first
diagnostic line all match; VERIFICATION.md records execution via `_build/install/default/bin/cardalog`,
which is the binary I ran — no build was performed by me). The rejected character is the `[` of the
module export list at :64 — the first non-comment character of the file (lines 1-63 are all `%` lines);
column arithmetic verified (`:- module(` = 10 chars, module name = 46 chars, `, ` → `[` at column 59).
This is the same rejection class as the byte-locked fixture's own baseline (`CLOG-LC2-E-PARSE … 1:33 …
invalid character '['`, HARNESS.md:74; style guide "Read first" §1): the pre-lock route rejects the
locked surface, which is A6 evidence, not a defect.

**A6 limbs** (rubric §5): (a) every locked-surface form the artifact uses is sanctioned by the locked
fixture / Phase 8 authority / style guide — established form-by-form in §2 (the F-1 finding is a
LIMITATIONS documentation condition, **not** an unsanctioned form; the forms themselves carry
fixture/LD-D3/CLG sanction); (b) the parse failure is reproduced (above) and logged
(VERIFICATION.md:23-28). Both limbs hold → **a6_confirmed: true**. As in CU-019-cardalog r1 §8, this
certifies under a REVISE verdict only that the revise round must **not** touch the locked spelling to
satisfy today's route; after the corrections land and the artifact hash re-verifies, the re-review can
confer `accepted-pending-route` without re-litigating A6.

---

## 7. Findings and exact corrections

### F-1 (blocking; class 2 — CLG-12's documentation condition on the supplemental directive forms; documentation-only correction, artifact byte-identical)

CLG-12 (`sections/cardalog.md:290-293`): "No canonical `.clog` uses the directive forms yet (repo
grep) — they are authority-sanctioned supplemental forms, not fixture-attested; **note that in
`LIMITATIONS.md`** when used." The artifact uses them at :75-89 (five local relations). The note
exists nowhere in the unit: my grep of the cardalog LIMITATIONS section for
`directive|CLG-12|LD-D3|supplemental|predicate/1|argument/4|determinism/2` returns **zero hits**
(extended-vocabulary cross-reference run this session). The cardalog section (:37-51) never mentions
the directive block; artifact:73-74 cites LD-D3 for the *mode choice* only and nowhere discloses the
forms' supplemental/not-fixture-attested status; LIMITATIONS :48's "whole locked surface is
accepted-pending-route per A6" states the disposition but not the forms' pedigree (fixture-attested
vs authority-sanctioned). The unit flags **every other** non-fixture-attested choice — tx_redeemer_constr
"unattested" (:48), redeemer-pattern head (:48), no-datum-module (:49), precedent reliance (:51) — so
the omission is an internal inconsistency in the unit's own disclosure practice, not a stylistic quibble.

Adjudication of the split pilot precedent (recorded for the controller): CU-019-cardalog r1 graded
this exact omission **blocking** (F-1, sole finding; correction C-1 applied verbatim at r2 → ACCEPT;
CU-019 LIMITATIONS:55 is the resulting note). CU-148-cardalog r1 graded it **advisory** — but only
because that unit's document set carried a *generic* substance sentence ("rest on sibling precedent
rather than locked-fixture attestation", CU-148 LIMITATIONS:38) plus the pending-route item plus
header authority citations. CU-031 has no such generic sentence — its precedent-reliance sentence
(:51) is scoped to `tx_redeemer_constr/1` alone — so the CU-148 substance test is not fully met, and
the CU-019 bar (the stricter, subsequently validated one, and the one CLG-12's imperative supports)
governs. Holding CU-031 to the CU-148 advisory bar while CU-019's identical omission cost a revise
round would apply two documentation standards to the same guide mandate.

**Correction C-1 (required; the only blocking item).** Add one bullet to the **cardalog** section of
`examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/LIMITATIONS.md`
(after :48 reads naturally), wording sufficient as-is (mirrors CU-019 LIMITATIONS:55):

> "- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:75-89) used for the five local relations: authority-sanctioned supplemental forms that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary (dispatch.clog:6-14) — pending-route with the whole artifact."

**The artifact must stay byte-identical** (sha256 `e9a2b78329cd7ac44afe9f30619e09b6253e8d4b4f1c71e25e96e8661574c596`
re-verified after the round). Do **not** convert any directive to Mercury spelling (CLG-12 DON'T), do
**not** delete the directive block (LD-D3 requires declarations for user-defined relations), and do
**not** rewrite anything into pre-lock spelling to please the route (rubric §5; CLG-01 "never
downgrade" law).

### F-2 (non-blocking; class 1/4 documentation completeness — rides with C-1; CU-019 r1 F-2 treatment)

The net-acceptance sentence (LIMITATIONS :47) describes the **post-deployment** relation without the
as-shipped consequence: `funds_owner/1` is clauseless, so as shipped both `funds/1` clauses fail
closed and the artifact accepts nothing until deployment supplies the owner fact(s). The accepted
CU-019 record states exactly this (LIMITATIONS :57: "factory_owner/1 is clauseless pending deployment
facts: as shipped the signer leg fails closed, so the artifact accepts a subset of the source until
deployment supplies the owner"). The imprecision is in the safe direction (shipped bytes are stricter
than claimed) and CLG-19.3's "values fixed at deployment" is disclosed at :39 — hence non-blocking.

**Correction C-2a (rides with C-1).** Add one bullet to the same section (after :47 or :39), mirroring
CU-019:57:

> "- funds_owner/1 is clauseless pending deployment facts: as shipped the signer leg fails closed, so the artifact accepts nothing until deployment supplies the owner; the recorded net acceptance relation describes the post-deployment program."

### F-3 (non-blocking; documentation completeness — rides with C-1)

The `_OwnDatum` spent-datum-slot choice (artifact :112, :125) has no locked-fixture precedent (the
fixture binds `just(vesting_datum(...))` at fixture:14-15). It is argued thoroughly in the artifact
(header :39-41; comment :102-107, LD-D1-cited) and follows the accepted CU-019:86-91 form, but — unlike
CU-019's record (LIMITATIONS :58) — the unit's LIMITATIONS carries no entry for it.

**Correction C-2b (rides with C-1).** Add one bullet mirroring CU-019:58:

> "- Ignored spent-datum slot _OwnDatum (artifact:112,125) has no locked-fixture precedent (fixture binds just(...)); chosen because the source ignores its spent datum (_datum_opt: Option<Data>, funds.ak:22); the schema still validates the position per LD-D1."

### F-4 (observation; controller-side, not an artifact defect)

Lane id: artifact:11 reads `w1-cc-0031-cardalog` — the uniform, controller-assigned W1 convention
(my grep: **all 24** W1 `.clog` headers read `w1-cc-<row>-cardalog`; template §7 makes `<LANE-ID>` a
controller fill-in). CLG-19.2 describes unit-based `wave-<unit-slug>-cardalog` ids "matching
coverage.jsonl"; the header/coverage spelling reconciliation is an already-queued integration-gate
item (pilot-t17 S-9: "verified as real, keep it at the integration gate"; CU-148 r1 advisory A-2
same treatment). I did not read coverage.jsonl (ledger — off-limits per my ask), so ledger alignment
is unverified by me. A1 is satisfied: the header carries the author lane id.

### F-5 (observation; controller-side)

Date: artifact:10 `% date: 2026-09-22` (the work-order pin — identical to template §7 practice and to
accepted CU-019:10) vs SOURCE.md:12 "Translation date: 2026-09-23". The lane disclosed the pin itself
(LIMITATIONS :51) — honest; the two controller-side records disagree and should be reconciled at
integration. Not an artifact defect; no correction demanded of the revise lane.

### F-6 (observation; wave-wide, for the controller's batching decision)

My cross-reference (`:- predicate` usage vs note presence in each unit's cardalog LIMITATIONS section)
flags the same dedicated-note omission in 8 further directive-using artifacts: CU-021 (3 predicates),
CU-030 (3), CU-038 (3), CU-061 (3 — has LD-D3 mentions but no note-form bullet), CU-089 (1), CU-148 (1,
pilot — accepted advisory at r1 on its own facts), CU-164 (1), CU-207 (1); while CU-022, CU-037,
CU-039, CU-040, CU-111, CU-117, CU-144, CU-154, CU-204 do carry notes. If the controller prefers the
CU-148 advisory bar over the CU-019 revise bar, that choice should be made once at wave level; my
verdict applies the CU-019 bar to CU-031 because CU-031's document set lacks the generic substance
sentence CU-148's advisory rested on. A batched documentation-only revise (LIMITATIONS edits, all
artifacts byte-identical) would resolve the wave consistently within one round per unit.

---

## 8. Checks run (commands, this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `shasum -a 256 examples/corpus-idiomatic/.../CU-031-….clog` → `e9a2b78329cd7ac44afe9f30619e09b6253e8d4b4f1c71e25e96e8661574c596` ✓ matches ask pin.
2. `shasum -a 256 <corpus>/…/funds.ak` → `1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019` ✓ matches ask/header/SOURCE.md pins.
3. Read funds.ak (82 lines) and intent.ak in full; verified every line cite in artifact/LIMITATIONS (§1, §4 tables).
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic byte-identical to VERIFICATION.md:28 (§6). No build performed.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…ff5` ✓ matches the style guide's recorded value; fixture read in full.
6. Read FC05 dispatch.clog in full; grep-verified FC06 dispatch.clog tag idiom (:18-22).
7. Extracted LD-D1..LD-D4 from PHASE8-DESIGN-ACTIONS.html (`sed -n '771,880p'` + tag strip) — verbatim quotations in §2/§6.
8. `sed -n '15,45p' src/cardalog/syntax.mli` (HEAD) and `git show 2c2700dcc…:src/cardalog/syntax.mli | sed -n '23,36p'` (base commit) — directive vocabulary identical at both.
9. Read CU-019 `.clog` (96 lines) in full; CU-017 `.clog` selector grep (:56-57); CU-019 LIMITATIONS cardalog section in full; pilot-r1 CU-019-cardalog F-1/C-1 text; pilot-r1 CU-148-cardalog CLG-12 adjudication + A-2; pilot-r2 CU-017/CU-019-cardalog verdict headers (ACCEPT, a6_confirmed true); pilot-t17 S-7/S-9 text.
10. `sed -n '1,20p' <corpus>/…/simple-wallet/onchain/aiken/aiken.lock` → sidan-lab/vodka 0.1.23 at :10-12 ✓; `find <corpus-root> -iname '*vodka*' / -iname '*cocktail*'` → zero results ✓ (LIMITATIONS :51 claim true).
11. Read pinned-snapshot root `LICENSE` head → "MIT License / Copyright (c) 2025 Cardano Foundation" ✓.
12. Header-block key/order comparison against WORK-ORDER-TEMPLATE.md §7 (`sed -n '95,126p'`) — twelve keys, exact order ✓.
13. Forbidden-form grep over the artifact (`->`, `;`, `\+`, `not(`, `findall|forall|once(|bagof|setof|assert|retract|=..|call(`, `!`, `pkh`, ≥16-hex strings): code hits zero; comment hits only (§2).
14. Non-comment line inventory via awk (§2 table is exhaustive against it).
15. Lane-id census: `grep -rn "^% lane:" …/*/*.clog` → all 24 W1 cardalog headers `w1-cc-<row>-cardalog`; directive-note cross-reference over all 34 units (F-6 output).
16. Column arithmetic for 64:59 (`[` of the module export list) verified by character count.
17. W1-selection.md row 24 (CC-0031/CU-031, MIT, hard) and HARNESS.md cardalog baseline (:25, :74) read.

## 9. What I did NOT check

- **Ledgers** (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — off-limits per my ask; consequently the header lane-id ↔ coverage-lane-id alignment (F-4) and the coverage/queue status of this unit are unverified by me.
- **`cardano_plutus_v3` module contents** (relation list, `tx_redeemer_constr/1` membership, TxInfo schema arities): named-but-unbuilt product at the base commit (CLG-15 table) — sanction judged from the fixture, LD-D1/LD-D3 text, FC05/FC06 declarations, and accepted pilot precedent, as the campaign's own reviewers did.
- **vodka/cocktail helper semantics** (`inputs_with`, `token_minted`, `key_signed`) against library source — not vendored in the corpus snapshot (my find, §8.10); like the lane, I grounded them in funds.ak's own usage/comments. All six affected legs are recorded gaps regardless, so nothing in the verdict depends on their exact behavior.
- **Route behavior beyond the named gate**: no `dune build`, no `make`, no other cardalog subcommand, no fixture re-parse (HARNESS.md baseline quoted, not re-run); no execution of corpus code.
- **The unit's other four language artifacts** (.abas/.cabol/.karda/.pascard) — outside this review's scope; read only where quoted above as wave-convention evidence (lane-id census).
- The translator's self-report — not in the repo; not requested or reconstructed (bias control).
- Whether `tx_signer/2`-over-`signatories_of(1)` set-equals V3 `extra_signatories` at runtime — settled campaign surface semantics (fixture + all accepted pilots); not re-litigated here.

## 10. Verdict

**REVISE** (one blocking class-2 finding F-1, documentation-only; non-blocking F-2/F-3 ride with the
correction; artifact unchanged at sha256 `e9a2b78329cd7ac44afe9f30619e09b6253e8d4b4f1c71e25e96e8661574c596`)
· **a6_confirmed: true** — per CU-019-cardalog r1 §8 semantics: the revise round must not touch the
locked spelling; once C-1 (+C-2a/C-2b) land in LIMITATIONS.md and the artifact hash re-verifies, the
re-review can confer `accepted-pending-route` without re-litigating A6. Rubric §2: class-2 finding →
REVISE; §4: this consumes revise round 1 of 2 for this artifact.
