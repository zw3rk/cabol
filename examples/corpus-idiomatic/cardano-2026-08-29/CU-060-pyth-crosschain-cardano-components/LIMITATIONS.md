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

- Lane w3d3 (FAITHFUL, 2026-12-09, Wave 3d-3): the r27 refusal form is retired and the unit ships an artifact. A dual-purpose validator over the original wire shape, dispatched by `case Ctx.ScriptInfo of Certifying/Rewarding`; other purposes have no arm and reject (pyth_price.ak:42-44; battery rows spending-purpose-rejects, minting-purpose-rejects, voting-purpose-rejects, proposing-purpose-rejects; the certifying and rewarding arms are exercised by register-credential-certificate-accepts and single-real-price-accepts). publish (:17-20): the ScriptInfo certificate must be the RegisterCredential constructor. withdraw (:22-40): the redeemer is the strict List<ByteArray> of updates; the state is the FIRST reference input whose value is, besides Ada, exactly the policy PythId holding exactly the one asset `Pyth State` at quantity one (assets.has_nft_strict), which must sit at a script payment credential with an inline datum (lib/state.ak:17-33) and cast to the whole Pyth record (every governance field, signer entry and deprecated entry is read); the withdrawn credential must be a script that is the active withdraw_script or a deprecated entry whose window includes the validity range (:25-26, :47-58), with interval.includes and interval.is_empty written out over the raw validity Interval (`Validity as TInterval`; stdlib v3.0.0 interval.ak:388-411, :653-664, :823-879); every update is framed (magic b9011a82, 64-byte signature, 32-byte key, little-endian u16 size, exactly that many payload bytes, nothing after), verified with VerifyEd25519 over the payload only, and the key's FIRST trusted_signers entry must include the validity range (message.ak:43-72). pyth_id is the PARAMETER PythId from the `--params` sidecar (r37-batteries/CU-060.params.json). Battery r37-batteries/CU-060.json: 73 rows (22 accepts, 51 rejects), default and -O1 agree; rows 1-6 are the source's own tests (:121-214).
- Library provenance (lane w3d3): pyth and pyth/message are the aiken.lock-pinned dependency pyth-network/pyth-lazer-cardano (aiken.toml version main), outside the pinned snapshot. They were read at revision 217b5917228b17f015719b27dd616a75ad6bd800, the head of main when aiken.lock was generated; a floating `main` could differ, so the claim is bound to that revision. Updates other than the source's own test message are signed with PyNaCl ed25519 over fixed seeds.
- Disclosed out-of-battery corners (lane w3d3): verdicts are source-derived (the Aiken original was not executed); the Certificate payload beyond its constructor tag is not read (the source pattern is RegisterCredential with any fields); the zero-field interval bound constructors are read by tag only; non-canonical Plutus Data encodings of the state record are not exercised. Disclosed differences: none (0 rows).
- (retired form, superseded w3d3) Lane l88 r27 (batch C4, verified centrally):
- (retired form, superseded w3d3) RECORDED GAP: this unit ships no artifact. The refused parse-only body accepts every spending-shaped input (the source has no spend arm: else fail) and rejects every gov-shaped input by construction (SpendingScript cast): r27-batteries/CU-060.prefail.json (rows reject-spend-anything, reject-spend-withdraw-shaped, accept-withdraw-valid, accept-publish-valid) logs mismatches in both directions. Wormhole signature verification and reference-input state reads are inexpressible.
- (retired form, superseded w3d3) Honest guard: require(PythPriceUpdatesVerified(ctx.TxInfo)), naming the withdraw publish/verify rule (pyth_price.ak withdraw).
- (retired form, superseded w3d3) Measured refusal: proposed-CU-060.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 139:11; no artifact is written. See CU-060.verification.md for commands, exits and the runner logs.
- (retired form, superseded w3d3) Batteries: CU-060.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-060.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches).

