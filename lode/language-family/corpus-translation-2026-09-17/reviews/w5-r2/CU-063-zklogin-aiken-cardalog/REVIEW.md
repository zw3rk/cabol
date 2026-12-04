# REVIEW — CU-063-zklogin-aiken x cardalog (W5 round 2 — FINAL)

- **Verdict: ACCEPT** (recorded accepted-pending-route per A6: a6_confirmed = true and the
  pre-lock route rejects the locked surface — FINAL at this round per L-5).
- **a6_confirmed: true** (every locked-surface form the artifact uses is authority-sanctioned;
  the parse failure is reproduced by me and logged in VERIFICATION.md).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), date 2026-09-30. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist: `git cat-file -t` → `commit`,
  `git log -1 --date=short` → 2026-09-18). W5 review round 2 (campaign plan T-21/L-5).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes). Bias control: translator/reviser self-reports never seen and not reconstructed;
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as controller-assembled claims, none
  credited as proof — every claim tested below was re-derived from the pinned tree, the repo,
  or a command I ran this session.

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.clog`
(139 lines; sha256 `12b987d8ad80d3e6f79344c19abdb91dd5d836b5dd2ca75eb91f2205b887d603`, recomputed
this session — matches the ask). Corpus source of record:
`repositories/eryxcoop/zklogin-aiken/315893c64eb7/backend/validators/zk_login.ak` (126 lines;
read in full; sha256 `78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9`,
recomputed this session — matches the ask, the corpus row, and the artifact header line 6).

## Round-1 corrections verified on the current bytes

Round-1 dossier: `reviews/w5-r1/CU-063-zklogin-aiken-cardalog/REVIEW.md` (REVISE, 2 findings).
Byte-level provenance of the revision: the pre-revise artifact at commit `c0069de32` hashes to
`29812a4f2fc49d2a6b0820c5907e114aaf7d58ca180109186bd4d766ea5849d9` (round-1's recorded hash);
`git diff c0069de32 HEAD -- <unit files>` shows the revision consists of exactly three hunks —
the F1 comment replacement in the .clog, the F2 note in LIMITATIONS.md, and a re-gate
annotation in VERIFICATION.md. Nothing else changed (SOURCE.md byte-identical, hash
`e7b4c1a8…` equal in both rounds).

- **F1 (false header claim about head-match semantics): applied-exactly.** The false sentence
  ("A non-Spending purpose or a Nothing datum fails the head match - ordinary clause failure,
  the source's rejection path (CLG-03).") is gone; `.clog:121-125` now reads "… checked
  completely (LD-D1, CLG-05). A non-Spending purpose fails the head match; a Nothing datum
  matches the _Datum ignore exactly as the source's ignored Option<Data> (zk_login.ak:17) -
  rejection of every context comes from the unsatisfiable body, ordinary clause failure
  (CLG-03, LD-D1)." — the round-1 suggested wording verbatim. I verified each claim of the
  replacement afresh: (a) a non-Spending purpose term cannot unify with
  `spending_script(_TxOutRef, _Datum)` (.clog:135) — head failure, true; (b) `_Datum` is a
  variable, so it unifies with `nothing` exactly as header lines 90-92 state — the internal
  contradiction is gone, true; (c) the source ignores the datum (`_datum: Option<Data>`,
  zk_login.ak:17, read this session), so a Nothing datum does not reject in the source either
  — true; (d) both carriers are declared with no clauses (.clog:109-114), so the body
  (.clog:137-139) is unsatisfiable and rejection comes from ordinary clause failure under
  LD-D1's solution-maps-to-acceptance contract — true.
- **F2 (missing CLG-12 LIMITATIONS note for the LD-D3 directive forms): applied-exactly.**
  LIMITATIONS.md line 65 now carries "LD-D3 directive declarations (`:- predicate/1`,
  `:- argument/4`, `:- determinism/2`, artifact lines 109-114) for the two fail-closed
  carriers: authority-sanctioned supplemental forms, not fixture-attested (CLG-12) —
  pending-route with the whole artifact" — the round-1 suggested wording verbatim, matching
  the uniform accepted precedent (CU-117 LIMITATIONS:41 "LD-D3 directive forms for local
  helper declarations are authority-sanctioned supplemental, not fixture-attested (CLG-12)",
  read this session; CU-019 same form).
- Incidental (not a round-1 finding): VERIFICATION.md line 41 gained "(re-gated post
  w5-r1-revise 2026-09-30)" — accurate (the gate result is unchanged because the .clog change
  is comment-only, before line 100 is unaffected; I reproduced the identical diagnostic on the
  post-revise bytes, check 3 below).

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `12b987d8ad80d3e6f79344c19abdb91dd5d836b5dd2ca75eb91f2205b887d603`
   — matches the ask.
2. `shasum -a 256` on the corpus source `zk_login.ak` →
   `78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9` — matches the ask, the
   corpus row, the artifact header line 6, and SOURCE.md line 9.
3. Mechanical gate, exactly as the ask names it:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.clog`
   → exit **1**, stderr/stdout: `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.clog:100:32-100:32: invalid character '['`.
   This reproduces VERIFICATION.md (`## cardalog`, lines 39-42: exit 1, mechanical state
   `parse-rejected-route-prelock`, identical diagnostic) byte-for-byte. Line 100 col 32 is the
   `[` of `:- module(cu063_zklogin_aiken, [zk_login_spend/1]).` — the locked fixture's own
   module-line form. **Discrepancy note, recorded honestly:** the ask's parenthetical quoted
   the expected first diagnostic as `invalid character ')'`; the ask's quote matches neither
   VERIFICATION.md nor my own reproduction — both say `invalid character '['`. The artifact's
   record is the accurate one; the ask's quote is a transcription artifact. Judged against
   reproduced reality, not the quote.
