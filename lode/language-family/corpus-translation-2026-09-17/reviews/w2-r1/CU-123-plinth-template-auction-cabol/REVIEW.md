# REVIEW — CU-123-plinth-template-auction x cabol (W2 round 1, campaign plan T-21/L-5)

**VERDICT: REVISE** (round 1 of at most 2; **a6_confirmed: true**) — one blocking
class-1 fidelity defect: the NewBid `correctOutput` leg reads field **0** of the
continuing output's inline datum, which under the artifact's own relocated
six-field datum schema is SELLER, not HIGHEST-BID (field **5**); the following
`data-constr-field-*` probes then abort on every NewBid, so the source's central
state transition is unreachable and the banner/LIMITATIONS net-acceptance claim
("neither weaker nor stronger") is false as implemented. Repairable with the
exact corrections in F-1. Surface legality, idiomaticity, license/provenance and
parse evidence all pass; honesty passes (the misstatement rides on the
implementation defect — the verification data itself is genuine and reproduced —
so it is corrected here, not REJECTed, per the pilot-t17 §5 / CBL-28 precedent
for false net-relation claims).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.cabol`
- Artifact sha256: `010f584019228dd36022c25ba003bb4f14b3fb836486715602d80519d42498f8` (matches the ask's pin; re-verified this session with `shasum -a 256`)
- Corpus row: CC-0123 (Plinth template auction), category Auction, license Apache-2.0
- Source of record: `IntersectMBO/plinth-template` @ `af68a89b968f5978758047f6da855ba57553f447`, `template/src/AuctionValidator.hs`, sha256 `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` (re-verified this session; read IN FULL, 257 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- Reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-22 per the campaign ask. Never the author (lane `w2-cu-0123-cabol` authored under a different agent; this reviewer formed the verdict from the artifact, the corpus source and the authorities only — no translator self-report was consulted; the unit's SOURCE.md/LIMITATIONS.md were audited against reality, not credited).

## Class scores

| # | Class | Result | Findings |
|---|-------|--------|----------|
| 1 | Fidelity (blocking) | **REVISE** | F-1 (blocking), F-2 (recording, minor) |
| 2 | Surface legality (blocking) | PASS | — (O-2 observation only) |
| 3 | Idiomaticity (quality) | PASS | — |
| 4 | Honesty (blocking) | PASS | rides F-1 correction; no fabrication |
| 5 | License/provenance (blocking) | PASS | — (O-3 observation only) |
| 6 | Parse evidence (blocking) | PASS | reproduced exactly (O-1 observation) |

## F-1 (class 1, blocking) — `correctOutput` leg reads datum field 0 (SELLER) instead of field 5 (HIGHEST-BID); NewBid path dead; net-relation claim false

**Evidence, artifact.** The relocated spending datum is declared six positional
fields deep (`CU-123-plinth-template-auction.cabol:196-205`):

```
03 AUCTION-DATUM  USAGE DATA TAG 0 OPTIONAL.
    04 SELLER       PIC X(28) USAGE PAYMENT-KEY-HASH.      *> field 0
    04 CURRENCY-SYMBOL PIC X(28) USAGE BYTE-STRING.        *> field 1
    04 TOKEN-NAME   USAGE DATA.                            *> field 2
    04 MIN-BID      USAGE INTEGER.                         *> field 3
    04 END-TIME     USAGE POSIX-TIME.                      *> field 4
    04 HIGHEST-BID  USAGE DATA.                            *> field 5
```

matching the banner (`:30-38`: "Constr 0 [seller, currencySymbol, tokenName,
minBid, endTime, highestBid]"). But the NewBid continuing-output check reads
field **0** (`:292-294`):

```
CALL "read-output-datum-field-data"
    USING WS-OWN-HASH 0
    RETURNING WS-OUT-BID
