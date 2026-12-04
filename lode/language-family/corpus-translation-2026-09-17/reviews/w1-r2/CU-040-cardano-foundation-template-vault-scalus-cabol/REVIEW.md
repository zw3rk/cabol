# REVIEW — CU-040-cardano-foundation-template-vault-scalus x cabol (W1 round 2 RE-REVIEW, campaign plan T-21/L-5, FINAL round)

**VERDICT: ACCEPT** (final round; **a6_confirmed: true**) — all round-1 blocking
corrections are applied exactly and all six rubric classes pass on the revised
artifact. Recommended coverage state: **accepted-pending-route** (the pre-lock
route rejects the sanctioned locked LINKAGE forms; the rejection is reproduced
and logged — §4). Remaining findings are non-blocking observations (O-1..O-5);
none consumes a revise round.

## Dossier provenance note (read first)

This dossier path already held a COMPLETE round-2 dossier authored under
**qwen3.8-max** identity (verdict ACCEPT, a6_confirmed true; files dated
2026-09-24 00:20/00:26 +0900, i.e. the tail of the qwen round-2 run that the
2026-09-23 quota exhaustion stopped mid-flight). That dossier is untracked in
git and was the only copy, so it was **preserved, not destroyed**, as
`REVIEW.qwen3.8-max-stopped-run-preserved.md` +
`SHA256SUMS.qwen3.8-max-stopped-run-preserved.txt` inside this dossier
(sha256 `215fbacc…ce312` / `8eeb3314…b3d3`; its own SHA256SUMS pins the same
revised-artifact hash `ce3d5672…`). Per the user's 2026-09-23 directive,
dossiers from the current window name GLM-5.3-Flash — this REVIEW.md is the
GLM-5.3-Flash record for the round. The preserved copy is the controller's to
keep, relocate, or delete at reconciliation.

