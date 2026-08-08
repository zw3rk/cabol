# Wave 10 — language family expose (contract portfolio)

**Audience:** language designers / reviewers comparing CABOL + four FEs  
**Portfolio:** [`PORTFOLIO.md`](./PORTFOLIO.md) · **Defects:** [`DEFECTS.md`](./DEFECTS.md)  
**Baseline residual:** Waves 8–9 residual SC wrappers + composite vault claim  

*Offload notes:* DeepSeek/Luna were asked for parallel drafts; this file is the
controller-integrated expose grounded in portfolio evidence (not marketing).

---

## 1. Executive summary

The family can now **show real smart-contract policies side-by-side**:

| Strength | Evidence |
|----------|----------|
| Residual SC **signer / validity / paid** multi-FE | FC01 vesting, FC07 gift, FC05 vault claim/cancel — product residual, BE-009 |
| Single residual **vault claim UPLC** | Wave 9 composite; FC05 ports |
| Honest **NOT-APPLICABLE** | FC02 (message), FC03 (multisig count), FC04 (mint), FC06 (hash) |
| Rich **CABOL seed corpus** | Aiken/OpShin/Scalus refs under each `cabol/ref.cabol` |

**Reviewer takeaway:** residual SC for classic spending checks is real across
all four FEs. Multi-signer threshold, minting, hashlock, and redeemer-message
equality are the **exposed product gaps** (HIGH defects) — not hidden.

Deferred by policy: AdaBasic LINQ, CardaSQL.

---

## 2. Per-language dossier

### CABOL (host)

- **Natural for:** full COBOL-shaped contracts, multi-purpose, OCCURS, VALIDATE SIGNATURE/TIME.
- **Portfolio role:** **reference** seed (`cabol/ref.cabol`) from Aiken/OpShin ports.
- **Pain:** FE residual surfaces are thinner; comparing FE residual SC to full CABOL host-IF is **not** byte equivalence and must not be claimed as such.
- **Honesty:** CABOL refs may use teaching VALIDATE; residual product for FE is `Residual_sc_pred`.

### PasCard

- **Natural for:** Wirth structure, `require-tx-*` residual SC, case/when residual.
- **Portfolio:** FC01/FC05/FC07 residual SC ports green; FC00 teaching accept; FC02 partial only.
- **Pain:** Redeemer string message residual (FC02); multisig count (FC03).
- **UPLC class:** residual SC single-leg small; composite vault multi-leg large (~20KB+ nest warnings).

### AdaBasic

- **Natural for:** `HAS_SIGNER` / `TX_LOWER_BOUND` / `VALUE_PAID_TO`, FOR EACH SC.OUTPUTS.
- **Portfolio:** same residual SC set as PasCard for T1/T2 vault.
- **Pain:** same residual gaps; LINQ deliberately **not** used (deferred).
- **Honesty:** residual SC surfaces are keyword BASIC, not VB LINQ.

### CardaLog

- **Natural for:** finite facts + residual folds; `tx_signed_by` residual SC.
- **Portfolio:** vesting/gift/vault residual SC; FC00 via THRESHOLD residual teaching.
- **Pain:** multi-signer count as residual; not full Prolog.
- **Honesty:** bare Horn dual-parse remains; residual SC is a dedicated surface route.

### Karda

- **Natural for:** K/APL vector residual (`IN SIGNERS`, `VALID-LOWER`, `PAID-TO`).
- **Portfolio:** multi-leg vector compose for vesting/vault.
- **Pain:** JOIN residual refused (correct); threshold multisig count not vector-product yet.
- **Honesty:** SCHEMA dual-parse kept; identity is vector residual SC, not SQL.

---

## 3. Cross-language comparison (same policy, different idiom)

| Policy | CABOL seed | PasCard | AdaBasic | CardaLog | Karda |
|--------|------------|---------|----------|----------|-------|
| Vesting | VALIDATE SIGNATURE + TIME | `require-tx-signed-by` + `lower-bound` | `HAS_SIGNER` + `TX_LOWER_BOUND` | `tx_signed_by` + `tx_lower_bound` | `ASSERT IN SIGNERS` + `VALID-LOWER` |
| Gift | VALIDATE SIGNATURE | `require-tx-signed-by` | `HAS_SIGNER` | `tx_signed_by` | `ASSERT IN SIGNERS` |
| Vault claim | complex / residual | multi-leg residual SC composite | same | same | same |
| Hello full | message + sig | **blocked** W10-D001 | blocked | blocked | blocked |
| Multisig N-of-M | PERFORM count | **blocked** W10-D002 | blocked | blocked | blocked |

Oracle: **pinned ScriptContext Data** + BE-009 (`make test-family-portfolio`), not identical AST.

---

## 4. Where the family still hurts

### P0 — residual path integrity (external review 2026-08-08)

0. **W10-D009–D012** — residual **line scanners** can ignore `REJECT` / unknown lines / collapse multi-signer (ChatGPT; **code-verified**). Product residual must go through normal parse → check → typed IR. See `EXTERNAL-REVIEW-SYNTHESIS.md`.

### Portfolio capability gaps

1. **W10-D001** — redeemer message residual (hello world full policy)  
2. **W10-D002** — multi-signer **threshold count** residual fold  
3. **W10-D003** — minting-purpose residual portfolio ports  
4. **W10-D004** — hash preimage residual for HTLC  
5. **W10-D008** — vault/vesting **datum field** residual (deadline still teaching constant in FE ports)  
6. Teaching residual honesty (FC00) — T0 paths are not residual SC product; labeled  

**Maturity claim (revised):** CABOL + four experimental FE views over shared residual backend; not “five completed product languages.”

These are the reviewer’s punch list for Wave 11+.

---

## 5. Recommended next ports (post-W10)

1. Residual **message/bytes eq** on redeemer → unlock FC02 full multi-lang.  
2. Residual **signer-count ≥ N** fold → unlock FC03.  
3. Residual **hash** builtin surface → unlock FC06.  
4. Residual **mint** purpose demos → unlock FC04.  
5. Residual **datum project** into claim (revisit W9-004).  
6. Only then consider LINQ/CardaSQL as **separate** goals.

---

## 6. Verification pointers

```bash
make test-family-portfolio
# SCRATCH: implementer/SCRATCH/wave10-suite-portfolio.log
```

Portfolio residual gates: FC01 ×4 FE, FC07 ×4 FE, FC05 claim/cancel (pascard harness; other FEs share residual surface files).
