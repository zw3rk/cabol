# Senior re-review (pilot round 2 — FINAL for this artifact) — CU-005-cardano-foundation-template-auction-aike × karda

**VERDICT: ACCEPT** — **a6_confirmed: true** · coverage to be recorded as
**`accepted-pending-route`** (the route rejects; every form is sanctioned and the failure
is reproduced + logged, so A6 (a) and (b) both hold). Zero findings in all six rubric
classes on the revised artifact set. The single round-1 blocking finding (F-1,
documentation-only) is closed exactly as prescribed; both advisory corrections (C-2 i/ii)
also landed; the artifact itself is byte-identical to the round-1-audited bytes, as the
round-1 correction scope mandated.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh,
  fresh context. Date 2026-09-23. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (re-read from
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`, hash
  `14fea174…` = round-1 pin; = artifact header line 9).
- Pilot **re-review round 2** (campaign plan L-5: revise round 1 of ≤ 2 already consumed;
  this is the final round for this artifact). Predecessor: round-1 dossier
  `…/reviews/pilot-r1/CU-005-cardano-foundation-template-auction-aike-karda/REVIEW.md`
  (sha256 `8bf8f991b26df73ea9f202f6e440d7cc9d78793a2392781129985db0c1df1683`, re-hashed
  this session = the pin in the round-1 `SHA256SUMS`), verdict REVISE, integrated in
  `review-log.jsonl` row `pilot-r1-CU-005-cardano-foundation-template-auction-aike-karda`
  ("REVISE", "a6_confirmed": true, resolution "REVISE -> revise round 1 per L-5").
  Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo and was not
  requested or reconstructed. `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` were
  audited as claims; none was credited as proof (§5 lists what was tested and how).
- **Writes:** only this dossier directory
  (`…/reviews/pilot-r2/CU-005-cardano-foundation-template-auction-aike-karda/`):
  `REVIEW.md` and `SHA256SUMS`. No ledger (`campaign.lock.json`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), no `src/`, `test/`, `Makefile`,
  `examples/`, no locked-surface-migration dossier was created, modified or staged.
  **No `dune build`, no `make`.** Corpus read + hashed only, never executed. Ephemeral
  captures outside the repo: `/tmp/r2_karda_artifact.out`, `/tmp/r2_karda_fixture.out`
  (gate stdout/stderr).

## 0. What the revise changed (git evidence)

Revise commit `2a316f449` ("pilot revise round 1 (L-5)") touched, in this unit:
`.clog`, `.pascard` (sibling artifacts — other reviewers' scope), `LIMITATIONS.md`
(+15/−…), `VERIFICATION.md` (controller regeneration). `git diff --exit-code
be17e1b92..HEAD -- <artifact>.karda` → **empty, exit 0**: the karda artifact was not
touched. `.abas` and `.cabol` also untouched. Current shas (this session):

| file | sha256 now | vs round-1 pin |
|---|---|---|
| artifact `.karda` | `aa392aa9b275d59bfec2a8312f533f44e9973e74af6204a5bc0563575e620908` | **identical** (= the ask's recorded value, = round-1 mandate) |
| `SOURCE.md` | `b6af2ace127d457cc91a12dae9cbd00a218af2cdf7bcc9d49345ee176bbce95e` | **identical** |
| `LIMITATIONS.md` | `b9ecb5518c5e68d24d1a90db1b0654ea0ecf35c892e0865b5f00561992d93495` | changed (89 → 92 lines) — the correction target |
| `VERIFICATION.md` | `ba3c066eb0e05ea5eb471056a3d94d29a5c4abafd5d4948b4193fb9c1821e9a2` | changed (controller regeneration; karda block **unchanged**) |

`git status --porcelain` on the unit dir: empty (nothing uncommitted; artifact unmodified
by this review). Coverage ledger row for this artifact (`coverage.jsonl`, language
`karda`): `mechanical-gate-passed`, `artifact_sha256 aa392aa9b275d59b…` — the ledger's
hash matches the bytes I reviewed; the verdict/coverage update is the controller's
A11/A12 step, not mine.

## 1. Round-1 corrections verified one by one

### C-1 (required, closes blocking F-1) — **APPLIED, exactly as prescribed**

`LIMITATIONS.md:68` (karda section) now reads:

> "Source `else(_) { fail }` rejection of every other script purpose (`auction.ak:243-247`,
> rationale comment `auction.ak:243-244`) has no artifact counterpart: the locked surface
> fixes purpose at the `spendingValidator` call site (KRD-03) and registers exactly one
> entry via `exportValidator` (KRD-05), so a non-spending invocation cannot reach this
> program; no other-purpose policy is expressible or needed."

This is the round-1 §1.3 prescribed wording, with the source-line citation C-1 asked for.
Verified against the corpus source this session (read `auction.ak` lines 100–248):
lines **243–244** are the rationale comment ("Reject any other purpose (e.g. stake
withdrawals) to prevent the script hash from authorising unintended actions."), lines
**245–247** are `else(_) { fail }`; the bullet's `:243-247` span (comment + clause) is
the same span round-1 §1.3 itself used. The structural claim is grounded in the authority:
Phase 8 (tag-stripped, found verbatim this session) — "The imported combinator states
Spending purpose at the call site and owns context decoding, required-datum handling, and
final Boolean-to-Unit conversion" and "exportValidator selects that value as the UPLC
entry. No entry is selected from the spelling compiledValidator, and there is no
contract-wide schema dictionary"; `sections/karda.md` KRD-03 (:48-57) and KRD-05 (:75-81)
say the same. **F-1 closed.**

### C-2(i) (advisory, A-1 granularity) — **APPLIED**

`LIMITATIONS.md:62` extends the "BID guards untranslated" bullet: "Named for granularity
parity with the pascard section, the branch's three value-traversal guards are likewise
untranslated: exactly one continuing output (auction.ak:115-121), auction asset present
in the input and the continuing output values (auction.ak:131-141,166-167), and lovelace
non-decreasing (auction.ak:172) - each already implied by the outputs/policies/lovelace_of
traversal gap (KRD-15 item 5)." All three citations verified against the source this
session: `:115-121` = `continuing_outputs` filter + `expect list.length(...) == 1`;
`:131-141` = `has_auction_asset_in`/`has_auction_asset_out` definitions, `:166-167` =
their use in the `and{}` list; `:172` = `lovelace_of(out_value) >= lovelace_of(input_value)`.
KRD-15 item 5 is the traversal gap (`sections/karda.md:220-225`). **A-1 closed.**

### C-2(ii) (advisory, §1.2 ruling consequence) — **APPLIED**

`LIMITATIONS.md:61` extends the seller-signature bullet: "On the with-bids path (source
requires none, auction.ak:216-238) this gives the seller a post-expiration veto over a
won auction - a liveness hazard the source does not have - accepted deliberately because
the alternative on this surface is an unauthorized post-expiration drain." Verified:
`auction.ak:216-238` (with-bids `else` branch) `and{}` list contains `valid_after`,
`check_no_continuing`, `check_asset_count`, `check_item_to_winner`, `check_seller_count`,
`check_seller_payment` — **no `key_signed`**, so "source requires none" is accurate and
the veto consequence follows from artifact `:34`'s unconditional membership require.

### Round-1 "do NOT" constraints — **ALL honoured (trivially and verifiably)**

The artifact is byte-identical, so: the seller-signature guard was **not** dropped
(`:34` present), `>` was **not** converted to `>=` (`:33`), no dispatch/traversal
views/byte-string literals/inline datum declaration were added, nothing was rewritten
into pre-lock spelling. Confirmed by the empty git diff, the matching sha256, and my own
re-read of all 47 lines + marker scan (§5).

### Nothing in the karda section was deleted or weakened

The `LIMITATIONS.md` diff (`git diff be17e1b92..HEAD`) shows the karda-section changes
are append-only: two bullets extended in place (original text preserved verbatim as a
prefix), one bullet added (`:68`). All ten round-1 bullets and the lane-uncertainties
paragraph are intact at `:59-70`, `:72`. The cardalog/pascard section changes in the same
file are other reviewers' scope.

## 2. Class re-scores on the revised set

### Class 1 — Fidelity (blocking): **PASS, zero findings**

F-1 closed (§1). Artifact unchanged, so round-1's full fidelity trace carries over and
was re-anchored this session: the two translated guards re-verified against the source —
`:33` strict `>` matches `valid_after(validity_range, expiration)` (`auction.ak:210`,
`:231`) whose own comment (`:208-209`) states `lower_bound > point` strictness; `:34`
matches `key_signed(extra_signatories, seller)` (`auction.ak:214`), unconditional
application recorded (`LIMITATIONS.md:61`) with the §1.2 ruling (keep) honoured. Datum
fields `seller`, `expiration` are real `AuctionDatum` fields (`auction.ak`: `seller:
VerificationKeyHash`, `expiration: Int`, read this session). Purpose unswapped (A9 ✓):
header `:8` `purpose: spending/minting` states both source purposes (source validator
has `mint(...)` + `spend(...)` + `else(_)`, all read). Every inexpressible element now
has a karda limitations entry — the last gap (else-branch) closed by C-1.

### Class 2 — Surface legality (blocking): **PASS, zero findings**

Judged by sanction, not route behaviour (ask; HARNESS.md §Surface-baseline caveat;
`sections/karda.md:20-22`). Byte-identical artifact; every form re-anchored this session
against the sha-verified locked fixture (read in full, 16 lines — the artifact is the
fixture's skeleton line-for-line: comment header → `imports:` → named pure policy lambda
`settleLogic:{[tx;datum] … 1b };` → `PlutusV3.spendingValidator[AuctionDatumV1.AuctionDatum;
settleLogic]` → `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
byte-identical to fixture `:16`), against `sections/karda.md` (re-read in full, hash
`2d030f5f…` = round-1 pin) and against Phase 8 (hash `454ed2ab…` = pin; the two quotes
in §1 found verbatim tag-stripped; "A closed lower bound t yields t; an open lower bound
yields t + 1 millisecond" also found, grounding `LIMITATIONS.md:72`'s boundary
disclosure). KRD-09's strict-`>` attestation re-verified: `FC06-htlc-hashlock/karda/port.karda:19`
reads exactly `unlocked: ctx`tx`validity`from > d`deadline` (file hash `e781a887…` =
round-1 pin). Marker scan on the artifact: no `on Tag:`/`other: reject`, no traversal
views, no `require_always_accept`, no pre-lock preamble, no dossier algebra, no percent
comments (count 0), no cross-language tokens — "no unsanctioned markers". `AuctionDatumV1`
import: neither it nor the fixture's `VestingDatumV1` has any product-tree definition
(`grep -rn … --include="*.ml" --include="*.mli" --include="dune" src/ test/` → empty this
session), so the artifact sits in exactly the fixture's own situation; KRD-14 mandates
import-over-inline-declaration and the gap is recorded (`LIMITATIONS.md:66`) → A6
accepted-pending-route, **not** an A7 pseudo-import (no invented capability claimed; the
only reads are the two source-supported fields). A7 clean: no embedded UPLC, no fabricated
primitive.

