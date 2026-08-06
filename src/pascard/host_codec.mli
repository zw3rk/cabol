(** PASC-1 host schema decoder/encoder reference for fixtures.

    Product layout: [Constr 0 [f0; f1; …]] in schema declaration order
    (KERN-007a). Fixture/reference only — not full CEK, no CPS field select. *)

type field_value =
  | VInt of int
  | VBytes of string
  | VBool of bool

(** Named field values (lookup by name; encode uses schema order). *)
type value_map = (string * field_value) list

val encode :
  Ast.schema_decl -> value_map -> (Cabol_uplc.Uplc_ast.data, string) result

val decode :
  Ast.schema_decl -> Cabol_uplc.Uplc_ast.data -> (value_map, string) result

val roundtrip_ok : Ast.schema_decl -> value_map -> bool

val equal_value : field_value -> field_value -> bool
val equal_map : value_map -> value_map -> bool

(** Integer-like bindings for [Let] inject ([VBool] → 0/1; bytes omitted). *)
val to_int_bindings : value_map -> (string * int) list

val inject_lets : value_map -> Ast.program -> Ast.program

val encode_or_fail : Ast.schema_decl -> value_map -> Cabol_uplc.Uplc_ast.data

(** Canonical VestingDatum layout used by C01/C03 examples. *)
val vesting_datum_schema : Ast.schema_decl

val vesting_datum_values :
  beneficiary:string -> deadline_ms:int -> value_map
