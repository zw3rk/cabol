# REVIEW — CU-063-zklogin-aiken x cardalog (W5 round 1)

- **Verdict: REVISE** (2 findings, exact corrections below; no honesty-of-evidence breach, so not REJECT)
- **a6_confirmed: true** (every locked-surface form the artifact uses is authority-sanctioned; the parse failure is reproduced and logged)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), date 2026-09-29. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist: `git cat-file -t` → `commit`, dated 2026-09-18).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes). Bias control: translator self-report never seen; SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as controller-assembled claims, none credited as proof.

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.clog`
(137 lines; sha256 verified below). Corpus source of record:
`repositories/eryxcoop/zklogin-aiken/315893c64eb7/backend/validators/zk_login.ak`
(126 lines; read in full; sha256 verified below).

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact → `29812a4f2fc49d2a6b0820c5907e114aaf7d58ca180109186bd4d766ea5849d9` — matches the ask and the header's `% source-sha256` companion claim (the header's own source-sha256 field is `78bc5f...`, see next).
2. `shasum -a 256` on the corpus source `zk_login.ak` → `78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9` — matches the ask, the corpus row, and the artifact header line 6.
3. Mechanical gate, exactly as the ask names it, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.clog`
   → exit **1**, stderr/stdout: `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.clog:100:32-100:32: invalid character '['`.
   This reproduces VERIFICATION.md (`## cardalog`, lines 39-42: exit 1, mechanical state `parse-rejected-route-prelock`, same diagnostic) byte-for-byte. Line 100 col 32 is the `[` of the `:- module(cu063_zklogin_aiken, [zk_login_spend/1]).` export list.
4. Baseline cross-check: `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `...family_vesting_claim.clog:1:33-1:33: invalid character '['` — the locked fixture itself fails today's route on the same character class (matches style-guide read-first item 1, HARNESS.md baseline). The artifact's rejection is therefore the documented pre-lock locked-surface rejection, not an unsanctioned construct.
5. Read in full: the artifact, `zk_login.ak`, `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, the style guide `sections/cardalog.md` (CLG-01..CLG-19), the locked exemplar `test/family/locked_fc01/family_vesting_claim.clog`, and the Phase 8 authority LD-D1..LD-D4 sections (`PHASE8-DESIGN-ACTIONS.html` lines 771-870).
6. Precedent reads: CU-117 (full), CU-084 (full), CU-089 (lines 56-115 + greps), CU-001 / CU-019 / CU-017 / CU-060 (targeted greps for lane/reviewer/directive conventions and the cited dispositions).
7. Corpus-tree verification of the header's cross-file citations: `types.ak` (ZkLoginRedeemer = max_epoch: Int + ephemeral_public_key: VerificationKey), `ephemeral_auth.ak` (`blake2b_224(eph_pk)` then `list.has(tx.extra_signatories, ...)`), `backend/aiken.lock` (`modulo-p/ak-381` v0.1), repo-root `LICENSE` (MIT), `backend/aiken.toml` (self-labels Apache-2.0), `backend/build/` contains only `package.json` (stdlib not vendored — confirms LIMITATIONS cardalog uncertainty 1).

## Six scored classes

### 1. Fidelity — PASS

Full trace of the source spend handler (`zk_login.ak:16-35`), whose acceptance is the
conjunction of exactly three legs (the `expect` at :32 forces leg 3; :34 returns legs 1+2):

