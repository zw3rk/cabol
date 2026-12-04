# REVIEW (W3 round 2 — FINAL) — CU-013-cardano-foundation-template-decentralize x cabol

**VERDICT: ACCEPT (accepted-pending-route)** — **a6_confirmed: true**; parse state
`parse-rejected-route-prelock` reproduced this session on the current bytes (exit 1, first
diagnostic `…cabol:165:36: Syntax error` / `Error: Unknown keyword '0'` at the LOCK-sanctioned
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line, artifact:165). Both round-1 findings (F-1 fidelity
disclosure, F-2 CBL-28 net-relation sentence) were applied exactly; the revision is comment- and
companion-only (verified by `git diff fca30f675..b91113cfa` — zero changes to WORKING-STORAGE,
LINKAGE, or PROCEDURE bytes), so it introduced no new surface or policy defects. All six rubric
classes pass. Three one-to-three-line citation slips in prose comments are recorded below as
non-blocking observations (pre-existing in the round-1 bytes, untouched by the revision; every
substantive claim they annotate is true and disclosed). Per the verdict law this is FINAL for the
artifact; per rubric §5 the coverage row is `accepted-pending-route`, not plain `accepted`.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.cabol`
- Artifact sha256: `077f4188826bfa933a7188c1dbd9a9050a73f0e6c2092c839f2a3e9b37b11e50`
  (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0013 (Cardano Foundation template — Decentralized identity (Aiken);
  category Identity / credential; license MIT — MIT re-verified this session against
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`, "MIT License /
  Copyright (c) 2025 Cardano Foundation")
- Source of record: `identity.ak` at pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, sha256
  `8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a` (re-computed this session;
  matches SOURCE.md:9 and the artifact banner:6); 202 lines, read in full
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. NOTE for the record: unlike
  at round 1, `git diff --name-only 2c2700dcc..HEAD -- src/cps/ src/parser/` now lists many files
  (transform.ml, transform_v3_helpers.ml, field_resolver.ml, …) — the tree moved after round 1.
  Probe-semantics claims below were therefore re-verified against the **base pin itself** via
  `git show 2c2700dcc:src/cps/…` (lines cited as base-pin lines), not against HEAD.
- Controller ledger cross-check (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
  cabol row records lane `w3-cu-0013-cabol`, sha256 `077f4188…`, `parse-rejected-route-prelock`,
  exit 1, `parse_diag` at `:165:36`, review "REVISE (W3 round 1)", state `revise-needed`,
  revision `w3-r1-revise (2026-09-28)` — consistent with this review's inputs. The row's older
  `diagnostic` field still carries the round-1 `:159:36` value (superseded by `parse_diag`);
  controller bookkeeping, not scored here.

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), after the
Kimi allowance was exhausted; date 2026-09-28; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 2 (campaign plan T-21/L-5, final
revise round). Reviewer is not the author lane (round 1 was reviewed by moonshot-kimi/k3); the
translator's and reviser's self-reports were never seen, requested, or reconstructed (bias
control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md claims were audited against
reality; none were credited as proof.

## 0. Round-1 corrections — verification on current bytes

Round-1 dossier: `reviews/w3-r1/CU-013-cardano-foundation-template-decentralize-cabol/REVIEW.md`
(sha256 `b7c4c54304017f48c037753601a6abea5cda64d7408afee179dc9f1341ad384b`). Its §7 demanded
two corrections; both verified applied exactly:

- **F-1 (class 1 / A2 — payment-credential-only keying disclosure): applied-exactly.**
  (a) LIMITATIONS.md:16 carries the bullet verbatim in the CU-011:30 / CU-016:14 register:
  "Continuing-output and value probes key on the payment credential only: the source's :57-58
  full-address equality additionally pins the staking credential, which these probes do not
  compare (CU-008 recorded gap) — weaker on that corner". (b) The same sentence is in the banner
  at artifact:71-75. (c) The banner net-relation now reads "exact on owner signature and census
  cardinalities (payment-credential-keyed)" (artifact:112-113), replacing round-1's overstated
  "exact on … both censuses". I additionally re-verified the correction's GROUND myself at the
  base pin: all four census/sum probe doc comments key on the payment credential only
  (`git show 2c2700dcc:src/cps/transform.ml` — count-tx-inputs-at-script "counting entries whose
  payment credential is a ScriptCredential matching the supplied hash" above base-pin :2762;
  count-tx-outputs-at-script "whose payment credential is a ScriptCredential matching
  [script-hash]" above :3045; sum-output-value-at-script above :3197; sum-input-value-at-script
  above :3381), and the base-pin helpers walker reads address field 0 only
  (`git show 2c2700dcc:src/cps/transform_v3_helpers.ml` — `access_field_at addr_flds 0 cred_d`
  at base-pin :1088, :1178, :1241). identity.ak:58 `output.address == address` is full-Address
  equality, so the disclosed corner is real.
- **F-2 (class 3 / CBL-28 — net-acceptance-relation sentence): applied-exactly.** LIMITATIONS.md:21
  now opens "Net acceptance relation (CBL-28): weaker than the source on the membership/length
  legs …, on native-token pinning, on the input-side inline requirement, and on
  staking-credential equality (the probes are payment-credential-keyed where the source's :57-58
  filter pins the full address); stronger … when several identity UTxOs are spent in one tx …,
  at the 28-byte owner typing, and at the unresolved WS-OWN-HASH placeholder (probes read 0,
  every arm rejects — fail-closed); exact on owner signature and census cardinalities
  (payment-credential-keyed), …". All four sibling sections carry their sentence (pascard
  LIMITATIONS:40, adabasic :55, karda :70, cardalog :90). The staking corner is folded into the
  weaker list exactly as correction 2 demanded, and the amended exact-list mirrors correction 1(c).

