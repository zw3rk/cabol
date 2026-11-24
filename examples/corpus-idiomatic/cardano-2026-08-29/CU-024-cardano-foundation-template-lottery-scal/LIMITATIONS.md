# LIMITATIONS — CU-024-cardano-foundation-template-lottery-scal

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- sha2_256 preimage-to-secret hash checks (crypto predicate + bytestring equality, source :88,:132,:192,:206,:224,:247,:262,:279) inexpressible (ABA-20); commit-reveal core untranslated.
- Redeemer payload access (preimage bytes, winnerOutputIdx) beyond bare SELECT CASE constructor selection inexpressible (ABA-20/LD-A4).
- Datum lotteryState enum (Empty/PlayerOneRevealed/PlayerTwoRevealed, payload fields) not decodable; the state-machine gating selecting each leg's policy (:84,:186,:241) is inexpressible.
- Output/value inspection inexpressible: continuation outputs and inline datum (:91-103,:136-147), indexed winner output and credential match (:210-215,:265-270), paysAtLeast scan (:299-305), own-input lovelace pot sizing (:77); no loop exists on the surface anyway (ABA-13).
- Integer arithmetic inexpressible: preimage-length binding and mod-2 parity winner pick (:108,:200-201,:256-257), lovelace comparisons (:217-219,:271-273).
- isEntirelyBefore reveal deadline upper-bound tests (:196-199,:252-255) have no surface spelling (only the ValidityStart lower bound is exposed) — recorded gap.
- Timeout legs fail closed (REJECT) though the deadline fence alone is expressible (Ctx.ValidityStart > RevealDeadline, strict): without the preimage proof and payout pinning the subset inverts the leg (ABA-22(b)). Net acceptance relation: artifact accepts strictly fewer spends than the source (it accepts none); all four legs REJECT.
- USES StateV1 / DIM GameState AS State is a campaign datum-module stand-in (no schema products resolve at this base); the LotteryState enum field is not a decodable member of the stand-in shape.
- No semantic-equivalence claim; parser not run (forbidden for this lane, controller verifies) — artifact is in accepted-pending-route territory per checklist A5/A6.

Lane uncertainties for the reviewer: Adjudication call: the Timeout deadline fence (Ctx.ValidityStart > GameState.RevealDeadline) is expressible, but the leg fails closed because the preimage hash is the source's only player authentication (:231-233) and paysAtLeast its only pot pinning; deadline alone would accept pot theft in any state including Empty, where the source fails Timeout outright (:174-175). A reviewer could argue rung (a) keep-fence-and-accept (CU-008's Timeout kept an expressible subset); I followed sibling CU-023, where the same lottery family's timeout legs failed closed because the subset would invert the leg. USES StateV1 / DIM GameState are campaign stand-in spellings per the CU-008/CU-023 precedent. The strict isEntirelyAfter reading was verified directly in the pinned scalus3/scalus ea3f939bdc3b copy, not taken on faith from the sibling.

## cabol