Independence statement: my review was conducted and my verdict formed **before**
I opened the preserved dossier (I discovered it only when my own Write to
REVIEW.md was blocked by its existence; my checks list §6 records the order).
The two reviews agree on the verdict and on the material findings — including
independently finding the same col-12 measurement nit (their F-1 = my O-3) and
the same controller carries (their F-3/F-6 = my O-1/O-4) — which is
corroboration, not dependence.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol`
- Artifact sha256: `ce3d56726eb9c54fa77774cf0e195f6484071e4cb85c28d541158afe47e89b31` — matches the ask's pin; verified this session with `shasum -a 256`. Working tree == HEAD (`fccd5ef18`): `git show fccd5ef18:<artifact> | shasum -a 256` → same hash; also matches coverage.jsonl CU-040 cabol `artifact_sha256`.
- Round-1 pinned bytes: recovered from git (`git show fccd5ef18^:<artifact>`) → sha256 `d1bef28c6b62ea8a7bb6ddb51945e5e8b52c6cdd1e173964f4d178ec73129e46`, identical via `9b33b9e12:<artifact>` — matches the round-1 dossier's pin exactly. The r1→r2 diff (`diff /tmp/cu040-cabol-r1.cabol <revised>`; 472 changed lines) is exactly the ordered R-1 rewrite (§1).
- Corpus row: CC-0040 (Cardano Foundation template — Vault (Scalus)), category Wallet / custody, license MIT, wave W1 — re-verified against `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (CC-0040 row: license MIT, source repo/commit/path/sha256 all matching) and `lode/language-family/corpus-translation-2026-09-17/waves/W1-selection.md:58`.
- Source of record: repo `cardano-foundation/cardano-templates`, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path `vault/fullstack/VaultValidator.scala`; my own `shasum -a 256` of the local corpus file gives `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc` — matches the ask's expected hash, artifact header line 6, and SOURCE.md line 9. File read IN FULL this session (257 lines).
- License verified at the pin: `…/cbc86fc5d5a2/LICENSE` lines 1-3 = "MIT License / Copyright (c) 2025 Cardano Foundation" ✓ (A8 clean).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`: `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log --oneline 2c2700dcc…..HEAD -- src/` → **empty**, so every compiler fact below was checked against the baseline-pin compiler as shipped at HEAD. The parse binary `_build/install/default/bin/cabol` was used as-found (no build run, per ask).

## Reviewer identity

- Model: GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, Z.AI individual coding plan, the session model), fresh context — interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04).
- Date: 2026-09-22 (ask-pinned reviewer identity date; this session ran 2026-09-24 local).
- Role: independent senior reviewer, W1 round-2 re-review (T-21/L-5, final); reviewer ≠ author; the translator's self-report is not in the repo and was not requested or reconstructed (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims to audit, never as proof.

---

## 1. Round-1 corrections — applied exactly

### R-1 (fixes F-1, blocking) — APPLIED, item by item

Diff of the revised artifact against the r1-pinned bytes shows: banner :13-131 rewritten; a WORKING-STORAGE SECTION added (:143-178); the locked LINKAGE block byte-preserved (below); the PROCEDURE DIVISION fully rewritten; shared `ACCEPT` added (:523).

1. **WS scratch (CBL-21)** ✓ — `WS-`-prefixed groups (:152-178): WS-IN-COUNT, WS-OUT-COUNT, WS-IN-LOVELACE, WS-OUT-LOVELACE, WS-PAID, WS-TAG, WS-OUT-TAG, WS-TO, WS-DEADLINE, WS-F-AMOUNT/-WAIT/-DEADLINE, WS-EQ; own-hash item `05 WS-OWN-HASH PIC X(28) VALUE SPACES.` (:153) = the CBL-30(3) disclosed-placeholder spelling, byte-form of accepted CU-084 `.cabol:50` (read this session); ADA operands `05 WS-ADA-POL/-NAME PIC X(1) VALUE x"".` (:157-158) = `examples/complex/flash_loan_pool.cabol:52-54` idiom (read this session). Banner/LIMITATIONS disclose the placeholder-resolution uncertainty honestly (:100-109; LIMITATIONS cabol bullet "Own-script-hash placeholder").
2. **Common preamble per arm** ✓ — each arm spells `CALL "count-tx-inputs-at-script" … IF … IS NOT EQUAL TO 1 → REJECT "OWN INPUT NOT FOUND"` (DEPOSIT :251-255, INITIATE :350-354, FINALIZE :420-424, CANCEL :469-473) and `count-tx-outputs-at-script` == 1 for continuing-output arms (:256-261, :355-360, :474-479) / == 0 for finalize (:432-437). Per-arm form (R-1 allowed "per arm (or shared PERFORM)").
3. **DEPOSIT arm (source 81-103)** ✓ — censuses; `WS-OUT-LOVELACE IS NOT GREATER THAN WS-IN-LOVELACE` → reject (:271-275, strict per source :91); `WS-IN-LOVELACE == VAULT-AMOUNT` (:276-279, source :92/188-192); continuation restatements via `read-output-datum-field-int` field 3 == out-lovelace (:282-288, source :94), field 4 == WAIT-TIME (:289-295, :95), field 5 == FINALIZE-DEADLINE (:296-302, :96-99); owner/recoveryKey via `read-output-datum-field-bytes` fields 0/1 + `FUNCTION EQUALS-BYTES` (:306-317, source :85/209-216); status equality via `read-output-datum-field-data` field 2 + `CALL "data-equals"` vs STATE-STATUS (:319-327, source :102); then the one genuine gap — ADA-only (:89) — fail-closed with `REJECT BECAUSE "DEPOSITS MUST ONLY CONTAIN ADA"` keyed to exactly that gap (:328-334), every expressible leg enforced first. Matches R-1.3's two allowed postures; the chosen one (fail-closed) is the conservative option and its reason is the true gap.
4. **INITIATE arm (105-144)** ✓ — `data-constr-tag STATE-STATUS` == 0 (:341-346, isIdle :106-109); `VALIDATE SIGNATURE OF OWNER-PKH OF STATE-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:347-349, LOCK:48-49 form); censuses + owner/recoveryKey preservation (:350-372, :117-124/209-216); conservation `WS-OUT-LOVELACE IS LESS THAN WS-IN-LOVELACE` → reject (:374-383, `>=` per source :127-130); `CALL "tx-valid-to"` (:387, source :136); `MOVE WAIT-TIME TO WS-DEADLINE` + `ADD WS-TO TO WS-DEADLINE` (:388-389, source :137); output status field 2 → tag == 1 (:392-398, :139); field 5 == WS-DEADLINE (:399-404, :140-143); falls through to ACCEPT.
5. **FINALIZE arm (146-161)** ✓ — tag == 1 (:413-417, :147); `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER FINALIZE-DEADLINE OF STATE-DATUM` (:418-419, :148); input census + `WS-IN-LOVELACE == VAULT-AMOUNT` (:420-431, :149-150/188-192); `count-tx-outputs-at-script` == 0 (:432-437, :152-153); `VAULT-AMOUNT IS NOT GREATER THAN 0` fail-closed guard on the amount==0 corner (:438-446, source :157, commented in place); `CALL "value-paid-to-pubkey" USING OWNER-PKH … RETURNING WS-PAID`, `WS-PAID IS LESS THAN VAULT-AMOUNT` → reject (:447-454, `>=` per source :158-160); falls through to ACCEPT.
6. **CANCEL arm (163-184)** ✓ — `VALIDATE SIGNATURE OF RECOVERY-KEY-PKH …` (:461-463, :167-170); tag == 1 (:464-468, :172); censuses + owner/recoveryKey (:469-491, getVaultOutput internals :197-202 + :174-175/209-216); field 3 == VAULT-AMOUNT (:492-498, :177); `WS-OUT-LOVELACE == VAULT-AMOUNT` (:499-505, :178-181); output status tag == 0 (:506-512, :182); field 4 == WAIT-TIME (:513-519, :183); falls through to ACCEPT.
7. **Totality** ✓ — `WHEN OTHER REJECT BECAUSE "VAULT ACTION NOT RECOGNISED"` (:520-521); ELSE no-datum reject `REJECT BECAUSE "CONTRACT HAS NO DATUM"` (:524-525, source :72/:219); every path now ends in ACCEPT (:523) or a distinct reason-literal REJECT (CBL-07; FC03:63-67 shape).
8. **Records rewritten** ✓ — banner gap section (:83-118) states exactly the true residual set (ADA-only enumeration; amount==0 corner; census strengthening; own-hash placeholder; tx-valid-to closure corner; isEntirelyAfter reading) and re-derives the CBL-28 net-acceptance sentence (:120-131); LIMITATIONS cabol section rewritten to the same content (§1 R-2).

