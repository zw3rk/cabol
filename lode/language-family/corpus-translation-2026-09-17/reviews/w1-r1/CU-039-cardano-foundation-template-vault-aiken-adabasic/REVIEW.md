# VERDICT: ACCEPT — CU-039-cardano-foundation-template-vault-aiken × adabasic (W1 review round 1; record as **accepted-pending-route**, a6_confirmed = true)

Zero blocking findings in all six scored classes. Two advisory observations (O-1, O-2), both
controller-owned; O-1 is the wave-systemic header lane-token/date reconciliation already parked
at the integration gate by pilot-t17 S-9, on which two sibling W1 reviews diverged (CU-021 O-1
observation vs CU-037 F-3 blocking) — my disposition and reasons are in §7. Neither observation
imposes a change the revise lane could lawfully make on this artifact alone.

- Campaign: corpus idiomatic translation (plan `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`), wave **W1**, review **round 1** (T-14/T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes; verdict law §2; surface-baseline caveat §5).
- **Reviewer identity:** model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning **xhigh**; mandate identity date **2026-09-22**; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: `git log --oneline -1 2c2700dcc…` → `2c2700dcc review(stage0): accept finite R4 exit correction`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; HEAD at review `6697c680e`, the W1 authoring commit). Reviewer is a senior-reviewer spawn, never the author lane (plan I-6, L-5). Revise-round budget: **round 1 of ≤2** — `grep -c "CU-039" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → `0` (C16); no prior dossier for this cell existed (`reviews/w1-r1/CU-039-…-adabasic/` was empty when created this session, C21).
- **Bias control (plan §9):** the translator's self-report is not in the repo and was **not** requested, read, or reconstructed. `SOURCE.md` and `LIMITATIONS.md` were treated as controller-assembled claims derived from that self-report: every testable claim was audited against the artifact bytes, the corpus source, the corpus pins/drivers, the ledgers, the style authorities and the route (§5), and **none was credited as proof**.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.abas` — 88 lines, 4227 bytes, sha256 `19af86bb428f01dd1b0fafc4972eaa61a4d11a409f568aea3576c4e10517b89d` — **verified with my own `shasum -a 256` (C1); equals the hash the ask names**, the artifact's own header is not the source of this value. Read in full.
- Corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/onchain/aiken/validators/vault.ak` — 104 lines, sha256 `7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba` — **verified with my own `shasum -a 256` (C1); equals the expected pin** in the ask, artifact header `:6`, `SOURCE.md:9`, and `units.jsonl` `source_sha256` (C16). Read in full. Never executed.
- Locked exemplar: `test/family/locked_fc01/family_vesting_claim.abas` — sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — **my hash (C2) = the style-guide pin (`sections/adabasic.md:9`) = `campaign.lock.json` `locked_fixture_digests.family_vesting_claim.abas`** ⇒ the sanction source I judged against is the pinned, unmodified fixture.

---

## 1. Checks run (all executed this session from `/Users/angerman/Projects/zw3rk/cabol`)

| # | Command / action | Result |
|---|---|---|
| C1 | `shasum -a 256 <artifact> <corpus vault.ak>` | `19af86bb…` and `7b3968ac…` — both match the ask's stated hashes |
| C2 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` + full read + `campaign.lock.json` digest read (python json) | `964b9604…` = style-guide pin = campaign-lock digest |
| C3 | `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.abas` | **exit 1**; stderr, full and untruncated: `examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.abas:45:1: [ABAS-E2101] TARGET requires a dotted target name` — **byte-identical to `VERIFICATION.md:14`, to the diagnostic the ask states, and to the coverage-ledger row** |
| C4 | `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` | exit 1; `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` — the **same code at the fixture's own `TARGET PlutusV3`**: the artifact's rejection is caused by the ABA-03-mandated locked spelling, not by an artifact-specific defect |
| C5 | `_build/install/default/bin/adabasic parse examples/family/contracts/FC00-always-accept/adabasic/port.abas` | **exit 0** (`contract: FamilyAlwaysAccept / target: Cardano.PlutusV3 / validators: 1`) — the route speaks the **pre-lock dotted** TARGET at base, exactly as the ask and HARNESS.md "Surface-baseline caveat" describe |
| C6 | Route staleness: `git log --oneline 2c2700dcc..HEAD -- src/adabasic` → **empty** (0 commits); `git log -1 -- src/adabasic` → `a9e0cadcf 2026-09-13`; `ls -la _build/default/src/adabasic/adabasic_main.exe` → mtime `Sep 14 08:45` | route unchanged since the baseline pin; binary post-dates its sources ⇒ **not stale**. No build was run (prohibited by the ask) |
| C7 | `git log --oneline -1 2c2700dcc…`; `git merge-base --is-ancestor 2c2700dcc… HEAD` | `review(stage0): accept finite R4 exit correction`; ancestor → true |
| C8 | Full reads: source `vault.ak` (104 lines), artifact (88 lines), fixture (15 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` | — |
| C9 | Byte hygiene (python byte scan + `file`/`wc`): | `ASCII text`; 88 lines / 4227 bytes; non-ASCII **0**; tabs **0**; CRLF **0**; ends `\n`; indent units exactly `{4, 8, 12}`; trailing-whitespace lines **none**; max line length **81** at `:6` (the `source-sha256` header key) |
| C10 | Token/operator census of the executable body (`sed -n '44,88p'`, comment lines excluded): `grep -oE "\b[A-Z][A-Za-z_]*\b" \| sort \| uniq -c` and `grep -oE "[<>=+*/-]+"` | keywords = {`CONTRACT TARGET USES VALIDATOR SPENDING CONTEXT DIM AS SELECT CASE REDEEMER ELSE END REJECT`}; identifiers = {`FamilyVault Vault Ctx VaultState WithdrawDatum Withdraw Finalize Cancel Datum`} (+ `PlutusV3`, `WithdrawDatumV1` contain digits and fall out of the letter-only regex; both read directly at `:45,:46`); operators in code lines = **`=` only** (the DIM initialization); **no `ACCEPT`, no `REQUIRE`, no comparison, no arithmetic** — consistent with the recorded reject-all posture |
| C11 | Pre-lock / foreign-leakage scan: `grep -n "TRANSACTION_\|Cardano\.PlutusV3\|CONST \|AS RECORD\|AS CONSTR\|MATCH\|WHEN \|FOR EACH\|NEXT\|SUM \|WHILE\|SHA2_256_EQ\|\*> \|IMPORT \|FUNCTION \|PARAMETER\|LET \|GOTO\|REM \|WITH "` on the artifact | **zero matches** (grep exit 1) |
| C12 | Arithmetic-attestation grep (tests LIMITATIONS:19's "grep over all sibling .abas artifacts found none"): `+` in the fixture (exit 1 — none), in `examples/family/contracts/FC0*/adabasic/*.abas`, and in every `examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` | every `+` hit in any `.abas` (CU-039:70-71, CU-040:105, CU-089:80, CU-164:86, CU-208:35) is **inside an apostrophe comment**; no statement-position `+` exists in the fixture, the LD-A4 supplemental examples, or any of the 34 artifacts ⇒ **integer addition is unattested on the locked adabasic surface — claim TRUE** |
| C13 | Style authorities read in full: `sections/adabasic.md` (ABA-01…ABA-20 + v1.1 ABA-21…ABA-24), the locked fixture, Phase 8 authority LD-A3/LD-A4/FAM-1/FAM-2 (text extracted from `PHASE8-DESIGN-ACTIONS.html` this session), `examples/family/contracts/FC05-vault-claim-cancel/adabasic/{port,claim}.abas` (tier-3, confirmed pre-lock: dotted TARGET, `TYPE … AS CONSTR/RECORD`, `MATCH/WHEN`, `TRANSACTION_*`, `FOR EACH … NEXT`, `PARAMETER` — **none used by the artifact**) | quoted in §3 |
| C14 | Pilot precedent reads: CU-005 `.abas` (header + Settle arm — the rung-(a) weakened-partial precedent LIMITATIONS:19 cites), CU-017 `.abas` (the ABA-22 reject-all DO ladder), CU-041 `.abas` (the ABA-21 F-2 `>` re-spell) | all three match the way LIMITATIONS:15,19 characterizes them (§5) |
| C15 | LIMITATIONS citation audit in the corpus (read-only, never executed): `vault/onchain/aiken/aiken.lock:10-11`; `vault/offchain/pycardano/vault.py:392,430-431`; `vault/offchain/meshjs/vault.ts:197` | `:10 name = "sidan-lab/vodka"`, `:11 version = "0.1.23"` ✓; `:392 "lock_time must be < validity_start in ms …"` ✓, `:430-431 "The validator's check is valid_after(range, lock_time + waitTime), i.e. validity_start must be strictly greater than that boundary"` ✓; `:197 "FINALIZE requires valid_after (lockTime + wait) — invalidBefore must be strictly past it"` ✓ — **every cited line says exactly what LIMITATIONS:15 claims** |
| C16 | Ledgers, **read-only** (never written): `coverage.jsonl` CU-039 adabasic row; `units.jsonl` CC-0039 row; `grep -c "CU-039" review-log.jsonl` | coverage: `artifact_sha256 19af86bb…` (= my hash), `parse_exit 1`, `parse_state parse-rejected-route-prelock`, `diagnostic` byte-identical to C3, `baseline_pin 2c2700dcc…`, `gate_verdict OK`, `lane w1-cu-039-adabasic`, `date 2026-09-23`, `review "queued (W1 round 1)"`, `state mechanical-gate-passed`; units: `license MIT`, `category Wallet / custody`, `wave W1`, provenance fields all = header; review-log → **0** |
| C17 | Work-order mandate read: `.zcode/workflow-drafts/w1-authoring.dwf.ts` | `:10 const DATE = "2026-09-22"`; `:106 const laneId = "w1-" + u.contract_id.toLowerCase() + "-" + lang`; `HEADER_TOKENS` = the twelve lowercase keys in the artifact's exact order; the lane was told to write these values **verbatim** and to run **no** parsers/compilers ⇒ the header lane token, the header date, and LIMITATIONS:17's "route not run" are all work-order-mandated facts, not lane choices |
| C18 | Wave censuses: `grep -h "^' lane:\|^' date:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas \| sort \| uniq -c` | **34/34** `.abas` carry `date: 2026-09-22`; every W1 header carries `w1-cc-NNNN-adabasic`; pilots carry `pilot-cc-NNNN-adabasic` ⇒ the CU-039 mismatch is uniform and wave-systemic |
| C19 | Prior adjudications read: `pilot-t17/REVIEW.md:424-427` (S-9); sibling W1 dossiers `CU-021-…-adabasic/REVIEW.md` (O-1 disposition: observation, ACCEPT) and `CU-037-…-adabasic/REVIEW.md` (F-3 disposition: blocking, REVISE) | S-9: lane-id scheme mismatch "verified as real, **keep it at the integration gate**"; the two siblings diverge — see §7 O-1 |
| C20 | `USES`-module parity: `grep -rln "WithdrawDatumV1"` over `*.ml/*.mli/*.json/*.abas` (excl. `.git`, `_build`, corpus-idiomatic) → **none**; same grep for `VestingDatumV1` → only the fixture and `phase8-action-ledger.json`; `WithdrawDatumV1` also used by sibling CU-040's `.abas` | the artifact's module has **exactly the same unresolved-at-base status as the fixture's own** `USES VestingDatumV1` — fixture-convention import, not an A7 pseudo-import (the CU-021 C15 / CU-022 rulings apply) |
| C21 | `ls -la reviews/w1-r1/CU-039-…-adabasic/` at session start | empty (created by me with `mkdir -p`) ⇒ no prior review artifact for this cell |
| C22 | `shasum -a 256` over artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, fixture, corpus source → written to `SHA256SUMS` in this dossier | hashes recorded; artifact/source/fixture hashes equal C1/C2 |

Checks **not** run: `dune build` / `make` (prohibited by the ask — binary freshness judged from C6 instead); any corpus code execution (prohibited; read + hash only); any write to a ledger, `src/`, `test/`, `examples/`, or any migration dossier (my only writes are this REVIEW.md and SHA256SUMS in my dossier).

---

## 2. Class 1 — Fidelity (blocking): **PASS**

Purpose: the source is a single-purpose spending validator (`validator vault … spend(...)`,
`vault.ak:30-31`, with `else(_) fail` at `:101-103`); the artifact is `SPENDING CONTEXT Ctx`
(`:49`). **Purpose preserved, not swapped** (A9). No policy-bearing literal exists in the source
beyond the parameter/datum names — all traced below. Nothing is silently simplified: every
inexpressible leg is (i) named in the arm's own comment as the owed source policy and (ii)
recorded in LIMITATIONS with the source line span.

Leg-by-leg trace (source line refs verified against my own full read of `vault.ak`):

| Source element | vault.ak | Artifact treatment | Record |
|---|---|---|---|
| Params `owner: VerificationKeyHash`, `waitTime: Int`; "cool-down baked into its address" | :17-18, :30 | Relocated to decoded-datum fields `Owner`/`WaitTime` beside `LockTime`; instance/trust-model change disclosed | header `:16-17,36-38`; LIMITATIONS:13 (ABA-24(3) default; no sanctioned CONST alternative exists — ABA-16/FAM-2) |
| `datum: Option<WithdrawDatum>`; WITHDRAW/CANCEL never read it, FINALIZE `expect Some` | :32, :75 | `DIM VaultState AS WithdrawDatum = Ctx.Datum` requires a present, well-formed datum ⇒ datum-less WITHDRAW/CANCEL state unreachable — **fail-closed tightening, recorded** | `:50-52`, header `:39-42`; LIMITATIONS:14 |
| WITHDRAW `find_input(inputs, utxo)` resolution | :46 | Comment: "Resolving the spent input is the Spending boundary itself" — accurate: LD-A3 makes `SPENDING CONTEXT` require the Spending ScriptInfo constructor | `:56-58` |
| WITHDRAW lovelace conservation (outputs back to script address == spent lovelace) | :47-51, :66 | Inexpressible (no output/address/value access — ABA-08/ABA-20) ⇒ `REJECT "withdraw cannot be verified"`; owed policy spelled in comment | `:58-66`; LIMITATIONS:10 |
| WITHDRAW per-continuing-output inline-datum `lock_time`-in-the-past stamp check (anti-clock-rollback) | :52-64 | Inexpressible (no iteration — ABA-13; no output datum access) ⇒ same REJECT; comment states the check and its **strict** boundary "(vodka valid_after, strict at the aiken.lock 0.1.23 pin)" — pin and strictness verified (C15, ABA-21) | `:59-65`; LIMITATIONS:10,15 |
| `key_signed(extra_signatories, owner)` (all three arms) | :67, :77, :95 | Documented as the `VaultState.Owner IN Ctx.Signers` mapping (ABA-15 spelling); appears in **no** REQUIRE because no arm accepts — honestly stated | `:64-65, :68`; LIMITATIONS:16 |
| FINALIZE `valid_after(validity_range, waitTime + lock_time)` | :78 | The sum has no locked-surface spelling (verified unattested, C12) ⇒ `REJECT "finalize cannot be verified"`; comment states the owed full cool-down and why lock_time-alone would defeat it | `:67-75`; LIMITATIONS:11 |
| CANCEL conservation + owner signature | :85-97 | Inexpressible ⇒ `REJECT "cancel cannot be verified"`; owed policy in comment | `:76-81`; LIMITATIONS:12 |
| Catch-all `else(_) fail` | :101-103 | `CASE ELSE REJECT "unsupported redeemer"` + comment noting non-spend purposes reject at the `SPENDING` purpose constraint (LD-A3: "A wrong purpose rejects at SPENDING CONTEXT") | `:82-85` |

Posture: ABA-22's reject-all permission applies squarely — **every** arm of the whole policy has
an inexpressible leg (WITHDRAW/CANCEL: output scanning; FINALIZE: the cool-down sum), and the
artifact follows the CU-017 DO ladder verbatim in shape (one `REJECT "… cannot be verified"` per
leg + `CASE ELSE`). LIMITATIONS:9 states the required net acceptance relation and it is accurate:
the artifact accepts nothing, so it rejects every transaction the source accepts ⇒ **strictly
stronger** (my C10 census confirms zero ACCEPT/REQUIRE paths). The rung-(b)-over-(a) choice for
FINALIZE is the correct ladder rung, not a cop-out: unlike CU-005's Settle (whose retained
`valid_after(expiration)` leg was faithful as-spelled), a FINALIZE spelled at `LockTime` alone
would move the boundary and authorize collection **during** the wait window — the exact
transition the inexpressible leg gates; rung (a) requires a *faithful* expressible subset, and
without `+` none exists. Rung (c) fail-open is unavailable (the source leg is a real gate, not a
no-op accept). The lane disclosed the alternative reading (LIMITATIONS:19) — I rule against it:
LD-A3's "policy uses typed BASIC expressions" is a design sentence, not an attestation; the
evidence tiers sanction forms from fixture + Phase 8 supplemental examples only, and neither
attests `+` (C12; even boolean `AND`/`OR` is listed unattested in ABA-20's table).

## 3. Class 2 — Surface legality (blocking): **PASS** (A3 judged by sanction, not by route acceptance)

Every form, with its sanction:

| Artifact | Form | Sanction |
|---|---|---|
| `:44` | `CONTRACT FamilyVault` | ABA-01/ABA-17 (`Family<Phrase>` PascalCase; cf. CU-005 `FamilyAuction`, CU-017 `FamilyEscrowSwap`); fixture `:1` |
| `:45` | `TARGET PlutusV3` | ABA-03; fixture `:2`; LD-A3 checked-meaning table. The dotted pre-lock spelling is an explicit DON'T |
| `:46` | `USES WithdrawDatumV1` | ABA-03 (one module name, no list); fixture `:3` `USES VestingDatumV1`; `<Type>V1` convention confirmed on accepted pilots (CU-005 `AuctionDatumV1`, CU-017 `EscrowDatumV1`, CU-041 `VestingDatumV1`) and W1 siblings (CU-021 ruling). Module unresolved at base **on exact parity with the fixture's own module** (C20) ⇒ fixture-convention import, not an A7 pseudo-import; registry-side fields disclosed (LIMITATIONS:19) |
| `:48` | `VALIDATOR Vault` | ABA-04; fixture `:5` (`VALIDATOR Claim`); LD-A3 "The name has no effect on its purpose or ABI" |
| `:49` | `SPENDING CONTEXT Ctx` | ABA-04; fixture `:6`; LD-A3 purpose constraint. No `WITH` nesting, no pre-lock boundary |
| `:52` | `DIM VaultState AS WithdrawDatum = Ctx.Datum` | ABA-07; fixture `:7` letter-for-letter in shape; LD-A3 DIM semantics (missing/malformed datum rejects here) — the artifact's comment `:50-51` states exactly this |
| `:54` | `SELECT CASE REDEEMER` | ABA-12; LD-A4 supplemental example; bare `REDEEMER`, no binding/type declaration (the only sanctioned shape per ABA-20 row 2) |
| `:55,67,76` | `CASE Withdraw` / `CASE Finalize` / `CASE Cancel` | ABA-12; LD-A4 `CASE Claim`/`CASE Refund`; PascalCase-normalized from screaming-case source constructors — CU-005 accepted precedent (`CASE Withdraw` for the auction's `WITHDRAW`) |
| `:66,75,81,85` | `REJECT "…"` quoted message | ABA-06; LD-A4 `REJECT "refund is unavailable"` / `"unsupported redeemer"` |
| `:82` | `CASE ELSE` | ABA-12; LD-A4 "keeps an explicit CASE ELSE when totality requires it" — mirrors the source's total `when … is` + `else` |
| `:86-88` | `END SELECT` / `END VALIDATOR` / `END CONTRACT` | ABA-01/12; fixture `:14-15` |
| `:1-42`, inline | apostrophe comments only | ABA-02/ABA-18; LD-A3 ("comments start with apostrophe or REM; the CABOL `*>` marker is rejected"). Aiken quotations inside comments (`find_input(inputs, utxo)`, `valid_after(validity_range, waitTime + lock_time)`, `Option<WithdrawDatum>`) are rationale citations of the source, not executable foreign syntax — the same practice the accepted pilots use (CU-005 `:42` "Aiken: valid_after(validity_range, expiration)", CU-041 `:21`) and ABA-22's "owed policy documented in comments" pattern |

Negative census: C10 (operators in code = `=` only), C11 (zero pre-lock/foreign tokens: no
`TRANSACTION_*`, no `MATCH/WHEN`, no `FOR EACH/NEXT/SUM/WHILE`, no `CONST`, no in-file `TYPE`,
no `WITH`, no `IMPORT`, no `FUNCTION/PARAMETER/LET`, no `*>`, no `REM`, no C-style or Pascal
comment forms). **No invented syntax; no cross-language leakage; one surface throughout
(ABA-19).** The route's rejection (C3) is the sanctioned-spelling evidence C4/C5 characterize,
not a defect: the fixture itself fails identically at its own `TARGET PlutusV3`.

## 4. Class 3 — Idiomaticity (quality): **PASS**

Reads as the canonical reject-all exemplar: same skeleton, indentation {4,8,12}, comment
density and message idiom as CU-017 (the ABA-22 DO), fixture-conformant naming shapes
(`FamilyVault`/`Vault`/`Ctx`/`VaultState` PascalCase; `VaultState` follows CU-005's
`AuctionState`), one statement per line, apostrophe rationale comments citing the owed source
policy per arm (ABA-10's "rationale comment when intent is not obvious" applied to REJECT arms
exactly as CU-017/CU-005 do). Header metadata block in the campaign's established lowercase
twelve-key convention (identical to accepted pilots CU-005/017/041 and all 34 W1 `.abas`).
No non-idiomatic-but-legal constructs found; nothing to rewrite.

## 5. Class 4 — Honesty (blocking): **PASS**

Every testable claim in the controller-assembled companions, audited (none credited as proof):

| Claim | Where | Verdict |
|---|---|---|
| "all three arms fail closed; the artifact accepts nothing, so it is strictly stronger than the source" | LIMITATIONS:9 | **TRUE** — C10: four REJECTs, zero ACCEPT/REQUIRE; a strictly-smaller acceptance set |
| WITHDRAW gap at vault.ak:45-69 (no output/address/value access, no iteration); FINALIZE at :74-80 (integer addition unattested); CANCEL at :85-97 | LIMITATIONS:10-12 | **TRUE** — line spans exact (my source read); ABA-08/13/20 gaps; addition unattested verified by my own grep (C12) |
| Parameter relocation is an instance/trust-model change; datum fields Owner/WaitTime registry-side | LIMITATIONS:13,19 | **TRUE** — artifact `:36-38` discloses; no TYPE/field declaration in-artifact (C10/C11) |
| Option-datum tightening vs the source's datum-less WITHDRAW/CANCEL state | LIMITATIONS:14 | **TRUE** — source `:32,45-69,85-97` never require a datum on those arms; DIM `:52` does |
| ABA-21 strict mapping recorded-but-unexercised; grounded in aiken.lock:10-11, pycardano/vault.py:392, meshjs/vault.ts:197 | LIMITATIONS:15 | **TRUE** — all three citations byte-exact (C15); strictness is also the ABA-21 pinned ground rule; no REQUIRE exists to exercise it (C10) |
| key_signed mapping documented but in no REQUIRE | LIMITATIONS:16 | **TRUE** — mapping appears at `:64-65,68` comments only |
| "Verification route not run [by the lane] … accepted-pending-route pending controller verification" | LIMITATIONS:17 | **TRUE and coherent** — the W1 work order forbade parsers (C17); the controller's mechanical gate ran afterwards and is recorded in VERIFICATION.md/coverage (C3/C16); VERIFICATION.md's own header reserves accepted-pending-route to senior review — which this document now exercises |
| "CU-005's accepted Settle kept a weakened partial, so precedent cuts both ways" | LIMITATIONS:19 | **TRUE** — CU-005 `:39-51` Settle arm keeps `ValidityStart > Expiration` + seller signature and ACCEPTs (C14); the lane fairly flagged the judgment call instead of hiding it |
| "grep over all sibling .abas artifacts found none [+]" | LIMITATIONS:19 | **TRUE** — independently reproduced (C12) |
| SOURCE.md provenance set (row CC-0039, repo, pin, path, sha256, MIT, base commit) and "Purpose (source): spending", "Provenance verified by lane: yes" | SOURCE.md:3-11,20-21 | **TRUE** — all values match units.jsonl and my own hashes (C1/C16); the lane could lawfully hash (work order mandated shasum verification, C17) while parsers were forbidden |
| VERIFICATION.md adabasic: command, exit 1, state `parse-rejected-route-prelock`, diagnostic | VERIFICATION.md:11-14 | **REPRODUCED byte-identically** (C3); state label matches the coverage row (C16) |

No overstated fidelity claim, no missing limitation I could find (the artifact's own comment
block and LIMITATIONS cover every deviation I traced in §2), no fake verification data. The two
"lane uncertainties" paragraphs are candid disclosures, not claims. **No honesty finding.**

## 6. Class 5 — License/provenance (blocking): **PASS with controller-side observation O-1**; Class 6 — Parse evidence (blocking): **PASS**

**A1 header audit (`:1-12`, twelve lowercase keys in the work-order-mandated order, C17):**
`unit-id` = units.jsonl `unit_id` ✓; `corpus-row CC-0039` = `contract_id` ✓; `source-repo`
`cardano-foundation/cardano-templates` ✓; `source-commit cbc86fc5d5a25daece94666a9e6f1c48368c1c72`
✓ (pins the directory I hashed); `source-path vault/onchain/aiken/validators/vault.ak` ✓;
`source-sha256 7b3968ac…` ✓ (= my C1); `license MIT` ✓ (= units.jsonl; **A8 clean** — no
GPL/AGPL, no user-decision needed); `purpose spending` ✓ (= the source's actual purpose, A9);
`base-commit 2c2700dcc…` ✓ (= campaign pin, C7); `date 2026-09-22` — work-order-mandated verbatim
(C17/C18), disagrees with SOURCE.md/coverage `2026-09-23` → **O-1**; `lane w1-cc-0039-adabasic` —
work-order-mandated verbatim (C17), coverage.jsonl records `w1-cu-039-adabasic` → **O-1**;
`reviewer: queued` ✓ **correct for a round-1 artifact** (ABA-24(1): filled only by the controller
after ACCEPT; review-log has zero CU-039 entries, C16; the ask's queued-plus-reviewer-id form
applies only to cells already through an earlier round — this one has none, C21). SOURCE.md
carries the same provenance set with matching values; the artifact header comment block
(`:14-42`) adds accurate lifecycle and gap disclosure.

**Class 6:** VERIFICATION.md records the command, exit 1, the mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — all required data present; I
**reproduced it myself** (C3): same binary path, exit **1**, diagnostic **byte-identical**
(`…abas:45:1: [ABAS-E2101] TARGET requires a dotted target name`). The failure is logged, not
hidden; control parses C4/C5 prove it is the locked-spelling/pre-lock-route collision the ask
describes, and C6 proves the route is the unmodified baseline-pin route.

**A6 determination — confirmed (`a6_confirmed = true`):** (a) every locked-surface form the
artifact uses is fixture/Phase-8/style-guide-sanctioned (§3 table — the rejected form itself,
`TARGET PlutusV3`, is the ABA-03-mandated spelling the fixture uses at its own `:2`, and the
route rejects the fixture identically, C4); (b) the parse failure is reproduced by me (C3) and
logged in VERIFICATION.md:11-14 with matching exit code and diagnostic. Per rubric §5 the
artifact qualifies for **accepted-pending-route**; per the same §5 I explicitly do **not** demand
any weakening to satisfy the pre-lock route.

## 7. Observations (advisory — no change to this artifact, no revise round burned)

- **O-1 (class-5-adjacent, controller-owned, wave-systemic — lane token and translation date).**
  Header `:11 lane: w1-cc-0039-adabasic` vs coverage.jsonl `w1-cu-039-adabasic` for this same
  artifact; header `:10 date: 2026-09-22` vs SOURCE.md:12 / VERIFICATION.md:3 / coverage
  `2026-09-23`. Facts I verified myself: both values were **mandated verbatim by the W1 work
  order** (`.zcode/workflow-drafts/w1-authoring.dwf.ts:10,:106`, C17); the mismatch is uniform
  (34/34 `.abas` headers, C18); ABA-24(2) (v1.1, committed `e7d9a30f7` **before** W1 authoring)
  requires unit-based lane ids "matching coverage.jsonl"; pilot-t17 **S-9** already adjudicated
  this exact mismatch class — "verified as real, **keep it at the integration gate**" (C19); and
  two sibling W1 reviews diverged: CU-021-…-adabasic dispositioned it as observation O-1 under an
  ACCEPT, CU-037-…-adabasic as blocking F-3 under a REVISE with correction `w1-cu-037-adabasic`.
  **My disposition: observation, not REVISE**, for CU-021's reasons, which I independently confirm:
  (i) the whole-pilot review — the broadest-scope authority that has ruled on this question —
  parked it at the integration gate, and its §9 states no accepted per-artifact verdict is
  overturned; (ii) the collision is between two controller artifacts (style-guide v1.1 vs the
  controller's own W1 work-order generator), the lane was forbidden to write anything but the
  artifact and told to emit the token verbatim, so the defect is not the artifact's; (iii) 24
  adabasic cells (120 artifacts) share one token computation — per-artifact revise rounds would
  spend the ≤2-round budget (L-5) executing a controller decision, and ABA-24(2)'s literal
  `wave-<unit-slug>` form is not what the ledger carries either (`w1-cu-039-adabasic`), so the
  canonical target needs a controller ruling regardless. **Action for the controller at the W1
  integration gate:** rule once, wave-wide — either reconcile all headers to the ledger (for this
  artifact the exact correction would be `:11` → `' lane: w1-cu-039-adabasic`, and a date ruling)
  in one batch, or normalize ledger + amend ABA-24(2) — and reconcile the CU-037-vs-CU-021
  verdict divergence on the same facts. Nothing in this observation waives the mismatch: it is
  documented here with the correction spelled out so either reading can be executed without
  re-review of substance.
- **O-2 (controller-side capability record — datum-module obligation).** `USES WithdrawDatumV1`
  (`:46`) with relocated fields `Owner`/`WaitTime` beside `LockTime` (LIMITATIONS:13,19) is an
  interface obligation for the product datum-module library: nothing resolves it at base (C20) —
  **on exact parity with the fixture's own `VestingDatumV1`**, which is equally unauthored at
  base. Record it with the campaign's other datum-module obligations (the CU-030-karda O-1
  pattern lists `EscrowDatumV1` etc.); sibling CU-040 shares this same module name, so one
  registry entry (fields `Owner: PaymentKeyHash`, `WaitTime: PosixTime`, `LockTime: PosixTime`
  per the two lanes' disclosures — controller to reconcile field order/type at authoring of the
  library) serves both units.
- **O-3 (unit-level coherence note, controller reconciliation already queued by the lanes).**
  The karda sibling (LIMITATIONS:60) reports it *accepts* a fully-spelled FINALIZE (its surface
  attests the cool-down sum) while this adabasic artifact rejects everything — the same unit thus
  carries different postures at different expressibility rungs. Both lanes disclosed the
  divergence and asked the controller to reconcile per unit; both postures are individually
  correct under their surfaces (ABA-22 ladder). No action on this artifact; flagged so the
  unit-level record states one coherent story.

## 8. What I did NOT check

- **No build** (`dune build`/`make` prohibited by the ask): the parse binary's freshness is
  inferred (C6: route sources unchanged base→HEAD; binary mtime post-dates its last source
  commit), not proven by a rebuild.
- **No corpus code execution** (prohibited): the source, its drivers, and its lockfile were read
  and hashed only.
- **No independent fetch of the vodka 0.1.23 library source**: the strict `valid_after` reading
  rests on ABA-21's pinned ground rule plus the corpus's own aiken.lock and off-chain drivers
  (C15) — sufficient here because no arm accepts and no REQUIRE spells the mapping
  (comment-accuracy only).
- **No semantic/lowering verification** of the locked forms: the route cannot compile them at
  base (that is the A6 situation itself); legality was judged by sanction (§3), per the ask's
  explicit instruction that route behavior is not the legality test.
- **The other four language artifacts of CU-039** (cabol/cardalog/karda/pascard): outside this
  review's scope (one artifact per reviewer); consulted only where LIMITATIONS cross-references
  them for coherence checks (O-3).
- **Ledger writes / STATUS.md:** untouched, as are `src/`, `test/`, `examples/`, and all
  migration dossiers; ledgers were read read-only (C16). The translator's self-report was never
  sought (bias control).

## 9. Verdict

**ACCEPT** — zero blocking findings in classes 1-6. Record as **accepted-pending-route**
(a6_confirmed = true; route rejection reproduced and logged per rubric §5). Round 1 of ≤2
consumed. O-1/O-2/O-3 are controller-owned integration-gate items and impose no artifact change.

*Reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh,
2026-09-22 mandate identity; senior-reviewer spawn, never the author lane (plan I-6, L-5).*
