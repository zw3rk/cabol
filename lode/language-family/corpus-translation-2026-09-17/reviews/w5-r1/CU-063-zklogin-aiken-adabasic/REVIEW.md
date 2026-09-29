# REVIEW — CU-063-zklogin-aiken x adabasic (W5 r1)

- **Verdict: ACCEPT**
- **a6_confirmed: true** — every locked-surface form the artifact uses is authority-sanctioned, and the route's parse failure is reproduced and logged (class 6 below). Per the verdict law the artifact is recordable as accepted-pending-route (route rejects the locked surface at base).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-29. W5 review round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f — verified present this session: `git log --oneline -1 2c2700dcc…` → `2c2700dcc review(stage0): accept finite R4 exit correction`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.abas` (102 lines; sha256 verified below).
- **Source of record:** eryxcoop/zklogin-aiken @ 315893c64eb782634906992d47191489eb0f01c8, `backend/validators/zk_login.ak` — read in full this session (126 lines); support files `backend/validators/types.ak`, `backend/validators/ephemeral_auth.ak`, `backend/aiken.lock`, repo-root `LICENSE` also read as evidence.

---

## Per-class findings

### 1. Fidelity (blocking) — PASS, no findings

Every policy-bearing literal, branch, operator, and state transition of `zk_login.ak` is traced in the artifact banner or recorded as a gap in the controller-assembled LIMITATIONS.md; nothing is silently simplified; the spending purpose is preserved.

Leg-by-leg audit (source line → artifact record):

- Key split `take/drop(pubkey, 16)` + `to_int_big_endian` (zk_login.ak:22-26) → banner `.abas:26-28` and the expressibility denial `.abas:48-50` ("no byte-array take/drop or big-endian integer read").
- Ephemeral-signature leg (zk_login.ak:28) → banner `.abas:29-32`. I verified the banner's semantics claim against the source helper myself: `ephemeral_auth.ak:6-8` is exactly `blake2b_224(redeemer.ephemeral_public_key)` + `list.has(tx.extra_signatories, …)` — the banner's "blake2b_224(ephemeral_public_key) must appear in the transaction's extra signatories" is accurate.
- Epoch fence `validity_range == entirely_before(max_epoch)` (zk_login.ak:30; import at :3) → banner `.abas:33-37` and `.abas:52-58`. The banner's −∞-lower-bound analysis ("the class of transactions the source accepts is exactly the class the checked ValidityStart view rejects when evaluated, LD-A3; the CU-089 record") is grounded: LD-A3 as recorded in the style guide (ABA-14) and in the accepted CU-089 artifact (`CU-089…abas:45-48,70-72`) fixes that infinite lower bounds reject when `Ctx.ValidityStart` is evaluated, and `entirely_before` produces an unbounded-below interval, so every source-accepting transaction faults at that view. I checked the claim's nuance ("exactly"): the view's reject-on-evaluate class is the infinite-lower-bound class, which contains the source-accepting class; the sentence holds under its natural reading and cites its grounds — not an overstatement (it argues inexpressibility, i.e. under-claims capability).
- Groth16 leg (zk_login.ak:32, :43-84): non-empty proofs via `list.head` (:65) → banner `.abas:38-39` and gap `.abas:62-63` ("no list head or iteration, ABA-13"); flattened public inputs `[Single(eph_pk_high), Single(eph_pk_low), Single(zk_login_id), Single(max_epoch)]` (:32) → banner `.abas:40` with the same order — verified element-by-element; `flat_map` (:67-72) → banner `.abas:39-40`; hardcoded `SnarkVerificationKey` with `nPublic: 4` (:48-63) → banner `.abas:41-43` ("a hardcoded 4-public-input SnarkVerificationKey embedded as byte-array literals (:48-63)") and gap `.abas:59-63` (no sanctioned constant spelling, FAM-2/ABA-16 — so the vk bytes are correctly NOT embedded); `groth_verify` + `fail` (:75-77) → banner `.abas:41-44`.
- Conjunction `verifies_ephemeral_signature && max_epoch_is_valid` (zk_login.ak:34) → banner `.abas:44-46`, with the AND combination itself recorded as unattested (ABA-20 boolean row) — a gap I could have missed myself; correctly recorded.
- Validator parameter `zk_login_id: Int` (zk_login.ak:15) → banner `.abas:15-18,65-69`: recorded-not-relocated, with the ABA-24 rationale that datum relocation would move a script-hash-bound public input into transaction data. This matches the accepted CU-227 posture exactly (`CU-227…abas:53-60`).
- Ignored datum `_datum: Option<Data>` (zk_login.ak:17) → banner `.abas:70-73`: no USES stand-in schema, ABA-03 — matches the accepted CU-085 posture (`CU-085…abas:52-55`).
- Redeemer shape `ZK<ZkLoginRedeemer>` (zk_login.ak:10-13; `types.ak:3-6` read and verified: `max_epoch: Int, ephemeral_public_key: VerificationKey`, with `types.ak:1` importing VerificationKey from aiken/crypto exactly as the banner states) → banner `.abas:18-23` and gap `.abas:50-52` (record-typed redeemer access beyond bare `SELECT CASE REDEEMER` does not exist — correct, and the reason no `SELECT CASE` appears: the redeemer is a struct with no variants).
- Package provenance detail: banner `.abas:22-23` "the modulo-p/ak-381 v0.1 package (backend/aiken.lock; zk_login.ak:2)" — verified: `aiken.lock:10-11` = `name = "modulo-p/ak-381"`, `version = "v0.1"`; `zk_login.ak:2` = `use ak_381/groth16.{…}`.
- 32-byte key claim: banner `.abas:20-21` cites zk_login.ak:100 — verified: line 100 is a 64-hex-char (32-byte) literal; the LIMITATIONS adabasic uncertainty 2 correctly declines to claim an algorithm for the generic VerificationKey import.
- Net acceptance relation (ABA-22 requirement): banner `.abas:80-88` states the artifact accepts nothing, is strictly stronger, and must not be deployed in the source's place — true of the bytes: the validator body (`.abas:93-100`) is one commented `REJECT`, no `ACCEPT` path exists.
- The Aiken test block (zk_login.ak:86-126) is host-side harness, not on-chain policy; the artifact uses it only as evidence (the :100 fixture cite). No prior accepted adabasic artifact records untranslated test blocks (grep over accepted `.abas` units found none; e.g. CU-061, also Aiken-derived, records none) — consistent convention, no gap.

