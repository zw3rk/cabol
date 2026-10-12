include Reference_scalar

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

let scalar_string value = Scalar (String value)
let scalar_integer value = Scalar (Integer value)
let scalar_boolean value = Scalar (Boolean value)
let scalar_address value = Scalar (Address value)
let scalar_value value = Scalar (Value value)
let scalar_lovelace value = Scalar (Lovelace value)
let scalar_posix_time value = Scalar (Posix_time value)
let scalar_payment_key_hash value = Scalar (Payment_key_hash value)

type missing_policy =
  | Return_option
  | Use_default of scalar

type environment = (string list * runtime) list

type evaluated_binding = {
  name : string;
  value : runtime;
}

type result = evaluated_binding list

type decision =
  | Accepted
  | Rejected of { message : string; span : Syntax.span }

type program_result = { bindings : result; decision : decision }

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

let array ~element ~axis payload =
  Array { element; axis; bound = Typed.Unbounded; payload }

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

let string_of_array (array : array) =
  let bound =
    match array.bound with
    | Typed.Unbounded -> ""
    | bound -> Printf.sprintf ", bound=%s" (Typed.string_of_bound bound)
  in
  Printf.sprintf "Array(%s[%s], cardinality=%d%s, payload=[%s])"
    (Typed.string_of_element_type array.element)
    (Typed.string_of_axis array.axis)
    (List.length array.payload)
    bound
    (String.concat "; " (List.map string_of_scalar array.payload))

let string_of_option_value = function
  | None -> "None"
  | Some value -> Printf.sprintf "Some(%s)" (string_of_scalar value)

let string_of_option_array (array : option_array) =
  let bound =
    match array.bound with
    | Typed.Unbounded -> ""
    | bound -> Printf.sprintf ", bound=%s" (Typed.string_of_bound bound)
  in
  Printf.sprintf "Option_array(Option<%s>[%s], cardinality=%d%s, payload=[%s])"
    (Typed.string_of_element_type array.element)
    (Typed.string_of_axis array.axis)
    (List.length array.payload)
    bound
    (String.concat "; " (List.map string_of_option_value array.payload))

let string_of_runtime = function
  | Scalar scalar -> Printf.sprintf "Scalar(%s)" (string_of_scalar scalar)
  | Option None -> "Option(None)"
  | Option (Some scalar) ->
      Printf.sprintf "Option(Some(%s))" (string_of_scalar scalar)
  | Array array -> string_of_array array
  | Option_array array -> string_of_option_array array
  | Keyed keyed ->
      Printf.sprintf "Keyed(%s -> %s[%s], bound=%s, entries=%d)"
        (Typed.string_of_element_type keyed.key_element)
        (Typed.string_of_element_type keyed.value_element)
        (Typed.string_of_axis keyed.axis)
        (Typed.string_of_bound keyed.bound)
        (List.length keyed.entries)

let check_bound ?(span = point) bound cardinality =
  let maximum, label =
    match bound with
    | Typed.Unbounded -> (None, "unbounded")
    | Typed.Static maximum -> (Some maximum, Typed.string_of_bound bound)
    | Typed.Dynamic { maximum; _ } ->
        (Some maximum, Typed.string_of_bound bound)
  in
  match maximum with
  | None -> Ok ()
  | Some maximum ->
      if Z.sign maximum < 0 then
        error ~span "KARD-E2113"
          (Printf.sprintf "array bound maximum must be non-negative, got %s"
             (Z.to_string maximum))
      else
        let actual = Z.of_int cardinality in
        if Z.leq actual maximum then Ok ()
        else
          error ~span "KARD-E2113"
            (Printf.sprintf
               "array bound %s exceeded: actual cardinality %s, maximum %s"
               label (Z.to_string actual) (Z.to_string maximum))

let bounded_array ~element ~axis ~bound payload =
  match check_bound bound (List.length payload) with
  | Error _ as error -> error
  | Ok () ->
      if List.exists (fun value -> not (scalar_matches element value)) payload then
        error "KARD-E2110"
          "runtime array payload does not match its declared element tag"
      else
        Ok (Array { element; axis; bound; payload })

let mask ~(source : array) masks =
  if List.length masks <> List.length source.payload then
    error "KARD-E2105"
      (Printf.sprintf
         "mask cardinality %d does not match source cardinality %d"
         (List.length masks) (List.length source.payload))
  else if List.exists (fun value -> not (scalar_matches Typed.Boolean value)) masks then
    error "KARD-E2110" "mask payload must contain only Boolean scalars"
  else if List.exists
            (fun value -> not (scalar_matches source.element value))
            source.payload
  then
    error "KARD-E2110"
      "mask source payload does not match its declared element tag"
  else
    match source.bound with
    | Typed.Unbounded ->
        error "KARD-E2113"
          "mask requires a bounded source array"
    | bound ->
        (match check_bound bound (List.length source.payload) with
         | Error _ as error -> error
         | Ok () ->
             Ok
               (Array
                  { element = Typed.Boolean; axis = source.axis; bound;
                    payload = masks }))

