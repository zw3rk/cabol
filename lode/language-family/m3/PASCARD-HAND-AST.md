# PasCard hand AST — Accept / Reject / If / Require / Seq lowering to Cps_builder

**Status:** Product-track host IR is **live** in `src/pascard/ast.ml` +
`lower.ml` (not the original `hand_ast.ml` sketch name). Gate 3 deepen
ships `Accept` / `Reject` / `If` / `Seq` / `Require` / `RequireLovelaceLeq`
/ `RequireValueLeq` with `Eq`/`Lt`/`Le` expr host-fold, smoke fixtures, and
`make test-pascard` coverage. C01 steps 4–5 add opaque `Var`/`Let` and a
minimal line-oriented `Parse` surface. This document still carries the longer
PasCore-oriented design notes below; treat §2–5 as historical target sketch
where they diverge from the committed AST.

**Implemented (2026-08-06 product track):**

| Node | Lowering |
|------|----------|
| `Accept` | `THalt unit` |
| `Reject msg` | `TError msg` |
| `If (c,t,e)` | `TIf` via `Cps_builder` (condition host-folded first) |
| `Var x` | `TVar x` if `x` ∈ params ∪ Let-bound; else lower `Error` unbound |
| `Let (x,e,body)` | `TLet (x, lower e, lower body)` with `x` bound in body |
| `Eq`/`Lt`/`Le` (expr) | **host-fold** constant `Int`/`Bool` → `Bool`; residual `Var`/non-constant → lower `Error` |
| `Require (e,msg)` | fold `e`, then desugar → `If` (Bool/Int≠0) or `Reject "require unit"`; standalone success = `Accept` |
| `RequireLovelaceLeq {need;have;message}` | **host-time** `Value.leq` on `Types.Lovelace` fixtures → `Accept` or `Reject` (no residual Value in CPS) |
| `RequireValueLeq {need_lovelace;have_lovelace;need_assets;have_assets;message}` | **host-time** multi-asset `Value` (`of_lovelace` + `singleton` + `add` + `leq`) |
| `Seq (a,b)` | left must be `Require*` / `Accept` / `Reject`; `Require` left becomes `If(e,b,Reject msg)` |

Fixtures: `require_true_then_accept`, `require_false_rejects`,
`lovelace_leq_ok` (5≤10), `lovelace_leq_fail` (10≰5),
`require_eq_ok` / `require_eq_fail` / `require_lt_ok`,
`value_leq_ok` / `value_leq_fail` (multi-asset),
`param_ctx_mentioned_ast` (`Let ("x", Var "ctx", Accept)`).

**Surface (C01 step 5):** `src/pascard/parse.ml` — line-oriented,
case-insensitive keywords, `#` comments. `program Name` / optional
`params …` (default `ctx`) / one body line (`accept`, `reject …`,
`require-eq`/`require-lt`, `require-true`/`require-false`,
`if-true-accept`, `lovelace-leq`). Golden files under
`test/pascard/fixtures/`. Entry: `Parse.of_string` / `of_file`,
`compile_source`.

---

**Original status note (superseded by the table above):** Spec (target for
implementers). Early `src/pascard/` shipped only the `c00_accept` fixture
smoke. The rest of this file defined the minimal statement-level AST for
**Gate 3 deepen** before the product-track AST landed.

**Authority:** `dossier/07-PASCARD-LANGUAGE-PLAN.md` §10 (statements),
§19 (PasCore sketch), §20 (lowering strategy);
`m2/FE-HOWTO-compile_from_cps.md` §2 (`Cps_builder` contract);
`src/backend/cps_builder.mli` (the API driven here);
`src/cps/transform.ml` lines ~2209–2233 (CABOL's own accept/reject lowering,
which this mirrors so the two frontends agree on CPS shape).

**Scope:** Gate 3 deepening only. Four nodes — `Accept`, `Reject`, `If`,
`Require` — plus a tiny condition type and a block combinator. Records,
variants, `case`, bounded loops, functions, and a typed `expr` layer are
out of scope (they land with PasCore in PASC-2..4).

**Last updated:** 2026-08-06

---

## 0. Why a hand AST for Gate 3

