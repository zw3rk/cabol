(** AdaBasic ABAS-0 surface: line-oriented keyword dialect.

    Supports a teaching subset:
      PROGRAM name
      DIM x AS INT = n
      DIM b AS BOOL = true|false
      REQUIRE x > n | x >= n | x = n
      IF name > n THEN ACCEPT ELSE REJECT msg   (single-line IF)
      ACCEPT / REJECT [msg]

    High-quality errors include line numbers. Maps into [Basic_ir].
    EVALUATE multi-line remains host-IR only for now (ABAS-0 deferral). *)

open Basic_ir
open Cabol_backend

type parse_error = { line : int; message : string }

let err line message = Error { line; message }

let trim = String.trim

let parse_int s =
  try Ok (int_of_string (trim s)) with _ -> Error ("not an int: " ^ s)

let tokens (s : string) : string list =
  s |> String.split_on_char ' '
  |> List.map trim
  |> List.filter (fun t -> t <> "")

(** Split "DIM x AS INT = 5" *)
let parse_dim line =
  match tokens line with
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
  match tokens line with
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
  | "REQUIRE" :: name :: ">=" :: n :: [] -> (
      match parse_int n with
      | Ok i ->
          Ok
            (fun cont ->
              Require
                {
                  cond = Ge (Var name, Lit_int i);
                  message = Printf.sprintf "REQUIRE %s >= %d failed" name i;
                  cont;
                })
      | Error m -> Error m)
  | "REQUIRE" :: name :: "=" :: n :: [] -> (
      match parse_int n with
      | Ok i ->
          Ok
            (fun cont ->
              Require
                {
                  cond = Eq (Var name, Lit_int i);
                  message = Printf.sprintf "REQUIRE %s = %d failed" name i;
                  cont;
                })
      | Error m -> Error m)
  | _ -> Error "expected: REQUIRE name >|>=|= int"

(** Single-line: IF name > n THEN ACCEPT ELSE REJECT msg… *)
let parse_if_line line =
  match tokens line with
  | "IF" :: name :: ">" :: n :: "THEN" :: "ACCEPT" :: "ELSE" :: "REJECT" :: msg_toks
    -> (
      match parse_int n with
      | Error m -> Error m
      | Ok i ->
          let msg =
            if msg_toks = [] then "else"
            else String.concat " " msg_toks
          in
          Ok
            (If_then
               {
                 cond = Gt (Var name, Lit_int i);
                 then_s = Accept;
                 else_s = Reject msg;
               }))
  | "IF" :: name :: ">=" :: n :: "THEN" :: "ACCEPT" :: "ELSE" :: "REJECT" :: msg_toks
    -> (
      match parse_int n with
      | Error m -> Error m
      | Ok i ->
          let msg =
            if msg_toks = [] then "else"
            else String.concat " " msg_toks
          in
          Ok
            (If_then
               {
                 cond = Ge (Var name, Lit_int i);
                 then_s = Accept;
                 else_s = Reject msg;
               }))
  | _ ->
      Error
        "expected: IF name >|>= int THEN ACCEPT ELSE REJECT [msg]"

