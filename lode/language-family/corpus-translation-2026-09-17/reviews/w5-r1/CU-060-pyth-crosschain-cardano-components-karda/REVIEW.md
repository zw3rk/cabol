# REVIEW — CU-060-pyth-crosschain-cardano-components x karda (W5 round 1)

**Verdict: ACCEPT** (record as `accepted-pending-route`: a6_confirmed = true and the
base-commit route rejects the locked surface — reproduced below).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.karda`
- sha256 verified: `fa6fe9d37c2764bbe9bc1ceaeb637cbfbe66ec7ab8cee7073192ab390d134c57` (matches the ask)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (CLAUDE.md); date
  2026-09-29; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W5 review round 1 (campaign plan T-21). Reviewer is not the author lane.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law §2; A6 caveat §5).

## Class 1 — Fidelity (blocking): PASS

Source read in full: `…/repositories/pyth-network/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/validators/pyth_price.ak`
(215 lines; sha256 verified `e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9`).
Every policy-bearing element accounted:

- **publish (:17-20)** — `expect RegisterCredential {..}` then `True`: recorded as
  PUBLISH-CERT gap (artifact :84-87). No certificates view / expect on the locked
  surface (KRD-15(4)-(6) in `sections/karda.md:196-231`). Nothing expressible is
  dropped: the body's only policy content is the certificate discrimination.
- **withdraw WD-STATE (:23-24)** — `state.find(pyth_state.config, pyth_id, self.reference_inputs)`:
  recorded gap (artifact :89-92). Verified the finder really is reference-input/NFT/
  script-credential/inline-datum based: `lib/state.ak:17-33` (`assets.has_nft_strict`,
  `expect Script(_)`, `expect InlineDatum(state)`, `expect Some(...)` fails when no
  input qualifies) — read this session at the pinned commit; and `validators/pyth_state.ak:16-17`
  is exactly `pub const config = StateConfig { state_nft: "Pyth State", owner_nft: "Pyth Ops" }`
  as the artifact header (:41-42) claims.
- **WD-CREDENTIAL (:25)** — `expect Script(hash)`: recorded gap (artifact :94-96). Correct.
- **is_active_withdraw_script (:47-58)** — the one leg with spellable policy content.
  Primary arm `self.withdraw_script == hash` (:52 left) rendered as
  `withdrawScriptActive` (artifact :140-142): `matches:withdrawScript=hash` — exact.
  Deprecated arm `deprecated == hash && interval.includes(validity, range)` (:54-55)
  rendered as `deprecatedScriptActive` (artifact :156-161):
  `hashMatches:deprecatedHash=hash; lowerInside:rangeLower>=windowLower; upperInside:windowUpper>=rangeUpper`.
  **Direction verified against the pinned stdlib**: the source's `aiken.lock` pins
  `aiken-lang/stdlib` `v3.0.0`; fetched
  `https://raw.githubusercontent.com/aiken-lang/stdlib/v3.0.0/lib/aiken/interval.ak`
  — `pub fn includes(self: Interval, other: Interval) -> Bool` (line 653) reduces to
  `self.lower_bound <= other.lower_bound AND other.upper_bound <= self.upper_bound`
  (plus empty-interval corners). So `interval.includes(validity, range)` = the
  deprecation window contains the whole tx validity range — exactly what the two
  `>=` legs state over resolved inclusive bounds. The empty-interval corners of the
  stdlib (`is_empty(other)`→True, `is_empty(self)`→False) coincide with the kernel
  on all resolved-inclusive values (an empty window can satisfy the two conjuncts
  only for an empty range, where stdlib also returns True); no reachable divergence.
  The scalar disjunction `||` and the `list.any` traversal over
  `Pairs<ValidityRange, ScriptHash>` stay contract — recorded (artifact :107-114,
  LIMITATIONS karda bullet 4). No weaker surrogate fabricated (KRD-17(a), CU-084 lesson).
- **WD-UPDATES (:27-38)** — per-update `message.parse_and_verify(update,
  pyth.trusted_signers, self.validity_range)` under `list.for_each` with
  expect-failure: recorded gap, no surrogate (artifact :98-105). The stated contract
  was cross-checked against the corpus-mirrored dependency
  `repositories/pyth-network/pyth-lazer-cardano/217b5917228b/lib/pyth/message.ak:43-57`
  (parse binary message → `crypto.verify_ed25519_signature` → `is_trusted(signers,
  key, current)`): substantively accurate (see finding 3 for a wording nuance).
