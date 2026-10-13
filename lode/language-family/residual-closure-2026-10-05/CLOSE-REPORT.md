# RESIDUAL-CLOSURE 2026-10-05 — close report (draft, pending items marked)

Authority: `RESIDUAL-CLOSURE-2026-10-05.goal` §0. Campaign directory:
`lode/language-family/residual-closure-2026-10-05/`. Period: 2026-10-05
(goal) → 2026-10-13 (this draft). Predecessor close report:
`gap-closure-2026-10-03/CLOSE-REPORT.md`.

PENDING(controller): head at close (the final integration head, after the
corpus closure, the two explicit-purpose follow-up batches and the final
gate).

A line that starts with `PENDING(controller):` marks a fact not yet known.
The controller fills or removes each before the report is final.

## §0 verdict table (goal success definition, item by item)

| # | Criterion | Verdict | Evidence |
|---|-----------|---------|----------|
| 1 | The 102 route residuals reach terminal states | **MET** | R1 final (`fc599bb93`): 102 of 102 terminal, 49 `accepted` (route re-run, exit 0), 53 `recorded-gap` with sharpened notes, 0 pending. The ledger today (`coverage.jsonl`) holds 717 `accepted` and 53 `recorded-gap` (karda 37, cardalog 14, pascard 2). A search of the 770 notes finds 0 uses of "honest residual". Recorded instead of shipped: the 53 rows. Karda 37: KARD-E2832 ×17, vector-empty ×14, KARD-E2830 ×2, KARD-E2826 ×4 (per the R1 lane tallies K1 to K4). Cardalog 14: strict-`<` fence and arithmetic-in-comparison classes. Pascard 2. |
| 2 | The three lowering gates close | **MET** (one gate recorded, not shipped) | R2 (`5fde2b05d`). cabol `IS [NOT] OMITTED` shipped (`396da1499`). adabasic initialized `DIM` shipped (`422855a66`). cardalog `compile` on locked modules is **recorded with design** (`600a8bcfd`, register CLG-25): `CLOG-LOCKED-ROUTE` still refuses; the joint redesign is written down and not built. |
| 3 | MINTING, CERTIFYING, VOTING, PROPOSING in every language | **MET** | R3 (`f30d2d7a3`). Minting wave `22291f28b`, governance wave `f30d2d7a3`. Karda: policy leg first (`c665e67e6`), then `mintingValidator` (`85c75fee8`). Postures that are not new surface: cabol governance purposes closed as shipped by evidence only, with no compiler change (XC report); cardalog gets checked-route relations and its `compile` stays `CLOG-LOCKED-ROUTE`. |
| 4 | The census classes reach terminal states | **MET as ship-or-record** | Parameterization shipped in five languages (P0 to P2). Callbacks closed at recorded posture (P3, `e312a5250`). The six census-class lanes merged (`7c5ddcb9d`, `f38fb6570`, `91fecb22b`, `47440c66d`, `8a40d44ae`, `1f6910765`). Shipped: see the capability delta. Recorded, not shipped: positional I/O everywhere (no language sanctions a new form); map operations, reference inputs, list traversal and byte operations in the languages without a carrier. No census row changed state in R4: every R4 disposition was a note refresh. |
| 5 | CC-0125 Hydra `deposit.ak` carve | **PENDING** | PENDING(controller): the unit CU-125 disposition (ledger row or recorded posture), its review dossier and commit. State at drafting: written, rejected in review, second round open. |
| 6 | Corpus closure | **PARTIAL** | Done: H-3 (`74abda132`), N-1 with CU-045 and CU-057 (`f3af38a33`), digest refresh (`14841e8f9`). Pending: PAS-23 / CLG-20 renumbering and N-3 CU-128. PENDING(controller): the commits of the renumbering, the CU-128 note correction and CC-0125 (item 5). |
| 7 | Protection law | **MET, one disclosed change** | The karda, pascard, adabasic and cardalog fixtures have their stage-0 sha256 (`fixture-pins-stage0.txt`; checked 2026-10-13). The cabol fixture changed: `612f1c1e0` (explicit-purpose track, user approval of 2026-10-12) added the purpose paragraph; the pin went from `e04afa5e…` to `8d249a7e…`. No campaign lane made that change. Every committed sweep shows only HOLD, so no recorded state got worse; the ledger holds 717 `accepted` today. |
| 8 | No-regression sweep at every merge; 770-row sweep at close | **PENDING** (interim met) | Eleven committed sweep files, each 770 rows or one language's 154 rows, all HOLD (stage 0, R1 ×2, R2, R3 ×2, R4 P1, P2, three census re-bases). The per-merge sweep outputs of the other merges are not committed. PENDING(controller): the final 770-row sweep file and its result. |
| 9 | Review law, registers at every stage exit, build and test gate, close report | **MET with deviations** | Every lane has a dossier under `lode/critical-review/residual-closure-<stage>/`. Deviations: (a) after the takeover, reviews were by gpt-6.1-sol through the codex CLI, not GLM-5.3 (user assignment); (b) the merge gate did not read the test output (process record). Registers were applied at every stage exit (R1 `9aed182ee`, R2 per merge, R3 `26804f6f8` and `9a1a4a52c`, R4 P1 `cf3946747`, P2 `47ab2c7a2`, census `3d3a9956e`). PENDING(controller): the final full gate result (item 8 and the full forced test run on the final head). This file is the close report. |

