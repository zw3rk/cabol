# REQUEST CHANGES

Reviewed exact range:

- Base: `5c83d2d5b06c2d2a71729e46dda948f44e22d559`
- Head: `475f86aacd908fad40bb8219e77763deee401101`
- Four commits, clean tree, no trailers, no frontend changes, and `git diff --check` passes.
- The originally supplied expanded head SHA was invalid; this was a handoff defect, not a code defect.

Finding:

- [P1] Preserve the installed `cabol.lsp` CMI — [diagnostics.ml](/Users/angerman/Projects/zw3rk/cabol-ox-d03-type-errors-r1/src/lsp/diagnostics.ml:130) renames `diagnostic_of_type_warning` to `diagnostic_of_type_error`. `cabol.lsp` is an installed public library ([dune](/Users/angerman/Projects/zw3rk/cabol-ox-d03-type-errors-r1/src/lsp/dune:3)), and `Diagnostics` has no `.mli`, so the old helper is public. The candidate `Diagnostics.cmi` differs from base. Real base-compiled bytecode and native consumers both fail to link against the candidate with:

  `make inconsistent assumptions over interface "Cabol_lsp__Diagnostics"`

Smallest repair:

- Restore the exact exported name `diagnostic_of_type_warning`.
- Keep its new `DiagnosticSeverity.Error` behavior.
- Use that restored name inside `analyze_document`.
- Do not add a second exported alias; that would still change the CMI digest.
- Add an installed-package regression that compiles base-era bytecode/native consumers referencing this helper, then links and runs them against the candidate `cabol.lsp`.

Other evidence is green:

- Test-first commit is genuinely RED: unsafe compile returned success, CPS accepted unsafe input, and LSP checks failed.
- Final OX-D03 suite: 6/6 aggregate tests pass, covering all seven exact negatives, seven positives, CPS, compile/run/blueprint/batch, and LSP.
- `Type_checker.cmi` and `Transform.cmi` are byte-identical to base.
- Installed `cabol.cps` META correctly requires `cabol.validation`.
- `make test-common-findlib-link` passes bytecode/native clients and its broken-META negative control.
- `make test-lsp` passes.
- `make compile-examples`: 93 passed, 0 failed.
- Compatibility diagnostics remain warnings and the warning-only source remains CPS-transformable in the focused suite.

Blueprint and portfolio gates were not rerun after the confirmed public-API blocker, per coordinator direction.
