# WO PasCard W5 — close remaining PASC-1/3/4/5/6 to DONE

ACL: src/pascard test/pascard examples/pascard · make test-pascard

1. **PASC-1 DONE:** Nested Constr or variant payload field inject using
   Data_project; BE-009 accept+reject on residual using injected field.
2. **PASC-3 DONE:** Residual or host path that **uses** SC Data blob (not ignore):
   e.g. inject fields from `to_script_context_data` via Data_project into lets
   then residual; test with `evaluate_validator_with_data` **and** flat inject.
3. **PASC-4 DONE:** Residual list fold using BE-009 HeadList/NullList/MkCons
   if CPS can emit list constants; else document unblock + ship best fold.
4. **PASC-5 DONE:** cost_report + blueprint stubs always emitted on compile
   artifacts API + CLI flags tested; six purposes already present.
5. **PASC-6 DONE:** AUDIT-FREEZE final + corpus ≥50 already — add freeze
   acceptance test reading freeze file exists + version string.

Claim each DONE only with tests. No full multi-language goal complete flag.
