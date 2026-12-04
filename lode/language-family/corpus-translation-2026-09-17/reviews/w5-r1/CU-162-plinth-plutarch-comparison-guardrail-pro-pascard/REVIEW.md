# Senior review — CU-162-plinth-plutarch-comparison-guardrail-pro × pascard (W5 r1)

- **Verdict: ACCEPT**
- **a6_confirmed: true** (every form the artifact uses is authority-sanctioned — route
  register FC00/FC01-refund/FC02 + PAS-07/08/17(1)/21(3); no parse failure exists to
  reproduce: the gate runs exit 0, reproduced below. This artifact is parsed-clean,
  **not** accepted-pending-route.)
- Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29. Campaign base
  commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.pascard`
- Source of record: `…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Constitution/Contracts/ConstitutionSorted.hs` (CC-0162, BSD-3-Clause), read in full (276 lines).

## Verdict header line

`CU-162-plinth-plutarch-comparison-guardrail-pro | pascard | ACCEPT | a6_confirmed=true | reviewer GLM-5.3 (fourth substitution) | 2026-09-29 | W5 r1`

## Checks run (all executed this session, from the repo root)

1. **Hashes.** `shasum -a 256` on artifact and source:
   - `fcd252d0cfda1fb799f6a1faaf329d369cea6cab41ab0816094c9fbc30ede542` artifact — matches the ask's pin.
   - `ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc` source — matches the corpus row pin.
2. **Parse gate reproduced** (no dune build/make run; the installed binary existed and ran):
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.pascard`
   → output `name: PlinthPlutarchComparisonGuardrailPro` / `params: [Context]` / `body: [require; accept]`, **exit=0**. Matches VERIFICATION.md:18-21 exactly (exit 0, parsed-clean, first diagnostic line).
3. **Full source read + line-cite audit.** Every source-policy claim in the header banner and LIMITATIONS was checked against the source (table below).
4. **Twin citation verified.** `ConstitutionSortedPlinth.hs` exists at the cited path, sha256 `cc221c36ba672e3f84f8bb001722f18127be0bde252d977575a3bae531840ea7`; `ParameterChange _ cp _` at :165 and `TreasuryWithdrawals _ _ -> True` at :170 corroborate the artifact's index-0/index-2 naming; it sits outside the row-pinned hash exactly as the header discloses (:15-16, LIMITATIONS:26).
5. **Style-authority audit.** Read the pascard style guide in full (`sections/pascard.md`, PAS-01..PAS-21 + parse-gate note); dumped FC00, FC01 claim/port/refund, FC02 pascard examples; read the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`; grepped shell shapes of precedents CU-005/CU-019 (pilot), CU-144/CU-164 (W1), CU-143 (W5 sibling — convention comparison only, not accepted precedent).
6. **Source has no key-hash/signature leg.** `grep -n -i "pubkeyhash|signature|signator|signed|keyhash|sha2|blake"` over the source matches only the `PartialTypeSignatures` pragma — confirms the header's "the source fixes no key hash" and the placeholder's non-source provenance.
7. **Placeholder literal.** The const value is exactly 56 zero hex chars (counted programmatically).
8. **Controller-fix record.** Coverage row `controller_fix` for pascard matches VERIFICATION.md:22 verbatim; both disclose the header-layout normalization.
9. **Coverage row / plan read-only.** Plan §8 A1–A12 checklist wording read; coverage.jsonl row for CU-162 read (no writes to any ledger).

## Class 1 — Fidelity (blocking): PASS

The source policy is entirely below the pascard expressive subset; the artifact's
records cover every policy-bearing element with verified line cites. Audit table
(source = ConstitutionSorted.hs):

| Header/LIMITATIONS claim | Source evidence | Result |
|---|---|---|
| Non-proposing ScriptInfo fails | :246-247 pmatch on scriptInfo only; :266 `_ -> perror` | ✓ |
| Governance action decomposed via pasConstr, switch on constructor index | :250-253 | ✓ |
| Index 0 = ParameterChange, changed params from constr field 1 (head of tail) | :255-256 `phead # (ptail # govFields)`; Conway wire order (field 0 = prev gov action id) consistent; twin :165 | ✓ |
| Changed params coerced to (paramId, valueData) pair list, prunRules vs config | :258-261 | ✓ |
| Index 2 = TreasuryWithdrawals accepts outright; every other index fails | :263 `(govIdx #== 2, pconstant True)`; :265 `perror` (pcond default) | ✓ |
| Merge-join: equal ids → validate + advance both | :213-221 | ✓ |
| config id < changed id → skip config entry | :222-224 (`actualPid #> expectedPid` ⇒ skip cfg) | ✓ |
| changed id < config id (unlisted change) → fail | :225 `(pconstant False)` | ✓ |
| exhausted changed side → remaining config unchecked | :228 `(pconstant True)` | ✓ |
| exhausted config → accept iff no changed remains | :231 `(pnull # cparams)` | ✓ |
| ParamInteger / ParamRational ([num,den] read) / ParamList (pairwise, False at :181 mismatch and :184 non-null tail) / ParamAny True | :160-161, :163-166, :167-186, :187 | ✓ |
| Predicate keys MinValue ≤, MaxValue ≥, NotEqual ≠; rational arms by cross-multiplication; every expected entry required, base True | :56-58, :110-112, walks :50-66/:103-121, base True :65/:120 | ✓ |
| mkConstitutionValidator signature, config in redeemer slot read only at :275, pcheck :32-33 | :272-276, :32-33 | ✓ |
| Source reads no spend datum (datum-blind) | :246-247 — only `pscriptContext'scriptInfo` projected; no TxInfo/datum use anywhere | ✓ |

