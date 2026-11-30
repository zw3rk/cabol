# Language family expose (contract portfolio)

**Audience:** language designers / reviewers comparing CABOL + four FEs  
**Portfolio:** [`PORTFOLIO.md`](./PORTFOLIO.md) · **Defects:** [`DEFECTS.md`](./DEFECTS.md)  
**Current boundary:** 32 public family cells, 40 enrolled route variants, and
an evidence-derived qualification ladder

*Offload notes:* DeepSeek/Luna were asked for parallel drafts; this file is the
controller-integrated expose grounded in portfolio evidence (not marketing).

---

## 1. Executive summary

The family can show all eight policies side-by-side in all four frontends:

| Strength | Evidence |
|----------|----------|
| Public portfolio | FC00--FC07 × PasCard/AdaBasic/Karda/CardaLog compile through their enrolled public routes |
| Policy observations | Shared positive, negative, wrong-purpose, malformed-ABI, and non-interference cases cover Spending and Minting |
| Multi-action policies | FC05 claim/cancel and FC06 claim/refund use combined dispatch routes plus retained supporting sources |
| Route topology | 40 implementations: FC01 claim, datum-driven port, and refund are distinct variants in each language |
| Current qualification | Evidence-derived **L0×40**: 29 roots changed and 11 routes lack an accepted current source review |
| Rich **CABOL seed corpus** | Aiken/OpShin/Scalus refs under each `cabol/ref.cabol` |

**Reviewer takeaway:** source files and executable policy routes exist for all
32 cells. This is not proof that the four source languages are complete or
that publication evidence is valid. Commit `70fb4c89` reported L4, but the
post-L4 audit rejected that promotion. The current generated block below is
the live authority for qualification. The active audit checklist records the
remaining evidence, route, language, measurement, API, and metadata gaps.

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
- **Portfolio:** public FC00--FC07 ports exist, including full FC02
  message+owner, FC04 one-shot minting, FC05 dispatch, FC06 hashlock/refund,
  and FC07 gift policies.
- **Pain:** most portfolio support is an exact bounded policy route rather
  than a compositional compiler for the wider documented PasCard surface.
- **UPLC class:** residual SC single-leg small; composite vault multi-leg large (~20KB+ nest warnings).

### AdaBasic

- **Natural for:** `HAS_SIGNER` / `TX_LOWER_BOUND` / `VALUE_PAID_TO`, FOR EACH SC.OUTPUTS.
- **Portfolio:** public FC00--FC07 ports exist, including all current Spending
  and Minting portfolio policies.
- **Pain:** the checked BasicCore surface remains much wider than its
  compositional UPLC lowering; LINQ remains deliberately deferred.
- **Honesty:** residual SC surfaces are keyword BASIC, not VB LINQ.

### CardaLog

- **Natural for:** finite facts + residual folds; `tx_signed_by` residual SC.
- **Portfolio:** public FC00--FC07 finite-policy ports exist. FC00 is a direct
  `always_accept` rule, not the retired zero-threshold teaching form.
- **Pain:** this is not full Prolog or a general finite-Datalog lowerer. The
  enrolled FC01 `port.clog` remains the one 31/32 grammar-census exception.
- **Honesty:** bare Horn dual-parse remains; residual SC is a dedicated surface route.

### Karda

- **Natural for:** K/APL vector residual (`IN SIGNERS`, `VALID-LOWER`, `PAID-TO`).
- **Portfolio:** canonical immutable sources exist for FC00--FC07, including
  datum-driven FC01/FC05 and six-purpose narrowing support where enrolled.
- **Pain:** lookup, scan, align, group, join, and several checked array
  operators still stop before general UPLC lowering.
- **Honesty:** the retired table/SCHEMA dialect is not a supported alternate
  route. Identity is the canonical immutable array/vector language, not SQL.

---

## 3. Cross-language comparison (same policy, different idiom)

| Policy | CABOL seed | PasCard | AdaBasic | CardaLog | Karda |
|--------|------------|---------|----------|----------|-------|
| Vesting | VALIDATE SIGNATURE + TIME | `require-tx-signed-by` + `lower-bound` | `HAS_SIGNER` + `TX_LOWER_BOUND` | `tx_signed_by` + `tx_lower_bound` | `ASSERT IN SIGNERS` + `VALID-LOWER` |
| Gift | VALIDATE SIGNATURE | `require-tx-signed-by` | `HAS_SIGNER` | `tx_signed_by` | `ASSERT IN SIGNERS` |
| Vault claim | complex / residual | multi-leg residual SC composite | same | same | same |
| Hello full | message + sig | exact public route | exact public route | exact public route | exact public route |
| Multisig N-of-M | PERFORM count | signer-count residual | signer-count residual | signer-count residual | signer-count residual |
| NFT one-shot | mint + authority | exact public route | exact public route | exact public route | exact public route |
| HTLC | hash + buyer/refund | exact public route | exact public route | exact public route | exact public route |