let validate_keyed_array (keyed : keyed_array) =
  match check_bound keyed.bound (List.length keyed.entries) with
  | Error _ as error -> error
  | Ok () ->
      let rec validate seen = function
        | [] -> Ok ()
        | (key, value) :: rest ->
            if not (scalar_matches keyed.key_element key) then
              error "KARD-E2109"
                "keyed array key does not match its declared key type"
            else if not (scalar_matches keyed.value_element value) then
              error "KARD-E2110"
                "keyed array value does not match its declared value type"
            else if List.exists (fun existing -> scalar_equal existing key) seen then
              error "KARD-E2111"
                (Printf.sprintf "duplicate keyed array key `%s`"
                   (string_of_scalar key))
            else validate (key :: seen) rest
      in
      validate [] keyed.entries

let keyed_array ~key_element ~value_element ~axis ~bound entries =
  let keyed = { key_element; value_element; axis; bound; entries } in
  match validate_keyed_array keyed with
  | Error _ as error -> error
  | Ok () -> Ok keyed

let lookup_scalar keyed key policy =
  match validate_keyed_array keyed with
  | Error _ as error -> error
  | Ok () ->
      if not (scalar_matches keyed.key_element key) then
        error "KARD-E2109"
          (Printf.sprintf "lookup key type does not match %s"
             (Typed.string_of_element_type keyed.key_element))
      else
        match List.find_opt (fun (candidate, _) -> scalar_equal candidate key)
                keyed.entries with
        | Some (_, value) ->
            (match policy with
             | Return_option -> Ok (Option (Some value))
             | Use_default default ->
                 if not (scalar_matches keyed.value_element default) then
                   error "KARD-E2110"
                     "lookup default does not match keyed array value type"
                 else Ok (Scalar value))
        | None ->
            (match policy with
             | Return_option -> Ok (Option None)
             | Use_default default ->
                 if not (scalar_matches keyed.value_element default) then
                   error "KARD-E2110"
                     "lookup default does not match keyed array value type"
                 else Ok (Scalar default))

let lookup_vector keyed (requested : array) policy =
  match validate_keyed_array keyed with
  | Error _ as error -> error
  | Ok () ->
      if requested.element <> keyed.key_element then
        error "KARD-E2109"
          (Printf.sprintf "lookup key array type %s does not match %s"
             (Typed.string_of_element_type requested.element)
             (Typed.string_of_element_type keyed.key_element))
      else
        match check_bound requested.bound (List.length requested.payload) with
        | Error _ as error -> error
        | Ok () ->
        if List.exists
             (fun key -> not (scalar_matches keyed.key_element key))
             requested.payload
        then
          error "KARD-E2109"
            "lookup key array payload does not match its declared key type"
        else
          let validate_default = function
            | Return_option -> Ok ()
            | Use_default default ->
                if scalar_matches keyed.value_element default then Ok ()
                else
                  error "KARD-E2110"
                    "lookup default does not match keyed array value type"
          in
            (match validate_default policy with
           | Error _ as error -> error
           | Ok () ->
               let find_value key =
                 match
                   List.find_opt
                     (fun (candidate, _) -> scalar_equal candidate key)
                     keyed.entries
                 with
                 | None -> Ok None
                 | Some (_, value) when scalar_matches keyed.value_element value ->
                     Ok (Some value)
                 | Some _ ->
                     error "KARD-E2110"
                       "keyed array value does not match its declared value type"
               in
               match policy with
               | Return_option ->
                   let rec collect values = function
                     | [] ->
                         Ok
                           (Option_array
                              { element = keyed.value_element;
                                axis = requested.axis;
                                bound = requested.bound;
                                payload = List.rev values })
                     | key :: rest ->
                         (match find_value key with
                          | Error _ as error -> error
                          | Ok (Some value) -> collect (Some value :: values) rest
                          | Ok None -> collect (None :: values) rest)
                   in
                   collect [] requested.payload
               | Use_default default ->
                   let rec collect values = function
                     | [] ->
                         Ok
                           (Array
                              { element = keyed.value_element;
                                axis = requested.axis;
                                bound = requested.bound;
                                payload = List.rev values })
                     | key :: rest ->
                         (match find_value key with
                          | Error _ as error -> error
                          | Ok (Some value) -> collect (value :: values) rest
                          | Ok None -> collect (default :: values) rest)
                   in
                   collect [] requested.payload)

let align keyed (requested : array) policy =
  if keyed.axis = requested.axis then lookup_vector keyed requested policy
  else
    error "KARD-E2112"
      (Printf.sprintf "cannot align keyed axis %s with requested axis %s"
         (Typed.string_of_axis keyed.axis)
         (Typed.string_of_axis requested.axis))

let validate_array expression expected_element expected_axis (array : array) =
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

let validate_bound expression expected_bound actual_bound =
  if expected_bound <> actual_bound then
    fail_at expression "KARD-E2112"
      (Printf.sprintf "runtime bound %s does not match checked bound %s"
         (Typed.string_of_bound actual_bound)
         (Typed.string_of_bound expected_bound))
  else Ok ()

type cardinality_state = (Typed.axis * int) list

