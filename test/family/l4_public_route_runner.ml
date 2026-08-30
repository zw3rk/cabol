(** Strict bridge from the generated family census to the forty production
    public compile-route authorities.

    This module does not execute a frontend. It resolves the one source file
    that owns each public compile invocation and retains every supporting
    source binding for review. *)

module Evidence = Cabol_family_evidence

type error = {
  code : string;
  location : string;
  message : string;
}

exception Reject of error

let reject code location message = raise (Reject { code; location; message })

let error_code error = error.code
let error_location error = error.location
let error_message error = error.message

type source = {
  source_id : string;
  source_role : string;
  source_path : string;
  source_bytes : bytes;
  source_sha256 : string;
}

type route = {
  route_policy : string;
  route_language : string;
  route_language_id : string;
  route_variant : string;
  route_profile_id : string;
  route_compile_source : source;
  route_support_sources : source list;
}

type t = { route_values : route list }

module Source = struct
  type t = source
  let id value = value.source_id
  let role value = value.source_role
  let path value = value.source_path
  let bytes value = Bytes.copy value.source_bytes
  let sha256 value = value.source_sha256
end

module Route = struct
  type t = route
  let policy value = value.route_policy
  let language value = value.route_language
  let language_id value = value.route_language_id
  let variant value = value.route_variant
  let route_profile_id value = value.route_profile_id
  let compile_source value = value.route_compile_source
  let support_sources value = value.route_support_sources
end

let routes value = value.route_values

let assoc location = function
  | `Assoc fields -> fields
  | _ -> reject "wrong-type" location "expected an object"

let list location = function
  | `List values -> values
  | _ -> reject "wrong-type" location "expected an array"

let string location = function
  | `String value -> value
  | _ -> reject "wrong-type" location "expected a string"

let integer location = function
  | `Int value -> value
  | _ -> reject "wrong-type" location "expected an integer"

let field fields location name =
  match List.assoc_opt name fields with
  | Some value -> value
  | None -> reject "missing-field" (location ^ "." ^ name) "missing field"

let require_schema root =
  let fields = field root "$" "schema" |> assoc "$.schema" in
  let name = field fields "$.schema" "name" |> string "$.schema.name" in
  let version =
    field fields "$.schema" "version" |> integer "$.schema.version"
  in
  if not (String.equal name "cabol.family-contract-coverage") || version <> 5
  then reject "unsupported-schema" "$.schema"
      "expected cabol.family-contract-coverage version 5"

let require_inventory_count root =
  let inventory =
    field root "$" "inventory_assertion" |> assoc "$.inventory_assertion"
  in
  let count =
    field inventory "$.inventory_assertion" "implementation_total"
    |> integer "$.inventory_assertion.implementation_total"
  in
  if count <> 40 then
    reject "implementation-count" "$.inventory_assertion.implementation_total"
      "the census must declare exactly forty implementations"

type source_row = {
  row_id : string;
  row_path : string;
  row_length : int;
  row_sha256 : string;
  row_policy : string option;
  row_variants : string list;
}

let option_string location = function
  | `Null -> None
  | `String value -> Some value
  | _ -> reject "wrong-type" location "expected a string or null"

let string_list location value =
  list location value
  |> List.mapi (fun index item ->
         string (Printf.sprintf "%s[%d]" location index) item)

