# Senior review — W7 round 1 — CU-043-sundaeswap-v3-contracts × cardalog

**VERDICT: ACCEPT** — record as **`accepted-pending-route`** (A6; a6_confirmed = true).

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted.
- Date of review: 2026-09-30 (review session); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.clog`
  (300 lines; sha256 `12d5d6abbad66ec2d7aea4a6bed3c3a4ec49f62ca18701d1947a544fc54d3db5`,
  recomputed this session — matches the ask's pin and `SHA256SUMS`).
- Corpus source: `repositories/SundaeSwap-finance/sundae-contracts/be33466b7dbe/validators/pool.ak`
  read IN FULL this session (871 lines); sha256 recomputed
  `ceaa909e96d85b99084cf123a42a966cc6a9ce38b01f836e51f7ab7088cc8d5a` — matches the pin.

## Parse-evidence reproduction (A5/A6) — reproduced

Command run from `/Users/angerman/Projects/zw3rk/cabol` (the ask's exact command,
existing binary; no builds were run):

```
_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.clog
→ cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts/CU-043-sundaeswap-v3-contracts.clog:268:42-268:42: invalid character '['
→ EXIT=1
```

This matches VERIFICATION.md's cardalog section exactly (exit 1, mechanical state
`parse-rejected-route-prelock`; the recorded diagnostic `…:268:42-268:42: in` is a
prefix-truncation of the full message `…:268:42-268:42: invalid character '['` —
same location, same error class). The failure is at the `[pool/1]` export list of
the locked `module/2` directive (artifact line 268) — the identical pre-lock
rejection class the locked fixture itself receives
(style guide: HARNESS.md baseline 2026-09-22, fixture fails
`1:33-1:33: invalid character '['`). This is route evidence, not a defect.

## Six scored classes

### 1. Fidelity (blocking) — no findings

The artifact is a whole-policy CLG-17(b) reject-all rendering: skeleton + two
PoolRedeemer tag facts (`pool_scoop_tag(0). manage_tag(1).`, artifact:286-287) +
no clause for `pool/1`. Every policy-bearing element of the source was traced:

- Tag ids follow the source's declared constructor order, verified directly in
  the pinned tree: `lib/types/pool.ak:37` `pub type PoolRedeemer { PoolScoop {…},
  Manage }` → PoolScoop = Constr 0, Manage = Constr 1 ✓ (Aiken indexes in
  declaration order). PoolMintRedeemer (:64) MintLP/CreatePool/BurnPool = 0/1/2 ✓
  and ManageRedeemer (:91) WithdrawFees/UpdatePoolFees = 0/1 ✓, both recorded
  header-only — consistent with the cited CU-047 practice.
- Every header line-cite I audited against `pool.ak` held: docstring "core / base
  'pooled AMM'" (:25); dual-purpose pool validator (:51-561) parameterized
  (:52-53); spend (:55-335) with `expect Some(datum)` (:61); PoolScoop (:96-304);
  find_pool_output first-output + inline datum (:110 over :563-573 — `list.head`,
  `InlineDatum`); payment-credential equality (:117-118); settings from FIRST
  reference input by policy+NFT (`find_settings_datum` :88-89 over
  `lib/types/settings.ak:88-101` — `builtin.head_list(reference_inputs)`, policy-id
  and NFT checks verified); count_orders (:132 over `lib/shared.ak:144-159`, base
  case `-exact_non_order_script_inputs` with the constant at `shared.ak:130`
  verified verbatim); ceiling-division amortized fee (:137-140);
  pool_input_to_state (:148-161 over `lib/calculation/process.ak:25` — `pub fn` at
  line 25 verified); the order-count equality (:221); protocol fee checked twice
  (:230-231 and :291-292 — literally repeated in the source); minted LP check
  (:236-237 over :577-599); scooper index gate in BOTH lists (:243-255);
  market-open gate (:261); has_expected_pool_value (:269-282 over :603-681);
  circulating_lp (:288) and unchanged-fields conjunction (:295-303); Manage
  redeemers-map fold (:305-333 with :314-315, :322 over `lib/shared.ak:65-83`);
  mint (:337-556) with CreatePool (:343-517), the blake2b_256/#-byte/drop-4
  identifier (:386-391), CIP-68 prefixes — verified verbatim in
  `lib/shared.ak:217-241`: `#"000643b0"` (100/ref), `#"000de140"` (222/nft),
  `#"0014df10"` (333/lp); is_sqrt (:430-432 over `shared.ak:162-164`, body
  `x * x <= self && (x+1)*(x+1) > self` verified); MintLP (:533-546); BurnPool
  (:547-554); `else(_) { fail }` (:558-560); companion manage validator
  (:703-871) with WithdrawFees (:723-815) and UpdatePoolFees (:817-869) sub-legs
  all as described.
