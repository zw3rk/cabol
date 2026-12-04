# W7 r1 senior review — CU-165-plinth-plutarch-comparison-sundaeswap-nf × pascard

**Verdict: REVISE** (two repairable findings, exact corrections below; code body itself faithful and surface-legal; no honesty fabrication → not REJECT)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30 (review executed 2026-10-02, session date).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 1 (plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf/CU-165-plinth-plutarch-comparison-sundaeswap-nf.pascard`, sha256 `34a8062203cf2afad260929e571d90e8eb6fd6915d2a66440a158fe07ef84aaf` (verified this session).
- Corpus source of record: `src/Settings/Contracts/Settings.hs` @ `e21532661107f5d4feb380f9b1dcdf3ddb3b023f` (seungheonoh/plinth-plutarch-comparison), sha256 `b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34` (verified this session), read in full (423 lines).

---

## A6 determination

**a6_confirmed = true.** Every form the artifact uses is authority-sanctioned and the parse run was reproduced and logged:

- Shell is FC04-exact (`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard`, read this session): `program N;` / `params Context` / `purpose minting` / `begin` … `accept end.` — PAS-17(2) params-before-purpose, no era clause; `purpose minting` sanctioned by PAS-03 (FC04:3).
- `require Context.Tx.MintsExactlyOne();` and `require Context.Tx.AuthoritySpent(<64-hex>, 0);` — PAS-11 (FC04:5-6). Literal is exactly 64 lowercase hex zeros (counted this session) — PAS-14 hash-literal form; the zero placeholder is the disclosed PAS-21(3) instantiation-template spelling with accepted precedent CU-137 (`.pascard` `AuthoritySpent("0000…", 0)`; coverage.jsonl state `accepted`, W3 round 1, reviewer glm-5.3).
- Parse gate reproduced by me: `_build/install/default/bin/pascard parse <artifact>` from the repo root → **exit 0**, output `name: PlinthPlutarchComparisonSundaeswapNf` / `params: [Context]` / `body: [require; require; accept]`. Matches VERIFICATION.md's recorded exit 0 / parsed-clean / diagnostic. No failure to reproduce; the artifact is route-register (expected to parse per the style-guide parse-gate note), so the accepted-pending-route branch does not arise.

## Six rubric classes

1. **Fidelity (blocking): REVISE** — finding F1 ( inaccurate recording of the mint-guard weakening; see below). The rendered policy itself traces correctly: source conjuncts (1) `pmintsExactlyOneToken` :329-358, (2) `spendsBootUtxo` :389-396, (3) `paysToSettingsScript` :397-398 → artifact requires (1) as `MintsExactlyOne()` and (2) as the disclosed CU-137 placeholder template; (3) dropped and recorded (LIMITATIONS gaps 6/8). The unrendered spending half (psettingsValidator :294-323 + both admin-update checkers) is disclosed in full with accurate line cites — every cite I checked resolves (:299-313, :308, :309-310, :160-171, :198-225, :218-221, :231-288, :269-278, :107-129). Purpose never swapped; subject selection (mint leg) is grounded in README.md:15 (`| [SundaeSwap NFT](./src/Settings) | Minting | … | Minting of authorizing NFT |`, read this session) and the T-27 fragment-only review (which ESCALATEd exactly this pin; `reviews/dispositions-t27/fragment-only/REVIEW.md:89-114`). No silent simplification found.
2. **Surface legality (blocking): PASS.** FC04-exact shell, PAS-11 forms, PAS-14 literal, PAS-21(3) disclosed placeholder, bare final `accept` (PAS-07), single leading `(** … *)` comment (PAS-02) with no foreign comment forms (checked byte-level: one `*)`, opens at byte 0, no `--`/`#`/`//` lines). No invented syntax, no cross-language leakage, no dossier-only forms.
3. **Idiomaticity (quality): PASS with note.** Reads like FC04. Guard order follows the source's conjunct order (mint first, boot second) rather than FC04's canonical order (AuthoritySpent first) — permitted, fidelity-positive; no style rule pins guard order. Program name PascalCase from the unit slug (PAS-14).
4. **Honesty (blocking): REVISE (F1), not REJECT.** Every testable mechanical claim reproduced true: both sha256 digests, the parse gate, header fields vs units.jsonl, README:15 mapping, SettingsState.hs ABI cites (:27 `data MultisigScript`, :75-84 `SettingsRedeemer` with `('SettingsAdminUpdate, 0)`/`('TreasuryAdminUpdate, 1)`, sibling sha `cfe2642dd2a7…`), the no-LICENSE-file disclosure (corroborated: no `*license*` at repo root, while `plinth-plutarch-paper-code.cabal:5` declares `license: BSD-3-Clause` at the pinned commit). F1 is an inaccurate weakness characterization — the *conservative* direction (it overstates the artifact's weakness, understates fidelity), so it is not the rubric's REJECT case (overstated fidelity / fake data); it is a repairable wrong record.
5. **License/provenance (blocking): PASS.** All 12 header fields present and verified against `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (row CU-165): unit-id, corpus-row CC-0165, repo, commit, path, sha256, license BSD-3-Clause, base-commit 2c2700d…, date 2026-09-30, lane `w7-cu-0165-pascard`, reviewer `queued` — correct for a first review round per PAS-21(1) and the ask. W7 user-ruling promotion license caveat is disclosed in LIMITATIONS; per the ask I judged the disclosure only (the license question is user-settled 2026-09-30).
6. **Parse evidence (blocking): PASS.** VERIFICATION.md records the command, exit 0, parsed-clean, first diagnostic `name: PlinthPlutarchComparisonSundaeswapNf`; I reproduced it exactly. The controller r1 gate note is present and matches the coverage row's `controller_fix` field.

## Controller gate-fix audit (disclosed fix)

Final bytes audited independently: the 12-key block sits at the file top in canonical A1 order (unit-id, corpus-row, repo, commit, path, sha, license, purpose, base-commit, date, lane, reviewer — the PAS-02/A1 listing order), terminator `*)` at prose end (:101), values all match units.jsonl, and the arrangement is consistent with W7 sibling CU-161 (keys at top). I could not diff pre-fix vs post-fix bytes: the artifact has a single commit (0851e64b7) that already contains the fixed bytes and the working tree is clean — no pre-fix version exists in git. The fix's *substance* is comment-position only as far as final-byte coherence shows, **but** it introduced finding F2: a directional reference inside the moved block now points the wrong way. The fix is otherwise preserved faithfully.

## Findings

### F1 (blocking → REVISE) — the recorded weakening of `MintsExactlyOne()` is wrong on two axes

The surface's own semantics (at the campaign base pin and at HEAD) state: *"accept iff, under this script's own CurrencySymbol, the transaction mints exactly one TokenName at quantity exactly one. The policy is projected from ScriptInfo… Assets of unrelated policies are allowed and skipped… A second entry for our own policy is rejected rather than merged"* — `src/backend/residual_sc_fragment.ml:1680-1688` at 2c2700d (verified via `git show 2c2700d…:src/backend/residual_sc_fragment.ml`); current HEAD `src/backend/residual_sc_fragment.ml:1700-1714`. The accepted pilot precedent states the same: CU-201 `LIMITATIONS.md:58` — "MintsExactlyOne pins the current policy id, exactly one name, and quantity 1 but accepts any name".

Against that:

- **LIMITATIONS.md:31** (pascard section): "MintsExactlyOne() is weaker than pmintsExactlyOneToken's own-policy/name/quantity-1 pinning (one other asset, **or 2+ 'settings', passes the artifact, fails the source)**". The "2+ 'settings'" example is false: a 2+ quantity of 'settings' (or any second own-policy token entry) fails `MintsExactlyOne` (quantity pinned to exactly one; second own-policy entry rejected). Only the "one other asset" (unrelated-policy) half is true — the source's outer `pelimList` (Settings.hs:333-337, `\_ _ -> pconstant False` on `rest`) rejects any second mint entry, while the form allows/skips other policies. The lead-in "weaker than … own-policy … pinning" also misleads: own-policy pinning is present in the form.
- **Artifact header :46**: "the one-shot form is faithful modulo **the token-name and own-policy pinning** (recorded below)". The own-policy pin is present (projected from ScriptInfo — in the minting context semantically identical to the source's `cs #== expectedCs`, Settings.hs:340, where `expectedCs` is the `PMintingScript ownPolicyId` from ScriptInfo, Settings.hs:419-421). The artifact's own net-relation sentence (:92) states the correct weakening pair — "the unpinned token name and the unrenderable conjunct (3) weaken it" — so the comment is internally inconsistent, with the mapping sentence on the wrong side.

