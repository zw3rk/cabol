# LIMITATIONS — CU-095-mesh-nft-minting-machine

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Reject-all posture: every path rejects; the artifact accepts nothing — strictly stronger than the source (CBL-28(b), the CU-052 shape); no ACCEPT exists by policy.
- Oracle-input census (plutus_nft.ak:23, inputs_with_policy exactly-one, name-agnostic) not restated: no policy-only input probe exists (input probes are per-(policy,name) with a compile-time literal index, or aggregate per-name sums); the deployed "" name is a test convention, not policy (oracle_nft.ak:18-30 pins only the spent UTxO ref).
- Inline-datum OracleDatum read (plutus_nft.ak:24-25) not restated: read-input-datum-field-* finds the first input at a script-hash credential, but the auth input is credentialed by oracle.ak while the parameter is the oracle NFT policy id (oracle_nft.ak's hash) — different scripts; count is unreachable.
- Asset-name construction (plutus_nft.ak:26-30) not restated: collection_name is a ByteArray validator parameter with no datum to relocate to (CBL-30(3)), and decimal-ASCII serialization of count has no primitive (integer-to-bytestring is binary; cons-bytestring prepends single bytes).
- Mint exactness (plutus_nft.ak:31, only_minted_token = entire mint value exactly [(policy,name,1)], proven by fail_mint_with_mix 89-111) not restated: no mint-map enumeration or per-policy total probe; value-of-mint-asset is a per-name lookup only. — R4MV (2026-10-13) partial unblock recorded: the whole-mint half is now expressible (count-mint-assets-under-policy(policy) = 1 ∧ count-mint-assets = 1, CBL-42); the constructed name (collection_name ++ decimal serial) and the oracle census/datum legs remain the standing blockers, so the artifact's reject-all posture is unchanged.
- Burn-only polarity (plutus_nft.ak:34, check_policy_only_burn = every entry under the policy negative, other policies unconstrained, proven by tests 125-135/149-160) not restated: the all-names quantifier has no carrier without enumeration.
- Non-mint purposes (plutus_nft.ak:38-40 else(_) fail) reject at the LINKAGE boundary decode (LD-C3) rather than via an explicit else branch.
- Redeemer dispatch uses nullary WHEN CONSTR n () binds — attested by CU-005/CU-008 and repo Blaster fixtures, not by the canonical FC set or LOCK.

Lane uncertainties for the reviewer: 1) Nullary WHEN CONSTR n () binds: attested by CU-005 (r1 ACCEPT), CU-008 and Blaster fixtures, not by the FC set/LOCK — precedent carried, flagged for the reviewer. 2) Reviewer token written verbatim 'queued (a senior review is pending; you never self-accept)' matching W3 siblings CU-050/CU-052. 3) Helper bodies are not vendored in the corpus snapshot; I fetched sidan-lab/vodka at the workspace's own aiken.lock tag 0.1.1-beta (github raw) and cross-checked each reading against the pinned source's in-file tests — no line numbers cited for vodka, function names only. 4) The 16-field TxInfo order follows LOCK/CU-052 (V3 declaration order). 5) Parser not run (lane-forbidden): locked forms are expected to be rejected by today's pre-lock route (style-guide A6) — controller verifies. 6) purpose=minting grounded in plutus.json validator title plutus_nft.plutus_nft.mint and the source mint handler.

## pascard

