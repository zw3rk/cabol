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

(** Nested residual [Let] inject from pre-projected integer bindings. *)
val inject_int_bindings : (string * int) list -> Ast.program -> Ast.program

(** Constr integer field via [Cabol_kernel.Data_project.field_int]. *)
val project_field_int :
  Cabol_uplc.Uplc_ast.data -> index:int -> (int, string) result

(** Project [(name, constr_index)] integer fields from Constr Data. *)
val project_int_bindings :
  Cabol_uplc.Uplc_ast.data ->
  (string * int) list ->
  ((string * int) list, string) result

(** Variant payload path: [when Claim(amount)] residual inject from Constr. *)
val inject_from_constr_fields :
  fields:(string * int) list ->
  Cabol_uplc.Uplc_ast.data ->
  Ast.program ->
  (Ast.program, string) result

(** Schema product Constr → decode → int Let inject. *)
val inject_from_data :
  Ast.schema_decl ->
  Cabol_uplc.Uplc_ast.data ->
  Ast.program ->
  (Ast.program, string) result

val encode_or_fail : Ast.schema_decl -> value_map -> Cabol_uplc.Uplc_ast.data

(** Canonical VestingDatum layout used by C01/C03 examples. *)
val vesting_datum_schema : Ast.schema_decl

val vesting_datum_values :
  beneficiary:string -> deadline_ms:int -> value_map

(** [Constr tag [I …]] helper for payload-field inject tests. *)
val constr_int_payload : tag:int -> int list -> Cabol_uplc.Uplc_ast.data

(** [Constr outer_tag [inner; I …outer_tail]] for nested Constr fixtures. *)
val constr_nested :
  outer_tag:int ->
  inner:Cabol_uplc.Uplc_ast.data ->
  ?outer_tail:int list ->
  unit ->
  Cabol_uplc.Uplc_ast.data

(** Nested Constr walk via [Data_project.field_at] then leaf [field_int].
    [path] is 0-based field indices from the root (non-empty). *)
val project_path_int :
  Cabol_uplc.Uplc_ast.data -> path:int list -> (int, string) result

(** Project [(name, path)] integer bindings from nested Constr Data. *)
val project_path_bindings :
  Cabol_uplc.Uplc_ast.data ->
  (string * int list) list ->
  ((string * int) list, string) result

(** Nested Constr residual inject: path-project fields → [Let]s. *)
val inject_from_nested_paths :
  fields:(string * int list) list ->
  Cabol_uplc.Uplc_ast.data ->
  Ast.program ->
  (Ast.program, string) result
