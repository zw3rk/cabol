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

let has_column_loc (msg : string) : bool =
  let n = String.length msg in
  let rec scan i =
    if i + 6 > n then false
    else if String.sub msg i 6 = "column" then true
    else scan (i + 1)
  in
  scan 0

let has_pasc_code (msg : string) : bool =
  let n = String.length msg in
  let rec scan i =
    if i + 6 > n then false
    else if String.sub msg i 6 = "PASC-E" then true
    else scan (i + 1)
  in
  scan 0

let looks_like_wirth_source (src : string) =
  let lexbuf = Lexing.from_string src in
  let saw_program = ref false in
  let saw_begin = ref false in
  let rec scan () =
    if !saw_program && !saw_begin then true
    else
      match Lexer.token lexbuf with
      | Parser.PROGRAM ->
          saw_program := true;
          scan ()
      | Parser.BEGIN_KW ->
          saw_begin := true;
          scan ()
      | Parser.EOF -> false
      | _ -> scan ()
  in
  try scan () with Lexer.Error _ -> !saw_program && !saw_begin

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

let statement_column (src : string) (line_number : int) : int =
  let lines = String.split_on_char '\n' src in
  match List.nth_opt lines (line_number - 1) with
  | None -> 0
  | Some line ->
      let rec first_nonspace i =
        if i < String.length line && (line.[i] = ' ' || line.[i] = '\t') then
          first_nonspace (i + 1)
        else i
      in
      first_nonspace 0

let ensure_column_loc (src : string) (msg : string) : string =
  if has_column_loc msg then msg
  else
    match line_number_from_loc msg with
    | None -> msg
    | Some line_number ->
        Printf.sprintf "%s (statement starts at column %d)" msg
          (statement_column src line_number)

let parse_mutex = Mutex.create ()

let with_parse_lock f =
  (* Menhir and the legacy RD parser retain mutable per-parse tables.  Keep
     the lock around the complete parse, including fallback and resolution;
     partial locking would make concurrent callers appear deterministic. *)
  Mutex.lock parse_mutex;
  Fun.protect ~finally:(fun () -> Mutex.unlock parse_mutex) f

let menhir_of_string_unlocked (src : string) : (program, string) result =
  let lexbuf = Lexing.from_string src in
  lexbuf.lex_curr_p <-
    { lexbuf.lex_curr_p with pos_fname = "<input>"; pos_lnum = 1 };
  try
    let p = Parser.main Lexer.token lexbuf in
    Ok (post_resolve p)
  with
  | Lexer.Error (msg, pos) ->
      let col = pos.pos_cnum - pos.pos_bol in
      Error
        (Printf.sprintf "PasCard parse: line %d, column %d: %s" pos.pos_lnum
           col msg)
  | Failure msg ->
      (* Our grammar failwiths and Menhir library messages. *)
      if String.length msg >= 13 && String.sub msg 0 13 = "PasCard parse" then
        if has_line_loc msg then Error msg
        else
          let pos = lexbuf.lex_curr_p in
          let col = pos.pos_cnum - pos.pos_bol in
          Error
            (Printf.sprintf "PasCard parse: line %d, column %d: %s"
               pos.pos_lnum col
               (String.sub msg 13 (String.length msg - 13)
               |> String.trim))
      else Error (Printf.sprintf "PasCard parse: %s" msg)
  | Parser.Error ->
      let pos = lexbuf.lex_curr_p in
      let col = pos.pos_cnum - pos.pos_bol in
      Error
        (Printf.sprintf
           "PasCard parse: PASC-E2001: line %d: syntax error near column %d (unexpected \
            token or incomplete construct; check if/case/function closers, \
            require-*/when patterns)"
           pos.pos_lnum col)

let menhir_of_string (src : string) : (program, string) result =
  with_parse_lock (fun () -> menhir_of_string_unlocked src)

let of_string_unlocked (src : string) : (program, string) result =
  match menhir_of_string_unlocked src with
  | Ok p -> Ok p
  | Error menhir_err
    when has_pasc_code menhir_err && looks_like_wirth_source src ->
      Error menhir_err
  | Error menhir_err -> (
      (* Fall back to recursive-descent for richer diagnostics / edge cases. *)
      match Parse_rd.of_string src with
      | Ok p -> Ok (post_resolve p)
      | Error rd_err ->
          (* Keep RD's richer semantic messages and augment its older
             line-only locations with the statement's source column. *)
          if has_line_loc rd_err then Error (ensure_column_loc src rd_err)
          else Error menhir_err)

let of_string (src : string) : (program, string) result =
  with_parse_lock (fun () -> of_string_unlocked src)

let of_file (path : string) : (program, string) result =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error (Printf.sprintf "PasCard parse: %s" msg)
  with
  | Error m -> Error m
  | Ok src -> of_string src
