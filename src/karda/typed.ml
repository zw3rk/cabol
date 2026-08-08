type axis =
  | Output
  | Signer
  | Asset
  | Declared_row of string

type element_type =
  | Integer
  | Boolean
  | String
  | Address
  | Value
  | Payment_key_hash

type bound =
  | Unbounded
  | Static of Z.t
  | Dynamic of {
      guard_id : string;
      source : string;
      maximum : Z.t;
    }

type shape = {
  axis : axis;
  bound : bound;
}

type typ =
  | Scalar of element_type
  | Array of element_type * axis
  | Shaped_array of element_type * shape
  | Keyed_array of element_type * element_type * shape
  | Option of element_type
  | Option_array of element_type * shape

let string_of_axis = function
  | Output -> "output"
  | Signer -> "signer"
  | Asset -> "asset"
  | Declared_row name -> Printf.sprintf "Declared_row %S" name

let string_of_element_type = function
  | Integer -> "Integer"
  | Boolean -> "Boolean"
  | String -> "String"
  | Address -> "Address"
  | Value -> "Value"
  | Payment_key_hash -> "PaymentKeyHash"

let string_of_bound = function
  | Unbounded -> "unbounded"
  | Static maximum -> Printf.sprintf "<= %s" (Z.to_string maximum)
  | Dynamic { guard_id; source; maximum } ->
      Printf.sprintf "<= %s (guard %s: %s)" (Z.to_string maximum) guard_id source

let string_of_shape shape =
  Printf.sprintf "%s[%s]" (string_of_axis shape.axis)
    (string_of_bound shape.bound)

let string_of_type = function
  | Scalar element -> string_of_element_type element
  | Array (element, axis) ->
      Printf.sprintf "%s[%s]" (string_of_element_type element)
        (string_of_axis axis)
  | Shaped_array (element, shape) ->
      Printf.sprintf "%s[%s]" (string_of_element_type element)
        (string_of_shape shape)
  | Keyed_array (key, value, shape) ->
      Printf.sprintf "Keyed_array(%s -> %s[%s])"
        (string_of_element_type key) (string_of_element_type value)
        (string_of_shape shape)
  | Option element -> Printf.sprintf "Option<%s>" (string_of_element_type element)
  | Option_array (element, shape) ->
      Printf.sprintf "Option<%s>[%s]" (string_of_element_type element)
        (string_of_shape shape)

type projection = {
  path : string list;
  element : element_type;
  axis : axis;
  bound : bound;
}

type keyed_projection = {
  path : string list;
  key : element_type;
  value : element_type;
  shape : shape;
}

type schema = {
  projections : projection list;
  keyed_projections : keyed_projection list;
}

type schema_error = {
  code : string;
  path : string;
  message : string;
}

let path_string path = String.concat "." path

let default_schema =
  { projections = [
    { path = [ "tx"; "outputs"; "value" ]; element = Value; axis = Output;
      bound = Unbounded };
    { path = [ "tx"; "outputs"; "address" ]; element = Address; axis = Output;
      bound = Unbounded };
    {
      path = [ "tx"; "signatories" ];
      element = Payment_key_hash;
      axis = Signer;
      bound = Unbounded;
    };
    {
      path = [ "tx"; "mint"; "quantity" ];
      element = Integer;
      axis = Asset;
      bound = Unbounded;
    };
    ]; keyed_projections = [] }

let same_projection left right =
  left.element = right.element && left.axis = right.axis
  && left.bound = right.bound

let add_projection ?(bound = Unbounded) (schema : schema)
    ~(path : string list) ~element ~axis =
  let candidate : projection = { path; element; axis; bound } in
  match List.find_opt (fun (projection : projection) -> projection.path = path)
          schema.projections with
  | None ->
      (match List.find_opt
               (fun (projection : keyed_projection) -> projection.path = path)
               schema.keyed_projections with
       | Some existing ->
           Error
             {
               code = "KARD-E2004";
               path = path_string path;
               message =
                 Printf.sprintf
                   "projection `%s` conflicts with existing type %s"
                   (path_string path)
                   (string_of_type
                      (Keyed_array
                         (existing.key, existing.value, existing.shape)));
             }
       | None -> Ok { schema with projections = candidate :: schema.projections })
  | Some existing when same_projection existing candidate -> Ok schema
  | Some existing ->
      Error
        {
          code = "KARD-E2004";
          path = path_string path;
          message =
            Printf.sprintf "projection `%s` conflicts with existing type %s"
              (path_string path)
              (string_of_type (Array (existing.element, existing.axis)));
        }

