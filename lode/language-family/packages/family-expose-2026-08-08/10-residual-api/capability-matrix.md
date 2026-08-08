# Residual capability matrix (W5-015)

**Updated:** 2026-08-08 · product residual bar (not commercial multi-script)

| Capability | PasCard | AdaBasic | Karda | CardaLog | CABOL host |
|------------|---------|----------|-------|----------|------------|
| Residual SC C01 axes | fixture inject + BE-009 | residual SC | N/A tables | outputs-list residual API | Residual_c01 product |
| Vault S3 **composite** claim (W9) | require-tx-* multi-leg → one UPLC | HAS_SIGNER+… multi-leg | vector multi-leg | tx_* multi-leg | compile_vault_s3_claim |
| Vault S3 cancel residual | require-tx-signed-by cust | HAS_SIGNER cust | ASSERT IN SIGNERS | tx_signed_by(cust) | compile_vault_s3_cancel |
| SC.OUTPUTS fold | partial / list walk | FOR EACH sugar | N/A | residual API | teaching / residual_c01 fee axis |
| MAP_SUM residual | — | yes | — | — | Map_ada kernel |
| THRESHOLD table sum | list recursive API | residual sum | TABLE surface | FACT→threshold | — |
| N>8 recursive fold | surface recursive sum | residual lists | Constr-row API | X6 residual | Residual_list_rec |
| Constr-row recursive | — | — | **package API** | — | — |
| biloc B+I | — | — | **package API** | — | — |
| Map_ada Value | via kernel fixtures | residual maps | — | — | kernel |
| Teaching Constr Value | secondary | secondary | secondary | secondary | secondary |
| FE LSP | **absent** (deferred) | absent | absent | absent | **cabol-lsp** |
| Host-fold teaching examples | yes | yes (tiny UPLC) | minimal | explain host | host-IF parallel |

See [`vocabulary.md`](./vocabulary.md).
