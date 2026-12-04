# VERDICT: REVISE — whole-pilot senior review (campaign plan task T-17)

- reviewer: qwen3.8-max (qwen-alibaba-model-studio-intl), fresh context, reasoning xhigh
- date: 2026-09-23
- campaign base commit (surface pin): 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- repo HEAD at review time: 27ccab319a5bc9da9fa2567855774881db658fe2, branch
  `integration/corpus-idiomatic-translation-20260917` (corpus ledgers clean vs HEAD;
  all reads are the committed working-tree state)
- mandate: plan T-17 — "Senior review of the pilot as a whole (cross-language
  consistency of the same five units; do the five artifacts of one unit tell the
  same policy story?)". Audit questions 1–4 of the dispatch ask; per-artifact
  verdicts are NOT re-litigated absent concrete missed-defect evidence (ask §5).
- write-set law honored: this review wrote only `REVIEW.md` + `SHA256SUMS` inside
  `reviews/pilot-t17/`. No ledger, src/, test/, Makefile, examples/, or
  locked-surface-migration file was touched. git read-only; no builds; no corpus
  code executed; corpus read-only under the campaign corpus root
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`
  (from `campaign.lock.json` `corpus_root`).

## 0. Scope actually covered this session

- All 10 pilot units × 5 artifacts read in full or policy-body-complete
  (CU-005, CU-017, CU-019, CU-029, CU-032, CU-041, CU-084, CU-112, CU-148,
  CU-201 under `examples/corpus-idiomatic/cardano-2026-08-29/`), plus all 10
  `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`.
- All 10 pinned corpus sources located under the corpus root and sha256-verified
  against `SOURCE.md` (10/10 match; §6 check C2). Policy structure of each source
  read (auction.ak, escrow.ak, factory.ak call-site level, simple-transfer.ak,
  SimpleWalletTransactions.scala, vesting.ak, tx-level-minter.ak, vesting.py,
  PubKey.hs, nft.hl).
- Per-artifact dossiers: verdict tallies machine-checked over all 49 pilot-r1 and
  23 pilot-r2 REVIEW.md files; 12 dossiers read in targeted depth for the spot
  checks and threads (§6 check C5–C6).
- Machine checks run this session: coverage↔disk hash verification (50/50),
  dossier SHA256SUMS↔disk verification (all 77 dossiers, 1482 pinned entries
  classified), coverage state/parse-exit tallies, review-log row count,
  reviewer-token census, VERIFICATION section census, one external WebFetch of
  the pinned `sidan-lab/vodka` 0.1.23 `valid_after`/`valid_before` source
  (thread (a) evidence, re-derived independently of the r2 karda reviewer's fetch).
- Not run (law): parsers/compilers/builds, any corpus code, any write outside
  this dossier. Rubric scores were spot-checked, not re-derived for all 50 cells
  (ask §3 sampling scale honored and exceeded: 8 units spot-checked, §6).

## 1. Verdict and why

**REVISE.** The pilot's cross-language story is, with two exceptions, consistent
and recorded to an unusually high honesty standard (fail-open inversions flagged
in headers, "faithful over route-clean" applied, reviewer-forced net-acceptance
rewordings, hash-traceable revise chains, zero post-acceptance artifact drift —
§5). No systemic dishonesty; REJECT grounds are absent. But five exact cells
carry a cross-language contradiction or an honesty/ledger gap that must be fixed
before W1 scales it 20–40× (§2). All five are small, concrete, and named.

## 2. Blocking findings (REVISE cells — fix before W1)

**F-1 — CU-041 × cabol: one-tick fail-open boundary reading of vodka
`valid_after`, asserted as source-equivalent.**
Cell: `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:82-83`
(`VALIDATE TIME-RANGE … IS AT OR AFTER LOCK-UNTIL OF VESTING-DATUM`); artifact
comment :71-73 presents this as the mapping of `valid_after(tx.validity_range,
datum.lock_until)`.
Evidence: vodka 0.1.23 `valid_after` (my WebFetch of
`raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
this session): closed lower bound `b → b > t`; open `b → b >= t`; infinite →
False. Over the effective lower bound F (closed→b, open→b+1) both arms reduce to
**F > t (strict)**. Phase 8 authority
(`locked-surface-migration-2026-09-14/phase8-action-ledger.json`, CABOL action
acceptance_rule): "IS AT OR AFTER requires the validity interval to start at or
after the deadline … shared effective-lower-bound rule" ⇒ **F ≥ t**. The CABOL
compiler's strict verb is documented at `src/cps/transform_validate.ml:55-57`
("[ValidateTimeAfter] accepts iff deadline < effective start") ⇒ `IS AFTER` =
F > t = vodka exactly, and CU-005's accepted cabol cell uses it for the same
helper (`.cabol:142-143`, r1 ACCEPT). So `IS AT OR AFTER` accepts a closed lower
bound `b == lock_until` that the source rejects — a 1 ms fail-open on the only
bound class ledgers emit (closed; per CU-041 pascard LIMITATIONS :47 "the
inclusive lower bound wallets emit"). The ≥ reading was disclosed at smoke time
("AT OR AFTER = ≥", LIMITATIONS.md at git `6e405f1ed`; smoke-r1 dossier F-5) but
that disclosure no longer exists in the unit documentation (F-3) and predates the
campaign's own vodka verification (CU-041 cardalog/karda/pascard LIMITATIONS
:29/:35/:47; pilot-r2 CU-041-karda REVIEW.md:250 WebFetch confirmation).
Fix (either): (a) re-spell :82-83 strict (`IS AFTER`, CU-005 precedent) and
re-gate; or (b) keep the spelling and record an explicit deviation entry (with
the vodka evidence) in the restored cabol LIMITATIONS section, correcting the
comment's equivalence assertion. (a) is recommended: a sanctioned strict form is
fixture/grammar-attested (FC01:41, FC06:56) and already accepted in this pilot.

