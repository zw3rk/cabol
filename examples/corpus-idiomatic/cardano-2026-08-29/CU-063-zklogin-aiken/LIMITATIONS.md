# LIMITATIONS — CU-063-zklogin-aiken

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Groth16 verification leg inexpressible (no composite verifier spelling; registry ships raw BLS12-381 prims only, transform.ml:3581-3591): CBL-28(b) fail-closed terminal REJECT - artifact acceptance set is empty, strictly stronger than source; per-leg fail-open corners below are dominated by it.
- take/drop 16-byte split + to_int_big_endian (zk_login.ak:22-26) unrendered: no bytestring slice intrinsic (CBL-25); feeds only the Groth16 public inputs. — R4BS sharpening (2026-10-13, lane R4BS): the slice intrinsic EXISTS on the locked surface — FUNCTION SLICE-BYTES (GRAMMAR §6; src/cps/transform_expr.ml), landed 2026-06-15 (cd0eadb06), and the big-endian decode is FUNCTION BYTES-TO-INTEGER — so the CBL-25 citation was stale. The leg stays unrendered for the reason the unit's first bullet records: its consumer is the Groth16 composite-verifier gap (CBL-28(b)). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Pinned SnarkVerificationKey (zk_login.ak:48-63) and zk_login_id parameter undeclared: consumers only of the inexpressible leg; CBL-30(3) relocation/placeholder would be dead policy.
- Interval equality entirely_before(max_epoch): lower NegativeInfinity half inexpressible (tx-valid-from faults on exactly that bound; CU-089 note) - finite-lower transactions unconstrained, a fail-open half.
- Upper-pin one-tick fail-open corner: a CLOSED upper bound at max_epoch-1 passes tx-valid-to = max_epoch-1 where the source demands open max_epoch.
- EPHEMERAL-PUBLIC-KEY pinned PIC X(32) (source type unbounded ByteArray): other-length keys reject at decode - fail-closed corner except a signatory-hash collision.
- Proof pi_a/pi_b/pi_c byte lengths unpinned (no variable-length PIC, CBL-25): tag+arity checked per element as the source type does; groth_verify's curve-length checks have no counterpart.
- WS-EPOCH-CEILING PIC S9(18) COMP-5 truncates epochs beyond 10^18 ms (extreme corner, CU-085 phrasing).
- Check placement: terminal Groth16 reject rendered last (source runs it first) for diagnostics; no acceptance effect - disclosed in banner.

Lane uncertainties for the reviewer: entirely_before has no prior CBL-27 pinned mapping; the artifact grounds a first mapping (upper open-Finite pin via tx-valid-to = max_epoch - 1) in the pinned stdlib definition and the equality at zk_login.ak:30 - reviewer should confirm under the CBL-27 helper-pinning discipline. The head-expect probe is a tautological self-equality whose subscript fault carries the rejection; shape disclosed for reviewer eyes. VALIDATE SIGNATURE on a WORKING-STORAGE operand is lowering-supported (transform_validate.ml:170-190 PBData wrap) but not attested in a prior accepted artifact. L-4: no parse/build run - all lowering claims are code reads (cited), left to the controller gate.

## pascard
- Lane l88 r27 (batch C5, verified centrally):
- RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22
  fail-closed body was vacuous: it rejected every source-shaped spend,
  including the source-accepted zkLogin spends the r27 battery
  CU-063.prefail names (value-proven on source-shaped data at default
  and -O1).
- Groth16 proof verification (groth_verify via zk_verify_or_fail,
  zk_login.ak:32-33, :43-84, over public inputs [eph_pk_high, eph_pk_low,
  zk_login_id, max_epoch] against the hardcoded SnarkVerificationKey
  :48-63) is inexpressible — no zk/SNARK primitive or proof/vkey type
  on the surface.
