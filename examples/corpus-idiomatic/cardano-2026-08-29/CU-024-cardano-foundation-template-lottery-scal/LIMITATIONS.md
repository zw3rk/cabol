# LIMITATIONS — CU-024-cardano-foundation-template-lottery-scal

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- sha2_256 preimage-to-secret hash checks (crypto predicate + bytestring equality, source :88,:132,:192,:206,:224,:247,:262,:279) inexpressible (ABA-20); commit-reveal core untranslated.
- Redeemer payload access (preimage bytes, winnerOutputIdx) beyond bare SELECT CASE constructor selection inexpressible (ABA-20/LD-A4).
- Datum lotteryState enum (Empty/PlayerOneRevealed/PlayerTwoRevealed, payload fields) selects each leg's policy (:84,:186,:241); the gated legs are inexpressible on output inspection (probe ABA-08-ctx-outputs.abas), so the gating selects nothing enforceable.
- Output/value inspection inexpressible: continuation outputs and inline datum (:91-103,:136-147), indexed winner output and credential match (:210-215,:265-270), paysAtLeast scan (:299-305), own-input lovelace pot sizing (:77); general iteration refuses (probe ABA-13-foreach.abas) while the bounded paid-to+SUM scan spells (probe ABA-13-foreach-ok.abas).
- Integer arithmetic over unattested operands: preimage-length binding and the int decode behind the mod-2 parity pick (:108,:200-201,:256-257) have no spelling (MOD spells, probe ABA-20-int-mod.abas); lovelace comparisons (:217-219,:271-273) need exact pins where only minimum-amount predicates spell (probe ABA-20-value-predicate.abas).
- isEntirelyBefore reveal deadline upper-bound tests (:196-199,:252-255) spell as ValidityEnd fences (probe ABA-21-validity-end-fence.abas); the Reveal legs stay untranslated on preimage, redeemer-payload, and payout co-legs (probes ABA-08-redeemer-key-view.abas, ABA-08-ctx-outputs.abas) — recorded gap.
- Timeout legs fail closed (REJECT) though the deadline fence alone is expressible (Ctx.ValidityStart > RevealDeadline, strict): without the preimage proof and payout pinning the subset inverts the leg (ABA-22(b)). Net acceptance relation: artifact accepts strictly fewer spends than the source (it accepts none); all four legs REJECT.
- USES StateV1 / DIM GameState AS State is a campaign datum-module stand-in (no schema products resolve at this base); the LotteryState enum field is not a decodable member of the stand-in shape.
- No semantic-equivalence claim; parser not run (forbidden for this lane, controller verifies) — artifact is in accepted-pending-route territory per checklist A5/A6.

Lane uncertainties for the reviewer: Adjudication call: the Timeout deadline fence (Ctx.ValidityStart > GameState.RevealDeadline) is expressible, but the leg fails closed because the preimage hash is the source's only player authentication (:231-233) and paysAtLeast its only pot pinning; deadline alone would accept pot theft in any state including Empty, where the source fails Timeout outright (:174-175). A reviewer could argue rung (a) keep-fence-and-accept (CU-008's Timeout kept an expressible subset); I followed sibling CU-023, where the same lottery family's timeout legs failed closed because the subset would invert the leg. USES StateV1 / DIM GameState are campaign stand-in spellings per the CU-008/CU-023 precedent. The strict isEntirelyAfter reading was verified directly in the pinned scalus3/scalus ea3f939bdc3b copy, not taken on faith from the sibling.

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-024-cardano-foundation-template-lottery-scal.abas:101:22 (ledger diagnostic; r29 B4 record).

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

RECORDED GAP (lane 88 r26, review r23 B2): the unit ships no artifact. The
r22 rewrite declared a three-field record, but the source datum State is
Constr 0 [s1, s2, deadline, lotteryState] (LotteryValidator.scala) — a
real four-field State datum is rejected by the locked arity-strict cast,
so the rewrite rejected every source-shaped RevealPlayerOne transaction
(review r23 B2, value-proven on source-shaped data at default and -O1).
The four-field shape cannot be spelled: the fourth field is the nested
constructor variant lotteryState (Empty | PlayerOneRevealed(len,pkh) |
PlayerTwoRevealed(len,pkh), :23-26), and record fields must hold values
the legs can read (PaymentKeyHash/Bytes/Integer/subrange) — the honest
four-field declaration below refuses at check time (measured:
`CU-024…pascard:44:1: error: [PASC-EP-E008] the datum record holds values
the legs cannot read`; `pascard check`, `pascard compile` default and
`-O1` all exit 1, no artifact). The r22 reject-all is gone by refusal:

- lotteryState discriminator: constructor-payload variant types fall under the PAS-15(3) datum gap; the readable-leg field set excludes a Data/variant fourth field, so the four-field declaration refuses at check time.
- State gates unenforceable: too-early Lose/Timeout rejection in Empty (source:174-175) and double-reveal failures (source:188-189,243-244) cannot be spelled. [CAP:DATUM-NESTED]
- RevealPlayerOne/RevealPlayerTwo guards beyond the sha2_256 preimage check (source:88-89,132-133) inexpressible: exactly-one-continuation-output (source:91-96), inline-datum (source:100-103), state-transition validation (source:106-114,150-158), unchanged secrets/deadline (source:117-128,161-172), preimage-length match (source:108,152) — no output inspection, equality, or byte-string length on this surface [CAP:OUTPUT-SCAN].
- Empty-leg new-state signer check (source:109-112,153-156) dropped — player identities live inside the state variants, so no SignedBy can name them.
- Winning-reveal fence isEntirelyBefore(revealDeadline) (source:196-199,252-255) reads the validity upper bound; the exposed Ends* legs (ADDENDUM 8(1)) cannot help while the datum gate itself is unspellable. [CAP:DATUM-NESTED]
- Winner determination (len1+len2) mod 2 == 0 (source:200-201,256-257) dropped — no arithmetic operators (PAS-15(11)). [CAP:ARITH]
- Lose winner-output credential check (source:210-215) and >=own-input-lovelace payout (source:216-219) inexpressible (no output-index addressing, no own-input value accessor); Timeout paysAtLeast payout pin (source:234-237,299-305) likewise inexpressible [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM].
- Secrets type as Bytes for source arbitrary-length ByteStrings (source:11-12); revealDeadline is Integer for source PosixTime; POSIX-time convention kept, values carried one-to-one.
- Net relation against the source: no artifact ships, so no source-shaped input is accepted — the r22 reject-all (every source-shaped accept rejected) is gone by refusal. The branch bodies are kept in the refusing source as the documented expressible subset a future variant-datum surface would complete.
- `pascard parse` still exits 0 (`name: CardanoFoundationTemplateLotteryScal`, `params: [ctx]`, `body: [case]`); the refusal is at check/compile time, located at the program.

Lane uncertainties for the reviewer: The StartsAfter mapping is grounded on the corpus Scalus checkout ea3f939bdc3b, which postdates the template's 0.18.2 pin (build.sbt:6) — same version caveat as CU-022. Route measured this session (parse/check/compile exits above). reviewer left 'queued'; I never self-accept.
Lane uncertainties for the reviewer: Leg choice: with the state discriminator inexpressible, Lose/Timeout render the PlayerOneRevealed legs (first revealed state in source order, the legs the source's comments narrate); a reviewer could prefer the common-core-only rendering (Timeout: fence only; Lose: bare accept per CU-006 Start/Bid precedent) or the maximal fail-closed both-secrets conjunction (unsatisfiable - dead branch); the choice is disclosed in the header. Context.Redeemer.Sha256 on a two-payload redeemer (Lose carries preimage+winnerOutputIdx) is unexercised evidence - FC06 is single-payload. The StartsAfter mapping is grounded on the corpus Scalus checkout ea3f939bdc3b, which postdates the template's 0.18.2 pin (build.sbt:6) - same version caveat as CU-022. Parse gate NOT run (ask forbids parsers/compilers; controller verifies); shell 1 is the parse-expected route-register form. reviewer left 'queued'; I never self-accept.
## r31 (lane 94 r31, B6)
- Class: PARTIAL (was RECORDED-GAP REJECT-ALL), rows=12 accepts=2/4 rejects=8/8 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-024-cardano-foundation-template-lottery-scal_battery.py (reviewer 12-row table, review-r30 q3/C/p024t.py).
- Change: PlayerOneRevealed + Timeout leg rendered (tag 3, sha256 preimage, strict after-deadline, pot anti-theft pin); sibling cu024_lottery_state_v1 installed. Gapdemo deleted (PARTIAL carries battery).
- Disclosure: Reveal continuation leg (row 1) and Lose leg (row 3) have no clause, disclosed fail-closed under-accepts. CAP-DATUM-PKH-BIND retired.

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Commit-reveal lottery transitions with hash and ledger-traversal legs: value battery CU-024-cardano-foundation-template-lottery-scal.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `LotteryRevealTransitionValid` at
check/compile (default and -O1) with no artifact shipped (battery
CU-024-cardano-foundation-template-lottery-scal.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
