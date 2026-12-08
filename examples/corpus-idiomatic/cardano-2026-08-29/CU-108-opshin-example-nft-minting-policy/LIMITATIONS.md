# LIMITATIONS — CU-108-opshin-example-nft-minting-policy

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Token-name derivation (source:5-7,24-26) ref.id + bytes([ref.idx]) has no locked-surface spelling - CALL registry has cons-bytestring (prepend) but no bytestring append or slice (src/cps/transform.ml dispatch table); name-match leg not restated. — R4BS sharpening (2026-10-13, lane R4BS): the CALL-table reading is correct (transform.ml carries cons-bytestring + the bitwise family + conversions, no append/slice rows), but the FUNCTION catalogue carries the sanctioned spellings — APPEND-BYTES / SLICE-BYTES / INDEX-BYTES / INTEGER-TO-BYTES (GRAMMAR §6; transform_expr.ml; attested in accepted CU-057/CU-213) — so 'no locked-surface spelling' was stale. The derivation leg still needs the initial-spend input membership (INSPECT TALLYING projects input outRefs only for SELECT UTXO-REFERENCE constants; the seed is redeemer-supplied — bullet below); the artifact already uses MINTING-POLICY-OF and SCRIPT-PURPOSE. MINTING, so no minting-host form is missing (fix round 1 wording corrected in fix round 2). The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Minted quantity == 1 (source:23) inexpressible: value-of-mint-asset takes a name operand and the single minted name cannot be enumerated (CU-023/CU-040/CU-020 recorded gap class); only the single-name census is spelled.
- Initial-spend membership (source:28-30) inexpressible: INSPECT TALLYING projects input outRefs only for SELECT UTXO-REFERENCE constants (src/cps/transform_validate.ml project_input_ref); the seed is redeemer-supplied - not restated.
- derive_nft_name helper not inlined: no user-defined FUNCTION/parameterized subroutine on the locked surface (CBL-25); its idx<256 assert IS spelled as guard 1.
- Guard-order deviation: idx<256 checked before the mint census; source evaluates it during derivation - both reject, only the diagnostic order differs.
- Source reason-literal 'Minted ore than one NFT name' (typo 'ore') rendered as campaign-style distinct uppercase literals; message text is not policy.
- Net acceptance relation (CBL-28, also in banner): WEAKER than source - any single-name, any-quantity mint under the policy passes without consuming the redeemer-named input.

Lane uncertainties for the reviewer: Parse/compile not run (lane interlock; controller verifies). Spelling precedents verified in-repo: qualified-OF integer IF (CU-012:299, CU-210:227), ANY ASSET census (CU-201:115-117), typed TxOutRef children (LOCK:33-37). Posture judgment: followed same-wave CU-020's CBL-28(a) treatment of the identical three gap classes (its banner cites the same project_input_ref finding) instead of a CBL-28(b) fail-closed tail; a senior reviewer may prefer fail-closed since accepting without the three legs authorizes unverified minting - the weaker net relation is disclosed either way. The idx<256 guard runs before the census; the source evaluates it during derivation - both orders reject, only the diagnostic differs. Other-language files in the unit dir are sibling lanes' artifacts; untouched.

## pascard

