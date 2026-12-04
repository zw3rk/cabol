# Senior review — CU-055-cardano-options × pascard (W4 round 1)

**Verdict: ACCEPT** — a6_confirmed = true (all forms authority-sanctioned; parse gate exits 0
with first diagnostic `name: CardanoOptions`, reproduced by this review).

- Unit: CU-055-cardano-options (corpus row CC-0055, Cardano Options, DeFi / derivatives)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.pascard`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after
  the Kimi allowance was exhausted; date 2026-09-28; campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W4 review round 1 (campaign plan T-21).
- Corpus source of record: fallen-icarus/cardano-options @ b69127fd6db0bc48d49aa1f7ab278fc4095b68a8,
  `aiken/validators/cardano-options.ak`.

## Six scored classes

### 1. Fidelity — no findings (pass)

Source read in full (656 lines). The pinned file defines four validators; the artifact renders
`options_script` (spending, `cardano-options.ak:33-226`) and discloses the other three as dropped
subjects — header lines 18–37 and LIMITATIONS.md (pascard section, lines 26, 39). Per the review
ask, multi-purpose sources translated to one expressible purpose with the rest honestly recorded
are judged on the recording; the recording is accurate and complete:

- Subject spans verified: options_script :33-226, address_observer_script :238-293,
  active_beacon_script :316-521, proposal_beacon_script :541-654 (all match the file read here).
- Every policy-bearing leg of options_script is recorded as dropped with line citations that all
  check out: writer-approval legs (staking_credential_approves at :63-67, :171-175, :209-213 —
  `utils.ak:60-77` verified: Option<StakeCredential> + withdrawals dict + extra_signatories);
  beacon cross-check legs (dict.get(redeemers, tx.Mint(...)) == Some(...) at :104-108, :139-143,
  and gated :177-184 — `utils.ak:126-141` verified); observer_script_executed at :218-221
  (`utils.ak:145-150` verified); tokens-present guards at :69-79 and :177-184; datum-variant
  re-derivations at :56-59, :93-97, :129-133, :163-167, :204-207.
- Header claim "every conjunct of every leg sits below the surface" audited leg by leg against the
  style guide: no input scan/lookup (PAS-15(6)/(8)), no withdrawals vocabulary (PAS-15(6)/(7)),
  SignedBy binds datum fields or consts only (PAS-08), no redeemers-map/ScriptPurpose introspection
  (PAS-11, PAS-13), no value-membership (PAS-15(12), PAS-11), data variants with payloads
  (PAS-15(3)). No expressible conjunct was silently dropped — the source options_script contains
  no time, output, or mint-quantity check of its own (those live in the delegated helper modules
  and the dropped mint subject), matching the header's statement at lines 121–124.
- Purpose not swapped: options_script is a spending validator (`tx.Spend` at :48, :90, :126, :156,
  :196); the artifact declares `purpose spending` (artifact:135). Header `purpose:
  spending/minting/staking` describes the source file's four validators with the rendered subject
  first — the established CU-051 (`minting/spending`, `CU-051-...pascard:104`) / CU-020 convention.
- Redeemer ABI preserved exactly (PAS-18): `type OptionsRedeemer = (CloseOrUpdateProposal,
  PurchaseContract, ExecuteContract, CloseExpiredContract, UpdatePaymentAddress);`
  (artifact:136) matches the source declaration order in `aiken/lib/cardano_options/data/
  redeemers.ak:4-20` (grep-verified: constructors at lines 6/10/13/16/19, i.e. Constr 0–4).
  Payloads (desired_terms_index: Int; new_address: Address + deposit_increase: Int) are below the
  surface (PAS-15(3)) and are recorded with the CU-047 bare-constructor wording — precedent
  verified at `CU-047-jpg-store-contracts-v3/CU-047-....pascard:85` and its LIMITATIONS:79.
- No datum record declared, with justification audited: OptionsDatum (datums.ak:12, read here) is
  a two-variant sum whose shared fields are PolicyId-typed — a field type with no surface form
  (PAS-15(10)); declaring a flattened record would fabricate a shape neither variant has. Correct
  call, recorded in header lines 83–94 and LIMITATIONS:32.
- Posture: all five branches are bare `accept` (fail-open), disclosed in header lines 65–68 and
  LIMITATIONS:27 with the net relation "strictly weaker on every path" — verified accurate (each
  source branch is a conjunction of checks; the artifact accepts unconditionally). This is the
  adjudicated campaign posture for wholly-inexpressible policy on PasCard: the surface has no
  reject statement (PAS-15(4)) and no evidenced always-false guard, and the W2-r1 review of
  CU-047 explicitly confirmed bare accept as the sanctioned rung for a heavy source check with no
  expressible guard (CU-047 LIMITATIONS:86); CU-052 (W3, accepted) is the identical all-accept
  shell-2 shape. Consistent with precedent; no compensating strengthening is spellable here.

### 2. Surface legality — no findings (pass)

Every form is in one of the two sanctioned registers; judged by sanction, not route acceptance
(the gate accepts, and the forms are nonetheless all sanctioned):

- Shell: PAS-17 shell 2 exactly — `program CardanoOptions;` / `params Context` /
  `purpose spending` / `type OptionsRedeemer = (...);` / `begin … end.` (artifact:133-155), the
  CU-048/CU-052 shape (verified: `CU-048-nebula/...pascard` body uses params/purpose/type/begin
  with `purpose spending`; `CU-052-...pascard` body likewise). No era clause, so the
  FC04-mint-forms grammar-failure composition flagged for this wave cannot arise — and no mint
  forms (MintsExactlyOne/AuthoritySpent) appear.
- Dispatch: PAS-06 punctuation exact — one `case Context.Redeemer of`, bare PascalCase labels,
  `begin … end` per branch, non-final `end;`, final bare `end`, case bare `end`, program `end.`
  (artifact:138-155) — matches FC05 `vault.pascard:15-26` / FC06 `port.pascard` byte-for-byte in
  structure. Enum per PAS-04 (`type A = (…)`, FC05:13 / FC06:14 form); multi-word constructor
  CamelCase precedented (CU-052 `OutputIndex`).
- No invented syntax, no dossier-only forms (no `unit`/`validator`/`data variant`/`reject`/`if`/
  loops/`Option`/subranges/`PosixTime`/infix operators/Value ops), no foreign comment forms
  (header is `(** … *)` per PAS-02), no cross-language leakage, no fabricated hashes or consts.
- Phase 8 authority consulted (grep for pascard sections): LD-P2/P3/P4 approved rows concern
  declaration layout and typed PaymentKeyHash literals — nothing the artifact uses contradicts it.

### 3. Idiomaticity — no findings (no REVISE items)

Reads like the canonical FC05/FC06 family: program name derived from the unit slug in PascalCase
(`CardanoOptions`, PAS-14), PascalCase type, two-space branch indent, one accept per branch, and
the long-form provenance header with strategy narrative matches the accepted CU-052/CU-048 house
style. Deviation scan against prior-wave accepted pascard artifacts found none.

### 4. Honesty — no findings (pass)

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited:

- VERIFICATION.md pascard cell reproduced exactly by this review (see checks): exit 0, mechanical
  state parsed-clean, first diagnostic `name: CardanoOptions`. All four sibling-language cells
  also reproduced exactly (exit 1 each, diagnostics byte-matching) — no fake verification data.
- Header source-line citations spot-checked against the pinned file — all accurate (validator
  spans, leg lines, helper-delegation calls at :283-289/:487-497/:615-622, burn folds
  :510-517/:635-642, register checks :241-247/:645-651).
- Sibling-file ABI citations verified: redeemers.ak:4-20 (grep: constructors at 6/10/13/16/19),
  utils.ak:60-77 / :126-141 / :145-150 (read: staking_credential_approves,
  script_executed_with_redeemer, observer_script_executed), datums.ak:12 (OptionsDatum two-variant
  sum read).
- Net-relation claim ("strictly weaker on every path") verified true; no overstated fidelity
  anywhere — the header repeatedly narrows its own claims ("Expressed subset: the redeemer ABI
  only", artifact:65-66).
- LIMITATIONS.md pascard section exists, is per-gap specific, and honestly flags its judgment
  calls for the reviewer (row-subject selection, parse gate not run by the lane).

### 5. License / provenance — no findings (pass)

Header carries all A1 fields with values cross-checked against the ask and the corpus row:
unit-id CU-055-cardano-options, corpus-row CC-0055, repo fallen-icarus/cardano-options, commit
b69127fd6db0bc48d49aa1f7ab278fc4095b68a8, path aiken/validators/cardano-options.ak, source sha256
0b8be876…867ab (verified by shasum, see checks), license Apache-2.0, base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-28, lane w4-cu-0055-pascard (unit-based
per PAS-21(2), continuing the w3-cu-0052-pascard convention). `reviewer: queued` is correct —
this is the artifact's first review round (PAS-21(1); queued-plus-reviewer-id is only for
artifacts already through an earlier round). Apache-2.0 needs no user decision.

### 6. Parse evidence — no findings (pass)

VERIFICATION.md records the mechanical gate for all five language cells with command, exit,
mechanical state, and diagnostic. The ask's pascard gate was reproduced by this review from
/Users/angerman/Projects/zw3rk/cabol: exit 0, first diagnostic line `name: CardanoOptions` —
matching the recorded state (parsed-clean). No unlogged failures.

**A6 determination:** a6_confirmed = true. Every form the artifact uses is sanctioned (locked
fixture + FC00–FC07 route register + style guide PAS-01..PAS-21 + Phase 8 authority), and there is
no parse failure to reproduce — the clean parse is itself reproduced and logged above. Per the
verdict law this is plain ACCEPT (the route accepts; accepted-pending-route is not needed).

## Checks run (all by this review, from /Users/angerman/Projects/zw3rk/cabol, 2026-09-29)

1. `shasum -a 256` on the artifact → `34f0553ebc5a7fcf5ac17f426e2b5a21c6e91949c2bdb170cb1c0eec384217af`
   (matches the ask) and on the pinned source → `0b8be87670b2eb40b15b2ab7f2fae7c809502e82a193c4443239598e906867ab`
   (matches the ask's expected sha).
2. Read the pinned source `aiken/validators/cardano-options.ak` in full (656 lines).
3. Read the artifact in full (155 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. Parse gate (the ask's exact command):
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.pascard`
   → output `name: CardanoOptions / params: [Context] / body: [case]`, **exit 0**.
