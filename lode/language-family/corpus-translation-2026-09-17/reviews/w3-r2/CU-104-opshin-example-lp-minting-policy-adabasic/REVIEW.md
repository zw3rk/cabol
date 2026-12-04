# Senior review — W3 round 2 (FINAL) — CU-104-opshin-example-lp-minting-policy × adabasic

- **Verdict: ACCEPT** (accepted-pending-route: a6_confirmed is true and the
  pre-lock route rejects — the controller records the accepted status per the
  verdict law). Zero findings in all six rubric classes. The single round-1
  finding (F-1) is corrected exactly; the revision introduced no new defects.
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (§2) and the parse failure was reproduced by this
  reviewer on the current bytes and matches the logged diagnostic (§6).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md). Date 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 2 (campaign plan
  T-21/L-5; this is the second and final revise round). Reviewer is not the
  author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.abas`
  (56 lines; sha256 `cd5b6bc6b697684c995954e85ca615663c2a58fe9a6341dac807fe7da533401a`
  verified this session — see SHA256SUMS and §Checks).
- **Source of record:** OpShin/opshin @ `870817746fec…`,
  `examples/smart_contracts/lp_minting_policy.py` (32 lines; read in full;
  sha256 `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d`
  verified this session).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authority: `…/sections/adabasic.md` (ABA-01…ABA-24), locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas` (read in full; sha256
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches
  the style guide §evidence-tier-1 pin), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.
- Round-1 dossier (context only; scored afresh here):
  `…/reviews/w3-r1/CU-104-opshin-example-lp-minting-policy-adabasic/REVIEW.md`.

## Round-1 corrections — verification on the current bytes

Byte provenance established first (git read-only): the pre-revise blob at
commit `fca30f675` hashes to `b85cd5c59dde23fa95d0dc3c4d8a0912f24fc95ebcc9edf00e6e35b0befa3cc1`
(`git show fca30f675:<artifact> | shasum -a 256`) — exactly the hash the
round-1 reviewer recorded — and the working tree is clean for the unit
directory (`git status --porcelain` empty), so the reviewed bytes are the
committed bytes.

1. **Correction 1 (.abas existential → strict scan reading): applied-exactly.**
   `git diff fca30f675 b91113cfa — <artifact>` contains exactly one hunk: the
   five-line existential passage ("that some transaction input's resolved
   value holds exactly one token … so each LP token … is backed by spending
   the pool UTxO …") is replaced by eight lines giving the strict reading —
   "has_nft checks value[pool_nft_cs][minted_lp_name] == 1; a missing value
   entry raises (opshin compiles dict indexing to a KeyError trace error —
   opshin/compiler.py:1083-1106 at the pinned commit), so the scan demands the
   entry on every input probed before the first exact-one match: the pool NFT
   must be carried from the first scanned input (inputs after the ==1 match
   are never probed)" (.abas:27-33). The round-1 prescription offered this
   text as an example ("e.g.:"); the applied text is substantively that text.
   The "burns included" clause was kept as required (.abas:25). I re-verified
   the semantic claim itself against the pinned compiler's bytes (§1 below).
2. **Correction 2 (LIMITATIONS.md adabasic §): applied-exactly.** The same
   commit's LIMITATIONS.md diff shows: (a) the inverted sentence deleted and
   replaced — "OpShin Values index like nested defaultdicts (missing
   symbol/token reads empty/0 instead of raising), so … has_nft cannot
   KeyError" is gone, replaced by "dict indexing raises rather than defaulting
   (opshin compiles dict[key] to a KeyError trace error at the pinned commit,
   opshin/compiler.py:1083-1106), so has_nft errors on a missing entry and the
   input scan is order-strict…" (LIMITATIONS.md:45); (b) "minted_names …
   covers burn entries — burn entries are negative-quantity map entries, so
   keys() enumerates them" kept (:45); (c) the scan-order/KeyError strictness
   entry added as its own bullet mirroring the cabol section's line 13
   (LIMITATIONS.md:40).
3. **Correction 3 ("nothing else changes"): applied-exactly.** The artifact
   diff between the two commits is the single correction-1 hunk and nothing
   else. (LIMITATIONS.md additionally changed in its karda section — the
   sibling karda cell's own round-1 corrections, controller-applied in the
   same commit; out of scope for this cell, noted for provenance only.)

## Afresh six-class scoring

### 1. Fidelity — PASS

Every policy-bearing element of the source (read in full, 32 lines) is
traceable in the artifact record or recorded as a gap, with no inversion
remaining:

- `== 1` literal and per-input probe (src:5-8,14-16): artifact comment
  .abas:26-27; LIMITATIONS.md:39 (input/value gap: "no tx-input resolution,
  no resolved.value[cs][tn] lookup, no quantity == 1 comparison").
- Scan-order/KeyError strictness (the round-1 defect): now recorded in BOTH
  the artifact comment (.abas:27-33) and LIMITATIONS.md:40 — and I verified
  the claim against the pinned compiler myself this session (corpus,
  read-only): `opshin/compiler.py` `visit_Subscript`'s `DictType` arm
  (read at lines 1080-1110) lowers `dict[key]` to
  `plt.FindList(self.visit(node.value), OLambda(["x"], plt.EqualsData(OVar("key"), plt.FstPair(OVar("x")))), plt.TraceError("KeyError"))`
  — a missing key yields `TraceError("KeyError")`, i.e. the script errors;
  therefore the first probed input lacking the entry errors the validator,
  and inputs after the `==1` match are never probed (early `return True` at
  src:16). The corrected text is accurate.
- Burns included in `keys()` (src:29-30 over negative-quantity mint entries):
  .abas:24-25, LIMITATIONS.md:45 — accurate under the ledger Value map model.
- `isinstance(purpose, Minting)` / `assert False, "Invalid purpose"` branch
  (src:24-27): .abas:21-23, LIMITATIONS.md:42.
- `own_symbol = purpose.policy_id` projection (src:25): .abas:22-24,
  LIMITATIONS.md:37.
- Minted-name enumeration and both loops (src:29-31, 14-17): LIMITATIONS.md:37-38
  (mint-access gap, iteration gap).
- Redeemer/parameter cast `pool_nft_cs_raw: Anything → PolicyId` (src:20-21):
  .abas:20-21, LIMITATIONS.md:36 with the ABA-24(3) no-relocation reasoning
  (:41).
- Net acceptance relation (ABA-22): LIMITATIONS.md:35 — "strictly stronger
  (fail-closed) against a source that conditionally accepts NFT-backed LP
  mints and burns"; the artifact's own net-relation sentence (.abas:50-53)
  uses the one-directional "accepts a mint **only if** every token name … is
  backed by an input holding exactly one pool NFT of that name", which is
  true under the strict reading (acceptance implies a backing input was
  found). Reject-all accepts nothing, which is a subset of every reading of
  the source's accept set — the strictly-stronger claim holds regardless of
  the empty-mint corner.
- Purpose not swapped: source purpose `minting` recorded in the header
  (.abas:8) and body (.abas:21-22, 35-38); the `SPENDING CONTEXT` boundary is
  the only sanctioned purpose (ABA-20 row 1; the Phase 8 authority's locked
  FC01 text, extracted this session, contains `SPENDING CONTEXT Ctx` and no
  other purpose form), the disposition is the accepted CU-201 pattern
  (CU-201-nft-mint.abas read in full this session: same shape, same
  disclosure), and the artifact states it "must not be deployed as a spending
  validator in its place" (.abas:38-39).

No silent simplification: the single rendered statement is the fail-closed
`REJECT`, and every inexpressible leg is recorded.

Labeling adjudication (re-derived independently this session, not credited
from round 1): calling `pool_nft_cs_raw` "the redeemer" (.abas:20-21,
LIMITATIONS.md:36) is the as-written direct-compile reading of the 2-arg
opshin minting signature — `compiler.py:wrap_validator_double_function`
(read at :224-260) applies the validator to `(a0, a1)` with `a1` checked as
script-context, i.e. a0 is the runtime redeemer; the alternative "applied
parameter" reading (the cardalog section's, grounded in
`parameterized.py:10` + `builder.py:147-165 apply_parameter` currying) is
the build-time mode of the same signature. No rendered form depends on the
label — the redeemer binding is itself a recorded gap — so this is a
cross-lane labeling nuance, not a finding (same disposition as round 1).

### 2. Surface legality — PASS

Every form in the artifact is sanctioned, re-confirmed against the
authorities directly:

- Apostrophe comments — LD-A3 action text extracted from the Phase 8 HTML
  this session: "It uses CONTRACT, TARGET, USES, TYPE, VALIDATOR, SPENDING
  CONTEXT, DIM, REQUIRE, structured IF, SELECT CASE, ACCEPT, and REJECT.
  Apostrophe and REM introduce comments."; fixture line 9; ABA-02/ABA-18.
- `CONTRACT FamilyOpshinLpMinting` PascalCase `Family<Unit><Phrase>`
  (fixture line 1; ABA-01/ABA-17; cf. CU-112 `FamilyOpshinVesting`, read this
  session).
