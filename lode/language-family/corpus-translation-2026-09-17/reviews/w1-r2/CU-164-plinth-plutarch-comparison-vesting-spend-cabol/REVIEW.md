# Senior re-review — CU-164-plinth-plutarch-comparison-vesting-spend × cabol (W1, round 2, FINAL)

**VERDICT: ACCEPT** — both round-1 revise findings (F-1, F-2) are applied
**exactly**; the six rubric classes pass with zero blocking findings; no new
findings. **a6_confirmed: true** — every locked-surface form the artifact uses
is authority-sanctioned and the route rejection is independently reproduced and
logged. Recordable by the controller as **accepted-pending-route** (rubric §5,
plan A6; route `parse` rejects at `103:36` on the sanctioned locked LINKAGE
boundary; re-verify at the wave integration gate per HARNESS.md). Per the
final-round verdict law, REVISE was available only for a specific exact
last-round correction and REJECT only for fabrication or an artifact that
still cannot pass — neither case obtains.

## Reviewer identity

- Model: **GLM-5.3-Flash** (Z.AI individual coding plan, the session model),
  fresh context — **interim reviewer per the user's 2026-09-23 directive**
  while the qwen3.8-max quota is exhausted (resets 2026-10-04 16:00 UTC).
  This is NOT a qwen3.8-max review. Same review laws apply (AGENTS.md
  2026-09-23 substitution): fresh context, reviewer never the author,
  evidence-backed verdict; per plan §7 the corpus plan's original pairing was
  GLM workers + GLM senior reviewers, so same-family review here is the
  plan's own design.
- **Dossier provenance note:** this dossier replaces earlier `REVIEW.md` +
  `SHA256SUMS` files found already present in this directory (written earlier
  on 2026-09-24, naming qwen3.8-max as reviewer). Reviewer provenance for
  this window is GLM-5.3-Flash per the 2026-09-23 directive; every claim in
  THIS dossier was re-derived and re-run in THIS session and stands
  independently of the replaced files.
- Identity date given by the task: 2026-09-22; the checks below were executed
  on system date **2026-09-24**.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (re-verified this session: `git cat-file -t` → `commit`, dated
  2026-09-18 20:58 +0900). Branch not switched.
- Round: W1 **RE-REVIEW round 2** (campaign plan T-21/L-5, FINAL revise round)
  after controller-applied round-1 corrections; revise commit `fccd5ef18`.
  Round-1 dossier:
  `reviews/w1-r1/CU-164-plinth-plutarch-comparison-vesting-spend-cabol/REVIEW.md`
  (qwen3.8-max, verdict REVISE, findings F-1/F-2, both class 5). Rubric:
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Bias control (plan §9): the translator's self-report is not in the repo and
  was not requested or reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md
  were treated exclusively as claims to audit; none was credited as proof.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.cabol`
- sha256 `0f95312ada53cb4da91a33b5dd629d081fbfdce5f910ed33116d3e159d148b73`
  — **verified** this session with `shasum -a 256`; matches the task pin **and**
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:162` `artifact_sha256`
  (read-only grep).
