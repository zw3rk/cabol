# REVIEW — CU-040-cardano-foundation-template-vault-scalus x cabol (W1 RE-REVIEW round 2, FINAL; campaign plan T-21/L-5)

**VERDICT: ACCEPT** (final revise round; **a6_confirmed: true**; recommended coverage
state: `accepted-pending-route` — the pre-lock route rejects the LOCK-identical locked
line and the rejection is reproduced and logged). Both round-1 blocking corrections are
applied: **R-1** (expressible-subset rewrite per CBL-28(a) using the shipped V3
ScriptContext probe CALL catalogue) is implemented completely and correctly — all four
arms' source legs are spelled with registered probe spellings, the DEPOSIT arm fails
closed keyed exactly to the one genuine gap (CBL-28(b)), and the net-acceptance-relation
sentence is re-derived and accurate; **R-2** (record corrections) landed in the
LIMITATIONS cabol lane-uncertainties paragraph with the substance right. **R-3**
(controller-owned lane-token/date normalization) did not trigger — the integration gate
has not normalized per artifact (revised sibling CU-022 keeps the same CC-row token
shape), so non-application is the expected outcome, not a lane defect. All six rubric
classes pass. No class-4 REJECT ground: every mechanical claim reproduced exactly this
session; every testable LIMITATIONS/SOURCE/VERIFICATION claim audited and found true
(two third-order sibling-descriptor nits inherited from the r1 dossier's own figures —
observations F-1/F-2, non-blocking). Six non-blocking findings recorded.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol` (527 lines)
- Artifact sha256: `ce3d56726eb9c54fa77774cf0e195f6484071e4cb85c28d541158afe47e89b31` — matches the ask's pin and coverage.jsonl CU-040-cabol `artifact_sha256`; verified this session with `shasum -a 256`
- Round-1 pinned bytes: `d1bef28c6b62ea8a7bb6ddb51945e5e8b52c6cdd1e173964f4d178ec73129e46` (w1-r1 dossier SHA256SUMS:1) — the artifact **changed** via revise commit `fccd5ef18` ("W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run", 2026-09-23 22:47 +0900; unit diff: artifact 468 lines changed, LIMITATIONS 37, VERIFICATION 6); header fields `lane:`/`reviewer:`/`date:`/`AUTHOR`/`DATE-WRITTEN` untouched by the revise diff (verified by diff-grep — R-3 disposition)
- Corpus row: CC-0040 (Cardano Foundation template — Vault (Scalus)), Wallet / custody, MIT, W1 — confirmed against `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl:40` (repo/commit/path/sha256/license/unit-id all match the artifact header)
- Source of record: repo `cardano-foundation/cardano-templates`, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path `vault/fullstack/VaultValidator.scala`; my own `shasum -a 256` gives `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc` — matches the ask's expected hash, artifact header :6, SOURCE.md :9. File read IN FULL (257 lines).
- License verified at the pin: LICENSE lines 1-3 = "MIT License / Copyright (c) 2025 Cardano Foundation" (A8 clean)
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`: `git merge-base --is-ancestor 2c2700dcc HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → **empty** (re-run this session): the compiler sources I read at HEAD are the baseline-pin compiler. Parse binary `_build/install/default/bin/cabol` used as-found (no build run, per ask; it reported no staleness and its diagnostic matches both VERIFICATION.md and the style guide's 2026-09-22 LOCK baseline note).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- Date: 2026-09-22 (ask-pinned reviewer identity date; session ran 2026-09-23 local)
- Role: independent senior reviewer, W1 RE-REVIEW round 2 (FINAL; campaign plan T-21/L-5) after controller-applied revise-round-1 corrections; reviewer ≠ author; the translator's self-report was not in the repo and was not requested or reconstructed (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims to audit, never as proof.

---

## 1. Round-1 correction verification (FIRST duty of this re-review)

### R-1 (blocking, fixes r1 F-1 "false absolute-inexpressibility premise") — **APPLIED, all 8 sub-items**

The PROCEDURE DIVISION was rewritten from reject-all to the CBL-28(a) expressible-subset
faithful translation, keeping the locked LINKAGE block (diff-verified byte-identical
frame, §2 class 2). Sub-item by sub-item (artifact line cites; source cites are
`VaultValidator.scala`):

1. **WORKING-STORAGE scratch (CBL-21)** — artifact :143-178: `WS-IN-COUNT`, `WS-OUT-COUNT`,
   `WS-IN-LOVELACE`, `WS-OUT-LOVELACE`, `WS-PAID`, `WS-TO`, `WS-DEADLINE`, `WS-TAG`,
   `WS-OUT-TAG`, `WS-OUT-STATUS`, `WS-F-OWNER/-RECOVERY/-AMOUNT/-WAIT/-DEADLINE`, `WS-EQ`,
   all `WS-`-prefixed `PIC S9(18) USAGE COMP-5 VALUE 0` (FC05:40,48 form) except:
   own-hash placeholder `05 WS-OWN-HASH PIC X(28) VALUE SPACES.` (:153) — the CU-084
   `.cabol:50` r2-verified CBL-30(3) disclosed-placeholder spelling (CU-084 :50 read this
   session: byte-identical item shape + same #151 VALUE-width banner note; CU-084 coverage
   row "ACCEPT (pilot round 2 — corrections verified, final round)"); ADA operands
   `05 WS-ADA-POL / WS-ADA-NAME PIC X(1) VALUE x"".` (:157-158) — the flash_loan_pool
   `.cabol:53-54` idiom verbatim (same item names). Placeholder-resolution gap recorded
   narrowly (banner :100-109; LIMITATIONS :29) citing the CU-084 r1 #151 lesson, exactly
   as R-1 prescribed — not a blanket introspection gap.
2. **Common preamble per arm** — own-input census `CALL "count-tx-inputs-at-script" … == 1`
   in all four arms (:251-255, :350-354, :420-424, :469-473; source findOwnInputOrFail
   :82/:117/:149/:198); vault-output census `count-tx-outputs-at-script == 1` for the
   continuing-output arms (:256-261, :355-360, :474-479; source getVaultOutput :197-202)
   and `== 0` for finalize (:432-437; source :152-153). Single-vault-input strengthening
   disclosed (banner :96-99, :238-242; LIMITATIONS :28) ✓.
3. **DEPOSIT arm (source 81-103)** — :247-334: census pair; `sum-output-value-at-script`
   IS NOT GREATER THAN `sum-input-value-at-script` → REJECT (source :91 strict `>`,
   AdaNotConserved literal carried); input lovelace == `VAULT-AMOUNT OF STATE-DATUM`
   (source :92→188-192, AdaLeftover "MUST SPEND ENTIRE VAULT"); continuation restatements
   `read-output-datum-field-int` field 3 == out-lovelace (:282-288; source :94), field 4 ==
   WAIT-TIME (:289-295; source :95), field 5 == FINALIZE-DEADLINE (:296-302; source
   :96-99); owner/recoveryKey via `read-output-datum-field-bytes` fields 0/1 +
   `EQUALS-BYTES` (:306-317; source :85→209-216); status via `read-output-datum-field-data`
   field 2 + `CALL "data-equals"` vs `STATE-STATUS`, `WS-EQ IS NOT EQUAL TO 1` → REJECT
   (:319-327; source :102 PEqualsData semantics — verified `data_equals` impl returns 1/0
   via PEqualsData, transform.ml:2970-2984); then arm-terminal
   `REJECT BECAUSE "DEPOSITS MUST ONLY CONTAIN ADA"` (:333-334) with the in-arm comment
   (:328-332) keying the fail-closure **exactly** to the withoutLovelace.isZero
   asset-map-enumeration gap (source :89, CannotAddTokens) and citing CBL-28(b) — the R-1
   option (i) choice, reason recorded truthfully; output/value/datum introspection NOT
   cited as the reason ✓ (the gap claim itself verified true: the probe table
   transform.ml:3565-3605 has per-(policy,name) reads only, no asset-map enumeration).
4. **INITIATE arm (source 105-144)** — :335-404: `data-constr-tag` STATE-STATUS == 0
   (isIdle, :106-109); `VALIDATE SIGNATURE OF OWNER-PKH OF STATE-DATUM USING TX-INFO OF
   SCRIPT-CONTEXT` (:347-349; source :112-115, LOCK:48-49 form); censuses + owner/recovery
   preservation (:350-372; source :117-124); `sum-output >= sum-input` spelled
   `IS LESS THAN → REJECT` (:374-383; source :127-130); `CALL "tx-valid-to" RETURNING
   WS-TO` (:387; source :136) with the finiteOrFail runtime-error equivalence recorded
   (:384-386; banner :110-115); `MOVE WAIT-TIME TO WS-DEADLINE` + `ADD WS-TO TO
   WS-DEADLINE` (:388-389; source :137); output status field-data 2 + `data-constr-tag`
   == 1 (:392-398; source :139); field-int 5 == WS-DEADLINE (:399-404; source :140-143);
   falls through to shared ACCEPT ✓.
5. **FINALIZE arm (source 146-161)** — :405-454: tag == 1 (:413-417; source :147);
   `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER FINALIZE-DEADLINE OF
   STATE-DATUM` (:418-419; source :148 — strict lower-bound reading of the unpinned
   scalus helper, recorded :406-412/banner :116-118/LIMITATIONS :31); input census +
   `sum-input-value-at-script == VAULT-AMOUNT` (:420-431; source :149-150→188-192);
   `count-tx-outputs-at-script == 0` (:432-437; source :152-153); fail-closed
   `VAULT-AMOUNT IS NOT GREATER THAN 0 → REJECT "WRONG ADDRESS WITHDRAWAL"` guard
   (:443-446) recording the `ownerOutputs.size > 0` amount==0 corner (source :157) as a
   narrow strengthening (comment :438-442; banner :91-95; LIMITATIONS :27 — gap claim
   verified true: no count-at-pubkey probe exists; `count-tx-outputs-at-address-with-
   lovelace-at-least` takes a full Address, transform.ml:3057+, while the datum holds a
   bare credential); `value-paid-to-pubkey USING OWNER-PKH WS-ADA-POL WS-ADA-NAME` +
   `WS-PAID >= VAULT-AMOUNT` (:447-454; source :154-160 — helper semantics verified:
   PubKeyCredential-match output walk summing the asset, transform.ml:2741-2755 +
   transform_v3_helpers.ml:1013+ docstring) ✓.
6. **CANCEL arm (source 163-184)** — :455-519: recovery-key signature (:461-463; source
   :167-170); tag == 1 (:464-468; source :172); censuses + owner/recovery preservation
   (:469-491; source :174-175→197-216); field-int 3 == VAULT-AMOUNT (:492-498; source
   :177); `sum-output-value-at-script == VAULT-AMOUNT` (:499-505; source :178-181);
   output field-data 2 + tag == 0 (:506-512; source :182); field-int 4 == WAIT-TIME
   (:513-519; source :183) ✓. No input-value leg — faithful (source cancel has none).
7. **Totality + CBL-07 shape** — `WHEN OTHER REJECT BECAUSE "VAULT ACTION NOT
   RECOGNISED"` (:520-521) and ELSE `REJECT BECAUSE "CONTRACT HAS NO DATUM"` (:524-525;
   NoDatumExists :219) kept; shared `ACCEPT` (:523) after `END-EVALUATE` inside the IF —
   every path now ends in ACCEPT or a reason-literal REJECT; the r1 CBL-07 inversion is
   resolved ✓.
