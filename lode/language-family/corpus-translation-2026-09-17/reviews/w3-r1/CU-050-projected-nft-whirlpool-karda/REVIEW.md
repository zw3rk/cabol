# Senior review (W3 round 1) — CU-050-projected-nft-whirlpool × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The artifact states the source's expressible purpose (spending)
through the sanctioned `spendingValidator` combinator, keeps the minting half
and every unsanctionable leg of the spend endpoint honestly recorded as
contract text with a correct KRD-17(b) fail-closed body (`0b`) and an accurate
net-acceptance relation, and every code form it uses is fixture/authority-
sanctioned. The route rejects it at the base commit exactly as the locked
surface baseline does (reproduced by me, byte-identical to `VERIFICATION.md`
and to the locked fixture's own rejection), so the controller-side recording
is **accepted-pending-route** per rubric §5 and the ask's verdict law. Five
non-blocking observations are recorded in §8 for the controller; none requires
an artifact change.

Reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction
after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet
section 2). Review date 2026-09-27 (campaign date convention; review executed
2026-09-28). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
W3 review round 1 (campaign plan T-21). Bias control honored: the
translator's self-report is not in the repo and was neither requested nor
reconstructed; the unit's `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were
audited against reality and credited as proof of nothing.

## 0. Hash and identity verification (executed by me)

1. `shasum -a 256` on the artifact
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.karda`
   → `18dc59f585a91f584f5442da5bd3cf5808ece57b9b3cfee033a8e7e70ca76c7a`
   (matches the ask).
2. `shasum -a 256` on the corpus source
   `…/repositories/PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak`
   → `b0189eed56c95664b8a3d73e78a7dc93076cc620fc71b560ba7dc64d6546b813`
   (matches the ask, `SOURCE.md:9`, artifact header `:6`). Source read in full
   (436 lines).
3. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`;
   `git merge-base --is-ancestor 2c2700dcc… HEAD` → true (exit 0).
4. Licence verified at
   `…/PaimaStudios/projected-nft-whirlpool/53f8840c2535/LICENSE:1-2`
   ("MIT License / Copyright (c) 2023-Present dcSpark").
