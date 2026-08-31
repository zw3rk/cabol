(** Private detailed Menhir parse + OX-E10 Typing validation.

    Owns the parse lock, [Parse_type_meta] lifecycle, RD fallback, and
    [Subrange_typing.validate] (via [validate_detailed] only). Public
    [Parse] unwraps to [Ast.program] syntax-only — duplicate-type-name
    checking and Subrange Typing run on check/compile via
    [validate_detailed], never on the program-only path. *)

open Ast
module Diagnostic = Cabol_backend.Diagnostic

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
    | Not e -> Not (rw_expr e)
    | Cardano _ as e -> e
    | Context_redeemer _ as e -> e
    | other -> other
  in
  let rec rw_stmt = function
    | If (c, t, e) -> If (rw_expr c, rw_stmt t, rw_stmt e)
    | Seq (a, b) -> Seq (rw_stmt a, rw_stmt b)
    | Let (x, e, b) -> Let (x, rw_expr e, rw_stmt b)
    | Require (e, m) -> Require (rw_expr e, m)
    | Require_cardano _ as r -> r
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
    | Require_cardano _ as r -> r
    | other -> other
  in
  { p with body = rw_stmt p.body }

(** Peel [not] polarity of a Cardano membership expression.
    [Some (true, p)] means "p holds"; [Some (false, p)] means "not p". *)
let rec cardano_polarity (e : expr) : (bool * cardano_predicate) option =
  match e with
  | Not inner -> (
      match cardano_polarity inner with
      | Some (pos, p) -> Some (not pos, p)
      | None -> None)
  | Cardano p -> Some (true, p)
  | _ -> None

let rec subst_cardano_expr (env : (string * expr) list) (e : expr) : expr =
  match e with
  | Unit | Bool _ | Int _ | Context_redeemer _ | When_arm _ | Cardano _ -> e
  | Var x -> (
      match List.assoc_opt x env with Some e' -> e' | None -> Var x)
  | Not inner -> Not (subst_cardano_expr env inner)
  | Eq (a, b) -> Eq (subst_cardano_expr env a, subst_cardano_expr env b)
  | Ne (a, b) -> Ne (subst_cardano_expr env a, subst_cardano_expr env b)
  | Lt (a, b) -> Lt (subst_cardano_expr env a, subst_cardano_expr env b)
  | Le (a, b) -> Le (subst_cardano_expr env a, subst_cardano_expr env b)
  | Add (a, b) -> Add (subst_cardano_expr env a, subst_cardano_expr env b)
  | Call (f, args) -> Call (f, List.map (subst_cardano_expr env) args)

let is_reject = function Reject _ -> true | _ -> false
let is_accept = function Accept -> true | _ -> false

(** Inline let-bound Cardano bools, then rewrite
    [if not SignedBy then reject] / [if SignedBy then accept else reject] /
    [require SignedBy] into [Require_cardano]. A trailing [Accept] is added
    when the rewritten body ends on a require, so the residual compile
    route (predicates ending in accept) still fires. *)