- Lane w3c (2026-12-08, FAITHFUL): the Wave 3c-2 compositional surface renders the opshin policy over the original wire ABI (the redeemer is the initial_spend TxOutRef, source line 17 of nft_minting_policy.py, constr 0 [txid, idx]); the minting ScriptInfo constr 0 [own policy] is taken through the `as TMintingScript` cast, so any other purpose fails closed like the source `assert False` (nft_minting_policy.py:11-15), row rej-spending-purpose). The own-policy single-name qty-1 census (nft_minting_policy.py:18-23) is a fold over Ctx.TxInfo.Mint requiring exactly one entry at quantity exactly one (rows acc-mint-idx-three-spent and acc-mint-idx-zero-spent accept; rows rej-mint-two-names, rej-mint-wrong-amount, rej-mint-empty and rej-mint-other-policy reject). The name-derivation pin (nft_minting_policy.py:5-7, 24-26) decodes the redeemer as TSpentRef, requires 0 <= Index < 256 mirroring the source assert, derives Append(TxId, Cons(Index, '')) for ref.id + bytes([ref.idx]), and requires the single own-policy entry's token to equal it (rows acc-mint-idx-three-spent and acc-mint-idx-zero-spent accept byte-exactly, the idx-0 edge included; rows rej-mint-wrong-name, rej-mint-idx-too-large and rej-mint-negative-idx reject). The spent-ref pin (nft_minting_policy.py:28-30) walks the inputs for one with In.OutRefTxId = Ref.TxId and In.OutRefIdx = Ref.Index (rows acc-mint-idx-three-spent and acc-mint-idx-zero-spent accept, the second with an extra unrelated input which the source also accepts; row rej-mint-unspent-ref rejects). Live battery r37-batteries/CU-108.json: 11 rows, CLAIM-VERIFIED FAITHFUL at default and -O1 with zero fail-open rows. The five source failure messages are dropped ('Invalid purpose'; 'Minted ore than one NFT name' [sic]; 'Minted one NFT'; 'Minted NFT name does not match derived name'; 'Initial spent is not spent', PAS-15(4)); the source has no signers, deadlines, outputs, or datum and none is added.
- (retired form, superseded w3c) Lane l88 r27 RECORDED-GAP: the locked-surface corpus form kept only MintsExactlyOne and dropped the name-derivation and spent-ref pins (nft_minting_policy.py:17-29), so it refused instead of shipping the weakened singleton guard; retired by the FAITHFUL rewrite above, history preserved in the r27 batteries.
## adabasic

