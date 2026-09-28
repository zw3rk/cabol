# Senior review — CU-085-merkleized-validator × pascard (W4 round 1)

**Verdict: ACCEPT** (plain acceptance — route parses clean; a6_confirmed: true)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi
allowance was exhausted (CLAUDE.md). Date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Campaign plan T-21 (W4 review round 1).

Zero blocking findings in all six rubric classes. Two non-blocking precision observations
recorded at the end. Per PAS-19's closing clause the fail-open posture was deferred to senior
review by the lane; **this review confirms the bare-accept fail-open posture** (reasoning in
§1) — the source module defines no acceptance relation of its own, no guard the source
demands is expressible on this surface, and inventing a guard would violate A7.

---

## 0. Checksums

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.pascard`:
  `c83399f5a2dc677d16dcea289fc7345b588502819937727a272fbab7de3751cf` — matches the ask.
  Verified myself with `shasum -a 256`.
- Corpus source of record
  `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/merkelized-validator.ak`
  (note the upstream file's own spelling "merkelized"): sha256
  `249ba161d14bf0645c5589e0b206d45331c5198868b78c05d1946d0c23d3b2e4` — matches the expected
  pin; verified myself with `shasum -a 256`, file read in full (122 lines).
- Companion checksums in `SHA256SUMS` (this directory).

Corpus row cross-check (read-only): `manifest/contracts.jsonl` carries `CC-0085` =
"Contract / example: Merkleized validator", "Canonical use case: Merkleized validation",
repo Anastasia-Labs/aiken-design-patterns — matching the ask and the artifact header.

## 1. Fidelity (class 1) — PASS

The pinned source is a lib/ module, not a validator: two generic redeemer record types
(`ComputationRedeemer<a, b>` :37-40, `ValidationRedeemer<a>` :45-47) and four `pub fn`s —
consumer-side `delegated_compute` (:53-77) and `delegated_validation` (:81-99), which fetch
the withdrawal redeemer via `get_withdraw_scripts_redeemer_at` and compare the coerced input
(:73, :98); withdrawal-side `computation_withdrawal_wrapper` (:104-111) and
`validation_withdrawal_wrapper` (:116-121), which apply caller-supplied callbacks
(:109-110, :120). I verified every source-line citation in the artifact header against the
pinned file myself: :53-77, :81-99, :104-111, :116-121, :37-40, :45-47, :26-36 (doc
summation prose), :73, :98, :110, :120 — all exact. The dependency citations are also exact:
I read `utils.ak` in the same pinned tree; `get_withdraw_scripts_redeemer_at` spans
utils.ak:18-26, with `expect Some(rdmr_pair) = redeemers |> list.at(redeemer_index)` at
utils.ak:23 and `expect Withdraw(Script(withdraw_script_hash)) == rdmr_pair.1st` at
utils.ak:24, `Pairs<ScriptPurpose, Redeemer>` at :20 — exactly as the header and
LIMITATIONS bullets 4-6 state.

Every policy-bearing element of the source is either analyzed in the header or recorded as a
gap with a correct rule cite. All six gap families check out against the style guide:

| Source element | Gap cite | Verified against |
|---|---|---|
| positional `list.at` lookup under `expect Some` (utils.ak:23) | PAS-15(6),(8) | sections/pascard.md:360-361 (loops/collection iteration; Option/Some/None partial lookups) — no collection-access form exists in either register |
| purpose construction/equality (utils.ak:24) | PAS-15(11) + "no purpose-inspection form" | sections/pascard.md:365 (only `>=` evidenced, FC03:6); no register form inspects a script purpose |
| `Pairs<ScriptPurpose, Redeemer>` argument type | PAS-15(9) | sections/pascard.md:363 (`list of T max N` barred) |
| generic redeemer records | PAS-04 (generics), PAS-15(3),(10) | sections/pascard.md:119 (PAS-04 DON'T: generics; evidenced field types PaymentKeyHash/Integer only) — the source's fields are type variables, so any concrete field type would fabricate (A7) |
| coercer/computation/validation callbacks `fn(Data) -> a` etc. | PAS-15(7) | sections/pascard.md:361 (function/procedure declarations) |
| equality checks :73/:98/:110 | PAS-15(11) | sections/pascard.md:365 — no equality operator evidenced |

No silent simplification: the bare `accept` is the recorded posture, not a silence — the
header states it ("documented fail-open (PAS-19(c) … a recorded deviation, not a silence",
artifact :59-60) and the LIMITATIONS pascard section states the net acceptance relation
exactly as PAS-19 demands: "neither stronger nor weaker vs the module itself (it defines no
acceptance relation), strictly weaker (accepts a strict superset) vs any consumer validator"
(LIMITATIONS :33). That relation is correct: a lib module defines no on-chain endpoint, so a
skeleton accepts nothing the module's own code would reject, while trivially accepting
everything any consumer validator built on these helpers would gate.

Purpose/subject (A9, PAS-20): the source declares no script purpose — verified by my full
read (only `pub type`/`pub fn`; no `validator` keyword). The pattern's delegated-to script
is a withdrawal/staking validator (source :49-51, :101-103 docstrings), and `rewarding` is
unspellable (PAS-15(13), sections/pascard.md:367). The lane rendered the expressible subset
as a purpose-less clauseless shell and disclosed the dropped `purpose spending` alternative
in header and LIMITATIONS — the PAS-20 procedure followed exactly. No purpose was swapped.

A7: I read the source in full — no signers, deadlines, amounts, hash literals, or mint logic
exist in it, and none appears in the artifact. The doc-comment summation `[1,2,3,4,5] -> 15`
(:26-36) is prose, correctly not translated.

## 2. Surface legality (class 2) — PASS

The executable body (artifact :85-89) is exactly the FC00 canonical shape
(`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`):
`program MerkleizedValidator;` / `params Context` / `begin` / `accept` / `end.` — PAS-17
shell 1 (clauseless route register, sections/pascard.md:435-441), no era clause, no purpose
clause, no declarations. The header is the PAS-02 `(** … *)` block form
(sections/pascard.md:63-77; FC06 sets the comment form). No invented syntax, no
dossier-only forms, no cross-language leakage — the only constructs in the file are the
sanctioned shell plus the comment. The W4 minting-shell warning is moot: no FC04 forms
appear. The route parses the file clean (see §6), consistent with shell 1 being the
route-register arrangement.

## 3. Idiomaticity (class 3) — PASS

Naming per PAS-14: program name `MerkleizedValidator` is the unit slug in PascalCase, the
same derivation as CU-089 `ValidityRangeHandling` and CU-084 `TransactionLevelMinting`.
Structure matches the accepted same-repo precedent for purpose-less library rows — CU-089
pascard (`purpose: none (library module …)`, clauseless shell 1), which I read; CU-085
correctly carries no `type` declarations where CU-089 carried one, because CU-089's source
enum was non-generic while CU-085's records are type-variable-parameterized — declaring
them would fabricate. The FC00-minimal skeleton is the honest ceiling for this row. No
non-idiomatic-but-legal constructs found.

## 4. Honesty (class 4) — PASS

Every testable claim in SOURCE.md's pascard section, LIMITATIONS' pascard section + lane
uncertainties, and the artifact header was tested by me:

- All source/dependency line cites: exact (§1 above).
- All gap rule cites: match the style guide's numbered items (§1 table).
- Precedent claims: CU-089 pascard is indeed clauseless shell 1 with `purpose: none`
  (read); CU-084 and CU-086 pascard are indeed `purpose spending` shells (read). The
  header's structural contrast is sound — CU-085's source itself ships the withdrawal-side
  wrappers, unlike those consumer-helper precedents (see observation O-1 for a precision
  nit).
- The lane honestly discloses that it did NOT run the parse gate ("lane law bars
  parsers/compilers", LIMITATIONS :36) and defers to the controller — VERIFICATION.md then
  records the controller's run, which I reproduced exactly (§6). No fake verification data.
- The sibling-lane purpose divergence (abas `spending`, karda `none`, cardalog
  `spending+withdrawal`, pascard `none`) is disclosed in LIMITATIONS :39 and deferred to
  controller reconciliation per PAS-20 — honest, not papered over.
- No fidelity overstatement found: the header's claims are precise about what is and is not
  expressible, and the "illustrative prose, not policy" reading of the doc example is
  correct.

## 5. License / provenance (class 5) — PASS

The header carries all A1 fields (artifact :72-83): unit-id, corpus-row CC-0085,
source-repo, source-commit `dab05940…`, source-path, source-sha256, license MIT,
purpose, base-commit `2c2700dcc4b9…`, date 2026-09-28, lane `w4-cu-0085-pascard`, reviewer
`queued`. Every value matches the ask and the corpus manifest row (§0). MIT is
license-hygienic (A8 — no GPL/AGPL question). `reviewer: queued` is correct for a W4
round-1 artifact (never self-accept; the ask's queued-plus-reviewer-id form applies only
after an earlier round). Lane id matches the campaign's wave convention (`w2-cu-006-…`,
`w4-cu-0010-…`, `w4-cu-0087-…` observed in accepted artifacts; PAS-21(2) unit-based form).
SOURCE.md's pascard section matches the artifact header verbatim in purpose and path.

## 6. Parse evidence (class 6) — PASS

VERIFICATION.md (pascard section) records: command via `_build/install/default/bin/pascard`
(snapshot of `dune exec pascard -- parse`), exit 0, mechanical state parsed-clean, first
diagnostic line `name: MerkleizedValidator`. I reproduced the gate myself from the repo
root, exactly as the ask names it:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.pascard
name: MerkleizedValidator
params: [Context]
body: [accept]
EXIT=0
```

