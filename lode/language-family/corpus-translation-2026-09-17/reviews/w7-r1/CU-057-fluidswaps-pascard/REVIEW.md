# W7 r1 senior review — CU-057-fluidswaps x pascard

**Verdict: ACCEPT** (a6_confirmed: true; parsed-clean, route accepts)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth-substitution
  direction (CLAUDE.md); date 2026-09-30 recorded per the campaign ask, review executed
  2026-10-02. W7 review round 1 (campaign plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.pascard`
  (114 lines), sha256 `9f00d7337e4513b8c26147597e4fbd7f4708ac4c884ebb2529728c8c9afec539`
  — re-hashed this session, matches the ask and coverage.jsonl row 657.
- Corpus source of record: `validators/swap.ak` at
  `https://github.com/FluidTokens/ft-cardano-fluidswaps-sc` pin
  `cf50edf86ffce037a2337ea834bc7d11a7079b56`, local file
  `…/repositories/FluidTokens/ft-cardano-fluidswaps-sc/cf50edf86ffc/validators/swap.ak`,
  sha256 `3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02` — re-hashed
  this session by me, matches the expected digest; read in full (131 lines).
- Bias control: the translator self-report was not in the repo and was not requested or
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited claim-by-claim
  against reality; no companion claim was credited as proof.

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Full source-to-artifact trace, every policy-bearing element accounted for:

| Source element (swap.ak) | Artifact | Record |
|---|---|---|
| `spend(...)` entry + `else(_) { fail }` (swap.ak:19-54) | `purpose spending` (artifact:95) + header `purpose: spending` (artifact:9) | header:17-19; LIMITATIONS pascard bullet on PAS-15(13) |
| Claim(0): `expect sha2_256(preimage) == hashed_password` (swap.ak:29) | `require Context.Redeemer.Sha256(hashedPassword);` (artifact:105) — FC06 idiom, operand = expected digest | LIMITATIONS pascard bullets 1, 5, 12 |
| Claim(0): `or { validate_signature_key(btc), validate_signature_key(eth) }` (swap.ak:30-41, fn at 99-101) | dropped, not substituted | LIMITATIONS pascard bullets 1-4, with exact source cites |
| BTC framing `get_hash_from_bytearray_btc` (swap.ak:65-81) | inexpressible — gap | LIMITATIONS bullet 2; I verified each cited element in the source: `bytearray.from_int_big_endian(size, 1)` 1-byte BE length (swap.ak:73), `#"18"` prefix (swap.ak:76), `magic_btc` (lib/constants.ak = `@"Bitcoin Signed Message:\n"`), double sha2_256 (swap.ak:80) |
| ETH framing `get_hash_from_bytearray_eth` (swap.ak:83-97) | inexpressible — gap | LIMITATIONS bullet 3; verified: `to_string(length)` ASCII-decimal prefix (swap.ak:86), `#"19"` (swap.ak:92), `magic_eth` (constants.ak), `keccak_256` (swap.ak:96) |
| Cancel(1): `validate_swap_expired` `Finite(begin) -> begin > deadline`, `_ -> False` (swap.ak:57-63) | `require Context.Validity.StartsAfter(Datum.deadline);` (artifact:109) | one-tick divergence recorded (LIMITATIONS bullet 11; header:82-87) — verified against the Phase 8 authority, which states the effective-bound view exactly as quoted: "A closed lower bound `t` yields `t`; an open lower bound yields `t + 1` millisecond. Infinite or malformed lower bounds reject when that checked view is evaluated" (PHASE8-DESIGN-ACTIONS.html:234-237). Closed arm `t > deadline` and non-finite reject match the source exactly; open finite `b == deadline` accepts here / rejects in source — recorded honestly |
| Cancel(1): `list.has(self.extra_signatories, owner_ada_pubkey_hash)` (swap.ak:47) | `require Context.Tx.SignedBy(Datum.owner);` (artifact:110) | header:50-53 (FC05 idiom, key-hash membership in tx signatories — same semantics), source order preserved (expiry then signer) |
| `Claim -> True`, `Cancel -> last expr` | bare `accept` per branch (artifact:106, 111) | — |
| Redeemer ABI `SwapRedeemer { Claim { preimage, signature } Cancel }` | `type SwapAction = (Claim, Cancel);` (artifact:101), case branches in same order | PAS-18 satisfied — I read `lib/redeemer.ak` from the pinned snapshot myself: `pub type SwapRedeemer { Claim { preimage: ByteArray, signature: ByteArray } Cancel }`, Claim is constructor 0 |
| Parameter `hashed_password` | 56-zero typed-const placeholder (artifact:96) — exactly 56 hex zeros (counted), character-identical to CU-019:40 and CU-021:58 | header:60-66; LIMITATIONS bullet 5. Fail-closed-as-instantiated claim is sound: sha256 digests are 32 bytes, the placeholder is 28 zero bytes, no digest can equal it, so Claim accepts the empty set — a strict subset of the source's claim transactions, exactly as the header Posture paragraph states |
| Parameter `owner_ada_pubkey_hash` | datum field `owner` | LIMITATIONS bullet 8 (PAS-21(3) relocation, disclosed trust-model change) |
| Parameter `deadline` | datum field `deadline` | LIMITATIONS bullet 8 |
| Parameter `_owner_external_chain_pubkey` (unused, swap.ak:15) | dropped, nothing fabricated | LIMITATIONS bullet 7 (A7) — verified: the source never reads it |
| Parameter `external_user_chain_pubkey` | not instantiated | LIMITATIONS bullet 6 — CU-060 device verified real: CU-060-pyth-crosschain-cardano-components.pascard:78-81 records the same "neither instantiates the parameter nor fabricates … a typed placeholder const would type a PolicyId as a key hash and feed nothing" wording, an accepted-wave artifact |
| `_datum: Option<Data>` unused (swap.ak:20) | SwapDatum record carrier role | LIMITATIONS bullet 9 — identical wording device to the r1-ACCEPTed CU-021 twin (CU-021.pascard:33-34) |
| Test scaffolding `const preimage/signature/hashed_password/external_user_chain_pubkey` + `test validation()` (swap.ak:103-130) | omitted, and NOT used as instantiation values | LIMITATIONS bullet 13 — verified: the artifact's only literal is the 56-zero placeholder, no source fixture value was copied in |

No silent simplification found: every dropped or altered element has a LIMITATIONS entry,
and every LIMITATIONS entry I could test audits true against the source. Purpose never
swapped (single-purpose spend validator, rendered spending).

### 2. Surface legality (blocking) — PASS

Form-by-form against the two sanctioned registers (locked fixture
`test/family/locked_fc01/family_vesting_claim.pascard` + the 12 FC00–FC07 examples):

- Shell = PAS-17(2) "params-before-purpose, no era clause", clause order exact:
  `program Fluidswaps;` / `params Context` / `purpose spending` / `const` / two `type`
  declarations / `begin … end.` (artifact:93-102) — character-shape identical to the
  r1-ACCEPTed CU-021 twin (CU-021.pascard:55-64) and within PAS-17(2)'s pinned DO set
  (CU-019/CU-029/CU-041/CU-112).
- `type SwapDatum record deadline: Integer; owner: PaymentKeyHash; end;` — PAS-04/FC01
  form (FC01-vesting claim.pascard:3-6); field types are exactly the two evidenced types.
- `type SwapAction = (Claim, Cancel);` — FC06:14 / FC05:13 enum form.
- `case Context.Redeemer of` with bare labels, `begin…end` branches, exhaustive over the
  declared enum, no default branch — PAS-06; punctuation exact per FC05
  (vault.pascard:15-26): non-final branch `end;` (artifact:107), final branch bare `end`
  (artifact:112), case bare `end` (artifact:113), program `end.` (artifact:114).
- `require Context.Redeemer.Sha256(hashedPassword);` — PAS-13/FC06:18; const operand has
  the direct CU-021 precedent (CU-021.pascard:67 `require Context.Redeemer.Sha256(secret);`).
- `require Context.Validity.StartsAfter(Datum.deadline);` — FC06:23 exact.
- `require Context.Tx.SignedBy(Datum.owner);` — FC01:8 / FC05 idiom, implicit-datum route
  register access (PAS-05 route register).
- Bare final `accept`, no semicolon (artifact:106, 111) — PAS-07.
- Grep of the code body (artifact:93-114) for forbidden forms (`reject`, `if/then/else`,
  loops, `plutus`, `uses`, `var … as`, Option/Some/None, PosixTime, sha3/blake, infix
  `and`/`or`, module scaffolding): zero hits — every grep hit in the file sits inside the
  header comment prose where those forms are being *disclosed as gaps*. No cross-language
  leakage, no invented syntax, no Aiken/PlutusTx entry points.

Route behavior correctly not treated as the legality test: this artifact is route-register
shell 2 and parses clean on today's route, which is the expected outcome for this shell
(style-guide parse-gate note: "Route-register artifacts … are expected to parse").

### 3. Idiomaticity (quality) — PASS

The artifact is the CU-021 twin shape adapted to this source: same shell, same const-then-
type declaration order, same datum field order convention (time field then owner field),
same single-predicate claim branch, same StartsAfter+SignedBy refund branch, same 2-space
case indentation. Program name `Fluidswaps` derives from the unit slug in PascalCase
(PAS-14). `const hashedPassword` lowerCamelCase has accepted campaign precedent
(CU-171:156 `firstWindowOpens`, CU-172:170 `adaAmount`, CU-174:148, CU-175:190, CU-176:175
— all accepted-wave artifacts; CU-171 pascard is W6-r1 ACCEPT per review-log.jsonl).
Naming `SwapDatum`/`SwapAction` follows the FC05/FC06 `XDatum`/`XAction` convention. No
non-idiomatic-but-legal constructs found; no rewrite suggestions required.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md (pascard section), VERIFICATION.md, and
the artifact header was audited; none is overstated and none is false:

- Provenance: re-hashed both files myself (see checks); digests match all records.
- Header claims audited true: swap.ak line cites (:15, :20, :26-44, :29, :30-41, :47,
  :52-54, :57-63, :65-81, :83-97, :99-101, :103-130) all verified against the source read;
  redeemer.ak constructor order verified; constants.ak magic values verified; the Phase 8
  effective-bound semantics quote verified; CU-019/CU-021/CU-060 device citations verified
  as real accepted precedents with the claimed content.
- The Posture paragraph (header:77-87) states the net acceptance relation precisely and
  correctly: Claim weaker in predicate content but accepting the strict subset (empty set)
  as instantiated; Cancel neither weaker nor stronger (weaker on the open-at-deadline tick,
  stronger on datum-decode via the disclosed carrier-role relocation), with both halves
  recorded in LIMITATIONS (bullets 8, 9, 11).
- The lane's uncertainty disclosures (LIMITATIONS pascard:39 — Sha256 payload-binding
  presumption, placeholder fail-closed claim deferred to senior review, parse gate not run
  by the lane) are candid; my review confirms the deferred claims.