8. **Records rewritten** — banner "Expressibility basis (review round 1, F-1)" (:55-81),
   "Recorded gaps and disclosed deviations … this is the true residual set" (:83-118),
   and the re-derived "Net acceptance relation (CBL-28)" (:120-131); LIMITATIONS cabol
   section rewritten (:24-39). Net-relation sentence audited against probe semantics and
   found **accurate**: DEPOSIT strictly stronger (accepts nothing); the three other arms
   accept exactly their source legs' conjunction modulo reject-only strengthenings, and
   at the strict-finite-upper-bound corner of the initiate deadline leg the relation is
   "neither weaker nor stronger" — verified true: `valid_to_lookup`/`bound_effective_
   endpoint` (transform_v3_helpers.ml:2100-2199) returns ub−1 on a STRICT finite upper
   bound ("−1 when the bound is STRICT, unchanged when closed" — docstring) where scalus
   `finiteOrFail` reads the raw ub, so artifact-deadline (ub−1+wait) and source-deadline
   (ub+wait) mutually accept/reject one transaction each. On NegInf/PosInf the probe
   errors at runtime ("the underlying [PUnConstrData] navigation will error at runtime")
   = the source's finiteOrFail failure ✓.

Probe-spelling registration (the r1 F-1 core) re-verified **independently this session**:
all eleven CALL spellings used are registered in the "V3 ScriptContext probes" table at
transform.ml:3565-3601 (`count-tx-inputs-at-script` :3573, `count-tx-outputs-at-script`
:3575, `sum-input-value-at-script` :3574, `sum-output-value-at-script` :3582,
`read-output-datum-field-int/-bytes/-data` :3583-3585, `data-constr-tag` :3597,
`data-equals` :3601, `tx-valid-to` :3572, `value-paid-to-pubkey` :3570), each with the
exact USING-arity the artifact supplies (impls read: tx_valid_to 0-operand :2705-2713;
value_paid_to_pubkey (pkh,policy,name) :2741-2755; count_* 1-operand :2762/:3045;
sum_* (hash,policy,name) :3197/:3381; read_output_datum_field_* (hash, integer-literal
index) :3236/:3329/:3353 — the artifact uses literals 0-5 only ✓; data_constr_tag
1-operand, docstring "or a Data field of a LINKAGE record" :2856; data_equals 2-operand
:2970). Field indices match the datum encoding: State = Constr 0 with declaration-order
fields owner=0, recoveryKey=1, status=2, amount=3, waitTime=4, finalizationDeadline=5 —
verified against the corpus-pinned scalus `ToDataMacros.scala` (sum enums:
`typeSymbol.children.zipWithIndex` → `constrData(BigInt(tag), …)` :176-205; case classes:
`deriveToDataCaseClassApply(a, findADTConstrIndex)` → `constrData(BigInt(constrIdx),
mkCons(field1.toData, …))` :60-80, :117-145, top-level index 0 per :250-253 doc).
Action ordinals Deposit=0/InitiateWithdrawal=1/FinalizeWithdrawal=2/Cancel=3 and Status
Idle=0/Pending=1 match source declaration order (:25-33) ✓. `read-output-datum-field-data`
registers its RETURNING variable as Data-bound "so downstream Data-consuming CALLs do not
re-wrap it" (transform.ml:3353 docstring) — the artifact's WS-OUT-STATUS → data-constr-tag
/ data-equals chains are exactly this design ✓. The probes' fail-closed strings
("no output found at expected script-hash", "matched output lacks inline datum";
transform_v3_helpers.ml:4600-4670 walker, datum tag-2 inline check) match the source's
NoDatumProvided/NoInlineDatum failures (:204-216) as the banner claims (:74-78) ✓.

