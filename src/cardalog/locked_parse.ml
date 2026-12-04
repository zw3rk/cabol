(* EP-F1 M3 — the shared locked clause parser, moved out of
   [Locked_surface] so user modules and library files parse clauses with
   one grammar: terms, goals (calls, comparisons, aggregates), and clauses
   (`head.` / `head :- body.`). Directives stay with their owners:
   module directives in [Locked_surface], schema directives in
   [Locked_schema]. *)

open Locked_core

type pstate = {
  toks : Syntax.token array;
  mutable idx : int;
  filename : string;
}

let make ~filename toks = { toks = Array.of_list toks; idx = 0; filename }

let peek st = st.toks.(st.idx)

let advance st =
  let tok = st.toks.(st.idx) in
  if st.idx < Array.length st.toks - 1 then st.idx <- st.idx + 1;
  tok

let at st (kind : Syntax.token_kind) =
  let open Syntax in
  match (peek st).kind, kind with
  | Ident a, Ident b -> String.equal a b
  | Integer_token a, Integer_token b -> String.equal a b
  | Quoted_atom a, Quoted_atom b -> String.equal a b
  | a, b -> a = b

let at_eof st = at st Syntax.Eof

let token_description (tok : Syntax.token) =
  let open Syntax in
  match tok.kind with
  | Ident s -> Printf.sprintf "identifier `%s`" s
  | Integer_token s -> Printf.sprintf "integer `%s`" s
  | String_token _ -> "string literal"
  | Quoted_atom s -> Printf.sprintf "quoted atom `%s`" s
  | Left_bracket -> "`[`"
  | Right_bracket -> "`]`"
  | Slash -> "`/`"
  | Greater -> "`>`"
  | Left_paren -> "`(`"
  | Right_paren -> "`)`"
  | Comma -> "`,`"
  | Dot -> "`.`"
  | Neck -> "`:-`"
  | Query_mark -> "`?-`"
  | Colon -> "`:`"
  | Double_colon -> "`::`"
  | Question -> "`?`"
  | Greater_equal_token -> "`>=`"
  | Less_equal_token -> "`<=`"
  | Equals_token -> "`=`"
  | Eof -> "end of input"

let point_line_column (span : Syntax.span) =
  (span.Syntax.start_pos.Syntax.line, span.Syntax.start_pos.Syntax.column)

(* Local parse-shape exception for the locked readers; each owner converts
   it into its own envelope ([Locked_surface] keeps CLOG-LC2-E-PARSE,
   [Locked_schema] reports CLOG-E3100). *)
exception Locked_parse_failure of Syntax.span * string

let failure st (span : Syntax.span) message =
  let line, column = point_line_column span in
  Locked_parse_failure (Syntax.point_span st.filename line column, message)

let expect_kind st (kind : Syntax.token_kind) description =
  if at st kind then advance st
  else
    raise
      (failure st (peek st).span
         (Printf.sprintf "expected %s, found %s" description
            (token_description (peek st))))