Revision scope audit: `git diff fca30f675..b91113cfa -- <unit dir>` shows exactly — artifact: the
5-line banner addition (71-75) and the net-relation rewording (109-121), both comment-only;
LIMITATIONS.md: the :16 bullet, the :21 net-relation sentence, an adabasic line-cite fix
(":96"→":95" — correct, identity.ak:95 is the AddDelegate value leg), and two blank lines;
VERIFICATION.md: the re-gated 165:36 diagnostic + "(re-gated post w3-r1-revise 2026-09-28)"
state annotations. No PROCEDURE/LINKAGE/WORKING-STORAGE byte changed, so round-1's clean class-2
enumeration cannot have regressed, and no policy leg changed.

## 1. Fidelity (blocking) — PASS

Re-traced afresh from the full source read (identity.ak line → artifact line):

| Source leg | Artifact | Status |
|---|---|---|
| :50 `find_input(inputs, spent_ref)` | `count-tx-inputs-at-script == 1` (287-291) | expressed; multi-identity-spend strengthening disclosed (banner 116-118; LIMITATIONS:17) |
| :54 `expect InlineDatum` (input side) | boundary decode only | recorded gap (banner 37-45; LIMITATIONS:12) |
| :55 `expect IdentityDatum{owner,delegates}` | `IDENTITY-DATUM USAGE DATA TAG 0 OPTIONAL` with `ID-OWNER`/`ID-DELEGATES` (197-199) | expressed; tag/arity caveat recorded (LIMITATIONS:13) |
| :57-58 filter outputs by spent input's **full address** | censuses/read/sum probes keyed on `WS-OWN-HASH` (296-319) | payment-credential-only keying NOW disclosed (banner 71-75; LIMITATIONS:16; net-relation :21) — F-1 resolved; spent-address→own-hash substitution disclosed (banner 65-70; LIMITATIONS:15) |
| :62 `length == 1` / :63 `head` | `== 1` output census + first-match read probes | expressed |
| :67-68 output inline-datum decode | `read-output-datum-field-bytes`/`-data` (307-310) | expressed; fail-closed verified at base pin (`transform_v3_helpers.ml` :4571/:4658/:4769 "no output found at expected script-hash", :4625/:4741 "matched output lacks inline datum") |
| :70 `key_signed(extra_signatories, owner)` | `VALIDATE SIGNATURE OF ID-OWNER … USING TX-INFO …` (221-222), before dispatch | expressed; mirrors source order (:70 precedes the `when`) |
| :78 `new_state.owner == new_owner` | `FUNCTION EQUALS-BYTES(WS-NEW-OWNER, TO-NEW-OWNER)` (236-240) | expressed |
| :79 `new_state.delegates == delegates` | `CALL "data-equals"` → `WS-EQ = 1` (228-235) | expressed; 1/0 return verified at base pin transform.ml:2970-2984 (`TIf (TVar eq_var, VInt 1, VInt 0)`) |
| :80, :95, :107 `input_value == output_value` | lovelace equality hoisted (314-321) | expressed lovelace-only; native-token corner recorded (LIMITATIONS:11); hoist disclosed as conjunct reorder (LIMITATIONS:18) |
| :89, :103 owner unchanged | `EQUALS-BYTES(WS-NEW-OWNER, ID-OWNER …)` (246-251, 268-273) | expressed |
| :90-91, :104-105 `has_delegate` membership | — | recorded gaps (LIMITATIONS:9); no list-membership spelling (CBL-25; grammar §6 catalogue has LENGTH-BYTES only — verified, grammar:209) |
| :92, :106 length ±1 | — | recorded gaps (LIMITATIONS:10); no list-length intrinsic (CBL-25) |
| :93 `delegate != owner` | `IF AD-DELEGATE IS EQUAL TO ID-OWNER … REJECT` (252-256) | expressed |
| :94 `valid_before(validity_range, expires)` | `VALIDATE TIME-RANGE … IS BEFORE AD-EXPIRES` (260-261) | expressed; strict `<` on the effective upper bound per CBL-27's pinned vodka mirror; precedents re-verified this session at exact lines CU-005:127-128, CU-012:271-272, CU-111:185-186 |
| :114-202 tests | — | not translated; recorded (LIMITATIONS:20); house form |
| purpose | spending; `TAG 1` SPENDING-INFO (189) per LD-C3, no `SCRIPT-PURPOSE.` (CBL-04) | preserved (A9) |

