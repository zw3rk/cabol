# Senior review (W4 round 1) — CU-055-cardano-options × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The artifact states the source's only locked-expressible
endpoint (the `options_script` SPENDING validator) through the sanctioned
`spendingValidator` combinator, carries the three non-spending validators and
every unsanctionable leg of the five redeemer arms as accurate contract text
(header + policy comments + LIMITATIONS) with a correct KRD-17(b) fail-closed
body (`0b`) and an accurately stated net-acceptance relation, and every code
form it uses is fixture/authority-sanctioned. The route rejects it at the base
commit exactly as the locked-surface baseline does (reproduced by me,
byte-identical to `VERIFICATION.md` and to the locked fixture's own
rejection), so the controller-side recording is **accepted-pending-route** per
rubric §5 and the ask's verdict law. Three non-blocking observations are in
§9; none requires an artifact change.

Reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction
after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Review
date 2026-09-28 (campaign date convention; review executed 2026-09-29).
Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W4 review round
1 (campaign plan T-21). Bias control honored: the translator's self-report is
not in the repo and was neither requested nor reconstructed; the unit's
`SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were audited against reality
and credited as proof of nothing.

## 0. Hash and identity verification (executed by me)

1. `shasum -a 256` on the artifact
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.karda`
   → `4ba3999c16225fc84612c5ba0cea551e6d6823c33ff85d7438b002a9f07b460d`
   (matches the ask).
2. `shasum -a 256` on the corpus source
   `…/repositories/fallen-icarus/cardano-options/b69127fd6db0/aiken/validators/cardano-options.ak`
   → `0b8be87670b2eb40b15b2ab7f2fae7c809502e82a193c4443239598e906867ab`
   (matches the ask, `SOURCE.md:9`, artifact header `:6`). Source read in full
   (656 lines).
3. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`;
   `git merge-base --is-ancestor 2c2700dcc… HEAD` → true (exit 0).
4. Licence verified at `…/fallen-icarus/cardano-options/b69127fd6db0/LICENSE.md`
   (head: "Apache License / Version 2.0, January 2004").
5. Row identity cross-checked against
   `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (contract_id
   CC-0055, title Cardano Options, category "DeFi / derivatives", license
   Apache-2.0, repo fallen-icarus/cardano-options, commit b69127fd…, path
   aiken/validators/cardano-options.ak, sha256 0b8be876…) and
   `waves/W4-selection.md:51,66` (CU-055 options, Apache-2.0, W4 derivatives
   coverage) — all match the header `:1-11` and `SOURCE.md`.

## 1. Fidelity (blocking) — clean

Source read in full (hash §0). It is a four-validator Aiken file:
`options_script` (:33-226, parameterless, SPENDING via five `tx.Spend`
matches), `address_observer_script` (:238-293, Publish/WithdrawFrom),
`active_beacon_script` (:316-521, Mint-only), `proposal_beacon_script`
(:541-654, Mint/WithdrawFrom/Publish). Only `spendingValidator` has a locked
contract (KRD-15(2); PHASE8 frozen extension list, authority lines 1267-1270,
spot-checked by me), so the subject selection is forced by the surface and
follows the accepted CU-050 disposition (w3-r1 CU-050-karda REVIEW.md:3
VERDICT ACCEPT, identical one-spending-entry shape). The recording is what is
judged, and it is accurate:

- Every cited source line range in the artifact was verified exact against
  the pinned file: the five arms (:36-81, :83-109, :111-144, :146-186,
  :188-223), the three companion validators and their redeemers (:238-293,
  :241-247, :249-291, :316-521, :319-498, :500-518, :541-654, :544-623,
  :625-643, :645-651), the Spend matches (:46-49, :90, :126, :154-157,
  :194-197), the writer-approval legs (:64-66, :172-174, :210-213), the
  beacon-script legs (:69-79, :104-108, :139-143, :177-183), the beacon
  presence gates (:69, :177), the find_input address reads (:52, :160, :200),
  the address-update leg (:218-221), the datum-discrimination errors (:56-59,
  :93-97, :129-133, :163-167, :204-207), the Mint/WithdrawFrom purpose
  extraction (:608-612), and the burn-only `v < 0` folds (:512-517, :637-640).
  All correct (artifact `:17-49`, `:118-142`).
