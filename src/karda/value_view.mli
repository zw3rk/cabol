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
    Refusals are structural {!Typed.error}s at the offending span.

    KRD-29: when the program declares a parameter block, [params_sidecar]
    ~(path, text) values the declared leading binders from that deployment
    sidecar (applied instance, hash-after-apply); without it the block
    compiles as the declared-unvalued AUDIT form (curried + BE-PARAM-AUDIT
    warning, not deployable). Sidecar law violations come back as a
    diagnostics-only outcome carrying the P0 BE-PARAM codes. *)
val compile :
  ?params_sidecar:string * string ->
  path:string ->
  source:string ->
  Syntax.program ->
  (Cabol_backend.Compile.compile_outcome, Typed.error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?params_sidecar:string * string ->
  path:string ->
  source:string ->
  Syntax.program ->
  (Cabol_backend.Compile.compile_outcome, Typed.error) result
