# Senior review — W3 round 2 (FINAL, L-5) — CU-227-scalus-starter-hello-cardano × cardalog

**VERDICT: ACCEPT** (record as `accepted-pending-route`: a6_confirmed = true and the
base-commit route rejects the locked surface — reproduced below. Final at this round.)

- **Language:** cardalog · **Unit:** CU-227-scalus-starter-hello-cardano (corpus row
  CC-0227, Scalus starter / Hello Cardano, Basic validation / tutorial, license unknown —
  user-authorized 2026-09-23 per `waves/W3-selection.md`, as recorded in the round-1 dossier)
- **Wave/round:** W3 / r2 (second and final revise round, plan L-5). Round-1 dossier
  (`../w3-r1/CU-227-scalus-starter-hello-cardano-cardalog/REVIEW.md`): REVISE, three
  comment-only corrections F1a/F1b/F1c.
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Date 2026-09-28.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Bias control:** translator/reviser self-reports not in the repo, not requested, not
  reconstructed; SOURCE.md / LIMITATIONS.md audited against reality, none of their claims
  credited as proof.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.clog`
(130 lines; 4 code lines 118, 119, 121, 122 — the header grew 10 lines under the r1
corrections, moving the module line from 109 to 118). Source of record read IN FULL (124
lines, `repositories/scalus3/scalus-starter/8b2a87ea971a/src/main/scala/starter/MintingPolicy.scala`
under the corpus root; the ask's path truncated the commit dir to `8b2a87ea` — actual dir
is `8b2a87ea971a`, as round 1 also noted). Corpus tree never executed, never written.

---

## Round-1 corrections — verification on current bytes

Method: `git show 026e09730:<artifact>` hashes to `898e1c93…` (the exact bytes round 1
reviewed); `git diff 026e09730 -- <artifact>` shows **exactly two hunks**, both inside `%`
comment lines (the module/clause lines are untouched; worktree == HEAD `b91113cfa` for the
whole unit dir, `git status --porcelain` empty). Every corrected claim then re-audited
independently below.

- **F1a — applied-exactly.** `.clog:47-53` now carries the prescribed scoped statement
  ("no relation over the tx mint field exists on any .clog code line (repo-wide sweep
  this session; the attested context relations in use are tx_signer/2, …, plus the FC06
  port residuals tx_redeemer_sha256/1 and tx_signed_by/1 - none reads mint)"); the
  non-reproducible "repo-wide relation census lists only …" sentence is gone. Verbatim
  per the round-1 "e.g." text modulo em-dashes rendered as ASCII hyphens (the artifact is
  ASCII-only — check 12). The replacement's claims re-verified true (checks 6-7).
- **F1b — applied-exactly.** `.clog:69-75` now reads "the every-purpose _ScriptInfo head
  is purpose-widening, not purpose-preserving: its refused form is CU-201's bare
  unconditional accept, and the accepted CU-203 guarded-signer form was declined here
  because … (fail-open on three of four legs; CLG-17 rung (b)) - see LIMITATIONS." Every
  factual element verified: CU-201's bare fact (check 9), CU-203's guarded-signer clause
  and its r1 ACCEPT (check 9), and the three-of-four fail-open arithmetic (a signer-only
  clause drops the mint-shape, token-name and deadline legs).
- **F1c — applied-exactly.** `.clog:66-69` now reads "the superseded CU-084 spelling
  (declined by the clauseless CU-104/CU-108/CU-137 precedents)". Verified: CU-084.clog:73-77
  carries `spending_script` in its entry head; CU-104/CU-108/CU-137 are clauseless with r1
  ACCEPT dossiers (check 9).

LIMITATIONS.md is byte-unchanged since round 1 (round 1 marked its CU-203 citation
optional; not added — permitted). VERIFICATION.md's only change is the honest re-gate of
the cardalog row (state annotated "re-gated post w3-r1-revise 2026-09-28"; diagnostic span
updated 109:47→118:47 to match the header growth) — verified against my own run (check 3).

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `2f91219252d68e515171f81977e88ef8c193e789a4b3b3707172eaa1c49e5080`
   — matches the ask's expected hash. PASS.
2. `shasum -a 256` on the pinned source →
   `73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a` — matches the corpus
   row. Source read IN FULL; every header source-line citation re-verified against the
   bytes (list under Fidelity). PASS.
3. **Parse gate reproduction** —
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.clog`
   → **exit 1**, single diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.clog:118:47-118:47: invalid character '['`
   — byte-identical to VERIFICATION.md:42 (which records exactly this post-revise span).
   Note: the ask quoted the round-1 span `…clog:109:`; the corrected header grew 10 lines,
   so the current span is 118:47 — the `[` opening the `module/2` export list (col 47 of
   line 118). The re-gated VERIFICATION row is the honest record; my run matches it. PASS
   (A5/A6 evidence, not a defect). Binary pre-existed and ran; no build run (ask law).
4. **Locked-fixture baseline reproduction** —
   `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `CLOG-LC2-E-PARSE: …family_vesting_claim.clog:1:33-1:33: invalid character '['`;
   fixture sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` matches
   the style-guide pin (sections/cardalog.md:7), and HARNESS.md:64-76 records this exact
   baseline (cardalog `check` exit 1 `1:33 invalid character '['`) at the base commit.
   The artifact's rejection is the pre-lock route rejecting a locked-sanctioned form. PASS.
5. **Correction-application audit** — `git diff 026e09730 -- <artifact>`: exactly two
   hunks, both `%`-comment lines (F1a; F1c+F1b). No code line (118/119/121/122) touched;
   `git show 026e09730:<artifact> | shasum -a 256` = `898e1c93…` (round-1's recorded
   hash); unit dir clean vs HEAD. PASS.
6. **Mint-field view existence (F1a load-bearing claim)** — repo-wide code-line sweep
   (`.clog`, comments stripped, build trees excluded by name from conclusions): the only
   tx-prefixed atoms on code lines are tx_signer, tx_signatory, tx_redeemer_constr,
   tx_validity_start, tx_validity_lower, tx_info, tx_output, tx_signed_by, tx_lower_bound,
   tx_paid_to, tx_validity_strict_after, tx_tag, tx_redeemer_message, tx_signer_count,
   tx_redeemer_sha256 — **none reads mint**. Mint-named code-line hits are only LOCAL
   relations: `add_ada_rewards_minted/2`, `mint_littercoin_minted/3` (CU-131.clog:211,215,
   LD-D3 declarations, no clause), `selected_mint` tag dispatch (CU-131.clog:237),
   `ledger_mint_redeemer_present/1` (CU-051.clog:134). No imported schema relation over
   the tx mint field exists anywhere. PASS.
7. **Upper-bound view existence** — code-line sweep for validity/upper/deadline atoms:
   only lower-bound views exist (`tx_validity_start/2` locked fixture:19; pre-lock
   `tx_validity_lower/1` FC06 refund.clog:7,12 and `tx_validity_strict_after/1` FC06
   dispatch.clog:11,24; legacy `tx_lower_bound/1`). The upper-bound-shaped locals are
   clauseless LD-D3 carriers: `collection_window_upper_honoured/2` (CU-136.clog:152-155,
   called :209, no clause — CU-136:192 says "clauseless … (CLG-17 b)"), and
   `redeem_window_before_deadline_honoured/2` (CU-138.clog:156-159, called :193, no
   clause; CU-139.clog:167-170, called :205, no clause). No imported upper-bound view
   exists. The finiteOrFail / `to <= mintDeadline` gap claim is TRUE. PASS.
8. **`minting_script` sweep** — repo-wide `.clog`: 24 files × 1 occurrence each (this
   artifact's `.clog:42` is one); the other 23 are all `%` comment mentions; **zero code
   lines** (code-line sweep empty). The header's "session sweep: 23 occurrences, all %
   comment mentions" (.clog:44-45) counts the repo outside this artifact — the round-1
   adjudicated reading, still accurate. PASS.
9. **Precedent re-verification** (all read on current bytes, not assumed):
   - CU-201.clog:63-66: `nft_mint(script_context(_TxInfo,_Redeemer,_ScriptInfo)).` — the
     bare unconditional accept. ✓
   - CU-203.clog:108-118: `nft_multisig_mint(script_context(TxInfo,_Redeemer,_ScriptInfo)) :- tx_signer(TxInfo,Buyer), buyer(Buyer), …` —
     the guarded-signer every-purpose head; r1 dossier verdict **ACCEPT**
     (accepted-pending-route). ✓ (F1b's "accepted CU-203 guarded-signer form".)
   - CU-084.clog:73-77: `validate_mint(script_context(_TxInfo,_Redeemer,spending_script(_TxOutRef,_Datum))).` —
     the purpose-swapped spelling. ✓ (F1c.)
   - CU-104 / CU-108 / CU-137: identical clauseless skeletons (module/use_module/plutus/
     export_validator, no clause, "Reject-all posture" footnote); r1 dossiers **ACCEPT**
     (accepted-pending-route) each. ✓ ("declined by the clauseless … precedents".)
   - CU-095 r1 dossier: "REVISE (one exact documentation correction; artifact code and
     posture stand)"; CU-213 r1 dossier: "REVISE (one class-3 idiomaticity finding …;
     artifact bytes …)" — the "CU-095/CU-213 whole-policy precedents" citation (.clog:82-83)
     is accurate. CU-213.clog:116 carries the "no cardalog call site" wording the header's
     "CU-213 no-call-site rule" cites. ✓
   - CU-019 (aiken unit) .clog:70-72,95: `factory_owner/1` declared by LD-D3 directives,
     called, **no clause**, no fabricated literal — the CLG-19.3 disclosed-placeholder
     disposition the header cites (.clog:102). ✓
   - CLG-17 itself names the CU-017 inexpressible-leg pattern (sections/cardalog.md:402-404),
     cited at .clog:83. ✓
10. **Deadline arithmetic** —
    `python3 -c "import datetime;print(datetime.datetime.fromtimestamp(1893456000, datetime.timezone.utc))"`
    → `2030-01-01 00:00:00+00:00`; header's claim (.clog:32-34) correct. PASS.
11. **Character/form audit** — `LC_ALL=C grep -c '[^ -~]' <artifact>` → 0 (ASCII-only, no
    tabs); 130 lines, newline-terminated (`od -c` on last byte → `\n`); `%`-comments only;
    module name `cu227_scalus_starter_hello_cardano` matches the `cu104_…`/`cu137_…`
    convention; entry `hello_mint/1` policy-descriptive snake_case (CLG-14); directive
    order and blank-line layout identical to the accepted CU-104/CU-108/CU-137 family.
    PASS.
12. **Provenance block** — all A1 fields present and correct (.clog:1-12): unit-id,
    CC-0227, repo `scalus3/scalus-starter`, pin `8b2a87ea971a…420`, path, source sha256
    (verified), license `unknown` (matches the corpus row), purpose minting, base commit
    (present at HEAD history, `git log --oneline -1 2c2700dcc…`), date 2026-09-27, lane
    `w3-cu-0227-cardalog`, reviewer `queued (a senior review is pending; you never
    self-accept)` — correct for an artifact not yet accepted at review time (CLG-19.1;
    the controller fills it after ACCEPT). SOURCE.md carries the full block; all five
    sibling artifacts exist on disk. PASS.
13. **Canonical FC set** — `examples/family/contracts/FC00…FC07/cardalog/*.clog` (15
    files) present for the idiomaticity comparison; FC06 citations (refund.clog:12,
    dispatch.clog:24, port.clog:2-3) verified byte-exact in the sweeps above. PASS.

## Six rubric classes (scored afresh)

1. **Fidelity (blocking) — PASS.** Source read in full; every policy-bearing element is
   traced or recorded: parameter decode `param.to[MintingConfig]` (:114-122, header
   .clog:15-22 with MintingConfig fields :24-28 and the baked-in-parameter trust model
   :19-23 — all line citations verified); per-policy mint lookup `tx.mint.tokens(ownPolicyId)`
   (:81, gap — check 6); the exactly-one Cons/Nil match (:85-86 with "Multiple tokens
   found" :93-94, gap); token-name equality (:87, gap); `amount > BigInt(0)` mint/burn
   split (:90, gap; the zero-amount edge honestly follows the source's own comment, and
   LIMITATIONS.md:76 records "only amount>0 triggers the deadline legs, source:90");
   finiteOrFail (:91, gap — check 7); inclusive `to <= 1893456000000` deadline (:50,:92,
   gap, constant + UTC conversion verified, check 10); admin signature `tx.isSignedBy`
   (:97, expressible in isolation as tx_signer/2 but unreachable without a
   purpose-preserving head — recorded at .clog:63-77 and LIMITATIONS.md:71,76); all five
   source error strings in the header. The artifact contains no accepting code (4
   directive lines, no clause), so there is no silent simplification. Purpose is minting
   and preserved — never swapped to spending_script (that superseded CU-084 route is now
   correctly attributed, F1c) and not widened via _ScriptInfo (the CU-201/CU-203
   landscape is now correctly characterized, F1b). Net acceptance relation re-derived
   independently: artifact accepts nothing, source conditionally accepts → strictly
   stronger, exactly as stated (.clog:90-94, LIMITATIONS.md:66). The CLG-17 rung-(b)
   whole-policy posture is authority-grounded with three same-round ACCEPT precedents
   (CU-104/CU-108/CU-137).

2. **Surface legality (blocking) — PASS.** The four code lines use only locked-fixture
   forms: `module/2` with the unit-slug snake name (fixture:1, CLG-02/14),
   `use_module(cardano_plutus_v3)` (fixture:2) with no datum module — correct for a
   datum-less minting policy and the CU-104/CU-108/CU-137 precedent, reason recorded
   (.clog:104-106); `plutus(v3)` (fixture:5); `export_validator(hello_mint/1)`
   (fixture:6). No invented syntax, no Mercury, no dossier-draft forms, no cross-language
   leakage. The W3-flagged minting teaching forms (Context.Tx.MintsExactlyOne /
   AuthoritySpent) are not cardalog forms and do not appear; there is no clause at all,
   so no v3-pragma+mint-forms composition arises. The clauseless entry is the CLG-17
   whole-policy reject-all posture. No `traversal_bound` (no clause enumerates — an
   unused bound is a located error, LD-D2/CLG-13, recorded .clog:106-108), no LD-D3
   directives (no user-defined relations), no redeemer tag facts (source redeemer is
   plain unused Data) — each omission justified in the header. A6: every locked-surface
   form used is authority-sanctioned AND the parse failure is reproduced (check 3) and
   logged (VERIFICATION.md cardalog row) → **a6_confirmed = true**.

3. **Idiomaticity (quality) — PASS.** Naming, layout, comment discipline,
   provenance-block-first structure and the "Reject-all posture" footnote match the
   accepted CU-104/CU-108/CU-137 family exactly (check 11); ASCII, %-comments, policy-
   descriptive entry name. The corrected sentences read accurately and cite their
   authorities (CLG-15/CLG-17/CLG-19.3/LD-D1/LD-D2/A2). No non-idiomatic-but-legal
   construct found; no rewrite suggestions.

4. **Honesty (blocking) — PASS.** Every testable claim audited and confirmed: hashes
   (checks 1-2, 4), the parse diagnostic byte-for-byte (check 3), the correction hunks
   exactly as prescribed (check 5), the no-mint-view and no-upper-bound-view gap claims
   (checks 6-7), the comment-only `minting_script` sweep (check 8), every precedent
   citation including the three round-1-corrected ones (check 9), the deadline arithmetic
   (check 10), all source line/error-string citations (check 2), the HARNESS baseline
   citation (check 4). VERIFICATION.md was honestly re-gated post-revise (span updated to
   the current bytes, annotated as such) rather than left stale. LIMITATIONS.md:76's
   disclosure of the declined _ScriptInfo+signer alternative now matches the corrected
   header. Nothing is overstated about the artifact's behavior (it claims no expressed
   policy; "strictly stronger" is logically correct). The three round-1 findings were
   precision defects, not dishonesty, and are gone.

5. **License/provenance (blocking) — PASS.** Full A1 block in the artifact header and
   SOURCE.md (check 12); license `unknown` matches the corpus row (user-authorized
   selection, per round-1's record); no GPL/AGPL exposure (A8); reviewer field
   queued-plus-prose — correct for this round; the ledger records the review (not touched
   by me, per hard law).

6. **Parse evidence (blocking) — PASS.** VERIFICATION.md records the command, exit 1,
   mechanical state `parse-rejected-route-prelock` (re-gated post w3-r1-revise, honestly
   annotated), and the full first diagnostic; I reproduced the run with the same binary
   and working directory and got the identical exit and diagnostic (check 3), and
   confirmed the rejection is the pre-lock route rejecting the locked `module/2`
   export-list bracket by reproducing the locked fixture's identical failure class and
   the HARNESS.md baseline (check 4). Per the ask's route law this is evidence, not a
   defect.

## Non-blocking observations (no rubric class; no action required)

- The ask's quoted diagnostic span (`…clog:109:`) is the round-1 artifact's span; the
  current bytes fail at 118:47 because the corrected header grew 10 lines. VERIFICATION.md
  records the current span and marks the re-gate — the record is the honest one. No action.
- The header's "23 occurrences, all % comment mentions" (.clog:44) counts the repo
  outside this artifact (24 files total including this one, check 8) — the round-1
  adjudicated reading; still accurate as scoped.
- `tx_signed_by/1` also occurs in legacy/expose-package trees (`examples/cardalog/legacy/`,
  `lode/language-family/packages/family-expose-2026-08-08/`) beyond FC06 port.clog; the
  corrected sentence's "FC06 port residuals" is accurate for the canonical
  `examples/family/contracts/` tree, and the load-bearing "none reads mint" holds
  everywhere including the legacy spellings (check 6). No action.
- The forward-looking "accepted-pending-route per A6" sentence (.clog:112-116) describes
  the recording category this review confers; the reviewer field honestly reads queued
  and only the controller fills it after ACCEPT (CLG-19.1). Same sentence shape as the
  r1-ACCEPTed CU-104/CU-108/CU-137. Not self-acceptance.

## What I did NOT check

- No `dune build` / `make` (ask law); the `cardalog` binary pre-existed and ran.
- SOURCE.md's "120/120 provenance_ok" (controller process data, outside the repo).
- The sibling-language artifacts and their VERIFICATION/LIMITATIONS rows (.cabol/.pascard/
  .abas/.karda) — outside this single-artifact review; their own r1/r2 dossiers exist.
- Scalus library semantics beyond the source file itself; no corpus or scalus code executed.
- Whether a future locked-route checker would accept a clauseless exported entry — no such
  route exists at the base commit; that is exactly what accepted-pending-route records.

## Verdict law application

All three round-1 corrections applied exactly (comment-only; no code line touched); the
revision introduced no new defect — every claim the two hunks added was re-audited true.
All six rubric classes pass with fresh eyes; nothing is overstated, missing, or fabricated.
**ACCEPT**, recorded `accepted-pending-route` per rubric §5 / plan A6 with
**a6_confirmed = true** (every locked-surface form used is authority-sanctioned; the parse
failure is reproduced by me and logged in VERIFICATION.md). Final at this round per L-5.
