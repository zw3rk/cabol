PasCard FC03 authored-bound scope finding — no test/source change proposed as approved yet

Current source ce2 (unchanged through test-only d36bdcfaa) rejects all canonical threshold source runtime bounds other than8 in Canonical_v2.admit_canonical_typed, with source-located PASC-P5-E010. The parser still accepts bounded9. Public compile_source and direct Canonical_v2.compile_source share this owner; there is no explicit enrolled-vs-general argument in the current owner.

Distinct protected sources are retained here:
- fc03-enrolled-original.pascard / fc03-enrolled-bounded9.pascard: actual ledger file FamilyMultisigThreshold with literal PaymentKeyHashes, mutation of the enrolled source. The RB01 test specifically requires the mutation to fail.
- fc03-general-original.pascard / fc03-general-bounded9.pascard: protected test_threshold_v2's CanonicalThresholdV2 with symbolic a1/a2/a3. Its explicit runtime-bound-nine-is-language expectation accepts both parse and compile before this change.

Authority tension:
- APPROVAL-PACKET RB01 applies S=8 to enrolled walks, says FC03 already freezes MAX8, and preserves old unbounded helpers as compatibility/teaching seams. This alone does not clearly ban every authored bounded9 source.
- /private/tmp/WO-PASCARD-RB01-CURRENT-ROUTES-PHASE-B-2026-09-08.md requirement3 says FC03 parsed bounded8 must agree with sealedS8 and must not select another runtime limit/enrolled profile. The prior current-route inventory and preserved RED enforce this for a mutated enrolled source.
- The shared source compiler classifies both source forms into the same canonical threshold owner. Current enforcement meets the enrolled mutation RED but also changes the independently protected general authored source.

Measured controls in fc03-bound-probe-result.log: bounded8 parse=true/artifact=true; bounded9 parse=true/artifact=false, fc03-bound-9.pascard:6:54 error PASC-P5-E010 runtime signatory bound must equal the enrolled bound8.

Supervisor decision needed on scope, before changing the protected oracle: if all canonical threshold owner sources are intended to use the sealed profile, explicitly approve the general bounded9 compile rejection while retaining parse acceptance and the authored capacity4 positive. Otherwise this is a source compatibility regression and needs a separately reviewed internal distinction between enrolled strict compilation and general authored bounds; do not normalize by filename or merely match a contract name. No public API expansion has been proposed.

Separately, threshold FC01 ninth-output expectation is a source route with the same canonical paid-walk owner. Existing eight-output success and ninth-output old accept are on the same retained artifact. Its relationship to the enrolled FC01 source must also be resolved before changing this protected expectation. The current RB01 installed enrolled matrix already independently proves eight success/nine rejection and early-success-tail rejection.
