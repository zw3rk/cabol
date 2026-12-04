# LIMITATIONS — CU-060-pyth-crosschain-cardano-components

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Reject-all: accepts nothing; strictly stronger than the source, which accepts fully-verified zero-withdrawals (CBL-28(b), CU-051/CU-001 posture) — stated in banner.
- state.find reference-input scan (pyth_price.ak:23-24; state.ak:17-33) unrenderable: no reference-input probe in the shipped registry (CU-213 recorded it genuinely absent); Pyth datum unreachable.
- is_active_withdraw_script (pyth_price.ak:26, 47-58) unrenderable: unreachable datum fields + no range-containment verb for interval.includes (CBL-18; CU-027 gap class).
- is_trusted (pyth/message.ak:15-30, 55) unrenderable: trusted_signers live in the unreachable datum; spelled signature legs attest self-consistency only since the key rides in the message.
- Certifying publish branch (pyth_price.ak:17-20) dropped at the LD-C3 single-ScriptInfo boundary; its RegisterCredential expect is unattested at the pin (CBL-09 no-guess).
- Validator parameter pyth_id (pyth_price.ak:16) not relocated — its only consumers are gapped legs (CU-016/CU-048 convention); no policy-id literal fabricated.
- Updates walk bound WS-MAX-UPDATES=16 is an artifact bound, not source policy (source list unbounded); exceeding rejects, never truncates (CU-213 idiom).
- Aiken test blocks and helpers (pyth_price.ak:60-214) not translated — test scaffolding, not on-chain policy (CU-041 test-block disposition).
- Not parsed or built by this lane (work order forbids it); locked forms expected rejected by today's route — accepted-pending-route per A6, controller verifies.

Lane uncertainties for the reviewer: 1) REWARDING-INFO TAG 2: ScriptInfo position 2 (Rewarding) follows the Plutus V3/Aiken ledger encoding and the attested TAG 0 (Minting, CU-051) / TAG 1 (Spending, LOCK) siblings, but TAG 2 itself is a first use on this surface — reviewer should confirm. 2) Credential arm order (PubKey Constr 0 / Script Constr 1) rests on CU-117's accepted banner reading, not a primary encoding source. 3) The RegisterCredential tag inside Aiken's Certificate sum type was NOT verifiable at the pin (stdlib not mirrored in the corpus) — one reason publish is dropped, not guessed. 4) Dependency pin cited as corpus mirror dir 217b5917228b + aiken.lock etag 5b972db4…; the full dependency commit hash was not derivable from the mirror. 5) Per the work order this lane ran NO parser/build — layout checks were awk/grep text inspections only; artifact is accepted-pending-route per A6 and the controller verifies.

## pascard