Sources disagree in four places that touch this table:
- The task statement names `5fde2d05d` as the R2 close. No such object
  exists. The R2 close commit is `5fde2b05d`.
- Item 4 quotes class sizes from the goal (583, 194, 177, 145, 126, 101, 79,
  109). The campaign's own census and the lane reports count other numbers.
  The next table lists both.
- Item 7 says "five fixtures keep exact bytes". The cabol fixture changed
  at `612f1c1e0` (above).
- `lode/DEBT.md` (`e61fa0ecc`) says PAS-23 and CLG-20 "were renumbered on
  2026-10-13". On this branch the renumbering is not applied; the controller
  reports it as done on a branch in review (item 6).

### Class sizes: goal, stage-0 census, lane count

| Class | Goal §0.4 | `census-stage0.json` | Lane or design count |
|-------|-----------|----------------------|----------------------|
| script parameterization | 583 | 222 | 593 (design review, broader regex) |
| list traversal | 194 | 122 | 124 (R4CL seed at `e582c2e00`) |
| mint-field views | 177 | 213 | 226 bullets / 58 units (R4MV seed) |
| map operations | 145 | 45 | seed 45 / 25 units; 218 / 65 units after the faithful subject test (R4MO) |
| reference-input access | 126 | 122 | 135 bullets / 26 units (R4RI) |
| positional I/O | 101 | 37 | 77 bullets / 65 rows / 29 units (R4PI) |
| bytestring ops | 79 | 15 | 135 rows / 36 units after three fix rounds (R4BS) |
| higher-order callbacks | 109 | 25 | 69 bullets / 21 units (R4P3 after round 2) |

## Capability delta (what the family can do now that it could not on 2026-10-05)

Register entries are in `corpus-translation-2026-09-17/sections/*.md`.

**R1 residuals (12 lanes).**
- karda: exact-canonical module resolution for case-colliding siblings (K3);
  declared-field alignments (K4). K1 and K2 closed as correct refusals.
- cardalog: bounded aggregates `count/2` and `sum/3` on the check route (L2A;
  compile stays locked); mode-law fixes (L2B). L1: the strict-`<` fence is a
  queued decision.
- cabol: re-spellings and the `TX-INPUT` reserved-word fix (C1); re-levelling
  (C2); located literal-range refusals in place of an `int_of_string` crash (CD).
