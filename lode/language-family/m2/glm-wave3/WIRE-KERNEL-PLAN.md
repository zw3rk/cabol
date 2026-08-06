# D13 — Wiring `cabol.kernel` into backend consumers (plan + sketch)

**Task:** MED — document and sketch how the shared M2 kernel
(`cabol.kernel`) reaches backend and frontend (FE) consumers, without a
full migration.

**Status of play at HEAD (2026-08-06):**

- `cabol.kernel` exists (`src/kernel/`, `public_name cabol.kernel`) but is a
  **leaf with zero consumers** outside its own directory.
  `grep -rn 'Kernel\.\|cabol_kernel\|Cabol_kernel' src/` (excluding
  `src/kernel/`) returns nothing. The midnight/lsp hits on the word
  `Rejection` are JSON field names (`rawArtifactRejectionPointCount`), not
  the kernel module.
- `Backend_input.purpose : string option` is **pass-through metadata only**.
  `src/backend/compile.ml` never reads `purpose`; `grep -n purpose
  src/backend/compile.ml` is empty. It surfaces in no diagnostic, no UPLC,
  no artifact today.
- The backend's FE-boundary error envelope is `Diagnostic.t`
  (`src/backend/diagnostic.mli`): free-form `code` + `message` + `severity`
  + `origin`. This is a **different thing** from `Kernel.Rejection.t`
  (category + stable code + message), which classifies *on-chain policy
  rejections*, not compile diagnostics.
- `Script_context.purpose` is a real six-variant ADT with
  `purpose_to_string`, but **no `purpose_of_string` inverse**.

This document answers the three D13 questions and gives minimal first-PR
steps. It changes **no code**.

---

## 1. Where `purpose : string option` should become `Script_context.purpose`

### Today

`Backend_input.t` carries `purpose : string option` with the comment
*"Script purpose tag as free-form metadata for now (kernel types later)"*
(`src/backend/backend_input.mli:41`). The FE-HOWTO tells new frontends to
pass e.g. `Some "spending"` (`FE-HOWTO-compile_from_cps.md` §1, §5).

### Target

Replace the string with the typed kernel purpose. The kernel already owns
the canonical type and the wire tags:

```
Kernel.Script_context.purpose =
  | Spending | Minting | Rewarding | Certifying | Voting | Proposing
val script_info_tag       : purpose -> int          (* 0..5, wire tag   *)
val purpose_of_script_info_tag : int -> purpose option
val purpose_to_string     : purpose -> string
```

So the field becomes:

```ocaml
(* src/backend/backend_input.mli — target shape *)
purpose : Script_context.purpose option
```

### Conversion site — where the migration actually bites

The string lives at two edges; only one needs a parser:

1. **FE → backend (typed already).** A frontend that lowers its own
   purpose declaration (CABOL `PROGRAM-ID … SPENDING`, or PasCard's
   equivalent) should construct the ADT directly and never round-trip
   through a string. This is the *primary* path and needs no string
   parser.

2. **Existing callers + CLI/test fixtures that hold a string.** CABOL's
   own driver, the CLI, and any test that builds `Backend_input.t` from a
   parsed/persisted string need an inverse. **This inverse does not exist
   yet** (`grep` of `script_context.{mli,ml}` shows `purpose_to_string`
   only, no `purpose_of_string`). It is a prerequisite for step 1 below.

   Proposed (trivial, add to `Script_context`):

   ```ocaml
   val purpose_of_string : string -> purpose option
   ```

   Lowercase, match `purpose_to_string`'s output; `None` on unknown (do
   *not* raise — callers surface a diagnostic).

### Why move it, not duplicate it

`Script_context` already re-exports the Conway-era `ScriptInfo` Constr
tags and all field indices from `Cabol_common.Plutus_v3` as the single
source of truth (`script_context.mli` docblock). Letting `Backend_input`
hold a raw string means the backend can disagree with the wire tags the
kernel owns. Typing the field makes that impossible: a frontend cannot
invent a seventh purpose, and the backend can recover the wire tag via
`script_info_tag` if it ever needs to emit/cross-check one.

### Recommendation

- **Field type:** `Script_context.purpose option` (not a bespoke backend
  copy of the ADT).
- **Prereq:** add `Script_context.purpose_of_string` for the legacy-string
  call sites; keep `purpose_to_string` for diagnostics.
- **Non-goal for the first PR:** actually decoding the runtime ScriptContext
  `Data` payload. `Script_context.t` is still a fixture stub
  (`make_stub`); purpose-typed accessors are stubs. Migration of the live
  CPS preamble decoder (`generate_v3_preamble` /
  `Transform_v3_helpers`) into the kernel is explicitly out of scope here
  — see `script_context.mli` "What is real vs stub".

---

## 2. Where `Rejection` should replace free-form errors at the FE boundary

### The two envelopes — do not conflate them

