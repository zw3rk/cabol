# LIMITATIONS — CU-137-plutus-apps-use-case-currency

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- C0 exact-equality leg (Currency.hs:97-99) not restated: no deployment-time map construct, no enumeration of a Data-held token map (CU-104/CU-108 gap class), value-of-mint-asset needs a per-name operand (transform.ml:2672) — only presence + foreign-ban necessary fragments spelled (guards 1-2).
- C1 designated-output spend (Currency.hs:103-105) not restated: no spends-output CALL probe (src/cps/transform.ml dispatch table, base pin) and INSPECT input-outRef projection requires a SELECT UTXO-REFERENCE-bound constant (src/cps/transform_validate.ml:1184, the CU-020/CU-108 finding) — the parameterized ref is unspellable.
- Fail-closed reject-all posture (CBL-28(b), the CU-104/CU-095/CU-052 shape): artifact accepts nothing — strictly stronger than the source; no ACCEPT path by policy; guards 1-2 are never sufficient.
- Off-chain wallet code dropped as non-on-chain: mintContract (153-171), SimpleMPS (175-179), CurrencySchema (183-184), mintCurrency (187-193); its ref selection (getUnspentOutput, 161) is represented only by the declared placeholders.
- k==0 deployment corner (mintContract haddock 148-152): the source accepts a mint-nothing tx; guard 1 rejects it — subsumed by total rejection, noted for exactness.
- Amounts parameter (curAmounts, 64) declared as raw USAGE DATA with no initialization spelling — no map literal or map-holding PIC exists on the locked surface; deployment binding is a gap.
- Cross-language posture differs from the unit's pascard cell (which pinned C1 to a placeholder outref and dropped C0, 'neither weaker nor stronger'); both cells preserve purpose=minting; controller reconciles per unit (CBL-29).
- Source is Plutus V2 ScriptContext (Currency.hs:37,87); artifact declares the campaign's V3 16-field TxInfo surface — the standard family upgrade; the only read field (mint) is position 4 on both.
- traceIfFalse "C0"/"C1" failure labels have no trace form on this surface; replaced by distinct REJECT BECAUSE literals (CBL-07).
- Parse check not run (lanes never run parsers per the work order); locked-surface forms (USAGE DATA TAG, MAP-OF, PERFORM VARYING IN, CURRENT-POLICY-ID) are expected to be rejected by the pre-lock route per style-guide A6 — accepted-pending-route, controller verifies.

Lane uncertainties for the reviewer: Posture judgment: CU-108 (same wave, reviewed shape) ACCEPTed after expressible census legs, while CU-104 rejected-all for the same fragment class; I followed CU-104 because CU-137 has no exactly-spellable source leg (both legs are parameterized) and a residual ACCEPT would authorize unlimited arbitrary minting. This makes the cabol cell's net relation differ from the unit's pascard cell (placeholder-pinned C1, dropped C0, 'neither weaker nor stronger') — disclosed for controller reconciliation. Whether declaring the amounts parameter as an unbound WS USAGE DATA item satisfies CBL-30(3)'s 'never leave the parameter undeclared' is a reviewer call — no map VALUE spelling exists on this surface. Parse check NOT run (lane law forbids parser runs; controller verifies); locked-surface forms are expected pending-route per style-guide A6.

