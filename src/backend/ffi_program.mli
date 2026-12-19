(** Shared direct-[uplcrane] program lowering for authentic foreign
    declarations (v0.8.0 Wave 3A part 2).

    Every frontend scanner (CABOL [FOREIGN-LIBRARY], PasCard [external],
    AdaBasic [DECLARE], CardaLog [:- foreign], Karda ["lib" 2:])
    resolves its declarations to {!decl}s, evaluates its main
    expression/statement sequence against {!call}, and finishes with
    {!finish}. All [ffiOpen]/[ffiSym] hoisting, [ffiCall] term
    construction, CIF marshaling and target gating live here (via
    {!Foreign_ffi}); frontends never hand-roll per-language marshalling.
    Programs with no foreign declaration never enter this module, so
    the Cardano V3 routes are untouched. *)

open Cabol_uplc.Uplc_ast

type decl = {
  d_name : string; (** Frontend-visible callable name. *)
  d_lib : string; (** Library path; [""] is the process image (libc/libm). *)
  d_symbol : string; (** Exported C symbol. *)
  d_cif : Foreign_ffi.cif;
}

val effective_target :
  cfg_target:Backend_config.target ->
  in_source:Backend_config.target option ->
  Backend_config.target
(** An explicit uplcrane CLI/config target wins; otherwise the
    in-source selector; otherwise the config target (Cardano). *)

val loc_of_line : filename:string -> int -> Diagnostic.loc

val line_at : string -> int -> int
(** 1-based line number of a byte offset. *)

val diag :
  language_id:string ->
  filename:string ->
  line:int ->
  code:string ->
  string ->
  Diagnostic.t

val guard_target :
  language_id:string ->
  filename:string ->
  line:int ->
  Backend_config.target ->
  (unit, Diagnostic.t) result
(** [FFI-E4001] unless [target] is uplcrane. *)

val check_decl :
  language_id:string ->
  filename:string ->
  line:int ->
  Backend_config.target ->
  decl ->
  (unit, Diagnostic.t) result
(** [Foreign_ffi.validate_cif] as a diagnostic ([FFI-E4001] wrong
    target, [FFI-E4005] variadic on [Uplcrane_v1], [FFI-E4006]
    callbacks, [FFI-E4007] unsupported widths on [Uplcrane_v1]). *)

type ctx

val make_ctx : decl list -> ctx

val find_decl : ctx -> string -> decl option
(** Lookup by frontend name, case-insensitive. *)

val call : ctx -> decl -> term list -> term
(** Build a [Foreign_ffi.ffi_call_term] over Data-valued [args] and
    unwrap the [Data] result for the frontend: integer/float/bool/
    pointer returns become plain Integer terms ([unIData]); string
    and struct returns stay Data terms; [void] discards to unit.
    Records the declaration as reachable for {!finish} hoisting. *)

val data_int : term -> term
val data_bytes : string -> term
val data_bytes_term : term -> term

val data_arg : Foreign_ffi.ffi_ty -> term -> term
(* Wrap one frontend argument term (Integer/ByteString/Data) as the
   Data value the CIF type expects: [BData] for [cstr] /
   [nullable_cstr], struct Data passed through unchanged, [IData]
   otherwise. *)
val int_term : Z.t -> term
val bytes_term : string -> term

val finish :
  ?config:Backend_config.t ->
  target:Backend_config.target ->
  language_id:string ->
  ctx ->
  term ->
  Compile.compile_outcome
(** Wrap [body] in the reachability-filtered [ffiOpen]/[ffiSym]
    prologue ([Foreign_ffi.hoisted_symbols] +
    [prologue_bindings_named]) and emit gated UPLC artifacts.
    Declarations never called never [dlopen]. *)

val outcome_error : Diagnostic.t list -> Compile.compile_outcome

(** {1 Text scan helpers shared by the frontend scanners} *)

val find_ci_from : string -> int -> string -> int
(** Index of [needle] in [haystack] from [from], case-insensitive;
    [-1] when absent. *)

val contains_ci : string -> string -> bool

val split_top_level : char -> string -> string list
(** Split on [sep] at bracket depth zero, respecting ["..."] and
    ['...'] quotes. Brackets tracked: [( [ {]. *)