- 162 lines; `git status --porcelain` on the unit directory is **empty** →
  reviewed bytes = committed bytes (last touched by `fccd5ef18`).
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Vesting/Contracts/Vesting.hs`
  — read **in full** this session (252 displayed lines); sha256
  `ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5`
  **recomputed**, matches the row pin, artifact header line 6, and SOURCE.md:9.

---

## Round-1 correction verification (first, per task law)

Round-1 pinned bytes: sha256
`499620e9fb2f54cddbd66aa097162164a615445fb459102f4b7596e5be89bb9e`
(round-1 dossier, "Artifact under review"). Recovered from history and re-hashed:

```
$ git show 6697c680e:examples/…/CU-164-…-spend.cabol | shasum -a 256
499620e9fb2f54cddbd66aa097162164a615445fb459102f4b7596e5be89bb9e   ✓ = r1 pin
$ git show 6697c680e:<artifact> > /tmp/cu164-cabol-r1.cabol
$ diff /tmp/cu164-cabol-r1.cabol examples/…/CU-164-…-spend.cabol ; echo $?
11c11
<       * lane: w1-cc-0164-cabol
---
>       * lane: w1-cu-164-cabol
22a23,26
>       * Variant record (W1-selection.md row 12): the repo's Plinth
>       * twin src/Vesting/Contracts/VestingPlinth.hs (same commit) is
>       * the unselected variant; this artifact translates only the
>       * row-pinned Plutarch source Vesting.hs.
85c89
<        AUTHOR. "W1-CC-0164-CABOL".
---
>        AUTHOR. "W1-CU-164-CABOL".
diff exit: 1
```

- **F-1 applied exactly:** artifact:11 now `* lane: w1-cu-164-cabol`
  (round-1's exact correction string), and the recommended AUTHOR alignment
  landed at artifact:89 (`AUTHOR. "W1-CU-164-CABOL".`, shifted +4 by F-2).
  Ledger cross-check (read-only): `coverage.jsonl:162` records
  `"lane": "w1-cu-164-cabol"` for this unit/language — header and ledger now
  agree, satisfying CBL-30(2) (sections/cabol.md:359-367: lane ids unit-based,
  matching coverage.jsonl; CC-row-based form retired).
- **F-2 applied exactly:** the four col-7 banner lines at artifact:23-26 are
  **verbatim** the round-1 suggested text, inside the identification banner.
  Factually verified: `waves/W1-selection.md:67` is the CU-164 row (first
  cell `12`) and instructs "pick the Plutarch main source, **record the
  Plinth twin as variant**"; the twin exists in the pinned checkout
  (`…/e21532661107/src/Vesting/Contracts/VestingPlinth.hs`, 9161 bytes,
  `ls -la` this session).
- **Nothing else changed:** the diff above is the complete delta — two
  header/banner edits, zero body (DATA/PROCEDURE) changes, matching round-1's
  closing law ("no body change is requested or permitted by these findings").

---

## Class 1 — Fidelity: PASS

The revision touched only header/banner comment lines (diff above), and I
re-verified the load-bearing claims against the sources at first hand rather
than inheriting either dossier's conclusions:

- **Line-citation audit against the full source read:** ctx decomposition
  161-167 ✓; `PSpendingScript` 169 / `_ -> perror` 251 ✓; `PDJust` 171 /
  `PDNothing -> perror` 250 ✓; datum 4 fields 178-188 ✓; `pmustBeSignedBy`
  usage 199 / def 115-121 ✓; `PRelease` decode 209 ✓; `pfindOwnInput` 36-44 ✓;
  `pgetLovelaceAmount` 52-64 ✓; `contractAmount` 207-208 ✓; `released` 213 ✓;
  `releaseAmount` 214-220 + `plinearVesting` 143-153 ✓;
  `declaredAmount #== releaseAmount` 241-242 ✓; payment leg 243-246 with
  credential folds 67-99 and fee 212 ✓; continuation leg 223-238 (helpers
  `pgetOutputsByAddress` 101-113, `pgetOutputDatum` 131-137) ✓;
  `pgetEarliestTime` 123-129, usage 211 ✓; final `pcheck` conjunction
  239-247 ✓.
- **Wire shapes re-derived, not trusted:** `src/Vesting/Types/VestingState.hs`
  sha256 `9d1a79aad655…ec59` recomputed (= LIMITATIONS.md:32's disclosure,
  which honestly states the sibling is outside the row-pinned hash);
  `PlutusTx.asData` single-constructor `VestingDatum` with exactly
  beneficiary/startTimestamp/duration/amount (VestingState.hs:24-34) and
  `data VestingRedeemer = Release Integer` (:40-45); Plutarch twins
  `PVestingDatum` / `PRelease` both `DeriveAsDataStruct` (:51-78) → datum =
  `Constr 0 [pkh, int, int, int]`, redeemer = `Constr 0 [int]`, exactly as
  banner:28-35 states. Test-builder evidence re-verified by exact lines in
  `test/Vesting/Test/Vesting.hs`: 64-71 `defaultDatum` ✓; :118
  `redeemer = Release declaredAmount` ✓; :127 `withInlineDatum` on the spent
  input ✓; :149 `withTxOutInlineDatum` on the continuation output ✓;
  :656-657 `neginf_range_nonzero_claim` / `posinf_range_nonzero_claim` both
  `assertFails` ✓.