## pascard
- Lane l88 r27 (batch E1, verified centrally):
- RECORDED GAP: Fail-open (arbitrary/empty mints accept on placeholder spend alone); located refusal, no artifact ships
- Honest guard MintedValueEqualsExpected: the C0 exact-value leg on arbitrary amounts (Currency.hs:92-99); no minted-amount equality spelling (PAS-15(11)). C1 keeps AuthoritySpent with the disclosed designated-output reading. [CAP:MINT]
- Battery refs: CU-137.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-137.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- C0 exact-mint leg (expected == txInfoMint, Currency.hs:92-99) inexpressible: Value ops are PAS-15(12), mint-field accessor is a PAS-11 DON'T — the artifact does not check minted amounts or token names (fail-open on this leg). [CAP:MINT] [CAP:VALUE-SUM]
- OneShotCurrency (Currency.hs:60-71,109-113). Lifted parameter baked as the all-zero 64-hex txid + index 0 placeholder below (PAS-21.3); a deployment must substitute the actual output reference or every mint rejects. R4-P2 sharpening (2026-10-13): the PAS-26 channel does not reach this parameter — its consumer is the `Context.Tx.AuthoritySpent` mint leg, and that leg stays outside the PAS-26 consuming-leg set (SignedBy over PaymentKeyHash and StartsAtOrAfter over Integer only); the PAS-26 params line additionally refuses every non-Spending purpose (PASC-E2303, probe-measured: declared `purpose minting` + typed params → `2:8: the locked surface reads the spending datum, but the declared purpose is Minting`), and a raw-`Data` parameter applies through the sidecar yet stays unread (PASC-E2323). Named residual: the minting surface's TxOutRef-parameter consuming leg is missing; the artifact keeps the fail-closed placeholder instance.
- Net acceptance relation (PAS-19): neither weaker nor stronger than the source policy family — missing C0 weakens, C1 pinned to the placeholder reference strengthens.
- Source mints k token names with per-name amounts, k may be 0 (Currency.hs:148-152); MintsExactlyOne() intentionally omitted: a one-token count is a non-source leg that would overconstrain every k != 1 instance.
- Off-chain half (mintContract, mintCurrency, 'Create native token' endpoint, Currency.hs:153-193) is wallet code with no on-chain form on this surface — untranslated.
- traceIfFalse 'C0' (Currency.hs:99) and traceIfFalse 'C1' (Currency.hs:104-105) dropped — no trace form on this surface; rejection diagnostics are route-fixed.
- mkCurrency/currencyValue helpers and the AssocMap amounts (Currency.hs:73-84) folded into the C0 gap: function declarations (PAS-15(7)) and map types stay off-surface.
- Parse gate not run: parser execution forbidden by the work order — controller verifies (route-register shell 2 artifact, expected to parse).

