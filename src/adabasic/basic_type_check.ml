open Syntax
open Syntax_ast

module String_map = Map.Make (String)
module String_set = Set.Make (String)

type error = Syntax.error

let unknown_type = "ABAS-E2201"
let duplicate_type = "ABAS-E2213"
let duplicate_constructor = "ABAS-E2214"
let duplicate_field = "ABAS-E2215"
let unknown_constructor = "ABAS-E2216"
let ambiguous_constructor = "ABAS-E2217"
let unknown_field = "ABAS-E2218"
let invalid_collection_bound = "ABAS-E2220"
let invalid_list_element = "ABAS-E2221"
let invalid_recursive_type = "ABAS-E2222"
let undefined_name = "ABAS-E2204"
let txoutput_context_only = "ABAS-A4G-TXOUTPUT-CONTEXT-ONLY"

let max_static_collection_bound = Z.of_int 256

let builtin_type_names =
  [ "integer"; "int"; "boolean"; "bool"; "bytestring"; "bytes";
    "posixtime"; "lovelace"; "paymentkeyhash"; "pubkeyhash";
    "txid"; "credential"; "txoutput" ]

let error_at span code message = Error { code; message; span }
let key name = String.lowercase_ascii name

let builtin_type spelling =
  match key spelling with
  | "integer" | "int" -> Some Basic_core.Integer
  | "boolean" | "bool" -> Some Basic_core.Boolean
  | "bytestring" | "bytes" -> Some Basic_core.ByteString
  | "posixtime" -> Some Basic_core.PosixTime
  | "lovelace" -> Some Basic_core.Lovelace
  | "paymentkeyhash" | "pubkeyhash" -> Some Basic_core.PaymentKeyHash
  | "txid" -> Some Basic_core.TxId
  | "credential" -> Some Basic_core.Credential
  | "txoutput" -> Some Basic_core.TxOutput
  | "scriptcontext" -> Some Basic_core.ScriptContext
  | _ -> None

type raw_registry = {
  types : Syntax_ast.type_declaration String_map.t;
}

let type_declaration_name (declaration : Syntax_ast.type_declaration) =
  match declaration.node with
  | Syntax_ast.Enum (name, _)
  | Syntax_ast.Record (name, _)
  | Syntax_ast.Constr (name, _, _)
  | Syntax_ast.List (name, _, _, _) ->
      name

let type_ref (name : Syntax_ast.identifier) : Basic_core.type_ref =
  { name = name.spelling; span = name.span }

let collect_type_registry declarations =
  let rec loop types = function
    | [] -> Ok { types }
    | (declaration : Syntax_ast.type_declaration) :: rest ->
        let name = type_declaration_name declaration in
        let name_key = key name.spelling in
        if Option.is_some (builtin_type name.spelling) then
          error_at name.span duplicate_type
            (Printf.sprintf "type name %S collides with a built-in type"
               name.spelling)
        else if String_map.mem name_key types then
          error_at name.span duplicate_type
            (Printf.sprintf "duplicate or case-folded type name %S"
               name.spelling)
        else loop (String_map.add name_key declaration types) rest
  in
  loop String_map.empty declarations

let invalid_bound span value =
  error_at span invalid_collection_bound
    (Printf.sprintf "LIST MAX must be between 0 and %s, got %s"
       (Z.to_string max_static_collection_bound) (Z.to_string value))

let type_declaration registry (name : type_name) =
  String_map.find_opt (key name.spelling) registry.types

