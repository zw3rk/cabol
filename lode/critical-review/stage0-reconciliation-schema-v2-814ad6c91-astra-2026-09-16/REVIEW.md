# Schema v2 `814ad6c91` bounded Astra review

**REJECT. `814ad6c910c13924181f59b83e27b3a16b94c345` is not ready for the full gate.** Two retained requirements remain incomplete.

1. The DAG control has no declared product dependency. Its `declared_edges` assertion counts `cross_authority_refs`, while production builds declared dependency edges from `products[].dependencies`. Both DAG variants have zero actual product dependencies and two cross-authority references. Add one actual acyclic `products[].dependencies` edge and assert exact endpoints.

2. The delimiter sensitivity test mutates `_check_cycles` on a hand-built graph and bypasses `_validate_context_graph`, where the original identity defect occurs. A production-builder delimiter-join mutant still passes the new sensitivity test while the older structural-ID regression fails. Run the collision fixture through `_validate_context_graph` before and during the mutation, with separate valid controls.

Verified corrections:

- Source token `plan`, resolution, constructor text, spans, proof bytes and hashes agree.
- Unknown-tail preservation covers existing and absent outputs.
- Positive absent-output CLI cases require zero status and start with no ledger.
- Production schema remains SHA-256 `0877d78f94b65561b871bcc91979f0095e8e4516cdc895cbe714f02f3bcd49ae`.

The four-test bounded command passed in 18.605 seconds. Separate fixture/builder-mutation probes confirmed the two gaps. No full gate or candidate edit ran. Finish only these two test corrections before full-gate qualification.