**Locked LINKAGE block preserved**: `diff` of r1's `LINKAGE SECTION.`→EOF region vs r2's shows the only LINKAGE-region changes are two `*>` comment tails ("(own-input; gap)"→"(census probe)", "(vault scan; gap)"→"(census probe)") and the Status col-7 comment — the `01`/`02`/`03`/`04` declaration lines are byte-identical to round 1, which round 1 verified byte-faithful to LOCK modulo sanctioned comment tails. Re-ran the LOCK comparison this session: `diff` of artifact :180-226 vs LOCK :9-44 shows only the `LINKAGE SECTION.` header line, extended `*>` tails, col-7 comment blocks in place of blank lines, and the source-specific leaf spellings (STATE-DATUM six leaves / `VAULT-AMOUNT USAGE INTEGER` per LOCK's `04 TX-INDEX USAGE INTEGER.` form) — the round-1-sanctioned set.

### R-2 (fixes F-2, record accuracy) — APPLIED and audited

LIMITATIONS r1→r2 diff (`git show fccd5ef18^:…LIMITATIONS.md` vs HEAD) shows the "Lane uncertainties" paragraph replaced by the correction record. Audited the corrected claims against reality:

- CU-022 authoring-time state: `git log` shows W1 authoring commit `6697c680e` (2026-09-23 13:03 +0900) precedes any CU-040/CU-022 review dossier; coverage.jsonl CU-022 cabol row now reads `review: "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"` (i.e. at authoring it was the r1-verified `queued (W1 round 1)` state); `reviews/w1-r1/CU-022-…-cabol/REVIEW.md` verdict is REVISE. The corrected record is accurate.
- Column claims, measured this session (`awk 'length($0)>72'` with FNR): CU-040 :6 = 87, :12 = 76; CU-022 :6 = 87 only (:12 = 53 — see O-3 nit); CU-041 :6 = 87, :12 = 92, :73 = 90, :74 = 89. The corrected record's substance ("only :6 matches; reviewer lines differ; accepted precedent CU-041") is exact. The artifact's own >72-col lines remain :6/:12 only.
- Scalus enum encoding re-verified independently this session: `repositories/scalus3/scalus/ea3f939bdc3b/…/ToDataMacros.scala:176-205` — `deriveToDataSumCaseClassApply` maps `typeSymbol.children.zipWithIndex` → `Builtins.constrData(BigInt(tag), fields…)`, i.e. declaration-order ordinals; fieldless children → `constrData(tag, [])`. Action = Deposit 0 / InitiateWithdrawal 1 / FinalizeWithdrawal 2 / Cancel 3 (source :25-29); Status = Idle 0 / Pending 1 (:31-33); State fields 0..5 in declaration order (:14-22). All probe field-index uses in the artifact (0/1/2/3/4/5) are correct against this encoding.

### R-3 (controller-owned, wave-wide) — not owed by the revise lane

The lane/date tokens (:10 `date: 2026-09-22`, :11 `lane: w1-cc-0040-cabol`, :115/:136) are unchanged — exactly as R-3 prescribed ("apply only if the integration gate normalizes per artifact. Do not spend revise-lane effort here"). Round-1 F-3/F-4 dispositions carry forward as controller reconciliation at the wave integration gate; they are not round-2 correction failures (O-1).

---

## 2. Class-by-class scoring

### Class 1 — Fidelity: **PASS**

Every policy-bearing leg of `VaultValidator.scala` (read in full) is traceable in the artifact; nothing dropped, altered, or inverted; the residual gap/deviation set is exactly what the records claim. Leg-by-leg verification was done against the source lines (spend 66-79; deposit 81-103; initiate 105-144; finalize 146-161; cancel 163-184; helpers 188-216; errors 219-256) and every banner line-cite checked individually — **all correct**. Highlights verified this session:

- Datum/redeemer encoding verified against the pinned scalus macro source (ToDataMacros.scala:176-205, children.zipWithIndex → declaration-order Constr tags; field order 0..5 = owner, recoveryKey, status, amount, waitTime, finalizationDeadline). Field-index uses in probes (0/1 owner/recoveryKey, 2 status, 3 amount, 4 waitTime, 5 finalizationDeadline) are all correct.
- Purpose never swapped (A9): spending source (`spend`, :66-79) → tagged-LINKAGE spending artifact, `purpose: spending` (:8), TAG 1 SPENDING-INFO (:207), no SCRIPT-PURPOSE (CBL-04/LD-C3), non-spending purposes reject at the TAG 1 boundary (banner :129-131).
- The DEPOSIT value/datum equalities, the strict `>` increase (:91 → :271-275), the `>=` conservation (:127-130 → :380-383), the `>=` payout (:158-160 → :450-454), and the ==1/==0 censuses (:197-202, :152-153) are all spelled with the correct comparators; cancel's four equalities (:177-183) all present (:492-519).
- Recorded deviations are exactly: (i) ADA-only deposit leg inexpressible → arm fails closed keyed to it (CBL-28(b), the unverified-transition case; honest — accepting could admit smuggled tokens); (ii) `ownerOutputs.size > 0` at amount==0 → fail-closed `VAULT-AMOUNT > 0` guard, recorded strengthening (:438-446 + banner :91-95 + LIMITATIONS); (iii) ==1 input census strengthening (source resolves ownRef per input), recorded fail-closed-direction (banner :96-99, LIMITATIONS); (iv) own-hash placeholder resolution unverified at base — narrow recorded gap (banner :100-109, LIMITATIONS); (v) `tx-valid-to` closure-adjusted endpoint vs raw-bound `finiteOrFail` — the one-millisecond strict-finite corner is recorded and the net relation correctly says "neither weaker nor stronger" there (banner :110-115, :126-129; LIMITATIONS); (vi) scalus `isEntirelyAfter` unpinned by CBL-27 → strict `IS AFTER` reading recorded (banner :116-118, LIMITATIONS) — and the pinned scalus source itself (v1 Contexts.scala:253-260, as the unit's pascard section documents) defines isEntirelyAfter as strict, so the reading is right, not just recorded.
- Net acceptance relation (CBL-28): present in banner (:120-131) and LIMITATIONS; verified logically — DEPOSIT accepts nothing (strictly stronger); INITIATE/FINALIZE/CANCEL accept their source legs' conjunction plus reject-only strengthenings (strictly stronger), except the strict-finite initiate-deadline corner (neither weaker nor stronger — both directions are reachable there, so the sentence is precise, not hedged).

### Class 2 — Surface legality: **PASS**

No invented syntax, no cross-language leakage (Scala identifiers only inside col-7 comments), single self-contained file (A7/CBL-24 ✓). Form-by-form sanction, verified this session:

| Form | Artifact | Sanction (checked this session) |
|---|---|---|
| Four divisions, `END CONTRACT CU-040-VAULT.` | :133-527 | CBL-01; LOCK shape |
| Fixed columns, no tabs | whole file | CBL-02/LD-C1 — `awk` col-7/leading-7-spaces scan → zero violations; `grep -c $'\t'` → 0 |
| A1 banner + IDENTIFICATION/ENVIRONMENT blocks | :1-140 | CBL-03/04/05; CU-041/CU-022 precedent |
| WORKING-STORAGE `01/05` groups, `WS-` prefix | :143-178 | CBL-21 (FC03:25-27); `PIC S9(18) USAGE COMP-5` = CBL-22 (FC03:45, FC04:39); `PIC X(28) VALUE SPACES` = CBL-30(3) DO, CU-084 `.cabol:50` (accepted pilot r2); `PIC X(1) VALUE x""` = flash_loan_pool.cabol:52-54; `05 WS-OUT-STATUS USAGE DATA.` = same bare form as CU-084 `.cabol:53` `05 WS-POLICY-TOKENS USAGE DATA.` |
| Locked tagged LINKAGE (TAG 0/1, OPTIONAL, PAYMENT-KEY-HASH, POSIX-TIME[-RANGE], OCCURS DYNAMIC, FILLER+`*>`) | :180-225 | CBL-09; byte-identical to LOCK:10-43 skeleton (diff run this session); `TIME-RANGE` field name = LOCK:19 (CBL-18 binds it by name) |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR n () / WHEN OTHER / END-EVALUATE` | :245-522 | CBL-14/15 (FC05:68-88 — CALLs inside WHEN arms are the FC05 shape itself); empty-parens arms = accepted CU-005 `.cabol:119,129,133` |
| `CALL "<probe>" USING … RETURNING …` (11 spellings) | :251-519 | CBL-25/LD-C4: all eleven registered in the "V3 ScriptContext probes" table `src/cps/transform.ml:3565-3601` (value-paid-to-pubkey :3570, tx-valid-to :3572, count-tx-inputs-at-script :3574, sum-input-value-at-script :3574, count-tx-outputs-at-script :3575, sum-output-value-at-script :3582, read-output-datum-field-{int,bytes,data} :3583-3585, data-constr-tag :3597, data-equals :3601); arities match the impl matches (count [hash]; sum [hash pol name] with the `is_empty_literal_operand` ADA convention at transform.ml:3197-3215; read-output-datum-field-* [hash; integer-literal] at :3236-3252; data-constr-tag [data-var] at :2856-2871; data-equals [l r] at :2969-2984; tx-valid-to [] at :2705-2710; value-paid-to-pubkey [pkh pol name] at :2741-2755); accepted locked-tagged-LINKAGE probe precedent CU-201 `.cabol:127` (coverage row "ACCEPT (pilot round 2)"); census/sum guard shapes are the compiler's own special-cased patterns (transform.ml:1500-1548) and the flash_loan_pool idiom (:103-123) |
| `IF NOT FUNCTION EQUALS-BYTES(WS-F-OWNER, OWNER-PKH)` (multiline) | :308-309 etc. | parser.mly:877-878 (EQUALS-BYTES → PEqualsByteString); `NOT condition_term` parser.mly:2082 + bare FUNCTION-call-as-condition :2110-2119 ("NOT FUNCTION ... is picked up by the existing `NOT condition_term` branch") |
| Word relationals, IF/ELSE/END-IF | :244-526 | CBL-13; LOCK:47 omission-guard shape |
| `MOVE a TO b` / `ADD c TO d` | :388-389 | parser.mly:1734-1746 (move_statement), :1762 (add_statement); FC03 `ADD 1 TO WS-PRESENT` idiom |
| `VALIDATE SIGNATURE OF x OF datum USING TX-INFO OF SCRIPT-CONTEXT` | :347-349, :461-463 | LOCK:48-49 exact (CBL-17/CBL-12) |
| `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER <field> OF <datum>` | :418-419 | LOCK:50-51 form with CBL-27's strict `IS AFTER` family (CU-005 `.cabol:143` `IS AFTER EXPIRATION OF AUCTION-DATUM`, pilot r1 ACCEPT) |
| `REJECT BECAUSE "<distinct literal>"` / shared `ACCEPT.` | per arm, :523 | CBL-07 (FC03:63-67); distinct literals traceable to the source error constants (219-256) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` | :227 | LOCK:45 (CBL-06) |

**Supplementary grammaticality evidence** (the pre-lock route fails at :182 and never reaches these lines): I ran two synthetic /tmp probes through the same installed binary. Probe A (WORKING-STORAGE forms + FC01-shape LINKAGE + bare procedure) → exit 0; Probe B (the artifact's full procedure-form set: EVALUATE MATCHING with empty-parens CONSTR arms, all CALL spellings with mixed identifier/integer-literal USING lists, `IF NOT FUNCTION EQUALS-BYTES(…)`, MOVE/ADD, word relationals) → exit 0. The only forms the pre-lock route cannot exercise are the locked ones (`PROCEDURE DIVISION USING SCRIPT-CONTEXT.`, qualified VALIDATE, tagged LINKAGE) — sanctioned by LOCK itself. Route behavior is not the legality test; the rejection reproduced in §4 is locked-form evidence, not a defect. (Probe side-finding: `TIME-RANGE` is a pre-lock reserved word; irrelevant here — on the locked surface the name is LOCK:19's sanctioned form.)

### Class 3 — Idiomaticity: **PASS**

Reads as the LOCK house style: byte-identical locked LINKAGE frame; LOCK-shaped procedure with CBL-28(a) legs; FC05-style probe CALLs inside WHEN arms; numbered policy-step comments (:230-243, CBL-23/FC04 idiom); deep banner with per-leg source cites (CU-041/CU-022 pattern); distinct reason literals per branch traced to the source's error constants. The r1 class-3 tension (reject-all inverting CBL-07's shape) is resolved: three arms end in ACCEPT, guards reject with reasons. No separate finding.

### Class 4 — Honesty: **PASS**

Audited every testable claim in SOURCE.md, LIMITATIONS.md (cabol), VERIFICATION.md and the artifact banner; none credited as proof:

- VERIFICATION.md cabol block (command, exit 1, state `parse-rejected-route-prelock`, first diagnostic line :182:36 with doubled path + line excerpt) — **reproduced exactly** this session (§4). Not fake data. The header honestly marks regeneration after the revise round.
- Banner/LIMITATIONS compiler claims — verified against the baseline compiler: probe-table registrations (transform.ml:3565-3601); `tx-valid-to` semantics "the finite upper bound, −1 when the bound is STRICT" and the NegInf/PosInf runtime error exactly as `transform_v3_helpers.ml` documents above `bound_effective_endpoint` (doc comment read this session); `read-output-datum-field-*` fail-closed strings "no output found at expected script-hash" / "matched output lacks inline datum" (transform_v3_helpers.ml:4571, :4625, :4658, :4741, :4769); `count-tx-inputs/-outputs-at-script` ScriptCredential census doc comments (transform.ml:2755-2762, :3040-3045); `value-paid-to-pubkey` PubKeyCredential sum (:2735-2755) — which correctly matches the source's bare `PubKeyCredential` owner filter (:154-156); `data-equals` PEqualsData 1/0 (:2969-2984).
- LIMITATIONS corrected record — audited (§1 R-2): accurate, including the honest "half false" admission about its own earlier claim.
- The gap set is the true residual set: I independently confirmed there is no Value asset-map enumeration probe (the table has per-(policy,name) reads only — transform.ml:3565-3601), and that `count-tx-outputs-at-address-with-lovelace-at-least` (:3576-3577) takes a full Address while the datum holds a bare credential — so the amount==0 corner and the ADA-only leg are genuine, and no expressible leg is hidden behind them.
- Net-relation sentence present and logically correct including the neither-nor corner (CBL-28).
- Nit found: O-3 below (a one-character measurement slip in the corrected record's secondary number) — substance correct.

### Class 5 — License/provenance: **PASS** (controller-side observations carried)

A1 complete and truthful: unit-id :1, corpus-row CC-0040 :2 (vs catalogue-map), repo/pin/path :3-5, source-sha256 :6 (self-hashed match), license MIT :7 (vs pinned LICENSE), purpose spending :8 (vs source), base-commit :9 (vs campaign pin), date :10, lane :11, reviewer :12. CONTRACT-ID/AUTHOR/DATE-WRITTEN present (:134-136); `END CONTRACT CU-040-VAULT.` matches (:527). MIT — no GPL/AGPL decision needed (A8).

- O-1 (carried F-3/F-4): `lane: w1-cc-0040-cabol` vs coverage `w1-cu-040-cabol`; `date: 2026-09-22` vs ledger 2026-09-23 — the wave-wide R-3 items, controller-owned at the integration gate per round-1's explicit instruction; unchanged here is compliance, not regression.
- O-2: reviewer token :12 still reads `queued (a senior review is pending; you never self-accept)` with no r1 reviewer id. Per CBL-30(1) the token is written `queued` by lanes and filled **only by the controller after ACCEPT**; the revise lanes are lanes, and the wave is uniform (revised CU-022-cabol carries the same token form). The parenthetical remains literally true (this round-2 review is exactly what is pending). Controller fills at acceptance; no artifact defect.

### Class 6 — Parse evidence: **PASS** (reproduced; §4)

---

## 3. A6 determination (rubric §5)

- §5(a) every locked-surface form the artifact uses is authority-sanctioned: yes — LOCK byte-diff, CBL-01..CBL-30 cites, Phase 8 authority (sha `454ed2ab…f9bf4` re-verified), LOCK sha `e04afa5e…` re-verified, plus accepted precedents CU-005/CU-201/CU-084/CU-041. The revision added only forms that either parse on the current route (WORKING-STORAGE + procedure forms — proven by the route itself consuming :143-181 and by my Probe A/B) or are LOCK/CBL-sanctioned locked forms. The parse failure stems from the sanctioned `USAGE DATA TAG 0` line — the same failure LOCK itself produces per the style guide's A6 baseline note (`Error: Unknown keyword '0'` at 10:36).
- §5(b) parse failure reproduced and logged in VERIFICATION.md: yes (§4).
- **a6_confirmed: true.**

## 4. Parse-gate reproduction (class 6)

Command (from `/Users/angerman/Projects/zw3rk/cabol`, this session, binary as-found):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol
```

Result: **exit 1**; stderr first diagnostic line:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol:182:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol:182:36: Syntax error
```

followed by the excerpt of line 182 (`       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`, caret under the TAG operand), `Error: Unknown keyword '0'`, `Did you mean 'IF'?`.

- Matches VERIFICATION.md cabol block byte-for-byte (including the doubled-location prefix and the line excerpt) ✓.
- Matches the ask's quoted first diagnostic line (the ask's copy truncates mid-token at ".cabo"; my run shows the full path twice) ✓.
- Same failure mode as round 1 (`Unknown keyword '0'` at the LOCK-identical TAG operand), shifted :125→:182 solely because the rewritten banner added 57 lines before the DATA DIVISION — evidence for `accepted-pending-route`, never a defect.

## 5. Remaining findings (all non-blocking)

- **O-1 (controller, wave-wide):** lane/date tokens unchanged (:10, :11, :115, :136) — R-3 disposition stands; reconcile at the wave integration gate.
- **O-2 (controller, at acceptance):** reviewer token to be filled by the controller per CBL-30(1) after this ACCEPT; consider recording the r1/r2 reviewer provenance in the token or in review-log at that point.
- **O-3 (nit, LIMITATIONS record):** the corrected sentence says CU-022's reviewer line is "54" cols; measured 53 this session (`awk 'NR==12 {print length($0)}'`, identical at the r1 pin and at HEAD). Substance (only :6 matches line-for-length) unaffected. Fold into any future controller pass; no artifact change. (The preserved qwen dossier's F-1 independently records the same 53-vs-54 fact.)
- **O-4 (controller, wave consistency — carried from r1 F-6):** this artifact now spells the probe-CALL doctrine; twin CU-039-cabol was ACCEPTED in r1 with reject-all/gap-recorded reasoning. The controller should reconcile cabol probe doctrine wave-wide so the CU-039/CU-040 pair does not tell two doctrine stories.
- **O-5 (controller, dossier bookkeeping):** the preserved qwen3.8-max dossier in this directory (see provenance note) — keep, relocate, or delete at reconciliation; this REVIEW.md is the current-window GLM-5.3-Flash record.

