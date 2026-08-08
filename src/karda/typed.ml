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

type typ =
  | Scalar of element_type
  | Array of element_type * axis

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

let string_of_type = function
  | Scalar element -> string_of_element_type element
  | Array (element, axis) ->
      Printf.sprintf "%s[%s]" (string_of_element_type element)
        (string_of_axis axis)

type projection = {
  path : string list;
  element : element_type;
  axis : axis;
}

type schema = projection list

type schema_error = {
  code : string;
  path : string;
  message : string;
}

let path_string path = String.concat "." path

let default_schema =
  [
    { path = [ "tx"; "outputs"; "value" ]; element = Value; axis = Output };
    { path = [ "tx"; "outputs"; "address" ]; element = Address; axis = Output };
    {
      path = [ "tx"; "signatories" ];
      element = Payment_key_hash;
      axis = Signer;
    };
    {
      path = [ "tx"; "mint"; "quantity" ];
      element = Integer;
      axis = Asset;
    };
  ]

let same_projection left right =
  left.element = right.element && left.axis = right.axis

let add_projection (schema : schema) ~(path : string list) ~element ~axis =
  let candidate : projection = { path; element; axis } in
  match List.find_opt (fun (projection : projection) -> projection.path = path) schema with
  | None -> Ok (candidate :: schema)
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

type checked_expr = {
  source : Syntax.expr Syntax.located;
  typ : typ;
  form : checked_form;
}

and checked_form =
  | Checked_string_literal of string
  | Checked_projection
  | Checked_reduction of Syntax.reduction * checked_expr
  | Checked_membership of checked_expr * checked_expr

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
  List.find_opt (fun (projection : projection) -> projection.path = path) schema

let rec infer schema expression =
  let source = expression in
  match expression.Syntax.node with
  | Syntax.String_literal value ->
      Ok { source; typ = Scalar String; form = Checked_string_literal value }
  | Syntax.Projection path ->
      (match find_projection schema path with
       | Some projection ->
           Ok
             {
               source;
               typ = Array (projection.element, projection.axis);
               form = Checked_projection;
             }
       | None ->
           error ~code:"KARD-E2001" expression
             (Printf.sprintf "unknown projection `%s`" (path_string path)))
  | Syntax.Reduction (Syntax.Sum, operand) ->
      (match infer schema operand with
       | Error _ as error -> error
       | Ok checked ->
           (match checked.typ with
            | Array (Integer, _) ->
                Ok
                  {
                    source;
                    typ = Scalar Integer;
                    form = Checked_reduction (Syntax.Sum, checked);
                  }
            | Array (Value, _) ->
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
            | Scalar String, Array (Payment_key_hash, Signer) ->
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