- Validator parameters collection_name: ByteArray and oracle_nft: PolicyId (plutus_nft.ak:18) have no script-parameter form, no ByteArray/PolicyId types, and no datum channel under minting purpose (PAS-21(3)) - both dropped, no placeholder instantiated since neither feeds an expressible guard (unlike CU-092's utxo_ref).
- RMint oracle gate inputs_with_policy(inputs, oracle_nft) + expect [auth_input] (plutus_nft.ak:23) - exactly-one-spent-input-carrying-the-oracle-policy is inexpressible (no input-value/policy-scan accessor; AuthoritySpent needs a pinned tx id the source lacks and a fabricated literal is forbidden) - gap, fail-open.
- RMint inline-datum leg InlineDatum(input_datum) (plutus_nft.ak:24) - no input-datum read accessor on this surface - gap, fail-open.
- RMint oracle-datum leg OracleDatum { count } (plutus_nft.ak:25) - no datum decode exists for a minting-purpose program - gap, fail-open.
- Asset-name derivation collection_name ++ " (" ++ convert_int_to_bytes(count) ++ ")" (plutus_nft.ak:26-30) - no byte concatenation or int-to-bytes form (PAS-15(11)/(12) family) - the minted token's name identity is unconstrained.
- only_minted_token(mint, policy_id, asset_name, 1) approximated by Context.Tx.MintsExactlyOne(): carries the single-token quantity-1 shape and the own-policy projection (policy from ScriptInfo, CU-201/CU-092 reading), loses the asset-name pin - strictly weaker.
- RBurn check_policy_only_burn(tx.mint, policy_id) (plutus_nft.ak:34, no positive quantity under the own policy) wholly inexpressible - dead branch with bare accept (CU-005/CU-052/CU-092 pattern), a recorded fail-open; branch posture set by senior review.
- Source else(_) { fail } purpose pinning (plutus_nft.ak:38-40) has no analogue in a single-purpose program; non-minting purposes never reach this artifact.
- Net acceptance relation: strictly weaker than the source on both branches - accepts a strict superset, rejects nothing the source accepts; no signer/deadline/payment/validity constraints added (the source has none).
- Seven mocktail test blocks (plutus_nft.ak:43-160) are off-chain scaffolding and are not translated (canonical-example convention).
- Parse gate (`dune exec pascard -- parse <file>`) not run - forbidden by the work order; artifact uses route-register shell 2 (PAS-17) and is expected to parse; controller verifies.

Lane uncertainties for the reviewer: vodka helper bodies (only_minted_token, check_policy_only_burn, inputs_with_policy, convert_int_to_bytes; sidan-lab/vodka 0.1.1-beta per the workspace aiken.lock) are not vendored in the corpus tree, so their semantics are pinned from the source file's own seven success/fail tests, not the helper sources: whole-mint scoping of only_minted_token rests on fail_mint_with_mix (plutus_nft.ak:89-111, a second mint under the oracle policy fails); check_policy_only_burn's own-policy-only-negative reading rests on success_burn_with_other_minting vs fail_burn_with_mix (:125-160). convert_int_to_bytes's exact encoding is pinned only by success_mint (count 0 <-> name "collection (0)") and is immaterial since the name leg is a recorded gap. Parse gate not run - the work order forbids parsers/builds; the controller verifies (shell-2 route-register artifacts are expected to parse per the style guide's parse-gate note).

## adabasic

- Minting purpose inexpressible: only SPENDING CONTEXT is sanctioned (ABA-20/LD-A3); artifact is a fail-closed record under the spending boundary, not deployable as a replacement (CU-201 pattern).
- Net acceptance relation: artifact rejects every transaction - strictly stronger than the source, which accepts the RMint and RBurn legs under their authorizations.
- RMint leg wholly inexpressible (no transaction-input scan, no cross-input inline-datum read, no bytestring concat/count rendering, no mint-value inspection): per-leg REJECT, ABA-22 rung (b).
- RBurn leg wholly inexpressible (no mint-map/value access): per-leg REJECT.
- Validator parameters collection_name/oracle_nft have no locked spelling (FAM-2/ABA-16); ABA-24(3) datum relocation inapplicable because the policy has no script datum of its own - recorded gap, described in comments only.
- OracleDatum not decodable here: no USES schema module exists for it on the locked surface; its lovelace_price/fee_address fields are policy-irrelevant to this validator.
- CASE ELSE 'unsupported redeemer' arm added per the LD-A4 totality form; rejects-only, so no acceptance deviation from the source's exhaustive when.
- Source's seven Aiken test cases are not translated (no test surface on a locked-surface artifact).