5. Sibling VERIFICATION.md cells reproduced: `_build/install/default/bin/{cabol parse,karda check,
   cardalog check,adabasic parse}` on the unit's .cabol/.karda/.clog/.abas → exit 1 each with
   first diagnostics `…cabol:178:53: … Syntax error`, `karda syntax line 1, column 1-line 1,
   column 1: unexpected character`, `cardalog check: CLOG-LC2-E-PARSE: …clog:152:34-152:34:
   invalid character '['`, `…abas:120:1: [ABAS-E2101] TARGET requires a dotted target name` — all
   matching VERIFICATION.md.
6. Sibling-file citation verification in the pinned snapshot (grep/sed, read-only):
   redeemers.ak:4-20 constructor order; utils.ak:60-77/:126-141/:145-150 helper shapes;
   datums.ak:12 OptionsDatum.
7. Precedent verification (read-only): CU-052 pascard (shell 2, all-accept minting), CU-048
   pascard (shell 2 `purpose spending` + type declarations), CU-005 pascard (dead branches),
   CU-047 pascard + LIMITATIONS (bare constructors; W2-r1 bare-accept adjudication),
   CU-051/CU-020 headers (`minting/spending` purpose wording); purpose:-field census across all
   corpus pascard artifacts (72 spending / 11 minting / multi-value forms precedented).
