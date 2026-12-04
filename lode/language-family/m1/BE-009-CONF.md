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
| C01-sc-fixture | Sc_fixture flat inject + residual Vars C01 accept+reject | **yes** (live `c01_live_sc`, deadline/lovelace/redeemer reject) | Success/Failure |
| C02-msig-residual | Multi-sig as residual `n_signers` + PLte (not SC list) | **yes** (PasCard `multi_sig_threshold_c02_ast`) | Success/Failure |
| C02-msig-sc | Multi-sig threshold over ScriptContext signatories | **blocked** | Needs Data/list builtins |
| C03-schema-residual | Schema fingerprint + purpose_tag PEq residual | **yes** (PasCard C03 AST + surface lock) | Success unit path |
| C03-schema-sc | Full schema lock over SC Data | **blocked** | Needs Data + schema decode |
| C04-teach | Teaching policy surface / bound_coll host inject | **partial** | Host inject + residual peq/lte |
| C05-value | Multi-asset conservation on-chain | **blocked** | Needs Value→Data + map builtins |
| C06-mint | Non-Spending mint residual (host/fixture inject) | **yes** accept+reject | PasCard C06 live+surface BE-009 unit/Failure |
| SC-decode | Real ScriptContext Data injection into CEK | **partial** | `evaluate_validator_with_data` applies shared fixture Data blob; residual FE programs may still ignore arg; full unConstr in CEK still limited |
| S2-constr-project | Host Constr field projection | **yes** | `Kernel.Data_project` field_int/bytes/tag (no FE TSelect) |

**Known-divergence log (exercised classes):** empty for C00-accept/reject, C01 residual peq + SC-fixture residual, C02 residual PLte, C03 residual purpose_tag, C06 mint residual accept+reject under Unit dummy after flat inject.

**Blocked classes:** C02-msig-sc, C03-schema-sc, C05 full, SC-decode CEK — **no FE may claim full M3 semantic exit for those classes** until this table marks them exercised with empty divergence.

---

## Implemented fragment

| Feature | Status |
|---------|--------|
| Constants, lam, apply, Error | yes |
| Delay / Force | yes (VDelay; Force reduces) |
| equalsInteger / lessThanInteger / lessThanEqualsInteger | saturated |
| add/sub/mul Integer | saturated |
| ifThenElse | saturated |
| nullList / headList / tailList / mkCons | saturated (const lists) |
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
