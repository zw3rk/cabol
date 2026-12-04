# /goal — Wave 10: Family multi-language contract corpus + language expose

**Status:** **CLOSED** (portfolio FC00–FC07 + expose + defects; residual T1/T2 product; T3 honest N/A)  
**Created:** 2026-08-08  
**Authority:** This file + [`WAVE10-PLAN.md`](./WAVE10-PLAN.md)  
**Baseline closed:** Wave 9 residual SC composite + cancel ([`WAVE9-STATUS.md`](./WAVE9-STATUS.md))  
**Living status:** [`WAVE10-STATUS.md`](./WAVE10-STATUS.md)  
**Design inheritance:** [`dossier/11-CROSS-LANGUAGE-EXAMPLE-CONTRACTS.md`](./dossier/11-CROSS-LANGUAGE-EXAMPLE-CONTRACTS.md)  
**Careful plan + prompt:** [`WAVE10-PLAN.md`](./WAVE10-PLAN.md), [`GOAL-PROMPT-WAVE10.md`](./GOAL-PROMPT-WAVE10.md)

---

## 0. Goal

1. Build a **reviewable body of smart contracts** expressed in **CABOL + four FEs** (where natural), for **comparison**.  
2. Seed from existing CABOL ports of **Aiken / OpShin / Plutarch / Scalus / …** under `examples/` (and related test contracts).  
3. Produce a **language review expose** (strengths, idioms, residual honesty, cost notes).  
4. Produce a **defect matrix** that **highlights where the language family still fails** — documenting a gap is product-hard success.  
5. Shared **scenario vectors** + observational BE-009 (or honest residual_mode labels).  
6. Family site / docs entry so reviewers can navigate the portfolio.

### Not this goal

- AdaBasic **LINQ** product (deferred — `ADABASIC-LINQ-W8.md`).  
- **CardaSQL** package (deferred — `BACKLOG-CARDASQL.md`).  
- Full dossier C00–C13 catalogue in one wave (staged cut FC00–FC07).  
- Aiken **byte**-identical UPLC as a gate.  
- FE LSP; Blaster hybrid residual product.  
- Closing every discovered defect (document first).

---

## 1. Engineering law

| Law | Detail |
|-----|--------|
| Dual-parse | W7–W9 surfaces stay green |
| Observable oracle | Behaviour over pinned SC Data, not identical source shape |
| residual_mode honesty | No residual stamp on host-fold-only ports |
| NOT-APPLICABLE + defect | Preferred over fake ports |
| Defects first-class | Every blocked port → DEFECTS.md row |
| Deferred freeze | LINQ + CardaSQL — no product impl |

---

## 2. Gating IDs

| ID | Title | DoD (product-hard) |
|----|-------|-------------------|
| **W10-001** | Portfolio skeleton | `examples/family/` FC00–FC07 + PORTFOLIO + SPEC stubs |
| **W10-002** | Vectors + harness | Shared scenarios + family portfolio tests |
| **W10-003** | CABOL reference freeze | Stable ref paths + compile smoke per FC |
| **W10-004** | FE ports T0+T1 | Multi-lang FC00–FC02 (+FC07); residual preferred |
| **W10-005** | FE ports T2 | Multisig + vault in ≥3 FEs; multi-scenario |
| **W10-006** | Stretch T3 | Mint + HTLC: ≥2 FE each or HIGH defects |
| **W10-007** | Observational matrix | Contract × language accept/reject SCRATCH |
| **W10-008** | Language **EXPOSE** | Narrative review doc |
| **W10-009** | Defect matrix | Living DEFECTS.md with evidence |
| **W10-010** | Site + docs | family-site / README entry |
| **W10-011** | Suites green | Standard + portfolio SCRATCH logs |

### Portfolio cut (FC00–FC07)

| ID | Policy | Primary seed |
|----|--------|--------------|
| FC00 | Always accept | `always_accept` / teaching |
| FC01 | Vesting | `examples/aiken/vesting.cabol` |
| FC02 | Hello owner | `examples/aiken/hello_world.cabol` |
| FC03 | Multisig N-of-M | `examples/aiken/multisig.cabol` |
| FC04 | NFT mint one-shot | `examples/aiken/nft_minting.cabol` |
| FC05 | Vault claim/cancel | W9 residual SC vault demos |
| FC06 | HTLC / hashlock | scalus/complex HTLC seeds |
| FC07 | Gift / simple claim | `examples/opshin/gift.cabol` |

### Deferred (not Wave 10 implementation)

| Item | Doc |
|------|-----|
| AdaBasic LINQ | `ADABASIC-LINQ-W8.md` |
| CardaSQL package | `BACKLOG-CARDASQL.md` |

---

## 3. Orchestration

```
Wave 0: docs/status/plan/prompt
Wave 1: portfolio skeleton + CABOL freeze
Wave 2: vectors + harness
Wave 3: T0–T1 FE ports (glm-lane ×4)
Wave 4: T2 multisig + vault packaging
Wave 5: T3 mint + HTLC attempts + defects
Wave 6: EXPOSE + DEFECTS + matrix
Wave 7: site
Wave 8: full verify SCRATCH
```

**Start:** Wave 1 corpus skeleton — **not** LINQ, CardaSQL, or expose-without-ports.

---

## 4. AC complete when

- [x] W10-001…011 `done` or user `wontfix`  
- [x] No LINQ / CardaSQL product impl  
- [x] EXPOSE + DEFECTS exist and are non-theater  
- [x] T0+T1 multi-lang bar met; T2/T3 bars met  
- [x] Legacy dual-parse + standard suites green with SCRATCH  
- [x] Skeptic checklist in WAVE10-PLAN §9 passes  

---

## 5. Session log

- 2026-08-08: Ambitious Wave 10 designed after W9 close — multi-language contract body from Aiken/peer CABOL seeds; expose + defect matrix as first-class deliverables.  
- 2026-08-08: Executed — portfolio + harness + residual ports + expose/defects; DeepSeek/Luna/GLM offload; suites green.