let checked_projection expression element expected_axis expected_bound environment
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
  | Some (Option _ | Option_array _ | Keyed _) ->
      fail_at expression "KARD-E2102"
        (Printf.sprintf "projection `%s` requires an array"
           (path_string path))
  | Some (Array array) ->
      let validation =
        match expected_axis with
        | Some axis ->
            (match validate_array expression element axis array with
             | Error _ as error -> error
             | Ok () ->
                 (match expected_bound with
                  | None -> Ok ()
                  | Some bound -> validate_bound expression bound array.bound))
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
           (match array.bound with
           | Typed.Unbounded -> Ok ()
           | bound -> check_bound ~span:expression.Syntax.span bound
                        (List.length array.payload))
           |> (function
            | Error _ as error -> error
            | Ok () ->
                (match List.find_opt
                         (fun (candidate, _) -> candidate = array.axis)
                         cardinalities with
                 | Some (_, cardinality)
                   when cardinality <> List.length array.payload ->
                     fail_at expression "KARD-E2105"
                       (Printf.sprintf
                          "axis %s has cardinality %d, later projection has %d"
                          (Typed.string_of_axis array.axis) cardinality
                          (List.length array.payload))
                 | Some _ -> Ok (Array array, cardinalities)
                 | None ->
                     Ok
                       (Array array,
                        (array.axis, List.length array.payload) :: cardinalities))))

