# CABOL + Blaster — state of play

**Date:** 2026-08-07  
**Branch (session):** `audit/2026-06-17-findings`  
**Authoritative machine registry:** `lode/BLASTER_STATUS.{json,md}`  
**Per-contract writeup:** `lode/BLASTER_CORPUS_WRITEUP.md`  
**Qwen 3.8-max review:** `lode/critical-review/qwen38-blaster-review.md`  
**Prior writeup review (qwen3.7-plus):** `lode/critical-review/qwen-token-plan-writeup-review.md`  
**Next backlog:** `lode/BLASTER_NEXT.md`

> **Historical snapshot:** current source hashes no longer match the 24 proof
> receipts described here. As of 2026-08-23 the machine registry is 0/24
> product-closed. Use `lode/BLASTER_STATUS.{json,md}` for current truth.

This document is the **honest snapshot** of where the compiler and the Blaster
defect corpus stand. It is descriptive, not a claim that contracts are “fixed”
or that residuals are full Aiken validators.

---

## 1. One-paragraph summary

CABOL is a mature COBOL-style Cardano DSL that compiles to UPLC with a
multi-stage pipeline (parse → AST → CPS → UPLC), rich language surface
(all six Plutus V3 purposes, maps, Constr matching, BLS/ed25519/secp
primitives), and a large contract/test corpus. Blaster is the formal-methods
product that turns CABOL defect fixtures into Lean obligations and closes them
with SMT. As of 2026-08-06 the **machine registry is 24/24 product-closed**
under a hardened anti-fake-close policy (direct Valid, or residual + real
pin-Success `universal_lift`). External review (Qwen 3.8-max, 2026-08-07)
agrees: **24/24 is legitimate process closure, not semantic-fidelity
certification.** Exploit reproduction under authored hypotheses is proved;
source-line localization, byte-equivalence to Aiken, and residual ≡ full
original policy are **not**.

---

## 2. CABOL compiler — where we are

### 2.1 Architecture (stable)

```
CABOL source → Parser → AST → CPS → UPLC (+ sourcemap)
                ↓
         VERIFICATION DIVISION (Blaster theorems)
                ↓
         prep-CEK → Lean Obligations → SMT Theorems
```

Living docs: `lode/ARCHITECTURE.md`, `Agents.md`, `lode/STATE.md` (large
historical log — prefer the banner at the top for Blaster vocabulary).

### 2.2 Language / backend surface (shipped)

| Area | Status |
|------|--------|
| Plutus V3 purposes | All six wired: SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING |
| Maps | `MAP-OF`, `MAP-NAME(KEY)`, `PERFORM VARYING` / `FOR EACH` iteration |
| Constr matching | `EVALUATE MATCHING WHEN CONSTR … WHEN OTHER` |
| Data destructuring | `data-constr-tag`, `data-constr-field-{int,bytes,data}` |
| Crypto primitives | BLS12-381, ed25519, secp256k1 via FUNCTION syntax |
| UPLC + sourcemap | Required product outputs |
| Parser diagnostics | Location-quality errors (project rule) |
| Nix / Makefile | Primary environment and driver |

### 2.3 Broader corpus (compiler, not Blaster)

Historical ROADMAP snapshot (2026-07-22, still useful scale):

- Large unit/regression contract set under `test/contracts/`
- Example contracts under `examples/`
- Language-family frontends (Pascard, Adabasic, Karda, Cardalog) under active
  multi-wave completion — see `lode/language-family/` and recent merges

**Compiler work continues** in parallel (family residual CEK, sourcemaps,
Midnight ZKIR paths, etc.). Blaster product-close does **not** freeze the
compiler; it freezes the **defect-fixture proof registry** under stated gates.

### 2.4 Performance metric (project rule)

On-chain cost is measured in **execution units via `pluc`**, not wall-clock
compile time. Optimization is deferred where `pluc` coverage is incomplete.

---

## 3. Blaster defect corpus — where we are

### 3.1 Scope

