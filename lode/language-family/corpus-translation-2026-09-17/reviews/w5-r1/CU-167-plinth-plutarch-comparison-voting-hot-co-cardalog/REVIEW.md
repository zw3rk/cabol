# REVIEW — CU-167-plinth-plutarch-comparison-voting-hot-co × cardalog (W5 r1)

**VERDICT: REVISE** (2 findings: F-1 class-5 header-data accuracy [blocking, exact
correction below]; I-1 class-3 idiomaticity/layout [quality, rewrite suggestion below].
Classes 1, 2, 4, 6 pass with evidence. One revise round used; 2 remain under plan L-5.)

**a6_confirmed: true** — every locked-surface form used is authority-sanctioned AND the
parse failure is reproduced and logged by me (see checks).

Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
(CLAUDE.md); date 2026-09-29; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f;
W5 review round 1 (campaign plan T-21).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.clog`
(27 lines, pure ASCII, no tabs; sha256 28cf66304e43bb100404b13dabb33035dff53405641a314d8494826a4ccab5fa —
recomputed by me, matches the ask's pin).
Source of record: `src/Voting/Contracts/Voting.hs` @ seungheonoh/plinth-plutarch-comparison
e21532661107f5d4feb380f9b1dcdf3ddb3b023f — read IN FULL by me (96 lines); sha256
ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed recomputed, matches.

---

## What the source is (my own reading)

`mkVotingValidator` (Voting.hs:89-95) takes csData/tnData (currency symbol + token name
of the committee hot-credential NFT, applied as script arguments) plus the context;
destructures it; runs the body ONLY under `PVotingScript` (93-94); every other ScriptInfo
is `perror` (95). The body (80-83) `pcheck`s `panyInputHasNFT` over `ptxInfo'inputs`:
per-input resolution into the resolved TxOut's value (58-62), outer value-map read
(29-32), currency-symbol walk (34-44, equality at 39), token-name walk with quantity
exactly 1 (46-56, name equality at 51, `#== 1` at 52). Net source policy: a vote is
authorized iff some transaction input's value carries the (cs, tn) asset at quantity
exactly 1; everything else (non-voting purpose, no NFT, wrong cs, wrong tn, qty ≠ 1)
fails. The source reads no signer, no validity bound, no redeemer payload, no datum.

## What the artifact is (my own reading)

A reject-all `.clog`: provenance block (lines 1-12, one line per CLG-01), then exactly
the locked fixture's directive skeleton — `:- module(cu167_plinth_plutarch_comparison_voting_hot_co, [hot_committee_vote/1]).`
(14-15), `:- use_module(cardano_plutus_v3).` (16), `:- plutus(v3).` (18),
`:- export_validator(hot_committee_vote/1).` (19) — and NO clause for
`hot_committee_vote/1`, with a trailing `%` comment block (21-27) stating the reject-all
posture and the recorded capability gaps. No clause = no solution in any context = every
transaction rejects (LD-D1 semantics).

---

## Findings

### F-1 (class 5, header-data accuracy — blocking for ACCEPT, exact correction stated)

The header's expressibility argument states: "This session's sweep over every campaign
.clog artifact found **152** code-position spending_script occurrences and zero
non-Spending purpose constructors" (artifact line 12).

The number 152 does not reproduce. I measured, from
`/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29`:

- `find . -name "*.clog" -print0 | xargs -0 awk '{ if ($0 !~ /^[[:space:]]*%/) { n = gsub(/spending_script/,"&"); total += n } } END { print total }'` → **147**
- `grep -rh "spending_script" --include="*.clog" . | grep -v "^[[:space:]]*%" | grep -o "spending_script" | wc -l` → **147**
- variants (lines vs occurrences, comment-filter variants, +locked fixture, all of
  examples/+test/): 147 / 264 / 266 / 267 — none is 152; file counts 103/81/114 — not 152 either.