| Source element | Artifact | Recorded? |
|---|---|---|
| Leg 1 `verify_ephemeral_signature` (:28 → ephemeral_auth.ak: blake2b_224(eph_pk) ∈ extra_signatories) | `tx_signer(TxInfo, _Signer)` (.clog:135) — reduced to signer existence | LIMITATIONS cardalog line 63: "reduced to signer existence — a recorded weakening that is acceptance-neutral here" — verified neutral: the body can never succeed (legs 2-3), so the weakening changes no acceptance outcome |
| Leg 2 `validity_range == entirely_before(max_epoch)` (:30) | clauseless carrier `validity_entirely_before_epoch/1` (.clog:109-111, called :136) | LIMITATIONS line 62 + header lines 48-55; the non-probe of `tx_validity_start/2` is sound: the source REQUIRES a NegativeInfinity lower bound, and `tx_validity_start/2` fails on infinite lower bounds (CU-089:80-83,95-96 record), so probing would reject exactly the contexts the leg admits — an inversion. Grounded correctly. |
| Leg 3 `zk_verify_or_fail` Groth16 (:32, :43-84; VK :48-63, nPublic 4, public inputs [eph_pk_high, eph_pk_low, zk_login_id, max_epoch], 16+16 split :22-26, empty-proofs `expect Some` :65) | clauseless carrier `groth16_proof_verifies/1` (.clog:112-114, called :137) | LIMITATIONS line 61 + header lines 42-47; no VK hex fabricated or carried (correct CU-084 constant discipline — the constants feed only the gapped leg) |
| `&&` conjunction, source order :28/:30/:32 | clause body conjunction in the same order (.clog:135-137) | — |
| Datum `_datum: Option<Data>` ignored (:17) | `_Datum` named ignore at the option position (.clog:133) | header lines 89-92 (correct CU-084 precedent form) |
| Redeemer payload (max_epoch, eph_pk, proofs) | `_Redeemer` ignore — no redeemer-payload read on the locked surface (CLG-15 table) | header lines 56-59; CU-019:43-44 precedent form |
| Validator parameter `zk_login_id` (:15) | no call site, no value fabricated; datum relocation impossible without fabricating a schema over the opaque source datum | header lines 79-87 + LIMITATIONS line 64; matches CU-019's no-call-site marker-policy disposition (CU-019 header :29-31) and CLG-19.3's no-fabrication rule |
| Purpose spending (spend handler :16) | `spending_script(_TxOutRef, _Datum)` head + `% purpose: spending` | CLG-03; no dual-purpose swap in this source |
| Test block :86-126, library imports | not translated (host-side harness / plumbing of gapped legs) | consistent with CU-089:100-101 identical treatment |

Net acceptance relation: the artifact accepts nothing (both carriers are clauseless → body
unsatisfiable), stated in LIMITATIONS line 65 and header lines 73-77 as "strictly STRONGER
than source". Verified true: empty acceptance set ⊊ the source's conditional acceptance set;
nothing the source rejects is accepted. The CLG-17-mandated net-relation sentence is present.
No policy-bearing literal, branch, or operator is silently dropped; no simplification beyond
the recorded rung-(b) gaps. Posture legality: legs 2-3 are exactly the CLG-17 rung-(b) case
(accepting would authorize unverified state transitions — post-expiry spends / unproven
zkLogin authorizations).

### 2. Surface legality — PASS

Form-by-form inventory against fixture + authority + style guide (required because the route
stops at line 100, so everything after it is verified by inspection only):

