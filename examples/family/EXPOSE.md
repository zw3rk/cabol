# Wave 11 — language family expose (contract portfolio)

**Audience:** language designers / reviewers comparing CABOL + four FEs  
**Portfolio:** [`PORTFOLIO.md`](./PORTFOLIO.md) · **Defects:** [`DEFECTS.md`](./DEFECTS.md)  
**Baseline residual:** Waves 8–9 residual SC wrappers + Wave 11 FC01/FC03 flagship programs

*Offload notes:* DeepSeek/Luna were asked for parallel drafts; this file is the
controller-integrated expose grounded in portfolio evidence (not marketing).

---

## 1. Executive summary

The family can now **show real smart-contract policies side-by-side**:

| Strength | Evidence |
|----------|----------|
| Residual SC **signer / validity / paid** multi-FE | FC01 vesting, FC07 gift, FC05 vault claim/cancel — product residual, BE-009 |
| FC01 separate **claim/refund** residual programs | ×4 FE; claim signer + lower-bound, refund custodian signer |
| FC03 **2-of-3 threshold** residual program | ×4 FE; positive and negative observations |
| Single residual **vault claim UPLC** | Wave 9 composite; FC05 ports |
| Honest **NOT-APPLICABLE** | FC02 (message), FC04 (mint), FC06 (hash) |
| Rich **CABOL seed corpus** | Aiken/OpShin/Scalus refs under each `cabol/ref.cabol` |

**Reviewer takeaway:** residual SC for classic spending checks is real across
all four FEs. FC03 threshold is now exposed as a residual flagship with
positive and negative observations; minting, hashlock, and redeemer-message
equality remain the **exposed product gaps** (HIGH defects) — not hidden.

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
- **Portfolio:** FC01 claim/refund, FC03, FC05, and FC07 residual SC ports are
  present; FC00 is teaching-only and FC02 remains partial.
- **Pain:** Redeemer string message residual (FC02); FC03 remains a residual
  route rather than a full normal-parser pipeline.
- **UPLC class:** residual SC single-leg small; composite vault multi-leg large (~20KB+ nest warnings).

### AdaBasic

- **Natural for:** `HAS_SIGNER` / `TX_LOWER_BOUND` / `VALUE_PAID_TO`, FOR EACH SC.OUTPUTS.
- **Portfolio:** same FC01/FC03/FC05/FC07 residual SC set as PasCard for T1/T2 vault.
- **Pain:** same residual gaps; LINQ deliberately **not** used (deferred).
- **Honesty:** residual SC surfaces are keyword BASIC, not VB LINQ.

### CardaLog

- **Natural for:** finite facts + residual folds; `tx_signed_by` residual SC.
- **Portfolio:** vesting/gift/vault residual SC plus FC03 threshold; FC00 via
  THRESHOLD residual teaching.
- **Pain:** not full Prolog; FC03 remains a dedicated residual route.
- **Honesty:** bare Horn dual-parse remains; residual SC is a dedicated surface route.

### Karda

- **Natural for:** K/APL vector residual (`IN SIGNERS`, `VALID-LOWER`, `PAID-TO`).
- **Portfolio:** FC01 claim/refund, FC03 threshold, and multi-leg vector compose for vesting/vault.
- **Pain:** JOIN residual refused (correct); FC03 uses the dedicated
  signer-count residual route rather than a general vector combinator.
- **Honesty:** SCHEMA dual-parse kept; identity is vector residual SC, not SQL.

---

## 3. Cross-language comparison (same policy, different idiom)

| Policy | CABOL seed | PasCard | AdaBasic | CardaLog | Karda |
|--------|------------|---------|----------|----------|-------|
| Vesting | VALIDATE SIGNATURE + TIME | `require-tx-signed-by` + `lower-bound` | `HAS_SIGNER` + `TX_LOWER_BOUND` | `tx_signed_by` + `tx_lower_bound` | `ASSERT IN SIGNERS` + `VALID-LOWER` |
| Gift | VALIDATE SIGNATURE | `require-tx-signed-by` | `HAS_SIGNER` | `tx_signed_by` | `ASSERT IN SIGNERS` |
| Vault claim | complex / residual | multi-leg residual SC composite | same | same | same |
| Hello full | message + sig | **blocked** W10-D001 | blocked | blocked | blocked |
| Multisig N-of-M | PERFORM count | signer-count residual | signer-count residual | signer-count residual | signer-count residual |