let parse_source_row index = function
  | `List
      [ id; path; length; digest; _classification; policy; variants;
        _true_to_form; _equivalence_group; _route_profile; _invalid_source;
        _artifact_profile; _declared_level; _first_gate ] ->
      let base = Printf.sprintf "$.source_rows[%d]" index in
      let row_id = string (base ^ ".id") id in
      { row_id;
        row_path = string (base ^ ".path") path;
        row_length = integer (base ^ ".bytes") length;
        row_sha256 = string (base ^ ".sha256") digest;
        row_policy = option_string (base ^ ".policy") policy;
        row_variants = string_list (base ^ ".variants") variants }
  | _ ->
      reject "source-row-shape" (Printf.sprintf "$.source_rows[%d]" index)
        "source row does not match the version-5 column contract"

let source_table root =
  let rows = field root "$" "source_rows" |> list "$.source_rows" in
  let table = Hashtbl.create (List.length rows) in
  List.iteri
    (fun index json ->
      let row = parse_source_row index json in
      if Hashtbl.mem table row.row_id then
        reject "duplicate-source" ("$.source_rows[" ^ row.row_id ^ "]")
          "source id occurs more than once";
      Hashtbl.add table row.row_id row)
    rows;
  table

let language_id location = function
  | "PasCard" -> "pascard"
  | "AdaBasic" -> "adabasic"
  | "Karda" -> "karda"
  | "CardaLog" -> "cardalog"
  | value -> reject "unknown-language" location ("unknown language " ^ value)

let split_path value = String.split_on_char '/' value

let validate_relative_source_path location path =
  let components = split_path path in
  if not (Filename.is_relative path) || components = []
     || List.exists
          (fun item ->
            String.equal item "" || String.equal item "." || String.equal item "..")
          components
  then reject "invalid-source-path" location "source path must be normalized and relative";
  components

let is_within ~root path =
  let prefix = root ^ Filename.dir_sep in
  String.equal path root
  || (String.length path > String.length prefix
      && String.sub path 0 (String.length prefix) = prefix)

let read_exact_source ~repo_root ~language_id ~suffix row role =
  let location = "$.source_rows[" ^ row.row_id ^ "]" in
  let components = validate_relative_source_path (location ^ ".path") row.row_path in
  if not (List.mem language_id components) then
    reject "source-language" (location ^ ".path")
      "source path does not contain the owning language directory";
  if not (Filename.check_suffix row.row_path suffix) then
    reject "source-suffix" (location ^ ".path")
      "source suffix does not match the production route profile";
  let path = Filename.concat repo_root row.row_path in
  let stat =
    try Unix.lstat path
    with Unix.Unix_error (reason, _, _) ->
      reject "source-read" (location ^ ".path") (Unix.error_message reason)
  in
  if stat.Unix.st_kind <> Unix.S_REG then
    reject "source-not-regular" (location ^ ".path")
      "source is not a regular file";
  let canonical =
    try Unix.realpath path
    with Unix.Unix_error (reason, _, _) ->
      reject "source-read" (location ^ ".path") (Unix.error_message reason)
  in
  if not (is_within ~root:repo_root canonical) then
    reject "source-escape" (location ^ ".path")
      "source resolves outside the repository root";
  let bytes =
    try
      In_channel.with_open_bin canonical (fun channel ->
          Bytes.of_string (In_channel.input_all channel))
    with Sys_error message -> reject "source-read" (location ^ ".path") message
  in
  if row.row_length < 0 || Bytes.length bytes <> row.row_length then
    reject "source-length" (location ^ ".bytes")
      "source byte length does not match the census";
  let digest = Cabol_common.Sha256.hex_bytes bytes in
  if not (String.equal digest row.row_sha256) then
    reject "source-digest" (location ^ ".sha256")
      "source SHA-256 does not match the census";
  { source_id = row.row_id;
    source_role = role;
    source_path = row.row_path;
    source_bytes = bytes;
    source_sha256 = digest }

let profile_for ~policy ~language ~variant location =
  let route_language_id = language_id (location ^ ".language") language in
  let cell_id = String.lowercase_ascii policy in
  let profile =
    Evidence.Family_production_registry.route_profile_id
      ~language_id:route_language_id ~cell_id ~variant
  in
  let nominal =
    match Evidence.Route_profile_id.of_string profile with
    | Some value -> value
    | None -> reject "invalid-route-profile" location "derived route id is invalid"
  in
  let authority =
    match Evidence.Route_authority.lookup nominal with
    | Some value -> value
    | None -> reject "unknown-route-profile" location
        ("route is not enrolled: " ^ profile)
  in
  let identity = Evidence.Route_authority.identity authority in
  let actual_language =
    Evidence.Identity.language_id identity |> Evidence.Language_id.to_string
  and actual_cell =
    Evidence.Identity.cell_id identity |> Evidence.Cell_id.to_string
  and actual_route =
    Evidence.Identity.route_profile_id identity
    |> Evidence.Route_profile_id.to_string
  and actual_operation =
    Evidence.Identity.operation identity |> Evidence.Operation.to_string
  in
  if not (String.equal actual_language route_language_id)
     || not (String.equal actual_cell cell_id)
     || not (String.equal actual_route profile)
     || not (String.equal actual_operation "compile")
  then reject "route-authority-mismatch" location
      "production route identity does not match the census row";
  (route_language_id, profile, authority)

let parse_binding location = function
  | `List [ id; role ] ->
      (string (location ^ ".source_id") id,
       string (location ^ ".role") role)
  | _ -> reject "source-binding-shape" location
      "source binding must contain a source id and role"

let select_entrypoint location bindings =
  match bindings with
  | [ source ] -> (source, [])
  | _ ->
      let selected, support =
        List.partition
          (fun source -> String.equal source.source_role "action-dispatch")
          bindings
      in
      (match selected with
       | [ source ] -> (source, support)
       | _ -> reject "compile-source-role" location
           "a multi-source route needs exactly one action-dispatch binding")