4. Baseline cross-check: `_build/install/default/bin/cardalog check
   test/family/locked_fc01/family_vesting_claim.clog` → exit 1,
   `…family_vesting_claim.clog:1:33-1:33: invalid character '['` — the locked fixture itself
   fails today's route on the same character class (HARNESS.md line 74 records exactly this
   baseline). The artifact's rejection is the documented pre-lock locked-surface rejection,
   not an unsanctioned construct. Fixture sha256 verified `a806be07…` = the style guide's
   recorded lock (sections/cardalog.md line 7), so the baseline I compared against is the
   byte-locked fixture.
5. Revision byte-provenance: `git show c0069de32:<artifact> | shasum -a 256` → `29812a4f…`
   (round-1's hash); `git diff c0069de32 HEAD -- <unit files>` → exactly the F1 + F2 + re-gate
   hunks described above; working tree clean against HEAD for all four unit files.
6. Read in full: the artifact (139 lines), `zk_login.ak` (126 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, the style guide `sections/cardalog.md` (CLG-01..CLG-19),
   the locked fixture, and the Phase 8 authority LD-D1..LD-D4 blocks (extracted from
   `PHASE8-DESIGN-ACTIONS.html`, sed 760-880 de-tagged).
7. Corpus-tree verification of every cross-file citation in the header: `types.ak`
   (ZkLoginRedeemer = max_epoch: Int + ephemeral_public_key: VerificationKey, lines 3-6),
   `ephemeral_auth.ak` (blake2b_224(eph_pk) then `list.has(tx.extra_signatories, …)`, lines
   6-9), `backend/aiken.lock` (modulo-p/ak-381 v0.1 at lines 9-12), repo-root `LICENSE`
   ("MIT License / Copyright (c) 2025 Eryx"), `backend/aiken.toml` (self-labels Apache-2.0),
   `backend/build/` contains only `package.json` (confirms LIMITATIONS cardalog uncertainty 1).
8. Precedent verification (fresh reads/greps this session): CU-117 (carrier form —
   `oracle_info_exceeds(TxInfo, Limit)` called in the entry body over a relation "declared
   with no defining clauses", CU-117:88-91,177; directive lines :126-134; LIMITATIONS:41
   CLG-12 note), CU-084 (`spending_script(_TxOutRef, _Datum))` :76 and the option-position
   ignore disclosure :51-52; no-constant-fabrication :27), CU-089 (tx_validity_start/2 "fails
   for an infinite lower bound" :82, "rejects spends with a NegativeInfinity lower bound"
   :95), CU-001 (`tx_signer(TxInfo, _Signer).` :116 with the same traversal_bound declared
   :102 "this one is used"), CU-019 (no-fabrication parameter disposition :27,:62), CU-060
   (same-day W5 sibling, lane `w5-cu-060-cardalog` :11). W5-r1 cardalog verdict census:
   7 ACCEPT (CU-064/143/159/162/228/229/230) / 8 REVISE — same-round precedent confirmed.
9. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit` (dated 2026-09-18) —
   the base-commit header field is real.

## Six scored classes (fresh scoring — the round-1 verdict does not carry)

### 1. Fidelity — PASS

Full trace of the source spend handler (zk_login.ak:16-35). Acceptance in the source is the
conjunction of three legs: the `expect` at :32 forces leg 3 (zk_verify_or_fail `fail`s at
:75-77 on a failed groth_verify), and :34 returns legs 1 ∧ 2.

| Source element | Artifact | Recorded? |
|---|---|---|
| Leg 1 `verify_ephemeral_signature` (:28 → ephemeral_auth.ak:6-9: blake2b_224(eph_pk) ∈ extra_signatories) | `tx_signer(TxInfo, _Signer)` (.clog:137) — reduced to signer existence | LIMITATIONS:63 "reduced to signer existence — a recorded weakening that is acceptance-neutral here" — verified neutral: legs 2-3 are clauseless carriers, so the body never succeeds and the weakening changes no acceptance outcome |
| Leg 2 `validity_range == entirely_before(max_epoch)` (:30) | clauseless carrier `validity_entirely_before_epoch/1` (.clog:109-111, called :138) | LIMITATIONS:62 + header:48-55; the non-probe of tx_validity_start/2 is sound and grounded: the source leg REQUIRES a NegativeInfinity lower bound and tx_validity_start/2 fails on infinite lower bounds (CU-089:82,95 — re-read this session), so probing would reject exactly the contexts the leg admits — an inversion, correctly avoided |
| Leg 3 `zk_verify_or_fail` Groth16 (:32, :43-84; VK :48-63 nPublic 4 at :50; public inputs [eph_pk_high, eph_pk_low, zk_login_id, max_epoch] at :32; 16+16 split :22-26; empty-proofs `expect Some` :65; failed verify `fail` :75-77) | clauseless carrier `groth16_proof_verifies/1` (.clog:112-114, called :139) | LIMITATIONS:61 + header:42-47; no VK hex literal carried or fabricated — correct CU-084 constant discipline (constants feed only the gapped leg) |
| `&&` conjunction, source order :28/:30/:32 | clause body conjunction in the same order (.clog:137-139) | — |
| Datum `_datum: Option<Data>` ignored (:17) | `_Datum` named ignore at the option position (.clog:135) | header:89-92 (CU-084:51-52,:76 accepted precedent form) |
| Redeemer payload (max_epoch, eph_pk, proofs) | `_Redeemer` ignore — no redeemer-payload read exists on the locked surface (CLG-15 table) | header:56-59 |
| Validator parameter `zk_login_id` (:15) | no call site, no value fabricated; datum relocation impossible without fabricating a schema over the opaque, source-ignored datum | header:79-87 + LIMITATIONS:64; CLG-19.3's no-fabrication rule (DON'T: invent a literal / leave a free atom) satisfied; CU-019 disposition cited and verified |
| Purpose spending (sole handler :16) | `spending_script(_TxOutRef, _Datum)` head + `% purpose: spending` (header:8) | no purpose swap (A9) |
| Test block :86-126 (host-side `test`/fixture values, "REPLACE THESE VALUES" at :97) | not translated | non-policy scaffolding per A7; identical treatment in accepted CU-089 (whose LIMITATIONS likewise carries no test-block entry — verified) and this unit's pascard sibling (LIMITATIONS:30) |
| Imports aiken/interval, aiken/primitive/bytearray, aiken/crypto | not translated — library plumbing of the gapped legs | header:85-87, mirroring accepted CU-089:100-101 |

Net acceptance relation (CLG-17-mandated sentence present, LIMITATIONS:66 + header:73-77):
the artifact accepts nothing (both carriers clauseless → body unsatisfiable) ⊊ the source's
conditional acceptance set — strictly STRONGER, verified true. Posture: legs 2-3 are exactly
CLG-17 rung (b) (accepting would authorize post-expiry spends / unproven zkLogin
authorizations — unverified state transitions); leg 1 is rung (a) at its expressible
fragment. No policy-bearing literal, branch, or operator silently dropped.

### 2. Surface legality — PASS

Form-by-form (the route stops at line 100, so post-100 content is verified by inspection
against fixture + authority + style guide):

- `:- module(cu063_zklogin_aiken, [zk_login_spend/1]).` (.clog:100) — fixture:1 form
  (module/2 with export list, snake_case unit identifier per CLG-02). The `[` rejection is
  the documented pre-lock baseline (checks 3-4).
- `:- use_module(cardano_plutus_v3).` (:101) — fixture:2. No datum module: sanctioned by the
  accepted CU-084 precedent for an opaque/ignored source datum (CU-084:76 has no datum module
  and spells the same head), disclosed at header:89-92.
- `:- plutus(v3).` / `:- export_validator(zk_login_spend/1).` (:103-104) — fixture:5-6. No
  mint forms present, so the minting-shell/pragma composition restriction is not engaged.
- `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:105) — fixture:7 verbatim; the
  bound resolves to imported tx_signer/2 and is used (called :137), satisfying LD-D2.
- Six LD-D3 directive lines (:109-114) — exactly the authority's Prolog-shaped forms
  (`:- predicate/1`, `:- argument/4` with `tx_info, in`, `:- determinism/2`); `in`/`semidet`
  matches the authority's own `required_signer/2` example shape ("a signer test consumes a
  key, so it is in and semidet"), and semidet is consistent with a clauseless relation (0
  solutions). CLG-12's LIMITATIONS note requirement — now satisfied (F2, LIMITATIONS:65).
- Head `zk_login_spend(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum)))`
  (:131-135) — script_context/3 + spending_script/2 = fixture:10-17; `_Redeemer`/`_TxOutRef`
  named ignores = fixture:13-14 / CLG-05 / LD-D1; `_Datum` option-position ignore = accepted
  CU-084:76.
- Body (:137-139): `tx_signer/2` (fixture:18 relation; CU-001:116 accepted existence
  spelling) + two goal calls on locally declared relations (CU-117:177 accepted carrier-call
  precedent).
- No invented syntax, no cross-language leakage, no `->`/`;`/`!`/negation/assert/dynamic/
  Mercury forms, percent comments only (CLG-01), one module, one clause, final period.

### 3. Idiomaticity — PASS

Module/entry/carrier naming (`cu063_zklogin_aiken`, `zk_login_spend/1`,
`validity_entirely_before_epoch/1`, `groth16_proof_verifies/1`) is policy-descriptive per
CLG-14 and matches the CU-117 house pattern; directive order and layout match the fixture;
lane id `w5-cu-063-cardalog` and reviewer `queued` + never-self-accept prose match the
same-day W5 convention (CU-060:11-12) and the round-1-ACCEPTed W5 siblings. No
non-idiomatic-but-legal construct found; no CLG rule cited against any construct.

### 4. Honesty — PASS (both round-1 findings repaired exactly; no new defect introduced)

The revision changed only comment bytes in the .clog plus the two companion lines (check 5) —
no code change, so no new fidelity/legality surface. The F1 replacement sentence is now true
on every clause (verified element-by-element, above). Every remaining auditable claim in the
companions checks out against reality: the gate record reproduced byte-for-byte (check 3);
the re-gate annotation accurate (check 5 + check 3); "acceptance-neutral", "accepts nothing",
"net strictly stronger" all verified true; "backend/build holds only package.json" verified
(check 7); every header cross-citation into the pinned tree verified (checks 7-8); the
fixture-baseline claim verified (check 4). The header's "Locked-form artifact:
accepted-pending-route per A6" prose is the uniform W5 house posture statement (identical in
round-1-ACCEPTed CU-064:140, CU-228:146, CU-143:224), coupled with reviewer `queued` and
VERIFICATION.md's own law that the status "is conferred only by senior review" — an offer of
posture, not a self-acceptance. No overstated fidelity, no missing limitation, no fake
verification data.

