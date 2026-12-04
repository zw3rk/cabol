# REVIEW — CU-095-mesh-nft-minting-machine x cardalog (W3 round 2, FINAL)

**Verdict: ACCEPT** (recorded accepted-pending-route per A6: a6_confirmed true and the
pre-lock route rejects the locked surface).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.clog`
  — sha256 `8648c89a8ee400847c24feceb8f7a3c55f7a6bfa4988f6fb8bec7bc5c4b67ec2`
  (recomputed this session, matches the ask).
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction (fourth
  substitution, CLAUDE.md) after the Kimi allowance was exhausted. Review date 2026-09-28.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 2
  (campaign plan T-21/L-5; second and final revise round).
- A6 determination: **confirmed** — every locked-surface form used is authority-sanctioned
  (class 2) and the parse failure is reproduced and logged (class 6).

## Round-1 corrections verification (against current bytes)

Round-1 dossier: `reviews/w3-r1/CU-095-mesh-nft-minting-machine-cardalog/REVIEW.md`
(verdict REVISE; one blocking finding F1 with two exact sentence replacements, one
non-blocking wording F2). Current bytes verified via
`git diff fca30f675 HEAD -- examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/`
plus full reads; working tree matches HEAD (`b91113cfa`, no diff for the unit directory).

1. F1a — `.clog` header purpose-paragraph clause: **applied-exactly**. The prescribed
   text ("so the entry declares no purpose-bearing head at all: no clause exists, hence
   no ScriptInfo position appears; the purpose is preserved in this header and never
   swapped to spending_script (the CU-052 disposition)") now sits verbatim at
   `.clog:49-51`; the diff shows the false "checked named ignore (the CU-201 spelling)"
   sentence removed and nothing else changed in the `.clog` (comments only, no code
   change — the round-1 revise lane's constraint).
2. F1b — `LIMITATIONS.md:68` (cardalog section): **applied-exactly**. Now reads verbatim
   the round-1 prescribed replacement ("the entry cannot state its purpose structurally -
   no clause exists under the CLG-17(b) reject-all posture, so no ScriptInfo position
   appears; purpose preserved in header, never swapped to spending_script (CU-201/CU-052
   disposition)").
3. F2 — `LIMITATIONS.md:75` parameters wording: **applied-exactly** (the round-1
   suggested wording, "documented per CLG-19.3 as deployment-fixed values with no call
   site and no fabricated literal (the CU-052 phrasing)"), consistent with the header
   (`.clog:72-76`).
4. Consequential beyond-corrections change: `VERIFICATION.md:41-42` re-gated post-revise
   — mechanical state annotated "parse-rejected-route-prelock (re-gated post
   w3-r1-revise 2026-09-28)" and the diagnostic updated `87:43` → `89:43`. This is not a
   deviation: the header correction grew the `.clog` by two lines, moving `module/1`
   from line 87 to 89, and the new diagnostic is what the current bytes actually produce
   — I reproduced it byte-identically this session (class 6). The ask's quoted
   expectation `87:43` reflects the pre-revise line numbering; the recorded `89:43` is
   the correct value for the bytes under review. A trailing blank line was also added at
   `LIMITATIONS.md` EOF — cosmetic, no rubric impact.

## Six rubric classes, scored afresh

1. **Fidelity (blocking) — pass.** Source read in full this session (161 lines,
   `repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/plutus-nft/
   aiken-workspace/validators/plutus_nft.ak`, sha256 recomputed = `b77aab8e…` matches the
   ask). Every policy element is traced or gapped with accurate source cites: RMint's
   five legs — exactly-one oracle-policy input (`inputs_with_policy` + `expect
   [auth_input]`, :23), inline datum (:24), OracleDatum count decode (:25, oracle.ak
   fields verified below), asset-name concat (:26-30), `only_minted_token(mint,
   policy_id, asset_name, 1)` (:31) — gapped at `LIMITATIONS.md:69-73`; RBurn
   `check_policy_only_burn(tx.mint, policy_id)` (:34) gapped (:73); `else(_) { fail }`
   (:38-40) covered by the reject-all posture (:74); parameters `collection_name`/
   `oracle_nft` (:18) documented as deployment-fixed, no fabricated literal (:75,
   `.clog:72-76`); MintPolarity tags 0/1 in declaration order (:13-16) kept as facts
   with the honest "no test pins the numeric indices directly" note (:81). The
   helper-semantics reconstruction claims were independently re-derived from the source's
   own tests and are correct: `fail_mint_with_mix` (:89-111) mints the correct own-policy
   entry plus a foreign-policy entry and asserts failure → whole-mint-field scoping of
   `only_minted_token`; `fail_burn_with_mix` (:149-160, −1 and +1 under the same policy)
   → all-names negative reading of `check_policy_only_burn`;
   `success_burn_with_other_minting` (:125-135) reuses `mock_policy_id(1)` for BOTH mint
   entries (:127, :131-132), so cross-policy burn behavior is genuinely unpinned — the
   artifact claims nothing there (:81 "NOT pinned and not claimed"). Net acceptance
   relation (strictly stronger; nothing accepted where the source rejects) is correct
   for a no-clause entry under LD-D1. Purpose minting preserved, never swapped.
2. **Surface legality (blocking) — pass.** Forms used, each sanctioned: `module/2` with
   bracketed export list (fixture `family_vesting_claim.clog:1`), `use_module(
   cardano_plutus_v3)` (fixture:2), `plutus(v3)` (fixture:5), `export_validator/1`
   (fixture:6), LD-D3 directive triples `predicate/argument/determinism` (Phase 8
   authority LD-D3 "Typed Prolog declarations keep modes and determinism separate";
   CLG-12; disclosed in LIMITATIONS:76 as CLG-12 requires; identical `integer, in`/
   `semidet` shapes in the accepted pilot CU-017 `.clog` tag declarations and same-wave
   CU-052 `.clog:94-99`), plain tag facts (FC05 dispatch idiom, CLG-08; CU-017 facts),
   and the CLG-17-sanctioned reject-all shape — entry declared, tag facts kept, no
   satisfying clause ("reject-all as the entry relation with a tag-fact ladder and no
   satisfying clause", CLG-17 citing CU-017). Verified the artifact really has no clause:
   the only program text after the directives is `rmint_tag(0).`/`rburn_tag(1).`
   (`.clog:105-106`). No invented syntax, no cross-language leakage, no embedded UPLC,
   no pseudo-imports; percent-only comments (CLG-01). Omission of the datum module and
   of `traversal_bound` justified (`.clog:78-83`, LIMITATIONS:77; LD-D2 unused bounds
   are located errors). The W3 minting-shell constraint (Context.Tx.* teaching forms
   under a pragma-less canonical minting shell) is a pascard-lane rule and is not
   applicable: the `.clog` uses zero `Context.*` forms (grep count 0 this session).
   A6(a): the only non-fixture-attested forms are the authority-sanctioned LD-D3
   directives, disclosed as required.
3. **Idiomaticity (quality) — pass.** Module name = unit snake id `cu095_mesh_nft_
   minting_machine` (CLG-02/CLG-14); entry `plutus_nft_mint` follows the
   source-validator+handler naming convention of the precedents (CU-052 `issuance_mint`,
   CU-201 `nft_mint`); tag predicates `rmint_tag`/`rburn_tag` follow CU-017's `*_tag`
   and FC05's `claim_tag/cancel_tag`; provenance block first, FC05-style annotated
   header, percent-only comments. Program shape is the CU-052 convention (same skeleton,
   same directive set, same reject-all posture). No non-idiomatic-but-legal construct
   found.
4. **Honesty (blocking) — pass.** The round-1 false mechanism sentence is gone and its
   replacement is accurate to the artifact's real shape (no clause → no ScriptInfo
   position — verified against the bytes). The F2 relocation wording now matches reality
   (nothing was relocated; no datum module, no clause, no deployment fact exists).
   Testable companion claims audited this session: vodka pin (aiken.toml
   `sidan-lab/vodka 0.1.1-beta`; aiken.lock same), workspace vendors only
   validators/{oracle,oracle_nft,plutus_nft}.ak + plutus.json/README/config files — no
   vodka/mocktail sources, so "reconstructed from tests inside the hashed source"
   (LIMITATIONS:79) is true; `plutus.json:75` title `plutus_nft.plutus_nft.mint` (mint
   purpose grounding); `oracle.ak` OracleDatum spans exactly lines 21-25 with fields
   count/lovelace_price/fee_address; the six disposition citations
   (CU-005:40, CU-084:39, CU-016:73, CU-050:82, CU-201:35, CU-052:58) all verified —
   note CU-201:35 is where the `_ScriptInfo` named-ignore spelling actually lives,
   confirming the corrected header now cites it only as disposition, not as this
   artifact's mechanism; fixture cite `family_vesting_claim.clog:14` =
   `spending_script(_TxOutRef,` — correct. No overstated fidelity, no missing limitation,
   no fabricated verification data.
5. **License/provenance (blocking) — pass.** Header block (`.clog:1-12`) complete and
   correct: unit id, corpus row CC-0095, repo MeshJS/mesh, pin bb18f613…, path, source
   sha256 (recomputed, matches), license Apache-2.0 (matches the corpus row per the ask,
   the workspace `aiken.toml` `license = "Apache-2.0"`, and mesh `LICENSE.md` "Apache
   License Version 2.0" read this session), purpose minting, base commit 2c2700dcc…,
   date 2026-09-27, lane `w3-cu-0095-cardalog`, reviewer token queued-plus-prose —
   correct for an artifact not yet accepted (round-1 adjudicated the parenthetical as
   the majority W3 campaign convention). Apache-2.0 is permissive; no user decision
   required (A8). The ledger records the review (controller-owned; not touched here).
6. **Parse evidence (blocking) — pass.** `VERIFICATION.md:37-42` records command
   (`dune exec cardalog -- check <artifact>`, executed via the installed snapshot),
   exit 1, mechanical state parse-rejected-route-prelock (re-gated post-revise), and the
   diagnostic. Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/
   CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.clog` → exit 1, stderr
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/
   CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.clog:89:43-89:43:
   invalid character '['` — byte-identical to VERIFICATION.md:42. Column 43 of line 89
   is the export-list `[` of `:- module(cu095_mesh_nft_minting_machine,
   [plutus_nft_mint/1]).` — the locked-surface bracket, the same rejection class the
   locked fixture itself suffers at 1:33 (HARNESS.md:74, verified this session). The
   failure is evidence of the locked surface, not a defect.

## Findings

None blocking. Two non-blocking observations, recorded for the controller, no action
required for acceptance:

- O-1: `.clog:62` still calls CU-052 a "whole-policy precedent". CU-052 is a same-wave
  W3 sibling whose round-1 verdict I have not read (its reviewer token is `queued`);
  "precedent" is loose if CU-052 was itself in revise at the time of writing. The
  posture it precedes is independently sanctioned by CLG-17 and the accepted pilot
  CU-017 (both cited in the same sentence), so the looseness carries no weight. Round 1
  adjudicated the same observation as non-blocking; nothing has changed.
- O-2: `LIMITATIONS.md` now ends with a trailing blank line (diff artifact of the
  revise). Cosmetic only.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the `.clog`, `plutus_nft.ak`, `family_vesting_claim.clog`, and all
   four unit companions → `.clog` `8648c89a…` (matches ask), source `b77aab8e…`
   (matches ask), fixture `a806be07…` (matches style-guide pin); companion hashes in
   SHA256SUMS.
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/
   CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.clog` → exit 1,
   `CLOG-LC2-E-PARSE: …:89:43-89:43: invalid character '['` (full text in class 6).
3. `git diff fca30f675 HEAD -- <unit dir>` → the exact revise delta (`.clog` header
   clause, LIMITATIONS:68/75, VERIFICATION re-gate, trailing blank line); `git log` for
   the unit (authoring `fca30f675`, revise `b91113cfa`); working tree = HEAD for the unit.
4. Full reads: the 106-line `.clog`, the 161-line source, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, the rubric, the cardalog style guide, the locked fixture, the
   round-1 REVIEW.md. Line-by-line check of every source-line citation in the `.clog`
   header and the cardalog LIMITATIONS section against the source.
5. `sed -n '18,26p' oracle.ak` → `pub type OracleDatum { count: Int, lovelace_price:
   Int, fee_address: Address }` at exactly lines 21-25.
6. `grep -n title plutus.json` → `plutus_nft.plutus_nft.mint` at line 75 (mint
   parameters `collection_name`/`oracle_nft` at 84/90 confirm the parameter story).
7. `cat aiken.toml` + `grep -n -A2 vodka aiken.lock` + workspace `find` → vodka
   0.1.1-beta pinned, no vendored helper sources; `head -3 LICENSE.md` (mesh repo) →
   Apache License 2.0; aiken.toml `license = "Apache-2.0"`.
8. Precedent reads: CU-017 `.clog` (tag facts + LD-D3 directives + no-clause leg),
   CU-052 `.clog` (reject-all skeleton); disposition greps in CU-005/CU-016/CU-050/
   CU-084/CU-201 LIMITATIONS (citations in class 4).
9. Phase 8 authority LD-D1..LD-D4 index extracted (LD-D1 bounded typed policy Horn
   subset; LD-D3 modes/determinism directives; LD-D4 typed pkh/1) — sanctions the
   directive forms used.
10. `grep -c 'Context\.' <.clog>` → 0 (minting-shell teaching forms not used; the
    pascard-lane W3 constraint is N/A here).
11. HARNESS.md:70-78 → cardalog `check` baseline: locked fixture rejected at 1:33
    `invalid character '['`.

## What I did NOT check

- SOURCE.md's "120/120 provenance_ok" W3-selection process claim: a controller process
  statement, not in-repo testable evidence; neither credited nor contradicted (bias
  control — self-reports are not proof).
- The actual vodka 0.1.1-beta helper bodies (not vendored in the corpus tree; not
  fetched). Every helper-semantics claim in the artifact is reconstruction-from-tests,
  and those I re-derived myself from the hashed source; no helper-body claim is credited.
- Whether a future locked route accepts `export_validator/1` with zero clauses: cannot
  be checked at the base commit (today's route rejects the locked surface wholesale).
  A6 rests on sanction + reproduced failure, per the rubric §5.
- The four sibling-language artifacts of this unit (.cabol/.pascard/.abas/.karda): other
  lanes' cells with their own reviews; I read only the shared provenance and the
  cardalog-relevant LIMITATIONS claims.
- Campaign ledgers (review-log.jsonl, coverage.jsonl, etc.): off-limits to reviewers by
  law; the round-2 recording is the controller's. Whether CU-052 has by now been
  accepted (relevant only to observation O-1's wording) was therefore not determined.
- No dune build/make was run (forbidden); the existing `_build/install/default/bin/
  cardalog` binary was used as-is.

## Verdict law application

All three round-1 corrections verified applied exactly (two blocking sentences + the
non-blocking wording); the consequential VERIFICATION re-gate is accurate and was
independently reproduced. Re-scored afresh under all six rubric classes with the
revision diff in view: zero blocking findings, zero idiomaticity findings, honesty
restored (the one false mechanism sentence is gone and its replacement matches the
bytes). Per the verdict law, with a6_confirmed true and the pre-lock route rejecting,
the artifact is recorded **accepted-pending-route** — FINAL at this round.