| Item | Value |
|------|--------|
| Upstream | [Invariant-0/cardano-ctf](https://github.com/Invariant-0/cardano-ctf) |
| Fixtures | 10 CTF + 14 bank = **24** |
| Mapping | `scripts/cardano_ctf_mappings.sh` |
| Audit | `make audit-cardano-ctf` → **24/24** transcriptions OK (2026-08-06) |
| CABOL sources | `test/contracts/*_defect.cabol` |
| Evidence | `test/blaster_evidence/<id>.json` (+ `*-universallift.json` for residual) |
| Registry | **productClosedCount = 24/24** (generated 2026-08-06T09:25:03Z) |

### 3.2 Product paths

| Path | Count | Requirements |
|------|------:|--------------|
| **Direct** | 17 | Valid + evidence |
| **Refinement** (residual banks) | 7 | Valid + non-vacuous model + pin-Success `universal_lift` + UL receipt |

Residual set (locked): **bank-01, 04, 05, 07, 08, 09, 10**.

### 3.3 What “Valid / product-closed” means

Every closed fixture has essentially:

```text
∀ ctx. attack_hyps(ctx) → isSuccessful(residual_CEK(ctx))
```

That is **exploit reproduction under authored hyps**.

It is **not**:

- Automatic localization of a missing Aiken/CABOL source line  
- Byte-identical Aiken ↔ CABOL  
- Residual ≡ full original multi-validator policy  
- Proof of Blaster/SMT soundness beyond the project’s TCB framing  

### 3.4 Anti-fake-close (why 24/24 is not theater)

Hard-won after skeptic rejections of Isolation-A / model-leaf / vacuous G_pin:

- Residual banks require **real pin-Success** transport (`product_success_congr`),
  not `residual := True` or hyps-imply-model theater  
- Detector patterns reject known theatrical shapes  
- Banks need PROCEDURE REJECT floors; pure-ACCEPT bank close blocked  
- CTF pure-ACCEPT (`ctf-02`, 0 REJECT keyword) is **grandfathered** and weaker  
- UL receipts must be honest (log success, not failed rebuilds)  

### 3.5 Residual engineering honesty

| Class | Fixtures | Residual character |
|-------|----------|--------------------|
| Full residual HEAD | **bank-09** | Best fidelity among residual banks (10 REJECTs) |
| OCCURS-2 hybrid | bank-01,04,05,07,08,10 | Counts + redeemer-leaf integers; attack often in THEOREM hyps |
| Thin direct | ctf-02 (0 REJECT), bank-06 (1 REJECT) | Weak residual strength |
| Isolation-style | ctf-06, ctf-10 (G) | Deliberately thinned product residuals |

### 3.6 Gates (must stay green)

```text
make test-blaster-status                         # 24/24
make test-blaster-product-integrity-structural
make test-blaster-axiom-allowlist
```

Optional: resmoke baselines after large landings; UL clean-checkout rebuild
(not fully durable yet — see gaps).

---

## 4. Qwen 3.8-max review (2026-08-07)

**Model:** Token Plan Singapore `qwen3.8-max`  
**Input:** status + full corpus writeup + GAPS excerpts + STATE banner  
**Artifact:** `lode/critical-review/qwen38-blaster-review.md`

### 4.1 Verdict (quoted in substance)

> **24/24 product-closed is honest only under the project’s own anti-fake-close
> policy.** It is not a general claim of high-fidelity Aiken reproduction.  
> Defensible as **process-closed**, not **semantic closure**.

### 4.2 Strengths called out

1. Machine-derived registry, evidence, mapping audit, anti-fake-close gates  
2. Self-correction (withdrew Isolation-A / model-leaf theater)  
3. Residual banks require non-vacuous pin + lift (not pure hyps → True)  
4. **bank-09** genuinely strong residual content  
5. Explicit gap disclosure in the writeup  

### 4.3 Weaknesses ranked (Qwen)

1. Hybrid banks hide named bugs in hypotheses (01,04,05,07,08, **especially 10**)  
2. **ctf-02** / **bank-06** too thin for strong residual claims  
3. JSON `fidelity: exact|lifted` is misleading (product path ≠ Aiken fidelity)  
4. UL durability (SCRATCH workdirs vs clean-checkout rebuild)  
5. Zero automatic localization  
6. Free-leaf CEK Halt (bank-09) / forward PinSpec (bank-10) open  
7. SMT / `native_decide` / `trustCompiler` TCB must stay framed as TCB  

### 4.4 Fidelity corrections (Qwen)

| Fixture | Correction |
|---------|------------|
| ctf-02 | **Low** residual fidelity (0 REJECT) |
| bank-06 | **Low** residual; Medium match at best |
| bank-10 | **Low** residual until second-output datum is checked |
| bank-01,04,05,07,08 | **Medium–Low** (structure/conservation shells) |
| bank-09 | Keep **High** residual content; annotate free-leaf CEK gap |
| Solid directs | Keep **High** as “attack-shaped residual,” not byte-equivalence |

### 4.5 Recommended hardening backlog (Qwen + campaign)

Priority order for *honest* improvement (no gutting):

1. Rename JSON `fidelity` → `productPath`; add residualFidelity / bugInResidual — **DONE 2026-08-07** (`BLASTER_STATUS.md`).
2. Publish hyp-vs-residual enforcement table for all 24 — **DONE 2026-08-07** (`lode/BLASTER_HYP_RESIDUAL.md`).
3. Harden **ctf-02** (meaningful non-attack REJECT) and **bank-06** (mint qty or explicit downgrade)
4. **bank-10**: residual walk second account datum, or rename claim  
5. Durable UL rebuild target from clean checkout  
6. Free-leaf CEK Halt (bank-09) + forward pin Success (bank-10)  
7. Manual localization maps CABOL predicate ↔ upstream Aiken (checked, not claimed auto)  

---

## 5. Fidelity scorecard (campaign + reviews)

Subjective residual fidelity after writeup + Qwen 3.7 + Qwen 3.8-max:

| Grade | Fixtures |
|-------|----------|
| **High** residual content | Most CTF directs (01,03–05,07–10); bank-00,02,03,11–13; bank-09 (with free-leaf caveat) |
| **Medium** | ctf-06 Isolation residual; hybrid banks if treated as structure+hyps package |
| **Low residual strength** | **ctf-02**, **bank-06**, **bank-10** (semantic gap); hybrid banks if scored residual-only |

Full per-contract five-question writeup: `lode/BLASTER_CORPUS_WRITEUP.md`.

---

## 6. External review inventory

| Review | Model / tool | Artifact |
|--------|--------------|----------|
| Writeup critique | qwen3.7-plus (Token Plan) | `lode/critical-review/qwen-token-plan-writeup-review.md` |
| Blaster corpus critique | **qwen3.8-max** (Token Plan) | `lode/critical-review/qwen38-blaster-review.md` |
| Session critical review | GLM + explore agents | prior implementer `critical-review/*` |
| Multi-review skill | Opus + gpt-5.6-sol | `/multi-review` (available; not re-run this snapshot) |

### Model fleet (ops)

Coordinator: **Grok 4.5**. Lanes: `/qwen-lane`, `/deepseek-lane` (`DEEPSEEK_API_KEY`),
`/gpt-luna`, `/gpt-sol`, `/opus-escalate`, `/glm-lane`, `/model-fleet`.

---

## 7. Open gaps (do not re-close by theater)

| Gap | Severity | Notes |
|-----|----------|-------|
| Hybrid residual ≠ named bug CEK | HIGH | bank-01,04,05,07,08,10 |
| bank-10 redeemer-neg vs 2nd account datum | HIGH | Semantic slippage |
| ctf-02 pure ACCEPT | MEDIUM | Grandfathered |
| bank-06 mint qty not residual-checked | MEDIUM | Thin residual |
| Free-leaf CEK Halt (bank-09) | MEDIUM | Hard; deferred |
| UL clean-checkout durability | MEDIUM | SCRATCH workdirs |
| Localization | MEDIUM | All 24 |
| Multi-script end-to-end theorems | MEDIUM | Most multi-validator CTFs |
| Blaster oracle / SMT TCB | LOW–MED | Framed, not discharged |
| Isolation-A / model-leaf reintroduction | **FORBIDDEN** | Detector must stay armed |

---

## 8. Recommended next moves (practical)

### Blaster (formal)

1. Status schema rename (`productPath`) + residualFidelity columns — **DONE 2026-08-07** (docs + registry + durable UL receipts).  
2. bank-10 residual or claim rename — **highest semantic honesty win**  
3. ctf-02 / bank-06 residual strengthening or explicit Low badges in status  
4. `make test-blaster-universal-lift-rebuild` for residual banks  
5. Optional: re-run `/multi-review` on residual bank CABOL diffs only  

### CABOL (compiler / product)

1. Continue language-family residual CEK waves (Pascard / Adabasic / Karda / Cardalog)  
2. Keep sourcemap / `pluc` integration quality high  
3. Do not treat Blaster 24/24 as “compiler done” — different product surfaces  

### Process

1. Keep **semantically meaningful commits** on recovery branches  
2. **Never push** without explicit permission  
3. Never re-open Isolation-A gutting or empty residual close  

---

## 9. Claim boundary (paste-ready)

```text
We have product-closed 24/24 Blaster defect fixtures under anti-fake-close:
each has Valid exploit implication hyps → residual CEK Success, with
evidence receipts; residual banks also have non-vacuous pin models and
pin-Success universal_lift. This is process-honest exploit reproduction.

We have NOT proved: residual ≡ original Aiken validators; source-line
localization; free-leaf CEK Halt for all residual pins; durable UL rebuild
from clean checkout for all banks; SMT oracle absolute soundness.
```

---

## 10. Key file index

| Path | Role |
|------|------|
| `lode/BLASTER_STATUS.{json,md}` | Machine registry (do not hand-edit) |
| `lode/BLASTER_HYP_RESIDUAL.md` | Hyp-vs-residual enforcement table (all 24) |
| `lode/BLASTER_CORPUS_WRITEUP.md` | Per-contract match / bug / prove / missing |
| `lode/BLASTER_PIN_AUDIT.md` | Pin fidelity matrix |
| `lode/STATE.md` | Long historical state (banner = Blaster vocab) |
| `lode/GAPS.md` | Residual campaign + open items |
| `lode/ROADMAP.md` | Deferred / future (dated; check banner) |
| `lode/ARCHITECTURE.md` | Pipeline |
| `test/contracts/*_defect.cabol` | Fixture sources |
| `test/blaster_evidence/` | Valid receipts |
| `test/blaster_bank*_deep_pin/` | UniversalLift + PinSpec |
| `scripts/blaster_status.py` | productClosed derivation |
| `scripts/cardano_ctf_mappings.sh` | Upstream map |
| `lode/critical-review/qwen38-blaster-review.md` | **This review** |
| `SCRATCH/cardano-ctf-upstream/` | Local CTF clone for audit |

---

*End of state of play. Product-closed means the exploit implication is Valid
under policy — not that the contract is safe, fixed, or fully faithful to Aiken.*