Exit 0; first diagnostic line matches VERIFICATION.md's record. No failure to log — the
artifact is route-register and parses, exactly as the style guide's parse-gate note
(sections/pascard.md:382-384) expects for shell-1 forms.

**A6 determination:** every form the artifact uses is authority-sanctioned (FC00 body +
PAS-17 shell 1 + PAS-02 header — §2), and there is no parse failure to reproduce; the
successful parse is reproduced above. a6_confirmed = true. Per the ask's verdict law the
route accepts, so this is a plain ACCEPT, not accepted-pending-route.

---

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact + corpus source — both match the ask's pins.
2. Full read of the pinned source (122 lines) and of `utils.ak:1-40`.
3. `_build/install/default/bin/pascard parse <artifact>` — exit 0, output above.
4. Read style guide `sections/pascard.md` (535 lines) in full; locked exemplar
   `test/family/locked_fc01/family_vesting_claim.pascard`; `FC00-always-accept` canonical.
5. Read precedent artifacts CU-089 / CU-084 / CU-086 `.pascard` (tails incl. headers);
   grepped their pinned sources' exports (`tx-level-minter.ak`, `parameter-validation.ak`).
6. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full (all five language sections).
7. Read-only corpus manifest grep for `CC-0085` (`manifest/contracts.jsonl`).
8. Convention greps: lane ids across waves in accepted artifacts.
9. Read the sibling dossier `CU-056-cardano-swaps-pascard/REVIEW.md` + `SHA256SUMS` for
   format consistency.

