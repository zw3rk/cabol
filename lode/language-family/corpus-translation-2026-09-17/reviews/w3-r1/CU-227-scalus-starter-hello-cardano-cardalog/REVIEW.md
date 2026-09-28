# Senior review — W3 round 1 — CU-227-scalus-starter-hello-cardano × cardalog

**VERDICT: REVISE** (three exact comment-only corrections; the artifact's code, posture and
provenance stand. a6_confirmed = true and the base-commit route rejects the locked surface —
reproduced below — so once the corrections land the artifact is eligible for
`accepted-pending-route` per rubric §5 / plan A6.)

- **Language:** cardalog · **Unit:** CU-227-scalus-starter-hello-cardano (corpus row CC-0227,
  Scalus starter / Hello Cardano, Basic validation / tutorial, license unknown — user-authorized
  2026-09-23 per `waves/W3-selection.md:39,79`)
- **Wave/round:** W3 / r1 (first review of this artifact; no prior CU-227-cardalog dossier —
  the four sibling-language dossiers exist, this one did not)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, packet §2). Review date 2026-09-27
  (campaign clock); session 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Bias control:** translator self-report not in the repo, not requested, not reconstructed;
  SOURCE.md / LIMITATIONS.md audited against reality, none of their claims credited as proof.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.clog` (121 lines, 4 code lines: 109, 110, 112, 113)
Source of record: `repositories/scalus3/scalus-starter/8b2a87ea971a/src/main/scala/starter/MintingPolicy.scala`
(corpus root `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`;
note the ask's path truncated the commit directory to `8b2a87ea` — the actual directory is
`8b2a87ea971a`; file located, hash verified). Read IN FULL (124 lines). Corpus tree never
executed, never written.

---

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `898e1c9331c787cf33128430c4be4f2e668ce3c0a7b0e4b07e8dbcad16628365`
   — matches the ask's expected hash. PASS.
2. `shasum -a 256` on the pinned source →
   `73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a` — matches the corpus
   row's expected hash. PASS.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` →
   `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — matches the style-guide
   pin (sections/cardalog.md:7). PASS.
4. **Parse gate reproduction** —
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.clog`
   → **exit 1**, single diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.clog:109:47-109:47: invalid character '['`
   — byte-identical to VERIFICATION.md's cardalog row (exit 1,
   `parse-rejected-route-prelock`, same span 109:47-109:47) and a prefix-match of the ask's
   stated diagnostic. Line 109 col 47 is the `[` opening the `module/2` export list. PASS
   (A5/A6 evidence, not a defect). The binary pre-existed and ran; no build was run (ask law).
5. **Locked-fixture baseline reproduction** —
   `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `CLOG-LC2-E-PARSE: …family_vesting_claim.clog:1:33-1:33: invalid character '['`
   — the fixture's own module `[` fails the same way (HARNESS.md baseline 2026-09-22). The
   artifact's rejection is the pre-lock route rejecting a locked-sanctioned form. PASS.
6. **`minting_script` sweep** (repo-wide, `--include="*.clog"`, `_build` excluded): 24 hits;
   the artifact's own header comment at `.clog:42` is one of them; the other **23** are all
   `%` comment lines in 23 other artifacts; **0 code lines**. The header's "23 occurrences,
   all % comment mentions" (`.clog:44-45`) is accurate for the repo outside this artifact. PASS.
7. **Relation census** (code lines only, `%` lines stripped — `awk 'match($0,/^[ \t]*%/){next}'`):
   - corpus-idiomatic `.clog` only: `tx_signer/2`, `tx_redeemer_constr/1`, `tx_validity_start/2`,
     `tx_output/2`, `tx_validity_strict_after/1` (+ the `tx_info` constructor);
   - corpus + canonical FC00–FC07 + locked fixture: those **plus** `tx_signatory/1`,
     `tx_validity_lower/1`, `tx_redeemer_message/1`, **plus `tx_signed_by/1`
     (`examples/family/contracts/FC06-htlc-hashlock/cardalog/port.clog:3`) and
     `tx_redeemer_sha256/1` (same file, line 2)** — both canonical pre-lock code lines, both
     absent from the header's census list;
   - read literally repo-wide, also `tx_lower_bound/1`, `tx_paid_to/2`, `tx_signer_count/4`
     (`examples/cardalog/legacy/`, `lode/language-family/packages/family-expose-2026-08-08/`).
   → the header's "the repo-wide relation census lists only [8]" (`.clog:48-51`) is **not
   reproducible** (finding F1a). The load-bearing conclusion was independently confirmed
   (check 8). PARTIAL.
8. **Mint-field view existence** (the operative claim of `.clog:46-47`, "tx.mint.tokens(ownPolicyId)
   … exposes no relation on any .clog surface"): repo-wide code-line sweep for mint-named
   predicates finds only *local* names — `validate_mint/1` is CU-084's entry predicate
   (CU-084.clog:62-77, a purpose-swapped `spending_script` head, no mint read);
   `mint_littercoin_minted/3`, `add_ada_rewards_minted/2` (CU-131.clog:210-223) are
   LD-D3-declared local relations with **no defining clause**; `token_minted/`, `only_minted_token/`
   occur only in `%` comments. **No schema relation over the tx mint field exists anywhere.** The
   gap claim is TRUE. PASS.
9. **Upper-bound view existence**: code-line sweep for upper/validity atoms finds only `Deadline`
   variables and local predicate names; the only upper-bound spellings are local declared-undefined
   relations (`collection_window_upper_honoured/2`, CU-136.clog:152-155 — declared, called at
   :209, no clause). No `tx_validity_upper`-class imported view exists. The finiteOrFail /
   `to <= mintDeadline` gap claim (`.clog:54-60`) is TRUE. PASS.
10. **Line-citation audit** (all verified against the files): fixture:14 `spending_script` ✓,
    fixture:18 `tx_signer/2` ✓, fixture:19 `tx_validity_start/2` ✓,
    FC06 `refund.clog:12` `tx_validity_lower(Lower), Lower >= 2000` ✓, FC06 `dispatch.clog:24`
    `tx_validity_strict_after(Deadline)` ✓, source :19-28 (MintingConfig derives FromData/ToData,
    deployment-baked) ✓, :50 (`BigInt("1893456000000")`) ✓, :81 (`tx.mint.tokens(ownPolicyId)`) ✓,
    :85-86 (`Cons((tokName, amount), Nil)`) ✓, :87 (`"Token name not found"`) ✓, :90 (`amount > BigInt(0)`) ✓,
    :91 (`finiteOrFail("Must have finite upper bound")`) ✓, :92 (`to <= mintDeadline`,
    `"Minting deadline passed"`) ✓, :93-94 (`fail("Multiple tokens found")`, covers Nil and
    multi-token shapes) ✓, :97 (`tx.isSignedBy`, `"Not signed by admin"`) ✓, :114-122
    (`mint(param, redeemer, policyId, tx)` decoding `param.to[MintingConfig]`) ✓. All five source
    error strings are recorded in the artifact header. PASS.
11. **Deadline arithmetic**: `python3 -c "import datetime;print(datetime.datetime.fromtimestamp(1893456000, datetime.timezone.utc))"`
    → `2030-01-01 00:00:00+00:00` — the header's "1893456000000 ms is 2030-01-01 00:00:00 UTC
    (recomputed this session)" (`.clog:32-34`) is arithmetically correct. PASS.
12. **Precedent verification** (read, not assumed):
    - CU-104/CU-108/CU-137-cardalog: identical clauseless shape
      (CU-104.clog:78-84, CU-108.clog:82-88, CU-137.clog:93-99), all with W3-r1 **ACCEPT**
      dossiers in this directory.
    - CU-095/CU-213-cardalog: clauseless + tag facts, REVISE dossiers for documentation /
      idiomaticity only — "artifact code and posture stand".
    - CU-201-cardalog (pilot): bare every-purpose fact
      `nft_mint(script_context(_TxInfo,_Redeemer,_ScriptInfo)).` (CU-201.clog:63-66) — the
      superseded pre-v1.1 unconditional accept.
    - **CU-203-cardalog (W3 r1, ACCEPT)**: `nft_multisig_mint(script_context(TxInfo,_Redeemer,_ScriptInfo)) :- tx_signer(TxInfo,Buyer), buyer(Buyer), … `
      (CU-203.clog:108-118) — an every-purpose head **with guarded `tx_signer/2` legs** on a
      minting row whose mint-shape legs were recorded gaps. Material to finding F1b.
    - CU-084-cardalog (pilot, accepted): `validate_mint(spending_script(_TxOutRef,_Datum)).`
      (CU-084.clog:73-77) — the actual purpose-swapped spelling. Material to F1c.
    - CU-019-cardalog: `factory_owner/1` declared with LD-D3 directives and **no clause**
      (CU-019.clog:70-72) — the CLG-19.3 disclosed-placeholder disposition the header cites
      (`.clog:93`). PASS.
13. **Character / form audit**: ASCII-only (`LC_ALL=C grep -c '[^ -~]'` → 0),
    newline-terminated, `%`-comments only, module name `cu227_scalus_starter_hello_cardano`
    matches the `cu104_…`/`cu137_…` convention, entry `hello_mint/1` policy-descriptive
    snake_case (CLG-14). PASS.
14. **Campaign conventions**: base commit present (`git log --oneline -1 2c2700dcc…` →
    `2c2700dcc review(stage0): accept finite R4 exit correction`); lane `w3-cu-0227-cardalog`
    matches the sibling convention; reviewer field reads
    `queued (a senior review is pending; you never self-accept)` — no reviewer id, no
    self-acceptance, and this is a round-1 artifact, so `queued` is correct per the ask
    (the parenthetical gloss is the majority W3 cardalog spelling, already adjudicated
    acceptable in the CU-095 dossier). PASS.

## Findings

### F1 (blocking as a unit — documentation accuracy in the artifact header; the REVISE cause)

Three header sentences state claims about the repo / campaign record that do not survive
audit. None changes the artifact's code, posture, acceptance relation, or provenance, and the
operative gap claims they support are all independently TRUE (checks 7-9). The corrections are
comment-only.

**F1a — the "repo-wide relation census" list is not reproducible.**
`CU-227-…clog:47-52`: "tx.mint.tokens(ownPolicyId) (line 81) exposes no relation on any .clog
surface: the repo-wide relation census lists only tx_signer/2, tx_validity_start/2,
tx_output/2, tx_redeemer_constr/1, tx_validity_strict_after/1, tx_validity_lower/1,
tx_signatory/1, tx_redeemer_message/1". My code-line census (check 7) finds two further
canonical spellings the list omits — `tx_redeemer_sha256/1`
(`examples/family/contracts/FC06-htlc-hashlock/cardalog/port.clog:2`) and `tx_signed_by/1`
(same file, line 3) — and, read literally repo-wide, `tx_lower_bound/1`, `tx_paid_to/2`,
`tx_signer_count/4` in `examples/cardalog/legacy/` and
`lode/language-family/packages/family-expose-2026-08-08/`. The census reads as a sweep result
and is not one. (Conclusion unaffected: none of these reads the mint field — check 8.)
**Exact correction** (`.clog:47-52`): replace "the repo-wide relation census lists only …" with
a scoped, reproducible statement, e.g. "no relation over the tx mint field exists on any .clog
code line (repo-wide sweep this session; the attested context relations in use are
tx_signer/2, tx_validity_start/2, tx_output/2, tx_redeemer_constr/1,
tx_validity_strict_after/1, tx_validity_lower/1, tx_signatory/1, tx_redeemer_message/1, plus
the FC06 port residuals tx_redeemer_sha256/1 and tx_signed_by/1 — none reads mint)".

**F1b — the every-purpose head is mischaracterized as "the refused CU-201 posture".**
`CU-227-…clog:64-66`: "the every-purpose _ScriptInfo head is the refused pre-CLG-17 CU-201
posture (an unconditional accept is fail-open)". What was refused in CU-201 was the **bare
fact** (`nft_mint(script_context(_TxInfo,_Redeemer,_ScriptInfo)).`, CU-201.clog:63-66) — an
unconditional accept with no body. The same W3 round **accepted** CU-203-cardalog using an
`_ScriptInfo` head **with guarded `tx_signer/2` legs** for a minting row whose mint-shape legs
were recorded gaps (CU-203.clog:108-118; ACCEPT dossier in this directory, which records the
wider purpose match as "strictly wider, honestly recorded" and the two-state net relation). A
reader of this header would falsely conclude no accepted precedent exists for the
`_ScriptInfo`+signer route — the exact adjudication this artifact turns on. Note the unit's
record is not dishonest: LIMITATIONS.md:76 discloses the alternative accurately ("A reviewer
could argue for the _ScriptInfo+signer clause as documented fail-open; I judged it refused by
CLG-17/CU-108"). The header sentence must match that disclosure.
**Exact correction** (`.clog:64-66`): replace with, e.g. "and the every-purpose _ScriptInfo
head is purpose-widening, not purpose-preserving: its refused form is CU-201's bare
unconditional accept, and the accepted CU-203 guarded-signer form was declined here because a
live admin-signature clause without the mint-shape, token-name and deadline legs would accept
admin-signed contexts the source rejects (fail-open on three of four legs; CLG-17 rung (b))
— see LIMITATIONS".

**F1c — the purpose-swap spelling is attributed to the wrong units.**
`CU-227-…clog:62-64`: "the only attested purpose narrowing is spending_script (swapping the
purpose - the clause would run under a purpose this policy never executes, the refused
CU-104/CU-108 spelling)". CU-104 and CU-108 are clauseless — they contain **no**
`spending_script` spelling; their headers *record the refusal* of the swap
(CU-104.clog:53, CU-108.clog:61). The artifact that actually spelled a minting policy as a
`spending_script` head is pilot CU-084 (`validate_mint(spending_script(_TxOutRef,_Datum)).`,
CU-084.clog:73-77 — superseded posture under v1.1 CLG-17).
**Exact correction** (`.clog:62-64`): replace "the refused CU-104/CU-108 spelling" with "the
superseded CU-084 spelling (declined by the clauseless CU-104/CU-108/CU-137 precedents)".

All three corrections are `%`-comment edits inside the artifact header; no code line
(109/110/112/113) changes, and the LIMITATIONS cardalog section already carries the honest
version of F1b's content (LIMITATIONS.md:76), so it needs no change beyond optionally citing
CU-203 there.

### Non-blocking observations (no rubric class; no action required)

- VERIFICATION.md's cardalog row records a `cardalog check` run while the artifact header
  (`.clog:104-107`) and LIMITATIONS.md:74 state the lane ran no parsers and "the controller
  verifies". I reproduced the run myself and got the byte-identical exit and diagnostic
  (check 4), so the recorded data is genuine, not fabricated; the attribution question
  (lane vs controller) is the controller's process convention and matches the CU-104/CU-095
  pattern. Not a finding.
- The header cites "the CU-095/CU-213 whole-policy precedents" (`.clog:73-74`): both exist as
  W3-r1 artifacts whose REVISE dossiers explicitly state "artifact code and posture stand" —
  valid posture precedent, cited accurately.
- SOURCE.md's "120/120 provenance_ok" (SOURCE.md:14-15) is controller process data, not
  in-repo testable evidence; neither credited nor contradicted (bias control).
- The source's `case _ => fail("Multiple tokens found")` also covers the empty-mint shape;
  the header records this correctly as "any other shape fails" (`.clog:25-26`).

## Six rubric classes

1. **Fidelity (blocking) — PASS.** Source read in full (124 lines). Every policy-bearing
   element is traced or recorded: the parameter decode `param.to[MintingConfig]` (:114-122,
   header `.clog:16-22`), the per-policy mint lookup (:81, gap, check 8), the exactly-one
   Cons/Nil match (:85-94, gap), token-name equality (:87, gap), the amount>0 mint/burn split
   (:90, gap; burn-anytime recorded), finiteOrFail (:91, gap, check 9), the inclusive
   `to <= 1893456000000` deadline (:50,:92, gap, constant + UTC conversion verified in check 11),
   the admin signature (:97, expressible-but-unattachable, recorded at `.clog:60-68` and
   LIMITATIONS.md:71), and all five source error strings in the header. The artifact contains
   no accepting code at all (4 directive lines, no clause), so there is no silent
   simplification. Purpose is minting and is preserved; it is never swapped to
   `spending_script`. Net acceptance relation re-derived independently: the artifact accepts
   nothing, the source conditionally accepts (admin-signed conforming mints and anytime
   burns), hence nothing artifact-accepted is source-rejected and every source-accepting
   context rejects — "strictly stronger", exactly as stated (`.clog:81-85`,
   LIMITATIONS.md:66). The CLG-17 rung-(b) whole-policy posture is authority-grounded and
   precedented (CU-104/CU-108/CU-137 ACCEPT; CU-095/CU-213 posture-standing), and declining
   the CU-203 guarded-signer route is the *safer* direction with the judgment recorded in
   LIMITATIONS.md:76 — the mischaracterization of that route's precedent status is F1b
   (documentation), not a fidelity break.

2. **Surface legality (blocking) — PASS.** Forms used: `%` comments (CLG-01); `module/2`
   with the unit-slug snake name (CLG-02/14, fixture:1); `use_module(cardano_plutus_v3)`
   (fixture:2) with no datum module — correct for a datum-less minting policy and the
   CU-084/CU-201/CU-095/CU-104/CU-108/CU-137 precedent, recorded with reason (`.clog:95-97`);
   `plutus(v3)` (fixture:5); `export_validator(hello_mint/1)` (fixture:6). No invented syntax,
   no dossier-draft forms, no Mercury, no cross-language leakage; none of the W3-flagged FC04
   mint forms (MintsExactlyOne/AuthoritySpent — which are not cardalog forms in any case) and
   no v3-pragma+mint-forms composition (there are no clauses and no mint forms at all). The
   clauseless entry is the CLG-17 whole-policy reject-all posture over the superseded CU-201
   bare-accept. No `traversal_bound` (no clause enumerates — LD-D2/CLG-13, `.clog:97-99`), no
   LD-D3 directives (no user-defined relations), no redeemer tag facts (the source's redeemer
   is plain unused Data, no tagged ABI) — each omission justified and recorded. A6: every
   locked-surface form used is authority-sanctioned AND the parse failure is reproduced
   (check 4) and logged (VERIFICATION.md cardalog row) — **a6_confirmed = true**.

3. **Idiomaticity (quality) — REVISE via F1.** Naming, layout, comment discipline and the
   provenance-block-first structure match the accepted CU-104/CU-108/CU-137 family exactly
   (check 13). The one idiomaticity-relevant deviation from an accepted precedent — declining
   CU-203's `_ScriptInfo`+guarded-signer shape in favour of the clauseless rung-(b) posture —
   *is* recorded with justification (LIMITATIONS.md:76), satisfying the ask's precedent law,
   and is the conservative direction; but the header's account of that precedent landscape is
   wrong (F1b), which is exactly what the corrections fix. Apply F1a-F1c; no rewrite
   suggestions beyond them.

4. **Honesty (blocking) — PASS (with F1 owed to precision, not to dishonesty).** Every
   testable operative claim audited and confirmed: hashes (checks 1-3), the parse diagnostic
   byte-for-byte (check 4), the 23-occurrence comment-only `minting_script` sweep (check 6),
   the no-mint-view and no-upper-bound-view gap claims (checks 8-9), every line citation
   (check 10), the deadline arithmetic (check 11), the CU-019 clauseless-deployment
   disposition (check 12). Nothing is overstated about the artifact's own behavior — it
   claims no expressed policy, and the strictly-stronger net relation is logically correct.
   No fabricated verification data (the VERIFICATION.md row is exactly reproducible). F1's
   three sentences are imprecisions about *repo/campaign records* in supporting commentary,
   with the honest version already present in LIMITATIONS.md:76 — repairable documentation,
   the CU-095 REVISE genre, not a REJECT-grade honesty break.

5. **License/provenance (blocking) — PASS.** The header (`.clog:1-12`) carries unit-id,
   corpus-row CC-0227, repo `scalus3/scalus-starter`, pin
   `8b2a87ea971a12155c55b54ef99d6a785b64e420`, path, source sha256 (verified, check 2),
   license `unknown` (matches the corpus row; the W3 selection records the explicit
   user-authorization of 2026-09-23, `waves/W3-selection.md:39,79`), purpose minting,
   base-commit (verified present, check 14), date 2026-09-27, lane `w3-cu-0227-cardalog`,
   reviewer `queued` — correct for a first-round artifact. No GPL/AGPL exposure (A8).
   SOURCE.md carries the full block plus the per-language artifact paths and purposes (all
   five artifacts exist).

6. **Parse evidence (blocking) — PASS.** VERIFICATION.md records the command, exit 1,
   mechanical state `parse-rejected-route-prelock`, and the full first diagnostic; I
   reproduced the run with the same binary and working directory and got the identical exit
   and diagnostic (check 4), and confirmed the rejection is the pre-lock route rejecting the
   locked `module/2` export-list bracket by reproducing the locked fixture's identical
   failure (check 5). Per the ask's route law this is evidence, not a defect.

## What I did NOT check

- No `dune build` / `make` was run (ask law); the `cardalog` binary pre-existed at
  `_build/install/default/bin/cardalog` (symlink to
  `_build/default/src/cardalog/cardalog_main.exe`, both present) and ran, so no
  stale-executable finding arises.
- SOURCE.md's "120/120 provenance_ok" controller process claim (outside the repo).
- The sibling-language artifacts in the unit (.cabol/.pascard/.abas/.karda) and their
  LIMITATIONS sections — outside this review's single-artifact scope (their own dossiers
  exist in this directory).
- Scalus library semantics beyond the file itself (`tx.mint.tokens`, `isSignedBy`,
  `finiteOrFail` read from the source and its comments; no corpus or scalus code executed).
- Whether a future locked-route checker would accept a clauseless exported entry — no such
  route exists at the base commit; that is exactly what A6 accepted-pending-route records.

## Verdict law application

REVISE per rubric §2 (repairable documentation/companion-data findings, class-3-family with
exact corrections; the CU-095-cardalog calibration for wrong header-record claims). The
revise lane applies F1a/F1b/F1c — three `%`-comment sentence replacements in the artifact
header, no code change to lines 109-113, no posture change, LIMITATIONS.md optionally adds
the CU-203 citation. Not REJECT: no overstated fidelity, no missing limitation, no fabricated
verification data — the unit's operative claims all verified true. **a6_confirmed = true**
(every locked-surface form used is authority-sanctioned; the parse failure is reproduced and
logged), so once the corrections land the artifact is eligible for `accepted-pending-route`
recording.
