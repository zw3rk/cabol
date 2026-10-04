# W7 r1 senior review — CU-082-wingriders-parsing-comparison x cabol

VERDICT: ACCEPT (a6_confirmed = true; route rejects the locked surface, so the
artifact may be recorded accepted-pending-route per plan §8 A6)

- Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution direction (CLAUDE.md); date 2026-09-30 recorded for the
  campaign, session 2026-10-02.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review
  round 1 (campaign plan T-21).
- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.cabol
  (sha256 fe6ccaddfefa79a30226df89c944356bd41e921c7840d08bba6d2f4e3eb635b6 —
  re-verified by me, see checks).
- Corpus source of record: WingRiders/parsing-education @
  017b4c25a9ddf97cc21518fe96fd2b0b5b694a6f, aiken/validators/pool.ak (sha256
  a3e4fc3d8b311f7e2c9b32b34129bdbc9f762e7464425b4caddf3d327a5353dd —
  re-verified by me). Row CC-0082, Apache-2.0, W7 user-ruling promotion.

## Rubric class 1 — Fidelity (blocking): PASS

The source (pool.ak, 239 lines, read in full) is a parameterized spending
validator whose whole body is `validate_pool_evolve`: datum-required decode,
Evolve redeemer destructure, finite-validity extraction, and a request walk
that selects inputs at redeemer-supplied runtime indices, pairs them with
compensation outputs, decodes each request datum and gates on nine conjuncts.
Every leg is accounted for in the artifact or its records:

- Datum-required guard expressed: artifact `.cabol:236-238`
  (`IF SPENDING-DATUM IS OMITTED / REJECT BECAUSE "POOL DATUM IS REQUIRED"`)
  against pool.ak:27-28 (`expect Some(datum_some)` + the PoolDatum downcast).
  The inline-only OPTIONAL decode deviation (hash-witnessed datums reject) is
  recorded in banner (`.cabol:37-41`) and LIMITATIONS.md cabol line 23 — the
  accepted CU-110 shape (CU-110 banner lines 112-115, W4 r1 ACCEPT).
- Redeemer decode expressed structurally: `.cabol:203-206`
  (`REDEEMER USAGE DATA TAG 0` + `REQUEST-INDICES USAGE INTEGER OCCURS
  DYNAMIC`) against pool.ak:29-30 and types.ak:18-20 (Evolve is the sole
  PoolRedeemer constructor → Aiken tag 0; the pinned plutus.json pins the
  redeemer only as raw `$ref Data`, verified by me — see non-blocking
  observation N-3).
- Finite-validity leg expressed: `.cabol:246-247` (`CALL "tx-valid-from"/
  "tx-valid-to"`) against pool.ak:57-58 + utils.ak:135-148. The probes'
  reject-on-infinite-bound behavior is real compiler behavior, verified by me
  in src/cps/transform_v3_helpers.ml:2114-2118 ("on a NegInf / PosInf
  chain-supplied range the underlying [PUnConstrData] navigation will error
  at runtime").
- The walk (pool.ak:60-93, 96-238) fails closed at `.cabol:260`
  (`REJECT BECAUSE "REQUEST WALK NOT EXPRESSIBLE"`) with every leg enumerated
  in the banner (`.cabol:81-154`) and LIMITATIONS.md cabol lines 10-21:
  index selection, output pairing/zip fail-on-short, request-datum decode
  (inline-or-dict), oil/flat-assets accounting, address, deadline, request
  hash, A/B identity, compensation datum, action gate (ExtractTreasury and
  AddStakingRewards sub-legs), duplicate-index and at-least-one guards. I
  checked each enumeration against the source; none is missing and none is
  silenced.
- Policy-bearing literals verified: request_oil_ada + agent_fee_ada =
  4_000_000 request / 2_000_000 compensation (constants.ak:2,5; pool.ak:123,
  134) — recorded, not declared, feeding only inexpressible legs (banner
  `.cabol:97-104`; LIMITATIONS line 13). ada_policy_id-is-the-empty-policy
  claim (banner `.cabol:130-131`) verified at stdlib cardano/assets.ak:19
  (`pub const ada_policy_id = ""`).
- Share-class non-restatement justified and sound: ParsedRequest's only
  consumer is `list.length(parsed_requests) > 0` (pool.ak:92), so the derived
  share name has no acceptance effect — the banner's reasoning
  (`.cabol:140-145`) is correct.
- PoolConfig parameters recorded, not fabricated or relocated (banner
  `.cabol:146-150`; LIMITATIONS line 22) — the CBL-30(3) disclosed alternative,
  consistent with accepted CU-048 (W3 r1 ACCEPT) and CU-110.
- Purpose never swapped: spending throughout; subject selection (pool.ak, not
  the companion request.ak) disclosed at `.cabol:29-31`.
- Net acceptance relation stated as required by CBL-28: "total (reject) on
  every spending invocation — stronger than the source" (banner
  `.cabol:156-162`; LIMITATIONS line 9).

