**REJECT — bounded denominator/compiler-libs foundation.** The counts and parse result are correct, but the generation boundary, checking, and gate results are not reliable.

1. **P1 — Shared discovery is not controlled by the frozen source pin.** [inventory.py:18](/tmp/cabol-baseline-r4-denominator-foundation-e3136e/inventory.py:18) calls `expected_document(ROOT)`. The frozen checker’s `_census_commit` and `_reviewed_base` read checkout `preflight.json` (checker lines 1634–1653). An intercepted-read probe supplied `wrong-revision-from-checkout`; that value reached `_tracked_files_at`. No actual checkout preflight was read during this probe. The imported discovery also bulk-reads the `lode` tree before excluding archives and self paths. Use explicit pinned discovery and filter forbidden paths before reading blobs.

2. **P1 — Blocked Make gates report success.** [Makefile:10](/tmp/cabol-baseline-r4-denominator-foundation-e3136e/Makefile:10): `replay-builders`, `replay-copy`, `mutations`, `dry-integration`, `determinism`, `no-oracle`, and `generate` each printed `BLOCKED` and exited **0**. `freeze` correctly exited **2**. `check` ignores `CANDIDATE` and aliases the denominator tests. `build` checks only the preserved failed `census.py`. Incomplete gates must fail; foundation checks need names that state their limited scope.

3. **P1 — The denominator tests accept false evidence.** [test_denominators.py:3](/tmp/cabol-baseline-r4-denominator-foundation-e3136e/test_denominators.py:3) reads mutable `/tmp/cabol-baseline-r4-work/inventory.json`, not the frozen snapshot. In-memory substitution demonstrated acceptance of:
   - an invented owned path;
   - a false source commit;
   - a false checker commit and SHA-256;
   - an invented archive path and false union count.

   Every case printed `denominator and adversarial mutation checks: PASS`. Line 13 compares the hash of one zero byte against a field; it does not exercise rejection of a mutated checker. Path digests are asserted as supplied strings, never recomputed from the supplied paths.

4. **P1 — The claimed scoped analyzer foundation gives incorrect binding results.** [analyzer.py:10](/tmp/cabol-baseline-r4-denominator-foundation-e3136e/analyzer.py:10) splits strings rather than consuming compiler-libs ASTs. Probes showed:
   - `let x = x in x` → no unresolved identifiers, although the nonrecursive initializer’s `x` is unbound;
   - `let f x = x` → both occurrences of the bound parameter reported unresolved;
   - `let x = 1 in (let y = 2 in y) + y` → escaping `y` accepted.

   The separate parser smoke check is valid, but it does not validate this resolver.

5. **P2 — Frozen evidence is incomplete even as a denominator foundation.** [inventory.py:23](/tmp/cabol-baseline-r4-denominator-foundation-e3136e/inventory.py:23) retains no complete Git path index, only its count and digest. Shared artifact/consumer counts are absent. All 526 open obligations reuse one ID and omit `row_id`, `host_id`, `occurrence_ids`, `blocking_fields`, and `reason_code`. The script also hard-codes its repository, pin, and writable output directory, ignoring the work order’s command parameters.

Verified evidence:

- Snapshot `SHA256SUMS` hash: `4b73ce71dc4d31789de3a5f55bb0ce4dfb9961b265d1d0db7cadfc1a88e3cd9f`. All seven file hashes matched before and after review.
- Frozen checker at `4165d737020635cc9ba6d8843b897ef8ef87382a` hashes to `5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d`.
- Independent `git ls-tree -rz PIN` plus bounded `git cat-file --batch`, applying only frozen membership/ownership functions after exclusions, reproduced:
  - **4,896** tracked paths; **3,096** outside `lode`;
  - **512** `.cabol`, **14** `.cpy`, **736** `.ml`, **248** `.mli`;
  - **740 = 526 + 214** owned paths; digest `7b41939532d3dd14aab36e14646b267066f2c663b79ea7493d09837baa7b4551`;
  - **714 = 545 artifacts + 169 consumers** shared paths; digest `fc801183935f580860ad3a5cab7871f8b1cceae641ead7aa3c15e4fa6997920d`;
  - **1,454** union paths; **102 = 92 + 10** archive paths.
- All independently reconstructed owned, shared, and archive lists exactly matched the snapshot.

Commands and outcomes:

```text
python3 /tmp/cabol-baseline-r4-denominator-foundation-e3136e/verify.py
```

Executed with `subprocess.run(..., timeout=120)`: **exit 0**, `{"ocaml_paths":984,"parsed":984,"compiler":"5.3.0"}`.

```text
make --no-print-directory -C SNAPSHOT -n build
```

**Exit 0**; recipe is only `python3 -m py_compile census.py`.

Each blocked target listed above was executed separately as `make --no-print-directory -C SNAPSHOT TARGET`, bounded at 10 seconds; outcomes are recorded in finding 2.

No repository or snapshot edits, protected-ledger reads, heavyweight builds, or candidate publication occurred. `census.py` remains preserved negative evidence, not an accepted candidate.
