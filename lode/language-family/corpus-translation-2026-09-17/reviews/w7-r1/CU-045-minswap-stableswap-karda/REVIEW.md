# W7 r1 senior review — CU-045-minswap-stableswap x karda

**Verdict: ACCEPT** (accepted-pending-route posture: a6_confirmed = true and the
base-commit route rejects the locked-surface forms).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), date 2026-09-30, W7 round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.karda`
  (sha256 `77e6102699d453dac0307f0011e19dd0baa1f78958b64faf679e2473b1271b4e`, verified this session).
- **Source of record:** `validators/pool_validator.ak` @ minswap/minswap-stableswap
  `0f093d57f158572437f7fb02b967672508867a19` (sha256
  `3ca2f971829a569cf4a938fb8ea999433083ba910cbfd957d1c1979a127715dc`, verified this
  session; read in full, 1199 lines).
- **Bias control:** the translator self-report was neither requested nor reconstructed;
  SOURCE.md/LIMITATIONS.md claims were audited against reality and credited only where
  independently verified below.

## Six rubric classes

### 1. Fidelity (blocking) — PASS (one non-blocking note, F-1)

- **Purpose preserved (A9):** source narrows to spending at `pool_validator.ak:27`
  (`expect Spend(pool_ref) = purpose`); the artifact states spending at the
  combinator call site (`.karda:269`, LD-K3) — single-purpose source, purpose fixed
  at the call site, never swapped.
- **Every arm recorded:** ApplyPool (`:63-256`), WithdrawAdminFee (`:259-352`),
  UpdateAmpOrStakeCredential (`:355-452`) are itemized leg-by-leg in the artifact
  header (`.karda:87-159`) and LIMITATIONS.md karda section (lines 70-83): pool-output
  fetch `:95-102`, single pool input `:107-116`, datum decode `:118-135`, NFT quantity
  `:142-143/:312-313/:414-415`, check_pool_value `:1171-1189`, amp/order_hash
  continuity `:148-149`, batcher fetch `:151-154`, order-input filter `:166-178`,
  index reordering `:184-189`, user outputs `:190-197`, uniqueness/length `:199-209`,
  balance walks `:210-225`, mint reconciliation `:241-255`, dict.size `:310/:412`,
  whole-datum equality `:317`, fee difference `:324-329`, fee-to output `:330-340`,
  admin asset `:341-348/:442-448`, no-mint `:350/:450`, update arm fields
  `:420-422/:441`, apply_orders walk `:454-616` with all five OrderStep ranges
  (`:517-534/:535-551/:552-563/:564-580/:581-598` and their calculate/validate
  function ranges), receiver coupling `:500-514`, minimum-acceptance comparisons
  `:735/:765-770/:913/:985/:1127`, positivity guards `:511/:512/:518/:536/:911/:984/:1114`,
  ada/change-LP couplings `:786/:1007/:1008`, output-length checks `:802/:1028-1037`,
  license fence `:151-165` + `:1163-1167` + `:1191-1198`. All verified against the
  source read in full.
- **Comparison directions preserved:** `licenseWindow` spells `deadline>=validityUpper`
  and `deadline<=validityLowerPlusMaxRange` (`.karda:184-185`) matching source
  `:163-164` exactly; `orderMinMet` uses `>=` matching `:735/:913/:985/:1127` and
  `compare_list_with`'s `actual >= expt` at `:765-770`; `aboveFloor` spells strict
  `<` (⇔ source's strict `>` family); equalities in `fieldUnchanged`/`exactQuantity`.
- **Sibling-file citation anchors verified** against the pinned checkout:
  `types.ak` OrderStep/PoolDatum/PoolRedeemer/PoolParams (field names and order exact,
  read this session), `pool_utils.ak` get_d:29 / get_d_mem:40 / get_y:61 / get_y_d:108,
  `utils.ak` bytearray_to_int:36 / compare_list_with:171 / list_at_index:214 /
  compare_list_length:301 / is_list_unique:357 / must_find_script_datum:382.
- **Net relation verified true:** the exported policy is the literal `0b`
  (`.karda:258-264`), so the artifact rejects every spend — a strict subset of the
  source's accepting set ("strictly stronger... never weaker", LIMITATIONS.md:72,
  is accurate); "covers the source's whole on-chain surface" (`.karda:280-283`) is
  true because the source's own `:27` expect already rejects every non-spending
  purpose and the repo's other validators (`lp_minting_policy.ak`,
  `order_validator.ak`, confirmed present in `validators/`) are outside the pinned
  source-path.
- **F-1 (non-blocking completeness note):** source leg `:319`
  (`value_balances_out == pool_in_balances`, WAF post-withdrawal value/datum
  consistency) is not itemized per-leg in the karda header paragraph or the karda
  LIMITATIONS section, unlike its neighbours (`:317`, `:324-329`, `:330-340`). It
  falls inside the arm's cited range ("WITHDRAWADMINFEE (lines 259-352)",
  `.karda:136`) and inside the recorded "Value views unspellable … equality cores
  carried by exactQuantity as relocated scalars only" gap class
  (LIMITATIONS.md:75); the cardalog section of the same LIMITATIONS.md does itemize
  `:319` (line 101). No acceptance consequence (policy rejects all). Controller may
  append the line for per-language consistency; not revise-round material.

### 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned; each checked against the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` (sha256 verified =
`ad279f33…b6153`), the Phase 8 authority, and the style guide:

