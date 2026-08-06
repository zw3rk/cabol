(** AdaBasic ABAS-0 minimal surface: line-oriented keyword dialect.

    Supports a teaching subset:
      PROGRAM name
      DIM x AS INT = n
      REQUIRE x > 0
      IF cond THEN ... ELSE ... END IF  (single-line IF only in v0)
      ACCEPT / REJECT msg
      EVALUATE x WHEN tag ... WHEN OTHER ... END EVALUATE  (deferred → IR)

    High-quality errors include line numbers. Maps into [Basic_ir]. *)

open Basic_ir
open Cabol_backend

type parse_error = { line : int; message : string }

let err line message = Error { line; message }

let trim = String.trim

let parse_int s =
  try Ok (int_of_string (trim s)) with _ -> Error ("not an int: " ^ s)

(** Split "DIM x AS INT = 5" *)
let parse_dim line =
  (* DIM <name> AS INT = <int> *)
  match String.split_on_char ' ' (trim line) with
  | "DIM" :: name :: "AS" :: "INT" :: "=" :: n :: [] -> (
      match parse_int n with
      | Ok i ->
          Ok
            (fun body ->
              Dim { name; ty = TInt; init = Lit_int i; body })
      | Error m -> Error m)
  | "DIM" :: name :: "AS" :: "BOOL" :: "=" :: b :: [] ->
      let bv =
        match String.lowercase_ascii b with
        | "true" -> Ok true
        | "false" -> Ok false
        | _ -> Error "BOOL init must be true/false"
      in
      (match bv with
      | Error m -> Error m
      | Ok v ->
          Ok
            (fun body ->
              Dim { name; ty = TBool; init = Lit_bool v; body }))
  | _ -> Error "expected: DIM name AS INT|BOOL = literal"

let parse_require line =
  (* REQUIRE <name> > <int> *)
  match String.split_on_char ' ' (trim line) with
  | "REQUIRE" :: name :: ">" :: n :: [] -> (
      match parse_int n with
      | Ok i ->
          Ok
            (fun cont ->
              Require
                {
                  cond = Gt (Var name, Lit_int i);
                  message = Printf.sprintf "REQUIRE %s > %d failed" name i;
                  cont;
                })
      | Error m -> Error m)
  | _ -> Error "expected: REQUIRE name > int"

let parse_program (src : string) : (program, parse_error) result =
  let lines =
    src |> String.split_on_char '\n'
    |> List.mapi (fun i l -> (i + 1, trim l))
    |> List.filter (fun (_, l) -> l <> "" && not (String.starts_with ~prefix:"'" l))
  in
  match lines with
  | (ln, l) :: rest when String.starts_with ~prefix:"PROGRAM " l ->
      let name = String.sub l 8 (String.length l - 8) |> trim in
      if name = "" then err ln "PROGRAM needs a name"
      else
        let rec build ~stack ~final = function
          | [] -> (
              match (stack, final) with
              | [], Some body ->
                  Ok
                    {
                      name;
                      params = [ "ctx" ];
                      body;
                      type_table = Basic_types.empty_table;
                    }
              | [], None -> err ln "empty program body"
              | _ -> err ln "unclosed IF/block")
          | (line_no, line) :: xs -> (
              let ul = String.uppercase_ascii line in
              if ul = "ACCEPT" then
                build ~stack ~final:(Some Accept) xs
              else if String.starts_with ~prefix:"REJECT " ul then
                let msg = String.sub line 7 (String.length line - 7) |> trim in
                build ~stack ~final:(Some (Reject msg)) xs
              else if String.starts_with ~prefix:"DIM " ul then (
                match parse_dim line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~stack ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if String.starts_with ~prefix:"REQUIRE " ul then (
                match parse_require line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~stack ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else err line_no ("unknown statement: " ^ line))
        in
        build ~stack:[] ~final:None rest
  | (ln, _) :: _ -> err ln "program must start with PROGRAM name"
  | [] -> err 1 "empty source"

let parse_and_compile (src : string) : Compile.compile_outcome =
  match parse_program src with
  | Error { line; message } ->
      {
        Compile.artifacts = None;
        diagnostics =
          [
            Cabol_backend.Diagnostic.error
              ~code:"ABAS-PARSE"
              ~message:(Printf.sprintf "line %d: %s" line message)
              ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"adabasic" ();
          ];
      }
  | Ok p -> compile_program p