- adabasic: `IF` without mandatory `ELSE`; keyword collisions (A1). pascard:
  P1 measured every sanctioned shape as refusing; recorded.
- Registers: KRD-24..26, CBL-36..38, CLG-23..24, ABA-29; amendments to
  KRD-14, KRD-16, CBL-17, ABA-11, PAS-11, CLG-21, CLG-11.

**R2 lowering gates (3 lanes).**
- cabol: `IS [NOT] OMITTED` lowers to a presence probe on nested optionals.
  The spending payload root counts as present. Redeemer and TxInfo roots refuse
  with a located diagnostic (the first round gave silently wrong results on
  present values; fixed after review). CBL-33.
- adabasic: initialized `DIM` in datum modules checks and compiles for
  residual-owned bodies; refusals E2285..E2289 and E2218. ABA-27, ABA-30.
  The corpus unit CU-133 checks clean but does not compile end to end (a
  CTX-CORE boundary that exists without `DIM`).
- cardalog: recorded with design (CLG-25).

**R3 purposes (10 lanes).**

| Language | Minting | Certifying, voting, proposing |
|----------|---------|-------------------------------|
| cabol | CBL-39 (wrong-purpose `CURRENT-*` names now refuse with a location) | CBL-40; evidence-only closure, 24 new evaluator tests |
| pascard | PAS-11 amended (`MintsExactlyOne`, `AuthoritySpent`) | PAS-25 (`CertKindIs`, `CertCredIs`, `VoterKindIs`, `VoterCredIs`, `ProposalActionIs`, `ProposalDepositAtLeast`) |
| adabasic | ABA-31 (`MINTING CONTEXT`, three own-policy legs) | ABA-32..34, with the Conway certificate table corrected after review |
| karda | KRD-27 (mint value view, then `mintingValidator`) | KRD-28 (`certifyingValidator`, `votingValidator`, `proposingValidator`) |
| cardalog | CLG-26 (reserved minting relations) | CLG-27 (checked-route relations) |

**R4 parameterization (P0 to P3).**
- P0 (`f8fd322bf`, merge `34d75870d`): substrate core SUB-PARAM-1. Script
  parameters apply at compile time from a deployment sidecar; the hash
  follows the applied instance.
- P1: spellings CBL-41 (`SCRIPT-PARAMETERS SECTION`), PAS-26 (typed `params`
  header), ABA-35 (`PARAMETER` section), KRD-29 (parameter backtick block),
  CLG-28 (param facts and canonical `PARAM`). Reviews found two cabol
  defects (cross-parse table contamination; write-guard holes). Both fixed.
- P2 (re-expression, five lanes): 0 flips. Direct-beneficiary rows are
  accepted (byte-frozen), identity-valued, non-integer Data, or not
  parameterizable. One real re-expression: CU-039 (cardalog param plus
  sidecar). ABA-36: `PolicyId` as a declared parameter type never means own
  identity. Ledger: 26 note refreshes (cardalog 1, pascard 2, karda 23).
- P3 (`e312a5250`): the callback class is a recorded posture, zero surface.

**R4 census classes (six lanes, final register numbers).**