Direction of error: overstates weakness (conservative), so not REJECT — but LIMITATIONS accuracy is the honesty anchor of this campaign, and a false passes-the-artifact example is a wrong fidelity record.

**Exact corrections:**
1. LIMITATIONS.md:31 → "MintsExactlyOne() is weaker than pmintsExactlyOneToken only in the token-name pin and whole-mint exclusivity — the form pins the own policy (projected from ScriptInfo, src/backend/residual_sc_fragment.ml:1680-1688 at the base pin; CU-201 LIMITATIONS.md:58) and quantity 1; an asset minted under another policy passes the artifact and fails the source (Settings.hs:333-337), and any single token name other than 'settings' at quantity 1 passes the artifact and fails the source (:387)."
2. Artifact :46 → "…the one-shot form is faithful modulo the token-name pin and whole-mint exclusivity (the form itself pins the own policy from ScriptInfo and quantity 1)".

### F2 (minor → fold into the same revise round) — controller-fix-introduced stale pointer

Artifact :9 (purpose key): "…psettingsValidator :294-323, the settings admin-update spending validator, **disclosed above** and not rendered…". After the controller's r1 relocation of the key block to the file top, the disclosure sits **below** (:58-101, "Unrendered spending entry…"); pre-fix (prose-then-keys) "above" was correct. **Exact correction:** :9 "disclosed above" → "disclosed below". (The controller gate note does not mention this side effect; the fix otherwise preserved the lane's record — all values verified.)