- (retired form, superseded w3d3) Certifying purpose: publish leg (:17-20) reduced to header disclosure; the spending-shape body rejects certifying-shaped inputs at the SpendingScript cast, so the purpose is carried in the header only (CU-085 device, PAS-15(13)).
- (retired form, superseded w3d3) Rewarding purpose: withdraw leg (:22-40) likewise rejected at the SpendingScript cast for rewarding-shaped inputs; the branch-wise relation is stated in the header (PAS-15(13)).
- (retired form, superseded w3d3) Reference-input state lookup state.find (:23-24, lib/state.ak:17-33): no reference-input access, collection iteration (PAS-15(6)), or Option plumbing (PAS-15(8)).
- (retired form, superseded w3d3) Withdraw-script currency check (:25-26, :47-58): needs hash equality and disjunction (PAS-15(11)), list.any over pairs (PAS-15(6)), an interval-includes verb (PAS-10 evidences only Validity endpoint checks), and own-credential inspection (no form). [CAP:HASH-BLAKE] [CAP:LOOPS]
- (retired form, superseded w3d3) Price-message verification (:27-38): needs ByteArray decoding (no byte-array type), list iteration (PAS-15(6)), and a signature verb — PAS-13 evidences only the redeemer Sha256 predicate.
- (retired form, superseded w3d3) Net acceptance relation: strictly WEAKER than the source's withdraw branch; identical to the publish branch within its purpose; bare accept is documented fail-open (PAS-19(c)); posture left for senior review.
- (retired form, superseded w3d3) Pinned snapshot's 12 Aiken files do not include the pyth / pyth/message modules the validator imports (nor parser/types/*) — both live in the aiken.lock-pinned external dependency pyth-network/pyth-lazer-cardano (carried by the corpus at repositories/pyth-network/pyth-lazer-cardano/217b5917228b/), so those bodies are known only at use sites; pyth_state IS in the snapshot — validators/pyth_state.ak:16-17 defines the imported config (state_nft: "Pyth State", owner_nft: "Pyth Ops"), whose values feed only the already-gapped state.find leg (PAS-15(6), (8)); the price-message signature scheme is not evidenced in the snapshot.
- (retired form, superseded w3d3) No datum record declared: the Pyth state is a reference-input inline datum, unreachable on this surface; PAS-18 has no redeemer constructor order to preserve. [CAP:REF-INPUT]
- (retired form, superseded w3d3) Validator parameter pyth_id (state NFT policy id) neither instantiated nor fabricated (CU-025 treatment; a PAS-21(3) placeholder would mistype a PolicyId as a key hash and feed no expressible consumer).
- (retired form, superseded w3d3) Sibling validators pyth_state.ak / wormhole_state.ak and lib modules are outside the pinned path — disclosed dropped alternatives (CU-056 same-repo wording); SOURCE.md and LIMITATIONS.md were NOT written by this lane (the ask restricts writes to the one artifact file), so the controller should integrate this self-report into them.

(retired form, superseded w3d3) Lane uncertainties for the reviewer: 1) The corpus row (units.jsonl row 48, CC-0060) carries no explicit purpose field; the header purpose value 'certifying/rewarding + disclosure' follows the accepted CU-085 device — the controller may prefer different phrasing at integration. 2) Lane id w5-cu-060-pascard derived from PAS-21(2) and wave practice (w1-cu-0117-pascard, w4-cu-0085-pascard); grep found no pre-created W5 coverage row to match. 3) Program name PythCrosschainCardanoComponents is slug-derived per PAS-14; no WO file pins it (none exists for CU-060). 4) date 2026-09-29 self-pinned from the ask/W5-selection date. 5) Parse gate NOT run (ask + L-4 forbid); the identical-shape CU-085 artifact parsed clean per its r1 review — precedent, not a run. All source-line citations in the header were spot-verified at exact line numbers with awk during this ask.