let rec resolve_type_from_registry registry (name : type_name) =
  match builtin_type name.spelling with
  | Some typ -> Ok typ
  | None ->
      let name_key = key name.spelling in
      (match String_map.find_opt name_key registry.types with
       | None ->
           error_at name.span unknown_type
             (Printf.sprintf "unknown type %S" name.spelling)
       | Some declaration ->
           let declaration_name = type_declaration_name declaration in
           (match declaration.node with
            | Syntax_ast.Enum _ ->
                Ok (Basic_core.Enum (type_ref declaration_name))
            | Syntax_ast.Record _ ->
                Ok (Basic_core.Record (type_ref declaration_name))
            | Syntax_ast.Constr _ ->
                Ok (Basic_core.Constr (type_ref declaration_name))
            | Syntax_ast.List (_, element, bound, bound_span) ->
                if Z.sign bound < 0
                   || Z.compare bound max_static_collection_bound > 0 then
                  invalid_bound bound_span bound
                else
                  (match type_declaration registry element with
                   | Some { node = Syntax_ast.List _; _ } ->
                       error_at element.span invalid_list_element
                         "list element type cannot itself be a list"
                   | _ ->
                       (match resolve_type_from_registry registry element with
                        | Error error -> Error error
                        | Ok (Basic_core.List _) ->
                            error_at element.span invalid_list_element
                              "list element type cannot itself be a list"
                        | Ok element_type ->
                            Ok
                              (Basic_core.List
                                 (type_ref declaration_name, element_type, bound))))))

let rec first_context_only_type registry seen (name : type_name) =
  match builtin_type name.spelling with
  | Some Basic_core.TxOutput -> Some name.span
  | Some _ -> None
  | None ->
      let name_key = key name.spelling in
      if String_set.mem name_key seen then None
      else
        match type_declaration registry name with
        | None -> None
        | Some declaration ->
            let seen = String_set.add name_key seen in
            match declaration.node with
            | Syntax_ast.Enum _ -> None
            | Syntax_ast.Record (_, record_fields) ->
                let rec walk_fields = function
                  | [] -> None
                  | (field : Syntax_ast.record_field) :: rest ->
                      (match first_context_only_type registry seen field.type_name with
                       | Some _ as found -> found
                       | None -> walk_fields rest)
                in
                walk_fields record_fields
            | Syntax_ast.List (_, element, _, _) ->
                first_context_only_type registry seen element
            | Syntax_ast.Constr (_, _, fields) ->
                let rec walk_fields = function
                  | [] -> None
                  | (field : Syntax_ast.constr_field) :: rest ->
                      (match first_context_only_type registry seen field.type_name with
                       | Some _ as found -> found
                       | None -> walk_fields rest)
                in
                walk_fields fields

let resolve_ordinary_source_type registry (name : type_name) =
  match resolve_type_from_registry registry name with
  | Error error -> Error error
  | Ok Basic_core.TxOutput ->
      error_at name.span txoutput_context_only
        "TxOutput is available only as a live transaction-output binding"
  | Ok typ ->
      (match first_context_only_type registry String_set.empty name with
       | None -> Ok typ
       | Some span ->
           error_at span txoutput_context_only
             "TxOutput is available only as a live transaction-output binding")

