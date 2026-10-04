# W7-r1 senior review — CU-129-muesliswap-myield-contracts × cabol

**VERDICT: ACCEPT** (accepted-pending-route per plan A6 — `a6_confirmed: true`; the
current route rejects the locked-surface forms and that rejection is reproduced and
logged below, and every rejected form is authority-sanctioned)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted. Date of review:
  2026-10-02 (wave-pinned artifact date 2026-09-30). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.cabol`
  — sha256 `d4d080f3f06e6337eb09f665bca15ec7ccbda37b3b29cf2e7cd430618ff916c4`
  (verified by me: `shasum -a 256` → exact match).
- Corpus source of record:
  `…/repositories/MuesliSwapTeam/muesliswap-myield-contracts/ece98ab609a9/src/MuesliSwapMYield/Minting.hs`
  — sha256 `0a376b4734648c28fef54aa2e7fe9eda7c03786ed4506735570801974f3cf616`
  (verified by me: exact match), read in full (105 lines).

## Six scored classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator, and state transition of
`Minting.hs` is traceable; the three recorded deviations are honest fail-closed
corners, each in LIMITATIONS.md.

- **Pinned literals, byte-exact.** Token name: source :59
  `tokenName $ fromJust $ decodeHex "4d5949454c44"` → artifact :200-201
  `PIC X(6) USAGE BYTE-STRING VALUE x"4d5949454c44"` (4d 59 49 45 4c 44 = "MYIELD";
  also README.md:19 "MYIELD (4d5949454c44)"). Owner PKH: source :79 56-hex literal →
  artifact :202-203 `PIC X(28) USAGE PAYMENT-KEY-HASH VALUE x"a3f48e…274"` (28 raw
  bytes). I verified the hex-decode reading at the repo's own plutus pin: fetched
  `Plutus/V1/Ledger/Bytes.hs` at `cc72a56eafb02333c96f662581b57504f8f8992f` —
  `instance IsString LedgerBytes where fromString = unsafeFromEither . fromHex .
  fromString` — so the source literal is the 28 raw bytes the artifact writes.
  Deadline: source :80 `POSIXTime 1661612400000` → artifact :204-205; conversion
  verified: `date -u -d @1661612400` → `2022-08-27T15:00:00Z`, matching the banner
  and the repo README.md:3 ("August 27, 2022, 15:00:00 GMT").
- **Singleton gate.** Source :97-102 (`nOfMYield`: `Map.lookup ownSymbol ==
  Just (fromList [(mpTokenName, n)])`, any other shape → `error ()`) → artifact
  :287-306 census (`INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF
  CURRENT-POLICY-ID` == 1) + quantity probe (`CALL "value-of-mint-asset" …
  RETURNING WS-MINT-QTY`, ≠ 0). The probe builtin is real and behaves as used:
  `src/cps/transform.ml:2715-2731` — "looks up (policy, name) in txInfo.mint.
  Returns the integer mint quantity (negative for burns) or 0 when absent"
  (registered at transform.ml:3611). Absent own-symbol, foreign singleton name, and
  multi-entry maps all reject in both — verdict-identical.
- **Burn/mint dispatch.** Source :86-90: n<0 → owner signature only (any range);
  n≥0 → owner signature AND `after mpDeadline (txInfoValidRange info)` → artifact
  :262-277 `IF WS-MINT-QTY IS LESS THAN 0 → VALIDATE SIGNATURE … / ELSE →
  VALIDATE SIGNATURE … + VALIDATE TIME-RANGE … IS BEFORE WS-DEADLINE`. Burn arm
  carries no time leg — matches.
- **The flagged `after` → IS BEFORE mapping is correct.** I verified the decisive
  semantic fact independently at the repo's own dependency pin: the muesliswap
  `cabal.project` (read in the corpus checkout) pins
  `input-output-hk/plutus` at `cc72a56eafb02333c96f662581b57504f8f8992f` (and
  plutus-apps at `5ffdb636…`, exactly as the banner states). I fetched
  `Plutus/V1/Ledger/Interval.hs` at that exact commit:
  `after h (Interval _ t) = upperBound h > t`, with the UpperBound Ord tiebreak
  "A closed upper bound is bigger than an open upper bound." — the deadline is
  later than the range's END; the mint window closes at the deadline. The repo's
  own README.md:3-4 states the same in plain English ("Minting must happen before
  the deadline … Burning can happen at any point in time"). The banner's four
  corner deltas (closed u: u<deadline; open u: u≤deadline; PosInf: both reject;
  NegInf degenerate: source accepts / artifact rejects) all re-derive correctly
  from that Ord instance. The verb side matches:
  `src/cps/transform_validate.ml:401-443` (`ValidateTimeBefore`): "effective end <
  expiry … a STRICT upper bound … makes effective end = value − 1 and a closed one
  leaves it at the raw value", comparing `PLt [time_eff_end; exp_ref]`. The
  colloquial lower-bound reading (IS AFTER / IS AT OR AFTER) would invert the
  window; the artifact's spelling is the correct one.
- **Purpose preserved (A9).** Minting policy source → minting artifact
  (`MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` :17 = FC04:5; `02 MINTING-INFO
  USAGE DATA TAG 0.` :247; no SCRIPT-PURPOSE, correct for the tagged LINKAGE per
  CBL-04/LD-C3). `minting_tag = 0 (* Constr 0 [CurrencySymbol] *)` confirmed in
  `src/common/plutus_v3.ml:62`.
- **Recorded deviations** (all in LIMITATIONS.md cabol section, none silent):
  {(MYIELD, 0)} singleton zero-mint (source mint-arm with n=0, artifact rejects);
  duplicate own-symbol keys (source AssocMap first-entry lookup vs census counting
  — fail-closed); NegInf-upper degenerate range (fail-closed); PIC S9(18) width vs
  unbounded Integer. Net acceptance relation stated per CBL-28 ("decision-exact …
  strictly stronger on the recorded corners") — and it is correct per my
  independent derivation above.

### 2. Surface legality (blocking) — PASS

Every form is sanctioned by LOCK, the FC00–FC07 canonical set, the style guide,
the implementation, or an accepted prior-wave artifact (the campaign's operative
precedent corpus per the ask). No invented syntax, no host-language paths, no
imports, no embedded UPLC, single self-contained file (CBL-24).

- LOCK-sanctioned: `USAGE DATA TAG 0` boundary (LOCK:10-11), `FILLER USAGE DATA.
  *> comment` (LOCK:12-15), `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (LOCK:19),
  `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (LOCK:20-22),
  `02 REDEEMER USAGE DATA.` (LOCK:31), qualified `VALIDATE … OF TX-INFO OF
  SCRIPT-CONTEXT` (LOCK:48-51), `PROCEDURE DIVISION USING SCRIPT-CONTEXT.`
  (LOCK:45), `USAGE BYTE-STRING` (LOCK:36).
- FC-canonical: `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (FC04:5), the
  `INSPECT … TALLYING … FOR ANY ASSET OF CURRENT-POLICY-ID` census (FC04:65-68),
  word relationals `IS NOT EQUAL TO 1` / `IS LESS THAN 0` (FC04:52, FC03:64),
  `PIC 9(2) VALUE 0` counter (FC03:26), `PIC S9(18) USAGE COMP-5` times
  (FC03:45, FC04:39), `01 WS-…` scratch groups (FC03:25-27), col-7 `*` banner
  documenting shapes (FC01:6-9, FC05:6-32), named verb paragraphs and
  ACCEPT-last/REJECT-BECAUSE-with-distinct-reasons (CBL-07; two distinct literals
  at :291 and :305).
