# REVIEW — CU-148-plutus-apps-use-case-pubkey × cabol

**VERDICT: ACCEPT** (recordable as `accepted-pending-route`: a6_confirmed = true and the pre-lock route rejects the locked forms; rubric §5).

- Campaign: corpus-idiomatic translation 2026-09-17, pilot review round 1 (plan T-14)
- Reviewer identity: model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; date 2026-09-22; reviewer ≠ author (authoring lane `pilot-cc-0148-cabol`)
- Campaign base commit / surface-baseline pin: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist: `git cat-file -t` → `commit`, "review(stage0): accept finite R4 exit correction", 2026-09-18)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.cabol`
  - sha256 `2bcbcfd3a79d0aba6b5e98480935eabc88e8c62494e0ded1eebbd6e8e8900621` — **verified myself** (`shasum -a 256`), matches the review ask
  - git-clean, committed at `be17e1b92` (pilot authoring T-12/T-13)
- Source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PubKey.hs`
  - sha256 `c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188` — **verified myself**, matches SOURCE.md, artifact header, and the ask
  - read **in full** (133 lines); never executed
- Bias control: the translator's self-report was not requested and not reconstructed. SOURCE.md / LIMITATIONS.md were treated as claims under audit only; none credited as proof.

## A6 determination (rubric §5)

**a6_confirmed = true.**

(a) **Every locked-surface form in the artifact is authority-sanctioned** — see class 2 below for the form-by-form table against LOCK / Phase 8 LD-C3 / cabol.md rule ids.
(b) **The parse failure is reproduced by me and logged in VERIFICATION.md.** My run:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.cabol
examples/.../CU-148-plutus-apps-use-case-pubkey.cabol:37:36: examples/.../CU-148-plutus-apps-use-case-pubkey.cabol:37:36: Syntax error
  37 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
