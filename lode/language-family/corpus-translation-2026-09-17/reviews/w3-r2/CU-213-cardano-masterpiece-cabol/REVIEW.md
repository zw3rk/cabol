# Senior review — W3 round 2 (FINAL, L-5) — CU-213-cardano-masterpiece x cabol

**Verdict: ACCEPT** (recorded accepted-pending-route: a6_confirmed = true and the
pre-lock route rejects — the exact A6 posture of the rubric §5).

**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (verified against LOCK, the base-commit CALL registry, the
FUNCTION table in transform_expr.ml, the grammar-backed EVALUATE/PERFORM/MAP-OF
productions, and same-round accepted precedents CU-131/CU-007/CU-023/CU-024/
CU-008/CU-116/CU-135), and the parse failure is reproduced and logged below.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-28. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- W3 review round 2 (campaign plan T-21/L-5 — second and final revise round).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.cabol`
  (sha256 `137a65a5ffbfa466e96ccf08e948ebc8d01a26839d0199ebbeef70bc5b7409fd` —
  re-hashed by me, matches the ask; the artifact was revised since round 1's
  `0bdf84cb…`).
- Source of record: `…/repositories/HarmonicLabs/the-cardano-masterpiece/9b10fa17dd0f/src/masterpiece.pebble`
  (sha256 `c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c` —
  re-hashed by me, matches the ask; read IN FULL, 393 lines). I also read
  `src/lib/rect.pebble`, `src/lib/ipfs.pebble`, `offchain/contracts.ts`,
  `website/app/lib/chain.ts`, `website/app/lib/masterpieceRoot.ts` from the
  pinned repo tree (read-only; never executed).

---

## Part 1 — Round-1 corrections verified on the current bytes

- **F1 (redeemer tags) — applied-exactly.** One `WHEN CONSTR 0
  (WS-REDEEMER-PAYLOAD)` redeemer arm (`CU-213…cabol:414-415`) dispatching on
  WS-STATE-TAG 0/1/2 (`:419-432`); banner `:43-53` states the all-Constr-0 law;
  LIMITATIONS (cabol uncertainties) cites the ABI. I re-verified the evidence:
  `offchain/contracts.ts:217-218` states the law ("mint methods dispatch by
  declaration order; spend methods per state (single method per state => Constr
  0 [ args ])"); `mpCommit` = `DataConstr(0, [DataList])` (`:225-226`),
  `mpEdit` = `DataConstr(0, [DataList])` (`:227-228`), `mpHatch` =
  `DataConstr(0, [])` (`:229`); `chain.ts:194-195` and `masterpieceRoot.ts:126`
  agree; datum tags leafDatum=Constr 1 (`:197`), nurseryDatum=Constr 2
  (`:203`). The artifact's citation "contracts.ts 217-229" brackets the law
  comment and all three constructors exactly (the r1 correction's example range
  "212-219" was less precise; the artifact's is the accurate one).
- **F2 (continuing-output datum) — applied-exactly.** The commit arm binds the
  continuing root's fields via `read-output-datum-field-data/-int … USING
  WS-OWN-HASH 0/1/2` (`:480-485`) under census==1 (`:453-458`), and runs the
  84-CID walk, whole-image CID check and metadata pins on them; the WS-NEW-*
  names are now truthful; banner `:211` records "read from the CONTINUING root
  output"; LIMITATIONS line 19 updated with the same statement. This matches
  source 189-248 (rootOuts[0] → newMd/newVer/newExt).
- **F3 (custody legs) — applied-exactly.** `sum-input-value-at-script` /
  `sum-output-value-at-script` calls in all three arms: commit root marker
  in==1/out==1 (`:463-476`, source 186/191-193), edit leaf marker in==1/out==1
  (`:648-661`, source 274/278-282), hatch in==remaining (`:863-869`, source
  356) and out==remaining conservation (`:889-895`, source 373+383). Token-name
  constants added (`WS-ROOT-NFT-NAME x"000643B06D61737465727069656365"` = 51
  verbatim; `WS-LEAF-NFT-NAME PIC X(1) VALUE x""` = CU-007:127-132 spelling of
  source 48). I verified both probes registered at the base commit with the
  three-arg USING the artifact uses — `git show 2c2700dcc…:src/cps/transform.ml`
  registry (`sum-input-value-at-script`, `sum-output-value-at-script`; doc at
  base `:3190`: "[sum-output-value-at-script script-hash policy name] …
  aggregates the [(policy, name)] asset amount across every output whose
  payment credential is a ScriptCredential matching [script-hash]"). LIMITATIONS
  line 10 rewritten and its remaining claim — the reference-input VALUE probe
  genuinely absent — is TRUE: at base, `value-of-input-asset` folds txInfo.inputs
  by literal index, `value-spent-of-asset` "folds over [txInfo.inputs] … across
  every spent input's resolved value", and only `read-reference-input-datum-field-*`
  (datum, not value) probes exist; nothing folds reference-input values.
- **F4 (base32 wording) — applied-exactly** (the rewording option). Banner
  `:162-173` and LIMITATIONS line 13 now say the URI body is "NOT IMPLEMENTED —
  recorded as a policy gap, not an expressibility fact", and concede the
  primitives are sanctioned — I verified each: INDEX-BYTES
  (`src/cps/transform_expr.ml:1175-1176`), QUOTIENT/REMAINDER/MOD-INTEGER
  (`:1220-1224`), REPLICATE-BYTE (`:1203-1204`), APPEND-BYTES, bounded PERFORM
  (CBL-16); the 36-byte-CID→58-char mapping matches `ipfs.pebble:111-117`.
- **F5 (dead WS-B32-ALPHA) — applied-exactly** (removed; no occurrence remains
  in the artifact).
- **F6 (monolithic paragraph) — applied-exactly.** `VALIDATE-MASTERPIECE.`
  dispatcher (`:400`) + `VALIDATE-COMMIT.` (`:442`) / `VALIDATE-EDIT.` (`:627`)
  / `VALIDATE-HATCH.` (`:837`), PERFORM-dispatched (`:420/:423/:426`) — the
  CU-131 shape (`CU-131…cabol:325,336,338,340,350,382,414`, W3 same-round
  accepted precedent; CBL-16 "PERFORM paragraph for sub-checks").
- **r1 minor (helper-citation offsets) — applied-exactly.** LIMITATIONS line 22
  now cites `read_input_datum_field_lookup 2451` and
  `count_outputs_at_script_lookup 2921` — both exact in the current tree (grep:
  `src/cps/transform_v3_helpers.ml:2451`, `:2921`); line 10's
  "transform.ml 3617/3625" is exact too (current registry lines).

## Part 2 — Fresh scoring, all six classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator and state transition I traced is
either present or recorded in LIMITATIONS with source lines. Verified this
round (commands/reads cited inline):

- **Geometry**: N_LEAFS 84 / LINE_LENGTH 1008 / ROWS_PER_LEAF 12 / CHUNK_SIZE
  12096 follow the source CODE (`masterpiece.pebble:43-46`); the stale 1024/128/
  8192 prose contradiction is disclosed in the banner `:24-30` and LIMITATIONS;
  `rect.pebble:5-8` corroborates. Round walk 0..11, y = idx*12+row, rowOff =
  row*1008 all match source 314-316.
- **Byte literals hex-for-hex** (WS-CONSTS `:250-266` vs source `:48-59`,
  ipfs.pebble `:9,13,121`): name/image/mediaType keys, 23-byte display name,
  "image/bmp", "ipfs://", (100)masterpiece name `000643B0…`, empty leaf name,
  CIDv1 prefixes 01551220/01701220 — all exact.
- **dag-pb framing re-derived by me, byte-exact** against `ipfs.pebble:23-76`:
  uvarint(12096)=c05e, uvarint(1078)=b608, filesize 1078+84×12096=1017142→
  b68a3e, Data length 9+84×3=261→8502, PBLink body 2+36+2+1+2=43→2b; header
  link first then 84 leaf links (source 82-88 prepend order `:84`); PIC widths
  45/3825/261/264/4089/6048 all arithmetically correct.
- **Edit arm** mirrors source 287-335 exactly: idx immutability, chunk length,
  cidV1Raw(chunk) equality, isValidRect bounds (`:735-758` ≡ `rect.pebble:21-24`
  clause for clause), covers = y0<=y<y1, gapEnd = covers?x0:cursor,
  cursor<=gapEnd, cursor advance, per-row reset of the rect walk, tail gap
  [cursor,1008). Coordinates field order x0,y0,x1,y1 ≡ `rectData`
  (`contracts.ts:94-96`) and `rect.pebble:14-19`.
- **Hatch arm** matches source 345-391 on every expressible leg: remaining =
  84−nextIdx, census 2/1 branch ⟺ `nextIdx < N_LEAFS−1`, index order, two
  6048×0xFF halves (replicateByte cap note at source 67-68 respected), genesis
  CID and chunk equality; nursery 0..83 bound and continuation-datum gap
  recorded (LIMITATIONS line 14).
- **Commit arm** post-F2: version==1 (244), 84-length walk with short/long
  rejects (197), whole-image CID over the CONTINUING root's list (237-238),
  metadata 3-key/name/mediaType pins (244-248, constants-for-old-values
  equivalence argument in banner `:186-194` is sound: genesis pins these
  constants at 155-158 and every commit preserves them).
- **Purpose boundary**: mint init dropped at LD-C3, every genesis leg enumerated
  with source lines in banner `:55-68` and LIMITATIONS line 9 — honest
  dual-purpose recording per the rubric (judged on the recording, not the gap).
- **All remaining gaps recorded**: leaf-sync (line 11), stewardship (line 12,
  with the disclosed compensating strengthening), image URI content (line 13),
  hatch continuation (line 14), 32-rect fail-closed bound (line 15), 1078
  header pinning (line 16), unrelocated params with gapped-only consumers
  (line 17), census/one-input strengthening (line 18), constants-pins (line
  19), list-length restatement (line 20); net acceptance relation present
  (banner `:196-215`, CBL-28) and accurate against everything I checked.
- **Two revision-critical semantics claims independently verified** (both were
  disclosed by the lane as reasoned-not-executed):
  (a) *The single Constr-0 redeemer arm binds one field while hatch's redeemer
  carries zero* — safe: `transform_evaluate_matching` (src/cps/transform.ml:3955+)
  selects arms **by tag only** (`PEq [tag_var; VInt arm_tag]`, no field-count
  check), and the bind lowers via `bind_primop PHeadList …` → `TLetCont` +
  `TPrimApp` → codegen `Apply (cont_term, result)` (src/uplc/codegen_textual.ml:391+)
  and `TLet` → `Apply (Lambda …)` (`:276-286`) — a call-by-name chain, so the
  headList thunk is forced only on reference; `WS-REDEEMER-PAYLOAD` is
  referenced only at `:705` inside VALIDATE-EDIT (grep), whose redeemer carries
  exactly one field. Commit/hatch never force it. The LIMITATIONS line-22
  reasoning is correct, not just disclosed.
  (b) *Serialise-emptiness probe (first CBOR byte 0x80)* — correct:
  Plutus `encodeData` (`PlutusCore/Data.hs`, fetched from IntersectMBO/plutus)
  maps `List ds -> encode ds` via cborg's `Serialise [a]` instance
  (`Codec/Serialise/Class.hs`, fetched from well-typed/cborg):
  `encodeList = defaultEncodeList`; `defaultEncodeList [] = encodeListLen 0`
  → exactly 0x80, non-empty → `encodeListLenIndef` 0x9f…0xff. So empty ⟺ 128
  for Plutus serialiseData, and the probe's three uses (short reject `:515`,
  long reject `:539`, walk-continuation flag `:710/:805`) behave as written.

### 2. Surface legality (blocking) — PASS

- Locked tagged LINKAGE `:363-397` is the LOCK shape verbatim (LOCK:10-43):
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO … TAG 0` with the 16
  positional FILLER slots / `02 REDEEMER USAGE DATA` / `02 SPENDING-INFO …
  TAG 1` with SPENDING-REF TAG 0 + TX-ID/TX-INDEX. No `SCRIPT-PURPOSE.` on the
  tagged LINKAGE (CBL-04 ✓; purpose in banner `:8`).
