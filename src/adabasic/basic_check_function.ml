open Syntax
open Syntax_ast

module String_map = Map.Make (String)
module String_set = Set.Make (String)

let key name = String.lowercase_ascii name
let duplicate_function = "ABAS-E2223"
let function_name_collision = "ABAS-E2224"
let duplicate_function_parameter = "ABAS-E2225"
let signer_present_function_collision = "ABAS-E2234"
let unknown_function = "ABAS-E2226"
let error_at span code message = Error { code; message; span }

let parse_type resolver (name : Syntax_ast.type_name) =
  Basic_type_check.resolve_type resolver name

let collect_function_signatures resolver ~envelope_name ~type_names
    ~validator_names ~builtin_type_names functions =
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
        if String.equal name_key "signer_present" then
          error_at declaration.name.span signer_present_function_collision
            (Printf.sprintf
               "FUNCTION name %S is reserved for the SIGNER_PRESENT intrinsic"
               declaration.name.spelling)
        else if String_set.mem name_key seen then
          error_at declaration.name.span duplicate_function
            (Printf.sprintf "duplicate or case-folded FUNCTION name %S"
               declaration.name.spelling)
        else if String.equal name_key (key envelope_name)
                || String_set.mem name_key type_names
                || String_set.mem name_key validator_names
                || String_set.mem name_key builtin_type_names
        then
          error_at declaration.name.span function_name_collision
            (Printf.sprintf
               "FUNCTION name %S collides with the envelope, a validator, or a type name"
               declaration.name.spelling)
        else
          (match parameter_signatures String_set.empty [] declaration.parameters with
           | Error error -> Error error
           | Ok parameters ->
               (match parse_type resolver declaration.return_type with
                | Error error -> Error error
                | Ok return_type ->
                    let signature =
                      { Basic_core.name = declaration.name.spelling;
                        parameters; return_type; span = declaration.span }
                    in
                    loop (String_set.add name_key seen)
                      (String_map.add name_key signature signatures)
                      (signature :: reversed) rest))
  in
  loop String_set.empty String_map.empty [] functions
