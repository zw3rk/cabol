**REVISE — HEAD `a3c5b8787`. Two blocking lookup paths remain.**

**BLOCKING — `ws_alias_own_desc` can select a different alias from the lowering.** [transform_expr.ml:330](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:330) recursively chooses the first matching name/base pair:

```cobol
01 BASE PIC X(3) VALUE "ABC".
01 G.
   05 N REDEFINES BASE PIC S9(3).
01 N REDEFINES BASE PIC X(3).
01 OUT PIC X(24) VALUE "------------------------".
...
STRING N DELIMITED BY SIZE INTO OUT END-STRING.
GOBACK RETURNING OUT.
```

The lowering reads the top-level alphanumeric alias. The check selects nested `G.N`.

At **both `-O 1` and default**:

- HEAD and R13L: hook **Unknown**, compile rc **1**, **CBL-69**, claiming `PIC S9(3)`.
- MAIN: compile/evaluation rc **0**, returning **`"ABC"` plus 21 hyphens**.

The first-match fallback at [transform_expr.ml:349](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:349) reproduces this with a group-REDEFINES leaf and an earlier signed homonym (`group-leaf.cabol`).

**BLOCKING — a non-item MAP binder is judged using its WS homonym.** [transform_expr.ml:6095](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6095) feeds `find_data_desc` into lane 37’s own source check. [transform.ml:2884](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2884) then selects `SSigned` despite Unknown:

```cobol
01 K PIC S9(3) VALUE -5.
...
PERFORM VARYING K, V IN M
    STRING K DELIMITED BY SIZE INTO OUT END-STRING
END-PERFORM.
GOBACK RETURNING OUT.
```

With linkage `M MAP-OF BYTESTRING TO BYTESTRING`, containing `"ABC" → "V"`:

- HEAD/R13L: use-site hook **Unknown**, compile rc **1**, **CBL-69**.
- MAIN: compile/evaluation rc **0**, **`"ABC"` plus 21 hyphens**, at both levels.

These violate H1 and successful-MAIN preservation. They concern lane 37’s CBL-69 path, outside the recorded CBL-63..65 backlog. The author’s scan list therefore does not establish the claimed routing.

Reproduce both with `W` set to the supplied worktree and `P` to the [round-10 probe directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r10):

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/narrow.py"
```

The other requested checks succeeded:

- **R9 pair fixed:** `probe10.py aliases` confirms bare `N` and `N OF H` return MAIN’s bytes; R13L refuses. `N OF G` correctly refuses **CBL-69**. Crossed-picture probes cover source/delimiters, UNSTRING, length, comparison and COMPUTE; no successful MAIN value changed.
- **Invariant:** `run_suites.py` passes **192/192**; against R13L, **16 failures**, zero errors. The four shadow-cell moves faithfully reproduce MAIN. `RefuseBoth` strengthens message equality; `sh-tally-bare` compiles byte-identically—O1 returns `"AB"`, default faults identically.
- **Fresh mutation:** `fresh_mutation.py` substitutes bare resolution for qualified declaration lookup: **5 failures, zero errors**. Scratch source restored byte-for-byte.
- **Suites:** length **95**, parity **3**, API **59**, binder **18** pass. Lane 29 with R13: **3,244 + 70 pass, zero failures/skips**.
- **Preservation:** restored target/integer-slot helpers match MAIN’s executable text. `sample9.py`: **40 identical UPLC outputs, eight identical refusals, zero differences** across 24 programs × two levels. I did not repeat the full 793-program survey.

Explicit HEAD build succeeded; executable MD5 matches HEADL. Protected diff, `git diff -- src`, and repository status are empty. No Lean or prohibited suites ran.