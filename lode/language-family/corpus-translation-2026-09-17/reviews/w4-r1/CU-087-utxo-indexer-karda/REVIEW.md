# Senior review — CU-087-utxo-indexer × karda (W4, round 1)

**VERDICT: REVISE** — one blocking class-2 (surface legality) finding: the
scalar infix `&` conjunction (`artifact:108`, `artifact:120`) is outside the
closed sanctioned set of the locked Karda surface. **a6_confirmed: false**
(parse failure reproduced and logged ✓, but not every locked-surface form the
artifact uses is authority-sanctioned). Round 1 of the ≤2 revise rounds
(plan L-5). All other five rubric classes PASS. Fidelity, honesty and
provenance are clean: the two per-pair conjunctions of the source are rendered
exactly (including the subtle absence of the position leg in the second
helper), every other policy leg is recorded with correct source-line cites,
and every testable companion claim I audited held up.

## Reviewer identity

Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 direction
after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md
"Fourth review-provider substitution — 2026-09-28"). Date 2026-09-28 (session
2026-09-29). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(verified a git commit and an ancestor of HEAD: `git cat-file -t` → `commit`;
`git merge-base --is-ancestor … HEAD` → ok). W4 review round 1 (campaign plan
T-21). Reviewer is not the author lane; the translator self-report was neither
requested nor reconstructed (plan §9 bias control).

## 0. Inputs verified before scoring

- Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.karda`
  — sha256 `cae45deab131547a7f5d271e6f1a61c5ff94081c32d0dd8013e00d9e4a23cd5c`
  (matches the ask; `shasum -a 256`), 133 lines, committed in `7d4a1a0ee`
  ("corpus-idiomatic: W4 wave authoring (T-19)"), working tree clean for the
  unit dir (`git status --porcelain` empty). Pure printable ASCII
  (`LC_ALL=C grep -c $'[^ -~\t]'` → 0 matches) — no Unicode glyph syntax (KRD-13).
- Corpus source `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/multi-utxo-indexer.ak`
  — read IN FULL (132 content lines); sha256
  `1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420`
  (matches the ask's expected pin; `shasum -a 256`).
- Companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md — read in full,
  audited per claim (sections 4–6 below); none credited as proof.
- Authorities: `sections/karda.md` (rule ids KRD-01…KRD-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda`, FC00–FC07 karda
  examples, `PHASE8-DESIGN-ACTIONS.html` §"Karda actions" (LD-K1/K2/K3).
- Precedents read: accepted same-repo library artifacts CU-084
  (`reviews/pilot-r1/…-karda/REVIEW.md`, ACCEPT, accepted-pending-route,
  a6 true), CU-086 (`reviews/w1-r1/…-karda/REVIEW.md`, ACCEPT, a6 true),
  CU-089 (`reviews/w1-r1` REVISE on header-only findings → `reviews/w1-r2`
  ACCEPT, a6 true). CU-088 (5-conjunct `&` chains) is an **unreviewed W4
  sibling**, not precedent.

## 1. Class 1 — Fidelity: **PASS** (blocking class, no finding)

Source-to-artifact trace, every leg either rendered or recorded:

| Source leg (multi-utxo-indexer.ak) | Disposition | Evidence |
|---|---|---|
| `one_to_one_no_redeemer` conjuncts `i == in1 && in1 > in0 && out1 > out0` (:38) | **rendered** — `pairAdmissibleAtPosition` artifact:104-110: `atPosition:i=in1; inAscends:in1>in0; outAscends:out1>out0;` | read both |
| `one_to_one_with_redeemer` conjuncts `in1 > in0 && out1 > out0` (:112) — **no position leg** | **rendered** — `indexPairsAscending` artifact:117-122, exactly two conjuncts; header:87-88 explicitly records "strict ascent alone -- the source states no position leg there". This asymmetry between the two helpers is real in the source (:38 vs :112) and was preserved — a subtle fidelity point | read both |
| credential filter `Script(spending_script_hash)` / payment-credential equality (:25,:34,:113-116) | recorded contract | header:34-36,:63-65; LIMITATIONS karda §line 59 |
| exhausted-indices abort "More UTxOs…" (:36) | recorded | header:35-36 |
| "Validation failed" (:43,:120) | recorded | header:44,:54 |
| ascending-orders abort (:46,:124) | recorded; 0b-analog stated per projection (artifact:100-103,:113-115) | header:41-42 |
| `list.at` + `expect Some` lookups (:39,:113-114) | recorded gap | header:43,:53-54; LIMITATIONS line 60 |
| `validation_logic` callbacks (:23,:77) and coercer `fn(Data) -> (a, Credential)` (:75-76) | recorded gap | header:69-73; LIMITATIONS line 62 |
| redeemer foldr, `Spend(_)` filter (:87), stake-credential equality (:79-80,:91) | recorded contract | header:46-51; LIMITATIONS line 61 |
| "Too many indices specified" (:109) | recorded | header:55-56 |
| leftover emptiness checks `expect processed == []` (:54,:130) | recorded gap ("no list count is sanctioned") | header:45,:56; LIMITATIONS line 63 |
| fold walk `list_extra.foldl4` 4-accumulator CPS (:26-32,:101-107) | recorded inexpressible (KRD-07) | header:58-62; LIMITATIONS line 58 |
| `fail @"…"` aborts (:36,:43,:46,:109,:120,:124) | recorded | header:74-75; LIMITATIONS line 63 |

- Position counter reading: header:37-39 claims `i` is the running input-list
  position (seed 0 at :31, `next_i = i + 1` at :33, advanced in both branches
  at :41,:50) — all four line cites verified against the source. The rendering
  `atPosition:i=in1` is the source's own expression with `i` a parameter, so
  it is faithful **regardless** of foldl4's increment timing; the LIMITATIONS
  uncertainty flag (aiken_scott_utils not vendored — verified: pinned in
  `aiken.toml:24` as `keyan-m/aiken-scott-utils`, absent from the corpus
  checkout) affects only prose, and it was honestly raised, not hidden.
- Purpose (A9): `purpose: spending` — not a swap. The helpers' docstring says
  "performing spending validation" (:9-11, verified); the withdraw-0 staking
  script of variant two is recorded as a coupling element (header:20-26;
  LIMITATIONS karda line 61), matching the ask's dual-purpose rule (judge the
  recording: it is thorough). Same convention as the accepted CU-084 karda
  (same repo, `purpose: spending`); CU-089's `purpose: none` differed because
  that source is genuinely purpose-agnostic.