| Class | cabol | pascard | adabasic | karda | cardalog |
|-------|-------|---------|----------|-------|----------|
| mint-field views | CBL-42 `count-mint-assets-under-policy` | PAS-27 `MintsAssetExactly` | ABA-37 `MINTS_ASSET_EXACTLY` | KRD-30 `tx[`mint;`count_at(..)]`, `tx[`mint;`count]` | CLG-29 `mint_policy_asset_count/2` |
| map operations | CBL-43 keyed datum-map probes (5) | recorded | recorded | recorded | recorded |
| reference inputs | CBL-44 `count-tx-reference-inputs[-at-script]` | recorded | recorded | KRD-31 `reference_inputs` views and fold | recorded |
| positional I/O | CBL-45 posture (carrier exists) | PAS-28 posture | ABA-38 posture | KRD-32 posture | CLG-30 posture |
| list traversal | CBL-46 `count-tx-inputs`, `count-tx-outputs` | recorded | recorded | KRD-33 `count[...]` | recorded |
| byte operations | CBL-47 catalogue record (already carried) | PAS-29 amends PAS-15(11) | ABA-39 amends ABA-20 | KRD-34 `bytes[`len/at/slice/concat/int]` | CLG-31 amends CLG-15 |

Draft numbers collided between the lanes. The controller ruled the final
numbers in merge order (`lanes/R4-CENSUS-REGISTER-NUMBERS.md`). 129
draft-number citations in 43 units and 14 ledger notes were rewritten to the
final numbers. Lane reports, dispositions and dossiers keep the draft numbers.

**Karda compiler fixes found by review.** `f633e1d24`: `+/` and `&/` over an
unchecked data list passed the checker and failed in code generation
(`[BE-CPS-WF]` free variable). `2336d13d6`: `&/` over a membership vector used
the count fold, so a script that required all declared signers could never
succeed. Both predate the census lanes. Neither form occurs in the corpus.

## Gap census (recorded-limitation surface)

`scripts/test/family/gap_census.py`, bullets over the 154 `LIMITATIONS.md`.

| Point | Total | adabasic | cabol | cardalog | karda | pascard | Source |
|-------|------:|---------:|------:|---------:|------:|--------:|--------|
| stage 0 (2026-10-07) | 7,882 | 1,498 | 1,480 | 1,653 | 1,572 | 1,679 | `census-stage0.json` |
| R1 exit (2026-10-07) | 7,972 | 1,499 | 1,480 | 1,653 | 1,661 | 1,679 | `census-r1-exit.json` |
| census-wave dispatch (`e582c2e00`) | 8,122 | n/a | n/a | n/a | n/a | n/a | R4MO and R4CL reports |
| close | PENDING(controller) | | | | | | final census re-run |

The census rose by 90 at R1 exit (karda +89, adabasic +1): the sharpened
recorded-gap notes add bullets. The goal expected a drop once re-expression
landed. The counts above do not show a drop. The census counts recorded
text, so notes that name a blocker more exactly also raise it. The 8,122
figure comes from two lane reports; no JSON file holds it.
PENDING(controller): the close census, the per-class comparison, and the
reason for any drop or rise.

## Rulings and residuals open at close

Rulings of the takeover (2026-10-13):
1. **Protection rule over lane dispositions.** `304036d10` applied 33 note
   refreshes to 24 karda `recorded-gap` rows, no state change. Five R4MV
   entries named `recorded-gap` for rows the ledger holds as `accepted`
   (CU-016 adabasic, CU-062 pascard, CU-095 cabol, CU-108 adabasic, CU-108
   cardalog). They were not applied. 187 entries for accepted rows were skipped.
2. **Header dates.** No source states a rule for rewriting artifact header
   dates. They stay as authoring dates. The goal's "103 dates" is a census
   class without a rewrite. `lode/DEBT.md` counts 637 headers older than
   the row's first revision date.
3. **H-3 counts differ from the goal.** The goal says 118 padding, 76
   separators, 103 dates. The tool applied 146 lane-padding changes and 73
   purpose-separator changes in 210 artifacts of 67 units. Five purpose
   values with a `+` in descriptive text stay (CU-020 cardalog, CU-043,
   CU-060, CU-134, CU-159). The commit does not explain the differences.
4. **Cardalog `accepted-locked-check`.** Four cardalog VERIFICATION blocks
   keep this reviewer-conferred state. N-1 did not change them.
5. **Stale digests.** The tool review measured 179 stale `artifact_sha256`
   pins (cabol 154, karda 15, cardalog 7, adabasic 3). H-3 updated the 210
   rows it touched; `14841e8f9` refreshed 114 more. All 770 digests now
   match their files.
6. R4P2P item 3 (a wide placeholder home in about 14 more accepted units) is
   parked with its bounded list (`47ab2c7a2`). The callbacks class has no
   interpreter surface (goal §5).

Open at close (all in `lode/DEBT.md`, section "Residual-closure takeover:
findings of 2026-10-13", unless noted):
- Five register numbers are each used by several rules: CBL-31 (six
  entries), ABA-25 (four), KRD-20 (three), PAS-22 (three), KRD-21 (two);
  382 citations. The goal named only PAS-23 and CLG-20.
- Karda forms that pass the checker and fail in code generation with a raw
  internal message (`emit_as_rawbytes`, `emit_as_list`, a reduce over a
  non-vector operand, a bound vector passed through a lambda helper).
- CABOL does not type-check builtin FUNCTION arguments
  (`INTEGER-TO-BYTES(WS-N, 8, TRUE)` compiles; the order is big-endian, width,
  value). `FUNCTION INTEGER-TO-STRING` fails with "not yet mapped". `cabol cps`
  ends with an uncaught exception on an unknown `CALL` name.
- CLG-29 counts mint-fixture rows per policy without token-name
  deduplication; the whole-mint count deduplicates. The register states the
  implementation. Intent is not decided.
- 52 `LIMITATIONS.md` files still say karda has no minting combinator. The
  ledger `diagnostic` field is stale on many exit-0 rows. `catalogue-map.jsonl`
  and `dispositions.jsonl` differ in `wave` on 29 rows. CU-149 "no builtin" is
  not re-derived. CU-008, CU-082 and CU-128 stay byte-frozen though part of
  their byte-length leg is now spellable.
- The family census (`make test-family-contract-coverage-*`) fails on the
  base; one stale row is the `always_accept.abas` pin.
- Dune: PasCard tests read private `.cmi` files without a declared
  dependency; the first build after a PasCard change fails.
- `reg-c07-lexer-columns:15` depends on a shared temp path.
- A `uses`-only PasCard program without `plutus` and `params` gets
  `PASC-P5-E010` "expected params".
- Registers PAS-26, ABA-35, KRD-29 and CLG-28 are described in the
  controller notes as needing the sidecar type rule (`BE-PARAM-TYPE`) once
  the second explicit-purpose batch lands. This repository does not state
  it. PENDING(controller): confirm or drop.
- PENDING(controller): the Hydra `deposit.ak` unit (item 5).
- PENDING(controller): the PAS-23 and CLG-20 renumbering and the CU-128 note
  correction (item 6), with the final count of renumbered citations.
- PENDING(controller): landing of `integration/explicit-purpose-followup-20261013`
  and `family/param-types-20261013`, and the effect on the register text above.

## Process record

**Controllers and models.** The first controller was a ZCode session (GLM-5.3
coordinator, GLM-5.3-Flash workers, GLM-5.3 reviewers). Its provider quota
ended on 2026-10-13 at 16:14 JST, during the serial merge of the census
lanes. `r4mv` (`7c5ddcb9d`) and `r4mo` (`f38fb6570`) were merged; the `r4ri`
merge was half done. At the user's request a Claude session (Claude Opus
5.5) took over. The user assigned the roles: reviewer gpt-6.1-sol through the
codex CLI; implementers grok-4.7 (grok CLI) and Claude Sonnet 5.5 agents.
Every dossier written after the takeover names its reviewer. An earlier stop
also occurred: in R1 (2026-10-07) one Flash quota stop interrupted the
authoring run; it resumed from its journal.

**Reviewer by lane.**
- R1, R2, R3 and R4 P0 to P3: GLM-5.3, fresh context (dossier headers).
- Census lanes `r4mv`, `r4mo`, `r4ri`, `r4pi`: one GLM-5.3 round each,
  ACCEPT. `r4ri` and `r4pi` were merged after the takeover on those
  dossiers. `r4cl` and `r4bs` had a GLM-5.3 round 1, REVISE, then gpt-6.1-sol.
- Everything written after the takeover: gpt-6.1-sol (tools, ledger tool,
  Karda fixes, registers, `r4cl` rounds 2 and 3, `r4bs` rounds 2 to 4).
- Round 1: R1 10 ACCEPT, 2 REVISE (K1, L2A); R2 1 ACCEPT, 2 REVISE (CO,
  AD); R3 minting 4 and 1 (MP), governance 4 and 1 (XA); P1 4 and 1 (C); P2
  2 and 3 (C, K, P); P3 REVISE; P0 and four census lanes ACCEPT. Every REVISE
  ended in ACCEPT after a fix round.
- The controller sync commits before a merge (`88dea7258`, `d4d40b19a`,
  `7b877b191`) are outside the dossiers' commit ranges. The merge gate and
  the controller covered them.

**Review rounds after the takeover.**
- `r4cl` (3 rounds): GLM round 1 REVISE (the KRD register text cited a
  retired code, omitted the ordering law, and described the operand too
  narrowly; report-only). Round 2 REVISE: the register claimed `+/` over an
  unchecked list works; it failed with a free CPS variable. This was the first
  Karda defect. Round 3 ACCEPT (`194906b66`).
- `r4bs` (4 rounds): GLM round 1 REVISE (census missed CU-053 and named
  cells; two karda notes stale). Round 2 REVISE (25 missing rows; false
  compiler blockers for OR, certifying, Ed25519 and redeemer access). Round 3
  REVISE (eight more missing rows; wrong blocker text for AdaBasic, PasCard,
  CardaLog and karda `bytes[`at]`; wrong `INTEGER-TO-BYTES` argument
  order). Round 4 narrow ACCEPT (`5b193257e`): census 135 rows over 36 units.
