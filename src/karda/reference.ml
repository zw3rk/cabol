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

type environment = (string list * runtime) list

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

let point =
  {
    Syntax.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 };
  }

let path_string path = String.concat "." path

let scalar_string value = Scalar (String value)
let scalar_integer value = Scalar (Integer value)
let scalar_boolean value = Scalar (Boolean value)
let scalar_address value = Scalar (Address value)
let scalar_value value = Scalar (Value value)
let scalar_payment_key_hash value = Scalar (Payment_key_hash value)

let array ~element ~axis payload = Array { element; axis; payload }

let empty_environment = []

let error ?(span = point) code message = Error { code; span; message }

let duplicate path =
  error "KARD-E2106"
    (Printf.sprintf "duplicate runtime projection `%s`" (path_string path))

let add environment ~path value =
  if List.exists (fun (existing, _) -> existing = path) environment then
    duplicate path
  else Ok ((path, value) :: environment)

let of_bindings bindings =
  List.fold_left
    (fun accumulated (path, value) ->
      match accumulated with
      | Error _ as error -> error
      | Ok environment -> add environment ~path value)
    (Ok empty_environment) bindings

let default_environment ?(values = []) ?(addresses = []) ?(signers = [])
    ?(quantities = []) () =
  of_bindings
    [
      ( [ "tx"; "outputs"; "value" ],
        array ~element:Typed.Value ~axis:Typed.Output
          (List.map (fun value -> Value value) values) );
      ( [ "tx"; "outputs"; "address" ],
        array ~element:Typed.Address ~axis:Typed.Output
          (List.map (fun value -> Address value) addresses) );
      ( [ "tx"; "signatories" ],
        array ~element:Typed.Payment_key_hash ~axis:Typed.Signer
          (List.map (fun value -> Payment_key_hash value) signers) );
      ( [ "tx"; "mint"; "quantity" ],
        array ~element:Typed.Integer ~axis:Typed.Asset
          (List.map (fun value -> Integer value) quantities) );
    ]

let find path environment =
  match List.find_opt (fun (candidate, _) -> candidate = path) environment with
  | Some (_, value) -> Some value
  | None -> None

let fail_at (expression : Syntax.expr Syntax.located) code message =
  Error { code; span = expression.Syntax.span; message }

let string_of_scalar = function
  | String value -> Printf.sprintf "%S" value
  | Integer value -> Z.to_string value
  | Boolean value -> string_of_bool value
  | Address address ->
      let string_of_payment
          (credential : Cabol_kernel.Credential.payment_credential) =
        match credential with
        | Cabol_kernel.Credential.PubKey hash ->
            Printf.sprintf "PubKey(%S)"
              (Cabol_kernel.Types.Pub_key_hash.to_string hash)
        | Cabol_kernel.Credential.Script hash ->
            Printf.sprintf "Script(%S)"
              (Cabol_kernel.Types.Script_hash.to_string hash)
      in
      let string_of_stake = function
        | None -> "None"
        | Some (Cabol_kernel.Credential.PubKey hash) ->
            Printf.sprintf "Some(PubKey(%S))"
              (Cabol_kernel.Types.Pub_key_hash.to_string hash)
        | Some (Cabol_kernel.Credential.Script hash) ->
            Printf.sprintf "Some(Script(%S))"
              (Cabol_kernel.Types.Script_hash.to_string hash)
      in
      Printf.sprintf "Address(payment=%s; stake=%s; network=%s)"
        (string_of_payment address.payment)
        (string_of_stake address.stake)
        (Option.fold ~none:"None" ~some:(fun network ->
             Printf.sprintf "Some(%d)" network) address.network)
  | Value value -> Cabol_kernel.Value.to_string value
  | Payment_key_hash hash ->
      Printf.sprintf "%S"
        (Cabol_kernel.Types.Pub_key_hash.to_string hash)

let string_of_array array =
  Printf.sprintf "Array(%s[%s], cardinality=%d, payload=[%s])"
    (Typed.string_of_element_type array.element)
    (Typed.string_of_axis array.axis)
    (List.length array.payload)
    (String.concat "; " (List.map string_of_scalar array.payload))

let string_of_runtime = function
  | Scalar scalar -> Printf.sprintf "Scalar(%s)" (string_of_scalar scalar)
  | Array array -> string_of_array array

let scalar_matches element = function
  | String _ -> element = Typed.String
  | Integer _ -> element = Typed.Integer
  | Boolean _ -> element = Typed.Boolean
  | Address _ -> element = Typed.Address
  | Value _ -> element = Typed.Value
  | Payment_key_hash _ -> element = Typed.Payment_key_hash

let validate_array expression expected_element expected_axis array =
  if array.element <> expected_element then
    fail_at expression "KARD-E2103"
      (Printf.sprintf "runtime element tag %s does not match checked %s"
         (Typed.string_of_element_type array.element)
         (Typed.string_of_element_type expected_element))
  else if array.axis <> expected_axis then
    fail_at expression "KARD-E2104"
      (Printf.sprintf "runtime axis %s does not match checked axis %s"
         (Typed.string_of_axis array.axis)
         (Typed.string_of_axis expected_axis))
  else if List.exists (fun value -> not (scalar_matches expected_element value))
             array.payload
  then
    fail_at expression "KARD-E2103"
      "runtime array payload does not match its declared element tag"
  else Ok ()