### 2. Surface legality (blocking) — PASS, no findings

The artifact's entire form inventory: apostrophe comments, `CONTRACT FamilyZkLogin`, `TARGET PlutusV3`, `VALIDATOR ZkLogin` + indented `SPENDING CONTEXT Ctx`, one quoted `REJECT`, `END VALIDATOR`, `END CONTRACT` (`.abas:1-101`). Each is sanctioned:

- Locked fixture (`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified this session = `964b9604…` matching the style-guide pin): `CONTRACT`/`TARGET PlutusV3`/`VALIDATOR`+`SPENDING CONTEXT Ctx`/`'` comment/`END VALIDATOR`/`END CONTRACT` at fixture lines 1-2, 5-6, 9, 14-15 — ABA-01/02/03/04.
- `REJECT "…"` with quoted message — ABA-06, corroborated by FC05 `port.abas:25` (`REJECT "unknown vault action"`).
- No pre-lock or sibling-language forms: I read `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas` in full and none of its DON'T forms (`TARGET Cardano.PlutusV3`, `TYPE … AS CONSTR/RECORD`, `MATCH/WHEN`, `TRANSACTION_*` builtins, `WITH` nesting) appear in the artifact. No `_` continuations, no minting-shell/v3-pragma composition question arises (spending artifact, no FC04 forms, no pragma).

Route behavior correctly treated as evidence, not defect: the parse rejection at `.abas:91:1` fires on `TARGET PlutusV3` — the locked spelling itself (ABA-03 DO; the pre-lock route demands a dotted name) — which is the expected pre-lock rejection of a locked-surface artifact (A6, style guide "Parse route" section).

### 3. Idiomaticity (quality) — PASS, no findings

- Posture and shape match the accepted reject-all banner convention beat-for-beat: CU-085 (`CU-085…abas:71-83`), CU-089 (`:74-89`), CU-227 (`:13-69`) — long provenance-plus-policy banner, no USES, single commented `REJECT`, `… cannot be verified on this surface` message pattern identical to CU-085:81 and CU-227:67.
- Single REJECT with no per-leg ladder is justified, not lazy: there are no branch points (no redeemer variants — banner `.abas:50-52`), the exact reasoning CU-089 recorded and was accepted with (`CU-089…abas:59-61`).
- Naming per ABA-17: `FamilyZkLogin` PascalCase contract, one PascalCase validator name `ZkLogin`, short `Ctx`.
- Header keys are the lowercase dotted campaign convention (`unit-id:` … `reviewer:`), uniform from the pilot (CU-017:1-12) through W4 (CU-085:1-12) — consistent campaign convention, as the ask requires; the ABA-02 template's capitalization is metadata convention, not language syntax (style guide says so explicitly).
- Lane id `w5-cu-0063-adabasic` matches the unit-based convention of accepted CU-085 (`w4-cu-0085-adabasic`).

### 4. Honesty (blocking) — PASS, no findings

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md and in the artifact banner was audited; none failed, none is fabricated:

- Source sha256 `78bc5fb1…` — re-verified by my own `shasum -a 256` run; artifact sha256 `579fd3aa…` matches the ask's expected value.
- Every zk_login.ak line citation in the banner checked against the file read in full (list in class 1); the cross-file citations (types.ak:1,3-6; ephemeral_auth.ak:6-8; aiken.lock:10-11; zk_login.ak:100) all verified by direct reads/greps.
- LIMITATIONS adabasic uncertainty 1 (stdlib `interval.ak` not locally readable, reading taken from helper name + standard semantics, inexpressibility endpoint-independent) — verified honest: `find …/eryxcoop -name "interval.ak"` returns nothing (not vendored in the pinned checkout).
- VERIFICATION.md adabasic block (exit 1, mechanical state parse-rejected-route-prelock, diagnostic at :91:1) — reproduced verbatim by my own run (class 6).
- LIMITATIONS' "Whole policy is fail-closed reject-all: no expressible subset exists for any leg" — checked against the ABA-20 unsanctioned-constructs table: byte ops (no row at all), crypto predicates (pre-lock only), full validity interval (named-but-unspelled), redeemer access beyond bare selection (unattested), boolean AND (unattested), constants (FAM-2 open) — all four legs are genuinely inexpressible; the claim holds.
- The lane's disclosure that it wrote only the `.abas` (unit-level files controller-side) is consistent with what the ask told me about the controller-assembled companions; nothing in the companions is credited as proof of the artifact's content — the artifact's own bytes carry the record.

### 5. License/provenance (blocking) — PASS, no findings

Header (`.abas:1-12`) carries all A1 fields with correct values: unit-id, corpus-row CC-0063, repo, pin, path, source-sha256 (verified), license MIT (verified: repo-root LICENSE read — "MIT License, Copyright (c) 2025 Eryx"), purpose spending, base-commit (verified present in git), date 2026-09-29, lane, `reviewer: queued` — correct for a round-1 artifact per ABA-24(1) and the ask's rule (queued-plus-reviewer-id only after an earlier round).

Non-blocking observation (no correction required): `backend/aiken.toml:5` self-labels `license = "Apache-2.0"` while the row and root LICENSE say MIT — the karda sibling record notes this discrepancy and the adabasic record does not. The row's MIT governs (and was independently confirmed from the root LICENSE); both are permissive, so no A8 hygiene issue arises. Recorded here so the controller can reconcile the unit's records if it wants uniformity.

### 6. Parse evidence (blocking) — PASS, no findings; A6 confirmed

VERIFICATION.md records for adabasic: command, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line. I reproduced the gate myself, using the exact command the ask names, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.abas:91:1: [ABAS-E2101] TARGET requires a dotted target name
→ exit=1
```

Binary present (symlink to `src/adabasic/adabasic_main.exe`, resolved and ran; no build needed or attempted). The diagnostic matches VERIFICATION.md's recorded line character-for-character; line 91 of the artifact is `TARGET PlutusV3` — the locked-surface spelling the pre-lock route rejects, i.e. the A6 evidence, not a defect.

A6 determination: (a) every locked-surface form used is sanctioned (class 2 inventory); (b) the parse failure is reproduced above and logged in VERIFICATION.md → **a6_confirmed = true**.

---

## Checks run (exact commands, this session)

1. `shasum -a 256 <artifact> <corpus zk_login.ak>` — both match expected values (579fd3aa… / 78bc5fb1…).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` — `964b9604…` matches the style-guide pin.
3. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.abas` (cwd `/Users/angerman/Projects/zw3rk/cabol`) — exit 1, diagnostic as above.
4. Read in full: the artifact; `zk_login.ak` (126 lines); `types.ak`; `ephemeral_auth.ak`; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md; `sections/adabasic.md`; the locked fixture; `FC05-vault-claim-cancel/adabasic/port.abas`; precedent artifacts CU-017, CU-085, CU-089, CU-227 (`.abas`).
5. `grep -n -A2 'name = "modulo-p/ak-381"' backend/aiken.lock` — v0.1 pin at :10-11; `grep -n "license" backend/aiken.toml` — Apache-2.0 at :5.
6. `find <corpus>/repositories/eryxcoop -name "interval.ak"` — no hits (stdlib not vendored).
7. Repo-root `LICENSE` read — MIT.
8. `git log --oneline -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — present (`2c2700dcc review(stage0): accept finite R4 exit correction`); `git rev-parse --verify HEAD` — 93b711127 (no branch switch, read-only).
9. `grep -rn "test" --include="*.abas" examples/corpus-idiomatic/cardano-2026-08-29/` (plus targeted greps over CU-061/CU-007/CU-051/CU-086/CU-087/CU-060) — no accepted adabasic artifact records an untranslated test block; convention confirmed.

## What I did NOT check

- The other four languages' gates in VERIFICATION.md (cabol/pascard/karda/cardalog commands and diagnostics) — out of scope for this per-artifact review; not reproduced.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — not read, per the hard laws; the "accepted" status of cited precedent artifacts is taken from the ask's own statement, not from any ledger.
- The W5 selection rationale (waves/W5-selection.md) — not read; unit selection is controller territory.
- `entirely_before` endpoint semantics beyond the pinned checkout — impossible from the corpus (stdlib not vendored, confirmed by find); the artifact's inexpressibility record does not depend on it, as its own LIMITATIONS states.
- Groth16/ak-381 library internals — off-chain library behavior with no bearing on locked-surface expressibility.
- No corpus code was executed; no dune build or make was run; no file outside this dossier was written.