### 5. License/provenance — PASS

Header block complete and accurate (CLG-01/A1): unit-id, corpus-row CC-0063, repo
eryxcoop/zklogin-aiken, commit 315893c64eb7…, path backend/validators/zk_login.ak,
source-sha256 78bc5f… (recomputed, matches), license MIT (matches repo-root LICENSE read this
session; the row's license governs), base-commit 2c2700dc… (exists, check 9), date 2026-09-29,
lane w5-cu-063-cardalog (wave convention), reviewer queued-plus-prose — correct for this
round per the ask. SOURCE.md mirrors all fields (its hash is unchanged from round 1). No
GPL/AGPL concern (A8). Non-blocking observation (carried from round 1, unchanged, no
correction required): `backend/aiken.toml` self-labels Apache-2.0 while the repo root and
corpus row say MIT — recorded on the karda side of LIMITATIONS (:57) but not the cardalog
side; both permissive, the header carries the governing row license, completeness note only.

### 6. Parse evidence — PASS

VERIFICATION.md records command, exit 1, mechanical state `parse-rejected-route-prelock`
(with the accurate re-gate annotation), and the diagnostic; I reproduced the command exactly
and got the identical exit and diagnostic (check 3), and independently confirmed the
rejection class equals the byte-locked fixture's own (check 4, HARNESS.md:74). The ask's
quoted `')'` diagnostic is a transcription artifact (see check 3's discrepancy note) — the
artifact's record matches reproduced reality.

## A6 determination

(a) Every locked-surface form used is authority-sanctioned (class 2, form-by-form).
(b) The parse failure is reproduced (exit 1, identical diagnostic) and logged in
VERIFICATION.md. → **a6_confirmed = true** → per the verdict law the artifact is recorded
**accepted-pending-route** — FINAL at this round.

## What I did NOT check

- The non-cardalog siblings (.cabol/.pascard/.abas/.karda) and their LIMITATIONS sections —
  out of scope; their reviewers own them (their VERIFICATION.md rows were not audited either).
- SOURCE.md's "70/70 provenance_ok" wave-level statistic — not verifiable from this unit
  alone; I verified this unit's cardalog cell only (checks 1-2).
- Route behavior beyond the single `check` invocation the ask names (no `plan`/`compile`
  runs; no dune build or make was run, per the ask — the pre-existing
  `_build/install/default/bin/cardalog` binary reproduced the recorded gate exactly).
- The pinned stdlib's exact `entirely_before` endpoint inclusivity — genuinely not vendored
  (verified: no stdlib package under the pin; `backend/build/` holds only `package.json`);
  the translation does not depend on it (leg 2 is gapped either way and the reading is stated
  conservatively), matching LIMITATIONS cardalog uncertainty 1.
- Mechanical parse of post-line-100 syntax by the route — impossible by construction (the
  route stops at the module line); replaced by the authority/precedent inspection in class 2,
  as A6 intends.
- The campaign ledgers (review-log.jsonl, coverage.jsonl, units.jsonl, STATUS.md) are not
  present in the repo tree (find returned nothing); precedent acceptance was established
  instead from the w5-r1 review dossiers and the accepted siblings' bytes. The ledger record
  of THIS review is the controller's to make (A11/A12).

## Verdict restated

**ACCEPT — accepted-pending-route per A6 (a6_confirmed = true).** Both round-1 corrections
applied exactly; the six classes re-scored fresh all pass; the revision introduced no new
defect (comment-only .clog change plus the two companion lines). FINAL at this round per L-5.