### Non-blocking notes (no action required)

- Guard order deviates from FC04's canonical order to follow the source's conjunct order — permitted, fidelity-positive.
- Unit-level posture divergence: adabasic built the dual-purpose source as spending while pascard/cabol render the mint leg (karda: spending entry, no mint entry; cardalog: both, fail-closed). All five disclosed their choice; per the W7 review instruction this is a controller reconciliation item, not a per-cell defect.
- LIMITATIONS cites a "CU-144 analysis" barring a datum-held signer set; I did not independently pull CU-144 — the conclusion is consistent with PAS-15 gaps 3/6/7/9 and was not credited as proof.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `34a80622…` (matches ask + coverage.jsonl `artifact_sha256`).
2. `shasum -a 256` corpus source → `b99020a6…` (matches ask + units.jsonl).
3. Read Settings.hs in full (423 lines); verified every header/LIMITATIONS source-line cite listed under class 1.
4. `_build/install/default/bin/pascard parse <artifact>` → exit 0, `name: PlinthPlutarchComparisonSundaeswapNf`, `params: [Context]`, `body: [require; require; accept]`.
5. Header 12 fields vs `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (CU-165 row) — all match.
6. README.md:15 subject mapping read at the pinned snapshot.
7. SettingsState.hs: `grep -n` for `data MultisigScript` (:27), `data SettingsRedeemer` (:75), index entries (:82-83); `shasum -a 256` → `cfe2642d…`.
8. License: `grep ^license *.cabal` at the pinned commit → BSD-3-Clause; `find -maxdepth 1 -iname '*license*'` → none.
9. `MintsExactlyOne` semantics: `git show 2c2700d…:src/backend/residual_sc_fragment.ml` (:1680-1694) and HEAD (:1700-1714); lowering chain `v2_teaching_core.ml:306` → `F.minting_exactly_one_token`; precedent CU-201 `LIMITATIONS.md:58-59`; CU-137 artifact + coverage state (`accepted`, W3 r1).
10. FC04 canonical example read and shell-compared byte-for-byte.
11. Byte hygiene: literal is 64 chars, all `'0'`; one `(** … *)` comment opening at byte 0; no `--`/`#`/`//` lines; file ends `end.` + newline.
12. Git: `git log`/`git status` on the artifact — single commit 0851e64b7, clean tree (on-disk = HEAD = post-fix bytes).
13. T-27 dispositions `fragment-only/REVIEW.md:89-114` read — corroborates the header's T-27 citation.
14. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) grepped for pascard surface decisions — nothing contradicting the route-register forms used here.

## What I did NOT check

- No `dune build` / `make` (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard` binary was used as directed.
- No diff of pre-fix vs post-fix artifact bytes (no pre-fix version exists in git — single commit already contains the fixed bytes).
- The four sibling language cells were not reviewed beyond what SOURCE.md/LIMITATIONS claims bear on this cell; their posture divergence is reported as a reconciliation item only.
- The CU-144 cited analysis was not independently retrieved (see note above).
- The underlying license ruling is user-settled (2026-09-30) — only the disclosure was judged, per the ask.
- Corpus code was never executed; corpus tree was only read.
