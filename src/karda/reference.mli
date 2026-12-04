(** Pure reference evaluator for checked Karda expressions. *)

type scalar =
  | String of string
  | Integer of Z.t
  | Boolean of bool
  | Address of Cabol_kernel.Credential.address
  | Value of Cabol_kernel.Value.t
  | Lovelace of Cabol_kernel.Types.Lovelace.t
  | Posix_time of Cabol_kernel.Types.Posix_time.t
  | Payment_key_hash of Cabol_kernel.Types.Pub_key_hash.t

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type array = {
  element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
  payload : scalar list;
}

type option_array = {
  element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
  payload : scalar option list;
}

type keyed_array = {
  key_element : Typed.element_type;
  value_element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
  entries : (scalar * scalar) list;
}

type runtime =
  | Scalar of scalar
  | Option of scalar option
  | Array of array
  | Option_array of option_array
  | Keyed of keyed_array

type missing_policy =
  | Return_option
  | Use_default of scalar

type environment

type evaluated_binding = {
  name : string;
  value : runtime;
}

type result = evaluated_binding list

type decision =
  | Accepted
  | Rejected of { message : string; span : Syntax.span }

type program_result = {
  bindings : result;
  decision : decision;
}

val scalar_string : string -> runtime
val scalar_integer : Z.t -> runtime
val scalar_boolean : bool -> runtime
val scalar_address : Cabol_kernel.Credential.address -> runtime
val scalar_value : Cabol_kernel.Value.t -> runtime
(* Nominal fixture scalars remain signed and unbounded at this pure layer. *)
val scalar_lovelace : Cabol_kernel.Types.Lovelace.t -> runtime
val scalar_posix_time : Cabol_kernel.Types.Posix_time.t -> runtime
val scalar_payment_key_hash : Cabol_kernel.Types.Pub_key_hash.t -> runtime

val string_of_scalar : scalar -> string
val scalar_equal : scalar -> scalar -> bool
val string_of_runtime : runtime -> string

val array :
  element:Typed.element_type ->
  axis:Typed.axis ->
  scalar list ->
  runtime

val bounded_array :
  element:Typed.element_type ->
  axis:Typed.axis ->
  bound:Typed.bound ->
  scalar list ->
  (runtime, error) Stdlib.result

val mask :
  source:array ->
  scalar list ->
  (runtime, error) Stdlib.result

val keyed_array :
  key_element:Typed.element_type ->
  value_element:Typed.element_type ->
  axis:Typed.axis ->
  bound:Typed.bound ->
  (scalar * scalar) list ->
  (keyed_array, error) Stdlib.result

val lookup_scalar :
  keyed_array ->
  scalar ->
  missing_policy ->
  (runtime, error) Stdlib.result

val lookup_vector :
  keyed_array ->
  array ->
  missing_policy ->
  (runtime, error) Stdlib.result

val align :
  keyed_array ->
  array ->
  missing_policy ->
  (runtime, error) Stdlib.result

val empty_environment : environment

val of_bindings :
  (string list * runtime) list -> (environment, error) Stdlib.result

val add :
  environment -> path:string list -> runtime -> (environment, error) Stdlib.result

val default_environment :
  ?values:Cabol_kernel.Value.t list ->
  ?addresses:Cabol_kernel.Credential.address list ->
  ?signers:Cabol_kernel.Types.Pub_key_hash.t list ->
  ?quantities:Z.t list ->
  unit ->
  (environment, error) Stdlib.result

(* [credential'] yields an option array: public-key addresses become [Some]
   credentials and script addresses become [None].  [source where mask]
   preserves source order and its bound remains an upper bound, not the exact
   cardinality of the selected payload. *)
val eval_checked_expr :
  environment ->
  Typed.checked_expr ->
  (runtime, error) Stdlib.result

val eval_checked_program :
  environment ->
  Typed.checked_program ->
  (result, error) Stdlib.result

val eval_checked_program_result :
  environment ->
  Typed.checked_program ->
  (program_result, error) Stdlib.result

val string_of_error : error -> string