- Karda fixes: reviews `6a23b103e` and `44c45a2ef`, both ACCEPT. The second
  review found the membership-vector defect while it checked the first fix.
- Registers: REVISE (`38acec7f1`; CLG-29 promised deduplication that the
  library does not do, a wrong reserved-definition code, a failing DO
  example, and a KRD-34 guard `>= 4` that should be `> 4`), fixed in
  `39a69fc07`, ACCEPT in round 2 (`27a3de9e0`).
- Corpus tools: N-1 and H-3 tools three rounds (nine findings in round 1:
  partial batches, predictable temp paths, unchecked ledger paths, header
  matching, prose rewriting, CRLF, diagnostic cap, silent omissions, fenced
  examples; round 2 REVISE on one open item, the header parser; round 3 ACCEPT `ccde214f9`). Ledger tool
  one round, ACCEPT (`ffff6fbb3`).

**Two compiler defects that only evaluation showed.** Most Karda tests and
the 770-row sweep stop at `check`. Both defects passed the checker. A
reviewer found each by compiling a script and evaluating it with real Data.
The sweep cannot see this class. See `DEBT-RC-KARDA-RAW-INTERNAL`.

**Merge-gate defect.** `lane-merge.sh` ran the test step through
`retry_locked`, which prints only the last 5 or 20 lines. The signature scan
read that tail from the log. The code has this form since its creation
(`c28eeb4ee`, 2026-10-07). Git history shows no earlier version. The fix is
`864d2141c` (full output kept), after the merges `r4mv`, `r4mo` and `r4ri`
and before `r4pi`, `r4cl` and `r4bs`. Consequence: for every merge up to
`r4ri`, the line "dune test -j 1 green" in the merge commit message did not
come from a full read of the test output. What stood in its place: the lane
authors' and reviewers' own failure-set runs (many dossiers re-ran the full
suite), the `r4ri` tree check at `88dea7258`, and a full forced run on
2026-10-13 of a candidate tree (the two follow-up batches merged onto
`73214fc97`, merge `0c74910ab`): 438 suites, 8,416 tests, 14 failing
signatures, all in the base record. The `daecdb2e2` message calls it a run
"of the head"; the controller notes name the candidate branch. That run checks
one tree, not each merge and not the final head. The
fixture-pin and sweep steps were not affected by this defect. A second
fix, `79ab6489a`, makes the script read the latest review round.