- No silent simplification: nothing was rendered beyond the tag facts, and each
  gapped construct is recorded BOTH in the header (items 1–14, artifact:109-177)
  AND in the cardalog section of LIMITATIONS.md (lines 92-108). Each recorded gap
  is real on the locked surface: the attested relation set is
  `tx_signer/2`/`tx_validity_start/2` (CLG-06/CLG-07); reference inputs, output
  datums, addresses/credentials, mint field, withdrawals, positional indexing,
  value algebra and arithmetic construction are all absent from the fixture and
  the CLG-15 gap table — I checked each against the style guide and the locked
  fixture `test/family/locked_fc01/family_vesting_claim.clog`.
- Purpose never swapped: header `purpose: spending+minting` (artifact:8),
  the dual record preserved; the mint endpoint is unrenderable because no
  minting purpose constructor exists — I reproduced the load-bearing sweep
  myself (below). The subject selection (pool validator rendered; companion
  `manage` not rendered) is disclosed at artifact:100-107 with the one-export and
  no-withdraw-constructor grounds, and per the ask's W7 note the cross-language
  posture divergence (cabol chose the minting subject; pascard/adabasic/karda
  spending) is a controller reconciliation item, each individually disclosed in
  SOURCE.md — not a per-cell defect.

### 2. Surface legality (blocking) — no findings

- Directive skeleton matches the locked fixture order (fixture:1-7): `module/2`
  → `use_module(cardano_plutus_v3)` → `use_module(pool_datum_v1)` →
  `plutus(v3)` → `export_validator(pool/1)` (artifact:268-273).
  `traversal_bound/2` correctly omitted: no clause enumerates (LD-D2 —
  "duplicate, unused" bounds are located errors, verified present in the Phase 8
  authority); the omission is disclosed (artifact:231-233, LIMITATIONS:107).
- LD-D3 `predicate/argument/determinism` directives (artifact:279-284) are
  authority-sanctioned supplemental forms (Phase 8 authority contains exactly
  these directive forms; CLG-12), and the `integer, in` / `semidet` spelling for
  tag facts is character-identical to the accepted campaign convention
  (CU-017 .clog:36-44 pilot; CU-047 .clog:101-107 w2-r2 ACCEPT;
  CU-110 .clog:138-146 w4-r1 ACCEPT).