No silent simplification found.

## Rubric class 2 — Surface legality (blocking): PASS

Every construct is sanctioned by the locked fixture, accepted precedent, or
the style guide; no invented syntax; no cross-language leakage:

- Tagged positional LINKAGE (`.cabol:180-197`) mirrors LOCK
  (test/family/locked_fc01/family_vesting_claim.cabol:10-29) field-for-field,
  including the named `03 TIME-RANGE USAGE POSIX-TIME-RANGE` slot
  (LOCK:19, CBL-18) and `*>` inline tails (LOCK:12, CBL-23).
- `02 REDEEMER USAGE DATA TAG 0` with typed children: accepted precedents
  CU-051 (W3 r2 ACCEPT, .cabol:216), CU-063 (W5 r1 ACCEPT, .cabol:171-172),
  CU-085 (W4 r2 ACCEPT), CU-108 (W3 r1 ACCEPT, .cabol:120), CU-230 (W5 r1
  ACCEPT, .cabol:242).
- `USAGE INTEGER OCCURS DYNAMIC` under a tagged group: accepted CU-230
  (.cabol:250-252, the exact spelling).
- `03 SPENDING-DATUM USAGE DATA TAG 0 OPTIONAL` with `PIC X(28) USAGE
  BYTE-STRING` children: accepted CU-110 (.cabol:277-283) — the width
  disclosure there is what this artifact's banner cites; stdlib assets.ak:11
  ("A PolicyId is always 28-byte long") corroborates the 28-byte width for
  ScriptHash/PolicyId fields.
- `IF … IS OMITTED … REJECT … END-IF`: accepted CU-010 (W4 r1 ACCEPT,
  .cabol:280), CU-105 (W2 r1), CU-045 — the early-exit negation of LOCK:47's
  `IS NOT OMITTED` guard.
- `CALL "tx-valid-from" RETURNING …`: FC05:70 canonical builtin spelling
  (CBL-25); WS- S9(18) COMP-5 receivers per CBL-21/CBL-22.
- Total-reject posture with expressed prefix legs: CBL-28(b) (and CBL-28's
  explicit reject-all permission); the identical tail shape — expressible
  CALL legs then a final `REJECT BECAUSE "… NOT VERIFIABLE/NOT EXPRESSIBLE …"`
  with no ACCEPT anywhere — is the accepted CU-063 (W5 r1 ACCEPT) ending,
  verified by me side-by-side. Eight further accepted no-ACCEPT cabol cells
  exist (W1 CU-001/025/026/030/042, W2 CU-033, W5 CU-064, CU-164 r2).
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE, purpose carried in the banner
  (`.cabol:8`) with the TAG 1 declaration — CBL-04's locked-surface rule.
- Route behavior is not the legality test and was not treated as one: the
  reproduced parse failure sits on the locked `USAGE DATA TAG 0` form itself
  (`.cabol:180:36`), the same rejection class LOCK suffers at its own TAG 0
  line (style guide A6 caveat: LOCK → exit 1 `Unknown keyword '0'` at 10:36).
- W7-specific disclosures judged: the license record (Apache-2.0) is
  corroborated inside the pinned tree by aiken/aiken.toml
  (`license = "Apache-2.0"`) and plutus-tx/LICENSE.md (Apache-2.0 text; no
  root LICENSE file — exactly what the sibling lanes disclosed); per the ask I
  judge the disclosure, which is accurate, not the user's settled ruling. The
  multi-validator subject choice (pool.pool, not request) is disclosed at
  `.cabol:29-31`. The cabol/pascard posture divergence (fail-closed here,
  documented fail-open in pascard under PAS-19(c)) is disclosed in both cells
  (`.cabol:75-79`; LIMITATIONS pascard line 32) — a controller reconciliation
  item per the ask, not a per-cell defect.