**F-2 — CU-041 × adabasic: same one-tick fail-open, with a rationale superseded
inside the same assembled file.**
Cell: `…CU-041-cardano-foundation-template-vesting-aike.abas:41`
(`REQUIRE Ctx.ValidityStart >= ClaimDatum.LockUntil`).
Evidence: ABA-14/LD-A3 (`sections/adabasic.md:219-227`): `Ctx.ValidityStart` is
the effective lower bound (closed t→t, open t→t+1) ⇒ `>=` ⇔ F ≥ t, one tick
weaker than vodka's F > t (F-1 evidence). LIMITATIONS.md :10 records the
inclusive choice as "Aiken valid_after inclusivity not locally verifiable …
source tests pass under either inclusive or strict reading" — while the same
LIMITATIONS.md :29, :35, :47 record three sibling lanes fetching vodka 0.1.23
and confirming strict, and pilot-r2 CU-041-karda REVIEW.md:250 independently
re-verified it. CU-005's accepted adabasic cell spells the same helper strict
(`.abas:43` `Ctx.ValidityStart > …`, r1 ACCEPT), so the strict form is
surface-attested for this language too. The per-artifact r1 reviewer (blind to
siblings by design) could not see the contradiction; T-17 can and does.
Fix: re-spell `>` and re-gate, or rewrite the adabasic entry as an explicit
accepted-deviation record citing vodka 0.1.23 (the "not locally verifiable"
justification must not stand as the record of final disposition).

**F-3 — CU-041 unit docs drop the cabol language entirely.**
Cells: `CU-041-…/SOURCE.md` (4 `##` language sections; no `## cabol`) and
`CU-041-…/LIMITATIONS.md` (4 sections; no `## cabol`). All nine other units are
5/5 (mechanical census, §6 C4). The cabol cell exists (artifact, coverage row,
VERIFICATION.md `## cabol` section). The cabol limitations record — including
the "AT OR AFTER = ≥" disclosure, the clawback scenario notes, the CONTAINS-idiom
flag — was the smoke-era single-language LIMITATIONS.md (85 lines at git
`6e405f1ed`, title "(CABOL)") that the pilot-assembly commit `be17e1b92`
replaced with the 4-language file; the cabol content was not carried over. The
pascard section :48 cross-references "the reviewed CABOL CU-041 pilot used AT OR
AFTER (CABOL LD-C effective-bound rule)" — a pointer to a record the unit docs no
longer contain. This is the one place in the pilot where a language's gap story
is materially under-reported relative to its siblings (ask question 2).
Fix: add `## cabol` sections to CU-041 SOURCE.md and LIMITATIONS.md (recoverable
from git `6e405f1ed` and the smoke dossiers), updated for the F-1 disposition.

