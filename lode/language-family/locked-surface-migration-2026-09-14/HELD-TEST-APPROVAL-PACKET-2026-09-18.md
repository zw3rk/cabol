# Held-test approval packet — 2026-09-18

This packet proposes eight bounded test repairs. Most repair stale fixture
metadata, schema fields, mocks or command selectors. H-KARDA-01 and the
`echo %{test}` part of H-CARDALOG-03 correct semantic expectations shown wrong
by the cited evidence. No production validation is weakened. Approval of a
test correction does not accept a frontend candidate, waive a red-contract
review, or authorize heavyweight qualification, integration or push.

The changes remain unapplied. They can be approved as one bundle or by ID.

## H-CABOL-01 — exact physical extent after fixture content replacement

File: `scripts/test/family/test_locked_surface_occurrence_schema.py`

```diff
         host_bytes = b'let a = compile ""\nlet b = compile ""\n'
         auth["hosts"][0].update(content(host_bytes))
+        auth["hosts"][0]["span"] = {"byte_start": 0, "byte_end": len(host_bytes)}
         auth["sources"].extend([
```

Reason: `update(content(host_bytes))` changes the host from 10 to 38 bytes but
leaves the physical extent at `[0,10]`. The schema correctly requires the exact
host boundary. Changing only the extent to `[0,38]` makes both the real schema
and reconciliation paths accept while retaining the two distinct empty source
identities and nonempty expression/argument spans.

Evidence: `cabol-shared-schema-r19-astra-2026-09-17/REVIEW.md` and
`/tmp/cabol-shared-schema-r19-review-20260917`.

## H-CARDALOG-01 — current authority-wrapped verifier command

File: `r7a6_red_tests.py`

```diff
-    assert len(lines) == 1 and lines[0].startswith("timeout 120 python3 validate_foundation.py --repo "), lines
+    assert len(lines) == 1 and lines[0].startswith("timeout 120 env CARDALOG_CANDIDATE_REPO="), lines
+    assert " python3 validate_foundation.py --repo " in lines[0], lines
+    assert " --candidate-repo " in lines[0], lines
```

Reason: the production recipe now binds candidate authority through `env` and
passes `--candidate-repo`. The test still requires one verifier invocation and
does not weaken the 120-second bound.

## H-CARDALOG-02 — illegal rule field and legal nonowner control

File: `r7a9_red_tests.py`

```diff
-    false_kind = parse_stanza(b"(rule (modules unrelated))", 0, len(b"(rule (modules unrelated))"))
+    invalid = b"(rule (modules unrelated))"
+    try:
+        parse_stanza(invalid, 0, len(invalid))
+    except ValueError:
+        pass
+    else:
+        raise AssertionError("illegal rule modules field was accepted")
+    valid = b"(rule (alias runtest) (action (echo okay)))"
+    false_kind = parse_stanza(valid, 0, len(valid))
```

Reason: `(modules ...)` is not legal in a Dune `rule` stanza. The old fixture
cannot be a positive nonowner. The correction retains it as an explicit
negative and uses a legal rule as the nonowner positive.

## H-CARDALOG-03 — exact R7a14 spans, legal template, support closure and authority

File: `r7a14_red_tests.py`

Apply the exact reviewed proposal recorded in section 6 of the R7a22 review,
SHA-256 `8cbf109e396d8b7f97ca71a723134133e671ff60c2198c9ef5d4e659deac641e`:

- add `source_span: [57,73]` and `coordinate_system: utf8-byte-offsets` to the
  first retained item;
- add `source_span: [79,86]` and the same coordinate system to the second;
- move `(test (name smoke) (action (echo %{test})))` out of the generic cases
  into a dedicated `test_echo_test_template_is_bound` assertion that checks the
  template path and `smoke` executable binding;
- remove illegal `(deps hidden.ml)` from the library fixture;
- call `reconstruct_dune_certificate(root / "source", scope, repo)` with
  `repo = "/Users/angerman/Projects/zw3rk/cabol"` on both sides;
- retain the exact support closure entries `dune`, `src/dune`, and `test/dune`.

Reason: the retained offsets are already the correct ASCII byte offsets. The
items lack exact-byte `source_span` and `coordinate_system` metadata. The test
also mixes illegal Dune, missing support files and a reconstruction call that
omits the required authenticated Git authority argument. The proposal preserves
the intended exact-byte, template-binding, closure and authority assertions.
Its pinned positive still uses checker reconstruction on both sides; it is a
test repair, not independent producer acceptance. Accepting `echo %{test}`
with its exact executable binding is a semantic oracle correction.

## H-CARDALOG-04 — current Popen ownership and Make authority tests

File: `test_harness_budgets.py`

Apply exactly the reviewed proposal recorded in section 6 of the R7a22 review,
SHA-256 `8cbf109e396d8b7f97ca71a723134133e671ff60c2198c9ef5d4e659deac641e`,
which:

- replaces the obsolete `subprocess.run` mocks with `Popen` objects exposing
  `pid`, `poll`, and `wait`;
- uses timeout process result `-signal.SIGKILL` and nonzero result `7`;
- mocks `_owned_pids` and `_terminate_owned` and asserts cleanup and `wait` each
  occur once;
- replaces the stale Make text with the exact current 420-second command that
  binds `CARDALOG_AUTH_REPO`, `CARDALOG_CANDIDATE_REPO`, and
  `CARDALOG_CANDIDATE_COMMIT` before `python3 test_foundation.py`.

Reason: production moved from `subprocess.run` to owned `Popen` cleanup. The
proposal preserves the 120/300/60 phase budgets and the 420-second Make budget.
The mock PID is not signalled.

