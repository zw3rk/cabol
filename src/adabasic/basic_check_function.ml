open Syntax
open Syntax_ast

module String_map = Map.Make (String)
module String_set = Set.Make (String)

let key name = String.lowercase_ascii name
let duplicate_function = "ABAS-E2223"
let function_name_collision = "ABAS-E2224"
let duplicate_function_parameter = "ABAS-E2225"
let unknown_function = "ABAS-E2226"
let error_at span code message = Error { code; message; span }

let parse_type resolver (name : Syntax_ast.type_name) =
  Basic_type_check.resolve_ordinary_type resolver name

(* Lane 99 r18 (ADDENDUM 12(8)), narrowed lane 99 r20: the
   compile-time provenance of each FUNCTION's RETURN value, so a known
   byte literal a helper RETURNS still reaches the txid slot gate
   (ABAS-E2317). Computed from RETURN sources alone (no checking): a
   literal is known, a name in a helper body can only be a parameter
   (dynamic, so bytes passed through a parameter keep the
   nominal-TxId-type refusals ABAS-E2206 / E2228 / E2245), a call
   resolves to the callee's origin (a cycle, refused later as
   recursive, resolves dynamic here). *)
let compute_return_origins
    (declarations : Syntax_ast.function_declaration list) =
  let returns =
    List.fold_left
      (fun acc (declaration : Syntax_ast.function_declaration) ->
        String_map.add (key declaration.name.spelling)
          declaration.return_expression acc)
      String_map.empty declarations
  in
  let rec origin_of seen (source : Syntax_ast.expr) =
    match source.node with
    | String value ->
        Basic_core.Origin_known_bytes (String.length value)
    | Call (callee, _) when String.equal (key callee.spelling) "paymentkeyhash" ->
        Basic_core.Origin_known_key
    | Call (callee, _) -> (
        let callee_key = key callee.spelling in
        if String_set.mem callee_key seen then Basic_core.Origin_dynamic
        else
          match String_map.find_opt callee_key returns with
          | None -> Basic_core.Origin_dynamic
          | Some body ->
              origin_of (String_set.add callee_key seen) body)
    | Parenthesized inner -> origin_of seen inner
    | _ -> Basic_core.Origin_dynamic
  in
  String_map.mapi
    (fun name body -> origin_of (String_set.singleton name) body)
    returns

let collect_function_signatures resolver ~envelope_name ~type_names
    ~validator_names ~builtin_type_names functions =
  let return_origins = compute_return_origins functions in
  let return_origin_of name_key =
    Option.value ~default:Basic_core.Origin_dynamic
      (String_map.find_opt name_key return_origins)
  in
  let rec parameter_signatures seen reversed = function
    | [] -> Ok (List.rev reversed)
    | (parameter : Syntax_ast.function_parameter) :: rest ->
        let parameter_key = key parameter.name.spelling in
        if String_set.mem parameter_key seen then
          error_at parameter.name.span duplicate_function_parameter
            (Printf.sprintf "duplicate or case-folded FUNCTION parameter %S"
               parameter.name.spelling)
        else
          (match parse_type resolver parameter.type_name with
           | Error error -> Error error
           | Ok typ ->
               let value =
                 { Basic_core.declared_name = parameter.name.spelling;
                   typ; span = parameter.span }
               in
               parameter_signatures
                 (String_set.add parameter_key seen)
                 (value :: reversed) rest)
  in
  let rec loop seen signatures reversed = function
    | [] -> Ok (signatures, List.rev reversed)
    | (declaration : Syntax_ast.function_declaration) :: rest ->
        let name_key = key declaration.name.spelling in
        (match
           Basic_check_intrinsic.reserved_function_collision declaration.name
         with
         | Some (code, message) -> error_at declaration.name.span code message
         | None when String_set.mem name_key seen ->
          error_at declaration.name.span duplicate_function
            (Printf.sprintf "duplicate or case-folded FUNCTION name %S"
               declaration.name.spelling)
         | None when String.equal name_key (key envelope_name)
                || String_set.mem name_key type_names
                || String_set.mem name_key validator_names
                || String_set.mem name_key builtin_type_names ->
          error_at declaration.name.span function_name_collision
            (Printf.sprintf
               "FUNCTION name %S collides with the envelope, a validator, or a type name"
               declaration.name.spelling)
         | None ->
          (match parameter_signatures String_set.empty [] declaration.parameters with
           | Error error -> Error error
           | Ok parameters ->
               (match parse_type resolver declaration.return_type with
                | Error error -> Error error
                | Ok return_type ->
                    let signature =
                      { Basic_core.name = declaration.name.spelling;
                        parameters; return_type; span = declaration.span;
                        return_origin = return_origin_of name_key }
                    in
                    loop (String_set.add name_key seen)
                      (String_map.add name_key signature signatures)
                      (signature :: reversed) rest)))
  in
  loop String_set.empty String_map.empty [] functions