- The blake2b_224 ephemeral-key-hash derivation stays coarsened to the datum field (unchanged). blake2b_224 ephemeral hash redeemer public (ephemeral_auth.ak:7); the
  self.validity_range == entirely_before(redeemer.redeemer.max_epoch) (zk_login.ak:30).
  The surface has no upper-endpoint read (PAS-10), so the guard is never written.
- Honest guard: require(GrothProofValid(ctx.TxInfo, D.maxEpoch,
  ctx.Redeemer)) spells the source's proof gate (:33). GrothProofValid
  has no surface predicate, so check/compile refuse located
  [PASC-EP-E008] naming it (the kept SignedBy(D.ephemeralKeyHash) leg
  is the expressible subset; no key is fabricated, PAS-21(3)).
- Net acceptance relation vs source: the unit accepts nothing (no artifact
  ships); the recorded cost is the zkLogin flow's liveness. Review sets
  the posture (PAS-19).

- Groth16 proof verification (zk_verify_or_fail zk_login.ak:43-84, hardcoded SnarkVerificationKey :48-63, public inputs :32, proofs list): no zk/SNARK primitive or proof/vkey type on the surface (gap beyond PAS-15) — rendered as fail-closed SignedBy(nobody) per PAS-19(b). [CAP:SECP] [CAP:LOOPS]
- signer-hash derivation (blake2b_224 over the ephemeral public key, ephemeral_auth.ak:6-8) is not evidenced (PAS-13; CU-001 record) and no hash-of-field form ships — the key is carried as a datum field instead; binding to the proof-committed key is lost with the proof. [CAP:HASH-BLAKE]
- Validity fence == entirely_before(max_epoch). (zk_login.ak:30), whole-interval equality over the validity endpoints with the upper endpoint read from the range; the surface evidences StartsAfter/StartsAtOrAfter lower-bound fences only (CU-007/CU-008/CU-027/CU-028 upper-fence record) — guard written never; the source's unbounded-lower/strictly-before-upper shape is recorded in the header.
- Byte-split field elements take/drop(pubkey,16) + to_int_big_endian (zk_login.ak:20-28), bytestring slicing and big-endian decode stay outside the evidenced forms (beyond PAS-15) — dropped; moot under the key-hash coarsening.
- Validator parameter zk_login_id and redeemer payload relocate to the datum (PAS-21(3)) — disclosed instance/trust-model change; the unused source datum Option<Data> (:17) gains a load-bearing relocation role it did not have (datum-shape change, disclosed).
- ZK<ZkLoginRedeemer> generic wrapper and proofs: List<Proof>: generics and list-of-proof types undeclarable (PAS-04; PAS-15(9)) — unrendered.
- ZKInputType Single/Many variant (:38-41), list.flat_map (:67-72), expect Some/list.head (:65), trace statements (:73,:76), the helper function itself, !negation (:75) and the source's explicit fail (:77): PAS-15(3)/(7)/(8)/(11)/(14) and no reject channel (PAS-15(4); failed require aborts silently, PAS-07) — recorded, not translated.
- Aiken test block test_example/test_proof_is_valid (zk_login.ak:86-126): host-side harness, not policy; untranslated (A7).
- Net acceptance relation vs the source spend entry: strictly stronger — the artifact rejects every transaction including all source-valid zkLogin spends (disclosed liveness loss); nothing the source rejects is accepted.
- Parse gate not run by this lane (ask forbids parsers/builds); route-register parse expectation is the controller's A5/A6 verification, not a lane claim.

