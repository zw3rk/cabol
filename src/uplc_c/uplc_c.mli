(** uplC's public, compositional C99/C11 compiler route. *)
val language_id : string
val language_version : string
val default_config : unit -> Cabol_backend.Backend_config.t
val parse_source : filename:string -> ?include_dirs:string list -> string ->
  (Uplc_c_ast.program, Cabol_backend.Diagnostic.t) result
val lower_source : filename:string -> ?include_dirs:string list -> ?target:string ->
  ?check_lengths:Cabol_backend.Cardano_ir.check_policy -> string ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t) result
val compile_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?cabol_checks:Cabol_common.Check_policy.t -> ?filename:string ->
  ?include_dirs:string list -> ?target:string -> ?check_lengths:Cabol_backend.Cardano_ir.check_policy ->
  string -> Cabol_backend.Compile.compile_outcome
val compile_source :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?cabol_checks:Cabol_common.Check_policy.t -> ?filename:string ->
  ?include_dirs:string list -> ?target:string -> ?check_lengths:Cabol_backend.Cardano_ir.check_policy ->
  string -> Cabol_backend.Compile.compile_outcome
val compile_file_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?cabol_checks:Cabol_common.Check_policy.t -> ?include_dirs:string list -> ?target:string ->
  ?check_lengths:Cabol_backend.Cardano_ir.check_policy ->
  string -> Cabol_backend.Compile.compile_outcome
val compile_file :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?cabol_checks:Cabol_common.Check_policy.t -> ?include_dirs:string list -> ?target:string ->
  ?check_lengths:Cabol_backend.Cardano_ir.check_policy ->
  string -> Cabol_backend.Compile.compile_outcome
val program_of_source : ?path:string -> ?target:string -> string ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result
val check_source : ?filename:string -> ?include_dirs:string list -> ?target:string -> string ->
  Cabol_backend.Diagnostic.t list
val check_file : ?include_dirs:string list -> ?target:string -> string -> Cabol_backend.Diagnostic.t list
val read_file : string -> (string, Cabol_backend.Diagnostic.t) result
