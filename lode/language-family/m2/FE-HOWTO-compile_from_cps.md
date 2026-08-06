# FE-HOWTO — driving `compile_from_cps` from a new frontend

**Audience:** author of a second language frontend on the CABOL UPLC substrate
(PasCard-shaped: Pascal-family surface → CPS → UPLC).  
**Scope:** the *backend boundary only*. This is not a parsing or CPS-lowering
tutorial — it assumes you already produce a `Cabol_cps.Cps_ast.program`.  
**API under review:** `src/backend/{compile,backend_input,cps_builder}.mli`.  
**Companion:** `lode/language-family/m1/BACKEND-CONTRACT.md` (full stability
contract, effect boundary, BE invariants). Read §2 there for the authoritative
shape; this doc is the *operational* companion.

---

## 0. The ten-second model

```
your frontend
   │  builds  Cabol_cps.Cps_ast.program   (via Cps_builder; NO TSelect)
   │  snaps   name→loc tables             (BEFORE calling)
   ▼
Backend_input.t { program; field_strategy = No_fields; metadata... }
   │
   ▼
Compile.compile_from_cps  config  input   →  { artifacts; diagnostics }
   │
   ▼
you write .uplc / .map / blueprint; you NEVER run pluc inside the call
```

The backend is a **pure, side-effect-free** function of `(config, input)`.
No process, no filesystem, no costing, no evaluation. You own everything
around it.

---

## 1. Inputs you must produce

`Compile.compile_from_cps` takes `Backend_config.t` (compiler knobs; build one
from CLI/default — out of scope here) and a `Backend_input.t`. The record you
fill in:

| Field | What to put | Notes |
|-------|-------------|-------|
| `program` | `Cabol_cps.Cps_ast.program` | The whole CPS program. Build with `Cps_builder` (§2). |
| `source_files` | `source_file list` | `{ path; content }` per surface file. Drives diagnostics + maps. `content` may be `None`. |
| `field_strategy` | **`No_fields`** | Hard requirement for new frontends (ADR-039). See §4. |
| `language_id` | e.g. `"pascard"` | Free-form tag; surfaces in diagnostics (`BE-E010`). |
| `language_version` | e.g. `"0.1"` | Frontend version, semver-ish string. |
| `purpose` | `string option` | **Currently free-form.** A typed kernel ADT (`Script_context.purpose`) already exists and is the migration target — see "On `purpose`" below. |
| `source_map_locs` | `source_map_locs option` | Precomputed name→loc tables for Source Map v3. **`None` is fine** (emits a CPS-span-only map). |

### On `purpose` — current vs. target (read before you wire)