type cardinality_state = (Typed.axis * int) list

let checked_projection expression element expected_axis environment
    (cardinalities : cardinality_state) =
  let path = match expression.Syntax.node with
    | Syntax.Projection path -> path
    | _ -> []
  in
  match find path environment with
  | None ->
      fail_at expression "KARD-E2101"
        (Printf.sprintf "missing runtime projection `%s`" (path_string path))
  | Some (Scalar _) ->
      fail_at expression "KARD-E2102"
        (Printf.sprintf "projection `%s` requires an array, got scalar"
           (path_string path))
  | Some (Array array) ->
      let validation =
        match expected_axis with
        | Some axis -> validate_array expression element axis array
        | None when array.element <> element ->
            fail_at expression "KARD-E2103"
              (Printf.sprintf "runtime element tag %s does not match checked %s"
                 (Typed.string_of_element_type array.element)
                 (Typed.string_of_element_type element))
        | None -> Ok ()
      in
      (match validation with
       | Error _ as error -> error
       | Ok () ->
           (match List.find_opt (fun (candidate, _) -> candidate = array.axis)
                    cardinalities with
            | Some (_, cardinality) when cardinality <> List.length array.payload ->
                fail_at expression "KARD-E2105"
                  (Printf.sprintf
                     "axis %s has cardinality %d, later projection has %d"
                     (Typed.string_of_axis array.axis) cardinality
                     (List.length array.payload))
            | Some _ -> Ok (Array array, cardinalities)
            | None ->
                Ok
                  ( Array array,
                    (array.axis, List.length array.payload) :: cardinalities )))

let rec eval checked environment (cardinalities : cardinality_state) =
  match checked.Typed.form, checked.Typed.typ with
  | Typed.Checked_string_literal value, Typed.Scalar Typed.String ->
      Ok (Scalar (String value), cardinalities)
  | Typed.Checked_projection, Typed.Array (element, axis) ->
      checked_projection checked.source element (Some axis) environment
       cardinalities
  | Typed.Checked_reduction (Syntax.Sum, operand), Typed.Scalar Typed.Integer ->
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Array array, cardinalities) ->
          Ok
            ( Scalar
                (Integer
                   (List.fold_left
                      (fun total -> function
                        | Integer value -> Z.add total value
                        | _ -> total)
                      Z.zero array.payload)),
              cardinalities )
       | Ok (runtime, _) ->
          fail_at operand.source "KARD-E2102"
            (Printf.sprintf "integer reduction got %s"
               (string_of_runtime runtime)))
  | Typed.Checked_reduction (Syntax.Sum, operand), Typed.Scalar Typed.Value ->
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Array array, cardinalities) ->
          Ok
            ( Scalar
                (Value
                   (List.fold_left
                      (fun total -> function
                        | Value value -> Cabol_kernel.Value.add total value
                        | _ -> total)
                      Cabol_kernel.Value.zero array.payload)),
              cardinalities )
       | Ok (runtime, _) ->
          fail_at operand.source "KARD-E2102"
            (Printf.sprintf "value reduction got %s"
               (string_of_runtime runtime)))
  | Typed.Checked_membership (literal, projection), Typed.Scalar Typed.Boolean ->
      (match eval literal environment cardinalities with
       | Error _ as error -> error
       | Ok (Scalar (String needle), cardinalities) ->
          (match eval projection environment cardinalities with
           | Error _ as error -> error
           | Ok (Array array, cardinalities) ->
               Ok
                 ( Scalar
                     (Boolean
                        (List.exists
                           (function
                             | Payment_key_hash hash ->
                                 Cabol_kernel.Types.Pub_key_hash.to_string hash
                                 = needle
                             | _ -> false)
                           array.payload)),
                   cardinalities )
           | Ok (runtime, _) ->
               fail_at projection.source "KARD-E2102"
                 (Printf.sprintf "membership projection got %s"
                    (string_of_runtime runtime)))
       | Ok (runtime, _) ->
          fail_at literal.source "KARD-E2107"
            (Printf.sprintf "checked membership literal evaluated to %s"
               (string_of_runtime runtime)))
  | _ ->
      fail_at checked.source "KARD-E2107"
       "inconsistent checked expression form"

let eval_checked_expr environment checked =
  match eval checked environment [] with
  | Error _ as error -> error
  | Ok (runtime, _) -> Ok runtime

let eval_checked_program environment program =
  let rec loop results cardinalities = function
    | [] -> Ok (List.rev results)
    | binding :: rest ->
       (match
          eval binding.Typed.value environment cardinalities
        with
        | Error _ as error -> error
        | Ok (value, cardinalities) ->
            loop
              ({ name = binding.Typed.source_binding.Syntax.node.name.Syntax.node;
                 value }
              :: results)
              cardinalities
              rest)
  in
  loop [] [] program

let string_of_error error =
  Printf.sprintf "%s %s: %s" error.code
    (Syntax.string_of_span error.span) error.message
