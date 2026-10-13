module Input = Cabol_midnight.Checked_input
module Syntax = Midnight_syntax

exception Refusal of Input.diagnostic

let input_span (span : Syntax.span) =
  {
    Input.filename = span.start_pos.filename;
    line_start = span.start_pos.line;
    col_start = max 0 (span.start_pos.column - 1);
    line_end = span.end_pos.line;
    col_end = max 0 (span.end_pos.column - 1);
  }

let diagnostic span code message =
  { Input.code; message; span = input_span span }

let refuse span code message = raise (Refusal (diagnostic span code message))

let fallback_span filename =
  let position : Syntax.position = { filename; line = 1; column = 1 } in
  ({ start_pos = position; end_pos = position } : Syntax.span)

let node (term : Syntax.term Syntax.located) = term.node

let atom term =
  match node term with
  | Syntax.Atom name when Syntax.is_lower_identifier name -> name
  | Syntax.Atom _ ->
      refuse term.span "CARDALOG-MIDNIGHT-TERM"
        "Expected an atom using lowercase CardaLog identifier syntax"
  | _ -> refuse term.span "CARDALOG-MIDNIGHT-TERM" "Expected a lowercase atom"

let integer term =
  match node term with
  | Syntax.Integer value -> value
  | _ -> refuse term.span "CARDALOG-MIDNIGHT-TERM" "Expected an integer literal"

let boolean term =
  match atom term with
  | "true" -> true
  | "false" -> false
  | _ -> refuse term.span "CARDALOG-MIDNIGHT-TYPE"
           "Finite relation facts must contain Boolean literals"

let indicator term =
  match node term with
  | Syntax.Indicator (name, arity) -> name, arity
  | _ -> refuse term.span "CARDALOG-MIDNIGHT-PREDICATE"
           "Expected a predicate indicator such as transition/2"

let expect_atom term expected what =
  let actual = atom term in
  if not (String.equal actual expected) then
    refuse term.span "CARDALOG-MIDNIGHT-DIRECTIVE"
      (Printf.sprintf "%s must be %s" what expected)

let expect_indicator term expected_name expected_arity =
  let name, arity = indicator term in
  if not (String.equal name expected_name)
     || not (Z.equal arity expected_arity)
  then
    refuse term.span "CARDALOG-MIDNIGHT-PREDICATE"
      (Printf.sprintf "Expected %s/%s" expected_name (Z.to_string expected_arity))

let expect_arity span name arguments count =
  if List.length arguments <> count then
    refuse span "CARDALOG-MIDNIGHT-ARITY"
      (Printf.sprintf "%s requires exactly %d argument%s" name count
         (if count = 1 then "" else "s"))