5. Row identity cross-checked against `waves/W3-selection.md:90` (CU-050,
   Projected NFT Whirlpool, NFT / interoperability, MIT,
   `PaimaStudios/projected-nft-whirlpool :: cardano/validators/hololocker.ak`,
   "mint+spend coupling", Historical/superseded flag) and the catalogue row
   `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (contract_id
   CC-0050, same repo/commit/path, license MIT) — all match the header.

## 1. Fidelity (blocking) — clean

Source read in full (`hololocker.ak`, 436 lines, hash verified §0). It is a
dual-purpose Aiken multi-validator: `spend` (:85-198) runs the
Locked→Unlocking state machine over a `State{owner,status}` datum with a
`Redeem` redeemer, `mint` (:203-247) mints/burns the uniquely named `Receipt`
owner tokens. Purpose is preserved per the ask's dual-purpose rule: the
expressible purpose (spending) is stated by the combinator call site
(LD-K3), and the minting half is recorded as a gap (artifact `:87-113`,
LIMITATIONS karda `:63`) — the recording is what is judged, and it is
accurate and complete.

Every policy-bearing literal, branch, operator and state transition of the
source is traceable in the artifact header/lambda contract or in
LIMITATIONS.md (karda section `:63-72`), each with a source line citation I
checked against the file:

| Source element | Where recorded | Check |
|---|---|---|
| `Redeem` redeemer :59-64 (partial_withdraw, nft_input_owner, new_receipt_owner) | artifact `:31-39`, LIMITATIONS `:64` | ✓ KRD-15(4); combinator passes no redeeder — matches authority `spendingValidatorApply` (calls `userFunc[ctx`tx;typedDatum]`) |
| PKH leg `list.has(extra_signatories, signer)` :114 | artifact `:44-47`, LIMITATIONS `:66` | ✓ precise: membership is sanctioned (`tx`signatories`) but the operand sits inside the unreadable owner variant; no surrogate invented |
| NFT leg :119-131 (input lookup + `quantity_of == 1`) | artifact `:47-49`, LIMITATIONS `:67` | ✓ KRD-15(5)/(6) |
| Receipt leg :134-157 (own script credential :135-137, burn −1 :142, Locked rotation mint +1 :145-151) | artifact `:49-53`, `:107-113`, LIMITATIONS `:67` | ✓ semantics correct — see honesty §4(a) on the sibling's contrary claim |
| Own-input find :99-100,123-127 | LIMITATIONS `:67` | ✓ |
| Locked branch: `Finite(upper)` :164-166 | artifact `:53-57`, LIMITATIONS `:68` | ✓ only documented validity view is the lower bound (KRD-06; authority text verified: "returns the effective finite lower bound… infinite or malformed bound rejects when accessed") |
| Continuation datum `upper + minimum_lock_time` (300000, :75,169-176) | artifact `:57-59`, LIMITATIONS `:70` | ✓ |
| `find_outputs_offset` inline-datum search :178-179,252-264 (incl. implicit out_ref check) | artifact `:59-61`, LIMITATIONS `:67` | ✓ the "datum equality implicitly checks the embedded output reference" reading matches source comment :258 |
| partial vs full dispatch :181-186 | artifact `:33-36`, LIMITATIONS `:64` | ✓ |
| `check_partial_withdraw_outputs` :266-325 (remainder Locked :283-286, min-UTXO `in <= rem + out` :309, ada_policy equality :310-311, exact native split :313-322, address equality :324) | artifact `:61-67`, LIMITATIONS `:67` | ✓ all four conjuncts and the tolerance direction correct |
| `check_full_withdraw_outputs` :327-358 (:352-353, :355, :357) | artifact `:61-67`, LIMITATIONS `:67` | ✓ |
| `ada_policy=""`/`ada_token_name=""` :77-79 | artifact `:63-64`, LIMITATIONS `:70` | ✓ |
| Unlocking branch `for_how_long <= lower` :189-196 | artifact `:69-74`, LIMITATIONS `:68` | ✓ incl. the honest design note that unconditional lower-bound access would add a rejection the Locked path never makes (:160-187 reads only its upper bound) |
| mint endpoint :203-247 — BurnTokens all `== -1` (:219-226); MintTokens base = `cbor.serialise(first input.output_reference)` (:228-231); expected names `blake2b_256(base ++ counter)` counters total..1 (:420-435); per-token quantity 1 + expected-list membership + inline `State{Receipt(name),Locked}` output at the script's own credential (:364-416); −1 skipped because the mint value is transaction-global (:400-411); any other quantity fails (:413) | artifact `:87-113` (kept as contract, not code) | ✓ every clause checked against the source; the no-minting-entry disposition is the recorded CU-084/CU-201 precedent (both pilot ACCEPT) — the frozen extension list has no minting combinator (verified against the Phase 8 authority freeze list) |
| Datum `State{owner,status}` :18-24; `Owner` PKH/NFT/Receipt :44-53; `Status` Locked/Unlocking :28-40 | artifact `:115-125` (module contract), LIMITATIONS `:65` | ✓ field order `owner, status` matches :21-23; variant payloads match exactly; no constructor-tag claims made (avoids the CU-016-r1 F-1 error class) |

No silent simplification: the policy body is uniformly the KRD-17(b)
fail-closed rung with the net-acceptance sentence stated (artifact `:80-85`,
LIMITATIONS `:69`): strictly stronger, rejects every transaction — true of
the constant `0b` body under the combinator's
`require["validator returned false";result]`. The choice not to write any
weaker surrogate (PKH signature for NFT/Receipt owners, validity fence) is
recorded with its rationale (artifact `:75-78`) — sound, since either
surrogate would state rules the source does not have.

## 2. Surface legality (blocking) — clean; A6 confirmed

Every code line of the artifact (non-comment lines `:127,:130,:145,:146,:150-
153,:156`, enumerated via `grep -vn '^/'`) is fixture-form:

- `imports:`PlutusV3`HoloLockerStateV1;` (`:127`) — fixture `:2` shape;
  KRD-03(1)/KRD-14. The datum module is the campaign product-datum-library
  stand-in convention: `grep -rn 'HoloLockerStateV1' src/ test/` → no hits,
  exactly like accepted CU-040's `VaultStateV1` (also no hits) — the module
  contract is described in the header (`:115-125`) and LIMITATIONS `:71`.
- `holoLockerLogic:{[tx;datum] … 0b };` (`:130-146`) — fixture `:3-7` shape;
  the constant-`0b` body is the KRD-17(b) rung, Boolean result as the
  adapter demands; identical posture in accepted precedent (CU-040/CU-042
  w1-r1 ACCEPT, CU-006 w2-r1 ACCEPT).
- `compiledValidator:PlutusV3.spendingValidator[HoloLockerStateV1.State;
  holoLockerLogic];` (`:150-153`) — fixture `:10-13`; the
  `Module.Type` reference form matches accepted CU-040's
  `VaultStateV1.State`.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (`:156`)
  — fixture `:16`; KRD-05. Exactly one entry registered (the spending one);
  no second entry fabricated for the minting half.

No invented syntax (KRD-13), no dossier-only algebra, no glyph/Unicode bytes
anywhere in the file (`LC_ALL=C grep -n "$(printf '[\200-\377]')"` → no
matches), no dot-path reads, no pre-lock layer mixing (KRD-01: no percent
comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no
`validator {}` block), no cross-language leakage, no pseudo-imports beyond
the sanctioned stand-in module convention, no embedded UPLC (A7). W3-specific
minting-route caution: not applicable — the artifact uses no FC04 mint forms
and no v3 pragma; it correctly declines the minting entry per KRD-15(2).
Body comment lines start with whitespace + `/` (KRD-02 slash-after-whitespace
rule), same as accepted CU-040 `:66-89`.

Route behavior is evidence, not a defect (rubric §5): from
`/Users/angerman/Projects/zw3rk/cabol` I ran
`_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.karda`
→ **exit 1**, diagnostic `karda syntax line 1, column 1-line 1, column 1:
unexpected character` — byte-identical to `VERIFICATION.md:35` and to the
locked fixture's own baseline rejection (I re-ran the fixture:
`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ same exit 1, same diagnostic), confirming the rejection is the pre-lock
route rejecting the locked surface itself. **A6 determination: confirmed** —
every locked-surface form the artifact uses is authority-sanctioned (above)
AND the parse failure is reproduced by me and logged in VERIFICATION.md.

