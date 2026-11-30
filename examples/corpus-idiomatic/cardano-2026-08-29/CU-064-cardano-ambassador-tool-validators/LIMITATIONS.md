# LIMITATIONS — CU-064-cardano-ambassador-tool-validators

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- LIMITATIONS.md not written: it is a second file outside this lane's one-artifact constraint; the full CBL-26/CBL-28 gap record and net-acceptance sentence live in the artifact banner for the controller to mirror into the unit LIMITATIONS.md (A10).
- SOURCE.md/VERIFICATION.md not written (same one-file constraint; controller infrastructure).
- No parse/build run — forbidden by the ask; controller verifies (checklist A6 expects exit-1 on locked forms from the pre-lock route).
- Artifact accepts nothing by design (fail-closed reject-all on the inexpressible burn legs); this is the recorded posture, not a route failure.
- Sibling ambassador-tool validators (oracle, counter, member, etc.) are outside the corpus row's single pinned path and are not rendered; only proposal/spend.ak is the unit subject.

Lane uncertainties for the reviewer: cocktail's own source (policy_only_minted_token, value_policy_info) is not in the pinned snapshot (aiken.lock lists only stdlib+vodka; no vendored copy anywhere in the corpus); its semantics are pinned from usage sites spend.ak:21-23, the repo spec spec/5_proposal/spend.md:16-18, and the repo tests validators/tests/proposal/spend.ak:19-123 — stated as such in the banner. base-commit recorded as the campaign pin 2c2700dcc... (style-guide/precedent value; git commands forbidden this ask, so HEAD not re-checked). Lane id w5-cu-064-cabol follows the W1-W4 artifact practice (w<wave>-cu-<nnn>-cabol); CBL-30(2)'s 'wave-<unit-slug>-cabol' wording could alternatively admit wave-cu-064-cardano-ambassador-tool-validators-cabol. Parser/compile verification NOT run (forbidden); locked tagged-LINKAGE forms are expected accepted-pending-route per style-guide checklist A6.

## pascard


- Whole source policy stays off-surface on the locked pascard surface; expressible subset is the spending program shell alone (header records this per PAS-19).
- Oracle leg dropped: no reference-input accessor, no find-with-predicate scan, no Option handling (PAS-15(6), (8)); no Value quantity lookup (PAS-15(12)); no inline-datum decode form. [CAP:REF-INPUT] [CAP:OUTPUT-SCAN] [CAP:VALUE-SUM]
- Own-input lookup by output reference (find_input, spend.ak:19) dropped: inputs scan + Option (PAS-15(6), (8)).
- Token-identity recovery (value_policy_info, spend.ak:21-22) dropped: Value operation (PAS-15(12)).
- Mint burn check (policy_only_minted_token with -1, spend.ak:23) dropped: no evidenced mint accessor (PAS-11; PAS-15(11), (12)); negative quantity and no-other-policy confinement unspellable; FC04 MintsExactlyOne/AuthoritySpent are minting-purpose forms, not reused under spending (CU-084 twin disposition) [CAP:MINT].
- Validator parameter oracle_nft: PolicyId has no surface form; no datum-relocation (would change trust model) and no placeholder const fabricated (PAS-21(3), A7).
- RECORDED GAP (lane l88 r27, ADDENDUM 13(3)): the unit ships no artifact. The bare-accept shell is fail-OPEN (accepts spends lacking the oracle reference input or the exact -1 burn, both rejected by the source; value-proven by r27 battery CU-064.prefail). The burn guard cannot be restored on the locked surface, so the unit declares the honest `ProposalTokenBurnt` predicate and refuses with the located `[PASC-EP-E008] unknown predicate 'ProposalTokenBurnt'`; `pascard parse` still exits 0. R27 battery CU-064.json: CLAIM-VERIFIED RECORDED-GAP.
- No datum record declared: Option<ProposalDatum> envelope unspellable (PAS-15(8)) and ProposalDatum's receiver: Address / metadata: Data are outside evidenced field types (PAS-04, PAS-15(10)); a typed-datum shell would add a Just/shape rejection the source does not make. [CAP:DATUM-NESTED]
- No redeemer enum exists in the source; PAS-18 constructor-order preservation not applicable (recorded).
- Net acceptance relation: artifact strictly weaker than source (bare accept accepts a strict superset; source rejects when any expect/leg fails); no leg stronger - a recorded deviation, not a silence (PAS-19(c)).
- Parse gate NOT run by this lane (ask forbids builds/parsers; plan L-4/A5) - controller must run 'dune exec pascard -- parse <artifact>' and record VERIFICATION.md.