let add_keyed_projection ?(bound = Unbounded) (schema : schema)
    ~(path : string list) ~key ~value ~axis =
  let candidate = { path; key; value; shape = { axis; bound } } in
  match List.find_opt (fun (projection : keyed_projection) -> projection.path = path)
          schema.keyed_projections with
  | None ->
      (match List.find_opt
               (fun (projection : projection) -> projection.path = path)
               schema.projections with
       | Some existing ->
           Error
             {
               code = "KARD-E2004";
               path = path_string path;
               message =
                 Printf.sprintf
                   "keyed projection `%s` conflicts with existing type %s"
                   (path_string path)
                   (string_of_type (Array (existing.element, existing.axis)));
             }
       | None ->
           Ok { schema with keyed_projections = candidate :: schema.keyed_projections })
  | Some existing when existing = candidate -> Ok schema
  | Some _ ->
      Error
        {
          code = "KARD-E2004";
          path = path_string path;
          message = Printf.sprintf "keyed projection `%s` conflicts with its schema"
              (path_string path);
        }

type checked_expr = {
  source : Syntax.expr Syntax.located;
  typ : typ;
  form : checked_form;
}

and checked_form =
  | Checked_string_literal of string
  | Checked_integer_literal of Z.t
  | Checked_projection
  | Checked_reduction of Syntax.reduction * checked_expr
  | Checked_membership of checked_expr * checked_expr
  | Checked_lookup of checked_expr * checked_expr * checked_expr option

type checked_binding = {
  source_binding : Syntax.binding Syntax.located;
  value : checked_expr;
}

type checked_program = checked_binding list

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

let error ~code (expression : Syntax.expr Syntax.located) message :
    (checked_expr, error) result =
  Error { code; span = expression.Syntax.span; message }

let find_projection schema path =
  List.find_opt (fun (projection : projection) -> projection.path = path)
    schema.projections

let find_keyed_projection schema path =
  List.find_opt (fun (projection : keyed_projection) -> projection.path = path)
    schema.keyed_projections

