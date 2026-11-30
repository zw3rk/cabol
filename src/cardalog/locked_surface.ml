(* Q-R route landing (gap-closure 2026-10-03, stage W3-QR; landed 2026-10-04)
   — the locked FC01 surface reader for the base `cardalog check` route.

   The locked surface is the byte-locked fixture's language stratum
   (`test/family/locked_fc01/family_vesting_claim.clog`, style guide
   `sections/cardalog.md` CLG-01..CLG-20): the module skeleton
   (`:- module/2`, `:- use_module/1`, `:- plutus(v3).`,
   `:- export_validator/1`, `:- traversal_bound/2`, `:- unchecked/1`), LD-D3 declaration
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

open Locked_core

(* Re-exported for the .mli; the definitions moved to [Locked_core]. *)
type error_kind = Locked_core.error_kind
type locked_error = Locked_core.locked_error

let format_error = Locked_core.format_error
let string_of_error = Locked_core.string_of_error
module IndicatorMap = Map.Make (struct
  type t = string * int

  let compare = compare
end)

type indicator = {
  iname : string;
  iarity : int;
  ispan : Syntax.span;
}



let ( let* ) = Result.bind

let indicator_string { iname; iarity; _ } = Printf.sprintf "%s/%d" iname iarity



(* {1 Token-level parser for the locked module surface} *)

(* EP-F1 M3: the clause grammar moved to [Locked_parse], shared with the
   library files. The cursor and the clause AST stay available here under
   their old names; [parse] still converts the failure into CLOG-LC2-E-PARSE. *)
type pstate = Locked_parse.pstate = {
  toks : Syntax.token array;
  mutable idx : int;
  filename : string;
}

let peek = Locked_parse.peek
let advance = Locked_parse.advance
let at = Locked_parse.at

exception Locked_parse_failure = Locked_parse.Locked_parse_failure

let failure = Locked_parse.failure
let expect_kind = Locked_parse.expect_kind
let parse_term = Locked_parse.parse_term
let reserved_builtin_name = Locked_parse.reserved_builtin_name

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
  (* G7 (lane 91): [:- primitive(name/arity, builtin).] wires a locally
     declared relation to a UPLC builtin, so user programs can name
     their own nominal casts and readers (e.g. bytes_identity) instead
     of waiting on the library. The relation needs complete
     predicate/argument/determinism declarations, no clauses, and an
     arity matching the builtin; unknown builtins are E3015, arity
     mismatches E3017. *)
  | D_primitive of { relation : indicator; builtin : string; span : Syntax.span }
  (* [:- unchecked(ledger_context).] (also fault_guards, purpose) turns
     that run-time check class off on the locked route. The directive
     may repeat; the first one is the warning location. --checked turns
     it back on. *)
  | D_unchecked of {
      klass : Cabol_common.Check_policy.klass;
      span : Syntax.span;
    }
  | D_param of { relation : indicator; span : Syntax.span }
  (** R4-P1 (CLG-28): [:- param(name/1).] declares a deployment fact — a
      unary relation whose single value is fixed AT DEPLOYMENT and supplied
      ONLY by the deployment sidecar at compile time (SUB-PARAM-1; never
      from source text). The declaration is clauseless BY LAW: deployment
      extends the relation with the applied value, so a source clause for a
      param relation would fabricate a value (the CLOG-19.3 DON'T class).
      This is the locked-surface spelling of the CU-111 deployment-extended
      clauseless relations and the CLG-10 constant-fact lineage. *)

type comparison_goal = Locked_parse.comparison_goal = {
  left : Syntax.term Syntax.located;
  operator : Syntax.span;
  op : [ `Ge | `Gt | `Le ];
  right : Syntax.term Syntax.located;
}

type aggregate_kind = Locked_parse.aggregate_kind =
  | ACount
  | ASum

type aggregate_goal = Locked_parse.aggregate_goal = {
  aggregate_kind : aggregate_kind;
  aggregate_name_span : Syntax.span;
  inner : Syntax.atom Syntax.located;
  value : Syntax.term Syntax.located option;
  result : Syntax.term Syntax.located;
  span : Syntax.span;
}

type not_goal = Locked_parse.not_goal = {
  inner : Syntax.atom Syntax.located;
  span : Syntax.span;
}

(* G6 (lane 91): the equality goal. *)
type equal_goal = Locked_parse.equal_goal = {
  left : Syntax.term Syntax.located;
  operator : Syntax.span;
  right : Syntax.term Syntax.located;
}

type goal = Locked_parse.goal =
  | G_call of Syntax.atom Syntax.located
  | G_compare of comparison_goal
  | G_equal of equal_goal
  | G_aggregate of aggregate_goal
  | G_not of not_goal

type clause = Locked_parse.clause = {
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

let known_check_classes = "ledger_context, fault_guards, purpose"

let klass_of_check_name = function
  | "ledger_context" -> Ok Cabol_common.Check_policy.Ledger_context
  | "fault_guards" -> Ok Cabol_common.Check_policy.Fault_guards
  | "purpose" -> Ok Cabol_common.Check_policy.Purpose
  | other ->
      Error
        (Printf.sprintf "unknown check class `%s`; the classes are %s" other
           known_check_classes)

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
  | "primitive" ->
      (* G7 (lane 91): wire a locally declared relation to a builtin. *)
      ignore (expect_kind st Left_paren "`(` after `primitive`");
      let relation = parse_indicator st in
      ignore (expect_kind st Comma "`,` between the relation and its builtin");
      let builtin_tok = peek st in
      let builtin =
        match builtin_tok.kind with
        | Ident value when is_lower_name value -> value
        | _ ->
            raise
              (failure st builtin_tok.span
                 "expected a lower_snake_case builtin name after the relation in `:- \
                  primitive(name/arity, builtin).`")
      in
      ignore (advance st);
      let close = expect_kind st Right_paren "`)` closing the primitive directive" in
      D_primitive { relation; builtin; span = whole close }
  | "param" ->
      (* R4-P1 (CLG-28): the declared deployment fact. One indicator;
         the arity must be exactly 1 — one parameter carries ONE Plutus
         Data value from the deployment sidecar (SUB-PARAM-1). *)
      ignore (expect_kind st Left_paren "`(` after `param`");
      let relation = parse_indicator st in
      let close = expect_kind st Right_paren "`)` closing the param directive" in
      if relation.iarity <> 1 then
        raise
          (failure st relation.ispan
             (Printf.sprintf
                "the deployment fact is unary (one parameter carries one Plutus \
                 Data value), found arity %d in `param(%s/%d)`"
                relation.iarity relation.iname relation.iarity))
      else D_param { relation; span = whole close }
  | "unchecked" ->
      ignore (expect_kind st Left_paren "`(` after `unchecked`");
      let name_tok = peek st in
      let klass =
        match name_tok.kind with
        | Ident value -> (
            match klass_of_check_name value with
            | Ok klass -> klass
            | Error message -> raise (failure st name_tok.span message))
        | _ ->
            raise
              (failure st name_tok.span
                 "expected a check class (ledger_context, fault_guards, purpose)")
      in
      ignore (advance st);
      let close = expect_kind st Right_paren "`)` closing the unchecked directive" in
      D_unchecked { klass; span = whole close }
  | other ->
      (* A7 / CLG-02: the locked skeleton knows no `:- import/1`,
         `:- include/1`, `:- uses/1`, `:- purpose/1`, or any other
         directive. *)
      raise
        (failure st name_span
           (Printf.sprintf
              "unknown directive `:- %s`: the locked module skeleton knows module/2, use_module/1, plutus/1, export_validator/1, traversal_bound/2, predicate/1, argument/4, determinism/2, primitive/2, param/1, and unchecked/1"
              other))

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
    let clause = Locked_parse.parse_clause st in
    { directive = None; clause = Some clause; span = clause.span }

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

(* Directives of a checked locked program, in source order. The span
   column is the 1-based column of `:-`; the shared directive stores
   it 0-based (D4, lane 36 R3). *)
let unchecked_directives ~filename (program : Locked_typed.program) =
  List.map
    (fun (klass, span) ->
      {
        Cabol_common.Check_policy.klass;
        file = filename;
        line = span.Syntax.start_pos.Syntax.line;
        column = span.Syntax.start_pos.Syntax.column - 1;
      })
    program.unchecked

(* A file that is not a locked module can still name a class. This scan
   does not parse the file as a locked module. A line that is not the
   directive is ignored. A broken `:- unchecked` is a located error. *)
let scan_unchecked ~filename source =
  let is_ws c = c = ' ' || c = '\t' in
  let rec skip_ws line i =
    if i < String.length line && is_ws line.[i] then skip_ws line (i + 1) else i
  in
  let fail line_no column message =
    err ~kind:`Parse "CLOG-LC2-E-PARSE"
      (Syntax.point_span filename line_no column)
      message
  in
  let on_line line_no line =
    let n = String.length line in
    let i = skip_ws line 0 in
    if i >= n || line.[i] = '%' then `Skip
    else if i + 1 >= n || line.[i] <> ':' || line.[i + 1] <> '-' then `Skip
    else
      let neck_column = i + 1 in
      let j = skip_ws line (i + 2) in
      let word = "unchecked" in
      let wlen = String.length word in
      if j + wlen > n || String.sub line j wlen <> word then `Skip
      else
        let after = j + wlen in
        let boundary = after >= n || is_ws line.[after] || line.[after] = '(' in
        if not boundary then `Skip
        else
          let k = skip_ws line after in
          if k >= n || line.[k] <> '(' then
            `Error (fail line_no (k + 1) "expected `(` after `unchecked`")
          else
            let name_start = skip_ws line (k + 1) in
            let rec name_end e =
              if
                e < n
                && ((line.[e] >= 'a' && line.[e] <= 'z') || line.[e] = '_')
              then name_end (e + 1)
              else e
            in
            let name_stop = name_end name_start in
            if name_stop = name_start then
              `Error
                (fail line_no (name_start + 1)
                   "expected a check class (ledger_context, fault_guards, purpose)")
            else
              let name = String.sub line name_start (name_stop - name_start) in
              match klass_of_check_name name with
              | Error message -> `Error (fail line_no (name_start + 1) message)
              | Ok klass ->
                  let close_at = skip_ws line name_stop in
                  if close_at >= n || line.[close_at] <> ')' then
                    `Error
                      (fail line_no (close_at + 1) "`)` closing the unchecked directive")
                  else
                    let dot_at = skip_ws line (close_at + 1) in
                    if dot_at >= n || line.[dot_at] <> '.' then
                      `Error (fail line_no (dot_at + 1) "`.` closing the directive")
                    else
                      `Directive
                        {
                          Cabol_common.Check_policy.klass;
                          file = filename;
                          line = line_no;
                          (* D4 (lane 36 R3): [neck_column] is the 1-based
                             `:-` column used for error spans; the shared
                             directive stores it 0-based. *)
                          column = neck_column - 1;
                        }
  in
  let rec loop acc line_no = function
    | [] -> Ok (List.rev acc)
    | line :: rest -> (
        match on_line line_no line with
        | `Skip -> loop acc (line_no + 1) rest
        | `Directive directive -> loop (directive :: acc) (line_no + 1) rest
        | `Error error -> Error error)
  in
  loop [] 1 (String.split_on_char '\n' source)

(* {1 Checker state} *)

type declared_relation = {
  d_pred_span : Syntax.span;
  d_args : (ltyp * lmode * Syntax.span) option array;
  mutable d_det : (ldet * Syntax.span) option;
}
type summary = {
  module_name : string;
  exports : string list;
  imports : string list;
  entry : string;
  traversal_bounds : (string * string) list;
  declared_relations : string list;
  (* R4-P1 (CLG-28): declared deployment facts (`:- param(name/1).`), in
     declaration order. Their values ride the deployment sidecar at compile
     time (SUB-PARAM-1); lowering stays accepted-pending-route (A6). *)
  declared_params : string list;
  aggregates : (string * string * int * int) list;
  clauses : int;
  entry_clauses : int;
  source_fingerprint : string;
  (* EP-F1 M4: the digest over the resolved library texts — the build
     fingerprint covers the library, not just the importing file. *)
  library_fingerprint : string;
}

(* R28 (ADDENDUM 12(8) txid rule + ADDENDUM 12(1) fixed-width ledger
   fields): the width analysis resolves, for every slot and every
   clause-local variable, the single fixed-width nominal it must satisfy
   (or none). The walks consult it to decode valid spellings eagerly at
   untyped positions (facts, helper args, `=`); the late judge refuses
   known-wrong values with one code. Clause identity is the head span's
   start position (unique per clause). *)
type width_decision = {
  slot_nominal : (string * int * int, string) Hashtbl.t;
  var_nominal : ((int * int) * string, string) Hashtbl.t;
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
  (* R4-P1 (CLG-28): declared deployment facts (:- param(name/1).), keyed
     like [defined]/[declarations]; value = the directive span. *)
  params : (string * int, Syntax.span) Hashtbl.t;
  (* R4-P1 (CLG-28, lane 91 r9): per-position value types for deployment
     facts, from `:- argument(name/1, 1, TYPE, MODE).` (which a param
     relation may carry without a `:- predicate` declaration). Positions
     with no declaration lower as opaque Data. *)
  param_args :
    (string * int, (Locked_core.ltyp * Locked_core.lmode * Syntax.span) option array)
      Hashtbl.t;
  (* R28: the pre-walk width decisions (None on the library checking
     state, which carries no literals to decode). *)
  mutable width_decision : width_decision option;
  (* G7 (lane 91): program-level `:- primitive` wirings, keyed like
     [defined]/[declarations]; value = the builtin name and the
     directive span (arities match the table in Locked_primitive). *)
  user_primitives : (string * int, string * Syntax.span) Hashtbl.t;
  (* EP-F1 M3: raw library clauses by relation, for the aggregate-boundary
     check. The library's own checking state carries the same table in
     [defined]. *)
  library_defined : (string * int, clause list) Hashtbl.t;
  schema : schema_state;
  mutable schema_env : Locked_schema.env;
}

(* EP-F1 M1: schema lookups read the resolved imports. The checker holds
   no hard-coded relation or constructor list. *)
let imported_signature (st : check_state) name =
  match Locked_schema.find_relation st.schema_env name with
  | None -> None
  | Some signature -> Some (Locked_schema.signature_of_schema signature)

(* A declared schema constructor (any arity), or the `pkh/1` typed
   constant (LD-D4): head/fact patterns, never callable or declarable. *)
let is_schema_constructor (st : check_state) name =
  String.equal name "pkh"
  || Locked_schema.constructors_named st.schema_env name <> []

(* {2 Goal walk} *)

(* R28: eager width decode at untyped positions (facts, helper and
   param args, `=`). The pre-pass decision names the slot's single
   nominal; a valid spelling decodes now — the same bytes every typed
   route renders — while anything else stays raw for the late judge
   (which refuses it). Payment-key nominals never decode here: r24
   refuses strings at key positions. *)
let eager_width_payload nominal value : string =
  match width_class_of_nominal nominal with
  | Some ((W_txid | W_hash28 | W_currency | W_hash32 | W_token) as cls)
    when width_spelling_ok cls value ->
      literal_payload nominal value
  | _ -> value

let eager_slot_payload (st : check_state) pred arity position value : string =
  match st.width_decision with
  | None -> value
  | Some decisions -> (
      match Hashtbl.find_opt decisions.slot_nominal (pred, arity, position) with
      | None -> value
      | Some nominal -> eager_width_payload nominal value)

(* R28: literal descriptions shared by the walks and the late judge.
   Long literals are shortened: the span already locates the full text. *)
let shorten value =
  if String.length value > 40 then String.sub value 0 40 ^ "..." else value

let hex_width_text value =
  if String.length value mod 2 = 0 && is_hex_string value then
    Printf.sprintf "%d hex characters (%d bytes)" (String.length value)
      (String.length value / 2)
  else Printf.sprintf "%d characters (not even hexadecimal)" (String.length value)

let eager_var_nominal (st : check_state) (clause_span : Syntax.span) var
    : string option =
  match st.width_decision with
  | None -> None
  | Some decisions ->
      let clause_id = (clause_span.start_pos.line, clause_span.start_pos.column) in
      Hashtbl.find_opt decisions.var_nominal (clause_id, var)

let eager_var_payload (st : check_state) (clause_span : Syntax.span) var value
    : string =
  match eager_var_nominal st clause_span var with
  | None -> value
  | Some nominal -> eager_width_payload nominal value

(* R31 (review r30 B2): the minting-policy positions. A minting policy
   is always 28 bytes: the ScriptInfo minting field and the six mint
   relations take no Ada empty spelling, even though the
   `currency_symbol` nominal they carry also serves value positions
   (where `""` is Ada). A bare table, not a new nominal, so the
   library clauses that move a policy through generic map lookups keep
   one type (no E3010 inside the stdlib). Used by the walk (typed
   call positions) and the width analysis (policy seeds). *)
let is_policy_position pred arity position =
  match (pred, arity, position) with
  | ("tx_mint", 3, 0)
  | ("tx_mint_asset", 3, 0)
  | ("mint_policy_id", 1, 0)
  | ("minting_policy", 2, 1)
  | ("mints_exactly_one", 2, 0)
  | ("policy_as_script_hash", 2, 0) ->
      true
  | _ -> false

let check_call (st : check_state) (env : var_env) (atom : Syntax.atom Syntax.located)
    (purpose : Locked_schema.purpose option)
    (calls : (string * int * Syntax.span) list ref) :
    (Locked_typed.goal, locked_error) result =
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
    && not (Hashtbl.mem st.params (name, arity))
  then
    Error
      (err "CLOG-E3008" atom.span
         (Printf.sprintf
            "unknown relation `%s/%d`: not an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`, not a declared deployment fact (`:- param/1`), and not defined by a clause in this module"
            name arity))
  else (
    calls := (name, arity, atom.span) :: !calls;
    let* () =
      match imported_signature st name with
      | None -> Ok ()
      | Some _ -> Locked_heads.check_purpose_allows purpose atom
    in
    let check_arguments declared =
      let* reversed =
        List.fold_left
          (fun result (index, (argument, expected)) ->
            let* collected = result in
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
                | LOut -> Ok (Locked_typed.A_var "_" :: collected))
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
                      else pin_variable st.schema env var typ argument.span
                    in
                    if mode = LOut then env.bound <- StringSet.add var env.bound;
                    Ok (Locked_typed.A_var var :: collected))
            | Integer_literal value -> (
                match expected with
                | None -> Ok (Locked_typed.A_int value :: collected)
                | Some (LInteger, _mode) -> Ok (Locked_typed.A_int value :: collected)
                | Some (typ, _mode) ->
                    Error
                      (err "CLOG-E3010" argument.span
                         (Printf.sprintf
                            "integer literal at %s position %d of `%s` expects %s"
                            (string_of_lmode mode) (index + 1) name (string_of_ltyp typ))))
            | String_literal value -> (
                match expected with
                | None ->
                    Ok
                      (Locked_typed.A_string
                         (eager_slot_payload st name arity index value)
                      :: collected)
                | Some (typ, _mode) -> (
                    match hex_literal_problem (string_of_ltyp typ) value with
                    | Some problem ->
                        (* R28: payment-key slots keep CLOG-E3011; every
                           other fixed-width refusal is CLOG-E3014. *)
                        let code =
                          match typ with
                          | LNamed "payment_key_hash" -> "CLOG-E3011"
                          | _ -> "CLOG-E3014"
                        in
                        Error (err code argument.span problem)
                    | None
                      when String.length value = 0
                           && is_policy_position name
                                (List.length declared)
                                index ->
                        (* R31 (review r30 B2): the empty Ada spelling
                           never spells a minting policy (always 28
                           bytes). Typed call positions never attach
                           (k4), so the walk refuses here; the late
                           judge covers the `=`/fact/helper routes. *)
                        Error
                          (err "CLOG-E3014" argument.span
                             (Printf.sprintf
                                "the empty string at %s position %d of `%s` is Ada: a minting \
                                 policy is always 28 bytes (ADDENDUM 12(1))"
                                (string_of_lmode mode) (index + 1) name))
                    | None ->
                        Ok
                          (Locked_typed.A_string
                             (literal_payload (string_of_ltyp typ) value)
                          :: collected)))
            | Atom value -> (
                (* FAM-2/LD-D4: a free atom is never a key. A
                   payment_key_hash position takes only pkh('56-hex') or a
                   declared key variable. *)
                match expected with
                | Some (typ, _mode)
                  when ltyp_equal typ (named "payment_key_hash") ->
                    Error
                      (err "CLOG-E3012" argument.span
                         (Printf.sprintf
                            "free atom `%s` in a payment_key_hash position %d of \
                             `%s`: a key position takes only pkh('56-hex') or a \
                             declared key variable (FAM-2/LD-D4)"
                            value (index + 1) name))
                | _ -> Ok (Locked_typed.A_atom value :: collected))
            | Compound { name = constructor_name; arguments = [ inner ]; _ }
              when constructor_name.node = "pkh" -> (
                match expected with
                | Some (typ, _mode) when not (ltyp_equal typ (named "payment_key_hash")) ->
                    Error
                      (err "CLOG-E3010" argument.span
                         (Printf.sprintf
                            "pkh/1 constant at %s position %d of `%s` expects payment_key_hash"
                            (string_of_lmode mode) (index + 1) name))
                | _ -> (
                    let* _ = pkh_literal_type inner in
                    match inner.node with
                    | Syntax.Atom value -> Ok (Locked_typed.A_pkh value :: collected)
                    | _ ->
                        (* [pkh_literal_type] accepted, so this is a quoted atom. *)
                        assert false))
            | Compound _ ->
                Error
                  (err "CLOG-E3015" argument.span
                     (Printf.sprintf
                        "compound terms are not accepted as arguments at %s position %d of `%s` on the locked surface"
                        (string_of_lmode mode) (index + 1) name)))
          (Ok [])
          (List.mapi
             (fun index (argument, expected) -> (index, (argument, expected)))
             (List.combine atom.node.arguments declared))
      in
      Ok (List.rev reversed)
    in
    let signature_of_declaration (declaration : declared_relation) : signature =
      (* Positions and determinism are complete by construction: the
         directive pass refuses incomplete declarations before any clause
         walks. The fallbacks below are unreachable. *)
      { sargs =
          Array.to_list declaration.d_args
          |> List.map (function
               | Some (typ, mode, _span) -> (typ, mode)
               | None -> (LNamed "__free__", LOut));
        sdet =
          (match declaration.d_det with
          | Some (det, _span) -> det
          | None -> LNondet);
      }
    in
    let* args, kind =
      match imported_signature st name with
      | Some signature ->
          if List.length signature.sargs <> arity then
            Error
              (err "CLOG-E3017" atom.span
                 (Printf.sprintf "imported relation `%s` expects arity %d, found %d" name
                    (List.length signature.sargs) arity))
          else
            let* args =
              check_arguments (List.map (fun argument -> Some argument) signature.sargs)
            in
            Ok (args, Locked_typed.K_imported signature)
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
              else if Hashtbl.mem st.user_primitives (name, arity) then
                (* G7 (lane 91): a program-level `:- primitive` wiring
                   lowers through the builtin, so the call checks like
                   an import (the user's declared signature) and lowers
                   via lower_imported. *)
                let* args = check_arguments declared in
                Ok (args, Locked_typed.K_imported (signature_of_declaration declaration))
              else
                let* args = check_arguments declared in
                Ok (args, Locked_typed.K_declared (signature_of_declaration declaration))
          | None when Hashtbl.mem st.params (name, arity) ->
              (* R4-P1 (CLG-28, lane 91 r9): a deployment-fact call. Value
                 types come from `:- argument`, if declared; undeclared
                 positions type by use and lower as opaque Data. *)
              let expected =
                match Hashtbl.find_opt st.param_args (name, arity) with
                | None -> List.map (fun _ -> None) atom.node.arguments
                | Some slots ->
                    Array.to_list slots
                    |> List.map (function
                         | Some (typ, mode, _span) -> Some (typ, mode)
                         | None -> None)
              in
              let value_type =
                match expected with
                | [ Some (typ, _) ] -> Some typ
                | _ -> None
              in
              let* args = check_arguments expected in
              Ok (args, Locked_typed.K_param value_type)
          | None ->
              (* Defined-but-undeclared: parameters type by use across the
                 file (classic Prolog reading; CLG-12 declarations are
                 optional for helpers on the check route). *)
              let* args =
                check_arguments (List.map (fun _ -> None) atom.node.arguments)
              in
              Ok (args, Locked_typed.K_defined))
    in
    Ok
      (Locked_typed.G_call
         { name; arity; args; kind; span = atom.span }))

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
    (value : Syntax.term Syntax.located) : (string, locked_error) result =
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
  Ok value_name

(* The counted goal is an ordinary call in a child scope: outer bindings flow
   in as filters, the goal's own Out bindings stay aggregate-local (only the
   aggregate's result binds outward), and the counted relation may not be
   defined by another aggregate rule (CLG-11: aggregates run over finite
   helper relations). [head_out_vars] carries the clause's own declared Out
   head variables: the canonical CLG-11 producer shape
   `threshold_met(Count) :- count(present(_), Count), 2 <= Count.` lets the
   aggregate produce the head's Out value, while any other bound variable is
   a reused (mis-moded) result. *)
(* A relation with an aggregate rule has no inspectable absence: neither
   an aggregate nor a negation may run over it (CLG-11 boundary, M4). *)
let has_aggregate_rule clauses =
  List.exists
    (fun (clause : locked_clause) ->
      List.exists (function G_aggregate _ -> true | _ -> false) clause.body)
    clauses

(* Lane 94 r20 (review r18 N1, ADDENDUM 11): the syntax-level mirror
   of the lowering [binds] discipline: whether a LATER goal in the
   same clause body binds the variable. A positive call binds through
   its Out positions (declared/imported signatures; defined,
   undeclared and deployment-fact calls bind every mentioned
   position), an `=` binds what it mentions, and an aggregate binds
   its result. Comparisons and negations bind nothing. *)
let later_goal_mentions name (goal : goal) : bool =
  let open Syntax in
  let term_mentions (term : Syntax.term Syntax.located) =
    match term.node with
    | Variable other -> String.equal name other
    | _ -> false
  in
  match goal with
  | G_call atom -> List.exists term_mentions atom.node.arguments
  | G_compare comparison ->
      term_mentions comparison.left || term_mentions comparison.right
  | G_equal equal -> term_mentions equal.left || term_mentions equal.right
  | G_aggregate aggregate ->
      List.exists term_mentions aggregate.inner.node.arguments
      || (match aggregate.value with
         | Some value -> term_mentions value
         | None -> false)
      || term_mentions aggregate.result
  | G_not negation -> List.exists term_mentions negation.inner.node.arguments

let later_goal_binds (st : check_state) name (goal : goal) : bool =
  let open Syntax in
  if not (later_goal_mentions name goal) then false
  else
    match goal with
    | G_call atom -> (
        let arity = List.length atom.node.arguments in
        let out_positions =
          match imported_signature st atom.node.predicate.node with
          | Some signature -> List.map (fun (_, mode) -> Some mode) signature.sargs
          | None -> (
              match
                IndicatorMap.find_opt (atom.node.predicate.node, arity) st.declarations
              with
              | Some declaration ->
                  List.map
                    (function
                      | Some (_, mode, _) -> Some mode
                      | None -> None)
                    (Array.to_list declaration.d_args)
              | None -> List.map (fun _ -> None) atom.node.arguments)
        in
        (* An arity-mismatched later goal refuses on its own walk
           (E3017); it binds nothing here. *)
        if List.length out_positions <> arity then false
        else
          match
            List.find_opt
              (fun (argument, mode) ->
                (match argument.node with
                | Variable other -> String.equal name other
                | _ -> false)
                &&
                (match mode with
                | Some LOut -> true
                | Some _ -> false
                (* Defined-but-undeclared helpers, deployment facts and
                   signature-less positions default their columns to Out,
                   exactly like the call walk. *)
                | None -> true))
              (List.combine atom.node.arguments out_positions)
          with
          | Some _ -> true
          | None -> false)
    | G_equal _ -> true
    | G_aggregate aggregate -> (
        match aggregate.result.node with
        | Variable result -> String.equal name result
        | _ -> false)
    | G_compare _ | G_not _ -> false

let render_later_binder = function
  | G_call atom ->
      Printf.sprintf "%s/%d" atom.node.predicate.node
        (List.length atom.node.arguments)
  | G_equal _ -> "=/2"
  | G_aggregate aggregate -> (
      match aggregate.aggregate_kind with
      | ACount -> "count/2"
      | ASum -> "sum/3")
  | G_compare _ | G_not _ -> assert false

(* Lane 94 r22 (review r20 N4): whether a later `=` goal would bind
   [name] if moved before the negation. Exactly one side mentions
   [name] and the other side is ground here (a literal, or a variable
   already bound before the negation). A both-free `=` (`K = J` with
   both sides unbound, `K = K`, `K = _`) binds nothing, so the move
   still refuses — the diagnostic must advise a positive binding goal
   instead of the move. *)
let equal_grounds_here (env : var_env) name (equal : equal_goal) : bool =
  let open Syntax in
  match (equal.left.node, equal.right.node) with
  | Variable left, Variable right
    when String.equal left name || String.equal right name ->
      (not (String.equal left right))
      && StringSet.mem
           (if String.equal left name then right else left)
           env.bound
  | Variable mine, _ when String.equal mine name -> true
  | _, Variable mine when String.equal mine name -> true
  | _ -> true

(* Lane 94 r24 (review r22 N1): the other side of a variable-variable
   `=` may become bound by a goal between the negation and the `=`
   (`not(bad(K)), tx_output(J, _), K = J`): then the move grounds, so
   the move advice stays and the binds-nothing text must not fire.
   [equal] is the found later binder itself, so only goals strictly
   before it in [later] count. *)
let equal_grounds_before_eq (st : check_state) (env : var_env)
    (later : goal list) name (equal : equal_goal) : bool =
  if equal_grounds_here env name equal then true
  else
    let open Syntax in
    match (equal.left.node, equal.right.node) with
    | Variable left, Variable right
      when (String.equal left name || String.equal right name)
           && not (String.equal left right) -> (
        let other = if String.equal left name then right else left in
        let rec before = function
          | [] -> false
          | goal :: rest -> (
              match goal with
              | G_equal found when found == equal -> false
              | _ -> later_goal_binds st other goal || before rest)
        in
        before later)
    | _ -> false

(* EP-F1 M4: ground negation in the reference executor's shape. Every
   named argument is bound or a ground literal (`_` binds nothing and
   stays); the inner call runs in a child scope so no binding escapes,
   and an aggregate-defined inner refuses (no inspectable absence).
   Lane 94 r20 (review r18 N1): a negation argument bound only by a
   LATER goal refuses with the ADDENDUM 11 text naming that goal,
   exactly like the lowering check; only a never-bound argument keeps
   the M4 groundness diagnostic. *)
let check_not (st : check_state) (env : var_env) (negation : not_goal)
    (purpose : Locked_schema.purpose option)
    (calls : (string * int * Syntax.span) list ref)
    (later : goal list) : (Locked_typed.goal, locked_error) result =
  let open Syntax in
  let* () =
    List.fold_left
      (fun result (argument : Syntax.term Syntax.located) ->
        let* () = result in
        match argument.node with
        | Variable name
          when (not (String.equal name "_")) && not (StringSet.mem name env.bound)
          -> (
            match List.find_opt (later_goal_binds st name) later with
            | None ->
                Error
                  (err "CLOG-E3009" argument.span
                     (Printf.sprintf
                        "negated goal variable `%s` is not bound before this goal (M4: negation is ground — bind every variable first)"
                        name))
            | Some binder -> (
                match binder with
                | G_equal equal
                  when not (equal_grounds_before_eq st env later name equal) ->
                    (* Lane 94 r22 (review r20 N4): the later `=`
                       binds nothing (both sides unbound, even at the
                       `=`), so moving it before the negation still
                       refuses. Advise a fix that compiles instead of
                       the move. *)
                    Error
                      (err "CLOG-E3103" argument.span
                         (Printf.sprintf
                            "`%s` is used by negation `not/1` here but the later `=/2` binds nothing (both sides are unbound); bind `%s` with a positive goal before the negation"
                            name name))
                | _ ->
                    Error
                      (err "CLOG-E3103" argument.span
                         (Printf.sprintf
                            "`%s` is used by negation `not/1` here but bound only later by `%s`; move the binding goal before the negation"
                            name (render_later_binder binder)))))
        | _ -> Ok ())
      (Ok ())
      negation.inner.node.arguments
  in
  (* Lane 94 r18 (ADDENDUM 11): record the source span of each named
     variable in the negated goal, in argument order. The lowering
     check reports the variable occurrence itself. *)
  let var_spans =
    List.filter_map
      (fun (argument : Syntax.term Syntax.located) ->
        match argument.node with
        | Variable name when not (String.equal name "_") ->
            Some
              Locked_typed.
                { current = name; source = name; span = argument.span }
        | _ -> None)
      negation.inner.node.arguments
  in
  let child_env = { env with bound = env.bound } in
  let* inner = check_call st child_env negation.inner purpose calls in
  let inner_name = negation.inner.node.predicate.node in
  let inner_arity = List.length negation.inner.node.arguments in
  let* () =
    match Hashtbl.find_opt st.defined (inner_name, inner_arity) with
    | Some clauses when has_aggregate_rule clauses ->
        Error
          (err "CLOG-E3021" negation.inner.span
             (Printf.sprintf
                "negation over `%s/%d` has no inspectable absence: the relation is itself defined by an aggregate rule (M4: ground negation needs a bounded enumeration)"
                inner_name inner_arity))
    | _ -> (
        match Hashtbl.find_opt st.library_defined (inner_name, inner_arity) with
        | Some clauses when has_aggregate_rule clauses ->
            Error
              (err "CLOG-E3021" negation.inner.span
                 (Printf.sprintf
                    "negation over `%s/%d` has no inspectable absence: the relation is itself defined by an aggregate rule (M4: ground negation needs a bounded enumeration)"
                    inner_name inner_arity))
        | _ -> Ok ())
  in
  Ok (Locked_typed.G_not { inner; span = negation.span; var_spans })

let check_aggregate (st : check_state) (env : var_env) (head_out_vars : StringSet.t)
    (aggregate : aggregate_goal)
    (purpose : Locked_schema.purpose option)
    (calls : (string * int * Syntax.span) list ref) :
    (Locked_typed.goal, locked_error) result =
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
  let* typed_value =
    match (aggregate.aggregate_kind, aggregate.value) with
    | ASum, Some value ->
        let* value_name = check_sum_value st env aggregate.inner value in
        Ok (Some (Locked_typed.A_var value_name))
    | ASum, None | ACount, _ -> Ok None
  in
  let child_env = { env with bound = env.bound } in
  let* inner = check_call st child_env aggregate.inner purpose calls in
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
                ignore (pin_variable st.schema child_env value_name LInteger value.span);
                Ok ())
        | _ -> Ok ())
    | None -> Ok ()
  in
  let inner_name = aggregate.inner.node.predicate.node in
  let inner_arity = List.length aggregate.inner.node.arguments in
  (* EP-F1 M3: the boundary covers library relations too — a sum over a
     sum-defined library relation is the same nested aggregate. *)
  let* () =
    match
      Hashtbl.find_opt st.defined (inner_name, inner_arity)
    with
    | Some clauses when has_aggregate_rule clauses ->
        Error
          (err "CLOG-E3021" aggregate.inner.span
             (Printf.sprintf
                "aggregate over `%s/%d` is not a bounded helper enumeration: the relation is itself defined by an aggregate rule (CLG-11)"
                inner_name inner_arity))
    | _ -> (
        match Hashtbl.find_opt st.library_defined (inner_name, inner_arity) with
        | Some clauses when has_aggregate_rule clauses ->
            Error
              (err "CLOG-E3021" aggregate.inner.span
                 (Printf.sprintf
                    "aggregate over `%s/%d` is not a bounded helper enumeration: the relation is itself defined by an aggregate rule (CLG-11)"
                    inner_name inner_arity))
        | _ -> Ok ())
  in
  let* () = pin_variable st.schema env result_name LInteger aggregate.result.span in
  env.bound <- StringSet.add result_name env.bound;
  (* Lane 94 r18 (ADDENDUM 11): record the source span of each named
     variable in the counted goal, in argument order (first occurrence
     wins), with the sum value selector appended after the inner
     arguments. The lowering check reports the variable occurrence
     itself. *)
  let var_spans =
    let known names name =
      List.exists
        (fun (entry : Locked_typed.var_span) -> String.equal entry.current name)
        names
    in
    let from_inner =
      List.filter_map
        (fun (argument : Syntax.term Syntax.located) ->
          match argument.node with
          | Variable name when not (String.equal name "_") ->
              Some
                Locked_typed.
                  { current = name; source = name; span = argument.span }
          | _ -> None)
        aggregate.inner.node.arguments
    in
    match aggregate.value with
    | Some value -> (
        match value.node with
        | Variable name
          when (not (String.equal name "_")) && not (known from_inner name) ->
            from_inner
            @ [
                Locked_typed.
                  { current = name; source = name; span = value.span };
              ]
        | _ -> from_inner)
    | None -> from_inner
  in
  Ok
    (Locked_typed.G_aggregate
       { aggregate = kind_name;
         inner;
         value = typed_value;
         result = result_name;
         span = aggregate.span;
         var_spans;
       })