- `:- module(cu063_zklogin_aiken, [zk_login_spend/1]).` — fixture:1 form. The `[` rejection is the documented pre-lock baseline (check 3-4 above).
- `:- use_module(cardano_plutus_v3).` — fixture:2. No datum module — sanctioned by the CU-084 accepted precedent for an opaque/ignored source datum (CU-084:50-53), with the same disclosure here (header :89-92).
- `:- plutus(v3).` / `:- export_validator(zk_login_spend/1).` — fixture:5-6. No v3-pragma-plus-mint-forms composition issue (no mint forms present; spending-only).
- `:- traversal_bound(tx_signer/2, signatories_of(1)).` — fixture:7 verbatim; used (tx_signer called :135), satisfying LD-D2's used-bound requirement (CU-084:53-54 shows the mirror law: no enumeration → no bound).
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` (six lines, .clog:109-114) — exactly the LD-D3 authority's Prolog-shaped supplemental forms (authority pre-block at PHASE8 `ld-d3`: `:- predicate(...)`, `:- argument(..., tx_info, in)`, `:- determinism(...)`); `tx_info` type and `semidet` mode match the authority's own example. CLG-12 sanctions them.
- Head `zk_login_spend(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum)))` — script_context/3 + spending_script/2 = fixture:10-17; `_Redeemer`/`_TxOutRef` named ignores = fixture:13-14 / LD-D1; `_Datum` option-position ignore = CU-084:73-77 accepted precedent, LD-D1 ("none of these forms bypasses validation of its enclosing schema").
- Body: `tx_signer/2` (fixture:18 relation; CU-001:116 accepted `tx_signer(TxInfo, _Signer)` existence spelling) + two goal calls on locally declared relations (ordinary Prolog goals; CU-117:177 accepted carrier-call precedent).
- No invented syntax, no cross-language leakage, no `->`/`;`/`!`/negation/assert/dynamic/Mercury forms, comments all `%` (CLG-01), one module, one clause, final period.

### 3. Idiomaticity — PASS (no separate finding; F1 below is a wording defect, not an idiom choice)

Naming (`cu063_zklogin_aiken` module, `zk_login_spend/1` entry, policy-descriptive carrier
names) matches the CU-117 (`vesting_oracle_spend`) house pattern; directive order and
layout match the fixture; lane id `w5-cu-063-cardalog` and reviewer `queued (...)` match the
accepted wave convention (CU-060 same-day sibling: `w5-cu-060-cardalog`; CU-117:
`w1-cu-0117-cardalog`; CU-001: `w1-cu-0001-cardalog`). Reads like the FC-family/CU-117
idiom throughout.

### 4. Honesty — TWO FINDINGS (repairable; neither is fabricated evidence, so verdict is REVISE, not REJECT)

**F1 — the artifact header states a false, self-contradictory claim about its own head-match
semantics.** `.clog:121-122`: "A non-Spending purpose or a Nothing datum fails the head
match - ordinary clause failure, the source's rejection path (CLG-03)." False on both ends:

- The head spells `spending_script(_TxOutRef, _Datum)` (.clog:133) with `_Datum` a named
  ignore at the option position; the artifact's own header lines 90-92 say `_Datum` "matches
  both just(...) and nothing while its enclosing schema still checks the position". A
  variable unifies with `nothing`, so a Nothing datum does NOT fail this head (it is
  rejected later, in the unsatisfiable body). The two header statements contradict each
  other; 121-122 is the wrong one.
- It is also not "the source's rejection path": the source ignores the datum entirely
  (`_datum: Option<Data>`, zk_login.ak:17) — a Nothing datum does not reject in the source.

The sentence is a wrong transplant of CLG-03's fixture-specific text (true for a
`just(...)`-spelling head such as CU-117:163-169, whose header states it correctly at
CU-117:26-28, or the locked fixture itself) onto a `_Datum`-spelling head. Net acceptance is
unaffected (the artifact rejects everything either way), and LIMITATIONS.md does not repeat
the false claim — which is why this is an accuracy defect with an exact fix, not an
overstated-fidelity REJECT.

**Exact correction:** replace `.clog:121-123` ("... checked completely (LD-D1, CLG-05). A
non-Spending purpose or a Nothing datum fails the head match - ordinary clause failure, the
source's rejection path (CLG-03).") with the accurate mechanics, e.g.: "... checked
completely (LD-D1, CLG-05). A non-Spending purpose fails the head match; a Nothing datum
matches the `_Datum` ignore exactly as the source's ignored Option<Data> (zk_login.ak:17) —
rejection of every context comes from the unsatisfiable body, ordinary clause failure
(CLG-03, LD-D1)."

**F2 — missing the CLG-12-mandated LIMITATIONS entry for the LD-D3 supplemental directive
forms.** The artifact uses six LD-D3 directive lines (.clog:109-114). CLG-12: "No canonical
`.clog` uses the directive forms yet ... they are authority-sanctioned supplemental forms,
not fixture-attested; note that in `LIMITATIONS.md` when used." Every accepted
directive-using cardalog unit carries this note: CU-017 LIMITATIONS:40 ("the CLG-12
`predicate/argument/determinism` directive forms ... authority-sanctioned supplemental
forms, also not fixture-attested"), CU-019 LIMITATIONS:55, CU-089, CU-117 LIMITATIONS:41 —
and CU-117 additionally carries it in the artifact header (:110-112). CU-063's LIMITATIONS
cardalog section (lines 59-68) and header carry no such note — a deviation from a uniform
accepted precedent and from the style guide's explicit instruction, without recorded
justification.

**Exact correction:** add to the cardalog section of LIMITATIONS.md, matching the CU-019:55
/ CU-117:41 wording, e.g.: "LD-D3 directive declarations (`:- predicate/1`,
`:- argument/4`, `:- determinism/2`, artifact lines 109-114) for the two fail-closed
carriers: authority-sanctioned supplemental forms, not fixture-attested (CLG-12) —
pending-route with the whole artifact." (LIMITATIONS.md is controller-owned; the correction
routes through the controller/revise lane, not the original author lane, per rubric §4.)

Everything else audited in the companions checks out: SOURCE.md cardalog claims (artifact
path, purpose spending, provenance) verified; VERIFICATION.md cardalog gate reproduced
byte-for-byte (check 3); every header cross-citation into the pinned tree verified (check
7); the "acceptance-neutral", "accepts nothing", "stdlib not vendored" and
"tx_validity_start inversion" claims all verified true (checks 1-7).

### 5. License/provenance — PASS

Header block complete: unit-id, corpus-row CC-0063, repo, commit, path, source-sha256
(recomputed, matches), license MIT (matches repo-root LICENSE, read: "MIT License /
Copyright (c) 2025 Eryx"; row license governs), base-commit (exists in repo), date 2026-09-29,
lane `w5-cu-063-cardalog` (wave convention), reviewer `queued` — correct for a first review
round per the ask. SOURCE.md mirrors all fields. No GPL/AGPL concern (A8).
Non-blocking observation: `backend/aiken.toml` self-labels Apache-2.0 while the repo root
and the corpus row say MIT — the karda lane's LIMITATIONS records this discrepancy, the
cardalog record does not; both licenses are permissive and the row's MIT is what the header
carries, so this is a completeness note only (no correction required for ACCEPT after F1/F2).

### 6. Parse evidence — PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic; I reproduced it exactly (check 3), and
independently confirmed the rejection class equals the locked fixture's own (check 4).

## A6 determination

(a) Every locked-surface form used is authority-sanctioned — verified form-by-form
(class 2 above). (b) The parse failure is reproduced (exit 1, identical diagnostic) and
logged in VERIFICATION.md. → **a6_confirmed = true.** Per the verdict law, once F1/F2 are
corrected in a revise round, the artifact is recordable as accepted-pending-route.

## What I did NOT check

- The non-cardalog siblings (.cabol/.pascard/.abas/.karda) and their LIMITATIONS sections — out of scope for this review; their reviewers own them.
- SOURCE.md's "70/70 provenance_ok" wave-level statistic — not verifiable from this unit alone; I verified this unit's cardalog cell only (checks 1-2).
- Route behavior beyond the single `check` invocation the ask names (no `plan`/`compile` runs; no dune build or make was run, per the ask — the binary at `_build/install/default/bin/cardalog` was already present and current enough to reproduce the recorded gate exactly).
- The pinned stdlib's exact `entirely_before` endpoint inclusivity — genuinely not vendored in the pinned tree (verified: no `interval.ak` under the pin; `backend/build/` holds only `package.json`), so open-vs-closed at `max_epoch` is unverifiable from the corpus; the translation does not depend on it (leg 2 is gapped and the header states the reading conservatively), matching the LIMITATIONS disclosure.
- Mechanical verification of post-line-100 syntax by the route — impossible by construction (the route stops at the module line); replaced by the authority/precedent inspection in class 2, as A6 intends.

## Verdict restated

**REVISE** — two exact corrections (F1 header sentence fix; F2 LIMITATIONS CLG-12 note),
both routable to a fresh revise lane with this dossier attached. No fidelity break in the
code, no unsanctioned form, no fabricated or dishonest evidence — REJECT is not warranted,
and the artifact is otherwise faithful, legal, idiomatic, and honestly posted
(accepted-pending-route once corrected, per A6 with a6_confirmed = true).