`Backend_input.purpose` is **today** a `string option` (see
`src/backend/backend_input.mli` — comment "free-form metadata for now,
kernel types later"). The typed target shape already exists in the kernel
but is not yet wired into `Backend_input`:

- **Current — what to put in the record now:**
  `Script_context.purpose_to_string p`, i.e. canonical strings
  `"Spending"` / `"Minting"` / `"Rewarding"` / `"Certifying"` /
  `"Voting"` / `"Proposing"`. If your frontend only has the purpose as a
  CLI/user string, pass it through as-is (it is free-form metadata today,
  not yet validated), but prefer the canonical spelling so the cutover is
  a no-op.
- **Target — `Script_context.purpose` ADT** (`src/kernel/script_context.mli`):
  six constructors `Spending | Minting | Rewarding | Certifying | Voting |
  Proposing`, with `script_info_tag` (wire Constr tag 0..5) and a
  case-insensitive `purpose_of_string` for the CLI-string bridge.

**Why the bridge matters:** when `Backend_input.purpose` switches from
`string option` to `Script_context.purpose option` (a near-term kernel
migration), frontends that today emit `Some (Script_context.purpose_to_string p)`
will change only the call-site type, not the value. Frontends that emit
arbitrary lowercase strings will additionally need a
`purpose_of_string` call. To stay ahead of that change, build the typed
value in your frontend and stringify at the boundary:

```ocaml
(* preferred today — survives the upcoming typed-purpose cutover *)
let purpose_str = Some (Script_context.purpose_to_string my_purpose) in
... { Backend_input. purpose = purpose_str; ... }

(* if you only have a CLI string, canonicalize via the kernel bridge *)
let purpose_str = Option.map Script_context.purpose_to_string
                    (Option.bind cli_str Script_context.purpose_of_string) in
... { Backend_input. purpose = purpose_str; ... }
```

After the cutover, drop the `purpose_to_string` wrapper and write the
`Script_context.purpose` value directly. This doc's §1 and §5 will be
updated at that time to the typed form.

### On `source_map_locs` — the one ordering trap

`compile_from_cps` **resets `fresh_var_locs`** as its first step. If you want
real surface spans in the source map, snapshot your loc tables **before** the
call:

- `loc_map`, `use_locs`, `use_site_names` — name→location tables you built
  during AST→CPS lowering.
- `output_file` — the eventual `.uplc` path; becomes the map's `"file"` field.

CABOL builds these with `Add_locations_enhanced` + `Transform_utils.fresh_var_locs`.
A new frontend can start with `source_map_locs = None` and add location tracking
later without changing the call shape.

---

## 2. How to use `Cps_builder` (and why there is no `select`)

`Cps_builder` is the **blessed** way to construct well-formed CPS fragments.
Under `No_fields` it intentionally exposes **no `TSelect`/`select` helper** —
field access must be lowered to primitives *before* CPS, in your frontend.

**Every term helper takes a mandatory `span`** (a `Diagnostic.loc`). Call sites
cannot omit source attribution. Use real spans from your AST; fall back to
`Cps_builder.synthetic_span ~filename:"<your-fe>" ()` **only** for fixtures.

Building blocks you will reach for:

```ocaml
open Cabol_cps
module B = Cabol_backend.Cps_builder   (* alias as you like *)

(* values / variables *)
B.unit  span
B.int   span 42
B.bool  span true
B.string span "hello"
B.var   span x
B.value span v

(* control — the shapes the optimizer expects *)
B.halt     span value_term         (* THalt: finish successfully *)
B.error    span "msg"              (* TError: explicit failure *)
B.let_     span x bound body       (* TLet *)
B.letcont  span k params body rest (* TLetCont *)
B.app      span fn [arg1; arg2]    (* TApp *)
B.cont_app span k [arg]            (* TContApp: jump to continuation *)
B.if_      span cond t e           (* TIf *)
B.prim     span pop [args] k       (* TPrimApp with explicit result cont *)
```

Assemble a program at the end:

```ocaml
B.program
  ?var_encodings:(x, enc) list  (* optional name→value_encoding *)
  ~name:"MyValidator"
  ~params:[ "ctx" ]
  ~body: body_term
  ()
```

**Field access rule of thumb:** where CABOL writes `CABOL_REC.FIELD`, your
frontend must lower to a `prim` (builtin / data destructuring primitive) or a
`let_`/pattern-match over `Data`. Never emit `TSelect`. If you do (hand-built or
deserialized CPS), `Compile` raises the hard `BE-E010` diagnostic — see §4.

### Fixtures for backend tests

For backend-side smoke tests you can use the always-accept / always-reject
fixtures, which are `TSelect`-free and therefore safe under `No_fields`:

```ocaml
B.c00_accept ()                  (* halt unit; name "C00-ACCEPT", param ["ctx"] *)
B.c00_reject ~message:"no" ()    (* TError; name "C00-REJECT" *)
```

---

## 3. Calling `compile_from_cps` and reading the outcome

```ocaml
val compile_from_cps :
  Backend_config.t -> Backend_input.t -> compile_outcome

type compile_outcome = {
  artifacts   : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;   (* always populated *)
}
```

### Outcome invariant (BE-006)

```
artifacts = None  ⟺  diagnostics contains ≥ 1 Error-severity entry
```

Artifacts are **never partial**. So there is exactly one correct read pattern:

```ocaml
let { Compile.artifacts; diagnostics } =
  Compile.compile_from_cps config input
in

(* always report diagnostics (warnings ride along on success) *)
List.iter (fun d -> log_diagnostic d) diagnostics;

match artifacts with
| None ->
    (* diagnostics has ≥1 Error; compile failed. Do not write outputs. *)
    exit_code := 1
| Some art ->
    (* success — extract from art and write .uplc / .map / blueprint yourself *)
    write_outputs art
```

- **`Some art` with non-empty `diagnostics`** is normal: those are Warning/Info/Hint.
- **`None`** means stop; nothing usable was produced.
- Diagnostic **order** is a pure function of `(config, input)` for a given
  compiler version (modulo the process-global counter reset below).

### What the artifacts hold (read, don't guess)

`Backend_artifacts.t` carries the printed UPLC, optional source maps, and
identity/manifest fields (schema hash, script hash). Identity-bearing fields
remain **provisional** until ADR-038 is final (see BACKEND-CONTRACT §1). Treat
artifacts as read-only output; consult the contract doc for the exact field set
rather than reconstructing it.

---

## 4. What NOT to do

| Don't | Why | Instead |
|-------|-----|---------|
| **Run `pluc` / any external process** inside or around the call expecting it to be part of compile | Costing/eval are separate services; the backend's effect boundary forbids it (BE §2.2). | Call `compile_from_cps` for artifacts; run costing/eval as a separate step over `Backend_artifacts.t`. |
| **Use `Cabol_fields`** as your `field_strategy` | It carries CABOL-specific `Field_analysis.field_info` tied to the CABOL surface AST. | Use `No_fields`. Lower field access to primitives in your frontend before CPS. |
| **Emit `Cps_ast.TSelect`** anywhere in your program | Under `No_fields` every `TSelect` is a hard `BE-E010` error (ADR-039). `Cps_builder` doesn't even expose a helper. | Lower to `prim`/data destructuring during AST→CPS. |
| **Mutate process globals** (e.g. rely on `fresh_var_locs` state surviving the call) | `compile_from_cps` resets per-call counters as step one. | Snapshot any loc tables you need **before** the call (§1). |
| **Write files inside the call / expect the backend to** | No filesystem I/O is a hard non-goal. | You own `.uplc` / `.map` / blueprint writing. |
| **Treat partial artifacts as success** | BE-006: artifacts are all-or-nothing. | Gate everything on `artifacts = Some _`. |
| **Promote warnings to errors or apply `-Werror` here** | Severity policy is CLI/LSP concern, outside this function. | Apply policy after reading `diagnostics`. |

The `BE-E010` hard error is reachable even from `Cps_builder`-built programs
only if you bypass the builder (hand-built or deserialized CPS). If you stick to
the helpers in §2, you cannot trigger it. The builder's omission of `select` is
the primary guard; `Compile.error_be_e010` is defence-in-depth.

---

## 5. Minimal pseudocode sketch

```ocaml
(* ---- 1. Build CPS with Cps_builder; never TSelect ---------------------- *)
module B = Cabol_backend.Cps_builder

let span = B.synthetic_span ~filename:"pascard" () in   (* real spans in prod *)
let body =
  (* example: accept iff some predicate holds, else explicit error *)
  B.if_ span
    (B.var span cond_var)
    (B.halt span (B.unit span))
    (B.error span "validation failed")
in
let prog =
  B.program ~name:"AlwaysSimple" ~params:["ctx"] ~body ()
in

(* ---- 2. Snapshot name->loc tables BEFORE compile_from_cps -------------- *)
(* If you track surface spans, build them now (fresh_var_locs resets next). *)
let locs = None (* start here; add when your lowering tracks names *) in

(* ---- 3. Assemble Backend_input.t with No_fields ------------------------ *)
(* purpose is string option today; prefer the canonical kernel string so the
   upcoming typed-purpose cutover is a no-op (see §1 "On purpose"). *)
let purpose_str = Some (Script_context.purpose_to_string my_purpose) in
let input =
  { Backend_input.
    program         = prog;
    source_files    = [ { path = "simple.pas"; content = Some src } ];
    field_strategy  = No_fields;        (* <-- non-negotiable for new FE *)
    language_id     = "pascard";
    language_version= "0.1";
    purpose         = purpose_str;      (* typed-ADT target noted in §1   *)
    source_map_locs = locs;
  }
in

(* ---- 4. Compile -------------------------------------------------------- *)
let config = Backend_config.default in   (* or CLI-built *)
let { Compile.artifacts; diagnostics } =
  Compile.compile_from_cps config input
in

(* ---- 5. Read outcome (BE-006) ------------------------------------------ *)
List.iter report diagnostics;            (* warnings are normal on success *)
match artifacts with
| None   -> failwith "compile failed; see Error diagnostics"
| Some a -> write_uplc_and_maps a        (* you own the filesystem *)
```

### Checklist before you wire up for real

- [ ] Every `Cps_builder` call passes a real `span` (not synthetic) in production.
- [ ] `field_strategy = No_fields`; no `TSelect` reachable in the program.
- [ ] Field/record access lowered to `prim` / data destructuring before CPS.
- [ ] `source_map_locs` snapshotted before the call (or intentionally `None`).
- [ ] Outcome read strictly via BE-006: gate on `artifacts = Some _`.
- [ ] No `pluc`, no FS writes, no global mutation across the call.
- [ ] Diagnostics surfaced to your users with the backend's `language_id`.
