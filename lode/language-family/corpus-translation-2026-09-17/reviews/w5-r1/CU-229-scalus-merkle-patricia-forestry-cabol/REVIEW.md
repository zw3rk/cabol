# Senior review — CU-229-scalus-merkle-patricia-forestry x cabol (W5 round 1)

- **Verdict: ACCEPT** (zero blocking findings across the six rubric classes;
  three non-blocking notes recorded in §7). With `a6_confirmed: true` and the
  pre-lock route rejecting, the recordable state is **accepted-pending-route**.
- **a6_confirmed: true** — every locked-surface form the artifact uses is
  authority-sanctioned (LOCK-verbatim linkage, FC-attested constructs,
  GRAMMAR-catalogued or compiler-registered-and-fixture-exercised FUNCTION
  spellings), and the parse failure is reproduced and logged below (§5).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution direction (CLAUDE.md), after the Kimi allowance was
  exhausted. Date 2026-09-29. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W5 review round 1 (campaign plan
  T-21).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Bias control honored: the translator's self-report is not in the repo and was
  neither requested nor reconstructed; SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md were treated as claims under audit and credited as proof of
  nothing — every claim tested below was re-executed by me.

## 0. Identity of the reviewed artifact

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.cabol` (1411 lines)
- sha256 verified by me: `0a425376d7dd24cee8d04ecc2a6b4efbdd7239b218da5737da2907fbc0b6c35a` — matches the ask's pin.
- Corpus source of record read **in full** (308 lines):
  `…/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/trie/MerklePatriciaForestry.scala`,
  sha256 verified by me: `56150c73c41559139a5bb5964eba21969666cd225861e1cd9702859ac15bebb3` — matches the ask's pin.
- Dependency read in full (the library the source imports; the artifact claims
  to reproduce its helpers): `Merkling.scala` in the same pinned tree.

## 1. Fidelity (blocking) — PASS

The source is a library (a root-carrying class over a proof language), not a
validator. Per CBL-29 the artifact renders its five proof-witnessed gates on a
spending boundary — the same subject choice as the accepted same-repo library
precedents CU-085/CU-087/CU-228 (`* purpose: none (pure library; spending
boundary disclosed)` at CU-087:8 and CU-228:8; CU-229:8 is verbatim that
token). I traced every gate and every helper:

**The five public operations** (source `extension` 46-104 → artifact
`EVALUATE WS-OP` arms, artifact:509-603):

| Source | Gate | Artifact | Verdict |
|---|---|---|---|
| has/verifyMembership :51-59 | `including(key,value,proof) == root`, msg "Membership verification failed" | op 1, walk value `BLAKE2B-256(WS-VALUE)` (:513), gate incl-half `SLICE-BYTES(32,32,WS-BOTH) == WS-ROOT` (:517-523), msg "MEMBERSHIP VERIFICATION FAILED" | exact |
| verifyNonMembership :62-66 | walks with **raw NullHash** (:64), excl-half == root, "Non-membership verification failed" | op 2, `MOVE WS-NULL-HASH TO WS-WALK-VALUE` — unhashed (:528-529), gate excl-half (:532-538) | exact |
| insert :71-78 | excl == root "Invalid proof or element exists"; returns inclRoot | op 3, gate excl (:554-557), `MOVE WS-INCL-ROOT TO WS-NEW-ROOT` (:558) | exact |
| delete :83-90 | incl == root "Invalid proof or element missing"; returns exclRoot | op 4, gate incl (:573-576), `MOVE WS-EXCL-ROOT TO WS-NEW-ROOT` (:577) | exact |
| update :94-104 | incl(oldValue) == root "Invalid proof or old value missing"; root = incl(newValue) | op 5, first walk w/ `BLAKE2B-256(WS-VALUE)` gate incl (:583-593); second walk w/ `BLAKE2B-256(WS-NEXT-VALUE)` → NEW-ROOT (:594-599) | exact |

Unknown op → `WHEN OTHER REJECT` (:600-602); unknown redeemer shape →
`WHEN OTHER REJECT` (:604-606). `apply`'s root-width require (:112, "Root must
be 32 bytes") → `LENGTH-BYTES(WS-ROOT)` vs `WS-DIGEST-SIZE` (VALUE 32, :278,
source :20) REJECT "ROOT MUST BE 32 BYTES" (:493-497). Every message literal
matches the source's require string, uppercased per campaign convention.

**doCombined walk** (source :201-308 → DECODE-PROOF :638-729 + WALK-PROOF
:740-776 + APPLY-BRANCH :781-834 / APPLY-FORK :838-878 / APPLY-LEAF :883-931 /
APPLY-LAST-STEP :936-1016 / APPLY-FORK-ONE :1020-1046): I verified the
cursor algebra (decode totals Σ(skip+1); walk mirrors it down n..1; cursor_i =
Σ_{j<i}(skip_j+1) exactly as the source's `cursor + 1 + skip` recursion), the
virtual base `excl = NullHash, incl = combine(suffix(path, total), value)`
(:741-750 = source :207-208), Branch uniform (slice 0/32/64/96 neighbor
halves, branch nibble at nextCursor-1, prefix `nibbles(path, cursor,
nextCursor-1)`, both towers, `append excl-C incl-C`), Fork non-last (inequality
require :856-859 = source :303; `combine(neighbor.prefix, neighbor.root)`;
sparse towers on both halves), Leaf non-last (neighbor synthesis from the leaf
key — `nibble(key, nextCursor-1)`, `suffix(key, nextCursor)` — then doFork2),
and both last-step specials: Fork skip==0 `combine(cons(nbNib, nbPfx), nbRoot)`
vs skip>0 `combine(append(nibbles(path, cursor, cursor+skip), cons(...)), nbRoot)`
(:943-969 = source :220-235); Leaf promotion `combine(suffix(key, cursor),
neighborValue)` (:987-993 = source :249) and inclChild
`combine(suffix(path, nextCursor), value)` in both (:973-979, :994-1000 =
source :236, :251). ProofStep/Neighbor wire tags (Branch/Fork/Leaf = Constr
0/1/2; Neighbor Constr 0 [nibble, prefix, root]; field types int/bytes/data)
match the Scala `derives FromData` encoding — decode at :653-709.

**Merkling helpers** (dependency, reproduced not imported — single-file law
CBL-24): `combine` = HASH-PAIR (:1406-1409 = Merkling :25-26); `suffix`
BUILD-SUFFIX (:1366-1402 = Merkling :33-43, incl. 0xff-even / 0x00+low-nibble-
odd framing and the `(cursor+1)/2` drop); `nibble` EXTRACT-NIBBLE (:1330-1343 =
Merkling :65-68); `nibbles` BUILD-NIBBLES (:1349-1361 = Merkling :56-62, same
first-position-outermost order, empty when start ≥ end); merkle16/8/4/2 as
MERKLE-CLIMB (:1054-1086) — I verified the climb is the exact unfolding:
neighbor1 innermost … neighbor8 outermost matches the nested combine tower of
Merkling :85-132, bit test `branch mod 2` ≡ the source's `branch <= 0` /
`<= 1` / `<= 3` / `<= 7` splits at each height, and the coarser-half
placement (`combine(lower, n8)` vs `combine(n8, lower)`) matches arm for arm;
sparseMerkle16/8/4 = FOLD-SPARSE-16/8/4 (:1089-1326) — all four arms of each
level match Merkling :135-205, including the split arms' null-tower climbs
(`merkle8(x, h, NullHash4, NullHash2, NullHash)` = LEVELS=3 climb with
N1=NullHash/N2=NullHash2/N4=NullHash4, :1105-1118 etc.) and the
NullHash8/4/2 high/low placements (:1099, :1134, :1173, :1202, :1247, :1293).

**INIT-NULLS numerically verified** (:616-630): I computed with python3
hashlib — blake2b256(0^64) = `0eb923b0…9761`, doubling twice more gives
`85c09af9…c3b1` and `b22df1a126…612a` — byte-equal to Merkling.scala's three
inlined hex literals (:17-22). The "cost-only difference" claim is true and
the derivation correct.

**Including-via-combined equivalence** (the banner's flagged claim 6): I traced
all six arms — combined base incl-half (:208) = doIncluding base (:126);
doBranch2 incl-half (:288) = doBranch (:160-170); doFork2 incl-half (:307) =
doFork (:184-192); both last-step arms compute their incl-half with doFork on
the same child and neighbor the doIncluding arms would use. The claim
`including(k,v,p) = slice(32,32,doCombined(blake2b_256(k), blake2b_256(v), 0,
p))` is mathematically correct. Ops 1 and 5 legitimately take membership from
the incl half; update's second walk re-runs WALK-PROOF over the decoded table
(the re-parse it skips has no acceptance effect).

**No silent simplification**: dropped items are exactly the disclosed set —
isEmpty (:48) / empty (:107) (no acceptance effect), the returned new root
computed into WS-NEW-ROOT and never read (decl :287; written :558/:577/:599;
no read anywhere — "unconsumed" is accurate), and the redeemer carrier
(Constr 0 [op, key, value, next-value, proof]) is a disclosed instantiation,
not a source divergence (the source's library takes explicit arguments and
states no carrier). Bounds WS-MAX-STEPS/WS-MAX-SKIP = 256 are declared
artifact bounds, correctly argued unreachable for well-formed proofs over a
256-nibble blake2b_256 path (each step consumes ≥ 1 nibble), rejecting — never
truncating — beyond them (loop :642-649 + post-loop sentinel :722-729).

## 2. Surface legality (blocking) — PASS

- Locked LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (artifact:453) with
  nested `02 TX-INFO USAGE DATA TAG 0` + 16 positional FILLERs with `*>`
  tails, `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1` with
  `SPENDING-REF TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` /
  `TX-INDEX USAGE INTEGER` — verbatim the LOCK shape (locked fixture
  test/family/locked_fc01/family_vesting_claim.cabol:10-37, sha256 verified by
  me `e04afa5e…`). No `SCRIPT-PURPOSE.` emitted — correct under CBL-04's
  locked-surface rule; purpose stated in the A1 banner.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:484 = LOCK:45); named verb
  paragraphs (VALIDATE-FORESTRY, DECODE-PROOF, …) per CBL-06/CBL-20; CONTRACT-ID
  derived from the unit id (:14, CBL-20); four divisions in fixed order closed
  by `END CONTRACT …` (:13-1411, CBL-01).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER REJECT` (:502-607)
  sanctioned by FC05 + CBL-15; the five-bind list is grammatically open-ended
  (`src/parser/parser.mly:1640` — `separated_list(COMMA_DELIM, constr_bind)`,
  no arity cap) and the bind target types (COMP-5 / PIC X / USAGE DATA) are
  each attested in accepted CU-111 (:99-102, :150-169).