**Base failure record.** 13 signatures in the goal; 17 at stage 0
(13 plus 4 inherited, with provenance); 18 after the ruling `9a7f03162`
(`reg-c07-lexer-columns:15`); 14 after `daecdb2e2`
(`adabasic-installed-api:0/1/8` and `pascard-pc03-installed-api:0` leave).
The `pascard-pc03` pin had been stale since `7c5ddcb9d`; the record hid it,
because the gate does not check a listed signature. The merge `43b329d4d`
message reports a different run: `dune test -j 1`, 101 suites, 14 signatures.
The 438-suite figure comes from the forced run.

**Other incidents.**
- R1: a merge drain raced a controller commit and made one accidental merge
  commit; reset away. Law: no controller commits during a drain.
- R3: 13 orphaned test trees from a reviewer's scratch run loaded the host for
  3 days 18 hours; removed.
- R4: the `r4p1p` merge hit a poisoned shared dune cache; the gate now
  honors `DUNE_CACHE` (`d8cf22da4`). `d1490ea04` called a drain race a fourth
  one; `a0cb5da33` corrects it: `128c7c424` is itself the `r4p2a` merge.
- R4: the explicit-purpose landing (`a0cb5da33`, `295f9c27e`) arrived while the
  six census lanes were open. A re-base wave (`b2b6a2588`) merged it into each
  lane. `r4cl` and `r4bs` had text conflicts in karda's locked surface.