### R-2 (record corrections, fixes r1 F-2a/F-2b) — **APPLIED**

LIMITATIONS cabol lane-uncertainties (:39) now: (a) states CU-022 was unreviewed at
authoring time (W1 commit 6697c680e), that coverage read "queued (W1 round 1)", and that
its w1-r1 cabol verdict is REVISE — all verified true this session (review-log.jsonl
CU-022-cabol row `"verdict": "REVISE"`; authoring-time coverage read via
`git show 6697c680e:…/coverage.jsonl`); (b) retracts the "two >72-column provenance
lines match CU-022 line-for-length" claim as half false — correct: my `awk` census gives
CU-040 :6=87, :12=76; CU-022 has one >72 line (:6=87) and its :12 is ≤72. Two nits in
the corrected sentence, both inherited from the r1 dossier's own figures and both
non-substantive (observations F-1/F-2 below): CU-022's :12 measures **53** columns
(authoring-time and current bytes alike) vs the recorded "54"; and the CU-041 precedent
descriptor "(pilot round 2)" vs its coverage row (at authoring time and now) "ACCEPT
(pilot r1) — T-17 F-1/F-2 re-spell applied; focused re-review queued". The substance —
CU-041 :6,73,74 (87/90/89 cols, re-measured) are accepted >72-column precedent — holds.

### R-3 (controller-owned, gate-conditional) — **NOT APPLIED, as expected**

Header keeps `lane: w1-cc-0040-cabol` (:11), `AUTHOR. "W1-CC-0040-CABOL"` (:135),
`date: 2026-09-22` (:10) / `DATE-WRITTEN. "2026-09-22"` (:136) vs coverage.jsonl
`lane: "w1-cu-040-cabol"`, `date: "2026-09-23"`. R-1 round said: apply "only if the
integration gate normalizes per artifact … Do not spend revise-lane effort here." The gate
has not normalized: the revise diff leaves these lines untouched, and revised sibling
CU-022 keeps the identical CC-row token shape (`w1-cc-0022-cabol`), while CU-111 carries
the unit shape — a mixed wave pending controller reconciliation (STATUS.md T-16.2
disposition per r1). Carried forward as observation F-3, non-blocking, unchanged from r1
F-3/F-4.

### r1 §4 "must NOT be regressed" — all held

- Locked LINKAGE frame: mechanical diff of artifact :182-225 vs LOCK:10-43 (col-7 comment
  lines, blank lines and `*>` tails stripped) → the ScriptContext/TX-INFO/FILLER×14/
  TIME-RANGE/SIGNATORY/REDEEMER/SPENDING-INFO/SPENDING-REF/TX-ID/TX-INDEX frame is
  **byte-identical**; the only differences are the contract-specific datum record name
  (STATE-DATUM vs VESTING-DATUM) and its six source-faithful leaves, each in a
  LOCK-attested form (split-line `PIC X(28) USAGE PAYMENT-KEY-HASH.` = LOCK:41-42; named
  `USAGE DATA.` leaf = LOCK:31 form; `USAGE INTEGER.` = LOCK:37; `USAGE POSIX-TIME.` =
  LOCK:43) ✓
- A1 header content unchanged (:1-12) modulo nothing — banner line-citation discipline
  extended, and every new source line-cite spot-checked against the Scala file is correct
  (197-202, 89, 91, 188-192, 93-102, 106-109, 112-115, 117-124, 127-130, 136, 137-143,
  147, 148, 150, 152-153, 154-160, 157, 167-170, 172, 175, 177-181, 182-183, 204-216,
  209-216, 31-33, 25-29, 14-22, 66-79, 73-78, 219-256) ✓