- Integer `EVALUATE … WHEN n … WHEN OTHER` (:509-603) attested at CU-110:438-439.
- `REJECT BECAUSE` with distinct reason literals + final `ACCEPT.` (:609) —
  CBL-07; every arm either rejects or falls through to ACCEPT.
- `PERFORM VARYING … UNTIL … END-PERFORM` ×4 and `EXIT PERFORM` (:649) —
  FC03 / CBL-16 / LD-C5.
- `CALL "data-constr-tag" / "data-constr-field-int" / "data-constr-field-bytes"
  / "data-constr-field-data"` (:653-708) — compiler-registered
  (`src/cps/transform.ml:2893-3008`, read by me) and corpus-attested (CU-085
  :236-254 uses tag/field-data/field-bytes; CU-087 :241-250 uses field-int —
  both read by me).
- FUNCTION spellings — precisely:
  BLAKE2B-256/LENGTH-BYTES/SLICE-BYTES/APPEND-BYTES/MOD-INTEGER/
  QUOTIENT-INTEGER/HEAD-LIST/TAIL-LIST/SERIALISE-DATA are all in the GRAMMAR §6
  `<function-name>` catalogue (docs/CABOL - Formal Grammar Specification.md,
  lines 204-216, read by me). INDEX-BYTES is not in the catalogue but is
  compiler-registered (`src/cps/transform_expr.ml`, `"INDEX-BYTES"` arm) and
  corpus-attested (CU-087:233, CU-060:275-295 — read by me). CONS-BYTES and
  REPLICATE-BYTE are compiler-registered (transform_expr.ml:1173 and :1203 —
  read by me; the banner cites 1172-1173/1203-1204, covering the same arms)
  and fixture-exercised
  (test/contracts/blaster_bytes_alias_function_theorem_test.cabol:35 uses
  `FUNCTION CONS-BYTES(1, BENEFICIARY-PKH)` — read by me; REPLICATE-BYTE
  additionally appears in three more theorem fixtures — blaster_value…
  :55, blaster_bitwise…:45, blaster_construct…:32). The lane's own flag list
  discloses all three as grammar-absent/corpus-unattested. Argument orders
  match the fixtures: REPLICATE-BYTE(count, byte), CONS-BYTES(byte, bs),
  INDEX-BYTES(bs, i), SLICE-BYTES(from, len, bs).
