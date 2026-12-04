# Senior review — W3 round 1 — CU-213-cardano-masterpiece x cabol

**Verdict: REVISE** (three blocking class-1 fidelity findings, one class-1/4
finding, class-3 findings with rewrite suggestions; no fabricated evidence —
REVISE, not REJECT)

**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (verified against LOCK, the grammar productions, the
base-commit CALL registry and FUNCTION table, and accepted-artifact
precedents), and the parse failure is reproduced and logged below. The
findings are content findings (fidelity/honesty of the translation), not
surface-legality findings.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md,
  packet section 2).
- Date: 2026-09-27 (review executed 2026-09-28).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- W3 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.cabol`
  (sha256 `0bdf84cba5172e617701246ed2acb498eeaa8396db2772b429d820c9575103fb` — re-hashed by me, matches the ask).
- Source of record: `repositories/HarmonicLabs/the-cardano-masterpiece/9b10fa17dd0f/src/masterpiece.pebble`
  (sha256 `c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c` — re-hashed by me, matches the ask).
  I also read `src/lib/ipfs.pebble`, `src/lib/rect.pebble`, `offchain/contracts.ts`,
  `website/app/lib/chain.ts`, and `website/app/lib/masterpieceRoot.ts` from the
  pinned repo tree (read-only; never executed).

---

## The six scored classes

### 1. Fidelity (blocking) — FINDINGS F1, F2, F3, F4

**F1 (blocking) — The spend-redeemer tag mapping (commit=0, edit=1, hatch=2)
is contradicted by the pinned repo's own offchain ABI: edit and hatch
redeemers are Constr 0.**

- Artifact: `CU-213-cardano-masterpiece.cabol:380-381` (`WHEN CONSTR 0
  (WS-COMMIT-REFS)` — correct), `:551` (`WHEN CONSTR 1 (WS-RECTS)` — wrong),
  `:748` (`WHEN CONSTR 2 ()` — wrong); banner `:41-48` and `:351-352` record
  the same mapping; LIMITATIONS.md (cabol, "Lane uncertainties") records the
  numbering as inferred from "Pebble declaration order".
- Evidence (pinned repo, three agreeing copies):
  - `offchain/contracts.ts:212-219` — comment states the encoding law
    verbatim: "mint methods dispatch by declaration order; spend methods per
    state (single method per state => Constr 0 [ args ])", then
    `mpCommit = new DataConstr(0, [...])`, `mpEdit = new DataConstr(0,
    [new DataList(rects.map(rectData))])`, `mpHatch = new DataConstr(0, [])`.
  - `website/app/lib/chain.ts:194-195` — `mpEdit = new DataConstr(0, [...])`.
  - `website/app/lib/masterpieceRoot.ts:127` — `mpCommit = DataConstr(0, ...)`.
  - Datum tags ARE correct (RootNft=0 `rootDatum` Constr 0; LeafNode=1
    `leafDatum` Constr 1 `contracts.ts:201`; Nursery=2 `nurseryDatum` Constr 2
    `contracts.ts:205`) — the error is only the inner redeemer dispatch.
- Consequence: a legitimate edit tx (redeemer Constr 0 [rects]) falls into the
  commit arm and is rejected (`:400-403` "COMMIT REDEEMER ON NON-ROOT
  STATE"); same for hatch. The edit/hatch arms only fire on redeemer shapes
  no honest builder produces. Edit and hatch are total-reject in effect for a
  wire-mapping reason that is nowhere recorded as a posture choice — the
  LIMITATIONS net-relation sentence does not declare edit/hatch total.
- Exact correction: all three spend redeemers are Constr 0. Dispatch on the
  state tag (WS-STATE-TAG is already read and checked in every arm at
  `:398-403`, `:568-573`, `:759-764`): keep one `WHEN CONSTR 0 (…)` inner arm
  (or drop the inner EVALUATE) and branch per arm on WS-STATE-TAG == 0 / 1 /
  2; update banner `:41-48`, `:351-352`, and the LIMITATIONS cabol
  uncertainties entry to cite `offchain/contracts.ts:212-219` (the same
  evidence the unit's cardalog section already cites).

**F2 (blocking) — The commit arm validates the SPENT datum, not the
continuing output; the WS-NEW-* names and "The new root fields" comment
mislabel, and the continuing root output's datum is entirely unconstrained.**

- `WS-STATE-PAYLOAD` is bound at `:374-375` from `STATE-DATUM`
  (`:354-366`), which sits under `SPENDING-INFO … TAG 1` — i.e. it is the
  Maybe Datum of the SPENT input (same structure as LOCK:33-40).
- The commit arm then reads `WS-NEW-MD`/`WS-NEW-VER`/`WS-NEW-EXTRA` from
  `WS-STATE-PAYLOAD` at `:404-417` under the comment "The new root fields",
  and runs the 84-CID walk, the whole-image CID check, and the metadata pins
  on them (`:418-550`). No `read-output-*` call exists in the commit arm
  (census only, `:392-397`).
- The source runs every one of these checks on the CONTINUING output's datum
  (`masterpiece.pebble:189-248`: rootOuts[0] → newMd/newVer/newExt; per-position
  sync `:204-235`; `newExt.rawCid == wholeImageCidOf(newExt.leafsCids)`
  `:237-238`; `newVer == 1` `:244`; metadata pins `:245-248`). Net effect in
  the artifact: a commit may spend a self-consistent root and emit ANY datum
  on the single counted output — including garbage that bricks all later
  commits.
- Recording audit: the banner's metadata-pins paragraph (`:172-180`) claims
  the pins are implemented and "equal on all source-valid histories" — as
  placed (spent datum) the pins do not constrain the continuing output at
  all, so the claim is misleading. LIMITATIONS (cabol, line 11) records the
  leaf-sync legs as dropped but never states that the continuing output's
  datum is unchecked; the net-relation sentence's phrase "commit's leaf-sync
  truth chain" does not cover the version/CID/metadata placement.
- Expressibility: `read-output-datum-field-data` is registered at the
  campaign base commit (`src/cps/transform.ml` at 2c2700dcc, registry line
  3585; current tree `src/cps/transform.ml:3626`) — the same probe family the
  artifact already uses in the edit/hatch arms — so the faithful placement
  (read the continuing root's fields 0/1/2 and re-site the walk, CID check,
  and pins there) is expressible.
- Exact correction: in the commit arm, bind the continuing root's datum via
  `CALL "read-output-datum-field-data" USING WS-OWN-HASH 0` (metadata),
  `read-output-datum-field-int … 1` (version), `read-output-datum-field-data
  … 2` (extra) + `data-constr-field-*`, and run `:411-550` against those; or,
  if the spent-datum posture is deliberately kept, rename `WS-NEW-*` →
  `WS-OLD-*`, fix the `:404` comment, and record explicitly in LIMITATIONS
  that every commit-side datum check binds the spent datum and the continuing
  output's datum is unconstrained.

**F3 (blocking) — The state-token custody legs were dropped under a false
"no probe" claim: `sum-{input,output}-value-at-script` exist at the campaign
base commit and are established campaign idioms.**

- LIMITATIONS (cabol, line 10): "per-asset amounts at a script address are
  unreadable"; banner `:119-128` calls this the artifact's "deepest
  weakening".
- Fact: at base commit 2c2700dcc, `src/cps/transform.ml` registers
  `("sum-input-value-at-script", …)` (line 3574) and
  `("sum-output-value-at-script", …)` (line 3582) — verified via
  `git show 2c2700dcc…:src/cps/transform.ml`. Their helper docs
  (`src/cps/transform_v3_helpers.ml:1779+`, `:4046+`) state they fold the
  (policy, name) asset amount across ALL inputs / outputs at the script
  address — exactly what source lines 186/191-193 (commit root marker),
  274/278-282 (edit leaf marker), 356/365-368/373/383 (hatch marker
  conservation) need.
- Campaign precedent: accepted artifacts CU-007, CU-008, CU-011, CU-013,
  CU-023, CU-024, CU-040, CU-050, CU-131 all use these probes (e.g.
  `CU-131-littercoin.cabol:333,339,387`).
- The empty leaf-marker name is spellable: `05 WS-… PIC X(1) VALUE x"".`
  (`CU-007…cabol:127-132` precedent) matching source `LEAF_NFT_NAME = #`.
