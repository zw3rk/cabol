# REVIEW — CU-159-cardano-open-oracle-protocol x cabol (W5 r1)

VERDICT: ACCEPT (accepted-pending-route: a6_confirmed true and the pre-lock
route rejects the locked surface, reproduced below)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-29. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.cabol`
  (sha256 `943e8ea0fff55e77f40aed561f72d45d6d2502dd71cd8177a314a3c42a134946`,
  re-verified this session — matches the ask's pin).
- Corpus source of record:
  `repositories/mlabs-haskell/cardano-open-oracle-protocol/5f8f97e1b8ba/coop-plutus/src/Coop/Plutus.hs`
  (sha256 `48299956a86a7e0ca8df5723c032f6edf5ee794582f88a35761c41e15f4aa344`,
  re-verified this session — matches the ask's pin; read in full, 683 lines).
- Sibling files read for grounding (not hash-pinned by the row, per the banner's
  own disclosure): `Coop/Plutus/Types.hs`, `Coop/Plutus/Aux.hs`.

## Findings

No blocking findings in any of the six rubric classes; no idiomaticity REVISE
items. Two non-blocking observations for the controller are recorded at the end.

## 1. Fidelity (blocking) — PASS

Subject: the artifact translates `mkFsMp` (Plutus.hs:46-53), the $FS
Fact-Statement minting policy, purpose MINTING; the other six on-chain scripts
of the module (fsV 39-43, mkAuthMp 507-555, certV 396-400, mkCertMp 403-504,
exampleConsumer 608-682, shared helper pmustSpendAtLeastAa 562-592) are
recorded in the banner (artifact lines 31-59) with per-script reasons. Purpose
is not swapped; the selection is disclosed, satisfying the rubric's
dual/multi-purpose clause (judge the recording, not the gap).

Redeemer dispatch: `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0 ()` →
VALIDATE-FS-BURN and `WHEN CONSTR 1 ()` → VALIDATE-FS-MINT (artifact:279-286)
matches `PFsMpBurn` declared before `PFsMpMint` (Types.hs:64-66 — constructor
declaration order gives Burn = Constr 0, Mint = Constr 1; verified by me, not
credited from the banner). `WHEN OTHER REJECT` matches the source's hard
`ptryFromData` decode failure on any other shape.

BURN arm (fsMpBurn, Plutus.hs:66-97):
- Own-symbol presence gate (artifact:298-305, the CU-104 mint-walk idiom):
  the source's `pmustMintCurrency` (Aux.hs:246-255) routes through
  `pcurrencyValue` (Aux.hs:70-79), which `ptraceError`s when the symbol is
  absent from the mint — so absence rejects in the source; the artifact's
  `WS-POLICY-HITS IS LESS THAN 1 → REJECT` spells the same decision. Verified
  against Aux.hs, not credited from the banner.
- FsDatum field reads: field 1 → WS-FS-ID, field 3 → WS-SUBMITTER, field 2 →
  WS-GC-EXT (artifact:321-339) match the `PFsDatum` PDataRecord order
  fd'fs=0, fd'fsId=1, fd'gcAfter=2, fd'submitter=3 (Types.hs:44-55, verified).
- Signer leg: `VALIDATE SIGNATURE OF WS-SUBMITTER` (artifact:325) matches
  `pmustBeSignedBy # ctx # fsDatum.fd'submitter` (Plutus.hs:82; Aux.hs:295-304
  is signatories membership — the CBL-17 mapping).
- Time fence (artifact:338-350): `fd'gcAfter` is `PExtended PPOSIXTime`
  (Types.hs:51); the tag dispatch NegInf 0 / Finite 1 / PosInf 2 is grounded at
  the corpus mirror `IntersectMBO/plutus c3077e3665ff
  plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs:460`
  (`$(makeIsDataSchemaIndexed ''Extended [('NegInf, 0), ('Finite, 1),
  ('PosInf, 2)])`) — I opened the file and confirmed the splice is exactly at
  line 460. PosInf → REJECT matches the source's empty `(PosInf, +∞]` interval
  failing `pcontains`; Finite → `VALIDATE TIME-RANGE OF TX-INFO OF
  SCRIPT-CONTEXT IS AFTER WS-GC-AFTER` matches `pmustValidateAfter`
  (Aux.hs:258-268) whose `plowerBound` (Aux.hs:289-290) pins the closed flag to
  `pconstantData False` — the open (strict) lower bound, i.e. the `IS AFTER`
  family per CBL-27 (pinned by the helper, correctly not re-judged); NegInf →
  falls through unfenced, matching the open-infinite lower bound containing
  every range.
