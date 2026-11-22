(* T-P lane (gap-closure 2026-10-03) — pascard validity UPPER-bound fences.

   Pascard-side CPS route for [Context.Validity.EndsBefore] and
   [Context.Validity.EndsAtOrBefore]: the upper-bound mirror of the
   backend's validity walks. Sealed private_modules like [value_predicates]
   (sole consumer [canonical_v2]) so the installed CMI inventory is
   unchanged. See the .ml header for the exact interval decode, the
   fail-closed infinite-upper-bound law, and the composition posture. *)

type scan =
  | No_ends_fences
  | Route_ends
  | Refuse of Surface_ast.span * string

val placement_code : string

val scan_program : Pascore.v2_program -> scan

val check_program :
  purpose:Cabol_kernel.Script_context.purpose option ->
  filename:string ->
  ?output_file:string ->
  source:string ->
  Pascore.v2_program ->
  Cabol_backend.Diagnostic.t list

val compile_program :
  ?config:Cabol_backend.Backend_config.t ->
  purpose:Cabol_kernel.Script_context.purpose option ->
  filename:string ->
  ?output_file:string ->
  source:string ->
  Pascore.v2_program ->
  Cabol_backend.Compile.compile_outcome

(** [compile_program] with an explicit optimization request for this call. *)
val compile_program_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  purpose:Cabol_kernel.Script_context.purpose option ->
  filename:string ->
  ?output_file:string ->
  source:string ->
  Pascore.v2_program ->
  Cabol_backend.Compile.compile_outcome

(** The shared upper-bound fence walk (the upper-bound mirror of the
    backend's validity walks), exposed for the locked forward spellings
    (lane 88 twin 11) so the twin shares the exact walk instead of
    duplicating it: [strict] selects [eff < bound] vs [eff <= bound];
    a missed fence runs [leg_false] (the B1 verdict site) while
    malformed shapes stay located rejects. *)
val ends_upper_core :
  Value_predicates.builder ->
  strict:bool ->
  context_var:string ->
  bound_term:Cabol_cps.Cps_ast.term ->
  reject:Cabol_cps.Cps_ast.term ->
  leg_false:Cabol_cps.Cps_ast.term ->
  success:Cabol_cps.Cps_ast.term ->
  Cabol_cps.Cps_ast.term