let rec infer schema expression =
  let source = expression in
  match expression.Syntax.node with
  | Syntax.String_literal value ->
      Ok { source; typ = Scalar String; form = Checked_string_literal value }
  | Syntax.Integer_literal value ->
      Ok { source; typ = Scalar Integer; form = Checked_integer_literal value }
  | Syntax.Projection path ->
      (match find_keyed_projection schema path with
       | Some projection ->
           Ok
             {
               source;
               typ =
                 Keyed_array
                   (projection.key, projection.value, projection.shape);
               form = Checked_projection;
             }
       | None ->
           (match find_projection schema path with
            | Some projection ->
                Ok
                  {
                    source;
                    typ =
                      (match projection.bound with
                       | Unbounded -> Array (projection.element, projection.axis)
                       | bound ->
                           Shaped_array
                             (projection.element,
                              { axis = projection.axis; bound }));
                    form = Checked_projection;
                  }
            | None ->
                error ~code:"KARD-E2001" expression
                  (Printf.sprintf "unknown projection `%s`"
                     (path_string path))))
  | Syntax.Reduction (Syntax.Sum, operand) ->
      (match infer schema operand with
       | Error _ as error -> error
       | Ok checked ->
           (match checked.typ with
            | Array (Integer, _) | Shaped_array (Integer, _) ->
                Ok
                  {
                    source;
                    typ = Scalar Integer;
                    form = Checked_reduction (Syntax.Sum, checked);
                  }
            | Array (Value, _) | Shaped_array (Value, _) ->
                Ok
                  {
                    source;
                    typ = Scalar Value;
                    form = Checked_reduction (Syntax.Sum, checked);
                  }
            | typ ->
                error ~code:"KARD-E2002" expression
                  (Printf.sprintf "sum reduction requires Integer or Value array, got %s"
                     (string_of_type typ))))
  | Syntax.Membership (literal, projection) ->
      (match infer schema literal, infer schema projection with
       | Error error, _ -> Error error
       | _, Error error -> Error error
       | Ok literal_type, Ok projection_type ->
           (match literal_type.typ, projection_type.typ with
            | Scalar String, Array (Payment_key_hash, Signer)
            | Scalar String, Shaped_array (Payment_key_hash, { axis = Signer; _ }) ->
                Ok
                  {
                    source;
                    typ = Scalar Boolean;
                    form = Checked_membership (literal_type, projection_type);
                  }
            | left, right ->
                error ~code:"KARD-E2003" expression
                  (Printf.sprintf
                     "membership requires String in PaymentKeyHash[signer], got %s in %s"
                     (string_of_type left) (string_of_type right))))
  | Syntax.Lookup (source_expr, key_expr, default_expr) ->
      (match source_expr.Syntax.node with
       | Syntax.Projection source_path ->
           (match find_keyed_projection schema source_path with
            | None ->
                error ~code:"KARD-E2001" source_expr
                  (Printf.sprintf "unknown keyed projection `%s`"
                     (path_string source_path))
            | Some keyed ->
                (match infer schema key_expr with
                 | Error _ as error -> error
                 | Ok checked_key ->
                     let expected_key =
                      match checked_key.typ with
                      | Array (element, axis) ->
                          Some (element, { axis; bound = Unbounded })
                      | Shaped_array (element, shape) -> Some (element, shape)
                      | _ -> None
                     in
                     (match expected_key with
                     | None ->
                         error ~code:"KARD-E2005" key_expr
                           "lookup keys must be an array"
                     | Some (key_element, _key_shape)
                       when key_element <> keyed.key ->
                         error ~code:"KARD-E2005" key_expr
                           (Printf.sprintf
                              "lookup key type %s does not match keyed key type %s"
                              (string_of_element_type key_element)
                              (string_of_element_type keyed.key))
                     | Some (_key_element, key_shape) ->
                         let check_default =
                           match default_expr with
                           | None -> Ok None
                           | Some default ->
                               (match infer schema default with
                                | Error error -> Error error
                                | Ok checked_default ->
                                    if keyed.value <> Integer
                                       || checked_default.typ <> Scalar Integer
                                    then
                                      Error
                                        { code = "KARD-E2006";
                                          span = default.Syntax.span;
                                          message =
                                            "lookup default type does not match value type" }
                                    else Ok (Some checked_default))
                         in
                         (match check_default with
                          | Error _ as error -> error
                          | Ok checked_default ->
                              let result_shape = key_shape in
                              Ok {
                                source;
                                typ =
                                  (match checked_default with
                                   | None -> Option_array (keyed.value, result_shape)
                                   | Some _ -> Shaped_array (keyed.value, result_shape));
                                form =
                                  Checked_lookup
                                    ( { source = source_expr;
                                        typ =
                                          Keyed_array
                                            (keyed.key, keyed.value,
                                             keyed.shape);
                                        form = Checked_projection },
                                      checked_key, checked_default );
                              }))))
       | _ ->
           error ~code:"KARD-E2005" source_expr
             "lookup source must be a keyed projection")

let check_expr ?(schema = default_schema) expression =
  infer schema expression

let check_binding ?(schema = default_schema)
    (binding : Syntax.binding Syntax.located) =
  match check_expr ~schema binding.node.value with
  | Error _ as error -> error
  | Ok value -> Ok { source_binding = binding; value }

let check_program ?(schema = default_schema) (program : Syntax.program) =
  let rec loop checked = function
    | [] -> Ok (List.rev checked)
    | binding :: rest ->
        (match check_binding ~schema binding with
         | Error _ as error -> error
         | Ok checked_binding -> loop (checked_binding :: checked) rest)
  in
  loop [] program

let string_of_schema_error (error : schema_error) =
  Printf.sprintf "%s at `%s`: %s" error.code error.path error.message

let string_of_error error =
  Printf.sprintf "%s %s: %s" error.code
    (Syntax.string_of_span error.span) error.message