EXIT=1
```

VERIFICATION.md (cabol section) logs exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic at `…cabol:37:36: …`. I compared programmatically: **the logged diagnostic is a byte-exact 200-character prefix of my reproduced first line** (`repro.startswith(logged) == True`; len 200 vs 268). Position 37:36 is the `TAG 0` number on the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the identical rejection LOCK itself receives (`Error: Unknown keyword '0'` at 10:36; cabol.md §"Surface-baseline caveat", and my reproduction shows the same error class). Per the A6 law this rejection is evidence, not a defect; the artifact must not be weakened to satisfy the pre-lock route.

## Class 1 — Fidelity (blocking): PASS

The source's entire on-chain policy is one signature check:
`PubKey.hs:38-39` — `mkValidator pk' _ _ p = V2.txSignedBy (V2.scriptContextTxInfo p) (unPaymentPubKeyHash pk')`.

- Traceable in the artifact at lines 78-81: `IF PUBKEY-DATUM IS NOT OMITTED` → `VALIDATE SIGNATURE OF AUTHORIZED-PKH OF PUBKEY-DATUM USING TX-INFO OF SCRIPT-CONTEXT` → `ACCEPT`. One-for-one with `txSignedBy (scriptContextTxInfo p) pkh` (Phase 8 html:566 — `VALIDATE SIGNATURE` tests tx signatory membership; html:554 — `USAGE PAYMENT-KEY-HASH` checks the 28-byte identity role).
- Datum/redeemer are unit `()` and policy-free (`PubKey.hs:44-45`; both ignored by `mkValidator`). Artifact declares `02 REDEEMER USAGE DATA.` (line 57) unread; the datum becomes the pkh carrier (lines 63-66). Banner states this honestly (lines 24-25).
- **Parameter→datum relocation** (source fixes `PaymentPubKeyHash` as a validator parameter, `PubKey.hs:38, 47-52`; the locked surface has no parameterized-validator construct — LOCK contains no such form, CBL-25 "Parameterized subroutines" bullet is the closest gap entry): recorded in LIMITATIONS.md cabol entries 1-2 with correct citations. This is the same relocation LOCK's own lineage and sibling units use (CU-029/CU-032/CU-041/CU-112 precedents cited by the lanes; CU-041 cabol was ACCEPTED with a6 confirmed in an earlier round). The rubric judges the recording, and the recording is accurate and complete.
- **Added omitted-datum guard** (`IF … IS NOT OMITTED … ELSE REJECT`, lines 78-84) has no source counterpart — recorded as LIMITATIONS.md cabol entry 3 ("carrier necessity, not a strengthening of the signer check"). It is the locked-idiom mandatory form (LOCK:47-55; Phase 8 html:595 "FC01's ELSE branch rejects absence") and the `Maybe Datum` slot of `SpendingScript` makes it structurally required. The signer check itself is neither strengthened nor weakened: exactly one signature must be present, same key role.
- Off-chain PAB machinery untranslated and recorded (LIMITATIONS.md cabol entries 4-6). **I verified every line citation against the source I read:** `:76-82` (mustPayToTheScriptWithDatumInTx at 79, mkTxConstraints/adjustUnbalancedTx/submitUnbalancedTx at 81-82) ✓, `:84` (awaitTxConfirmed) ✓, `:85-87` (produced-output ref filtering) ✓, `:114` (unspentTxOutFromRef) ✓, `:54-64` (PubKeyError taxonomy + prisms) ✓, `:119-132` (awaitChainIndexSlot polling) ✓, `:47-52` (typedValidator/mkUntypedValidator wrap) ✓, `:38-39` ✓, `:44-45` ✓.
- **Purpose never swapped:** catalogue row CC-0148 `"Script purpose": "Spending"` (read from corpus `catalogue/tables/contract_catalogue.jsonl`); artifact header `* purpose: spending` (line 8) + `TAG 1` on `SPENDING-INFO` (line 59, the LD-C3 purpose declaration). ✓
- No silent simplification found; no policy-bearing literal exists in the source beyond the key-hash role (28 bytes, `PIC X(28)` ✓) and the 32-byte tx-id / integer index of the untouched `SPENDING-REF` (mirrors LOCK:36-37).

## Class 2 — Surface legality (blocking): PASS

Mechanical evidence: `diff` of artifact lines 36-66 against LOCK lines 9-43 shows **only** (i) blank-line removal, (ii) the datum rename `VESTING-DATUM→PUBKEY-DATUM` / `BENEFICIARY→AUTHORIZED-PKH` with matching alignment, (iii) the comment retitled `* Maybe PubKeyDatum = Nothing | Just (authorized pkh)`, (iv) the dropped `04 DEADLINE USAGE POSIX-TIME.` field (correct — the source has no time policy). No positional field renumbered or dropped from the 16-slot TxInfo (CBL-09 DON'T avoided).

Form-by-form sanction:

| Artifact form (lines) | Sanction |
|---|---|
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` (37-38) | LOCK:10-11; Phase 8 html:506-507; CBL-09 |
| `03 FILLER USAGE DATA. *> name` ×14 (39-56) | LOCK:12-18, 23-29; CBL-09/CBL-23 |
| `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (46) | LOCK:19; CBL-18 |
| `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (47-49) | LOCK:20-22; Phase 8 html:517-518, 561-571; CBL-09 |
| `02 REDEEMER USAGE DATA.` (57) | LOCK:31 |
| `02 SPENDING-INFO USAGE DATA TAG 1.` (59) | LOCK:34; Phase 8 html:530, 584 ("TAG 1 … is the one purpose declaration") |
| `03 SPENDING-REF USAGE DATA TAG 0.` + `04 TX-ID PIC X(32) USAGE BYTE-STRING.` + `04 TX-INDEX USAGE INTEGER.` (60-62) | LOCK:35-37; Phase 8 html:531, 546, 1221 (32-byte TxId) |
| `03 PUBKEY-DATUM USAGE DATA TAG 0 OPTIONAL.` (64) | LOCK:40; Phase 8 html:536, 548-549, 585-591 |
| `04 AUTHORIZED-PKH PIC X(28) USAGE PAYMENT-KEY-HASH.` (65-66) | LOCK:41-42; Phase 8 html:538, 554 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (68) | LOCK:45; CBL-06 |
| `IF PUBKEY-DATUM IS NOT OMITTED` (78) | LOCK:47; CBL-13; Phase 8 html:592-595 |
| `VALIDATE SIGNATURE OF … OF … USING TX-INFO OF SCRIPT-CONTEXT` (79-80) | LOCK:48-49; CBL-17/CBL-12 |
| `ACCEPT` (81) | LOCK:52; CBL-07 |
| `ELSE` / `REJECT BECAUSE "…"` / `END-IF.` (82-84) | LOCK:53-55; CBL-07 (reason literal present) |
| `END CONTRACT CU-148-PUBKEY.` (85) closing `CONTRACT-ID. CU-148-PUBKEY.` (14) | LOCK:56; CBL-01 |