- Preimage binds are PIC X(32) (no variable-length byte-array leaf on the locked surface; CU-022 convention) where the source accepts arbitrary-length preimages (>=32 recommended); >32-byte preimages diverge at the bind and feed the parity leg's LENGTH-BYTES read.
- WS-OWN-HASH is a disclosed placeholder (CBL-30(3), spending validators have no self-hash binding); if unresolved at deployment the censuses read 0 and every arm rejects (CU-040 banner). — R4-P2 (2026-10-13): this placeholder is the script's OWN hash — genuinely identity, not parameterizable: SUB-PARAM-1/CBL-41 forbid the parameter channel standing in for owning-policy identity (identity arrives only from the script context, and the applied instance's hash is knowable only after apply, so no sidecar value can precede it), and the locked surface has no self-hash binding. Named residual: own-identity (FAM-2), unblocking only via a context self-hash role (queued controller decision); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- The == 1 input census strengthens the source when several lottery UTxOs are spent in one transaction (the source resolves ownRef per input) - recorded fail-closed direction.
- findOwnInputOrFail+getLovelace spelled as census + sum-input-value-at-script; the common preamble runs after the datum guard (source order is input-first; both orders reject, only the diagnostic differs).
- Continuation-output census and reads key on the script payment credential (WS-OWN-HASH) where the source matches the spent input's full address (LotteryValidator.scala 92, 137); at a staking-distinguished address the views diverge (CU-040 note).
- The source's inline-datum expect on the continuation output (100-103, 144-147) is spelled by the read probes' fail-closed NoInlineDatum behavior, not an explicit branch.
- Lose arm (210-219, 265-274): winnerOutputIdx is a runtime value and all indexed probes take compile-time literals, so the indexed-output legs (pubkey credential = revealer AND that output's lovelace >= pot) are the disclosed proxy value-paid-to-pubkey(revealer, lovelace) >= pot - weaker where the pot reaches the revealer across several or non-indexed outputs.
- The source's 'Winner must be pubkey' arm (214, 269) holds only because the proxy counts pubkey-credential outputs exclusively; a script-credential indexed output is not separately rejected.
- paysAtLeast (299-305) requires ONE output of at least the pot; value-paid-to-pubkey sums across outputs - weaker at the split-payout corner (Timeout 234-237, 290-293).
- The winning-reveal arms carry no payout leg in the source (190-201, 245-257) - preserved without strengthening (source behavior, not a deviation).
- VALIDATE SIGNATURE / VALIDATE TIME-RANGE carry no reason literal on the locked surface, so the source's 'Must be signed by player one/two' messages are not reproducible (diagnostic-only difference).
- FUNCTION LENGTH-BYTES and MOD-INTEGER (with COMPUTE FUNCTION) are GRAMMAR-catalogue spellings implemented at the base pin (transform_expr.ml:871, 951) but unexercised by the FC set - flagged for review like CU-006's compositions.
- Redeemer WHEN OTHER arms give shared rejection literals where the source has explicit per-constructor fails only in revealed states; malformed redeemer tags reject at WHEN OTHER where the source fails at enum decode (verdict-identical).

Lane uncertainties for the reviewer: Not parsed or compiled here (lane law; controller verifies). Locked-surface forms are expected to be pending-route on the current parser (style-guide A6 caveat). Decode behavior for a >32-byte bytestring bound into PIC X(32) (truncate vs reject) is compiler-defined; the limitation is recorded either way (CU-022 precedent). Whether EVALUATE MATCHING WHEN CONSTR binds enforce exact arity is unverified; binding both Lose fields mirrors the wire shape. Sub-exact spellings follow accepted precedents (CU-040 round-1 F-1 probe basis; CU-022 IS-NOT-EQUAL-TO byte compare; CU-007/040 WS-OWN-HASH placeholder), but the senior review may still correct them.

## cardalog

- Whole policy fail-closed (CLG-17 reject-all): lottery_spend/1 accepts no context; source conditionally accepts all four actions in matching states; net acceptance strictly stronger - accepts nothing the source rejects, rejects everything it accepts.
- Redeemer payloads (preimage in all four actions, winnerOutputIdx in Lose) have no binding form (CLG-15): sha2_256 preimage-vs-secret checks (source lines 88,132,192,206,224,247,262,279) untranslatable even though the hash matches pre-lock sha256_eq/2 - the relation was not substituted, its input is unreachable (CU-022 discipline).
- Continuation-output checks - own-address filter count==1, inline OutputDatum decode, PlayerOne/TwoRevealed transition with length===preimage.length and new-datum signer test, secrets/deadline preservation (source lines 91-128, 136-172) - no output-enumeration/output-datum relation attested (CU-005/CU-023/CU-040 record).
- Own-input lovelace (source line 77) has no relation; every payout>=pot bound (lines 216-219, 271-274; paysAtLeast helper 298-305) inexpressible - timeout legs fail-closed per the CU-011 RECLAIM rationale (tag-plus-clock would let any party drain the pot post-deadline for dust to the revealer).
- isEntirelyBefore(revealDeadline) (lines 196-199, 252-255): no validity upper-bound relation exists, locked or pre-lock; the after-side mapping tx_validity_strict_after/1 (lines 227-230, 283-286) is recorded but unused - no clause evaluates a clock.
- Parity winner selection (len1+len2) mod 2 (lines 200-201, 256-257): no mod arithmetic on the surface and preimage lengths are the unreachable payloads.
- Lose-leg indexed winner output and address-credential match (lines 210-215, 265-270): no output indexing or address-credential relation; source requires no signature on the leg, so tx_signer/2 was not substituted (would invent policy).
- Datum functor and nested LotteryState constructors exist only as recorded prose mappings (reject-all has no clause heads); spelling follows CU-040's vault_datum/6 and status_* conventions.
- traversal_bound/2 omitted: no tx_signer call anywhere and an unused bound is a located error (LD-D2; CU-040 precedent).
- lottery_datum_v1 module name collides with sibling CU-023's Aiken lottery_datum_v1 (lottery_datum/8 vs /4, different field sets) - controller reconciliation when schema products land.
- Inline error-string constants (e.g. lines 89, 95, 175) have no message channel; every rejection is ordinary clause failure (LD-D1).
- Accepted-pending-route (A6): locked-surface artifact not runnable on today's check route (HARNESS.md baseline 2026-09-22); no parser/build run per the ask - the controller verifies.
- CLG-19.3 not triggered: the spend signature carries no deployment parameters; no pkh/1 or other constant fabricated; the 32-byte preimage recommendation (lines 62-65) is source documentation, not an enforced check - nothing rendered for it.

Lane uncertainties for the reviewer: Scalus enum Constr numbering (Action 0-3, LotteryState 0-2) rests on the CU-022 declaration-order precedent; no Scalus compiler was run (forbidden here). lottery_datum_v1 collides with sibling CU-023's Aiken module (lottery_datum/8 vs /4) - flagged for controller reconciliation per the CU-040/CU-039 precedent. Whether an exported entry with zero clauses passes the future checker is untestable today: the locked surface fails the base check route (A6 accepted-pending-route); CLG-17's text explicitly blesses the reject-all posture. I ran no parser/build per the ask; conformance was verified by static grep audits only (header tokens, foreign markers, forbidden operators, body forms).

## karda

- Redeemer Action dispatch inexpressible: locked combinator passes no redeemer (KRD-15(4)); one body serves all four actions; artifact fails closed (0b, KRD-17(b)) instead of stating any path's guards.
- Datum-state dispatch inexpressible: the LotteryState sum field has no constrType spelling and no constructor dispatch exists in artifact code (KRD-15(4); CU-040 Status precedent) - module owns the field's spelling.
- sha2_256 preimage proofs (:88, :132, :192, :206, :224, :247, :262, :279) inexpressible: no hash view on the locked surface.
- Continuation-output traversal and inline output-datum reads (:91-103, :136-147) inexpressible (KRD-15(5)).
- Preimage-length and mod-2 parity winner rule (:108, :152, :200-201, :256-257) inexpressible: redeemer payload invisible and no modulo idiom attested. — R4BS fix round 2 (2026-10-13): the length part is spellable now over an admissible byte operand (bytes[`len(datum`asset_name)] checks green, KRD-34 proposal); the preimage stays invisible (`redeemer` refuses KARD-E2821 in the [tx;datum] channel) and the parity stays unspellable (`%` refuses KARD-E2800, mod[...] refuses KARD-E2801). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Indexed payout outputs with credential narrowing and lovelace reads (:210-219, :265-274) and the paysAtLeast sweep (:299-305) inexpressible (KRD-15(5)).
- isEntirelyBefore reveal fences (:196-199, :252-255) inexpressible: no finite validity upper-bound view (CU-040 gap).
- isEntirelyAfter Timeout fences (:227-230, :283-286) spellable as strict > over tx[`validity;`from] (KRD-16, CU-008/CU-012 precedent) but not enforced: unconfined to their datum states they admit source-rejected unsigned after-deadline drains.
- Signer checks against the continuation datum's recorded pkh (:109-112, :153-156) inexpressible: pkh lives inside the sum field of an output datum.
- Spent-lovelace amount (:77) not exposed to the policy: no value traversal view.
- Datum module LotteryDatumV1 described, not written here: product datum library implementation contract (sibling convention); byte-vector and sum-field spellings owned by the module - only POSIXTime field spelling is attested on the locked contract (KRD-12/KRD-15(1) adjacent gaps).
- Net acceptance relation: strictly stronger - the artifact rejects every transaction; it accepts nothing the source accepts and nothing it rejects.
- Syntax route not run: ask forbids parsers/compilers in this lane; locked forms are accepted-pending-route per A6 (style guide verification note records the base-commit route rejects the locked fixture), re-verified at the wave integration gate.

