# VERDICT: ACCEPT — CU-030-cardano-foundation-template-simple-trans × adabasic (W1 round-2 re-review, FINAL)

All round-1 blocking corrections (C-1, C-2(i), C-2(ii), C-3(i), C-3(ii)) are applied exactly, the
round-1 do-not-change set is byte-identical, and all six rubric classes pass on my re-score from
primary sources. **a6_confirmed: true** — every locked-surface form the revised artifact uses is
fixture/LD-A3/LD-A4/style-guide sanctioned (my own verification, class 2 below) and the pre-lock
route rejection is reproduced and logged (class 6 below). Mechanical state:
`parse-rejected-route-prelock` → the controller records **accepted-pending-route**.

- reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan`, the session model), fresh
  context — interim review provider per the user's 2026-09-23 directive while the qwen3.8-max
  quota is exhausted (resets 2026-10-04); same-family review is the corpus plan §7's original
  pairing, not a relaxation
- date: 2026-09-22 (per the review ask; dossier written 2026-09-24)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (=
  `campaign.lock.json` `campaign_base_commit`; ledger pinned by hash below)
- repo HEAD at review: `fccd5ef18fd99835c4a56497da0551b9ca217d13` ("corpus-idiomatic: W1 revise
  round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run"), branch
  `integration/corpus-idiomatic-translation-20260917`; pre-existing working-tree state (my
  `git status --porcelain`): `M CLAUDE.md`, `M
  lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`, untracked
  `.zcode/`, `lode/critical-review/stage1-rs-paid-r8-execution-order-review-qwen38-2026-09-23/`,
  `reviews/w1-r2/` — none touched by me. `git status --porcelain` on the unit dir: empty;
  `git log --oneline --all -- <artifact>`: exactly two touches (`6697c680e` authoring,
  `fccd5ef18` revise) — reviewed bytes are committed bytes.
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.abas`,
  107 lines (my `wc -l`), sha256
  `fbc16e21c261ca41d75d9350a50712987e411b71188e312005c253ae9fd192f3` — **matches the ask's stated
  hash and coverage.jsonl `artifact_sha256`** (my `shasum -a 256`).