let check_comparison (env : var_env) ({ left; operator; op; right } : comparison_goal) :
    (Locked_typed.goal, locked_error) result =
  let open Syntax in
  ignore operator;
  let operand term =
    match term.node with
    | Integer_literal value -> Ok (Locked_typed.A_int value)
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
          | Some typ when ltyp_equal typ LInteger -> Ok (Locked_typed.A_var name)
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
              Ok (Locked_typed.A_var name))
    | _ ->
        Error
          (err "CLOG-E3015" term.span
             "comparison operands are variables or integers on the locked surface")
  in
  let* left_arg = operand left in
  let* right_arg = operand right in
  Ok
    (Locked_typed.G_compare
       { left = left_arg;
         op;
         right = right_arg;
         span = { start_pos = left.span.start_pos; end_pos = right.span.end_pos };
       })

(* G6 (lane 91): `Left = Right` tests (or binds) one nominal type —
   bytes, integers — or Data-carried bytes against a bytes side (the
   Data side unwraps, faulting fail-closed on non-bytes, as in G1).
   One side may be an unbound variable, which the goal binds (Out
   discipline); two unbound sides are E3009. Cross-nominal bytes
   (string against a key) are E3010: keys test keys, and a quoted
   string is not a key literal (FAM-2); nominal casts are program-level
   primitives (G7). Two opaque Data sides are E3010: structural Data
   equality has no older-route twin. Atoms defer to the lowerer
   (E3103, as in G5). *)
