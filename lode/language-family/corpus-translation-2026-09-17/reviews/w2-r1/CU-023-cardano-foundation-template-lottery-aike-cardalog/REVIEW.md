# Senior review (W2 round 1) — CU-023-cardano-foundation-template-lottery-aike × CardaLog

**VERDICT: ACCEPT** — **a6_confirmed: true**, **parse_clean_confirmed: false** (the route
exits 1 on the locked `module/2` export-list bracket; that rejection is A6 evidence, not a
defect). Coverage to record: **`accepted-pending-route`**.

All six rubric classes pass. Zero blocking findings. Two non-blocking observations
(companion-document placement, both substantively disclosed in the unit) are recorded in
§7 so the controller sees the judgment rather than an oversight.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.clog` — 236 lines (`awk 'END{print NR}'`), sha256 `4d7c8a397e7846cdb5f0814f226a790ca3f40979cf21e07a9d4c873e49b23db0` (my `shasum -a 256`, §6 check 1) = **the hash the ask names**. Committed at `908fdbacc` ("corpus-idiomatic: W2 authoring (T-19/T-12)…"); `git status --short -- <unit dir>` empty — working-tree bytes equal committed bytes.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/lottery/onchain/aiken/validators/lottery.ak` — 150 lines, **read in full**, sha256 `06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a` (my `shasum -a 256`, §6 check 1) = artifact:6 = SOURCE.md:9 = the expected sha256 the ask names.
- **Companions audited as claims, none credited as proof:** SOURCE.md (sha256 `9bac9faeace21b2fa1bd6745a8837b8d6774f22c09ce934619f0aac2e0bdd1e7`), LIMITATIONS.md (sha256 `aa07ceee6a3c65473d9d62f79f527fc836b6c3ba7da09dac0e356f9f6fe084a7`; cardalog section is :36-49), VERIFICATION.md (sha256 `7f3d4fb7c7c2e928cf6af1f038a6e5f1a6c21582ae062e0ccd688ce00330b601`; cardalog section :23-28). All read in full.
- **Style authorities read this session:** `sections/cardalog.md` (CLG-01…CLG-19, in full), the byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (20 lines, read in full), FC05 `dispatch.clog` and FC06 `dispatch.clog` (read in full), the Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (LD-D1/LD-D2/LD-D3/LD-D4 bodies extracted and read), `REVIEW-RUBRIC.md` (in full), `HARNESS.md` (baseline section read).

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**; review date **2026-09-26** (the ask's recorded review date is 2026-09-22; this review was executed 2026-09-26); review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (named in the ask; the artifact header:9 and SOURCE.md:11 agree). **W2 review round 1** (campaign plan T-21) — first review round for this artifact; reviewer is not the author lane.
- Repo HEAD at review time `908fdbacc72c54f25a4438a6d71754546eabaf98`, branch `integration/corpus-idiomatic-translation-20260917` (**not switched**; git used read-only).
- **Bias control:** the translator's self-report is not in the repo and was **not requested or reconstructed**. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims against the source file, the authorities, the accepted precedent artifacts, and my own command runs; none was credited as proof.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-023-cardano-foundation-template-lottery-aike-cardalog/`: `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger touched. No `src/`, `test/`, `examples/`, `Makefile`, or migration-dossier file modified. **The artifact and all three companions are unmodified by this review.** Corpus was read and hashed only, **never executed**. **No `dune build`, no `make`** — the parse route was run via the pre-built `_build/install/default/bin/cardalog`.

---

## 1. Fidelity (blocking) — PASS

Method: every policy-bearing element of `lottery.ak` was traced to an artifact clause or
to a header/LIMITATIONS disclosure. Source citations are `lottery.ak` lines in the pinned
corpus file; artifact citations are `.clog` lines.

| Source element | Trace |
|---|---|
| Imports ak:1-9 (list, crypto/blake2b_256, int, assets, transaction/find_input, cocktail key_signed / inputs_with_policy / only_minted_token / valid_after) | key_signed → `tx_signer/2` (CLG-06); valid_after → strict `From > …` (CLG-16); blake2b_256 equality, inputs_with_policy token filter, only_minted_token burn, int.from_utf8 decode — all recorded inexpressible (header:51-64, 79-83, 85-95; LIMITATIONS:36-38, 41, 43) |
| `LotteryDatum` 8 fields ak:18-32 | `lottery_datum/8` head patterns in source field order (player1, player2, commit1, commit2, n1, n2, end_reveal, delta) at :185-193, :204-212, :224-232; header:30-36. Field order and arity match ak:18-32 exactly. Empty-bytes sentinel semantics (ak:23-25) recorded inexpressible (header:33-36) |
| `LotteryRedeemer` ak:34-40 | five tag facts in declaration order, Constr 0–4 (:162-166); header:158-161. Declaration-order tag assumption disclosed (LIMITATIONS:49) — standard Aiken Data encoding |
| Validator params ak:42 (`policy_id`, `_game_index`) | Verified against the source: `policy_id` is used only at ak:53 (inputs_with_policy) and ak:100-104/114-118/137-141 (only_minted_token) — all gapped; `_game_index` never appears in the body. No-call-site gap recorded (header:97-101; LIMITATIONS:46); no fabricated `pkh/1` literal (CLG-19.3 DON'T honored) |
| TxInfo destructure ak:49-50 | signatories → `tx_signer/2`; validity_range → `tx_validity_start/2`; inputs/outputs/mint unexposed on the surface — recorded (header:38-49, 79-83) |
| `expect Some(own_input) = inputs_with_policy(inputs, policy_id) \|> find_input(oref)` ak:52-53 | own-input resolution by output reference = the head's `spending_script(_TxOutRef, …)`; the policy-token filter side is a recorded gap (header:38-44; LIMITATIONS:41) |
| `expect InlineDatum(datum)` ak:54 | head's `just(lottery_datum(…))`; Nothing/malformed datum fails the head match (CLG-03/CLG-04, LD-D1; header:43-44) |
| `script_utxo_consumed` ak:71-76 | output-shape test with no attested relation; recorded gap for all five legs (header:45-49; LIMITATIONS:42). Correctly characterized: reveals need it false, closing legs need it true (matches ak:67-70 comment and each leg's use) |
| Reveal1 ak:81-84 (`key_signed(p1) && n1=="" && r1!="" && blake2b_256(r1)==commit1 && !consumed`) | CLG-17(b) fail-closed: `reveal1_tag(0)` kept (:133-135, :162), **no clause selects it** (only `selected_timeout1/2`, `selected_settle` exist, :148-156, :168-178) — leg always rejects. Justification recorded: tag+signer subset would admit reveals without hash-preimage proof = unverified state transition (header:51-64; LIMITATIONS:36). Verified precedent: CU-021 `.clog:87-101` (`guess_tag` kept, no selecting clause), CU-007 `.clog:96-110` (`join_tag`) — same structure |
| Reveal2 ak:89-92 | identical posture, `reveal2_tag(1)` (:136-138, :163); ordering sentinel `n1 != ""` among the recorded inexpressibles |
| Timeout1 ak:96-105 | :185-198 — `selected_timeout1`, `tx_signer(TxInfo, Player2)`, `tx_validity_start(TxInfo, From)`, `From > EndReveal`. `valid_after(end_reveal)` STRICT per CLG-16 (vodka 0.1.23 pin verified at `aiken.toml:19-20`, §6 check 5; `tx_validity_start` yields the closed bound, LD-D1). Dropped: `n1==""` sentinel, `script_utxo_consumed`, burn — recorded (header:79-83; LIMITATIONS:37) |
| Timeout2 ak:110-119 | :204-217 — same shape, `tx_signer(TxInfo, Player1)`, `From > EndReveal + Delta` matching `valid_after(end_reveal + delta)` (ak:111). Infix `+` over the CLG-07 ground comparison: accepted precedent **CU-039 `.clog:178` `From > WaitTime + LockTime.` verified by my own grep**; recorded pending-route (LIMITATIONS:40) |
| Settle ak:124-143 | :224-236 — requires `tx_signer(TxInfo, Player1)` **and** `tx_signer(TxInfo, Player2)`. Disclosed fail-closed tightening of `key_signed(winner)` (ak:137): winner ∈ {player1, player2} (ak:130-135), so any both-signed spend is winner-signed — authorization preserved; loser must co-sign (header:85-95; LIMITATIONS:38). `both_revealed` (ak:125), `int.from_utf8` decodes (ak:127-128), `(v1+v2) mod 2` parity (ak:131), closure, burn — recorded inexpressible. CU-005 END-collapse precedent verified (CU-005 `.clog:91-108`: unconditional seller signature where the source gates it on a sentinel branch) |
| `else(_) { fail }` ak:147-149 | non-Spending purposes fail the `spending_script` head match — ordinary clause failure is the rejection path (LD-D1, CLG-03; header:26-28) |
| Companion mint script | `lottery_creator.ak` verified to exist as a **separate file** in `validators/` (§6 check 7); referenced in the source only at ak:12 comment. Out of this unit's source path; recorded (header:15-16; LIMITATIONS:49). Purpose not swapped: `% purpose: spending` matches the file's spend validator |

**No silent simplification found.** Every inexpressible policy element I identified
independently from the source read is recorded in the header comment, LIMITATIONS.md, or
both. Net acceptance relation honestly stated: overall "neither weaker nor stronger"
(header:103-109) with per-leg directions (reveals strictly narrower — happy path
unreachable; timeouts strictly wider; settle neither) in LIMITATIONS:36-38 and
header:104-108. The directions are correct: reveal legs accept nothing (narrower);
timeout legs accept signer+clock passes regardless of reveal state/closure/burn (wider);
settle is tighter on signatures, looser on both_revealed/closure/burn (neither).

## 2. Surface legality (blocking) — PASS

- **Skeleton (CLG-02):** :120-126 reproduce the locked fixture's directive order and shape exactly (fixture:1-7): `module/2` (lowercase snake unit identifier, cf. accepted CU-041's `cu041_…` module), `use_module(cardano_plutus_v3)`, `use_module(lottery_datum_v1)` (the `<contract>_datum_v1` convention — verified CU-041 imports `vesting_datum_v1`), `plutus(v3)`, `export_validator/1`, `traversal_bound(tx_signer/2, signatories_of(1))`. No invented directives (`import/include/uses/purpose` absent).
- **Entry (CLG-03, LD-D1):** `export_validator(lottery_spend/1)` (:125); purpose stated structurally via `spending_script(_TxOutRef, just(…))` in each clause head (:189-193, :208-212, :228-232) — fixture:14-15 shape.
- **Datum access (CLG-04/CLG-05):** deep head patterns only; no invented accessors (`field/3`, `nth0/3`, dot-notation absent). Named underscore ignores (`_Redeemer`, `_TxOutRef`, `_Player1`, `_Commit1`, …) each occur once per clause — no rebinding within a clause (LD-D1 honored).
- **Relations (CLG-06/CLG-07):** `tx_signer/2`, `tx_validity_start/2` imported, not re-declared; comparisons after grounding (`tx_validity_start(TxInfo, From)` before `From > …`, :197-198, :216-217).
- **Directives (LD-D3, CLG-12):** `:- predicate/argument/determinism` blocks (:133-156) use the authority-sanctioned Prolog-shaped forms — LD-D3 body extracted and read from the Phase 8 authority (§6 check 9); modes (`in` for tag tests, `out` for selectors) and `semidet` determinism match LD-D3's signer-test/enumerator guidance and the accepted CU-021 `.clog:91-99` shape. No Mercury `pred … is …` spelling.
- **Dispatch (CLG-08/CLG-09/CLG-15):** tag facts + `selected_*(Action) :- tx_redeemer_constr(Action), <tag>_tag(Action).` (:162-178) — the FC05 `dispatch.clog:17-21` / FC06 `dispatch.clog:18-22` idiom verbatim in locked spelling; pending-route status recorded (LIMITATIONS:45).
- **Infix `+` (:217):** accepted CU-039:178 precedent; recorded pending-route (LIMITATIONS:40).
- **Foreign/unsanctioned scan (§6 check 4):** no `->`, `;`, cut `!`, `findall`, `once`, `sha256_eq`, `pkh(`, `not(`, `\+`, `assert`, `retract` in non-comment text; all 118 comment lines are `%` comments (CLG-01). No embedded UPLC, no pseudo-imports, no cross-language spelling (A7).
- **Route behavior:** the rejection at 120:59 is the `module/2` export-list `[` — the same failure class as the locked fixture's own 1:33 rejection, which I reproduced (§6 check 3). Per the rubric §5 caveat this is evidence, not a defect; no form was weakened to satisfy the pre-lock route.

## 3. Idiomaticity (quality) — PASS

Reads like the canonical family: percent-comment provenance block then technical header
(CLG-01); fixture-order skeleton (CLG-02); one clause per case with tag-fact dispatch
(CLG-08); policy-descriptive snake_case names (`lottery_spend/1`, `selected_timeout1/1`,
`timeout1_tag/1`) and meaningful uppercase variables (`EndReveal`, `Delta`, `From`) (CLG-14);
traversal bound declared because the clauses test signatories, with the structural
`signatories_of(1)` form, not a numeric cap (CLG-13); fail-closed posture follows the
accepted CU-021/CU-007 pattern rather than inventing acceptance (CLG-17(b)); per-leg
header comments cite source lines for every mapping decision (e.g. :180-184, :200-203,
:219-223). Two companion-placement nits are observations, not findings — §7.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was re-derived:

- **Hashes:** artifact and source sha256 both match the ask's pinned values (§6 check 1); SOURCE.md:9 agrees.
- **Parse gate:** VERIFICATION.md:25-28 (command, exit 1, diagnostic) reproduced byte-identically (§6 check 2). The lane's "no compiler/parser was run by the lane" disclosure (LIMITATIONS:47, 49) is consistent with VERIFICATION.md being the controller-run W2 authoring gate (VERIFICATION.md:3, "date: 2026-09-26 (W2 authoring gate)").
- **vodka pin:** `aiken.toml:19-20` carries exactly `name = "sidan-lab/vodka"` / `version = "0.1.23"` (§6 check 5) — LIMITATIONS:39's cited lines are exact.
- **Precedents:** all verified against the artifacts themselves (§6 check 6): CU-039:178 infix `+`; CU-041:92-93 strict `From > LockUntil`; CU-021:87-101 `guess_tag` fail-closed; CU-007:96-110 `join_tag`; CU-005:91-108 unconditional-signature collapse; CU-041 `vesting_datum_v1` import convention. The header's "as accepted in CU-041, CU-021, CU-039" (:74-75) is consistent with the campaign state (git log `8954a2260`: all 170 W1 artifacts accepted).
- **HARNESS baseline:** HARNESS.md:74 records the locked fixture's own `check` rejection (2026-09-22); reproduced (§6 check 3) — header:117-118's claim is accurate.
- **Lane/date tokens:** `% lane: w2-cu-0023-cardalog` matches the wave-uniform W2 cardalog form (my grep: `w2-cu-0006/0007/0008/0011/0012/0018/0023/0024-…-cardalog`); `% date: 2026-09-24` is the wave-pinned ask value (12 W2 cardalog artifacts carry it; this unit's own adabasic lane disclosure at LIMITATIONS:19 states the date was ask-mandated) — the SOURCE.md "Translation date: 2026-09-26" divergence is disclosed, not concealed.
- **Net relation:** stated overall in the header (:103-109) and per leg in LIMITATIONS (:36-38); directions verified correct against the source read (§1). No false fail-closed claim (the pilot-t17 failure mode) — the header explicitly says timeouts are **wider**.
- **Reviewer field:** `queued` (:12) — correct for a first-round review per the ask's rule and CLG-19.1.

No overstated fidelity, no missing limitation I could identify, no fake verification data.

## 5. License/provenance (blocking) — PASS

- Header block (:1-12) carries every A1 field: unit-id, corpus-row CC-0023, source-repo, pinned commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source-path, source sha256, license MIT, purpose spending, base-commit `2c2700dcc…`, date, lane, reviewer `queued`.
- License verified independently: corpus repo `LICENSE` head reads "MIT License / Copyright (c) 2025 Cardano Foundation" (§6 check 8). Catalogue row CC-0023 confirmed (`catalogue/tables/contract_catalogue.jsonl:23`: "Cardano Foundation template — Lottery (Aiken)", use case "Lottery", purpose "Spending + minting" — the minting arm is the separate `lottery_creator.ak`, recorded as out-of-path, §1).
- SOURCE.md:3-12 carries the same row id, repo, pin, path, sha256, license, base commit; per-language artifact paths and purposes (:29-33 cardalog) match reality (all five artifacts exist in the unit directory).

## 6. Parse evidence (blocking) — PASS, a6_confirmed = true

Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`):

1. `shasum -a 256 <artifact> <corpus lottery.ak>` → artifact `4d7c8a397e7846cdb5f0814f226a790ca3f40979cf21e07a9d4c873e49b23db0` (= ask's pin), source `06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a` (= ask's expected, = artifact:6, = SOURCE.md:9).
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.clog` → **exit 1**, diagnostic `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.clog:120:59-120:59: invalid character '['` — **byte-identical to VERIFICATION.md:28 and the ask's expected first diagnostic**. Line 120 is `:- module(cu023_cardano_foundation_template_lottery_aike, [lottery_spend/1]).`; column 59 is the `[` of the export list.
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `…:1:33-1:33: invalid character '['` — the locked fixture itself fails today's pre-lock route, reproducing the HARNESS.md:74 baseline the artifact header:117-118 cites.
4. Foreign-form scan: `grep -nE '\->|\;|findall|once\(|sha256_eq|pkh\(|not\(|\\\+|assert|retract' <artifact>` (comment lines excluded) → zero hits.
5. `sed -n '15,25p' <corpus>/lottery/onchain/aiken/aiken.toml` → `[[dependencies]]` / `name = "sidan-lab/vodka"` (:19) / `version = "0.1.23"` (:20).
6. Precedent greps: CU-039 `.clog:178` `From > WaitTime + LockTime.`; CU-041 `.clog:92-93` `tx_validity_start(TxInfo, From), From > LockUntil.`; CU-021 `.clog:87-101` guess_tag fail-closed block; CU-007 `.clog:96-110` join_tag block; CU-005 `.clog:91-108` END collapse comment + clause; CU-041 `:- use_module(vesting_datum_v1).`.
7. `ls <corpus>/lottery/onchain/aiken/validators/` → `lottery_creator.ak`, `lottery.ak`, `tests` — mint companion is a separate file.
8. `head -3 <corpus repo>/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation"; catalogue row CC-0023 at `contract_catalogue.jsonl:23`.
9. Phase 8 authority LD-D1/LD-D2/LD-D3/LD-D4 bodies extracted from `PHASE8-DESIGN-ACTIONS.html` and read (bounded Horn subset, checked plan, Prolog-shaped directives, typed `pkh/1`).
10. Convention greps: W2 cardalog lane ids all `w2-cu-0NNN-cardalog`; W2 header dates `2026-09-24` wave-pinned.
11. `git log --oneline -1 -- <artifact>` → `908fdbacc`; `git status --short -- <unit dir>` → empty.

**A6 determination (rubric §5):** (a) every locked-surface form the artifact uses is
authority-sanctioned — fixture forms (skeleton, head pattern, imported relations,
traversal_bound), LD-D3 supplemental directives, and accepted-precedent pending-route
forms (FC05/FC06 tag dispatch, CU-039 infix `+`, CU-041 strict `>`); (b) the parse
failure is reproduced by me and logged in VERIFICATION.md:23-28. Both prongs hold →
**a6_confirmed = true**; the artifact is `accepted-pending-route`.

## 7. Non-blocking observations (not findings)

- **O1 (CLG-12 note placement):** CLG-12 asks that the authority-sanctioned
  `:- predicate/argument/determinism` forms be noted in LIMITATIONS.md when used. The
  CU-023 cardalog LIMITATIONS section does not carry that explicit note (the accepted
  CU-021 section does). The directives are, however, tagged `(CLG-08, LD-D3)` in the
  artifact header :128 and the whole artifact is declared accepted-pending-route
  (:111-118), so nothing is concealed. A one-line LIMITATIONS addition would close this;
  not worth a revise round on its own.
- **O2 (CLG-17 summary placement):** CLG-17 asks every LIMITATIONS language section to
  state the net acceptance relation. The cardalog section states it per leg with
  explicit direction markers (:36 "(net: narrower)", :37 "strictly wider", :38
  "tighter … wider …"); the single overall sentence ("neither weaker nor stronger than
  the source overall") lives in the artifact header :103-109 rather than as a summary
  line in the LIMITATIONS section. Substantively disclosed and auditable in both files;
  placement nit only.

## 8. What I did NOT check

- No `dune build` / `make` (forbidden by the ask); the parse route ran via the pre-built `_build/install/default/bin/cardalog`. If that executable were stale relative to the base commit I could not detect it without building — recorded as unchecked per the ask's own instruction.
- I did not read the campaign ledgers (`coverage.jsonl`, `review-log.jsonl`) to confirm each cited precedent's recorded acceptance row; I verified the precedent **forms** in the artifact files themselves and relied on git log `8954a2260`/`f691684c1` for the W1 acceptance state.
- The internal semantics of the unresolved schema modules (`cardano_plutus_v3`, `lottery_datum_v1`) cannot be checked at the base commit — this is exactly the A6 pending-route posture (plan §2.2, CLG-15).
- Corpus code was read and hashed only — never executed. The `lottery_creator.ak` mint policy body was not translated or reviewed (outside this unit's source path, by design).
- Off-chain drivers under `lottery/offchain/` were not consulted; the STRICT `valid_after` reading rests on CLG-16's pinned-helper ground plus the verified vodka 0.1.23 pin, which the ask's own CLG-16 register fixes per-helper.