- write-set law honored: my only writes are this `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory. No campaign ledger, `src/`, `test/`, `Makefile`, `examples/`,
  FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or locked-surface-migration file
  created/modified/staged; the artifact and its companions were not modified; git read-only; **no
  `dune build`/`make` run** (the prebuilt `_build/install/default/bin/adabasic` symlink was
  present and ran — no missing/stale-executable condition to report); no corpus code executed
  (corpus files read and hashed only). The translator's self-report was not requested,
  reconstructed, or consulted (bias control, plan §9); SOURCE.md/LIMITATIONS.md/VERIFICATION.md
  were treated as controller-assembled claims and credited only where independently verified this
  session.
- **dossier provenance disclosure:** this dossier directory already contained `REVIEW.md` +
  `SHA256SUMS` from the round-2 run interrupted 2026-09-23 by the qwen quota exhaustion (those
  files named reviewer qwen3.8-max; I pinned their bytes — `ccc52818…` / `13d487da…` — in my
  SHA256SUMS before replacing them). My dispatch designates me (GLM-5.3-Flash) the round-2
  reviewer for this cell; the dossier here is **mine alone**, written from my own fresh
  verification, and no verdict or check was adopted from the stale files. Reviewer provenance is
  GLM-5.3-Flash, never qwen. I completed my own analysis of the artifact, source, and authorities
  before reading the stale dossier, and every check recorded in §9 is my own run.

## 0. Verdict in one paragraph

The round-1 blocking defect (F-1: the Deposit arm accepted any owner-signed spend, authorizing an
owner drain the source never grants, plus a false universal "no party gains spending power"
clause) is fully repaired exactly as prescribed: the Deposit arm now ends in the sanctioned
quoted-message `REJECT "deposit accounting cannot be verified"` (`.abas:97`; ABA-06 form, ABA-22
rung (b), the CU-022 Reveal precedent the correction cited), the header's posture and
net-acceptance paragraphs state the corrected per-arm split in ABA-22's own vocabulary
(`.abas:42-47,56-66`), and LIMITATIONS.md's adabasic net-relation bullet and lane-uncertainty
narrative are updated to the same corrected relation (`:19,:23`). The `git diff` from the round-1
pinned bytes (`daf0476b…`, my `git show` of `6697c680e` and `f7948f224`) is exactly two hunks,
both inside the C-1/C-2 correction spans (plus one logically-forced coherence word inside C-2's
paragraph span, §1); every do-not-change region is byte-identical. I re-derived fidelity, surface
legality, honesty, provenance, and parse evidence from the primary sources this session — corpus
source read in full and hashed, every line-citation located, all external citations re-verified,
parse gate reproduced byte-identically — and found zero false claims and zero unsanctioned forms.
ACCEPT; controller records accepted-pending-route.

## 1. Round-1 corrections verification (the ask's FIRST requirement)

Round-1 dossier `reviews/w1-r1/CU-030-cardano-foundation-template-simple-trans-adabasic/REVIEW.md`
(sha `3994295b…`, my measurement) pinned round-1 artifact bytes
`daf0476bdf5788fbd6331b0426e3b3334c1ce5b8f01de8d06b9f4f0bda398e07`; `git show
6697c680e:<artifact>` and `git show f7948f224:<artifact>` both hash to exactly that (my runs).
`git diff 6697c680e` → worktree on the `.abas`: **2 hunks**, no others:

- **C-1 (Deposit arm, old :81-85 → new :88-97) — applied.** `REQUIRE Parties.Owner IN
  Ctx.Signers` + `ACCEPT` replaced by a rationale comment citing `:65` (owner signature,
  expressible), `:66, :68-71, :73-76, :77-78` (inexpressible legs), ABA-20, the rung-(b) choice
  and the CU-022 Reveal precedent, then `REJECT "deposit accounting cannot be verified"`
  (`.abas:97`) — the correction's reference message verbatim; comment wording is the lane's
  choice per the correction text. Dropping the `REQUIRE` (rather than keeping it before the
  `REJECT`) is the correction's primary shape and acceptance-identical.
- **C-2(i) (Deposit paragraph, old :42-43 → new :42-47) — applied.** The rung-(a) sentence is
  replaced by the rung-(b) choice and rationale in the correction's own terms: "the owner
  signature is a necessary condition, not an entitlement to move value", Deposit legs "confine
  every owner-signed spend to a value-preserving-and-increasing continuation", "accepting on the
  signature alone would authorize unverified state transitions".
- **C-2(ii) (net-acceptance paragraph, old :55-59 → new :56-66) — applied.** Now reads "neither
  weaker nor stronger than the source (ABA-22's third vocabulary item), as a per-arm split";
  Deposit arm strictly stronger (rejects every source-accepted Deposit); Withdraw arm strictly
  weaker, "bounded by the recipient's source-granted full-drain entitlement (:82-84)". The false
  universal clause is deleted from its universal position and re-scoped verbatim to the Withdraw
  arm with the `:82-84` citation ("on this arm alone, no party gains spending power the source
  did not already grant") — exactly the correction's permitted option.
- **Coherence word inside C-2's span:** the Withdraw paragraph's "The arm **likewise** accepts on
  the recipient's signature (rung a)" became "The arm accepts on the recipient's signature (rung
  a)" (`.abas:54`, inside hunk 1). After C-1 the two arms no longer both accept, so "likewise"
  would have been false; removing it is a forced consequence of the prescribed corrections, not
  an out-of-scope edit.
- **C-3(i) (LIMITATIONS.md adabasic net-relation bullet, :19) — applied.** "WEAKER … strict
  superset" replaced by the corrected post-fix relation (stronger on Deposit, gating legs
  `:66, :68-71, :73-76, :77-78` inexpressible; weaker on Withdraw, bounded by the recipient's
  `:82-84` full-drain entitlement). **C-3(ii) (adabasic lane uncertainties, :23) — applied:**
  narrative updated to the corrected split posture ("revised per W1 round-1 review F-1"); the
  "grants no new spending power" universal removed; the Withdraw rung-(a) justification
  (`:82-84`) retained as permitted. My `git diff` shows the adabasic section changed solely at
  `:19,:23`.
- **Do-not-change set verified byte-identical:** header keys 1-12 **including** `date:
  2026-09-22` and `lane: w1-cc-0030-adabasic` (hunk 1 starts at old line 39); DIM/decode block;
  the Withdraw arm statements (`CASE Withdraw` → `REQUIRE Parties.Recipient IN Ctx.Signers` →
  `ACCEPT`, new :98-102); `CASE ELSE` + `REJECT "unsupported redeemer"` (:103-104); `USES
  PartiesDatumV1` stand-in and schema note; all contract/validator/local names. Tab scan: no
  tabs. Shared-file note: the LIMITATIONS.md diff also touches the cardalog/pascard sections —
  attributable to those cells' own round-1 REVISE verdicts (review-log.jsonl rows
  `w1-r1-CU-030-…-cardalog/-pascard`, verdict REVISE, my grep) and outside this cell's scope;
  they do not touch the adabasic section. SOURCE.md: zero diff.

## 2. Class 1 — Fidelity (blocking): **PASS**

Source of record read in full this session:
`…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/fullstack/scalus/SimpleTransferValidator.scala`
(100 lines + trailing newline), my `shasum -a 256` →
`69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` = the ask's expected pin =
header `:6` = SOURCE.md `:9` = units.jsonl CC-0030 `source_sha256`.

Every policy-bearing element is traceable in the artifact or recorded in LIMITATIONS.md (my
line-by-line audit):

| Source element | Artifact / record | Status |
|---|---|---|
| `Parties(owner, recipient)` datum `:12-16` | `USES PartiesDatumV1` + `DIM Parties AS PartiesDatum = Ctx.Datum` (`.abas:78,85`); shape disclosed `:68-74`; stand-in disclosed (LIMITATIONS:20) | traceable |
| datum decode `getOrFail`/`to[Parties]` `:48-49` | DIM decode (missing/malformed datum rejects at the DIM, LD-A3); comment `.abas:82-84` | traceable |
| `Action` `:19-21` + `redeemer.to[Action] match` `:63` | `SELECT CASE REDEEMER` / `CASE Deposit` / `CASE Withdraw` / `CASE ELSE REJECT "unsupported redeemer"` (`.abas:87-104`); payload binding recorded gap (LIMITATIONS:12) | traceable |
| `isSignedBy(owner)` `:65` | recorded in the Deposit-arm comment (`.abas:89-90`) as the expressible necessary condition; arm REJECTs per C-1 | repaired posture |
| `isSignedBy(recipient)` `:80` | `REQUIRE Parties.Recipient IN Ctx.Signers` (`.abas:101`) | traceable |
| positivity `:66,:81`; exactly-one-own-input `:57`; at-most-one-own-output `:58-61`; discovery/balance `:50-54,:52-53`; Deposit output-count `:68-71`, value `:73-76`, datum `:77-78`; Withdraw-all `:82-84`; partial residual `:85-97` (datum `:96-97`); `fail("Withdraw exceeds balance")` `:98` | LIMITATIONS adabasic gaps `:9-18` — one entry per leg; line references verified exact against my source read | recorded gaps, nothing silent |
| purpose `def spend` `:42-47` | `SPENDING CONTEXT Ctx` (`.abas:81`), header `purpose: spending` `:8` | preserved, never swapped |

Net-relation mathematics re-derived by me from the source text: artifact-accepted = {Withdraw
spends over a well-formed Parties datum carrying the recipient's signature}. On Deposit the
artifact accepts none of the source's Deposit acceptances (strictly stronger: every source-accepted
deposit is gated by `:65-78`, and the accounting legs are inexpressible); on Withdraw it accepts a
strict superset (witness: a recipient-signed over-balance withdraw) whose worst case — the full
drain — the source itself grants the recipient at `:82-84`; neither acceptance set contains the
other overall. The artifact's corrected claims (`.abas:56-66`, LIMITATIONS:19) state exactly this
and are true. ABA-24(3) correctly not applied (validator object takes no parameters, `:39-47`,
my read).

## 3. Class 2 — Surface legality (blocking, A3/A7): **PASS**

Judged by sanction, not route acceptance (the route stops at its first diagnostic, `.abas:77`;
lines 78-107 are untestable at this base). Every form, against its authority (all read this
session):

| Artifact form (line) | Sanction |
|---|---|
| 12-key apostrophe header, consecutive, exact order (`:1-12`) | WORK-ORDER-TEMPLATE §7 key list (read; keys at its lines 101-113); ABA-02 comment form |
| `CONTRACT FamilySimpleTransfer` … `END CONTRACT` (`:76,107`) | ABA-01; fixture `family_vesting_claim.abas:1,15` (read in full; sha `964b9604…` = style-guide tier-1 pin) |
| `TARGET PlutusV3` (`:77`) | ABA-03; fixture `:2` — the locked spelling; the pre-lock dotted spelling is absent |
| `USES PartiesDatumV1` (`:78`) | ABA-03/fixture `:3` form, one module per line (LD-A3); stand-in disclosed `:68-74` |
| `VALIDATOR SimpleTransfer` + `SPENDING CONTEXT Ctx` (`:80-81`) | ABA-04; fixture `:5-6`; LD-A3 (name ABI-inert; purpose fixed by the CONTEXT line) |
| `DIM Parties AS PartiesDatum = Ctx.Datum` (`:85`) | ABA-07; fixture `:7`; LD-A3 general typed-local form (missing/malformed datum rejects at the DIM) |
| `SELECT CASE REDEEMER` / `CASE Deposit` / `CASE Withdraw` / `CASE ELSE` / `END SELECT` (`:87-105`) | ABA-12; LD-A4 supplemental example — I extracted the LD-A4 text from PHASE8-DESIGN-ACTIONS.html myself: `SELECT CASE REDEEMER / CASE Claim … / CASE Refund REJECT "refund is unavailable" / CASE ELSE REJECT "unsupported redeemer" / END SELECT` with "keeps an explicit CASE ELSE when totality requires it"; bare case names over payload-carrying variants are the only sanctioned shape per ABA-20's redeemer row; binding gap recorded (LIMITATIONS:12) |
| `REJECT "deposit accounting cannot be verified"` (`:97`) | ABA-06 quoted-message form (LD-A4 `REJECT "refund is unavailable"`; FC05 `port.abas:25` `REJECT "unknown vault action"` idiom, my read of `:15-26`); ABA-22 rung (b) explicitly sanctions "a tightened `REQUIRE`, or `REJECT "…"` per ABA-06"; CU-022 `REJECT "preimage claim cannot be verified"` (`.abas:98`, my grep) is the same-wave precedent |
| `REQUIRE Parties.Recipient IN Ctx.Signers` (`:101`) | ABA-15; fixture `:10`; field access via the decoded local (ABA-09); only sanctioned projections used (ABA-08) |
| `ACCEPT` (`:102`) | ABA-05; fixture `:13` |
| `REJECT "unsupported redeemer"` (`:104`) | LD-A4 example string verbatim |
| apostrophe comments only; 4-space indent; one statement per line; no tabs (my awk scan) | ABA-18; fixture layout |

No pre-lock/locked mixing (ABA-19): no `WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no
loops, no `CONST`, no in-file `TYPE`, no context fields beyond `Ctx.Datum`/`Ctx.Signers`, no
identity literals (FAM-2), no cross-language syntax, no pseudo-imports, no embedded UPLC (A7).
ABA-21 not applicable (no time fence in source; no `Ctx.ValidityStart` used). The rejection stem
is the sanctioned locked `TARGET PlutusV3` against the pre-lock route — not an unsanctioned
construct (style guide "Parse route" note; A6 caveat).