- Lane l88 r27 (batch C4, verified centrally):
- RECORDED GAP: this unit ships no artifact. The refused parse-only body accepts every spending-shaped input (the source has no spend arm: else fail) and rejects every gov-shaped input by construction (SpendingScript cast): r27-batteries/CU-060.prefail.json (rows reject-spend-anything, reject-spend-withdraw-shaped, accept-withdraw-valid, accept-publish-valid) logs mismatches in both directions. Wormhole signature verification and reference-input state reads are inexpressible.
- Honest guard: require(PythPriceUpdatesVerified(ctx.TxInfo)), naming the withdraw publish/verify rule (pyth_price.ak withdraw).
- Measured refusal: proposed-CU-060.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 139:11; no artifact is written. See CU-060.verification.md for commands, exits and the runner logs.
- Batteries: CU-060.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-060.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- Certifying purpose: publish leg (:17-20) reduced to header disclosure; the spending-shape body rejects certifying-shaped inputs at the SpendingScript cast, so the purpose is carried in the header only (CU-085 device, PAS-15(13)).
- Rewarding purpose: withdraw leg (:22-40) likewise rejected at the SpendingScript cast for rewarding-shaped inputs; the branch-wise relation is stated in the header (PAS-15(13)).
- Reference-input state lookup state.find (:23-24, lib/state.ak:17-33): no reference-input access, collection iteration (PAS-15(6)), or Option plumbing (PAS-15(8)).
- Withdraw-script currency check (:25-26, :47-58): needs hash equality and disjunction (PAS-15(11)), list.any over pairs (PAS-15(6)), an interval-includes verb (PAS-10 evidences only Validity endpoint checks), and own-credential inspection (no form). [CAP:HASH-BLAKE] [CAP:LOOPS]
- Price-message verification (:27-38): needs ByteArray decoding (no byte-array type), list iteration (PAS-15(6)), and a signature verb — PAS-13 evidences only the redeemer Sha256 predicate.
- Net acceptance relation: strictly WEAKER than the source's withdraw branch; identical to the publish branch within its purpose; bare accept is documented fail-open (PAS-19(c)); posture left for senior review.
- Pinned snapshot's 12 Aiken files do not include the pyth / pyth/message modules the validator imports (nor parser/types/*) — both live in the aiken.lock-pinned external dependency pyth-network/pyth-lazer-cardano (carried by the corpus at repositories/pyth-network/pyth-lazer-cardano/217b5917228b/), so those bodies are known only at use sites; pyth_state IS in the snapshot — validators/pyth_state.ak:16-17 defines the imported config (state_nft: "Pyth State", owner_nft: "Pyth Ops"), whose values feed only the already-gapped state.find leg (PAS-15(6), (8)); the price-message signature scheme is not evidenced in the snapshot.
- No datum record declared: the Pyth state is a reference-input inline datum, unreachable on this surface; PAS-18 has no redeemer constructor order to preserve. [CAP:REF-INPUT]
- Validator parameter pyth_id (state NFT policy id) neither instantiated nor fabricated (CU-025 treatment; a PAS-21(3) placeholder would mistype a PolicyId as a key hash and feed no expressible consumer).
- Sibling validators pyth_state.ak / wormhole_state.ak and lib modules are outside the pinned path — disclosed dropped alternatives (CU-056 same-repo wording); SOURCE.md and LIMITATIONS.md were NOT written by this lane (the ask restricts writes to the one artifact file), so the controller should integrate this self-report into them.

Lane uncertainties for the reviewer: 1) The corpus row (units.jsonl row 48, CC-0060) carries no explicit purpose field; the header purpose value 'certifying/rewarding + disclosure' follows the accepted CU-085 device — the controller may prefer different phrasing at integration. 2) Lane id w5-cu-060-pascard derived from PAS-21(2) and wave practice (w1-cu-0117-pascard, w4-cu-0085-pascard); grep found no pre-created W5 coverage row to match. 3) Program name PythCrosschainCardanoComponents is slug-derived per PAS-14; no WO file pins it (none exists for CU-060). 4) date 2026-09-29 self-pinned from the ask/W5-selection date. 5) Parse gate NOT run (ask + L-4 forbid); the identical-shape CU-085 artifact parsed clean per its r1 review — precedent, not a run. All source-line citations in the header were spot-verified at exact line numbers with awk during this ask.

- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-060-pyth-crosschain-cardano-components agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 100 (`DIM PriceInputs AS Integer = Ctx.Inputs`); the gap needs a source guard per the line-1 comment.
- Diagnostic-vs-capability note: the diagnostic is a shape refusal (only `DIM <name> AS <type> = <Ctx>.Datum` as the first body item of a SPENDING validator is sanctioned); the gap is the state-NFT reference-lookup, credential-binding and message-verification projection per the line-1 comment.
- Purpose gap: CERTIFYING and REWARDING CONTEXT validators spell and evaluate on this surface (probes ABA-20-certifying.abas, ABA-20-rewarding.abas); the source's certifying (publish, pyth_price.ak:17-20) and rewarding (withdraw, :22-39) legs are not rendered in this file — both keep unreached REJECTs below the check refusal; the unit ships nothing, so no posture is deployed and nothing is accepted, rejected, or fail-closed by it. Nothing here may be deployed in the source's place.
- Reference-input access and value/NFT predicates unexposed (ABA-08/ABA-20): the state.find lookup leg (pyth_price.ak:23-24, state.ak:17-33) cannot be stated.
- Credential inspection and script-hash equality unexposed (ABA-20; no ScriptHash values or Script construction): the self-credential leg (pyth_price.ak:25-26, :47-58) cannot be stated.
- Iteration gap (ABA-13): traversal of the updates redeemer list and deprecated_withdraw_scripts list (:27-38, :52-57) has no locked form.
- Crypto gap: ed25519 verification is pre-lock-only (ABA-20); binary Wormhole framing parse and any byte-array literal spelling do not exist (FAM-2/ABA-16): message verification (pyth-lazer-cardano lib/pyth/message.ak:43-72) cannot be stated.
- Validity-range gap: lower- and upper-bound fences spell (probes ABA-21-validity-start-fence.abas, ABA-21-validity-end-fence.abas); the deprecated-script window and trusted-signer window both need full-range inclusion (interval.includes) beyond the fences.
- Parameter gap: pyth_id:StateId is not rendered; PARAMETER declarations exist in the legacy shell (probe ABA-13-foreach-ok.abas declares PARAMETERs) but cannot be consumed in a SPENDING CONTEXT body (probe ABA-20-param-select.abas → [ABAS-CTX-CORE]); not relocated into a datum because that would move trusted state-NFT selection into transaction data and change the policy (ABA-24; CU-227 precedent); key CONSTs spell as values (probe ABA-16-const-key.abas) but no const literal is invented for the policy pin (FAM-2).
- Recorded gap: the unit ships no artifact; nothing is accepted, rejected, or fail-closed by it. The source accepts certificate invocations carrying a stake registration of this script and withdrawals whose staking credential is the active or validity-covered deprecated withdraw script with every redeemer message passing framing/signature/trusted-signer verification within the tx validity range.
- Parse check not run - prohibited for lanes by the ask; controller owns verification (expected accepted-pending-route at base 2c2700dc, HARNESS.md A5/A6).

