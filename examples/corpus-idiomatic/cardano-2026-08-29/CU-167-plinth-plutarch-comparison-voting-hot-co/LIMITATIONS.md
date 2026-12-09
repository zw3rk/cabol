# LIMITATIONS — CU-167-plinth-plutarch-comparison-voting-hot-co

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the retired aggregate `value-spent-of-asset == 1` restatement and the VALUE SPACES credential placeholder are replaced by the source's own per-input existential on the ledger wire shape. csData and tnData (Voting.hs:89-90) are CBL-41 SCRIPT-PARAMETERS (CS-DATA, TN-DATA, raw Data) supplied from the sidecar CU-167-*.params.json; they are compared with equalsData (`data-equals`), as `pfstBuiltin # pair #== csData` does.
- The transaction inputs are walked in order. An input holds the NFT when the FIRST currency entry of its resolved output Value equal to csData (pfindCSEntry, :34-44) has a FIRST token entry equal to tnData (pfindTNEntry, :46-56) with quantity exactly 1 (`pasInt ... #== 1`). Later duplicate currency or token entries are not consulted (rows pin first-entry-1 accepts and first-entry-2 rejects). Guard flags stop further reads once an input holds the NFT, so a later malformed value is never decoded (lazy `any`, :64-74); a non-map Value met before the holding input faults and rejects (`pasMap`). Reference inputs, outputs and the mint are not searched.
- Non-voting purposes reject at the tagged LINKAGE boundary (VOTING-INFO TAG VOTING, Constr 4 [Voter]), the spelling of the source `_ -> perror` arm (:95); the voter payload kind (credential/DRep) and the redeemer are never read, as in the source.
- Net acceptance relation: FAITHFUL. The 24-row wire battery (9 accepts, 15 rejects, approved pluc, default and -O1) matches the original verdict on every row; 0 gap rows. The split-credential corner that the retired aggregate form rejected (two inputs carrying 1 each) now accepts, as the source does. Disclosure: the exact wire arity of the Voter constructor payload is declared as one opaque field; no row feeds a malformed ScriptInfo beyond the purpose-tag twins.

## pascard

- Lane w3a (2026-12-07, Wave 3A FAITHFUL, ADDENDUM 13(3)): the retired-verb form (SpendsAssetAtLeast, refused with [PASC-EP-E011] since Wave 2) is replaced by a compositional rendering of the whole validator mkVotingValidator (Voting.hs:89-95). The ScriptInfo must be a voting purpose (the TVotingScript cast); the perror arm (Voting.hs:95); it takes every other purpose;  ; some transaction input must hold exactly one unit of the (cs, tn) committee credential NFT (panyInputHasNFT, Voting.hs:64-74; pfindTNEntry quantity == 1, Voting.hs:46-56). csData and tnData (Voting.hs:89-90); they are the currency symbol and the token name, the typed script parameters Cs: PolicyId and Tn: AssetName valued from the deployment sidecar r37-batteries/CU-167.params.json (the earlier token-name literal is gone). Every Tx.Inputs element is cast as a TxIn record and its Resolved field as a TxOut, and its (Cs, Tn) quantity is compared with 1 per input, so the source's per-input == 1 test is exact (the earlier sum narrowing and its fail-closed row FAILCLOSED-two-inputs-1-and-5 are gone: row acc-two-inputs-1-and-5 now accepts like the source). The voter payload and the redeemer are not read, like the source. Battery r37-batteries/CU-167.json value-proves 18 rows at default and -O1 with the pinned pluc: all 7 source-accepts are accepted (rows acc-input-holds-nft, acc-nft-second-input, acc-two-inputs-1-and-5, acc-nft-with-other-assets, acc-voter-drep-kind, acc-qty-1-in-two-inputs, acc-duplicate-currency-first-entry-holds-1) and all 11 source-rejects are rejected (rows rej-duplicate-currency-first-entry-holds-2, rej-no-nft, rej-qty-2, rej-qty-5-only, rej-wrong-token-name, rej-wrong-currency, rej-nft-only-in-reference-input, rej-nft-only-in-output, rej-nft-only-minted, rej-spend-purpose-twin, rej-mint-purpose-twin). No fail-open and no fail-closed row.
- The source reads a Value by pfindCSEntry and pfindTNEntry (Voting.hs:34-56); the artifact agrees on a Value that lists the same currency twice, which the ledger never builds (rows acc-duplicate-currency-first-entry-holds-1, rej-duplicate-currency-first-entry-holds-2).
- (retired form, superseded w3a) the r32 PARTIAL form used the retired verb with a sum narrowing (>= 1 and not >= 2); the r32 battery covered the pre-Wave-2 surface and is no longer a live claim.

## adabasic

