(** Bit-exact flat encoder for closed named UPLC terms (lane 43, F3).

    Implements the Plutus flat codec bit-for-bit; the lane-43 pass
    uses it to verify that every take strictly shrinks the real
    encoded bytes. *)

(** Encode a closed term (no version header, no final pad): [None] on
    free/de Bruijn names or unrepresentable constants. *)
val encode_term_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool ->
  Uplc_ast.term -> bytes option
(** Gated encoder: uplcrane tags 101..110 require
    [allow_uplcrane_ffi], tags 111..126 additionally require
    [allow_uplcrane_ext], tag 127 additionally requires
    [allow_uplcrane_v2] (default false, fail-closed). *)

val encode_term : Uplc_ast.term -> bytes option

(** Encode a whole program: three naturals, the term, then the
    trailing filler. Byte lengths from this entry point are directly
    comparable with [pluc --output-format flat]. *)
val encode_program_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool ->
  int * int * int -> Uplc_ast.term -> bytes option

val encode_program : int * int * int -> Uplc_ast.term -> bytes option

(** Exact bits for a closed term starting on a byte boundary, including
    internal alignment but excluding version and trailing filler. *)
val term_bits_gated :
  ?allow_uplcrane_v2:bool ->
  allow_uplcrane_ffi:bool -> allow_uplcrane_ext:bool ->
  Uplc_ast.term -> int option

val term_bits : Uplc_ast.term -> int option