- `OCCURS 256 TIMES` work table with variable subscripts (`WS-R-TAG (WS-ROW)`
  etc.) — the OCCURS+subscript construct is FC03/CBL-11 and accepted-CU-085
  attested (`PAIR-PURPOSE (WS-DELEGATED-INDEX)` at CU-085, read by me); the
  256 scale exceeds any attested use and is flagged in-banner.
- `PIC X(32) VALUE SPACES` disclosed placeholder (:247-248) — the CBL-30(3)
  spelling (CU-084 precedent); the claimed compiler behavior is real: I read
  `src/cps/transform.ml:4155-4172` — PIC width must equal the VALUE literal
  length, "use VALUE SPACES … to defer initialization".
- Nominal-width byte carriers (`PIC X(1)` keys/values/proofs, `PIC X(2)`
  WS-SER, `PIC X(64)` WS-BOTH) — verbatim the accepted CU-087 (:169
  `05 WS-SER PIC X(2.`) / CU-228 (:156-157 `WS-ELEMENT/WS-PROOF PIC X(1)`,
  bound directly in WHEN CONSTR 0) conventions.
- No invented syntax, no pseudo-imports, no embedded UPLC, no host-language
  paths (A7); no C-family operators outside banner comments (checked by grep);
  fixed columns respected (max code line 69; all divisions/paragraphs Area A,
  sentences Area B; comments at col 7 — CBL-02).

