(** Internal structured refusal (FL-W2). Lives inside the existing private
    [Typed_schema] compilation unit so it is not a separate installable
    helper source and has no findlib cmi under [cabol.karda]. *)
module Structured_refuse = struct
  (** Private: native structured controlled refusal for Karda located compile.

      Not findlib-exported. Legacy [Invalid_argument] wrappers format either an
      exact historical exception string ({!legacy_invalid_argument}) or
      {!string_of_error}. They never parse exception text back into structure. *)

  type position = { line : int; column : int }

  type span = { start_pos : position; end_pos : position }

  type t = {
    code : string;
    span : span;
    legacy_span : span option;
    message : string;
    origin : Cabol_backend.Diagnostic.origin;
    legacy_invalid_argument : string option;
  }

  exception Controlled of t

  let span ~start_line ~start_col ~end_line ~end_col =
    {
      start_pos = { line = start_line; column = start_col };
      end_pos = { line = end_line; column = end_col };
    }

  let make ~code ~span ?legacy_span ~message ~origin
      ?legacy_invalid_argument () =
    { code; span; legacy_span; message; origin; legacy_invalid_argument }

  let string_of_position (p : position) : string =
    Printf.sprintf "line %d, column %d" p.line p.column

  let string_of_span (s : span) : string =
    Printf.sprintf "%s-%s" (string_of_position s.start_pos)
      (string_of_position s.end_pos)

  let string_of_error (r : t) : string =
    let span = Option.value r.legacy_span ~default:r.span in
    Printf.sprintf "%s %s: %s" r.code (string_of_span span) r.message

  let raise_invalid_argument (r : t) : 'a =
    match r.legacy_invalid_argument with
    | Some s -> raise (Invalid_argument s)
    | None -> raise (Invalid_argument (string_of_error r))

  let span_of_line ~(line : int) ~(text : string) : span =
    let len = String.length text in
    (* Empty text → zero-width point at column 1 (never fabricate a character). *)
    let end_col = if len = 0 then 1 else len + 1 in
    span ~start_line:line ~start_col:1 ~end_line:line ~end_col

  let eof_span =
    span ~start_line:1 ~start_col:1 ~end_line:1 ~end_col:1

  let outcome ~(path : string) (r : t) : Cabol_backend.Compile.compile_outcome =
    let primary : Cabol_backend.Diagnostic.loc =
      {
        filename = path;
        line_start = r.span.start_pos.line;
        line_end = r.span.end_pos.line;
        col_start = r.span.start_pos.column;
        col_end = r.span.end_pos.column;
      }
    in
    {
      artifacts = None;
      diagnostics =
        [
          Cabol_backend.Diagnostic.error ~code:r.code ~message:r.message ~primary
            ~language_id:"karda" ~origin:r.origin ();
        ];
    }
end

type axis =
  | Output
  | Signer
  | Asset
  | Input
      (** Transaction inputs. Added for FC04, whose one-shot mint must say that
          a specific TxOutRef is spent. Modelled as its own axis rather than
          folded into [Output] because an input reference and an output are
          different things and aligning them would be a category error. *)
  | Declared_row of string

type element_type =
  | Integer
  | Boolean
  | String
  | Address
  | Value
  | Lovelace
  | Posix_time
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
  | Input -> "input"
  | Declared_row name -> Printf.sprintf "Declared_row %S" name

let string_of_element_type = function
  | Integer -> "Integer"
  | Boolean -> "Boolean"
  | String -> "String"
  | Address -> "Address"
  | Value -> "Value"
  | Lovelace -> "Lovelace"
  | Posix_time -> "PosixTime"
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
      Printf.sprintf "Option<%s>[%s]"
        (string_of_element_type element) (string_of_shape shape)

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

type scalar_projection = {
  path : string list;
  element : element_type;
}

