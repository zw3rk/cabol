# LIMITATIONS — CU-001-cardano-foundation-template-anonymous-da

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Minting/commit leg has no artifact body: MINTING boundary unsanctioned on the locked surface (ABA-20); net relation vs source mint: artifact accepts nothing where the source accepts compliant commit txs — purpose gap disclosed, never swapped.
- Own-input lookup by OutputReference (find_input, source anonymous-data.ak:51) unmappable: ABA-08 sanctions only Ctx.Signers/Ctx.ValidityStart projections.
- Single-token value destructuring [(pid,committed_id,1)] (source:53-54) unmappable: value/token predicates are pre-lock only (ABA-20); noted in artifact that the source itself leaves the token's policy id unchecked (_policy_id unused, source:53).
- Typed redeemer binding nonce:ByteArray (source:45) unmappable: only bare REDEEMER inside SELECT CASE is sanctioned (ABA-20), and the source has no redeemer variant to switch on.
- Signer scan list.any(extra_signatories, ...) (source:56-59) unmappable: Ctx.Signers is sanctioned but iteration is a recorded gap (ABA-13/ABA-20).
- blake2b_256(concat(pkh, nonce)) == committed_id (source:58) unmappable: crypto predicates and byte concatenation have no locked spelling (ABA-20; FAM-2 constant-literal law).
- Posture is reject-all per ABA-22 (whole policy inexpressible): REJECT "anonymous-data reveal cannot be verified on this surface"; net acceptance relation: strictly stronger than the source's spending relation — accepts the empty set where the source accepts compliant reveals — and not weaker on any leg.
- Inline-datum presence check (source:30) dropped only as part of the minting-boundary gap; no spending-side datum decode exists to map (source ignores _datum_opt).

Lane uncertainties for the reviewer: 1) vodka helper semantics: sidan-lab/vodka 0.1.23 (aiken.lock:10-11,21-22) is pinned but not vendored in the corpus snapshot, so token_minted's exact-vs-at-least quantity reading is unverifiable from library source; the corpus's own off-chain driver (offchain/pycardano/anonymous_data.py:5-7,272-284: 'mint a singleton token whose asset name is id', MultiAsset {policy: {id_bytes: 1}}) grounds quantity 1, matching the artifact comment. 2) purpose header value: the source is genuinely dual-purpose; pilot precedents record single values (CU-201 'minting', CU-017 'spending'); I wrote 'spending/minting' per the ask's example format — the controller may want one canonical combined spelling. 3) Parse route NOT run: the ask forbids builds/parsers (controller verifies); per the style guide this locked-surface artifact should verify as accepted-pending-route per checklist A5/A6 at campaign base 2c2700dcc.

## cabol

