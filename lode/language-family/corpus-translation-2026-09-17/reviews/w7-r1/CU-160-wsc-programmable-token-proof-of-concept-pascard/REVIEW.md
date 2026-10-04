# W7 r1 senior review — CU-160-wsc-programmable-token-proof-of-concept x pascard

**VERDICT: ACCEPT** (a6_confirmed = true; route parses the artifact clean — plain
accept, not accepted-pending-route)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md) after the Kimi allowance was exhausted.
- **Date:** 2026-09-30 review window (session 2026-10-02). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 review round 1 (plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.pascard`
  (sha256 `ec4332a37d659bc299750c68a00c08336ebe346b200ca2672ae959fd754830e9`, verified).
- **Corpus source of record:** `input-output-hk/wsc-poc` @ `2e815a1c034b33d7e06123fe2422e004d395fd28`,
  `src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs`
  (sha256 `99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e`, verified).
- **Style authorities applied:** `sections/pascard.md` (PAS-01..PAS-21), locked
  fixture `test/family/locked_fc01/family_vesting_claim.pascard`, the 12 FC00–FC07
  canonical examples, Phase 8 authority (bounded pascard survey), prior-wave
  accepted precedents CU-005/CU-052/CU-083/CU-084.

Bias control: the translator self-report was neither available nor requested; the
controller-assembled SOURCE.md/LIMITATIONS.md claims were audited against reality and
none was credited as proof — every load-bearing claim below was re-verified from the
artifact, the corpus bytes, the ledgers, or a command I ran.

---

## Six rubric classes

### 1. Fidelity (blocking) — PASS

The pinned module exports three validators. The artifact renders the namesake base
spend `mkProgrammableLogicBase` (source :793-821) and records the two withdraw-zero
stake validators (`mkProgrammableLogicGlobal` :1283-1389, `mkProgrammableSeize`
:1405-1446) as unrendered alternatives in the header narrative — subject selection
disclosed per the multi-validator-source rule, purpose never swapped (rewarding is
unexercised, PAS-15(13); the header says exactly this, artifact :20-30).

Base-spend policy elements, each traced:

- Redeemer ABI: source `data BaseSpendRedeemer = SpendViaGlobal Integer |
  SpendViaSeize Integer` with `makeIsDataIndexed` freezing 0/1 (:786-791 — read and
  verified). Artifact `type BaseSpendRedeemer = (SpendViaGlobal, SpendViaSeize);`
  (.pascard:136) preserves declaration order and wire positions (PAS-18). Integer
  payloads dropped as variant payloads (PAS-15(3)) — recorded in LIMITATIONS.md:27.
- The one source condition — withdrawal-entry credential at the redeemer-witnessed
  index equals the tag-claimed credential (`witnessed #== claimed`, :818-821, trace
  string "programmable global/seize not invoked at the witnessed index" :821, both
  verified verbatim) — is inexpressible here and is recorded dropped with the
  blocking items enumerated (LIMITATIONS.md:25: withdrawal-map access + list
  indexing PAS-15(6), partial lookup (8), Credential nominal type (10), only `>=`
  evidenced (11), constructor-tag case (3)). Every enumeration is accurate against
  the style guide.
- Validator parameters globalCred/seizeCred (and protocolParamsCS for the stake
  validators) recorded, not relocated or instantiated; no credential/policy-id
  literal fabricated — byte-verified: the artifact contains no hex literal at all
  (A7; source states none).
- No datum declared — correct: source :793 takes `(globalCred, seizeCred, ctx)`
  only (verified). No signer/deadline/amount/hash literal added — the source has
  none (verified across the full 1947-line read).
- Posture: documented fail-open on both branches with the net-acceptance-relation
  sentence PAS-19 demands — "strictly weaker on every path … each source reject …
  becomes an accept here, and no compensating strengthening exists on this surface"
  (artifact :121-130, LIMITATIONS.md:26). This surface has no reject statement
  (PAS-15(4)) and no constant-false guard in the evidenced vocabulary, so fail-closed
  is not honestly spellable without fabricating a policy leg; the campaign's
  accepted precedent chain settles this posture: CU-084 pascard (pilot-r1 ACCEPT,
  review-log verified), CU-052 pascard (w3-r1 ACCEPT, a6_confirmed true, same
  reviewer provider — same domain CIP-113 programmable tokens, structurally
  identical "both arms accept unconditionally, strictly weaker on every path"
  wording, verified by side-by-side read), CU-083 pascard (withdraw-zero delegation
  wording, verified).
