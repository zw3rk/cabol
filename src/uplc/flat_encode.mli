(** Bit-exact flat encoder for closed named UPLC terms (lane 43, F3).

    Implements the Plutus flat codec bit-for-bit; the lane-43 pass
    uses it to verify that every take strictly shrinks the real
    encoded bytes. *)

(** Encode a closed term (no version header, no final pad): [None] on
    free/de Bruijn names or unrepresentable constants. *)
val encode_term : Uplc_ast.term -> bytes option

(** Encode a whole program: three naturals, the term, then the
    trailing filler. Byte lengths from this entry point are directly
    comparable with [pluc --output-format flat]. *)
val encode_program : int * int * int -> Uplc_ast.term -> bytes option

(** Exact bits for a closed term starting on a byte boundary, including
    internal alignment but excluding version and trailing filler. *)
val term_bits : Uplc_ast.term -> int option
