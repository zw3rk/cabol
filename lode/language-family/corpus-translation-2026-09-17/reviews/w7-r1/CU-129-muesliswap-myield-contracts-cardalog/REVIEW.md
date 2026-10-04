# REVIEW — CU-129-muesliswap-myield-contracts x cardalog (W7 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per A6: the check route rejects the locked
`module/2` export-list bracket, a sanctioned form; failure reproduced below)

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- Date of review: 2026-09-30 (review session ran 2026-10-02).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified to exist:
  `git cat-file -t` → `commit`).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.clog`
  sha256 `e5c96893dcbd398c46830d4b6e1e52e1c47b1c8bc95068c0613c03edbd5e9548`
  (recomputed, matches the ask).
- Corpus source of record: `repositories/MuesliSwapTeam/muesliswap-myield-contracts/ece98ab609a9/src/MuesliSwapMYield/Minting.hs`
  (note: the ask's path had a pin typo `ece98ab609a`; the actual directory is
  `ece98ab609a9`), sha256 recomputed
  `0a376b4734648c28fef54aa2e7fe9eda7c03786ed4506735570801974f3cf616` — matches the
  expected hash. Read in full (105 lines).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (form-by-form audit below). (b) The parse failure is reproduced
and logged: my run of
`_build/install/default/bin/cardalog check <artifact>` from the repo root exits 1 with
`cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.clog:132:46-132:46: invalid character '['`.
Column 46 of line 132 is the `[` of the `module/2` export list — the identical
locked form the byte-locked fixture itself is rejected on
(`family_vesting_claim.clog:1:33`, reproduced: exit 1,
`CLOG-LC2-E-PARSE ... 1:33-1:33: invalid character '['`; HARNESS.md:74 baseline).

## Class 1 — Fidelity (blocking): PASS

Source policy traced element-by-element (Minting.hs read in full):

- `mpOwnerPkh = "a3f48e41257bd2dcd704ae173e1d25066d23d291d0b8a69c13522274"` (:79) →
  artifact `owner(pkh('a3f48e...2274'))` (.clog:146). Literal matches Minting.hs:79
  byte-for-byte; verified 56 hex chars / all-hex (python3). Consumed by the one
  expressible leg — the LD-D4 typed-fact form (authority LD-D4 example
  `beneficiary(pkh('070aaaad...'))`).
- `mpTokenName` = hex `4d5949454c44` (:59) → decoded "MYIELD" (verified:
  `bytes.fromhex('4d5949454c44')` → `MYIELD`); its only use is inside the gapped
  nOfMYield guard; recorded in header (.clog:21-22, :113-118) and LIMITATIONS.md
  cardalog bullet — no fabricated call site, per the CU-116 convention (CU-116.clog:97-99
  spot-checked: same TOKENNAME disposition).
- `mpDeadline = POSIXTime 1661612400000` (:80) → header records it and the ISO date;
  verified `1661612400` s = `2022-08-27T15:00:00+00:00` (python3). Only use is the
  gapped after-fence.
- nOfMYield guard (:97-102), including the absent-ownSymbol-key error case
  (Map.lookup Nothing ≠ Just …): recorded accurately (header .clog:25-32;
  LIMITATIONS.md cardalog bullet 2). Unexpressibility verified: no mint-field or
  Value-map relation exists anywhere on the attested surface (census below).
- Branch structure (:86-90): burn (n<0) → signedByOwner; mint (n≥0) → signedByOwner
  ∧ after-fence. Both branches' shared expressible conjunct (txSignedBy, :104-105) is
  carried as `tx_signer(TxInfo, Owner), owner(Owner)`; the one-clause collapse is
  justified and recorded (LIMITATIONS bullet 3; header :92-94 — two identical clauses
  would yield two solutions and break the semidet entry, LD-D1). Sound.
- `after` fence direction (CLG-16 helper-pinned): verified mechanically against the
  corpus-vendored Plutus —
  `repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:431`
  `after h (Interval _ t) = upperBound h > t`; :429 doc "Check if a value is later than
  the end of an 'Interval'"; :305 `upperBound a = UpperBound (Finite a) True`; :263
  bounds compared via `inclusiveUpperBound`. So `mpDeadline `after` range` ⟺ range's
  inclusive upper bound strictly below the deadline — pre-deadline mint window; default
  PosInf range never satisfies. All exactly as the header states (.clog:37-58). Era-matched
  usage citations verify: SimpleEscrow.hs:113-114 ("Can't redeem after the deadline" /
  `notLapsed = deadline params `after` txInfoValidRange txInfo`), Escrow.hs:211
  ("escrowDeadline-after", Redeem) and :214 ("escrowDeadline-before",
  `(escrowDeadline - 1) `before` ...`, Refund) — both inside the cited :209-216 span.
- Redeemer ignored (`_` at :85) → `_Redeemer` named ignore (.clog:157, CLG-05).
- Purpose: minting, preserved in header (`% purpose: minting`, .clog:8; "purpose is
  minting and is preserved", .clog:60). The minting-purpose narrowing gap (head matches
  every well-formed V3 purpose — strictly wider) is disclosed, never silently swapped
  to spending_script (header .clog:66-72; LIMITATIONS bullet 1).
- Net acceptance relation (CLG-17): "weaker than the source … no source-accepted
  context is rejected" — verified by hand against :86-90: every source-accepted
  execution requires signedByOwner in both branches, hence satisfies the clause; the
  clause additionally accepts non-minting purposes / guard-violating mint shapes /
  fence-violating ranges. Correct.
- No silent simplification found. V1→V3 schema translation (the locked surface speaks
  `cardano_plutus_v3`) follows the uniform campaign convention (CU-203 Helios, CU-041
  opshin, …); signatory semantics identical across eras; the era-differing details
  (MintValue zero-Ada invariant, AssocMap) live inside gapped legs.

## Class 2 — Surface legality (blocking): PASS

Form-by-form against the locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
(sha256 per style guide; read in full) and the Phase 8 authority (LD-D1–LD-D4 sections
extracted and read):

- `:- module(cu129_muesliswap_myield_contracts, [myield_mint/1]).` — fixture:1 shape;
  module name = unit's lowercase snake slug (CU-203: `cu203_nft_multisig` — same
  convention).
- `:- use_module(cardano_plutus_v3).` — fixture:2. No datum module imported — correct
  for a datumless minting policy (the source's MintingParams is a lifted validator
  parameter, not a datum); matches the accepted CU-203 skeleton note (CU-203.clog:69-71).
  Fabricating a datum import would violate A7.
- `:- plutus(v3).` / `:- export_validator(myield_mint/1).` — fixture:5-6 shapes; entry
  name policy-descriptive snake_case (CLG-14).
- `:- traversal_bound(tx_signer/2, signatories_of(1)).` — fixture:7 verbatim; required
  because the clause enumerates signatories (CLG-13).
- `:- predicate(owner/1). / :- argument(owner/1, 1, payment_key_hash, in). /
  :- determinism(owner/1, semidet).` — LD-D3 authority-sanctioned supplemental forms
  (authority example: `required_signer/2` … `payment_key_hash, in` … `semidet`); a
  signer test consumes a key → in/semidet. Prolog-shaped, not Mercury (CLG-12). Same
  form as accepted CU-203.clog:87-89 (admin/1).
- `owner(pkh('a3f48e…2274')).` — LD-D4 typed pkh/1 constant (authority example
  `beneficiary(pkh('070aaad…'))`); 56-hex validated.
- Head `myield_mint(script_context(TxInfo, _Redeemer, _ScriptInfo))` — script_context/3
  compound (fixture:11); `_Redeemer`/`_ScriptInfo` named ignores (CLG-05, fixture:13).
  `minting_script/1` is NOT used — verified unattested: `grep -rn "minting_script"`
  over `test/family/locked_fc01/` and `examples/family/contracts/*/cardalog/` returns
  nothing; the `_ScriptInfo` stand-in is the CU-203-recorded disposition (CU-203.clog:35-40).
- Body `tx_signer(TxInfo, Owner), owner(Owner).` — imported relation call
  (fixture:18, CLG-06) + proper fact call (not the LD-D4 `Key = beneficiary` unification
  mistake). Conjunction + final period. Determinism: ≤1 solution (owner appears at most
  once in the signatory set) → semidet entry contract satisfied.
- Comments: lines 1-130 are all `%`; no `/* */`, `#`, or foreign comment form
  (verified: `grep -vn "^%"` shows only line 131 blank + the program itself).
- No cut, `->`, `;`, `once/1`, `findall/3`, negation, meta-call, Mercury syntax,
  dossier draft forms, or cross-language spellings anywhere in the artifact.
- No invented relation: the unexpressibility claims are real — census over the locked
  fixture + all FC00-FC07 cardalog files + all corpus-idiomatic `*.clog`:
  attested `tx_` relations are only `tx_signer/2` (237), `tx_validity_start/2` (109),
  `tx_redeemer_constr/1` (68), `tx_output/2` (54), `tx_validity_strict_after/1` (25),
  `tx_validity_lower/1` (16), `tx_signed_by/1`, `tx_signatory/1`,
  `tx_redeemer_message/1`, `tx_tag/1` — no mint-field relation, no Value-map relation,
  no upper-bound validity relation (all validity views are lower-only, per CLG-07's
  "Only `tx_validity_start/2` is attested on the locked surface"). "TxInfo field 4" =
  mint verified in corpus-vendored `PlutusLedgerApi/V3/Contexts.hs` (txInfoMint is the
  5th field, index 4; 16 fields total, matching the authority's arity claim).

Route behavior is not the legality test (per the ask): the artifact's nonzero exit is
the pre-lock route rejecting the sanctioned locked bracket, reproduced above.

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked fixture and the FC00-FC07 canon: same directive skeleton and
order, percent-only comment discipline, policy-descriptive snake_case names
(`myield_mint/1`, `owner/1`), named ignores, one clause with conjunction and final
period, constants as typed facts with source-line comments. The artifact is a
form-for-form sibling of the accepted CU-203 pure-mint precedent (header structure,
skeleton note, LD-D3 block, pkh/1 fact, `_ScriptInfo` disclosure) — no deviation from
accepted campaign convention, no non-idiomatic-but-legal construct to flag. (CU-203's
LIMITATIONS.md likewise carries no CLG-12 note — CU-129's practice of citing CLG-12 in
the artifact header is at least as thorough; consistent.)

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the header audited; none
overstated, none fabricated:

- Both sha256s recomputed and match (see top).
- All file/line citations verified: Interval.hs :263/:305/:429/:431 (cited spans
  :261-263, :304-306, :429-432 contain them); SimpleEscrow.hs:113-114 (cited :110-114);
  Escrow.hs:211/:214 (cited :209-216); Minting.hs line refs for :49-55, :57-59, :63,
  :65-67, :69-74, :76-81, :79, :80, :85, :86-90, :97-102, :104-105 all match the file
  read in full.
- MYIELD decode, deadline ISO conversion, 56-hex owner literal: verified (python3).
- Unattestation claims (minting_script, mint-field/Value relations, upper-bound
  validity relations): verified by census (class 2).
- LIMITATIONS cardalog lane-uncertainties paragraph honestly discloses the grounding
  limit: the pinned repo's own 2022 plutus-ledger dependency is not vendored in the
  corpus, so the `after` reading rests on the corpus-vendored IntersectMBO/plutus
  (c3077e3665ff) plus era-matched plutus-apps usage — a corroborated inference,
  disclosed as such, not passed off as a direct read. (Independently, the adabasic
  sibling quotes the repo README's "minting must happen before the deadline", which
  agrees with the direction I verified mechanically.)
- Date pinning (2026-09-30 wave date vs 2026-10-02 session) disclosed; reviewer-stays-
  queued disclosed; sibling artifacts declared untouched.
- VERIFICATION.md cardalog block matches my reproduction (command, exit 1, mechanical
  state, diagnostic) — the recorded diagnostic `...clog:132:46-13` is a prefix
  truncation of my full `...clog:132:46-132:46: invalid character '['`; same first
  diagnostic line content, presentationally truncated (the ask's expected form is
  truncated identically). Informational only.
- Net-relation and posture claims verified sound (class 1).

## Class 5 — License/provenance (blocking): PASS

Header block complete and correct: unit-id CU-129-muesliswap-myield-contracts, corpus-row
CC-0129, source-repo, source-commit ece98ab609a9c11f5329f5532038fb33504aaa73,
source-path, source-sha256 (verified), license `unknown` recorded verbatim (W7
user-ruling promotion with empty corpus license record, disclosed in SOURCE.md:6 and
LIMITATIONS.md — disclosure judged per the ask, the underlying license question having
been settled by the user on 2026-09-30; nothing invented or upgraded), base-commit
(verified to exist), date 2026-09-30, lane `w7-cu-0129-cardalog` (consistent with the
accepted wave convention, e.g. CU-203's `w3-cu-0203-cardalog`), reviewer `queued` —
correct for a round-1 artifact (never self-accepted). SOURCE.md mirrors the same
fields and lists all five sibling artifacts, all present in the unit directory
(`ls` verified).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the cardalog gate: command
`dune exec cardalog -- check <artifact>` (via `_build/install/default/bin/cardalog`,
snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: <artifact>:132:46-13`. Reproduced by me this
session (exact command and output in the A6 section): exit 1, same diagnostic at
132:46. The failing form is the sanctioned locked bracket. Logged and consistent.

## Findings

1. **(Reconciliation item for the controller, not a per-cell defect — per the ask's
   W7 guidance.)** Unit-level posture divergence inside CU-129: cardalog and pascard
   carry the expressible owner-signature leg (net weaker than source), cabol carries
   an expressible subset with recorded fail-closed corners, while adabasic (fail-closed,
   accepts nothing) and karda (no entry exported, admits nothing) accept nothing
   (LIMITATIONS.md adabasic bullets, karda bullets). Individually disclosed; the unit
   tells two acceptance stories, so the controller should reconcile per unit (CLG-18
   spirit). No correction required to the cardalog cell.
2. **(Informational.)** VERIFICATION.md's cardalog diagnostic is prefix-truncated
   (`132:46-13`); the full first diagnostic line is
   `cardalog check: CLOG-LC2-E-PARSE: <artifact>:132:46-132:46: invalid character '['`.
   Same failure, same location; no revision needed.
3. **(Informational, cross-unit.)** The karda lane's uncertainty note flags CU-128's
   fence direction as inverted relative to this unit's verified reading. CU-129
   cardalog's direction is the correct one (mechanically verified here); the CU-128
   flag belongs to that unit's review/controller, not this cell.

No blocking findings in any of the six classes.

## Checks run (all this session, from the repo root)

1. `shasum -a 256` on the artifact and the corpus source — both match (artifact
   `e5c968…548`; source `0a376b…616`).
2. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `CLOG-LC2-E-PARSE: …:132:46-132:46: invalid character '['` (A6 reproduction).
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` (baseline;
   HARNESS.md:74).
4. Read Minting.hs in full (105 lines); line-by-line fidelity trace (class 1).
5. `sed`/`grep -n` on corpus-vendored Interval.hs (:263, :305, :429, :431), V3
   Contexts.hs (TxInfo field order), SimpleEscrow.hs (:113-114), Escrow.hs (:211, :214).
6. `grep -rn "minting_script|validity_upper|validity_end|tx_mint|mint_value"` over the
   locked fixture + FC00-FC07 cardalog dirs → no hits; relation census
   `grep -rhoE "tx_[a-z_]+(/[0-9])?"` over the same + all corpus `.clog` files.
7. python3: hex decode `4d5949454c44`→`MYIELD`; `1661612400`→`2022-08-27T15:00:00Z`;
   owner literal length/charset.
8. `git cat-file -t 2c2700dcc4b…` → `commit`; `git log --oneline -1` shows
   "review(stage0): accept finite R4 exit correction".
9. `grep -vn "^%"` on the artifact → header is percent-only (blank line 131, program
   from 132).
10. Read in full: artifact (.clog), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, style
    guide `sections/cardalog.md`, `REVIEW-RUBRIC.md`, locked fixture, CU-203.clog
    precedent; Phase 8 authority LD-D1–LD-D4 sections extracted from
    PHASE8-DESIGN-ACTIONS.html.

## Not checked

- The four sibling artifacts (.cabol/.pascard/.abas/.karda) are NOT under review in
  this cell; their VERIFICATION.md blocks were not re-executed (their content informed
  only the unit-level reconciliation finding).
- Campaign ledgers (coverage.jsonl, units.jsonl, review-log.jsonl, etc.) were neither
  read nor written, per the review laws; the lane-id consistency judgement rests on
  artifact-level precedent (CU-203), not on the ledger.
- No build was run (`dune`/`make` prohibited); the `cardalog` binary used was the
  existing `_build/install/default/bin/cardalog` snapshot, exactly as VERIFICATION.md
  records.
- Whether the repo's own 2022 plutus-ledger pin (cabal.project) matches the
  corpus-vendored c3077e3665ff Interval.hs semantics bit-for-bit — not vendored in
  the corpus, so not directly checkable; the artifact discloses exactly this limit,
  and the reading is corroborated by the README gloss and era-matched usage.