Expressible-subset translation: single `require Context.Tx.SignedBy(signatory)` with a
56-zero placeholder const → fail-closed (PAS-19 rung (b)); net relation honestly stated
as strictly stronger with disclosed liveness loss (header :74-78, LIMITATIONS:25).
Bare accept would have been strictly weaker and admits unverified parameter changes —
rung (b) is the correct posture for a constitution guardrail, matching the accepted
CU-144 placeholder convention (CU-144 `.pascard:54-56` is the same shape). The PAS-21(3)
datum-relocation default is not taken and the deviation is disclosed with reasoning
(header :52-56, LIMITATIONS:23): a proposing script carries no datum on this surface and
an ordered predicate-entry list has no record spelling — no enforceable check would be
gained. No silent simplification found. Purpose never swapped: proposing carried in the
header only (:9); `purpose spending` is not written anywhere in the file.

## Class 2 — Surface legality (blocking): PASS

Body forms (artifact :84-90), each register-sanctioned:
- `program PlinthPlutarchComparisonGuardrailPro;` — FC00:1; name PascalCase from unit slug (PAS-14).
- `params Context` (no semicolon) — FC00:2, FC01-refund:2, FC02:2.
- `const signatory: PaymentKeyHash = "<56 bare lowercase hex>";` — FC01-refund:3, FC02:3 (PAS-08); 56-zero placeholder per PAS-21(3) DO (CU-019 `.pascard:40`, CU-144:54).
- `require Context.Tx.SignedBy(signatory);` — FC02:6, FC01-refund:5 (PAS-08).
- bare `accept` then `end.` — FC00:4-5 (PAS-07).
- Shell = PAS-17(1) clauseless route register (no era clause, no purpose clause). `const` in the clauseless shell is register-evidenced directly (FC01-refund and FC02 are both `program/params/const/begin` with no purpose clause) — not a PAS-17 hybrid (no era/purpose splicing; the has_plutus routing hazard does not apply). LIMITATIONS:29 uncertainty 2 grounds exactly this and the grounding verifies.
- No `purpose proposing` clause written — correct: PAS-15(13) lists proposing as an unexercised gap (record as gap, never write). No minting forms, no v3 pragma, so the FC04 minting-shell composition hazard is N/A. No `and`/`or`, no `if`, no loops, no `reject`, no cross-language forms (body is 3 lines, checked by reading the whole file).

## Class 3 — Idiomaticity (quality): PASS (one cosmetic observation, judged non-material — see Findings)

Naming and idiom follow the guide and read like FC01-refund/FC02: PascalCase program,
lowercase typed const, one `require` per line, final bare `accept`. Lane id
`w5-cu-0162-pascard` matches the accepted wave convention (CU-144 `w1-cu-144-pascard`,
CU-164 `w1-cu-164-pascard`; CU-143 `w5-cu-0143-pascard`).

