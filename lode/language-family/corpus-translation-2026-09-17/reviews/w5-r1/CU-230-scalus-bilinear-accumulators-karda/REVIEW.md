# Senior review (W5 round 1) — CU-230-scalus-bilinear-accumulators × karda

**VERDICT: ACCEPT** — record as **accepted-pending-route** (rubric §5 / plan A6: (a) every
locked-surface form the artifact uses is fixture/Phase-8/style-guide sanctioned; (b) the
pre-lock route rejection is reproduced by this reviewer byte-for-byte and logged in
`VERIFICATION.md`). **a6_confirmed = true.** Zero findings in all six rubric classes;
five non-blocking observations recorded in §7, none meeting a blocking trigger.

The artifact is a comments-only "kept as its contract" rendering: 153 lines of q slash
comments, zero code lines, no entry registered (KRD-17 no-export). That shape is the
accepted CU-086 karda precedent (w1-r1 ACCEPT, a6 true), here re-grounded on a source
whose two functions state no scalar comparison anywhere — I read the pinned source in
full and confirmed the only `==` occurrences are in docstrings; each function's sole
Boolean producer is a `bls12_381_finalVerify` call, so the CU-228/CU-229 kernel idiom
(relocate the surviving scalar comparisons) has no operand to act on. The deviation
from the CU-228/CU-229 twins is recorded and justified in the artifact banner
(artifact lines 108-124) and disclosed again in LIMITATIONS lane uncertainty (1).

## Reviewer identity

- Model: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution after
  the Kimi allowance was exhausted (CLAUDE.md). Reviewer ≠ author (authoring lane
  `w5-cu-0230-karda`; this reviewer is a fresh W5-r1 spawn, campaign plan T-21).
- Date: 2026-09-29. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Bias control: the translator self-report was neither requested nor reconstructed;
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as controller-assembled
  companions, none credited as proof. Every verdict-bearing fact below was established
  by this reviewer against the artifact, the pinned corpus source, the style
  authorities, or a command run this session.

## 1. Hashes and provenance (class 5 — PASS)

- Artifact sha256 `a281264f8f2cf3f5fc2690a96eba834ff5e9db259d143c5004c70389174fa8b8`
  — matches the ask exactly (command: `shasum -a 256 <artifact>`).
- Source of record sha256 `ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8`
  (`.../crypto/accumulator/G1Accumulator.scala`) — matches the corpus row exactly; I
  re-hashed the local file myself and read all 79 lines.
- Dependency hash: the banner cites Poly.scala
  `2714df4822c75e93c17207bcf2f7816f4fd5f3b6c0bdbfc32a1e5a7bcf8404a3` — re-hashed by
  me, matches; read all 72 lines.
- Header block complete and correct (artifact lines 1-12): unit id, corpus row CC-0230,
  repo `scalus3/scalus`, pin `ea3f939bdc3b`, path, source sha256, license Apache-2.0
  (permissive — A8 clean), base commit, date 2026-09-29, lane `w5-cu-0230-karda`,
  reviewer `queued` — correct token for a first-round artifact (KRD-19(1); the
  queued-plus-reviewer form is only for artifacts already through a round). SOURCE.md
  carries the same data and the karda purpose line matches the artifact header
  (`none (library module -- no validator or script purpose in source)`).

## 2. Fidelity (class 1 — PASS)

Every policy-bearing leg of the source is traced in the banner with line citations I
audited one by one against the pinned file:

- verifyMembership (source 35-45): `setup !! 0` (41), `millerLoop(acc, g2)` (42),
  `millerLoop(proof, Poly.getG2Commitment(...))` (43), `finalVerify(lhs, rhs)` (44);
  docstring pairing equation at line 22 — all cited correctly (artifact lines 41-48).
- verifyNonMembership (source 65-78): `setup !! 0` (72), `proof._1/._2` projections
  (73-74), `mulMlResult` product (75), `millerLoop(g1, g2)` (76), `finalVerify` (77);
  equation at 49-50; "the G1 generator point" at 54/67; proof-tuple docstring at 61 —
  all cited correctly (artifact lines 49-56).
- Poly dependency (all verified against Poly.scala at the pinned commit):
  getFinalPoly 26-31 with `List.singleton(BigInt(1))`, `List.Cons(0, acc)`,
  `appended(BigInt(0)).map(_ * term)`, `List.map2(_ + _)`; getG2Commitment 62-71 with
  `bls12_381_G2_scalarMul` (68) and the `G2.zero` fold with `G2_add` (69-70); the
  unconsumed G1 twin 42-51 with `G1.zero` (49) — all accurate, and `G1Accumulator.scala`
  indeed calls only `getG2Commitment` (lines 43, 74).
- The load-bearing negative claim — "This module states no comparison anywhere: each
  function's sole Boolean producer is bls12_381_finalVerify (lines 44, 77)" — is TRUE:
  I read the full source; no `==`, `require`, or if/else appears in code, only in
  docstrings. This is what distinguishes CU-230 from the kernel-rendering CU-228
  (two scalar requires) and CU-229 (four scalar decisions) and grounds the
  nothing-rendered posture.
