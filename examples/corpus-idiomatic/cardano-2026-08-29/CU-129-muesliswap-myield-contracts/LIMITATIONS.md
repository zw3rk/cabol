# LIMITATIONS — CU-129-muesliswap-myield-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the Wave 3a strictly-stronger corners are retired. The mint map is walked for the FIRST own-policy entry (Map.lookup, Minting.hs:99): its token map must hold exactly one token named MYIELD (97-102), and n is that quantity, which may be zero (a {(MYIELD, 0)} entry is a valid zero-mint that takes the mint arm: owner signature plus the deadline, 87-90). Duplicate own-policy keys follow the first entry. Entries under other policies are invisible.
- Burn (n < 0, :86): owner signature only, any validity range. Mint or zero-mint (n >= 0, :87-90): owner signature and `after mpDeadline (txInfoValidRange info)`. The pinned MintingParams (token name MYIELD, owner key, deadline 1661612400000) are VALUE literals because the source lifts them as compile-time constants; the redeemer is ignored (:85); the own symbol is the minting ScriptInfo payload; non-minting purposes reject (:94).
- Deadline leg: the validity range's upper extended bound is read as raw Data. Finite goes through `CALL "tx-valid-to"` (effective inclusive upper: closed u is u, open u is u - 1) and must be strictly below the deadline (closed upper D fails, open upper D passes, D - 1 passes); PosInf rejects; NegInf (the degenerate empty range) passes, as the source's raw bound comparison does. The former fail-closed NegInf corner is exact now. The Plutus V1 `after` mapping (upperBound h > t, closed deadline bound ranking above an open one) was derived at translation time from the repo's pinned Interval.hs.
- Net acceptance relation: FAITHFUL. The 21-row original-wire battery (8 accepts, 13 rejects, approved pluc, default and -O1) matches the original verdict on every row, including the zero-mint, NegInf-upper and duplicate-key corners; zero disclosed gap rows. The Plutonomy optimizer is a semantics-preserving rewrite of originalPolicy and is not modelled.

