# Senior review — W5 r1 — CU-167-plinth-plutarch-comparison-voting-hot-co × adabasic

- **Verdict: ACCEPT** (accepted-pending-route recording per rubric §5 / checklist A6: a6_confirmed = true and the base-commit route rejects the locked-surface spelling)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), after the Kimi allowance was exhausted; date 2026-09-29.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (pinned in artifact header line 9).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.abas` (93 lines, 4731 bytes).
- **Bias control:** the translator self-report was not in the repo and was not requested or reconstructed; SOURCE.md / LIMITATIONS.md were audited as controller-assembled claims, none credited as proof. Every claim below was re-derived by me this session from the artifact bytes, the corpus source, the style authorities, or a command I ran.

## Checks run (all executed 2026-09-29 from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `188996da97cfc796c98aab6234907e5cdfdba40a41d7a20d88e66a721e44a7fd` — **matches the pinned value in the ask exactly**.
2. `shasum -a 256` on the corpus source `…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Voting/Contracts/Voting.hs` → `ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed` — **matches the ask's expected sha256 and the artifact header line 6**. Source read in full (96 lines).
3. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/…/CU-167-…abas` → **exit 1**, first diagnostic: `examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.abas:81:1: [ABAS-E2101] TARGET requires a dotted target name` — **reproduces VERIFICATION.md's recorded diagnostic** (recorded truncated at "nam"; matches the ask's expected `[ABAS-E2` prefix).
4. **Control run** — `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name` — the locked fixture itself rejects with the **same diagnostic code on the same `TARGET PlutusV3` spelling**, proving the artifact's rejection is the locked-surface-vs-pre-lock-route baseline, not an artifact defect. Fixture hash re-verified `964b9604…` = style-guide pin.
5. Byte scan (python3): 0 non-ASCII bytes, 0 tabs, 0 CR, ends with newline; the complete non-comment surface is exactly 7 statements (listed under class 2 below).
6. Forbidden/pre-lock form scan (`grep -nE 'WITH|MATCH|TRANSACTION_|FOR EACH|CONST |TYPE |IMPORT|GOTO|FUNCTION|PARAMETER'` minus comment lines) → no matches.
7. Read in full and line-checked: corpus source Voting.hs; artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; style guide `sections/adabasic.md`; locked fixture; precedents CU-162 `.abas` (same repo/wave), CU-060 `.abas`, CU-017 `.abas` (pilot, ABA-22's DO).
8. Corpus test-harness citations verified by reading `…/e21532661107/test/Voting/Test/Voting.hs` regions 30-45/55-80/90-125/165-175/210-225; Phase 8 wire fact verified by grep on `PHASE8-DESIGN-ACTIONS.html`.
9. `git log --all -- <artifact>` → single commit c0069de32 (W5 authoring, "controller r1 gate passed"); working tree clean for the unit dir. Read-only; nothing staged, committed, or built.

## Class 1 — Fidelity (blocking): PASS

The source (`Voting.hs`, verified lines) owes exactly: the PVotingScript script-info gate with `perror` fall-through (:92-95), the per-input existential scan `panyInputHasNFT` (:64-74), the TxInInfo→resolved TxOut→value projection (:58-62), the value outer-map cs walk (:34-44, cs compare :39), and the tn walk with `pasInt … #== 1` (:46-56, tn compare :51, quantity==1 :52). The artifact's header cites every one of these with line numbers — **I checked each cited line against the source; all are accurate**. None is silently simplified: the artifact renders a single `REJECT` (line 91), and states the empty acceptance set and the net relation ("accepts nothing … strictly stronger than the source on any shared (cs, tn, ctx) triple") in the header (lines 71-78) and LIMITATIONS.md (adabasic §, net-relation bullet). The per-entry quantity semantics are stated correctly ("an input carrying quantity 2 fails the same check (:52)" — :52 is `#== 1`). The source harness facts are accurate: `applyArguments script [PlutusTx.toData cs, … tn, … ctx]` confirmed in the test file's `mkVotingTests`/`evalScript'` definitions; `TokenName "HotNFT"`, `CommitteeVoter (HotCommitteeCredential (ScriptCredential …))`, and the four positive contexts (`posNFTInScriptInput`, `posNFTInPubKeyInput`, `posNFTAmongMultipleInputs`, `posNFTWithOtherTokens`) all present as cited. Purpose handling follows the rubric's dual-purpose rule: the source's voting boundary is unexpressible (only `SPENDING CONTEXT` sanctioned), the artifact records the fail-closed spending shell as a disclosed gap in header line 8, the body comment (lines 86-90), and LIMITATIONS.md bullet 1 — the recording is honest and prominent; I judge the recording, not the gap.

## Class 2 — Surface legality (blocking): PASS

The entire non-comment surface (check 5) is: `CONTRACT FamilyHotCommitteeVoting` / `TARGET PlutusV3` / `VALIDATOR Voting` / `    SPENDING CONTEXT Ctx` / `    REJECT "hot committee credential cannot be verified on this surface"` / `END VALIDATOR` / `END CONTRACT`. Each maps to a sanctioned form: fixture `family_vesting_claim.abas:1,2,5,6,14,15`; `REJECT "…"` is ABA-06's DO, sanctioned by LD-A4's supplemental example. Zero `USES` is ABA-01's `USES`* (zero or more); zero `DIM` is honest — the source's VotingScript carries no script datum, and importing a stand-in module no schema provides is ABA-03's DON'T. No pre-lock or foreign forms (checks 5-6). The route rejection is the locked-surface `TARGET PlutusV3` spelling rejected by the pre-lock route — same code as the locked fixture (check 4) — evidence, not a defect (rubric §5).

## Class 3 — Idiomaticity (quality): PASS

Naming per ABA-17 (`Family<Unit><Phrase>` → `FamilyHotCommitteeVoting`; role name `Voting`; `Ctx`); layout per ABA-18 (four-space indent, one statement per line, apostrophe comments, ~72-char wrapped prose). The reject-all posture is ABA-22's explicit DO "when the whole policy is inexpressible" (CU-017 pilot precedent), with one message naming the inexpressible leg, and the rationale comment before the REJECT mirrors the fixture's rationale-comment idiom and the CU-162/CU-060 shape. The message idiom "… cannot be verified on this surface" matches the accepted CU-017 ("recipient deposit cannot be verified") and same-epoch CU-060/CU-162 strings. No deviation from accepted precedent.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited: style-rule citations ABA-20 (purpose table), ABA-08 (context exposes only `Ctx.Signers`/`Ctx.ValidityStart`), ABA-13 (no loop), ABA-16/FAM-2 (no constant-literal spelling), ABA-24(3) (relocation default vs. gap-recording where relocation would fabricate), ABA-03 (no module-import fabrication), ABA-22 (posture ladder + net-relation sentence) all match the style guide's actual text. The Phase 8 wire fact `VotingScript = Constr 4 [Voter]` is verified in `PHASE8-DESIGN-ACTIONS.html` (line 92). "The source reads no signer and no validity bound" is true (Voting.hs touches only inputs/values), so declining even a signer/deadline leg is honest, not lazy. The LIMITATIONS adabasic section carries the required net-acceptance-relation sentence. One cross-lane observation (not an adabasic finding, recorded for the controller): the **cabol** section's "extracted line 31" pointer for that wire fact matches no extraction I could produce (HTML file line 92; tag-stripped text line 92; first `<pre>` block inner line 7) — the fact is right, the pointer is wrong; it belongs to the cabol cell's own review.

## Class 5 — License/provenance (blocking): PASS

Artifact header lines 1-12 carry unit-id, corpus-row CC-0167, source-repo, pinned commit e2153266…, source-path, source-sha256 (verified = my hash), license BSD-3-Clause (matches the corpus row), base-commit (matches the campaign pin), date 2026-09-29, lane `w5-cu-0167-adabasic` (zero-padded, consistent with CU-060 `w5-cu-0060` / CU-162 `w5-cu-0162`), and `reviewer: queued` — correct for a first-round artifact per the rubric. SOURCE.md carries the same pins and the disclosed controller fix. Lowercase header keys match the accepted campaign convention (CU-017 pilot through CU-162), not the style guide's capitalized template block; the guide itself calls the keys "campaign metadata convention, not language syntax".

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (adabasic §) records command, exit 1, mechanical state `parse-rejected-route-prelock`, and the diagnostic — all reproduced by my own run (check 3), including the exact position `81:1` (line 81 = `TARGET PlutusV3`, the first non-comment line after 79 header-comment lines). The control run on the locked fixture (check 4) shows the identical rejection, satisfying rubric §5(a)+(b).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned (the 7-statement surface maps to fixture spellings + ABA-06/LD-A4 `REJECT "…"`); (b) the parse failure is reproduced and logged (VERIFICATION.md + my run). The artifact may be recorded **accepted-pending-route**.

## Controller gate-fix audit (disclosed fix: purpose-header unwrap, zero-padded lane id, pins unchanged)

Final bytes confirm all three: purpose value on one line (line 8), `w5-cu-0167-adabasic` (line 11), pins unchanged (lines 3-6, 9 match the pinned values I hash-verified). The touched lines are comment-only metadata; the policy body (REJECT-all) and the route-relevant statement are unaffected — the diagnostic's position (81:1, past all 79 comment lines) itself demonstrates the header layout plays no role in the route rejection. **No finding introduced or masked.** Note: `git log --all` shows a single commit (c0069de32) carrying the already-fixed file, so the pre-fix bytes are not in history; the audit rests on the final bytes plus the disclosure, which are mutually consistent.

## What I did NOT check

- Did not run `dune build`/`make` or any build (ask forbids); used the existing `_build/install/default/bin/adabasic` binary as instructed.
- Did not execute any corpus code (read-only reads of Voting.hs and the repo's test file only).
- Did not verify the ask-excluded claim "contrast CU-164" beyond noting CU-164 is the same repo's vesting-spend unit; it is a cross-reference, not a policy input here.
- Did not audit the four sibling-language artifacts or the cabol/pascard/karda/cardalog sections beyond the one cross-lane observation above; each has its own reviewer.
- Did not treat SOURCE.md/LIMITATIONS.md prose as proof of anything — every credited fact was re-derived from bytes, authorities, or commands.