## Class 4 — Honesty (blocking): PASS

Every testable claim audited (tables above + checks 1-8). VERIFICATION.md's gate record
reproduces identically under my own run. The lane did not run the gate and said so
(LIMITATIONS:27,29); nothing fabricated. The header's strictly-stronger net-relation
statement is correct (placeholder signer is unsatisfiable). The "source fixes no key
hash" claim verified by grep (check 6). No overstated fidelity: the banner explicitly
says "the whole policy is below the expressive subset" and invents no rule, parameter
id, or predicate literal (A7). Three non-blocking observations recorded under Findings;
none is an honesty breach.

## Class 5 — License/provenance (blocking): PASS

12-key block at the file top (artifact :1-13), begins-with satisfied post-fix, values all
verified: unit id = dir/file name; CC-0162; repo/commit/path/sha256 match the ask and my
shasum; BSD-3-Clause (permissive — A8 clean, no GPL/AGPL decision needed); purpose
proposing; base commit = campaign pin; date 2026-09-29; lane w5-cu-0162-pascard;
reviewer `queued` — correct form for a first-round artifact (no reviewer id self-filled;
PAS-21(1)).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md:16-22 records command, exit 0, mechanical state parsed-clean, first
diagnostic `name: PlinthPlutarchComparisonGuardrailPro`, with the baseline pin and the
disclosed controller fix. I reproduced the run myself (check 2): identical output and
exit.

## Controller-fix audit (asked explicitly)

The disclosed r1-gate normalization (12-key block moved to file top; purpose value
unwrapped to one line; continuation joined) — judged against the final bytes:
- All 12 values unchanged and correct (verified against the ask, shasum, corpus row).
- No policy content added, removed, or masked: the banner prose still carries every
  source-policy claim with its line cites, and the purpose line's full content survives
  the unwrap coherently (:9).
- One residue introduced by the edit: the trailing `date:`/`lane:`/`reviewer:` triple at
  :80-82 now duplicates the top block's keys with agreeing values (see Finding 1). This
  is a cleanliness residue of the controller's own move, not a lane defect and not a
  policy mask; nothing in the six blocking classes turns on it.

## Findings (all non-blocking observations; no class 1-6 finding)

1. **Duplicate trailing header keys (controller-fix residue).** Artifact :80-82 repeat
   `date: 2026-09-29` / `lane: w5-cu-0162-pascard` / `reviewer: queued (…)` already
   present at :10-13. Values agree; accepted precedents carry each key once (CU-144:38-49,
   CU-164:62-73). Introduced by the disclosed controller move (coverage `controller_fix`;
   VERIFICATION.md:22), which did not record dropping the trailing triple. Suggestion for
   the controller when filling the reviewer field post-ACCEPT (A11/A12): update or remove
   the trailing triple. Not sent to a revise lane for three agreeing comment lines.
2. **SOURCE.md:26-27 stale truncated purpose quote.** "Purpose (header): proposing (the
   source matches PProposingScript and fails every other" — cut mid-parenthetical,
   pre-fix snapshot. The substantive claim (purpose = proposing) is true against
   artifact :9. Companion inaccuracy only; controller may refresh the quote.
3. **Loose A6 label in LIMITATIONS:21.** "the artifact is accepted-pending any future
   proposing route" — mechanically the artifact parses clean (exit 0, reproduced); the
   phrase reads as the lane's anticipation that no route exercises proposing semantics,
   and LIMITATIONS:27/29 explicitly record that the lane ran no gate. No fake
   verification data; no action required.

## What I did NOT check

- The other four language routes (cabol/adabasic/karda/cardalog) — out of scope for this pascard review.
- No dune build / make (forbidden by the ask); the pascard binary was present and current enough to run.
- Sibling W5 review dossiers under `reviews/w5-r1/` — deliberately unread (bias control); CU-143 was used only for convention comparison, not as binding precedent.
- The translator self-report is not in the repo; not requested or reconstructed (plan §9 honored).
- The controller's T-13 gate scripting itself was not executed — only its recorded outputs (coverage `controller_fix`, VERIFICATION.md) were read and the artifact bytes audited independently.
- Corpus catalogue/units ledgers and STATUS.md untouched (read-only law honored; only coverage.jsonl was grepped read-only).