let resolve_declaration registry (declaration : Syntax_ast.type_declaration) =
  match declaration.node with
  | Syntax_ast.Enum (name, constructors) ->
      let rec collect seen reversed = function
        | [] ->
            Ok
              (Basic_core.Enum_declaration
                 { enum_name = name.spelling; constructors = List.rev reversed;
                   span = declaration.span })
        | (constructor : Syntax_ast.identifier) :: rest ->
            let constructor_key = key constructor.spelling in
            if String_set.mem constructor_key seen then
              error_at constructor.span duplicate_constructor
                (Printf.sprintf
                   "duplicate or case-folded enum constructor %S in %S"
                   constructor.spelling name.spelling)
            else
              let value =
                { Basic_core.enum_name = name.spelling;
                  name = constructor.spelling; span = constructor.span }
              in
              collect (String_set.add constructor_key seen)
                (value :: reversed) rest
      in
      collect String_set.empty [] constructors
  | Syntax_ast.Record (name, fields) ->
      let rec collect seen reversed = function
        | [] ->
            Ok
              (Basic_core.Record_declaration
                 { record_name = name.spelling; fields = List.rev reversed;
                   span = declaration.span })
        | (field : Syntax_ast.record_field) :: rest ->
            let field_key = key field.name.spelling in
            if String_set.mem field_key seen then
              error_at field.name.span duplicate_field
                (Printf.sprintf "duplicate or case-folded record field %S"
                   field.name.spelling)
            else
              (match resolve_ordinary_source_type registry field.type_name with
               | Error error -> Error error
               | Ok typ ->
                   let value =
                     { Basic_core.record_name = name.spelling;
                       field_name = field.name.spelling; typ;
                       span = field.span }
                   in
                   collect (String_set.add field_key seen)
                     (value :: reversed) rest)
      in
      collect String_set.empty [] fields
  | Syntax_ast.List (name, element, bound, bound_span) ->
      if Z.sign bound < 0
         || Z.compare bound max_static_collection_bound > 0 then
        invalid_bound bound_span bound
      else
        (match resolve_ordinary_source_type registry element with
         | Error error -> Error error
         | Ok (Basic_core.List _) ->
             error_at element.span invalid_list_element
               "list element type cannot itself be a list"
         | Ok element_type ->
             Ok
               (Basic_core.List_declaration
                  { list_name = name.spelling; element_type;
                    max_size = bound; span = declaration.span }))
  | Syntax_ast.Constr (name, tag, fields) ->
      if Z.sign tag < 0 then
        error_at name.span invalid_collection_bound
          "CONSTR tag must be a nonnegative integer"
      else
        let rec collect seen reversed = function
          | [] ->
              Ok
                (Basic_core.Constr_declaration
                   { constr_name = name.spelling; tag;
                     fields = List.rev reversed; span = declaration.span })
          | (field : Syntax_ast.constr_field) :: rest ->
              let field_key = key field.name.spelling in
              if String_set.mem field_key seen then
                error_at field.name.span duplicate_field
                  (Printf.sprintf "duplicate or case-folded CONSTR field %S"
                     field.name.spelling)
              else
                (match resolve_ordinary_source_type registry field.type_name with
                 | Error error -> Error error
                 | Ok typ ->
                     let value =
                       { Basic_core.constr_name = name.spelling;
                         field_name = field.name.spelling; typ;
                         span = field.span }
                     in
                     collect (String_set.add field_key seen)
                       (value :: reversed) rest)
        in
        collect String_set.empty [] fields

type resolver = {
  registry : raw_registry;
  declarations : Basic_core.type_declaration list;
  constructors : Basic_core.enum_constructor list String_map.t;
}

type constructor_resolution = {
  constructor : Basic_core.enum_constructor;
  typ : Basic_core.typ;
}

let build_constructor_index
    (declarations : Basic_core.type_declaration list) :
    Basic_core.enum_constructor list String_map.t =
  List.fold_left
    (fun index declaration ->
      match declaration with
      | Basic_core.Enum_declaration enum ->
          List.fold_left
            (fun (index : Basic_core.enum_constructor list String_map.t)
                (constructor : Basic_core.enum_constructor) ->
              let constructor_key = key constructor.Basic_core.name in
              let previous =
                match String_map.find_opt constructor_key index with
                | None -> []
                | Some values -> values
              in
              String_map.add constructor_key (constructor :: previous) index)
            index enum.constructors
      | Basic_core.Record_declaration _
      | Basic_core.Constr_declaration _
      | Basic_core.List_declaration _ -> index)
    String_map.empty declarations

let rec resolve_declarations source_declarations =
  match collect_type_registry source_declarations with
  | Error error -> Error error
  | Ok registry ->
      let rec resolve reversed = function
        | [] ->
            let core_declarations = List.rev reversed in
            (match validate_nominal_shapes registry source_declarations with
             | Error error -> Error error
             | Ok () ->
                 (match
                    validate_collection_nesting registry source_declarations
                  with
                  | Error error -> Error error
                  | Ok () ->
                      Ok
                        { registry; declarations = core_declarations;
                          constructors =
                            build_constructor_index core_declarations }))
        | declaration :: rest ->
            (match resolve_declaration registry declaration with
             | Error error -> Error error
             | Ok declaration -> resolve (declaration :: reversed) rest)
      in
      resolve [] source_declarations