type comparison_goal = {
  left : Syntax.term Syntax.located;
  operator : Syntax.span;
  op : [ `Ge | `Gt | `Le ];
  right : Syntax.term Syntax.located;
}

(* L2a (residual-closure 2026-10-05) — the CLG-11 bounded aggregates land on
   the check route: `count(Rel(args), Total)` and
   `sum(Rel(args), Value, Total)`. The counted target is a plain relation
   call; the result (and the sum's value selector) are variables governed by
   the aggregate mode law in [Locked_surface.check_aggregate]. *)
type aggregate_kind = ACount | ASum

type aggregate_goal = {
  aggregate_kind : aggregate_kind;
  aggregate_name_span : Syntax.span;
  inner : Syntax.atom Syntax.located;
  value : Syntax.term Syntax.located option;
  result : Syntax.term Syntax.located;
  span : Syntax.span;
}

type not_goal = {
  inner : Syntax.atom Syntax.located;
  span : Syntax.span;
}

(* G6 (lane 91): the equality goal `Left = Right` tests (or binds)
   bytes, integers, and Data-carried bytes. Operands are variables or
   string/integer literals; atoms defer to the lowerer (E3103, as in
   G5); compounds refuse here (CLG-04: bind the field to a variable
   first). *)
type equal_goal = {
  left : Syntax.term Syntax.located;
  operator : Syntax.span;
  right : Syntax.term Syntax.located;
}

type goal =
  | G_call of Syntax.atom Syntax.located
  | G_compare of comparison_goal
  | G_equal of equal_goal
  | G_aggregate of aggregate_goal
  | G_not of not_goal

type clause = {
  head : Syntax.atom Syntax.located;
  body : goal list;
  span : Syntax.span;
}

let rec parse_term st =
  let open Syntax in
  match (peek st).kind with
  | Integer_token text ->
      let tok = advance st in
      let value =
        try Z.of_string text
        with _ -> raise (failure st tok.span (Printf.sprintf "invalid integer term `%s`" text))
      in
      { node = Integer_literal value; span = tok.span }
  | String_token value ->
      let tok = advance st in
      { node = String_literal value; span = tok.span }
  | Quoted_atom value ->
      let tok = advance st in
      { node = Atom value; span = tok.span }
  | Ident name when is_lower_name name ->
      let name_tok = advance st in
      if at st Left_paren then (
        ignore (advance st);
        let arguments = parse_term_arguments st in
        let close = expect_kind st Right_paren "`)` closing the compound term" in
        {
          node = Compound { name = { node = name; span = name_tok.span }; arguments };
          span = { start_pos = name_tok.span.start_pos; end_pos = close.span.end_pos };
        })
      else { node = Atom name; span = name_tok.span }
  | Ident name when is_variable_name name ->
      let tok = advance st in
      { node = Variable name; span = tok.span }
  | _ ->
      let tok = peek st in
      raise
        (failure st tok.span
           (Printf.sprintf
              "invalid term: expected a lower-case atom, variable, integer, string, or compound term; found %s"
              (token_description tok)))

and parse_term_arguments st =
  let open Syntax in
  if at st Right_paren then []
  else
    let rec more acc =
      let term = parse_term st in
      if at st Comma then (
        ignore (advance st);
        if at st Right_paren then raise (failure st (peek st).span "expected a term after `,`");
        more (term :: acc))
      else List.rev (term :: acc)
    in
    more []

let parse_atom_head st =
  let open Syntax in
  let name_tok = peek st in
  let name =
    match name_tok.kind with
    | Ident value when is_lower_name value -> value
    | _ -> raise (failure st name_tok.span "expected a lower_snake_case predicate name")
  in
  ignore (advance st);
  if at st Left_paren then (
    ignore (advance st);
    let arguments = parse_term_arguments st in
    let close = expect_kind st Right_paren "`)` closing the clause head" in
    {
      node =
        {
          predicate = { node = name; span = name_tok.span };
          arguments;
        };
      span = { start_pos = name_tok.span.start_pos; end_pos = close.span.end_pos };
    })
  else
    {
      node = { predicate = { node = name; span = name_tok.span }; arguments = [] };
      span = name_tok.span;
    }

let is_comparison_operator (kind : Syntax.token_kind) =
  let open Syntax in
  match kind with
  | Greater_equal_token | Greater | Less_equal_token -> true
  | _ -> false

(* L2a: the reserved aggregate/arithmetic builtin names. They carry their
   built-in meaning in goal position and may not be counted over, summed
   over, or defined by user clauses (CLG-11; the M-L reserved-name law).
   EP-F1 M4: `not` joins them (negation is a goal form, not a relation). *)
let reserved_builtin_name name =
  match name with
  | "count" | "sum" | "mul" | "div" | "mod" | "not" -> true
  | _ -> false

let aggregate_kind_of_name = function
  | "count" -> Some ACount
  | "sum" -> Some ASum
  | _ -> None

(* L2a: parse `count(Rel(args), Total)` / `sum(Rel(args), Value, Total)`.
   The counted target must be a plain relation call; the reserved builtins
   refuse as targets (no aggregate over an aggregate), and the result must
   be a variable token (the mode law itself is checked, not parsed). *)
let parse_aggregate_goal st =
  let open Syntax in
  let builtin_tok = peek st in
  let builtin =
    match builtin_tok.kind with
    | Ident name -> name
    | _ -> assert false
  (* parse_goal only dispatches here for count/sum followed by `(` *)
  in
  ignore (advance st);
  ignore (expect_kind st Left_paren (Printf.sprintf "`(` after the aggregate builtin `%s`" builtin));
  let inner_tok = peek st in
  let inner_call_follows =
    match
      (if st.idx + 1 < Array.length st.toks then Some st.toks.(st.idx + 1).kind else None)
    with
    | Some Left_paren -> true
    | _ -> false
  in
  let inner =
    match inner_tok.kind with
    | Ident inner_name when reserved_builtin_name inner_name ->
        raise
          (failure st inner_tok.span
             (Printf.sprintf
                "aggregate over the reserved builtin `%s` is not a bounded enumeration (CLG-11: count/2 and sum/3 run over finite helper relations)"
                inner_name))
    | Ident _ when inner_call_follows -> parse_atom_head st
    | _ ->
        raise
          (failure st inner_tok.span
             "the aggregate target must be a relation call, e.g. `count(helper(_), Total)`")
  in
  ignore
    (expect_kind st Comma (Printf.sprintf "`,` after the aggregate target of `%s`" builtin));
  let parse_result () =
    let tok = peek st in
    match tok.kind with
    | Ident value when is_variable_name value ->
        ignore (advance st);
        { node = Variable value; span = tok.span }
    | _ ->
        raise
          (failure st tok.span
             (Printf.sprintf "the result of `%s` must be a variable (CLG-11)" builtin))
  in
  let value, result =
    match builtin with
    | "count" -> (None, parse_result ())
    | "sum" ->
        let value = parse_term st in
        ignore (expect_kind st Comma "`,` after the sum value selector");
        (Some value, parse_result ())
    | _ -> assert false
  in
  let close = expect_kind st Right_paren (Printf.sprintf "`)` closing the `%s` aggregate" builtin) in
  G_aggregate
    { aggregate_kind = (match aggregate_kind_of_name builtin with Some kind -> kind | None -> assert false);
      aggregate_name_span = builtin_tok.span;
      inner;
      value;
      result;
      span =
        { start_pos = builtin_tok.span.start_pos; end_pos = close.span.end_pos };
    }

(* EP-F1 M4: parse `not(Rel(args))`. The negated target is a plain
   relation call: the reserved builtins (aggregates, arithmetic, `not`
   itself) refuse as targets, and anything else that is not a call
   refuses too. Groundness is checked, not parsed. *)
let parse_not_goal st =
  let open Syntax in
  let not_tok = peek st in
  ignore (advance st);
  ignore (expect_kind st Left_paren "`(` after `not`");
  let inner_tok = peek st in
  let inner_call_follows =
    match
      (if st.idx + 1 < Array.length st.toks then Some st.toks.(st.idx + 1).kind else None)
    with
    | Some Left_paren -> true
    | _ -> false
  in
  let inner =
    match inner_tok.kind with
    | Ident inner_name when reserved_builtin_name inner_name ->
        raise
          (failure st inner_tok.span
             (Printf.sprintf
                "negation over the reserved builtin `%s` is not ground negation (M4: `not` takes a plain relation call)"
                inner_name))
    | Ident _ when inner_call_follows -> parse_atom_head st
    | _ ->
        raise
          (failure st inner_tok.span
             "the negated target must be a relation call, e.g. `not(helper(X))`")
  in
  let close = expect_kind st Right_paren "`)` closing the `not` goal" in
  G_not
    { inner;
      span =
        { start_pos = not_tok.span.start_pos; end_pos = close.span.end_pos };
    }

let parse_goal st =
  let open Syntax in
  let start = peek st in
  let call_follows =
    match
      (if st.idx + 1 < Array.length st.toks then Some st.toks.(st.idx + 1).kind else None)
    with
    | Some Left_paren -> true
    | _ -> false
  in
  let refuse_here message =
    let line, column = point_line_column start.span in
    raise
      (Locked_parse_failure (Syntax.point_span st.filename line column, message))
  in
  match start.kind with
  | Ident "not" when call_follows ->
      (* EP-F1 M4: `not(Rel(args))` lands on the check route: ground
         negation in the reference executor's shape (a plain relation
         call; aggregates, comparisons, and nesting refuse here). *)
      parse_not_goal st
  | Ident "not" ->
      ignore (advance st);
      refuse_here
        "negation is `not(Rel(args))` on the locked module surface (M4: a plain relation call inside)"
  | Ident ("count" | "sum") when call_follows ->
      (* L2a: the CLG-11 bounded aggregates land on the check route. *)
      parse_aggregate_goal st
  | Ident ("mul" | "div" | "mod") when call_follows ->
      ignore (advance st);
      refuse_here
        (Printf.sprintf
           "arithmetic evaluation `%s` is not accepted on the locked module surface (pending-route typed-route form; CLG-15)"
           (match start.kind with Ident value -> value | _ -> "?"))
  | Ident _ when call_follows ->
      let atom = parse_atom_head st in
      if is_comparison_operator (peek st).kind then
        let line, column = point_line_column atom.span in
        raise
          (Locked_parse_failure
             ( Syntax.point_span st.filename line column,
               "locked-surface comparisons take variable or integer operands; bind the compound term's field to a head variable first (CLG-04)" ))
      else G_call atom
  | _ -> (
      let left = parse_term st in
      (* G6 (lane 91): `Left = Right` parses before the comparison
         operators; string literals may lead. Anything but a variable
         or a string/integer literal (atoms included) refuses on the
         spot: compounds and key literals cannot be tested here. *)
      if (peek st).kind = Syntax.Equals_token then
        match left.node with
        | Variable _ | Integer_literal _ | String_literal _ | Atom _ ->
            let operator_tok = advance st in
            let right = parse_term st in
            (match right.node with
             | Variable _ | Integer_literal _ | String_literal _ | Atom _ ->
                 G_equal { left; operator = operator_tok.span; right }
             | _ ->
                 raise
                   (failure st right.span
                      "locked-surface equality takes variable or string/integer literal operands; bind a compound term's field to a variable first (G6: no compound operands, CLG-04)"))
        | _ ->
            raise
              (failure st left.span
                 "locked-surface equality takes variable or string/integer literal operands; found a compound term in operand position (G6: no compound operands, CLG-04)")
      else
        match left.node with
        | Variable _ | Integer_literal _ ->
            let operator_tok = peek st in
            if not (is_comparison_operator operator_tok.kind) then
              raise
                (failure st operator_tok.span
                   (Printf.sprintf "expected a comparison operator (`>=`, `>`, or `<=`), found %s"
                      (token_description operator_tok)));
            ignore (advance st);
            let op =
              match operator_tok.kind with
              | Syntax.Greater_equal_token -> `Ge
              | Syntax.Greater -> `Gt
              | Syntax.Less_equal_token -> `Le
              | _ -> assert false
            in
            let right = parse_term st in
            (match right.node with
             | Variable _ | Integer_literal _ ->
                 G_compare { left; operator = operator_tok.span; op; right }
             | _ ->
                 raise
                   (failure st right.span
                      "locked-surface comparisons take variable or integer operands"))
        | _ ->
            raise
              (failure st left.span
                 "locked-surface goals are relation calls or variable/integer comparisons; found a compound term in operand position"))

let parse_goals st =
  let open Syntax in
  let rec more acc =
    let goal = parse_goal st in
    if at st Comma then (
      ignore (advance st);
      if at st Dot then raise (failure st (peek st).span "expected a goal after `,`");
      more (goal :: acc))
    else List.rev (goal :: acc)
  in
  more []

(* One clause: `head.` or `head :- body.` *)
let parse_clause st =
  let open Syntax in
  let head = parse_atom_head st in
  let whole close = { start_pos = head.span.start_pos; end_pos = close.span.end_pos } in
  if at st Dot then
    let dot = advance st in
    { head; body = []; span = whole dot }
  else if at st Neck then (
    ignore (advance st);
    if at st Dot then raise (failure st (peek st).span "expected a goal after `:-`");
    let body = parse_goals st in
    let dot = expect_kind st Dot "`.` closing the clause" in
    { head; body; span = whole dot })
  else raise (failure st (peek st).span "expected `.` for a fact or `:-` for a rule")