| | `Backend.Diagnostic.t` | `Kernel.Rejection.t` |
|---|---|---|
| **Classifies** | compile-time diagnostics (parser/resolver/typing/lowering/backend/artifact) | on-chain / policy rejection *outcomes* |
| **Shape** | `code` + `severity` + `message` + `loc` + `origin` + `language_id` | `category` + `code` + `message` |
| **Lives in** | `cabol.backend` | `cabol.kernel` |
| **Returned by** | `Compile.compile_from_cps` (`diagnostics` field) | *(nothing yet — unconsumed)* |
| **Example** | `BE-E010` TSelect-under-No_fields | `Auth`/`BOUND_EXCEEDED`, `Phase1`/`PURPOSE_MISMATCH` |

These are **not** the same thing. `Rejection` is not a compile error and
must not be shoved into the `Diagnostic.t` list returned by
`compile_from_cps`. The FE-HOWTO's "always report diagnostics" pattern
(§3) stays exactly as-is for `Diagnostic.t`.

### Where `Rejection` *does* belong

`Rejection` describes what a *finished, validated script* does when it
runs: the policy outcome. That belongs on the **artifact / outcome** side
of the boundary, not the compile-diagnostic side. Concretely:

- **Inside the kernel slices themselves (already true).** `Bounds.check_len`
  returns `(unit, Rejection.t) result`; `Spending.of_purpose` returns
  `(spending_view, Rejection.t) result`. These are the producers. As
  frontends start calling kernel slices to implement policy logic
  (KERN-008 bounds, KERN-002a spending view), their *runtime* failure
  paths naturally produce `Rejection.t`.

- **As an *optional* field on the compile outcome / artifacts**, for
  frontends that want a typed policy-failure summary distinct from
  compile diagnostics. Sketch (not for the first PR):

  ```ocaml
  type compile_outcome = {
    artifacts   : Backend_artifacts.t option;
    diagnostics : Diagnostic.t list;   (* unchanged: compile errors  *)
    rejections  : Kernel.Rejection.t list; (* NEW: policy outcomes    *)
  }
  ```

  `rejections` would be populated only when a frontend threaded kernel
  policy checks through compile; `[]` otherwise. This keeps `Diagnostic.t`
  and `Rejection.t` cleanly separated by *kind*, not by severity.

- **At the FE's own edge**, a frontend maps `Rejection.t` to whatever
  surface it wants (COBOL `BECAUSE` prose, an HTTP status, a test
  assertion). `Rejection.to_string` (`"Category:CODE: message"`) is the
  stable observational form (ADR-036).

### Recommendation

- **Do NOT replace `Diagnostic.t` with `Rejection.t`.** They classify
  different things. The FE boundary keeps returning `Diagnostic.t` for
  compile failures.
- **First PR:** leave `Rejection` where the slices already produce it
  (kernel-internal `result` returns). Do not yet add a `rejections` field
  to the outcome — that's a second PR once a frontend actually emits
  policy checks through compile.
- **Doc the distinction** in the FE-HOWTO (one paragraph) so frontend
  authors don't reach for `Rejection` when they mean a compile
  `Diagnostic`.

---

## 3. Should `cabol.backend` depend on `cabol.kernel`? — **Yes**

### Current state

`src/backend/dune`:
```
(libraries cabol.cps cabol.uplc cabol.common zarith)
```
No `cabol.kernel`. The backend cannot name `Script_context`,
`Rejection`, `Value`, etc.

### Rationale for adding the dependency

1. **The typed `purpose` field (§1) requires it.** `Backend_input.t` would
   carry `Script_context.purpose option`. That type lives in
   `cabol.kernel`; `backend_input.mli` cannot spell it without the dep.
   This alone is decisive: the D13 migration of `purpose` is impossible
   otherwise.

2. **`Rejection` is the kernel's to produce (§2).** Even if the backend
   only *carries* `Rejection.t` in an outcome field (not yet), the type
   must be visible. And the natural producers (`Bounds`, `Spending`) are
   kernel modules a frontend invokes; the backend passes their results
   through.

3. **No layering violation.** `cabol.kernel` depends only on
   `cabol.common` + `zarith` (`src/kernel/dune`). It sits *below* the
   backend in the stack — `common → kernel → {cps, uplc} → backend`. The
   backend already depends on `cabol.common`; adding `cabol.kernel` keeps
   the DAG acyclic and points downward. There is no cycle risk:
   `cabol.kernel` does not depend on `cabol.cps`, `cabol.uplc`, or
   `cabol.backend`.

4. **It makes the kernel non-dead.** Right now `cabol.kernel` is an
   untested leaf with no consumers, which is why D13 exists. Wiring the
   backend to it is the intended first real consumer relationship.

### Caveats / what to keep out

- **Do NOT move the live CPS decoder into the kernel in this PR.**
  `generate_v3_preamble` / `Transform_v3_helpers` stay the on-chain path;
  `Script_context.t` remains a fixture stub. The backend dep is for the
  *types* (`purpose`, `Rejection.t`), not for runtime decode.