```

**Evidence, compiler semantics.** `read-output-datum-field-data(hash, idx)`
"find the FIRST output at [hash], assert its datum is an inline OutputDatum
(Constr 2 [Data]), and return field [field_idx] of the inner Data Constr"
(`src/cps/transform_v3_helpers.ml:4553-4557`; the `access_field_at inline_flds
field_idx` at `:4623`; 0-based datum-field indexing confirmed by the accepted
CU-040 cabol, whose `USING WS-OWN-HASH 2` reads field 2 = STATE-STATUS of its
declared schema, `CU-040-*.cabol:214-225` + `:319-320`, W1-r2 ACCEPT).

**Consequence.** Under the artifact's own ABI the continuing output's inline
datum must be the same relocated six-field shape (the next spend decodes it
through this same AUCTION-DATUM boundary). Field 0 of that datum is SELLER — a
bytestring Data, not a Constr — so the immediately following
`CALL "data-constr-field-bytes" USING WS-OUT-BID 1` (`:295-297`) executes
`PUnConstrData` on BData and aborts at runtime (helper behavior per the
artifact's own banner `:100-103`: "tag and field-type mismatches abort"). Every
NewBid that reaches this leg therefore rejects. The source's central state
transition — "A correct new datum is produced, containing the new highest bid"
(`AuctionValidator.hs:121-122`, `correctOutput` `:156-184`) — is unreachable.
(The alternative reading — that the authors intended the continuing datum to be
a bare `Constr 0 [Bid]` — instead contradicts their own relocation disclosure
and bricks the UTXO at the next spend's boundary decode; broken either way.)

**Consequence, net relation.** The banner (`:108-118`) and LIMITATIONS.md
(cabol section, line 38) both claim the net acceptance relation is "neither
weaker nor stronger". As implemented the NewBid path accepts nothing the source
accepts: the artifact is **strictly stronger** on that path (only the
close-with-no-bids Payout transition remains live). The claim is false and the
defect has no LIMITATIONS entry — class 1 ("missing, altered … without a
limitations entry").

**Exact corrections for the revise lane.**

1. `USING WS-OWN-HASH 0` → `USING WS-OWN-HASH 5` (`:293`) so the probe returns
   HIGHEST-BID of the continuing inline datum.
2. Unwrap the Maybe before comparing: field 5 is `Maybe Bid` = `Constr 0 [Bid]`
   | `Constr 1 []`. The source requires `Just bid'` with `bid == bid'` and
   traceErrors on `Nothing` (`AuctionValidator.hs:160-166`). Add the same tag
   gate the artifact already uses elsewhere (`data-constr-tag` == 0, cf.
   `:219-225`), then one more hop — `CALL "data-constr-field-data" USING
   <maybe-var> 0 RETURNING <bid-var>` — and apply the existing field-wise
   pkh/amount comparison to `<bid-var>` fields 1 and 2 (the Bid Eq at
   `AuctionValidator.hs:54-60`, address field 0 ignored — that part of the
   current code is faithful once aimed at the right Constr).
3. Close or disclose the datum-param mutation vector the relocation introduces:
   the source's AuctionParams are script-immutable (`liftCode` application,
   `:228-233`); under datum relocation a bidder constructs the continuing datum
   and could rewrite fields 0-4 (e.g. SELLER to themselves, END-TIME later).
   The faithful spelling is to also read the continuing datum's fields 0-4 and
   require them equal to the spending datum's (bytes fields via
   `read-output-datum-field-bytes` + `FUNCTION EQUALS-BYTES`, int/time fields
   via `read-output-datum-field-int` + word relationals — all shipped,
   `src/cps/transform.ml:3570-3600`); if any field proves unspellable
   (TOKEN-NAME is declared `USAGE DATA`), record that field as an unchecked
   deviation in LIMITATIONS.md instead of inventing a form (CBL-25/CBL-26).
4. Correct the net-acceptance-relation sentence in the banner (`:108-118`) and
   LIMITATIONS.md (cabol section) to describe the relation the corrected
   artifact actually implements, per CBL-28 ("Every LIMITATIONS language
   section must state the net acceptance relation against the source").

## F-2 (class 1 recording, minor) — cabol LIMITATIONS omits the scaffolding note all four siblings record

The adabasic (line 24), cardalog (line 57), karda (line 76) and pascard
(line 94) sections of the unit's LIMITATIONS.md each record that the source's
untyped wrapper + compiled-code application (`AuctionValidator.hs:216-233`) and
the trailing `PlutusTx.asData` demo block (`Bid'`/`AuctionRedeemer'`,
`:235-256`) carry no validator policy and are untranslated. The cabol section
(lines 32-41) has no such entry. Non-policy content, so not a fidelity break —
but the unit should tell one story across languages (pilot-t17 §4b consistency
principle). Correction: add the one-line scaffolding note to the cabol section.

## O-1 (observation, non-blocking) — VERIFICATION.md diagnostic truncated mid-token

The cabol diagnostic line ends "Did you me" (VERIFICATION.md:21) where the real
output continues "Did you mean 'IF'?". The required evidence — command, exit 1,
mechanical state `parse-rejected-route-prelock`, and the first diagnostic line
`…:167:36: …:167:36: Syntax error` — is present and exact; the truncation is
cosmetic. No finding.

## O-2 (observation, non-blocking) — "rejects exactly the late bids" holds for closed bounds; one-tick divergence on open bounds is pinned helper behavior

`CALL "tx-valid-to"` returns the closure-adjusted effective inclusive upper
endpoint (raw finite bound, −1 when strict — `src/cps/transform_v3_helpers.ml:2099-2127`),
so `IF WS-VALID-TO IS GREATER THAN END-TIME` (`:278-281`) is exactly the
source's `to endTime contains txInfoValidRange` (`AuctionValidator.hs:136-137`)
for **closed** bounds — the only bounds a ledger-supplied script context
carries. On a hypothetical open upper bound `endTime+1` the adjusted endpoint
accepts where raw Plutus `contains` (bound `<=` on `(value, closure)` pairs)
rejects. The mirror remark applies to the payout fence. This reading is the
shipped helper behavior and the CU-154-pinned campaign mapping (CBL-27: the
boundary reading is pinned by the helper, never re-judged per cell), so it is
recorded here as an observation, not a finding; the revise lane may add one
LIMITATIONS line for completeness but is not required to. I could not verify
the ledger's bound-closure translation from local sources (the corpus checkout
vendors no plutus-ledger-api); the "closed-only on-chain" premise is reasoned,
not locally re-derived.

## O-3 (observation, non-blocking) — header date vs SOURCE.md date

The artifact header carries `date: 2026-09-24` / `DATE-WRITTEN. "2026-09-24".`
(the lane's authoring date); SOURCE.md records `Translation date: 2026-09-26`
(the W2 authoring-gate date, matching VERIFICATION.md's `date: 2026-09-26 (W2
authoring gate)`). Both dates are recorded with distinct, consistent roles; the
A1 header field is present. No finding.

## What was verified and found clean (per-class evidence)

**Class 2 — surface legality.** Every form is authority-sanctioned:
- Locked tagged LINKAGE mirrors LOCK byte-structure: `01 SCRIPT-CONTEXT USAGE
  DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / 16 positional TxInfo fields
  with `03 FILLER USAGE DATA. *>` skips / `TIME-RANGE USAGE POSIX-TIME-RANGE.` /
  `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` / `02 REDEEMER
  USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.` / `SPENDING-REF TAG 0`
  with `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` / datum
  `TAG 0 OPTIONAL` (artifact `:167-205` vs `test/family/locked_fc01/family_vesting_claim.cabol:10-43`).