8. Style authorities read: REVIEW-RUBRIC.md, sections/pascard.md (v1.1, PAS-01..PAS-21),
   test/family/locked_fc01/family_vesting_claim.pascard, FC05 vault.pascard, FC06 port.pascard;
   PHASE8-DESIGN-ACTIONS.html grepped for pascard-relevant sanctions (LD-P2/P3/P4).

## What I did NOT check

- The bodies of the unit's four sibling-language artifacts (.cabol/.abas/.karda/.clog) — outside
  this ask's artifact; only their VERIFICATION.md gate entries were reproduced.
- The controller's wave-level claims in SOURCE.md ("90/90 provenance_ok", W4 selection process) —
  campaign-internal ledger data this review must not touch; this unit's own provenance was
  independently hash-verified instead.
- review-log.jsonl / coverage.jsonl / STATUS.md verdict records (off-limits per the hard laws);
  the "accepted" status of prior-wave precedents is taken from the review ask's own framing.
- No dune build or make was run (per the ask); the prebuilt `_build/install/default/bin/pascard`
  symlink resolved and executed, so no staleness finding arises.
- Corpus code was never executed; the corpus tree was only read.

## Non-blocking observations (recorded, no action required)

- Header line 86 indexes the two shared datum fields as "(0: proposal_beacon_policy_id, 1:
  active_beacon_policy_id)" — accurate for ProposalDatum's declaration order; ActiveDatum declares
  them in a different order (its active_beacon_policy_id sits later in the variant). The material
  claim (both shared fields PolicyId-typed, hence undeclarable on this surface) is verified
  correct; the "0/1" indexing is loose narrative, not a fidelity or honesty breach.
- LIMITATIONS.md honestly flags the row-subject judgment call (a reviewer could prefer the
  active-beacon minting subject, per the W3 token precedent). This review confirms options_script
  is the right subject for the pascard lane: it is the file's namesake, the hub whose hash the
  other three validators take as parameter, and the only validator with in-file approval policy;
  the choice also matches the unit's other four lanes, which all rendered the spending endpoint.

Dossier: REVIEW.md (this file) and SHA256SUMS only; no other writes.