- Therefore the custody legs (source 186, 191, 274, 278-282, 356, 365-368,
  373, 383) were expressible in whole (root checks with the
  `(100)masterpiece` name literal `x"000643b06d61737465727069656365"`) or in
  conservation form (hatch: `sum-output == remaining` restates 1 +
  (remaining−1)); dropping them under a factually wrong expressibility
  premise is a class-1 break whose limitations justification fails the audit.
- Exact correction: add the two token-name constants to WS-CONSTS, add
  `sum-input/output-value-at-script` custody and conservation checks to the
  three arms, and rewrite the LIMITATIONS entry (keep the genuinely missing
  piece — the reference-input value probe for source 218 — which IS absent
  from the registry).

**F4 (class 1/4, repairable) — The base32 "not expressible" claim is
overstated; the image-CONTENT leg was expressible.**

- LIMITATIONS (cabol, line 13) / banner `:151-158`: "the RFC4648 base32
  encoder is not expressible without the CBL-25 encoder family".
- The needed primitives are all sanctioned: `INDEX-BYTES`
  (`src/cps/transform_expr.ml:1175-1176`; grammar §6 catalogue line 209
  area), `MOD-INTEGER`/`QUOTIENT-INTEGER`/`REMAINDER-INTEGER` (grammar §6
  line 210), `REPLICATE-BYTE` (`transform_expr.ml:1203`), `APPEND-BYTES`,
  bounded `PERFORM`. The CID is a fixed 36 bytes → 58 output chars via the
  fixed formulas of `lib/ipfs.pebble:96-117`; the artifact even declares the
  alphabet (`WS-B32-ALPHA :238-239`) — and then never uses it.
