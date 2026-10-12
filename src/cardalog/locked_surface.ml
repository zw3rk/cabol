(* Q-R route landing (gap-closure 2026-10-03, stage W3-QR; landed 2026-10-04)
   — the locked FC01 surface reader for the base `cardalog check` route.

   The locked surface is the byte-locked fixture's language stratum
   (`test/family/locked_fc01/family_vesting_claim.clog`, style guide
   `sections/cardalog.md` CLG-01..CLG-20): the module skeleton
   (`:- module/2`, `:- use_module/1`, `:- plutus(v3).`,
   `:- export_validator/1`, `:- traversal_bound/2`), LD-D3 declaration
   directives (`:- predicate/1`, `:- argument/4`, `:- determinism/2`),
   schema-checked nested compound clause heads
   (`claim(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
   just(vesting_datum(…)))))`), imported relations (`tx_signer/2`,
   `tx_validity_start/2`, …), comma conjunction, `:-` clauses, and percent
   comments.

   Dispatch is per-form additive: `has_module_skeleton` fires only when the
   first statement of the file is the locked `:- module(` directive — a
   spelling no pre-lock program could lex — so every program that checked
   before takes exactly its old route. What `check` means here is the
   route-landing contract: the module is well-formed against the locked
   register (schema tags/arities, declared signatures, bound declarations,
   grounding-before-comparison, entry resolution, acyclic relations).
   Lowering to residual UPLC stays closed (accepted-pending-route, A6):
   `cardalog compile` refuses locked modules with a located, final
   diagnostic.

   Diagnostics are located (`file:line:col-line:col`): token- and
   statement-shape failures keep the route's established CLOG-LC2-E-PARSE
   envelope; register violations carry the dedicated CLOG-E30xx codes. *)

module StringSet = Set.Make (String)
module IndicatorMap = Map.Make (struct
  type t = string * int

  let compare = compare
end)

type indicator = {
  iname : string;
  iarity : int;
  ispan : Syntax.span;
}

type lmode = LIn | LOut
type ldet = LDet | LSemidet | LMulti | LNondet
type ltyp = LInteger | LString | LNamed of string

type error_kind = [ `Parse | `Checked ]

type locked_error = {
  code : string;
  span : Syntax.span;
  message : string;
  kind : error_kind;
}

let format_error (e : locked_error) =
  Printf.sprintf "%s: %s: %s" e.code (Syntax.string_of_span e.span) e.message

let string_of_error = format_error

