# Four-language sample parity: next authorization decision

Date: 2026-08-11

## Current boundary

The Phase-0 inventory and checker are accepted. The controller records 107 human sources: PasCard 40 primary plus 9 supplemental, AdaBasic 13 plus 9, CardaLog 8 plus 9, and Karda 10 plus 9. All 16 required FC01/FC03/FC05/native cells remain honestly `test-only`; completeness remains RED.

The only new FE artifacts accepted in this goal are two human PasCard controls:

- `examples/pascard/wirth_arithmetic_reject.pascard`
- `examples/pascard/invalid/wirth_missing_then.pascard`

They do not establish a public evidence route or promote a cell.

## Exhausted bounded lanes

| Lane | Attempts used | Honest result | First blocker |
|---|---:|---|---|
| Controller Phase-0 matrix | 2/2 | PASS after five Sol reviews | Later review found a native-binding contract mismatch; no claim changed |
| S-02B.1 | 3/3 | DEFERRED | M8 compact 50,530, 531 bytes above the strict cap, plus binder-rewrite and structural-control defects |
| AdaBasic native | 2/2 | DEFERRED | Legacy CLI regression, unsafe bundle publication, incomplete receipt/tool/cleanup gates |
| PasCard native | 2/2 | DEFERRED | Ten provenance, publication, process, diagnostic, and missing-negative gates |
| CardaLog native | 2/2 | DEFERRED | Parent-directory replacement race, suppressed cleanup failures, and incomplete publication negatives |

Karda K2C and the CardaLog retained-context route were not dispatched because S-02B.1 is a hard prerequisite. The common FC01/03/05 public lanes likewise remain blocked.

## Verified matrix correction

Schema v2 wrongly requires the same family-vector file for native showcases whose semantics are intentionally language-specific. The reviewed schema-v3 correction uses an exact `program_source` plus a typed runtime input:

```text
file(path,length,sha256) | arguments(argv) | unit(cli_tokens)
```

Exact cross-language file identity remains mandatory for FC01/FC03/FC05 only. Native vectors keep identical IDs, outcomes, evidence fields, and acceptance strength, but their typed inputs may differ and must be consumed by the live public route. This is a boundary correction, not a coverage relaxation. It promotes no cell by itself.

## Smallest useful authorization

To continue without violating the frozen numeric budgets, authorize these bounded additions explicitly:

1. One additional 2,400-second Luna controller-matrix attempt for schema v3, followed by a fresh Sol xhigh review. No second dispatch without separate approval.
2. One additional 2,400-second Luna S-02B.1 attempt using only the reviewed fused closed ScriptContext-prefix gate architecture, followed by full size/semantic/structural gates and Sol xhigh review.
3. After schema v3 passes, one additional 2,400-second Luna attempt each for AdaBasic, PasCard, and CardaLog native evidence, using their preserved materially different repair architectures and fresh Sol reviews.

Karda retains its original unused K2C budget, but K2C must still wait for S-02B.1. L-C3D and all FC sample lanes also remain prerequisite-gated.

Without this explicit budget expansion, every remaining implementation item is either numerically exhausted or prerequisite-blocked. Further dispatch would violate the active goal. The correct action is to stop rather than weaken gates or invent ceremonial shared inputs.

No push or deployment occurred.
