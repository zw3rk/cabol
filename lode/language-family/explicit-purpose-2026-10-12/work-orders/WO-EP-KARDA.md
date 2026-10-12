# WORK ORDER — EP-KARDA (explicit script purpose)

Decision: `../DECISION.md` (binding; read it first, including "Rules for
every lane"). Worktree `/Users/angerman/Projects/zw3rk/cabol-ep-karda`,
branch `family/ep-karda`.

## Mission

On the locked surface the combinator names the purpose. Add the two
combinators that name none and any, and remove the spending default from the
older surface.

1. **No purpose (R1).** `PlutusV3.validator[f]`, where `f` is a lambda with
   no parameters:

   ```
   alwaysAccept:{[] 1b};
   compiledValidator:PlutusV3.validator[alwaysAccept];
   ```

   The body has no `tx`, no datum and no context. The compiled script ignores
   its argument and has no purpose gate.
2. **Any purpose (R2).** `PlutusV3.anyValidator[f]`, where `f` takes the raw
   context:

   ```
   timeLock:{[ctx]
     require["too early";ctx[`tx;`validity;`from]>=1790000000];
     1b
    };
   compiledValidator:PlutusV3.anyValidator[timeLock];
   ```

   The body reads the transaction through ``ctx`tx`` and the redeemer
   through ``ctx`redeemer``. ``ctx`script`` is unnarrowed; a purpose-specific
   read on it is a located error. The compiled script decodes the context and
   has no purpose gate. Neither combinator takes a datum type.
3. **Named purpose.** Unchanged: `spendingValidator`, `rewardingValidator`,
   `mintingValidator`, and what wave 2 adds. One combinator per file stays
   the rule (`KARD-E2831`).
4. **Older surface: no default.** A program without a `purpose:` header is
   assumed to be spending today (see `src/karda/array_core.ml:2511`; verify
   the public routes). Apply inference instead: a narrowing such as
   ``Spending $ ctx`script``, a datum read, or a `script_info` read states
   the purpose; a body that reads only the transaction or redeemer runs in
   any role; a body that reads nothing has no context. A `purpose:` header,
   where written, must agree.

## To confirm before item 4 lands

The user approved the any-role consequence for PasCard. For Karda it affects
about 10 older-surface files outside the corpus (family ports and samples).
The decision record lists this as "to confirm". Build items 1 to 3 first.

## Notes

- Role branching under R2 does not exist on the locked surface. Do not build
  it. Propose a form in the report; the older surface's
  ``Spending $ ctx`script`` is the nearest existing construct.
- The lambda's parameter list shows the shape: `{[] …}` none, `{[ctx] …}`
  raw, `{[tx;datum] …}` spending.

## Where the code is

- Combinators: `src/karda/locked_surface.ml:449-451` and `:994-996`.
- Diagnostic codes for the locked route: `src/karda/locked_surface.ml:136-149`.
- Route order: `src/karda/surface.ml:3023-3067`.

## Tests

- `validator`: compiles; accepts under all six purposes; a lambda with
  parameters is refused.
- `anyValidator`: compiles; accepts under all six purposes when the
  condition holds; an unnarrowed purpose-specific read is refused.
- Named combinators: the existing wrong-purpose rejections still hold.
- Older surface, after confirmation: one case per inference source.

## Write list

`src/karda/`, `test/karda/`, `../lanes/EP-KARDA-REPORT.md`.

## Done when

The two new combinators behave as above, the older-surface default is gone
or reported as awaiting confirmation, and the report holds the exact file
lists, the proposal for role branching, and the register amendment.