let err ?(kind : error_kind = `Checked) code span message = { code; span; message; kind }

let ( let* ) = Result.bind

let indicator_string { iname; iarity; _ } = Printf.sprintf "%s/%d" iname iarity

let string_of_ltyp = function
  | LInteger -> "integer"
  | LString -> "string"
  | LNamed name -> name

let string_of_lmode = function LIn -> "in" | LOut -> "out"

let ltyp_equal left right =
  match (left, right) with
  | LInteger, LInteger | LString, LString -> true
  | LNamed a, LNamed b -> String.equal a b
  | _ -> false

let is_lower_name s =
  let length = String.length s in
  let rec scan index =
    if index = length then true
    else if s.[index] = '_' then
      index > 0 && index + 1 < length && s.[index + 1] <> '_' && scan (index + 1)
    else
      ((s.[index] >= 'a' && s.[index] <= 'z') || (s.[index] >= '0' && s.[index] <= '9'))
      && scan (index + 1)
  in
  length > 0 && s.[0] >= 'a' && s.[0] <= 'z' && scan 1

let is_variable_name s =
  String.length s > 0 && ((s.[0] >= 'A' && s.[0] <= 'Z') || s.[0] = '_')

let is_hex_string s =
  String.for_all (function '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true | _ -> false) s

let point_line_column (span : Syntax.span) =
  (span.Syntax.start_pos.Syntax.line, span.Syntax.start_pos.Syntax.column)

(* {1 Token-level parser for the locked module surface} *)

type pstate = {
  toks : Syntax.token array;
  mutable idx : int;
  filename : string;
}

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
  | Eof -> "end of input"

(* Local parse-shape exception for the locked reader; [parse] converts it
   into the route's CLOG-LC2-E-PARSE envelope. *)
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

let parse_indicator st =
  let open Syntax in
  let name_tok = peek st in
  let name =
    match name_tok.kind with
    | Ident name when is_lower_name name -> name
    | _ ->
        raise
          (failure st name_tok.span
             "expected a lower_snake_case predicate name in a predicate indicator")
  in
  ignore (advance st);
  ignore (expect_kind st Slash "`/` in the predicate indicator `name/arity`");
  let arity_tok = peek st in
  let arity =
    match arity_tok.kind with
    | Integer_token text -> (
        try Z.to_int (Z.of_string text)
        with _ ->
          raise
            (failure st arity_tok.span
               (Printf.sprintf "invalid predicate indicator arity `%s`" text)))
    | _ ->
        raise
          (failure st arity_tok.span
             "expected the arity after `/` in the predicate indicator `name/arity`")
  in
  ignore (advance st);
  if arity < 0 then
    raise (failure st arity_tok.span "predicate indicator arity must be non-negative");
  { iname = name;
    iarity = arity;
    ispan = { start_pos = name_tok.span.start_pos; end_pos = arity_tok.span.end_pos };
  }

let parse_export_list st =
  let open Syntax in
  let open_tok = expect_kind st Left_bracket "`[` opening the module export list" in
  let exports =
    if at st Right_bracket then []
    else
      let rec more acc =
        let indicator = parse_indicator st in
        if at st Comma then (
          ignore (advance st);
          if at st Right_bracket then
            raise (failure st (peek st).span "expected a predicate indicator after `,`");
          more (indicator :: acc))
        else List.rev (indicator :: acc)
      in
      more []
  in
  let close = expect_kind st Right_bracket "`]` closing the module export list" in
  (exports, { start_pos = open_tok.span.start_pos; end_pos = close.span.end_pos })

type directive =
  | D_module of {
      name : string;
      name_span : Syntax.span;
      exports : indicator list;
      span : Syntax.span;
    }
  | D_use_module of { module_name : string; span : Syntax.span }
  | D_plutus of { version : string; span : Syntax.span }
  | D_export_validator of { entry : indicator; span : Syntax.span }
  | D_traversal_bound of {
      relation : indicator;
      bound : Syntax.term Syntax.located;
      span : Syntax.span;
    }
  | D_predicate of { relation : indicator; span : Syntax.span }
  | D_argument of {
      relation : indicator;
      index : int;
      typ : ltyp;
      mode : lmode;
      span : Syntax.span;
    }
  | D_determinism of { relation : indicator; det : ldet; span : Syntax.span }

type comparison_goal = {
  left : Syntax.term Syntax.located;
  operator : Syntax.span;
  right : Syntax.term Syntax.located;
}

(* L2a (residual-closure 2026-10-05) — the CLG-11 bounded aggregates land on
   the check route: `count(Rel(args), Total)` and
   `sum(Rel(args), Value, Total)`. The counted target is a plain relation
   call; the result (and the sum's value selector) are variables governed by
   the aggregate mode law in [check_aggregate]. *)
type aggregate_kind = ACount | ASum

type aggregate_goal = {
  aggregate_kind : aggregate_kind;
  aggregate_name_span : Syntax.span;
  inner : Syntax.atom Syntax.located;
  value : Syntax.term Syntax.located option;
  result : Syntax.term Syntax.located;
  span : Syntax.span;
}

type goal =
  | G_call of Syntax.atom Syntax.located
  | G_compare of comparison_goal
  | G_aggregate of aggregate_goal

type clause = {
  head : Syntax.atom Syntax.located;
  body : goal list;
  span : Syntax.span;
}

(* Alias for annotations inside [let open Syntax] scopes, where the record
   fields [head]/[body] would otherwise resolve to [Syntax.rule]. *)
type locked_clause = clause

type item = {
  directive : directive option;
  clause : clause option;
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

let parse_directive st ~name ~name_span ~start_span =
  let open Syntax in
  let whole close = { start_pos = start_span.start_pos; end_pos = close.span.end_pos } in
  match name with
  | "module" ->
      ignore (expect_kind st Left_paren "`(` after `module`");
      let name_tok = peek st in
      let module_name =
        match name_tok.kind with
        | Ident value when is_lower_name value -> value
        | _ -> raise (failure st name_tok.span "expected a lower_snake_case module name")
      in
      ignore (advance st);
      ignore (expect_kind st Comma "`,` between the module name and its export list");
      let exports, _export_span = parse_export_list st in
      let close = expect_kind st Right_paren "`)` closing the module directive" in
      D_module { name = module_name; name_span = name_tok.span; exports; span = whole close }
  | "use_module" ->
      ignore (expect_kind st Left_paren "`(` after `use_module`");
      let module_tok = peek st in
      let module_name =
        match module_tok.kind with
        | Ident value when is_lower_name value -> value
        | _ ->
            raise
              (failure st module_tok.span
                 "expected a lower_snake_case module name after use_module")
      in
      ignore (advance st);
      let close = expect_kind st Right_paren "`)` closing the use_module directive" in
      D_use_module { module_name; span = whole close }
  | "plutus" ->
      ignore (expect_kind st Left_paren "`(` after `plutus`");
      let version_tok = peek st in
      let version =
        match version_tok.kind with
        | Ident value -> value
        | _ ->
            raise
              (failure st version_tok.span "expected the Plutus ledger language version (v3)")
      in
      ignore (advance st);
      let close = expect_kind st Right_paren "`)` closing the plutus directive" in
      D_plutus { version; span = whole close }
  | "export_validator" ->
      ignore (expect_kind st Left_paren "`(` after `export_validator`");
      let entry = parse_indicator st in
      let close = expect_kind st Right_paren "`)` closing the export_validator directive" in
      D_export_validator { entry; span = whole close }
  | "traversal_bound" ->
      ignore (expect_kind st Left_paren "`(` after `traversal_bound`");
      let relation = parse_indicator st in
      ignore (expect_kind st Comma "`,` between the relation and its bound");
      let bound = parse_term st in
      let close = expect_kind st Right_paren "`)` closing the traversal_bound directive" in
      D_traversal_bound { relation; bound; span = whole close }
  | "predicate" ->
      ignore (expect_kind st Left_paren "`(` after `predicate`");
      let relation = parse_indicator st in
      let close = expect_kind st Right_paren "`)` closing the predicate directive" in
      D_predicate { relation; span = whole close }
  | "argument" ->
      ignore (expect_kind st Left_paren "`(` after `argument`");
      let relation = parse_indicator st in
      ignore (expect_kind st Comma "`,` between the relation and its argument index");
      let index_tok = peek st in
      let index =
        match index_tok.kind with
        | Integer_token text -> (
            try Z.to_int (Z.of_string text)
            with _ ->
              raise
                (failure st index_tok.span (Printf.sprintf "invalid argument index `%s`" text)))
        | _ ->
            raise
              (failure st index_tok.span
                 "expected the 1-based argument index in the argument directive")
      in
      ignore (advance st);
      ignore (expect_kind st Comma "`,` between the argument index and its type");
      let typ_tok = peek st in
      let typ =
        match typ_tok.kind with
        | Ident "integer" -> LInteger
        | Ident "string" -> LString
        | Ident value when is_lower_name value -> LNamed value
        | _ ->
            raise
              (failure st typ_tok.span
                 "expected a lower_snake_case type name in the argument directive")
      in
      ignore (advance st);
      ignore (expect_kind st Comma "`,` between the type and its mode");
      let mode_tok = peek st in
      let mode =
        match mode_tok.kind with
        | Ident "in" -> LIn
        | Ident "out" -> LOut
        | _ -> raise (failure st mode_tok.span "invalid mode: expected `in` or `out`")
      in
      ignore (advance st);
      let close = expect_kind st Right_paren "`)` closing the argument directive" in
      D_argument { relation; index; typ; mode; span = whole close }
  | "determinism" ->
      ignore (expect_kind st Left_paren "`(` after `determinism`");
      let relation = parse_indicator st in
      ignore (expect_kind st Comma "`,` between the relation and its determinism");
      let det_tok = peek st in
      let det =
        match det_tok.kind with
        | Ident "det" -> LDet
        | Ident "semidet" -> LSemidet
        | Ident "multi" -> LMulti
        | Ident "nondet" -> LNondet
        | _ ->
            raise
              (failure st det_tok.span
                 "invalid determinism: expected `det`, `semidet`, `multi`, or `nondet`")
      in
      ignore (advance st);
      let close = expect_kind st Right_paren "`)` closing the determinism directive" in
      D_determinism { relation; det; span = whole close }
  | other ->
      (* A7 / CLG-02: the locked skeleton knows no `:- import/1`,
         `:- include/1`, `:- uses/1`, `:- purpose/1`, or any other
         directive. *)
      raise
        (failure st name_span
           (Printf.sprintf
              "unknown directive `:- %s`: the locked module skeleton knows module/2, use_module/1, plutus/1, export_validator/1, traversal_bound/2, predicate/1, argument/4, and determinism/2"
              other))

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
   over, or defined by user clauses (CLG-11; the M-L reserved-name law). *)
let reserved_builtin_name name =
  match name with "count" | "sum" | "mul" | "div" | "mod" -> true | _ -> false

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
  | Ident "not" ->
      ignore (advance st);
      refuse_here
        "negation (`not/1`) is not part of the locked module surface; a leg that cannot be stated fails closed as a clause head no admissible context matches (CLG-15, CLG-17)"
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
      match left.node with
      | Variable _ | Integer_literal _ ->
          let operator_tok = peek st in
          if not (is_comparison_operator operator_tok.kind) then
            raise
              (failure st operator_tok.span
                 (Printf.sprintf "expected a comparison operator (`>=`, `>`, or `<=`), found %s"
                    (token_description operator_tok)));
          ignore (advance st);
          let right = parse_term st in
          (match right.node with
           | Variable _ | Integer_literal _ ->
               G_compare { left; operator = operator_tok.span; right }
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

let parse_item st =
  let open Syntax in
  if at st Neck then (
    let neck = advance st in
    let name_tok = peek st in
    let name =
      match name_tok.kind with
      | Ident value -> value
      | _ -> raise (failure st name_tok.span "expected a directive name after `:-`")
    in
    ignore (advance st);
    let directive =
      parse_directive st ~name ~name_span:name_tok.span ~start_span:neck.span
    in
    let dot = expect_kind st Dot "`.` closing the directive" in
    { directive = Some directive;
      clause = None;
      span = { start_pos = neck.span.start_pos; end_pos = dot.span.end_pos };
    })
  else
    let head = parse_atom_head st in
    let whole close = { start_pos = head.span.start_pos; end_pos = close.span.end_pos } in
    if at st Dot then
      let dot = advance st in
      { directive = None; clause = Some { head; body = []; span = whole dot }; span = whole dot }
    else if at st Neck then (
      ignore (advance st);
      if at st Dot then raise (failure st (peek st).span "expected a goal after `:-`");
      let body = parse_goals st in
      let dot = expect_kind st Dot "`.` closing the clause" in
      { directive = None; clause = Some { head; body; span = whole dot }; span = whole dot })
    else raise (failure st (peek st).span "expected `.` for a fact or `:-` for a rule")

type module_program = { items : item list }

let parse_program st =
  let rec items acc =
    if at st Eof then List.rev acc else items (parse_item st :: acc)
  in
  items []

let parse ~filename source =
  match Syntax.lex_tokens ~filename source with
  | Error error ->
      Error
        { code = "CLOG-LC2-E-PARSE"; span = error.span; message = error.message; kind = `Parse }
  | Ok tokens -> (
      let st = { toks = Array.of_list tokens; idx = 0; filename } in
      match parse_program st with
      | items -> Ok { items }
      | exception Locked_parse_failure (span, message) ->
          Error { code = "CLOG-LC2-E-PARSE"; span; message; kind = `Parse })

(* {1 Skeleton gate} *)

(** True only when the first statement of the file is the locked
    `:- module(` directive — a spelling no pre-lock program could lex, so
    the gate is per-form additive by construction. *)
let has_module_skeleton (source : string) : bool =
  let starts_module_directive trimmed =
    let n = String.length trimmed in
    if n < 10 || trimmed.[0] <> ':' || trimmed.[1] <> '-' then false
    else
      let after_neck = String.trim (String.sub trimmed 2 (n - 2)) in
      String.length after_neck >= 8
      && String.starts_with ~prefix:"module" after_neck
      &&
      let after_name = String.trim (String.sub after_neck 6 (String.length after_neck - 6)) in
      String.length after_name > 0
      && after_name.[0] = '('
      &&
      (* `module` must be the complete directive name: `modules(...)` or
         `module_foo(...)` is not the locked skeleton (their next character
         after the name is not `(`). *)
      (match String.length after_neck with
       | length when length >= 7 -> after_neck.[6] = '(' || after_neck.[6] = ' ' || after_neck.[6] = '\t'
       | _ -> false)
  in
  let rec first_content = function
    | [] -> false
    | line :: rest ->
        let trimmed = String.trim line in
        if trimmed = "" || trimmed.[0] = '%' then first_content rest
        else starts_module_directive trimmed
  in
  first_content (String.split_on_char '\n' source)

(* {1 Imported schema (cardano_plutus_v3)} *)

(* EP-F1 M1: the imported relations and schema constructors are no longer
   hard-coded here. They are declared in the standard library
   (`src/cardalog/lib/*.clog`, embedded) and in sibling datum modules, read
   through [Locked_schema.env]. The checker holds no schema of its own. *)

type signature = { sargs : (ltyp * lmode) list; sdet : ldet }

let named name = LNamed name

let ltyp_of_flattened = function
  | `Integer -> LInteger
  | `String -> LString
  | `Named name -> LNamed name

let ltyp_of_styp styp = ltyp_of_flattened (Locked_schema.flatten_type styp)

let lmode_of_schema = function
  | Locked_schema.LIn -> LIn
  | Locked_schema.LOut -> LOut

let ldet_of_schema = function
  | Locked_schema.LDet -> LDet
  | Locked_schema.LSemidet -> LSemidet
  | Locked_schema.LMulti -> LMulti
  | Locked_schema.LNondet -> LNondet

let signature_of_schema (signature : Locked_schema.relation_sig) : signature =
  { sargs =
      List.map
        (fun (typ, mode) -> (ltyp_of_styp typ, lmode_of_schema mode))
        signature.Locked_schema.rargs;
    sdet = ldet_of_schema signature.Locked_schema.rdet;
  }

let hex_literal_problem type_name value =
  match type_name with
  | "payment_key_hash" | "currency_symbol" | "script_hash" ->
      if String.length value = 56 && is_hex_string value then None
      else
        Some
          (Printf.sprintf
             "quoted %s literal must be exactly 56 hexadecimal characters (28 bytes)"
             type_name)
  | "token_name" ->
      if String.length value <= 64 && String.length value mod 2 = 0 && is_hex_string value
      then None
      else
        Some "quoted token_name literal must be 0-64 even-length hexadecimal characters"
  | _ -> None

(* {1 Checker state} *)

type declared_relation = {
  d_pred_span : Syntax.span;
  d_args : (ltyp * lmode * Syntax.span) option array;
  mutable d_det : (ldet * Syntax.span) option;
}

type field_origin =
  | Datum_field of (string * int)
  | Relation_param of (string * int)

type var_env = {
  var_types : (string, ltyp) Hashtbl.t;
  var_origins : (string, field_origin) Hashtbl.t;
  mutable bound : StringSet.t;
}

type schema_state = {
  datum_fields : (string * int, ltyp * Syntax.span) Hashtbl.t;
  relation_params : (string * int, ltyp * Syntax.span) Hashtbl.t;
}

type summary = {
  module_name : string;
  exports : string list;
  imports : string list;
  entry : string;
  traversal_bounds : (string * string) list;
  declared_relations : string list;
  aggregates : (string * string * int * int) list;
  clauses : int;
  entry_clauses : int;
  source_fingerprint : string;
}

type check_state = {
  filename : string;
  mutable module_name : string option;
  mutable exports : indicator list;
  mutable imports : string list;
  mutable import_spans : (string * Syntax.span) list;
  mutable plutus_seen : bool;
  mutable entry : indicator option;
  bounds : (string * int, Syntax.term Syntax.located * Syntax.span) Hashtbl.t;
  mutable declarations : declared_relation IndicatorMap.t;
  mutable predicate_order : (indicator * Syntax.span) list;
  defined : (string * int, clause list) Hashtbl.t;
  schema : schema_state;
  mutable schema_env : Locked_schema.env;
}

(* EP-F1 M1: schema lookups read the resolved imports. The checker holds
   no hard-coded relation or constructor list. *)
let imported_signature (st : check_state) name =
  match Locked_schema.find_relation st.schema_env name with
  | None -> None
  | Some signature -> Some (signature_of_schema signature)

(* A declared schema constructor (any arity), or the `pkh/1` typed
   constant (LD-D4): head/fact patterns, never callable or declarable. *)
let is_schema_constructor (st : check_state) name =
  String.equal name "pkh"
  || Locked_schema.constructors_named st.schema_env name <> []

let pin_variable (st : check_state) (env : var_env) name typ span :
    (unit, locked_error) result =
  match Hashtbl.find_opt env.var_types name with
  | Some previous when ltyp_equal previous typ -> Ok ()
  | Some previous ->
      Error
        (err "CLOG-E3010" span
           (Printf.sprintf "variable `%s` was previously used as %s and is used as %s here"
              name (string_of_ltyp previous) (string_of_ltyp typ)))
  | None ->
      Hashtbl.replace env.var_types name typ;
      (match Hashtbl.find_opt env.var_origins name with
       | None -> Ok ()
       | Some (Datum_field (constructor, position)) -> (
           let key = (constructor, position) in
           match Hashtbl.find_opt st.schema.datum_fields key with
           | Some (pinned, pinned_span) when not (ltyp_equal pinned typ) ->
               Error
                 (err "CLOG-E3010" span
                    (Printf.sprintf
                       "datum field %d of constructor `%s` was pinned to type %s at %s and is used as %s here"
                       (position + 1) constructor (string_of_ltyp pinned)
                       (Syntax.string_of_span pinned_span)
                       (string_of_ltyp typ)))
           | Some _ -> Ok ()
           | None ->
               Hashtbl.replace st.schema.datum_fields key (typ, span);
               Ok ())
       | Some (Relation_param (relation, position)) -> (
           let key = (relation, position) in
           match Hashtbl.find_opt st.schema.relation_params key with
           | Some (pinned, pinned_span) when not (ltyp_equal pinned typ) ->
               Error
                 (err "CLOG-E3010" span
                    (Printf.sprintf
                       "relation `%s` argument %d was pinned to type %s at %s and is used as %s here"
                       relation (position + 1) (string_of_ltyp pinned)
                       (Syntax.string_of_span pinned_span)
                       (string_of_ltyp typ)))
           | Some _ -> Ok ()
           | None ->
               Hashtbl.replace st.schema.relation_params key (typ, span);
               Ok ()))

let pin_datum_field (st : check_state) key typ span : (unit, locked_error) result =
  match Hashtbl.find_opt st.schema.datum_fields key with
  | Some (pinned, pinned_span) when not (ltyp_equal pinned typ) ->
      let constructor, position = key in
      Error
        (err "CLOG-E3010" span
           (Printf.sprintf
              "datum field %d of constructor `%s` was pinned to type %s at %s and is used as %s here"
              (position + 1) constructor (string_of_ltyp pinned)
              (Syntax.string_of_span pinned_span)
              (string_of_ltyp typ)))
  | Some _ -> Ok ()
  | None ->
      Hashtbl.replace st.schema.datum_fields key (typ, span);
      Ok ()

let pkh_literal_type (argument : Syntax.term Syntax.located) : (ltyp, locked_error) result =
  let open Syntax in
  match argument.node with
  | Atom value ->
      if String.length value = 56 && is_hex_string value then Ok (named "payment_key_hash")
      else
        Error
          (err "CLOG-E3011" argument.span
             "pkh/1 constant must carry exactly 56 hexadecimal characters (28 bytes, LD-D4)")
  | _ ->
      Error
        (err "CLOG-E3011" argument.span
           "pkh/1 takes a single quoted 56-hex payment-key literal (CLG-10)")

(* {2 Head walks} *)

(* A datum-constructor application inside a `just(...)` position: variable
   fields bind at the head and pin their types by use across the file (the
   datum module is an imported name, not yet a resolvable schema product —
   CLG-15); `pkh('…')` constants pin their field to payment_key_hash. *)
let rec walk_datum_term (st : check_state) (env : var_env)
    (constructor : string) (position : int) (term : Syntax.term Syntax.located) :
    (unit, locked_error) result =
  let open Syntax in
  match term.node with
  | Variable "_" -> Ok ()
  | Variable field_name ->
      let key = (constructor, position) in
      if not (Hashtbl.mem env.var_origins field_name) then (
        Hashtbl.replace env.var_origins field_name (Datum_field key);
        env.bound <- StringSet.add field_name env.bound;
        match Hashtbl.find_opt st.schema.datum_fields key with
        | Some (pinned, _) -> ignore (Hashtbl.replace env.var_types field_name pinned)
        | None -> ());
      Ok ()
  | Integer_literal _ | String_literal _ | Atom _ -> Ok ()
  | Compound { name; arguments = [ inner ]; _ } when name.node = "pkh" ->
      let* typ = pkh_literal_type inner in
      pin_datum_field st (constructor, position) typ term.span
  | Compound { name; arguments; _ } ->
      if not (is_lower_name name.node) then
        Error
          (err "CLOG-E3007" name.span
             (Printf.sprintf "invalid datum constructor name `%s`" name.node))
      else
        List.fold_left
          (fun result (index, argument) ->
            let* () = result in
            walk_datum_term st env name.node index argument)
          (Ok ())
          (List.mapi (fun index argument -> (index, argument)) arguments)

(* EP-F1 M1 — the schema-driven head walks.
   |
   |  The exported validator's head pattern is checked against the declared
   |  constructors of the resolved imports: `script_context/3`, the declared
   |  purpose shapes, `just/1`/`nothing/0`, and the datum constructors of
   |  resolved datum modules. Arities, indices, and field types come from
   |  the declarations; the shape names (`script_context`, `just`,
   |  `nothing`, `maybe`, `pkh`) and the purpose-field position are the
   |  locked V3 surface itself, which the checker owns.
   |
   |  A validator states its purpose by what it unifies the script info
   |  with: `_` (or a variable) for the whole context is [Purpose_none];
   |  a variable or `_` for the script info is [Purpose_any]; a declared
   |  purpose shape is [Purpose_named]. The walk returns the purpose the
   |  clause's body is checked under.
   |
   |  A (constructor, arity) the resolved modules do not declare keeps the
   |  pre-library inference walk ([walk_datum_term]), so an unresolvable
   |  datum module changes nothing at `check`. *)

(* Field types of [decl] at use site [expected]. A declaration whose head
   names the expected type instantiates its parameters; a parameter-free
   declaration under another head (a datum constructor under the opaque
   `datum`) is used as-is; anything else falls back to inference. *)
let datum_field_types (decl : Locked_schema.constructor_decl)
    (expected : Locked_schema.styp) : Locked_schema.styp list option =
  match Locked_schema.instantiate_fields decl expected with
  | Some fields -> Some fields
  | None ->
      if decl.Locked_schema.type_args = [] then Some decl.Locked_schema.field_types
      else None

let rec walk_datum_pattern (st : check_state) (env : var_env)
    (origin : string * int) (expected : Locked_schema.styp)
    (term : Syntax.term Syntax.located) : (unit, locked_error) result =
  let open Syntax in
  let inference_fallback name arguments =
    List.fold_left
      (fun result (index, argument) ->
        let* () = result in
        walk_datum_term st env name index argument)
      (Ok ())
      (List.mapi (fun index argument -> (index, argument)) arguments)
  in
  match term.node with
  | Variable name ->
      if String.equal name "_" then Ok ()
      else (
        env.bound <- StringSet.add name env.bound;
        pin_variable st env name (ltyp_of_styp expected) term.span)
  | Integer_literal _ -> (
      match expected with
      | Locked_schema.SInteger -> Ok ()
      | _ ->
          Error
            (err "CLOG-E3010" term.span
               (Printf.sprintf "integer literal in a datum field of type %s"
                  (Locked_schema.string_of_styp expected))))
  | String_literal value -> (
      let flat =
        match Locked_schema.flatten_type expected with
        | `Integer -> "integer"
        | `String -> "string"
        | `Named name -> name
      in
      match hex_literal_problem flat value with
      | Some problem -> Error (err "CLOG-E3011" term.span problem)
      | None -> Ok ())
  | Atom _ -> Ok ()
  | Compound { name; arguments = [ _inner ]; _ } when String.equal name.node "pkh" ->
      (* The `pkh/1` typed constant keeps its pre-library reading
         everywhere: a validated literal pinning its field by use. *)
      walk_datum_term st env (fst origin) (snd origin) term
  | Compound { name; arguments; _ } -> (
      let found = List.length arguments in
      match Locked_schema.find_constructor st.schema_env name.node found with
      | None -> inference_fallback name.node arguments
      | Some decl -> (
          match datum_field_types decl expected with
          | None -> inference_fallback name.node arguments
          | Some fields ->
              List.fold_left
                (fun result (index, (argument, field)) ->
                  let* () = result in
                  walk_datum_pattern st env (decl.Locked_schema.ctor_name, index)
                    field argument)
                (Ok ())
                (List.mapi
                   (fun index pair -> (index, pair))
                   (List.combine arguments fields))))

let walk_entry_context (st : check_state) (env : var_env)
    (argument : Syntax.term Syntax.located) :
    (Locked_schema.purpose, locked_error) result =
  let open Syntax in
  let bind_position name typ span =
    if String.equal name "_" then Ok ()
    else (
      env.bound <- StringSet.add name env.bound;
      pin_variable st env name typ span)
  in
  let arity_message (decl : Locked_schema.constructor_decl) found =
    let arity = List.length decl.Locked_schema.field_types in
    Printf.sprintf "schema constructor `%s` carries exactly %d field%s (%s %d/%d), found %d"
      decl.Locked_schema.ctor_name arity
      (if arity = 1 then "" else "s")
      decl.Locked_schema.type_head decl.Locked_schema.index arity found
  in
  (* A field of a declared shape whose type is opaque here (scalars,
     integers, undeclared names): a variable position, bound at the
     declared type. *)
  let opaque_field_walk shape_name field_no expected field =
    match field.node with
    | Variable name -> bind_position name (ltyp_of_styp expected) field.span
    | _ ->
        Error
          (err "CLOG-E3007" field.span
             (Printf.sprintf "%s field %d (%s) is a variable position" shape_name
                field_no
                (Locked_schema.string_of_styp expected)))
  in
  (* The datum-option walk for a `maybe(...)` field of a purpose shape. *)
  let datum_option_walk shape_name field_no element datum_option =
    match datum_option.node with
    | Variable "_" -> Ok ()
    | Variable value ->
        bind_position value
          (ltyp_of_styp (Locked_schema.SApp ("maybe", [ element ])))
          datum_option.span
    | Atom "nothing" -> (
        match Locked_schema.find_constructor st.schema_env "nothing" 0 with
        | Some decl when String.equal decl.Locked_schema.type_head "maybe" -> Ok ()
        | _ ->
            Error
              (err "CLOG-E3007" datum_option.span
                 "`nothing` is not a declared `maybe` shape in the imported schema modules"))
    | Atom other ->
        Error
          (err "CLOG-E3007" datum_option.span
             (Printf.sprintf
                "`%s` is not a locked datum-option constructor: the datum option is `just(datum)`, `nothing`, or an ignored variable (CLG-04)"
                other))
    | Compound { name; arguments = [ datum ]; _ } when String.equal name.node "just" -> (
        match Locked_schema.find_constructor st.schema_env "just" 1 with
        | Some decl when String.equal decl.Locked_schema.type_head "maybe" -> (
            match
              Locked_schema.instantiate_fields decl
                (Locked_schema.SApp ("maybe", [ element ]))
            with
            | Some [ instantiated ] ->
                walk_datum_pattern st env ("__just__", 0) instantiated datum
            | _ -> walk_datum_term st env "__just__" 0 datum)
        | _ ->
            Error
              (err "CLOG-E3007" datum_option.span
                 "`just/1` is not a declared `maybe` shape in the imported schema modules"))
    | Compound { name; _ } ->
        Error
          (err "CLOG-E3007" datum_option.span
             (Printf.sprintf
                "`%s` is not a locked datum-option constructor: the datum option is `just(datum)`, `nothing`, or an ignored variable (CLG-04)"
                name.node))
    | _ ->
        Error
          (err "CLOG-E3007" datum_option.span
             (Printf.sprintf
                "%s field %d is a datum option: `just(datum)`, `nothing`, or an ignored variable (CLG-04)"
                shape_name field_no))
  in
  let purpose_walk script_info_ty purpose =
    match purpose.node with
    | Variable "_" -> Ok Locked_schema.Purpose_any
    | Variable value ->
        let* () = bind_position value (ltyp_of_styp script_info_ty) purpose.span in
        Ok Locked_schema.Purpose_any
    | Atom other ->
        Error
          (err "CLOG-E3007" purpose.span
             (Printf.sprintf
                "bare atom `%s` is not a declared purpose shape: the purpose is one of the declared `script_info` shapes or an ignored variable"
                other))
    | Compound { name; arguments; _ } -> (
        let found = List.length arguments in
        match Locked_schema.find_constructor st.schema_env name.node found with
        | Some decl -> (
            let head_matches =
              match Locked_schema.head_name script_info_ty with
              | Some head -> String.equal decl.Locked_schema.type_head head
              | None -> false
            in
            if not head_matches then
              Error
                (err "CLOG-E3007" purpose.span
                   (Printf.sprintf
                      "schema constructor `%s` is not a purpose shape of type %s"
                      name.node
                      (Locked_schema.string_of_styp script_info_ty)))
            else
              let fields =
                match Locked_schema.instantiate_fields decl script_info_ty with
                | Some fields -> fields
                | None -> decl.Locked_schema.field_types
              in
              let* () =
                List.fold_left
                  (fun result (index, (field, expected)) ->
                    let* () = result in
                    match Locked_schema.maybe_element expected with
                    | Some element ->
                        datum_option_walk decl.Locked_schema.ctor_name (index + 1)
                          element field
                    | None ->
                        opaque_field_walk decl.Locked_schema.ctor_name (index + 1)
                          expected field)
                  (Ok ())
                  (List.mapi
                     (fun index pair -> (index, pair))
                     (List.combine arguments fields))
              in
              Ok (Locked_schema.Purpose_named decl.Locked_schema.ctor_name))
        | None -> (
            match Locked_schema.constructors_named st.schema_env name.node with
            | decl :: _ ->
                Error (err "CLOG-E3007" purpose.span (arity_message decl found))
            | [] ->
                Error
                  (err "CLOG-E3007" purpose.span
                     (Printf.sprintf
                        "script purpose constructor `%s` is not declared: the purpose is one of the declared `script_info` shapes or an ignored variable"
                        name.node))))
    | _ ->
        Error
          (err "CLOG-E3007" purpose.span
             "script_context field 3 is the script purpose: a declared `script_info` shape or an ignored variable")
  in
  match argument.node with
  | Variable name ->
      (* `main(_).` — the validator ignores its context. A named variable
         binds the whole context so helpers can carry it; either way the
         clause runs for no purpose and its body may not call a context
         relation. *)
      let* () =
        if String.equal name "_" then Ok ()
        else (
          env.bound <- StringSet.add name env.bound;
          pin_variable st env name (named "script_context") argument.span)
      in
      Ok Locked_schema.Purpose_none
  | Compound { name; arguments; _ } when String.equal name.node "script_context" -> (
      let found = List.length arguments in
      match Locked_schema.find_constructor st.schema_env "script_context" found with
      | None -> (
          match Locked_schema.constructors_named st.schema_env "script_context" with
          | decl :: _ ->
              Error (err "CLOG-E3007" argument.span (arity_message decl found))
          | [] ->
              Error
                (err "CLOG-E3007" argument.span
                   "`script_context` is not a declared schema constructor in the imported modules"))
      | Some decl -> (
          let fields =
            match
              Locked_schema.instantiate_fields decl
                (Locked_schema.SNamed decl.Locked_schema.type_head)
            with
            | Some fields -> fields
            | None -> decl.Locked_schema.field_types
          in
          match (arguments, fields) with
          | [ tx_info; redeemer; purpose ], [ tx_ty; redeemer_ty; script_info_ty ] ->
              let* () = opaque_field_walk "script_context" 1 tx_ty tx_info in
              let* () = opaque_field_walk "script_context" 2 redeemer_ty redeemer in
              purpose_walk script_info_ty purpose
          | _ ->
              (* find_constructor matched the arity, so both lists have
                 [found] elements; unreachable. *)
              assert false))
  | _ ->
      Error
        (err "CLOG-E3007" argument.span
           "the exported validator's head argument must be a `script_context(...)` application or `_` (CLG-04)")

(* {2 Goal walk} *)

(* EP-F1 M1: the entry clause states its purpose by its head shape; an
   imported (context) relation whose purpose requirement the clause's
   purpose does not allow is a located refusal. Helper bodies carry no
   purpose ([None]): they are checked purpose-agnostic. *)
let check_purpose_allows (purpose : Locked_schema.purpose option)
    (atom : Syntax.atom Syntax.located) : (unit, locked_error) result =
  let open Syntax in
  let name = atom.node.predicate.node in
  let arity = List.length atom.node.arguments in
  match purpose with
  | None -> Ok ()
  | Some current ->
      let requirement = Locked_schema.purpose_requirement_of_relation name in
      if Locked_schema.purpose_allows current requirement then Ok ()
      else
        let purpose_name = function
          | Locked_schema.Purpose_none -> "no purpose (the head ignores its context)"
          | Locked_schema.Purpose_any -> "any purpose (the head leaves its purpose open)"
          | Locked_schema.Purpose_named shape -> Printf.sprintf "the `%s` purpose" shape
        in
        let requirement_name = function
          | Locked_schema.Req_any -> "any purpose"
          | Locked_schema.Req_named -> "a narrowed purpose"
          | Locked_schema.Req_specific shape -> Printf.sprintf "the `%s` purpose" shape
        in
        Error
          (err "CLOG-E3101" atom.span
             (Printf.sprintf
                "relation `%s/%d` requires %s, but this clause runs for %s"
                name arity (requirement_name requirement)
                (purpose_name current)))

let check_call (st : check_state) (env : var_env) (atom : Syntax.atom Syntax.located)
    (purpose : Locked_schema.purpose option)
    (calls : (string * int * Syntax.span) list ref) : (unit, locked_error) result =
  let open Syntax in
  let name = atom.node.predicate.node in
  let arity = List.length atom.node.arguments in
  if is_schema_constructor st name then
    Error
      (err "CLOG-E3015" atom.span
         (Printf.sprintf
            "schema constructor `%s` is not callable in a rule body (CLG-04: deep patterns live in the clause head)"
            name))
  else if
    imported_signature st name = None
    && not (IndicatorMap.mem (name, arity) st.declarations)
    && not (Hashtbl.mem st.defined (name, arity))
  then
    Error
      (err "CLOG-E3008" atom.span
         (Printf.sprintf
            "unknown relation `%s/%d`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, and not defined by a clause in this module"
            name arity))
  else (
    calls := (name, arity, atom.span) :: !calls;
    let* () =
      match imported_signature st name with
      | None -> Ok ()
      | Some _ -> check_purpose_allows purpose atom
    in
    let check_arguments declared =
      List.fold_left
        (fun result (index, (argument, expected)) ->
          let* () = result in
          let typ, mode =
            match expected with
            | Some (typ, mode) -> (typ, mode)
            | None -> (LNamed "__free__", LOut)
          in
          match argument.node with
          | Variable "_" -> (
              match mode with
              | LIn ->
                  Error
                    (err "CLOG-E3009" argument.span
                       (Printf.sprintf
                          "anonymous `_` is not a ground In argument at position %d of `%s`"
                          (index + 1) name))
              | LOut -> Ok ())
          | Variable var -> (
              let is_bound = StringSet.mem var env.bound in
              match mode with
              | LIn when not is_bound ->
                  Error
                    (err "CLOG-E3009" argument.span
                       (Printf.sprintf
                          "In argument %d of `%s` is not bound before this goal (variable `%s`)"
                          (index + 1) name var))
              | _ ->
                  let* () =
                    if expected = None then Ok ()
                    else pin_variable st env var typ argument.span
                  in
                  if mode = LOut then env.bound <- StringSet.add var env.bound;
                  Ok ())
          | Integer_literal _ -> (
              match expected with
              | None -> Ok ()
              | Some (LInteger, _mode) -> Ok ()
              | Some (typ, _mode) ->
                  Error
                    (err "CLOG-E3010" argument.span
                       (Printf.sprintf
                          "integer literal at %s position %d of `%s` expects %s"
                          (string_of_lmode mode) (index + 1) name (string_of_ltyp typ))))
          | String_literal value -> (
              match expected with
              | None -> Ok ()
              | Some (typ, _mode) -> (
                  match hex_literal_problem (string_of_ltyp typ) value with
                  | Some problem -> Error (err "CLOG-E3011" argument.span problem)
                  | None -> Ok ()))
          | Atom _ -> Ok ()
          | Compound { name = constructor_name; arguments = [ inner ]; _ }
            when constructor_name.node = "pkh" -> (
              match expected with
              | Some (typ, _mode) when not (ltyp_equal typ (named "payment_key_hash")) ->
                  Error
                    (err "CLOG-E3010" argument.span
                       (Printf.sprintf
                          "pkh/1 constant at %s position %d of `%s` expects payment_key_hash"
                          (string_of_lmode mode) (index + 1) name))
              | _ -> let* _ = pkh_literal_type inner in Ok ())
          | Compound _ ->
              Error
                (err "CLOG-E3015" argument.span
                   (Printf.sprintf
                      "compound terms are not accepted as arguments at %s position %d of `%s` on the locked surface"
                      (string_of_lmode mode) (index + 1) name)))
        (Ok ())
        (List.mapi
           (fun index (argument, expected) -> (index, (argument, expected)))
           (List.combine atom.node.arguments declared))
    in
    match imported_signature st name with
    | Some { sargs; _ } ->
        if List.length sargs <> arity then
          Error
            (err "CLOG-E3017" atom.span
               (Printf.sprintf "imported relation `%s` expects arity %d, found %d" name
                  (List.length sargs) arity))
        else check_arguments (List.map (fun argument -> Some argument) sargs)
    | None -> (
        match IndicatorMap.find_opt (name, arity) st.declarations with
        | Some declaration ->
            let declared =
              Array.to_list declaration.d_args
              |> List.map (fun argument ->
                     match argument with
                     | Some (typ, mode, _span) -> Some (typ, mode)
                     | None -> None)
            in
            if List.length declared <> arity then
              Error
                (err "CLOG-E3017" atom.span
                   (Printf.sprintf "relation `%s` expects arity %d, found %d" name
                      (List.length declared) arity))
            else check_arguments declared
        | None ->
            (* Defined-but-undeclared: parameters type by use across the
               file (classic Prolog reading; CLG-12 declarations are
               optional for helpers on the check route). *)
            check_arguments (List.map (fun _ -> None) atom.node.arguments)))

(* {2 Aggregate goals (L2a — CLG-11 bounded aggregates on the check route)} *)

(* The declared column schema of the counted relation, when one exists
   (imported signature or LD-D3 declaration); an undeclared relation's
   columns type by use instead. *)
let inner_column_schema (st : check_state) (atom : Syntax.atom Syntax.located) :
    (ltyp * lmode) option list =
  let open Syntax in
  let name = atom.node.predicate.node in
  let arity = List.length atom.node.arguments in
  match imported_signature st name with
  | Some signature -> List.map (fun (typ, mode) -> Some (typ, mode)) signature.sargs
  | None -> (
      match IndicatorMap.find_opt (name, arity) st.declarations with
      | Some declaration ->
          Array.to_list declaration.d_args
          |> List.map (fun argument ->
                 match argument with
                 | Some (typ, mode, _span) -> Some (typ, mode)
                 | None -> None)
      | None -> [])

let check_sum_value (st : check_state) (env : var_env) (inner : Syntax.atom Syntax.located)
    (value : Syntax.term Syntax.located) : (unit, locked_error) result =
  let open Syntax in
  let value_error message = err "CLOG-E3020" value.span message in
  let value_name =
    match value.node with
    | Variable "_" ->
        Error
          (value_error
             "the value selector of `sum` must be a named variable, not `_` (it is bound by the counted relation per row)")
    | Variable name -> Ok name
    | _ -> Error (value_error "the value selector of `sum` must be a variable (CLG-11)")
  in
  let* value_name = value_name in
  let* () =
    if StringSet.mem value_name env.bound then
      Error
        (value_error
           (Printf.sprintf
              "sum value `%s` is already bound before the `sum` goal (the value is an Out position of the counted relation, fresh per row; CLG-11/LD-D3)"
              value_name))
    else Ok ()
  in
  let occurrences =
    List.filteri
      (fun _index argument ->
        match argument.node with Variable name -> String.equal name value_name | _ -> false)
      inner.node.arguments
  in
  let* () =
    match occurrences with
    | [] ->
        Error
          (value_error
             (Printf.sprintf
                "sum value `%s` does not occur in the counted relation `%s` (it is bound by the counted relation per row; CLG-11)"
                value_name inner.node.predicate.node))
    | [ _ ] -> Ok ()
    | _ ->
        Error
          (value_error
             (Printf.sprintf
                "sum value `%s` occurs more than once in the counted relation `%s` (exactly one integer Out column feeds the sum; CLG-11)"
                value_name inner.node.predicate.node))
  in
  let index =
    List.find_map
      (fun (index, argument) ->
        match argument.node with
        | Variable name when String.equal name value_name -> Some index
        | _ -> None)
      (List.mapi (fun index argument -> (index, argument)) inner.node.arguments)
    |> Option.get
  in
  let* () =
    match List.nth_opt (inner_column_schema st inner) index with
    | Some (Some (typ, mode)) -> (
        match mode with
        | LOut ->
            if ltyp_equal typ LInteger then Ok ()
            else
              Error
                (value_error
                   (Printf.sprintf
                      "sum value `%s` sits at column %d of `%s`, which is %s, not integer (the sum aggregates integers; CLG-11)"
                      value_name (index + 1) inner.node.predicate.node
                      (string_of_ltyp typ)))
        | LIn ->
            Error
              (value_error
                 (Printf.sprintf
                    "sum value `%s` sits at the In column %d of `%s` (the value is bound by the counted relation: it needs an integer Out column; CLG-11/LD-D3)"
                    value_name (index + 1) inner.node.predicate.node)))
    | _ -> Ok ()
    (* Undeclared relation: the column's type pins by use inside the counted
       goal; the integer law is enforced below, after that walk. *)
  in
  Ok ()

(* The counted goal is an ordinary call in a child scope: outer bindings flow
   in as filters, the goal's own Out bindings stay aggregate-local (only the
   aggregate's result binds outward), and the counted relation may not be
   defined by another aggregate rule (CLG-11: aggregates run over finite
   helper relations). [head_out_vars] carries the clause's own declared Out
   head variables: the canonical CLG-11 producer shape
   `threshold_met(Count) :- count(present(_), Count), 2 <= Count.` lets the
   aggregate produce the head's Out value, while any other bound variable is
   a reused (mis-moded) result. *)
let check_aggregate (st : check_state) (env : var_env) (head_out_vars : StringSet.t)
    (aggregate : aggregate_goal)
    (purpose : Locked_schema.purpose option)
    (calls : (string * int * Syntax.span) list ref) : (unit, locked_error) result =
  let open Syntax in
  let kind_name = match aggregate.aggregate_kind with ACount -> "count" | ASum -> "sum" in
  let result_error message = err "CLOG-E3019" aggregate.result.span message in
  let* result_name =
    match aggregate.result.node with
    | Variable "_" ->
        Error
          (result_error
             (Printf.sprintf
                "the result of `%s` must be a named variable, not `_` (the aggregate binds exactly one result; CLG-11)"
                kind_name))
    | Variable name ->
        if StringSet.mem name env.bound && not (StringSet.mem name head_out_vars) then
          Error
            (result_error
               (Printf.sprintf
                  "aggregate result `%s` is already bound before the `%s` goal (the result is an Out position: exactly one fresh result per goal; CLG-11/LD-D3)"
                  name kind_name))
        else
          let* () =
            match (aggregate.aggregate_kind, aggregate.value) with
            | ASum, Some value -> (
                match value.node with
                | Variable value_name when String.equal value_name name ->
                    Error
                      (result_error
                         (Printf.sprintf
                            "the total of `sum` must be a variable distinct from its value selector `%s`"
                            value_name))
                | _ -> Ok ())
            | _ -> Ok ()
          in
          Ok name
    | _ -> Error (result_error (Printf.sprintf "the result of `%s` must be a variable (CLG-11)" kind_name))
  in
  let* () =
    match (aggregate.aggregate_kind, aggregate.value) with
    | ASum, Some value -> check_sum_value st env aggregate.inner value
    | ASum, None | ACount, _ -> Ok ()
  in
  let child_env = { env with bound = env.bound } in
  let* () = check_call st child_env aggregate.inner purpose calls in
  let* () =
    match aggregate.value with
    | Some value -> (
        match value.node with
        | Variable value_name -> (
            (* Undeclared counted relations type their columns by use during
               the call walk above; the sum value must carry integer there. *)
            match Hashtbl.find_opt child_env.var_types value_name with
            | Some typ when ltyp_equal typ LInteger -> Ok ()
            | Some typ ->
                Error
                  (err "CLOG-E3020" value.span
                     (Printf.sprintf
                        "sum value `%s` was pinned to %s by the counted relation; the sum aggregates integers (CLG-11)"
                        value_name (string_of_ltyp typ)))
            | None ->
                ignore (pin_variable st child_env value_name LInteger value.span);
                Ok ())
        | _ -> Ok ())
    | None -> Ok ()
  in
  let inner_name = aggregate.inner.node.predicate.node in
  let inner_arity = List.length aggregate.inner.node.arguments in
  let* () =
    match Hashtbl.find_opt st.defined (inner_name, inner_arity) with
    | Some clauses
      when List.exists
             (fun (clause : locked_clause) ->
                List.exists
                  (function G_aggregate _ -> true | _ -> false)
                  clause.body)
             clauses ->
        Error
          (err "CLOG-E3021" aggregate.inner.span
             (Printf.sprintf
                "aggregate over `%s/%d` is not a bounded helper enumeration: the relation is itself defined by an aggregate rule (CLG-11)"
                inner_name inner_arity))
    | _ -> Ok ()
  in
  let* () = pin_variable st env result_name LInteger aggregate.result.span in
  env.bound <- StringSet.add result_name env.bound;
  Ok ()

let check_comparison (env : var_env) ({ left; operator; right } : comparison_goal) :
    (unit, locked_error) result =
  let open Syntax in
  ignore operator;
  let operand term =
    match term.node with
    | Integer_literal _ -> Ok ()
    | Variable "_" ->
        Error
          (err "CLOG-E3009" term.span
             "anonymous `_` cannot be a comparison operand (CLG-07: both sides are ground)")
    | Variable name -> (
        if not (StringSet.mem name env.bound) then
          Error
            (err "CLOG-E3009" term.span
               (Printf.sprintf
                  "comparison operand `%s` is not bound before this goal (CLG-07: compare only after grounding)"
                  name))
        else
          match Hashtbl.find_opt env.var_types name with
          | Some typ when ltyp_equal typ LInteger -> Ok ()
          | Some typ ->
              Error
                (err "CLOG-E3010" term.span
                   (Printf.sprintf
                      "comparison operand `%s` was pinned to %s; comparisons are integer (CLG-07)"
                      name (string_of_ltyp typ)))
          | None ->
              (* Bound by position with no type yet (an undeclared
                 relation's parameter): comparisons pin it integer. *)
              Hashtbl.replace env.var_types name LInteger;
              Ok ())
    | _ ->
        Error
          (err "CLOG-E3015" term.span
             "comparison operands are variables or integers on the locked surface")
  in
  let* () = operand left in
  operand right

(* {2 Clause walks} *)

let check_clause_body (st : check_state) (env : var_env) (head_out_vars : StringSet.t)
    (clause : clause)
    (purpose : Locked_schema.purpose option)
    (calls : (string * int * Syntax.span) list ref)
    (aggregates : aggregate_goal list ref) : (unit, locked_error) result =
  List.fold_left
    (fun result goal ->
      let* () = result in
      match goal with
      | G_call atom -> check_call st env atom purpose calls
      | G_compare comparison -> check_comparison env comparison
      | G_aggregate aggregate ->
          aggregates := aggregate :: !aggregates;
          check_aggregate st env head_out_vars aggregate purpose calls)
    (Ok ())
    clause.body

let check_non_entry_clause (st : check_state) (clause : clause)
    (calls : (string * int * Syntax.span) list ref)
    (aggregates : aggregate_goal list ref) : (unit, locked_error) result =
  let open Syntax in
  let name = clause.head.node.predicate.node in
  let arity = List.length clause.head.node.arguments in
  let env =
    { var_types = Hashtbl.create 8;
      var_origins = Hashtbl.create 8;
      bound = StringSet.empty;
    }
  in
  let declared =
    match IndicatorMap.find_opt (name, arity) st.declarations with
    | Some declaration -> (
        if arity <> Array.length declaration.d_args then
          Error
            (err "CLOG-E3017" clause.head.span
               (Printf.sprintf "relation `%s` is declared with arity %d, found %d" name
                  (Array.length declaration.d_args) arity))
        else Ok (Some declaration))
    | None -> Ok None
  in
  let* declared = declared in
  (match declared with
   | Some declaration ->
       List.iteri
         (fun position (argument : Syntax.term Syntax.located) ->
           match (argument.node, declaration.d_args.(position)) with
           | Variable var, Some (typ, _mode, _span) when var <> "_" ->
               (* Declared head variables are caller-supplied: bound, with
                  the declared type. *)
               env.bound <- StringSet.add var env.bound;
               ignore (Hashtbl.replace env.var_types var typ)
           | _ -> ())
         clause.head.node.arguments
   | None ->
       List.iteri
         (fun position (argument : Syntax.term Syntax.located) ->
           match argument.node with
           | Variable var when var <> "_" ->
               let key = (name, position) in
               if not (Hashtbl.mem env.var_origins var) then (
                 Hashtbl.replace env.var_origins var (Relation_param key);
                 env.bound <- StringSet.add var env.bound;
                 match Hashtbl.find_opt st.schema.relation_params key with
                 | Some (pinned, _span) ->
                     ignore (Hashtbl.replace env.var_types var pinned)
                 | None -> ())
           | _ -> ())
         clause.head.node.arguments);
  (* The clause's declared Out head variables: an aggregate may produce
     exactly these (the CLG-11 producer shape, e.g. `tally(N) :- count(...)`). *)
  let head_out_vars =
    match declared with
    | Some declaration ->
        List.fold_left
          (fun acc (argument, position) ->
            match (argument.node, declaration.d_args.(position)) with
            | Variable var, Some (_typ, LOut, _span) when var <> "_" ->
                StringSet.add var acc
            | _ -> acc)
          StringSet.empty
          (List.mapi (fun position argument -> (argument, position)) clause.head.node.arguments)
    | None -> StringSet.empty
  in
  let* () =
    if clause.body = [] then
      (* A fact: every position is a ground literal or `pkh('…')` constant
         (CLG-10). Type validation against the declaration/pinned schema
         happens once every clause has run (see [check_facts]). *)
      List.fold_left
        (fun result argument ->
          let* () = result in
          match argument.node with
          | Variable "_" ->
              Error
                (err "CLOG-E3011" argument.span
                   "facts are ground: an anonymous `_` cannot appear in a fact")
          | Variable _ ->
              Error (err "CLOG-E3011" argument.span "facts are ground: found a variable")
          | Integer_literal _ | String_literal _ | Atom _ -> Ok ()
          | Compound { name = constructor; arguments = [ _inner ]; _ }
            when constructor.node = "pkh" -> Ok ()
          | Compound _ ->
              Error
                (err "CLOG-E3011" argument.span
                   "facts are ground literals or `pkh('…')` constants; other compound terms are not fact arguments on the locked surface (CLG-10)"))
        (Ok ())
        clause.head.node.arguments
    else check_clause_body st env head_out_vars clause None calls aggregates
  in
  Ok ()

(* Fact type validation, run after every clause has walked (so pinned
   parameter types are final). *)
let check_facts (st : check_state) : (unit, locked_error) result =
  let open Syntax in
  Hashtbl.fold
    (fun (key : IndicatorMap.key) (clauses : locked_clause list) result ->
      let* () = result in
      let name, _arity = key in
      let declaration = IndicatorMap.find_opt key st.declarations in
      List.fold_left
        (fun result (clause : locked_clause) ->
          let* () = result in
          if clause.body <> [] then Ok ()
          else
            List.fold_left
              (fun result (index, argument) ->
                let* () = result in
                let expected =
                  match declaration with
                  | Some declaration -> (
                      match declaration.d_args.(index) with
                      | Some (typ, _mode, _span) -> Some typ
                      | None -> None)
                  | None -> (
                      match Hashtbl.find_opt st.schema.relation_params (name, index) with
                      | Some (typ, _span) -> Some typ
                      | None -> None)
                in
                match (argument.node, expected) with
                | (Integer_literal _, Some LInteger) -> Ok ()
                | (Integer_literal _, Some typ) ->
                    Error
                      (err "CLOG-E3010" argument.span
                         (Printf.sprintf "fact integer for `%s` position %d expects %s"
                            name (index + 1) (string_of_ltyp typ)))
                | (String_literal value, Some typ) -> (
                    match hex_literal_problem (string_of_ltyp typ) value with
                    | Some problem -> Error (err "CLOG-E3011" argument.span problem)
                    | None -> Ok ())
                | (Atom _, Some _) -> Ok ()
                | (Atom value, None) ->
                    if not (is_lower_name value) then
                      Error
                        (err "CLOG-E3001" argument.span
                           (Printf.sprintf "invalid atom name `%s` in a fact" value))
                    else Ok ()
                | ( Compound { name = constructor; arguments = [ inner ]; _ },
                    _ )
                  when constructor.node = "pkh" -> (
                    match inner.node with
                    | Atom value -> (
                        match hex_literal_problem "payment_key_hash" value with
                        | Some problem -> Error (err "CLOG-E3011" inner.span problem)
                        | None -> Ok ())
                    | _ ->
                        Error
                          (err "CLOG-E3011" inner.span
                             "pkh/1 takes a single quoted 56-hex payment-key literal (CLG-10)"))
                | (Compound _, Some typ) ->
                    Error
                      (err "CLOG-E3010" argument.span
                         (Printf.sprintf "fact for `%s` position %d expects %s" name
                            (index + 1) (string_of_ltyp typ)))
                (* Facts carrying variables never reach this fold: the
                   per-clause ground check in [check_non_entry_clause]
                   already rejected them. *)
                | (Variable _, _) -> Ok ()
                | (_, None) -> Ok ())
              (Ok ())
              (List.mapi (fun index argument -> (index, argument)) clause.head.node.arguments))
        (Ok ())
        clauses)
    st.defined (Ok ())

(* {2 Directives} *)

let check_directives (st : check_state) (program : module_program) :
    (unit, locked_error) result =
  let ( let* ) = Result.bind in
  let* () =
    match program.items with
    | { directive = Some (D_module _); _ } :: _ -> Ok ()
    | { span; _ } :: _ ->
        Error
          (err "CLOG-E3000" span
             "the locked module skeleton must open with the `:- module(name, [exports]).` directive (CLG-02)")
    | [] -> Ok ()
  in
  let check_item (item : item) =
    match item.directive with
    | Some (D_module { name; name_span; exports; span }) -> (
        if st.module_name <> None then
          Error
            (err "CLOG-E3000" span
               "duplicate `:- module/2` directive: a locked module file declares exactly one module (CLG-02)")
        else if not (is_lower_name name) then
          Error
            (err "CLOG-E3001" name_span
               (Printf.sprintf "invalid module name `%s`: expected lower_snake_case" name))
        else
          let rec distinct = function
            | [] -> Ok ()
            | export :: rest ->
                if
                  List.exists
                    (fun other -> other.iname = export.iname && other.iarity = export.iarity)
                    rest
                then
                  Error
                    (err "CLOG-E3001" export.ispan
                       (Printf.sprintf "duplicate export `%s` in the module export list"
                          (indicator_string export)))
                else distinct rest
          in
          let* () = distinct exports in
          st.module_name <- Some name;
          st.exports <- exports;
          Ok ())
    | Some (D_use_module { module_name; span }) -> (
        if List.mem module_name st.imports then
          Error
            (err "CLOG-E3002" span (Printf.sprintf "duplicate `:- use_module(%s).`" module_name))
        else (
          st.imports <- st.imports @ [ module_name ];
          st.import_spans <- st.import_spans @ [ (module_name, span) ];
          Ok ()))
    | Some (D_plutus { version; span }) ->
        if st.plutus_seen then Error (err "CLOG-E3003" span "duplicate `:- plutus/1` directive")
        else if not (String.equal version "v3") then
          Error
            (err "CLOG-E3003" span
               (Printf.sprintf
                  "unsupported Plutus version `%s`: the locked surface targets `:- plutus(v3).`"
                  version))
        else (
          st.plutus_seen <- true;
          Ok ())
    | Some (D_export_validator { entry; span }) -> (
        match st.entry with
        | Some previous ->
            Error
              (err "CLOG-E3004" span
                 (Printf.sprintf
                    "duplicate `:- export_validator/1`: the locked surface exports exactly one entry (already `%s`)"
                    (indicator_string previous)))
        | None ->
            if entry.iarity <> 1 then
              Error
                (err "CLOG-E3004" entry.ispan
                   (Printf.sprintf
                      "the exported validator takes exactly one ground V3 context argument, found arity %d (CLG-03)"
                      entry.iarity))
            else (
              st.entry <- Some entry;
              Ok ()))
    | Some (D_traversal_bound { relation; bound; span }) -> (
        let key = (relation.iname, relation.iarity) in
        if Hashtbl.mem st.bounds key then
          Error
            (err "CLOG-E3005" span
               (Printf.sprintf
                  "duplicate traversal bound for `%s` (LD-D2: duplicate bounds are located errors)"
                  (indicator_string relation)))
        else (
          Hashtbl.replace st.bounds key (bound, span);
          Ok ()))
    | Some (D_predicate { relation; span }) ->
        (* EP-F1 M1: the reserved/imported-name refusals need the resolved
           imports, so they run after the schema loads
           ([check_deferred_predicate_names]); registration stays in order
           so later directives attach during this pass. *)
        if
          IndicatorMap.mem (relation.iname, relation.iarity) st.declarations
          || Hashtbl.mem st.defined (relation.iname, relation.iarity)
        then
          Error
            (err "CLOG-E3006" span
               (Printf.sprintf "duplicate `:- predicate(%s).` declaration"
                  (indicator_string relation)))
        else (
          st.declarations <-
            IndicatorMap.add (relation.iname, relation.iarity)
              { d_pred_span = span; d_args = Array.make relation.iarity None; d_det = None }
              st.declarations;
          st.predicate_order <- st.predicate_order @ [ (relation, span) ];
          Ok ())
    | Some (D_argument { relation; index; typ; mode; span }) -> (
        match IndicatorMap.find_opt (relation.iname, relation.iarity) st.declarations with
        | None ->
            Error
              (err "CLOG-E3006" relation.ispan
                 (Printf.sprintf
                    "argument directive for undeclared relation `%s`: declare it with `:- predicate(%s/%d).` first"
                    relation.iname relation.iname relation.iarity))
        | Some declaration ->
            if index < 1 || index > Array.length declaration.d_args then
              Error
                (err "CLOG-E3006" span
                   (Printf.sprintf "argument index %d out of range for `%s` (arity %d)" index
                      (indicator_string relation)
                      (Array.length declaration.d_args)))
            else (
              match declaration.d_args.(index - 1) with
              | Some _ ->
                  Error
                    (err "CLOG-E3006" span
                       (Printf.sprintf "duplicate argument declaration at position %d for `%s`"
                          index (indicator_string relation)))
              | None ->
                  declaration.d_args.(index - 1) <- Some (typ, mode, span);
                  Ok ()))
    | Some (D_determinism { relation; det; span }) -> (
        match IndicatorMap.find_opt (relation.iname, relation.iarity) st.declarations with
        | None ->
            Error
              (err "CLOG-E3006" relation.ispan
                 (Printf.sprintf
                    "determinism directive for undeclared relation `%s`: declare it with `:- predicate(%s/%d).` first"
                    relation.iname relation.iname relation.iarity))
        | Some declaration -> (
            match declaration.d_det with
            | Some _ ->
                Error
                  (err "CLOG-E3006" span
                     (Printf.sprintf "duplicate determinism declaration for `%s`"
                        (indicator_string relation)))
            | None ->
                declaration.d_det <- Some (det, span);
                Ok ()))
    | None -> (
        match item.clause with
        | Some clause ->
            let head_name = clause.head.node.predicate.node in
            let* () =
              if reserved_builtin_name head_name then
                Error
                  (err "CLOG-E3006" clause.head.node.predicate.span
                     (Printf.sprintf
                        "predicate `%s` is reserved (the aggregate and arithmetic builtins are not user-definable on the locked surface; CLG-11/CLG-15)"
                        head_name))
              else Ok ()
            in
            let key =
              (head_name, List.length clause.head.node.arguments)
            in
            let existing =
              match Hashtbl.find_opt st.defined key with Some clauses -> clauses | None -> []
            in
            Hashtbl.replace st.defined key (existing @ [ clause ]);
            Ok ()
        | None -> Ok ())
  in
  let* () =
    List.fold_left
      (fun result item ->
        match result with
        | Ok () -> check_item item
        | Error _ as error -> error)
      (Ok ())
      program.items
  in
  let first_span = (List.hd program.items).span in
  let* () =
    if st.plutus_seen then Ok ()
    else
      Error
        (err "CLOG-E3003" first_span
           "the locked module skeleton requires exactly one `:- plutus(v3).` directive (CLG-02)")
  in
  let* () =
    if List.mem "cardano_plutus_v3" st.imports then Ok ()
    else
      Error
        (err "CLOG-E3002" first_span
           "the schema module `cardano_plutus_v3` must be imported (`:- use_module(cardano_plutus_v3).`, CLG-02)")
  in
  let* () =
    match st.entry with
    | Some entry ->
        if
          List.exists
            (fun export -> export.iname = entry.iname && export.iarity = entry.iarity)
            st.exports
        then Ok ()
        else
          Error
            (err "CLOG-E3004" entry.ispan
               (Printf.sprintf "exported validator `%s` is not in the export list of module `%s`"
                  (indicator_string entry) (Option.get st.module_name)))
    | None ->
        Error
          (err "CLOG-E3004" first_span
             "the locked module skeleton requires exactly one `:- export_validator(name/1).` directive (CLG-03)")
  in
  IndicatorMap.fold
    (fun _key declaration result ->
      let* () = result in
      if Array.exists (fun argument -> argument = None) declaration.d_args then
        Error
          (err "CLOG-E3006" declaration.d_pred_span
             "incomplete declaration: every position needs one `:- argument/4` directive")
      else
        match declaration.d_det with
        | None ->
            Error
              (err "CLOG-E3006" declaration.d_pred_span
                 "incomplete declaration: the relation has no `:- determinism/2` directive")
        | Some _ -> Ok ())
    st.declarations (Ok ())

(* {2 Whole-program checks} *)

(* EP-F1 M1: the deferred half of `:- predicate/1` checking. Reserved and
   imported names are refused in source order, once the schema has loaded. *)
let check_deferred_predicate_names (st : check_state) : (unit, locked_error) result =
  List.fold_left
    (fun result (relation, _span) ->
      match result with
      | Error _ as error -> error
      | Ok () ->
          if reserved_builtin_name relation.iname || is_schema_constructor st relation.iname
          then
            Error
              (err "CLOG-E3006" relation.ispan
                 (Printf.sprintf
                    "predicate `%s` is reserved and cannot be declared (aggregate/arithmetic builtins and schema constructors are not user-declarable)"
                    relation.iname))
          else if imported_signature st relation.iname <> None then
            Error
              (err "CLOG-E3006" relation.ispan
                 (Printf.sprintf
                    "predicate `%s` is an imported `cardano_plutus_v3` relation and cannot be re-declared locally (CLG-06)"
                    relation.iname))
          else Ok ())
    (Ok ())
    st.predicate_order

let check_traversal_bounds (st : check_state) : (unit, locked_error) result =
  let used = Hashtbl.create 16 in
  Hashtbl.iter
    (fun _key (clauses : locked_clause list) ->
      List.iter
        (fun clause ->
          List.iter
            (fun goal ->
              match goal with
              | G_call atom -> Hashtbl.replace used atom.node.predicate.node true
              | G_compare _ -> ()
              (* L2a: a counted goal walks its relation — the bound is used. *)
              | G_aggregate aggregate ->
                  Hashtbl.replace used aggregate.inner.node.predicate.node true)
            clause.body)
        clauses)
    st.defined;
  let bound_problem key ((bound, span) : Syntax.term Syntax.located * Syntax.span) =
    let name, declared_arity = key in
    let known =
      imported_signature st name <> None
      || IndicatorMap.mem key st.declarations
      || Hashtbl.mem st.defined key
    in
    if not known then
      Some
        (err "CLOG-E3005" span
           (Printf.sprintf
              "traversal bound names unknown relation `%s/%d` (LD-D2: unknown bounds are located errors)"
              name declared_arity))
    else
      let arity =
        match IndicatorMap.find_opt key st.declarations with
        | Some declaration -> Array.length declaration.d_args
        | None -> declared_arity
      in
      match bound.node with
      | Syntax.Compound { name = bound_name; arguments = [ index ]; _ }
        when bound_name.node = "signatories_of" -> (
          match index.node with
          | Syntax.Integer_literal value -> (
              try
                let position = Z.to_int value in
                if position >= 1 && position <= arity then
                  if Hashtbl.mem used name then None
                  else
                    Some
                      (err "CLOG-E3005" span
                         (Printf.sprintf
                            "unused traversal bound: `%s` is never called in this module (LD-D2)"
                            name))
                else
                  Some
                    (err "CLOG-E3005" span
                       (Printf.sprintf
                          "traversal bound position out of range for `%s/%d` (LD-D2)"
                          name arity))
              with _ ->
                Some
                  (err "CLOG-E3005" span
                     (Printf.sprintf
                        "traversal bound position out of range for `%s/%d` (LD-D2)"
                        name arity)))
          | _ ->
              Some
                (err "CLOG-E3005" span
                   "traversal bound `signatories_of(k)` takes an integer argument position"))
      | Syntax.Compound _ ->
          Some
            (err "CLOG-E3005" span
               "unsupported traversal bound shape: the locked surface knows `signatories_of(k)` (CLG-13)")
      | _ ->
          Some
            (err "CLOG-E3005" span
               "traversal bound must be a compound term such as `signatories_of(1)` (CLG-13)")
  in
  Hashtbl.fold
    (fun (key : string * int)
         ((bound, span) : Syntax.term Syntax.located * Syntax.span)
         result ->
      let* () = result in
      match bound_problem key (bound, span) with
      | Some error -> Error error
      | None -> Ok ())
    st.bounds (Ok ())

(* Unrestricted recursion is outside the locked surface (CLG-15): the
   user-relation call graph must be acyclic. The diagnostic lands on the
   call site that closes the cycle. *)
let check_no_recursion (st : check_state) : (unit, locked_error) result =
  let edges : (string * int, ((string * int) * Syntax.span) list) Hashtbl.t =
    Hashtbl.create 16
  in
  Hashtbl.iter
    (fun key (clauses : clause list) ->
      let callees =
        List.concat_map
          (fun clause ->
            List.filter_map
              (fun goal ->
                match goal with
                | G_call atom ->
                    let cname = atom.node.predicate.node in
                    let carity = List.length atom.node.arguments in
                    if
                      imported_signature st cname = None
                      && Hashtbl.mem st.defined (cname, carity)
                    then Some ((cname, carity), atom.span)
                    else None
                | G_compare _ -> None
                (* L2a: a counted goal is a call edge in the dependency
                   graph — an aggregate over a (transitively) recursive
                   relation stays outside the locked surface. *)
                | G_aggregate aggregate ->
                    let cname = aggregate.inner.node.predicate.node in
                    let carity = List.length aggregate.inner.node.arguments in
                    if
                      imported_signature st cname = None
                      && Hashtbl.mem st.defined (cname, carity)
                    then Some ((cname, carity), aggregate.inner.span)
                    else None)
              clause.body)
          clauses
      in
      Hashtbl.replace edges key callees)
    st.defined;
  let state : (string * int, int) Hashtbl.t = Hashtbl.create 16 in
  (* 1 = on the current path (gray), 2 = finished (black). *)
  let rec visit key =
    match Hashtbl.find_opt state key with
    | Some 2 -> Ok ()
    | Some 1 ->
        Error
          (err "CLOG-E3016" (Syntax.point_span st.filename 1 1)
             (Printf.sprintf
                "recursive relation `%s/%d`: unrestricted recursion is outside the locked surface (CLG-15); entry and helper relations must be acyclic"
                (fst key) (snd key)))
    | _ ->
        Hashtbl.replace state key 1;
        let result =
          List.fold_left
            (fun result (edge : (string * int) * Syntax.span) ->
              let (callee, arity), span = edge in
              let* () = result in
              match visit (callee, arity) with
              | Ok () -> Ok ()
              | Error error ->
                  if error.code = "CLOG-E3016" && error.span.start_pos.line = 1 then
                    Error
                      { error with
                        span;
                        message =
                          Printf.sprintf
                            "recursive relation `%s/%d`: unrestricted recursion is outside the locked surface (CLG-15); entry and helper relations must be acyclic"
                            callee arity;
                      }
                  else Error error)
            (Ok ())
            (match Hashtbl.find_opt edges key with
             | Some edge_list -> edge_list
             | None -> [])
        in
        (match result with
         | Ok () -> Hashtbl.replace state key 2
         | Error _ -> ());
        result
  in
  Hashtbl.fold
    (fun key _clauses result ->
      let* () = result in
      visit key)
    st.defined (Ok ())

let check_exports_defined (st : check_state) : (unit, locked_error) result =
  (* A NON-entry export with no clause is a located error. The exported
     validator itself is exempt: an entry with zero clauses is the
     CLG-17(b) reject-all posture (the CU-010/CU-104/CU-113 precedents —
     "export_validator declares the entry and NO clause is given, so no
     admissible context matches"), which `check` accepts as well-formed. *)
  let entry = st.entry in
  List.fold_left
    (fun result export ->
      let* () = result in
      if Hashtbl.mem st.defined (export.iname, export.iarity) then Ok ()
      else
        match entry with
        | Some entry
          when entry.iname = export.iname && entry.iarity = export.iarity ->
            Ok ()
        | _ ->
            Error
              (err "CLOG-E3018" export.ispan
                 (Printf.sprintf "exported predicate `%s` has no clause in this module"
                    (indicator_string export))))
    (Ok ())
    st.exports

(* {2 Entry point} *)

let check_program ~filename (source : string) : (summary, locked_error) result =
  let ( let* ) = Result.bind in
  match parse ~filename source with
  | Error error -> Error error
  | Ok program -> (
      if program.items = [] then
        Error
          (err ~kind:`Parse "CLOG-LC2-E-PARSE" (Syntax.point_span filename 1 1)
             "empty module: the locked skeleton requires a `:- module/2` directive")
      else
        let st =
          { filename;
            module_name = None;
            exports = [];
            imports = [];
            import_spans = [];
            plutus_seen = false;
            entry = None;
            bounds = Hashtbl.create 4;
            declarations = IndicatorMap.empty;
            predicate_order = [];
            defined = Hashtbl.create 16;
            schema =
              { datum_fields = Hashtbl.create 8; relation_params = Hashtbl.create 8 };
            schema_env = Locked_schema.empty_env;
          }
        in
        let* () = check_directives st program in
        (* EP-F1 M1: resolve the imports against sibling files, then the
           embedded library. A name that resolves nowhere is skipped: the
           checker keeps its pre-library behaviour for it. *)
        let* schema_env =
          match Locked_schema.load_env ~importing_file:filename st.imports with
          | Ok env -> Ok env
          | Error error ->
              Error
                (err ~kind:`Checked error.Locked_schema.code
                   error.Locked_schema.span error.Locked_schema.message)
        in
        st.schema_env <- schema_env;
        let* () = check_deferred_predicate_names st in
        let entry = Option.get st.entry in
        let module_name = Option.get st.module_name in
        let all_calls : (string * int * Syntax.span) list ref = ref [] in
        let all_aggregates : aggregate_goal list ref = ref [] in
        let* () =
          Hashtbl.fold
            (fun key clauses result ->
              let* () = result in
              let name, _arity = key in
              if name = entry.iname then Ok ()
              else
                List.fold_left
                  (fun result clause ->
                    let* () = result in
                    check_non_entry_clause st clause all_calls all_aggregates)
                  (Ok ())
                  clauses)
            st.defined (Ok ())
        in
        let* () =
          (* Zero entry clauses is the CLG-17(b) reject-all posture: the
             exported entry never succeeds, which IS the fail-closed
             rejection path (LD-D1). *)
          match Hashtbl.find_opt st.defined (entry.iname, entry.iarity) with
          | None -> Ok ()
          | Some entry_clauses ->
              List.fold_left
                (fun result clause ->
                  let* () = result in
                  match clause.head.node.arguments with
                  | [ argument ] ->
                      let env =
                        { var_types = Hashtbl.create 8;
                          var_origins = Hashtbl.create 8;
                          bound = StringSet.empty;
                        }
                      in
                      let* purpose = walk_entry_context st env argument in
                      check_clause_body st env StringSet.empty clause (Some purpose)
                        all_calls all_aggregates
                  | _ ->
                      Error
                        (err "CLOG-E3017" clause.head.span
                           (Printf.sprintf "entry clause for `%s` must have exactly one argument"
                              entry.iname)))
                (Ok ())
                entry_clauses
        in
        let* () = check_exports_defined st in
        let* () = check_traversal_bounds st in
        let* () = check_no_recursion st in
        let* () = check_facts st in
        let entry_clauses =
          match Hashtbl.find_opt st.defined (entry.iname, entry.iarity) with
          | Some clauses -> List.length clauses
          | None -> 0
        in
        let clause_count =
          Hashtbl.fold (fun _key clauses acc -> acc + List.length clauses) st.defined 0
        in
        let declared =
          IndicatorMap.fold
            (fun key _declaration acc -> Printf.sprintf "%s/%d" (fst key) (snd key) :: acc)
            st.declarations []
          |> List.rev
        in
        let bounds =
          Hashtbl.fold
            (fun (name, arity) (bound, _span) acc ->
              (Printf.sprintf "%s/%d" name arity, Syntax.string_of_term bound) :: acc)
            st.bounds []
          |> List.rev
        in
        let aggregates =
          List.sort
            (fun (left : aggregate_goal) (right : aggregate_goal) ->
              compare
                (left.span.start_pos.line, left.span.start_pos.column)
                (right.span.start_pos.line, right.span.start_pos.column))
            !all_aggregates
          |> List.map (fun (aggregate : aggregate_goal) ->
                 let line = aggregate.span.start_pos.line in
                 let column = aggregate.span.start_pos.column in
                 let goal =
                   match aggregate.aggregate_kind with ACount -> "count" | ASum -> "sum"
                 in
                 ( goal,
                   Printf.sprintf "%s/%d"
                     aggregate.inner.node.predicate.node
                     (List.length aggregate.inner.node.arguments),
                   line,
                   column ))
        in
        Ok
          { module_name;
            exports = List.map indicator_string st.exports;
            imports = st.imports;
            entry = indicator_string entry;
            traversal_bounds = bounds;
            declared_relations = declared;
            aggregates;
            clauses = clause_count;
            entry_clauses;
            source_fingerprint = Digest.to_hex (Digest.string source);
          })

(* {1 Manifest} *)

let manifest_json ~input_file ~(source : string) (summary : summary) : string =
  Yojson.Safe.to_string
    (`Assoc
      [
        ("schema", `String "cardalog.locked.manifest.v1");
        ("route", `String "locked-surface");
        ("input_file", `String input_file);
        ("source_bytes", `Int (String.length source));
        ("source_fingerprint", `String summary.source_fingerprint);
        ("language_id", `String Smoke.language_id);
        ( "module",
          `Assoc
            [ ("name", `String summary.module_name);
              ("exports", `List (List.map (fun e -> `String e) summary.exports));
            ] );
        ("imports", `List (List.map (fun m -> `String m) summary.imports));
        ("plutus", `String "v3");
        ("entry", `String summary.entry);
        ( "traversal_bounds",
          `List
            (List.map
               (fun (relation, bound) ->
                 `Assoc [ ("relation", `String relation); ("bound", `String bound) ])
               summary.traversal_bounds) );
        ( "declared_relations",
          `List (List.map (fun r -> `String r) summary.declared_relations) );
        ( "aggregates",
          `List
            (List.map
               (fun (goal, relation, line, column) ->
                 `Assoc
                   [ ("goal", `String goal);
                     ("relation", `String relation);
                     ("line", `Int line);
                     ("column", `Int column);
                   ])
               summary.aggregates) );
        ("clauses", `Int summary.clauses);
        ("entry_clauses", `Int summary.entry_clauses);
        ( "lowering",
          `String
            "accepted-pending-route (A6): check accepts; compile does not lower locked modules yet"
        );
      ])