- Implementation-sanctioned: `CALL "value-of-mint-asset"` (transform.ml:3611);
  `VALIDATE TIME-RANGE … IS BEFORE` (transform_validate.ml:401 — the verb exists
  and honors upper closure); `MAP-OF BYTESTRING TO DATA` mint view
  (transform_v3_helpers.ml:570 context; compiler map support per workspace docs).
- Accepted-precedent-sanctioned: `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO
  DATA.` and `02 MINTING-INFO USAGE DATA TAG 0.` and the census are verbatim
  CU-108:105/128/143-144 (w3-r1 **ACCEPT**, a6_confirmed true); the quantity probe
  is CU-053:264-268 and CU-020:276-278 (both w3-r2 **ACCEPT**); `IS BEFORE` on a
  WORKING-STORAGE scalar is CU-145:571 `IS BEFORE WS-PAY-BY` (w4-r1 **ACCEPT**)
  and CU-046:291-292 `IS BEFORE WS-FENCE-TIME` (W7 sibling corroboration), with
  the qualified spelling in CU-005:128-129 (pilot); hex `VALUE x"…"` literals are
  CU-131:230/234 (w3-r2 **ACCEPT**); `VALIDATE SIGNATURE OF WS-…` is CU-020:311
  (w3-r2 ACCEPT), CU-007:231, CU-014:204-205. Precedent ACCEPT verdicts read from
  `reviews/w3-r2/…-cabol/REVIEW.md`, `reviews/w3-r1/CU-108-…-cabol/REVIEW.md`,
  `reviews/w4-r1/CU-145-…-cabol/REVIEW.md`.