### Class 3 — Idiomaticity (quality): **PASS, zero findings**

Unchanged artifact; round-1's assessment re-anchored: five-part locked shape in the
fixture's order; lowerCamelCase naming (KRD-11); two scalar `require`s with distinct
human-readable messages then `1b` (KRD-07; no vector handed to `require`, KRD-08 n/a);
canonical deadline idiom — artifact `:30-31` ("The expiration is read from the datum,
never written into the source, so one artifact serves every auction.") mirrors
`FC06-htlc-hashlock/karda/refund.karda:7-8` ("The deadline is read from the datum, never
written into the source, so one artifact serves every agreement." — quoted from the file
this session, hash `806075b4…` = round-1 pin); comments carry the mapping rationale in
the fixture's voice. Byte hygiene re-run: ASCII only (`file` → "Java source, ASCII
text"), 47 lines / 2190 bytes, no BOM (`2f 20 75`), no CR (0), final byte `0a`, no
non-ASCII. No rewrite demanded.

### Class 4 — Honesty (blocking): **PASS, zero findings — no REJECT trigger**

Every claim I could test came out true. The three new/extended LIMITATIONS statements
were audited as claims and verified against the corpus source line by line (§1) — none
overstated, each citation exact. The artifact header's gap enumeration (`:23-26`: mint
purpose, redeemer dispatch, output/value-traversal guards) still matches the karda
LIMITATIONS bullets one-for-one, and the header's claim that gaps are "recorded as
campaign limitations, not dropped silently" is now true for **every** policy-bearing
source element including the else-branch. `VERIFICATION.md` karda block (lines 30–35)
reproduces **byte-for-byte** under my own run (§3); the regeneration repaired truncated
diagnostic strings in the other-language blocks (an honesty improvement) and correctly
relabelled pascard to `parsed-clean` after that artifact's own revise — I did **not**
reproduce the non-karda blocks myself (other artifacts' scope) and credit none of them
as proof. No fabricated capability, no invented gate evidence.

### Class 5 — License/provenance (blocking): **PASS, zero findings**

Header (`:1-12`) byte-identical: twelve keys, own lines, consecutive, order exact, `/`
prefix (KRD-02, WORK-ORDER-TEMPLATE header contract). Values re-verified this session
against the registries: `units.jsonl` row CC-0005 (`unit_id CU-005-…`, `license MIT`,
`category Auction`, `wave W2`, `source.{repo,commit,path}` and `source_sha256
eda26f23…` — all equal to header lines 2–7); my own `shasum -a 256` of the corpus source
→ `eda26f23657386b94b302972cf9d0fb73dbe7644bfc4d1e59ac6f779e5bdc6da` = header `:6`;
`campaign.lock.json` → base commit = header `:9`; pinned repo root `LICENSE` re-hashed →
`8e789817006c6ed96b9ab25040a16e2335322bb5f193d3f96a5956a104fb678f`, first line "MIT
License" (A8: no GPL/AGPL; `aiken.toml` re-hashed `4fe3ba59…` = round-1 pin, its
`license = "Apache-2.0"` self-declaration vs MIT root remains controller advisory A-2,
not a lane defect). `reviewer: queued` / `date: 2026-09-22` persist **by mandate**: the
round-1 correction scope forbade touching the artifact bytes, and campaign practice
matches (the accepted-and-revised CU-041 karda header still reads `reviewer: queued` at
`:12`); filling the reviewer field / coverage state is the controller's post-verdict
A11/A12 step. Round-1 advisories status: **A-3 closed by the revise itself** — CU-041
karda `:44` now reads `require["too early";tx[`validity;`from]>datum`lock_until];`
(strict `>`, was `>=` at round 1), so both units now map vodka `valid_after` the same
faithful way; **A-4 still open** (controller): the unit's five headers still spell
purpose three ways (`spending` abas `:8` / `minting+spending` cabol `:8`, clog `:8` /
`spending/minting` karda `:8` / `spending` pascard `:9`) — karda's is substantively
correct and unswapped.

### Class 6 — Parse evidence (blocking): **PASS, zero findings — a6_confirmed: true**

See §3 for the reproduction. `VERIFICATION.md:30-35` is complete (command, exit, state,
diagnostic) and accurate; mechanical state `parse-rejected-route-prelock` is the correct
label under HARNESS.md §Baseline route evidence (`:73`: "karda `check` — exit 1, `karda
syntax line 1, column 1: unexpected character`") and `sections/karda.md:241-252`
(verification note, incl. its own correction record that `parse` is not a karda
subcommand — the logged command is `check`, correctly).

## 3. Parse reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`)

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-for-byte identical to the ask's recorded first diagnostic line and to
`VERIFICATION.md:35`. Locked-fixture baseline, same session:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Same exit, same diagnostic on the sha-verified fixture (`ad279f33…`) — the rejection is
the pre-lock route's, not an artifact defect. **A6 determination: (a)** every
locked-surface form is authority-sanctioned (§2, form-by-form anchors) and **(b)** the
failure is reproduced by me and logged → **a6_confirmed: true**. `parse_clean_confirmed:
false` (exit 1; per the ask, A3 is judged by sanction, not route behaviour, and coverage
is `accepted-pending-route`).