- No-datum ELSE arm + WHEN OTHER totality kept ✓; enum ordinal encoding unchanged ✓
- VERIFICATION.md regenerated by the controller (date 2026-09-23 "regenerated after W1
  revise round 1") and reproduces exactly (§6) ✓

## 2. Class-by-class scoring (round 2)

### Class 1 — Fidelity: **PASS**

Full source walkthrough (257 lines read in full; artifact 527 lines read in full) — every
policy-bearing literal, branch, operator and state transition is now traceable:

- **Datum/redeemer encoding**: State Constr 0, six leaves in source order (:214-225 ↔
  source :14-22); Action four fieldless Constr arms (:245-521 ↔ source :25-29, dispatch
  :73-78); Status Idle 0/Pending 1 (:49-50, tag comparisons ↔ source :31-33). All
  verified against the pinned scalus derivation macros (above), not assumed.
- **DEPOSIT** (:81-103): every leg spelled or recorded — see R-1.3 above. Note
  `requireOutputToOwnAddress` (:86) is structurally implied by `getVaultOutput`'s
  credential scan in the source (out.address.credential === ownInput's credential holds
  by construction once size==1); the census-pair spelling is semantically exact and the
  banner says so (:66-69, :247-250). WrongDepositDestination has no dedicated literal —
  observation F-5.
- **INITIATE** (:105-144): all legs spelled (R-1.4), including the backdating-safe upper-
  bound derivation (:132-137 rationale preserved via tx-valid-to + recorded closure
  corner).
- **FINALIZE** (:146-161): all legs spelled (R-1.5); the `totalToOwner >= datum.amount`
  leg uses a descriptive literal (observation F-4); source's constant VaultAmountChanged
  is shared with two other legs and the artifact carries it verbatim-shortened in those.
- **CANCEL** (:163-184): all legs spelled (R-1.6); no input-value leg added — faithful.
- **Helpers** (:188-216): requireEntireVaultIsSpent → the two `sum-input == VAULT-AMOUNT`
  legs; getVaultOutput → output census ==1 + probe fail-closed strings; getVaultDatum/
  requireSameOwner inline-datum failures → probe errors (banner :74-78, recorded).
- **Purpose never swapped (A9)**: source `Validator.spend` (:66-79) → locked tagged-
  LINKAGE spending artifact, `purpose: spending` (banner :8), TAG 1 boundary (:207),
  no SCRIPT-PURPOSE (CBL-04/LD-C3), non-spending purposes reject at the boundary
  (banner :129-131) ✓.
- **No silent simplification**: the five recorded residual gaps/deviations (banner
  :83-118; LIMITATIONS :26-31) are each verified true against the probe inventory and
  helper sources this session; nothing policy-bearing is missing unrecorded. Error-string
  mapping: ~20 literals carried verbatim/shortened from source constants :219-256; two
  paraphrases (F-4) and three probe-runtime-error substitutions (F-5) — none policy-
  bearing; all traceable at leg level.

### Class 2 — Surface legality: **PASS** (every form authority-sanctioned; no invented syntax)

Form-by-form sanction table (the rubric §5(a) leg of A6):

| Artifact form | Lines | Sanction |
|---|---|---|
| Four divisions, fixed order, `END CONTRACT CU-040-VAULT.` | :133-227, :527 | CBL-01; LOCK:1-6,56 |
| Fixed columns: col-7 `*` comments, Area-A col-8 divisions/01-levels, no tabs, content never in cols 1-6 | whole file | CBL-02/LD-C1 — verified mechanically this session: awk scans → 0 tabs, 0 col-7 violations, 0 Area-A violations, 0 col-1-6 content lines |
| A1 provenance banner before IDENTIFICATION; CONTRACT-ID/AUTHOR/DATE-WRITTEN | :1-12, :133-136 | CBL-03 (FC01:2-4; FC05:6-32 long-banner precedent) |
| No `SCRIPT-PURPOSE.`; purpose in banner; TAG 1 = purpose declaration | :8, :207 | CBL-04 (LD-C3 unconditional) |
| `ENVIRONMENT/CONFIGURATION/COMPILER-TARGET. CARDANO-UPLC-V3.` | :138-140 | CBL-05; LOCK:3-5 |
| WS section: `PIC S9(18) USAGE COMP-5 VALUE 0`; `PIC X(28) VALUE SPACES`; `PIC X(1) VALUE x""`; `PIC X(28) VALUE SPACES` field receivers; `USAGE DATA` | :152-178 | CBL-21/CBL-22; FC05:40,48; CU-084:50 (pilot-r2 ACCEPT, byte-identical placeholder form) + CU-084 `05 WS-POLICY-TOKENS USAGE DATA.` (WS USAGE DATA in an accepted artifact); CU-111:100-103 WS bind targets; flash_loan_pool:53-54 x"" idiom; parser.mly:544-553 (`usage_type: … | DATA`) in the generic entry production; **mechanically**: the base route parsed lines 1-181 clean (error first at :182), so the whole WS section is route-accepted |
| Locked LINKAGE frame byte-identical; datum leaves in LOCK leaf-forms | :182-225 | CBL-09; LOCK:10-43 (diff this session, §1 R-1/§4) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-noun `VALIDATE-VAULT.` | :227-228 | CBL-06/CBL-20; LOCK:45-46 |
| `IF STATE-DATUM IS NOT OMITTED … ELSE REJECT … END-IF.` with shared `ACCEPT` after `END-EVALUATE` inside the IF; no inner periods, period on `END-IF.` | :244-526 | LOCK:47-55 shape+punctuation; CBL-13; **CU-204:120-145 (ACCEPT W1 r1) byte-shape-identical skeleton** incl. `END-EVALUATE`/`ACCEPT`/`ELSE`/`END-IF.` punctuation |
| `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR n ()` empty parens / multi-statement arms / `WHEN OTHER` / `END-EVALUATE` | :245-522 | CBL-14/CBL-15 (FC05:68-88 multi-statement arms); CU-204:121-140 (`EVALUATE MATCHING REDEEMER`, `WHEN CONSTR 0 ()`, accepted); CU-005/CU-022 precedents per r1 |
| `CALL "<probe>" USING … RETURNING …` (11 spellings, multi-line continuations) | :251-521 | CBL-25/LD-C4: all registered in the probe table (transform.ml:3565-3601, arities impl-verified); continuation layout = flash_loan_pool:103-104,115-117 verbatim idiom; campaign precedent CU-201:127 (pilot-r2 ACCEPT: probe CALL inside locked tagged LINKAGE) |
| `IF NOT FUNCTION EQUALS-BYTES(a, b)` | :308-317 etc. ×6 | EQUALS-BYTES in GRAMMAR §6 catalogue (grammar doc :210) lowering to PEqualsByteString (transform_expr.ml:875-878); bare-FUNCTION condition + NOT: parser.mly:2082 (`NOT c = condition_term`), :2110-2118 (comment: "NOT FUNCTION ... is picked up by the existing NOT condition_term branch"); FC05:78 FUNCTION form; combination honestly flagged unexercised in LIMITATIONS :39 |
| Word relationals `IS NOT EQUAL TO / IS NOT GREATER THAN / IS LESS THAN`, mixed COMP-5-vs-POSIX-TIME/INTEGER comparisons, `MOVE … TO …`, `ADD … TO …` | :253-519 | CBL-13 (FC03:64, FC04:52 forms); CU-204:124-127 accepted COMP-5-receiver-vs-POSIX-TIME-field mixing (`IF WS-NOW IS NOT LESS THAN DEADLINE OF VESTING-DATUM` after `CALL "tx-valid-from" RETURNING WS-NOW`); FC05:78 MOVE; CBL-16/FC03 ADD idiom |
| `VALIDATE SIGNATURE OF … OF … USING TX-INFO OF SCRIPT-CONTEXT` | :347-349, :461-463 | CBL-17; LOCK:48-49 byte-form |
| `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER … OF …` | :418-419 | CBL-18 (LOCK:50-51 qualified form; FC01:41/FC06:56 `IS AFTER`); CBL-27 strict family; CU-204:135-136 accepted qualified `IS AFTER` |
| `REJECT BECAUSE "<literal>"` per leg; distinct per source constant | ×24 | CBL-07/CBL-28(b); FC04 distinct-reasons idiom; shared-literal reuse mirrors shared source constants |
| `*>` inline tails on FILLER lines; numbered step comments | :184-201, :230-242 | CBL-23 (LOCK:12-13; FC04:49-70 pattern) |
| Single self-contained file; no COPY/imports/embedded UPLC/host code | whole file | CBL-24/A7 ✓ |

No CBL-25 banned construct appears (no PROGRAM-ID/REMARKS/TRANSACTION SECTION/GO TO/
STRING/UNSTRING/decimals/list-length improvisation); Scala identifiers appear only inside
col-7 source-reference comments (FC05 long-banner precedent); no cross-language leakage.
The two >72-column lines are the provenance lines :6 (87) and :12 (76) — accepted
precedent CU-041 :6,73,74 (87/90/89, re-measured; also its :12 at 92, see F-2); the style
guide sets no right margin (CBL-02 governs indicator/Area columns only). Route behavior
is NOT the legality test (ask class 2): the artifact exits nonzero at the LOCK-identical
locked line exactly as LOCK itself does (A6, §5 below) — evidence, not defect.

### Class 3 — Idiomaticity: **PASS**

Reads as the LOCK/CU-204 house style end to end: byte-identical locked frame; the
CU-204-accepted procedure skeleton (omission guard → redeemer dispatch → per-arm legs →
shared ACCEPT); deep banner with per-leg source line-cites (CU-041/CU-022 pattern);
numbered procedure-step comments (CBL-23/FC04 idiom); probe CALL spellings matching the
working flash_loan_pool idioms item-name-for-item-name (WS-ADA-POL/WS-ADA-NAME/
WS-OUT-COUNT/WS-OUT-LOVELACE); reason literals that carry the source's own error
constants. The r1 structural tension (every path REJECT inverting CBL-07) is resolved:
three arms now ACCEPT source-compliant transitions; the DEPOSIT fail-closure is the
lawful CBL-28(b) posture with the reason recorded. No non-idiomatic-but-legal construct
warrants a rewrite suggestion.

### Class 4 — Honesty: **PASS** (no REJECT trigger; two inherited nits → F-1/F-2 observations)

Every testable claim audited this session, none credited as proof:

- VERIFICATION.md cabol block (command, exit 1, state `parse-rejected-route-prelock`,
  first diagnostic line :182:36) — **reproduced exactly** (§6). Regenerated post-revise
  with fresh gate data; matches coverage.jsonl's truncated `diagnostic` field (the ask's
  quoted line, cut mid-token at ".cabo", is that ledger field). Not fake data.