Oracle: **pinned ScriptContext Data** + BE-009 (`make test-family-portfolio`), not identical AST.

---

## 4. Where the family still hurts

### P0 — residual path integrity (external review 2026-08-08)

0. **W10-D009–D012** — residual **line scanners** can ignore `REJECT` / unknown lines / collapse multi-signer (ChatGPT; **code-verified**). Product residual must go through normal parse → check → typed IR. See `EXTERNAL-REVIEW-SYNTHESIS.md`.

### Portfolio capability gaps

1. **W10-D001** — redeemer message residual (hello world full policy)  
2. **W10-D003** — minting-purpose residual portfolio ports
3. **W10-D004** — hash preimage residual for HTLC
4. **W10-D008** — vault/vesting **datum field** residual (deadline still teaching constant in FE ports)
5. Teaching residual honesty (FC00) — T0 paths are not residual SC product; labeled

**Maturity claim (revised):** CABOL + four experimental FE views over shared residual backend; not “five completed product languages.”

These are the reviewer’s punch list for Wave 11+.

---

## 5. Recommended next ports (post-W10)

1. Residual **message/bytes eq** on redeemer → unlock FC02 full multi-lang.
2. Residual **hash** builtin surface → unlock FC06.
3. Residual **mint** purpose demos → unlock FC04.
4. Residual **datum project** into claim (revisit W9-004).
5. Only then consider LINQ/CardaSQL as **separate** goals.

---

## 6. Verification pointers

```bash
make test-family-portfolio
# Evidence: lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave11-suite-family-portfolio-hardened2.log
```

Portfolio residual gates: FC01 claim/refund ×4 FE, FC03 ×4 FE, FC07 ×4 FE,
FC05 claim/cancel (family harness).

Hardened matrix: backend 46/46; PasCard 285/285; AdaBasic 200/200; Karda
199/199; CardaLog 163/163; family portfolio 13/13 after a PasCard fixture
comment fix; optional C01 agreement 16/16.
Hardened logs: `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave11-suite-*-hardened.log`;
family rerun: `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave11-suite-family-portfolio-hardened2.log`.

## Wave 11 process and measurement honesty

GLM transport returned empty or no-delta results in all four lanes. Copilot
Luna fallback was explicitly authorized and used only in isolated lane ACLs,
with per-lane review and tests. This fallback is not normal GLM completion and
must not be presented as if GLM transport succeeded.

W11-C has measured hard textual character caps in `COST.md`. Ledger ExUnits
CPU and memory remain unmeasured; textual size is not an ExUnits proxy.

Adversarial hardening is closed: residual routing is order-independent and
fail-closed; duplicate validity and payment clauses are rejected; backend
N-of-M preconditions are enforced; and PasCard/CardaLog signer-count tokens
are strictly validated.

The FC01/FC03 evidence is a residual-route flagship, not a full
normal-parser/AST pipeline claim. The route remains privileged line handling.

<!-- C32-GENERATED-BEGIN -->
<!-- Generated by the C32 checker; manual text is outside this block. -->
- Census: 32 cells (L0×12/L2×20); sources: 151; Aiken references: 15.
- Shared corpus per language: PasCard 15, AdaBasic 15, Karda 15, CardaLog 15 (equal by gate); showcases 45/16/7/15.
- Semantic kernel: 76 semantic cases + 54 derived ABI cases.
- Qualification boundary: declared implementation levels are evidence-derived (12 L0, 28 L2). First missing gates: 8 at no accepted source review, 4 at semantic outcome mismatch (fc01-claim-accept), 4 at semantic outcome mismatch (fc01-refund-accept), 4 at semantic outcome mismatch (fc02-accept).
<!-- C32-GENERATED-END -->