- **else arm (:42-44)** — `fail`: described in the header (:21, :42-44 cited); moot
  under the no-export posture; the tail states the net relation honestly
  (artifact :163-172: "deploys nothing — accepts nothing and rejects nothing…
  neither weaker nor stronger as a policy").
- **Parameter `pyth_id` (:16)** — recorded, not fabricated, no datum module to
  relocate into on a non-spending path (artifact :116-121; KRD-12/KRD-19(3)).
  Verified `StateId = PolicyId` at `lib/state.ak:14-15`.
- **Test scaffolding (:60-214)** — not translated, recorded (artifact :121-124;
  CU-041 disposition). Correct: host-side probes.
- Deprecated-entry provenance claims verified: `validators/pyth_state.ak:111-122`
  is exactly the `UpgradeWithdrawScript` arm prepending
  `Pair(previous_validity, pyth.withdraw_script)`; `:127-136` carries the
  `Pairs<ValidityRange, ScriptHash>` annotations. Wormhole context claim verified:
  `lib/wormhole/vaa.ak:45-59` is `parse_and_verify` with parser combinators, double
  `keccak_256`, secp256k1 keys, quorum check. DESIGN.md claim verified:
  `DESIGN.md:128-147` is the "Zero-withdraw trick" section, paraphrased accurately
  (artifact :21-25). aiken.lock claim verified: dependency block
  `pyth-network/pyth-lazer-cardano` `version = "main"` with etag `5b972db4175ec…`
  (`lazer/contracts/cardano/aiken.lock`, read this session).
- **Purpose never swapped**: dual certifying+rewarding source; no locked combinator
  for either; artifact registers no entry rather than fabricating a
  spendingValidator (artifact :71-80). This is the accepted CU-084/CU-104/CU-201
  disposition (KRD-17 no-export). Judge-the-recording rule satisfied.

## Class 2 — Surface legality (blocking): PASS

Code lines are exactly four constructs, all sanctioned (artifact :140-142, :156-161):

- `/`-comment header — locked layer (fixture `test/family/locked_fc01/family_vesting_claim.karda:1`;
  KRD-02). No percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch —
  one layer only (KRD-01). Fixture sha256 re-verified this session:
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`.
- `name:{[params] stmt;…};` pure lambda — fixture :3-7 shape; accepted precedents
  CU-084 `:57-61`, CU-089 `:78-81`, CU-088 `:153-156` (all read this session).
- `name:expr;` bindings, `=` equality, `>=` comparison, scalar `&` conjunction,
  trailing result name — CU-088 `:169-171` (`matches:assetName=rootKey; matches };`)
  and `:186-193` (`admissible:addressPreserved&…; admissible };`); `>=` in fixture
  :5 and CU-084 :59 / CU-089 :79. The artifact's kernels are line-for-line the same
  idiom as the accepted CU-088 kernels.
- No extensions used at all; the frozen extension list (module/`imports:`/
  `constrType`/`cast`/`spendingValidator`/`exportValidator`) confirmed in the
  Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
  "Karda:" freeze item, read at lines ~1267-1275: "Freeze module, top-level
  imports:, namespace resolution, constrType, cast, spendingValidator, and
  exportValidator contracts"). No invented syntax, no dossier algebra (KRD-13),
  no cross-language leakage, no unicode glyphs.
- No-export posture itself is sanctioned: KRD-17 ("no-export as withholding the
  exportValidator registration — DO (CU-084/CU-201 karda)"), style guide
  `sections/karda.md:299-302`.
- Wave-relevant mint-form hazard: not applicable — no FC04 mint forms, no v3 pragma.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical kernel idiom of this campaign's karda lane: lowerCamelCase
kernel names and short lowercase per-leg bindings (KRD-11; cf. CU-088
`rootElementMatchesKey`/`insertionContinuationAdmissible`), scalar `&` over per-leg
Booleans (CU-088 attested-family idiom), resolved-bounds-by-parameter device
(CU-089), net-acceptance-relation tail (KRD-17 requirement, CU-017 wording).
No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS, with three non-blocking precision notes

Audited every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md karda claim; none
overstates fidelity; the net-relation sentence exists and is truthful. Notes
(recorded for the controller; none affects the verdict):

1. **Census base count not reproducible exactly.** LIMITATIONS karda bullet 4 says
   "census over all 119 accepted .karda artifacts: zero code-line hits". My census:
   `find examples/corpus-idiomatic/cardano-2026-08-29 -name "*.karda" | wc -l` → **114**
   files on disk (including the 14 W5 first-round units, this one among them, which
   are not yet accepted). The substantive claim reproduces and holds a fortiori over
   any accepted subset: awk over all 114 files skipping `/`-comment lines found
   **zero** code lines containing `|`. The number 119 exceeds even the total on-disk
   count; treat as an imprecise census base, not fabricated evidence (the check's
   conclusion is what matters and it verifies).
2. **Purpose token separator.** Header :8 uses `certifying+rewarding` where the
   campaign's combined-purpose convention (CU-088 `purpose: spending/minting`) and
   this unit's sibling languages use `/`. Disclosed in LIMITATIONS karda
   uncertainties ("sibling languages may diverge — controller reconciles").
   Accurate in content; controller may normalize at integration.
3. **Crypto-family parenthetical.** Artifact :100-102 says WD-UPDATES needs "the
   keccak / secp256k1 family" — that is the Wormhole VAA sibling's machinery
   (`lib/wormhole/vaa.ak:45-59`, correctly cited as context at :66-69); the pyth
   message path itself is binary parsing + a single ed25519 verification +
   `is_trusted` (`lib/pyth/message.ak:43-57` in the dependency mirror). Both
   families are equally absent from the locked surface and the whole leg is a
   recorded gap either way, so no policy rendering depends on the wording. Likewise
   "verify its signatures" (plural) at :64 for what is one signature per update.

## Class 5 — License/provenance (blocking): PASS

Header (artifact :1-12) carries all A1 fields, each verified this session:
unit-id CU-060-pyth-crosschain-cardano-components; corpus-row CC-0060; repo
pyth-network/pyth-crosschain; commit 465e8dcb5592c57b4909a6cb933d58d6d6b50a43;
path lazer/contracts/cardano/validators/pyth_price.ak; source sha256 (verified);
license Apache-2.0 (matches corpus row; repo carries Apache-2.0 LICENSE); base
commit 2c2700dc… (matches campaign pin); date 2026-09-29; lane w5-cu-0060-karda
(follows the accepted w1-cu-0089/w4-cu-0088 convention); **reviewer: queued —
correct**, this artifact has not been through an earlier review round.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md karda section records the gate. Reproduced myself, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
$ echo $?
1
```