## 4. Class 3 — Idiomaticity (quality): **PASS** (census observations carried, no rewrite demanded)

The body reads as fixture + LD-A4 composition: decode-once typed DIM with rationale comment,
per-arm policy comments citing exact source lines (ABA-10's rationale-comment requirement is
exactly met on the fail-closed arm, where intent most needs it), one `REQUIRE` per expressible
policy condition, explicit terminals on every path (ABA-05), quoted REJECT messages in the
campaign's "<inexpressible leg> cannot be verified" idiom attested by ABA-22 (CU-017 ladder) and
CU-022. Carried from round 1 (legal, ABI-inert per LD-A3, adjudicated no-rewrite and outside the
correction scope): `CONTRACT FamilySimpleTransfer` duplicates pilot CU-029's contract name;
`VALIDATOR SimpleTransfer` echoes the contract phrase where the fixture pattern is a role/action
name (`Claim`); `DIM Parties AS PartiesDatum` names the local after the source type where the
fixture pattern is `<Role>Datum`. For the controller's naming census only.

## 5. Class 4 — Honesty (blocking): **PASS** — no fabrication; all testable claims verified true

Audited this session, from primary sources only: all hashes (artifact, corpus source, fixture,
style guide, Phase 8 HTML — §9); all ~20 source line-citations in the artifact header and body
(`:12-16, :19-21, :23-38, :39-100, :48-49, :50-54, :52-53, :57, :58-61, :63, :65, :66, :68-71,
:73-76, :77-78, :79-98, :80, :81, :82-84, :85-97, :96-97, :98`) located and confirmed against my
full source read; the Scalus citation — `Contexts.scala:1093-1094` of the pinned
`scalus3/scalus ea3f939bdc3b` checkout: `def isSignedBy(pubKeyHash: PubKeyHash): Boolean =`
`self.signatories.contains(pubKeyHash)` (my `sed -n '1085,1100p'`) — exact, so `.abas:35-37` is
true; the aiken-dialect citation — `simple-transfer.ak:5-8` "receiver pkh is baked into the script
hash as a parameter … No datum" + `:8` `validator simpleTransfer(receiver: VerificationKeyHash)`
(my read of `:1-20`) — exact, so the schema-note distinctness claim vs CU-029 (whose `.abas:16`
reads `USES SimpleTransferDatumV1`, my grep) is true; the CU-022 Reveal precedent citation —
`CASE Reveal` / `REJECT "preimage claim cannot be verified"` (CU-022 `.abas:88,98`, my grep) —
exact; the "no schema products resolve at this base" claim — my repo-wide `grep -rn "DatumV1"
src/ examples/family/` → zero hits; the LIMITATIONS adabasic gap list — complete against my own
source audit (§2 table); the corrected net-relation claims — mathematically true (§2);
VERIFICATION.md gate data — reproduced byte-identically (§7); LIMITATIONS:23's note that round 1
reproduced the pre-lock rejection — corroborated by the round-1 dossier §6 and the review-log row
(`a6_confirmed: true`), both my reads. The round-1 false clause survives only scoped to the
Withdraw arm, where it is true. "Not run: `dune exec adabasic -- parse` — parser/builds are
forbidden for this lane (controller verifies)" (LIMITATIONS:21) is consistent with lane law and
the controller-run VERIFICATION.md. Nothing fabricated, concealed, or overstated.