let check_source ~filename ~source =
  match Syntax.parse ~filename source with
  | Error (error : Syntax.parse_error) ->
      Error
        [ diagnostic error.span "CARDALOG-MIDNIGHT-SYNTAX"
            error.message ]
  | Ok program ->
      let default_span =
        match program with
        | (statement : Syntax.statement Syntax.located) :: _ -> statement.span
        | [] -> fallback_span filename
      in
      let run () =
        let statements =
          List.map
            (fun (located : Syntax.statement Syntax.located) -> located.node)
            program
        in
        let directives, clauses =
          List.fold_left
            (fun (directives, clauses) -> function
              | Syntax.Directive directive -> directive :: directives, clauses
              | Syntax.Clause clause -> directives, clause :: clauses
              | Syntax.Query (_, span) ->
                  refuse span "CARDALOG-MIDNIGHT-QUERY"
                    "Queries are not entries in a Midnight finite relation")
            ([], []) statements
        in
        let directives = List.rev directives and clauses = List.rev clauses in
        let allowed =
          [ "module"; "use_module"; "target"; "predicate"; "argument";
            "determinism"; "new_ledger"; "ledger_argument";
            "public_input"; "write_after_success"; "entry" ]
        in
        List.iter
          (fun (directive : Syntax.directive) ->
            if not (List.mem directive.name.node allowed) then
              refuse directive.span "CARDALOG-MIDNIGHT-DIRECTIVE"
                ("Unsupported Midnight relation directive "
                ^ directive.name.node))
          directives;
        let by_name name =
          List.filter
            (fun (directive : Syntax.directive) ->
              String.equal directive.name.node name)
            directives
        in
        let one name =
          match by_name name with
          | [ (directive : Syntax.directive) ] -> directive
          | [] ->
              refuse default_span "CARDALOG-MIDNIGHT-DIRECTIVE"
                ("Missing required directive " ^ name)
          | (directive : Syntax.directive) :: _ ->
              refuse directive.span "CARDALOG-MIDNIGHT-DUPLICATE"
                ("Directive " ^ name ^ " must occur exactly once")
        in
        let require_single_call name arity =
          let directive = one name in
          expect_arity directive.span name directive.arguments arity;
          directive.arguments
        in
        let module_directive = one "module" in
        expect_arity module_directive.span "module" module_directive.arguments 2;
        let contract_name = atom (List.nth module_directive.arguments 0) in
        let export_term = List.nth module_directive.arguments 1 in
        let exports =
          match node export_term with
          | Syntax.List exports -> exports
          | _ -> refuse export_term.span "CARDALOG-MIDNIGHT-EXPORT"
                   "Module exports must be a list containing the single entry"
        in
        if List.length exports <> 1 then
          refuse export_term.span "CARDALOG-MIDNIGHT-EXPORT"
            "The finite Boolean contract exports exactly one entry";
        let entry_name, entry_arity = indicator (List.hd exports) in
        if not (Z.equal entry_arity (Z.of_int 2)) then
          refuse (List.hd exports).span "CARDALOG-MIDNIGHT-PREDICATE"
            "The finite Boolean relation must have arity 2";
        let use_module = require_single_call "use_module" 1 |> List.hd in
        expect_atom use_module "midnight_zkir_v1" "use_module/1";
        let target = require_single_call "target" 1 |> List.hd in
        expect_atom target "midnight_zkir_v1" "target/1";
        let predicate = require_single_call "predicate" 1 |> List.hd in
        expect_indicator predicate entry_name entry_arity;
        let argument_directives = by_name "argument" in
        if List.length argument_directives <> 2 then
          refuse module_directive.span "CARDALOG-MIDNIGHT-ARGUMENT"
            "The relation declares exactly two typed input arguments";
        List.iter
          (fun (directive : Syntax.directive) ->
            expect_arity directive.span "argument/4"
              directive.arguments 4;
            let relation = List.nth directive.arguments 0 in
            expect_indicator relation entry_name entry_arity;
            let position = integer (List.nth directive.arguments 1) in
            if not (Z.equal position Z.one || Z.equal position (Z.of_int 2))
            then
              refuse (List.nth directive.arguments 1).span
                "CARDALOG-MIDNIGHT-ARGUMENT"
                "Boolean relation argument positions are 1 and 2";
            expect_atom (List.nth directive.arguments 2) "boolean"
              "argument type";
            expect_atom (List.nth directive.arguments 3) "in"
              "argument mode")
          argument_directives;
        let positions =
          List.map
            (fun (directive : Syntax.directive) ->
              integer (List.nth directive.arguments 1))
            argument_directives
        in
        if not (List.mem Z.one positions)
           || not (List.mem (Z.of_int 2) positions)
        then
          refuse module_directive.span "CARDALOG-MIDNIGHT-ARGUMENT"
            "Both Boolean relation arguments must be declared exactly once";
        let determinism = require_single_call "determinism" 2 in
        expect_indicator (List.nth determinism 0) entry_name entry_arity;
        expect_atom (List.nth determinism 1) "semidet"
          "determinism/2";
        let ledger = require_single_call "new_ledger" 3 in
        let ledger_name = atom (List.nth ledger 0) in
        expect_atom (List.nth ledger 1) "boolean" "new_ledger/3 type";
        let ledger_initial_value = boolean (List.nth ledger 2) in
        let ledger_argument = require_single_call "ledger_argument" 3 in
        expect_indicator (List.nth ledger_argument 0) entry_name entry_arity;
        if not (Z.equal (integer (List.nth ledger_argument 1)) Z.one) then
          refuse (List.nth ledger_argument 1).span
            "CARDALOG-MIDNIGHT-LEDGER-BINDING"
            "Relation argument 1 must read the ledger cell";
        expect_atom (List.nth ledger_argument 2) ledger_name
          "ledger_argument/3 cell";
        let public_input = require_single_call "public_input" 4 in
        expect_indicator (List.nth public_input 0) entry_name entry_arity;
        if not (Z.equal (integer (List.nth public_input 1)) (Z.of_int 2)) then
          refuse (List.nth public_input 1).span
            "CARDALOG-MIDNIGHT-PUBLIC-INPUT"
            "Relation argument 2 must be the public Boolean input";
        let input_name = atom (List.nth public_input 2) in
        expect_atom (List.nth public_input 3) "boolean" "public_input/4 type";
        let write = require_single_call "write_after_success" 4 in
        expect_indicator (List.nth write 0) entry_name entry_arity;
        expect_atom (List.nth write 1) ledger_name
          "write_after_success/4 cell";
        (match node (List.nth write 2) with
         | Syntax.Call ((name : string Syntax.located), [ position ])
           when String.equal name.node "argument"
                && Z.equal (integer position) (Z.of_int 2) -> ()
         | _ ->
             refuse (List.nth write 2).span
               "CARDALOG-MIDNIGHT-WRITE-SOURCE"
               "The single write source must be argument(2)");
        expect_atom (List.nth write 3) "once"
          "write_after_success/4 multiplicity";
        let entry = require_single_call "entry" 2 in
        expect_indicator (List.nth entry 0) entry_name entry_arity;
        expect_atom (List.nth entry 1) "unit" "entry/2 result";
        let relation_facts =
          List.map
            (fun (clause : Syntax.clause) ->
              if clause.body <> [] then
                refuse clause.span "CARDALOG-MIDNIGHT-RULE-BODY"
                  "The admitted Boolean relation contains ground facts only";
              match node clause.head with
              | Syntax.Call ((name : string Syntax.located), [ left; right ])
                when String.equal name.node entry_name ->
                  boolean left, boolean right, clause.span
              | _ ->
                  refuse clause.span "CARDALOG-MIDNIGHT-CLAUSE"
                    ("Expected a ground " ^ entry_name ^ "/2 fact"))
            clauses
        in
        if relation_facts = [] then
          refuse module_directive.span "CARDALOG-MIDNIGHT-FINITE-RELATION"
            "The finite Boolean relation must have at least one ground clause";
        let relation_facts =
          let _, facts =
            List.fold_left
              (fun (seen, facts) ((left, right, _) as fact) ->
                let pair = left, right in
                if List.mem pair seen then seen, facts
                else pair :: seen, fact :: facts)
              ([], []) relation_facts
          in
          List.rev facts
        in
        let to_input_span = input_span in
        let id ordinal : Input.declaration_id =
          { frontend = "cardalog"; ordinal }
        in
        let ledger_id = id 0 and input_id = id 1 and entry_id = id 2 in
        let ledger_span = to_input_span (one "new_ledger").span
        and input_span = to_input_span (one "public_input").span
        and write_span = to_input_span (one "write_after_success").span
        and return_span = to_input_span (one "entry").span
        and condition_span =
          to_input_span (let _, _, span = List.hd relation_facts in span)
        in
        let ref_expr declaration at = Input.Reference (declaration, at) in
        let tuple_match (left, right, clause_span) =
          let clause_span = to_input_span clause_span in
          let state_matches =
            Input.Equal
              (ref_expr ledger_id clause_span,
               Input.Boolean_literal (left, clause_span), clause_span)
          and input_matches =
            Input.Equal
              (ref_expr input_id clause_span,
               Input.Boolean_literal (right, clause_span), clause_span)
          in
          Input.And (state_matches, input_matches, clause_span)
        in
        let relation_match =
          match relation_facts with
          | first :: rest ->
              List.fold_left
                (fun previous current ->
                  let _, _, clause_span = current in
                  Input.Or
                    (previous, tuple_match current,
                     to_input_span clause_span))
                (tuple_match first) rest
          | [] -> assert false
        in
        let contract : Input.contract =
          {
            frontend = "cardalog";
            name = contract_name;
            target = Input.Midnight_zkir_v1;
            declarations =
              [
                {
                  Input.id = ledger_id;
                  name = ledger_name;
                  value_type = Input.Boolean;
                  storage = Input.Public_ledger;
                  initial_value = Some ledger_initial_value;
                  span = ledger_span;
                };
                {
                  Input.id = input_id;
                  name = input_name;
                  value_type = Input.Boolean;
                  storage = Input.Public_argument;
                  initial_value = None;
                  span = input_span;
                };
              ];
            entries =
              [
                {
                  Input.id = entry_id;
                  name = entry_name;
                  arguments = [ input_id ];
                  effects =
                    [
                      Input.Reject_if
                        {
                          condition = Input.Not (relation_match, condition_span);
                          code = "CARDALOG-RELATION-FAILURE";
                          message = "The finite transition relation has no matching case";
                          span = condition_span;
                        };
                      Input.Write_public
                        { target = ledger_id;
                          value = ref_expr input_id write_span;
                          span = write_span };
                      Input.Return_unit return_span;
                    ];
                  result_type = Input.Unit;
                  span = return_span;
                };
              ];
            span = ledger_span;
          }
        in
        (match Input.check contract with
         | Ok checked -> checked
         | Error (first :: _) ->
             raise (Refusal first)
         | Error [] -> assert false)
      in
      (try Ok (run ()) with Refusal diagnostic -> Error [ diagnostic ])