- The same-wave sibling CU-162 records the SAME sweep with the number that DOES
  reproduce: "found 147 code-position spending_script occurrences"
  (CU-162 .clog:60-61).

The load-bearing half of the claim DOES reproduce exactly: zero non-Spending purpose
constructors in code positions across every campaign `.clog`
(`grep -rhE "\b(voting|proposing|certifying|rewarding|minting|mint)_script" --include="*.clog" . | grep -v "^[[:space:]]*%" | grep -vc "spending_script"` → **0**),
and the voting-functor sub-claim reproduces (outside CU-167 itself, `voting` spellings in
code positions exist only in CU-143's GovState datum record `voting(proposal(...))` at
CU-143 .clog:366,388 and its carrier/tag predicates — grep this session). So the sweep
evidently ran and its conclusions are true; only the total is off by 5. That is a wrong
header datum stated as a measured result — not fabricated verification data (the parse
evidence proper is real and reproduces, checks below), so this is REVISE, not REJECT.

**Correction for the revise lane:** in artifact line 12, change "found 152 code-position
spending_script occurrences" to "found 147 code-position spending_script occurrences"
(or restate the sweep with the exact command and its output so the figure is
self-verifying). Nothing else in the argument needs to change; the conclusion
(spends-only surface, no voting_script head attested) is independently true.

### I-1 (class 3, idiomaticity — quality; rewrite suggestion)