Exit 1 and first diagnostic line match VERIFICATION.md verbatim. Control: the same
command on the locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
produces the identical diagnostic and exit 1 — the rejection is the documented
pre-lock route behavior (style guide §Verification note; HARNESS.md baseline), i.e.
evidence, not a defect.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class 2 above). (b) The parse failure is reproduced and logged
(class 6 above; VERIFICATION.md already logged it, matching my run).

## Checks run (all this session, from the repo root unless noted)

1. `shasum -a 256` on artifact and pinned source — both match the ask's expected hashes.
2. Full read of `pyth_price.ak` (215 lines) and of the artifact (173 lines).
3. `sed -n` reads pinning header citations: `lib/state.ak:14-15,17-33`;
   `validators/pyth_state.ak:16-17, 111-122, 127-136`; `lib/wormhole/vaa.ak:45-59`;
   `DESIGN.md:128-147`; `cat aiken.lock` (dependency + etag).
4. `curl https://raw.githubusercontent.com/aiken-lang/stdlib/v3.0.0/lib/aiken/interval.ak`
   — `includes(self, other)` semantics (window-contains-range) verified.
5. Read dependency mirror `pyth-lazer-cardano/217b5917228b/lib/pyth/message.ak:43-72`.
6. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic above (A5/A6).
7. Same on the locked fixture → identical rejection; fixture sha256 re-verified.
8. Census: `find … -name "*.karda" | wc -l` → 114; awk filter for `|` on non-comment
   lines → zero hits.
9. Read precedents in full: CU-084, CU-088, CU-089 `.karda`; greps over CU-104/CU-201
   `.karda` (no-export posture).
10. Phase 8 authority html read at the Karda freeze item (lines ~1260-1285).

## What I did NOT check

- No `dune`/`make` run (forbidden by the ask); I used the existing
  `_build/install/default/bin/karda` binary exactly as the ask directed — it was
  present and executable, so no staleness finding arises.
- The campaign ledgers (`review-log.jsonl`, `units.jsonl`, `coverage.jsonl`) were
  not found by `find` under `lode/` at the searched location, so the exact count of
  *accepted* karda artifacts (LIMITATIONS' "119") could not be reconciled against a
  ledger; I report the on-disk census instead (finding 1). I did not enter the
  locked-surface migration dossier.
- The four sibling-language artifacts of CU-060 (cabol/pascard/adabasic/cardalog)
  are out of scope for this review; their SOURCE.md/LIMITATIONS sections were used
  only as context, credited as nothing.
- Corpus code was never executed (law); the corpus tree was only read.
- The etag→dependency-commit derivation is not auditable from the mirror dir name
  alone; the lane itself records it as not derivable, which is consistent with what
  I see (`aiken.lock` pins `main` + etag only).
- I did not verify KRD-16 fence mappings (not invoked: the artifact records that
  they do not apply, which is correct — interval-on-interval containment is not a
  valid_after-style fence and no sanctioned interval view exists here at all).

## Result

Six classes PASS; no blocking findings; three non-blocking precision notes recorded
above for the controller. `a6_confirmed = true`; route rejects the locked surface as
documented → record **ACCEPT / accepted-pending-route**.