- CBL-02 fixed columns: division/section/paragraph names all at col 8 and every
  `*` at col 7 (machine-checked, see checks). The single deviation — the
  WS-OWNER-PKH VALUE literal line reaching col 80 (:203, length 80) — is
  disclosed in LIMITATIONS.md against CBL-02/LD-C1 and is byte-shape-identical to
  the accepted CU-131:230/234 precedent (both length 80). No column-72 truncation
  exists in the lexer at HEAD or at the base commit (`git show
  2c2700dcc:src/parser/lexer.mll` — comment rule only, no sequence-area logic),
  so no literal is silently altered. Disclosed + precedent-anchored → not a
  blocking break.
- Route behavior is not the legality test (ask/A6): the reproduced parse failure
  is `Unknown usage type: BYTE-STRING` — a LOCK-sanctioned usage (LOCK:36) the
  pre-lock route does not know. That is the expected A6 evidence, not a defect.

### 3. Idiomaticity (quality) — PASS (one minor observation)

Reads like the canonical minting-policy family (FC04 + CU-201/108/092): verb-noun
paragraphs (`VALIDATE-MYIELD-MINT`, `CHECK-MINT-SHAPE`), numbered policy steps in
comments, distinct REJECT reasons, ACCEPT last, WS- prefixed scratch, purpose in
banner + TAG declaration instead of SCRIPT-PURPOSE. No non-idiomatic-but-legal
constructs found that warrant rewrite suggestions.

Observation (non-blocking): several banner idiom citations point at same-wave W7
siblings (CU-044/CU-046/CU-059 for the hex-VALUE and license forms) rather than
accepted prior waves; each such form independently has an accepted anchor
(CU-131:230/234 for hex VALUE; the license-unknown recording is governed by the
W7 user-ruling disclosure rule, and the disclosure itself is honest), so
idiomaticity stands on the accepted anchors.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited true:

- Source sha256 claim — re-hashed by me, exact match.
- Plutus/plutus-apps pin claims — read from the repo's `cabal.project`, exact
  tags as stated.
- The `after` derivation (the decisive flagged fact) — the quoted formula is
  verbatim upstream at the exact pinned commit (my own fetch), the Ord tiebreak
  is as described, and the README corroborates the direction. The corner-delta
  table re-derived independently: all four rows correct.
- Deadline conversion, PKH hex derivation, transform closure behavior,
  `value-of-mint-asset` semantics, `MintingScript = Constr 0` — all verified
  (evidence above).
