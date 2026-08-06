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

let parse_purpose_token (tok : string) :
    (Cabol_kernel.Script_context.purpose, string) result =
  match Cabol_kernel.Script_context.purpose_of_string tok with
  | Some p -> Ok p
  | None ->
      Error
        (Printf.sprintf
           "PasCard parse: unknown purpose %S (expected spending | minting | \
            rewarding | certifying | voting | proposing)"
           tok)

let parse_redeemer_token (tok : string) : (Ast.redeemer_tag, string) result =
  match lower_ascii tok with
  | "unit" -> Ok Ast.Unit
  | "true" -> Ok (Ast.Bool true)
  | "false" -> Ok (Ast.Bool false)
  | "opaque" -> Ok Ast.Opaque
  | other -> (
      match int_of_string_opt other with
      | Some n -> Ok (Ast.Int n)
      | None ->
          Error
            (Printf.sprintf
               "PasCard parse: unknown redeemer %S (expected unit | true | \
                false | <int> | opaque)"
               tok))

(** Intermediate body item before folding into [Ast.stmt]. *)
type body_item =
  | Bind of string * Ast.expr
  | Stmt of Ast.stmt

let is_reserved_ident (id : string) : bool =
  match lower_ascii id with
  | "accept" | "reject" | "require-eq" | "require-lt" | "require-le"
  | "require-true" | "require-false" | "if-true-accept" | "if-eq-accept"
  | "lovelace-leq" | "require-value-leq" | "let" | "params" | "purpose"
  | "redeemer" | "program" | "schema" ->
      true
  | _ -> false

let parse_let_id (id : string) : (string, string) result =
  if String.trim id = "" then Error "PasCard parse: let binding empty name"
  else if is_reserved_ident id then
    Error
      (Printf.sprintf "PasCard parse: let binding name %S is reserved" id)
  else if int_of_string_opt id <> None then
    Error
      (Printf.sprintf "PasCard parse: let binding name %S looks like an integer"
         id)
  else Ok id

(** Operand for residual comparisons: integer literal or bare identifier. *)
let parse_eq_operand ~ctx (tok : string) : (Ast.expr, string) result =
  match int_of_string_opt tok with
  | Some n -> Ok (Ast.Int n)
  | None -> (
      match parse_let_id tok with
      | Ok name -> Ok (Ast.Var name)
      | Error _ ->
          Error
            (Printf.sprintf
               "PasCard parse: %s: expected integer or identifier, got %S" ctx
               tok))

