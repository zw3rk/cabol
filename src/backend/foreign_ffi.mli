(** Foreign C FFI substrate for the [uplcrane-v1] / [uplcrane-v1-ext]
    targets (spec sections 3.4-3.5). Lives in [cabol.backend], NOT
    [cabol.kernel]: the kernel stays the pure Cardano V3 semantic
    model. No C runtime shim is generated. *)

open Cabol_uplc.Uplc_ast

(** {1 Foreign types} *)

type ffi_ty =
  | Ffi_void
  | Ffi_bool
  | Ffi_i8
  | Ffi_u8
  | Ffi_i16
  | Ffi_u16
  | Ffi_i32
  | Ffi_u32
  | Ffi_i64
  | Ffi_u64
  | Ffi_size_t
  | Ffi_f32 (** IEEE bits as Integer Data; CIF [F]. *)
  | Ffi_f64 (** IEEE bits as Integer Data; CIF [D]. *)
  | Ffi_f32_int (** Integer-to-f32 conversion; CIF [f]. *)
  | Ffi_f64_int (** Integer-to-f64 conversion; CIF [d]. *)
  | Ffi_ptr
  | Ffi_cstr
  | Ffi_nullable_cstr
  | Ffi_struct of string * ffi_ty list
  | Ffi_fn_ptr (** Rejected everywhere (FFI-E4006). *)

val string_of_ffi_ty : ffi_ty -> string

(** {1 CIF signatures} *)

type cif = {
  cif_args : ffi_ty list;
  cif_fixed : int;
      (** Number of fixed (non-variadic) arguments; [<] [List.length
          cif_args] iff [cif_variadic]. *)
  cif_variadic : bool;
  cif_ret : ffi_ty;
}

type abi_error = { code : string; message : string }

val string_of_abi_error : abi_error -> string

val parse_cif : string -> (cif, abi_error) result
(** Parse an uplcrane CIF DSL string ([[<args>]-><ret>], with an
    optional [|] fixed/variadic boundary). *)

val string_of_cif : cif -> string

val cif_char_of_ty : ffi_ty -> char option
val ty_of_cif_char : char -> ffi_ty option

val validate_cif :
  Backend_config.target -> cif -> (unit, abi_error) result
(** Static ABI checks: [FFI-E4001] wrong target, [FFI-E4005] variadic
    on [Uplcrane_v1], [FFI-E4006] callbacks, [FFI-E4007] unsupported
    widths on [Uplcrane_v1]. *)

val check_target :
  Backend_config.target -> (unit, abi_error) result
(** [FFI-E4001] unless the target is [Uplcrane_v1 | Uplcrane_v1_ext]. *)

val allows_builtin : Backend_config.target -> default_fun -> bool
(** Target gate for a builtin: Cardano targets allow no uplcrane
    builtin; [Uplcrane_v1] allows tags 101..110 only;
    [Uplcrane_v1_ext] allows 101..126; [Uplcrane_v2] additionally
    allows tag-127 builtins. *)

val gate_for_target : Backend_config.target -> bool * bool
val gate_for_target_v2 : Backend_config.target -> bool
(** [(allow_upstream, allow_ext)] for the target. *)

val target_rejection : Backend_config.target -> term -> string option
(** [Some message] iff [term] contains a builtin the target forbids. *)

(** {1 Extern declarations and prologue} *)

type extern_decl = { lib : string; symbol : string; cif : cif }

val hoisted_symbols :
  (string * string) list -> extern_decl list -> extern_decl list
(** Reachability filter: keep only declarations whose [(lib, symbol)]
    key is in the reachable set (order preserved, duplicates dropped).
    Keying on the symbol alone dropped a same-named symbol from a
    second library and left its call variable free (wave-5A 3a). *)

val prologue_bindings : extern_decl list -> (name * term) list
(** [(handle, ffiOpen lib)] / [(sym, ffiSym handle sym)] bindings for
    the given (already filtered) declarations; one handle binding per
    distinct library. The declarations are expected
    reachable-filtered by the caller via [hoisted_symbols], so unused
    optional libraries never [dlopen]. *)

val prologue_bindings_named :
  ((string * string) * name) list -> extern_decl list -> (name * term) list
(** Like [prologue_bindings], but each symbol binding uses the
    caller-supplied name keyed by [(lib, symbol)]. Every distinct
    caller name registered for a key is bound (wave-5A 3a). A
    declaration whose key has no entry keeps a fresh name. Lets a
    caller build its call terms first (recording reachability) and
    hoist only the used declarations afterwards, under the very names
    the call terms already reference. *)

val data_list_term : term list -> term
(** Build a UPLC [List Data] term from Data-valued element terms. *)

val ffi_call_term : name -> cif -> term list -> term
(** [ffiCall handle "<cif>" (listData args)] where [args] are
    Data-valued terms and [handle] is the prologue handle variable
    (bound by [prologue_bindings]). *)

(** {1 Struct-by-value marshalling} *)

type field_spec = { f_name : string; f_ty : ffi_ty }

val size_align_of_ty : ffi_ty -> int * int
(** [(size, alignment)] in the little-endian C ABI. *)

val struct_layout : field_spec list -> (int * int) list * int
(** Per-field [(offset, size)] with C alignment padding, plus total
    struct size (padded to the strictest field alignment). *)

val extract_field_term :
  field_spec list -> string -> term -> term
(** Term extracting field [name] from a struct [Data] term (the
    [BData] returned by uplcrane): [unBData], little-endian slicing,
    signedness handling per field type. Raises [Invalid_argument] for
    an unknown field or an unsupported field type. *)

val opaque_passthrough : term -> term
(** Identity: a returned struct [Data] term forwarded unchanged to
    another FFI call (zero-copy [BData] passthrough). *)

(** {1 [uplcrane eval] runner output} *)

val parse_uplcrane_eval_output : string -> (string, string) result
(** Parse stdout of [uplcrane eval]: [Ok(...)] -> [Ok inner],
    [Err(...)] -> [Error inner], anything else [Error]. *)

val uplcrane_exit_status : string -> int
(** 0 iff the output parses as [Ok(...)], else 1. *)