## 3. Idiomaticity (quality) — PASS

Reads like the campaign's cabol house style: A1 banner before the divisions
(same header shape as accepted CU-085/087/228), FC05-style long-form banner
documenting datum/wire shapes and cited precedents, WS- grouped scratch with
source-anchored comments (CBL-21/23), distinct reject literals (CBL-07),
locked qualified boundary. The heavy WORKING-STORAGE staging (17 groups) is
inherent to rendering a recursive crypto library on a non-recursive surface
and every group is annotated with its Merkling/MPF anchor. The style-guide
lane-id token (`wave-<unit-slug>-cabol`, CBL-30(2)) differs from the
artifact's `w5-cu-0229-cabol`, but the W5 wave is uniform in the `w5-` form
(w5-cu-0228-cabol, w5-cu-0230-cabol, w5-cu-0162-cabol, … — sampled by me), so
the artifact matches the live campaign convention; no deviation from accepted
precedent.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md (cabol
sections) was re-executed or re-read by me:

- Static self-checks (LIMITATIONS.md:17), all reproduced exactly:
  `IF`/`END-IF` = 43/43; `EVALUATE`/`END-EVALUATE` = 2/2; `PERFORM VARYING`/
  `END-PERFORM` = 4/4; distinct PERFORM paragraph targets = 16 (17 grep hits
  minus `PERFORM VARYING`), all defined among the 17 procedure paragraphs;
  10 `CALL`s, all RETURNING into plain declared WS fields; no undeclared
  referenced field (my strict declaration audit flagged only 01-level group
  names declared with trailing periods — declared, not undeclared — plus
  WS-ELEMENT which occurs only inside a banner comment); zero tabs; C-family
  operators only inside column-7 comments; max code-line length 69 (≤ 72);
  12 A1 header keys, single-line, in order.