- No `SCRIPT-PURPOSE.` on the tagged-linkage artifact — correct per CBL-04/LD-C3;
  purpose stated as `* purpose: spending` (`:8`) with the TAG 1 declaration.
- All eight CALL spellings are shipped intrinsics: `value-paid-to-pubkey`
  (`src/cps/transform.ml:3570`), `tx-valid-to` (`:3572`),
  `count-tx-outputs-at-script` (`src/cps/transform_v3_helpers.ml:2821`),
  `sum-output-value-at-script` (`src/cps/transform.ml:1512,1535`),
  `read-output-datum-field-data` (`:3585`), `data-constr-tag` /
  `data-constr-field-bytes` / `data-constr-field-int` (`:3597-3599`).
- `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0 (WS-NEW-BID)` /
  `WHEN CONSTR 1 ()` / `WHEN OTHER` (`:214-386`): CBL-15 form; empty binds have
  accepted campaign precedent (CU-005 cabol `:119,129`, pilot-r1 ACCEPT,
  a6_confirmed true); binding a payload into a `USAGE DATA` target is
  explicitly compiler-sanctioned ("Each bind's leaf type comes from its
  declared PIC … no-op for MAP-OF / data-bound names",
  `src/common/ast.ml:193-198`), and the bind arities match the source tags
  (NewBid = Constr 0 [Bid] → 1 bind; Payout = Constr 1 [] → 0 binds).
- `EVALUATE MATCHING HIGHEST-BID OF AUCTION-DATUM` (`:234,337`): the CU-006
  idiom (`CU-006-*.cabol:196` `EVALUATE MATCHING HIGHEST-BIDDER OF
  AUCTION-DATUM`), qualified reference per CBL-12/GRAMMAR §6.
- `IF AUCTION-DATUM IS NOT OMITTED` (`:213`) = LOCK:47; `VALIDATE TIME-RANGE OF
  TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER END-TIME OF AUCTION-DATUM`
  (`:330-331`) = LOCK:50-51; `IF NOT FUNCTION EQUALS-BYTES(...)` (`:301-302`):
  `NOT <condition>` and `FUNCTION f(args)` are both grammar conditions
  ("CABOL - Formal Grammar Specification.md":167-169), `EQUALS-BYTES` in the
  §6 catalogue (`:210`) with accepted campaign precedent (CU-040 cabol, W1-r2
  ACCEPT).
