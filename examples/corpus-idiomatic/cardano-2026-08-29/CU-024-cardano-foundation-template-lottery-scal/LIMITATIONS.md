# LIMITATIONS — CU-024-cardano-foundation-template-lottery-scal

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Lottery SPENDING CONTEXT Ctx`) over the shared `Cardano_ir` lowering; the v0.1.0 RECORDED GAP (ABAS-E2288, `StateV1.lotteryState`) is retired. The schemas are declared in the file: `State` (LotteryValidator.scala:15-21), the three-arm `LotteryState` CHOICE (:23-26), the four-arm `Action` CHOICE (:29-33) and the ledger shapes (`TxInput`, `LedgerAddress`) used to read the own input and the `Lose` payout.
- The source takes no deployment parameters (spend, LotteryValidator.scala:70-75). The own input comes from folding `Ctx.Inputs` for the reference equal to `Ctx.OwnRef` (:76); its address and lovelace drive the continuation filter and the pot checks. The script-info datum is required (`datum.getOrFail`, :80), so datum-less spends reject on both sides. Secrets and key hashes are `ByteString` fields like the source's `ByteString`/`PubKeyHash` (no width check).
- Legs, all executable: from `Empty`, RevealPlayerOne/RevealPlayerTwo require the sha2_256 commitment, exactly one output at the own address with an inline `State`, the matching `PlayerXRevealed` state with length and signer binding (the signer is the pkh in the NEW state, :109-112), and unchanged secrets and deadline (:84-172); Lose and Timeout reject there (:174-175). From `PlayerOneRevealed`/`PlayerTwoRevealed`, the opponent's reveal needs the commitment, `VALIDITY_ENDS_BEFORE(deadline)` and an even length sum (:190-201, :245-257); Lose needs the commitment and a pubkey output at the given index paying at least the pot to the revealer (:203-219, :259-274); Timeout needs the commitment, `VALIDITY_STARTS_AFTER(deadline)` and some output paying the revealer at least the pot (:221-237, :276-293); the revealer's own re-reveal fails (:188-189, :243-244). Other purposes reject (the Validator trait's default handlers fail).
- Fences: `VALIDITY_ENDS_BEFORE`/`VALIDITY_STARTS_AFTER` agree with Scalus `isEntirelyBefore`/`isEntirelyAfter` on finite bounds (closed bound strict, open bound inclusive) and reject infinite bounds, as the Scalus definitions do; battery rows cover closed, open, ledger-built and infinite bounds. The library definitions are not part of the fetched source; the reading follows the vendored-snapshot notes of the CU-006/CU-008 records.
- Disclosed differences (3 rows, decoding strictness): the source's derived Scalus decoders ignore the datum constructor tag and trailing fields of a case class and trailing fields of an enum case (the product decoder reads `args.head`/`args.tail.head` and never reads the tag), while the artifact decodes `State` as Constr 0 arity 4 and each `Action` by exact tag and arity. A tag-1 datum, a five-field datum and a Timeout redeemer with a trailing field accept in the source and reject here. Unknown redeemer tags, integer datums, a datum missing `lotteryState` and an absent datum reject on both sides. Field-type corners of the derived decoders (a non-bytes secret that stays unread by every leg) are not probed.
- Result: 72-row wire battery with the approved pluc at default and -O1 (15 accept/accept, 54 reject/reject, 3 disclosed accept/reject). Class PARTIAL because of the three disclosed rows. No on-chain size or execution-unit claim is made here.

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

- Wave 3a (open-world re-expression): the unit is `PlutusV3.spending[State; Act; lottery]` with the source's `State` (Constr 0, four fields, `lotteryState` a three-arm variant) and `Action` (four-arm variant) as user codecs, decoded strictly. The spent UTxO is the unique own-script input (its lovelace is the pot, `amount`, LotteryValidator.scala:77; its whole address is the continuation address, :91-92). The v0.1.0 route (the E2905 refusal) no longer exists; this artifact replaces it.
- Decided legs: Empty-state RevealPlayerOne/RevealPlayerTwo (:86-172) as `sha256(preimage) ~ secret`, exactly one output at the own address, its inline `State` datum in the matching Revealed state with the preimage length and a signing pkh, secrets and deadline unchanged; all other Empty-state actions reject (:174-175). PlayerOneRevealed/PlayerTwoRevealed (:186-294): the opponent reveal (hash, upper bound before the deadline, even total preimage length), Timeout (hash of the revealer's own preimage, lower bound after the deadline, an output paying the revealer at least the pot, :298-305) and the same-player reveal rejecting.
- Net acceptance relation: 60-row original-shaped battery, 11 original accepts, 49 original rejects, 57 MATCH + 3 disclosed DIFFs. Claim: PARTIAL.
- Disclosed DIFFs (all fail-closed): one-lose-accept and two-lose-accept: the Lose arms (:203-219, :259-274) read `tx.outputs.at(winnerOutputIdx)`, an output at a redeemer-supplied position; the surface indexes a ledger vector only by a guarded unique match, so the artifact rejects every Lose, including the valid concessions the source accepts. two-script-inputs: the source finds its input by reference and accepts, the artifact needs the unique own-script input and rejects.
- Interval helpers (Scalus `Interval.isEntirelyBefore`/`isEntirelyAfter`, not vendored): read on closed finite bounds as `upper < deadline` and `lower > deadline`; the battery uses closed bounds only. No row carries a negative Lose index (the source's `at` behavior on a negative index is not vendored) or an extra-field State/Action (whether the derived decoder rejects them is not asserted); the artifact's strict decode rejects extra fields.
- Datum rows: the on-wire datum is the four-field `State`; Constr 1 and the three-field Constr 0 are off-wire shapes.
Off-wire datum shape Constr 0 [B, B, I] (tag-0): rejected on both sides (verdicts match); rows SRC/datum-fewer-fields.

Off-wire datum shape Constr 1 [B, B, I, Constr] (tag-1): rejected on both sides (verdicts match); rows SRC/datum-wrong-tag.

- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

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