- slash comments only (KRD-02; no percent comments anywhere — grep verified);
- `imports:`PlutusV3`PoolDatumV1;` = fixture:2 form (KRD-03(1));
- named q lambdas `{[p;…] … };` with binding chains, scalar `&`, trailing-name
  value (`.karda:183-187` etc.) — identical kernel shape to ACCEPTED CU-088
  (`CU-088-linked-list.karda:186-193`, ACCEPT W4 round 2 FINAL), scalar `&`
  additionally attested in ACCEPTED CU-228 (`:122`) and CU-060 (`:160`, both
  ACCEPT W5 round 1);
- comparisons `>= <= < =` and Boolean atoms (KRD-15 sanctioned list);
- bare-`0b` fail-closed policy (KRD-17(b); ACCEPTED CU-033 `:47-49` is exactly this
  shape, ACCEPT W2 round 1);
- `spendingValidator[PoolDatumV1.PoolDatum; poolLogic]` and
  `exportValidator[`compiledValidator;compiledValidator]` = fixture:10-16 forms
  (KRD-03(3)(4), KRD-05).
- No invented syntax, no pre-lock vocabulary (`plutus: v3`, `on Tag:`, dot paths),
  no identity literals fabricated (KRD-12 respected — the ten PoolParams fields
  remain named parameters, gap recorded per KRD-19(3)'s exception clause:
  relocation into the per-spend mutable datum would change the trust model; no
  placeholder hash embedded, no unresolved parameter symbol).
- Kernel records alongside an exported entry: both ingredients independently
  accepted (kernel records: CU-085/087/088 W4, CU-162/229 W5; bare-0b exported
  entry: CU-033 W2); entry selection is name-blind (KRD-05), so extra top-level
  bindings cannot affect the entry's meaning. Confirmed legal.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical family shape: four-part fixture skeleton present, kernel
records with line-anchored provenance comments mirroring accepted CU-088,
lowerCamelCase naming (KRD-11), A1 block as slash comments (KRD-02). The
LIMITATIONS discloses the two convention choices honestly (scalar `&` chains;
kernel-records + exported-entry composition) — the scalar-`&` disclosure cites only
same-wave artifacts but is conservative rather than overstated (see F-2). No
non-idiomatic-but-legal construct requiring a rewrite.

### 4. Honesty (blocking) — PASS

Every testable claim audited:

- Net-relation claims verified true (see class 1).
- VERIFICATION.md karda data (exit 1, state parse-rejected-route-prelock, first
  diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`)
  matches my independent reproduction exactly.
- `.karda:284-288` "the locked fixture itself fails the campaign-base check route"
  — reproduced this session (fixture exits 1 with the identical diagnostic).
- KRD-16 non-applicability claim (`.karda:81-85`) is correct: the license fence is
  the validator's own two-sided comparison over its own token-name deadline decode,
  not a vodka `valid_after`/opshin `contains` helper.
- Datum-module stand-in (PoolDatumV1) and its List<Int>/ValidatorHash field types
  exceeding the fixture's attested constrType types are disclosed as gaps
  (LIMITATIONS.md:82), consistent with the campaign datum-module convention.
- No overstated fidelity anywhere: the artifact repeatedly states what it does NOT
  express and that it "must not be deployed in the source's place" (LIMITATIONS.md:72).

### 5. License/provenance (blocking) — PASS