let rec eval_core resolve_name checked environment (cardinalities : cardinality_state) =
  let eval = eval_core resolve_name in
  match checked.Typed.form, checked.Typed.typ with
  | Typed.Checked_string_literal value, Typed.Scalar Typed.String ->
      Ok (Scalar (String value), cardinalities)
  | Typed.Checked_integer_literal value, Typed.Scalar Typed.Integer ->
      Ok (Scalar (Integer value), cardinalities)
  | Typed.Checked_name name, _ ->
      resolve_name environment name checked.source cardinalities
  | Typed.Checked_array_literal values, Typed.Shaped_array (element, shape) ->
      let rec collect payload cards = function
        | [] ->
            (match bounded_array ~element ~axis:shape.axis ~bound:shape.bound
                     (List.rev payload) with
             | Ok value -> Ok (value, cards)
             | Error error -> Error { error with span = checked.source.Syntax.span })
        | value :: rest ->
            (match eval value environment cards with
             | Error _ as error -> error
             | Ok (Scalar scalar, cards) -> collect (scalar :: payload) cards rest
             | Ok (runtime, _) ->
                 fail_at value.source "KARD-E2107"
                   (Printf.sprintf "array literal element evaluated to %s"
                      (string_of_runtime runtime)))
      in
      collect [] cardinalities values
  | Typed.Checked_lovelace_of operand, Typed.Scalar Typed.Lovelace ->
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Scalar (Value value), cards) ->
           Ok (Scalar (Lovelace (Cabol_kernel.Value.lovelace value)), cards)
       | Ok (Scalar scalar, _) ->
           fail_at operand.source "KARD-E2103"
             (Printf.sprintf "lovelace' operand got %s"
                (string_of_scalar scalar))
       | Ok (runtime, _) ->
           fail_at operand.source "KARD-E2102"
             (Printf.sprintf "lovelace' operand got %s"
                (string_of_runtime runtime)))
  | Typed.Checked_int_each operand, (Typed.Array (Integer, _) |
                                     Typed.Shaped_array (Integer, _)) ->
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Array source, cards) ->
           let rec convert acc = function
             | [] -> Ok (List.rev acc)
             | Boolean value :: rest ->
                 convert (Integer (if value then Z.one else Z.zero) :: acc) rest
             | malformed :: _ ->
                 fail_at operand.source "KARD-E2103"
                   (Printf.sprintf
                      "int' runtime payload contains %s instead of Boolean"
                      (string_of_scalar malformed))
           in
           (match convert [] source.payload with
            | Error _ as error -> error
            | Ok payload -> Ok (Array { source with element = Typed.Integer; payload }, cards))
       | Ok (runtime, _) ->
           fail_at operand.source "KARD-E2102"
             (Printf.sprintf "int' operand got %s" (string_of_runtime runtime)))
  | Typed.Checked_credential_each operand,
      Typed.Option_array (Typed.Payment_key_hash, _) ->
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Array array, cards) ->
           (match validate_array operand.source Typed.Address Typed.Output array with
            | Error _ as error -> error
            | Ok () ->
                let bound_result =
                  match operand.typ with
                  | Typed.Shaped_array (_, shape)
                    when shape.bound = array.bound -> Ok ()
                  | Typed.Shaped_array (_, _) ->
                      fail_at operand.source "KARD-E2112"
                        "credential' runtime bound does not match checked bound"
                  | _ -> Ok ()
                in
                (match bound_result with
                 | Error _ as error -> error
                 | Ok () ->
                     let rec collect acc = function
                       | [] -> Ok (List.rev acc)
                       | Address address :: rest ->
                           let credential =
                             match address.Cabol_kernel.Credential.payment with
                             | Cabol_kernel.Credential.PubKey hash ->
                                 Some (Payment_key_hash hash)
                             | Cabol_kernel.Credential.Script _ -> None
                           in
                           collect (credential :: acc) rest
                       | _ ->
                           fail_at operand.source "KARD-E2103"
                             "credential' runtime payload contains a malformed Address cell"
                     in
                     (match collect [] array.payload with
                      | Error _ as error -> error
                      | Ok payload ->
                          Ok (Option_array
                                { element = Payment_key_hash; axis = array.axis;
                                  bound = array.bound; payload }, cards))))
       | Ok (runtime, _) ->
           fail_at operand.source "KARD-E2301"
            (Printf.sprintf "credential' operand got %s"
               (string_of_runtime runtime)))
  | Typed.Checked_equality_each (left, right), Typed.Scalar Boolean ->
      (match eval left environment cardinalities,
             eval right environment cardinalities with
       | Ok (Scalar left, _), Ok (Scalar right, _) ->
           fail_at checked.source "KARD-E2304"
             (Printf.sprintf "equality does not accept scalar operands (%s, %s)"
                (string_of_scalar left) (string_of_scalar right))
       | Error error, _ | _, Error error -> Error error
       | Ok (left, _), Ok (right, _) ->
           fail_at checked.source "KARD-E2304"
             (Printf.sprintf "equality got %s and %s"
                (string_of_runtime left) (string_of_runtime right)))
  | Typed.Checked_equality_each (left, right),
      Typed.Shaped_array (Boolean, _shape) ->
      (* Evaluate operands left to right and thread the accumulated
         cardinality constraints through both, as [Checked_greater_equal]
         does, so an operand that resolves an axis cannot drop or restart
         the cardinality recorded by the other (DEF-J-07). *)
      (match eval left environment cardinalities with
       | Error error -> Error error
       | Ok (left_value, cards) ->
           (match eval right environment cards with
            | Error error -> Error error
            | Ok (right_value, final_cards) ->
                (match left_value, right_value with
                 | Option_array vector, Scalar scalar ->
                     if vector.axis <> Typed.Output then
                       fail_at left.source "KARD-E2104" "equality vector must use Output axis"
                     else if vector.element <> Typed.Payment_key_hash then
                       fail_at left.source "KARD-E2103" "option array element type mismatch"
                     else
                       let expected_bound =
                         match left.typ with
                         | Typed.Option_array (_, shape) -> Some shape.bound
                         | _ -> None
                       in
                       if Some vector.bound <> expected_bound then
                         fail_at left.source "KARD-E2112" "option array bound mismatch"
                       else
                         (match List.find_opt
                                  (function
                                   | Some value ->
                                       not (scalar_matches vector.element value)
                                   | None -> false)
                                  vector.payload with
                          | Some (Some value) ->
                              fail_at left.source "KARD-E2103"
                                (Printf.sprintf "option array payload contains %s"
                                   (string_of_scalar value))
                          | Some None ->
                              fail_at left.source "KARD-E2103"
                                "option array payload contains malformed None"
                          | None ->
                              let payload =
                                List.map
                                  (function
                                   | None -> Boolean false
                                   | Some value -> Boolean (scalar_equal value scalar))
                                  vector.payload
                              in
                              Ok (Array { element = Boolean; axis = vector.axis;
                                          bound = vector.bound; payload },
                                   final_cards))
                 | Array vector, Scalar scalar ->
                     if vector.axis <> Typed.Output then
                       fail_at left.source "KARD-E2104" "equality vector must use Output axis"
                     else
                       let expected =
                         match left.typ with
                         | Typed.Shaped_array (element, _) -> element
                         | _ -> Typed.Boolean
                       in
                       let expected_bound =
                         match left.typ with
                         | Typed.Shaped_array (_, shape) -> Some shape.bound
                         | _ -> None
                       in
                       if vector.element <> expected then
                         fail_at left.source "KARD-E2103" "array element type mismatch"
                       else if Some vector.bound <> expected_bound then
                         fail_at left.source "KARD-E2112" "array bound mismatch"
                       else
                         (match List.find_opt
                                  (fun value -> not (scalar_matches expected value))
                                  vector.payload with
                          | Some value ->
                              fail_at left.source "KARD-E2103"
                                (Printf.sprintf "array payload contains %s"
                                   (string_of_scalar value))
                          | None ->
                              Ok (Array { element = Boolean; axis = vector.axis;
                                          bound = vector.bound;
                                          payload = List.map
                                            (fun v -> Boolean (scalar_equal v scalar))
                                            vector.payload }, final_cards))
                 | left, right ->
                     fail_at checked.source "KARD-E2304"
                      (Printf.sprintf "equality got %s and %s"
                         (string_of_runtime left) (string_of_runtime right)))))
  | Typed.Checked_equality (left, right), Typed.Scalar Boolean ->
      (match eval left environment cardinalities,
             eval right environment cardinalities with
       | Error error, _ | _, Error error -> Error error
       | Ok (Scalar left, cards), Ok (Scalar right, _) ->
           Ok (Scalar (Boolean (scalar_equal left right)), cards)
       | Ok (left, _), Ok (right, _) ->
           fail_at checked.source "KARD-E2304"
             (Printf.sprintf "scalar equality got %s and %s"
                (string_of_runtime left) (string_of_runtime right)))
  | Typed.Checked_mask_where (source, mask),
      Typed.Shaped_array (Value, shape) ->
      (* Same left-to-right cardinality threading as [Checked_greater_equal]
         (DEF-J-07): the mask is evaluated against the cardinalities the
         source recorded, so a second projection of the same axis cannot
         silently disagree with the first. *)
      (match eval source environment cardinalities with
       | Error error -> Error error
       | Ok (source_value, cards) ->
           (match eval mask environment cards with
            | Error error -> Error error
            | Ok (mask_value, final_cards) ->
                (match source_value, mask_value with
                 | Array source_array, Array mask_array ->
                     let validate array element expression =
                      match validate_array expression element shape.axis array with
                      | Error _ as error -> error
                      | Ok () -> validate_bound expression shape.bound array.bound
                     in
                     (match validate source_array Typed.Value source.Typed.source,
                           validate mask_array Typed.Boolean mask.Typed.source with
                      | Error error, _ | _, Error error -> Error error
                      | Ok (), Ok () when
                         List.length source_array.payload
                         <> List.length mask_array.payload ->
                       fail_at checked.source "KARD-E2305" "where mask cardinality mismatch"
                      | Ok (), Ok () ->
                       let rec filter acc values masks =
                         match values, masks with
                         | [], [] -> Ok (List.rev acc)
                         | value :: values, Boolean keep :: masks ->
                             filter (if keep then value :: acc else acc) values masks
                         | _ -> fail_at checked.source "KARD-E2305"
                                 "where mask payload contains a non-Boolean"
                       in
                       (match filter [] source_array.payload mask_array.payload with
                        | Error _ as error -> error
                        | Ok payload ->
                            Ok (Array { source_array with axis = shape.axis;
                                        bound = shape.bound;
                                        payload }, final_cards)))
                 | left, right ->
                     fail_at checked.source "KARD-E2305"
                      (Printf.sprintf "where got %s and %s"
                         (string_of_runtime left) (string_of_runtime right)))))
  | Typed.Checked_projection, Typed.Scalar element ->
      let path =
        match checked.source.Syntax.node with
        | Syntax.Projection path -> path
        | _ -> []
      in
      (match find path environment with
       | Some (Scalar scalar) when scalar_matches element scalar ->
           Ok (Scalar scalar, cardinalities)
       | Some (Scalar _) ->
           fail_at checked.source "KARD-E2103" "runtime scalar tag does not match checked type"
       | Some _ -> fail_at checked.source "KARD-E2102"
                    "scalar projection requires a scalar runtime value"
       | None -> fail_at checked.source "KARD-E2101"
                    (Printf.sprintf "missing runtime projection `%s`" (path_string path)))
  | Typed.Checked_projection, Typed.Array (element, axis) ->
      checked_projection checked.source element (Some axis) None environment
       cardinalities
  | Typed.Checked_projection, Typed.Shaped_array (element, shape) ->
      checked_projection checked.source element (Some shape.axis) (Some shape.bound) environment
       cardinalities
  | Typed.Checked_lookup (source, key, default), result_type ->
      let source_path =
        match source.Typed.source.Syntax.node with
        | Syntax.Projection path -> path
        | _ -> []
      in
      (match find source_path environment with
       | Some (Keyed keyed) ->
           (match eval key environment cardinalities with
            | Error _ as error -> error
            | Ok (Array requested, cardinalities) ->
                let shape =
                  match result_type with
                  | Typed.Option_array (_, shape)
                  | Typed.Shaped_array (_, shape) -> shape
                  | _ -> { Typed.axis = requested.axis; bound = Typed.Unbounded }
                in
                let validate_source =
                  match source.Typed.typ with
                  | Typed.Keyed_array
                      (expected_key, expected_value, source_shape) ->
                      if keyed.key_element <> expected_key then
                        fail_at source.Typed.source "KARD-E2109"
                          "runtime keyed source key tag does not match checked type"
                      else if keyed.value_element <> expected_value then
                        fail_at source.Typed.source "KARD-E2110"
                          "runtime keyed source value tag does not match checked type"
                      else if keyed.axis <> source_shape.axis then
                        fail_at source.Typed.source "KARD-E2112"
                          "runtime keyed source axis does not match checked axis"
                      else if keyed.bound <> source_shape.bound then
                        fail_at source.Typed.source "KARD-E2112"
                          "runtime keyed source bound does not match checked bound"
                      else
                        (match validate_keyed_array keyed with
                         | Ok () -> Ok ()
                         | Error error ->
                             Error
                               { error with span = source.Typed.source.Syntax.span })
                  | _ -> Ok ()
                in
                (match validate_source with
                 | Error _ as error -> error
                 | Ok () ->
                   if requested.axis <> shape.axis then
                     fail_at key.Typed.source "KARD-E2112"
                       "runtime requested axis does not match checked axis"
                   else if requested.bound <> shape.bound then
                     fail_at key.Typed.source "KARD-E2112"
                       "runtime requested bound does not match checked bound"
                   else
                let evaluate policy =
                  match lookup_vector keyed requested policy with
                  | Error _ as error -> error
                  | Ok value -> Ok (value, cardinalities)
                in
                (match default with
                 | None -> evaluate Return_option
                 | Some default ->
                     (match eval default environment cardinalities with
                      | Error _ as error -> error
                      | Ok (Scalar value, _) -> evaluate (Use_default value)
                      | Ok (runtime, _) ->
                          fail_at default.Typed.source "KARD-E2006"
                            (Printf.sprintf "lookup default evaluated to %s"
                               (string_of_runtime runtime))))
                 )
            | Ok _ ->
                fail_at key.Typed.source "KARD-E2005"
                  "lookup keys must evaluate to an array")
       | Some _ ->
           fail_at source.Typed.source "KARD-E2001"
             "lookup source must evaluate to a keyed array"
       | None ->
           fail_at source.Typed.source "KARD-E2101"
             (Printf.sprintf "missing keyed projection `%s`"
                (path_string source_path)))
  | Typed.Checked_reduction (Syntax.Sum, operand), Typed.Scalar Typed.Integer ->
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Array array, cardinalities) ->
          let rec sum total = function
            | [] -> Ok total
            | Integer value :: rest -> sum (Z.add total value) rest
            | _ -> fail_at operand.source "KARD-E2103"
                     "integer reduction payload contains a non-integer"
          in
          (match sum Z.zero array.payload with
           | Error _ as error -> error
           | Ok total -> Ok (Scalar (Integer total), cardinalities))
       | Ok (runtime, _) ->
          fail_at operand.source "KARD-E2102"
            (Printf.sprintf "integer reduction got %s"
               (string_of_runtime runtime)))
  | Typed.Checked_reduction (Syntax.Sum, operand), Typed.Scalar Typed.Value ->
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Array array, cardinalities) ->
          let rec sum total = function
            | [] -> Ok total
            | Value value :: rest ->
                sum (Cabol_kernel.Value.add total value) rest
            | _ -> fail_at operand.source "KARD-E2103"
                     "value reduction payload contains a non-Value"
          in
          (match sum Cabol_kernel.Value.zero array.payload with
           | Error _ as error -> error
           | Ok total -> Ok (Scalar (Value total), cardinalities))
       | Ok (runtime, _) ->
          fail_at operand.source "KARD-E2102"
            (Printf.sprintf "value reduction got %s"
               (string_of_runtime runtime)))
  | Typed.Checked_reduction ((Syntax.All | Syntax.Any) as reduction, operand),
      Typed.Scalar Typed.Boolean ->
      (* [&/] and [|/] over a Boolean vector. The type layer has accepted
         them since the reduction types were introduced; the evaluator's
         catch-all used to make every such program unevaluable, so a source
         could pass checking and still never run. *)
      let reduce payload =
        (* All = for_all (early [false] on the first false, [true] at the
           end); Any = exists (early [true] on the first true, [false] at
           the end). In both cases the walk stops on a Boolean equal to
           [is_any] with the result [is_any], and otherwise continues. *)
        let is_any = reduction = Syntax.Any in
        let rec walk = function
          | [] -> Ok (not is_any)
          | Boolean value :: rest ->
              if value = is_any then Ok is_any else walk rest
          | malformed :: _ ->
              fail_at operand.source "KARD-E2103"
                (Printf.sprintf
                   "boolean reduction payload contains %s instead of Boolean"
                   (string_of_scalar malformed))
        in
        walk payload
      in
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Array array, cardinalities) ->
           (match reduce array.payload with
            | Error _ as error -> error
            | Ok value -> Ok (Scalar (Boolean value), cardinalities))
       | Ok (runtime, _) ->
          fail_at operand.source "KARD-E2102"
            (Printf.sprintf "boolean reduction got %s"
               (string_of_runtime runtime)))
  | Typed.Checked_sha256_of operand, Typed.Scalar Typed.String ->
      (* sha256' re-hex-encodes so the digest can be compared against a hex
         literal. Delegates to Cabol_common.Sha256 (digestif-backed), the
         same implementation the CEK evaluator and the residual fragment
         use; no hand-rolled cryptography. *)
      (match eval operand environment cardinalities with
       | Error _ as error -> error
       | Ok (Scalar (String value), cardinalities) ->
           Ok (Scalar (String (Cabol_common.Sha256.hex_string value)),
               cardinalities)
       | Ok (runtime, _) ->
           fail_at operand.source "KARD-E2102"
             (Printf.sprintf "sha256' operand got %s"
                (string_of_runtime runtime)))
  | Typed.Checked_greater_equal (left, right), Typed.Scalar Typed.Boolean ->
      (* Evaluate operands left to right and thread the accumulated
         cardinality constraints through both, so an operand that resolves a
         forward binding (e.g. a reduction) cannot drop or restart the
         cardinality recorded by an earlier operand. *)
      (match eval left environment cardinalities with
       | Error error -> Error error
       | Ok (left_runtime, cards) ->
           (match eval right environment cards with
            | Error error -> Error error
            | Ok (right_runtime, final_cards) ->
                (match left_runtime, right_runtime with
                 | Scalar (Integer left_value), Scalar (Integer right_value) ->
                     Ok (Scalar (Boolean (Z.geq left_value right_value)), final_cards)
                 | Scalar (Lovelace left_value), Scalar (Lovelace right_value) ->
                     Ok
                       (Scalar
                          (Boolean
                             (Cabol_kernel.Types.Lovelace.compare left_value right_value
                                >= 0)),
                        final_cards)
                 | Scalar (Posix_time left_value), Scalar (Posix_time right_value) ->
                     Ok
                       (Scalar
                          (Boolean
                             (Cabol_kernel.Types.Posix_time.compare left_value right_value
                                >= 0)),
                        final_cards)
                 | left_runtime, right_runtime ->
                     fail_at checked.source "KARD-E2013"
                       (Printf.sprintf "comparison got %s and %s"
                          (string_of_runtime left_runtime)
                          (string_of_runtime right_runtime)))))
  | Typed.Checked_boolean_and (left, right), Typed.Scalar Typed.Boolean ->
      (match eval left environment cardinalities with
       | Error _ as error -> error
       | Ok (Scalar (Boolean false), cards) ->
           Ok (Scalar (Boolean false), cards)
       | Ok (Scalar (Boolean true), cards) ->
           (match eval right environment cards with
            | Error _ as error -> error
            | Ok (Scalar (Boolean value), final_cards) ->
                Ok (Scalar (Boolean value), final_cards)
            | Ok (runtime, _) ->
                fail_at right.source "KARD-E2016"
                  (Printf.sprintf "conjunction right operand got %s"
                     (string_of_runtime runtime)))
       | Ok (runtime, _) ->
           fail_at left.source "KARD-E2016"
             (Printf.sprintf "conjunction left operand got %s"
                (string_of_runtime runtime)))
  | Typed.Checked_boolean_or (left, right), Typed.Scalar Typed.Boolean ->
      (match eval left environment cardinalities with
       | Error _ as error -> error
       | Ok (Scalar (Boolean true), cards) ->
           Ok (Scalar (Boolean true), cards)
       | Ok (Scalar (Boolean false), cards) ->
           (match eval right environment cards with
            | Error _ as error -> error
            | Ok (Scalar (Boolean value), final_cards) ->
                Ok (Scalar (Boolean value), final_cards)
            | Ok (runtime, _) ->
                fail_at right.source "KARD-E2017"
                  (Printf.sprintf "disjunction right operand got %s"
                     (string_of_runtime runtime)))
       | Ok (runtime, _) ->
           fail_at left.source "KARD-E2017"
             (Printf.sprintf "disjunction left operand got %s"
                (string_of_runtime runtime)))
  | Typed.Checked_membership (literal, projection), Typed.Scalar Typed.Boolean ->
      (match eval literal environment cardinalities with
       | Error _ as error -> error
       | Ok (Scalar ((String _ | Payment_key_hash _) as needle), cardinalities) ->
          (match eval projection environment cardinalities with
           | Error _ as error -> error
           | Ok (Array array, cardinalities) ->
               Ok
                 (Scalar
                    (Boolean
                       (scalar_signer_membership needle array.payload)),
                  cardinalities)
           | Ok (runtime, _) ->
               fail_at projection.source "KARD-E2102"
                 (Printf.sprintf "membership projection got %s"
                    (string_of_runtime runtime)))
       | Ok (runtime, _) ->
          fail_at literal.source "KARD-E2107"
            (Printf.sprintf "checked membership literal evaluated to %s"
               (string_of_runtime runtime)))
  | Typed.Checked_membership (needle, haystack),
      Typed.Shaped_array (Typed.Boolean, needle_shape) ->
      (* Left-to-right cardinality threading, as [Checked_greater_equal]
         (DEF-J-07): the haystack is evaluated against the cardinalities the
         needle recorded, so two projections of one axis cannot disagree
         silently — there is no payload-length backstop on this arm. *)
      (match eval needle environment cardinalities with
       | Error error -> Error error
       | Ok (needle_value, cards) ->
           (match eval haystack environment cards with
            | Error error -> Error error
            | Ok (haystack_value, final_cards) ->
                (match needle_value, haystack_value with
                 | Array needles, Array haystack ->
                     let member needle =
                      List.exists (fun candidate ->
                        match needle, candidate with
                        | String needle, Payment_key_hash hash ->
                            String.equal needle
                              (Cabol_kernel.Types.Pub_key_hash.to_string hash)
                        | _ -> false) haystack.payload
                     in
                     let payload =
                       List.map (fun value -> Boolean (member value))
                         needles.payload
                     in
                     Ok (Array { element = Typed.Boolean;
                                 axis = needle_shape.axis;
                                 bound = needle_shape.bound; payload },
                          final_cards)
                 | Array _, runtime ->
                     fail_at haystack.source "KARD-E2102"
                       (Printf.sprintf "membership haystack got %s"
                          (string_of_runtime runtime))
                 | runtime, _ ->
                     fail_at needle.source "KARD-E2102"
                      (Printf.sprintf "membership needle got %s"
                         (string_of_runtime runtime)))))
  | _ ->
      fail_at checked.source "KARD-E2107"
       "inconsistent checked expression form"