Oracle: **pinned ScriptContext Data** + BE-009 (`make test-family-portfolio`), not identical AST.

---

## 4. Where the family still hurts

### Current blocking gaps

1. **Evidence trust:** the old L4 facts were synthetic. Public D1/D2/D3
   execution, exact retained bytes and observed outcomes, two clean
   generations, publication validation, and cleared review remain open.
2. **Source authority:** exact policy recognizers still cover more of the
   portfolio than general checked-program lowerers. Owned errors and source
   mutations must remain final on every route.
3. **Language completeness:** PasCard needs its bounded Pascal core;
   AdaBasic needs general BasicCore lowering; Karda needs its array core;
   CardaLog needs generic finite-plan lowering.
4. **Tooling and APIs:** structured diagnostics, stable installed facades,
   caller-data eval/cost, maps, formatters, and editor support are uneven.
5. **Measurement:** comparable Flat/double-CBOR size and ExUnits are not yet
   recorded for every route. Pretty-text size is not an ExUnits proxy.

**Maturity claim (revised):** CABOL + four experimental FE views over shared residual backend; not “five completed product languages.”

These are the reviewer’s punch list for Wave 11+.

---

## 5. How to read family evidence

The family levels are internal evidence levels. **L4** is earned only when an
exact enrolled public route produces route-bound publication facts through
the D1/D2/D3 and reproducibility gates. L4 is not an external product release.
It does not imply that two languages share an IR, serialized size, execution
cost, or general language completeness. The
[post-L4 dossier](../../lode/critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md)
defines the current acceptance boundary.

Shared examples and language showcases are discovery and regression inputs.
Only sources enrolled as family ports can qualify one of the 40 implementation
routes; compiling a similar shared example cannot substitute for that route.

The frozen invalid-source vocabulary for a future real publication rebuild
keeps each frontend's native machine codes. No accepted L4 facts currently
exist. Keeping these codes avoids a breaking rename:

| Language | Sealed invalid-route code vocabulary |
|----------|--------------------------------------|
| PasCard | `PASC-P5-E010` |
| AdaBasic | `ABAS-E-UNSUPPORTED-CHAR` |
| Karda | `KARD-E0000` |
| CardaLog | `CLOG-CHECK`, with `CLOG-RESIDUAL-SC` on the residual route |

The family JSON envelope is shared; the language code is not. Wave 2 tracks
native structured diagnostics and the removal of CardaLog's wrapper-generated
`CLOG-CHECK`. Do not treat the schema-only diagnostic seam as public CLI
parity until those executable probes pass.

---

## 6. Recommended next ports (post-W10)

1. Finish real public D1/D2/D3 execution and retained-outcome evidence.
2. Close route ownership, purpose, bound, and canonical V3 ABI defects.
3. Build the four general bounded lowerers described in Wave 6.
4. Measure comparable serialization and execution cost with provenance.
5. Complete structured tooling and stable installed APIs.

---

## 7. Verification pointers

```bash
make test-family-portfolio
python3 scripts/test/family/check_family_contract_coverage.py --audit
python3 scripts/test/family/check_family_contract_coverage.py --check-generated
```

The portfolio suite currently runs 27 tests. It covers all 32 cells, shared
verdicts, purpose discrimination, distinct emitted text, grammar acceptance,
and the retained FC01/FC05 action paths. The census audit owns inventory,
topology, the 77 semantic cases, and the 54 ABI cases. These gates do not
replace real publication execution or prove general language completeness.

<!-- C32-GENERATED-BEGIN -->
<!-- Generated by the C32 checker; manual text is outside this block. -->
- Census: 32 cells (L0×32); sources: 165; Aiken references: 15.
- Frontend sources by language: PasCard 21, AdaBasic 20, Karda 15, CardaLog 15; showcases 45/17/7/17.
- Census: 32 cells (L0×32); sources: 160; Aiken references: 15.
- Frontend sources by language: PasCard 15, AdaBasic 14, Karda 15, CardaLog 22; showcases 45/17/7/17.
- Semantic kernel: 77 semantic cases + 54 derived ABI cases.
- Qualification boundary: declared implementation levels are evidence-derived (40 L0). First missing gates: 29 at root mismatch, 11 at no accepted source review.
<!-- C32-GENERATED-END -->
