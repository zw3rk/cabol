# VERDICT: ACCEPT (accepted-pending-route) — CU-138-plutus-apps-use-case-escrow × cardalog (W2 round 2, final)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed
  2026-09-26. This is W2 RE-REVIEW round 2 (campaign plan L-5: revise round 1 of ≤2) — the final
  round for this artifact.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; HEAD is
  `811403f2302c007aac0c33f40d6bf8dfb0af1e23` (my `git rev-parse HEAD`, the W2 revise-round-1
  commit), branch `integration/corpus-idiomatic-translation-20260917`. The unit directory is
  clean at HEAD (`git status --porcelain -- examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/`
  → empty, my run).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.clog`
  sha256 `99f562526a39e9d13934cf1483b037be6cd22aa11e0400309617398438828760` — **verified by my own
  `shasum -a 256` this session**; equals the dispatch value. (Round-1 reviewed bytes were
  `c996ae9c…76cb`, pinned in the round-1 dossier's SHA256SUMS; the delta is exactly the two
  correction hunks, §1.)
- round-1 dossier: `reviews/w2-r1/CU-138-plutus-apps-use-case-escrow-cardalog/REVIEW.md` — REVISE
  with one blocking class-2 finding (F-1, `escrow_deadline/1` mode `in` vs producer call sites)
  and one minor class-5 finding (F-2, translation-date records disagree). Read in full by me.
- verdict: **ACCEPT**, coverage **accepted-pending-route** — both round-1 corrections verified
  applied exactly (§1); all six rubric classes pass on the revised artifact (§2–§7); the parse
  route still rejects the sanctioned locked `module/2` export list, reproduced and logged by me
  (§7) → a6_confirmed **true**.
- a6_confirmed: **true** — every form in the artifact is authority-sanctioned (fixture
  `family_vesting_claim.clog:1-20` shapes, Phase 8 LD-D3, CLG-01…CLG-19; §3) and the failure is
  reproduced + logged byte-identical to VERIFICATION.md:28 (§7).

Bias control: I never saw any translator self-report (none requested). SOURCE.md/LIMITATIONS.md
were controller-assembled from lane self-reports; testable claims were audited against the source
and repository; none credited as proof.

---

## 1. Round-1 correction verification (diff against the findings)

My `git diff 908fdbacc… HEAD -- <unit dir>` (908fdbacc = round-1 review-time HEAD) shows the
revise touched exactly four unit files: the `.clog` (two hunks), the `.karda` (sibling language
cell — out of my scope), `LIMITATIONS.md` (adabasic + pascard sections only — the cardalog
section is untouched), and `VERIFICATION.md` (regenerated). SOURCE.md is unchanged. The `.clog`
delta is exactly the two prescribed corrections and nothing else:

**C-1 (F-1, class 2, blocking) — APPLIED EXACTLY.**

- Diff hunk: `-:- argument(escrow_deadline/1, 1, integer, in).` →
  `+:- argument(escrow_deadline/1, 1, integer, out).` — now `.clog:154` (line shifted by the
  added date note; round-1 cited :150). One word, precisely the prescribed change.
- Header comment updated as prescribed: `.clog:133-135` now reads "escrow_deadline/1 is a
  deployment-parameter relation **producing** the deployment-fixed deadline: **out** and semidet
  (LD-D3; the **CU-149 auction_end_time/1** shape)" — replacing the round-1 "deployment-parameter
  test consuming the time value: in and semidet (… CU-136 campaign_deadline/1 shape)". The
  prescribed model is real: my grep confirms CU-149 `.clog:206` carries
  `:- argument(auction_end_time/1, 1, integer, out).`; the likewise-revised CU-135 `.clog:155`
  now also carries `out`.
- Mode consistency re-derived by me under LD-D3 (my own extraction of PHASE8-DESIGN-ACTIONS.html:
  "**in and out describe argument instantiation.** … The checker validates both declarations. It
  rejects unbound input, unsafe negation, false determinism, or an enumeration without an
  explicit bound."): Redeem clause `.clog:191-194` — `selected_redeem(Action)` binds `Action`,
  then `escrow_deadline(Deadline)` (:192) is the **producer** of `Deadline` (now declared `out` ✓),
  feeding the declared-`in` second argument of `redeem_window_before_deadline_honoured/2` (:193,
  declaration :158). Refund clause `.clog:210-214` — `tx_validity_start(TxInfo, From)` binds
  `From` (:212), `escrow_deadline(Deadline)` produces `Deadline` (:213, `out` ✓), then
  `From >= Deadline` (:214) has both operands ground per CLG-07. The declaration no longer
  contradicts any call site.
- Prohibited-change check: no fact clause was added for `escrow_deadline/1` — my grep
  `^(escrow_deadline|redeem_window_before_deadline_honoured|escrow_targets_met)\(` over the
  revised file → NONE; the no-fabricated-literal posture (CLG-19(3)) stands. No other
  declaration changed: `redeem_tag/refund_tag` remain `in` (:142,:145 — genuine tests, bound by
  `tx_redeemer_constr` first at :168-173), `selected_redeem/selected_refund` remain `out`
  (:148,:151), both carriers remain `in` (:157-158,:161) — exactly C-1's "no other declaration
  changes".

**C-2 (F-2, class 5, minor) — APPLIED via the sanctioned annotation option.**

- `.clog:10` keeps `% date: 2026-09-24`; new `.clog:13-16` annotates: "date note: 2026-09-24
  above is the lane-authoring date (the wave-conventional W2 header value); the unit's
  SOURCE.md and VERIFICATION.md record the controller-assembly date 2026-09-26
  (translation-date records reconciled per W2-r1 review F-2)." C-2 offered "set one correct
  date **or** annotate the lane-authoring vs assembly distinction" — the annotation option,
  executed explicitly and candidly. The records now state one story: lane authoring 2026-09-24
  vs controller assembly 2026-09-26 (SOURCE.md:12, VERIFICATION.md:3 — both my reads).

Nothing else in the `.clog` changed: the diff has no other hunks. The fail-closed Redeem
posture, the clauseless carriers, the tag facts, and the net-relation records — all verified
faithful in round 1 — are byte-preserved.

## 2. Class 1 — Fidelity (blocking): PASS

The revise touched nothing policy-bearing (one mode word + comments). The round-1 fidelity
trace (every policy-bearing element of Escrow.hs :175/:180/:207-215/:217-222 expressed,
carriered, or recorded with a limitations entry; net acceptance relation stated) stands on the
byte-preserved content. My independent spot-checks this session: source sha256
`90e45685…ff371` re-verified (= header :6 / SOURCE.md:9); `sed` of the pinned source confirms
`data Action = Redeem | Refund` (:175), `DatumType Escrow = PaymentPubKeyHash` (:178-180),
`unstableMakeIsData ''Action` (:182), and `validate` (:207-215) with the Redeem conjuncts
(:210-212) and Refund conjuncts (:213-215) exactly as the artifact header and clauses render
them. No new fidelity concern introduced; nothing silently dropped or invented by the revise.

## 3. Class 2 — Surface legality (blocking): PASS

The only legality finding (F-1) is resolved (§1): the `out` declaration now matches both
producer call sites under LD-D3's instantiation discipline. The unchanged form inventory
remains sanctioned — my own fixture read (`test/family/locked_fc01/family_vesting_claim.clog:1-20`,
sha256 `a806be07…` = round-1 pin = style-guide pin): `:- module(name, [export/1]).` (:1),
`:- use_module(...).` (:2-3), `:- plutus(v3).` (:5), `:- export_validator(...).` (:6),
`:- traversal_bound(tx_signer/2, signatories_of(1)).` (:7), the nested
`script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(datum(...))))` head (:10-16),
`tx_signer/2`, `tx_validity_start/2`, `From >= Deadline` (:18-20). The artifact mirrors each
shape at `.clog:123-129,184-194,203-214`. LD-D3 directive block (:141-162) is the
authority-sanctioned supplemental form (CLG-12), disclosed LIMITATIONS.md:41 as not
fixture-attested. My illegality sweeps this session: no defining clauses for the three
clauseless relations; exactly two `escrow_spend/1` clauses; no cut; the only `[` in the file is
the sanctioned export list at :123 (my `awk` puts it at column 46); the only matches of my
`->|;|findall|bagof|setof|once|assert|retract|call(|pkh(|/*|*/|^#|0x` sweep are `%`-comment
prose lines — no code-form violations. `reviewer: queued` retained, correct per CLG-19(1)
(controller fills it only after ACCEPT).

## 4. Class 3 — Idiomaticity (quality): PASS

The F-1 mode choice was also the round-1 idiomaticity deviation; it now follows the CU-149
`auction_end_time/1` producer convention (verified `out` at CU-149 `.clog:206`, and the
header's mode comment cites exactly that model). The remainder is unchanged from round 1's
PASS: FC05/FC06 tag-dispatch idiom (both dispatch exemplars hash-verified unchanged this
session), fixture-order directive skeleton, named ignores, grounding before comparison,
CLG-13 traversal bound, CLG-17 net-relation sentence in header and LIMITATIONS.

## 5. Class 4 — Honesty (blocking): PASS

- VERIFICATION.md (regenerated 2026-09-26, my hash `e3bd8dcc…`): cardalog entry records exit 1,
  `parse-rejected-route-prelock`, diagnostic `…clog:123:46-123:46: invalid character '['` —
  **byte-identical to my own reproduction** (§7). The updated line number (:119 → :123) truthfully
  tracks the added 4-line date note; the regeneration banner ("regenerated after W2 revise round
  1") is accurate. No fake data.
- The date-note annotation is candid about the two-date history and names the round-1 finding it
  reconciles — no concealment.
- LIMITATIONS.md cardalog section (:34-45) is unchanged and remains accurate against the revised
  artifact: its claims are mode-agnostic ("clauseless deployment relation escrow_deadline/1",
  :38 — still true, my grep), the carriers remain clauseless (:36-37, my grep), the net-relation
  statement (:39) still matches the artifact's structure, the off-chain line ranges (:42) still
  match my source spot-check. The sections the revise did touch (adabasic :10 added bullet,
  pascard lane-uncertainty citation swap CU-135 → CU-089) are outside this cell's scope.
- SOURCE.md unchanged (hash `8aa23a67…` = round-1 pin); row CC-0138, repo/pin/path/sha256,
  license Apache-2.0, base commit — all re-verified by me this session (hashes, merge-base).
- No overstated fidelity, no missing limitation identified, no fabricated verification.

## 6. Class 5 — License/provenance (blocking): PASS

A1 header block complete (:1-12): unit-id, corpus-row CC-0138, source-repo, source-commit pin,
source-path, source-sha256 (verified), license Apache-2.0, purpose spending, base-commit
(verified ancestor), date + reconciling date note, lane `w2-cu-0138-cardalog`, reviewer
`queued` (correct per CLG-19(1)). F-2 is reconciled per C-2 (§1). No new provenance issue.

## 7. Class 6 — Parse evidence (blocking): PASS (reproduced) — a6_confirmed true

My reproduction (the dispatch-named check, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.clog:123:46-123:46: invalid character '['
EXIT: 1
```

Byte-identical to VERIFICATION.md:28 and to the dispatch's recorded first diagnostic line.
`.clog:123` is the `:- module(cu138_plutus_apps_use_case_escrow, [escrow_spend/1]).` line; my
`awk` confirms `[` at column 46. Baseline re-confirmed this session:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT: 1
```

The route rejects the byte-locked fixture itself, so the artifact's rejection stems from
locked-surface forms. A6 limbs: (a) the rejected form is the sanctioned locked `module/2`
export list (fixture:1; every other form sanctioned per §3); (b) the failure is reproduced and
logged. **a6_confirmed = true** → coverage on ACCEPT: **accepted-pending-route** (verdict law,
final round). No builds run (per instruction; the installed binary was present and ran).

## 8. Checks run (all by me, this session)

1. `shasum -a 256` on the revised artifact → `99f56252…8760` (= dispatch value).
2. `git diff 908fdbacc… HEAD -- <unit dir>` (full, plus `--stat`) → exactly two `.clog` hunks
   (date note; mode word + header-comment rewrite), `.karda`/LIMITATIONS/VERIFICATION touched
   (sibling cells + regeneration), SOURCE.md unchanged.
3. `_build/install/default/bin/cardalog check <revised artifact>` → exit 1, diagnostic
   byte-identical to VERIFICATION.md:28 (§7).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `invalid character '['` at 1:33 — pre-lock route baseline confirmed.
5. `git rev-parse HEAD` → `811403f23…`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes;
   `git status --porcelain -- <unit dir>` → empty.
6. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md / locked fixture /
   sections/cardalog.md / REVIEW-RUBRIC.md / PHASE8-DESIGN-ACTIONS.html / FC05+FC06 dispatch /
   corpus Escrow.hs → recorded in SHA256SUMS; fixture, style guide, rubric, PHASE8, FC05/FC06,
   SOURCE.md, and source hashes all equal the round-1 pins.
7. Greps on the revised artifact: no defining clauses for `escrow_deadline/1`,
   `redeem_window_before_deadline_honoured/2`, `escrow_targets_met/1`; exactly two
   `escrow_spend/1` clauses; no cut; only `[` at :123; `awk` column check → 46; illegality
   sweep hits confined to `%`-comment prose.
8. `grep` convention checks: CU-149 `.clog:206` `:- argument(auction_end_time/1, 1, integer,
   out).` (the C-1 model); CU-135 `.clog:155` now `out` (sibling revise); CU-135 carries the
   `auction_end_time/1` relation the artifact header :85 cites.
9. `sed` spot-read of the corpus-pinned Escrow.hs :175,:178-182,:207-215 — Action/ValidatorTypes/
   IsData/validate match the artifact's header citations.
10. Reads: round-1 dossier REVIEW.md + SHA256SUMS (full); revised artifact (full); SOURCE.md,
    LIMITATIONS.md, VERIFICATION.md (full); REVIEW-RUBRIC.md (full); locked fixture :1-20;
    sections/cardalog.md CLG-19 (targeted); PHASE8-DESIGN-ACTIONS.html LD-D3 (my own
    html-to-text extraction: "in and out describe argument instantiation … The checker
    validates both declarations. It rejects unbound input, unsafe negation, false determinism,
    or an enumeration without an explicit bound.").

## What I did NOT check

- I did not run `dune exec cardalog -- check …` (the label form in VERIFICATION.md); I ran the
  dispatch-named underlying binary directly, as VERIFICATION.md itself records. No `dune
  build` / `make` of any kind, per instruction.
- The other four language artifacts in this unit (and the non-cardalog LIMITATIONS hunks) are
  out of scope (per-artifact review).
- The imported modules `cardano_plutus_v3` / `escrow_contributor_datum_v1` remain non-resolvable
  at the base commit (CLG-15; A6 pending-route covers it) — no module resolution attempted.
- Round-1's deep verification of byte-preserved content (full 382-line source read, Interval.hs
  bound derivations, header provenance citations, catalogue row, LICENSE read) was not re-run
  end-to-end; I re-verified those classes by hash-pins, the exact diff scope, and targeted
  spot-checks (§2, §5, §8 items 6/8/9). The full re-derivation stands in the round-1 dossier.
- The campaign ledgers (`coverage.jsonl`, `review-log.jsonl`, `units.jsonl`) were not re-sought;
  round-1 recorded their absence under `lode/`.
- No corpus code executed; the corpus tree was read-only throughout.

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider
per the user's 2026-09-24 third substitution (CLAUDE.md); review executed 2026-09-26; W2 RE-REVIEW
round 2 (campaign plan L-5, final round). Reviewer is not the author lane and is a different
instance from the round-1 reviewer; no self-report seen.
