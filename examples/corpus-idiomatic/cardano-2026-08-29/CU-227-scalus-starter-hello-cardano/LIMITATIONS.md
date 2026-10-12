# LIMITATIONS — CU-227-scalus-starter-hello-cardano

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- MintingConfig(adminPubKeyHash, tokenName) has no locked parameterization construct: relocated to WS VALUE SPACES deployment placeholders (CBL-30(3)) — same deployment-baked trust model as the source; config-to-redeemer relocation rejected as attacker-controlled. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — the admin key hash and token name as declared leading Data binders with sidecar values (same deployment-baked trust model as the source; the config-to-redeemer rejection stands); the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- PIC X(32) WS-TOKEN-NAME is fixed-width vs the source's arbitrary-length TokenName: deployment must fill exact name bytes — a padded shorter name rejects valid mints (fail-closed), and names over 32 bytes cannot be configured.
- One-tick weaker: an open validity upper bound at deadline+1 ms is accepted (tx-valid-to resolves open t to t-1 = deadline) where the source's raw finiteOrFail bound (deadline+1 > deadline) rejects; all other bound shapes exact.
- One-tick stronger, unreachable on-chain: a present-name zero-quantity mint entry is rejected at the name probe (probe returns 0 = absent, transform.ml:2676) where the source accepts (amount not > 0); serializers canonicalize zero entries out of mint values.
- finiteOrFail's 'Must have finite upper bound' literal is not spelled: the probe surfaces the registry's own PosInf runtime error (transform.ml:2690-2694), not the source message.
- param.to[MintingConfig] decode (source line 120) has no counterpart: malformed config rejects at the LINKAGE boundary decode instead of at the source's decode site.
- Parse/compile route not run (lane interlock): locked-surface forms (tagged LINKAGE, MAP-OF clause, probes, MINTING-POLICY-OF) expected to be rejected pending-route per style-guide A6 — accepted-pending-route, controller verifies.
- Fail-closed as shipped: with SPACES unresolved the all-space admin key matches no signatory and the all-space token name reads 0 at the probe, so every invocation rejects until deployment fills WS (CU-203 posture).

Lane uncertainties for the reviewer: Parser/build not run (lane-forbidden); locked-surface forms are expected to hit the style-guide A6 pre-lock rejection — controller verifies (accepted-pending-route). CURRENT-POLICY-ID minting binding is taken from wave usage (CU-201:100-117, CU-203:102-104, CU-108:37-39) plus CU-084's transform.ml:4830 note, not re-derived here. INSPECT-over-MAP-OF is the CU-084-F4 sanctioned-but-unfixture-exercised class; its decode-side behavior for a tagged-LINKAGE child was flagged genuinely open there and remains so. Whether the checker requires the TIME-RANGE declaration for the tx-valid-to probe (CU-089 declares it; CU-203 leaves FILLER when the leg is absent) is unverified; I copied CU-089:113. The one-tick open-bound divergence rests on CU-089:25's probe-semantics note, not on execution. Phase 8 HTML was read through line 1001 of 1338 (normative fixture and all LD-C actions fully covered); the tail is implementation-plan/coverage sections.

## pascard

- tokenName equality leg dropped: no mint-entry access or byte-string comparison form (PAS-11, PAS-15(11)); TokenName not declarable (PAS-15(10))
- mint-deadline leg dropped: no validity upper-bound view (only lower-bound StartsAtOrAfter/StartsAfter evidenced; no Ends* spelling in any pascard artifact, grep-verified 2026-09-27); 1893456000000 recorded in header only
- mint-vs-burn amount-sign split inexpressible: no mint-value inspection and no if/then (PAS-15(5))
- adminPubKeyHash deployment parameter rendered as 56-zero placeholder const: trust-model change from deployment-parameter to placeholder configuration (PAS-21(3))
- MintsExactlyOne pins quantity to exactly +1: source-valid burns (negative amounts, allowed anytime) and multi-quantity mints are rejected - liveness loss, disclosed; net relation neither weaker nor stronger
- weaker corner disclosed: mints after 2030-01-01 or with unbounded validity upper bound, and mints of a non-configured token name, pass without the source's checks
- source error strings dropped: failed require aborts silently (no reject channel, PAS-07)
- parametric policy rendered as one instantiation, not a parameterized schema: no script-parameter surface form (each deployment must re-instantiate the const). R4-P2 sharpening (2026-10-13): the PAS-26 channel now spells the surface form, but this artifact's shape does not parameterize onto it — the admin leg (a PaymentKeyHash consumed by SignedBy, a PAS-26 shape) composes with `Context.Tx.MintsExactlyOne()` under `purpose minting`, and the PAS-26 params line refuses every non-Spending purpose (PASC-E2303, probe-measured: `the locked surface reads the spending datum, but the declared purpose is Minting`), while the Canonical_v2 route this artifact parses on admits no parameters. Named residual: minting-purpose identity — the per-instantiation posture stands, FAM-2 unchanged.
- parse gate not run per ask (no builds/parsers); controller owns verification