- Banner compiler claims verified: transform_expr.ml CONS-BYTES/REPLICATE-BYTE
  registration (:1173/:1203); blaster fixture line 35; transform.ml
  VALUE-width check at 4159-4170. Banner citation claims verified by reading
  the cited lines: CU-087:233 (INDEX-BYTES literal 0), :238 (HEAD-LIST),
  :259 (TAIL-LIST), CU-085:236-254 (CALL family), CU-060:293-295
  (SLICE-BYTES variable length), CU-111:169 (two-target CONSTR 3 bind),
  CU-228:223-224 (REDEEMER MATCHING + typed binds), CU-228:236
  (QUOTIENT-INTEGER), CU-213:499 (APPEND-BYTES), CU-024:312/450
  (LENGTH-BYTES / MOD-INTEGER). All accurate.
- VERIFICATION.md cabol data matches my own reproduction exactly (§5).
- The null-derivation, bounds, and equivalence claims verified as described
  in §1. The net acceptance relation sentence required by CBL-28 is present
  and, per my trace, correct (as shipped, WS-ROOT = SPACES accepts nothing —
  fail closed until deployment).
- No overstated fidelity, no missing limitation, no fabricated verification
  data found.

## 5. Parse evidence (blocking) — PASS (A6 path)

Command run by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.cabol
```

- exit code: **1**
- first diagnostic line: `error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.cabol:453:36`
- underlying error: `Error: Unknown keyword '0'` with the caret under the `0`
  of `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (artifact:453 — the locked
  CBL-09 form, verbatim LOCK:10's line, same column 36 as the style guide's
  recorded LOCK baseline rejection).

This reproduces VERIFICATION.md's recorded exit/mechanical-state/first
diagnostic exactly (parse-rejected-route-prelock). Per the style guide's
surface-baseline caveat (verified 2026-09-22 at this base) and rubric §5, the
rejection stems from the locked fixture's own form — evidence, not a defect.
The binary used is the pre-existing `_build/install/default/bin/cabol`
symlink (→ `default/src/cabol.exe`, mtime Sep 29 04:20); per the ask I ran no
builds, so "stale binary" questions are outside this review (see §8).

## 6. License / provenance (blocking) — PASS

Header (:1-12) carries all twelve A1 fields — unit-id CU-229-…, corpus-row
CC-0229, repo scalus3/scalus, commit ea3f939bdc3b…, path, source-sha256
56150c73… (verified by me against the corpus file), license Apache-2.0
(permissive; no GPL/AGPL hygiene issue, A8), base-commit 2c2700dcc…, date
2026-09-29, lane w5-cu-0229-cabol, reviewer `queued` — correct for a
first-round artifact (CBL-30(1); the ask's rule: `queued` unless an earlier
round exists). SOURCE.md rows match the artifact and the ask's row data.

## 7. Non-blocking notes (recorded, no revise round warranted)

