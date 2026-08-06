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
    | other -> other
  in
  { p with body = rw_stmt p.body }

let menhir_of_string (src : string) : (program, string) result =
  let lexbuf = Lexing.from_string src in
  lexbuf.lex_curr_p <-
    { lexbuf.lex_curr_p with pos_fname = "<input>"; pos_lnum = 1 };
  try
    let p = Parser.main Lexer.token lexbuf in
    Ok (resolve_schema_locks p)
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
      Error
        (Printf.sprintf
           "PasCard parse: line %d: syntax error near offset %d"
           pos.pos_lnum (pos.pos_cnum - pos.pos_bol))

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
      | Ok p -> Ok (resolve_schema_locks p)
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