Gate 3 ("PasCard vertical smoke") is *started*: `make test-pascard` proves
`cabol.pascard` can drive `Compile.compile_from_cps` to `artifacts = Some _`
via the always-accept fixture. That is the floor, not the ceiling. Gate 3
is only **boring/green as a durable bar** once the smoke exercises:

1. a **rejecting** path (`TError`) — proves reject is a validator decision,
   not a compile failure (BE-006 still yields `artifacts = Some _`);
2. a **conditional** path (`TIf`) — proves control flow lowers correctly;
3. a **guard** path (`require` → `TIf` + `TError`) — the shape every real
   PasCard validator is built from (dossier Example 1, §13).

Building those straight from a `.pascard` parser would couple Gate 3 to
PASC-0 (grammar) and PASC-2 (PasCore). The hand AST is the **smallest
intermediate** that lets pane B hand-author these paths now, against the
already-frozen `Cps_builder` API, and throws away cleanly when PasCore
arrives. It is deliberately a strict subset of dossier §19 `stmt`.

---

## 1. What exists today (match it)

`src/pascard/` (committed Wave 4):

| File | Contents | Hand AST? |
|------|----------|-----------|
| `pascard.ml` | `include Smoke` (facade re-export) | no |
| `smoke.ml` | `smoke_program`, `make_input`, `default_config`, `compile_smoke`; body = `Cps_builder.c00_accept` | no — fixture only |
| `pascard.mli` | public surface of the above | no |
| `dune` | `(library (name cabol_pascard) ... (modules pascard smoke))` | — |

`Cps_builder` (the lowering target — `src/backend/cps_builder.mli`):

```ocaml
(* values *)          unit / int / bool / string / var / value   : span -> ... -> term
(* control *)         halt   : span -> term -> term              (* THalt *)
                      error  : span -> string -> term            (* TError *)
                      if_    : span -> term -> term -> term -> term  (* TIf *)
                      let_ / letcont / app / cont_app / prim
(* programs *)        program ?var_encodings ~name ~params ~body ()
(* fixtures *)        c00_accept / c00_reject   (* TSelect-free, No_fields-safe *)
```

Every helper takes a mandatory `span : Diagnostic.loc`. The hand-AST
lowering threads one span through (the surface location of the statement,
or `Cps_builder.synthetic_span ~filename:"<pascard-hand>"` for tests).

**No `select` / `TSelect` helper exists, by design (ADR-039).** The hand
AST has no field access, so this is a non-issue here; recorded so a future
extender does not go looking for one.

---

## 2. The hand AST (target — to live in `src/pascard/hand_ast.ml`)

A strict subset of dossier §19 `stmt`, trimmed to Accept / Reject / If /
Require. Conditions are a small `cond` type (not the full `expr`) so the
AST is pure data an implementer can build without touching `Cps_ast`.

```ocaml
(* src/pascard/hand_ast.ml — TARGET, not yet committed *)

(** Minimal statement AST for Gate 3 deepening.

    A trimmed subset of [dossier/07 §19 PasCore.stmt]: only the nodes
    needed to exercise THalt / TError / TIf in the smoke. Records,
    variants, [case], loops, and functions arrive with PasCore (PASC-2..4)
    and will supersede this module. *)

type stmt =
  | Accept
      (** Terminate the validator successfully. Source: [accept;] (§10.5).
          Lowers to [THalt unit]. *)
  | Reject of { code : int; message : string }
      (** Terminate with a policy failure. Source: [reject(1001, '...');].
          [code] is the diagnostic code (compile-time constant per §10.4);
          [message] is compile-time text. Lowers to [TError]. *)
  | If of cond * stmt list * stmt list
      (** Conditional split. Source: [if C then begin... end else begin... end].
          Neither branch terminates the validator; both continue into the
          statements that follow. Lowers to [TIf]. *)
  | Require of { code : int; message : string; cond : cond }
      (** Guard. Source: [require C otherwise reject(code, '...');] (§10.4).
          On [cond] true, continue; on false, reject with [code]/[message].
          Condition is evaluated once. Lowers to [TIf] with [TError] in the
          false branch — the exact shape dossier §20 prescribes. *)

(** Conditions — the smallest expr fragment that makes [If]/[Require]
    meaningful. A full typed [expr] is PasCore's job (§19); do not grow
    this type to cover arithmetic or field access here. *)
and cond =
  | CTrue
  | CFalse
  | CNot of cond
  | CVar of string         (** reference to a CPS [var] already in scope *)
  | CEq of cond * cond     (** structural equality; lowers to [prim PEq] *)
```