- All CALL spellings in the base-commit registry (verified via `git show
  2c2700dcc…:src/cps/transform.ml`, registry table ~3565-3625):
  count-tx-inputs/-outputs-at-script, sum-input/-output-value-at-script
  (three-arg USING matches), read-output-datum-field-data/-int,
  read-input-datum-field-int/-bytes, data-constr-tag, data-constr-field-int/
  -bytes/-data.
- All FUNCTION spellings in transform_expr.ml: SHA-256, APPEND-BYTES,
  SLICE-BYTES, LENGTH-BYTES, INDEX-BYTES (`:1175`), REPLICATE-BYTE (`:1203`),
  SERIALISE-DATA (`:1334`), HEAD-LIST/TAIL-LIST/UN-B-DATA (grammar §6);
  MOVE FUNCTION / COMPUTE … = FUNCTION forms FC-precedented (FC05:70;
  test/test_call_cps.ml:971-985 exercises exactly this MOVE FUNCTION byte
  family — LIMITATIONS' citation verified).
- EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER (CBL-15/FC05), nested
  inside an arm (r1-verified grammar); EVALUATE on identifiers with WHEN OTHER;
  bounded PERFORM VARYING (CBL-16); PERFORM paragraph dispatch (CBL-16,
  CU-131 precedent); PERFORM VARYING k, v IN map (CU-084/CU-051/CU-137);
  MAP-OF WORKING-STORAGE declaration (grammar map_of_clause).
- Column discipline verified by direct inspection (`:217-220` divisions col 8,
  `:362` comment `*` col 7, `:363-364`/`:400`/`:440-442` Area A/B).
- Single self-contained file; no imports, no embedded UPLC, no host-language
  paths (CBL-24/A7 ✓). Minting teaching forms not used (N/A).
- Carried-over novelty note (non-blocking): CU-213 remains the only corpus
  artifact binding a WORKING-STORAGE MAP-OF field from a CALL return
  (`:311`, `:480-481`) — composed of sanctioned pieces (the compiler's
  `unwrap_for_bind` explicitly handles MAP-OF names as raw Data), but with no
  route or prior-artifact coverage; the wave-integration gate should exercise
  it.

### 3. Idiomaticity (quality) — PASS, two non-blocking notes

Reads like the canonical set: verb-noun paragraphs (CBL-20), WS- prefixing
(CBL-21), exemplar PIC conventions (CBL-22: X(28) hash, X(32) digests, S9(18)
COMP-5 counters, X(36) CIDs), disclosed-placeholder VALUE SPACES spelling
(CBL-30(3), CU-084 precedent), distinct REJECT reason literals with `ACCEPT.`
last (CBL-07), numbered banner documentation of datum/wire shapes (FC05:6-32
precedent). Notes for the record (style suggestions only, not blocking under
the L-5 final-round law):

- N1: the dispatcher (`:419-432`) uses nested IF/ELSE on WS-STATE-TAG;
  `EVALUATE WS-STATE-TAG WHEN 0 … WHEN 1 … WHEN 2 … WHEN OTHER` would match
  CBL-14's canonical dispatch shape more directly.
- N2: "PIXELS OUTSIDE CLAIMED RECTS CHANGED" and "HATCHED CHUNK MUST BE
  ALL-WHITE GENESIS" each appear at two sites of the same predicate (in-loop
  and tail / CID and chunk); acceptable (same check class), noted for polish.

