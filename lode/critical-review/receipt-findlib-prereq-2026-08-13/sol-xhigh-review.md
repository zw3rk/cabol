FAIL — do not integrate `e131904b` yet.

The product dependency change itself is correct and sufficient for the identified linker defect:

- `digestif` is the interface-only umbrella.
- `digestif.ocaml` supplies `digestif_ocaml.cma` and `digestif_ocaml.cmxa`.
- Generated `cabol.common` metadata correctly becomes `requires = "digestif.ocaml"`.
- No public package name or module surface changed.
- Keeping the opam dependency named `digestif` is correct; that is the distribution package name.

Acceptance blockers:

1. The required commands are not reproducible in the reviewed lane. Its ignored, manager-provided `dune-project` is absent.

   - `timeout 1200 nix develop -c make test-common-findlib-link` → exit 2, “I cannot find the root of the current workspace/project.”
   - `timeout 1200 nix develop -c make test-backend` → exit 2 for the same reason.

   This contradicts the handoff’s unqualified claim that both commands exited 0. Restore the exact ignored project file and preserve the rerun evidence before acceptance. This is an environment/evidence defect, not evidence against `digestif.ocaml`.

2. The regression test has an ambient-package false-green seam at lines 7 and 25–28. It appends inherited `OCAMLPATH`, then accepts whatever `ocamlfind query cabol.common` returns. It never proves `common_path` and `META` are inside the fresh `$prefix`. If installation stops publishing `cabol.common` while an ambient corrected package exists, the test can pass against that package. Assert the normalized query path is the expected descendant of `$prefix/lib` before parsing metadata or compiling consumers.

3. The requested TDD evidence was not preserved. The only Luna artifact is a 505-byte summary. It contains no complete red command output, timestamp, exit, or corresponding green logs. The work order explicitly required complete outputs and red evidence from the shipped install surface. The combined test-and-fix commit does not independently prove red-before-green.

Independent scoped verification with the canonical manager-provided `dune-project` copied into a fresh archive checkout succeeded:

- `make test-common-findlib-link` → exit 0.
- Installed META: `requires = "digestif.ocaml"`.
- Plain bytecode and native consumers named only `-package cabol.common -linkpkg`.
- Both produced `d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73`.
- `make test-backend` → exit 0.
- Temporary installation state was removed.
- The duplicate `digestif.cmi` warning is harmless here; parent and implementation CMIs have identical SHA-256.

Other gates pass:

- Exact three-path ACL.
- Correct ancestry and one focused commit.
- `bash -n` passes.
- `git diff --check` passes.
- No prohibited attribution trailer.
- Only the supplied work order remains untracked.

Scoped claim: the `digestif.ocaml` fix is technically sound, but the candidate lane remains Deferred until the provenance assertion, reproducible environment, and auditable red/green evidence are repaired.