- Purpose boundary (LD-C3; CU-005 precedent): renders the spending (reveal) entry only; minting invocations reject at the LINKAGE decode, whereas the source's mint handler accepts well-formed commits.
- Commit leg M1 (token_minted(mint, policy_id, id, 1)) unrendered; expressible in isolation via CALL "value-of-mint-asset" (CU-201 pattern) but unreachable without a minting entry.
- Commit leg M2 (an output with quantity_of(value, policy_id, id) == 1 and InlineDatum datum) inexpressible: no output scan, value introspection, or inline-datum-presence construct (CU-005 recorded gap).
- Reveal leg S2 (expect [(pid, committed_id, 1)] over the own input's value) inexpressible: no construct selects the spending validator's own input by reference, counts a value's token entries, or binds a token name from a value (CBL-25).
- Reveal leg S3 (list.any extra_signatories, blake2b_256(pkh || nonce) == committed_id) inexpressible: computed-key dynamic-count signatory scan beyond VALIDATE SIGNATURE (CBL-25 bullet) and needs S2's unbindable committed_id; FUNCTION BLAKE2B-256/APPEND-BYTES left unused for lack of a comparison target.
- Posture CBL-28(b): fail-closed reject-all body. Net acceptance relation: the artifact accepts no invocation of any purpose; the source accepts well-formed commits and valid reveals — strictly stronger (accepts nothing); no source acceptance is preserved.
- Nonce redeemer typed opaque USAGE DATA (no variable-length byte PIC exists; CU-005 precedent).
- Parser check not run (interlock: controller verifies); parse conformity argued from LOCK/CU-005/CU-084 shape identity, not executed.

Lane uncertainties for the reviewer: Parser not run — the ask forbids parser/build execution; conformity rests on byte-level form identity with LOCK (boundary block) and accepted pilots CU-005/CU-084/CU-201; the controller's parse gate is authoritative and was not exercised here. vodka 0.1.23 helpers (token_minted, value_tokens) are external deps not vendored in the pinned snapshot; semantics were read from the validator's own comments (lines 9-12, 39-42) and the CBL-27 pin note, not from vendored helper source. A1 lane id uses the ask's w1-cc-0001-cabol verbatim; CBL-30(2) names a wave-<slug> convention — controller reconciles against coverage.jsonl. Sibling .abas/.clog/.karda/.pascard files in the unit directory are other lanes' work, untouched.

## cardalog

- Mint leg unrenderable: no minting-purpose constructor in the locked head schema (would-be minting_script/1); exported entry covers the spending purpose only (mirrors accepted pilot CU-084).
- token_minted qty-1 mint check unexpressible: no locked relation exposes the tx mint field (CU-201 gap 2).
- Output-carries-asset qty-1 check (list.find + quantity_of) unexpressible: no locked per-asset output/value relation.
- InlineDatum presence-only check on the commit output unexpressible: no output-datum relation.
- Reveal equality blake2b_256(pkh||nonce)==committed_id unexpressible: no hash or byte-concat construct (even sha256_eq/2 is pre-lock FC06-only, pending-route).
- Own-input one-token decomposition (find_input + value_tokens expect) unexpressible: no locked tx-inputs/output-value relation.
- Reveal reduced to signer existence (tx_signer/2): spending-branch acceptance strictly weaker than source; net relation vs the whole validator neither weaker nor stronger (stated in header per CLG-17).
- Nonce redeemer payload not pattern-matchable: redeemer-pattern clause heads unattested (CLG-15); rides as _Redeemer named ignore.
- Accepted-pending-route (A6): locked forms fail today's pre-lock check route (HARNESS.md baseline 2026-09-22, cardalog check exit 1 CLOG-LC2-E-PARSE 1:33); not compiler-verified - controller owns verification, and the ask forbade running parsers/builds in this lane.
- Header tokens date 2026-09-22 and lane w1-cc-0001-cardalog written verbatim per the ask's mandated values, not today's date / not the CLG-19.2 unit-based idiom.

Lane uncertainties for the reviewer: tx_signer/2's exact collection (source extra_signatories = the required-signers field per the template's own tests) is fixed by the cardano_plutus_v3 product module, unresolvable at the campaign base commit - the signer-existence conjunct's faithfulness rides on that module (A6 pending-route caveat). The cocktail/vodka helper sources (vodka_mints, vodka_value) are absent from the pinned snapshot; their semantics were grounded from the validator's usage plus the template's own test file validators/tests/anonymous-data-test.ak, read this session. Header tokens date 2026-09-22 and lane w1-cc-0001-cardalog were written verbatim as the ask mandates (today is 2026-09-23; CLG-19.2 prefers unit-based lane ids) - flagged in case the controller normalizes. Reviewer stays queued; never self-accepted.

## karda

- Minting endpoint (commit) has no locked combinator (frozen extension list has no minting form); no entry registered - KRD-17 no-export posture, CU-201 disposition; purpose preserved in header only
- C1 exact-one mint with asset name = mint redeemer id (source line 20): needs tx.mint view and per-asset quantity lookup - unsanctioned; contract-not-code
- C2 output holding quantity 1 of (policy_id, id) via list.find/quantity_of (source lines 22-27): outputs/value traversal unsanctioned; contract-not-code
- C3 InlineDatum presence on the marker output (source lines 30-31): output-datum inspection unsanctioned; contract-not-code
- R1 own-input resolution find_input(inputs, oref) (source line 51): no tx.inputs view sanctioned; contract-not-code
- R2 single non-ADA token destructuring [(policy_id, committed_id, 1)] via value_tokens (source lines 53-54): Value token traversal unsanctioned; contract-not-code
- R3 blake2b_256(concat(pkh, nonce)) == committed_id over extra_signatories (source lines 56-59): no crypto or byte-concat primitive exists on the locked surface and no redeemer channel (policy receives [tx;datum] only); contract-not-code
- No datum module declared: source spend datum is an ignored Option<Data> (source line 44); a required-Just typed datum would fabricate a constraint the source lacks (datum-less spending unattested)
- KRD-19(3) datum relocation of nonce/committed_id NOT applied: it would detach the reveal proof from the spent UTxO's value (trust-model change) and the hash equality stays inexpressible regardless
- Net acceptance relation: artifact states no entry and authorizes nothing - strictly stronger than the source (accepts nothing the source accepts), never weaker
- else(_) { fail } catch-all for other purposes (source lines 62-64) is subsumed by the absence of any registered entry
- No syntax route run: locked surface is accepted-pending-route at the campaign base commit per style-guide verification note; ask forbids builds/parsers - not run, controller verifies at integration gate