Lane uncertainties for the reviewer: Parser intentionally NOT run (ask forbids it; controller verifies) - expected accepted-pending-route at base 2c2700dc per HARNESS.md A5/A6. First adabasic artifact whose source has no spending purpose at all (W1-W4 precedents always rendered a spending leg); the purpose-header value 'certifying/rewarding (source validator has no spending purpose; the spending shell is unreached)' is a new phrasing inside the established parenthetical convention - reviewer should confirm. Lane id w5-cu-060-adabasic follows accepted w4-cu-0085-adabasic precedent rather than ABA-24(2)'s literal longer wave-<unit-slug>-adabasic form. Posture record (reject-all note, not a partial leg render; the REJECTs are unreached and deploy nothing) is the one judgment to review against ABA-22. Dependency docs cited from vendored pyth-lazer-cardano/217b5917228b (aiken.lock pins 'main'), not the unit commit.

## karda

- No entry registered: source endpoints are certifying (publish) and rewarding (withdraw); no locked combinator exists for either (KRD-15(2)) and none may be fabricated as spending (CU-084/CU-104 disposition).
- Publish RegisterCredential check, state.find reference-input fetch (strict NFT value check, script credential, inline datum), and Script-credential discrimination kept as contracts — no certificates/reference-input/value/datum views, no expect (KRD-15(4)-(6)).
- Every-update message parse+verify universal kept as contract — no byte-level parsing or signature primitives on the surface; no weaker surrogate (e.g. non-empty check) fabricated; the units.jsonl-flagged VAA byte-parsing budget is unrendered. — R4BS sharpening (2026-10-13, lane R4BS, fix round 1): byte-level slicing and big-endian decode are spellable now over admissible byte operands (bytes[`slice/at/int]; KRD-34 proposal); signature verification has no function (probe: refuses KARD-E2905 unknown function) and the module needs a certifying and a rewarding endpoint while exactly one purpose combinator is allowed per artifact (probe: both in one artifact refuse KARD-E2831; the certifying combinator itself exists, certifyingValidator[BankDatumV1.BankDatum; p] checks and compiles, exit 0), so the leg stays kept as contract. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Primary-OR-any-deprecated disjunction and list.any over Pair records unspellable — no attested scalar | (census over all 119 accepted .karda artifacts: zero code-line hits, re-verified excluding only comment lines), no Pair constrType; only the two arm kernels render.
- interval.includes bound resolution (open/closed flags, infinities) gapped; kernels take resolved inclusive integers; infinite window bounds unrepresentable.
- pyth_id (StateId = PolicyId) remains a named contract parameter — no datum module to relocate into on a non-spending path, no placeholder literal (KRD-12, KRD-19(3)).
- Test scaffolding (source :60-214: test_tx, signer_ref_input, consts, six probes) not translated — host-side code.
- Net acceptance relation (stated in artifact tail): neither weaker nor stronger as a policy; deploys nothing — accepts nothing and rejects nothing.
- Route not run by this lane (L-4): `dune exec karda -- check` is controller-owned; artifact is accepted-pending-route per A6 (base-commit route rejects the locked surface per the style guide's verification note).

Lane uncertainties for the reviewer: Provenance: ran `shasum -a 256` on the pinned source; output equals e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9 (controller pre-verified). Purpose token 'certifying+rewarding' follows CU-088's combined-source-purpose record (spending/minting); sibling languages may diverge — controller reconciles. interval.includes renders over already-resolved inclusive integers per CU-089; Aiken's inclusivity-flag/infinite-bound handling is the disclosed gap, so the kernel is exact only post-resolution and infinite window bounds have no spelling. KRD-16's pinned fence mappings do not directly apply: interval-on-interval containment is not a valid_after-style fence, and no sanctioned interval view exists at all, hence full parameter relocation. pyth/message.parse_and_verify lives in the aiken.lock-pinned external package (not vendored); its contract is taken from the pinned call site and sibling lib/wormhole/vaa.ak:45-59. Karda route NOT run (lane-forbidden, L-4): accepted-pending-route per A6; controller verifies.

## cardalog

- No certifying or rewarding purpose constructor exists on the locked head schema (only spending_script attested); both source legs are unrenderable and the purpose is never swapped to spending_script.
- No reference-input read, no value/NFT predicate, no non-spent-output datum access: the state.find lookup leg (pyth_price.ak:23-24) is unrenderable.
- No withdrawn-credential vocabulary: the expect Script(hash) and both active/deprecated script-hash equalities (pyth_price.ak:25-26, 47-58) are unrenderable.
- No iteration over redeemer payload or state-carried pairs; no data-carried interval-inclusion relation (only tx_validity_start/2 over the tx's own validity field is attested).
- No byte-slice framing comparison and no ed25519 (or any locked-surface) crypto relation: per-message verification (pyth_price.ak:27-38) is unrenderable.
- Whole policy inexpressible, so posture is reject-all (CLG-17 rung (b)): acceptance set empty, strictly stronger than the source; the artifact must not be deployed in the source's place.
- pyth_id: StateId parameter is recorded only — no datum relocation (no spending datum exists; trust-model change) and no policy-id literal fabricated (CLG-10).
- Accepted-pending-route (A6): authored on the locked surface that today's check route still rejects (HARNESS.md baseline 2026-09-22); controller verifies the route.
- Test scaffolding (pyth_price.ak:60-79, 121-214) not translated; no constants fabricated from the test literals (CLG-10).

Lane uncertainties for the reviewer: Posture reconciliation risk: pilot-era CU-201 kept a succeed-always polymorphic _ScriptInfo head for a purpose-gapped source; this artifact follows the post-v1.1 W4 precedent CU-055 (reject-all with export kept) because the gapped checks gate real state transitions; the sibling AdaBasic artifact (written this wave, not touched by this lane) independently failed closed. The controller reconciles per unit. The pyth and pyth/message modules live in the pyth-network/pyth-lazer-cardano GitHub dependency (aiken.toml [[dependencies]]; aiken.lock pins version 'main'; the corpus snapshot carries it at repositories/pyth-network/pyth-lazer-cardano/217b5917228b/ — cited: lib/pyth.ak:24-36, lib/pyth/message.ak:10-23,43-72), and state and pyth_state are local modules of the pinned contracts package itself (lib/state.ak:14-38, validators/pyth_state.ak:16-17, siblings of the pinned file inside 465e8dcb5592/lazer/contracts/cardano/), all cited for facts only and read this session — a different package snapshot could shift line numbers, not facts. No parser/build/compiler run (lane law): accepted-pending-route per A6; the controller's locked-route check is the gate. Reviewer field left 'queued' per CLG-19.1.


## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a TWO-endpoint module (a certifying publish endpoint and a rewarding withdraw endpoint): certifying has no combinator (KRD-15(2) amendment keeps it recorded) and KRD-05 fixes exactly one purpose combinator per artifact (spending XOR rewarding, KRD-23), so neither endpoint can be stated alone without misrepresenting the module; the withdraw leg's body additionally needs signature-verification machinery, binary message parsing, and ledger views no locked form provides.
- Unblocks at: R3 purposes (a certifying combinator) plus a sanctioned multi-entry form; the withdraw body additionally needs the crypto-beyond-sha-ed25519 and ledger-view classes.
- Net acceptance relation: no entry is registered — the artifact accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (unchanged): a TWO-endpoint module (a certifying publish endpoint and a rewarding withdraw endpoint): certifying has no combinator (KRD-15(2) keeps it recorded) and KRD-05/KRD-23 fix exactly one purpose combinator per artifact, so neither endpoint can be stated alone; the withdraw leg's body additionally needs crypto-beyond-sha-ed25519 and ledger views. Unblocks at R3 purposes plus a sanctioned multi-entry form. R4-P2 parameterization finding: the census parameter pyth_id (StateId = PolicyId) is identity-valued — KRD-12/SUB-PARAM-1 forbid identity values in source AND sidecar (FAM-2 unchanged) — and the artifact's expressible lambdas take the relocated values as lambda binders, not declared script parameters, so the KRD-29 channel has no consuming entry here.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- cabol #2: - state.find reference-input scan (pyth_price.ak:23-24; state.ak:17-33) unrenderable: no reference-input probe in the shipped registry (CU-213 recorded it genuinely absent); Pyth datum unreachable.
- pascard #3: - Reference-input state lookup state.find (:23-24, lib/state.ak:17-33): no reference-input access, collection iteration (PAS-15(6)), or Option plumbing (PAS-15(8)).
- pascard #8: - No datum record declared: the Pyth state is a reference-input inline datum, unreachable on this surface; PAS-18 has no redeemer constructor order to preserve.
- adabasic #2: - Reference-input access and value/NFT predicates unexposed (ABA-08/ABA-20): the state.find lookup leg (pyth_price.ak:23-24, state.ak:17-33) cannot be stated.
- karda #2: - Publish RegisterCredential check, state.find reference-input fetch (strict NFT value check, script credential, inline datum), and Script-credential discrimination kept as contracts — no certificates/reference-input/value/datum views, no expect (KRD-15(4)-(6)).
- cardalog #2: - No reference-input read, no value/NFT predicate, no non-spent-output datum access: the state.find lookup leg (pyth_price.ak:23-24) is unrenderable.

Per-language terminal state of the class in this unit (ship-or-record,
WO-R4C-RI; the class = presence/count/fold over the reference-input set):

- cabol — census form LANDED this wave: presence/count
  `count-tx-reference-inputs` / `count-tx-reference-inputs-at-script`
  join the existing fold (`sum-reference-input-value-of-asset`), reads
  (`read-reference-input-datum-field-{int,bytes,data}`) and the
  token-keyed `SELECT ... REFERENCE-INPUT ... CONTAINING ASSET`
  selection (CBL-44 proposal; value-level tests in
  test/test_call_cps.ml). This artifact keeps its recorded posture and
  its bytes; the reference-input census legs of the bullets above are
  surface-expressible as of this landing, and every other named
  co-blocker stands as recorded.
- karda — census form LANDED this wave: the `reference_inputs`
  checked-view domain (KRD-31 proposal) —
  ``tx[`reference_inputs;`count_at(party)]``,
  ``tx[`reference_inputs;`lovelace_at(party)]``,
  ``tx[`reference_inputs;`asset_at(party;cs;tn)]``, and the party-less
  fold ``tx[`reference_inputs;`asset(cs;tn)]`` (read, never spent).
  Reference-input DATUM reads stay recorded (the datum views are
  outputs-only; unblocking: the datum-view extension over the
  reference side). This artifact keeps its recorded posture and its
  bytes; other named co-blockers stand as recorded.
- pascard — RECORDED: the missing form is a `Context.Tx.`
  reference-inputs guard on the PAS-24 value-predicate idiom (e.g.
  `ReferencesScriptAtLeast(cred, n)`); the teaching fixture hard-codes
  the reference-input side empty (field 1 of
  `Sc_fixture.data_txinfo_stub`, src/kernel/sc_fixture.ml) and the
  shared kernel builder is outside a lane's ACL, so the form cannot be
  value-verified this wave. Unblocking: the fixture parameter
  (substrate item) plus the predicate-family extension.
- adabasic — RECORDED: ABA-08 pins context access to
  `Ctx.Signers`/`Ctx.ValidityStart`; the missing form is an ABA-25-family
  REQUIRE predicate over reference inputs (e.g.
  `REFERENCE_INPUTS_AT_SCRIPT_AT_LEAST(cred, n)`); the same shared
  Sc_fixture unblocking as pascard applies.
- cardalog — RECORDED: the missing form is the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.
