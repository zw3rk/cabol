# Senior review — W4 round 2 (FINAL) — CU-088-linked-list x cabol

**Verdict: ACCEPT** (recorded **accepted-pending-route**: a6_confirmed = true and the
base-commit route rejects the locked surface, reproduced and logged below). Round-1's
single blocking finding and its minor honesty finding were both applied exactly; my
afresh pass over all six rubric classes found no blocking defect and no fabricated or
dishonest evidence. One non-blocking fidelity observation (O-1) is recorded below for
the controller with its one-line hardening; it does not gate acceptance.

**a6_confirmed: true.** Every locked-surface form the artifact uses is
authority-sanctioned (LOCK verbatim family, accepted W3/pilot precedents CU-017 /
CU-053 / CU-084 / CU-092 / CU-213, GRAMMAR §5:147, base-commit CALL registry — each
verified by me this session), and the pre-lock parse rejection is reproduced and
logged (exit 1, `236:36`, at the LOCK-shaped `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`
line — the same failure class and column as the style guide's documented LOCK
rejection at `10:36`).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-28 (campaign round date). Campaign base commit:
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W4 review round 2 (campaign plan
  T-21/L-5 — second and final revise round).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.cabol`
  (sha256 `bd8cdb44159b8628d3a5291d80eb8a331e675f2e5bf2e92f5a7cd8c3cfed12b5` —
  re-hashed by me, matches the ask; 432 lines).
- Source of record: `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/linked-list.ak`
  (sha256 `987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095` —
  re-hashed by me, matches the ask; read IN FULL, 2023 lines, read-only, never
  executed).
- Round-1 dossier: `reviews/w4-r1/CU-088-linked-list-cabol/REVIEW.md` (REVISE; F-1
  blocking, F-2 minor) — read in full; corrections audited below on the current
  bytes.
- Authorities used: REVIEW-RUBRIC.md; `sections/cabol.md` (CBL-01..CBL-30); LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol` (sha256 re-verified by me =
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`, the style-guide
  pin); GRAMMAR §5:145-147; base-commit CALL registry in `src/cps/transform.ml` /
  `transform_v3_helpers.ml` (read-only); acceptance statuses from
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only).

---

## Part 1 — Round-1 corrections audit (on the current bytes)

### F-1 (blocking, class 1+2): the Maybe-datum decode bound payload arity on a plain `USAGE DATA` slot → **applied-exactly** (option (b), the CU-213 peel style)

Round 1 offered two sanctioned renderings. The artifact took (b) exactly:

- Declaration: round 1 prescribed `05 WS-ELEM USAGE DATA.` in `01 WS-BINDS` —
  present at `CU-088-linked-list.cabol:223`, column- and spelling-identical to the
  CU-213 WS-BINDS shape I compared against (`CU-213…cabol:357-359`).
- Arm: round 1's exact rendering was `EVALUATE MATCHING SPENDING-DATUM` /
  `WHEN CONSTR 0 (WS-ELEM)` + two `CALL "data-constr-field-data" USING WS-ELEM 0|1`
  peels — present verbatim at `:353-358`; `03 SPENDING-DATUM USAGE DATA.` kept plain
  at `:282`; "the rest of the arm is unchanged" is also true (steps 4-6, `:360-403`,
  are the round-1 arm with only the level words re-stated). `data-constr-field-data`
  is attested at `CU-213…cabol:489-490` (verified by me) and registered in the
  base-commit compiler (`src/cps/transform.ml:3643`, lowering read at `:2975-2990`).
- Banner + LIMITATIONS naming the matched level: round 1 required the banner and the
  LIMITATIONS cabol section to name the level actually matched. Banner `:270-281`
  now states the wrapper-level match ("The EVALUATE matches at the wrapper level,
  the CU-213 peel style: WHEN CONSTR 0 binds Just's single payload — the Element
  envelope Constr 0 [ElementData, Link]; the envelope's two fields are peeled …
  Nothing is Constr 1 and falls to WHEN OTHER, which rejects"), step-3 comment
  `:345-352` restates it inside the procedure, and LIMITATIONS.md:18 is a new
  decode-level entry ("…matches at the wrapper level, CU-213 peel style — WHEN
  CONSTR 0 binds Just's single payload … Nothing, a missing datum, or any other
  shape falls to WHEN OTHER and rejects. (The reviewer's alternative … was
  sanctioned but not taken.)"). All three accurately describe the current bytes.

The WHEN OTHER mechanism now rejects Nothing (`:404-406`,
`"ELEMENT DATUM IS REQUIRED"`), matching the banner's stated mechanism.

### F-2 (minor, class 4): LIMITATIONS attestation citations over-claimed → **applied-exactly**

Round 1 asked the sentence to be restated with: INSPECT-on-mint attested in CU-092
(with `CURRENT-POLICY-ID`); EVALUATE inside a PERFORMed paragraph attested in
CU-017; `FOR ANY ASSET OF <WS-identifier>` a first use sanctioned by GRAMMAR
§5:147's generic `<identifier>`, unattested. LIMITATIONS.md:24 now reads exactly
that ("INSPECT-on-mint is attested in accepted W3 artifact CU-092 (with
`CURRENT-POLICY-ID`); EVALUATE MATCHING inside a PERFORMed paragraph is attested in
accepted pilot artifact CU-017; `FOR ANY ASSET OF <WS-identifier>` is a first use —
sanctioned by GRAMMAR §5:147's generic `<identifier>`, unattested by any accepted
artifact."). I independently re-verified all three parts true:

- `grep -n 'MINT-VALUE\|INSPECT' CU-092…cabol` → `:152`
  `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` and `:183-185`
  `INSPECT MINT-VALUE TALLYING … OF CURRENT-POLICY-ID.`; CU-092 = "ACCEPT (W3
  round 2, FINAL)" per coverage.jsonl.
- `grep -n 'PERFORM VALIDATE\|EVALUATE MATCHING' CU-017…cabol` → main
  `EVALUATE MATCHING REDEEMER` at `:118` PERFORMs VALIDATE-DEPOSIT/CANCEL/COMPLETE,
  each containing `EVALUATE MATCHING ESCROW-DATUM` (`:141/:154/:175`); CU-017 =
  "ACCEPT (pilot round 2 … final round)".
- Corpus-wide `grep -rn -A2 'TALLYING' …/*/*.cabol | grep 'OF '` → every prior use
  is `OF CURRENT-POLICY-ID.` (CU-020 ×2, CU-092, CU-108, CU-201, CU-203, CU-227);
  CU-088's `OF WS-LIST-POLICY` (`:295`) is the only WS-identifier use — first use,
  as disclosed. GRAMMAR §5:147's production
  `FOR ( <identifier> | ANY ASSET OF <identifier> | ALL <identifier> )` sanctions
  the generic identifier (read by me).

---

## Part 2 — Fresh-eyes findings (new this round)

### O-1 (class 1, NON-BLOCKING): the peel does not re-check the Element envelope's constructor tag

`WHEN CONSTR 0 (WS-ELEM)` + `data-constr-field-data USING WS-ELEM 0|1` (`:353-358`)
extracts the two Element fields without verifying `WS-ELEM`'s own tag is 0. The
source's decode is `expect Element { data, link }` (`linked-list.ak:1253`), which
requires Constr 0 exactly. I read the base-commit lowering
(`src/cps/transform.ml:2918-2990`): the walker runs `PUnConstrData` then
PHeadList/PTailList, so a non-Constr payload or a short field list **errors
fail-closed**; the only residual is a Constr k≠0 payload with ≥2 fields, whose
field 0 has tag ∈ {0,1} — such an attacker-crafted malformed datum would pass the
decode (still gated by no-mint, census == 1, role equality, link equality, and on
the Root role by the == 1 custody sums). Net: a one-bit decode weakening on a
corner state the source rejects.

Why non-blocking: (i) this is byte-for-byte the rendering round 1's F-1 correction
(b) prescribed and called sanctioned — the revise lane was instructed to apply it
exactly, and did; adding a tag check would have been a deviation; (ii) LIMITATIONS
:18 describes the actual mechanism accurately ("the two fields are peeled with
data-constr-field-data inside the arm") — the level and mechanism are recorded, not
silent; (iii) the corner requires a malformed datum already parked at the script
address and gains nothing the recorded gaps (singleton value legs, node namespace
legs) do not already bound. Hardening, should the controller want it, is one line
plus one guard: `CALL "data-constr-tag" USING WS-ELEM RETURNING <tag>` +
`IF <tag> IS NOT EQUAL TO 0 REJECT …` before the peels (both forms attested at
`CU-213…cabol:416` and `:489-490`). Recorded for the controller; it does not gate
this verdict.

### O-2 (process note, no artifact defect): the 235:36 → 236:36 diagnostic shift

The ask quotes VERIFICATION.md's first diagnostic at `235:36`; the current
VERIFICATION.md records `236:36` (re-gated post-revise), and my own reproduction at
the current bytes gives `236:36`. The shift is the one line the revision inserted
before the `01 SCRIPT-CONTEXT` declaration (the new `05 WS-ELEM` at `:223`); the
failure class and column are unchanged (same `TAG 0` form, same `Unknown keyword
'0'`). VERIFICATION.md matches reality; the ask's quote is the round-1-era position.
The ledger row (read-only) carries the stale `diagnostic` `235:36` alongside the
updated `parse_diag` `236:36` — controller-owned; I did not touch any ledger.

### O-3 (idiom note, inherited, no finding): `PIC 9(2)` tally width

`WS-MINT-HITS PIC 9(2) VALUE 0` (`:211`) wraps at 100 asset entries; the update
arm's no-mint gate would read a wrapped 00 on a pathological ≥100-distinct-asset
mint under the list policy. This is the accepted exemplar idiom's own property
(CU-092:135 `05 WS-ASSET-COUNT PIC 9(2) VALUE 0.`, W3 r2 FINAL ACCEPT; CBL-22 —
PIC conventions follow the exemplars), inherited unchanged. Record only; not a
CU-088-specific defect.

---

## Part 3 — The six rubric classes (scored afresh)

**1. Fidelity (blocking) — clean (O-1 recorded, non-blocking).**

- Subject selection (CBL-29): the source is a library with no validator; the
  artifact renders the library's own fixed spend-side policy — the two `spend_for_*`
  helpers the usage guideline (`linked-list.ak:33-35`) mandates as the only
  spend-script branches — as the two redeemer arms, and records the mint-side
  structural half (init 519 / deinit 575 / insert_* 648/676 / append 720 / prepend
  829 / remove 913 / fold_from_root 1067, scanners 1552/1627) as a gap at a
  different ScriptInfo constructor (LD-C3). The rubric's sanctioned dual-purpose
  pattern: expressible purpose translated, other half honestly recorded (banner
  `:40-51`, `:121-131`; LIMITATIONS `:9-10`). The source's split quote
  (`linked-list.ak:38-42`, cited as 36-40) is quoted verbatim and correctly.
- Structural arm = `spend_for_adding_or_removing_an_element` (`:1193-1198`):
  `INSPECT MINT-VALUE TALLYING WS-MINT-HITS FOR ANY ASSET OF WS-LIST-POLICY` +
  `IF WS-MINT-HITS IS LESS THAN 1 REJECT` (`:293-321`) is exact for
  `!(assets.tokens(tx_mint, policy) |> dict.is_empty)`, with the no-empty-token-maps
  serialization note disclosed (banner `:56-58`).
- Update arm legs vs `spend_for_updating_elements_data` (`:1216-1314`): mint-free
  flag `:1237` → `WS-MINT-HITS IS NOT EQUAL TO 0` reject (`:328-331`) ✓; index/outref
  selection `:1217-1219` → spending-boundary input + census==1 first-at-script
  output, disclosed as stronger-and-different (banner `:160-168`, LIMITATIONS `:17`)
  ✓; Element decode `:1253` → Maybe-wrapper match + peel + WHEN OTHER Nothing
  rejection (now at the correct level; O-1 is the residual tag bit) ✓; role
  preservation `:1273-1296` → tag equality with Root=0/Node=1 (`:363-372`, `:396-403`)
  ✓; link preservation `:1269` → `data-equals` (`:378-386`) ✓; root-key leg
  `:1277-1278` + NFT preservation `:1268` → custody sums == 1 both sides, disclosed
  as an address-keyed proxy (banner `:107-112`, `:388-416`; LIMITATIONS `:12-14`) ✓;
  node-namespace legs `:1296-1298`, singleton value legs `:1249-1264`, ref-script
  rejection `:1484`, full-address/staking `:1969`, callbacks — all recorded gaps
  (LIMITATIONS `:12-16`), matching my independent full source read ✓.
- Placeholder instantiations (list policy, own script hash, root key) follow
  CBL-30(3) `VALUE SPACES` with the fail-closed posture stated per CBL-28(b)
  (banner `:73-105`, `:177-192`; LIMITATIONS `:21`). I traced the fail-closed logic
  myself: unresolved WS-LIST-SCRIPT → census 0 ≠ 1 rejects all updates; unresolved
  WS-ROOT-KEY → custody sums ≠ 1 reject the root branch; unresolved WS-LIST-POLICY →
  structural arm rejects (0 hits) while node-branch updates lose the no-mint gate —
  exactly the scoped claims at banner `:189-192`.
- I spot-verified the banner's source line citations against my full source read
  (460-463, 470-473, 197-203, 33-42, 110-112, 125, 169-177, 186-195, 219-237,
  407/422/436, 515-518, 519, 523/578, 575, 59-61, 75-78, 648, 676, 720, 829, 883,
  913, 918, 1067, 1072, 1193-1198, 1216-1219, 1223, 1237, 1239-1242, 1249-1264,
  1253, 1266-1269, 1273-1296, 1296-1298, 1322-1458, 1343/1396/1425, 1484, 1486,
  1552, 1627, 1969) — all accurate.

**2. Surface legality (blocking) — clean.**

- LINKAGE shapes are LOCK's verbatim family: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` /
  `02 TX-INFO USAGE DATA TAG 0.` / `02 REDEEMER USAGE DATA.` /
  `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` /
  `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` — LOCK
  `:10-11, 31-37`; the 16 TxInfo FILLER/MINT-VALUE slots match LOCK's positions and
  order (mint at slot 5, `:241-258` vs LOCK `:12-29`).
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` — CU-092:152 identical
  (accepted W3 r2 FINAL).
- `INSPECT … TALLYING … FOR ANY ASSET OF <identifier>` — GRAMMAR §5:145-147 (read);
  the WS-identifier OF-clause is the accurately-disclosed first use (LIMITATIONS
  :24; my corpus-wide grep: all seven prior uses are `OF CURRENT-POLICY-ID`).
- All six CALL spellings are in the base-commit compiler registry (read-only
  greps): `count-tx-outputs-at-script` (`transform.ml:3618`, match sites `:1397,
  1639`), `sum-input-value-at-script` (`:3617`, `:1503`), `sum-output-value-at-script`
  (`:3625`, `:1512/:1535`; three-arg form documented at
  `transform_v3_helpers.ml:2841`), `read-output-datum-field-data` (`:3628`),
  `data-constr-tag` (`:3640`), `data-constr-field-data` (`:3643`), `data-equals`
  (`:3644`) — and all are attested with the same USING/RETURNING arities in accepted
  artifacts (CU-213 `:416/:453/:463/:470/:480-490`; CU-053 `:245/:253`).
- The revised decode composition is exactly CU-213's accepted peel (plain
  `USAGE DATA` Maybe slot, `WHEN CONSTR 0 (single-bind)`, peel + tag dispatch
  inside): CU-213 `:405-431` (compared in full). Empty-binder redeemer arms —
  CU-092 `:194-198` identical. EVALUATE inside a PERFORMed paragraph — CU-017
  `:118-127/:141/:154/:175`. Nested IF/ELSE tag dispatch inside a WHEN arm — CU-213
  `:417-431`.
- `01 WS-BINDS. 05 … USAGE DATA.` in WORKING-STORAGE — CU-213 `:357-359`
  column-identical (compared with cat -A). `PIC X(28) VALUE SPACES` placeholders —
  CBL-30(3), CU-084 `:50`; `PIC S9(18) USAGE COMP-5` counters — CBL-22; `PIC 9(2)
  VALUE 0` tally — CU-092 `:135`.
- CBL-01 four divisions + `END CONTRACT CU-088-LINKED-LIST.`; CBL-02 fixed columns
  (my column script: col-7 `*` comments only, Area A headers at col 8, record steps
  01@8/02@11/03@14/04@17/05@11 matching LOCK and CU-213, no tabs); CBL-04 no
  `SCRIPT-PURPOSE.` on the tagged LINKAGE with `* purpose: spending` in the banner
  (`:8`); CBL-05 `COMPILER-TARGET. CARDANO-UPLC-V3.`; CBL-06
  `PROCEDURE DIVISION USING SCRIPT-CONTEXT.`; CBL-07 ACCEPT last (`:309`), eight
  distinct REJECT literals; CBL-13 word relationals only; CBL-14/15 WHEN OTHER on
  both EVALUATEs (`:304-307`, `:404-407`); CBL-20 verb-noun paragraphs and
  unit-derived CONTRACT-ID; CBL-23 comment discipline (`*>` tails = LOCK `:12-13`);
  CBL-24 single self-contained file, no imports/COPY/UPLC/host code (A7 ✓). No
  minting FC04 forms, no pragma composition issue (spending artifact).

**3. Idiomaticity (quality) — clean.** Reads like the canonical set and the accepted
corpus: numbered policy-step comments, the CU-053/CU-213 census-then-probe idiom,
WS- naming, banner depth in the CU-213 style, LOCK-shaped LINKAGE. `TX-ID`/
`TX-INDEX` declared but unreferenced — LOCK's own exemplar shape (`:36-37`). The
two grammar-first/precedent-first items (WS OF-clause; EVALUATE in a PERFORMed
paragraph) are accurately disclosed in LIMITATIONS `:24`. No rewrite suggestions.

**4. Honesty (blocking) — clean.** Audited every testable claim in SOURCE.md and
LIMITATIONS.md (cabol sections):

- SOURCE.md: row id CC-0088, repo/pin/path/sha256/license/base/date/lane all match
  reality (hashes re-computed by me); "Purpose (header): spending" matches the
  artifact banner `:8`. ✓
- LIMITATIONS.md cabol `:9-21`: every gap entry corresponds to a real
  expressibility boundary I verified against the source and the style guide (CBL-25
  no user functions/parameterized subroutines, no dynamic-count loops, no
  asset-name reads; LD-C3 one purpose per LINKAGE); the CBL-28 net-acceptance
  relation is present and its fail-closed claims traced (class 1 above). The new
  decode-level entry `:18` describes the actual mechanism accurately. ✓
- LIMITATIONS `:24` attestation citations — now accurate, each re-verified by me
  (Part 1/F-2). ✓
- VERIFICATION.md: reproduced exactly (Part 4). ✓
- No overstated fidelity claim, no missing limitation, no fake verification data.
  O-1 is a nuance inside a recorded mechanism, not an honesty break.

**5. License/provenance (blocking) — clean.** The artifact header (`:1-12`) carries
unit id, corpus row, repo, pinned commit, source path, source sha256, license MIT,
base commit, date 2026-09-28, lane `w4-cu-0088-cabol` (CBL-30(2) unit-based form),
and `reviewer: queued (a senior review is pending; you never self-accept)` — the
queued-plus-prose form, correct for an artifact pending this round's verdict per the
round-2 law. MIT matches the corpus row; no GPL/AGPL hygiene issue. The ledger
(read-only) records the round-1 review (`reviewer: glm-5.3/w4-r1/…`, "REVISE (W4
round 1)") and already carries the revised artifact hash
`bd8cdb44159b8628d3a5291d80eb8a331e675f2e5bf2e92f5a7cd8c3cfed12b5` with the
re-gated `parse_diag` `236:36`. A1/A8 ✓.

**6. Parse evidence (blocking) — clean.** VERIFICATION.md records the command form,
exit 1, mechanical state `parse-rejected-route-prelock` ("re-gated post
w4-r1-revise 2026-09-28"), and the first diagnostic — all reproduced by me at the
current bytes (Part 4). A5 ✓; A6 confirmed (header).

---

## Part 4 — Checks run (all executed by me in this session)

1. `shasum -a 256` on the artifact → `bd8cdb44159b8628d3a5291d80eb8a331e675f2e5bf2e92f5a7cd8c3cfed12b5`
   (matches ask); on the source → `987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095`
   (matches ask); on LOCK → `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
   (matches the style-guide pin). Dossier inputs hashed into SHA256SUMS.
2. Parse gate reproduced from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.cabol`
   → **exit 1**, `error: [CABOL-SYNTAX-ERROR] …CU-088-linked-list.cabol:236:36`,
   first diagnostic line `…CU-088-linked-list.cabol:236:36: …Syntax error`
   (`Error: Unknown keyword '0'` at `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`,
   artifact `:236`) — identical to VERIFICATION.md's recorded exit/state/diagnostic,
   and the same failure class/column as the style guide's documented LOCK rejection
   (`10:36`, same `TAG 0` form).
3. Full read of `linked-list.ak` (2023 lines), the artifact (432 lines), the three
   companions, the round-1 REVIEW.md, the rubric, `sections/cabol.md`, and LOCK;
   ~40 banner/limitation line-citations spot-verified against the source.
4. Read-only greps of the base-commit CALL registry (`src/cps/transform.ml`,
   `src/cps/transform_v3_helpers.ml`) for all seven CALL spellings used (six
   distinct + repeat), plus a full read of the `data-constr-tag` /
   `data-constr-field-data` lowering (`transform.ml:2893-2990`) for O-1's
   fail-closed semantics.
5. Precedent attestations read in full or grepped: CU-213 `:400-500` (peel, CALLs,
   WS-BINDS columns via cat -A), CU-092 `:152/:183-185/:194-199` (MINT-VALUE,
   INSPECT, empty-binder arms, PIC 9(2) tally), CU-017 `:117-175`
   (IS NOT OMITTED guard; EVALUATE in PERFORMed paragraphs), CU-053 `:245/:253`
   (data-equals).
6. Acceptance statuses from `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   (read-only): CU-017, CU-084 "ACCEPT (pilot round 2 … final round)"; CU-053,
   CU-092, CU-213 "ACCEPT (W3 round 2, FINAL)"; CU-088 cabol row "REVISE (W4
   round 1)" with the revised hash and `parse_diag` 236:36.
7. Corpus-wide `TALLYING … OF` survey over all 24+ corpus `.cabol` artifacts:
   every prior OF-clause is `CURRENT-POLICY-ID`; CU-088 is the first
   WS-identifier use (as disclosed).
8. GRAMMAR §5:140-155 read (INSPECT production at §5:145-147).
9. Column-discipline script over the artifact (col 1-6 blank, col 7 blank-or-*,
   Area A headers, record-level histogram 01@8/02@11/03@14/04@17/05@11, no tabs),
   cross-checked against LOCK and CU-213 with cat -A on the revised lines
   (`:222-225`, `:270-282`, `:353-358`).
10. Fail-closed placeholder trace (class 1 above) on the current procedure text.

## Part 5 — What I did NOT check

- The four sibling artifacts (pascard/adabasic/karda/cardalog) beyond their
  coverage.jsonl rows, and the controller's cross-language reconciliation for
  CU-088 (CBL-29 consistency across the unit) — outside this cell's scope; the
  pascard/adabasic purpose-token divergence is visible in SOURCE.md and is the
  controller's call.
- Campaign ledgers beyond read-only acceptance/diagnostic lookups
  (`coverage.jsonl`); the stale `diagnostic` field (235:36) in CU-088's ledger row
  is controller-owned and untouched (O-2).
- Compile/runtime semantics beyond the parse gate (dune build/make are prohibited;
  the locked surface is pre-lock-rejected anyway) — including whether the
  `EVALUATE MATCHING` matcher enforces exact binder arity against a Constr payload
  (pre-lock, unobservable at this pin; folded into O-1's nuance class) and the
  `#151` VALUE-literal compiler note (taken on the style guide's CBL-30(3) record).
- `linked_list/internal.ak` helpers and `singular_utxo_indexer` — imports outside
  the pinned source path; verified only as cited at the linked-list.ak usage sites.
- Whether the post-lock route accepts the artifact.

## Verdict restated

**ACCEPT — accepted-pending-route (a6_confirmed = true, route rejects as
documented).** Both round-1 corrections were applied exactly (F-1 via the
prescribed CU-213 peel rendering; F-2 via the accurate citations, each re-verified
true by me). The afresh pass found no blocking defect in any of the six classes and
nothing dishonest; O-1 is recorded as a non-blocking observation with its one-line
hardening for the controller. This verdict is FINAL at round 2 under L-5.