- Parse evidence: not fabricated — reproduced by me exactly (below).
- License: recorded `unknown` verbatim as units.jsonl row 163 carries it (`"license":
  "unknown"`); SOURCE.md discloses the empty corpus record + 2026-09-30 user promotion;
  no license invented, upgraded, or omitted (W7 law: judge the disclosure — it is correct).

### 5. License / provenance (blocking) — PASS

Header carries all 12 A1 fields at the file top in canonical order (unit-id, corpus-row,
source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit,
date, lane, reviewer) — every value verified against units.jsonl row 163 and coverage.jsonl
row 657 (unit_id CU-057-fluidswaps, contract CC-0057, repo/pin/path/sha256 identical,
license unknown, base pin 2c2700dd…, date 2026-09-30, lane `w7-cu-0057-pascard` matching
the coverage row per PAS-21(2)). `reviewer: queued` is correct for a first-round artifact
(W7 r1; queued-plus-reviewer-id is only for artifacts already through an earlier round).
Subject selection: the repo is multi-validator (validators/: swap/global/signatures/hashes
— listed by me); units.jsonl records "main source pinned at selection: validators/swap.ak"
under the user's license ruling, and the header discloses the pinned path in both the key
block and the prose (header:6, 15-16). Adequately disclosed.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard section) records exit 0, parsed-clean, first diagnostic
`name: Fluidswaps`. Reproduced by me this session, exact command from the ask:

```
_build/install/default/bin/pascard parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.pascard
→ name: Fluidswaps
  params: [Context]
  body: [case]
  EXIT: 0
```

Matches VERIFICATION.md and coverage row 657 (parse_exit 0, parse_state parsed-clean,
diagnostic `name: Fluidswaps`, gate_verdict OK). No failure went unlogged.

**A6 determination:** every form in the artifact is authority-sanctioned (class-2 audit
above) and there is no parse failure to reproduce — the route accepts this route-register
artifact, and the accepting run is reproduced and logged here. a6_confirmed = true.

## Controller gate-fix audit (disclosed comment-position header fix)

Audited the FINAL bytes independently per the ask:

- Comment structure: exactly one `(**` (artifact:1) and one `*)` (artifact:90) in the file
  (counted by grep); the 12-key block sits at lines 2-13 in canonical order, prose follows,
  terminator at prose end. Layout now matches the W7 sibling convention (CU-043
  .pascard:1-13 — keys at top, blank line, prose, terminator at end).
- Key uniqueness: each of the 12 keys appears exactly once (anchored `^    <key>:` grep).
- Values: all 12 verified against units.jsonl row 163 / coverage row 657 (see class 5);
  source-sha256 re-hashed by me from the pinned file.
- Bytes on disk: sha256 `9f00d733…` equals the coverage row's post-fix `artifact_sha256`;
  working tree matches HEAD (`git diff HEAD -- <unit dir>` empty); the whole unit
  directory entered git as new files in commit 0851e64b7 (verified via
  `git diff 0851e64b7^ 0851e64b7 --name-status`), so the pre-fix bytes are not in git
  history and a pre/post byte diff is not possible — recorded as not checked below.