1. **Banner prose imprecision (quality-grade).** The pinned-spellings
   paragraph (:117-125) attributes all eight FUNCTION spellings to "GRAMMAR
   section 6 catalogue"; INDEX-BYTES and CONS-BYTES are in fact absent from
   that catalogue (compiler-registered and corpus/fixture-attested instead —
   INDEX-BYTES's corpus citation is given in the same sentence; CONS-BYTES is
   corrected by the banner's own flag (1) three paragraphs later). The
   correction is present in the same banner, so this is wording, not a
   dishonest claim. A revise lane may tighten the sentence to "GRAMMAR §6
   catalogue (INDEX-BYTES compiler-registered, CU-087-attested; CONS-BYTES per
   flag 1)".
2. **Unattested-scale forms, all self-flagged.** Five-target MATCHING bind,
   OCCURS 256, variable-index INDEX-BYTES / variable-start SLICE-BYTES,
   SLICE-BYTES(0,0,·) seed, CONS-BYTES/REPLICATE-BYTE corpus-unattested —
   each is legal per grammar/compiler (§2) and each is disclosed in the banner
   flag list. These remain route-risk items for the wave gate, not review
   findings.
3. **Failure-mode mechanism wording (LIMITATIONS.md:13).** "A short Branch
   neighbors string faults SLICE-BYTES at run time as the source's
   sliceByteString does" — UPLC sliceByteString is (to my best knowledge)
   clamping/total rather than faulting, in which case a short neighbors
   string would instead yield garbage neighbor slices and reject at the root
   comparison; the recorded net verdict (reject, "equal at the fault
   corners") holds under either semantics. I could not execute the evaluator
   to settle the mechanism (no builds permitted); the recorded net-relation
   claim is what the rubric requires and it stands.

## 8. What I did NOT check

- The unit's other four language lanes (.pascard/.abas/.karda/.clog) and
  their SOURCE.md/LIMITATIONS.md/VERIFICATION.md sections — out of scope for
  this cabol-cell review; their dossiers are separate.
- Semantic execution of the artifact (pluc/CEK) — impossible without builds;
  fidelity was established by full static trace of every arm against the
  source and Merkling, plus the numeric null-hash check. The sliceByteString
  totality question in note 3 is the one place this leaves mechanism (not
  verdict) unsettled.
- Whether `_build/install/default/bin/cabol` is current versus the base commit
  (no builds allowed; symlink mtime Sep 29 04:20 recorded). The recorded
  diagnostic matches the style guide's documented LOCK-rejection shape, which
  is the expected pre-lock behavior at this base.
- Wave-level controller claims ("70/70 provenance_ok") — I verified this
  unit's source sha256 only.
- Campaign ledgers (coverage.jsonl, review-log.jsonl, …) — not read; the
  lane-id convention was derived from accepted artifact headers directly.
- Merkling.scala's own sha256 (dependency context, not the pinned source of
  record for this row; its content at the pinned tree was read in full).

## 9. Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact> <corpus source>` → both match the ask's pins
   (0a425376…, 56150c73…).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol
   lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   → e04afa5e…, 454ed2ab… (style-guide pins hold).
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1; first
   diagnostic `error: [CABOL-SYNTAX-ERROR] …cabol:453:36`; `Error: Unknown
   keyword '0'` at 453:36 (§5).
4. python3 hashlib: NullHash2/4/8 derivation == Merkling.scala literals
   (§1).
5. grep static-check reproduction: IF 43 / END-IF 43; EVALUATE 2 /
   END-EVALUATE 2; PERFORM VARYING 4 / END-PERFORM 4; 16 distinct PERFORM
   paragraph targets (all defined); 10 CALLs; 0 tabs; C-family operators only
   in comments; max code line 69; 12 A1 keys single-line in order; strict
   WS-declaration audit clean.
6. Read-and-verify of every banner/compiler citation: GRAMMAR §6 catalogue
   lines 204-216; transform_expr.ml:1173/:1203; transform.ml:2893-3008 and
   4155-4172; parser.mly:1640; blaster fixture :35 (+3 more REPLICATE-BYTE
   fixtures); corpus attestations CU-085/CU-087/CU-060/CU-111/CU-228/CU-213/
   CU-024/CU-110 at the cited lines; lane-id survey across W5 artifacts;
   purpose-token comparison against CU-085/CU-087/CU-228.
7. Full read of the 1411-line artifact and the 308-line source (+206-line
   Merkling dependency); arm-for-arm trace summarized in §1.

— reviewer GLM-5.3, 2026-09-29
