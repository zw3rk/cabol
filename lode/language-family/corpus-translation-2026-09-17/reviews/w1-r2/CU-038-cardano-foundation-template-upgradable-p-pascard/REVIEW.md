# REVIEW — CU-038-cardano-foundation-template-upgradable-p × pascard — W1 round 2 (FINAL re-review)

**verdict: ACCEPT** — every round-1 correction verified applied exactly against the round-1 pinned bytes (`3143e0d5…` recovered from `f7948f224`); the revised body differs from the round-1 body **only** by the two sanctioned identifier renames; all six rubric classes pass. No blocking finding.
**a6_confirmed: true** — every form the artifact uses is authority-sanctioned (route register: PAS-17 shell 2 + PAS-02/04/06/07/08/14, evidenced against the locked fixture, FC01/FC02/FC05/FC06 and the accepted pilot set), and there is **no parse failure to reproduce**: the named gate exits 0 at the baseline pin (reproduced this session, §Checks run 3).
**Disposition for the controller:** `accepted` (parse clean) — **not** `accepted-pending-route`; there is no route rejection pending, and round 1 (`w1-r1/…/REVIEW.md` header + `review-log.jsonl:125`) explicitly ruled `accepted-pending-route` unavailable for this artifact.

---

## Reviewer identity

- Model: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model), fresh context — interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04). Per that directive, dossiers from this window name GLM-5.3-Flash, not Qwen; this one does.
- Ask-pinned review date: 2026-09-22 (the campaign round date carried by the ask); all commands below were executed this session at host clock 2026-09-24.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists: `git log -1 --format='%H %ad' 2c2700dcc…` → `2026-09-18 20:58:26 +0900`.
- Round: W1 RE-REVIEW round 2 (plan T-21/L-5, FINAL revise round) after controller-applied revise-round-1 corrections (revise commit `fccd5ef18`; the working-tree artifact is byte-identical to `fccd5ef18`'s copy — `git show fccd5ef18:<artifact> | shasum -a 256` → `ee068ef1…`).
- Role law: reviewer ≠ author. The translator's self-report is not in the repo; it was not requested and not reconstructed. `SOURCE.md` / `LIMITATIONS.md` were treated as controller-assembled claims: every testable claim was audited (§Class 4) and none was credited as proof.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes §1; verdict law §2; revise-round law §4; A6 §5).
- Writes made by this review: this `REVIEW.md` and the sibling `SHA256SUMS` only. No ledger, no `src/`, `test/`, `Makefile`, no migration dossier, no `examples/` file was written; `git status --porcelain examples/corpus-idiomatic/` → empty at the end of the session; the artifact's sha256 was recomputed after all experiments and is unchanged (`ee068ef1…`).

## Replaced predecessor files in this dossier directory (provenance record)

This directory already contained `REVIEW.md` (30219 bytes, mtime Sep 23 23:54) and `SHA256SUMS` (3476 bytes, mtime Sep 23 23:55), self-attributed to **qwen3.8-max** with review date 2026-09-22 — i.e. written after the 2026-09-23 quota exhaustion that the controller directive says stopped the qwen round-2 run mid-flight; that attribution is unverifiable from the repo. Per my write law I replaced both files with this review. Replaced-file hashes (also preserved in my `SHA256SUMS`):

- predecessor `REVIEW.md` sha256 `e1ca3872d232872b1ace9178531dedbde418c58c23745a319005587c7b5d6909`
- predecessor `SHA256SUMS` sha256 `18af6ff7c9f0cedaaaeb295ae82104e1924be4d9ae5e1655acb0ae66088bfaa2`

I skimmed the predecessor (verdict line ACCEPT, qwen3.8-max identity, same round-1 correction table) **after** completing my own artifact/source/authority checks; the only two check *methods* I took from it were re-run by me in full (the `git show` diff base, §Part I; the `surface_resolve.ml` constructor-tag read, §Class 1). **This verdict rests solely on my own reads and runs below.**

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.pascard` — 78 lines (`wc -l`): 56-line `(** … *)` provenance header (:1-56), blank :57, program :58-78.
- sha256 recomputed (start and end of session): `ee068ef143f4ee9fd9cb04db6e5358eea246397c0f0d8833f47468467eda0c6f` — **matches** the ask and the `coverage.jsonl` CU-038 pascard row `"artifact_sha256"`.
- Register: **route register, PAS-17 shell 2** — `program` :58 / `params Context` :59 / `purpose spending` :60 / typed `const` :61 / two `type` decls :62-66 / `begin … end.` :67-78. No era clause, no `uses` clause. Under the style guide's parse-gate note, route-register shells are expected to parse.

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala`, **read in full** (105 lines).
- sha256 recomputed: `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — **matches** the ask, `SOURCE.md:9`, artifact header `:50`, and the `units.jsonl` CC-0038 row (`source_sha256`, read this session).
- Corpus row CC-0038 (`units.jsonl:33`): category "Architecture pattern", license **MIT**, wave W1, `on_chain: true`, `completeness: complete-source`.
- License verified at the pin (A8): `head -5 …/cbc86fc5d5a2/LICENSE` → `MIT License` / `Copyright (c) 2025 Cardano Foundation`. No GPL/AGPL involvement.

---

## Part I — Round-1 corrections verified against the pinned bytes

Diff base validated first: `git show f7948f224:<artifact> | shasum -a 256` → `3143e0d56f87126c9c8d30fe99c106f2fbf0599d3f3095871649164bb2713a89` — byte-identical to the round-1 dossier's pinned original (`w1-r1/…/SHA256SUMS` line 1). Full `diff -u` of those bytes against the revised artifact was inspected line by line. Every changed line is one of the sanctioned corrections; in the **code body** (from `program` onward) the only changes are the two renames below — **no policy leg was weakened or strengthened to satisfy a route** (round 1's standing instruction).

| Round-1 correction (w1-r1 REVIEW.md §Corrections) | Status | Evidence (this session) |
|---|---|---|
| 1. (blocking F-1) `type ProxyAction = (Invoke, Upgrade);` + `Invoke: begin`, constructor kept **first** | **applied exactly** | artifact `:66` and `:69` match the round-1 strings byte-for-byte; diff shows only `-type ProxyAction = (Call, Upgrade);/+type ProxyAction = (Invoke, Upgrade);` and `-  Call: begin/+  Invoke: begin`. Position 0 is meaningful: `List.mapi (fun tag (label : S.ident) -> { P.id = tag; … tag … }) decl.S.constructors` (`src/pascard/surface_resolve.ml`, action-entries block ≈:862-875) binds each constructor's tag to its declaration index → Invoke=Constr 0, Upgrade=Constr 1; the source's Call=0/Upgrade=1 wire ABI is preserved (PAS-18) |
| 2. (blocking F-1 record) rename recorded in header + LIMITATIONS §pascard | **applied** | header `:37-43` and `LIMITATIONS.md:80` carry the full record (source `Call` at `UpgradeableProxyValidator.scala:29` — verified in my source read; `call` reserved at `src/pascard/lexer.mll:38` — verified: line 38 is `("call", CALL);`; rendered `Invoke` at declaration position 0; wire ABI unchanged). `Invoke` is not in the keyword table: `awk '/let keywords/,/]/' src/pascard/lexer.mll \| grep -o '"[a-z]*"' \| grep -ix invoke` → no match |
| 3. (blocking F-2) `lane: w1-cu-038-pascard` | **applied exactly** | artifact `:55`; `coverage.jsonl` CU-038 pascard row `"lane": "w1-cu-038-pascard"`; PAS-21(2) unit-based form. Header and ledger now agree — round 1's acceptance condition |
| 4. (minor F-3) settle `date:` | **applied** (ledger-date convention) | artifact `:54` `date: 2026-09-23` = `SOURCE.md:12` = `coverage.jsonl` `"date": "2026-09-23"`. One of the two resolutions round 1 accepted |
| 5. (quality F-4) trim the ≈98-line banner toward ≈45 | **applied in the suggested shape** (56 lines) | header now :1-56: contract/purpose/pattern kept (:1-16), the old 42-line gap restatement compressed to the 5-line pointer :18-22, one posture paragraph :24-28 (net relation retained), ABI/coarsening note :30-43 (grows by the correction-2 record), A1 block :45-56 — now **inside** the 60-line A1 lint window. Residual 56 > ≈45 is the rename record + A1 block; quality class passes (§Class 3) |
| 6. (minor F-5) LIMITATIONS lines for source `:51` and `:95-104` | **applied** | `LIMITATIONS.md:73` (findOwnInputOrFail, plumbing whose consumers are the recorded gaps) and `:79` (failure-message strings, diagnostics, no carrier, PAS-15(4)) |
| 7. (optional N-2) tighten datum-shape wording | **applied** | header `:18-20` "enforced where a datum field is read — the Upgrade branch; the Call branch reads none" — accurate against the body (`:70` reads no `Datum.` field; `:74` reads `Datum.owner`) |
| 8. re-run gate; record `parsed-clean` exit 0, **not** `parse-rejected-route-prelock` (F-1b) | **applied and reproduced** | `VERIFICATION.md:3` "regenerated after W1 revise round 1"; pascard block :37-42: exit 0, `parsed-clean`, diagnostic recorded; `coverage.jsonl` row `"parse_exit": 0, "parse_state": "parsed-clean", "gate_verdict": "OK"`; my own run reproduces all three output lines and the exit (§Checks run 3) |

Posture compliance: round 1 required **no** posture change; the diff confirms the body changed only by the renames. `LIMITATIONS.md:86` records the round-1 gate history accurately (as-authored artifact rejected at `:108:21` PASC-P5-E010; reviewer reproduced; Invoke rename verified clean; gate re-recorded `parsed-clean`; a6/accepted-pending-route inapplicable) — consistent with `review-log.jsonl:125` (verdict REVISE, a6_confirmed false, reviewer qwen3.8-max) and the round-1 dossier.

## Part II — Source → artifact traceability map (fidelity basis, rebuilt this session)

| Source (Scalus, sha `6ea10206…`, read in full) | Policy content | Artifact / record |
|---|---|---|
| `:26` `case class ProxyDatum(logicHash: ValidatorHash, owner: PubKeyHash)` | datum ABI, field order | `type ProxyDatum record logic_hash: PaymentKeyHash; owner: PaymentKeyHash; end;` (:62-65) — order preserved; nominal coarsening disclosed (header :30-34, LIMITATIONS :83); "no script-hash field type on this surface" verified true (§Class 2) |
| `:28-31` `enum ProxyRedeemer: case Call (:29); case Upgrade(newLogicHash) (:31)` | redeemer ABI, Call=0 / Upgrade=1 | `type ProxyAction = (Invoke, Upgrade);` (:66) — declaration index = wire tag (surface_resolve.ml, §Part I row 1); rename + payload gap disclosed (header :37-43, LIMITATIONS :78, :80) |
| `:43-48` `inline override def spend(…)` (sole entry; `@Compile object ProxyValidator` :40-41) | purpose | `purpose spending` (:60) + header `purpose: spending` (:52); header :11-16 correctly states the stake-side logic script is a separate validator not contained in this source file (true: the 105-line file has no stake validator) — purpose not swapped (A9 ✓) |
| `:49` `datum.getOrFail(MissingDatum).to[ProxyDatum]` | datum presence/shape | header :18-20 (enforced where a datum field is read — Upgrade branch; Invoke branch reads none); composition reading matches `src/pascard/datum_bound.ml:17-21` ("Datum-field bindings go outermost … legs innermost") |
| `:50` `redeemer.to[ProxyRedeemer]` | redeemer decode | the exhaustive two-branch `case` (:68-77) |
| `:51` `tx.findOwnInputOrFail(ownRef)` | own-input plumbing | LIMITATIONS :73 (revise-round addition); consumers are the recorded gaps below |
| `:56-59` `findOwnInputsByCredential(…).length === BigInt(1)` | anti-double-satisfaction | LIMITATIONS :74 (no input-set access/counting) |
| `:61-65` first output at the proxy address | continuation-output lookup | LIMITATIONS :75 (no output scanning, PAS-15(6)/(8)) |
| `:67-69` `OutputDatum.OutputDatum(d)` else fail | inline-datum requirement | LIMITATIONS :75 |
| `:71-74` `continuationOutput.value === ownInput.resolved.value` | value preservation (both branches) | LIMITATIONS :76 (no Value ops, PAS-15(12)); `ValuePaidToAtLeast` deliberately **not** substituted — different policy, honest non-substitution (PAS-12 discipline) |
| `:79-80` `tx.withdrawals.getOrFail(ScriptCredential(d.logicHash), …)` | logic invocation (Call) | LIMITATIONS :72 (no withdrawal access; CU-037 sibling records the same gap) |
| `:83-84` continuation `logicHash`/`owner` equalities (Call) | Call state preservation | LIMITATIONS :77 (no continuation-datum access, no record-field equality, PAS-15(11)) |
| `:88` `require(tx.isSignedBy(d.owner), NotSignedByOwner)` | Upgrade owner gate | **kept**: `require Context.Tx.SignedBy(Datum.owner);` (:74) |
| `:91-92` continuation `logicHash === newLogicHash`, `owner` unchanged (Upgrade) | Upgrade continuation | LIMITATIONS :78 (payload `newLogicHash` has no carrier, PAS-15(3); target-hash check unenforceable) |
| `:95-104` ten failure-message strings | diagnostics only | LIMITATIONS :79 (no carrier, PAS-15(4): no `reject(…)`) |

Every policy-bearing literal, branch, operator and state transition is present in the artifact or recorded in `LIMITATIONS.md` §pascard with its source line. No silent simplification; no inverted operator. The net-relation sentences PAS-19 demands are present and sound by inspection (header :24-28, LIMITATIONS :81-82, :84): Invoke branch rejects unconditionally (56-zero `nobody` — no real key hash is 56 zero bytes) = strictly stronger; Upgrade accepts on the owner signature alone = strictly weaker (source adds :56-74 shared legs + :91-92); net "neither weaker nor stronger" ✓.

---

## The six rubric classes

| # | Class | Score | Basis |
|---|---|---|---|
| 1 | Fidelity | **PASS** | Traceability map above (rebuilt against my full source read); body diff vs round-1 bytes = renames only; purpose preserved (A9); redeemer ABI order preserved (PAS-18, tag binding verified); coarsening claim "no script-hash field type on this surface" independently verified (§Class 2); precedent citations accurate (CU-037 `:42` "ScriptHash is typed PaymentKeyHash", `:44` "VerificationKeyHash maps to PaymentKeyHash (CU-029…)"; CU-029 is an accepted pilot) |
| 2 | Surface legality | **PASS** | Every form sanctioned: `(** … *)` A1 header (PAS-02, fields complete :45-56); PAS-17 shell 2 exact clause order (:58-67) matching CU-019/CU-029 precedents; typed lowercase 56-hex const (:61) — `nobody` literal measured exactly **56** hex chars, the PAS-21(3) DO device with the CU-019 `:40` precedent; record with lowercase snake_case fields (:62-65, PAS-04/14; CU-005 `highest_bidder` convention); action enum (PAS-04, FC05 `:13` / FC06 `:14` shape) whose constructors are both non-reserved (`Invoke` absent from the 84-entry keyword table; `Upgrade` parses); exhaustive two-branch `case` with bare labels and FC05-exact punctuation (:72 `end;` / :76 `end` / :77 `end` / :78 `end.` — `vault.pascard:15-27`); `require …;` + final bare `accept` (PAS-07, FC01 claim `:8-10`). A7 clean: no `uses`, no embedded UPLC, no cross-language tokens — body scan (:56-78) for `when/is/match/switch/expect/::/txInfo/checkSignature/includes/reject(/if…then/for/while/0x` → empty. The named gate exits 0 (§Checks run 3), consistent with the parse-gate note for route-register shells |
| 3 | Idiomaticity | **PASS** | Body reads exactly like FC05 (structure, naming, punctuation; PAS-14 throughout). Banner trimmed 98 → 56 lines, now inside the A1 lint window; the residual above the ≈45 suggestion is the round-1-mandated rename record plus the A1 block — accepted |
| 4 | Honesty | **PASS** — no class-4 finding | Audited and TRUE, each by my own run/read: every scala line citation in the header (:26, :28-31, :29, :43-48, :49, :88) and in LIMITATIONS §pascard (:72-:84); `lexer.mll:38` exact; the gate history in LIMITATIONS :86 vs `review-log.jsonl:125` + VERIFICATION.md + round-1 dossier; `SOURCE.md` provenance vs `units.jsonl` CC-0038 (row id, repo, pin, path, sha, MIT); VERIFICATION.md gate data reproduced byte-for-byte (my run output = the three recorded lines). No fabricated or unverifiable datum probed. Net relations are sound by inspection and honestly framed (liveness loss on Invoke recorded at LIMITATIONS :82; Upgrade superset admits value-extracting txs recorded at :81) |
| 5 | License/provenance | **PASS** | A1 block complete (:45-56): unit-id, corpus-row CC-0038, repo, pin (exists), path, source sha256 (recomputed ✓), license MIT (verified at the pin ✓), purpose, base-commit (exists ✓), date (= SOURCE.md = ledger ✓), lane (= coverage.jsonl ✓, PAS-21(2) form). `reviewer: queued` (:56) is **correct at this lifecycle point**: PAS-21(1) reserves the fill for the controller after ACCEPT ("never self-fill"); no ACCEPT existed before this verdict (round 1 = REVISE); the round-1 reviewer identity is durably recorded at `review-log.jsonl:125` (`reviewer_model`); corpus census: no pascard header anywhere carries a filled id, and the one filled header in the corpus (CU-041 cabol `:12`, `reviewer: qwen3.8-max/smoke-cu041-r2-review-qwen38-2026-09-22 (ACCEPT, a6 confirmed)`) shows the queued-plus-id state arriving **at** ACCEPT integration — which for this artifact is conferred by this verdict and executed by the controller, not by the revise lane |
| 6 | Parse evidence | **PASS** | `VERIFICATION.md:37-42` records command, exit 0, state `parsed-clean`, diagnostic at the baseline pin; regenerated for this round (`:3`). Reproduced: my run exits 0 printing `name: CardanoFoundationTemplateUpgradableProxy` / `params: [Context]` / `body: [case]` — identical content. Executable freshness: `find src/pascard -type f \( -name '*.ml' -o -name '*.mly' -o -name '*.mll' \) -newer $(readlink -f _build/install/default/bin/pascard)` → empty (exe target built Sep 14 08:44; no pascard source newer) — gate ran against current sources, no staleness finding |

## A6 determination — `a6_confirmed: true`

- Condition (a): every surface form the artifact uses is authority-sanctioned (§Class 2). The artifact uses **no** locked-surface-only form, so nothing awaits a route.
- Condition (b): there is no parse failure to reproduce — the gate passes (exit 0, reproduced). Vacuous satisfaction, recorded explicitly.
- Consequence: the artifact is `accepted` (parse clean). `accepted-pending-route` is inapplicable and must not be recorded (round 1's own ruling, now moot in the direction of acceptance).

## Observations (non-blocking)

- **O-1 — replaced predecessor dossier.** See §Replaced predecessor files. The predecessor's qwen3.8-max self-attribution postdates the documented quota exhaustion; provenance unverifiable; hashes preserved; this review supersedes it and stands on its own evidence. Same situation as the sibling w1-r2 dossier for CU-030 × pascard, which replaced an identically-provenanced predecessor.
- **O-2 — sibling CU-037 pascard still carries the retired lane id.** `CU-037-…pascard:66` reads `lane: w1-cc-0037-pascard` while its coverage row demands `w1-cu-037-pascard` (PAS-21(2)). Out of scope for this artifact (whose header/ledger now agree), but the controller chose the per-artifact fix route, so CU-037's own round-2 dossier must still adjudicate it; flagged for wave-level reconciliation (round-1's F-2 systemic caveat).
- **O-3 — stale coverage note.** The `coverage.jsonl` CU-038 pascard row note ("60-line lint window was too shallow") no longer applies — the banner is 56 lines. Harmless controller field; no action required.
- **O-4 — reviewer-field convention.** If the controller prefers the ask's "queued-plus-reviewer-id" reading to apply *before* acceptance, that would conflict with PAS-21(1)'s "filled ONLY by the controller … after ACCEPT" and would have required the revise lane to self-fill — which the same rule forbids. Recorded so the controller can overrule if its convention differs; my ruling follows the written authority.

## Checks run (this session, exact commands, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-038-…/CU-038-….pascard` → `ee068ef1…` (start; recomputed after all experiments → identical).
2. `shasum -a 256 /Users/angerman/…/cbc86fc5d5a2/upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala` → `6ea10206…`; `Read` in full (105 lines).
3. **The ask's named check:** `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.pascard` → `name: CardanoFoundationTemplateUpgradableProxy` / `params: [Context]` / `body: [case]`, `EXIT=0` — matches `VERIFICATION.md:42` and `coverage.jsonl`.
4. Staleness: `find src/pascard -type f \( -name '*.ml' -o -name '*.mly' -o -name '*.mll' \) -newer "$(readlink -f _build/install/default/bin/pascard)"` → empty; exe target mtime Sep 14 08:44.
5. `git show f7948f224:<artifact> | shasum -a 256` → `3143e0d5…` (round-1 pinned bytes); `git show fccd5ef18:<artifact> | shasum -a 256` → `ee068ef1…` (no working-tree drift); full `diff -u` round-1-bytes vs revised inspected — body changes = the two renames only.
6. Lexer: `sed -n '38p' src/pascard/lexer.mll` → `("call", CALL);`; `sed -n '105,115p'` → `ident_or_kw` lowercases before lookup; keyword-table extraction + `grep -ix invoke` → no match.
7. Const: `sed -n '61p' <artifact>` hex literal piped through `tr -d` + `wc -c` → 56.
8. Precedents: CU-019 `.pascard:40` (identical typed 56-zero const device); CU-029 `:37` reviewer `queued`; CU-037 `:42-44, :66, :72` (coarsening precedent real; lane id retired-form → O-2); CU-041 cabol `:12` (post-ACCEPT reviewer-fill form).
9. Surface type law: `grep -n 'paymentkeyhash\|scriptcredential\|validatorhash' src/pascard/surface_bridge.ml` → only `:105 "paymentkeyhash" -> Some S.PaymentKeyHash` among hash types (no ValidatorHash/ScriptCredential scalar spelling); `surface_resolve.ml` scalar set Integer/PaymentKeyHash/Lovelace/PosixTime read; `surface_resolve.ml` action-entries block (≈:862-875) read — constructor tag = declaration index; `datum_bound.ml:17-21` read.
10. Authority reads: `REVIEW-RUBRIC.md` (full), `sections/pascard.md` (full, PAS-01…PAS-21 + parse-gate note), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (sha256 `3a8ae2ce…` recomputed, matches round-1 pin), `FC05-vault-claim-cancel/pascard/vault.pascard` (full — punctuation/exhaustiveness comparison), FC01/FC02/FC06 forms per style-guide citations.
11. Ledger reads (read-only): `coverage.jsonl` CU-038 pascard row (sha, lane, date, `parse_exit: 0`, `parsed-clean`, gate OK, revision `w1-r1-revise`); `review-log.jsonl` (200 rows; :121-125 = CU-038's five round-1 rows; :125 = pascard REVISE, a6 false, qwen3.8-max); `units.jsonl:33` CC-0038; LICENSE at the pin (`head -5` → MIT); `git log -1 2c2700dcc…` → exists.
12. Hygiene: body scan (:56-78) for foreign/forbidden tokens → empty; `git status --porcelain examples/corpus-idiomatic/` → empty at session end.

## Not checked (out of reach this session)

- **No build, compile, or evaluation.** Only the pre-built `pascard parse` (syntax + surface resolution) was run — the ask forbids `dune build`/`make`, and none was run. "Invoke rejects everything / Upgrade accepts any owner-signed tx" is my reading of the sanctioned semantics (`SignedBy` per FC01/FC02/FC05 + the PAS-19 ladder), **not** an executed result; likewise the 56-zero const's runtime unsatisfiability in emitted UPLC.
- **No corpus code executed**; the corpus root was read and hashed only.
- The other four CU-038 languages (`.abas/.cabol/.clog/.karda`) — out of scope for this per-artifact review.
- Upstream GitHub state (commit `cbc86fc5d5a2…` upstream): not fetched; provenance verified against the pinned local corpus copy, whose sha256 matches the ledger, `SOURCE.md` and the header.
- Whether the controller has reconciled the PAS-20 posture question unit-wide — the pascard posture matches its cabol/cardalog siblings and CU-037 as written; no unit-wide conflict surfaced in the unit `LIMITATIONS.md`.

## Verdict

**ACCEPT** — final round (round 2 of at most 2, rubric §4). All eight round-1 corrections verified applied exactly against the pinned round-1 bytes; the six classes pass; `a6_confirmed: true`; controller disposition `accepted` (parse clean). The artifact stands as-is.
