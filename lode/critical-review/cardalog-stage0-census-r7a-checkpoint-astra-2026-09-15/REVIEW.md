**ADJUST. Keep R7a at the foundation stage.**

The raw inventory is real: I independently verified all **171 scope rows** and the exact **36,198 application spans across 124 OCaml hosts**. The foundation correctly avoids program, outcome, and product claims.

The remaining blockers are architectural:

- **Lexical resolution still uses global traversal lists.** Latest-source probes show local bindings leaking past scope exit, case binders leaking into other branches, and nonrecursive RHS references resolving to the new declaration. A local `module M = String` still resolves through outer `M = List`. Invented dotted APIs are marked resolved. Replace this with explicit scope environments, declaration identities, and correct entry/exit rules. See [ast_inventory.ml](/tmp/cardalog-stage0-r7-rework.ZwoxJL/ast_inventory.ml:70).
- **Dune ownership is disconnected from resolution.** It parses stanzas but associates modules globally by lowercase basename. Wrapped/private boundaries, interface declarations, and directory ownership do not establish callee identities. Key ownership by Dune directory/unit and connect it to the resolver. See [dune_ownership.py](/tmp/cardalog-stage0-r7-rework.ZwoxJL/dune_ownership.py:50).
- **The form inventory is incomplete.** It records only function, match, let, and try forms. Add the required module/open/include, pattern, guard, let-operator, optional-parameter, and interface-declaration forms with spans. Continue inventorying partial applications and callback bodies as static syntax; defer invocation claims to R7b.
- **The checker is not independent.** It trusts supplied inventory and ownership files. With consistent hashes/views, it accepted application deletion, an invented resolved callee, and an invented Dune owner—all exit **0**. It must independently reconstruct AST coverage and check scope/ownership facts against source. See [validate_foundation.py](/tmp/cardalog-stage0-r7-rework.ZwoxJL/validate_foundation.py:38).
- **Tests need declaration-level assertions.** The latest supplied synthetic test passes despite these defects. Add paired tests asserting the exact declaration selected before/inside/after scope, across match branches, local modules, simultaneous nonrecursive bindings, partial applications, and callbacks.

Smallest next sequence: **scope environments → Dune/interface resolution → independent checker → paired regression gates**. Do not begin source-value or outcome analysis yet.

Evidence: [checkpoint directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cardalog-r7a-checkpoint.gnq_kbhi), especially `physical-probe.json`, `latest-lexical-probes.json`, and `checker-probes.json`.

Probes used scratch builds with a 60-second compilation bound, 10-second source invocations, and 60-second checker bounds. The package changed during review; I reran lexical probes against AST SHA-256 `11003eca7fc1eb064dac68c82f2dc49cbf3c88743ed3c2d2a8447ade33361afc`. This is a checkpoint, not acceptance. No package/repository edits or writer contact.