Lane uncertainties for the reviewer: Parse gate NOT run by this lane (the ask forbids parsers/builds/compilers): the artifact uses only route-register shell-2 forms, body byte-shape identical to accepted CU-027/CU-061 lines; controller verifies per checklist A5/A6. Three judgment calls a reviewer may flip: (1) the SignedBy(Datum.ephemeralKeyHash) leg is kept as the expressible subset even though the fail-closed nobody require makes it unreachable in practice — dropping it would lose the only rendered policy leg; (2) zkLoginId relocates to the datum (PAS-21(3) default) rather than a const placeholder — its only use is the inexpressible proof input, so no policy turns on it; (3) datum field order keeps the ZkLoginRedeemer record order (maxEpoch, ephemeralKeyHash) with the relocated parameter appended last. Reviewer is queued per PAS-21(1); this lane never self-accepts.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.ephemeralKeyHash) + SignedBy(nobody zero-key const). Verdict battery pairs-2.json CU-063-zklogin-aiken agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts. Also: datum Integer fields are re-spelled PosixTime (locked datum records admit only PaymentKeyHash/PosixTime-typed fields, PASC-EP-E008; wire encoding is identically I(n); unread integer values stay unchecked).
## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 96 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is key split, extra-signatory proof, epoch fence + Groth16 verify per the header.
- Recorded gap: no expressible subset exists for any leg (byte split, hash-membership signer check, full-range equality, Groth16) on the locked surface; the unit ships no artifact (refuses at line 96), so no fail-closed reject-all posture is deployed and nothing is accepted, rejected, or fail-closed by it.
- zk_login_id recorded-not-relocated (no USES/DIM vehicle): policy-true but the artifact carries no typed boundary record of the parameter.
- No VERIFICATION.md/LIMITATIONS.md written: the ask restricts this lane to one artifact file; unit-level files remain controller-side, and the parse check is left to the controller gate.

Lane uncertainties for the reviewer: 1) entirely_before semantics: the pinned aiken-lang/stdlib v2 source was not locally readable (pin's build tree has no packages; no corpus repo vendors interval.ak within depth 6). The reading 'unbounded below, open above at the bound' comes from the helper name/import (zk_login.ak:3,30) and standard Aiken stdlib semantics; the full-interval-equality leg stays out of reach under any reading (only fenced bounds spell per probe ABA-21-validity-end-fence.abas). 2) VerificationKey algorithm is a generic import in types.ak:1; the artifact says 'VerificationKey from aiken/crypto, 32 bytes in the source's own test fixture' (zk_login.ak:100) without claiming ed25519. 3) The parse route was NOT run - the ask forbids running parsers/compilers; the controller's r1 gate must verify (locked-surface forms here are only CONTRACT/TARGET/VALIDATOR/SPENDING CONTEXT/REJECT/comments, all fixture/authority-sanctioned).

## karda

- Groth16 proof verification (:32,:43-84) not rendered — no crypto primitives, byte-array literal spellings, or library imports on the locked surface; kept as contract
- Ephemeral-key 16-byte split and big-endian widening (:22-26) not rendered — byte-level decoding unattested (CU-060 treatment) — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); the split and decode are now spellable (bytes[`slice(x;16;32)] + bytes[`int(x)]); the leg stays unrendered — its consumer is the Groth16 composite-verifier class. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Ephemeral-signature leg (:28; ephemeral_auth.ak:6-8) not rendered — blake2b_224 unsanctioned, operand redeemer-carried; membership shape kept off the accept path to avoid a fail-open self-referential signer check (CU-013 owner_signed ruling)
- Validity-range equality (:30) not rendered — no upper-bound checked view is attested, and the source-required −∞ lower bound is a bound class tx[`validity;`from] rejects on access: the only bound view inverts the leg, not merely omits it
- Redeemer unreachable from the locked [tx;datum] policy (KRD-15(4)/(6)) — all four source demands consume redeemer fields
- Datum module ZkLoginDatumV1 is a stand-in: the source datum is optional and unused (Option<Data>, :17); the combinator's required-Just datum is fabricated (KRD-15(3)) — acceptance-moot under the 0b body
- Validator parameter zk_login_id relocated into the stand-in datum per KRD-19(3) default; POSIXTime field spelling recorded as a type-vocabulary stretch for a non-time 256-bit identifier (CU-013/CU-056 module convention)
- Posture KRD-17(b) fail-closed: the registered entry rejects every transaction; net acceptance relation strictly stronger than source — accepts nothing the source accepts and nothing it rejects (stated in artifact)
- Test scaffolding (:86-126) not translated — host-side Aiken test code with no locked-surface counterpart
- Syntax route not run in-lane (barred by the ask); artifact offered accepted-pending-route per A6 — controller owns verification

