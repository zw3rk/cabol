# Family gate scheduling independent review

**APPROVE**

Exact reviewed range: `d0b28e7a1657262eeff50a75a95c93054d558221..22347b9de2b05bf3d9d4b20fe27eb607d3552403`.

The latter commit has the former as its immediate parent. HEAD matched the reviewed commit, and `git diff 22347b9de -- Makefile` was empty. No root `CONTEXT.md` exists.

## Findings

No blocking findings. The complete diff changes only four Makefile recipe lines: each lane's test alias invocation becomes `OUNIT_RUNNER=sequential dune build -j 1 @test/<lane>/runtest --force`. PasCard already had `-j 1`; the other three gain it. Alias paths and `--force` remain unchanged. AdaBasic and CardaLog retain their existing example steps.

This fits the explicit supervisor authorization to serialize heavyweight gates and use small Dune job counts following the measured host load. There are no source, test, assertion, timeout, cleanup, fixture, or intentional concurrency edits. OUnit runner scheduling changes are the authorized change; this review does not assert that runtime timing is identical.

The command shape matches existing local practice: the previous PasCard recipe already used `dune build -j 1`; Dune test actions already set `OUNIT_RUNNER` to `sequential`, including `test/pascard/dune:42`, `test/adabasic/dune:41`, `test/karda/dune:48`, and `test/cardalog/dune:131`.

## Verification and proof limits

- Inspected the full exact-range diff and commit metadata; only Makefile changed, with four insertions and four deletions.
- `git diff --check d0b28e7a1 22347b9de`: exit 0.
- Each individual dry-run below exited 0 and emitted the expected modified invocation.
- No builds or tests were executed, as instructed. These checks establish patch scope and recipe expansion, not runtime passing gates or actual resource consumption.
- The environment assignment and `-j 1` apply to the four modified test commands. Unchanged recursive example compilation commands retain their prior options; this commit does not globally cap every Dune invocation or serialize separately launched Make processes. Controller scheduling remains necessary.
- Existing untracked `_build_final/`, `_build_iso/`, `_build_iso2/`, and `_build_iso3/` directories were left untouched.

## Dry-run evidence

### `make -n test-pascard` — exit 0

```text
echo "Running PasCard smoke tests (test/pascard)..."
OUNIT_RUNNER=sequential dune build -j 1 @test/pascard/runtest --force
```

### `make -n test-adabasic` — exit 0

```text
echo "Running AdaBasic smoke tests (test/adabasic)..."
OUNIT_RUNNER=sequential dune build -j 1 @test/adabasic/runtest --force
make --no-print-directory examples-adabasic
echo "Compiling examples/adabasic/..."
for f in examples/adabasic/*.abas; do \
	base=$(basename "$f"); \
	echo "  $f → /tmp/adabasic_ex_${base}.uplc"; \
	dune exec -- adabasic compile "$f" -o "/tmp/adabasic_ex_${base}.uplc" || exit 1; \
done
echo OK
```

### `make -n test-karda` — exit 0

```text
echo "Running Karda smoke tests (test/karda)..."
OUNIT_RUNNER=sequential dune build -j 1 @test/karda/runtest --force
```

### `make -n test-cardalog` — exit 0

```text
echo "Running CardaLog smoke tests (test/cardalog)..."
OUNIT_RUNNER=sequential dune build -j 1 @test/cardalog/runtest --force
make --no-print-directory examples-cardalog
dune build src/cardalog/cardalog_main.exe
echo "Built: _build/default/src/cardalog/cardalog_main.exe"
echo "Run:   dune exec -- cardalog …   |   after 'make install': cardalog …"
echo "Compiling examples/cardalog/..."
for f in examples/cardalog/*.clog; do \
	base=$(basename "$f"); \
	echo "  $f → /tmp/cardalog_ex_${base}.uplc"; \
	dune exec -- cardalog compile "$f" -o "/tmp/cardalog_ex_${base}.uplc" || exit 1; \
done
echo OK
```