- Posture (KRD-17): no-export — permitted rung ("no-export as withholding the
  `exportValidator` registration"), matching accepted same-repo precedents
  CU-084/CU-086/CU-089. Net acceptance relation stated in both artifact
  (:124-133, "accepts nothing and rejects nothing … neither weaker nor
  stronger") and LIMITATIONS (line 57) as KRD-17 requires. Registering
  `spendingValidator` would fabricate a required-Just datum (KRD-15(3)) —
  correctly withheld.
- Parameter relocation (five indices + position counter arrive by parameter)
  is a disclosed deviation following CU-084's amounts / CU-089's resolved
  bounds — both precedents verified to use the same disclosure
  (CU-084.karda:38-39, CU-089.karda:69-70, cited accurately at artifact:89-91).

No silent simplification found: every unrendered leg has a LIMITATIONS entry,
and the artifact is explicit that the projections are per-pair decisions, not
the walk (artifact:90-92).

## 2. Class 2 — Surface legality: **FAIL — one blocking finding (F-1)**

### F-1 (class 2, blocking) — scalar infix `&` is not a sanctioned locked-surface form

- **Where:** `examples/…/CU-087-utxo-indexer.karda:108`
  (`admissible:atPosition&inAscends&outAscends;`) and `:120`
  (`ascending:inAscends&outAscends;`).
- **Why unsanctioned:** the sanctioned set is closed. KRD-15
  (`sections/karda.md:196-204`) states "The locked fixture + authority
  sanction **only**: q bindings/lambdas/application, symbol-key lookup and
  index-at-depth, membership, comparisons, ``+/``/``&/`` reductions, require,
  Boolean atoms, the module/imports:/constrType/cast/spendingValidator/
  exportValidator extensions, and the documented TxInfo checked views". The
  sanctioned conjunction is the **`&/` reduction**, not the infix verb `&`.
  The locked fixture (`family_vesting_claim.karda:1-16`, read) contains no
  conjunction at all. The Phase 8 authority §"Karda actions" (LD-K1,
  `PHASE8-DESIGN-ACTIONS.html`, read) enumerates the surface as "q-style
  bindings, bracket application, symbol-key dictionary lookup, membership,
  and K-like reductions" and its supplemental fragment shows only `+/` and
  `&/` (`allPositive:&/0<amounts;`); LD-K1 additionally requires publishing
  "the exact supported array operations" with "located refusals" for the rest.
  Scalar infix `&` appears in none of the three sanctioning authorities.
- **Pre-lock attestation does not cure it:** scalar `&` IS attested on the
  pre-lock FC route — verified by grep:
  `FC01-vesting/karda/claim.karda:18 ok: signed & unlocked`,
  `FC02-hello-owner/karda/port.karda:17`, `FC04-nft-mint-one-shot/karda/port.karda:15,22,24`,
  `FC05-vault-claim-cancel/karda/claim.karda:20 ok: signer_ok & unlocked & paid_ok` (three conjuncts),
  `FC06-htlc-hashlock/karda/port.karda:16,21` and `refund.karda:25`. But the
  style guide's own law demotes pre-lock-only attestations: KRD-15(5)/(6)
  (`sections/karda.md:220-230`) lists `where` masks, `credential'`, `int'`,
  `tx`mint`` etc. — all attested in those same FC files — as "attested only
  on the pre-lock route; not in the locked contract". FC05's `&` chain sits in
  a file whose lines 8-12 are themselves KRD-15(5) pre-lock-only forms
  (percent comments, `credential'`, `where`) — read. Every pre-lock form the
  guide blesses for locked use (e.g. `>=` comparisons, KRD-09) is *also*
  attested in the locked fixture itself; scalar `&` is not.
- **Campaign precedent is uniform against it:** grep across all
  `examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda` — the only
  non-comment uses of infix `&` are this artifact and CU-088 (an unreviewed
  W4 sibling, same wave, not accepted precedent). Every `&` in accepted
  artifacts (CU-092:29, CU-110:85, CU-137:39, CU-150:112, CU-086) is inside
  slash comments quoting source `&&` or the sanctioned-set text. The accepted
  locked kernels CU-084 (:58-60) and CU-089 (:78-80) use single comparisons
  only — exactly what LIMITATIONS.md:69 concedes ("no locked-form artifact
  chains three conjuncts").
- **Sanction-citation defect in the header:** artifact:93-95 asserts "Scalar
  comparisons and the scalar & conjunction over short per-leg bindings are
  the attested family idiom (KRD-08, KRD-11)". KRD-08
  (`sections/karda.md:106-113`) attests `+/`/`&/` **reductions** over vectors
  and warns against unreduced Boolean vectors; it does not attest the infix
  verb. KRD-11 attests the per-leg binding naming (which the artifact uses
  correctly). The citation overstates sanction — folded here into F-1 because
  LIMITATIONS.md:69 discloses the true weakness and requests adjudication, so
  this is a sanction error, not a honesty-class fabrication (see §4).
- **Exact correction (fresh revise lane):** respell both conjunctions inside
  the sanctioned set. Recommended — the KRD-07 canonical conjunction shape
  ("sequence independent conditions as separate ``require["msg";cond];``
  statements with *distinct messages*, then end the lambda with the Boolean
  atom ``1b``", `sections/karda.md:96-101`), grounding each message in the
  source's own abort text (`:46` "Input and output indices must be in
  ascending orders"; the position leg fails under the same source abort):

  ```karda
  pairAdmissibleAtPosition:{[i;in0;out0;in1;out1]
    require["input position mismatch";i=in1];
    require["input index must ascend";in1>in0];
    require["output index must ascend";out1>out0];
    1b
   };
  ```

  and for `indexPairsAscending` the two guard equivalents of `:120`. Both
  `require` and `1b` are explicitly in the KRD-15 sanctioned list, so this
  spelling uses only sanctioned forms. (Alternative pure-Boolean-result
  spelling — `legs:(atPosition;inAscends;outAscends); admissible:&/legs;` —
  uses the sanctioned `&/` reduction but introduces vector enlistment
  `( ; ; )`, itself unattested in any locked source; I do not recommend it.)
  **Controller alternative:** if the controller adjudicates scalar infix `&`
  as sanctioned for the locked surface (it is elementary q and idiomatic per
  FC05), record that ruling first — F-1 then closes with no artifact change;
  as reviewer I apply the law as written: closed set, `&` not in it.
  Whichever way it closes, artifact:93-95's "(KRD-08, KRD-11)" citation and
  LIMITATIONS.md:69's flag must be updated to match the shipped form.

All other forms used are sanctioned: multi-parameter pure lambda
`name:{[a;b;…] … };` (fixture:3 two-param; authority adapter lambdas 2–4
param); bindings `leg:expr;` (fixture:3-5); equality `=` and strict `>`
comparisons (KRD-15 "comparisons"; authority adapter `0=constrTag maybeData`,
fixture:5 `>=`); bare binding as infix operand (CU-084.karda:59
`mintedOrBurnt:movedCount>=1`); bare-name lambda result (CU-084.karda:60,
CU-089.karda:80); slash comments only (KRD-02 — no percent, no `plutus: v3`
preamble, no `on Tag:` dispatch: KRD-01 single layer confirmed); `};` closer
(fixture:7); no dossier algebra, no retired vector-leg route, no Unicode
(KRD-13; ASCII scan clean).

## 3. Class 3 — Idiomaticity: **PASS** (quality class; the one style concern is F-1's sanction side)

- Naming: entries `pairAdmissibleAtPosition`, `indexPairsAscending`
  lowerCamelCase (KRD-11 ✓); per-leg bindings `atPosition`, `inAscends`,
  `outAscends`, `admissible`, `ascending` — short lowercase (KRD-11 ✓).
- Structure mirrors the accepted same-repo projection kernels (CU-084
  `validateMintMinimal`, CU-089 `closedRangeValid`): header block → mapping
  narrative → per-projection contract comment → lambda. Consistent with
  campaign convention.
- The `&` chain itself reads exactly like the canonical FC05 idiom
  (`ok: signer_ok & unlocked & paid_ok`) — the defect is sanction, not
  style; if the controller adjudicates `&` sanctioned, this class needs no
  rewrite.

## 4. Class 4 — Honesty: **PASS** (blocking class, no finding)

Every companion claim I could test, tested:

- Artifact sha256 matches the ask; source sha256 matches the corpus pin
  (both `shasum -a 256`, §0). ✓
- VERIFICATION.md karda entry (exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
  1-line 1, column 1: unexpected character`) — **reproduced identically**
  (command and output in §6). ✓
- LIMITATIONS.md:69 "Scalar & is attested on the pre-lock FC route (FC01-FC06
  karda)" — verified by grep (six files, §2). ✓ "no locked-form artifact
  chains three conjuncts (locked kernels CU-084/CU-089 used single
  comparisons)" — verified by grep + reading both kernels. ✓
- LIMITATIONS.md:69 aiken_scott_utils "not vendored in the corpus checkout" —
  verified (`aiken.toml:24` pins `keyan-m/aiken-scott-utils`; no such
  directory under the corpus repositories). ✓
- Artifact header precedent citations — CU-084/CU-086 no-export disposition
  and CU-084-amounts/CU-089-bounds relocation all verified in those files. ✓
- Every source line-number cited in the header checked against the source
  read: :9-11, :18-56, :25, :31, :33, :34, :36, :37-39, :41, :43, :45-46,
  :50, :54, :58-67, :68-132, :75-76, :77, :79-80, :87, :88-90, :91, :107,
  :109, :112, :113-116, :117, :120, :124, :130 — all accurate. ✓
- Net-acceptance relation stated (KRD-17 requirement) in both records. ✓
- Not credited: SOURCE.md:14-15 "each lane re-verified independently
  (90/90 provenance_ok)" — a controller claim about other lanes I cannot
  re-run; this cell's hashes I verified myself. SOURCE.md/LIMITATIONS.md are
  controller-assembled from the self-report and were audited, not trusted.
- The one overstatement found (artifact:93-95's KRD-08/KRD-11 citation for
  scalar `&`) is paired with an accurate, explicitly flagged LIMITATIONS
  disclosure of the same point — judged a sanction error under class 2 (F-1),
  not a fabricated-evidence or concealed-overstatement case. No fake
  verification data found.

## 5. Class 5 — License/provenance: **PASS** (blocking class; two non-blocking notes)

Header (artifact:1-12) carries all required fields, each verified:
unit-id CU-087-utxo-indexer ✓, corpus-row CC-0087 ✓, source-repo
Anastasia-Labs/aiken-design-patterns ✓, source-commit
`dab0594…21cfc` ✓, source-path ✓, source-sha256 ✓ (matches my hash),
license MIT ✓ (matches the corpus row; no GPL/AGPL hygiene issue),
purpose spending ✓ (§1), base-commit `2c2700d…c36f` ✓ (git ancestor of HEAD),
date 2026-09-28 ✓ (consistent across artifact/SOURCE.md/VERIFICATION.md and
the W4-selection date), lane `w4-cu-0087-karda`, reviewer `queued`.

Non-blocking notes for the controller (not findings):
1. **N-1** — reviewer field reads `queued (a senior review is pending; you
   never self-accept)` (artifact:12). The essential token is `queued`, which
   is correct for a first-round artifact (the ask's queued-plus-reviewer-id
   form is for artifacts already through an earlier round); the parenthetical
   is commentary, not a self-fill. Plain `queued` (as CU-084/086/089 ship)
   would be the exact KRD-19(1) form.
2. **N-2** — lane id `w4-cu-0087-karda` follows the accepted campaign
   convention (`w1-cu-089-karda` was explicitly adjudicated correct in the
   CU-089 r2 round) but KRD-19(2)'s literal text prescribes
   `wave-<unit-slug>-karda` — the same recorded controller-normalization
   tension the unit's adabasic lane flags for ABA-24(2) (LIMITATIONS.md:53).
   Also for controller awareness: the cabol sibling's header records
   `purpose: none (pure library; spending boundary disclosed)` while the four
   other siblings record `spending` (SOURCE.md:20 vs :26,:32,:38,:44) — one
   policy story told with two tokens; the karda recording is the
   CU-084-consistent one and needs no change.

## 6. Class 6 — Parse evidence: **PASS** (blocking class, no finding)

VERIFICATION.md:30-35 records the mechanical gate for karda. I reproduced it
myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
$ echo $?
1
```

Exit 1 and diagnostic identical to VERIFICATION.md:33-35 (mechanical state
`parse-rejected-route-prelock`, matching the ask's stated law). Baseline
context also reproduced — the locked fixture itself rejects the same way:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character   (exit 1)
```

so the artifact's rejection fires at its first locked-surface character (the
line-1 slash comment), i.e. it is the locked-surface class of rejection, not
evidence of a deeper invented form. Note the route rejection cannot validate
the deeper forms either — A3 was judged by sanction, not route acceptance,
which is exactly how F-1 was found.

## 7. A6 determination — **a6_confirmed: false**

Rubric §5 bar: (a) every locked-surface form authority-sanctioned — **fails**
on scalar infix `&` (F-1); (b) parse failure reproduced and logged — **holds**
(§6). Since (a) fails, accepted-pending-route is not conferred this round;
the artifact is one bounded respell (or one controller sanction ruling)
away.

## 8. Checks run (this session, all commands live)

1. `shasum -a 256` on artifact + corpus source (both match pins).
2. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   as above (ask's named check, at the named scale, from the named cwd).
3. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, same first-line diagnostic (baseline reproduction).
4. `grep -rn '&' examples/family/contracts/*/karda/*.karda` — scalar `&`
   attestation census across FC00-FC07 (six files, §2).
5. `grep -n '&' examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda` —
   campaign-wide infix-`&` census (only CU-087 + unreviewed CU-088 in code).
6. Full reads: source (132 lines), artifact (133), three companions, style
   guide, rubric, fixture, FC05 claim.karda, CU-084/086/089 karda artifacts;
   targeted reads of PHASE8-DESIGN-ACTIONS.html §"Karda actions",
   W4-selection.md, precedent REVIEW.md verdict lines.
7. `git cat-file -t` + `git merge-base --is-ancestor` (base commit),
   `git log --oneline -- <artifact>` (7d4a1a0ee), `git status --porcelain`
   (clean).
8. `LC_ALL=C grep -c $'[^ -~\t]'` → 0 (pure ASCII).
9. Corpus checkout search for vendored aiken_scott_utils (absent; pinned at
   `aiken.toml:24`).

## 9. What I did NOT check

- Did not run `dune build`/`make` or any parser beyond the two `karda check`
  invocations above (ask forbids builds; none were needed — the binary was
  present and fresh).
- Did not read or write any campaign ledger (campaign.lock.json,
  catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md); the lane-id-vs-coverage.jsonl match (KRD-19(2)) rests on the
  accepted CU-089-r2 adjudication of the same form, not on my ledger read.
- Did not verify SOURCE.md's "90/90 provenance_ok" beyond this cell (other
  lanes' re-verifications are not re-runnable here).
- Did not review the four sibling artifacts (cabol/pascard/adabasic/cardalog)
  — out of scope for this dossier; sibling mentions here are only what
  SOURCE.md/LIMITATIONS.md assert and what cross-language consistency
  (KRD-18) required me to note (N-2).
- Did not adjudicate foldl4's increment timing (dependency not vendored); the
  flagged uncertainty is immaterial to the rendered code (§1).
- Did not credit any SOURCE.md/LIMITATIONS.md statement as proof — each was
  audited against the artifact, source, or a live command (§4).

## 10. Corrections for the fresh revise lane (round 1 of ≤2, plan L-5)

1. **(F-1, blocking)** Respell `artifact:108` and `artifact:120` without
   scalar infix `&` — recommended KRD-07 form: three (resp. two)
   `require["<distinct message>";<leg>];` guards + terminal `1b`, messages
   grounded in the source's `:46`/`:124` abort text (exact spelling in §2).
   Controller alternative: record a sanction ruling for scalar infix `&`
   first, in which case no artifact change is needed for this item.
2. **(F-1 companion)** Update `artifact:93-95` (drop the KRD-08/KRD-11
   attestation claim for scalar `&`; cite KRD-07 if the guard form ships) and
   keep LIMITATIONS.md:69 in sync with whichever form ships.
3. **(N-1, non-blocking)** Plain `reviewer: queued` on the header line.