- **Keep the backend pure / side-effect-free (BE §2.2, FE-HOWTO §4).**
  Adding a kernel dep must not introduce process/FS/eval effects. The
  kernel slices are host-algebra only (no Plutus `Data` decode in this
  slice), so this holds.

### Answer

**Yes — add `cabol.kernel` to `src/backend/dune`'s `libraries`.** It is
required by the `purpose` typing in §1, safe by construction (kernel is a
downward dep), and it is the whole point of D13.

---

## 4. Minimal first PR (no full migration)

Goal: get the backend onto the kernel types with the smallest diff that
compiles, keeps `compile_from_cps` behaviour identical, and unblocks later
slices. **One PR, five steps.**

### Step 0 — prerequisite (kernel side, tiny)

Add the missing inverse so string-holding call sites can migrate:

```ocaml
(* src/kernel/script_context.mli *)
val purpose_of_string : string -> purpose option
```

Implement in `script_context.ml` by matching `purpose_to_string`'s
lowercase outputs; `None` otherwise. This is ~6 lines and is needed by
Step 2.

### Step 1 — wire the dependency

Edit `src/backend/dune`:

```diff
- (libraries cabol.cps cabol.uplc cabol.common zarith)
+ (libraries cabol.cps cabol.uplc cabol.common cabol.kernel zarith)
```

`Kernel` becomes available as `Cabol_kernel` inside the backend.

### Step 2 — type the `purpose` field

`src/backend/backend_input.{mli,ml}`:

```diff
- purpose : string option
+ purpose : Script_context.purpose option
```

(Refer to it as `Cabol_kernel.Script_context.purpose` if the backend
doesn't `open Cabol_kernel`.) Update the doc comment from "kernel types
later" to "kernel types — KERN-003".

### Step 3 — migrate the string call sites

Every existing `Backend_input.t` literal with `purpose = Some "spending"`
becomes one of:

- **Preferred (typed):** `purpose = Some Script_context.Spending` — for
  call sites that already know the purpose statically (CABOL driver, most
  tests).
- **Legacy string:** `purpose =
  (match Script_context.purpose_of_string s with Some p -> Some p | None ->
  None)` with a diagnostic — for CLI/config paths that parse a string.

Find them with: `grep -rn 'purpose *= *Some"' src/ test/`. Each is a
one-line change. The backend's `compile.ml` doesn't read `purpose`, so no
behaviour changes here regardless.

### Step 4 — doc touch-ups (no code behaviour)

- `FE-HOWTO-compile_from_cps.md` §1 table: change the `purpose` row from
  `string option` / `Some "spending"` to the typed form, and note the
  `purpose_of_string` escape hatch for string sources.
- Add a one-paragraph note distinguishing `Diagnostic.t` (compile) from
  `Rejection.t` (policy outcome), so FE authors don't conflate them (§2
  above).
- Update the §5 pseudocode's `purpose = Some "spending"` line.

### Explicitly **out of scope** for this PR

- Adding a `rejections : Rejection.t list` field to `compile_outcome`
  (§2) — defer until a frontend actually threads policy checks through
  compile.
- Migrating the live CPS `ScriptContext` decoder into the kernel.
- Touching `Diagnostic.t` or the BE-006 invariant.
- Any change to `field_strategy` / `Cabol_fields` (ADR-039 stays).

### Done-when

- [ ] `purpose_of_string` exists in `Script_context`.
- [ ] `src/backend/dune` lists `cabol.kernel`.
- [ ] `Backend_input.purpose` is `Script_context.purpose option`.
- [ ] All `Backend_input.t` literals compile against the typed field.
- [ ] `lake build` (bounded via `run_lake_timeout.sh`) is green.
- [ ] FE-HOWTO §1/§5 reflect the typed `purpose`; §2-style
      `Diagnostic`≠`Rejection` note added.
- [ ] No change to `compile_from_cps` observable behaviour (same UPLC,
      same diagnostics for existing inputs).

---

## 5. Quick-reference: who owns what after this PR

| Concern | Owner | Notes |
|---|---|---|
| `purpose` ADT + wire tags | `cabol.kernel` (`Script_context`) | single source of truth; re-exports `Plutus_v3` tags |
| `purpose` field on backend input | `cabol.backend` (`Backend_input`) | typed `Script_context.purpose option` |
| compile diagnostics | `cabol.backend` (`Diagnostic.t`) | unchanged; `compile_from_cps` `diagnostics` field |
| policy rejection taxonomy | `cabol.kernel` (`Rejection`) | produced by `Bounds`/`Spending`/…; not yet carried in outcome |
| live `ScriptContext` Data decode | CABOL CPS preamble (unchanged) | migration to kernel is a later PR |
| string↔purpose inverse | `cabol.kernel` (`Script_context`) | `purpose_to_string` (exists) + `purpose_of_string` (Step 0) |