Lane uncertainties for the reviewer: 1) The cocktail dependency (value_policy_info, policy_only_minted_token) is NOT vendored in the pinned snapshot (aiken.lock lists only stdlib v2.2.0 + vodka 0.1.13; the corpus row records the same), so its helpers are characterized from use sites (spend.ak:21-23), the repo spec (spec/5_proposal/spend.md:16-18), and the pinned lib/utils.ak+types.ak only - the posture is unaffected since every leg is inexpressible on any reading, but the header's cocktail semantics are use-site grounding, not cocktail source. 2) PAS-19 says review sets the posture when the whole policy is inexpressible: the senior reviewer must confirm bare-accept fail-open (CU-084 precedent) is the intended rung here. 3) The units.jsonl note calls the cocktail helper scans 'expressible' (corpus-general sense); on the pascard locked surface they are below the expressive subset (PAS-15(6)/(8)/(12)) - wording difference is deliberate, not a contradiction.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-064-cardano-ambassador-tool-validators agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 90 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is oracle reference lookup, own-input value + single-token burn per the header.
- Recorded gap (ABA-22 rung b): oracle reference-input lookup (spend.ak:16-18, utils.ak:13-32), own-input resolution (:19), own-input value match (:21-22), mint burn gate (:23) all inexpressible; the unit ships no artifact (refuses at line 90), so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it.
- No iteration on the locked surface (ABA-13): the reference-input list scan (utils.ak:17-23) is a gap.
- Value/token predicates unattested (ABA-20): value_policy_info, quantity_of==1, policy_only_minted_token unmapped.
- USES/DIM omitted: source binds _datum unused (spend.ak:9); a stand-in ProposalDatumV1 decode would add a reject condition the source never imposes (CU-085/CU-087/CU-060 posture).
- oracle_nft PolicyId parameter recorded, not relocated: no parameter construct, no constant-literal spelling (FAM-2/ABA-16), no placeholder-const alternative (ABA-24); datum relocation would move trusted oracle selection into transaction data.
- cocktail helper body unavailable in snapshot (aiken.lock: stdlib v2.2.0, vodka 0.1.13 only); burn-gate semantics from call site spend.ak:23 alone.
- Source else(_) { fail } (spend.ak:26-28) realized by the SPENDING CONTEXT boundary (all six purposes compile and evaluate — probes ABA-20-certifying.abas, ABA-20-voting.abas, ABA-20-proposing.abas, ABA-20-minting-own.abas — but this source's fallback is spend-scoped, so no purpose swap is rendered).
- SELECT CASE/REQUIRE omitted: the source gates on neither redeemer nor datum; adding either would strengthen the policy beyond the source.
- Header line 6 (source-sha256) is 81 columns - comment-only over-width, CU-041 header precedent.
- Parse route NOT run (work order forbids parsers/builds; controller verifies): expect accepted-pending-route (A5/A6) at base 2c2700dcc; checks I ran were hash (shasum -a 256, matched twice), citation verification against source lines, and artifact structure greps (tabs, statement forms, indent).

Lane uncertainties for the reviewer: 1) policy_only_minted_token semantics recorded from the call site alone (spend.ak:23): the cocktail package is not vendored in the snapshot and aiken.lock pins only stdlib v2.2.0 + vodka 0.1.13, so "mint solely that token at -1" is the call-site reading; net-relation wording hedges accordingly. 2) Bare top-level REJECT mirrors the source's redeemer-less, datum-ignoring gate; shape attested by queued CU-060 and reviewed CU-084..087, but a degenerate always-reject policy is inherently a reviewer-confirm item. 3) The USES-omission rationale differs from CU-060's: here the datum exists upstream (ProposalDatum, types.ak:102-107) but is never read; a DIM would add a reject the source never imposes (None-datum spends accepted upstream). Reviewer token left queued; reviewer fills it at acceptance.

## karda