- The untranslatable remainder (per-input fold over every own-token input,
  exact burn equality `mint == -(total own spent)`, datum-hash route) is keyed
  as gaps in the banner (artifact:144-153) and LIMITATIONS.md cabol lines 9-11;
  the arm then fails closed (artifact:362-363) under CBL-28(b).

MINT arm (fsMpMint 105-139 with 148-368):
- cert'id (field 0, Types.hs:112-121 verified) read from the first
  CertV-keyed reference input (artifact:375-376) — the $AUTH-token-name-=
  -certificate-id identity is Plutus.hs:291-296 (verified).
- At-least-one-$AUTH-spent via `value-spent-of-asset` aggregate (artifact:385-391)
  stands in for the per-input `0 < quantity` scan (Plutus.hs:294); the
  incomparability is disclosed (banner artifact:158-163; LIMITATIONS line 13,
  citing the CU-104 A2 rule).
- Burned-on-the-same-name via `value-of-mint-asset < 0` (artifact:392-397)
  stands in for the exact `-(validated count)` equality (Plutus.hs:262 with
  307); disclosed (banner artifact:162-163; LIMITATIONS line 13). Absent symbol
  → 0 → reject, decision-matching the source's pcurrencyValue error.
- Output leg (artifact:408-420): count ≥ 1 at the FsV key plus four-field
  FsDatum reads = the required `pdatumFromTxOut @PFsDatum` parse
  (Plutus.hs:164) and the @FsV address leg (167-172); the full-Address →
  payment-credential narrowing is disclosed (banner artifact:124, 129-133;
  LIMITATIONS line 15, CU-142 class).
- Singleton output value, FS-name = blake2b_256(phashInput) match,
  all-AUTH-used tail, exact mint equality: all keyed as gaps (banner
  artifact:165-172; LIMITATIONS line 14) with the correct source line spans
  (174-185, 183, 208-220, 131-136, 138 — all verified against Plutus.hs);
  the arm fails closed (artifact:436-437).

No silent simplification found: every policy-bearing literal, branch, operator
and state transition of the selected subject is either translated with verified
grounding or keyed in the gap ledger. No accept path exists anywhere, so no
check can over-accept; the net acceptance relation is stated as required by
CBL-28 (banner artifact:174-183; LIMITATIONS line 17): strictly stronger —
accepts nothing.

## 2. Surface legality (blocking) — PASS

- Structure: IDENTIFICATION → ENVIRONMENT → DATA → PROCEDURE closed by
  `END CONTRACT CU-159-FS-MINTING-POLICY.` (CBL-01). Fixed columns verified
  programmatically (see checks): no tabs, comment `*` at col 7 on all comment
  lines, code starts col ≥ 8 (CBL-02).
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE (correct per CBL-04 for the
  locked tagged boundary; purpose declared in the banner line 8
  `* purpose: minting`); `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".`
  matches FC04:5 exactly (no fabricated policy-id literal).
- Locked tagged LINKAGE (artifact:238-271): `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` with positional FILLER skips and
  `*>` comments, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, `02 MINTING-INFO
  USAGE DATA TAG 0.` with `03 POLICY-SYMBOL USAGE DATA.` — byte-shape identical
  to the accepted CU-020 (its lines 209-213) and CU-104/CU-137/CU-051 family,
  and positional layout matches LOCK:10-29 with mint at position 5 typed
  `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` — identical to
  CU-104:120 and CU-137:165 (shipped MAP support per AGENTS.md).
- `PERFORM VARYING WS-MINT-POLICY, WS-POLICY-TOKENS IN MINT-VALUE`
  (artifact:298) — identical to CU-104:154 / CU-137:196.
- `EVALUATE MATCHING` with `WHEN CONSTR n ()` empty binds and `WHEN OTHER`
  (CBL-14/15) — dominant campaign convention (CU-005:118-133, CU-006, CU-007,
  CU-017, CU-020...).
- CALL family: all eleven spellings used (`count-tx-inputs-at-script`,
  `read-input-datum-field-bytes`, `read-input-datum-field-data`,
  `read-reference-input-datum-field-bytes`, `value-spent-of-asset`,
  `value-of-mint-asset`, `count-tx-outputs-at-script`,
  `read-output-datum-field-data`, `read-output-datum-field-bytes`,
  `data-constr-tag`, `data-constr-field-int`) are registered compiler builtins
  (src/cps/transform.ml:3611-3640, the V3-probe and data-constr tables — read
  this session) and each has multiple prior-wave artifacts using it (CU-142,
  CU-053, CU-225, CU-050, CU-035, CU-124, CU-064...). No invented syntax, no
  pseudo-imports, no embedded UPLC, no host-language paths (A7).