let parse_body_line (line : string) : (body_item, string) result =
  match tokens line with
  | [] -> Error "PasCard parse: empty body line"
  | kw :: rest -> (
      match lower_ascii kw with
      | "let" -> (
          match rest with
          | [ id; eq; n ] when eq = "=" -> (
              match (parse_let_id id, parse_int ~ctx:"let" n) with
              | Error m, _ | _, Error m -> Error m
              | Ok name, Ok v -> Ok (Bind (name, Ast.Int v)))
          | _ ->
              Error
                "PasCard parse: let expects 'let <id> = <int>' (spaces around \
                 =)")
      | "accept" ->
          if rest <> [] then
            Error "PasCard parse: accept takes no arguments"
          else Ok (Stmt Ast.Accept)
      | "reject" ->
          let msg =
            if rest = [] then "reject" else String.concat " " rest
          in
          Ok (Stmt (Ast.Reject msg))
      | "require-true" ->
          if rest <> [] then
            Error "PasCard parse: require-true takes no arguments"
          else Ok (Stmt (Ast.Require (Ast.Bool true, "require-true")))
      | "require-false" ->
          if rest <> [] then
            Error "PasCard parse: require-false takes no arguments"
          else Ok (Stmt (Ast.Require (Ast.Bool false, "require-false")))
      | "if-true-accept" ->
          if rest <> [] then
            Error "PasCard parse: if-true-accept takes no arguments"
          else
            Ok
              (Stmt
                 (Ast.If (Ast.Bool true, Ast.Accept, Ast.Reject "else")))
      | "if-eq-accept" -> (
          (* if-eq-accept <a> <b>  → If (Eq a b, Accept, Reject "else") *)
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"if-eq-accept" a,
                  parse_eq_operand ~ctx:"if-eq-accept" b )
              with
              | Ok left, Ok right ->
                  Ok
                    (Stmt
                       (Ast.If
                          ( Ast.Eq (left, right),
                            Ast.Accept,
                            Ast.Reject "else" )))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: if-eq-accept expects two operands \
                 (if-eq-accept <int|id> <int|id>)")
      | "require-eq" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-eq" a,
                  parse_eq_operand ~ctx:"require-eq" b )
              with
              | Ok left, Ok right ->
                  Ok
                    (Stmt
                       (Ast.Require (Ast.Eq (left, right), "require-eq")))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: require-eq expects two operands \
                 (require-eq <int|id> <int|id>)")
      | "require-lt" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-lt" a,
                  parse_eq_operand ~ctx:"require-lt" b )
              with
              | Ok left, Ok right ->
                  Ok
                    (Stmt
                       (Ast.Require (Ast.Lt (left, right), "require-lt")))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: require-lt expects two operands \
                 (require-lt <int|id> <int|id>)")
      | "require-le" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_eq_operand ~ctx:"require-le" a,
                  parse_eq_operand ~ctx:"require-le" b )
              with
              | Ok left, Ok right ->
                  Ok
                    (Stmt
                       (Ast.Require (Ast.Le (left, right), "require-le")))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: require-le expects two operands \
                 (require-le <int|id> <int|id>)")
      | "lovelace-leq" -> (
          match rest with
          | [ a; b ] -> (
              match
                ( parse_int ~ctx:"lovelace-leq" a,
                  parse_int ~ctx:"lovelace-leq" b )
              with
              | Ok need, Ok have ->
                  Ok
                    (Stmt
                       (Ast.RequireLovelaceLeq
                          {
                            need;
                            have;
                            message = "lovelace-insufficient";
                          }))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: lovelace-leq expects two integers \
                 (lovelace-leq <need> <have>)")
      | "require-value-leq" -> (
          (* Simple form: lovelace-only multi-asset node (empty asset lists). *)
          match rest with
          | [ a; b ] -> (
              match
                ( parse_int ~ctx:"require-value-leq" a,
                  parse_int ~ctx:"require-value-leq" b )
              with
              | Ok need_lovelace, Ok have_lovelace ->
                  Ok
                    (Stmt
                       (Ast.RequireValueLeq
                          {
                            need_lovelace;
                            have_lovelace;
                            need_assets = [];
                            have_assets = [];
                            message = "value-insufficient";
                          }))
              | Error m, _ | _, Error m -> Error m)
          | _ ->
              Error
                "PasCard parse: require-value-leq expects two integers \
                 (require-value-leq <need_lovelace> <have_lovelace>)")
      | other ->
          Error
            (Printf.sprintf
               "PasCard parse: unknown body keyword %S (expected accept | \
                reject | let | require-eq | require-lt | require-le | \
                require-true | require-false | if-true-accept | \
                if-eq-accept | lovelace-leq | require-value-leq)"
               other))

(** Fold body items: [Bind] wraps remainder as [Let]; [Stmt] right-folds
    via [Seq]. Single statement returned as-is. *)
let rec assemble_body (items : body_item list) : (Ast.stmt, string) result =
  match items with
  | [] ->
      Error
        "PasCard parse: missing body (accept | reject | let | require-* | \
         if-true-accept | lovelace-leq | require-value-leq)"
  | [ Stmt s ] -> Ok s
  | [ Bind (x, _) ] ->
      Error
        (Printf.sprintf
           "PasCard parse: let %s = … needs a following body statement" x)
  | Bind (x, e) :: rest -> (
      match assemble_body rest with
      | Error m -> Error m
      | Ok body -> Ok (Ast.Let (x, e, body)))
  | Stmt s :: rest -> (
      match assemble_body rest with
      | Error m -> Error m
      | Ok tail -> Ok (Ast.Seq (s, tail)))

let is_header_keyword (kw : string) : bool =
  match lower_ascii kw with
  | "params" | "purpose" | "redeemer" | "schema" -> true
  | _ -> false

(** Parse [field:Type] tokens into (name, typ) pairs. *)
let parse_schema_fields (toks : string list) :
    ((string * string) list, string) result =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | t :: rest -> (
        match String.split_on_char ':' t with
        | [ name; typ ]
          when String.trim name <> "" && String.trim typ <> "" ->
            loop ((String.trim name, String.trim typ) :: acc) rest
        | _ ->
            Error
              (Printf.sprintf
                 "PasCard parse: schema field expects name:Type, got %S" t))
  in
  loop [] toks

(** Consume optional [params] / [purpose] / [redeemer] / [schema] headers. *)
let parse_headers (lines : string list) :
    ( string list
      * Cabol_kernel.Script_context.purpose option
      * Ast.redeemer_tag option
      * Ast.schema_decl option
      * string list,
      string )
    result =
  let rec loop ~params ~purpose ~redeemer ~schema ~params_seen ~purpose_seen
      ~redeemer_seen ~schema_seen rest =
    match rest with
    | [] -> Ok (params, purpose, redeemer, schema, [])
    | line :: more -> (
        match tokens line with
        | [] ->
            loop ~params ~purpose ~redeemer ~schema ~params_seen ~purpose_seen
              ~redeemer_seen ~schema_seen more
        | kw :: args when is_header_keyword kw -> (
            match lower_ascii kw with
            | "params" ->
                if params_seen then
                  Error "PasCard parse: duplicate params line"
                else
                  let params =
                    if args = [] then [ "ctx" ] else args
                  in
                  loop ~params ~purpose ~redeemer ~schema ~params_seen:true
                    ~purpose_seen ~redeemer_seen ~schema_seen more
            | "schema" -> (
                if schema_seen then
                  Error "PasCard parse: duplicate schema line"
                else
                  match args with
                  | name :: ver :: fields -> (
                      match int_of_string_opt ver with
                      | None ->
                          Error
                            "PasCard parse: schema expects 'schema <Name> \
                             <version> field:Type …'"
                      | Some schema_version -> (
                          match parse_schema_fields fields with
                          | Error m -> Error m
                          | Ok fl ->
                              let schema =
                                Some
                                  {
                                    Ast.schema_name = name;
                                    schema_version;
                                    fields = fl;
                                  }
                              in
                              loop ~params ~purpose ~redeemer ~schema
                                ~params_seen ~purpose_seen ~redeemer_seen
                                ~schema_seen:true more))
                  | _ ->
                      Error
                        "PasCard parse: schema expects 'schema <Name> \
                         <version> field:Type …'")
            | "purpose" -> (
                if purpose_seen then
                  Error "PasCard parse: duplicate purpose line"
                else
                  match args with
                  | [ tok ] -> (
                      match parse_purpose_token tok with
                      | Error m -> Error m
                      | Ok p ->
                          loop ~params ~purpose:(Some p) ~redeemer ~schema
                            ~params_seen ~purpose_seen:true ~redeemer_seen
                            ~schema_seen more)
                  | _ ->
                      Error
                        "PasCard parse: purpose expects one token \
                         (purpose spending|minting|...)")
            | "redeemer" -> (
                if redeemer_seen then
                  Error "PasCard parse: duplicate redeemer line"
                else
                  match args with
                  | [ tok ] -> (
                      match parse_redeemer_token tok with
                      | Error m -> Error m
                      | Ok tag ->
                          loop ~params ~purpose ~redeemer:(Some tag) ~schema
                            ~params_seen ~purpose_seen ~redeemer_seen:true
                            ~schema_seen more)
                  | _ ->
                      Error
                        "PasCard parse: redeemer expects one token \
                         (redeemer unit|true|false|<int>|opaque)")
            | _ ->
                Error "PasCard parse: internal header keyword mismatch")
        | _ ->
            (* First non-header line begins the body. *)
            Ok (params, purpose, redeemer, schema, rest))
  in
  loop ~params:[ "ctx" ] ~purpose:None ~redeemer:None ~schema:None
    ~params_seen:false ~purpose_seen:false ~redeemer_seen:false
    ~schema_seen:false lines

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
          else (
            match parse_headers rest with
            | Error m -> Error m
            | Ok (params, purpose, redeemer, schema, body_lines) -> (
                match
                  body_lines
                  |> List.map parse_body_line
                  |> List.fold_left
                       (fun acc r ->
                         match (acc, r) with
                         | Error m, _ | _, Error m -> Error m
                         | Ok xs, Ok item -> Ok (xs @ [ item ]))
                       (Ok [])
                with
                | Error m -> Error m
                | Ok items -> (
                    match assemble_body items with
                    | Error m -> Error m
                    | Ok body ->
                        Ok
                          {
                            Ast.name;
                            params;
                            body;
                            purpose;
                            spending_view = None;
                            redeemer;
                            schema;
                          })))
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
