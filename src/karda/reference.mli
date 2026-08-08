(** Pure reference evaluator for checked Karda expressions. *)

type scalar =
  | String of string
  | Integer of Z.t
  | Boolean of bool
  | Address of Cabol_kernel.Credential.address
  | Value of Cabol_kernel.Value.t
  | Payment_key_hash of Cabol_kernel.Types.Pub_key_hash.t

type array = {
  element : Typed.element_type;
  axis : Typed.axis;
  payload : scalar list;
}

type runtime =
  | Scalar of scalar
  | Array of array

type environment

type evaluated_binding = {
  name : string;
  value : runtime;
}

type result = evaluated_binding list

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

val scalar_string : string -> runtime
val scalar_integer : Z.t -> runtime
val scalar_boolean : bool -> runtime
val scalar_address : Cabol_kernel.Credential.address -> runtime
val scalar_value : Cabol_kernel.Value.t -> runtime
val scalar_payment_key_hash : Cabol_kernel.Types.Pub_key_hash.t -> runtime

val string_of_scalar : scalar -> string
val string_of_runtime : runtime -> string

val array :
  element:Typed.element_type ->
  axis:Typed.axis ->
  scalar list ->
  runtime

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

val eval_checked_expr :
  environment ->
  Typed.checked_expr ->
  (runtime, error) Stdlib.result

val eval_checked_program :
  environment ->
  Typed.checked_program ->
  (result, error) Stdlib.result

val string_of_error : error -> string