- Word relationals only (`IS EQUAL TO`, `IS LESS THAN`, `IS GREATER THAN OR
  EQUAL TO`) — CBL-13; `IS GREATER THAN OR EQUAL TO` precedented
  (CU-110:455, CU-011:234). Bare `VALIDATE SIGNATURE OF WS-SUBMITTER`
  precedented (CU-020:311, CU-007:231); qualified `VALIDATE TIME-RANGE OF
  TX-INFO OF SCRIPT-CONTEXT IS AFTER <WS fence>` precedented (CU-023:368,
  CU-039:151, CU-214:267) and CBL-18-conformant. Split `REJECT BECAUSE` /
  split `CALL … USING` continuations precedented (CU-006:171-172,
  CU-007:215-216, CU-142:343-344).
- VALUE SPACES placeholders on PIC X(28) (artifact:204-206) — the CU-084 /
  CBL-30(3) disclosed-placeholder spelling; WS naming per CBL-21; PIC
  conventions per CBL-22 with the CU-020/CU-142 `PIC X(64)` nominal-width
  convention for token names/ids (CU-020:173, CU-142:220).
- Route behavior is not the legality test: the artifact exits nonzero on the
  pre-lock route at the locked `USAGE DATA TAG 0` form — the same rejection
  class the locked fixture itself suffers (style guide baseline: LOCK exit 1,
  `Unknown keyword '0'` at 10:36). A6 applies (see class 6).

## 3. Idiomaticity (quality) — PASS

The artifact reads like the campaign's established dialect: numbered
policy-step comments, banner gap ledger with keyed source line spans, CBL-28(b)
fail-closed verdict paragraphs, net-relation sentence, CU-104 mint-walk idiom,
CU-142 CALL/probe layout. No non-idiomatic-but-legal constructs found that
warrant rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every testable claim audited; none overstated, none fabricated:
- sha256 of Plutus.hs and of the artifact: re-verified, match (see checks).
- Types.hs field/tag orders and FsMpRedeemer declaration order: verified
  directly (see class 1).
- Aux.hs helper semantics and line spans (pcurrencyValue 70-79,
  pmustMintCurrency 246-255, pmustValidateAfter 258-268 + plowerBound 289-290,
  pmustBeSignedBy 295-304, pmustSpendAtLeast 399-402, pdatumFromTxOut 230-243
  with hash route 235-240, pownCurrencySymbol 119-124,
  pmustBurnOwnSingletonValue 419-453): all verified; the banner's cited spans
  are accurate.
- Extended-tag grounding at corpus-mirror Interval.hs:460: verified exactly.
- Plutus.hs line citations in the banner and inline comments (46-53, 66-97,
  70/112, 82, 85, 105-139, 148-368, 164, 167-172, 183, 208-220, 245-252,
  262, 291-296, 294, 301-303, 307, 131-136, 138, 324-328, 353-366, 370-388,
  394-400, 403-504, 507-555, 533-536, 562-592, 608-682): spot-checked all;
  accurate.
- LIMITATIONS.md cabol section (lines 9-19): every entry corresponds to a real,
  banner-keyed gap; the required net-acceptance-relation sentence is present
  and true (no ACCEPT paragraph exists in the artifact — verified by reading
  the whole file).
- VERIFICATION.md cabol gate: reproduced exactly (see class 6).
- One lane claim NOT credited and NOT testable by me: "W5 sibling CU-060
  landed identically" (LIMITATIONS line 19) — CU-060 is a W5 sibling outside
  my review scope; treated as untested, not as proof. It is also immaterial to
  the verdict.

## 5. License / provenance (blocking) — PASS

Header banner (artifact:1-12) carries every A1 field: unit-id, corpus-row
CC-0159, source-repo, source-commit, source-path, source-sha256, license
Apache-2.0, base-commit 2c2700dcc…, date 2026-09-29, lane, reviewer. The
reviewer field reads `queued` — correct for a W5 round-1 artifact (no earlier
review round). SOURCE.md mirrors the same data consistently. Apache-2.0 row;
no GPL/AGPL hygiene issue (A8).

## 6. Parse evidence (blocking) — PASS, A6 confirmed

