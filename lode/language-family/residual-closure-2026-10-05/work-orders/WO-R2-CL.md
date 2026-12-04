# WORK ORDER — Lane CL: cardalog locked-module `compile` (CLOG-LOCKED-ROUTE)

RESIDUAL-CLOSURE 2026-10-05, stage R2. Worktree
`/Users/angerman/Projects/zw3rk/cabol-cl-res01`, branch `family/cl-res01`;
branch point = the R1-exit HEAD (controller record — fork AFTER the R1
merge drain). Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

The cardalog check route accepts the locked CLG-21 module surface (QR-wave
record), but `compile` still refuses locked modules (CLOG-LOCKED-ROUTE).
Close this lowering gate to a terminal state:

1. **Retire the route lock with a real design** — make `cardalog compile`
   lower the locked module surface (the CLG-21 register shape: the skeleton
   the check route already accepts) end-to-end to UPLC through the
   substrate, with the sourcemap (uplc.map) alongside per project law; or
2. **Record-with-design** — if the lock is structurally self-sealing
   (R10 lesson: L pins the path, T authenticates the frozen argv, S demands
   it), the lane does NOT patch T alone; it writes the design question +
   the joint L+T+S redesign proposal into its report and the register
   proposal, and the gate closes as recorded-with-design (terminal per the
   goal §0.2).

Never patch around the lock (accept-by-bypass, mode flags that widen the
route beyond the locked surface, or test-only paths are REJECT-grade).

## Method constraints

1. Root-cause first: where does `compile` refuse a module `check` accepts?
   Quote the refusing code path (file:line) in the report.
2. Coordination: read the R1 lane reports
   `lode/language-family/residual-closure-2026-10-05/lanes/L1-REPORT.md`
   and `lanes/L2A-REPORT.md` first — L1 pinned the strict-`<`/arithmetic
   locked-route refusals your compile route must keep refusing, and L2A
   landed the `count/2`+`sum/3` aggregates on the CHECK route (your lane
   owns their COMPILE behavior; its CLG-11 amendment row is the register
   state to build on).
3. If lowering ships: value-level tests — compile the locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog` and minimal modules
   of your own writing; assert lowered semantics on concrete inputs (not
   structural smoke); located diagnostics for each new refusal; goldens
   regenerated mechanically if the corpus has them.
4. The five locked fixtures keep bytes AND route behavior (check exit 0
   baseline; compile exit unchanged unless retirement is the design — then
   the fixture compiles and the exit flip is the sanctioned improvement,
   recorded in the report and mirrored in COMMON-LAWS at stage exit).
5. Sweep: cardalog rows hold-or-improve (`route_sweep.py --langs cardalog`).

## ACL

`src/cardalog/`, `test/cardalog/`, your report
`lode/language-family/residual-closure-2026-10-05/lanes/CL-REPORT.md`.
No corpus artifacts this stage (R1 owns them) unless the controller adds
rows to this WO by amendment.

## Definition of done

Report per COMMON-LAWS (summary, root-cause quote, semantics table for the
lowered forms or the design record, test evidence with real tails, fixture
pin check, sweep, uncertainties, REGISTER PROPOSAL). Dispositions file not
required (no corpus rows).