- Header narrative audit: I read the source in full (1947 lines) and spot-audited
  ~30 of the header's line citations — all accurate, including :754 docstring quote,
  :764-766 "must not independently authorize transfers or minting", :767
  credential-exact, :805-810 TxInfo field 6 wdrl, :818 branch-0-globalCred/
  branch-1-seizeCred, :440-447/:448-472 owner witnessing, :425-431 unstaked
  fail-closed, :990-1006/:1009-1017 directory proofs, :1096-1121 mint proofs,
  :1327-1374 unionValue + containment + pisRewardingScript, :1388-1389 SeizeAct
  routing error, :1425-1444 seize legs, :1598-1601/:1639-1686/:1832-1947 delta law,
  :95-113/:125-132/:207-325/:339-358 performance-only code (the :339 quote "no
  validator calls this any more" is verbatim source line 339).

Minor observation (non-blocking): the header cites
`pvalueEqualsDeltaCurrencySymbol :1832-1948`; the file's last line is 1947. One-line
prose overshoot in a disclosure narrative; the described content is real and
accurately summarized. Not policy-bearing, not a fidelity finding.

### 2. Surface legality (blocking) — PASS

Every body form is route-register sanctioned; nothing invented, no cross-language
leakage:

- Shell 2 of PAS-17 exactly: `program N;` / `params Context` / `purpose spending` /
  type declaration / `begin … end.`, no era clause, no hybridization
  (.pascard:133-137 — matches the CU-052 accepted arrangement and PAS-17(2)'s
  CU-019/CU-029/CU-041/CU-112 family).
- Redeemer action enum `type BaseSpendRedeemer = (SpendViaGlobal, SpendViaSeize);`
  — PAS-04 (FC05:13 / FC06:14 form).
- Case dispatch per PAS-06, punctuation verified against
  `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:15-27`:
  non-final branch `end;`, final branch bare `end`, case closes bare `end`, program
  `end.` — the artifact (.pascard:138-146) matches token for token.
- Bare `accept` guards-end form per PAS-07; no `require` compound, no `if`, no
  loops, no functions, no operators, no `reject`, no `uses`, no foreign comment
  forms (byte-level check: no TAB, no CR anywhere in the file).
- Route behavior is consistent with legality-by-sanction: this is a route-register
  artifact, and the route parses it clean (see class 6) — expected per the
  parse-gate note ("Route-register artifacts … are expected to parse").

### 3. Idiomaticity (quality) — PASS

- Structural twin of the accepted same-domain precedent CU-052 (shell 2, enum,
  dead-branch case, identical net-relation prose form) — read side by side.
- Naming per PAS-14: program `WscProgrammableTokenProofOfConcept` derived from the
  unit slug in PascalCase; PascalCase type; bare constructor labels; lowercase
  keywords.
- Dead-branch accepts follow CU-005's accepted pattern (verified
  CU-005 `.pascard:49-53` `Withdraw: begin accept end;`).
- Cosmetic observation only: two blank lines between the header `*)` and `program`
  (.pascard:131-132) where FC05 and CU-052 use one. No style rule pins
  inter-block whitespace; noted, not a finding.

### 4. Honesty (blocking) — PASS

Every companion claim I could test, I tested; all held:

- Artifact and source sha256: re-hashed myself, both match every record (ask,
  header, units.jsonl, coverage.jsonl).
- VERIFICATION.md pascard block (exit 0, parsed-clean, diagnostic
  `name: WscProgrammableTokenProofOfConcept`): reproduced exactly by my own run.
- LIMITATIONS.md honestly discloses that the lane itself ran no parse (work-order
  bar) and that the parse record is the controller's re-gate — no fabricated
  lane-run claim.
- Controller gate fix (disclosed in the ask and VERIFICATION.md:23-26): audited on
  the final bytes — the 12-key block sits at file top in canonical token order
  (order identical to CU-052 and CU-083), terminator `*)` at prose end (:130),
  values verified 12/12 against units.jsonl (row CC-0160) and the lane id against
  coverage.jsonl. The edit is comment-position only as claimed; it touches no
  surface form (the body still matches FC05/CU-052 token for token) and masks
  nothing I can find — the parse gate it post-dates still exits 0 on the final
  bytes.
- The "uncertainties for the reviewer" paragraph discloses rather than overstates:
  license recorded verbatim "unknown" (matches units.jsonl; nothing upgraded),
  subject choice weighed openly, source-path import boundary disclosed.
- Net-relation sentence present and correct (class 1 above).

### 5. License/provenance (blocking) — PASS