- LIMITATIONS complete, net-relation sentence present and correct; the banner
  explicitly separates pinned facts from derived ones and flags the derived
  mappings for review rather than presenting them as settled.
- Parse evidence — reproduced byte-identically (class 6 below).
- One citation imprecision found (non-blocking, does not rise to overstatement):
  LIMITATIONS cites "accepted precedent CU-131:231" for the col-80 VALUE shape;
  CU-131:231 is a 59-char declaration line — the 80-char `VALUE x"…"` lines in
  CU-131 are :230 and :234. The precedent substance holds at those lines.
- Process claims not reconstructible from the repo ("fetched and quoted at
  translation time", "5/5 provenance_ok") are not credited as proof; their
  factual content was independently re-verified instead.

### 5. License/provenance (blocking) — PASS

Header :1-12 carries every A1 field: unit-id, corpus-row CC-0129, repo, pinned
commit, source path, source sha256, license, purpose, base commit, date, lane,
reviewer. License is recorded verbatim as `unknown` per the corpus row — the W7
promotion disclosure (SOURCE.md: "empty corpus record — user promotion
2026-09-30") is honest: neither invented nor upgraded, and not misinferred from
the sibling GPL pool repo. Per the ask, the underlying license question was
settled by the user on 2026-09-30; the disclosure is judged and passes.
`reviewer: queued` is correct for this artifact's first review round.
IDENTIFICATION carries CONTRACT-ID/AUTHOR/DATE-WRITTEN/MINTING-POLICY-OF per
CBL-03/CBL-04; CONTRACT-ID derives from the unit id per CBL-20.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line. Reproduced by me from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.cabol
error: [PARSE-005] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-129-muesliswap-myield-contracts/CU-129-muesliswap-myield-contracts.cabol:1:47
…cabol:1:47: Unknown usage type: BYTE-STRING
EXIT=1
```

Exit and first diagnostic line match VERIFICATION.md exactly. The rejecting form
(`USAGE BYTE-STRING`) is LOCK-sanctioned (LOCK:36) — the A6-predicted pre-lock
rejection.

## A6 determination

`a6_confirmed: true`. (a) Every locked-surface form used is authority-sanctioned
(itemized in class 2, each with its authority: LOCK line, FC line, style-guide
rule, implementation file:line, or accepted precedent with its review verdict).
(b) The parse failure is reproduced by me and logged in VERIFICATION.md with
matching exit and diagnostic. The artifact may be recorded
**accepted-pending-route**.

## Findings (all non-blocking)

1. **[minor, honesty/citation]** LIMITATIONS.md cabol section cites "CU-131:231"
   as the byte-identical col-80 precedent; the 80-char `VALUE x"…"` lines in
   CU-131 are :230 and :234 (:231 is a 59-char declaration line). Evidence:
   `awk 'NR>=228 && NR<=234 {print NR" len="length($0)}' CU-131-littercoin.cabol`
   → 230 len=80, 231 len=59, 234 len=80. Substance of the precedent claim holds;
   no correction required for acceptance (controller may fix the line number
   opportunistically).
2. **[observation, corner ledger]** `WS-ASSET-COUNT PIC 9(2)` (:210) is inherited
   verbatim from accepted CU-108:92 (w3-r1 ACCEPT); a hypothetical mint with 101
   distinct asset names under the own policy could wrap the tally to 01 and pass
   the census where the source's singleton gate rejects. Physically absurd
   (>100 distinct names under one policy id in one tx) and precedent-locked
   campaign convention — recorded here for the controller's corner ledger only,
   not a defect against this artifact.
3. **[reconciliation item, unit-level]** Postures diverge across the unit's five
   languages (cabol decision-exact + fail-closed corners; pascard/cardalog
   disclosed fail-open; adabasic/karda reject-all/comment-only) — per-language
   expressibility, each disclosed per CBL-28; subject selection and the decisive
   `after` fence direction are consistent across all five lanes (all read it as
   an upper-bound fence: mint window closes at the deadline). No cross-language
   semantic contradiction. The karda lane's CU-128 flag concerns a different
   unit and is controller-owned.

## Checks run (all executed in this session)

1. `shasum -a 256` on artifact and corpus source — both match expected values.
2. Full reads: `Minting.hs` (105 lines), artifact (308 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md,
   `test/family/locked_fc01/family_vesting_claim.cabol` (LOCK),
   `examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol`.
3. Parse gate: `_build/install/default/bin/cabol parse <artifact>` from the repo
   root → exit 1, `error: [PARSE-005] …cabol:1:47` (+ `Unknown usage type:
   BYTE-STRING`), matching VERIFICATION.md.
4. Corpus repo reads: `cabal.project` (plutus pin `cc72a56e…`, plutus-apps pin
   `5ffdb636…`), `README.md` (deadline, owner PKH, asset name, mint/burn rules).
5. Vendored Plutus: `IntersectMBO/plutus/c3077e3665ff/…/V1/Data/Interval.hs` —
   `after`/`before`/Ord(UpperBound)/`never`/`isEmpty` read in full.
6. Pinned-commit fetches (raw.githubusercontent.com at `cc72a56e…`):
   `Plutus/V1/Ledger/Interval.hs` (after formula + closed>open tiebreak) and
   `Plutus/V1/Ledger/Bytes.hs` (`fromString = … fromHex …`).
7. Implementation reads: `src/cps/transform_validate.ml:380-454`
   (ValidateTimeBefore), `src/cps/transform.ml:2705-2744, 3611`
   (value-of-mint-asset), `src/common/plutus_v3.ml:62` (minting_tag 0),
   `src/parser/lexer.mll` at HEAD and at base commit `2c2700dcc` (no col-72
   truncation).
8. Precedent reads at cited lines: CU-131:228-234, CU-108:92/105/128/143-144,
   CU-053:260-270, CU-020:274-279, CU-005:125-130, CU-046:288-293, CU-145:114/571,
   CU-059:426-433, CU-044:323-325, CU-201:17/89/102/117/127, CU-092:172/185/224,
   CU-169:229-231, CU-150:176; acceptance verdicts from
   `reviews/w3-r1|w3-r2|w4-r1/…-cabol/REVIEW.md`; W7 sibling set enumerated from
   `reviews/w7-r1/`.
9. `date -u -d @1661612400` → `2022-08-27T15:00:00Z`.
10. Column conformance audit of the artifact (comments at col 7; divisions/
   paragraphs at col 8; line :203 length 80).

## What I did NOT check

- No dune/make builds (forbidden by the ask); the parse gate used the existing
  `_build/install/default/bin/cabol` snapshot as instructed.
- Did not execute any corpus code (hard law); the vendored Plutus was only read.
- Did not fetch `Crypto.hs:55` at the pinned commit; the PKH-bytes reading is
  independently grounded (Bytes.hs fromString=fromHex fetched at the pin + the
  README's own hex display of the same PKH).
- Did not credit or reconstruct the translator self-report (bias control); the
  lane's process attestations ("fetched and quoted at translation time",
  "5/5 provenance_ok") are untestable from the repo and were not treated as
  proof — their factual content was re-verified instead.
- Did not review the other four language cells of CU-129 (separate dossiers);
  their LIMITATIONS/VERIFICATION entries were read only for unit-level
  reconciliation (finding 3).
- Did not re-verify the CU-007:287 / CU-012:272 banner citations; the IS BEFORE
  idiom is independently anchored by CU-005/CU-145/CU-046, which I did read.
- The off-by-a-few line numbers inside the banner's Interval.hs citations
  (:181-182/:146-154) were not byte-verified against the fetched file's line
  numbering; the quoted definitions themselves were verified verbatim.