type schema = {
  projections : projection list;
  keyed_projections : keyed_projection list;
  scalar_projections : scalar_projection list;
  allow_scalar_equality : bool;
  open_datum_fields : bool;
      (** When true, [datum.<ident>] used as a signatories needle types as
          PaymentKeyHash and [datum.<ident>] compared with [tx.validity.from]
          types as PosixTime, unless the path already has a scalar in this
          schema (so [datum.deadline] stays a time, [datum.beneficiary] a
          key hash). Standalone [datum.<ident>] still fail-closes. *)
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
      { path = [ "tx"; "signatories" ]; element = Payment_key_hash;
        axis = Signer; bound = Unbounded };
      (* Aligned mint Asset rows: policy, token name, and quantity share the
         Asset axis so a source can mask quantities by current-policy equality
         (WO Phase 2). [script_info.current_policy] is intentionally not here —
         it lives only on {!Typed.minting_array_schema}. *)
      { path = [ "tx"; "mint"; "policy" ]; element = String;
        axis = Asset; bound = Unbounded };
      { path = [ "tx"; "mint"; "token_name" ]; element = String;
        axis = Asset; bound = Unbounded };
      { path = [ "tx"; "mint"; "quantity" ]; element = Integer;
        axis = Asset; bound = Unbounded };
      (* Input components, mirroring how tx.outputs is split into address and
         value: a source filters on one and reads the other, which is the same
         shape FC01/FC05 already use for outputs. A TxOutRef is a pair, so it
         needs two parallel vectors rather than one stringly-typed "txid#ix". *)
      { path = [ "tx"; "inputs"; "txid" ]; element = String;
        axis = Input; bound = Unbounded };
      { path = [ "tx"; "inputs"; "index" ]; element = Integer;
        axis = Input; bound = Unbounded };
    ]; keyed_projections = []; scalar_projections = [];
    allow_scalar_equality = false; open_datum_fields = false }

let same_projection (left : projection) (right : projection) =
  left.element = right.element && left.axis = right.axis
  && left.bound = right.bound

let same_scalar_projection left right = left.element = right.element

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
           Error { code = "KARD-E2004"; path = path_string path;
                   message = Printf.sprintf
                     "projection `%s` conflicts with existing type %s"
                     (path_string path)
                     (string_of_type
                        (Keyed_array (existing.key, existing.value, existing.shape))) }
       | None ->
           if List.exists
                (fun (projection : scalar_projection) -> projection.path = path)
                schema.scalar_projections
           then
             Error { code = "KARD-E2004"; path = path_string path;
                     message = "projection conflicts with an existing scalar projection" }
           else Ok { schema with projections = candidate :: schema.projections })
  | Some existing when same_projection existing candidate -> Ok schema
  | Some existing ->
      Error { code = "KARD-E2004"; path = path_string path;
              message = Printf.sprintf "projection `%s` conflicts with existing type %s"
                (path_string path) (string_of_type (Array (existing.element, existing.axis))) }

let update_projection_bound (schema : schema) ~path ~element ~axis ~bound =
  match List.find_opt (fun (projection : projection) -> projection.path = path)
         schema.projections with
  | Some existing when existing.element = element && existing.axis = axis ->
      Ok { schema with projections =
        List.map
          (fun (projection : projection) ->
            if projection.path = path then { projection with bound } else projection)
          schema.projections }
  | Some existing ->
      Error { code = "KARD-E2004"; path = path_string path;
              message = Printf.sprintf "projection `%s` conflicts with existing type %s"
                (path_string path) (string_of_type (Array (existing.element, existing.axis))) }
  | None ->
      Error { code = "KARD-E2001"; path = path_string path;
              message = Printf.sprintf "unknown projection `%s`" (path_string path) }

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
           Error { code = "KARD-E2004"; path = path_string path;
                   message = Printf.sprintf
                     "keyed projection `%s` conflicts with existing type %s"
                     (path_string path) (string_of_type (Array (existing.element, existing.axis))) }
       | None ->
           if List.exists
                (fun (projection : scalar_projection) -> projection.path = path)
                schema.scalar_projections
           then
             Error { code = "KARD-E2004"; path = path_string path;
                     message = "keyed projection conflicts with an existing scalar projection" }
           else Ok { schema with keyed_projections = candidate :: schema.keyed_projections })
  | Some existing when existing = candidate -> Ok schema
  | Some _ ->
      Error { code = "KARD-E2004"; path = path_string path;
              message = Printf.sprintf "keyed projection `%s` conflicts with its schema"
                (path_string path) }

let add_scalar_projection (schema : schema) ~path ~element =
  let candidate = { path; element } in
  let array_conflict =
    List.exists (fun (projection : projection) -> projection.path = path)
      schema.projections
    || List.exists (fun (projection : keyed_projection) -> projection.path = path)
         schema.keyed_projections
  in
  if array_conflict then
    Error { code = "KARD-E2004"; path = path_string path;
            message = "scalar projection conflicts with an existing array projection" }
  else
    match List.find_opt
           (fun (projection : scalar_projection) -> projection.path = path)
           schema.scalar_projections with
    | Some existing when same_scalar_projection existing candidate -> Ok schema
    | Some _ ->
        Error { code = "KARD-E2004"; path = path_string path;
                message = "scalar projection conflicts with its schema" }
    | None ->
        Ok { schema with scalar_projections = candidate :: schema.scalar_projections }
