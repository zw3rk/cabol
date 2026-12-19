(** CardaLog library API: source text to [Cardano_ir] to UPLC.

    This is the one route the CLI and the tests share:
    [Cardalog_parse] -> [Cardalog_check] -> [Cardalog_lower] ->
    [Cardano_ir_lower.compile] (single lowering path through
    [Compile.compile_from_cps] under [No_fields]). *)

module D = Cabol_backend.Diagnostic

val language_id : string
val language_version : string

(** Parse, check and lower to the shared IR. *)
val ir_of_source :
  ?check_policy:Cabol_backend.Cardano_ir.check_policy ->
  filename:string ->
  string ->
  (Cardalog_check.analysis * Cabol_backend.Cardano_ir.program, D.t list) result

(** Names of the leading script parameters declared with [:- param/2]. *)
val declared_params : Cardalog_check.analysis -> string list

(** Authentic foreign program probe: [Some] iff the source declares
    [:- foreign(...)] predicates, compiling via the shared uplcrane
    FFI lowering ([FFI-E4001] on a Cardano target, static bans on
    impure calls inside [\+]/[sum_all]/[count_all]). [None] means the
    ordinary Cardano route applies. *)
val ffi_outcome :
  ?config:Cabol_backend.Backend_config.t ->
  filename:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, D.t list) result option

(** Full compile. [?params] are the valued [SUB-PARAM-1] sidecar entries;
    [?debug_labels] is for batteries only (see [Cardano_ir_lower]).
    [?check_policy] is the FAM-2 length policy ([--lenient-lengths]);
    [?cabol_checks] is the run-time check-class policy
    ([--unchecked]/[--checked]), keyed to the effective level's D2 bit
    here. The two are independent and compose. *)
val compile_source :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?params:(string * Cabol_uplc.Uplc_ast.data) list ->
  ?check_policy:Cabol_backend.Cardano_ir.check_policy ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?debug_labels:bool ->
  filename:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, D.t list) result