let check_equal st (env : var_env) (clause_span : Syntax.span)
    ({ left; right; operator = _ } : equal_goal) :
    (Locked_typed.goal, locked_error) result =
  let open Syntax in
  let to_arg term =
    match term.node with
    | Variable name -> Ok (Locked_typed.A_var name)
    | Integer_literal value -> Ok (Locked_typed.A_int value)
    | String_literal value -> Ok (Locked_typed.A_string value)
    | Atom value -> Ok (Locked_typed.A_atom value)
    | _ ->
        Error
          (err "CLOG-E3015" term.span
             "equality operands are variables or string/integer literals (G6)")
  in
  let is_atom term =
    match term.node with Atom _ -> true | _ -> false
  in
  let is_wild term =
    match term.node with Variable "_" -> true | _ -> false
  in
  if is_wild left || is_wild right then
    Error
      (err "CLOG-E3009"
         (if is_wild left then left.span else right.span)
         "anonymous `_` cannot be an equality operand (G6: name the value or test it in place)")
  else if is_atom left || is_atom right then
    (* R28: an atom beside a width-joined variable pins the nominal
       (Out discipline); the atom denotes no bytes, so the late judge
       refuses (E3014). Unjoined atoms keep today's behavior. *)
    let* () =
      match (left.node, right.node) with
      | Atom _, Variable var | Variable var, Atom _ -> (
          match eager_var_nominal st clause_span var with
          | Some nominal -> (
              match width_class_of_nominal nominal with
              | Some (W_txid | W_hash28 | W_currency | W_hash32 | W_token) ->
                  let var_span =
                    match left.node with
                    | Variable _ -> left.span
                    | _ -> right.span
                  in
                  let* () = pin_variable st.schema env var (named nominal) var_span in
                  env.bound <- StringSet.add var env.bound;
                  Ok ()
              | _ -> Ok ())
          | None -> Ok ())
      | _ -> Ok ()
    in
    let* left_arg = to_arg left in
    let* right_arg = to_arg right in
    Ok
      (Locked_typed.G_equal
         {
           left = left_arg;
           right = right_arg;
           span = { start_pos = left.span.start_pos; end_pos = right.span.end_pos };
         })
  else
    let side_type term =
      match term.node with
      | Integer_literal _ -> Ok (Some LInteger)
      | String_literal _ -> Ok (Some LString)
      | Variable name -> Ok (Hashtbl.find_opt env.var_types name)
      | _ -> assert false
    in
    let* left_type = side_type left in
    let* right_type = side_type right in
    let bound_name term =
      match term.node with
      | Variable name when StringSet.mem name env.bound -> Some name
      | _ -> None
    in
    let free_name term =
      match term.node with
      | Variable name when not (StringSet.mem name env.bound) -> Some name
      | _ -> None
    in
    let one_type span left_typ right_typ =
      Error
        (err "CLOG-E3010" span
           (Printf.sprintf
              "equality needs one type: left is %s, right is %s (G6: bytes test bytes, integers test \
               integers, Data-carried bytes test a bytes literal; a quoted string is not a key \
               literal — compare keys with keys, or wire a nominal cast as a program-level primitive \
               (G7))"
              (string_of_ltyp left_typ) (string_of_ltyp right_typ)))
    in
    let rep typ =
      match typ with
      | LInteger -> `Int
      | LString -> `Bytes
      | LNamed name -> (
          match Locked_schema.find_scalar st.schema_env name with
          | Some (Locked_schema.Scalar_bytes | Locked_schema.Scalar_bytes_width _) -> `Bytes
          | Some Locked_schema.Scalar_integer -> `Int
          | None -> `Data)
      | LList _ | LMap _ -> `Data
    in
    let pin name typ span =
      let* () = pin_variable st.schema env name typ span in
      env.bound <- StringSet.add name env.bound;
      Ok ()
    in
    let needs_typed span =
      Error
        (err "CLOG-E3010" span
           "equality needs a typed side: bind one side to a literal or a typed value first (G6)")
    in
    (* R28: a free or bound-but-untyped variable tested against a
       string literal takes its final width nominal now (Out
       discipline otherwise). No eager error: a bad spelling stays
       raw for the late judge; payment-key nominals keep the
       walker's LString pin. *)
    let eager_pin =
      match (left.node, right.node) with
      | String_literal _, Variable var | Variable var, String_literal _ -> (
          match eager_var_nominal st clause_span var with
          | Some nominal -> (
              match width_class_of_nominal nominal with
              | Some (W_txid | W_hash28 | W_currency | W_hash32 | W_token) -> Some (var, named nominal)
              | _ -> None)
          | None -> None)
      | _ -> None
    in
    let pin_eager name typ span =
      match eager_pin with
      | Some (var, nominal) when String.equal var name -> pin name nominal span
      | _ -> pin name typ span
    in
    let* () =
      match (free_name left, left_type, free_name right, right_type) with
      (* A free side takes the other side's type (Out discipline,
         including the mixed Data/bytes pairing). *)
      | Some name, _, _, Some typ -> pin_eager name typ left.span
      | _, Some typ, Some name, _ -> pin_eager name typ right.span
      (* A free side with nothing to take a type from. *)
      | Some name, _, _, _ ->
          Error
            (err "CLOG-E3009" left.span
               (Printf.sprintf
                  "equality operand `%s` is not bound before this goal (G6: bind one side to a \
                   literal or a typed value first)"
                  name))
      | _, _, Some name, _ ->
          Error
            (err "CLOG-E3009" right.span
               (Printf.sprintf
                  "equality operand `%s` is not bound before this goal (G6: bind one side to a \
                   literal or a typed value first)"
                  name))
      (* Both sides bound: the nominal/rep matrix, pinning an
         untyped (undeclared-relation) side to the typed one. *)
      | None, Some left_typ, None, Some right_typ -> (
          let matrix () =
            match (rep left_typ, rep right_typ) with
            | `Bytes, `Bytes when ltyp_equal left_typ right_typ -> Ok ()
            | `Int, `Int -> Ok ()
            | (`Data, `Bytes) | (`Bytes, `Data) -> Ok ()
            | `Data, `Data ->
                Error
                  (err "CLOG-E3010" right.span
                     "equality on two opaque Data values is not supported; test Data-carried bytes \
                      against a bytes literal (G6)")
            | _ -> (one_type right.span left_typ right_typ)
          in
          (* R28: a string literal tested against a bound width-typed
             variable decodes per the nominal — the same bytes every
             route renders; a bad spelling is CLOG-E3014 at the
             literal. Payment-key variables keep the walker's E3010
             law. *)
          match (left.node, left_typ, right.node, right_typ) with
          | String_literal value, _, Variable _, LNamed nominal
          | Variable _, LNamed nominal, String_literal value, _ -> (
              match width_class_of_nominal nominal with
              | Some ((W_txid | W_hash28 | W_currency | W_hash32 | W_token) as cls) ->
                  if width_spelling_ok cls value then Ok ()
                  else
                    let lit_span =
                      match left.node with
                      | String_literal _ -> left.span
                      | _ -> right.span
                    in
                    Error
                      (err "CLOG-E3014" lit_span
                         (Printf.sprintf
                            "equality tests a %s value against string \"%s\" (%s): a %s is tested \
                             only against %s (ADDENDUM 12(1), ADDENDUM 12(8): a fixed-width \
                             ledger field compared against known bytes of another width can \
                             never match)"
                            nominal (shorten value) (hex_width_text value)
                            (string_of_width_class cls) (width_expectation cls)))
              | _ -> matrix ())
          | _ -> matrix ())
      | None, Some typ, None, None -> (
          match bound_name right with
          | Some name -> pin_eager name typ right.span
          | None -> needs_typed right.span)
      | None, None, None, Some typ -> (
          match bound_name left with
          | Some name -> pin_eager name typ left.span
          | None -> needs_typed left.span)
      | None, None, None, None -> needs_typed left.span
    in
    (* R28: a string literal beside a width-joined variable renders
       the decoded bytes (valid spelling) or stays raw for the late
       judge (bad spelling, and every unseeded string). *)
    let to_arg_eager term other =
      match (term.node, other.node) with
      | String_literal value, Variable var ->
          Ok (Locked_typed.A_string (eager_var_payload st clause_span var value))
      | _ -> to_arg term
    in
    let* left_arg = to_arg_eager left right in
    let* right_arg = to_arg_eager right left in
    Ok
      (Locked_typed.G_equal
         {
           left = left_arg;
           right = right_arg;
           span = { start_pos = left.span.start_pos; end_pos = right.span.end_pos };
         })

(* {2 Clause walks} *)

let check_clause_body (st : check_state) (env : var_env) (head_out_vars : StringSet.t)
    (clause : clause)
    (purpose : Locked_schema.purpose option)
    (calls : (string * int * Syntax.span) list ref)
    (aggregates : aggregate_goal list ref) : (Locked_typed.goal list, locked_error) result =
  let rec walk checked = function
    | [] -> Ok (List.rev checked)
    | goal :: rest ->
        let* typed =
          match goal with
          | G_call atom -> check_call st env atom purpose calls
          | G_compare comparison -> check_comparison env comparison
          | G_equal equal -> check_equal st env clause.span equal
          | G_aggregate aggregate ->
              aggregates := aggregate :: !aggregates;
              check_aggregate st env head_out_vars aggregate purpose calls
          (* Lane 94 r20 (review r18 N1): the negation sees the goals
             after it, so a variable bound only later gets the
             ADDENDUM 11 text naming that goal. *)
          | G_not negation -> check_not st env negation purpose calls rest
        in
        walk (typed :: checked) rest
  in
  walk [] clause.body

(* EP-F1 M2: helper-head and fact arguments as typed patterns. Helper
   heads are not schema-checked; variables carry their pinned type when
   the walk pinned one, and compounds stay unresolved for the lowerer. *)
let rec pattern_of_helper_term (st : check_state) (env : var_env)
    ?(slot : (string * int * int) option = None)
    (term : Syntax.term Syntax.located) : Locked_typed.pattern =
  let open Syntax in
  match term.node with
  | Variable "_" -> Locked_typed.P_ignore
  | Variable name ->
      Locked_typed.P_var
        { name; typ = Hashtbl.find_opt env.var_types name; span = term.span }
  | Integer_literal value -> Locked_typed.P_int { value; span = term.span }
  | String_literal value -> (
      let value =
        match slot with
        | None -> value
        | Some (pred, arity, position) ->
            eager_slot_payload st pred arity position value
      in
      Locked_typed.P_string { value; span = term.span })
  | Atom value -> Locked_typed.P_atom { value; span = term.span }
  | Compound { name; arguments = [ inner ]; _ } when String.equal name.node "pkh" -> (
      match inner.node with
      | Atom value -> Locked_typed.P_pkh { value; span = term.span }
      | _ ->
          Locked_typed.P_unresolved
            { ctor = name.node;
              fields = [ pattern_of_helper_term st env inner ];
              span = term.span;
            })
  | Compound { name; arguments; _ } ->
      Locked_typed.P_unresolved
        { ctor = name.node;
          fields = List.map (pattern_of_helper_term st env) arguments;
          span = term.span;
        }

(* ADDENDUM 6(5-6) (user decisions 2026-11-17/18): CardaLog range restriction
   for helper clauses on the locked route. Every head variable must be
   bound by a positive body literal in the same clause, or the clause is
   a located `CLOG-E3103` diagnostic naming the variable and the clause
   at the variable, with a fix suggestion. Bodyless clauses bind nothing,
   so `same(X, X).` refuses too: write the equality with `=` at the call
   site instead. What binds: an Out position of a positive call
   (imported and declared calls per their signatures; calls to
   defined-but-undeclared helpers bind every position, matching the call
   walk that defaults undeclared columns to Out), an aggregate's
   result, and an `=` goal (G6, lane 91) whose other side is a bound
   variable or a ground literal (Out discipline: the free side takes
   the other side's type; F15: grounding runs to a fixpoint over all
   positive equalities, so goal order never matters). Anonymous `_`
   is never a variable here: it neither excuses (F14) nor grounds.
   Negated goals, comparisons, and the aggregate/callee-inner
   scopes bind nothing outward (the clause walk checks those in a child
   environment), so they do not count. A variable occurring in an
   In-declared top-level head argument is caller-supplied instead: every
   call site must pass a bound value there (`CLOG-E3009` refuses `_` and
   unbound actuals), so the body need not produce it — this keeps the
   TxInfo-threading idiom (`has_signer(TxInfo) :- tx_signer(TxInfo, _)`)
   and the library's bodyless destructuring rules
   (`context_tx_info(script_context(Tx, _, _), Tx)`) compiling. Entry
   clauses are exempt (checked separately: their head is bound by the
   script context). Facts stay on `CLOG-E3011` (they are ground-checked
   before this runs). *)
let check_head_range declared name arity head_args body =
  let open Syntax in
  let needs_producer position =
    match declared with
    | Some declaration -> (
        match
          (try Some declaration.d_args.(position) with Invalid_argument _ -> None)
        with
        | Some (Some (_, LIn, _)) -> false
        | _ -> true)
    | None -> true
  in
  let rec vars_of_term acc term =
    match term.node with
    | Variable var -> (var, term.span) :: acc
    | Compound { arguments; _ } -> List.fold_left vars_of_term acc arguments
    | Integer_literal _ | String_literal _ | Atom _ -> acc
  in
  (* A variable occurring in any In-declared head argument is
     caller-supplied under every occurrence, so it excuses the variable
     everywhere (e.g. `Tx` in
     `context_tx_info(script_context(Tx, _, _), Tx)`). F14: anonymous
     `_` occurrences are each a DISTINCT variable, so `_` never enters
     this set: an anonymous In occurrence excuses nothing, and an Out
     `_` is always an offender below. *)
  let exempt =
    List.concat
      (List.mapi
         (fun position argument ->
           if needs_producer position then []
           else List.fold_left vars_of_term [] [ argument ])
         head_args)
    |> List.map fst
    |> List.filter (fun var -> not (String.equal var "_"))
    |> StringSet.of_list
  in
  (* Non-equality producers: an Out call position (imported and
     declared calls per their signatures; defined/param helpers bind
     every position, matching the call walk) and an aggregate's
     result. F14: `_` never grounds anything, so a (provably
     non-`_` by E3019, checked before this walk runs) aggregate
     result is added only when named. *)
  let rec base acc = function
    | [] -> acc
    | Locked_typed.G_call { args; kind; _ } :: rest -> (
        let modes =
          match kind with
          | Locked_typed.K_imported signature | Locked_typed.K_declared signature ->
              List.map (fun (_, mode) -> mode) signature.sargs
          | Locked_typed.K_defined -> List.map (fun _ -> LOut) args
          | Locked_typed.K_param _ ->
              (* R4-P1 (CLG-28, lane 91): a deployment-fact call takes one
                 actual, which unifies against the deployment value (a
                 variable binds, a ground literal tests), so it produces
                 like an Out position. *)
              List.map (fun _ -> LOut) args
        in
        let rec zip acc args modes =
          match (args, modes) with
          (* Anonymous `_` never denotes the same variable twice: the
             clause walk binds it nowhere (an Out `_` is accepted
             without binding), so it produces nothing. *)
          | Locked_typed.A_var var :: args, LOut :: modes when var <> "_" ->
              zip (StringSet.add var acc) args modes
          | _ :: args, _ :: modes -> zip acc args modes
          | [], _ | _, [] -> acc
        in
        base (zip acc args modes) rest)
    | Locked_typed.G_aggregate { result; _ } :: rest ->
        base
          (if String.equal result "_" then acc else StringSet.add result acc)
          rest
    | Locked_typed.G_equal _ :: rest -> base acc rest
    | Locked_typed.G_compare _ :: rest | Locked_typed.G_not _ :: rest ->
        base acc rest
  in
  (* F15: grounding through `=` is a FIXPOINT over all positive
     equalities of the body (G6, lane 91, merged r13: `=` binds a free
     side against a bound variable or a ground literal, Out discipline
     in check_equal). A variable is grounded when its equality class
     reaches a ground root: an In-declared head variable, a ground
     literal, or a variable produced by another positive body literal.
     Iterating to stability makes goal order declarative: `M = N, N = 5`
     grounds exactly like `N = 5, M = N`. A class with no ground root
     (a pure free/free alias cycle) still produces nothing. Two free
     variables bind nothing (check_equal refuses E3009 before this walk
     runs), atoms bind nothing (check_equal pins no type for an atom
     side), and `_` never grounds (check_equal refuses `_` as an
     equality operand, and both arms below skip it). *)
  let equalities =
    List.filter_map
      (function
        | Locked_typed.G_equal { left; right; _ } -> Some (left, right)
        | _ -> None)
      body
  in
  let grounding acc = function
    | Locked_typed.A_int _ | Locked_typed.A_string _ | Locked_typed.A_pkh _ -> true
    | Locked_typed.A_var name -> StringSet.mem name acc
    | Locked_typed.A_atom _ -> false
  in
  let step acc =
    List.fold_left
      (fun acc (left, right) ->
        match (left, right) with
        | Locked_typed.A_var name, other
          when name <> "_" && grounding acc other ->
            StringSet.add name acc
        | other, Locked_typed.A_var name
          when name <> "_" && grounding acc other ->
            StringSet.add name acc
        | _ -> acc)
      acc equalities
  in
  let rec fixpoint acc =
    let next = step acc in
    if StringSet.equal acc next then acc else fixpoint next
  in
  (* F13 (lane 94 r14): seed the producer walk with the In-declared
     head variables, which the clause walk binds at entry
     (`env.bound`, with `CLOG-E3009` refusing unbound actuals at every
     call site). `=` between two bound variables stays a test: only a
     free side against a grounding side produces. *)
  let produced = fixpoint (base exempt body) in
  let offenders =
    List.concat
      (List.mapi
         (fun position argument ->
           if needs_producer position then
             List.rev
               (List.filter
                  (fun (var, _) ->
                    (not (StringSet.mem var produced))
                    && not (StringSet.mem var exempt))
                  (List.fold_left vars_of_term [] [ argument ]))
           else [])
         head_args)
  in
  (* F17 (lane 94 r17, review r16): the r16 positional pass is deleted. It
     treated a declared Out head variable as always unproduced, so it
     refused bound-caller programs that main compiles with correct values
     (the caller binds the Out position at lowering). The r16 alias-arm
     removal stays: with it gone, a both-free `=` refuses located
     `CLOG-E3103` at the `=` span at lowering (`lower_equal`), which is
     what main reports for every free-caller F16 shape. *)
  match offenders with
  | [] -> Ok ()
  | (var, span) :: _ ->
      let occurrences =
        List.fold_left
          (fun acc argument ->
            List.fold_left
              (fun acc (v, _) -> if String.equal v var then acc + 1 else acc)
              acc
              (List.fold_left vars_of_term [] [ argument ]))
          0 head_args
      in
      if body = [] && occurrences >= 2 then
        (* Lane 94 r12 N-N: the example names the clause's own name/arity
           (e.g. `eq3(A, B, C)` for a 3-ary clause), not a fixed
           `same(A, B)`. Argument names are A..Z then V1..; the suggestion
           shape is unchanged for same/2. *)
        let example_args =
          List.init arity (fun i ->
              if i < 26 then String.make 1 (Char.chr (Char.code 'A' + i))
              else "V" ^ string_of_int (i - 25))
        in
        let call_example = name ^ "(" ^ String.concat ", " example_args ^ ")" in
        Error
          (err "CLOG-E3103" span
             (Printf.sprintf
                "head variable `%s` of clause `%s/%d` is not bound by a positive body literal (CardaLog range restriction, ADDENDUM 6(5-6): a bodyless clause binds nothing; write the equality with `=` at the call site, e.g. write `A = B` where %s is called)"
                var name arity call_example))
      else
        Error
          (err "CLOG-E3103" span
             (Printf.sprintf
                "head variable `%s` of clause `%s/%d` is not bound by a positive body literal (CardaLog range restriction, ADDENDUM 6(5-6): bind the variable with a positive body literal in the clause body)"
                var name arity))

(* EP-F1 M3: a head argument that is a ground CLG-10 fact literal. A
   body-less clause over anything else is a rule with an empty body, not
   a fact: its head patterns walk like a rule head. *)
let ground_head_argument (argument : Syntax.term Syntax.located) =
  let open Syntax in
  match argument.node with
  | Integer_literal _ | String_literal _ | Atom _ -> true
  | Compound { name; arguments = [ _ ]; _ } when String.equal name.node "pkh" -> true
  | _ -> false

let check_non_entry_clause (st : check_state) (clause : clause)
    (calls : (string * int * Syntax.span) list ref)
    (aggregates : aggregate_goal list ref) : (Locked_typed.clause, locked_error) result =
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
  (* EP-F1 M3: a declared helper or library head walks its patterns
     before the body, against the declared argument types: pattern
     variables bind here so the body can consume them. Undeclared
     compounds keep the lenient reading (no schema pinning). Inference
     pins land in a throwaway schema: pattern types come from the
     declarations, so nothing needs to escape this clause. *)
  let* head =
    match declared with
    | None -> Ok None
    | Some declaration ->
        let throwaway : schema_state =
          { datum_fields = Hashtbl.create 4; relation_params = Hashtbl.create 4 }
        in
        let* reversed =
          List.fold_left
            (fun result (position, argument) ->
              let* patterns = result in
              let* pattern =
                match declaration.d_args.(position) with
                | None ->
                    Ok
                      (pattern_of_helper_term st env
                         ~slot:(Some (name, arity, position))
                         argument)
                | Some (typ, _mode, _span) -> (
                    let expected = Locked_schema.styp_of_ltyp typ in
                    match argument.node with
                    | Compound { name = ctor; arguments; _ }
                      when (not (String.equal ctor.node "pkh"))
                           && Locked_schema.find_constructor st.schema_env ctor.node
                                (List.length arguments)
                              = None ->
                        Ok (pattern_of_helper_term st env argument)
                    | _ ->
                        Locked_heads.walk_datum_pattern ~schema_env:st.schema_env
                          ~schema:throwaway env (name, position) expected argument)
              in
              Ok (pattern :: patterns))
            (Ok [])
            (List.mapi
               (fun position argument -> (position, argument))
               clause.head.node.arguments)
        in
        Ok (Some (List.rev reversed))
  in
  let* body =
    if clause.body = [] && List.for_all ground_head_argument clause.head.node.arguments
    then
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
      |> Result.map (fun () -> [])
    else check_clause_body st env head_out_vars clause None calls aggregates
  in
  let* () = check_head_range declared name arity clause.head.node.arguments body in
  let head =
    match head with
    | Some patterns -> patterns
    | None ->
        List.mapi
          (fun position argument ->
            pattern_of_helper_term st env
              ~slot:(Some (name, arity, position))
              argument)
          clause.head.node.arguments
  in
  Ok
    (Locked_typed.
       { head_name = name;
         head_arity = arity;
         head;
         body;
         purpose = None;
         span = clause.span;
       })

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
          (* EP-F1 M3: rules and pattern-headed clauses walk their heads
             in [check_non_entry_clause]; only ground facts validate here. *)
          if clause.body <> [] then Ok ()
          else if not (List.for_all ground_head_argument clause.head.node.arguments)
          then Ok ()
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
                    | Some problem ->
                        let code =
                          match typ with
                          | LNamed "payment_key_hash" -> "CLOG-E3011"
                          | _ -> "CLOG-E3014"
                        in
                        Error (err code argument.span problem)
                    | None -> Ok ())
                | (Atom value, Some typ)
                  when ltyp_equal typ (named "payment_key_hash") ->
                    (* FAM-2/LD-D4: a free atom is never a key. *)
                    Error
                      (err "CLOG-E3012" argument.span
                         (Printf.sprintf
                            "free atom `%s` in a payment_key_hash position %d of \
                             fact `%s`: a key position takes only pkh('56-hex') \
                             or a declared key variable (FAM-2/LD-D4)"
                            value (index + 1) name))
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

(* {2 Width-slot analysis (ADDENDUM 12(8) txid rule + ADDENDUM 12(1) fixed widths)} *)

(* Lane 94 r28 (review r25 N1), generalizing r24 (review r22 N4): every
   fixed-width ledger position — payment-key slots (r24, unchanged:
   `pkh('<56 hex>')`, CLOG-E3011/CLOG-E3012) plus txid slots (64-hex,
   32 bytes), 28-byte hash slots (script hash, 56-hex; currency
   symbol, empty or 56-hex), 32-byte datum-hash slots (64-hex)
   and token-name slots (even hex, 0-32 bytes) — accepts
   only a valid spelling (decoded to the same bytes on every route),
   a same-class const/param, or a ledger value. A quoted literal, an
   integer, an atom, or a `pkh/1` constant of another width reaching
   such a slot through any route — facts, heads, joins, `=`, library
   relations, helper chains, aggregates, negation — is a located
   refusal (one code, CLOG-E3014) naming the literal's position, the
   sink, and the widths. Declared and imported typed positions already
   refuse bad literals at the call walk; what slips through is
   literals in undeclared heads and facts, call-arg literals at
   undeclared positions, atoms (which the lowerer cannot render), and
   literals joined through variables. This pass unions the positions
   each clause-local variable touches — head slots, call slots,
   `=`-linked variables — with the known width positions
   (width-typed imported/declared/param arguments), seeding each slot
   with its nominal, and refuses the first bad literal in a seeded set
   in source order (r24's payment-key arm keeps its codes and texts
   verbatim). Runtime values (ledger reads, variables, declared
   params) stay as they are: only ground literals attached to a
   seeded set refuse. The analysis is flow-insensitive across call
   sites sharing one slot (a may-analysis); unseeded positions
   (amounts, datum fields, plain strings) never judge, so ordinary
   literals there keep compiling. Non-pkh compounds destructure
   (their variables join, the compound itself is not a width claim),
   so only their variables are tracked. *)
type width_refusal = {
  wr_span : Syntax.span;
  wr_code : string;
  wr_message : string;
}

(* R31 (review r30 B3): how a judged literal reached its set. A
   `K_eq_bridge` literal is `=`-bound directly to the joined variable
   (the whole value is compared); a `K_slot` literal sits at a fact,
   head or call-arg slot and can flow to a width slot through a
   destructuring helper head. *)
type attachment_kind = K_eq_bridge | K_slot

let analyze_width_slots (st : check_state) :
    width_decision * width_refusal list =
  let open Syntax in
  let seed_nominal_of_ltyp typ =
    match typ with
    | LNamed name when width_class_of_nominal name <> None -> Some name
    | _ -> None
  in
  let pkh_ok value = String.length value = 56 && is_hex_string value in
  (* Union-find over slot ids; id 0 is the key sink. *)
  let parent : (int, int) Hashtbl.t = Hashtbl.create 64 in
  let rec find id =
    match Hashtbl.find_opt parent id with
    | None -> id
    | Some next when next = id -> id
    | Some next ->
        let root = find next in
        Hashtbl.replace parent id root;
        root
  in
  let union left right =
    let left_root = find left and right_root = find right in
    if left_root <> right_root then Hashtbl.replace parent left_root right_root
  in
  let slot_ids : (string * int * int, int) Hashtbl.t = Hashtbl.create 64 in
  let slot_names : (int, string * int * int) Hashtbl.t = Hashtbl.create 64 in
  let next_id = ref 1 in
  let fresh_node () =
    let id = !next_id in
    incr next_id;
    id
  in
  let slot_id key =
    match Hashtbl.find_opt slot_ids key with
    | Some id -> id
    | None ->
        let id = fresh_node () in
        Hashtbl.add slot_ids key id;
        Hashtbl.add slot_names id key;
        id
  in
  (* Width seeds: the slot node, its nominal, and the sink description,
     e.g. "`authority_spent/2` position 1". *)
  let seeds : (int * string * string) list ref = ref [] in
  let mark_seed node nominal description =
    seeds := (node, nominal, description) :: !seeds
  in
  (* Literal attachments: slot/bridge node, the raw term, its span,
     how the literal reached the set, and — for a `=` bridge — the
     clause-local variable side. The verdict depends on the node's
     resolved set, so it is judged after every union. *)
  let attachments
      : (int * term located * span * attachment_kind * ((int * int) * string) option)
        list
        ref =
    ref []
  in
  let attach_literal kind node (term : term located) var_side =
    attachments := (node, term, term.span, kind, var_side) :: !attachments
  in
  (* Policy seeds: the slot node and its sink description. A set
     holding any policy seed refuses the empty spelling. *)
  let policy_seeds : (int * string) list ref = ref [] in
  let mark_policy_seed node description =
    policy_seeds := (node, description) :: !policy_seeds
  in
  let set_has_policy node =
    List.exists
      (fun (seed_node, _) -> find seed_node = find node)
      !policy_seeds
  in
  (* r24's payment-key verdict, verbatim: [None] for a valid
     `pkh('<56 hex>')`; otherwise the description plus whether it is a
     free atom (`CLOG-E3012` family) or another bad value
     (`CLOG-E3011`). *)
  let pkh_problem (term : term located) : (string * bool) option =
    match term.node with
    | Compound { name; arguments = [ inner ]; _ } when String.equal name.node "pkh" -> (
        match inner.node with
        | Atom value when pkh_ok value -> None
        | Atom value ->
            Some (Printf.sprintf "pkh('%s') (%s)" (shorten value) (hex_width_text value), false)
        | _ ->
            Some
              ( "pkh/1 with a non-atom argument (a key literal is pkh('<56 hex>)')",
                false ))
    | Integer_literal value ->
        let shown = shorten (Z.to_string value) in
        Some (Printf.sprintf "integer %s (not a 28-byte key)" shown, false)
    | String_literal value ->
        Some
          ( Printf.sprintf "string \"%s\" (%d bytes, not a pkh/1 key literal)"
              (shorten value) (String.length value),
            false )
    | Atom value -> Some (Printf.sprintf "free atom `%s`" (shorten value), true)
    | _ -> None
  in
  (* R28: the verdict of one attached term against one seed nominal.
     [None] accepts (decoding, done eagerly by the walks, renders the
     same bytes); [Some description] refuses with CLOG-E3014. Widths,
     not nominals, decide: a `pkh/1` constant carries its 28 bytes, a
     quoted literal its hex-decoded bytes, an integer or atom never
     denotes ledger bytes. *)
  let width_problem nominal (term : term located) : string option =
    let cls = width_class_of_nominal nominal in
    match (cls, term.node) with
    | None, _ -> None
    | _, Compound { name; _ } when not (String.equal name.node "pkh") -> None
    | Some W_pkh, _ -> (
        match pkh_problem term with
        | None -> None
        | Some (description, _) -> Some description)
    | Some cls, Compound { name; arguments = [ inner ]; _ }
      when String.equal name.node "pkh" -> (
        match inner.node with
        | Atom value when pkh_ok value ->
            let width_ok =
              match cls with
              | W_txid | W_hash32 -> false
              | W_hash28 | W_currency | W_token | W_pkh -> true
            in
            if width_ok then None
            else Some (Printf.sprintf "pkh('%s') (28 bytes of key)" (shorten value))
        | Atom value ->
            Some (Printf.sprintf "pkh('%s') (%s)" (shorten value) (hex_width_text value))
        | _ -> Some "pkh/1 with a non-atom argument")
    | Some _, String_literal value -> (
        match width_class_of_nominal nominal with
        | Some cls ->
            if width_spelling_ok cls value then None
            else
              Some
                (Printf.sprintf "string \"%s\" (%s)" (shorten value)
                   (hex_width_text value))
        | None -> None)
    | Some _, Integer_literal value ->
        Some (Printf.sprintf "integer %s (not ledger bytes)" (shorten (Z.to_string value)))
    | Some _, Atom value ->
        Some
          (Printf.sprintf "free atom `%s` (atoms denote no ledger bytes)" (shorten value))
    | _ -> None
  in
  (* Per-clause variable places: every node the variable touches. *)
  let places : (string, int list) Hashtbl.t = Hashtbl.create 16 in
  let add_place var node =
    if not (String.equal var "_") then
      let prev = Hashtbl.find_opt places var |> Option.value ~default:[] in
      Hashtbl.replace places var (node :: prev)
  in
  (* Clause-local variable places: every node the variable touches. The
     global per-clause record feeds the eager decode decisions. *)
  let var_places : ((int * int) * string, int list) Hashtbl.t = Hashtbl.create 64 in
  let record_var_places clause_id =
    Hashtbl.iter
      (fun var nodes -> Hashtbl.replace var_places (clause_id, var) nodes)
      places
  in
  (* Width nominals of a call's positions, when the callee resolves to
     a signature (`None` for user-defined and unknown names; params
     resolve through their declared argument types). *)
  let signature_nominals name arity : string option list option =
    match imported_signature st name with
    | Some signature ->
        if List.length signature.sargs <> arity then None
        else Some (List.map (fun (typ, _) -> seed_nominal_of_ltyp typ) signature.sargs)
    | None -> (
        match IndicatorMap.find_opt (name, arity) st.declarations with
        | Some declaration ->
            let d_args = Array.to_list declaration.d_args in
            if List.length d_args <> arity then None
            else
              Some
                (List.map
                   (function
                     | Some (typ, _, _) -> seed_nominal_of_ltyp typ
                     | None -> None)
                   d_args)
        | None -> (
            match Hashtbl.find_opt st.param_args (name, arity) with
            | Some slots ->
                let d_args = Array.to_list slots in
                if List.length d_args <> arity then None
                else
                  Some
                    (List.map
                       (function
                         | Some (typ, _, _) -> seed_nominal_of_ltyp typ
                         | None -> None)
                       d_args)
            | None -> None))
  in
  let is_defined name arity = Hashtbl.mem st.defined (name, arity) in
  let is_param name arity = Hashtbl.mem st.params (name, arity) in
  (* Variables inside a non-pkh compound still flow (destructuring);
     the compound itself carries no width claim. *)
  let rec collect_compound_vars node (term : term located) =
    match term.node with
    | Variable var -> add_place var node
    | Compound { arguments; _ } -> List.iter (collect_compound_vars node) arguments
    | _ -> ()
  in
  let process_defined_arg pred arity position (argument : term located) =
    let node = slot_id (pred, arity, position) in
    match argument.node with
    | Variable var -> add_place var node
    | Compound { name; _ } when not (String.equal name.node "pkh") ->
        collect_compound_vars node argument
    | _ ->
        attach_literal K_slot node argument None;
        collect_compound_vars node argument
  in
  let process_call_args pred arity (args : term located list) =
    match signature_nominals pred arity with
    | Some nominals -> (
        match List.combine args nominals with
        | combined ->
            List.iteri
              (fun position (argument, nominal) ->
                let node = slot_id (pred, arity, position) in
                (match nominal with
                | Some nominal ->
                    mark_seed node nominal
                      (Printf.sprintf "`%s/%d` position %d" pred arity (position + 1))
                | None -> ());
                (* R31 B2: a policy position seeds the policy table too. *)
                (if is_policy_position pred arity position then
                   mark_policy_seed node
                     (Printf.sprintf "`%s/%d` position %d (minting policy)" pred arity
                        (position + 1)));
                (* The walk validates (or decodes) every literal but
                   atoms at a seeded position, so only atoms attach
                   here; other literals attach only at unseeded
                   positions (k4: a decoded string must not be
                   re-judged raw). *)
                (match argument.node with
                | Variable var -> add_place var node
                | Compound { name; _ } when not (String.equal name.node "pkh") ->
                    collect_compound_vars node argument
                | Atom _ -> attach_literal K_slot node argument None
                | _ -> collect_compound_vars node argument))
              combined
        | exception Invalid_argument _ -> ())
    | None ->
        if is_param pred arity then
          (* A param without declared argument types: positions type by
             use (R4-P1); literals attach to the bare slot. *)
          List.iteri (process_defined_arg pred arity) args
        else if is_defined pred arity then
          List.iteri (process_defined_arg pred arity) args
        else ()
  in
  (* One goal: calls join their arguments, `=` joins/unifies its
     sides, aggregates and negations join their inner calls.
     Comparisons bind nothing and move no values. *)
  let process_goal clause_id = function
    | G_call atom -> process_call_args atom.node.predicate.node (List.length atom.node.arguments) atom.node.arguments
    | G_equal { left; right; _ } -> (
        (* A per-goal bridge node: the two sides share one value in
           this clause only. A literal side attaches to the bridge,
           so it is judged exactly when the variable side joins a
           seeded position. A `=`-bridge attachment records its
           variable side, so the judge can tell comparing the whole
           record from comparing an extracted field. *)
        match (left.node, right.node) with
        | Variable left_var, Variable right_var
          when (not (String.equal left_var "_"))
               && not (String.equal right_var "_") ->
            let node = fresh_node () in
            add_place left_var node;
            add_place right_var node
        | Variable var, _ when not (String.equal var "_") -> (
            let node = fresh_node () in
            add_place var node;
            match right.node with
            | Variable _ -> ()
            | _ -> attach_literal K_eq_bridge node right (Some (clause_id, var)))
        | _, Variable var when not (String.equal var "_") -> (
            let node = fresh_node () in
            add_place var node;
            match left.node with
            | Variable _ -> ()
            | _ -> attach_literal K_eq_bridge node left (Some (clause_id, var)))
        | _ -> ())
    | G_aggregate aggregate ->
        process_call_args aggregate.inner.node.predicate.node
          (List.length aggregate.inner.node.arguments)
          aggregate.inner.node.arguments
    | G_not negation ->
        process_call_args negation.inner.node.predicate.node
          (List.length negation.inner.node.arguments)
          negation.inner.node.arguments
    | G_compare _ -> ()
  in
  (* One clause: head arguments join their slots (literals attach,
     slots seed from the declared signature), body goals join through
     shared variables. *)
  (* R30 (review r28 B1): the entry head is the script context, and
     every scalar it binds — the minting policy, a spending outref
     txid, and the rest — is a width seed at its schema field type,
     exactly like a body slot. A valid spelling then decodes to the
     same bytes on every route; any other known width refuses
     (CLOG-E3014). Whole-record binders (the outref itself,
     credentials, voter, proposal, the tx info) seed with their
     record nominal so a string joined to them refuses (N1: a record
     compared against a string can never match). The walk mirrors
     [Locked_heads.walk_entry_context] structurally but never fails:
     genuine shape errors stay with the entry walk (E3007), which
     keeps precedence. *)
  let rec seed_entry_term ?(is_policy = false) pred arity expected (term : term located) =
    let description =
      Printf.sprintf "`%s/%d` entry head" pred arity
    in
    match term.node with
    | Variable var -> (
        if not (String.equal var "_") then
          let node = fresh_node () in
          (* R31 B2: the minting-script field binds the policy: the
             nominal seed stays `currency_symbol` (shared with value
             positions) and the node joins the policy table. *)
          (if is_policy then
             mark_policy_seed node
               (Printf.sprintf "`%s/%d` entry head (minting policy)" pred arity));
          (match seed_nominal_of_ltyp (Locked_schema.ltyp_of_styp expected) with
          | Some nominal -> mark_seed node nominal description
          | None -> (
              (* R30 N1: whole-record binders (the outref itself,
                 credentials, the tx info) seed with their record
                 nominal, and so do always-Constr opaque binders
                 (voter, certificate, proposal): neither can ever be
                 bytes, so a joined string refuses. `datum` and the
                 redeemer stay bytes-capable (G6: an inline datum or
                 redeemer may be raw bytes) and never seed. *)
              let opaque_name =
                match expected with
                | Locked_schema.SNamed "datum"
                | Locked_schema.SNamed "redeemer" ->
                    None
                | Locked_schema.SNamed name -> Some name
                | Locked_schema.SApp (name, _) -> Some name
                | _ -> None
              in
              (match opaque_name with
              | Some name -> mark_seed node name description
              | None -> ())));
          add_place var node)
    | Compound { name; arguments; _ } -> (
        let found = List.length arguments in
        match Locked_schema.find_constructor st.schema_env name.node found with
        | Some decl -> (
            let fields =
              match Locked_schema.instantiate_fields decl expected with
              | Some fields -> fields
              | None -> decl.Locked_schema.field_types
            in
            (match List.combine arguments fields with
            | combined ->
                (* R31 B2: the minting-script constructor's field is the
                   policy, wherever the entry pattern nests it. *)
                let field_is_policy = String.equal name.node "minting_script" in
                List.iter
                  (fun (argument, field) ->
                    seed_entry_term ~is_policy:field_is_policy pred arity field argument)
                  combined
            | exception Invalid_argument _ ->
                List.iter (collect_compound_vars (fresh_node ())) arguments))
        | None -> List.iter (collect_compound_vars (fresh_node ())) arguments)
    | _ -> ()
  in
  let process_clause is_entry pred arity (clause : locked_clause) =
    Hashtbl.clear places;
    let clause_id = (clause.span.start_pos.line, clause.span.start_pos.column) in
    (if is_entry then
       match clause.head.node.arguments with
       | [ argument ] ->
           seed_entry_term pred arity (Locked_schema.SNamed "script_context") argument
       | _ -> ()
     else
       let nominals =
         match signature_nominals pred arity with
         | Some nominals -> nominals
         | None -> []
       in
       List.iteri
         (fun position argument ->
           let node = slot_id (pred, arity, position) in
           (match List.nth_opt nominals position with
           | Some (Some nominal) ->
               mark_seed node nominal
                 (Printf.sprintf "`%s/%d` head position %d" pred arity (position + 1))
           | _ -> ());
           (match argument.node with
           | Variable var -> add_place var node
           | Compound { name; _ } when not (String.equal name.node "pkh") ->
               collect_compound_vars node argument
           | Atom _ ->
               attach_literal K_slot node argument None
           | _ ->
               (* A seeded head position is walk-validated (decoded),
                  so its other literals never attach (k4); unseeded
                  literals attach for the late judge. *)
               (match List.nth_opt nominals position with
               | Some (Some _) -> ()
               | _ -> attach_literal K_slot node argument None);
               collect_compound_vars node argument))
         clause.head.node.arguments);
    List.iter (process_goal clause_id) clause.body;
    record_var_places clause_id;
    (* Union every place each variable touches. *)
    Hashtbl.iter
      (fun _ nodes ->
        match nodes with
        | [] | [ _ ] -> ()
        | first :: rest -> List.iter (union first) rest)
      places
  in
  let entry_name, entry_arity =
    match st.entry with
    | Some entry -> (entry.iname, entry.iarity)
    | None -> ("", -1)
  in
  Hashtbl.iter
    (fun (pred, arity) clauses ->
      let is_entry = String.equal pred entry_name && arity = entry_arity in
      List.iter (process_clause is_entry pred arity) clauses)
    st.defined;
  (* The distinct seed nominals of one union set, sorted for
     determinism. *)
  let set_nominals node =
    List.sort_uniq String.compare
      (List.filter_map
         (fun (seed_node, nominal, _) ->
           if find seed_node = find node then Some nominal else None)
         !seeds)
  in
  (* The sink description for a refusal: the lexicographically first
     seed carrying the failing nominal (r24's rule), else the class
     fallback. *)
  let sink_for node nominal =
    let root = find node in
    let candidates =
      List.filter_map
        (fun (seed_node, seed_nominal, description) ->
          if find seed_node = root && String.equal seed_nominal nominal then
            Some description
          else None)
        !seeds
    in
    match List.sort String.compare candidates with
    | first :: _ -> first
    | [] -> (
        match width_class_of_nominal nominal with
        | Some cls -> Printf.sprintf "a %s position" (string_of_width_class cls)
        | None -> "a width position")
  in
  (* Eager decode decisions: every named slot and every clause-local
     variable resolves to the first width seed nominal of its set, when
     the set holds any. Classless entry-head seeds (records,
     always-Constr opaque binders) never decode: they only feed the
     late judge, so a set joining one width slot with a record binder
     still decodes the width literal (destructure-then-test), while the
     judge still sees the record join. R31 (review r30 B1): a set
     reaching two width classes decodes by the literal's own form too.
     That is sound because the late judge checks the literal against
     EVERY class the set reaches and refuses located when any class
     can never match — and any two classes that both accept one
     spelling decode it to the same bytes (56-hex is 28 bytes for both
     the script hash and the currency symbol; 64-hex is 32 bytes for
     both the txid and the token name). *)
  let width_nominals nominals =
    List.filter
      (fun nominal -> width_class_of_nominal nominal <> None)
      nominals
  in
  let decisions =
    let slot_nominal = Hashtbl.create 16 in
    Hashtbl.iter
      (fun node key ->
        match width_nominals (set_nominals node) with
        | first :: _ -> Hashtbl.replace slot_nominal key first
        | [] -> ())
      slot_names;
    let var_nominal = Hashtbl.create 16 in
    Hashtbl.iter
      (fun (clause_id, var) nodes ->
        let nominals =
          width_nominals
            (List.sort_uniq String.compare
               (List.concat_map
                  (fun node ->
                    List.filter_map
                      (fun (seed_node, nominal, _) ->
                        if find seed_node = find node then Some nominal else None)
                      !seeds)
                  nodes))
        in
        (match nominals with
        | first :: _ -> Hashtbl.replace var_nominal (clause_id, var) first
        | [] -> ()))
      var_places;
    { slot_nominal; var_nominal }
  in
  (* The refusals of one attachment: the payment-key arm keeps r24's
     codes and texts verbatim; every other fixed-width class refuses
     with CLOG-E3014. A set's seeds must all accept the literal. R31
     B2: a set holding a policy seed refuses the empty spelling, which
     is Ada and can never be a 28-byte minting policy. *)
  let judge_attachment (node, term, span, kind, var_side) =
    (* R31 (review r30 B3): the `=`-bound variable is compared whole.
       Refuse when that variable is directly placed at an
       entry-head record/opaque binder node — comparing the whole
       record against a string can never match. A variable that only
       reaches the record through multi-hop unions (e.g. an extracted
       field through a destructuring helper) is judged by the width
       nominals alone, so field tests keep compiling. *)
    let var_direct_classless (clause_id, var) =
      let direct =
        Hashtbl.find_opt var_places (clause_id, var)
        |> Option.value ~default:[]
      in
      List.exists
        (fun placed ->
          List.exists
            (fun (seed_node, nominal, _) ->
              seed_node = placed
              && width_class_of_nominal nominal = None
              && (not (String.equal nominal "datum"))
              && not (String.equal nominal "redeemer"))
            !seeds)
        direct
    in
    let slot_text =
      match Hashtbl.find_opt slot_names node with
      | Some (pred, arity, position) ->
          Printf.sprintf "`%s/%d` position %d" pred arity (position + 1)
      | None -> "The joined value"
    in
    let nominals = set_nominals node in
    (* R31 B2: the set-level policy refusal fires before the
       per-nominal verdicts: the empty spelling is Ada wherever the
       `currency_symbol` nominal reaches, but a set holding a policy
       seed can never match it. *)
    let policy_refusal =
      match term.node with
      | String_literal "" when set_has_policy node ->
          let sinks =
            List.sort String.compare
              (List.filter_map
                 (fun (seed_node, description) ->
                   if find seed_node = find node then Some description else None)
                 !policy_seeds)
          in
          let sink =
            match sinks with
            | first :: _ -> first
            | [] -> "a minting-policy position"
          in
          [
            {
              wr_span = span;
              wr_code = "CLOG-E3014";
              wr_message =
                Printf.sprintf
                  "%s joins minting-policy position %s but carries the empty string: the \
                   empty spelling is Ada, and a minting policy is always 28 bytes \
                   (ADDENDUM 12(1))"
                  slot_text sink;
            };
          ]
      | _ -> []
    in
    policy_refusal
    @ List.filter_map
      (fun nominal ->
        if String.equal nominal "payment_key_hash" then
          match pkh_problem term with
          | None -> None
          | Some (description, true) ->
              Some
                {
                  wr_span = span;
                  wr_code = "CLOG-E3012";
                  wr_message =
                    Printf.sprintf
                      "%s joins payment-key position %s but carries %s: a key \
                       position takes only pkh('<56 hex>') or a declared key \
                       variable (FAM-2/LD-D4)"
                      slot_text
                      (sink_for node nominal)
                      description;
                }
          | Some (description, false) ->
              Some
                {
                  wr_span = span;
                  wr_code = "CLOG-E3011";
                  wr_message =
                    Printf.sprintf
                      "%s joins payment-key position %s but carries %s: a payment-key \
                       position takes only pkh('<56 hex>') (exactly 56 hexadecimal \
                       characters, 28 bytes; FAM-2/LD-D4)"
                      slot_text
                      (sink_for node nominal)
                      description;
                }
        else
          match width_class_of_nominal nominal with
          | None -> (
              (* R30 (review r28 N1): a whole-record or always-Constr
                 opaque binder joined to a string is a dead check of
                 the same class — neither can ever be bytes, so the
                 comparison can never match. Classless seeds come
                 only from the entry-head seeder, which never seeds
                 the bytes-capable `datum`/redeemer positions (G6).
                 R31 (review r30 B3): the verdict is keyed on how the
                 literal reached the set. A `=`-bound literal compares
                 the WHOLE value, so it refuses when its own variable
                 is directly placed at a classless binder node — even
                 when a field-extracting helper puts a width nominal in
                 the same set. A slot literal (fact, head, call argument) keeps
                 the quiet exemption: a width nominal accepting it is a
                 legitimate destructure-then-test (e.g. the outref's
                 txid through a declared helper head), where the record
                 join is containment, not equality. *)
              match term.node with
              | String_literal value
                when not
                       (String.equal nominal "datum"
                       || String.equal nominal "redeemer")
                     && (match kind, var_side with
                        | K_eq_bridge, Some var_key ->
                            var_direct_classless var_key
                        | K_eq_bridge, None -> true
                        | K_slot, _ ->
                            not
                              (List.exists
                                 (fun other ->
                                   match width_class_of_nominal other with
                                   | Some cls -> width_spelling_ok cls value
                                   | None -> false)
                                 nominals)) ->
                  let kind_name =
                    if Locked_schema.is_record_head st.schema_env nominal then
                      "record"
                    else "opaque ledger value"
                  in
                  Some
                    {
                      wr_span = span;
                      wr_code = "CLOG-E3014";
                      wr_message =
                        Printf.sprintf
                          "%s joins %s position %s but carries string \"%s\" (%s): a %s compared against a string can never match (ADDENDUM 12(1))"
                          slot_text kind_name
                          (sink_for node nominal)
                          (shorten value) (hex_width_text value) kind_name;
                    }
              | _ -> None)
          | Some cls -> (
              match width_problem nominal term with
              | None -> None
              | Some description ->
                  let cls_name = string_of_width_class cls in
                  Some
                    {
                      wr_span = span;
                      wr_code = "CLOG-E3014";
                      wr_message =
                        Printf.sprintf
                          "%s joins %s position %s but carries %s: a %s position takes \
                           only %s (ADDENDUM 12(1), ADDENDUM 12(8): a fixed-width \
                           ledger field compared against known bytes of another \
                           width can never match)"
                          slot_text cls_name
                          (sink_for node nominal)
                          description cls_name
                          (width_expectation cls);
                    }))
      nominals
  in
  let refusals = List.concat_map judge_attachment !attachments in
  (* First refusal in source order; a payment-key refusal wins a span
     tie (r24's domain). *)
  let compare_refusal left right =
    match
      compare
        (left.wr_span.start_pos.line, left.wr_span.start_pos.column)
        (right.wr_span.start_pos.line, right.wr_span.start_pos.column)
    with
    | 0 ->
        compare
          (if String.equal left.wr_code "CLOG-E3014" then 1 else 0)
          (if String.equal right.wr_code "CLOG-E3014" then 1 else 0)
    | n -> n
  in
  let ordered = List.sort compare_refusal refusals in
  (decisions, ordered)

(* R28: the late width judge. Reports the analysis's first refusal. *)
let check_width_slots (st : check_state) : (unit, locked_error) result =
  let _, refusals = analyze_width_slots st in
  match refusals with
  | [] -> Ok ()
  | refusal :: _ -> Error (err refusal.wr_code refusal.wr_span refusal.wr_message)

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
          || Hashtbl.mem st.params (relation.iname, relation.iarity)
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
        | None when Hashtbl.mem st.params (relation.iname, relation.iarity) -> (
            (* R4-P1 (CLG-28, lane 91 r9): a deployment fact carries its
               value type here, without a `:- predicate` declaration. The
               lowerer decodes the sidecar Data to this type at the call. *)
            let key = (relation.iname, relation.iarity) in
            let slots =
              match Hashtbl.find_opt st.param_args key with
              | Some slots -> slots
              | None ->
                  let slots = Array.make relation.iarity None in
                  Hashtbl.replace st.param_args key slots;
                  slots
            in
            if index < 1 || index > Array.length slots then
              Error
                (err "CLOG-E3006" span
                   (Printf.sprintf "argument index %d out of range for `%s` (arity %d)" index
                      (indicator_string relation)
                      (Array.length slots)))
            else (
              match slots.(index - 1) with
              | Some _ ->
                  Error
                    (err "CLOG-E3006" span
                       (Printf.sprintf "duplicate argument declaration at position %d for `%s`"
                          index (indicator_string relation)))
              | None ->
                  slots.(index - 1) <- Some (typ, mode, span);
                  Ok ()))
        | None ->
            Error
              (err "CLOG-E3006" relation.ispan
                 (Printf.sprintf
                    "argument directive for undeclared relation `%s`: declare it with `:- predicate(%s/%d).` or `:- param(%s/%d).` first"
                    relation.iname relation.iname relation.iarity relation.iname
                    relation.iarity))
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
        if Hashtbl.mem st.params (relation.iname, relation.iarity) then
          Error
            (err "CLOG-E3006" span
               (Printf.sprintf
                  "determinism directive for deployment fact `%s`: a deployment fact is semidet by construction (one sidecar value); drop the directive"
                  (indicator_string relation)))
        else (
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
                Ok ())))
    | Some (D_primitive { relation; builtin; span }) -> (
        (* G7 (lane 91): wire a locally declared relation to a builtin.
           The wiring needs complete predicate/argument/determinism
           declarations (a half-declared wiring would silently miswire
           modes), no source clauses (a relation has clauses or a
           primitive, never both — the library schema invariant), a
           known builtin (E3015), and a matching arity (E3017, against
           the table in Locked_primitive). Library names cannot collide
           by construction: predicate declarations refuse imported
           names (CLG-06, deferred). *)
        let key = (relation.iname, relation.iarity) in
        match IndicatorMap.find_opt key st.declarations with
        | None ->
            Error
              (err "CLOG-E3006" relation.ispan
                 (Printf.sprintf
                    "primitive directive for undeclared relation `%s`: declare it with `:- \
                     predicate(%s/%d).` first (G7)"
                    relation.iname relation.iname relation.iarity))
        | Some declaration -> (
            let complete =
              declaration.d_det <> None
              && Array.length declaration.d_args = relation.iarity
              && Array.for_all
                   (fun slot -> slot <> None)
                   declaration.d_args
            in
            if not complete then
              Error
                (err "CLOG-E3006" span
                   (Printf.sprintf
                      "primitive-wired relation `%s` needs complete predicate/argument/determinism \
                       declarations (G7: every position typed, determinism declared)"
                      (indicator_string relation)))
            else if Hashtbl.mem st.user_primitives key then
              Error
                (err "CLOG-E3006" span
                   (Printf.sprintf "duplicate primitive wiring for `%s` (G7)"
                      (indicator_string relation)))
            else if Hashtbl.mem st.defined key then
              Error
                (err "CLOG-E3015" span
                   (Printf.sprintf
                      "relation `%s` has source clauses and a `:- primitive` wiring: a relation has \
                       clauses or a primitive, never both (G7)"
                      (indicator_string relation)))
            else
              match Locked_primitive.of_string builtin with
              | None ->
                  Error
                    (err "CLOG-E3015" span
                       (Printf.sprintf
                          "unknown builtin `%s` in `:- primitive(%s, %s).` (G7: the wired builtins \
                           are %s)"
                          builtin (indicator_string relation) builtin
                          (String.concat ", "
                             (List.map Locked_primitive.to_string Locked_primitive.all))))
              | Some primitive ->
                  if Locked_primitive.arity primitive <> relation.iarity then
                    Error
                      (err "CLOG-E3017" span
                         (Printf.sprintf
                            "primitive wiring `:- primitive(%s, %s).` mismatches the builtin arity: \
                             `%s` lowers %d arguments (G7)"
                            (indicator_string relation) builtin builtin
                            (Locked_primitive.arity primitive)))
                  else (
                    Hashtbl.replace st.user_primitives key (builtin, span);
                    Ok ())))
    | Some (D_param { relation; span }) -> (
        (* R4-P1 (CLG-28): the declared deployment fact. Same
           reservation/re-declaration law as predicate declarations
           (CLOG-E3006 class), plus the unary law enforced at parse; a param
           must not also be predicate-declared — one declaration per
           relation, one source of truth. The reserved/imported-name
           refusals need the resolved imports (EP-F1 M1), so they run
           after the schema loads ([check_deferred_param_names]). *)
        if String.equal relation.iname "ctx" then
          Error
            (err "CLOG-E3006" span
               "deployment fact may not be named `ctx` (the name is the script-context binder on the locked lowering)")
        else if
          Hashtbl.mem st.params (relation.iname, relation.iarity)
          || IndicatorMap.mem (relation.iname, relation.iarity) st.declarations
          || Hashtbl.mem st.defined (relation.iname, relation.iarity)
        then
          Error
            (err "CLOG-E3022" span
               (Printf.sprintf
                  "duplicate declaration for deployment fact `%s` (a relation is \
                   declared once — as `:- param(%s/1).` or by a predicate/argument \
                   declaration, never both)"
                  (indicator_string relation)
                  relation.iname))
        else (
          Hashtbl.replace st.params (relation.iname, relation.iarity) span;
          Ok ()))
    | Some (D_unchecked _) -> Ok ()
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
            let* () =
              (* R4-P1 (CLG-28, SUB-PARAM-1): a deployment fact is extended
                 BY DEPLOYMENT (the sidecar value applied at compile time);
                 a source clause for it would fabricate the value — the
                 CLOG-19.3 DON'T class and the FAM-2 placeholder-mutation
                 failure. The relation stays clauseless in source. *)
              if Hashtbl.mem st.params (head_name, List.length clause.head.node.arguments)
              then
                Error
                  (err "CLOG-E3023" clause.head.node.predicate.span
                     (Printf.sprintf
                        "deployment fact `%s` takes its value from the deployment \
                         sidecar (SUB-PARAM-1); no source clause may define it"
                        head_name))
              else Ok ()
            in
            let key =
              (head_name, List.length clause.head.node.arguments)
            in
            if Hashtbl.mem st.user_primitives key then
              Error
                (err "CLOG-E3015" clause.head.node.predicate.span
                   (Printf.sprintf
                      "relation `%s/%d` has a `:- primitive` wiring and a source clause: a relation \
                       has clauses or a primitive, never both (G7)"
                      head_name (List.length clause.head.node.arguments)))
            else
              let existing =
                match Hashtbl.find_opt st.defined key with
                | Some clauses -> clauses
                | None -> []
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

(* R4-P1 (CLG-28) on the EP-F1 library: the deferred half of `:- param/1`
   checking, by the same rule as the predicate half. Reserved and imported
   names are refused in source order, once the schema has loaded. *)
let check_deferred_param_names (st : check_state) items : (unit, locked_error) result =
  List.fold_left
    (fun result item ->
      match (result, item) with
      | (Error _ as error), _ -> error
      | Ok (), { directive = Some (D_param { relation; _ }); _ } ->
          if reserved_builtin_name relation.iname || is_schema_constructor st relation.iname
          then
            Error
              (err "CLOG-E3022" relation.ispan
                 (Printf.sprintf
                    "param `%s` is reserved and cannot be declared (aggregate/arithmetic \
                     builtins and schema constructors are not user-declarable)"
                    relation.iname))
          else if imported_signature st relation.iname <> None then
            Error
              (err "CLOG-E3022" relation.ispan
                 (Printf.sprintf
                    "param `%s` is an imported `cardano_plutus_v3` relation and cannot be \
                     re-declared as a deployment fact (CLG-06)"
                    relation.iname))
          else Ok ()
      | Ok (), _ -> Ok ())
    (Ok ()) items

(* LD-D3 (lane 91): a det/semidet user predicate whose clauses can both
   succeed is a located refusal. Two clauses can both succeed unless
   their heads are provably disjoint: different constructors, different
   arities, or a differing ground value (integer, string, or atom) at
   some argument position, recursed structurally. Variables and
   cross-kind patterns may overlap, so they never prove disjointness.
   Library relations are trusted (the library's own overlapping
   semidet predicates, e.g. own_script_hash/1 over the three
   purposes, are reviewed with the schema); only module clauses are
   checked. A single clause with a disjunctive body stays the author's
   duty: the check fires on clause overlap, not body solutions.
   Negation-complementary pairs are provably exclusive (see
   exclusive_by_negation): identical heads plus a goal one clause
   requires positively and the other requires negated. Comparisons,
   `=` goals and aggregates are not analysed, and alpha-variants
   (same shape, renamed variables) still refuse: rename to identical
   heads or declare multi/nondet. *)
let rec patterns_disjoint (t1 : Syntax.term) (t2 : Syntax.term) : bool =
  match (t1, t2) with
  | Syntax.Compound c1, Syntax.Compound c2 ->
      (not (String.equal c1.name.node c2.name.node))
      || List.length c1.arguments <> List.length c2.arguments
      || List.exists2
           (fun (a1 : Syntax.term Syntax.located)
                (a2 : Syntax.term Syntax.located) ->
             patterns_disjoint a1.node a2.node)
           c1.arguments c2.arguments
  | Syntax.Integer_literal i1, Syntax.Integer_literal i2 -> Z.compare i1 i2 <> 0
  | Syntax.String_literal s1, Syntax.String_literal s2 -> not (String.equal s1 s2)
  | Syntax.Atom a1, Syntax.Atom a2 -> not (String.equal a1 a2)
  | Syntax.Variable _, _ | _, Syntax.Variable _ -> false
  | _ -> false

let heads_disjoint (h1 : Syntax.atom) (h2 : Syntax.atom) : bool =
  let args1 = h1.arguments in
  let args2 = h2.arguments in
  List.length args1 <> List.length args2
  || List.exists2
       (fun (a1 : Syntax.term Syntax.located)
            (a2 : Syntax.term Syntax.located) ->
         patterns_disjoint a1.node a2.node)
       args1 args2

(* Structural equality on terms/atoms, ignoring spans. Variables
   compare by name, so clauses that spell the same variables compare
   equal; alpha-variants do not. *)
let rec terms_equal (t1 : Syntax.term) (t2 : Syntax.term) : bool =
  match (t1, t2) with
  | Syntax.Atom a1, Syntax.Atom a2 -> String.equal a1 a2
  | Syntax.Variable v1, Syntax.Variable v2 -> String.equal v1 v2
  | Syntax.Integer_literal i1, Syntax.Integer_literal i2 ->
      Z.compare i1 i2 = 0
  | Syntax.String_literal s1, Syntax.String_literal s2 ->
      String.equal s1 s2
  | Syntax.Compound c1, Syntax.Compound c2 ->
      String.equal c1.name.node c2.name.node
      && List.length c1.arguments = List.length c2.arguments
      && List.for_all2
           (fun (a1 : Syntax.term Syntax.located)
                (a2 : Syntax.term Syntax.located) ->
             terms_equal a1.node a2.node)
           c1.arguments c2.arguments
  | _ -> false

let atoms_equal (a1 : Syntax.atom) (a2 : Syntax.atom) : bool =
  String.equal a1.predicate.node a2.predicate.node
  && List.length a1.arguments = List.length a2.arguments
  && List.for_all2
       (fun (x1 : Syntax.term Syntax.located)
            (x2 : Syntax.term Syntax.located) -> terms_equal x1.node x2.node)
       a1.arguments a2.arguments

(* LD-D3 exemption (lane 91, r3): a pair with identical heads is still
   exclusive when some goal occurs positively in one clause body and
   negated in the other (structurally equal atoms). Under identical
   head bindings the goal cannot both succeed and fail, so the two
   clauses cannot both succeed — e.g. `ok(Tx,K) :- tx_signer(Tx,K).`
   against `ok(Tx,K) :- not(tx_signer(Tx,K)).`. Identical heads are
   required: with different head patterns the same variable names
   could bind different values in each clause, and the two
   occurrences would not evaluate identically. Only direct call /
   negation pairs qualify. *)
let exclusive_by_negation (c1 : locked_clause) (c2 : locked_clause) : bool =
  if not (atoms_equal c1.head.node c2.head.node) then false
  else
    let positives body =
      List.filter_map
        (fun goal ->
          match goal with G_call atom -> Some atom.node | _ -> None)
        body
    in
    let negatives body =
      List.filter_map
        (fun goal ->
          match goal with
          | G_not negation -> Some negation.inner.node
          | _ -> None)
        body
    in
    let pos1 = positives c1.body in
    let neg1 = negatives c1.body in
    let pos2 = positives c2.body in
    let neg2 = negatives c2.body in
    List.exists (fun p -> List.exists (atoms_equal p) neg2) pos1
    || List.exists (fun p -> List.exists (atoms_equal p) neg1) pos2

let check_determinism_overlap (st : check_state) : (unit, locked_error) result =
  let check_one (name, arity) (clauses : locked_clause list) =
    match IndicatorMap.find_opt (name, arity) st.declarations with
    | Some declaration -> (
        match declaration.d_det with
        | Some ((LDet | LSemidet), _) -> (
            let rec pairs = function
              | [] -> Ok ()
              | first :: rest -> (
                  match
                    List.find_opt
                      (fun other ->
                        (not
                           (heads_disjoint first.head.node
                              other.head.node))
                        && not (exclusive_by_negation first other))
                      rest
                  with
                  | None -> pairs rest
                  | Some other ->
                      Error
                        (err "CLOG-E3077" other.head.span
                           (Printf.sprintf
                              "det/semidet relation `%s/%d` has clauses that can both succeed (LD-D3: overlapping heads); split the heads into disjoint constructors, merge into one clause, or declare multi/nondet"
                              name arity)))
            in
            pairs clauses)
        | _ -> Ok ())
    | None -> Ok ()
  in
  Hashtbl.fold
    (fun key clauses acc ->
      match acc with
      | Error _ -> acc
      | Ok () -> if List.length clauses < 2 then Ok () else check_one key clauses)
    st.defined (Ok ())

(* B4/N6 (lane 91 r7): a declared relation with no clauses that is called
   in a rule body is a program defect, not a false leg. A
   `:- predicate(p/n).` declaration with no clauses anywhere (no local
   clause, no library clause, no primitive wiring, no deployment fact)
   that is called plain, negated or aggregated is refused at the first
   use site. Imported relations, deployment facts, primitive wirings
   and never-called declarations are untouched. *)
let check_no_empty_called (st : check_state) : (unit, locked_error) result =
  let uses : (string * int, Syntax.span list) Hashtbl.t = Hashtbl.create 16 in
  let record name arity span =
    Hashtbl.replace uses (name, arity)
      (span :: Option.value ~default:[] (Hashtbl.find_opt uses (name, arity)))
  in
  Hashtbl.iter
    (fun _key (clauses : locked_clause list) ->
      List.iter
        (fun clause ->
          List.iter
            (fun goal ->
              match goal with
              | G_call atom ->
                  record atom.node.predicate.node
                    (List.length atom.node.arguments)
                    atom.span
              | G_not negation ->
                  let inner = negation.inner.node in
                  record inner.predicate.node
                    (List.length inner.arguments)
                    negation.inner.span
              | G_aggregate aggregate ->
                  let inner = aggregate.inner.node in
                  record inner.predicate.node
                    (List.length inner.arguments)
                    aggregate.inner.span
              | G_compare _ | G_equal _ -> ())
            clause.body)
        clauses)
    st.defined;
  let earlier left right =
    let lpos = left.Syntax.start_pos in
    let rpos = right.Syntax.start_pos in
    if lpos.Syntax.line <> rpos.Syntax.line then
      compare lpos.Syntax.line rpos.Syntax.line
    else compare lpos.Syntax.column rpos.Syntax.column
  in
  IndicatorMap.fold
    (fun (name, arity) _declaration acc ->
      match acc with
      | Error _ -> acc
      | Ok () ->
          if Hashtbl.mem st.defined (name, arity)
             || Hashtbl.mem st.library_defined (name, arity)
             || Hashtbl.mem st.user_primitives (name, arity)
             || Hashtbl.mem st.params (name, arity)
             || imported_signature st name <> None
          then Ok ()
          else (
            match Hashtbl.find_opt uses (name, arity) with
            | None -> Ok ()
            | Some spans -> (
                match List.sort earlier spans with
                | [] -> Ok ()
                | first :: _ ->
                    Error
                      (err "CLOG-E3013" first
                         (Printf.sprintf
                            "declared relation `%s/%d` has no clauses but is called in this module (a declared helper with no clauses fails every leg it guards; add the missing clauses or drop the declaration; use :- param(p/n) for a deployment value whose value arrives from the deployment sidecar)"
                            name arity)))))
    st.declarations (Ok ())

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
              | G_compare _ | G_equal _ -> ()
              (* L2a: a counted goal walks its relation — the bound is used. *)
              | G_aggregate aggregate ->
                  Hashtbl.replace used aggregate.inner.node.predicate.node true
              (* EP-F1 M4: a negated goal walks its relation too. *)
              | G_not negation ->
                  Hashtbl.replace used negation.inner.node.predicate.node true)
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
(* EP-F1 M3: [is_local] decides which callee names are graph nodes.
   User code treats imported relations (including library-defined ones)
   as leaves; the library's own check treats its defined relations as
   nodes, so library recursion is caught too. *)
let check_no_recursion ?(is_local : (check_state -> string -> int -> bool) option)
    (st : check_state) : (unit, locked_error) result =
  let is_local =
    match is_local with
    | Some test -> test
    | None ->
        fun st name arity ->
          imported_signature st name = None && Hashtbl.mem st.defined (name, arity)
  in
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
                    if is_local st cname carity then Some ((cname, carity), atom.span)
                    else None
                | G_compare _ | G_equal _ -> None
                (* L2a: a counted goal is a call edge in the dependency
                   graph — an aggregate over a (transitively) recursive
                   relation stays outside the locked surface. *)
                | G_aggregate aggregate ->
                    let cname = aggregate.inner.node.predicate.node in
                    let carity = List.length aggregate.inner.node.arguments in
                    if is_local st cname carity then
                      Some ((cname, carity), aggregate.inner.span)
                    else None
                (* EP-F1 M4: a negated goal is a call edge too — negation
                   over a (transitively) recursive relation stays outside. *)
                | G_not negation ->
                    let cname = negation.inner.node.predicate.node in
                    let carity = List.length negation.inner.node.arguments in
                    if is_local st cname carity then
                      Some ((cname, carity), negation.inner.span)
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

(* EP-F1 M3: check the resolved imports' library clauses with the same
   walk as user helpers, in an isolated state: library declarations
   convert 1:1 from the schema, library bodies resolve only to schema
   relations and library clauses, and pins stay inside the library.
   Returns the typed clauses grouped by relation, and the raw clauses
   grouped the same way (for the user's aggregate-boundary check). *)
let check_library_clauses ~filename (schema_env : Locked_schema.env) =
  let grouped : (string * int, clause list) Hashtbl.t = Hashtbl.create 32 in
  List.iter
    (fun (file : Locked_schema.schema_file) ->
      List.iter
        (fun (clause : clause) ->
          let key =
            (clause.head.node.predicate.node, List.length clause.head.node.arguments)
          in
          let existing =
            match Hashtbl.find_opt grouped key with Some clauses -> clauses | None -> []
          in
          Hashtbl.replace grouped key (existing @ [ clause ]))
        file.clauses)
    schema_env.modules;
  (* The load already proved every declaration complete. Positions carry
     a dummy span: no walk reads declaration spans. *)
  let dummy = Syntax.point_span filename 1 1 in
  let declarations =
    List.fold_left
      (fun acc (file : Locked_schema.schema_file) ->
        List.fold_left
          (fun acc (name, signature) ->
            let arity = List.length signature.Locked_schema.rargs in
            let d_args =
              Array.of_list
                (List.map
                   (fun (typ, mode) ->
                     Some
                       ( Locked_schema.ltyp_of_styp typ,
                         Locked_schema.lmode_of_schema mode,
                         dummy ))
                   signature.Locked_schema.rargs)
            in
            let det = Locked_schema.ldet_of_schema signature.Locked_schema.rdet in
            IndicatorMap.add (name, arity)
              { d_pred_span = dummy; d_args; d_det = Some (det, dummy) }
              acc)
          acc file.relations)
      IndicatorMap.empty schema_env.modules
  in
  let lib =
    { filename;
      module_name = None;
      exports = [];
      imports = [];
      import_spans = [];
      plutus_seen = true;
      entry = None;
      bounds = Hashtbl.create 1;
      declarations;
      predicate_order = [];
      defined = grouped;
      params = Hashtbl.create 4;
      param_args = Hashtbl.create 4;
      width_decision = None;
      user_primitives = Hashtbl.create 4;
      library_defined = grouped;
      schema = { datum_fields = Hashtbl.create 4; relation_params = Hashtbl.create 4 };
      schema_env;
    }
  in
  let calls = ref [] in
  let aggregates = ref [] in
  let* typed =
    Hashtbl.fold
      (fun key clauses result ->
        let* collected = result in
        let* typed =
          List.fold_left
            (fun result clause ->
              let* clauses = result in
              let* typed = check_non_entry_clause lib clause calls aggregates in
              Ok (typed :: clauses))
            (Ok [])
            clauses
        in
        Ok ((key, List.rev typed) :: collected))
      grouped (Ok [])
  in
  let is_local _st name arity = Hashtbl.mem grouped (name, arity) in
  let* () = check_no_recursion ~is_local lib in
  let* () = check_facts lib in
  (* A library pattern over an undeclared constructor is a library bug:
     refuse loudly at load instead of failing per use at compile. *)
  let rec unresolved_span (pattern : Locked_typed.pattern) =
    match pattern with
    | Locked_typed.P_unresolved { ctor; span; _ } -> Some (ctor, span)
    | Locked_typed.P_constr { fields; _ } -> List.find_map unresolved_span fields
    | _ -> None
  in
  let* () =
    List.fold_left
      (fun result ((name, arity), clauses) ->
        let* () = result in
        List.fold_left
          (fun result (clause : Locked_typed.clause) ->
            let* () = result in
            match List.find_map unresolved_span clause.head with
            | None -> Ok ()
            | Some (ctor, span) ->
                Error
                  (err "CLOG-E3100" span
                     (Printf.sprintf
                        "library clause for `%s/%d` uses undeclared constructor `%s`: every library pattern resolves in the schema modules"
                        name arity ctor)))
          (Ok ())
          clauses)
      (Ok ())
      typed
  in
  Ok (typed, grouped)

let check ~filename (source : string) :
    (summary * Locked_typed.program * (string * Syntax.span) list, locked_error) result =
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
            params = Hashtbl.create 4;
            param_args = Hashtbl.create 4;
            width_decision = None;
            user_primitives = Hashtbl.create 4;
            library_defined = Hashtbl.create 16;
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
        (* R28: the width pre-pass runs on the checked directives
           (st.defined, declarations, params are final; clause walks
           have not run). Its decisions let the walks decode valid
           spellings eagerly at untyped positions; its refusals are
           ignored here and reported post-walk by
           [check_width_slots], so walk errors keep precedence. *)
        let pre_decisions, _ = analyze_width_slots st in
        st.width_decision <- Some pre_decisions;
        (* EP-F1 M3: check the library clauses once, up front, and make
           them visible to the aggregate-boundary check. *)
        let* typed_libraries, library_grouped = check_library_clauses ~filename schema_env in
        Hashtbl.iter
          (fun key clauses -> Hashtbl.replace st.library_defined key clauses)
          library_grouped;
        let* () = check_deferred_predicate_names st in
        let* () = check_deferred_param_names st program.items in
        let entry = Option.get st.entry in
        let module_name = Option.get st.module_name in
        let all_calls : (string * int * Syntax.span) list ref = ref [] in
        let all_aggregates : aggregate_goal list ref = ref [] in
        let* typed_helpers =
          Hashtbl.fold
            (fun key clauses result ->
              let* collected = result in
              let name, _arity = key in
              if name = entry.iname then Ok collected
              else
                let* typed =
                  List.fold_left
                    (fun result clause ->
                      let* clauses = result in
                      let* typed = check_non_entry_clause st clause all_calls all_aggregates in
                      Ok (typed :: clauses))
                    (Ok [])
                    clauses
                in
                Ok ((key, List.rev typed) :: collected))
            st.defined (Ok [])
        in
        let* typed_entry =
          (* Zero entry clauses is the CLG-17(b) reject-all posture: the
             exported entry never succeeds, which IS the fail-closed
             rejection path (LD-D1). *)
          match Hashtbl.find_opt st.defined (entry.iname, entry.iarity) with
          | None -> Ok []
          | Some entry_clauses ->
              let* reversed =
                List.fold_left
                  (fun result clause ->
                    let* clauses = result in
                    match clause.head.node.arguments with
                    | [ argument ] ->
                        let env =
                          { var_types = Hashtbl.create 8;
                            var_origins = Hashtbl.create 8;
                            bound = StringSet.empty;
                          }
                        in
                        let* purpose, pattern =
                          Locked_heads.walk_entry_context ~schema_env:st.schema_env
                            ~schema:st.schema env argument
                        in
                        let* body =
                          check_clause_body st env StringSet.empty clause (Some purpose)
                            all_calls all_aggregates
                        in
                        Ok
                          ( Locked_typed.
                              { head_name = entry.iname;
                                head_arity = entry.iarity;
                                head = [ pattern ];
                                body;
                                purpose = Some purpose;
                                span = clause.span;
                              }
                            :: clauses )
                    | _ ->
                        Error
                          (err "CLOG-E3017" clause.head.span
                             (Printf.sprintf "entry clause for `%s` must have exactly one argument"
                                entry.iname)))
                  (Ok [])
                  entry_clauses
              in
              Ok (List.rev reversed)
        in
        let* () = check_exports_defined st in
        let* () = check_traversal_bounds st in
        let* () = check_no_recursion st in
        let* () = check_determinism_overlap st in
        let* () = check_no_empty_called st in
        let* () = check_facts st in
        let* () = check_width_slots st in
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
        (* R4-P1 (CLG-28): params in declaration order. Hashtbl is unordered,
           so order comes from the source items, not the table. *)
        let declared_params =
          List.filter_map
            (function
              | { directive = Some (D_param { relation; _ }); _ } ->
                  Some (Printf.sprintf "%s/%d" relation.iname relation.iarity)
              | _ -> None)
            program.items
        in
        (* The same params with their directive spans, for the summary
           facing (the lowerer reads [typed_params] above). *)
        let param_spans =
          List.filter_map
            (function
              | { directive = Some (D_param { relation; span }); _ } ->
                  Some (Printf.sprintf "%s/%d" relation.iname relation.iarity, span)
              | _ -> None)
            program.items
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
        (* R4-P1 (CLG-28, lane 91 r9): deployment facts in declaration
           order with their directive spans, for the lowerer's leading
           script-parameter binders (same walk as [param_spans], which
           stays the summary-facing rendering). *)
        let typed_params =
          List.filter_map
            (function
              | { directive = Some (D_param { relation; span }); _ } ->
                  Some (relation.iname, span)
              | _ -> None)
            program.items
        in
        (* Lane 91 r12 (N1): every declared deployment fact with its
           resolved position-1 `:- argument` value type, in declaration
           order ([None] when the source declares no argument type).
           `:- param` is unary by parse law, so position 1 is the
           whole value type; the type gate reads this list instead of
           the call-site walk, which missed parameters no clause
           calls. *)
        let typed_param_types =
          List.map
            (fun (name, _span) ->
              let value_type =
                match Hashtbl.find_opt st.param_args (name, 1) with
                | None -> None
                | Some slots when Array.length slots > 0 -> (
                    match slots.(0) with
                    | Some (typ, _mode, _span) -> Some typ
                    | None -> None)
                | Some _ -> None
              in
              (name, value_type))
            typed_params
        in
        let typed_program : Locked_typed.program =
          let loaded =
            List.map
              (fun (file : Locked_schema.schema_file) -> file.Locked_schema.module_name)
              schema_env.Locked_schema.modules
          in
          { module_name;
            entry = (entry.iname, entry.iarity);
            entry_clauses = typed_entry;
            helpers =
              List.sort
                (fun (left, _) (right, _) -> compare left right)
                typed_helpers;
            libraries =
              List.sort
                (fun (left, _) (right, _) -> compare left right)
                typed_libraries;
            (* G7 (lane 91): user wirings, sorted like helpers/libraries. *)
            user_primitives =
              Hashtbl.fold
                (fun key (builtin, _span) acc -> (key, builtin) :: acc)
                st.user_primitives []
              |> List.sort (fun (left, _) (right, _) -> compare left right);
            bounds =
              Hashtbl.fold
                (fun key _bound acc -> key :: acc)
                st.bounds []
              |> List.sort compare;
            imports = st.imports;
            missing_imports =
              List.filter
                (fun (name, _span) -> not (List.mem name loaded))
                st.import_spans;
            unchecked =
              List.filter_map
                (function
                  | { directive = Some (D_unchecked { klass; span }); _ } ->
                      Some (klass, span)
                  | _ -> None)
                program.items;
            params = typed_params;
            param_types = typed_param_types;
          }
        in
        Ok
          ( { module_name;
              exports = List.map indicator_string st.exports;
              imports = st.imports;
              entry = indicator_string entry;
              traversal_bounds = bounds;
              declared_relations = declared;
              declared_params;
              aggregates;
              clauses = clause_count;
              entry_clauses;
              source_fingerprint = Digest.to_hex (Digest.string source);
              library_fingerprint =
                Locked_schema.library_fingerprint st.schema_env.modules;
            },
            typed_program,
            param_spans ))

let check_program ~filename source =
  match check ~filename source with
  | Ok (summary, _typed, _params) -> Ok summary
  | Error _ as error -> error

(* EP-F1 M2: the same check, returning the typed program for lowering.

   Lane 91 r9: a module that declares deployment parameters (R4-P1,
   CLG-28) lowers them as leading script-parameter binders
   ([Locked_lower] binds the deployment sidecar against
   [typed.params]); a param relation needs no clauses. *)
let check_program_typed ~filename source =
  match check ~filename source with
  | Ok (_summary, typed, _params) -> Ok typed
  | Error _ as error -> error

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
        ("library_fingerprint", `String summary.library_fingerprint);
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
        ( "declared_params",
          `List (List.map (fun r -> `String r) summary.declared_params) );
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
            "general lowering (EP-F1 M2): check accepts; compile lowers the module"
        );
      ])
