(** Product-only detailed Menhir parse + OX-E10 Typing validation.

    Owns the parse lock, [Parse_type_meta] lifecycle, and
    [Subrange_typing.validate]. The installed product has no RD fallback and
    no program-only parse facade. *)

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
    without TSelect / Data Constr. Same for enum tags. [Eq] and [Ne] treat the
    tag operand symmetrically (it may appear on either side), and both
    operands are rewritten recursively even when a tag fires. *)
let resolve_tag_patterns (p : program) : program =
  let rec rw_expr = function
    | Eq (a, b) -> (
        let tag_side side other =
          match side with
          | Var name -> (
              match tag_index p.types name with
              | Some i -> Some (Eq (rw_expr other, Int i))
              | None -> None)
          | _ -> None
        in
        match (tag_side a b, tag_side b a) with
        | Some e, _ | None, Some e -> e
        | None, None -> Eq (rw_expr a, rw_expr b))
    | Ne (a, b) -> (
        let tag_side side other =
          match side with
          | Var name -> (
              match tag_index p.types name with
              | Some i -> Some (Ne (rw_expr other, Int i))
              | None -> None)
          | _ -> None
        in
        match (tag_side a b, tag_side b a) with
        | Some e, _ | None, Some e -> e
        | None, None -> Ne (rw_expr a, rw_expr b))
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
let rec rewrite_cardano_bools ?(record_expr = fun (_ : expr) -> ())
    ?(record_stmt = fun (_ : stmt) -> ()) (env : (string * expr) list) (s : stmt) : stmt =
  match s with
  | Let (x, e, body) ->
      let e' = subst_cardano_expr env e in
      let env = List.filter (fun (name, _) -> name <> x) env in
      (match cardano_polarity e' with
      | Some _ -> rewrite_cardano_bools ~record_expr ~record_stmt ((x, e') :: env) body
      | None ->
          (* A non-Cardano [let] shadows every outer Cardano binding of [x].
             [remove_assoc] would only drop the newest, so a second
             [let ok := SignedBy] then [let ok := false] could revive the
             first SignedBy. *)
          Let (x, e', rewrite_cardano_bools ~record_expr ~record_stmt env body))
  | If (c, t, e) -> (
      let c' = subst_cardano_expr env c in
      let t' = rewrite_cardano_bools ~record_expr ~record_stmt env t in
      let e' = rewrite_cardano_bools ~record_expr ~record_stmt env e in
      match cardano_polarity c' with
      | Some (false, p) when is_reject t' ->
          record_expr c';
          (* [if not SignedBy then reject else e'] ≡ require SignedBy; e'.
             When [e'] is the implicit skip [Accept], emit the require
             alone so a following [accept] (or [ensure_accept]) chains. *)
          if is_accept e' then Require_cardano p
          else Seq (Require_cardano p, e')
      | Some (true, p) when is_accept t' && is_reject e' -> record_expr c'; Require_cardano p
      | _ -> If (c', t', e'))
  | Require (e, msg) -> (
      let e' = subst_cardano_expr env e in
      match cardano_polarity e' with
      | Some (true, p) -> record_expr e'; Require_cardano p
      | _ -> Require (e', msg))
  | Seq (a, b) ->
      Seq (rewrite_cardano_bools ~record_expr ~record_stmt env a, rewrite_cardano_bools ~record_expr ~record_stmt env b)
  | Narrow n ->
      Narrow { n with nw_body = rewrite_cardano_bools ~record_expr ~record_stmt env n.nw_body }
  | Case { scrut; arms; default } ->
      Case
        {
          scrut = subst_cardano_expr env scrut;
          arms =
            List.map
              (fun (pat, body) -> (pat, rewrite_cardano_bools ~record_expr ~record_stmt env body))
              arms;
          default = rewrite_cardano_bools ~record_expr ~record_stmt env default;
        }
  | Call_stmt (f, args) ->
      Call_stmt (f, List.map (subst_cardano_expr env) args)
  | Require_cardano _ as statement -> record_stmt statement; statement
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

let post_resolve ~meta (p : program) =
  let p = p |> resolve_schema_locks |> resolve_tag_patterns in
  let active = ref [] in
  let record_owner matches =
    List.iter (fun (use : Parse_type_meta.script_use) ->
      if Option.fold ~none:false ~some:matches use.owner then active := use :: !active)
      meta.Parse_type_meta.script_uses
  in
  let rec underlying = function Not expression -> underlying expression | expression -> expression in
  let record_expr expression =
    let expression = underlying expression in
    record_owner (function Parse_type_meta.Expression original -> original == expression | _ -> false)
  in
  let record_stmt statement =
    record_owner (function Parse_type_meta.Statement original -> original == statement | _ -> false)
  in
  let body = rewrite_cardano_bools ~record_expr ~record_stmt [] p.body |> ensure_trailing_accept in
  ({p with body}, {meta with Parse_type_meta.script_uses = List.rev !active})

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

let script_uses_of_detailed ((_, meta) : detailed) = meta.Parse_type_meta.script_uses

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

(** Detailed Menhir result: program plus the type/field location table
    captured under the same lock. *)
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
        Ok (post_resolve ~meta p)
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
          (* Lexer unexpected-character faults have a stable code distinct
             from generic [Parser.Error] and owned grammar diagnostics. *)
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
