# W7 r2 FINAL senior review — CU-165-plinth-plutarch-comparison-sundaeswap-nf × pascard

**Verdict: ACCEPT** (all three round-1 corrections applied exactly; fresh scoring of all six rubric classes passes with zero blocking findings; recorded **accepted** — the artifact is route-register and the gate parses clean, so the accepted-pending-route branch does not arise)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted.
- Date of record: 2026-09-30 (review executed 2026-10-02, session date).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 2, final (plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.pascard`, sha256 `44a194a66cb06f1b6548d4916c5c0b98d1b75795da9bc121800333d0e97852fb` (verified this session, matches the ask and coverage.jsonl `artifact_sha256`; the r1 dossier's `34a80622…` is the pre-revision digest).
- Corpus source of record: `src/Settings/Contracts/Settings.hs` @ `e21532661107f5d4feb380f9b1dcdf3ddb3b023f` (seungheonoh/plinth-plutarch-comparison), sha256 `b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34` (verified this session), read in full (422 lines by `wc -l`; the r1 dossier's "423 lines" was a miscount — immaterial, the artifact makes no line-count claim).

---

## Round-1 corrections audit

1. **F1, correction 1 (LIMITATIONS.md:31, the MintsExactlyOne weakening record): applied-exactly.** The pascard "Token name" bullet now carries the r1 exact-correction text verbatim — "MintsExactlyOne() is weaker than pmintsExactlyOneToken only in the token-name pin and whole-mint exclusivity — the form pins the own policy (projected from ScriptInfo, src/backend/residual_sc_fragment.ml:1680-1688 at the base pin; CU-201 LIMITATIONS.md:58) and quantity 1; an asset minted under another policy passes the artifact and fails the source (Settings.hs:333-337), and any single token name other than 'settings' at quantity 1 passes the artifact and fails the source (:387)."
2. **F1, correction 2 (artifact :46-48): applied-exactly.** "…the one-shot form is faithful modulo the token-name pin and whole-mint exclusivity (the form itself pins the own policy from ScriptInfo and quantity 1)." — the r1 exact-correction text verbatim; the internally inconsistent "own-policy … pinning" phrasing is gone.
3. **F2 (artifact :9, stale directional pointer): applied-exactly.** The purpose key now reads "…the settings admin-update spending validator, **disclosed below** and not rendered per PAS-01 one-program-per-file; never swapped" — correct: the disclosure sits at :59-88, below the key block.

I also re-verified the corrections' **substance** independently (not just their presence): the surface form's doc comment at the base pin (`git show 2c2700d…:src/backend/residual_sc_fragment.ml`, the W10-D003/FC04 block) states exactly "under this script's own CurrencySymbol … exactly one TokenName at quantity exactly one … projected from ScriptInfo … Assets of unrelated policies are allowed and skipped … A second entry for our own policy is rejected rather than merged" (identical at HEAD, `src/backend/residual_sc_fragment.ml:1695-1714` region); Settings.hs:333-336 (`pelimList (\_ _ -> pconstant False)` on non-empty `rest`) rejects any second mint entry; :345-348 pins name and quantity 1; :387 is exactly `# pconstant (TokenName "settings")`. The corrected record is accurate in both directions (weaker on name-pin and whole-mint exclusivity; own-policy pin and quantity-1 present in the form).

---

## A6 determination

**a6_confirmed = true.** Every form the artifact uses is authority-sanctioned, and the parse run is reproduced and logged (the artifact is route-register and parses clean, so there is no failure to reproduce — the successful gate is the logged evidence):

- Shell is FC04-exact: `program PlinthPlutarchComparisonSundaeswapNf;` / `params Context` / `purpose minting` / `begin` / two `require`s / bare `accept` / `end.` — compared this session against `examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:1-8` (`program FamilyOneShotMint; params Context / purpose minting / begin … end.`). PAS-17(2) params-before-purpose, no era clause; `purpose minting` sanctioned by PAS-03 (FC04:3) and PAS-17(4)'s CU-201 precedent.
- `require Context.Tx.MintsExactlyOne();` and `require Context.Tx.AuthoritySpent(<64-hex>, 0);` — PAS-11 (FC04:5-6). Literal verified byte-level: exactly 64 chars, all `'0'` — PAS-14 bare-lowercase-hex form; the all-zero placeholder is the disclosed PAS-21(3) instantiation-template spelling with accepted precedent CU-137 (`CU-137-plutus-apps-use-case-currency.pascard`, `require Context.Tx.AuthoritySpent("0000…", 0);`, read this session).
- Code body carries no `uses`, no era clause, no `const`/`type`/`var`, no `reject`, no `if`, no loops, no compound conditions (grep this session) — no invented syntax, no cross-language leakage, no dossier-only forms (PAS-15 clean).
- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`): zero occurrences of `MintsExactlyOne`/`AuthoritySpent` — nothing there contradicts the route-register forms; the style guide's FC04 sanction governs.
- Parse gate reproduced by me from `/Users/angerman/Projects/zw3rk/cabol`: `_build/install/default/bin/pascard parse <artifact>` → **exit 0**, output `name: PlinthPlutarchComparisonSundaeswapNf` / `params: [Context]` / `body: [require; require; accept]` — exactly VERIFICATION.md's recorded exit/state/diagnostic.

## Six rubric classes (scored afresh)

1. **Fidelity (blocking): PASS.** The rendered policy traces conjunct-for-conjunct: source conjunct (1) `pmintsExactlyOneToken` :329-358 → `MintsExactlyOne()` with the now-accurate weakening record (LIMITATIONS :31); (2) `spendsBootUtxo` :389-396 → `AuthoritySpent` over the disclosed CU-137 placeholder (no literal invented — the source's `bootUtxo` is a script parameter, :408-409, and fixes no output reference; fail-closed on the placeholder instance, disclosed header :49-55 + LIMITATIONS :33); (3) `paysToSettingsScript` :397-398 → dropped and recorded (LIMITATIONS :32, gaps 6/8), never silenced. The unrendered spending half (`psettingsValidator` :294-323 + both admin-update checkers) is disclosed in full in the header :59-88 with accurate cites — every one re-checked this session against the source (:299-313 continuing output, :308 value-unchanged, :309-310 noMint, :198-225 / :231-288 freeze conjuncts, :107-126 Before/After, :127-129 ScriptWit, SettingsState.hs:27-46 MultisigScript with tags 0-6, :75-84 redeemer ABI with `('SettingsAdminUpdate, 0)`/`('TreasuryAdminUpdate, 1)`). Net acceptance relation stated per PAS-19 (LIMITATIONS :34). Purpose never swapped; the mint-leg subject selection is grounded (README.md:15 — read this session, it is exactly the SundaeSwap NFT → Minting row — plus the T-27 fragment-only ESCALATE, `reviews/dispositions-t27/fragment-only/REVIEW.md:89-114`, read this session, and units.jsonl's W7 selection note). No silent simplification found.
2. **Surface legality (blocking): PASS.** FC04-exact shell (see A6); PAS-11 forms; PAS-14 literal; PAS-21(3) disclosed placeholder; PAS-07 punctuation exact (each `require … ;`, final bare `accept`, `end.` + newline); PAS-02 single leading `(** … *)` comment opening at byte 0 with one `*)` terminator, no foreign comment forms (byte-checked: no `--`/`#`/`//` lines).
3. **Idiomaticity (quality): PASS with note.** Reads like FC04. Guard order follows the source's conjunct order (mint first, boot second) rather than FC04's canonical order (AuthoritySpent first) — permitted (no style rule pins guard order), fidelity-positive; carried over unchanged from r1, where it was already judged acceptable. Program name PascalCase from the unit slug (PAS-14).
4. **Honesty (blocking): PASS.** Every testable claim audited true this session: artifact sha `44a194a6…`; source sha `b99020a6…`; sibling SettingsState.hs sha `cfe2642dd2a7a85a782445c531ad16cbc35b4109b4cb63fac0e07f0d8592a3ca` (matches the disclosed `cfe2642d…` prefix); the parse gate; all source line cites; README:15 mapping; CU-201 LIMITATIONS.md:58 ("MintsExactlyOne pins the current policy id, exactly one name, and quantity 1 but accepts any name" — present verbatim); CU-144 LIMITATIONS.md:61 (the "no datum-held signer-set form" analysis the header cites — exists); no LICENSE file in the pinned snapshot (`find -maxdepth 2 -iname '*license*'` → none) while `plinth-plutarch-paper-code.cabal:5` declares `license: BSD-3-Clause`; T-27 ESCALATE quote accurate. The r1 F1 inaccuracy is repaired exactly and truthfully; the revision introduced no new inaccurate claim that I could find.
5. **License/provenance (blocking): PASS.** All 12 A1 header fields present at the file top in canonical order and verified against `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (row CU-165: contract_id CC-0165, repo, commit, path, sha256, license BSD-3-Clause) and `coverage.jsonl` (lane `w7-cu-0165-pascard`, date 2026-09-30, base pin). `reviewer: queued (a senior review is pending; you never self-accept)` — queued-plus-prose, correct for this round on an unaccepted artifact (state `revise-needed` in coverage). The W7 user-ruling-promotion license caveat is disclosed in LIMITATIONS :37 with honest sourcing ("the value is the catalogue record, not verified against license text") plus independent corroboration (cabal:5); per the ask I judged the disclosure only — it is complete and accurate. The ledger records the r1 review (`review-log.jsonl`, review_id `w7-r1-…`, REVISE, glm-5.3).
6. **Parse evidence (blocking): PASS.** VERIFICATION.md records the command, exit 0, parsed-clean, first diagnostic `name: PlinthPlutarchComparisonSundaeswapNf`; I reproduced all of it exactly. The controller r1 gate note is present and matches coverage.jsonl's `controller_fix` field; the lane's "parse gate not run by lane" disclosure (LIMITATIONS :35) is honest and consistent with controller-owned verification.

## Findings

None blocking. Non-blocking observations (no action required; recorded for the controller):

- LIMITATIONS :34's net-relation sentence names "unpinned token name and missing conjunct 3" as the weakeners; the whole-mint exclusivity weakening (unrelated-policy bundling) is recorded in full detail at :31 but not restated in the :34 summary. The summary is not false and the aggregate "neither weaker nor stronger" remains correct; non-blocking.
- The `pvalueWithoutLovelace` cite reads `:160-171` (header :63, LIMITATIONS :25); the function spans :160-172 (`entries` argument on the final line). Off-by-one at the end boundary only; the cite identifies the function unambiguously. Non-blocking.
- Unit-level posture divergence across the five languages (adabasic built the spending leg; karda registers only the spending entry; cardalog is whole-policy fail-closed; cabol/pascard render the mint leg) is disclosed per language — per the W7 review instruction this is a controller reconciliation item, not a per-cell defect.
- Guard order deviates from FC04's canonical order to follow the source's conjunct order — permitted, fidelity-positive (unchanged from r1).

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `44a194a66cb06f1b6548d4916c5c0b98d1b75795da9bc121800333d0e97852fb` (matches ask + coverage.jsonl).
2. `shasum -a 256` corpus source → `b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34` (matches ask + units.jsonl); `wc -l` → 422.
3. Read Settings.hs in full; re-verified every header/LIMITATIONS source-line cite (list under class 1).
4. `_build/install/default/bin/pascard parse <artifact>` → exit 0, `name: PlinthPlutarchComparisonSundaeswapNf`, `params: [Context]`, `body: [require; require; accept]`.
5. r1 exact corrections vs current bytes: LIMITATIONS.md:31 (verbatim), artifact :46-48 (verbatim), artifact :9 ("disclosed below") — all applied-exactly.
6. `git show 2c2700d…:src/backend/residual_sc_fragment.ml` (W10-D003 block) + HEAD read — the corrected weakening record's factual basis.
7. `sed -n '20,50p'`/`'70,90p'` + `shasum` on SettingsState.hs → `data MultisigScript` :27 (tags 0-6 through :46), `data SettingsRedeemer` :75 (indices at :82-83), sha `cfe2642d…`.
8. units.jsonl CU-165 row (python json extract) — all header fields match; promotion + W7 subject-pin notes corroborated.
9. coverage.jsonl CU-165×pascard row + review-log.jsonl r1 entry — sha, lane, controller_fix, r1 REVISE provenance all consistent.
10. README.md:1-25 at the pinned snapshot — line 15 is exactly the SundaeSwap NFT → Minting row.
11. CU-201 `LIMITATIONS.md` pascard section (:58 area) and CU-137 `.pascard` tail read — both precedent cites verified as quoted.
12. CU-144 `LIMITATIONS.md:41,52,61` — the cited "bars a datum-held signer set" analysis exists.
13. `find -maxdepth 2 -iname '*license*'` at the pinned repo → none; `grep '^license:' *.cabal` → `BSD-3-Clause` (line 5).
14. T-27 `reviews/dispositions-t27/fragment-only/REVIEW.md:85-118` read — the ESCALATE and README:15 quote corroborated.
15. FC04 canonical example + locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` read; shell compared form-by-form.
16. Byte hygiene: literal 64 chars all `'0'`; one `(**` at byte 0, one `*)`; no foreign comment lines; file ends `end.` + newline; code body free of `uses`/era/`const`/`type`/`var`.
17. Phase 8 authority grepped for `MintsExactlyOne|AuthoritySpent` → 0 hits (nothing contradicting; no sanction needed beyond FC04/PAS-11).

## What I did NOT check

- No `dune build` / `make` (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard` was used as directed.
- No byte-diff of the pre-revision vs revised artifact from git (the revision's deltas were established by reading the current bytes in full against the r1 dossier's exact corrections and re-verifying every claim independently).
- The four sibling language cells were not reviewed beyond what SOURCE.md/LIMITATIONS.md claims bear on this cell; posture divergence is reported as a reconciliation item only.
- The underlying license ruling is user-settled (2026-09-23 'all' promotion) — only the disclosure was judged, per the ask.
- The residual-sc-fragment lowering chain beyond the doc comment and the W10-D003 block (no behavioral test of the form was run; the semantic record rests on the surface's own documented contract plus the CU-201 accepted precedent).
- Corpus code was never executed; corpus tree was only read.
