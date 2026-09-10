# GEN-4 — non-recursive helpers; public compile FILE owns the product

**Law (same as GEN-1–GEN-3):** the four languages are general, scoped to
smart-contract work. They must not hardcode a specific contract.

GEN-1 lowered primitive conjunctions. GEN-2 lowered declared datum
products. GEN-3 lowered aliases, N-arm dispatch, and IF.
GEN-4 unfolds **non-recursive user helpers** and makes **`compile FILE`**
(no catalog flag) the public compile owner.

## Slice 4

1. A **non-recursive helper** whose body is enrolled primitives must
   compile by inlining/unfolding:
   - AdaBasic `FUNCTION` + `RETURN` enrolled primitive; `REQUIRE Call(…)`
   - PasCard `function` / `call` of a require-block
   - CardaLog one extra Horn rule used by the query
     (`signed(X) :- tx_signatory(X)`)
   - Karda has no functions; public `karda compile FILE` (no `--flagship`)
     is the helper analog: the source owns the policy
2. Public **`compile FILE`** (library and CLI) is the product owner.
   `--flagship fc01|fc03|fc05` and compile-contract **factory flags**
   (`--beneficiary-hex`, `--custodian`, …) must not be required when the
   source already states the policy. They may remain as optional overlays.
   They must not refuse a source that public compile accepts solely
   because a catalog name is missing.
3. Recursion fail-closes. Extra unexplained Horn still fail-closes.
4. Fail closed if this slice cannot lower the IR.

Not this slice: full Horn SLD, nested recursive functions, deleting the
CLI flags from the binary.

## Lanes

| Lane | WO |
|------|----|
| PasCard | `WO-GEN4-PASCARD.md` |
| AdaBasic | `WO-GEN4-ADABASIC.md` |
| Karda | `WO-GEN4-KARDA.md` |
| CardaLog | `WO-GEN4-CARDALOG.md` |

No Co-authored-by. No push. ACL per lane. TDD −/+.
