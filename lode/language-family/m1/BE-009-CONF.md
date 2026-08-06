# BE-009-CONF — reference evaluator conformance (programme residual)

**Updated:** 2026-08-06  
**Module:** `Cabol_backend.Eval_reference`  
**Status:** **Residual fragment for C00 + integer comparison / ifThenElse + Delay/Force.**  
Not a full Plutus public-suite pass certificate.

---

## Semantic classes for C01–C06 (inventory)

| Class ID | Description | Exercised by BE-009? | Outcome |
|----------|-------------|----------------------|---------|
| C00-accept | Validator returns unit | **yes** | Success unit (`evaluate_validator`) |
| C00-reject | Validator hits `error` | **yes** | Failure |
| C01-host-fold | Host-folded Require/lovelace → unit/error UPLC | **yes** (same as C00 shapes) | Success/Failure |
| C01-residual-peq | Residual `equalsInteger` + `ifThenElse` | **yes** (PasCard redeemer_tag path) | Success when eq holds |
| C02-msig | Multi-sig threshold over ScriptContext signatories | **blocked** | Needs Data/list builtins |
| C03-schema | Schema lock / purpose structure | **blocked** | Needs Data + schema decode |
| C04-teach | Teaching policy surface | **partial** | Host-fold only if lowers to C00/peq |
| C05-value | Multi-asset conservation on-chain | **blocked** | Needs Value→Data + map builtins |
| C06-mint | Non-Spending mint policy | **yes** if host-fold/peq only | PasCard minting showcase eval unit |
| SC-decode | Real ScriptContext Data injection | **blocked** | `evaluate_validator` uses Unit dummy |

**Known-divergence log (exercised classes):** empty for C00-accept, C00-reject, C01-residual-peq, C06 host-fold mint showcase under Unit dummy.  

**Blocked classes:** C02/C03/C05 full, SC-decode — **no FE may claim full M3 semantic exit for those classes** until this table marks them exercised with empty divergence.

---

## Implemented fragment

| Feature | Status |
|---------|--------|
| Constants, lam, apply, Error | yes |
| Delay / Force | yes (VDelay; Force reduces) |
| equalsInteger / lessThanInteger / lessThanEqualsInteger | saturated |
| add/sub/mul Integer | saturated |
| ifThenElse | saturated |
| Other builtins | Unsupported when reduced |
| Costing | not implemented |
| ScriptContext Data args | not implemented (Unit stand-in) |
| Public Plutus conformance suite | **not run** |

API:

```ocaml
val run : Uplc_ast.program -> t
val run_applied : Uplc_ast.program -> Uplc_ast.constant list -> t
val evaluate_artifacts : Backend_artifacts.t -> t
val evaluate_validator : Backend_artifacts.t -> t  (* + Unit dummy *)
```

---

## Tests

`make test-backend` — C00 eval, equalsInteger, ifThenElse, evaluate_validator.  
`make test-pascard` — BE-009 observational always_accept/reject, redeemer PEq, minting C06.

---

## Gate policy

- BE-009 **available** for C00 and residual integer/if paths.
- Full BE-009-CONF (public suite empty divergence for all C01–C06 classes) **not satisfied**.
- M3 semantic exit for **participating** showcases that only use exercised classes is allowed with this honest boundary; SC-decode and C02/C05 full remain blocked.
