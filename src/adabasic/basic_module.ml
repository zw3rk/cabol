(** EP-ADABASIC M3: USES module loading — files before mining.

    [load] resolves every USES name, in order: [name.abas] beside the
    importing file, then the library embedded in the binary
    ([Basic_embedded_lib]), then the mined [Family_datums] set (which
    carries shapes, not declarations). A name that resolves nowhere is
    a located check error; a module file that declares a different
    MODULE name, or carries a VALIDATOR, is refused at the line.

    A module file holds TYPE and FUNCTION declarations inside the
    provisional [MODULE <name>] … [END MODULE] wrapper (the existing
    declaration syntax, parsed by the existing sub-parsers). Loaded
    CONSTR declarations merge into the program for redeemer-label
    resolution; loaded FUNCTIONs merge for calls; loaded RECORD types
    stay out of the program (the DIM gate owns source-declared types)
    and resolve datum DIMs through [Basic_datum_module] instead. *)

module Ast = Syntax_ast
module Datums = Family_datums
module Expression_parser = Syntax_expression_parser

type error = Syntax.error

let malformed = "ABAS-E2101"
let nowhere = "ABAS-E2285"

let error_at span code message = Error { Syntax.code; message; span }
let key = String.lowercase_ascii

type loaded = {
  use_span : Syntax.span;
  module_name : string;
  origin : [ `Sibling of string | `Embedded ];
  types : Ast.type_declaration list;
  functions : Ast.function_declaration list;
}

let is_keyword keyword (token : Syntax.token) =
  match token.Syntax.kind with
  | Syntax.Keyword found -> found = keyword
  | _ -> false

let is_soft_head spelling (token : Syntax.token) =
  match token.Syntax.kind with
  | Syntax.Identifier found ->
      String.equal (String.uppercase_ascii found) spelling
  | _ -> false

let identifier_of_token (token : Syntax.token) :
    (Ast.identifier, error) result =
  match token.Syntax.kind with
  | Syntax.Identifier spelling -> Ok { Ast.spelling; span = token.Syntax.span }
  | _ ->
      error_at token.Syntax.span malformed "expected a module name"

(* Parse one module file: MODULE <name>, TYPE/FUNCTION declarations, END
   MODULE. No VALIDATOR, no USES, nothing else. *)
let parse_module ~filename source =
  match Syntax.lex ~filename source with
  | Error error -> Error error
  | Ok lines -> (
      let array =
        lines
        |> List.filter (fun line -> Syntax.logical_tokens line <> [])
        |> Array.of_list
      in
      let eof_span () =
        { Syntax.start = { Syntax.filename; line = 1; column = 1 };
          stop = { Syntax.filename; line = 1; column = 1 } }
      in
      let tokens index = Syntax.logical_tokens array.(index) in
      let is_end_module line_tokens =
        match line_tokens with
        | [ end_token; module_token ] ->
            is_keyword Syntax.End end_token
            && is_soft_head "MODULE" module_token
        | _ -> false
      in
      let line_span index =
        match tokens index with
        | token :: _ -> token.Syntax.span
        | [] -> eof_span ()
      in
      let header =
        if Array.length array = 0 then
          error_at (eof_span ()) malformed
            "expected MODULE <name> (empty module file)"
        else
          match tokens 0 with
          | [ module_token; name_token ]
            when is_soft_head "MODULE" module_token -> (
              match identifier_of_token name_token with
              | Error _ ->
                  error_at name_token.Syntax.span malformed
                    "MODULE requires a module name"
              | Ok name -> Ok name)
          | token :: _ ->
              error_at token.Syntax.span malformed
                "expected MODULE <name>"
          | [] -> assert false
      in
      match header with
      | Error error -> Error error
      | Ok name -> (
          let rec declarations cursor reversed_types reversed_functions =
            if cursor >= Array.length array then
              error_at (eof_span ()) malformed
                "MODULE requires END MODULE"
            else if is_end_module (tokens cursor) then
              if cursor <> Array.length array - 1 then
                error_at (line_span (cursor + 1)) malformed
                  "unexpected trailing source"
              else
                Ok
                  ( name,
                    List.rev reversed_types,
                    List.rev reversed_functions )
            else
              match tokens cursor with
              | token :: _ when is_keyword Syntax.Type token -> (
                  match Syntax_type_parser.parse array cursor with
                  | Error error -> Error error
                  | Ok (declaration, next) ->
                      declarations next (declaration :: reversed_types)
                        reversed_functions)
              | token :: _
                when is_keyword Syntax.Function token -> (
                  match
                    Syntax_function_parser.parse array ~index:cursor
                      ~parse_expression:
                        Expression_parser.parse_full_expression
                  with
                  | Error error -> Error error
                  | Ok (declaration, next) ->
                      declarations next reversed_types
                        (declaration :: reversed_functions))
              | token :: _ when is_keyword Syntax.Validator token ->
                  error_at token.Syntax.span malformed
                    "MODULE files carry TYPE and FUNCTION declarations only \
                     (no VALIDATOR)"
              | token :: _ ->
                  error_at token.Syntax.span malformed
                    "expected TYPE, FUNCTION, or END MODULE"
              | [] -> assert false
          in
          declarations 1 [] []))