- Introduced/masked findings: none detected. A comment-position edit cannot touch policy
  (the code body artifact:93-114 is what parses and what I audited for legality and
  fidelity); the prose retains the lane's disclosure content (posture, divergence,
  placeholder and non-instantiation devices, license caveat) and every testable prose
  claim audits true; the parse gate passes on the final bytes. VERIFICATION.md discloses
  the fix (pascard section, "controller r1 gate note") consistent with the coverage row's
  `controller_fix` field.

## Findings

**No blocking findings in any of the six classes.** Non-blocking observations (no
correction required for acceptance; recorded for the controller and the lane):

1. (non-blocking, citation precision) LIMITATIONS pascard bullet 2 and header:39 cite
   "PAS-15(9)/(10)" for "no ByteArray type or byte operations". PAS-15(10) does bar
   ByteArray as a field/const type ("evidenced field types are PaymentKeyHash and Integer
   only") but (9) is the subrange/list-type item, and no numbered item names byte
   *operations* — those are barred by the golden law (no register evidence). Substance
   verified true (grep of fixture + all 12 FC examples: zero ByteArray/bytearray hits);
   only the citation is loose.
2. (non-blocking, recording placement) The pascard LIMITATIONS section carries the Claim
   direction ("weaker in predicate content", "accepts nothing (fail-closed as
   instantiated)") and both halves of the Cancel relation (bullets 8, 9, 11) but does not
   contain a single verbatim "net acceptance relation" sentence in the PAS-19 style — that
   sentence lives in the artifact header's Posture paragraph (header:77-87), where it is
   precise and correct. Substance of PAS-19 met; placement differs. Consistent with the
   accepted CU-021 twin, which records the same facts the same way.
3. (reconciliation item, not a per-cell defect) Unit-level posture divergence across the
   five languages of CU-057 (cabol spells the signature verb and fixed-width compares;
   pascard drops the signature leg with a fail-closed placeholder Claim; adabasic fails
   Claim closed; karda drops the Claim arm and applies Cancel guards to all spends;
   cardalog keeps the claim tag unselected): each is individually disclosed with its own
   net-relation statement and each follows its language's expressibility — no contradictory
   accept/reject direction is claimed between languages. Flagged for the controller's
   per-unit reconciliation pass only.

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact and the pinned corpus source — both match the ask
   (`9f00d733…`, `3cb668dd…`); companions hashed for SHA256SUMS.
2. Full read of `validators/swap.ak` (131 lines), `lib/redeemer.ak`, `lib/constants.ak`
   from the pinned snapshot; `ls validators/` (multi-validator subject check).
3. Parse gate reproduced exactly as the ask names it:
   `_build/install/default/bin/pascard parse <artifact>` from the repo root →
   exit 0, first diagnostic `name: Fluidswaps`.
4. Form-by-form legality audit vs the locked fixture, FC01/FC05/FC06 examples (both read
   in full), PAS-01..PAS-21; forbidden-form grep over the code body.
5. Phase 8 authority grep for the time-view semantics (PHASE8-DESIGN-ACTIONS.html:234-237).
6. Precedent verification: CU-021 twin (read in full; W1-r1 ACCEPT per review-log.jsonl),
   CU-019:40 const device, CU-060:78-81 non-instantiation device, camelCase-const
   precedent grep across accepted artifacts (CU-171/172/174/175/176), W7 sibling CU-043
   header layout.
7. Header-value verification against units.jsonl row 163 and coverage.jsonl row 657
   (read-only).
8. Controller-fix forensics: comment-marker counts, 12-key uniqueness grep, 56-hex-zero
   const length count (56, exactly), file-tail byte check, git history of the unit
   directory (all files new in 0851e64b7; working tree clean vs HEAD).

## What I did NOT check

- The pre-fix bytes of the header: not in git history (the unit's only commit 0851e64b7
  contains the post-fix content), so no pre/post-fix byte diff was possible. The audit
  rests on the final bytes, per the ask's direction.
- The other four languages' parse gates and artifacts (out of scope for this cell; their
  VERIFICATION.md entries were read but not re-run).
- The upstream GitHub repository or its license beyond the local pinned snapshot (no
  network fetch; the local file hash-matches the pin of record, and the license question
  was settled by the user on 2026-09-30 — only the disclosure was judged).
- No `dune build` / `make` (forbidden by the ask); the pascard binary was present and ran.
- Whether the lane actually ran its self-reported greps ("token-order/uniqueness grep,
  comment-terminator and forbidden-forms grep") — not falsifiable from the repo; nothing
  contradicts it, and I ran equivalents myself.
- Semantic execution of the artifact (no UPLC evaluation was asked for or run); the
  fail-closed-as-instantiated and one-tick-divergence claims were verified analytically
  against the Phase 8 authority and digest widths, not by execution.