- No invented syntax, no imports/COPY, no embedded UPLC, no host-language paths
  (A3/A7, CBL-24/25). `TO_BE_FILLED_BY_COMPILER`-style placeholder spelled as
  sanctioned: `WS-OWN-HASH PIC X(28) VALUE SPACES` (`:132-133`) per CBL-30(3)
  (CU-084 r2-verified pattern), disclosed.

**Class 3 — idiomaticity.** Conforms to CBL-01..CBL-24: four divisions in fixed
order closed by `END CONTRACT CU-123-PLINTH-AUCTION.` (`:391`); col-8 division
headers, col-7 `*` comments, `*>` inline tails (CBL-02/23); provenance banner
(CBL-03) documenting datum/redeemer Constr tags (CBL-15); `CONTRACT-ID.
CU-123-PLINTH-AUCTION.` unit-derived, paragraph `VALIDATE-AUCTION` verb-noun
(CBL-20); `WS-` scratch in WORKING-STORAGE only (CBL-21); PIC conventions
X(28)/X(32)/S9(18) COMP-5/POSIX-TIME per CBL-22; word relationals throughout,
no C-family operators (CBL-13); every EVALUATE has WHEN OTHER with a distinct
REJECT literal (CBL-14/07); `ACCEPT` last (`:387`). No `EVALUATE TRUE`, no
PERFORM needed (probe intrinsics replace iteration — the shipped V3 catalogue,
matching the banner's expressibility basis `:54-57`).

**Class 4 — honesty.** Audited every testable claim; none fabricated:
- VERIFICATION.md cabol block reproduced byte-for-byte (see Checks run, #3).
- Banner line citations verified against the source: AuctionParams (20-33) ✓,
  datum Maybe Bid (62-72) ✓, redeemer tags (78-82) ✓, Bid fields/Eq (40-60) ✓,
  NewBid conditions (111-123) ✓, sufficientBid (132-135) ✓, validBidTime
  (136-137) ✓, refundsPreviousHighestBid (138-149) ✓, correctOutput (156-184) ✓,
  Payout (124-131) ✓, validPayoutTime (185-186) ✓, sellerGetsHighestBid
  (188-199) ✓, highestBidderGetsAsset (201-214) ✓, SpendingScript datum gate
  (104-109) ✓, traceError paths (166-172) ✓.
- "The source checks no signature on bids" ✓ — `grep -n "txInfoSignatories|
  signator" AuctionValidator.hs` exits 1 (no matches); artifact adds none (A2).
- Disclosed deviations are real: `value-paid-to-pubkey` does sum the total paid
  to pubkey-credential outputs only (helper doc
  `src/cps/transform_v3_helpers.ml:993-1012`), matching the LIMITATIONS proxy
  disclosure and the source's `toPubKeyHash … == Just _`; the WS-OWN-HASH
  placeholder, untyped-payload corner, and non-finite-bound abort are all as
  recorded. Lane-cited helper locations verified: value-paid-to-pubkey ~993 ✓,
  tx-valid-from/to ~2099 ✓, read-output-datum-field ~4553 ✓ (the count
  citation "~1669/2891" approximates the inputs variant doc `:1669` and the
  outputs implementation `:2889-2895`; tilde-marked, substantially right).
- The one inaccurate claim — the net-relation sentence — rides on the F-1
  implementation defect and is corrected by it; per the campaign's own
  precedent (pilot-t17 §5, codified in CBL-28, where a false net-relation
  claim was repaired by REVISE with the forced sentence) this is REVISE
  material, not the fabricated/dishonest evidence that REJECT names.

**Class 5 — license/provenance.** Header carries all A1 fields: unit-id
CU-123-plinth-template-auction, corpus-row CC-0123, source-repo
IntersectMBO/plinth-template, source-commit af68a89b…, source-path
template/src/AuctionValidator.hs, source-sha256 c5a113cb… (re-verified),
license Apache-2.0 (matches the corpus row), purpose spending, base-commit
2c2700dcc…, date, lane w2-cu-0123-cabol, reviewer `queued` (correct for a
first review round; CBL-30(1)). Lane-id format matches the wave-wide W2
convention (siblings: w2-cu-0135/0136/0149/0152-cabol). SOURCE.md agrees on
every field. Apache-2.0 needs no GPL/AGPL decision (A8).

**Class 6 — parse evidence.** VERIFICATION.md records the command, exit 1,
mechanical state `parse-rejected-route-prelock`, and the first diagnostic line
`…cabol:167:36: …cabol:167:36: Syntax error`. Reproduced this session (Checks
run #3): identical exit, line:col and `Error: Unknown keyword '0'` at
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the exact LOCK behavior the style
guide's A6 caveat documents (`sections/cabol.md:21-37`). The rejected forms are
the sanctioned locked surface (CBL-09/12/17/18), so this is
accepted-pending-route evidence, not a defect. **a6_confirmed: true** — (a)
every locked-surface form used is authority-sanctioned (class-2 evidence
above) and (b) the parse failure is reproduced and logged.

## Checks run (this session)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.cabol`
   → `010f584019228dd36022c25ba003bb4f14b3fb836486715602d80519d42498f8` ✓ matches the ask's pin.
2. `shasum -a 256 …/repositories/IntersectMBO/plinth-template/af68a89b968f/template/src/AuctionValidator.hs`
   → `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` ✓ matches the expected source hash.
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.cabol`
   (from `/Users/angerman/Projects/zw3rk/cabol`) → **exit 1**; output:
   `…cabol:167:36: …cabol:167:36: Syntax error | 167 |  01 SCRIPT-CONTEXT
   USAGE DATA TAG 0. | ^ | Error: Unknown keyword '0' | Did you mean 'IF'?`
   — reproduces VERIFICATION.md's recorded gate exactly.
4. `grep -rn` for each CALL spelling in `src/` → all eight shipped
   (`src/cps/transform.ml:3570-3600`, `src/cps/transform_v3_helpers.ml:2821`).
5. `grep -n "txInfoSignatories\|signator" AuctionValidator.hs` → exit 1 (no
   signature checks in source) — banner claim verified.
6. Read in full: the artifact; the corpus source (257 lines); the unit's
   SOURCE.md / LIMITATIONS.md / VERIFICATION.md; the rubric; the style guide
   (`sections/cabol.md`); the locked fixture `test/family/locked_fc01/family_vesting_claim.cabol`;
   FC05 `ref.cabol` (WHEN CONSTR per-arm binds); CU-006/CU-040 cabol artifacts
   (flagged-idiom precedents); the CU-040 cabol W1-r2 dossier (ACCEPT,
   a6_confirmed true) and CU-005 cabol pilot-r1 dossier (ACCEPT).
7. Read compiler evidence: `src/common/ast.ml:182-198,265-271` (EVALUATE
   MATCHING + data-bound bind no-op); `src/cps/transform.ml:2690-2713,3349-3372,
   3570-3600` (intrinsic catalogue); `src/cps/transform_v3_helpers.ml:993-1012,
   2099-2173, 4553-4627` (value-paid-to-pubkey, tx-valid-to closure adjustment,
   read-output-datum-field datum-Constr indexing).
8. Grammar checks: "CABOL - Formal Grammar Specification.md":165-181
   (conditions incl. `NOT <condition>`, `FUNCTION f(args)`) and :210
   (EQUALS-BYTES catalogue entry).
9. Wave-convention census: `grep -h "lane:|reviewer:"` over W2 sibling cabol
   headers (CU-135/CU-136/CU-149/CU-152) → same `w2-cu-NNNN-cabol` lane format
   and `queued` reviewer token.

## What I did NOT check

- No `dune build` / `make` (prohibited by the ask); the prebuilt
  `_build/install/default/bin/cabol` was used and worked — no stale-executable
  situation arose.
- No UPLC generation or semantic execution: the field-index analysis (F-1)
  rests on the compiler source (`transform_v3_helpers.ml:4553-4623`) and the
  artifact's own declarations, not on a run of the compiled validator.
- The ledger's validity-bound closure translation (open bounds unreachable
  on-chain) is reasoned, not locally re-derived — no vendored plutus-ledger-api
  in the corpus checkout (O-2).
- Campaign ledgers (units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md)
  were not read; wave conventions were established from sibling artifact
  headers instead. No ledger or artifact file was modified.
- The unit's other four language artifacts are not under review here; their
  LIMITATIONS sections were read only for cross-language consistency (F-2).

## Reviewer identity

model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — dispatched as the W2-round-1 senior reviewer per the user's
2026-09-24 third review-provider substitution (CLAUDE.md). Review date per the
campaign ask: 2026-09-22. Independent of the authoring lane; verdict formed
from the artifact, the corpus source of record and the cited authorities only.