## What I did NOT check

- I did not run the other four languages' gates (cabol/adabasic/karda/cardalog) — out of
  scope for this pascard review; their VERIFICATION.md entries are untested by me.
- I did not build anything (`dune build`/`make` forbidden by the ask); the pascard binary
  at `_build/install/default/bin/pascard` was present and current enough to reproduce the
  recorded gate, so no staleness finding arises.
- I did not adjudicate the cross-language purpose reconciliation (abas `spending` vs karda
  `none` vs cardalog `spending+withdrawal` vs pascard `none`) — that is controller business
  per PAS-20; I only confirm this artifact's own choice is precedented and disclosed.
- I did not verify campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl) —
  read-avoided per the hard laws except where the ask itself supplied their content.
- CU-086's full source policy (whether all its exports truly serve only spending
  validators) was spot-checked, not audited in full — see O-1.

## Non-blocking observations (no action required for acceptance)

- **O-1 (precision nit, header :36-37):** "CU-084/CU-086 took `purpose spending` only where
  all exports served spending validators" is slightly loose for CU-086 —
  `parameter-validation.ak:26` contemplates a minting-script consumer ("the dependent
  script (i.e. the minting script in the example above)"). The structural contrast the
  sentence drives at is nonetheless sound: CU-085's pinned file itself defines the
  withdrawal-side wrappers for the "computation staking validator" (:101-103, :113-115),
  which no same-repo precedent does. No correction needed.
- **O-2 (for the controller's PAS-20 reconciliation):** the corpus manifest's CC-0085 row
  nominally labels "Script purpose: Spending", while this artifact records `purpose: none`
  grounded in the actual pinned source (a lib with no validator) per the CU-089 precedent,
  with the spending alternative disclosed. The unit's four sibling lanes recorded three
  different purpose tokens; LIMITATIONS :39 already flags this for reconciliation. This is
  the designed disclosure path working, not a defect of the pascard artifact.