Lane uncertainties for the reviewer: Posture judgment call: fail-closed (CU-040-style) rather than stating the Timeout after-deadline fence CU-022-style. Grounds: the policy cannot read the lotteryState sum field, so the fence cannot be confined to its revealed states; stated unconditionally it admits unsigned third-party pot drains from Empty state (no fence, no payout path there) and preimage-free Timeout claims - the exact attack the source pins payouts against (:231-237, :287-293); Lose and Empty-reveal paths are fence-free, so no time guard is common to all source-accepted classes. Reviewer should confirm this posture against the CU-022/CU-040 pair. LotteryState/Action constructor tags assumed from declaration order per Scalus ToData derivation (not re-derived from Scalus sources). Module name LotteryDatumV1 follows the sibling naming convention; controller reconciles across the unit's languages. Empty-state reveals carry no deadline fence in the source (verified :84-176) - translated as-is, flagged in case it is a source bug.

## pascard

- lotteryState discriminator (Empty | PlayerOneRevealed(len,pkh) | PlayerTwoRevealed(len,pkh), LotteryValidator.scala:23-26) omitted from the datum record - constructor-payload variant types are a capability gap (PAS-15(3)); every branch is state-blind.
- State gates unenforceable (fail-open): too-early Lose/Timeout rejection in Empty (source:174-175) and double-reveal failures (source:188-189,243-244) cannot be spelled - those branches accept in any state given their guards.
- RevealPlayerOne/RevealPlayerTwo keep only the sha2_256 preimage check (source:88-89,132-133); exactly-one-continuation-output (source:91-96), inline-datum (source:100-103), state-transition validation (source:106-114,150-158), unchanged secrets/deadline (source:117-128,161-172), and preimage-length match (source:108,152) are inexpressible (no output inspection, equality, or byte-string length on this surface) - fail-open.
- Empty-leg new-state signer check (source:109-112,153-156) dropped - player identities live inside the state variants, not the datum, so no SignedBy can name them.
- Winning-reveal fence isEntirelyBefore(revealDeadline) (source:196-199,252-255) dropped - it reads the validity upper bound and no Ends*/upper-bound predicate exists on this surface - fail-open.
- Winner determination (len1+len2) mod 2 == 0 (source:200-201,256-257) dropped - no arithmetic operators (PAS-15(11)); the game outcome is unenforceable - fail-open.
- Lose renders the PlayerOneRevealed leg's conceder preimage check (source:203-207); winner-output credential check (source:210-215) and >=own-input-lovelace payout (source:216-219) inexpressible (no output-index addressing, no own-input value accessor) - fail-open on that leg.
- Lose mirrored PlayerTwoRevealed leg (source:259-274, tests playerOneSecret) is fail-closed: the rendered guard tests player_two_secret, so source-accepting mirrored Lose txs reject.
- Timeout keeps the revealer preimage check (source:221-225) and StartsAfter on the datum deadline (source:227-230; isEntirelyAfter mapped strict per PAS-16 + CU-006 precedent); paysAtLeast payout pin to the revealer (source:234-237,299-305) inexpressible (recipient unnameable, pot unreadable) - fail-open on that leg.
- Timeout mirrored PlayerTwoRevealed leg (source:276-293, tests playerTwoSecret) is fail-closed: the rendered guard tests player_one_secret, so source-accepting mirrored Timeout txs reject.
- Secrets typed PaymentKeyHash (28 bytes) against source arbitrary-length ByteStrings (source:11-12; >=32-byte preimage recommendation source:62-65) - FC06 hashlock/CU-022 image precedent; field-type register gap (PAS-04).
- revealDeadline typed Integer against source PosixTime (PAS-15(10) gap); POSIX-time convention kept, no unit conversion.
- Redeemer preimage payloads ride on Context.Redeemer.Sha256 (FC06 idiom; no constructor-payload binding, PAS-13); Lose's winnerOutputIdx payload and index-addressed output selection (source:210,265) have no surface form.
- Structural absorptions: redeemer/datum decode failures (source:79-80) map to the typed Datum binding + case dispatch; own-input lookup (source:76-77) and the source's inline error strings have no channel (no reject statement, PAS-15(4)); findOwnInputOrFail is absorbed by the spending entry.
- Net acceptance relation (PAS-19): neither weaker nor stronger than the source - reveal branches accept strictly more (state-blindness + dropped guards); Lose/Timeout accept more on their PlayerOneRevealed legs but reject the source-accepting mirrored PlayerTwoRevealed legs.

Lane uncertainties for the reviewer: Leg choice: with the state discriminator inexpressible, Lose/Timeout render the PlayerOneRevealed legs (first revealed state in source order, the legs the source's comments narrate); a reviewer could prefer the common-core-only rendering (Timeout: fence only; Lose: bare accept per CU-006 Start/Bid precedent) or the maximal fail-closed both-secrets conjunction (unsatisfiable - dead branch); the choice is disclosed in the header. Context.Redeemer.Sha256 on a two-payload redeemer (Lose carries preimage+winnerOutputIdx) is unexercised evidence - FC06 is single-payload. The StartsAfter mapping is grounded on the corpus Scalus checkout ea3f939bdc3b, which postdates the template's 0.18.2 pin (build.sbt:6) - same version caveat as CU-022. Parse gate NOT run (ask forbids parsers/compilers; controller verifies); shell 1 is the parse-expected route-register form. reviewer left 'queued'; I never self-accept.

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Commit-reveal lottery transitions with hash and ledger-traversal legs: value battery CU-024-cardano-foundation-template-lottery-scal.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `LotteryRevealTransitionValid` at
check/compile (default and -O1) with no artifact shipped (battery
CU-024-cardano-foundation-template-lottery-scal.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
