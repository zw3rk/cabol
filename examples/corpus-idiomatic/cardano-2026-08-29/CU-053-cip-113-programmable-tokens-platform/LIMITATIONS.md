# LIMITATIONS — CU-053-cip-113-programmable-tokens-platform

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- utxo_ref one-shot leg (blacklist_mint.ak:28-32) inexpressible: SELECT UTXO-REFERENCE requires a deployment-pinned hash#index literal; refused to fabricate (CBL-30(3)) — Init arm runs without it, weaker than source.
- manager_pkh parameter relocated to WS-MANAGER-PKH deployment placeholder (VALUE SPACES, CBL-30(3)); unresolved it fails the Insert/Remove signature gates (fail-closed). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — MANAGER-PKH as a declared leading Data binder with the manager's key hash applied from the sidecar; the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Token-presence IO selection (collect_node_ios, linked_list.ak:77-108) proxied by address-keyed census/datum probes on WS-NODE-SCRIPT (blacklist_spend script hash, deployment placeholder; CU-084 idiom): stronger payment-credential pinning than source; unpinned = every arm rejects (CBL-28b).
- Staking-credential uniformity unverifiable: the at-script probes match the payment (script) credential only (the lowering matches the FIRST input/output whose address payment credential equals WS-NODE-SCRIPT and never reads the staking credential — transform_v3_helpers.ml:2307-2308, access_field_at addr_flds 0), so collect_node_ios's full-address uniformity expect (output.address == expected_address, linked_list.ak:96-107) is neither subsumed nor strengthened — node IOs at the script address with differing staking credentials pass the artifact's census but fail the source: weaker.
- Census-invisible foreign-address node IOs: node-token-carrying inputs/outputs at any other payment credential are invisible to the census/datum probes, where the source counts them by token presence and its exact-N destructurings reject (expect [covering_input] 46, list.length == 2 84, expect [node_a, node_b] 108, expect [output_node_out] 111) — e.g. Insert spending the covering node at the script plus a second node UTxO at a foreign address, or two script-address outputs plus one node-token output at a foreign address, is source-reject / artifact-accept: weaker.
- Per-output Value legs of validate_blacklist_node_output — count_unique_tokens==2 (55), exactly one policy token (59), token name == node.key or origin (71), qty==1 (70) — have no per-output token probes: recorded gap.
- Insert's second node output unverified: artifact requires the first output to be updated-or-inserted where the source requires one of each (62-74): weaker.
- Remove's node_b legs (output.key == node_b.key, node_b.next == key at 123; output.next == node_b.next at 127) and the else fail 'Neither input matches' (129) unverifiable: weaker; branch partitions on first input (node_a) key == redeemer key.
- Datum arity: probes project Constr fields positionally and tolerate extra trailing fields where the source's BlacklistNode decode is exact two-field: slightly weaker.
- Init origin key<next leg (linked_list.ak:65) not separately spelled: implied by the two pinned origin constants — acceptance-equivalent, noted in artifact comment.
- Locked-surface forms (tagged LINKAGE, no SCRIPT-PURPOSE) are accepted-pending-route per style-guide A6; not parsed here — controller verifies.
- Net acceptance relation: weaker than the source on the utxo_ref one-shot leg, the per-output Value legs, Insert's second output, Remove's node_b legs, datum arity, staking-credential uniformity, and census-invisible foreign-address node IOs; stronger on payment-credential address pinning; exact on redeemer dispatch, the manager gates, the mint/burn quantities by token name, the key length, the origin constants, and the covering-order legs; with either placeholder unresolved it rejects every transaction.