Redeemer ABI: Aiken declaration order → Constr 0/1/2; `WHEN CONSTR 0 (TO-NEW-OWNER)` /
`WHEN CONSTR 1 (AD-DELEGATE, AD-EXPIRES)` / `WHEN CONSTR 2 (RM-DELEGATE)` (224, 241, 262) bind
every field in source order (identity.ak:30-34); `WHEN OTHER` rejects (274-276) as the source's
total match does. Datum-opt fold: `datum_opt` occurs only at identity.ak:42 (grep this session) —
never read; the re-derivation via find_input + inline decode (:50-55) is the same on-chain value
the V3 SPENDING-INFO optional datum carries, and the fold is disclosed (banner 37-45;
LIMITATIONS:19). No silent simplification found; no purpose swap.

## 2. Surface legality (blocking) — PASS

Every form the artifact uses is authority-sanctioned (LOCK re-read this session; its sha256
`e04afa5e…` matches the style-guide pin):

- Tagged positional LINKAGE `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (165) — LOCK:10; the 16 TxInfo
  positional children (167-184) match LOCK:12-29 one-for-one (inputs, reference inputs, outputs,
  fee, mint, certificates, withdrawals, TIME-RANGE `USAGE POSIX-TIME-RANGE`, SIGNATORY
  `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`, redeemers, datums, transaction ID, votes,
  proposals, treasury amount, treasury donation); `02 REDEEMER USAGE DATA.` (187) — LOCK:31;
  `SPENDING-INFO USAGE DATA TAG 1` with `SPENDING-REF USAGE DATA TAG 0` / `TX-ID PIC X(32) USAGE
  BYTE-STRING` / `TX-INDEX USAGE INTEGER` (189-192) — LOCK:34-37; `IDENTITY-DATUM USAGE DATA
  TAG 0 OPTIONAL` (197) — LOCK:40.
- Opaque `USAGE DATA` datum child `ID-DELEGATES` (199) — CU-008:210 accepted precedent
  (`04 PLAYER-2 USAGE DATA.`), verified this session.
- `IF IDENTITY-DATUM IS NOT OMITTED … ACCEPT … ELSE REJECT BECAUSE "SPENDING DATUM IS
  REQUIRED"` (219, 278-280) — LOCK:47-54 shape, same reject literal as LOCK:54.
- `VALIDATE SIGNATURE OF ID-OWNER OF IDENTITY-DATUM USING TX-INFO OF SCRIPT-CONTEXT`
  (221-222) — LOCK:48-49 (CBL-12/CBL-17).