**F-4 — CU-084 × pascard coverage row contradicts A6, its own gate evidence, and
the reviewer's recorded state determination; STATUS.md tallies inherit it.**
Cells: `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-084-pascard row
(`parse_exit: 0`, `diagnostic: "name: TransactionLevelMinting"`, `state:
"accepted-pending-route"`), `corpus-idiomatic/cardano-2026-08-29/STATUS.md:14-16,22-24`
("42 artifacts rejected by the pre-lock routes … 8 parse clean"; "8 `accepted`
(parse clean) / 42 `accepted-pending-route`"), `review-log.jsonl` row
pilot-r1-CU-084-pascard (`"resolution": "ACCEPT -> accepted-pending-route"`).
Evidence: plan A6 (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:287-291`)
permits `accepted-pending-route` **only** when the route rejects a locked-surface
form; this route **accepted** (exit 0, VERIFICATION.md pascard section). The r1
reviewer determined exactly this: pilot-r1 CU-084-pascard REVIEW.md:7
("recordable coverage state `accepted`, **not** `accepted-pending-route`: the
route accepts this artifact, exit 0") and :157 ("a6_confirmed = true. The
artifact uses no form that today's pre-lock route rejects, so
`accepted-pending-route` does not apply — the recordable state is plain
`accepted`"). Measured ground truth (§6 C3): 9 cells parse exit 0 (all pascard),
41 exit 1 — not 8/42. The integration mapping appears to have read the
reviewer's `a6_confirmed: true` field as "A6 applies" and inverted the
determination; no controller rationale for the override is recorded anywhere.
Fix: set the row state to `accepted` (or record an explicit dated rationale,
e.g. held pending the v1.1 shell-convention ruling — but then say so in the row
note), correct the STATUS.md tallies to 9/41, and note the mapping rule so the
W1 integration gate does not repeat the inversion.

**F-5 — CU-017 × pascard: redeemer-ABI position shift consequence unrecorded
(documentation-only fix).**
Cell: `CU-017-…/LIMITATIONS.md` pascard section :74 ("redeemer ABI is 2
constructors vs source 3") and artifact :41 `type EscrowAction = (Cancel,
Complete);`.
Evidence: source declaration order (hash-verified `escrow.ak:29-33`):
RecipientDeposit=0, CancelTrade=1, CompleteTrade=2. Phase 8 positionality —
"enum order, not spelling, carries the wire position" (CU-005 pascard
LIMITATIONS :82) — makes Cancel=Constr 0, Complete=Constr 1. Consequence: a
source-ABI RecipientDeposit(0) tx binds the Cancel policy, CancelTrade(1) binds
the Complete policy (both-signatures + crossed minimums instead of
either-signature unwind), CompleteTrade(2) matches no label. All cross-bindings
happen to land fail-closed, but none of this is recorded; the r1 dossier logged
only the count ("dropped; redeemer ABI 2 vs source 3 | b2 ✓",
pilot-r1 CU-017-pascard REVIEW.md:48). Contrast CU-005 pascard, which kept a
dead always-fail Withdraw branch precisely to avoid this shift and recorded the
reasoning (LIMITATIONS :81). The missed-consequence evidence is concrete, so
this is raised despite ask §5 (it does not overturn the ACCEPT verdict; the
rendering itself stands).
Fix: one LIMITATIONS entry recording the rebinding consequence and the
fail-closed direction of every mismatched case; pin the general rule in v1.1
(S-5). No artifact change required.

## 3. Ask question 1 — per-unit cross-language policy story

Per-unit one-liners are in §7. Summary: purpose is preserved or its
non-preservation is recorded in all 50 cells; the expressible policy decisions
coincide across languages wherever the surfaces allow; capability-gap stories
are per-language and honest. Contradictions found: F-1/F-2 (CU-041 boundary
tick, cabol+adabasic vs cardalog/karda/pascard — the only true cross-language
semantic contradiction in the pilot) and F-5 (unrecorded consequence). Near-
contradictions that are recorded-and-therefore-acceptable: per-leg fail-open vs
fail-closed posture splits (CU-005 BID/WITHDRAW, CU-017 deposit leg, CU-084,
CU-201 — S-2), CU-032 subject split (S/§4b), CU-084 purpose-token split (§4/S-3).

## 4. Ask question 4 — adjudication of the two queued cross-lane threads

**(a) vodka `valid_after` strictness.** Adjudicated on re-derived evidence:
vodka 0.1.23 (pinned in the templates' aiken.lock; not vendored in the corpus)
`valid_after(t)` = closed lower bound `b > t`, open `b >= t`, infinite → False;
i.e. **effective lower bound F > t, strict** (my WebFetch this session; same text
the pilot-r2 CU-041-karda reviewer verified, REVIEW.md:250). `valid_before(t)` =
effective upper bound < t. Against this:
- Correct and well-grounded (13 of 15 time-fence cells): CU-005 all five (cabol
  `IS AFTER`/`IS BEFORE`, adabasic `>`, karda effective-from `>`, cardalog
  `tx_validity_strict_after`, pascard `StartsAfter` — pascard/cardalog record
  the open-bound tightening, karda records the t+1 normalization edge); CU-041
  cardalog/karda/pascard (strict, grounded in the fetched 0.1.23); CU-112 all
  five (opshin `contains(make_from(deadline), range)` is a *different, inclusive*
  semantic — F ≥ deadline — and every language spells it inclusive, with the
  1 ms open-bound slack recorded in four sections and the karda
  "verdict-equivalent" claim scoped to ledger-reachable ranges by its r1
  reviewer, O2).
- Wrong-tick (2 cells): CU-041 cabol and CU-041 adabasic — F-1/F-2.
- Is each artifact's reading *internally justified and honestly recorded*? The
  13 correct cells: yes. CU-041 cabol: the form was authority-sanctioned and
  the ≥ mapping was disclosed at smoke time under honest residual uncertainty
  (smoke-r1 F-5) — but the disclosure was later dropped from the unit docs and
  never updated against the verified semantics: not honest *in current state*.
  CU-041 adabasic: honestly disclosed uncertainty, but the recorded
  justification is contradicted by evidence inside the same file: stale record.
- **Is a STYLE-GUIDE v1.1 mapping note the right disposition? Yes — with one
  correction.** The note must be pinned **per source helper, not per language**:
  the pilot proves every one of the five languages can spell both readings
  (cabol `IS AFTER`/`IS AT OR AFTER`; adabasic `>`/`>=`; karda `>`/`>=` over the
  effective `from` view; pascard `StartsAfter`/`StartsAtOrAfter`; cardalog
  `tx_validity_strict_after`/`>=`). STATUS.md item 4's framing ("CABOL
  effective-bound rule vs Karda/PasCard strict readings — language rules
  differ") misdiagnoses the split: under the shared effective-bound
  normalization all five rules coincide; the divergence was two per-cell
  judgment calls, not a language-rule difference. v1.1 should pin: vodka/
  cocktail `valid_after(t)` → strict effective (F > t) per language spelling;
  `valid_before(t)` → effective-end < t; opshin `contains(make_from(d), r)` →
  inclusive (F ≥ d); plus the open-bound raw-reading nuance karda/pascard/
  cardalog recorded. And the two wrong cells must be fixed (F-1/F-2) — a
  mapping note alone would leave known fail-open exemplars in the W0-candidate
  unit that W1 lanes will copy.

**(b) CU-032 Scalus wallet rendering.** The row's source
(`SimpleWalletTransactions.scala`, hash-verified) is off-chain TxBuilder code
over a plain pubkey address ("No Plutus contract is required", :13) plus a
"going beyond the spec" MultiSigWallet native `Timelock.MOf` script (:49-88).
**Disclosure: consistently disclosed — yes, in all five cells.** Every artifact
header and every LIMITATIONS section states (i) the source defines no Plutus
validator, (ii) which leg it rendered and why, (iii) what it dropped: adabasic
(multisig policy, fail-closed REJECT because m-of-n is inexpressible), cabol
(m-of-n via datum-carried owners/required, OCCURS 5 cap recorded, "the
single-owner simple wallet is the 1-of-1 instance"), cardalog (2-of-3 with
three disclosed 56-hex placeholder owners, "not source values"), karda
(single-owner wallet leg; multisig recorded as gap; "the m-of-n degenerate case
required=1 … is exactly the policy below"), pascard (single-owner wallet leg;
multisig gap recorded; "a reviewer could prefer the multisig half").
**Consistency of the rendering itself: split.** Three cells render the m-of-n
multisig policy, two render the single-owner wallet; the unit set therefore
tells two related-but-different policy stories (bridged only by the recorded
1-of-1 degeneration observation in the cabol and karda sections). No cell is
dishonest — the split is the aggregate of five independently reasonable,
individually disclosed choices over an ambiguous row (units.jsonl CC-0032
retains it "as W1 native-policy unit per catalogue purpose"). Disposition: not
a REVISE cell (no misrecording), but W1-blocking as a convention gap — W1 is
the native-policy wave and will multiply such rows. v1.1/work-order template
must pin (i) a row-subject selection rule for contract-free rows ("render the
on-chain leg if one exists — here the native script; record the off-chain leg
as context"), and (ii) the placeholder-vs-datum-carrier-vs-fail-closed strategy
for parameters with no source literal (four different strategies were used
across the five cells; S-4).

## 5. Ask question 2 — honesty consistency across the five sections

Granularity is even and high across languages and units: every section carries
per-condition gap records with source line cites, net-direction statements
(fail-open/fail-closed/widening/tightening), and a "Lane uncertainties for the
reviewer" block. The pilot's honesty machinery demonstrably worked: r1 forced
cardalog CU-017 to replace a false "fail-closed" claim with the exact
"neither weaker nor stronger" net relation (LIMITATIONS :48, r1 F-2/C3);
pascard CU-201 recorded its own weakening with source citations into the Helios
book and the residual-SC implementation ("faithful over route-clean"); CU-005
pascard kept a dead branch to protect the wire ABI and said why. Material
exceptions, all named in §2: CU-041 cabol section missing (F-3), CU-041
adabasic stale rationale (F-2), CU-017 pascard unrecorded ABI consequence
(F-5), CU-084 pascard ledger-row inversion (F-4). Trivial: CU-201 cardalog is
the only section not noting the dropped `.trace("NFT1: "/"NFT2: ")` diagnostics
(all four siblings note them; no policy effect — S-8). No language
systematically under-reports; no REJECT-grade pattern.

## 6. Checks run this session (ask question 3 — sampling, exceeded: 8 units)

- **C1 coverage↔disk integrity (all 50 cells).** python sha256 over every
  `coverage.jsonl` row's `artifact` vs `artifact_sha256`: **ok 50 bad 0**.
- **C2 corpus-source pins (all 10 units).** `shasum -a 256` on each pinned
  source under the corpus root vs `SOURCE.md` `Source sha256`: **10/10 match**
  (eda26f…auction.ak, b18ccb…escrow.ak, da24a7…factory.ak, 63a456…simple-transfer.ak,
  689b3c…SimpleWalletTransactions.scala, 88fa5b…vesting.ak, b586a8…tx-level-minter.ak,
  9bff76…vesting.py, c16a63…PubKey.hs, aeb154…nft.hl). Corpus code never executed.
- **C3 registry tallies.** coverage.jsonl: 50 rows; states 8×`accepted` +
  42×`accepted-pending-route` (matches STATUS.md text); parse_exit Counter
  {1: 41, 0: 9} — the nine exit-0 cells are all pascard, so STATUS's "8 parse
  clean / 42 rejected" is off by one (F-4). review-log.jsonl: 77 rows (matches
  STATUS). Dossiers: 49 (r1) + 23 (r2) directories; r1 verdict tally from the
  REVIEW.md files: 26 ACCEPT / 23 REVISE / 0 REJECT; r2: 23/23 ACCEPT — both
  match STATUS claims.
- **C4 unit-doc census.** `## `-section counts: SOURCE.md and LIMITATIONS.md
  5/5 for nine units, 4/4-languages for CU-041 (no cabol; F-3); VERIFICATION.md
  5/5 for all ten units (CU-041 includes cabol).
- **C5 dossier-pin integrity (all 77 dossiers).** Every SHA256SUMS entry under
  `reviews/` re-hashed against current disk (1482 hashed entries; comment lines
  and four r2 `git show` annotation lines excluded as non-paths): all 23 pilot-r2 dossiers' artifact + unit-doc pins **match
  current bytes exactly** (only coverage/review-log/STATUS entries drifted —
  integration wrote them after review); pilot-r1 drift is confined to revised
  cells and their companions (expected: r1 pins pre-revision bytes, e.g. CU-005
  pascard 05392df9… pre-revision vs 2a84d258… current, exactly as LIMITATIONS
  :91 records); smoke/stage0 drift is ledger files, campaign docs, and CU-041
  unit docs (assembly replacement, F-3) plus CU-041.cabol, whose only
  post-review change is the A11/A12 reviewer-token fill (git diff 15157a702→
  6e405f1ed: one line, `reviewer: queued` → reviewer id). **No post-acceptance
  artifact drift anywhere in the pilot.**
- **C6 cell-level spot checks vs corpus sources and dossiers (8 units ≥ 6-cell
  requirement).** (1) CU-005 all five cells vs auction.ak (dual purpose, BID/
  WITHDRAW/END, sentinel `""`, valid_before/valid_after comments :78/:210, mint
  arm guards) — artifact claims and LIMITATIONS line cites check out; r2
  CU-005-pascard dossier's Settle-rename verification matches artifact :45/:54.
  (2) CU-041 all five vs vesting.ak (`or{key_signed(owner), and{key_signed(ben),
  valid_after}}` :32-37) — clawback preserved by cabol/adabasic/cardalog,
  dropped fail-closed by karda/pascard, all recorded; r2 CU-041-karda dossier
  WebFetch confirmation at :101/:250. (3) CU-084 five cells vs tx-level-minter.ak
  (positional redeemer check :33-35, tokens :37, callback :29, minimal :45-47) —
  per-cell gap lists match the 47-line source exactly; r2 CU-084-cabol dossier's
  VALUE-SPACES correction verified at artifact :50; r1 CU-084-pascard state
  determination vs coverage row → F-4. (4) CU-112 five cells vs vesting.py
  (contains(make_from(deadline)) :15-20, asserts :36-37) — inclusive readings
  correct; r1 CU-112-karda dossier O2 equivalence scoping verified; r2
  CU-112-adabasic rename (`FamilyOpshinVesting`) verified in artifact. (5)
  CU-148 five cells vs PubKey.hs (mkValidator = txSignedBy only :38-39, unit
  datum/redeemer :44-45). (6) CU-032 five cells vs SimpleWalletTransactions.scala
  (no-contract docstring :7-14, MOf policy :56-66). (7) CU-017 cells vs escrow.ak
  (redeemer order :29-33 → F-5; variant datum :19-27; either/both-signature
  regimes) incl. r1 CU-017-cardalog F-1/F-2 corrections (tag dispatch facts
  :52-57, net-relation wording :48) present in current artifact/LIMITATIONS.
  (8) CU-201 five cells vs nft.hl (whole-Value equality :22-23, inputs.any :24-27,
  #abc123/TX_IDX/TN consts :7-11, redeemer ignored :13) — cabol's four-guard
  decomposition re-derived as equivalent to exact Value equality; pascard's
  MintsExactlyOne whole-mint widening and AuthoritySpent exactly-once-vs-any
  strengthening both correctly recorded; r2 CU-201-pascard dossier checks match.
- **C7 semantic-rule sources.** `src/cps/transform_validate.ml:40-75` (CABOL
  effective-bound arithmetic and ValidateTimeAfter/Before semantics);
  `sections/adabasic.md:219-227` (ABA-14/LD-A3 ValidityStart normalization);
  `sections/pascard.md:249-266` (PAS-10 strictness-preservation rule);
  `phase8-action-ledger.json` CABOL acceptance_rule (IS AT OR AFTER definition);
  `test/family/locked_fc01/family_vesting_claim.cabol:50-51` (LOCK spelling);
  plan A6 text :287-291. Read-only.
- **C8 reviewer-token census.** 49 artifacts carry `reviewer: queued` (several
  variants), 1 (CU-041 cabol smoke) carries the filled reviewer id — S-7.

## 7. Ask question 1 — per-unit story lines (also in the result JSON)

- CU-005: consistent — dual mint+spend source, mint leg gap recorded in all
  five; per-leg fail-open/closed splits disclosed; strict valid_after/
  valid_before readings match verified vodka semantics in all five cells.
- CU-017: consistent — same escrow lifecycle; accept-set spectrum (reject-all
  abas/karda, subsets cabol/clog with recorded widenings, collapsed-variant
  pascard) fully recorded; one under-record: pascard ABI position shift (F-5).
- CU-019: consistent — owner-sign + marker-continuity + mint-exactness +
  datum-growth story identical; per-language expressible subsets differ
  (fail-closed abas/karda, redeemer-shape-only cabol, deployment-pending clog,
  placeholder-owner pascard), all recorded.
- CU-029: consistent — single receiver-signature gate preserved in all five;
  parameter-carrier split (datum relocation ×4 vs disclosed zero-pkh ×1) and
  the datum-required tightening recorded in every section.
- CU-032: consistently disclosed, subject-split — "no Plutus contract" stated
  in all five; m-of-n leg rendered by abas/cabol/clog, single-owner leg by
  karda/pascard; each choice + its dropped twin recorded (thread (b), §4).
- CU-041: NOT consistent at the boundary tick — strict (clog/karda/pascard,
  verified-correct) vs inclusive (cabol/abas, one tick fail-open vs vodka
  0.1.23); cabol record missing from unit docs; adabasic rationale stale.
  Cells F-1/F-2/F-3. Clawback-path split (kept ×3 / dropped fail-closed ×2)
  is surface-driven and correctly recorded.
- CU-084: consistent — same library-pattern story (spend↔mint coupling);
  posture spectrum bare-accept (pascard, recorded fail-open) → accept-all
  fact (clog, recorded widening) → minimal-mint enforcement (cabol) →
  reject-all (abas) → no-export (karda), all recorded; purpose-token split
  4×spending vs clog minting+spending recorded per-language in SOURCE.md;
  ledger row contradicts reviewer state determination (F-4).
- CU-112: consistent — beneficiary-sign + whole-range-after-deadline;
  inclusive reading correct for opshin containment in all five; 1 ms
  open-bound slack recorded in four sections, karda equivalence
  reviewer-scoped to ledger-reachable ranges (O2 harmonization pending).
- CU-148: consistent — single txSignedBy policy in all five; parameter→datum
  relocation ×4 vs placeholder ×1 disclosed; off-chain PAB machinery uniformly
  excluded and recorded; purpose inferred-as-spending recorded per lane.
- CU-201: consistent — one-shot NFT mint (exactly-one empty-named token under
  own policy + authority-UTxO spend) told identically; enforcement spectrum
  cabol (all four guards, equivalence re-derived) → pascard (recorded
  weakening) → abas/karda (fail-closed / no-export) → clog (accept-all fact,
  recorded purpose-widening); minor: clog section omits the trace-label drop
  note its four siblings record (S-8).

## 8. Systemic findings for W1 prep (no single artifact wrong; not blocking)

- **S-1** STYLE-GUIDE v1.1 time-bound mapping must be per-helper, not
  per-language (§4a); correct STATUS.md item 4's "language rules differ"
  framing at next touch; fold in the CU-112 O2 nuance-harmonization suggestion.
- **S-2** Pin a fail-open/fail-closed disposition ladder for inexpressible legs.
  The pilot spans reject-all, expressible-subset, accept-all-fact, bare-accept,
  and no-export for the same situations across languages — each recorded, none
  ruled. Require the cardalog-CU-017-style net-acceptance-relation sentence in
  every LIMITATIONS section, and a default direction (enforce the expressible
  subset where any conjunct survives; fail-closed where none does, unless the
  surface has no reject statement — pascard CU-084's verified statement
  inventory makes its bare accept surface-forced).
- **S-3** Purpose-token convention (karda CU-084 explicitly queued this to
  T-17; r1 CU-084-pascard O-1 concurs): header `purpose:` records the
  artifact's own on-chain entry purpose; the corpus-row purpose stays visible
  via SOURCE.md per-language entries (already the practice) or a companion
  header token. Under this rule CU-084's cardalog header is the outlier but its
  SOURCE.md entry records the rationale — rule-pinning suffices, no cell fix.
- **S-4** Validator-parameter/identity-carrier convention is unpinned: datum
  relocation, disclosed 56-zero placeholders, WS `TO_BE_FILLED_BY_COMPILER`,
  and fail-closed all appear, sometimes within one unit (CU-029/CU-032/CU-148/
  CU-019). STATUS item 6 (FAM-2/ABA-16/KRD-12) is W1-blocking: W1 scales
  parameterized sources.
- **S-5** Redeemer-ABI preservation rule for enum-position surfaces: keep a
  placeholder constructor or record the position-shift consequence (F-5 gives
  the precedent pair CU-005 vs CU-017 pascard).
- **S-6** PasCard shell convention: T-16 says "two reviewer-verified shells";
  the accepted set actually carries at least four arrangements — clauseless
  route-register (CU-005/CU-017), params-before-purpose with multi-line record
  (CU-019/CU-029/CU-041/CU-112), `plutus v3`+`purpose` first with single-line
  record + typed params + `redeemer _` (CU-032/CU-148), and `plutus v3`+
  `purpose` first with bare params (CU-084/CU-201). v1.1 should enumerate the
  sanctioned set exactly as accepted, or the W1 gate will keep producing the
  round-1 hybrid rejections (8 of 9 pascard REVISEs).
- **S-7** Header `reviewer:` tokens: 49 accepted artifacts still say `queued`;
  only the smoke cell was filled per A11/A12. Pin the convention (fill at
  integration vs registry-as-record) in v1.1/templates.
- **S-8** Documentation-granularity nits: CU-201 cardalog omits the trace-label
  drop note; CU-112 karda "verdict-equivalent" wording could carry the r1 O2
  ledger-reachable scope inline.
- **S-9** Lane-id scheme mismatch confirmed on inspected cells (artifact
  headers `pilot-cc-NNNN-lang` vs coverage `pilot-cu-NNNN-lang`); STATUS item 2
  already queues the reconciliation — verified as real, keep it at the
  integration gate.

## 9. Non-re-litigation statement

No accepted per-artifact verdict is overturned. F-1/F-2 rest on cross-lane
evidence the per-artifact reviewers were blind to by design (sibling-fetched
vodka semantics) plus this session's independent re-derivation; F-4 is a
controller-side registry mapping, not a reviewer judgment (the reviewer's
determination is the one being followed); F-5 adds a concrete missed
consequence (cross-binding) to an ACCEPT whose recorded gap ("ABI 2 vs 3")
stands. Where the ask's known threads asked for adjudication, §4 rules.

## 10. What I could not verify

- No parser/compiler/build was run (law); all parse evidence is as recorded in
  the units' VERIFICATION.md and coverage.jsonl (whose hashes I did verify).
- The vodka 0.1.23 text is an external fetch (raw.githubusercontent.com, tag
  0.1.23) — outside the repo; quoted semantics: `valid_after` arms
  `(Finite(b), True) -> b > t`, `(Finite(b), False) -> b >= t`, `_ -> False`;
  `valid_before` mirror-image on the upper bound.
- cardalog `tx_validity_strict_after/1` and `tx_validity_start/2` exact bound
  semantics rest on the sections/cardalog.md + LD-D1 record (pre-lock
  attestation, pending-route); I did not re-derive them from an executable
  route. CU-005 cardalog's strict fence and CU-041 cardalog's `From > LockUntil`
  are treated as justified-on-record, matching their r1/r2 ACCEPTs.
- Rubric scores were sampled (C6), not exhaustively re-derived (ask §3 scale).
