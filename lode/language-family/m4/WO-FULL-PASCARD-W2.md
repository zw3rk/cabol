# WORK ORDER — PasCard wave 2

**ACL:** src/pascard test/pascard examples/pascard · **Test:** make test-pascard

1. **PASC-4:** Residual on-chain-style fold: fixed-length list of ints as residual
   PAdd chain (or HeadList if BE-009 supports) with threshold Eval_reference
   accept+reject — not host-only Bound_coll inject alone.
2. **PASC-5 CLI:** Ensure `pascard compile` writes `.uplc` + optional `.map` when
   --source-map; test or smoke example path.
3. **PASC-3:** At least one test using `evaluate_validator_with_data` + Sc_fixture
   Data blob (accept path) in addition to Unit dummy.

Commit green. No goal-complete.