- Purpose honestly recorded as none (library row); no purpose swap. Net acceptance
  relation stated in the banner (artifact lines 141-153: "neither weaker nor stronger
  as a policy ... accepts nothing and rejects nothing") — true of a no-export,
  comments-only artifact.
- No silent simplification: nothing expressible was dropped — the expressible residue
  is argued empty and the argument holds (see §7 obs 3 for a wording nit on the
  surrogate argument).

## 3. Surface legality (class 2 — PASS)

- The artifact contains zero code lines (verified: `grep -vE '^/|^\s*$'` over the file
  returns nothing). Its only forms are q slash comments, sanctioned by KRD-02 and the
  Phase 8 authority line 1266 ("preserve q slash comments"). No invented syntax, no
  cross-language leakage, no pseudo-imports, no embedded UPLC (A7 vacuously clean).
- Pure ASCII (verified: `LC_ALL=C grep -n '[^ -~]'` exits 1 — no matches).
- Locked layer cited in the header per KRD-01 (artifact lines 14-16).
- Minting-shell/FC04 concern from the wave brief: N/A — no mint forms, no v3 pragma.
- No datum is fabricated and none could be relocated (KRD-19(3) default has no
  constrType record; the source declares no datum type) — the banner says exactly this
  and it matches the source.

## 4. Idiomaticity (class 3 — PASS)

- House structure identical to the accepted CU-086/228/229 family: provenance block →
  overview → row subject → shape of source → mapping → kernel decision → datum
  discussion → net acceptance relation.
- Prose wraps at ~76 columns; the only over-80 lines are the unavoidable provenance
  data lines (source-path 117, source-sha256 81) — the accepted precedents show the
  same pattern (CU-086: 81, CU-228: 107, CU-229: 119, all on path/hash lines).
- Lane id `w5-cu-0230-karda` deviates from the literal KRD-19(2) `wave-<slug>` template
  but matches the campaign-wide convention actually accepted since W1 (CU-086's
  accepted header carries `w1-cu-0086-karda`; same-wave CU-228/229/063 identical) —
  disclosed in LIMITATIONS lane uncertainty (2). Not a finding.
- Reviewer token `queued (a senior review is pending; you never self-accept)` matches
  the same-wave CU-228/229 form. Not a finding.

## 5. Honesty (class 4 — PASS — every testable claim audited)

- Survey claim (artifact lines 83-87): reproduced. Token set
  `bls12|miller|finalVerify|mulMlResult|scalarMul|pairing`, case-insensitive, over the
  campaign tree: exactly **2 raw hits, both CU-063 prose** (CU-063.karda lines 37
  "BLS12-381 field-element public inputs" and 68 "pairing-verification machinery");
  after comment-stripping (`sed 's|/.*||'`) over **all 114** `.karda` files: **zero**
  code occurrences. The banner's "110" reflects the tree at authoring; today's count
  is 114 (concurrent W5 cells landing) — LIMITATIONS already frames the sweep as a
  point-in-time tree census, and the substantive claim holds a fortiori at 114.
- CU-063 crypto-ruling citation (artifact lines 81-83, "CU-063 lines 68-72"): verified
  by reading CU-063.karda lines 68-72 — "no crypto primitive, byte-array literal
  spelling, or library import is sanctioned on the locked surface (KRD-15 list...)".
- Phase 8 citation (artifact lines 131-133, "authority lines 1266-1270"): verified by
  reading PHASE8-DESIGN-ACTIONS.html lines 1266-1270 — the frozen list is exactly
  module / top-level imports: / namespace resolution / constrType / cast /
  spendingValidator / exportValidator, matching KRD-15(2)'s own reading.
- Precedent citations: CU-084 karda (pilot-r1 ACCEPT) and CU-086 karda (w1-r1 ACCEPT,
  a6 true) are review-confirmed; CU-086 is the nothing-rendered precedent and its
  VERIFICATION karda cell is byte-identical in shape to CU-230's. CU-228 karda
  (same repo/commit/crypto tree) is ACCEPT in this same W5-r1 round; CU-229 karda and
  CU-085/087 karda exist with the cited recorded dispositions but have no review
  dossiers yet — the artifact says "recorded", never "accepted", for these. Accurate.
- No overstated fidelity: the artifact repeatedly renders nothing and says so; the
  LIMITATIONS karda section's gaps (no BLS primitives, no positional indexing, no
  tuple/projection, no fold/recursion, no arithmetic beyond sanctioned, no
  registration combinator, no kernel) each check against the style guide's sanctioned
  set (KRD-15) and the source.
- Parse-route claim ("not run (prohibited for this lane); controller verifies") is the
  correct division of labor; the controller's VERIFICATION.md cell is reproduced below.