- All 12 A1 header fields present and verified against `units.jsonl` of record:
  unit-id, corpus-row CC-0160, repo `input-output-hk/wsc-poc`, commit
  `2e815a1c034b…`, path, source-sha256, license `unknown`, purpose spending,
  base-commit `2c2700dc…`, date 2026-09-30, lane `w7-cu-0160-pascard` (matches
  coverage.jsonl's lane field — the PAS-21(2) operative test), reviewer `queued`.
- Reviewer field: `queued` with the campaign parenthetical — correct for a
  round-1 artifact (the queued-plus-reviewer-id form is for earlier-reviewed
  artifacts only); the parenthetical text is byte-identical to the accepted
  CU-052 precedent's.
- License: this is a W7 user-ruling promotion whose corpus record is empty; the
  header and SOURCE.md record `unknown` verbatim. Judged as disclosure per the
  ask: honest, nothing invented or upgraded; the underlying license question was
  settled by the user on 2026-09-30 and is not re-litigated here.

### 6. Parse evidence (blocking) — PASS

- VERIFICATION.md records the mechanical gate: exit 0, parsed-clean
  (controller re-gate 2026-09-30), first diagnostic `name:
  WscProgrammableTokenProofOfConcept`.
- Reproduced by me, from the repo root, exactly as the ask specifies:
  `_build/install/default/bin/pascard parse <artifact>` → exit 0, output
  `name: WscProgrammableTokenProofOfConcept` / `params: [Context]` / `body: [case]`.
  First diagnostic line matches the record verbatim.

**A6 determination:** every form the artifact uses is authority-sanctioned
(route register: PAS-17 shell 2 + FC00–FC07 forms, verified against FC05 and
CU-052), and the parse gate ran clean — there is no failure to reproduce and log.
a6_confirmed = **true**.

---

## Checks run (all executed in this review session)

1. `shasum -a 256` on the artifact → `ec4332a37d659bc299750c68a00c08336ebe346b200ca2672ae959fd754830e9` (matches ask, header, coverage.jsonl).
2. `shasum -a 256` on the corpus source → `99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e` (matches ask, units.jsonl, header).
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/…/CU-160-….pascard` from the repo root → exit 0, `name: WscProgrammableTokenProofOfConcept` (first diagnostic), `params: [Context]`, `body: [case]`.
4. Full read of the 1947-line corpus source; ~30 header line-citations spot-audited against it.
5. Byte-level artifact hygiene (python): no TAB, no CR; 8822 bytes; 147 lines; comment terminator placement at :130.
6. units.jsonl row CC-0160 extracted — 12/12 header values verified.
7. coverage.jsonl row extracted — lane id, artifact sha, parse record, controller_fix field verified against disk reality.
8. review-log.jsonl precedent verification — CU-084 pascard pilot-r1 ACCEPT; CU-052 pascard w3-r1 ACCEPT with a6_confirmed true (GLM-5.3 reviewer).
9. Precedent reads: CU-052 pascard (header+body, side-by-side posture check), CU-083 pascard header, CU-084 pascard header, CU-005 `.pascard:48-56` (dead-branch pattern).
10. Exemplar reads: `test/family/locked_fc01/family_vesting_claim.pascard` (full), `FC05-vault-claim-cancel/pascard/vault.pascard` (full), FC00–FC07 example census (12 pascard files), Phase 8 authority pascard survey (grep, bounded).
11. Companion audit: SOURCE.md / LIMITATIONS.md / VERIFICATION.md read in full; every testable claim checked as reported above.

## What I did NOT check

- Did not build anything (`dune build`/`make` barred by the ask); the pre-built
  `_build/install/default/bin/pascard` binary was used as-is and worked.
- Did not review the sibling-language artifacts (.abas/.cabol/.clog/.karda) as
  artifacts — out of scope for this cell; their LIMITATIONS summaries were read
  only for the reconciliation note below.
- Did not re-verify the user's 2026-09-30 license ruling (settled; disclosure
  judged only, per the ask).
- Did not run the other four routes' parsers (karda/cardalog via `check`, cabol,
  adabasic) — their gates are recorded in VERIFICATION.md and belong to their own
  cells' reviews.
- Did not open the CU-047/CU-048 artifacts cited by the header for the
  record-don't-instantiate parameter treatment; the operative property (no
  fabricated literal) I verified directly on the artifact bytes.
- Could not and must not read the translator self-report (bias control, plan §9).

## Reconciliation item (controller-owned, not a per-cell defect)

Unit-level posture divergence across CU-160's languages: pascard strictly-weaker
fail-open (both arms accept), cabol and adabasic and cardalog accept-nothing
fail-closed, karda no entry at all. Each language's LIMITATIONS states its own net
acceptance relation honestly (pascard "strictly weaker on every path"; adabasic
"accepts nothing — strictly stronger"; cardalog "accepts nothing"; karda "no entry
… strictly stronger"), and the divergence is surface-caused (PasCard has no reject
statement, PAS-15(4), while the sibling surfaces do). Per the W7 review law this is
a unit reconciliation item for the controller, not a finding against this cell.

## Findings

None blocking, none quality-impacting. Two non-blocking observations recorded for
the record: (1) header prose citation `:1832-1948` overshoots the source's last
line by one (actual 1947); (2) two blank lines between header comment and `program`
where precedents use one. Neither is sanctioned-against nor policy-bearing; no
correction is required for acceptance.
