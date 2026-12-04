**ACCEPT — HEAD `5a5cb013e`. No blocking compiler-correctness defect found.**

**NONBLOCKING — partial-window preservation needs a regression cell.** At [reg_CBL37_unknown_is_main.ml:665](/Users/angerman/Projects/zw3rk/cabol-strdigits/test/reg_CBL37_unknown_is_main.ml:665), whole windows avoid a harmless alpha-renaming difference. A concrete input is `BASE PIC X(5) VALUE "ABCDE"`, a group-REDEFINES leaf `N PIC X(2)`, signed homonyms before and after, then `STRING N DELIMITED BY SIZE INTO OUT`.

HEAD’s hook is **Unknown**. HEAD and MAIN both fault identically; their printed terms differ, but **de Bruijn terms and flat bytes are identical**, at both optimization settings. Add dedicated canonical-term coverage for partial windows while retaining existing byte-exact checks.

Verified results:

- **R10 blockers fixed.** `narrow.py` confirms alias-vs-alias, `group-leaf.cabol`, and MAP K return `"ABC"` plus padding on HEAD and MAIN; R14L refuses CBL-69. Fresh probes confirm reversed declaration order and MAP V (`"V"` plus padding). SEARCH and SELECT preserve MAIN’s terms and outcomes. PERFORM VARYING’s signed-item refusal remains decided CBL-69.
- **New layouts:** two groups redefining one base, duplicate leaves within one group, direct-entry priority, own-REDEFINES leaves inside groups, qualified reads, and alias holdings produced no unexplained outcome difference or changed successful MAIN value.
- **K1 provenance is sound.** [redefines_utils.ml:190](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/redefines_utils.ml:190) carries picture, offset, and length together. First-wins selection and direct-entry priority select that complete record. The only `redef_pic` reader is the lane-37 synthetic descriptor. All **34 raw-read comparisons** were text-identical across HEAD/R15L/MAIN.
- **Partial-window change is alpha-renaming only.** Selected own/group windows confirm R13=MAIN and R13L=R14L=R15L=HEAD printed text. Canonical terms and flat bytes agree across all. A successful conditional probe also has equal measured costs: **23,197,430 CPU / 89,712 memory** at O1; **5,328,824 / 26,085** at default.
- **Invariant and mutation:** HEAD passes **263 tests**. My scratch mutation makes `lowered_desc_of_decl` judge `base_pic` while leaving the classifier unchanged: **3 failures, zero errors**. This demonstrates regression protection, not a general proof. The classifier still independently dispatches through shared helpers rather than literally calling `lowered_desc_of_decl`.
- **Suites:** length **95**, parity **3**, API **59**, binder **18**, lane-29 matrix **3,244**, table-field **70** pass; lane 29 uses R13 with **zero skips**.
- **Preservation sample:** `sample9.py` reports **40 identical UPLC outputs, eight identical refusals, zero differences**. I did not repeat the full 793-program survey.

Probe commands used, with `W` the supplied worktree and `P` the R11 scratch directory:

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/narrow.py"
direnv exec "$W" env TMPDIR="$P" python3 "$P/review11.py"
direnv exec "$W" env TMPDIR="$P" python3 "$P/extra11.py"
direnv exec "$W" env TMPDIR="$P" python3 "$P/mutation11.py"
direnv exec "$W" env TMPDIR="$P" python3 "$P/run_suites.py"
```

Explicit HEAD build succeeded; MD5 matches HEADL. Restored parity/matrix diff, protected diff, `git diff -- src`, and repository status are empty. Scratch mutation restored exactly. No Lean or prohibited suites ran.