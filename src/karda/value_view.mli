(** Karda checked value views — the route lowering tx[`domain;`key(args)]
    reads (WO-VK).  Views type in {!Typed} (checked at access, KARD-E2700
    through KARD-E2705 there); this module owns the lowering: the require
    predicate must be an attested consumption of views (KARD-E2704 here),
    and it fuses into one residual program of complete, no-cap ledger
    walks over the V3 ScriptContext. *)

(** [true] when the program uses the tx[...] view idiom anywhere — the
    route-ownership test (by mention, so malformed views reach the view
    diagnostics). *)
val mentions : Syntax.program -> bool

(** Check, fuse, and compile a view program to a residual outcome.
    Refusals are structural {!Typed.error}s at the offending span. *)
val compile :
  path:string ->
  source:string ->
  Syntax.program ->
  (Cabol_backend.Compile.compile_outcome, Typed.error) result