Lane uncertainties for the reviewer: Lane id written exactly as the ask specifies (w1-cc-0001-karda); post-pilot KRD-19(2) convention is wave-<unit-slug>-karda matching coverage.jsonl - controller should reconcile the header against coverage.jsonl. Purpose header order 'spending/minting' follows the same-repo pilot precedent CU-005 (source lists the mint handler first; both purposes are stated either way). A reject-all spendingValidator posture was considered and rejected: the source spend datum is an ignored Option<Data>, so the required-Just datum type would be fabricated (KRD-15(3)), and a generic contains/hash-surrogate lambda was rejected per the CU-201 no-weaker-surrogate rule. No compiler route was run (ask forbids builds/parsers; locked surface is accepted-pending-route per the style-guide verification note) - controller verifies at the integration gate.

## pascard

- Dual-purpose source (mint commit handler + spend reveal handler in one Aiken validator) rendered as a single-purpose spending artifact; the minting (commit) leg is dropped entirely — disclosed subject choice (PAS-20), and the one-file lane constraint rules out the FC01/FC05-style role-named sibling split (PAS-01)
- Own-input marker-token shape check (expect [(_policy_id, committed_id, 1)] = own_input.output.value |> value_tokens, anonymous-data.ak:53-54) inexpressible: PAS-15(12) Value operations, PAS-15(8) Option/partial lookups; no own-input value accessor exists in either register
- Existential signer preimage check (list.any(extra_signatories, fn(pkh){ blake2b_256(concat(pkh, nonce)) == committed_id }), anonymous-data.ak:56-59) inexpressible: blake2b/concat not evidenced (PAS-13 DON'T), PAS-15(7) functions, PAS-15(11) operators; no fixed pkh exists to feed SignedBy, so no PAS-08 approximation without inventing a key (PAS-21(3))
- Net posture: whole spend policy inexpressible, so the artifact's bare accept fails OPEN vs the source spend entry (strictly weaker — accepts a superset); no reject statement exists (PAS-15(4)) and PAS-19 leaves posture to review
- Mint leg's expressible fragment (token_minted == 1, anonymous-data.ak:20) not approximated with FC04's MintsExactlyOne because it is evidenced only under the minting purpose and would render the other leg under the wrong purpose (CU-084 precedent)
- Mint leg's data_stored check (some output holds exactly one marker token with an InlineDatum, anonymous-data.ak:22-34) sits on the dropped leg and is independently inexpressible (output scans forbidden by PAS-12; PAS-15(8))
- Aiken else(_) { fail } (anonymous-data.ak:62-64) is represented only by the purpose spending clause pinning (CU-019 precedent); the redeemer is a bare ByteArray nonce, so no redeemer ABI exists to preserve (PAS-18 untriggered) and no case dispatch is written
- Parse gate not run: the work order forbids parser/build execution; the artifact uses route-register shell 4 (accepted CU-084 form), which the style guide's parse-gate note expects to parse — controller verifies

Lane uncertainties for the reviewer: Lane id written verbatim as the work order pins it (w1-cc-0001-pascard), though PAS-21(2) retires CC-row-based ids in favor of wave-<unit-slug>-pascard; controller should reconcile the coverage.jsonl key. Subject choice (spending leg rendered, mint leg dropped) follows the accepted CU-005 dual-handler precedent and the W1-selection rationale, but PAS-20 asks the controller to keep the subject consistent across this unit's five languages — sibling lanes may have chosen the mint leg. The date: token is pinned to 2026-09-22 by the work order (today is 2026-09-23) and used verbatim. The units.jsonl reason field claims the blake2b logic is 'expressible under locked surface'; that T-07 judgment does not hold for the pascard surface specifically (PAS-13 names blake2b as unevidenced), so it is recorded as a gap rather than forced. Parse gate reported as not run, per the work order's no-parser rule.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (unchanged): whole-policy inexpressibility — the commit half has its host and quantity read (KRD-27, R3-MK lane merged 2026-10-08; R3-MK report §5 unblocks this row's mint-view leg) and still needs the whole-map tx.mint/output views; the reveal half needs input traversal, blake2b_256 and byte concatenation (KRD-12; R3/R4 classes). R4-P2 parameterization finding: the KRD-19(3) bullet's subjects are NOT compile-time deployment parameters — nonce rides the spend REDEEMER (source line 45) and committed_id is recovered from the spent UTxO's value — so the KRD-29 channel (params: declaration + deployment sidecar, applied instance; SUB-PARAM-1) has no subject on this row; the datum-relocation refusal it records is a trust-model refusal over redeemer/value-carried values. Unblocks at the crypto/traversal census classes (the R3-purposes half retired with KRD-27), as before. — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); the concat fragment is now spellable; the reveal half still blocks on the input-traversal and blake2b_256 classes (and the whole row on the mint/output views: the scalar mint view tx[`mint;`asset(`script;"<literal hex name>")] stands alongside KRD-30's per-policy count_at(`script) and whole-mint count census views, while the raw-map/enumeration tx`mint view and the tx`outputs view remain unsanctioned (KARD-E2827); the minting host itself is live — mintingValidator[BankDatumV1.BankDatum; p] checks green — and is not a blocker), so the terminal posture is unchanged. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).