Lane uncertainties for the reviewer: The route's MintsExactlyOne quantity-+1 pinning is read from residual_sc_fragment.ml:1811-1818 ('Our policy: exactly one token name, quantity exactly one') plus the CU-020/CU-051 header attestation; if review reads it differently the net-acceptance wording needs adjustment. The ask pinned no shell; shell 2 was chosen over shell 4 (CU-201) solely because the admin leg needs the typed const shell 4's evidenced form lacks; a reviewer could prefer shell 4 and lose the signature leg. Parse gate NOT run (ask forbids builds/parsers; controller verifies) - shell 2 is route-register, so parse is expected but unverified here. Hash check WAS run and matched. Source license field is 'unknown' per the ask; scalus-starter may carry a license not visible to this lane.

## adabasic

- Minting purpose inexpressible: only SPENDING CONTEXT is sanctioned (ABA-20); validator declared SPENDING as artifact vehicle only and must not be deployed in the policy's place.
- Mint-value lookup tx.mint.tokens(ownPolicyId) (MintingPolicy.scala:81) has no surface spelling; the exactly-one-entry Cons/Nil match and its 'Multiple tokens found' failure (:85-94) are untranslatable.
- Token-name equality against the configured name (:87) untranslatable (depends on the missing mint access).
- Mint/burn split on the amount sign (:88-92) untranslatable: no mint access and no quantity comparison on the surface.
- Validity-range upper bound tx.validRange.to.finiteOrFail (:91) and deadline test to <= 1893456000000 (:50, :92) untranslatable: full validity interval is named-but-unspelled (ABA-20); Ctx.ValidityStart is the lower bound, which the source never reads, so no faithful restatement exists.
- No constant-literal spelling exists for the deadline constant 1893456000000 (FAM-2 open decision; ABA-16/ABA-20).
- MintingConfig is a deployment-time script parameter; no PARAMETER construct on the locked surface (ABA-20); relocation into a spender-supplied datum declined as a trust-model/policy change (ABA-24), so no USES/DIM appears.
- Admin signature leg tx.isSignedBy (:97) would spell as IN Ctx.Signers (ABA-15) but is unreachable without the relocated admin key; dropped.
- Source redeemer is unused (:114-119); no SELECT CASE REDEEMER appears (no variant selection exists in the source).
- Net acceptance relation: artifact accepts nothing - strictly stronger than the source (fail-closed, ABA-22 rung b); note the purposes differ (spending vehicle vs minting source), so the relation is nominal.
- Parse check not run by lane law (no compiler/parser/build runs; controller owns verification) - artifact is accepted-pending-route pending senior review and controller checks.

Lane uncertainties for the reviewer: License recorded 'unknown' per the campaign row given in the ask; not independently derived from scalus-starter. Names FamilyScalusHelloMinting / MintHelloToken are this-surface choices (LD-A3: validator name has no ABI effect); a reviewer may prefer the literal source name Mint. Posture follows the same-wave minting-policy precedents CU-108/CU-104 (full fail-closed REJECT) rather than CU-008's partial-leg rendering, because no leg is expressible without fabricating a datum the source does not have; reviewer to confirm. Deadline constant verified in-session: python3 datetime gives 2030-01-01 00:00:00+00:00 for 1893456000 s, matching the source comment (MintingPolicy.scala:44-49); stated as POSIX milliseconds per Scalus PosixTime. Parse route not run (lane law: no compiler/parser runs; controller owns verification) - accepted-pending-route per the style-guide protocol.

## karda