## Rubric class 3 — Idiomaticity (quality): PASS with three non-blocking notes

N-1 (minor): WS-VALID-FROM / WS-VALID-TO (`.cabol:174-176`) are write-only
receivers — the CALLs at `.cabol:246-247` are used purely for their
fail-on-infinite-bound side effect, and the banner says so
(`.cabol:58-63`). Legal and precedented (FC05:70), but the write-only idiom
is unusual; noted for the record, no correction required.

N-2 (minor): the banner cites CU-128 as a posture/shape precedent
(`.cabol:75, 149`) while CU-128 is a same-wave W7 sibling that has not been
through review (no review-log entry as of this review). Every idiom it is
cited for independently traces to accepted authority (CU-110 for the decode
shapes; CU-063 and CBL-28's own text for the reject posture), so nothing
rests on the unreviewed sibling — but future banners should prefer
already-accepted cells as their named precedents.

N-3 (observation): `tx-valid-to` applies the bound-closure adjustment (strict
upper bound → −1 ms; src/cps/transform_v3_helpers.ml:2104-2112) where the
source helper returns the raw Finite t and ignores the closure flag
(utils.ak:142-147). Zero acceptance effect in this artifact — the receiver is
never consumed and the artifact rejects everything — and the karda cell
recorded the nuance for the controller; the cabol banner does not mention it.
No correction required at this posture; if a future spelling ever consumes
WS-VALID-TO against a deadline, the ±1 ms difference must be disclosed.

## Rubric class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md, LIMITATIONS.md and VERIFICATION.md was
audited against reality; none is overstated and no verification data is
fabricated:

- Provenance hashes: re-verified by me (see checks) — source and artifact
  both match the recorded sha256 values.
- Source line cites: pool.ak:19-37/26/27-30/57-58/60-93/62-71/88-93/96-195/
  111/113/114-135/137/139-146/148-163/165-184/201-220/222-238, utils.ak:15-63/
  80-91/105-108/119-133/135-148/150-171, types.ak:6-15/18-20/23-36,
  constants.ak:2-5, README.md:70 — all checked against the pinned files; all
  accurate (README.md:70 "the upper range limit of the transaction must be
  before the request deadline" corroborates the deadline-leg reading).
- Compiler-behavior claims: "value-of-input-asset N is a compile-time
  literal, transform.ml:2683-2716" — verified at src/cps/transform.ml:2683-2691
  (`OpInteger` required, else InvalidCallUsage); "the probes reject at
  evaluation on an infinite bound" — verified at
  src/cps/transform_v3_helpers.ml:2114-2118.
- LIMITATIONS' candor items hold up: the inline-only datum deviation, the
  opaque-asset-name weaker corner (line 24), the S9(18) width bound (line 26),
  the not-run-by-lane parse statement (line 28, consistent with coverage.jsonl
  recording the controller gate) — all true as stated. The banner's weaker
  decode corner disclosure (`.cabol:44-49`) is accurate (stdlib assets.ak:25-26:
  AssetName is a free-form 0-32 byte ByteArray, so no fixed width exists).
- The controller-assembled SOURCE.md/LIMITATIONS.md claims were credited only
  where I could test them; bias-control law respected (translator self-report
  neither requested nor reconstructed).

## Rubric class 5 — License / provenance (blocking): PASS

- Artifact header (`.cabol:1-12`) carries all required fields: unit id, row
  id, repo, pin, path, source sha256, license, purpose, base commit, date,
  lane, reviewer. Every value matches units.jsonl row CC-0082 and my own
  verification.
- Reviewer token reads `queued` — correct for a first-round artifact (the
  ask's rule: queued-plus-reviewer-id only on artifacts already through an
  earlier round).
- Lane id `w7-cu-0082-cabol` matches coverage.jsonl exactly (CBL-30(2)).
- License disclosure: Apache-2.0 recorded verbatim per the user's 2026-09-30
  W7 ruling, corroborated by the pinned tree (aiken.toml,
  plutus-tx/LICENSE.md); the lane's "did not independently verify upstream
  licensing" statement is honest and I supplied the corroboration myself.

## Rubric class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md records the mechanical gate: command
  `_build/install/default/bin/cabol parse <artifact>`, exit 1, mechanical
  state parse-rejected-route-prelock, first diagnostic
  `error: [CABOL-SYNTAX-ERROR] …CU-082-wingriders-parsing-comparison.cabol:180:36`.
- I reproduced it myself from /Users/angerman/Projects/zw3rk/cabol (command
  below): exit 1, first diagnostic identical, failing on the locked
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the pre-lock route rejecting
  a locked-surface form, which is evidence, not a defect (A6).

## A6 determination

a6_confirmed = TRUE: every locked-surface form the artifact uses is
authority-sanctioned (LOCK, FC set, style rules CBL-04/07/09/18/21/22/23/25,
and the accepted precedents CU-010/033/045/051/063/085/105/108/110/230), and
the parse failure is reproduced and logged above.

## Checks run (all executed in this review session)

1. `shasum -a 256` on the corpus source and the artifact — both match the
   recorded values (a3e4fc3d…5353dd, fe6ccadd…35b6).
2. Read pool.ak in full (239 lines); read lib/types.ak, lib/constants.ak,
   lib/utils.ak, README.md (lines 60-80), aiken/aiken.toml,
   plutus-tx/LICENSE.md (head), stdlib cardano/assets.ak (lines 10-30),
   aiken/plutus.json (validator schemas) from the pinned corpus snapshot.
3. `_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-082-wingriders-parsing-comparison/CU-082-wingriders-parsing-comparison.cabol`
   → exit 1; first diagnostic
   `error: [CABOL-SYNTAX-ERROR] …/CU-082-wingriders-parsing-comparison.cabol:180:36`
   (then `Error: Unknown keyword '0'` on line 180 `01 SCRIPT-CONTEXT USAGE
   DATA TAG 0.`), matching VERIFICATION.md exactly.
4. Read the locked exemplar test/family/locked_fc01/family_vesting_claim.cabol
   and the style guide sections/cabol.md; compared the artifact's LINKAGE
   layout form-by-form.
5. Grepped all campaign .cabol artifacts for `02 REDEEMER`, `USAGE INTEGER`
   + `OCCURS`, `IS OMITTED`, and no-ACCEPT artifacts; verified review
   verdicts for the cited precedent cells in
   corpus-idiomatic/cardano-2026-08-29/review-log.jsonl (CU-005/041 pilot,
   CU-001/025/026/030/042 W1, CU-033 W2, CU-048 W3, CU-051 r2/CU-108 W3,
   CU-010/CU-085 r2/CU-110 W4, CU-063/CU-230/CU-064 W5 — all ACCEPT).
6. Verified coverage.jsonl's CU-082 cabol row (lane, sha256, parse exit,
   diagnostic, state authored-pending-review) against the artifact and
   VERIFICATION.md.
7. Read src/cps/transform.ml:2650-2756 and
   src/cps/transform_v3_helpers.ml:2095-2160 to verify the two compiler
   claims in the banner.

## What I did NOT check

- I did not run the locked-surface route flip, any compiler beyond the
  `parse` gate named by the ask, dune build/make (forbidden by the ask), or
  any on-chain execution; the artifact's runtime decode semantics (exact-width
  PIC X(28) BYTE-STRING enforcement, OPTIONAL/TAG decode arity) remain
  unverified by execution — as the lane itself disclosed and as A6 prescribes
  for pre-lock forms.
- I did not review the pascard/adabasic/karda/cardalog sibling cells of this
  unit (out of scope for this cell's review); the posture-divergence
  reconciliation between cabol (fail-closed) and pascard (documented
  fail-open) is flagged to the controller per the ask.
- I did not adjudicate the underlying W7 license promotion (settled by the
  user on 2026-09-30); I audited only the disclosure, which is corroborated.
- I did not verify the campaign ledger states beyond reading them
  (coverage.jsonl, units.jsonl, review-log.jsonl — read-only).
