# WO GEN-3 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

## Do now

Checked Core already has `If of expr * statement list * statement list`.
Public `compile_source` of a CONTRACT whose body is

```
IF TRANSACTION_SIGNED_BY(Ben) THEN
  ACCEPT
ELSE
  REJECT "unsigned"
END IF
```

must lower both arms. `basic_core_residual.requirement_body` today only
walks Require-then-Accept, so IF is Not_applicable. Lower Core.If when
the condition is an enrolled primitive (signer / validity / paid /
hashlock) and each arm is Require* + ACCEPT or REJECT.

1. THEN ACCEPT / ELSE REJECT is the minimum.
2. THEN REQUIRE … ACCEPT / ELSE REJECT is in bounds.
3. Unsupported IF condition (host arithmetic that is not an enrolled
   primitive) fail-closes. Do not host-fold it into always-accept.
4. Existing CONST signer REQUIRE (GEN-1) and TYPE Box CONTEXT (GEN-2)
   still compile. compile-contract CLI catalog is **not** this slice.

## Tests

- − CONTRACT IF TRANSACTION_SIGNED_BY(CONST or hex) THEN ACCEPT ELSE REJECT
  compiles; eval accepts the stated key and rejects another.
- + IF with THEN REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(literal)
  ACCEPT ELSE REJECT still a residual, not a vault factory.
- + GEN-1 AnyName CONST signer without IF still compiles.
- − IF Item > 0 THEN ACCEPT ELSE REJECT (non-enrolled condition)
  fail-closes.

Focused dune tests + commit.