- Exact correction: either implement the URI-body comparison (unrolled
  base32 of the bound 36-byte CID compared against the metadata image value
  — the artifact's own 84-iteration dag-pb unrolling shows the tedium bar is
  met), or reword the LIMITATIONS claim from "not expressible" to "not
  implemented; recorded as a policy gap" — the current wording asserts a
  false capability fact about the surface.

### 2. Surface legality (blocking) — clean

Every construct is sanctioned; none invented:

- Locked tagged LINKAGE `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` etc. —
  LOCK:10-37 shape; the parse rejection at `:333:36` is exactly the LOCK
  rejection class (style guide A6 caveat; LOCK rejects `Unknown keyword '0'`
  at 10:36).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER` — FC05:68-88 /
  CBL-15; empty bind list `WHEN CONSTR 2 ()` is grammar-legal
  (`src/parser/parser.mly:1639-1641`: `separated_list(COMMA_DELIM,
  constr_bind)` — zero binds allowed).
- Nested `EVALUATE MATCHING REDEEMER` inside a WHEN arm — arms take
  `nonempty_list(statement)` (`parser.mly:1641`), EVALUATE is a statement.
- CALL spellings all in the base-commit registry (`git show 2c2700dcc…:
  src/cps/transform.ml`): `count-tx-inputs-at-script` (3573),
  `count-tx-outputs-at-script` (3575), `data-constr-tag/-field-int/-field-bytes/
  -field-data`, `read-input/output-datum-field-int/-bytes/-data`;
  `src/cps/transform.ml:3640-3643` in the current tree; the family is
  documented in AGENTS.md and used across accepted artifacts.
- FUNCTION spellings all accepted: `SHA-256` (`transform_expr.ml:1113-1114`),
  `APPEND-BYTES`/`SLICE-BYTES`/`LENGTH-BYTES` (`:1139-1150`),
  `INDEX-BYTES` (`:1175-1176`), `REPLICATE-BYTE` (`:1203-1204`),
  `SERIALISE-DATA`/`HEAD-LIST`/`TAIL-LIST`/`UN-B-DATA` (grammar §6 lines
  209-216). `MOVE FUNCTION …` — FC05:70 and CU-086:197 precedent.
- `USAGE DATA MAP-OF BYTESTRING TO DATA` (`:286`) and `PERFORM VARYING
  WS-MD-KEY, WS-MD-VAL IN WS-NEW-MD` (`:494-495`) — map_of_clause
  (`parser.mly:463`), two-var VARYING-IN (`parser.mly:1694`); CU-084:67/98,
  CU-051:211, CU-137:196 precedents. NOTE (novelty, non-blocking): CU-213 is
  the first corpus artifact to declare a WORKING-STORAGE MAP-OF bound from a
  CALL return rather than a LINKAGE positional field — grammar-sanctioned
  and composed of sanctioned pieces, but unexercised by any prior artifact
  or route; flagged so the wave-integration gate knows it has no precedent
  coverage.
- No `SCRIPT-PURPOSE.` on the locked tagged LINKAGE — CBL-04 ✓ (purpose
  stated in banner `:8`); no imports, no embedded UPLC, no host-language
  paths (CBL-12/CBL-24) ✓; column discipline (col-7 `*` comments, Area A/B)
  ✓; distinct REJECT reasons, `ACCEPT.` last (CBL-07) ✓.

### 3. Idiomaticity (quality) — FINDINGS F5, F6 (with rewrite suggestions)

- **F5** — `WS-B32-ALPHA` (`:238-239`) is declared but never used (dead
  declaration; the base32 leg it foreshadows is the recorded gap). Remove it
  or put it to work per F4.
- **F6** — The entire 460-line procedure lives in ONE paragraph
  (`VALIDATE-MASTERPIECE.` `:369`). The sibling convention for multi-arm
  validators is one verb-noun paragraph per arm with `PERFORM` dispatch —
  CU-131 (accepted W3, comparable scale) uses `VALIDATE-LITTERCOIN.` /
  `VALIDATE-ADD-ADA.` / `VALIDATE-MINT-LC.` / `VALIDATE-BURN-LC.`
  (`CU-131…cabol:279,303,360,421`), matching FC03's `PERFORM
  CHECK-THRESHOLD.` pattern (CBL-06/CBL-16). Rewrite suggestion:
  `VALIDATE-COMMIT.` / `VALIDATE-EDIT.` / `VALIDATE-HATCH.` paragraphs
  performed from a small dispatcher after the state-tag/redeemer dispatch.
- Non-findings verified as idiomatic: WS- prefixing (CBL-21), PIC
  conventions (`PIC X(28)` hash, `PIC X(32)` digests, `S9(18) COMP-5`
  counters — CBL-22), disclosed-placeholder `VALUE SPACES` spelling
  (CBL-30(3), CU-084 precedent), numbered banner documentation of datum
  shapes (FC05:6-32 precedent; the 199-line banner is long but within the
  campaign's long-banner practice and every factual claim I tested in it
  held, except the items in F1-F4).

### 4. Honesty (blocking) — findings folded into F1-F4; no fabrication

- Every VERIFICATION.md datum is genuine: I reproduced the parse myself
  (below). The recorded diagnostic is the exact 200-char-truncated prefix of
  the actual first diagnostic line.
- The "Lane uncertainties" paragraph honestly flags the tag inference as an
  inference and the serialise-emptiness probe as reasoned-not-executed —
  good practice; but the tag inference is contradicted by the pinned repo's
  own ABI (F1), and two expressibility claims are false (F3, F4). The
  artifact's own self-description overstates what the surface cannot do;
  under the rubric these are class-1 breaks with failed limitations
  justifications rather than fabricated evidence, so the verdict is REVISE,
  not REJECT.
- Minor: the helper line citations in LIMITATIONS ("read_input_datum_field_lookup
  2421, count_outputs_at_script_lookup 2891") are each ~30 lines low against
  the current tree (`src/cps/transform_v3_helpers.ml:2451`, `:2921`) — the
  functions exist with those names; the offset is consistent with citation
  against a slightly different tree state. Non-blocking.

### 5. License/provenance (blocking) — clean

- Header (`:1-12`) carries every A1 field: unit-id, corpus-row CC-0213,
  repo, pin 9b10fa17…, path, source sha256 (re-hashed by me — match),
  license `unknown` (correct: no LICENSE file/declaration exists in the
  pinned tree — the cardalog lane's find/grep result matches my own
  observation), purpose `minting+spending` (CU-051 dual-purpose precedent;
  mint drop recorded), base commit, date 2026-09-27, lane
  `w3-cu-0213-cabol` (matches the W3 sibling convention: CU-016
  `w3-cu-0016-cabol`, CU-131 `w3-cu-0131-cabol`), reviewer
  `queued (a senior review is pending; you never self-accept)` — correct
  token for a first-round artifact, exact CU-016 spelling.
- No GPL/AGPL hygiene issue (license unknown, recorded as given).

### 6. Parse evidence (blocking) — clean, reproduced

Command (run by me from `/Users/angerman/Projects/zw3rk/cabol`):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.cabol
```