let read_file path =
  try
    let channel = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () ->
        let length = in_channel_length channel in
        Ok (really_input_string channel length))
  with Sys_error _ -> Error ()

(* Resolve every USES name to its file-backed declarations (mined-only
   modules carry no declarations and resolve later, per type). Uses are
   deduplicated; the first spelling wins. *)
let load ~(filename : string option) (uses : Ast.identifier list) :
    (loaded list, error) result =
  let seen = Hashtbl.create (List.length uses) in
  let rec walk reversed = function
    | [] -> Ok (List.rev reversed)
    | (use : Ast.identifier) :: rest ->
        if Hashtbl.mem seen (key use.Ast.spelling) then walk reversed rest
        else (
          Hashtbl.add seen (key use.Ast.spelling) ();
          let sibling =
            match filename with
            | None -> None
            | Some importing ->
                let path =
                  Filename.concat (Filename.dirname importing)
                    (use.Ast.spelling ^ ".abas")
                in
                (match read_file path with
                | Ok content -> Some (path, content)
                | Error () -> None)
          in
          let file_backed =
            match sibling with
            | Some (path, content) -> Some (`Sibling path, content)
            | None -> (
                match Basic_embedded_lib.find use.Ast.spelling with
                | Some content -> Some (`Embedded, content)
                | None -> None)
          in
          (match file_backed with
          | Some (origin, content) -> (
              let origin_filename =
                match origin with
                | `Sibling path -> path
                | `Embedded -> use.Ast.spelling ^ ".abas (embedded)"
              in
              match parse_module ~filename:origin_filename content with
              | Error error -> Error error
              | Ok (declared, types, functions) ->
                  if
                    not
                      (String.equal (key declared.Ast.spelling)
                         (key use.Ast.spelling))
                  then
                    error_at use.Ast.span nowhere
                      (Printf.sprintf
                         "USES module %S resolves to a file declaring MODULE \
                          %S (names must match)"
                         use.Ast.spelling declared.Ast.spelling)
                  else
                    walk
                      ({ use_span = use.Ast.span;
                         module_name = declared.Ast.spelling; origin; types;
                         functions }
                      :: reversed)
                      rest)
          | None -> (
              match Datums.find use.Ast.spelling with
              | Some _ -> walk reversed rest
              | None ->
                  let sibling_hint =
                    match filename with
                    | None -> "no importing file"
                    | Some importing ->
                        Filename.concat (Filename.dirname importing)
                          (use.Ast.spelling ^ ".abas")
                  in
                  error_at use.Ast.span nowhere
                    (Printf.sprintf
                       "USES module %S resolves nowhere (no %S beside the \
                        importing file, no embedded library, not in the \
                        mined module set)"
                       use.Ast.spelling sibling_hint))))
  in
  walk [] uses

(* Loaded CONSTR declarations and FUNCTIONs join the program (source
   declarations first, so the source shadows modules on lookup).
   Loaded RECORD types stay out — datum DIMs resolve them through
   [Basic_datum_module], never the source gate. *)
let merge (program : Ast.program) (modules : loaded list) : Ast.program =
  let constrs =
    List.concat_map
      (fun loaded ->
        List.filter_map
          (fun (declaration : Ast.type_declaration) ->
            match declaration.Ast.node with
            | Ast.Constr _ -> Some declaration
            | _ -> None)
          loaded.types)
      modules
  in
  let functions =
    List.concat_map (fun loaded -> loaded.functions) modules
  in
  { program with
    Ast.type_declarations = program.Ast.type_declarations @ constrs;
    functions = program.Ast.functions @ functions }

(* A loaded RECORD type by name, with its owning module, for datum
   DIM resolution (first USES module wins). *)
let find_record (modules : loaded list) (name : string) :
    (loaded * Ast.type_declaration) option =
  List.find_map
    (fun loaded ->
      match
        List.find_opt
          (fun (declaration : Ast.type_declaration) ->
            match declaration.Ast.node with
            | Ast.Record (record_name, _) ->
                String.equal (key record_name.Ast.spelling) (key name)
            | _ -> false)
          loaded.types
      with
      | Some declaration -> Some (loaded, declaration)
      | None -> None)
    modules