- **Expressed legs vs recorded gaps:** the three expressed legs (datum
  presence :148, redeemer tag-0 decode :149-150, beneficiary signature
  :151-153) are exactly the expressible subset; the five gap groups in
  banner:43-68 match LIMITATIONS.md cabol §1-§6 (LIMITATIONS.md:25-30), each
  re-derived above. No dead `COMPUTE` was emitted for the vesting formula —
  the disclosed rationale (banner:50-56: its only consumer
  `declared == releaseAmount` depends on the inexpressible `contractAmount`)
  is sound; rendering an unenforced computation would misstate policy
  (honesty class 4 favors the omission, and it is disclosed at
  LIMITATIONS.md:27).
- **txEarliestTime deviation record is sound:** source `_ -> 0` on a
  non-finite lower bound (Vesting.hs:129) feeds `plinearVesting`, whose
  `timestamp #< startTimestamp → 0` arm (:147-148) makes `releaseAmount`
  computable and the nonzero-claim equality (:241-242) fail — exactly what
  the repo's own tests assert (:656-657). Banner:65-72 and LIMITATIONS.md:30
  record it as moot under fail-closed; accurate.
- **Purpose (A9), never swapped:** `* purpose: spending` (header:8); TAG 1 on
  SPENDING-INFO (:125) is the sole purpose declaration; `grep -c
  "SCRIPT-PURPOSE"` → **0** — required on the tagged linkage (LD-C3, PHASE8
  HTML:584: "TAG 1 on SPENDING-INFO is the one purpose declaration";
  "SCRIPT-PURPOSE cannot accompany this linkage description"). Single-purpose
  spending source, so no dual-purpose recording question arises.
- **No invented strengthening (CBL-26):** no time gate added (no
  `VALIDATE TIME-RANGE` in the body; the source states no independent time
  conjunct) and the signature leg is spelled exactly as the source's, not
  tightened.
- **Posture (CBL-28(b), banner:74-85):** fail-closed is the correct rung on my
  own reading — the legs that condition the source's acceptance
  (`declared == releaseAmount`, the ADA identity, the continuation output)
  are exactly the inexpressible ones; accepting after the signature leg alone
  would let the beneficiary drain the whole contract UTxO with any declared
  amount at any time — strictly weaker than the source, squarely CBL-28(b)'s
  "accepting would authorize unverified state transitions"
  (sections/cabol.md:330-345). The LIMITATIONS-flagged alternative (rung (a)
  accept-after-signature, LIMITATIONS.md:34) is rejected for that reason.
- **Net acceptance relation verified against the artifact text:**
  `grep -c ACCEPT` → **0**; every path rejects (three distinct
  `REJECT BECAUSE` literals :154-155/:157/:160 plus the LD-C3 boundary
  rejection), so "strictly STRONGER than the source — accepts nothing the
  source accepts" (banner:78-82; LIMITATIONS.md:31) is accurate, and CBL-28's
  mandatory net-relation sentence is present.

No silent simplification; no unrecorded dropped literal; no inverted branch.

## Class 2 — Surface legality: PASS (A3 judged by sanction, not by route)

Authorities re-verified by hash this session: LOCK
`test/family/locked_fc01/family_vesting_claim.cabol` =
`e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` ✓
(= sections/cabol.md:7 pin); PHASE8-DESIGN-ACTIONS.html =
`454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` ✓ pin.
sections/cabol.md (CBL-01..CBL-30 incl. v1.1), LOCK, FC01 and FC05 ref.cabol
all read in full this session.