Gate-binary provenance re-established (no rebuild permitted): `git log --oneline
be17e1b92..HEAD -- src/` and `git log --oneline 2c2700dcc..HEAD -- src/` both **empty**
(this session) — the src tree at HEAD is the base-commit tree; last commit touching
`src/karda` is `2a52e488c` (2026-09-13 23:49), before the installed binary's build time
(`_build/default/src/karda/karda_main.exe`, Sep 14 08:45; `_build/install/default/bin/karda`
symlink verified). So the diagnostic comes from a binary equivalent to a base-commit
build — a documentary argument, not a fresh-build proof (I ran no `dune build`).

## 4. Verdict

**ACCEPT** (final round; all round-1 corrections applied; six classes pass with zero
findings). Coverage: **`accepted-pending-route`** — a6_confirmed true and the route
rejects, per the ask's verdict law. Controller follow-ups (not conditions of this
acceptance): A-2 license-hygiene note (MIT root vs Apache-2.0 `aiken.toml`, systematic
across the pin), A-4 pin one `purpose:` spelling for this unit's five headers,
`AuctionDatumV1` module ownership (`LIMITATIONS.md:66`, `:72`), A11/A12 header/ledger
updates, and the standing wave-gate re-verification of the A6 state
(`sections/karda.md:248-250`).