- FAITHFUL (Wave 3d-2 open-world re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Nft MINTING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling (refused with [ABAS-E2107]) is replaced. The Wave 3d-2 battery has 12 original-shaped rows: 2 accept/accept, 10 reject/reject, 0 disclosed, at default and -O1 (approved pluc).
- `derive_nft_name` (nft_minting_policy.py:5-7) is `REQUIRE R.Idx >= 0 AND R.Idx < 256` with the derived name `R.Id & CONS_BYTE(R.Idx, ByteString(""))` (txid with the index byte appended, :7); a negative index fails on both sides, as `bytes([ref.idx])` fails in the source. The validator (:9-30) takes the own symbol from the Minting `Ctx.Subject` (any other purpose fails the MINTING dispatch like the source `assert False`, :15), reads the redeemer as the typed `OutRef` (`Constr 0 [txid, idx]`, :17; a tag-1 redeemer fails on both sides), and demands exactly one minted pair under the own symbol (:18-19) at quantity one (:23) under the derived name (:24-26), with the redeemer out-ref spent (:28-30, `any()` — extra unrelated inputs are accepted).
- `OPTION LENIENT`: the source performs no byte-width checks anywhere, and the derived names from real 32-byte out-ref txids are 33 bytes, past the strict 32-byte asset-name width; the contract decodes widths leniently, exactly as the source does. The policy takes no script parameters and reads no datum.

## karda

- Wave 3d-3 (open-world re-expression): `PlutusV3.minting[Ref; nft]` over the redeemer TxOutRef (Constr 0 [txid, idx], nft_minting_policy.py:17). The policy takes no validator parameter; the own policy id arrives from the minting ScriptInfo as own (nft_minting_policy.py:12-15, any other purpose fails closed like the source `assert False`). The v0.1.0 locked-surface refusal (KARD-E2821, redeemer-blind channel) no longer exists; this artifact replaces it.
- MINT-SHAPE (nft_minting_policy.py:18-23): exactly one flattened mint pair under own (`+/ 1 * (tx.mint.pol = own)` equals 1, which also counts duplicate-key wire pairs the way the source's `items()` sees them) of quantity exactly 1 at the derived name; an empty mint, a two-name mint, a wrong amount and a foreign policy all reject. Every leg reads only own-policy pairs, like the source's `mint[own_symbol]` (a foreign-policy extra constrains nothing on either side; not rowed). The source's assert text carries the typo "Minted ore than one NFT name" (line 19), preserved here.
- NAME-DERIVATION (nft_minting_policy.py:5-7, 24-26): the single name equals `ref.id ++ bytes([ref.idx])` with `ref.idx < 256` asserted; `bytes([idx])` is the big-endian width-1 `intToBytes`, so the name is the 33-byte concatenation. A negative index rejects (the `0 <= idx` bound; the source's `bytes([idx])` fails the same way).
- ONE-SHOT (nft_minting_policy.py:28-30): at least one transaction input carries the redeemer out-ref (txid and index both match, the source's `==` over TxOutRef); consuming the reference makes the mint unrepeatable.
- Net acceptance relation: 11-row original-shaped battery, 2 original accepts, 9 original rejects, 11 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## cardalog

- Whole policy inexpressible on the locked surface: minting-purpose narrowing (would-be minting_script/1) unattested — the purpose gate is not spelled; purpose preserved as metadata only (CLG-15, CLG-17 rung (b)).
- Redeemer is policy-bearing TxOutRef payload (source line 17); redeemer-pattern clause heads unattested — initial_spend cannot bind (CLG-15).
- TxInfo mint field (field 4) and its per-policy token entries (source line 18) expose no locked relation — len==1 (line 19) and amount==1 (line 23) checks unexpressible; count/2 is pre-lock only (CLG-11). — R4MV (2026-10-13): superseded as a gap at the checked level — mint_policy_asset_count(P, 1) (CLG-29, the per-policy mint census) states len==1 and tx_mint_asset(P, T, Q), Q = 1 states amount==1; the family's accepted-pending-route (A6) status is unchanged.
- Token-name derivation ref.id + bytes([ref.idx]) with the idx<256 bound (source lines 5-7) needs byte concatenation and integer-to-byte conversion — no construct exists on the surface.
- Provenance-consumption check initial_spend ∈ inputs' out_ref (source lines 28-30) unexpressible; pre-lock FC04 authority_spent/2 has no locked counterpart and no dead fact was fabricated (CLG-10).
- Posture is reject-all (export_validator with no clause): net acceptance relation strictly stronger than the source — stated in the artifact header per CLG-17; the source conditionally accepts, the artifact never accepts.
- accepted-pending-route per A6: not compiled or checked by any route (ask forbids running builds/parsers); the controller owns route verification and no semantic-equivalence claim is made.
- assert diagnostic strings (source lines 19/23 typo 'ore', lines 15/26/30) are off-chain error text with no on-chain counterpart; the source typo is quoted in the header, not carried as code.
- Scope note: unrelated modified files visible in the shared worktree (lode/, src/blaster_model_internal.ml, test/test_blaster_theorem.ml) are not this lane's writes — this lane's footprint is exactly the one artifact file.

Lane uncertainties for the reviewer: Provenance: I ran shasum -a 256 on the local source this session; output equals the pinned hash. I ran no parser/compiler/check route (the ask forbids it; the controller verifies), so locked-surface legality is argued from the style guide, the locked fixture, the Phase 8 authority, and sibling precedents read this session (CU-104, CU-112, CU-201, CU-084, CU-095 cardalog headers) — not machine-checked. Posture: binding CLG-17 rung (b) reject-all follows CU-104/CU-095; CU-201's pre-CLG-17 fail-open _ScriptInfo posture was rejected with reasons recorded in the header — a reviewer preferring that reading for one-shot-mint rows is a posture call above this lane. opshin's ref.id byte-width is taken from the source's own typing; I did not read opshin/prelude.py.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #4: derive_nft_name not inlined: no user-defined FUNCTION/parameterized subroutine (CBL-25).
  - pascard #3: derive_nft_name untranslatable — no function declarations (PAS-15(7)).
  - adabasic #4: derive_nft_name needs helper functions, unsanctioned (ABA-20).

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

  - cabol — inline the callee body as named paragraphs under PERFORM (passes nothing, CBL-25) plus CALL builtin probes for the intrinsic parts (LD-C4 catalogue); what cannot inline records the gap (CBL-26, citing CBL-25).
  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).
  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).

Single-bullet unit at the dossier's mesh (the CBL-25 disclosure — the dossier's named exemplar). The karda cell's derive_nft_name bullet blocks on byte-array construction/identity literals (KRD-12, KRD-15(1)), not the function form — mesh edge disclosed.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.