and validate_nominal_shapes registry source_declarations =
  let raw_edges (declaration : Syntax_ast.type_declaration) =
    match declaration.node with
    | Syntax_ast.Enum _ -> []
    | Syntax_ast.Record (_, fields) ->
        List.map
          (fun (field : Syntax_ast.record_field) ->
            field.type_name, field.type_name.span)
          fields
    | Syntax_ast.List (_, element, _, _) -> [ element, element.span ]
    | Syntax_ast.Constr (_, _, fields) ->
        List.map
          (fun (field : Syntax_ast.constr_field) ->
            field.type_name, field.type_name.span)
          fields
  in
  let rec visit stack (name : type_name) =
    match type_declaration registry name with
    | None -> Ok ()
    | Some declaration ->
        let name_key = key name.spelling in
        if String_set.mem name_key stack then Ok ()
        else
          let stack = String_set.add name_key stack in
          let rec edges = function
            | [] -> Ok ()
            | ((target : type_name), edge_span) :: rest ->
                let target_key = key target.spelling in
                if String_set.mem target_key stack then
                  error_at edge_span invalid_recursive_type
                    (Printf.sprintf "recursive type dependency through %S"
                       target.spelling)
                else
                  (match visit stack target with
                   | Error error -> Error error
                   | Ok () -> edges rest)
          in
          edges (raw_edges declaration)
  in
  let rec declarations = function
    | [] -> Ok ()
    | (declaration : Syntax_ast.type_declaration) :: rest ->
        let name = type_declaration_name declaration in
        let name : type_name = { spelling = name.spelling; span = name.span } in
        (match visit String_set.empty name with
         | Error error -> Error error
         | Ok () -> declarations rest)
  in
  declarations source_declarations

and validate_collection_nesting registry source_declarations =
  let raw_kind (name : type_name) =
    match type_declaration registry name with
    | None -> None
    | Some { node = Syntax_ast.Enum _; _ } -> Some `Enum
    | Some { node = Syntax_ast.Record _; _ } -> Some `Record
    | Some { node = Syntax_ast.List _; _ } -> Some `List
    | Some { node = Syntax_ast.Constr _; _ } -> Some `Constr
  in
  let rec record_contains_list seen (name : type_name) =
    let name_key = key name.spelling in
    if String_set.mem name_key seen then Ok ()
    else
      match type_declaration registry name with
      | Some { node = Syntax_ast.Record (_, record_fields); _ } ->
          let seen = String_set.add name_key seen in
          let rec walk_fields = function
            | [] -> Ok ()
            | (field : Syntax_ast.record_field) :: rest ->
                (match raw_kind field.type_name with
                 | Some `List ->
                     error_at field.type_name.span invalid_list_element
                       "list element record cannot contain a list field"
                 | Some `Record ->
                     (match record_contains_list seen field.type_name with
                      | Error error -> Error error
                      | Ok () -> walk_fields rest)
                 | Some `Enum | Some `Constr | None -> walk_fields rest)
          in
          walk_fields record_fields
      | _ -> Ok ()
  in
  let rec declarations = function
    | [] -> Ok ()
    | (declaration : Syntax_ast.type_declaration) :: rest ->
        (match declaration.node with
         | Syntax_ast.List (_, element, _, _) ->
             (match raw_kind element with
              | Some `List ->
                  error_at element.span invalid_list_element
                    "list element type cannot itself be a list"
              | Some `Record ->
                  (match record_contains_list String_set.empty element with
                   | Error error -> Error error
                   | Ok () -> declarations rest)
               | Some `Enum | Some `Constr | None -> declarations rest)
         | Syntax_ast.Enum _ | Syntax_ast.Record _ | Syntax_ast.Constr _ ->
             declarations rest)
  in
  declarations source_declarations

let declarations resolver = resolver.declarations

let resolve_type resolver name = resolve_type_from_registry resolver.registry name

let resolve_ordinary_type resolver name =
  resolve_ordinary_source_type resolver.registry name

let enum_type_reference resolver name =
  match String_map.find_opt (key name) resolver.registry.types with
  | Some declaration ->
      Some (type_ref (type_declaration_name declaration))
  | None -> None

let constructor_candidates resolver name =
  match String_map.find_opt (key name) resolver.constructors with
  | None -> []
  | Some constructors -> constructors