## 3. Idiomaticity (quality) — clean

The artifact is structurally the accepted karda template for an all-gapped
validator: A1 provenance block as slash comments (KRD-02), four-part locked
skeleton (KRD-03), lowerCamelCase naming `holoLockerLogic`/
`compiledValidator` (KRD-11, cf. `vaultLogic` CU-040, `editableNftLogic`
CU-016), per-status/per-owner obligation ledger inside the lambda comment
ending in the `0b` atom (KRD-07/KRD-17(b)), mapping paragraphs with source
line citations, "kept as contract, not code" phrasing, and the explicit
net-acceptance sentence (KRD-17 net-relation law satisfied at `:80-85` and
LIMITATIONS `:69`). Purpose token `spending/minting` (`:8`) matches the
same-wave CU-016 karda and accepted W2 CU-006 headers for the identical
dual-purpose shape. Lane id `w3-cu-0050-karda` matches CU-016's
`w3-cu-0016-karda` 4-digit form. The reviewer line's glossed form
(`:12`) is the majority convention — 51 of 82 karda artifacts carry exactly
`/ reviewer: queued (a senior review is pending; you never self-accept)`,
including W1/W2 units that passed review — so it is not a deviation from
accepted precedent. No deviation from any accepted same-language precedent
found.

## 4. Honesty (blocking) — clean

Audited claims and outcomes:

- (a) **The Receipt-leg semantics are stated correctly here, and the
  sibling's contrary claim is wrong.** The unit LIMITATIONS pascard section
  (`:38`, `:41`) asserts the pinned source "appears not to compile as-is"
  because "spend's Receipt arm reads `policy` with no binding in spend's
  scope (:137,:142,:150)". That is incorrect: `expect
  ScriptCredential(policy) = payc` at `hololocker.ak:137` is an Aiken
  pattern match that **binds** `policy` (destructured from the spent
  address's script credential); `:142`/`:150` then use it. The karda
  artifact's contract text (`:107-109`, "the spent address's payment
  credential must be this script's own (ScriptCredential(policy),
  hololocker.ak:135-137)") is the correct reading, corroborated by the
  source's own comment :148-149 ("that's the only way a token can be minted
  from this policy"). The wrong claim lives in the pascard section, not the
  karda section — recorded here as observation O-1 for the controller and
  the pascard cell's own review; no karda-artifact change follows.
- (b) `VERIFICATION.md` karda gate data (exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic) — genuine, reproduced
  byte-identically by me (§2). The lane's "Not run" disclosure
  (LIMITATIONS `:72`) is honest: the lane did not run the gate; the
  controller's recorded data is real.
- (c) Source line citations in the artifact header — all checked against
  the file; accurate (§1 table). Spot re-verifications: :85-198 spend,
  :203-247 mint, :121 redeemer hint, :145 successor name, :181-186 dispatch,
  :228-231 base, :400-411 skip, :420-435 names, :283-286 remainder Locked,
  :324/:357 address equality.
- (d) "Rejects every transaction; accepts nothing the source accepts and
  nothing it rejects" — true for the constant `0b` body under the
  combinator's final `require`.
- (e) LIMITATIONS `:74` lane-uncertainty claims: the datum-module naming
  follows CU-040's `VaultStateV1.State` precedent (verified); the
  no-validity-view reasoning rests on authority semantics I verified
  (effective finite lower bound; infinite bound rejects on access) and on
  the source's Locked branch never reading its lower bound (verified:
  :160-187 touches only `upper_bound`).
- (f) The datum-module paragraph (`:115-125`) makes no constructor-tag
  encoding claims for the sum-typed fields — it defers them to the
  controller-owned module. This avoids the CU-016-r1 F-1 error class
  (inverted Boolean encoding), which I specifically checked for.
- (g) LIMITATIONS karda section exists, names every gap I found
  independently, and states the net acceptance relation (A10 satisfied).
  No overstated fidelity, no fake verification data, no missing limitation.

## 5. License/provenance (blocking) — clean

Artifact header `:1-12` carries unit-id, corpus-row CC-0050, source-repo,
pinned commit `53f8840c25350cbe7509e02e935e801d31ff762e`, source path,
source sha256 (verified §0), license MIT (verified §0.4), purpose
`spending/minting`, base commit (verified an ancestor of HEAD, §0.3), date
2026-09-27, lane `w3-cu-0050-karda`, `reviewer: queued` — correct for a
first-round artifact per the ask and KRD-19(1) (the parenthetical gloss is
the majority convention, §3). `SOURCE.md` karda section matches the header
(artifact path, purpose `spending/minting`). Row identity cross-checked
against `waves/W3-selection.md:90` and the catalogue row (§0.5). A8: MIT —
no GPL/AGPL hygiene issue.

## 6. Parse evidence (blocking) — clean

`VERIFICATION.md` records the mechanical gate for karda: command (`dune exec
karda -- check <artifact>`, executed via the `_build/install/default/bin/karda`
snapshot copy), exit 1, mechanical state `parse-rejected-route-prelock`,
first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected
character`. I reproduced it with the ask's named command at the named scale
(§2 for command and output) — exit and diagnostic byte-identical. The karda
binary was present and ran; no build was needed or attempted.
a6_confirmed: **true** (sanction analysis §2 + reproduced-and-logged failure).

## 7. Precedent verification (cited by the artifact; all confirmed)

- CU-084 × karda (pilot r1): no-export/no-minting-combinator disposition —
  artifact read in full; matches the accepted disposition cited.
- CU-201 × karda (pilot r1): minting-endpoint logic kept as contract —
  artifact read in full.
- CU-040 × karda (W1 r1): **ACCEPT, a6 true**
  (`reviews/w1-r1/CU-040-…-karda/REVIEW.md:3`) — the constant-`0b`
  fail-closed + registered `spendingValidator` + `Module.State` datum-module
  shape this artifact reuses.
- CU-016 × karda (W3 r1): **REVISE** — one unrelated one-line error
  (inverted Boolean encoding in the datum paragraph;
  `reviews/w3-r1/CU-016-…-karda/REVIEW.md:3-19`); its reviewer explicitly
  endorsed the shape CU-050 shares (fail-closed posture, mint-as-contract,
  A6 confirmed). CU-050 does not repeat CU-016's F-1 error class (§4f).

