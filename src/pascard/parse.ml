(** Minimal line-oriented PasCard surface — see [parse.mli]. *)

let strip_comment (line : string) : string =
  match String.index_opt line '#' with
  | None -> line
  | Some i -> String.sub line 0 i

let trim = String.trim

(** Split on whitespace; empty tokens dropped. *)
let tokens (s : string) : string list =
  s |> String.split_on_char ' '
  |> List.filter (fun t -> String.trim t <> "")
  |> List.map String.trim

let lower_ascii (s : string) : string = String.lowercase_ascii s

(** Physical lines → non-empty logical lines (comment-stripped, trimmed). *)
let logical_lines (src : string) : string list =
  src |> String.split_on_char '\n'
  |> List.map (fun l -> trim (strip_comment l))
  |> List.filter (fun l -> l <> "")

let parse_int ~ctx (tok : string) : (int, string) result =
  match int_of_string_opt tok with
  | Some n -> Ok n
  | None ->
      Error
        (Printf.sprintf "PasCard parse: %s: expected integer, got %S" ctx tok)

let parse_body_line (line : string) : (Ast.stmt, string) result =
  match tokens line with
  | [] -> Error "PasCard parse: empty body line"
  | kw :: rest -> (
      match lower_ascii kw with
      | "accept" ->
          if rest <> [] then
            Error "PasCard parse: accept takes no arguments"
          else Ok Ast.Accept
      | "reject" ->
          let msg =
            if rest = [] then "reject" else String.concat " " rest
          in
          Ok (Ast.Reject msg)
      | "require-true" ->
          if rest <> [] then
            Error "PasCard parse: require-true takes no arguments"
          else Ok (Ast.Require (Ast.Bool true, "require-true"))
      | "require-false" ->
          if rest <> [] then
            Error "PasCard parse: require-false takes no arguments"
          else Ok (Ast.Require (Ast.Bool false, "require-false"))
      | "if-true-accept" ->
          if rest <> [] then
            Error "PasCard parse: if-true-accept takes no arguments"
          else
            Ok
              (Ast.If (Ast.Bool true, Ast.Accept, Ast.Reject "else"))
      | "require-eq" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_int ~ctx:"require-eq" a,
                  parse_int ~ctx:"require-eq" b )
              with
              | Ok x, Ok y ->
                  Ok
                    (Ast.Require
                       (Ast.Eq (Ast.Int x, Ast.Int y), "require-eq"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: require-eq expects two integers \
                 (require-eq <int> <int>)")
      | "require-lt" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_int ~ctx:"require-lt" a,
                  parse_int ~ctx:"require-lt" b )
              with
              | Ok x, Ok y ->
                  Ok
                    (Ast.Require
                       (Ast.Lt (Ast.Int x, Ast.Int y), "require-lt"))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: require-lt expects two integers \
                 (require-lt <int> <int>)")
      | "lovelace-leq" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_int ~ctx:"lovelace-leq" a,
                  parse_int ~ctx:"lovelace-leq" b )
              with
              | Ok need, Ok have ->
                  Ok
                    (Ast.RequireLovelaceLeq
                       {
                         need;
                         have;
                         message = "lovelace-insufficient";
                       })
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: lovelace-leq expects two integers \
                 (lovelace-leq <need> <have>)")
      | other ->
          Error
            (Printf.sprintf
               "PasCard parse: unknown body keyword %S (expected accept | \
                reject | require-eq | require-lt | require-true | \
                require-false | if-true-accept | lovelace-leq)"
               other))

let of_string (src : string) : (Ast.program, string) result =
  match logical_lines src with
  | [] -> Error "PasCard parse: empty source"
  | first :: rest -> (
      match tokens first with
      | kw :: name :: extra when lower_ascii kw = "program" ->
          if extra <> [] then
            Error
              "PasCard parse: program line is 'program <Name>' (one name)"
          else if String.trim name = "" then
            Error "PasCard parse: empty program name"
          else
            let params, body_lines =
              match rest with
              | maybe_params :: body_rest -> (
                  match tokens maybe_params with
                  | pkw :: ids when lower_ascii pkw = "params" ->
                      if ids = [] then ([ "ctx" ], body_rest)
                      else (ids, body_rest)
                  | _ -> ([ "ctx" ], rest))
              | [] -> ([ "ctx" ], [])
            in
            (* v1: exactly one body statement. *)
            (match body_lines with
            | [] ->
                Error
                  "PasCard parse: missing body (accept | reject | \
                   require-* | if-true-accept | lovelace-leq)"
            | _ :: _ :: _ ->
                Error
                  "PasCard parse: v1 allows exactly one body statement"
            | [ body_line ] -> (
                match parse_body_line body_line with
                | Error m -> Error m
                | Ok body -> Ok { Ast.name; params; body }))
      | _ ->
          Error
            "PasCard parse: first non-empty line must be 'program <Name>'")

let of_file (path : string) : (Ast.program, string) result =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error (Printf.sprintf "PasCard parse: %s" msg)
  with
  | Error m -> Error m
  | Ok src -> of_string src