Header `.karda:1-12` carries all required fields: unit-id, corpus-row CC-0045,
repo, pinned commit, source-path, source-sha256 (verified by me), license
`GPL-3.0-only` recorded verbatim per the W7 user-ruling promotion (disclosure in
LIMITATIONS.md:85; the pinned tree's own conflict — LICENSE.md GPL-3 vs
aiken.toml:3 `license = "Apache-2.0"` — is recorded as found in the unit's
LIMITATIONS.md:107/109 and verified by me this session; the underlying license
question was settled by the user on 2026-09-30), purpose spending, base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches campaign pin), date 2026-09-30,
lane `w7-cu-0045-karda` (unit-based format, consistent with CU-033's accepted
`w2-cu-033-karda`), reviewer `queued` — correct for a first-round artifact per
KRD-19(1).

### 6. Parse evidence (blocking) — PASS

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit: 1
```

Control run — the locked fixture fails identically on the same route:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
fixture exit: 1
```

The rejection is therefore the pre-lock route rejecting locked-surface forms
(line 1 of the artifact is a slash comment, the same locked form the fixture's
line 1 uses) — evidence, not a defect. VERIFICATION.md:35-40 logs exactly this.

## A6 determination

**a6_confirmed = true.** (a) every locked-surface form the artifact uses is
authority-sanctioned (class 2 audit above); (b) the parse failure is reproduced
and logged (class 6 above). The artifact is ACCEPT with the
accepted-pending-route posture; the controller verifies the route at the
integration gate.

## Findings

- **F-1 (non-blocking, fidelity record-completeness note):** `:319` not itemized
  per-leg in the karda records (evidence in class 1). Controller may append; no
  revise round required.
- **F-2 (non-blocking, conservative disclosure):** LIMITATIONS.md:85 cites only
  same-wave artifacts (CU-043/CU-115/CU-165 — all W7 pending) for the scalar-`&`
  kernel convention; accepted precedents also attest it (CU-088:192-244 W4-r2
  FINAL, CU-228:122, CU-060:160 W5-r1). The claim understates its own precedent
  basis — no action needed.
- **F-3 (non-blocking, wording):** "contract parameters … consumed by the kernels"
  (LIMITATIONS.md:71) is loose — the kernels consume derived operands (e.g.
  `validityLowerPlusMaxRange` arrives pre-summed); the artifact header states the
  precise version (`.karda:83-85`). No action.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact → `77e61026…b4e` (matches ask).
2. `shasum -a 256` on the corpus source → `3ca2f971…15dc` (matches expected pin).
3. Read `pool_validator.ak` in full (1199 lines) from the pinned checkout.
4. `_build/install/default/bin/karda check <artifact>` from the repo root → exit 1,
   diagnostic above.
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic.
6. `shasum -a 256` on the fixture → matches the style-guide pin.
7. Read the rubric, karda style guide, fixture, and Phase 8 authority lines
   185-195, 870-1000, 1260-1290 (all citations in the artifact verified).
8. Read `types.ak:20-70`, `pool_utils.ak:29-128` (anchors), `utils.ak` cited lines
   from the pinned checkout.
9. Surveyed all 63 `.karda` corpus artifacts for lambda composition and cross-checked
   review states in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only):
   kernel-record and bare-0b precedents are ACCEPTED in W2/W4/W5; CU-043/CU-115/
   CU-165 karda are same-wave (queued W7 r1), correctly not credited as accepted.
10. Verified pinned-tree license facts: `LICENSE.md` = GPL-3 Version 3;
    `aiken.toml:3` = `license = "Apache-2.0"`; `validators/` sibling files present.

## What I did NOT check

- No `dune build`/`make` (forbidden by the ask); the existing
  `_build/install/default/bin/karda` binary was used as directed.
- The controller's "5/5 provenance_ok" lane-process claim (SOURCE.md:16) — a
  process fact not testable from the repo; the underlying provenance data itself
  was hash-verified by me.
- The unit's non-karda artifacts (cabol/pascard/adabasic/cardalog) — out of scope
  for this per-artifact review; unit-level posture reconciliation across languages
  belongs to the controller per the W7 review instruction.
- Sibling W7 review dossiers (CU-045 adabasic/cardalog/pascard) were deliberately
  not read, to keep this verdict independent.
- Exact end-line boundaries of `get_y`/`get_y_d` function bodies (start anchors at
  pool_utils.ak:61/:108 verified; the cited end lines fall inside the functions).