- **No `SCRIPT-PURPOSE.`** — correct: CBL-04 as corrected (Qwen F-1a) and Phase 8 html:589 "`SCRIPT-PURPOSE` cannot accompany this linkage description"; purpose stated in the A1 banner instead (line 8).
- Four divisions, fixed order, one contract (CBL-01): IDENTIFICATION (13) → ENVIRONMENT/CONFIGURATION/`COMPILER-TARGET. CARDANO-UPLC-V3.` (31-33, CBL-05) → DATA/LINKAGE (34-35) → PROCEDURE (68) → END CONTRACT (85). ✓
- Fixed columns (CBL-02, LD-C1): `grep -c $'\t'` → 0 tabs; no division/paragraph/entry keyword at the left margin (all in Area A col 8 or deeper); every full-line comment has `*` in col 7; `*>` inline tails only on FILLER lines (LOCK:12-13 form). Verified mechanically.
- No invented syntax, no `COPY`/imports, no pseudo-imports, no embedded UPLC, no host-language code (A7/CBL-24): single self-contained file; Haskell identifiers (`V2.txSignedBy`, `mkValidator`, `SpendingScript`, `Maybe`) appear **only inside col-7 descriptive comments**, exactly as LOCK:9, 33, 39 and CU-041's banner do — documentation, not leakage. CBL-12 DON'T (host-language paths in code positions) not triggered.
- Route behavior not used as the legality test, per the ask: the exit-1 is the documented pre-lock rejection of the sanctioned `TAG` forms (A6), reproduced above.

## Class 3 — Idiomaticity (quality): PASS

The artifact reads as LOCK itself adapted to a single-key policy — the closest possible fit to the canonical locked example:

- `CONTRACT-ID. CU-148-PUBKEY.` — uppercase, hyphenated, unit-id-derived (CBL-20; precedent: CU-041's `CU-041-VESTING`, accepted round 2). `AUTHOR. "PILOT-CC-0148-CABOL".` / `DATE-WRITTEN. "2026-09-22".` quoted-literal form per CBL-03 (FC01:2-4).
- Paragraph `AUTHORIZE-SPEND.` — verb-shaped (CBL-20/CBL-06); no `MAIN.`/`RUN.`.
- Numbered policy-step comments `*    1. …` / `*    2. …` (71-76) — the FC04:49-70 / CBL-23 pattern, each step citing its source counterpart (`mkValidator: V2.txSignedBy over scriptContextTxInfo`).
- Distinct uppercase REJECT reason literal (CBL-07), matching LOCK's register ("SPENDING DATUM IS REQUIRED" → "AUTHORIZED PAYMENT-KEY HASH IS REQUIRED").
- Long-form banner (17-29) documenting source semantics and the parameter relocation — FC05:6-32 banner practice.
- Pre-IDENTIFICATION A1 field block (lines 1-12) matches the reviewed-and-accepted CU-041 cabol header convention byte-for-byte in structure (verified by `head -20` of CU-041), including `* reviewer: queued`.

No non-idiomatic-but-legal constructs to cite.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none credited a priori:

| Claim (source) | Test | Result |
|---|---|---|
| Source sha256 `c16a63c3…f08188` (SOURCE.md:9, header line 6) | `shasum -a 256` on the local corpus file | ✓ match |
| Artifact sha256 (ask) | `shasum -a 256` | ✓ match |
| All `PubKey.hs:NN` line citations (LIMITATIONS.md cabol entries 1-6) | checked one-by-one against the full source read | ✓ all accurate (list in class 1) |
| Purpose `spending` inferred from typed-validator shape (LIMITATIONS lane-uncertainties) | `Scripts.ValidatorTypes` instance :43-45, `mkUntypedValidator` :52, `mustPayToTheScriptWithDatumInTx` :79; catalogue "Script purpose": "Spending" | ✓ correct and correctly flagged as inferred |
| "Kept the OPTIONAL datum + IS NOT OMITTED guard to match LOCK/CU-041/CU-112" | `grep -n "IS NOT OMITTED\|OPTIONAL"` on CU-041 (:61, :75) and CU-112 (:62, :78) cabol + LOCK (:40, :47) | ✓ convention real |
| "Parse was NOT run (ask forbids parsers/compilers; controller verifies)" | VERIFICATION.md attributes the run to the installed-route binary; lane claim consistent; my reproduction matches the logged evidence exactly | ✓ consistent, no fake lane-run claim |
| Banner claims (lines 18-29): pay-to-pubkey behavior, txSignedBy semantics, unit datum/redeemer, parameter→datum move | against PubKey.hs:13-16, 38-39, 44-45, 47-52 | ✓ all accurate, nothing overstated |

No overstated fidelity, no missing limitation I could find (the added guard, datum-shape change, deployment-parameter loss, and every untranslated off-chain block are all recorded), no fabricated verification data. The one deviation a stricter reader might demand — the cabol section does not spell out the karda section's explicit sentence that "per-key distinct-script-address deployment property does not survive the relocation" — is covered in substance by entry 1 ("key hash travels in the spending datum" / CBL-25-26 gap) and entry 2 (datum-ABI change); judged non-blocking, listed as an observation below.

## Class 5 — License/provenance (blocking): PASS

Artifact header (lines 1-12) carries every A1 field (CBL-03 list): unit-id ✓, corpus-row `CC-0148` ✓ (matches catalogue row ID), source-repo `IntersectMBO/plutus-apps` ✓, source-commit `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` ✓ (matches the corpus checkout directory `dbafa0ffdc1b`), source-path ✓ (file exists there), source-sha256 ✓ (verified), license `Apache-2.0` ✓ (verified against the corpus checkout's `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` — "Apache License / Version 2.0, January 2004"; A8 clean, no GPL/AGPL), base-commit ✓ (exists in git), date `2026-09-22` ✓, lane `pilot-cc-0148-cabol` ✓, `* reviewer: queued` ✓ — correct for a first-round artifact; reviewer ids appear only on already-reviewed artifacts (CU-041 carries `qwen3.8-max/smoke-cu041-r2-review…`). SOURCE.md agrees on every field (row, repo, pin, path, sha256, license, base commit, date, artifact path, purpose).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cabol section records: command (`dune exec cabol -- parse <artifact>`, executed via `_build/install/default/bin/cabol` — the harness treats these as equivalent, VERIFICATION.md header line 5), exit `1`, mechanical state `parse-rejected-route-prelock`, diagnostic at `…cabol:37:36`. I reproduced with the ask's exact command `_build/install/default/bin/cabol parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol`: **exit 1**, first diagnostic line at **37:36**, of which the logged string is a **byte-exact 200-char prefix** (programmatic `startswith` check, output above). The failure is logged, not hidden; the mechanical-state law (VERIFICATION.md lines 6-7, HARNESS.md:56-61) is followed.

## Findings

No blocking finding in any class. Two **non-blocking observations** (neither is a rubric-class defect of the artifact; both recorded for controller awareness):

1. **OBS-1 (VERIFICATION.md tooling width):** the logged diagnostic is truncated at 200 characters mid-path, cutting the `Syntax error` / `Unknown keyword '0'` tail. It is an exact prefix of the true first line (not fabricated), the position and exit code are fully logged, the same truncation appears for all five languages, and the review ask quotes the identical truncated form as the expected record — so it conforms to the campaign's own gate-evidence format. Suggestion for future gate runs: capture the full first diagnostic line. Evidence: prefix comparison output in this dossier (`len(logged)=200 len(repro)=268`, `logged is prefix of repro: True`).
2. **OBS-2 (SOURCE.md category label / cabol LIMITATIONS phrasing):** SOURCE.md's "Category / wave: Public-key payment / W0-candidate" maps to the catalogue's `"Canonical use case"` field; the catalogue's own `"Category"` column reads "Basic payment" (both from `catalogue/tables/contract_catalogue.jsonl` row CC-0148). The value is genuine; only the field label differs. "W0-candidate" is a campaign-internal wave designation I did not verify (campaign ledgers out of scope by hard law). Separately, the cabol LIMITATIONS section could optionally mirror karda's explicit sentence that the per-key distinct-script-address deployment property does not survive the parameter relocation — substance already covered by entries 1-2.

## Checks run (all executed 2026-09-22 in this review session, cwd `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` — artifact (`2bcbcfd3…900621` ✓ = ask), corpus source (`c16a63c3…f08188` ✓ = SOURCE.md/header/ask), LOCK (`e04afa5e…9e3c` ✓ = cabol.md pin), PHASE8-DESIGN-ACTIONS.html (`454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` ✓ = cabol.md pin `454ed2ab…f9bf4`).
2. Full read: artifact (86 lines), PubKey.hs (133 lines), LOCK, cabol.md style section, REVIEW-RUBRIC.md, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, FC01 `ref.cabol` (header/shape), CU-041 cabol header, Phase 8 LD-C3 section (grep + targeted lines).
3. Parse gate: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.cabol` → **exit 1**, `Error: Unknown keyword '0'` at 37:36 (full output preserved above).
4. Diagnostic prefix comparison (python3 `startswith`) → `True`, 200 vs 268 chars.
5. `diff` artifact:36-66 vs LOCK:9-43 → only renames/DEADLINE-drop/blank-lines (structural mirror).
6. Column discipline: `grep -c $'\t'` → 0; margin-keyword grep → none at col 0; comment/`*>` placement checked line-by-line against CBL-02/CBL-23.
7. `git cat-file -t 2c2700dcc…` → `commit`; `git status --porcelain` on the unit dir → clean; `git log -1` on the artifact → `be17e1b92`.
8. Catalogue row CC-0148 read from corpus `catalogue/tables/contract_catalogue.jsonl` (and identical `manifest/contracts.jsonl` row): contract name, "Canonical use case": "Public-key payment", "Script purpose": "Spending" ✓.
9. License: `repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` → Apache License 2.0 ✓.
10. Sibling convention: `grep -n "IS NOT OMITTED\|OPTIONAL"` CU-041/CU-112 cabol ✓; CU-041 header convention (incl. reviewer-field practice) ✓.

## NOT checked (honest scope statement)

- **No build was run** (`dune build`/`make` forbidden by the ask). I used the pre-existing `_build/install/default/bin/cabol`; I did not verify which commit that binary was built from. Mitigation: its behavior matches the surface-baseline pin's documented route behavior exactly (LOCK's recorded 10:36 `Unknown keyword '0'` rejection, HARNESS.md, and the controller-logged 37:36 evidence all coincide with my run).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — not read, not written (hard law); hence the "W0-candidate" wave label and catalogue-map row state are unverified by me.
- The four sibling-language artifacts in the unit (.abas/.clog/.karda/.pascard) — out of scope for this review; their LIMITATIONS/VERIFICATION sections were read only where they contextualize the cabol claims.
- No compile/eval/UPLC-level or execution-unit checks (route rejects pre-lock; parse gate is the campaign's mechanical bar). No corpus code executed.
- Upstream GitHub state for commit `dbafa0ff…` not fetched over the network; the hash-verified local corpus checkout is the source of record per the ask.
- The catalogue `.xlsx` was not parsed (the jsonl/csv tables were used instead).
- Translator self-report: not requested, not reconstructed (bias control).

## Verdict rationale

Zero blocking findings in all six rubric classes; two non-blocking observations that are properties of controller tooling/labels, not artifact defects. The route rejection is the sanctioned locked-surface rejection, reproduced and logged → **ACCEPT**, recordable as **accepted-pending-route** per rubric §5 / plan A6. No revise round needed; no correction demanded. The artifact must NOT be weakened to parse on the pre-lock route.