## 8. Non-blocking observations (for the controller; no artifact change required)

- **O-1:** The unit LIMITATIONS pascard section (`:38`, `:41`) claims the
  pinned source does not compile ("`policy` … no binding in spend's scope").
  Wrong — `expect ScriptCredential(policy) = payc` at `hololocker.ak:137`
  binds it. The karda artifact already states the correct semantics; the
  pascard cell's review should correct its own section. The W3 row's
  Historical/superseded flag is unaffected.
- **O-2:** The karda section does not discuss the slots-vs-POSIX unit
  question the cabol (`:21`) and cardalog (`:92` item 3) sections raise for
  the validity bounds. Since the karda artifact references no validity view
  and quotes the source's own slot units verbatim inside contract prose
  ("300000 slots"), nothing is misstated. Presentation-only.
- **O-3:** VERIFICATION.md records the command as `dune exec karda -- check`
  "(executed via _build/install/default/bin/karda, snapshot copy)". I ran the
  installed snapshot binary directly (dune execution is forbidden to me);
  result identical. The as-recorded dune invocation itself was not re-run.
- **O-4:** `SOURCE.md:15` wave-wide "120/120 provenance_ok" is a controller
  claim I cannot verify per-cell; my own verification of this unit's
  artifact, source and licence passed (§0).
- **O-5:** Header `:12` carries the glossed reviewer line; 51/82 karda
  artifacts use it (W1/W2 waves included), 30 use bare `queued` — both are
  established convention. The controller's post-ACCEPT fill should still
  write only the reviewer id per KRD-19(1)/A11-A12.

## 9. Checks run (all executed by me this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the corpus source (§0.1-0.2).
2. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.karda`
   → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
3. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (baseline comparison).
4. `git cat-file -t 2c2700dcc…` → `commit`; `git merge-base --is-ancestor
   2c2700dcc… HEAD` → true.
5. Read in full: corpus source `hololocker.ak` (436 lines), artifact (157
   lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`,
   `REVIEW-RUBRIC.md`, `sections/karda.md`, locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda`, precedent artifacts
   CU-040/CU-016/CU-084/CU-201 `.karda`, and the CU-016 W3-r1 and CU-040
   W1-r1 karda REVIEW.md verdict headers.
6. Spot-checks: Phase 8 authority Karda section + freeze list +
   open-decision list (extracted from `PHASE8-DESIGN-ACTIONS.html:865-1000`
   and `:1255-1290`, sha256 `454ed2ab…f9bf4` verified);
   `…/projected-nft-whirlpool/53f8840c2535/LICENSE:1-2`;
   `waves/W3-selection.md:90`; catalogue row CC-0050 in
   `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl`;
   `grep -rn 'HoloLockerStateV1' src/ test/` → no hits (same for
   `VaultStateV1`); non-ASCII scan of the artifact → no matches;
   `grep -h 'reviewer:' examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda | sort | uniq -c`
   → 51 glossed / 30 bare / 1 variant.

## 10. Not checked / not run

- The translator self-report — not in the repo; deliberately neither
  requested nor reconstructed (bias control, plan §9; ask).
- The other four language artifacts in the unit directory — out of scope
  (this review is the karda cell only); the pascard section of the shared
  LIMITATIONS.md was audited only where it bears on the source's semantics
  (O-1).
- The campaign ledgers under `corpus-idiomatic/cardano-2026-08-29/`
  (campaign.lock.json, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md) — read only for the catalogue row cross-check; never written or
  modified by me. No ledger under `lode/…/corpus-translation-2026-09-17/`
  was touched.
- `dune build` / `make` / any corpus code execution — forbidden; not run.
  The `karda` snapshot binary was already present and used as-is.
- The datum module's eventual product-library spelling — does not exist at
  the base commit (campaign convention); only the artifact's description of
  it was audited.
- The authority's exact internal HTML line numbers cited by the style guide
  (e.g. "authority lines 977-981") — I verified the cited content exists in
  the authority's Karda section, not the line numbers themselves.

## 11. Reviewer identity

Model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction after
the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section
2). Reviewer never the author. Review date 2026-09-27 (review executed
2026-09-28). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
W3 review round 1 (campaign plan T-21).