Lane uncertainties for the reviewer: Parser/compile verification is controller-owned (the ask forbids me to run them); I ran no diagnostic, only text audits. Grounded route notes: without a SCRIPT-PURPOSE paragraph purpose defaults to Spending (parser.mly:164-166), so the CU-201 minting spelling (MINTING-POLICY-OF + MINTING-INFO TAG 0, no SCRIPT-PURPOSE) may drive a Spending preamble until the locked route lands (A6 accepted-pending-route). WHEN CONSTR 0 () empty-bind is grammar-legal (parser.mly:1638-1642 separated_list) but unexercised by the canonical set. EVALUATE-MATCHING binds unwrap PIC X targets without length checks (transform.ml:3921-3939). The node-address proxy assumes node UTxOs sit at the pinned blacklist_spend address (blacklist_spend.ak:14). Source sha256 re-verified this session via shasum -a 256: match. The 0xff sentinel literal is 30 bytes (60 f's, counted from linked_list.ak:126/151).


## pascard

- Redeemer payload `key` (BlacklistInsert/BlacklistRemove) has no operand channel on this surface (PAS-13, PAS-15(3)); every key-pinned leg is dropped, not silenced.
- Insert: 28-byte key length check (builtin.length_of_bytearray == 28, blacklist_mint.ak:77) inexpressible - no bytearray length operation on the locked surface.
- Insert: covering-node lexicographic order bytearray_lt(covering.key, key) and bytearray_lt(key, covering.next) (blacklist_mint.ak:81-82) inexpressible - no bytearray comparison form (PAS-15(11) family).
- Insert: exactly-two validated node outputs with updated/inserted datum identities (list.length == 2, blacklist_mint.ak:84; is_updated/is_inserted_blacklist_node, linked_list.ak:195-210) inexpressible - no output scans, arbitrary-output datum reads, or record equality (PAS-15(6), (3)).
- Insert: per-key single mint has_nft(mint, policy, key) (blacklist_mint.ak:51) mapped to tx-global Context.Tx.MintsExactlyOne() - stronger on other minted assets, cannot pin the token name; recorded deviation.
- Remove: burn-exactly-one quantity_of(mint, policy, key) == -1 (blacklist_mint.ak:117) inexpressible - no burn/negative-mint guard evidenced (PAS-11 forbids invented mint accessors); Remove branch is fail-open on this leg.
- Remove: exactly-two node inputs (expect [node_a, node_b], blacklist_mint.ak:108, 136), single merged output and merge validation (blacklist_mint.ak:111-130) inexpressible - no list destructuring/length or non-own-output datum reads on the surface.
- Init: validate_blacklist_init origin-node structure (no node inputs, empty key, next = 30 bytes 0xff, ordered node, token name/qty - linked_list.ak:136-155 with 47-74) inexpressible - Value operations and collection scans (PAS-15(12), (6)).
- Init/Insert: collect_node_ios node input/output filtering and address-uniformity expect (linked_list.ak:77-108) inexpressible - no collection iteration (PAS-15(6)).
- utils.expect_inline_datum inline-datum requirement on node outputs (utils.ak:12-15; blacklist_mint.ak:47, 102) has no surface form - dropped with the datum reads above.
- Parameters utxo_ref (OutputReference) and manager_pkh (ByteArray) have no validator-parameter form; relocated to all-zero instantiation placeholders (64-hex AuthoritySpent tx id + index 0; 56-hex const manager) per PAS-21.3 - placeholders, not source values.
- Aiken else(_) { fail } (blacklist_mint.ak:143-145) rendered as the `purpose minting` clause pinning (CU-019 precedent); no explicit reject statement exists (PAS-15(4)).
- Net acceptance relation: the artifact is strictly weaker than the source on all three branches (every dropped leg was mandatory); its only added strictness (tx-global MintsExactlyOne) is not comparable to any dropped leg.

Lane uncertainties for the reviewer: assets.has_nft is aiken-lang/stdlib v3.0.0 (aiken.lock:6); the corpus body vendors only stdlib <= 2.2.0 (no has_nft found via grep), so its semantics were mapped from the source's own comments (blacklist_mint.ak:50, linked_list.ak:130) and the accepted CU-201 mapping, not from v3 source. The parse/decode route was not run (ask forbids it): whether the route accepts shell 2 with `purpose minting` and rejects an undeclared redeemer is controller-verified. PAS-17.2's DO instances show `purpose spending`; I kept the same clause order with `purpose minting` per PAS-03 purpose preservation and the FC04/CU-201 route evidence. Senior review queued; PAS-19 posture for the dropped legs is stated in the header (weaker, fail-open on the Remove burn leg), not self-accepted.

## adabasic

- Minting purpose has no boundary on the locked surface (only SPENDING CONTEXT sanctioned, ABA-20); the policy body cannot be written — the artifact is a fail-closed record, not a deployable replacement.
- Validator parameters utxo_ref/manager_pkh have no locked parameter form; recorded not relocated (a mint policy has no datum to relocate into, and relocation would change the trust model); no key-hash or output-reference literal fabricated (ABA-16/FAM-2/ABA-24(3)).
- BlacklistInit leg inexpressible: one-shot utxo_ref input-spent check, node input/output enumeration and exactly-N counts, inline BlacklistNode decode, two-unique-token value shape, origin/sentinel bytestring literals, bytearray_lt ordering, and the has_nft origin mint.
- BlacklistInsert leg inexpressible: redeemer key field unbindable (only bare REDEEMER selection sanctioned), manager-signature membership unspellable, 28-byte key-length check, single-mint has_nft, covering.key < key < covering.next ordering, exactly-two node outputs, updated/inserted node shape checks.
- BlacklistRemove leg inexpressible: key field, manager signature, quantity_of == -1 burn, exactly-two-inputs/one-output destructuring, and the merged-node equality disjunction including the source's 'Neither input matches the key to remove' failure.
- Expressible remainder is only the redeemer shape: SELECT CASE over the three variants plus CASE ELSE carrying else(_) { fail }; every leg fails closed (ABA-22 rung b — each leg authorizes a real state transition, so fail-open was unavailable).
- Net acceptance relation vs the source: strictly stronger — this artifact accepts nothing; the source conditionally accepts the one-shot init and manager-signed, well-formed insert/remove mint transactions.
- lib/linked_list.ak, lib/types.ak, lib/utils.ak (same commit) sit outside the pinned source path; read for fidelity only and disclosed in the artifact comments.
- Parse route not run (ask forbids parsers/compilers); conformance verified textually — the dune parse/A5/A6 route check belongs to the controller.

Lane uncertainties for the reviewer: assets.has_nft's exact quantity semantics come from the pinned aiken-lang/stdlib v3.0.0 (freeze-and-seize/aiken.toml), not vendored in the corpus checkout; the artifact says 'exactly one' — the helper's standard NFT-presence meaning, mirrored by Remove's explicit quantity_of == -1. The 30-byte all-ff sentinel next (60 hex chars, linked_list.ak:151) is recorded as read, not corrected to 28; upstream intent is unknowable from the pinned files. Parse route NOT run: the ask forbids running parsers/compilers, so locked-surface conformance was verified textually (grep scan + fixture/LD-A4 shape match); route acceptance is the controller's A5/A6 step. Reviewer left 'queued' per ABA-24(1) — never self-accept.

## karda

- No minting combinator on the locked surface (KRD-15(2)): no entry stated, nothing exported (KRD-17 no-export, CU-201 disposition); net acceptance relation: artifact admits no transaction, strictly stronger than the source.
- Redeemer dispatch BlacklistInit/Insert/Remove (source lines 26-140): in-policy constructor dispatch is pre-lock route only (KRD-15(4)); all arms live in the unstated minting endpoint.
- One-shot guard (lines 28-32): needs the inputs/output-reference view, unsanctioned (KRD-15(5)/(6)); at-least-one list.any semantics recorded, not exactly-once.
- Manager-signature leg (lines 39-43, 92-96): locked form attested (KRD-10 membership over tx`signatories) but no combinator exists to host it; recorded, not spelled.
- collect_node_ios prelude (line 24, linked_list.ak:77-108): token-ownership filtering of inputs/outputs and the same-address rule need ledger traversal views (KRD-15(5)).
- Node output shape (linked_list.ak:47-74): value-token counting, inline-datum extraction, and BlacklistNode datum decoding unsanctioned (KRD-15(5)/(6)).
- Insert ordering (lines 81-82, linked_list.ak:65): bytearray_lt lexicographic byte comparison has no locked-surface spelling; strict-between invariant recorded.
- 28-byte key-length check (line 77): no byte-array length view on the locked surface.
- Mint/burn shape (lines 51, 116-117, linked_list.ak:153): has_nft quantity-1 and quantity_of == -1 need mint inspection, pre-lock only (KRD-15(6)).
- Byte-array literals (empty origin name, 30-byte all-0xff sentinel, linked_list.ak:151): no frozen byte-array literal spelling (KRD-12).
- Remove merge relation (lines 120-130): three-way dispatch is branching (pre-lock only) and its legs need byte-array equality; fail label 'Neither input matches the key to remove' recorded.
- Parameters utxo_ref and manager_pkh (line 21): no stated entry or datum module to relocate into (KRD-19(3)); kept as contract, not literals or unresolved symbols.
- Zero code: no pure leg over attested locked operations exists (every leg needs byte-array comparison/equality, ledger traversal, mint/value inspection, inline-datum extraction, or dispatch), so artifact is header+contract block only (CU-201 shape).
- Syntax route not run (ask forbids parsers/compilers; route rejects locked surface at base commit per style-guide verification note) -- verification is A6 accepted-pending-route, controller-owned.

Lane uncertainties for the reviewer: The same-wave sibling CU-052 (related repo, same linked-list pattern) also carries reviewer: queued, so the no-export disposition rests on the CU-201 artifact shape and KRD-17's text, not on a sibling acceptance. assets.has_nft is described as quantity 1 of the named asset (Aiken stdlib semantics); the source comment claims the stronger 'and no other tokens from this policy', which the check alone does not enforce -- I recorded the check, not the comment. The 0xff sentinel is 30 bytes (counted from the 60-hex-digit literal, linked_list.ak:151). Syntax route not run: the ask forbids running parsers/compilers, and the style guide records the base-commit route rejects the locked surface; verification is A6 accepted-pending-route, controller-owned. Hash verified this session: shasum -a 256 on the source file returned exactly 77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327.

## cardalog

- Mint-purpose head constructor (would-be minting_script/1) unattested on locked surface — entry carries no clause; purpose preserved, never swapped to spending_script (CU-005/CU-084/CU-052 recorded disposition).
- Whole policy inexpressible → CLG-17(b) reject-all posture: three tag facts kept, no clause selects any; net acceptance relation strictly stronger than source (rejects where source conditionally accepts, accepts nothing).
- One-shot gate (some input spends deployment utxo_ref, source:28-32) inexpressible: no locked tx-input scan relation.
- Mint-field checks (assets.has_nft source:51; assets.quantity_of == -1 source:117) inexpressible: no locked relation exposes the tx mint field.
- collect_node_ios value-presence scans of inputs/outputs and same-address pinning (linked_list.ak:77-108) inexpressible.
- Inline BlacklistNode datum decode of node outputs (utils.ak:12-15, types.ak:36-40) inexpressible.
- 28-byte redeemer key check (source:77) and bytearray_lt strict ordering (source:81; utils.ak:103-105) inexpressible: no byte-length or byte-comparison relations.
- Exactly-one/exactly-two node input/output list shapes (source:46,84,108,111,136) inexpressible.
- Redeemer payload key (BlacklistInsert/BlacklistRemove) unattested as a redeemer-pattern head (CLG-15); only tag facts carried.
- Remove-branch merge if/else-if/else with fail (source:120-130) has no Horn spelling (CLG-08 excludes if-then-else/disjunction) — subsumed by the branch gap.
- Parameters utxo_ref, manager_pkh are deployment-applied with no cardalog call site and no fabricated hex literal (CLG-19.3).
- Manager-signature leg expressible in isolation (tx_signer/2 + deployment fact) but its branch is unselectable — recorded in header, deliberately not encoded as a dead helper (CU-052 sibling disposition).
- No datum module imported (no clause consumes a datum or redeemer schema — CU-084/CU-052 precedent); no traversal_bound declared (no clause enumerates signatories — unused bounds are located errors, LD-D2/CLG-13).
- Accepted-pending-route per A6: locked forms are unparseable by today's check route; the check was not run per work order — the controller owns verification.

Lane uncertainties for the reviewer: Constructor tag numbering (0/1/2) rests on Aiken declaration order read from types.ak:99-105 this session; standard convention, not compiler-verified here. The check route was NOT run — the work order forbids running parsers/compilers (controller verifies); disposition accepted-pending-route per A6, forms taken from the byte-locked fixture (recompute of its sha not needed — style guide records it) and accepted wave/pilot siblings. If manager_pkh were ever expressed its typed position would be payment_key_hash (CU-019 precedent); the source types it ByteArray — mapping assumed sound since it is compared against signatory key hashes. The origin-node 'next' constant was measured at 60 hex chars = 30 bytes by command, not taken from prose.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (unchanged): minting purpose with no combinator to host any leg (KRD-15(2)); the manager-signature leg is exactly the sanctioned membership form but is reachable only inside a combinator-verified policy; node-list traversal, byte-array comparison and inline-datum extraction additionally unsanctioned. Unblocks at R3 purposes. R4-P2 parameterization finding: of the two census parameters, manager_pkh is identity-valued (KRD-12; SUB-PARAM-1: unsanctioned in source AND sidecar; FAM-2 unchanged) and utxo_ref is TxOutRef Data — non-integer, not consumable through the unIData integer-bound channel (a parameter-consuming form for reference Data is the named unblocking stage).
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).
