module D = Cabol_backend.Diagnostic
module L = Cardalog_lex
module A = Cardalog_ast

exception Parse_error of D.t

let fail_at ?help code loc msg =
  raise
    (Parse_error
       (D.error ~code ~message:msg ~primary:loc ?help ~origin:D.Parser
          ~language_id:"cardalog" ()))

(* ------------------------------------------------------------------ *)
(* Drift vocabulary (OPEN-WORLD-GOLDEN-SPEC §3, CardaLog column).       *)
(* ------------------------------------------------------------------ *)

let dynamic_db_names =
  [ "assert"; "asserta"; "assertz"; "retract"; "retractall"; "abolish" ]

let meta_call_names =
  [ "findall"; "bagof"; "setof"; "forall"; "aggregate_all"; "apply" ]

let legacy_dsl_words = [ "FACT"; "RULE"; "THRESHOLD" ]

let check_word loc = function
  | `Atom a ->
      if List.mem a dynamic_db_names then
        fail_at Nongoal.dynamic_database loc (Nongoal.dynamic_database_message a)
          ~help:"declare facts as clauses; the clause database is static"
      else if a = "while" then
        fail_at "CLOG-E2821" loc
          "`while` loops are not CardaLog; iteration is bounded and spelled \
           sum_all/3 or count_all/3 over a ledger generator"
      else if List.mem a meta_call_names then
        fail_at Nongoal.meta_call loc
          (Printf.sprintf
             "meta-call `%s` is not CardaLog; use sum_all/3 or count_all/3 \
              for bounded aggregation"
             a)
  | `Var v ->
      if List.mem v legacy_dsl_words then
        fail_at "CLOG-E2820" loc
          (Printf.sprintf
             "`%s` is the retired line-DSL keyword, not Prolog; write Horn \
              clauses (`head(...) :- body.`)"
             v)
      else if v = "WHILE" then
        fail_at "CLOG-E2821" loc
          "`WHILE` loops are not CardaLog; iteration is bounded and spelled \
           sum_all/3 or count_all/3 over a ledger generator"

(* ------------------------------------------------------------------ *)
(* Token cursor.                                                        *)
(* ------------------------------------------------------------------ *)

type st = { toks : L.token array; mutable pos : int; filename : string }

let cur st = st.toks.(st.pos)
let peek_at st k = st.toks.(min (st.pos + k) (Array.length st.toks - 1))
let advance st = if st.pos < Array.length st.toks - 1 then st.pos <- st.pos + 1

let span_of a b =
  {
    a with
    D.line_end = b.D.line_end;
    col_end = b.D.col_end;
  }

let describe = function
  | L.Atom a -> Printf.sprintf "`%s`" a
  | L.Quoted a -> Printf.sprintf "'%s'" a
  | L.Var v -> Printf.sprintf "variable %s" v
  | L.Int z -> Z.to_string z
  | L.Str s -> Printf.sprintf "%S" s
  | L.Lparen -> "`(`"
  | L.Rparen -> "`)`"
  | L.Lbracket -> "`[`"
  | L.Rbracket -> "`]`"
  | L.Comma -> "`,`"
  | L.Bar -> "`|`"
  | L.Semi -> "`;`"
  | L.Cut -> "`!`"
  | L.End -> "the clause-ending `.`"
  | L.Eof -> "end of file"

let syntax_error st msg =
  let t = cur st in
  fail_at "CLOG-E1002" t.L.loc
    (Printf.sprintf "%s (found %s)" msg (describe t.L.kind))

let expect st kind what =
  let t = cur st in
  if t.L.kind = kind then advance st else syntax_error st ("expected " ^ what)

(* ------------------------------------------------------------------ *)
(* Operator table (ISO subset).                                         *)
(* ------------------------------------------------------------------ *)

type assoc = Xfx | Xfy | Yfx

let infix_op = function
  | ":-" -> Some (1200, Xfx)
  | "->" -> Some (1050, Xfy)
  | "=" | "\\=" | "==" | "\\==" | "is" | "=:=" | "=\\=" | "<" | ">" | "=<"
  | ">=" | "@<" | "@=<" | "@>" | "@>=" ->
      Some (700, Xfx)
  | "+" | "-" -> Some (500, Yfx)
  | "*" | "/" | "//" | "mod" | "rem" | "div" -> Some (400, Yfx)
  | _ -> None

