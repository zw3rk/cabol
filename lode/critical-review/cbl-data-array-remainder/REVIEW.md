# Review round 1 — family/cbl-data-array-remainder-20261025 at 0129be037

Reviewer: gpt-6.1-sol (independent, codex CLI), 2026-10-25. Prompt: controller scratch codex/eq/data-array2-r1-prompt.txt. Verbatim final message below.

**REVISE**

**BLOCKING — [src/cps/transform_perf.ml:115](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_perf.ml:115): G1 breaks previously working unindexed references.**

The initializer changes subordinate `X` from an integer to `List Data`, while unindexed consumers still expect a native integer. Concrete failing input:

```cobol
01 G OCCURS 3 TIMES.
   05 X PIC 9(4) VALUE 7.
...
IF X IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF.
```

Both versions compile successfully. With `-O1` and the fixed pluc:

| Probe | Base | HEAD |
|---|---|---|
| Unindexed `X` | Exit 0, unit | Exit 6, `Expected integer constant` |
| `X OF G` | Exit 0, unit | Same fault |
| 88-level condition under `X` | Exit 0, unit | Same fault |
| `MOVE CORRESPONDING G TO H` | Exit 0, unit | Same fault |

PIC X unindexed access likewise regresses to `Expected bytestring constant`. These violate the explicit no-break rule, regardless of standard COBOL’s subscript requirements.

Full reproducer: [g1-unindexed.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r1/g1-unindexed.cabol). Evidence command:

```sh
R=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r1
direnv exec /Users/angerman/Projects/zw3rk/cabol-data-array2 \
  env TMPDIR="$R" python3 "$R/probe.py"
```

G1 needs to preserve these existing consumers and add regression coverage.

Other checks:

- New suite: **10/10 passed**, despite this regression.
- Indexed G1 defaults, SEARCH/SEARCH ALL, and VARYING probes repair base faults.
- G2/G3 PIC X/A and G4 scalar/qualified LINKAGE-tag repairs verified. Integer, signed COMP-5, missing-PIC, and scalar identity probes match base bytes.
- All three documented MOVE remainders still fail closed.
- All six requested array-heavy samples are byte-identical at `-O1`; CU-229 differs. Full default-level survey was not independently rerun.
- “Identity” tests assert unwrap counts, not base-output hashes.

Repository unchanged; no rebuild or Lean execution.