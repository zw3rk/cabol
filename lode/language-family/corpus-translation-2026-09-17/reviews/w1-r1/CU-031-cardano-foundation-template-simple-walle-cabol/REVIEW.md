# Senior review — CU-031-cardano-foundation-template-simple-walle × cabol (W1 round 1)

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

## 0. Reviewer identity and bias control

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; reviewer lane `reviewer cu-031 x cabol` (W1 review round 1, campaign plan T-14/T-21). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author lane (`w1-cc-0031-cabol` per artifact header :11). The translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims: every testable claim was audited against the artifact, the pinned corpus source, the style authorities, and (for the vodka helpers) the upstream library text — none was credited as proof by itself.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.cabol`
sha256 (mine, `shasum -a 256`): `4221ab0047be82acd7b8544ac250c2dec8f0c4ca2c7126edef7954fd9e31e295` — matches the ask and coverage.jsonl.
Corpus row CC-0031, Wallet/authorization, MIT. Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `simple-wallet/onchain/aiken/validators/funds.ak`; my own hash of the local pinned file: `1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019` — matches the ask, SOURCE.md, and artifact banner :6. funds.ak read IN FULL (83 lines).

## 1. Class 1 — Fidelity: PASS (blocking class, zero findings)

Full trace of every policy-bearing element of funds.ak (line numbers from my own read):

| Source (funds.ak) | Artifact / record | Status |
|---|---|---|
| :15-18 `Action { ExecuteTx, Withdraw }` | banner :21-29 + comment :132 `Redeemer Action = Constr 0 ExecuteTx | Constr 1 Withdraw`; dispatch :149-158 | expressed; encoding pinned to the template's own off-chain driver — I verified `simple-wallet/offchain/pycardano/simple_wallet.py` :171 `# funds.Action = ExecuteTx | Withdraw`, :173-174 `ExecuteTx … CONSTR_ID = 0`, :176-178 `Withdraw … CONSTR_ID = 1`. Banner's "lines 171-178" exact. |
| :20 params `owner: VerificationKeyHash`, `wallet_script_hash: ScriptHash` | :105-107 `WS-OWNER` / `WS-WALLET-SCRIPT-HASH` `PIC X(28) VALUE SPACES` | CBL-30(3) disclosed-placeholder route; LIMITATIONS :25-26 records both, including that WS-WALLET-SCRIPT-HASH is declared-but-unreferenced because every consumer leg is a gap. Verified: `WS-WALLET-SCRIPT-HASH` occurs only at :106-107 (declaration). |
| :22 `_datum_opt: Option<Data>` bound, never read (verified: sole occurrence) | :141 `03 FILLER USAGE DATA. *> datum (ignored)`; banner :49-52; LIMITATIONS :33 | opaque position kept — typing it would reject datum shapes the source accepts; honest and fidelity-correct |
| :35-36 `expect [intent_refin] = inputs |> inputs_with(wallet_script_hash, "INTENT_MARKER")` | LIMITATIONS :27 | gap (no inputs introspection). LIMITATIONS' reading ("marker quantity of exactly 1 and the expect demands a single element") verified against upstream vodka 0.1.23 `vodka_inputs.ak`: `inputs_with = list.filter(inputs, i_with(policy, name))`, `i_with … quantity_of(i.output.value, policy, name) == 1` |
| :37-38 `InlineDatum(intent_datum)` + `PaymentIntent { recipient, lovelace_amt, .. }` decode | LIMITATIONS :28 | gap (no cross-input datum view). PaymentIntent fields verified in pinned `intent.ak` :11-15 (`recipient: Address, lovelace_amt: Int, data: ByteArray`); the dropped `data: ByteArray` field recorded at banner :92-94 |
| :41-48 marker re-bind `expect Some((wallet_script_hash, "INTENT_MARKER", _)) = marker_opt` (flatten + list.find) | LIMITATIONS :29 | gap (no value flatten/find) |
| :49-60 + :67 exact payout `amt_to_recipient == lovelace_amt` (fold over outputs; comment :65-66 "Exact equality, not >=") | LIMITATIONS :30 — explicitly "equality, not a floor" | gap (no outputs/address/lovelace view); the source's exact-vs-floor decision recorded as unenforceable, not weakened |
| :62-63 `token_minted(mint, wallet_script_hash, "INTENT_MARKER", -1)` | LIMITATIONS :31 | gap (no mint view). Upstream `vodka_mints.ak` 0.1.23 `token_minted(mint, policy, name, quantity)` = flatten + list.any match — banner's "burn at quantity -1" accurate |
| :67-70 `… && key_signed(tx.extra_signatories, owner)` | :154-155 `VALIDATE SIGNATURE OF WS-OWNER USING TX-INFO OF SCRIPT-CONTEXT` | expressed. `key_signed` semantics verified against upstream vodka 0.1.23 `vodka_extra_signatories.ak`: `pub fn key_signed(extra_signatories: List<ByteArray>, key: ByteArray) { list.has(extra_signatories, key) }` — banner :55-60 ("list.has over tx.extra_signatories … signatories field 8") exact; aiken.lock pin verified: `simple-wallet/onchain/aiken/aiken.lock` :10-11 `sidan-lab/vodka` `0.1.23` |
| :67 conjunction with the five inexpressible legs | :156-157 unconditional `REJECT BECAUSE "EXECUTE CONTINUATION CANNOT BE VERIFIED"` after the signature leg | CBL-28(b) fail-closed; banner :77-80 states the reason (accepting without the legs would authorise draining the vault). No silent accept-anywhere |
| :75 `Withdraw -> key_signed(tx.extra_signatories, owner)` | :158-161 `WHEN CONSTR 1 ()` + same VALIDATE, fall-through to :166 `ACCEPT.` | exact |
| :79-81 `else(_) { fail }` | :162-163 `WHEN OTHER REJECT BECAUSE "UNRECOGNISED VAULT ACTION"` | exact (CBL-14 WHEN OTHER required, present) |
| spend purpose (validator `spend`) | :137 `02 SPENDING-INFO USAGE DATA TAG 1.` + banner :8 `* purpose: spending`; no SCRIPT-PURPOSE sentence (CBL-04 locked rule) | purpose never swapped (A9) |