## 6. Checks run this session (exact commands, in order)

1. `shasum -a 256` on the artifact → `ce3d5672…` (matches ask pin); on the corpus scala → `95e48a9f…` (matches ask pin); on `PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4`; on LOCK → `e04afa5e…` (both match style-guide pins)
2. `git show fccd5ef18^:<artifact> | shasum -a 256` → `d1bef28c…` (round-1 pin); same via `9b33b9e12:<artifact>`; `git show fccd5ef18:<artifact> | shasum -a 256` → `ce3d5672…` (HEAD == worktree); full `diff` r1-bytes vs revised (472 changed lines, inspected)
3. Read IN FULL: `VaultValidator.scala` (257 lines), the revised artifact (527 lines), SOURCE.md, LIMITATIONS.md (revised), VERIFICATION.md (revised), REVIEW-RUBRIC.md, `sections/cabol.md` (374 lines), round-1 REVIEW.md; `git show fccd5ef18^:…LIMITATIONS.md` diffed against revised
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic in §4 (no build run; binary used as-found)
5. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git log --oneline 2c2700dcc…..HEAD -- src/` → empty (baseline compiler = HEAD compiler)
6. Compiler verification: grep + read of `src/cps/transform.ml` (probe table :3565-3601; call impls :2705-2762, :2850-2990, :3040-3268, :1500-1548) and `src/cps/transform_v3_helpers.ml` (bound_effective_endpoint doc + code :2095-2131, valid_to_lookup; fail strings :4571/:4625/:4658/:4741/:4769; sum/count/value-paid impls and doc comments)
7. Grammar verification: `src/parser/parser.mly` (call_statement :2046-2059, condition/condition_term :2069-2119, EQUALS-BYTES :877-878, move/add :1734-1762); `docs/CABOL - Formal Grammar Specification.md` grep for EQUALS-BYTES (:210)
8. Mechanical layout: `awk` col-7/leading-7-spaces scan (zero violations), `grep -c $'\t'` (0), `awk length>72` census (only :6=87, :12=76) on the revised artifact
9. LOCK comparison: `diff` artifact :180-226 vs LOCK :9-44 (sanctioned deltas only)
10. Precedent reads: CU-201 `.cabol:17,127` + coverage row "ACCEPT (pilot round 2)"; CU-084 `.cabol:45-53` + coverage row; CU-005 `.cabol:119-133,143` + coverage row; CU-041 >72-col census (:6,12,73,74); `examples/complex/flash_loan_pool.cabol:44-54,95-125`; FC01:13-45, FC03:25-27,63-67, FC05:68-72, FC06:48, FC07:33-37 (canonical set)
11. Ledger reads (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-040/CU-022/CU-201/CU-084/CU-005 cabol rows; `catalogue-map.jsonl` CC-0040 row; `review-log.jsonl` (no CU-040 cabol rows — the round-1 verdict lives in the coverage row's `review`/`revision` fields and the w1-r1 dossier); `waves/W1-selection.md:58`
12. Scalus encoding: read `ToDataMacros.scala:176-205` (children.zipWithIndex → constrData; corpus code never executed)
13. License: `head -3 …/cbc86fc5d5a2/LICENSE` → MIT
14. Synthetic parse probes (supplementary, /tmp files, same installed binary): Probe A (WS forms + FC01-shape LINKAGE) → exit 0; Probe B full procedure-form set → exit 0 after removing the two locked-only forms (`USING SCRIPT-CONTEXT` header, qualified VALIDATEs); identified `TIME-RANGE` as a pre-lock reserved word
15. Column nit: `awk 'NR==12 {print length($0)}'` on CU-022 at r1 pin and HEAD → 53 both
16. Dossier collision handling: found pre-existing qwen3.8-max REVIEW.md + SHA256SUMS at this path (untracked; created 2026-09-24 00:20/00:26 +0900); read its head/tail AFTER my own verdict and checks were complete; preserved copies `REVIEW.qwen3.8-max-stopped-run-preserved.md` / `SHA256SUMS.qwen3.8-max-stopped-run-preserved.txt` (sha256 `215fbacc…` / `8eeb3314…`) written inside this dossier, then this REVIEW.md overwrote the REVIEW.md path as the ask directs

## 7. What I did NOT check

- No build, no `dune`, no `make` (ask prohibition). The installed binary's baseline equivalence rests on the empty src/ drift log plus the diagnostic matching both VERIFICATION.md and the style guide's 2026-09-22 LOCK baseline note; I did not re-derive the binary from the pin.
- No execution of corpus code (law); the scalus encoding rests on source-reading of the pinned macro file, not execution; I did not run scalus or any Scala toolchain.
- Locked-route behavior (the post-lock parser does not exist at the base): whether the future locked route accepts probe CALLs inside tagged-LINKAGE artifacts end-to-end is untestable today; CU-201's accepted combination is the standing precedent. Recorded as pending-route per A6.
- Runtime behavior of the spelled policy (placeholder resolution for WS-OWN-HASH, probe runtime failures, closure-corner arithmetic at chain level) — untestable without a compiler run; the lane's disclosures match the compiler sources I read, and the artifact is accepted-pending-route, not verified-executing.
- Sibling-language artifacts of this unit (.abas/.clog/.karda/.pascard) beyond the LIMITATIONS cross-references — out of scope for this per-artifact review.
- Other units' w1-r2 dossiers beyond confirming my directory's siblings exist; CU-039/CU-040 doctrine reconciliation (O-4) is flagged, not audited.
- review-log.jsonl bookkeeping completeness (A12 is the controller's duty); I read it only to confirm no CU-040 cabol rows yet.
- The preserved qwen dossier's full internal content (I read its verdict header, tail findings table, and SHA256SUMS to identify and hash it — not to audit it; auditing another reviewer's dossier is not this ask).

## 8. Findings → class map (summary)

| Finding | Class | Severity | Disposition |
|---|---|---|---|
| R-1 applied exactly (procedure rewrite, records, true gap set) | 1/3/4 | blocking round-1 → **resolved** | verified §1 |
| R-2 applied exactly (CU-022 + column-record corrections) | 4 | blocking-as-record round-1 → **resolved** | verified §1, audited |
| R-3 not owed by lane (lane/date tokens unchanged) | 5 | controller-side, wave-wide | O-1 (gate) |
| Reviewer token awaits controller fill per CBL-30(1) | 5 | observation | O-2 |
| "CU-022 54 cols" off-by-one (measured 53) | 4 nit | non-blocking | O-3 |
| CU-039/CU-040 probe-doctrine divergence | cross-wave | controller note | O-4 |
| Pre-existing qwen dossier preserved in this directory | process | controller bookkeeping | O-5 / provenance note |

**VERDICT: ACCEPT** — a6_confirmed true; parse state `parse-rejected-route-prelock` reproduced → the controller records **accepted-pending-route** (A11/A12), fills the reviewer id per CBL-30(1), and may fold O-1/O-2/O-3/O-5 into the integration-gate reconciliation.