Lane uncertainties for the reviewer: Placeholder posture: I kept leg C1 as an instantiation template with an all-zero 64-hex txid and index 0 — CU-019's 56-zero-const precedent adapted to AuthoritySpent's inline-literal form, which PAS-11 pins; the alternative (dropping C1 for a bare-accept shell) discards the policy's only expressible leg and was not taken, but senior review may prefer it. MintsExactlyOne: omitted because the source mints k>=0 token names with per-name amounts; review may prefer adding it to cover the single-token SimpleMPS instance, at the cost of overconstraining every k!=1 instance. Shell: FC04-exact shell 2 (no era clause) chosen over sanctioned shell 4; the work order pinned no shell. No txid-placeholder precedent exists in the accepted set; the all-zero form is my CU-019 analogy. Parse gate NOT run — parser execution is forbidden by the work order; the controller must run `dune exec pascard -- parse` on the artifact.
- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: none (accept-all). Verdict battery pairs-5.json CU-137 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-137-plutus-apps-use-case-currency.abas` with [ABAS-E2279] at line 26 (the `DIM ExpectedMint AS Integer = Ctx.Mint` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the one-shot mint equality C0 (mint-value projection, Ctx.Mint) per the line-1 header guard, which the DIM line itself names.
- Purpose gap: source is a Plutus V2 MINTING policy (curPolicy, Currency.hs:109-113); MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) but this file renders no minting arm, so the owed policy is recorded as unshipped REJECT records under the spending boundary (record only; nothing ships).
- Leg C0 inexpressible: no ownCurrencySymbol projection, no Value.singleton construction, no value equality, no AssocMap iteration (MINTING CONTEXT spells own-policy at-least inspection only per probe ABA-20-minting-own.abas) (recorded at artifact :39-48).
- Leg C1 inexpressible: no transaction-input/spendsOutput access, no output-reference literals or field access (artifact :46-47; MINTING CONTEXT spells per probe ABA-20-minting-own.abas, but these legs have no spelling).
- Conjunction mintOK && txOutputSpent (Currency.hs:107) inexpressible: AND/OR spell (probe ABA-20-or-and.abas) but the mintOK/txOutputSpent operands are unreadable here.
- OneShotCurrency parameter (Currency.hs:60-67, lifted at :109-113) has no carrier: PARAMETER in SPENDING CONTEXT bodies refuses (refusing probe ABA-20-param-select.abas); in-file TYPE declarations spell (probe ABA-20-infile-type.abas) but no USES schema module exists for this shape; ABA-24(3) datum relocation declined and disclosed (artifact :49-52).
- Trace labels "C0"/"C1" (Currency.hs:99,105) ride along by name in comments only (artifact :53-54; diagnostics with no policy effect); trace emission is unmanifested.
- Off-chain wallet code (mintContract, mintCurrency, SimpleMPS/CurrencySchema, currencySymbol/currencyPolicyId/mintedValue helpers, Currency.hs:128-193) excluded from the on-chain artifact and recorded (artifact :55-57).
- Source acceptance (record, not a claim; this unit ships no artifact): the source's accepted set is exactly the one-shot mint satisfying C0 and C1 (recorded gap, ABA-22).
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 26; no artifact is produced. The earlier "parse route not run / accepted-pending-route" expectation is superseded.

Lane uncertainties for the reviewer: Source hash verified this session (shasum -a 256 → 8583f217…, exact match to the ask). Three judgment calls a reviewer may revisit: (1) a single whole-policy REJECT (CU-104/CU-108 sibling register) rather than a per-leg C0/C1 REJECT ladder (CU-017) — the two legs are conjuncts of one jointly inexpressible policy; (2) ABA-24(3)'s datum-relocation default was declined for OneShotCurrency: no USES schema module exists, in-file record declarations are a locked-surface gap, and both legs stay inexpressible even relocated, so relocation would move trust without expressing policy; (3) the lane token w3-cu-0137-adabasic is written verbatim from the work order although ABA-24(2)'s register is wave-<slug>-adabasic (controller reconciliation, as with W2's O-2). Parse route not run — prohibited for this lane; controller owns verification (expect accepted-pending-route: TARGET PlutusV3 is the fixture's own spelling, A5/A6).

## karda

- A minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired): no entry registered, nothing exported (recorded gap stands); net acceptance relation — this surface states no acceptance relation (no coverage), introducing no acceptance the source lacks (KRD-17) — open improvement (R3-MK report §5: the mint view + own-policy hash are now hostable; Value construction/equality and input traversal still block), not pursued in this lane.
- C0 exact-minted-value equality (Currency.hs:92-99) inexpressible (mint view, current-policy hash, Value construction/equality all unsanctioned); kept as contract prose, never silenced.
- C1 spendsOutput one-shot gate (Currency.hs:101-105) inexpressible (inputs traversal, per-input output-ref access unsanctioned); kept as contract prose.
- No CU-084-style parameterized surrogate lambda: the source's checks are context-view equality/traversal, so any lambda would invent unsanctioned ops or state a weaker rule than the source (deliberate, per reviewed CU-201 precedent).
- Trace labels 'C0'/'C1' preserved in prose only; the two-require guard mapping is recorded as unreachable (no trace facility on this surface).
- Off-chain wallet code (mintedValue/currencySymbol/currencyPolicyId, mintContract, 'Create native token' endpoint, Currency.hs:129-193) untranslated — not on-chain policy.

Lane uncertainties for the reviewer: Route check NOT run: the ask prohibits running parsers/compilers; the controller verifies. Per the style guide's Verification note the base-commit route rejects locked forms anyway, so the expected disposition is accepted-pending-route (A6); a code-free file should fail like CU-201 with 'karda vector: empty' — a structural rejection, not surface-baseline. Sibling cells (.pascard/.abas) registered spending validators over placeholder refs; karda's reviewed law (CU-201 ACCEPT) treats that as a purpose swap, so this cell exports nothing — per-language postures differ by lane law; controller reconciles per unit. Header reviewer stays 'queued' per KRD-19(1); senior review pending.

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-137-karda)

- Locked rewrite landed: anyValidator with the Minting purpose cast; the R3 blocker (KRD-15(2)) is retired and the own policy id derives from the ScriptInfo (m`currencySymbol, FAM-2). The module is refused at the first locked view C0 needs: `karda check` exits 1 with the located `KARD-E2827 ... unknown TxInfo view `tx`mint`` (line 101) -- the whole mint map read against which the parameter amounts would be compared (recorded-gap note's first named need). The recorded gap stays a gap; nothing is fabricated.
- C0 remainder (still missing): the amounts map has no locked spelling (no map literal, no name enumeration over a Data-held token map -- the CU-104/CU-108 gap class); scalar per-name view and censuses exist but cannot state the exact equality without the deployment's name set.
- C1 remainder (still missing): the inputs txid/index walk exists, but the designated pair is a deployment parameter (TxId bytes plus index) -- identity values unsanctioned in source AND sidecar (KRD-12, SUB-PARAM-1; FAM-2 unchanged) -- and the per-input output-reference projection is unsanctioned. No placeholder literal is written (unlike CU-201's source-level constant, this pair is a deployment parameter; pinning any pair would invent a deployment). Stated after the C0 read, so the checker stops at C0 first; recorded here, not silenced.
- Net acceptance: the checker refuses the module, so it admits nothing; the source rule (mint exactly the parameter amounts when the designated output is spent) is contract prose. No weaker surrogate (CU-084 law: the checks are equalities/traversals over context views).

## cardalog

- Minting-purpose narrowing (would-be minting_script/1; V3 MintingScript = Constr 0 [CurrencySymbol]) is unattested on the locked surface — recorded gap, never approximated in code.
- Leg C0 (Currency.hs:92-99): TxInfo mint field (field 4) exposes no locked relation, and whole-mint equality against the parameter amounts fold (:73-77) has no value/map equality construct — inexpressible.
- Leg C1 (Currency.hs:103-105): tx inputs (field 0) with TxOutRef equality (V2.spendsOutput) exposes no locked relation; the pre-lock FC04 authority_spent/2 residual fact has no locked counterpart — inexpressible.
- Whole-policy posture CLG-17 rung (b): reject-all (export_validator declared, no clause); net acceptance relation strictly stronger than the source.
- Parameters curRefTransactionOutput (TxId,Integer) and curAmounts (Map TokenName Integer) are compile-time-applied (liftCode :113): no cardalog call site exists, values fixed at deployment, no literal fabricated (CLG-19.3/CLG-10).
- Off-chain remainder (Currency.hs:129-193: mintedValue/currencySymbol/currencyPolicyId, CurrencyError, mintContract, SimpleMPS/CurrencySchema, mintCurrency endpoint) is Contract-monad/PAB tx-builder logic with no on-chain locked-surface counterpart — outside the on-chain subject, not translated.
- traceIfFalse diagnostics "C0"/"C1" (:99, :105) have no emission channel on this surface; they are named in header prose only.
- Accepted-pending-route per A6: today's check route rejects the locked fixture surface itself (HARNESS.md baseline 2026-09-22); the controller verifies the route.

Lane uncertainties for the reviewer: The functor spelling minting_script/1 is inferred from the authority's V3 wire fact (MintingScript = Constr 0 [CurrencySymbol]) and sibling dispositions, not attested on the locked surface — the artifact deliberately never writes it in code. currencyValue's empty-map edge (fold of [] = zero value, i.e. minted must equal zero) is subsumed under the same inexpressible C0 leg; no separate disposition taken. Module/entry names follow the CU-104/CU-108 sibling convention and CLG-02/CLG-14; entry selection is independent of the atom. Check route NOT run: the ask prohibits running parsers/compilers (controller verifies) — checks run here were shasum -a 256 (exact match to 8583f217…3d28) and grep-based structural checks (token order, comment discipline, directive set).


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - pascard #7: mkCurrency/currencyValue helpers: no function declarations (PAS-15(7)).

The class closes as a RECORDED RE-DERIVATION POSTURE; the terminal state is
the goal's own law: "Higher-order callbacks close by recorded posture (CC-0238) — do not invent interpreter surfaces" (RESIDUAL-CLOSURE-2026-10-05.goal:131-132).

Why no locked surface can carry the shape: every blocked form above is a
FUNCTION-TYPED value — a caller-supplied callback or a source-defined
subroutine. No language in the family has a function-typed datum field, a
function literal, or a function-declaration form on the locked surface
(cabol CBL-25 — "no user-defined FUNCTION/PROCEDURE definition"; pascard
PAS-15(7); adabasic ABA-20 FUNCTION row; karda KRD-15 sanctions q lambdas
only as local binders, never function-valued parameters; cardalog CLG-15
excludes call/1 and closure forms), and the landed R4-P1 deployment-sidecar
parameter channel cannot host one — "Parameter values are DATA ONLY: the
channel must not carry functions (CC-0238 posture)" (SUB-PARAM-1,
STYLE-GUIDE.md). No interpreter surface exists or will be invented to
evaluate a stored function (goal law above).

Closest sanctioned spelling (what re-derivation does today, per language
carrying (b) bullets in this unit):

  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).

Single-bullet unit; the helpers fold into the recorded C0 gap with the AssocMap amounts.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.