### 2.1 Invariants the AST assumes (enforced upstream, not here)

From dossier §3, §10.4, §10.5:

1. **Total termination:** every control path ends in `Accept` or `Reject`.
   `lower_program` seeds an unreachable tail with a defensive `TError`
   (§3.3), but exhaustiveness checking is a PasCore/type-checker concern;
   the hand-AST builder should produce only terminating blocks.
2. **Unreachable code:** statements after an unconditional `Accept`/`Reject`
   in the same block are unreachable. Diagnose at build time; do not emit.
3. **Compile-time constants:** `code` and `message` are literals. The hand
   AST stores them as values; PasCard source-level enforcement (§10.4)
   belongs to the future parser.

These are documented so the lowering can be **defensive without pretending
to be a type checker**: the tail fallback (§3.3) makes unterminated paths
reject at runtime rather than silently accept.

---

## 3. Lowering rules → `Cps_builder`

The lowering is **continuation-threaded**: each statement is lowered
against a `rest : Cps_ast.term` (the translation of everything after it),
so control flow composes. This mirrors how CABOL's `transform.ml` threads
statement sequences, and matches the `Cps_builder.if_` / `halt` / `error`
shapes directly.

### 3.1 Signature

```ocaml
open Cabol_cps
module B = Cabol_backend.Cps_builder

(** Lower one statement given the translation of what follows it. *)
val lower_stmt :
  B.span -> stmt -> rest:Cps_ast.term -> Cps_ast.term

(** Lower a block (statement list) against a tail term. *)
val lower_block :
  B.span -> stmt list -> rest:Cps_ast.term -> Cps_ast.term

(** Assemble a complete program. [stmts] should be terminating (§2.1).
    Default [name "PasCard-hand"], [params ["ctx"]]. *)
val lower_program :
  ?name:string -> ?params:string list ->
  stmt list -> Cps_ast.program
```

### 3.2 Statement rules

Let `sp` = the statement's span; `rest` = translation of the following
statements. `code`/`message` are formatted as
`Printf.sprintf "PASC reject %04d: %s" code message` so the reject reason
is attributable in `TError` (matches CABOL's
`"Transaction rejected: " ^ reject_code` shape, `transform.ml:2215`).

| AST node | Lowers to | `rest` consumed? |
|----------|-----------|------------------|
| `Accept` | `B.halt sp (B.unit sp)` | **yes — dropped** (unconditional success terminates; `rest` is unreachable, §2.1.2) |
| `Reject { code; message }` | `B.error sp (Printf.sprintf "PASC reject %04d: %s" code message)` | **yes — dropped** (unconditional failure terminates; `rest` unreachable) |
| `If (c, tblk, eblk)` | `B.if_ sp (lower_cond sp c) (lower_block sp tblk ~rest) (lower_block sp eblk ~rest)` | **threaded into both branches** (an `if` does not terminate; both sides continue into `rest`) |
| `Require { code; message; cond }` | `B.if_ sp (lower_cond sp cond) rest (B.error sp (Printf.sprintf "PASC reject %04d: %s" code message))` | **yes — used as the true branch** (on guard success, continue with `rest`; on failure, reject) |

Equivalently, the `Require` rule is exactly dossier §20 — *"lower `require`
to `TIf` with continuation success and `TError` failure."* The success
continuation is `rest`; the failure branch is `TError`.

### 3.3 Block rule and the tail fallback

```
lower_block sp [s1; s2; ...; sn] ~rest =
  lower_stmt sp s1 ~rest:(lower_stmt sp s2 ~rest:(... (lower_stmt sp sn ~rest)))
```

i.e. a right fold. For `lower_program`, the seed `rest` is a **defensive
unterminated-block error**:

```ocaml
let lower_program ?(name = "PasCard-hand") ?(params = ["ctx"]) stmts =
  let sp = B.synthetic_span ~filename:name () in
  (* §2.1.1: blocks should terminate. If a path falls through, reject
     rather than silently accept. A future type checker makes this dead. *)
  let tail = B.error sp "PASC-E0000: unterminated validator block" in
  let body = lower_block sp stmts ~rest:tail in
  B.program ~name ~params ~body ()
```