- `TARGET PlutusV3` undotted locked spelling (fixture line 2; ABA-03 — the
  dotted spelling is the listed DON'T).
- No `USES` — optional in the ABA-01 skeleton; the source declares no datum
  schema; CU-201 likewise has none.
- `VALIDATOR MintLp` + indented `SPENDING CONTEXT Ctx` + `END VALIDATOR`
  (fixture lines 5-6, 14; ABA-04).
- `REJECT "…"` quoted-message form — LD-A4 supplemental example extracted
  this session (`REJECT "refund is unavailable"`); ABA-06; CU-201:43
  precedent.
- Four-space indent, one statement per line, trailing `END CONTRACT`
  (fixture; ABA-18). Byte hygiene verified: 0 tabs, 0 CR, 0 non-ASCII bytes,
  trailing newline present (`xxd` tail), max line length 81 (the fixed-shape
  source-sha256 provenance line; no adabasic line-length law).
- No invented syntax, no pre-lock forms (no dotted TARGET, no
  `MINTING CONTEXT`, no `WITH`/`MATCH`, no loops, no `CONST`, no invented
  context fields — ABA-08/ABA-13/ABA-19/ABA-20), no cross-language leakage.
- No minting teaching forms (`Context.Tx.MintsExactlyOne` /
  `Context.Tx.AuthoritySpent`) — correctly absent: the adabasic locked
  surface sanctions no minting route at all (ABA-20 row 1), so the canonical
  minting-shell sanction does not reach this language.

Route behavior adjudicated per the ask's rule: the route rejects
(`ABAS-E2101` at `TARGET PlutusV3`, 14:1) because it demands the pre-lock
dotted spelling; the locked fixture fails identically at its own line 2
(reproduced this session — §6), so the rejection is the pre-lock route
register, evidence not a defect.

### 3. Idiomaticity — PASS

Naming (`FamilyOpshinLpMinting`, `MintLp`, `Ctx`), layout, and the
owed-policy comment block match the accepted precedent family (CU-201 read
in full this session; CU-112 header). The REJECT message idiom mirrors
CU-201:43 ("one-shot nft mint policy cannot be verified on this surface" ↔
"lp mint policy cannot be verified on this surface"). Single quoted REJECT
for the single whole-policy inexpressible leg is the ABA-22(b) posture with
the CU-201/CU-017 precedent shape. Header spacing (no blank line before
`CONTRACT`, .abas:12-13) follows CU-112 (verified this session: CU-112's
`CONTRACT` line directly follows `' reviewer: queued`) and ABA-02's
"immediately before CONTRACT"; the CU-201 blank-line variant is the other
reviewed precedent, and the choice is recorded in LIMITATIONS.md:45 — not a
finding under the campaign's precedent-deviation-with-recorded-justification
law. Lane id `w3-cu-0104-adabasic` matches the uniform W3 convention
(surveyed this session: all 24 W3 `.abas` cells use `w3-cu-NNNN-adabasic`;
non-W3 cells use `w2-cu-*`/`pilot-*` shapes).

### 4. Honesty — PASS

Every testable claim in the unit record audited this session:

- Provenance: both sha256 values re-verified independently (§Checks); header
  fields match SOURCE.md; base commit matches the ask; license MIT confirmed
  by reading the pinned repo's LICENSE.txt ("Copyright (c) 2022 Niels
  Mündler" + MIT grant).
- Header `purpose: minting` matches SOURCE.md:32.
- Every ABA/LD/FAM citation in the adabasic LIMITATIONS section checked
  against the style guide and Phase 8 text: ABA-20 row 1 (only
  `SPENDING CONTEXT` sanctioned), ABA-13 (no loops), ABA-08 (no invented Ctx
  fields), ABA-20 (value/payment predicates pre-lock only), ABA-24(3)
  (parameter relocation default; no datum here so no relocation, reasoned at
  :41), ABA-22 (posture + net-relation sentence) — all accurately cited.
- The previously-false defaultdict/"cannot KeyError" sentence is gone; its
  replacement ("dict indexing raises rather than defaulting…") is true per
  the compiler bytes (§1).
- The artifact's own claims — "accepts nothing" (.abas:50), "fail-closed"
  (.abas:53, LIMITATIONS.md:35), "no mint-value or transaction-input access…"
  (.abas:39-48) — are all true of the rendered bytes (one REJECT statement,
  nothing else).
- LIMITATIONS.md:45's self-description ("The artifact comment says 'present
  in the mint... burns included' and describes the exact-one probe under that
  strict scan") — verified against .abas:24-33.
- VERIFICATION.md data reproduced exactly by me (§6), including its honest
  "re-gated post w3-r1-revise 2026-09-28" annotation on the adabasic entry —
  the re-gate is real (I reproduced the same exit and diagnostic on the
  current bytes).

No overstated fidelity claim, no missing limitation of the rendered surface,
no fabricated verification data.

### 5. License/provenance — PASS

Header (.abas:1-12) carries all required fields: unit-id, corpus-row CC-0104
(matches SOURCE.md:3 and the ask), source-repo OpShin/opshin, source-commit
`870817746fecf13ac7d0bdea99ff3f35702c38ae`, source-path, source-sha256
(verified), license MIT (verified against the pinned LICENSE.txt),
base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c36f`… full value
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches the ask), date
2026-09-27, lane `w3-cu-0104-adabasic`. `reviewer: queued` is correct for an
unaccepted artifact at this round (filled only by the controller after
ACCEPT — ABA-24(1); the ask confirms queued-plus-prose is correct here).
MIT hygiene: no GPL/AGPL involvement.

### 6. Parse evidence — PASS (reproduced on the current bytes)

VERIFICATION.md:23-28 records command/exit/mechanical-state/diagnostic for
adabasic, with the re-gate annotation. This reviewer ran, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
→ exit=1
```

identical to the logged line (VERIFICATION.md:28) and to the ask's expected
first diagnostic. Line 14 is `TARGET PlutusV3`. Baseline control reproduced:
the same route rejects the locked fixture identically
(`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET
requires a dotted target name`, exit 1). A6 determination: every
locked-surface form is authority-sanctioned (§2) AND the parse failure is
reproduced and logged → **a6_confirmed = true**; per the verdict law the
artifact is recorded **accepted-pending-route**.

## Checks run (this session)

1. `shasum -a 256` artifact → `cd5b6bc6b697684c995954e85ca615663c2a58fe9a6341dac807fe7da533401a` (matches ask).
2. `shasum -a 256` corpus source `…/OpShin/opshin/870817746fec/examples/smart_contracts/lp_minting_policy.py` → `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d` (matches ask).
3. Read source in full (32 lines), artifact in full (56 lines), SOURCE.md / LIMITATIONS.md / VERIFICATION.md in full.
4. `git show fca30f675:<artifact> | shasum -a 256` → `b85cd5c59dde23fa95d0dc3c4d8a0912f24fc95ebcc9edf00e6e35b0befa3cc1` (round-1 bytes confirmed); `git diff fca30f675 b91113cfa — <artifact>` → single correction hunk only; `git status --porcelain — <unit dir>` → clean.
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `ABAS-E2101` at 14:1 (matches VERIFICATION.md:28 and the ask).
6. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `ABAS-E2101` at 2:1 (route baseline).
7. Read rubric, style guide `sections/adabasic.md` (full, incl. v1.1 ABA-21…ABA-24), locked fixture (full; sha256 `964b9604…` matches the guide's pin), and extracted LD-A3/LD-A4/FAM-2/locked-FC01 action text from `PHASE8-DESIGN-ACTIONS.html` (Python tag-strip over the HTML).
8. Read precedents: CU-201 `.abas` (full), CU-112 `.abas` (header).
9. Lane-id survey: `grep -h "lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` → 24× `w3-cu-NNNN-adabasic`, others `w2-cu-*`/`pilot-*`; artifact's line is `' lane: w3-cu-0104-adabasic`.
10. Corpus adjudication (read-only): `opshin/compiler.py:1080-1110` (DictType subscript arm → `FindList` + `TraceError("KeyError")`) and `:224-260` (`wrap_validator_double_function` minting arity); `opshin/builder.py:147-165` (`apply_parameter`) and `:430-495` (blueprint load); `examples/smart_contracts/parameterized.py` (full); `opshin/LICENSE.txt` (MIT).
11. Artifact byte hygiene: 0 tabs, 0 CR, 0 non-ASCII (`LC_ALL=C grep -c '[^ -~]'`), trailing newline (`xxd` tail), 56 lines, max line length 81.

No dune build or make was run (forbidden by the ask; the parse binary existed
and ran). No corpus code executed. The only files written are REVIEW.md and
SHA256SUMS in this dossier.

## What I did NOT check

- The four sibling-language artifacts and their LIMITATIONS sections (out of
  scope for this cell); the cabol/pascard/karda/cardalog sections were read
  only as context. The karda-section edits riding in the same revise commit
  belong to the karda cell's round-1 corrections and were not audited here.
- SOURCE.md's process claims ("provenance verified by lane", "120/120
  provenance_ok") as lane activities — not independently verifiable; the
  underlying provenance facts (hashes, pin, license) were re-verified
  directly instead.
- Any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — never touched, per hard law.
- Semantic execution of the source or artifact (corpus-execution law); the
  opshin semantics findings are from reading the pinned compiler, not
  running it.
- The FC00-FC07 example files directly (their content is quoted and
  classified as pre-lock vs locked inside the style guide, which I read in
  full; the artifact uses no form whose sanction rests on those files).