let resolve_constructor resolver ?expected (identifier : Syntax_ast.identifier) =
  let candidates = constructor_candidates resolver identifier.spelling in
  let matches_expected (constructor : Basic_core.enum_constructor) =
    match expected with
    | Some (Basic_core.Enum reference) ->
        String.equal (key reference.name) (key constructor.Basic_core.enum_name)
    | Some _ -> false
    | None -> true
  in
  let matching = List.filter matches_expected candidates in
  match expected, matching with
  | Some (Basic_core.Enum _), [] ->
      error_at identifier.span unknown_constructor
        (Printf.sprintf "constructor %S is not a constructor of the expected enum"
           identifier.spelling)
  | Some _, [] ->
      error_at identifier.span undefined_name
        (Printf.sprintf "undefined name %S" identifier.spelling)
  | None, [] ->
      error_at identifier.span undefined_name
        (Printf.sprintf "undefined name %S" identifier.spelling)
  | None, _ :: _ :: _ ->
      error_at identifier.span ambiguous_constructor
        (Printf.sprintf
           "enum constructor %S is ambiguous without an expected enum type"
           identifier.spelling)
  | _, constructor :: _ ->
      (match enum_type_reference resolver constructor.Basic_core.enum_name with
       | None ->
           error_at identifier.span unknown_constructor
             (Printf.sprintf "unknown enum constructor %S"
                identifier.spelling)
       | Some reference ->
           Ok
             { constructor;
               typ = Basic_core.Enum reference })

let find_constr_declaration resolver (type_name : Syntax_ast.type_name) :
    (Basic_core.constr_declaration, error) result =
  let name_key = key type_name.spelling in
  match
    List.find_opt
      (function
        | Basic_core.Constr_declaration declaration ->
            String.equal (key declaration.constr_name) name_key
        | _ -> false)
      resolver.declarations
  with
  | Some (Basic_core.Constr_declaration declaration) -> Ok declaration
  | _ ->
      error_at type_name.span unknown_type
        (Printf.sprintf "unknown CONSTR type %S" type_name.spelling)

let find_record_declaration resolver (type_name : Syntax_ast.type_name) :
    (Basic_core.record_declaration, error) result =
  let name_key = key type_name.spelling in
  match
    List.find_opt
      (function
        | Basic_core.Record_declaration declaration ->
            String.equal (key declaration.record_name) name_key
        | _ -> false)
      resolver.declarations
  with
  | Some (Basic_core.Record_declaration declaration) -> Ok declaration
  | _ ->
      error_at type_name.span unknown_type
        (Printf.sprintf "unknown RECORD type %S" type_name.spelling)

let find_record_field resolver (reference : Basic_core.type_ref)
    (field : Syntax_ast.identifier) =
  match String_map.find_opt (key reference.name) resolver.registry.types with
  | Some { node = Syntax_ast.Record (_, fields); _ } ->
      (match
         List.find_opt
           (fun (candidate : Syntax_ast.record_field) ->
             String.equal (key candidate.name.spelling) (key field.spelling))
           fields
       with
       | None ->
           error_at field.span unknown_field
             (Printf.sprintf "unknown field %S in record %S"
                field.spelling reference.name)
       | Some source_field ->
           (match
              List.find_opt
                (fun (declaration : Basic_core.type_declaration) ->
                  match declaration with
                  | Basic_core.Record_declaration record ->
                      String.equal (key record.record_name) (key reference.name)
                  | Basic_core.Enum_declaration _
                  | Basic_core.Constr_declaration _
                  | Basic_core.List_declaration _ -> false)
                resolver.declarations
            with
            | Some (Basic_core.Record_declaration record) ->
                (match
                   List.find_opt
                     (fun (value : Basic_core.record_field) ->
                       String.equal (key value.field_name)
                         (key source_field.name.spelling))
                     record.fields
                 with
                 | Some value -> Ok value
                 | None ->
                     error_at field.span unknown_field
                       (Printf.sprintf "unknown field %S in record %S"
                          field.spelling reference.name))
            | _ ->
                error_at field.span unknown_field
                  (Printf.sprintf "unknown record %S" reference.name)))
  | _ ->
      error_at field.span unknown_field
        (Printf.sprintf "unknown record %S" reference.name)