This makes non-terminating programs fail loudly at runtime instead of
becoming implicit accepts — the safe default while there is no
exhaustiveness checker.

### 3.4 Condition rules

```
lower_cond : B.span -> cond -> Cps_ast.term
```

| `cond` | Lowers to |
|--------|-----------|
| `CTrue` | `B.bool sp true` |
| `CFalse` | `B.bool sp false` |
| `CNot c` | `B.if_ sp (lower_cond sp c) (B.bool sp false) (B.bool sp true)` |
| `CVar x` | `B.var sp x` |
| `CEq (a, b)` | `eq_term` via a fresh result var — see below |

`CEq` needs the result threaded through a continuation because
`Cps_builder.prim` takes an explicit result continuation (`TPrimApp`).
For the hand AST, lower it with a `let_` + `prim` into a fresh var, then
reference the var:

```ocaml
let lower_eq sp a b =
  let ra = lower_cond sp a in
  let rb = lower_cond sp b in
  let res = "pasc_eq" (* fresh in a real impl; use Transform_utils.fresh_var *) in
  B.let_ sp res
    (B.prim sp PEq [ra; rb] res)   (* result lands in [res] *)
    (B.var sp res)
```

A production version must use a fresh name per occurrence
(`Transform_utils.fresh_var`, the same helper CABOL uses) rather than the
hardcoded `"pasc_eq"`; shown literal here only to keep the rule readable.
`PEq` is the existing `Cps_ast.primop` for structural equality
(`cps_ast.mli`, desugared form per the comment there).

---

## 4. Worked examples

### 4.1 Always-accept (matches the current fixture)

```ocaml
let p = Hand_ast.lower_program [Accept] ;;
(* body = THalt VUnit  — identical shape to Cps_builder.c00_accept *)
```

### 4.2 Always-reject (new — exercises `TError`)

```ocaml
let p = Hand_ast.lower_program
  [ Reject { code = 1001; message = "disabled" } ] ;;
(* body = TError "PASC reject 1001: disabled" *)
```

### 4.3 Signature guard (the `require` shape — dossier §13)

```ocaml
let p = Hand_ast.lower_program [
  Require { code = 1002; message = "beneficiary signature missing";
            cond = CVar "signed_by_beneficiary" };
  Accept
] ;;
(* body =
   TIf (TVar "signed_by_beneficiary")
       (THalt VUnit)                       (* Accept, with rest = tail-accept *)
       (TError "PASC reject 1002: ...")    (* Require false branch        *) *)
```

This is precisely the lowering dossier §20 mandates and the shape of
every `require ... otherwise reject(...)` in Example 1 (§13).

### 4.4 Conditional (exercises a real split — `TIf` on both arms)

```ocaml
let p = Hand_ast.lower_program [
  If (CVar "is_claim",
      [ Require { code = 1001; message = "too early"; cond = CNot (CVar "after_deadline") } ],
      [ Reject { code = 1099; message = "only claim supported" } ]);
  Accept
] ;;
(* If(false-branch): the else-block's Reject terminates, so its [rest] is
   dropped; the then-block's Require threads the outer Accept as [rest]. *)
```

---

## 5. Target module / package wiring

### 5.1 New file `src/pascard/hand_ast.ml` (no `.mli` yet — surface unstable)

Holds the `stmt`/`cond` types and the `lower_*` functions from §2–3.
Depends only on `cabol.backend` (for `Cps_builder`) and transitively
`cabol.cps` (for `Cps_ast`). **Must not** depend on `cabol.parser` —
PasCard is a peer frontend (skeleton spec §6 dependency rule).

### 5.2 `src/pascard/dune` — add `hand_ast` to modules

```lisp
(library
 (name cabol_pascard)
 (public_name cabol.pascard)
 (libraries cabol.backend cabol.cps cabol.common cabol.kernel)
 (modules pascard smoke hand_ast))
```

### 5.3 Smoke extension (`src/pascard/smoke.ml`)

Add three deepened cases alongside the existing `c00_accept` fixture
smoke, each asserting **BE-006 holds for rejecting paths too**
(`artifacts = Some _` even though the validator rejects — a reject is a
validator decision, not a compile error, `FE-HOWTO` §3):