- No minting combinator exists in Karda's frozen extension list (authority 1266-1270; KRD-15(2)), so no entry is registered and nothing is exported - KRD-17 no-export posture; purpose preserved as minting.
- SINGLE-TOKEN leg kept as contract, not code: tx mint view keyed by own policy id, exactly-one list-of-pairs match, and pair projection are all unattested on the locked surface (KRD-15(5)(6)).
- TOKEN-NAME leg kept as contract: the minted name and the configured TokenName bytes have no stateable forms (byte-array literals have no frozen locked spelling).
- MINT-DEADLINE leg kept as contract: the source needs a finite validity UPPER bound (validRange.to.finiteOrFail, <= PosixTime 1893456000000); only the effective finite LOWER-bound view tx[`validity;`from] is documented (authority 978-982); the deadline constant is preserved inert in contract comments, consumable by no guard.
- ADMIN-SIGNER leg kept as contract: signatory membership is the sanctioned idiom ((key) in tx`signatories, fixture line 4), but adminPubKeyHash is a deployment parameter with no frozen identity-literal spelling (authority 191-193, KRD-12); no fabricated hash, no unresolved symbol.
- ENTRY-PARAMS: KRD-19(3) datum-module relocation impossible here - no datum module can exist on a minting path with no combinator; both parameters remain named contract parameters (deployment-baked trust model unchanged).
- Net acceptance relation: no entry => the artifact accepts nothing; the source's conditional accept is preserved as stated contract only, so the artifact states no comparable acceptance relation (no-export posture recorded in the artifact per KRD-17).
- Not syntax-checked: no parser/build was run (barred by the work order); A6 accepted-pending-route applies with re-verification at the wave integration gate.

Lane uncertainties for the reviewer: Not syntax-checked: the work order bars builds/parsers/compilers; the controller verifies. Per the style guide's verification note the base-commit route rejects locked forms, so this artifact falls under A6 accepted-pending-route with wave-gate re-verification. tx[`validity] exposes the raw complete interval (authority 982) but no sanctioned upper-bound projection is documented; I treated the source's validRange.to read as a capability gap rather than guessing a view (KRD-06/KRD-15(6)). The source's amount=0 edge (explicit zero entry passes the deadline check since only amount>0 is gated) is preserved implicitly by the contract's 'only when amount > 0' wording. License is unknown per the work order; carried verbatim. Lane id taken verbatim from the work order (w3-cu-0227-karda), consistent with same-wave sibling CU-104.

## cardalog

- Minting-purpose clause head (a would-be minting_script/1) unattested on the locked surface — the purpose boundary itself is a CLG-15 gap; artifact is accepted-pending-route per A6
- Whole policy is reject-all (CLG-17 rung (b)): net acceptance strictly stronger than source — every context rejects where the source conditionally accepts an admin-signed conforming mint or burn
- tx.mint.tokens(ownPolicyId) exactly-one-pair check (source:81-94) unexpressible: the tx mint field exposes no locked or pre-lock relation (repo-wide .clog census this session)
- Token-name equality require (source:87) unexpressible: rides the gapped mint field
- Amount-sign gate amount > BigInt(0) (source:90) unexpressible: rides the gapped mint field
- Validity-range UPPER-bound legs — finiteOrFail (source:91) and inclusive to <= 1893456000000 deadline (source:50,92) — unexpressible: only lower-bound views exist (tx_validity_start/2 locked; tx_validity_lower/1, tx_validity_strict_after/1 pre-lock)
- Admin-signature require isSignedBy (source:97) expressible in isolation (tx_signer/2 + deployment fact) but carried by no clause: every attachable head either swaps the purpose (spending_script) or matches every purpose (_ScriptInfo, the refused CU-201 posture)
- Deployment parameters adminPubKeyHash/tokenName (source:19-28) have no locked construct: recorded per CLG-19.3 with no call site; no hex/byte literal fabricated
- No datum module, traversal_bound, LD-D3 directives, or redeemer tag facts: minting policy has no spent datum, no clause enumerates signatories (unused bounds are located errors, LD-D2), redeemer is plain unused Data with no tagged ABI
- No builds/parsers/compilers run per the work order — route status asserted from the recorded HARNESS.md baseline 2026-09-22, not re-executed; the controller verifies

Lane uncertainties for the reviewer: Posture follows the W3 pure-minting precedents (CU-104/CU-108/CU-095/CU-213): with the minting-purpose head unattested, no purpose-preserving clause can exist, so the otherwise-expressible tx_signer/2 admin leg is carried by no clause — reject-all is the only posture that neither swaps the purpose nor matches every purpose (the refused pre-CLG-17 CU-201 _ScriptInfo spelling; rung (c) fail-open is reserved for no-op-ish accepts, which this issuance-guarding policy is not). A reviewer could argue for the _ScriptInfo+signer clause as documented fail-open; I judged it refused by CLG-17/CU-108. The amount==0 edge is recorded exactly as the source gates it (only amount>0 triggers the deadline legs, source:90); no zero-entry rule is invented. License 'unknown' is taken from the ask. Route status is asserted from the recorded HARNESS.md baseline, not re-executed.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (unchanged): minting purpose with no combinator (KRD-15(2)); the ADMIN-SIGNER membership leg is the sanctioned idiom but its subject is a deployment parameter with no entry or datum module to live in; SINGLE-TOKEN needs the mint view keyed by the own policy and an exactly-one shape match. Unblocks at R3 purposes. R4-P2 parameterization finding: the dossier's parametric-policy/hash-per-instance home for this unit resolves as follows — adminPubKeyHash is identity-valued, and the deployment sidecar is NOT an identity-literal loophole: KRD-12/SUB-PARAM-1 forbid identity values in source AND sidecar (FAM-2 unchanged; the script's own policy id arrives only from the context), so the ADMIN-SIGNER subject stays context-derived; once the minting combinator (R3) lands, the entry can declare its integer deployment parameters through KRD-29.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).