## pascard
- Lane w3d2 (FAITHFUL, Wave 3d-2 cross-language parity): the RECORDED-GAP refusal form and every dropped-leg bullet below are retired; all source legs are rendered over the compositional surface. The compile-time constants are written as constants (token name MYIELD 4d5949454c44, Minting.hs:59; owner a3f48e41...2274, :79; deadline 1661612400000, :80); the own policy is the ScriptInfo's (Minting.hs:94) and the redeemer is never read (row acc-mint-arbitrary-redeemer; Minting.hs:85). The nOfMYield census (Minting.hs:97-102) requires exactly one asset name under the own policy and that it is MYIELD (rows rej-mint-extra-name-under-own-policy, rej-mint-foreign-name-only, rej-burn-extra-burn-name, rej-mint-under-other-policy-only, rej-mint-empty); other policies are invisible (rows acc-mint-with-other-policy-entry, acc-burn-with-other-policy-entry). Burn (n < 0, Minting.hs:86) needs the owner signature only (rows acc-burn-owner-post-deadline, acc-burn-open-upper-posinf-validity, rej-burn-unsigned, rej-burn-wrong-signer). Mint (n >= 0, Minting.hs:87-90) needs the owner signature (rows acc-mint-owner-pre-deadline, acc-mint-owner-among-signers, rej-mint-unsigned-pre-deadline, rej-mint-wrong-signer) and `after mpDeadline (txInfoValidRange info)`, rendered exactly from the raw validity interval as deadline > upper-bound time, or equal with an open upper bound, and false for an unbounded upper end (rows acc-mint-upper-deadline-open, rej-mint-upper-deadline-closed, acc-mint-upper-deadline-minus-one-closed, rej-mint-upper-deadline-plus-one-open, rej-mint-post-deadline, rej-mint-upper-posinf, acc-mint-lower-neginf-upper-pre-deadline). A zero quantity takes the mint branch (rows acc-mint-zero-quantity-pre-deadline, rej-mint-zero-quantity-post-deadline). Any other purpose fails the Minting cast (row rej-spending-purpose-twin). Battery r37-batteries/CU-129.json value-proves 26/26 rows at default and -O1 with the pinned pluc (11 accepts, 15 rejects, zero disclosed divergences). The source original is absent from the pascard originals cache (fetch-failures.json); verdicts were read from the copy under /tmp/w3a/karda/originals whose sha256 matches SOURCE.md. Disclosed out-of-battery corner: PlutusTx decodes the whole ScriptContext eagerly (Minting.hs:92) while the artifact decodes the fields it reads (the validity range on both branches); a context malformed in another unread field is not instantiated.
- (retired form, superseded w3d2) Lane l88 r27 (batch E1, verified centrally):
- (retired form, superseded w3d2) RECORDED GAP: Fail-open (wrong-composition + post-deadline mints accept); located refusal, no artifact ships
- (retired form, superseded w3d2) Mint arm honest guard MintedCompositionIsSingletonMyield: the nOfMYield singleton-{MYIELD:1} composition pin (Minting.hs:97-102); no minted-asset composition spelling on the surface. [CAP:MINT]
- (retired form, superseded w3d2) Mint arm honest guard MintWindowClosesAtDeadline: the mpDeadline-after-validRange upper fence (Minting.hs:88); the EndsBefore view ships over per-instance literals (CU-136 precedent) with the datum-driven deadline unaddressable — entry renders an upper fence never.
- (retired form, superseded w3d2) Battery refs: CU-129.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-129.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- (retired form, superseded w3d2) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- (retired form, superseded w3d2) `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- (retired form, superseded w3d2) Minted-composition leg dropped (Minting.hs:97-102): the singleton {MYIELD: n} txInfoMint check needs Value algebra (PAS-15(12)) and a mint accessor (PAS-11 DON'T); fail-open on minted quantities and token composition under the own currency; MintsExactlyOne/AuthoritySpent deliberately not fabricated (CU-137 reasoning).
- (retired form, superseded w3d2) Burn/mint branch on sign of minted quantity (Minting.hs:86-90) inexpressible: the retired wording denied an if/then/else form (retired form, superseded r32) — the if-expression ships; no minted-quantity read exists (PAS-15(12)) [CAP:MINT]; only the common signedByOwner conjunct is carried, unconditionally and exactly.
- (retired form, superseded w3d2) Deadline leg dropped (Minting.hs:88): 'mpDeadline after txInfoValidRange' is an upper-bound fence (whole validity range strictly before 1661612400000; plutus Interval.hs:430-431); surface has only lower-bound StartsAtOrAfter/StartsAfter forms and no inversion operators (PAS-15(11); CU-138/CU-204 gap precedents) — mint residual fail-open in time; StartsAfter was NOT used (it would invert the fence).
- (retired form, superseded w3d2) Deadline literal 1661612400000 and token name 'MYIELD' (hex 4d5949454c44) carried in header prose only — both feed dropped legs; no dead consts fabricated (CU-128 convention; no TokenName/ByteString field type, PAS-15(10)).
- (retired form, superseded w3d2) Net acceptance relation: strictly weaker than the source — every source-accepted class (owner burns anytime; owner in-window singleton mints) is accepted; owner-signed out-of-window or arbitrary-composition mints are additionally accepted.
- (retired form, superseded w3d2) Parse gate not run: lane law bars running the parser/compiler; verification is controller-owned — artifact is route-register shell 2 (PAS-17.2), expected to parse per the guide's parse-gate note.
- License recorded verbatim as 'unknown' (corpus record empty; W7 user-ruling promotion disclosed in the header) — never invented or upgraded.

(retired form, superseded w3d2) Lane uncertainties for the reviewer: Decisive reading: Plutus `after t range` is an upper-bound fence (whole range strictly before t), grounded directly this session in the corpus-vendored plutus Interval.hs:430-431 (`after h (Interval _ t) = upperBound h > t`) and matching CU-138's mapping (.pascard:32-40); a reviewer reading `after` as 'range starts after t' would demand StartsAfter, which would invert the fence — the leg is recorded as a gap rather than guessed. Deadline 1661612400000 (ms) → 2022-08-27T15:00:00Z, computed this session. License is 'unknown' exactly as the work order pins (W7 user-ruling promotion, corpus record empty) — not inferred from the sibling MuesliSwap pool repo (GPL-3.0, different repo). Parse gate NOT run: lane law bars the parser/compiler; artifact is route-register shell 2, expected to parse per the guide's parse-gate note; controller verifies. Reviewer queued; never self-accepted.
- (retired form, superseded w3d2) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(owner const) under minting purpose. Verdict battery pairs-2.json CU-129-muesliswap-myield-contracts agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.
## adabasic

- Wave 3c-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Mint MINTING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap (mint-value projection) is retired. Result: FAITHFUL, 16 battery rows (5 accept/accept, 11 reject/reject, 0 disclosed; approved pluc, default and -O1).
- The mint shape (Minting.hs:97-102) is a `FOR EACH` over `Ctx.Mint` counting the own-policy entries and the own MYIELD entries and reading the quantity n; a burn (n < 0) needs the owner signature only (Minting.hs:86), a mint needs the owner signature and `VALIDITY_ENDS_BEFORE(Ctx.Validity, Deadline)` (Minting.hs:88). Token name, owner key hash and deadline are the source constants as `CONST` literals (Minting.hs:57-59, :79, :80); the own policy id is `Ctx.Subject`.
- Outside the battery: a zero-quantity MYIELD entry and duplicate own-policy keys are ledger-unreachable; the fence reads the effective upper bound, so an open upper D equals the source's closed D-1 and an unbounded upper end rejects, as in the source.

## karda

- Wave 3a (open-world re-expression): `PlutusV3.minting[`data; mintLogic]` over the SoA mint columns. The own policy id comes from the ScriptInfo; the MYIELD token name, owner key hash and deadline are the source's pinned constants (Minting.hs:59,79,80). The mint shape gate is stated as two row counts, `+/ tx.mint.pol = own` equals 1 and `+/ (tx.mint.pol = own) * tx.mint.tok = myield` equals 1, so the own-policy map is exactly the singleton {MYIELD -> n} (Minting.hs:97-102) and no zero-quantity foreign-name corner remains. Entries under other policies never affect the verdict. The v0.1.0 `PlutusV3.anyValidator` route no longer exists; this artifact replaces it.
- Net acceptance relation: burns (n < 0) need the owner signature only (Minting.hs:86); mints (n >= 0) need the owner signature and `tx.valid.before < deadline` (Minting.hs:87-88); the redeemer is discarded (Minting.hs:85). 21-row original-shaped battery, 10 original accepts, 11 original rejects, 21 MATCH, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## cardalog

- Minting-purpose head narrowing unattested on the locked surface - _ScriptInfo stand-in makes the head match every well-formed V3 purpose (strictly wider than the source's minting-only gate); purpose never swapped to spending_script (CU-203 recorded disposition)
- nOfMYield only-token well-formedness guard (mint value restricted to own symbol must be exactly {MYIELD: n}, else error, including the absent-ownSymbol-key error case; Minting.hs:97-102) unexpressible - no tx mint field (TxInfo field 4) or Value map lookup relation exists
- Burn/mint branch condition (sign of the minted amount n, :86/:88) unexpressible - reads the same gapped mint field; both branches collapse to their shared expressible signer conjunct in one clause (two identical clauses would break the semidet entry)
- after mpDeadline (txInfoValidRange info) fence (:88) unexpressible - no upper-bound validity relation on the locked surface at all (only lower-bound tx_validity_start/2 attested; CU-089 recorded gap); its pinned direction (validity range must end strictly before POSIXTime 1661612400000, i.e. minting is a pre-deadline window; burns exempt) is recorded but unreached
- mpTokenName (hex 4d5949454c44 = "MYIELD", :57-59) and mpDeadline (:80) have call sites only inside gapped legs - recorded in the header, no byte literal or fabricated call on the surface (CLG-10, CLG-19.3; CU-116 disposition)
- Net acceptance relation (CLG-17): weaker than the source - every source-accepted context is owner-signed and satisfies the clause; contexts with non-minting purpose, only-token-guard-violating mints, or post-deadline-ending ranges are also accepted; no source-accepted context is rejected
- Route: accepted-pending-route per A6 - this lane ran no builds, parsers, or compilers (work-order prohibition); the controller verifies the check route; sha256 of the source verified this session (0a376b47...f616, match)
- r31 REWRITE (lane 94 r31, B6): the whole validateMint is now rendered (minting_script/1 head, count + MYIELD pin, N <= -1 / N >= 0 sign split, tx_signer owner, tx_validity_end To <= D-1 fence). Battery CU-129-muesliswap-myield-contracts_battery.py: 16/16 rows match (5 accept, 11 reject), default and -O1. Class FAITHFUL. All five r30 gap bullets above are SUPERSEDED (minting head, mint field, sign split, upper-bound fence, and the MYIELD/deadline call sites are now expressed); the r30 A6 route note is retired (check rc=0, compiles dflt/-O1).

Lane uncertainties for the reviewer: License recorded exactly as the ask gives it (unknown) - this W7 row is a user-ruling promotion with an empty corpus license record; nothing invented or upgraded (disclosed per the ask). The pinned MuesliSwap repo's own 2022 plutus-ledger pin is not vendored in the corpus, so the `after` boundary reading is grounded on the corpus-vendored Plutus (IntersectMBO/plutus c3077e3665ff Interval.hs) plus era-matched plutus-apps usage (SimpleEscrow notLapsed; Escrow escrowDeadline-after/(deadline-1) before), not on the repo's own dependency source. The date field carries the wave-pinned 2026-09-30 from the ask; this session ran 2026-10-02. Reviewer stays queued - a senior review is pending; never self-accepted. Sibling .abas/.karda/.pascard files in the unit directory belong to parallel lanes; untouched.

## Controller unit-level reconciliation (H-4 consistency pass, 2026-10-05)

A single fresh-eyes cross-language pass (the T-31 pattern; read-only)
scored this unit's five cells together post-Q-R and recorded the
controller reconciliation the W7 reviews deferred:

- Subject consistent (the MYIELD owner-mint policy, purpose minting x5; the
decisive upper-bound fence independently derived and agreed in all five).
Rung split traces to census-recorded capability gaps for the owner-signer
leg (cabol decision-exact; pascard/cardalog expressible-subset with
fail-open residual; adabasic REJECT/karda no-entry), EXCEPT two
discretionary edges: adabasic set aside its ABA-24(3) datum-relocation
default and karda its KRD-19(3), citing the CU-128 posture, while
pascard/cardalog carried the leg by literal/typed fact. Both declines
are disclosed per cell with their CU-128 grounding; endorsed as
conservative (the declining cells are strictly stronger, never weaker).
- Ledger reality (sweep-qr-final-reverification.jsonl): 5/5 match the ledger (4 IMPROVE incl. cabol exact; karda HOLD
'empty-vector' — the comment-only artifact, an intentional recorded
posture, N-2 of the H-4 report).
- Disposition: SPLIT ENDORSED (capability-traced + two disclosed conservative edges);
harmonization declined — relaxing the two strict cells would weaken
reviewed accept sets; the capability gaps that forced the rest are
retired by the gap-closure stages and re-expression remains follow-on
work as recorded.

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The duplicate-keys corner sharpens with the landed probe law (R4-MO
  ship): the strict `map-value-of-key` reads the FIRST matching entry (the
  source's Map.lookup law, now named in the probe contract), so the
  lookup-vs-census divergence is precisely nameable as lookup-first (the
  probe) vs census-every-entry (the existing census probes) on
  non-canonical duplicate keys; ledger-canonical serializers emit unique
  keys (the bullet's own unreachable-corner note).
- No artifact byte change — correct posture (accepted row byte-frozen).

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=8 accepts=3/3 rejects=2/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-129-muesliswap-myield-contracts_battery.py.
- Disclosure: owner-signature leg only; deadline fence, only-token guard, minting-purpose narrowing dropped (3 disclosed rows)