- (retired form, superseded w3d3) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-060-pyth-crosschain-cardano-components agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- Wave 3d-3 state: FAITHFUL. 73-row dual-verdict battery at default and -O1 (approved pluc, default and -O1 agree): 22 accept/accept, 51 reject/reject, 0 disclosed. Open-world Structured BASIC (`VALIDATOR PythPrice MULTI CONTEXT Ctx` with a CERTIFYING and a REWARDING arm) through the shared `Cardano_ir` lowering, with no per-contract recognizer. Every other purpose reaches else(_) fail and rejects (pyth_price.ak:42-44).
- publish (pyth_price.ak:17-20): the certificate in the ScriptInfo (Ctx.Cert, not the transaction certificate list) must be the Constr-0 RegisterCredential; the redeemer is Never and is not read.
- withdraw (pyth_price.ak:22-40): the redeemer is the strict List<ByteArray> of updates; the state is the FIRST reference input whose value is, besides Ada, exactly the policy pyth_id holding exactly the one asset `Pyth State` at quantity one (assets.has_nft_strict, stdlib v3.0.0), which must sit at a script payment credential with an inline datum (state.ak:17-33) and cast to the whole Pyth record (governance, trusted_signers, deprecated_withdraw_scripts, withdraw_script; lib/pyth.ak:24-36); a later carrier is never tried. The withdrawn credential must be a script that is the active withdraw_script or a deprecated entry whose window includes the validity range (pyth_price.ak:25-26, :47-58), with interval.includes and interval.is_empty written out over inclusive-normalised bounds (stdlib v3.0.0 interval.ak:388-411, :653-664, :823-879). Every update is parsed (magic b9011a82, 64-byte signature, 32-byte key, little-endian u16 size, exactly that many payload bytes, nothing after) and verified with VERIFY_ED25519 over the payload only, and the key's FIRST trusted_signers entry must include the validity range (message.ak:15-23, :43-72).
- Deployment: pyth_id is the PARAMETER PythId (the state-NFT policy id) from the `--params` sidecar.
- Library provenance: pyth and pyth/message are the aiken.lock-pinned dependency pyth-network/pyth-lazer-cardano (aiken.toml version main), outside the pinned snapshot. They were read at revision 217b5917228b17f015719b27dd616a75ad6bd800, the head of main when aiken.lock was generated (etag timestamp 2026-07-30); a floating `main` could differ from that revision, so the claim is bound to it. The source's own tests (pyth_price.ak:121-214) are battery rows 1-6; the message tests are signed with PyNaCl ed25519.
- Disclosed differences: none (0 rows). Not battery-witnessed and not claimed: the verdicts are source-derived (the Aiken original was not executed); the Certificate payload beyond its constructor tag is not read (the source pattern is `RegisterCredential { .. }`); the zero-field interval bound constructors are read by tag only; and non-canonical Plutus Data encodings of the state record are not exercised.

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

Wave 3d-3 pass 3 rewrote the artifact in the open-world surface; the reject-all posture is retired.
FAITHFUL: 73 battery rows (22 accept / 51 reject), default and -O1, zero disclosed rows.

- Three entry clauses: certifying (RegisterCredential tag from certifying_cert/2, pyth_price.ak:17-20), rewarding (the withdraw leg, :22-40), and no clause for every other purpose (else fail, :42-44).
- State lookup (:23-24, state.ak:17-33): first tx_ref_input/3 whose out_value_data/2 is exactly Ada plus the one `Pyth State` NFT of pyth_id (assets.has_nft_strict), then script credential and inline datum; later carriers are never tried.
- The Pyth cast (:23) is rendered strictly: governance fields, every trusted_signers entry and every deprecated_withdraw_scripts entry (key/value types, interval bound tags and closures).
- is_active_withdraw_script (:47-58) and message.is_trusted use a written-out interval.includes (stdlib v3.0.0 is_empty and compare_bound with inclusive-normalised bounds).
- Each update is parsed by slice_bytes/4 framing (magic, 64-byte signature, 32-byte key, little-endian u16 size, exact length) and verified with verify_ed25519 over the payload; the key's first trusted_signers entry must include the validity range.
- pyth_id: StateId is a `:- param(pyth_id, policy_id)` bound from the sidecar.
- Not exercised: the Certificate payload beyond its constructor tag (a RegisterCredential with a malformed field is accepted), non-canonical Plutus Data encodings of the state record, and the on-chain size of the artifact (the strict decode and the fold unrolling make it large; cost was not measured here).
- Test scaffolding (pyth_price.ak:60-79, 121-214) is not policy; its constants are reused as battery fixtures.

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
- cardalog — RESOLVED (Wave 3d-3 pass 3, tx_ref_input/3); the historical note on the reference-input relation
  family on the XR/ML reserved-relation idiom
  (`tx_reference_input(script_hash::out)` semidet +
  `reference_input_count(integer::out)` det) with the
  `?reference_inputs` analyze-fixture threading — a carrier design at
  the ML/XL relation-lane scale. Unblocking: a future relation-family
  lane.