| Artifact form (line) | Sanction |
|---|---|
| Four divisions in order + `END CONTRACT CU-164-VESTING.` (:87-162) | CBL-01; LOCK:1-5,55 |
| Fixed columns: Area A col 8, statements col 12+, comments col 7, **0 tabs** | CBL-02; re-audited mechanically this session (Checks run #5) |
| `CONTRACT-ID.` / `AUTHOR. "<lit>".` / `DATE-WRITTEN. "<date>".` + col-7 A1 banner (:1-12, :88-90) | CBL-03; FC01:2-4; long form FC05:6-32 |
| No `SCRIPT-PURPOSE.` on tagged LINKAGE; purpose in banner (:8) + TAG 1 (:125) | CBL-04; LD-C3 verbatim (PHASE8 HTML:584) |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (:94) | CBL-05; LOCK:5, FC01:12 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + `VALIDATE-VESTING.` (:138-139) | CBL-06 (LOCK:45-46); paragraph name per CBL-20/FC01:35 |
| Tagged positional LINKAGE: 16 TxInfo slots, `FILLER USAGE DATA. *>` skips, `TIME-RANGE USAGE POSIX-TIME-RANGE.`, `SIGNATORY … OCCURS DYNAMIC.` (:103-122) | CBL-09; LOCK:10-30 line-for-line; LD-C3 extract (PHASE8 HTML:496-620) repeats the identical block |
| `02 REDEEMER USAGE DATA.` (:123); `SPENDING-INFO TAG 1` / `SPENDING-REF TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` (:125-128) | LOCK:31, :34-37 verbatim; LD-C3 "TAG 0 … belongs on SPENDING-REF, while TX-ID is a 32-byte leaf" |
| `VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` + typed children `PAYMENT-KEY-HASH` / `POSIX-TIME` / `INTEGER` (:131-136) | LOCK:40-43; LD-C3 "USAGE POSIX-TIME represents the unbounded Plutus integer … A fixed PIC S9(18) COMP-5 would add a range restriction"; ordered children only, no FIELD-INDEX mixing (grep → 0) |
| `01 WS-RELEASE-WORK.` / `05 WS-DECLARED-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.` (:98-99) | CBL-21/CBL-22; FC05:39-40,46-48 identical spelling; bind targets in DATA DIVISION per CBL-15 |
| `IF … IS NOT OMITTED … ELSE … END-IF.` (:148-161) | CBL-13; LOCK:47-54 |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 (WS-DECLARED-AMOUNT) / WHEN OTHER / END-EVALUATE` (:149-158) | CBL-14 (WHEN OTHER present) + CBL-15 (FC05:68-88 verbatim construct); in-wave precedents re-verified this session: `EVALUATE MATCHING REDEEMER` at CU-204-vesting.cabol:120 and CU-211-pebble-linear-vesting.cabol:149 |
| Sentence-medial `END-EVALUATE` without period before `ELSE` (:158); sentence closes `END-IF.` (:161) | FC05:74 (`END-IF` mid-arm), LOCK:50 (`ACCEPT` before `ELSE`) |
| `VALIDATE SIGNATURE OF … OF … USING … OF …` (:151-153) | CBL-12/CBL-17; LOCK:48-49 verbatim |
| `REJECT BECAUSE "<distinct literal>"` ×3, one wrapped to the next line (:154-155, :157, :160) | CBL-07; LOCK:52-54; FC05:72-73 wrap; FC04 distinct-messages rule |
| No ACCEPT anywhere | CBL-28(b); reject-all is a permitted posture with the net relation recorded (CBL-28; CU-017 shape) |
| Single self-contained file; no COPY/imports/embedded UPLC/host code/CALL/loops/GO TO | CBL-24/CBL-25/A7; the single `CALL ` hit is inside the col-7 comment at :67 citing FC05's builtin (CBL-23 comment grammar) |
| No cross-language leakage on code lines | grep for `==`, `&&`, `\|\|`, `::`, `->`, `txInfo.`, `datum\.`, `ctx\.` on non-comment lines → **0 hits** |

No invented syntax; nothing depends on route acceptance — the route stops at
the locked `USAGE DATA TAG 0.` statement (Class 6), so A3 is judged by
sanction as the task directs.

## Class 3 — Idiomaticity: PASS

Reads as LOCK ∘ FC05, the locked-surface idiom: banner documents wire shapes
and Constr tags in the CBL-03/FC05:6-32 long form; the gap list is numbered in
the source's own leg order; `VALIDATE-VESTING` is the FC01:35 canonical
paragraph; `CONTRACT-ID. CU-164-VESTING.` derives from the unit id per CBL-20
(cf. CU-204 → `CU-204-VESTING`); `WS-` naming and PIC spellings per
CBL-21/22 (FC05 spelling); comment discipline per CBL-23 (numbered
policy-step comments :140-147, `*>` positional tails exactly as LOCK);
distinct reason literals per CBL-07. **No non-idiomatic-but-legal construct
requiring a rewrite suggestion.**

## Class 4 — Honesty: PASS (no REJECT/REVISE trigger)

Every testable claim in the cabol-facing records was re-derived this session;
none credited as proof:

- Hashes recomputed by me: artifact ✓ task pin ✓ ledger;
  `Vesting.hs` `ed3a77b0…` ✓ row pin; `VestingState.hs` `9d1a79aa…` ✓ the
  LIMITATIONS cabol §8 sibling-hash disclosure (honestly marked outside the
  row pin).
- Posture/net-relation claims tested against the artifact text itself
  (0 × ACCEPT; all-reject confirmed) — LIMITATIONS.md:31 accurate.
- VERIFICATION.md parse data tested: my independent reproduction (Class 6)
  matches the recorded command, exit, mechanical state, and first diagnostic
  line byte-for-byte. Not fake data.
- Variant record (banner:23-26) tested: instruction at waves/W1-selection.md:67
  ✓; twin existence in the pinned checkout ✓; "(same commit)" — both files
  sit in the same `e21532661107` checkout ✓.
- Reviewer token `queued (a senior review is pending; you never self-accept)`
  (artifact:12): no self-acceptance, no fabricated reviewer identity.
  Round-2 reviewer-field law adjudicated: CBL-30(1) (sections/cabol.md:360-363)
  reserves the fill to the controller and only after ACCEPT; no ACCEPT has
  occurred, so `queued` remains the correct value, and appending the reviewer
  id is the controller's A11/A12 prerogative at recording time — not the
  revise lane's, and not a condition of this verdict.
- Precedent claim re-verified in-tree: `EVALUATE MATCHING REDEEMER` at
  CU-204:120 / CU-211:149 ✓; "no FC canonical applies it to a locked-surface
  REDEEMER" is accurate (FC05 applies it to VAULT-DATUM).
- "Parser/compile not run (forbidden by the work order)" (LIMITATIONS.md:34)
  is consistent with VERIFICATION.md being controller-run and with my
  prohibition — and the controller gate was in fact re-run (coverage.jsonl:162
  `gate_verdict OK`, `revision w1-r1-revise (2026-09-23)`).
- Residual observations, all non-blocking (carried from round 1 or cosmetic;
  unchanged bytes in those regions): O-1 — banner:37-41 and procedure comment
  :141 say "in source order" while the source evaluates signature (198-199)
  before redeemer decode (209) and the artifact evaluates redeemer first;
  zero acceptance-relation impact under an all-reject posture; optional
  wording fix at any future touch. O-2 — artifact date 2026-09-22 (lane
  writing date) vs SOURCE.md:12 2026-09-23 (controller assembly date);
  convention call for the controller. O-3 — SOURCE.md:38 (karda section,
  controller-assembled) still mislabels Vesting.hs as "the Plinth
  mkVestingValidator"; Vesting.hs is the Plutarch implementation (imports
  `Plutarch.LedgerApi.V3`/`Plutarch.Prelude`, :15-16); the cabol artifact and
  cabol LIMITATIONS label the stacks correctly; controller-side fix, outside
  this artifact. O-6 — the source's full-release short-circuit
  (`pif (declaredAmount #== contractAmount) (pconstant True) …`,
  Vesting.hs:224-226, waiving the continuation requirement on a full release)
  is covered by the recorded gap range ":223-238" (LIMITATIONS.md:29) and
  implied by banner:20-22's "a partial release must continue the contract",
  though not named as explicitly as adabasic's "full-vs-partial branch";
  naming it would be cosmetic. None of these overstates enforcement, omits a
  limitation, or fabricates evidence — the class-4 REJECT bar is not
  approached.

## Class 5 — License/provenance: PASS (both round-1 findings closed)

All A1 header fields present and independently checked (artifact:1-12):
`unit-id` ✓; `corpus-row: CC-0164` ✓; `source-repo` ✓; `source-commit
e21532661107…` ✓ (matches the corpus checkout directory); `source-path` ✓;
`source-sha256` ✓ (recomputed); `license: BSD-3-Clause` ✓ (row per task;
round-1 corroborated in-repo at `plinth-plutarch-paper-code.cabal:5`; not
GPL/AGPL — A8); `base-commit 2c2700dc…` ✓ (`git cat-file -t` → commit);
`date: 2026-09-22` ✓ (see O-2); `lane: w1-cu-164-cabol` ✓ = coverage.jsonl:162
(F-1 **closed**); `reviewer: queued …` ✓ (adjudication in Class 4). F-2
**closed** via the accurate variant record (banner:23-26). SOURCE.md carries
the same provenance set (no explicit `lane:` field — uniform campaign
template). No finding.

## Class 6 — Parse evidence: PASS (reproduced this session)

VERIFICATION.md (regenerated post-revise, :3) records for cabol: command
`dune exec cabol -- parse <artifact>` via `_build/install/default/bin/cabol`,
**exit 1**, mechanical state `parse-rejected-route-prelock`, diagnostic at
`:103:36` (VERIFICATION.md:16-21). The route matches HARNESS.md:21; the
mechanical state matches coverage.jsonl:162 `parse_state` and the state law
stated at VERIFICATION.md:5-7.

My independent reproduction (exact task command, from
`/Users/angerman/Projects/zw3rk/cabol`; binary used as found, **no build
run**):

```
$ _build/install/default/bin/cabol parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.cabol
exit=1          stdout: empty (0 bytes)
stderr (first diagnostic line):
examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.cabol:103:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.cabol:103:36: Syntax error

 103 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?
```

- The first diagnostic line matches VERIFICATION.md:21 and the task's quoted
  line **exactly** (including the doubled path prefix); the line moved
  `:99:36` → `:103:36` precisely because F-2 added four banner lines; the
  caret sits at col 36 on the locked `USAGE DATA TAG 0.` statement.
- Cause is the sanctioned locked form, not an unsanctioned construct:
  HARNESS.md:52/:69 records LOCK itself rejecting at `:10:36` with
  `Error: Unknown keyword '0'` on the same statement — same statement, same
  column, same root error. The rejection is A6 evidence, not a defect.
- Binary freshness note (honest record, not a defect): the binary is a
  symlink to `_build/default/src/cabol.exe` (mtime 2026-09-14 08:54), built
  ~1h before the last commit touching `src/` (b8b2ee569, 2026-09-14 10:01);
  `git diff --stat b8b2ee569..HEAD -- src/` is empty, so parser sources are
  unchanged to HEAD, and the observed rejection is identical to the HARNESS.md
  baseline recorded 2026-09-22 at the campaign pin. No `dune build`/`make`
  was run (prohibited; not needed — executable present).

### A6 determination: **a6_confirmed = true**

(a) every locked-surface form the artifact uses is authority-sanctioned —
form-by-form table in Class 2 (LOCK line-for-line; LD-C3 normative text with
quoted phrases verified verbatim in the HTML this session at :584 ("TAG 1 …
the one purpose declaration") and :593 ("IS OMITTED is true only for a valid
Nothing"), plus "Any constructor, arity, field, or leaf mismatch rejects…" and
"infinite or malformed lower bounds reject."; CBL rule ids; FC05 for EVALUATE
MATCHING and the bind-target spelling; in-tree precedents CU-204:120 /
CU-211:149); (b) the parse failure is reproduced by me (above) and logged in
VERIFICATION.md, regenerated for the revised bytes, matching my run
byte-for-byte on the first diagnostic line. Rubric §5 conditions both met.

## Findings summary

| # | Class | Level | Finding |
|---|---|---|---|
| F-1 (r1) | 5 | **closed** | lane id corrected to `w1-cu-164-cabol` (artifact:11; AUTHOR :89 aligned); matches coverage.jsonl:162 |
| F-2 (r1) | 5 | **closed** | Plinth twin recorded as unselected variant (artifact:23-26), verbatim round-1 text, factually verified |
| O-1 (carried) | 1/4 | observation | "in source order" wording (banner:37-41, :141) vs source evaluation order signature→redeemer; zero impact under all-reject; optional at next touch |
| O-2 (carried) | 5 | observation | artifact date 2026-09-22 vs SOURCE.md translation date 2026-09-23; controller convention call |
| O-3 (carried) | 4 | observation (controller scope) | SOURCE.md:38 karda-section stack mislabel; outside the cabol artifact |
| O-6 (new) | 1 | observation | full-release short-circuit arm (Vesting.hs:224-226) recorded within the ":223-238" gap range but not named separately; cosmetic |
| — | 6 | note | cabol.exe mtime 08:54 vs last src/ commit 10:01 (2026-09-14); src/ unchanged to HEAD; behavior identical to HARNESS baseline; no rebuild permitted |

**No blocking findings in any class.**

## Checks run (this session, 2026-09-24)

1. `shasum -a 256`: artifact → `0f95312a…8b73` ✓ task pin + coverage:162;
   corpus `src/Vesting/Contracts/Vesting.hs` → `ed3a77b0…38f5` ✓ row pin;
   `src/Vesting/Types/VestingState.hs` → `9d1a79aa…ec59` ✓ LIMITATIONS claim;
   LOCK → `e04afa5e…e3c` ✓ style-guide pin; PHASE8-DESIGN-ACTIONS.html →
   `454ed2ab…9bf4` ✓ pin.
2. Round-1 correction verification: `git show 6697c680e:<artifact>` |
   `shasum -a 256` → `499620e9…bb9e` ✓ r1 pin; full `diff` r1→r2 → exactly
   the three hunks shown above; `git status --porcelain` on the unit dir →
   empty; `git log --oneline -3` on the artifact (6697c680e → fccd5ef18).
3. Read in full: the corpus `Vesting.hs`; `VestingState.hs:20-80` (wire
   shapes); REVIEW-RUBRIC.md; sections/cabol.md (374 lines); HARNESS.md;
   LOCK; FC01 and FC05 ref.cabol; the artifact itself; the unit's SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md; the round-1 dossier REVIEW.md.
   `sed -n` exact-line checks on `test/Vesting/Test/Vesting.hs` (64-71,
   115-122, 125-151, 653-659). LD-C3 text extracted from the Phase 8 HTML
   (`sed -n '496,620p'` + tag strip) and its quoted phrases grep-verified
   verbatim (HTML:584, :593).
4. **Parse gate (the check the task names):**
   `_build/install/default/bin/cabol parse <artifact>` → **exit 1**, stdout
   empty, first diagnostic line recorded verbatim above, byte-identical to
   VERIFICATION.md:21 and the task pin; `ls -la` on the binary chain;
   `git diff --stat b8b2ee569..HEAD -- src/` → empty. **No build run**
   (dune/make prohibited).
5. Mechanical artifact checks: `grep -c $'\t'` → 0; `grep -c ACCEPT` → 0;
   foreign-syntax leakage grep on code lines → 0 hits; col-7 comment audit
   (102 comment lines, all `*` at col 7, zero outliers); Area A/B column
   audit → divisions/01-levels/paragraph/END CONTRACT at col 8, statements
   col 12.
6. Read-only ledger/precedent lookups (no writes to any ledger):
   `grep -n CU-164 corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → row
   162 (lane `w1-cu-164-cabol`, artifact_sha256, parse_exit 1,
   parse_state `parse-rejected-route-prelock`, gate_verdict OK, revision
   `w1-r1-revise (2026-09-23)`); `git cat-file -t 2c2700dcc…` → commit;
   waves/W1-selection.md:67 (row 12 variant instruction);
   `grep -n "EVALUATE MATCHING"` → CU-204:120, CU-211:149; `ls -la` of the
   pinned `src/Vesting/Contracts/` (twin exists, 9161 B).
7. Binary-freshness cross-check: `git log -1 --format="%h %ad" -- src/` →
   b8b2ee569 (2026-09-14 10:01); empty diff b8b2ee569..HEAD on src/.

## Not checked / not run

- No `dune build`, no `make`, no compilation to UPLC, no execution of any
  contract — prohibited by the task. Post-lock parser/kernel behavior
  (locked-surface compilation, TAG-boundary runtime semantics,
  `VALIDATE SIGNATURE` lowering, the `WHEN CONSTR` bind over a raw-Data
  scrutinee) is **not executable at the base commit**; LD-C3's normative text
  was taken as the authority, not observed behavior. The route's verdict on
  anything after line 103 is unobserved — it never gets that far.
- The four sibling-language artifacts (`.abas`/`.clog`/`.karda`/`.pascard`)
  were not scored (their own w1-r2 reviewers own them); unit docs were read
  only as audit input. The unit's cross-language posture divergence (pascard
  accepts with a derived strict-start guard while cabol/cardalog/karda fail
  closed, karda LIMITATIONS:68) remains a controller reconciliation item
  outside this cabol review; cabol's rung (b) is adjudicated correct on its
  own merits (Class 1).
- `VestingPlinth.hs` was not read in full — only existence and size verified.
  It is the unselected variant; the row pin is Vesting.hs. The repo's minting
  half and the `site/`/`src-errormsg*` trees are outside the row pin — not
  read.
- The parser grammar source (`src/parser/parser.mly`) was not consulted; the
  in-wave artifact precedents (CU-204:120, CU-211:149) plus FC05 and the
  style-guide rule text were the sanction evidence used.
- The translator's self-report: absent by design; not requested, not
  reconstructed (bias control). Every unit-doc claim was audited; none
  credited as proof.
- Campaign ledgers (campaign.lock.json, units.jsonl, catalogue-map.jsonl,
  review-log.jsonl, STATUS.md) were not opened; coverage.jsonl touched
  read-only (grep) only, as the F-1 verification required. Sibling w1-r2
  dossiers were not read, to keep this verdict independent.
- My only writes are `REVIEW.md` and `SHA256SUMS` inside this dossier
  directory (replacing the misprovenanced earlier drafts noted above). No
  file under `src/`, `test/`, `examples/`, the migration dossier, or any
  ledger was modified; the artifact was not touched; no corpus code was
  executed.

## Verdict

**ACCEPT.** Both round-1 blocking corrections are applied exactly and nothing
else in the artifact changed; all six rubric classes pass; **a6_confirmed =
true**. The controller may record this cell as **accepted-pending-route**
(rubric §5 / plan A6: sanctioned locked forms + route rejection reproduced and
logged at `:103:36`), re-verifying at the wave integration gate per
HARNESS.md, and fill the header reviewer token at recording time per
CBL-30(1)/A11-A12. Observations O-1/O-2/O-3/O-6 are non-blocking
(controller-scoped bookkeeping or cosmetic) and are not conditions of this
verdict. This was the final revise round (plan L-5); no further correction is
requested.