- Reference-input, own-input-value, and mint-field TxInfo views do not exist on the locked surface (KRD-15(5)/(6)) — the oracle scan, token identification, and burn legs stay contract, not code.
- No expect-failure decode or list.find-with-predicate vocabulary (KRD-15(4) family) — the typed OracleDatum/Option decodes stay contract.
- Datum-less spending unattested (KRD-15(3)) — required-Just datum added; acceptance-moot because the body rejects every input.
- PolicyId datum-field spelling module-owned (only PubKeyHash/POSIXTime attested) — gap recorded per CU-094/CU-124 convention.
- Parameter relocated to output-datum configuration (KRD-19(3)) — instance/trust-model change, disclosed; differs from the AdaBasic sibling only by surface capability (its datum-less spending form), unit subject consistent, both reject-all.

Lane uncertainties for the reviewer: 1) cocktail helpers (policy_only_minted_token, value_policy_info) are not vendored: aiken.lock pins only stdlib v2.2.0 + vodka 0.1.13 (verified first-hand), so the burn-gate reading is from the call site alone; the AdaBasic sibling records the same reading. 2) PolicyId's exact byte-width is not re-verified (stdlib not vendored); the artifact only claims the module owns the field spelling. 3) The karda surface check route was NOT run: the ask forbids parsers/compilers (controller verifies); per the style guide's verification note the base-commit route rejects the locked surface anyway, so A6 accepted-pending-route applies at the wave gate.

## cardalog

- All four source policy gates are unspellable on the locked surface; artifact is reject-all (entry with no clause) and must not be deployed in the source's place.
- Spending-purpose boundary shell deliberately refused (would accept any spend of the proposal UTxO without the burn); rationale recorded in header.
- No datum module imported: source never decodes its Option<ProposalDatum> datum; a stand-in module would fabricate an unused construct.
- Accepted-pending-route per A6: locked-form artifact not checkable by today's cardalog route; per work order this lane ran no builds, parsers, or compilers (controller verifies).
- No LIMITATIONS.md written: the ask restricts this lane to one artifact file; all gap/posture disclosure lives in the % header per the CU-060/CU-116 single-file convention.

Lane uncertainties for the reviewer: 1. cocktail (value_policy_info, policy_only_minted_token) is not vendored in the snapshot (on-chain/aiken.lock:4-24 pins only stdlib v2.2.0 + vodka 0.1.13; no cocktail dir under on-chain/); its semantics are read from call sites alone, with the burn reading additionally grounded by the repo's own spec (spec/5_proposal/spend.md:16-18, 'Proposal token in own input is burnt') — a stronger ground than the sibling .abas had. 2. Base commit 2c2700dcc... cited from the sibling artifacts' headers (the ask prohibits git commands, so HEAD was not checked). 3. Reviewer field left 'queued' per CLG-19.1; controller fills after review.

## R4RI reference-input census record (2026-10-13, lane R4RI)
The unit's reference-input-access bullets (the goal SS0.4 class;
census: 135 class bullets across 26 units this wave — seed patterns
plus the 13 hand-verified loose-spelling INs, all adjudications in the
lane report):

- pascard #2: - Oracle leg dropped: no reference-input accessor, no find-with-predicate scan, no Option handling (PAS-15(6), (8)); no Value quantity lookup (PAS-15(12)); no inline-datum decode form.
- adabasic #1: - Whole policy fail-closed (ABA-22 rung b): oracle reference-input lookup (spend.ak:16-18, utils.ak:13-32), own-input resolution (:19), own-input value match (:21-22), mint burn gate (:23) all inexpressible; artifact accepts nothing, strictly stronger than the source on every input.
- adabasic #2: - No iteration on the locked surface (ABA-13): the reference-input list scan (utils.ak:17-23) is a gap.
- karda #1: - Reference-input, own-input-value, and mint-field TxInfo views do not exist on the locked surface (KRD-15(5)/(6)) — the oracle scan, token identification, and burn legs stay contract, not code.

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

## karda r34 battery (CU-064)

- RECORDED GAP (lane 90 r31): REJECTED proposal-token burns the source ACCEPTS (spend.ak:23); converted to a located
  KARD-E2905 refusal (`OnlyProposalTokenBurned`), no artifact ships. Gap proof:
  r34-batteries/CU-064-cardano-ambassador-tool-validators.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-064-cardano-ambassador-tool-validators.log (CLAIM-VERIFIED).