Lane uncertainties for the reviewer: Syntax route NOT run (ask bars parsers/compilers); offered accepted-pending-route per A6 — controller verifies; the style guide's Verification note records the base route rejects locked forms anyway (2026-09-22 evidence). Source sha256 verified first try (shasum output matches 78bc5fb1…). entirely_before endpoint semantics attributed to pinned aiken-lang/stdlib v2.2.0 — not vendored in the corpus checkout, so open/closed endpoint is unverified; the inexpressibility record does not depend on it. base-commit 2c2700dc… carried from the W4/W5 sibling artifact pins (CU-060/CU-085/CU-087); no git commands allowed, so not independently re-verified. Repo-root LICENSE is MIT (read), matching the pinned row; backend aiken.toml self-labels Apache-2.0 — noted in the artifact header, the row's MIT governs. The datum module is a stand-in (source Option<Data>); zk_login_id POSIXTime typing is a disclosed vocabulary stretch. No CU-064 sibling landed yet; cross-language reconciliation pending.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. Groth16/proof/validity legs inexpressible on the locked surface (redeemer-carried proof and validity, no crypto primitives), so the pre-gap form rejected every source-shaped input including the proof-carrying zkLogin spend the source accepts (value-proven: r34 battery CU-063-zklogin-aiken.prefail, CLAIM-NOT-VERIFIED, default and -O1). The legs cannot be restored on the locked surface (no redeemer reach, no crypto, no upper-bound validity view); converted to the located KARD-E2905 refusal (ZkGroth16ProofVerifies[tx;datum]), no artifact ships. Battery CU-063-zklogin-aiken.prefail value-proves the gap (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc) and battery CU-063-zklogin-aiken.json re-verifies the refusal (CLAIM-VERIFIED). The r31 PARTIAL classification (reject-only subset) is superseded.

## cardalog

- Groth16 proof verification (source leg 3) inexpressible: no crypto relation, no proof terms, no byte-split/big-endian decode — carried fail-closed; VK hex constants left in source only
- Upper-bound validity read and range equality (leg 2) inexpressible (CU-089 gap record); tx_validity_start/2 deliberately not probed — it rejects the NegativeInfinity lower bound the source requires, so the probe would invert the leg
- blake2b_224 and redeemer-payload read inexpressible; leg 1 reduced to signer existence — a recorded weakening that is acceptance-neutral here
- Validator parameter zk_login_id: no locked construct; datum relocation impossible without fabrication (source datum opaque and ignored); no call site, no value fabricated (CU-019 disposition)
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact lines 109-124) for the two fail-closed carriers (r7: each keeps its documented declaration with an explicitly empty clause — clauseless-called now refuses, B4/CLOG-E3013): authority-sanctioned supplemental forms, not fixture-attested (CLG-12) — pending-route with the whole artifact
- Net acceptance relation: strictly STRONGER than source — the artifact accepts nothing
- Not machine-checked: no parse/check run (lane law L-4; locked surface rejected by today's route per HARNESS baseline) — accepted-pending-route per A6

Lane uncertainties for the reviewer: 1) The pinned snapshot does not vendor aiken-lang/stdlib v2.2.0 (backend/build holds only package.json), so entirely_before/1's exact bound inclusivity is unverifiable from the pinned tree; the translation does not depend on it — leg 2 is gapped either way and the header states the reading conservatively. 2) base-commit 2c2700dc… is transcribed from the campaign's uniform artifact headers (including same-day CU-060), not from git (git barred for this lane). 3) Whether tx_signer(TxInfo, _Signer) with multiple signatories stays inside the entry's semidet contract is not independently verifiable here; the spelling is the accepted CU-001 precedent. 4) LIMITATIONS.md/SOURCE.md/VERIFICATION.md are controller-owned; this lane wrote only the .clog.