let parse_program (src : string) : (program, parse_error) result =
  let lines =
    src |> String.split_on_char '\n'
    |> List.mapi (fun i l -> (i + 1, trim l))
    |> List.filter (fun (_, l) ->
           l <> "" && not (String.starts_with ~prefix:"'" l))
  in
  match lines with
  | (ln, l) :: rest when String.starts_with ~prefix:"PROGRAM " l ->
      let name = String.sub l 8 (String.length l - 8) |> trim in
      if name = "" then err ln "PROGRAM needs a name"
      else
        let rec build ~final = function
          | [] -> (
              match final with
              | Some body ->
                  Ok
                    {
                      name;
                      params = [ "ctx" ];
                      body;
                      type_table = Basic_types.empty_table;
                    }
              | None -> err ln "empty program body")
          | (line_no, line) :: xs -> (
              let ul = String.uppercase_ascii line in
              if ul = "ACCEPT" then build ~final:(Some Accept) xs
              else if String.starts_with ~prefix:"REJECT" ul then
                let msg =
                  if String.length line <= 6 then "reject"
                  else String.sub line 7 (String.length line - 7) |> trim
                in
                let msg = if msg = "" then "reject" else msg in
                build ~final:(Some (Reject msg)) xs
              else if String.starts_with ~prefix:"DIM " ul then (
                match parse_dim line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if String.starts_with ~prefix:"REQUIRE " ul then (
                match parse_require line with
                | Error m -> err line_no m
                | Ok wrap -> (
                    match build ~final xs with
                    | Error e -> Error e
                    | Ok p -> Ok { p with body = wrap p.body }))
              else if String.starts_with ~prefix:"IF " ul then (
                match parse_if_line line with
                | Error m -> err line_no m
                | Ok stmt -> build ~final:(Some stmt) xs)
              else err line_no ("unknown statement: " ^ line))
        in
        build ~final:None rest
  | (ln, _) :: _ -> err ln "program must start with PROGRAM name"
  | [] -> err 1 "empty source"

(** ABAS-0 formatter prototype — reconstruct a readable surface form. *)
let rec pp_stmt = function
  | Accept -> "ACCEPT"
  | Reject msg -> "REJECT " ^ msg
  | Dim { name; ty; init; body } ->
      let ty_s =
        match ty with
        | TInt -> "INT"
        | TBool -> "BOOL"
        | TEnum e -> "ENUM " ^ e
      in
      let init_s =
        match init with
        | Lit_int n -> string_of_int n
        | Lit_bool b -> if b then "true" else "false"
        | Lit_enum t -> t
        | _ -> "?"
      in
      Printf.sprintf "DIM %s AS %s = %s\n%s" name ty_s init_s (pp_stmt body)
  | Require { cond; cont; _ } ->
      let cond_s =
        match cond with
        | Gt (Var x, Lit_int n) -> Printf.sprintf "%s > %d" x n
        | Ge (Var x, Lit_int n) -> Printf.sprintf "%s >= %d" x n
        | Eq (Var x, Lit_int n) -> Printf.sprintf "%s = %d" x n
        | _ -> "…"
      in
      Printf.sprintf "REQUIRE %s\n%s" cond_s (pp_stmt cont)
  | If_then { cond; then_s; else_s } ->
      let cond_s =
        match cond with
        | Gt (Var x, Lit_int n) -> Printf.sprintf "%s > %d" x n
        | Ge (Var x, Lit_int n) -> Printf.sprintf "%s >= %d" x n
        | _ -> "…"
      in
      Printf.sprintf "IF %s THEN %s ELSE %s" cond_s (pp_stmt then_s)
        (pp_stmt else_s)
  | Evaluate _ -> "EVALUATE …"

let pretty (p : program) : string =
  Printf.sprintf "PROGRAM %s\n%s\n" p.name (pp_stmt p.body)

let parse_and_compile (src : string) : Compile.compile_outcome =
  match parse_program src with
  | Error { line; message } ->
      {
        Compile.artifacts = None;
        diagnostics =
          [
            Cabol_backend.Diagnostic.error ~code:"ABAS-PARSE"
              ~message:(Printf.sprintf "line %d: %s" line message)
              ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"adabasic" ();
          ];
      }
  | Ok p -> compile_program p

(** ABAS-2 teaching C01 from SC fixture flat params (host-fold, no TSelect).

    Binds [redeemer_tag], [deadline_posix_ms], [lovelace_have], [lovelace_need]
    as DIMs, then REQUIREs redeemer_tag = 0 and lovelace_have >= lovelace_need
    (via concrete ints from the fixture). *)
let c01_from_sc_fixture (fx : Cabol_kernel.Sc_fixture.t) : program =
  let params = Cabol_kernel.Sc_fixture.flat_int_params fx in
  let get k =
    match List.assoc_opt k params with
    | Some n -> n
    | None -> 0
  in
  let redeemer = get "redeemer_tag" in
  let have = get "lovelace_have" in
  let need = get "lovelace_need" in
  {
    name = "AdaBasic-C01-sc";
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    body =
      Dim
        {
          name = "redeemer_tag";
          ty = TInt;
          init = Lit_int redeemer;
          body =
            Dim
              {
                name = "lovelace_have";
                ty = TInt;
                init = Lit_int have;
                body =
                  Dim
                    {
                      name = "lovelace_need";
                      ty = TInt;
                      init = Lit_int need;
                      body =
                        Require
                          {
                            cond = Eq (Var "redeemer_tag", Lit_int 0);
                            message = "redeemer must be 0";
                            cont =
                              Require
                                {
                                  cond =
                                    Ge
                                      ( Var "lovelace_have",
                                        Lit_int need );
                                  message = "lovelace insufficient";
                                  cont = Accept;
                                };
                          };
                    };
              };
        };
  }

let compile_c01_sc_fixture (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome =
  compile_program (c01_from_sc_fixture fx)