VERIFICATION.md records: command (`dune exec cabol -- parse <artifact>`,
executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line
`error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.cabol:238:36`.

Reproduced by me, from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.cabol:238:36
... 238 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Exit 1; first diagnostic line matches VERIFICATION.md byte-for-byte. Line
238:36 is the locked `USAGE DATA TAG 0` declaration — an authority-sanctioned
form (CBL-09, LOCK:10) that the pre-lock route rejects exactly as it rejects
LOCK itself at 10:36 (style-guide A6 baseline). This is the expected
pre-lock-route rejection of sanctioned forms, reproduced and logged:
a6_confirmed = true (every locked-surface form used is authority-sanctioned —
class 2 — and the parse failure is reproduced and logged).

## Checks run (all this session)

1. `shasum -a 256` on the artifact → `943e8ea0…134946` (matches ask pin).
2. `shasum -a 256` on corpus `Coop/Plutus.hs` → `48299956…f4aa344` (matches
   ask pin); file read in full (683 lines).
3. Read in full: `Coop/Plutus/Types.hs` (204 lines), `Coop/Plutus/Aux.hs`
   (464 lines) — datum/redeemer/params shapes, helper semantics, line spans.
4. Opened corpus mirror
   `IntersectMBO/plutus/c3077e3665ff/.../PlutusLedgerApi/V1/Interval.hs`
   lines 455-465 — Extended tag splice confirmed at line 460.
5. Read: REVIEW-RUBRIC.md, sections/cabol.md (CBL-01..CBL-30),
   test/family/locked_fc01/family_vesting_claim.cabol (LOCK),
   examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol.
6. awk column audit of the artifact: no tabs, comment `*` at col 7 on all
   comment lines, no code left of col 8, no CR.
7. Compiler builtin table: `grep`/`sed` over `src/cps/transform.ml:3605-3645`
   — all eleven CALL spellings registered (read-only; no build run).
8. Precedent greps across examples/corpus-idiomatic/cardano-2026-08-29/:
   MINT-VALUE MAP-OF + PERFORM VARYING walk (CU-104:120,154; CU-137:165,196),
   MINTING-INFO TAG 0 + POLICY-SYMBOL (CU-020:212-213; CU-051:232; CU-104:142;
   CU-137:187), WHEN CONSTR n () (CU-005/006/007/008/011/017/018...),
   CURRENT-POLICY-ID comparison (CU-051:246; CU-020:256), VALIDATE SIGNATURE
   OF WS- (CU-020:311; CU-007:231), IS AFTER WS- (CU-023:368; CU-039:151;
   CU-214:267), PIC X(64) (CU-020:173; CU-142:220), IS GREATER THAN OR EQUAL
   TO (CU-110:455), split REJECT BECAUSE / CALL USING (CU-006:171-172;
   CU-142:343-344), per-spelling CALL precedent counts.
9. Parse gate reproduction (exact command in class 6) → exit 1, diagnostic
   identical to VERIFICATION.md.

## What I did NOT check

- The unit's other four language artifacts (pascard/adabasic/karda/cardalog)
  and their VERIFICATION.md gate rows — outside this review's language; their
  recorded exits were not re-run.
- Campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md,
  campaign.lock.json, catalogue-map.jsonl) — not read, per the hard law.
- Per-unit subject-selection consistency across the five languages (the
  pascard/adabasic/karda/cardalog sections of LIMITATIONS.md record different
  subjects with controller-reconciliation notes) — controller-owned cross-lane
  reconciliation, not scoreable from the cabol cell alone.
- The "W5 sibling CU-060 landed identically" claim — untested, not credited.
- The "serializers emit no empty token maps" justification — accepted as the
  CU-084/CU-104 precedent argument only; the leg it supports is a reject-gate,
  so it cannot create a false accept.
- No dune build / make (forbidden); the parse used the existing
  `_build/install/default/bin/cabol` snapshot, which existed and executed.
- Did not verify the Phase 8 HTML body beyond the style guide's distilled
  rules and ledger (FAM-1/2, LD-C1..C5, C7 read from
  phase8-action-ledger.json).

## Non-blocking observations for the controller (no action required for ACCEPT)

1. Header pads the unit number inconsistently: lane field `w5-cu-159-cabol`
   (artifact:11) vs AUTHOR `W5-CU-0159-CABOL` (artifact:15) and corpus-row
   `CC-0159` (artifact:2). The lane field follows the unit id's own unpadded
   spelling (`CU-159-...`), and the W1-W4 dominant lane pattern
   (cf. CU-142: `w4-cu-0142-cabol`); CBL-30(2)'s literal template remains
   `wave-<unit-slug>-cabol` — the unit's own LIMITATIONS notes flag the same
   tension for the sibling languages and defer normalization to the
   controller. Cosmetic only.
2. `WS-POLICY-HITS PIC 9(2)` caps the mint-walk hit count at 99 — identical to
   the accepted CU-104 declaration; a Value cannot carry more than a handful
   of policies in practice, so no policy distortion.