Lane uncertainties for the reviewer: Helper bodies (inputs_with_policy, only_minted_token, check_policy_only_burn, convert_int_to_bytes) live in sidan-lab/vodka 0.1.1-beta per the workspace's own aiken.lock and are not in the corpus checkout; their semantics in the artifact comments are grounded in the pinned validator's call sites and its seven tests' pass/fail behavior. Whether only_minted_token enforces exact quantity (vs at-least) is inferred from the helper name and the oracle.ak:65 burn call (-1), not from helper source. The parse route was not run: the work order forbids running parsers or compilers; every form used is fixture/LD-A4-sanctioned, so accepted-pending-route verification (checklists A5/A6) is the controller's.

## karda

- Minting purpose unstated: a minting combinator is sanctioned on the locked surface (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); no entry, no exportValidator call (recorded gap stands, CU-201 disposition); net acceptance relation vs source: neither weaker nor stronger — no validator exists to compare — open improvement (R3-MK report §5: the own-policy mint read the MINT-SHAPE gate stands on is now hostable; the census leg has since gained KRD-30 views and the admin signer still blocks — coverage of this row's census leg is open re-derivation), not pursued in this lane
- Oracle-input gate inputs_with_policy + expect [auth_input] (plutus_nft.ak:23) untranslated: no input-value/policy scan accessor (KRD-15(5))
- Inline-datum decode of another input (plutus_nft.ak:24) untranslated: locked combinator fixes only a spending validator's own required-Just datum (KRD-15(3), KRD-15(5))
- OracleDatum{count} projection (plutus_nft.ak:25; type validators/oracle.ak:21-25) kept as contract: no minting-purpose datum channel (KRD-15(6))
- Asset-name derivation collection_name ++ " (" ++ convert_int_to_bytes(count) ++ ")" (plutus_nft.ak:26-30) untranslated: no byte-array literal/concat or int-to-bytes spelling (KRD-12, KRD-15(1)) — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); concat landed; convert_int_to_bytes (the encode direction) has no spelling; the leg still blocks on the mint view (scalar by string-literal name only: a computed name refuses KARD-E2801, tx`mint refuses KARD-E2827) and the input/inline-datum views (KARD-E2827); the minting host is live (mintingValidator[BankDatumV1.BankDatum; p] checks green) and is not a blocker — the "minting host still blocks" wording of fix round 1 was wrong and is corrected here. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- only_minted_token whole-mint-value guard (plutus_nft.ak:31) untranslated: no tx.mint view or Value-to-token traversal (KRD-15(6))
- check_policy_only_burn burn-only guard (plutus_nft.ak:34) untranslated: same mint-view gap (KRD-15(6))
- Redeemer dispatch when redeemer is {RMint, RBurn} (plutus_nft.ak:20-35) untranslated: in-policy constructor dispatch is pre-lock only (KRD-15(4)); separate-artifacts-per-path idiom unreachable because the purpose itself cannot be stated
- Parameters collection_name: ByteArray and oracle_nft: PolicyId not relocated (KRD-19(3)): no datum module/entry exists as relocation target and no ByteArray/PolicyId placeholder spelling exists — documentation-only instance/trust-model gap
- Seven mocktail test blocks (plutus_nft.ak:43-160) not translated: off-chain scaffolding, not on-chain policy
- Helper semantics pinned from tests and call sites, not helper source: vodka_inputs/vodka_mints/vodka_converter absent from the snapshot, mocktail external to the pin
- Syntax check not run (ask forbids parsers/compilers; controller verifies); artifact is all-comment so A6 accepted-pending-route applies trivially

Lane uncertainties for the reviewer: Helper sources are absent from the corpus snapshot (the plutus-nft aiken-workspace carries only validators/; mocktail is in the sidan-lab/vodka 0.1.1-beta aiken.lock pin), so helper semantics are pinned from call sites and the seven tests, not implementations: only_minted_token is read as whole-mint-value equality (exactly one token, quantity 1) because fail_mint_with_mix rejects a second policy's mint; check_policy_only_burn as 'no positive quantity under the policy' — whether it also requires at least one burn entry is unpinned; convert_int_to_bytes is pinned only at count 0 (renders '0'). Syntax check not run: the ask forbids parsers/compilers (controller verifies); the style guide's verification note places locked-form artifacts on A6 accepted-pending-route regardless.

## cardalog

- Minting purpose has no locked head constructor (would-be minting_script/1): the entry cannot state its purpose structurally - no clause exists under the CLG-17(b) reject-all posture, so no ScriptInfo position appears; purpose preserved in header, never swapped to spending_script (CU-201/CU-052 disposition)
- inputs_with_policy exact-one oracle-input scan has no locked relation - gapped (CLG-15)
- InlineDatum read of a foreign input's output datum has no locked relation - gapped
- Foreign-input OracleDatum (oracle.ak:21-25) decode has no datum-schema mechanism for non-spent datums - gapped
- Asset-name construction collection_name ++ " (" ++ decimal-bytes(count) ++ ")" needs byte concat + int-to-bytes - no surface form - gapped
- Tx mint field unexposed (CU-084/CU-201 recorded gap): only_minted_token and check_policy_only_burn both inexpressible - gapped
- Posture CLG-17(b) reject-all: net acceptance strictly stronger than source - rejects all contexts where source conditionally accepts the oracle-authenticated mint or policy-scoped burn; nothing accepted where source rejects
- Parameters collection_name (ByteArray) and oracle_nft (PolicyId) documented per CLG-19.3 as deployment-fixed values with no call site and no fabricated literal (the CU-052 phrasing)
- Tag facts use LD-D3 directive declarations (CLG-12 authority-sanctioned supplemental forms, unattested in canonical .clog)
- No datum module imported and no traversal_bound declared (no clause consumes a datum schema or enumerates signatories; unused bounds are located errors, LD-D2)
- Accepted-pending-route per A6: check route not run by this lane (prohibited; controller verifies) - locked fixture itself fails today's route per HARNESS.md baseline 2026-09-22
- Vodka helper semantics reconstructed from tests inside the hashed source; upstream sidan-lab/vodka bodies unavailable locally

Lane uncertainties for the reviewer: Vodka/mocktail helper bodies (sidan-lab/vodka 0.1.1-beta per aiken.toml/aiken.lock) are not vendored in the corpus body, so helper semantics were reconstructed from the pinned tests inside the hashed source only. Pinned: only_minted_token constrains the whole mint field (fail_mint_with_mix: extra mint under a different policy fails, lines 89-111); check_policy_only_burn requires every asset under the policy negative (lines 113-160). NOT pinned and not claimed: cross-policy behavior of check_policy_only_burn (success_burn_with_other_minting, lines 125-135, reuses mock_policy_id(1) for both entries); exact body of convert_int_to_bytes (decimal-digit reading inferred from success_mint vs fail_mint_with_incorrect_name, lines 43-87). RMint/RBurn indices 0/1 follow Aiken declaration order; no test pins the numeric indices directly.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (updated): the minting purpose has its combinator (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); the scalar tx mint view is now sanctioned while input scan by carried policy, another input's inline datum, byte concatenation and int-to-bytes (KRD-12/KRD-15(1)), and in-policy redeemer dispatch (KRD-15(4)) stay unsanctioned. Unblocks at the traversal/datum/redeemer legs (the R3-purposes half retired with KRD-27; census views have since gained KRD-30) — open improvement (R3-MK report §5: the own-policy mint read is now hostable). R4-P2 parameterization finding: of the two census parameters, collection_name (ByteArray) is non-integer Data the landed KRD-29 channel cannot consume (declared parameters read as integer bounds through unIData) and oracle_nft (PolicyId) is identity — KRD-12/SUB-PARAM-1: unsanctioned in source AND sidecar; FAM-2 unchanged.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).
