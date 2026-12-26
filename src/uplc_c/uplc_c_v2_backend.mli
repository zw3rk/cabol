(** Direct C99-to-UPLC backend dedicated to [Backend_config.Uplcrane_v2].

    Bypasses Cardano_ir, CPS and [Uplc]optimize entirely: C99 is lowered
    straight to UPLC terms over the uplcrane-v2 extended builtins
    (tag 127 + LEB128 ext_id 0..30) with a deterministic ILP32 linear
    memory image, a balanced Constr function table, and Z-combinator
    loop functions recognized by uplcrane as [FuncKind::Loop]. *)

val parse_source :
  filename:string -> ?include_dirs:string list -> ?tu_prefix:string -> string ->
  (Uplc_c_v2_ast.program, Cabol_backend.Diagnostic.t) result

val compile_program :
  ?config:Cabol_backend.Backend_config.t -> Uplc_c_v2_ast.program ->
  Cabol_backend.Compile.compile_outcome

val compile_source_with :
  ?config:Cabol_backend.Backend_config.t -> filename:string ->
  ?include_dirs:string list -> string -> Cabol_backend.Compile.compile_outcome

val compile_source :
  filename:string -> ?include_dirs:string list -> string ->
  Cabol_backend.Compile.compile_outcome

(** Pinned ILP32 layout constants, shared with tests/diagnostics. *)
val image_base : int
val heap_ptr_addr : int
val stack_top : int
val linear_mem_size : int
