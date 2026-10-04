# W7 r1 senior review — CU-083-withdraw-zero-stake-validator × pascard

**Verdict: ACCEPT** (zero blocking findings in all six rubric classes; three
non-blocking observations recorded below).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution direction (CLAUDE.md), after the Kimi allowance was
  exhausted. Dossier date per review ask: 2026-09-30; session execution date:
  2026-10-02. W7 review round 1 (campaign plan T-21).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.pascard`
- **A6 determination:** confirmed (`a6_confirmed = true`) — every locked-surface
  form used is authority-sanctioned (details in class 2), and there is no parse
  failure to reproduce: the mechanical gate exits 0 and I reproduced it (class 6).

---

## Class 1 — Fidelity (blocking): PASS

Source of record read in full (77 lines,
`…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/stake-validator.ak`),
digest verified (see checks). It is a parameterized Aiken **library** with three
exports and no validator entry. Every policy leg of every export is carried in
the artifact header narrative with accurate line citations, and every
inexpressibility claim was checked against the style guide's evidenced register:

| Source leg | Citation | Header narrative | Verified |
|---|---|---|---|
| `validate_withdraw` positional redeemer fetch + purpose check + 1-arg callback | source :27-39; `utils.ak:18-26` | artifact :32-37 | yes — I read `utils.ak:18-26`: `expect Some(rdmr_pair) = redeemers |> list.at(redeemer_index)`, `expect Withdraw(Script(withdraw_script_hash)) == rdmr_pair.1st`, returns `rdmr_pair.2nd`; the header's claim that the helper "also requires the pair's purpose to be Withdraw(Script(withdraw_script_hash))" is exact |
| credential build `Script(withdraw_script_hash)` | source :52 | artifact :38-39 | yes |
| redeemer purpose equality | source :57 | artifact :39-40 | yes |
| withdrawals pair fetch + credential equality | source :59-61 | artifact :40-42 | yes |
| 2-arg callback with redeemer + lovelace | source :63 | artifact :42-43 | yes |
| minimal variant presence-only check | source :74-76 (:69-77) | artifact :43-45 | yes |
| module docstring framing | source :1-10, :19-26 | artifact :15-25 | yes — :19-20 reads verbatim "Helper function for implementing validation for spending UTxOs" |

- No leg is silently simplified: the LIMITATIONS pascard section (unit
  `LIMITATIONS.md:25-40`) records each leg as narrative-only with its PAS-15
  rule cite — (8)/(6) Option/Some + `list.at`, (11) equality absent (only `>=`
  evidenced), (10) `Credential` nominal type, (9) generic `Pairs<…>` types,
  (7) higher-order callbacks, PAS-11 no evidenced redeemers/withdrawals
  accessor (I checked the guide's accessor inventory: SignedBy, Signatories,
  AuthoritySpent, MintsExactlyOne, ValuePaidToAtLeast, Validity.*, Redeemer
  predicates — none reaches the tx redeemer map or withdrawals list). All gap
  claims are true against `sections/pascard.md`.
- **Purpose:** the source declares no script purpose; all three exports are
  documented spending-validator helpers (:19-26). The artifact keeps
  `purpose spending`, explains why it is not swapped to rewarding, and cites the
  accepted same-repo precedent. I verified the precedent claims directly:
  `CU-084-transaction-level-minting/SOURCE.md:6` (same repo Anastasia-Labs)
  with purpose preserved spending, and `CU-088-linked-list/SOURCE.md:26`
  (same repo) recording the spending/minting split case. Judged per the rubric:
  the recording is honest and precedent-consistent; the withdrawal framing is
  disclosed, never silenced.
- **Posture (PAS-19 — review sets it):** bare `accept`, documented fail-open.
  The whole policy is inexpressible (no reject channel, PAS-15(4); no
  expressible guard on any leg), and PAS-19 names exactly this case. The
  LIMITATIONS carry the required net-relation sentence ("neither stronger nor
  weaker against the module itself, strictly weaker — accepts a strict
  superset — against any consumer spending validator built on these helpers"),
  which is correct: the module defines no acceptance relation; a consumer
  validator embedding these helpers rejects where the artifact accepts. I
  confirm the posture; it is byte-parallel to the accepted CU-084 precedent.
- **No fabrication (A7):** the source contains no signer, deadline, amount or
  hash literal — verified by my read; `withdraw_script_hash` is a parameter of
  every export (:28, :45, :70); the artifact adds no literal and relocates
  nothing (PAS-21(3) has no landing place — source declares no datum; PAS-18
  vacuous — no redeemer enum).

## Class 2 — Surface legality (blocking): PASS

Judge by sanction, not route acceptance. The program body (artifact :85-91) is
exactly **PAS-17 shell 4** (bare era+purpose minimal): `program N;` / `plutus v3` /
`purpose spending` / `params Context` / `begin` / `accept` / `end.` —
byte-identical in shape to the two DO precedents named by the guide, which I
read: `CU-084-transaction-level-minting.pascard:48-54` and
`CU-201-nft-mint.pascard:31-35` (`purpose minting` there), corroborated by
`FC07-gift-simple/pascard/port.pascard:1-4` and `FC00-always-accept/pascard/port.pascard:1-5`.
Leading `(** … *)` comment per PAS-02; purpose stated in header per PAS-03.
No invented syntax, no cross-language leakage (the body's only tokens are the
eight sanctioned shell tokens). Nothing conflicts with the Phase 8 authority
(`PHASE8-DESIGN-ACTIONS.html` — PasCard actions lock the fixture register:
Pascal type section, checked `as` casts, `params`; the artifact uses none of the
locked-only forms). The artifact parses clean on the pre-lock route because
shell 4 is a route-register form — that is expected, not old-register leakage.

## Class 3 — Idiomaticity (quality): PASS — no findings

Program name `WithdrawZeroStakeValidator` derives from the unit slug in
PascalCase (PAS-14) and matches the parse gate's `name:` output. Shell matches
precedent exactly. Header prose follows the FC06 header-comment convention and
the CU-084 narrative style for library sources. No deviation from an accepted
precedent without justification — the artifact *is* the CU-084 pattern applied
to this source.

## Class 4 — Honesty (blocking): PASS

Every claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md I could test, I
tested (list under "Checks run"): digests, parse gate, all source-line
citations, the utils.ak helper-behavior claim, the CU-084/CU-088 precedent
claims, the PAS-15 gap claims, the no-accessor claim. No overstatement found:
the header says "The expressible subset is the spending program shell alone"
and LIMITATIONS marks every leg narrative-only — no fidelity is claimed beyond
the shell. The lane honestly disclosed it did not run the parse gate
(forbidden to lanes) and that the controller verifies; the controller re-gate
is recorded in VERIFICATION.md and matches my reproduction. The W7
license-ruling disclosure ("header records MIT exactly as the ask directs, no
independent corpus license record checked") is honest; MIT matches the
units.jsonl record I read.

## Class 5 — License/provenance (blocking): PASS

Artifact header carries all 12 fields; all verified against the records of
truth I read independently: `corpus-idiomatic/cardano-2026-08-29/units.jsonl`
(CC-0083, repo, commit dab0594…, path, source sha256 964a8ce3…, MIT) and
`coverage.jsonl` (lane `w7-cu-0083-pascard`, date 2026-09-30, baseline pin).
Lane id matches coverage.jsonl (the binding record under PAS-21(2)); the
`w7-` prefix is wave-uniform (all 27 W7 pascard rows). `reviewer:` reads
`queued` (+ the campaign-standard parenthetical — 84+ campaign artifacts carry
the identical spelling; no reviewer id, no self-acceptance), correct for an
r1 artifact. SOURCE.md carries the unit-level provenance block in the same
shape as the accepted CU-084 SOURCE.md (the per-language `lane` lives in the
artifact header by campaign convention — CU-084 identical).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command, exit 0, `parsed-clean` (controller re-gate
2026-09-30), diagnostic `name: WithdrawZeroStakeValidator`, baseline pin, plus
the controller r1 gate note. I reproduced the gate myself (see checks): exit 0,
first line `name: WithdrawZeroStakeValidator`. Match.

---

## Controller gate-fix audit (disclosed comment-position header fix)

The ask discloses the controller moved the lane's 12-key provenance block from
after the prose banner to the file top, in canonical order, relocating the
comment terminator to the prose end. Audit of the **final bytes on disk**:

- Position: keys occupy artifact :2-13 immediately inside the leading `(**`
  (line 1); prose :15-81; terminator `*)` at :82. This satisfies PAS-02's
  leading-block form and matches the dominant W7 convention — my survey: 23/27
  W7 pascard artifacts have `unit-id:` on line 2 (campaign-wide 79/154), so the
  fix aligns the artifact with its wave majority rather than creating an outlier.
- Canonical order: unit-id, corpus-row, source-repo, source-commit, source-path,
  source-sha256, license, purpose, base-commit, date, lane, reviewer — exactly
  the plan §8 A1 enumeration (plan :271-273: unit id, corpus row id, repo +
  pinned commit + path, source sha256, license, base commit, date, lane,
  reviewer) with `purpose` inserted per PAS-03.
- Values: all 12 match units.jsonl / coverage.jsonl (independent reads) and my
  own digest re-verification. No value was altered into wrongness; nothing in
  the moved block conflicts with the lane's expressed records elsewhere
  (SOURCE.md pascard section, LIMITATIONS, coverage row).
- No masking detected: the prose is complete and internally coherent (ends
  naturally at "(A7) *)"), every factual claim in it independently verifies
  against the source and utils.ak, and the gate still exits 0 after the move
  (reproduced). The fix is recorded in VERIFICATION.md :23-26 and the coverage
  row's `controller_fix` field — both match the ask's disclosure.
- Limit: a pre-fix/post-fix byte diff was impossible — the artifact appears in
  exactly one commit (0851e64b7, which contains the post-fix bytes) and
  `git diff HEAD` over the unit directory is empty, so the pre-fix bytes are
  not recoverable from git. Recorded under "did NOT check".

## Non-blocking observations (no rubric class violated)

1. **O-1 — unit-level divergence (controller reconciliation item, not a
   per-cell defect).** Across the unit's five languages the declared purposes
   diverge (cabol/pascard/adabasic `spending`; karda `none`; cardalog
   `spending+withdrawal` — SOURCE.md :20-46) as do postures (abas fail-closed,
   clog fail-open, karda no-entry). Per the review ask and PAS-20/CLG-18/KRD-18
   this is reconciled by the controller per unit; the pascard cell's own
   disclosure is complete and internally consistent.
2. **O-2 — pre-fix bytes unrecoverable** (see audit above). Everything
   checkable about the fix checks out.
3. **O-3 — cosmetic:** two blank lines between `*)` and `program`
   (artifact :82-85) where CU-084 has one; no style rule pins blank-line
   count. Not a finding.

## Checks run (all executed in this session)

1. `shasum -a 256` artifact → `43e30a60a634d635376d4b3a9b6ee5f6b9fb9b3981547ec4d00a81d251e278e3` — matches the ask and coverage.jsonl `artifact_sha256`.
2. `shasum -a 256` source `stake-validator.ak` → `964a8ce3a73e457fc600700a835ca71cbb02d2292e9f62a5354987a70f352b1a` — matches the ask, units.jsonl, and the artifact header.
3. Read source in full + `utils.ak:1-40`; verified every header line citation and the helper-behavior claim.
4. Parse gate reproduction, from `/Users/angerman/Projects/zw3rk/cabol`: `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.pascard` → stdout `name: WithdrawZeroStakeValidator` / `params: [Context]` / `body: [accept]`, **exit 0** — matches VERIFICATION.md.
5. Header-value audit against `corpus-idiomatic/cardano-2026-08-29/units.jsonl` and `coverage.jsonl` (read-only).
6. Shell sanction audit: read locked fixture (digest `3a8ae2ce…` matches the guide's pin), FC00/FC07 ports, CU-084 and CU-201 artifacts; PAS-17 shell 4 conformity.
7. PAS-15 gap-claim audit against `sections/pascard.md` evidenced register (items (1)(4)(6)(7)(8)(9)(10)(11), PAS-11).
8. Precedent audit: CU-084 and CU-088 SOURCE.md/LIMITATIONS (same-repo, purpose records as cited).
9. Convention surveys: reviewer-field spellings across all pascard artifacts (the parenthetical variant is campaign-standard); header key-block position (W7 23/27 keys-at-top; campaign 79/154).
10. Controller-fix audit: `git log -- <artifact>` (single commit 0851e64b7), `git diff HEAD --stat -- <unit dir>` (empty), final-byte verification as above.
11. Byte hygiene: `file` → ASCII text; zero tabs; zero trailing-whitespace lines (grep).

## What I did NOT check

- The pre-fix bytes of the artifact (not recoverable from git — single commit
  contains post-fix bytes only; working tree clean for the unit dir). The
  fix audit is therefore an audit of final bytes plus records, not a byte diff.
- Rebuilding `_build/install/default/bin/pascard` (forbidden by the ask); I ran
  the installed binary as-is. Whether it is stale relative to the working
  tree's modified `src/` was not assessed — the reproduction matches the
  recorded gate either way.
- The underlying license question for this W7 user-ruling promotion (settled
  by the user on 2026-09-30; I judged only the disclosure, which is honest);
  the corpus row's own license record beyond units.jsonl's `MIT` field.
- The four sibling-language artifacts of the unit (.cabol/.abas/.clog/.karda)
  — out of scope for this per-artifact review; noted only as the O-1
  reconciliation item.
- The translator's self-report (bias control, plan §9): not requested, not
  reconstructed; no claim from SOURCE.md/LIMITATIONS.md was credited as proof —
  each was audited against the artifact, the source, or the ledgers.
- Corpus code was never executed; utils.ak semantics were verified by reading.