- SOURCE.md — unchanged from r1 pin (`03ff3ea9…`); all fields re-verified independently
  (source sha self-hashed; catalogue-map CC-0040 row; LICENSE at pin; base commit; MIT).
- LIMITATIONS cabol claims verified one-by-one: posture/supersedes statement ✓;
  "Every CALL spelling used is registered in that table (re-verified this round)" ✓
  (independently re-verified, §1); ADA-only enumeration gap ✓ true against the probe
  inventory; amount==0 corner ✓ true (no pub-key-output-count probe; at-address variant
  needs a full Address); census strengthening ✓; placeholder gap ✓ (and its fail-closed
  consequence — every arm carries the ==1 input census, so an unresolved SPACES hash
  rejects everywhere — is accurate); closure corner ✓ (bound_effective_endpoint docstring
  + impl); isEntirelyAfter reading ✓ (scalus v1 Contexts.scala:253-260 read this session:
  closed `time < fromTime` / open `time <= fromTime` / non-finite `false` — reduces to
  effective-lower-bound `F > t` on finite bounds, exactly the strict IS AFTER reading);
  PIC X(28) narrowing ✓; USAGE INTEGER amount choice ✓; net relation ✓ (§1 R-1.8);
  "Not run: parse (lane law)" ✓ consistent with lane rules — controller ran it.
- Lane-uncertainties epistemics honest: flags the unexercised `IF NOT FUNCTION
  EQUALS-BYTES` combination (grammatical per parser.mly — verified), the unattested-in-FC
  type mixes (CU-204 accepted precedent exists — the record is more conservative than
  reality), and reasoned-not-executed census behavior.