let infix_of_token (t : L.token) ~in_arg =
  match t.L.kind with
  | L.Semi -> Some (";", 1100, Xfy)
  | L.Comma when not in_arg -> Some (",", 1000, Xfy)
  | L.Atom a -> (
      match infix_op a with Some (p, k) -> Some (a, p, k) | None -> None)
  | _ -> None

let starts_term (t : L.token) =
  match t.L.kind with
  | L.Atom _ | L.Quoted _ | L.Var _ | L.Int _ | L.Str _ | L.Lparen
  | L.Lbracket | L.Cut ->
      true
  | _ -> false

(* ------------------------------------------------------------------ *)
(* Terms.                                                               *)
(* ------------------------------------------------------------------ *)

let rec parse_term st ~max ~in_arg =
  let left, lprec = parse_primary st ~max ~in_arg in
  parse_infix st ~max ~in_arg left lprec

and parse_infix st ~max ~in_arg left lprec =
  let t = cur st in
  match infix_of_token t ~in_arg with
  | Some (name, prec, assoc) when prec <= max ->
      let left_max = match assoc with Yfx -> prec | Xfx | Xfy -> prec - 1 in
      let right_max = match assoc with Xfy -> prec | Xfx | Yfx -> prec - 1 in
      if lprec > left_max then left
      else (
        (match t.L.kind with
        | L.Atom a -> check_word t.L.loc (`Atom a)
        | _ -> ());
        advance st;
        let right = parse_term st ~max:right_max ~in_arg in
        let loc = span_of left.A.tloc right.A.tloc in
        let node = A.mk_term loc (A.Cmp (name, [ left; right ])) in
        parse_infix st ~max ~in_arg node prec)
  | _ -> left

and parse_args st =
  (* After the opening paren of a compound. *)
  let rec go acc =
    let a = parse_term st ~max:1200 ~in_arg:true in
    match (cur st).L.kind with
    | L.Comma ->
        advance st;
        go (a :: acc)
    | L.Rparen ->
        advance st;
        List.rev (a :: acc)
    | _ -> syntax_error st "expected `,` or `)` in argument list"
  in
  go []

and parse_primary st ~max ~in_arg =
  let t = cur st in
  match t.L.kind with
  | L.Int z ->
      advance st;
      (A.mk_term t.L.loc (A.Int z), 0)
  | L.Var v ->
      check_word t.L.loc (`Var v);
      advance st;
      (A.mk_term t.L.loc (A.Var v), 0)
  | L.Str s ->
      advance st;
      (A.mk_term t.L.loc (A.Str s), 0)
  | L.Cut ->
      fail_at Nongoal.cut t.L.loc Nongoal.cut_message
        ~help:"CardaLog has no operational cut; clauses are exclusive by head \
               pattern or disjoined with `;`"
  | L.Quoted name -> (
      advance st;
      let n = cur st in
      match n.L.kind with
      | L.Lparen when not n.L.layout_before ->
          advance st;
          let args = parse_args st in
          (A.mk_term (span_of t.L.loc (peek_at st (-1)).L.loc) (A.Cmp (name, args)), 0)
      | _ -> (A.mk_term t.L.loc (A.Atom name), 0))
  | L.Lparen ->
      advance st;
      let inner = parse_term st ~max:1200 ~in_arg:false in
      expect st L.Rparen "`)`";
      (inner, 0)
  | L.Lbracket ->
      advance st;
      if (cur st).L.kind = L.Rbracket then (
        let e = cur st in
        advance st;
        (A.mk_term (span_of t.L.loc e.L.loc) (A.List []), 0))
      else
        let rec go acc =
          let a = parse_term st ~max:1200 ~in_arg:true in
          match (cur st).L.kind with
          | L.Comma ->
              advance st;
              go (a :: acc)
          | L.Rbracket ->
              let e = cur st in
              advance st;
              (A.mk_term (span_of t.L.loc e.L.loc) (A.List (List.rev (a :: acc))), 0)
          | L.Bar ->
              advance st;
              let tail = parse_term st ~max:1200 ~in_arg:true in
              expect st L.Rbracket "the `]` closing the list tail";
              let elems = List.rev (a :: acc) in
              let rec chain = function
                | [] -> tail
                | h :: rest ->
                    let tl = chain rest in
                    A.mk_term (span_of h.A.tloc tl.A.tloc) (A.Cons (h, tl))
              in
              (chain elems, 0)
          | _ -> syntax_error st "expected `,` or `]` in list"
        in
        go []
  | L.Atom a -> (
      check_word t.L.loc (`Atom a);
      advance st;
      let n = cur st in
      match n.L.kind with
      | L.Lparen when not n.L.layout_before ->
          advance st;
          let args = parse_args st in
          let e = peek_at st (-1) in
          (A.mk_term (span_of t.L.loc e.L.loc) (A.Cmp (a, args)), 0)
      | _ -> (
          (* Prefix operators: \+ (900 fy), - (200 fy), :- / ?- (1200 fx). *)
          match a with
          | "-" when (match n.L.kind with L.Int _ -> not n.L.layout_before | _ -> false) ->
              let z = match n.L.kind with L.Int z -> z | _ -> Z.zero in
              advance st;
              (A.mk_term (span_of t.L.loc n.L.loc) (A.Int (Z.neg z)), 0)
          | "\\+" | "-" when starts_term n ->
              let prec = if a = "-" then 200 else 900 in
              if prec > max then (A.mk_term t.L.loc (A.Atom a), 0)
              else
                let arg = parse_term st ~max:prec ~in_arg in
                (A.mk_term (span_of t.L.loc arg.A.tloc) (A.Cmp (a, [ arg ])), prec)
          | ":-" | "?-" when starts_term n ->
              let arg = parse_term st ~max:1199 ~in_arg in
              (A.mk_term (span_of t.L.loc arg.A.tloc) (A.Cmp (a, [ arg ])), 1200)
          | _ -> (A.mk_term t.L.loc (A.Atom a), 0)))
  | _ -> syntax_error st "expected a term"

(* ------------------------------------------------------------------ *)
(* Goals.                                                               *)
(* ------------------------------------------------------------------ *)

let rec flatten_conj (t : A.term) =
  match t.A.t with
  | A.Cmp (",", [ a; b ]) -> flatten_conj a @ flatten_conj b
  | _ -> [ t ]

let cmp_of = function
  | ">=" -> Some A.Ge
  | "=<" -> Some A.Le
  | ">" -> Some A.Gt
  | "<" -> Some A.Lt
  | "=:=" -> Some A.Num_eq
  | "=\\=" -> Some A.Num_ne
  | "@>=" -> Some A.BGe
  | "@=<" -> Some A.BLe
  | "@>" -> Some A.BGt
  | "@<" -> Some A.BLt
  | _ -> None

let rec goal_of_term (t : A.term) : A.goal =
  let mk g = A.mk_goal t.A.tloc g in
  match t.A.t with
  | A.Atom "true" -> mk A.True
  | A.Atom a -> mk (A.Call (a, []))
  | A.Var _ ->
      fail_at Nongoal.meta_call t.A.tloc
        "a variable cannot be a goal (meta-call is not CardaLog)"
  | A.Int _ | A.Str _ | A.List _ | A.Cons _ ->
      fail_at "CLOG-E1002" t.A.tloc "this term is not a goal"
  | A.Cmp (",", _) -> fail_at "CLOG-E1002" t.A.tloc "nested conjunction"
  | A.Cmp (";", [ a; b ]) -> mk (A.Or (goals_of_term_exn a, goals_of_term_exn b))
  | A.Cmp ("->", _) ->
      fail_at "CLOG-E2822" t.A.tloc
        "if-then-else (`->`) is not supported in clause bodies"
        ~help:"split into exclusive clauses selected by head patterns, or use \
               `;` with a guard"
  | A.Cmp ("\\+", [ g ]) -> mk (A.Not (goals_of_term_exn g))
  | A.Cmp ("=", [ a; b ]) -> mk (A.Unify (a, b))
  | A.Cmp ("is", [ a; b ]) -> mk (A.Is (a, b))
  | A.Cmp (op, [ a; b ]) when cmp_of op <> None ->
      mk (A.Compare (Option.get (cmp_of op), a, b))
  | A.Cmp (("sum_all" | "count_all") as k, [ v; g; r ]) ->
      mk
        (A.Aggregate
           ((if k = "sum_all" then A.Sum_all else A.Count_all), v,
            goals_of_term_exn g, r))
  | A.Cmp (("\\=" | "==" | "\\==" | "+" | "-" | "*" | "/" | "//" | "mod"
           | "rem" | "div" | "\\+" | ":-" | "?-"), _) ->
      fail_at "CLOG-E1002" t.A.tloc
        "this operator is not a CardaLog goal"
  | A.Cmp (f, args) -> mk (A.Call (f, args))

and goals_of_term_exn (t : A.term) = List.map goal_of_term (flatten_conj t)

let goals_of_term t =
  try Ok (goals_of_term_exn t) with Parse_error d -> Error d

(* ------------------------------------------------------------------ *)
(* Statements.                                                          *)
(* ------------------------------------------------------------------ *)

let directive_of (t : A.term) loc =
  match t.A.t with
  | A.Cmp ("data", [ spec ]) ->
      { A.dname = "data"; dargs = [ spec ]; dloc = loc }
  | A.Cmp (name, args) -> { A.dname = name; dargs = args; dloc = loc }
  | A.Atom name -> { A.dname = name; dargs = []; dloc = loc }
  | _ -> fail_at "CLOG-E1002" loc "malformed directive"

let parse_statement st =
  let first = cur st in
  match first.L.kind with
  | L.Atom ":-"
    when (match (peek_at st 1).L.kind with L.Atom "data" -> true | _ -> false)
    ->
      (* :- data type/N = [ctor(...) -> constr(K), ...]. *)
      advance st;
      advance st;
      let spec = parse_term st ~max:1199 ~in_arg:false in
      expect st L.End "`.` after the data declaration";
      A.Directive
        {
          A.dname = "data";
          dargs = [ spec ];
          dloc = span_of first.L.loc spec.A.tloc;
        }
  | _ -> (
      let t = parse_term st ~max:1200 ~in_arg:false in
      let last = peek_at st (-1) in
      expect st L.End "`.` at the end of the clause";
      let loc = span_of first.L.loc last.L.loc in
      match t.A.t with
      | A.Cmp (":-", [ d ]) -> A.Directive (directive_of d loc)
      | A.Cmp ("?-", _) ->
          fail_at "CLOG-E1002" loc "queries (`?-`) are not CardaLog source"
      | A.Cmp (":-", [ head; body ]) ->
          (match A.head_indicator head with
          | None -> fail_at "CLOG-E1002" head.A.tloc "malformed clause head"
          | Some _ -> ());
          A.Clause
            { A.head; body = List.map goal_of_term (flatten_conj body); cloc = loc }
      | _ ->
          (match A.head_indicator t with
          | None -> fail_at "CLOG-E1002" t.A.tloc "malformed fact"
          | Some _ -> ());
          A.Clause { A.head = t; body = []; cloc = loc })

let parse ~filename source =
  match
    Cabol_blaster.Blaster_family.extract_surface ~language:Cardalog ~filename
      source
  with
  | Error msg ->
      Error
        (D.error ~code:"CLOG-E1002" ~message:msg
           ~primary:
             { D.filename; line_start = 1; line_end = 1; col_start = 1;
               col_end = 1 }
           ~origin:D.Parser ~language_id:"cardalog" ())
  | Ok surface ->
  match L.lex ~filename surface.stripped with
  | Error d -> Error d
  | Ok toks -> (
      let st = { toks = Array.of_list toks; pos = 0; filename } in
      try
        let rec go acc =
          if (cur st).L.kind = L.Eof then List.rev acc
          else go (parse_statement st :: acc)
        in
        let statements = go [] in
        Ok { A.source_path = st.filename; statements }
      with Parse_error d -> Error d)
