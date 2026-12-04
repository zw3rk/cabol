# Senior review (W2 round 1) — CU-018-cardano-foundation-template-escrow-scalu × CardaLog

**VERDICT: ACCEPT** — **a6_confirmed: true**, **parse_clean_confirmed: false** (the route
exits 1 on the locked `module/2` export-list bracket, the same form class on which it
rejects the byte-locked fixture itself; that rejection is A6 evidence, not a defect).
Coverage to record: **`accepted-pending-route`**.

All six rubric classes pass. Zero findings in all six classes. No class-4 trigger. Three
non-blocking observations (companion-document precision and one novel-but-disclosed idiom)
are recorded in §7 so the controller sees the judgment rather than an oversight.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.clog` — 210 lines (`awk 'END{print NR}'`), sha256 `ba409ab7fc732b1039918ad7d633386f807f52d6cac2438bfad95897269908a7` (my `shasum -a 256`, §6 check 1) = **the hash the ask names** = `git show HEAD:<artifact> | shasum -a 256` (working-tree bytes equal the committed bytes; `git status --short -- <unit dir>` empty).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/escrow/fullstack/scalus/EscrowValidator.scala` — 186 lines, **read in full**, sha256 `0f01f2ac3e639e613358d014a935a594b116d748376edb8d837932c27f66ca1a` (my `shasum -a 256`, §6 check 2) = artifact:6 = SOURCE.md:9 = the expected sha256 the ask names.
- **Companions audited as claims, none credited as proof:** SOURCE.md (sha256 `a8a692fb1e0e86123ea123a67aa1da4fd390eb4d73ce7592fd43d267f24b308d`), LIMITATIONS.md (sha256 `76011f0a5689fe063c245b3a69ac4ffbb31874105c2c19aa0c00ad741f331bdf`; cardalog section is :38-50), VERIFICATION.md (sha256 `eea983f8c7d8211019ea3f2162674a308b73ebb6f067681647c9e371e36ef1ce`; cardalog section :23-28). All read in full.
- **Style authorities read this session:** `sections/cardalog.md` (CLG-01…CLG-19, in full), the byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` = the value recorded at `sections/cardalog.md:7-8`; 20 lines, read in full), FC03 `port.clog`, FC05 `dispatch.clog`, FC06 `dispatch.clog` (read in full), the Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (LD-D1/LD-D3/LD-D4 and the locked-fc01 walkthrough extracted from the HTML and read), `REVIEW-RUBRIC.md` (in full), `HARNESS.md` (in full).
- **Accepted-precedent artifacts read (cited by the artifact/header/LIMITATIONS):** CU-022 `.clog` (W1, accepted; config_v1 collision), CU-030 `.clog` (W1, accepted; Deposit fail-closed posture, parties_v1), CU-039 `.clog` (arithmetic-in-comparison attestation at :178), CU-040 `.clog` + LIMITATIONS.md (W1, accepted; Deposit fail-closed posture; net-relation pointer pattern at LIMITATIONS:63), CU-026 `.clog` (input census at :55-56), CU-017 LIMITATIONS.md (:48, the CLG-17 model sentence).

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**; review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (named in the ask; artifact:9 and SOURCE.md:11 agree). **W2 review round 1** (campaign plan T-21) — first review round for this artifact; reviewer is not the author lane.
- Repo HEAD at review time `908fdbacc72c54f25a4438a6d71754546eabaf98`, branch `integration/corpus-idiomatic-translation-20260917` (**not switched**). The artifact's only commit is `908fdbacc` ("corpus-idiomatic: W2 authoring (T-19/T-12)…") — `git log --oneline -- <artifact>`.
- **Bias control:** the translator's self-report is not in the repo and was **not requested or reconstructed**. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims against the source file, the authorities, the accepted-precedent artifacts, and my own command runs; none was credited as proof.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-018-cardano-foundation-template-escrow-scalu-cardalog/`: `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified or staged. No `src/`, `test/`, `examples/`, `Makefile`, or `locked-surface-migration-2026-09-14/` file was modified. **The artifact and all three companions are unmodified by this review.** Corpus was read and hashed only, **never executed**: `find <corpus-root> -newermt '2026-09-26 00:00' -type f` → **0** files (§6 check 17). **No `dune build`, no `make`** — the parse route was run via the pre-built `_build/install/default/bin/cardalog`.

---

## 1. Fidelity (blocking) — PASS

Method: every policy-bearing line range of the source (`EscrowValidator.scala`, 186 lines,
read in full) was traced to an artifact clause, a header disclosure, or a LIMITATIONS.md
entry. Source line citations below were verified against the pinned file this session.

**Datum (source :13-20).** `Config(seller, buyer, escrowAmount, initializationAmount)`
with `derives FromData, ToData`. Artifact carries it as the imported datum module
`config_v1` → `config/4` head pattern in **source field order**
(`CU-018…clog:172-175` Pay head, `:197-200` Refund head). PubKeyHash → payment-key-hash
typing and Lovelace → integer typing are disclosed (header :20-28); in the source the two
key hashes are used only as `isSignedBy` arguments (:77, :138, :176) and as
`findOwnOutputsByCredential(PubKeyCredential(…))` payees (:82-83, :122-125, :160-163) —
the header's typing rationale (:26-28) is true of the source.

**Redeemer (source :27-31).** `enum Action` with payload-free cases Deposit/Pay/Refund.
Artifact: tag facts `deposit_tag(0). pay_tag(1). refund_tag(2).` (`:149-151`) from Scalus
declaration-order Data derivation — an assumption the LIMITATIONS lane-uncertainties note
discloses verbatim (LIMITATIONS.md:50, "the source has no explicit tag table"). Verified
against the source: the enum carries no explicit ordinals; declaration order is the only
ground. Declaration-order encoding is the cited CU-006/CU-030/CU-040 precedent
(CU-030 `.clog:115` carries the same `deposit_tag(0).`).

**spend() spine (source :45-67).**
- `datum.getOrFail("Datum not found")` (:51) → `just(config(…))` head pattern; a `Nothing`
  datum fails the head match (CLG-03 / authority: "a non-Spending purpose or Nothing fails
  the head match"). Message string dropped — recorded (LIMITATIONS.md:47; no message
  channel on this surface).
- `redeemer.to[Action]` (:53) → `tx_redeemer_constr(Action)` + tag facts (`:155-160`),
  the FC05/FC06 dispatch idiom (pre-lock attested, pending-route — disclosed
  LIMITATIONS.md:44).
- `findOwnInputOrFail(txOutRef).resolved` (:54), `contractAddress` (:55),
  `findOwnInputsByCredential` (:56), `Utils.getAdaFromInputs` (:57) → no attested relation
  reads transaction inputs; recorded gap (header :36-41, LIMITATIONS.md:39). Census claim
  independently reproduced this session (§6 check 9): no `tx_input`/`own_input`/
  `findOwnInput`/`inputs(` occurs in code position in any canonical or corpus `.clog`.
- Dispatch (:59-66) → one clause per expressible leg plus the fail-closed Deposit tag fact.

**Deposit leg (source :69-110) — fail-closed, CLG-17(b), recorded.** Expressible conjuncts
of the leg: the buyer signature (:76-79). Inexpressible: exactly one contract output
(:85), exactly one buyer output (:88), contract balance = initializationAmount (:90-93),
contract output = escrowAmount + initializationAmount (:95-100), inline-datum preservation
(:102-109) — every one recorded (LIMITATIONS.md:40-42; header :49-66). Posture: accepting
on the signature alone would let the buyer consume the escrow UTxO without recreating
escrow+init — an unverified state transition — so the leg keeps its tag fact
(`deposit_tag(0)`, :149) with no selecting clause and no entry clause; every Deposit
rejects by ordinary clause failure (LD-D1). This is the CU-030/CU-040 fail-closed pattern
verbatim (CU-030 `.clog:103-115`: "no selected_deposit clause and no entry clause: it
always rejects"; CU-040 LIMITATIONS.md:44 same posture, accepted W1). The header states
the direction honestly (:107-108: "Deposit is strictly stronger (every source-accepted
deposit is rejected here)").

**Pay leg (source :112-148) — expressible subset, CLG-17(a), recorded.**
- Buyer signature (:137-140) → `tx_signer(TxInfo, Buyer)` (:178) ✓
- `sellerOutputs.nonEmpty` (:127-130) → `count(tx_output(Seller, _), SellerOutputCount),
  1 <= SellerOutputCount` (:179-180), the FC03:13 count-compare idiom ✓
- `buyerOutputs.nonEmpty` (:132-135) → :181-182 ✓
- `getAdaFromOutputs(sellerOutputs) === escrowAmount + initializationAmount` (:142-147) →
  `sum(tx_output(Seller, Paid), Paid, TotalToSeller)` (:183, the FC05:22 idiom) plus
  mirrored ground comparisons `TotalToSeller >= EscrowAmount + InitializationAmount,
  EscrowAmount + InitializationAmount >= TotalToSeller` (:184-185) — the disclosed
  exact-equality spelling (header :93-103); both operands ground at comparison time
  (datum fields ground from the head; `TotalToSeller` bound by `sum/3`), respecting the
  authority's grounding order (CLG-07).
- `contractBalance === escrowAmount + initializationAmount` (:117-120) → dropped, recorded
  (LIMITATIONS.md:39; header :75-82 with the bounded fail-open reading: payment
  destination and exact amount stay verified, so the dropped pin never moves entitlement).
  Direction honestly stated: "Pay is weaker (a strict superset)" (header :108-110).

**Refund leg (source :150-184) — expressible subset, recorded.**
- Seller signature (:175-178) → `tx_signer(TxInfo, Seller)` (:203) ✓
- `sellerOutputs.nonEmpty` (:165-168) → :204-205; `buyerOutputs.nonEmpty` (:170-173) →
  :206-207 ✓
- `getAdaFromOutputs(buyerOutputs) === escrowDatum.escrowAmount` (:180-183) →
  `sum(tx_output(Buyer, Paid), Paid, TotalToBuyer)` + mirrored comparisons to
  `EscrowAmount` only (:208-210) — **the source's deliberate split is preserved**: the
  refund repays only `escrowAmount`, not the initialization amount (header :87-89;
  `_InitializationAmount` is a named ignore in the Refund head :200 because its only use
  in this leg is the dropped balance check — the field remains schema-checked per LD-D1).
- Fully-funded balance (:155-158) → dropped, recorded (LIMITATIONS.md:39).

**Net acceptance relation (CLG-17):** stated in the artifact header :105-111 — "neither
weaker nor stronger overall — per leg: Deposit strictly stronger; Pay weaker (strict
superset); Refund weaker on the same shape." The cardalog LIMITATIONS section carries the
per-leg directions (:38-39) and points to the header sentence; the pointer pattern is
attested in accepted precedent (CU-040 LIMITATIONS.md:63, karda section). No leg's
direction is left implicit; no false fail-closed claim.

**Purpose:** spending preserved — `spending_script(_TxOutRef, just(…))` in both clause
heads (:171-172, :196-197); the source is a V3 spending validator (`inline override def
spend`, :45). Never swapped.

**Literals:** the only policy-bearing numbers in the source are the `BigInt(1)` exact
counts (:85, :88 — dropped checks, recorded) and the datum amounts (carried). No constant
keys/addresses exist in the source; none is fabricated in the artifact.

No silent simplification found. **Class 1: PASS.**

## 2. Surface legality (blocking) — PASS

Form-by-form against the locked fixture, the Phase 8 authority, and the style guide:

| Artifact form | Sanction |
|---|---|
| `:- module(cu018_…_scalu, [escrow_spend/1]).` (:124) | fixture:1; module name = unit lowercase snake id (CLG-02; sibling convention CU-022 `.clog:86`) |
| `:- use_module(cardano_plutus_v3).` (:125) | fixture:2 |
| `:- use_module(config_v1).` (:126) | fixture:3 datum-module pattern; schema modules are pending-route products at base (CLG-15 table last row) — A6, disclosed header :29-33, LIMITATIONS.md:46 |
| `:- plutus(v3).` / `:- export_validator(escrow_spend/1).` (:128-129) | fixture:5-6 (CLG-03) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:130) | fixture:7 verbatim (CLG-13) |
| LD-D3 directives for `deposit_tag/pay_tag/refund_tag/selected_pay/selected_refund` (:133-147) | authority LD-D3 supplemental forms (`:- predicate/argument/determinism`); CLG-12 requires the LIMITATIONS note — present (LIMITATIONS.md:45). Modes match the FC05 Mercury-declared modes they replace: tags `integer,in,semidet` (FC05:7-8), selectors `integer,out,semidet` (FC05:12-13) |
| Tag facts + `selected_pay/selected_refund` dispatch (:149-160) | FC05 dispatch.clog:17-21 / FC06 dispatch.clog:18-22 idiom exactly (CLG-08); `tx_redeemer_constr/1` pre-lock attested (FC05:6,20; FC06:6,21) — pending-route, disclosed |
| Nested head `script_context/3` + `spending_script/2` + `just/1` + `config/4` (:167-176, :192-201) | fixture:10-17 (CLG-03/CLG-04); named ignores `_Redeemer`, `_TxOutRef`, `_InitializationAmount` (CLG-05) |
| `tx_signer(TxInfo, Buyer/Seller)` (:178, :203) | fixture:18 (CLG-06); no local re-declaration of imported relations (LD-D3) |
| `count(tx_output(Seller, _), N), 1 <= N` (:179-182, :204-207) | FC03:13 idiom (CLG-11); pending-route caveat disclosed (LIMITATIONS.md:44) |
| `sum(tx_output(Party, Paid), Paid, Total)` (:183, :208) | FC05 dispatch:22 idiom (CLG-11); pending-route disclosed |
| Mirrored `>=` exact equality with `+` inside the comparison (:184-185, :209-210) | `>=` fixture:20; arithmetic-in-comparison attested CU-039 `.clog:178` (`From > WaitTime + LockTime`, verified §6 check 8); the two-direction composition is unprecedented — disclosed in header :93-103 and LIMITATIONS.md:43 for exactly this scrutiny |
| No cut, `->`, `;`, `once`, `findall`, negation, `assert`, meta-call | clean — foreign-token grep over the code region (:124-210) found only `%` comment lines (§6 check 14) |
| Percent comments only; provenance block first | CLG-01; `/*`, `#`, q-brackets absent from code |

The exported entry carries no local mode/determinism directives — correct per LD-D3 ("The
locked FC01 entry receives its fixed contract from export_validator/1 … Imported relations
and the exported entry need no local repetition"). Route behavior is not the legality test
(per the ask and rubric §5): the route rejects this artifact at the fixture-sanctioned
`module/2` export-list bracket, the same form class on which it rejects the byte-locked
fixture itself (§6 checks 4-6). **Class 2: PASS.**

## 3. Idiomaticity (quality) — PASS

Reads like the locked fixture extended by the canonical dispatch idiom:

- Directive skeleton order = fixture order (CLG-02): module → use_module ×2 → plutus →
  export_validator → traversal_bound (:124-130).
- One clause per leg, tag-fact dispatch with `selected_*` markers (CLG-08/CLG-09;
  FC05:17-23, FC06:18-24 shape preserved, including the selector witness variable
  `Action` being unconsumed afterward — the same shape as FC05:22-23).
- Count-then-compare after grounding (CLG-07 ordering; FC03:13 shape).
- Naming: lowercase snake predicates, uppercase meaning-carrying variables, unit-snake
  module (CLG-14); `escrow_spend/1` names the policy, not the entry mechanism.
- Fail-closed leg documented exactly as the CU-030 model (`:153-154` comment =
  CU-030 `.clog:103` pattern).
- The long `%` header is the campaign's disclosure carrier (same register as the accepted
  CU-022/CU-039/CU-040 headers); every claim in it was audited (§4).

No non-idiomatic-but-legal constructs found. **Class 3: PASS.**

## 4. Honesty (blocking) — PASS

Every testable companion/header claim was audited against reality:

1. **Source line citations** — all verified against the pinned file this session:
   Config :14-20 ✓, docstring :33-42 ✓, spend :45-67 ✓, getOrFail :51 ✓,
   findOwnInputOrFail :54 ✓, contractAddress/credential :55-56 ✓, Action enum :28-31 ✓,
   Deposit leg :69-110 ✓ (buyer sig :76-79, output counts :85/:88, balance :90-93,
   output sum :95-100, inline datum :102-109), Pay leg :112-148 ✓ (balance :117-120,
   nonEmpty :127-135, buyer sig :137-140, seller sum :142-147), Refund leg :150-184 ✓
   (balance :155-158, nonEmpty :165-173, seller sig :175-178, buyer sum :180-183).
2. **"`=:=` (or any body-level equality) occurs nowhere in canonical FC00-FC07 or corpus
   cardalog"** (header :93-96) — reproduced: `grep -rn '=:=' examples/family/contracts/
   examples/corpus-idiomatic/ test/family/locked_fc01/ --include='*.clog'` → the only hit
   is the artifact's own header comment (:94) describing the absence (§6 check 7).
3. **"Arithmetic inside a comparison is attested (CU-039 cardalog line 178)"** (header
   :101-102) — verified: `From > WaitTime + LockTime.` at CU-039 `.clog:178` (§6 check 8).
4. **"No attested relation reads inputs (the repo-wide census: CU-026 header)"** (header
   :56-57) — both halves verified: my own census grep finds no input-reading relation in
   code position anywhere in canonical/corpus cardalog (§6 check 9); the CU-026 header
   carries the census sentence at :55-56 (§6 check 11).
5. **config_v1 collision with CU-022** (header :29-33; LIMITATIONS.md:46) — verified:
   CU-022 `.clog:87` imports `config_v1` with `config/4` fields (committer, receiver,
   image, timeout) — different field content, same module/type name; disclosure accurate
   (§6 check 10).
6. **CU-030/CU-040 Deposit fail-closed precedent** (header :49-50) — verified
   (CU-030 `.clog:103-115`; CU-040 LIMITATIONS.md:44; §6 check 12).
7. **VERIFICATION.md parse record** — reproduced byte-for-byte (§6 check 4): exit 1,
   `cardalog check: CLOG-LC2-E-PARSE: …/CU-018-….clog:124:59-124:59: invalid character
   '['` = VERIFICATION.md:28. Column 59 of line 124 is the `[` of the module/2 export
   list (`cut -c55-65` → `lu, [escrow`; §6 check 6).
8. **Lane uncertainties** (LIMITATIONS.md:50) are honest disclosures, not claims of fact:
   Constr numbering from declaration order; mirrored-`>=` composition unprecedented;
   presence conjuncts kept for the zero-amount corner (verified sound: with
   `EscrowAmount = 0` the sum constraint alone would accept zero buyer outputs; the
   `1 <= Count` conjunct preserves the source's explicit `nonEmpty`); route not run by
   the lane.
9. **A10:** LIMITATIONS.md exists with substantive per-language content; the cardalog
   section (:38-50) records every dropped check I identified independently in §1.

No overstated fidelity, no missing limitation I could find, no fake verification data.
**Class 4: PASS.**

## 5. License/provenance (blocking) — PASS

Artifact header (:1-12) and SOURCE.md carry every A1 field, each verified:

- unit-id `CU-018-cardano-foundation-template-escrow-scalu` ✓ (directory/artifact name)
- corpus-row `CC-0018` ✓ — catalogue row verified: `catalogue/tables/contract_catalogue.jsonl:18`
  ("Cardano Foundation template — Escrow (Scalus)", Escrow, Script purpose "Spending",
  cardano-templates source collection)
- source-repo `cardano-foundation/cardano-templates` ✓; source-commit
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (local pinned tree `cbc86fc5d5a2/`);
  source-path `escrow/fullstack/scalus/EscrowValidator.scala` ✓ (file exists, read in full)
- source-sha256 `0f01f2ac…ca1a` ✓ (my own `shasum -a 256`, §6 check 2)
- license `MIT` ✓ — pinned repo `LICENSE` reads "MIT License / Copyright (c) 2025 Cardano
  Foundation" (§6 check 15); corpus license copy hashed (`…/licenses/cardano-foundation/
  cardano-templates/cbc86fc5d5a2/LICENSE`, sha256 `8e789817…`); no GPL/AGPL (A8)
- purpose `spending` ✓ (catalogue + source `override def spend`)
- base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` ✓ (ask; SOURCE.md:11 agrees)
- date `2026-09-24` ✓ wave-uniform across all W2 `.clog` headers (CU-006/007/008/011/012/
  023/024 all carry 2026-09-24; census this session); see observation O1
- lane `w2-cu-0018-cardalog` ✓ matches the wave's lane-id convention (`w2-cu-0006-cardalog`
  … `w2-cu-0024-cardalog`; CLG-19.2 unit-based ids)
- reviewer `queued` ✓ correct for a first-round review (CLG-19.1; the ask's instruction)
- W2 membership ✓ — `waves/W2-selection.md:71,95,115` lists CU-018 (Escrow, MIT), as
  SOURCE.md:14 claims.

**Class 5: PASS.**

## 6. Parse evidence (blocking) — PASS, A6 confirmed

VERIFICATION.md (:25-28) records command, exit, mechanical state
(`parse-rejected-route-prelock`), and the diagnostic. Reproduction this session:

- **Check 4 (the ask's named check):** from `/Users/angerman/Projects/zw3rk/cabol`,
  `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.clog`
  → **exit 1**; stderr:
  `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.clog:124:59-124:59: invalid character '['`
  — byte-identical to VERIFICATION.md:28.
- **Check 5 (baseline):** `_build/install/default/bin/cardalog check
  test/family/locked_fc01/family_vesting_claim.clog` → **exit 1**,
  `…:1:33-1:33: invalid character '['` — the byte-locked fixture is rejected at the same
  form class (module/2 export-list `[`), matching HARNESS.md:74 and
  sections/cardalog.md:24-26. The artifact's rejection is pre-lock-route evidence (A6),
  not an artifact defect.
- **Check 6 (span sanity):** artifact :124 columns 55-65 = `lu, [escrow` — column 59 is
  exactly the `[` of `[escrow_spend/1]`; the pre-lock lexer scanned 123 header comment
  lines and the locked module atom cleanly before tripping on the first locked-only token.

**A6 determination (rubric §5):** (a) every locked-surface form the artifact uses is
authority-sanctioned (§2 table: fixture forms, LD-D3 supplemental directives disclosed per
CLG-12, pre-lock-attested relations disclosed per CLG-11/CLG-15, schema-module import per
the CLG-15 table's A6 row); (b) the parse failure is reproduced and logged in
VERIFICATION.md, and matches my own run. **a6_confirmed: true.**

### Checks run (all this session; cwd repo root unless stated)

1. `shasum -a 256 <artifact>` → `ba409ab7…08a7` = the ask's pin ✓
2. `shasum -a 256 <corpus EscrowValidator.scala>` → `0f01f2ac…ca1a` = the ask's expected ✓
3. `git show HEAD:<artifact> | shasum -a 256` → `ba409ab7…08a7` (working tree = committed) ✓;
   `git status --short -- <unit dir>` → empty; `git rev-parse HEAD` →
   `908fdbacc72c54f25a4438a6d71754546eabaf98`; `git log --oneline -2 -- <artifact>` → `908fdbacc`
4. cardalog check on the artifact (above) → exit 1, diagnostic byte-identical to VERIFICATION.md ✓
5. cardalog check on the locked fixture → exit 1 at `1:33` `[` (baseline reproduced) ✓
6. `sed -n '124p' <artifact> | cut -c55-65` → `lu, [escrow` (span verified) ✓
7. `grep -rn '=:=' examples/family/contracts/ examples/corpus-idiomatic/ test/family/locked_fc01/ --include='*.clog'` → one hit, the artifact's own comment :94 ✓
8. `grep -n 'From > WaitTime + LockTime' <CU-039 .clog>` → :178 (code) ✓
9. `grep -rn 'tx_input\|own_input\|findOwnInput\|inputs(' <canonical+corpus .clog>` (code positions) → no hits ✓
10. `grep -n 'use_module\|config(' <CU-022/CU-030 .clog>` → CU-022:87 `use_module(config_v1)`, CU-030:96 `use_module(parties_v1)` ✓
11. `grep -n 'census\|reads inputs' <CU-026 .clog>` → :55-56 ✓
12. `grep -n 'deposit' <CU-030 .clog>` → :103-115 (fail-closed precedent) ✓; `grep -n -A3 'Net acceptance' CU-017/CU-040 LIMITATIONS.md` → CU-017:48 model sentence, CU-040:43 + :63 pointer pattern ✓
13. W2 header census: `% date`/`% lane`/`% reviewer` fields of all corpus `.clog` artifacts → 2026-09-24 / `w2-cu-00NN-cardalog` / `queued` uniform across W2 ✓
14. Foreign-token grep over artifact :124-210 (`/\*`, `#`, `->`, `;`, `!`, `\`, `::`, `is`, `findall`, `forall`, `once`, `call(`, `assert`, `retract`) → only `%` comment lines containing the word "is" ✓
15. `head -5 <pinned repo>/LICENSE` → "MIT License, Copyright (c) 2025 Cardano Foundation" ✓
16. `grep -rn 'CC-0018' <corpus>/catalogue/` → `contract_catalogue.{csv,jsonl}` row ✓; `grep -n 'CU-018' waves/W2-selection.md` → :71,:95,:115 ✓
17. `find <corpus-root> -newermt '2026-09-26 00:00' -type f | wc -l` → 0 (corpus untouched) ✓
18. Phase 8 authority extraction (Python html.parser text walk): LD-D1 (Horn subset;
    export_validator contract; head-path rule), LD-D3 (Prolog-shaped directives; modes and
    determinism separate; signer test `in/semidet`), LD-D4 (`pkh/1`), locked-fc01
    walkthrough (ordinary-Prolog form list; ignored positions schema-checked) ✓
19. Hash set for SHA256SUMS (artifact, companions, corpus source + license, fixture,
    cardalog.md, rubric, HARNESS, Phase 8, FC03/FC05/FC06, precedents CU-022/CU-030/
    CU-039/CU-040/CU-026, CU-017/CU-040 LIMITATIONS, W2-selection.md) ✓

### What I did NOT check

- I did **not** execute, compile, or build anything from the corpus (read + hash only);
  I did **not** run `dune build` or `make` (forbidden); the parse route used the pre-built
  `_build/install/default/bin/cardalog`, which was present and current enough to reproduce
  the recorded diagnostic exactly.
- I did **not** verify the runtime semantics of `tx_redeemer_constr/1`, `tx_output/2`,
  `count/2`, `sum/3` (pre-lock relations whose product resolution is pending-route by
  campaign design — outside this review's reach at the base commit).
- I did **not** review this unit's sibling-language artifacts (`.cabol/.abas/.karda/
  .pascard`) — out of scope; one artifact only. Their VERIFICATION.md sections are noted
  as recorded, untested by me.
- I did **not** resolve the `config_v1` module name collision with CU-022 (controller
  reconciliation when schema products land — disclosed, not this review's call).
- I did **not** read the translator's self-report (not in the repo; not requested).

## 7. Non-blocking observations (no action required)

- **O1 — date fields:** SOURCE.md:12 says "Translation date: 2026-09-26"; the artifact
  header :10 carries `% date: 2026-09-24`. The header value is uniform across all W2
  artifacts and is documented as work-order-prescribed (LIMITATIONS.md:18, adabasic
  section: "Date header 2026-09-24 and unit slug taken verbatim from the work order");
  SOURCE.md's date matches the controller assembly/gate day (VERIFICATION.md:3). Both are
  within the campaign window; the wave convention is consistent. Noted for controller
  awareness only.
- **O2 — mirrored-`>=` equality:** the two-direction composition spelling `===` is
  unprecedented in the corpus (lane-disclosed, LIMITATIONS.md:50). Each direction and the
  embedded arithmetic are individually attested (fixture:20; CU-039:178), both operands
  are ground at comparison time, and the disclosure invites exactly this scrutiny. I judge
  it the faithful spelling of the source's `===` on lovelace totals and accept it; the
  alternative (one-directional `>=` plus a recorded weakening) would be strictly less
  faithful.
- **O3 — net-relation placement:** the cardalog LIMITATIONS section states per-leg
  directions (:38-39) and points to the artifact header for the full net-relation sentence
  (header :105-111) rather than restating it. The same pointer pattern appears in the
  accepted CU-040 karda section (LIMITATIONS.md:63). CLG-17's substance (no implicit leg
  direction; no false fail-closed claim) is fully satisfied.

## Verdict

**ACCEPT** — zero findings in all six classes; **a6_confirmed: true**; record coverage as
**accepted-pending-route** (A6) pending the locked-surface route.