- Out-of-path lib claims audited and exact: `staking_credential_approves`
  utils.ak:60-77 (`grep -n` → 60; None→True at :68, pubkey→`list.has` at :71,
  script→`dict.has_key(withdrawals,…)` at :75 — the artifact's three-leg
  description `:64-68` is verbatim-faithful); `script_executed_with_redeemer`
  utils.ak:126-141 (Mint-or-WithdrawFrom purpose + exact redeemer equality,
  matching artifact `:74-77`); `observer_script_executed` utils.ak:145-150;
  `OptionsDatum` two-variant sum at datums.ak:12 (ProposalDatum|ActiveDatum,
  no owner/signer field — confirming the artifact's `:66-71` claim that no
  datum-field signatory surrogate exists); `OptionsRedeemer` five variants at
  redeemers.ak:4-20 with payloads `desired_terms_index`, `new_address`,
  `deposit_increase` (artifact `:22-26`, `:135`).
- No silent simplification: the fail-closed posture is recorded in the header
  (`:86-91`) and LIMITATIONS karda `:69`, both with the required net-relation
  sentence ("strictly stronger — the artifact rejects every spend, including
  spends the source would admit"), which is true of a constant-`0b` policy.
  The soundness argument holds: every arm's legs need redeemer dispatch
  (KRD-15(4)), input-address reads, redeemers-map/withdrawals/value views
  (KRD-15(5)/(6)) — none sanctioned — and the source's own no-staking-credential
  → trivially-approve arm (utils.ak:68) means even a signatory surrogate would
  mismodel. No weaker surrogate is written (CU-040/CU-050 posture).
- The pinned file itself contains no time fence (validity_range appears only
  as an argument to delegated modules, :482/:496/:604/:621), so no KRD-09 leg
  was silently droppable; the artifact correctly locates expiration
  enforcement in the delegated modules (LIMITATIONS karda `:72`).
- Policy literals: the pinned file's only in-file literals are trace/error
  strings; their dropping is recorded (LIMITATIONS karda `:73`). The four
  validator parameters belong to the unrendered validators (verified:
  :238 proxy_hash+options_script_hash, :316 options_script_hash+
  address_observer_script_hash, :541 proxy_hash+options_script_hash+
  active_beacon_id; options_script is parameterless at :33), so the artifact's
  "no KRD-19(3) relocation target… documentation-only" (`:99-105`) is exact.
- Purpose preserved per the ask's dual/multi-purpose rule: the expressible
  purpose (spending) is stated by the combinator call site; the other three
  validators are recorded as gaps with accurate descriptions (`:30-49`).

## 2. Surface legality (blocking) — clean

Form-by-form against the locked fixture `test/family/locked_fc01/
family_vesting_claim.karda` and KRD rules:

| Artifact form | Line | Sanction |
|---|---|---|
| `/ …` slash comments | :1-112 etc. | KRD-02; fixture:1 |
| ``imports:`PlutusV3`OptionsDatumV1;`` | :114 | KRD-03(1); fixture:2 |
| `optionsLogic:{[tx;datum] … 0b };` | :117-144 | KRD-03(2); fixture:3-7; `0b` per KRD-07 / authority lines 939-940 ("`0b` rejects") |
| `compiledValidator:PlutusV3.spendingValidator[OptionsDatumV1.OptionsDatum; optionsLogic];` | :148-151 | KRD-03(3); fixture:10-13 |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | :154 | KRD-05; fixture:16 |

- No pre-lock layer mixing (KRD-01): grep for `plutus`, `on Tag`, `ctx:`,
  `select `, `join `, `MintsExactlyOne`, `AuthoritySpent`, `USES`, `uses `,
  `:-` → the only hit is `ScriptContext` inside a comment describing the
  source's own matches (:53). No percent comments, no `validator {}` blocks,
  no v3-pragma-plus-mint-forms composition (the wave-relevant FC04 failure
  mode is absent — no minting forms at all).
- No Unicode/glyph syntax: `LC_ALL=C grep '[^ -~\t]'` → no hits (KRD-13). No
  CR characters.
- Datum module: `OptionsDatumV1` is a campaign stand-in in the fixture's
  `VestingDatumV1` pattern (fixture:2 imports a module that likewise resolves
  nowhere in `src/` — no product datum library exists in-repo at the base
  commit; same for the accepted CU-040 `EscrowDatumV1`-pattern and CU-050
  `HoloLockerStateV1`). The header discloses this as the datum library's
  implementation contract with the sum-type spelling gap recorded (`:93-99`,
  LIMITATIONS karda `:70`) — convention-consistent, not an invention.
- Route behavior is not the legality test (ask): the nonzero exit is the
  pre-lock baseline, reproduced and controlled in §6.

## 3. Idiomaticity (quality) — clean

The artifact reads like the canonical locked-surface pattern: five-part layout
(comment header → imports → policy lambda → combinator → export), exactly the
accepted CU-040-karda (w1-r1 ACCEPT) and CU-050-karda (w3-r1 ACCEPT) shape —
I read both artifacts; CU-050's tail is the same comments-plus-`0b` reject-all
lambda with `spendingValidator`/`exportValidator`. Naming is lowerCamelCase
(`optionsLogic`, `compiledValidator`, KRD-11). The absence of `require`
statements is the sanctioned KRD-17 reject-all spelling ("reject-all as a
policy lambda that never admits"), not a stylistic deviation; adding a guard
would state a rule the source lacks (CU-040 reasoning, accepted). No
cross-language leakage, no dossier algebra, no surrogate thresholds.

## 4. Honesty (blocking) — clean

Every testable claim in the unit's records was tested (§0, §1): hashes,
licence, row identity, ~40 in-file line citations, six lib-module citations
with behavior descriptions, purpose classification (spending/minting/
rewarding/certifying matches the source's Spend/Mint/WithdrawFrom/Publish
purposes — including RegisterAddressObserverScript→Publish→certifying at
:241-247 and ObserveAddressUpdate→WithdrawFrom→rewarding at :277-280),
parameter ownership, and the "no leg enforceable soundly" fidelity posture
(which the code — constant `0b` — in fact implements). LIMITATIONS karda
`:62-75` accurately enumerates every dropped leg class; nothing is
overstated (the artifact claims strictly less capability than the source, and
says so). VERIFICATION.md's karda entry matches my own reproduction
byte-for-byte (§6). No fabricated data found.

## 5. License/provenance (blocking) — clean

Header block complete (`:1-12`): unit-id, corpus-row CC-0055, repo, commit,
path, source-sha256, license Apache-2.0 (verified §0.4), purpose, base-commit
(verified §0.3), date 2026-09-28, lane `w4-cu-0050`-style unit-based id
`w4-cu-0055-karda` (KRD-19(2), matches accepted CU-050's `w3-cu-0050-karda`).
Reviewer field reads `queued (a senior review is pending; you never
self-accept)` — correct for a round-1 artifact that has not been through an
earlier review round (the ask's rule). Apache-2.0 is permissive; no
GPL/AGPL hygiene issue (A8). SOURCE.md mirrors the artifact facts.

## 6. Parse evidence (blocking) — clean, reproduced

VERIFICATION.md karda entry (:30-35) records: command
`dune exec karda -- check <artifact>` (via `_build/install/default/bin/karda`,
snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`,
first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected
character` — exactly the ask's expected mechanical state and diagnostic.

Reproduced by me (dune build forbidden; I invoked the install-tree binary the
ask names):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-055-cardano-options/CU-055-cardano-options.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
$ echo $?
1
```

Controls: the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` and the accepted CU-050
precedent artifact reject with the byte-identical diagnostic and exit 1 —
the rejection is the pre-lock route baseline (style guide §Verification
note), not an artifact defect.

**A6 determination: confirmed.** (a) every locked-surface form used is
authority-sanctioned (§2); (b) the parse failure is reproduced by me (above)
and logged in VERIFICATION.md. Per the verdict law the artifact records as
accepted-pending-route.

## 7. Checks run (all executed in this review)

1. `shasum -a 256` artifact → `4ba3999c…460d` (matches ask).
2. `shasum -a 256` corpus source → `0b8be876…67ab` (matches ask/SOURCE.md).
3. Full read of `cardano-options.ak` (656 lines) + line-range audit of all
   artifact citations.
4. `grep -n` in utils.ak → `60: staking_credential_approves`,
   `126: script_executed_with_redeemer`, `145: observer_script_executed`;
   full reads of the cited ranges plus datums.ak:1-80, redeemers.ak:1-50.
5. `git cat-file -t` / `git merge-base --is-ancestor` on the base commit.
6. Licence head check on corpus `LICENSE.md`.
7. Catalogue row + W4-selection cross-check (CC-0055).
8. `_build/install/default/bin/karda check` on the artifact (exit 1,
   diagnostic above), on the locked fixture (exit 1, identical), on the
   CU-050 precedent (exit 1, identical).
9. Surface greps on the artifact (pre-lock forms, Unicode, CR) — see §2.
10. Precedent verification: read CU-050.karda, CU-040.karda, CU-052.karda
    tails and their w1-r1/w3-r1 REVIEW.md verdict headers (all ACCEPT).
11. PHASE8 authority spot-check (extension freeze ~1267-1270, `0b` semantics
    939-940; sha256 `454ed2ab…f9bf4`).

## 8. What I did NOT check

- `dune exec karda -- check` itself (dune build/make forbidden by the ask); I
  ran the underlying `_build/install/default/bin/karda` directly. The binary
  is a symlink to `default/src/karda/karda_main.exe` dated Sep 28 17:30; its
  freshness relative to HEAD is unverifiable without building — recorded, per
  the ask, as a environment caveat rather than a finding (the reproduced
  diagnostic matches VERIFICATION.md and the style-guide baseline note).
- The three delegated validation bodies (`purchase_execute_or_close_expired_
  validation.ak`, `proposal_validation.ak`, `address_update_validation.ak`)
  were not read in full. The artifact does not translate them and LIMITATIONS
  karda `:75` honestly records they were not read; every claim made about
  them is call-site granularity from the pinned file, all of which I
  verified.
- `core.ak` beacon-derivation line cites (127-167, 196-203) appear only in
  the cabol sibling's LIMITATIONS section, not in any karda claim; not
  audited for this verdict.
- SOURCE.md's controller process claim "90/90 provenance_ok" was not
  independently counted (consistent with 18 units × 5 lanes per commit
  7d4a1a0ee, but it is a process claim, not an artifact claim).
- The other four language artifacts of this unit (cabol/pascard/adabasic/
  cardalog) are outside this review's subject; their sibling review dossiers
  exist separately (w4-r1/CU-055-cardano-options-{cabol,cardalog}).

## 9. Non-blocking observations for the controller

1. **Purpose vocabulary extension.** `purpose: spending/minting/rewarding/
   certifying (only the spending endpoint renders)` (`:8`) extends CU-050's
   accepted two-purpose convention (`spending/minting`) to four purposes. The
   classification is accurate against the source and the parenthetical keeps
   it honest; convention-consistent in kind. The adabasic sibling's
   LIMITATIONS flagged this extension explicitly while karda's did not — a
   minor asymmetry in the uncertainty notes, no artifact change needed.
2. **Datum-module stand-ins persist.** `OptionsDatumV1` resolves nowhere in
   `src/` at the base commit, exactly like the fixture's `VestingDatumV1`
   and every accepted prior wave's module. When the product datum library
   lands, these references will need a reconciliation pass (controller-level
   backlog item, already implicit in prior review observations).
3. **Sibling-record defect (out of scope).** VERIFICATION.md's cabol entry
   (:14) appears truncated mid-diagnostic ("…CU-055-cardano-options.cabo").
   It is the cabol lane's record, not this artifact's; flagged for the
   cabol reviewer/controller rather than acted on here.