let rec rewrite_cardano_bools (env : (string * expr) list) (s : stmt) : stmt =
  match s with
  | Let (x, e, body) ->
      let e' = subst_cardano_expr env e in
      let env = List.filter (fun (name, _) -> name <> x) env in
      (match cardano_polarity e' with
      | Some _ -> rewrite_cardano_bools ((x, e') :: env) body
      | None ->
          (* A non-Cardano [let] shadows every outer Cardano binding of [x].
             [remove_assoc] would only drop the newest, so a second
             [let ok := SignedBy] then [let ok := false] could revive the
             first SignedBy. *)
          Let (x, e', rewrite_cardano_bools env body))
  | If (c, t, e) -> (
      let c' = subst_cardano_expr env c in
      let t' = rewrite_cardano_bools env t in
      let e' = rewrite_cardano_bools env e in
      match cardano_polarity c' with
      | Some (false, p) when is_reject t' ->
          (* [if not SignedBy then reject else e'] ≡ require SignedBy; e'.
             When [e'] is the implicit skip [Accept], emit the require
             alone so a following [accept] (or [ensure_accept]) chains. *)
          if is_accept e' then Require_cardano p
          else Seq (Require_cardano p, e')
      | Some (true, p) when is_accept t' && is_reject e' -> Require_cardano p
      | _ -> If (c', t', e'))
  | Require (e, msg) -> (
      let e' = subst_cardano_expr env e in
      match cardano_polarity e' with
      | Some (true, p) -> Require_cardano p
      | _ -> Require (e', msg))
  | Seq (a, b) ->
      Seq (rewrite_cardano_bools env a, rewrite_cardano_bools env b)
  | Narrow n ->
      Narrow { n with nw_body = rewrite_cardano_bools env n.nw_body }
  | Case { scrut; arms; default } ->
      Case
        {
          scrut = subst_cardano_expr env scrut;
          arms =
            List.map
              (fun (pat, body) -> (pat, rewrite_cardano_bools env body))
              arms;
          default = rewrite_cardano_bools env default;
        }
  | Call_stmt (f, args) ->
      Call_stmt (f, List.map (subst_cardano_expr env) args)
  | other -> other

let rec ensure_trailing_accept (s : stmt) : stmt =
  match s with
  | Require_cardano p -> Seq (Require_cardano p, Accept)
  | Seq (a, b) -> Seq (a, ensure_trailing_accept b)
  | Narrow n -> Narrow { n with nw_body = ensure_trailing_accept n.nw_body }
  | Let (x, e, b) -> Let (x, e, ensure_trailing_accept b)
  | other -> other

let desugar_cardano_bools (s : stmt) : stmt =
  ensure_trailing_accept (rewrite_cardano_bools [] s)

let post_resolve (p : program) : program =
  let p = p |> resolve_schema_locks |> resolve_tag_patterns in
  { p with body = desugar_cardano_bools p.body }

let has_line_loc (msg : string) : bool =
  let n = String.length msg in
  let rec scan i =
    if i + 5 > n then false
    else if String.sub msg i 5 = "line " then true
    else scan (i + 1)
  in
  scan 0
[@@warning "-32"]

let line_number_from_loc (msg : string) : int option =
  let n = String.length msg in
  let rec find i =
    if i + 5 > n then None
    else if String.sub msg i 5 = "line " then digits (i + 5) (i + 5)
    else find (i + 1)
  and digits start i =
    if i < n && msg.[i] >= '0' && msg.[i] <= '9' then digits start (i + 1)
    else if i = start then None
    else int_of_string_opt (String.sub msg start (i - start))
  in
  find 0

(** First "column N" in a parse-error message (Menhir often reports 0-based).
    Retained for public string-facing callers only — the static-check path
    never consults this. *)
let column_number_from_loc (msg : string) : int option =
  let n = String.length msg in
  let rec find i =
    if i + 7 > n then None
    else if String.sub msg i 7 = "column " then digits (i + 7) (i + 7)
    else find (i + 1)
  and digits start i =
    if i < n && msg.[i] >= '0' && msg.[i] <= '9' then digits start (i + 1)
    else if i = start then None
    else int_of_string_opt (String.sub msg start (i - start))
  in
  find 0

let parse_mutex = Mutex.create ()

let with_parse_lock f =
  (* Menhir retains mutable per-parse tables; serialize concurrent callers. *)
  Mutex.lock parse_mutex;
  Fun.protect ~finally:(fun () -> Mutex.unlock parse_mutex) f

(** Clear ambient type-meta and record-field ephemeral state. Must run under
    the parse lock, before [Parser.main] and on every error exit. *)
let begin_menhir_parse () = Parse_type_meta.reset ()

type detailed = Ast.program * Parse_type_meta.t

type parse_error = Parse_diag.t

let program_of_detailed ((prog, _) : detailed) = prog

let plutus_primary_of_detailed ~(filename : string)
    ((_, meta) : detailed) : Diagnostic.loc =
  match meta.Parse_type_meta.plutus_loc with
  | Some loc ->
      {
        Diagnostic.filename =
          (if String.trim loc.Parse_type_meta.filename = "" then filename
           else loc.Parse_type_meta.filename);
        line_start = loc.line;
        line_end = loc.line;
        col_start = loc.col_start;
        col_end = max (loc.col_start + 1) loc.col_end;
      }
  | None ->
      {
        Diagnostic.filename;
        line_start = 1;
        line_end = 1;
        col_start = 1;
        col_end = 2;
      }

let validate_detailed ?(filename = "<input>") ((prog, meta) : detailed) =
  Subrange_typing.validate ~filename ~meta prog

let diagnostic_of_parse_error = Parse_diag.to_diagnostic

let string_of_parse_error = Parse_diag.to_string

(** Private detailed Menhir result: program plus the type/field location
    table captured under the same lock. Public [of_string] / [menhir_of_string]
    / [of_file] unwrap to [Ast.program] only. *)
let menhir_of_string_detailed_unlocked ?(filename = "<input>") (src : string) :
    (detailed, parse_error) result =
  match Nongoal.detect ~filename src with
  | Some hit ->
      let span = hit.Nongoal.span in
      let p = span.Surface_ast.start_pos in
      let q = span.Surface_ast.end_pos in
      Error
        {
          Parse_diag.code = hit.Nongoal.code;
          message = hit.Nongoal.message;
          filename =
            (if String.trim span.Surface_ast.filename <> "" then
               span.Surface_ast.filename
             else filename);
          line_start = p.Surface_ast.line;
          line_end = q.Surface_ast.line;
          col_start = p.Surface_ast.column;
          col_end = max (p.Surface_ast.column + 1) q.Surface_ast.column;
        }
  | None ->
      let lexbuf = Lexing.from_string src in
      lexbuf.lex_curr_p <-
        { lexbuf.lex_curr_p with pos_fname = filename; pos_lnum = 1 };
      begin_menhir_parse ();
      try
        let p = Parser.main Lexer.token lexbuf in
        let meta = Parse_type_meta.take () in
        Ok (post_resolve p, meta)
      with
      | Parse_diag.Error e ->
          begin_menhir_parse ();
          let e =
            if String.trim e.Parse_diag.filename = "" then
              { e with Parse_diag.filename = filename }
            else e
          in
          Error e
      | Lexer.Error (msg, pos) ->
          begin_menhir_parse ();
          let col0 = pos.Lexing.pos_cnum - pos.Lexing.pos_bol in
          let col_start = col0 + 1 in
          let fname =
            if String.trim filename <> "" then filename
            else if String.trim pos.pos_fname <> "" then pos.pos_fname
            else "<input>"
          in
          (* Lexer unexpected-character faults are [PASC-E1001] so PC-ID-05
             RD fallback can distinguish them from generic [Parser.Error]
             ([PASC-E2001]) and from owned grammar [Parse_diag] codes. *)
          Error
            {
              Parse_diag.code = "PASC-E1001";
              message = msg;
              filename = fname;
              line_start = pos.pos_lnum;
              line_end = pos.pos_lnum;
              col_start;
              col_end = col_start + 1;
            }
      | Failure msg ->
          begin_menhir_parse ();
          (* Legacy grammar [failwith] — span from lexbuf cursor only; do not
             reconstruct line/column by scanning [msg]. *)
          Error
            (Parse_diag.of_lexbuf_cursor ~code:"PC-PARSE" ~message:msg
               ~filename lexbuf)
      | Parser.Error ->
          begin_menhir_parse ();
          Error
            (Parse_diag.of_lexbuf_cursor ~code:"PASC-E2001"
               ~message:
                 "syntax error near unexpected token or incomplete construct; \
                  check if/case/function closers, require-*/when patterns, and \
                  subrange bounds"
               ~filename lexbuf)
      | exn ->
          begin_menhir_parse ();
          raise exn

let menhir_of_string_detailed ?(filename = "<input>") (src : string) :
    (detailed, parse_error) result =
  with_parse_lock (fun () -> menhir_of_string_detailed_unlocked ~filename src)

(** Program-only unwrap: format structured parse errors. Typing admissions
    (including duplicate type names) run via [validate_detailed] on check /
    compile — not on the public syntax-only parse unwrap. *)
let program_of_detailed_public ~(filename : string) (d : detailed) :
    (program, string) result =
  let _ = filename in
  Ok (program_of_detailed d)

let menhir_of_string_unlocked ?(filename = "<input>") (src : string) :
    (program, string) result =
  match menhir_of_string_detailed_unlocked ~filename src with
  | Error e -> Error (string_of_parse_error e)
  | Ok d -> program_of_detailed_public ~filename d

let menhir_of_string ?(filename = "<input>") (src : string) :
    (program, string) result =
  with_parse_lock (fun () -> menhir_of_string_unlocked ~filename src)

let of_string_detailed_unlocked ?(filename = "<input>") (src : string) :
    (detailed, parse_error) result =
  match menhir_of_string_detailed_unlocked ~filename src with
  | Ok _ as ok -> ok
  | Error menhir_err as err ->
      (* PC-ID-05: keep located [PASC-E1001] for Wirth [begin…] input.
         Legacy line-oriented sources without a real [BEGIN_KW] get the
         actionable RD fallback ("accept takes no arguments"). *)
      if
        (not (String.equal menhir_err.code "PASC-E1001"))
        || Parse_rd.source_has_begin_kw src
      then err
      else
        match Parse_rd_diag.of_string src with
        | Error rd_err ->
            let e =
              if
                String.trim rd_err.filename = ""
                || String.equal rd_err.filename "<input>"
              then { rd_err with filename }
              else rd_err
            in
            Error e
        (* HEAD PC-ID-05: RD acceptance does not override a located Menhir
           [PASC-E1001]; only an RD rejection replaces the diagnostic. *)
        | Ok _ -> err

let of_string_detailed ?(filename = "<input>") (src : string) :
    (detailed, parse_error) result =
  with_parse_lock (fun () -> of_string_detailed_unlocked ~filename src)

let of_string_unlocked ?(filename = "<input>") (src : string) :
    (program, string) result =
  match of_string_detailed_unlocked ~filename src with
  | Error e -> Error (string_of_parse_error e)
  | Ok d -> program_of_detailed_public ~filename d

let of_string ?(filename = "<input>") (src : string) :
    (program, string) result =
  with_parse_lock (fun () -> of_string_unlocked ~filename src)

let of_file_detailed (path : string) : (detailed, parse_error) result =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error (Parse_diag.io_error ~filename:path msg)
  with
  | Error e -> Error e
  | Ok src -> of_string_detailed ~filename:path src

let of_file (path : string) : (program, string) result =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error (Printf.sprintf "PasCard parse: %s" msg)
  with
  | Error m -> Error m
  | Ok src -> of_string ~filename:path src