### 4. Honesty (blocking) — PASS

- VERIFICATION.md cabol data reproduced exactly by me (see class 6). The
  "re-gated post w3-r1-revise 2026-09-28" note matches the file mtimes and the
  revised bytes.
- Every LIMITATIONS/SOURCE.md claim I could test held: both transform.ml
  line citations exact (3617/3625), both helper citations exact (2451/2921),
  the "genuinely absent" reference-input value probe TRUE at base, the
  "registered at the campaign base commit" custody-probe claim TRUE, the
  all-sanctioned primitives list TRUE, the ABI citations TRUE (lines verified),
  provenance hashes TRUE, license unknown TRUE.
- The two reasoned-not-executed uncertainty notes (hatch bind laziness,
  serialise emptiness) are not just disclosed — I verified both correct from
  compiler and Plutus/cborg sources (class 1 above). No overstated fidelity, no
  missing limitation found, no fabricated verification data.

### 5. License/provenance (blocking) — PASS

Header `:1-12` carries every A1 field: unit-id, corpus-row CC-0213, repo, pin
9b10fa17…, path, source sha256 (re-hashed — match), license `unknown` (correct
for this pinned tree), purpose `minting+spending`, base commit, date, lane
`w3-cu-0213-cabol` (W3 sibling convention), reviewer `queued (a senior review
is pending; you never self-accept)` — the correct queued-plus-prose token for
an unaccepted artifact at this round. SOURCE.md agrees. Trivial nit (non-
blocking): the header date remains 2026-09-27 although the revision landed
2026-09-28; the date field is present and the revision date is honestly
recorded in VERIFICATION.md.