## H-CARDALOG-05 — one env stanza with two profiles

File: `r7a22_red_tests.py`

```diff
-    data = b"(include_subdirs unqualified)\n(env (dev (flags)))\n(env (release (flags ())))\n"
+    data = b"(include_subdirs unqualified)\n(env (dev (flags)) (release (flags ())))\n"
```

Also add a separate negative that retains the original repeated-env bytes,
calls `_audit(module, "src/dune", data)` separately for `support_manifest` and
`dune_checker`, and requires exactly
`ValueError("Dune env stanza appears more than once")` on both paths.
Acceptance or a different exception fails the negative.

Reason: Dune permits one `env` stanza containing multiple profiles. The old
positive contains two `env` stanzas and correctly refuses. The repaired positive
preserves both empty-flag forms and the ordered effects.

Evidence for H-CARDALOG-01 through H-CARDALOG-05:
`cardalog-stage0-r7a22-astra-2026-09-18/REVIEW.md`,
`cardalog-stage0-r7a23-astra-2026-09-18/REVIEW.md`, and their retained reviewer
evidence. For H-CARDALOG-01 through H-CARDALOG-04, current files pass 11/20
reviewed held functions and the reviewed in-memory proposals pass 21/21.
H-CARDALOG-05 is separate: three of four current functions pass and all four
pass with its reviewed positive-fixture repair. Its new repeated-env negative
has not run. Across the recorded existing functions, current files pass 14/24
and reviewed repairs pass 25/25. Applying the distinct negative creates a 26th
function that must be measured. This does not resolve the independent CardaLog
architecture rejections.

## H-KARDA-01 — instance-variable namespace expectation

File: `test_r14_red.py`

```diff
-                 if item["name"] == "f" and item["kind"] == "value")
+                 if item["name"] == "f" and item["kind"] == "instance-variable")
```

Reason: the fixture declares `val f`. OCaml Typedtree selects the instance
variable, and the executable prints `2`; selecting the outer value would print
`1`. The correction changes only the stale namespace expectation.

Evidence: `karda-stage0-r22-astra-2026-09-18/REVIEW.md` and retained
`r14-results.json` / `focused-results.json`.

## H-ADABASIC-01 — explicit literal binding-pattern selector

File: `fixtures/test_slice39.py`

```diff
-                       if node["node_kind"] == "binding-pattern-pattern"
+                       if node["node_kind"] == "binding-pattern-literal"
```

Reason: the frozen producer design emits the explicit literal kind. The stale
generic selector raises `StopIteration` before the discriminator and alias
mutations execute. Keep the string-discriminator filter, mutations, hashes and
both refusal assertions unchanged.

Evidence: `adabasic-stage0-r7-slice40-astra-2026-09-18/REVIEW.md`. Independent
controls confirm both intended refusals. Approval does not accept Slice44 or
any later graph implementation.

## Exact application snapshots

The short filenames above are relative to these immutable lane snapshots.
Apply a correction only if the original file still has the listed SHA-256.
Drift requires a new concrete comparison and review.

| Lane root | Commit |
| --- | --- |
| `/Users/angerman/Projects/zw3rk/cabol-shared-schema-r19-luna` | `51907d7782e74b1e1fc346c3d26fa30f7d70faea` |
| `/tmp/cabol-cardalog-stage0-r7a23-luna` | `7aa03f53621601c479ca132aef2f7b0546cb04fb` |
| `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna` | `a05c75238faa99aa93988b02af6aaad7060ebc14` |
| `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice40-luna` | `f9d950bbdbe36f479b4cdda5e94adcb0460820f7` |

| ID / lane-relative file | Original SHA-256 |
| --- | --- |
| H-CABOL-01 / `scripts/test/family/test_locked_surface_occurrence_schema.py` | `3c0420c8b17947e65e92523d1e9cfd92db1bf1783e444ed1f750bdbd94a62ea3` |
| H-CARDALOG-01 / `r7a6_red_tests.py` | `7e65e343623da1f03f39874b8702ffc863f5f4259d0bb5efce6900a24f2ae5dc` |
| H-CARDALOG-02 / `r7a9_red_tests.py` | `5fe390ab078812aeb95b6959e6c18e8722a6b29a6eab09d043aa80b17b977896` |
| H-CARDALOG-03 / `r7a14_red_tests.py` | `d45b4a3cbd4134eccbc222ac6fe8313283bfc61f34c1fef260fd2bd92bd92e9f` |
| H-CARDALOG-04 / `test_harness_budgets.py` | `4c815fb61c38b0fd9625a70eaa7ad5ac6d5b7ab5f33fc14df33f20447ff02ffc` |
| H-CARDALOG-05 / `r7a22_red_tests.py` | `ce9497c767311d948779c6d460d1f93b331c09e71c7d9066366bec8db5a94723` |
| H-KARDA-01 / `test_r14_red.py` | `af834ecde709637a1862d58451dca45b20ef435bd9e8824e9e56afe096c4a18e` |
| H-ADABASIC-01 / `fixtures/test_slice39.py` | `fb77e3be852404215351cf0038d38dc1fc5ad3240fc59befc2e391f78a51af11` |

The H-CARDALOG-03 and H-CARDALOG-04 approval applies only to the immutable
reviewed diff identified above. Do not reconstruct a broader patch from the
summary bullets.

## Decision record

Record approval as `approve all held corrections` or list individual IDs.
Application must use isolated worktrees, preserve an unchanged-test negative
where specified, run the named focused checks, and receive a separate review.
