Implemented M-V5A attempt 2 in exactly:

- [sample_parity_schema.py](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv5a-20260812/scripts/test/family/sample_parity_schema.py)
- [test_sample_parity_schema.py](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv5a-20260812/test/family/test_sample_parity_schema.py)

Verification:

- Aggregate: exit 0
- `--list-cases`: exit 0
- All 40 individual cases: exit 0
- `py_compile`: exit 0
- `git diff --check`: exit 0
- `__pycache__`: removed

Cases: all 40 listed cases passed, including closed identities, live source bytes, route prefix/role checks, natural output rules, closed provenance, FC multi-sample equality, and digest mutation coverage.

Profiles use exact prefixes `dune exec -- <language>`:

- AdaBasic: compile executable; check diagnostic executable; eval runtime executable; native evidence diagnostic planned.
- PasCard: compile executable; check diagnostic executable; eval runtime executable; native evidence diagnostic planned.
- CardaLog: native compile executable; native check diagnostic executable; native eval runtime executable; native evidence diagnostic planned.
- Karda: compile executable; eval runtime executable. No invented Karda evidence profile.

Compile outputs require a distinct `.uplc` artifact. Maps require either derived `{artifact}.map` or the route’s explicit `{artifact_map}` placeholder. Unavailable required outputs are rejected.

Remaining frontier: manager-run accepted-v2 gates and Sol review. No v2 acceptance is claimed. No commit or push was made.