## 6. Parse evidence (class 6 — PASS — reproduced)

Command run by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/karda check \
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.karda
```

Output: `karda vector: empty` — exit code **1**. This matches VERIFICATION.md's karda
cell verbatim (exit 1, mechanical state parse-rejected-route-prelock, first diagnostic
`karda vector: empty`) and is the identical cell shape the accepted CU-086 recorded
for the identical comments-only shape. Per the wave brief and the style guide's
Verification note, the pre-lock route rejects even the locked fixture itself, so a
nonzero exit here is recorded evidence, not a defect.

**A6 determination: confirmed.** (a) The only forms used are slash comments —
sanctioned by the locked fixture (line 1), KRD-02, and authority line 1266; there are
no other forms to judge. (b) The parse failure is reproduced by this reviewer and
logged in VERIFICATION.md. Record as accepted-pending-route.

## 7. Non-blocking observations (no revise items)

1. **Docstring line-pointer swap** (artifact lines 29-31): the banner cites "(line 15)"
   for the costlier on-chain G2 commitment and "(line 14)" for ceremony-data reuse; in
   the source the costlier-commitment clause is line 14 and the reuse clause is line
   15. Both clauses are present and faithfully paraphrased; only the parenthetical
   pointers are crossed. Cosmetic.
2. **Survey count drift**: 110 (banner, at authoring) vs 114 (today). Disclosed in
   LIMITATIONS as a tree-as-it-exists sweep; substantive results reproduce exactly
   (§5). No action needed; the controller may refresh the number at integration.
3. **Surrogate direction wording** (artifact lines 118-120): calling a hypothetical
   `lhs=rhs` over relocated miller-loop results "a weaker surrogate" is imprecise —
   raw structural equality over Fq12 miller-loop representatives would be a *stronger*
   (and still different) predicate than finalVerify, which compares target-field
   elements after final exponentiation (and a mulMlResult product has no canonical
   single-loop representative at all). The operative claim — "a different and unsound
   predicate", hence forbidden as a surrogate — is correct, and the nothing-rendered
   conclusion does not depend on the direction label. Wording nit only.
4. **LIMITATIONS.md karda section** does not itself state the net-acceptance sentence
   (KRD-17 asks every LIMITATIONS language section for it); the full "neither weaker
   nor stronger" statement is in the artifact banner (lines 141-153). The same shape
   in same-wave ACCEPTed CU-228, and LIMITATIONS.md is controller-owned — flagged to
   the controller, not a revise item for an artifact lane.
5. **Precedent provenance mix** (context, not a defect): of the cited library-row
   precedents, CU-084/CU-086 are review-confirmed ACCEPT, CU-228 is ACCEPT this round,
   and CU-085/087/CU-229 are recorded-but-not-yet-reviewed. The banner's wording
   ("recorded") stays on the honest side of that line throughout.

## 8. Checks run this session

1. `shasum -a 256` on the artifact, G1Accumulator.scala, Poly.scala (§1) — all match.
2. Full read of G1Accumulator.scala (79 lines) and Poly.scala (72 lines); every
   line citation in the banner audited (§2).
3. Survey reproduction: `find . -name '*.karda' | wc -l` → 114; case-insensitive grep
   of the token set → 2 hits, both CU-063; comment-stripped grep over all 114 → zero
   (§5).
4. `sed -n '1260,1275p' PHASE8-DESIGN-ACTIONS.html` — frozen extension list verified
   at lines 1266-1270 (§5).
5. `karda check` gate reproduced from the repo root — `karda vector: empty`, exit 1
   (§6).
6. Hygiene: non-ASCII grep (clean), non-comment-line grep (zero), width survey of
   artifact + 4 precedents (§3, §4).
7. Precedent verdicts read from review dossiers: pilot-r1 (CU-084, CU-201 karda
   ACCEPT), w1-r1 (CU-086 karda ACCEPT), w5-r1 (CU-063, CU-228 karda ACCEPT); CU-085,
   CU-087, CU-229 karda — no dossiers exist yet. CU-086/084/228/229/063 karda
   artifacts read for shape and disposition claims.

## 9. What I did NOT check

- SOURCE.md's campaign-level "(70/70 provenance_ok)" and the `w5-gate.jsonl` cell
  record: no gate log is present under the campaign tree's waves/ directory; I could
  not corroborate those controller-side records. My verdict does not rest on them.
- `review-log.jsonl` / `coverage.jsonl` / `units.jsonl`: not present as readable files
  where expected; precedent acceptance was established from per-review dossiers
  instead (§8.7).
- Per-file acceptance status of all 114 survey artifacts: not needed — the
  comment-stripped zero-code-occurrence result covers every file regardless of status.
- No dune/make was run (prohibited by the brief); the gate used the existing
  `_build/install/default/bin/karda` binary exactly as the brief directed.
- The W5 selection record (`waves/W5-selection.md`, T-19) — not material to any of the
  six classes.