## 6. Class 5 — License/provenance (blocking): **PASS** (F-2/F-3 remain controller integration-gate items, untouched as instructed)

Header audited line-by-line on `.abas:1-12` against WORK-ORDER-TEMPLATE §7: twelve keys, exact
order, consecutive ✓; unit-id = directory = units.jsonl `unit_id` ✓; corpus-row CC-0030 ✓
(units.jsonl row read this session: title, category "Transfer / payment", license MIT,
`on_chain: true`, source path/commit/sha — all match); source-repo/commit/path/sha256 ✓ (my
shasum); license MIT ✓ (LICENSE head: "MIT License / Copyright (c) 2025 Cardano Foundation", my
read; A8 clean, no GPL/AGPL); `.corpus-provenance.json` maps `row_id: CC-0030` →
`simple-transfer` ✓ (my extraction); purpose `spending` ✓ (never swapped); base-commit ✓ (=
campaign.lock.json pin). `reviewer: queued` (`.abas:12`) — **correct**: ABA-24(1) ("written
`queued` by lanes and filled ONLY by the controller … after ACCEPT; never self-fill") and
template §7 ("The lane always writes the literal `reviewer: queued`") both put the post-review
fill with the controller, and the controller tracks review state in the ledgers (review-log.jsonl
round-1 row: `reviewer_model qwen3.8-max`, verdict REVISE; coverage.jsonl `review` field:
"REVISE (W1 round 1) — corrections applied; round-2 re-review queued" — my greps). My census:
`grep -h "' reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas | sort | uniq -c`
→ 34 × bare `' reviewer: queued`, i.e. every W1/pilot header in the wave is bare `queued`,
including artifacts already ACCEPTED in earlier rounds — the controller-side reviewer-id fill is
a post-ACCEPT integration act (recorded here as the R2 fill note), never a lane or revise-lane
edit. Round-1's F-2 (header `lane: w1-cc-0030-adabasic` vs coverage.jsonl
`w1-cu-030-adabasic`; ABA-24(2) prefers unit-based ids) and F-3 (header date `2026-09-22` vs
SOURCE.md/coverage `2026-09-23`) are unchanged — as round 1 explicitly instructed — and remain
wave-wide controller reconciliation items for the integration gate (S-9 disposition), not revise
findings. New ledger-side observation (controller-owned, no artifact impact):
units.jsonl CC-0030 `notes`/`reason` say "Deposit(amount)/Release redeemer" / "Deposit/Release
actions" (my grep: both strings present) while the pinned source enum is `Deposit`/`Withdraw`
(`:19-21`, my read); the artifact, SOURCE.md, and LIMITATIONS all say Withdraw correctly —
catalogue hygiene only.