Net acceptance relation (CBL-28 mandatory sentence): LIMITATIONS :32 + banner :82-87 state **strictly stronger** at (tx, redeemer) granularity — the ExecuteTx arm accepts nothing where the source accepts correctly executed intents; the Withdraw arm is identical; WHEN OTHER matches `else(_) fail`. I verified this against the artifact text: the Constr-0 arm always ends in REJECT (:156-157), the Constr-1 arm is owner-signature-only. True and honestly framed (see O-6 for the granularity nuance vs the adabasic sibling).

No policy-bearing literal, branch, operator, or state transition is missing without a LIMITATIONS entry; nothing invented to fill gaps (no fabricated recipient, amount, marker, or time check — the source has no time check and the artifact adds none, banner :89-91).

## 2. Class 2 — Surface legality: PASS (blocking class, zero findings; A3 judged by sanction, not route)

Form-by-form against LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`, my hash `e04afa5e…e379e3c` matches the style-guide pin), the FC set, the style guide (sections/cabol.md), and the Phase 8 authority:

| Artifact form | Sanction |
|---|---|
| Leading A1 provenance banner as col-7 `*` comments (:1-12), then `IDENTIFICATION DIVISION.` / `CONTRACT-ID.` / `AUTHOR. "<lit>".` / `DATE-WRITTEN. "<date>".` (:13-16) | CU-005 `.cabol:1-16` and CU-041 `.cabol:1-16` (both accepted with this exact layout); CBL-03; sibling CU-021-cabol r1 review ruled the same layout sanctioned |
| Four divisions fixed order + `END CONTRACT CU-031-SIMPLE-WALLET.` (:167) matching CONTRACT-ID (:14) | CBL-01 (LOCK:1-6,56; FC05) |
| `ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` / `COMPILER-TARGET. CARDANO-UPLC-V3.` (:96-98) | CBL-05 verbatim |
| `WORKING-STORAGE SECTION.` before `LINKAGE SECTION.` in DATA DIVISION (:100-109); `01 WS-VAULT-PARAMS.` / `05 WS-…` (:102-107) | FC05:37-55 order; CBL-21 WS- prefix; CBL-22 `PIC X(28)` signer hash |
| `PIC X(28) VALUE SPACES` placeholders (:105, :107) | CBL-30(3) DO — CU-084 `.cabol:50` `05 WS-COUPLED-POLICY-ID PIC X(28) VALUE SPACES.` (r2-verified; I read the line) |
| Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:111), `02 TX-INFO USAGE DATA TAG 0.` (:112), sixteen `03` TxInfo positions with `FILLER USAGE DATA.` + `*>` comments, typed `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (:120) and `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (:121-123) | LOCK:10-29 verbatim, position-for-position (same 16 fields, same order, same multi-line SIGNATORY spelling); CBL-09. No renumbering, no dropped positions |
| `02 REDEEMER USAGE DATA.` (:133) | LOCK:31 verbatim; CU-005:95 identical |
| `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` / `03 FILLER USAGE DATA. *> datum (ignored)` (:137-141) | LOCK:34-37 verbatim; the FILLER-skip for the datum position is LOCK's own sanctioned skip form (CBL-09 "skip unwanted fields with FILLER USAGE DATA. + *> comment"); TAG 1 is the one purpose declaration (CBL-04) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:143); verb-noun paragraph `VALIDATE-VAULT.` (:144) | LOCK:45-46; CBL-06; CBL-20 (FC05:67 uses the same paragraph name) |
| `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()` / `WHEN OTHER` / `END-EVALUATE.` (:149-164) | CBL-15; FC05:68-88 (named binds); empty-bind form over an opaque `02 REDEEMER USAGE DATA.` attested by accepted CU-005:95,118-133 (`EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 ()` ×3); WHEN OTHER present per CBL-14 |
| `VALIDATE SIGNATURE OF WS-OWNER USING TX-INFO OF SCRIPT-CONTEXT` (:154-155, :160-161) | CBL-17. WS-item signature target: FC05:46-47 + :75 (`TL-OWNER-PK PIC X(28)` declared under `01 WS-BIND-TL.` in WORKING-STORAGE, targeted by `VALIDATE SIGNATURE OF TL-OWNER-PK`). `USING TX-INFO OF SCRIPT-CONTEXT` clause: LOCK:48-49 (also accepted CU-041:82-83, CU-112:79-80). The composition (WS target + USING clause) has no direct canonical precedent — the lane disclosed exactly that (LIMITATIONS :35) — but each half is attested and the Phase 8 authority (:566-568) defines the verb semantically as "tests whether the full beneficiary key hash is in that signatory list", with no target-position restriction. Judged sanctioned; see O-4/O-5 |
| `REJECT BECAUSE "<literal>"` with the literal continued on its own line (:156-157, :163); distinct reason per branch | CBL-07; FC05:72-73 (continued literal), FC05:85-87 / FC06 (distinct literals) |
| `ACCEPT.` last (:166) | CBL-07; LOCK:52; FC05:89 |
| Comments: all 111 full-line comments `*` at col 7 exactly (`grep -c '^      \*'` = 111; no non-col-7 full-line stars); `*>` inline tails (:113-130, :141); zero tabs (`grep -n $'\t'` empty); divisions/paragraphs in Area A col 8; statements Area B | CBL-02, CBL-23 |
| Single self-contained file; no COPY/imports, no embedded UPLC, no host-language paths, no `SCRIPT-PURPOSE.` sentence, no PROGRAM-ID/REMARKS/GO TO/C-family operators (grep over the artifact: only hit is the *comment* :48 stating SCRIPT-PURPOSE is absent) | CBL-24, CBL-25, CBL-04, A7 |

Cross-language leakage: none — Aiken/vodka names appear only inside prose comments, as source citations.

## 3. Class 3 — Idiomaticity: PASS (quality class, zero findings)

Reads like the locked anchor and FC05: heavy col-7 banner documenting datum/redeemer shapes and every gap in source order (the CU-005/CU-041 accepted idiom), institutional verb-narrated procedure, distinct reject literals, `ACCEPT.` last. The Constr-0 arm's `VALIDATE SIGNATURE` before the unconditional `REJECT` is operationally redundant (the arm rejects either way) but is the faithful narration of the source conjunct (:67-70) and matches the lane's disclosed CBL-28(b) posture ("ends in a fail-closed REJECT after its one expressible leg") — preferred over a bare REJECT because it keeps the owner co-authorisation requirement visible, exactly as the source comment :32-33 frames it (see O-5, non-blocking).

## 4. Class 4 — Honesty: PASS (blocking class, zero findings)

Every testable claim audited; none overstated; no fake verification data:

- All funds.ak line citations in banner and LIMITATIONS (:20, :22, :35-36, :37-38, :41-48, :49-67, :62-63, :67, :75, :79-81) — verified accurate against my full read.
- Banner :26-29 redeemer-encoding pin "offchain/pycardano/simple_wallet.py lines 171-178" — verified exact (:171, :173-174, :176-178).
- Banner :55-60 `key_signed` = "vodka 0.1.23, cocktail/vodka_extra_signatories.ak: list.has over tx.extra_signatories … TxInfo signatories field 8" — verified true by my own fetch of upstream `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_extra_signatories.ak` (`list.has(extra_signatories, key)`); signatories is 0-based field 8 in V3 TxInfo, matching the artifact's 9th `03` position; aiken.lock :10-11 pins sidan-lab/vodka 0.1.23. Consistent with the campaign record (pilot-r1 CU-041-cardalog review §10 logged the same upstream text; STATUS.md item 4).
- Banner :68-70 "vodka inputs_with filters on a marker quantity of exactly 1" and :76 "burn at quantity -1 (token_minted)" — verified against upstream vodka 0.1.23 `vodka_inputs.ak` / `vodka_mints.ak` (fetched this session).
- Banner :89-91 "TxInfo field 7 keeps the locked anchor's typed TIME-RANGE view, but no policy references it (the source performs no time check)" — true: source has no validity-range use; artifact declares TIME-RANGE typed at field 7 (LOCK:19 verbatim) and never references it; disclosed rather than silently dropped or silently used.
- LIMITATIONS :35 lane uncertainty about intent.ak's comment ("read … as a reference input", intent.ak:6-8) vs the code (funds.ak:35-36 filters spent `tx.inputs`; the pycardano driver spends the intent UTxO) — I verified the discrepancy is real and the lane followed the code. Honest disclosure, correct choice.
- LIMITATIONS :35 "Per the ask I ran no parser, build, or compiler … the controller verifies" — consistent with lane law; the controller-run gate data in VERIFICATION.md is real (I reproduced it, §6).
- Fail-closed posture and net relation stated forthrightly (strictly stronger; "accepts only owner-signed Withdraw sweeps"), not dressed up as full fidelity.
- Minor citation slip in an *uncertainty note* (LIMITATIONS :35 calls FC02's target a "bare scratch target"; FC02:25-30,42 `OWNER` is a LINKAGE datum field — the canonical WS-target precedent is FC05:46-47,75). The note's conclusion ("each half is attested") survives on the corrected citation; no dishonesty, see O-4.

## 5. Class 5 — License/provenance: PASS (blocking class, zero findings; three observations for the controller)

Header A1 set (:1-12), each field checked: unit-id :1 ✓; corpus-row CC-0031 :2 ✓ (matches ask); source-repo :3 ✓; source-commit :4 ✓ (matches ask pin `cbc86fc5d5a2…`); source-path :5 ✓; source-sha256 :6 ✓ (equals my own hash of the pinned file); license MIT :7 ✓ (pinned repo `LICENSE` = "MIT License / Copyright (c) 2025 Cardano Foundation", read this session; the workspace `aiken.toml:5` self-declares Apache-2.0 — the campaign already adjudicated this duality, STATUS.md item 3, row-of-record MIT kept; MIT is not GPL/AGPL, A8 clean); purpose spending :8 ✓; base-commit :9 ✓ (matches campaign pin `2c2700dcc…`); date 2026-09-22 :10 ✓ (lane-ask pin; corroborated by the sibling cardalog lane's note, LIMITATIONS :51); lane :11 present (scheme observation O-1); reviewer :12 `queued (…)` — round 1, so `queued` is the correct token and no reviewer identity is asserted (O-2). SOURCE.md carries the same provenance set (row CC-0031, repo, pin, path, sha256, MIT, base commit) plus the five artifact paths; "Provenance verified by lane: yes" is consistent with the header chain and my independent hash verification. Observations O-1..O-3 below are controller-side reconciliations already queued campaign-wide, not artifact defects (calibration: sibling CU-021-cabol r1 ACCEPT ruled identically on the same three patterns; pilot-t17 S-9; STATUS.md items 2-3).

## 6. Class 6 — Parse evidence + A6: PASS (blocking class, zero findings) — a6_confirmed: true

VERIFICATION.md cabol section records: command `dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line `…cabol:111:36: …cabol:111:36: Syntax error | 111 | 01 SCRIPT-CONTEXT USAGE DATA TAG 0. |…`.

My reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`, no build — the prebuilt `_build/install/default/bin/cabol` symlink exists):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.cabol
EXIT=1
stderr (first lines):
examples/…/CU-031-cardano-foundation-template-simple-walle.cabol:111:36: examples/…/CU-031-cardano-foundation-template-simple-walle.cabol:111:36: Syntax error
 111 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
```

Matches the recorded diagnostic exactly (position 111:36, line content, `Syntax error`; VERIFICATION.md flattens the frame and omits the root-cause line `Error: Unknown keyword '0'` — formatting only). Also reproduced the LOCK baseline on this machine for control: `cabol parse test/family/locked_fc01/family_vesting_claim.cabol` → exit 1, `:10:36 Syntax error … Error: Unknown keyword '0'` — the artifact's failure is the LOCK failure displaced by the 101-line provenance banner (artifact :111 = LOCK :10, byte-identical line; my `awk` confirms :111 is `       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` with col 32-36 = `USAGE`, same layout as LOCK). coverage.jsonl's truncated diagnostic (`…:111:36: …cabo`) is the same first line cut at the same offset; its row also records `parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`, artifact sha256 equal to mine.

**A6 determination — a6_confirmed: true.** (a) The rejection stems exclusively from the locked tagged-LINKAGE form at :111, which is LOCK:10 verbatim and authority-sanctioned (CBL-09, style-guide A6 caveat: LOCK itself exits 1 at :10:36 on today's pre-lock route); every other locked-surface form in the file is sanctioned per §2 (the route dies at :111, so later forms were judged by sanction, not route, as the ask requires). No unsanctioned construct anywhere in the file. (b) The parse failure is reproduced by me and logged in VERIFICATION.md. Per rubric §5 the artifact qualifies for `accepted-pending-route`; it must NOT be weakened to satisfy the pre-lock route.

## 7. Observations (non-blocking; for the controller / integration gate)

- **O-1 Lane-id scheme.** Header :11 `w1-cc-0031-cabol` is CC-row-based; coverage.jsonl records `w1-cu-031-cabol` (unit-based, per CBL-30(2) "matching coverage.jsonl"). Wave-wide: every W1 cabol header I sampled (CU-001/021/022/025/026/030) carries `w1-cc-NNNN-cabol`. Already adjudicated as a controller-side reconcile-once item: STATUS.md item 2 ("reconcile once at the wave integration gate"), pilot-t17 S-9 ("verified as real, keep it at the integration gate"), sibling CU-021-cabol r1 review O-3 (ACCEPT stood). Not charged against this artifact; the filled W1 work order (which the sibling lanes report dictated the id verbatim) is not in the repo, so the header follows the wave convention. Controller should reconcile all 120 W1 headers (or the ledger) in one pass.
- **O-2 Reviewer token gloss.** :12 `queued (a senior review is pending; you never self-accept)` vs WORK-ORDER-TEMPLATE.md's "the lane always writes the literal `reviewer: queued`". Token leads with `queued`, asserts no reviewer identity; gloss is wave-wide (CU-030 :12 identical pattern). Compliant in substance; sibling CU-021-cabol r1 O-1 ruled the same. Controller may normalize at integration.
- **O-3 SOURCE.md date.** SOURCE.md "Translation date: 2026-09-23" (controller assembly date) vs artifact `date: 2026-09-22` / DATE-WRITTEN "2026-09-22" (lane-ask pin). Uniform across the six W1 SOURCE.md files I checked while every artifact header says 2026-09-22 — a controller-side metadata convention, not this artifact's defect; noted so the integration gate can align the two records deliberately.
- **O-4 LIMITATIONS citation slip (no artifact impact).** :35 attributes the bare-target half of the composition to "FC02's bare scratch target"; FC02:25-30,42's `OWNER` is a LINKAGE datum field. The correct canonical WS-target precedent is FC05:46-47,75 (`TL-OWNER-PK` under WORKING-STORAGE `01 WS-BIND-TL.`, targeted by `VALIDATE SIGNATURE OF TL-OWNER-PK`). The sanction conclusion is unaffected (§2).
- **O-5 Composition worth pinning.** `VALIDATE SIGNATURE OF <WS pkh item> USING TX-INFO OF SCRIPT-CONTEXT` (WS placeholder target + locked USING clause) appears here for the first time in the accepted-candidate set; both halves are attested and the Phase 8 semantics (:566-568 membership test) is target-position-agnostic. Suggest the integration gate record the composition as sanctioned (CBL-17 note) so later waves stop re-flagging it as an uncertainty.
- **O-6 Net-relation granularity.** The cabol "strictly stronger" sentence is at (tx, redeemer) granularity and the banner (:82-87) makes that explicit; the adabasic sibling section additionally notes whole-contract equality via the source's own unconditional owner-only Withdraw hatch (any owner-signed tx the source accepts via ExecuteTx it also accepts via Withdraw). The cabol statement is true and correctly scoped as written; if the controller wants one canonical granularity convention across languages, that is an integration-gate wording pass, not a defect here.

## 8. Checks run (this session)

1. `shasum -a 256` on the artifact → `4221ab00…e295` (matches ask/coverage.jsonl) and on the pinned corpus `funds.ak` → `1bd109ca…f019` (matches ask/SOURCE.md/banner :6).
2. Full reads: funds.ak (83 lines), artifact (168 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, FC02/FC05/FC06 ref.cabol, intent.ak, simple_wallet.py :160-185 + :175-179, aiken.lock (vodka pin :9-12, :20-24), repo LICENSE head, aiken.toml license line.
3. Parse reproduction: `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic as quoted in §6; control run on LOCK → exit 1, `:10:36 … Unknown keyword '0'`. No build/dune/make run (law); binary pre-existed (symlink dated Sep 14) and behaves identically to the controller's recorded gate run.
4. Mechanical artifact checks: `grep -n $'\t'` (none); `grep -c '^      \*'` = 111 with zero non-col-7 full-line stars; banned-form grep (`SCRIPT-PURPOSE|PROGRAM-ID|REMARKS|GO TO|STOP RUN|GOBACK|NEXT SENTENCE|==|!=|&&|||txInfo|TxInfo.|ctx.`) — only hit is comment text :48; `awk` on :111 (content + col 32-40) and on Area-A violations (none).
5. Precedent greps: `WHEN CONSTR n ()` (CU-005:119,129,133 + siblings), `EVALUATE MATCHING REDEEMER` + `02 REDEEMER USAGE DATA.` (CU-005:95,118), `VALUE SPACES` (CU-084:50 read), `VALIDATE SIGNATURE OF WS-` (CU-031 only — composition unprecedented, §2/O-5), VALIDATE SIGNATURE spellings across FC01/02/05/06/07 + LOCK + CU-041:82-83 + CU-112:79-80 + W1 siblings CU-021/022/030.
6. Honesty fetches (read-only WebFetch, upstream sidan-lab/vodka tag 0.1.23): `lib/cocktail/vodka_extra_signatories.ak` (`key_signed = list.has(extra_signatories, key)`), `lib/cocktail/vodka_inputs.ak` (`inputs_with`/`i_with`, quantity == 1), `lib/cocktail/vodka_mints.ak` (`token_minted` flatten+any). Corpus code never executed (law).
7. Ledger/record reads (read-only): coverage.jsonl CU-031 rows (5 lanes; cabol row: lane `w1-cu-031-cabol`, exit 1, state, diagnostic, sha256 match), STATUS.md items 2-4, WORK-ORDER-TEMPLATE.md header block + reviewer rule, pilot-t17 REVIEW.md S-9 + §10, pilot-r1 CU-041-cardalog REVIEW.md (vodka fetch record), sibling w1-r1 CU-021-cabol REVIEW.md (calibration: O-1/O-3 rulings, ACCEPT + a6_confirmed), W1 header census (`grep -h "lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/[A-Z]*.cabol`), SOURCE.md date census (6 W1 units).
8. TxInfo/ScriptContext/ScriptInfo positional audit: artifact :111-141 vs LOCK:10-43 field-for-field (16 TxInfo positions; ScriptContext 3 positions; SpendingScript TAG 1 + OutputReference TAG 0 + opaque datum FILLER); V3 field ordinals (validity_range = 7, signatories = 8) consistent with banner claims.

## 9. What I did NOT check

- No build, no `dune`, no `make`, no test suite (ask law). The parse ran through the pre-existing `_build/install/default/bin/cabol`; I did not verify that this binary is current against HEAD sources — its output matches the controller's recorded gate diagnostic byte-for-byte at position/content level, which is the evidence the gate needs.
- No compilation to UPLC or semantic execution of the artifact (impossible on the pre-lock route; out of A5/A6 scope).
- Sibling-language artifacts (.abas/.clog/.karda/.pascard) of this unit — outside this ask (cabol cell only); their LIMITATIONS sections were read only where they corroborate cabol-side claims (cardalog date note, adabasic net-relation granularity).
- The filled W1 work order for this lane is not in the repo; "lane id and date dictated by the work order" rests on the sibling lanes' controller-assembled notes and wave-wide header consistency, not on the work order itself.
- coverage.jsonl rows beyond CU-031 (plus the lane-id census) and review-log.jsonl / units.jsonl / catalogue-map.jsonl / campaign.lock.json were not audited; no ledger was written (law — my only writes are this REVIEW.md and its SHA256SUMS).
- Upstream vodka beyond the three fetched helper files (e.g. `quantity_of`, `flatten` internals) — the affected legs are recorded gaps whose inexpressibility does not depend on those internals.

## 10. Verdict

**ACCEPT.** Zero findings in all six rubric classes; six non-blocking observations recorded for the controller (O-1..O-6), all either wave-wide reconciliation items already queued in STATUS.md or wording/citation nits with no artifact impact. **a6_confirmed: true** — every locked-surface form is authority-sanctioned (§2) and the pre-lock route rejection at :111:36 is reproduced by me and logged in VERIFICATION.md (§6). Recommended coverage state: `accepted-pending-route`. Reviewer token in the artifact correctly remains `queued`; filling it is the controller's per A11/A12.