- The whole-policy clauseless reject-all with tag ladder is a sanctioned CLG-17
  posture ("reject-all as the entry relation with a tag-fact ladder and no
  satisfying clause"), with the accepted CU-110 whole-policy instance
  (`CU-110…clog:125-153`, w4-r1 ACCEPT, a6_confirmed) as direct shape precedent.
- No invented syntax: the code section (268-300) contains only directives, two
  ground facts and `%` comments — no cut, if-then-else, disjunction, negation,
  recursion, aggregates, accessors, foreign markers or cross-language leakage
  (CLG-01/CLG-08/CLG-11/CLG-15 all clean). Module name
  `cu043_sundaeswap_v3_contracts` follows the accepted unit-snake convention
  (cu017_…, cu047_…, cu110_…). The unused datum-module import follows accepted
  precedent (CU-025, w1-r1 ACCEPT: `payment_splitter_datum_v1` imported, zero
  head uses; CU-061, w1-r2 ACCEPT: datum import + would-be head spelled in a
  comment, artifact:127 — the exact CU-043 pattern, artifact:293-295).
- Parse route rejection is at the locked `module/2` form itself — the same form
  the locked fixture uses — so per A6 and the ask's surface-baseline caveat this
  is evidence, not a defect. No old-register forms were used to appease the route.

### 3. Idiomaticity (quality) — no findings requiring correction

The artifact reads like the accepted CU-110/CU-061/CU-047 models: provenance
block first (CLG-01), locked skeleton (CLG-02), tag-fact ladder with LD-D3
declarations in the campaign spelling (CLG-08/CLG-12/CLG-14 naming), the posture
and net-relation reasoning spelled out (CLG-17). Two notes recorded for the
record, neither a deviation from accepted precedent:

- Banner length: 266 header lines (code starts :267) vs CU-110's 123 (:124) —
  the campaign's longest, but this is the campaign's largest source (871-line
  dual-purpose validator + companion + four sibling modules) and every audited
  claim in it held; no CLG rule caps banner length.
- The header's "22-argument recursive order engine" (artifact:34-35): the call
  site `process_orders(…)` passes 26 arguments (pool.ak:173-217, of which 4 are
  literal `0` accumulator seeds — 22 non-seed), and the function takes 27
  parameters including the continuation (`lib/calculation/process.ak:331+`,
  verified). The count is defensible only under the non-seed reading;
  commentary-level imprecision about a construct recorded as gapped — no policy
  impact, no correction demanded.

### 4. Honesty (blocking) — no findings

Every testable claim in SOURCE.md / LIMITATIONS.md / the header that I could
check, held:

- Source sha256 recomputed ✓ (both files). Sibling line-cites ✓ (all above).
- Sweep claim reproduced: across ALL 154 campaign `.clog` files today,
  code-position occurrences: `spending_script(` = 218;
  `minting_script(`/`rewarding_script(`/`certifying_script(`/`voting_script(`/`proposing_script(`/`withdraw_script(`
  = **0 each** (grep excluding `%` comment lines). The lane's "199 / 141
  artifacts" is a mid-W7 session snapshot (today: 154 files = 127 pre-W7 + 27
  W7; pre-W7 code-position count is 189) — consistent, not overstated; the
  load-bearing zero-count reproduces exactly.
- The external CLG-16 grounding verified independently: fetched
  `aiken-lang/stdlib` tag `v2` (annotated tag → commit `33376da0c274…`),
  `lib/aiken/interval.ak:389-399`: `is_entirely_after` body is
  `Finite(low) → if is_inclusive { point < low } else { point <= low }; _ → False`
  — exactly the header's "closed bound -> point < low, open bound ->
  point <= low, non-finite -> False". Given `tx_validity_start/2` closed-bound
  normalization with open → t+1 (CLG-16/LD-D1, style guide), both arms reduce to
  `From > MarketOpen`; the CU-041 accepted spelling (:92-93, verified present)
  is the right model. LIMITATIONS honestly discloses the fetch was from the v2
  head and not byte-pinned to the aiken.lock etag (aiken.lock:38 etag verified
  present; I could not byte-verify the etag content hash from a raw-file fetch
  either — the disclosure stands as honest).
- `aiken.toml:3` declares Apache-2.0 while the row pins `unknown` — disclosed in
  the header (artifact:257-260) and LIMITATIONS (:109); `.corpus-provenance.json:9`
  `license_files: []` verified; the pinned tree indeed contains no `lib/sundae/`
  module (`ls lib/` = calculation, shared.ak, tests, types; `find` shows only
  importers) — exactly as recorded.
