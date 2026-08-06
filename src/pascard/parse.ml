(** PasCard surface parse — Menhir primary path (PASC-0).

    Falls back to the recursive-descent parser ([Parse_rd]) when Menhir
    rejects a source, so located error messages and edge cases remain
    covered. Schema fingerprint locks are resolved post-parse. *)

open Ast

let schema_to_kernel (s : schema_decl) : Cabol_kernel.Schema.t =
  Cabol_kernel.Schema.make ~name:s.schema_name ~version:s.schema_version
    ~fields:
      (List.map
         (fun (name, typ) -> { Cabol_kernel.Schema.name; typ })
         s.fields)

(** Look up enum/variant constructor [tag] → 0-based index (first match). *)
let tag_index (types : type_decl list) (tag : string) : int option =
  let rec go = function
    | [] -> None
    | (Enum { tags; _ } | Variant { tags; _ }) :: rest -> (
        let rec find i = function
          | [] -> go rest
          | t :: ts ->
              if String.equal t tag then Some i else find (i + 1) ts
        in
        find 0 tags)
    | _ :: rest -> go rest
  in
  go types

(** Constr-style: rewrite [when Claim] patterns that parsed as [Var "Claim"]
    into [Int tag_index] so nested [If (Eq (scrut, Int n), …)] residual-matches
    without TSelect / Data Constr. Same for enum tags. *)
let resolve_tag_patterns (p : program) : program =
  let rec rw_expr = function
    | Eq (scrut, Var name) as e -> (
        match tag_index p.types name with
        | Some i -> Eq (scrut, Int i)
        | None -> e)
    | Eq (a, b) -> Eq (rw_expr a, rw_expr b)
    | Ne (a, b) -> Ne (rw_expr a, rw_expr b)
    | Lt (a, b) -> Lt (rw_expr a, rw_expr b)
    | Le (a, b) -> Le (rw_expr a, rw_expr b)
    | Add (a, b) -> Add (rw_expr a, rw_expr b)
    | Call (f, args) -> Call (f, List.map rw_expr args)
    | other -> other
  in
  let rec rw_stmt = function
    | If (c, t, e) -> If (rw_expr c, rw_stmt t, rw_stmt e)
    | Seq (a, b) -> Seq (rw_stmt a, rw_stmt b)
    | Let (x, e, b) -> Let (x, rw_expr e, rw_stmt b)
    | Require (e, m) -> Require (rw_expr e, m)
    | Call_stmt (f, args) -> Call_stmt (f, List.map rw_expr args)
    | other -> other
  in
  let rw_fun (f : fun_decl) =
    match f.fun_body with
    | Pure e -> { f with fun_body = Pure (rw_expr e) }
    | Block s -> { f with fun_body = Block (rw_stmt s) }
  in
  {
    p with
    body = rw_stmt p.body;
    functions = List.map rw_fun p.functions;
  }

(** Rewrite [Require (Bool false, "schema-lock:<hex>")] using program schema. *)
let resolve_schema_locks (p : program) : program =
  let fp_of =
    match p.schema with
    | None -> None
    | Some s ->
        Some
          (Cabol_kernel.Schema.content_fingerprint (schema_to_kernel s))
  in
  let rewrite_require msg =
    let prefix = "schema-lock:" in
    let plen = String.length prefix in
    if String.length msg > plen && String.sub msg 0 plen = prefix then
      let hex = String.sub msg plen (String.length msg - plen) in
      match fp_of with
      | None ->
          Require
            ( Bool false,
              "require-schema-lock needs a schema header on the program" )
      | Some fp ->
          if String.equal fp hex then
            Require (Bool true, "require-schema-lock")
          else
            Require
              ( Bool false,
                Printf.sprintf
                  "schema fingerprint mismatch (got %s, want %s)" fp hex )
    else Require (Bool false, msg)
  in
  let rec rw_stmt = function
    | Require (Bool false, msg) as r -> (
        let prefix = "schema-lock:" in
        let plen = String.length prefix in
        if String.length msg >= plen && String.sub msg 0 plen = prefix then
          match rewrite_require msg with
          | Require (c, m) -> Require (c, m)
          | other -> other
        else r)
    | Require (e, m) -> Require (e, m)
    | If (c, t, e) -> If (c, rw_stmt t, rw_stmt e)
    | Seq (a, b) -> Seq (rw_stmt a, rw_stmt b)
    | Let (x, e, b) -> Let (x, e, rw_stmt b)
    | Call_stmt (f, args) -> Call_stmt (f, args)
    | other -> other
  in
  { p with body = rw_stmt p.body }

let post_resolve (p : program) : program =
  p |> resolve_schema_locks |> resolve_tag_patterns

let menhir_of_string (src : string) : (program, string) result =
  let lexbuf = Lexing.from_string src in
  lexbuf.lex_curr_p <-
    { lexbuf.lex_curr_p with pos_fname = "<input>"; pos_lnum = 1 };
  try
    let p = Parser.main Lexer.token lexbuf in
    Ok (post_resolve p)
  with
  | Lexer.Error (msg, pos) ->
      Error
        (Printf.sprintf "PasCard parse: line %d: %s" pos.pos_lnum msg)
  | Failure msg ->
      (* Our grammar failwiths and Menhir library messages. *)
      if String.length msg >= 13 && String.sub msg 0 13 = "PasCard parse" then
        Error msg
      else Error (Printf.sprintf "PasCard parse: %s" msg)
  | Parser.Error ->
      let pos = lexbuf.lex_curr_p in
      let col = pos.pos_cnum - pos.pos_bol in
      Error
        (Printf.sprintf
           "PasCard parse: line %d: syntax error near column %d (unexpected \
            token or incomplete construct; check if/case/function closers, \
            require-*/when patterns)"
           pos.pos_lnum col)

let has_line_loc (msg : string) : bool =
  let n = String.length msg in
  let rec scan i =
    if i + 5 > n then false
    else if String.sub msg i 5 = "line " then true
    else scan (i + 1)
  in
  scan 0

let of_string (src : string) : (program, string) result =
  match menhir_of_string src with
  | Ok p -> Ok p
  | Error menhir_err -> (
      (* Fall back to recursive-descent for richer diagnostics / edge cases. *)
      match Parse_rd.of_string src with
      | Ok p -> Ok (post_resolve p)
      | Error rd_err ->
          (* Prefer RD message when it is located; else Menhir. *)
          if has_line_loc rd_err then Error rd_err else Error menhir_err)

let of_file (path : string) : (program, string) result =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error (Printf.sprintf "PasCard parse: %s" msg)
  with
  | Error m -> Error m
  | Ok src -> of_string src