## Stage ledger

| Stage | Lanes | Closed | Close commit | Merges |
|-------|------:|--------|--------------|--------|
| R0 baseline | 0 | 2026-10-07 | `c28eeb4ee` | n/a |
| R1 residuals | 12 | 2026-10-08 | `fc599bb93` | drain `905f5e427` (11 lanes), `b914fc288` (L2A) |
| R2 lowering | 3 | 2026-10-08 | `5fde2b05d` | `600a8bcfd`, `396da1499`, `422855a66` |
| R3 purposes | 10 | 2026-10-12 | `f30d2d7a3` (minting wave `22291f28b`, 2026-10-08) | `cc8041265`, `0f330b380`, `fabaf063e`, `b3f717416`, `1a1ca7cfc`; `e001a43bd`, `941311b7c`, `9664f6387`, `61f4c951f`, `eb5d97d07` |
| R4 P0 substrate | 1 | 2026-10-12 | `34d75870d` | `34d75870d` |
| R4 P1 spellings | 5 | 2026-10-13 | `4dc72497f` | `b0c2e10c0`, `ed6874f3f`, `a9f0677dc`, `4b2d96ce0`, `8b3ef6d38` |
| R4 P2 re-expression | 5 | 2026-10-13 | `47ab2c7a2` | `128c7c424`, `845e175f9`, `f4f0a0655`, `3e3aba408`, `4e2a84016` |
| R4 P3 posture | 1 | 2026-10-13 | `e312a5250` | `8b9c5fddd` |
| R4 census classes | 6 | 2026-10-13 (registers `3d3a9956e`) | `3d3a9956e` | `7c5ddcb9d`, `f38fb6570` (ZCode); `91fecb22b`, `47440c66d`, `8a40d44ae`, `1f6910765` (takeover) |
| RC corpus closure | tools 2 | open | PENDING(controller): RC close commit | tools `d65e16ae4`, `ce7b594be`; apply `f3af38a33`, `74abda132`, `14841e8f9` |
| Final gate | n/a | open | PENDING(controller): final gate commit | PENDING(controller): batches, sweep, census, head |

Lanes before RC: 12 + 3 + 10 + 18 = 43.