- `EVALUATE MATCHING REDEEMER … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` (223-277) —
  CBL-15; `EVALUATE MATCHING REDEEMER` attested in 54 campaign .cabol artifacts (grep this
  session); per-arm `01 WS-BIND-<ARM>` groups (155-161) match FC05 ref.cabol:44-55 exactly
  (verified this session, including the `VALUE 0` on the numeric bind).
- All seven CALL spellings present in the base-pin dispatch table (`git show
  2c2700dcc:src/cps/transform.ml` table: count-tx-inputs-at-script, sum-input-value-at-script,
  count-tx-outputs-at-script, sum-output-value-at-script, read-output-datum-field-bytes,
  read-output-datum-field-data, data-equals), each used with its guarded arity — count: (hash) +
  RETURNING; sum: (hash, policy, name) + RETURNING; read: (hash, integer literal, ) + RETURNING
  (the literal-index guard is in the base-pin impls I read); data-equals: (left, right) +
  RETURNING.
- `FUNCTION EQUALS-BYTES` (236, 246, 268) — grammar catalogue (`docs/CABOL - Formal Grammar
  Specification.md:210`) and transform_expr.ml (`EQUALS-BYTES` at HEAD :1150).
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE` (260-261) — CBL-18 verb + CBL-27
  valid_before strict mirror; precedents re-verified at CU-005:127-128, CU-012:271-272,
  CU-111:185-186.
- `PIC X(1) VALUE x""` lovelace selectors (139-140) — CU-040:157-158 accepted idiom (verified);
  lovelace selection mechanism verified at the base pin (`is_empty_literal_operand`,
  transform.ml:37-39; sum_input_value_at_script :3381-3415 selects the lovelace lookup on empty
  literal operands, and the general path compares policy/name data terms — for the x""-initialized
  variable operands that is the empty-bytestring key, i.e. the lovelace entry of the Value map).
- `WS-OWN-HASH PIC X(28) VALUE SPACES` disclosed placeholder (135) — CBL-30(3); CU-084:50
  verified this session, same #151 VALUE-width rationale in the banner (129-133).
- `05 WS-NEW-DELEGATES USAGE DATA.` scratch (151) — WS-level `USAGE DATA` attested at CU-016:193-195,
  CU-020:162, CU-024:169, CU-040:172, CU-050:250-251 (grep this session).
- No CBL-25 banned constructs (no PROGRAM-ID / FILE SECTION / TRANSACTION SECTION / REMARKS /
  COPY / GO TO / invented intrinsics); single self-contained file (CBL-24); no tabs (portable
  `LC_ALL=C grep -n "$(printf '\t')"` → no hits); fixed columns maintained (CBL-02); no
  `SCRIPT-PURPOSE.` on the tagged linkage (CBL-04/LD-C3 — ledger acceptance rule "One inline,
  tagged LINKAGE record with ordered positional fields" re-read this session from
  phase8-action-ledger.json). Minting teaching forms inapplicable (spending unit).
- Route behavior is not the legality test (rubric §5): the exit-1 rejection is the expected
  pre-lock behavior on LOCK-sanctioned forms, reproduced and logged (§6).

## 3. Idiomaticity (quality) — PASS

Four divisions in fixed order closed by `END CONTRACT CU-013-IDENTITY.` (CBL-01); verb-noun
paragraphs `VALIDATE-IDENTITY` / `CHECK-STATE-CELL` (CBL-20); `WS-` scratch prefix and exemplar
PIC conventions (CBL-21/CBL-22: X(28) key hashes, X(32) tx-id, S9(18) COMP-5 times/amounts);
column-7 `*` banners and `*>` tails (CBL-23), including the LOCK-style `*> census probe` tails;
numbered policy-step comments keyed to source lines (FC04 style, 204-217); distinct REJECT reason
literals per policy reason (CBL-07); ACCEPT last inside the OMITTED guard, LOCK shape. CBL-28's
mandatory net-relation sentence is now present in both the banner (107-121) and the cabol
LIMITATIONS section (:21). No non-idiomatic-but-legal construct remains uncited.

## 4. Honesty (blocking) — PASS (no REJECT grounds)

Companion claims audited against reality; all testable ones true:

- Provenance hashes (§header) verified; MIT verified against the corpus checkout LICENSE.
- LIMITATIONS cabol claims re-verified: no list-membership/length spelling (CBL-25; grammar §6 —
  only LENGTH-BYTES, grammar:209); lovelace-only value equality (base-pin lovelace-selection
  mechanics above); input-side inline/hashed inseparability and continuing-side inline assertion
  (base-pin fail-closed diagnostics above); `datum_opt`-never-read (grep → :42 only); delegates
  lazily forced only inside `has_delegate` (identity.ak:36-38 — the source never forces element
  shapes elsewhere); test block :114-202 confirmed as tests; probe keying payment-credential-only
  (§0 F-1 ground, re-verified at the base pin).
- Lane uncertainties accurate: CU-123 records the same X(28) fill caveat (CU-123
  LIMITATIONS:43 — verified this session, "did not verify … X(28) width behavior (exact fill vs
  truncate)"); CU-008/CU-123 attest the data-equals composition halves (CU-008:210 opaque USAGE
  DATA + data-equals legs in its LIMITATIONS; CU-123 read probes); IS BEFORE grounding verified
  (§1).
- VERIFICATION.md reproduced exactly this session (§6); the "(re-gated post w3-r1-revise
  2026-09-28)" diagnostic :165:36 matches the current bytes, and the coverage row's `parse_diag`
  agrees. (The ask's stated expected first diagnostic ":159:36" is the round-1 artifact's
  location; the revision added six comment lines above, moving the failing line 159→165 — the
  current VERIFICATION.md is the accurate one for the reviewed bytes.)
- Non-blocking observations (not honesty violations — every substantive claim they annotate is
  true and disclosed; recorded for the controller): three prose line-citation slips, all
  pre-existing in the round-1 bytes and untouched by the revision — banner:38 cites "identity.ak
  41" for the `datum_opt` parameter, which is declared at identity.ak:42; procedure comment :264
  cites "(101)" for RemoveDelegate's owner-unchanged leg, which is identity.ak:103; comment :266
  cites "(102)" for the RM-DELEGATE positional bind, whose declaration is identity.ak:100 (first
  consumed at :104). The surrounding citations (:100-108 span, :104-106 membership legs) are
  correct, so these are isolated typos, not a wrong map.

## 5. License/provenance (blocking) — PASS

Banner (1-12) carries every A1 field: unit-id, corpus-row CC-0013, source-repo, pinned commit,
source path, source sha256 (verified), license MIT (verified), purpose spending, base commit,
date 2026-09-27, lane `w3-cu-0013-cabol` (matches coverage.jsonl), `reviewer: queued` — correct
for an unaccepted artifact at this round (CBL-30(1); controller fills after ACCEPT). CONTRACT-ID /
AUTHOR / DATE-WRITTEN present (CBL-03). No GPL/AGPL source involved (A8).

## 6. Parse evidence (blocking) — PASS; a6_confirmed = true

VERIFICATION.md cabol entry: command `dune exec cabol -- parse <artifact>` (via
`_build/install/default/bin/cabol` snapshot), exit 1, state `parse-rejected-route-prelock`
(re-gated post w3-r1-revise 2026-09-28), diagnostic `…cabol:165:36: …` (truncated after the
location prefix; the load-bearing location is intact). Reproduced this session from
`/Users/angerman/Projects/zw3rk/cabol` with the exact command the ask names:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.cabol
examples/.../CU-013-cardano-foundation-template-decentralize.cabol:165:36: examples/.../CU-013-cardano-foundation-template-decentralize.cabol:165:36: Syntax error
 165 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
EXIT: 1
```