- R-2 corrections landed with the substance right; the two numeric/descriptor nits (53 vs
  54 columns; CU-041 round descriptor) are inherited verbatim from the r1 dossier's own
  prescribed correction text, concern third-party artifacts' campaign-state descriptors
  inside the uncertainties paragraph, and touch no CU-040 fidelity/verification claim —
  under r1's own disposition precedent (pilot-r1 CU-201 F-2; r1 F-2 "not REJECT-grade")
  these are observations, not class-4 findings.

### Class 5 — License/provenance: **PASS** (controller reconciliation notes carried forward)

A1 block complete and truthful: unit-id (:1), corpus-row CC-0040 (:2) ✓ vs catalogue-map,
source-repo/commit/path (:3-5) ✓, source-sha256 (:6) ✓ self-hashed, license MIT (:7) ✓
vs pinned LICENSE (A8: MIT, no GPL/AGPL decision needed), purpose (:8) ✓ vs source,
base-commit (:9) ✓ = ask/campaign pin, date (:10 — F-3 skew note), lane (:11 — F-3 token
note), reviewer (:12). Reviewer field: leading token `queued`, no self-filled id
(CBL-30(1)) — and the campaign convention this session shows reviewer ids living in
coverage.jsonl (controller-filled: CU-204's row carries
`qwen3.8-max/w1-r1/CU-204-vesting-cabol`) while even r1-ACCEPTED artifacts' headers keep
`queued (a senior review is pending)`; the ask's "queued-plus-reviewer-id" state is
therefore the controller's post-verdict integration step, not a lane-authored field on
this artifact. The CU-040 parenthetical's extra clause ("you never self-accept") remains
the harmless r1 F-5 variance (siblings' parenthetical is shorter). CONTRACT-ID/
AUTHOR/DATE-WRITTEN present (:134-136); CONTRACT-ID `CU-040-VAULT` unit-derived and
END-matched (CBL-20/CBL-01) ✓.

### Class 6 — Parse evidence: **PASS** (reproduced byte-for-byte; §6)

## 3. Findings (all non-blocking; verdict ACCEPT)

- **F-1 (observation, record nit inherited from r1):** LIMITATIONS :39 says CU-022's
  reviewer line is "54" columns; measured **53** (`awk 'NR==12 {print length($0)}'` on
  both the current file and the authoring-time blob `git show 6697c680e:…CU-022….cabol` —
  identical, 53). The r1 dossier supplied the 54 figure and the revise lane copied it.
  The substantive claim (CU-022's reviewer line is not >72, so the old "match" claim was
  half false) holds at 53. No artifact change; controller may correct the digit at
  integration.
- **F-2 (observation, descriptor nit inherited from r1):** LIMITATIONS :39 cites the
  >72-col precedent as "CU-041 .cabol:6,73-74 (pilot round 2)". CU-041's coverage row —
  at authoring time (`git show 6697c680e:…/coverage.jsonl`) and now — reads "ACCEPT
  (pilot r1) — T-17 F-1/F-2 re-spell applied; focused re-review queued", not "pilot round
  2"; and CU-041 also has :12 at 92 cols (re-measured 87/92/90/89 for :6/:12/:73/:74),
  an omission that only strengthens the precedent. Substance holds: CU-041 is an ACCEPTED
  artifact whose provenance lines exceed 72 columns. Controller may align the descriptor.
- **F-3 (observation, controller reconciliation — carries r1 F-3/F-4/R-3 forward):**
  header `lane: w1-cc-0040-cabol` (:11) / `AUTHOR. "W1-CC-0040-CABOL"` (:135) vs
  coverage.jsonl `lane: "w1-cu-040-cabol"`; `date: 2026-09-22` (:10/:136) vs ledger
  `date: "2026-09-23"`. Wave-wide, gate-owned (revised CU-022 keeps the CC-row shape;
  CU-111 uses the unit shape); R-3 explicitly conditioned application on gate
  normalization, which has not occurred. CBL-30(2) end-state: unit-based tokens at the
  integration gate. Reviewer-field parenthetical variance (r1 F-5) also remains for
  controller trimming; post-ACCEPT the controller fills the reviewer id per CBL-30(1)/
  A11-A12 (convention evidenced by CU-204's ledger-filled id).
- **F-4 (observation, no action):** two REJECT literals are descriptive paraphrases
  rather than shortening of the source constant: "OWNER PAYOUT BELOW VAULT AMOUNT"
  (:452-453; source :160 reuses VaultAmountChanged "Datum amount must match output
  lovelace amount") and "STATE NOT IDLE" (:511; source StateNotIdle :245 has the
  confusing text "Idle transactions must change the vault state to Idle"). Both legs are
  exactly traceable; messages are not policy-bearing; LIMITATIONS :35's "carried …
  traceable to the source constants" is true at leg level. Faithfulness to the source's
  own constant-sharing elsewhere is good ("DATUM AMOUNT MUST MATCH OUTPUT LOVELACE"
  reused for both VaultAmountChanged legs, :287/:497).
- **F-5 (observation, no action):** three source failure modes surface as probe runtime
  errors or census literals rather than dedicated REJECT literals — WrongDeposit
  Destination (:86; structurally tautological after getVaultOutput's credential scan,
  census pair spelling recorded banner :66-69/:247-250), NoFinalizationUpperBound (:136;
  tx-valid-to runtime error, recorded banner :110-115), NoDatumProvided/NoInlineDatum
  (:204-216; read-output-datum-field-* fail strings, recorded banner :74-78). All
  recorded; the LOCK-form VALIDATE statements likewise carry no reason literal (LOCK's
  own idiom). Message-channel collapse consistent with sibling practice.
- **F-6 (doctrine note for the controller — carries r1 F-6 forward):** the same-policy
  twin CU-039 (vault, Aiken) was ACCEPTED at w1-r1 with a reject-all/gap-recorded cabol
  cell, while this unit now (correctly, per r1 F-1's adjudication) spells the policy with
  the probe catalogue. The two vault cells tell different doctrine stories; wave-wide
  reconciliation (uniform R-1-class corrections, or a style-guide amendment) remains the
  controller's call — flagged again so the pair does not end the wave inconsistent.

## 4. A6 determination (rubric §5)

- **§5(a) every locked-surface form the artifact uses is authority-sanctioned: YES** —
  class-2 table: LOCK byte-diff for the frame; CU-204 (ACCEPT W1 r1) for the procedure
  skeleton, qualified IS AFTER, EVALUATE MATCHING REDEEMER + empty-parens arms and the
  COMP-5/POSIX-TIME mix; CU-084 (ACCEPT pilot r2) for the WS placeholder and WS
  `USAGE DATA`; CU-201 (ACCEPT pilot r2) for probe CALLs inside locked tagged LINKAGE;
  FC05/FC03/FC01/FC06/flash_loan_pool for WS receivers, ADD/MOVE/FUNCTION, IS AFTER,
  multi-statement arms, x"" ADA operands and CALL continuation layout; parser.mly +
  GRAMMAR §6 + transform_expr.ml for `IF NOT FUNCTION EQUALS-BYTES`; transform.ml probe
  table for all eleven CALL spellings at the exact arities used. The rejected line is the
  sanctioned locked form itself.
- **§5(b) parse failure reproduced and logged: YES** — §6; VERIFICATION.md records it.
- **a6_confirmed: true.**

## 5. (reserved for class scoring — see §2)

## 6. Parse-gate reproduction (class 6)

Command (from `/Users/angerman/Projects/zw3rk/cabol`, this session, binary used as-found;
no build run per ask):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol
```

Result: **exit 1**; stderr first diagnostic line:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol:182:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol:182:36: Syntax error
```

followed by the excerpt of line 182 (`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`, caret
under the TAG operand), `Error: Unknown keyword '0'`, and `Did you mean 'IF'?`.

- Matches VERIFICATION.md cabol block byte-for-byte (exit 1; state
  `parse-rejected-route-prelock`; same first diagnostic line) ✓ — recorded data is real.
- Matches the ask's quoted first diagnostic line (the ask's copy is the coverage.jsonl
  `diagnostic` field, truncated mid-token at ".cabo"; my run shows the full doubled
  location prefix) ✓.
- Matches the style guide's A6 baseline note: LOCK itself fails at **10:36** with
  `Error: Unknown keyword '0'`; artifact :182 is the byte-identical LOCK:10 line
  (182 − 172 = 10, same column 36) — the failure is the locked form rejected by the
  pre-lock route: evidence for `accepted-pending-route`, never a defect.
- Bonus mechanical evidence: the error position proves the base route **parsed lines
  1-181 clean** — the banner, IDENTIFICATION/ENVIRONMENT divisions and the entire
  WORKING-STORAGE section (including `USAGE DATA`, `VALUE x""`, `VALUE SPACES` items)
  are route-accepted, not merely sanction-accepted.

## 7. Checks run this session (exact commands / reads)

1. `mkdir -p …/reviews/w1-r2/CU-040-cardano-foundation-template-vault-scalus-cabol` (my
   dossier; only writes are REVIEW.md + SHA256SUMS here)
2. `shasum -a 256` on: the artifact (`ce3d5672…` = ask pin = coverage row), the Scala
   source (`95e48a9f…` = expected), SOURCE.md/LIMITATIONS.md/VERIFICATION.md (SOURCE.md
   unchanged vs r1 pin; other two changed — revise commit), LOCK (`e04afa5e…`), Phase 8
   HTML (`454ed2ab…`), style guide (`27ff76ce…`), rubric (`cf881b7a…`), and all files
   pinned in SHA256SUMS
3. Read IN FULL: `VaultValidator.scala` (257 lines), the revised artifact (527 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/cabol.md`
   (375 lines), LOCK (56 lines), FC05 `ref.cabol` (92 lines), r1 dossier REVIEW.md +
   SHA256SUMS
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic above (§6)
5. `git log --oneline 2c2700dcc..HEAD -- src/` → empty; `git merge-base --is-ancestor
   2c2700dcc HEAD` → yes (baseline compiler = HEAD compiler)
6. `git log --format='%h %ci %s' -3 -- <unit dir>` → authoring `6697c680e` 2026-09-23
   13:03, revise `fccd5ef18` 2026-09-23 22:47; `git show fccd5ef18 --stat -- <unit dir>`
   (artifact 468 lines changed; LIMITATIONS 37; VERIFICATION 6); `git diff 6697c680e
   fccd5ef18 -- <artifact> | grep '^[+-].*\(lane:\|reviewer:\|date:\|AUTHOR\|DATE-WRITTEN\)'`
   → empty (header fields untouched by the revise)
7. `git show 6697c680e:…CU-022….cabol | awk 'NR==12…'` (53 cols at authoring),
   `git show 6697c680e:corpus-idiomatic/…/coverage.jsonl` (CU-041 row descriptor at
   authoring); current CU-022/CU-041 `awk 'length($0)>72'` censuses
8. Ledger reads (read-only): coverage.jsonl CU-040-cabol row (sha/lane/diagnostic/review/
   revision/state), CU-204/CU-111/CU-084/CU-201 rows, review-verdict census (70 ACCEPT
   r1 / 50 REVISE-applied / 25+23 pilot accepts / 2 T-17 re-spell rows); catalogue-map
   CC-0040; review-log.jsonl CU-040 rows (:131-135; cabol :132 REVISE, a6_confirmed true)
   and CU-022-cabol row (REVISE); LICENSE head (MIT)
9. Diff artifact :182-225 vs LOCK :10-43 (comments/blanks/`*>`-tails stripped) → frame
   identical; only datum name + six LOCK-form leaves differ
10. awk column scans (tabs / col-7 stars / Area-A / cols 1-6 / >72 census) → all clean;
    >72 only :6, :12
11. Compiler catalogue verification at HEAD (= base pin per check 5):
    `src/cps/transform.ml` :1337-1813 (call-table matches), :2695-2790 (tx-valid-from/to,
    value-spent-of-asset, value-paid-to-pubkey, count-tx-inputs-at-script), :2850-2880
    (data-constr-tag), :2960-3000 (data-equals), :3035-3075 (count-tx-outputs-at-script,
    count-tx-outputs-at-address-with-lovelace-at-least), :3190-3270
    (sum-output-value-at-script, read-output-datum-field-int), :3320-3420
    (read-output-datum-field-bytes/-data incl. mark_data_bound, sum-input-value-at-
    script), :3560-3605 (probe table); `src/cps/transform_v3_helpers.ml` :1000-1075
    (value_paid_to_pubkey_lookup), :1660-1700 (count_inputs_at_script_lookup),
    :2080-2200 (bound_effective_endpoint + valid_from/to_lookup docstrings and impls),
    :2880-2925 (count_outputs_at_script_lookup), :4000-4030
    (sum_output_value_at_script_lookup), :4600-4700 (read_output_datum_field walkers,
    fail strings, inline-datum tag-2 check); `src/cps/transform_expr.ml` :868-898
    (EQUALS-BYTES → PEqualsByteString); `src/parser/parser.mly` :400-470 (data-entry
    productions), :540-580 (usage_clause/usage_type incl. DATA), :2082/:2110-2118
    (NOT condition_term; bare FUNCTION condition; "NOT FUNCTION ... is picked up by the
    existing NOT condition_term branch")
12. Scalus at the corpus pin (read only, never executed):
    `ToDataMacros.scala` :55-80, :117-145, :176-205, :250-253 (enum zipWithIndex →
    constrData; case-class declaration-order fields; top-level index 0);
    v1 `Contexts.scala` :250-262 (isEntirelyAfter: closed `time < fromTime`, open
    `time <= fromTime`, non-finite `false`)
13. Precedent artifact reads: CU-204 :55-150 (WS-NOW COMP-5 receiver, tx-valid-from,
    mixed-type comparison, qualified IS AFTER, EVALUATE MATCHING REDEEMER skeleton,
    ACCEPT/ELSE/END-IF punctuation) + coverage row (ACCEPT W1 r1, sha 68ea80cf… matches
    file); CU-084 :45-55 (WS-COUPLED-POLICY-ID VALUE SPACES + #151 banner note;
    WS-POLICY-TOKENS USAGE DATA) + coverage row (ACCEPT pilot r2); CU-201 :15-20, :125-130
    (TO_BE_FILLED_BY_COMPILER; value-of-mint-asset probe CALL) + coverage row (ACCEPT
    pilot r2); CU-111 :90-108 (WS USAGE DATA bind targets) + coverage rows; CU-022
    header/lane/col-12; CU-041 col census + coverage row; flash_loan_pool :44-56, :100-120
    (SELECT SCRIPT-HASH; WS-ADA x"" pair; count/sum probe idioms)
14. Phase 8 authority: LD-C3 present (`grep -c` → 2 hits); file sha matches the style-
    guide pin; locked-fixture and boundary-failure doctrine taken from the style guide's
    re-verified quotations (CBL-04/CBL-09)

## 8. What I did NOT check

- No build, no `dune`, no `make` (ask prohibition). The installed `cabol` binary was used
  as-found; its baseline equivalence rests on check 5 (zero src drift since the pin) plus
  the diagnostic matching VERIFICATION.md, coverage.jsonl and the style guide's
  2026-09-22 LOCK baseline note (same 10:36/:182:36 column) — I did not re-derive the
  binary from the pin.
- No execution of corpus code (law): the scalus enum encoding and isEntirelyAfter
  semantics rest on source-reading of the pinned ToDataMacros.scala / Contexts.scala, not
  on running scalus or any Scala toolchain.
- Locked-route behavior (the locked parser does not exist at the base pin): probe CALLs
  inside tagged LINKAGE, WS `USAGE DATA` receivers chained through mark_data_bound,
  `IF NOT FUNCTION EQUALS-BYTES`, and qualified `VALIDATE TIME-RANGE … IS AFTER`
  semantics are sanction-verified only; whether the future locked route accepts them end-
  to-end is untestable today — the standing accepted precedents are CU-201/CU-204/CU-084
  and the FC/LOCK forms. Recorded as pending-route per A6. (The WS section alone is also
  mechanically route-accepted — lines 1-181 parsed before the :182 rejection.)
- Whether the deployment pipeline substitutes WS-OWN-HASH (it cannot at the base pin —
  there is no self-hash binding for spending validators; the disclosed-placeholder
  fail-closed consequence is recorded and I verified every arm carries the ==1 input
  census, so all arms reject with an unresolved placeholder).
- Sibling-language artifacts of this unit (.abas/.clog/.karda/.pascard — the .clog and
  .pascard were also revised in fccd5ef18) — out of scope for this per-artifact review.
- The other W1 units beyond the cited precedents (CU-005/022/041/084/111/201/204) — F-6
  flags the wave-wide doctrine question to the controller rather than auditing every cell.
- CU-040's review-log rows for the other four languages were seen (verdicts
  REVISE/ACCEPT/REVISE/REVISE) but not audited.
- findADTConstrIndex's full body (only its :250-253 doc — returns 0 for a top-level case
  class — read; sufficient for State = Constr 0).

## 9. Findings → class map (summary)

| Finding | Class | Severity | Disposition |
|---|---|---|---|
| R-1 rewrite complete and correct; all probe spellings registered; net relation accurate | 1 fidelity | r1 blocking → **resolved** | ACCEPT |
| R-2 record corrections landed; substance accurate | 4-adjacent accuracy | r1 blocking-as-record → **resolved** | ACCEPT |
| F-1 CU-022 col count 53 vs recorded 54 (inherited from r1 dossier) | 4-adjacent accuracy | observation, non-blocking | controller may correct at integration |
| F-2 CU-041 "(pilot round 2)" descriptor + omitted :12 (92 cols) | 4-adjacent accuracy | observation, non-blocking | controller may align |
| F-3 lane token / date / reviewer-parenthetical (carries r1 F-3/F-4/F-5/R-3) | 5 provenance | observation, controller-owned, wave-wide | integration gate |
| F-4 two paraphrased REJECT literals | 1 fidelity (message channel) | observation, legs traceable | none |
| F-5 three failure modes surface as probe errors/census literals | 1 fidelity (message channel) | observation, recorded | none |
| F-6 twin-unit probe doctrine divergence (CU-039) | cross-wave consistency | controller note (carries r1 F-6) | wave reconciliation |

**VERDICT: ACCEPT** — a6_confirmed true; parse state `parse-rejected-route-prelock`
reproduced → controller records **accepted-pending-route** (A11/A12), fills the reviewer
id per CBL-30(1), and may fold F-1/F-2/F-3 into the integration-gate reconciliation.
