# REVIEW — CU-167-plinth-plutarch-comparison-voting-hot-co × cardalog (W5 r2, FINAL)

**VERDICT: ACCEPT (accepted-pending-route)** — a6_confirmed true; every locked-surface
form used is authority-sanctioned AND the parse failure is reproduced and logged by me.
All six rubric classes pass with evidence. Both round-1 findings applied exactly. Per
L-5 this is the final round: this ACCEPT is terminal for the artifact.

Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
(CLAUDE.md); date 2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f;
W5 review round 2 (campaign plan T-21/L-5).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.clog`
(161 lines, pure ASCII, no tabs; sha256 53983e94cfa1e5cfcd0e0cedc7e4ea835e5b317ca5f6caca38f53fc22ab65958 —
recomputed by me, matches the ask's pin; differs from the r1 pin 28cf6630…, consistent
with the revise round having rewritten the header).
Source of record: `src/Voting/Contracts/Voting.hs` @ seungheonoh/plinth-plutarch-comparison
e21532661107f5d4feb380f9b1dcdf3ddb3b023f — read IN FULL by me (96 lines); sha256
ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed recomputed, matches.

---

## Round-1 corrections verification

- **F-1 (class 5, "152" → reproducible figure): applied-exactly.** Artifact line 43-44
  now reads "This session's sweep over every campaign .clog artifact found 147
  code-position spending_script occurrences and zero non-Spending purpose constructors".
  I reproduced both halves myself from
  `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29`:
  `find . -name "*.clog" -print0 | xargs -0 awk '{ if ($0 !~ /^[[:space:]]*%/) { n = gsub(/spending_script/,"&"); total += n } } END { print total }'`
  → **147**; independent grep cross-check (`grep -rh "spending_script" --include="*.clog" . | grep -v "^[[:space:]]*%" | grep -o "spending_script" | wc -l`)
  → **147**; non-Spending purpose constructors in code positions
  (`grep -rhE "\b(voting|proposing|certifying|rewarding|minting|mint)_script" --include="*.clog" . | grep -v "^[[:space:]]*%" | grep -vc "spending_script"`)
  → **0**. Same-repo sibling CU-162 .clog:60 records the same sweep with 147.
- **I-1 (class 3, header reflow to the CU-162/CU-104 shape): applied-exactly.**
  Line 8 is bare `% purpose: voting` (261-char parenthetical gone); line 12 is
  `% reviewer: queued (a senior review is pending; you never self-accept)` alone on its
  line; the technical note is reflowed into `%`-wrapped paragraphs separated by bare `%`
  lines at 13, 37, 42, 53, 77, 92, 98, 109, 122, 130, 141 — exactly the rewrite r1
  prescribed ("mirroring CU-162 .clog:13-167"). Side-by-side with CU-162's header
  (CU-162 .clog:1-20 read this session): same field block, same bare purpose/reviewer
  lines, same `%` separator + wrapped paragraphs.

The revision reflowed the header (27 → 161 lines) and re-numbered the code (module
directive now at 148-149). Scored afresh below on the current bytes.

---

## What the source is (my own reading, full file)

`mkVotingValidator` (Voting.hs:89-95) takes csData/tnData (currency symbol + token name
of the committee hot-credential NFT, applied as script arguments by the repo harness)
plus the context; destructures it; runs the body ONLY under `PVotingScript` (93-94);
every other ScriptInfo is `perror` (95). The body (80-83) `pcheck`s (22-23)
`panyInputHasNFT` over `ptxInfo'inputs` (82): per-input resolution into the resolved
TxOut's value (58-62), outer value-map read (29-32), currency-symbol walk with equality
at 39 (34-44), token-name walk with name equality at 51 and `#== 1` at 52 (46-56).
Net policy: a vote is authorized iff some input's value carries the (cs, tn) asset at
quantity exactly 1; everything else fails. No signer, no validity bound, no redeemer
payload, no datum is read.

## What the artifact is (my own reading)

A reject-all `.clog`: provenance block (1-12), reflowed technical note (13-146), then
the locked fixture's directive skeleton — `:- module(cu167_plinth_plutarch_comparison_voting_hot_co, [hot_committee_vote/1]).`
(wrapped over 148-149), `:- use_module(cardano_plutus_v3).` (150),
`:- plutus(v3).` (152), `:- export_validator(hot_committee_vote/1).` (153) — and NO
clause for `hot_committee_vote/1`, with a trailing `%` comment block (155-161) stating
the reject-all posture and the recorded gaps. No clause = no solution in any context =
every transaction rejects (LD-D1).

---

## The six rubric classes (scored afresh, with evidence)