Exit 1 at 165:36 — the first locked-surface line, the same rejection shape LOCK itself produces
at 10:36 (`Error: Unknown keyword '0'`, style-guide A6 caveat verified 2026-09-22 at the base
pin). Per rubric §5: (a) every rejected/locked form is authority-sanctioned (§2 enumeration),
and (b) the failure is reproduced and logged → **a6_confirmed = true**; the coverage row is
`accepted-pending-route`.

## Findings

None blocking. Three non-blocking observations recorded in §4 (banner:38 "identity.ak 41" → :42;
artifact:264 "(101)" → :103; artifact:266 "(102)" → :100/:104) — comment-only line-citation
typos, pre-existing from round 1, no policy content affected; the controller may fold them into
any future touch of the unit but they do not gate acceptance.

## Checks run (this session)

- `shasum -a 256` on the artifact → `077f4188…1e50` (matches the ask's pin); on the corpus
  source → `8619fa85…1b8a` (matches SOURCE.md:9 / banner:6); on LOCK → `e04afa5e…e3c` (matches
  the style-guide pin); on SOURCE.md / LIMITATIONS.md / VERIFICATION.md / round-1 REVIEW.md
  (recorded in SHA256SUMS).
- `_build/install/default/bin/cabol parse <artifact>` from the repo root → exit 1, first
  diagnostic `…cabol:165:36:` + `Error: Unknown keyword '0'` (the exact command the ask names).
- `git diff fca30f675..b91113cfa -- <unit dir>` → full revision delta (comment/companion-only for
  the .cabol); `git status --porcelain -- <unit dir>` → clean (current bytes = committed b91113cfa).
- Base-pin reads via `git show 2c2700dcc:…`: transform.ml (probe doc comments above :2762/:3045/
  :3197/:3381; data_equals :2970-2984; is_empty_literal_operand :37-39; sum_input lovelace
  selection :3381-3415; dispatch-table spellings) and transform_v3_helpers.ml
  (`access_field_at addr_flds 0` at :1088/:1178/:1241; fail-closed diagnostics :4571/:4625/:4658/
  :4741/:4769). HEAD reads: transform_expr.ml EQUALS-BYTES :1150; grammar doc :209-210.
- `git diff --name-only 2c2700dcc..HEAD -- src/cps/ src/parser/` → many files (tree moved after
  round 1) — hence base-pin verification above.
- Precedent verification (file + line, this session): CU-008 .cabol:210 (opaque USAGE DATA
  datum child) and CU-008 LIMITATIONS:35,:38 (staking-credential gap register); CU-011
  LIMITATIONS:30; CU-016 LIMITATIONS:14; CU-005 .cabol:127-128, CU-012 .cabol:271-272,
  CU-111 .cabol:185-186 (IS BEFORE); CU-040 .cabol:157-158 (`PIC X(1) VALUE x""`); CU-084
  .cabol:50 (`PIC X(28) VALUE SPACES`); CU-123 LIMITATIONS:43 (X(28) fill caveat); FC05
  ref.cabol:40-60 (WS-BIND pattern); sibling net-relation sentences at LIMITATIONS:40/:55/:70/:90;
  `EVALUATE MATCHING REDEEMER` attestation count → 54 artifacts; WS-level `USAGE DATA` scratch
  precedents (CU-016:193-195, CU-020:162, CU-024:169, CU-040:172, CU-050:250-251).
- `grep -n datum_opt identity.ak` → line 42 only. Portable tab check on the artifact → no hits.
  Corpus LICENSE head → "MIT License / Copyright (c) 2025 Cardano Foundation".
- Read-only ledger cross-check: coverage.jsonl CU-013 cabol row (lane, sha256, parse_state,
  parse_diag :165:36, revision w3-r1-revise 2026-09-28). phase8-action-ledger.json LD-C3
  acceptance rule re-read.

## What I did NOT check

- I did not run `dune build`/`make` or recompile anything (ask law); the installed binary is the
  campaign snapshot and the reproduced diagnostic matches VERIFICATION.md and the LOCK failure
  shape, so route identity is not in doubt.
- I did not execute any corpus code or any compiled UPLC; fidelity is judged by trace, not
  execution.
- I did not re-derive the CPS semantics of the probes beyond the base-pin doc comments, walker
  code, and fail-closed diagnostics quoted above (e.g. bounded/unbounded lookup selection
  performance was not analyzed); the `x""`-initialized variables' byte-level padding into
  PIC X(1) was not re-derived from compiler source (credited as the accepted CU-040 idiom; the
  operand-level selection semantics were verified at the base pin).
- I did not review the sibling .pascard/.abas/.karda/.clog artifacts except where their
  LIMITATIONS sections served as convention cross-checks (CBL-28 sentences, disclosure register,
  CU-008/CU-011/CU-016 precedents); their round-2 reviews are separate asks.
- Because src/cps moved after round 1, my probe-semantics verification is against the base pin
  (as the artifact's own claims are pinned there), not against current HEAD behavior; current
  HEAD line numbers are cited only where I read HEAD files.
- I did not see, request, or reconstruct the translator's or reviser's self-reports (bias
  control, plan §9).