1. `lower_program [Reject {code=1001; message="x"}]` →
   `artifacts = Some _`, no `Error` diagnostics.
2. `lower_program [Require {...}; Accept]` (§4.3 shape) → same.
3. `lower_program [If(...); Accept]` (§4.4 shape) → same.

Keep the existing `c00_accept` smoke as case 0 so the floor stays visible.
Do **not** assert on UPLC contents in Gate 3 — only on the BE-006
invariant (`artifacts = Some _` + no `Error`s) and non-empty `uplc_text`,
per skeleton spec §5 acceptance.

### 5.4 Public surface

`pascard.mli` gains one entry exposing the hand-AST entry point for
tests/pane B:

```ocaml
(** Gate-3 hand AST: lower a small [Accept]/[Reject]/[If]/[Require] program
    to CPS via [Cps_builder]. Superseded by PasCore in PASC-2. *)
val lower_hand_program :
  ?name:string -> ?params:string list ->
  Pascard_hand_ast.stmt list -> Cabol_cps.Cps_ast.program
```

(Exact re-export shape is up to the implementer; the contract is that
`Pascard.*` is the only name pane B reaches for.)

---

## 6. Acceptance — Gate 3 "boring / green"

Gate 3 is fully clear (per `TMUX-CONTROLLER-LAYOUT.md` gate checklist)
when, in addition to the existing fixture smoke:

- [ ] `src/pascard/hand_ast.ml` exists with the §2 types and §3 lowering.
- [ ] `make build` is clean with `hand_ast` in the module list.
- [ ] `make test-pascard` is green and includes the three deepened cases
      (§5.3), each asserting `artifacts = Some _` + no `Error` diagnostics.
- [ ] A rejecting hand program still yields `artifacts = Some _` (proves
      reject-is-not-compile-failure, the BE-006 invariant).
- [ ] No dependency on `cabol.parser`; `Cps_builder` is the only substrate
      touch-point.

Once green, Gate 3 flips from "started" to **done** in
`TMUX-CONTROLLER-LAYOUT.md` and `WAVE4-PROGRESS.md`, unblocking the
controller to add pane A (AdaBasic) per the suggested progression.

---

## 7. Relationship to the future parser / PasCore

The hand AST is **scaffolding, not architecture.** It is a strict subset
of dossier §19 `stmt` (`Accept`, `Reject of diagnostic_code`, `If`,
`Require`) with a weaker `cond` standing in for `expr`. When PASC-2
(PasCore) lands:

- PasCore's `stmt`/`expr` replace `Pascard_hand_ast.stmt`/`cond` directly.
- `lower_stmt`/`lower_block` fold into PasCore's CPS lowering pass; the
  continuation-threaded shape and the `Cps_builder` calls stay identical,
  so the smoke cases above remain valid regression tests.
- The `lower_program` tail fallback (§3.3) becomes dead code once the
  PasCore exhaustiveness check (§2.1.1) is live; keep it until then.

Nothing in this doc should be read as freezing the `stmt`/`cond` types —
they are explicitly the smallest thing that works for Gate 3. Do not
extend them with records, variants, `case`, or loops here; those belong
to PasCore and would just be deleted.

---

## 8. Related

- `dossier/07-PASCARD-LANGUAGE-PLAN.md` §10 (statements), §13 (vesting
  example — the `require` source shape), §19 (PasCore sketch), §20
  (lowering strategy — the `require`→`TIf` rule).
- `m2/FE-HOWTO-compile_from_cps.md` §2 — the `Cps_builder` API + the
  no-`TSelect` rule; §3 — BE-006 outcome invariant (reject ≠ compile fail).
- `m3/PASCARD-SKELETON-SPEC.md` — the Wave-4 package this deepens; §6
  dependency rule (`cabol.pascard` must not depend on `cabol.parser`).
- `m3/WAVE4-PROGRESS.md`, `m3/TMUX-CONTROLLER-LAYOUT.md` — Gate 3 status
  and the gate checklist this doc is written to close out.
- `src/backend/cps_builder.mli` — the driven API.
- `src/cps/transform.ml:2209-2233` — CABOL's own `AcceptStmt`→`THalt`,
  `RejectStmt`→`TError` lowering, which §3.2 mirrors for shape parity.