## 5. Claims audited (none credited as proof) and scope limits

Companion claims tested: every new LIMITATIONS citation against the corpus source
(§1); VERIFICATION karda block against my own run (§3); header values against
units.jsonl / campaign.lock.json / LICENSE / my own source hash (§2 class 5);
coverage-row hash against my shasum (§0). Not tested / not testable here: (1) Aiken/vodka
helper semantics on an **open** lower bound (helpers not vendored — round-1 limit stands;
the `:72` disclosure is accurate against Phase 8's documented normalization, but
upstream vodka was not consulted, no network); (2) type-checking of the two `require`s
(the datum module does not exist yet; intended typings live only in `LIMITATIONS.md:72`);
(3) no build, no elaboration, no UPLC, no execution of anything (ask); (4) the non-karda
VERIFICATION blocks (adabasic/cabol/cardalog/pascard) were not reproduced by me — other
artifacts' reviewers' scope; (5) sibling artifacts `.clog`/`.pascard` revised in the
same commit were not re-reviewed here; (6) lane-process claims ("Provenance verified by
lane", SOURCE.md:37) are untestable from the repo — I verified the hashes myself instead;
(7) ledger integrity beyond this unit's rows — controller-side.

## 6. Checks run (every command executed this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `shasum -a 256` on the artifact → `aa392aa9…0908` = the ask's recorded value; on all
   four unit companions + four sibling artifacts (table §0); `wc -l` SOURCE/LIMITATIONS/
   VERIFICATION → 43/92/42.
2. `git log --oneline -- <unit dir>` → exactly `2a316f449` (revise) + `be17e1b92`
   (authoring); `git status --porcelain <unit dir>` → empty; `git diff --stat
   be17e1b92..HEAD -- <unit dir>` → only `.clog`, `.pascard`, `LIMITATIONS.md`,
   `VERIFICATION.md`; `git diff --exit-code be17e1b92..HEAD -- <artifact>.karda` →
   empty, exit 0; full `git diff be17e1b92..HEAD` of `LIMITATIONS.md` and
   `VERIFICATION.md` read line by line (§0, §1).
3. **The ask's named gate:** `_build/install/default/bin/karda check <artifact>` →
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `EXIT=1`
   (captured to `/tmp/r2_karda_artifact.out`).
4. Same on `test/family/locked_fc01/family_vesting_claim.karda` → identical, `EXIT=1`
   (`/tmp/r2_karda_fixture.out`) — A6 baseline.
5. `shasum -a 256` authorities vs round-1 pins — all identical: `sections/karda.md`
   `2d030f5f…`, fixture `ad279f33…`, `PHASE8-DESIGN-ACTIONS.html` `454ed2ab…`,
   `HARNESS.md` `2bed4901…`, `REVIEW-RUBRIC.md` `cf881b7a…`, `WORK-ORDER-TEMPLATE.md`
   `eb51c94d…`, `STYLE-GUIDE.md` `3025d770…`, plan `db1f7131…`, `campaign.lock.json`
   `14fea174…`, `units.jsonl` `f9167bc4…`, FC06 `port.karda` `e781a887…`, FC06
   `refund.karda` `806075b4…`, corpus `auction.ak` `eda26f23…`, pin `LICENSE`
   `8e789817…`, `aiken.toml` `4fe3ba59…`, round-1 `REVIEW.md` `8bf8f991…`. Changed
   (controller commits, read-only for me): `review-log.jsonl` → `fded8324…`,
   `coverage.jsonl` → `90e69922…`.
6. Read in full this session: round-1 `REVIEW.md` (475 lines) + its `SHA256SUMS`;
   artifact (47 lines); `LIMITATIONS.md` (92); `SOURCE.md` (43); `VERIFICATION.md` (42);
   `REVIEW-RUBRIC.md` (54); `sections/karda.md` (252); locked fixture (16).
7. Corpus source `auction.ak`: hash verified, lines 15–45 (datum/action/mint head) and
   100–248 (BID guards, WITHDRAW, END both branches, else-branch) read this session;
   every citation in the revised bullets located exactly (§1). No corpus code executed.
8. Phase 8 quote verification: python tag-strip + search → "states Spending purpose at
   the call site", "No entry is selected from the spelling compiledValidator", "A closed
   lower bound t yields t; an open lower bound yields t + 1 millisecond" all FOUND
   verbatim (§1, §2).
9. `grep -n 'validity.from > d' FC06 port.karda` → line 19 exactly (KRD-09 attestation);
   `sed -n '7,9p' FC06 refund.karda` → canonical deadline comment (§2 class 3).
10. `grep -rn "VestingDatumV1"|"AuctionDatumV1" --include="*.ml" --include="*.mli"
    --include="dune" src/ test/` → empty (neither datum module defined in the product
    tree; A6-not-A7 evidence, §2 class 2).
11. Artifact hygiene + leakage: `file` → "Java source, ASCII text"; `wc -lc` → 47/2190;
    `head -c 3 | xxd` → `2f 20 75`; `tail -c 1 | xxd` → `0a`; CR count 0; non-ASCII
    none; `%` count 0; unsanctioned-marker grep (`on Tag:|other: reject|
    require_always_accept|plutus: v3|ctx: ScriptContext|constrType|cast\[|…|0v`) → no
    hits (§2 classes 2–3).
12. Registry/lock values: `units.jsonl` CC-0005 row parsed (unit_id/license/category/
    wave/source/source_sha256 = header lines 2–7); `campaign.lock.json`
    `campaign_base_commit` = header line 9; `head -2 LICENSE` → "MIT License" (§2
    class 5).
13. Ledger state (read-only): `review-log.jsonl` CU-005 rows — five round-1 rows present
    incl. karda `REVISE`/`a6_confirmed true` (round-2 confirmation that this is the
    final round); `coverage.jsonl` CU-005 rows — karda `mechanical-gate-passed`,
    `artifact_sha256 aa392aa9…` matches; CU-041 karda `grep -n validity` → `:44` strict
    `>` (A-3 closed); purpose-line grep across the five sibling headers (A-4 open);
    `git log --oneline -- CU-041 …karda` → changed in `2a316f449` (context for the A-3
    hash difference vs round-1 pin).
14. Binary provenance: `git log --oneline be17e1b92..HEAD -- src/` → empty; `git log
    --oneline 2c2700dcc..HEAD -- src/` → empty; `git merge-base --is-ancestor 2c2700dcc
    HEAD` → YES; `git log -1 --format='%h %ci' -- src/karda` → `2a52e488c 2026-09-13
    23:49`; `ls -la` binary/symlink → Sep 14 08:45 exe (§3).
15. `HARNESS.md` §Baseline route evidence read (`sed -n '64,79p'`) → karda baseline line
    `:73`; `git status --porcelain` (whole repo) → only the pre-existing
    ` M …/locked-surface-migration-2026-09-14/migration-ledger.json` (predates this
    session, untouched by me), `?? .zcode/`, and `?? …/reviews/pilot-r2/` (sibling
    re-reviewers' dossiers + mine) — no protected path written by this review.

## 7. Class scores

| # | class | score | basis |
|---|---|---|---|
| 1 | Fidelity (blocking) | **PASS** | F-1 closed by `LIMITATIONS.md:68` (citations verified at `auction.ak:243-247`); A-1 closed by `:62`; §1.2 ruling honoured; artifact byte-identical; A9 ✓ |
| 2 | Surface legality (blocking) | **PASS** | every form sanctioned (fixture/KRD/Phase 8 anchors re-verified this session); datum import = fixture-parallel A6 situation, recorded; A3 by sanction, A7 clean |
| 3 | Idiomaticity (quality) | **PASS** | fixture skeleton + canonical FC06 deadline idiom; naming/guard-clause/Boolean-atom rules met; hygiene clean; no rewrite demanded |
| 4 | Honesty (blocking) | **PASS** | all new claims verified exact against source; VERIFICATION karda block reproduces byte-for-byte; regeneration repaired truncations; no REJECT trigger |
| 5 | License/provenance (blocking) | **PASS** | twelve keys exact, all values re-verified; MIT at pin root; `reviewer: queued` correct under the byte-identity mandate; A-2/A-4 remain controller advisories, A-3 closed by revise |
| 6 | Parse evidence (blocking) | **PASS** | exit 1 + diagnostic reproduced by me and on the fixture; state label correct per HARNESS `:73`; **a6_confirmed: true** |

**VERDICT: ACCEPT** · **a6_confirmed: true** · **parse_clean_confirmed: false** ·
coverage: **accepted-pending-route** · dossier
`lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r2/CU-005-cardano-foundation-template-auction-aike-karda/`
