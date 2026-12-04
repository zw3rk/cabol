# Shared residual vocabulary (W5-044 / W5-015)

**Status:** living — Wave 5 honesty package  
**Do not** equate `language_id` stamps with surface residual depth.

## Modes

| Mode | Meaning |
|------|---------|
| **host** / **host-fold** | Compiler decides accept/reject; UPLC may be tiny unit/error |
| **residual** | On-chain CEK decides accept/reject via primop walk |
| **fixture-residual** | Residual program uses host-injected flat vars from `Sc_fixture` / `with_sc_fixture` (not full SC Data decode of all fields in the surface program) |

## Tokens

| Token | Meaning | Residual honesty |
|-------|---------|------------------|
| `SC.OUTPUTS` | TxInfo outputs list (Data) | Residual list walk when lowered via UnListData path |
| `RESIDUAL o` / `FOR EACH RESIDUAL` | On-chain fold sugar | Not host iteration |
| `MAP_SUM` | Map value residual sum | Residual fold over map entries |
| `THRESHOLD` | Accept iff sum ≥ N | Residual compare |
| `ACCEPT` / `REJECT` | Validator success unit / Failure | Observational BE-009 outcomes |
| `Map_ada` | Nested Map CurrencySymbol→TokenName→Integer | Prefer over teaching Constr Value |
| Teaching Constr Value | `Constr 0 [I lovelace]` | Secondary teaching shape |
| `language_id` | Metadata stamp on compile | **Not** proof of surface residual SC |

## Anti-claims

- No full SQL for Karda TABLE surface  
- No unbounded Prolog for CardaLog  
- No “surface residual SC” for fixture-only inject without warning  