let parse_implementation ~repo_root ~sources index = function
  | `List [ policy; language; variant; bindings; _declared_level; _first_gate ] ->
      let location = Printf.sprintf "$.implementation_rows[%d]" index in
      let route_policy = string (location ^ ".policy") policy
      and route_language = string (location ^ ".language") language
      and route_variant = string (location ^ ".variant") variant in
      let route_language_id, route_profile_id, authority =
        profile_for ~policy:route_policy ~language:route_language
          ~variant:route_variant location
      in
      let suffix =
        Evidence.Route_profile_d1.source_suffix authority
        |> Evidence.Route_profile_d1.Source_suffix.to_string
      in
      let parsed_bindings =
        list (location ^ ".source_bindings") bindings
        |> List.mapi (fun binding_index json ->
               let binding_location =
                 Printf.sprintf "%s.source_bindings[%d]" location binding_index
               in
               let id, role = parse_binding binding_location json in
               let row =
                 match Hashtbl.find_opt sources id with
                 | Some value -> value
                 | None -> reject "unknown-source" binding_location
                     ("unknown source id " ^ id)
               in
               if row.row_policy <> Some route_policy then
                 reject "source-policy" binding_location
                   "source policy does not match its implementation";
               read_exact_source ~repo_root ~language_id:route_language_id
                 ~suffix row role)
      in
      if parsed_bindings = [] then
        reject "compile-source-role" (location ^ ".source_bindings")
          "implementation has no source binding";
      let ids = List.map Source.id parsed_bindings in
      if List.length ids <> List.length (List.sort_uniq String.compare ids) then
        reject "duplicate-source-binding" (location ^ ".source_bindings")
          "implementation repeats a source binding";
      let route_compile_source, route_support_sources =
        select_entrypoint (location ^ ".source_bindings") parsed_bindings
      in
      let selected_row = Hashtbl.find sources route_compile_source.source_id in
      if not (List.mem route_variant selected_row.row_variants) then
        reject "compile-source-variant" (location ^ ".source_bindings")
          "selected compile source does not declare the route variant";
      { route_policy;
        route_language;
        route_language_id;
        route_variant;
        route_profile_id;
        route_compile_source;
        route_support_sources }
  | _ ->
      reject "implementation-row-shape"
        (Printf.sprintf "$.implementation_rows[%d]" index)
        "implementation row does not match the version-5 column contract"

let parse ~repo_root json =
  let repo_root =
    try Unix.realpath repo_root
    with Unix.Unix_error (reason, _, _) ->
      reject "repository-root" "$repo_root" (Unix.error_message reason)
  in
  let root = assoc "$" json in
  require_schema root;
  require_inventory_count root;
  if Evidence.Route_authority.count () <> 40 then
    reject "production-route-count" "$production_registry"
      "production registry must contain exactly forty routes";
  let sources = source_table root in
  let implementation_json =
    field root "$" "implementation_rows" |> list "$.implementation_rows"
  in
  if List.length implementation_json <> 40 then
    reject "implementation-count" "$.implementation_rows"
      "the census must contain exactly forty implementation rows";
  let seen = Hashtbl.create 40 in
  let route_values =
    List.mapi
      (fun index json ->
        let route = parse_implementation ~repo_root ~sources index json in
        if Hashtbl.mem seen route.route_profile_id then
          reject "duplicate-route"
            (Printf.sprintf "$.implementation_rows[%d]" index)
            ("route occurs more than once: " ^ route.route_profile_id);
        Hashtbl.add seen route.route_profile_id ();
        route)
      implementation_json
  in
  if Hashtbl.length seen <> Evidence.Route_authority.count () then
    reject "route-set-mismatch" "$.implementation_rows"
      "census routes do not cover the production registry";
  { route_values }

let load_bytes ~repo_root raw =
  try
    let text = Bytes.to_string raw in
    Family_strict_json.check_no_duplicate_keys text;
    let json = Yojson.Safe.from_string text in
    Ok (parse ~repo_root json)
  with
  | Family_strict_json.Duplicate_key key ->
      Error { code = "duplicate-key"; location = "$." ^ key;
              message = "duplicate JSON object key" }
  | Family_strict_json.Invalid_json message | Yojson.Json_error message ->
      Error { code = "invalid-json"; location = "$"; message }
  | Reject error -> Error error

let load_file ~repo_root path =
  try
    let raw =
      In_channel.with_open_bin path (fun channel ->
          Bytes.of_string (In_channel.input_all channel))
    in
    load_bytes ~repo_root raw
  with Sys_error message ->
    Error { code = "coverage-read"; location = "$coverage"; message }
