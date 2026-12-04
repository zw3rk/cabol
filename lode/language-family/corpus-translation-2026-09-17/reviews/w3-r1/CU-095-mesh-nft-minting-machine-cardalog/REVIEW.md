# REVIEW — CU-095-mesh-nft-minting-machine x cardalog (W3 round 1)

**Verdict: REVISE** (one exact documentation correction; artifact code and posture stand)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.clog`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- Review date: 2026-09-27 (review executed 2026-09-28 session). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1 (campaign plan T-21).
- A6 determination: **confirmed** — every locked-surface form used is authority-sanctioned
  (details under class 2) and the parse failure is reproduced and logged (class 6).

## Findings

### F1 (blocking — documentation accuracy; the REVISE cause)

The artifact header and the cardalog LIMITATIONS section claim a mechanism that does not
exist in the artifact:

- `CU-095-mesh-nft-minting-machine.clog:49` — "so the ScriptInfo position stays a checked
  named ignore (the CU-201 spelling)."
- `LIMITATIONS.md:68` (cardalog section) — "Minting purpose has no locked head constructor
  (would-be minting_script/1): ScriptInfo kept a checked named ignore, never swapped to
  spending_script (CU-201/CU-052 disposition)"

Reality: the artifact takes the CLG-17 rung-(b) reject-all posture and defines **no clause**
for the entry at all — `grep -n 'ScriptInfo\|script_context\|plutus_nft_mint'` on the
artifact returns only header comment line 49 and the declarations at `:87` (module/2) and
`:91` (`:- export_validator(plutus_nft_mint/1).`); the only program text after the
directives is the two tag facts `rmint_tag(0).` / `rburn_tag(1).` (`:103-104`). With no
clause there is no `script_context/3` term and no `_ScriptInfo` position anywhere. The
"CU-201 spelling" is real only in CU-201, which has an entry clause head
`nft_mint(script_context(_TxInfo, _Redeemer, _ScriptInfo)).`
(`CU-201-nft-mint/CU-201-nft-mint.clog:63-66`) — a different (fail-open) posture. CU-052,
the same-shape same-wave sibling, phrases it correctly: "the entry cannot state its
purpose structurally; purpose preserved in header, never swapped to spending_script"
(`CU-052-cip-113-programmable-tokens-core/LIMITATIONS.md`, cardalog section) — CU-052
claims no ignore either, so citing it for the ignore spelling is also imprecise.

Materiality, judged honestly: the false sentence is not an overstated fidelity claim (the
gaps are fully recorded and the net acceptance relation "strictly stronger — every context
rejects ... nothing is accepted where the source rejects" at `.clog:62-68` is correct for a
no-clause entry under LD-D1), not a missing limitation, and not fabricated verification
data — so it is **not** in the rubric's REJECT categories for class 4. It is wrong header/
companion data (rubric class 5 family), and it errs in the unsafe-to-believe direction: a
reader crediting it would think an accepting CU-201-style head exists when the artifact in
fact rejects everything. The header's own posture paragraph (`.clog:57-61`, "NO clause
selects either") contradicts it, so the correction is purely editorial.

**Exact correction for the revise lane** (comments only; no code change):

- `.clog:43-49`, replace the final clause of the purpose paragraph with the CU-052
  phrasing adapted to this unit, e.g.: "... - so the entry declares no purpose-bearing
  head at all: no clause exists, hence no ScriptInfo position appears; the purpose is
  preserved in this header and never swapped to spending_script (the CU-052 disposition)."
- `LIMITATIONS.md:68`, replace with: "Minting purpose has no locked head constructor
  (would-be minting_script/1): the entry cannot state its purpose structurally - no
  clause exists under the CLG-17(b) reject-all posture, so no ScriptInfo position appears;
  purpose preserved in header, never swapped to spending_script (CU-201/CU-052
  disposition)".

### F2 (minor wording, non-blocking, fold into the same revise)

`LIMITATIONS.md:75` — "Parameters collection_name (ByteArray) and oracle_nft (PolicyId)
relocated per CLG-19.3: no call site, no literals fabricated". Nothing is relocated: there
is no datum module, no clause, and no deployment fact for the parameters, hence no
relocation target. The artifact header states it correctly (`.clog:70-74`: "they have no
cardalog call site here - values are fixed at deployment and no literal is fabricated").
Suggested wording: "documented per CLG-19.3 as deployment-fixed values with no call site
and no fabricated literal (the CU-052 phrasing)".

### Observations (no finding)

- Reviewer token `.clog:12` reads `queued (a senior review is pending; you never
  self-accept)`. The ask's rule says plain `queued` is correct for a round-1 artifact; the
  parenthetical adds no reviewer id and no self-acceptance, and it is the majority W3
  cardalog spelling (census across all 82 corpus-idiomatic `.clog` artifacts: 37 carry the
  parenthetical form — 20 w3, 9 w2, 8 w1 — vs 44 plain `queued`; W1/W2 are prior-wave
  accepted precedent per the ask). Recorded as campaign convention, not a deviation.
- `.clog:61` cites "CU-052 whole-policy precedent" — CU-052 is a same-wave W3 artifact
  (`w3-cu-0052-cardalog`, reviewer `queued`), not an accepted prior-wave precedent. The
  posture it precedes is independently sanctioned by CLG-17 ("reject-all as the entry
  relation with a tag-fact ladder and no satisfying clause") and by the accepted pilot
  CU-017 inexpressible-leg pattern (`CU-017...clog:52,59-65`), both also cited in the same
  sentence, so the citation looseness carries no weight.
- Lane id `w3-cu-0095-cardalog` matches the uniform per-wave convention (w3-cu-NNNN-cardalog
  x23 in the census); CLG-19.2's `wave-<unit-slug>-cardalog` formula is realized campaign-
  wide as the `<wave>-cu-<NNNN>-cardalog` scheme.

## Six rubric classes

1. **Fidelity (blocking) — pass.** Source read in full (161 lines,
   `repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/plutus-nft/
   aiken-workspace/validators/plutus_nft.ak`). Every policy element is traced or recorded:
   RMint's five legs (exactly-one oracle-policy input :23, inline datum :24, OracleDatum
   count decode :25, asset-name concat :26-30, only_minted_token :31) and RBurn
   (:34) as gapped (`LIMITATIONS.md:69-73`); `else(_) { fail }` (:38-40) covered by
   reject-all; parameters (:18) deployment-fixed with no call site and no fabricated
   literal; MintPolarity tags 0/1 in declaration order (:13-16) kept as facts with the
   honest "no test pins the numeric indices directly" note (`LIMITATIONS.md:81`). Every
   source line number cited in the header/LIMITATIONS was checked against the file and is
   accurate, including oracle.ak:21-25 (verified in the corpus workspace:
   `pub type OracleDatum { count, lovelace_price, fee_address }` spans exactly lines
   21-25) and the sharp observation that `success_burn_with_other_minting` reuses
   `mock_policy_id(1)` for both mint entries (:127,:131-132), so cross-policy burn
   behavior is genuinely unpinned. Helper-semantics reconstruction from the in-file tests
   was independently re-derived and is correct: fail_mint_with_mix (:89-111) mints the
   exactly-required own-policy entry plus a foreign-policy entry and asserts failure,
   which pins only_minted_token's whole-mint-field scoping; fail_burn_with_mint
   (:137-147) and fail_burn_with_mix (:149-160) pin the all-negative reading of
   check_policy_only_burn. Net acceptance relation (strictly stronger) is correct for a
   no-clause entry under LD-D1.
2. **Surface legality (blocking) — pass.** Forms used: `module/2` + bracketed export list
   (fixture `family_vesting_claim.clog:1`), `use_module(cardano_plutus_v3)` (fixture:2),
   `plutus(v3)` (fixture:5), `export_validator/1` (fixture:6), LD-D3 directive triples
   `predicate/argument/determinism` (CLG-12 authority-sanctioned supplemental forms,
   noted in LIMITATIONS per the CLG-12 requirement; accepted-pilot precedent CU-017:36-44),
   plain tag facts (CU-017:52-54), and the CLG-17-sanctioned reject-all shape (entry
   declared, tag facts kept, no clause). No invented syntax, no cross-language leakage, no
   embedded UPLC, no pseudo-imports. Omission of the datum module and of traversal_bound
   are justified in-header and match the CU-084/CU-052 precedent (LD-D2: unused bounds are
   located errors). The W3 minting-shell rule (Context.Tx.* FC04 forms under the canonical
   minting shell without the v3 pragma) is a pascard-lane constraint and is not applicable:
   the cardalog artifact uses none of those forms and composes no pragma-plus-mint-forms
   hybrid. A6: the route's rejection is the locked-surface bracket `[` at 87:43 — the same
   rejection class the fixture itself suffers at 1:33 (HARNESS.md:74, verified) — so the
   failure is evidence of the locked surface, not a defect.
3. **Idiomaticity (quality) — pass.** Module name = unit snake id (cu095_mesh_nft_minting_
   machine, CLG-02/CLG-14); entry name plutus_nft_mint follows the source-validator+handler
   naming of accepted precedents (CU-052 issuance_mint, CU-201 nft_mint); tag predicates
   rmint_tag/rburn_tag follow CU-017's *_tag; percent-only comments, provenance block
   first, FC05-style annotated technical header. Shape is byte-for-byte the CU-052
   convention. No non-idiomatic-but-legal construct found.
4. **Honesty (blocking) — pass except F1/F2 (documentation, REVISE-grade, not REJECT-grade).
   ** All testable SOURCE.md/LIMITATIONS/VERIFICATION claims audited: provenance fields
   match reality (below); vodka-0.1.1-beta-not-vendored claim verified (aiken.toml and
   aiken.lock pin sidan-lab/vodka 0.1.1-beta; the workspace vendors only validators/
   {oracle,oracle_nft,plutus_nft}.ak + plutus.json/README); plutus.json:75 carries
   "plutus_nft.plutus_nft.mint"; the CU-005/CU-084/CU-016/CU-050/CU-201/CU-052 disposition
   citations all verified in those units' records; parse evidence reproduced exactly. No
   overstated fidelity, no missing limitation, no fabricated verification data. F1 is a
   false mechanism sentence in the records — wrong companion data, repaired editorially,
   not a REJECT-category honesty break.
5. **License/provenance (blocking) — pass.** Header block complete and correct: unit id,
   corpus row CC-0095, repo MeshJS/mesh, pin bb18f613..., path, source sha256 (recomputed,
   matches), license Apache-2.0 (matches the corpus row), purpose minting, base commit
   2c2700dcc..., date 2026-09-27, lane w3-cu-0095-cardalog, reviewer queued-form (see
   observation above). Apache-2.0 needs no user decision (A8).
6. **Parse evidence (blocking) — pass.** VERIFICATION.md records command, exit 1,
   mechanical state parse-rejected-route-prelock, and the diagnostic
   `cardalog check: CLOG-LC2-E-PARSE: examples/.../CU-095-mesh-nft-minting-machine.clog:
   87:43-87:43: invalid character '['`. Reproduced this session (command and output under
   Checks run); byte-identical diagnostic, same exit.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `cd152868616a82f44f9c884df3cdfaa63c8e4eb0d94cdda6c5a6cae4466fd529` (matches ask).
2. `shasum -a 256` source `plutus_nft.ak` → `b77aab8e9233eba372a68d4e5d3a9d5624d69fb4429e20b433d9751dbbdf2021` (matches ask).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` (matches style-guide pin).
4. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.clog` → exit 1, stderr `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.clog:87:43-87:43: invalid character '['` — reproduces VERIFICATION.md exactly; col 43 of line 87 is the export-list `[` (locked-surface bracket, same class as the fixture's 1:33).
5. Full read of the 161-line source; line-by-line audit of every source citation in the artifact header and LIMITATIONS.
6. `sed -n '1,40p' oracle.ak` in the corpus workspace — OracleDatum at lines 21-25 with fields count/lovelace_price/fee_address.
7. `cat aiken.toml` + `grep -n -A3 vodka aiken.lock` — sidan-lab/vodka 0.1.1-beta pinned; workspace listing shows no vendored vodka/mocktail sources.
8. `grep -n 'title' plutus.json` — `plutus_nft.plutus_nft.mint` at line 75.
9. Precedent reads/greps: CU-201 `.clog` (full), CU-017 `.clog` (full), CU-052 `.clog` (full) + CU-052 LIMITATIONS cardalog section; disposition greps in CU-005, CU-084, CU-016, CU-050.
10. Convention census: `grep -h '^% reviewer:'` and `'^% lane:'` across all 82 corpus-idiomatic `.clog` files (counts in Observations).
11. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`: LD-D1..LD-D4 index extracted — LD-D3 "Typed Prolog declarations keep modes and determinism separate" (sanctions the directive forms via CLG-12).
12. HARNESS.md: cardalog `check` baseline (exit 1, `1:33 invalid character '['`) at line 74.

## What I did NOT check

- SOURCE.md's "120/120 provenance_ok" W3-selection process claim: a controller process
  statement, not in-repo testable evidence; neither credited nor contradicted (bias
  control — self-reports are not proof).
- The actual vodka 0.1.1-beta helper bodies (not vendored in the corpus tree). The
  artifact's own claims about them are reconstruction-from-in-file-tests claims, and those
  I re-derived and confirmed from the hashed source; no helper-body claim is credited.
- Whether a future locked route accepts `export_validator/1` with zero clauses: cannot be
  checked at the base commit (today's route rejects the locked surface wholesale); CU-052
  records the same open question. A6 rests on sanction + reproduced failure, per the rubric.
- The four sibling-language artifacts of this unit (.cabol/.pascard/.abas/.karda): other
  lanes' cells with their own reviews; I read only the LIMITATIONS claims relevant to
  cardalog and the shared provenance.
- No dune build/make was run (forbidden); the existing `_build/install/default/bin/cardalog`
  binary was used as-is.

## Verdict law application

REVISE per rubric section 2 (class-5-family wrong header/companion data, repairable). The
revise lane applies F1's two sentence replacements (and optionally F2's wording); no code
change is required or permitted beyond comments. Not REJECT: no overstated fidelity, no
missing limitation, no fabricated verification data. a6_confirmed is true, so once the
documentation correction lands, the artifact is eligible for accepted-pending-route
recording.
