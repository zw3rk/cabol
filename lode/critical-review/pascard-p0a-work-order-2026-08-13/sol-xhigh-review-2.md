VERDICT: FAIL

One blocker remains.

`WO-P0A-LOSSLESS-V1-ADMISSION.md:141-145` says the implicit `ctx` binding follows “current case-insensitive lookup rules.” Default-v1 identifiers are case-sensitive:

- `src/pascard/lexer.mll:97-100,146` lowercases keywords but preserves identifier spelling.
- `src/pascard/lower.ml:31-32,668` uses exact `String.equal`, including exact `"ctx"`.
- The audit confirms this at `pascard-sol-xhigh-review.md:279-291`.

This wording could make `CTX` resolve to `ctx`, or make `Count` and `count` share a binding ID, changing P0-B semantics.

Minimal correction: state that default-v1 identifier lookup is case-sensitive; only keywords are case-insensitive. Only a parameter spelled exactly `ctx` is context-typed. Other parameter spellings remain immutable with unknown type. Add a focused `ctx`/`CTX` and `seed`/`SEED` control.

All previous blockers are otherwise corrected: the normalized tree is sufficient for P0-B, forced RD and exact offsets are specified, smart construction is implementable within the ACL, semantic red and independent baselines are real, and the committed-diff/dirt/13–3 gates are adequate.

No files were changed. HEAD remains `ec8d181899ddd4e985bdad5f97d6038c64a6cff8`; tracked and staged state is clean.