### 6. Parse evidence (blocking) — PASS, reproduced

Command (run by me from `/Users/angerman/Projects/zw3rk/cabol`):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.cabol
```

Output: first diagnostic line
`…CU-213-cardano-masterpiece.cabol:363:36: …CU-213-cardano-masterpiece.cabol:363:36: Syntax error`,
then `Error: Unknown keyword '0'` with the caret under line 363
(`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`). **Exit code 1.**

This matches VERIFICATION.md (cabol: exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic = the exact recorded prefix at
363:36) and is the expected pre-lock rejection of the locked tagged LINKAGE —
the same class as LOCK's `Unknown keyword '0'` at 10:36 (style-guide A6
caveat; the artifact's line 363 is its first locked-surface line). A6: (a)
every locked-surface form used is authority-sanctioned (class 2), (b) the
failure is reproduced and logged — a6_confirmed = true.

---

## Non-blocking observations (for the record / wave gate)

- O1 (class-1/4 shading, judged non-blocking): LIMITATIONS line 22's "exactness
  rests on the artifact's census==1 requirements" is overbroad for the hatch
  arm, where census==2 and the hatched-leaf read (`:911-916`) rests on the
  first-output ordering assumption (comment `:908-909` says "census pins it" —
  the census pins the count, not which output is first). The two recorded gaps
  that bound this (per-output marker split dropped — line 10;
  continuation-nursery datum not restated — line 14) cover the composite
  consequences I could construct; recommend the wave integration gate treat
  hatch output ordering as exercised-unknown alongside the MAP-OF novelty.
- O2 (wording): banner `:146-149` says the rectName formatting "needs
  canonical-decimal integer-to-ASCII encoding (CBL-25 STRING/encoder family)" —
  loose, since the same sanctioned primitives LIMITATIONS line 13 concedes for
  base32 (REPLICATE-BYTE digits + QUOTIENT/REMAINDER) could spell decimal
  formatting. The leg is unenforceable regardless (no reference-input value
  probe, no holder-naming — both recorded), and the recording says "not
  restated", not "inexpressible"; not an F4-class false capability fact.

## What I did NOT check

- I did not build anything (per the ask, no dune/make); the parse ran against
  the existing `_build/install/default/bin/cabol` binary (snapshot), which may
  not equal a fresh build of the working tree.
- I could not parse-check any line after 363 (the route stops at the first
  locked-surface line); sanction beyond it rests on the grammar productions,
  the base-commit registry, LOCK/FC exemplars, and accepted-artifact
  precedents, all cited above.
- I did not execute or simulate any generated UPLC. The two compiler-behavior
  claims (bind laziness, serialise-emptiness) were verified by reading this
  repo's compiler sources and the upstream Plutus/cborg sources, not by
  execution; the WS MAP-OF-from-CALL composition has no precedent coverage
  (novelty note).
- I did not verify the Pebble compiler's redeemer encoding beyond the pinned
  repo's own offchain ABI evidence (three agreeing in-repo copies that build
  the real transactions; no pebble compiler in this tree).
- I did not audit the non-cabol sections of SOURCE.md/LIMITATIONS.md/
  VERIFICATION.md beyond what bore on the cabol artifact (other lanes' cells),
  and the campaign ledger recording is outside my write scope.

## Verdict

**ACCEPT** (accepted-pending-route per A6). All six rubric classes pass with
fresh eyes: the four blocking round-1 findings (F1-F4) and both quality
findings (F5-F6) are corrected exactly on the current bytes; the two
disclosed-as-reasoned compiler-semantics claims were independently verified
correct; every source policy leg is either traced faithfully or recorded with
its source lines in LIMITATIONS.md, with the net acceptance relation stated;
the mechanical gate evidence is genuine and reproduced. Final at this round
per L-5.
