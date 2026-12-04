# REVIEW — CU-123-plinth-template-auction x cabol (W2 RE-REVIEW round 2, final round, campaign plan L-5)

**VERDICT: ACCEPT** (coverage **accepted-pending-route**; **a6_confirmed: true**) —
every round-1 blocking correction (F-1 items 1-4, F-2) is applied in the revised
artifact exactly as prescribed, the revise delta introduces no new defect, and
all six rubric classes pass on the revised bytes. The NewBid state transition is
now live and faithful to `correctOutput` (AuctionValidator.hs:156-184); the
net-acceptance-relation claim now describes the artifact as implemented. Parse
evidence reproduced this session: exit 1 at `:185:36` on the sanctioned locked
TAG 0 declaration (pre-lock route), matching VERIFICATION.md exactly.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.cabol`
- Artifact sha256 (revised): `db4834ef79ac8ca2e465c5a133902f2bf689b926aa70e565c7c47e42a4e89664` — matches the ask's pin; re-verified this session with `shasum -a 256`. Round-1 reviewed bytes were `010f5840…` (round-1 SHA256SUMS); the change is the revise.
- Round-1 dossier: `reviews/w2-r1/CU-123-plinth-template-auction-cabol/REVIEW.md` (VERDICT REVISE, F-1 blocking + F-2 minor), read in full this session.
- Corpus row: CC-0123 (Plinth template auction), category Auction, license Apache-2.0.
- Source of record: `IntersectMBO/plinth-template` @ `af68a89b968f5978758047f6da855ba57553f447`, `template/src/AuctionValidator.hs`, sha256 `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` (round-1 pinned; the relevant regions :100-135, :150-235 re-read this session from the same pinned checkout).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-26 per the campaign ask. Never the author; no translator self-report consulted; SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as claims.

## Class scores (revised artifact)

| # | Class | Result | Findings |
|---|-------|--------|----------|
| 1 | Fidelity (blocking) | PASS | — (R-1 observation only) |
| 2 | Surface legality (blocking) | PASS | — |
| 3 | Idiomaticity (quality) | PASS | — |
| 4 | Honesty (blocking) | PASS | — |
| 5 | License/provenance (blocking) | PASS | — |
| 6 | Parse evidence (blocking) | PASS | reproduced exactly; a6_confirmed true |

## Round-1 correction verification (per item, against the revised bytes)

The revise delta was isolated with `git diff c7aa7641c 811403f23` (W2 authoring →
W2 revise round 1): the cabol artifact delta touches only the banner's
deviation/net-relation paragraphs, the WS-CONTINUING scratch group, the
correctOutput comment, and the NewBid correctOutput block; LIMITATIONS.md's
cabal section gains the mutation-vector/field-5/net-relation rewrites plus the
scaffolding line; VERIFICATION.md regenerates the cabol diagnostic to `:185:36`.
Nothing the round-1 review passed was otherwise altered.

**F-1.1 — field index 0 → 5. APPLIED.**
`CALL "read-output-datum-field-data" USING WS-OWN-HASH 5 RETURNING WS-OUT-MAYBE`
(artifact `:352-354`). The helper returns "field [field_idx] of the inner Data
Constr" of the first output at the hash (`src/cps/transform_v3_helpers.ml:4553-4560`,
`access_field_at inline_flds field_idx` at `:4623`; re-read this session), so
index 5 is HIGHEST-BID of the six-field relocated datum declared at `:214-223`
— the field round-1 showed was missed.

**F-1.2 — Maybe unwrap before comparison. APPLIED, exactly as prescribed.**
`data-constr-tag` on WS-OUT-MAYBE with `IF WS-OUT-TAG IS NOT EQUAL TO 0` →
REJECT "OUTPUT DATUM HAS NO HIGHEST BID" (`:355-361`) — the source's
"expected Just Bid, got Nothing" traceError (:165-166, re-verified in the
source read); then `CALL "data-constr-field-data" USING WS-OUT-MAYBE 0
RETURNING WS-OUT-BID` (`:362-364`); then the field-wise pkh/amount comparison
of WS-OUT-BID fields 1 and 2 against WS-NEW-PKH / WS-NEW-AMT (`:365-379`) —
the source Bid Eq (:54-60, address ignored), aimed at the correct Constr. The
source's `correctOutput` (`case getContinuingOutputs ctx of [o] -> …`,
`Just (AuctionDatum (Just bid'))` + `bid PlutusTx.== bid'`, traceError paths
for Nothing/hash/missing datum, lovelace == bAmount && valueOf cs tn == 1 —
AuctionValidator.hs:156-184, re-read this session) is now reachable and
faithfully implemented, including the unchanged census == 1, lovelace and
token-quantity legs (`:312-318`, `:380-396`).

**F-1.3 — datum-param mutation vector. CLOSED on the checkable fields, disclosed on the rest.**
Fields 0 (SELLER) and 1 (CURRENCY-SYMBOL): `read-output-datum-field-bytes` +
`IF NOT FUNCTION EQUALS-BYTES(…, SELLER/CURRENCY-SYMBOL OF AUCTION-DATUM)` →
REJECT (`:319-335`). Fields 3 (MIN-BID) and 4 (END-TIME):
`read-output-datum-field-int` + word relationals vs `MIN-BID / END-TIME OF
AUCTION-DATUM` (`:336-351`). This recovers the source's script-immutability of
AuctionParams (`unsafeApplyCode … liftCode plcVersion110 params`,
AuctionValidator.hs:228-233, re-read this session). Field 2 (TOKEN-NAME,
declared `USAGE DATA`, `:218`) is left UNCHECKED and disclosed — banner
`:106-107`, correctOutput comment `:305-308`, LIMITATIONS.md cabol line 35 —
which is exactly the correction's prescribed fallback ("record that field as an
unchecked deviation in LIMITATIONS.md instead of inventing a form"). The
disclosure's premise is verified: the grammar FUNCTION catalogue
(`docs/CABOL - Formal Grammar Specification.md:203-216`, read this session)
contains no DATA-equality entry, so no sanctioned spelling exists (CBL-25/CBL-26).

**F-1.4 — net-acceptance-relation sentence. CORRECTED in both places.**
Banner `:116-130` and LIMITATIONS.md cabol line 39 now state the relation the
corrected artifact implements: strengthened by the reject-only probes (census,
WS-OWN-HASH placeholder, runtime aborts) and by the continuing datum's
parameter-equality probes (fields 0, 1, 3, 4), weakened by the total-paid
proxies, the untyped bid-payload corner, and the unchecked TOKEN-NAME field —
"neither weaker nor stronger" with both sides itemized. Accurate as
implemented: the round-1 falsity (NewBid strictly stronger because the path was
dead) is gone; the NewBid path now accepts exactly the source-shaped bids.

**F-2 — scaffolding note. APPLIED.**
LIMITATIONS.md cabol line 40: "Haskell scaffolding carries no validator policy
and is untranslated: the untyped wrapper + compiled-code application
(AuctionValidator.hs:216-233) and the trailing PlutusTx.asData demo block
(Bid'/AuctionRedeemer', :235-256)." Matches the four siblings' entries and the
source (the `auctionUntypedValidator`/`auctionValidatorScript` block and the
trailing `PlutusTx.asData` were re-read this session). One story across the unit.

## R-1 (observation, non-blocking) — inner unwrapped Bid carries no constr-tag gate

The Bid hopped out of the Just (`:362-364`) is read at fields 1/2 without a
tag check on WS-OUT-BID itself; a wrong-tag Constr with pkh/amount at fields
1/2 would pass where the source's `fromBuiltinData` on `Bid` would fail. This
lies inside the already-disclosed "untyped bid-payload corner" weakener (banner
`:108-114`; LIMITATIONS line 37; the net-relation sentence's weakener list),
and round-1's correction 2 prescribed the Maybe-level tag gate only. Recorded
for completeness; no finding.

## What was verified and found clean (per-class evidence, revised artifact)

**Class 1 — fidelity.** Beyond the correction verification above: the revise
delta re-scored clean. sufficientBid (`amt > amt'` / `amt >= apMinBid`,
source :132-135) still maps to `IS NOT GREATER THAN` / `IS LESS THAN` rejects
(`:267-288`); validBidTime and the refund/Payout legs are byte-identical to the
round-1-passed state (git diff). Line citations in the new prose re-verified:
:156-184 correctOutput, :165-166 Nothing traceError, :169-172 decode/hash/missing
traceErrors, :228-233 param application, :54-60 Bid Eq — all against the source
read this session.

**Class 2 — surface legality.** Every form the revise introduced is shipped
and sanctioned: `read-output-datum-field-int` / `-bytes` / `-data`
(`src/cps/transform.ml:3583-3585`, grep this session), `data-constr-tag` /
`data-constr-field-data` / `data-constr-field-bytes` (`:3597-3600`),
`count-tx-outputs-at-script` (`:3575`), `sum-output-value-at-script` (`:3582`),
`value-paid-to-pubkey` (`:3570`), `tx-valid-to` (`:3572`); `FUNCTION
EQUALS-BYTES` in the grammar catalogue (`docs/CABOL - Formal Grammar
Specification.md:210`) with accepted campaign precedent (CU-040 cabol, W1-r2
ACCEPT, cited by round 1). New WS-CONTINUING fields are plain PIC X(28)/S9(18)
COMP-5/USAGE DATA scratch (CBL-21). The locked tagged LINKAGE (`:185-223`) is
unchanged from the round-1-passed LOCK mirror. No invented syntax, no
COPY/imports, no embedded UPLC, no host-language paths.

**Class 3 — idiomaticity.** The new block keeps the house style round-1 scored
PASS: scratch only in WORKING-STORAGE, word relationals, one distinct
`REJECT BECAUSE` literal per check, col-7 `*` comments with source-line
citations, EVALUATE/WHEN OTHER totality untouched. Conforms to CBL-01..CBL-24.

**Class 4 — honesty.** The round-1 false net-relation claim is corrected in
banner and LIMITATIONS (F-1.4). New claims are all testable and true: the
"no DATA-EQUALS FUNCTION entry" premise (grammar :203-216, verified);
TOKEN-NAME unchecked is disclosed in three consistent places rather than
silently dropped; VERIFICATION.md (`date: 2026-09-26 (regenerated after W2
revise round 1)`) reproduces byte-for-byte against my own run (Checks run #3),
including the same cosmetic "Did you me" truncation round-1 recorded as O-1
(non-blocking). No fabricated evidence.

**Class 5 — license/provenance.** Header block unchanged and complete (A1):
unit-id, corpus-row CC-0123, source-repo/-commit/-path/-sha256 (sha matches the
round-1 pin), license Apache-2.0, purpose spending, base-commit, date, lane
`w2-cu-0123-cabol`, reviewer `queued` (correct — this round-2 review is the
pending senior review). Apache-2.0 needs no GPL/AGPL decision (A8). SOURCE.md
agrees on every field.

**Class 6 — parse evidence.** Reproduced this session (Checks run #3): exit 1,
first diagnostic line
`…cabol:185:36: …cabol:185:36: Syntax error`, `Error: Unknown keyword '0'` at
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — exactly VERIFICATION.md's recorded
command, exit, mechanical state `parse-rejected-route-prelock` and first
diagnostic line (the line moved 167→185 with the banner growth; VERIFICATION.md
was regenerated accordingly). The rejected forms are the sanctioned locked
surface (TAG 0/TAG 1 declarations mirroring
`test/family/locked_fc01/family_vesting_claim.cabol:10-43`; CBL-09/12/17/18; the
style guide's A6 caveat `sections/cabol.md:21-37` as round-1 cited).
**a6_confirmed: true** — (a) every locked-surface form is authority-sanctioned
and (b) the failure is reproduced and logged. Coverage: accepted-pending-route.

## Checks run (this session)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.cabol`
   → `db4834ef79ac8ca2e465c5a133902f2bf689b926aa70e565c7c47e42a4e89664` ✓ matches the ask's pin.
2. Read in full: the round-1 dossier REVIEW.md + SHA256SUMS (as-reviewed bytes
   `010f5840…` confirmed superseded by the revise); the revised artifact (461
   lines); the unit's SOURCE.md / LIMITATIONS.md / VERIFICATION.md; the rubric
   (`REVIEW-RUBRIC.md`).
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.cabol`
   (from `/Users/angerman/Projects/zw3rk/cabol`) → **exit 1**; output:
   `…cabol:185:36: …cabol:185:36: Syntax error | 185 | 01 SCRIPT-CONTEXT USAGE
   DATA TAG 0. | ^ | Error: Unknown keyword '0' | Did you mean 'IF'?` —
   reproduces VERIFICATION.md's recorded gate exactly (command named by the ask).
4. `git diff c7aa7641c 811403f23 -- <unit dir>` (read-only) — isolated the
   revise delta: artifact (+88/−18 region confined to banner, WS-CONTINUING,
   correctOutput comment and NewBid correctOutput block), LIMITATIONS cabol
   section (mutation-vector/field-5/net-relation rewrites + scaffolding line),
   VERIFICATION cabol diagnostic (167:36 → 185:36); the other four language
   artifacts' deltas are not under review here.
5. `grep -n` for all twelve CALL spellings in `src/cps/transform.ml` /
   `src/cps/transform_v3_helpers.ml` → all shipped (catalogue
   `transform.ml:3570-3600`; `count-tx-outputs-at-script` also :1397/:1639).
6. Re-read source regions from the pinned corpus checkout
   (`sed -n '100,135p;150,235p' AuctionValidator.hs`): sufficientBid :132-135,
   correctOutput :156-184 (incl. :165-166 and :169-172 traceError paths),
   validPayoutTime :185-186, sellerGetsHighestBid :188-199,
   highestBidderGetsAsset :201-214, untyped wrapper + `liftCode` application
   :216-233, trailing `PlutusTx.asData` block.
7. `sed -n '4545,4565p;4615,4630p' src/cps/transform_v3_helpers.ml` — confirmed
   `read-output-datum-field-*` returns field `field_idx` of the inner datum
   Constr (positional, `access_field_at inline_flds field_idx` :4623).
8. `grep -n "EQUALS" docs/CABOL - Formal Grammar Specification.md` +
   `sed -n '200,220p'` — FUNCTION catalogue :203-216 has EQUALS-BYTES (:210) and
   no DATA-equality entry; the TOKEN-NAME-unchecked disclosure's premise holds.

## What I did NOT check

- No `dune build` / `make` (prohibited by the ask); the prebuilt
  `_build/install/default/bin/cabol` was used and worked.
- No UPLC generation or semantic execution of the validator; correctness of the
  new probe composition rests on the compiler source and the artifact's own
  declarations, as in round 1.
- The corpus source sha256 was not re-hashed this session (round-1 pinned it in
  its SHA256SUMS from the same checkout; the regions re-read this session came
  from that checkout and match every claim audited).
- Campaign ledgers not read (hard law); no ledger, artifact, or unit file was
  modified — this dossier directory is the only write.
- The unit's other four language artifacts are not under review here; their
  LIMITATIONS sections were read only for cross-language consistency of the
  F-2 scaffolding note.

## Reviewer identity

model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — dispatched as the W2-round-2 senior reviewer per the user's
2026-09-24 third review-provider substitution (CLAUDE.md). Review date per the
campaign ask: 2026-09-26. Independent of the authoring lane and of the round-1
reviewer instance; verdict formed from the round-1 dossier, the revised
artifact, the corpus source of record and the cited authorities only.