- Posture judgment the lane explicitly posed to the reviewer (LIMITATIONS:109):
  I rule the reject-all rung (b) CORRECT here. CLG-17(b) applies because the
  expressible subset (datum head + tag + time gate alone) would accept scoop
  executions with no fee accounting, no authorized scooper and no value/LP
  check — precisely the reserve-draining transitions the source's other
  conjuncts exist to veto — and no expressible conjunction is sufficient for
  PoolScoop. This is the accepted CU-047 ruling (w2-r2 ACCEPT) applied at
  whole-policy scale, with CU-110 (w4-r1 ACCEPT) as the accepted instance.
  The net-relation sentence required by CLG-17 is present and correct
  (LIMITATIONS:92: strictly stronger; not deployable in the source's place).
- VERIFICATION.md's mechanical-state law and the cardalog gate record match my
  reproduction exactly.

### 5. License/provenance (blocking) — no findings

Header carries all required fields, verified against the ask and the corpus row:
unit id (CC-0043/CU-043), repo, pin `be33466b…`, path, source sha256 (recomputed
✓), license `unknown` (verbatim per the row — the W7 user-ruling promotion;
judged as disclosure per the ask, the user having settled the question
2026-09-30), base commit, date 2026-09-30, lane `w7-cu-0043-cardalog` (matches
the W7 lane-id convention — `w7-cu-0128-cardalog`, `w7-cu-0165-cardalog`).
Reviewer field reads `queued` — CORRECT for a first-round artifact (the
queued-plus-reviewer-id form is only for artifacts already through an earlier
round). SOURCE.md mirrors the same data and the per-language subject/purpose
disclosures.

### 6. Parse evidence (blocking) — no findings

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic; I reproduced the gate
myself with the ask's exact command from the repo root and got exit 1 with the
matching diagnostic (full message `…:268:42-268:42: invalid character '['`;
recorded line is its truncation). The state-law preamble is present
(VERIFICATION.md:5-7).

## A6 determination

`a6_confirmed = true`: (a) every locked-surface form the artifact uses —
`module/2` with export list, `use_module/1` (schema + datum stand-in),
`plutus(v3)`, `export_validator/1`, LD-D3 `predicate/argument/determinism`
directives in the accepted campaign spelling, ground integer tag facts, `%`
comments — is sanctioned by the locked fixture, the Phase 8 authority
(LD-D1–LD-D4 all verified present) and the style guide (CLG-01/02/08/12/14),
with accepted precedents CU-017/CU-025/CU-041/CU-047/CU-061/CU-085/CU-110; and
(b) the parse failure is reproduced and logged. Per the verdict law, the artifact
may be recorded **accepted-pending-route**.

## Checks run (this session)

1. `shasum -a 256` on the artifact and the pinned `pool.ak` (both match).
2. Full reads: artifact (300 l.), pool.ak (871 l.), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog`.
3. Parse gate: `_build/install/default/bin/cardalog check <artifact>` from the
   repo root — exit 1, `CLOG-LC2-E-PARSE … :268:42-268:42: invalid character '['`.
4. Sibling verification in the pinned tree (read-only): `lib/types/pool.ak`
   (type line numbers + constructor order + 8-field PoolDatum),
   `lib/types/settings.ak` (:11, :88-101, 12 fields), `lib/shared.ak`
   (:17/:21/:65/:130/:144-159/:162-164/:217-241 CIP-68 prefixes/:309),
   `lib/calculation/process.ak` (:25, process_orders signature :331+),
   `aiken.lock` (nl: :4-7, :19-23, :38), `aiken.toml:3`,
   `.corpus-provenance.json:9`, `ls lib/` + find for `sundae/multisig` absence.
5. Sweep reproduction over all 154 campaign `.clog` files (code-position counts;
   six non-spending purpose constructors all 0; W7 vs pre-W7 split).
6. External fetch: `aiken-lang/stdlib` tag v2 → commit `33376da0…`,
   `lib/aiken/interval.ak:389-399` (is_entirely_after body matches the claim).
7. Precedent verification: CU-017 (pilot), CU-025 (w1-r1 ACCEPT), CU-041
   (:92-93 spelling; accepted), CU-047 (w2-r2 ACCEPT), CU-061 (w1-r2 ACCEPT),
   CU-085 (w4-r1 ACCEPT), CU-110 (w4-r1 ACCEPT) — artifacts, LIMITATIONS and
   review-dossier verdict lines; Phase 8 authority greps for LD-D1/LD-D2/LD-D3
   forms/LD-D4.

## What I did NOT check

- No dune/make builds (ask forbids); the cardalog binary was used as found —
  it existed and ran.
- The translator self-report was neither requested nor reconstructed (plan §9);
  SOURCE.md/LIMITATIONS.md claims were audited as claims, credited nothing.
- The aiken.lock etag content hash (`d79382d2…`) was not recomputed against the
  fetched stdlib (a raw-file fetch cannot byte-verify an archive etag); the
  LIMITATIONS already discloses the non-byte-pinned fetch, and the v2 semantics
  were verified independently.
- The lane's exact "199 occurrences / 141 artifacts" snapshot could not be
  re-attested as a number (session-time state); the load-bearing zero-counts
  and today's counts (218/154; 189/127 pre-W7) reproduce and are consistent.
- Cross-language unit reconciliation (cabol's minting-subject choice vs the
  other four languages' spending choice) is the controller's item per the ask,
  not scored here; each per-cell disclosure was verified honest.
- The cabol/pascard/adabasic/karda cells of this unit are outside this review.