(* Resolution used when no program-local resolver is active, e.g. by
   [eval_checked_expr].  It preserves the original external-environment
   behavior for [Checked_name]. *)
let default_resolve environment name (expression : Syntax.expr Syntax.located) cardinalities
    =
  match find [ name ] environment with
  | Some value -> Ok (value, cardinalities)
  | None ->
      Error
        { code = "KARD-E2101";
          span = expression.Syntax.span;
          message = Printf.sprintf "missing runtime binding `%s`" name }

let eval_checked_expr environment checked =
  match eval_core default_resolve checked environment [] with
  | Error _ as error -> error
  | Ok (runtime, _) -> Ok runtime

(* Per-invocation dependency memo for [eval_checked_program_result].  An entry
   absent from [entries] is [Unseen]; [Visiting] marks a binding whose value is
   currently being evaluated, so a re-entry is a forged binding cycle; [Done]
   caches a fully evaluated binding so it is never recomputed within the
   invocation.  The record is allocated fresh per invocation and never escapes
   it, so concurrent invocations (e.g. across OCaml 5 [Domain]s) each carry an
   independent memo and need no global lock. *)
type binding_state =
  | Visiting
  | Done of runtime

type binding_memo = { mutable entries : (string * binding_state) list }

(* Resolve a [Checked_name] against a checked program's binding set on demand.
   A [Done] binding is returned from the memo while retaining the caller's
   accumulated cardinality constraints; a first-time binding is evaluated with
   the current cardinality threaded through it, then cached.  A name that is
   neither a program binding nor present in the external environment falls back
   to the same controlled [KARD-E2101] used when no resolver is active. *)