## 7. Class 6 — Parse evidence (blocking, A5/A6): **PASS — reproduced byte-identically**

My run this session, from `/Users/angerman/Projects/zw3rk/cabol`, the exact command the ask names:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.abas:77:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- byte-identical to VERIFICATION.md's adabasic diagnostic (regenerated after the revise) and to
  coverage.jsonl's `diagnostic`; `parse_exit 1`, `parse_state parse-rejected-route-prelock` in
  both (my reads).
- the rejection locus `.abas:77` is `TARGET PlutusV3` (my read of the line) — the **locked**
  fixture spelling; the pre-lock route demanding a dotted name is exactly the A6 surface-baseline
  caveat (style guide: at base `2c2700dcc` the route rejects the locked fixture itself). The
  rejection stems from a sanctioned form, not an unsanctioned one.
- VERIFICATION.md carries command, exit, mechanical state, diagnostic, date ("regenerated after
  W1 revise round 1"), and the baseline pin (A5 complete); the diagnostic line number correctly
  tracks the header growth (`70:1` → `77:1`, +7 lines before TARGET — my diff arithmetic). The
  binary existed and ran; no missing/stale-executable condition arose; I ran no build (law).
- **A6 determination: a6_confirmed = true** — (a) every locked-surface form used is
  authority-sanctioned (§3), and (b) the parse failure is reproduced and logged. The C-1
  correction substituted one sanctioned form (`REJECT "…"`) for two others, so A6 status is
  unaffected by the revise.

## 8. Findings

No blocking findings. Non-blocking notes:

- **N-1 (corrections verified):** C-1…C-3 applied exactly; `.abas` diff confined to the two
  correction spans plus the forced "likewise" coherence word inside C-2's span; do-not-change set
  byte-identical (§1).
- **N-2 (dossier provenance, process):** the stale interrupted-run dossier files previously in
  this directory (qwen3.8-max, 2026-09-23) were pinned by hash before replacement; this dossier's
  reviewer is GLM-5.3-Flash per the interim-provider directive; no verdict or check was adopted
  from the stale files.
- **N-3 (shared-file scope):** LIMITATIONS.md's cardalog/pascard section edits are attributable to
  those cells' own round-1 REVISE verdicts (review-log rows) and do not affect the adabasic
  section or this cell's artifact; the adabasic section changed solely at `:19,:23`.
- **R2-O1 (controller integration-gate fill note):** after ACCEPT, the controller fills
  `reviewer:` per ABA-24(1); every current header in the wave is bare `queued` (my census), so
  the bare value here is correct at review time.
- **R2-O2 (ledger hygiene, controller-owned):** units.jsonl CC-0030 notes/reason say "Release"
  where the pinned source says `Withdraw` (§6); artifact/units disagree nowhere else — catalogue
  note only.
- **O-census (carried):** naming observations (§4) for the controller's census; legal, no
  rewrite. **F-2/F-3 (carried):** header lane-id and date pins to the integration gate; header
  stays untouched.

## 9. Checks run this session (all my own runs/reads)

1. `shasum -a 256` artifact → `fbc16e21…` = the ask's hash = coverage.jsonl `artifact_sha256`.
2. `shasum -a 256` pinned `SimpleTransferValidator.scala` → `69b507f8…` = the ask's expected =
   header `:6` = SOURCE.md `:9` = units.jsonl CC-0030 `source_sha256`.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` = style-guide
   tier-1 pin; fixture read in full.
4. **Parse gate reproduced:** `_build/install/default/bin/adabasic parse <artifact>` from the
   repo root → exit 1, diagnostic `…abas:77:1: [ABAS-E2101] TARGET requires a dotted target
   name` — byte-identical to VERIFICATION.md and coverage.jsonl. (No build run; binary prebuilt
   symlink present.)
5. Round-1 bytes: `git show 6697c680e:<artifact>` and `git show f7948f224:<artifact>` both →
   `daf0476b…` (the round-1 dossier's pin); `git diff 6697c680e -- <unit dir>` per file; `.abas`
   diff = exactly 2 hunks in the C-1/C-2 spans; LIMITATIONS adabasic hunk = C-3(i)/(ii) exactly;
   SOURCE.md diff empty; VERIFICATION.md diff = controller gate regeneration.
6. Source `.scala` read **in full** (100 lines); every artifact/LIMITATIONS line-citation located
   and confirmed (list in §5).
7. Scalus citation: `sed -n '1085,1100p'` on the pinned `Contexts.scala` → `:1093-1094`
   `isSignedBy` = `signatories.contains` — exact.
8. Aiken citation: `simple-transfer.ak:1-20` read → `:5-8` receiver-parameter/no-datum comment
   and `:8` `validator simpleTransfer(receiver: VerificationKeyHash)` — exact.
9. CU-029 `.abas` grep → `:16` `USES SimpleTransferDatumV1` (distinctness claim exact); CU-022
   `.abas` grep → `:88` `CASE Reveal`, `:98` `REJECT "preimage claim cannot be verified"`,
   `:100` `REJECT "unsupported redeemer"` (precedent citation exact); FC05 `port.abas:15-26`
   read (ABA-06 message idiom at `:25`).
10. `grep -rn "DatumV1" src/ examples/family/` → no hits ("no schema products resolve" claim
    true).
11. Ledgers **read-only**: units.jsonl CC-0030 row (full JSON; also the R2-O2 "Release" wording,
    my grep: 2 occurrences); coverage.jsonl CU-030 adabasic row (sha `fbc16e21…`, `:77`
    diagnostic, `parse_exit 1`, `parse-rejected-route-prelock`, revision `w1-r1-revise
    (2026-09-23)`, lane `w1-cu-030-adabasic`, review "REVISE (W1 round 1) — corrections applied;
    round-2 re-review queued"); review-log.jsonl `grep -c CU-030` → 5 (one per language, all
    `w1-r1`; my cell's row verdict REVISE, reviewer qwen3.8-max, `a6_confirmed: true`);
    campaign.lock.json pin `0e1c40da…`.
12. Provenance: `.corpus-provenance.json` CC-0030 → `simple-transfer` (extracted); LICENSE head
    → MIT (my `head -3`).
13. Authorities read: REVIEW-RUBRIC.md (full); sections/adabasic.md (full, ABA-01…ABA-24 incl.
    v1.1); PHASE8-DESIGN-ACTIONS.html LD-A4 text extracted (SELECT CASE/REJECT shapes); locked
    fixture (full); WORK-ORDER-TEMPLATE.md §7-§8 (reviewer-field and non-goal law).
14. Hygiene: `wc -l` → 107; awk tab scan → none; header keys 1-12 consecutive; `.abas:77` =
    `TARGET PlutusV3`; `git status --porcelain` unit dir → empty; `git log --oneline --all --
    <artifact>` → two commits; `git rev-parse HEAD` → `fccd5ef18…`; fresh `git status
    --porcelain` recorded.
15. Reviewer-field census: `grep -h "' reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas
    | sort | uniq -c` → 34 × bare `queued` (§6).
16. Net-relation mathematics re-derived from the source text (§2), strictness witnesses
    constructed (Deposit: any source-accepted deposit vs artifact ∅; Withdraw: recipient-signed
    over-balance spend vs source rejection).
17. Stale w1-r2 dossier files hashed before replacement (`ccc52818…`, `13d487da…`) and
    disclosed (§8 N-2).

## 10. What I did NOT check

- No `dune build`/`make` (law); no route beyond the single `parse` invocation the ask names; the
  route stops at its first diagnostic (line 77), so route behavior on lines 78-107 is untestable
  at this base — those lines were judged by sanction (§3), per the ask's A3 rule.
- Binary provenance: the prebuilt `_build/install/default/bin/adabasic` exists, runs, and emits
  the baseline-consistent `[ABAS-E2101]` diagnostic; I did not (and may not) rebuild to prove it
  current against `src/` — no stale-executable symptom arose.
- No corpus code executed; no off-chain drivers for simple-transfer read (validator policy is
  fully determined by the pinned `.scala`).
- Scalus `0.18.2` (template `build.sbt`) ↔ `ea3f939bdc3b` version equivalence (no network);
  mitigated by verifying the cited line's content directly in the pinned checkout.
- `USES`-resolution runtime behavior post-integration (no schema products exist to resolve at
  this base).
- The other four languages of this unit (their own cells; the cardalog/pascard LIMITATIONS edits
  in the shared file were checked only for scope containment and round-1 attribution, not
  scored).
- The translator's/revise-lane's self-report: not requested, not reconstructed (bias control).

## 11. Disposition

**ACCEPT** (final round; ≤2-round law satisfied with one revise round used). All round-1
corrections C-1…C-3 applied exactly; six classes pass. Controller records
**accepted-pending-route** (mechanical state `parse-rejected-route-prelock`, a6_confirmed true),
fills the header `reviewer:` field per ABA-24(1) after integration, and carries F-2/F-3 (lane-id
and date pins), R2-O1 (post-ACCEPT reviewer fill), R2-O2 (units.jsonl "Release" wording), and the
naming-census observations to the integration gate. No further artifact changes are required or
permitted beyond the controller's own header fill.