The entire ~5,000-character technical note (source walk, purpose analysis,
expressibility, posture, parameters, skeleton notes, sibling citations, verification
note) rides on ONE header line — artifact line 12, appended to the reviewer field after
a double space — and the purpose line (line 8) similarly packs a 261-char parenthetical
onto the value. CLG-01 models "the technical part of the header" on the FC05 dispatch
multi-line `%` style (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:1-3`,
cited by cardalog.md:48-58); the accepted precedents use exactly that style — CU-041
(r1/r2 ACCEPT per CLG-16's own record) and CU-112/CU-005 (pilot ACCEPTs) wrap their notes
into `%`-prefixed paragraphs separated by bare `%` lines with the reviewer field bare on
its own line (CU-041 .clog:1-25 read this session); same-repo same-wave CU-162 does the
same. A W5 artifact deviating from that accepted precedent without recorded
justification is an idiomaticity finding per the review ask. Legal (CLG-01 permits any
`%` comment content; one `%` line per comment line), but non-idiomatic.

**Rewrite suggestion:** keep `% purpose: voting` bare (CU-162 spells `% purpose: proposing`),
keep `% reviewer: queued (a senior review is pending; you never self-accept)` on its own
line (CU-104 W3 form), then break the note into `%`-wrapped paragraphs separated by bare
`%` lines, mirroring CU-162 .clog:13-167. Apply F-1's number fix inside the same reflow.
Note: line 8's one-line shape is partly the disclosed controller unwrap; the dominant
deviation (line 12's run-on) is the lane's own layout, present in the final bytes.

### Non-blocking observations (no action required)

- LIMITATIONS.md cardalog uncertainty 1 says CU-162 "also has no unit LIMITATIONS.md".
  False of the current tree — `ls examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/`
  shows LIMITATIONS.md present (controller-assembled, like this unit's). Explicably an
  authoring-time statement (the controller assembles unit LIMITATIONS.md after the lanes
  write only their artifact), so I record it as stale context, not a dishonesty finding.
- SOURCE.md pascard/adabasic/cardalog "Purpose (header)" entries are truncated
  mid-sentence by the controller's assembly (e.g. SOURCE.md:46); substance correct.
- The header cites CU-055/CU-060/CU-162 as "precedents"; those carry w5 lane ids and
  `queued` reviewer tokens (CU-060 .clog:11-12 read this session), i.e. same-wave
  unreviewed records, not accepted precedent. The posture does not rest on them: CLG-17
  (style guide v1.1, 2026-09-23 — pre-W5) independently sanctions whole-policy reject-all,
  and CU-104 (W3, `w3-cu-0104-cardalog`, same reject-all shape read this session) and the
  pilot CU-017 disposition anchor it in prior waves.

---

## The six rubric classes (scored with evidence)

**1. Fidelity — PASS.** Every policy-bearing element of Voting.hs is traced in the
artifact header with line numbers that ALL verify against my full source read: purpose
gate 92-95 (PVotingScript at 93, perror fall-through at 95), body 80-83, input walk
64-74/82, per-input resolution 58-62, value walk 29-56, symbol equality 39, name
equality 51, qty==1 at 52, parameters cs/tn at 90, pcheck 22-23. Each leg is recorded as
a capability gap in BOTH the header (line 12, "Every leg is a recorded capability gap;
nothing is dropped silently (A2)") and LIMITATIONS.md cardalog (:57-63). The
expressible-subset-empty claim is one I tested independently, not credited: no voting
purpose constructor exists anywhere in the campaign (0 non-Spending `*_script`
occurrences, sweep above); no relation reads the tx input list (my code-position
inventory across all campaign `.clog` surfaces only tx_redeemer_constr/1, tx_signer/2,
tx_validity_start/2, tx_output/2, tx_validity_strict_after/1 — and the header's fuller
ten-relation list including tx_validity_lower/1, tx_signatory/1, tx_redeemer_message/1,
tx_signed_by/1, tx_tag/1 all exist in campaign files, none input-reading; tx_output/2 is
outputs-only per FC05 dispatch.clog:22 usage `sum(tx_output(Ben, Amount), ...)`); no
accessors or data-map enumeration exist (CLG-04/CLG-15). The source reads no signer,
validity, redeemer or datum, so — unlike CU-164 — no expressible leg exists: correct.
Purpose preserved, never swapped or widened: the body has no clause at all, so no
purpose inversion is possible; header carries `voting` (line 8), matching the source's
sole purpose. Net acceptance relation stated in both records (header line 12;
LIMITATIONS.md:61): strictly stronger — empty acceptance set, disclosed liveness loss.
That is the CLG-17-required net-relation sentence, and it is true.

**2. Surface legality — PASS.** The code (lines 14-19) uses only locked-fixture forms:
`module/2` with bracketed export list (fixture:1 — the exact form the pre-lock route
rejects in the fixture itself, see class 6), `use_module(cardano_plutus_v3)` (fixture:2),
`plutus(v3)` (fixture:5), `export_validator/1` (fixture:6), and `%` comments (CLG-01).
Directive order matches CLG-02. Omissions are justified and precedent-backed: no datum
module (source declares/reads no datum; CU-060/CU-162 identical skeleton), no
traversal_bound (no clause enumerates anything — an unused bound is a located error,
LD-D2/CLG-13), no LD-D3 directives (no local helper relations, CLG-12). No invented
syntax, no Mercury forms, no cross-language leakage, no `/* */`/`#` comments; pure ASCII,
no tabs (checked). The FC04-minting-shell warning is inapplicable (no minting forms).
The clauseless entry is the CLG-17 reject-all posture, shaped exactly like prior-wave
CU-104 and same-wave CU-055/CU-060/CU-162 (tails read this session). No tag-fact ladder
is correct here, not a gap: the source has no redeemer constructors to mirror (redeemer
is unit in the repo harness, test:78), and a fact with no consuming clause would be a
dead fact (CU-060/CU-162 no-dead-fact rule; header line 12 records this).

**3. Idiomaticity — finding I-1 above.** Everything else reads like the canonical
family: snake_case policy-descriptive module/entry names (`hot_committee_vote`, CLG-14),
fixture skeleton order, reject-all comment block phrased like CU-104/CU-060/CU-162.

**4. Honesty — PASS (with F-1 filed under class 5).** Audited claims and results:
artifact sha256 ✓; source sha256 ✓ (read in full); Plinth twin sha256
755961a8e7dd134442db73da457efc0d9432fddf8fcfcfce01bc7c9594f38bb7 recomputed ✓ (header
line 12's value matches exactly); every test-harness sibling citation verified by line —
nftCS test:36, nftTN "HotNFT" test:39, `someVoter = CommitteeVoter (HotCommitteeCredential ...)`
test:60, unit redeemer (`PlutusTx.toBuiltinData ()`) test:78, positive contexts 96-121
and test cases 181-184, negative contexts 127-140 (negNoNFTInInputs 127, negWrongCS 133,
negWrongTN 139) and test cases 188-190, `applyArguments script [cs, tn, ctx]` at 170, 173
and 218 (all grep -n pinned this session). VERIFICATION.md's parse evidence reproduces
exactly (class 6). LIMITATIONS.md exists (A10) and its cardalog claims audit clean:
no-voting-constructor ✓ (sweep), empty expressible subset ✓ (sweep), net relation ✓,
cs/tn not relocated and no literal fabricated ✓ (body contains no literal at all),
pkh/1-is-payment-key-hash-only ✓ (cardalog.md:236-243, LD-D4). The single unreproducible
datum is the 152 count (F-1); because the sweep's verifiable outputs are all true and
the neighboring artifact records the correct figure for the same sweep, I judge it an
inaccurate figure, not fabricated evidence — hence REVISE, not the class-4 REJECT.

**5. License/provenance — F-1 above; otherwise PASS.** Header block complete and
correct: unit-id, corpus-row CC-0167, repo, pin e21532661107f5d4feb380f9b1dcdf3ddb3b023f,
path, source sha256 (recomputed ✓), license BSD-3-Clause (matches the corpus row; permissive,
A8 clean), base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f ✓, date 2026-09-29,
lane `w5-cu-0167-cardalog` (controller-normalized zero-padded form — consistent with the
dominant campaign convention: w5-cu-0143, w4-cu-0146, w1-cu-0144, w3-cu-0131...),
reviewer `queued (…)` — correct for a first-round artifact (queued-plus-reviewer-id is
for later rounds only); the annotated form matches prior-wave CU-104 exactly. SOURCE.md
carries all fields ✓.

**6. Parse evidence — PASS; a6_confirmed true.** VERIFICATION.md cardalog section
records command/exit/state/diagnostic (`:15:11-15:11: invalid`). I reproduced with the
named binary from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.clog`
→ exit 1, `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.clog:15:11-15:11: invalid character '['`.
Position 15:11 is the `[` of the module export list — the locked fixture's own form: I
ran the same binary on `test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
`CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['`
(the exact baseline the style guide records, cardalog.md:26-27). So (a) every form the
artifact uses is authority-sanctioned (fixture lines 1-6), and (b) the failure is the
pre-lock route rejecting the locked surface, reproduced and logged — A6 both conditions
met. The artifact is eligible for `accepted-pending-route` once F-1 is corrected.

## Controller gate fix audit (asked-for, disclosed)

The controller's r1 fix is recorded in VERIFICATION.md:45 as "unwrapped the wrapped
purpose value onto one line; normalized the lane id to zero-padded form; pins unchanged
(verified from the fixed header)". I audited the FINAL bytes independently (the unit
directory is clean in git at commit c0069de32, the single W5 commit; no pre-fix bytes
available to diff — stated, not guessed):

- Lane id `w5-cu-0167-cardalog` (artifact:11): pure provenance metadata, not
  policy-bearing; aligns with the dominant campaign form (w5-cu-0143 et al.). Preserves
  the lane's expressed policy trivially. LIMITATIONS.md:65 disclosed the pre-fix spelling
  and the inconsistency — honest.
- Purpose line 8: the value still reads `voting` with the same explanatory parenthetical
  (source-faithful — PVotingScript is the file's only purpose); the unwrap is a
  line-joining, no semantic change. It contributes to I-1's layout finding only
  cosmetically.
- The policy-bearing body (14-19 + clauseless entry) is untouched by a header-only fix;
  the parse diagnostic position (15:11, module bracket) is unaffected by header edits.
- No finding was introduced or masked by the fix: F-1 (the 152 figure) sits in the
  reviewer-note prose on line 12 — the part the disclosure says was NOT touched (the fix
  touched the purpose value and lane id) — and the fix masked nothing I can detect: the
  pins (sha256/commit/base) all verify against reality.

## Checks run (all by me, this session)

1. `shasum -a 256` on artifact → 28cf6630…ab5fa (matches ask pin).
2. `shasum -a 256` on Voting.hs → ad18f089…6d0ed (matches pin); file read in full (96 lines).
3. `shasum -a 256` on VotingPlinth.hs → 755961a8…38bb7 (matches header's sibling citation).
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `CLOG-LC2-E-PARSE: …clog:15:11-15:11: invalid character '['` (VERIFICATION.md's record
   reproduced).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…:1:33-1:33: invalid character '['` (locked-fixture baseline reproduced;
   fixture sha256 a806be07…2ff5 matches cardalog.md:7).
6. Purpose-constructor sweep (code positions, campaign .clog tree): 147 spending_script
   occurrences; 0 non-Spending purpose constructors.
7. Relation inventory sweep (code positions): no input-list relation anywhere; the
   header's ten named relations all exist in campaign files; tx_output/2 outputs-only.
8. Voting-functor sweep: outside CU-167, code-position `voting` spellings only in CU-143
   (datum record + carrier/tag predicates).
9. Test-harness citation pinning: grep -n on test/Voting/Test/Voting.hs → 36, 39, 60, 78,
   96-121, 127-140, 170, 173, 181-184, 188-190, 218 all as claimed.
10. Byte checks: 27 lines, pure ASCII (`LC_ALL=C grep -n '[^ -~]'` → no matches), no tabs.
11. Lane-id convention survey across campaign .clog headers (w1-w5, padded vs not).
12. Precedent reads: CU-162 .clog (full), CU-060 tail+header, CU-055 tail, CU-104
    header+tail, CU-041 header+reviewer, CU-112/CU-005 reviewer tokens, CU-164/CU-166
    lane lines.
13. Git: `git log --oneline -- <unit dir>` → single commit c0069de32; `git status` clean
    for the unit dir (read-only commands only; no branch switch, no writes outside this
    dossier).

## What I did NOT check

- coverage.jsonl / review-log.jsonl / campaign.lock.json (campaign ledgers are no-touch
  for me): I could not confirm the coverage row's controller_fix field or that
  `w5-cu-0167-cardalog` matches the lane id recorded there; I judged the normalization
  only against on-disk artifact conventions.
- The pre-fix bytes of the artifact (not in git; only the post-fix committed state
  exists) — the gate-fix audit is an audit of final bytes plus the disclosed scope, not
  a diff.
- The 70/70 provenance_ok claim in SOURCE.md:14-15 (controller-side census, no artifact
  to test); the per-language claims of the four sibling artifacts (.cabol/.pascard/.abas/
  .karda) other than what crosses into the shared LIMITATIONS.md sections I read — they
  are outside this review's cell.
- No dune/make builds (prohibited by the ask); no corpus code executed (read-only).
- I did not verify CU-055's/CU-060's acceptance status (their reviewer tokens read
  `queued`); see the non-blocking observation above — the posture rests on CLG-17 and
  CU-104/pilot-CU-017 regardless.

## Verdict restated

REVISE — one revise round consumed, two remain (plan L-5). Exact corrections for the
fresh revise lane: (1) F-1: "152" → "147" in artifact line 12 (or restate the sweep with
its command and output); (2) I-1: reflow the header note into `%`-wrapped paragraphs
after a bare `%` separator line, bare `% purpose: voting`, reviewer annotation on its own
line (CU-162/CU-104 shape). On a clean re-review of those two edits this artifact is
ACCEPT-recordable as accepted-pending-route (a6_confirmed holds).
