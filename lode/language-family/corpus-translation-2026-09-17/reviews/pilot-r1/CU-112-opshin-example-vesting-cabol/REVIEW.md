# REVIEW — CU-112-opshin-example-vesting x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.cabol`
- Artifact sha256: `139b03cef5f309f0679c009cd5e84073bfe0aaf73096022a0fb0c4fdfd608993` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0112 (OpShin example — Vesting), canonical use case `Vesting / timelock`, script purpose Spending, license MIT — catalogue row read this session (`…/manifest/contracts.jsonl`, CC-0112) and cross-checked against campaign pilot doc `lode/language-family/corpus-translation-2026-09-17/waves/W0-pilot-selection.md:27` (`Vesting / timelock | W1 | MIT | signer-time`)
- Campaign: corpus-idiomatic pilot review round 1 (T-14), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (exists in repo history: `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes)

Zero blocking findings in all six rubric classes. Non-blocking observations O-1..O-5 are listed at the end; none requires an artifact change, and per rubric §2 ACCEPT stands ("the artifact stands as-is"). The current route rejects the artifact's locked-surface forms (reproduced below, exit 1 at `32:36`), so per rubric §5 / HARNESS.md A6 the row is `accepted-pending-route`, not a plain accept.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; reviewer lane `reviewer cu-112 x cabol` (pilot review round 1, campaign plan T-14). Reviewer is not the author lane (`pilot-cc-0112-cabol`, artifact header line 11 / AUTHOR line 15). The translator's self-report was not in the repo and was not requested or reconstructed; SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims, audited against reality, and credited as nothing else (bias control, plan §9).

## Class 1 — Fidelity: PASS (blocking class, no finding)

Source read IN FULL this session (39 lines): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/vesting.py`, sha256 `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885` — matches the corpus record, SOURCE.md line 9, and artifact header line 6 via my own `shasum -a 256`.

Full policy mapping (source line → artifact line or recorded disposition; `LIMITATIONS.md` = the unit's LIMITATIONS.md, cabol section):

| Source (vesting.py) | Disposition | Evidence |
|---|---|---|
| imports `opshin.ledger.interval`, `opshin.prelude` (1-2) | Library plumbing, not policy; imports banned in artifacts (CBL-24/A3). The interval semantics they carry are mapped below; the prelude helpers map to the locked ABI's checked linkage. | artifact has no imports; cabol.md:234-238 |
| `class VestingParams(PlutusData): beneficiary: bytes; deadline: POSIXTime` (5-8) | Declared as the locked datum: fields, order, and roles preserved | artifact 62-65: `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` / `04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.` / `04 DEADLINE USAGE POSIX-TIME.`; banner 61 traces the source type name (`OPTIONAL = Nothing | Just VestingParams`). Typing nuance → O-3; constructor-tag nuance → O-2 |
| `signed_by_beneficiary`: `params.beneficiary in context.transaction.signatories` (11-12) | **Expressed** — membership test, not a new crypto op | artifact 79-80 `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (LOCK:48-49 byte-identical); Phase 8 HTML:566-567: "VALIDATE SIGNATURE tests whether the full beneficiary key hash is in that signatory list"; signatory list itself declared at artifact 42-44 (`OCCURS DYNAMIC`; Phase 8 HTML:560-564: accepts zero elements, checks every element, no policy cap) |
| `is_after`: `contains(make_from(deadline), valid_range)` (15-20) + `deadline_reached` (23-28) | **Expressed** — whole-range containment, verified case-by-case equivalent | artifact 81-82 `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER DEADLINE OF VESTING-DATUM` (LOCK:50-51 byte-identical). Equivalence derivation (this session): `make_from(deadline)` = closed `[deadline, +∞]` (pinned `opshin/ledger/interval.py:99-104`); `contains(a,b)` = b ⊆ a via lower/upper-bound compares (interval.py:79-83). Upper-bound compare is vacuous (a's closed +∞ upper dominates any tx upper). Lower-bound compare: finite closed t ⟹ t ≥ deadline; finite open t ⟹ effective start t+1 ≥ deadline; −∞ lower ⟹ contains = False ⟹ reject. Phase 8 HTML:568-570 defines the locked verb identically: "IS AT OR AFTER requires the validity interval to start at or after the deadline. Under FC01, finite open and closed bounds use the shared effective-lower-bound rule; infinite or malformed lower bounds reject." LIMITATIONS cabol entry 2's claim ("whole-range containment … expressed with the single locked verb") is therefore CONFIRMED; the lane's flagged uncertainty (LIMITATIONS.md:24) is resolved by the authority |
| `assert isinstance(purpose, Spending)` (33) | **Expressed** via the locked purpose declaration + linkage check | artifact 56 `02 SPENDING-INFO USAGE DATA TAG 1.`; Phase 8 HTML:584 "TAG 1 on SPENDING-INFO is the one purpose declaration", HTML:599-601 "PROCEDURE DIVISION USING supplies one raw ledger argument… checks it against the declared LINKAGE description. Any constructor, arity, field, or leaf mismatch rejects". LIMITATIONS cabol entry 3 records the CBL-04/LD-C3 SCRIPT-PURPOSE omission — matching Phase 8 HTML:589 ("SCRIPT-PURPOSE cannot accompany this linkage description") and cabol.md CBL-04 (66-80) exactly |
| `own_spent_utxo(context.transaction.inputs, purpose)` (34; pinned `prelude.py:74-76,111`) | Structural UTxO lookup feeding datum resolution; no independent policy decision (membership of the spent input is a ScriptContext protocol guarantee). Locked ABI carries the spent output's ref and datum inside the purpose constructor | artifact 57-59 declare `SPENDING-REF` (TxOutRef: TX-ID X(32) BYTE-STRING, TX-INDEX INTEGER) exactly as LOCK:35-37; the same treatment the sibling CU-005 cabol review judged non-policy |
| `resolve_datum_unsafe(own_utxo, …)` — "Raises an exception if no datum was attached" (35; pinned `prelude.py:77-90`, `assert False, "No datum was attached…"`) | **Expressed** — fail-if-absent preserved, with the source's failure made an explicit reject branch | artifact 78 `IF VESTING-DATUM IS NOT OMITTED` / 84-85 `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` / 86 `END-IF.` (LOCK:47-55 byte-identical); Phase 8 HTML:594-597: "IS OMITTED is true only for a valid Nothing. Malformed Maybe data rejects before the procedure… FC01's ELSE branch rejects absence"; artifact comment 70-71 cites the source function by name |
| assert messages `"beneficiary's signature missing"`, `"deadline not reached"` (36-37) | No carrier on locked VALIDATE verbs; recorded | LIMITATIONS cabol entry 1; steps documented as numbered banner comments (artifact 72-76). Wording nuance → O-1 |
| redeemer ignored by the source validator (31: single-arg `validator(context)`) | Preserved: `02 REDEEMER USAGE DATA.` declared (artifact 53) and never constrained — no dispatch invented | matches LOCK:31; no EVALUATE added |
| `return None` on success (38) | `ACCEPT` (artifact 83), inside the guarded branch per CBL-07 | LOCK:52 |
| check order: datum → signer → deadline | Preserved: guard (78) → VALIDATE SIGNATURE (79-80) → VALIDATE TIME-RANGE (81-82) | source 35 → 36 → 37 |

Purpose (A9): source is spending-only (`assert isinstance(purpose, Spending)`); artifact declares `purpose: spending` (header line 8) and TAG 1 SPENDING-INFO. Not swapped, not dual-purpose. Catalogue confirms `Script purpose: Spending`.

No policy-bearing literal, branch, operator, or state transition is missing, altered, inverted, or strengthened: the source contains no numeric/hash literals at all (policy values come from the datum), all three checks plus the purpose constraint and datum-presence failure are expressed in byte-locked sanctioned form, and the LIMITATIONS "No other gaps… no policy branch was dropped, reordered, or strengthened" claim (LIMITATIONS.md:22) survived element-by-element audit.

## Class 2 — Surface legality: PASS (blocking class, no finding)

Decisive mechanical evidence: `diff` of artifact lines 31-87 against LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`, sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` — re-verified this session, matches cabol.md's pin) lines 9-56 shows the body is **byte-identical** except three hunks, all sanctioned:

1. comment line `* OPTIONAL = Nothing | Just VestingParams` (artifact 61) vs LOCK's `Just VestingDatum` — a column-7 comment naming the source type (fidelity trace, CBL-23);
2. nine added column-7 numbered policy-step comment lines (artifact 69-77) — exactly the CBL-23 DO pattern ("numbered policy steps as comments", FC04:49-70);
3. `END CONTRACT CU-112-VESTING.` (artifact 87) — mirrors the renamed `CONTRACT-ID. CU-112-VESTING.` (artifact 14) as CBL-01 requires.

The header additions above line 31 are the A1/CBL-03 provenance banner (artifact 1-12, column-7 `*` lines) and the IDENTIFICATION/ENVIRONMENT/DATA sentences (13-29), each matching FC01's sanctioned header forms (`CONTRACT-ID.`/`AUTHOR. "…".`/`DATE-WRITTEN. "…".` at examples/family/contracts/FC01-vesting/cabol/ref.cabol:1-4 — read this session; `COMPILER-TARGET. CARDANO-UPLC-V3.` per CBL-05).

| Artifact form (line) | Sanction |
|---|---|
| Four divisions in order + `END CONTRACT` (13, 25, 28, 67, 87) | CBL-01; LOCK:1-6, 56 |
| COBOL fixed columns: division names col 8, sentences Area B, `*` col 7 | CBL-02; verified this session: no tabs (`grep "$(printf '\t')"` → no match), margin scan clean, 32 col-7 comment lines; byte-identical indentation to LOCK in the shared body |
| `USAGE DATA TAG n` positional LINKAGE, all 16 TxInfo positions in order, `FILLER USAGE DATA. *>` skips (32-51) | CBL-09; LOCK:10-29 byte-identical; Phase 8 HTML:1221 golden covers "all sixteen TxInfo positions" |
| `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (41) | CBL-18 (verb binds the field by name `TIME-RANGE`); LOCK:19; Phase 8 HTML:263, 560 |
| `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` (42-44) | CBL-09/CBL-22; LOCK:20-22; Phase 8 HTML:560-564 |
| `02 REDEEMER USAGE DATA.` (53); `SPENDING-INFO USAGE DATA TAG 1` + `SPENDING-REF` `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` (56-59) | LOCK:31-37 byte-identical; Phase 8 HTML:89, 529 |
| `VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` + typed children (62-65) | CBL-09; LOCK:39-43; Phase 8 HTML:585-587 (OPTIONAL accepts exactly Nothing=Constr 1 [] / Just=Constr 0 [payload]; payload must match TAG 0), HTML:1243 (`POSIX-TIME` usage registry) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` / named paragraph `CLAIM.` (67-68) | CBL-06; LOCK:45-46 |
| `IF VESTING-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "…" END-IF.` / `ACCEPT` (78-86) | CBL-07/CBL-13; LOCK:47-55; Phase 8 HTML:590-597 (OMITTED condition; payload fields only on IS-NOT-OMITTED-dominated paths) |
| `VALIDATE SIGNATURE OF … OF … USING TX-INFO OF SCRIPT-CONTEXT` (79-80); `VALIDATE TIME-RANGE OF … IS AT OR AFTER DEADLINE OF …` (81-82) | CBL-17/CBL-18/CBL-12 (`OF` qualification); LOCK:48-51; Phase 8 HTML:294-295, 566-570 |

No CBL-25 banned construct appears (scan: no PROGRAM-ID, FILE SECTION/FD, TRANSACTION SECTION, REMARKS, user FUNCTION/PROCEDURE, GO TO/GOBACK/STOP RUN/NEXT SENTENCE, STRING/UNSTRING/INSPECT, EVALUATE TRUE, floating point). No cross-language leakage in code: Python spellings (`contains(make_from(deadline), tx.validity_range)`) appear only inside column-7 provenance comments quoting the source (artifact 75-76) — LOCK's own comments carry Haskell spellings (`Constr 0 [TxInfo, …]`, `Maybe Datum`, artifact 31/55/61 = LOCK:9/33/39), so source-language citation in comments is anchor-sanctioned; CBL-12's ban targets code spellings. Single self-contained file, no COPY/imports/embedded UPLC (CBL-24/A7). No fabricated literals: the only literal in the body is LOCK's own reject reason `"SPENDING DATUM IS REQUIRED"`; no policy-id or key-hash literal exists (A7).

Route behavior is evidence, not the legality test (ask, class 2; cabol.md A6 caveat 21-37): the artifact uses locked-register forms exclusively and exits nonzero on the pre-lock route, exactly as LOCK itself does (HARNESS.md "Baseline route evidence": cabol `10:36 Error: Unknown keyword '0'`).

## Class 3 — Idiomaticity: PASS (quality class, no finding)

The body reads as the locked exemplar itself (byte-identical), which is the campaign's definition of idiomatic for the locked surface. Naming: `CONTRACT-ID. CU-112-VESTING.` follows CBL-20's derive-from-unit-id pattern (the rule's own example is `CU-012-VESTING`); paragraph `CLAIM` is LOCK:46's verb-shaped name. Layout: fixed columns, banner continuations, `*>` inline tails on every FILLER (artifact 34-51) per CBL-23/LOCK:12-29. The numbered step comments (69-77) follow FC04's documented pattern and cite the source predicates by name — the strongest available traceability style. Typed-usages choices match the authority's preference on the locked surface (`USAGE POSIX-TIME` over `PIC S9(18) COMP-5` for the deadline — Phase 8 HTML:565-566: a fixed S9(18) "would add a range restriction that FC01 does not require"). No non-idiomatic-but-legal constructs to cite.

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable claim in SOURCE.md and the cabol section of LIMITATIONS.md was audited against reality; none is overstated, none fabricated:

| Claim | Audit result |
|---|---|
| SOURCE.md: row CC-0112, repo OpShin/opshin, commit 870817746fec…, path examples/smart_contracts/vesting.py, source sha256 9bff7695…, license MIT, purpose spending | ALL TRUE — catalogue `contracts.jsonl` CC-0112 row; pinned tree exists with the file at that path; my `shasum -a 256` reproduces the hash; `LICENSE.txt` in the pinned repo is MIT text ("Copyright (c) 2022 Niels Mündler / Permission is hereby granted…"); source line 33 asserts Spending |
| SOURCE.md: base commit 2c2700dcc…, date 2026-09-22, "controller pre-resolved and hash-verified; each lane re-verified independently", "Provenance verified by lane: yes" (cabol section) | Base commit exists and is an ancestor of HEAD (git this session). The lane-process claim is not inspectable from the repo (bias control forbids reconstructing the self-report); the underlying facts it asserts are true, which is what I can and did verify |
| SOURCE.md cabol: "Category / wave: Vesting / timelock / W1" | Matches `waves/W0-pilot-selection.md:27` |
| LIMITATIONS cabol entry 1 (assert messages have no carrier on VALIDATE verbs) | TRUE — LOCK:48-51 VALIDATE verbs carry no reason literal; FC01 ref:41/44 likewise. Wording nuance → O-1 |
| LIMITATIONS cabol entry 2 (whole-range containment via single locked verb; no separate containment construct) | TRUE and semantically confirmed — see Class 1 derivation (interval.py:79-104 vs Phase 8 HTML:568-570); no containment construct exists in CBL-25's catalogue or the grammar floor |
| LIMITATIONS cabol entry 3 (purpose via TAG 1 + banner token; SCRIPT-PURPOSE omitted per CBL-04/LD-C3) | TRUE — artifact 8/56 carry exactly that; Phase 8 HTML:584/589 and cabol.md CBL-04 mandate it; `phase8-action-ledger.json` contains LD-C3 (read-only check this session) |
| LIMITATIONS cabol entry 4 ("No other gaps: no CBL-25 construct was needed, and no policy branch was dropped, reordered, or strengthened") | TRUE per my element-by-element Class 1 audit. ABI-representation nuances (datum tag, bytes→PKH typing) are not policy branches; both are noted as observations O-2/O-3, and the typing choice IS recorded in LIMITATIONS' "Lane uncertainties" paragraph (line 24) |
| LIMITATIONS cabol uncertainties (line 24): verb-semantics uncertainty; bytes→X(28) PAYMENT-KEY-HASH per CBL-17/CBL-22; reviewer token 'queued' | The flagged uncertainty is resolved in favor of the artifact (Class 1); the typing rationale matches Phase 8 FAM-2 (HTML:181-185: "A value used as a payment key hash has static type PaymentKeyHash… exactly 28 bytes"); `reviewer: queued` (artifact line 12) is correct for a first-round artifact per the ask's reviewer-field law |
| VERIFICATION.md cabol: command, exit 1, state `parse-rejected-route-prelock`, diagnostic at 32:36 | REPRODUCED byte-for-byte at the recorded position this session (Class 6). Not fabricated. Truncation nuance → O-4 |

No REJECT trigger: no overstated fidelity claim, no missing limitation on any policy branch, no fake verification data.

## Class 5 — License/provenance: PASS (blocking class, no finding)

Artifact banner (lines 1-12) carries every A1 field required by CBL-03, each verified: `unit-id: CU-112-opshin-example-vesting` (1), `corpus-row: CC-0112` (2), `source-repo: OpShin/opshin` (3), `source-commit: 870817746fecf13ac7d0bdea99ff3f35702c38ae` (4), `source-path: examples/smart_contracts/vesting.py` (5), `source-sha256: 9bff7695…2885` (6, recomputed), `license: MIT` (7, LICENSE.txt verified), `purpose: spending` (8, required in the banner on tagged-linkage artifacts per CBL-04), `base-commit: 2c2700dcc…` (9), `date: 2026-09-22` (10), `lane: pilot-cc-0112-cabol` (11), `reviewer: queued` (12).

Reviewer field: this is the artifact's first review round (no prior dossier existed under `reviews/pilot-r1/` for CU-112 before this one — directory listing this session), so bare `queued` is correct per the ask's class-5 law. A8 license hygiene: MIT (permissive); no GPL/AGPL source, no user decision needed.

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md records the mechanical gate for cabol (lines 16-21): command `dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`), `exit: 1`, `mechanical state: parse-rejected-route-prelock`, and a located diagnostic at `…cabol:32:36`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.cabol:32:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.cabol:32:36: Syntax error

  32 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT=1
```

Exit code, position (`32:36`), and message prefix match the recorded entry exactly (the recorded string is a verbatim — but mid-message truncated — prefix of the real first diagnostic line, including the parser's characteristic doubled path prefix; → O-4). Line 32 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` boundary — the same construct HARNESS.md documents as rejected at LOCK `10:36` (`Unknown keyword '0'`) at the base commit; artifact line 32 = LOCK line 10 + the 22-line campaign header. The failure is the pre-lock route rejecting sanctioned locked forms, i.e. recorded evidence, not a defect (ask class 2/6; cabol.md A6 caveat).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned — the body is byte-identical to the byte-locked fixture (diff this session) and each header/verb form is cited to LOCK/Phase 8/cabol.md rule ids in Class 2; (b) the parse failure is reproduced by me and logged in VERIFICATION.md with matching exit and position. Per rubric §5 the artifact therefore qualifies for `accepted-pending-route`; it must NOT be weakened to satisfy the pre-lock route (HARNESS.md).

## Checks run (this session, exact commands)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.cabol` → `139b03ce…608993` (matches ask pin)
2. `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/vesting.py` → `9bff7695…3a2885` (matches SOURCE.md/header)
3. Full read of `vesting.py` (39 lines)
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` → `e04afa5e…e379e3c`; `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab4878…f9bf4` (both match the style-guide pins)
5. `diff <(sed -n '31,87p' artifact) <(sed -n '9,56p' LOCK)` → only the three sanctioned hunks listed in Class 2
6. `_build/install/default/bin/cabol parse examples/…/CU-112-opshin-example-vesting.cabol` → EXIT=1, `32:36` Syntax error / `Unknown keyword '0'` (full output in Class 6)
7. Read Phase 8 HTML sections: FAM-2 (177-195), FC01 five-language policy statement (198-202), CABOL wire/semantics paragraphs (556-601), golden-test rows (1210-1223)
8. Read pinned library sources: `opshin/ledger/interval.py` contains/make_from (79-104); `opshin/prelude.py` resolve_spent_utxo/resolve_datum_unsafe (74-90, 111)
9. Read vendored `pycardano/plutus.py` PlutusData.CONSTR_ID derivation (519-554) — basis for O-2
10. Corpus manifests (read-only): `contracts.jsonl` CC-0112; `contract-source-map.jsonl` CC-0112 (GH-0083 → OpShin/opshin); `repositories.jsonl` GH-0083; pinned repo `LICENSE.txt` (MIT text); `ls` of pinned `examples/smart_contracts/` (vesting.py present)
11. `git log --oneline -1 2c2700dcc…` → exists; `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes
12. Tab/margin audit of the artifact: `grep -n "$(printf '\t')"` → no match; awk first-char margin scan → no violation; col-7 `*` line count = 32
13. `waves/W0-pilot-selection.md:27` CU-112 row (category/wave/license/pattern)
14. Read `examples/family/contracts/FC01-vesting/cabol/ref.cabol:1-45` (header-form sanction; pre-lock register contrast)
15. Read `HARNESS.md` gate/A6/baseline-route-evidence sections (30-75)
16. Read-only existence check of `phase8-action-ledger.json` entries LD-C3, LD-A3, FAM-2 (LEDGER not modified)
17. `docs/TIME_VALIDATION_GUIDE.md:62-71` (pre-lock verb register: `IS AFTER` = RANGE-START > DEADLINE — confirms the locked `IS AT OR AFTER` semantics come from Phase 8, not this guide)
18. `ls _build/install/default/bin/cabol` → symlink to `../../../default/src/cabol.exe` (binary present; no build attempted per ask)

## Not checked (honest scope statement)

- No compilation/UPLC codegen: the ask bars dune/make, the route is parse-only, and the locked surface is not implemented at the base commit — verb semantics were established from the Phase 8 authority text, not from execution.
- The other four language artifacts of CU-112 (out of scope; separate reviewers), and the adabasic/cardalog/karda/pascard sections of LIMITATIONS.md (audited only where they corroborate shared source facts).
- No corpus code executed; the pycardano-derived CONSTR_ID integer for `VestingParams` was NOT computed (running `id_map` would execute corpus dependencies) — only the derivation mechanism was read (plutus.py:540-554).
- The installed cabol binary's exact build provenance vs pin `2c2700dcc` (→ O-5).
- Translator self-report: not in the repo; not requested or reconstructed (bias control).
- Campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, campaign.lock.json, catalogue-map.jsonl, STATUS.md): not read, not written — hard law. The wave/category cross-check used the pilot-selection doc instead.
- No writes outside this dossier directory.

## Observations (non-blocking; no correction required)

- **O-1 — LIMITATIONS wording, cabol entry 1.** "assert message literals … preserved as banner step comments only": the banner comments (artifact 70-76) document the checks' semantics and cite the source predicate names, but the two literal strings (`beneficiary's signature missing`, `deadline not reached`) do not appear verbatim in the artifact. The substance (no carrier exists on VALIDATE verbs; the checks are documented) is true; the phrasing slightly overstates "preserved". Cosmetic; the messages are off-chain diagnostics with no on-chain semantics, and siblings treat them the same way.
- **O-2 — datum constructor-tag normalization not itemized in the cabol section.** Source `VestingParams` declares no `CONSTR_ID`; pycardano derives one (sha256 of the class map mod 2^32 — `pycardano/plutus.py:540-554`), so the OpShin deployment's wire tag is a derived large integer, while the artifact declares the locked ABI's `TAG 0` (Phase 8 HTML:585-587 makes TAG 0 the payload contract of the locked surface; LOCK:40 is normative). This is policy-neutral — field identity, order, and all checks are preserved; verdict-equivalence holds under the artifact's own wire ABI — and it is a campaign-wide normalization every sibling performed (karda's LIMITATIONS section records the analogous tag-0 mapping; adabasic/cardalog/pascard likewise). It is not a policy branch, so cabol entry 4's "No other gaps" claim stands; noting it as karda did would have been maximally conservative. Wire-level compatibility with an OpShin-deployed script is unattainable for any translation (different compiler ⇒ different script ⇒ different address) and is not a campaign goal.
- **O-3 — `beneficiary: bytes` → `PIC X(28) USAGE PAYMENT-KEY-HASH`.** The typed decode adds a 28-byte representation check the source lacks. Verdict-equivalent fail-closed: a non-28-byte value can never appear in `signatories`, so the source rejects it at the membership assert while the artifact rejects it at the leaf check ("Any constructor, arity, field, or leaf mismatch rejects", Phase 8 HTML:600-601); every datum the source accepts, the artifact accepts, and vice versa. FAM-2 (Phase 8 HTML:181-185, 564-566) mandates exactly this typing for values used as payment key hashes, and the choice is recorded in LIMITATIONS' "Lane uncertainties" paragraph (line 24). Not a CBL-26 strengthening.
- **O-4 — VERIFICATION.md cabol diagnostic truncated.** The recorded diagnostic ends mid-path (`…cardano-2026-08-`); the real first line continues to `… Syntax error` and the summary `Error: Unknown keyword '0'`. The recorded prefix is verbatim-identical to my reproduction (including the parser's doubled path prefix), so the evidence is genuine; recording the full line or the `Unknown keyword '0'` summary (as cabol.md does for LOCK) would be more useful. A5's required data (command, exit code, state, located diagnostic) is present.
- **O-5 — binary provenance vs baseline pin.** `_build/install/default/bin/cabol` is a symlink to `_build/default/src/cabol.exe` (dated Sep 14); building is barred, so I could not confirm the binary was built exactly at `2c2700dcc`. Mitigation: my reproduction matches the recorded diagnostic's exit/position/prefix and HARNESS.md's base-commit route evidence (LOCK rejected at `10:36`, `Unknown keyword '0'`), so the route behavior evidenced here is the documented base-commit behavior.