- Wave 3c-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Voting VOTING CONTEXT Ctx` with `PARAMETER Cs AS PolicyId` and `PARAMETER Tn AS AssetName`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 recorded gap is gone. Result: FAITHFUL, 22 battery rows (8 accept/accept, 14 reject/reject, 0 disclosed; approved pluc, default and -O1).
- The validator runs only for a voting ScriptInfo (Voting.hs:93-94) and every other purpose is rejected (Voting.hs:95); it accepts iff some transaction input carries exactly one unit of the (Cs, Tn) credential NFT (panyInputHasNFT, Voting.hs:64-74, with the quantity == 1 test at Voting.hs:52), read per input through `FOR EACH I IN Ctx.Inputs` and `IN_ASSET(I, Cs, Tn) = 1`.
- csData and tnData (Voting.hs:89-90) are the script parameters Cs and Tn, valued per instance from the `--params` sidecar; the voter payload and the redeemer are not read, like the source.
- Rows cover duplicate currency and duplicate token-name entries (first match decides, Voting.hs:34-56), reference inputs, outputs and mints (not counted, Voting.hs:82-83), and spending, minting and rewarding purpose twins (Voting.hs:95); every row is cited to Voting.hs lines and carries the original's verdict.

## karda

- Wave 3d (open-world re-expression): `PlutusV3.voting[Unit; vote]` with the any-input-holds-one-NFT fold over the input asset column (`tx.in.asset . (nftCs; nftTn)` with at least one input reading exactly 1). The rendered subject is mkVotingValidator, the hot-credential NFT voting check (Voting.hs:80-95).
- Check (Voting.hs:80-83): some transaction input holds exactly one unit of the (cs, tn) token, matching the source's panyInputHasNFT (Voting.hs:64-74) with the per-entry quantity == 1 demand (pfindTNEntry, Voting.hs:52). The (cs, tn) pair are validator parameters (Voting.hs:80): the instance literals nftCs (28-byte 0xcc literal) and nftTn ("NFT", 0x4e4654, as the row args encode it), one artifact per deployment, the same per-instance property the source gets from its parameters.
- Redeemer: absent from the source entry point (Voting.hs:80 binds csData, tnData and ctx only), so the Unit redeemer codec decodes Constr 0 [] and any other redeemer shape rejects on both sides. The voter payload inside the voting ScriptInfo is never read (Voting.hs:93), so any voter kind verifies as the source verifies it.
- Non-voting purposes: the voting combinator pins the voting purpose (Voting.hs:92-95); Spending and Minting ScriptInfo reject on both sides, as the source's `_ -> perror` arm does.
- Net acceptance relation: FAITHFUL. 18-row original-shaped battery, 7 original accepts, 11 original rejects, 18 MATCH + 0 disclosed DIFFs, 0 wrong-accepts, default and -O1 agree under the pinned pluc.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

Lane uncertainties for the reviewer: License: MIT (pinned snapshot). Reviewer: queued, never self-accept. Source hash verified this session (fetch-manifest sha256 verified). Note: the row args encode the instance token name as "NFT" (0x4e4654); the sibling r37 params file records "CNFT" (0x434e4654) — the artifact follows the args, which the original verdicts describe.

## cardalog

- Voting purpose itself is inexpressible on the locked surface (no voting purpose constructor attested); purpose carried in header only — never swapped to spending_script, which would invert the source's gate.
- Input enumeration, per-input output resolution, nested value/map walk, and the quantity==1 test are recorded capability gaps (CLG-15); the expressible subset is empty — unlike CU-164 there is not even a signature leg to render (source reads no signer, validity bound, redeemer payload, or datum).
- Net acceptance relation: strictly stronger than the source — empty acceptance set; every context rejects including every context the source accepts (disclosed liveness loss, CLG-17).
- cs/tn stay uninstantiated deploy-time parameters; no currency-symbol/token-name literal carrier exists (pkh/1 is payment-key-hash only, LD-D4).
- Text-level mechanical checks only (ASCII, paren balance, forbidden-form scan, directive order); no compiler-level validation was permitted.

Lane uncertainties for the reviewer: 1) LIMITATIONS.md not written: the work order restricts this lane to exactly one artifact file, so the full gap record lives in the artifact header, following the same-repo W5 precedent CU-162 (which also has no unit LIMITATIONS.md); the controller owns unit-level reconciliation. 2) No parse/plan/check/build was run — the work order forbids it; the artifact is accepted-pending-route per A6 (recorded in header); the controller verifies. 3) Lane id spelled w5-cu-167-cardalog matching same-repo CU-162's W5 form; corpus practice is inconsistent (CU-143 zero-pads, the pascard/abas siblings differ) — controller may normalize. 4) The Plinth twin VotingPlinth.hs (sha256 755961a8…, recomputed, matches the sibling-cited value) is disclosed as a recorded variant, not translated — outside the row-pinned hash.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: the VOTING purpose (the source's sole endpoint): no voting combinator exists (the KRD-15(2) amendment keeps voting recorded), and registering a spending/rewardingValidator would swap the source's purpose (KRD-03).
- Unblocks at: R3 purposes (a voting combinator).
- Net acceptance relation: no entry is registered — the artifact accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (unchanged): the VOTING purpose (the source's sole endpoint): no voting combinator exists (the KRD-15(2) amendment keeps voting recorded), and registering a spending/rewardingValidator would swap the source's purpose (KRD-03). Unblocks at R3 purposes (a voting combinator). R4-P2 parameterization finding: the census operands cs/tn are byte-string identities (currency symbol + token name) with no frozen literal spelling (KRD-12/KRD-15(1)) — identity values are unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), and as byte strings they are also non-integer Data the unIData channel cannot consume; they remain named contract parameters.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## karda-r36 battery (Wave 3d, 2026-12-08)

- Re-expression battery: 18-row original-shaped, 7 original accepts, 11 original rejects, 18 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-167-plinth-plutarch-comparison-voting-hot-co.log). Claim: FAITHFUL.
- The locked-surface gap records above (voting combinator unsanctioned, input traversal unsanctioned, cs/tn carriers unsanctioned) are superseded: the open-world surface lands the voting combinator, the input asset column and byte-literal instance parameters. The v0.1.0 route no longer exists.