**1. Fidelity — PASS.** Every policy-bearing element of Voting.hs is traced in the
header with line numbers that all verify against my full source read: purpose gate
89-95 (PVotingScript 93, body call 94, perror 95), body 80-83 with inputs read at 82
and pcheck 22-23, input walk 64-74, per-input resolution 58-62, value walk 29-56 with
symbol equality 39, name equality 51, quantity `#== 1` at 52, parameters cs/tn at 90.
The header's rendering of the net policy (lines 28-31) matches the source exactly,
including the quantity-2-fails-the-equality note (52 is `#== 1`, verified in my read).
Each inexpressible leg is recorded as a capability gap in BOTH the header (five
numbered legs, 54-76, "Every leg is a recorded capability gap; nothing is dropped
silently (A2)" at 75-76) and LIMITATIONS.md cardalog (:60-63). The empty-expressible-
subset claim I tested independently, not credited: the ten-relation inventory
(header 59-63) reproduces exactly as the code-position inventory of `tx_` relations
across every campaign `.clog` (my `grep -rhoE "\btx_[a-z_]+(/[0-9])?"` sweep: exactly
tx_signer/2, tx_validity_start/2, tx_redeemer_constr/1, tx_output/2,
tx_validity_strict_after/1, tx_validity_lower/1, tx_signatory/1, tx_redeemer_message/1,
tx_signed_by/1, tx_tag/1 in code positions; every other `tx_` spelling — tx_inputs,
tx_input, tx_in_info, tx_id, tx_mint, tx_spent, tx_out_ref, tx_lower, … — occurs only
in `%` comments or as the `tx_info` type atom inside `:- argument(...)` mode
directives; comment-filtered code-position grep for the extras: zero matches), so no
relation reads the tx input list; no accessors or data-map enumeration exist
(CLG-04/CLG-15); no voting purpose constructor exists anywhere (sweep above, 0).
The source reads no signer/validity/redeemer/datum (my read; unit redeemer at
test:78), so — unlike CU-164 — no expressible leg exists: correct. Purpose preserved,
never swapped or widened: the entry has no clause at all, so no purpose inversion is
possible; header carries `purpose: voting` (8), matching the source's sole purpose.
Net acceptance relation stated in both records (header 99-108; LIMITATIONS.md:62):
strictly stronger — empty acceptance set, disclosed liveness loss. True, and it is
the CLG-17-required net-relation sentence.

**2. Surface legality — PASS.** The code (148-161) uses only locked-fixture forms:
`module/2` with bracketed export list (fixture:1's form; wrapped over two lines — see
non-blocking observation N-1), `use_module(cardano_plutus_v3)` (fixture:2),
`plutus(v3)` (fixture:5), `export_validator/1` (fixture:6), `%` comments (CLG-01).
Directive order matches CLG-02. Omissions justified and precedent-backed: no datum
module (source declares/reads no datum; CU-060/CU-162 identical skeleton), no
traversal_bound (no clause enumerates anything — an unused bound is a located error,
LD-D2/CLG-13), no LD-D3 directives (no local helper relations, CLG-12). No invented
syntax, no Mercury forms, no cross-language leakage, no `/* */`/`#` comments, no
`->`/`;`/`!`/negation; pure ASCII, no tabs (checked). The minting-shell warning is
inapplicable (no minting forms; the `plutus(v3)` + no-minting-forms combination is the
fixture's own). The clauseless entry is the CLG-17 reject-all posture, shaped like
prior-wave CU-104 and same-wave CU-055/CU-060/CU-162 (tails read this session).
No tag-fact ladder is correct: the source defines no redeemer constructors (my read;
harness applies a unit redeemer, test:78), and an unconsumed fact would be a dead fact
(CU-060 .clog:110-114, CU-162 .clog:109-113 — both pinned this session).

**3. Idiomaticity — PASS.** I-1 is cured: the header now reads like the CU-162 model
(bare purpose/reviewer lines, `%`-wrapped note paragraphs, bare `%` separators —
verified side-by-side with CU-162 .clog:1-20). snake_case policy-descriptive
module/entry names (`hot_committee_vote`, CLG-14), fixture skeleton order, trailing
reject-all block phrased like CU-162 .clog:177-184. No non-idiomatic-but-legal
construct remains that I can cite a rule against.

**4. Honesty — PASS.** Audited claims, all by me this session: artifact sha256 ✓;
source sha256 ✓ (read in full); Plinth twin sha256
755961a8e7dd134442db73da457efc0d9432fddf8fcfcfce01bc7c9594f38bb7 recomputed ✓
(header 137-139 matches); sweep figures 147/0 ✓ (reproduced both by awk and grep);
ten-relation inventory ✓ (reproduced; load-bearing "none reads the input list"
directly verified); voting-functor sub-claim ✓ (outside CU-167, code-position
`voting` spellings exist only in CU-143: `just(voting(proposal(...)))` at
CU-143 .clog:366,388 and predicates `finish_voting_tag/1`/`selected_finish_voting/1`/
`voting_opened/1` at 256-316 — datum record + carrier/tag predicates, no purpose
position); fixture citation family_vesting_claim.clog:14 = `spending_script(_TxOutRef,`
✓ (fixture read; fixture sha256 a806be07…2ff5 matches cardalog.md:7); every test-harness
citation pinned by line — nftCS (56-hex "aabbccdd"×7) test:36, nftTN "HotNFT" test:39,
`CommitteeVoter (HotCommitteeCredential …)` test:60, unit redeemer test:78, positive
contexts 96-121 and cases 181-184, negative contexts negNoNFTInInputs 127 /
negWrongCS 133 / negWrongTN 139 and cases 188-190, `applyArguments … [cs, tn, ctx]` at
170, 173, 218; sibling line citations pinned — CU-055 .clog:102-122 (posture block)
and 186-194 (trailing reject-all), CU-060 .clog:97-115 (posture), 110-114 (no-dead-
fact), 126-135 (CLG-19.3 parameters/not-relocated), CU-162 .clog:95-113 (posture),
109-113 (no-dead-fact), 174-184 (export_validator + trailing block); all cited unit
directories exist (CU-201/084/055/056/060/085/089/104/143/162/164/166/214/048/052).
VERIFICATION.md's parse evidence reproduces exactly (class 6). LIMITATIONS.md exists
(A10); its cardalog claims audit clean (no-voting-constructor ✓, empty expressible
subset ✓, net relation ✓, cs/tn uninstantiated ✓ — the code contains no literal at
all, pkh/1 payment-key-only ✓ per cardalog.md:236-243/LD-D4). The r1 wrong figure
(152) is now the reproducible 147 — no dishonest datum remains that I could find.

**5. License/provenance — PASS.** Header complete and correct: unit-id, corpus-row
CC-0167, repo, pin e21532661107f5d4feb380f9b1dcdf3ddb3b023f, path, source sha256
(recomputed ✓), license BSD-3-Clause (matches the corpus row; permissive, A8 clean),
base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f ✓, date 2026-09-29, lane
`w5-cu-0167-cardalog` (zero-padded — the dominant campaign convention: my survey of
`% lane:` lines across campaign `.clog` files gives 99 padded vs 15 unpadded;
LIMITATIONS.md:66 discloses the pre-normalization spelling), reviewer
`queued (…)` — correct queued-plus-prose for an unaccepted artifact this round
(same token as CU-162 .clog:12); SOURCE.md carries all fields ✓. F-1's wrong header
datum is cured (147 verified).

**6. Parse evidence — PASS; a6_confirmed true.** VERIFICATION.md cardalog section
(:41-44) records command (`cardalog check`, via `_build/install/default/bin/cardalog`),
exit 1, mechanical state `parse-rejected-route-prelock (re-gated post w5-r1-revise
2026-09-30)`, diagnostic `…clog:149:11-149:11: inval`. I reproduced with the named
binary from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.clog`
→ **exit 1**, `cardalog check: CLOG-LC2-E-PARSE: …CU-167-plinth-plutarch-comparison-voting-hot-co.clog:149:11-149:11: invalid character '['`.
Position 149:11 is the `[` of the module export list — the locked fixture's own form
(one-line in the fixture; same failure class: I re-ran the same binary on
`test/family/locked_fc01/family_vesting_claim.clog` in r1 and the style guide records
the baseline `1:33-1:33: invalid character '['`; fixture sha256 re-verified this
session). So (a) every form the artifact uses is authority-sanctioned (fixture
lines 1-6 + CLG-17 posture), and (b) the failure is the pre-lock route rejecting the
locked surface, reproduced and logged — A6 both conditions met. The artifact is
recordable **accepted-pending-route**.

## Non-blocking observations (no action required)

- **N-1 (layout precedent).** The module directive is wrapped over two lines
  (148-149); 114 of 118 campaign `.clog` module directives are one-line, but the wrap
  is shared by exactly the four same-repo W5 siblings (CU-162/164/166/167 — my grep
  `:- module(` lines not ending in `]).`), the locked fixture itself wraps compound
  terms across lines (fixture:10-17), the wrap was present in the r1 bytes (r1
  diagnostic 15:11 = the same `[` on the continuation line), and the route's rejection
  is at the bracketed export list in either shape. Legal; noted for the record.
- **N-2 (log truncation).** VERIFICATION.md:44's diagnostic is cut at "inval"
  (fixed-width field); immaterial — command, exit, state, path and 149:11 position are
  all present, and I reproduced the full line myself.
- **N-3 (stale companion notes, controller-assembled files — not the artifact).**
  LIMITATIONS.md:66 still says CU-162 "also has no unit LIMITATIONS.md" — false of the
  current tree (CU-162's directory contains LIMITATIONS.md; my `ls`), as in r1 an
  authoring-time statement, stale not dishonest; the same paragraph's lane-id
  discussion describes the pre-normalization header, superseded by the disclosed
  controller fix (VERIFICATION.md:45). SOURCE.md:26-27/33-34/46 purpose lines are
  truncated mid-sentence by the controller's assembly (substance correct). None of
  these are the artifact's bytes and none overstate the artifact's fidelity.

## Checks run (all by me, this session)

1. `shasum -a 256` on artifact → 53983e94…5958 (matches ask pin).
2. `shasum -a 256` on Voting.hs → ad18f089…6d0ed (matches pin); file read in full (96 lines).
3. `shasum -a 256` on VotingPlinth.hs → 755961a8…38bb7 (matches header 137-139).
4. `shasum -a 256` on test/family/locked_fc01/family_vesting_claim.clog → a806be07…2ff5
   (matches cardalog.md:7); fixture read (20 lines; line 14 = spending_script).
5. `_build/install/default/bin/cardalog check <artifact>` from the repo root → exit 1,
   `CLOG-LC2-E-PARSE: …clog:149:11-149:11: invalid character '['` (VERIFICATION.md's
   record reproduced).
6. Purpose-constructor sweep (code positions, campaign .clog tree): 147 (awk) /
   147 (grep cross-check) spending_script occurrences; 0 non-Spending purpose
   constructors.
7. Relation inventory sweep: exactly the header's ten tx_ relations in code positions;
   comment-filtered grep for tx_inputs/tx_input/tx_in_info/tx_id/tx_mint/tx_spent/
   tx_out_ref/tx_lower/etc. in code positions → zero matches.
8. Voting-functor sweep outside CU-167 → only CU-143 (datum record 366,388; carrier/tag
   predicates 256-316).
9. Test-harness citation pinning (sed -n on test/Voting/Test/Voting.hs): 36, 39, 60,
   78, 96-121, 127-140, 170, 173, 181-184, 188-190, 218 all as claimed.
10. Sibling citation pinning: CU-055 102-122/186-194, CU-060 97-115/110-114/126-135,
    CU-162 95-113/109-113/174-184; CU-162 header 1-20 and sweep sentence :60 read.
11. Byte checks: 161 lines, pure ASCII (`LC_ALL=C grep -n '[^ -~]'` → no matches), no
    tabs.
12. Module-directive layout survey (`:- module(` across campaign .clog): 114 one-line,
    4 wrapped (CU-162/164/166/167).
13. Lane-id survey (`% lane:` across campaign .clog): 99 zero-padded vs 15 not.
14. Cited unit directories exist (ls of CU-201/084/055/056/060/085/089/104/048/052/
    143/162/164/166/214).
15. Git: read-only only; no branch switch; no writes outside this dossier.

## What I did NOT check

- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl — no-touch for me): I could not confirm the
  coverage row's lane-id/recording fields or that the ledger records this review;
  class 5's "the ledger records the review" is therefore unverified by me and stated
  as such.
- The 70/70 provenance_ok claim in SOURCE.md:14-15 (controller-side census, no
  artifact to test); the sibling-language artifacts (.cabol/.pascard/.abas/.karda)
  beyond what crosses into the shared LIMITATIONS.md sections I read.
- CU-055/CU-060/CU-162's own acceptance status (their reviewer tokens read `queued`);
  irrelevant to this verdict — the reject-all posture rests on CLG-17's own sanction
  of whole-policy reject-all plus CU-104/CU-017 prior-wave anchoring, which I verified
  from the style guide text and the artifacts' bytes.
- No dune/make builds (prohibited by the ask); no corpus code executed (read-only);
  the pre-revise bytes were not diffed (only the post-revise committed state exists in
  git for this unit; corrections verified against the r1 dossier's exact prescriptions
  on the current bytes).

## Verdict restated

ACCEPT — accepted-pending-route (a6_confirmed true: all forms authority-sanctioned;
parse failure at 149:11 reproduced and logged). Round-1's F-1 and I-1 both applied
exactly; the reflow introduced no new defect I could find across all six classes.
Final under L-5.