Output: first diagnostic line
`examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.cabol:333:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.cabol:333:36: Syntax error`,
then `Error: Unknown keyword '0'` with the caret under line 333
(`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`). **Exit code 1.**

This matches VERIFICATION.md (cabol: exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic = the truncated prefix of the
line above) and is the expected pre-lock rejection of the locked tagged
LINKAGE (same class as LOCK's `Unknown keyword '0'` at 10:36 per the style
guide's A6 caveat). Line 333 is the artifact's first locked-surface line —
everything after it is unparseable by today's route, so legality beyond it
was judged by grammar/authority, as the rubric directs.

---

## Fidelity verification that PASSED (evidence I checked, no finding)

- Geometry follows the source CODE (N_LEAFS 84, LINE_LENGTH 1008,
  ROWS_PER_LEAF 12, CHUNK_SIZE 12096 — `masterpiece.pebble:43-46`), with the
  stale 1024/128/8192 prose contradiction honestly recorded; `rect.pebble:5-11`
  ("1008x1008", "84 uniform leaves of 12 rows (12096 bytes)") corroborates —
  the banner's citation is accurate.
- All byte literals verified hex-for-hex against source/lib: metadata keys
  `6E616D65`/`696D616765`/`6D6564696154797065` (pebble:55-57), display name
  23 bytes (pebble:58), `image/bmp` (pebble:59), `ipfs://` (ipfs.pebble:121),
  CIDv1 prefixes `01551220`/`01701220` (ipfs.pebble:9,13).
- dag-pb framing re-derived by me and byte-exact: uvarint(12096)=c05e,
  uvarint(1078)=b608, filesize 1078+84×12096=1017142→b68a3e, Data length
  9+84×3=261→8502, link body 2+36+2+1+2=43→2b; PIC widths 45/3825/261/264/4089
  all arithmetically correct against `ipfs.pebble:41-76`.
- The edit arm's pixel-stewardship walk (`:607-747`) mirrors
  `masterpiece.pebble:309-335` exactly, including the half-open covers test,
  the cursor/sorted-disjoint rule (`cursor <= gapEnd`), and the tail gap; the
  added isValidRect bounds match `rect.pebble:21-24` exactly; the 32-rect
  bound is a disclosed fail-closed policy limit.
- The hatch arm is faithful on the expressible legs (index order, two-half
  0xFF genesis chunk and CID, census branch 2/1 at remaining>1 ⟺ pebble's
  `nextIdx < N_LEAFS-1`), gaps recorded.
- The mint-arm drop at the LD-C3 purpose boundary is thoroughly and honestly
  recorded (banner `:50-77`; LIMITATIONS line 9) — judged acceptable
  dual-purpose recording per the rubric.
- WS-SER `PIC X(2)` emptiness probe (first CBOR byte 0x80 via INDEX-BYTES)
  is honestly recorded as reasoned-not-executed; `MOVE FUNCTION
  SERIALISE-DATA` has CU-086:197 precedent.

## What I did NOT check

- I did not build anything (per the ask, no dune/make); the parse ran against
  the existing `_build/install/default/bin/cabol` binary (snapshot), which
  may not equal a fresh build of the working tree.
- I could not parse-check any line after 333 (the route stops at the first
  locked-surface line); sanction beyond it rests on grammar productions,
  the base-commit registry, LOCK/FC exemplars, and accepted-artifact
  precedents, all cited above.
- I did not execute or simulate any generated UPLC, and did not verify the
  compiler's runtime semantics of the WS MAP-OF-from-CALL composition (no
  precedent exists — see the novelty note in class 2).
- I did not verify the Pebble compiler's actual redeemer encoding beyond the
  pinned repo's own offchain ABI evidence (no pebble compiler in this tree);
  F1 rests on three agreeing in-repo copies that build the real transactions.
- I did not audit the non-cabol sections of SOURCE.md/LIMITATIONS.md beyond
  what bore on the cabol artifact (they are other lanes' cells).

## Verdict

**REVISE.** The artifact's surface is fully sanctioned and its mechanical
evidence is genuine and reproduced, but F1 (wrong redeemer tags for
edit/hatch, contradicted by the pinned repo's own ABI), F2 (commit validates
the spent datum; continuing output unconstrained; mislabeled WS-NEW-*), F3
(custody legs dropped under a false "no probe" claim) and F4 (base32
"inexpressible" overstated) are blocking. Per the revise-round law this goes
to a fresh lane with these notes; the exact corrections are stated per
finding. No fabricated or dishonest verification evidence was found, so
REJECT is not warranted.