let rec program_resolve (memo : binding_memo) bindings environment name
    (expression : Syntax.expr Syntax.located) cardinalities =
  match List.assoc_opt name memo.entries with
  | Some (Done value) -> Ok (value, cardinalities)
  | Some Visiting ->
      Error
        { code = "KARD-E2208";
          span = expression.Syntax.span;
          message = Printf.sprintf "binding cycle involving `%s`" name }
  | None ->
      (match List.assoc_opt name bindings with
       | Some value ->
           memo.entries <- (name, Visiting) :: memo.entries;
           (match eval_core (program_resolve memo bindings) value environment cardinalities with
            | Error _ as error -> error
            | Ok (runtime, cardinalities) ->
                memo.entries <- (name, Done runtime) :: memo.entries;
                Ok (runtime, cardinalities))
       | None -> default_resolve environment name expression cardinalities)

let eval_checked_program_result environment program =
  let bindings =
    List.filter_map
      (function
       | Typed.Checked_binding binding ->
           Some
             (binding.Typed.source_binding.Syntax.node.name.Syntax.node,
              binding.Typed.value)
       | Typed.Checked_require _
       | Typed.Checked_require_always_accept _
       | Typed.Checked_params _ -> None)
      program
  in
  let memo = { entries = [] } in
  let resolve = program_resolve memo bindings in
  (* Traverse the checked statements in source order to build the returned
     binding list; on-demand resolution and the memo determine each value, not
     the traversal order.  The external [environment] feeds projections and the
     collision check; program bindings are never read back out of it. *)
  let rec loop results local_environment cardinalities = function
    | [] -> Ok { bindings = List.rev results; decision = Accepted }
    | Typed.Checked_binding binding :: rest ->
        let name = binding.Typed.source_binding.Syntax.node.name.Syntax.node in
        (match
           resolve environment name binding.Typed.value.Typed.source cardinalities
         with
         | Error _ as error -> error
         | Ok (value, cardinalities) ->
             (match add local_environment ~path:[ name ] value with
              | Error _ as error -> error
              | Ok local_environment ->
                  loop ({ name; value } :: results) local_environment cardinalities rest))
    | Typed.Checked_require_always_accept message :: rest ->
        if rest <> [] then
          Error
            { code = "KARD-E2205"; span = message.Syntax.span;
              message =
                "the enrolled always-accept policy must be the terminal statement" }
        else
          (* the policy imposes nothing, so every environment satisfies it *)
          Ok { bindings = List.rev results; decision = Accepted }
    | Typed.Checked_params names :: _ ->
        (* The host teaching evaluator has no sidecar: a declared parameter
           has no host value, so the program is not host-evaluable. The
           value-view route refuses it earlier; this arm keeps the matcher
           total and the refusal named. *)
        Error
          { code = "KARD-E2213";
            span = (List.hd names).Syntax.span;
            message =
              "declared script parameters have no host-evaluator value; the                value-view route lowers them through the deployment sidecar" }
    | Typed.Checked_require require :: rest ->
        if rest <> [] then
          fail_at require.predicate.source "KARD-E2205"
            "require must be the terminal statement"
        else
          (match eval_core resolve require.predicate environment cardinalities with
           | Error _ as error -> error
           | Ok (Scalar (Boolean true), _) ->
               Ok { bindings = List.rev results; decision = Accepted }
           | Ok (Scalar (Boolean false), _) ->
               Ok { bindings = List.rev results;
                    decision =
                      Rejected
                        { message =
                            require.source_require.Syntax.node.message.Syntax.node;
                          span = require.source_require.Syntax.span } }
           | Ok (runtime, _) ->
               fail_at require.predicate.source "KARD-E2206"
                 (Printf.sprintf "require predicate evaluated to %s"
                    (string_of_runtime runtime)))
  in
  loop [] environment [] program

let eval_checked_program environment program =
  match eval_checked_program_result environment program with
  | Error _ as error -> error
  | Ok { bindings; decision = Accepted } -> Ok bindings
  | Ok { decision = Rejected { message; span }; _ } ->
      Error { code = "KARD-E2301"; span;
              message = "require rejected: " ^ message }

let string_of_error error =
  Printf.sprintf "%s %s: %s" error.code
    (Syntax.string_of_span error.span) error.message
